-- =====================================================================
-- Arreglo del 20-dic-2026 (C-F41 lote 3, la lentitud): EL CONTROL DEL BANCO,
-- MÁS BARATO. Para la base que ya tiene el banco de la marca 2026121801 (el
-- lote del 18-dic pegado). Se pega ENTERO en el SQL Editor y se ejecuta
-- (Run) de una vez. Pegarlo dos veces no cambia nada: la segunda vez dice
-- «ya estaba». Tarda unos segundos (mide y compara el control de antes con
-- el de después).
--
-- POR QUÉ. El 20-dic, al abrir Contabilidad → Bandeja, luego el Resumen y
-- otra vez la Bandeja, la base (la chica, de dos núcleos) se quedó sin CPU
-- unos 25 segundos y salió «La base no contestó bien · canceling statement
-- due to statement timeout». La lectura que se cortó fue el control del
-- banco (fn_banco_control): corre antes de pintar el Resumen y la Bandeja,
-- y tardaba de 3 a 4 segundos aun con la base tranquila; con las dos
-- pantallas seguidas pasó de los 8 segundos que da la API. Casi todo su
-- tiempo se iba en dos sitios:
--   · un cuadre («depósitos nunca a ingreso») recorría los depósitos del
--     banco por cada asiento clasificado y buscaba el cobro y las facturas
--     de cada uno antes de mirar si el asiento era suyo: crecía con cada
--     cargo que registras;
--   · la búsqueda de «lo ajeno» (una protección: que ninguna función de
--     fuera abra el banco a la API) leía el texto de todas las funciones de
--     la base, hasta seis vueltas, en cada llamada.
--
-- QUÉ HACE: lo mismo que deja la c6-banco.sql de hoy, sin volver a pegarla
-- entera. Cambia UNA función, fn_banco_control:
--   1. el cuadre busca primero cada asiento con SU depósito (por su llave)
--      y solo para esos mira lo que lo explica. Las mismas condiciones;
--   2. la búsqueda de lo ajeno parte de las funciones SECURITY DEFINER que
--      no son del banco (las únicas de las que el cuadre dice algo) y sigue
--      solo por lo que llaman, con las mismas reglas de antes. No guarda ni
--      recuerda nada: mira el catálogo de ese momento, cada vez;
--   3. las huellas del banco se sellan otra vez (y las del libro, si
--      hiciera falta).
--   NINGUNA RESPUESTA CAMBIA, y lo comprueba aquí mismo: pide el control
--   con la función de antes y con la nueva (como lo pide el SQL Editor y
--   como lo piden el Resumen y la Bandeja con tu sesión) y compara las
--   respuestas letra por letra; si no son iguales, no se aplica.
--   No toca ningún movimiento, asiento, factura, cobro ni regla. No cambia
--   la marca del banco (sigue en 2026121801: lo que espera en la Bandeja no
--   se propone otra vez), ningún permiso ni ninguna tabla. Ninguna función
--   nueva, ninguna SECURITY DEFINER.
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera: el banco de la
-- marca 2026121801 con su control tal como lo dejó el lote del 18-dic (o ya
-- el de hoy, si se pega otra vez), sus huellas y las del libro como las
-- dejó su último pegado, y sus protecciones en verde. Si no, se para con un
-- error («NO se aplicó, no se tocó nada») y dice qué pasa. AL FINAL enseña
-- filas que empiezan por «ok:» (una dice cuánto tardaba el control y cuánto
-- tarda ahora); si algo no sale como se espera, se para con un error y no
-- queda nada hecho.
--
-- DESPUÉS: nada. La app no cambia; el Resumen y la Bandeja abren más rápido.
-- (Para quien lo revise: la función de antes se reconoce por la huella de su
-- texto, md5 f4f62bd1f19048b7bc8d378caaa3b0f3; la de hoy, e361c54b2205e5838644d69b730992c4.
-- En producción, de solo lectura, antes de pegarlo:
--   select md5(replace(prosrc, chr(13), '')), length(prosrc) from pg_proc
--    where oid = 'public.fn_banco_control(text,text[])'::regprocedure;)
-- =====================================================================
set local lock_timeout = '500ms';

-- ---------------------------------------------------------------------
-- 1 · LO QUE SE ESPERA ANTES (solo lee), y lo que dice hoy el control del
--     banco (para compararlo al final con lo que dice el nuevo).
-- ---------------------------------------------------------------------
do $$
declare
  c_antes constant text := 'f4f62bd1f19048b7bc8d378caaa3b0f3';   -- la del 18-dic (producción)
  c_nueva constant text := 'e361c54b2205e5838644d69b730992c4';   -- la de la c6-banco.sql de hoy
  v_ver   bigint;
  v_md5   text;
  v_cfg   text[];
  v_hue   text;
  v_ok    boolean;
  v_det   text;
  v_x     text;
  v_f     text := '';
  v_dueno uuid;
  v_t0    timestamptz;
  v_ms    numeric;
  v_jwt   text := current_setting('request.jwt.claims', true);
  v_sub   text := current_setting('request.jwt.claim.sub', true);
begin
  if to_regprocedure('public.fn_banco_version()') is null or to_regprocedure('public.fn_banco_control(text,text[])') is null then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 20-dic («el control del banco, más barato») NO se aplicó, no se tocó nada: esta base no tiene el banco (c6-banco.sql) pegado.';
  end if;
  v_ver := public.fn_banco_version();
  if v_ver is distinct from 2026121801 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 20-dic («el control del banco, más barato») NO se aplicó, no se tocó nada: es para el banco de la marca 2026121801 (el del lote del 18-dic), y esta base tiene el de la %s. %s', v_ver,
                       case when v_ver < 2026121801
                            then 'Falta pegar antes el lote del 18-dic (2026-12-18-pagador-alta.sql deja la marca 2026121801). Este va después.'
                            else 'Ese banco es más nuevo que este arreglo: no lo pegues, y avisa.' end);
  end if;
  foreach v_x in array array['fn_banco_huellas()', 'fn_banco_huellas_calcular()', 'fn_banco_huellas_sellar()', 'fn_libro_huellas()',
                             'fn_libro_huellas_calcular()', 'fn_libro_huellas_sellar(text)', 'fn_verificar_cadena()', 'es_dueno()',
                             'fn_desde_editor()'] loop
    if to_regprocedure('public.' || v_x) is null then
      v_f := v_f || case when v_f = '' then '' else ', ' end || v_x;
    end if;
  end loop;
  if v_f <> '' or to_regclass('public.movimientos_banco') is null or to_regclass('public.perfiles') is null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 20-dic («el control del banco, más barato») NO se aplicó, no se tocó nada: la base dice que tiene el banco de la marca %s, pero le falta algo de él o del libro%s. Avisa.',
                       v_ver, case when v_f <> '' then ' (falta ' || v_f || ')' else '' end);
  end if;
  execute 'select public.fn_desde_editor()' into v_ok;
  if v_ok is not true then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 20-dic («el control del banco, más barato») NO se aplicó, no se tocó nada: se pega en el SQL Editor de Supabase.';
  end if;
  -- (el control del banco, tal como lo dejó el lote del 18-dic, o ya el de hoy. El texto, sin los retornos de carro que un
  -- pegado pudiera haberle dejado)
  select md5(replace(p.prosrc, chr(13), '')), p.proconfig into v_md5, v_cfg
    from pg_proc p where p.oid = 'public.fn_banco_control(text,text[])'::regprocedure;
  if v_md5 is distinct from c_antes and v_md5 is distinct from c_nueva then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 20-dic («el control del banco, más barato») NO se aplicó, no se tocó nada: el control del banco (fn_banco_control) no es ni el del lote del 18-dic ni el de este arreglo: alguien lo cambió, y este arreglo lo '
                       'pisaría. Avisa antes de pegar nada (para quien lo revise: su huella es %s).', v_md5);
  end if;
  if v_cfg is distinct from array['search_path=public, pg_temp', 'jit=off']
     or (select p.prosecdef or p.provolatile <> 'v' or p.prokind <> 'f' from pg_proc p where p.oid = 'public.fn_banco_control(text,text[])'::regprocedure)
     or not has_function_privilege('authenticated', 'public.fn_banco_control(text,text[])', 'execute')
     or has_function_privilege('anon', 'public.fn_banco_control(text,text[])', 'execute')
     or has_function_privilege('service_role', 'public.fn_banco_control(text,text[])', 'execute') then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 20-dic («el control del banco, más barato») NO se aplicó, no se tocó nada: el control del banco (fn_banco_control) no tiene sus ajustes o sus permisos de siempre (%s). Pega la c6-banco.sql de hoy, entera '
                       '(o sus tres partes, en orden).', v_cfg);
  end if;
  perform set_config('mx_c41.ya', case when v_md5 = c_nueva then 'si' else 'no' end, true);
  -- (las huellas del banco, como las selló su último pegado: este arreglo las vuelve a sellar, y encima de algo cambiado lo
  -- daría por bueno)
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from public.fn_banco_huellas() h
    full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 20-dic («el control del banco, más barato») NO se aplicó, no se tocó nada: algo del banco cambió desde su último pegado, y este arreglo lo daría por bueno. Avisa antes de pegar nada (para quien lo revise, lo '
                       'que cambió: %s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c
   where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 20-dic («el control del banco, más barato») NO se aplicó, no se tocó nada: las protecciones del banco no están en verde, y eso va antes. Avisa (lo que dicen: %s).',
                       coalesce(left(v_det, 600), 'no salió su fila'));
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
      message = format('El arreglo del 20-dic («el control del banco, más barato») NO se aplicó, no se tocó nada: algo del libro cambió desde su último pegado, y este arreglo lo daría por bueno. Avisa antes de pegar nada (para quien lo revise, lo '
                       'que cambió: %s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle::text into v_ok, v_det from public.fn_verificar_cadena() c where c.control = 'triggers';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 20-dic («el control del banco, más barato») NO se aplicó, no se tocó nada: las protecciones del libro no están en verde, y eso va antes. Avisa antes de pegar nada (lo que dicen: %s).',
                       coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  -- LO QUE DICE EL CONTROL DE ANTES. Como el SQL Editor (todo: sin lista de vistas)...
  select count(*) || ':' || coalesce(md5(string_agg(t::text, chr(10) order by t.orden, t.vista)), '') into v_x
    from public.fn_banco_control('hoy', null) t;
  perform set_config('mx_c41.editor', v_x, true);
  -- ... y como la app, con la sesión del dueño (hace falta poder ponerse su rol; el SQL Editor de Supabase puede): lo que
  -- piden el Resumen y la Bandeja, con su reloj (la segunda de cada una: la primera de una conexión compila la función)
  v_x := '';
  if pg_has_role('authenticated', 'member') then
    select p.id into v_dueno from public.perfiles p where p.rol = 'dueno' and coalesce(p.activo, true) order by p.creado, p.id limit 1;
  end if;
  if v_dueno is not null then
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal2')::text, true);
    perform set_config('request.jwt.claim.sub', v_dueno::text, true);
    execute 'set local role authenticated';
    select count(*) || ':' || coalesce(md5(string_agg(t::text, chr(10) order by t.orden, t.vista)), '') into v_x
      from public.fn_banco_control('hoy', array['v_banco_saldos', 'v_banco_bandeja', 'v_conciliacion', 'v_banco_movimientos']) t;
    v_t0 := clock_timestamp();
    select v_x || '|' || count(*) || ':' || coalesce(md5(string_agg(t::text, chr(10) order by t.orden, t.vista)), '') into v_x
      from public.fn_banco_control('hoy', array['v_banco_bandeja']) t;
    v_ms := round(1000 * extract(epoch from clock_timestamp() - v_t0)::numeric);
    execute 'reset role';
    perform set_config('request.jwt.claims', coalesce(v_jwt, ''), true);
    perform set_config('request.jwt.claim.sub', coalesce(v_sub, ''), true);
  end if;
  perform set_config('mx_c41.app', v_x, true);
  perform set_config('mx_c41.ms', coalesce(v_ms::text, ''), true);
  -- (y que nada de lo guardado cambia)
  perform set_config('mx_c41.foto', (select md5(concat_ws('|',
            (select count(*) || ':' || coalesce(md5(string_agg(md5(concat_ws('~', m.id, m.estado, m.asiento_id, m.casado_regla, m.estado_motivo, md5(coalesce(m.propuesta::text, '')))), '' order by m.id)), '') from public.movimientos_banco m),
            (select count(*) from public.archivos_banco),
            (select count(*) || ':' || coalesce(max(a.cadena_pos), 0) from public.asientos a),
            (select count(*) from public.asiento_lineas),
            (select count(*) from public.banco_casados),
            (select count(*) || ':' || count(*) filter (where c.estado = 'vigente') from public.cobros c),
            (select count(*) from public.facturas),
            (select count(*) from public.conciliaciones),
            (select count(*) from public.cuentas)))), true);
end $$;

-- ---------------------------------------------------------------------
-- 2 · LA FUNCIÓN: la de la c6-banco.sql de hoy (su sección 11), tal cual.
--     Solo si es la de antes; si ya es la de hoy, no se toca.
-- ---------------------------------------------------------------------
do $mx_c41_do$
begin
  if current_setting('mx_c41.ya') = 'si' then
    return;
  end if;
  execute $mx_c41$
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
  v_corto   boolean;
  v_c_oid   oid[];
  v_c_nom   text[];
  v_frente  oid[];
  v_andado oid[];
  v_directo oid[];
  v_ar_de   oid[];
  v_ar_a    oid[];
  v_n_dir   oid[];
  v_n_de    oid[];
  v_n_a     oid[];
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
              -- (20-dic-2026, C-F41 lote 3, lo mismo más barato: primero cada
              -- asiento con SU depósito —con lo que este «where» pide de los
              -- dos— y solo para esos pares se busca el cobro o la factura que
              -- lo explica. Antes Postgres recorría los depósitos del banco por
              -- cada asiento clasificado y buscaba el cobro y las facturas de
              -- cada depósito antes de mirar si el asiento era suyo: crecía con
              -- asientos por depósitos, y con el banco de un año se llevaba más
              -- de la mitad del control. Las mismas condiciones, que abajo
              -- siguen escritas tal cual: las mismas filas; los «offset 0» solo
              -- dicen qué va primero. Al depósito de cada asiento se va por su
              -- llave: su id, además de comparado como texto —como siempre—,
              -- se compara como uuid cuando origen_id está escrito como
              -- Postgres escribe un uuid (lo demás no es igual al texto de
              -- ninguno, y no quita ningún par))
              from (select a0.id as a_id, m1.id as m_id
                      from asientos a0
                      cross join lateral (
                        select m0.id
                          from movimientos_banco m0
                         where m0.id = case when a0.origen_id ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
                                            then a0.origen_id::uuid end
                           and m0.id::text = a0.origen_id and m0.monto > 0 and left(m0.cuenta, 2) = '10'
                        offset 0) m1
                     where a0.origen_tabla = 'movimientos_banco' and a0.camino not in ('reverso', 'reverso_automatico')
                       and a0.procedencia->>'funcion' = 'fn_banco_clasificar'
                       and coalesce(btrim(a0.procedencia->>'motivo_edgar'), '') = ''
                    offset 0) par
              join asientos a on a.id = par.a_id
              join movimientos_banco m on m.id = par.m_id and a.origen_tabla = 'movimientos_banco' and m.id::text = a.origen_id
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
  -- (20-dic-2026, C-F41 lote 3, la lentitud: LO MISMO, SIN LEER TODAS LAS
  -- FUNCIONES DE LA BASE EN CADA LLAMADA. De todo lo que encuentra la
  -- búsqueda de abajo —la de antes, que sigue escrita tal cual—, las filas
  -- de este cuadre solo usan una cosa: cuáles de las funciones SECURITY
  -- DEFINER que no son de este archivo ni de lo sellado leen el banco. La
  -- búsqueda de antes lo sacaba partiendo del banco hacia fuera: quién
  -- nombra sus tablas, quién llama a esas, quién a esas otras… hasta seis
  -- vueltas por el texto de las 900 funciones de la base (4 MB), unos 230
  -- ms fijos de cada pantalla. El camino corto va al revés, con las mismas
  -- reglas: parte de las SECURITY DEFINER candidatas (unas decenas, casi
  -- todas de pocas líneas), mira si cada una lee el banco por sí misma —las
  -- condiciones de la primera vuelta, letra por letra— y a qué otras
  -- candidatas llama (su nombre como palabra entera y «(» en su texto sin
  -- comentarios, o una dependencia: lo mismo que busca cada vuelta de
  -- antes), y sigue por esas hasta que no aparezca ninguna nueva. Una
  -- función lee el banco si lo lee por sí misma o llama a una que lo lee:
  -- de las que el camino corto visita dice lo mismo que la búsqueda de
  -- antes, y visita todas las SECURITY DEFINER candidatas; las demás (las
  -- que ninguna SECURITY DEFINER alcanza) no salen en ninguna fila, las
  -- lean o no. Las mismas filas, con el mismo texto.
  -- Solo se toma si todos los nombres de función que la búsqueda de antes
  -- usaría son de letras sin acento, números y «_» (y la base pasa las
  -- mayúsculas a minúsculas como siempre): ahí «el nombre en el texto, sin
  -- mirar mayúsculas» es lo mismo que comparar el nombre en minúsculas, que
  -- es como el camino corto junta cada llamada con su función. Con un
  -- nombre de función raro (una eñe, un acento), la búsqueda de antes.
  -- En el banco con el volumen de producción: de unos 230 a unos 10 ms.)
  v_corto := lower('ABCDEFGHIJKLMNOPQRSTUVWXYZ') = 'abcdefghijklmnopqrstuvwxyz'
             and not exists (select 1 from pg_proc f
                              where f.pronamespace in (select n2.oid from pg_namespace n2
                                                        where n2.nspname !~ '^pg_' and n2.nspname <> 'information_schema')
                                and f.proname ~ '^[[:alnum:]_]+$' and f.proname !~ '^[a-zA-Z0-9_]+$');
  if v_corto then
    -- las candidatas (las mismas condiciones que en la búsqueda de antes:
    -- su esquema, que sean función o procedimiento, que no sean de este
    -- archivo ni de lo sellado, ni de una extensión), con su nombre en
    -- minúsculas (nulo si no es un nombre de los que se buscan); y de
    -- ellas, las SECURITY DEFINER: por esas se empieza
    select coalesce(array_agg(f.oid), '{}'),
           coalesce(array_agg(case when f.proname ~ '^[[:alnum:]_]+$' then lower(f.proname::text) end), '{}'),
           coalesce(array_agg(f.oid) filter (where f.prosecdef), '{}')
      into v_c_oid, v_c_nom, v_frente
      from pg_proc f
     where f.prokind in ('f', 'p')
       and f.pronamespace in (select n2.oid from pg_namespace n2
                               where n2.nspname !~ '^pg_' and n2.nspname <> 'information_schema')
       and f.oid not in (select unnest(v_lee)) and f.oid not in (select unnest(v_c2ok))
       and not exists (select 1 from pg_depend e
                        where e.classid = 'pg_proc'::regclass and e.objid = f.oid and e.deptype = 'e');
    v_andado := '{}'; v_directo := '{}'; v_ar_de := '{}'; v_ar_a := '{}';
    while cardinality(v_frente) > 0 loop
      with x as materialized (
             select f.oid, f.prosrc,
                    regexp_replace(regexp_replace(f.prosrc, '/\*.*?\*/', ' ', 'g'), '--[^\n]*', ' ', 'g') as src,
                    exists (select 1 from pg_depend d
                             where d.classid = 'pg_proc'::regclass and d.objid = f.oid
                               and ((d.refclassid = 'pg_class'::regclass and d.refobjid in (select unnest(v_rel)))
                                    or (d.refclassid = 'pg_proc'::regclass and d.refobjid in (select unnest(v_fn_c6))))) as dep
               from pg_proc f
              where f.oid = any (v_frente)),
           -- las que leen el banco por sí mismas: la primera vuelta de antes
           dir as materialized (
             select x.oid
               from x
              where ((v_rx_pre is not null and lower(x.prosrc) ~ v_rx_pre) or x.dep)
                and ((v_rx_c is not null and x.src ~* v_rx_c)
                     or (v_rx_k is not null and x.src ~* v_rx_k)
                     or (v_rx_s is not null and regexp_replace(x.src, '''([^'']|'''')*''', ' ', 'g') ~* v_rx_s)
                     or (v_rx_f is not null and x.src ~* v_rx_f)
                     or x.dep)),
           -- a qué candidatas llama cada una: por su nombre y «(», o por dependencia
           ar as materialized (
             select x.oid as de, g.oid as a
               from x
               cross join lateral (select distinct lower(t.m[1]) as nom
                                     from regexp_matches(x.src, '[[:<:]]([a-zA-Z0-9_]+)[[:space:]]*[(]', 'g') as t(m)) k
               join unnest(v_c_oid, v_c_nom) as g(oid, nom) on g.nom = k.nom
             union
             select x.oid, d.refobjid
               from x
               join pg_depend d on d.classid = 'pg_proc'::regclass and d.objid = x.oid and d.refclassid = 'pg_proc'::regclass
              where d.refobjid in (select unnest(v_c_oid)))
      select (select coalesce(array_agg(dir.oid), '{}') from dir),
             (select coalesce(array_agg(ar.de order by ar.de, ar.a), '{}') from ar),
             (select coalesce(array_agg(ar.a order by ar.de, ar.a), '{}') from ar)
        into v_n_dir, v_n_de, v_n_a;
      v_andado := v_andado || v_frente;
      v_directo := v_directo || v_n_dir;
      v_ar_de := v_ar_de || v_n_de;
      v_ar_a := v_ar_a || v_n_a;
      v_frente := array(select distinct q.a from unnest(v_n_a) as q(a) where q.a not in (select unnest(v_andado)));
    end loop;
    -- leen el banco: las que lo leen por sí mismas y, hacia atrás, las que
    -- llaman a una que lo lee
    v_nuevas := v_directo;
    while cardinality(v_nuevas) > 0 loop
      v_lee := v_lee || v_nuevas;
      v_nuevas := array(select distinct q.de from unnest(v_ar_de, v_ar_a) as q(de, a)
                         where q.a in (select unnest(v_nuevas)) and q.de not in (select unnest(v_lee)));
    end loop;
  else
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
  end if;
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
$mx_c41$;
  execute 'revoke execute on function public.fn_banco_control(text, text[]) from public, anon, authenticated, service_role';
  execute 'grant  execute on function public.fn_banco_control(text, text[]) to authenticated';
end $mx_c41_do$;

-- ---------------------------------------------------------------------
-- 3 · EL SELLO de las huellas del banco y de las del libro, como al final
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
    perform set_config('mx_c41.sello', 'si', true);
  end if;
  if exists (select 1
               from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
               full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
                      on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    perform public.fn_libro_huellas_sellar('c6-banco.sql (arreglo C-F41 lote 3 del 20-dic-2026)');
  end if;
end $$;

-- ---------------------------------------------------------------------
-- 4 · LO QUE SE COMPRUEBA EN LA BASE. Si algo no sale como se espera,
--     se para con un error y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
do $$
declare
  c_nueva constant text := 'e361c54b2205e5838644d69b730992c4';
  v_filas text[] := '{}';
  v_ya    boolean := current_setting('mx_c41.ya', true) = 'si';
  v_sello boolean := coalesce(current_setting('mx_c41.sello', true), '') = 'si';
  v_hue   text;
  v_ok    boolean;
  v_det   text;
  v_x     text;
  v_dueno uuid;
  v_t0    timestamptz;
  v_ms    numeric;
  v_ms0   numeric := nullif(current_setting('mx_c41.ms', true), '')::numeric;
  v_jwt   text := current_setting('request.jwt.claims', true);
  v_sub   text := current_setting('request.jwt.claim.sub', true);
begin
  if public.fn_banco_version() is distinct from 2026121801 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 20-dic («el control del banco, más barato») NO se aplicó, no se tocó nada: la marca del banco quedó en %s, y es 2026121801.', public.fn_banco_version());
  end if;
  -- la función, la de hoy, con sus ajustes y sus permisos de siempre: solo con sesión (y por dentro, solo el dueño), sin ser
  -- SECURITY DEFINER
  if (select md5(replace(p.prosrc, chr(13), '')) from pg_proc p where p.oid = 'public.fn_banco_control(text,text[])'::regprocedure) is distinct from c_nueva
     or (select p.proconfig from pg_proc p where p.oid = 'public.fn_banco_control(text,text[])'::regprocedure)
        is distinct from array['search_path=public, pg_temp', 'jit=off']
     or (select p.prosecdef or p.provolatile <> 'v' from pg_proc p where p.oid = 'public.fn_banco_control(text,text[])'::regprocedure)
     or not has_function_privilege('authenticated', 'public.fn_banco_control(text,text[])', 'execute')
     or has_function_privilege('anon', 'public.fn_banco_control(text,text[])', 'execute')
     or has_function_privilege('service_role', 'public.fn_banco_control(text,text[])', 'execute')
     or (select count(*) from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = 'fn_banco_control') <> 1 then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 20-dic («el control del banco, más barato») NO se aplicó, no se tocó nada: el control del banco no quedó como debe (el de hoy, con sus permisos de siempre: solo con tu sesión). Avisa.';
  end if;
  v_filas := v_filas || case when v_ya then 'ok: ya estaba: el control del banco (fn_banco_control) ya es el de hoy; no se cambió nada'
                             else 'ok: el control del banco (fn_banco_control) es el de hoy; sigue siendo solo tuyo (ni sin sesión ni el equipo) y no es SECURITY DEFINER; ninguna función nueva' end;
  -- las huellas, selladas con lo de hoy, y las protecciones del banco y del libro en verde (ya con el control nuevo)
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from public.fn_banco_huellas() h
    full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 20-dic («el control del banco, más barato») NO se aplicó, no se tocó nada: las huellas del banco no quedaron selladas (%s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c
   where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 20-dic («el control del banco, más barato») NO se aplicó, no se tocó nada: las protecciones del banco no quedaron en verde. Lo que dicen: %s', coalesce(left(v_det, 600), 'no salió su fila'));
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
      message = format('El arreglo del 20-dic («el control del banco, más barato») NO se aplicó, no se tocó nada: las huellas del libro no quedaron selladas (%s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle::text into v_ok, v_det from public.fn_verificar_cadena() c where c.control = 'triggers';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 20-dic («el control del banco, más barato») NO se aplicó, no se tocó nada: las protecciones del libro no quedaron en verde. Lo que dicen: %s', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  if v_ya is distinct from (not v_sello) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 20-dic («el control del banco, más barato») NO se aplicó, no se tocó nada: lo que había en la base no era ni el banco de antes ni el de este arreglo, tal cual (sus huellas cambiaron de una forma que no se espera). '
                'Pega la c6-banco.sql de hoy, entera.';
  end if;
  v_filas := v_filas || format(case when v_ya then 'ok: ya tenía las huellas del banco (%s) y las del libro (%s) selladas con esto, y sus protecciones siguen en verde'
                                    else 'ok: las huellas del banco (%s) y las del libro (%s), selladas con lo de hoy, y sus protecciones en verde' end,
                               (select count(*) from public.fn_banco_huellas()), (select count(*) from public.fn_libro_huellas()));
  -- EL CONTROL DICE LO MISMO QUE ANTES, letra por letra. Como el SQL Editor (todo)...
  select count(*) || ':' || coalesce(md5(string_agg(t::text, chr(10) order by t.orden, t.vista)), '') into v_x
    from public.fn_banco_control('hoy', null) t;
  if v_x is distinct from current_setting('mx_c41.editor', true) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 20-dic («el control del banco, más barato») NO se aplicó, no se tocó nada: el control nuevo no contesta lo mismo que el de antes (pedido entero, como el SQL Editor). No debe pasar: avisa. '
                '(Si alguien usaba la app en ese momento, vuelve a pegarlo en un minuto.)';
  end if;
  -- ... y como la app, con la sesión del dueño: lo que piden el Resumen y la Bandeja
  v_x := '';
  if pg_has_role('authenticated', 'member') then
    select p.id into v_dueno from public.perfiles p where p.rol = 'dueno' and coalesce(p.activo, true) order by p.creado, p.id limit 1;
  end if;
  if v_dueno is not null then
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal2')::text, true);
    perform set_config('request.jwt.claim.sub', v_dueno::text, true);
    execute 'set local role authenticated';
    select count(*) || ':' || coalesce(md5(string_agg(t::text, chr(10) order by t.orden, t.vista)), '') into v_x
      from public.fn_banco_control('hoy', array['v_banco_saldos', 'v_banco_bandeja', 'v_conciliacion', 'v_banco_movimientos']) t;
    v_t0 := clock_timestamp();
    select v_x || '|' || count(*) || ':' || coalesce(md5(string_agg(t::text, chr(10) order by t.orden, t.vista)), '') into v_x
      from public.fn_banco_control('hoy', array['v_banco_bandeja']) t;
    v_ms := round(1000 * extract(epoch from clock_timestamp() - v_t0)::numeric);
    execute 'reset role';
    perform set_config('request.jwt.claims', coalesce(v_jwt, ''), true);
    perform set_config('request.jwt.claim.sub', coalesce(v_sub, ''), true);
  end if;
  if v_x is distinct from current_setting('mx_c41.app', true) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 20-dic («el control del banco, más barato») NO se aplicó, no se tocó nada: el control nuevo no contesta lo mismo que el de antes (pedido como el Resumen y la Bandeja, con la sesión del dueño). No debe pasar: avisa. '
                '(Si alguien usaba la app en ese momento, vuelve a pegarlo en un minuto.)';
  end if;
  v_filas := v_filas || (case
    when v_ya then format('ok: el control contesta lo mismo que al empezar (entero, y como lo piden el Resumen y la Bandeja%s)',
                          case when v_dueno is null then '; sin dueño activo en perfiles, lo segundo no se probó' else format(': ahora tarda %s ms aquí', v_ms) end)
    when v_dueno is null
    then 'ok: el control nuevo contesta lo mismo que el de antes, letra por letra (pedido entero, como el SQL Editor; no hay un dueño activo en perfiles con cuya sesión pedirlo como la app)'
    else format('ok: el control nuevo contesta lo mismo que el de antes, letra por letra: entero (como el SQL Editor) y como lo piden el Resumen y la Bandeja con tu sesión. '
                'Como lo pide la Bandeja tardaba %s ms aquí, y ahora %s ms', v_ms0, v_ms) end)::text;
  if current_setting('mx_c41.foto', true) is distinct from (select md5(concat_ws('|',
            (select count(*) || ':' || coalesce(md5(string_agg(md5(concat_ws('~', m.id, m.estado, m.asiento_id, m.casado_regla, m.estado_motivo, md5(coalesce(m.propuesta::text, '')))), '' order by m.id)), '') from public.movimientos_banco m),
            (select count(*) from public.archivos_banco),
            (select count(*) || ':' || coalesce(max(a.cadena_pos), 0) from public.asientos a),
            (select count(*) from public.asiento_lineas),
            (select count(*) from public.banco_casados),
            (select count(*) || ':' || count(*) filter (where c.estado = 'vigente') from public.cobros c),
            (select count(*) from public.facturas),
            (select count(*) from public.conciliaciones),
            (select count(*) from public.cuentas)))) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 20-dic («el control del banco, más barato») NO se aplicó, no se tocó nada: los movimientos del banco, sus cargas, los asientos, los cobros, las facturas o las conciliaciones no quedaron como estaban (¿alguien usaba la '
                'app en ese momento?). Vuelve a pegarlo en un minuto; si se repite, avisa.';
  end if;
  v_filas := v_filas || 'ok: nada de lo guardado cambió (los movimientos del banco y sus propuestas, las cargas, los asientos, los cobros, las facturas, las conciliaciones y las cuentas siguen como estaban), y la marca del banco sigue en 2026121801'::text;
  v_filas := v_filas || case when v_ya then 'ok: listo, ya estaba todo puesto. No hay que hacer nada más'
                             else 'ok: listo. No hay que hacer nada más: la app no cambia, y el Resumen y la Bandeja abren más rápido desde ya' end::text;
  perform set_config('mx_c41.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_c41.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
