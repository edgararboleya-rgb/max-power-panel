-- =====================================================================
-- Arreglo C-F36 (14-dic-2026): EL PAGO EN LÍNEA DE QUICKBOOKS.
-- Para la base de Supabase, con el banco de la marca 2026121405 (el de
-- diciembre con los arreglos del 14-dic: el del mismo cargo por Plaid y por
-- el estado de cuenta, el de quién paga por un cliente y el de la tarjeta
-- que corta a mitad de mes). Se pega ENTERO en el SQL Editor y se ejecuta
-- (Run) de una vez. Pegarlo dos veces no cambia nada: la segunda vez dice
-- «ya tenía».
--
-- POR QUÉ. Cada depósito «REAL TIME TRANSFER RECD FROM … FROM: Intuit
-- Payments Inc. …» es un pago de QuickBooks Payments: lo que un cliente
-- pagó en línea una factura de QuickBooks, entero, uno o tres días después
-- de que QuickBooks la marcó pagada. Por eso el banco no dice el nombre
-- del cliente. Lo que QuickBooks se queda llega aparte, en otro cargo
-- («… CO ENTRY DESCR:TRAN FEE …»), y la suscripción del programa es otro
-- («INTUIT *QUICKBOOKS 800-446-8848 CA»). La app ya sabe qué facturas marcó
-- pagadas QuickBooks y qué día, pero la Bandeja no lo usaba: ponía primero
-- la factura más nueva del mismo monto (no la pagada), y la comisión y la
-- suscripción salían sin ningún botón.
--
-- QUÉ HACE: lo mismo que deja la c6-banco.sql de hoy (marca 2026121406),
-- sin volver a pegarla entera.
--   1. En un depósito de QuickBooks, la factura que QuickBooks marcó pagada
--      por ese monto exacto (entre 10 días antes y 1 después) va primero,
--      y la tarjeta lo dice: «Pago en línea de QuickBooks: … QuickBooks
--      marcó pagada la factura #… el … de …». Si hay varias del mismo
--      monto, van todas primero y elige tú; si ninguna sola, dos o tres que
--      juntas suman justo el depósito; si nada, lo dice.
--   2. Si ya anotaste ese cobro (por ese mismo monto), sigue primero: el
--      mismo dinero nunca entra dos veces. Un cobro anotado de OTRA factura
--      y otro monto no le quita el primer lugar a la de QuickBooks (va
--      detrás; registrar la de QuickBooks pide una nota mientras ese cobro
--      siga sin su depósito).
--   2b. El pago de QuickBooks nunca se casa solo como si fuera dinero entre
--      tus cuentas (con un pase de la reserva por lo mismo esos días): el
--      banco dice que lo manda QuickBooks Payments.
--   3. La comisión de QuickBooks («TRAN FEE») sale con un botón a
--      «Cargos bancarios y comisiones de tarjeta» (6130), y la suscripción
--      de QuickBooks a «Oficina y software» (6500).
--   4. NADA SE REGISTRA SOLO por esto: lo confirmas tú, con un toque.
--   5. Ya no pregunta si «RECD» paga por un cliente (el nombre de quien
--      paga en una transferencia inmediata va detrás de su segundo FROM).
--   6. La marca del banco sube a 2026121406 y sus huellas (y las del
--      libro, si hiciera falta) se sellan otra vez.
--   No toca ningún movimiento, asiento, factura ni cobro: lo guardado
--   queda como estaba. Ninguna función nueva se puede llamar desde fuera.
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera: el banco de la
-- marca 2026121405 (o ya de la 2026121406, si se pega otra vez), sus
-- huellas y las del libro como las dejó su último pegado, y sus
-- protecciones en verde. Si no, se para con un error («NO se aplicó, no
-- se tocó nada»), y dice qué pegar antes. AL FINAL lo comprueba en la base
-- con un depósito, una comisión y una suscripción de prueba que no se
-- guardan (no queda nada) y enseña filas que empiezan por «ok:»; si algo no
-- sale como se espera, se para con un error y no queda nada hecho.
--
-- DESPUÉS: en Contabilidad → Bandeja, tocar «Casar otra vez» una vez (con
-- la marca nueva lo pendiente se vuelve a proponer). No hace falta
-- publicar nada de la app.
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
      message = 'El arreglo C-F36 NO se aplicó, no se tocó nada: esta base no tiene el banco (c6-banco.sql) pegado.';
  end if;
  v_ver := public.fn_banco_version();
  if v_ver is distinct from 2026121405 and v_ver is distinct from 2026121406 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F36 NO se aplicó, no se tocó nada: es para el banco de la marca 2026121405 (el de diciembre con los '
                       'arreglos del 14-dic: el del mismo cargo por Plaid y por el estado de cuenta, el de quién paga por un cliente y el '
                       'de la tarjeta que corta a mitad de mes), y esta base tiene el de la %s. %s', v_ver,
                       case when v_ver > 2026121406 then 'Ese banco ya trae este arreglo: no hace falta pegarlo.'
                            when v_ver = 2026121404
                            then 'Antes va el arreglo docs/conta/arreglos/2026-12-14-tarjeta-corte.sql, y después este (o la c6-banco.sql '
                                 'de hoy, entera o en sus tres partes, en vez de los dos).'
                            when v_ver = 2026121403
                            then 'Antes van los arreglos 2026-12-14-pagador-cliente.sql y 2026-12-14-tarjeta-corte.sql, en ese orden, y '
                                 'después este (o la c6-banco.sql de hoy, entera o en sus tres partes).'
                            when v_ver = 2026120901
                            then 'Antes van los arreglos 2026-12-14-duplicados-csv-plaid.sql, 2026-12-14-pagador-cliente.sql y '
                                 '2026-12-14-tarjeta-corte.sql, en ese orden, y después este (o la c6-banco.sql de hoy, entera o en sus '
                                 'tres partes).'
                            else 'Pega la c6-banco.sql de hoy, entera (o sus tres partes, en orden).' end);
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
      message = format('El arreglo C-F36 NO se aplicó, no se tocó nada: la base dice que tiene el banco de la marca %s, pero le falta algo de él '
                       '(una función o una tabla que ese banco trae). Pega la c6-banco.sql de hoy, entera (o sus tres partes, en orden).', v_ver);
  end if;
  if (select count(*) from information_schema.columns c
       where c.table_schema = 'public' and c.table_name = 'facturas' and c.column_name in ('pagada', 'cobrada_el', 'metodo_cobro')) <> 3 then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F36 NO se aplicó, no se tocó nada: a la tabla de facturas le falta pagada, cobrada_el o metodo_cobro. Avisa.';
  end if;
  -- (la 2026121405 sin nada de este arreglo, o la 2026121406 con todo)
  v_nuevas := (select count(*) from pg_proc p
                where p.pronamespace = 'public'::regnamespace
                  and p.proname in ('fn_banco_intuit', 'fn_banco_dia', 'fn_banco_lista', 'fn_banco_pago_qb_proponer'));
  if (v_ver = 2026121405 and v_nuevas <> 0) or (v_ver = 2026121406 and v_nuevas <> 4) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F36 NO se aplicó, no se tocó nada: la marca del banco es %s pero %s de las cuatro funciones de este '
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
      message = format('El arreglo C-F36 NO se aplicó, no se tocó nada: algo del banco cambió desde su último pegado, y este arreglo '
                       'lo daría por bueno. Avisa antes de pegar nada (para quien lo revise, lo que cambió: %s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c
   where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F36 NO se aplicó, no se tocó nada: las protecciones del banco no están en verde, y eso va antes '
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
      message = format('El arreglo C-F36 NO se aplicó, no se tocó nada: algo del libro cambió desde su último pegado, y este arreglo '
                       'lo daría por bueno. Avisa antes de pegar nada (para quien lo revise, lo que cambió: %s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle::text into v_ok, v_det from public.fn_verificar_cadena() c where c.control = 'triggers';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F36 NO se aplicó, no se tocó nada: las protecciones del libro no están en verde, y eso va antes. '
                       'Avisa antes de pegar nada (lo que dicen: %s).', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  -- (para decir al final si esto ya estaba puesto, y que nada de lo guardado cambió)
  perform set_config('mx_cf36.antes', v_ver::text, true);
  perform set_config('mx_cf36.foto', (select md5(concat_ws('|',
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
-- 2 · LAS FUNCIONES: las de la c6-banco.sql de hoy (sus secciones 2, 4 y
--     5), tal cual: las cuatro nuevas (internas: nadie de la API las
--     ejecuta) y las que cambian, con sus mismos argumentos y permisos.
-- ---------------------------------------------------------------------
-- (14-dic-2026, C-F36) ¿ES DE QUICKBOOKS (INTUIT), Y QUÉ ES? Por el texto
-- del banco (la descripción, y la nota si la hay, normalizadas):
--   'pago'        el PAGO EN LÍNEA de QuickBooks Payments: lo que UN
--                 cliente pagó en línea UNA factura de QuickBooks, entero
--                 («REAL TIME TRANSFER RECD FROM ABA/CONTR BNK-… FROM:
--                 Intuit Payments Inc. REF: …»: lo que manda «Intuit
--                 Payments Inc.», con su INC). Por eso no trae el nombre
--                 del cliente. Los depósitos de Intuit escritos de otra
--                 forma («QBPAYMENTS DEPOSIT», «INTUIT … DEPOSIT», «INTUIT
--                 PAYMENTS DEPOSIT») no se dan por esto: no se sabe si
--                 llegan enteros o netos de la comisión, y siguen como el
--                 depósito de un procesador (fn_banco_procesador). (Ronda
--                 de arreglo del 14-dic: antes bastaba «INTUIT PAYMENTS»
--                 en cualquier parte, y «INTUIT PAYMENTS DEPOSIT» se leía
--                 como el pago entero);
--   'comision'    lo que QuickBooks Payments se queda por esos pagos,
--                 cobrado APARTE en otro cargo («ORIG CO NAME:INTUIT …
--                 CO ENTRY DESCR:TRAN FEE …»);
--   'suscripcion' el programa de contabilidad («INTUIT *QUICKBOOKS
--                 800-446-8848 CA», «INTUIT *QBOOKS ONLINE»);
-- o nulo. No es de aquí lo que dice préstamo (CAPITAL, FINANCING, LOAN: un
-- préstamo de QuickBooks, que es de los préstamos y de la Bandeja) ni la
-- nómina de QuickBooks (PAYROLL: entra por su journal). El signo lo mira
-- quien la llama: un pago es un depósito; la comisión y la suscripción,
-- cargos.
create or replace function public.fn_banco_intuit(p_dn text)
returns text
language sql
immutable
set search_path = public, pg_temp
as $$
  select case
           when coalesce(p_dn, '') !~ '(^| )(INTUIT|QBPAYMENTS|QB PAYMENTS|QUICKBOOKS|QBOOKS)( |$)' then null
           when p_dn ~ '(^| )(CAPITAL|FINANCING|LOAN|LOANS|PAYROLL)( |$)' then null
           when p_dn ~ '(^| )(TRAN|TRANS|TRANSACTION) FEES?( |$)' then 'comision'
           when p_dn ~ '(^| )INTUIT PAYMENTS? INC( |$)' then 'pago'
           when p_dn ~ '(^| )INTUIT( |$)' and p_dn ~ '(^| )(QUICKBOOKS|QBOOKS|QBO)( |$)' then 'suscripcion'
         end
$$;
revoke execute on function public.fn_banco_intuit(text) from public, anon, authenticated, service_role;

-- (14-dic-2026, C-F36) Un día en palabras, para lo que lee Edgar: «4 de
-- diciembre» (sin el año: lo que se nombra así está a unos días del
-- movimiento).
create or replace function public.fn_banco_dia(p date)
returns text
language sql
immutable
set search_path = public, pg_temp
as $$
  select extract(day from p)::int || ' de '
         || (array['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre', 'noviembre',
                   'diciembre'])[extract(month from p)::int]
$$;
revoke execute on function public.fn_banco_dia(date) from public, anon, authenticated, service_role;

-- (14-dic-2026, C-F36) Una lista en palabras: «a», «a y b», «a, b y c».
create or replace function public.fn_banco_lista(p text[])
returns text
language sql
immutable
set search_path = public, pg_temp
as $$
  select case when coalesce(cardinality(p), 0) <= 1 then p[1]
              else array_to_string(p[1:cardinality(p) - 1], ', ') || ' y ' || p[cardinality(p)] end
$$;
revoke execute on function public.fn_banco_lista(text[]) from public, anon, authenticated, service_role;

-- (14-dic-2026, C-F33) ¿QUIÉN PAGA, según el banco? El nombre que trae la
-- descripción de un depósito (NAME): la primera tira de palabras que no
-- son del banco (ni ZELLE, FROM, ORIG CO NAME, PAYMENT…, ni un número o
-- una referencia con cifras), de hasta seis palabras:
--   «ZELLE PAYMENT FROM ZZ GAMMA HOLDINGS LLC BACDX12» → «ZZ GAMMA HOLDINGS LLC»
--   «ORIG CO NAME ZZ GAMMA HOLDINGS CO ENTRY DESCR PAYMENT …» → «ZZ GAMMA HOLDINGS»
-- Nulo si no nombra a nadie, o si lo que queda no tiene una palabra de
-- tres letras o más; y en un depósito que hace Edgar mismo (en el cajero,
-- en la sucursal, el cheque que sube desde el teléfono): ahí el banco no
-- dice quién pagó. La usan la propuesta de un depósito («¿este pagador es
-- este cliente?», fn_banco_pagador_proponer) y fn_banco_pagador_alta (lo
-- que se recuerda tiene que nombrar a alguien). Por eso la ejecuta también
-- authenticated: no lee nada, solo mira el texto que se le da.
create or replace function public.fn_banco_pagador_de(p_dn text)
returns text
language sql
immutable
set search_path = public, pg_temp
as $$
  with banco(w) as (
    select unnest(array['CHECK', 'CHK', 'CHEQUE', 'ACH', 'DEBIT', 'DEBITO', 'CREDIT', 'PAYMENT', 'PAYMENTS', 'PMT',
                        'PYMT', 'PMNT', 'ONLINE', 'BILL', 'BILLPAY', 'PAY', 'WEB', 'PPD', 'CCD', 'TEL', 'IND',
                        'INDN', 'DES', 'ENTRY', 'DESCR', 'DESC', 'SEC', 'FROM', 'FOR', 'THE', 'DIRECT', 'DEP',
                        'DEPOSIT', 'EPAY', 'EPAYMENT', 'WIRE', 'TRANSFER', 'XFER', 'OUTGOING', 'INCOMING', 'OUT',
                        'WITHDRAWAL', 'WITHDRAW', 'POS', 'PURCHASE', 'CARD', 'RECURRING', 'AUTOPAY', 'AUTO',
                        'ELECTRONIC', 'ORIG', 'TRN', 'REF', 'CONF', 'CONFIRMATION', 'TRACE', 'EFT', 'ZELLE',
                        'NAME', 'DATE', 'EED', 'NUM', 'NUMBER', 'TRANSACTION', 'ITEM', 'FEE', 'SERVICE', 'BANK',
                        'ORDER', 'MOBILE', 'EXTERNAL', 'INTERNAL', 'SENT', 'ACCOUNT', 'ACCT', 'SAVINGS', 'CHECKING',
                        'PAID', 'BUSINESS', 'COMPANY', 'AND',
                        -- (las de los depósitos: lo que llega, por dónde y con qué referencia)
                        'RECEIVED', 'RECV', 'RCVD', 'FUNDS', 'INST', 'INSTANT', 'RTP', 'XFR', 'TRF', 'VIA', 'MEMO',
                        -- (14-dic-2026, C-F36: las del pago inmediato, «REAL TIME TRANSFER
                        -- RECD FROM ABA/CONTR BNK-… FROM: …»: el nombre va detrás de su
                        -- segundo FROM; antes salía «RECD»)
                        'RECD', 'ABA', 'CONTR', 'BNK', 'IID', 'BREF',
                        'NOTE', 'SENDER', 'ORIGINATOR', 'BNF', 'BENEFICIARY', 'ORG', 'OBI', 'FED', 'FEDWIRE', 'IMAD',
                        'OMAD', 'SVC', 'BOOK', 'REAL', 'TIME', 'SAME', 'DAY', 'INFO', 'DETAIL', 'PAYER', 'PAYEE',
                        'TO', 'ID', 'CO', 'NO', 'NR', 'OF', 'ON', 'IN', 'AT', 'BY', 'DR', 'CR', 'AM', 'PM', 'XX'])),
  t as (
    -- (cada palabra, sin «&» ni «#» para mirarla —AT&T es ATT—; solo si el
    -- depósito no es uno que hace Edgar mismo. El texto, normalizado aquí
    -- como fn_banco_norm, escrito: la llama también la API, que no ejecuta
    -- las de ayuda del banco)
    select w.w, w.i, regexp_replace(w.w, '[&#]', '', 'g') as p
      from (select btrim(regexp_replace(upper(coalesce(p_dn, '')), '[^[:alnum:]#&]+', ' ', 'g')) as dn) x
      cross join regexp_split_to_table(x.dn, ' ') with ordinality as w(w, i)
     where x.dn !~ '(^| )(ATM|REMOTE|BRANCH|TELLER|COUNTER)( |$)'
       and x.dn !~ '(^| )(MOBILE|CHECK|CHK|CASH) DEPOSIT( |$)'
       and x.dn !~ '(^| )DEPOSITED (CHECK|ITEM)( |$)'),
  n as (
    -- es: una palabra de un nombre (solo letras, y no del banco); g: cuántas
    -- que no lo son van hasta ella (las de una misma tira comparten g)
    select t.w, t.i, t.p, x.es, sum(case when x.es then 0 else 1 end) over (order by t.i) as g
      from t
      cross join lateral (select t.p ~ '^[[:alpha:]]+$' and not exists (select 1 from banco b where b.w = t.p) as es) x),
  ini as (
    -- donde empieza la tira: la primera palabra de un nombre con dos letras o más
    select n.i, n.g from n where n.es and length(n.p) >= 2 order by n.i limit 1),
  tira as (
    select n.w, n.i from n join ini on n.g = ini.g and n.i >= ini.i where n.es order by n.i limit 6)
  select case when exists (select 1 from tira where tira.w ~ '[[:alpha:]]{3}')
              then (select string_agg(tira.w, ' ' order by tira.i) from tira) end
$$;
revoke execute on function public.fn_banco_pagador_de(text) from public, anon, authenticated, service_role;
grant  execute on function public.fn_banco_pagador_de(text) to authenticated;

-- =====================================================================
-- (Ronda 4c) EL CRITERIO: ¿QUIÉN ES EL OTRO LADO DE ESTE MOVIMIENTO?
-- Una sola respuesta, con lo que dice el banco (el número de cuenta o de
-- tarjeta que nombra, en NAME o en la nota si cortó el nombre; a quién
-- nombra; si lo da por transferencia o por el pago de una tarjeta) y lo
-- que sabe la empresa (sus cuentas y tarjetas con su número; las que
-- todavía no trajeron estado de cuenta y se dieron de alta por su número
-- con un lote vacío —la reserva recién abierta, la línea de crédito, un
-- préstamo—; el nombre con que las trae QuickBooks; y las cuentas
-- personales de Edgar dadas de alta). Devuelve SIEMPRE un objeto con su
-- «clase»:
--   propia             nombra el número de una cuenta de la empresa
--                      (fn_banco_numero_de): «cuenta», «ultimos4» y su
--                      «tipo»: banco, tarjeta, o deuda (la línea de crédito
--                      o un préstamo, fn_banco_es_deuda);
--   propia_sin_numero  dice que es dinero entre cuentas propias y no nombra
--                      ningún número ni a nadie («ONLINE TRANSFER TO
--                      SAVINGS»; el pago de la Amex visto en Chase, que
--                      nombra a su emisor; «PAYMENT RECEIVED» en la tarjeta):
--                      el otro lado puede ser cualquier cuenta propia de su
--                      tipo («por»: transferencia, pago_tarjeta,
--                      pago_recibido);
--   personal           nombra una cuenta personal de Edgar dada de alta a
--                      propósito (fn_banco_personal_de): «nombre», «ultimos4»;
--   desconocida        nombra un número que no es de la empresa ni personal:
--                      no se supone ni lo uno ni lo otro, se pregunta (y se
--                      dice cómo darlo de alta), «ultimos4»;
--   tercero            todo lo demás: el cobro de un cliente, el pago a un
--                      proveedor, una compra; o una transferencia SIN número
--                      que nombra a alguien («ONLINE TRANSFER TO EDGAR M
--                      PERSONAL»: no es una cuenta propia ni por su número ni
--                      por su nombre). «nombra»: las palabras con que nombra
--                      a alguien, si las hay (fn_banco_nombrado);
--                      «transferencia»: true si el banco la da por una.
-- La usan TODOS los caminos que juntan dos lados o mandan el dinero a otra
-- cuenta, y igual: R3 (las dos mitades pendientes) y R1 (la mitad que
-- espera su línea en el libro), los dos con fn_banco_lados; «A …» y «Desde
-- …» de la bandeja y fn_banco_transferencia (fn_banco_transferencia_motivo);
-- fn_banco_casar_con ({movimiento}, y la línea de una transferencia o de un
-- cobro); «otro_lado_clasificado» (paso d de la bandeja); las propuestas de
-- depósitos y retiros (un depósito que nombra una cuenta propia no es el
-- cobro de un cliente; el de una deuda propia es su desembolso); el orden
-- de los botones; fn_banco_cobrar y fn_banco_clasificar.
-- (Antes cada camino miraba un trozo: R3 juntaba el pase a un número que
-- no se conoce con el depósito de la reserva desde Chase; «Desde 1010»
-- dejaba que el pase a la cuenta personal casara solo con su línea; el
-- depósito que nombraba la cuenta de Chase salía como el cobro de una
-- factura; y la línea de crédito no se podía dar de alta.)
-- (En plpgsql: sus consultas guardan su plan entre llamadas.)
-- (Ronda 4d) Cuatro cosas que dice el banco y EL CRITERIO no leía:
--   · los 4 últimos SUELTOS de la tarjeta PERSONAL de Edgar dada de alta en
--     2900 («AMEX EPAYMENT ACH PMT 1006»): solo se leían los de las tarjetas
--     de la empresa, y el pago a su Platinum salía «propia_sin_numero»: R3 lo
--     juntaba solo con el pago recibido en la Gold;
--   · el EMISOR de la tarjeta que se paga («CHASE CREDIT CRD AUTOPAY», «BANK
--     OF AMERICA CREDIT CARD BILL PAYMENT»): si no es el de ninguna tarjeta
--     de la empresa (las de Edgar son Amex: fn_banco_emisores_propios), no es
--     dinero entre cuentas propias por defecto; es un tercero que el banco
--     nombra («emisor»), y R3 no lo junta con el pago recibido en la Gold;
--   · un CHEQUE (su número, fn_banco_cheque_num): un pago a un tercero
--     («cheque»), que nunca es la otra mitad de una transferencia;
--   · el número que trae su DUPLICADO: el mismo movimiento por Plaid con el
--     nombre corto («Online Transfer to CHK») y por el QFX con el entero
--     («ONLINE TRANSFER TO CHK ...7781»), dicho «es el mismo»: lo que dice
--     el QFX vale para el que entró («por_duplicado»).
create or replace function public.fn_banco_otro_lado(m public.movimientos_banco)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_tipo text;
  v_tr   boolean;
  v_pt   boolean := false;
  v_pr   boolean := false;
  v_memo text;
  v_u4   text;
  v_cta  text;
  v_nom  text;
  v_em   text;
  v_emp  text[];
  v_chq  text;
  v_dup  boolean := false;
  d      record;
begin
  v_tipo := fn_banco_tipo_cuenta(m.cuenta);
  -- (14-dic-2026, C-F36) EL PAGO EN LÍNEA DE QUICKBOOKS (fn_banco_intuit)
  -- no es dinero entre cuentas propias aunque el banco lo escriba como una
  -- transferencia («REAL TIME TRANSFER RECD FROM … FROM: Intuit Payments
  -- Inc.», a veces con el tipo XFER): es un tercero, QuickBooks Payments,
  -- que manda lo que pagó un cliente. Antes, por XFER, salía «el banco
  -- nombra a alguien sin número de cuenta», con los botones del accionista
  -- y de las cuentas propias (la propuesta ya no los pone: no le pide el
  -- otro lado a esta función para un pago así, fn_banco_proponer_base).
  -- (Ronda de arreglo del 14-dic) Y NOMBRA A QUICKBOOKS PAYMENTS: lo que
  -- junta dos mitades (fn_banco_lados: R3 y R1, «Casar») y lo que compara
  -- con el libro (fn_banco_criterio) lo leen como «alguien que el banco
  -- nombra, no una cuenta propia», igual que antes de C-F36. En el primer
  -- borrador no nombraba a nadie: era un «DEPOSIT» a secas, y R3 lo casaba
  -- SOLO con el pase de otra cuenta de la empresa que nombraba a esta, por
  -- lo mismo y a 10 días (el pago del cliente quedaba como dinero entre
  -- cuentas propias sin que nadie lo pulsara), o R1 con el pase que Edgar
  -- ya había confirmado; y con el depósito de verdad del pase también
  -- pendiente, ninguno casaba. Por XFER (o con las palabras de una
  -- transferencia), «transferencia» también, como antes: contra una deuda
  -- del libro se contradice.
  if v_tipo = 'banco' and m.monto > 0
     and fn_banco_intuit(case when m.memo is null then m.desc_norm else btrim(m.desc_norm || ' ' || fn_banco_norm(m.memo)) end)
         = 'pago' then
    return jsonb_strip_nulls(jsonb_build_object(
             'clase', 'tercero', 'nombra', 'QuickBooks Payments', 'pago_qb', true,
             'transferencia', case when coalesce(m.tipo_banco, '') = 'XFER' or fn_banco_dice('transferencia', m.desc_norm)
                                   then true end));
  end if;
  v_tr := coalesce(m.tipo_banco, '') = 'XFER' or fn_banco_dice('transferencia', m.desc_norm);
  if v_tipo = 'banco' and m.monto < 0 then
    -- (el pago de una tarjeta, del lado del banco que paga: el nombre del
    -- emisor, o los 4 últimos de una tarjeta de crédito de la empresa o de
    -- la personal de Edgar dada de alta en 2900 —ronda 4d—; nunca los de una
    -- débito, que es la del propio banco)
    v_pt := fn_banco_dice('pago_tarjeta', m.desc_norm)
            or exists (select 1 from tarjetas t join cuentas c on c.codigo = t.cuenta
                        where t.activa and t.ultimos4 ~ '^[0-9]{4}$'
                          and (left(t.cuenta, 5) = '2100-' or (c.tipo = 'pasivo' and c.etiqueta_fiscal = 'accionista'))
                          and m.desc_norm ~ ('(^| )' || t.ultimos4 || '( |$)'));
  elsif v_tipo = 'tarjeta' and m.monto > 0 then
    v_pr := fn_banco_dice('pago_recibido', m.desc_norm);
  end if;
  if v_tr or v_pt then
    v_memo := fn_banco_norm(m.memo);
  end if;
  -- EL NÚMERO que nombra: el de una cuenta, en una transferencia («TO CHK
  -- ...7781», «FROM ACCT ...8899»); si no, en el pago de una tarjeta desde
  -- el banco, el de la tarjeta («CARD ENDING IN 5555», o sus 4 últimos
  -- sueltos). En NAME, o en la nota si el banco cortó el nombre.
  if v_tr then
    v_u4 := coalesce(fn_banco_otra_cuenta(m.desc_norm), fn_banco_otra_cuenta(v_memo));
  end if;
  if v_u4 is null and v_tipo = 'banco' and m.monto < 0 and (v_tr or v_pt) then
    v_u4 := coalesce(fn_banco_otra_tarjeta(m.desc_norm), fn_banco_otra_tarjeta(v_memo),
                     (select t.ultimos4 from tarjetas t join cuentas c on c.codigo = t.cuenta
                       where t.activa and t.ultimos4 ~ '^[0-9]{4}$'
                         and (left(t.cuenta, 5) = '2100-' or (c.tipo = 'pasivo' and c.etiqueta_fiscal = 'accionista'))
                         and m.desc_norm ~ ('(^| )' || t.ultimos4 || '( |$)')
                       order by t.ultimos4 limit 1));
  end if;
  -- (Ronda 4d) Sin número, el que trae su duplicado dicho «es el mismo» (el
  -- QFX con el nombre entero de lo que Plaid trajo cortado), con las mismas
  -- reglas. Por su índice: casi nunca hay.
  if v_u4 is null and (v_tr or v_pt) then
    for d in select x.desc_norm, x.memo from movimientos_banco x
              where x.posible_duplicado_de = m.id and x.duplicado = 'es_el_mismo' and x.cuenta = m.cuenta
              order by x.importado_el, x.id loop
      v_u4 := coalesce(fn_banco_otra_cuenta(d.desc_norm), fn_banco_otra_cuenta(fn_banco_norm(d.memo)),
                       case when v_tipo = 'banco' and m.monto < 0
                            then coalesce(fn_banco_otra_tarjeta(d.desc_norm), fn_banco_otra_tarjeta(fn_banco_norm(d.memo))) end);
      if v_u4 is not null then
        v_dup := true;
        exit;
      end if;
    end loop;
  end if;
  if v_u4 is not null then
    v_cta := fn_banco_numero_de(v_u4);
    if v_cta is not null then
      return jsonb_strip_nulls(jsonb_build_object(
               'clase', 'propia', 'ultimos4', v_u4, 'cuenta', v_cta,
               'tipo', coalesce(fn_banco_tipo_cuenta(v_cta), case when fn_banco_es_deuda(v_cta) then 'deuda' end),
               'por_duplicado', case when v_dup then true end));
    end if;
    v_nom := fn_banco_personal_de(v_u4);
    if v_nom is not null then
      return jsonb_strip_nulls(jsonb_build_object('clase', 'personal', 'ultimos4', v_u4, 'nombre', v_nom,
                                                  'por_duplicado', case when v_dup then true end));
    end if;
    return jsonb_strip_nulls(jsonb_build_object('clase', 'desconocida', 'ultimos4', v_u4,
                                                'por_duplicado', case when v_dup then true end));
  end if;
  -- SIN NÚMERO: una transferencia que nombra a alguien no es entre cuentas
  -- propias por defecto (el pago de una tarjeta nombra a su emisor: ese sí).
  v_nom := fn_banco_nombrado(m.desc_norm);
  if v_tr and not v_pt and v_nom is not null then
    return jsonb_build_object('clase', 'tercero', 'nombra', v_nom, 'transferencia', true);
  end if;
  -- (Ronda 4d) EL PAGO DE LA TARJETA DE OTRO EMISOR: el banco nombra un
  -- emisor (fn_banco_emisor) y ninguna tarjeta de la empresa es suya. Si no
  -- se sabe el de ninguna, como antes.
  if v_pt then
    v_em := fn_banco_emisor(m.desc_norm);
    if v_em is not null then
      v_emp := fn_banco_emisores_propios();
      if cardinality(v_emp) > 0 and not (v_em = any (v_emp)) then
        return jsonb_build_object('clase', 'tercero', 'nombra', v_em, 'transferencia', true, 'emisor', v_em,
                                  'emisores_propios', to_jsonb(v_emp));
      end if;
    end if;
  end if;
  if v_tr or v_pt or v_pr then
    return jsonb_build_object('clase', 'propia_sin_numero',
                              'por', case when v_pr then 'pago_recibido' when v_pt then 'pago_tarjeta' else 'transferencia' end);
  end if;
  -- (Ronda 4d) UN CHEQUE: el pago a un tercero por su número.
  v_chq := fn_banco_cheque_num(m.cheque, m.descripcion);
  return jsonb_strip_nulls(jsonb_build_object('clase', 'tercero', 'nombra', v_nom, 'cheque', v_chq));
end $$;
revoke execute on function public.fn_banco_otro_lado(public.movimientos_banco) from public, anon, authenticated, service_role;

-- LAS FACTURAS ABIERTAS del contexto (su cuenta por cobrar o su retención,
-- con algo por cobrar): las que pueden explicar un depósito. Aparte, porque
-- solo las lee la propuesta de un depósito del banco (fn_banco_contexto
-- las lleva si se piden).
-- (Ronda 4b: en plpgsql, la misma consulta: en «language sql» se volvía a
-- leer y a planear en cada llamada —ver fn_banco_caja—.)
create or replace function public.fn_banco_contexto_facturas()
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
begin
  return (
  -- (k, materializada: las dos cuentas se leen UNA vez. Sin «materialized»,
  -- Postgres metía la consulta de k dentro de la de abajo y llamaba a
  -- fn_puente_cuenta_de cuatro veces por cada línea de las facturas: con
  -- un año de banco, de 35 a 40 ms por «Casar» en vez de 15. Ronda 4,
  -- grupo 4.)
  with k as materialized (select fn_puente_cuenta_de('cxc') as cxc, fn_puente_cuenta_de('retencion_cxc') as ret)
  select coalesce(jsonb_agg(jsonb_build_object('id', f.id, 'num', fa.num, 'proyecto_id', fa.proyecto_id,
                                               'fecha', fa.fecha, 's1', f.s1, 's2', f.s2,
                                               -- (ronda 4: la que la app o QuickBooks ya dan por
                                               -- cobrada —con tarjeta, por su enlace de pago—: en el
                                               -- lote de un procesador va primero)
                                               'marcada', coalesce(fa.pagada, false) or fa.cobrada_el is not null,
                                               -- (las palabras de su obra y su cliente: un depósito que las
                                               -- nombra; una vez por obra, no por factura)
                                               'nom', nm.nom)
                            -- (14-dic-2026, C-F36: la que la app da por pagada CON SU DÍA —la
                            -- rutina de QuickBooks pone pagada y cobrada_el—: el día, en Miami,
                            -- y cómo se cobró si lo dice. Lo mira el pago en línea de
                            -- QuickBooks: fn_banco_pago_qb_proponer. Ese día es el de la
                            -- vuelta de la rutina que la vio pagada —dos al día—, o el de
                            -- una marca a mano: no el que dice QuickBooks)
                            || case when coalesce(fa.pagada, false) and fa.cobrada_el is not null
                                    then jsonb_strip_nulls(jsonb_build_object(
                                           'qb_el', (fa.cobrada_el at time zone 'America/New_York')::date,
                                           'metodo', nullif(btrim(fa.metodo_cobro), '')))
                                    else '{}'::jsonb end
                            order by f.id), '[]'::jsonb)
    -- (lo de cada factura, sumado por su número y después con sus datos:
    -- antes se agrupaba por los datos de la factura)
    from (select (case when l.partida_id ~ '^-?[0-9]{1,18}$' then l.partida_id::bigint end) as id,
                 coalesce(sum(l.monto) filter (where l.cuenta = k.cxc), 0) as s1,
                 coalesce(sum(l.monto) filter (where l.cuenta = k.ret), 0) as s2
            from asiento_lineas l
            cross join k
           where l.partida_tabla = 'facturas' and l.cuenta in (k.cxc, k.ret)
           group by 1) f
    join facturas fa on fa.id = f.id and coalesce(fa.estado, 'emitida') <> 'anulada'
    left join (select pj.id, jsonb_agg(distinct w.w) as nom
                 from proyectos pj
                 cross join regexp_split_to_table(fn_banco_norm(concat_ws(' ', pj.nombre, pj.cliente)), ' ') as w(w)
                where length(w.w) >= 4
                group by pj.id) nm on nm.id = fa.proyecto_id
   where f.s1 > 0 or f.s2 > 0
  );
end $$;
revoke execute on function public.fn_banco_contexto_facturas() from public, anon, authenticated, service_role;

-- (Ronda 4b: en plpgsql, la misma consulta: en «language sql» se volvía a
-- leer y a planear en cada «Casar» —ver fn_banco_caja—.)
create or replace function public.fn_banco_firma()
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
begin
  return (
  with k as (select fn_puente_cuenta_de('cxc') as cxc, fn_puente_cuenta_de('retencion_cxc') as ret,
                    fn_puente_cuenta_de('cxp') as cxp),
  -- (los casados que cuentan, de una pasada por banco_casados)
  bc as materialized (
    select count(*) filter (where c.clase in ('cobro', 'devolucion')) as cob,
           count(*) filter (where c.clase in ('cobro', 'devolucion') and c.deshecho_el is null) as cob_v,
           count(*) filter (where c.clase = 'cuota_prestamo') as cuo,
           count(*) filter (where c.clase = 'cuota_prestamo' and c.deshecho_el is null) as cuo_v,
           count(*) filter (where c.clase = 'apertura') as ap,
           count(*) filter (where c.clase = 'apertura' and c.deshecho_el is null) as ap_v
      from banco_casados c where c.clase in ('cobro', 'devolucion', 'cuota_prestamo', 'apertura')),
  -- (14-dic-2026, C-F36, ronda de arreglo: los días de los pagos en línea de
  -- QuickBooks que esperan —fn_banco_intuit 'pago'—: la ventana de cada
  -- uno, abajo, en «fact». Unos pocos: casi nunca más de veinte. Primero,
  -- sin regla ni normalizar, lo que dice INTUIT en algún sitio; y sin
  -- mirar si la cuenta es un banco: ese texto solo lo trae un banco, y si
  -- no, rehacer de más no cambia ninguna propuesta. Con 450 depósitos
  -- esperando, unos 2 ms; con la regla en todos y la cuenta, 12.)
  qb as materialized (
    select distinct m.fecha
      from movimientos_banco m
     where m.estado = 'pendiente' and m.monto > 0
       and (m.desc_norm like '%INTUIT%' or upper(coalesce(m.memo, '')) like '%INTUIT%')
       and fn_banco_intuit(case when m.memo is null then m.desc_norm else btrim(m.desc_norm || ' ' || fn_banco_norm(m.memo)) end) = 'pago')
  select jsonb_build_object(
    'base', md5(concat_ws('|',
              -- (ronda 4c: la marca de esta versión del banco. Un pegado nuevo
              -- cambia lo que se propone —en la 4c, EL CRITERIO del otro
              -- lado—, y la bandeja no puede quedarse con los botones de
              -- antes: con la marca en la firma, el primer «Casar» después
              -- del pegado rehace todo lo pendiente, y clasificar sin motivo
              -- rehace su propuesta antes de mirarla. Antes eso dependía de
              -- que el pegado cambiara la forma de la firma, y la 4c no la
              -- cambiaba: encima de la 4b se quedaban sus botones —«Desde
              -- 1010» sin motivo en un depósito «FROM EDGAR M MARTINEZ»—, que
              -- pulsados ya fallan, MX008.)
              fn_banco_version()::text,
              (select coalesce(max(d.cambiado_el)::text, '') || ':' || count(*) from banco_descriptores d),
              (select count(*) || ':' || coalesce(max(t.ultimos4), '') || ':' || count(*) filter (where t.activa) from tarjetas t),
              (select count(*) filter (where c.activa) from cuentas c),
              -- (ronda 4: la apertura posteada y sus conciliaciones
              -- confirmadas: el aviso de los primeros días cambia con ellas.
              -- El asiento de apertura solo vive en el período de la
              -- apertura —c2 no lo deja en otro—: buscado por él, el índice
              -- de períodos lo encuentra sin recorrer el libro entero, que
              -- con un año de banco eran 5 ms de cada «Casar». Grupo 4.)
              (select count(*) from asientos a
                where a.tipo = 'apertura' and a.periodo in (select p.periodo from periodos p where p.tipo = 'apertura')),
              (select count(*) from conciliaciones c where c.tipo = 'apertura' and c.estado = 'confirmada'),
              -- (ronda 4b: las cuentas personales de Edgar dadas de alta y los
              -- números que la empresa reconoce —los que traen sus estados de
              -- cuenta, el mapeo de QuickBooks—: con ellos cambia lo que se
              -- propone para el dinero que nombra otra cuenta. Dar de alta el
              -- número de la reserva, o la personal, rehace esas propuestas)
              (select count(*) || ':' || count(*) filter (where p.activa) || ':'
                      || coalesce(max(coalesce(p.cambiado_el, p.creado_el))::text, '')
                 from banco_cuentas_personales p),
              (select md5(coalesce(string_agg(distinct a.ultimos4 || '=' || a.cuenta, ',' order by a.ultimos4 || '=' || a.cuenta), ''))
                 from archivos_banco a
                where a.ultimos4 is not null and a.retirado_el is null and (a.formato in ('ofx_sgml', 'ofx_xml') or a.cuenta_confirmada)),
              (select count(*) || ':' || md5(coalesce(string_agg(m.nombre_qb || '=' || coalesce(m.cuenta, ''), ',' order by m.clave), ''))
                 from apertura_mapeo_qb m where m.tipo = 'cuenta'))),
    'cobros', md5(concat_ws('|',
              (select count(*) || ':' || count(c.movimiento_id) || ':' || count(*) filter (where c.estado = 'vigente') from cobros c),
              (select count(*) from cobros_devoluciones),
              (select bc.cob || ':' || bc.cob_v from bc))),
    -- (Lo posteado en cuentas por cobrar y en cuentas por pagar, por
    -- cuántas líneas tienen: las líneas del libro no se borran ni se
    -- cambian, así que cualquier asiento nuevo que las toque cambia la
    -- cuenta. Antes se buscaba el último asiento que las tocaba recorriendo
    -- el libro hacia atrás: con un año de banco, 10 ms en cada «Casar».)
    'fact', md5(concat_ws('|',
              (select count(*) from asiento_lineas l, k where l.cuenta in (k.cxc, k.ret)),
              (select count(*) || ':' || coalesce(max(f.id), 0) from facturas f),
              -- (14-dic-2026, C-F36: las que la app da por pagadas y su día —la
              -- rutina de QuickBooks las marca DESPUÉS de que llega el depósito
              -- a veces—: marcar una rehace la propuesta de los depósitos.
              -- Ronda de arreglo: solo las que caen en la ventana de un pago en
              -- línea de QuickBooks que espera —de 10 días antes a 1 después,
              -- el día en Miami, como fn_banco_pago_qb_proponer—, con su día;
              -- antes cualquiera, en cualquier día: cada vuelta de la rutina
              -- que marcaba una rehacía todos los depósitos que esperan en el
              -- «Casar» siguiente, aunque ningún pago de QuickBooks la mirara)
              (select count(*) || ':' || coalesce(md5(string_agg(f.id || '@' || f.cobrada_el::text, ',' order by f.id)), '')
                 from facturas f
                where coalesce(f.pagada, false) and f.cobrada_el is not null
                  and exists (select 1 from qb
                               where (f.cobrada_el at time zone 'America/New_York')::date between qb.fecha - 10 and qb.fecha + 1)),
              -- (14-dic-2026, C-F33: quién paga por un cliente, dicho o quitado)
              (select count(*) || ':' || count(*) filter (where a.activa) || ':'
                      || coalesce(max(coalesce(a.baja_el, a.creado_el))::text, '')
                 from banco_pagadores a))),
    'provs', md5(concat_ws('|',
              (select count(*) || ':' || count(*) filter (where p.activo) from proveedores p),
              (select count(*) from proveedores_alias))),
    'cxp', (select count(*)::text from asiento_lineas l, k where l.cuenta = k.cxp),
    -- (lo de cada proveedor: cuántas líneas tiene en 2010 a su nombre)
    'cxp_prov', (select coalesce(jsonb_object_agg(x.t, x.n), '{}'::jsonb)
                   from (select l.tercero_id as t, count(*) as n
                           from asiento_lineas l, k
                          where l.cuenta = k.cxp and l.tercero_tipo = 'proveedor' and l.tercero_id is not null
                          group by l.tercero_id) x),
    'cuotas', md5(concat_ws('|',
              (select count(*) || ':' || coalesce(max(p.cambiado_el)::text, '') from prestamos p),
              (select count(*) || ':' || count(*) filter (where q.anulada_el is null) from prestamo_cuotas q),
              (select bc.cuo || ':' || bc.cuo_v from bc))),
    'apert', md5(concat_ws('|',
              (select count(*) || ':' || count(p.resuelta_por_movimiento) || ':' || count(*) filter (where c.estado = 'confirmada')
                 from conciliaciones c join conciliacion_partidas p on p.conciliacion_id = c.id where c.tipo = 'apertura'),
              (select bc.ap || ':' || bc.ap_v from bc))))
  );
end $$;
revoke execute on function public.fn_banco_firma() from public, anon, authenticated, service_role;

create or replace function public.fn_banco_proponer_base(m public.movimientos_banco, p_cands jsonb, p_obra jsonb,
                                                         p_ctx jsonb default null, p_otros jsonb default null)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  k        jsonb := coalesce(p_ctx, fn_banco_contexto());
  -- NAME y MEMO (las propuestas); NAME solo (transferencias y pagos de
  -- tarjeta: el MEMO lo escribe quien manda el dinero).
  v_txt    text := case when m.memo is null then m.desc_norm else btrim(m.desc_norm || ' ' || fn_banco_norm(m.memo)) end;
  v_dn     text := m.desc_norm;
  v_tipo   text;
  v_cxp    text := k->>'cxp';
  v_obra   jsonb;
  v_dup    movimientos_banco;
  v_lista  jsonb;
  v_n      int;
  v_pid    text;
  v_p      prestamos;
  v_cta    text;
  v_x      numeric := abs(m.monto);
  v_pagos  jsonb;
  v_es_tr  boolean;
  v_es_pt  boolean;
  v_es_pr  boolean;
  v_es_fee boolean;
  v_abono  boolean := false;
  v_bloq   text;
  v_part   jsonb;
  v_reemb  jsonb;
  v_nombra text;
  v_exacta boolean;
  v_devol  jsonb;
  v_contra jsonb;
  v_dest   jsonb;
  v_tr     jsonb;
  v_ya_tr  jsonb;
  v_varias text;
  v_proc   boolean := false;
  v_cuota  jsonb;
  v_post   boolean;
  v_extra  numeric;
  v_chico  boolean;
  v_o_cap  jsonb;
  v_o_rec  jsonb;
  v_o_st   jsonb;
  v_senal  boolean;
  v_sin_nombre boolean := false;
  v_cobros jsonb;
  v_grupos jsonb;
  v_fact   jsonb;
  v_hay_cobros boolean;
  v_otro_cobro jsonb;
  v_cxcb   text := fn_puente_cuenta_de('cxc');
  v_otra   text;
  v_otra_cta text;
  v_personal boolean := false;
  v_pers   jsonb;
  v_bdj    jsonb;
  v_ol     jsonb;
  v_desconocida boolean := false;
  v_quien  text;
  v_pm     text := '';
  v_t2900  boolean := false;
  v_es_tj  boolean := false;
  v_alta   text;
  v_clasif jsonb;
  v_clasif_txt text;
  v_clasif_recl text[];
  v_nombrado boolean := false;
  v_deuda  jsonb;
  v_deuda_cta text;
  v_prov_nombrado boolean := false;
  v_contr  text;
  v_contr_l text;
  v_mio    jsonb;
  v_mio_txt text;
  v_mot    text;
  v_txt_fin text;
  v_dice_nom boolean := false;
  v_nom_dep  boolean := false;
  v_qb     text;
begin
  v_tipo := coalesce(k->'tipos'->>m.cuenta, fn_banco_tipo_cuenta(m.cuenta));
  -- (14-dic-2026, C-F36) ¿De QuickBooks (Intuit)? El pago en línea (un
  -- depósito), su comisión o la suscripción del programa (fn_banco_intuit).
  v_qb := fn_banco_intuit(v_txt);
  -- (Ronda 4c) EL CRITERIO, una vez y antes de todo: ¿quién es el otro lado
  -- (fn_banco_otro_lado)? Solo en lo que puede ser dinero entre cuentas: una
  -- transferencia (XFER o su descriptor, en NAME), el pago de una tarjeta
  -- visto en el banco (el emisor o los 4 últimos de una tarjeta de la
  -- empresa) o el pago recibido en la tarjeta. Lo demás es un tercero. Los
  -- descriptores, en la descripción del banco (NAME): el MEMO lo escribe
  -- quien manda el dinero.
  -- (14-dic-2026, C-F36: el pago en línea de QuickBooks, aunque llegue como
  -- XFER o diga «TRANSFER», es un tercero que paga por un cliente: nunca
  -- dinero entre cuentas propias, ni «alguien que el banco nombra»)
  v_es_tr := not (v_tipo = 'banco' and m.monto > 0 and v_qb is not distinct from 'pago')
             and (coalesce(m.tipo_banco, '') = 'XFER' or coalesce(v_dn ~* (k->'pat'->>'transferencia'), false));
  v_es_pt := v_tipo = 'banco' and m.monto < 0
             and (coalesce(v_dn ~* (k->'pat'->>'pago_tarjeta'), false)
                  or exists (select 1 from jsonb_array_elements(k->'propias') x
                              cross join jsonb_array_elements_text(coalesce(x->'u4', '[]'::jsonb)) as u(u4)
                              where x->>'tipo' = 'tarjeta' and v_dn ~ ('(^| )' || u.u4 || '( |$)')));
  v_es_pr := v_tipo = 'tarjeta' and m.monto > 0 and coalesce(v_dn ~* (k->'pat'->>'pago_recibido'), false);
  v_ol := case when v_es_tr or v_es_pt or v_es_pr then fn_banco_otro_lado(m) else '{"clase": "tercero"}'::jsonb end;
  -- (la obra con visita el DÍA DE LA COMPRA, no el del banco: la débito de
  -- Chase no trae DTUSER y postea de 1 a 3 días después; antes la compra
  -- del martes en el Taller Ruiz salía con la obra de la visita del jueves)
  if p_obra ? 'proyecto_id' then
    select jsonb_build_object('proyecto_id', p.id, 'nombre', p.nombre,
                              'por', case when p_obra ? 'dia'
                                          then format('la obra con visita el día de la compra, %s (eventos)', p_obra->>'dia')
                                          else format('la única obra con visita del %s al %s (eventos): el banco no dice el día de '
                                                      'la compra', p_obra->>'desde', p_obra->>'hasta') end)
      into v_obra from proyectos p where p.id = p_obra->>'proyecto_id';
  elsif p_obra ? 'varias' then
    select format(' Con visita esos días: %s. El banco no dice en cuál fue la compra: elige la obra.',
                  string_agg(format('%s el %s', coalesce(pj.nombre, x->>'proyecto_id'), x->>'dia'), ', ' order by x->>'dia', pj.nombre))
      into v_varias
      from jsonb_array_elements(p_obra->'varias') x left join proyectos pj on pj.id = x->>'proyecto_id';
  end if;

  -- 0. ¿El mismo que otro que ya entró por el otro camino?
  -- (Ronda 4d) Si el que ya entró está CASADO y lo que dice este del otro
  -- lado contradice su casado (Plaid trajo «Online Transfer to CHK», sin
  -- número, y se confirmó «A 1030»; el QFX dice «TO CHK ...7781», la cuenta
  -- personal de Edgar dada de alta), se dice, «Es el mismo» pide su motivo y
  -- va primero des-casar aquel. Antes «Es el mismo (no entra)» lo descartaba
  -- sin decir nada y el pase quedaba en 1030, en tránsito para siempre.
  if m.posible_duplicado_de is not null and m.duplicado is null then
    select * into v_dup from movimientos_banco where id = m.posible_duplicado_de;
    if v_dup.estado in ('casado', 'en_transito') and v_dup.asiento_id is not null then
      v_contr := fn_banco_criterio(v_dup.monto, fn_banco_otro_lado(m),
                                   fn_banco_libro_lado(v_dup.asiento_id, v_dup.cuenta, v_dup.casado_clase))->>'contradice';
    end if;
    return jsonb_strip_nulls(jsonb_build_object(
      'motivo', 'posible_duplicado', 'regla', 'importación',
      'texto', format('¿Es el mismo movimiento que el del %s por %s «%s» (entró por %s)? El mismo dinero no entra dos veces: '
                      'dilo y sigue.', v_dup.fecha, v_dup.monto, coalesce(v_dup.descripcion, ''), v_dup.origen)
               -- (format con un argumento nulo da '' y no nulo: el «Ojo», solo
               -- si de verdad se contradicen)
               || case when v_contr is not null
                       then format(' Ojo: si es el mismo, aquel está mal casado: %s. Des-cásalo antes (con su motivo) y di después '
                                   'que este es el mismo: aquel se propondrá por lo que es.', v_contr)
                       else '' end,
      'duplicado_de', v_dup.id,
      'opciones', case when v_contr is not null
                       then jsonb_build_array(
                              jsonb_build_object('texto', format('Des-casar el del %s por %s («%s»): está casado con algo que este '
                                                                 'contradice (con su motivo)', v_dup.fecha, v_dup.monto,
                                                                 coalesce(v_dup.descripcion, '')),
                                                 'llamar', 'fn_banco_descasar', 'pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
                                                 'args', jsonb_build_object('p_movimiento', v_dup.id)),
                              jsonb_build_object('texto', 'Es el mismo (no entra), y aquel queda como está (con su motivo)',
                                                 'llamar', 'fn_banco_duplicado', 'pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
                                                 'args', jsonb_build_object('p_movimiento', m.id, 'p_es_el_mismo', true)))
                       else jsonb_build_array(
                              jsonb_build_object('texto', 'Es el mismo (no entra)', 'llamar', 'fn_banco_duplicado',
                                                 'args', jsonb_build_object('p_movimiento', m.id, 'p_es_el_mismo', true))) end
                  || jsonb_build_array(
                       jsonb_build_object('texto', 'Es otro movimiento', 'llamar', 'fn_banco_duplicado',
                                          'args', jsonb_build_object('p_movimiento', m.id, 'p_es_el_mismo', false))),
      'contradice', v_contr));
  end if;

  -- (Ronda 4d) EL COBRO QUE LA APP REGISTRÓ CON ESTE DEPÓSITO (c3,
  -- fn_cobro_registrar con "movimiento_id") y que no casó solo: EL CRITERIO
  -- lo frenó (el banco dice que el dinero viene de una cuenta de la empresa
  -- o de la personal de Edgar). Su asiento ya tiene este dinero: o es su
  -- cobro (se casa con él, con su motivo), o no lo es (se anula, con su
  -- motivo, y el depósito se propone por lo que es: el pase, el préstamo de
  -- Edgar). Nada más mientras tanto: lo metería dos veces. Antes casaba solo
  -- («R2 el cobro dice este movimiento») y la factura quedaba cobrada con
  -- el dinero de Chase.
  v_mio_txt := fn_banco_cobro_reclama(m.id);
  if v_mio_txt is not null then
    select jsonb_agg(x.o order by x.f, x.id) into v_mio
      from (select c.fecha as f, c.id, o.o
              from cobros c
              cross join lateral (select fn_banco_criterio_libro(m, c.contabilizado_en, 'cobro')->>'contradice' as pm) k
              cross join lateral (
                select jsonb_strip_nulls(jsonb_build_object(
                         'texto', format('Es el cobro del %s por %s%s que la app registró con este depósito%s', c.fecha, c.monto,
                                         coalesce(' (ref ' || c.referencia || ')', ''),
                                         case when k.pm is not null then ' (con su motivo)' else '' end),
                         'llamar', 'fn_banco_casar_con', 'pide_motivo', case when k.pm is not null then true end,
                         'pide', case when k.pm is not null then jsonb_build_array('p_motivo') end,
                         'args', jsonb_build_object('p_movimiento', m.id, 'p_con', jsonb_build_object('cobro', c.id)))) as o
                 -- (solo si su línea da el depósito: si no, casarlo fallaría)
                 where (select coalesce(sum(l.monto), 0) from asiento_lineas l
                         where l.asiento_id = c.contabilizado_en and l.cuenta = m.cuenta) = m.monto
                union all
                select jsonb_build_object(
                         'texto', format('No es su cobro: anula el cobro del %s por %s (con su motivo), y este depósito se propone por '
                                         'lo que es', c.fecha, c.monto),
                         'llamar', 'fn_cobro_anular', 'pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
                         'args', jsonb_build_object('p_cobro', c.id))) o
             where c.movimiento_id = m.id::text and c.estado = 'vigente') x;
    return jsonb_strip_nulls(jsonb_build_object(
      'motivo', 'cobro_que_lo_nombra', 'regla', 'R2', 'otro_lado', v_ol,
      'texto', format('La app registró %s con este depósito, y no casó solo: %s. Si de verdad es ese cobro, cásalo con él (con su '
                      'motivo escrito). Si no (es un pase de una cuenta tuya, o tu dinero), anula ese cobro (con su motivo) y este '
                      'depósito se propone por lo que es. Mientras ese cobro siga vigente, su asiento ya tiene este dinero: otra cosa '
                      'lo metería dos veces.', v_mio_txt,
                      coalesce((select fn_banco_criterio_libro(m, c.contabilizado_en, 'cobro')->>'contradice'
                                  from cobros c where c.movimiento_id = m.id::text and c.estado = 'vigente'
                                 order by c.fecha, c.id limit 1), 'su línea en el libro no da este depósito')),
      'opciones', v_mio));
  end if;
  -- 1. Lo del libro que casaría, pero no solo: se elige. (El otro lado de
  -- una transferencia que ya está en el libro, en su ventana, también sale
  -- aquí: se casa con ESE asiento, nunca otra transferencia.)
  v_n := coalesce(jsonb_array_length(p_cands), 0);
  -- (Ronda 4c) Un depósito que nombra una cuenta de la empresa por su número
  -- (EL CRITERIO) no es el cobro de un cliente: si lo que casaría con él son
  -- cobros (y no la línea de una transferencia), no se propone aquí; abajo
  -- (11) va primero la transferencia, y el cobro con su motivo. (Ronda 4d:
  -- y uno de la cuenta personal de Edgar dada de alta: primero su préstamo
  -- o su aportación, y el cobro con su motivo.)
  if v_n > 0 and m.monto > 0 and v_ol->>'clase' in ('propia', 'personal')
     and not exists (select 1 from jsonb_array_elements(p_cands) c
                      where coalesce((c->>'tr')::boolean, false) or c->>'origen_tabla' is distinct from 'cobros') then
    v_n := 0;
  end if;
  -- (Ronda 5) Lo que casaría son solo CUOTAS de un préstamo registradas
  -- antes que el banco (una semanal: varias por el mismo monto): no es
  -- «elige cuál» por fecha, es R8 «la cuota ya registrada» (8, abajo), con
  -- la de su fecha primero. Antes salía R1 con la más vieja primero. (Lo
  -- que Edgar des-casó sigue aquí, con su «lo des-casaste».)
  if v_n > 0 and v_tipo = 'banco' and m.monto < 0
     and not exists (select 1 from jsonb_array_elements(p_cands) c
                      where coalesce((c->>'tr')::boolean, false) or c->>'origen_tabla' is distinct from 'prestamo_cuotas'
                         or c->>'descasado' is not null)
     and exists (select 1 from prestamo_cuotas q join prestamos p on p.id = q.prestamo_id
                  where q.anulada_el is null and q.movimiento_id is null and q.monto = -m.monto and p.cuenta_banco = m.cuenta
                    and q.fecha between m.fecha - 60 and m.fecha + 3) then
    v_n := 0;
  end if;
  if v_n > 0 then
    v_es_tr := not exists (select 1 from jsonb_array_elements(p_cands) c where not coalesce((c->>'tr')::boolean, false));
    -- (Ronda 4c) Lo que pide su motivo: la línea de una transferencia cuyo
    -- movimiento contradice a este (EL CRITERIO, fn_banco_lados_linea: el
    -- pase a la cuenta personal de Edgar no es el otro lado del depósito de
    -- la reserva), y un cobro, si el banco dice que el dinero viene de una
    -- cuenta propia. Antes esos casaban solos, o su botón entraba sin motivo.
    select jsonb_agg(case when x.pm is not null
                          then fn_banco_opcion_motivo(x.o) || jsonb_build_object('texto', (x.o->>'texto') || ' (con su motivo)')
                          else x.o end order by x.n),
           string_agg(distinct x.pm, '; ') filter (where x.tr),
           string_agg(distinct x.pm, '; ') filter (where not x.tr)
      into v_lista, v_contr, v_contr_l
      from (select c.n, coalesce((c.c->>'tr')::boolean, false) as tr,
                   jsonb_build_object('texto', case when coalesce((c.c->>'tr')::boolean, false)
                                                    then 'Es el otro lado de la ' || coalesce(c.c->>'papel', c.c->>'numero')
                                                    else 'Confirmar cruce con ' || coalesce(c.c->>'papel', c.c->>'numero') end,
                                      'llamar', 'fn_banco_casar_con',
                                      'args', jsonb_build_object('p_movimiento', m.id,
                                                                 'p_con', jsonb_build_object('lineas', c.c->'lineas'))) as o,
                   case when coalesce((c.c->>'tr')::boolean, false)
                        then fn_banco_lados_linea(m, (c.c->>'asiento_id')::uuid)->>'contradice'
                        -- (ronda 4d: lo demás —un asiento escrito a mano, un cobro,
                        -- una cuota—, con EL CRITERIO contra lo que dice ese asiento;
                        -- un ticket o una devolución no se miran)
                        when c.c->>'origen_tabla' in ('recibos', 'cobros_devoluciones') then null
                        else fn_banco_criterio_libro(m, (c.c->>'asiento_id')::uuid,
                                                     case when c.c->>'origen_tabla' = 'cobros' then 'cobro' end)->>'contradice' end as pm
              from jsonb_array_elements(p_cands) with ordinality as c(c, n)) x;
    -- (y, si se contradicen, des-casar el movimiento que puso esa
    -- transferencia, con su motivo: su asiento se reversa y cada uno se
    -- clasifica por lo que es. Clasificar este no se puede mientras esa
    -- línea lo espere: fn_banco_clasificar lo frena y dice esto mismo.)
    if v_contr is not null then
      select v_lista || coalesce(jsonb_agg(jsonb_build_object(
               'texto', format('Des-casar %s de %s del %s por %s («%s»): no es el otro lado de este (con su motivo)',
                               case when x.monto < 0 then 'el retiro' else 'el depósito' end, x.cuenta, x.fecha, x.monto,
                               coalesce(x.descripcion, '')),
               'llamar', 'fn_banco_descasar', 'pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
               'args', jsonb_build_object('p_movimiento', x.id)) order by x.fecha, x.id), '[]'::jsonb)
        into v_lista
        from movimientos_banco x
       where x.estado in ('casado', 'en_transito') and x.id <> m.id
         and x.id in (select (case when a.origen_id ~ '^[0-9a-fA-F-]{36}$' then a.origen_id::uuid end)
                        from asientos a
                       where a.origen_tabla = 'movimientos_banco'
                         and a.id in (select (c->>'asiento_id')::uuid from jsonb_array_elements(p_cands) c
                                       where coalesce((c->>'tr')::boolean, false)));
    end if;
    -- (el otro lado de una transferencia cuyo asiento, al casarlo, se
    -- movería dentro de una conciliación confirmada: se dice cuál reabrir)
    select string_agg(distinct x.b, '; ') into v_bloq
      from (select fn_banco_transferencia_bloqueo(m.id, (c->>'asiento_id')::uuid) as b
              from jsonb_array_elements(p_cands) c where coalesce((c->>'tr')::boolean, false)) x
     where x.b is not null;
    return jsonb_strip_nulls(jsonb_build_object(
      'motivo', case when v_es_tr then 'transferencia_otro_lado' else 'varios_candidatos' end,
      'regla', case when v_es_tr then 'R3' else 'R1' end,
      'texto', case when v_es_tr
                    then 'Es el otro lado de una transferencia que ya está en el libro: cásalo con ella. Otra transferencia '
                         'pondría el mismo dinero dos veces.'
                         || case when v_n > 1 then ' Hay más de una por ese monto: elige la de su fecha.' else '' end
                         || coalesce(' Pero no se casa todavía: ' || v_bloq || '.', '')
                    -- (lo que Edgar des-casó no vuelve a casar solo: se dice, y
                    -- no que «otro movimiento también podría» si no lo hay)
                    when v_n = 1 and p_cands->0->>'descasado' is not null
                    then format('Lo des-casaste de esto (%s): no vuelve a casar solo. Si sí era esto, confirma el cruce. %s',
                                p_cands->0->>'descasado',
                                case when p_cands->0->>'origen_tabla' = 'cobros'
                                     then 'Si el cobro era de otra factura, anúlalo (fn_cobro_anular, con su motivo) y registra '
                                          'el bueno con este depósito (fn_banco_cobrar): cambiarlo de factura es eso.'
                                     else 'Si es otra cosa, di de qué es.' end)
                    when v_n = 1 and coalesce((p_cands->0->>'debil')::boolean, false)
                    then 'Puede ser esto del libro (el mismo monto; un cheque tarda en cobrarse): si lo es, confirma el cruce. '
                         'Clasificarlo lo metería dos veces.'
                    when v_n = 1 and coalesce((p_cands->0->>'otros')::int, 0) > 0
                    then 'Casa con esto del libro (mismo monto, fecha cercana), pero otro movimiento también podría: '
                         'confirma el cruce.'
                    when v_n = 1 then 'Casa con esto del libro (mismo monto, fecha cercana): confirma el cruce.'
                    else format('Casa con %s cosas del libro por el mismo monto y fecha cercana: elige cuál.', v_n) end
               || coalesce(' Ojo: ' || v_contr || ': júntalos solo con su motivo escrito. Si no es el mismo dinero, des-casa el '
                           'otro (con su motivo: su transferencia se reversa) y cada uno se clasifica por lo que es.', '')
               -- (ronda 4d: lo que ya estaba en el libro —un asiento escrito a
               -- mano, un cobro, una cuota— y EL CRITERIO dice otra cosa)
               || coalesce(' Ojo: ' || v_contr_l || '. Si de verdad es esto, confírmalo con su motivo escrito. Si no, ese asiento no es '
                           'este dinero: si se escribió mal, revérsalo (fn_reversar, con su motivo; un cobro, fn_cobro_anular) y este '
                           'movimiento se propone por lo que es.', ''),
      'candidatos', p_cands,
      'otro_lado', case when v_contr is not null or v_contr_l is not null then v_ol end,
      'opciones', v_lista
                  || case when v_n = 1 and p_cands->0->>'descasado' is not null and p_cands->0->>'origen_tabla' = 'cobros'
                          then jsonb_build_array(jsonb_build_object(
                                 'texto', 'El cobro era de otra factura: anúlalo (con su motivo) y registra el bueno con este depósito',
                                 'llamar', 'fn_cobro_anular', 'pide_motivo', true,
                                 'args', jsonb_build_object('p_cobro', p_cands->0->>'origen_id')))
                          else '[]'::jsonb end));
  end if;

  -- 2. La nómina: no se clasifica a mano. (13-nov-2026, Fase 11b: decía
  -- «espera el journal (f11) y casa solo». El journal de Gusto, c15, no
  -- lleva línea del banco: su cargo se casa desde la página de la nómina.)
  -- (Fase 11c: como PALABRA ENTERA, igual que el depósito: «AUGUSTO» no es Gusto)
  if m.monto < 0 and fn_banco_dice_nomina(m.desc_norm, m.memo) then
    return jsonb_build_object(
      'motivo', 'nomina', 'regla', 'R6',
      'texto', 'Débito de nómina (Gusto): se casa desde Contabilidad → Nómina → Cargos de Gusto, con lo que su nómina dejó por '
               'pagar (el neto, los impuestos, las deducciones); la cuota mensual de Gusto también se resuelve ahí. Si su nómina '
               'todavía no está, sube antes su «Payroll journal» en Contabilidad → Nómina. No se clasifica a mano: la mano de '
               'obra entra solo por su nómina. Si es la nómina del proveedor anterior (antes de Gusto), registra su journal '
               'desde el SQL Editor: fn_banco_nomina(movimiento, las líneas de su journal).');
  end if;

  -- 3. Un depósito devuelto (cheque rebotado) o revertido: la devolución de
  -- su cobro (la factura vuelve a quedar por cobrar). ANTES que el cargo del
  -- banco: «DEPOSITED ITEM RETURNED NSF» dice NSF y no es una comisión; antes
  -- salía como «Cargo del banco · 6130», su único botón dejaba la factura
  -- cobrada y 9,000 de gasto. Su comisión («RETURNED ITEM FEE», un FEE o
  -- una palabra FEE o CHARGE) sí es un cargo del banco: va abajo.
  v_es_fee := coalesce(m.tipo_banco, '') in ('FEE', 'SRVCHG') or v_txt ~ '(^| )(FEE|CHARGE)( |$)';
  if v_tipo = 'banco' and m.monto < 0 and not v_es_fee and coalesce(v_txt ~* (k->'pat'->>'cheque_devuelto'), false) then
    select jsonb_agg(jsonb_build_object('texto', format('Devolver el cobro del %s por %s%s', c.fecha, c.monto,
                                                        coalesce(' (ref ' || c.referencia || ')', '')),
                                        'llamar', 'fn_banco_devolver',
                                        'args', jsonb_build_object('p_movimiento', m.id, 'p_cobro', c.id,
                                                                   'p_motivo', 'El banco lo devolvió: ' || coalesce(m.descripcion, '')))
                     order by c.fecha desc)
      into v_lista
      from (select c.* from cobros c
             where c.estado = 'vigente' and c.cuenta = m.cuenta and c.monto = -m.monto and c.fecha between m.fecha - 90 and m.fecha
               and not exists (select 1 from cobros_devoluciones d where d.cobro_id = c.id)
             order by c.fecha desc limit 5) c;
    -- (el cheque de un depósito de VARIOS: su cobro los junta —el depósito de
    -- dos cheques entró como un cobro de 13,000.00— y rebota uno; su
    -- factura, o su aplicación, suma lo devuelto. Antes no salía nada y el
    -- texto mandaba a fn_banco_devolver, que pedía el cobro entero)
    select jsonb_agg(jsonb_build_object(
             'texto', format('Rebotó el cheque de la factura #%s (%s) del depósito del %s por %s: se devuelve ese cobro y lo que no '
                             'rebotó (%s) se registra otra vez en esta fecha', c.num, -m.monto, c.fecha, c.monto, c.monto + m.monto),
             'llamar', 'fn_banco_devolver',
             'args', jsonb_build_object('p_movimiento', m.id, 'p_cobro', c.app,
                                        'p_motivo', 'El banco lo devolvió: ' || coalesce(m.descripcion, '')))
             order by c.fecha desc, c.num)
      into v_part
      from (select c.id, c.fecha, c.monto, g.app, fa.num
              from cobros c
              join lateral (select x.factura_id as f, min(x.id::text) as app, sum(x.monto) as s
                              from aplicaciones_cobro x where x.cobro_id = c.id group by x.factura_id) g on g.s = -m.monto
              join facturas fa on fa.id = g.f
             where c.estado = 'vigente' and c.cuenta = m.cuenta and c.monto > -m.monto and c.fecha between m.fecha - 90 and m.fecha
               and not exists (select 1 from cobros_devoluciones d where d.cobro_id = c.id)
               and not exists (select 1 from aplicaciones_cobro x where x.cobro_id = c.id and (x.factura_id is null or x.desde_anticipo))
             order by c.fecha desc limit 5) c;
    -- (Ronda 4: los dos cheques de la MISMA factura: el cobro tiene una sola
    -- aplicación, más grande que lo que rebotó; rebotó una parte de ella)
    select coalesce(v_part, '[]'::jsonb) || coalesce(jsonb_agg(jsonb_build_object(
             'texto', format('Rebotó %s del depósito del %s (el cobro de %s a la factura #%s): se devuelve ese cobro y quedan %s '
                             'cobrados de ella, registrados otra vez en esta fecha', -m.monto, c.fecha, c.monto, c.num,
                             c.monto + m.monto),
             'llamar', 'fn_banco_devolver',
             'args', jsonb_build_object('p_movimiento', m.id, 'p_cobro', c.app,
                                        'p_motivo', 'El banco lo devolvió: ' || coalesce(m.descripcion, '')))
             order by c.fecha desc, c.num), '[]'::jsonb)
      into v_part
      from (select c.id, c.fecha, c.monto, x.id as app, fa.num
              from cobros c
              join aplicaciones_cobro x on x.cobro_id = c.id
              join facturas fa on fa.id = x.factura_id
             where c.estado = 'vigente' and c.cuenta = m.cuenta and c.monto > -m.monto and c.fecha between m.fecha - 90 and m.fecha
               and x.monto > -m.monto and x.descuento = 0 and not x.desde_anticipo
               and (select count(*) from aplicaciones_cobro y where y.cobro_id = c.id) = 1
               and not exists (select 1 from cobros_devoluciones d where d.cobro_id = c.id)
             order by c.fecha desc limit 5) c;
    v_part := nullif(v_part, '[]'::jsonb);
    -- (Ronda 4: sin cobro en la app, el cheque de una factura de QuickBooks
    -- —de antes del corte, cobrada allí: el depósito del 30-sep en tránsito
    -- que rebota en octubre—: vuelve a quedar por cobrar contra su partida.
    -- Primero la que nombra una partida de la apertura; después, la del
    -- mismo monto.)
    if v_lista is null and v_part is null then
      select jsonb_agg(jsonb_build_object(
               'texto', format('Rebotó el cheque de la factura #%s (%s, de QuickBooks: cobrada antes del corte): vuelve a quedar '
                               'por cobrar %s', f.num, f.proyecto_id, -m.monto),
               'llamar', 'fn_banco_clasificar',
               'args', jsonb_build_object('p_movimiento', m.id,
                                          'p_lineas', jsonb_build_array(jsonb_build_object('cuenta', v_cxcb, 'factura_id', f.id)),
                                          'p_motivo', 'El banco lo devolvió: ' || coalesce(m.descripcion, '')))
               order by f.nombrada desc, f.fecha desc, f.id)
        into v_part
        from (select f.id, f.num, f.proyecto_id, f.fecha,
                     exists (select 1 from conciliacion_partidas pa join conciliaciones c on c.id = pa.conciliacion_id
                              where c.cuenta = m.cuenta and c.tipo = 'apertura' and pa.lado = 'libro'
                                and pa.descripcion ~ ('#' || f.num || '([^0-9]|$)')) as nombrada
                from facturas f
               where f.fecha < fn_puente_corte() and f.estado is distinct from 'anulada' and f.monto >= -m.monto
                 and coalesce((select sum(l.monto) from asiento_lineas l
                                where l.partida_tabla = 'facturas' and l.partida_id = f.id::text
                                  and l.cuenta in (v_cxcb, fn_puente_cuenta_de('retencion_cxc'))), 0) - m.monto <= round(f.monto, 2)
                 and (f.monto = -m.monto
                      or exists (select 1 from conciliacion_partidas pa join conciliaciones c on c.id = pa.conciliacion_id
                                  where c.cuenta = m.cuenta and c.tipo = 'apertura' and pa.lado = 'libro'
                                    and pa.descripcion ~ ('#' || f.num || '([^0-9]|$)')))
               order by 5 desc, f.fecha desc, f.id
               limit 5) f;
    end if;
    return jsonb_strip_nulls(jsonb_build_object(
      'motivo', 'devolucion', 'regla', 'R9',
      'texto', case when v_lista is null and v_part is not null and v_part->0->>'llamar' = 'fn_banco_clasificar'
                    then 'Un depósito devuelto o revertido, sin un cobro en la app por ese monto: ¿el cheque de una factura de '
                         'QuickBooks (cobrada antes del corte)? Vuelve a quedar por cobrar contra su partida (la cuenta por cobrar '
                         'de esa factura, con su motivo). No es un gasto del banco ni baja el ingreso.'
                    when v_lista is null and v_part is null
                    then 'Un depósito devuelto o revertido, y no encuentro un cobro vigente por ese monto en los últimos 90 días: '
                         '¿de cuál es? (fn_banco_devolver con su cobro; si el depósito era de varios cheques y su cobro los junta, '
                         'con la aplicación del que rebotó; si es de una factura de QuickBooks, fn_banco_clasificar con '
                         '{"cuenta": "' || v_cxcb || '", "factura_id": …} y su motivo). No es un gasto del banco.'
                    when v_lista is null
                    then 'Un depósito devuelto: el cheque de un depósito de varios, y su cobro los junta. Se devuelve el cobro en '
                         'esta fecha y lo que no rebotó se registra otra vez el mismo día (lo que no rebotó sigue cobrado; lo del '
                         'cheque que rebotó vuelve a quedar por cobrar, aunque sea de la misma factura). No es un gasto del banco.'
                    else 'Un depósito devuelto o revertido: se devuelve su cobro en esta fecha (la factura vuelve a quedar por '
                         'cobrar). No es un gasto del banco.' end,
      'opciones', case when v_lista is not null or v_part is not null
                       then coalesce(v_lista, '[]'::jsonb) || coalesce(v_part, '[]'::jsonb) end));
  end if;

  -- 3b. (14-dic-2026, C-F36) LA COMISIÓN DE QUICKBOOKS PAYMENTS: el cargo
  -- «TRAN FEE» de Intuit («ORIG CO NAME:INTUIT … CO ENTRY DESCR:TRAN FEE
  -- …») es lo que QuickBooks se queda por los pagos en línea de los
  -- clientes: el pago llega ENTERO en su depósito y la comisión, aparte, en
  -- este cargo (a menudo el mismo día). Una regla FIJA DE PROPUESTA, como
  -- la de los intereses de la tarjeta: una sola opción, a la cuenta de los
  -- cargos del banco (la del descriptor «cargo_banco»: 6130, «Cargos
  -- bancarios y comisiones de tarjeta»), sin obra; NUNCA entra sola (la
  -- regla fija que postea, R7, pide el tipo FEE o SRVCHG del banco y su
  -- descriptor, y esto es un ACH). Su motivo sigue siendo el de un cargo
  -- «sin ticket»: la Bandeja nueva ya lo junta con los demás de su
  -- comercio («Intuit · comisiones de tarjeta»), lo que Edgar le enseñó
  -- vale igual, y se acepta con su toque; aquí solo se le añade su opción y
  -- su texto. Antes salía «sin ticket», sin ningún botón. Va antes que el
  -- cargo del banco por su descriptor (4): si Edgar ajustó ese patrón y
  -- también lo nombra, esto dice qué es (va a la misma cuenta).
  if m.monto < 0 and v_qb is not distinct from 'comision' then
    v_cta := coalesce(k->'dest'->>'cargo_banco', '6130');
    return jsonb_build_object(
      'motivo', 'sin_ticket', 'regla', 'R10', 'pago_qb', jsonb_build_object('clase', 'comision'),
      'texto', format('Comisión de QuickBooks Payments: lo que QuickBooks se queda por los pagos en línea de tus clientes (cada pago '
                      'llega entero en su depósito, y la comisión, aparte, en este cargo). Va a %s (%s), sin obra. No entra solo: '
                      'confírmalo.', v_cta, coalesce((select c.nombre from cuentas c where c.codigo = v_cta), 'sin nombre')),
      'opciones', jsonb_build_array(jsonb_build_object('texto', 'Comisión de QuickBooks Payments · ' || v_cta,
                                     'llamar', 'fn_banco_clasificar',
                                     'args', jsonb_build_object('p_movimiento', m.id,
                                                                'p_lineas', jsonb_build_array(jsonb_build_object(
                                                                  'cuenta', v_cta,
                                                                  'memo', left('Comisión de QuickBooks Payments · '
                                                                               || coalesce(m.descripcion, ''), 200)))))));
  end if;

  -- 4. Un cargo del banco o de la tarjeta que la regla fija no tomó (el tipo
  -- del banco no lo confirma): se propone.
  if m.monto < 0 and coalesce(v_txt ~* (k->'pat'->>'cargo_banco'), false) then
    v_cta := k->'dest'->>'cargo_banco';
    return jsonb_build_object(
      'motivo', 'cargo_banco', 'regla', 'R7',
      'texto', format('Parece un cargo del banco o de la tarjeta (%s), pero el tipo del banco (%s) no lo confirma: confírmalo.',
                      v_cta, coalesce(m.tipo_banco, 'sin tipo')),
      'opciones', jsonb_build_array(jsonb_build_object('texto', 'Cargo del banco · ' || v_cta, 'llamar', 'fn_banco_clasificar',
                                     'args', jsonb_build_object('p_movimiento', m.id,
                                                                'p_lineas', jsonb_build_array(jsonb_build_object('cuenta', v_cta))))));
  end if;

  -- 5. Intereses: los que paga el banco (4910) y los que cobra la tarjeta (7100).
  if v_tipo = 'banco' and m.monto > 0 and (m.tipo_banco = 'INT' or coalesce(v_txt ~* (k->'pat'->>'interes'), false)) then
    v_cta := k->'dest'->>'interes';
    return jsonb_build_object(
      'motivo', 'interes', 'regla', 'R7',
      'texto', format('Parecen intereses del banco (%s), pero el tipo y la descripción no lo dicen los dos: confírmalo.', v_cta),
      'opciones', jsonb_build_array(jsonb_build_object('texto', 'Intereses · ' || v_cta, 'llamar', 'fn_banco_clasificar',
                                     'args', jsonb_build_object('p_movimiento', m.id,
                                                                'p_lineas', jsonb_build_array(jsonb_build_object('cuenta', v_cta))))));
  end if;
  if v_tipo = 'tarjeta' and m.monto < 0 and (m.tipo_banco = 'INT' or coalesce(v_txt ~* (k->'pat'->>'interes_tarjeta'), false)) then
    v_cta := k->'dest'->>'interes_tarjeta';
    return jsonb_build_object(
      'motivo', 'interes_tarjeta', 'regla', 'R10',
      'texto', format('Intereses de la tarjeta: %s.', v_cta),
      'opciones', jsonb_build_array(jsonb_build_object('texto', 'Intereses · ' || v_cta, 'llamar', 'fn_banco_clasificar',
                                     'args', jsonb_build_object('p_movimiento', m.id,
                                                                'p_lineas', jsonb_build_array(jsonb_build_object('cuenta', v_cta))))));
  end if;

  -- 6. Retiro de cajero: pregunta, nunca automático. (Ronda 4b: «para mí»
  -- es una distribución, patrimonio del accionista: pide su motivo escrito,
  -- como todo lo que va del banco al patrimonio sin una cuenta personal
  -- dada de alta que lo diga. Antes entraba a 3200 con solo pulsarlo.)
  if v_tipo = 'banco' and m.monto < 0 and (m.tipo_banco = 'ATM' or coalesce(v_txt ~* (k->'pat'->>'cajero'), false)) then
    return jsonb_build_object(
      'motivo', 'cajero', 'regla', 'R5',
      'texto', '¿Caja chica o para ti? Un retiro de cajero no es gasto: entra a la caja chica (1050) y cada compra en efectivo sale '
               'de ahí con su ticket; o es para Edgar (3200, distribución: con su motivo escrito).',
      'opciones', jsonb_build_array(
        jsonb_build_object('texto', 'Caja chica · ' || (k->>'caja'), 'llamar', 'fn_banco_clasificar',
                           'args', jsonb_build_object('p_movimiento', m.id,
                                                      'p_lineas', jsonb_build_array(jsonb_build_object('cuenta', k->>'caja')))),
        jsonb_build_object('texto', 'Para mí · 3200 (con su motivo)', 'llamar', 'fn_banco_clasificar',
                           'pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
                           'args', jsonb_build_object('p_movimiento', m.id,
                                                      'p_lineas', jsonb_build_array(jsonb_build_object('cuenta', '3200'))))));
  end if;

  -- 7. Un Zelle de Edgar: aporte o préstamo del accionista, nunca ingreso.
  -- (Ronda 4b: con su motivo escrito: un Zelle no trae el número de una
  -- cuenta personal dada de alta.)
  if v_tipo = 'banco' and m.monto > 0 and coalesce(v_txt ~* (k->'pat'->>'zelle_edgar'), false) then
    return jsonb_build_object(
      'motivo', 'aporte_edgar', 'regla', 'R2',
      'texto', 'Dinero de Edgar a la empresa: una aportación (3100) o un préstamo del accionista (2900), con su motivo escrito. '
               'Nunca ingreso.',
      'opciones', jsonb_build_array(
        jsonb_build_object('texto', 'Préstamo del accionista · 2900 (con su motivo)', 'llamar', 'fn_banco_clasificar',
                           'pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
                           'args', jsonb_build_object('p_movimiento', m.id,
                                                      'p_lineas', jsonb_build_array(jsonb_build_object('cuenta', '2900')))),
        jsonb_build_object('texto', 'Aportación · 3100 (con su motivo)', 'llamar', 'fn_banco_clasificar',
                           'pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
                           'args', jsonb_build_object('p_movimiento', m.id,
                                                      'p_lineas', jsonb_build_array(jsonb_build_object('cuenta', '3100'))))));
  end if;

  -- 8. La cuota de un préstamo. Primero, la cuota que YA está registrada
  -- sin su movimiento (con el statement del prestamista, antes que el
  -- banco) por ese monto: casar con ella, nunca registrar otra. Después, por
  -- su descriptor, la cuota nueva con su partición.
  if v_tipo = 'banco' and m.monto < 0 then
    select jsonb_agg(jsonb_build_object('texto', format('Es la cuota de %s del %s (ya registrada, %s): casar con ella', p.prestamista,
                                                        q.fecha, a.numero),
                                        'llamar', 'fn_banco_casar_con',
                                        'args', jsonb_build_object('p_movimiento', m.id,
                                                                   'p_con', jsonb_build_object('asiento', q.asiento_id)))
                     -- (ronda 5b: la de su fecha primero, con el coste del casado
                     -- solo: un día de retraso del banco cuesta 1, uno de adelanto 3)
                     order by (case when q.fecha <= m.fecha then m.fecha - q.fecha else 3 * (q.fecha - m.fecha) end), q.fecha)
      into v_cuota
      from prestamo_cuotas q
      join prestamos p on p.id = q.prestamo_id
      join asientos a on a.id = q.asiento_id
     where q.anulada_el is null and q.movimiento_id is null and q.monto = -m.monto and p.cuenta_banco = m.cuenta
       and q.fecha between m.fecha - 60 and m.fecha + 3
       and exists (select 1 from asiento_lineas l
                    where l.asiento_id = q.asiento_id and l.cuenta = m.cuenta
                      and not exists (select 1 from banco_casado_lineas cl
                                       where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente));
    select count(*), min(x->>'id') into v_n, v_pid
      from jsonb_array_elements(k->'prestamos') x
     where x->>'cuenta_banco' = m.cuenta
       and (((x->>'descriptor') is not null and v_txt ~* (x->>'descriptor'))
            -- (ronda 4c: o el banco nombra el número de su cuenta, dado de
            -- alta como de la empresa: EL CRITERIO, una deuda propia)
            or (v_ol->>'tipo' = 'deuda' and v_ol->>'cuenta' in (x->>'cuenta', x->>'cuenta_largo')));
    if v_cuota is not null then
      return jsonb_build_object(
        'motivo', 'cuota_prestamo', 'regla', 'R8',
        'texto', 'La cuota de este préstamo ya está registrada (con el statement del prestamista) y espera su cargo del banco: '
                 'cásalo con ella. Registrar otra la pondría dos veces (capital e interés).'
                 || case when jsonb_array_length(v_cuota) > 1
                         then ' Hay varias por ese monto esperando su cargo: la de su fecha va primero.' else '' end,
        'opciones', v_cuota);
    end if;
    -- (Ronda 4) LA CUOTA YA REGISTRADA POR OTRO MONTO (a 10 días o menos): el
    -- banco cobró la cuota redondeada (1,050.00 por 1,029.33) o con un
    -- recargo. Es ESA cuota: se casa con ella y la diferencia va a capital
    -- (lo pagado de más) o a interés (un recargo), según su statement; la
    -- registrada se anula y se registra otra vez con el cargo. Antes la
    -- bandeja no la nombraba y sus botones registraban OTRA cuota: el
    -- capital bajaba dos veces y la primera quedaba «en circulación» para
    -- siempre.
    select jsonb_agg(x.o order by x.d, x.fecha, x.n), bool_or(x.post) into v_cuota, v_post
      from (select abs(q.fecha - m.fecha) as d, q.fecha, n.n,
                   exists (select 1 from prestamo_cuotas q2
                            where q2.prestamo_id = q.prestamo_id and q2.anulada_el is null and q2.fecha > q.fecha) as post,
                   jsonb_build_object(
                     'texto', format('Es la cuota de %s del %s (registrada por %s; el banco cobró %s): %s', p.prestamista, q.fecha,
                                     q.monto, -m.monto,
                                     case n.n when 1 then format('la diferencia (%s) a capital', -m.monto - q.monto)
                                              else format('la diferencia (%s) a interés (un recargo, según el statement)',
                                                          -m.monto - q.monto) end),
                     'llamar', 'fn_banco_casar_con',
                     'args', jsonb_build_object('p_movimiento', m.id,
                                                'p_con', jsonb_build_object('cuota', q.id,
                                                                            'diferencia', case n.n when 1 then 'capital' else 'interes' end))) as o
              from prestamo_cuotas q
              join prestamos p on p.id = q.prestamo_id
              cross join (values (1), (2)) as n(n)
             where q.anulada_el is null and q.movimiento_id is null and q.monto <> -m.monto and p.cuenta_banco = m.cuenta
               and q.fecha between m.fecha - 10 and m.fecha + 10
               -- (ronda 5b: de cada préstamo, solo su cuota más cercana en
               -- fecha: en una semanal, ±10 días son también la cuota anterior
               -- y la siguiente, y el botón de la vecina la anulaba y la
               -- registraba otra vez con la fecha del cargo)
               and not exists (select 1 from prestamo_cuotas q2
                                where q2.prestamo_id = q.prestamo_id and q2.anulada_el is null and q2.movimiento_id is null
                                  and q2.monto <> -m.monto and q2.fecha between m.fecha - 10 and m.fecha + 10
                                  and (case when q2.fecha <= m.fecha then m.fecha - q2.fecha else 3 * (q2.fecha - m.fecha) end)
                                      < (case when q.fecha <= m.fecha then m.fecha - q.fecha else 3 * (q.fecha - m.fecha) end))
               and q.capital + (-m.monto - q.monto) * (case n.n when 1 then 1 else 0 end) >= 0
               and q.interes + (-m.monto - q.monto) * (case n.n when 2 then 1 else 0 end) >= 0
               -- (ronda 5: a capital solo sin cuotas posteriores —su saldo las
               -- movería—; a interés, siempre)
               and (n.n = 2 or not exists (select 1 from prestamo_cuotas q2
                                            where q2.prestamo_id = q.prestamo_id and q2.anulada_el is null and q2.fecha > q.fecha))
               and exists (select 1 from asiento_lineas l
                            where l.asiento_id = q.asiento_id and l.cuenta = m.cuenta
                              and not exists (select 1 from banco_casado_lineas cl
                                               where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente))) x;
    if v_cuota is not null then
      return jsonb_build_object(
        'motivo', 'cuota_prestamo', 'regla', 'R8',
        'texto', 'La cuota de este préstamo ya está registrada, por otro monto, y espera su cargo del banco: es ella (la cuota '
                 'redondeada, o con un recargo). Cásalo con ella: la diferencia va a capital o a interés, según el statement '
                 'del prestamista. Registrar otra la pondría dos veces.'
                 || case when coalesce(v_post, false)
                         then ' Con una cuota posterior ya registrada, la diferencia solo puede ir a interés (a capital movería el '
                              'saldo de las que siguen): si va a capital, anula antes la posterior desde el SQL Editor '
                              '(fn_prestamo_cuota_anular, con su motivo; de la última hacia atrás), pulsa, y vuelve a registrarla.'
                         else '' end,
        'opciones', v_cuota);
    end if;
    if v_n = 1 then
      select p.* into v_p from prestamos p where p.id = v_pid::uuid;
      v_part := fn_prestamo_particion(v_p.id, m.fecha, -m.monto);
      -- Un pago que la fórmula no sabe repartir (a días de la cuota
      -- anterior: un abono aparte; o menos que la cuota) pide el statement.
      -- El abono solo a capital, al final y solo a días de la cuota.
      if coalesce((v_part->>'pide_statement')::boolean, false) then
        return jsonb_build_object(
          'motivo', 'cuota_prestamo', 'regla', 'R8',
          'texto', format('Un pago a %s que la fórmula no sabe repartir (%s). Regístralo con el capital y el interés del statement '
                          'del prestamista (fn_prestamo_cuota con p_capital y p_interes)%s.', v_p.prestamista, v_part->>'aviso',
                          case when v_part->>'aviso' like 'a % días de la cuota%'
                               then '; un abono solo a capital (un «principal only») va entero a capital' else '' end),
          'particion', v_part,
          'opciones', jsonb_build_array(
            jsonb_build_object('texto', format('Con el capital y el interés del statement de %s', v_p.prestamista),
                               'llamar', 'fn_prestamo_cuota', 'pide', jsonb_build_array('p_capital', 'p_interes'),
                               'args', jsonb_build_object('p_prestamo', v_p.id, 'p_movimiento', m.id)))
            || case when v_part->>'aviso' like 'a % días de la cuota%'
                    then jsonb_build_array(
                           jsonb_build_object('texto', format('Abono solo a capital de %s (todo a capital, sin interés)', v_p.prestamista),
                                              'llamar', 'fn_prestamo_cuota',
                                              'args', jsonb_build_object('p_prestamo', v_p.id, 'p_movimiento', m.id,
                                                                         'p_capital', (-m.monto)::text, 'p_interes', '0.00')))
                    else '[]'::jsonb end);
      end if;
      -- (Ronda 4) La cuota del mes con un extra a capital en el mismo cargo:
      -- la fórmula (el interés del mes; el resto, con el extra, a capital).
      if v_part ? 'extra' then
        -- (Ronda 5) Un extra CHICO (menos del 10 % de la cuota: 36.68 sobre
        -- 733.56, 25.00 sobre 300.00) es casi siempre un recargo por pagar
        -- tarde, no un abono a capital: va primero como recargo (a interés,
        -- un gasto) y los dos botones piden su motivo; a capital sin motivo,
        -- solo un extra grande (y el recargo, tercero). Antes 25.00 de más
        -- bajaban el capital con un botón sin motivo y ningún cuadre lo veía.
        v_extra := (v_part->>'extra')::numeric;
        v_chico := v_extra < round(v_p.cuota * 0.10, 2);
        v_o_cap := jsonb_build_object('texto', format('Cuota de %s más %s a capital (un abono extra)', v_p.prestamista, v_part->>'extra'),
                                      'llamar', 'fn_prestamo_cuota',
                                      'args', jsonb_build_object('p_prestamo', v_p.id, 'p_movimiento', m.id));
        v_o_st  := jsonb_build_object('texto', format('Con el capital y el interés del statement de %s', v_p.prestamista),
                                      'llamar', 'fn_prestamo_cuota', 'pide', jsonb_build_array('p_capital', 'p_interes'),
                                      'args', jsonb_build_object('p_prestamo', v_p.id, 'p_movimiento', m.id));
        v_o_rec := case when v_p.cuota - (v_part->>'interes')::numeric >= 0
                        then jsonb_build_object('texto', format('Cuota de %s con un recargo de %s (a interés, un gasto; con su motivo)',
                                                                v_p.prestamista, v_part->>'extra'),
                                                'llamar', 'fn_prestamo_cuota', 'pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
                                                'args', jsonb_build_object('p_prestamo', v_p.id, 'p_movimiento', m.id,
                                                                           'p_capital', (v_p.cuota - (v_part->>'interes')::numeric)::text,
                                                                           'p_interes', ((v_part->>'interes')::numeric + v_extra)::text)) end;
        v_chico := v_chico and v_o_rec is not null;
        return jsonb_build_object(
          'motivo', 'cuota_prestamo', 'regla', 'R8',
          'texto', format('Cuota del préstamo de %s con %s de más (%s): %s. Si tienes el statement del prestamista, manda él.',
                          v_p.prestamista, v_part->>'extra', v_part->>'aviso',
                          case when v_chico
                               then 'tan poco es casi siempre un recargo por pagar tarde (a interés, un gasto), no un abono a capital: '
                                    'di cuál es, con su motivo'
                               else format('la fórmula pone el interés %s y lo demás a capital',
                                           fn_prestamo_periodo(v_p.cuotas_al_anio, 'del')) end),
          'particion', v_part,
          'opciones', case when v_chico then jsonb_build_array(v_o_rec, fn_banco_opcion_motivo(v_o_cap), v_o_st)
                           else jsonb_build_array(v_o_cap, v_o_st)
                                || case when v_o_rec is not null then jsonb_build_array(v_o_rec) else '[]'::jsonb end end);
      end if;
      return jsonb_build_object(
        'motivo', 'cuota_prestamo', 'regla', 'R8',
        'texto', format('Cuota del préstamo de %s: la partición que da la fórmula está abajo; si tienes el statement del '
                        'prestamista, manda él (capital e interés).', v_p.prestamista),
        'particion', v_part,
        'opciones', jsonb_build_array(jsonb_build_object('texto', 'Cuota de ' || v_p.prestamista, 'llamar', 'fn_prestamo_cuota',
                                       'args', jsonb_build_object('p_prestamo', v_p.id, 'p_movimiento', m.id))));
    end if;
  end if;

  -- 9. Dinero entre cuentas propias (el pago de una tarjeta, el pase a la
  -- reserva). En su DIRECCIÓN: de un banco a otro banco o a una tarjeta;
  -- una tarjeta que manda dinero a un banco (un adelanto de efectivo) no se
  -- supone nunca. Los descriptores, en la descripción del banco (NAME), y
  -- con su señal: en el banco, el nombre del emisor de la tarjeta
  -- (pago_tarjeta) o los 4 últimos de una tarjeta de la empresa; en la
  -- tarjeta, que el abono dice que es un pago (pago_recibido). Antes todo
  -- abono en una tarjeta era «dinero entre cuentas propias» y la bandeja
  -- solo ofrecía transferencias: la devolución de Home Depot, confirmada
  -- «desde 1010», dejaba el costo sin bajar y a Chase con un cargo en
  -- circulación que el banco no iba a traer nunca. Un abono sin esa señal
  -- es la devolución de una compra (12, abajo). (Ronda 4c: la señal y EL
  -- CRITERIO se leen arriba, una vez.)
  -- (Ronda 4) LA OTRA CUENTA que nombra la transferencia («TO CHK ...7781»),
  -- en NAME (si el banco lo cortó —«...778»—, en la nota que trae entera).
  -- (Ronda 4b) Y QUÉ ES ESE NÚMERO (fn_banco_otro_lado; también la tarjeta
  -- que nombra el pago de una tarjeta): de una cuenta de la empresa (su
  -- estado de cuenta, su tarjeta, su nombre en QuickBooks); una cuenta
  -- personal de Edgar que él dio de alta (fn_banco_cuenta_personal, o su
  -- tarjeta personal dada de alta en 2900); o un número que no se conoce.
  -- Solo la personal dada de alta se propone como patrimonio del
  -- accionista sin motivo. Un número que no se conoce NO es personal por
  -- defecto —la reserva recién abierta antes de su primer estado de
  -- cuenta, una tarjeta nueva, la línea de crédito, un préstamo, una cuenta
  -- de ahorro en otro banco—: «cuenta_desconocida», cada opción pide su
  -- motivo y el texto dice cómo darlo de alta (como de la empresa o como
  -- personal). Antes todo número que no era de la empresa se daba por la
  -- cuenta personal de Edgar: el primer pase a la reserva salía
  -- «distribución · 3200» sin motivo (5,000.00 a 3200, y nada lo decía
  -- cuando llegaba el estado de cuenta de la reserva), y el depósito desde
  -- la personal por el mismo monto que una factura abierta dejaba el
  -- control en rojo (cuadre 52) con solo pulsar su botón.
  -- (Ronda 4c) Y CON EL CRITERIO ENTERO: la transferencia SIN número que
  -- nombra a alguien («TO EDGAR M PERSONAL», «FROM EDGAR M MARTINEZ») no se
  -- supone entre cuentas propias: «otro_lado_nombrado» en un retiro, y en
  -- un depósito sus cuentas propias y el patrimonio, todo con su motivo; la
  -- DEUDA PROPIA dada de alta por su número (la línea de crédito, un
  -- préstamo) es su pago o su desembolso, contra su cuenta y sin motivo
  -- («deuda_propia»); y un retiro que así nombra a un proveedor es su pago
  -- (10, abajo).
  -- (lo personal, lo desconocido y lo nombrado, en un banco)
  v_otra := case when v_tipo = 'banco' then v_ol->>'ultimos4' end;
  v_otra_cta := case when v_tipo = 'banco' and v_ol->>'clase' = 'propia' then v_ol->>'cuenta' end;
  v_personal := v_tipo = 'banco' and coalesce(v_ol->>'clase' = 'personal', false);
  v_desconocida := v_tipo = 'banco' and coalesce(v_ol->>'clase' = 'desconocida', false);
  v_nombrado := v_tipo = 'banco' and v_ol->>'clase' = 'tercero' and coalesce((v_ol->>'transferencia')::boolean, false);
  v_deuda_cta := case when v_tipo = 'banco' and v_ol->>'clase' = 'propia' and v_ol->>'tipo' = 'deuda' then v_ol->>'cuenta' end;
  v_prov_nombrado := v_nombrado and m.monto < 0
                     and exists (select 1 from jsonb_array_elements(k->'proveedores') p
                                  where jsonb_typeof(p->'pats') = 'array'
                                    and exists (select 1 from jsonb_array_elements_text(p->'pats') t(pat)
                                                 where position(t.pat in ' ' || v_txt || ' ') > 0));
  if v_personal or v_desconocida or v_nombrado then
    v_pm := case when v_desconocida or v_nombrado then ' (con su motivo)' else '' end;
    -- (¿el número es de una tarjeta, no de una cuenta? el pago de una tarjeta)
    v_es_tj := v_otra is not null and coalesce(fn_banco_otra_cuenta(v_dn), fn_banco_otra_cuenta(fn_banco_norm(m.memo))) is null;
    -- (la tarjeta personal de Edgar dada de alta en 2900, para sus tickets:
    -- pagarla baja lo que la empresa le debe)
    v_t2900 := v_personal and exists (select 1 from tarjetas t join cuentas c on c.codigo = t.cuenta
                                       where t.ultimos4 = v_otra and t.activa and c.tipo = 'pasivo'
                                         and c.etiqueta_fiscal = 'accionista');
    v_quien := case when v_personal then format('su cuenta ····%s, %s', v_otra, v_ol->>'nombre')
                    when v_nombrado then format('«%s», que el banco nombra sin número de cuenta', v_ol->>'nombra')
                    else format('¿su cuenta personal? ····%s, sin dar de alta', v_otra) end;
    -- (cómo dar de alta el número: lo que dice el texto de la desconocida)
    if v_desconocida then
      v_alta := format('Si es de la empresa (la reserva recién abierta, una cuenta nueva, una tarjeta nueva, la línea de crédito, un '
                       'préstamo, una cuenta de ahorro en otro banco), da de alta su número: %s; y vuelve a «Casar»: se propone como '
                       'lo que es (dinero entre cuentas propias; de la línea de crédito o de un préstamo, su pago o su desembolso), '
                       'sin motivo. Si es tu cuenta personal, dala de alta desde el SQL Editor (select fn_banco_cuenta_personal(''%s'', '
                       '''el nombre de la cuenta'');) y se propone como lo que es (préstamo, aportación o distribución), sin motivo. '
                       'Mientras tanto, cada opción pide su motivo escrito: nada va al patrimonio del accionista ni a otra cuenta '
                       'propia sin decir por qué.',
                       case when v_es_tj
                            then format('si es una tarjeta de la empresa, dala de alta en su cuenta (select fn_tarjeta_alta(''%s'', '
                                        '''2100-…'', ''el titular'');) o sube su estado de cuenta', v_otra)
                            else format('sube su estado de cuenta (su número queda), o confírmalo antes con un lote vacío a su cuenta '
                                        'del plan desde el SQL Editor (select fn_banco_importar_filas(''{"origen": "mano", "cuenta": '
                                        '"1030", "ultimos4": "%s", "confirmo_cuenta": true, "nombre": "su número ····%s", "filas": '
                                        '[]}''); con la cuenta que sea: 1030 es la reserva, 2510 la línea de crédito, 2520 o 2530 un '
                                        'préstamo de vehículo)', v_otra, v_otra) end,
                       v_otra);
    end if;
    v_pers := (select jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                         'texto', x.texto || v_pm, 'llamar', 'fn_banco_clasificar',
                         'pide_motivo', case when v_desconocida or v_nombrado then true end,
                         'pide', case when v_desconocida or v_nombrado then jsonb_build_array('p_motivo') end,
                         'args', jsonb_build_object('p_movimiento', m.id, 'p_lineas',
                                   jsonb_build_array(jsonb_build_object('cuenta', x.cuenta,
                                     'memo', left(case when v_otra is not null
                                                       then case when m.monto < 0 then 'A la cuenta ····' else 'Desde la cuenta ····' end
                                                            || v_otra
                                                       else case when m.monto < 0 then 'A «' else 'Desde «' end
                                                            || (v_ol->>'nombra') || '»' end
                                                  || ' · ' || coalesce(m.descripcion, ''), 200))))))
                       order by x.n)
                 from (values (case when v_t2900 then 3 else 1 end, '3200',
                               format('Para Edgar (%s): distribución · 3200', v_quien), m.monto < 0),
                              (2, '1130', 'Préstamo al accionista · 1130 (se lo devuelve)', m.monto < 0),
                              (case when v_t2900 then 1 else 3 end, '2900',
                               case when v_t2900
                                    then format('Pago de su tarjeta personal ····%s (sus tickets de la empresa van a 2900): baja lo '
                                                'que la empresa le debe · 2900', v_otra)
                                    else 'La empresa le devuelve lo que le prestó · 2900' end, m.monto < 0),
                              (1, '2900', format('De Edgar (%s): préstamo del accionista · 2900', v_quien), m.monto > 0),
                              (2, '3100', 'Aportación · 3100', m.monto > 0),
                              (3, '1130', 'Devuelve lo que la empresa le prestó · 1130', m.monto > 0)) as x(n, cuenta, texto, va)
                where x.va);
  end if;
  -- (Ronda 4c) LA DEUDA PROPIA (EL CRITERIO: la línea de crédito o un
  -- préstamo, dados de alta por su número con un lote vacío): un retiro es
  -- su pago y un depósito su desembolso, contra su cuenta, sin motivo (la
  -- cuota de un préstamo registrado ya salió arriba, en 8). No es un gasto,
  -- ni un ingreso, ni dinero entre cuentas propias con estado de cuenta.
  if v_deuda_cta is not null then
    v_deuda := jsonb_build_array(jsonb_build_object(
                 'texto', format('%s %s (····%s) · %s', case when m.monto < 0 then 'Pago a' else 'Desembolso de' end,
                                 coalesce((select c.nombre from cuentas c where c.codigo = v_deuda_cta), v_deuda_cta), v_otra,
                                 v_deuda_cta),
                 'llamar', 'fn_banco_clasificar',
                 'args', jsonb_build_object('p_movimiento', m.id, 'p_lineas', jsonb_build_array(jsonb_build_object(
                           'cuenta', v_deuda_cta,
                           'memo', left(case when m.monto < 0 then 'A ' else 'De ' end || v_deuda_cta || ' ····' || v_otra || ' · '
                                        || coalesce(m.descripcion, ''), 200))))));
  end if;
  if (v_es_tr or v_es_pt or v_es_pr) and not v_prov_nombrado then
    -- (El otro lado de una transferencia que YA está en el libro, en su
    -- ventana, es un candidato: sale arriba, en 1.)
    -- a. el otro lado que YA está en el libro FUERA de esa ventana (la
    -- transferencia que puso el otro estado de cuenta, a 10 días o menos,
    -- en cualquier dirección: la Amex abona el viernes y Chase cobra el
    -- martes): se ofrece casar con ella, y otra transferencia solo con su
    -- motivo. Antes la bandeja decía «el otro lado todavía no llegó» y su
    -- único botón posteaba otra: el mismo pago dos veces. (Ronda 4c: si el
    -- movimiento que la posteó contradice a este —EL CRITERIO—, con su
    -- motivo.)
    select jsonb_agg(case when x.c is not null
                          then fn_banco_opcion_motivo(x.o) || jsonb_build_object('texto', (x.o->>'texto') || ' (con su motivo)')
                          else x.o end order by x.d, x.numero)
      into v_ya_tr
      from (select abs(l.fdoc - m.fecha) as d, l.numero,
                   jsonb_build_object(
                     'texto', format('Es el otro lado de la transferencia %s del %s (ya está en el libro)', l.numero, l.fdoc),
                     'llamar', 'fn_banco_casar_con',
                     'args', jsonb_build_object('p_movimiento', m.id,
                                                'p_con', jsonb_build_object('lineas', jsonb_build_array(
                                                  jsonb_build_object('asiento_id', l.asiento_id, 'orden', l.orden))))) as o,
                   fn_banco_lados_linea(m, l.asiento_id)->>'contradice' as c
              from fn_banco_lineas_libres(array[m.cuenta], m.fecha - 12) l
             where l.tr and l.monto = m.monto and l.fdoc between m.fecha - 10 and m.fecha + 10) x;
    -- b. el otro lado todavía pendiente, en otra cuenta propia
    select jsonb_agg(x.o order by x.d, x.fecha)
      into v_contra
      from (select abs(x.fecha - m.fecha) as d, x.fecha,
                   jsonb_strip_nulls(jsonb_build_object(
                                      'texto', format('Es la transferencia con %s del %s por %s (%s)', x.cuenta, x.fecha, x.monto,
                                                      coalesce(x.descripcion, ''))
                                               || case when x.dudoso then ' (con su motivo)' else '' end,
                                      'llamar', 'fn_banco_casar_con',
                                      -- (ronda 4b: si uno de los dos lados nombra una cuenta
                                      -- personal de Edgar dada de alta, u otra cuenta de la
                                      -- empresa, juntarlos pide su motivo: fn_banco_casar_con.
                                      -- Ronda 4c: con EL CRITERIO de los dos —fn_banco_lados—:
                                      -- también un número que no se conoce, o alguien que el
                                      -- banco nombra sin número)
                                      'pide_motivo', case when x.dudoso then true end,
                                      'pide', case when x.dudoso then jsonb_build_array('p_motivo') end,
                                      'args', jsonb_build_object('p_movimiento', m.id,
                                                                 'p_con', jsonb_build_object('movimiento', x.id)),
                                      -- (si su fecha dejaría partida una conciliación: qué reabrir antes)
                                      'bloqueo', fn_banco_tr_fecha(m.fecha, m.cuenta, x.fecha, x.cuenta, m.monto)->>'bloqueo')) as o
              from (select x.*,
                           fn_banco_lados(v_ol, m.cuenta, xo.ol, x.cuenta)->>'contradice' is not null as dudoso
                      from movimientos_banco x
                      cross join lateral (select fn_banco_otro_lado(x) as ol) xo
                     where x.estado = 'pendiente' and x.monto = -m.monto and x.fecha between m.fecha - 10 and m.fecha + 10
                       and x.cuenta <> m.cuenta) x
             where x.estado = 'pendiente' and x.monto = -m.monto and x.fecha between m.fecha - 10 and m.fecha + 10
               and x.cuenta = any (array(select jsonb_object_keys(k->'tipos'))) and x.cuenta <> m.cuenta
               and (x.posible_duplicado_de is null or x.duplicado = 'no_es_el_mismo')
               -- (ronda 4d: no el que la app registró como un cobro: abajo, d)
               and not exists (select 1 from cobros c where c.movimiento_id = x.id::text and c.estado = 'vigente')
               -- (ronda 4d: en su DIRECCIÓN, como R3: el lado que entra, del día
               -- en que sale a 10 días después; en una tarjeta, desde 7 días
               -- antes. Antes, ±10 días: a un depósito de la reserva del 3-nov
               -- se le ofrecía «la transferencia con 1010 del 9-nov», un retiro
               -- posterior)
               and case when m.monto < 0
                        then x.fecha between m.fecha - (case when k->'tipos'->>x.cuenta = 'tarjeta' then 7 else 0 end) and m.fecha + 10
                        else x.fecha between m.fecha - 10 and m.fecha + (case when v_tipo = 'tarjeta' then 7 else 0 end) end
               -- (ronda 4: si nombra la otra cuenta y su número es de otra)
               and (v_otra_cta is null or x.cuenta = v_otra_cta)
               -- (el otro lado, con su señal: el abono de la tarjeta que dice
               -- pago; el cargo del banco que nombra al emisor o la tarjeta)
               and case when m.monto < 0
                        then v_tipo = 'banco'
                             and case when k->'tipos'->>x.cuenta = 'tarjeta'
                                      then v_es_pt and coalesce(x.desc_norm ~* (k->'pat'->>'pago_recibido'), false)
                                      else v_es_tr end
                        else k->'tipos'->>x.cuenta = 'banco'
                             and case when v_tipo = 'tarjeta'
                                      then v_es_pr
                                           and (coalesce(x.desc_norm ~* (k->'pat'->>'pago_tarjeta'), false)
                                                or exists (select 1 from tarjetas t
                                                            where t.cuenta = m.cuenta and t.ultimos4 ~ '^[0-9]{4}$'
                                                              and x.desc_norm ~ ('(^| )' || t.ultimos4 || '( |$)')))
                                      else v_es_tr or coalesce(x.tipo_banco, '') = 'XFER'
                                           or coalesce(x.desc_norm ~* (k->'pat'->>'transferencia'), false) end end
             order by abs(x.fecha - m.fecha), x.fecha
             limit 5) x;
    -- c. a qué cuenta propia (o de cuál viene): se postea la transferencia
    -- y el otro lado, cuando llegue, casa con ella.
    -- (Ronda 4c: lo que pide el motivo, con la MISMA función que lo frena en
    -- fn_banco_transferencia —fn_banco_transferencia_motivo: su señal, EL
    -- CRITERIO, y lo pendiente de esa cuenta que dice que fue a otro sitio—;
    -- y una tarjeta solo si el retiro dice que es el pago de una tarjeta, o es
    -- la que nombra el banco. Antes «A 2100-2009» salía sin motivo en un pase
    -- «ONLINE TRANSFER TO EDGAR M PERSONAL» y, pulsado tal cual, fallaba.)
    select jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                       'texto', format('%s %s (%s)', case when m.monto < 0 then 'A' else 'Desde' end, x->>'codigo', x->>'nombre')
                                || case when dd.dud is not null then ' (con su motivo)' else '' end,
                       'llamar', 'fn_banco_transferencia',
                       -- (ronda 4: la que no es de la cuenta que nombra el banco,
                       -- o un banco que nunca trajo su estado de cuenta: con su
                       -- motivo, que fn_banco_transferencia exige. Ronda 4b:
                       -- con el otro lado ya leído, una vez por cuenta)
                       'pide_motivo', case when dd.dud is not null then true end,
                       'pide', case when dd.dud is not null then jsonb_build_array('p_motivo') end,
                       'args', jsonb_build_object('p_movimiento', m.id, 'p_cuenta', x->>'codigo'),
                       'bloqueo', fn_banco_tr_fecha(m.fecha, m.cuenta,
                                                    (select y.fecha from movimientos_banco y
                                                      where y.cuenta = x->>'codigo' and y.estado = 'pendiente' and y.monto = -m.monto
                                                        and y.fecha between m.fecha - 10 and m.fecha + 10
                                                        and (y.posible_duplicado_de is null or y.duplicado = 'no_es_el_mismo')
                                                      order by abs(y.fecha - m.fecha), y.fecha limit 1),
                                                    x->>'codigo', m.monto)->>'bloqueo'))
                     -- (ronda 4b: primero la cuenta que nombra el banco, si es
                     -- de la empresa: la que no pide motivo; ronda 4c: y las
                     -- que no piden motivo antes que las que sí)
                     order by (x->>'codigo') is distinct from v_otra_cta, dd.dud is not null, x->>'codigo')
      into v_dest
      from jsonb_array_elements(k->'propias') x
      cross join lateral (select fn_banco_transferencia_motivo(m, x->>'codigo', v_ol) as dud) dd
     where x->>'codigo' <> m.cuenta
       and case when v_tipo = 'banco' and m.monto < 0
                then (v_es_pt and x->>'tipo' = 'tarjeta') or (v_es_tr and x->>'tipo' = 'banco') or x->>'codigo' = v_otra_cta
                when v_tipo = 'banco' then (v_es_tr and x->>'tipo' = 'banco') or x->>'codigo' = v_otra_cta
                when m.monto > 0 then v_es_pr and x->>'tipo' = 'banco'
                else v_es_tr and x->>'tipo' = 'banco' end;
    if v_ya_tr is not null then
      return jsonb_build_object(
        'motivo', 'transferencia_otro_lado', 'regla', 'R3',
        'texto', 'Ya está en el libro la transferencia de este dinero (la puso el otro estado de cuenta, unos días antes o después: '
                 'un fin de semana, un festivo): cásalo con ella. Otra transferencia pondría el mismo dinero dos veces; solo con su '
                 'motivo.',
        'opciones', v_ya_tr
                    || coalesce((select jsonb_agg(o || jsonb_build_object('pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
                                                                         'texto', (o->>'texto')
                                                                                  || case when o->>'texto' like '%(con su motivo)' then ''
                                                                                          else ' (otra transferencia, con su motivo)' end))
                                   from jsonb_array_elements(coalesce(v_dest, '[]'::jsonb)) o), '[]'::jsonb));
    end if;
    -- d. (Ronda 4b) SU OTRO LADO YA SE CLASIFICÓ: el movimiento de la otra
    -- cuenta propia por el mismo dinero, que también dice transferencia o
    -- pago (el pase de 1010 que el banco nombra), se casó como CLASIFICADO
    -- —una distribución, un gasto—, no como transferencia. Es el primer
    -- pase a la reserva que se tomó por otra cosa antes de que llegara su
    -- estado de cuenta: se des-casa aquel (con su motivo: su asiento se
    -- reversa) y los dos casan solos. Otra transferencia dejaría a la otra
    -- cuenta con un cargo en circulación que su banco no va a traer nunca:
    -- solo con su motivo. Antes la bandeja ofrecía «Desde 1010» sin motivo y
    -- nada decía que el pase se había tomado por una distribución.
    -- (Ronda 4c: solo si los dos lados no se contradicen —EL CRITERIO,
    -- fn_banco_lados—. El pase a la cuenta personal de Edgar dada de alta no
    -- es el otro lado de la aportación que llegó a la reserva desde «EDGAR M
    -- MARTINEZ» y se clasificó a 3100: es «transferencia_personal», con sus
    -- botones al patrimonio. Antes este paso iba antes que lo personal y no
    -- miraba el otro lado: decía que des-casaras la aportación.)
    -- (Ronda 4d) Y SU OTRO LADO CASADO COMO EL COBRO DE UN CLIENTE: el
    -- depósito de la reserva que la app registró como el cobro de la #1103
    -- (fn_cobro_registrar con su movimiento) es el mismo dinero que este pase
    -- de Chase: se des-casa aquel y se anula su cobro. Antes solo se miraba
    -- lo clasificado: «A 1030» salía sin motivo y 1030 quedaba con el mismo
    -- dinero dos veces.
    -- (y el que todavía está PENDIENTE porque la app lo registró como el
    -- cobro de un cliente y EL CRITERIO no lo casó: se anula ese cobro, y los
    -- dos casan solos)
    select jsonb_agg(case when x.cobro is not null
                          then jsonb_build_object(
                                 'texto', format('Anular el cobro del %s por %s que la app registró con %s de %s del %s («%s»): es el otro '
                                                 'lado de esta transferencia (con su motivo)', x.cfecha, x.cmonto,
                                                 case when x.monto < 0 then 'el retiro' else 'el depósito' end, x.cuenta, x.fecha,
                                                 coalesce(x.descripcion, '')),
                                 'llamar', 'fn_cobro_anular', 'pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
                                 'args', jsonb_build_object('p_cobro', x.cobro))
                          else jsonb_build_object(
                                 'texto', format('Des-casar %s de %s del %s por %s («%s», %s): es el otro lado de esta transferencia%s',
                                                 case when x.monto < 0 then 'el retiro' else 'el depósito' end, x.cuenta,
                                                 x.fecha, x.monto, coalesce(x.descripcion, ''),
                                                 case when x.casado_clase = 'cobro' then 'casado como el cobro de un cliente'
                                                      else 'clasificado a ' || x.ctas end,
                                                 case when x.casado_clase = 'cobro' then ' (después anula su cobro: fn_cobro_anular)'
                                                      else '' end),
                                 'llamar', 'fn_banco_descasar', 'pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
                                 'args', jsonb_build_object('p_movimiento', x.id)) end
                     order by abs(x.fecha - m.fecha), x.fecha),
           string_agg(format('%s de %s del %s por %s («%s») %s%s',
                             case when x.monto < 0 then 'el retiro' else 'el depósito' end, x.cuenta, x.fecha, x.monto,
                             coalesce(x.descripcion, ''),
                             case when x.cobro is not null then format('la registró la app como el cobro del %s por %s', x.cfecha, x.cmonto)
                                  when x.casado_clase = 'cobro' then 'se casó como el cobro de un cliente'
                                  else 'se clasificó a ' || x.ctas end,
                             coalesce(' (' || x.numero || ')', '')), '; ' order by abs(x.fecha - m.fecha), x.fecha),
           array_agg(x.cuenta) filter (where x.cobro is not null)
      into v_clasif, v_clasif_txt, v_clasif_recl
      from (select y.* from (
              select x.id, x.cuenta, x.fecha, x.monto, x.descripcion, a.numero, x.casado_clase,
                     (select string_agg(distinct l.cuenta, ', ') from asiento_lineas l
                       where l.asiento_id = x.asiento_id and l.cuenta <> x.cuenta) as ctas,
                     null::uuid as cobro, null::date as cfecha, null::numeric as cmonto, x.tipo_banco, x.desc_norm, x.estado
                from movimientos_banco x
                join asientos a on a.id = x.asiento_id
               where x.estado = 'casado' and x.casado_clase in ('clasificado', 'cobro') and x.monto = -m.monto
                 and x.fecha between m.fecha - 10 and m.fecha + 10 and x.cuenta <> m.cuenta
              union all
              select x.id, x.cuenta, x.fecha, x.monto, x.descripcion, null, null, null, c.id, c.fecha, c.monto, x.tipo_banco,
                     x.desc_norm, x.estado
                from movimientos_banco x
                join cobros c on c.movimiento_id = x.id::text and c.estado = 'vigente'
               where x.estado = 'pendiente' and x.monto = -m.monto
                 and x.fecha between m.fecha - 10 and m.fecha + 10 and x.cuenta <> m.cuenta) y
             where y.cuenta = any (array(select jsonb_object_keys(k->'tipos')))
               and (v_otra_cta is null or y.cuenta = v_otra_cta)
               and (coalesce(y.tipo_banco, '') = 'XFER' or coalesce(y.desc_norm ~* (k->'pat'->>'transferencia'), false)
                    or coalesce(y.desc_norm ~* (k->'pat'->>'pago_tarjeta'), false)
                    or coalesce(y.desc_norm ~* (k->'pat'->>'pago_recibido'), false))
               and fn_banco_lados(v_ol, m.cuenta, fn_banco_otro_lado((select z from movimientos_banco z where z.id = y.id)), y.cuenta)
                   ->>'contradice' is null
             order by abs(y.fecha - m.fecha), y.fecha
             limit 3) x;
    if v_clasif is not null then
      return jsonb_build_object(
        'motivo', 'otro_lado_clasificado', 'regla', 'R3',
        'texto', format('Parece dinero entre cuentas propias, y su otro lado ya se casó como otra cosa: %s. Si es este mismo dinero (el '
                        'pase que se tomó por una distribución o un gasto antes de que llegara este estado de cuenta), des-casa aquel '
                        '(con su motivo: su asiento se reversa) y los dos casan solos como una transferencia. Otra transferencia, o '
                        'clasificar este, dejaría el mismo dinero dos veces o un cargo en circulación que el banco no va a traer '
                        'nunca: solo con su motivo. Si de verdad es otro dinero (el cobro de un cliente), dilo con su motivo.',
                        v_clasif_txt),
        -- (ronda 4d: sin la transferencia a la cuenta cuyo depósito o retiro
        -- reclama un cobro de la app: fn_banco_transferencia la frena hasta
        -- que se anule ese cobro, con o sin motivo; sería un botón que falla
        -- siempre)
        'opciones', v_clasif
                    || coalesce((select jsonb_agg(fn_banco_opcion_motivo(o) || jsonb_build_object(
                                                    'texto', (o->>'texto') || case when o->>'texto' like '%(con su motivo)' then ''
                                                                                   else ' (con su motivo)' end) order by n)
                                   from jsonb_array_elements(coalesce(v_dest, '[]'::jsonb)) with ordinality as x(o, n)
                                  where not coalesce(o->'args'->>'p_cuenta' = any (v_clasif_recl), false)), '[]'::jsonb));
    end if;
    v_tr := case when v_contra is not null or v_dest is not null then coalesce(v_contra, '[]'::jsonb) || coalesce(v_dest, '[]'::jsonb) end;
    -- (Ronda 4c) EL PAGO DE UNA DEUDA PROPIA (la línea de crédito, un
    -- préstamo sin su cuota registrada): a su cuenta, sin motivo; otra
    -- cuenta propia, con su motivo (fn_banco_dudosa: el banco nombra otra).
    if v_deuda is not null and m.monto < 0 then
      return jsonb_strip_nulls(jsonb_build_object(
        'motivo', 'deuda_propia', 'regla', 'R3', 'otro_lado', v_ol,
        'texto', format('Dinero a ····%s, %s (%s): una deuda de la empresa, dada de alta por su número. Es su pago: a %s, sin motivo (si '
                        'trae intereses o un cargo, sepáralos a su gasto: fn_banco_clasificar con las dos líneas). No es un gasto ni '
                        'dinero entre cuentas propias.', v_otra, v_deuda_cta,
                        coalesce((select c.nombre from cuentas c where c.codigo = v_deuda_cta), 'sin nombre'), v_deuda_cta),
        'opciones', v_deuda || coalesce(v_tr, '[]'::jsonb)));
    end if;
    -- (Ronda 4: el retiro a una cuenta que no es de la empresa: primero lo
    -- que es —una distribución o un préstamo al accionista—, y las cuentas
    -- propias, con su motivo. Ronda 4b: solo si es una cuenta personal de
    -- Edgar dada de alta; el número que no se conoce pregunta, y primero las
    -- cuentas propias: todo con su motivo.)
    if v_personal and m.monto < 0 then
      return jsonb_strip_nulls(jsonb_build_object(
        'motivo', 'transferencia_personal', 'regla', 'R3', 'otro_lado', v_ol,
        'texto', format('Dinero a una cuenta personal de Edgar (····%s, %s: la diste de alta como tuya): %s, nunca un gasto ni dinero '
                        'entre cuentas propias. Si de verdad es otra cosa, abajo, con su motivo.', v_otra, v_ol->>'nombre',
                        case when v_t2900
                             then 'el pago de su tarjeta personal (sus tickets de la empresa van a 2900, préstamo del accionista: '
                                  'pagarla baja lo que la empresa le debe), una distribución (3200) o un préstamo al accionista (1130)'
                             else 'una distribución (3200), un préstamo al accionista (1130) o lo que la empresa le devuelve de lo '
                                  'que le prestó (2900)' end),
        'opciones', v_pers || coalesce(v_tr, '[]'::jsonb)));
    end if;
    if v_desconocida and m.monto < 0 then
      return jsonb_strip_nulls(jsonb_build_object(
        'motivo', 'cuenta_desconocida', 'regla', 'R3', 'otro_lado', v_ol,
        'texto', format('Dinero a %s ····%s, que no conozco: no es de ningún estado de cuenta ni tarjeta de la empresa, ni la diste de '
                        'alta como tuya. No se supone personal. %s', case when v_es_tj then 'la tarjeta' else 'la cuenta' end, v_otra,
                        v_alta),
        'opciones', coalesce(v_tr, '[]'::jsonb) || v_pers));
    end if;
    -- (Ronda 4c) LA TRANSFERENCIA SIN NÚMERO QUE NOMBRA A ALGUIEN («ONLINE
    -- TRANSFER TO EDGAR M PERSONAL»): no se supone ni una cuenta propia ni
    -- la personal de Edgar. Todo con su motivo, y el pago a alguien se
    -- clasifica. Antes salía «transferencia_un_lado» con «A 1030» sin motivo
    -- (la reserva nunca lo iba a traer) y las tarjetas sin pide_motivo (su
    -- botón, pulsado tal cual, fallaba).
    if v_nombrado and m.monto < 0 then
      return jsonb_strip_nulls(jsonb_build_object(
        'motivo', 'otro_lado_nombrado', 'regla', 'R3', 'otro_lado', v_ol,
        'texto', format('Dinero a «%s», que el banco nombra sin número de cuenta: no se supone ni una cuenta propia ni tu cuenta '
                        'personal. Si es tu cuenta personal: una distribución (3200), un préstamo al accionista (1130) o lo que la '
                        'empresa le devuelve de lo que le prestó (2900); si es una cuenta de la empresa, la transferencia a ella: las '
                        'dos, con su motivo escrito. Si es el pago a alguien (un subcontratista, un proveedor), clasifícalo con su '
                        'cuenta y su obra (fn_banco_clasificar).', v_ol->>'nombra'),
        'opciones', coalesce(v_tr, '[]'::jsonb) || coalesce(v_pers, '[]'::jsonb)));
    end if;
    -- (Un depósito en un banco pasa primero por sus cobros y sus facturas,
    -- abajo: la transferencia es una opción más, nunca la única.)
    if v_tr is not null and not (v_tipo = 'banco' and m.monto > 0) then
      return jsonb_build_object(
        'motivo', 'transferencia_un_lado', 'regla', 'R3',
        'texto', case when v_contra is not null
                      then 'Es dinero entre cuentas propias (el pago de una tarjeta, el pase a la reserva) y su otro lado ya llegó: '
                           'cásalos (un asiento, sin gasto).'
                      else 'Parece dinero entre cuentas propias (el pago de una tarjeta, el pase a la reserva) y el otro lado todavía '
                           'no llegó. Confírmalo: se postea la transferencia (sin gasto), y el otro lado casará solo con ella '
                           'cuando llegue.' end
                 -- (Ronda 4: si su fecha dejaría partida la conciliación de una
                 -- de las dos cuentas, no se casa sola ni con el botón: se dice
                 -- antes qué reabrir.)
                 || coalesce(' Pero no se casa todavía: ' || (select o->>'bloqueo' from jsonb_array_elements(v_tr) o
                                                               where o ? 'bloqueo' limit 1) || '.', ''),
        'opciones', v_tr)
        || jsonb_strip_nulls(jsonb_build_object('bloqueo', (select o->>'bloqueo' from jsonb_array_elements(v_tr) o
                                                             where o ? 'bloqueo' limit 1)));
    end if;
  end if;

  -- 10. Un pago a un proveedor: su nombre o un alias en la descripción; o,
  -- SIN NOMBRE (fn_banco_pago_anonimo: un cheque o un ACH que no nombra a
  -- nadie, que no es una domiciliación), un pago cuyo monto cuadra con lo
  -- que se le debe (una partida, las más viejas hasta ahí, o todo); y si no
  -- cuadra, un ABONO a lo que se le debe (a lo más viejo) a cada proveedor
  -- que tiene abierto al menos eso. Antes un cheque sin nombre que abonaba
  -- parte de lo que se le debía a CED salía «sin ticket», sin botones y con
  -- el texto que manda a clasificar: clasificado a la obra, el material
  -- contaba dos veces y la deuda con CED seguía entera. Y lo que NOMBRA a
  -- alguien que no es un proveedor (un Zelle a un ayudante o a Edgar, el
  -- pago en línea a FPL, el seguro domiciliado) no es el abono de nadie: es
  -- un cargo sin ticket, con su camino (13).
  if m.monto < 0 then
    v_senal := fn_banco_cheque_num(m.cheque, m.descripcion) is not null
               or coalesce(m.tipo_banco, '') in ('CHECK', 'XFER', 'DIRECTDEBIT', 'PAYMENT')
               or coalesce(v_txt ~* '(BILL ?PAY|[[:<:]]ACH[[:>:]]|[[:<:]]PAYMENT[[:>:]]|[[:<:]]PMT[[:>:]]|EPAY|[[:<:]]WIRE[[:>:]]|[[:<:]]CHECK[[:>:]]|[[:<:]]CHK[[:>:]])', false);
    select jsonb_agg(x.o order by x.nombre) into v_lista
      from (select p->>'nombre' as nombre,
                   jsonb_build_object('texto', 'Pago a ' || (p->>'nombre'), 'proveedor', p->'id', 'llamar', 'fn_banco_pagar_proveedor',
                                      'args', jsonb_build_object('p_movimiento', m.id, 'p_proveedor', p->'id'),
                                      'partidas_abiertas', coalesce(p->'items', '[]'::jsonb)) as o
              from jsonb_array_elements(k->'proveedores') p
             where jsonb_typeof(p->'pats') = 'array'
               and exists (select 1 from jsonb_array_elements_text(p->'pats') t(pat)
                            where position(t.pat in ' ' || v_txt || ' ') > 0)) x;
    -- Una COMPRA con tarjeta (en una tarjeta, o con la débito en el banco:
    -- sin nada que diga pago) con el nombre de un proveedor casi siempre es
    -- una compra de mostrador (el ticket que falta), no el pago de su
    -- cuenta: se propone el pago primero solo si el monto cuadra con lo que
    -- se le debe; si no, va como cargo sin ticket, con el pago como otra
    -- opción. (Antes, en el banco, la compra con la débito salía como pago:
    -- bajaba la factura abierta del proveedor y la compra no llegaba nunca
    -- al costo de la obra.)
    if v_lista is not null and (v_tipo = 'tarjeta' or not v_senal)
       and not exists (select 1 from jsonb_array_elements(v_lista) o where fn_banco_cuadra(o->'partidas_abiertas', v_x)) then
      v_pagos := v_lista;
      v_lista := null;
    end if;
    if v_lista is null and v_pagos is null and v_tipo = 'banco' and v_senal
       and fn_banco_pago_anonimo(m.tipo_banco, m.cheque, m.descripcion, v_dn, v_txt) then
      select jsonb_agg(jsonb_build_object('texto', 'Pago a ' || (p->>'nombre'), 'proveedor', p->'id', 'llamar', 'fn_banco_pagar_proveedor',
                                          'args', jsonb_build_object('p_movimiento', m.id, 'p_proveedor', p->'id'),
                                          'partidas_abiertas', p->'items') order by p->>'nombre')
        into v_lista
        from jsonb_array_elements(k->'proveedores') p
       where fn_banco_cuadra(p->'items', v_x);
      v_sin_nombre := v_lista is not null;
      if v_lista is null then
        select jsonb_agg(jsonb_build_object('texto', format('Abono a %s (se le deben %s: a lo más viejo primero)', p->>'nombre',
                                                            p->>'debe'),
                                            'proveedor', p->'id', 'llamar', 'fn_banco_pagar_proveedor',
                                            'args', jsonb_build_object('p_movimiento', m.id, 'p_proveedor', p->'id'),
                                            'partidas_abiertas', p->'items') order by (p->>'debe')::numeric desc, p->>'nombre')
          into v_lista
          from jsonb_array_elements(k->'proveedores') p
         where coalesce((p->>'debe')::numeric, 0) >= v_x;
        v_abono := v_lista is not null;
      end if;
    end if;
    if v_lista is not null then
      return jsonb_build_object(
        'motivo', 'pago_proveedor', 'regla', 'R4',
        'texto', case when v_abono
                      then 'Un pago sin nombre (un cheque, un ACH) que no cuadra con ninguna partida: si es un abono a lo que se le '
                           'debe a un proveedor, se aplica a lo más viejo primero (fn_banco_pagar_proveedor); su gasto ya entró '
                           'con sus tickets, y al costo entraría dos veces. Si es otra cosa (la renta, una compra de contado '
                           'sin ticket), di de qué es con su motivo.'
                      when v_sin_nombre
                      then 'Un pago sin nombre (un cheque, un ACH) por lo mismo que se le debe a un proveedor: si es su pago, se '
                           'aplica a sus partidas abiertas de ' || v_cxp || ', las más viejas primero (también lo que traía '
                           'QuickBooks). Su gasto ya entró con sus tickets: nunca va otra vez al costo.'
                      when jsonb_array_length(v_lista) = 1
                      then 'Pago a un proveedor: se aplica a sus partidas abiertas de ' || v_cxp || ' (las más viejas primero, '
                           'también lo que traía QuickBooks, o las que elijas). Su gasto ya entró con sus tickets: nunca va otra '
                           'vez al costo.'
                      else 'Pago a un proveedor: la descripción nombra a más de uno; elige cuál.' end,
        'opciones', v_lista);
    end if;
  end if;

  -- 11. Un depósito: nunca a ingreso. Lo que ya está registrado: un cobro por
  -- ese monto (fuera de la ventana del cruce), o VARIOS cobros que suman el
  -- depósito (los cheques que Edgar anotó uno por factura y depositó
  -- juntos: antes el depósito salía «sin cobro», los mensajes llevaban a un
  -- anticipo y el mismo dinero entraba dos veces); el REEMBOLSO de un
  -- proveedor que nombra (contra lo que tiene a favor: fn_banco_pagar_proveedor);
  -- si no, las facturas abiertas que lo explican: una, con su retención,
  -- SOLO su retención (el cliente la libera después), dos que suman, o una
  -- de la que es una PARTE (un pago parcial: primero las de la obra o el
  -- cliente que nombra la descripción). Antes la retención liberada y el pago
  -- parcial salían «sin una factura abierta que lo explique», sin botones y
  -- con el texto llevando al anticipo: la retención se quedaba en 1120 para
  -- siempre y el cliente con un anticipo que no era.
  if v_tipo = 'banco' and m.monto > 0 then
    -- (las facturas abiertas, si el contexto llegó sin ellas)
    if not (k ? 'facturas') then
      k := k || jsonb_build_object('facturas', fn_banco_contexto_facturas());
    end if;
    -- (¿lo deposita un procesador de tarjeta? QuickBooks Payments, Stripe…)
    v_proc := fn_banco_procesador(v_txt);
    -- (Ronda 4) LA DEVOLUCIÓN DE UNA COMPRA CON LA DÉBITO: el abono de Home
    -- Depot en 1010 (la débito ····9420 es de 1010) que nombra el comercio de
    -- un ticket pagado DESDE esta cuenta en los últimos 120 días: contra la
    -- cuenta y la obra de su ticket, como en la tarjeta (12, abajo), y antes
    -- que las facturas. Antes solo la tarjeta miraba sus tickets: la
    -- devolución salía «pago parcial» de la factura de un cliente, cobrada
    -- con dinero de Home Depot.
    select jsonb_agg(x.o order by x.fecha desc) into v_devol
      from (select distinct on (l2.cuenta, l2.proyecto_id, l2.cost_code) r.fecha,
                   jsonb_build_object('texto', format('Devolución de %s: contra %s%s (como su ticket del %s)', r.proveedor, l2.cuenta,
                                                      coalesce(' de ' || l2.proyecto_id, ''), r.fecha),
                                      'llamar', 'fn_banco_clasificar',
                                      'args', jsonb_build_object('p_movimiento', m.id,
                                                                 'p_lineas', jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
                                                                   'cuenta', l2.cuenta, 'proyecto_id', l2.proyecto_id,
                                                                   'cost_code', l2.cost_code,
                                                                   'memo', left('Devolución · ' || coalesce(m.descripcion, ''), 200)))))) as o
              from recibos r
              join asiento_lineas l2 on l2.asiento_id = r.contabilizado_en and l2.cuenta <> m.cuenta and l2.monto > 0
              join cuentas c2 on c2.codigo = l2.cuenta and c2.tipo in ('costo', 'gasto')
             where r.contabilizado_en is not null and r.fecha between m.fecha - 120 and m.fecha
               and exists (select 1 from asiento_lineas l1 where l1.asiento_id = r.contabilizado_en and l1.cuenta = m.cuenta)
               and exists (select 1 from regexp_split_to_table(fn_banco_norm(r.proveedor), ' ') as w(w)
                            where length(w.w) >= 4 and w.w not in ('THE', 'INC', 'LLC', 'CORP', 'STORE', 'SUPPLY', 'COMPANY')
                              and v_dn ~ ('(^| )' || w.w || '( |$)'))
             order by l2.cuenta, l2.proyecto_id, l2.cost_code, r.fecha desc
             limit 3) x;
    -- (el reembolso de un proveedor que la descripción o la nota nombran)
    select jsonb_agg(jsonb_build_object('texto', format('Reembolso de %s: contra lo que tiene a tu favor (%s)', p->>'nombre', p->>'a_favor'),
                                        'proveedor', p->'id', 'llamar', 'fn_banco_pagar_proveedor',
                                        'args', jsonb_build_object('p_movimiento', m.id, 'p_proveedor', p->'id'))
                     order by p->>'nombre') filter (where coalesce((p->>'a_favor')::numeric, 0) >= m.monto),
           string_agg(p->>'nombre', ', ' order by p->>'nombre') filter (where coalesce((p->>'a_favor')::numeric, 0) < m.monto)
      into v_reemb, v_nombra
      from jsonb_array_elements(k->'proveedores') p
     where jsonb_typeof(p->'pats') = 'array'
       and exists (select 1 from jsonb_array_elements_text(p->'pats') t(pat) where position(t.pat in ' ' || v_txt || ' ') > 0);
    select jsonb_agg(jsonb_build_object('texto', format('Es el cobro del %s por %s%s', c.fecha, c.monto,
                                                        coalesce(' (ref ' || c.referencia || ')', '')),
                                        'llamar', 'fn_banco_casar_con',
                                        'args', jsonb_build_object('p_movimiento', m.id, 'p_con', jsonb_build_object('cobro', c.id)))
                     order by abs(c.fecha - m.fecha))
      into v_cobros
      from cobros c
     where c.estado = 'vigente' and c.movimiento_id is null and c.cuenta = m.cuenta and c.monto = m.monto
       and abs(c.fecha - m.fecha) <= 30 and c.contabilizado_en is not null
       and exists (select 1 from asiento_lineas l
                    where l.asiento_id = c.contabilizado_en and l.cuenta = m.cuenta
                      and not exists (select 1 from banco_casado_lineas cl
                                       where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente));
    with c as (
      select l.asiento_id, l.orden, l.monto, l.fdoc, co.referencia, co.fecha, row_number() over (order by l.fdoc, l.asiento_id) as i
        from fn_banco_lineas_libres(array[m.cuenta], m.fecha - 10) l
        join cobros co on l.origen_tabla = 'cobros' and co.id = (case when l.origen_id ~ '^[0-9a-f-]{36}$' then l.origen_id::uuid end)
       where l.monto > 0 and l.monto < m.monto and co.estado = 'vigente' and co.movimiento_id is null
         and l.fdoc between m.fecha - 7 and m.fecha + 3),
    g as (
      select array[a.i, b.i] as ii, jsonb_build_array(jsonb_build_object('asiento_id', a.asiento_id, 'orden', a.orden),
                                                      jsonb_build_object('asiento_id', b.asiento_id, 'orden', b.orden)) as lineas,
             format('del %s por %s%s y del %s por %s%s', a.fecha, a.monto, coalesce(' (ref ' || a.referencia || ')', ''),
                    b.fecha, b.monto, coalesce(' (ref ' || b.referencia || ')', '')) as txt
        from c a join c b on b.i > a.i and b.monto = m.monto - a.monto
      union all
      select array[a.i, b.i, d.i], jsonb_build_array(jsonb_build_object('asiento_id', a.asiento_id, 'orden', a.orden),
                                                     jsonb_build_object('asiento_id', b.asiento_id, 'orden', b.orden),
                                                     jsonb_build_object('asiento_id', d.asiento_id, 'orden', d.orden)),
             format('del %s por %s, del %s por %s y del %s por %s', a.fecha, a.monto, b.fecha, b.monto, d.fecha, d.monto)
        from c a join c b on b.i > a.i join c d on d.i > b.i and d.monto = m.monto - a.monto - b.monto)
    select jsonb_agg(jsonb_build_object('texto', 'Son los cobros ' || g.txt || ', depositados juntos', 'llamar', 'fn_banco_casar_con',
                                        'args', jsonb_build_object('p_movimiento', m.id, 'p_con', jsonb_build_object('lineas', g.lineas)))
                     order by cardinality(g.ii), g.ii)
      into v_grupos
      from (select * from g order by cardinality(g.ii), g.ii limit 6) g;
    with f as (
      select (x->>'id')::bigint as id, x->>'num' as num, x->>'proyecto_id' as proyecto_id, (x->>'fecha')::date as fecha,
             (x->>'s1')::numeric as s1, (x->>'s2')::numeric as s2,
             -- ¿la descripción nombra su obra o su cliente? (una palabra de 4
             -- letras o más de su nombre)
             exists (select 1 from jsonb_array_elements_text(coalesce(x->'nom', '[]'::jsonb)) as w(w)
                      where position(' ' || w.w || ' ' in ' ' || v_txt || ' ') > 0) as nombra,
             coalesce((x->>'marcada')::boolean, false) as marcada
        from jsonb_array_elements(k->'facturas') x
       where coalesce((x->>'fecha')::date, m.fecha) <= m.fecha),
    op as (
      select 1 as n, f.fecha as orden, format('Factura #%s (%s)', f.num, f.proyecto_id) as texto,
             jsonb_build_array(jsonb_build_object('factura_id', f.id, 'monto', f.s1::text)) as apps
        from f where f.s1 = m.monto
      union all
      select 1, f.fecha, format('Factura #%s (%s) con su retención', f.num, f.proyecto_id),
             jsonb_build_array(jsonb_build_object('factura_id', f.id, 'monto', f.s1::text),
                               jsonb_build_object('factura_id', f.id, 'monto', f.s2::text, 'es_retencion', true))
        from f where f.s2 > 0 and f.s1 > 0 and f.s1 + f.s2 = m.monto
      union all
      -- (su retención sola: el cliente la libera al terminar la obra)
      select 1, f.fecha, format('Factura #%s (%s): su retención', f.num, f.proyecto_id),
             jsonb_build_array(jsonb_build_object('factura_id', f.id, 'monto', f.s2::text, 'es_retencion', true))
        from f where f.s2 > 0 and f.s2 = m.monto
      union all
      -- (una factura cobrada con TARJETA: el procesador —QuickBooks
      -- Payments, Stripe, Square— deposita el neto, y lo que falta es su
      -- comisión, hasta un 3.5 % más 0.30: el cobro por el bruto y la
      -- comisión a su cuenta, 6130. Primero si el banco nombra al
      -- procesador. Antes solo salía «parte de la factura», que la dejaba
      -- abierta por la comisión para siempre)
      -- (Ronda 4: si el banco NO nombra a un procesador, lo que falta puede
      -- ser un pago parcial: va después de «parte de la factura» y pide su
      -- motivo, como fn_banco_cobrar. Antes era la primera opción de un Zelle
      -- de 970.70 contra una factura de 1,000.00.)
      select case when v_proc then 1 else 4 end, f.fecha,
             format('Factura #%s (%s) cobrada con tarjeta: el procesador se quedó %s de comisión (→ %s)%s', f.num, f.proyecto_id,
                    f.s1 - m.monto, coalesce(k->'dest'->>'cargo_banco', '6130'),
                    case when v_proc then ''
                         else '. El banco no nombra a ningún procesador de tarjetas: ¿no es un pago parcial? (con su motivo)' end),
             jsonb_build_array(jsonb_build_object('factura_id', f.id, 'monto', f.s1::text),
                               jsonb_build_object('comision', (f.s1 - m.monto)::text))
        from f where f.s1 > m.monto and f.s1 - m.monto <= round(0.035 * f.s1 + 0.30, 2)
      union all
      -- (una parte de una: un pago parcial; primero las que nombra)
      select case when f.nombra then 3 else 4 end, f.fecha,
             format('Parte de la factura #%s (%s): quedarían %s por cobrar', f.num, f.proyecto_id, f.s1 - m.monto),
             jsonb_build_array(jsonb_build_object('factura_id', f.id, 'monto', m.monto::text))
        from f where f.s1 > m.monto
      union all
      -- (dos que suman: por igualdad de montos, no probando todos los pares)
      select 2, greatest(a.fecha, b.fecha), format('Facturas #%s y #%s', least(a.num, b.num), greatest(a.num, b.num)),
             jsonb_build_array(jsonb_build_object('factura_id', a.id, 'monto', a.s1::text),
                               jsonb_build_object('factura_id', b.id, 'monto', b.s1::text))
        from f a join f b on b.s1 = m.monto - a.s1 and b.id > a.id
       where a.s1 > 0 and b.s1 > 0
      union all
      -- (Ronda 4) EL LOTE DEL PROCESADOR: QuickBooks Payments, Stripe o
      -- Square depositan JUNTOS los cobros con tarjeta del día, netos de sus
      -- comisiones: dos o tres facturas por su bruto, y lo que falta, su
      -- comisión (hasta un 3.5 % más 0.30 de cada una). Solo si el banco
      -- nombra al procesador, y primero las que la app ya da por cobradas.
      -- Antes solo se probaba UNA factura y el lote salía «sin factura que
      -- lo explique», sin botones y con el texto llevando al anticipo.
      -- (14-dic-2026, C-F36, ronda de arreglo: en el PAGO EN LÍNEA de
      -- QuickBooks —fn_banco_intuit 'pago'— no se prueban: llega entero,
      -- una factura, y su comisión aparte; dos o tres que lo suman justo
      -- las propone fn_banco_pago_qb_proponer. Eran casi todo su tiempo:
      -- unos 550 ms por depósito en el banco de pruebas con 150 facturas
      -- abiertas, varias veces eso en producción, para opciones que iban
      -- al final.)
      select case when a.marcada and b.marcada then 1 else 3 end, greatest(a.fecha, b.fecha),
             format('Facturas #%s y #%s cobradas con tarjeta, depositadas juntas: el procesador se quedó %s de comisión (→ %s)',
                    a.num, b.num, a.s1 + b.s1 - m.monto, coalesce(k->'dest'->>'cargo_banco', '6130')),
             jsonb_build_array(jsonb_build_object('factura_id', a.id, 'monto', a.s1::text),
                               jsonb_build_object('factura_id', b.id, 'monto', b.s1::text),
                               jsonb_build_object('comision', (a.s1 + b.s1 - m.monto)::text))
        from f a join f b on b.id > a.id
       where v_proc and v_qb is distinct from 'pago' and a.s1 > 0 and b.s1 > 0 and a.s1 + b.s1 > m.monto
         and a.s1 + b.s1 - m.monto <= round(0.035 * a.s1 + 0.30, 2) + round(0.035 * b.s1 + 0.30, 2)
      union all
      select case when a.marcada and b.marcada and c.marcada then 1 else 4 end, greatest(a.fecha, b.fecha, c.fecha),
             format('Facturas #%s, #%s y #%s cobradas con tarjeta, depositadas juntas: el procesador se quedó %s de comisión (→ %s)',
                    a.num, b.num, c.num, a.s1 + b.s1 + c.s1 - m.monto, coalesce(k->'dest'->>'cargo_banco', '6130')),
             jsonb_build_array(jsonb_build_object('factura_id', a.id, 'monto', a.s1::text),
                               jsonb_build_object('factura_id', b.id, 'monto', b.s1::text),
                               jsonb_build_object('factura_id', c.id, 'monto', c.s1::text),
                               jsonb_build_object('comision', (a.s1 + b.s1 + c.s1 - m.monto)::text))
        from f a join f b on b.id > a.id join f c on c.id > b.id
       where v_proc and v_qb is distinct from 'pago' and a.s1 > 0 and b.s1 > 0 and c.s1 > 0 and a.s1 + b.s1 + c.s1 > m.monto
         and a.s1 + b.s1 + c.s1 - m.monto
             <= round(0.035 * a.s1 + 0.30, 2) + round(0.035 * b.s1 + 0.30, 2) + round(0.035 * c.s1 + 0.30, 2))
    select jsonb_agg(case when o.p
                          then fn_banco_opcion_motivo(jsonb_build_object('texto', o.texto, 'llamar', 'fn_banco_cobrar',
                                                                         'args', jsonb_build_object('p_movimiento', m.id,
                                                                                                    'p_aplicaciones', o.apps)))
                          else jsonb_build_object('texto', o.texto, 'llamar', 'fn_banco_cobrar',
                                                  'args', jsonb_build_object('p_movimiento', m.id, 'p_aplicaciones', o.apps)) end
                     order by o.n, o.orden desc, o.p),
           bool_or(o.n <= 2)
      into v_fact, v_exacta
      -- (p: una comisión sin procesador que la diga, que pide su motivo)
      from (select op.*, (not v_proc and jsonb_path_exists(op.apps, '$[*].comision')) as p
              from op
             order by op.n, op.orden desc, (not v_proc and jsonb_path_exists(op.apps, '$[*].comision'))
             limit 6) o;
    v_hay_cobros := exists (select 1 from cobros c
                             where c.estado = 'vigente' and c.movimiento_id is null and c.cuenta = m.cuenta
                               and c.fecha between m.fecha - 30 and m.fecha + 3);
    -- (Ronda 4) UN COBRO YA ANOTADO, libre, de OTRO monto, en la ventana del
    -- depósito (de 30 días antes a 3 después): el cobro con tarjeta anotado
    -- por el bruto y depositado neto (la diferencia cabe en la comisión: 3.5 %
    -- más 0.30), o el cheque anotado por otro monto (se corrige: se anula y
    -- se registra el bueno con este depósito, con su motivo). Van antes que
    -- las facturas, y el texto ya no dice «sin cobro registrado». Antes solo
    -- contaba el cobro del mismo monto: la única opción era la factura de
    -- OTRO cliente, y el cobro anotado quedaba en tránsito para siempre.
    select jsonb_agg(x.o order by x.p, x.d, x.fecha)
      into v_otro_cobro
      from (select 0 as p, abs(c.fecha - m.fecha) as d, c.fecha,
                   jsonb_build_object('texto', format('Es el cobro del %s por %s%s, depositado neto de %s de comisión (→ %s)', c.fecha,
                                                      c.monto, coalesce(' (ref ' || c.referencia || ')', ''), c.monto - m.monto,
                                                      coalesce(k->'dest'->>'cargo_banco', '6130')),
                                      'llamar', 'fn_banco_casar_con',
                                      'args', jsonb_build_object('p_movimiento', m.id,
                                                                 'p_con', jsonb_build_object('cobro', c.id,
                                                                                             'comision', (c.monto - m.monto)::text))) as o
              from cobros c
             where c.estado = 'vigente' and c.movimiento_id is null and c.cuenta = m.cuenta and c.contabilizado_en is not null
               and c.fecha between m.fecha - 30 and m.fecha + 3 and c.monto > m.monto
               and c.monto - m.monto <= round(0.035 * c.monto + 0.30, 2)
               and not exists (select 1 from cobros_devoluciones dv where dv.cobro_id = c.id)
               and exists (select 1 from asiento_lineas l
                            where l.asiento_id = c.contabilizado_en and l.cuenta = m.cuenta
                              and not exists (select 1 from banco_casado_lineas cl
                                               where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente))
               -- (con un cobro o varios que lo suman exacto, no: esos van primero)
               and v_cobros is null and v_grupos is null
            union all
            select 1, abs(c.fecha - m.fecha), c.fecha,
                   jsonb_build_object('texto', format('Es el cobro del %s por %s%s, anotado por otro monto: el banco dice %s. Corrígelo '
                                                      '(se anula y se registra el bueno con este depósito, a lo mismo)', c.fecha,
                                                      c.monto, coalesce(' (ref ' || c.referencia || ')', ''), m.monto),
                                      'llamar', 'fn_banco_casar_con', 'pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
                                      'args', jsonb_build_object('p_movimiento', m.id,
                                                                 'p_con', jsonb_build_object('cobro', c.id, 'corrige', true)))
              from cobros c
             where c.estado = 'vigente' and c.movimiento_id is null and c.cuenta = m.cuenta and c.contabilizado_en is not null
               and c.fecha between m.fecha - 30 and m.fecha + 3 and c.monto <> m.monto
               and abs(c.monto - m.monto) <= 0.5 * greatest(c.monto, m.monto)
               and not exists (select 1 from cobros_devoluciones dv where dv.cobro_id = c.id)
               and exists (select 1 from asiento_lineas l
                            where l.asiento_id = c.contabilizado_en and l.cuenta = m.cuenta
                              and not exists (select 1 from banco_casado_lineas cl
                                               where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente))
               and v_cobros is null and v_grupos is null
               and (select count(*) from aplicaciones_cobro x where x.cobro_id = c.id) = 1
               and not exists (select 1 from aplicaciones_cobro x where x.cobro_id = c.id and (x.desde_anticipo or x.descuento <> 0))
             order by 1, 2, 3
             limit 6) x;
    -- (y con uno así libre, registrar OTRO cobro pide su porqué en las
    -- notas: fn_banco_cobrar lo exige)
    if v_otro_cobro is not null then
      select jsonb_agg(case when o->>'llamar' = 'fn_banco_cobrar'
                            then o || jsonb_build_object('pide_motivo', true, 'pide', jsonb_build_array('p_notas'))
                            else o end order by n)
        into v_fact
        from jsonb_array_elements(v_fact) with ordinality as x(o, n);
    end if;
    -- (Ronda 4c) EL CRITERIO EN UN DEPÓSITO. Si el banco dice que viene de
    -- una cuenta de la empresa por su número (la de Chase, ····4392; la línea
    -- de crédito, ····8899), no es el cobro de un cliente: primero la
    -- transferencia (o el desembolso de la deuda), sin motivo; lo demás —un
    -- cobro, una factura, una devolución, un reembolso— con su motivo. Antes
    -- era al revés: el pase de Chase que llegaba primero a la reserva salía
    -- «deposito_parcial», con «Parte de la factura #1103» primero y sin
    -- motivo y «Desde 1010» el último; pulsado el primero, la factura quedaba
    -- cobrada con dinero de Chase, y el pase de Chase, al llegar, en
    -- tránsito.
    if v_ol->>'clase' = 'propia' then
      v_lista := coalesce(v_deuda, '[]'::jsonb) || coalesce(v_tr, '[]'::jsonb)
                 || coalesce((select jsonb_agg(fn_banco_opcion_motivo(o)
                                               || jsonb_build_object('texto', (o->>'texto')
                                                                              || case when o->>'texto' like '%(con su motivo)' then ''
                                                                                      else ' (con su motivo)' end) order by n)
                                from jsonb_array_elements(coalesce(v_cobros, '[]'::jsonb) || coalesce(v_grupos, '[]'::jsonb)
                                                          || coalesce(v_otro_cobro, '[]'::jsonb) || coalesce(v_devol, '[]'::jsonb)
                                                          || coalesce(v_reemb, '[]'::jsonb) || coalesce(v_fact, '[]'::jsonb))
                                     with ordinality as x(o, n)), '[]'::jsonb);
      return jsonb_strip_nulls(jsonb_build_object(
        'motivo', case when v_deuda is not null then 'deuda_propia' else 'transferencia_un_lado' end, 'regla', 'R3', 'otro_lado', v_ol,
        -- (ronda 4d: si un cobro anotado o una factura abierta lo explican
        -- por su monto —la regla del cuadre 52—, su botón pide el motivo y el
        -- texto lo dice; antes decía «sin motivo» y el botón lo pedía)
        'texto', case when v_deuda is not null
                      then format('Dinero que llega de ····%s, %s (%s): una deuda de la empresa, dada de alta por su número. Es su '
                                  'desembolso: a %s%s. No es el cobro de un cliente ni un ingreso: un cobro o una factura, '
                                  'solo con su motivo.', v_otra, v_deuda_cta,
                                  coalesce((select c.nombre from cuentas c where c.codigo = v_deuda_cta), 'sin nombre'), v_deuda_cta,
                                  case when fn_banco_deposito_explicado(m, k->'facturas') is not null
                                       then ', con su motivo escrito (el mismo monto lo tiene abierto un cliente: ver abajo)'
                                       else ', sin motivo' end)
                      else format('El banco dice que este dinero viene de tu cuenta %s (····%s): es dinero entre cuentas propias (un '
                                  'pase), no el cobro de un cliente. %s Un cobro o una factura, solo con su motivo.',
                                  v_ol->>'cuenta', v_ol->>'ultimos4',
                                  case when v_contra is not null then 'Su otro lado ya llegó: cásalos (un asiento, sin gasto).'
                                       else format('Confírmalo («Desde %s»): se postea la transferencia y su otro lado casará solo '
                                                   'con ella cuando llegue.', v_ol->>'cuenta') end) end
                 || coalesce(' Pero no se casa todavía: ' || (select o->>'bloqueo' from jsonb_array_elements(coalesce(v_tr, '[]'::jsonb)) o
                                                               where o ? 'bloqueo' limit 1) || '.', ''),
        'opciones', nullif(v_lista, '[]'::jsonb)));
    end if;
    v_lista := case when v_cobros is not null or v_grupos is not null or v_otro_cobro is not null or v_devol is not null
                         or v_reemb is not null or v_fact is not null or v_tr is not null or v_pers is not null
                    then case
                           -- (ronda 4c: de un número que no se conoce, como en un
                           -- retiro: primero las cuentas propias y después el
                           -- patrimonio, todo con su motivo; las facturas, detrás.
                           -- Antes iba el patrimonio primero, y la cabecera decía
                           -- otra cosa)
                           when v_desconocida
                           then coalesce(v_cobros, '[]'::jsonb) || coalesce(v_grupos, '[]'::jsonb) || coalesce(v_tr, '[]'::jsonb)
                                || coalesce(v_pers, '[]'::jsonb) || coalesce(v_otro_cobro, '[]'::jsonb)
                                || coalesce(v_devol, '[]'::jsonb) || coalesce(v_reemb, '[]'::jsonb) || coalesce(v_fact, '[]'::jsonb)
                           -- (ronda 4c: de alguien que el banco nombra sin número
                           -- —«FROM EDGAR M MARTINEZ»—: lo de siempre, y detrás el
                           -- patrimonio y las cuentas propias, con su motivo)
                           when v_nombrado
                           then coalesce(v_cobros, '[]'::jsonb) || coalesce(v_grupos, '[]'::jsonb) || coalesce(v_otro_cobro, '[]'::jsonb)
                                || coalesce(v_devol, '[]'::jsonb) || coalesce(v_reemb, '[]'::jsonb) || coalesce(v_fact, '[]'::jsonb)
                                || coalesce(v_pers, '[]'::jsonb) || coalesce(v_tr, '[]'::jsonb)
                           -- (ronda 4d: de la cuenta personal de Edgar dada de alta,
                           -- primero lo suyo —su préstamo, su aportación—, sin motivo;
                           -- el cobro de un cliente, con su motivo: EL CONTROL lo
                           -- pondría en rojo, y fn_banco_cobrar lo pide)
                           when v_personal
                           then coalesce(v_pers, '[]'::jsonb)
                                || coalesce((select jsonb_agg(fn_banco_opcion_motivo(o)
                                                              || jsonb_build_object('texto', (o->>'texto')
                                                                                             || case when o->>'texto' like '%(con su motivo)'
                                                                                                     then '' else ' (con su motivo)' end)
                                                              order by n)
                                               from jsonb_array_elements(coalesce(v_cobros, '[]'::jsonb) || coalesce(v_grupos, '[]'::jsonb)
                                                                         || coalesce(v_otro_cobro, '[]'::jsonb)
                                                                         || coalesce(v_fact, '[]'::jsonb)) with ordinality as x(o, n)),
                                            '[]'::jsonb)
                                || coalesce(v_devol, '[]'::jsonb) || coalesce(v_reemb, '[]'::jsonb) || coalesce(v_tr, '[]'::jsonb)
                           else coalesce(v_cobros, '[]'::jsonb) || coalesce(v_grupos, '[]'::jsonb)
                                -- (ronda 4: el dinero que llega de la cuenta personal de
                                -- Edgar, antes que las facturas de los clientes. Ronda 4b:
                                -- de una dada de alta, sin motivo)
                                || coalesce(v_pers, '[]'::jsonb) || coalesce(v_otro_cobro, '[]'::jsonb)
                                || coalesce(v_devol, '[]'::jsonb) || coalesce(v_reemb, '[]'::jsonb) || coalesce(v_fact, '[]'::jsonb)
                                || coalesce(v_tr, '[]'::jsonb) end end;
    -- (13-nov-2026, Fase 11b) UNA DEVOLUCIÓN DE GUSTO: el depósito que dice
    -- nómina (el descriptor de R6, aquí como PALABRA ENTERA: «GUSTO», no
    -- «AUGUSTO») y que nada más explica sale con el motivo «nomina» (R6),
    -- como el débito, y sus botones (las facturas abiertas, si las hay) piden
    -- su motivo. Si otra cosa lo explica, sigue como estaba y el texto avisa.
    v_dice_nom := fn_banco_dice_nomina(m.desc_norm, m.memo);
    v_nom_dep := v_dice_nom and not v_personal and v_cobros is null and v_grupos is null and not v_desconocida
                 and v_otro_cobro is null and v_devol is null and v_reemb is null and not (v_fact is not null and v_exacta)
                 and not v_nombrado and v_tr is null;
    if v_nom_dep and v_lista is not null then
      select jsonb_agg(fn_banco_opcion_motivo(o)
                       || jsonb_build_object('texto', (o->>'texto') || case when o->>'texto' like '%(con su motivo)' then ''
                                                                            else ' (con su motivo)' end) order by n)
        into v_lista
        from jsonb_array_elements(v_lista) with ordinality as x(o, n);
    end if;
    return jsonb_strip_nulls(jsonb_build_object(
      'motivo', case when v_nom_dep then 'nomina'
                     when v_personal then 'transferencia_personal'
                     when v_cobros is not null then 'deposito_cobro' when v_grupos is not null then 'deposito_cobros'
                     when v_desconocida then 'cuenta_desconocida'
                     when v_otro_cobro is not null then 'deposito_otro_cobro'
                     when v_devol is not null then 'devolucion_compra'
                     when v_reemb is not null then 'reembolso_proveedor'
                     when v_fact is not null and v_exacta then 'deposito_sin_cobro'
                     when v_fact is not null then 'deposito_parcial'
                     when v_nombrado then 'otro_lado_nombrado'
                     when v_tr is not null then 'transferencia_un_lado'
                     else 'deposito_sin_factura' end,
      'otro_lado', case when v_nombrado then v_ol end,
      'regla', case when v_nom_dep then 'R6'
                    when v_tr is not null and v_cobros is null and v_grupos is null and v_fact is null and v_reemb is null then 'R3'
                    when v_reemb is not null and v_cobros is null and v_grupos is null then 'R4' else 'R2' end,
      'texto', (case when v_nom_dep
                    then 'Depósito que dice nómina (Gusto): parece una devolución de la nómina (una corrección que devuelve). Se '
                         'casa desde Contabilidad → Nómina → Cargos de Gusto, contra lo que su nómina dejó a favor; si esa '
                         'corrección todavía no está, sube antes su «Payroll journal» en Contabilidad → Nómina. No es un ingreso '
                         'ni el cobro de un cliente.'
                         || case when v_lista is not null
                                 then ' Si de verdad es otra cosa (el cobro de un cliente: una parte de una factura, su retención), '
                                      'está abajo, con su motivo.'
                                 else ' Si de verdad es otra cosa (el cobro de un cliente, un aporte de Edgar, un préstamo), '
                                      'regístrala con su motivo escrito.' end
                    when v_cobros is not null
                    then 'Hay un cobro registrado por ese monto, pero con otra fecha: si es este depósito, cásalo.'
                    when v_grupos is not null
                    then 'Estos cobros ya registrados suman el depósito (varios cheques depositados juntos): cásalo con ellos. '
                         'Registrar otro cobro o un anticipo metería el mismo dinero dos veces.'
                    when v_personal
                    then format('Dinero que llega de una cuenta personal de Edgar (····%s, %s: la diste de alta como tuya): un '
                                'préstamo del accionista (2900), una aportación (3100) o lo que devuelve de lo que la empresa le '
                                'prestó (1130); nunca un ingreso. Si de verdad es el cobro de una factura (un cliente que le pagó a '
                                'él), está abajo.', v_otra, v_ol->>'nombre')
                    when v_desconocida
                    then format('Dinero que llega de la cuenta ····%s, que no conozco: no es de ningún estado de cuenta ni tarjeta de '
                                'la empresa, ni la diste de alta como tuya. No se supone personal: puede ser tu cuenta personal, el '
                                'pase desde una cuenta propia que todavía no trajo su estado de cuenta, o el cobro de un cliente (sus '
                                'facturas, abajo). %s', v_otra, v_alta)
                    when v_otro_cobro is not null
                    then 'Hay un cobro ya anotado, sin su depósito, de otro monto: ¿es este depósito? (un cobro con tarjeta '
                         'depositado neto de su comisión, o un cheque anotado por otro monto). Si lo es, cásalo con él. Registrar '
                         'otro cobro o un anticipo metería el mismo dinero dos veces (solo con su porqué en las notas).'
                    when v_devol is not null
                    then '¿La devolución de una compra pagada con la débito? Nombra el comercio de un ticket pagado desde esta '
                         'cuenta: va contra la cuenta y la obra de su gasto, como su ticket (el costo baja una vez). Si es el cobro '
                         'de un cliente, sus facturas están abajo.'
                    when v_reemb is not null
                    then 'Parece el reembolso de un proveedor (lo nombra): va contra lo que tenía a tu favor en ' || v_cxp
                         || ' (una devolución o un pago de más), no al costo otra vez. Si es otra cosa, abajo.'
                    when v_fact is not null and v_exacta
                    then 'Un depósito sin cobro registrado: estas facturas abiertas lo explican. Elige y se registra su cobro con '
                         'este movimiento. Nunca a ingreso.'
                    when v_fact is not null
                    then 'Un depósito sin cobro registrado que no cuadra exacto con ninguna factura abierta: ¿es una parte de '
                         'una (un pago parcial), su retención, una factura cobrada con tarjeta y depositada neta de su comisión'
                         || case when v_proc then ' (o varias: el lote del procesador)' else '' end
                         || ', o un anticipo de su obra (fn_banco_cobrar con la obra)? Elige y se registra su cobro con este '
                         'movimiento. Nunca a ingreso.'
                         || case when v_nombra is not null
                                 then format(' (Nombra a %s, que no tiene nada a tu favor: si es la devolución de una compra sin '
                                             'su ticket, clasifícala contra el costo de su obra con su motivo.)', v_nombra)
                                 else '' end
                    -- (ronda 4c: de alguien que el banco nombra sin número)
                    when v_nombrado
                    then format('Dinero que llega de «%s», que el banco nombra sin número de cuenta: no se supone ni una cuenta propia '
                                'ni tu cuenta personal. Si es tu cuenta personal: un préstamo del accionista (2900), una aportación '
                                '(3100) o lo que devuelve de lo que la empresa le prestó (1130); si es una cuenta de la empresa, la '
                                'transferencia desde ella: las dos, con su motivo escrito. Si es el cobro de un cliente, regístralo '
                                'con su factura (fn_banco_cobrar). Nunca a ingreso.', v_ol->>'nombra')
                    when v_tr is not null
                    then 'Parece dinero que llega de otra cuenta propia (el pase de la reserva, una transferencia): confírmalo. Si '
                         'es el cobro de un cliente, regístralo con su factura (fn_banco_cobrar).'
                    -- (ronda 4: el depósito de un procesador de tarjetas, sin
                    -- facturas que lo expliquen: lo dice antes que el anticipo)
                    when v_proc
                    then 'Un depósito de un procesador de tarjetas (QuickBooks Payments, Stripe, Square…): junta los cobros con '
                         'tarjeta de una o VARIAS facturas, netos de su comisión. Regístralo con sus facturas por el bruto y la '
                         'comisión aparte (fn_banco_cobrar con [{"factura_id": …, "monto": …}, …, {"comision": "…"}]); la '
                         'comisión va a ' || coalesce(k->'dest'->>'cargo_banco', '6130') || '. Un anticipo solo si de verdad no '
                         'hay factura. Nunca a ingreso.'
                    when v_hay_cobros
                    then 'Ningún cobro registrado (ni dos o tres que sumen) ni una factura abierta explica este depósito: ¿de qué es? '
                         'Un cobro (con su factura, o de anticipo de su obra: fn_banco_cobrar), un aporte de Edgar, un préstamo… '
                         'Nunca a ingreso.'
                    else 'Un depósito sin cobro registrado y sin una factura abierta que lo explique: ¿de qué es? Un cobro (con su '
                         'factura, o de anticipo de su obra: fn_banco_cobrar), un aporte de Edgar, un préstamo… Nunca a ingreso.'
                         || case when v_nombra is not null
                                 then format(' (Nombra a %s, que no tiene nada a tu favor: si es la devolución de una compra sin '
                                             'su ticket, clasifícala contra el costo de su obra con su motivo.)', v_nombra)
                                 else '' end end)
               -- (ronda 4c: y si el banco nombra a alguien sin número, se dice)
               || case when v_nombrado and (v_cobros is not null or v_grupos is not null or v_otro_cobro is not null
                                            or v_devol is not null or v_reemb is not null or v_fact is not null)
                       then format(' Ojo: el banco dice que viene de «%s», sin número de cuenta: si es tu cuenta personal o una de la '
                                   'empresa, está abajo, con su motivo.', v_ol->>'nombra')
                       else '' end
               -- (13-nov-2026, Fase 11b: dice nómina y otra cosa lo explica)
               || case when v_dice_nom and not v_nom_dep
                       then ' Ojo: su descripción dice nómina (Gusto). Si es una devolución de Gusto, no es nada de esto: se casa '
                            'desde Contabilidad → Nómina → Cargos de Gusto, contra lo que su nómina dejó a favor.'
                       else '' end,
      'opciones', v_lista));
  end if;

  -- 12. Un abono en la tarjeta que no dice que es un pago: la devolución de
  -- una compra. Se propone clasificarla contra la cuenta y la obra del ticket
  -- de ese comercio con esa misma tarjeta (los de los últimos 120 días), y
  -- el pago a la tarjeta queda como la última opción, con su motivo (un
  -- abono en la tarjeta sin su otro lado y sin la palabra pago no se toma
  -- por una transferencia a ciegas).
  if v_tipo = 'tarjeta' and m.monto > 0 then
    select jsonb_agg(x.o order by x.fecha desc) into v_devol
      from (select distinct on (l2.cuenta, l2.proyecto_id, l2.cost_code) r.fecha,
                   jsonb_build_object('texto', format('Devolución de %s: contra %s%s (como su ticket del %s)', r.proveedor, l2.cuenta,
                                                      coalesce(' de ' || l2.proyecto_id, ''), r.fecha),
                                      'llamar', 'fn_banco_clasificar',
                                      'args', jsonb_build_object('p_movimiento', m.id,
                                                                 'p_lineas', jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
                                                                   'cuenta', l2.cuenta, 'proyecto_id', l2.proyecto_id,
                                                                   'cost_code', l2.cost_code,
                                                                   'memo', left('Devolución · ' || coalesce(m.descripcion, ''), 200)))))) as o
              from recibos r
              join asiento_lineas l2 on l2.asiento_id = r.contabilizado_en and l2.cuenta <> m.cuenta and l2.monto > 0
              join cuentas c2 on c2.codigo = l2.cuenta and c2.tipo in ('costo', 'gasto')
             where r.contabilizado_en is not null and r.fecha between m.fecha - 120 and m.fecha
               and exists (select 1 from asiento_lineas l1 where l1.asiento_id = r.contabilizado_en and l1.cuenta = m.cuenta)
               and exists (select 1 from regexp_split_to_table(fn_banco_norm(r.proveedor), ' ') as w(w)
                            where length(w.w) >= 4 and w.w not in ('THE', 'INC', 'LLC', 'CORP', 'STORE', 'SUPPLY', 'COMPANY')
                              and v_dn ~ ('(^| )' || w.w || '( |$)'))
             order by l2.cuenta, l2.proyecto_id, l2.cost_code, r.fecha desc
             limit 3) x;
    select jsonb_agg(jsonb_build_object('texto', format('Fue un pago a la tarjeta desde %s (con su motivo)', x->>'codigo'),
                                        'llamar', 'fn_banco_transferencia', 'pide_motivo', true,
                                        -- (ronda 4c: y dónde va el motivo, como las demás)
                                        'pide', jsonb_build_array('p_motivo'),
                                        'args', jsonb_build_object('p_movimiento', m.id, 'p_cuenta', x->>'codigo')) order by x->>'codigo')
      into v_dest
      from jsonb_array_elements(k->'propias') x
     where x->>'tipo' = 'banco';
    return jsonb_strip_nulls(jsonb_build_object(
      'motivo', 'abono_tarjeta', 'regla', 'R10',
      'texto', '¿La devolución de una compra? Un abono en la tarjeta que no dice que es un pago. Si su recibo de devolución está '
               'en la app, casa solo; si no, clasifícala contra la cuenta y la obra de su gasto (el costo baja una vez). Si de '
               'verdad fue un pago a la tarjeta, confírmalo como transferencia con su motivo.',
      'opciones', case when v_devol is not null or v_dest is not null
                       then coalesce(v_devol, '[]'::jsonb) || coalesce(v_dest, '[]'::jsonb) end));
  end if;

  -- 12a. (Ronda 4) SU TICKET YA ESTÁ SUBIDO y espera en la BANDEJA DE LOS
  -- PUENTES (c3): leído, pero sin asiento todavía (sin obra, su regla en
  -- borrador, sin los 4 últimos de la tarjeta, una duda de su fecha…). El
  -- motor los busca (los del monto del cargo, o uno que se le parece, en la
  -- ventana de la compra, de su tarjeta o sin decir de cuál) y los manda en
  -- p_otros con «bandeja». Se resuelve allí —lo que dice el motivo de c3— y
  -- el cargo casa solo con su ticket. Antes el banco no los veía: el cargo
  -- salía «sin ticket… si tienes la foto, súbela» (la foto ya estaba),
  -- clasificarlo no pedía motivo, y en cuanto el ticket entraba al libro el
  -- gasto quedaba dos veces dentro de una conciliación ya confirmada.
  if m.monto < 0 and jsonb_typeof(p_otros) = 'array'
     and exists (select 1 from jsonb_array_elements(p_otros) t where t ? 'bandeja') then
    v_bdj := (select jsonb_agg(t order by o) from jsonb_array_elements(p_otros) with ordinality as x(t, o) where t ? 'bandeja');
    return jsonb_strip_nulls(jsonb_build_object(
      'motivo', 'ticket_en_bandeja', 'regla', 'R1 ticket en la bandeja de los puentes',
      'texto', format('Su ticket ya está subido y espera en la bandeja de los puentes (puentes_bandeja: todavía no está en el '
                      'libro): %s. Resuélvelo allí —lo que dice su motivo— y este cargo casa solo con él. Clasificarlo metería '
                      'el gasto dos veces en cuanto el ticket entre: solo con su motivo, si de verdad es otra compra.',
                      (select string_agg(format('el recibo %s del %s por %s%s (%s: %s)', t->>'recibo', t->>'fecha',
                                                -(t->>'monto')::numeric, coalesce(' de ' || (t->>'proveedor'), ''),
                                                coalesce(t->>'codigo', t->>'estado'), coalesce(t->>'motivo', 'sin motivo escrito')),
                                         '; ' order by o)
                         from jsonb_array_elements(v_bdj) with ordinality as x(t, o)))
               || case when exists (select 1 from jsonb_array_elements(v_bdj) t where (t->>'monto')::numeric <> m.monto)
                       then format(' (El banco dice %s: si el ticket se leyó con otro total, corrígelo también.)', -m.monto)
                       else '' end
               || case when v_obra is not null then format(' Obra propuesta: %s (%s).', v_obra->>'nombre', v_obra->>'por')
                       else coalesce(v_varias, '') end
               || case when v_pagos is not null then ' Si fue el pago de la cuenta de un proveedor, está abajo.' else '' end,
      'tickets_bandeja', v_bdj, 'obra', v_obra, 'opciones', v_pagos));
  end if;

  -- 12b. Un cargo con un TICKET DE OTRO TOTAL: la línea libre de un recibo
  -- en su cuenta, en la ventana de la compra, que se le parece (el banco
  -- nombra su comercio, o el monto no se separa más de un 12 %: el ticket
  -- leído sin el tax). No casa (el dinero no es el mismo): se corrige el
  -- total del recibo (✎ en la app), su asiento se rehace y el cargo casa
  -- solo con él. Antes salía «sin ticket», se clasificaba y el gasto entraba
  -- dos veces (el cargo de 107.00 y el ticket de 100.00: 207.00 a la obra).
  if m.monto < 0 and jsonb_typeof(p_otros) = 'array' and jsonb_array_length(p_otros) > 0 then
    return jsonb_strip_nulls(jsonb_build_object(
      'motivo', 'otro_total', 'regla', 'R1 otro total',
      'texto', format('Hay un ticket sin su cargo que se le parece, con OTRO total: %s (el banco dice %s). ¿Se leyó sin el tax, o '
                      'mal? Corrige su total en la app (✎): su asiento se rehace y este cargo casa solo con él. Clasificarlo metería '
                      'el gasto dos veces: solo con su motivo, si de verdad es otra compra.',
                      (select string_agg(format('el recibo %s del %s por %s', t->>'recibo', t->>'fecha', -(t->>'monto')::numeric),
                                         '; ' order by o)
                         from jsonb_array_elements(p_otros) with ordinality as x(t, o)), -m.monto)
               || case when v_obra is not null then format(' Obra propuesta: %s (%s).', v_obra->>'nombre', v_obra->>'por')
                       else coalesce(v_varias, '') end
               || case when v_pagos is not null then ' Si fue el pago de la cuenta de un proveedor, está abajo.' else '' end,
      'tickets', p_otros, 'obra', v_obra, 'opciones', v_pagos));
  end if;

  -- 12c. (14-dic-2026, C-F36) LA SUSCRIPCIÓN DE QUICKBOOKS (el programa de
  -- contabilidad: «INTUIT *QUICKBOOKS 800-446-8848 CA»), en el banco o en
  -- la tarjeta, sin su recibo en el libro: se propone a «Oficina y
  -- software» (6500), sin obra, con un clic; NUNCA entra sola. Sigue siendo
  -- un cargo «sin ticket» (lo que Edgar ya enseñó a la Bandeja de este
  -- comercio vale igual, y si sube el recibo casa solo con él); solo se le
  -- añade su opción. Si la cuenta 6500 no está activa, como antes.
  if m.monto < 0 and v_qb is not distinct from 'suscripcion' and fn_puente_cuenta_mal('6500') is null then
    return jsonb_strip_nulls(jsonb_build_object(
      'motivo', 'sin_ticket', 'regla', 'R10', 'pago_qb', jsonb_build_object('clase', 'suscripcion'),
      'texto', format('Suscripción de QuickBooks (el programa de contabilidad): va a 6500 (%s), sin obra. Si tienes su recibo, '
                      'súbelo: entra por su puente y casa solo. Si no, confírmalo: no entra solo.',
                      coalesce((select c.nombre from cuentas c where c.codigo = '6500'), 'sin nombre'))
               || case when v_pagos is not null then ' Si fue el pago de la cuenta de un proveedor, está abajo.' else '' end,
      'opciones', jsonb_build_array(jsonb_build_object('texto', 'Suscripción de QuickBooks · 6500', 'llamar', 'fn_banco_clasificar',
                                     'args', jsonb_build_object('p_movimiento', m.id,
                                                                'p_lineas', jsonb_build_array(jsonb_build_object(
                                                                  'cuenta', '6500',
                                                                  'memo', left('Suscripción de QuickBooks · '
                                                                               || coalesce(m.descripcion, ''), 200))))))
                  || coalesce(v_pagos, '[]'::jsonb)));
  end if;

  -- 13. Un cargo sin ticket: de qué es (con la obra de la visita de ese día,
  -- si la hay: sin ella, el texto no la nombra). Un Zelle a una persona
  -- dice sus dos caminos (el retiro de Edgar, un subcontratista): antes
  -- salía como «Abono a CED» y el retiro del dueño bajaba la deuda de un
  -- proveedor.
  if m.monto < 0 then
    return jsonb_strip_nulls(jsonb_build_object(
      'motivo', 'sin_ticket', 'regla', 'R10',
      'texto', 'Sin ticket ni asiento que lo explique. Si tienes la foto del recibo, súbela: entra por su puente y casa sola. Si no, '
               'di de qué es (fn_banco_clasificar).'
               || case when v_dn ~ '(^| )ZELLE( |$)'
                       then ' Un Zelle a una persona: si es un retiro de Edgar, va a 3200 (lo que saca el accionista); si es el '
                            'pago a un subcontratista, a 5200 con su obra. La nómina (5000/5010) entra solo por su journal.'
                       else '' end
               || case when v_obra is not null then format(' Obra propuesta: %s (%s).', v_obra->>'nombre', v_obra->>'por')
                       else coalesce(v_varias, '') end
               || case when v_pagos is not null then ' Si fue el pago de la cuenta de un proveedor, está abajo.' else '' end,
      'obra', v_obra, 'opciones', v_pagos));
  end if;
  return jsonb_build_object('motivo', 'clasificar', 'regla', 'R10',
                            'texto', 'No se reconoce: di de qué es (fn_banco_clasificar) o, si no es de la empresa, ignóralo con su motivo.');
end $$;
revoke execute on function public.fn_banco_proponer_base(public.movimientos_banco, jsonb, jsonb, jsonb, jsonb)
  from public, anon, authenticated, service_role;

-- (14-dic-2026, C-F36) EL PAGO EN LÍNEA DE QUICKBOOKS, en la propuesta de
-- un depósito del banco (lo primero que se le hace a la de siempre, en
-- fn_banco_proponer). Un depósito de QuickBooks Payments (fn_banco_intuit:
-- «REAL TIME TRANSFER RECD FROM … FROM: Intuit Payments Inc. …») es lo que
-- UN cliente pagó en línea UNA factura de QuickBooks, ENTERO (la comisión
-- llega aparte, en su cargo «TRAN FEE»), de 1 a 3 días después de que
-- QuickBooks la marcó pagada; por eso el banco no nombra al cliente. La
-- app sabe qué facturas marcó pagadas QuickBooks y qué día (la rutina de
-- QuickBooks pone facturas.pagada y cobrada_el): ESA CASILLA NO MUEVE
-- DINERO (c3, punto 10): la factura sigue abierta en el libro hasta que su
-- depósito llega y se registra su cobro. Aquí se junta lo uno con lo otro:
--   · LAS DE QUICKBOOKS: las facturas que la app da por pagadas con su día
--     entre 10 días antes del depósito y 1 después (en Miami), y que
--     todavía deben algo en el libro (el contexto de las facturas: qb_el).
--     Ese día es cobrada_el: el momento en que la app SUPO que estaba
--     pagada (la rutina de QuickBooks lo pone cuando la ve pagada, con la
--     hora de esa vuelta; también una marca a mano o la Bandeja), no el
--     día que QuickBooks dice. La rutina pasa dos veces al día: suele ser
--     el mismo día o el siguiente. El borde de «1 después» cuenta con eso;
--     si la rutina dejara de pasar unos días, la factura caería fuera de
--     la ventana (y la propuesta diría que no encuentra ninguna).
--   · UNA SOLA cuyo saldo es EXACTAMENTE el depósito (lo que debe en su
--     cuenta por cobrar; o eso con su retención; o solo su retención): va
--     PRIMERO, marcada «pago_qb», y la propuesta lo dice con su número y
--     el día en que QuickBooks la marcó pagada.
--   · VARIAS del mismo monto: todas primero (la más cercana de antes del
--     depósito, primero), nombradas: Edgar elige la que diga QuickBooks.
--   · NINGUNA SOLA: dos o tres de ellas que SUMEN el depósito al centavo
--     (lo que deben en su cuenta por cobrar), de las 40 más cercanas.
--   · NI ESO: lo dice, y lo demás queda como estaba.
--   · Lo NETO DE UNA COMISIÓN (una factura, o el lote del procesador,
--     «cobrada con tarjeta: el procesador se quedó …») va al final:
--     QuickBooks manda el pago entero.
--   · LO QUE YA ESTÁ REGISTRADO POR ESTE MONTO va primero y no se toca: un
--     cobro anotado del mismo monto fuera de la ventana del cruce, varios
--     que lo suman justo, el cobro que la app registró con este depósito,
--     o lo que ya está en el libro por lo mismo y casaría
--     (fn_banco_casar_con); entonces lo de QuickBooks va detrás y pide su
--     porqué (registrar otro cobro metería el mismo dinero dos veces). El
--     que casa solo (el cruce exacto con un cobro anotado en su ventana)
--     casa solo como siempre: nunca llega aquí.
--   · UN COBRO ANOTADO DE OTRO MONTO (fn_banco_casar_con con «corrige»: el
--     cheque anotado por otro monto; o con «comision»: el cobro con
--     tarjeta depositado neto) NO es lo ya registrado de este dinero: es
--     de otra factura y otro monto. Lo de QuickBooks va primero (con su
--     nota, que fn_banco_cobrar pide mientras ese cobro siga libre); el
--     «corrígelo», detrás; el «neto de comisión», al final, como lo neto
--     de una factura (un pago de QuickBooks llega entero). (Ronda de
--     arreglo del 14-dic: antes cualquier opción de fn_banco_casar_con
--     contaba como lo ya registrado, el cobro de otra factura iba primero
--     y la tarjeta decía, en falso, que registrar la de QuickBooks
--     metería el mismo dinero dos veces.)
-- NADA SE REGISTRA SOLO por esto: son opciones que Edgar confirma. La
-- opción de QuickBooks es la de siempre (fn_banco_cobrar con sus
-- facturas), sin comisión. Su motivo es el de siempre (si antes no
-- cuadraba nada y ahora una o varias de QuickBooks lo explican justo,
-- «deposito_sin_cobro»), su texto empieza por «Pago en línea de
-- QuickBooks:» y la propuesta lleva «pago_qb»: {clase: 'pago', resultado
-- (unica, varias, suma, sumas, ninguna o cobro), desde, hasta, facturas
-- (las de sus opciones: id, num, proyecto_id, monto, pagada_el)}.
-- Solo en un depósito de un banco con el motivo de un depósito.
create or replace function public.fn_banco_pago_qb_proponer(m public.movimientos_banco, p_prop jsonb, p_ctx jsonb default null)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_txt    text := case when m.memo is null then m.desc_norm else btrim(m.desc_norm || ' ' || fn_banco_norm(m.memo)) end;
  v_desde  date := m.fecha - 10;
  v_hasta  date := m.fecha + 1;
  v_fact   jsonb;
  v_unas   jsonb;
  v_sumas  jsonb;
  v_mias   jsonb;
  v_ops    jsonb;
  v_ya     boolean;
  v_otro   boolean;
  v_pide   boolean;
  v_res    text;
  v_frase  text;
  v_lista  text;
  v_obra   text;
  v_motivo text := p_prop->>'motivo';
begin
  if p_prop is null or m.monto <= 0
     or coalesce(p_ctx->'tipos'->>m.cuenta, fn_banco_tipo_cuenta(m.cuenta)) is distinct from 'banco'
     or fn_banco_intuit(v_txt) is distinct from 'pago'
     or coalesce(v_motivo, '') not in ('deposito_sin_cobro', 'deposito_parcial', 'deposito_sin_factura', 'deposito_cobro',
                                        'deposito_cobros', 'deposito_otro_cobro', 'varios_candidatos') then
    return p_prop;
  end if;
  v_fact := case when jsonb_typeof(p_ctx->'facturas') = 'array' then p_ctx->'facturas' else fn_banco_contexto_facturas() end;
  -- LAS DE QUICKBOOKS, en su orden: las marcadas antes del depósito (o ese
  -- día) primero, la más cercana primero; después la del día siguiente; y
  -- entre iguales, la que dice que se cobró por QuickBooks, y su número.
  with q as (
    select (x->>'id')::bigint as id, x->>'num' as num, x->>'proyecto_id' as pid,
           coalesce((x->>'s1')::numeric, 0) as s1, coalesce((x->>'s2')::numeric, 0) as s2, (x->>'qb_el')::date as qb,
           row_number() over (order by ((x->>'qb_el')::date > m.fecha), abs((x->>'qb_el')::date - m.fecha),
                                       (coalesce(x->>'metodo', '') !~* '(quickbooks|intuit|qb)'), x->>'num', (x->>'id')::bigint) as o
      from jsonb_array_elements(coalesce(v_fact, '[]'::jsonb)) x
     -- (lo que deben ya viene abierto del contexto, y lo exacto, abajo, pide
     -- un monto igual al depósito: no hace falta mirarlo aquí)
     where x ? 'qb_el' and (x->>'qb_el')::date between v_desde and v_hasta),
  -- (una sola, por lo que debe EXACTO: su cuenta por cobrar; o eso con su
  -- retención; o solo su retención)
  u as (
    select q.o, q.id, q.num, q.pid, q.qb, m.monto as monto,
           case when q.s1 = m.monto
                then jsonb_build_array(jsonb_build_object('factura_id', q.id, 'monto', q.s1::text))
                when q.s1 > 0 and q.s2 > 0 and q.s1 + q.s2 = m.monto
                then jsonb_build_array(jsonb_build_object('factura_id', q.id, 'monto', q.s1::text),
                                       jsonb_build_object('factura_id', q.id, 'monto', q.s2::text, 'es_retencion', true))
                else jsonb_build_array(jsonb_build_object('factura_id', q.id, 'monto', q.s2::text, 'es_retencion', true)) end as apps,
           case when q.s1 = m.monto then ''
                when q.s1 > 0 and q.s2 > 0 and q.s1 + q.s2 = m.monto then ' con su retención'
                else ', su retención' end as que
      from q
     where q.s1 = m.monto or (q.s1 > 0 and q.s2 > 0 and q.s1 + q.s2 = m.monto) or (q.s2 > 0 and q.s2 = m.monto))
  select jsonb_agg(jsonb_build_object('o', u.o, 'id', u.id, 'num', u.num, 'proyecto_id', u.pid, 'qb', u.qb, 'monto', u.monto,
                                      'apps', u.apps, 'que', u.que) order by u.o)
    into v_unas
    from u;
  -- NINGUNA SOLA: dos o tres que suman el depósito al centavo (por lo que
  -- deben en su cuenta por cobrar), entre las 40 más cercanas.
  if v_unas is null then
    with q as (
      select (x->>'id')::bigint as id, x->>'num' as num, x->>'proyecto_id' as pid, (x->>'s1')::numeric as s1,
             (x->>'qb_el')::date as qb
        from jsonb_array_elements(coalesce(v_fact, '[]'::jsonb)) x
       where x ? 'qb_el' and (x->>'qb_el')::date between v_desde and v_hasta
         and coalesce((x->>'s1')::numeric, 0) > 0 and (x->>'s1')::numeric < m.monto
       order by abs((x->>'qb_el')::date - m.fecha), (x->>'id')::bigint
       limit 40),
    c as (
      select jsonb_build_array(to_jsonb(a), to_jsonb(b)) as fs, a.num || ',' || b.num as k
        from q a join q b on (b.num, b.id) > (a.num, a.id) and a.s1 + b.s1 = m.monto
      union all
      select jsonb_build_array(to_jsonb(a), to_jsonb(b), to_jsonb(e)), a.num || ',' || b.num || ',' || e.num
        from q a join q b on (b.num, b.id) > (a.num, a.id) join q e on (e.num, e.id) > (b.num, b.id)
       where a.s1 + b.s1 + e.s1 = m.monto)
    select jsonb_agg(z.j order by z.n, z.k)
      into v_sumas
      from (select jsonb_array_length(c.fs) as n, c.k,
                   jsonb_build_object('facturas', (select jsonb_agg(jsonb_build_object('id', f->'id', 'num', f->'num',
                                                                                        'proyecto_id', f->'pid', 'qb', f->'qb',
                                                                                        'monto', f->'s1') order by i)
                                                     from jsonb_array_elements(c.fs) with ordinality as t(f, i)),
                                      'apps', (select jsonb_agg(jsonb_build_object('factura_id', f->'id', 'monto', f->>'s1') order by i)
                                                 from jsonb_array_elements(c.fs) with ordinality as t(f, i))) as j
              from c
             order by 1, 2
             limit 6) z;
  end if;
  -- LO QUE YA ESTÁ REGISTRADO POR ESTE MONTO (un cobro anotado, los que lo
  -- suman, lo que ya está en el libro): va primero y lo de QuickBooks
  -- detrás, con su porqué. Un cobro anotado de OTRO monto («corrige», o
  -- «comision»: neto de la tarjeta) no lo es (ronda de arreglo). Y si las
  -- opciones de cobrar ya piden su porqué (un cobro anotado de otro monto
  -- libre: fn_banco_cobrar pide la nota), las de QuickBooks también.
  v_ya := exists (select 1 from jsonb_array_elements(case when jsonb_typeof(p_prop->'opciones') = 'array' then p_prop->'opciones'
                                                           else '[]'::jsonb end) o
                   where o->>'llamar' = 'fn_banco_casar_con'
                     and not coalesce(o->'args'->'p_con' ? 'corrige', false) and not coalesce(o->'args'->'p_con' ? 'comision', false));
  v_otro := exists (select 1 from jsonb_array_elements(case when jsonb_typeof(p_prop->'opciones') = 'array' then p_prop->'opciones'
                                                             else '[]'::jsonb end) o
                     where o->>'llamar' = 'fn_banco_casar_con'
                       and (coalesce(o->'args'->'p_con' ? 'corrige', false) or coalesce(o->'args'->'p_con' ? 'comision', false)));
  v_pide := v_ya or exists (select 1 from jsonb_array_elements(case when jsonb_typeof(p_prop->'opciones') = 'array'
                                                                    then p_prop->'opciones' else '[]'::jsonb end) o
                             where o->>'llamar' = 'fn_banco_cobrar' and coalesce((o->>'pide_motivo')::boolean, false));
  -- (las opciones de QuickBooks)
  select jsonb_agg(case when v_pide
                        then fn_banco_opcion_motivo(x.o) || jsonb_build_object('texto', (x.o->>'texto') || ' (con su motivo)')
                        else x.o end order by x.n)
    into v_mias
    from (select u.n,
                 jsonb_build_object('texto', format('Factura #%s (%s)%s: QuickBooks la marcó pagada el %s', u.j->>'num',
                                                    u.j->>'proyecto_id', u.j->>'que', fn_banco_dia((u.j->>'qb')::date)),
                                    'llamar', 'fn_banco_cobrar', 'pago_qb', true,
                                    'args', jsonb_build_object('p_movimiento', m.id, 'p_aplicaciones', u.j->'apps')) as o
            from jsonb_array_elements(coalesce(v_unas, '[]'::jsonb)) with ordinality as u(j, n)
          union all
          select 100 + s.n,
                 jsonb_build_object('texto', format('Facturas %s: QuickBooks las marcó pagadas %s, y juntas suman este depósito',
                                                    fn_banco_lista(array(select '#' || (f->>'num')
                                                                           from jsonb_array_elements(s.j->'facturas')
                                                                                with ordinality as t(f, k) order by k)),
                                                    fn_banco_lista(array(select 'el ' || fn_banco_dia((f->>'qb')::date)
                                                                           from jsonb_array_elements(s.j->'facturas')
                                                                                with ordinality as t(f, k) order by k))),
                                    'llamar', 'fn_banco_cobrar', 'pago_qb', true,
                                    'args', jsonb_build_object('p_movimiento', m.id, 'p_aplicaciones', s.j->'apps')) as o
            from jsonb_array_elements(coalesce(v_sumas, '[]'::jsonb)) with ordinality as s(j, n)) x;
  v_res := case when v_ya then 'cobro'
                when jsonb_array_length(coalesce(v_unas, '[]'::jsonb)) = 1 then 'unica'
                when jsonb_array_length(coalesce(v_unas, '[]'::jsonb)) > 1 then 'varias'
                when jsonb_array_length(coalesce(v_sumas, '[]'::jsonb)) = 1 then 'suma'
                when jsonb_array_length(coalesce(v_sumas, '[]'::jsonb)) > 1 then 'sumas'
                else 'ninguna' end;
  -- LAS OPCIONES, en su orden: lo ya registrado por este monto; lo de
  -- QuickBooks; lo demás como estaba (el cobro anotado de otro monto que
  -- se corrige, también), sin repetir lo de QuickBooks (la misma factura
  -- por lo mismo); y al final lo neto de una comisión (una factura, un
  -- lote o un cobro anotado).
  with b as (
    select o, n,
           o->>'llamar' = 'fn_banco_casar_con'
             and not coalesce(o->'args'->'p_con' ? 'corrige', false) and not coalesce(o->'args'->'p_con' ? 'comision', false) as ya,
           (o->>'llamar' = 'fn_banco_cobrar' and jsonb_path_exists(coalesce(o->'args'->'p_aplicaciones', '[]'::jsonb), '$[*].comision'))
             or (o->>'llamar' = 'fn_banco_casar_con' and coalesce(o->'args'->'p_con' ? 'comision', false)) as com,
           o->>'llamar' = 'fn_banco_cobrar'
             and exists (select 1 from jsonb_array_elements(coalesce(v_mias, '[]'::jsonb)) mi
                          where (select jsonb_agg(e order by e->>'factura_id', coalesce(e->>'es_retencion', ''), e->>'monto')
                                   from jsonb_array_elements(mi->'args'->'p_aplicaciones') e)
                                = (select jsonb_agg(e - 'es_retencion'
                                                    || case when coalesce((e->>'es_retencion')::boolean, false)
                                                            then jsonb_build_object('es_retencion', true) else '{}'::jsonb end
                                                    order by e->>'factura_id', coalesce(e->>'es_retencion', ''), e->>'monto')
                                     from jsonb_array_elements(coalesce(o->'args'->'p_aplicaciones', '[]'::jsonb)) e)) as repetida
      from jsonb_array_elements(case when jsonb_typeof(p_prop->'opciones') = 'array' then p_prop->'opciones' else '[]'::jsonb end)
           with ordinality as x(o, n))
  select jsonb_agg(z.o order by z.g, z.n)
    into v_ops
    from (select o, n, 1 as g from b where ya
          union all
          select o, n, 2 from jsonb_array_elements(coalesce(v_mias, '[]'::jsonb)) with ordinality as y(o, n)
          union all
          select o, n, 3 from b where not ya and not com and not repetida
          union all
          select o, n, 4 from b where com and not repetida) z;
  -- LO QUE DICE, en llano: qué es el depósito y qué encontró.
  v_lista := fn_banco_lista(array(select format('#%s (%s, el %s)', u->>'num', coalesce(p.nombre, u->>'proyecto_id'),
                                                fn_banco_dia((u->>'qb')::date))
                                    from jsonb_array_elements(coalesce(v_unas, '[]'::jsonb)) with ordinality as t(u, k)
                                    left join proyectos p on p.id = u->>'proyecto_id'
                                   order by k));
  if jsonb_array_length(coalesce(v_unas, '[]'::jsonb)) = 1 then
    select coalesce(p.nombre, v_unas->0->>'proyecto_id') into v_obra from proyectos p where p.id = v_unas->0->>'proyecto_id';
    v_obra := coalesce(v_obra, v_unas->0->>'proyecto_id');
  end if;
  v_frase := 'Pago en línea de QuickBooks: este depósito lo manda QuickBooks Payments, con lo que un cliente pagó en línea una factura '
             || 'de QuickBooks; por eso el banco no dice quién. Llega entero: la comisión de QuickBooks llega aparte, en otro cargo. '
             || case v_res
                  when 'cobro'
                  then 'Pero ya hay un cobro anotado (o algo en el libro) que lo explica, arriba: si es él, cásalo con él; registrar '
                       || 'otro cobro metería el mismo dinero dos veces.'
                       || case when v_mias is not null
                               then ' Lo que QuickBooks marcó pagado esos días por este monto va detrás, y pide su porqué.'
                               else '' end
                  when 'unica'
                  then format('QuickBooks marcó pagada la factura #%s (%s) el %s, justo por este monto%s: si es ella, elígela y su '
                              'cobro se registra con este depósito. Nada se registra solo.', v_unas->0->>'num', v_obra,
                              fn_banco_dia((v_unas->0->>'qb')::date), v_unas->0->>'que')
                  when 'varias'
                  then format('QuickBooks marcó pagadas %s facturas por este mismo monto entre el %s y el %s: %s. No sé cuál es: '
                              'elige la que diga QuickBooks (su pago dice qué factura cobró). Nada se registra solo.',
                              jsonb_array_length(v_unas), fn_banco_dia(v_desde), fn_banco_dia(v_hasta), v_lista)
                  when 'suma'
                  then format('Ninguna factura que QuickBooks marcó pagada esos días es de este monto, pero las facturas %s, que '
                              'QuickBooks marcó pagadas %s, juntas lo suman justo (QuickBooks a veces junta varios pagos en un '
                              'depósito): si son ellas, elígelas. Nada se registra solo.',
                              fn_banco_lista(array(select '#' || (f->>'num')
                                                     from jsonb_array_elements(v_sumas->0->'facturas') with ordinality as t(f, k)
                                                    order by k)),
                              fn_banco_lista(array(select 'el ' || fn_banco_dia((f->>'qb')::date)
                                                     from jsonb_array_elements(v_sumas->0->'facturas') with ordinality as t(f, k)
                                                    order by k)))
                  when 'sumas'
                  then format('Ninguna factura que QuickBooks marcó pagada esos días es de este monto, pero hay %s combinaciones de '
                              'dos o tres de ellas que juntas lo suman justo: elige la que diga QuickBooks. Nada se registra solo.',
                              jsonb_array_length(v_sumas))
                  else format('No encuentro ninguna factura que QuickBooks marcara pagada del %s al %s por este monto, ni dos o tres '
                              'que lo sumen. Mira en QuickBooks qué factura cobró este pago y elígela abajo; si QuickBooks todavía no '
                              'la marcó pagada, en cuanto la app lo sepa esta propuesta se rehace.',
                              fn_banco_dia(v_desde), fn_banco_dia(v_hasta)) end
             -- (ronda de arreglo: un cobro anotado de OTRO monto, abajo; lo
             -- de QuickBooks no se lo salta, pero pide su nota)
             || case when v_otro and not v_ya
                     then case when v_mias is not null
                               then ' Abajo hay también un cobro anotado sin su depósito, de otro monto. Si de verdad fuera este '
                                    || 'dinero, corrígelo desde ahí; si no, registrar lo de QuickBooks pide una nota que diga por qué '
                                    || '(la app la pide mientras ese cobro siga sin su depósito).'
                               else ' Abajo hay un cobro anotado sin su depósito, de otro monto: si de verdad fuera este dinero, '
                                    || 'corrígelo desde ahí.' end
                     else '' end;
  return p_prop
         || jsonb_build_object(
              'motivo', case when v_mias is not null and not v_ya and v_motivo in ('deposito_parcial', 'deposito_sin_factura')
                             then 'deposito_sin_cobro' else v_motivo end,
              'texto', v_frase,
              'pago_qb', jsonb_build_object(
                           'clase', 'pago', 'resultado', v_res, 'desde', v_desde, 'hasta', v_hasta,
                           'facturas', coalesce((select jsonb_agg(jsonb_build_object('id', f->'id', 'num', f->'num',
                                                                                     'proyecto_id', f->'proyecto_id',
                                                                                     'monto', f->'monto', 'pagada_el', f->'qb')
                                                                  order by k)
                                                   from (select u as f, k from jsonb_array_elements(coalesce(v_unas, '[]'::jsonb))
                                                                                with ordinality as t(u, k)
                                                         union all
                                                         select ff, 100 * s + kk
                                                           from jsonb_array_elements(coalesce(v_sumas, '[]'::jsonb))
                                                                with ordinality as t(sj, s)
                                                          cross join lateral jsonb_array_elements(sj->'facturas')
                                                                with ordinality as t2(ff, kk)) w), '[]'::jsonb)))
         || case when v_ops is not null then jsonb_build_object('opciones', v_ops) else '{}'::jsonb end;
end $$;
revoke execute on function public.fn_banco_pago_qb_proponer(public.movimientos_banco, jsonb, jsonb)
  from public, anon, authenticated, service_role;

-- (14-dic-2026, C-F33) QUIÉN PAGA POR UN CLIENTE, en la propuesta de un
-- depósito del banco (lo último que se le hace, en fn_banco_proponer). Dos
-- cosas, y ninguna registra nada:
--   1. SI LO MANDA UN PAGADOR QUE EDGAR YA DIJO (banco_pagadores, vivo: el
--      depósito trae todas sus palabras, enteras), lo de su cliente POR EL
--      MONTO EXACTO va PRIMERO en su bloque: sus facturas por cobrar
--      (fn_banco_cobrar, sin comisión, que suman justo el depósito) delante
--      de las demás facturas, y sus cobros anotados (fn_banco_casar_con con
--      el cobro, o con las líneas de su asiento: varios candidatos) delante
--      de los demás cobros. «Su cliente»: la obra que se dijo y las demás
--      del mismo cliente (proyectos.cliente, como esté hoy). Lo que no es
--      exacto (una parte de una factura, neto de una comisión, un cobro que
--      se corrige) NO se mueve: un pagador conocido no hace cuadrar lo que
--      no cuadra. Lo demás de la lista queda en su orden. La propuesta lo
--      dice («Me dijiste que … paga por …»), con «pagador» (los pagadores
--      que se aplicaron, y si hubo algo exacto suyo) y la marca «pagador»
--      en cada opción movida. El motivo no cambia. Nada casa ni se
--      registra solo por esto: el casado automático sigue siendo solo el
--      cruce exacto con el libro y las reglas fijas (y el que ya hacía,
--      con un pagador o sin él, lo sigue haciendo igual).
--   2. SI NO, y es un depósito sin cobro que cuadra justo con UNA SOLA
--      factura abierta (una opción exacta, sin comisión: pida o no su
--      motivo, que es de registrar el cobro y no de quién paga), el
--      banco nombra a alguien (fn_banco_pagador_de) y no nombra la obra ni
--      el cliente de esa factura (una palabra de 4 letras o más de su
--      nombre, salvo las de cualquier empresa: HOLDINGS, GROUP…), la
--      propuesta lleva «pagador_ofrece»: ¿este pagador es ese cliente?, con
--      lo que hay que llamar para recordarlo (fn_banco_pagador_alta). Su
--      texto no cambia: la pregunta la hace la pantalla.
-- Solo en un depósito de un banco, con el motivo de un depósito.
create or replace function public.fn_banco_pagador_proponer(m public.movimientos_banco, p_prop jsonb, p_ctx jsonb default null)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_txt   text := case when m.memo is null then m.desc_norm else btrim(m.desc_norm || ' ' || fn_banco_norm(m.memo)) end;
  v_pags  jsonb;
  v_obras text[];
  v_ops   jsonb;
  v_n     int;
  v_cli   text;
  v_nom   text;
  v_pag   text;
  v_ids   bigint[];
  v_f     record;
  v_fact  jsonb;
  c_comunes constant text[] := array['HOLDINGS', 'GROUP', 'SERVICES', 'SERVICE', 'CONSTRUCTION', 'COMPANY', 'ENTERPRISES',
                                     'PROPERTIES', 'PROPERTY', 'INVESTMENTS', 'MANAGEMENT', 'DEVELOPMENT', 'HOMES', 'HOME', 'ELECTRIC',
                                     'ELECTRICAL', 'SOLUTIONS', 'PARTNERS', 'CAPITAL', 'REALTY', 'TRUST', 'FAMILY', 'CORP',
                                     'CORPORATION', 'INCORPORATED', 'LIMITED', 'BUILDERS', 'CONTRACTORS', 'GENERAL'];
begin
  if p_prop is null or m.monto <= 0
     or coalesce(p_ctx->'tipos'->>m.cuenta, fn_banco_tipo_cuenta(m.cuenta)) is distinct from 'banco'
     or coalesce(p_prop->>'motivo', '') not in ('deposito_sin_cobro', 'deposito_parcial', 'deposito_sin_factura', 'deposito_cobro',
                                                 'deposito_cobros', 'deposito_otro_cobro', 'varios_candidatos', 'otro_lado_nombrado')
     -- (14-dic-2026, C-F36: el pago en línea de QuickBooks lo manda
     -- QuickBooks Payments, no quien paga por un cliente: ni se pregunta ni
     -- se ordena por un pagador; lo suyo lo hace fn_banco_pago_qb_proponer)
     or fn_banco_intuit(v_txt) is not distinct from 'pago' then
    return p_prop;
  end if;
  -- 1. Los pagadores que Edgar ya dijo y que este depósito nombra.
  select coalesce(jsonb_agg(jsonb_build_object('id', a.id, 'pagador', a.pagador, 'proyecto_id', a.proyecto_id,
                                               'cliente', coalesce(nullif(btrim(p.cliente), ''), nullif(btrim(a.cliente), ''),
                                                                   p.nombre, a.proyecto_id))
                            order by a.creado_el, a.id), '[]'::jsonb)
    into v_pags
    from banco_pagadores a
    left join proyectos p on p.id = a.proyecto_id
   where a.activa
     and not exists (select 1 from regexp_split_to_table(a.pagador, ' ') w(w)
                      where position(' ' || w.w || ' ' in ' ' || v_txt || ' ') = 0);
  -- (lo que debe cada factura abierta —su cuenta por cobrar, s1, y su
  -- retención, s2—: lo trae el contexto del «Casar»; sin él, se lee. Una
  -- opción de facturas es EXACTA si cobra cada factura por lo que debe
  -- entero, sin comisión: «Parte de la factura» cobra el depósito, no la
  -- factura, y no lo es)
  if jsonb_array_length(v_pags) > 0 or p_prop->>'motivo' = 'deposito_sin_cobro' then
    v_fact := case when jsonb_typeof(p_ctx->'facturas') = 'array' then p_ctx->'facturas' else fn_banco_contexto_facturas() end;
  end if;
  if jsonb_array_length(v_pags) > 0 then
    -- (sus obras: la que se dijo y las de su mismo cliente, como está hoy en Proyectos)
    v_obras := array(select x->>'proyecto_id' from jsonb_array_elements(v_pags) x)
               || coalesce((select array_agg(distinct p.id)
                              from proyectos p
                             where nullif(btrim(p.cliente), '') is not null
                               and lower(btrim(p.cliente)) in (select lower(btrim(p2.cliente)) from proyectos p2
                                                                where p2.id in (select x->>'proyecto_id'
                                                                                  from jsonb_array_elements(v_pags) x))),
                           '{}'::text[]);
    with fa as (
      select (x->>'id')::bigint as id, (x->>'s1')::numeric as s1, (x->>'s2')::numeric as s2
        from jsonb_array_elements(coalesce(v_fact, '[]'::jsonb)) x),
    o as (
      select x.o, x.n,
             case when x.o->>'llamar' = 'fn_banco_cobrar' and jsonb_typeof(x.o->'args'->'p_aplicaciones') = 'array' then 'f'
                  when x.o->>'llamar' = 'fn_banco_casar_con'
                       and (x.o->'args'->'p_con' ? 'cobro' or jsonb_typeof(x.o->'args'->'p_con'->'lineas') = 'array') then 'c' end as k
        from jsonb_array_elements(case when jsonb_typeof(p_prop->'opciones') = 'array' then p_prop->'opciones'
                                       else '[]'::jsonb end) with ordinality as x(o, n)),
    ob as (
      select o.n, o.k,
             -- (las obras que toca: las de sus facturas —o la de un anticipo—, o las del cobro anotado con que casa)
             (select array_agg(distinct z.pid)
                from (select coalesce((select f.proyecto_id from facturas f
                                        where f.id = case when (e->>'factura_id') ~ '^-?[0-9]{1,18}$' then (e->>'factura_id')::bigint end),
                                      e->>'proyecto_id') as pid
                        from jsonb_array_elements(case when o.k = 'f' then o.o->'args'->'p_aplicaciones' else '[]'::jsonb end) e
                       where e ? 'factura_id' or e ? 'proyecto_id'
                      union all
                      select ap.proyecto_id
                        from aplicaciones_cobro ap
                       where o.k = 'c' and (o.o->'args'->'p_con'->>'cobro') ~ '^[0-9a-fA-F-]{36}$'
                         and ap.cobro_id = (o.o->'args'->'p_con'->>'cobro')::uuid
                      union all
                      select ap.proyecto_id
                        from cobros cb
                        join aplicaciones_cobro ap on ap.cobro_id = cb.id
                       where o.k = 'c' and jsonb_typeof(o.o->'args'->'p_con'->'lineas') = 'array'
                         and cb.contabilizado_en in (select (l->>'asiento_id')::uuid
                                                       from jsonb_array_elements(o.o->'args'->'p_con'->'lineas') l
                                                      where (l->>'asiento_id') ~ '^[0-9a-fA-F-]{36}$')) z
               where z.pid is not null) as obras,
             -- (¿por el monto EXACTO? Sin comisión ni «corrige»; las facturas, cada una por lo que debe entero —su
             -- cuenta por cobrar, o su retención—, sumando justo el depósito)
             case when o.k = 'f'
                  then not jsonb_path_exists(o.o->'args'->'p_aplicaciones', '$[*].comision')
                       and not exists (select 1 from jsonb_array_elements(o.o->'args'->'p_aplicaciones') e
                                        where not exists (select 1 from fa
                                                           where fa.id = case when (e->>'factura_id') ~ '^-?[0-9]{1,18}$'
                                                                              then (e->>'factura_id')::bigint end
                                                             and (e->>'monto') ~ '^-?[0-9]+(\.[0-9]{1,2})?$'
                                                             and (e->>'monto')::numeric
                                                                 = case when coalesce((e->>'es_retencion')::boolean, false)
                                                                        then fa.s2 else fa.s1 end))
                       and (select sum((e->>'monto')::numeric) from jsonb_array_elements(o.o->'args'->'p_aplicaciones') e
                             where (e->>'monto') ~ '^-?[0-9]+(\.[0-9]{1,2})?$') = m.monto
                  when o.k = 'c' then not (o.o->'args'->'p_con' ? 'comision' or o.o->'args'->'p_con' ? 'corrige')
                  else false end as exacta
        from o),
    z as (
      select o.o, o.n, (ob.obras is not null and ob.exacta and ob.obras <@ v_obras) as al,
             min(o.n) over (partition by o.k) as primero
        from o join ob on ob.n = o.n)
    -- (lo suyo exacto, al lugar del primero de su bloque; lo demás, donde estaba)
    select jsonb_agg(case when z.al then z.o || jsonb_build_object('pagador', true) else z.o end
                     order by case when z.al then z.primero else z.n end, (not z.al), z.n),
           count(*) filter (where z.al)
      into v_ops, v_n
      from z;
    select string_agg(distinct '«' || (x->>'pagador') || '»', ' / '), string_agg(distinct x->>'cliente', ' o ')
      into v_nom, v_cli
      from jsonb_array_elements(v_pags) x;
    return p_prop
           || case when coalesce(v_n, 0) > 0 then jsonb_build_object('opciones', v_ops) else '{}'::jsonb end
           || jsonb_build_object(
                'pagador', jsonb_build_object('alias', v_pags, 'exacta', coalesce(v_n, 0) > 0),
                'texto', coalesce(p_prop->>'texto' || ' ', '')
                         || case when coalesce(v_n, 0) > 0
                                 then format('Me dijiste que %s paga por %s: lo suyo por este monto exacto va primero (si es eso, '
                                             'elígelo; nada se registra solo).', v_nom, v_cli)
                                 else format('Me dijiste que %s paga por %s, pero este depósito no cuadra justo con nada suyo por '
                                             'cobrar: míralo bien antes de elegir.', v_nom, v_cli) end);
  end if;
  -- 2. Si no: ¿este pagador es el cliente de la ÚNICA factura que cuadra justo?
  if p_prop->>'motivo' is distinct from 'deposito_sin_cobro' or jsonb_typeof(p_prop->'opciones') is distinct from 'array' then
    return p_prop;
  end if;
  v_pag := fn_banco_pagador_de(m.desc_norm);
  if v_pag is null then
    return p_prop;
  end if;
  select array_agg(distinct (e->>'factura_id')::bigint) into v_ids
    from jsonb_array_elements(p_prop->'opciones') o
    cross join lateral jsonb_array_elements(case when jsonb_typeof(o->'args'->'p_aplicaciones') = 'array'
                                                 then o->'args'->'p_aplicaciones' else '[]'::jsonb end) e
   where o->>'llamar' = 'fn_banco_cobrar' and (e->>'factura_id') ~ '^-?[0-9]{1,18}$'
     and not jsonb_path_exists(o->'args'->'p_aplicaciones', '$[*].comision')
     and (select count(distinct e2->>'factura_id') from jsonb_array_elements(o->'args'->'p_aplicaciones') e2) = 1
     and (select sum((e2->>'monto')::numeric) from jsonb_array_elements(o->'args'->'p_aplicaciones') e2
           where (e2->>'monto') ~ '^-?[0-9]+(\.[0-9]{1,2})?$') = m.monto
     -- (por lo que debe entera: no «una parte de»)
     and not exists (select 1 from jsonb_array_elements(o->'args'->'p_aplicaciones') e2
                      where not exists (select 1 from jsonb_array_elements(coalesce(v_fact, '[]'::jsonb)) x
                                         where (x->>'id') = (e2->>'factura_id')
                                           and (e2->>'monto') ~ '^-?[0-9]+(\.[0-9]{1,2})?$'
                                           and (e2->>'monto')::numeric
                                               = case when coalesce((e2->>'es_retencion')::boolean, false)
                                                      then (x->>'s2')::numeric else (x->>'s1')::numeric end));
  if coalesce(cardinality(v_ids), 0) <> 1 then
    return p_prop;
  end if;
  select f.id, f.num, f.proyecto_id, p.nombre, nullif(btrim(p.cliente), '') as cliente into v_f
    from facturas f
    join proyectos p on p.id = f.proyecto_id
   where f.id = v_ids[1];
  if not found
     or exists (select 1 from regexp_split_to_table(fn_banco_norm(concat_ws(' ', v_f.nombre, v_f.cliente)), ' ') w(w)
                 where length(w.w) >= 4 and w.w <> all (c_comunes)
                   and position(' ' || w.w || ' ' in ' ' || v_txt || ' ') > 0) then
    return p_prop;
  end if;
  return p_prop || jsonb_build_object('pagador_ofrece', jsonb_build_object(
    'pagador', v_pag, 'proyecto_id', v_f.proyecto_id, 'obra', v_f.nombre, 'cliente', coalesce(v_f.cliente, v_f.nombre),
    'factura_id', v_f.id, 'factura', v_f.num, 'monto', m.monto,
    'llamar', 'fn_banco_pagador_alta',
    'args', jsonb_build_object('p_movimiento', m.id, 'p_proyecto', v_f.proyecto_id, 'p_pagador', v_pag)));
end $$;
revoke execute on function public.fn_banco_pagador_proponer(public.movimientos_banco, jsonb, jsonb)
  from public, anon, authenticated, service_role;

-- LA PROPUESTA, con las partidas de la APERTURA delante: si el movimiento
-- puede ser una partida en tránsito de la conciliación de apertura (lo que
-- QuickBooks tenía al 30-sep y el banco trae ahora: fn_banco_apertura_opciones),
-- sus opciones van primero y el motivo es «partida_apertura» (clasificarlo
-- o cobrarlo lo metería dos veces: ya está en el saldo de la apertura); lo
-- demás que se proponía sigue abajo, por si no lo es. Una PARTE posible (un
-- depósito del 30 que el banco trajo en partes) solo se añade al final. Lo
-- que casaría con el libro, un duplicado por decir y el otro lado de una
-- transferencia, primero.
create or replace function public.fn_banco_proponer(m public.movimientos_banco, p_cands jsonb, p_obra jsonb, p_ctx jsonb default null,
                                                    p_otros jsonb default null)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  -- (14-dic-2026, C-F36: lo primero, EL PAGO EN LÍNEA DE QUICKBOOKS en un
  -- depósito de QuickBooks Payments —la factura que QuickBooks marcó
  -- pagada por ese monto, primero—: fn_banco_pago_qb_proponer; lo demás,
  -- el aviso de la apertura y las capas de abajo, encima de eso)
  v_base jsonb := fn_banco_pago_qb_proponer(m, fn_banco_proponer_base(m, p_cands, p_obra, p_ctx, p_otros), p_ctx);
  -- (ronda 4b: y, al salir, EL PRINCIPIO en sus opciones —el patrimonio del
  -- accionista y el depósito que explica una factura piden su motivo—:
  -- fn_banco_opciones_principio; y, lo último, 14-dic-2026, C-F33: QUIÉN
  -- PAGA POR UN CLIENTE en un depósito —lo suyo exacto primero, o la
  -- pregunta—: fn_banco_pagador_proponer)
  v_ap   jsonb;
  v_av   text;
begin
  -- (Ronda 4: la apertura de esta cuenta sin conciliar todavía y un cheque
  -- o un depósito de los primeros días: puede ser de septiembre. Se dice,
  -- y lo que lo clasifica, lo cobra o lo paga pide su motivo.)
  if v_base->>'motivo' is distinct from 'posible_duplicado' then
    v_av := fn_banco_apertura_aviso(m);
    if v_av is not null then
      v_base := v_base || jsonb_build_object(
        'texto', coalesce(v_base->>'texto' || ' ', '') || 'Ojo: ' || v_av,
        'aviso_apertura', v_av,
        -- (ronda 4: también pagar a un proveedor y la cuota de un préstamo,
        -- que ahora lo frenan igual: fn_banco_apertura_freno)
        'opciones', (select jsonb_agg(case when o->>'llamar' in ('fn_banco_clasificar', 'fn_banco_cobrar', 'fn_banco_transferencia',
                                                                 'fn_banco_pagar_proveedor', 'fn_prestamo_cuota')
                                           then fn_banco_opcion_motivo(o) else o end order by n)
                       from jsonb_array_elements(coalesce(v_base->'opciones', '[]'::jsonb)) with ordinality as x(o, n)));
      v_base := jsonb_strip_nulls(v_base);
    end if;
  end if;
  if v_base->>'motivo' in ('posible_duplicado', 'transferencia_otro_lado', 'varios_candidatos')
     or (p_ctx is not null and not coalesce(p_ctx->'aper_cuentas' ? m.cuenta, false)) then
    return fn_banco_pagador_proponer(m, fn_banco_opciones_principio(m, v_base, p_ctx), p_ctx);
  end if;
  v_ap := fn_banco_apertura_opciones(m);
  if v_ap is null then
    return fn_banco_pagador_proponer(m, fn_banco_opciones_principio(m, v_base, p_ctx), p_ctx);
  end if;
  if coalesce((v_ap->>'fuertes')::int, 0) = 0 then
    return fn_banco_pagador_proponer(m, fn_banco_opciones_principio(m, v_base || jsonb_build_object(
      'texto', coalesce(v_base->>'texto', '')
               || case when v_ap ? 'contradice'
                       -- (ronda 4d: lo que el banco dice que es de una cuenta de la
                       -- empresa o de la personal de Edgar)
                       then format(' O la partida en tránsito de la conciliación de apertura del mismo monto, aunque %s: si de verdad '
                                   'es ella, cásalo con ella con su motivo.', v_ap->>'contradice')
                       else ' O una parte de una partida en tránsito de la conciliación de apertura (el banco la trajo en partes): si '
                            'lo es, cásalo con ella con su motivo.' end,
      'opciones', coalesce(v_base->'opciones', '[]'::jsonb) || (v_ap->'opciones')), p_ctx), p_ctx);
  end if;
  return fn_banco_opciones_principio(m, jsonb_strip_nulls(v_base || jsonb_build_object(
    'motivo', 'partida_apertura', 'regla', 'R0 apertura', 'motivo_si_no', v_base->>'motivo',
    'texto', 'Puede ser una partida en tránsito de la conciliación de apertura (lo que QuickBooks tenía al 30-sep y el banco trae '
             'ahora): ya está en el saldo de la apertura. Si lo es, cásalo con ella; clasificarlo o registrar un cobro lo metería '
             'dos veces.' || coalesce(' Si no lo es: ' || (v_base->>'texto'), ''),
    -- (Ronda 4: las opciones de siempre van detrás, y piden su motivo:
    -- fn_banco_clasificar las rechaza sin él —«puede ser una partida en
    -- tránsito»—. Antes iban sin marcar y, pulsadas tal cual, fallaban.)
    'opciones', (v_ap->'opciones')
                || coalesce((select jsonb_agg(fn_banco_opcion_motivo(o) order by n)
                               from jsonb_array_elements(coalesce(v_base->'opciones', '[]'::jsonb)) with ordinality as x(o, n)),
                            '[]'::jsonb))), p_ctx);
end $$;
revoke execute on function public.fn_banco_proponer(public.movimientos_banco, jsonb, jsonb, jsonb, jsonb)
  from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------
-- 3 · LA MARCA y lo que un auditor lee: los de la c6-banco.sql de hoy (sus
--     secciones 0 y 13), tal cual.
-- ---------------------------------------------------------------------
create or replace function public.fn_banco_version()
returns bigint
language sql
immutable
set search_path = public, pg_temp
as $$ select 2026121406::bigint $$;
revoke execute on function public.fn_banco_version() from public, anon, authenticated, service_role;

comment on function public.fn_banco_intuit(text)                   is 'c6 (C-F36): ¿es de QuickBooks (Intuit), y qué? «pago» (el pago en línea de QuickBooks Payments, entero), «comision» (su TRAN FEE, aparte) o «suscripcion» (el programa), por el texto del banco; nulo si no (ni un préstamo ni la nómina de QuickBooks; ni otro depósito de Intuit que no mande «Intuit Payments Inc.»). Interna.';
comment on function public.fn_banco_pago_qb_proponer(public.movimientos_banco, jsonb, jsonb) is 'c6 (C-F36): en la propuesta de un pago en línea de QuickBooks, primero la factura (o varias, o dos o tres que suman) que QuickBooks marcó pagada por ese monto exacto entre 10 días antes y 1 después; lo ya registrado por ese monto sigue primero (un cobro anotado de otro monto, no) y lo neto de comisión, al final. Nada se registra solo. Interna.';
comment on function public.fn_banco_dia(date)                      is 'c6 (C-F36): un día en palabras («4 de diciembre»). Interna.';
comment on function public.fn_banco_lista(text[])                  is 'c6 (C-F36): una lista en palabras («a, b y c»). Interna.';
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
    perform set_config('mx_cf36.sello', 'si', true);
  end if;
  if exists (select 1
               from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
               full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
                      on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    perform public.fn_libro_huellas_sellar('c6-banco.sql (arreglo C-F36 del 14-dic-2026)');
  end if;
end $$;

-- ---------------------------------------------------------------------
-- 5 · LO QUE SE COMPRUEBA EN LA BASE. Si algo no sale como se espera,
--     se para con un error y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
do $$
declare
  v_filas text[] := '{}';
  v_ya    boolean := current_setting('mx_cf36.antes', true) = '2026121406';
  v_sello boolean := coalesce(current_setting('mx_cf36.sello', true), '') = 'si';
  v_hue   text;
  v_ok    boolean;
  v_det   text;
  v_cta   text;
  v_fee   text := coalesce((select d.cuenta from public.banco_descriptores d where d.clave = 'cargo_banco'), '6130');
  v_sw    boolean := public.fn_puente_cuenta_mal('6500') is null;
  v_ctx   jsonb;
  v_m     public.movimientos_banco;
  v_r     jsonb;
  v_res   text;
  v_esp   text;
  v_err   text;
  v_lee   text;
begin
  if public.fn_banco_version() is distinct from 2026121406 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F36 NO se aplicó, no se tocó nada: la marca del banco quedó en %s, y es 2026121406.',
                       public.fn_banco_version());
  end if;
  v_filas := v_filas || case when v_ya then 'ok: ya tenía la marca del banco 2026121406 (este arreglo ya estaba pegado): no se cambió nada'
                             else 'ok: la marca del banco pasó a 2026121406' end;
  -- las funciones nuevas, internas; y la que ya leía la app, como estaba
  if exists (select 1 from pg_proc p
              where p.pronamespace = 'public'::regnamespace
                and p.proname in ('fn_banco_intuit', 'fn_banco_dia', 'fn_banco_lista', 'fn_banco_pago_qb_proponer')
                and (p.prosecdef or has_function_privilege('authenticated', p.oid, 'execute')
                     or has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('service_role', p.oid, 'execute')))
     or (select count(*) from pg_proc p
          where p.pronamespace = 'public'::regnamespace
            and p.proname in ('fn_banco_intuit', 'fn_banco_dia', 'fn_banco_lista', 'fn_banco_pago_qb_proponer')) <> 4
     or exists (select 1 from pg_proc p
                 where p.pronamespace = 'public'::regnamespace and p.prosecdef
                   and p.proname in ('fn_banco_otro_lado', 'fn_banco_contexto_facturas', 'fn_banco_firma', 'fn_banco_proponer_base',
                                     'fn_banco_pagador_proponer', 'fn_banco_proponer', 'fn_banco_pagador_de'))
     or exists (select 1 from pg_proc p
                 where p.pronamespace = 'public'::regnamespace
                   and p.proname in ('fn_banco_otro_lado', 'fn_banco_contexto_facturas', 'fn_banco_firma', 'fn_banco_proponer_base',
                                     'fn_banco_pagador_proponer', 'fn_banco_proponer')
                   and (has_function_privilege('authenticated', p.oid, 'execute') or has_function_privilege('anon', p.oid, 'execute')
                        or has_function_privilege('service_role', p.oid, 'execute')))
     or not has_function_privilege('authenticated', 'public.fn_banco_pagador_de(text)', 'execute')
     or has_function_privilege('anon', 'public.fn_banco_pagador_de(text)', 'execute') then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F36 NO se aplicó, no se tocó nada: las funciones no quedaron con sus permisos (las nuevas, sin llamar '
                'desde fuera; las que cambian, como estaban). Avisa.';
  end if;
  v_filas := v_filas || 'ok: las cuatro funciones nuevas no las puede llamar nadie desde fuera (ni sin sesión, ni el equipo, ni la app), ninguna es SECURITY DEFINER, y las que cambian siguen con sus permisos de siempre'::text;
  -- LA PRUEBA, con movimientos que no se guardan (la propuesta se pide
  -- para un depósito, una comisión y una suscripción de prueba, en tu
  -- primer banco, con dos facturas de prueba en la lista: nada se escribe)
  --   · el depósito de QuickBooks, como XFER: la factura de prueba que
  --     QuickBooks marcó pagada hace dos días va primero, marcada, y el
  --     texto lo dice; sin la pregunta de quién paga, sin botones del
  --     accionista ni de las cuentas propias; el banco dice que lo manda
  --     QuickBooks Payments (nunca la otra mitad de un pase entre cuentas
  --     propias); y con un cobro anotado de otro monto que se corrige, la
  --     factura sigue primero;
  --   · el mismo monto por Zelle (no es de QuickBooks): como antes;
  --   · la comisión «TRAN FEE» de Intuit: un botón, a 6130 (la cuenta de
  --     los cargos del banco); la suscripción de QuickBooks: un botón, a
  --     6500;
  --   · y lo que se lee del texto del banco.
  v_cta := (select c.codigo from public.cuentas c
             where c.activa and c.imputable and public.fn_banco_tipo_cuenta(c.codigo) = 'banco' order by c.codigo limit 1);
  v_lee := (select string_agg(coalesce(public.fn_banco_intuit(public.fn_banco_norm(x.t)), '-'), '|' order by x.n)
              from unnest(array['REAL TIME TRANSFER RECD FROM ABA/CONTR BNK-099999999 FROM: Intuit Payments Inc. REF: 1A2B INFO: TEXT- IID: 1',
                                'ORIG CO NAME:INTUIT 47205311 ORIG ID:9999999999 CO ENTRY DESCR:TRAN FEE SEC:CCD',
                                'INTUIT *QUICKBOOKS 800-446-8848 CA', 'ORIG CO NAME:QUICKBOOKS CAPITAL CO ENTRY DESCR:LOAN',
                                'INTUIT PAYROLL S 261204 ZZ PRUEBA', 'ZELLE PAYMENT FROM ZZ PRUEBA ARREGLO',
                                'INTUIT PAYMENTS DEPOSIT 261204 ZZ PRUEBA', 'INTUIT *QUICKBOOKS PAYROLL 800-446-8848 CA']) with ordinality as x(t, n))
           || ' de=' || coalesce(public.fn_banco_pagador_de('REAL TIME TRANSFER RECD FROM ABA/CONTR BNK-099999999 FROM: ZZ PRUEBA ARREGLO LLC REF: 1A2B'), '-');
  if v_lee is distinct from 'pago|comision|suscripcion|-|-|-|-|- de=ZZ PRUEBA ARREGLO LLC' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F36 NO se aplicó, no se tocó nada: lo que se lee del texto del banco no salió como se espera (%s). '
                       'Avisa.', v_lee);
  end if;
  if v_cta is not null then
    begin
      v_ctx := public.fn_banco_contexto(true)
               || jsonb_build_object('facturas', jsonb_build_array(
                    jsonb_build_object('id', -990361, 'num', 'ZZ-ARREGLO-A', 'proyecto_id', 'zz-arreglo-cf36', 'fecha', current_date - 20,
                                       's1', 97531.86, 's2', 0, 'marcada', true, 'qb_el', current_date - 2, 'metodo', 'quickbooks'),
                    jsonb_build_object('id', -990362, 'num', 'ZZ-ARREGLO-B', 'proyecto_id', 'zz-arreglo-cf36', 'fecha', current_date - 1,
                                       's1', 97531.86, 's2', 0, 'marcada', false)));
      v_m := jsonb_populate_record(null::public.movimientos_banco,
             jsonb_build_object('id', gen_random_uuid(), 'cuenta', v_cta, 'fecha', current_date, 'monto', 97531.86, 'tipo_banco', 'XFER',
                                'descripcion', 'REAL TIME TRANSFER RECD FROM ABA/CONTR BNK-099999999 FROM: Intuit Payments Inc. REF: 1A2B INFO: TEXT- IID: 1',
                                'desc_norm', public.fn_banco_norm('REAL TIME TRANSFER RECD FROM ABA/CONTR BNK-099999999 FROM: Intuit Payments Inc. REF: 1A2B INFO: TEXT- IID: 1'),
                                'estado', 'pendiente', 'origen', 'archivo'));
      v_r := public.fn_banco_proponer(v_m, '[]'::jsonb, '{}'::jsonb, v_ctx, null);
      v_res := format('qb=%s:%s:%s:%s:%s', v_r->>'motivo', v_r->'pago_qb'->>'resultado',
                      v_r->'opciones'->0->'args'->'p_aplicaciones'->0->>'factura_id',
                      coalesce((v_r->'opciones'->0->>'pago_qb')::boolean, false),
                      case when v_r->>'texto' like 'Pago en línea de QuickBooks:%#ZZ-ARREGLO-A%' and not (v_r ? 'pagador_ofrece')
                                and not (v_r ? 'otro_lado')
                                and not exists (select 1 from jsonb_array_elements(coalesce(v_r->'opciones', '[]'::jsonb)) o
                                                 where o->>'llamar' in ('fn_banco_clasificar', 'fn_banco_transferencia'))
                           then 't' else 'f' end);
      -- (el banco dice que lo manda QuickBooks Payments: nunca la otra
      -- mitad de un pase entre cuentas propias)
      v_res := v_res || format(' ol=%s:%s', coalesce(public.fn_banco_otro_lado(v_m)->>'nombra', '-'),
                               coalesce(public.fn_banco_lados(public.fn_banco_otro_lado(v_m), v_m.cuenta,
                                                              jsonb_build_object('clase', 'propia', 'cuenta', v_m.cuenta),
                                                              'ZZ-ARREGLO-OTRA')->>'solas', '-'));
      -- (un cobro anotado de otro monto, que se corrige: lo de QuickBooks
      -- va primero igual)
      v_r := public.fn_banco_pago_qb_proponer(v_m, jsonb_build_object(
               'motivo', 'deposito_otro_cobro', 'texto', 'x', 'opciones', jsonb_build_array(
                 jsonb_build_object('texto', 'Es el cobro de prueba, anotado por otro monto. Corrígelo', 'llamar', 'fn_banco_casar_con',
                                    'pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
                                    'args', jsonb_build_object('p_movimiento', v_m.id,
                                                               'p_con', jsonb_build_object('cobro', gen_random_uuid(), 'corrige', true))),
                 jsonb_build_object('texto', 'Factura #ZZ-ARREGLO-A (zz-arreglo-cf36)', 'llamar', 'fn_banco_cobrar',
                                    'pide_motivo', true, 'pide', jsonb_build_array('p_notas'),
                                    'args', jsonb_build_object('p_movimiento', v_m.id, 'p_aplicaciones',
                                                               jsonb_build_array(jsonb_build_object('factura_id', -990361,
                                                                                                    'monto', '97531.86')))))),
               v_ctx);
      v_res := v_res || format(' otro=%s:%s:%s', v_r->'pago_qb'->>'resultado', coalesce((v_r->'opciones'->0->>'pago_qb')::boolean, false),
                               coalesce(v_r->'opciones'->1->'args'->'p_con' ? 'corrige', false));
      v_m.descripcion := 'ZELLE PAYMENT FROM ZZ PRUEBA ARREGLO';
      v_m.desc_norm := public.fn_banco_norm(v_m.descripcion);
      v_m.tipo_banco := 'CREDIT';
      v_r := public.fn_banco_proponer(v_m, '[]'::jsonb, '{}'::jsonb, v_ctx, null);
      v_res := v_res || format(' zelle=%s:%s', coalesce(v_r->'pago_qb'->>'clase', '-'),
                               case when v_r->>'texto' like 'Pago en línea de QuickBooks:%' then 't' else 'f' end);
      v_m.descripcion := 'ORIG CO NAME:INTUIT 47205311 ORIG ID:9999999999 CO ENTRY DESCR:TRAN FEE SEC:CCD TRACE#:099999990000001';
      v_m.desc_norm := public.fn_banco_norm(v_m.descripcion);
      v_m.tipo_banco := 'DEBIT';
      v_m.monto := -97.53;
      v_r := public.fn_banco_proponer(v_m, '[]'::jsonb, '{}'::jsonb, v_ctx, null);
      v_res := v_res || format(' comision=%s:%s:%s:%s', v_r->>'motivo', v_r->'pago_qb'->>'clase',
                               jsonb_array_length(coalesce(v_r->'opciones', '[]'::jsonb)),
                               v_r->'opciones'->0->'args'->'p_lineas'->0->>'cuenta');
      v_m.descripcion := 'INTUIT *QUICKBOOKS 800-446-8848 CA';
      v_m.desc_norm := public.fn_banco_norm(v_m.descripcion);
      v_r := public.fn_banco_proponer(v_m, '[]'::jsonb, '{}'::jsonb, v_ctx, null);
      v_res := v_res || format(' suscripcion=%s:%s:%s', v_r->>'motivo', coalesce(v_r->'pago_qb'->>'clase', '-'),
                               coalesce(v_r->'opciones'->0->'args'->'p_lineas'->0->>'cuenta', '-'));
      raise exception using errcode = 'MXT36';
    exception
      when sqlstate 'MXT36' then null;
      when lock_not_available then
        raise exception using errcode = 'MX000',
          message = 'El arreglo C-F36 NO se aplicó, no se tocó nada: la app estaba usando lo que hace falta para la prueba en ese '
                    'momento. Vuelve a pegarlo en un minuto.';
      when others then
        v_err := sqlstate || ': ' || left(sqlerrm, 300);
    end;
    v_esp := 'qb=deposito_sin_cobro:unica:-990361:t:t ol=QuickBooks Payments:false otro=unica:t:t zelle=-:f comision=sin_ticket:comision:1:'
             || v_fee
             || case when v_sw then ' suscripcion=sin_ticket:suscripcion:6500' else ' suscripcion=sin_ticket:-:-' end;
    if v_err is not null or v_res is distinct from v_esp then
      raise exception using errcode = 'MX000',
        message = format('El arreglo C-F36 NO se aplicó, no se tocó nada: la prueba no salió como se espera (%s; se esperaba %s). Avisa.',
                         coalesce(v_err, v_res, 'no salió nada'), v_esp);
    end if;
  end if;
  v_filas := v_filas || case when v_cta is null
    then 'ok: lo que se lee del texto del banco (el pago en línea de QuickBooks, su comisión, su suscripción; ni su préstamo ni su nómina, ni otro depósito de Intuit) está comprobado; la propuesta no se probó porque esta base no tiene ninguna cuenta de banco dada de alta'
    else format('ok: probado con movimientos de prueba que no se guardaron, en %s: el depósito de QuickBooks Payments propone primero la factura que QuickBooks marcó pagada por ese monto, y lo dice; sin preguntar quién paga ni ofrecer cuentas propias, y nunca como la otra mitad de un pase entre tus cuentas; un cobro anotado de otro monto no le quita el primer lugar. El mismo monto por Zelle, como antes. La comisión de QuickBooks, un botón a %s; la suscripción, %s. Nada se registró solo, y no quedó nada', v_cta, v_fee,
                case when v_sw then 'un botón a 6500' else 'sin botón (la cuenta 6500 no está activa)' end) end;
  -- las huellas, selladas con lo de hoy, y las protecciones del banco en verde
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from public.fn_banco_huellas() h
    full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F36 NO se aplicó, no se tocó nada: las huellas del banco no quedaron selladas (%s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c
   where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F36 NO se aplicó, no se tocó nada: las protecciones del banco no quedaron en verde. Lo que dicen: %s',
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
      message = format('El arreglo C-F36 NO se aplicó, no se tocó nada: las huellas del libro no quedaron selladas (%s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle::text into v_ok, v_det from public.fn_verificar_cadena() c where c.control = 'triggers';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F36 NO se aplicó, no se tocó nada: las protecciones del libro no quedaron en verde. Lo que dicen: %s',
                       coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  if v_ya is distinct from (not v_sello) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F36 NO se aplicó, no se tocó nada: lo que había en la base no era ni el banco de antes ni el de este '
                'arreglo, tal cual (sus huellas cambiaron de una forma que no se espera). Pega la c6-banco.sql de hoy, entera.';
  end if;
  v_filas := v_filas || format(case when v_ya then 'ok: ya tenía las huellas del banco (%s) y las del libro (%s) selladas con esto, y sus protecciones siguen en verde'
                                    else 'ok: las huellas del banco (%s) y las del libro (%s), selladas con lo de hoy, y sus protecciones en verde' end,
                               (select count(*) from public.fn_banco_huellas()), (select count(*) from public.fn_libro_huellas()));
  if current_setting('mx_cf36.foto', true) is distinct from (select md5(concat_ws('|',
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
      message = 'El arreglo C-F36 NO se aplicó, no se tocó nada: los movimientos del banco, sus cargas, los asientos, las facturas, los '
                'cobros o las conciliaciones no quedaron como estaban (¿alguien usaba la app en ese momento?). Vuelve a pegarlo en un '
                'minuto; si se repite, avisa.';
  end if;
  v_filas := v_filas || 'ok: nada de lo guardado cambió: los movimientos del banco y sus propuestas, las cargas, los asientos, las facturas, los cobros, las conciliaciones, quién paga por un cliente y las cuentas siguen como estaban'::text;
  v_filas := v_filas || case when v_ya then 'ok: listo, ya estaba todo puesto. Si no tocaste «Casar otra vez» en Contabilidad → Bandeja después de pegarlo la primera vez, tócalo una vez'
                             else 'ok: listo. En Contabilidad → Bandeja toca «Casar otra vez» una vez: los depósitos de QuickBooks que esperan se proponen con la factura que QuickBooks marcó pagada (los más nuevos primero; uno que todavía no cambió, al abrirlo)' end;
  perform set_config('mx_cf36.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_cf36.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
