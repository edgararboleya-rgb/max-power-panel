-- =====================================================================
-- Arreglo C-F33 (14-dic-2026): QUIÉN PAGA POR UN CLIENTE.
-- Para la base de Supabase, con el banco de la marca 2026121403 (el de
-- diciembre con el arreglo C-F35 del 14-dic, el del mismo cargo por Plaid
-- y por el estado de cuenta). Se pega ENTERO en el SQL Editor y se
-- ejecuta (Run) de una vez. Pegarlo dos veces no cambia nada: la segunda
-- vez dice «ya tenía».
--
-- POR QUÉ. El cobro de un cliente a veces llega con el nombre de OTRA
-- empresa (la del cliente, o alguien que paga por él), que no se parece
-- en nada al nombre del cliente. Si su factura era la única por ese
-- monto, la Bandeja ya la ofrecía; pero con dos facturas abiertas del
-- mismo monto no había con qué saber cuál era, y no había dónde decir
-- «este pagador es este cliente».
--
-- QUÉ HACE: lo mismo que deja la c6-banco.sql de hoy (marca 2026121404),
-- sin volver a pegarla entera.
--   1. Una tabla pequeña, «quién paga por un cliente» (banco_pagadores):
--      el nombre como lo escribe el banco y la obra (con ella, las demás
--      del mismo cliente). Solo tú la lees y la escribes, y solo desde la
--      tarjeta del depósito; no se borra: se quita con su porqué y queda.
--      (15-dic) Al quitarlo, los depósitos que esperan y lo nombraban se
--      vuelven a proponer en ese momento: ninguno sigue diciendo «Me
--      dijiste que…».
--   2. En la tarjeta de un depósito que cuadra justo con UNA sola factura
--      de un cliente que el banco no nombra, la pregunta: «¿este pagador
--      paga por este cliente?». Si dices que sí, se recuerda.
--   3. Desde entonces, en lo que mande ese pagador, lo de ese cliente POR
--      EL MONTO EXACTO (sus facturas por cobrar y sus cobros anotados) va
--      primero, y la tarjeta lo dice. Lo que no es exacto (una parte de una
--      factura) no se mueve.
--   4. NADA SE REGISTRA SOLO por esto: el cobro lo confirmas tú, como
--      siempre. Lo que ya casaba solo (el cruce exacto con el libro) sigue
--      igual, con pagador o sin él.
--   5. La marca del banco sube a 2026121404 y sus huellas (y las del
--      libro, si hiciera falta) se sellan otra vez; el control del banco
--      vigila la tabla nueva como a las demás.
--   No toca ningún movimiento, asiento, factura ni cobro: lo guardado
--   queda como estaba.
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera: el banco de la
-- marca 2026121403 (o ya de la 2026121404, si se pega otra vez), sus
-- huellas y las del libro como las dejó su último pegado, y sus
-- protecciones en verde. Si no, se para con un error («NO se aplicó, no
-- se tocó nada»), y dice qué pegar antes. AL FINAL lo comprueba en la base
-- con unas obras y facturas de prueba que se deshacen al momento (no queda
-- nada) y enseña filas que empiezan por «ok:»; si algo no sale como se
-- espera, se para con un error y no queda nada hecho.
--
-- DESPUÉS: publicar la app con la pantalla nueva (js/conta.js y
-- css/conta.css de esta entrega), y en Contabilidad → Bandeja tocar
-- «Casar otra vez» una vez (con la marca nueva lo pendiente se vuelve a
-- proponer, y salen las preguntas). Hasta publicarla, la Bandeja sigue
-- como hoy: solo no sale la pregunta (y sin ella no hay pagadores dichos).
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
begin
  if to_regprocedure('public.fn_banco_version()') is null
     or to_regprocedure('public.fn_banco_proponer(public.movimientos_banco,jsonb,jsonb,jsonb,jsonb)') is null
     or to_regprocedure('public.fn_banco_guarda()') is null or to_regprocedure('public.fn_banco_firma()') is null
     or to_regprocedure('public.fn_banco_huellas()') is null or to_regprocedure('public.fn_banco_huellas_calcular()') is null
     or to_regprocedure('public.fn_banco_huellas_sellar()') is null or to_regprocedure('public.fn_banco_control(text,text[])') is null
     or to_regprocedure('public.fn_banco_contexto_facturas()') is null or to_regprocedure('public.fn_banco_norm(text)') is null
     or to_regprocedure('public.fn_libro_huellas()') is null or to_regprocedure('public.fn_libro_huellas_calcular()') is null
     or to_regprocedure('public.fn_libro_huellas_sellar(text)') is null or to_regprocedure('public.fn_verificar_cadena()') is null
     or to_regprocedure('public.es_dueno()') is null or to_regclass('public.proyectos') is null or to_regclass('public.facturas') is null
     or to_regclass('public.aplicaciones_cobro') is null then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F33 NO se aplicó, no se tocó nada: esta base no tiene el banco (c6-banco.sql) pegado.';
  end if;
  v_ver := public.fn_banco_version();
  if v_ver is distinct from 2026121403 and v_ver is distinct from 2026121404 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F33 NO se aplicó, no se tocó nada: es para el banco de la marca 2026121403 (el de diciembre con '
                       'el arreglo del mismo cargo por Plaid y por el estado de cuenta), y esta base tiene el de la %s. %s', v_ver,
                       case when v_ver > 2026121404 then 'Ese banco ya trae este arreglo: no hace falta pegarlo.'
                            when v_ver = 2026120901
                            then 'Antes va el arreglo docs/conta/arreglos/2026-12-14-duplicados-csv-plaid.sql, y después este (o la '
                                 'c6-banco.sql de hoy, entera o en sus tres partes, en vez de los dos).'
                            when v_ver = 2026120301
                            then 'Antes van los arreglos 2026-12-09-freno-banco.sql y 2026-12-14-duplicados-csv-plaid.sql, en ese '
                                 'orden, y después este (o la c6-banco.sql de hoy, entera o en sus tres partes).'
                            else 'Pega la c6-banco.sql de hoy, entera (o sus tres partes, en orden).' end);
  end if;
  -- (la propuesta de la 2026121403, o ya la de este arreglo: nada más encima)
  select p.prosrc into v_src from pg_proc p
   where p.oid = to_regprocedure('public.fn_banco_proponer(public.movimientos_banco,jsonb,jsonb,jsonb,jsonb)');
  if (v_ver = 2026121403) is distinct from (v_src !~ 'fn_banco_pagador_proponer')
     or (v_ver = 2026121404 and (to_regclass('public.banco_pagadores') is null
                                 or to_regprocedure('public.fn_banco_pagador_proponer(public.movimientos_banco,jsonb,jsonb)') is null)) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F33 NO se aplicó, no se tocó nada: la marca del banco es %s pero su propuesta %s lo de este '
                       'arreglo: no es lo que deja ninguno de sus archivos. Pega la c6-banco.sql de hoy, entera.',
                       v_ver, case when v_src ~ 'fn_banco_pagador_proponer' then 'ya trae' else 'no trae' end);
  end if;
  -- (una tabla con ese nombre tiene que ser la de este arreglo)
  if to_regclass('public.banco_pagadores') is not null
     and not exists (select 1 from information_schema.columns c
                      where c.table_schema = 'public' and c.table_name = 'banco_pagadores' and c.column_name = 'pagador') then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F33 NO se aplicó, no se tocó nada: ya hay una tabla public.banco_pagadores que NO es la de este arreglo. Avisa.';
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
      message = format('El arreglo C-F33 NO se aplicó, no se tocó nada: algo del banco cambió desde su último pegado, y este arreglo '
                       'lo daría por bueno. Avisa antes de pegar nada (para quien lo revise, lo que cambió: %s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c
   where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F33 NO se aplicó, no se tocó nada: las protecciones del banco no están en verde, y eso va antes '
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
      message = format('El arreglo C-F33 NO se aplicó, no se tocó nada: algo del libro cambió desde su último pegado, y este arreglo '
                       'lo daría por bueno. Avisa antes de pegar nada (para quien lo revise, lo que cambió: %s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle::text into v_ok, v_det from public.fn_verificar_cadena() c where c.control = 'triggers';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F33 NO se aplicó, no se tocó nada: las protecciones del libro no están en verde, y eso va antes. '
                       'Avisa antes de pegar nada (lo que dicen: %s).', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  -- (para decir al final si esto ya estaba puesto, y que nada de lo guardado cambió)
  perform set_config('mx_cf33.antes', v_ver::text, true);
  perform set_config('mx_cf33.foto', (select md5(concat_ws('|',
            (select count(*) || ':' || coalesce(md5(string_agg(md5(concat_ws('~', m.id, m.estado, m.asiento_id, m.casado_regla, m.estado_motivo, m.posible_duplicado_de, m.duplicado, md5(coalesce(m.propuesta::text, '')))), '' order by m.id)), '') from public.movimientos_banco m),
            (select count(*) from public.archivos_banco),
            (select count(*) || ':' || coalesce(max(a.cadena_pos), 0) from public.asientos a),
            (select count(*) from public.asiento_lineas),
            (select count(*) || ':' || coalesce(sum(c.monto), 0) from public.cobros c),
            (select count(*) from public.facturas),
            (select count(*) from public.proyectos),
            (select count(*) || ':' || coalesce(md5(string_agg(md5(to_jsonb(p)::text), '' order by p.id)), '') from public.prestamos p)))), true);
end $$;

-- ---------------------------------------------------------------------
-- 2 · LA TABLA, como en c6-banco.sql (su sección 1, 1.2c), tal cual.
-- ---------------------------------------------------------------------
-- ---------------------------------------------------------------------
-- 1.2c · banco_pagadores — (14-dic-2026, C-F33) QUIÉN PAGA POR UN CLIENTE.
-- El cobro de un cliente a veces llega con el nombre de OTRO: su empresa,
-- o quien paga por él (un contratista, un familiar). El banco no nombra a
-- nadie que la app conozca y, con dos facturas abiertas del mismo monto,
-- no hay con qué saber cuál es. Edgar lo dice UNA vez, desde la tarjeta
-- del depósito («¿este pagador es este cliente?»):
--   pagador      el nombre como lo escribe el banco, normalizado como la
--                descripción (fn_banco_norm: mayúsculas, sin puntuación);
--                un depósito lo nombra si trae TODAS sus palabras, enteras;
--   proyecto_id  la obra de la factura que Edgar tenía delante; con ella
--                van las demás obras de su mismo cliente (proyectos.cliente,
--                como esté en Proyectos al proponer);
--   cliente      el cliente de esa obra cuando se dijo (para leerlo);
--   movimiento_id el depósito desde el que se dijo.
-- Desde entonces, en lo que mande ese pagador, lo de ese cliente POR EL
-- MONTO EXACTO (sus facturas por cobrar y sus cobros anotados) va primero
-- (fn_banco_pagador_proponer). Es una PROPUESTA: por esto no se registra
-- nada solo; el cobro lo sigue confirmando Edgar.
-- NO SE BORRA: se da de baja con su motivo (activa = false, baja_el,
-- baja_por, baja_rol, baja_motivo), y decirlo otra vez es otra fila. La
-- tabla misma es su rastro: la escribe el dueño por la API (con
-- fn_banco_pagador_alta y fn_banco_pagador_baja, que NO son SECURITY
-- DEFINER) y banco_historial no lo escribe la API. La policy dice QUIÉN (el
-- dueño); la guarda (1.11), con la marca de la fila, dice POR DÓNDE.
-- ---------------------------------------------------------------------
create table if not exists public.banco_pagadores (
  id            uuid        primary key default gen_random_uuid(),
  pagador       text        not null,
  proyecto_id   text        not null,
  cliente       text,
  movimiento_id uuid,
  activa        boolean     not null default true,
  creado_por    uuid,
  creado_rol    text,
  creado_el     timestamptz not null default now(),
  baja_por      uuid,
  baja_rol      text,
  baja_el       timestamptz,
  baja_motivo   text,
  constraint banco_pagadores_pagador check (pagador = btrim(pagador) and pagador <> '' and pagador = upper(pagador)
                                            and position('  ' in pagador) = 0 and length(pagador) <= 80),
  constraint banco_pagadores_obra    check (btrim(proyecto_id) <> ''),
  constraint banco_pagadores_baja    check ((activa and baja_el is null and baja_motivo is null)
                                            or (not activa and baja_el is not null and coalesce(btrim(baja_motivo), '') <> ''))
);
-- (uno vivo por pagador y obra: decirlo dos veces no lo duplica)
create unique index if not exists banco_pagadores_vivo on public.banco_pagadores (pagador, proyecto_id) where activa;
-- ---------------------------------------------------------------------
-- 3 · SU GUARDA: la de la c6-banco.sql de hoy (fn_banco_guarda, de su
--     sección 1.11), tal cual: la de siempre, con el caso de esta tabla
--     (solo sus dos funciones la escriben, y nunca se borra). Y sus
--     triggers (sin historial: la tabla es su rastro).
-- ---------------------------------------------------------------------
create or replace function public.fn_banco_guarda()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_marca text := coalesce(current_setting('mx_banco.escribe', true), '');
  v_mov   uuid;
  v_c     conciliaciones;
  v_l     asiento_lineas;
  -- Lo que cambia de un movimiento (el resto es lo que dijo el banco).
  -- «periodo» es generada: en un trigger BEFORE todavía no está calculada.
  c_mov   constant text[] := array['estado', 'estado_motivo', 'propuesta', 'duplicado', 'casado_id', 'casado_clase',
                                   'casado_ref', 'asiento_id', 'casado_regla', 'casado_auto', 'casado_por', 'casado_el',
                                   'cambiado_el', 'periodo'];
begin
  if tg_op = 'TRUNCATE' then
    raise exception using errcode = 'MX003',
      message = format('%s no se trunca: es rastro del banco (y un TRUNCATE no dispara las guardas de cada fila).', tg_table_name);
  end if;

  if tg_table_name = 'banco_historial' then
    -- Solo lo escribe su trigger (segundo nivel de triggers, como en c4).
    if tg_op = 'INSERT' and pg_trigger_depth() > 1 then
      return new;
    end if;
    raise exception using errcode = 'MX003',
      message = 'banco_historial solo lo escribe su trigger: cada cambio del banco deja aquí su fila sola, con quién y cuándo. '
                'No se edita ni se borra, y una fila escrita a mano no entra.';
  end if;

  -- Nada se borra. Las excepciones: las partidas de una conciliación
  -- ABIERTA, que fn_conciliar recalcula enteras (y cada baja queda en el
  -- historial); y una conciliación ABIERTA hecha por error (una fecha mal
  -- escrita) que Edgar anula con su motivo (fn_conciliacion_anular, con la
  -- marca «anular:»), ya sin partidas ni nada que la nombre: queda entera
  -- en banco_historial, con quién, cuándo y por qué. Una confirmada, nunca.
  if tg_op = 'DELETE' and tg_table_name = 'conciliaciones' then
    if v_marca = 'anular:' || old.id and old.estado = 'abierta' and old.tipo = 'normal' and coalesce(btrim(old.motivo), '') <> ''
       and not exists (select 1 from conciliacion_partidas p where p.conciliacion_id = old.id or p.resuelta_en = old.id) then
      return old;
    end if;
  end if;
  if tg_op = 'DELETE' and tg_table_name <> 'conciliacion_partidas' then
    raise exception using errcode = 'MX003',
      message = format('%s no se borra: %s', tg_table_name,
                       case tg_table_name
                         when 'archivos_banco' then 'el archivo del banco es el respaldo permanente de lo que dijo el banco.'
                         when 'movimientos_banco' then 'lo que dijo el banco no se borra. Si no es de la empresa, se ignora con su '
                                                       'motivo (fn_banco_ignorar); si entró dos veces, fn_banco_duplicado.'
                         when 'banco_casados' then 'un casado se deshace con fn_banco_descasar (con su motivo) y queda.'
                         when 'conciliaciones' then 'una conciliación se reabre con su motivo (fn_conciliacion_reabrir) y queda; una '
                                                    'abierta hecha por error se anula con su motivo (fn_conciliacion_anular).'
                         when 'prestamos' then 'un préstamo se marca cancelado o pagado; sus cuotas son rastro.'
                         when 'prepagados' then 'un prepagado se marca cancelado; lo amortizado es rastro.'
                         when 'banco_cuentas_personales' then 'una cuenta personal de Edgar se da de baja con su motivo '
                                                              '(fn_banco_cuenta_personal) y queda.'
                         when 'banco_pagadores' then 'quién paga por un cliente se quita con su motivo '
                                                     '(fn_banco_pagador_baja) y queda.'
                         else 'es rastro del banco.' end);
  end if;

  case tg_table_name
  when 'archivos_banco' then
    if tg_op = 'INSERT' and v_marca = 'archivo:' || new.id then
      new.importado_por := auth.uid();
      new.importado_rol := fn_rol_llamante();
      new.importado_el  := clock_timestamp();
      return new;
    end if;
    -- (Ronda 4) Retirarlo de la cuenta equivocada (fn_banco_archivo_retirar):
    -- una vez, con su motivo; lo que dijo el banco no cambia.
    if tg_op = 'UPDATE' and v_marca = 'retirar:' || old.id and old.retirado_el is null
       and coalesce(btrim(new.retirado_motivo), '') <> ''
       and (to_jsonb(new) - array['retirado_el', 'retirado_por', 'retirado_rol', 'retirado_motivo'])
           = (to_jsonb(old) - array['retirado_el', 'retirado_por', 'retirado_rol', 'retirado_motivo']) then
      new.retirado_el  := clock_timestamp();
      new.retirado_por := auth.uid();
      new.retirado_rol := fn_rol_llamante();
      return new;
    end if;
    raise exception using errcode = 'MX003',
      message = 'Un archivo del banco entra solo por fn_banco_importar_ofx o fn_banco_importar_filas, y no se edita: es el '
                'respaldo de lo que dijo el banco.';

  when 'movimientos_banco_ids' then
    if tg_op = 'INSERT' and v_marca = 'archivo:' || new.archivo_id then
      new.visto_el := clock_timestamp();
      return new;
    end if;
    raise exception using errcode = 'MX003',
      message = 'Los ids de un movimiento del banco los pone solo su importación, y no se editan.';

  when 'movimientos_banco' then
    if tg_op = 'INSERT' then
      if v_marca = 'archivo:' || new.archivo_id then
        if new.casado_id is not null or new.estado not in ('pendiente', 'ignorado') then
          raise exception using errcode = 'MX003', message = 'Un movimiento entra pendiente (o ignorado, con su motivo).';
        end if;
        new.importado_el := clock_timestamp();
        new.sello := fn_banco_sello(new.cuenta, new.ultimos4, new.fecha, new.fecha_transaccion, new.monto, new.tipo_banco, new.cheque,
                                    new.descripcion, new.memo, new.origen, new.id_externo, new.llave, new.archivo_id, new.fila,
                                    (select a.sha256 from archivos_banco a where a.id = new.archivo_id));
        return new;
      end if;
      raise exception using errcode = 'MX003',
        message = 'Un movimiento del banco entra solo por su importación (fn_banco_importar_ofx, fn_banco_importar_filas).';
    end if;
    -- El sello de uno que entró antes de que hubiera sellos (una vez). Todo
    -- lo demás igual, salvo «periodo» (generada: en un trigger BEFORE
    -- todavía no está calculada).
    if v_marca = 'sellar:' || old.id and old.sello is null
       and (to_jsonb(new) - array['sello', 'periodo']) = (to_jsonb(old) - array['sello', 'periodo'])
       and new.sello = fn_banco_sello(old.cuenta, old.ultimos4, old.fecha, old.fecha_transaccion, old.monto, old.tipo_banco,
                                      old.cheque, old.descripcion, old.memo, old.origen, old.id_externo, old.llave, old.archivo_id,
                                      old.fila, (select a.sha256 from archivos_banco a where a.id = old.archivo_id)) then
      return new;
    end if;
    -- UPDATE: solo el estado y el casado, y solo por su función.
    if v_marca = 'movimiento:' || old.id then
      if (to_jsonb(new) - c_mov) is distinct from (to_jsonb(old) - c_mov) then
        raise exception using errcode = 'MX003',
          message = format('Lo que el banco dijo de un movimiento no cambia (%s %s %s): solo su estado y su casado.', old.cuenta,
                           old.fecha, old.monto);
      end if;
      new.cambiado_el := clock_timestamp();
      return new;
    end if;
    raise exception using errcode = 'MX003',
      message = format('Un movimiento del banco no se edita (%s %s %s, %s): lo que dijo el banco se queda. Su estado y su casado '
                       'cambian solo con las funciones del banco (fn_banco_casar, fn_banco_clasificar, fn_banco_ignorar, '
                       'fn_banco_descasar…), con rastro.', old.cuenta, old.fecha, old.monto, coalesce(old.descripcion, ''));

  when 'banco_casados' then
    if tg_op = 'INSERT' then
      if v_marca = 'casar:' || new.movimiento_id and new.deshecho_el is null and new.deshecho_motivo is null
         and new.reverso_id is null then
        new.casado_por := auth.uid();
        new.casado_rol := fn_rol_llamante();
        new.casado_el  := clock_timestamp();
        return new;
      end if;
      raise exception using errcode = 'MX003', message = 'Un casado entra solo por las funciones del banco, vivo.';
    end if;
    if v_marca = 'descasar:' || old.movimiento_id and old.deshecho_el is null and new.deshecho_motivo is not null
       and (to_jsonb(new) - array['deshecho_el', 'deshecho_por', 'deshecho_rol', 'deshecho_motivo', 'reverso_id'])
           = (to_jsonb(old) - array['deshecho_el', 'deshecho_por', 'deshecho_rol', 'deshecho_motivo', 'reverso_id']) then
      new.deshecho_el  := clock_timestamp();
      new.deshecho_por := auth.uid();
      new.deshecho_rol := fn_rol_llamante();
      return new;
    end if;
    -- (Ronda 4d) Su motivo, UNA vez, en un casado vivo que no lo tenía
    -- (fn_banco_casar_con con {"casado": …}: EL CONTROL lo pedía); lo
    -- demás, igual. Queda en banco_historial.
    if v_marca = 'motivo:' || old.id and old.deshecho_el is null and fn_banco_limpio(old.motivo) is null
       and fn_banco_limpio(new.motivo) is not null and (to_jsonb(new) - 'motivo') = (to_jsonb(old) - 'motivo') then
      return new;
    end if;
    raise exception using errcode = 'MX003',
      message = 'Un casado no se edita: se deshace con fn_banco_descasar (con su motivo), una vez, y queda como rastro.';

  when 'banco_casado_lineas' then
    select c.movimiento_id into v_mov from banco_casados c where c.id = coalesce(new.casado_id, old.casado_id);
    if tg_op = 'INSERT' then
      if v_marca = 'casar:' || v_mov and new.vigente then
        -- La línea como está en el libro (cuenta y monto de verdad).
        select * into v_l from asiento_lineas l where l.asiento_id = new.asiento_id and l.orden = new.orden;
        if not found then
          raise exception using errcode = 'MX003', message = 'Esa línea del libro no existe.';
        end if;
        new.cuenta := v_l.cuenta;
        new.monto  := v_l.monto;
        return new;
      end if;
      raise exception using errcode = 'MX003', message = 'Las líneas de un casado entran solo con su casado.';
    end if;
    if v_marca = 'descasar:' || v_mov and old.vigente and not new.vigente
       and (to_jsonb(new) - 'vigente') = (to_jsonb(old) - 'vigente') then
      return new;
    end if;
    raise exception using errcode = 'MX003', message = 'Las líneas de un casado no se editan: se sueltan al des-casarlo.';

  when 'conciliaciones' then
    if tg_op = 'INSERT' then
      if v_marca = 'conciliacion:' || new.id and new.estado = 'abierta' then
        new.creada_por := auth.uid();
        new.creada_rol := fn_rol_llamante();
        new.creada_el  := clock_timestamp();
        return new;
      end if;
      raise exception using errcode = 'MX003', message = 'Una conciliación nace abierta y solo por fn_conciliar o fn_conciliacion_apertura.';
    end if;
    if old.estado = 'confirmada' then
      -- Confirmada no se toca; lo único: reabrirla, con su motivo.
      if v_marca = 'reabrir:' || old.id and new.estado = 'abierta' and coalesce(btrim(new.reabierta_motivo), '') <> ''
         and (to_jsonb(new) - array['estado', 'reabierta_por', 'reabierta_rol', 'reabierta_el', 'reabierta_motivo'])
             = (to_jsonb(old) - array['estado', 'reabierta_por', 'reabierta_rol', 'reabierta_el', 'reabierta_motivo']) then
        new.reabierta_por := auth.uid();
        new.reabierta_rol := fn_rol_llamante();
        new.reabierta_el  := clock_timestamp();
        return new;
      end if;
      raise exception using errcode = 'MX003',
        message = format('La conciliación de %s al %s está confirmada: no se toca. Si hay que rehacerla, se reabre con su motivo '
                         '(fn_conciliacion_reabrir) y queda el rastro.', old.cuenta, old.fecha_corte);
    end if;
    if v_marca = 'conciliacion:' || old.id then
      if new.id <> old.id or new.cuenta <> old.cuenta or new.fecha_corte <> old.fecha_corte or new.tipo <> old.tipo then
        raise exception using errcode = 'MX003', message = 'Una conciliación no cambia de cuenta, de fecha ni de tipo.';
      end if;
      if new.estado = 'confirmada' then
        new.confirmada_por := auth.uid();
        new.confirmada_rol := fn_rol_llamante();
        new.confirmada_el  := clock_timestamp();
      end if;
      return new;
    end if;
    raise exception using errcode = 'MX003',
      message = 'Una conciliación cambia solo con sus funciones (fn_conciliar, fn_conciliacion_confirmar, fn_conciliacion_reabrir).';

  when 'conciliacion_partidas' then
    select * into v_c from conciliaciones c where c.id = coalesce(new.conciliacion_id, old.conciliacion_id);
    if tg_op = 'UPDATE' and v_marca = 'resolver:' || old.id
       and (to_jsonb(new) - array['resuelta_en', 'resuelta_por_movimiento', 'resuelta_el'])
           = (to_jsonb(old) - array['resuelta_en', 'resuelta_por_movimiento', 'resuelta_el']) then
      -- Cuando el banco por fin trae una partida en tránsito: dónde y con
      -- qué movimiento (también en una conciliación ya confirmada: no
      -- cambia lo que se confirmó, dice lo que pasó después; y se suelta si
      -- ese movimiento se des-casa).
      new.resuelta_el := case when new.resuelta_por_movimiento is null and new.resuelta_en is null then null
                              else clock_timestamp() end;
      return new;
    end if;
    if v_c.estado = 'abierta' and v_marca = 'conciliacion:' || v_c.id then
      return case when tg_op = 'DELETE' then old else new end;
    end if;
    raise exception using errcode = 'MX003',
      message = case when v_c.estado = 'confirmada'
                     then format('La conciliación de %s al %s está confirmada: sus partidas no se tocan (se reabre con su motivo).',
                                 v_c.cuenta, v_c.fecha_corte)
                     else 'Las partidas de una conciliación las pone fn_conciliar (y su motivo, fn_conciliacion_partida).' end;

  when 'prestamos' then
    if v_marca = 'prestamo:' || new.id then
      if tg_op = 'INSERT' then
        new.creado_por := auth.uid();
        new.creado_rol := fn_rol_llamante();
        new.creado_el  := clock_timestamp();
      else
        if new.id <> old.id then
          raise exception using errcode = 'MX003', message = 'Un préstamo no cambia de id.';
        end if;
        new.cambiado_el := clock_timestamp();
      end if;
      return new;
    end if;
    raise exception using errcode = 'MX003', message = 'Un préstamo se da de alta y se cambia con fn_prestamo_guardar (con rastro).';

  when 'prestamo_cuotas' then
    if tg_op = 'INSERT' then
      if v_marca = 'cuota:' || new.id and new.anulada_el is null then
        new.creado_por := auth.uid();
        new.creado_rol := fn_rol_llamante();
        new.creado_el  := clock_timestamp();
        return new;
      end if;
      raise exception using errcode = 'MX003', message = 'Una cuota entra solo por fn_prestamo_cuota.';
    end if;
    if v_marca = 'cuota:' || old.id and old.anulada_el is null and new.anulada_motivo is not null
       and (to_jsonb(new) - array['anulada_el', 'anulada_por', 'anulada_motivo'])
           = (to_jsonb(old) - array['anulada_el', 'anulada_por', 'anulada_motivo']) then
      new.anulada_el  := clock_timestamp();
      new.anulada_por := auth.uid();
      return new;
    end if;
    -- (Ronda 5) La cuota registrada antes que el banco toma su cargo al
    -- casarla (fn_banco_casar_lineas) y lo suelta al des-casarla
    -- (fn_banco_descasar_interno): solo movimiento_id, con la marca y la
    -- cuota viva. Antes se quedaba sin él, y v_prestamos la decía «sin
    -- cargo» con el cargo casado.
    if v_marca = 'cuota:' || old.id and old.anulada_el is null and new.anulada_el is null
       and new.movimiento_id is distinct from old.movimiento_id
       and (to_jsonb(new) - 'movimiento_id') = (to_jsonb(old) - 'movimiento_id')
       -- (ronda 5b: solo de nulo al movimiento que acaba de casar su línea, o
       -- de él a nulo con su línea ya suelta; nunca de un movimiento a otro)
       and ((old.movimiento_id is null
             and exists (select 1 from banco_casados bc join banco_casado_lineas bl on bl.casado_id = bc.id
                          where bc.movimiento_id = new.movimiento_id and bc.deshecho_el is null and bl.vigente
                            and bl.asiento_id = new.asiento_id))
            or (new.movimiento_id is null
                and not exists (select 1 from banco_casados bc join banco_casado_lineas bl on bl.casado_id = bc.id
                                 where bc.movimiento_id = old.movimiento_id and bc.deshecho_el is null and bl.vigente
                                   and bl.asiento_id = old.asiento_id))) then
      return new;
    end if;
    raise exception using errcode = 'MX003',
      message = 'Una cuota no se edita: se anula des-casando su movimiento (fn_banco_descasar) o, sin él, con '
                'fn_prestamo_cuota_anular (SQL Editor), y se registra la buena.';

  when 'prepagados' then
    if v_marca = 'prepagado:' || new.id then
      if tg_op = 'INSERT' then
        new.creado_por := auth.uid();
        new.creado_rol := fn_rol_llamante();
        new.creado_el  := clock_timestamp();
      else
        if new.id <> old.id then
          raise exception using errcode = 'MX003', message = 'Un prepagado no cambia de id.';
        end if;
        new.cambiado_el := clock_timestamp();
      end if;
      return new;
    end if;
    raise exception using errcode = 'MX003', message = 'Un prepagado se da de alta y se cambia con fn_prepagado_guardar (con rastro).';

  when 'prepagados_amortizaciones' then
    if tg_op = 'INSERT' and v_marca = 'amortizar:' || new.periodo and new.vigente then
      new.creado_el := clock_timestamp();
      return new;
    end if;
    if tg_op = 'UPDATE' and v_marca = 'amortizar:' || old.periodo and old.vigente and not new.vigente
       and (to_jsonb(new) - 'vigente') = (to_jsonb(old) - 'vigente') then
      return new;
    end if;
    raise exception using errcode = 'MX003',
      message = 'La amortización de un prepagado la pone y la rehace solo fn_prepagados_amortizar.';

  -- (Ronda 4b) Las cuentas personales de Edgar: solo fn_banco_cuenta_personal
  -- (la marca de su número), con quién y cuándo; el número no cambia.
  when 'banco_cuentas_personales' then
    if v_marca = 'personal:' || new.ultimos4 then
      if tg_op = 'INSERT' then
        new.creado_por := auth.uid();
        new.creado_rol := fn_rol_llamante();
        new.creado_el  := clock_timestamp();
        new.cambiado_por := null;
        new.cambiado_rol := null;
        new.cambiado_el  := null;
      else
        if new.ultimos4 <> old.ultimos4 or new.creado_el is distinct from old.creado_el
           or new.creado_por is distinct from old.creado_por or new.creado_rol is distinct from old.creado_rol then
          raise exception using errcode = 'MX003', message = 'Una cuenta personal no cambia de número ni de alta.';
        end if;
        new.cambiado_por := auth.uid();
        new.cambiado_rol := fn_rol_llamante();
        new.cambiado_el  := clock_timestamp();
      end if;
      return new;
    end if;
    raise exception using errcode = 'MX003',
      message = 'Una cuenta personal de Edgar se da de alta y de baja con fn_banco_cuenta_personal, desde el SQL Editor (con rastro).';

  -- (14-dic-2026, C-F33) Quién paga por un cliente: lo da de alta solo
  -- fn_banco_pagador_alta (la marca de su pagador y su obra), vivo; y lo da
  -- de baja solo fn_banco_pagador_baja (la marca de su id), una vez y con su
  -- motivo. Lo demás de la fila no cambia nunca. Las dos las llama el dueño
  -- por la API con SUS permisos (no son SECURITY DEFINER): aquí no se llama
  -- a nada que la API no ejecute (el rol, escrito como fn_rol_llamante).
  when 'banco_pagadores' then
    if tg_op = 'INSERT' and v_marca = 'pagador:' || new.pagador || '|' || new.proyecto_id and new.activa then
      new.creado_por  := auth.uid();
      new.creado_rol  := coalesce(nullif(current_setting('role', true), 'none'), session_user::text);
      new.creado_el   := clock_timestamp();
      new.baja_por    := null;
      new.baja_rol    := null;
      new.baja_el     := null;
      new.baja_motivo := null;
      return new;
    end if;
    if tg_op = 'UPDATE' and v_marca = 'pagador_baja:' || old.id and old.activa and not new.activa
       and coalesce(btrim(new.baja_motivo), '') <> ''
       and (to_jsonb(new) - array['activa', 'baja_por', 'baja_rol', 'baja_el', 'baja_motivo'])
           = (to_jsonb(old) - array['activa', 'baja_por', 'baja_rol', 'baja_el', 'baja_motivo']) then
      new.baja_por := auth.uid();
      new.baja_rol := coalesce(nullif(current_setting('role', true), 'none'), session_user::text);
      new.baja_el  := clock_timestamp();
      return new;
    end if;
    raise exception using errcode = 'MX003',
      message = 'Quién paga por un cliente se dice desde la tarjeta del depósito y se quita con su motivo: no se escribe a mano ni '
                'se cambia (fn_banco_pagador_alta, fn_banco_pagador_baja).';

  when 'banco_descriptores' then
    if v_marca = 'descriptor:' || new.clave then
      begin
        perform '' ~* new.patron;
        if new.clave = 'nomina' then  -- (Fase 11c: se usa como palabra entera)
          perform '' ~* ('\m(' || new.patron || ')\M');
        end if;
      exception when others then
        raise exception using errcode = '22023',
          message = format('El patrón de «%s» no es una expresión regular válida%s (%s): %s', new.clave,
                           case new.clave when 'nomina' then ' como palabra entera (va entre \m( y )\M)' else '' end, new.patron, sqlerrm);
      end;
      new.cambiado_por := auth.uid();
      new.cambiado_rol := fn_rol_llamante();
      new.cambiado_el  := clock_timestamp();
      return new;
    end if;
    raise exception using errcode = 'MX003', message = 'Un descriptor del banco se cambia con fn_banco_descriptor (con rastro).';
  else
    raise exception using errcode = 'MX003', message = format('%s: la guarda del banco no conoce esta tabla.', tg_table_name);
  end case;
end $$;
revoke execute on function public.fn_banco_guarda() from public, anon, authenticated, service_role;

do $$
begin
  execute 'create or replace trigger trg_banco_pagadores_guarda before insert or update or delete on public.banco_pagadores
             for each row execute function public.fn_banco_guarda()';
  execute 'create or replace trigger trg_banco_pagadores_sin_truncate before truncate on public.banco_pagadores
             for each statement execute function public.fn_banco_guarda()';
end $$;

-- ---------------------------------------------------------------------
-- 4 · QUIÉN LA LEE Y QUIÉN LA ESCRIBE, como en c6-banco.sql (1.12): la RLS,
--     solo el dueño lee (y service_role); anon, nada; y el dueño, por sus
--     dos funciones, añade y cambia (su policy de cada cosa). Lo ajeno que
--     tuviera la tabla (una policy, un trigger), fuera.
-- ---------------------------------------------------------------------
do $$
declare
  p record;
begin
  if not (select c.relrowsecurity from pg_class c where c.oid = 'public.banco_pagadores'::regclass) then
    alter table public.banco_pagadores enable row level security;
  end if;
  revoke all on public.banco_pagadores from public, anon, authenticated, service_role;
  for p in select tg.tgname from pg_trigger tg
            where tg.tgrelid = 'public.banco_pagadores'::regclass and not tg.tgisinternal
              and tg.tgname not in ('trg_banco_pagadores_guarda', 'trg_banco_pagadores_sin_truncate') loop
    raise notice 'c6: se quita el trigger ajeno % de banco_pagadores', p.tgname;
    execute format('drop trigger %I on public.banco_pagadores', p.tgname);
  end loop;
  for p in select rw.rulename from pg_rewrite rw
            where rw.ev_class = 'public.banco_pagadores'::regclass and rw.rulename <> '_RETURN' loop
    raise notice 'c6: se quita la regla ajena % de banco_pagadores', p.rulename;
    execute format('drop rule %I on public.banco_pagadores', p.rulename);
  end loop;
  grant select on public.banco_pagadores to authenticated, service_role;
  for p in select pl.policyname from pg_policies pl
            where pl.schemaname = 'public' and pl.tablename = 'banco_pagadores'
              and pl.policyname not in ('banco_pagadores_dueno', 'banco_pagadores_dueno_anade', 'banco_pagadores_dueno_edita') loop
    raise notice 'c6: se quita la policy ajena % de banco_pagadores', p.policyname;
    execute format('drop policy %I on public.banco_pagadores', p.policyname);
  end loop;
  if not exists (select 1 from pg_policies pl
                  where pl.schemaname = 'public' and pl.tablename = 'banco_pagadores' and pl.policyname = 'banco_pagadores_dueno'
                    and pl.cmd = 'SELECT' and pl.roles = '{authenticated}' and pl.permissive = 'PERMISSIVE'
                    and pl.with_check is null
                    and regexp_replace(pl.qual, '[[:space:]]', '', 'g') = '(SELECTes_dueno()ASes_dueno)') then
    drop policy if exists banco_pagadores_dueno on public.banco_pagadores;
    create policy banco_pagadores_dueno on public.banco_pagadores for select to authenticated using ((select es_dueno()));
  end if;
end $$;
-- (14-dic-2026, C-F33) banco_pagadores la escribe el DUEÑO por la API, con
-- sus dos funciones (no son SECURITY DEFINER): además de leer, añadir y
-- cambiar, cada una con su policy del dueño. La guarda dice por dónde (solo
-- con la marca de su fila, y nunca borrar). Las policies, solo si no están
-- ya así.
do $$
begin
  if not exists (select 1 from pg_policies pl
                  where pl.schemaname = 'public' and pl.tablename = 'banco_pagadores'
                    and pl.policyname = 'banco_pagadores_dueno_anade' and pl.cmd = 'INSERT' and pl.roles = '{authenticated}'
                    and pl.permissive = 'PERMISSIVE' and pl.qual is null
                    and regexp_replace(pl.with_check, '[[:space:]]', '', 'g') = '(SELECTes_dueno()ASes_dueno)') then
    drop policy if exists banco_pagadores_dueno_anade on public.banco_pagadores;
    create policy banco_pagadores_dueno_anade on public.banco_pagadores for insert to authenticated with check ((select es_dueno()));
  end if;
  if not exists (select 1 from pg_policies pl
                  where pl.schemaname = 'public' and pl.tablename = 'banco_pagadores'
                    and pl.policyname = 'banco_pagadores_dueno_edita' and pl.cmd = 'UPDATE' and pl.roles = '{authenticated}'
                    and pl.permissive = 'PERMISSIVE'
                    and regexp_replace(pl.qual, '[[:space:]]', '', 'g') = '(SELECTes_dueno()ASes_dueno)'
                    and regexp_replace(pl.with_check, '[[:space:]]', '', 'g') = '(SELECTes_dueno()ASes_dueno)') then
    drop policy if exists banco_pagadores_dueno_edita on public.banco_pagadores;
    create policy banco_pagadores_dueno_edita on public.banco_pagadores for update to authenticated
      using ((select es_dueno())) with check ((select es_dueno()));
  end if;
end $$;
grant insert, update on public.banco_pagadores to authenticated;
-- ---------------------------------------------------------------------
-- 5 · LAS FUNCIONES: las de la c6-banco.sql de hoy, tal cual.
--   · fn_banco_pagador_de (sección 2): el nombre que trae la descripción
--     de un depósito (la ejecuta también authenticated: solo mira un texto).
--   · fn_banco_firma (sección 4): lo dicho de quién paga va en la firma de
--     los depósitos (su propuesta se rehace al cambiar).
--   · fn_banco_pagador_proponer y fn_banco_proponer (sección 4): en un
--     depósito, lo de su cliente exacto primero, o la pregunta.
--   · fn_banco_pagador_alta y fn_banco_pagador_baja (sección 5): las de la
--     tarjeta (no son SECURITY DEFINER; no tocan el libro).
--   · fn_banco_huellas_calcular (sección 10) y fn_banco_control (sección
--     11): la tabla nueva en las huellas y en las protecciones del banco.
-- ---------------------------------------------------------------------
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
      from banco_casados c where c.clase in ('cobro', 'devolucion', 'cuota_prestamo', 'apertura'))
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
                                                 'deposito_cobros', 'deposito_otro_cobro', 'varios_candidatos', 'otro_lado_nombrado') then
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

create or replace function public.fn_banco_proponer(m public.movimientos_banco, p_cands jsonb, p_obra jsonb, p_ctx jsonb default null,
                                                    p_otros jsonb default null)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_base jsonb := fn_banco_proponer_base(m, p_cands, p_obra, p_ctx, p_otros);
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
  if found then
    return jsonb_build_object('id', v_a.id, 'pagador', v_a.pagador, 'proyecto_id', v_a.proyecto_id, 'cliente', v_cli, 'ya', true,
                              'movimiento', m.id,
                              'aviso', format('Ya lo sabía: «%s» paga por %s.', v_pag, v_cli));
  end if;
  perform set_config('mx_banco.escribe', 'pagador:' || v_pag || '|' || v_pj.id, true);
  insert into banco_pagadores (pagador, proyecto_id, cliente, movimiento_id)
  values (v_pag, v_pj.id, nullif(btrim(v_pj.cliente), ''), m.id)
  returning * into v_a;
  perform set_config('mx_banco.escribe', '', true);
  return jsonb_build_object('id', v_a.id, 'pagador', v_a.pagador, 'proyecto_id', v_a.proyecto_id, 'cliente', v_cli, 'ya', false,
                            'movimiento', m.id,
                            'aviso', format('Lo recuerdo: lo que mande «%s» se mira primero contra lo de %s. No se registró ningún '
                                            'cobro: el de este depósito lo confirmas tú.', v_pag, v_cli));
end $$;
revoke execute on function public.fn_banco_pagador_alta(uuid, text, text) from public, anon, authenticated, service_role;
grant  execute on function public.fn_banco_pagador_alta(uuid, text, text) to authenticated;

create or replace function public.fn_banco_pagador_baja(p_alias uuid, p_motivo text)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_a   banco_pagadores;
  v_cli text;
  v_ya  boolean;
  v_id  uuid;
  v_n   int := 0;
begin
  if current_user in ('authenticated', 'anon') and not coalesce(es_dueno(), false) then
    raise exception using errcode = '42501', message = 'El banco lo ve y lo toca solo Edgar (el dueño).';
  end if;
  select * into v_a from banco_pagadores where id = p_alias for update;
  if not found then
    raise exception using errcode = '22023', message = 'No existe eso que me dijiste de quién paga.';
  end if;
  v_cli := coalesce((select coalesce(nullif(btrim(p.cliente), ''), p.nombre) from proyectos p where p.id = v_a.proyecto_id),
                    v_a.cliente, v_a.proyecto_id);
  v_ya := not v_a.activa;
  if not v_ya then
    if coalesce(btrim(p_motivo), '') = '' then
      raise exception using errcode = 'MX008',
        message = format('Para quitar que «%s» paga por %s, di por qué (queda escrito).', v_a.pagador, v_cli);
    end if;
    perform set_config('mx_banco.escribe', 'pagador_baja:' || v_a.id, true);
    update banco_pagadores set activa = false, baja_motivo = btrim(p_motivo) where id = v_a.id
    returning * into v_a;
    perform set_config('mx_banco.escribe', '', true);
  end if;
  -- (15-dic-2026, integración) Y LOS DEPÓSITOS QUE LO NOMBRABAN SE REHACEN
  -- YA, sin esperar al siguiente «Casar»: los pendientes cuya propuesta lo
  -- aplicaba (propuesta.pagador.alias con su id). Antes seguían diciendo
  -- «Me dijiste que … paga por …» —y la Bandeja lo recomendaba con esa
  -- razón ya quitada— hasta «Casar otra vez». Por fn_banco_casar, la de la
  -- app (la del dueño), uno a uno: lo que case solo es lo mismo que haría
  -- «Casar otra vez» (el cruce exacto y las reglas fijas); nada por esto.
  -- También si ya estaba quitado (una propuesta de antes de este arreglo).
  for v_id in select x.id from movimientos_banco x
               where x.estado = 'pendiente' and x.monto > 0
                 and jsonb_typeof(x.propuesta->'pagador'->'alias') = 'array'
                 and x.propuesta->'pagador'->'alias' @> jsonb_build_array(jsonb_build_object('id', v_a.id))
               order by x.fecha, x.id loop
    perform fn_banco_casar(v_id);
    v_n := v_n + 1;
  end loop;
  return jsonb_build_object('id', v_a.id, 'pagador', v_a.pagador, 'ya', v_ya, 'rehechas', v_n,
                            'aviso', case when v_ya then format('Ya estaba quitado: «%s» no se mira como de %s.', v_a.pagador, v_cli)
                                          else format('Quitado: lo que mande «%s» ya no se mira primero contra lo de %s.', v_a.pagador, v_cli) end
                                     || case when v_n > 0 then format(' Rehecha la propuesta de %s depósito(s) que lo decían.', v_n) else '' end);
end $$;
revoke execute on function public.fn_banco_pagador_baja(uuid, text) from public, anon, authenticated, service_role;
grant  execute on function public.fn_banco_pagador_baja(uuid, text) to authenticated;

create or replace function public.fn_banco_huellas_calcular()
returns table (tipo text, objeto text, md5 text)
language sql
stable
set search_path = public, pg_temp
as $$
  select 'funcion'::text, p.oid::regprocedure::text, md5(pg_get_functiondef(p.oid))
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.prokind = 'f'
     and (p.proname like 'fn\_banco\_%' or p.proname like 'fn\_conciliacion\_%' or p.proname = 'fn_conciliar'
          or p.proname like 'fn\_prestamo\_%' or p.proname like 'fn\_prepagado%')
     and p.proname <> 'fn_banco_huellas'
  union all
  select 'trigger'::text, c.relname || '.' || t.tgname, md5(pg_get_triggerdef(t.oid))
    from pg_trigger t
    join pg_class c on c.oid = t.tgrelid
   where c.relnamespace = 'public'::regnamespace and not t.tgisinternal
     and c.relname in ('banco_historial', 'banco_descriptores', 'archivos_banco', 'movimientos_banco', 'movimientos_banco_ids',
                       'banco_casados', 'banco_casado_lineas', 'conciliaciones', 'conciliacion_partidas', 'prestamos',
                       'prestamo_cuotas', 'prepagados', 'prepagados_amortizaciones', 'banco_cuentas_personales',
                       'banco_pagadores')
  union all
  select 'regla'::text, c.relname || '.' || r.rulename, md5(pg_get_ruledef(r.oid))
    from pg_rewrite r
    join pg_class c on c.oid = r.ev_class
   where c.relnamespace = 'public'::regnamespace and r.rulename <> '_RETURN'
     and c.relname in ('banco_historial', 'banco_descriptores', 'archivos_banco', 'movimientos_banco', 'movimientos_banco_ids',
                       'banco_casados', 'banco_casado_lineas', 'conciliaciones', 'conciliacion_partidas', 'prestamos',
                       'prestamo_cuotas', 'prepagados', 'prepagados_amortizaciones', 'banco_cuentas_personales',
                       'banco_pagadores')
  union all
  select 'policy'::text, c.relname || '.' || po.polname,
         md5(concat_ws('|', po.polcmd, po.polpermissive, array_to_string(array(select r.rolname from pg_roles r
                                                                                   where r.oid = any (po.polroles) order by 1), ','),
                       pg_get_expr(po.polqual, po.polrelid), pg_get_expr(po.polwithcheck, po.polrelid)))
    from pg_policy po
    join pg_class c on c.oid = po.polrelid
   where c.relnamespace = 'public'::regnamespace
     and c.relname in ('banco_historial', 'banco_descriptores', 'archivos_banco', 'movimientos_banco', 'movimientos_banco_ids',
                       'banco_casados', 'banco_casado_lineas', 'conciliaciones', 'conciliacion_partidas', 'prestamos',
                       'prestamo_cuotas', 'prepagados', 'prepagados_amortizaciones', 'banco_cuentas_personales',
                       'banco_pagadores')
  union all
  -- (cada vista por su árbol guardado, la regla _RETURN de pg_rewrite, y
  -- sus opciones: cualquier cambio de su definición lo cambia, sin
  -- reconstruir su texto. Con pg_get_viewdef las huellas de las ocho
  -- tardaban 16 ms en CADA llamada al control, que las recalcula)
  select 'vista'::text, c.relname, md5(r.ev_action::text || coalesce(array_to_string(c.reloptions, ','), ''))
    from pg_class c
    join pg_rewrite r on r.ev_class = c.oid and r.rulename = '_RETURN'
   where c.relnamespace = 'public'::regnamespace and c.relkind = 'v'
     and c.relname in ('v_papel_fases', 'v_banco_movimientos', 'v_banco_bandeja', 'v_banco_saldos', 'v_conciliacion',
                       'v_conciliacion_partidas', 'v_prestamos', 'v_prepagados')
$$;
revoke execute on function public.fn_banco_huellas_calcular() from public, anon, authenticated, service_role;

create or replace function public.fn_banco_control(p_periodo text, p_vistas text[] default null)
returns table (orden int, vista text, filas bigint, esperadas bigint, ok boolean, detalle text)
language plpgsql
set search_path = public, pg_temp
set jit = off
as $$
declare
  -- (un cuadre también se puede pedir solo, por su nombre: se calcula ese,
  -- con las protecciones, y no los de su grupo ni las filas de sus vistas.
  -- Lo usan las pruebas, que miran un cuadre por vez: con un año de banco,
  -- el grupo de v_banco_movimientos tarda 0,2 s y un cuadre suelto mucho
  -- menos)
  v_cuadres text[] := array['cuadre: un movimiento, un casado', 'cuadre: depósitos nunca a ingreso', 'cuadre: archivos intactos',
                            'cuadre: ningún ticket después de clasificar', 'cuadre: conciliaciones confirmadas',
                            'cuadre: préstamos', 'cuadre: prepagados', 'cuadre: cada cuenta hasta el fin del mes',
                            'cuadre: el otro lado de cada casado'];
  v_solos   text[] := '{}';
  v_conoce  text[] := array['v_banco_movimientos', 'v_banco_bandeja', 'v_banco_saldos', 'v_conciliacion',
                            'v_conciliacion_partidas', 'v_prestamos', 'v_prepagados'];
  v_tablas  text[] := array['banco_historial', 'banco_descriptores', 'archivos_banco', 'movimientos_banco', 'movimientos_banco_ids',
                            'banco_casados', 'banco_casado_lineas', 'conciliaciones', 'conciliacion_partidas', 'prestamos',
                            'prestamo_cuotas', 'prepagados', 'prepagados_amortizaciones', 'banco_cuentas_personales',
                            'banco_pagadores'];
  v_vistas  text[] := array['v_papel_fases', 'v_banco_movimientos', 'v_banco_bandeja', 'v_banco_saldos', 'v_conciliacion',
                            'v_conciliacion_partidas', 'v_prestamos', 'v_prepagados'];
  -- lo que conta.js llama (el resto, sin grant a la API). (13-nov-2026, Fase
  -- 11b: y, al final, fn_banco_papel_nomina(), que no la llama conta.js sino
  -- v_papel_fases —security_invoker: la ejecuta quien lee la vista—: 9.1.
  -- 14-nov-2026, Fase 11c: y fn_banco_dice_nomina(text,text), que la llama
  -- la nómina —c15, con los permisos de quien llama—: ¿el movimiento nombra
  -- la nómina como palabra entera? Un solo sitio para el banco y la nómina.
  -- 14-dic-2026, C-F33: y las dos de quién paga por un cliente, que llama
  -- conta.js con sus permisos, y fn_banco_pagador_de, que solo mira un texto.)
  v_app     text[] := array['fn_banco_importar_ofx(text,text,text)', 'fn_banco_importar_filas(jsonb)', 'fn_banco_casar(uuid)',
                            'fn_banco_casar_todo(text,date)', 'fn_banco_casar_con(uuid,jsonb,text)',
                            'fn_banco_cobrar(uuid,jsonb,text)', 'fn_banco_pagar_proveedor(uuid,uuid,jsonb)',
                            'fn_banco_transferencia(uuid,text,text)', 'fn_banco_clasificar(uuid,jsonb,text)',
                            'fn_banco_ignorar(uuid,text)', 'fn_banco_duplicado(uuid,boolean,text)',
                            'fn_banco_devolver(uuid,uuid,text)', 'fn_banco_descasar(uuid,text)', 'fn_conciliar(text,date,text)',
                            'fn_conciliacion_partida(uuid,text,text)', 'fn_conciliacion_confirmar(uuid)',
                            'fn_conciliacion_reabrir(uuid,text)', 'fn_conciliacion_apertura(text,text,jsonb,text)',
                            'fn_prestamo_cuota(uuid,uuid,date,text,text,text,text)', 'fn_prepagados_amortizar(text)',
                            'fn_banco_control(text,text[])', 'fn_banco_papel_nomina()', 'fn_banco_dice_nomina(text,text)',
                            'fn_banco_pagador_alta(uuid,text,text)', 'fn_banco_pagador_baja(uuid,text)',
                            'fn_banco_pagador_de(text)'];
  v_hoy     boolean := p_periodo = 'hoy';
  v_pp      periodos;
  v_pid     text;
  v_desde   date;
  v_hasta   date;
  v_corte   date;
  v_pedidas text[];
  v_x       text;
  i         int;
  v_n       bigint;
  v_e       bigint;
  v_err     text;
  v_malos   text[];
  v_prot    text[] := '{}';
  v_hsel    text;
  v_hcal    text;
  v_hue     text[];
  v_simples text;
  v_compues text;
  v_a       numeric;
  v_b       numeric;
  v_cnt     bigint;
  v_c2sel   text;
  v_c2ok    oid[] := '{}';
  v_c4sel   text;
  v_c4ok    oid[] := '{}';
  v_rel     oid[];
  v_fn_c6   oid[];
  v_lee     oid[];
  v_nuevas  oid[];
  v_fnn     text;
  v_rx_c    text;
  v_rx_k    text;
  v_rx_s    text;
  v_rx_f    text;
  v_rx_pre  text;
  v_vuelta  int;
  v_ajeno   text[] := '{}';
  v_si      numeric;
  v_apl     numeric;
  v_apcta   text;
  v_hay_ap  boolean;
begin
  -- (Solo es_dueno(), como el de c4: desde el SQL Editor el usuario no es
  -- authenticated.)
  if current_user in ('authenticated', 'anon') and not coalesce(es_dueno(), false) then
    raise exception using errcode = '42501', message = 'El banco lo ve solo Edgar (el dueño).';
  end if;
  v_corte := coalesce((select max(p.hasta) + 1 from periodos p where p.tipo = 'apertura'), date '2026-10-01');
  if v_hoy then
    v_hasta := fn_fecha_miami(now());
    v_desde := date_trunc('month', v_hasta::timestamp)::date;
    v_pid := 'hoy';
  else
    select * into v_pp from periodos pp where pp.periodo = p_periodo;
    if not found then
      raise exception using errcode = '22023',
        message = format('No existe el período %s (un mes como ''2026-10'', la apertura, un año, o ''hoy'').', coalesce(p_periodo, '(nulo)'));
    end if;
    v_desde := v_pp.desde; v_hasta := v_pp.hasta; v_pid := v_pp.periodo;
  end if;

  -- 0. Lo que se pide: lo que no conoce, un nulo o una lista vacía, una
  -- fila en false cada uno (nunca un silencio que se lea como «todo bien»).
  if p_vistas is not null and cardinality(p_vistas) = 0 then
    orden := 0; vista := '(ninguna)'; filas := null; esperadas := null; ok := false;
    detalle := 'p_vistas llegó vacía: no se controla nada, y así no se pinta. Pide las vistas de la pantalla, o nulo para todas.';
    return next;
  end if;
  for v_x in select distinct x.v from unnest(coalesce(p_vistas, '{}'::text[])) as x(v)
              where x.v is null or not (x.v = any (v_conoce) or x.v = any (v_cuadres)) loop
    orden := 0; vista := coalesce(v_x, '(nula)'); filas := null; esperadas := null; ok := false;
    detalle := format('La vista «%s» no la conoce el control del banco (¿un error de dedo?): no se pinta. Las que conoce: %s '
                      '(y cada cuadre, por su nombre).',
                      coalesce(v_x, 'nula'), array_to_string(v_conoce, ', '));
    return next;
  end loop;
  v_pedidas := case when p_vistas is null then v_conoce
                    else array(select distinct x.v from unnest(p_vistas) as x(v) where x.v = any (v_conoce)) end;
  v_solos := case when p_vistas is null then '{}'::text[]
                  else array(select distinct x.v from unnest(p_vistas) as x(v) where x.v = any (v_cuadres)) end;

  -- 1. Cada vista pedida: lo que devuelve (como la lee la app) contra lo
  -- que dicen las tablas.
  for i in 1 .. cardinality(v_conoce) loop
    v_x := v_conoce[i];
    continue when not (v_x = any (v_pedidas));
    v_err := null; v_n := null;
    begin
      execute case v_x
                when 'v_banco_movimientos' then 'select count(*) from public.v_banco_movimientos where fecha between $1 and $2'
                when 'v_banco_bandeja' then 'select count(*) from public.v_banco_bandeja where fecha <= $2'
                when 'v_banco_saldos' then 'select count(*) from public.v_banco_saldos'
                when 'v_conciliacion' then 'select count(*) from public.v_conciliacion where fecha_corte between $1 and $2'
                when 'v_conciliacion_partidas' then 'select count(*) from public.v_conciliacion_partidas where fecha_corte between $1 and $2'
                when 'v_prestamos' then 'select count(*) from public.v_prestamos'
                when 'v_prepagados' then 'select count(*) from public.v_prepagados' end
        into v_n using v_desde, v_hasta;
    exception when others then
      v_err := sqlerrm;
    end;
    v_e := case v_x
      when 'v_banco_movimientos' then (select count(*) from movimientos_banco m where m.fecha between v_desde and v_hasta)
      when 'v_banco_bandeja' then (select count(*) from movimientos_banco m
                                    where (m.estado = 'pendiente' or m.propuesta->>'motivo' = 'llego_su_ticket'
                                           -- (ronda 4: lo casado que el banco quitó)
                                           or (m.estado in ('casado', 'en_transito')
                                               and m.id in (select i.movimiento_id from movimientos_banco_ids i
                                                             where i.id_externo like 'quitada:%')))
                                      and m.fecha <= v_hasta)
      when 'v_banco_saldos' then
        (select count(*) from cuentas c
          where c.imputable
            and c.codigo <> coalesce((select mp.cuenta from mapeo_metodo_pago mp where mp.forma = 'efectivo' and mp.cuenta is not null
                                       order by mp.confirmado_el desc nulls last limit 1), '1050')
            and (   (left(c.codigo, 2) = '10' and c.tipo = 'activo' and c.saldo_normal = 'debe' and c.regla_obra = 'prohibida')
                 or (c.tipo = 'pasivo' and c.saldo_normal = 'haber' and exists (select 1 from tarjetas t where t.cuenta = c.codigo)))
            and (c.activa or exists (select 1 from movimientos_banco m where m.cuenta = c.codigo)))
      when 'v_conciliacion' then (select count(*) from conciliaciones c where c.fecha_corte between v_desde and v_hasta)
      when 'v_conciliacion_partidas' then
        (select count(*) from conciliacion_partidas p join conciliaciones c on c.id = p.conciliacion_id
          where c.fecha_corte between v_desde and v_hasta)
        + (select count(*) from conciliaciones c
             join movimientos_banco m
               on m.cuenta = c.cuenta and m.estado in ('casado', 'en_transito') and m.fecha <= c.fecha_corte
              and m.fecha > coalesce((select max(c2.fecha_corte) from conciliaciones c2
                                       where c2.cuenta = c.cuenta and c2.fecha_corte < c.fecha_corte and c2.estado = 'confirmada'),
                                     v_corte - 1)
            where c.tipo = 'normal' and c.fecha_corte between v_desde and v_hasta)
      when 'v_prestamos' then (select count(*) from prestamos)
      when 'v_prepagados' then (select count(*) from prepagados) end;
    orden := i; vista := v_x; filas := v_n; esperadas := v_e;
    ok := v_err is null and v_n = v_e;
    detalle := case when v_err is not null then format('La vista %s falló (%s): no se pinta.', v_x, v_err)
                    when v_n <> v_e then format('La vista %s devolvió %s filas para %s y las tablas del banco dicen %s: esperaba %s. '
                                                'No se pinta.', v_x, v_n, v_pid, v_e, v_e) end;
    return next;
  end loop;

  -- 2. Los cuadres de lo pedido (su grupo de vistas, o el cuadre solo).
  if v_pedidas && array['v_banco_movimientos', 'v_banco_bandeja'] or 'cuadre: un movimiento, un casado' = any (v_solos) then
    -- un movimiento, un casado
    select coalesce(array_agg(s.x), '{}') into v_malos
      from (select format('el movimiento %s (%s %s %s) está %s sin su casado vivo', m.id, m.cuenta, m.fecha, m.monto, m.estado) as x
              from movimientos_banco m
             where m.estado in ('casado', 'en_transito')
               and not exists (select 1 from banco_casados c where c.id = m.casado_id and c.movimiento_id = m.id and c.deshecho_el is null)
            union all
            select format('el casado %s está vivo y su movimiento %s no lo nombra', c.id, c.movimiento_id)
              from banco_casados c join movimientos_banco m on m.id = c.movimiento_id
             where c.deshecho_el is null and m.casado_id is distinct from c.id
            union all
            -- (ronda 4) lo casado que el banco borró (CORRECTACTION DELETE) o
            -- Plaid quitó: no fue, y lo que casó sigue en el libro hasta que
            -- Edgar lo des-case (la bandeja lo dice, con su botón)
            select format('el movimiento %s (%s %s %s «%s») está %s y %s lo quitó (%s «%s»): no fue. Des-cásalo (fn_banco_descasar, con '
                          'su motivo): queda ignorado', m.id, m.cuenta, m.fecha, m.monto, coalesce(m.descripcion, ''), m.estado,
                          case when a.formato = 'plaid' then 'Plaid' else 'el banco' end,
                          case when a.formato = 'plaid' then 'su lote' else 'su archivo' end, coalesce(a.nombre, a.id::text))
              from movimientos_banco_ids i
              join movimientos_banco m on m.id = i.movimiento_id
              join archivos_banco a on a.id = i.archivo_id
             where i.id_externo like 'quitada:%' and m.estado in ('casado', 'en_transito')
            union all
            -- (las sumas de todos los casados de una pasada, no una consulta
            -- por casado: con un año de banco, este cuadre tardaba 0,15 s)
            select format('el movimiento %s (%s %s) casa con líneas que suman %s%s', m.id, m.fecha, m.monto, coalesce(s.suma, 0),
                          case when s.c1 is distinct from m.cuenta or s.c2 is distinct from m.cuenta
                               then ' y no son todas de su cuenta' else '' end)
              from movimientos_banco m
              join banco_casados c on c.id = m.casado_id and c.deshecho_el is null and c.clase <> 'apertura'
              left join (select l.casado_id, sum(al.monto) as suma, min(al.cuenta) as c1, max(al.cuenta) as c2
                           from banco_casado_lineas l
                           join asiento_lineas al on al.asiento_id = l.asiento_id and al.orden = l.orden
                          where l.vigente
                          group by l.casado_id) s on s.casado_id = c.id
             where coalesce(s.suma, 0) <> m.monto or s.c1 is distinct from m.cuenta or s.c2 is distinct from m.cuenta
            union all
            select case when cc.id is not null
                        then format('el movimiento %s (%s %s) casa con el asiento %s, que se reversó, dentro de la conciliación '
                                    'confirmada de %s al %s: reábrela (fn_conciliacion_reabrir, con su motivo) y casa otra vez '
                                    '(fn_banco_casar_todo)', m.id, m.fecha, m.monto, a.numero, cc.cuenta, cc.fecha_corte)
                        when a.reversible
                        then format('el movimiento %s (%s %s) casa con el asiento %s, un devengo que el libro reversa solo el día 1 '
                                    '(reversible): no lo explica. Corre «Casar» (fn_banco_casar_todo), que lo devuelve a la bandeja',
                                    m.id, m.fecha, m.monto, a.numero)
                        else format('el movimiento %s (%s %s) casa con el asiento %s, que se reversó: corre «Casar» '
                                    '(fn_banco_casar_todo), que lo pone con el asiento que lo sustituye o lo devuelve a la bandeja',
                                    m.id, m.fecha, m.monto, a.numero) end
              -- (primero los asientos reversados o reversibles, que son pocos,
              -- y después sus líneas casadas: no cada línea casada del año)
              from (select a0.id, a0.numero, a0.reversible from asientos a0
                     where a0.reversible
                        or a0.id in (select r.reversa_a from asientos r
                                      where r.reversa_a is not null and r.camino in ('reverso', 'reverso_automatico'))) a
              join banco_casado_lineas l on l.asiento_id = a.id and l.vigente
              join banco_casados c on c.id = l.casado_id and c.deshecho_el is null
              join movimientos_banco m on m.id = c.movimiento_id
              left join lateral (select x.id, x.cuenta, x.fecha_corte from conciliaciones x
                                  where x.cuenta = m.cuenta and x.estado = 'confirmada' and x.fecha_corte >= m.fecha
                                  order by x.fecha_corte limit 1) cc on true
            limit 20) s;
    orden := 51; vista := 'cuadre: un movimiento, un casado'; filas := null; esperadas := null;
    ok := cardinality(v_malos) = 0;
    detalle := case when not ok then array_to_string(v_malos, '; ') end;
    return next;
  end if;

  if v_pedidas && array['v_banco_movimientos', 'v_banco_bandeja'] or 'cuadre: depósitos nunca a ingreso' = any (v_solos) then
    -- depósitos nunca a ingreso (ni a otros ingresos sin su motivo: los
    -- intereses del banco, a su cuenta, cuando el banco dice que lo son);
    -- ni, sin su motivo, a otra cuenta cuando la bandeja proponía su COBRO
    -- (una factura que lo explica, entera o una parte: antes el pago
    -- parcial de un cliente se clasificaba contra el costo de su obra, la
    -- factura seguía entera por cobrar y este cuadre, en verde)
    select coalesce(array_agg(s.x), '{}') into v_malos
      from (select case when c.tipo in ('ingreso', 'otro_ingreso')
                        then format('el asiento %s (movimiento %s, un depósito de %s) lleva %s a %s, una cuenta de %s%s', a.numero,
                                    m.id, m.monto, l.monto, l.cuenta,
                                    case when c.tipo = 'ingreso' then 'ingreso' else 'otros ingresos' end,
                                    case when c.tipo = 'otro_ingreso' then ' sin su motivo escrito' else '' end)
                        else format('el asiento %s (movimiento %s, un depósito de %s) lleva %s a %s (%s) sin su motivo escrito, '
                                    'cuando la bandeja proponía su cobro (%s): la factura sigue por cobrar y el dinero del cliente '
                                    'entra dos veces. Des-cásalo y regístralo con su factura (fn_banco_cobrar)', a.numero, m.id, m.monto,
                                    l.monto, l.cuenta, c.nombre, a.procedencia->>'propuesta') end as x
              from asientos a
              join movimientos_banco m on a.origen_tabla = 'movimientos_banco' and m.id::text = a.origen_id
              join asiento_lineas l on l.asiento_id = a.id
              join cuentas c on c.codigo = l.cuenta
             where m.monto > 0 and a.camino not in ('reverso', 'reverso_automatico')
               and not exists (select 1 from asientos r where r.reversa_a = a.id and r.camino in ('reverso', 'reverso_automatico'))
               and (c.tipo = 'ingreso'
                    or (c.tipo = 'otro_ingreso' and coalesce(btrim(a.procedencia->>'motivo_edgar'), '') = ''
                        and not (l.cuenta = coalesce((select d.cuenta from banco_descriptores d where d.clave = 'interes'), '4910')
                                 and (m.tipo_banco = 'INT'
                                      or coalesce(m.desc_norm ~* (select d.patron from banco_descriptores d where d.clave = 'interes'),
                                                  false))))
                    or (a.procedencia->>'propuesta' in ('deposito_cobro', 'deposito_cobros', 'deposito_otro_cobro', 'deposito_sin_cobro',
                                                        'deposito_parcial')
                        and a.procedencia->>'funcion' = 'fn_banco_clasificar'
                        and coalesce(btrim(a.procedencia->>'motivo_edgar'), '') = '' and l.cuenta <> m.cuenta
                        -- (ronda 4b: salvo el dinero que el banco dice que llega de
                        -- una cuenta personal de Edgar dada de alta, entero al
                        -- patrimonio del accionista: fn_banco_clasificar lo deja así)
                        and not (a.procedencia ? 'cuenta_personal'
                                 and not exists (select 1 from asiento_lineas l2 join cuentas c2 on c2.codigo = l2.cuenta
                                                  where l2.asiento_id = a.id and l2.cuenta <> m.cuenta
                                                    and not (c2.tipo = 'capital'
                                                             or coalesce(c2.etiqueta_fiscal, '') in ('accionista', 'distribucion'))))))
            union all
            -- (ronda 4) el depósito clasificado sin su motivo escrito que HOY
            -- explica un cobro anotado sin su depósito, o una factura abierta
            -- por ese monto en su ventana (la regla de la propuesta, escrita
            -- aquí: la app no ejecuta las funciones internas). Antes solo se
            -- miraba lo que decía la propuesta guardada, y el que nunca pasó
            -- por «Casar» salía en verde
            select format('el asiento %s (movimiento %s, un depósito de %s del %s) lo lleva a %s sin su motivo escrito, y lo explica %s: '
                          'el dinero del cliente entra dos veces. Des-cásalo y regístralo con su cobro (fn_banco_casar_con o '
                          'fn_banco_cobrar)', a.numero, m.id, m.monto, m.fecha,
                          (select string_agg(distinct l.cuenta, ', ') from asiento_lineas l where l.asiento_id = a.id and l.cuenta <> m.cuenta),
                          x.que)
              from asientos a
              join movimientos_banco m on a.origen_tabla = 'movimientos_banco' and m.id::text = a.origen_id
              cross join lateral (
                select coalesce(
                         (select format('el cobro del %s por %s (anotado, sin su depósito)', cb.fecha, cb.monto)
                            from cobros cb
                           where cb.estado = 'vigente' and cb.movimiento_id is null and cb.cuenta = m.cuenta and cb.monto = m.monto
                             and cb.fecha between m.fecha - 30 and m.fecha + 3
                           limit 1),
                         (select format('la factura #%s (%s), abierta por %s', f.num, f.proyecto_id, ab.s1 + ab.s2)
                            from facturas f
                            cross join lateral (
                              select coalesce(sum(lf.monto) filter (where lf.cuenta = (select pc.cuenta from puente_cuentas pc
                                                                                         where pc.rol = 'cxc')), 0) as s1,
                                     coalesce(sum(lf.monto) filter (where lf.cuenta = (select pc.cuenta from puente_cuentas pc
                                                                                         where pc.rol = 'retencion_cxc')), 0) as s2
                                from asiento_lineas lf
                               where lf.partida_tabla = 'facturas' and lf.partida_id = f.id::text) ab
                           where f.fecha <= m.fecha + 3 and f.monto >= m.monto and coalesce(f.estado, '') <> 'anulada'
                             and m.monto in (ab.s1, ab.s2, ab.s1 + ab.s2)
                           limit 1)) as que) x
             where m.monto > 0 and a.camino not in ('reverso', 'reverso_automatico')
               and a.procedencia->>'funcion' = 'fn_banco_clasificar'
               and coalesce(btrim(a.procedencia->>'motivo_edgar'), '') = ''
               and not exists (select 1 from asientos r where r.reversa_a = a.id and r.camino in ('reverso', 'reverso_automatico'))
               and x.que is not null
               -- (ronda 4b: en un banco —un abono en una tarjeta no es el cobro de
               -- un cliente—, y salvo el dinero de una cuenta personal de Edgar
               -- dada de alta, entero al patrimonio del accionista; la misma
               -- regla que fn_banco_deposito_explicado y fn_banco_clasificar)
               and left(m.cuenta, 2) = '10'
               and not (a.procedencia ? 'cuenta_personal'
                        and not exists (select 1 from asiento_lineas l2 join cuentas c2 on c2.codigo = l2.cuenta
                                         where l2.asiento_id = a.id and l2.cuenta <> m.cuenta
                                           and not (c2.tipo = 'capital' or coalesce(c2.etiqueta_fiscal, '') in ('accionista', 'distribucion'))))
            union all
            -- (ronda 4) la COMISIÓN de un cobro con tarjeta (el asiento que va
            -- junto a su cobro: Dr la cuenta de los cargos del banco / Cr el
            -- banco) por encima de lo que se queda un procesador (3.5 % más
            -- 0.30 de cada factura del cobro), o en un depósito que no nombra
            -- a ningún procesador, sin su motivo escrito: el cliente pagó
            -- menos y la factura quedó cobrada entera
            select format('el asiento %s (movimiento %s, un depósito de %s) lleva %s de comisión del cobro con tarjeta, %s, sin su motivo '
                          'escrito: ¿un pago parcial? Des-cásalo y regístralo por lo que pagó el cliente', a.numero, m.id, m.monto, k.com,
                          case when k.com > coalesce(k.tope, 0)
                               then format('más que lo que se queda un procesador (%s)', coalesce(k.tope, 0))
                               else 'y el banco no nombra a ningún procesador de tarjetas' end)
              from asientos a
              join movimientos_banco m on a.origen_tabla = 'movimientos_banco' and m.id::text = a.origen_id
              cross join lateral (
                select coalesce((select sum(l.monto) from asiento_lineas l where l.asiento_id = a.id and l.monto > 0), 0) as com,
                       coalesce((a.procedencia->>'tope')::numeric,
                                (select sum(round(0.035 * x.monto + 0.30, 2)) from aplicaciones_cobro x
                                  where x.cobro_id::text = a.procedencia->>'cobro')) as tope) k
             where a.procedencia->>'anexo' = 'comision' and a.camino not in ('reverso', 'reverso_automatico')
               and not exists (select 1 from asientos r where r.reversa_a = a.id and r.camino in ('reverso', 'reverso_automatico'))
               and coalesce(btrim(a.procedencia->>'motivo_edgar'), '') = ''
               and (k.com > coalesce(k.tope, 0) or a.procedencia->>'procesador' = 'false')
            limit 20) s;
    orden := 52; vista := 'cuadre: depósitos nunca a ingreso'; filas := null; esperadas := null;
    ok := cardinality(v_malos) = 0;
    detalle := case when not ok then array_to_string(v_malos, '; ') || '. El ingreso lo pone la factura; el depósito es su cobro.' end;
    return next;
  end if;

  if v_pedidas && array['v_banco_movimientos', 'v_banco_bandeja'] or 'cuadre: archivos intactos' = any (v_solos) then
    -- archivos intactos
    select coalesce(array_agg(s.x), '{}') into v_malos
      from (select format('el archivo %s de %s (%s) %s', coalesce(a.nombre, a.id::text), a.cuenta, a.importado_el::date,
                          case when encode(sha256(convert_to(a.texto, 'UTF8')), 'hex') <> a.sha256
                               then 'ya no es el que entró: su texto no da su sha256'
                               when x.n <> a.filas_nuevas
                               then format('dice %s movimientos nuevos y tiene %s', a.filas_nuevas, x.n)
                               -- (ronda 4: y cuántos entraron marcados «posible
                               -- duplicado»: una marca borrada por fuera dejaba que
                               -- una regla fija casara dos veces el mismo cargo)
                               else format('dice %s posibles duplicados y tiene %s marcados (una marca se borró por fuera, con las '
                                           'guardas apagadas)', a.duplicados_posibles, x.d) end) as x
              from archivos_banco a
              cross join lateral (select count(*) as n, count(m.posible_duplicado_de) as d
                                    from movimientos_banco m where m.archivo_id = a.id) x
             where encode(sha256(convert_to(a.texto, 'UTF8')), 'hex') <> a.sha256 or x.n <> a.filas_nuevas
                or x.d <> a.duplicados_posibles
            union all
            -- (ronda 4) la descripción NORMALIZADA de cada movimiento del
            -- período (la que leen R3, R7, la llave y los duplicados) es la de
            -- su descripción (fn_banco_norm, escrita aquí: la app no ejecuta
            -- las funciones internas). Fuera del sello: cambiada con las
            -- guardas apagadas, R3 casaba solo un pago a un proveedor como el
            -- de la tarjeta, sin rastro y en verde
            select format('el movimiento %s (%s %s %s «%s») tiene la descripción normalizada «%s», que no es la de su descripción (se '
                          'cambió por fuera de las funciones del banco, con las guardas apagadas: lo leen las reglas automáticas)',
                          m.id, m.cuenta, m.fecha, m.monto, coalesce(m.descripcion, ''), m.desc_norm)
              from movimientos_banco m
             where m.fecha between v_desde and v_hasta
               and m.desc_norm is distinct from coalesce(btrim(regexp_replace(upper(coalesce(coalesce(m.descripcion, m.memo), '')),
                                                                              '[^[:alnum:]#&]+', ' ', 'g')), '')
            union all
            -- (ronda 4) cada descriptor (lo que reconocen las reglas
            -- automáticas) es el de su último cambio en banco_historial: uno
            -- cambiado con las guardas apagadas no deja historial
            select format('el descriptor «%s» (%s → %s) no es el de su último cambio en banco_historial (%s): se cambió por fuera de '
                          'fn_banco_descriptor, con las guardas apagadas. Vuelve a ponerlo con fn_banco_descriptor (queda el rastro)',
                          d.clave, d.patron, coalesce(d.cuenta, 'sin cuenta'),
                          coalesce(format('«%s» → %s', h.despues->>'patron', coalesce(h.despues->>'cuenta', 'sin cuenta')), 'no tiene'))
              from banco_descriptores d
              left join lateral (select x.despues from banco_historial x
                                  where x.tabla = 'banco_descriptores' and x.clave = d.clave
                                  order by x.cambiado_el desc limit 1) h on true
             where h.despues is null or (h.despues->>'patron') is distinct from d.patron
                or (h.despues->>'cuenta') is distinct from d.cuenta
            union all
            -- (ronda 4b) y cada cuenta personal de Edgar dada de alta (lo que
            -- deja entrar dinero al patrimonio del accionista sin motivo) es
            -- la de su último cambio en banco_historial; y la que el
            -- historial tiene y ya no está, se borró por fuera
            select format('la cuenta personal ····%s («%s», %s) no es la de su último cambio en banco_historial (%s): se cambió por '
                          'fuera de fn_banco_cuenta_personal, con las guardas apagadas. Vuelve a ponerla con fn_banco_cuenta_personal '
                          '(queda el rastro)', p.ultimos4, p.nombre, case when p.activa then 'activa' else 'de baja' end,
                          coalesce(format('«%s», %s', h.despues->>'nombre',
                                          case when (h.despues->>'activa')::boolean then 'activa' else 'de baja' end), 'no tiene'))
              from banco_cuentas_personales p
              left join lateral (select x.despues from banco_historial x
                                  where x.tabla = 'banco_cuentas_personales' and x.clave = p.ultimos4
                                  order by x.cambiado_el desc limit 1) h on true
             where h.despues is null or (h.despues->>'nombre') is distinct from p.nombre
                or (h.despues->>'activa')::boolean is distinct from p.activa
            union all
            select format('la cuenta personal ····%s está en banco_historial y ya no está en banco_cuentas_personales: se borró por '
                          'fuera de las funciones del banco, con las guardas apagadas', h.clave)
              from (select distinct on (x.clave) x.clave, x.despues
                      from banco_historial x
                     where x.tabla = 'banco_cuentas_personales'
                     order by x.clave, x.cambiado_el desc) h
             where not exists (select 1 from banco_cuentas_personales p where p.ultimos4 = h.clave)
            union all
            -- el sello de cada movimiento del período (la fórmula de
            -- fn_banco_sello): lo que dijo el banco, sin tocar
            select format('el movimiento %s (%s %s %s «%s») ya no es lo que dijo el banco: %s', m.id, m.cuenta, m.fecha, m.monto,
                          coalesce(m.descripcion, ''),
                          case when m.sello is null then 'no tiene su sello'
                               else 'su sello no da (se cambió por fuera de las funciones del banco, con las guardas apagadas)' end)
              from movimientos_banco m
              left join archivos_banco a on a.id = m.archivo_id
             where m.fecha between v_desde and v_hasta
               and m.sello is distinct from md5(array_to_string(array[m.cuenta, m.ultimos4, to_char(m.fecha, 'YYYY-MM-DD'),
                                                                     to_char(m.fecha_transaccion, 'YYYY-MM-DD'), m.monto::text,
                                                                     m.tipo_banco, m.cheque, m.descripcion, m.memo, m.origen,
                                                                     m.id_externo, m.llave, m.archivo_id::text, m.fila::text,
                                                                     a.sha256], '|', '∅'))
            union all
            -- y cada asiento que puso el banco en el período con su PAPEL (el
            -- movimiento, la nómina del proveedor anterior, la cuota, el mes
            -- de prepagados): el libro no se borra, y su papel tampoco. Si
            -- falta, alguien lo borró por fuera (con las guardas apagadas),
            -- quizá con su archivo entero: antes nada lo veía y el asiento se
            -- quedaba en el libro sin nada que lo explicara
            select format('el asiento %s (%s, %s) lo puso el banco y su papel ya no está (%s %s): se borró por fuera de las funciones '
                          'del banco, con las guardas apagadas. El libro no se toca: se restaura el papel (y su archivo) desde el '
                          'respaldo', a.numero, a.fecha_contable, a.origen_tabla, a.origen_tabla, a.origen_id)
              from asientos a
             where a.origen_tabla in ('movimientos_banco', 'nomina_proveedor', 'prestamo_cuotas', 'prepagados')
               and a.fecha_contable between v_desde and v_hasta
               and case a.origen_tabla
                     when 'prestamo_cuotas' then not exists (select 1 from prestamo_cuotas q where q.id::text = a.origen_id)
                     when 'prepagados' then not exists (select 1 from prepagados_amortizaciones pa
                                                         where pa.periodo = split_part(a.origen_id, '|', 1))
                     else not exists (select 1 from movimientos_banco m where m.id::text = a.origen_id) end
            limit 20) s;
    orden := 53; vista := 'cuadre: archivos intactos'; filas := null; esperadas := null;
    ok := cardinality(v_malos) = 0;
    detalle := case when not ok then array_to_string(v_malos, '; ') end;
    return next;
  end if;

  if v_pedidas && array['v_banco_movimientos', 'v_banco_bandeja'] or 'cuadre: ningún ticket después de clasificar' = any (v_solos) then
    -- el ticket que llegó después de clasificar su cargo (el gasto dos
    -- veces): la misma regla que fn_banco_tickets_llegados, escrita aquí;
    -- también el de OTRO total del comercio que el banco nombra (el ticket
    -- leído sin el tax: antes solo el mismo monto, y el cargo clasificado
    -- con su ticket de otro total libre dejaba el gasto dos veces en verde).
    -- (Los cargos clasificados, una vez; las líneas LIBRES de sus cuentas,
    -- que son pocas; de ellas, las de un recibo en sus días, buscando su
    -- asiento una por una; y los dos casos contra esas. Al revés, cada
    -- línea de los recibos se juntaba con cada cargo clasificado de dos
    -- meses, y con un año de banco este control pasaba de los 8 s de la
    -- API.)
    with cl as materialized (
           select m.id, m.cuenta, m.fecha, m.monto, m.fecha_transaccion, m.descripcion, m.desc_norm, m.propuesta,
                  -- (el primer día en que pudo ser la compra)
                  case when m.fecha_transaccion is not null then least(m.fecha_transaccion, m.fecha) - 3 else m.fecha - 7 end as desde
             from movimientos_banco m
            where m.estado = 'casado' and m.casado_clase = 'clasificado' and m.fecha >= v_corte and m.fecha <= v_hasta),
         lib as materialized (
           select l.asiento_id, l.orden, l.cuenta, l.monto
             from asiento_lineas l
            where exists (select 1 from cl)
              and l.cuenta = any ((select array_agg(distinct cl.cuenta) from cl)::text[])
              and not exists (select 1 from banco_casado_lineas bl
                               where bl.asiento_id = l.asiento_id and bl.orden = l.orden and bl.vigente)),
         lr as materialized (
           select l.asiento_id, l.orden, l.cuenta, l.monto, a.origen_id, a.numero, f.fdoc,
                  -- (las palabras del comercio del ticket: fn_banco_comercio,
                  -- escrito aquí; la app no llama a las funciones internas.
                  -- Su recibo se lee solo para las líneas libres)
                  coalesce((select array_agg(w.w)
                              from recibos r,
                                   regexp_split_to_table(btrim(regexp_replace(upper(coalesce(r.proveedor, '')), '[^[:alnum:]#&]+', ' ',
                                                                              'g')), ' ') as w(w)
                             where r.id = (case when a.origen_id ~ '^-?[0-9]{1,18}$' then a.origen_id::bigint end)
                               and length(w.w) >= 4
                               and w.w not in ('THE', 'INC', 'LLC', 'CORP', 'STORE', 'SUPPLY', 'COMPANY', 'SERVICES')),
                           '{}'::text[]) as pal
             from lib l
             cross join lateral (select a.* from asientos a where a.id = l.asiento_id offset 0) a
             cross join lateral (select coalesce(case when a.procedencia->>'fecha_documento' ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
                                                      then (a.procedencia->>'fecha_documento')::date end, a.fecha_contable) as fdoc) f
            where a.origen_tabla = 'recibos' and a.fecha_contable >= v_corte
              and f.fdoc between (select min(cl.desde) from cl) and (select max(cl.fecha) + 3 from cl)
              and a.camino not in ('reverso', 'reverso_automatico') and not a.reversible
              and not exists (select 1 from asientos x where x.reversa_a = a.id and x.camino in ('reverso', 'reverso_automatico'))),
         -- (Ronda 4: el ticket REPARTIDO entre obras —la misma foto en dos o
         -- más recibos— cuyas partes suman el cargo; sus partes no se dicen
         -- como «otro total»)
         lg as materialized (
           select l.asiento_id, l.orden, l.cuenta, l.monto, l.fdoc, btrim(rc.ruta) as ruta, rc.id as rid
             from lr l
             join recibos rc on rc.id = (case when l.origen_id ~ '^-?[0-9]{1,18}$' then l.origen_id::bigint end)
            where nullif(btrim(rc.ruta), '') is not null),
         grp as (
           select g.cuenta, g.ruta, sum(g.monto) as total, min(g.fdoc) as f1, max(g.fdoc) as f2,
                  string_agg(g.rid::text, ', ' order by g.rid) as refs
             from lg g
            group by g.cuenta, g.ruta
           having count(*) >= 2),
         gm as (
           select m.id, m.cuenta, m.fecha, m.monto, m.descripcion, g.refs
             from cl m
             join grp g on g.cuenta = m.cuenta and g.total = m.monto and g.f1 >= m.desde and g.f2 <= m.fecha + 3
            where not exists (select 1 from lg x
                               where x.cuenta = g.cuenta and x.ruta = g.ruta
                                 and coalesce(m.propuesta->'descartados', '[]'::jsonb) ? (x.asiento_id::text || ':' || x.orden)))
    select coalesce(array_agg(s.x), '{}') into v_malos
      from ((select format('el cargo %s (%s %s %s «%s») se clasificó y después entró su ticket (el recibo %s, %s del %s): el gasto '
                          'está dos veces. Cámbialo por el ticket (fn_banco_casar_con) o di que es otra compra '
                          '(fn_banco_duplicado, false, con su motivo)', m.id, m.cuenta, m.fecha, m.monto, coalesce(m.descripcion, ''),
                          l.origen_id, l.numero, l.fdoc) as x
              from cl m
              join lr l on l.cuenta = m.cuenta and l.monto = m.monto
             where l.fdoc between m.desde and m.fecha + 3
               and not (coalesce(m.propuesta->'descartados', '[]'::jsonb) ? (l.asiento_id::text || ':' || l.orden)))
            union all
            (select format('el cargo %s (%s %s %s «%s») se clasificó y hay un ticket de ese comercio con OTRO total (el recibo %s, '
                           '%s del %s, por %s): ¿leído sin el tax? El gasto está dos veces. Corrige su total en la app (✎) y cámbialo '
                           'por la clasificación, o di que es otra compra (fn_banco_duplicado, false, con su motivo)', m.id, m.cuenta,
                           m.fecha, m.monto, coalesce(m.descripcion, ''), l.origen_id, l.numero, l.fdoc, l.monto)
               from lr l
               join cl m on m.cuenta = l.cuenta and m.fecha between l.fdoc - 3 and l.fdoc + 60
              where m.monto <> l.monto and sign(m.monto) = sign(l.monto)
                and l.pal && string_to_array(coalesce(m.desc_norm, ''), ' ')
                and l.fdoc between m.desde and m.fecha + 3
                and not (coalesce(m.propuesta->'descartados', '[]'::jsonb) ? (l.asiento_id::text || ':' || l.orden))
                and not exists (select 1 from gm g where g.id = m.id))
            union all
            (select format('el cargo %s (%s %s %s «%s») se clasificó y después entró su ticket repartido entre obras (la misma foto: '
                           'los recibos %s, que suman %s): el gasto está dos veces. Cámbialo por el ticket (fn_banco_casar_con con '
                           'las líneas de esos recibos; la bandeja lo ofrece) o di que es otra compra (fn_banco_duplicado, false, con '
                           'su motivo)', g.id, g.cuenta, g.fecha, g.monto, coalesce(g.descripcion, ''), g.refs, -g.monto)
               from gm g)
            limit 20) s;
    orden := 57; vista := 'cuadre: ningún ticket después de clasificar'; filas := null; esperadas := null;
    ok := cardinality(v_malos) = 0;
    detalle := case when not ok then array_to_string(v_malos, '; ') end;
    return next;
  end if;

  -- (Ronda 4d) EL CONTROL: EL OTRO LADO DE CADA CASADO. Ningún casado vivo,
  -- lo case quien lo case («Casar» con cualquiera de sus reglas, un botón de
  -- la bandeja —también uno de antes del último pegado—, fn_banco_casar_con,
  -- un asiento escrito a mano, el cobro que c3 registró con su movimiento,
  -- una partida de la apertura), cuyo lado del banco (EL CRITERIO: la cuenta
  -- que nombra, la personal de Edgar, a quién nombra, el emisor de la
  -- tarjeta que paga, el cheque, lo que dice su duplicado) y cuyo lado del
  -- libro (lo que hay enfrente en su asiento: otra cuenta propia, una deuda,
  -- el patrimonio del accionista, el cobro de un cliente, una partida de
  -- QuickBooks, otra cosa) se contradicen sin su motivo escrito: la regla
  -- de fn_banco_criterio, con lo coherente fuera (la personal dada de alta
  -- contra 2900, 3100, 3200 o 1130; un tercero contra su cobro; el
  -- prestamista contra su deuda). Antes cada camino frenaba lo suyo, y lo
  -- que se colaba por otro quedaba casado y en verde. Es una COPIA escrita
  -- de las funciones internas (la app no las ejecuta; ver arriba):
  -- fn_banco_verificar comprueba que cuenta lo mismo que la referencia
  -- (fn_banco_criterio_casados), y la conciliación de su mes no se confirma
  -- con uno así. filas: cuántos hay; esperadas: 0. (Solo pasa por la regla
  -- entera lo que PUEDE contradecirse —lo mismo que la referencia—, y las
  -- expresiones regulares van escritas tal cual —las de
  -- fn_banco_otra_cuenta, fn_banco_otra_tarjeta y las palabras de
  -- fn_banco_nombrado—: una consulta sin parámetros guarda su plan en la
  -- sesión. Con un año de banco, mirarlo todo y planearla en cada llamada
  -- costaba 0,2 s en cada pantalla; así, unos 80 ms. Cada paso, MATERIALIZED:
  -- planeada entera, como un solo árbol de joins, se llevaba 65 ms en
  -- planearse; así, 12.)
  if v_pedidas && array['v_banco_movimientos', 'v_banco_bandeja'] or 'cuadre: el otro lado de cada casado' = any (v_solos) then
    select count(*), coalesce((array_agg(z.x order by z.cuenta, z.fecha, z.id))[1:20], '{}')
      into v_cnt, v_malos
      from (
        with k as (
               select (select d.patron from banco_descriptores d where d.clave = 'transferencia') as p_tr,
                      (select d.patron from banco_descriptores d where d.clave = 'pago_tarjeta') as p_pt,
                      (select d.patron from banco_descriptores d where d.clave = 'pago_recibido') as p_pr,
                      coalesce((select mp.cuenta from mapeo_metodo_pago mp where mp.forma = 'efectivo' and mp.cuenta is not null
                                 order by mp.confirmado_el desc nulls last limit 1), '1050') as caja,
                      (select pc.cuenta from puente_cuentas pc where pc.rol = 'cxc') as cxc,
                      (select pc.cuenta from puente_cuentas pc where pc.rol = 'retencion_cxc') as ret,
                      -- (los 4 últimos de cualquier tarjeta activa, en una sola
                      -- expresión: el filtro de abajo, sin una consulta por fila)
                      (select '(^| )(' || string_agg(t.ultimos4, '|') || ')( |$)' from tarjetas t
                        where t.activa and t.ultimos4 ~ '^[0-9]{4}$') as rx_t),
             -- (las cuentas propias con estado de cuenta, y su tipo:
             -- fn_banco_es_propia y fn_banco_tipo_cuenta)
             pro as materialized (
               select c.codigo,
                      case when left(c.codigo, 2) = '10' and c.tipo = 'activo' and c.saldo_normal = 'debe' and c.regla_obra = 'prohibida'
                           then 'banco' else 'tarjeta' end as tipo
                 from cuentas c cross join k
                where (left(c.codigo, 2) = '10' and c.tipo = 'activo' and c.saldo_normal = 'debe' and c.regla_obra = 'prohibida'
                       and c.codigo <> k.caja)
                   or (left(c.codigo, 5) = '2100-' and c.tipo = 'pasivo' and c.saldo_normal = 'haber'
                       and exists (select 1 from tarjetas t where t.cuenta = c.codigo))),
             -- (y con las del patrimonio del accionista, las que hacen que un
             -- asiento PUEDA contradecir al banco: ver abajo)
             esp as materialized (
               select array(select p.codigo from pro p
                            union
                            select c.codigo from cuentas c
                             where c.tipo = 'capital' or c.etiqueta_fiscal in ('accionista', 'distribucion')) as e),
             -- (las tarjetas de crédito cuyos 4 últimos sueltos lee el pago
             -- desde el banco: las de la empresa y la personal en 2900)
             tcr as materialized (
               select t.ultimos4 from tarjetas t join cuentas c on c.codigo = t.cuenta
                where t.activa and t.ultimos4 ~ '^[0-9]{4}$'
                  and (left(t.cuenta, 5) = '2100-' or (c.tipo = 'pasivo' and c.etiqueta_fiscal = 'accionista'))),
             -- (las palabras del banco y de una transferencia entre cuentas, de
             -- fn_banco_nombrado: lo que queda es a quién nombra)
             pal(rx) as (
               values ('^(' || 'CHECK|CHK|CHEQUE|ACH|DEBIT|DEBITO|CREDIT|PAYMENT|PAYMENTS|PMT|PYMT|PMNT|ONLINE|BILL|BILLPAY|PAY|WEB|'
                       || 'PPD|CCD|TEL|IND|INDN|DES|ENTRY|DESCR|DESC|SEC|FROM|FOR|THE|DIRECT|DEP|DEPOSIT|EPAY|EPAYMENT|WIRE|'
                       || 'TRANSFER|XFER|OUTGOING|INCOMING|OUT|WITHDRAWAL|WITHDRAW|POS|PURCHASE|CARD|RECURRING|AUTOPAY|AUTO|'
                       || 'ELECTRONIC|ORIG|TRN|REF|CONF|CONFIRMATION|TRACE|EFT|ZELLE|NAME|DATE|EED|NUM|NUMBER|TRANSACTION|ITEM|'
                       || 'FEE|SERVICE|BANK|ORDER|MOBILE|EXTERNAL|INTERNAL|SENT|ACCOUNT|ACCT|SAVINGS|CHECKING|PAID|BUSINESS|'
                       || 'COMPANY|AND|TO|ID|CO|NO|NR|OF|ON|IN|AT|BY|DR|CR|AM|PM|XX|SAV|SAVING|MMA|MMK|DDA|BOOK|MONEY|MARKET|'
                       || 'SHARE|DRAFT|REALTIME|SCHEDULED|DOMESTIC|VIA|BANKING|REFERENCE|SAME|DAY' || ')$')),
             -- (los emisores que se conocen, en el orden de fn_banco_emisor;
             -- y los de las tarjetas de la empresa: fn_banco_emisores_propios)
             emi(e, rx, o) as (
               values ('AMERICAN EXPRESS', '(^| )(AMEX|AMERICAN EXPRESS)( |$)', 1),
                      ('BANK OF AMERICA', '(^| )(BANK OF AMERICA|BK OF AMER|BK OF AMERICA|BOFA)( |$)', 2),
                      ('CAPITAL ONE', '(^| )(CAPITAL ONE|CAPITALONE|CAP ONE)( |$)', 3),
                      ('CITI', '(^| )(CITI|CITIBANK|CITICARD|CITICARDS|CITI CARD)( |$)', 4),
                      ('DISCOVER', '(^| )DISCOVER( |$)', 5),
                      ('WELLS FARGO', '(^| )WELLS FARGO( |$)', 6),
                      ('BARCLAYS', '(^| )(BARCLAYS|BARCLAYCARD|BARCLAY)( |$)', 7),
                      ('US BANK', '(^| )(US BANK|U S BANK|USBANK)( |$)', 8),
                      ('SYNCHRONY', '(^| )(SYNCHRONY|SYNCB)( |$)', 9),
                      ('APPLE CARD', '(^| )(APPLE CARD|APPLECARD|GOLDMAN SACHS|GS BANK)( |$)', 10),
                      ('NAVY FEDERAL', '(^| )(NAVY FEDERAL|NAVY FCU|NAVY FED)( |$)', 11),
                      ('CHASE', '(^| )(CHASE|JPMORGAN CHASE)( |$)', 12)),
             emp as materialized (
               select coalesce(array_agg(distinct x.e), '{}'::text[]) as e
                 from tarjetas t
                 join cuentas c on c.codigo = t.cuenta
                 cross join lateral (select e.e from emi e
                                      where coalesce(btrim(regexp_replace(upper(concat_ws(' ', c.nombre, c.nombre_en, t.titular, t.notas)),
                                                                          '[^[:alnum:]#&]+', ' ', 'g')), '') ~ e.rx
                                      order by e.o limit 1) x
                where t.activa and left(t.cuenta, 5) = '2100-' and c.tipo = 'pasivo' and c.saldo_normal = 'haber'),
             -- LOS CASADOS VIVOS sin su motivo escrito (el del casado, o el que
             -- Edgar escribió en el asiento que puso ESTE movimiento); un
             -- ticket, la devolución de un cobro o una regla fija no se miran
             cas as materialized (
               select bc.id as cid, bc.clase, bc.otro_lado as ol0, bc.asiento_id, m.id, m.cuenta, m.fecha, m.monto, m.descripcion,
                      m.cheque, m.memo, coalesce(m.desc_norm, '') as dn, coalesce(p.tipo, '') as tipo,
                      a.origen_tabla, a.origen_id, a.procedencia,
                      coalesce(m.tipo_banco, '') = 'XFER' or coalesce(coalesce(m.desc_norm, '') ~* k.p_tr, false) as tr,
                      coalesce(p.tipo, '') = 'banco' and m.monto < 0
                        and (coalesce(coalesce(m.desc_norm, '') ~* k.p_pt, false)
                             or exists (select 1 from tcr where coalesce(m.desc_norm, '') ~ ('(^| )' || tcr.ultimos4 || '( |$)'))) as pt,
                      coalesce(p.tipo, '') = 'tarjeta' and m.monto > 0 and coalesce(coalesce(m.desc_norm, '') ~* k.p_pr, false) as pr
                 from banco_casados bc
                 join movimientos_banco m on m.id = bc.movimiento_id
                 cross join k
                 left join pro p on p.codigo = m.cuenta
                 left join asientos a on a.id = bc.asiento_id
                where bc.deshecho_el is null and bc.clase not in ('recibo', 'devolucion', 'regla')
                  and m.estado in ('casado', 'en_transito')
                  and nullif(btrim(bc.motivo, E' \t\r\n\f' || chr(11)), '') is null
                  and not (a.origen_tabla = 'movimientos_banco' and a.origen_id = m.id::text
                           and nullif(btrim(a.procedencia->>'motivo_edgar', E' \t\r\n\f' || chr(11)), '') is not null)
                  -- (solo lo que PUEDE contradecirse, como la referencia: lo
                  -- que el banco da por transferencia o por el pago de una
                  -- tarjeta, lo casado con la personal de Edgar, o un asiento
                  -- con otra cuenta propia o el patrimonio enfrente. Lo demás
                  -- —el cobro de un cliente, un gasto— no: con un año de
                  -- banco, mirarlo todo costaba 0,2 s en cada pantalla)
                  and (coalesce(m.tipo_banco, '') = 'XFER'
                       or coalesce(coalesce(m.desc_norm, '') ~* k.p_tr, false)
                       or (m.monto < 0 and coalesce(p.tipo, '') = 'banco'
                           and (coalesce(coalesce(m.desc_norm, '') ~* k.p_pt, false)
                                or coalesce(coalesce(m.desc_norm, '') ~ k.rx_t, false)))
                       or bc.otro_lado->>'clase' = 'personal'
                       or (a.origen_tabla = 'movimientos_banco' and a.origen_id = m.id::text and a.procedencia ? 'cuenta_personal')
                       or exists (select 1 from asiento_lineas l
                                   where l.asiento_id = bc.asiento_id and l.cuenta <> m.cuenta
                                     and l.cuenta = any ((select esp.e from esp)::text[])))),
             -- LO QUE DICE EL LIBRO enfrente (fn_banco_libro_lado): las otras
             -- cuentas del asiento
             lib as materialized (
               select c.cid,
                      array_agg(distinct l.cuenta order by l.cuenta) as ctas,
                      min(l.cuenta) filter (where p.codigo is not null) as pro,
                      min(l.cuenta) filter (where left(l.cuenta, 2) = '25' and cu.tipo = 'pasivo' and cu.imputable
                                              and coalesce(cu.etiqueta_fiscal, '') not in ('accionista', 'distribucion')) as deu,
                      min(l.cuenta) filter (where cu.tipo = 'capital' or cu.etiqueta_fiscal in ('accionista', 'distribucion')) as acc,
                      coalesce(bool_or(l.cuenta in (k.cxc, k.ret)), false) as cxc,
                      coalesce(bool_and(cu.tipo in ('gasto', 'otro_gasto')), false) as gas
                 from cas c
                 cross join k
                 join asiento_lineas l on l.asiento_id = c.asiento_id and l.cuenta is distinct from c.cuenta
                 left join cuentas cu on cu.codigo = l.cuenta
                 left join pro p on p.codigo = l.cuenta
                where c.clase <> 'apertura' and c.clase <> 'cobro' and c.origen_tabla is distinct from 'cobros'
                group by c.cid),
             cl as materialized (
               select c.*, lb.ctas,
                      case when c.clase = 'apertura' then 'apertura'
                           when c.clase = 'cobro' or c.origen_tabla = 'cobros' then 'cobro'
                           when lb.pro is not null then 'propia'
                           when lb.deu is not null then 'deuda'
                           when lb.acc is not null then 'patrimonio'
                           when lb.cxc then 'cobro'
                           else 'otro' end as l,
                      coalesce(lb.pro, lb.deu, lb.acc) as lcta,
                      coalesce(lb.gas, false) and cardinality(lb.ctas) > 0 as solo_gasto
                 from cas c left join lib lb on lb.cid = c.cid),
             -- EL NÚMERO que nombra (fn_banco_otro_lado): el de una cuenta en
             -- una transferencia; si no, en el pago de una tarjeta desde el
             -- banco, el de la tarjeta (o sus 4 últimos sueltos); en NAME o en
             -- la nota. Sin número, el que trae su duplicado «es el mismo».
             nu as materialized (
               select c.*, coalesce(n1.u4, n2.u4) as u4, n1.u4 is null and n2.u4 is not null as dup
                 from cl c
                 cross join lateral (
                   select case when c.tr or c.pt then coalesce(btrim(regexp_replace(upper(coalesce(c.memo, '')), '[^[:alnum:]#&]+', ' ', 'g')), '')
                               else '' end as mn) mm
                 cross join lateral (
                   select coalesce(
                            case when c.tr
                                 then coalesce(right(substring(c.dn from '(?:^| )(?:CHK|CHECKING|SAV|SAVINGS|ACCT|ACCOUNT|DDA|MMA) X*([0-9]{4,})(?: |$)'), 4), right(substring(mm.mn from '(?:^| )(?:CHK|CHECKING|SAV|SAVINGS|ACCT|ACCOUNT|DDA|MMA) X*([0-9]{4,})(?: |$)'), 4)) end,
                            case when c.tipo = 'banco' and c.monto < 0 and (c.tr or c.pt)
                                 then coalesce(right(coalesce(substring(c.dn from '(?:^| )(?:CARD|CRD)(?: ENDING(?: IN)?| NO| #)? X*([0-9]{4,})(?: |$)'), substring(c.dn from '(?:^| )ENDING(?: IN)? X*([0-9]{4})(?: |$)')), 4),
                                               right(coalesce(substring(mm.mn from '(?:^| )(?:CARD|CRD)(?: ENDING(?: IN)?| NO| #)? X*([0-9]{4,})(?: |$)'), substring(mm.mn from '(?:^| )ENDING(?: IN)? X*([0-9]{4})(?: |$)')), 4),
                                               (select t.ultimos4 from tcr t where c.dn ~ ('(^| )' || t.ultimos4 || '( |$)')
                                                 order by t.ultimos4 limit 1)) end) as u4) n1
                 left join lateral (
                   select y.u4
                     from movimientos_banco x
                     cross join lateral (
                       select coalesce(btrim(regexp_replace(upper(coalesce(x.memo, '')), '[^[:alnum:]#&]+', ' ', 'g')), '') as xm,
                              coalesce(x.desc_norm, '') as xd) w
                     cross join lateral (
                       select coalesce(right(substring(w.xd from '(?:^| )(?:CHK|CHECKING|SAV|SAVINGS|ACCT|ACCOUNT|DDA|MMA) X*([0-9]{4,})(?: |$)'), 4), right(substring(w.xm from '(?:^| )(?:CHK|CHECKING|SAV|SAVINGS|ACCT|ACCOUNT|DDA|MMA) X*([0-9]{4,})(?: |$)'), 4),
                                       case when c.tipo = 'banco' and c.monto < 0
                                            then coalesce(right(coalesce(substring(w.xd from '(?:^| )(?:CARD|CRD)(?: ENDING(?: IN)?| NO| #)? X*([0-9]{4,})(?: |$)'), substring(w.xd from '(?:^| )ENDING(?: IN)? X*([0-9]{4})(?: |$)')), 4),
                                                          right(coalesce(substring(w.xm from '(?:^| )(?:CARD|CRD)(?: ENDING(?: IN)?| NO| #)? X*([0-9]{4,})(?: |$)'), substring(w.xm from '(?:^| )ENDING(?: IN)? X*([0-9]{4})(?: |$)')), 4))
                                       end) as u4) y
                    where (c.tr or c.pt) and n1.u4 is null
                      and x.posible_duplicado_de = c.id and x.duplicado = 'es_el_mismo' and x.cuenta = c.cuenta
                      and y.u4 is not null
                    order by x.importado_el, x.id
                    limit 1) n2 on true),
             -- DE QUIÉN ES ESE NÚMERO: de la empresa (fn_banco_numero_de), una
             -- cuenta personal de Edgar dada de alta (fn_banco_personal_de), o
             -- uno que no se conoce
             ol as materialized (
               select n.*, q.cta, q.per,
                      coalesce((select p.tipo from pro p where p.codigo = q.cta),
                               case when exists (select 1 from cuentas cu
                                                  where cu.codigo = q.cta and left(cu.codigo, 2) = '25' and cu.tipo = 'pasivo' and cu.imputable
                                                    and coalesce(cu.etiqueta_fiscal, '') not in ('accionista', 'distribucion'))
                                    then 'deuda' end) as btipo,
                      -- (a quién nombra sin número: fn_banco_nombrado, solo donde
                      -- cuenta —una transferencia, o el libro a una cuenta propia—)
                      case when n.u4 is null and not n.pt and (n.tr or (not n.pr and n.l = 'propia'))
                           then (select string_agg(w.p, ' ' order by w.i)
                                   from (select u.p, u.i, lag(u.p) over (order by u.i) as prev
                                           from unnest(regexp_split_to_array(regexp_replace(n.dn, '[&#]', '', 'g'), ' '))
                                                with ordinality as u(p, i)) w
                                  cross join pal
                                  where w.p ~ '^[[:alpha:]]{2,}$'
                                    and (w.p !~ pal.rx
                                         or (w.p in ('BANK', 'MOBILE') and w.i > 1 and w.prev ~ '^[[:alpha:]]+$' and w.prev !~ pal.rx)))
                      end as nom,
                      -- (el emisor de la tarjeta que paga: fn_banco_emisor)
                      case when n.u4 is null and n.pt
                           then (select e.e from emi e
                                  where coalesce(btrim(regexp_replace(upper(n.dn), '[^[:alnum:]#&]+', ' ', 'g')), '') ~ e.rx
                                  order by e.o limit 1) end as em,
                      -- (el número de un cheque: fn_banco_cheque_num)
                      case when n.u4 is null and not n.tr and not n.pt and not n.pr and n.l = 'propia'
                           then coalesce(nullif(ltrim(nullif(btrim(n.cheque, E' \t\r\n\f' || chr(11)), ''), '0'), ''),
                                         substring(regexp_replace(coalesce(btrim(regexp_replace(upper(coalesce(n.descripcion, '')),
                                                                                                 '[^[:alnum:]#&]+', ' ', 'g')), ''),
                                                                  '(^| )(TO|FROM) (CHK|CK) ', ' ', 'g')
                                                   from '(?:^| )(?:CHECK|CHK|CHEQUE|CK)(?: NO)? ?#? ?0*([1-9][0-9]{0,9})(?: |$)')) end as chq
                 from nu n
                 cross join lateral (
                   select case when n.u4 ~ '^[0-9]{4}$'
                               then coalesce((select t.cuenta from tarjetas t join pro p on p.codigo = t.cuenta
                                               where t.ultimos4 = n.u4 and t.activa order by t.cuenta limit 1),
                                             (select a.cuenta from archivos_banco a
                                               where a.ultimos4 = n.u4 and a.retirado_el is null
                                                 and (a.formato in ('ofx_sgml', 'ofx_xml') or a.cuenta_confirmada)
                                               order by a.importado_el desc limit 1),
                                             (select qb.cuenta from apertura_mapeo_qb qb join pro p on p.codigo = qb.cuenta
                                               where qb.tipo = 'cuenta' and qb.nombre_qb ~ ('(^|[^0-9])' || n.u4 || '([^0-9]|$)')
                                                 and qb.nombre_qb !~ '^[[:space:][:punct:]]*[0-9]+[[:space:][:punct:]]*$'
                                               order by qb.cuenta limit 1)) end as cta) q0
                 cross join lateral (
                   select q0.cta,
                          case when n.u4 ~ '^[0-9]{4}$' and q0.cta is null
                               then coalesce((select bp.nombre from banco_cuentas_personales bp where bp.ultimos4 = n.u4 and bp.activa),
                                             (select format('%s (su tarjeta personal, dada de alta en %s)', t.titular, t.cuenta)
                                                from tarjetas t join cuentas cu on cu.codigo = t.cuenta
                                               where t.ultimos4 = n.u4 and t.activa and cu.tipo = 'pasivo' and cu.etiqueta_fiscal = 'accionista'
                                               order by t.cuenta limit 1)) end as per) q),
             -- LO QUE DICE EL BANCO (la clase de EL CRITERIO)
             b0 as materialized (
               select o.*,
                      case when o.u4 is not null
                           then case when o.cta is not null then 'propia' when o.per is not null then 'personal' else 'desconocida' end
                           when o.tr and not o.pt and o.nom is not null then 'tercero_tr'
                           when o.pt and o.em is not null and cardinality(emp.e) > 0 and not (o.em = any (emp.e)) then 'tercero_emisor'
                           when o.tr or o.pt or o.pr then 'propia_sin_numero'
                           else 'tercero' end as b0
                 from ol o cross join emp),
             -- (con la cuenta personal que lo era al casarlo: darla de baja
             -- después —la cerró— no pone en rojo lo que entonces era suyo)
             bl as materialized (
               select x.*,
                      case when x.b0 <> 'personal'
                                and (x.ol0->>'clase' = 'personal'
                                     or (x.origen_tabla = 'movimientos_banco' and x.origen_id = x.id::text
                                         and x.procedencia ? 'cuenta_personal'))
                           then 'personal_al_casarlo' else x.b0 end as b
                 from b0 x)
        select b.cuenta, b.fecha, b.id,
               format('%s %s %s «%s» (movimiento %s, casado %s, %s): el banco dice %s, y el libro dice %s', b.cuenta, b.fecha, b.monto,
                      coalesce(b.descripcion, ''), b.id, b.cid, b.clase,
                      case b.b when 'propia' then format('la cuenta ····%s, que es %s', b.u4, b.cta)
                               when 'personal' then format('la cuenta ····%s, tu cuenta personal (%s)', b.u4, b.per)
                               when 'personal_al_casarlo'
                               then format('tu cuenta personal ····%s (lo era al casarlo)',
                                           coalesce(b.ol0->>'ultimos4', b.procedencia->>'cuenta_personal'))
                               when 'desconocida' then format('la cuenta ····%s, que no conozco', b.u4)
                               when 'tercero_tr' then format('«%s», sin número de cuenta', b.nom)
                               when 'tercero_emisor' then format('el pago de una tarjeta de %s (ninguna de la empresa lo es)', b.em)
                               when 'propia_sin_numero' then 'dinero entre cuentas propias'
                               else case when b.chq is not null then format('el cheque %s, el pago a un tercero', b.chq)
                                         when b.nom is not null then format('«%s», un tercero', b.nom)
                                         else 'un tercero' end end
                      || case when b.dup then ' (lo dice su duplicado)' else '' end,
                      case b.l when 'propia' then format('una transferencia o el pago de una tarjeta con %s', b.lcta)
                               when 'deuda' then format('dinero de o a la deuda %s', b.lcta)
                               when 'patrimonio' then format('el patrimonio del accionista (%s)', b.lcta)
                               when 'cobro' then 'el cobro de un cliente'
                               when 'apertura' then 'una partida en tránsito de QuickBooks (la conciliación de apertura)'
                               else format('otra cosa (%s)', coalesce(array_to_string(b.ctas, ', '), 'sin cuenta')) end) as x
          from bl b
         where case when b.l in ('propia', 'deuda')
                    then (b.b = 'propia' and not coalesce(b.cta = any (b.ctas), false))
                         or b.b in ('personal', 'personal_al_casarlo', 'desconocida', 'tercero_tr', 'tercero_emisor')
                         or (b.b = 'tercero' and b.l = 'propia' and (b.chq is not null or b.nom is not null))
                    when b.l in ('cobro', 'apertura') then b.b in ('propia', 'personal', 'personal_al_casarlo')
                    when b.l = 'patrimonio' then b.b not in ('personal', 'personal_al_casarlo')
                    else b.b = 'propia' and not (coalesce(b.btipo, '') = 'deuda' and b.monto < 0 and b.solo_gasto) end
      ) z;
    orden := 59; vista := 'cuadre: el otro lado de cada casado'; filas := v_cnt; esperadas := 0;
    ok := v_cnt = 0;
    detalle := case when not ok
                    then format('Esperaba 0 casados cuyo lado del banco y cuyo lado del libro se contradicen sin su motivo escrito, y hay '
                                '%s%s: %s. Cada uno: si está mal casado, des-cásalo (fn_banco_descasar, con su motivo) y cásalo con lo '
                                'que es; si es correcto así, escribe su motivo: select fn_banco_casar_con(''<movimiento>'', '
                                '''{"casado": "<su casado>"}'', ''<por qué es correcto>''). La conciliación de su mes no se confirma '
                                'hasta entonces.', v_cnt, case when v_cnt > 20 then ' (los 20 primeros)' else '' end,
                                array_to_string(v_malos, '; ')) end;
    return next;
  end if;

  if v_pedidas && array['v_conciliacion', 'v_conciliacion_partidas'] or 'cuadre: conciliaciones confirmadas' = any (v_solos) then
    with dia as materialized (
           select l.cuenta, a.fecha_contable as f, sum(l.monto) as s
             from asiento_lineas l join asientos a on a.id = l.asiento_id
            where l.cuenta in (select c0.cuenta from conciliaciones c0 where c0.estado = 'confirmada')
            group by l.cuenta, a.fecha_contable)
    select coalesce(array_agg(s.x), '{}') into v_malos
      from (select format('la conciliación de %s al %s, confirmada, %s', c.cuenta, c.fecha_corte,
                          concat_ws(' y ',
                            case when sl.libros <> c.saldo_libros
                                 then format('decía %s en libros y hoy el libro dice %s a esa fecha (algo se posteó después con '
                                             'fecha anterior al corte: reábrela y concíliala otra vez)', c.saldo_libros, sl.libros) end,
                            case when x.h is distinct from c.hash_partidas then 'sus partidas ya no son las que se confirmaron' end,
                            case when c.diferencia <> 0 or c.saldo_libros <> c.saldo_banco + x.dep - x.car - x.sb
                                 then 'su identidad no da cero' end)) as x
              from conciliaciones c
              -- (lo del libro de cada cuenta por día, de una pasada, y su
              -- saldo a cada corte sumando esos días: antes una consulta por
              -- conciliación sobre todas las líneas de su cuenta, 0,2 s con
              -- un año de conciliaciones confirmadas)
              join (select cc.id,
                           coalesce((select sum(d.s) from dia d where d.cuenta = cc.cuenta and d.f <= cc.fecha_corte), 0) as libros
                      from conciliaciones cc where cc.estado = 'confirmada') sl on sl.id = c.id
              cross join lateral (
                select encode(sha256(convert_to(
                         concat_ws('#', c.cuenta, to_char(c.fecha_corte, 'YYYY-MM-DD'), c.saldo_banco, c.saldo_libros,
                                   (select string_agg(concat_ws('|', p.lado, p.clase, p.asiento_id, p.orden, p.movimiento_id,
                                                                p.apertura_partida_id, to_char(p.fecha, 'YYYY-MM-DD'), p.monto),
                                                      E'\n' order by p.lado, p.fecha, p.monto, p.asiento_id, p.orden, p.movimiento_id,
                                                                     p.apertura_partida_id)
                                      from conciliacion_partidas p where p.conciliacion_id = c.id)), 'UTF8')), 'hex') as h,
                       coalesce((select sum(p.monto) from conciliacion_partidas p
                                  where p.conciliacion_id = c.id and p.lado = 'libro' and p.monto > 0), 0) as dep,
                       coalesce((select -sum(p.monto) from conciliacion_partidas p
                                  where p.conciliacion_id = c.id and p.lado = 'libro' and p.monto < 0), 0) as car,
                       coalesce((select sum(p.monto) from conciliacion_partidas p
                                  where p.conciliacion_id = c.id and p.lado = 'banco'), 0) as sb) x
             where c.estado = 'confirmada'
               and (sl.libros <> c.saldo_libros or x.h is distinct from c.hash_partidas or c.diferencia <> 0
                    or c.saldo_libros <> c.saldo_banco + x.dep - x.car - x.sb)
            union all
            -- lo del banco dentro de una confirmada que hoy está pendiente,
            -- o que se ignoró o se casó DESPUÉS de confirmarla (un
            -- movimiento que llegó tarde, uno que volvió a la bandeja):
            -- la conciliación ya no es la que se confirmó
            select format('el movimiento %s (%s %s %s «%s») %s dentro de la conciliación confirmada de %s al %s: reábrela '
                          '(fn_conciliacion_reabrir, con su motivo) y concíliala otra vez', m.id, m.cuenta, m.fecha, m.monto,
                          coalesce(m.descripcion, ''),
                          case when m.estado = 'pendiente' then 'está pendiente'
                               when m.estado = 'ignorado' then 'se ignoró después de confirmarla'
                               else 'se casó después de confirmarla' end,
                          c.cuenta, c.fecha_corte)
              from conciliaciones c
              join movimientos_banco m on m.cuenta = c.cuenta and m.fecha between v_corte and c.fecha_corte
             where c.estado = 'confirmada' and c.tipo = 'normal'
               and (m.estado = 'pendiente'
                    or (m.estado = 'ignorado' and m.cambiado_el > c.confirmada_el and m.duplicado is distinct from 'es_el_mismo')
                    or (m.estado in ('casado', 'en_transito') and m.casado_el > c.confirmada_el))
               -- (ronda 4) salvo el cargo clasificado que se cambió por su
               -- ticket sin reabrirla (el ticket llegó con el mes cerrado):
               -- fn_banco_cambiar_por_ticket solo lo deja si la conciliación
               -- sigue diciendo lo mismo (sus partidas y su saldo en libros),
               -- y la clasificación que sustituyó estaba al confirmarla
               and not (m.estado = 'casado'
                        and exists (select 1 from banco_casados bv
                                     where bv.id = m.casado_id and bv.deshecho_el is null and bv.clase = 'recibo'
                                       and bv.regla like 'R1 llegó su ticket%')
                        and exists (select 1 from banco_casados b0
                                     where b0.movimiento_id = m.id and b0.clase = 'clasificado' and b0.deshecho_el is not null
                                       and b0.casado_el <= c.confirmada_el and b0.deshecho_el >= c.confirmada_el))
            union all
            -- confirmada con algo que pedía su motivo escrito y no lo tiene:
            -- el saldo que se escribió contra el del archivo del banco al
            -- mismo día (sin su motivo y su documento, el mes estaría
            -- «cuadrado» contra un saldo que el banco no dice), o una partida
            -- de la conciliación de apertura con más de 30 días sin llegar
            select format('la conciliación de %s al %s, confirmada, %s: reábrela (fn_conciliacion_reabrir, con su motivo), dile el '
                          'motivo y vuelve a confirmarla', c.cuenta, c.fecha_corte,
                          concat_ws(' y ',
                            case when c.saldo_statement is not null and c.saldo_archivo is not null
                                      and c.saldo_statement <> c.saldo_archivo
                                      and (nullif(btrim(coalesce(c.saldo_motivo, '')), '') is null
                                           or nullif(btrim(coalesce(c.saldo_documento, '')), '') is null)
                                 then format('se confirmó con el saldo escrito %s cuando el archivo del banco dice %s a esa fecha, '
                                             'sin su motivo y su documento (fn_conciliacion_saldo)', c.saldo_statement,
                                             c.saldo_archivo) end,
                            case when exists (select 1 from conciliacion_partidas p
                                               where p.conciliacion_id = c.id and p.apertura_partida_id is not null and p.alarma
                                                 and p.lado = 'libro' and nullif(btrim(coalesce(p.motivo, '')), '') is null)
                                 then 'tiene una partida de la conciliación de apertura con más de 30 días sin llegar y sin su motivo '
                                      '(fn_conciliacion_partida)' end,
                            -- (el ticket o la transferencia de más de 10 días sin
                            -- su movimiento y sin su motivo: la misma regla de
                            -- fn_conciliacion_recalcular)
                            case when exists (select 1 from conciliacion_partidas p
                                               join asientos a on a.id = p.asiento_id
                                              where p.conciliacion_id = c.id and p.lado = 'libro' and p.clase <> 'posible_duplicado'
                                                and c.fecha_corte - p.fecha > 10
                                                and (a.origen_tabla in ('recibos', 'cobros', 'prestamo_cuotas')
                                                     or (a.origen_tabla = 'movimientos_banco' and a.procedencia->>'regla' like 'R3%'))
                                                and nullif(btrim(coalesce(p.motivo, '')), '') is null
                                                and not exists (select 1 from banco_casado_lineas cl
                                                                 where cl.asiento_id = p.asiento_id and cl.orden = p.orden and cl.vigente))
                                 then 'tiene un ticket, un cobro, una cuota o una transferencia de más de 10 días sin su movimiento '
                                      'del banco y sin su motivo (fn_conciliacion_partida)' end,
                            -- (ronda 4) el saldo con que se confirmó, otra vez
                            -- contra los ARCHIVOS de ese día que ya estaban al
                            -- confirmarla, no contra el saldo_archivo guardado
                            -- con ella: la regla de fn_conciliacion_recalcular
                            -- (los del banco —OFX— si hay; si no, los lotes)
                            case when xa.n > 0 and (xa.n > 1 or xa.contra or (c.saldo_statement is null and c.saldo_banco <> xa.ref))
                                      and (nullif(btrim(coalesce(c.saldo_motivo, '')), '') is null
                                           or nullif(btrim(coalesce(c.saldo_documento, '')), '') is null)
                                 then format('se confirmó con el saldo %s y los archivos del banco de ese día dicen %s, sin su motivo y '
                                             'su documento (fn_conciliacion_saldo)',
                                             coalesce(c.saldo_statement, case when left(c.cuenta, 1) = '2' then -c.saldo_banco
                                                                              else c.saldo_banco end), xa.txt) end))
              from conciliaciones c
              -- (los archivos con saldo a su fecha que ya estaban al
              -- confirmarla, del nivel que vale: los OFX si hay, si no los
              -- lotes; el saldo como lo dice el statement —en una tarjeta,
              -- lo que se debe—)
              cross join lateral (
                select count(distinct a.saldo) as n,
                       string_agg(format('%s («%s»)', case when left(c.cuenta, 1) = '2' then -a.saldo else a.saldo end,
                                         coalesce(a.nombre, a.id::text)), '; ' order by a.importado_el) as txt,
                       coalesce(bool_or(c.saldo_statement is not null
                                        and c.saldo_statement <> (case when left(c.cuenta, 1) = '2' then -a.saldo else a.saldo end)),
                                false) as contra,
                       (array_agg(a.saldo order by a.importado_el desc))[1] as ref
                  from archivos_banco a
                 where a.cuenta = c.cuenta and a.saldo_al = c.fecha_corte and a.saldo is not null and a.retirado_el is null
                   and a.importado_el <= c.confirmada_el
                   and (a.formato in ('ofx_sgml', 'ofx_xml'))
                       = exists (select 1 from archivos_banco o
                                  where o.cuenta = c.cuenta and o.saldo_al = c.fecha_corte and o.saldo is not null
                                    and o.retirado_el is null and o.importado_el <= c.confirmada_el
                                    and o.formato in ('ofx_sgml', 'ofx_xml'))) xa
             where c.estado = 'confirmada' and c.tipo = 'normal'
               and ((c.saldo_statement is not null and c.saldo_archivo is not null and c.saldo_statement <> c.saldo_archivo
                     and (nullif(btrim(coalesce(c.saldo_motivo, '')), '') is null
                          or nullif(btrim(coalesce(c.saldo_documento, '')), '') is null))
                    or (xa.n > 0 and (xa.n > 1 or xa.contra or (c.saldo_statement is null and c.saldo_banco <> xa.ref))
                        and (nullif(btrim(coalesce(c.saldo_motivo, '')), '') is null
                             or nullif(btrim(coalesce(c.saldo_documento, '')), '') is null))
                    or exists (select 1 from conciliacion_partidas p
                                where p.conciliacion_id = c.id and p.apertura_partida_id is not null and p.alarma and p.lado = 'libro'
                                  and nullif(btrim(coalesce(p.motivo, '')), '') is null)
                    or exists (select 1 from conciliacion_partidas p
                                join asientos a on a.id = p.asiento_id
                               where p.conciliacion_id = c.id and p.lado = 'libro' and p.clase <> 'posible_duplicado'
                                 and c.fecha_corte - p.fecha > 10
                                 and (a.origen_tabla in ('recibos', 'cobros', 'prestamo_cuotas')
                                      or (a.origen_tabla = 'movimientos_banco' and a.procedencia->>'regla' like 'R3%'))
                                 and nullif(btrim(coalesce(p.motivo, '')), '') is null
                                 and not exists (select 1 from banco_casado_lineas cl
                                                  where cl.asiento_id = p.asiento_id and cl.orden = p.orden and cl.vigente)))
            limit 20) s;
    orden := 54; vista := 'cuadre: conciliaciones confirmadas'; filas := null; esperadas := null;
    ok := cardinality(v_malos) = 0;
    detalle := case when not ok then array_to_string(v_malos, '; ') end;
    return next;
  end if;

  if 'v_prestamos' = any (v_pedidas) or 'cuadre: préstamos' = any (v_solos) then
    select coalesce(sum(p.saldo_inicial - coalesce((select sum(q.capital) from prestamo_cuotas q
                                                     where q.prestamo_id = p.id and q.anulada_el is null), 0)), 0),
           count(*)
      into v_a, v_cnt
      from prestamos p where p.estado <> 'cancelado';
    select coalesce(-sum(l.monto), 0) into v_b
      from asiento_lineas l
     where l.cuenta in (select p.cuenta from prestamos p where p.estado <> 'cancelado'
                        union select p.cuenta_largo from prestamos p where p.estado <> 'cancelado' and p.cuenta_largo is not null);
    select coalesce(array_agg(s.x), '{}') into v_malos
      from (select format('la cuota %s del %s (%s) %s', q.id, q.fecha, q.monto,
                          case when q.anulada_el is null then 'está viva y su asiento no' else 'está anulada y su asiento sigue vivo' end) as x
              from prestamo_cuotas q
             where (q.anulada_el is null)
                   = exists (select 1 from asientos r where r.reversa_a = q.asiento_id and r.camino in ('reverso', 'reverso_automatico'))
            union all
            -- una cuenta de los préstamos con saldo DEUDOR: el capital bajó
            -- una cuenta que no tenía ese saldo (la apertura trajo el
            -- préstamo entero en la otra). La suma de las dos puede cuadrar
            -- y el balance de c4 la enseña como un activo («pasivos pagados de
            -- más») con el largo plazo sin bajar
            select format('la cuenta %s de los préstamos tiene saldo DEUDOR (%s): el capital pagado bajó una cuenta que no tenía ese '
                          'saldo, y el balance la enseña como un activo. Reclasifica con un asiento a mano (Cr %s / Dr la cuenta del '
                          'préstamo que tiene el saldo), o deja que el cierre (f08) reparta entre corriente y largo plazo', x.cuenta,
                          x.saldo, x.cuenta)
              from (select l.cuenta, sum(l.monto) as saldo
                      from asiento_lineas l
                     where l.cuenta in (select p.cuenta from prestamos p
                                        union select p.cuenta_largo from prestamos p where p.cuenta_largo is not null)
                     group by l.cuenta
                    having sum(l.monto) > 0) x
            limit 20) s;
    -- (Ronda 4) La diferencia que ya trae la APERTURA: lo que QuickBooks
    -- tenía en las cuentas de los préstamos al 30-sep (la apertura viva y sus
    -- ajustes) contra lo que dicen los statements de los prestamistas (el
    -- saldo_inicial de los préstamos de antes del corte). QuickBooks parte
    -- las cuotas con su propia tabla y casi nunca da el saldo del prestamista
    -- al centavo: antes el detalle mandaba a «registrar un préstamo, su
    -- desembolso o una cuota» y no era ninguna de las tres. Y sin la apertura
    -- en el libro todavía, lo dice.
    select coalesce(sum(p.saldo_inicial) filter (where p.saldo_inicial_al < v_corte), 0),
           (select string_agg(distinct x.c, ', ')
              from prestamos q cross join lateral (values (q.cuenta), (q.cuenta_largo)) as x(c)
             where q.estado <> 'cancelado' and x.c is not null)
      into v_si, v_apcta
      from prestamos p
     where p.estado <> 'cancelado';
    select exists (select 1 from asientos a
                    where a.tipo = 'apertura' and a.camino not in ('reverso', 'reverso_automatico')
                      and not exists (select 1 from asientos r where r.reversa_a = a.id and r.camino = 'reverso')),
           coalesce((select -sum(l.monto)
                       from asiento_lineas l join asientos a on a.id = l.asiento_id
                      where l.cuenta in (select p.cuenta from prestamos p where p.estado <> 'cancelado'
                                         union select p.cuenta_largo from prestamos p where p.estado <> 'cancelado' and p.cuenta_largo is not null)
                        and ((a.tipo = 'apertura' and a.camino not in ('reverso', 'reverso_automatico')
                              and not exists (select 1 from asientos r where r.reversa_a = a.id and r.camino = 'reverso'))
                             or (a.tipo = 'ajuste_cpa'
                                 and a.afecta_periodo = (select pa.periodo from periodos pa where pa.tipo = 'apertura' order by pa.desde limit 1)))),
                    0)
      into v_hay_ap, v_apl;
    orden := 55; vista := 'cuadre: préstamos'; filas := null; esperadas := null;
    ok := v_cnt = 0 or (v_a = v_b and cardinality(v_malos) = 0);
    detalle := case when v_cnt = 0 then 'Sin préstamos registrados (fn_prestamo_guardar, en el SQL Editor).'
                    when not ok then concat_ws('; ',
                      case when v_a <> v_b and not v_hay_ap and v_si > 0
                           then format('el libro dice %s en las cuentas de los préstamos y sus saldos suman %s: la apertura todavía no '
                                       'está en el libro, y los préstamos de antes del corte (%s al %s) entran con ella (fn_apertura, '
                                       'c4)', v_b, v_a, v_si, v_corte - 1)
                           when v_a <> v_b and v_hay_ap and v_apl <> v_si and v_b - v_a = v_apl - v_si
                           then format('la apertura (QuickBooks) trae %s en las cuentas de los préstamos (%s) y los statements de los '
                                       'préstamos registrados de antes del corte suman %s al %s (su saldo_inicial): %s %s en la apertura. '
                                       'Si es QuickBooks el que no tenía el saldo del prestamista, corrige la apertura: abierta, con la '
                                       'balanza corregida y fn_apertura con su motivo (la sustituye); cerrada, con un ajuste a la '
                                       'apertura (fn_postear con tipo ajuste_cpa, afecta_periodo «%s», la diferencia en la cuenta del '
                                       'préstamo contra 3900). Si falta registrar un préstamo que la apertura trae, regístralo '
                                       '(fn_prestamo_guardar); si un saldo_inicial está mal escrito, corrígelo (fn_prestamo_guardar con '
                                       'su id)', v_apl, v_apcta, v_si, v_corte - 1, abs(v_apl - v_si),
                                       case when v_apl > v_si then 'de más' else 'de menos' end,
                                       (select pa.periodo from periodos pa where pa.tipo = 'apertura' order by pa.desde limit 1))
                           when v_a <> v_b then format('el libro dice %s en las cuentas de los préstamos y sus saldos suman %s: '
                                                       'falta registrar un préstamo, su desembolso o una cuota', v_b, v_a) end,
                      nullif(array_to_string(v_malos, '; '), ''))
                    else format('%s préstamo(s): se deben %s, lo mismo que dice el libro.', v_cnt, v_a) end;
    return next;
  end if;

  if 'v_prepagados' = any (v_pedidas) or 'cuadre: prepagados' = any (v_solos) then
    -- (lo que debe quedar en 1410/1420 de cada póliza: su meta —la vigente,
    -- todo; la cancelada con su fecha, todo menos lo devuelto; la
    -- sustituida, nada— menos lo amortizado; como fn_prepagado_meta, escrito
    -- aquí: la app no llama a las funciones internas)
    select coalesce(sum(case when p.estado = 'vigente' or p.sustituida_por is not null or p.cancelado_al is not null
                             then (case when p.sustituida_por is not null then 0
                                        else (case when p.desde < v_corte
                                                   then coalesce(p.saldo_corte,
                                                                 p.monto - round(p.monto * (least(v_corte - 1, p.hasta) - p.desde + 1)
                                                                                 / (p.hasta - p.desde + 1), 2))
                                                   else p.monto end)
                                             - coalesce(p.devuelto, 0) end)
                                  - coalesce((select sum(a.monto) from prepagados_amortizaciones a
                                               where a.prepagado_id = p.id and a.vigente), 0)
                             else 0 end), 0),
           count(*)
      into v_a, v_cnt
      from prepagados p;
    select coalesce(sum(l.monto), 0) into v_b
      from asiento_lineas l where l.cuenta in (select distinct p.cuenta from prepagados p);
    select coalesce(array_agg(s.x), '{}') into v_malos
      from (select format('la amortización de %s de %s está viva y su asiento %s no', a.periodo, a.prepagado_id, s2.numero) as x
              from prepagados_amortizaciones a
              join asientos s2 on s2.id = a.asiento_id
             where a.vigente
               and exists (select 1 from asientos r where r.reversa_a = a.asiento_id and r.camino in ('reverso', 'reverso_automatico'))
            union all
            select format('«%s» empezó antes del corte y no dice su saldo al corte (lo que dejó QuickBooks por amortizar para ella: '
                          'fn_prepagado_guardar con saldo_corte)', p.descripcion)
              from prepagados p where p.estado = 'vigente' and p.desde < v_corte and p.saldo_corte is null
            limit 20) s;
    orden := 56; vista := 'cuadre: prepagados'; filas := null; esperadas := null;
    ok := v_cnt = 0 or (v_a = v_b and cardinality(v_malos) = 0);
    detalle := case when v_cnt = 0 then 'Sin prepagados registrados (fn_prepagado_guardar, en el SQL Editor).'
                    when not ok then concat_ws('; ',
                      case when v_a <> v_b then format('el libro dice %s en las cuentas de prepagados y lo que falta por amortizar '
                                                       'suma %s: falta registrar una póliza, clasificar a su cuenta lo que devolvió '
                                                       'la aseguradora de una cancelada, o amortizar un mes '
                                                       '(fn_prepagados_amortizar)%s', v_b, v_a,
                                                       coalesce('. Canceladas: ' || (select string_agg(format(
                                                                  '«%s»%s', p.descripcion,
                                                                  case when p.sustituida_por is not null then ' (sustituida)'
                                                                       else format(' al %s, con %s devueltos', p.cancelado_al,
                                                                                   p.devuelto) end), ', ' order by p.descripcion)
                                                                  from prepagados p
                                                                 where p.sustituida_por is not null or p.cancelado_al is not null),
                                                                '')) end,
                      nullif(array_to_string(v_malos, '; '), ''))
                    else format('%s póliza(s): faltan %s por amortizar, lo mismo que dice el libro.', v_cnt, v_a) end;
    return next;
  end if;

  -- (Ronda 4) CADA CUENTA HASTA EL FIN DEL MES: solo con todo (p_vistas
  -- nulo: lo de antes de cerrar el mes, paso 5 del README) o pedido por su
  -- nombre; ninguna pantalla lo pide, así que no deja ninguna sin pintar,
  -- y cerrar el mes no lo mira (no frena nada: lo dice ANTES). Los meses
  -- del período ya terminados y sin cerrar (con 'hoy', todos los
  -- terminados desde el corte): de cada cuenta activa con archivos (sin los
  -- retirados) desde antes de su fin, que el último llegue a su último día
  -- (su «hasta», o su saldo_al si es después). Una tarjeta corta su
  -- statement a mitad de mes (la Blue el 7, la Gold el 22): lo de después
  -- llega con el siguiente y, si el mes se cierra antes, entra al mes
  -- siguiente como tardío. Antes nada lo decía.
  if p_vistas is null or 'cuadre: cada cuenta hasta el fin del mes' = any (v_solos) then
    select coalesce(array_agg(s.x order by s.d, s.cuenta), '{}'), count(*)
      into v_malos, v_cnt
      from (select format('%s (%s): sus archivos llegan al %s y %s terminó el %s%s', c.nombre, a.cuenta, a.hasta, p.periodo, p.hasta,
                          case when exists (select 1 from tarjetas t where t.cuenta = a.cuenta)
                               then ' (la tarjeta corta su statement antes: importa su actividad reciente en QFX hasta el fin de mes; '
                                    'el statement siguiente trae lo mismo y no se duplica)'
                               else '' end) as x,
                   p.desde as d, a.cuenta
              from periodos p
              join (select ab.cuenta, max(greatest(ab.hasta, ab.saldo_al)) as hasta,
                           min(coalesce(ab.desde, ab.hasta, ab.saldo_al)) as desde
                      from archivos_banco ab
                     where ab.retirado_el is null
                     group by ab.cuenta) a on a.hasta < p.hasta and a.desde <= p.hasta
              join cuentas c on c.codigo = a.cuenta and c.activa
             where p.tipo = 'mes' and p.estado = 'abierto' and p.desde >= v_corte and p.hasta < fn_fecha_miami(now())
               and (v_hoy or (p.desde >= v_desde and p.hasta <= v_hasta))
             limit 30) s;
    orden := 58; vista := 'cuadre: cada cuenta hasta el fin del mes'; filas := null; esperadas := null;
    ok := v_cnt = 0;
    detalle := case when not ok
                    then format('Antes de cerrar el mes, importa lo de cada cuenta hasta su último día: %s. Lo que falte entraría al mes '
                                'siguiente como tardío y el mes cerrado no lo tendría (v_banco_saldos: cubierto_hasta, '
                                'mes_sin_cubrir). No frena nada: cerrar el mes no lo mira.', array_to_string(v_malos, '; ')) end;
    return next;
  end if;

  -- 3. Las protecciones del banco, siempre.
  --   · los triggers de cada tabla, encendidos y con su función;
  select coalesce(array_agg(format('trigger %s en %s %s', t.nombre, t.tabla,
                                   case when tg.oid is null then 'no está'
                                        when tg.tgenabled not in ('O', 'A') then 'apagado'
                                        else 'con otra función (' || tg.tgfoid::regproc::text || ')' end) order by t.nombre), '{}')
    into v_prot
    from (select x.t as tabla, 'trg_' || x.t || y.suf as nombre, y.fn as funcion
            from unnest(v_tablas) as x(t)
            cross join (values ('_guarda', 'fn_banco_guarda'), ('_sin_truncate', 'fn_banco_guarda'),
                               ('_historial', 'fn_banco_historial')) as y(suf, fn)
           where not (y.suf = '_historial' and x.t in ('banco_historial', 'archivos_banco', 'movimientos_banco_ids',
                                                       'banco_pagadores'))) t
    left join pg_trigger tg on tg.tgrelid = to_regclass('public.' || t.tabla) and tg.tgname = t.nombre
   where tg.oid is null or tg.tgenabled not in ('O', 'A') or tg.tgfoid <> to_regproc('public.' || t.funcion);
  --   · la RLS y su única policy (SELECT del dueño); (C-F33) en
  --     banco_pagadores, además, la de añadir y la de cambiar del dueño, y
  --     ninguna más;
  v_prot := v_prot || array(
    select format('%s %s', c.relname,
                  case when not c.relrowsecurity then 'no tiene la RLS encendida'
                       when c.relname = 'banco_pagadores' then 'no tiene solo sus tres policies del dueño (leer, añadir y cambiar)'
                       else 'no tiene solo su policy de lectura del dueño' end)
      from pg_class c
     where c.relnamespace = 'public'::regnamespace and c.relname = any (v_tablas)
       and (not c.relrowsecurity
            or (select count(*) from pg_policy po where po.polrelid = c.oid)
               <> case when c.relname = 'banco_pagadores' then 3 else 1 end
            or not exists (select 1 from pg_policy po
                            where po.polrelid = c.oid and po.polname = c.relname || '_dueno' and po.polcmd = 'r'
                              and pg_get_expr(po.polqual, po.polrelid) ~ 'es_dueno\(\)')
            or (c.relname = 'banco_pagadores'
                and (not exists (select 1 from pg_policy po
                                  where po.polrelid = c.oid and po.polname = 'banco_pagadores_dueno_anade' and po.polcmd = 'a'
                                    and po.polpermissive and po.polroles = array[to_regrole('authenticated')::oid]
                                    and po.polqual is null and pg_get_expr(po.polwithcheck, po.polrelid) ~ 'es_dueno\(\)')
                     or not exists (select 1 from pg_policy po
                                     where po.polrelid = c.oid and po.polname = 'banco_pagadores_dueno_edita' and po.polcmd = 'w'
                                       and po.polpermissive and po.polroles = array[to_regrole('authenticated')::oid]
                                       and pg_get_expr(po.polqual, po.polrelid) ~ 'es_dueno\(\)'
                                       and pg_get_expr(po.polwithcheck, po.polrelid) ~ 'es_dueno\(\)'))))
     order by 1);
  --   · los permisos: a anon nada; a authenticated y service_role solo
  --     SELECT en tablas (y archivos_banco, a service_role, solo por
  --     columnas y sin su texto: el número entero de la cuenta); en vistas
  --     solo SELECT a authenticated; (C-F33) y en banco_pagadores, a
  --     authenticated, también INSERT y UPDATE (sus policies dicen que solo
  --     el dueño; su guarda, que solo por sus funciones);
  v_prot := v_prot || array(
    select format('%s tiene %s en %s%s', case when a.grantee = 0 then 'PUBLIC' else r.rolname::text end, a.privilege_type, c.relname,
                  case when c.relname = 'archivos_banco' and r.rolname = 'service_role'
                       then ' (lee el texto de los estados de cuenta, con el número entero de la cuenta)' else '' end)
      from pg_class c
      cross join lateral aclexplode(c.relacl) a
      left join pg_roles r on r.oid = a.grantee
     where c.relnamespace = 'public'::regnamespace and (c.relname = any (v_tablas) or c.relname = any (v_vistas))
       and (a.grantee = 0 or r.rolname in ('anon', 'authenticated', 'service_role'))
       and (a.grantee = 0 or r.rolname = 'anon' or a.privilege_type <> 'SELECT'
            or (c.relname = any (v_vistas) and r.rolname = 'service_role')
            or (c.relname = 'archivos_banco' and r.rolname = 'service_role'))
       and not (c.relname = 'banco_pagadores' and r.rolname = 'authenticated' and a.privilege_type in ('INSERT', 'UPDATE'))
    union all
    select format('%s tiene %s en la columna %s.%s', case when a.grantee = 0 then 'PUBLIC' else r.rolname::text end, a.privilege_type,
                  c.relname, at.attname)
      from pg_class c
      join pg_attribute at on at.attrelid = c.oid and at.attacl is not null
      cross join lateral aclexplode(at.attacl) a
      left join pg_roles r on r.oid = a.grantee
     where c.relnamespace = 'public'::regnamespace and (c.relname = any (v_tablas) or c.relname = any (v_vistas))
       and (a.grantee = 0 or r.rolname in ('anon', 'authenticated', 'service_role'))
       and not (c.relname = 'archivos_banco' and r.rolname = 'service_role' and a.privilege_type = 'SELECT'
                and at.attname <> 'texto')
    union all
    select format('la vista %s %s', v.x, case when c.oid is null then 'no está' else 'no es security_invoker' end)
      from unnest(v_vistas) as v(x)
      left join pg_class c on c.oid = to_regclass('public.' || v.x)
     where c.oid is null or not coalesce('security_invoker=true' = any (coalesce(c.reloptions, '{}')), false)
    order by 1);
  --   · las funciones: de la API, solo las de conta.js; anon ninguna;
  --     service_role solo las de trigger (e37, como acepta c2);
  v_prot := v_prot || array(
    select format('%s ejecuta %s', r.rolname, p.oid::regprocedure)
      from pg_proc p
      cross join (values ('anon'), ('authenticated'), ('service_role')) as r(rolname)
     where p.pronamespace = 'public'::regnamespace and p.prokind = 'f'
       and (p.proname like 'fn\_banco\_%' or p.proname like 'fn\_conciliacion\_%' or p.proname = 'fn_conciliar'
            or p.proname like 'fn\_prestamo\_%' or p.proname like 'fn\_prepagado%')
       and has_function_privilege(r.rolname, p.oid, 'execute')
       and not (r.rolname = 'authenticated' and replace(p.oid::regprocedure::text, ' ', '') = any (v_app))
       and not (r.rolname = 'service_role' and p.prorettype = 'trigger'::regtype)
    union all
    select format('falta la función %s', f) from unnest(v_app) f where to_regprocedure('public.' || f) is null
    order by 1);
  --   · sus HUELLAS: se corre el TEXTO de las dos (desde la app,
  --     authenticated no ejecuta ni fn_banco_huellas ni la que calcula);
  select max(p.prosrc) filter (where p.oid = to_regprocedure('public.fn_banco_huellas()')),
         max(p.prosrc) filter (where p.oid = to_regprocedure('public.fn_banco_huellas_calcular()'))
    into v_hsel, v_hcal
    from pg_proc p
   where p.oid in (to_regprocedure('public.fn_banco_huellas()'), to_regprocedure('public.fn_banco_huellas_calcular()'));
  if v_hsel is null or v_hcal is null then
    v_hue := array['faltan las huellas del banco (fn_banco_huellas): vuelve a pegar c6-banco.sql'];
  else
    execute 'select coalesce(array_agg(format(''%s %s %s'', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto),
                                              case when h.objeto is null then ''es nuevo: no es de c6 (volver a pegar c6 lo quita, o lo sella)''
                                                   when a.objeto is null then ''ya no está''
                                                   else ''cambió desde que se pegó c6'' end)
                                       order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ''{}'')
               from (' || v_hsel || ') h(tipo, objeto, md5)
               full join (' || v_hcal || ') a(tipo, objeto, md5) on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5'
      into v_hue;
  end if;
  v_prot := v_prot || v_hue;
  --   · lo AJENO que abre las tablas del banco a la API (el mismo cierre
  --     que c2 hace para el libro y c4 para sus tablas): una vista (de
  --     cualquier esquema que no sea del sistema) que las lee, directo o a
  --     través de otra vista, sin security_invoker (lee con los permisos de
  --     su dueño y se salta la RLS: en Supabase una vista nace así, y con
  --     SELECT para anon y authenticated: una sola sobre archivos_banco
  --     publicaba los estados de cuenta enteros con la llave pública); una
  --     vista materializada que las copia y que la API puede leer; y una
  --     función SECURITY DEFINER que la API puede ejecutar y que las lee:
  --     porque las nombra, porque depende de ellas, o porque llama a otra
  --     función que las lee (una de este archivo, o una de ayuda SECURITY
  --     INVOKER: llamada desde la DEFINER, corre con los permisos de su
  --     dueño), hasta que no aparezca nada nuevo. En el texto de cada
  --     función sin sus comentarios; un nombre compuesto (archivos_banco)
  --     cuenta dondequiera que aparezca como palabra; uno simple
  --     (conciliaciones), detrás de from, join, into, update, using… o de
  --     una coma o un paréntesis, fuera de las cadenas. Lo de c1, c2 y c3
  --     sellado por c2 (fn_libro_huellas) y sin cambios no es ajeno (c2
  --     nombra las tablas del banco en sus mensajes: fn_reversar dice cómo
  --     se deshace el asiento de un movimiento); se corre el TEXTO de sus
  --     huellas, como las de aquí. Lo mismo lo de c4 sellado por c4
  --     (fn_estados_huellas) y sin cambios: antes se leía, en cada llamada
  --     al control, el texto entero de sus funciones (el de fn_estados_control
  --     solo, 90 KB). (Antes solo se buscaban las funciones
  --     que nombraban una tabla del banco: una vista ajena, o una DEFINER
  --     que leía el banco por una función de ayuda, salían en verde.)
  select p.prosrc into v_c2sel from pg_proc p where p.oid = to_regprocedure('public.fn_libro_huellas()');
  if v_c2sel is not null then
    begin
      execute 'select coalesce(array_agg(p.oid), ''{}'') from (' || v_c2sel || ') h(tipo, objeto, md5)
                 join pg_proc p on p.oid = to_regprocedure(''public.'' || h.objeto)
                where h.tipo = ''funcion'' and md5(pg_get_functiondef(p.oid)) = h.md5'
        into v_c2ok;
    exception when others then
      v_c2ok := '{}';
    end;
  end if;
  -- (El nombre va partido —«fn_estados_huellas» || '()'—, y en las marcas de
  -- abajo igual: escrito con su paréntesis, la búsqueda de lo ajeno de c4
  -- tomaba esta función por una que llama a c4 y daba cuatro vueltas en
  -- cada pantalla de c4. Ronda 4.)
  select p.prosrc into v_c4sel from pg_proc p where p.oid = to_regprocedure('public.fn_estados_huellas' || '()');
  if v_c4sel is not null then
    begin
      execute 'select coalesce(array_agg(p.oid), ''{}'') from (' || v_c4sel || ') h(tipo, objeto, md5)
                 join pg_proc p on p.oid = to_regprocedure(''public.'' || h.objeto)
                where h.tipo = ''funcion'' and md5(pg_get_functiondef(p.oid)) = h.md5'
        into v_c4ok;
    exception when others then
      v_c4ok := '{}';
    end;
    v_c2ok := v_c2ok || v_c4ok;
  end if;
  with recursive dep(oid) as (
         select c.oid from pg_class c where c.relnamespace = 'public'::regnamespace and c.relname = any (v_tablas)
         union
         select rw.ev_class
           from dep
           join pg_depend d on d.refobjid = dep.oid and d.refclassid = 'pg_class'::regclass and d.classid = 'pg_rewrite'::regclass
           join pg_rewrite rw on rw.oid = d.objid
          where rw.ev_class <> dep.oid)
  select coalesce(array_agg(dep.oid), '{}') into v_rel from dep;
  select string_agg(distinct c.relname::text, '|') filter (where c.relname::text !~ '_'),
         string_agg(distinct c.relname::text, '|') filter (where c.relname::text ~ '_')
    into v_simples, v_compues
    from pg_class c
   where c.oid = any (v_rel) and c.relname ~ '^[[:alnum:]_]+$';
  select coalesce(array_agg(f.oid), '{}') into v_fn_c6
    from pg_proc f
   where f.pronamespace = 'public'::regnamespace
     and (f.proname like 'fn\_banco\_%' or f.proname like 'fn\_conciliacion\_%' or f.proname = 'fn_conciliar'
          or f.proname like 'fn\_prestamo\_%' or f.proname like 'fn\_prepagado%');
  v_lee := v_fn_c6;
  v_rx_c := case when v_compues is not null then '[[:<:]](' || v_compues || ')[[:>:]]' end;
  v_rx_k := case when v_simples is not null
                 then '[[:<:]](from|join|into|update|table|only|truncate|using)[[:space:]]+'
                      || '(([[:alnum:]_]+|"[^"]+")[[:space:]]*[.][[:space:]]*)?"?(' || v_simples || ')"?[[:>:]]' end;
  v_rx_s := case when v_simples is not null
                 then '[,(][[:space:]]*(([[:alnum:]_]+|"[^"]+")[[:space:]]*[.][[:space:]]*)?"?(' || v_simples || ')"?[[:>:]]' end;
  -- (La primera vuelta busca los nombres de las tablas y las llamadas a
  -- cualquier función de este archivo, por sus prefijos: son las de
  -- v_fn_c6. Las siguientes, solo las llamadas a las que se acaban de
  -- encontrar: lo demás ya se miró. Y antes de quitarle los comentarios a
  -- una función, su texto tal cual tiene que nombrar alguno de esos
  -- nombres en cualquier parte: quitar comentarios o cadenas nunca hace
  -- aparecer uno. Antes cada vuelta limpiaba y miraba todas las funciones
  -- con todos los nombres: medio segundo en cada llamada al control.)
  v_rx_f := '[[:<:]](fn_banco_[[:alnum:]_]*|fn_conciliacion_[[:alnum:]_]*|fn_conciliar|fn_prestamo_[[:alnum:]_]*'
            || '|fn_prepagado[[:alnum:]_]*)[[:space:]]*[(]';
  -- (El filtro de la primera vuelta, sobre el texto en minúsculas: las
  -- raíces de las tablas y funciones de este archivo —todas llevan banco,
  -- concilia, prestamo o prepagado— y el nombre de cada vista que las lee.)
  select string_agg(distinct lower(c.relname::text), '|') into v_fnn
    from pg_class c
   where c.oid = any (v_rel) and c.relname ~ '^[[:alnum:]_]+$' and lower(c.relname::text) !~ '(banco|concilia|prestamo|prepagado)';
  v_rx_pre := '(banco|concilia|prestamo|prepagado' || coalesce('|' || v_fnn, '') || ')';
  v_vuelta := 0;
  -- (Ronda 4b, lo mismo más barato —el control corre antes de pintar cada
  -- pantalla del banco—: el esquema se mira ANTES que el texto, en la misma
  -- fila de pg_proc —la unión con pg_namespace llegaba después y el texto
  -- de las 3.000 funciones del sistema pasaba por lower() y la expresión
  -- regular en cada vuelta—, y «está en la lista» se busca en una tabla
  -- hash —«not in (select unnest(…))», con las mismas respuestas que
  -- «= any (…)», nulos incluidos— en vez de recorrer la lista entera por
  -- cada función y cada dependencia. Con un año de banco, de 54 a 32 ms
  -- por llamada.)
  loop
    v_vuelta := v_vuelta + 1;
    select coalesce(array_agg(x.oid), '{}') into v_nuevas
      from (select f.oid, regexp_replace(regexp_replace(f.prosrc, '/\*.*?\*/', ' ', 'g'), '--[^\n]*', ' ', 'g') as src
              from pg_proc f
              join pg_namespace n on n.oid = f.pronamespace
             where n.nspname !~ '^pg_' and n.nspname <> 'information_schema'
               and f.prokind in ('f', 'p')
               and f.pronamespace in (select n2.oid from pg_namespace n2
                                       where n2.nspname !~ '^pg_' and n2.nspname <> 'information_schema')
               and f.oid not in (select unnest(v_lee)) and f.oid not in (select unnest(v_c2ok))
               and not exists (select 1 from pg_depend e
                                where e.classid = 'pg_proc'::regclass and e.objid = f.oid and e.deptype = 'e')
               and ((v_rx_pre is not null and lower(f.prosrc) ~ v_rx_pre)
                    or exists (select 1 from pg_depend d
                                where d.classid = 'pg_proc'::regclass and d.objid = f.oid
                                  and ((d.refclassid = 'pg_class'::regclass and d.refobjid in (select unnest(v_rel)))
                                       or (d.refclassid = 'pg_proc'::regclass and d.refobjid in (select unnest(v_lee))))))) x
     where (v_vuelta = 1 and v_rx_c is not null and x.src ~* v_rx_c)
        or (v_vuelta = 1 and v_rx_k is not null and x.src ~* v_rx_k)
        or (v_vuelta = 1 and v_rx_s is not null and regexp_replace(x.src, '''([^'']|'''')*''', ' ', 'g') ~* v_rx_s)
        or (v_rx_f is not null and x.src ~* v_rx_f)
        or exists (select 1 from pg_depend d
                    where d.classid = 'pg_proc'::regclass and d.objid = x.oid
                      and ((d.refclassid = 'pg_class'::regclass and d.refobjid in (select unnest(v_rel)))
                           or (d.refclassid = 'pg_proc'::regclass and d.refobjid in (select unnest(v_lee)))));
    exit when cardinality(v_nuevas) = 0;
    v_lee := v_lee || v_nuevas;
    select string_agg(distinct f.proname::text, '|') into v_fnn
      from pg_proc f where f.oid = any (v_nuevas) and f.proname ~ '^[[:alnum:]_]+$';
    v_rx_f := case when v_fnn is not null then '[[:<:]](' || v_fnn || ')[[:space:]]*[(]' end;
    v_rx_pre := case when v_fnn is not null then '(' || lower(v_fnn) || ')' end;
  end loop;
  v_ajeno := array(
    select x.f from (
      select format('la vista %s.%s lee las tablas del banco sin security_invoker: la API la lee con los permisos de su dueño '
                    '(with (security_invoker = true), y revoke de anon; o se quita)', n.nspname, c.relname) as f
        from pg_class c
        join pg_namespace n on n.oid = c.relnamespace
       where c.oid = any (v_rel) and c.relkind = 'v'
         and not coalesce((select o.option_value::boolean from pg_options_to_table(c.reloptions) o
                            where o.option_name = 'security_invoker'), false)
      union all
      select format('la vista materializada %s.%s copia tablas del banco y la API la puede leer (no tiene RLS): se le quita la API, '
                    'o se quita', n.nspname, c.relname)
        from pg_class c
        join pg_namespace n on n.oid = c.relnamespace
       where c.oid = any (v_rel) and c.relkind = 'm'
         and (has_table_privilege('anon', c.oid, 'SELECT') or has_table_privilege('authenticated', c.oid, 'SELECT')
              or has_table_privilege('service_role', c.oid, 'SELECT'))
      union all
      select format('la función %s es SECURITY DEFINER, lee las tablas del banco (directo, o llamando a otra función que las lee) y '
                    'la puede ejecutar %s: o es SECURITY INVOKER o se le quita la API (revoke execute … from public, anon, '
                    'authenticated, service_role)', f.oid::regprocedure,
                    (select string_agg(g, ', ' order by g)
                       from unnest(array['anon', 'authenticated', 'service_role']) g
                      where has_schema_privilege(g, f.pronamespace, 'USAGE') and has_function_privilege(g, f.oid, 'EXECUTE')))
        from pg_proc f
       where f.oid = any (v_lee) and not (f.oid = any (v_fn_c6))
         and f.prosecdef and f.prokind = 'f'
         and f.prorettype not in ('trigger'::regtype, 'event_trigger'::regtype)
         and exists (select 1 from unnest(array['anon', 'authenticated', 'service_role']) g
                      where has_schema_privilege(g, f.pronamespace, 'USAGE') and has_function_privilege(g, f.oid, 'EXECUTE'))
      union all
      -- y su hermana de TRIGGER: una función SECURITY DEFINER ajena que lee
      -- las tablas del banco, enganchada a un trigger de una tabla donde la
      -- API escribe (horas, recibos…). No hace falta EXECUTE: la dispara el
      -- insert del equipo, corre con los permisos de su dueño (se salta la
      -- RLS del banco) y lo que copie en una columna que el equipo lee (las
      -- notas de sus horas), el equipo lo ve, número de cuenta incluido.
      -- Antes las funciones de trigger no se miraban y esto salía en verde
      select format('la función de trigger %s es SECURITY DEFINER, lee las tablas del banco y la dispara %s, donde la API escribe: '
                    'corre con los permisos de su dueño y se salta la RLS del banco (lo que copie en una columna que el equipo '
                    'lee, el equipo lo ve). O es SECURITY INVOKER, o no lee el banco, o se quita su trigger',
                    f.oid::regprocedure,
                    string_agg(distinct format('el trigger %s de %s', tg.tgname, tg.tgrelid::regclass), ', '))
        from pg_proc f
        join pg_trigger tg on tg.tgfoid = f.oid and not tg.tgisinternal
       where f.oid = any (v_lee) and not (f.oid = any (v_fn_c6)) and f.prosecdef
         and exists (select 1 from unnest(array['anon', 'authenticated', 'service_role']) g
                      where has_table_privilege(g, tg.tgrelid, 'INSERT') or has_table_privilege(g, tg.tgrelid, 'UPDATE')
                         or has_table_privilege(g, tg.tgrelid, 'DELETE'))
       group by f.oid
      union all
      -- y la otra puerta con los permisos del dueño: una REGLA ajena
      -- (pg_rewrite, «on insert to horas do also insert into pendientes
      -- select … from archivos_banco») de una tabla donde la API escribe.
      -- Una regla lee las tablas que nombra con los permisos del dueño de
      -- SU tabla (se salta la RLS del banco), y lo que copie donde el equipo
      -- lee (sus pendientes, sus notas), el equipo lo ve: el estado de
      -- cuenta entero, con el número de la cuenta y el de ruta. Antes solo
      -- se miraban vistas, funciones y triggers, y una regla así salía en
      -- verde. (La de cualquier tabla, no solo las del banco: las de estas,
      -- el pegado las quita.)
      select format('la regla %s de %s lee las tablas del banco y se dispara cuando la API escribe en %s: corre con los permisos '
                    'del dueño de esa tabla y se salta la RLS del banco (lo que copie donde el equipo lee, el equipo lo ve). Se '
                    'quita: drop rule %I on %s;', rw.rulename, rw.ev_class::regclass, rw.ev_class::regclass, rw.rulename,
                    rw.ev_class::regclass)
        from pg_rewrite rw
        join pg_class c on c.oid = rw.ev_class
       where rw.rulename <> '_RETURN' and c.relkind in ('r', 'p', 'f', 'v')
         and not (c.relnamespace = 'public'::regnamespace and c.relname = any (v_tablas))
         and exists (select 1 from pg_depend d
                      where d.classid = 'pg_rewrite'::regclass and d.objid = rw.oid
                        and d.refclassid = 'pg_class'::regclass and d.refobjid = any (v_rel) and d.refobjid <> rw.ev_class)
         and exists (select 1 from unnest(array['anon', 'authenticated', 'service_role']) g
                      where has_table_privilege(g, c.oid, 'INSERT') or has_table_privilege(g, c.oid, 'UPDATE')
                         or has_table_privilege(g, c.oid, 'DELETE'))) x
     order by 1);
  orden := 90; vista := 'cuadre: protecciones del banco'; filas := null; esperadas := null;
  ok := cardinality(v_prot) = 0 and cardinality(v_ajeno) = 0;
  -- (Lo de este archivo lo pone como debe volver a pegarlo; lo ajeno no:
  -- cada uno dice qué hacer. Antes todo terminaba en «vuelve a pegar
  -- c6-banco.sql», que no quita una regla ni un trigger de otra tabla.)
  detalle := case when not ok
                  then concat_ws('. ',
                         case when cardinality(v_prot) > 0
                              then array_to_string(v_prot, '; ') || '. Vuelve a pegar c6-banco.sql (lo pone como debe)' end,
                         case when cardinality(v_ajeno) > 0
                              then 'Lo AJENO que abre el banco (volver a pegar c6 no lo quita): ' || array_to_string(v_ajeno, '; ') end)
                       || '.' end;
  return next;

  -- 4. c2, c3 y c4 al día (su marca, leída de su texto).
  select coalesce(array_agg(format('%s dice %s y el banco necesita %s o más (vuelve a pegar %s)', q.fn, coalesce(q.v::text, 'que no existe'),
                                   q.minimo, q.archivo) order by q.fn), '{}')
    into v_malos
    from (select q0.fn || '()' as fn, q0.minimo, q0.archivo,
                 (select substring(pp.prosrc from '([0-9]{10})')::bigint
                    from pg_proc pp where pp.oid = to_regprocedure('public.' || q0.fn || '()')) as v
            from (values ('fn_libro_version', 2026100201::bigint, 'c2-libro.sql'),
                         ('fn_puente_version', 2026092601::bigint, 'c3-puentes.sql'),
                         ('fn_estados_version', 2026100201::bigint, 'c4-estados.sql')) as q0(fn, minimo, archivo)) q
   where coalesce(q.v, 0) < q.minimo;
  orden := 91; vista := 'cuadre: c2, c3 y c4 al día'; filas := null; esperadas := null;
  ok := cardinality(v_malos) = 0;
  detalle := case when not ok then array_to_string(v_malos, '; ') end;
  return next;
end $$;
revoke execute on function public.fn_banco_control(text, text[]) from public, anon, authenticated, service_role;
grant  execute on function public.fn_banco_control(text, text[]) to authenticated;


-- ---------------------------------------------------------------------
-- 6 · LA MARCA y lo que un auditor lee: los de la c6-banco.sql de hoy (sus
--     secciones 0 y 13), tal cual.
-- ---------------------------------------------------------------------
create or replace function public.fn_banco_version()
returns bigint
language sql
immutable
set search_path = public, pg_temp
as $$ select 2026121404::bigint $$;
revoke execute on function public.fn_banco_version() from public, anon, authenticated, service_role;

comment on table public.banco_pagadores            is 'c6: quién paga por un cliente (C-F33): el nombre como lo escribe el banco y la obra (con ella, las demás de su mismo cliente). Lo dice el dueño desde la tarjeta del depósito (fn_banco_pagador_alta) y lo quita con su motivo (fn_banco_pagador_baja); no se borra. Desde entonces, en lo que mande ese pagador, lo de su cliente por el monto exacto va primero en la propuesta: nada se registra solo.';
comment on function public.fn_banco_pagador_alta(uuid, text, text) is 'c6 (C-F33): «este pagador paga por el cliente de esta obra», desde un depósito del banco; el nombre, como lo escribe el banco en ese depósito (todas sus palabras, enteras). No es SECURITY DEFINER (el dueño, con sus permisos y su policy) y no registra nada: lo que mande después ese pagador va primero contra lo de su cliente por el monto exacto.';
comment on function public.fn_banco_pagador_baja(uuid, text)       is 'c6 (C-F33): quita que un pagador paga por un cliente, con su motivo (queda en banco_pagadores), y rehace ya, por fn_banco_casar, la propuesta de los depósitos pendientes que lo nombraban (ninguno sigue diciendo «Me dijiste que…»). No es SECURITY DEFINER.';
comment on function public.fn_banco_pagador_de(text)               is 'c6 (C-F33): el nombre de quien paga que trae la descripción de un depósito (la primera tira de palabras que no son del banco), o nulo. Solo mira el texto: la ejecuta también authenticated.';
comment on function public.fn_banco_version()                       is 'c6: la marca de esta versión del banco (AAAAMMDDNN).';

-- ---------------------------------------------------------------------
-- 7 · EL SELLO de las huellas del banco y de las del libro, como al final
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
    perform set_config('mx_cf33.sello', 'si', true);
  end if;
  if exists (select 1
               from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
               full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
                      on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    perform public.fn_libro_huellas_sellar('c6-banco.sql (arreglo C-F33 del 14-dic-2026)');
  end if;
end $$;

-- ---------------------------------------------------------------------
-- 8 · LO QUE SE COMPRUEBA EN LA BASE. Si algo no sale como se espera,
--     se para con un error y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
do $$
declare
  v_filas text[] := '{}';
  v_ya    boolean := current_setting('mx_cf33.antes', true) = '2026121404';
  v_sello boolean := coalesce(current_setting('mx_cf33.sello', true), '') = 'si';
  v_hue   text;
  v_ok    boolean;
  v_det   text;
  v_tipo  text;
  m       public.movimientos_banco;
  v_ctx   jsonb;
  v_r     jsonb;
  v_res   text;
  v_err   text;
  v_de    text;
  v_semb  text;
  v_mano  text;
  v_n0    bigint;
begin
  if public.fn_banco_version() is distinct from 2026121404 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F33 NO se aplicó, no se tocó nada: la marca del banco quedó en %s, y es 2026121404.',
                       public.fn_banco_version());
  end if;
  v_filas := v_filas || case when v_ya then 'ok: ya tenía la marca del banco 2026121404 (este arreglo ya estaba pegado): no se cambió nada'
                             else 'ok: la marca del banco pasó a 2026121404' end;
  -- la tabla y quién la toca
  if not (select c.relrowsecurity from pg_class c where c.oid = 'public.banco_pagadores'::regclass)
     or (select count(*) from pg_policy po where po.polrelid = 'public.banco_pagadores'::regclass) <> 3
     or has_table_privilege('anon', 'public.banco_pagadores', 'select') or has_table_privilege('anon', 'public.banco_pagadores', 'insert')
     or has_table_privilege('authenticated', 'public.banco_pagadores', 'delete')
     or not has_table_privilege('authenticated', 'public.banco_pagadores', 'insert')
     or not has_table_privilege('authenticated', 'public.banco_pagadores', 'update')
     or has_table_privilege('service_role', 'public.banco_pagadores', 'insert')
     or not has_function_privilege('authenticated', 'public.fn_banco_pagador_alta(uuid,text,text)', 'execute')
     or not has_function_privilege('authenticated', 'public.fn_banco_pagador_baja(uuid,text)', 'execute')
     or has_function_privilege('anon', 'public.fn_banco_pagador_alta(uuid,text,text)', 'execute')
     or has_function_privilege('service_role', 'public.fn_banco_pagador_alta(uuid,text,text)', 'execute')
     or has_function_privilege('authenticated', 'public.fn_banco_pagador_proponer(public.movimientos_banco,jsonb,jsonb)', 'execute')
     or exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef
                   and p.proname in ('fn_banco_pagador_alta', 'fn_banco_pagador_baja', 'fn_banco_pagador_de', 'fn_banco_pagador_proponer'))
     or (select count(*) from pg_trigger tg where tg.tgrelid = 'public.banco_pagadores'::regclass and not tg.tgisinternal) <> 2 then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F33 NO se aplicó, no se tocó nada: la tabla de quién paga por un cliente no quedó con sus permisos de '
                'siempre (solo el dueño la lee y la escribe, por sus funciones). Avisa.';
  end if;
  v_filas := v_filas || 'ok: la tabla de quién paga por un cliente, con su RLS: solo tú la lees y la escribes, y solo desde la tarjeta del depósito (nadie del equipo, ni sin sesión); no se borra'::text;
  -- LA PRUEBA, con dos obras y dos facturas de prueba (se crean y se
  -- deshacen al momento: no queda nada), y un depósito que no se guarda:
  --   · el nombre que trae el banco (un Zelle, un ACH; uno remoto, no);
  --   · dicho «ZZ PRUEBA ARREGLO PAGADOR paga por el cliente de la obra A»,
  --     su depósito por el monto exacto de las dos facturas pone la de A
  --     primero; uno que es solo una parte de la de A no la mueve;
  --   · de otro pagador, con una sola factura exacta: la pregunta;
  --   · y a mano (sin sus funciones) no se cambia ni se borra.
  -- Si la base no deja crear las obras o las facturas de prueba, se dice y
  -- no se para: lo demás ya está comprobado.
  v_de := (select string_agg(coalesce(public.fn_banco_pagador_de(x.t), '-'), '|' order by x.n)
             from unnest(array['ZELLE PAYMENT FROM ZZ PRUEBA ARREGLO PAGADOR BACDX12',
                               'ORIG CO NAME:ZZ PRUEBA ARREGLO PAGADOR CO ENTRY DESCR:PAYMENT SEC:CCD TRACE#:0210',
                               'REMOTE ONLINE DEPOSIT # 7']) with ordinality as x(t, n));
  v_tipo := (select p.tipo from public.proyectos p where nullif(btrim(p.tipo), '') is not null order by p.id limit 1);
  v_n0 := (select count(*) from public.banco_pagadores a where a.pagador like 'ZZ PRUEBA ARREGLO%');
  begin
    begin
      insert into public.proyectos (id, tipo, nombre, estado, cliente) values
        ('zz-arreglo-cf33-a', coalesce(v_tipo, 'servicio'), 'ZZ PRUEBA ARREGLO Obra A', 'ejecucion', 'ZZ PRUEBA ARREGLO Cliente A'),
        ('zz-arreglo-cf33-b', coalesce(v_tipo, 'servicio'), 'ZZ PRUEBA ARREGLO Obra B', 'ejecucion', 'ZZ PRUEBA ARREGLO Cliente B');
      insert into public.facturas (id, proyecto_id, num, fecha, monto, retencion) overriding system value
      values (-990331, 'zz-arreglo-cf33-a', 'ZZ-ARREGLO-A', current_date, 1357.91, 0),
             (-990332, 'zz-arreglo-cf33-b', 'ZZ-ARREGLO-B', current_date, 1357.91, 0);
    exception
      when lock_not_available then raise;
      when others then
        v_semb := sqlstate || ': ' || left(sqlerrm, 200);
        raise exception using errcode = 'MXT33';
    end;
    perform set_config('mx_banco.escribe', 'pagador:ZZ PRUEBA ARREGLO PAGADOR|zz-arreglo-cf33-a', true);
    insert into public.banco_pagadores (pagador, proyecto_id, cliente)
    values ('ZZ PRUEBA ARREGLO PAGADOR', 'zz-arreglo-cf33-a', 'ZZ PRUEBA ARREGLO Cliente A');
    perform set_config('mx_banco.escribe', '', true);
    -- (a mano, sin sus funciones: ni cambiarlo ni borrarlo)
    begin
      update public.banco_pagadores set cliente = 'ZZ otro' where pagador = 'ZZ PRUEBA ARREGLO PAGADOR';
      v_mano := 'cambiado';
    exception when sqlstate 'MX003' then v_mano := 'MX003';
    end;
    begin
      delete from public.banco_pagadores where pagador = 'ZZ PRUEBA ARREGLO PAGADOR';
      v_mano := v_mano || ',borrado';
    exception when sqlstate 'MX003' then v_mano := v_mano || ',MX003';
    end;
    m := jsonb_populate_record(null::public.movimientos_banco,
           jsonb_build_object('id', gen_random_uuid(), 'cuenta', 'ZZ-ARREGLO', 'fecha', current_date, 'monto', 1357.91,
                              'descripcion', 'ZELLE PAYMENT FROM ZZ PRUEBA ARREGLO PAGADOR', 'desc_norm', 'ZELLE PAYMENT FROM ZZ PRUEBA ARREGLO PAGADOR',
                              'estado', 'pendiente'));
    v_ctx := jsonb_build_object('tipos', jsonb_build_object('ZZ-ARREGLO', 'banco'),
                                'facturas', jsonb_build_array(jsonb_build_object('id', -990331, 's1', 1357.91, 's2', 0),
                                                              jsonb_build_object('id', -990332, 's1', 1357.91, 's2', 0)));
    -- (el exacto: las dos facturas, la de B primero, como la propone el banco por ser la más nueva)
    v_r := public.fn_banco_pagador_proponer(m, jsonb_build_object('motivo', 'deposito_sin_cobro', 'texto', 'ZZ',
             'opciones', jsonb_build_array(
               jsonb_build_object('texto', 'B', 'llamar', 'fn_banco_cobrar',
                                  'args', jsonb_build_object('p_movimiento', m.id, 'p_aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -990332, 'monto', '1357.91')))),
               jsonb_build_object('texto', 'A', 'llamar', 'fn_banco_cobrar',
                                  'args', jsonb_build_object('p_movimiento', m.id, 'p_aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -990331, 'monto', '1357.91')))))), v_ctx);
    v_res := format('exacto=%s%s:%s', v_r->'opciones'->0->>'texto', case when coalesce((v_r->'opciones'->0->>'pagador')::boolean, false) then '*' else '' end,
                    v_r->'pagador'->>'exacta');
    -- (una parte de la de A: no se mueve)
    m.monto := 1000.00;
    v_r := public.fn_banco_pagador_proponer(m, jsonb_build_object('motivo', 'deposito_sin_cobro', 'texto', 'ZZ',
             'opciones', jsonb_build_array(
               jsonb_build_object('texto', 'B', 'llamar', 'fn_banco_cobrar',
                                  'args', jsonb_build_object('p_movimiento', m.id, 'p_aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -990332, 'monto', '1000.00')))),
               jsonb_build_object('texto', 'A', 'llamar', 'fn_banco_cobrar',
                                  'args', jsonb_build_object('p_movimiento', m.id, 'p_aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -990331, 'monto', '1000.00')))))),
             v_ctx || jsonb_build_object('facturas', jsonb_build_array(jsonb_build_object('id', -990331, 's1', 1357.91, 's2', 0),
                                                                         jsonb_build_object('id', -990332, 's1', 1000.00, 's2', 0))));
    v_res := v_res || format(' parte=%s:%s', v_r->'opciones'->0->>'texto', v_r->'pagador'->>'exacta');
    -- (de otro pagador, con una sola factura exacta: la pregunta)
    m.monto := 1357.91;
    m.desc_norm := 'ZELLE PAYMENT FROM ZZ TERCERO PAGOS';
    v_r := public.fn_banco_pagador_proponer(m, jsonb_build_object('motivo', 'deposito_sin_cobro', 'texto', 'ZZ',
             'opciones', jsonb_build_array(
               jsonb_build_object('texto', 'A', 'llamar', 'fn_banco_cobrar',
                                  'args', jsonb_build_object('p_movimiento', m.id, 'p_aplicaciones', jsonb_build_array(jsonb_build_object('factura_id', -990331, 'monto', '1357.91')))))), v_ctx);
    v_res := v_res || format(' pregunta=%s:%s a_mano=%s', v_r->'pagador_ofrece'->>'pagador', v_r->'pagador_ofrece'->>'proyecto_id', v_mano);
    raise exception using errcode = 'MXT33';
  exception
    when sqlstate 'MXT33' then null;
    when lock_not_available then
      raise exception using errcode = 'MX000',
        message = 'El arreglo C-F33 NO se aplicó, no se tocó nada: la app estaba usando lo que hace falta para la prueba en ese momento. '
                  'Vuelve a pegarlo en un minuto.';
    when others then
      v_err := sqlstate || ': ' || left(sqlerrm, 300);
  end;
  if v_err is not null or v_de is distinct from 'ZZ PRUEBA ARREGLO PAGADOR|ZZ PRUEBA ARREGLO PAGADOR|-'
     or (v_semb is null and v_res is distinct from 'exacto=A*:true parte=B:false pregunta=ZZ TERCERO PAGOS:zz-arreglo-cf33-a a_mano=MX003,MX003')
     -- (las obras y las facturas de prueba, que no quedó nada, lo mira la foto de abajo)
     or (select count(*) from public.banco_pagadores a where a.pagador like 'ZZ PRUEBA ARREGLO%') <> v_n0 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F33 NO se aplicó, no se tocó nada: la prueba no salió como se espera (%s · %s). Avisa.',
                       coalesce(v_err, v_res, 'no salió nada'), coalesce(v_de, '-'));
  end if;
  v_filas := v_filas || case when v_semb is null
    then 'ok: probado con dos obras y dos facturas de prueba del mismo monto, que se deshicieron al momento: el nombre de quien paga se lee de lo que escribe el banco (un Zelle, un ACH; de un depósito remoto, no); dicho que ese pagador paga por un cliente, su factura por el monto exacto va primero; una parte de su factura no se mueve; de otro pagador, con una sola factura exacta, sale la pregunta; y a mano no se cambia ni se borra. Nada se registró, y no quedó nada'
    else format('ok: la base no dejó crear las obras de prueba (%s), así que la prueba con ellas no se hizo; el nombre de quien paga sí se probó, y lo demás quedó comprobado en sus funciones y permisos', v_semb) end;
  -- las huellas, selladas con lo de hoy, y las protecciones del banco en verde
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from public.fn_banco_huellas() h
    full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F33 NO se aplicó, no se tocó nada: las huellas del banco no quedaron selladas (%s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c
   where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F33 NO se aplicó, no se tocó nada: las protecciones del banco no quedaron en verde. Lo que dicen: %s',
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
      message = format('El arreglo C-F33 NO se aplicó, no se tocó nada: las huellas del libro no quedaron selladas (%s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle::text into v_ok, v_det from public.fn_verificar_cadena() c where c.control = 'triggers';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F33 NO se aplicó, no se tocó nada: las protecciones del libro no quedaron en verde. Lo que dicen: %s',
                       coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  if v_ya is distinct from (not v_sello) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F33 NO se aplicó, no se tocó nada: lo que había en la base no era ni el banco de antes ni el de este '
                'arreglo, tal cual (sus huellas cambiaron de una forma que no se espera). Pega la c6-banco.sql de hoy, entera.';
  end if;
  v_filas := v_filas || format(case when v_ya then 'ok: ya tenía las huellas del banco (%s) y las del libro (%s) selladas con esto, y sus protecciones siguen en verde'
                                    else 'ok: las huellas del banco (%s) y las del libro (%s), selladas con lo de hoy, y sus protecciones en verde (también con la tabla nueva)' end,
                               (select count(*) from public.fn_banco_huellas()), (select count(*) from public.fn_libro_huellas()));
  if current_setting('mx_cf33.foto', true) is distinct from (select md5(concat_ws('|',
            (select count(*) || ':' || coalesce(md5(string_agg(md5(concat_ws('~', m2.id, m2.estado, m2.asiento_id, m2.casado_regla, m2.estado_motivo, m2.posible_duplicado_de, m2.duplicado, md5(coalesce(m2.propuesta::text, '')))), '' order by m2.id)), '') from public.movimientos_banco m2),
            (select count(*) from public.archivos_banco),
            (select count(*) || ':' || coalesce(max(a.cadena_pos), 0) from public.asientos a),
            (select count(*) from public.asiento_lineas),
            (select count(*) || ':' || coalesce(sum(c.monto), 0) from public.cobros c),
            (select count(*) from public.facturas),
            (select count(*) from public.proyectos),
            (select count(*) || ':' || coalesce(md5(string_agg(md5(to_jsonb(p)::text), '' order by p.id)), '') from public.prestamos p)))) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F33 NO se aplicó, no se tocó nada: los movimientos del banco, los asientos, los cobros, las facturas, '
                'las obras o los préstamos no quedaron como estaban (¿alguien usaba la app en ese momento?). Vuelve a pegarlo en un '
                'minuto; si se repite, avisa.';
  end if;
  v_filas := v_filas || 'ok: nada de lo guardado cambió: los movimientos del banco y sus propuestas, las cargas, los asientos, los cobros, las facturas, las obras y los préstamos siguen como estaban'::text;
  v_filas := v_filas || case when v_ya then 'ok: listo, ya estaba todo puesto. Si no tocaste «Casar otra vez» en Contabilidad → Bandeja después de pegarlo la primera vez, tócalo una vez'
                             else 'ok: listo. Publica la app nueva y, en Contabilidad → Bandeja, toca «Casar otra vez» una vez (lo pendiente se vuelve a proponer: salen las preguntas de quién paga)' end;
  perform set_config('mx_cf33.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_cf33.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
