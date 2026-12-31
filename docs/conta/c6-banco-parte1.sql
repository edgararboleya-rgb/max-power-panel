-- =====================================================================
-- C6 · EL BANCO — c6-banco.sql, PARTE 1 DE 3 (marca 2027010201).
-- GENERADA por pruebas/conta/partir-c6.py desde docs/conta/c6-banco.sql:
-- no se edita a mano. Es lo mismo que el archivo entero, en 3 pegados,
-- para cuando el SQL Editor de Supabase no deja pegarlo de una vez. La
-- historia y el porqué de cada cosa están en c6-banco.sql.
--   1. Pega c6-banco-parte1.sql y ejecuta (dice «ahora la parte 2»).
--   2. Pega c6-banco-parte2.sql y ejecuta (dice «ahora la parte 3»).
--   3. Pega c6-banco-parte3.sql y ejecuta: termina con el resumen corto de
--      siempre, todo en true.
-- Una parte sin las de antes de esta misma marca para con MX000 y no toca
-- nada. Cada una se puede pegar otra vez. Hasta pegar la 3 el banco queda
-- a medias (sus huellas sin sellar: el control lo dice en rojo): no uses la
-- app del banco hasta entonces.
-- Lo de c6-banco.sql va tal cual entre las líneas «-- >>>>> …» y «-- <<<<< …»
-- (en la última parte, desde la «-- >>>>> …» hasta el final).
-- =====================================================================
-- >>>>> desde aquí, c6-banco.sql tal cual (parte 1 de 3) >>>>>
-- (Lo primero, como en c4: el pegado espera un candado como mucho medio
-- segundo. Con la app posteando o leyendo, para con 55P03 («lock
-- timeout»), no se aplica nada y se vuelve a pegar; sin esto, Postgres
-- podía cortar a la app o al pegado con 40P01. Dura lo que dura el pegado,
-- una transacción.)
set local lock_timeout = '500ms';

-- =====================================================================
-- 0 · PRECONDICIONES — solo lee. Si algo falta, no se aplica nada (el SQL
--     Editor manda todo en una petición: la primera excepción deshace el
--     pegado entero).
--   · c1 y c2 (el libro), c3 (los puentes: cobros, devoluciones,
--     proveedores, tarjetas) y c4 (v_asiento_papel con su rama para los
--     papeles de las fases de después, v_papel_fases), DE LA VERSIÓN QUE
--     ESTE ARCHIVO NECESITA: sus marcas (fn_libro_version y
--     fn_estados_version al menos 2026100201, las de la ronda 4;
--     fn_puente_version al menos 2026122401, la de C-F47: «Casar» llama en
--     cada pasada a una función suya). Con uno anterior faltan cosas
--     de verdad (el reparto de c2 que conoce las funciones de aquí y su
--     sellador que no bendice un candado cambiado, la guarda de c3 que deja
--     des-casar un cobro, el papel de los asientos del banco en c4, y los
--     controles de c2 y c4 que no releen en cada llamada lo que este
--     archivo selló, y el de c4 que para por reloj antes del tope de la
--     API): se dice qué volver a pegar.
--   · El libro SANO en sus huellas (el control «triggers» de c2 en verde)
--     y es_dueno(), el candado, como lo selló c2 (su huella «candado», la
--     que mira el control «permisos»): este archivo termina resellando las
--     huellas (sus funciones de la app se vigilan desde c2), y encima de
--     una guarda tocada o de un candado cambiado los bendeciría.
--   · Si ya hay una tabla con el nombre de una de este archivo, tiene que
--     ser la de este archivo.
--   · Nada AJENO colgado de las vistas de este archivo (una vista o una
--     función de otro que las lea o que devuelva su fila): al pegarlo se
--     borran y se rehacen, y se lo llevarían por delante (como c4).
-- =====================================================================
-- Lo ajeno que depende de las vistas del banco que este archivo borra y
-- rehace (una vista de Edgar o del CPA sobre v_banco_saldos, una función
-- que devuelve «setof v_conciliacion»), o nulo si no hay. Antes el pegado
-- las borraba con «drop view … cascade» y terminaba en verde: solo lo
-- decían dos NOTICE que el SQL Editor no enseña. Ahora no se toca nada y
-- se dicen (MX000), como en c4 (fn_estados_vistas_ajenas). v_papel_fases
-- no está en la lista: se rehace con «create or replace» (v_asiento_papel
-- de c4 depende de ella) y no se borra. La usan la precondición de abajo y
-- c6-pruebas.
create or replace function public.fn_banco_vistas_ajenas()
returns text
language sql
stable
set search_path = public, pg_temp
as $$
  with c6(v) as (
    select unnest(array['v_banco_movimientos', 'v_banco_bandeja', 'v_banco_saldos', 'v_conciliacion', 'v_conciliacion_partidas',
                        'v_prestamos', 'v_prepagados'])
  )
  select string_agg(distinct x.que, ', ')
    from (select format('la vista %s', dc.oid::regclass) as que
            from pg_depend d
            join pg_rewrite rw on d.classid = 'pg_rewrite'::regclass and rw.oid = d.objid
            join pg_class dc on dc.oid = rw.ev_class
            join pg_class cv on d.refclassid = 'pg_class'::regclass and cv.oid = d.refobjid
           where cv.relnamespace = 'public'::regnamespace and cv.relkind = 'v' and cv.relname in (select c6.v from c6)
             and dc.oid <> cv.oid
             and not (dc.relnamespace = 'public'::regnamespace and dc.relname in (select c6.v from c6))
          union all
          select format('la función %s', f.oid::regprocedure)
            from pg_depend d
            join pg_proc f on d.classid = 'pg_proc'::regclass and f.oid = d.objid
            join pg_class cv on d.refclassid = 'pg_class'::regclass and cv.oid = d.refobjid
           where cv.relnamespace = 'public'::regnamespace and cv.relkind = 'v' and cv.relname in (select c6.v from c6)
          union all
          select format('la función %s', f.oid::regprocedure)
            from pg_depend d
            join pg_proc f on d.classid = 'pg_proc'::regclass and f.oid = d.objid
            join pg_type ty on d.refclassid = 'pg_type'::regclass and ty.oid = d.refobjid
            join pg_class cv on cv.oid = ty.typrelid
           where cv.relnamespace = 'public'::regnamespace and cv.relkind = 'v' and cv.relname in (select c6.v from c6)) x
$$;
revoke execute on function public.fn_banco_vistas_ajenas() from public, anon, authenticated, service_role;

do $$
declare
  v_falta text := '';
  v_ok    boolean;
  v_cand  text;
  r       record;
begin
  -- c1 y c2
  if to_regclass('public.cuentas') is null or to_regclass('public.asientos') is null
     or to_regclass('public.asiento_lineas') is null or to_regclass('public.periodos') is null
     or to_regprocedure('public.fn_postear_interno(jsonb)') is null
     or to_regprocedure('public.fn_reversar_interno(uuid,text,text,jsonb)') is null
     or to_regprocedure('public.fn_libro_huellas_sellar(text)') is null
     or to_regprocedure('public.fn_libro_huellas()') is null or to_regprocedure('public.fn_libro_huellas_calcular()') is null
     or to_regprocedure('public.fn_fecha_miami(timestamptz)') is null then
    v_falta := v_falta || ' · falta el libro: pega antes c1-plan-de-cuentas.sql y c2-libro.sql';
  end if;
  -- c3
  if to_regclass('public.cobros') is null or to_regclass('public.cobros_devoluciones') is null
     or to_regclass('public.proveedores') is null or to_regclass('public.proveedores_alias') is null
     or to_regclass('public.tarjetas') is null or to_regclass('public.puente_cuentas') is null
     or to_regprocedure('public.fn_cobro_registrar(jsonb)') is null
     or to_regprocedure('public.fn_cobro_devolver(uuid,date,text,text)') is null
     or to_regprocedure('public.fn_puente_fecha(date)') is null then
    v_falta := v_falta || ' · faltan los puentes: pega antes c3-puentes.sql';
  end if;
  -- c4
  if to_regclass('public.v_asiento_papel') is null or to_regclass('public.v_papel_fases') is null then
    v_falta := v_falta || ' · faltan los estados (o son de antes de c6: sin v_papel_fases): pega antes c4-estados.sql';
  end if;
  if to_regprocedure('public.es_dueno()') is null or to_regprocedure('auth.uid()') is null then
    v_falta := v_falta || ' · faltan es_dueno() o auth.uid() (¿esto es Supabase?)';
  end if;
  -- Las marcas de versión: se leen de su texto (como hace c4), sin correrlas.
  for r in select q.fn, q.minimo, q.archivo,
                  (select substring(pp.prosrc from '([0-9]{10})')::bigint
                     from pg_proc pp where pp.oid = to_regprocedure('public.' || q.fn)) as v
             from (values ('fn_libro_version()', 2026100201::bigint, 'c2-libro.sql'),
                          ('fn_puente_version()', 2026122401::bigint, 'c3-puentes.sql'),
                          ('fn_estados_version()', 2026100201::bigint, 'c4-estados.sql')) as q(fn, minimo, archivo) loop
    if r.v is null or r.v < r.minimo then
      v_falta := v_falta || format(' · %s es de una versión anterior (%s; hace falta %s o más): vuelve a pegar %s', r.fn,
                                   coalesce(r.v::text, 'sin su marca'), r.minimo, r.archivo);
    end if;
  end loop;
  -- Las tablas de este archivo, si ya existen, son las de este archivo.
  for r in select * from (values ('banco_descriptores', 'patron'), ('archivos_banco', 'sha256'),
                                 ('movimientos_banco', 'desc_norm'), ('movimientos_banco_ids', 'id_externo'),
                                 ('banco_casados', 'deshecho_motivo'), ('banco_casado_lineas', 'casado_id'),
                                 ('conciliaciones', 'saldo_statement'), ('conciliacion_partidas', 'resuelta_en'),
                                 ('prestamos', 'prestamista'), ('prestamo_cuotas', 'saldo_antes'),
                                 ('prepagados', 'cuenta_gasto'), ('prepagados_amortizaciones', 'acumulado'),
                                 ('banco_historial', 'despues'), ('banco_cuentas_personales', 'nombre'),
                                 ('banco_pagadores', 'pagador')) as v(tabla, columna)
            where to_regclass('public.' || v.tabla) is not null
              and not exists (select 1 from information_schema.columns c
                               where c.table_schema = 'public' and c.table_name = v.tabla and c.column_name = v.columna) loop
    v_falta := v_falta || format(' · ya existe una tabla public.%s que NO es la de este archivo', r.tabla);
  end loop;
  if v_falta <> '' then
    raise exception using
      errcode = 'MX000',
      message = 'c6-banco NO se aplicó, no se tocó nada. Falta lo que este archivo da por hecho:' || v_falta,
      hint    = 'El orden de pegado es c1, c2, c3, c4 y después este archivo (pruebas/conta/README.md, §0). c2, c3 y c4 se '
                'vuelven a pegar encima de sí mismos sin tocar el libro.';
  end if;

  -- El libro sano en sus huellas (ver arriba).
  select v.ok into v_ok from public.fn_verificar_cadena() v where v.control = 'triggers';
  if v_ok is distinct from true then
    raise exception using
      errcode = 'MX000',
      message = 'c6-banco NO se aplicó, no se tocó nada: las huellas del libro no son las del último pegado (control '
                'triggers de fn_verificar_cadena en rojo). Este archivo termina resellándolas, y encima de una guarda '
                'tocada la bendeciría.',
      hint    = 'Mira el detalle de select * from fn_verificar_cadena(); vuelve a pegar c2-libro.sql (y c3, c4) y después este '
                'archivo.';
  end if;
  -- Y es_dueno(), el CANDADO que dice quién ve los libros y el banco, igual
  -- que cuando se pegó c2 (su huella «candado»; c2 la vigila en su control
  -- permisos, no en triggers). Antes solo se miraba triggers: con un
  -- es_dueno() cambiado (que dejara entrar también al equipo), volver a
  -- pegar este archivo lo resellaba como bueno, el control permisos volvía a
  -- verde y el equipo leía el banco entero, con el número de la cuenta.
  select string_agg(coalesce(a.objeto, h.objeto), ', ') into v_cand
    from (select * from public.fn_libro_huellas() x where x.tipo = 'candado') h
    full join (select * from public.fn_libro_huellas_calcular() y where y.tipo = 'candado') a on a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_cand is not null then
    raise exception using
      errcode = 'MX000',
      message = format('c6-banco NO se aplicó, no se tocó nada: %s cambió desde que se pegó c2-libro.sql (el candado que dice '
                       'quién ve los libros y el banco; el control permisos de fn_verificar_cadena en rojo). Este archivo '
                       'termina resellando las huellas del libro, y encima de un candado cambiado lo bendeciría.', v_cand),
      hint    = 'Revisa que es_dueno() siga diciendo «solo el dueño activo» (select pg_get_functiondef(''public.es_dueno()''::'
                'regprocedure);); si el cambio es bueno, vuelve a pegar c2-libro.sql (fija su huella nueva) y después este archivo.';
  end if;

  -- Nada ajeno colgado de las vistas de este archivo (ver arriba): si lo
  -- hay, no se toca nada y se dice qué es.
  v_cand := public.fn_banco_vistas_ajenas();
  if v_cand is not null then
    raise exception using
      errcode = 'MX000',
      message = format('c6-banco NO se aplicó, no se tocó nada: %s depende(n) de las vistas de este archivo, que al pegarlo se '
                       'borran y se rehacen (se las llevaría por delante sin avisar).', v_cand),
      hint    = 'Guarda su definición (select pg_get_viewdef(''<vista>''::regclass, true); o pg_get_functiondef), bórralas, pega '
                'este archivo y vuelve a crearlas (pruebas/conta/README.md, §0).';
  end if;

  -- La tabla de las visitas de la app (eventos) no es obligatoria: sin
  -- ella no se propone la obra de un cargo sin ticket, y se dice.
  if to_regclass('public.eventos') is null then
    raise notice 'c6: no hay tabla eventos: la bandeja del banco no propondrá la obra con visita ese día.';
  end if;
end $$;

-- La MARCA de esta versión (AAAAMMDDNN), como las de c2, c3 y c4: la fase
-- que necesite un c6 más nuevo la mira. No lee nada; nadie de la API la
-- ejecuta.
create or replace function public.fn_banco_version()
returns bigint
language sql
immutable
set search_path = public, pg_temp
as $$ select 2027010201::bigint $$;
revoke execute on function public.fn_banco_version() from public, anon, authenticated, service_role;
-- =====================================================================
-- 1 · LAS TABLAS
-- Todas nacen cerradas (el bloque fijo de docs/conta/c*.sql, en 1.9):
-- solo el dueño lee; nadie de la API escribe (todo entra por las
-- funciones de este archivo). Lo que el banco dijo no se edita; lo que
-- cambia (el estado de un movimiento, su casado, una conciliación, una
-- regla, un préstamo, un prepagado) cambia por función y deja su rastro en
-- banco_historial: quién, cuándo, antes y después.
-- Llaves uuid, sin secuencia (como los cobros de c3): c6-pruebas.sql crea
-- y deshace, y una secuencia no se deshace con el rollback.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1.1 · banco_historial — el rastro de todo lo que cambia en el banco: el
-- estado y el casado de cada movimiento, cada casado y des-casado, cada
-- conciliación y sus partidas, cada regla de descriptor, cada préstamo,
-- cuota, prepagado y amortización. Lo escriben solo sus triggers (1.8);
-- no se edita, no se borra, no se trunca.
-- ---------------------------------------------------------------------
create table if not exists public.banco_historial (
  id          uuid        primary key default gen_random_uuid(),
  tabla       text        not null,
  clave       text        not null,
  operacion   text        not null,
  cambiado_el timestamptz not null default clock_timestamp(),
  usuario_id  uuid,
  rol         text        not null,
  antes       jsonb,
  despues     jsonb,
  constraint banco_historial_operacion check (operacion in ('INSERT', 'UPDATE', 'DELETE'))
);
create index if not exists banco_historial_idx on public.banco_historial (tabla, clave, cambiado_el);

-- ---------------------------------------------------------------------
-- 1.2 · banco_descriptores — lo que se reconoce en la descripción de un
-- movimiento (NAME y MEMO, normalizados: mayúsculas, sin puntuación de
-- sobra): la nómina de Gusto, un cargo del banco, los intereses, un retiro
-- de cajero, un Zelle de Edgar, un pago de tarjeta o una transferencia, un
-- cheque devuelto. Son DATOS y no un «if» escondido en una función: los
-- archivos de verdad llegan el 16-oct y cada banco escribe distinto; Edgar
-- (o quien lo ayude) ajusta el patrón con fn_banco_descriptor, con rastro.
-- Un patrón solo NO postea: las reglas fijas (intereses → 4910, cargos →
-- 6130) piden además el tipo del banco (TRNTYPE) y el signo; lo demás
-- propone y espera a Edgar.
--   patron  expresión regular de Postgres, sin distinguir mayúsculas;
--   cuenta  la cuenta a la que va (o que se propone): 6130 los cargos,
--           4910 los intereses que paga el banco, 7100 los de la tarjeta.
-- ---------------------------------------------------------------------
create table if not exists public.banco_descriptores (
  clave        text        primary key,
  patron       text        not null,
  cuenta       text        references public.cuentas (codigo),
  para         text        not null,
  notas        text,
  cambiado_por uuid,
  cambiado_rol text,
  cambiado_el  timestamptz not null default now(),
  constraint banco_descriptores_clave check (clave in ('nomina', 'cargo_banco', 'interes', 'interes_tarjeta', 'cajero',
                                                        'zelle_edgar', 'transferencia', 'pago_tarjeta', 'pago_recibido',
                                                        'cheque_devuelto')),
  constraint banco_descriptores_patron check (btrim(patron) <> '')
);
-- (Encima de una versión anterior: la clave pago_recibido, el lado de la
-- tarjeta de su pago. Solo si falta: sin pedir el candado de la tabla
-- cuando ya está.)
do $$
begin
  if not exists (select 1 from pg_constraint k
                  where k.conrelid = 'public.banco_descriptores'::regclass and k.conname = 'banco_descriptores_clave'
                    and pg_get_constraintdef(k.oid) like '%pago_recibido%') then
    alter table public.banco_descriptores drop constraint if exists banco_descriptores_clave;
    alter table public.banco_descriptores add constraint banco_descriptores_clave
      check (clave in ('nomina', 'cargo_banco', 'interes', 'interes_tarjeta', 'cajero', 'zelle_edgar', 'transferencia', 'pago_tarjeta',
                       'pago_recibido', 'cheque_devuelto'));
  end if;
end $$;

-- ---------------------------------------------------------------------
-- 1.2b · banco_cuentas_personales — (ronda 4b) las cuentas PERSONALES de
-- Edgar (el accionista) que él da de alta A PROPÓSITO, por sus 4 últimos:
-- su cuenta de Chase ····7781, una de ahorro en otro banco. Es lo único
-- que hace de un número «la cuenta personal de Edgar». El dinero que va y
-- viene de una de ellas es patrimonio del accionista (2900 préstamo del
-- accionista, 3100 aportación, 3200 distribución, 1130 préstamo al
-- accionista): en una S-corp cuenta para su base y sus distribuciones, y
-- solo cuando el banco nombra una cuenta dada de alta aquí sus botones
-- entran sin motivo. Un número que el banco todavía no conoce (la reserva
-- 1030 recién abierta antes de su primer estado de cuenta, una tarjeta
-- nueva, la línea de crédito, un préstamo, una cuenta de ahorro en otro
-- banco) NO es personal por defecto: se reconoce como cuenta propia (su
-- estado de cuenta, el lote que lo confirma, fn_tarjeta_alta o el mapeo
-- de QuickBooks) o se pregunta, con su motivo. Antes todo número que no
-- era de la empresa se daba por personal: el primer pase a la reserva
-- salía «distribución · 3200» sin motivo, y el depósito desde la personal
-- del mismo monto que una factura dejaba el control en rojo al pulsar su
-- botón. Se da de alta (y de baja, con su motivo) con
-- fn_banco_cuenta_personal, desde el SQL Editor; queda en banco_historial,
-- y el control la mira (cuadre 53) como a los descriptores.
-- ---------------------------------------------------------------------
create table if not exists public.banco_cuentas_personales (
  ultimos4     text        primary key,
  nombre       text        not null,
  activa       boolean     not null default true,
  motivo       text,
  creado_por   uuid,
  creado_rol   text,
  creado_el    timestamptz not null default now(),
  cambiado_por uuid,
  cambiado_rol text,
  cambiado_el  timestamptz,
  constraint banco_cuentas_personales_ultimos4 check (ultimos4 ~ '^[0-9]{4}$'),
  constraint banco_cuentas_personales_nombre   check (btrim(nombre) <> ''),
  constraint banco_cuentas_personales_baja     check (activa or coalesce(btrim(motivo), '') <> '')
);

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
-- 1.3 · archivos_banco — cada archivo (o lote de filas) que entró, ENTERO:
-- su texto tal cual llegó y su sha256 (el respaldo permanente de §5.5 del
-- plan: el importador de archivo se queda para siempre). El mismo sha256
-- no se vuelve a leer. No se edita ni se borra.
--   cuenta         la cuenta del plan (1010, 1030, 2100-2013…)
--   ultimos4       los 4 últimos del número de cuenta del archivo (ACCTID)
--   formato        ofx_sgml (OFX 1.x), ofx_xml (OFX 2.x), plaid, csv, mano
--   desde, hasta   el período que dice el archivo (DTSTART, DTEND)
--   saldo, saldo_al el saldo final que trae (LEDGERBAL: BALAMT y DTASOF),
--                  TAL CUAL: en una tarjeta, lo que se debe va en negativo
--                  (el mismo signo que el libro: 2100-x es acreedora)
--   filas_leidas = filas_nuevas + filas_repetidas + filas_fuera (las
--                  pendientes de Plaid, que nunca entran)
--   duplicados_posibles  cuántas entraron marcadas «posible duplicado»
--   avisos         lo que se vio raro y no para la importación
--   cuenta_confirmada  Edgar dijo, a sabiendas, que un número de cuenta
--                  distinto del de siempre es de esta cuenta (el banco se
--                  lo cambió): sin eso, un estado de cuenta de OTRA cuenta
--                  no entra (MX004). Los archivos OFX (su ACCTID) y los
--                  confirmados son los que dicen de quién es un número.
--   retirado_el, retirado_por, retirado_rol, retirado_motivo  (ronda 4) el
--                  archivo que entró a la cuenta EQUIVOCADA (el QFX de Chase
--                  subido a la reserva): fn_banco_archivo_retirar, desde el
--                  SQL Editor, con su motivo. No se borra ni cambia lo que
--                  dijo el banco: sus movimientos quedan ignorados (con el
--                  motivo), y el archivo deja de contar para su cuenta (su
--                  saldo, su número, su sha256: se puede subir otra vez a
--                  la buena). Antes no tenía vuelta.
-- ---------------------------------------------------------------------
create table if not exists public.archivos_banco (
  id                  uuid          primary key default gen_random_uuid(),
  cuenta              text          not null references public.cuentas (codigo),
  ultimos4            text,
  nombre              text,
  formato             text          not null,
  sha256              text          not null,
  texto               text          not null,
  desde               date,
  hasta               date,
  saldo               numeric(14,2),
  saldo_al            date,
  moneda              text,
  filas_leidas        int           not null,
  filas_nuevas        int           not null,
  filas_repetidas     int           not null,
  filas_fuera         int           not null default 0,
  duplicados_posibles int           not null default 0,
  avisos              jsonb         not null default '[]'::jsonb,
  importado_por       uuid,
  importado_rol       text          not null default current_user,
  importado_el        timestamptz   not null default now(),
  constraint archivos_banco_sha_forma check (sha256 ~ '^[0-9a-f]{64}$'),
  constraint archivos_banco_formato   check (formato in ('ofx_sgml', 'ofx_xml', 'plaid', 'csv', 'mano')),
  constraint archivos_banco_filas     check (filas_leidas = filas_nuevas + filas_repetidas + filas_fuera
                                             and filas_nuevas >= 0 and filas_repetidas >= 0 and filas_fuera >= 0),
  constraint archivos_banco_avisos    check (jsonb_typeof(avisos) = 'array')
);
create index if not exists archivos_banco_cuenta_idx on public.archivos_banco (cuenta, saldo_al);
-- (Columnas nuevas de esta versión: encima de una anterior se añaden, y
-- solo si faltan, sin pedir el candado de la tabla cuando ya están.)
do $$
begin
  if not exists (select 1 from information_schema.columns c
                  where c.table_schema = 'public' and c.table_name = 'archivos_banco' and c.column_name = 'cuenta_confirmada') then
    alter table public.archivos_banco add column cuenta_confirmada boolean not null default false;
  end if;
  -- (Ronda 4: el archivo retirado, y su sha256 único solo entre los vivos:
  -- el que entró a la cuenta equivocada se sube otra vez a la buena.)
  if not exists (select 1 from information_schema.columns c
                  where c.table_schema = 'public' and c.table_name = 'archivos_banco' and c.column_name = 'retirado_el') then
    alter table public.archivos_banco add column retirado_el timestamptz, add column retirado_por uuid,
                                      add column retirado_rol text, add column retirado_motivo text;
  end if;
  if exists (select 1 from pg_constraint k where k.conrelid = 'public.archivos_banco'::regclass and k.conname = 'archivos_banco_sha_unico') then
    alter table public.archivos_banco drop constraint archivos_banco_sha_unico;
  end if;
end $$;
create unique index if not exists archivos_banco_sha_vivo on public.archivos_banco (sha256) where retirado_el is null;

-- ---------------------------------------------------------------------
-- 1.4 · movimientos_banco — UNO por movimiento del banco o de la tarjeta,
-- como lo dijo el banco. Lo que el banco dijo NO cambia (UPDATE o DELETE:
-- MX003); cambian solo su estado y su casado, por función y con rastro.
--   fecha              la fecha contable del banco (DTPOSTED; la de Plaid)
--   fecha_transaccion  la de la compra, si viene (DTUSER)
--   periodo            'AAAA-MM' de fecha (por aquí filtran las vistas)
--   monto              CON EL SIGNO DEL BANCO: negativo sale, positivo
--                      entra. En una tarjeta: negativo = cargo, positivo =
--                      pago o abono. Es también el signo de su línea en el
--                      libro (en 1010 un depósito es debe; en 2100-x un
--                      cargo es haber): la línea del asiento en la cuenta
--                      del movimiento tiene su mismo monto.
--   tipo_banco, cheque, descripcion, memo: TRNTYPE, CHECKNUM, NAME y MEMO
--                      tal cual (las entidades como &amp; ya resueltas)
--   desc_norm          la descripción normalizada (la llave y las reglas)
--   origen, id_externo por dónde entró (archivo, plaid, csv, mano) y con
--                      qué id (FITID, el id de Plaid): todos sus ids, en
--                      movimientos_banco_ids
--   llave              la llave determinista: md5 de cuenta, fecha, monto,
--                      descripción normalizada y n, la ocurrencia de esos
--                      cuatro entre los movimientos iguales (dos cafés
--                      iguales el mismo día son 1 y 2). Única por cuenta.
--   archivo_id, fila   de qué archivo y en qué lugar
--   posible_duplicado_de  entró con otro id pero parece ese movimiento
--                      (misma cuenta y monto, fechas a 3 días o menos, otra
--                      descripción): espera a que Edgar diga si es el
--                      mismo (fn_banco_duplicado), nunca en silencio
--   estado             pendiente (espera, con su motivo y su propuesta),
--                      casado (con su papel o su asiento), en_transito
--                      (casado con una transferencia cuyo otro lado
--                      todavía no llegó) o ignorado (con su motivo: en
--                      cero, de antes del corte, un duplicado confirmado,
--                      lo que no es de la empresa)
--   casado_*           el casado vigente (banco_casados), repetido aquí para
--                      leerlo de una vez: clase, referencia, asiento, regla,
--                      si fue automático, quién y cuándo
--   sello              el md5 de lo que dijo el banco (sus campos, su llave,
--                      su archivo y su fila, y el sha256 del archivo), puesto
--                      al entrar (fn_banco_sello). Lo que no se puede
--                      impedir se detecta: un movimiento cambiado con las
--                      guardas apagadas ya no da su sello, y el control lo
--                      dice en rojo en el período que pinta (y
--                      fn_banco_verificar lo compara, además, con su archivo
--                      fila por fila: también lo que se borró)
-- ---------------------------------------------------------------------
create table if not exists public.movimientos_banco (
  id                   uuid          primary key default gen_random_uuid(),
  cuenta               text          not null references public.cuentas (codigo),
  ultimos4             text,
  fecha                date          not null,
  fecha_transaccion    date,
  periodo              text          generated always as
                                       (lpad(extract(year from fecha)::int::text, 4, '0') || '-'
                                        || lpad(extract(month from fecha)::int::text, 2, '0')) stored,
  monto                numeric(14,2) not null,
  tipo_banco           text,
  cheque               text,
  descripcion          text,
  memo                 text,
  desc_norm            text          not null,
  origen               text          not null,
  id_externo           text,
  llave                text          not null,
  archivo_id           uuid          not null references public.archivos_banco (id),
  fila                 int           not null,
  posible_duplicado_de uuid          references public.movimientos_banco (id),
  importado_el         timestamptz   not null default now(),
  estado               text          not null default 'pendiente',
  estado_motivo        text,
  propuesta            jsonb,
  duplicado            text,
  casado_id            uuid,
  casado_clase         text,
  casado_ref           text,
  asiento_id           uuid          references public.asientos (id),
  casado_regla         text,
  casado_auto          boolean,
  casado_por           uuid,
  casado_el            timestamptz,
  cambiado_el          timestamptz,
  sello                text,
  constraint movimientos_banco_origen   check (origen in ('archivo', 'plaid', 'csv', 'mano')),
  constraint movimientos_banco_estado   check (estado in ('pendiente', 'casado', 'en_transito', 'ignorado')),
  constraint movimientos_banco_casado   check ((estado in ('casado', 'en_transito')) = (casado_id is not null)),
  constraint movimientos_banco_ignorado check (estado <> 'ignorado' or coalesce(btrim(estado_motivo), '') <> ''),
  constraint movimientos_banco_duplicado check (duplicado is null or duplicado in ('es_el_mismo', 'no_es_el_mismo')),
  constraint movimientos_banco_fila     check (fila >= 1)
);
-- (Encima de una versión anterior: el sello; los que ya estaban se sellan
-- más abajo, con la guarda puesta.)
do $$
begin
  if not exists (select 1 from information_schema.columns c
                  where c.table_schema = 'public' and c.table_name = 'movimientos_banco' and c.column_name = 'sello') then
    alter table public.movimientos_banco add column sello text;
  end if;
end $$;
-- (La llave única es la llave sola: ya lleva la cuenta dentro, en su md5.
-- Con la cuenta delante, y la tabla «vacía» para el planificador —las
-- estadísticas de después de un rollback grande, como los de las
-- pruebas—, cada búsqueda por fila del importador elegía este índice por
-- la cuenta sola y recorría la cuenta entera: un archivo de 3.000 después
-- de otros tardaba de 3 a 12 s en vez de 1,5, y la prueba 53 salía en rojo
-- al correr c6-pruebas dos veces seguidas. Si ya estaba con la cuenta, se
-- rehace una vez.)
do $$
begin
  if coalesce(pg_get_indexdef(to_regclass('public.movimientos_banco_llave_unica')) !~ '[(]llave[)]$', false) then
    drop index public.movimientos_banco_llave_unica;
  end if;
end $$;
create unique index if not exists movimientos_banco_llave_unica on public.movimientos_banco (llave);
create index if not exists movimientos_banco_cuenta_fecha_idx on public.movimientos_banco (cuenta, fecha, monto);
create index if not exists movimientos_banco_periodo_idx      on public.movimientos_banco (periodo);
create index if not exists movimientos_banco_pendientes_idx   on public.movimientos_banco (cuenta, fecha) where estado = 'pendiente';
create index if not exists movimientos_banco_archivo_idx      on public.movimientos_banco (archivo_id);
create index if not exists movimientos_banco_asiento_idx      on public.movimientos_banco (asiento_id) where asiento_id is not null;
create index if not exists movimientos_banco_duplicado_idx    on public.movimientos_banco (posible_duplicado_de)
  where posible_duplicado_de is not null;
-- (Del asiento a su movimiento: v_papel_fases busca el papel por el texto
-- de asientos.origen_id.)
create index if not exists movimientos_banco_id_texto_idx     on public.movimientos_banco ((id::text));

-- ---------------------------------------------------------------------
-- 1.5 · movimientos_banco_ids — cada id con que el banco (o Plaid) nombró
-- a un movimiento: el FITID del archivo, el id de Plaid. El mismo
-- movimiento visto por archivo y por Plaid tiene dos, y entró UNA vez.
-- Único por cuenta, origen e id: el mismo id otra vez es el mismo
-- movimiento (el archivo importado dos veces, o dos que se solapan). No
-- se edita ni se borra. (Ronda 4: también «quitada:<id>», la marca de que
-- el archivo o el lote de su archivo_id dijo que ese movimiento se quita:
-- CORRECTACTION DELETE, o las «quitadas» de Plaid.)
-- ---------------------------------------------------------------------
create table if not exists public.movimientos_banco_ids (
  cuenta        text        not null,
  origen        text        not null,
  id_externo    text        not null,
  movimiento_id uuid        not null references public.movimientos_banco (id),
  archivo_id    uuid        not null references public.archivos_banco (id),
  visto_el      timestamptz not null default now(),
  constraint movimientos_banco_ids_pk primary key (cuenta, origen, id_externo),
  constraint movimientos_banco_ids_origen check (origen in ('archivo', 'plaid', 'csv', 'mano'))
);
create index if not exists movimientos_banco_ids_mov_idx on public.movimientos_banco_ids (movimiento_id);
-- (Ronda 4: la marca de lo que el banco borró o Plaid quitó, «quitada:<id>»,
-- con el archivo que lo dijo. Son pocas: la bandeja y el control las buscan
-- por aquí.)
create index if not exists movimientos_banco_ids_quitada_idx on public.movimientos_banco_ids (movimiento_id)
  where id_externo like 'quitada:%';

-- ---------------------------------------------------------------------
-- 1.6 · banco_casados — cada vez que un movimiento se casa con lo que lo
-- explica en el libro, y cada vez que se des-casa (la misma fila, cerrada
-- con su motivo). Uno VIVO por movimiento.
--   clase       recibo (el ticket que ya entró por c3), cobro, devolucion
--               (un cheque devuelto, c3), transferencia (el mismo dinero
--               en dos cuentas propias: un asiento), pago_proveedor,
--               cuota_prestamo, regla (4910, 6130: las fijas), clasificado
--               (lo que Edgar clasificó), asiento (una línea que ya estaba
--               en el libro: un asiento a mano, la nómina de f11),
--               apertura (una partida en tránsito de la era QuickBooks, de
--               la conciliación de apertura: sin asiento propio)
--   referencia  el papel: el id del recibo, del cobro, de la devolución,
--               del proveedor, de la cuota, la partida de la apertura…
--   asiento_id  el asiento (nulo solo en la clase apertura)
--   posteado    true si ESTE casado posteó su asiento (transferencia,
--               pago a proveedor, cuota, regla, clasificado): al
--               des-casar se reversa (fn_reversar_interno, con el motivo,
--               y queda enlazado en reverso_id). Los demás (el ticket, el
--               cobro, la devolución, un asiento que ya estaba) solo se
--               sueltan: su asiento es de su papel.
--   regla       por qué regla (R1…R10, o «Edgar eligió») y automatico
-- Las líneas del libro que casa, en banco_casado_lineas.
-- ---------------------------------------------------------------------
create table if not exists public.banco_casados (
  id              uuid        primary key default gen_random_uuid(),
  movimiento_id   uuid        not null references public.movimientos_banco (id),
  clase           text        not null,
  referencia      text,
  asiento_id      uuid        references public.asientos (id),
  posteado        boolean     not null default false,
  regla           text        not null,
  automatico      boolean     not null,
  motivo          text,
  casado_por      uuid,
  casado_rol      text,
  casado_el       timestamptz,
  deshecho_el     timestamptz,
  deshecho_por    uuid,
  deshecho_rol    text,
  deshecho_motivo text,
  reverso_id      uuid        references public.asientos (id),
  otro_lado       jsonb,
  constraint banco_casados_clase    check (clase in ('recibo', 'cobro', 'devolucion', 'transferencia', 'pago_proveedor',
                                                     'cuota_prestamo', 'regla', 'clasificado', 'asiento', 'apertura')),
  constraint banco_casados_asiento  check ((clase = 'apertura') = (asiento_id is null)),
  constraint banco_casados_deshecho check ((deshecho_el is null) = (deshecho_motivo is null)
                                           and (deshecho_motivo is null or btrim(deshecho_motivo) <> ''))
);
-- (Ronda 4d) otro_lado: lo que decía el banco del otro lado AL CASARLO (EL
-- CRITERIO, fn_banco_otro_lado: una cuenta de la empresa, la personal de
-- Edgar dada de alta, un número que no se conocía…), para el rastro y para
-- EL CONTROL: lo casado con la cuenta personal de Edgar cuando lo era no
-- se pone en rojo si después la da de baja (la cerró). Y su motivo (el de
-- arriba) se puede escribir UNA vez después, en un casado vivo que no lo
-- tenía (fn_banco_casar_con con {"casado": …}: «es correcto, por esto»),
-- con su rastro. Encima de una versión anterior, la columna se añade al
-- final (vacía en lo ya casado: vale lo que dice el banco hoy).
do $$
begin
  if not exists (select 1 from information_schema.columns c
                  where c.table_schema = 'public' and c.table_name = 'banco_casados' and c.column_name = 'otro_lado') then
    alter table public.banco_casados add column otro_lado jsonb;
  end if;
end $$;
create unique index if not exists banco_casados_vivo_unico on public.banco_casados (movimiento_id) where deshecho_el is null;
create index if not exists banco_casados_asiento_idx on public.banco_casados (asiento_id) where asiento_id is not null;
create index if not exists banco_casados_mov_idx on public.banco_casados (movimiento_id);

-- ---------------------------------------------------------------------
-- 1.7 · banco_casado_lineas — las líneas del libro que explica cada
-- casado: su suma es el monto del movimiento (con su signo), y todas son
-- de la cuenta del movimiento. Una línea del libro casa con UN movimiento
-- vivo (índice único): el mismo ticket no paga dos cargos.
-- ---------------------------------------------------------------------
create table if not exists public.banco_casado_lineas (
  casado_id  uuid          not null references public.banco_casados (id),
  asiento_id uuid          not null,
  orden      int           not null,
  cuenta     text          not null,
  monto      numeric(14,2) not null,
  vigente    boolean       not null default true,
  constraint banco_casado_lineas_pk primary key (casado_id, asiento_id, orden),
  constraint banco_casado_lineas_linea foreign key (asiento_id, orden) references public.asiento_lineas (asiento_id, orden)
);
create unique index if not exists banco_casado_lineas_viva_unica on public.banco_casado_lineas (asiento_id, orden) where vigente;

-- ---------------------------------------------------------------------
-- 1.8 · conciliaciones y conciliacion_partidas — la conciliación de
-- verdad, no la igualdad (f06): saldo en libros = saldo del statement +
-- depósitos en tránsito − cargos en circulación. Una por cuenta y fecha
-- de corte (un banco, a fin de mes; una tarjeta, a su fecha de corte).
--   saldo_statement  el que escribe Edgar, COMO LO DICE EL STATEMENT: en
--                    un banco, lo que hay; en una tarjeta, lo que se debe
--                    (en positivo)
--   saldo_archivo    el del archivo con saldo a esa misma fecha (LEDGERBAL,
--                    pasado a la forma del statement); si los dos están y
--                    no dicen lo mismo, se dice
--   saldo_banco      el que vale, con el signo del libro (en una tarjeta,
--                    lo que se debe en negativo)
--   saldo_libros     las líneas de la cuenta hasta la fecha de corte
--   depositos_transito, cargos_circulacion  lo que está en el libro y el
--                    banco todavía no trae (en positivo los dos)
--   sin_casar_banco  lo que el banco trae y el libro no (con su signo):
--                    BLOQUEA la confirmación
--   diferencia       saldo_libros − (saldo_banco + depósitos en tránsito −
--                    cargos en circulación − sin_casar_banco): 0.00 para
--                    confirmar
--   estado           abierta (se recalcula con fn_conciliar) o confirmada
--                    (no se toca; reabrir con motivo deja rastro)
--   hash_partidas    el sha256 de sus partidas al confirmar
--   tipo             normal, o apertura (la del 30-sep, con las partidas
--                    en tránsito de la era QuickBooks escritas a mano)
-- Las partidas son lo que no casa a esa fecha: del lado del libro (una
-- línea sin su movimiento, o una partida de la apertura todavía sin
-- llegar), con su clase (depósito en tránsito, cheque o cargo en
-- circulación, error) y su motivo; y del lado del banco (un movimiento sin
-- su línea), que BLOQUEA. Dos clases más: del lado del libro,
-- «posible_duplicado» (un ticket que llegó después de clasificar su
-- cargo: el gasto estaría dos veces; BLOQUEA hasta que se resuelva o
-- Edgar diga con su motivo que es otra compra), y del lado del banco,
-- «en_libros_despues» (un movimiento casado con el asiento de un papel de
-- ANTES del corte que se contabilizó el día 1 del mes siguiente porque su
-- mes estaba cerrado: explicado, no bloquea). Cuando el banco por fin
-- trae la del libro, la partida dice en qué conciliación y con qué
-- movimiento (resuelta_*).
--   n_dudosas  cuántas partidas «posible_duplicado» tiene (bloquean)
--   saldo_motivo, saldo_documento  por qué vale el saldo que escribió
--              Edgar cuando el archivo del banco dice OTRO a esa misma
--              fecha, y con qué documento (el PDF del statement): sin los
--              dos, no se confirma (fn_conciliacion_saldo, desde el SQL
--              Editor). Antes bastaba con teclear el saldo de libros para
--              «cuadrar» un mes que el banco no cuadraba, y quedaba un aviso
--              que nadie leía
--   n_pide_motivo  cuántas cosas piden todavía su motivo escrito antes de
--              confirmar: el saldo de arriba, y cada partida de la
--              conciliación de apertura que lleva más de 30 días sin llegar
--              (fn_conciliacion_partida). Bloquean, como n_dudosas
--   falta      lo que falta para confirmarla, en palabras (lo mismo que
--              devuelve fn_conciliar), guardado al recalcularla: la
--              pantalla lo lee de v_conciliacion (ronda 4)
--   desde_corte  (14-dic-2026, C-D11) el saldo del statement SALIÓ DEL
--              CORTE: la tarjeta corta a mitad de mes y el cierre pide la
--              conciliación al último día, así que el saldo escrito es el
--              del statement del corte más lo que el banco trajo después,
--              hasta la fecha de esta conciliación (fn_conciliacion_corte,
--              por fn_conciliar). Aquí queda ese cálculo: el corte y su
--              saldo (y el archivo, si se eligió), cada movimiento que se
--              sumó (su id, su fecha, su monto y su descripción en corto),
--              cuántos, su suma, el saldo que dio y la huella de esos
--              movimientos. Con él van escritos el motivo y el documento
--              (saldo_motivo, saldo_documento). Es PROVISIONAL: lo
--              confirma el statement siguiente (v_conciliacion lo dice), y
--              si el banco trae después otro movimiento de esas fechas, la
--              conciliación pide calcularlo otra vez. Escribir otro saldo
--              lo quita, con el motivo y el documento. Nulo en las demás
-- ---------------------------------------------------------------------
create table if not exists public.conciliaciones (
  id                  uuid          primary key default gen_random_uuid(),
  cuenta              text          not null references public.cuentas (codigo),
  fecha_corte         date          not null,
  tipo                text          not null default 'normal',
  saldo_statement     numeric(14,2),
  saldo_archivo       numeric(14,2),
  archivo_id          uuid          references public.archivos_banco (id),
  saldo_banco         numeric(14,2),
  saldo_libros        numeric(14,2),
  depositos_transito  numeric(14,2),
  cargos_circulacion  numeric(14,2),
  sin_casar_banco     numeric(14,2),
  n_sin_casar         int,
  n_transito          int,
  n_alarmas           int,
  n_dudosas           int,
  diferencia          numeric(14,2),
  estado              text          not null default 'abierta',
  motivo              text,
  calculada_el        timestamptz,
  creada_por          uuid,
  creada_rol          text,
  creada_el           timestamptz,
  confirmada_por      uuid,
  confirmada_rol      text,
  confirmada_el       timestamptz,
  hash_partidas       text,
  reabierta_por       uuid,
  reabierta_rol       text,
  reabierta_el        timestamptz,
  reabierta_motivo    text,
  constraint conciliaciones_unica  unique (cuenta, fecha_corte),
  constraint conciliaciones_tipo   check (tipo in ('normal', 'apertura')),
  constraint conciliaciones_estado check (estado in ('abierta', 'confirmada')),
  constraint conciliaciones_confirmada check (estado <> 'confirmada'
                                              or (confirmada_el is not null and hash_partidas is not null and diferencia = 0))
);

create table if not exists public.conciliacion_partidas (
  id                     uuid          primary key default gen_random_uuid(),
  conciliacion_id        uuid          not null references public.conciliaciones (id),
  lado                   text          not null,
  clase                  text          not null,
  asiento_id             uuid          references public.asientos (id),
  orden                  int,
  movimiento_id          uuid          references public.movimientos_banco (id),
  apertura_partida_id    uuid          references public.conciliacion_partidas (id),
  fecha                  date          not null,
  monto                  numeric(14,2) not null,
  descripcion            text,
  cheque                 text,
  motivo                 text,
  dias                   int,
  alarma                 boolean       not null default false,
  explicacion            text,
  pareja                 jsonb,
  resuelta_en            uuid          references public.conciliaciones (id),
  resuelta_por_movimiento uuid         references public.movimientos_banco (id),
  resuelta_el            timestamptz,
  constraint conciliacion_partidas_lado  check (lado in ('libro', 'banco')),
  constraint conciliacion_partidas_clase check (clase in ('deposito_en_transito', 'cargo_en_circulacion', 'error', 'posible_duplicado',
                                                          'sin_casar', 'en_libros_despues')),
  constraint conciliacion_partidas_forma check ((lado = 'banco') = (clase in ('sin_casar', 'en_libros_despues'))
                                                and (lado <> 'banco' or movimiento_id is not null)),
  constraint conciliacion_partidas_monto check (monto <> 0)
);
-- (Encima de una versión anterior: las dos clases nuevas en sus reglas, y
-- la cuenta de las dudosas. Solo si faltan: sin pedir el candado de la
-- tabla cuando ya están.)
do $$
begin
  if not exists (select 1 from pg_constraint k
                  where k.conrelid = 'public.conciliacion_partidas'::regclass and k.conname = 'conciliacion_partidas_clase'
                    and pg_get_constraintdef(k.oid) like '%en_libros_despues%') then
    alter table public.conciliacion_partidas drop constraint if exists conciliacion_partidas_clase;
    alter table public.conciliacion_partidas add constraint conciliacion_partidas_clase
      check (clase in ('deposito_en_transito', 'cargo_en_circulacion', 'error', 'posible_duplicado', 'sin_casar', 'en_libros_despues'));
  end if;
  if not exists (select 1 from pg_constraint k
                  where k.conrelid = 'public.conciliacion_partidas'::regclass and k.conname = 'conciliacion_partidas_forma'
                    and pg_get_constraintdef(k.oid) like '%en_libros_despues%') then
    alter table public.conciliacion_partidas drop constraint if exists conciliacion_partidas_forma;
    alter table public.conciliacion_partidas add constraint conciliacion_partidas_forma
      check ((lado = 'banco') = (clase in ('sin_casar', 'en_libros_despues')) and (lado <> 'banco' or movimiento_id is not null));
  end if;
  if not exists (select 1 from information_schema.columns c
                  where c.table_schema = 'public' and c.table_name = 'conciliaciones' and c.column_name = 'n_dudosas') then
    alter table public.conciliaciones add column n_dudosas int;
  end if;
  -- (Esta versión: el saldo del statement que no dice lo mismo que el
  -- archivo del banco vale solo con su motivo y su documento, y cuántas
  -- cosas de la conciliación piden todavía su motivo; ver 6.)
  if not exists (select 1 from information_schema.columns c
                  where c.table_schema = 'public' and c.table_name = 'conciliaciones' and c.column_name = 'saldo_motivo') then
    alter table public.conciliaciones add column saldo_motivo text;
  end if;
  if not exists (select 1 from information_schema.columns c
                  where c.table_schema = 'public' and c.table_name = 'conciliaciones' and c.column_name = 'saldo_documento') then
    alter table public.conciliaciones add column saldo_documento text;
  end if;
  if not exists (select 1 from information_schema.columns c
                  where c.table_schema = 'public' and c.table_name = 'conciliaciones' and c.column_name = 'n_pide_motivo') then
    alter table public.conciliaciones add column n_pide_motivo int;
  end if;
  -- (Ronda 4: lo que falta para confirmarla, en palabras, como lo dice
  -- fn_conciliar: v_conciliacion lo enseña. Nula en las de antes hasta que
  -- se recalculen; una confirmada no se toca.)
  if not exists (select 1 from information_schema.columns c
                  where c.table_schema = 'public' and c.table_name = 'conciliaciones' and c.column_name = 'falta') then
    alter table public.conciliaciones add column falta text;
  end if;
  -- (14-dic-2026, C-D11: el saldo que salió del corte, ver arriba. Nula en
  -- las de antes; una confirmada no se toca.)
  if not exists (select 1 from information_schema.columns c
                  where c.table_schema = 'public' and c.table_name = 'conciliaciones' and c.column_name = 'desde_corte') then
    alter table public.conciliaciones add column desde_corte jsonb;
  end if;
end $$;
create index if not exists conciliacion_partidas_conc_idx  on public.conciliacion_partidas (conciliacion_id);
create index if not exists conciliacion_partidas_linea_idx on public.conciliacion_partidas (asiento_id, orden) where asiento_id is not null;
create index if not exists conciliacion_partidas_mov_idx   on public.conciliacion_partidas (movimiento_id) where movimiento_id is not null;
-- (La llave foránea a la partida de la apertura: al recalcular se borran
-- partidas, y sin este índice cada borrado recorría la tabla entera.)
create index if not exists conciliacion_partidas_ap_idx    on public.conciliacion_partidas (apertura_partida_id)
  where apertura_partida_id is not null;

-- ---------------------------------------------------------------------
-- 1.9 · prestamos y prestamo_cuotas.
--   tasa_anual   en por ciento (6.99 = 6,99 % al año)
--   cuenta       donde baja el capital de cada cuota (2520, la porción
--                corriente); cuenta_largo, la de largo plazo (2530): el
--                reparto entre las dos (lo que vence en los próximos 12
--                meses) lo enseña v_prestamos y lo postea el cierre (f08)
--   saldo_inicial, saldo_inicial_al  lo que se debía al empezar el libro
--                (el statement al 30-sep; o el principal, si el préstamo
--                es posterior)
--   descriptor   expresión regular para reconocer su pago en el banco
--   cuotas_al_anio  (ronda 5) cuántas cuotas tiene el año: 12 mensual, 52
--                semanal, 26 cada dos semanas, 24 quincenal (dos al mes), 6,
--                4, 2, 1. La fórmula parte el interés por período (tasa /
--                cuotas_al_anio), la porción corriente es el capital de las
--                próximas cuotas_al_anio cuotas y «a días de la cuota
--                anterior» se mide con el período. Las de antes: 12.
--   plazo_meses  el número de cuotas del préstamo (el nombre viene de los
--                mensuales: 84 en uno de siete años; en uno semanal, sus
--                semanas). dia_pago, el día del mes de la cuota en uno
--                mensual; en los demás, el del primer pago, y solo se
--                guarda. Ninguno de los dos entra en una cifra.
-- Cada cuota es un papel (prestamo_cuotas): su fecha, lo pagado, la
-- partición capital/interés y de dónde salió (la fórmula, o el statement
-- del prestamista, que manda), el saldo antes y después, su asiento y su
-- movimiento del banco (movimiento_id: la registrada antes que el banco lo
-- toma al casarla y lo suelta al des-casarla; ronda 5). Una cuota no se
-- edita: se anula (des-casando su movimiento; sin él, con
-- fn_prestamo_cuota_anular, de la última hacia atrás) y se registra la
-- buena.
-- ---------------------------------------------------------------------
create table if not exists public.prestamos (
  id               uuid          primary key default gen_random_uuid(),
  prestamista      text          not null,
  descripcion      text,
  principal        numeric(14,2) not null,
  tasa_anual       numeric(8,4)  not null,
  cuota            numeric(14,2) not null,
  primer_pago      date          not null,
  dia_pago         int           not null,
  plazo_meses      int,
  cuenta           text          not null references public.cuentas (codigo),
  cuenta_largo     text          references public.cuentas (codigo),
  cuenta_interes   text          not null references public.cuentas (codigo),
  cuenta_banco     text          not null references public.cuentas (codigo),
  saldo_inicial    numeric(14,2) not null,
  saldo_inicial_al date          not null,
  descriptor       text,
  estado           text          not null default 'vigente',
  notas            text,
  creado_por       uuid,
  creado_rol       text,
  creado_el        timestamptz   not null default now(),
  cambiado_el      timestamptz,
  cuotas_al_anio   int           not null default 12,
  constraint prestamos_cuotas_al_anio check (cuotas_al_anio in (1, 2, 4, 6, 12, 24, 26, 52)),
  constraint prestamos_prestamista check (btrim(prestamista) <> ''),
  constraint prestamos_montos      check (principal > 0 and cuota > 0 and saldo_inicial >= 0 and saldo_inicial <= principal
                                          and tasa_anual >= 0 and tasa_anual < 100),
  constraint prestamos_dia         check (dia_pago between 1 and 31),
  constraint prestamos_plazo       check (plazo_meses is null or plazo_meses > 0),
  constraint prestamos_estado      check (estado in ('vigente', 'pagado', 'cancelado'))
);

-- (Ronda 5) La columna nueva en una base que ya tenía la tabla: las de
-- antes quedan en 12 (mensuales, como se calculaban).
do $$
begin
  if not exists (select 1 from information_schema.columns c
                  where c.table_schema = 'public' and c.table_name = 'prestamos' and c.column_name = 'cuotas_al_anio') then
    alter table public.prestamos add column cuotas_al_anio int not null default 12;
  end if;
  if not exists (select 1 from pg_constraint k where k.conname = 'prestamos_cuotas_al_anio' and k.conrelid = 'public.prestamos'::regclass) then
    alter table public.prestamos add constraint prestamos_cuotas_al_anio check (cuotas_al_anio in (1, 2, 4, 6, 12, 24, 26, 52));
  end if;
end $$;

create table if not exists public.prestamo_cuotas (
  id             uuid          primary key default gen_random_uuid(),
  prestamo_id    uuid          not null references public.prestamos (id),
  fecha          date          not null,
  monto          numeric(14,2) not null,
  capital        numeric(14,2) not null,
  interes        numeric(14,2) not null,
  fuente         text          not null,
  formula        jsonb,
  saldo_antes    numeric(14,2) not null,
  saldo_despues  numeric(14,2) not null,
  movimiento_id  uuid          references public.movimientos_banco (id),
  asiento_id     uuid          references public.asientos (id),
  motivo         text,
  anulada_el     timestamptz,
  anulada_por    uuid,
  anulada_motivo text,
  creado_por     uuid,
  creado_rol     text,
  creado_el      timestamptz   not null default now(),
  constraint prestamo_cuotas_montos check (monto > 0 and capital >= 0 and interes >= 0 and capital + interes = monto
                                           and saldo_despues = saldo_antes - capital and saldo_despues >= 0),
  constraint prestamo_cuotas_fuente check (fuente in ('formula', 'statement')),
  constraint prestamo_cuotas_anulada check ((anulada_el is null) = (anulada_motivo is null))
);
create index if not exists prestamo_cuotas_prestamo_idx on public.prestamo_cuotas (prestamo_id, fecha);
create unique index if not exists prestamo_cuotas_movimiento_unico on public.prestamo_cuotas (movimiento_id)
  where movimiento_id is not null and anulada_el is null;

-- ---------------------------------------------------------------------
-- 1.10 · prepagados y prepagados_amortizaciones — un seguro o una fianza
-- pagados por adelantado (1410, 1420), que se van al gasto día por día de
-- su cobertura (desde, hasta, ambos incluidos). La prima de WC va a 5015
-- (el burden real, sin obra, c1); GL, auto y sombrilla a 6200; una fianza
-- de una obra, al costo de esa obra. papel_tabla, papel_id: de dónde salió
-- (el recibo, la factura del proveedor o el asiento que la compró).
-- Cada mes amortizado queda en prepagados_amortizaciones: cuánto de cada
-- póliza y en qué asiento. Lo de antes del corte (una póliza del 1-ago)
-- ya lo amortizó QuickBooks: el libro empieza con lo que falta y amortiza
-- desde octubre.
--   saldo_corte  lo que la póliza tenía POR AMORTIZAR al corte: lo que la
--                balanza de QuickBooks dejó en 1410/1420 para ella (el
--                número de la apertura, no uno calculado: QuickBooks suele
--                amortizar 1/12 al mes con un asiento recurrente, no por
--                días). Obligatorio en una póliza que empezó antes del
--                corte; el libro amortiza ESO, día por día, del corte a su
--                fin, y el último día todo lo que falta: 1410 queda en cero
--                al vencer. Si se corrige el monto de la póliza, la
--                diferencia va a lo que falta por amortizar (lo de
--                QuickBooks ya pasó).
-- ---------------------------------------------------------------------
create table if not exists public.prepagados (
  id           uuid          primary key default gen_random_uuid(),
  descripcion  text          not null,
  tipo         text          not null,
  cuenta       text          not null references public.cuentas (codigo),
  cuenta_gasto text          not null references public.cuentas (codigo),
  proyecto_id  text          references public.proyectos (id),
  cost_code    text,
  monto        numeric(14,2) not null,
  desde        date          not null,
  hasta        date          not null,
  saldo_corte  numeric(14,2),
  papel_tabla  text,
  papel_id     text,
  estado       text          not null default 'vigente',
  notas        text,
  creado_por   uuid,
  creado_rol   text,
  creado_el    timestamptz   not null default now(),
  cambiado_el  timestamptz,
  constraint prepagados_descripcion check (btrim(descripcion) <> ''),
  constraint prepagados_tipo        check (tipo in ('seguro', 'fianza', 'otro')),
  constraint prepagados_monto       check (monto > 0),
  constraint prepagados_fechas      check (hasta >= desde),
  constraint prepagados_estado      check (estado in ('vigente', 'cancelado')),
  constraint prepagados_papel       check ((papel_tabla is null) = (papel_id is null)),
  constraint prepagados_saldo_corte check (saldo_corte is null or (saldo_corte >= 0 and saldo_corte <= monto))
);
do $$
begin
  if not exists (select 1 from information_schema.columns c
                  where c.table_schema = 'public' and c.table_name = 'prepagados' and c.column_name = 'saldo_corte') then
    alter table public.prepagados add column saldo_corte numeric(14,2);
    alter table public.prepagados add constraint prepagados_saldo_corte
      check (saldo_corte is null or (saldo_corte >= 0 and saldo_corte <= monto));
  end if;
end $$;
-- (ronda 3) LA PÓLIZA QUE SE CANCELA, con su camino:
--   sustituida_por  la póliza que la SUSTITUYE (la misma, corregida: otra
--                   cuenta de gasto, otra obra). Lo que llevaba amortizado
--                   vuelve a su cuenta en el mes abierto, y la nueva lo
--                   amortiza por acumulado desde su inicio, a sus cuentas.
--                   Antes «cancélalo y registra otro» amortizaba dos veces
--                   los meses ya amortizados (1410 acababa en negativo).
--   cancelado_al,   la cancelación de verdad: la fecha, y lo que devolvió
--   devuelto        la aseguradora (el depósito se clasifica a 1410/1420).
--                   Hasta esa fecha se amortiza por días; ese día, todo lo
--                   que queda menos lo devuelto (el uso y la penalidad) va
--                   al gasto, y la póliza queda en cero. Antes lo que
--                   quedaba se quedaba en 1410 para siempre.
alter table public.prepagados add column if not exists sustituida_por uuid references public.prepagados (id);
alter table public.prepagados add column if not exists cancelado_al date;
alter table public.prepagados add column if not exists devuelto numeric(14,2);
do $$
begin
  if not exists (select 1 from pg_constraint where conrelid = 'public.prepagados'::regclass and conname = 'prepagados_cancelacion') then
    alter table public.prepagados add constraint prepagados_cancelacion
      check ((estado = 'cancelado' or (sustituida_por is null and cancelado_al is null and devuelto is null))
             and (devuelto is null or devuelto >= 0) and (sustituida_por is distinct from id)
             and (devuelto is null or cancelado_al is not null));
  end if;
end $$;

create table if not exists public.prepagados_amortizaciones (
  id           uuid          primary key default gen_random_uuid(),
  prepagado_id uuid          not null references public.prepagados (id),
  periodo      text          not null references public.periodos (periodo),
  grupo        text          not null,
  monto        numeric(14,2) not null,
  acumulado    numeric(14,2) not null,
  asiento_id   uuid          not null references public.asientos (id),
  vigente      boolean       not null default true,
  creado_el    timestamptz   not null default now(),
  constraint prepagados_amortizaciones_grupo check (grupo in ('general', 'mano_de_obra')),
  constraint prepagados_amortizaciones_monto check (monto <> 0)
);
create index if not exists prepagados_amortizaciones_prep_idx on public.prepagados_amortizaciones (prepagado_id, periodo);
create unique index if not exists prepagados_amortizaciones_viva_unica on public.prepagados_amortizaciones (prepagado_id, periodo)
  where vigente;
-- ---------------------------------------------------------------------
-- 1.11 · Las guardas, quién y cuándo, y el historial. TRIGGERS y no
-- policies: una policy no frena al SQL Editor; un trigger sí.
-- Las funciones de este archivo escriben con una MARCA en la sesión
-- (mx_banco.escribe = 'movimiento:<id>', 'casar:<id>'…, solo dentro de su
-- transacción): la guarda deja pasar lo que lleva la marca de esa fila y
-- nada más. Un UPDATE escrito a mano desde el SQL Editor (sin la marca) no
-- entra: MX003. (El dueño de la base puede poner la marca a mano: ninguna
-- base se defiende de su dueño; lo que haga queda en banco_historial.)
-- ---------------------------------------------------------------------

-- Solo el dueño (o el SQL Editor).
create or replace function public.fn_banco_exigir_dueno() returns void
language plpgsql stable
set search_path = public, pg_temp
as $$
begin
  if not (es_dueno() or fn_desde_editor()) then
    raise exception using errcode = '42501', message = 'El banco lo ve y lo toca solo Edgar (el dueño).';
  end if;
end $$;
revoke execute on function public.fn_banco_exigir_dueno() from public, anon, authenticated, service_role;

-- La marca de la escritura (ver arriba). Nula = sin marca.
create or replace function public.fn_banco_marca(p text) returns void
language sql volatile
set search_path = public, pg_temp
as $$ select set_config('mx_banco.escribe', coalesce(p, ''), true) $$;
revoke execute on function public.fn_banco_marca(text) from public, anon, authenticated, service_role;

-- EL SELLO de un movimiento: el md5 de lo que dijo el banco, con el sha256
-- de su archivo (la misma fórmula la repite, escrita, fn_banco_control: la
-- app no ejecuta las funciones internas).
create or replace function public.fn_banco_sello(p_cuenta text, p_ultimos4 text, p_fecha date, p_ftx date, p_monto numeric, p_tipo text,
                                                 p_cheque text, p_desc text, p_memo text, p_origen text, p_ext text, p_llave text,
                                                 p_archivo uuid, p_fila int, p_sha text)
returns text
language sql
immutable
set search_path = public, pg_temp
as $$
  select md5(array_to_string(array[p_cuenta, p_ultimos4, to_char(p_fecha, 'YYYY-MM-DD'), to_char(p_ftx, 'YYYY-MM-DD'), p_monto::text,
                                   p_tipo, p_cheque, p_desc, p_memo, p_origen, p_ext, p_llave, p_archivo::text, p_fila::text, p_sha],
                             '|', '∅'))
$$;
revoke execute on function public.fn_banco_sello(text, text, date, date, numeric, text, text, text, text, text, text, text, uuid, int, text)
  from public, anon, authenticated, service_role;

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

-- El historial: cada alta, cambio o baja, DESPUÉS de escrita (si no entra,
-- no queda), con su llave (las columnas que se le pasan al trigger). Un
-- update que no cambia nada no se apunta. Tampoco el de un movimiento que
-- solo cambia su PROPUESTA (lo que la bandeja sugiere, que el motor rehace
-- cuando cambia algo que mira): no es un cambio del banco ni una decisión
-- de Edgar. Antes cada ticket que subía la cuadrilla hacía reescribir la
-- propuesta de todo lo pendiente y el historial guardaba cada fila entera
-- dos veces: 66 MB en un año, el doble que el libro. Lo que Edgar decide
-- sobre un movimiento sí queda: su estado, su casado, un duplicado dicho, y
-- el ticket que dijo que no era el suyo (propuesta.descartados). Y un
-- archivo del banco entra al historial sin su texto (está entero en
-- archivos_banco, con su sha256): su alta queda también fuera de su tabla,
-- y fn_banco_verificar echa de menos el archivo que desaparezca.
create or replace function public.fn_banco_historial()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_fila    jsonb := case when tg_op = 'DELETE' then to_jsonb(old) else to_jsonb(new) end;
  v_antes   jsonb := case when tg_op <> 'INSERT' then to_jsonb(old) end;
  v_despues jsonb := case when tg_op <> 'DELETE' then to_jsonb(new) end;
begin
  if tg_op = 'UPDATE' and v_despues = v_antes then
    return null;
  end if;
  if tg_table_name = 'movimientos_banco' and tg_op = 'UPDATE'
     and (v_antes - array['propuesta', 'estado_motivo', 'cambiado_el']) = (v_despues - array['propuesta', 'estado_motivo', 'cambiado_el'])
     and (v_antes->'propuesta'->'descartados') is not distinct from (v_despues->'propuesta'->'descartados')
     and (v_antes->'propuesta'->'descartado_motivo') is not distinct from (v_despues->'propuesta'->'descartado_motivo')
     -- (ronda 4: lo que Edgar dijo de una partida de la apertura, también)
     and (v_antes->'propuesta'->'apertura_no') is not distinct from (v_despues->'propuesta'->'apertura_no')
     and (v_antes->'propuesta'->'apertura_no_motivo') is not distinct from (v_despues->'propuesta'->'apertura_no_motivo') then
    return null;
  end if;
  if tg_table_name = 'archivos_banco' then
    v_antes := v_antes - 'texto';
    v_despues := v_despues - 'texto';
  end if;
  insert into banco_historial (tabla, clave, operacion, usuario_id, rol, antes, despues)
  values (tg_table_name,
          (select string_agg(coalesce(v_fila->>f, '-'), '|' order by n) from unnest(tg_argv) with ordinality as x(f, n)),
          tg_op, auth.uid(), fn_rol_llamante(), v_antes, v_despues);
  return null;
end $$;
revoke execute on function public.fn_banco_historial() from public, anon, authenticated, service_role;

-- Los triggers. «create or replace trigger» (PG14+): al volver a pegar no
-- hay ni un instante sin la guarda.
do $$
declare
  r record;
begin
  for r in select * from (values
             ('banco_historial',           null),
             ('banco_descriptores',        'clave'),
             ('banco_cuentas_personales',  'ultimos4'),
             -- (C-F33: sin historial —la escribe la API, que no escribe
             -- banco_historial—; la tabla misma es su rastro: no se borra)
             ('banco_pagadores',           null),
             ('archivos_banco',            'id'),
             ('movimientos_banco',         'id'),
             ('movimientos_banco_ids',     null),
             ('banco_casados',             'id'),
             ('banco_casado_lineas',       'casado_id,asiento_id,orden'),
             ('conciliaciones',            'id'),
             ('conciliacion_partidas',     'id'),
             ('prestamos',                 'id'),
             ('prestamo_cuotas',           'id'),
             ('prepagados',                'id'),
             ('prepagados_amortizaciones', 'id')) as v(tabla, llave) loop
    execute format('create or replace trigger %I before insert or update or delete on public.%I
                      for each row execute function public.fn_banco_guarda()', 'trg_' || r.tabla || '_guarda', r.tabla);
    execute format('create or replace trigger %I before truncate on public.%I
                      for each statement execute function public.fn_banco_guarda()', 'trg_' || r.tabla || '_sin_truncate', r.tabla);
    if r.llave is not null then
      execute format('create or replace trigger %I after %s on public.%I
                        for each row execute function public.fn_banco_historial(%s)',
                     'trg_' || r.tabla || '_historial',
                     case when r.tabla = 'movimientos_banco' then 'update' else 'insert or update or delete' end,
                     r.tabla,
                     (select string_agg(quote_literal(x), ', ') from unnest(string_to_array(r.llave, ',')) x));
    end if;
  end loop;
end $$;
-- Los movimientos que entraron antes de que hubiera sellos, sellados una
-- vez (con la guarda puesta: solo el sello, y solo si no tenían).
do $$
declare
  r record;
begin
  for r in select m.id from public.movimientos_banco m where m.sello is null loop
    perform public.fn_banco_marca('sellar:' || r.id);
    update public.movimientos_banco m
       set sello = public.fn_banco_sello(m.cuenta, m.ultimos4, m.fecha, m.fecha_transaccion, m.monto, m.tipo_banco, m.cheque,
                                         m.descripcion, m.memo, m.origen, m.id_externo, m.llave, m.archivo_id, m.fila,
                                         (select a.sha256 from public.archivos_banco a where a.id = m.archivo_id))
     where m.id = r.id;
  end loop;
  perform public.fn_banco_marca(null);
end $$;
-- ---------------------------------------------------------------------
-- 1.12 · Quién lee. El bloque fijo de todo docs/conta/c*.sql, tabla por
-- tabla (como c4, 1.7): solo el dueño lee (una policy, «(select
-- es_dueno())»: una vez por consulta, no por fila); nadie de la API
-- escribe (todo entra por las funciones); anon, nada. service_role
-- conserva la lectura (el contador de f07 lee para proponer), salvo el
-- TEXTO de los estados de cuenta (archivos_banco.texto): trae el número
-- entero de la cuenta de Chase con su número de ruta (ACCTID, BANKID) y
-- el de la Amex, y el diseño lo reduce a los 4 últimos en todo lo demás;
-- una llave de servicio (la de una función de borde) lee el archivo por
-- columnas, sin su texto. El dueño lo lee por la API con su policy.
-- «revoke all» y luego «grant select» (en Postgres 17 el «grant all» de Supabase
-- incluye MAINTAIN). Volver a pegar borra toda policy ajena de estas
-- tablas, los permisos por COLUMNA que alguien les dio y todo trigger o
-- regla AJENOS sobre ellas: no son de este archivo, y con ellos las
-- funciones cambiaban el banco sin dejar rastro. Lo que quita, lo dice
-- (NOTICE). La RLS y la policy piden el candado entero de la tabla: solo
-- si hace falta.
-- ---------------------------------------------------------------------
do $$
declare
  t      text;
  p      record;
  v_cols text;
begin
  foreach t in array array['banco_historial', 'banco_descriptores', 'archivos_banco', 'movimientos_banco', 'movimientos_banco_ids',
                           'banco_casados', 'banco_casado_lineas', 'conciliaciones', 'conciliacion_partidas', 'prestamos',
                           'prestamo_cuotas', 'prepagados', 'prepagados_amortizaciones', 'banco_cuentas_personales',
                           'banco_pagadores'] loop
    if not (select c.relrowsecurity from pg_class c where c.oid = ('public.' || t)::regclass) then
      execute format('alter table public.%I enable row level security', t);
    end if;
    execute format('revoke all on public.%I from public, anon, authenticated, service_role', t);
    -- (los de este archivo no: service_role lee archivos_banco por
    -- columnas, todas menos texto, ver arriba)
    select string_agg(quote_ident(a.attname), ', ' order by a.attnum) into v_cols
      from pg_attribute a
     where a.attrelid = ('public.' || t)::regclass and a.attnum > 0 and not a.attisdropped and a.attacl is not null
       and exists (select 1 from aclexplode(a.attacl) e left join pg_roles r on r.oid = e.grantee
                    where (e.grantee = 0 or r.rolname in ('anon', 'authenticated', 'service_role'))
                      and not (t = 'archivos_banco' and r.rolname = 'service_role' and e.privilege_type = 'SELECT'
                               and a.attname <> 'texto'));
    if v_cols is not null then
      raise notice 'c6: se quitan los permisos por columna de % (%)', t, v_cols;
      execute format('revoke all (%s) on public.%I from public, anon, authenticated, service_role', v_cols, t);
    end if;
    for p in select tg.tgname from pg_trigger tg
              where tg.tgrelid = ('public.' || t)::regclass and not tg.tgisinternal
                and tg.tgname not in ('trg_' || t || '_guarda', 'trg_' || t || '_sin_truncate', 'trg_' || t || '_historial') loop
      raise notice 'c6: se quita el trigger ajeno % de %', p.tgname, t;
      execute format('drop trigger %I on public.%I', p.tgname, t);
    end loop;
    for p in select rw.rulename from pg_rewrite rw
              where rw.ev_class = ('public.' || t)::regclass and rw.rulename <> '_RETURN' loop
      raise notice 'c6: se quita la regla ajena % de %', p.rulename, t;
      execute format('drop rule %I on public.%I', p.rulename, t);
    end loop;
    if t = 'archivos_banco' then
      execute 'grant select on public.archivos_banco to authenticated';
      select string_agg(quote_ident(a.attname), ', ' order by a.attnum) into v_cols
        from pg_attribute a
       where a.attrelid = 'public.archivos_banco'::regclass and a.attnum > 0 and not a.attisdropped and a.attname <> 'texto';
      execute format('grant select (%s) on public.archivos_banco to service_role', v_cols);
    else
      execute format('grant select on public.%I to authenticated, service_role', t);
    end if;
    for p in select pl.policyname from pg_policies pl
              where pl.schemaname = 'public' and pl.tablename = t and pl.policyname <> t || '_dueno'
                and not (t = 'banco_pagadores' and pl.policyname in ('banco_pagadores_dueno_anade', 'banco_pagadores_dueno_edita')) loop
      raise notice 'c6: se quita la policy ajena % de %', p.policyname, t;
      execute format('drop policy %I on public.%I', p.policyname, t);
    end loop;
    if not exists (select 1 from pg_policies pl
                    where pl.schemaname = 'public' and pl.tablename = t and pl.policyname = t || '_dueno'
                      and pl.cmd = 'SELECT' and pl.roles = '{authenticated}' and pl.permissive = 'PERMISSIVE'
                      and pl.with_check is null
                      and regexp_replace(pl.qual, '[[:space:]]', '', 'g') = '(SELECTes_dueno()ASes_dueno)') then
      if exists (select 1 from pg_policies pl where pl.schemaname = 'public' and pl.tablename = t and pl.policyname = t || '_dueno') then
        execute format('drop policy %I on public.%I', t || '_dueno', t);
      end if;
      execute format('create policy %I on public.%I for select to authenticated using ((select es_dueno()))', t || '_dueno', t);
    end if;
  end loop;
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
-- 1.13 · Los descriptores de arranque (ver 1.2). Se siembran solo si
-- faltan: lo que Edgar ajustó no se pisa al volver a pegar. Uno que sigue
-- como lo sembró una versión anterior (nadie lo tocó) se pone al día.
--   nomina           la nómina (Gusto; ADP o Paychex del proveedor viejo
--                    hasta el 31-dic): no se clasifica a mano; la de Gusto
--                    se casa desde su página (c15; 13-nov-2026, Fase 11b).
--                    Casa como PALABRA ENTERA (Fase 11c: por eso ZENPAYROLL)
--   cargo_banco      un cargo del banco o de la tarjeta → 6130 (fijo si
--                    además el tipo es FEE o SRVCHG y el signo es de cargo).
--                    También la COMISIÓN de un cheque devuelto («RETURNED
--                    ITEM FEE»), que antes salía como si fuera el cheque
--   interes          intereses que paga el banco → 4910 (fijo si además
--                    el tipo es INT y entra dinero)
--   interes_tarjeta  intereses que cobra la tarjeta → propone 7100
--   cajero           retiro de cajero → pregunta: ¿caja chica o para ti?
--   zelle_edgar      un Zelle de Edgar → propone aporte (3100) o préstamo
--                    del accionista (2900), nunca ingreso
--   transferencia    entre cuentas propias (a la reserva 1030)
--   pago_tarjeta     el pago de una tarjeta DEL LADO DEL BANCO: el nombre
--                    del emisor (AMERICAN EXPRESS, AMEX EPAYMENT, CHASE
--                    CREDIT CRD…), no palabras que usa cualquier
--                    domiciliación. Antes eran también AUTOPAY, THANK YOU y
--                    EPAYMENT sueltos: la luz de FPL («DIRECT DEBIT
--                    AUTOPAY») casaba sola con una devolución de la Amex
--                    como el pago de la tarjeta, y el seguro salía como
--                    transferencia sin ninguna otra opción
--   pago_recibido    el pago de una tarjeta DEL LADO DE LA TARJETA («PAYMENT
--                    RECEIVED - THANK YOU», «ONLINE PAYMENT»): un abono en
--                    la tarjeta que no lo dice es la devolución de una
--                    compra (se clasifica contra su gasto), no un pago
--   cheque_devuelto  un depósito devuelto o revertido → propone la
--                    devolución del cobro (fn_banco_devolver)
-- ---------------------------------------------------------------------
do $$
declare
  r record;
begin
  for r in select * from (values
      ('nomina',          '(GUSTO|ZENPAYROLL|PAYROLL|\mADP\M|PAYCHEX)',
       'Débito de nómina (Gusto): se casa desde Contabilidad → Nómina → Cargos de Gusto, con lo que su nómina dejó por pagar. '
       || 'Un depósito de Gusto (una devolución), igual, contra lo que quedó a favor. La nómina del proveedor anterior, con su '
       || 'journal (fn_banco_nomina).', '(GUSTO|PAYROLL|\mADP\M|PAYCHEX)'),
      ('cargo_banco',     '(SERVICE (FEE|CHARGE)|MONTHLY (SERVICE |MAINTENANCE )?FEE|MAINTENANCE FEE|WIRE (TRANSFER )?FEE|'
                          || 'OVERDRAFT|INSUFFICIENT FUNDS|\mNSF\M|ATM FEE|FOREIGN TRANSACTION FEE|ANNUAL (MEMBERSHIP )?FEE|'
                          || 'LATE (PAYMENT )?FEE|RETURNED PAYMENT FEE|STOP PAYMENT FEE|RETURN(ED)? (DEPOSITED )?ITEM (FEE|CHARGE)|'
                          || 'RETURNED (CHECK|DEPOSIT) (FEE|CHARGE))',
       'Cargo del banco o de la tarjeta: a 6130 (regla fija si el tipo del banco es FEE o SRVCHG). También la comisión de un '
       || 'cheque devuelto (el cheque mismo es cheque_devuelto).',
       '(SERVICE (FEE|CHARGE)|MONTHLY (SERVICE |MAINTENANCE )?FEE|MAINTENANCE FEE|WIRE (TRANSFER )?FEE|'
       || 'OVERDRAFT|INSUFFICIENT FUNDS|\mNSF\M|ATM FEE|FOREIGN TRANSACTION FEE|ANNUAL (MEMBERSHIP )?FEE|'
       || 'LATE (PAYMENT )?FEE|RETURNED PAYMENT FEE|STOP PAYMENT FEE)'),
      ('interes',         '(INTEREST (PAYMENT|EARNED|PAID|CREDIT)|^INTEREST$)',
       'Intereses que paga el banco: a 4910 (regla fija si el tipo del banco es INT y entra dinero).', null),
      ('interes_tarjeta', '(INTEREST CHARGE|FINANCE CHARGE|PURCHASE INTEREST)',
       'Intereses de la tarjeta: se propone 7100.', null),
      ('cajero',          '(\mATM\M|CASH WITHDRAWAL|WITHDRAWAL CASH)',
       'Retiro de cajero: ¿caja chica (1050) o para Edgar (3200)? Nunca automático.', null),
      ('zelle_edgar',     'ZELLE (PAYMENT )?FROM EDGAR',
       'Zelle de Edgar: aporte (3100) o préstamo del accionista (2900); nunca ingreso.', null),
      ('transferencia',   '(ONLINE TRANSFER|TRANSFER (TO|FROM)|BOOK TRANSFER|\mXFER\M)',
       'Transferencia entre cuentas propias: un asiento, sin gasto.', null),
      ('pago_tarjeta',    '(AMERICAN EXPRESS|\mAMEX\M|CREDIT CA?RD|CARD ?MEMBER SERV|CARD SERVICES|PAYMENT TO .*CARD)',
       'Pago de una tarjeta, del lado del banco (el nombre del emisor): una transferencia (Dr 2100-x / Cr 1010), sin gasto.',
       '(PAYMENT RECEIVED|AUTOPAY|THANK YOU|EPAYMENT|AMERICAN EXPRESS|\mAMEX\M)'),
      ('pago_recibido',   '(\mPAYMENT\M|\mPYMT\M|\mPMT\M|THANK YOU)',
       'Pago de una tarjeta, del lado de la tarjeta: el abono que dice que es un pago. Otro abono es la devolución de una compra.',
       null),
      ('cheque_devuelto', '(RETURNED (ITEM|CHECK|DEPOSIT)|DEPOSITED ITEM RETURNED|RETURN(ED)? DEPOSIT|CHARGEBACK|REVERSAL)',
       'Depósito devuelto o revertido: se propone la devolución del cobro (fn_banco_devolver).', null)) as v(clave, patron, para, viejo)
  loop
    if not exists (select 1 from public.banco_descriptores d where d.clave = r.clave) then
      perform public.fn_banco_marca('descriptor:' || r.clave);
      insert into public.banco_descriptores (clave, patron, cuenta, para)
      values (r.clave, r.patron, case r.clave when 'cargo_banco' then '6130' when 'interes' then '4910'
                                              when 'interes_tarjeta' then '7100' end, r.para);
      perform public.fn_banco_marca(null);
    elsif r.viejo is not null and exists (select 1 from public.banco_descriptores d where d.clave = r.clave and d.patron = r.viejo) then
      perform public.fn_banco_marca('descriptor:' || r.clave);
      update public.banco_descriptores set patron = r.patron, para = r.para where clave = r.clave;
      perform public.fn_banco_marca(null);
    -- (13-nov-2026, Fase 11b) El «para» de la nómina que sembró una versión
    -- anterior («espera el journal (f11)») se pone al día: solo ese texto y
    -- solo si sigue siendo el sembrado. El patrón, la cuenta y las notas
    -- —lo que Edgar ajusta— no se tocan. Con su rastro; una sola vez.
    elsif r.clave = 'nomina'
          and exists (select 1 from public.banco_descriptores d
                       where d.clave = 'nomina'
                         and d.para = 'Débito de nómina: espera el journal de nómina (f11) y casa con su línea del banco.') then
      perform public.fn_banco_marca('descriptor:nomina');
      update public.banco_descriptores set para = r.para where clave = 'nomina';
      perform public.fn_banco_marca(null);
    end if;
  end loop;
end $$;
-- =====================================================================
-- 2 · LOS AYUDANTES (internos: nadie de la API los ejecuta; los llaman las
--     funciones de este archivo). Leer un OFX/QFX, normalizar un texto,
--     decir de qué cuenta es un archivo.
-- =====================================================================

-- Un texto sin espacios de sobra al principio ni al final (también
-- saltos de línea y tabuladores, que btrim a secas no quita). Vacío = nulo.
-- (El tabulador vertical va como chr(11): en una cadena E'' de Postgres
-- «\v» no es un escape, es la letra v, y recortaba las «v» de las puntas:
-- «csv» quedaba en «cs» y el origen csv de un lote no entraba nunca.)
create or replace function public.fn_banco_limpio(p text)
returns text
language sql
immutable
set search_path = public, pg_temp
as $$ select nullif(btrim(p, E' \t\r\n\f' || chr(11)), '') $$;
revoke execute on function public.fn_banco_limpio(text) from public, anon, authenticated, service_role;

-- Las entidades de un archivo OFX: &amp; &lt; &gt; &quot; &apos; &nbsp; y
-- las numéricas (&#39; &#x27;). &amp; al final: «&amp;lt;» es el texto
-- «&lt;», no «<».
create or replace function public.fn_banco_entidades(p text)
returns text
language plpgsql
immutable
set search_path = public, pg_temp
as $$
declare
  v text := p;
  m text[];
begin
  if v is null or position('&' in v) = 0 then
    return v;
  end if;
  for m in select regexp_matches(v, '&#([xX]?)([0-9a-fA-F]{1,6});', 'g') loop
    begin
      v := replace(v, '&#' || m[1] || m[2] || ';',
                   chr(case when m[1] <> '' then ('x' || lpad(m[2], 8, '0'))::bit(32)::int else m[2]::int end));
    exception when others then
      null;  -- un número que no es un carácter: se queda como venía
    end;
  end loop;
  v := replace(replace(replace(replace(replace(v, '&lt;', '<'), '&gt;', '>'), '&quot;', '"'), '&apos;', ''''), '&nbsp;', ' ');
  return replace(v, '&amp;', '&');
end $$;
revoke execute on function public.fn_banco_entidades(text) from public, anon, authenticated, service_role;

-- La descripción NORMALIZADA de un movimiento: en mayúsculas, lo que no es
-- letra, dígito, # o & se vuelve un espacio, sin espacios de sobra. Es la
-- que se compara (la llave, el mismo movimiento por Plaid y por archivo,
-- los descriptores); la de verdad se guarda tal cual.
create or replace function public.fn_banco_norm(p text)
returns text
language sql
immutable
set search_path = public, pg_temp
as $$ select coalesce(btrim(regexp_replace(upper(coalesce(p, '')), '[^[:alnum:]#&]+', ' ', 'g')), '') $$;
revoke execute on function public.fn_banco_norm(text) from public, anon, authenticated, service_role;

-- El valor de un elemento de un bloque OFX: lo que sigue a <TAG> hasta el
-- siguiente «<» (en el dialecto SGML de OFX 1.x los elementos no se
-- cierran: <TRNAMT>-12.34 y el salto de línea; en el XML de OFX 2.x sí:
-- <TRNAMT>-12.34</TRNAMT>; las dos formas dan lo mismo). Sin distinguir
-- mayúsculas, con las entidades resueltas y sin espacios de sobra.
create or replace function public.fn_banco_ofx_valor(p_bloque text, p_tag text)
returns text
language sql
immutable
set search_path = public, pg_temp
as $$ select fn_banco_limpio(fn_banco_entidades(substring(p_bloque from '(?i)<' || p_tag || '>([^<]*)'))) $$;
revoke execute on function public.fn_banco_ofx_valor(text, text) from public, anon, authenticated, service_role;

-- Una fecha OFX (AAAAMMDDhhmmss.xxx[-5:EST]): el DÍA, sin convertir zonas
-- (lo que el banco dice que fue ese día, fue ese día).
-- (Sin un bloque de excepción: cada uno abre una subtransacción, y con
-- dos fechas por movimiento un archivo de un año pagaba miles.)
create or replace function public.fn_banco_ofx_fecha(p text, p_que text)
returns date
language plpgsql
immutable
set search_path = public, pg_temp
as $$
declare
  v_a int;
  v_m int;
  v_d int;
  v   date;
begin
  if p is null then
    raise exception using errcode = 'MX009', message = format('El archivo no se puede leer: falta %s.', p_que);
  end if;
  if p !~ '^[0-9]{8}' then
    raise exception using errcode = 'MX009',
      message = format('El archivo no se puede leer: %s dice «%s», y una fecha OFX es AAAAMMDD (con la hora o sin ella).', p_que, p);
  end if;
  v_a := substr(p, 1, 4)::int;
  v_m := substr(p, 5, 2)::int;
  v_d := substr(p, 7, 2)::int;
  if v_a < 1900 or v_m not between 1 and 12 or v_d not between 1 and 31 then
    raise exception using errcode = 'MX009', message = format('El archivo no se puede leer: %s dice «%s», que no es una fecha.', p_que, p);
  end if;
  v := make_date(v_a, v_m, 1) + (v_d - 1);
  if extract(month from v)::int <> v_m then
    raise exception using errcode = 'MX009', message = format('El archivo no se puede leer: %s dice «%s», que no es una fecha.', p_que, p);
  end if;
  return v;
end $$;
revoke execute on function public.fn_banco_ofx_fecha(text, text) from public, anon, authenticated, service_role;

-- Un monto que llega de un archivo o de Plaid (texto): con signo, con
-- punto decimal (o coma, como la escriben algunos bancos: «-12,34»), sin
-- separador de miles. Nunca más de dos decimales que no sean cero: el
-- libro va en centavos y el redondeo no se decide a escondidas (MX005).
create or replace function public.fn_banco_monto(p text, p_que text)
returns numeric
language plpgsql
immutable
set search_path = public, pg_temp
as $$
declare
  v text := replace(coalesce(fn_banco_limpio(p), ''), ' ', '');
  n numeric;
begin
  if v = '' then
    raise exception using errcode = 'MX009', message = format('El archivo no se puede leer: falta %s.', p_que);
  end if;
  if v ~ '^[+-]?[0-9]+,[0-9]{1,2}$' then
    v := replace(v, ',', '.');
  end if;
  if v !~ '^[+-]?([0-9]+(\.[0-9]*)?|\.[0-9]+)$' then
    raise exception using errcode = 'MX005', message = format('%s: «%s» no es un monto.', p_que, p);
  end if;
  n := v::numeric;
  if n <> round(n, 2) then
    raise exception using errcode = 'MX005',
      message = format('%s: %s trae más de dos decimales; el libro va en centavos.', p_que, p);
  end if;
  if abs(n) >= 1000000000000 then
    raise exception using errcode = 'MX005', message = format('%s: %s está fuera de rango.', p_que, p);
  end if;
  return round(n, 2);
end $$;
revoke execute on function public.fn_banco_monto(text, text) from public, anon, authenticated, service_role;

-- Un saldo o un monto que escribe Edgar, o que copia de un statement
-- («25,000.00», «-1,029.33», «$54,172.37», «-1234.5»): con coma de miles o
-- sin ella, dos decimales como mucho. Vacío o nulo: nulo. Es el lector de
-- todo lo que se teclea: la conciliación, la apertura, los préstamos, los
-- prepagados, el journal de la nómina y los lotes a mano o en CSV (antes
-- un lote rechazaba «54,172.37», que fn_conciliar sí aceptaba).
-- (C-F23, 28-nov: ver «C-F23», arriba) Como fn_bandeja_monto_escrito (c17),
-- con signo: un blanco dentro («6 50») o una coma que no es de miles
-- («6,50») no se lee (MX005, y dice cómo escribirlo).
create or replace function public.fn_banco_saldo_texto(p text, p_que text)
returns numeric
language plpgsql
immutable
set search_path = public, pg_temp
as $$
declare
  v text := regexp_replace(regexp_replace(btrim(regexp_replace(coalesce(p, ''),
              '[\u0009-\u000D\u0085\u00A0\u1680\u2000-\u200D\u2028\u2029\u202F\u205F\u2060\u3000\uFEFF]', ' ', 'g')),
              '^([+-]?) *[$] *', '\1'), ' *[$]$', '');
begin
  if v = '' then
    return null;   -- no vino: quien llama decide si hacía falta
  end if;
  if replace(replace(v, ' ', ''), ',', '') !~ '^[+-]?([0-9]+(\.[0-9]*)?|\.[0-9]+)$' then
    return fn_banco_monto(p, p_que);  -- C-F25: ni es un número
  end if;
  if position(' ' in v) > 0 then
    raise exception using errcode = 'MX005',
      message = format('%s: «%s» lleva un espacio dentro (puede ser uno que no se ve, si se copió) y así no es un monto; escríbelo '
                       'sin espacios, como 25000.00 o 25,000.00.', p_que, p);
  end if;
  if position(',' in v) > 0 and v !~ '^[+-]?[0-9]{1,3}(,[0-9]{3})+(\.[0-9]*)?$' then
    raise exception using errcode = 'MX005',
      message = format('%s: «%s» lleva una coma que no es de miles; escríbelo con punto%s.', p_que, p,
                       case when v ~ '^[+-]?[0-9]+,[0-9]{1,2}$' then ': ' || replace(v, ',', '.')
                            else ', como 6.50 (la coma, solo para los miles: 25,000.00)' end);
  end if;
  return fn_banco_monto(replace(v, ',', ''), p_que);
end $$;
revoke execute on function public.fn_banco_saldo_texto(text, text) from public, anon, authenticated, service_role;

-- LEER UN OFX/QFX (los dos dialectos que exportan Chase y Amex): el SGML
-- de OFX 1.x (cabecera OFXHEADER:100 … NEWFILEUID:NONE, elementos sin
-- cerrar) y el XML de OFX 2.x (<?xml …?><?OFX …?>, todo cerrado). Un banco
-- (BANKMSGSRSV1 / STMTRS / BANKACCTFROM) o una tarjeta (CREDITCARDMSGSRSV1 /
-- CCSTMTRS / CCACCTFROM). Devuelve lo que trae, sin escribir nada:
--   { formato, tipo (banco | tarjeta), acctid, ultimos4, acct_tipo,
--     bankid, moneda, desde, hasta, saldo (LEDGERBAL/BALAMT, texto),
--     saldo_al (DTASOF), avisos: [...],
--     filas: [ { n, tipo (TRNTYPE), fecha (DTPOSTED), fecha_transaccion
--               (DTUSER), monto (TRNAMT, texto), id (FITID), cheque
--               (CHECKNUM), descripcion (NAME), memo (MEMO) }, … ] }
-- AVAILBAL (el saldo disponible) se ignora: el que se concilia es el
-- contable. Un archivo que no se puede leer para con MX009 y dice qué
-- falta (y en qué movimiento). Un archivo con más de una cuenta, también:
-- se exporta cada cuenta por separado.
-- (Ronda 4) TRES COSAS DEL FORMATO que antes se dejaban pasar calladas:
--   · los comentarios (<!-- … -->) se quitan, y un texto en CDATA (OFX 2.x:
--     <NAME><![CDATA[ONLINE TRANSFER … & SAV]]></NAME>) se lee entero, con
--     su «&» y su «<» (antes la descripción quedaba vacía y la MEMO, cortada:
--     el descriptor, la llave y los duplicados se quedaban sin el nombre);
--   · un movimiento en OTRA moneda (<CURRENCY> con CURSYM distinto del de
--     la cuenta) para con MX009, como CURDEF (antes 136.00 CAD entraban como
--     dólares). <ORIGCURRENCY> no: ese monto ya viene convertido;
--   · la CORRECCIÓN del banco (CORRECTFITID y CORRECTACTION): REPLACE va en
--     la fila («corrige»: el importador la mete marcada «posible duplicado»
--     del corregido, nunca como otro cargo callado); DELETE no es un
--     movimiento: va aparte («borradas»: el importador quita el corregido,
--     ver 3), y su fila no entra (cuenta como fuera). Antes la corrección
--     entraba como un cargo más y el borrado seguía vivo.
create or replace function public.fn_banco_ofx_leer(p_texto text)
returns jsonb
language plpgsql
immutable
set search_path = public, pg_temp
as $$
declare
  v_txt     text := replace(coalesce(p_texto, ''), chr(65279), '');
  v_low     text;
  v_formato text;
  v_cuerpo  text;
  v_nb      int;
  v_nc      int;
  v_tipo    text;
  v_tag     text;
  v_stmt    text;
  v_acct    text;
  v_acctid  text;
  v_moneda  text;
  v_lista   text;
  v_cabeza  text;
  v_ledger  text;
  v_saldo   numeric;
  v_saldoal date;
  v_desde   date;
  v_hasta   date;
  v_pieza   text;
  v_ord     bigint;
  v_n       int := 0;
  -- (Las filas en un arreglo, que PL/pgSQL amplía en su sitio: con
  -- «jsonb || fila» cada movimiento copiaba todo lo anterior, y un archivo
  -- de un año, 3.000 movimientos, no entraba en los 8 s de la API.)
  v_filas   jsonb[] := '{}';
  v_avisos  jsonb := '[]'::jsonb;
  v_tt      text;
  v_el      jsonb;
  v_fp      date;
  v_fu      date;
  v_m       numeric;
  v_raros   int := 0;
  v_tipados int := 0;
  v_cdata   text[];
  v_cur     text;
  v_corr    text;
  v_cfit    text;
  v_borra   jsonb[] := '{}';
  v_nf      int := 0;
begin
  if fn_banco_limpio(v_txt) is null then
    raise exception using errcode = 'MX009', message = 'El archivo está vacío.';
  end if;
  -- (Ronda 4) Los comentarios fuera, y cada CDATA con su texto entero (sus
  -- «&», «<» y «>» como entidades, que se resuelven al leer el valor). Solo
  -- si los hay: un QFX de Chase o de Amex no los trae.
  if position('<!--' in v_txt) > 0 then
    v_txt := regexp_replace(v_txt, '<!--.*?-->', '', 'g');
  end if;
  if position('<![CDATA[' in v_txt) > 0 then
    for v_cdata in select regexp_matches(v_txt, '<!\[CDATA\[(.*?)\]\]>', 'g') loop
      v_txt := replace(v_txt, '<![CDATA[' || v_cdata[1] || ']]>',
                       replace(replace(replace(v_cdata[1], '&', '&amp;'), '<', '&lt;'), '>', '&gt;'));
    end loop;
  end if;
  v_low := lower(v_txt);
  if v_txt ~* '^[[:space:]]*<\?xml' or position('<?ofx' in v_low) > 0 then
    v_formato := 'ofx_xml';
  elsif v_txt ~* '^[[:space:]]*OFXHEADER[[:space:]]*:' or position('<ofx>' in v_low) > 0 then
    v_formato := 'ofx_sgml';
  else
    raise exception using errcode = 'MX009',
      message = 'El archivo no es un OFX/QFX: no trae la cabecera OFXHEADER ni <OFX>. Descárgalo del banco como «Quicken (QFX)», '
                '«Money (OFX)» o «OFX».';
  end if;
  if position('<ofx>' in v_low) = 0 then
    raise exception using errcode = 'MX009', message = 'El archivo no se puede leer: tiene la cabecera de OFX pero falta <OFX>.';
  end if;
  v_cuerpo := substr(v_txt, position('<ofx>' in v_low));

  -- Un solo estado de cuenta: de banco o de tarjeta.
  v_nb := (length(v_cuerpo) - length(regexp_replace(v_cuerpo, '<[Ss][Tt][Mm][Tt][Rr][Ss]>', '', 'g'))) / 8;
  v_nc := (length(v_cuerpo) - length(regexp_replace(v_cuerpo, '<[Cc][Cc][Ss][Tt][Mm][Tt][Rr][Ss]>', '', 'g'))) / 10;
  if v_nb + v_nc = 0 then
    raise exception using errcode = 'MX009',
      message = 'El archivo no trae ningún estado de cuenta: falta <STMTRS> (de un banco, dentro de <BANKMSGSRSV1>) o '
                '<CCSTMTRS> (de una tarjeta, dentro de <CREDITCARDMSGSRSV1>).';
  end if;
  if v_nb + v_nc > 1 then
    raise exception using errcode = 'MX009',
      message = format('El archivo trae %s estados de cuenta (varias cuentas o tarjetas juntas): descarga cada una por separado.',
                       v_nb + v_nc);
  end if;
  if v_nb = 1 then
    v_tipo := 'banco';
    v_tag  := 'STMTRS';
    if v_cuerpo !~* '<BANKMSGSRSV1>' then
      raise exception using errcode = 'MX009',
        message = 'El archivo no se puede leer: trae <STMTRS> fuera de <BANKMSGSRSV1> (los mensajes del banco).';
    end if;
  else
    v_tipo := 'tarjeta';
    v_tag  := 'CCSTMTRS';
    if v_cuerpo !~* '<CREDITCARDMSGSRSV1>' then
      raise exception using errcode = 'MX009',
        message = 'El archivo no se puede leer: trae <CCSTMTRS> fuera de <CREDITCARDMSGSRSV1> (los mensajes de la tarjeta).';
    end if;
  end if;
  v_stmt := substring(v_cuerpo from '(?i)<' || v_tag || '>(.*)$');
  if v_stmt ~* ('</' || v_tag || '>') then
    v_stmt := substring(v_stmt from '(?i)^(.*?)</' || v_tag || '>');
  end if;

  -- La cuenta.
  v_acct := coalesce(substring(v_stmt from '(?i)<(?:BANKACCTFROM|CCACCTFROM)>(.*?)</(?:BANKACCTFROM|CCACCTFROM)>'),
                     substring(v_stmt from '(?i)<(?:BANKACCTFROM|CCACCTFROM)>(.*)$'));
  if v_acct is null then
    raise exception using errcode = 'MX009',
      message = format('El archivo no se puede leer: falta <%s> (de qué cuenta es).',
                       case when v_tipo = 'banco' then 'BANKACCTFROM' else 'CCACCTFROM' end);
  end if;
  v_acctid := fn_banco_ofx_valor(v_acct, 'ACCTID');
  if v_acctid is null then
    raise exception using errcode = 'MX009',
      message = 'El archivo no se puede leer: falta ACCTID (el número de la cuenta o de la tarjeta).';
  end if;
  v_moneda := upper(fn_banco_ofx_valor(v_stmt, 'CURDEF'));
  if v_moneda is not null and v_moneda <> 'USD' then
    raise exception using errcode = 'MX009', message = format('El archivo está en %s: el libro va en dólares (USD).', v_moneda);
  end if;

  -- La lista de movimientos, su período y el saldo.
  if v_stmt !~* '<BANKTRANLIST>' then
    raise exception using errcode = 'MX009', message = 'El archivo no se puede leer: falta <BANKTRANLIST> (la lista de movimientos).';
  end if;
  v_lista := substring(v_stmt from '(?i)<BANKTRANLIST>(.*)$');
  if v_lista ~* '</BANKTRANLIST>' then
    v_lista := substring(v_lista from '(?i)^(.*?)</BANKTRANLIST>');
  end if;
  v_cabeza := coalesce(substring(v_lista from '(?i)^(.*?)<STMTTRN>'), v_lista);
  v_desde := fn_banco_ofx_fecha(fn_banco_ofx_valor(v_cabeza, 'DTSTART'), 'DTSTART (el primer día del estado de cuenta)');
  v_hasta := fn_banco_ofx_fecha(fn_banco_ofx_valor(v_cabeza, 'DTEND'), 'DTEND (el último día del estado de cuenta)');
  if v_hasta < v_desde then
    raise exception using errcode = 'MX009',
      message = format('El archivo no se puede leer: termina (DTEND %s) antes de empezar (DTSTART %s).', v_hasta, v_desde);
  end if;
  v_ledger := coalesce(substring(v_stmt from '(?i)<LEDGERBAL>(.*?)</LEDGERBAL>'),
                       substring(v_stmt from '(?i)<LEDGERBAL>(.*?)(?:<AVAILBAL>|$)'));
  if v_ledger is not null then
    v_saldo   := fn_banco_monto(fn_banco_ofx_valor(v_ledger, 'BALAMT'), 'BALAMT del saldo final (LEDGERBAL)');
    v_saldoal := fn_banco_ofx_fecha(fn_banco_ofx_valor(v_ledger, 'DTASOF'), 'DTASOF del saldo final (LEDGERBAL)');
  else
    v_avisos := v_avisos || to_jsonb('El archivo no trae el saldo final (LEDGERBAL): para conciliar, escribe el del estado de '
                                     'cuenta.'::text);
  end if;

  -- Cada movimiento. (Sus elementos, de una pasada: cada <TAG> con lo que
  -- le sigue hasta el siguiente «<», el primero de cada uno, como
  -- fn_banco_ofx_valor; antes, una búsqueda por elemento y por fila.)
  for v_pieza, v_ord in select t.x, t.n from regexp_split_to_table(v_lista, '(?i)<STMTTRN>') with ordinality as t(x, n) loop
    continue when v_ord = 1;
    v_pieza := regexp_replace(v_pieza, '(?i)</STMTTRN>.*$', '');
    v_n := v_n + 1;
    select coalesce(jsonb_object_agg(x.tag, x.val), '{}'::jsonb) into v_el
      from (select distinct on (upper(t.m[1])) upper(t.m[1]) as tag, fn_banco_limpio(fn_banco_entidades(t.m[2])) as val
              from regexp_matches(v_pieza, '<([A-Za-z0-9.]+)>([^<]*)', 'g') with ordinality as t(m, o)
             order by upper(t.m[1]), t.o) x;
    v_tt := upper(v_el->>'TRNTYPE');
    if v_tt is null then
      raise exception using errcode = 'MX009', message = format('El archivo no se puede leer: al movimiento %s le falta TRNTYPE.', v_n);
    end if;
    v_fp := fn_banco_ofx_fecha(v_el->>'DTPOSTED', format('DTPOSTED del movimiento %s', v_n));
    v_fu := case when v_el->>'DTUSER' is not null
                 then fn_banco_ofx_fecha(v_el->>'DTUSER', format('DTUSER del movimiento %s', v_n)) end;
    v_m := fn_banco_monto(v_el->>'TRNAMT', format('TRNAMT del movimiento %s', v_n));
    -- (Ronda 4) Un movimiento en OTRA moneda (<CURRENCY>, no <ORIGCURRENCY>,
    -- que ya viene convertido): el libro va en dólares, y su monto no lo es.
    if v_pieza ~* '<CURRENCY>' then
      v_cur := upper(fn_banco_ofx_valor(substring(v_pieza from '(?i)<CURRENCY>(.*?)(?:</CURRENCY>|$)'), 'CURSYM'));
      if v_cur is not null and v_cur <> coalesce(v_moneda, 'USD') then
        raise exception using errcode = 'MX009',
          message = format('El archivo no se puede leer: el movimiento %s («%s», %s) está en %s (CURRENCY, al cambio %s), no en %s: el '
                           'libro va en dólares. Descarga el estado de cuenta con los montos en dólares, o pide al banco el '
                           'movimiento convertido.', v_n, coalesce(v_el->>'NAME', v_el->>'MEMO', 'sin nombre'), v_m, v_cur,
                           coalesce(fn_banco_ofx_valor(substring(v_pieza from '(?i)<CURRENCY>(.*?)(?:</CURRENCY>|$)'), 'CURRATE'), '¿?'),
                           coalesce(v_moneda, 'USD'));
      end if;
    end if;
    -- (Ronda 4) La CORRECCIÓN del banco: CORRECTFITID dice cuál corrige, y
    -- CORRECTACTION cómo (REPLACE: esta fila lo sustituye; DELETE: lo borra).
    v_corr := upper(v_el->>'CORRECTACTION');
    v_cfit := v_el->>'CORRECTFITID';
    if v_corr is not null or v_cfit is not null then
      if v_cfit is null or v_corr is null or v_corr not in ('REPLACE', 'DELETE') then
        raise exception using errcode = 'MX009',
          message = format('El archivo no se puede leer: el movimiento %s corrige otro, pero no dice cuál o cómo (CORRECTFITID «%s», '
                           'CORRECTACTION «%s»: el banco corrige con REPLACE o DELETE).', v_n, coalesce(v_cfit, ''), coalesce(v_corr, ''));
      end if;
    end if;
    if v_corr = 'DELETE' then
      -- (no es un movimiento: dice que el corregido no fue; va aparte)
      v_borra := v_borra || jsonb_strip_nulls(jsonb_build_object(
        'n', v_n, 'id', v_el->>'FITID', 'corrige', v_cfit, 'fecha', v_fp, 'monto', v_m::text, 'descripcion', v_el->>'NAME'));
      continue;
    end if;
    -- (Los signos: un cargo sale en negativo y un abono en positivo. Si
    -- casi todos vienen al revés de su tipo, se avisa.)
    if v_tt in ('DEBIT', 'CHECK', 'FEE', 'SRVCHG', 'ATM', 'POS', 'DIRECTDEBIT', 'CREDIT', 'DEP', 'DIRECTDEP', 'INT', 'DIV') then
      v_tipados := v_tipados + 1;
      if (v_tt in ('DEBIT', 'CHECK', 'FEE', 'SRVCHG', 'ATM', 'POS', 'DIRECTDEBIT') and v_m > 0)
         or (v_tt in ('CREDIT', 'DEP', 'DIRECTDEP', 'INT', 'DIV') and v_m < 0) then
        v_raros := v_raros + 1;
      end if;
    end if;
    v_nf := v_nf + 1;
    v_filas[v_nf] := jsonb_strip_nulls(jsonb_build_object(
      'n', v_n, 'tipo', v_tt, 'fecha', v_fp, 'fecha_transaccion', v_fu, 'monto', v_m::text,
      'id', v_el->>'FITID', 'cheque', v_el->>'CHECKNUM', 'descripcion', v_el->>'NAME', 'memo', v_el->>'MEMO',
      'corrige', case when v_corr = 'REPLACE' then v_cfit end));
  end loop;
  if v_tipados >= 3 and v_raros * 2 > v_tipados then
    v_avisos := v_avisos || to_jsonb(format('%s de %s movimientos traen el signo al revés de su tipo (un cargo en positivo): '
                                            'revisa que el archivo sea del banco tal cual.', v_raros, v_tipados));
  end if;

  return jsonb_strip_nulls(jsonb_build_object(
    'formato', v_formato, 'tipo', v_tipo, 'acctid', v_acctid,
    'ultimos4', nullif(right(regexp_replace(v_acctid, '[^0-9]', '', 'g'), 4), ''),
    'acct_tipo', upper(fn_banco_ofx_valor(v_acct, 'ACCTTYPE')), 'bankid', fn_banco_ofx_valor(v_acct, 'BANKID'),
    'moneda', coalesce(v_moneda, 'USD'), 'desde', v_desde, 'hasta', v_hasta, 'saldo', v_saldo::text, 'saldo_al', v_saldoal,
    'avisos', v_avisos, 'filas', to_jsonb(v_filas),
    'borradas', case when cardinality(v_borra) > 0 then to_jsonb(v_borra) end));
end $$;
revoke execute on function public.fn_banco_ofx_leer(text) from public, anon, authenticated, service_role;

-- La caja chica (el efectivo en la mano, sin estado de cuenta): la cuenta
-- de la forma de pago «efectivo» de c3 (1050).
-- (Ronda 4b: en plpgsql, como fn_banco_es_propia y fn_banco_tipo_cuenta
-- de abajo, con la misma respuesta. Una función «language sql» que no se
-- mete dentro de la consulta —ninguna de este archivo: todas llevan su
-- search_path— se vuelve a leer y a planear en CADA consulta que la llama;
-- estas tres se llaman miles de veces (el tipo de cada cuenta propia, en
-- cada «Casar» y en cada contexto de las propuestas). En plpgsql el plan
-- queda guardado.)
create or replace function public.fn_banco_caja()
returns text
language plpgsql
stable
set search_path = public, pg_temp
as $$
begin
  return coalesce((select m.cuenta from mapeo_metodo_pago m where m.forma = 'efectivo' and m.cuenta is not null
                    order by m.confirmado_el desc nulls last limit 1), '1050');
end $$;
revoke execute on function public.fn_banco_caja() from public, anon, authenticated, service_role;

-- ¿Es una cuenta PROPIA con estado de cuenta? Un banco (10xx, de activo,
-- sin obra: 1010, 1030…), salvo la caja chica; o una tarjeta de la empresa
-- (una subcuenta de 2100, Tarjetas de crédito, de la tabla tarjetas:
-- 2100-2013, 2100-2009). Entre dos de estas, el mismo dinero es una
-- transferencia. (Ronda 4b: solo las subcuentas de 2100, como el
-- importador, fn_banco_cuenta_de. Antes una tarjeta dada de alta en otro
-- pasivo —la personal de Edgar en 2900, para sus tickets— hacía de 2900 una
-- «tarjeta propia»: la bandeja ofrecía «A 2900» como transferencia, sin
-- motivo, y su lado quedaba «en tránsito» para siempre.)
-- (Ronda 4b: en plpgsql —ver fn_banco_caja—. Las dos preguntas, en el
-- mismo orden y con la misma respuesta: ninguna da nulo, así que el
-- coalesce de antes no hacía nada. El banco se pregunta en una expresión
-- simple: así la función de c3 se lee una vez por transacción y no una
-- por cuenta.)
create or replace function public.fn_banco_es_propia(p_cuenta text)
returns boolean
language plpgsql
stable
set search_path = public, pg_temp
as $$
begin
  if fn_puente_es_banco(p_cuenta) and p_cuenta is distinct from fn_banco_caja() then
    return true;
  end if;
  return exists (select 1 from tarjetas t join cuentas c on c.codigo = t.cuenta
                  where t.cuenta = p_cuenta and left(t.cuenta, 5) = '2100-' and c.tipo = 'pasivo'
                    and c.saldo_normal = 'haber');
end $$;
revoke execute on function public.fn_banco_es_propia(text) from public, anon, authenticated, service_role;

-- ¿Una cuenta del banco (activo) o de tarjeta (pasivo)? 'banco', 'tarjeta'
-- o nulo si no es propia (la caja chica no tiene estado de cuenta: su
-- «conciliación» es contar el efectivo).
-- (Ronda 4b: en plpgsql, la misma expresión —ver fn_banco_caja—.)
create or replace function public.fn_banco_tipo_cuenta(p_cuenta text)
returns text
language plpgsql
stable
set search_path = public, pg_temp
as $$
begin
  return case when fn_puente_es_banco(p_cuenta) and p_cuenta is distinct from fn_banco_caja() then 'banco'
              when fn_banco_es_propia(p_cuenta) then 'tarjeta' end;
end $$;
revoke execute on function public.fn_banco_tipo_cuenta(text) from public, anon, authenticated, service_role;

-- ¿Casa la descripción normalizada con el descriptor de esa clave?
create or replace function public.fn_banco_dice(p_clave text, p_desc text)
returns boolean
language sql
stable
set search_path = public, pg_temp
as $$ select coalesce((select coalesce(p_desc, '') ~* d.patron from banco_descriptores d where d.clave = p_clave), false) $$;
revoke execute on function public.fn_banco_dice(text, text) from public, anon, authenticated, service_role;

-- (Fase 11c) ¿Nombra el movimiento la nómina? El descriptor «nomina» como
-- PALABRA ENTERA («GUSTO», no «AUGUSTO») en su NAME y su MEMO (desc_norm y
-- memo), normalizados aquí como fn_banco_norm: el texto de R6. El único sitio
-- que lo decide, para R6 y para c15 (por eso authenticated la ejecuta; al
-- equipo le dice false). (La de un argumento, de la primera versión de esta
-- fase, no llegó a producción: si una base de pruebas la tiene, se quita.)
-- UN ZELLE, NUNCA: su nota la escribe una persona («con gusto, gracias»).
drop function if exists public.fn_banco_dice_nomina(text);
create or replace function public.fn_banco_dice_nomina(p_desc text, p_memo text)
returns boolean
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v text := btrim(regexp_replace(upper(concat_ws(' ', p_desc, p_memo)), '[^[:alnum:]#&]+', ' ', 'g'));
begin
  return v !~ '\mZELLE\M'
         and coalesce((select v ~* ('\m(' || d.patron || ')\M') from banco_descriptores d where d.clave = 'nomina'), false);
end $$;
revoke execute on function public.fn_banco_dice_nomina(text, text) from public, anon, authenticated, service_role;
grant  execute on function public.fn_banco_dice_nomina(text, text) to authenticated;

-- (Ronda 4) LOS 4 ÚLTIMOS DE LA OTRA CUENTA que nombra una transferencia
-- («ONLINE TRANSFER TO CHK ...7781», «TO SAV XXXXXX1097», «FROM ACCT
-- XXXX1234»), o nulo.
create or replace function public.fn_banco_otra_cuenta(p_dn text)
returns text
language sql
immutable
set search_path = public, pg_temp
as $$
  select right(substring(coalesce(p_dn, '') from '(?:^| )(?:CHK|CHECKING|SAV|SAVINGS|ACCT|ACCOUNT|DDA|MMA) X*([0-9]{4,})(?: |$)'), 4)
$$;
revoke execute on function public.fn_banco_otra_cuenta(text) from public, anon, authenticated, service_role;

-- (Ronda 4b) LOS 4 ÚLTIMOS DE LA TARJETA que nombra el PAGO de una tarjeta
-- visto en el banco («PAYMENT TO CHASE CARD ENDING IN 5555», «CARD
-- XXXX5555», «CRD 5555»), o nulo. Solo del lado que paga: en la tarjeta,
-- «ENDING IN …» puede ser su propio número. Una tarjeta nueva antes de su
-- primer statement también es un número que se reconoce o se pregunta:
-- antes su pago salía «A 2100-2013» o a cualquier tarjeta, sin motivo.
create or replace function public.fn_banco_otra_tarjeta(p_dn text)
returns text
language sql
immutable
set search_path = public, pg_temp
as $$
  select right(coalesce(substring(coalesce(p_dn, '') from '(?:^| )(?:CARD|CRD)(?: ENDING(?: IN)?| NO| #)? X*([0-9]{4,})(?: |$)'),
                        substring(coalesce(p_dn, '') from '(?:^| )ENDING(?: IN)? X*([0-9]{4})(?: |$)')), 4)
$$;
revoke execute on function public.fn_banco_otra_tarjeta(text) from public, anon, authenticated, service_role;

-- DE QUÉ CUENTA DE LA EMPRESA ES UN NÚMERO (sus 4 últimos), o nulo: solo
-- de una cuenta PROPIA con estado de cuenta (fn_banco_es_propia), por lo
-- que la reconoce: una tarjeta activa de la empresa dada de alta (o la
-- débito de un banco); un banco cuyos estados de cuenta de verdad lo traen
-- (un OFX, o el lote con que Edgar lo confirmó: «confirmo_cuenta», que sirve
-- también para dar de alta el número de la reserva ANTES de su primer
-- estado de cuenta); o (ronda 4b) el nombre con que la trae QuickBooks en el
-- mapeo de la apertura («Chase Chk 4392» es 1010). No un código del plan que
-- se le parezca. Una tarjeta dada de alta en otro pasivo (la personal de
-- Edgar en 2900) no es de la empresa: ver fn_banco_personal_de.
-- (Ronda 4d) Del nombre de QuickBooks, solo el número que va CON el nombre
-- de la cuenta («Chase Chk 4392», «Amex Gold (1007)»): un nombre que es
-- solo cifras («1007», así trae QuickBooks la Gold de Edgar) es el número
-- con que QuickBooks numera esa cuenta en su plan, no el de su banco. Antes
-- hacía de ····1007 un número de la Gold: un pase a una cuenta ····1007 de
-- otro salía como dinero a la tarjeta de la empresa, y una cuenta personal
-- ····1007 no se podía dar de alta (MX004).
create or replace function public.fn_banco_numero_de(p_u4 text)
returns text
language sql
stable
set search_path = public, pg_temp
as $$
  select coalesce((select t.cuenta from tarjetas t
                    where t.ultimos4 = p_u4 and t.activa and fn_banco_es_propia(t.cuenta) order by t.cuenta limit 1),
                  (select a.cuenta from archivos_banco a
                    where a.ultimos4 = p_u4 and a.retirado_el is null and (a.formato in ('ofx_sgml', 'ofx_xml') or a.cuenta_confirmada)
                    order by a.importado_el desc limit 1),
                  (select m.cuenta from apertura_mapeo_qb m
                    where m.tipo = 'cuenta' and m.cuenta is not null and fn_banco_es_propia(m.cuenta)
                      and m.nombre_qb ~ ('(^|[^0-9])' || p_u4 || '([^0-9]|$)')
                      and m.nombre_qb !~ '^[[:space:][:punct:]]*[0-9]+[[:space:][:punct:]]*$'
                    order by m.cuenta limit 1))
   where p_u4 ~ '^[0-9]{4}$'
$$;
revoke execute on function public.fn_banco_numero_de(text) from public, anon, authenticated, service_role;

-- (Ronda 4b) ¿ES UNA CUENTA PERSONAL DE EDGAR que él dio de alta A
-- PROPÓSITO? Su nombre, o nulo. La de banco_cuentas_personales (activa), o
-- su tarjeta personal dada de alta en c3 en la cuenta del accionista (2900,
-- para que sus tickets de la empresa vayan a «préstamo del accionista").
-- Nada más: un número que no se conoce no es personal por defecto.
create or replace function public.fn_banco_personal_de(p_u4 text)
returns text
language sql
stable
set search_path = public, pg_temp
as $$
  select coalesce((select p.nombre from banco_cuentas_personales p where p.ultimos4 = p_u4 and p.activa),
                  (select format('%s (su tarjeta personal, dada de alta en %s)', t.titular, t.cuenta)
                     from tarjetas t join cuentas c on c.codigo = t.cuenta
                    where t.ultimos4 = p_u4 and t.activa and c.tipo = 'pasivo' and c.etiqueta_fiscal = 'accionista'
                    order by t.cuenta limit 1))
   where p_u4 ~ '^[0-9]{4}$'
$$;
revoke execute on function public.fn_banco_personal_de(text) from public, anon, authenticated, service_role;

-- (Ronda 4c) ¿UNA DEUDA DE LA EMPRESA CON UN BANCO? La línea de crédito
-- (2510) y los préstamos (2520, 2530): las cuentas 25xx de pasivo del plan
-- de c1, imputables y que no son del accionista. No traen estado de cuenta
-- a esta app (su saldo lo llevan sus cuotas y sus desembolsos), pero el
-- banco nombra su número cuando el dinero va o viene de ellas («ONLINE
-- TRANSFER FROM ACCT ...8899»). Ese número se da de alta como de la
-- empresa con un lote vacío a su cuenta (fn_banco_importar_filas con
-- "confirmo_cuenta": true y "filas": []), como la reserva antes de su
-- primer estado de cuenta, y EL CRITERIO (fn_banco_otro_lado) lo reconoce:
-- «propia», de tipo «deuda». Antes la bandeja lo aconsejaba y el lote daba
-- MX004 («no es una cuenta de banco ni una tarjeta»): la línea de crédito
-- no se reconocía nunca.
create or replace function public.fn_banco_es_deuda(p_cuenta text)
returns boolean
language plpgsql
stable
set search_path = public, pg_temp
as $$
begin
  return exists (select 1 from cuentas c
                  where c.codigo = p_cuenta and left(c.codigo, 2) = '25' and c.tipo = 'pasivo' and c.imputable
                    and coalesce(c.etiqueta_fiscal, '') not in ('accionista', 'distribucion'));
end $$;
revoke execute on function public.fn_banco_es_deuda(text) from public, anon, authenticated, service_role;

-- (Ronda 4c) ¿A QUIÉN NOMBRA la descripción del banco (NAME, normalizada)?
-- Las palabras que quedan, en una línea, quitadas las del banco (las de
-- fn_banco_nombra_alguien) y las de una transferencia entre cuentas (SAV,
-- MMA, BOOK, MONEY MARKET, REALTIME, BANKING…); nulo si no queda ninguna.
-- «ONLINE TRANSFER TO SAVINGS» no nombra a nadie; «ONLINE TRANSFER TO EDGAR
-- M PERSONAL» nombra a «EDGAR PERSONAL»; «HOME DEPOT 6345», a «HOME
-- DEPOT». La usa EL CRITERIO: una transferencia SIN número que nombra a
-- alguien no se supone entre cuentas propias (se pregunta), y un lado que
-- nombra a alguien no casa solo con el otro lado de una transferencia.
-- (Su lista es la de fn_banco_nombra_alguien más las de una transferencia:
-- aquella decide si un pago es «sin nombre» y no cambia. Escrita palabra
-- por palabra en plpgsql, con la lista en una expresión regular: con la
-- consulta de aquella costaba un tercio de cada llamada a EL CRITERIO.)
create or replace function public.fn_banco_nombrado(p_dn text)
returns text
language plpgsql
immutable
set search_path = public, pg_temp
as $$
declare
  -- (las palabras del banco —las de fn_banco_nombra_alguien— y las de una
  -- transferencia entre cuentas: «TO SAV», «MONEY MARKET», «ONLINE BANKING
  -- TRANSFER», «REALTIME»…)
  v_banco constant text := '^(' || 'CHECK|CHK|CHEQUE|ACH|DEBIT|DEBITO|CREDIT|PAYMENT|PAYMENTS|PMT|PYMT|PMNT|ONLINE|BILL|BILLPAY|PAY|WEB|PPD|'
                             || 'CCD|TEL|IND|INDN|DES|ENTRY|DESCR|DESC|SEC|FROM|FOR|THE|DIRECT|DEP|DEPOSIT|EPAY|EPAYMENT|WIRE|TRANSFER|'
                             || 'XFER|OUTGOING|INCOMING|OUT|WITHDRAWAL|WITHDRAW|POS|PURCHASE|CARD|RECURRING|AUTOPAY|AUTO|ELECTRONIC|ORIG|'
                             || 'TRN|REF|CONF|CONFIRMATION|TRACE|EFT|ZELLE|NAME|DATE|EED|NUM|NUMBER|TRANSACTION|ITEM|FEE|SERVICE|BANK|'
                             || 'ORDER|MOBILE|EXTERNAL|INTERNAL|SENT|ACCOUNT|ACCT|SAVINGS|CHECKING|PAID|BUSINESS|COMPANY|AND|TO|ID|CO|NO|'
                             || 'NR|OF|ON|IN|AT|BY|DR|CR|AM|PM|XX|SAV|SAVING|MMA|MMK|DDA|BOOK|MONEY|MARKET|SHARE|DRAFT|REALTIME|SCHEDULED|'
                             || 'DOMESTIC|VIA|BANKING|REFERENCE|SAME|DAY' || ')$';
  v_pal   text[];
  v_out   text[] := '{}';
  i       int;
begin
  if coalesce(p_dn, '') = '' then
    return null;
  end if;
  -- (cada palabra, sin «&» ni «#» —AT&T es ATT, TRACE# es TRACE—)
  v_pal := regexp_split_to_array(regexp_replace(p_dn, '[&#]', '', 'g'), ' ');
  for i in 1 .. coalesce(array_length(v_pal, 1), 0) loop
    if v_pal[i] ~ '^[[:alpha:]]{2,}$'
       and (v_pal[i] !~ v_banco
            -- (BANK o MOBILE detrás de un nombre: US BANK, T MOBILE)
            or (v_pal[i] in ('BANK', 'MOBILE') and i > 1 and v_pal[i - 1] ~ '^[[:alpha:]]+$' and v_pal[i - 1] !~ v_banco)) then
      v_out := v_out || v_pal[i];
    end if;
  end loop;
  return nullif(array_to_string(v_out, ' '), '');
end $$;
revoke execute on function public.fn_banco_nombrado(text) from public, anon, authenticated, service_role;

-- (Ronda 4d) EL EMISOR DE UNA TARJETA que nombra un texto (el pago de una
-- tarjeta visto en el banco: «AMEX EPAYMENT», «CHASE CREDIT CRD AUTOPAY»,
-- «BANK OF AMERICA CREDIT CARD BILL PAYMENT»; o el nombre de una tarjeta de
-- la empresa: «Amex Business Gold»), en una palabra fija, o nulo si no
-- nombra ninguno de los que se conocen. Chase va el último: es también el
-- banco de Edgar, y su nombre sale en sus propias descripciones.
create or replace function public.fn_banco_emisor(p_txt text)
returns text
language sql
immutable
set search_path = public, pg_temp
as $$
  select case
           when x.p ~ '(^| )(AMEX|AMERICAN EXPRESS)( |$)' then 'AMERICAN EXPRESS'
           when x.p ~ '(^| )(BANK OF AMERICA|BK OF AMER|BK OF AMERICA|BOFA)( |$)' then 'BANK OF AMERICA'
           when x.p ~ '(^| )(CAPITAL ONE|CAPITALONE|CAP ONE)( |$)' then 'CAPITAL ONE'
           when x.p ~ '(^| )(CITI|CITIBANK|CITICARD|CITICARDS|CITI CARD)( |$)' then 'CITI'
           when x.p ~ '(^| )DISCOVER( |$)' then 'DISCOVER'
           when x.p ~ '(^| )WELLS FARGO( |$)' then 'WELLS FARGO'
           when x.p ~ '(^| )(BARCLAYS|BARCLAYCARD|BARCLAY)( |$)' then 'BARCLAYS'
           when x.p ~ '(^| )(US BANK|U S BANK|USBANK)( |$)' then 'US BANK'
           when x.p ~ '(^| )(SYNCHRONY|SYNCB)( |$)' then 'SYNCHRONY'
           when x.p ~ '(^| )(APPLE CARD|APPLECARD|GOLDMAN SACHS|GS BANK)( |$)' then 'APPLE CARD'
           when x.p ~ '(^| )(NAVY FEDERAL|NAVY FCU|NAVY FED)( |$)' then 'NAVY FEDERAL'
           when x.p ~ '(^| )(CHASE|JPMORGAN CHASE)( |$)' then 'CHASE'
         end
    from (select fn_banco_norm(p_txt) as p) x
$$;
revoke execute on function public.fn_banco_emisor(text) from public, anon, authenticated, service_role;

-- (Ronda 4d) LOS EMISORES DE LAS TARJETAS DE LA EMPRESA, por lo que dicen
-- su cuenta del plan y su alta (las de Edgar: «Amex Business Gold» y «Amex
-- Business Blue», American Express). Vacío si no se sabe el de ninguna: EL
-- CRITERIO no supone nada entonces.
create or replace function public.fn_banco_emisores_propios()
returns text[]
language plpgsql
stable
set search_path = public, pg_temp
as $$
begin
  return coalesce((select array_agg(distinct e.e order by e.e)
                     from (select fn_banco_emisor(concat_ws(' ', c.nombre, c.nombre_en, t.titular, t.notas)) as e
                             from tarjetas t join cuentas c on c.codigo = t.cuenta
                            where t.activa and left(t.cuenta, 5) = '2100-' and c.tipo = 'pasivo' and c.saldo_normal = 'haber') e
                    where e.e is not null), '{}'::text[]);
end $$;
revoke execute on function public.fn_banco_emisores_propios() from public, anon, authenticated, service_role;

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

-- (Ronda 4c) ¿SON LAS DOS MITADES DEL MISMO DINERO? Con EL CRITERIO de cada
-- una (fn_banco_otro_lado) y su cuenta. {"contradice": <por qué, o nulo>,
-- "solas": true|false}:
--   contradice  una de las dos dice que el dinero fue a (o vino de) OTRO
--               sitio: una cuenta personal de Edgar dada de alta, un número
--               que no se conoce, el número de otra cuenta de la empresa (no
--               la de la otra mitad), o alguien que nombra sin número. Se
--               juntan solo con su motivo escrito (y la bandeja lo pide);
--   solas       sin contradicción, y cada una lo confirma: nombra la cuenta
--               de la otra, o dice que es dinero entre cuentas propias sin
--               nombrar ninguna; o, sin decirlo y sin nombrar a nadie (un
--               «DEPOSIT» a secas), la otra la nombra a ella por su número.
--               Solo así casan solas (R3, y R1 con la línea que espera).
-- Dos mitades que nombran el mismo número se contradicen solas: ese número
-- no es de las dos cuentas. Sin criterio (nulo) cuenta como un tercero que
-- no nombra a nadie.
-- (Ronda 4d) Un CHEQUE (el tercero con «cheque») tampoco es la mitad de una
-- transferencia: es el pago a un tercero. Antes contaba como un «DEPOSIT» a
-- secas y, con «Desde 1010» pulsado en la reserva, el cheque 1234 de Chase
-- por lo mismo, tres días antes, casaba solo como «la otra mitad».
create or replace function public.fn_banco_lados(p_a jsonb, p_cta_a text, p_b jsonb, p_cta_b text)
returns jsonb
language plpgsql
immutable
set search_path = public, pg_temp
as $$
declare
  v_por text[] := '{}';
  v_ok  boolean := true;
  x     record;
begin
  for x in select * from (values (coalesce(p_a, '{"clase": "tercero"}'::jsonb), p_cta_a, coalesce(p_b, '{"clase": "tercero"}'::jsonb), p_cta_b),
                                 (coalesce(p_b, '{"clase": "tercero"}'::jsonb), p_cta_b, coalesce(p_a, '{"clase": "tercero"}'::jsonb), p_cta_a))
                           as t(ol, cta, ol2, cta2) loop
    if x.ol->>'clase' = 'personal' then
      v_por := v_por || format('el de %s dice que es la cuenta ····%s, tu cuenta personal (%s, dada de alta)', x.cta,
                               x.ol->>'ultimos4', x.ol->>'nombre');
    elsif x.ol->>'clase' = 'desconocida' then
      v_por := v_por || format('el de %s dice que es la cuenta ····%s, que no conozco', x.cta, x.ol->>'ultimos4');
    elsif x.ol->>'clase' = 'propia' and (x.ol->>'cuenta') is distinct from x.cta2 then
      v_por := v_por || format('el de %s dice que es la cuenta ····%s, que es %s', x.cta, x.ol->>'ultimos4', x.ol->>'cuenta');
    elsif x.ol->>'clase' = 'tercero' and x.ol ? 'emisor' then
      v_por := v_por || format('el de %s paga una tarjeta de %s, y ninguna tarjeta de la empresa es de %s', x.cta, x.ol->>'emisor',
                               x.ol->>'emisor');
    elsif x.ol->>'clase' = 'tercero' and x.ol ? 'nombra' then
      v_por := v_por || format('el de %s nombra a «%s», no a una cuenta propia', x.cta, x.ol->>'nombra');
    elsif x.ol->>'clase' = 'tercero' and x.ol ? 'cheque' then
      v_por := v_por || format('el de %s es el cheque %s: el pago a un tercero, no dinero entre cuentas propias', x.cta,
                               x.ol->>'cheque');
    end if;
    v_ok := v_ok and (x.ol->>'clase' = 'propia_sin_numero'
                      or (x.ol->>'clase' = 'propia' and x.ol->>'cuenta' = x.cta2)
                      or (x.ol->>'clase' = 'tercero' and not (x.ol ? 'nombra') and not (x.ol ? 'cheque')
                          and x.ol2->>'clase' = 'propia' and x.ol2->>'cuenta' = x.cta));
  end loop;
  return jsonb_build_object('contradice', case when cardinality(v_por) > 0 then array_to_string(v_por, '; ') end,
                            'solas', v_ok and cardinality(v_por) = 0);
end $$;
revoke execute on function public.fn_banco_lados(jsonb, text, jsonb, text) from public, anon, authenticated, service_role;

-- (Ronda 4c) Las dos mitades cuando una ya está en el libro: el movimiento
-- y la LÍNEA de una transferencia que espera su otro lado (la que posteó
-- otro movimiento con fn_banco_transferencia: «Desde 1010» en la reserva).
-- Con el movimiento que la posteó (el origen de su asiento); sin él, con
-- la otra cuenta del asiento, como si dijera «entre cuentas propias».
create or replace function public.fn_banco_lados_linea(m public.movimientos_banco, p_asiento uuid)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  m0     movimientos_banco;
  v_otra text;
begin
  select x.* into m0
    from asientos a
    join movimientos_banco x on x.id = (case when a.origen_id ~ '^[0-9a-fA-F-]{36}$' then a.origen_id::uuid end)
   where a.id = p_asiento and a.origen_tabla = 'movimientos_banco' and x.id <> m.id;
  if found then
    return fn_banco_lados(fn_banco_otro_lado(m), m.cuenta, fn_banco_otro_lado(m0), m0.cuenta);
  end if;
  select l.cuenta into v_otra
    from asiento_lineas l where l.asiento_id = p_asiento and l.cuenta <> m.cuenta order by l.orden limit 1;
  return fn_banco_lados(fn_banco_otro_lado(m), m.cuenta, '{"clase": "propia_sin_numero"}'::jsonb, v_otra);
end $$;
revoke execute on function public.fn_banco_lados_linea(public.movimientos_banco, uuid) from public, anon, authenticated, service_role;

-- (Ronda 4) ¿Por qué una transferencia de este movimiento a (o desde)
-- p_cuenta necesita su motivo? Nulo si no: el banco nombra OTRA cuenta
-- (····7781, que no es la de p_cuenta), o, entre dos bancos, p_cuenta
-- nunca trajo su estado de cuenta (la reserva por abrir: no se sabe que el
-- dinero llegó, y quedaría «en tránsito» para siempre sin que nada lo
-- dijera). (Ronda 4b: con lo que es ese número —de otra cuenta de la
-- empresa, una cuenta personal de Edgar dada de alta, o uno que no se
-- conoce—, y también la tarjeta que nombra el pago de una tarjeta. La
-- regla va en fn_banco_dudosa, con el otro lado ya leído: la bandeja la
-- pide por cada cuenta propia que ofrece.) (Ronda 4c: con EL CRITERIO;
-- también la transferencia sin número que nombra a alguien —«TO EDGAR M
-- PERSONAL»—: no dice que sea una cuenta propia. La deuda propia, la
-- línea de crédito, es «otra cuenta» como cualquiera.)
create or replace function public.fn_banco_dudosa(p_ol jsonb, p_cuenta_mov text, p_cuenta text)
returns text
language plpgsql
stable
set search_path = public, pg_temp
as $$
begin
  if p_ol->>'clase' = 'propia' and (p_ol->>'cuenta') is distinct from p_cuenta then
    return format('el banco dice que es la cuenta ····%s, que es %s', p_ol->>'ultimos4', p_ol->>'cuenta');
  elsif p_ol->>'clase' = 'personal' then
    return format('el banco dice que es la cuenta ····%s, tu cuenta personal (%s, dada de alta)', p_ol->>'ultimos4', p_ol->>'nombre');
  elsif p_ol->>'clase' = 'desconocida' then
    return format('el banco dice que es la cuenta ····%s, que no conozco: no es de ningún estado de cuenta ni tarjeta de la empresa, '
                  'ni la diste de alta como tuya', p_ol->>'ultimos4');
  elsif p_ol->>'clase' = 'tercero' and p_ol ? 'nombra' then
    return format('el banco nombra a «%s», sin número de cuenta: no dice que sea una cuenta propia', p_ol->>'nombra');
  -- (entre dos bancos: el pago de una tarjeta desde el banco operativo,
  -- cuyo estado de cuenta llega cada mes, no)
  elsif fn_banco_tipo_cuenta(p_cuenta) = 'banco' and fn_banco_tipo_cuenta(p_cuenta_mov) = 'banco'
        and not exists (select 1 from archivos_banco a where a.cuenta = p_cuenta and a.retirado_el is null) then
    return format('%s nunca trajo su estado de cuenta: no se sabe que el dinero llegó allí', p_cuenta);
  end if;
  return null;
end $$;
revoke execute on function public.fn_banco_dudosa(jsonb, text, text) from public, anon, authenticated, service_role;
create or replace function public.fn_banco_transferencia_dudosa(m public.movimientos_banco, p_cuenta text)
returns text
language sql
stable
set search_path = public, pg_temp
as $$
  select fn_banco_dudosa(fn_banco_otro_lado(m), m.cuenta, p_cuenta)
$$;
revoke execute on function public.fn_banco_transferencia_dudosa(public.movimientos_banco, text)
  from public, anon, authenticated, service_role;

-- (Ronda 4c) ¿POR QUÉ ESTE MOVIMIENTO NO SE POSTEA COMO TRANSFERENCIA A (O
-- DESDE) p_cuenta SIN SU MOTIVO? Lo miran, con la misma función,
-- fn_banco_transferencia (que lo frena) y la bandeja (que marca su «A …» o
-- «Desde …» con «pide_motivo»): así ningún botón, pulsado tal cual, falla.
-- {"que", "texto"}, o nulo si entra sin motivo:
--   senal          su descripción no dice que sea dinero entre cuentas
--                  propias: ni transferencia, ni (a una tarjeta) el emisor o
--                  sus 4 últimos; en la tarjeta, que es un pago;
--   dudosa         EL CRITERIO dice otra cosa (fn_banco_dudosa: otra cuenta
--                  de la empresa, una personal, un número que no se conoce,
--                  alguien sin número), o es un banco que nunca trajo su
--                  estado de cuenta;
--   contrapartida  en p_cuenta, lo pendiente por ese mismo dinero en esos
--                  días (a 10 días o menos, el signo contrario) dice que fue
--                  a (o vino de) otro sitio, y no hay otro que no lo diga (el
--                  pase a la cuenta personal de Edgar no es el otro lado del
--                  pago a la Gold). Antes «Desde 1010» entraba sin motivo y,
--                  en la misma llamada, el pase a la personal casaba solo con
--                  su línea: el pago de la tarjeta personal quedaba como el de
--                  la Gold.
-- (Lo que ya está en el libro —su otro lado clasificado, la línea de la
-- transferencia que lo espera— lo mira aparte fn_banco_transferencia; la
-- bandeja ya lo propone antes.)
create or replace function public.fn_banco_transferencia_motivo(m public.movimientos_banco, p_cuenta text, p_ol jsonb)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_tipo  text := fn_banco_tipo_cuenta(m.cuenta);
  v_tipo2 text := fn_banco_tipo_cuenta(p_cuenta);
  v_senal boolean;
  v_dud   text;
  v_c     text;
begin
  v_senal := case
               when v_tipo = 'tarjeta' and m.monto > 0 then fn_banco_dice('pago_recibido', m.desc_norm)
               when v_tipo = 'tarjeta' then false
               when v_tipo2 = 'tarjeta' and m.monto > 0 then false
               -- (el pago de una TARJETA, solo con su señal —el emisor o sus 4
               -- últimos—: «ONLINE TRANSFER TO CHK ...7781» no lo es)
               when v_tipo2 = 'tarjeta'
                 then fn_banco_dice('pago_tarjeta', m.desc_norm)
                      or exists (select 1 from tarjetas t where t.cuenta = p_cuenta and t.ultimos4 ~ '^[0-9]{4}$'
                                    and m.desc_norm ~ ('(^| )' || t.ultimos4 || '( |$)'))
               when coalesce(m.tipo_banco, '') = 'XFER' or fn_banco_dice('transferencia', m.desc_norm) then true
               else false end;
  if not v_senal then
    return jsonb_build_object('que', 'senal');
  end if;
  v_dud := fn_banco_dudosa(p_ol, m.cuenta, p_cuenta);
  if v_dud is not null then
    return jsonb_build_object('que', 'dudosa', 'texto', v_dud);
  end if;
  select string_agg(format('el del %s por %s («%s»): %s', y.fecha, y.monto, coalesce(y.descripcion, ''), y.c), '; '
                    order by abs(y.fecha - m.fecha), y.fecha)
    into v_c
    from (select x.fecha, x.monto, x.descripcion,
                 fn_banco_lados(p_ol, m.cuenta, fn_banco_otro_lado(x), x.cuenta)->>'contradice' as c
            from movimientos_banco x
           where x.cuenta = p_cuenta and x.estado = 'pendiente' and x.monto = -m.monto
             and x.fecha between m.fecha - 10 and m.fecha + 10 and x.fecha >= fn_puente_corte()
             and (x.posible_duplicado_de is null or x.duplicado = 'no_es_el_mismo')) y
  having count(*) > 0 and bool_and(y.c is not null);
  if v_c is not null then
    return jsonb_build_object('que', 'contrapartida',
                              'texto', format('en %s, lo pendiente por ese mismo dinero en esos días dice que fue a (o vino de) otro sitio: '
                                              '%s', p_cuenta, v_c));
  end if;
  return null;
end $$;
revoke execute on function public.fn_banco_transferencia_motivo(public.movimientos_banco, text, jsonb)
  from public, anon, authenticated, service_role;

-- (Ronda 4c) EL CRITERIO EN UN COBRO: un depósito que nombra una cuenta de
-- la empresa por su número (la de Chase, ····4392; la línea de crédito) no
-- es el cobro de un cliente. Registrarlo o casarlo como cobro pide su
-- porqué (p_donde: dónde se escribe): para con MX008 y dice qué es. Lo
-- llaman fn_banco_cobrar y fn_banco_casar_con (un cobro, o sus líneas).
-- Antes el pase de Chase que llegaba primero a la reserva se cobraba a
-- una factura con su botón, sin motivo.
-- (Ronda 4d) Y la cuenta PERSONAL de Edgar dada de alta: su dinero no es el
-- de un cliente (EL CONTROL lo pondría en rojo); si de verdad un cliente le
-- pagó a él y él lo pasó a la empresa, se dice en el motivo.
create or replace function public.fn_banco_cobro_propia(m public.movimientos_banco, p_donde text)
returns void
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_ol jsonb;
begin
  if m.monto <= 0 then
    return;
  end if;
  v_ol := fn_banco_otro_lado(m);
  if v_ol->>'clase' = 'personal' then
    raise exception using errcode = 'MX008',
      message = format('El banco dice que este depósito viene de tu cuenta personal ····%s (%s, dada de alta): es tu dinero (un préstamo '
                       'a la empresa, 2900; una aportación, 3100; lo que devuelves, 1130), no el cobro de un cliente. Si de verdad es '
                       'el cobro de una factura (un cliente que te pagó a ti y lo pasaste a la empresa), dilo en %s.',
                       v_ol->>'ultimos4', v_ol->>'nombre', p_donde);
  end if;
  if v_ol->>'clase' = 'propia' then
    raise exception using errcode = 'MX008',
      message = format('El banco dice que este depósito viene de ····%s, %s (%s): %s, no el cobro de un cliente. %s Si de verdad es el '
                       'cobro de una factura, dilo en %s.', v_ol->>'ultimos4', v_ol->>'cuenta',
                       coalesce((select c.nombre from cuentas c where c.codigo = v_ol->>'cuenta'), 'sin nombre'),
                       case when v_ol->>'tipo' = 'deuda' then 'es su desembolso' else 'es dinero entre cuentas propias' end,
                       case when v_ol->>'tipo' = 'deuda'
                            then format('Va a %s (fn_banco_clasificar con {"cuenta": "%s"}).', v_ol->>'cuenta', v_ol->>'cuenta')
                            else format('Es una transferencia: cásalo con su otro lado, o confírmalo desde %s (fn_banco_transferencia).',
                                        v_ol->>'cuenta') end,
                       p_donde);
  end if;
end $$;
revoke execute on function public.fn_banco_cobro_propia(public.movimientos_banco, text) from public, anon, authenticated, service_role;

-- (Ronda 4d) EL COBRO QUE YA NOMBRA ESTE MOVIMIENTO: la app (c3,
-- fn_cobro_registrar con "movimiento_id") registró un cobro con él y no casó
-- solo (EL CRITERIO lo frenó: el banco dice que el dinero viene de una
-- cuenta de la empresa o de la personal de Edgar). Mientras ese cobro siga
-- vigente, su asiento ya tiene este dinero en el libro: postearlo otra vez
-- (como transferencia, o clasificado) lo metería dos veces, con o sin
-- motivo. Se anula el cobro (fn_cobro_anular, con su motivo) o se casa con
-- él (fn_banco_casar_con, con su motivo). En palabras, o nulo.
create or replace function public.fn_banco_cobro_reclama(p_mov uuid)
returns text
language sql
stable
set search_path = public, pg_temp
as $$
  select string_agg(format('el cobro del %s por %s%s (%s)', c.fecha, c.monto, coalesce(' (ref ' || c.referencia || ')', ''), c.id), '; '
                    order by c.fecha, c.id)
    from cobros c
   where c.movimiento_id = p_mov::text and c.estado = 'vigente'
     and not exists (select 1 from banco_casados bc where bc.movimiento_id = p_mov and bc.deshecho_el is null)
$$;
revoke execute on function public.fn_banco_cobro_reclama(uuid) from public, anon, authenticated, service_role;

-- =====================================================================
-- (Ronda 4d) EL CRITERIO CONTRA EL LIBRO. Lo de arriba responde «¿quién es
-- el otro lado según el banco?» y junta dos mitades del banco
-- (fn_banco_lados). Esto responde «¿lo que dice el banco y lo que dice el
-- libro con que casa (o casaría) se contradicen?», para CUALQUIER casado:
-- un asiento escrito a mano (fn_postear desde el SQL Editor), el cobro que
-- c3 registró con su movimiento, una partida de la apertura, una cuota, lo
-- clasificado, una transferencia. Lo usan R1, R- y la regla de la apertura
-- (no casan solo lo que se contradice), la bandeja y fn_banco_casar_con
-- (piden el motivo), y EL CONTROL (fn_banco_criterio_casados, y su copia en
-- fn_banco_control: lo que un camino deje pasar sale en rojo).
-- =====================================================================

-- LO QUE DICE EL LIBRO DEL OTRO LADO: frente a la línea de la cuenta del
-- movimiento, lo que hay en el asiento (o lo que es el casado):
--   propia      otra cuenta propia con estado de cuenta (un banco, una
--               tarjeta de la empresa: fn_banco_es_propia), con su «tipo»:
--               una transferencia o el pago de una tarjeta;
--   deuda       la línea de crédito o un préstamo (fn_banco_es_deuda): su
--               pago (con sus intereses) o su desembolso;
--   patrimonio  el del accionista (fn_banco_es_accionista: 1130, 2900,
--               3xxx): su préstamo, su aportación, su distribución;
--   cobro       el cobro de un cliente (un cobro de c3, o su cuenta por
--               cobrar o su retención);
--   apertura    una partida en tránsito de la conciliación de apertura (lo
--               que QuickBooks tenía al 30-sep: el cheque a un tercero, el
--               depósito de un cliente);
--   otro        lo demás: un gasto, un costo, un proveedor («solo_gasto»:
--               todo gasto, como los intereses de una deuda).
-- «cuenta»: la que manda; «cuentas»: todas las de enfrente.
create or replace function public.fn_banco_libro_lado(p_asiento uuid, p_cuenta text, p_clase text default null)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_ctas text[];
  v_ori  text;
  v_pro  text;
  v_deu  text;
  v_acc  text;
  v_cxc  boolean;
  v_gas  boolean;
begin
  if p_clase = 'apertura' then
    return '{"clase": "apertura"}'::jsonb;
  end if;
  select a.origen_tabla into v_ori from asientos a where a.id = p_asiento;
  if p_clase = 'cobro' or v_ori = 'cobros' then
    return '{"clase": "cobro"}'::jsonb;
  end if;
  select array_agg(distinct l.cuenta order by l.cuenta) into v_ctas
    from asiento_lineas l where l.asiento_id = p_asiento and l.cuenta is distinct from p_cuenta;
  v_ctas := coalesce(v_ctas, '{}'::text[]);
  select min(x.c) filter (where fn_banco_es_propia(x.c)), min(x.c) filter (where fn_banco_es_deuda(x.c)),
         min(x.c) filter (where fn_banco_es_accionista(x.c)),
         coalesce(bool_or(x.c in (fn_puente_cuenta_de('cxc'), fn_puente_cuenta_de('retencion_cxc'))), false),
         coalesce(bool_and(c.tipo in ('gasto', 'otro_gasto')), false)
    into v_pro, v_deu, v_acc, v_cxc, v_gas
    from unnest(v_ctas) as x(c) left join cuentas c on c.codigo = x.c;
  return case when v_pro is not null
              then jsonb_build_object('clase', 'propia', 'cuenta', v_pro, 'tipo', fn_banco_tipo_cuenta(v_pro), 'cuentas', to_jsonb(v_ctas))
              when v_deu is not null then jsonb_build_object('clase', 'deuda', 'cuenta', v_deu, 'cuentas', to_jsonb(v_ctas))
              when v_acc is not null then jsonb_build_object('clase', 'patrimonio', 'cuenta', v_acc, 'cuentas', to_jsonb(v_ctas))
              when v_cxc then jsonb_build_object('clase', 'cobro', 'cuentas', to_jsonb(v_ctas))
              else jsonb_build_object('clase', 'otro', 'cuentas', to_jsonb(v_ctas), 'solo_gasto', v_gas and cardinality(v_ctas) > 0) end;
end $$;
revoke execute on function public.fn_banco_libro_lado(uuid, text, text) from public, anon, authenticated, service_role;

-- ¿SE CONTRADICEN? Con lo que dice el banco del otro lado (p_ol:
-- fn_banco_otro_lado) y lo que dice el libro (p_libro: fn_banco_libro_lado),
-- y el monto del movimiento. {"contradice": <por qué, o nulo>, "solas":
-- true|false}. Se contradicen:
--   · el libro dice otra cuenta propia o una deuda, y el banco nombra otra
--     cuenta de la empresa, una cuenta personal de Edgar, un número que no
--     se conoce, alguien sin número, la tarjeta de otro emisor, un cheque
--     (el pago a un tercero) o, sin decir transferencia, nombra a alguien;
--   · el libro dice el cobro de un cliente o una partida de QuickBooks, y
--     el banco nombra una cuenta de la empresa o una personal de Edgar;
--   · el libro dice el patrimonio del accionista, y el banco no nombra una
--     cuenta personal de Edgar dada de alta (EL PRINCIPIO de la 4b);
--   · el libro dice otra cosa (un gasto, un proveedor…), y el banco nombra
--     una cuenta de la empresa por su número (salvo los intereses de una
--     deuda que se paga desde el banco: un retiro a su número que va entero
--     a un gasto).
-- Lo coherente no: la personal contra el patrimonio, un tercero (un número
-- que no se conoce, alguien que se nombra, un cheque) contra su cobro, el
-- prestamista contra su deuda. «solas» (casa sin que nadie lo confirme):
-- sin contradicción, y con el libro a una cuenta propia, solo si el banco
-- la confirma (nombra esa cuenta, o dice dinero entre cuentas propias de
-- su clase sin nombrar ninguna); un «DEPOSIT» a secas contra el pase a la
-- reserva escrito a mano espera a Edgar. (La copia escrita en SQL de esta
-- regla está en fn_banco_control, cuadre 59: la app no ejecuta funciones
-- internas; fn_banco_verificar comprueba que dicen lo mismo.)
create or replace function public.fn_banco_criterio(p_monto numeric, p_ol jsonb, p_libro jsonb)
returns jsonb
language plpgsql
immutable
set search_path = public, pg_temp
as $$
declare
  b   text := coalesce(p_ol->>'clase', 'tercero');
  l   text := coalesce(p_libro->>'clase', 'otro');
  v_l text;
  v_b text;
  v_c text;
  v_s boolean := true;
begin
  -- (lo que dice el libro, en palabras)
  v_l := case l when 'propia' then case when p_libro->>'tipo' = 'tarjeta' then format('el pago de la tarjeta %s', p_libro->>'cuenta')
                                        else format('una transferencia con %s', p_libro->>'cuenta') end
                when 'deuda' then format('dinero de o a la deuda %s', p_libro->>'cuenta')
                when 'patrimonio' then format('el patrimonio del accionista (%s)', p_libro->>'cuenta')
                when 'cobro' then 'el cobro de un cliente'
                when 'apertura' then 'una partida en tránsito de QuickBooks (la conciliación de apertura)'
                else format('otra cosa (%s)', coalesce((select string_agg(x, ', ') from jsonb_array_elements_text(p_libro->'cuentas') x),
                                                       'sin cuenta')) end;
  -- (lo que dice el banco, en palabras)
  v_b := case b when 'propia' then format('la cuenta ····%s, que es %s', p_ol->>'ultimos4', p_ol->>'cuenta')
                when 'personal' then format('la cuenta ····%s, tu cuenta personal (%s, dada de alta)', p_ol->>'ultimos4', p_ol->>'nombre')
                when 'desconocida' then format('la cuenta ····%s, que no conozco', p_ol->>'ultimos4')
                when 'propia_sin_numero' then 'dinero entre cuentas propias, sin número'
                else case when p_ol ? 'emisor' then format('el pago de una tarjeta de %s (ninguna de la empresa lo es)', p_ol->>'emisor')
                          when p_ol ? 'cheque' then format('el cheque %s, el pago a un tercero', p_ol->>'cheque')
                          when coalesce((p_ol->>'transferencia')::boolean, false)
                          then format('«%s», a quien nombra sin número de cuenta', p_ol->>'nombra')
                          when p_ol ? 'nombra' then format('a «%s», un tercero', p_ol->>'nombra')
                          else 'un tercero' end end
         || case when coalesce((p_ol->>'por_duplicado')::boolean, false) then ' (lo dice su duplicado)' else '' end;
  if l in ('propia', 'deuda') then
    if b = 'propia' then
      if not coalesce(p_libro->'cuentas' ? (p_ol->>'cuenta'), false) and (p_libro->>'cuenta') is distinct from (p_ol->>'cuenta') then
        v_c := 'contradice';
      end if;
    elsif b in ('personal', 'desconocida') then
      v_c := 'contradice';
    elsif b = 'tercero' and (p_ol ? 'emisor' or coalesce((p_ol->>'transferencia')::boolean, false)) then
      v_c := 'contradice';
    elsif b = 'tercero' and l = 'propia' and (p_ol ? 'cheque' or p_ol ? 'nombra') then
      v_c := 'contradice';
    end if;
    v_s := v_c is null
           and case when b = 'propia' then true
                    when b = 'propia_sin_numero'
                    then case p_ol->>'por' when 'pago_tarjeta' then l = 'propia' and p_libro->>'tipo' = 'tarjeta'
                                           when 'pago_recibido' then l = 'propia' and p_libro->>'tipo' = 'banco'
                                           else l = 'deuda' or p_libro->>'tipo' = 'banco' end
                    -- (el prestamista que cobra su cuota, un «LOAN PMT» sin número)
                    else l = 'deuda' end;
  elsif l in ('cobro', 'apertura') then
    if b in ('propia', 'personal') then
      v_c := 'contradice';
    end if;
    v_s := v_c is null;
  elsif l = 'patrimonio' then
    if b <> 'personal' then
      v_c := 'contradice';
    end if;
    v_s := v_c is null;
  else
    if b = 'propia' and not (coalesce(p_ol->>'tipo', '') = 'deuda' and p_monto < 0 and coalesce((p_libro->>'solo_gasto')::boolean, false)) then
      v_c := 'contradice';
    end if;
    v_s := v_c is null;
  end if;
  if v_c is not null then
    v_c := format('el banco dice que es %s, y el libro dice %s', v_b, v_l)
           || case when l = 'patrimonio' and b <> 'personal'
                   then ': el dinero del banco al patrimonio del accionista va solo desde una cuenta personal tuya dada de alta, o con '
                        'su motivo escrito'
                   when l in ('cobro', 'apertura') then ': ese dinero no es de un tercero'
                   else '' end;
  end if;
  return jsonb_build_object('contradice', v_c, 'solas', v_s);
end $$;
revoke execute on function public.fn_banco_criterio(numeric, jsonb, jsonb) from public, anon, authenticated, service_role;

-- EL CRITERIO de un movimiento contra un asiento (o la clase de un casado:
-- 'apertura', sin asiento), con lo que dice el banco hoy. Lo de arriba, con
-- «libro» y «banco» para decirlo.
create or replace function public.fn_banco_criterio_libro(m public.movimientos_banco, p_asiento uuid, p_clase text default null)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_libro jsonb := fn_banco_libro_lado(p_asiento, m.cuenta, p_clase);
  v_ol    jsonb := fn_banco_otro_lado(m);
begin
  return fn_banco_criterio(m.monto, v_ol, v_libro) || jsonb_build_object('libro', v_libro, 'banco', v_ol);
end $$;
revoke execute on function public.fn_banco_criterio_libro(public.movimientos_banco, uuid, text) from public, anon, authenticated, service_role;

-- EL CRITERIO DE UN CASADO VIVO: lo de arriba con su asiento (o su partida
-- de la apertura), y su motivo escrito (el del casado, o el que Edgar
-- escribió en el asiento que puso ESTE movimiento: «Desde 1010» con su
-- motivo). La cuenta personal vale también si lo era al casarlo
-- (banco_casados.otro_lado, o la procedencia del asiento): darla de baja
-- después —la cerró— no pone en rojo lo que entonces era suyo. Lo que
-- nunca se contradice no se mira: un ticket (recibo), la devolución de un
-- cobro, una regla fija.
create or replace function public.fn_banco_criterio_casado(p_casado uuid)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  bc   banco_casados;
  m    movimientos_banco;
  a    asientos;
  v_ol jsonb;
  v_li jsonb;
  v_mo text;
  v_r  jsonb;
begin
  select * into bc from banco_casados where id = p_casado;
  if not found or bc.deshecho_el is not null or bc.clase in ('recibo', 'devolucion', 'regla') then
    return null;
  end if;
  select * into m from movimientos_banco where id = bc.movimiento_id;
  select * into a from asientos where id = bc.asiento_id;
  v_ol := fn_banco_otro_lado(m);
  if v_ol->>'clase' <> 'personal'
     and (bc.otro_lado->>'clase' = 'personal'
          or (a.origen_tabla = 'movimientos_banco' and a.origen_id = m.id::text and a.procedencia ? 'cuenta_personal')) then
    v_ol := coalesce(case when bc.otro_lado->>'clase' = 'personal' then bc.otro_lado end,
                     jsonb_build_object('clase', 'personal', 'ultimos4', a.procedencia->>'cuenta_personal',
                                        'nombre', coalesce(a.procedencia->>'cuenta_personal_nombre', 'al casarlo')))
            || '{"al_casarlo": true}'::jsonb;
  end if;
  v_li := fn_banco_libro_lado(bc.asiento_id, m.cuenta, bc.clase);
  v_mo := coalesce(fn_banco_limpio(bc.motivo),
                   case when a.origen_tabla = 'movimientos_banco' and a.origen_id = m.id::text
                        then fn_banco_limpio(a.procedencia->>'motivo_edgar') end);
  v_r := fn_banco_criterio(m.monto, v_ol, v_li);
  return v_r || jsonb_strip_nulls(jsonb_build_object('libro', v_li, 'banco', v_ol, 'motivo', v_mo));
end $$;
revoke execute on function public.fn_banco_criterio_casado(uuid) from public, anon, authenticated, service_role;

-- EL CONTROL, la referencia: los casados vivos (de una cuenta, de un tramo
-- de fechas) cuyo lado del banco y cuyo lado del libro se contradicen y no
-- llevan su motivo escrito. Lo usan la conciliación (no se confirma con
-- uno en su tramo), fn_banco_verificar (y comprueba que el cuadre 59 de
-- fn_banco_control cuenta lo mismo) y las pruebas. Por el índice del
-- casado vivo; un ticket, una devolución o una regla fija no se miran.
-- (Solo pasa por EL CRITERIO entero lo que PUEDE contradecirse, sin su
-- motivo: lo que el banco da por transferencia o por el pago de una
-- tarjeta —solo ahí nombra un número, a alguien sin número o un emisor—,
-- lo casado con la cuenta personal de Edgar cuando lo era, o un asiento
-- que tiene enfrente otra cuenta propia o el patrimonio del accionista
-- —ahí también cuenta el cheque, o un tercero—. Lo demás —el cobro de un
-- cliente, un gasto, un proveedor, sin nada de eso— nunca se contradice.
-- Así, con un año de banco, la revisión entera no tarda 4 s más.)
create or replace function public.fn_banco_criterio_casados(p_cuenta text default null, p_desde date default null,
                                                            p_hasta date default null)
returns table (movimiento_id uuid, casado_id uuid, cuenta text, fecha date, monto numeric, descripcion text, clase text,
               regla text, contradice text)
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  r     record;
  v_c   jsonb;
  v_ptr text := (select d.patron from banco_descriptores d where d.clave = 'transferencia');
  v_ppt text := (select d.patron from banco_descriptores d where d.clave = 'pago_tarjeta');
  -- (los bancos, y las cuentas propias y las del patrimonio, una vez y
  -- escritas en una consulta —las de fn_banco_tipo_cuenta, fn_banco_es_propia
  -- y fn_banco_es_accionista—: preguntarlo fila por fila eran 0,35 s con un
  -- año de banco, y cuenta por cuenta, con sus funciones, 7 ms por llamada,
  -- y la conciliación la llama en cada cálculo)
  v_caja text := fn_banco_caja();
  v_ban text[] := array(select c.codigo from cuentas c
                         where left(c.codigo, 2) = '10' and c.tipo = 'activo' and c.saldo_normal = 'debe'
                           and c.regla_obra = 'prohibida' and c.codigo <> v_caja);
  v_esp text[] := v_ban || array(select c.codigo from cuentas c
                                  where (left(c.codigo, 5) = '2100-' and c.tipo = 'pasivo' and c.saldo_normal = 'haber'
                                         and exists (select 1 from tarjetas t where t.cuenta = c.codigo))
                                     or c.tipo = 'capital' or c.etiqueta_fiscal in ('accionista', 'distribucion'));
  v_rxt text := (select '(^| )(' || string_agg(t.ultimos4, '|') || ')( |$)' from tarjetas t
                  where t.activa and t.ultimos4 ~ '^[0-9]{4}$');
begin
  for r in select m.id, m.cuenta, m.fecha, m.monto, m.descripcion, bc.id as cid, bc.clase, bc.regla
             from banco_casados bc
             join movimientos_banco m on m.id = bc.movimiento_id
             left join asientos a on a.id = bc.asiento_id
            where bc.deshecho_el is null and bc.clase not in ('recibo', 'devolucion', 'regla')
              and m.estado in ('casado', 'en_transito')
              and (p_cuenta is null or m.cuenta = p_cuenta)
              and (p_desde is null or m.fecha >= p_desde) and (p_hasta is null or m.fecha <= p_hasta)
              and nullif(btrim(bc.motivo, E' \t\r\n\f' || chr(11)), '') is null
              and not (a.origen_tabla = 'movimientos_banco' and a.origen_id = m.id::text
                       and nullif(btrim(a.procedencia->>'motivo_edgar', E' \t\r\n\f' || chr(11)), '') is not null)
              and (coalesce(m.tipo_banco, '') = 'XFER'
                   or coalesce(coalesce(m.desc_norm, '') ~* v_ptr, false)
                   or (m.monto < 0 and m.cuenta = any (v_ban)
                       and (coalesce(coalesce(m.desc_norm, '') ~* v_ppt, false)
                            or coalesce(coalesce(m.desc_norm, '') ~ v_rxt, false)))
                   or bc.otro_lado->>'clase' = 'personal'
                   or (a.origen_tabla = 'movimientos_banco' and a.origen_id = m.id::text and a.procedencia ? 'cuenta_personal')
                   or exists (select 1 from asiento_lineas l
                               where l.asiento_id = bc.asiento_id and l.cuenta <> m.cuenta and l.cuenta = any (v_esp)))
            order by m.cuenta, m.fecha, m.id loop
    v_c := fn_banco_criterio_casado(r.cid);
    if v_c->>'contradice' is not null and v_c->>'motivo' is null then
      movimiento_id := r.id; casado_id := r.cid; cuenta := r.cuenta; fecha := r.fecha; monto := r.monto;
      descripcion := r.descripcion; clase := r.clase; regla := r.regla; contradice := v_c->>'contradice';
      return next;
    end if;
  end loop;
end $$;
revoke execute on function public.fn_banco_criterio_casados(text, date, date) from public, anon, authenticated, service_role;

-- (Ronda 4b) ¿UNA CUENTA DEL PATRIMONIO DEL ACCIONISTA? El capital (3xxx:
-- 3000, 3100 aportaciones, 3200 distribuciones, 3900) y las del accionista
-- por su etiqueta de c1 (1130 la cuenta por cobrar al accionista, 2900 el
-- préstamo del accionista). El dinero del banco que va a una de ellas pide
-- su motivo escrito (en una S-corp cuenta para la base de Edgar y sus
-- distribuciones), salvo que el banco nombre una cuenta personal de Edgar
-- dada de alta (fn_banco_personal_de).
create or replace function public.fn_banco_es_accionista(p_cuenta text)
returns boolean
language sql
stable
set search_path = public, pg_temp
as $$
  select exists (select 1 from cuentas c
                  where c.codigo = p_cuenta and (c.tipo = 'capital' or c.etiqueta_fiscal in ('accionista', 'distribucion')))
$$;
revoke execute on function public.fn_banco_es_accionista(text) from public, anon, authenticated, service_role;

-- (Ronda 4b) ¿QUÉ EXPLICA HOY ESTE DEPÓSITO? La regla del cuadre 52
-- (fn_banco_control: «depósitos nunca a ingreso»), escrita aquí para que la
-- bandeja y fn_banco_clasificar la apliquen ANTES de postear: un cobro
-- anotado, sin su depósito, por el mismo monto y en su ventana (de 30 días
-- antes a 3 después), o una factura (de hasta 3 días después, no anulada)
-- abierta por ese monto: su cuenta por cobrar, su retención o las dos. En
-- palabras, o nulo. Solo en un banco: un abono en una tarjeta no es el
-- cobro de un cliente. p_facturas: las facturas abiertas del contexto
-- (fn_banco_contexto_facturas), si ya se leyeron. Antes la bandeja ofrecía
-- botones que lo clasificaban sin motivo (el préstamo del accionista, una
-- devolución) y el control se ponía en rojo con solo pulsarlos.
create or replace function public.fn_banco_deposito_explicado(m public.movimientos_banco, p_facturas jsonb default null)
returns text
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v text;
begin
  if not (m.monto > 0 and left(m.cuenta, 2) = '10') then
    return null;
  end if;
  select format('el cobro del %s por %s (anotado, sin su depósito)', cb.fecha, cb.monto) into v
    from cobros cb
   where cb.estado = 'vigente' and cb.movimiento_id is null and cb.cuenta = m.cuenta and cb.monto = m.monto
     and cb.fecha between m.fecha - 30 and m.fecha + 3
   order by cb.fecha, cb.id
   limit 1;
  if v is not null then
    return v;
  end if;
  if jsonb_typeof(p_facturas) = 'array' then
    select format('la factura #%s (%s), abierta por %s', x->>'num', x->>'proyecto_id', (x->>'s1')::numeric + (x->>'s2')::numeric)
      into v
      from jsonb_array_elements(p_facturas) x
     where (x->>'fecha')::date <= m.fecha + 3
       and m.monto in ((x->>'s1')::numeric, (x->>'s2')::numeric, (x->>'s1')::numeric + (x->>'s2')::numeric)
     order by (x->>'id')::bigint
     limit 1;
  else
    select format('la factura #%s (%s), abierta por %s', f.num, f.proyecto_id, ab.s1 + ab.s2) into v
      from facturas f
      cross join lateral (
        select coalesce(sum(lf.monto) filter (where lf.cuenta = (select pc.cuenta from puente_cuentas pc where pc.rol = 'cxc')), 0) as s1,
               coalesce(sum(lf.monto) filter (where lf.cuenta = (select pc.cuenta from puente_cuentas pc
                                                                  where pc.rol = 'retencion_cxc')), 0) as s2
          from asiento_lineas lf
         where lf.partida_tabla = 'facturas' and lf.partida_id = f.id::text) ab
     where f.fecha <= m.fecha + 3 and f.monto >= m.monto and coalesce(f.estado, '') <> 'anulada'
       and m.monto in (ab.s1, ab.s2, ab.s1 + ab.s2)
     order by f.id
     limit 1;
  end if;
  return v;
end $$;
revoke execute on function public.fn_banco_deposito_explicado(public.movimientos_banco, jsonb)
  from public, anon, authenticated, service_role;

-- EL NÚMERO DE UN CHEQUE: el que dice el banco (CHECKNUM), o, si no lo
-- dice, el que trae la descripción («CHECK 1043», «CHK #1043»). Algunos
-- bancos no mandan CHECKNUM y el número solo va en NAME: antes ese cheque
-- no casaba con su partida de la apertura (por su número) ni tenía la
-- ventana de un cheque. Sin ceros a la izquierda. (La misma expresión
-- regular, escrita, en fn_banco_pool: allí va fila por fila.)
-- (Ronda 4c) «TO CHK ...7781» o «FROM CHK ...4392» no es un cheque: es la
-- cuenta de cheques («checking») que nombra una transferencia. Antes se
-- leía como el cheque 7781, y en los primeros 30 días, con la apertura sin
-- conciliar, esa transferencia llevaba el aviso de la apertura como un
-- cheque. CHK o CK detrás de TO o FROM se quitan antes de buscar el
-- número; un cheque de verdad («CHECK 1042», «CHK 1042», «CHECK # 1042»)
-- se lee igual que antes.
create or replace function public.fn_banco_cheque_num(p_cheque text, p_desc text)
returns text
language sql
immutable
set search_path = public, pg_temp
as $$
  select coalesce(nullif(ltrim(fn_banco_limpio(p_cheque), '0'), ''),
                  substring(regexp_replace(fn_banco_norm(p_desc), '(^| )(TO|FROM) (CHK|CK) ', ' ', 'g')
                            from '(?:^| )(?:CHECK|CHK|CHEQUE|CK)(?: NO)? ?#? ?0*([1-9][0-9]{0,9})(?: |$)'))
$$;
revoke execute on function public.fn_banco_cheque_num(text, text) from public, anon, authenticated, service_role;

-- ¿NOMBRA A ALGUIEN la descripción de un movimiento (NAME, normalizada)?
-- Quitadas las palabras del banco (CHECK, ACH, PAYMENT, ONLINE, TO, FROM,
-- ZELLE, DIRECT DEBIT, PPD, TRACE…), los números y las referencias
-- (JPM99ABC), ¿queda una palabra de dos letras o más? «CHECK 1044» o
-- «ACH DEBIT 12345» no nombran a nadie; «ZELLE PAYMENT TO MIGUEL SANCHEZ»,
-- «FPL DIRECT DEBIT ELEC PYMT» y «PROGRESSIVE INS PREM PPD» sí.
-- (Ronda 4: también los nombres de DOS letras y con «&» —«AT&T*BILL
-- PAYMENT», «US BANK PAYMENT», «ZELLE PAYMENT TO JC»—, y BANK o MOBILE
-- detrás de otro nombre —US BANK, T-MOBILE: un acreedor, un proveedor—.
-- Antes solo contaban las de tres letras o más, sin símbolos, y esos tres
-- salían como «pago sin nombre»: con CED a cuenta, su único botón era
-- «Abono a CED» y el teléfono bajaba la deuda con CED. Las palabras de dos
-- letras del banco —TO, ID, CO, NO…— siguen sin contar.)
create or replace function public.fn_banco_nombra_alguien(p_dn text)
returns boolean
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
                        -- (las de dos letras que escribe el banco: «PAYMENT TO»,
                        -- «PPD ID», «ORIG CO NAME», «REF NO», «ACH DR»)
                        'TO', 'ID', 'CO', 'NO', 'NR', 'OF', 'ON', 'IN', 'AT', 'BY', 'DR', 'CR', 'AM', 'PM', 'XX'])),
  -- (cada palabra, sin «&» ni «#» —AT&T es ATT, TRACE# es TRACE—, con la
  -- de antes)
  pal as (
    select regexp_replace(w.w, '[&#]', '', 'g') as p, regexp_replace(coalesce(lag(w.w) over (order by w.i), ''), '[&#]', '', 'g') as ant
      from regexp_split_to_table(coalesce(p_dn, ''), ' ') with ordinality as w(w, i))
  select exists (select 1 from pal
                  where pal.p ~ '^[[:alpha:]]{2,}$'
                    and (not exists (select 1 from banco b where b.w = pal.p)
                         -- (BANK o MOBILE detrás de un nombre: US BANK, T MOBILE)
                         or (pal.p in ('BANK', 'MOBILE') and pal.ant ~ '^[[:alpha:]]+$'
                             and not exists (select 1 from banco b where b.w = pal.ant))))
$$;
revoke execute on function public.fn_banco_nombra_alguien(text) from public, anon, authenticated, service_role;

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


-- ¿UN PAGO SIN NOMBRE? Un cargo con señal de pago (un cheque, un ACH, un
-- «payment», un giro) que no nombra a nadie y que no es una domiciliación
-- (DIRECTDEBIT: la luz, el seguro, que se cobran solos). Solo ESO puede ser,
-- a ciegas, el abono a lo que se le debe a un proveedor (fn_banco_proponer,
-- 10). Antes bastaba la señal: con un proveedor a cuenta, la luz de FPL,
-- el seguro, un Zelle a un ayudante y uno de Edgar a sí mismo salían todos
-- como «Abono a CED» (el único botón), y clasificar la luz pedía motivo.
-- (La usan la propuesta y la firma de cada movimiento: dicen lo mismo.)
create or replace function public.fn_banco_pago_anonimo(p_tipo text, p_cheque text, p_desc text, p_dn text, p_txt text)
returns boolean
language sql
immutable
set search_path = public, pg_temp
as $$
  select coalesce(p_tipo, '') <> 'DIRECTDEBIT'
         and not fn_banco_nombra_alguien(p_dn)
         and (fn_banco_cheque_num(p_cheque, p_desc) is not null
              or coalesce(p_tipo, '') in ('CHECK', 'XFER', 'PAYMENT')
              or coalesce(p_txt ~* '(BILL ?PAY|[[:<:]]ACH[[:>:]]|[[:<:]]PAYMENT[[:>:]]|[[:<:]]PMT[[:>:]]|EPAY|[[:<:]]WIRE[[:>:]]|[[:<:]]CHECK[[:>:]]|[[:<:]]CHK[[:>:]])',
                          false))
$$;
revoke execute on function public.fn_banco_pago_anonimo(text, text, text, text, text) from public, anon, authenticated, service_role;

-- ¿LO DEPOSITA UN PROCESADOR DE TARJETAS? (QuickBooks Payments, Stripe,
-- Square…: lo dice su descripción o su nota, normalizadas.) Solo entonces
-- lo que le falta al depósito para cubrir sus facturas puede ser una
-- comisión sin más; si no, puede ser un pago parcial (fn_banco_proponer,
-- 11, y fn_banco_cobrar: con su motivo). Ronda 4.
create or replace function public.fn_banco_procesador(p_txt text)
returns boolean
language sql
immutable
set search_path = public, pg_temp
as $$
  select coalesce(p_txt ~ '(^| )(INTUIT|QBPAYMENTS|QUICKBOOKS|STRIPE|SQUARE|SQ|PAYPAL|CLOVER|BANKCARD|MERCHANT|WORLDPAY)( |$)'
                  or p_txt ~ 'QB PAYMENTS', false)
$$;
revoke execute on function public.fn_banco_procesador(text) from public, anon, authenticated, service_role;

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

-- ¿NOMBRA el banco AL COMERCIO de un ticket? Una palabra de 4 letras o más
-- de su proveedor (sin THE, INC, LLC…) en la descripción (NAME,
-- normalizada): «THE HOME DEPOT» en «THE HOME DEPOT #6345 MIAMI FL».
create or replace function public.fn_banco_comercio(p_proveedor text, p_dn text)
returns boolean
language sql
immutable
set search_path = public, pg_temp
as $$
  select exists (select 1 from regexp_split_to_table(fn_banco_norm(p_proveedor), ' ') as w(w)
                  where length(w.w) >= 4 and w.w not in ('THE', 'INC', 'LLC', 'CORP', 'STORE', 'SUPPLY', 'COMPANY', 'SERVICES')
                    and position(' ' || w.w || ' ' in ' ' || coalesce(p_dn, '') || ' ') > 0)
$$;
revoke execute on function public.fn_banco_comercio(text, text) from public, anon, authenticated, service_role;

-- ¿Puede ser el MISMO GASTO con OTRO TOTAL? Un cargo del banco y la línea
-- de un ticket en esa cuenta, del mismo signo y montos distintos, que se
-- parecen: el banco nombra al comercio del ticket, o los montos no se
-- separan más de un 12 % (el tax de Florida, 6 a 8,5 %; la propina). Lo
-- más común al leer un ticket es tomar el subtotal sin el tax: el cargo
-- de 107.00 y el ticket de 100.00 no casaban, el cargo salía «sin ticket»,
-- se clasificaba y el gasto entraba dos veces (fn_banco_proponer, 12b;
-- fn_banco_clasificar; fn_banco_tickets_llegados).
create or replace function public.fn_banco_otro_total(p_monto numeric, p_dn text, p_linea numeric, p_proveedor text)
returns boolean
language sql
immutable
set search_path = public, pg_temp
as $$
  select p_monto <> 0 and p_linea <> p_monto and sign(p_linea) = sign(p_monto)
         and (abs(p_linea - p_monto) <= 0.12 * greatest(abs(p_linea), abs(p_monto)) or fn_banco_comercio(p_proveedor, p_dn))
$$;
revoke execute on function public.fn_banco_otro_total(numeric, text, numeric, text) from public, anon, authenticated, service_role;

-- (2-ene-2027, C-F59) ¿ESTE MOVIMIENTO NO PUEDE SER UNA COMPRA CON TARJETA?
-- Un Zelle, un ACH o un cheque que sale de la cuenta del banco no es el
-- cargo de un recibo que se pagó con tarjeta, por mucho que se parezcan los
-- montos: el freno «otro total» (el motor, 12b, y fn_banco_clasificar) ya no
-- cuenta ese parecido. El parecido por el NOMBRE del comercio sigue contando
-- siempre. Recibe el tipo de la cuenta (fn_banco_tipo_cuenta), el tipo que
-- dice el banco (TRNTYPE), la columna del cheque TAL CUAL (CHECKNUM: no el
-- número que fn_banco_cheque_num saca del texto) y la descripción
-- normalizada (NAME; la nota, MEMO, no se mira).
-- FALLA HACIA EL FRENO: ante la duda dice que no, y el movimiento se sigue
-- frenando como antes. Dice que sí SOLO si la cuenta es del BANCO (en una
-- tarjeta de crédito todo es de tarjeta: nunca), el banco no lo llama POS ni
-- ATM, y además es una de estas tres cosas:
--   a) UN ZELLE: la palabra ZELLE en la descripción («ZELLE PAYMENT TO …»),
--      sin ninguna palabra de compra con tarjeta (CARD, CHECKCARD, POS,
--      PURCHASE: «CARD PURCHASE ZELLE CAFE» es una compra);
--   b) UN ACH: «ORIG CO NAME» en la descripción (así los escribe el banco:
--      «ORIG CO NAME:…»). La sola palabra ACH no basta, y el tipo
--      DIRECTDEBIT sin «ORIG CO NAME» TAMPOCO: sigue frenado (hay bancos que
--      llaman así a un cargo recurrente de la tarjeta de débito);
--   c) UN CHEQUE: el tipo CHECK con su número en la columna del cheque; o
--      —cuando llega sin tipo, como por Plaid, que lo trae todo DEBIT o
--      CREDIT— una descripción que NO es más que el cheque («CHECK # 1234»,
--      «CHECK 1234», «CHEQUE 1234»). El tipo CHECK sin número no basta; el
--      número de cheque en la columna sin el tipo CHECK, tampoco; y un
--      número de cheque suelto dentro de un texto más largo («CHECK 21 ZZ
--      GRILL MIAMI FL», «CK 12 ZZ TIENDA») NO cuenta: sigue frenado.
-- Cada caso está fijado en la prueba 241 de c6-pruebas.sql. Lo que queda
-- fuera a propósito (se sigue frenando, y con su motivo se registra como
-- siempre): el ACH que el banco no escribe con «ORIG CO NAME», el Zelle que
-- solo se nombra en la nota, la transferencia, el giro y el retiro en cajero.
-- OTRAS QUE CONTESTAN ALGO PARECIDO, cada una para lo suyo (si cambia cómo
-- escribe el banco un Zelle, un ACH o un cheque, se miran todas):
-- fn_banco_pago_anonimo (¿un pago sin nombre?, para el abono a un
-- proveedor), fn_banco_cheque_num y fn_banco_ventana (el número y los días
-- de un cheque) y, en c17, fn_bandeja_no_compra (¿el banco dice que no es
-- una compra?) y fn_bandeja_no_tarjeta, que es ESTA MISMA, copiada allí
-- letra por letra porque la Bandeja corre con la sesión del dueño y no
-- puede llamar a las internas de aquí (la prueba 243 de c17-pruebas.sql
-- comprueba que las dos tienen el mismo cuerpo). Solo usa funciones de
-- Postgres: no lee nada.
create or replace function public.fn_banco_no_tarjeta(p_cuenta_tipo text, p_tipo text, p_cheque text, p_dn text)
returns boolean
language sql
immutable
set search_path = public, pg_temp
as $$
  select coalesce(p_cuenta_tipo, '') = 'banco'
         and upper(btrim(coalesce(p_tipo, ''))) not in ('POS', 'ATM')
         and ((coalesce(p_dn, '') ~ '(^| )ZELLE( |$)' and coalesce(p_dn, '') !~ '(^| )(CARD|CHECKCARD|POS|PURCHASE)( |$)')
              or coalesce(p_dn, '') ~ '(^| )ORIG CO NAME( |$)'
              or (upper(btrim(coalesce(p_tipo, ''))) = 'CHECK' and btrim(coalesce(p_cheque, '')) ~ '^0*[1-9][0-9]*$')
              or coalesce(p_dn, '') ~ '^(CHECK|CHEQUE) ?#? ?[0-9]{1,10}$')
$$;
revoke execute on function public.fn_banco_no_tarjeta(text, text, text, text) from public, anon, authenticated, service_role;

-- EL DÍA DE LA COMPRA de un movimiento: el que dice el banco (DTUSER), o
-- el «MM/DD» de su nota o su descripción (la débito de Chase no manda
-- DTUSER y lo escribe ahí: «10/06 LOWES #01234* TAMPA FL Card 9420»), si
-- cae en los 10 días antes del banco. Si no lo trae, nulo: no se inventa.
create or replace function public.fn_banco_fecha_compra(m public.movimientos_banco)
returns date
language sql
immutable
set search_path = public, pg_temp
as $$
  select coalesce(m.fecha_transaccion,
           (select x.d
              from (select case when y.dd <= extract(day from (make_date(y.a, y.mm, 1) + interval '1 month' - interval '1 day'))
                                then make_date(y.a, y.mm, y.dd) end as d
                      from (select g.mm, g.dd,
                                   extract(year from m.fecha)::int
                                   - case when (g.mm, g.dd) > (extract(month from m.fecha)::int, extract(day from m.fecha)::int)
                                          then 1 else 0 end as a
                              from (select r[1]::int as mm, r[2]::int as dd
                                      from regexp_match(concat_ws(' ', m.memo, m.descripcion),
                                                        '(?:^|[^0-9/])(0?[1-9]|1[0-2])/(0?[1-9]|[12][0-9]|3[01])(?:/(?:20)?[0-9]{2})?(?:[^0-9/]|$)')
                                           as r) g) y) x
             where x.d between m.fecha - 10 and m.fecha))
$$;
revoke execute on function public.fn_banco_fecha_compra(public.movimientos_banco) from public, anon, authenticated, service_role;

-- LA OBRA DE UN CARGO, por las visitas (eventos, p_obras: cada día, sus
-- obras): la del día de la compra si ese día hubo visita a UNA sola
-- ({proyecto_id, dia}); sin el día de la compra, la única obra con visita
-- de 3 días antes del banco a ese día ({proyecto_id, desde, hasta}: la
-- débito postea de 1 a 3 días después); con varias, ninguna ({varias}:
-- cuáles y qué día, para que Edgar elija). Antes era la visita del día en
-- que el banco lo posteó: la compra del martes en el Taller Ruiz salía con
-- la obra de la visita del jueves.
create or replace function public.fn_banco_obra_de(m public.movimientos_banco, p_obras jsonb)
returns jsonb
language sql
immutable
set search_path = public, pg_temp
as $$
  with f as (select fn_banco_fecha_compra(m) as fc),
  dias as (select g.d::date as dia, x.p
             from f
             cross join generate_series(coalesce(f.fc, m.fecha - 3), coalesce(f.fc, m.fecha), interval '1 day') as g(d)
             cross join jsonb_array_elements_text(coalesce(p_obras->(g.d::date::text), '[]'::jsonb)) as x(p)),
  n as (select count(distinct dias.p) as n, min(dias.p) as p from dias)
  select case when n.n = 1 and f.fc is not null then jsonb_build_object('proyecto_id', n.p, 'dia', f.fc)
              when n.n = 1 then jsonb_build_object('proyecto_id', n.p, 'desde', m.fecha - 3, 'hasta', m.fecha)
              when n.n > 1 then jsonb_build_object('varias', (select jsonb_agg(jsonb_build_object('proyecto_id', d.p, 'dia', d.dia)
                                                                               order by d.dia, d.p) from dias d))
         end
    from f, n
   where p_obras is not null and p_obras <> '{}'::jsonb
$$;
revoke execute on function public.fn_banco_obra_de(public.movimientos_banco, jsonb) from public, anon, authenticated, service_role;

-- LA CUENTA QUE DICE EDGAR, como la dice: la del plan ('1010', '2100-2013')
-- o su código corto, los 4 últimos de una tarjeta dada de alta ('2013') o
-- de una cuenta cuyos archivos los traen ('4392'). La misma lectura que el
-- importador (fn_banco_cuenta_de), sin mirar ningún archivo: la usan casar,
-- conciliar y la revisión. Antes el importador aceptaba '2013' y casar y
-- conciliar respondían que esa tarjeta no era de la empresa. Lo que no se
-- reconoce vuelve tal cual (quien la usa dice que no es una cuenta).
create or replace function public.fn_banco_cuenta_resolver(p text)
returns text
language sql
stable
set search_path = public, pg_temp
as $$
  select case when x.c is null then null
              when exists (select 1 from cuentas c where c.codigo = x.c) then x.c
              when x.c ~ '^[0-9]{4}$'
                then coalesce((select t.cuenta from tarjetas t where t.ultimos4 = x.c and t.activa order by t.cuenta limit 1),
                              (select a.cuenta from archivos_banco a
                                where a.ultimos4 = x.c and (a.formato in ('ofx_sgml', 'ofx_xml') or a.cuenta_confirmada)
                                  and a.retirado_el is null
                                order by a.importado_el desc limit 1),
                              x.c)
              else x.c end
    from (select fn_banco_limpio(p) as c) x
$$;
revoke execute on function public.fn_banco_cuenta_resolver(text) from public, anon, authenticated, service_role;

-- DE QUÉ CUENTA DEL PLAN ES UN ARCHIVO (o un lote de filas):
--   p_cuenta    lo que dice Edgar: una cuenta del plan ('1010', '2100-2013')
--               o los 4 últimos de una tarjeta dada de alta ('2013', '9420');
--   p_ultimos4  los 4 últimos del número de cuenta que trae el archivo;
--   p_tipo      'banco' o 'tarjeta', lo que dice el archivo (nulo: no lo
--               dice, como en las filas de Plaid);
--   p_confirmo  Edgar dice, a sabiendas, que un número de cuenta distinto
--               del de siempre es de esa cuenta (solo un lote lo dice:
--               "confirmo_cuenta", ver fn_banco_importar_filas).
-- De quién es un número lo dicen las tarjetas dadas de alta (tarjetas) y,
-- en un banco, los archivos que lo traen DE VERDAD: los OFX (su ACCTID) y
-- los lotes que Edgar confirmó. Un lote de Plaid o a mano con "cuenta":
-- "1010" no dice ningún número (1010 es la cuenta del plan, no los 4
-- últimos de nada) y no enseña nada. Sin p_cuenta: la tarjeta con esos 4
-- últimos, o el banco cuyos archivos los traen. Y no se adivina nunca:
--   · el archivo de otra tarjeta dada de alta, a otra cuenta: MX004;
--   · (ronda 4) el de una tarjeta que no es de esa cuenta (ni dada de alta
--     en ella ni llegada antes en un OFX o en un lote confirmado): MX004,
--     y dice que lo que no es de la empresa no se sube. Y el estado de
--     cuenta de una tarjeta llega solo a una subcuenta de 2100;
--   · el estado de cuenta de OTRA cuenta de banco (sus 4 últimos son de
--     otra cuenta, o la cuenta dicha recibe los de otro número): MX004 y
--     dice cómo confirmarlo si de verdad el banco cambió el número. Antes
--     entraba entero en la cuenta dicha (los movimientos personales de
--     otra cuenta, a la bandeja de la empresa y para siempre: lo que dijo
--     el banco no se borra), el número se quedaba pegado a ella y su saldo
--     pasaba a ser «el del banco» de esa cuenta.
drop function if exists public.fn_banco_cuenta_de(text, text, text);
create or replace function public.fn_banco_cuenta_de(p_cuenta text, p_ultimos4 text, p_tipo text, p_confirmo boolean default false)
returns text
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_c     text := fn_banco_limpio(p_cuenta);
  v_u4    text := fn_banco_limpio(p_ultimos4);
  v_cta   text;
  v_de_u4 text;
  v_banco text;
  v_otros text;
  v_tipo  text;
  v_como  text;
  v_uno   archivos_banco;
  v_n     int;
  v_id    text;
  v_qb    text;
  v_qbn   text;
begin
  -- (Ronda 4b) El número de una cuenta PERSONAL de Edgar dada de alta
  -- (fn_banco_cuenta_personal) no es de la empresa: su estado de cuenta no
  -- se sube, ni se confirma como de una cuenta del plan.
  if v_u4 is not null and exists (select 1 from banco_cuentas_personales p where p.ultimos4 = v_u4 and p.activa) then
    raise exception using errcode = 'MX004',
      message = format('El archivo es de la cuenta ····%s, que diste de alta como tu cuenta personal (%s): no es de la empresa, y sus '
                       'movimientos no son del libro. Si de verdad es de la empresa, dala de baja como personal antes (select '
                       'fn_banco_cuenta_personal(''%s'', null, false, ''el motivo'');).', v_u4,
                       (select p.nombre from banco_cuentas_personales p where p.ultimos4 = v_u4), v_u4);
  end if;
  if v_u4 is not null then
    select t.cuenta into v_de_u4 from tarjetas t where t.ultimos4 = v_u4 and t.activa;
    if v_de_u4 is null then
      -- El banco cuyos archivos de verdad traen ese número (el último).
      select a.cuenta into v_banco
        from archivos_banco a
       where a.ultimos4 = v_u4 and (a.formato in ('ofx_sgml', 'ofx_xml') or a.cuenta_confirmada) and a.retirado_el is null
         and (p_tipo is null or fn_banco_tipo_cuenta(a.cuenta) = p_tipo)
       order by a.importado_el desc
       limit 1;
    end if;
  end if;
  if v_c is not null then
    if exists (select 1 from cuentas c where c.codigo = v_c) then
      v_cta := v_c;
    elsif v_c ~ '^[0-9]{4}$' then
      -- Los 4 últimos: de una tarjeta dada de alta, o de una cuenta cuyos
      -- archivos de verdad los traen (Chase ····4392).
      select t.cuenta into v_cta from tarjetas t where t.ultimos4 = v_c and t.activa;
      if v_cta is null then
        select a.cuenta into v_cta
          from archivos_banco a
         where a.ultimos4 = v_c and (a.formato in ('ofx_sgml', 'ofx_xml') or a.cuenta_confirmada) and a.retirado_el is null
           and (p_tipo is null or fn_banco_tipo_cuenta(a.cuenta) = p_tipo)
         order by a.importado_el desc
         limit 1;
      end if;
      if v_cta is null then
        raise exception using errcode = 'MX004',
          message = format('No hay una tarjeta activa que acabe en %s (tarjetas) ni un archivo anterior de esa cuenta: di la '
                           'cuenta del plan (''1010'', ''1030'', ''2100-2013''…) la primera vez, o da de alta la tarjeta '
                           '(fn_tarjeta_alta).', v_c);
      end if;
    else
      raise exception using errcode = 'MX004',
        message = format('«%s» no es una cuenta del plan ni los 4 últimos de una tarjeta.', v_c);
    end if;
    if v_de_u4 is not null and v_de_u4 <> v_cta then
      raise exception using errcode = 'MX004',
        message = format('El archivo es de la tarjeta que acaba en %s (%s) y dijiste %s: no se adivina. Sube el archivo de esa '
                         'cuenta, o corrige la tarjeta.', v_u4, v_de_u4, v_cta);
    end if;
    -- (Ronda 4) Una TARJETA: el número del archivo es el de una tarjeta
    -- activa de ESA cuenta (tarjetas), o ya llegó a ella antes en un estado
    -- de cuenta de verdad (un OFX, o un lote que Edgar confirmó), o es el
    -- con que QuickBooks la nombra en la apertura («Amex Gold (1007)» es la
    -- 2100-2013). Antes solo se miraba en un banco: la Platinum PERSONAL de
    -- Edgar (····1005, en el mismo login de Amex) subida con p_cuenta
    -- '2100-2013' entraba entera a la Gold —sus vuelos y sus compras, a la
    -- bandeja de la empresa y para siempre— y su saldo pasaba a ser «el del
    -- banco» de la Gold.
    if v_u4 is not null and v_de_u4 is null and not coalesce(p_confirmo, false)
       and fn_banco_tipo_cuenta(v_cta) = 'tarjeta'
       and not exists (select 1 from archivos_banco a
                        where a.cuenta = v_cta and a.ultimos4 = v_u4 and a.retirado_el is null
                          and (a.formato in ('ofx_sgml', 'ofx_xml') or a.cuenta_confirmada))
       and not exists (select 1 from apertura_mapeo_qb m
                        where m.tipo = 'cuenta' and m.cuenta = v_cta and m.nombre_qb ~ ('(^|[^0-9])' || v_u4 || '([^0-9]|$)')) then
      raise exception using errcode = 'MX004',
        message = format('El archivo es de la tarjeta que acaba en %s, y esa no es una tarjeta de %s (%s; sus tarjetas: %s). Si no es '
                         'de la empresa (una tarjeta personal), no se sube: sus movimientos no son del libro y lo que dijo el banco no '
                         'se borra. Si es de la empresa (la reposición de una perdida, una adicional), dala de alta en su cuenta (select '
                         'fn_tarjeta_alta(''%s'', ''%s'', ''el titular'');) y vuelve a subir el archivo.',
                         v_u4, v_cta, coalesce((select c.nombre from cuentas c where c.codigo = v_cta), 'sin nombre'),
                         coalesce((select string_agg('····' || t.ultimos4, ', ' order by t.ultimos4) from tarjetas t
                                    where t.cuenta = v_cta and t.activa), 'ninguna activa'), v_u4, v_cta);
    end if;
    -- Un banco: el número del archivo tiene que ser el de esa cuenta.
    if v_u4 is not null and v_de_u4 is null and not coalesce(p_confirmo, false)
       and fn_banco_tipo_cuenta(v_cta) = 'banco' then
      v_como := format('Si de verdad es de %s (el banco le cambió el número), confírmalo una vez, a sabiendas: select '
                       'fn_banco_importar_filas(''{"origen": "mano", "cuenta": "%s", "ultimos4": "%s", "confirmo_cuenta": true, '
                       '"nombre": "%s: número nuevo ····%s", "filas": []}''); y vuelve a subir el archivo.', v_cta, v_cta, v_u4, v_cta,
                       v_u4);
      if v_banco is not null and v_banco <> v_cta then
        -- (Ronda 4: si ese número solo entró UNA vez a la otra cuenta, sin
        -- nada confirmado, no se da por cierto: pudo ser aquel el que entró
        -- a la cuenta equivocada. Se dice cuál y cómo retirarlo.)
        select a.* into v_uno from archivos_banco a
         where a.cuenta = v_banco and a.ultimos4 = v_u4 and a.retirado_el is null and (a.formato in ('ofx_sgml', 'ofx_xml') or a.cuenta_confirmada)
         order by a.importado_el;
        if (select count(*) from archivos_banco a
             where a.cuenta = v_banco and a.ultimos4 = v_u4 and a.retirado_el is null
               and (a.formato in ('ofx_sgml', 'ofx_xml') or a.cuenta_confirmada)) = 1
           and not exists (select 1 from conciliaciones cc where cc.cuenta = v_banco and cc.estado = 'confirmada' and cc.tipo = 'normal') then
          raise exception using errcode = 'MX004',
            message = format('El archivo es de la cuenta ····%s, y ese número solo entró una vez, a %s (el archivo «%s» del %s), y '
                             'dijiste %s. Si aquel entró a la cuenta equivocada, retíralo desde el SQL Editor (select '
                             'fn_banco_archivo_retirar(%L, ''el motivo'');) y vuelve a subir este. %s', v_u4, v_banco,
                             coalesce(v_uno.nombre, 'sin nombre'), v_uno.importado_el::date, v_cta, v_uno.id, v_como);
        end if;
        raise exception using errcode = 'MX004',
          message = format('El archivo es de la cuenta ····%s, que es de %s por sus estados de cuenta, y dijiste %s: no se adivina '
                           '(los movimientos de otra cuenta no entran a esta). Sube el de %s. %s', v_u4, v_banco, v_cta, v_cta, v_como);
      end if;
      select string_agg(distinct '····' || a.ultimos4, ', '), count(*), min(a.id::text) into v_otros, v_n, v_id
        from archivos_banco a
       where a.cuenta = v_cta and a.ultimos4 is not null and a.ultimos4 <> v_u4 and a.retirado_el is null
         and (a.formato in ('ofx_sgml', 'ofx_xml') or a.cuenta_confirmada);
      if v_otros is not null
         and not exists (select 1 from archivos_banco a
                          where a.cuenta = v_cta and a.ultimos4 = v_u4 and a.retirado_el is null
                            and (a.formato in ('ofx_sgml', 'ofx_xml') or a.cuenta_confirmada)) then
        raise exception using errcode = 'MX004',
          message = format('%s recibe los estados de cuenta de %s y este archivo es de la cuenta ····%s: ¿es de otra cuenta? Los '
                           'movimientos de otra cuenta no entran a esta. %s%s', v_cta, v_otros, v_u4,
                           case when v_n = 1
                                     and not exists (select 1 from conciliaciones cc
                                                      where cc.cuenta = v_cta and cc.estado = 'confirmada' and cc.tipo = 'normal')
                                then format('Si el que entró antes (el único, %s) era de otra cuenta, retíralo desde el SQL Editor '
                                            '(select fn_banco_archivo_retirar(%L, ''el motivo'');) y vuelve a subir este. ', v_otros,
                                            v_id)
                                else '' end, v_como);
      end if;
      -- (Ronda 4) El PRIMER archivo de este número a un banco: si QuickBooks
      -- ya dice de quién es («Chase Chk 4392» → 1010, en la apertura), no
      -- se toma a ciegas a otra cuenta.
      if v_banco is null then
        select m.cuenta, m.nombre_qb into v_qb, v_qbn
          from apertura_mapeo_qb m
         where m.tipo = 'cuenta' and m.cuenta is not null and m.cuenta <> v_cta and fn_banco_tipo_cuenta(m.cuenta) = 'banco'
           and m.nombre_qb ~ ('(^|[^0-9])' || v_u4 || '([^0-9]|$)')
         order by m.cuenta limit 1;
        if v_qb is not null then
          raise exception using errcode = 'MX004',
            message = format('El archivo es de la cuenta ····%s, que en QuickBooks es «%s» (%s), y dijiste %s: no se adivina. Sube '
                             'el de %s. %s', v_u4, v_qbn, v_qb, v_cta, v_cta, v_como);
        end if;
      end if;
    end if;
  else
    v_cta := coalesce(v_de_u4, v_banco);
    if v_cta is null then
      -- (Ronda 4: y si no es de la empresa, que no se suba: antes el mensaje
      -- solo pedía la cuenta, y la tarjeta personal entraba a la que se dijo)
      raise exception using errcode = 'MX004',
        message = format('No sé de qué cuenta es el archivo (la cuenta %s no está dada de alta). Si no es de la empresa (una cuenta o '
                         'una tarjeta personal), no se sube: sus movimientos no son del libro y lo que dijo el banco no se borra. Si es '
                         'de la empresa: una tarjeta se da de alta en su cuenta (fn_tarjeta_alta) y el archivo va solo; el primer '
                         'estado de cuenta de un banco dice su cuenta del plan con p_cuenta (''1010'' para Chase, ''1030'' para la '
                         'reserva), y las siguientes veces ya lo sabré.', coalesce('····' || v_u4, 'que trae'));
    end if;
  end if;
  if fn_puente_cuenta_mal(v_cta) is not null then
    raise exception using errcode = 'MX004', message = format('La cuenta del archivo: %s.', fn_puente_cuenta_mal(v_cta));
  end if;
  v_tipo := fn_banco_tipo_cuenta(v_cta);
  -- (Ronda 4) Un estado de cuenta de tarjeta llega solo a una tarjeta de
  -- crédito de la empresa: una subcuenta de 2100 (Tarjetas de crédito). Una
  -- tarjeta dada de alta en otro pasivo —la personal de Edgar en 2900, para
  -- que sus tickets de la empresa vayan a «préstamo del accionista»— no
  -- recibe su estado de cuenta: sus compras personales entrarían al libro.
  -- (Ronda 4b: esa cuenta ya no es «propia» —fn_banco_es_propia—, y se
  -- dice esto antes que «no es un banco ni una tarjeta».)
  if (v_tipo = 'tarjeta' or (v_tipo is null and exists (select 1 from tarjetas t where t.cuenta = v_cta)))
     and left(v_cta, 5) <> '2100-' then
    raise exception using errcode = 'MX004',
      message = format('%s (%s) no es una tarjeta de crédito de la empresa (una subcuenta de 2100, Tarjetas de crédito): ahí no llega '
                       'un estado de cuenta. Si es una tarjeta personal, su estado de cuenta no se sube: sus tickets de la empresa ya '
                       'entran por la app.', v_cta, coalesce((select c.nombre from cuentas c where c.codigo = v_cta), 'sin nombre'));
  end if;
  if v_tipo is null then
    raise exception using errcode = 'MX004',
      message = format('%s no es una cuenta de banco (10xx) ni una tarjeta de la empresa (tarjetas): ahí no llega un estado de '
                       'cuenta.%s', v_cta,
                       -- (ronda 4c: la línea de crédito o un préstamo: su número se da
                       -- de alta con un lote vacío)
                       case when fn_banco_es_deuda(v_cta)
                            then format(' Si quieres que la bandeja reconozca su número (el dinero que va o viene de %s), dalo de alta con '
                                        'un lote vacío, sin saldo: select fn_banco_importar_filas(''{"origen": "mano", "cuenta": "%s", '
                                        '"ultimos4": "…", "confirmo_cuenta": true, "nombre": "su número", "filas": []}'');', v_cta, v_cta)
                            else '' end);
  end if;
  if p_tipo is not null and v_tipo <> p_tipo then
    raise exception using errcode = 'MX004',
      message = format('El archivo es de %s y la cuenta %s es %s.', case when p_tipo = 'tarjeta' then 'una tarjeta de crédito'
                                                                          else 'un banco' end,
                       v_cta, case when v_tipo = 'tarjeta' then 'una tarjeta' else 'un banco' end);
  end if;
  return v_cta;
end $$;
revoke execute on function public.fn_banco_cuenta_de(text, text, text, boolean) from public, anon, authenticated, service_role;
-- =====================================================================
-- 3 · IMPORTAR: el archivo del banco (OFX/QFX) y las filas ya leídas
--     (Plaid, los lectores CSV que vendrán en verde, o una a mano).
-- =====================================================================
-- EL MISMO MOVIMIENTO ENTRA UNA VEZ, o entra marcado «posible duplicado»
-- y espera: nunca dos veces en silencio, y nunca se pierde en silencio.
-- Por cada fila, en este orden:
--   0. su id ya salió antes EN ESTE MISMO archivo: con los mismos datos es
--      la misma fila repetida (una); con otros, el banco repitió el id para
--      otro movimiento (entra como nuevo, ver 1);
--   1. su id (el FITID del archivo, el de Plaid) ya está en esa cuenta y ese
--      origen, con la misma fecha, el mismo monto y la misma descripción
--      (la de Plaid puede cambiar: su id manda), y esta importación no lo
--      usó ya: es el mismo movimiento (el archivo importado otra vez, o dos
--      que se solapan) → repetida. Si no, ese id ya es de otro movimiento y
--      esta fila entra como nueva, con el id solo de referencia:
--        · MARCADA «posible duplicado» de aquel (y espera a Edgar) si puede
--          ser el mismo corregido: en Plaid SIEMPRE (su transaction_id es
--          de una sola transacción: la que vuelve con otra fecha u otro
--          monto es la misma, «modified»); en un archivo, con el mismo monto
--          a 3 días o menos (el banco la fechó otro día), o el mismo día con
--          otro monto o con OTRA descripción (el banco que numera sus FITID
--          por archivo: el 3 de hoy no es el 3 de ayer). (Ronda 4: antes,
--          con la fecha o el monto corregidos entraba como otro movimiento
--          sin marca —el gasto dos veces—, y con la misma fecha y monto y
--          otra descripción se daba por repetida —la otra compra se
--          perdía—.)
--        · sin marca (y con su aviso) si no se le parece: otra fecha y otro
--          monto (el emisor que numera por archivo);
--      (y la CORRECCIÓN del banco, CORRECTACTION REPLACE: entra marcada
--      «posible duplicado» del movimiento que corrige, su CORRECTFITID;
--      ronda 4);
--   2. hay un movimiento de esa cuenta con la misma fecha, el mismo monto y
--      la misma descripción normalizada que no tiene todavía un id de este
--      origen (entró por el otro camino: por Plaid si esta es del archivo,
--      o por archivo si esta es de Plaid; o sin id), y que esta misma
--      importación no usó ya → es él: repetida, y se le apunta este id. Y
--      el MISMO CHEQUE (su número y su monto, a 5 días o menos) que entró
--      por el otro camino es el mismo movimiento → repetida. (Ronda 4: el
--      mismo cheque con OTRO id de este mismo camino, o en una fila escrita
--      a mano, no se da por repetido: entra «posible duplicado» y espera.
--      El cheque que rebota y se presenta otra vez son dos cargos de
--      verdad, y antes el segundo se perdía sin aviso;)
--   3. si no, entra marcado «posible duplicado de …» y NO se casa hasta que
--      Edgar diga si es el mismo (fn_banco_duplicado) cuando hay uno de esa
--      cuenta que esta importación no usó ya y que: (a) tiene el mismo
--      monto, a 3 días o menos, y entró por el otro camino (Plaid y el
--      archivo no lo fechan ni lo escriben igual: con otra descripción o con
--      la misma y otro día); (b) tiene la misma fecha, el mismo monto y la
--      misma descripción y entró por este camino con OTRO id (el banco
--      cambió el FITID entre dos descargas que se solapan); o (c) tiene el
--      mismo número de cheque con otro monto. (Ronda 4: también uno de
--      antes del corte, ignorado: el cargo del 30-sep que la descarga
--      siguiente trae fechado el 1-oct.) (C-F35) Plaid contra el estado de
--      cuenta (el archivo o un CSV) se mira PRIMERO, diga lo que diga cada
--      uno, y si hay uno siempre se marca de alguno: entre varios, el que
--      comparte más palabras con su texto, después el libre antes que el
--      que ya tiene un gemelo propuesto (sin contestar) de este camino, y
--      después el más cercano; nunca el que ya tiene su gemelo seguro (un
--      id de este camino, o, si la fila es de Plaid, uno de Plaid dicho «es
--      el mismo» que Plaid no haya quitado). Lo que se quitó, o lo quita
--      esta misma carga, no es gemelo de nadie ni ocupa al suyo. Dos de
--      lotes distintos del MISMO CSV (con otro texto, o con el mismo y otro
--      día) ya no se marcan: el lote lo avisa (dos tiendas, dos personas;
--      si fuera el mismo, se ignora con su motivo);
--   4. si no, es nuevo.
-- Dos cafés iguales el mismo día en el mismo archivo son dos: nada casa
-- con lo que entra en la misma importación, y el paso 2 y el 3 no usan dos
-- veces el mismo movimiento.
-- Lo de antes del corte (el 30-sep y antes) entra ignorado: está en
-- QuickBooks y en el saldo de apertura (si seguía en tránsito al 30-sep, lo
-- dice la conciliación de apertura). Un movimiento en 0, ignorado también.
-- LO QUE SE QUITA (ronda 4): el movimiento que el banco borra
-- (CORRECTACTION DELETE en un OFX) o que Plaid quita («quitadas» en su
-- lote). Queda escrito en sus ids («quitada:<id>», con el archivo que lo
-- dijo); pendiente, se ignora con ese motivo; casado, sigue casado y lo
-- dicen la bandeja y el control (des-casarlo lo deja ignorado). Antes el
-- borrado seguía vivo, y Plaid no tenía cómo decirlo.
-- EL TIEMPO: las filas se deciden una por una (con índices: su id, su
-- fecha y monto, su cheque) y se escriben todas de una vez; nada se copia
-- entero por cada fila (antes un archivo de un año, 3.000 movimientos, no
-- cabía en los 8 s de la API: el costo crecía con el cuadrado de las
-- filas).
-- Los candados: el del archivo (su sha256: el mismo archivo en dos
-- sesiones a la vez, la segunda espera y ve que ya estaba) y el de la
-- cuenta (dos importaciones de la misma cuenta se esperan, y la segunda ve
-- lo que metió la primera). Ninguno es del libro: importar no postea.
-- ---------------------------------------------------------------------
-- (Para buscar el mismo dinero por su monto, y el mismo cheque por su
-- número, sin recorrer todos los movimientos de la cuenta.)
create index if not exists movimientos_banco_cuenta_monto_idx  on public.movimientos_banco (cuenta, monto, fecha);
create index if not exists movimientos_banco_cheque_idx        on public.movimientos_banco (cuenta, (ltrim(cheque, '0')))
  where cheque is not null;
-- (Ronda 4) DE QUIÉN ES LO QUITADO: el archivo o el lote que dijo que un
-- movimiento se quita (su marca «quitada:<id>» en movimientos_banco_ids),
-- en palabras; nulo si nadie lo quitó. La usa des-casar; la bandeja y el
-- control la escriben en línea (la app no ejecuta las funciones internas).
create or replace function public.fn_banco_quitada(p_mov uuid)
returns text
language sql
stable
set search_path = public, pg_temp
as $$
  select format('%s lo quitó (%s «%s» del %s)', case when a.formato = 'plaid' then 'Plaid' else 'el banco' end,
                case when a.formato = 'plaid' then 'su lote' else 'su archivo' end, coalesce(a.nombre, a.id::text),
                to_char(a.importado_el at time zone 'America/New_York', 'YYYY-MM-DD'))
    from movimientos_banco_ids i
    join archivos_banco a on a.id = i.archivo_id
   where i.movimiento_id = p_mov and i.id_externo like 'quitada:%'
   order by i.visto_el
   limit 1
$$;
revoke execute on function public.fn_banco_quitada(uuid) from public, anon, authenticated, service_role;

drop function if exists public.fn_banco_importar_interno(text, text, text, text, text, text, jsonb, int);
create or replace function public.fn_banco_importar_interno(p_cuenta text, p_origen text, p_formato text, p_nombre text,
                                                           p_texto text, p_sha text, p_leido jsonb, p_fuera int default 0,
                                                           p_confirmada boolean default false)
returns jsonb
language plpgsql
set search_path = public, pg_temp
-- (Cada fila se decide con búsquedas por índice. Sin esto, con las
-- estadísticas de una tabla recién vaciada o nunca analizada, el planificador
-- elegía recorrer la tabla entera en cada fila, y un archivo de 3.000
-- tardaba 15 s en vez de uno.)
set enable_seqscan = off
as $$
declare
  v_arch    uuid := gen_random_uuid();
  v_corte   date := fn_puente_corte();
  v_u4      text := fn_banco_limpio(p_leido->>'ultimos4');
  v_dec     jsonb[] := '{}';
  v_i       int := 0;
  v_usados  uuid[] := '{}';
  v_seguros uuid[] := '{}';
  v_quita   uuid[] := '{}';
  v_mm      movimientos_banco;
  v_m       uuid;
  v_dup     uuid;
  v_reusa   boolean;
  v_porid   text;
  v_gasta   boolean;
  v_estado  text;
  v_motivo  text;
  v_nuevo   int := 0;
  v_rep     int := 0;
  v_posib   int := 0;
  v_antes   int := 0;
  v_cero    int := 0;
  v_reus    int := 0;
  v_reus_tx text[] := '{}';
  v_rdup    int := 0;
  v_rdup_tx text[] := '{}';
  v_par     int := 0;
  v_par_tx  text[] := '{}';
  v_vcor    int := 0;
  v_vcor_tx text[] := '{}';
  v_ncor    int := 0;
  v_cor_tx  text[] := '{}';
  v_nquit   int := 0;
  v_quit_tx text[] := '{}';
  v_cp      movimientos_banco;
  v_nrem    int := 0;
  v_rem_tx  text[] := '{}';
  v_nfue    int := 0;
  v_fue_tx  text[] := '{}';
  v_leidas  int := 0;
  v_avisos  jsonb := coalesce(p_leido->'avisos', '[]'::jsonb);
  v_iguales jsonb;
  v_ult     date;
  v_q       jsonb;
  v_qm      movimientos_banco;
  v_qtx     text;
  v_quitar  jsonb := '[]'::jsonb;
  v_saldo   numeric := nullif(p_leido->>'saldo', '')::numeric;
  v_salal   date := nullif(p_leido->>'saldo_al', '')::date;
  v_otros   text;
  r         record;
begin
  -- (C-F35, tercera ronda) LO QUE ESTA CARGA QUITA (lo que Plaid manda en
  -- «removed», o el CORRECTACTION DELETE del banco: p_leido->'borradas') se
  -- sabe ANTES de decidir sus filas: lo que se quita ya no es gemelo de
  -- nadie, y lo normal es que Plaid quite un cargo y mande su reemplazo, con
  -- otro id, en la misma carga. (Se quita al final, como siempre; aquí solo
  -- se apunta cuáles son.)
  -- (C-F35, cuarta ronda) Y CON ÉL, SUS COPIAS. Cuando Plaid corrige la fecha
  -- o el monto de un cargo que ya entró («modified»: el mismo id), la
  -- corrección entra como otra fila, marcada «posible duplicado» de la que
  -- ya estaba, con ese mismo id escrito pero sin id propio en sus ids (paso
  -- 1). Es la MISMA transacción de Plaid: si Plaid quita ese id, se van las
  -- dos. Antes solo se quitaba la primera, y la copia se quedaba viva,
  -- esperando una respuesta que ya no tenía sentido (y el freno de «es el
  -- mismo» mandaba decir que no: el cargo contaba dos veces). La copia que
  -- ya tiene un id propio (otra transacción de Plaid se juntó con ella, con
  -- el banco de antes) no se va: es esa otra.
  -- (C-F35, quinta ronda) SOLO LA COPIA QUE ESPERA. La copia que Edgar ya
  -- REGISTRÓ (dijo «no es el mismo», ignoró el cargo viejo y clasificó la
  -- corrección, como manda el aviso de la carga) no se va: sigue contando,
  -- así que SIGUE SIENDO el gemelo de lo que llegue. El borrador de la
  -- cuarta ronda la apuntaba aquí también: el reemplazo que Plaid manda con
  -- otro id en la misma carga entraba SIN marca (3 b no mira lo que se
  -- quita, y el paso 2 ya no junta dos ids de Plaid) y la copia seguía
  -- registrada: el cargo, dos veces, sin nada que preguntar (el banco de
  -- producción juntaba el reemplazo con ella o lo marcaba de ella). Ahora
  -- el reemplazo entra MARCADO de la copia registrada, y Edgar dice que es
  -- el mismo: cuenta una vez.
  select coalesce(array_agg(z.id), '{}') into v_quita
    from (select i.movimiento_id as id
            from jsonb_array_elements(coalesce(p_leido->'borradas', '[]'::jsonb)) x
            join movimientos_banco_ids i on i.cuenta = p_cuenta and i.origen = p_origen and i.id_externo = x->>'corrige'
          union
          select c.id
            from jsonb_array_elements(coalesce(p_leido->'borradas', '[]'::jsonb)) x
            join movimientos_banco_ids i on i.cuenta = p_cuenta and i.origen = p_origen and i.id_externo = x->>'corrige'
            join movimientos_banco c on c.posible_duplicado_de = i.movimiento_id
           where p_origen = 'plaid' and c.cuenta = p_cuenta and c.origen = 'plaid' and c.id_externo = x->>'corrige'
             and c.estado = 'pendiente'
             and not exists (select 1 from movimientos_banco_ids j where j.movimiento_id = c.id)) z;
  -- Primero se decide todo (sin escribir): el archivo es inmutable y entra
  -- de una vez con sus cuentas; después sus movimientos, todos juntos.
  for r in
    with f as (
      select t.o as ord, coalesce((t.x->>'n')::int, t.o::int) as n, (t.x->>'fecha')::date as fecha,
             nullif(t.x->>'fecha_transaccion', '')::date as fu, (t.x->>'monto')::numeric as monto,
             upper(fn_banco_limpio(t.x->>'tipo')) as tipo, fn_banco_limpio(t.x->>'cheque') as cheque,
             fn_banco_limpio(t.x->>'descripcion') as descripcion, fn_banco_limpio(t.x->>'memo') as memo,
             fn_banco_norm(coalesce(fn_banco_limpio(t.x->>'descripcion'), fn_banco_limpio(t.x->>'memo'))) as dn,
             fn_banco_limpio(t.x->>'id') as ext, fn_banco_limpio(t.x->>'corrige') as corrige
        from jsonb_array_elements(coalesce(p_leido->'filas', '[]'::jsonb)) with ordinality as t(x, o))
    select f.*,
           case when f.ext is not null then first_value(f.ord) over w end as primera,
           first_value(f.fecha) over w as p_fecha, first_value(f.monto) over w as p_monto, first_value(f.dn) over w as p_dn
      from f
    window w as (partition by f.ext order by f.ord)
     order by f.ord
  loop
    v_leidas := v_leidas + 1;
    v_m := null;
    v_dup := null;
    v_reusa := false;
    v_porid := null;
    v_gasta := true;
    -- 0. su id ya salió antes en este mismo archivo
    if r.primera is not null and r.primera < r.ord then
      if r.p_fecha = r.fecha and r.p_monto = r.monto and r.p_dn = r.dn then
        v_rep := v_rep + 1;
        continue;
      end if;
      v_reusa := true;
    end if;
    -- 1. su id ya está (en la base). (Por su llave, primero el id y después
    -- el movimiento: con un join, y la tabla con las estadísticas de vacía,
    -- el planificador recorría todos los ids de la cuenta en cada fila. Por
    -- lo mismo, abajo, las ventanas de fecha van como rangos y el monto
    -- fuera del «o»: cada búsqueda, por índice.)
    if r.ext is not null and not v_reusa then
      select m.* into v_mm
        from movimientos_banco m
       where m.id = (select i.movimiento_id from movimientos_banco_ids i
                      where i.cuenta = p_cuenta and i.origen = p_origen and i.id_externo = r.ext);
      if found then
        if v_mm.fecha = r.fecha and v_mm.monto = r.monto and (p_origen = 'plaid' or v_mm.desc_norm = r.dn) then
          v_m := v_mm.id;
        else
          -- ¿el que ya entró antes con ese mismo id reutilizado?
          select m.id into v_m
            from movimientos_banco m
           where m.cuenta = p_cuenta and m.origen = p_origen and m.id_externo = r.ext and m.fecha = r.fecha and m.monto = r.monto
             and (p_origen = 'plaid' or m.desc_norm = r.dn)
             and not (m.id = any (v_usados))
           order by m.importado_el, m.fila
           limit 1;
          if v_m is null then
            -- (el id ya es de otro: esta fila no lo toma; ¿puede ser el mismo
            -- movimiento, corregido? Se marca y espera, sin gastarlo.)
            v_reusa := true;
            if p_origen = 'plaid' or (v_mm.monto = r.monto and r.fecha between v_mm.fecha - 3 and v_mm.fecha + 3)
               or v_mm.fecha = r.fecha then
              v_dup := v_mm.id;
              v_gasta := false;
              v_porid := format('%s: %s %s «%s» (ya estaba el %s por %s%s)', r.ext, r.fecha, r.monto, coalesce(r.descripcion, ''),
                                v_mm.fecha, v_mm.monto,
                                case when v_mm.desc_norm <> r.dn then format(' «%s»', coalesce(v_mm.descripcion, '')) else '' end);
            end if;
          end if;
        end if;
      end if;
    end if;
    -- (Ronda 4) LA CORRECCIÓN DEL BANCO (CORRECTACTION REPLACE): esta fila
    -- sustituye al movimiento de su CORRECTFITID. Entra marcada «posible
    -- duplicado» de él y Edgar decide (si vale la corrección, el corregido
    -- se ignora): nunca como otro cargo callado.
    if v_m is null and v_dup is null and r.corrige is not null then
      select m.* into v_qm
        from movimientos_banco m
       where m.id = (select i.movimiento_id from movimientos_banco_ids i
                      where i.cuenta = p_cuenta and i.origen = p_origen and i.id_externo = r.corrige);
      v_ncor := v_ncor + 1;
      if found then
        v_dup := v_qm.id;
        v_gasta := false;
      end if;
      if cardinality(v_cor_tx) < 5 then
        v_cor_tx := v_cor_tx || format('%s corrige a %s%s', coalesce(r.ext, 'una fila'), r.corrige,
                                       case when v_qm.id is not null then format(' (del %s por %s)', v_qm.fecha, v_qm.monto)
                                            else ', que no entró: entra como nuevo' end);
      end if;
      v_qm := null;
    end if;
    -- 2. el mismo movimiento por el otro camino (o sin id). (C-F35, tercera
    -- ronda) Pero no el del OTRO camino que se quitó: lo que Plaid quitó no
    -- fue, y si el estado de cuenta trae un cargo con su misma fecha, monto
    -- y texto, ese cargo es de verdad y entra; antes se daba por repetido
    -- del quitado, y no entraba nunca. (El del MISMO camino sí: el mismo CSV
    -- subido otra vez es repetido, esté como esté su fila.)
    -- (C-F35, cuarta ronda) Y DOS IDS DE PLAID SON DOS TRANSACCIONES: lo que
    -- trae Plaid con un id no se junta con una fila de Plaid que lleva
    -- escrito OTRO id (la copia «modified» de otra transacción, que no tiene
    -- id propio en sus ids). Antes se juntaba con ella en silencio, aunque
    -- la copia estuviera ignorada («es el mismo» que su original) o su
    -- original ya quitado: el cargo nuevo no entraba nunca, o quedaba
    -- colgado de una pregunta de otra transacción. Ahora entra, y si la
    -- copia sigue viva con su misma fecha y texto, marcado de ella (3 b).
    if v_m is null and v_dup is null then
      select m.id into v_m
        from movimientos_banco m
       where m.cuenta = p_cuenta and m.fecha = r.fecha and m.monto = r.monto and m.desc_norm = r.dn
         and not (m.id = any (v_usados))
         and not (p_origen = 'plaid' and m.origen = 'plaid' and r.ext is not null and m.id_externo is distinct from r.ext)
         and (m.origen = p_origen
              or not exists (select 1 from movimientos_banco_ids q where q.movimiento_id = m.id and q.id_externo like 'quitada:%'))
         and (r.ext is null
              or not exists (select 1 from movimientos_banco_ids i where i.movimiento_id = m.id and i.origen = p_origen))
       order by m.importado_el, m.archivo_id, m.fila
       limit 1;
    end if;
    -- 2. el mismo cheque (su número y su monto), que entró por el otro
    -- camino: repetida. (Ronda 4) Con OTRO id de este mismo camino, o en una
    -- fila escrita a mano, puede ser otro cargo (el cheque que rebotó y se
    -- cobró otra vez): «posible duplicado», nunca descartada en silencio.
    if v_m is null and v_dup is null and r.cheque is not null and ltrim(r.cheque, '0') <> '' then
      select m.* into v_qm
        from movimientos_banco m
       where m.cuenta = p_cuenta and m.cheque is not null and ltrim(m.cheque, '0') = ltrim(r.cheque, '0')
         and m.monto = r.monto and m.fecha between r.fecha - 5 and r.fecha + 5
         and not (m.id = any (v_usados))
       order by abs(m.fecha - r.fecha), m.importado_el, m.fila
       limit 1;
      if v_qm.id is not null then
        if p_origen <> 'mano'
           and not exists (select 1 from movimientos_banco_ids i where i.movimiento_id = v_qm.id and i.origen = p_origen) then
          v_m := v_qm.id;
        elsif r.monto <> 0 and r.fecha >= v_corte then
          v_dup := v_qm.id;
        end if;
      end if;
      v_qm := null;
    end if;
    if v_m is not null then
      v_rep := v_rep + 1;
      v_usados := v_usados || v_m;
      v_seguros := v_seguros || v_m;
      v_i := v_i + 1;
      v_dec[v_i] := jsonb_strip_nulls(jsonb_build_object('accion', 'repetida', 'mov', v_m, 'id', r.ext,
                                                          'sin_id', case when v_reusa then true end));
      continue;
    end if;
    -- 3. ¿posible duplicado?
    if v_dup is null and r.monto <> 0 and r.fecha >= v_corte then
      -- (C-F35) a) EL MISMO CARGO POR EL OTRO CAMINO: lo que trae Plaid y lo
      -- que trae el estado de cuenta del banco (el archivo o un CSV), con el
      -- mismo monto a 3 días o menos, DIGAN LO QUE DIGAN (Plaid y el banco
      -- no lo escriben igual). Siempre se marca de uno, si lo hay. Entre
      -- varios así, primero el que comparte más palabras con su texto (de 4
      -- letras o más, con alguna letra); después el LIBRE antes que el que
      -- ya tiene un gemelo de este camino; y después el más cercano. Que ya
      -- tiene un gemelo de este camino es: uno de este camino marcado
      -- «posible duplicado» de él, o él marcado de uno de este camino, vivos
      -- y sin contestar (PROPUESTO); el que ya tomó otra fila de ESTA MISMA
      -- carga (también propuesto: aún sin contestar); y, para el estado de
      -- cuenta, uno de este camino que se dijo «es el mismo» que él (DICHO).
      -- Nada de eso se descarta:
      --   · lo propuesto puede ser lo equivocado (un cargo de Plaid que no
      --     es el suyo llegó antes, o en la misma carga, que es lo normal:
      --     Plaid manda todo lo nuevo de una cuenta junto, y un CSV, el mes
      --     entero), y si se descartara, el gemelo de verdad entraría sin
      --     marca y, al decir «no es el mismo» del otro, el cargo quedaría
      --     dos veces sin nada que preguntar;
      --   · y un CSV no trae ids, y el banco puede cambiar el FITID de un
      --     archivo: otra descarga del estado de cuenta puede traer OTRA VEZ,
      --     con otra fecha u otro texto, el cargo que ya se dijo «es el
      --     mismo» que el de Plaid. Lo dicho va a la par de lo propuesto,
      --     detrás de lo libre, y entre ellos el más cercano.
      -- Lo que sí se descarta es el que ya tiene su gemelo SEGURO: un id de
      -- este camino (ya casaron por su fecha, monto y texto), el que ya es
      -- la repetida de otra fila de esta carga (dos filas de una carga son
      -- dos cargos) y, para Plaid, que trae un id por cargo, uno de Plaid
      -- que se dijo «es el mismo» que él. Y nunca lo ignorado (lo que Plaid
      -- quitó no fue: si se marcara de él, decir «es el mismo» dejaría fuera
      -- el cargo de verdad), salvo lo de antes del corte, como siempre.
      -- (C-F35, tercera ronda) LO QUE SE QUITÓ NO CUENTA, de ningún lado.
      -- Plaid quita un cargo («removed») y lo manda otra vez con OTRO id
      -- (cuando el banco lo corrige o le cambia el número; lo que Plaid trae
      -- como pendiente no entra nunca), casi siempre en la misma carga.
      -- «Se quitó» es: lleva la marca «quitada:» en sus ids (lo quitó una
      -- carga de antes: si esperaba, quedó ignorado; si ya estaba
      -- registrado, sigue registrado hasta que Edgar lo des-casa, y lo dice
      -- la bandeja) o lo quita esta misma carga (v_quita). Entonces:
      --   · el gemelo DICHO por Plaid que Plaid quitó ya no es un gemelo
      --     seguro: su reemplazo se marca del mismo cargo del estado de
      --     cuenta (el borrador de antes lo descartaba, y el reemplazo
      --     entraba sin marca: el cargo, dos veces);
      --   · el gemelo propuesto o dicho que se quitó ya no ocupa al suyo
      --     (está libre otra vez);
      --   · y lo que se quitó no es gemelo de nadie, ni aquí ni en b): si
      --     se marcara de él, decir «es el mismo» dejaría fuera el cargo de
      --     verdad.
      -- LA REGLA ENTERA (lo que esta búsqueda garantiza). Para una fila de
      -- después del corte, con monto, que no es una repetida: si del OTRO
      -- camino hay alguno VIVO (ni ignorado —salvo antes del corte—, ni
      -- quitado) de su cuenta, con su monto, a 3 días o menos, la fila
      -- entra MARCADA, salvo que CADA UNO de ellos tenga ya su gemelo seguro
      -- y vivo de este camino: (1) un id de este camino; (2) ser la repetida
      -- de otra fila de esta carga; o (3), solo si la fila es de Plaid, uno
      -- de Plaid dicho «es el mismo» que él y que Plaid no ha quitado. Se
      -- cumple porque el «where» de abajo deja pasar a todos los vivos
      -- menos esos tres, el «order by» solo ordena, y nada después le quita
      -- la marca a la fila.
      -- Antes, con dos cargos del mismo monto y día en el CSV (un peaje y un
      -- seguro), los dos de Plaid quedaban marcados del mismo: al decir
      -- «no es el mismo» de uno, el otro cargo quedaba dos veces.
      if p_origen in ('plaid', 'archivo', 'csv') then
        select m.id into v_dup
          from movimientos_banco m
         where m.cuenta = p_cuenta and m.monto = r.monto and m.fecha between r.fecha - 3 and r.fecha + 3
           and (m.estado <> 'ignorado' or m.fecha < v_corte) and not (m.id = any (v_seguros))
           and not exists (select 1 from movimientos_banco_ids q where q.movimiento_id = m.id and q.id_externo like 'quitada:%')
           and case when p_origen = 'plaid' then m.origen in ('archivo', 'csv') else m.origen = 'plaid' end
           and not exists (select 1 from movimientos_banco_ids i where i.movimiento_id = m.id and i.origen = p_origen)
           and (p_origen <> 'plaid'
                or not exists (select 1 from movimientos_banco x
                                where x.posible_duplicado_de = m.id and x.origen = 'plaid' and x.duplicado = 'es_el_mismo'
                                  and not (x.id = any (v_quita))
                                  and not exists (select 1 from movimientos_banco_ids q
                                                   where q.movimiento_id = x.id and q.id_externo like 'quitada:%')))
         order by (select count(*)
                     from (select w from unnest(string_to_array(m.desc_norm, ' ')) w where length(w) >= 4 and w ~ '[A-Z]'
                           intersect
                           select w from unnest(string_to_array(r.dn, ' ')) w where length(w) >= 4 and w ~ '[A-Z]') c) desc,
                  (m.id = any (v_usados)
                   or exists (select 1 from movimientos_banco x
                               where x.posible_duplicado_de = m.id and x.origen = p_origen
                                 and ((x.duplicado is null and x.estado <> 'ignorado') or x.duplicado = 'es_el_mismo')
                                 and not (x.id = any (v_quita))
                                 and not exists (select 1 from movimientos_banco_ids q
                                                  where q.movimiento_id = x.id and q.id_externo like 'quitada:%'))
                   or exists (select 1 from movimientos_banco y
                               where y.id = m.posible_duplicado_de and m.duplicado is null and y.origen = p_origen
                                 and y.estado <> 'ignorado' and not (y.id = any (v_quita))
                                 and not exists (select 1 from movimientos_banco_ids q
                                                  where q.movimiento_id = y.id and q.id_externo like 'quitada:%'))),
                  abs(m.fecha - r.fecha), m.importado_el, m.fila
         limit 1;
      end if;
      -- b) lo demás, como antes: un movimiento escrito a mano (de cualquier
      -- lado), el que tiene la misma fecha, monto y descripción y ya un id
      -- de este camino (el banco cambió el FITID entre dos descargas), y
      -- entre el archivo y un CSV. (El monto y la ventana, fuera del «o»:
      -- los casos los piden, y así la búsqueda va siempre por el índice de
      -- monto y fecha. Lo de antes del corte, ignorado, también cuenta:
      -- ronda 4.) Lo demás de Plaid contra el estado de cuenta ya lo vio
      -- a): si llega aquí, los de ese lado ya tienen su gemelo seguro, y
      -- solo vuelve el de la misma fecha, monto y descripción (el banco que
      -- cambió el FITID). (C-F35) Y DEL MISMO CSV, sin la misma fecha y
      -- descripción, tampoco: dos cargos del mismo monto a 3 días o menos
      -- en dos lotes del mismo CSV (con otro texto, o con el mismo y otro
      -- día) son dos casi siempre (dos personas, dos tiendas, el mismo
      -- peaje dos días); se avisa, abajo.
      if v_dup is null then
        select m.id into v_dup
          from movimientos_banco m
         where m.cuenta = p_cuenta and m.monto = r.monto and m.fecha between r.fecha - 3 and r.fecha + 3
           and (m.estado <> 'ignorado' or m.fecha < v_corte) and not (m.id = any (v_usados))
           and not (m.id = any (v_quita))
           and not exists (select 1 from movimientos_banco_ids q where q.movimiento_id = m.id and q.id_externo like 'quitada:%')
           and ((m.fecha = r.fecha and m.desc_norm = r.dn)
                or (not (case when p_origen = 'plaid' then m.origen in ('archivo', 'csv')
                              when p_origen in ('archivo', 'csv') then m.origen = 'plaid' else false end)
                    and not (p_origen = 'csv' and m.origen = 'csv')
                    and (r.ext is null
                         or not exists (select 1 from movimientos_banco_ids i where i.movimiento_id = m.id and i.origen = p_origen))))
         order by abs(m.fecha - r.fecha), m.importado_el, m.fila
         limit 1;
      end if;
      if v_dup is null and r.cheque is not null and ltrim(r.cheque, '0') <> '' then
        select m.id into v_dup
          from movimientos_banco m
         where m.cuenta = p_cuenta and m.cheque is not null and ltrim(m.cheque, '0') = ltrim(r.cheque, '0')
           and (m.estado <> 'ignorado' or m.fecha < v_corte) and m.fecha between r.fecha - 60 and r.fecha + 60
           and not (m.id = any (v_usados))
         order by abs(m.fecha - r.fecha), m.importado_el, m.fila
         limit 1;
      end if;
    end if;
    v_estado := 'pendiente';
    v_motivo := null;
    if r.fecha < v_corte then
      v_estado := 'ignorado';
      v_motivo := format('Del %s, antes del corte (%s): está en QuickBooks y en el saldo de apertura. Si seguía en tránsito al '
                         '30-sep, lo dice la conciliación de apertura.', r.fecha, v_corte);
      v_antes := v_antes + 1;
      v_dup := null;
      -- (C-F35, segunda ronda) Y SI EL OTRO CAMINO YA LO TRAE DESPUÉS DEL
      -- CORTE: el banco y Plaid pueden fechar el mismo cargo con uno a tres
      -- días de diferencia, uno el 29-sep y el otro el 1-oct. Este entra
      -- ignorado (está en la apertura), como siempre, y el de después del
      -- corte cuenta en la app: si es el mismo, cuenta dos veces. No se
      -- marca nada (lo ignorado no espera respuesta, y el otro ya entró):
      -- la carga lo AVISA, con hasta cinco ejemplos. No avisa si aquel ya
      -- tiene su gemelo de este camino (propuesto o dicho), ni a más de 3
      -- días.
      if p_origen in ('plaid', 'archivo', 'csv') and r.monto <> 0 and r.fecha >= v_corte - 3 then
        select m.* into v_qm
          from movimientos_banco m
         where m.cuenta = p_cuenta and m.monto = r.monto and m.fecha between v_corte and r.fecha + 3
           and m.estado <> 'ignorado'
           and case when p_origen = 'plaid' then m.origen in ('archivo', 'csv') else m.origen = 'plaid' end
           and not exists (select 1 from movimientos_banco_ids i where i.movimiento_id = m.id and i.origen = p_origen)
           and not exists (select 1 from movimientos_banco x
                            where x.posible_duplicado_de = m.id and x.origen = p_origen
                              and ((x.duplicado is null and x.estado <> 'ignorado') or x.duplicado = 'es_el_mismo'))
           and not exists (select 1 from movimientos_banco y
                            where y.id = m.posible_duplicado_de and m.duplicado is null and y.origen = p_origen
                              and y.estado <> 'ignorado')
         order by abs(m.fecha - r.fecha), m.importado_el, m.fila
         limit 1;
        if v_qm.id is not null then
          v_vcor := v_vcor + 1;
          if cardinality(v_vcor_tx) < 5 then
            v_vcor_tx := v_vcor_tx || format('%s %s «%s» (%s lo trae el %s, «%s»)', r.fecha, r.monto, coalesce(r.descripcion, ''),
                                             case when v_qm.origen = 'plaid' then 'Plaid' else 'el estado de cuenta' end,
                                             v_qm.fecha, coalesce(v_qm.descripcion, ''));
          end if;
        end if;
        v_qm := null;
      end if;
    elsif r.monto = 0 then
      v_estado := 'ignorado';
      v_motivo := 'El banco lo trae en 0: no mueve dinero.';
      v_cero := v_cero + 1;
      v_dup := null;
    elsif v_dup is not null then
      v_motivo := 'posible_duplicado';
      v_posib := v_posib + 1;
      if v_gasta then
        v_usados := v_usados || v_dup;
      end if;
    elsif p_origen = 'csv' then
      -- (C-F35) DEL MISMO CSV, un cargo del mismo monto a 3 días o menos,
      -- con otro texto o con el mismo y otro día (ver 3 b): entra como
      -- nuevo, sin marca, y se avisa.
      select m.* into v_qm
        from movimientos_banco m
       where m.cuenta = p_cuenta and m.monto = r.monto and m.fecha between r.fecha - 3 and r.fecha + 3
         and m.origen = 'csv' and m.estado <> 'ignorado' and not (m.id = any (v_usados))
       order by abs(m.fecha - r.fecha), m.importado_el, m.fila
       limit 1;
      if v_qm.id is not null then
        v_par := v_par + 1;
        if cardinality(v_par_tx) < 5 then
          v_par_tx := v_par_tx || format('%s %s «%s» (ya estaba el %s «%s»)', r.fecha, r.monto, coalesce(r.descripcion, ''), v_qm.fecha,
                                         coalesce(v_qm.descripcion, ''));
        end if;
      end if;
      v_qm := null;
    end if;
    if v_reusa then
      if v_dup is not null then
        v_rdup := v_rdup + 1;
        if cardinality(v_rdup_tx) < 5 then
          v_rdup_tx := v_rdup_tx || coalesce(v_porid, format('%s: %s %s «%s»', r.ext, r.fecha, r.monto, coalesce(r.descripcion, '')));
        end if;
      else
        v_reus := v_reus + 1;
        if cardinality(v_reus_tx) < 5 then
          v_reus_tx := v_reus_tx || format('%s: %s %s', r.ext, r.fecha, r.monto);
        end if;
      end if;
    end if;
    v_nuevo := v_nuevo + 1;
    v_i := v_i + 1;
    v_dec[v_i] := jsonb_strip_nulls(jsonb_build_object(
      'accion', 'nueva', 'mov', gen_random_uuid(), 'ord', r.ord, 'fila', r.n, 'fecha', r.fecha, 'fecha_transaccion', r.fu,
      'monto', r.monto::text, 'tipo', r.tipo, 'cheque', r.cheque, 'descripcion', r.descripcion, 'memo', r.memo,
      'desc_norm', r.dn, 'id', r.ext, 'sin_id', case when v_reusa then true end, 'dup', v_dup, 'estado', v_estado,
      'motivo', v_motivo));
  end loop;
  if v_reus > 0 then
    v_avisos := v_avisos || to_jsonb(format('El banco repitió el identificador (FITID) de otro movimiento en %s fila(s) (%s%s): no es '
                                            'el mismo (otra fecha y otro monto), así que entraron como movimientos nuevos, con ese id '
                                            'solo de referencia.', v_reus, array_to_string(v_reus_tx, '; '),
                                            case when v_reus > 5 then '; …' else '' end));
  end if;
  if v_rdup > 0 then
    v_avisos := v_avisos || to_jsonb(case when p_origen = 'plaid'
      then format('Plaid volvió a mandar %s transacción(es) que ya entraron, con otra fecha u otro monto (%s%s): es la misma '
                  'transacción, corregida («modified»). Entraron marcadas «posible duplicado» de la que ya estaba: si no cambió nada '
                  'que importe, di que es la misma (fn_banco_duplicado, true: no entra otra vez); si vale la nueva (el monto '
                  'corregido), di que no es la misma (false) e ignora la vieja (fn_banco_ignorar; si ya está casada, des-cásala '
                  'antes).', v_rdup, array_to_string(v_rdup_tx, '; '), case when v_rdup > 5 then '; …' else '' end)
      else format('El banco repitió el identificador (FITID) de %s movimiento(s) que ya entraron, con otra fecha, otro monto u otra '
                  'descripción (%s%s): puede ser el mismo, corregido, u otro (un banco que numera sus FITID por archivo). Entraron '
                  'marcados «posible duplicado» (del que ya tenía ese id, o de uno igual): di si es el mismo (fn_banco_duplicado). '
                  'Si es el mismo con el monto corregido, vale el nuevo: di que no es el mismo e ignora el viejo.', v_rdup,
                  array_to_string(v_rdup_tx, '; '), case when v_rdup > 5 then '; …' else '' end) end);
  end if;
  if v_par > 0 then
    v_avisos := v_avisos || to_jsonb(format('%s cargo(s) de este CSV tienen el mismo monto que otro de un CSV de antes, a 3 días o menos '
                                            '(con otro texto, o con el mismo y otro día: %s%s). Entraron como cargos nuevos, sin marca: lo '
                                            'normal es que sean dos (dos tiendas, dos personas, el mismo comercio dos días). Si alguno es el '
                                            'mismo (el banco le cambió la fecha), ignóralo y escribe por qué.', v_par,
                                            array_to_string(v_par_tx, '; '), case when v_par > 5 then '; …' else '' end));
  end if;
  if v_vcor > 0 then
    v_avisos := v_avisos || to_jsonb(format('%s cargo(s) de esta carga son de antes del corte (%s) y entraron ignorados, como siempre (ya '
                                            'están en QuickBooks y en el saldo de apertura), pero %s ya trae uno del mismo monto a 3 días '
                                            'o menos, después del corte, que sí cuenta en la app (%s%s). Si es el mismo cargo, cuenta dos '
                                            'veces: ignora el de después del corte y escribe por qué (si ya está registrado, des-cásalo '
                                            'antes).', v_vcor, v_corte,
                                            case when p_origen = 'plaid' then 'el estado de cuenta del banco' else 'Plaid' end,
                                            array_to_string(v_vcor_tx, '; '), case when v_vcor > 5 then '; …' else '' end));
  end if;
  if v_ncor > 0 then
    v_avisos := v_avisos || to_jsonb(format('El banco corrige %s movimiento(s) con este archivo (CORRECTACTION REPLACE: %s%s). Cada '
                                            'corrección entró marcada «posible duplicado» del que corrige: si vale la corrección (lo '
                                            'normal), di que no es el mismo (fn_banco_duplicado, false) e ignora el corregido '
                                            '(fn_banco_ignorar; si ya está casado, des-cásalo antes).', v_ncor,
                                            array_to_string(v_cor_tx, '; '), case when v_ncor > 5 then '; …' else '' end));
  end if;
  -- (Ronda 4) El PRIMER estado de cuenta de un banco no se toma a ciegas:
  -- lo que dice el archivo frente a la cuenta elegida, y cómo retirarlo si
  -- no es de ella (antes el QFX de Chase subido a la reserva entraba sin
  -- aviso y no tenía vuelta).
  if p_formato in ('ofx_sgml', 'ofx_xml') and fn_banco_tipo_cuenta(p_cuenta) = 'banco'
     and not exists (select 1 from archivos_banco a
                      where a.cuenta = p_cuenta and a.retirado_el is null and (a.formato in ('ofx_sgml', 'ofx_xml') or a.cuenta_confirmada)) then
    v_avisos := v_avisos || to_jsonb(format(
      'Es el primer estado de cuenta de %s (%s): el archivo dice %s····%s%s. Si no es de esta cuenta, retíralo antes de casar nada '
      '(desde el SQL Editor: select fn_banco_archivo_retirar(%L, ''el motivo'');) y súbelo a la suya.',
      p_cuenta, coalesce((select c.nombre from cuentas c where c.codigo = p_cuenta), 'sin nombre'),
      coalesce(nullif(fn_banco_limpio(p_leido->>'acct_tipo'), '') || ' ', ''), coalesce(v_u4, '????'),
      coalesce(', banco ' || fn_banco_limpio(p_leido->>'bankid'), ''), v_arch));
  end if;
  -- (Ronda 4) LO QUE SE QUITA: lo que el banco borra (CORRECTACTION DELETE)
  -- y lo que Plaid quita («quitadas»). Se decide aquí (lo dice el archivo,
  -- en sus avisos) y se hace al final: su marca queda en sus ids; pendiente,
  -- se ignora con su motivo (no fue: ignorarlo no toca el libro, tampoco en
  -- un mes conciliado); casado, sigue casado y lo dicen la bandeja y el
  -- control hasta que Edgar lo des-case (y entonces queda ignorado).
  select coalesce(max(c.fecha_corte), v_corte - 1) into v_ult
    from conciliaciones c where c.cuenta = p_cuenta and c.estado = 'confirmada' and c.tipo = 'normal';
  for v_q in select x from jsonb_array_elements(coalesce(p_leido->'borradas', '[]'::jsonb)) x loop
    select m.* into v_qm
      from movimientos_banco m
     where m.id = (select i.movimiento_id from movimientos_banco_ids i
                    where i.cuenta = p_cuenta and i.origen = p_origen and i.id_externo = v_q->>'corrige');
    v_nquit := v_nquit + 1;
    if v_qm.id is null then
      v_qtx := format('%s, que no había entrado: no entra nada', v_q->>'corrige');
    else
      v_quitar := v_quitar || jsonb_build_object('mov', v_qm.id, 'id', v_q->>'corrige', 'ignorar', v_qm.estado = 'pendiente');
      v_qtx := case when v_qm.estado = 'pendiente'
                    then format('%s (%s %s «%s») queda ignorado', v_q->>'corrige', v_qm.fecha, v_qm.monto, coalesce(v_qm.descripcion, ''))
                    when v_qm.estado = 'ignorado'
                    then format('%s (%s %s) ya estaba ignorado', v_q->>'corrige', v_qm.fecha, v_qm.monto)
                    else format('%s (%s %s «%s») está %s%s: des-cásalo (fn_banco_descasar, con su motivo) y queda ignorado',
                                v_q->>'corrige', v_qm.fecha, v_qm.monto, coalesce(v_qm.descripcion, ''), v_qm.estado,
                                case when v_qm.fecha <= v_ult then ' dentro de una conciliación confirmada (reábrela antes)' else '' end) end;
    end if;
    if cardinality(v_quit_tx) < 5 then
      v_quit_tx := v_quit_tx || v_qtx;
    end if;
    -- (C-F35, cuarta ronda) SUS COPIAS «modified» (la misma transacción de
    -- Plaid, con la fecha o el monto corregidos: ver arriba, v_quita) se van
    -- con él: la que espera queda ignorada con el mismo motivo (su pregunta
    -- ya no tiene sentido). (Quinta ronda) La que ya se registró sigue
    -- registrada y sigue contando (no lleva la marca «quitada:», que es una
    -- por id): el reemplazo que Plaid mande, en esta carga o después, entra
    -- marcado «posible duplicado» de ella, y la carga dice qué contestar (y
    -- qué hacer si el reemplazo no llega). Sin nombres de funciones: lo lee
    -- Edgar.
    if p_origen = 'plaid' and v_qm.id is not null then
      for v_cp in
        select c.* from movimientos_banco c
         where c.posible_duplicado_de = v_qm.id and c.cuenta = p_cuenta and c.origen = 'plaid' and c.id_externo = v_q->>'corrige'
           and not exists (select 1 from movimientos_banco_ids j where j.movimiento_id = c.id)
         order by c.importado_el, c.fila
      loop
        if v_cp.estado = 'pendiente' then
          v_quitar := v_quitar || jsonb_build_object('mov', v_cp.id, 'id', v_q->>'corrige', 'ignorar', true, 'copia', true);
        end if;
        if v_cp.estado <> 'ignorado' and cardinality(v_quit_tx) < 5 then
          v_quit_tx := v_quit_tx
            || case when v_cp.estado = 'pendiente'
                    then format('y su corrección, la misma transacción con otra fecha u otro monto (%s %s), queda ignorada también',
                                v_cp.fecha, v_cp.monto)
                    else format('y su corrección, la misma transacción con otra fecha u otro monto (%s %s), ya está registrada y así '
                                'sigue: si Plaid manda el mismo cargo con otro número, entra marcado «posible duplicado» de ella; '
                                'di que es el mismo y cuenta una sola vez. Si no llega ninguno (o llega por otro monto), el cargo '
                                'registrado ya no existe para Plaid: quítale su registro (des-cásala, con su motivo) e ignórala',
                                v_cp.fecha, v_cp.monto) end;
        end if;
      end loop;
    end if;
    -- (C-F35, cuarta ronda) EL GEMELO DICHO QUE SE VA, CON SU REEMPLAZO YA
    -- DENTRO. Un cargo de Plaid se dijo «es el mismo» que el del estado de
    -- cuenta (que es el que cuenta); Plaid manda su reemplazo, con otro id,
    -- ANTES de quitarlo: el reemplazo entró sin marca (el del estado de
    -- cuenta tenía su gemelo de Plaid, vivo). Al quitarse ahora el dicho, el
    -- cargo queda dos veces (el del estado de cuenta y el reemplazo) sin
    -- nada que preguntar: lo que ya entró no se vuelve a marcar, así que la
    -- carga lo AVISA, con hasta cinco ejemplos. (Si el reemplazo llega en
    -- esta misma carga o después, entra marcado: no hace falta avisar.)
    if p_origen = 'plaid' and v_qm.id is not null and v_qm.duplicado = 'es_el_mismo' then
      select f.* into v_cp
        from movimientos_banco s
        join movimientos_banco f on f.cuenta = s.cuenta and f.monto = s.monto and f.fecha between s.fecha - 3 and s.fecha + 3
       where s.id = v_qm.posible_duplicado_de and s.origen in ('archivo', 'csv') and s.estado <> 'ignorado'
         and not exists (select 1 from movimientos_banco_ids q where q.movimiento_id = s.id and q.id_externo like 'quitada:%')
         and f.origen = 'plaid' and f.estado <> 'ignorado' and f.posible_duplicado_de is null and not (f.id = any (v_quita))
         and not exists (select 1 from movimientos_banco_ids q where q.movimiento_id = f.id and q.id_externo like 'quitada:%')
         and not exists (select 1 from movimientos_banco_ids i where i.movimiento_id = f.id and i.origen in ('archivo', 'csv'))
         and not exists (select 1 from movimientos_banco x
                          where x.posible_duplicado_de = f.id and x.origen in ('archivo', 'csv')
                            and ((x.duplicado is null and x.estado <> 'ignorado') or x.duplicado = 'es_el_mismo'))
       order by abs(f.fecha - v_qm.fecha), f.importado_el, f.fila
       limit 1;
      if v_cp.id is not null then
        v_nrem := v_nrem + 1;
        if cardinality(v_rem_tx) < 5 then
          v_rem_tx := v_rem_tx || format('%s %s «%s» (dijiste que el que se quita, del %s, era el mismo que el del estado de cuenta del %s)',
                                         v_cp.fecha, v_cp.monto, coalesce(v_cp.descripcion, ''), v_qm.fecha,
                                         (select s.fecha from movimientos_banco s where s.id = v_qm.posible_duplicado_de));
        end if;
      end if;
      v_cp := null;
    end if;
    -- (C-F35, quinta ronda) EL QUE CONTABA SE VA, Y SU GEMELO YA ESTÁ
    -- IGNORADO. El otro orden: Plaid trajo el cargo primero; el del estado
    -- de cuenta llegó después, quedó marcado de él y Edgar dijo «es el
    -- mismo» (el del estado de cuenta quedó ignorado: el que cuenta es el de
    -- Plaid). Si ahora Plaid lo quita y NO hay otro de Plaid en su lugar (ni
    -- en esta carga ni de antes: vivo, con su monto, a 3 días o menos del
    -- del estado de cuenta), el cargo se queda sin ninguna fila viva: fuera
    -- de la contabilidad, callado. Nada se des-ignora solo: la carga lo
    -- AVISA, con hasta cinco ejemplos, y dice qué hacer. (Con su reemplazo
    -- a la vista no avisa: ese es el que cuenta ahora.)
    if p_origen = 'plaid' and v_qm.id is not null and v_qm.estado <> 'ignorado' then
      select s.* into v_cp
        from movimientos_banco s
       where s.posible_duplicado_de = v_qm.id and s.duplicado = 'es_el_mismo' and s.origen in ('archivo', 'csv')
         and not exists (select 1 from movimientos_banco f
                          where f.cuenta = p_cuenta and f.monto = s.monto and f.fecha between s.fecha - 3 and s.fecha + 3
                            and f.origen = 'plaid' and f.estado <> 'ignorado' and not (f.id = any (v_quita))
                            and not exists (select 1 from movimientos_banco_ids q
                                             where q.movimiento_id = f.id and q.id_externo like 'quitada:%'))
         and not exists (select 1 from unnest(v_dec) as u(d)
                          where d->>'estado' = 'pendiente' and (d->>'monto')::numeric = s.monto
                            and (d->>'fecha')::date between s.fecha - 3 and s.fecha + 3)
       order by s.importado_el, s.fila
       limit 1;
      if v_cp.id is not null then
        v_nfue := v_nfue + 1;
        if cardinality(v_fue_tx) < 5 then
          v_fue_tx := v_fue_tx || format('%s %s «%s» (el del estado de cuenta, ignorado: %s «%s»)', v_qm.fecha, v_qm.monto,
                                         coalesce(v_qm.descripcion, ''), v_cp.fecha, coalesce(v_cp.descripcion, ''));
        end if;
      end if;
      v_cp := null;
    end if;
    v_qm := null;
  end loop;
  if v_nquit > 0 then
    v_avisos := v_avisos || to_jsonb(format('%s quita %s movimiento(s): %s%s.',
                                            case when p_origen = 'plaid' then 'Plaid («removed»)'
                                                 else 'El banco (CORRECTACTION DELETE)' end,
                                            v_nquit, array_to_string(v_quit_tx, '; '), case when v_nquit > 5 then '; …' else '' end));
  end if;
  if v_nrem > 0 then
    v_avisos := v_avisos || to_jsonb(format('Plaid quita %s cargo(s) que habías dicho que eran el mismo que uno del estado de cuenta del banco, '
                                            'y ya había mandado antes otro del mismo monto, a 3 días o menos, que entró sin marca (%s%s). Si '
                                            'ese es su reemplazo (el mismo cargo con otro número), ahora cuenta dos veces: el del estado de '
                                            'cuenta y él. Ignóralo y escribe por qué (si ya está registrado, des-cásalo antes). Si es otro '
                                            'cargo de verdad, no hagas nada.', v_nrem, array_to_string(v_rem_tx, '; '),
                                            case when v_nrem > 5 then '; …' else '' end));
  end if;
  if v_nfue > 0 then
    v_avisos := v_avisos || to_jsonb(format('Plaid quita %s cargo(s) que eran los que contaban: de cada uno habías dicho que el del estado de '
                                            'cuenta del banco era el mismo, y ese quedó ignorado (%s%s). Plaid no ha mandado otro en su '
                                            'lugar. Si no llega, el cargo se queda fuera de la contabilidad: vuelve a poner en la Bandeja '
                                            'el del estado de cuenta (quítale el ignorado, con su motivo) y di que NO es el mismo.',
                                            v_nfue, array_to_string(v_fue_tx, '; '), case when v_nfue > 5 then '; …' else '' end));
  end if;
  -- (Ronda 4) EL SALDO QUE NO DICE LO MISMO que otro archivo vivo de esa
  -- cuenta al mismo día: para conciliar vale el del estado de cuenta del
  -- banco (el OFX), y dos del banco que no coinciden piden su motivo y su
  -- documento al conciliar ese día. Se dice ya, al subirlo.
  if v_saldo is not null and v_salal is not null then
    select string_agg(format('%s (%s, «%s»)', a.saldo, case when a.formato in ('ofx_sgml', 'ofx_xml') then 'del banco' else a.formato end,
                             coalesce(a.nombre, a.id::text)), '; ' order by a.importado_el)
      into v_otros
      from archivos_banco a
     where a.cuenta = p_cuenta and a.saldo_al = v_salal and a.saldo is not null and a.retirado_el is null and a.saldo <> v_saldo;
    if v_otros is not null then
      v_avisos := v_avisos || to_jsonb(format(
        'El saldo de este %s (%s al %s) no es el que dice %s ese mismo día: %s. Para conciliar vale el del estado de cuenta del banco '
        '(el OFX); si dos del banco no coinciden, la conciliación de ese día pide su motivo y su documento.',
        case when p_formato in ('ofx_sgml', 'ofx_xml') then 'archivo' else 'lote' end, v_saldo, v_salal,
        case when (select count(*) from archivos_banco a
                    where a.cuenta = p_cuenta and a.saldo_al = v_salal and a.saldo is not null and a.retirado_el is null
                      and a.saldo <> v_saldo) = 1 then 'otro archivo' else 'otros archivos' end, v_otros));
    end if;
  end if;

  -- El archivo, entero y de una vez.
  perform fn_banco_marca('archivo:' || v_arch);
  insert into archivos_banco (id, cuenta, ultimos4, nombre, formato, sha256, texto, desde, hasta, saldo, saldo_al, moneda,
                              filas_leidas, filas_nuevas, filas_repetidas, filas_fuera, duplicados_posibles, avisos, cuenta_confirmada)
  values (v_arch, p_cuenta, v_u4, fn_banco_limpio(p_nombre), p_formato, p_sha, p_texto,
          nullif(p_leido->>'desde', '')::date, nullif(p_leido->>'hasta', '')::date, v_saldo, v_salal, coalesce(p_leido->>'moneda', 'USD'),
          v_leidas + p_fuera, v_nuevo, v_rep, p_fuera, v_posib, v_avisos, coalesce(p_confirmada, false));

  -- Sus movimientos nuevos, de una vez, cada uno con su llave (n: los
  -- iguales que ya había, más su lugar entre los iguales de este archivo).
  -- Los iguales que ya había (misma fecha, monto y descripción) se cuentan
  -- ANTES de escribir, en una sola consulta: contados dentro del mismo
  -- insert, cada fila recorría en el índice las que ese insert acababa de
  -- meter (invisibles para él, pero ahí), y un archivo de 3.000 pagaba el
  -- cuadrado: más de un segundo solo en eso.
  select coalesce(jsonb_object_agg(x.k, x.n), '{}'::jsonb) into v_iguales
    from (select concat_ws('|', m.fecha, m.monto, m.desc_norm) as k, count(*) as n
            from movimientos_banco m
            join (select distinct (d->>'fecha')::date as fecha, round((d->>'monto')::numeric, 2) as monto, d->>'desc_norm' as dn
                    from unnest(v_dec) as u(d)
                   where d->>'accion' = 'nueva') q
              on m.cuenta = p_cuenta and m.fecha = q.fecha and m.monto = q.monto and m.desc_norm = q.dn
           group by 1) x;
  insert into movimientos_banco (id, cuenta, ultimos4, fecha, fecha_transaccion, monto, tipo_banco, cheque, descripcion, memo,
                                 desc_norm, origen, id_externo, llave, archivo_id, fila, posible_duplicado_de, estado, estado_motivo)
  select (d->>'mov')::uuid, p_cuenta, v_u4, (d->>'fecha')::date, (d->>'fecha_transaccion')::date, (d->>'monto')::numeric,
         d->>'tipo', d->>'cheque', d->>'descripcion', d->>'memo', d->>'desc_norm', p_origen, d->>'id',
         md5(concat_ws('|', p_cuenta, d->>'fecha', d->>'monto', d->>'desc_norm') || '|'
             || (coalesce((v_iguales->>concat_ws('|', (d->>'fecha')::date, round((d->>'monto')::numeric, 2), d->>'desc_norm'))::bigint, 0)
                 + row_number() over (partition by d->>'fecha', d->>'monto', d->>'desc_norm' order by (d->>'ord')::int))),
         v_arch, (d->>'fila')::int, (d->>'dup')::uuid, d->>'estado', d->>'motivo'
    from unnest(v_dec) as u(d)
   where d->>'accion' = 'nueva';
  -- Y sus ids (el de un movimiento nuevo; el de uno que ya estaba y llegó
  -- por el otro camino). Un id reutilizado por el banco no: ya es de otro.
  insert into movimientos_banco_ids (cuenta, origen, id_externo, movimiento_id, archivo_id)
  select p_cuenta, p_origen, d->>'id', (d->>'mov')::uuid, v_arch
    from unnest(v_dec) as u(d)
   where d ? 'id' and not d ? 'sin_id'
     and (d->>'accion' = 'nueva'
          or not exists (select 1 from movimientos_banco_ids i
                          where i.cuenta = p_cuenta and i.origen = p_origen and i.id_externo = d->>'id'));

  -- (lo que se quita, como se decidió arriba)
  for v_q in select x from jsonb_array_elements(v_quitar) x loop
    -- (la marca «quitada:<id>» es una por id: la lleva el que tiene ese id
    -- en sus ids; su copia «modified» solo queda ignorada, con el motivo)
    if not coalesce((v_q->>'copia')::boolean, false) then
      insert into movimientos_banco_ids (cuenta, origen, id_externo, movimiento_id, archivo_id)
      values (p_cuenta, p_origen, 'quitada:' || (v_q->>'id'), (v_q->>'mov')::uuid, v_arch)
      on conflict do nothing;
    end if;
    if (v_q->>'ignorar')::boolean then
      perform fn_banco_marca('movimiento:' || (v_q->>'mov'));
      update movimientos_banco
         set estado = 'ignorado', propuesta = null,
             estado_motivo = format('%s «%s» del %s): no fue. No entra.',
                                    case when p_origen = 'plaid' then 'Plaid lo quitó (su lote'
                                         else 'El banco lo borró (CORRECTACTION DELETE de su archivo' end,
                                    coalesce(fn_banco_limpio(p_nombre), v_arch::text), fn_fecha_miami(now()))
       where id = (v_q->>'mov')::uuid and estado = 'pendiente';
      perform fn_banco_marca('archivo:' || v_arch);
    end if;
  end loop;
  perform fn_banco_marca(null);

  return jsonb_strip_nulls(jsonb_build_object(
    'archivo', v_arch, 'ya_estaba', false, 'cuenta', p_cuenta, 'ultimos4', v_u4, 'formato', p_formato,
    'desde', p_leido->>'desde', 'hasta', p_leido->>'hasta', 'saldo', p_leido->>'saldo', 'saldo_al', p_leido->>'saldo_al',
    'filas_leidas', v_leidas + p_fuera, 'filas_nuevas', v_nuevo, 'filas_repetidas', v_rep, 'filas_fuera', p_fuera,
    'duplicados_posibles', v_posib, 'fitid_reusados', case when v_reus + v_rdup > 0 then v_reus + v_rdup end,
    'correcciones', case when v_ncor > 0 then v_ncor end, 'quitados', case when v_nquit > 0 then v_nquit end,
    'antes_del_corte', v_antes, 'en_cero', v_cero, 'cuenta_confirmada', case when p_confirmada then true end,
    'avisos', v_avisos,
    'siguiente', 'select fn_banco_casar_todo(' || quote_literal(p_cuenta) || ');'));
end $$;
revoke execute on function public.fn_banco_importar_interno(text, text, text, text, text, text, jsonb, int, boolean)
  from public, anon, authenticated, service_role;
-- Lo que devuelve una importación que ya estaba (el mismo sha256).
-- (Ronda 4: p_pedida, la cuenta a la que Edgar lo sube ahora: si entró a
-- OTRA, se dice —«ya entró, pero a 1030, no a 1010»— y cómo retirarlo de
-- allí para subirlo a la buena. Antes decía solo «ya entró… no entra nada»,
-- y no tenía vuelta. Un archivo retirado no cuenta.)
drop function if exists public.fn_banco_ya_importado(text);
create or replace function public.fn_banco_ya_importado(p_sha text, p_pedida text default null)
returns jsonb
language sql
stable
set search_path = public, pg_temp
as $$
  select jsonb_strip_nulls(jsonb_build_object(
           'archivo', a.id, 'ya_estaba', true, 'cuenta', a.cuenta, 'ultimos4', a.ultimos4, 'formato', a.formato,
           'desde', a.desde, 'hasta', a.hasta, 'saldo', a.saldo, 'saldo_al', a.saldo_al, 'importado_el', a.importado_el,
           'filas_leidas', a.filas_leidas, 'filas_nuevas', 0, 'filas_repetidas', a.filas_leidas,
           'otra_cuenta', case when p_pedida is not null and p_pedida <> a.cuenta then true end,
           'aviso', case when p_pedida is not null and p_pedida <> a.cuenta
                         then format('Este archivo ya entró el %s (%s), pero a %s, no a %s: no se vuelve a leer, no entra nada. Si '
                                     'entró a la cuenta equivocada, retíralo de %s desde el SQL Editor (select '
                                     'fn_banco_archivo_retirar(%L, ''el motivo'');) y vuelve a subirlo a %s.',
                                     to_char(a.importado_el at time zone 'America/New_York', 'YYYY-MM-DD HH24:MI'),
                                     coalesce(a.nombre, 'sin nombre'), a.cuenta, p_pedida, a.cuenta, a.id, p_pedida)
                         else format('Este archivo ya entró el %s (%s): no se vuelve a leer, no entra nada.',
                                     to_char(a.importado_el at time zone 'America/New_York', 'YYYY-MM-DD HH24:MI'),
                                     coalesce(a.nombre, 'sin nombre')) end))
    from archivos_banco a
   where a.sha256 = p_sha and a.retirado_el is null
$$;
revoke execute on function public.fn_banco_ya_importado(text, text) from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------
-- fn_banco_importar_ofx(texto, cuenta, nombre) — lo que llama conta.js
-- con el archivo que Edgar sube (el texto entero, tal cual).
--   p_cuenta  opcional: la cuenta del plan ('1010') o los 4 últimos de una
--             tarjeta ('2013'). Sin ella, la dice el archivo (ACCTID) si la
--             tarjeta está dada de alta o si ya entró un archivo de esa
--             cuenta. La primera vez de Chase: p_cuenta = '1010'.
--   p_nombre  el nombre del archivo (para Edgar).
-- Devuelve { archivo, ya_estaba, cuenta, desde, hasta, saldo, saldo_al,
-- filas_leidas, filas_nuevas, filas_repetidas, duplicados_posibles,
-- antes_del_corte, en_cero, avisos, siguiente }. No casa ni postea nada:
-- después conta.js llama a fn_banco_casar_todo (así cada llamada cabe en
-- los 8 s de la API).
--   _rpc('fn_banco_importar_ofx', { p_texto: texto, p_cuenta: '1010', p_nombre: 'Chase_oct.qfx' })
-- ---------------------------------------------------------------------
create or replace function public.fn_banco_importar_ofx(p_texto text, p_cuenta text default null, p_nombre text default null)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_sha   text;
  v_ya    jsonb;
  v_leido jsonb;
  v_cta   text;
begin
  perform fn_banco_exigir_dueno();
  if fn_banco_limpio(p_texto) is null then
    raise exception using errcode = 'MX009', message = 'El archivo está vacío.';
  end if;
  v_sha := encode(sha256(convert_to(p_texto, 'UTF8')), 'hex');
  perform pg_advisory_xact_lock(820261001, hashtext('archivo:' || v_sha));
  v_ya := fn_banco_ya_importado(v_sha, fn_banco_cuenta_resolver(p_cuenta));
  if v_ya is not null then
    return v_ya;
  end if;
  v_leido := fn_banco_ofx_leer(p_texto);
  v_cta := fn_banco_cuenta_de(p_cuenta, v_leido->>'ultimos4', v_leido->>'tipo');
  perform pg_advisory_xact_lock(820261001, hashtext('cuenta:' || v_cta));
  -- (las filas con las que el banco BORRA otra —CORRECTACTION DELETE— no son
  -- movimientos: cuentan como fuera, y el importador quita el corregido)
  return fn_banco_importar_interno(v_cta, 'archivo', v_leido->>'formato', p_nombre, p_texto, v_sha, v_leido,
                                   coalesce(jsonb_array_length(v_leido->'borradas'), 0));
end $$;
revoke execute on function public.fn_banco_importar_ofx(text, text, text) from public, anon, authenticated, service_role;
grant  execute on function public.fn_banco_importar_ofx(text, text, text) to authenticated;

-- LAS FILAS de un lote (Plaid, CSV, a mano) como las lee el importador: la
-- fecha, el monto con el signo del banco (el de Plaid, volteado), el
-- tipo, el cheque, la descripción, la nota y el id; y las pendientes de
-- Plaid, contadas aparte (no entran nunca). Lo usan fn_banco_importar_filas
-- y fn_banco_verificar (que relee cada lote guardado, fila por fila).
create or replace function public.fn_banco_lote_filas(p_lote jsonb, p_origen text)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_f      jsonb;
  v_i      int := 0;
  v_fuera  int := 0;
  v_filas  jsonb[] := '{}';
  v_nf     int := 0;
  v_sobra  text;
  v_monto  numeric;
  v_fecha  date;
  v_fu     date;
  v_min    date;
  v_max    date;
  v_pend   boolean;
begin
  for v_f in select value from jsonb_array_elements(p_lote->'filas') loop
    v_i := v_i + 1;
    if jsonb_typeof(v_f) <> 'object' then
      raise exception using errcode = '22023', message = format('Fila %s: va como objeto JSON.', v_i);
    end if;
    select string_agg(k, ', ' order by k) into v_sobra
      from jsonb_object_keys(v_f) k
     where k not in ('id', 'fecha', 'fecha_transaccion', 'monto', 'plaid_monto', 'descripcion', 'memo', 'tipo', 'cheque', 'pendiente',
                     'moneda');
    if v_sobra is not null then
      raise exception using errcode = '22023', message = format('Fila %s: clave desconocida: %s.', v_i, v_sobra);
    end if;
    -- (Ronda 4: la moneda de la fila, si se dice —Plaid la da en
    -- iso_currency_code—: el libro va en dólares, como el CURDEF de un QFX)
    if upper(fn_banco_limpio(v_f->>'moneda')) is distinct from 'USD' and fn_banco_limpio(v_f->>'moneda') is not null then
      raise exception using errcode = 'MX009',
        message = format('Fila %s: está en %s, y el libro va en dólares (USD). Manda el monto en dólares.', v_i,
                         upper(fn_banco_limpio(v_f->>'moneda')));
    end if;
    begin
      v_pend := coalesce((v_f->>'pendiente')::boolean, false);
    exception when others then
      raise exception using errcode = '22023', message = format('Fila %s: pendiente es true o false.', v_i);
    end;
    if v_pend then
      v_fuera := v_fuera + 1;   -- lo pendiente no entra nunca
      continue;
    end if;
    if p_origen = 'plaid' then
      if v_f ? 'monto' or not v_f ? 'plaid_monto' then
        raise exception using errcode = '22023',
          message = format('Fila %s: de Plaid llega "plaid_monto", el de Plaid tal cual (positivo = sale dinero); la base lo '
                           'voltea al signo del banco. No "monto".', v_i);
      end if;
      if fn_banco_limpio(v_f->>'id') is null then
        raise exception using errcode = '22023', message = format('Fila %s: una fila de Plaid trae su id (transaction_id).', v_i);
      end if;
      -- (con coma de miles o sin ella, como lo teclea Edgar o lo copia de un
      -- statement: fn_banco_saldo_texto; vacío, lo dice fn_banco_monto)
      v_monto := -coalesce(fn_banco_saldo_texto(v_f->>'plaid_monto', format('Fila %s: plaid_monto', v_i)),
                           fn_banco_monto(v_f->>'plaid_monto', format('Fila %s: plaid_monto', v_i)));
    else
      if v_f ? 'plaid_monto' then
        raise exception using errcode = '22023', message = format('Fila %s: plaid_monto es solo de Plaid; aquí va "monto".', v_i);
      end if;
      v_monto := coalesce(fn_banco_saldo_texto(v_f->>'monto', format('Fila %s: monto', v_i)),
                          fn_banco_monto(v_f->>'monto', format('Fila %s: monto', v_i)));
    end if;
    v_fecha := fn_puente_fecha_texto(v_f->>'fecha', format('Fila %s: la fecha', v_i));
    v_fu := case when fn_banco_limpio(v_f->>'fecha_transaccion') is not null
                 then fn_puente_fecha_texto(v_f->>'fecha_transaccion', format('Fila %s: la fecha de la transacción', v_i)) end;
    v_min := least(v_min, v_fecha);
    v_max := greatest(v_max, v_fecha);
    v_nf := v_nf + 1;
    v_filas[v_nf] := jsonb_strip_nulls(jsonb_build_object(
      'n', v_i, 'tipo', fn_banco_limpio(v_f->>'tipo'), 'fecha', v_fecha, 'fecha_transaccion', v_fu, 'monto', v_monto::text,
      'id', fn_banco_limpio(v_f->>'id'), 'cheque', fn_banco_limpio(v_f->>'cheque'),
      'descripcion', fn_banco_limpio(v_f->>'descripcion'), 'memo', fn_banco_limpio(v_f->>'memo')));
  end loop;
  return jsonb_build_object('filas', to_jsonb(v_filas), 'fuera', v_fuera, 'desde', v_min, 'hasta', v_max);
end $$;
revoke execute on function public.fn_banco_lote_filas(jsonb, text) from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------
-- fn_banco_importar_filas(lote) — el mismo contrato, para filas ya leídas:
-- Plaid (su función de borde, cuando llegue), los lectores CSV de cada
-- banco (verde) o un movimiento escrito a mano. El lote entero se guarda
-- como el «archivo» (su texto y su sha256): el mismo lote otra vez no se
-- lee.
--   { "origen": "plaid" | "csv" | "mano",
--     "cuenta": "1010" (o los 4 últimos de una tarjeta), "ultimos4": "4392",
--     "nombre": "Plaid 2026-10-12", "saldo": "25000.00" (csv y mano) |
--     "plaid_saldo": "25000.00" (plaid), "saldo_al": "2026-10-12",
--     "desde": "2026-10-01", "hasta": "2026-10-12",
--     "filas": [ { "id": "…", "fecha": "2026-10-05", "fecha_transaccion": "2026-10-04",
--                  "monto": "-245.37"  (csv y mano: con el signo del banco),
--                  "plaid_monto": "245.37" (plaid: el de Plaid TAL CUAL, que va al
--                                           revés: positivo = sale dinero; lo voltea la base),
--                  "descripcion": "HOME DEPOT #6345", "memo": "…", "tipo": "DEBIT",
--                  "cheque": "1043", "pendiente": false }, … ] }
-- EL SIGNO DEL SALDO, como el de las filas: en un lote de csv o a mano,
-- "saldo" va con el signo del LIBRO, como el LEDGERBAL de un QFX (en un
-- banco, lo que hay; en una tarjeta, lo que se debe en NEGATIVO; un saldo
-- positivo en una tarjeta es a favor de la empresa, y se avisa). De
-- Plaid, "plaid_saldo": su balances.current TAL CUAL (en una tarjeta, lo
-- que se debe en positivo), y la base lo pasa al signo del libro (en una
-- tarjeta, lo voltea), como voltea plaid_monto. Antes el saldo de Plaid
-- entraba sin voltear: la Amex salía con su deuda como saldo A FAVOR,
-- «Cuadrar» con el saldo del lote daba el doble de la diferencia y con el
-- del statement escrito pedía motivo todos los meses. Un lote de Plaid con
-- "saldo" (sin decir de qué signo) no entra (22023).
-- Solo lo POSTEADO: una fila de Plaid con "pendiente": true no entra (se
-- cuenta en filas_fuera; cuando Plaid la postee, llega con su propio id).
-- Plaid lleva el id de cada fila; en csv o mano es opcional (sin él, la
-- llave determinista).
-- "cuenta" es la cuenta del plan ("1010") o los 4 últimos de una tarjeta;
-- los 4 últimos del número de la cuenta del banco van en "ultimos4" (la
-- cuenta del plan no es un número de cuenta: antes un lote con "cuenta":
-- "1010" guardaba 1010 como sus 4 últimos, y el primer archivo de otra
-- cuenta que acabara en 1010 caía solo en Chase).
-- "confirmo_cuenta": true — Edgar dice, a sabiendas, que "ultimos4" es
-- ahora un número de "cuenta" (el banco se lo cambió): el lote queda como
-- esa confirmación (puede ir sin filas), y los archivos de ese número
-- entran a esa cuenta (ver fn_banco_cuenta_de).
-- (Ronda 4) LO QUE PLAID QUITA: "quitadas": ["id de Plaid", …] (lo que su
-- /transactions/sync devuelve en «removed»). El movimiento con ese id, si
-- está pendiente, queda ignorado con el motivo «Plaid lo quitó» (con
-- rastro); si ya está casado, sigue casado y la bandeja y el control lo
-- dicen (des-casarlo lo deja ignorado). Y la misma transacción que Plaid
-- vuelve a mandar con otra fecha u otro monto («modified», el mismo id)
-- entra marcada «posible duplicado» de la que ya estaba (ver 3). Antes el
-- lote no podía decirlo: la quitada se quedaba viva y su reemplazo entraba
-- como otra.
-- (Ronda 4) EL SALDO VA CON SU FECHA: "saldo" o "plaid_saldo" sin
-- "saldo_al" no entra (22023), como el LEDGERBAL sin DTASOF de un QFX
-- (antes se guardaba sin fecha y nada lo usaba nunca). Y "moneda" (del
-- lote o de una fila), si se dice, es USD: otra moneda no entra (MX009).
-- ---------------------------------------------------------------------
create or replace function public.fn_banco_importar_filas(p_lote jsonb)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_origen text;
  v_sobra  text;
  v_leido  jsonb;
  v_fuera  int := 0;
  v_texto  text;
  v_u4     text;
  v_conf   boolean;
  v_sha    text;
  v_ya     jsonb;
  v_cta    text;
  v_min    date;
  v_max    date;
  v_saldo  numeric;
  v_avisos jsonb := '[]'::jsonb;
  v_registro boolean := false;
  v_res    jsonb;
  v_mid    uuid;
  v_nreh   int := 0;
begin
  perform fn_banco_exigir_dueno();
  if p_lote is null or jsonb_typeof(p_lote) <> 'object' then
    raise exception using errcode = '22023', message = 'El lote llega como un objeto JSON con sus filas.';
  end if;
  select string_agg(k, ', ' order by k) into v_sobra
    from jsonb_object_keys(p_lote) k
   where k not in ('origen', 'cuenta', 'ultimos4', 'nombre', 'saldo', 'plaid_saldo', 'saldo_al', 'desde', 'hasta', 'filas',
                   'confirmo_cuenta', 'quitadas', 'moneda');
  if v_sobra is not null then
    raise exception using errcode = '22023', message = format('Clave desconocida en el lote: %s.', v_sobra);
  end if;
  v_origen := lower(fn_banco_limpio(p_lote->>'origen'));
  if v_origen is null or v_origen not in ('plaid', 'csv', 'mano') then
    raise exception using errcode = '22023', message = 'El origen del lote es plaid, csv o mano.';
  end if;
  if jsonb_typeof(p_lote->'filas') is distinct from 'array' then
    raise exception using errcode = '22023', message = 'El lote trae sus filas (una lista).';
  end if;
  -- (Ronda 4) La moneda del lote, si se dice: dólares.
  if fn_banco_limpio(p_lote->>'moneda') is not null and upper(fn_banco_limpio(p_lote->>'moneda')) <> 'USD' then
    raise exception using errcode = 'MX009',
      message = format('El lote está en %s, y el libro va en dólares (USD).', upper(fn_banco_limpio(p_lote->>'moneda')));
  end if;
  -- (Ronda 4) Lo que Plaid quitó: una lista de sus ids (solo de Plaid).
  if p_lote ? 'quitadas' then
    if v_origen <> 'plaid' then
      raise exception using errcode = '22023',
        message = '"quitadas" es de Plaid (lo que su sincronización devuelve en «removed»): un lote de csv o a mano no quita nada '
                  '(lo que no es de la empresa se ignora con su motivo, fn_banco_ignorar).';
    end if;
    if jsonb_typeof(p_lote->'quitadas') is distinct from 'array'
       or exists (select 1 from jsonb_array_elements(p_lote->'quitadas') x
                   where jsonb_typeof(x) <> 'string' or fn_banco_limpio(x #>> '{}') is null) then
      raise exception using errcode = '22023', message = '"quitadas" es una lista de ids de Plaid (transaction_id), cada uno un texto.';
    end if;
  end if;
  -- (Ronda 4) El saldo, con su fecha: sin ella no sirve para conciliar.
  if (fn_banco_limpio(p_lote->>'saldo') is not null or fn_banco_limpio(p_lote->>'plaid_saldo') is not null)
     and fn_banco_limpio(p_lote->>'saldo_al') is null then
    raise exception using errcode = '22023',
      message = 'El saldo del lote va con su fecha ("saldo_al": "AAAA-MM-DD", el día de ese saldo): sin ella no se puede conciliar con '
                'él (un QFX sin la fecha de su saldo tampoco entra).';
  end if;
  v_texto := p_lote::text;
  v_sha := encode(sha256(convert_to(v_texto, 'UTF8')), 'hex');
  perform pg_advisory_xact_lock(820261001, hashtext('archivo:' || v_sha));
  v_ya := fn_banco_ya_importado(v_sha, fn_banco_cuenta_resolver(p_lote->>'cuenta'));
  if v_ya is not null then
    return v_ya;
  end if;
  begin
    v_conf := coalesce((p_lote->>'confirmo_cuenta')::boolean, false);
  exception when others then
    raise exception using errcode = '22023', message = 'confirmo_cuenta es true o false.';
  end;
  -- Los 4 últimos del número de la cuenta: "ultimos4", o "cuenta" cuando
  -- son 4 dígitos que NO son una cuenta del plan (los de una tarjeta).
  v_u4 := coalesce(fn_banco_limpio(p_lote->>'ultimos4'),
                   case when fn_banco_limpio(p_lote->>'cuenta') ~ '^[0-9]{4}$'
                         and not exists (select 1 from cuentas c where c.codigo = fn_banco_limpio(p_lote->>'cuenta'))
                        then fn_banco_limpio(p_lote->>'cuenta') end);
  if v_conf and (v_u4 is null or not exists (select 1 from cuentas c where c.codigo = fn_banco_limpio(p_lote->>'cuenta'))) then
    raise exception using errcode = '22023',
      message = 'Confirmar el número de una cuenta dice la cuenta del plan ("cuenta": "1010") y sus 4 últimos ("ultimos4").';
  end if;
  -- (Ronda 4c) EL NÚMERO DE UNA DEUDA DE LA EMPRESA (la línea de crédito
  -- 2510, un préstamo 25xx: fn_banco_es_deuda). No trae estado de cuenta a
  -- esta app, pero el banco lo nombra cuando el dinero va o viene de ella
  -- («ONLINE TRANSFER FROM ACCT ...8899»). Se da de alta con un lote VACÍO
  -- a su cuenta, confirmado (sin filas y sin saldo), como el de la reserva
  -- antes de su primer estado de cuenta, y EL CRITERIO lo reconoce como de
  -- la empresa (fn_banco_otro_lado: «propia», de tipo deuda). Un número que
  -- ya es de otra cuenta, de una tarjeta o de una cuenta personal dada de
  -- alta, no (MX004). Antes la bandeja lo aconsejaba y el lote daba MX004
  -- («no es una cuenta de banco ni una tarjeta»): la línea de crédito no se
  -- reconocía nunca.
  if v_conf and jsonb_array_length(p_lote->'filas') = 0 and fn_banco_limpio(p_lote->>'saldo') is null
     and fn_banco_limpio(p_lote->>'plaid_saldo') is null and not (p_lote ? 'quitadas')
     and fn_banco_es_deuda(fn_banco_limpio(p_lote->>'cuenta')) then
    v_cta := fn_banco_limpio(p_lote->>'cuenta');
    if v_u4 !~ '^[0-9]{4}$' then
      raise exception using errcode = '22023',
        message = format('Los 4 últimos del número de %s, como los dice el banco («ACCT ...8899» es "8899"); llegó «%s».', v_cta, v_u4);
    end if;
    if fn_banco_personal_de(v_u4) is not null then
      raise exception using errcode = 'MX004',
        message = format('····%s es tu cuenta personal (%s, dada de alta): no es de la empresa. Si de verdad es de %s, dala de baja como '
                         'personal antes (fn_banco_cuenta_personal(''%s'', null, false, ''el motivo'')).', v_u4,
                         fn_banco_personal_de(v_u4), v_cta, v_u4);
    end if;
    if coalesce(fn_banco_numero_de(v_u4), v_cta) <> v_cta
       or exists (select 1 from tarjetas t where t.ultimos4 = v_u4 and t.activa) then
      raise exception using errcode = 'MX004',
        message = format('····%s ya es de %s: un número es de una sola cuenta.', v_u4,
                         coalesce(fn_banco_numero_de(v_u4),
                                  (select t.cuenta from tarjetas t where t.ultimos4 = v_u4 and t.activa order by t.cuenta limit 1)));
    end if;
    v_registro := true;
  else
    v_cta := fn_banco_cuenta_de(p_lote->>'cuenta', v_u4, null, v_conf);
  end if;
  v_leido := fn_banco_lote_filas(p_lote, v_origen);
  v_fuera := (v_leido->>'fuera')::int;
  v_min := (v_leido->>'desde')::date;
  v_max := (v_leido->>'hasta')::date;
  -- El saldo, con el signo del libro (ver arriba): el de Plaid, volteado en
  -- una tarjeta; el de un lote a mano o en CSV, tal cual (con coma de miles
  -- o sin ella), y si una tarjeta llega en positivo, se avisa.
  if v_origen = 'plaid' then
    if p_lote ? 'saldo' then
      raise exception using errcode = '22023',
        message = 'Un lote de Plaid trae su saldo como lo da Plaid, en "plaid_saldo" (balances.current tal cual: en una tarjeta, lo '
                  'que se debe en positivo); la base lo pasa al signo del libro. No "saldo".';
    end if;
    if fn_banco_limpio(p_lote->>'plaid_saldo') is not null then
      v_saldo := coalesce(fn_banco_saldo_texto(p_lote->>'plaid_saldo', 'El saldo del lote (plaid_saldo)'),
                          fn_banco_monto(p_lote->>'plaid_saldo', 'El saldo del lote (plaid_saldo)'));
      if fn_banco_tipo_cuenta(v_cta) = 'tarjeta' then
        v_saldo := -v_saldo;
      end if;
    end if;
  else
    if p_lote ? 'plaid_saldo' then
      raise exception using errcode = '22023',
        message = 'plaid_saldo es solo de Plaid; aquí va "saldo", con el signo del libro (en una tarjeta, lo que se debe en negativo, '
                  'como el LEDGERBAL del QFX).';
    end if;
    if fn_banco_limpio(p_lote->>'saldo') is not null then
      v_saldo := coalesce(fn_banco_saldo_texto(p_lote->>'saldo', 'El saldo del lote'),
                          fn_banco_monto(p_lote->>'saldo', 'El saldo del lote'));
      if fn_banco_tipo_cuenta(v_cta) = 'tarjeta' and v_saldo > 0 then
        v_avisos := v_avisos || to_jsonb(format('El saldo de la tarjeta llegó en positivo (%s): con el signo del libro, lo que se debe va '
                                                'en negativo y positivo es un saldo A FAVOR de la empresa. Si %s es lo que se debe, el '
                                                'lote lleva "saldo": "-%s" (y se vuelve a subir).', v_saldo, v_saldo, v_saldo));
      end if;
    end if;
  end if;
  if v_conf then
    v_avisos := v_avisos || to_jsonb(format('Edgar confirmó que la cuenta ····%s es de %s.', v_u4, v_cta));
    -- (ronda 4d: abajo se rehacen las propuestas que nombran ese número, con
    -- el candado del casado, que va antes que el de la cuenta: el mismo
    -- orden que fn_banco_archivo_retirar)
    perform pg_advisory_xact_lock(820261001, hashtext('casar'));
  end if;
  perform pg_advisory_xact_lock(820261001, hashtext('cuenta:' || v_cta));
  v_res := fn_banco_importar_interno(v_cta, v_origen, v_origen, p_lote->>'nombre', v_texto, v_sha,
    jsonb_strip_nulls(jsonb_build_object(
      'ultimos4', v_u4,
      'desde', coalesce(case when fn_banco_limpio(p_lote->>'desde') is not null
                             then fn_puente_fecha_texto(p_lote->>'desde', 'desde') end, v_min),
      'hasta', coalesce(case when fn_banco_limpio(p_lote->>'hasta') is not null
                             then fn_puente_fecha_texto(p_lote->>'hasta', 'hasta') end, v_max),
      'saldo', v_saldo::text,
      'saldo_al', case when fn_banco_limpio(p_lote->>'saldo_al') is not null
                       then fn_puente_fecha_texto(p_lote->>'saldo_al', 'saldo_al') end,
      'filas', v_leido->'filas',
      -- (lo que Plaid quitó: el importador lo quita, ver 3)
      'borradas', (select jsonb_agg(jsonb_build_object('corrige', fn_banco_limpio(x #>> '{}')) order by o)
                     from jsonb_array_elements(case when jsonb_typeof(p_lote->'quitadas') = 'array' then p_lote->'quitadas'
                                                    else '[]'::jsonb end) with ordinality as q(x, o)),
      'avisos', case when jsonb_array_length(v_avisos) > 0 then v_avisos end)),
    v_fuera, v_conf);
  -- (ronda 4c: el número de una deuda no se «casa» por su cuenta: lo que lo
  -- nombra está en los bancos, y su propuesta se rehace en el «Casar» de
  -- todo)
  if v_registro then
    v_res := v_res || jsonb_build_object('deuda', v_cta, 'siguiente', 'select fn_banco_casar_todo();');
  end if;
  -- (Ronda 4d) EL NÚMERO RECIÉN DADO DE ALTA: las propuestas de lo pendiente
  -- de OTRAS cuentas que lo nombra (en su descripción o su nota) se rehacen
  -- ya, como al dar de alta una cuenta personal (fn_banco_cuenta_personal):
  -- antes la bandeja seguía enseñando hasta el siguiente «Casar» los botones
  -- de cuando ese número no se conocía (y pulsados fallaban, o lo dejaban
  -- como otra cosa) (L01). Lo de esta cuenta lo casa su «Casar», como
  -- siempre.
  if v_conf and v_u4 ~ '^[0-9]{4}$' then
    for v_mid in select x.id from movimientos_banco x
                  where x.estado = 'pendiente' and x.fecha >= fn_puente_corte() and x.cuenta <> v_cta
                    and (x.desc_norm ~ ('(^| )X*' || v_u4 || '( |$)')
                         or fn_banco_norm(x.memo) ~ ('(^| )X*' || v_u4 || '( |$)'))
                  order by x.fecha, x.id loop
      perform fn_banco_casar_interno(null, null, v_mid, true);
      v_nreh := v_nreh + 1;
    end loop;
    if v_nreh > 0 then
      v_res := v_res || jsonb_build_object('rehechas', v_nreh,
                                           'aviso_rehechas', format('Rehecha la propuesta de %s movimiento(s) pendiente(s) de otras '
                                                                    'cuentas que nombran ····%s.', v_nreh, v_u4));
    end if;
  end if;
  return v_res;
end $$;
revoke execute on function public.fn_banco_importar_filas(jsonb) from public, anon, authenticated, service_role;
grant  execute on function public.fn_banco_importar_filas(jsonb) to authenticated;

-- ---------------------------------------------------------------------
-- fn_banco_archivo_retirar(archivo, motivo) — (ronda 4) el archivo que
-- entró a la cuenta EQUIVOCADA: el primer QFX de Chase subido a la reserva
-- (1030), que entraba sin aviso y no tenía vuelta (el mismo archivo a 1010
-- decía «ya entró… no entra nada», una descarga nueva daba MX004 por «la
-- cuenta de sus estados de cuenta», la comisión de R7 no se podía quitar y
-- la reserva se quedaba con el saldo de Chase). Solo desde el SQL Editor,
-- con su motivo:
--   select fn_banco_archivo_retirar('<archivo>', 'era el QFX de Chase: lo subí a 1030 por error');
-- No borra ni cambia lo que dijo el banco: cada movimiento del archivo se
-- des-casa SIN volver a casar (lo que su casado posteó se reversa; una
-- transferencia, por el lado que la posteó: su otro lado vuelve a la
-- bandeja) y queda ignorado con el motivo; el archivo queda retirado
-- (quién, cuándo, por qué) y deja de contar para su cuenta: su saldo, su
-- número (····4392 ya no es de 1030) y su sha256 (se sube otra vez a la
-- cuenta buena, y entra). No se retira dentro de una conciliación
-- confirmada (se reabre antes), ni con un cobro o una devolución casados
-- con sus movimientos (son papeles de c3 a esa cuenta: se des-casan y se
-- anulan antes, y se dice cuáles).
-- ---------------------------------------------------------------------
create or replace function public.fn_banco_archivo_retirar(p_archivo uuid, p_motivo text)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  a        archivos_banco;
  v_motivo text := fn_banco_limpio(p_motivo);
  v_conc   conciliaciones;
  v_txt    text;
  r        record;
  v_n      int := 0;
  v_desc   int := 0;
  v_rev    text[] := '{}';
  v_res    jsonb;
  v_dueno  uuid;
begin
  perform fn_banco_exigir_dueno();
  if coalesce(length(v_motivo), 0) < 3 then
    raise exception using errcode = '22023', message = 'Retirar un archivo del banco dice por qué (motivo): queda escrito.';
  end if;
  perform pg_advisory_xact_lock(820261001, hashtext('casar'));
  select * into a from archivos_banco where id = p_archivo for update;
  if not found then
    raise exception using errcode = '22023', message = 'No existe ese archivo del banco.';
  end if;
  if a.retirado_el is not null then
    raise exception using errcode = 'MX008',
      message = format('Ese archivo ya está retirado (el %s: %s).', a.retirado_el::date, a.retirado_motivo);
  end if;
  perform pg_advisory_xact_lock(820261001, hashtext('cuenta:' || a.cuenta));
  -- Dentro de una conciliación confirmada de su cuenta, no.
  select c.* into v_conc
    from conciliaciones c
   where c.cuenta = a.cuenta and c.estado = 'confirmada' and c.tipo = 'normal'
     and exists (select 1 from movimientos_banco m
                  where m.archivo_id = a.id and m.fecha <= c.fecha_corte and m.estado <> 'ignorado')
   order by c.fecha_corte desc
   limit 1;
  if found then
    raise exception using errcode = 'MX008',
      message = format('La conciliación de %s al %s está confirmada con movimientos de este archivo: reábrela antes (de la última hacia '
                       'atrás, fn_conciliacion_reabrir, con su motivo) y vuelve a retirarlo.', v_conc.cuenta, v_conc.fecha_corte);
  end if;
  -- Un cobro o una devolución (papeles de c3) casados con sus movimientos:
  -- se des-casan y se anulan antes (están en esa cuenta del libro).
  select string_agg(format('%s del %s por %s (%s %s)', m.descripcion, m.fecha, m.monto, m.casado_clase, m.casado_ref), '; '
                    order by m.fecha)
    into v_txt
    from movimientos_banco m
   where m.archivo_id = a.id and m.estado in ('casado', 'en_transito') and m.casado_clase in ('cobro', 'devolucion');
  if v_txt is not null then
    raise exception using errcode = 'MX008',
      message = format('Antes de retirarlo: estos movimientos están casados con un cobro o una devolución en %s: %s. Des-cásalos '
                       '(fn_banco_descasar, con su motivo) y anula ese papel (fn_cobro_anular; la devolución, con su cobro), y '
                       'vuelve a retirarlo.', a.cuenta, v_txt);
  end if;
  for r in select m.* from movimientos_banco m where m.archivo_id = a.id order by m.fecha, m.fila loop
    if r.estado in ('casado', 'en_transito') then
      -- (una transferencia que posteó el OTRO lado: se deshace por él, y
      -- el asiento se reversa entero)
      v_dueno := r.id;
      if r.casado_clase = 'transferencia' then
        select bc.movimiento_id into v_dueno
          from banco_casados bc
         where bc.asiento_id = r.asiento_id and bc.posteado and bc.deshecho_el is null
         limit 1;
        v_dueno := coalesce(v_dueno, r.id);
      end if;
      v_res := fn_banco_descasar_interno(v_dueno, 'Retirado (el archivo entró a la cuenta equivocada): ' || v_motivo);
      v_desc := v_desc + 1;
      if v_res->>'reverso' is not null then
        v_rev := v_rev || (v_res->>'reverso');
      end if;
      -- (si se deshizo por el otro lado y este quedó casado con algo más)
      if exists (select 1 from movimientos_banco x where x.id = r.id and x.estado in ('casado', 'en_transito')) then
        v_res := fn_banco_descasar_interno(r.id, 'Retirado (el archivo entró a la cuenta equivocada): ' || v_motivo);
        if v_res->>'reverso' is not null then
          v_rev := v_rev || (v_res->>'reverso');
        end if;
      end if;
    end if;
    perform fn_banco_marca('movimiento:' || r.id);
    update movimientos_banco
       set estado = 'ignorado', propuesta = null,
           estado_motivo = format('Retirado: el archivo «%s» entró a %s por error (%s).', coalesce(a.nombre, a.id::text), a.cuenta,
                                  v_motivo)
     where id = r.id;
    perform fn_banco_marca(null);
    v_n := v_n + 1;
  end loop;
  perform fn_banco_marca('retirar:' || a.id);
  update archivos_banco set retirado_motivo = v_motivo where id = a.id;
  perform fn_banco_marca(null);
  return jsonb_strip_nulls(jsonb_build_object(
    'archivo', a.id, 'cuenta', a.cuenta, 'nombre', a.nombre, 'retirado', true, 'movimientos', v_n, 'descasados', v_desc,
    'reversos', case when cardinality(v_rev) > 0 then to_jsonb(v_rev) end, 'motivo', v_motivo,
    'siguiente', 'Súbelo a su cuenta: fn_banco_importar_ofx(texto, ''<la cuenta buena>'', nombre). Y recalcula la conciliación '
                 'abierta de ' || a.cuenta || ' si la hay (fn_conciliar).'));
end $$;
revoke execute on function public.fn_banco_archivo_retirar(uuid, text) from public, anon, authenticated, service_role;
-- =====================================================================
-- 4 · EL CASADO: cada movimiento con lo que lo explica en el libro.
-- =====================================================================
-- PRIMERO CASAR, DESPUÉS CLASIFICAR (f05, aporte 10): el gasto que ya
-- entró por su ticket (c3) se CASA con el cargo del banco; clasificarlo
-- otra vez lo metería dos veces. Una línea del banco jamás se contabiliza
-- dos veces: un movimiento tiene un casado vivo, y una línea del libro
-- casa con un movimiento vivo (índices únicos).
-- Lo AUTOMÁTICO es solo el cruce exacto y las reglas fijas; todo lo demás
-- propone y espera a Edgar. Determinista: con el mismo libro y los mismos
-- movimientos, el mismo resultado (un empate no se desempata a ciegas: se
-- propone). En este orden:
--   R0  lo de antes del corte y lo que vale 0: ignorado al importar.
--   R-  un papel que YA nombra al movimiento (el cobro o la devolución que
--       Edgar registró con su movimiento_id) casa con su asiento.
--   R1  cargo de tarjeta o débito ↔ recibo ya contabilizado por c3 con esa
--       tarjeta (la línea de su asiento en esa cuenta, por el mismo
--       monto), con la fecha del ticket dentro de su VENTANA
--       (fn_banco_ventana: de 3 días antes de la compra —DTUSER, si el
--       banco la trae; si no, 7 antes del día del banco— a 3 después; un
--       cheque, hasta 60 días antes si el papel dice su número): cruce
--       exacto. También un ticket repartido entre obras (la misma foto en
--       dos recibos que suman el cargo). Y cualquier línea del libro que ya
--       esté (un asiento a mano, la nómina, la otra mitad de una
--       transferencia, una cuota): el cruce exacto con el libro. Automático
--       solo si es MUTUO: el movimiento tiene una sola línea candidata y
--       esa línea un solo movimiento. La línea de un devengo (un asiento
--       reversible: el libro lo reversa solo el día 1) no explica nada.
--       Un cargo ya CLASIFICADO cuyo ticket llega después no se deja
--       pasar callado: la bandeja lo dice («llego_su_ticket»), el control y
--       la conciliación también, y Edgar cambia la clasificación por el
--       ticket (fn_banco_casar_con) o dice que es otra compra.
--   R2  depósito ↔ cobro vigente sin movimiento (su línea en el banco,
--       mismo monto, en su ventana): casa y escribe cobros.movimiento_id
--       (lo que c3 deja: de nulo a su valor). También dos o tres cobros sin
--       movimiento que lo suman al centavo (los cheques anotados uno por
--       factura y depositados juntos), si la combinación es única y mutua.
--       Un depósito sin cobro PROPONE las facturas abiertas que lo explican
--       (una, o dos que suman) y espera a fn_banco_cobrar. Un Zelle de
--       Edgar propone aporte (3100) o préstamo del accionista (2900). Un
--       depósito NUNCA va a ingreso (a 4900, solo con su motivo escrito).
--   R3  pago de tarjeta y transferencias entre cuentas propias: el mismo
--       dinero en los dos estados de cuenta, con signo contrario, en su
--       DIRECCIÓN (sale de un banco; el lado que entra, del día en que sale
--       a 10 días después) y con el descriptor en la descripción del banco
--       (NAME) del lado que sale: UN asiento (Dr 2100-x / Cr 1010; Dr 1030
--       / Cr 1010) con la fecha del primero, y los dos casados con él. Si
--       solo llegó un lado, se propone y Edgar lo confirma
--       (fn_banco_transferencia): se postea con su contrapartida, y el otro
--       lado, cuando llegue, casa con ESE asiento (R1). Nunca dos.
--   R4  pago a proveedor (por su nombre o sus alias de c3, o un cheque
--       por lo que se le debe): se propone aplicarlo a lo que se le debe en
--       2010 (primero lo que traía QuickBooks en la apertura, después sus
--       papeles, lo más viejo primero) y espera a fn_banco_pagar_proveedor.
--       Nunca a 5100. Una compra con la débito en su mostrador (nada dice
--       pago y no cuadra con lo que se le debe) es un cargo sin ticket; el
--       pago queda como otra opción.
--   R5  retiro de cajero: pregunta «¿caja chica (1050) o para ti (3200)?».
--   R6  débito de nómina (Gusto): no se clasifica a mano y lo dice; se casa
--       desde la página de la nómina (c15), con lo que su nómina dejó por
--       pagar (hasta el 13-nov-2026: «espera al journal de f11»). Una
--       devolución de Gusto (un depósito que dice nómina y que nada más
--       explica), igual. La del proveedor anterior, con fn_banco_nomina.
--   R7  intereses del banco → 4910 y cargos del banco o de la tarjeta →
--       6130: reglas FIJAS (automáticas) solo si el tipo del banco (INT;
--       FEE o SRVCHG), el signo y el descriptor dicen lo mismo; si solo
--       uno lo dice, se propone. (14-dic-2026, C-F36: la comisión de
--       QuickBooks Payments, «TRAN FEE» de Intuit, se PROPONE a esa misma
--       cuenta; nunca sola.)
--   R8  cuota de un préstamo (su descriptor): propone la partición y espera
--       a fn_prestamo_cuota (el statement del prestamista manda).
--   R9  cheque devuelto o reverso: propone la devolución del cobro
--       (fn_banco_devolver, que llama a fn_cobro_devolver con el
--       movimiento).
--   R10 lo demás, a la bandeja con su propuesta y su motivo; Edgar lo
--       resuelve con fn_banco_clasificar (o fn_banco_ignorar). Un cargo sin
--       ticket propone la obra con visita ese día (eventos), si es una.
-- Los candados, en el orden de la app: el del casado (uno para todo el
-- banco: dos casados a la vez se esperan), la fila del movimiento, los de
-- c3 si registra un cobro, periodos y la cadena (los toma el libro al
-- postear). Ninguno de la app espera al del casado.
-- ---------------------------------------------------------------------

-- EL ASIENTO de un papel del banco (un movimiento, una cuota, un mes de
-- prepagados), por el camino de los puentes: su fecha con la regla del
-- documento tardío de c3 (fn_puente_fecha: con su mes cerrado, el primer
-- día del mes abierto; de un ejercicio anterior, como su ajuste), y si ese
-- papel ya tuvo un asiento reversado, el nuevo dice a cuál sustituye (c2).
create or replace function public.fn_banco_asiento(p_origen_tabla text, p_origen_id text, p_fecha date, p_descripcion text,
                                                   p_lineas jsonb, p_procedencia jsonb)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_fecha jsonb := fn_puente_fecha(p_fecha);
  v_sust  uuid  := fn_puente_sustituible(p_origen_tabla, p_origen_id);
  v_res   jsonb;
begin
  perform 1 from periodos for share;
  v_res := fn_postear_interno(
    jsonb_build_object('camino', 'puente', 'fecha', v_fecha->>'fecha', 'descripcion', left(p_descripcion, 500),
                       'lineas', p_lineas, 'origen_tabla', p_origen_tabla, 'origen_id', p_origen_id,
                       'procedencia', coalesce(p_procedencia, '{}'::jsonb)
                                      || jsonb_build_object('fecha_documento', p_fecha)
                                      || case when v_fecha ? 'nota'
                                              then jsonb_build_object('tardio', v_fecha->>'nota') else '{}'::jsonb end
                                      || case when v_sust is not null
                                              then jsonb_build_object('sustituye', (select a.numero from asientos a where a.id = v_sust))
                                              else '{}'::jsonb end)
    || case when v_fecha->>'tipo' = 'ajuste_cpa'
            then jsonb_build_object('tipo', 'ajuste_cpa', 'afecta_periodo', v_fecha->>'afecta_periodo', 'motivo', v_fecha->>'nota')
            else '{}'::jsonb end
    || case when v_sust is not null then jsonb_build_object('sustituye_a', v_sust) else '{}'::jsonb end);
  return v_res || jsonb_strip_nulls(jsonb_build_object('tardio', v_fecha->>'nota'));
end $$;
revoke execute on function public.fn_banco_asiento(text, text, date, text, jsonb, jsonb) from public, anon, authenticated, service_role;

-- (Ronda 4) EL ASIENTO CON LAS LÍNEAS QUE ESCRIBIÓ EDGAR (fn_banco_clasificar,
-- fn_banco_nomina). La línea 1 del asiento es la del banco y las de Edgar
-- van detrás: lo que c2 rechaza al postear —la obra que falta o que no
-- existe, el cost code, la cuenta inactiva o de grupo: «Línea N: …»— se
-- dice con el número de Edgar (N − 1), y lo de la línea 1, como «la línea
-- del banco». Antes Edgar mandaba una sola línea y el error le hablaba de
-- la «Línea 2». (Lo demás sale tal cual, con su código.)
create or replace function public.fn_banco_asiento_edgar(p_origen_tabla text, p_origen_id text, p_fecha date, p_descripcion text,
                                                         p_lineas jsonb, p_procedencia jsonb)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_estado text;
  v_msg    text;
  v_det    text;
  v_hint   text;
  v_n      int;
begin
  return fn_banco_asiento(p_origen_tabla, p_origen_id, p_fecha, p_descripcion, p_lineas, p_procedencia);
exception when others then
  get stacked diagnostics v_estado = returned_sqlstate, v_msg = message_text, v_det = pg_exception_detail,
                          v_hint = pg_exception_hint;
  v_n := substring(v_msg from '^Línea ([0-9]{1,6}):')::int;
  if v_n = 1 then
    v_msg := regexp_replace(v_msg, '^Línea 1:', format('La línea del banco (%s):', p_lineas->0->>'cuenta'));
  elsif v_n > 1 then
    v_msg := regexp_replace(v_msg, '^Línea [0-9]{1,6}:', format('Línea %s:', v_n - 1));
  end if;
  v_det := nullif(v_det, '');
  v_hint := nullif(v_hint, '');
  if v_det is null and v_hint is null then
    raise exception using errcode = v_estado, message = v_msg;
  elsif v_hint is null then
    raise exception using errcode = v_estado, message = v_msg, detail = v_det;
  elsif v_det is null then
    raise exception using errcode = v_estado, message = v_msg, hint = v_hint;
  else
    raise exception using errcode = v_estado, message = v_msg, detail = v_det, hint = v_hint;
  end if;
end $$;
revoke execute on function public.fn_banco_asiento_edgar(text, text, date, text, jsonb, jsonb)
  from public, anon, authenticated, service_role;

-- Lo que un asiento guarda del movimiento que lo originó (su procedencia).
create or replace function public.fn_banco_proc(m public.movimientos_banco, p_funcion text, p_regla text)
returns jsonb
language sql
stable
set search_path = public, pg_temp
as $$
  select jsonb_strip_nulls(jsonb_build_object(
           'funcion', p_funcion, 'regla', p_regla,
           'movimiento', jsonb_build_object('id', m.id, 'cuenta', m.cuenta, 'fecha', m.fecha, 'monto', m.monto,
                                            'descripcion', m.descripcion, 'memo', m.memo, 'tipo', m.tipo_banco,
                                            'cheque', m.cheque, 'id_externo', m.id_externo, 'origen', m.origen,
                                            'archivo', m.archivo_id)))
$$;
revoke execute on function public.fn_banco_proc(public.movimientos_banco, text, text) from public, anon, authenticated, service_role;

-- La clase de un casado con una línea que ya estaba, por el papel de su
-- asiento.
create or replace function public.fn_banco_clase_de(p_asiento uuid)
returns text
language sql
stable
set search_path = public, pg_temp
as $$
  select case a.origen_tabla
           when 'recibos' then 'recibo'
           when 'cobros' then 'cobro'
           when 'cobros_devoluciones' then 'devolucion'
           when 'prestamo_cuotas' then 'cuota_prestamo'
           when 'movimientos_banco' then case when a.procedencia->>'regla' like 'R3%' then 'transferencia' else 'asiento' end
           else 'asiento' end
    from asientos a where a.id = p_asiento
$$;
revoke execute on function public.fn_banco_clase_de(uuid) from public, anon, authenticated, service_role;

-- La transferencia: sus movimientos casados quedan «en tránsito» mientras
-- alguna línea del asiento en una cuenta propia (el otro estado de cuenta)
-- no tiene todavía su movimiento; con todas casadas, «casado».
create or replace function public.fn_banco_transferencia_estado(p_asiento uuid)
returns void
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_todas boolean;
  r       record;
begin
  select not exists (select 1 from asiento_lineas l
                      where l.asiento_id = p_asiento and fn_banco_es_propia(l.cuenta)
                        and not exists (select 1 from banco_casado_lineas cl
                                         where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente))
    into v_todas;
  for r in select m.id, m.estado from movimientos_banco m
            join banco_casados c on c.id = m.casado_id and c.deshecho_el is null
           where c.asiento_id = p_asiento and m.estado in ('casado', 'en_transito') loop
    if r.estado <> (case when v_todas then 'casado' else 'en_transito' end) then
      perform fn_banco_marca('movimiento:' || r.id);
      update movimientos_banco set estado = case when v_todas then 'casado' else 'en_transito' end where id = r.id;
      perform fn_banco_marca(null);
    end if;
  end loop;
end $$;
revoke execute on function public.fn_banco_transferencia_estado(uuid) from public, anon, authenticated, service_role;

-- UNA PARTIDA DE LA APERTURA, AL DÍA: lo que ya llegó de ella (los
-- movimientos casados con ella, vivos) contra su monto. Completa, dice con
-- qué movimiento terminó de llegar (el último); a medias o sin nada, nada
-- (y la conciliación la sigue enseñando por lo que falta). La llaman casar
-- y des-casar: una partida que el banco trae en dos (el depósito del 30-sep
-- en dos depósitos móviles) casa con los dos.
create or replace function public.fn_banco_apertura_resolver(p_partida uuid)
returns void
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_pa   conciliacion_partidas;
  v_suma numeric;
  v_ult  uuid;
begin
  select * into v_pa from conciliacion_partidas where id = p_partida;
  if not found then
    return;
  end if;
  select coalesce(sum(m.monto), 0), (array_agg(m.id order by m.fecha desc, m.importado_el desc, m.fila desc))[1]
    into v_suma, v_ult
    from banco_casados bc
    join movimientos_banco m on m.id = bc.movimiento_id
   where bc.clase = 'apertura' and bc.deshecho_el is null and bc.referencia = p_partida::text;
  perform fn_banco_marca('resolver:' || p_partida);
  if v_suma = v_pa.monto then
    update conciliacion_partidas
       set resuelta_por_movimiento = v_ult, resuelta_en = case when resuelta_por_movimiento = v_ult then resuelta_en end
     where id = p_partida and resuelta_por_movimiento is distinct from v_ult;
  else
    update conciliacion_partidas set resuelta_por_movimiento = null, resuelta_en = null
     where id = p_partida and (resuelta_por_movimiento is not null or resuelta_en is not null);
  end if;
  perform fn_banco_marca(null);
end $$;
revoke execute on function public.fn_banco_apertura_resolver(uuid) from public, anon, authenticated, service_role;

-- ¿Puede casar este lado de una transferencia con el asiento que ya está?
-- Un asiento para los dos lados lleva UNA fecha; si este lado llegó ANTES
-- que la fecha del asiento, casar lo rehace con la fecha de este lado (ver
-- fn_banco_transferencia_rehacer): el asiento se mueve hacia atrás y el
-- otro lado se suelta y se vuelve a casar. Dentro de una conciliación
-- CONFIRMADA de cualquiera de las dos cuentas (su corte en la fecha nueva o
-- después) eso la cambia por detrás: su saldo en libros deja de ser el que
-- se confirmó, o un movimiento suyo se casa otra vez. Antes el motor lo
-- hacía solo al importar el otro estado de cuenta (el pago de la Amex del
-- 2-nov en Chase, con octubre ya confirmado, y la Amex que lo acredita el
-- 30-oct: Chase al 31-oct pasaba de 48,200.37 a 44,788.19 en libros sin
-- reabrirla). Devuelve cuál conciliación lo impide (y qué hacer), o nulo.
create or replace function public.fn_banco_transferencia_bloqueo(p_mov uuid, p_asiento uuid)
returns text
language sql
stable
set search_path = public, pg_temp
as $$
  select format('la conciliación de %s al %s está confirmada y casar este lado (del %s) mueve el asiento de la transferencia (%s, '
                'del %s) a esa fecha, dentro de ella: reábrela (fn_conciliacion_reabrir, con su motivo), casa este lado y vuelve '
                'a conciliarla', cc.cuenta, cc.fecha_corte, m.fecha, a.numero, a.fecha_contable)
    from movimientos_banco m
    join asientos a on a.id = p_asiento
    join lateral (select c.cuenta, c.fecha_corte
                    from conciliaciones c
                   where c.estado = 'confirmada' and c.fecha_corte >= m.fecha
                     and c.cuenta in (select l.cuenta from asiento_lineas l where l.asiento_id = p_asiento)
                   order by c.fecha_corte, c.cuenta limit 1) cc on true
   where m.id = p_mov and m.fecha < a.fecha_contable
$$;
revoke execute on function public.fn_banco_transferencia_bloqueo(uuid, uuid) from public, anon, authenticated, service_role;

-- EL CORTE DEL ESTADO DE CUENTA de una cuenta entre dos fechas (el
-- primero), o nulo. Lo que se sabe, en este orden: una conciliación suya
-- con su corte ahí (abierta o confirmada); el día en que corta esa
-- cuenta, el de su última conciliación (fin de mes si fue un fin de mes:
-- la Gold el 22, Chase el 31); y si todavía no tiene ninguna (el primer
-- mes): un banco, fin de mes (Chase y la reserva se concilian a fin de
-- mes); una tarjeta, un archivo suyo que termina ahí (su «hasta» o la
-- fecha de su saldo: el estado de cuenta exportado acaba ese día). Una
-- tarjeta sin conciliaciones ni archivo que corte ahí no se supone: si
-- cortara ahí, su conciliación lo dice y dice qué reabrir
-- (fn_conciliacion_items).
-- (Ronda 4, ver fn_banco_tr_fecha.)
create or replace function public.fn_banco_corte_entre(p_cuenta text, p_desde date, p_hasta date)
returns date
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_uc   date;
  v_tipo text := fn_banco_tipo_cuenta(p_cuenta);
  v_d    date;
begin
  if p_desde is null or p_hasta is null or p_hasta < p_desde then
    return null;
  end if;
  select min(c.fecha_corte) into v_d
    from conciliaciones c
   where c.cuenta = p_cuenta and c.tipo = 'normal' and c.fecha_corte between p_desde and p_hasta;
  if v_d is not null then
    return v_d;
  end if;
  select c.fecha_corte into v_uc
    from conciliaciones c where c.cuenta = p_cuenta and c.tipo = 'normal'
   order by c.fecha_corte desc limit 1;
  if v_uc is null and v_tipo is distinct from 'banco' then
    select min(x.d) into v_d
      from (select a.hasta as d from archivos_banco a
             where a.cuenta = p_cuenta and a.hasta between p_desde and p_hasta and a.retirado_el is null
            union all
            select a.saldo_al from archivos_banco a
             where a.cuenta = p_cuenta and a.saldo is not null and a.saldo_al between p_desde and p_hasta and a.retirado_el is null) x;
    return v_d;
  end if;
  -- (el día de corte: el de la última, o fin de mes)
  select min(g.d::date) into v_d
    from generate_series(p_desde, least(p_hasta, p_desde + 400), interval '1 day') as g(d)
   where case when v_uc is null or v_uc = (date_trunc('month', v_uc) + interval '1 month - 1 day')::date
              then g.d::date = (date_trunc('month', g.d) + interval '1 month - 1 day')::date
              else extract(day from g.d) = extract(day from v_uc)
                   or (extract(day from v_uc) > extract(day from (date_trunc('month', g.d) + interval '1 month - 1 day'))
                       and g.d::date = (date_trunc('month', g.d) + interval '1 month - 1 day')::date) end;
  return v_d;
end $$;
revoke execute on function public.fn_banco_corte_entre(text, date, date) from public, anon, authenticated, service_role;

-- LA FECHA DE UN ASIENTO NUEVO ENTRE DOS CUENTAS PROPIAS: la transferencia
-- que pone R3 con sus dos lados, fn_banco_casar_con con {"movimiento"}, o
-- fn_banco_transferencia con el lado que llegó (p_f2 nulo: el otro no ha
-- llegado). p_monto1: el del primer lado (el otro lleva el contrario). Un
-- asiento para los dos lados lleva UNA fecha: la del primer lado (una
-- línea del libro no va después de su movimiento). Pero NUNCA dentro de
-- una conciliación CONFIRMADA de cualquiera de sus dos cuentas: la
-- cambiaría por detrás (su saldo en libros dejaría de ser el que se
-- confirmó). Antes R3 y el botón «Desde 1010» ponían el pago de fin de mes
-- de la Amex (abonado el 30-oct, cobrado por Chase el 2-nov) el 30-oct,
-- dentro del Chase al 31-oct ya confirmado: el cuadre 54 en rojo, y a
-- reabrirlo cada mes. Si la fecha del primero cae dentro de una
-- confirmada, va la del día siguiente a su corte: el estado de cuenta
-- confirmado no traía ese dinero, así que el banco lo movió después. Pero
-- SOLO si eso no deja partido el otro lado: si el estado de cuenta de la
-- otra cuenta corta en medio (fn_banco_corte_entre: la Blue que corta el
-- 31-oct y abona el pago ese día; la reserva que lo acredita el 2-nov con
-- Chase al 31-oct), su movimiento quedaría dentro de su corte y su línea
-- fuera, y esa conciliación cuadraría en 0.00 sin poder confirmarse nunca
-- (ronda 4: decía «cásalos o clasifícalos» de un movimiento ya casado, y
-- nada decía qué reabrir). Entonces no se postea: {"bloqueo"} dice qué
-- conciliación reabrir, y que el dinero va en ella como cargo en
-- circulación (o depósito en tránsito), que es lo correcto. Si un lado es
-- de una cuenta cuya conciliación confirmada ya lo cubre (entró después
-- de confirmarla), tampoco: {"bloqueo": qué reabrir}. Devuelve {"fecha",
-- "nota", "por"} («por»: la conciliación que movió la fecha, para que la
-- conciliación del otro lado sepa qué decir si cortó ahí sin saberse).
drop function if exists public.fn_banco_tr_fecha(date, text, date, text);
create or replace function public.fn_banco_tr_fecha(p_f1 date, p_c1 text, p_f2 date, p_c2 text, p_monto1 numeric)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_own   conciliaciones;
  v_conf  conciliaciones;
  v_fmin  date := least(p_f1, coalesce(p_f2, p_f1));
  v_f     date;
  v_cc    text;
  v_ck    date;
  v_lista text;
  v_nconf int;
  v_monto numeric;
begin
  -- Un lado dentro de SU conciliación confirmada: no se toca sin reabrirla.
  select c.* into v_own
    from conciliaciones c
   where c.estado = 'confirmada'
     and ((c.cuenta = p_c1 and c.fecha_corte >= p_f1) or (p_f2 is not null and c.cuenta = p_c2 and c.fecha_corte >= p_f2))
   order by c.fecha_corte, c.cuenta
   limit 1;
  if found then
    return jsonb_build_object('bloqueo',
      format('la conciliación de %s al %s está confirmada y el movimiento de esa cuenta que esta transferencia casa cae dentro de '
             'ella (entró después de confirmarla): reábrela (fn_conciliacion_reabrir, con su motivo), casa la transferencia y '
             'vuelve a conciliarla', v_own.cuenta, v_own.fecha_corte),
      'reabrir', jsonb_build_object('cuenta', v_own.cuenta, 'fecha_corte', v_own.fecha_corte));
  end if;
  -- La última confirmada de cualquiera de las dos cuentas.
  select c.* into v_conf
    from conciliaciones c
   where c.estado = 'confirmada' and c.cuenta in (p_c1, coalesce(p_c2, p_c1))
   order by c.fecha_corte desc, c.cuenta
   limit 1;
  v_f := greatest(v_fmin, coalesce(v_conf.fecha_corte + 1, v_fmin));
  if v_f > v_fmin then
    -- ¿Algún lado que ya está en el banco quedaría partido (su movimiento
    -- dentro del corte de su estado de cuenta y su línea después)?
    select x.c, fn_banco_corte_entre(x.c, x.f, v_f - 1) into v_cc, v_ck
      from (values (1, p_c1, p_f1), (2, p_c2, p_f2)) as x(n, c, f)
     where x.f is not null and x.f < v_f and fn_banco_corte_entre(x.c, x.f, v_f - 1) is not null
     order by x.n
     limit 1;
    if v_ck is not null then
      select count(*), string_agg(format('la del %s', c.fecha_corte), ', ' order by c.fecha_corte desc)
        into v_nconf, v_lista
        from conciliaciones c
       where c.cuenta = v_conf.cuenta and c.estado = 'confirmada' and c.fecha_corte >= v_fmin;
      v_monto := case when v_conf.cuenta = p_c1 then p_monto1 else -p_monto1 end;
      return jsonb_build_object('bloqueo',
        format('es del %s y no puede ir después: el estado de cuenta de %s corta el %s y ya la trae (fechada más tarde, esa '
               'conciliación cuadraría sin poder confirmarse nunca), y el %s cae dentro de la conciliación confirmada de %s al %s. '
               '%s y vuelve a casarla: va en ella como %s (el banco de %s la movió después de su corte) y se confirma otra vez',
               v_fmin, v_cc, v_ck, v_fmin, v_conf.cuenta, v_conf.fecha_corte,
               case when v_nconf > 1
                    then format('Reabre las de %s, de la última hacia atrás (%s; fn_conciliacion_reabrir, con su motivo),',
                                v_conf.cuenta, v_lista)
                    else format('Reabre la de %s al %s (fn_conciliacion_reabrir, con su motivo)', v_conf.cuenta, v_conf.fecha_corte) end,
               case when v_monto < 0 then 'cargo en circulación' when v_monto > 0 then 'depósito en tránsito'
                    else 'partida en tránsito' end, v_conf.cuenta),
        'reabrir', jsonb_build_object('cuenta', v_conf.cuenta, 'fecha_corte', v_conf.fecha_corte));
    end if;
  end if;
  return jsonb_strip_nulls(jsonb_build_object(
    'fecha', v_f,
    'nota', case when v_f <> v_fmin
                 then format('Fechada el %s y no el %s: con esa fecha su línea caería dentro de la conciliación confirmada de %s al %s '
                             '(que no traía este dinero: el banco lo movió después).', v_f, v_fmin, v_conf.cuenta, v_conf.fecha_corte) end,
    'por', case when v_f <> v_fmin then jsonb_build_object('cuenta', v_conf.cuenta, 'fecha_corte', v_conf.fecha_corte) end));
end $$;
revoke execute on function public.fn_banco_tr_fecha(date, text, date, text, numeric) from public, anon, authenticated, service_role;

-- CASAR: el movimiento con sus líneas del libro (p_lineas: [{asiento_id,
-- orden}]; vacía en la clase apertura). Las líneas tienen que ser de la
-- cuenta del movimiento, de un asiento vivo, libres, y sumar su monto al
-- centavo. Escribe el casado, sus líneas y el estado del movimiento; en un
-- cobro, su movimiento_id; en una partida de la apertura, con qué
-- movimiento llegó.
create or replace function public.fn_banco_casar_lineas(p_mov uuid, p_clase text, p_ref text, p_asiento uuid, p_lineas jsonb,
                                                        p_regla text, p_auto boolean, p_posteado boolean,
                                                        p_motivo text default null)
returns uuid
language plpgsql
set search_path = public, pg_temp
as $$
declare
  m       movimientos_banco;
  v_id    uuid := gen_random_uuid();
  v_n     int;
  v_suma  numeric;
  v_mal   text;
  v_c     banco_casados;
begin
  select * into m from movimientos_banco where id = p_mov for update;
  if not found then
    raise exception using errcode = '22023', message = 'No existe ese movimiento del banco.';
  end if;
  -- (La única excepción a «solo lo pendiente»: un movimiento de ANTES del
  -- corte, ignorado al entrar, que es una partida en tránsito de la
  -- conciliación de apertura: el statement de la tarjeta cortó antes del
  -- 30-sep y lo de entre su corte y el 30 llega fechado en septiembre. Casa
  -- con su partida, sin tocar el libro; ver fn_banco_apertura_previas.)
  if m.estado <> 'pendiente'
     and not (m.estado = 'ignorado' and p_clase = 'apertura' and m.fecha < fn_puente_corte() and m.duplicado is null
              and m.monto <> 0 and m.casado_id is null) then
    raise exception using errcode = 'MX008',
      message = format('El movimiento del %s por %s ya está %s: no se casa dos veces.', m.fecha, m.monto, m.estado);
  end if;
  if m.posible_duplicado_de is not null and m.duplicado is null then
    raise exception using errcode = 'MX008',
      message = 'Ese movimiento puede ser el mismo que otro que ya entró: primero di si lo es (fn_banco_duplicado).';
  end if;
  if p_clase <> 'apertura' then
    if jsonb_typeof(p_lineas) is distinct from 'array' or jsonb_array_length(p_lineas) = 0 then
      raise exception using errcode = '22023', message = 'Un casado dice con qué líneas del libro (asiento_id y orden).';
    end if;
    select count(*), coalesce(sum(l.monto), 0),
           string_agg(case when l.asiento_id is null then format('la línea %s/%s no existe', x.asiento_id, x.orden)
                           when l.cuenta <> m.cuenta then format('la línea %s de %s es de %s, no de %s', x.orden, a.numero, l.cuenta,
                                                                 m.cuenta)
                           when a.camino in ('reverso', 'reverso_automatico')
                                or exists (select 1 from asientos r where r.reversa_a = a.id and r.camino = 'reverso')
                             then format('%s está reversado (o es un reverso)', a.numero)
                           when a.reversible
                                or exists (select 1 from asientos r where r.reversa_a = a.id and r.camino = 'reverso_automatico')
                             then format('%s es un devengo que el libro reversa solo el día 1 (reversible): no explica un '
                                         'movimiento del banco', a.numero)
                           when exists (select 1 from banco_casado_lineas cl
                                         where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente)
                             then format('la línea %s de %s ya casa con otro movimiento', x.orden, a.numero) end, '; ')
      into v_n, v_suma, v_mal
      from jsonb_to_recordset(p_lineas) as x(asiento_id uuid, orden int)
      left join asiento_lineas l on l.asiento_id = x.asiento_id and l.orden = x.orden
      left join asientos a on a.id = l.asiento_id;
    if v_mal is not null then
      raise exception using errcode = 'MX008', message = format('No se casa: %s.', v_mal);
    end if;
    if v_suma <> m.monto then
      raise exception using errcode = 'MX008',
        message = format('No se casa: las líneas del libro suman %s y el movimiento es de %s (al centavo).', v_suma, m.monto);
    end if;
  end if;
  perform fn_banco_marca('casar:' || p_mov);
  -- (ronda 4d: con lo que decía el banco del otro lado al casarlo, salvo en
  -- lo que nunca lo nombra: un ticket, una regla fija, una devolución)
  insert into banco_casados (id, movimiento_id, clase, referencia, asiento_id, posteado, regla, automatico, motivo, otro_lado)
  values (v_id, p_mov, p_clase, p_ref, p_asiento, p_posteado, p_regla, p_auto, fn_banco_limpio(p_motivo),
          case when p_clase not in ('recibo', 'regla', 'devolucion') then fn_banco_otro_lado(m) end)
  returning * into v_c;
  if p_clase <> 'apertura' then
    insert into banco_casado_lineas (casado_id, asiento_id, orden, cuenta, monto)
    select v_id, x.asiento_id, x.orden, m.cuenta, 0
      from jsonb_to_recordset(p_lineas) as x(asiento_id uuid, orden int);
  end if;
  perform fn_banco_marca('movimiento:' || p_mov);
  update movimientos_banco
     set estado = 'casado', estado_motivo = null, propuesta = null, casado_id = v_id, casado_clase = p_clase,
         casado_ref = p_ref, asiento_id = p_asiento, casado_regla = p_regla, casado_auto = p_auto,
         casado_por = v_c.casado_por, casado_el = v_c.casado_el
   where id = p_mov;
  perform fn_banco_marca(null);
  if p_clase = 'cobro' then
    -- (c3 deja casar un cobro con su movimiento: de nulo a su valor.)
    update cobros set movimiento_id = p_mov::text where id = p_ref::uuid and movimiento_id is null;
  elsif p_clase = 'cuota_prestamo' then
    -- (Ronda 5) La cuota registrada antes que el banco (con el statement)
    -- toma su cargo; la que entró con él (fn_prestamo_cuota) ya lo tiene.
    perform fn_banco_marca('cuota:' || p_ref);
    update prestamo_cuotas set movimiento_id = p_mov
     where id = (case when p_ref ~ '^[0-9a-fA-F-]{36}$' then p_ref::uuid end) and movimiento_id is null and anulada_el is null;
    perform fn_banco_marca(null);
  elsif p_clase = 'apertura' then
    perform fn_banco_apertura_resolver(p_ref::uuid);
  elsif p_clase = 'transferencia' then
    perform fn_banco_transferencia_estado(p_asiento);
  end if;
  return v_id;
end $$;
revoke execute on function public.fn_banco_casar_lineas(uuid, text, text, uuid, jsonb, text, boolean, boolean, text)
  from public, anon, authenticated, service_role;

-- Las líneas LIBRES del libro en una cuenta (vivas, sin movimiento, desde
-- el corte, sin la apertura ni sus ajustes: la apertura se concilia con
-- sus partidas a mano), con la fecha de su papel (la del ticket: un
-- documento tardío se postea el día 1 del mes abierto, pero se compra el
-- día que dice el ticket). Ni la línea de un DEVENGO (un asiento
-- reversible, que el libro reversa solo el día 1 del mes siguiente): no
-- explica un movimiento del banco, y antes el cruce exacto casaba con él
-- un depósito de verdad que así no entraba nunca al libro.
--   tr, tr_otra  la línea es de una transferencia que puso el banco (R3:
--                un lado confirmado) y la otra cuenta propia de ese asiento
--                (su otro lado casa con esta línea, en su dirección);
--   texto        la descripción del asiento y la de la línea (el número de
--                un cheque escrito a mano: «cheque 1045»).
-- (La forma cambia en esta versión: la anterior se quita.)
-- Con EXECUTE: cada llamada se planea con SUS cuentas. Una cuenta con dos
-- líneas se busca por sus índices y todas las del banco de una pasada;
-- como consulta fija, el plan era siempre el de «todas las cuentas» (leer
-- el libro entero): 30 ms por llamada con un año de libro, aunque la
-- cuenta tuviera dos líneas, y el casado la llama varias veces por ronda.
drop function if exists public.fn_banco_lineas_libres(text[], date);
create or replace function public.fn_banco_lineas_libres(p_cuentas text[], p_desde date)
returns table (asiento_id uuid, orden int, cuenta text, monto numeric, numero text, origen_tabla text, origen_id text,
               fecha date, fdoc date, procedencia jsonb, tr boolean, tr_otra text, texto text)
language plpgsql
stable
set search_path = public, pg_temp
as $f$
begin
  return query execute $q$
  select l.asiento_id, l.orden, l.cuenta, l.monto, a.numero, a.origen_tabla, a.origen_id, a.fecha_contable,
         coalesce(case when a.procedencia->>'fecha_documento' ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
                       then (a.procedencia->>'fecha_documento')::date end, a.fecha_contable),
         a.procedencia,
         coalesce(a.origen_tabla = 'movimientos_banco' and a.procedencia->>'regla' like 'R3%', false),
         case when a.origen_tabla = 'movimientos_banco' and a.procedencia->>'regla' like 'R3%'
              then (select o.cuenta from asiento_lineas o where o.asiento_id = l.asiento_id and o.orden <> l.orden
                     order by o.orden limit 1) end,
         concat_ws(' ', a.descripcion, l.memo)
    from asiento_lineas l
    join asientos a on a.id = l.asiento_id
   where l.cuenta = any ($1)
     and a.fecha_contable >= (select greatest($2, fn_puente_corte()))
     and a.camino not in ('reverso', 'reverso_automatico')
     and a.tipo <> 'apertura'
     and not a.reversible
     and not (a.tipo = 'ajuste_cpa' and a.afecta_periodo in (select p.periodo from periodos p where p.tipo = 'apertura'))
     and not exists (select 1 from asientos r where r.reversa_a = a.id and r.camino in ('reverso', 'reverso_automatico'))
     and not exists (select 1 from banco_casado_lineas cl where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente)
  $q$ using p_cuentas, p_desde;
end $f$;
revoke execute on function public.fn_banco_lineas_libres(text[], date) from public, anon, authenticated, service_role;

-- LAS PARTIDAS DE LA APERTURA QUE EL BANCO TRAJO ANTES DEL CORTE. El
-- statement de una tarjeta no corta el 30-sep (la Gold, el 22): QuickBooks
-- la concilia al statement del 22 y deja «sin conciliar» lo de después
-- (el Shell del 24), que es justo lo que la conciliación de apertura pide
-- escribir como partida en tránsito. Pero el banco lo trae en el statement
-- siguiente CON SU FECHA (el 25-sep), antes del corte: entra ignorado
-- («está en QuickBooks») y la partida no casaba nunca: la conciliación de
-- octubre quedaba con libros = banco y una diferencia igual a la partida,
-- sin confirmarse, y todos los caminos daban la vuelta (casarla decía «ya
-- está ignorado», des-casarlo «es de antes del corte»). Ahora, en una
-- TARJETA, el movimiento ignorado de antes del corte por lo mismo que una
-- partida sin llegar (su cheque, si los dos lo dicen), fechado desde 3
-- días antes de la partida, casa SOLO con ella si es el único y ella la
-- única (sin tocar el libro: ya está en el saldo de la apertura). En un
-- banco (su statement corta a fin de mes: lo de septiembre ya estaba en
-- él) no se supone: lo dice la conciliación («falta», con la llamada) y lo
-- casa Edgar (fn_banco_casar_con con {"partida_apertura"}). Lo llama el
-- motor al empezar, aunque no haya nada pendiente.
create or replace function public.fn_banco_apertura_previas(p_cuenta text)
returns int
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_corte date := fn_puente_corte();
  v_n     int := 0;
  r       record;
begin
  if not exists (select 1 from conciliacion_partidas pa join conciliaciones c on c.id = pa.conciliacion_id
                  where c.tipo = 'apertura' and c.estado = 'confirmada' and pa.lado = 'libro' and pa.asiento_id is null
                    and pa.resuelta_por_movimiento is null and (p_cuenta is null or c.cuenta = p_cuenta)) then
    return 0;
  end if;
  for r in
    with ap as (
      select pa.id as partida, c.cuenta, pa.monto, pa.fecha, nullif(ltrim(pa.cheque, '0'), '') as cheque
        from conciliacion_partidas pa
        join conciliaciones c on c.id = pa.conciliacion_id
       where c.tipo = 'apertura' and c.estado = 'confirmada' and pa.lado = 'libro' and pa.asiento_id is null and pa.clase <> 'error'
         and pa.resuelta_por_movimiento is null and (p_cuenta is null or c.cuenta = p_cuenta)
         and fn_banco_tipo_cuenta(c.cuenta) = 'tarjeta'
         and not exists (select 1 from banco_casados bc
                          where bc.clase = 'apertura' and bc.deshecho_el is null and bc.referencia = pa.id::text)),
    mv as (
      select m.id, m.cuenta, m.monto, coalesce(m.fecha_transaccion, m.fecha) as fc, fn_banco_cheque_num(m.cheque, m.descripcion) as cheque
        from movimientos_banco m
       where m.estado = 'ignorado' and m.fecha < v_corte and m.monto <> 0 and m.duplicado is null and m.casado_id is null
         and m.cuenta in (select ap.cuenta from ap)
         -- (los de un archivo retirado no son de esta cuenta: ronda 4)
         and not exists (select 1 from archivos_banco a where a.id = m.archivo_id and a.retirado_el is not null)
         -- (lo que Edgar des-casó de una partida no vuelve a casar solo)
         and not exists (select 1 from banco_casados bc
                          where bc.movimiento_id = m.id and bc.deshecho_el is not null and bc.clase = 'apertura')),
    par as (
      select mv.id as mov, ap.partida
        from mv join ap on ap.cuenta = mv.cuenta and ap.monto = mv.monto
       where mv.fc >= ap.fecha - 3 and (ap.cheque is null or mv.cheque is null or ap.cheque = mv.cheque)),
    pc as (select par.*, count(*) over (partition by par.mov) as nm, count(*) over (partition by par.partida) as np from par)
    select pc.mov, pc.partida from pc where pc.nm = 1 and pc.np = 1
  loop
    perform fn_banco_casar_lineas(r.mov, 'apertura', r.partida::text, null, '[]'::jsonb,
                                  'Apertura: la partida en tránsito del 30-sep que el banco trajo antes del corte (el statement de la '
                                  'tarjeta cortó antes del 30-sep)', true, false);
    v_n := v_n + 1;
  end loop;
  return v_n;
end $$;
revoke execute on function public.fn_banco_apertura_previas(text) from public, anon, authenticated, service_role;

-- Los movimientos que pueden casar (el «pool»): pendientes, desde el corte,
-- de esas cuentas, sin un «posible duplicado» por resolver; con su fecha
-- de la compra (DTUSER, si vino), su descripción (NAME, normalizada: los
-- descriptores de las transferencias y del pago de una tarjeta se buscan
-- AHÍ) y el texto con la nota (NAME y MEMO: las demás propuestas).
-- (Por qué solo NAME: el MEMO de un Zelle lo escribe quien manda el
-- dinero, y un cliente que pone «thank you» en la nota convertía su pago
-- en una «transferencia desde la Amex».)
-- cheque: el número del cheque (CHECKNUM o, si el banco no lo manda, el de
-- NAME: «CHECK 1043»; fn_banco_cheque_num, escrita aquí para no llamarla
-- fila por fila).
-- (Ronda 4b: en plpgsql, la misma consulta —ver fn_banco_caja—: el motor la
-- llama varias veces por ronda en cada «Casar», y en «language sql» se
-- volvía a leer y a planear cada vez. El corte se lee una vez por llamada,
-- en una expresión simple, en vez de en una subconsulta.)
drop function if exists public.fn_banco_pool(text[]);
create or replace function public.fn_banco_pool(p_cuentas text[])
returns table (id uuid, cuenta text, fecha date, ftx date, monto numeric, tipo_banco text, cheque text, dn text, dtxt text)
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_corte date := fn_puente_corte();
begin
  return query
  select m.id, m.cuenta, m.fecha, m.fecha_transaccion, m.monto, m.tipo_banco,
         coalesce(nullif(ltrim(m.cheque, '0'), ''),
                  substring(regexp_replace(m.desc_norm, '(^| )(TO|FROM) (CHK|CK) ', ' ', 'g') from '(?:^| )(?:CHECK|CHK|CHEQUE|CK)(?: NO)? ?#? ?0*([1-9][0-9]{0,9})(?: |$)')),
         m.desc_norm,
         case when m.memo is null then m.desc_norm else btrim(m.desc_norm || ' ' || fn_banco_norm(m.memo)) end
    from movimientos_banco m
   where m.estado = 'pendiente' and m.fecha >= v_corte and m.cuenta = any (p_cuentas)
     and (m.posible_duplicado_de is null or m.duplicado = 'no_es_el_mismo');
end $$;
revoke execute on function public.fn_banco_pool(text[]) from public, anon, authenticated, service_role;

-- LA VENTANA en que una línea del libro es el mismo dinero que un
-- movimiento del banco (una sola regla para el casado, la propuesta y las
-- guardas). Devuelve 'fuerte' (casa sola si es la única, y mutua), 'debil'
-- (se propone y frena clasificar, pero no casa sola) o nulo (no es él).
--   · lo de siempre (un ticket, un cobro, una cuota, un asiento a mano):
--     la fecha del papel entre 3 días antes de la COMPRA (DTUSER, si el
--     banco la trae; si no, 7 antes del día del banco: la tarjeta postea
--     días después de un viernes o de un festivo) y 3 días después del día
--     del banco. Antes eran ±3 días del día del banco a secas, y un ticket
--     del viernes que la Amex posteaba el martes salía «sin ticket» y se
--     dejaba clasificar: el gasto entraba dos veces;
--   · un CHEQUE: además, hasta 60 días antes (un cheque tarda en
--     cobrarse): fuerte si el papel dice su número («cheque 1045»), débil
--     si no;
--   · el otro lado de una TRANSFERENCIA ya posteada, en su dirección: el
--     lado que entra, del día del que sale a 10 días después (un ACH a otro
--     banco tarda 3 a 5 días hábiles); en una tarjeta, desde 7 días antes
--     (la Amex acredita el pago el día que se hace y Chase lo cobra de 1 a
--     3 días HÁBILES después: pagada un viernes, o antes de un lunes
--     festivo, el cargo llega el martes o el miércoles, a +4 o +5). El lado
--     que sale, al revés. Antes eran ±3 días, y después 3 en la tarjeta: el
--     pago de la Amex de un viernes que Chase cobraba el martes no casaba,
--     la bandeja decía «el otro lado todavía no llegó», ofrecía otra
--     transferencia y el mismo dinero entraba dos veces.
--     (Ronda 4d) Un CHEQUE (con su número) nunca es el otro lado de una
--     transferencia: es el pago a un tercero. Antes el cheque 1234 de Chase
--     por lo mismo que el pase que esperaba en la reserva casaba solo como
--     «la otra mitad», y clasificarlo como lo que era no se podía.
create or replace function public.fn_banco_ventana(p_fecha date, p_ftx date, p_cheque text, p_fdoc date, p_monto numeric,
                                                   p_tr boolean, p_tipo text, p_tr_otra_tipo text, p_texto text)
returns text
language sql
immutable
set search_path = public, pg_temp
as $$
  select case
           when p_tr and p_cheque ~ '^[0-9]+$' and ltrim(p_cheque, '0') <> '' then null
           when p_tr then
             case when p_monto > 0
                  then case when p_fecha between p_fdoc - (case when p_tipo = 'tarjeta' then 7 else 0 end) and p_fdoc + 10
                            then 'fuerte' end
                  else case when p_fecha between p_fdoc - 10 and p_fdoc + (case when p_tr_otra_tipo = 'tarjeta' then 7 else 0 end)
                            then 'fuerte' end end
           -- (least() no da nulo si un lado lo es: sin DTUSER, 7 días antes)
           when p_fdoc between (case when p_ftx is not null then least(p_ftx, p_fecha) - 3 else p_fecha - 7 end) and p_fecha + 3
             then 'fuerte'
           when p_cheque ~ '^[0-9]+$' and ltrim(p_cheque, '0') <> '' and p_fdoc between p_fecha - 60 and p_fecha + 3 then
             case when coalesce(p_texto, '') ~* ('(^|[^0-9])0*' || ltrim(p_cheque, '0') || '([^0-9]|$)') then 'fuerte' else 'debil' end
         end
$$;
revoke execute on function public.fn_banco_ventana(date, date, text, date, numeric, boolean, text, text, text)
  from public, anon, authenticated, service_role;
-- SANAR los casados cuyo papel se rehízo. Si c3 rehace un papel ya casado
-- con el banco (el ticket se corrigió con ✎: su puente reversa el asiento y
-- pone el que lo sustituye), el casado apuntaba a una línea reversada: se
-- mueve, con rastro, a la línea del asiento que la sustituye (la misma
-- cuenta y el mismo monto); si el papel ya no la tiene (se anuló, cambió
-- el monto o la tarjeta), el casado se deshace y el movimiento vuelve a la
-- bandeja con el porqué. Solo los que NO posteó el banco (los suyos solo
-- se reversan des-casando). Lo corren el casado y la conciliación antes
-- de mirar nada. Un casado con la línea de un devengo (un asiento
-- reversible, que el libro reversa solo el día 1) también se deshace: no
-- explica el movimiento.
-- DENTRO DE UNA CONCILIACIÓN CONFIRMADA no se toca (la misma regla que
-- fn_banco_descasar: se reabre antes): antes se des-casaba, el cargo de un
-- mes cerrado y conciliado volvía a la bandeja, y el control de la app
-- seguía en verde. Se queda casado, y el control («un movimiento, un
-- casado») lo dice en rojo con qué conciliación reabrir.
-- LOS ANEXOS de un casado: los asientos que puso el banco JUNTO a un papel
-- que no es suyo (la comisión de un cobro con tarjeta, fn_banco_cobrar).
-- Si el casado se deshace (des-casar, o su cobro se anuló), se reversan
-- con él: sin su cobro la comisión no se explica, y su línea del banco
-- quedaría suelta para casar con otra cosa. Devuelve cuántos.
create or replace function public.fn_banco_anexos_reversar(p_casado uuid, p_motivo text)
returns int
language plpgsql
set search_path = public, pg_temp
as $$
declare
  a   record;
  v_n int := 0;
begin
  for a in select distinct x.id
             from banco_casado_lineas bl
             join asientos x on x.id = bl.asiento_id
            where bl.casado_id = p_casado and x.origen_tabla = 'movimientos_banco' and x.procedencia ? 'anexo'
              and not exists (select 1 from asientos r where r.reversa_a = x.id and r.camino in ('reverso', 'reverso_automatico'))
  loop
    perform fn_reversar_interno(a.id, p_motivo, 'reverso', jsonb_build_object('funcion', 'fn_banco_descasar', 'anexo', true));
    v_n := v_n + 1;
  end loop;
  return v_n;
end $$;
revoke execute on function public.fn_banco_anexos_reversar(uuid, text) from public, anon, authenticated, service_role;

create or replace function public.fn_banco_sanar()
returns int
language plpgsql
set search_path = public, pg_temp
as $$
declare
  c      record;
  v_sust uuid;
  v_lin  jsonb;
  v_suma numeric;
  v_n    int := 0;
  v_num  text;
  v_viva jsonb;
  v_sviv numeric;
begin
  for c in
    select bc.*, m.cuenta, m.monto, a.numero as numero_viejo
      from banco_casados bc
      join movimientos_banco m on m.id = bc.movimiento_id and m.casado_id = bc.id
      join asientos a on a.id = bc.asiento_id
     where bc.deshecho_el is null and not bc.posteado and bc.asiento_id is not null
       and exists (select 1 from banco_casado_lineas bl
                    where bl.casado_id = bc.id and bl.vigente
                      and exists (select 1 from asientos r
                                   where r.reversa_a = bl.asiento_id and r.camino in ('reverso', 'reverso_automatico')))
       and not exists (select 1 from conciliaciones cc
                        where cc.cuenta = m.cuenta and cc.estado = 'confirmada' and cc.fecha_corte >= m.fecha)
  loop
    -- El que lo sustituye (vivo), si lo hay.
    select s.id, s.numero into v_sust, v_num
      from asientos s
     where s.sustituye_a = c.asiento_id
       and not exists (select 1 from asientos r where r.reversa_a = s.id and r.camino = 'reverso');
    v_lin := null;
    if v_sust is not null then
      select jsonb_agg(jsonb_build_object('asiento_id', l.asiento_id, 'orden', l.orden) order by l.orden), sum(l.monto)
        into v_lin, v_suma
        from asiento_lineas l
       where l.asiento_id = v_sust and l.cuenta = c.cuenta
         and not exists (select 1 from banco_casado_lineas cl where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente);
      -- (con las líneas del casado que siguen vivas: la comisión que puso el
      -- banco junto al cobro sigue con él)
      select jsonb_agg(jsonb_build_object('asiento_id', bl.asiento_id, 'orden', bl.orden) order by bl.asiento_id, bl.orden),
             sum(l.monto)
        into v_viva, v_sviv
        from banco_casado_lineas bl
        join asiento_lineas l on l.asiento_id = bl.asiento_id and l.orden = bl.orden
       where bl.casado_id = c.id and bl.vigente and bl.asiento_id <> c.asiento_id
         and not exists (select 1 from asientos r where r.reversa_a = bl.asiento_id and r.camino in ('reverso', 'reverso_automatico'));
      if v_viva is not null then
        v_lin := v_lin || v_viva;
        v_suma := v_suma + v_sviv;
      end if;
      if v_suma is distinct from c.monto then
        v_lin := null;
      end if;
    end if;
    perform fn_banco_marca('descasar:' || c.movimiento_id);
    update banco_casados
       set deshecho_motivo = case when v_lin is not null
                                  then format('Su papel se rehízo: %s se reversó y lo sustituye %s (se vuelve a casar con él).',
                                              c.numero_viejo, v_num)
                                  else format('Su papel se reversó (%s) y ya no tiene una línea en %s por %s: vuelve a la bandeja.',
                                              c.numero_viejo, c.cuenta, c.monto) end
     where id = c.id;
    update banco_casado_lineas set vigente = false where casado_id = c.id and vigente;
    perform fn_banco_marca('movimiento:' || c.movimiento_id);
    update movimientos_banco
       set estado = 'pendiente', estado_motivo = null, propuesta = null, casado_id = null, casado_clase = null, casado_ref = null,
           asiento_id = null, casado_regla = null, casado_auto = null, casado_por = null, casado_el = null
     where id = c.movimiento_id;
    perform fn_banco_marca(null);
    if c.clase = 'cobro' and v_lin is null then
      perform set_config('mx_puente.escribe', 'cobros_descasar:' || c.referencia, true);
      update cobros set movimiento_id = null where id = c.referencia::uuid and movimiento_id = c.movimiento_id::text;
      perform set_config('mx_puente.escribe', '', true);
    end if;
    if v_lin is null then
      perform fn_banco_anexos_reversar(c.id, format('Su papel se reversó (%s): la comisión se va con él.', c.numero_viejo));
    end if;
    if v_lin is not null then
      perform fn_banco_casar_lineas(c.movimiento_id, c.clase, c.referencia, v_sust, v_lin,
                                    c.regla || ' · su papel se rehízo (' || v_num || ')', c.automatico, false, c.motivo);
    end if;
    v_n := v_n + 1;
  end loop;
  -- (C-F47) EL CARGO REGISTRADO CON UNOS GASTOS Y CASADO ADEMÁS CON LA LÍNEA DE OTROS QUE YA ESTABAN EN EL LIBRO. Si el asiento de uno de
  -- esos se rehízo por el mismo monto (se corrigió su obra o su categoría), casa con el nuevo; si no (su total cambió, se anuló), se
  -- deshace lo que puso, como «Deshacer», y el cargo vuelve a la Bandeja
  for c in
    select bc.*, m.cuenta, m.monto,
           (select jsonb_agg(jsonb_build_object('asiento_id', q.asiento_id, 'orden', q.orden)) filter (where q.asiento_id is not null)
              from banco_casado_lineas bl
              join asientos a on a.id = bl.asiento_id
              join asiento_lineas l0 on l0.asiento_id = bl.asiento_id and l0.orden = bl.orden
              left join lateral (select l.asiento_id, l.orden
                                   from asientos s join asiento_lineas l on l.asiento_id = s.id and l.cuenta = m.cuenta and l.monto = l0.monto
                                  where (s.id = a.id or a.id <> bc.asiento_id and s.origen_tabla = a.origen_tabla and s.origen_id = a.origen_id)
                                    and s.camino not in ('reverso', 'reverso_automatico')
                                    and not exists (select 1 from asientos r where r.reversa_a = s.id and r.camino in ('reverso', 'reverso_automatico'))
                                    and not exists (select 1 from banco_casado_lineas cl
                                                     where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente and cl.casado_id <> bc.id)
                                  order by (s.id = a.id) desc, l.orden limit 1) q on true
             where bl.casado_id = bc.id and bl.vigente) as nuevas,
           (select count(*) from banco_casado_lineas bl where bl.casado_id = bc.id and bl.vigente) as n_lin
      from banco_casados bc
      join movimientos_banco m on m.id = bc.movimiento_id and m.casado_id = bc.id
     where bc.deshecho_el is null and bc.posteado and bc.clase = 'clasificado'
       and exists (select 1 from banco_casado_lineas bl
                    where bl.casado_id = bc.id and bl.vigente and bl.asiento_id <> bc.asiento_id
                      and exists (select 1 from asientos r where r.reversa_a = bl.asiento_id and r.camino in ('reverso', 'reverso_automatico')))
       and not exists (select 1 from conciliaciones cc
                        where cc.cuenta = m.cuenta and cc.estado = 'confirmada' and cc.fecha_corte >= m.fecha)
  loop
    if jsonb_array_length(coalesce(c.nuevas, '[]'::jsonb)) = c.n_lin then
      perform fn_banco_marca('descasar:' || c.movimiento_id);
      update banco_casados set deshecho_motivo = 'Uno de sus recibos se rehízo en el libro: se vuelve a casar con el nuevo.' where id = c.id;
      update banco_casado_lineas set vigente = false where casado_id = c.id and vigente;
      perform fn_banco_marca('movimiento:' || c.movimiento_id);
      update movimientos_banco
         set estado = 'pendiente', estado_motivo = null, propuesta = null, casado_id = null, casado_clase = null, casado_ref = null,
             asiento_id = null, casado_regla = null, casado_auto = null, casado_por = null, casado_el = null
       where id = c.movimiento_id;
      perform fn_banco_marca(null);
      perform fn_banco_casar_lineas(c.movimiento_id, c.clase, c.referencia, c.asiento_id, c.nuevas,
                                    c.regla || ' · uno de sus recibos se rehízo', c.automatico, true, c.motivo);
    else
      perform fn_banco_descasar_interno(c.movimiento_id, 'Uno de los recibos que lo sumaban cambió o se anuló: ya no suman este cargo.');
    end if;
    v_n := v_n + 1;
  end loop;
  return v_n;
end $$;
revoke execute on function public.fn_banco_sanar() from public, anon, authenticated, service_role;
-- REHACER una transferencia con otra fecha. Un solo asiento para los dos
-- lados (R3) lleva UNA fecha, y una línea del libro no puede ir después de
-- su movimiento (en el corte de en medio, el banco lo tendría y el libro
-- no: la conciliación no cerraría). Si el otro lado llega con una fecha
-- ANTERIOR a la del asiento (se confirmó primero el pago en la tarjeta, del
-- 2-nov, y después llega la salida de Chase, del 31-oct), el asiento se
-- reversa y se vuelve a postear con la fecha más temprana (sustituye_a,
-- como todo papel de puente que cambia), y el lado que ya estaba casado se
-- vuelve a casar con él. Todo en una transacción, con su motivo.
create or replace function public.fn_banco_transferencia_rehacer(p_asiento uuid, p_fecha date, p_motivo text)
returns uuid
language plpgsql
set search_path = public, pg_temp
as $$
declare
  a        asientos;
  v_lineas jsonb;
  v_res    jsonb;
  v_nuevo  uuid;
  c        record;
  v_antes  jsonb := '[]'::jsonb;
  x        jsonb;
begin
  select * into a from asientos where id = p_asiento;
  select jsonb_agg(jsonb_strip_nulls(jsonb_build_object('cuenta', l.cuenta, 'monto', l.monto::text, 'memo', l.memo)) order by l.orden)
    into v_lineas
    from asiento_lineas l where l.asiento_id = p_asiento;
  -- Los casados vivos con ese asiento se sueltan (el reverso es este mismo
  -- paso) y se vuelven a casar con el nuevo, línea por línea.
  for c in select bc.*, (select jsonb_agg(jsonb_build_object('orden', cl.orden)) from banco_casado_lineas cl
                          where cl.casado_id = bc.id and cl.vigente) as ordenes
             from banco_casados bc
            where bc.asiento_id = p_asiento and bc.deshecho_el is null loop
    v_antes := v_antes || jsonb_build_array(to_jsonb(c));
    perform fn_banco_marca('descasar:' || c.movimiento_id);
    update banco_casados set deshecho_motivo = p_motivo where id = c.id;
    update banco_casado_lineas set vigente = false where casado_id = c.id and vigente;
    perform fn_banco_marca('movimiento:' || c.movimiento_id);
    update movimientos_banco
       set estado = 'pendiente', casado_id = null, casado_clase = null, casado_ref = null, asiento_id = null, casado_regla = null,
           casado_auto = null, casado_por = null, casado_el = null
     where id = c.movimiento_id;
    perform fn_banco_marca(null);
  end loop;
  perform fn_reversar_interno(p_asiento, p_motivo, 'reverso',
                              jsonb_build_object('funcion', 'fn_banco_transferencia_rehacer', 'nueva_fecha', p_fecha));
  v_res := fn_banco_asiento(a.origen_tabla, a.origen_id, p_fecha, a.descripcion, v_lineas,
                            (a.procedencia - array['fecha_documento', 'tardio', 'sustituye', 'conexion', 'puerta'])
                            || jsonb_build_object('rehecha', p_motivo));
  v_nuevo := (v_res->>'id')::uuid;
  for x in select value from jsonb_array_elements(v_antes) loop
    perform fn_banco_casar_lineas((x->>'movimiento_id')::uuid, x->>'clase', x->>'referencia', v_nuevo,
                                  (select jsonb_agg(jsonb_build_object('asiento_id', v_nuevo, 'orden', (o->>'orden')::int))
                                     from jsonb_array_elements(x->'ordenes') o),
                                  x->>'regla', (x->>'automatico')::boolean, (x->>'posteado')::boolean, p_motivo);
  end loop;
  return v_nuevo;
end $$;
revoke execute on function public.fn_banco_transferencia_rehacer(uuid, date, text) from public, anon, authenticated, service_role;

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

-- EL CONTEXTO de las propuestas: lo que no cambia de un movimiento a otro
-- (las cuentas del plan que se proponen, los descriptores, las cuentas
-- propias, los proveedores con sus nombres ya normalizados y lo que se les
-- debe, los préstamos y las facturas abiertas), leído UNA vez por llamada
-- y no una por movimiento. Con la bandeja llena (miles de movimientos
-- pendientes) cada propuesta cuesta décimas de milisegundo, no
-- milisegundos.
-- (Antes sin argumento: se quita, para que no queden dos.)
drop function if exists public.fn_banco_contexto();
-- (Ronda 4b: en plpgsql, la misma consulta: en «language sql» se volvía a
-- leer y a planear en cada «Casar» —ver fn_banco_caja—.)
create or replace function public.fn_banco_contexto(p_facturas boolean default true)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
begin
  return (
  with k as (select fn_puente_cuenta_de('cxc') as cxc, fn_puente_cuenta_de('retencion_cxc') as ret,
                    fn_puente_cuenta_de('cxp') as cxp, fn_banco_caja() as caja),
  -- Las cuentas propias con estado de cuenta (bancos sin la caja chica, y
  -- las tarjetas): su tipo, y si se ofrecen como destino (activas e
  -- imputables). (activa se lee por nombre en una función: las vistas no
  -- la nombran, ver c4.)
  pr as (select c.codigo, c.nombre, fn_banco_tipo_cuenta(c.codigo) as tipo, (c.activa and c.imputable) as opcion
           from cuentas c
          -- (solo las que pueden serlo, un banco 10xx o una tarjeta dada de
          -- alta, pasan por la función: «case» decide el orden)
          where case when left(c.codigo, 2) = '10' or exists (select 1 from tarjetas t where t.cuenta = c.codigo)
                     then fn_banco_es_propia(c.codigo) else false end),
  -- Lo que se le debe a cada proveedor en su cuenta por pagar (2010, a su
  -- nombre): cada partida abierta (un ticket o un trabajo a cuenta) y lo
  -- que se le debe SIN partida: lo que traía QuickBooks en la apertura (su
  -- A/P Aging), menos lo que ya se le pagó sin partida. Lo más viejo
  -- primero (lo de QuickBooks, del 30-sep, antes que todo).
  -- (materialized: una pasada por la 2010 para todos, no una por proveedor)
  -- (el saldo de cada partida de una pasada, sin fechas; la fecha de su
  -- primera línea, solo de las que siguen abiertas: antes cada línea de la
  -- 2010 iba a buscar su asiento)
  -- (ronda 4b: sin las partidas ya saldadas —saldo cero—, que ni se deben
  -- ni están a favor: abajo solo cuentan las de saldo mayor o menor que
  -- cero. Con un año de libro son casi todas —1.960 de 2.131 en
  -- c6-volumen.sh—, y se arrastraban por el resto de la consulta en cada
  -- «Casar»)
  deu1 as materialized (select l.tercero_id, l.partida_tabla, l.partida_id, -sum(l.monto) as saldo
            from asiento_lineas l
            cross join k
           where l.cuenta = k.cxp and l.tercero_tipo = 'proveedor'
           group by l.tercero_id, l.partida_tabla, l.partida_id
          having sum(l.monto) <> 0),
  -- (la fecha de lo que se debe SIN partida, de una pasada por esas líneas:
  -- antes, por cada proveedor, una búsqueda entre todas sus líneas)
  sinp as materialized (select l.tercero_id, l.partida_id, min(a.fecha_contable) as desde
            from asiento_lineas l
            join asientos a on a.id = l.asiento_id
            cross join k
           where l.cuenta = k.cxp and l.tercero_tipo = 'proveedor' and l.tercero_id is not null and l.partida_tabla is null
           group by l.tercero_id, l.partida_id),
  deu0 as materialized (
    select d.tercero_id, d.partida_tabla, d.partida_id, d.saldo,
           case when d.saldo <= 0 then null
                when d.partida_tabla is not null
                then (select min(a.fecha_contable) from asiento_lineas l2 join asientos a on a.id = l2.asiento_id
                       where l2.partida_tabla = d.partida_tabla and l2.partida_id = d.partida_id
                         and l2.cuenta = k.cxp and l2.tercero_tipo = 'proveedor' and l2.tercero_id = d.tercero_id)
                else (select s.desde from sinp s
                       where s.tercero_id = d.tercero_id and s.partida_id is not distinct from d.partida_id) end as desde
      from deu1 d cross join k),
  deu as (select * from deu0 where deu0.saldo > 0),
  -- (lo de cada proveedor, agrupado UNA vez: antes cada proveedor recorría
  -- todas las partidas de la 2010, y con un año de libro el contexto de
  -- cada «Casar» tardaba el doble)
  deup as (select q.tercero_id,
                  jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                    'partida_tabla', q.partida_tabla, 'partida_id', q.partida_id, 'saldo', q.saldo, 'desde', q.desde,
                    'apertura', case when q.partida_tabla is null then true end))
                    order by (q.partida_tabla is not null), q.desde, q.partida_tabla, q.partida_id) as items,
                  sum(q.saldo) as total
             from deu q group by q.tercero_id),
  -- lo que cada proveedor tiene A FAVOR de la empresa (una devolución a
  -- cuenta, un pago de más): lo que un reembolso suyo puede pagar
  fav as (select deu0.tercero_id, -sum(deu0.saldo) as a_favor from deu0 where deu0.saldo < 0 group by deu0.tercero_id)
  select jsonb_build_object(
    'cxc', k.cxc, 'ret', k.ret, 'cxp', k.cxp, 'caja', k.caja,
    'pat',  (select coalesce(jsonb_object_agg(d.clave, d.patron), '{}'::jsonb) from banco_descriptores d where d.patron is not null),
    'dest', (select coalesce(jsonb_object_agg(d.clave, d.cuenta), '{}'::jsonb) from banco_descriptores d where d.cuenta is not null),
    'tipos', (select coalesce(jsonb_object_agg(pr.codigo, pr.tipo), '{}'::jsonb) from pr),
    'propias', (select coalesce(jsonb_agg(jsonb_build_object('codigo', pr.codigo, 'nombre', pr.nombre, 'tipo', pr.tipo,
                                                             'u4', (select jsonb_agg(t.ultimos4) from tarjetas t
                                                                     where t.cuenta = pr.codigo and t.ultimos4 ~ '^[0-9]{4}$'))
                                          order by pr.codigo), '[]'::jsonb)
                  from pr where pr.opcion),
    -- Las cuentas con partidas de la conciliación de apertura todavía sin
    -- llegar (octubre y noviembre de 2026): solo en ellas se buscan.
    'aper_cuentas', (select coalesce(jsonb_agg(distinct c.cuenta), '[]'::jsonb)
                       from conciliacion_partidas pa join conciliaciones c on c.id = pa.conciliacion_id
                      where c.tipo = 'apertura' and c.estado = 'confirmada' and pa.lado = 'libro' and pa.asiento_id is null
                        and pa.clase <> 'error' and pa.resuelta_por_movimiento is null),
    -- Cada proveedor activo con las formas de buscarlo en la descripción
    -- (su nombre y sus alias de 3 letras o más, normalizados y entre
    -- espacios: palabra entera) y lo que se le debe (items: lo más viejo
    -- primero; debe: el total).
    'proveedores', (select coalesce(jsonb_agg(jsonb_build_object('id', p.id, 'nombre', p.nombre, 'pats', x.pats,
                                                                 'items', coalesce(d.items, '[]'::jsonb), 'debe', coalesce(d.total, 0),
                                                                 'a_favor', coalesce(fv.a_favor, 0))
                                              order by p.nombre), '[]'::jsonb)
                      from proveedores p
                      cross join lateral (
                        select jsonb_agg(distinct y.pat) as pats
                          from (select ' ' || fn_banco_norm(p.nombre) || ' ' as pat
                                union all
                                select ' ' || fn_banco_norm(al.alias) || ' '
                                  from proveedores_alias al where al.proveedor_id = p.id and length(al.alias) >= 3) y
                         where y.pat <> '  ') x
                      left join deup d on d.tercero_id = p.id::text
                      left join fav fv on fv.tercero_id = p.id::text
                     where p.activo and (x.pats is not null or d.total is not null or fv.tercero_id is not null)),
    -- (ronda 4c: todos los vigentes, con sus cuentas: el préstamo cuyo
    -- número se dio de alta —EL CRITERIO, una deuda propia— también se
    -- reconoce por él, aunque no tenga descriptor)
    'prestamos', (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                                    'id', p.id, 'cuenta_banco', p.cuenta_banco, 'descriptor', p.descriptor, 'cuenta', p.cuenta,
                                    'cuenta_largo', p.cuenta_largo))), '[]'::jsonb)
                    from prestamos p where p.estado = 'vigente'))
    -- (las facturas abiertas, solo si se piden: las lee un depósito del
    -- banco, y el motor las pide al primero que las necesita; un «Casar»
    -- de la tarjeta no las lee)
    || case when p_facturas then jsonb_build_object('facturas', fn_banco_contexto_facturas()) else '{}'::jsonb end
    from k
  );
end $$;
revoke execute on function public.fn_banco_contexto(boolean) from public, anon, authenticated, service_role;

-- LA FIRMA de lo que las propuestas miran: si no cambió desde la propuesta
-- de un movimiento, esa propuesta sigue valiendo y el motor no la rehace.
-- Antes cada «Casar» rehacía la propuesta de TODO lo pendiente aunque nada
-- hubiera cambiado, y con la bandeja atrasada cada llamada tardaba 2 a 5 s
-- con el candado del casado tomado (cada clic de la bandeja esperaba).
-- Va POR PARTES, porque no todas las propuestas miran lo mismo (ver
-- fn_banco_firma_mov): lo que se cobra (los cobros, sus devoluciones y
-- sus casados; las facturas: lo último posteado en 1110/1120) lo miran los
-- depósitos (y un cheque devuelto); los proveedores y sus alias, los
-- cargos y los depósitos del banco (un nombre nuevo puede empezar a casar
-- con cualquiera); lo que se le debe a cada proveedor (lo posteado en 2010
-- A SU NOMBRE), solo los movimientos que lo nombran, y lo de toda la
-- 2010, solo un pago sin nombre del banco (fn_banco_prov_mira); los
-- préstamos y sus cuotas, los cargos del banco; las partidas de la
-- apertura, las cuentas que las
-- tienen; y todos, los descriptores, las tarjetas y las cuentas activas.
-- Lo del libro en el banco y las tarjetas no entra: lo que casaría con un
-- movimiento (p_cands) se calcula en cada llamada y va en su firma. Antes
-- era el último asiento del libro entero (o de los bancos y las tarjetas):
-- cada ticket que subía la cuadrilla hacía rehacer todas las propuestas, y
-- reescribirlas idénticas salvo la firma. Y hasta la ronda 3, lo posteado
-- en 2010 iba en la firma de TODO cargo: cada ticket a cuenta del supply
-- (y cada pago a un proveedor) rehacía la propuesta de la gasolina, de la
-- luz y de todo lo pendiente, idénticas salvo la firma, gastando el tope
-- del «Casar» en eso. Solo agregados baratos (índices y cuentas), una vez
-- por llamada.
drop function if exists public.fn_banco_firma();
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

-- LOS PROVEEDORES QUE MIRA LA PROPUESTA de un movimiento (para su firma):
-- los que su descripción nombra (su nombre o sus alias, como los busca
-- fn_banco_proponer en el pago a un proveedor y en su reembolso), y «*»
-- (toda la 2010) si es un pago sin nombre del banco (fn_banco_pago_anonimo:
-- el abono a lo más viejo se ofrece a cualquiera al que se le deba). Nulo
-- si no mira a ninguno. Va en la propuesta («mira»), y la firma se hace
-- con lo que se le debe a ESOS: un ticket a cuenta de CED no rehace la
-- propuesta de la gasolina ni la de la luz.
create or replace function public.fn_banco_prov_mira(m public.movimientos_banco, p_tipo text, p_ctx jsonb)
returns jsonb
language sql
stable
set search_path = public, pg_temp
as $$
  select case when m.monto < 0 or (p_tipo = 'banco' and m.monto > 0) then
           (select jsonb_agg(x.v order by x.v)
              from (select p->>'id' as v
                      from jsonb_array_elements(coalesce(p_ctx->'proveedores', '[]'::jsonb)) p
                     where jsonb_typeof(p->'pats') = 'array'
                       and exists (select 1 from jsonb_array_elements_text(p->'pats') t(pat)
                                    where position(t.pat in ' ' || s.txt || ' ') > 0)
                    union all
                    select '*'
                     where p_tipo = 'banco' and m.monto < 0
                       and fn_banco_pago_anonimo(m.tipo_banco, m.cheque, m.descripcion, m.desc_norm, s.txt)) x)
         end
    from (select case when m.memo is null then m.desc_norm else btrim(m.desc_norm || ' ' || fn_banco_norm(m.memo)) end as txt) s
$$;
revoke execute on function public.fn_banco_prov_mira(public.movimientos_banco, text, jsonb) from public, anon, authenticated, service_role;

-- La firma de UN movimiento: las partes de la de arriba que su propuesta
-- mira (según sea un depósito, un cargo del banco, una compra con tarjeta
-- o un abono en ella), lo que casaría con él (p_cands), la obra con visita
-- ese día, lo PENDIENTE que puede ser el otro lado de su transferencia
-- (p_contras), lo pendiente de su cuenta si tiene partidas de la apertura
-- (p_aper, las sumas), en un abono de tarjeta, los tickets (su
-- devolución se propone contra el ticket de ese comercio), lo que se le
-- debe a los proveedores que mira (p_mira, de fn_banco_prov_mira), y los
-- tickets con otro total que más se le parecen (p_otros, hasta tres).
drop function if exists public.fn_banco_firma_mov(jsonb, text, numeric, boolean, jsonb, text, text, text, text);
create or replace function public.fn_banco_firma_mov(p_g jsonb, p_tipo text, p_monto numeric, p_cd boolean, p_cands jsonb,
                                                     p_obra text, p_contras text, p_aper text, p_rec text, p_mira jsonb,
                                                     p_otros jsonb)
returns text
language sql
immutable
set search_path = public, pg_temp
as $$
  select md5(concat_ws('|', coalesce(p_g->>'base', '-'),
                       coalesce(case when p_tipo = 'banco' and p_monto > 0
                                     then concat_ws(':', p_g->>'cobros', p_g->>'fact') end, '-'),
                       coalesce(case when p_monto < 0 or (p_tipo = 'banco' and p_monto > 0)
                                     then concat_ws(':', p_g->>'provs',
                                                    case when coalesce(p_mira ? '*', false) then p_g->>'cxp'
                                                         else (select string_agg(e.v || '=' || coalesce(p_g->'cxp_prov'->>e.v, '0'), ','
                                                                                 order by e.v)
                                                                 from jsonb_array_elements_text(coalesce(p_mira, '[]'::jsonb)) e(v))
                                                    end) end, '-'),
                       coalesce(case when p_tipo = 'banco' and p_monto < 0 then p_g->>'cuotas' end, '-'),
                       coalesce(case when p_tipo = 'banco' and p_monto < 0 and p_cd then p_g->>'cobros' end, '-'),
                       coalesce(case when p_aper is not null then concat_ws(':', p_g->>'apert', p_aper) end, '-'),
                       coalesce(case when p_tipo = 'tarjeta' and p_monto > 0 then p_rec end, '-'),
                       coalesce(p_cands::text, '-'), coalesce(p_obra, '-'), coalesce(p_contras, '-'), coalesce(p_otros::text, '-')))
$$;
revoke execute on function public.fn_banco_firma_mov(jsonb, text, numeric, boolean, jsonb, text, text, text, text, jsonb, jsonb)
  from public, anon, authenticated, service_role;

-- ¿Cuadra un pago con lo que se le debe a un proveedor? Una partida
-- entera, o las más viejas hasta ahí (lo de QuickBooks y la de octubre:
-- el statement del supply), o todo lo que se le debe.
create or replace function public.fn_banco_cuadra(p_items jsonb, p_x numeric)
returns boolean
language sql
immutable
set search_path = public, pg_temp
as $$
  select exists (select 1 from jsonb_array_elements(coalesce(p_items, '[]'::jsonb)) as i(v) where (i.v->>'saldo')::numeric = p_x)
      or exists (select 1
                   from (select sum((i.v->>'saldo')::numeric) over (order by i.o) as acum
                           from jsonb_array_elements(coalesce(p_items, '[]'::jsonb)) with ordinality as i(v, o)) s
                  where s.acum = p_x)
$$;
revoke execute on function public.fn_banco_cuadra(jsonb, numeric) from public, anon, authenticated, service_role;

-- LAS PARTIDAS DE LA APERTURA QUE PUEDEN SER ESTE MOVIMIENTO (la
-- conciliación de apertura, confirmada: lo que QuickBooks tenía en tránsito
-- al 30-sep y el banco trae en octubre). Un movimiento de los primeros
-- meses que es una de ellas NO se clasifica ni se cobra: ya está en el
-- saldo de la apertura, y hacerlo lo mete dos veces (el cheque 1043 otra
-- vez al costo; el depósito del 30 otra vez a 1010 como un aporte). Se
-- ofrece, para casarlo con ella (fn_banco_casar_con):
--   · la partida por lo que falta de ella, igual al movimiento (primero la
--     del mismo número de cheque: el de CHECKNUM o el de NAME);
--   · la partida que este movimiento suma con OTROS pendientes (uno o dos)
--     de la misma cuenta: el depósito del 30 que el banco trajo en dos
--     depósitos móviles ({"partida_apertura", "movimientos": [los otros]});
--   · y, en las dos primeras semanas y si no hay nada de lo anterior, la
--     partida de la que puede ser una PARTE (pide su motivo).
-- Devuelve la lista de opciones (o nulo). fuertes: cuántas son del mismo
-- monto o suman (las que frenan clasificar sin motivo).
create or replace function public.fn_banco_apertura_opciones(m public.movimientos_banco)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_corte date := fn_puente_corte();
  v_chq   text := fn_banco_cheque_num(m.cheque, m.descripcion);
  v_ops   jsonb := '[]'::jsonb;
  v_part  jsonb := '[]'::jsonb;
  v_n     int := 0;
  v_crit  text;
  r       record;
  s       record;
begin
  if m.estado <> 'pendiente' or m.fecha < v_corte or m.fecha > v_corte + 180 or m.monto = 0 then
    return null;
  end if;
  -- (Ronda 4d) EL CRITERIO: si el banco dice que este dinero viene de (o va
  -- a) una cuenta de la empresa o la personal de Edgar, no es la partida de
  -- QuickBooks (el cheque de un cliente, el cheque a un proveedor): sus
  -- opciones piden su motivo y no cuentan como «fuertes» (no frenan lo
  -- demás: lo que es, su préstamo o su pase, va delante).
  if coalesce(m.tipo_banco, '') = 'XFER' or fn_banco_dice('transferencia', m.desc_norm)
     or (m.monto < 0 and fn_banco_dice('pago_tarjeta', m.desc_norm)) then
    v_crit := fn_banco_criterio_libro(m, null, 'apertura')->>'contradice';
  end if;
  for r in
    select pa.id, pa.fecha, (pa.monto - coalesce(x.llego, 0))::numeric(14,2) as resto, pa.monto as total,
           nullif(ltrim(pa.cheque, '0'), '') as cheque, pa.descripcion
      from conciliacion_partidas pa
      join conciliaciones c on c.id = pa.conciliacion_id
      left join lateral (select sum(mm.monto) as llego
                           from banco_casados bc join movimientos_banco mm on mm.id = bc.movimiento_id
                          where bc.clase = 'apertura' and bc.deshecho_el is null and bc.referencia = pa.id::text) x on true
     where c.cuenta = m.cuenta and c.tipo = 'apertura' and c.estado = 'confirmada' and pa.lado = 'libro' and pa.asiento_id is null
       and pa.clase <> 'error'
       and sign(pa.monto - coalesce(x.llego, 0)) = sign(m.monto) and abs(m.monto) <= abs(pa.monto - coalesce(x.llego, 0))
       and (pa.cheque is null or v_chq is null or nullif(ltrim(pa.cheque, '0'), '') = v_chq)
     order by (nullif(ltrim(pa.cheque, '0'), '') = v_chq) desc nulls last, (pa.monto - coalesce(x.llego, 0) = m.monto) desc, pa.fecha, pa.id
  loop
    if r.resto = m.monto then
      v_n := v_n + 1;
      v_ops := v_ops || jsonb_build_array(jsonb_build_object(
        'texto', format('Es la partida en tránsito del 30-sep (la conciliación de apertura): %s del %s por %s%s',
                        coalesce(r.descripcion, 'la partida'), r.fecha, r.resto,
                        case when r.cheque = v_chq then ', el mismo cheque' when r.resto <> r.total then format(' (lo que falta de %s)', r.total)
                             else '' end),
        'llamar', 'fn_banco_casar_con',
        'args', jsonb_build_object('p_movimiento', m.id, 'p_con', jsonb_build_object('partida_apertura', r.id))));
    elsif r.cheque is null then
      -- Con uno o dos pendientes más de la cuenta, del mismo signo, la suman.
      for s in
        (select array[x.id] as ids, format('el del %s por %s', x.fecha, x.monto) as txt
           from movimientos_banco x
          where x.cuenta = m.cuenta and x.estado = 'pendiente' and x.id <> m.id and x.monto = r.resto - m.monto
            and x.fecha between v_corte and v_corte + 180 and (x.posible_duplicado_de is null or x.duplicado = 'no_es_el_mismo')
          order by abs(x.fecha - m.fecha), x.fecha, x.id
          limit 2)
        union all
        (select array[x.id, y.id], format('los del %s por %s y del %s por %s', x.fecha, x.monto, y.fecha, y.monto)
           from movimientos_banco x
           join movimientos_banco y on y.cuenta = x.cuenta and y.estado = 'pendiente' and y.id > x.id and y.id <> m.id
                                   and y.monto = r.resto - m.monto - x.monto and sign(y.monto) = sign(m.monto)
                                   and y.fecha between v_corte and v_corte + 180
                                   and (y.posible_duplicado_de is null or y.duplicado = 'no_es_el_mismo')
          where x.cuenta = m.cuenta and x.estado = 'pendiente' and x.id <> m.id and sign(x.monto) = sign(m.monto)
            and abs(x.monto) < abs(r.resto - m.monto)
            and x.fecha between v_corte and v_corte + 180 and (x.posible_duplicado_de is null or x.duplicado = 'no_es_el_mismo')
          order by abs(x.fecha - m.fecha) + abs(y.fecha - m.fecha), x.id, y.id
          limit 2)
      loop
        v_n := v_n + 1;
        v_ops := v_ops || jsonb_build_array(jsonb_build_object(
          'texto', format('Con %s suma la partida en tránsito del 30-sep (la conciliación de apertura): %s del %s por %s',
                          s.txt, coalesce(r.descripcion, 'la partida'), r.fecha, r.resto),
          'llamar', 'fn_banco_casar_con',
          'args', jsonb_build_object('p_movimiento', m.id,
                                     'p_con', jsonb_build_object('partida_apertura', r.id, 'movimientos', to_jsonb(s.ids)))));
      end loop;
      if m.fecha <= v_corte + 15 then
        v_part := v_part || jsonb_build_array(jsonb_build_object(
          'texto', format('Es una parte de la partida en tránsito del 30-sep: %s del %s (faltan %s): el banco la trajo en partes',
                          coalesce(r.descripcion, 'la partida'), r.fecha, r.resto),
          'llamar', 'fn_banco_casar_con', 'pide_motivo', true,
          'args', jsonb_build_object('p_movimiento', m.id, 'p_con', jsonb_build_object('partida_apertura', r.id))));
      end if;
    end if;
  end loop;
  if v_n = 0 then
    v_ops := v_part;
  end if;
  if v_crit is not null and jsonb_array_length(v_ops) > 0 then
    select jsonb_agg(o || jsonb_build_object('pide_motivo', true, 'pide', jsonb_build_array('p_motivo'),
                                             'texto', (o->>'texto') || case when o->>'texto' like '%(con su motivo)' then ''
                                                                            else ' (con su motivo)' end) order by n)
      into v_ops
      from jsonb_array_elements(v_ops) with ordinality as x(o, n);
    return jsonb_build_object('opciones', v_ops, 'fuertes', 0, 'contradice', v_crit);
  end if;
  return case when jsonb_array_length(v_ops) > 0 then jsonb_build_object('opciones', v_ops, 'fuertes', v_n) end;
end $$;
revoke execute on function public.fn_banco_apertura_opciones(public.movimientos_banco) from public, anon, authenticated, service_role;

-- (Ronda 4) LA APERTURA QUE TODAVÍA NO ESTÁ CONCILIADA en una cuenta de
-- banco: 'sin_apertura' si el asiento de apertura no está posteado todavía
-- (hoy en producción: la balanza de QuickBooks llega hacia el 9-oct);
-- 'sin_conciliar' si la cuenta tiene su saldo de apertura y su
-- conciliación de apertura no está confirmada; nulo si ya lo está (o la
-- cuenta no es un banco, o no estaba en QuickBooks). Mientras tanto, un
-- cheque o un depósito de los primeros 30 días puede ser una partida que
-- QuickBooks tenía en tránsito al 30-sep (ya está en el saldo de la
-- apertura): la propuesta lo dice, y con la apertura posteada clasificarlo
-- o cobrarlo pide su motivo. Antes la bandeja lo daba por un gasto o un
-- cobro más y el dinero entraba dos veces sin que nada lo dijera.
create or replace function public.fn_banco_apertura_estado(p_cuenta text)
returns text
language sql
stable
set search_path = public, pg_temp
as $$
  select case
           when fn_banco_tipo_cuenta(p_cuenta) is distinct from 'banco' then null
           when exists (select 1 from conciliaciones c where c.cuenta = p_cuenta and c.tipo = 'apertura' and c.estado = 'confirmada')
           then null
           -- (El asiento de apertura, por el período de la apertura, el único
           -- donde c2 lo deja vivir: lo encuentra el índice de períodos, sin
           -- recorrer el libro entero en cada «Casar». Grupo 4.)
           when not exists (select 1 from asientos a
                             where a.tipo = 'apertura' and a.camino not in ('reverso', 'reverso_automatico')
                               and a.periodo in (select p.periodo from periodos p where p.tipo = 'apertura')
                               and not exists (select 1 from asientos r where r.reversa_a = a.id and r.camino = 'reverso'))
           then 'sin_apertura'
           when exists (select 1 from asientos a join asiento_lineas l on l.asiento_id = a.id
                         where a.tipo = 'apertura' and l.cuenta = p_cuenta and a.camino not in ('reverso', 'reverso_automatico')
                           and a.periodo in (select p.periodo from periodos p where p.tipo = 'apertura')
                           and not exists (select 1 from asientos r where r.reversa_a = a.id and r.camino = 'reverso'))
           then 'sin_conciliar' end
$$;
revoke execute on function public.fn_banco_apertura_estado(text) from public, anon, authenticated, service_role;

-- (Ronda 4) ¿Puede ser este movimiento una partida de la apertura que
-- todavía no se concilió? El aviso en palabras (o nulo): un cheque o un
-- depósito de un banco, de los primeros 30 días, con su apertura sin
-- conciliar (fn_banco_apertura_estado).
create or replace function public.fn_banco_apertura_aviso(m public.movimientos_banco)
returns text
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_corte date := fn_puente_corte();
  v_est   text;
begin
  if m.fecha < v_corte or m.fecha > v_corte + 30 or m.monto = 0
     or not (m.monto > 0 or fn_banco_cheque_num(m.cheque, m.descripcion) is not null) then
    return null;
  end if;
  v_est := fn_banco_apertura_estado(m.cuenta);
  if v_est is null then
    return null;
  end if;
  return format('Falta %s de %s (lo que QuickBooks tenía en tránsito al 30-sep): %s del %s por %s puede ser de septiembre y ya '
                'estar en el saldo de la apertura. %s',
                case v_est when 'sin_apertura' then 'la apertura (y su conciliación)' else 'la conciliación de apertura' end,
                m.cuenta, case when m.monto > 0 then 'un depósito' else 'un cheque' end, m.fecha, m.monto,
                case v_est when 'sin_apertura'
                           then 'Si lo es, espera a conciliar la apertura (casa solo con su partida); si es de octubre, dilo en el '
                                'motivo.'
                           else 'Concilia la apertura antes (fn_conciliacion_apertura: casa solo con su partida); si de verdad es '
                                'de octubre, dilo en el motivo.' end);
end $$;
revoke execute on function public.fn_banco_apertura_aviso(public.movimientos_banco) from public, anon, authenticated, service_role;

-- (Ronda 4) EL FRENO DE LA APERTURA, el mismo en cada camino que postea un
-- movimiento: uno que puede ser una partida en tránsito de la conciliación
-- de apertura (fn_banco_apertura_opciones: lo que falta de ella por el
-- mismo monto, su cheque, o la suma con otros pendientes; o, con la
-- apertura posteada y sin conciliar, un cheque o un depósito de los
-- primeros 30 días: fn_banco_apertura_aviso) ya está en el saldo de la
-- apertura: cobrarlo, pagarlo a un proveedor, postearlo como transferencia
-- o como la cuota de un préstamo lo mete dos veces. Solo con su motivo
-- escrito (p_hacer: lo que se iba a hacer; p_donde: dónde va el motivo).
-- Antes solo lo miraba fn_banco_clasificar: el depósito del 30-sep se
-- cobraba otra vez a la factura que QuickBooks ya había cobrado, el
-- cheque a CED se pagaba otra vez contra 2010, y octubre se confirmaba con
-- el dinero dos veces.
create or replace function public.fn_banco_apertura_freno(m public.movimientos_banco, p_motivo text, p_hacer text, p_donde text)
returns void
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_ap jsonb;
begin
  if fn_banco_limpio(p_motivo) is not null then
    return;
  end if;
  v_ap := fn_banco_apertura_opciones(m);
  if coalesce((v_ap->>'fuertes')::int, 0) > 0 then
    raise exception using errcode = 'MX008',
      message = format('Puede ser una partida en tránsito de la conciliación de apertura (%s): ya está en el saldo de la apertura y %s '
                       'la metería dos veces. Cásalo con ella (fn_banco_casar_con con {"partida_apertura": "%s"}, lo que propone la '
                       'bandeja). Si de verdad es otra cosa, dilo en %s.', v_ap->'opciones'->0->>'texto', p_hacer,
                       v_ap->'opciones'->0->'args'->'p_con'->>'partida_apertura', p_donde);
  end if;
  if fn_banco_apertura_estado(m.cuenta) = 'sin_conciliar' and fn_banco_apertura_aviso(m) is not null then
    raise exception using errcode = 'MX008', message = replace(fn_banco_apertura_aviso(m), 'dilo en el motivo', 'dilo en ' || p_donde);
  end if;
end $$;
revoke execute on function public.fn_banco_apertura_freno(public.movimientos_banco, text, text, text)
  from public, anon, authenticated, service_role;

-- (Ronda 4) LA CLAVE DE UNA PARTIDA DE LA APERTURA para lo que Edgar dijo
-- que no es (propuesta.apertura_no): su fecha, su monto y su cheque. No su
-- id: fn_conciliacion_apertura rehace las partidas cada vez que se llama, y
-- con el id lo dicho se perdía al volver a calcularla.
create or replace function public.fn_banco_partida_clave(p_fecha date, p_monto numeric, p_cheque text)
returns text
language sql
immutable
set search_path = public, pg_temp
as $$ select format('%s|%s|%s', p_fecha, p_monto, coalesce(nullif(ltrim(btrim(p_cheque), '0'), ''), '')) $$;
revoke execute on function public.fn_banco_partida_clave(date, numeric, text) from public, anon, authenticated, service_role;

-- (Ronda 4) LAS PARTIDAS DE LA APERTURA QUE EL BANCO YA TRAJO Y SE CASARON
-- CON OTRA COSA: el banco de octubre se trabajó antes de conciliar la
-- apertura (la balanza llega días después) y el cheque 1038 se clasificó al
-- costo, o el depósito del 30-sep se registró como un anticipo; después la
-- conciliación de apertura los pone en tránsito. Antes nada los juntaba:
-- entraban dos veces (en QuickBooks y otra vez en octubre) y octubre se
-- confirmaba con su motivo «sigue en tránsito». Cada partida sin llegar
-- (de la conciliación p_conc, o de la confirmada de la cuenta) con el
-- movimiento casado que la explica: el mismo cheque (su número) y el mismo
-- monto; o, sin cheque, el mismo monto en los primeros 15 días. Lo que
-- Edgar ya dijo que no es (fn_banco_duplicado con false) no sale. El texto
-- dice qué hacer. Lo cuentan las conciliaciones como posible duplicado
-- (n_dudosas: frenan la confirmación).
create or replace function public.fn_banco_apertura_casadas(p_cuenta text, p_conc uuid default null)
returns table (partida uuid, movimiento uuid, texto text)
language sql
stable
set search_path = public, pg_temp
as $$
  with pa as (
    select pa.id, pa.fecha, pa.descripcion, nullif(ltrim(pa.cheque, '0'), '') as cheque,
           fn_banco_partida_clave(pa.fecha, pa.monto, pa.cheque) as clave,
           (pa.monto - coalesce((select sum(mm.monto) from banco_casados bc join movimientos_banco mm on mm.id = bc.movimiento_id
                                  where bc.clase = 'apertura' and bc.deshecho_el is null and bc.referencia = pa.id::text), 0)) as resto
      from conciliacion_partidas pa
      join conciliaciones c on c.id = pa.conciliacion_id
     where c.cuenta = p_cuenta and c.tipo = 'apertura' and pa.lado = 'libro' and pa.asiento_id is null and pa.clase <> 'error'
       and pa.resuelta_por_movimiento is null
       and case when p_conc is not null then c.id = p_conc else c.estado = 'confirmada' end),
  cand as (
    select pa.id as partida, m.id as mov, m.fecha, m.monto, m.descripcion, m.casado_clase, m.casado_regla, m.asiento_id,
           fn_banco_cheque_num(m.cheque, m.descripcion) as chq, pa.cheque, pa.descripcion as pdesc, pa.fecha as pfecha
      from pa
      join movimientos_banco m on m.cuenta = p_cuenta and m.monto = pa.resto and m.estado in ('casado', 'en_transito')
                              and m.fecha between fn_puente_corte() and fn_puente_corte() + 60
                              and m.casado_clase is distinct from 'apertura'
     where pa.resto <> 0
       and ((pa.cheque is not null and fn_banco_cheque_num(m.cheque, m.descripcion) = pa.cheque)
            or (pa.cheque is null and fn_banco_cheque_num(m.cheque, m.descripcion) is null and m.fecha <= fn_puente_corte() + 15))
       and not coalesce(m.propuesta->'apertura_no' ? pa.clave, false)),
  una as (select distinct on (cand.partida) cand.* from cand order by cand.partida, (cand.chq is not null) desc, cand.fecha, cand.mov)
  select distinct on (una.mov) una.partida, una.mov,
         format('%s del %s por %s («%s») ya está casado (%s%s) y puede ser la partida «%s» del %s: si lo es, %s. Si es otro dinero, '
                'dilo (fn_banco_duplicado con el movimiento %s, false y su motivo)',
                case when una.chq is not null then 'el cheque ' || una.chq when una.monto > 0 then 'el depósito' else 'el cargo' end,
                una.fecha, una.monto, coalesce(una.descripcion, ''),
                coalesce(una.casado_regla, una.casado_clase),
                coalesce(', ' || (select a.numero from asientos a where a.id = una.asiento_id), ''),
                coalesce(una.pdesc, 'en tránsito'), una.pfecha,
                case when una.casado_clase = 'cobro'
                     then format('des-cásalo (fn_banco_descasar, con su motivo) y anula ese cobro (fn_cobro_anular, con su '
                                 'motivo): vuelve a la bandeja y se casa con ella (QuickBooks ya lo tenía cobrado)')
                     else 'des-cásalo (fn_banco_descasar, con su motivo: su asiento se reversa): vuelve a la bandeja y se casa con '
                          'ella (QuickBooks ya lo tenía)' end,
                una.mov)
    from una
   order by una.mov, una.partida
$$;
revoke execute on function public.fn_banco_apertura_casadas(text, uuid) from public, anon, authenticated, service_role;
-- <<<<< hasta aquí, c6-banco.sql tal cual (parte 1 de 3) <<<<<

-- (Fin de la parte 1 de 3.) Lo escribe partir-c6.py: deja dicho en la
-- base que esta parte se pegó (en el comentario de fn_banco_version; la
-- última parte le devuelve el de siempre, como el archivo entero), para que
-- la guarda de la siguiente lo compruebe.
comment on function public.fn_banco_version() is 'c6-banco.sql A MEDIAS: pegada la parte 1 de 3 (marca 2027010201). Faltan la parte 2 y la 3, en orden.';
select 'c6 · parte 1 de 3' as control,
       public.fn_banco_version() = 2027010201
         and obj_description(to_regprocedure('public.fn_banco_version()'), 'pg_proc') = 'c6-banco.sql A MEDIAS: pegada la parte 1 de 3 (marca 2027010201). Faltan la parte 2 y la 3, en orden.' as ok,
       to_jsonb('Pegada la parte 1 de 3 de c6-banco.sql (marca 2027010201). Ahora pega c6-banco-parte2.sql: hasta pegar '
                'la 3 el banco está a medias y su control lo dice en rojo.'::text) as detalle;
