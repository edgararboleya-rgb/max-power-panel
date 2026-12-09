-- =====================================================================
-- Arreglo C-F28 (9-dic-2026): EL FRENO DEL PRESTAMISTA, TAMBIÉN AL
-- REGISTRAR A MANO («Otra cosa… → Un gasto o un costo», los botones del
-- banco de la tarjeta de antes) Y EN LOS PAGOS A LA CUADRILLA. Para la base
-- de Supabase, DESPUÉS de pegar los archivos del lote de diciembre (el
-- banco de la marca 2026120301 y la Bandeja nueva de la marca 2026120501,
-- la que trae el freno del botón de la IA). Se pega ENTERO en el SQL Editor
-- y se ejecuta (Run) de una vez. Pegarlo dos veces no cambia nada: la
-- segunda vez dice «ya tenía».
--
-- POR QUÉ. Lo que el banco dice que va a un prestamista es la cuota de un
-- préstamo (o el pago de la línea de crédito): una parte baja la deuda y
-- otra son intereses. La Bandeja nueva lo sabe y frena si se contesta como
-- un gasto, como algo personal o como un pago por trabajo: solo entra así
-- si lo lees y escribes por qué. Desde el arreglo del 5-dic el botón de
-- antes de la IA también frena. Pero quedaba una puerta sin ese freno:
-- registrar el movimiento A MANO desde las tarjetas de antes («Otra cosa…
-- → Un gasto o un costo», y los botones del banco). Esas tarjetas solo
-- salen si la Bandeja nueva no carga, pero entonces, con un par de toques,
-- la cuota entraba ENTERA como un gasto: la deuda no bajaba en los libros
-- y el gasto quedaba inflado. Lo mismo un pago «a la cuadrilla» que en
-- realidad fuera de un prestamista.
--
-- QUÉ HACE: lo mismo que deja la c6-banco.sql de hoy (marca 2026120901),
-- sin volver a pegarla entera.
--   1. La puerta del banco por la que entra todo lo que se registra a mano
--      (fn_banco_clasificar) le pregunta a la Bandeja nueva antes de mirar
--      nada más. Si la Bandeja dice que ese movimiento es de un prestamista
--      y que así no entra, NO entra: contesta lo mismo que el botón de la
--      IA (que es la cuota de un préstamo, o el pago de la línea, y que se
--      contesta en su tarjeta de la Bandeja), y no se registra nada. Un
--      motivo escrito no lo levanta por ahí.
--   2. Los pagos a la cuadrilla (el «Así es», «¿de quién es este cheque?»
--      y los que entran solos de madrugada) se registran por esa misma
--      puerta: quedan con el mismo freno sin cambiar nada de ellos.
--   3. La tarjeta de la Bandeja nueva sigue funcionando igual: ahí eliges
--      qué es, lees el aviso y, si de verdad es otra cosa, escribes por
--      qué; entonces sí entra. La puerta reconoce que quien llama es la
--      Bandeja nueva por dentro de la propia base (no es algo que se pueda
--      mandar desde fuera).
--   4. La marca del banco sube a 2026120901 (fn_banco_version) y sus
--      huellas, y las del libro, se sellan otra vez (cambia la de esa
--      función; las demás quedan igual).
--   No toca ninguna tabla, vista ni permiso, ni nada de lo guardado: los
--   movimientos, los asientos y los préstamos quedan como estaban. Lo que
--   no es de un prestamista se registra igual que antes.
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera: el banco de la
-- marca 2026120301 (o ya de la 2026120901, si se pega otra vez), sus
-- huellas y las del libro como las dejó su último pegado, sus protecciones
-- en verde, y la Bandeja nueva con su freno (la del 5-dic). Si no, para con MX000, no toca
-- nada y dice qué pegar antes. AL FINAL comprueba en la base lo que arregla
-- (con un movimiento pendiente de verdad y un freno de prueba, que se
-- deshace al momento: no se registra ni queda nada) y enseña filas que
-- empiezan por «ok:»; si algo no sale como se espera, para con MX000 y no
-- queda nada hecho.
--
-- DESPUÉS: en Contabilidad → Bandeja, toca «Casar otra vez» una vez (con la
-- marca nueva lo pendiente se vuelve a proponer, como en cada pegado del
-- banco; lo que se propone no cambia).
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
  v_src text;
  v_pila text;
begin
  if to_regprocedure('public.fn_banco_version()') is null or to_regprocedure('public.fn_banco_clasificar(uuid,jsonb,text)') is null
     or to_regprocedure('public.fn_banco_huellas()') is null or to_regprocedure('public.fn_banco_huellas_calcular()') is null
     or to_regprocedure('public.fn_banco_huellas_sellar()') is null or to_regprocedure('public.fn_banco_control(text,text[])') is null
     or to_regprocedure('public.fn_banco_tomar(uuid,boolean)') is null or to_regprocedure('public.fn_puente_corte()') is null
     or to_regprocedure('public.fn_libro_huellas()') is null or to_regprocedure('public.fn_libro_huellas_calcular()') is null
     or to_regprocedure('public.fn_libro_huellas_sellar(text)') is null or to_regprocedure('public.fn_verificar_cadena()') is null then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F28 NO se aplicó, no se tocó nada: esta base no tiene el banco (c6-banco.sql) pegado.';
  end if;
  v_ver := public.fn_banco_version();
  if v_ver is distinct from 2026120301 and v_ver is distinct from 2026120901 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F28 NO se aplicó, no se tocó nada: es para el banco de la marca 2026120301 (el del lote de '
                       'diciembre), y esta base tiene el de la %s. %s', v_ver,
                       case when v_ver > 2026120901 then 'Ese banco ya trae este arreglo: no hace falta pegarlo.'
                            when v_ver = 2026112801 then 'Antes va el arreglo de la tasa, docs/conta/arreglos/2026-12-03-tasa.sql, y '
                                                         'después este (o la c6-banco.sql de hoy, entera, en vez de los dos).'
                            when v_ver = 2026111401 then 'Antes van los arreglos del saldo y de la tasa, '
                                                         'docs/conta/arreglos/2026-11-28-saldo-texto.sql y 2026-12-03-tasa.sql, en ese '
                                                         'orden, y después este (o la c6-banco.sql de hoy, entera, en vez de los tres).'
                            else 'Pega la c6-banco.sql de hoy, entera (o sus dos partes).' end
                       || case when v_ver < 2026120301 and to_regprocedure('public.fn_bandeja_freno_c8(uuid,jsonb)') is null
                               then ' Y falta también la Bandeja nueva con el freno del prestamista (la del 5-dic: c17-bandeja.sql de la '
                                    'marca 2026120501, o el arreglo docs/conta/arreglos/2026-12-05-freno-prestamista.sql). Este arreglo '
                                    'es el ÚLTIMO: va después de todos los archivos del lote de diciembre.'
                               else '' end);
  end if;
  -- (la Bandeja nueva con su freno: sin ella este candado no tendría a quién preguntar, y un «ok» sería mentira)
  if to_regprocedure('public.fn_bandeja_freno_c8(uuid,jsonb)') is null or to_regprocedure('public.fn_bandeja_hacer(uuid,text,jsonb,jsonb)') is null
     or to_regprocedure('public.fn_bandeja_puerta(uuid,text,jsonb,text)') is null then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F28 NO se aplicó, no se tocó nada: esta base todavía no tiene la Bandeja nueva con el freno del '
                'prestamista (la del 5-dic). Pega antes el archivo de la Bandeja del lote de diciembre (c17-bandeja.sql, marca '
                '2026120501) o, en su lugar, el arreglo docs/conta/arreglos/2026-12-05-freno-prestamista.sql; y después este.';
  end if;
  if exists (select 1 from pg_proc p where p.oid = to_regprocedure('public.fn_bandeja_freno_c8(uuid,jsonb)')
                and (p.prorettype <> 'text'::regtype or p.proretset)) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F28 NO se aplicó, no se tocó nada: la función de la Bandeja que contesta el freno (fn_bandeja_freno_c8) no '
                'devuelve un texto, y este arreglo cuenta con eso. Avisa.';
  end if;
  -- (el pase de la Bandeja nueva se reconoce por la pila de llamadas, que la base escribe en inglés)
  get diagnostics v_pila = pg_context;
  if v_pila !~ '^PL/pgSQL function inline_code_block line [0-9]+ at ' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F28 NO se aplicó, no se tocó nada: esta base no escribe sus mensajes internos como se espera '
                       '(«%s»), y con eso la Bandeja nueva no podría contestar lo de un prestamista. Avisa.', left(v_pila, 120));
  end if;
  -- (la función de hoy, o ya la de este arreglo: nada más encima)
  select p.prosrc into v_src from pg_proc p where p.oid = to_regprocedure('public.fn_banco_clasificar(uuid,jsonb,text)');
  if (v_ver = 2026120301) is distinct from (v_src !~ 'fn_bandeja_freno_c8') then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F28 NO se aplicó, no se tocó nada: la marca del banco es %s pero su puerta de registrar a mano %s '
                       'el freno del prestamista: no es lo que deja ninguno de sus archivos. Pega la c6-banco.sql de hoy, entera.',
                       v_ver, case when v_src ~ 'fn_bandeja_freno_c8' then 'ya trae' else 'no trae' end);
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
      message = format('El arreglo C-F28 NO se aplicó, no se tocó nada: lo del banco cambió desde su último pegado (%s). Este arreglo '
                       'vuelve a sellar sus huellas y, encima de algo cambiado, lo daría por bueno. Mira qué es (select * from '
                       'fn_banco_control(''hoy'');) y, si el cambio es bueno, pega la c6-banco.sql de hoy, entera.', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c
   where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F28 NO se aplicó, no se tocó nada: las protecciones del banco no están en verde, y eso va antes '
                       '(o pega la c6-banco.sql de hoy, entera). Lo que dicen: %s', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  -- (las huellas del libro, como las selló su último pegado: el libro vigila
  -- por su nombre esta función del banco, la que llama la app; este arreglo
  -- las vuelve a sellar, y encima de algo cambiado lo daría por bueno)
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
    full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
           on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F28 NO se aplicó, no se tocó nada: lo del libro cambió desde su último pegado (%s). Este arreglo '
                       'vuelve a sellar sus huellas y, encima de algo cambiado, lo daría por bueno. Mira qué es (select * from '
                       'fn_verificar_cadena();) y avisa antes de pegar nada.', left(v_hue, 600));
  end if;
  select c.ok, c.detalle::text into v_ok, v_det from public.fn_verificar_cadena() c where c.control = 'triggers';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F28 NO se aplicó, no se tocó nada: las protecciones del libro no están en verde (control triggers '
                       'de fn_verificar_cadena), y eso va antes. Lo que dicen: %s. Avisa antes de pegar nada.',
                       coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  -- (para decir al final si esto ya estaba puesto, y que nada de lo guardado cambió)
  perform set_config('mx_cf28.antes', v_ver::text, true);
  perform set_config('mx_cf28.foto', (select md5(concat_ws('|',
            (select count(*) || ':' || coalesce(md5(string_agg(md5(concat_ws('~', m.id, m.estado, m.asiento_id, m.casado_regla, m.estado_motivo, md5(coalesce(m.propuesta::text, '')))), '' order by m.id)), '') from public.movimientos_banco m),
            (select count(*) || ':' || coalesce(max(a.cadena_pos), 0) from public.asientos a),
            (select count(*) from public.asiento_lineas),
            (select count(*) || ':' || coalesce(md5(string_agg(md5(to_jsonb(p)::text), '' order by p.id)), '') from public.prestamos p)))), true);
end $$;

-- ---------------------------------------------------------------------
-- 2 · LA FUNCIÓN: la de la c6-banco.sql de hoy (fn_banco_clasificar, de su
--     sección 5, con su comentario, de la 13), tal cual.
-- ---------------------------------------------------------------------
-- ---------------------------------------------------------------------
-- fn_banco_clasificar(movimiento, líneas, motivo) — lo que no casó con
-- nada: Edgar dice de qué es, y se postea (camino puente, origen
-- movimientos_banco) su línea en el banco contra estas:
--   [{"cuenta": "5100", "monto": "60.00", "proyecto_id": "…", "cost_code": "08-ROUGH",
--     "co": "…", "fase": "…", "memo": "…", "tercero_tipo": "…", "tercero_id": "…"}, …]
-- «monto» es la PARTE DEL MOVIMIENTO que va a esa cuenta, en positivo (la
-- base pone el signo: un cargo va al debe, un abono al haber); una sola
-- línea sin monto lleva el movimiento entero; varias suman el movimiento al
-- centavo. Lo que NO se deja (cada uno dice su camino):
--   · lo que casa con algo que ya está en el libro (un ticket, un cobro,
--     el otro lado de una transferencia), en la ventana del cruce (la
--     fecha de la COMPRA, no la del banco: la Amex postea días después):
--     se casa, no se clasifica (entraría dos veces). Lo que PUEDE ser (un
--     cheque del mismo monto emitido hasta 60 días antes, sin su número en
--     el libro) o una cuota del préstamo ya registrada que espera su cargo:
--     solo con su motivo escrito;
--   · un depósito a ingreso (40xx) o a lo que se cobra (1110, 1120): un
--     depósito de un cliente es un cobro (fn_banco_cobrar). A otros
--     ingresos (49xx), tampoco sin su motivo escrito: los intereses del
--     banco van a 4910 cuando el banco dice que lo son (tipo INT o su
--     descriptor), y la venta de un activo (4920) va con su baja (una línea
--     a 15xx). Y si la bandeja propone un cobro o una factura que lo
--     explica, cualquier otra cuenta pide su motivo;
--   · 2010 (fn_banco_pagar_proveedor), otra cuenta propia
--     (fn_banco_transferencia) y la mano de obra (solo el journal de
--     nómina, f11);
--   · la nómina (Gusto) o un pago a un proveedor con partidas abiertas
--     contra un costo o un gasto: solo con su motivo escrito (una cuota de
--     Gusto es un gasto de software; una compra de contado sin ticket en
--     un supply, un costo), porque así es como se cuela dos veces.
-- Un cargo personal en la tarjeta de la empresa no se ignora: va a 3200
-- (f07, regla b: o a 1130 si Edgar lo devuelve).
-- (9-dic, C-F28) EL CANDADO DEL PRESTAMISTA: lo que el banco dice que es de
-- un prestamista no entra por aquí como un gasto, algo personal o un pago
-- por trabajo. Lo decide la Bandeja nueva (c17: fn_bandeja_freno_c8, por su
-- nombre y solo si está), y lo que diga se lanza como MX008, antes de mirar
-- nada más; un motivo escrito no lo levanta. No se pregunta cuando quien
-- llama es la propia Bandeja nueva (fn_bandeja_hacer, en la pila de
-- llamadas: ya lo frenó ella, con su porqué). Ver «C-F28», arriba.
-- ---------------------------------------------------------------------
create or replace function public.fn_banco_clasificar(p_movimiento uuid, p_lineas jsonb, p_motivo text default null)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  m        movimientos_banco;
  v_l      jsonb;
  v_i      int := 0;
  v_n      int;
  v_sobra  text;
  v_monto  numeric;
  v_suma   numeric := 0;
  v_lineas jsonb;
  v_c      cuentas;
  v_signo  int;
  v_res    jsonb;
  v_cand   text;
  v_motivo text := fn_banco_limpio(p_motivo);
  v_cxc    text := fn_puente_cuenta_de('cxc');
  v_ret    text := fn_puente_cuenta_de('retencion_cxc');
  v_cxp    text := fn_puente_cuenta_de('cxp');
  v_costo  boolean := false;
  v_debil  text;
  v_cuota  text;
  v_tipo   text;
  v_4920   boolean := false;
  v_baja   boolean := false;
  v_intc   text := coalesce((select d.cuenta from banco_descriptores d where d.clave = 'interes'), '4910');
  v_ap     jsonb;
  v_otro   text;
  v_otro_l jsonb;
  v_fac    facturas;
  v_fac_abierto numeric;
  v_bdj    text;
  v_ol     jsonb;
  v_personal boolean := false;
  v_acc    text;
  v_noacc  int;
  v_expl   text;
  v_contr  text;
  v_pila   text;
  v_freno  text;
begin
  perform fn_banco_exigir_dueno();
  m := fn_banco_tomar(p_movimiento);
  if jsonb_typeof(p_lineas) is distinct from 'array' or jsonb_array_length(p_lineas) = 0 then
    raise exception using errcode = '22023', message = 'Di de qué es: una lista de líneas ({"cuenta": "…", …}).';
  end if;
  -- (9-dic, C-F28) EL CANDADO DEL PRESTAMISTA, antes de mirar nada más: lo
  -- que la Bandeja nueva (c17) frena en su tarjeta, y c8 en su puerta, aquí
  -- también. c17 se pega después de esta capa: se le llama por su nombre y
  -- solo si está. El pase: quien llama es fn_bandeja_hacer, la de public (un
  -- marco suyo en la pila de llamadas, que escribe el servidor: sin esquema
  -- delante y al principio de la línea); ella ya lo frenó, con su porqué
  if to_regprocedure('public.fn_bandeja_freno_c8(uuid,jsonb)') is not null then
    get diagnostics v_pila = pg_context;
    if v_pila !~ '(^|\n)PL/pgSQL function fn_bandeja_hacer\([^)\n]*\) line [0-9]+ at ' then
      execute 'select public.fn_bandeja_freno_c8($1, $2)' into v_freno using m.id, p_lineas;
      if v_freno is not null then
        raise exception using errcode = 'MX008', message = v_freno;
      end if;
    end if;
  end if;
  -- (Ronda 4d: el cobro que la app registró con este movimiento ya lo tiene
  -- en el libro: se anula antes, o se casa con él)
  v_otro := fn_banco_cobro_reclama(m.id);
  if v_otro is not null then
    raise exception using errcode = 'MX008',
      message = format('La app registró %s con este movimiento: su asiento ya tiene este dinero, y clasificarlo lo metería dos veces. '
                       'Si no es su cobro, anúlalo antes (fn_cobro_anular, con su motivo); si lo es, cásalo con él (fn_banco_casar_con '
                       'con {"cobro": …}, con su motivo si el banco dice otra cosa).', v_otro);
  end if;
  v_tipo := fn_banco_tipo_cuenta(m.cuenta);
  -- (Ronda 4) LA PROPUESTA DE HOY: los frenos de abajo que leen la
  -- propuesta del movimiento (el cobro o la factura que explica un
  -- depósito, el pago a un proveedor con partidas, el cheque devuelto, la
  -- nómina, la cuota) son los de «sin su motivo escrito». Sin motivo, la
  -- guardada tiene que ser la de hoy: si no está (nunca pasó por «Casar», o
  -- su vuelta se cortó por tiempo) o cambió lo que mira (su firma_g: lo que
  -- se cobra y las facturas, los proveedores y lo que se les debe, los
  -- préstamos, los descriptores; la factura o el proveedor que llegó
  -- después), se rehace aquí, como «Casar» este movimiento
  -- (fn_banco_casar). Antes se confiaba en la guardada, y sin ella el
  -- depósito de una factura abierta entraba al costo de la obra, el pago a
  -- CED otra vez al costo, el cheque devuelto a 6130 y la nómina a 6500, sin
  -- motivo y en verde. Si al mirarlo casa solo, no se clasifica: entraría
  -- dos veces. (Al día no se rehace: rehacerla mira todo lo pendiente de su
  -- cuenta, y con la bandeja de un año eran 0,2 s más en cada clic. Lo que
  -- casaría con él, su ticket de otro total, la cuota y la apertura se
  -- miran abajo de todos modos, en el momento.)
  if v_motivo is null
     and (m.propuesta is null or not (m.propuesta ? 'motivo')
          or (m.propuesta->>'firma_g') is distinct from
             fn_banco_firma_mov(fn_banco_firma(), v_tipo, m.monto,
                                coalesce(m.desc_norm ~* (select d.patron from banco_descriptores d where d.clave = 'cheque_devuelto'),
                                         false),
                                null, null, null, null, null, m.propuesta->'mira', null)) then
    perform fn_banco_casar_interno(null, null, m.id, true);
    select * into m from movimientos_banco where id = m.id;
    if m.estado <> 'pendiente' then
      raise exception using errcode = 'MX008',
        message = format('Este movimiento casa solo (%s): no se clasifica, entraría dos veces. Corre «Casar» (fn_banco_casar_todo) y '
                         'míralo en la bandeja.', coalesce(m.casado_regla, m.estado));
    end if;
    if m.propuesta is null or not (m.propuesta ? 'motivo') then
      raise exception using errcode = 'MX008',
        message = 'Este movimiento todavía no tiene su propuesta (se acabó el tiempo de mirarlo): corre «Casar» (fn_banco_casar_todo) '
                  'y vuelve a clasificarlo.';
    end if;
  end if;
  -- Primero casar: lo que ya está en el libro no se clasifica otra vez (en
  -- la ventana del cruce, fn_banco_ventana: la fecha de la compra, un
  -- cheque que tarda, el otro lado de una transferencia).
  select string_agg(x.que, ', ') filter (where x.v = 'fuerte'), string_agg(x.que, ', ') filter (where x.v = 'debil'),
         string_agg(x.c, '; ') filter (where x.v = 'fuerte')
    into v_cand, v_debil, v_contr
    from (select format('%s (%s, del %s)', coalesce(case when l.tr then 'la transferencia ' || l.numero end,
                                                    case when l.origen_tabla = 'recibos' then 'el recibo ' || l.origen_id end,
                                                    case when l.origen_tabla = 'cobros' then 'un cobro' end, 'el asiento ' || l.numero),
                        l.numero, l.fdoc) as que,
                 -- (ronda 4d: el número del cheque como lo lee el motor —el de
                 -- CHECKNUM o el de su descripción—: un cheque nunca es el otro
                 -- lado de una transferencia, fn_banco_ventana)
                 fn_banco_ventana(m.fecha, m.fecha_transaccion, fn_banco_cheque_num(m.cheque, m.descripcion), l.fdoc, l.monto, l.tr,
                                  v_tipo, fn_banco_tipo_cuenta(l.tr_otra), l.texto) as v,
                 -- (ronda 4c: si es la línea de una transferencia, ¿se contradicen
                 -- este y el que la puso? EL CRITERIO)
                 case when l.tr then fn_banco_lados_linea(m, l.asiento_id)->>'contradice' end as c
            from fn_banco_lineas_libres(array[m.cuenta], least(m.fecha, coalesce(m.fecha_transaccion, m.fecha)) - 60) l
           where l.monto = m.monto) x
   where x.v is not null;
  if v_cand is not null then
    raise exception using errcode = 'MX008',
      message = format('Esto ya está en el libro: casa con %s. Cásalo (fn_banco_casar_con): clasificarlo lo metería dos veces.%s',
                       v_cand,
                       -- (ronda 4c: y si la transferencia que lo espera dice otra cosa;
                       -- ronda 4d: solo entonces —format con un argumento nulo da '' y
                       -- no nulo, y el «Ojo: .» salía siempre—)
                       case when v_contr is not null
                            then format(' Ojo: %s. Si no es este dinero, des-casa el movimiento que puso esa transferencia '
                                        '(fn_banco_descasar, con su motivo: su asiento se reversa) y clasifica cada uno por lo que '
                                        'es; si sí lo es, cásalo con su motivo.', v_contr)
                            else '' end);
  end if;
  if v_debil is not null and v_motivo is null then
    raise exception using errcode = 'MX008',
      message = format('Puede ser esto del libro: %s (el mismo monto; un cheque tarda en cobrarse). Si lo es, cásalo '
                       '(fn_banco_casar_con): clasificarlo lo metería dos veces. Si de verdad es otra cosa, dilo en el motivo.',
                       v_debil);
  end if;
  -- Su TICKET CON OTRO TOTAL (la propuesta «otro_total»: la línea libre de un
  -- recibo en su cuenta, en la ventana de la compra, que se le parece; y
  -- que no casa con otro movimiento pendiente). Clasificarlo metería el
  -- gasto dos veces (el cargo de 107.00 y el ticket leído sin el tax, de
  -- 100.00): se corrige el total del recibo y casa solo. Solo con su motivo
  -- escrito; y entonces ese ticket ya no se le propone (descartados).
  if m.monto < 0 then
    select string_agg(format('el recibo %s del %s por %s', l.origen_id, l.fdoc, -l.monto), ', ' order by l.fdoc, l.numero),
           jsonb_agg(l.asiento_id::text || ':' || l.orden)
      into v_otro, v_otro_l
      from fn_banco_lineas_libres(array[m.cuenta], least(m.fecha, coalesce(m.fecha_transaccion, m.fecha)) - 10) l
      left join recibos r on r.id = (case when l.origen_id ~ '^-?[0-9]{1,18}$' then l.origen_id::bigint end)
     where l.origen_tabla = 'recibos'
       and l.fdoc between (case when m.fecha_transaccion is not null then least(m.fecha_transaccion, m.fecha) - 3 else m.fecha - 7 end)
                      and m.fecha + 3
       and fn_banco_otro_total(m.monto, m.desc_norm, l.monto, r.proveedor)
       and not (coalesce(m.propuesta->'descartados', '[]'::jsonb) ? (l.asiento_id::text || ':' || l.orden))
       and not exists (select 1 from movimientos_banco o
                        where o.cuenta = m.cuenta and o.monto = l.monto and o.estado = 'pendiente' and o.id <> m.id
                          and o.fecha between l.fdoc - 10 and l.fdoc + 70
                          and fn_banco_ventana(o.fecha, o.fecha_transaccion, o.cheque, l.fdoc, l.monto, false, v_tipo, null, l.texto)
                              is not null);
    if v_otro is not null and v_motivo is null then
      raise exception using errcode = 'MX008',
        message = format('Puede ser su ticket con OTRO total: %s (el banco dice %s). ¿Se leyó sin el tax, o mal? Corrige su total '
                         'en la app (✎) y este cargo casa solo con él: clasificarlo metería el gasto dos veces. Si de verdad es '
                         'otra compra, dilo en el motivo.', v_otro, -m.monto);
    end if;
  end if;
  -- (Ronda 4) SU TICKET YA SUBIDO, que espera en la BANDEJA DE LOS PUENTES
  -- (c3: sin obra, su regla en borrador, sin los 4 últimos…): el de su monto,
  -- o uno del mismo comercio que se le parece (a 12 % o menos), en la
  -- ventana de la compra, de su tarjeta (o sin los 4 últimos de una tarjeta
  -- de otra cuenta), sin asiento todavía. (Solo el monto parecido, o solo el
  -- comercio, no: la bandeja de c3 es de TODAS las cuentas, y un ticket de
  -- 60.00 de Shell no es el cargo de 64.20 de la ferretería.)
  -- Se resuelve allí y el cargo casa solo; clasificarlo metería el gasto dos
  -- veces en cuanto el ticket entre. Solo con su motivo escrito (y si
  -- después entra, «llegó su ticket» lo vuelve a preguntar). Mirado en el
  -- momento, como el de otro total: la propuesta guardada puede ser de
  -- antes de subirlo. Antes se clasificaba sin motivo, con la bandeja
  -- diciendo «súbela».
  if m.monto < 0 and v_motivo is null then
    select string_agg(format('el recibo %s del %s por %s (%s)', r.id, coalesce(r.fecha, fn_fecha_miami(r.creado)), round(r.total, 2),
                             coalesce(d.codigo, d.estado)), '; ' order by coalesce(r.fecha, fn_fecha_miami(r.creado)), r.id)
      into v_bdj
      from puente_documentos d
      join recibos r on r.id = (case when d.documento_id ~ '^-?[0-9]{1,18}$' then d.documento_id::bigint end)
     where d.tabla = 'recibos' and d.estado in ('pendiente', 'espera', 'error')
       and r.contabilizado_en is null and r.estado is distinct from 'anulado'
       and r.total is not null and round(r.total, 2) > 0
       and coalesce(r.metodo_pago, '') not in ('efectivo', 'cuenta_proveedor')
       and coalesce(r.fecha, fn_fecha_miami(r.creado))
           between (case when m.fecha_transaccion is not null then least(m.fecha_transaccion, m.fecha) - 3 else m.fecha - 7 end)
               and m.fecha + 3
       and (-round(r.total, 2) = m.monto
            or (abs(-round(r.total, 2) - m.monto) <= 0.12 * greatest(round(r.total, 2), abs(m.monto))
                and fn_banco_comercio(r.proveedor, m.desc_norm)))
       and not (nullif(btrim(r.ultimos4), '') is not null
                and exists (select 1 from tarjetas t where t.ultimos4 = btrim(r.ultimos4) and t.cuenta <> m.cuenta)
                and not exists (select 1 from tarjetas t where t.ultimos4 = btrim(r.ultimos4) and t.cuenta = m.cuenta));
    if v_bdj is not null then
      raise exception using errcode = 'MX008',
        message = format('Su ticket ya está subido y espera en la bandeja de los puentes: %s. Resuélvelo allí (lo que dice su motivo: '
                         'select * from puentes_bandeja;) y este cargo casa solo con él: clasificarlo metería el gasto dos '
                         'veces en cuanto el ticket entre. Si de verdad es otra compra, dilo en el motivo.', v_bdj);
    end if;
  end if;
  -- Una cuota del préstamo ya registrada (con el statement del prestamista)
  -- que espera este cargo: se casa con ella.
  select string_agg(format('la cuota de %s del %s (%s)', p.prestamista, q.fecha, a.numero), ', ' order by q.fecha)
    into v_cuota
    from prestamo_cuotas q
    join prestamos p on p.id = q.prestamo_id
    join asientos a on a.id = q.asiento_id
   where m.monto < 0 and q.anulada_el is null and q.movimiento_id is null and p.cuenta_banco = m.cuenta
     and ((q.monto = -m.monto and q.fecha between m.fecha - 60 and m.fecha + 3)
          -- (ronda 4: o por otro monto a 10 días o menos: la cuota redondeada)
          or (q.monto <> -m.monto and q.fecha between m.fecha - 10 and m.fecha + 10
              and m.estado_motivo = 'cuota_prestamo'))
     and exists (select 1 from asiento_lineas l
                  where l.asiento_id = q.asiento_id and l.cuenta = m.cuenta
                    and not exists (select 1 from banco_casado_lineas cl
                                     where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente));
  if v_cuota is not null and v_motivo is null then
    raise exception using errcode = 'MX008',
      message = format('Ya está registrada %s, que espera su cargo del banco: cásalo con ella (fn_banco_casar_con con su asiento). '
                       'Clasificarlo pondría la cuota dos veces. Si de verdad es otra cosa, dilo en el motivo.', v_cuota);
  end if;
  -- (un depósito cuya propuesta es su COBRO: un cobro registrado, varios que
  -- suman, o una factura que lo explica, entera o una PARTE —el pago parcial
  -- de un cliente—. Antes el parcial se dejaba clasificar sin motivo contra
  -- el costo de la obra: la factura seguía entera por cobrar y el dinero
  -- del cliente entraba dos veces en la utilidad; los intereses que el
  -- banco dice que lo son, no)
  if m.monto > 0 and v_motivo is null
     and not (m.tipo_banco = 'INT' or fn_banco_dice('interes', m.desc_norm))
     and (m.estado_motivo in ('deposito_cobro', 'deposito_cobros', 'deposito_otro_cobro', 'deposito_sin_cobro', 'deposito_parcial')
          or exists (select 1 from jsonb_array_elements(case when jsonb_typeof(m.propuesta->'opciones') = 'array'
                                                             then m.propuesta->'opciones' else '[]'::jsonb end) o
                      -- (ronda 4c: la que la bandeja propone sin motivo; la que
                      -- lo pide —el cobro de un depósito que nombra una cuenta
                      -- propia— no lo explica)
                      where not coalesce((o->>'pide_motivo')::boolean, false)
                        and (o->>'llamar' = 'fn_banco_cobrar'
                             or (o->>'llamar' = 'fn_banco_casar_con' and coalesce(o->'args'->'p_con' ? 'cobro', false)))))
     -- (ronda 4: salvo la línea que la propia bandeja propone —la devolución
     -- de una compra con la débito, contra la cuenta y la obra de su ticket—)
     and not exists (select 1 from jsonb_array_elements(case when jsonb_typeof(m.propuesta->'opciones') = 'array'
                                                             then m.propuesta->'opciones' else '[]'::jsonb end) o
                      where o->>'llamar' = 'fn_banco_clasificar' and jsonb_array_length(p_lineas) = 1
                        and o->'args'->'p_lineas'->0->>'cuenta' = p_lineas->0->>'cuenta'
                        and (o->'args'->'p_lineas'->0->>'proyecto_id') is not distinct from (p_lineas->0->>'proyecto_id')) then
    raise exception using errcode = 'MX008',
      message = 'La bandeja propone un cobro o una factura que explica este depósito (entera o una parte: un pago parcial): '
                'regístralo por ahí (fn_banco_casar_con o fn_banco_cobrar). Si de verdad es otra cosa, dilo en el motivo.';
  end if;
  -- (un depósito DEVUELTO —un cheque que rebotó— no es un gasto: se
  -- devuelve su cobro y la factura vuelve a quedar por cobrar. Antes entraba
  -- sin motivo a 6130, o contra el ingreso, con la factura cobrada)
  if m.estado_motivo = 'devolucion' and v_motivo is null then
    raise exception using errcode = 'MX008',
      message = 'Es un depósito devuelto (un cheque que rebotó): se devuelve su cobro (fn_banco_devolver; si el depósito era de '
                'varios cheques, con la aplicación del que rebotó) y la factura vuelve a quedar por cobrar. No es un gasto. Si de '
                'verdad es otra cosa, dilo en el motivo.';
  end if;
  -- (13-nov-2026, Fase 11b: decía «espera su journal (f11) y casa solo». El
  -- cargo de Gusto —y su cuota— se casan desde la página de la nómina, c15,
  -- que llama aquí CON su motivo. El mensaje del débito sigue empezando «Es
  -- un débito de nómina» y terminando «dilo en el motivo»: c10 lo reconoce
  -- así. La devolución de Gusto —un depósito— dice lo suyo.)
  if m.estado_motivo = 'nomina' and v_motivo is null then
    raise exception using errcode = 'MX008',
      message = case when m.monto > 0
                     then 'Es un depósito de nómina (una devolución de Gusto): se casa desde Contabilidad → Nómina → Cargos de '
                          'Gusto, contra lo que su nómina dejó a favor. Si de verdad es otra cosa, dilo en el motivo.'
                     else 'Es un débito de nómina (Gusto): se casa desde Contabilidad → Nómina → Cargos de Gusto, con lo que su '
                          'nómina dejó por pagar (la cuota mensual de Gusto también se resuelve ahí). Si de verdad es otra cosa, '
                          'dilo en el motivo.' end;
  end if;
  -- Una partida en tránsito de la conciliación de APERTURA que este
  -- movimiento puede ser (fn_banco_apertura_opciones: lo que falta de ella
  -- por el mismo monto, su cheque, o la suma con otros pendientes): ya está
  -- en el saldo de la apertura, y clasificarlo lo mete dos veces (el cheque
  -- 1043 otra vez al costo, que QuickBooks ya gastó en septiembre; el
  -- depósito del 30 otra vez a 1010, como un aporte). Solo con su motivo
  -- escrito. Antes entraba sin decir nada, y la conciliación de octubre se
  -- confirmaba con la partida «en tránsito» y los libros por encima del
  -- banco.
  v_ap := fn_banco_apertura_opciones(m);
  if coalesce((v_ap->>'fuertes')::int, 0) > 0 and v_motivo is null then
    raise exception using errcode = 'MX008',
      message = format('Puede ser una partida en tránsito de la conciliación de apertura (%s): ya está en el saldo de la apertura y '
                       'clasificarlo la metería dos veces. Cásalo con ella (fn_banco_casar_con con {"partida_apertura": …}, lo '
                       'que propone la bandeja). Si de verdad es otra cosa, dilo en el motivo.', v_ap->'opciones'->0->>'texto');
  end if;
  -- (Ronda 4: con la apertura posteada y su conciliación sin confirmar, un
  -- cheque o un depósito de los primeros 30 días puede ser una de sus
  -- partidas: solo con su motivo. Sin la apertura posteada todavía, la
  -- propuesta lo avisa, y si entró dos veces, la conciliación de apertura
  -- lo nombra y frena: fn_banco_apertura_casadas.)
  if v_motivo is null and fn_banco_apertura_estado(m.cuenta) = 'sin_conciliar' and fn_banco_apertura_aviso(m) is not null then
    raise exception using errcode = 'MX008', message = fn_banco_apertura_aviso(m);
  end if;
  v_signo := case when m.monto < 0 then 1 else -1 end;
  v_n := jsonb_array_length(p_lineas);
  v_lineas := jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('cuenta', m.cuenta, 'monto', m.monto::text,
                                                                     'memo', left(m.descripcion, 200))));
  for v_l in select value from jsonb_array_elements(p_lineas) loop
    v_i := v_i + 1;
    if jsonb_typeof(v_l) <> 'object' then
      raise exception using errcode = '22023', message = format('Línea %s: va como objeto JSON.', v_i);
    end if;
    select string_agg(k, ', ' order by k) into v_sobra from jsonb_object_keys(v_l) k
     where k not in ('cuenta', 'monto', 'proyecto_id', 'cost_code', 'co', 'fase', 'memo', 'tercero_tipo', 'tercero_id', 'factura_id');
    if v_sobra is not null then
      raise exception using errcode = '22023', message = format('Línea %s: clave desconocida: %s.', v_i, v_sobra);
    end if;
    select * into v_c from cuentas where codigo = v_l->>'cuenta';
    if not found or fn_puente_cuenta_mal(v_c.codigo) is not null then
      raise exception using errcode = 'MX004', message = format('Línea %s: %s.', v_i, coalesce(fn_puente_cuenta_mal(v_l->>'cuenta'),
                                                                                         'falta la cuenta'));
    end if;
    if v_c.codigo = m.cuenta or fn_banco_es_propia(v_c.codigo) then
      raise exception using errcode = 'MX008',
        message = format('Línea %s: %s es una cuenta propia con estado de cuenta: el dinero entre cuentas propias es una '
                         'transferencia (fn_banco_transferencia), y su otro lado casa solo.', v_i, v_c.codigo);
    end if;
    if v_c.codigo = v_cxp then
      raise exception using errcode = 'MX008',
        message = format('Línea %s: un pago a %s se aplica a las partidas del proveedor (fn_banco_pagar_proveedor).', v_i, v_cxp);
    end if;
    if m.monto > 0 and v_c.tipo = 'ingreso' then
      raise exception using errcode = 'MX008',
        message = format('Línea %s: un depósito NUNCA va a ingreso (%s). Si es de un cliente, es un cobro de su factura o un '
                         'anticipo de su obra (fn_banco_cobrar); el ingreso lo pone la factura.', v_i, v_c.codigo);
    end if;
    -- (ni un RETIRO contra un ingreso, sin su motivo: lo que baja el ingreso
    -- es una nota de crédito, o la devolución de un cobro)
    if m.monto < 0 and v_c.tipo in ('ingreso', 'otro_ingreso') and v_motivo is null then
      raise exception using errcode = 'MX008',
        message = format('Línea %s: un retiro no va contra un ingreso (%s, %s) sin su motivo escrito. Si es un cheque de un '
                         'cliente que rebotó, se devuelve su cobro (fn_banco_devolver); si le devolviste dinero, es una nota de '
                         'crédito o la devolución de su cobro. Si de verdad es otra cosa, dilo en el motivo.', v_i, v_c.codigo,
                         v_c.nombre);
    end if;
    -- (Ronda 4: «el banco dice que son intereses» con lo mismo que mira la
    -- propuesta —NAME y MEMO—: los de la reserva llegan con NAME «CREDIT» y
    -- MEMO «INTEREST EARNED», la bandeja proponía «Intereses · 4910» y su
    -- botón, pulsado tal cual, se rechazaba)
    if m.monto > 0 and v_c.tipo = 'otro_ingreso'
       and not (v_c.codigo = v_intc
                and (m.tipo_banco = 'INT'
                     or fn_banco_dice('interes', case when m.memo is null then m.desc_norm
                                                      else btrim(m.desc_norm || ' ' || fn_banco_norm(m.memo)) end)))
       and v_motivo is null then
      raise exception using errcode = 'MX008',
        message = format('Línea %s: un depósito no va a %s (%s) sin su motivo escrito. Si es de un cliente, es un cobro de su '
                         'factura o un anticipo de su obra (fn_banco_cobrar): el ingreso lo pone la factura. Los intereses del '
                         'banco van a %s cuando el banco dice que lo son; la venta de un activo, con su baja. Si de verdad es '
                         'otro ingreso, dilo en el motivo.', v_i, v_c.codigo, v_c.nombre, v_intc);
    end if;
    v_4920 := v_4920 or (m.monto > 0 and v_c.codigo = '4920');
    v_baja := v_baja or (v_c.codigo like '15%' and v_c.tipo = 'activo');
    -- (Ronda 4) EL CHEQUE DEVUELTO DE UNA FACTURA DE QUICKBOOKS (de antes
    -- del corte: cobrada allí, sin cobro en la app; el depósito del 30-sep
    -- en tránsito que rebota en octubre): vuelve a quedar por cobrar, contra
    -- SU partida (Dr 1110 de esa factura, de su obra / Cr el banco), con su
    -- motivo. Antes 1110 estaba prohibido sin excepción y lo único que
    -- entraba era contra el ingreso: la factura seguía cobrada y el cliente
    -- debía lo que nadie le iba a cobrar.
    if v_c.codigo = v_cxc and v_l ? 'factura_id' then
      select f.* into v_fac from facturas f
       where f.id = (case when v_l->>'factura_id' ~ '^-?[0-9]{1,18}$' then (v_l->>'factura_id')::bigint end);
      if not found or m.monto >= 0 or v_motivo is null
         or not (m.estado_motivo = 'devolucion' or fn_banco_dice('cheque_devuelto', m.desc_norm))
         or v_fac.fecha >= fn_puente_corte() or v_fac.estado = 'anulada' then
        raise exception using errcode = 'MX008',
          message = format('Línea %s: una factura vuelve a quedar por cobrar desde el banco solo por un cheque DEVUELTO (un retiro que '
                           'el banco da por devuelto), de una factura de antes del corte (cobrada en QuickBooks, sin cobro en la '
                           'app), y con su motivo. Las de la app se devuelven con su cobro (fn_banco_devolver).', v_i);
      end if;
      v_fac_abierto := coalesce((select sum(l.monto) from asiento_lineas l
                                  where l.partida_tabla = 'facturas' and l.partida_id = v_fac.id::text
                                    and l.cuenta in (v_cxc, v_ret)), 0);
      v_monto := case when v_n = 1 and coalesce(fn_banco_limpio(v_l->>'monto'), '') = '' then abs(m.monto)
                      else fn_puente_monto(v_l->>'monto', format('Línea %s: el monto', v_i)) end;
      if v_fac_abierto + v_monto > round(v_fac.monto, 2) then
        raise exception using errcode = 'MX008',
          message = format('Línea %s: la factura #%s es de %s y ya tiene %s por cobrar: no vuelve a quedar por cobrar por %s más.',
                           v_i, v_fac.num, v_fac.monto, v_fac_abierto, v_monto);
      end if;
      v_suma := v_suma + v_monto;
      v_lineas := v_lineas || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
                    'cuenta', v_c.codigo, 'monto', (v_signo * v_monto)::text, 'proyecto_id', v_fac.proyecto_id,
                    'partida_tabla', 'facturas', 'partida_id', v_fac.id::text,
                    'memo', coalesce(fn_banco_limpio(v_l->>'memo'),
                                     left(format('Cheque devuelto de la factura #%s (era QuickBooks): %s', v_fac.num,
                                                 coalesce(m.descripcion, '')), 200)))));
      continue;
    end if;
    if v_c.codigo in (v_cxc, v_ret) then
      raise exception using errcode = 'MX008',
        message = case when m.monto < 0
                       then format('Línea %s: lo que se cobra (%s) entra por su cobro, no a mano. Un cheque devuelto de una factura '
                                   'de la app se devuelve con su cobro (fn_banco_devolver); el de una factura de antes del corte '
                                   '(cobrada en QuickBooks), con {"cuenta": "%s", "factura_id": …} y su motivo.', v_i, v_c.codigo,
                                   v_cxc)
                       else format('Línea %s: lo que se cobra (%s) entra por su cobro (fn_banco_cobrar), no a mano.', v_i,
                                   v_c.codigo) end;
    end if;
    if fn_puente_es_mano_de_obra(v_c.codigo) then
      raise exception using errcode = 'MX008',
        message = format('Línea %s: %s es mano de obra, y entra solo por el journal de nómina (f11).', v_i, v_c.codigo);
    end if;
    -- (El sueldo de oficina y el de Edgar como oficial, 6000 y 6005, son
    -- sueldo: solo por su journal, con sus retenciones. Clasificado desde el
    -- banco entraba el neto: la compensación de oficiales (1125-E) corta
    -- en lo retenido y 2220 sin la retención que hay que depositar.)
    if v_c.codigo in ('6000', '6005') then
      raise exception using errcode = 'MX008',
        message = format('Línea %s: %s (%s) es sueldo: entra solo por el journal de su nómina, con sus retenciones (el de Gusto, '
                         'f11; antes de f11, el del proveedor anterior con fn_banco_nomina, desde el SQL Editor).', v_i, v_c.codigo,
                         v_c.nombre);
    end if;
    v_costo := v_costo or v_c.tipo in ('costo', 'gasto', 'otro_gasto');
    if v_n = 1 and coalesce(fn_banco_limpio(v_l->>'monto'), '') = '' then
      v_monto := abs(m.monto);
    else
      v_monto := fn_puente_monto(v_l->>'monto', format('Línea %s: el monto', v_i));
    end if;
    v_suma := v_suma + v_monto;
    v_lineas := v_lineas || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
                  'cuenta', v_c.codigo, 'monto', (v_signo * v_monto)::text,
                  'proyecto_id', fn_banco_limpio(v_l->>'proyecto_id'), 'cost_code', fn_banco_limpio(v_l->>'cost_code'),
                  'co', fn_banco_limpio(v_l->>'co'), 'fase', fn_banco_limpio(v_l->>'fase'),
                  'memo', coalesce(fn_banco_limpio(v_l->>'memo'), left(m.descripcion, 200)),
                  'tercero_tipo', fn_banco_limpio(v_l->>'tercero_tipo'), 'tercero_id', fn_banco_limpio(v_l->>'tercero_id'))));
  end loop;
  if v_suma <> abs(m.monto) then
    raise exception using errcode = 'MX001',
      message = format('Las líneas suman %s y el movimiento es de %s: tienen que sumar lo mismo, al centavo.', v_suma, abs(m.monto));
  end if;
  -- (Ronda 4c) EL CRITERIO. Si el banco nombra una cuenta de la empresa por
  -- su número (fn_banco_otro_lado), esto es dinero entre cuentas propias:
  -- con una cuenta que trae estado de cuenta (la de Chase, la reserva, una
  -- tarjeta) es una transferencia —se casa con su otro lado o se confirma
  -- con fn_banco_transferencia— y clasificarlo pide su motivo; con una deuda
  -- dada de alta por su número (la línea de crédito, un préstamo) va a su
  -- cuenta, y lo que no vaya a ella ni a un gasto (sus intereses, un
  -- cargo), también con su motivo. Antes el pase a la reserva por su número
  -- se clasificaba a un gasto sin decir nada, y la reserva lo traía después
  -- sin su otro lado.
  v_ol := fn_banco_otro_lado(m);
  if v_motivo is null and v_ol->>'clase' = 'propia' then
    if v_ol->>'tipo' = 'deuda' then
      -- (Ronda 4d: sus intereses o un cargo, a su gasto, solo en lo que se le
      -- PAGA —un retiro—; lo que llega de ella —un depósito— es su
      -- desembolso, entero a su cuenta. Antes el desembolso de la línea de
      -- crédito se clasificaba a un gasto sin motivo: la deuda no subía y el
      -- gasto sí, L12.)
      if exists (select 1 from jsonb_array_elements(p_lineas) x join cuentas c on c.codigo = x->>'cuenta'
                  where c.codigo <> v_ol->>'cuenta' and (m.monto > 0 or c.tipo not in ('gasto', 'otro_gasto'))) then
        raise exception using errcode = 'MX008',
          message = case when m.monto > 0
                         then format('El banco dice que este dinero viene de ····%s, %s (%s): una deuda de la empresa, dada de alta '
                                     'por su número. Es su desembolso: va entero a %s. Si de verdad es otra cosa, dilo en el motivo.',
                                     v_ol->>'ultimos4', v_ol->>'cuenta',
                                     coalesce((select c.nombre from cuentas c where c.codigo = v_ol->>'cuenta'), 'sin nombre'),
                                     v_ol->>'cuenta')
                         else format('El banco dice que el otro lado es ····%s, %s (%s): una deuda de la empresa, dada de alta por su '
                                     'número. Va a %s (y sus intereses o un cargo, a su gasto). Si de verdad es otra cosa, dilo en el '
                                     'motivo.', v_ol->>'ultimos4', v_ol->>'cuenta',
                                     coalesce((select c.nombre from cuentas c where c.codigo = v_ol->>'cuenta'), 'sin nombre'),
                                     v_ol->>'cuenta') end;
      end if;
    else
      raise exception using errcode = 'MX008',
        message = format('El banco dice que el otro lado es tu cuenta %s (····%s): es dinero entre cuentas propias, una transferencia. '
                         'Cásalo con su otro lado (fn_banco_casar_con) o confírmalo (fn_banco_transferencia): clasificarlo lo dejaría '
                         'como otra cosa, y a %s con un movimiento sin su otro lado. Si de verdad es otra cosa, dilo en el motivo.',
                         v_ol->>'cuenta', v_ol->>'ultimos4', v_ol->>'cuenta');
    end if;
  end if;
  -- (Ronda 4b) EL PRINCIPIO. El dinero del banco que va al PATRIMONIO DEL
  -- ACCIONISTA (1130, 2900, 3000, 3100, 3200, 3900: fn_banco_es_accionista)
  -- va con su motivo escrito, salvo que el banco nombre una cuenta personal
  -- de Edgar dada de alta a propósito (fn_banco_cuenta_personal, o su
  -- tarjeta personal en 2900): en una S-corp cuenta para su base y sus
  -- distribuciones. Un número que no se conoce no es personal por defecto.
  -- Y un depósito que HOY explica un cobro anotado o una factura abierta
  -- por ese monto (la regla del cuadre 52: fn_banco_deposito_explicado) no
  -- se clasifica sin su motivo, salvo que vaya entero al patrimonio desde
  -- esa cuenta personal dada de alta. Antes el botón de la propia bandeja
  -- («De Edgar…: préstamo del accionista · 2900») pasaba sin motivo y el
  -- control salía en rojo; y con el número de la reserva recién abierta,
  -- «distribución · 3200» entraba en verde.
  select string_agg(format('%s (%s)', c.codigo, c.nombre), ', ' order by x.n) filter (where fn_banco_es_accionista(c.codigo)),
         count(*) filter (where not fn_banco_es_accionista(c.codigo))
    into v_acc, v_noacc
    from jsonb_array_elements(p_lineas) with ordinality as x(l, n)
    join cuentas c on c.codigo = x.l->>'cuenta';
  v_personal := coalesce(v_ol->>'clase' = 'personal', false);
  if v_motivo is null and m.monto > 0 and not (v_personal and v_acc is not null and v_noacc = 0) then
    v_expl := fn_banco_deposito_explicado(m);
  end if;
  if v_motivo is null and v_acc is not null and not v_personal then
    raise exception using errcode = 'MX008',
      message = format('%s es del patrimonio del accionista (lo que Edgar pone en la empresa o saca de ella: su préstamo, su '
                       'aportación, su distribución; un cargo personal en la tarjeta de la empresa): desde el banco va solo con su '
                       'motivo escrito, o sin él cuando el banco nombra una cuenta personal tuya dada de alta. %s%sDilo en el '
                       'motivo.', v_acc,
                       case when v_ol->>'clase' = 'desconocida'
                            then format('El banco dice que el otro lado es la cuenta ····%s, que no conozco: si es de la empresa (la '
                                        'reserva recién abierta, una tarjeta nueva, la línea de crédito…), da de alta su número (su '
                                        'estado de cuenta, o un lote vacío con "confirmo_cuenta": true) y es una transferencia '
                                        '(fn_banco_transferencia); si es tu cuenta personal, dala de alta desde el SQL Editor (select '
                                        'fn_banco_cuenta_personal(''%s'', ''el nombre de la cuenta'');) y entra sin motivo. ',
                                        v_ol->>'ultimos4', v_ol->>'ultimos4')
                            else '' end,
                       case when v_expl is not null
                            then format('Además, este depósito lo explica %s: si es su cobro, regístralo con él (fn_banco_casar_con o '
                                        'fn_banco_cobrar). ', v_expl)
                            else '' end);
  end if;
  if v_expl is not null then
    raise exception using errcode = 'MX008',
      message = format('Este depósito lo explica %s: clasificarlo sin motivo metería el dinero del cliente dos veces (el control lo '
                       'pondría en rojo, cuadre 52). Regístralo con su cobro (fn_banco_casar_con con {"cobro": …}, o fn_banco_cobrar '
                       'con su factura). Si de verdad es otra cosa, dilo en el motivo.', v_expl);
  end if;
  if v_4920 and not v_baja then
    raise exception using errcode = 'MX008',
      message = '4920 (la ganancia o pérdida en la venta de un activo) va junto con su baja: una línea a la cuenta del activo (15xx) '
                'o a su depreciación (1590), con el precio contra su valor en libros (f08).';
  end if;
  if m.estado_motivo = 'pago_proveedor' and v_costo and v_motivo is null then
    raise exception using errcode = 'MX008',
      message = 'Parece un pago a un proveedor con partidas abiertas: su gasto ya entró con sus tickets, y a un costo o un gasto '
                'entraría dos veces. Aplícalo a sus partidas (fn_banco_pagar_proveedor); si de verdad es otra compra, dilo en el '
                'motivo.';
  end if;
  if m.estado_motivo = 'reembolso_proveedor' and v_costo and v_motivo is null then
    raise exception using errcode = 'MX008',
      message = 'Parece el reembolso de un proveedor que tenía algo a tu favor (una devolución a su cuenta, un pago de más): va '
                'contra ese saldo (fn_banco_pagar_proveedor con este depósito), y al costo lo bajaría dos veces. Si de verdad es '
                'la devolución de una compra que no está en su cuenta, dilo en el motivo.';
  end if;
  v_res := fn_banco_asiento_edgar('movimientos_banco', m.id::text, m.fecha,
             coalesce(v_motivo, 'Clasificado por Edgar') || ': ' || coalesce(m.descripcion, m.memo, ''), v_lineas,
             fn_banco_proc(m, 'fn_banco_clasificar', coalesce(m.propuesta->>'regla', 'R10') || ' clasificado por Edgar')
             || jsonb_strip_nulls(jsonb_build_object('motivo_edgar', v_motivo, 'propuesta', m.propuesta->>'motivo',
                                                     -- (ronda 4b: la cuenta personal de Edgar dada de alta que
                                                     -- nombra el banco: el cuadre 52 la conoce)
                                                     'cuenta_personal', case when v_personal then v_ol->>'ultimos4' end,
                                                     'cuenta_personal_nombre', case when v_personal then v_ol->>'nombre' end)));
  perform fn_banco_casar_lineas(m.id, 'clasificado', (select string_agg(x->>'cuenta', ',') from jsonb_array_elements(p_lineas) x),
                                (v_res->>'id')::uuid,
                                jsonb_build_array(jsonb_build_object('asiento_id', (v_res->>'id')::uuid, 'orden', 1)),
                                coalesce(m.propuesta->>'regla', 'R10') || ' clasificado por Edgar'
                                || coalesce(' (' || (m.propuesta->>'motivo') || ')', ''), false, true, v_motivo);
  -- (el ticket de otro total que Edgar dijo que no es: ya no se le propone,
  -- ni lo marca «llegó su ticket»; queda escrito por qué)
  if v_otro_l is not null then
    perform fn_banco_marca('movimiento:' || m.id);
    update movimientos_banco
       set propuesta = jsonb_build_object('descartados', coalesce(m.propuesta->'descartados', '[]'::jsonb) || v_otro_l,
                                          'descartado_motivo', v_motivo)
     where id = m.id;
    perform fn_banco_marca(null);
  end if;
  return fn_banco_resumen(p_movimiento);
end $$;
revoke execute on function public.fn_banco_clasificar(uuid, jsonb, text) from public, anon, authenticated, service_role;
grant  execute on function public.fn_banco_clasificar(uuid, jsonb, text) to authenticated;
comment on function public.fn_banco_clasificar(uuid, jsonb, text)   is 'c6: lo que no casó con nada, con sus líneas (Edgar dice de qué es). Primero casar: lo que ya está en el libro no se clasifica. (C-F28) Antes pregunta a la Bandeja nueva, si está (fn_bandeja_freno_c8): lo de un prestamista no entra por aquí como un gasto, algo personal o un pago por trabajo (MX008), salvo que llame la propia Bandeja (fn_bandeja_hacer).';

-- ---------------------------------------------------------------------
-- 3 · LA MARCA: la de la c6-banco.sql de hoy (su sección 0, y su
--     comentario, de la 13), tal cual.
-- ---------------------------------------------------------------------
-- La MARCA de esta versión (AAAAMMDDNN), como las de c2, c3 y c4: la fase
-- que necesite un c6 más nuevo la mira. No lee nada; nadie de la API la
-- ejecuta.
create or replace function public.fn_banco_version()
returns bigint
language sql
immutable
set search_path = public, pg_temp
as $$ select 2026120901::bigint $$;
revoke execute on function public.fn_banco_version() from public, anon, authenticated, service_role;
comment on function public.fn_banco_version()                       is 'c6: la marca de esta versión del banco (AAAAMMDDNN).';

-- ---------------------------------------------------------------------
-- 4 · EL SELLO de las huellas del banco y de las del libro, como al final
--     de c6-banco.sql (el libro, c2, vigila por su nombre esta función del
--     banco). Solo si algo cambió: pegado otra vez, todo está ya como
--     queda, y no se vuelve a sellar (ni la hora del sello cambia).
-- ---------------------------------------------------------------------
do $$
begin
  if exists (select 1
               from public.fn_banco_huellas() h
               full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    perform public.fn_banco_huellas_sellar();
    perform set_config('mx_cf28.sello', 'si', true);
  end if;
  if exists (select 1
               from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
               full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
                      on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    perform public.fn_libro_huellas_sellar('c6-banco.sql (arreglo C-F28 del 9-dic-2026)');
  end if;
end $$;

-- ---------------------------------------------------------------------
-- 5 · LO QUE SE COMPRUEBA EN LA BASE. Si algo no sale como se espera,
--     para con MX000 y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
do $$
declare
  v_filas text[] := '{}';
  v_ya    boolean := current_setting('mx_cf28.antes', true) = '2026120901';
  v_sello boolean := coalesce(current_setting('mx_cf28.sello', true), '') = 'si';
  v_src   text;
  v_hue   text;
  v_ok    boolean;
  v_det   text;
  v_m     uuid;
  v_cta   text;
  v_a     text;
  v_b     text;
  v_n0    bigint;
  v_n1    bigint;
  c_txt   constant text := 'ZZ PRUEBA DEL ARREGLO C-F28: freno de prueba (se deshace)';
begin
  if public.fn_banco_version() is distinct from 2026120901 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F28 NO se aplicó, no se tocó nada: la marca del banco quedó en %s, y es 2026120901.',
                       public.fn_banco_version());
  end if;
  v_filas := v_filas || case when v_ya then 'ok: ya tenía la marca del banco 2026120901 (este arreglo ya estaba pegado): no se cambió nada'
                             else 'ok: la marca del banco pasó a 2026120901' end;
  select p.prosrc into v_src from pg_proc p where p.oid = to_regprocedure('public.fn_banco_clasificar(uuid,jsonb,text)');
  if v_src !~ 'fn_bandeja_freno_c8\(\$1, \$2\)' or v_src !~ 'fn_bandeja_hacer'
     or not has_function_privilege('authenticated', 'public.fn_banco_clasificar(uuid,jsonb,text)', 'execute')
     or has_function_privilege('anon', 'public.fn_banco_clasificar(uuid,jsonb,text)', 'execute')
     or has_function_privilege('authenticated', 'public.fn_bandeja_freno_c8(uuid,jsonb)', 'execute') then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F28 NO se aplicó, no se tocó nada: la puerta de registrar a mano no quedó con el freno del prestamista, o '
                'sus permisos no son los de siempre. Avisa.';
  end if;
  v_filas := v_filas || case when v_ya then 'ok: ya tenía el freno del prestamista al registrar a mano («Otra cosa… → Un gasto o un costo» y los botones del banco de antes): sigue puesto'
                             else 'ok: al registrar a mano («Otra cosa… → Un gasto o un costo» y los botones del banco de antes) el banco ya le pregunta a la Bandeja: lo de un prestamista —la cuota de un préstamo— no entra por ahí como un gasto, ni con un motivo escrito' end;
  -- LA PRUEBA, con un movimiento pendiente de verdad y dos funciones de
  -- prueba que se deshacen al momento (nada se registra ni queda): un freno
  -- que frena todo, y una Bandeja de mentira que solo llama a la puerta.
  --   · a mano: tiene que contestar el freno de prueba (MX008);
  --   · por la Bandeja nueva: NO tiene que contestarlo (lo que diga después
  --     la puerta de ese movimiento no importa: la cuenta no existe, así que
  --     tampoco se registra).
  select m.id into v_m
    from public.movimientos_banco m
   where m.estado = 'pendiente' and m.monto <> 0 and m.fecha >= public.fn_puente_corte()
     and (m.posible_duplicado_de is null or m.duplicado is not null)
   order by m.fecha desc, m.id
   limit 1;
  select count(*) into v_n0 from public.asientos;
  if v_m is not null then
    begin
      -- (con los argumentos que la función de la Bandeja tenga hoy, tal cual: solo cambia, un momento, lo que contesta)
      execute format('create or replace function public.fn_bandeja_freno_c8(%s) returns text language sql stable '
                     'set search_path = public, pg_temp as %L',
                     pg_get_function_arguments(to_regprocedure('public.fn_bandeja_freno_c8(uuid,jsonb)')),
                     'select ''ZZ PRUEBA DEL ARREGLO C-F28: freno de prueba (se deshace)''::text');
      begin
        perform public.fn_banco_clasificar(v_m, '[{"cuenta": "ZZ-NO-EXISTE"}]'::jsonb, 'ZZ prueba del arreglo C-F28 (se deshace)');
        v_a := 'entró';
      exception
        when lock_not_available then raise;
        when others then v_a := sqlstate || ': ' || sqlerrm;
      end;
      execute format('create or replace function public.fn_bandeja_hacer(%s) returns jsonb language plpgsql '
                     'set search_path = public, pg_temp as %L',
                     pg_get_function_arguments(to_regprocedure('public.fn_bandeja_hacer(uuid,text,jsonb,jsonb)')),
                     'begin return public.fn_banco_clasificar($1, $3, ''ZZ prueba del arreglo C-F28 (se deshace)''); end');
      begin
        perform public.fn_bandeja_hacer(v_m, 'gasto', '[{"cuenta": "ZZ-NO-EXISTE"}]'::jsonb);
        v_b := 'entró';
      exception
        when lock_not_available then raise;
        when others then v_b := sqlstate || ': ' || sqlerrm;
      end;
      raise exception using errcode = 'MXT28';
    exception
      when sqlstate 'MXT28' then null;
      when lock_not_available then
        raise exception using errcode = 'MX000',
          message = 'El arreglo C-F28 NO se aplicó, no se tocó nada: la app estaba usando el banco en ese momento y no se pudo hacer '
                    'la prueba. Vuelve a pegarlo en un minuto.';
      when others then
        raise exception using errcode = 'MX000',
          message = format('El arreglo C-F28 NO se aplicó, no se tocó nada: la prueba no se pudo hacer (%s: %s). Avisa.', sqlstate,
                           left(sqlerrm, 300));
    end;
    select count(*) into v_n1 from public.asientos;
    if v_a is distinct from 'MX008: ' || c_txt or v_b is null or v_b = 'entró' or position(c_txt in v_b) > 0 or v_n1 <> v_n0
       or (select m.estado from public.movimientos_banco m where m.id = v_m) <> 'pendiente'
       or (select p.prosrc ~ 'ZZ PRUEBA DEL ARREGLO' from pg_proc p where p.oid = to_regprocedure('public.fn_bandeja_freno_c8(uuid,jsonb)'))
       or (select p.prosrc ~ 'ZZ prueba del arreglo' from pg_proc p where p.oid = to_regprocedure('public.fn_bandeja_hacer(uuid,text,jsonb,jsonb)')) then
      raise exception using errcode = 'MX000',
        message = format('El arreglo C-F28 NO se aplicó, no se tocó nada: la prueba no salió como se espera (a mano: %s; por la Bandeja '
                         'nueva: %s; asientos antes y después: %s y %s). Avisa.', coalesce(left(v_a, 200), 'nada'),
                         coalesce(left(v_b, 200), 'nada'), v_n0, v_n1);
    end if;
    v_filas := v_filas || 'ok: probado con un movimiento que hoy espera en la Bandeja y un freno de prueba, que se deshizo al momento: a mano no entra, y por su tarjeta de la Bandeja nueva sí se puede contestar. No se registró nada'::text;
  else
    v_filas := v_filas || 'ok: hoy no hay ningún movimiento esperando en la Bandeja con el que hacer la prueba; el freno quedó puesto igual (se comprobó en la función)'::text;
  end if;
  -- los pagos a la cuadrilla: por la misma puerta, sin cambiar nada de ellos
  if to_regprocedure('public.fn_jornal_aplicar(uuid,date,date,text,jsonb)') is not null then
    if (select p.prosrc !~ 'fn_banco_clasificar\(p_movimiento, v_lineas' from pg_proc p
         where p.oid = to_regprocedure('public.fn_jornal_aplicar(uuid,date,date,text,jsonb)')) then
      raise exception using errcode = 'MX000',
        message = 'El arreglo C-F28 NO se aplicó, no se tocó nada: los pagos a la cuadrilla no se registran por la puerta del banco que '
                  'se espera, y este arreglo cuenta con eso. Avisa.';
    end if;
    v_filas := v_filas || 'ok: los pagos a la cuadrilla (el «Así es», «¿de quién es este cheque?» y los que entran solos) se registran por esa misma puerta: tienen el mismo freno, sin cambiar nada de ellos'::text;
  else
    v_filas := v_filas || 'ok: esta base no tiene los pagos a la cuadrilla (el costo por obra); cuando se peguen, pasan por esta misma puerta'::text;
  end if;
  -- las huellas, selladas con lo de hoy, y las protecciones del banco en verde
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from public.fn_banco_huellas() h
    full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F28 NO se aplicó, no se tocó nada: las huellas del banco no quedaron selladas (%s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c
   where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F28 NO se aplicó, no se tocó nada: las protecciones del banco no quedaron en verde. Lo que dicen: %s',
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
      message = format('El arreglo C-F28 NO se aplicó, no se tocó nada: las huellas del libro no quedaron selladas (%s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle::text into v_ok, v_det from public.fn_verificar_cadena() c where c.control = 'triggers';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F28 NO se aplicó, no se tocó nada: las protecciones del libro no quedaron en verde. Lo que dicen: %s',
                       coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  if v_ya is distinct from (not v_sello) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F28 NO se aplicó, no se tocó nada: lo que había en la base no era ni el banco de antes ni el de este '
                'arreglo, tal cual (sus huellas cambiaron de una forma que no se espera). Pega la c6-banco.sql de hoy, entera.';
  end if;
  v_filas := v_filas || format(case when v_ya then 'ok: ya tenía las huellas del banco (%s) y las del libro (%s) selladas con esto, y sus protecciones siguen en verde'
                                    else 'ok: las huellas del banco (%s) y las del libro (%s), selladas con lo de hoy, y sus protecciones en verde' end,
                               (select count(*) from public.fn_banco_huellas()), (select count(*) from public.fn_libro_huellas()));
  if current_setting('mx_cf28.foto', true) is distinct from (select md5(concat_ws('|',
            (select count(*) || ':' || coalesce(md5(string_agg(md5(concat_ws('~', m.id, m.estado, m.asiento_id, m.casado_regla, m.estado_motivo, md5(coalesce(m.propuesta::text, '')))), '' order by m.id)), '') from public.movimientos_banco m),
            (select count(*) || ':' || coalesce(max(a.cadena_pos), 0) from public.asientos a),
            (select count(*) from public.asiento_lineas),
            (select count(*) || ':' || coalesce(md5(string_agg(md5(to_jsonb(p)::text), '' order by p.id)), '') from public.prestamos p)))) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F28 NO se aplicó, no se tocó nada: los movimientos del banco, los asientos o los préstamos no quedaron como '
                'estaban (¿alguien usaba la app en ese momento?). Vuelve a pegarlo en un minuto; si se repite, avisa.';
  end if;
  v_filas := v_filas || 'ok: nada de lo guardado cambió: los movimientos del banco, los asientos y los préstamos siguen como estaban'::text;
  v_filas := v_filas || case when v_ya then 'ok: listo, ya estaba todo puesto. Si no tocaste «Casar otra vez» en Contabilidad → Bandeja después de pegarlo la primera vez, tócalo una vez'
                             else 'ok: listo. Ahora, en Contabilidad → Bandeja, toca «Casar otra vez» una vez (lo pendiente se vuelve a proponer con la marca nueva; lo que se propone no cambia). Lo de un prestamista se contesta en su tarjeta de la Bandeja, como hasta hoy' end;
  perform set_config('mx_cf28.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_cf28.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
