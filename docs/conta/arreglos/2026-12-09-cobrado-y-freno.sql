-- =====================================================================
-- Arreglo del 9-dic-2026 (C-P3 paquete B y C-F28): «COBRADO», «PAGADA» Y EL
-- HITO DESPUÉS DEL CORTE, y EL FRENO DEL PRESTAMISTA, MÁS ESTRECHO. Para la
-- base que ya tiene pegado el lote del 5-dic (los archivos 8, 9, 10 y 11).
-- Se pega ENTERO en el SQL Editor y se ejecuta (Run) de una vez. Pegarlo dos
-- veces no cambia nada (la segunda dice «ya tenía»).
--
-- POR QUÉ (1): LO COBRADO. Desde el 1 de enero las facturas salen de la app
-- y QuickBooks, que era quien lo dejaba dicho en la ficha, no las ve. Sin
-- esto, al cobrar una factura en la Bandeja SU HITO SE QUEDABA EN «FACTURADO»
-- (y «Ya cobré» ofrecía sumar ese dinero OTRA VEZ); y un pago por el enlace
-- (Stripe) no dejaba nada dicho en la ficha.
--
-- QUÉ HACE (1):
--   a. Al cobrar una factura en la Bandeja, su hito pasa solo de «facturado»
--      a «cobrado» si su monto cuadra con el de la factura (a un dólar).
--      Nunca hacia atrás. «Deshacer» en ese cobro lo devuelve.
--   b. Lo que el libro cobra sin pasar por una tarjeta (un pago en línea) lo
--      deja dicho una rutina: al abrir la Bandeja con tu código del
--      teléfono, y en la tarea de la mañana y de la tarde (también con
--      «entra solo» apagado: apagada no registra ningún cargo; solo hace
--      esto). Deja la factura cobrada, con el día de su cobro; «Cobrado» de
--      la obra con ese dinero, UNA SOLA VEZ (si ya lo habías sumado tú, no
--      suma nada); y su hito a «cobrado». Y pone al día el hito que se
--      quedó en «facturado» con su factura ya cobrada, sin sumar nada.
--      EN UNA OBRA CON «COBRADO» ATRASADO (por detrás de lo que suman sus
--      facturas ya cobradas, de antes): la app suma SOLO el dinero nuevo de
--      la factura que marca. NO pone al día el atraso de antes: ese lo sigue
--      avisando la ficha («Cobrado no cuadra») y lo corriges tú. Y si una
--      factura que la app ya había sumado se desmarca a mano y se vuelve a
--      cobrar, no la suma otra vez (salvo que hayas bajado «Cobrado» al
--      desmarcarla: entonces sí).
--      LO QUE MARCA QUEDA APUNTADO en la Bandeja, en «Lo que la app marcó
--      sola en tus obras». Si la rutina falla, la Bandeja lo dice.
--   c. El aviso 64 de Facturación mira también el hito: la factura ya
--      marcada cuyo hito sigue como «facturado», y el hito «cobrado» de una
--      factura sin marcar que en el libro todavía debe.
--   La casilla «pagada» NO se retira: por ella se desmarca una factura si un
--   pago en línea se devuelve.
--
-- POR QUÉ Y QUÉ HACE (2): EL FRENO. El freno del prestamista del 5-dic
-- (C-F3) se levantaba con que UNA línea fuera a CUALQUIER deuda, aunque
-- fuera un centavo. Ahora solo pasa lo que reparte el movimiento ENTERO
-- entre la deuda de ESE prestamista y sus intereses, con un tope para los
-- intereses (de un préstamo dado de alta, lo que puede cobrar en dos cuotas;
-- si no, al menos la mitad va a la deuda); y lo que entra de un prestamista
-- va entero a la deuda. Lo demás no entra, y el aviso dice por qué. Se
-- contesta donde siempre: en su tarjeta de la Bandeja.
--
-- LO QUE NO TOCA: el libro (ningún asiento, ningún cobro), Stripe,
-- QuickBooks, ninguna tabla ni permiso, ni nada de lo guardado. Al pegarlo
-- no marca ninguna factura ni mueve ningún hito: eso lo hace la rutina
-- cuando abras la Bandeja (o la tarea), y abajo te dice cuántas va a marcar.
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera; si no, para con
-- MX000, no toca nada y dice qué pegar antes. AL FINAL comprueba lo que
-- arregla (sin registrar nada) y enseña filas «ok:»; si algo no sale como
-- se espera, para con MX000 y no queda nada hecho.
--
-- DESPUÉS: publicar la app (js/app.js, js/db.js y js/conta.js). No hay que
-- desplegar ninguna función ni tocar «Casar otra vez».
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
  -- función (con sus argumentos), su huella en el lote del 5-dic (c17 2026120501; la facturación del paquete A) y la de hoy.
  -- Las cuatro que son nuevas no tienen huella de antes.
  c_esperado constant text[][] := array[
    array['fn_bandeja_version()', '0d14ae64d44ba368cd03cd1dfe2ea6c9', '28d1751a27e7f8fbf21e9e5fc0b605f0'],
    array['fn_bandeja_freno_c8(uuid,jsonb)', 'ef9233842d995525c0d44ad2828c2b21', '107fc6c59894790e87d333f1d7e6c014'],
    array['fn_bandeja_hito_cobrado(bigint)', '', 'e347986bee1f2d1508ca47d10eb759f5'],
    array['fn_bandeja_cobrado_sube(text,numeric)', '', '5f85bb271a9076b2f272722592cd9628'],
    array['fn_bandeja_cobrado_tope(bigint,numeric,numeric)', '', 'b3754ac01a853eb0d8e7fa06a32304f3'],
    array['fn_bandeja_proyectos(uuid,date)', '0187d0c4cfd312c1422367d0e53afc5e', '7ce68be2a578b12fa7578649851f633e'],
    array['fn_bandeja_cobradas(jsonb)', '', '8bd4805c43e5a56646602b93717d812f'],
    array['fn_bandeja_deshacer(uuid,text,jsonb)', 'b8bea49d8bf932b90ada4bea9e23f44d', '6eb5508ffdc6cb966fdf1325693c453e'],
    array['fn_bandeja_solo(jsonb)', '1ca530936b20362c4afb687beda2aa74', 'b7c03d26c189937838bc546b5231513a'],
    array['fn_bandeja_solo_programado()', '672771014dc1bdfcc80a90bdbfdb7218', 'a577c6a6a8a167f97e3413f1b61326a6'],
    array['fn_emision_control()', '5b83b6a58ecf2c8a18ad071ff35d1d05', '419408acf86f5d213166b5c6fc832e82']];
begin
  if to_regprocedure('public.fn_bandeja_version()') is null or to_regprocedure('public.fn_bandeja_prestamista(text)') is null
     or to_regprocedure('public.fn_bandeja_control()') is null or to_regprocedure('public.fn_bandeja_usd(numeric)') is null
     or to_regprocedure('public.fn_bandeja_hacer(uuid,text,jsonb,jsonb)') is null or to_regclass('public.bandeja_config') is null
     or to_regclass('public.bandeja_hechos') is null then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 9-dic NO se aplicó, no se tocó nada: esta base no tiene la Bandeja nueva (c17-bandeja.sql) pegada.';
  end if;
  if not public.fn_desde_editor() then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 9-dic NO se aplicó, no se tocó nada: se pega en el SQL Editor de Supabase.';
  end if;
  v_ver := public.fn_bandeja_version();
  if v_ver is distinct from 2026120501 and v_ver is distinct from 2026120901 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 9-dic NO se aplicó, no se tocó nada: es para la Bandeja de la marca 2026120501, y esta base tiene '
                       'la de la %s. %s', v_ver,
                       case when v_ver > 2026120901 then 'Esa Bandeja ya trae este arreglo: no hace falta pegarlo.'
                            when v_ver < 2026120501
                            then 'Falta pegar antes el lote del 5-dic, en su orden: los archivos 8 (la tasa), 9 (la retención), 10 (el '
                                 'freno del prestamista: docs/conta/arreglos/2026-12-05-freno-prestamista.sql) y 11 (las facturas: '
                                 'docs/conta/arreglos/2026-12-05-facturas-a.sql). Este va después.'
                            else 'Avisa antes de seguir.' end);
  end if;
  foreach v_x in array array['fn_bandeja_quien()', 'fn_bandeja_num(text)', 'fn_bandeja_cuenta_llana(text)', 'fn_bandeja_recibos(jsonb)',
                             'fn_bandeja_tarifa_olvidar(jsonb,boolean)', 'fn_bandeja_contraparte(text,text,numeric,text,text)',
                             'fn_bandeja_memoria_vale(text,text,text)', 'fn_bandeja_pegado()', 'fn_banco_descasar(uuid,text)',
                             'fn_banco_casar(uuid)', 'fn_cobro_anular(uuid,text)', 'fn_fecha_miami(timestamptz)',
                             'fn_contador_clasificar(uuid,uuid,jsonb,text,boolean,uuid)', 'fn_emision_control()', 'fn_emision_ve()',
                             'fn_emision_saldo(bigint)', 'fn_emision_usd(numeric)', 'fn_emision_dia(date)', 'fn_emision_cuenta(text)',
                             'fn_emision_parece_espanol(text)', 'es_dueno()'] loop
    if to_regprocedure('public.' || v_x) is null then
      v_f := v_f || case when v_f = '' then '' else ', ' end || v_x;
    end if;
  end loop;
  foreach v_x in array array['facturas', 'facturas_cobro', 'hitos', 'finanzas_proyecto', 'cobros', 'aplicaciones_cobro', 'prestamos',
                             'cuentas', 'movimientos_banco', 'emision_documentos', 'v_emision_control', 'proyectos'] loop
    if to_regclass('public.' || v_x) is null then
      v_f := v_f || case when v_f = '' then '' else ', ' end || v_x;
    end if;
  end loop;
  if v_f <> '' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 9-dic NO se aplicó, no se tocó nada: a esta base le falta algo de lo que da por hecho (%s). '
                       'Falta pegar antes el lote del 5-dic (los archivos 8, 9, 10 y 11); si ya está pegado, avisa.', v_f);
  end if;
  -- (la facturación con su arreglo del 5-dic, el archivo 11: su detector del español es el de la última revisión)
  if not exists (select 1 from pg_proc p
                  where p.oid = to_regprocedure('public.fn_emision_parece_espanol(text)') and p.prosrc like '%bill to%') then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 9-dic NO se aplicó, no se tocó nada: la facturación de esta base no tiene su arreglo del 5-dic. Pega '
                'antes el archivo 11 (docs/conta/arreglos/2026-12-05-facturas-a.sql); este va después.';
  end if;
  -- (el freno está en la puerta de la IA de antes: el archivo 10)
  if not exists (select 1 from pg_proc p
                  where p.oid = to_regprocedure('public.fn_contador_clasificar(uuid,uuid,jsonb,text,boolean,uuid)')
                    and p.prosrc like '%fn_bandeja_freno_c8($1, $2)%') then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 9-dic NO se aplicó, no se tocó nada: el botón de antes de la IA de esta base no le pregunta a la Bandeja '
                '(le falta el freno del 5-dic). Pega antes el archivo 10 (docs/conta/arreglos/2026-12-05-freno-prestamista.sql).';
  end if;
  -- (las huellas de lo que este arreglo cambia: sin espacios ni saltos de línea, para que no dependan de cómo se pegó)
  for v_i in 1 .. array_length(c_esperado, 1) loop
    select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) into v_h
      from pg_proc p where p.oid = to_regprocedure('public.' || c_esperado[v_i][1]);
    if v_h is null and c_esperado[v_i][2] = '' then
      v_vie := v_vie + 1;
    elsif v_h is null then
      v_mal := v_mal || format('%s%s no está', case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1]);
    elsif v_h = c_esperado[v_i][3] then
      v_nue := v_nue + 1;
    elsif v_h = c_esperado[v_i][2] then
      v_vie := v_vie + 1;
    else
      v_mal := v_mal || format('%s%s no es la del lote del 5-dic ni la de hoy (su huella es %s)',
                               case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1], v_h);
    end if;
  end loop;
  if v_mal <> '' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 9-dic NO se aplicó, no se tocó nada: %s. Alguien las cambió, y este arreglo las pisaría. Avisa '
                       'antes de seguir; si el cambio es bueno, se pegan la c17-bandeja.sql y la c11-emision.sql de hoy, enteras.', v_mal);
  end if;
  -- (la marca dice lo mismo que las funciones de la Bandeja)
  if (v_ver = 2026120901) is distinct from (to_regprocedure('public.fn_bandeja_cobradas(jsonb)') is not null) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 9-dic NO se aplicó, no se tocó nada: la Bandeja dice que es de la marca %s, pero sus funciones no '
                       'son las de esa marca. Pega la c17-bandeja.sql de hoy, entera.', v_ver);
  end if;
  -- (ninguna función de la Bandeja es SECURITY DEFINER ni es de anon: lo que este arreglo deja tampoco)
  select string_agg(p.proname, ', ' order by p.proname) into v_x
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%'
     and (p.prosecdef or has_function_privilege('anon', p.oid, 'execute'));
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 9-dic NO se aplicó, no se tocó nada: los permisos de la Bandeja no están como los deja su archivo '
                       '(%s). Eso va antes: pega la c17-bandeja.sql de hoy, entera.', left(v_x, 400));
  end if;
  perform set_config('mx_pb.ya', case when v_vie = 0 then 'ya' else 'antes' end, true);
  -- la foto de lo guardado, para comprobar al final que nada cambió; y los cuadres de antes
  -- (la consulta de la foto se guarda para repetirla igual al final)
  perform set_config('mx_pb.foto_sql', $q$
    select md5(concat_ws('|',
      (select count(*) || ':' || coalesce(md5(string_agg(concat_ws('~', f.id, f.pagada, f.cobrado, f.cobrada_el, f.hito_id, f.estado), ',' order by f.id)), '')
         from public.facturas f),
      (select count(*) || ':' || coalesce(md5(string_agg(concat_ws('~', h.id, h.estado, h.monto), ',' order by h.id)), '') from public.hitos h),
      (select count(*) || ':' || coalesce(md5(string_agg(concat_ws('~', fp.proyecto_id, fp.cobrado, fp.contrato), ',' order by fp.proyecto_id)), '')
         from public.finanzas_proyecto fp),
      (select count(*) || ':' || coalesce(md5(string_agg(m.id::text || m.estado || coalesce(m.asiento_id::text, '') || coalesce(m.casado_clase, ''), ',' order by m.id)), '')
         from public.movimientos_banco m),
      (select count(*) || ':' || coalesce(max(a.creado_el)::text, '') from public.asientos a),
      (select count(*) || ':' || coalesce(md5(string_agg(k.id::text || k.estado, ',' order by k.id)), '') from public.cobros k),
      (select count(*) || ':' || coalesce(md5(string_agg(b.id::text || coalesce(b.deshecho_el::text, ''), ',' order by b.id)), '')
         from public.bandeja_hechos b),
      (select md5(g::text) from public.bandeja_config g where g.id = 1)))$q$, true);
  execute current_setting('mx_pb.foto_sql') into v_x;
  perform set_config('mx_pb.foto', v_x, true);
  perform set_config('mx_pb.cuadres', concat_ws('|',
    (select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok),
    (select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') from public.v_emision_control k where k.nivel = 'cuadre' and not k.ok)), true);
end $$;

-- ---------------------------------------------------------------------
-- 2 · LA BANDEJA NUEVA: lo de la c17-bandeja.sql de hoy, tal cual: la
--     marca, el freno (C-F28), el hito y «Cobrado» al cobrar (con su tope
--     en una obra atrasada: fn_bandeja_cobrado_tope), la rutina de
--     lo que el libro cobró sin pasar por una tarjeta (que deja escrito lo
--     que marca), Deshacer, la rutina que la llama y la tarea de la base
--     (que la corre aunque «entra solo» esté apagado).
-- ---------------------------------------------------------------------
create or replace function public.fn_bandeja_version() returns bigint
language sql immutable
set search_path = public, pg_temp
as $$ select 2026120901::bigint $$;
revoke execute on function public.fn_bandeja_version() from public, anon, service_role;
grant  execute on function public.fn_bandeja_version() to authenticated;
comment on function public.fn_bandeja_version() is 'c17: la marca de la versión pegada de c17-bandeja.sql.';

create or replace function public.fn_bandeja_freno_c8(p_movimiento uuid, p_lineas jsonb) returns text
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  m     movimientos_banco;
  pr    jsonb;
  p     prestamos;
  v_deu text[];           -- las cuentas de la deuda de ese prestamista
  v_int text;             -- su cuenta de intereses
  v_abs numeric;
  v_n   int;              -- las líneas
  v_sm  int;              -- las que no dicen un monto que se lea
  v_nd  int;              -- las que van a su deuda
  v_d   numeric;          -- lo que va a su deuda
  v_i   numeric;          -- lo que va a sus intereses
  v_ot  text;             -- las demás cuentas, en llano
  v_op  boolean;          -- alguna de las demás es otra deuda (un pasivo)
  v_max numeric;
  v_mal text;
  c_d constant text := ' No se registró nada. Se contesta en la tarjeta nueva de ese movimiento, en la Bandeja: ahí, si de verdad es otra '
                       'cosa, lo eliges en la lista y te pregunto por qué. Si ahora no te sale así, vuelve a abrir la Bandeja en un rato.';
begin
  select * into m from movimientos_banco where id = p_movimiento;
  if not found or m.estado <> 'pendiente' or m.monto = 0 then
    return null;
  end if;
  pr := fn_bandeja_prestamista(m.desc_norm);
  if pr is null then
    return null;
  end if;
  v_abs := abs(m.monto);
  -- LA DEUDA DE ESE PRESTAMISTA Y SUS INTERESES
  if pr->>'por' = 'linea' then
    select array[coalesce(nullif(btrim(y.y->>'cuenta'), ''), '2510')], coalesce(nullif(btrim(y.y->>'cuenta_interes'), ''), '7100')
      into v_deu, v_int
      from bandeja_config g cross join lateral jsonb_array_elements(g.lineas) as y(y)
     where g.id = 1 and coalesce(y.y->>'activa', 'true') = 'true' and lower(y.y->>'nombre') = lower(pr->>'prestamista')
     limit 1;
  elsif pr->>'prestamo_id' is not null then
    select * into p from prestamos where id = (pr->>'prestamo_id')::uuid;
    if found then
      v_deu := array_remove(array[p.cuenta, p.cuenta_largo], null);
      v_int := p.cuenta_interes;
    end if;
  end if;
  v_deu := coalesce(v_deu, array[coalesce(nullif(btrim(pr->>'cuenta'), ''), '2540')]);
  v_int := coalesce(v_int, '7100');
  -- LAS LÍNEAS (lo que no es una lista no tiene líneas): cuánto va a su deuda, cuánto a sus intereses y qué va a otra cuenta
  select count(*), count(*) filter (where z.monto is null), count(*) filter (where z.cuenta = any (v_deu)),
         coalesce(sum(z.monto) filter (where z.cuenta = any (v_deu)), 0),
         coalesce(sum(z.monto) filter (where z.cuenta = v_int and z.cuenta <> all (v_deu)), 0),
         string_agg(distinct coalesce(fn_bandeja_cuenta_llana(z.cuenta), 'una cuenta que no se lee'), ', ')
           filter (where z.cuenta <> all (v_deu) and z.cuenta <> v_int),
         coalesce(bool_or(k.tipo = 'pasivo') filter (where z.cuenta <> all (v_deu) and z.cuenta <> v_int), false)
    into v_n, v_sm, v_nd, v_d, v_i, v_ot, v_op
    from (select btrim(coalesce(x->>'cuenta', '')) as cuenta,
                 case when replace(btrim(coalesce(x->>'monto', '')), ',', '') ~ '^[0-9]{1,12}(\.[0-9]{1,2})?$'
                      then replace(btrim(x->>'monto'), ',', '')::numeric
                      -- (una sola línea sin monto es el movimiento entero: así las manda c8)
                      when nullif(btrim(coalesce(x->>'monto', '')), '') is null and count(*) over () = 1 then v_abs end as monto
            from jsonb_array_elements(case when jsonb_typeof(p_lineas) = 'array' then p_lineas else '[]'::jsonb end) x) z
    left join cuentas k on k.codigo = z.cuenta;
  if v_nd > 0 and v_ot is null and v_sm = 0 and v_d > 0 and v_d + v_i = v_abs then
    if m.monto > 0 then
      v_mal := case when v_i > 0 then format('%s irían a intereses, y el dinero que entra de un prestamista sube la deuda entero', fn_bandeja_usd(v_i)) end;
    elsif p.id is not null then
      v_max := round(p.saldo_inicial * p.tasa_anual / 100 / p.cuotas_al_anio * 2, 2);
      v_mal := case when v_i > v_max and p.tasa_anual = 0
                    then format('%s irían a intereses, y ese préstamo está dado de alta sin intereses (tasa 0)', fn_bandeja_usd(v_i))
                    when v_i > v_max
                    then format('%s irían a intereses, y ese préstamo (se debían %s, al %s %% al año) no cobra más de %s ni en dos cuotas',
                                fn_bandeja_usd(v_i), fn_bandeja_usd(p.saldo_inicial), trim_scale(p.tasa_anual), fn_bandeja_usd(v_max)) end;
    else
      v_mal := case when v_d * 2 < v_abs
                    then format('a la deuda irían solo %s de %s, menos de la mitad, y lo demás a intereses', fn_bandeja_usd(v_d), fn_bandeja_usd(v_abs)) end;
    end if;
    if v_mal is null then
      return null;
    end if;
  elsif v_nd > 0 or v_op then
    -- algo va a una deuda, pero no como corresponde
    v_mal := case when v_ot is not null and v_nd = 0 then format('iría a %s, que no es la deuda de ese prestamista', v_ot)
                  when v_ot is not null then format('una parte iría a %s, que no es la deuda de ese prestamista ni sus intereses', v_ot)
                  when v_sm > 0 then 'no dice cuánto va a cada cuenta'
                  when v_d <= 0 then 'nada baja la deuda'
                  else format('las líneas suman %s y el movimiento es de %s', fn_bandeja_usd(v_d + v_i), fn_bandeja_usd(v_abs)) end;
  end if;
  if v_mal is not null then
    -- (C-F28) algo va a una deuda, pero no reparte el movimiento entre la de ese prestamista y sus intereses
    if m.monto < 0 and pr->>'por' = 'linea' then
      return format('El banco dice que este dinero va a tu línea de crédito de %s: es un pago de la línea —lo que baja la deuda va a su '
                    'cuenta y sus intereses a la suya—, y por aquí no quedaría así: %s.', pr->>'prestamista', v_mal) || c_d;
    elsif m.monto < 0 then
      return format('El banco dice que este dinero va a %s, un prestamista%s: es la cuota de un préstamo —una parte baja la deuda y otra '
                    'son intereses—, y por aquí no quedaría así: %s.',
                    pr->>'prestamista', case when (pr->>'conocido')::boolean then ' que ya tienes dado de alta' else '' end, v_mal) || c_d;
    elsif pr->>'por' = 'linea' then
      return format('El banco dice que este dinero viene de tu línea de crédito de %s: es una deuda, y por aquí no quedaría así: %s.',
                    pr->>'prestamista', v_mal) || c_d;
    end if;
    return format('El banco dice que este dinero lo deposita %s, un prestamista%s: es una deuda, y por aquí no quedaría así: %s.',
                  pr->>'prestamista', case when (pr->>'conocido')::boolean then ' que ya tienes dado de alta' else '' end, v_mal) || c_d;
  end if;
  -- ninguna línea toca una deuda: todo a un gasto, a un costo, a un activo o a lo del dueño
  if m.monto < 0 and pr->>'por' = 'linea' then
    return format('El banco dice que este dinero va a tu línea de crédito de %s: es un pago de la línea —lo que baja la deuda no es un '
                  'gasto, y sus intereses se dicen en su tarjeta—, y por aquí entraría entero como un gasto, como algo tuyo o como un '
                  'pago por trabajo.', pr->>'prestamista') || c_d;
  elsif m.monto < 0 then
    return format('El banco dice que este dinero va a %s, un prestamista%s: es la cuota de un préstamo —una parte baja la deuda y otra '
                  'son intereses—, y por aquí entraría entera como un gasto, como algo tuyo o como un pago por trabajo.',
                  pr->>'prestamista', case when (pr->>'conocido')::boolean then ' que ya tienes dado de alta' else '' end) || c_d;
  elsif pr->>'por' = 'linea' then
    return format('El banco dice que este dinero viene de tu línea de crédito de %s: es una deuda, y por aquí entraría como otra cosa.',
                  pr->>'prestamista') || c_d;
  end if;
  return format('El banco dice que este dinero lo deposita %s, un prestamista%s: es una deuda, y por aquí entraría como otra cosa.',
                pr->>'prestamista', case when (pr->>'conocido')::boolean then ' que ya tienes dado de alta' else '' end) || c_d;
end $$;
revoke execute on function public.fn_bandeja_freno_c8(uuid, jsonb) from public, anon, authenticated, service_role;
comment on function public.fn_bandeja_freno_c8(uuid, jsonb) is 'c17: (C-F3) lo que la puerta de la IA de antes (c8: fn_contador_clasificar) pregunta antes de registrar: si el movimiento pendiente es de un prestamista (fn_bandeja_prestamista), deja pasar (nulo) solo lo que reparte el movimiento entero entre la deuda de ese prestamista y sus intereses (C-F28: todas las líneas a esas cuentas, al centavo; lo que sale, con un tope de intereses o al menos la mitad a la deuda; lo que entra, entero a la deuda); si no, el texto del freno, en llano (c8 lo lanza como MX008 y no registra). Por esa puerta no se levanta: se contesta en la tarjeta de la Bandeja, que pide el porqué después de leerlo. No es de la API; solo lee.';

create or replace function public.fn_bandeja_hito_cobrado(p_factura bigint) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  f record;
  h record;
begin
  perform fn_bandeja_quien();
  select x.id, x.hito_id, x.monto, coalesce(x.pagada, false) as pagada, coalesce(x.estado, 'emitida') as estado
    into f from facturas x where x.id = p_factura;
  if not found or f.hito_id is null or not f.pagada or f.estado = 'anulada' or f.monto is null then
    return null;
  end if;
  select y.id, y.estado, y.monto into h from hitos y where y.id = f.hito_id for update;
  if not found or h.estado is distinct from 'facturado' or h.monto is null or abs(round(f.monto, 2) - round(h.monto, 2)) > 1 then
    return null;
  end if;
  update hitos set estado = 'cobrado' where id = h.id and estado = 'facturado';
  if not found then
    return null;
  end if;
  return jsonb_build_object('id', h.id, 'antes', 'facturado');
end $$;
revoke execute on function public.fn_bandeja_hito_cobrado(bigint) from public, anon, service_role;
grant  execute on function public.fn_bandeja_hito_cobrado(bigint) to authenticated;
comment on function public.fn_bandeja_hito_cobrado(bigint) is 'c17: (C-P3 paquete B) el hito de una factura que ya está marcada cobrada pasa de «facturado» a «cobrado» si su monto cuadra con el de la factura a ±$1 (la regla de la función de QuickBooks). Nunca hacia atrás: uno cobrado o pendiente no se toca. No suma nada a «Cobrado». Devuelve {id, antes} o nulo. Solo el dueño, con su sesión.';

create or replace function public.fn_bandeja_cobrado_sube(p_proyecto text, p_tope numeric) returns numeric
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_cob numeric;
  v_obj numeric;
  v_sum numeric := 0;
begin
  perform fn_bandeja_quien();
  select fp.cobrado into v_cob from finanzas_proyecto fp where fp.proyecto_id = p_proyecto and fp.contrato is not null for update;
  if found then
    select coalesce(sum(case when coalesce(f2.pagada, false) then coalesce(f2.monto, 0) else coalesce(f2.cobrado, 0) end), 0) into v_obj
      from facturas f2
     where f2.proyecto_id = p_proyecto and f2.num is distinct from '1110' and coalesce(f2.estado, 'emitida') <> 'anulada';
    v_sum := least(greatest(v_obj - coalesce(v_cob, 0), 0), greatest(coalesce(p_tope, 0), 0));
    if v_sum > 0 then
      update finanzas_proyecto set cobrado = round(coalesce(cobrado, 0) + v_sum, 2) where proyecto_id = p_proyecto;
    end if;
  end if;
  return v_sum;
end $$;
revoke execute on function public.fn_bandeja_cobrado_sube(text, numeric) from public, anon, service_role;
grant  execute on function public.fn_bandeja_cobrado_sube(text, numeric) to authenticated;
comment on function public.fn_bandeja_cobrado_sube(text, numeric) is 'c17: sube «Cobrado» de una obra con contrato (finanzas_proyecto.cobrado) lo que falte para llegar a lo que sus facturas dicen cobrado (las marcadas, enteras; las demás, su abono; sin la #1110 ni las anuladas), y nunca más que el tope (fn_bandeja_cobrado_tope): si ya estaba contado, nada. Devuelve lo que sumó. Solo el dueño, con su sesión.';

create or replace function public.fn_bandeja_cobrado_tope(p_factura bigint, p_dinero numeric, p_abono numeric) returns numeric
language plpgsql
set search_path = public, pg_temp
as $$
declare
  f      record;
  v_cob  numeric;
  v_obj  numeric;
  v_base numeric;
  v_sum  numeric;
  v_que  numeric;
begin
  perform fn_bandeja_quien();
  if coalesce(p_dinero, 0) <= 0 then
    return 0;
  end if;
  select x.proyecto_id, coalesce(x.pagada, false) as pagada,
         case when coalesce(x.pagada, false) then coalesce(x.monto, 0) else coalesce(x.cobrado, 0) end as dice
    into f from facturas x where x.id = p_factura;
  if not found then
    return p_dinero;
  end if;
  select coalesce(fp.cobrado, 0) into v_cob from finanzas_proyecto fp where fp.proyecto_id = f.proyecto_id and fp.contrato is not null;
  if not found then
    return p_dinero;
  end if;
  -- lo que dicen cobrado las facturas de la obra, ya con esta marcada
  select coalesce(sum(case when coalesce(f2.pagada, false) then coalesce(f2.monto, 0) else coalesce(f2.cobrado, 0) end), 0) into v_obj
    from facturas f2
   where f2.proyecto_id = f.proyecto_id and f2.num is distinct from '1110' and coalesce(f2.estado, 'emitida') <> 'anulada';
  -- AL DÍA con las demás facturas: la regla de siempre es exacta; el tope, todo su dinero
  if v_cob >= v_obj - f.dice then
    return p_dinero;
  end if;
  -- ATRASADA: su dinero nuevo (lo cobrado menos el abono que la ficha ya le tenía contado)
  v_base := greatest(p_dinero - coalesce(p_abono, 0), 0);
  -- y lo que esta capa recuerda: su última marca en pie que sumó (un registro sin deshacer, o el rastro de la rutina)
  if f.pagada then
    select t.sumado, t.quedo into v_sum, v_que
      from (select (y->>'sumado')::numeric as sumado, (y->>'cobrado_obra')::numeric as quedo, o.el
              from bandeja_hechos o
             cross join lateral jsonb_array_elements(case when jsonb_typeof(o.datos->'marcadas') = 'array'
                                                          then o.datos->'marcadas' else '[]'::jsonb end) y
             where o.deshecho_el is null and y->>'id' = p_factura::text and y->>'que' = 'cobrada'
               and y ? 'sumado' and y ? 'cobrado_obra'
            union all
            select (y->>'sumado')::numeric, (y->>'cobrado_obra')::numeric, (y->>'el')::timestamptz
              from bandeja_config g
             cross join lateral jsonb_array_elements(case when jsonb_typeof(g.solo_ultimo->'cobradas') = 'array'
                                                          then g.solo_ultimo->'cobradas' else '[]'::jsonb end) y
             where g.id = 1 and y->>'id' = p_factura::text and y->>'que' = 'cobrada' and not (y ? 'deshecho_el')
               and y ? 'sumado' and y ? 'cobrado_obra') t
     order by t.el desc nulls last
     limit 1;
    if found and coalesce(v_sum, 0) > 0 and v_que is not null then
      if v_cob >= v_que then
        -- «Cobrado» no ha bajado de como quedó entonces: aquello sigue dentro
        v_base := greatest(v_base - v_sum, 0);
      else
        -- bajó (Edgar lo restó al desmarcarla): vuelve, aunque el abono se quedara puesto
        v_base := greatest(v_base, least(v_sum, p_dinero));
      end if;
    end if;
  end if;
  return v_base;
end $$;
revoke execute on function public.fn_bandeja_cobrado_tope(bigint, numeric, numeric) from public, anon, service_role;
grant  execute on function public.fn_bandeja_cobrado_tope(bigint, numeric, numeric) to authenticated;
comment on function public.fn_bandeja_cobrado_tope(bigint, numeric, numeric) is 'c17: (C-P3 paquete B, segunda revisión) el tope de lo que una factura recién marcada puede subir a «Cobrado» de su obra. Obra al día con las demás facturas: todo su dinero en el libro. Obra atrasada: solo su DINERO NUEVO (lo cobrado menos el abono que la ficha ya le tenía; menos lo que esta capa ya sumó por ella si «Cobrado» no ha bajado desde entonces; si bajó, eso vuelve). Solo lee. Solo el dueño, con su sesión.';

create or replace function public.fn_bandeja_proyectos(p_cobro uuid, p_fecha date) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  r       record;
  v_marc  jsonb := '[]'::jsonb;
  v_que   text;
  v_sum   numeric;
  v_hito  jsonb;
  v_tope  numeric;
  v_obra  numeric;
begin
  perform fn_bandeja_quien();
  for r in select f.id, f.num, f.proyecto_id, f.monto, coalesce(f.pagada, false) as pagada, f.cobrada_el, f.cobrado,
                  coalesce(fc.saldo_libro, 0) as saldo_libro, coalesce(fc.cobrado_libro, 0) as cobrado_libro, x.aplicado
             from (select a.factura_id, sum(a.monto) as aplicado from aplicaciones_cobro a
                    where a.cobro_id = p_cobro and a.factura_id is not null group by a.factura_id) x
             join facturas f on f.id = x.factura_id
             join facturas_cobro fc on fc.id = f.id
            where coalesce(fc.estado, 'emitida') <> 'anulada' and not coalesce(f.pagada, false)
            order by f.id loop
    if r.saldo_libro <= 0 then
      update facturas
         set pagada = true, cobrada_el = coalesce(cobrada_el, (p_fecha + time '12:00') at time zone 'America/New_York')
       where id = r.id;
      v_que := 'cobrada';
    elsif r.cobrado_libro > coalesce(r.cobrado, 0) then
      update facturas set cobrado = r.cobrado_libro where id = r.id;
      v_que := 'abono';
    else
      continue;
    end if;
    -- (segunda revisión) el tope: lo que aplicó este cobro y, en una obra atrasada, solo el dinero nuevo de esta factura
    v_sum := 0;
    v_obra := null;
    if r.num is distinct from '1110' then
      v_tope := least(r.aplicado, fn_bandeja_cobrado_tope(r.id, r.cobrado_libro, r.cobrado));
      v_sum := fn_bandeja_cobrado_sube(r.proyecto_id, v_tope);
      if v_sum > 0 then
        select fp.cobrado into v_obra from finanzas_proyecto fp where fp.proyecto_id = r.proyecto_id;
      end if;
    end if;
    -- (C-P3 paquete B) el hito de la que quedó cobrada: de «facturado» a «cobrado», si cuadra
    v_hito := case when v_que = 'cobrada' then fn_bandeja_hito_cobrado(r.id) end;
    v_marc := v_marc || jsonb_strip_nulls(jsonb_build_object(
                'id', r.id, 'num', r.num, 'que', v_que, 'proyecto_id', r.proyecto_id, 'sumado', nullif(v_sum, 0),
                'cobrado_obra', v_obra, 'hito', v_hito,
                'antes', jsonb_build_object('pagada', r.pagada, 'cobrada_el', r.cobrada_el, 'cobrado', r.cobrado)));
  end loop;
  return v_marc;
end $$;
revoke execute on function public.fn_bandeja_proyectos(uuid, date) from public, anon, service_role;
grant  execute on function public.fn_bandeja_proyectos(uuid, date) to authenticated;
comment on function public.fn_bandeja_proyectos(uuid, date) is 'c17: lo que un cobro del libro deja dicho en Proyectos: la factura sin saldo queda cobrada (y su hito, si cuadra, pasa de facturado a cobrado), la pagada a cuenta con su abono, y «Cobrado» del proyecto sube lo que haga falta. Devuelve lo que cambió y cómo estaba (para deshacerlo).';

create or replace function public.fn_bandeja_cobradas(p jsonb default '{}'::jsonb) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  r       record;
  v_marc  jsonb := '[]'::jsonb;
  v_hit   jsonb := '[]'::jsonb;
  v_ids   bigint[] := '{}';
  v_fecha date;
  v_sum   numeric;
  v_hito  jsonb;
  v_ms    numeric;
  v_fin   timestamptz;
  v_comp  boolean := true;
  v_k     int := 0;
  v_cor   text := case when p->>'corrio' = 'rutina' then 'rutina' else 'pantalla' end;
  v_el    timestamptz := clock_timestamp();
  v_ras   jsonb;
  v_tope  numeric;
  v_obra  numeric;
begin
  perform fn_bandeja_quien();
  v_ms := least(greatest(coalesce(fn_bandeja_num(p->>'ms'), 1500), 100), 25000);
  v_fin := clock_timestamp() + make_interval(secs => v_ms / 1000.0);
  -- 1. las cobradas enteras en el libro, por sus cobros, y sin marcar en la ficha. (9-dic, revisión) UNA sola consulta: la vista
  -- de lo cobrado se calcula una vez para todas, y el bucle recorre SOLO las que califican. Antes se preguntaba a la vista por
  -- cada factura abierta (cada pregunta recorre las líneas de todas las facturas del libro), y si el reloj cortaba, la pasada
  -- siguiente empezaba otra vez por las mismas que no califican: con muchas abiertas, las recién pagadas no llegaban nunca
  for r in select f.id, f.num, f.proyecto_id, f.cobrada_el, f.cobrado, coalesce(c.cobrado_libro, 0) as cob
             from facturas f
             join facturas_cobro c on c.id = f.id
            where not coalesce(f.pagada, false) and coalesce(f.estado, 'emitida') = 'emitida' and f.contabilizado_en is not null
              and f.monto > 0
              and coalesce(c.saldo_cxc, 0) = 0 and coalesce(c.saldo_retencion, 0) = 0 and coalesce(c.cobrado_libro, 0) > 0
              and coalesce(c.cobrado_libro, 0) + coalesce(c.descuento_libro, 0) = round(f.monto, 2)
            order by f.id loop
    if v_k > 0 and clock_timestamp() > v_fin then
      v_comp := false;
      exit;
    end if;
    v_k := v_k + 1;
    select max(coalesce(a.fecha, k.fecha)) into v_fecha
      from aplicaciones_cobro a join cobros k on k.id = a.cobro_id
     where a.factura_id = r.id and k.estado = 'vigente';
    update facturas
       set pagada = true,
           cobrada_el = coalesce(cobrada_el, (coalesce(v_fecha, fn_fecha_miami(now())) + time '12:00') at time zone 'America/New_York')
     where id = r.id and not coalesce(pagada, false);
    continue when not found;
    v_ids := v_ids || r.id;
    -- (segunda revisión) el tope, en una obra atrasada, es solo el dinero nuevo de esta factura (antes, todo lo cobrado)
    v_sum := 0;
    v_obra := null;
    if r.num is distinct from '1110' then
      v_tope := fn_bandeja_cobrado_tope(r.id, r.cob, r.cobrado);
      v_sum := fn_bandeja_cobrado_sube(r.proyecto_id, v_tope);
      if v_sum > 0 then
        select fp.cobrado into v_obra from finanzas_proyecto fp where fp.proyecto_id = r.proyecto_id;
      end if;
    end if;
    v_hito := fn_bandeja_hito_cobrado(r.id);
    v_marc := v_marc || jsonb_strip_nulls(jsonb_build_object(
                'id', r.id, 'num', r.num, 'proyecto_id', r.proyecto_id, 'sumado', nullif(v_sum, 0), 'cobrado_obra', v_obra, 'hito', v_hito,
                'antes', jsonb_build_object('pagada', false, 'cobrada_el', r.cobrada_el, 'cobrado', r.cobrado)));
  end loop;
  -- 2. el hito que se quedó atrás: su factura ya está marcada y el libro la tiene cobrada entera igual (una sola consulta, también)
  if v_comp then
    for r in select f.id, f.num, f.proyecto_id
               from facturas f
               join hitos h on h.id = f.hito_id
               join facturas_cobro c on c.id = f.id
              where coalesce(f.pagada, false) and coalesce(f.estado, 'emitida') = 'emitida' and f.contabilizado_en is not null
                and f.monto > 0 and h.estado = 'facturado' and abs(round(f.monto, 2) - round(h.monto, 2)) <= 1
                and f.id <> all (v_ids)
                and coalesce(c.saldo_cxc, 0) = 0 and coalesce(c.saldo_retencion, 0) = 0 and coalesce(c.cobrado_libro, 0) > 0
                and coalesce(c.cobrado_libro, 0) + coalesce(c.descuento_libro, 0) = round(f.monto, 2)
              order by f.id loop
      if v_k > 0 and clock_timestamp() > v_fin then
        v_comp := false;
        exit;
      end if;
      v_k := v_k + 1;
      v_hito := fn_bandeja_hito_cobrado(r.id);
      continue when v_hito is null;
      v_hit := v_hit || jsonb_build_object('id', r.id, 'num', r.num, 'proyecto_id', r.proyecto_id, 'hito', v_hito);
    end loop;
  end if;
  -- 3. (9-dic, revisión) EL RASTRO: lo que esta pasada dejó dicho queda escrito en bandeja_config.solo_ultimo → «cobradas» (las
  -- últimas 100: {el, corrio, que: cobrada | hito, id, num, proyecto_id, sumado, cobrado_obra, hito: {id, antes}}), corra desde
  -- la pantalla o desde la tarea. Lo enseña la Bandeja y lo consultan fn_bandeja_deshacer y fn_bandeja_cobrado_tope
  if v_marc <> '[]'::jsonb or v_hit <> '[]'::jsonb then
    -- (segunda revisión) la fila se TOMA antes de leer el rastro: dos pasadas a la vez no se pisan
    perform 1 from bandeja_config g where g.id = 1 for update;
    select coalesce(jsonb_agg(z.e order by z.n), '[]'::jsonb) into v_ras
      from (select y.e, y.n, row_number() over (order by y.n desc) as rn
              from (select e, n from jsonb_array_elements(
                             (select case when jsonb_typeof(g.solo_ultimo->'cobradas') = 'array' then g.solo_ultimo->'cobradas'
                                          else '[]'::jsonb end from bandeja_config g where g.id = 1)) with ordinality as o(e, n)
                    union all
                    select (e - 'antes') || jsonb_build_object('el', v_el, 'corrio', v_cor, 'que', 'cobrada'), 100000 + n
                      from jsonb_array_elements(v_marc) with ordinality as o(e, n)
                    union all
                    select e || jsonb_build_object('el', v_el, 'corrio', v_cor, 'que', 'hito'), 200000 + n
                      from jsonb_array_elements(v_hit) with ordinality as o(e, n)) y) z
     where z.rn <= 100;
    perform set_config('mx_bandeja.escribe', 'bandeja_config', true);
    update bandeja_config g
       set solo_ultimo = coalesce(case when jsonb_typeof(g.solo_ultimo) = 'object' then g.solo_ultimo end, '{}'::jsonb)
                         || jsonb_build_object('cobradas', v_ras)
     where g.id = 1;
    perform set_config('mx_bandeja.escribe', '', true);
  end if;
  return jsonb_build_object('marcadas', v_marc, 'hitos', v_hit, 'completo', v_comp);
end $$;
revoke execute on function public.fn_bandeja_cobradas(jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_cobradas(jsonb) to authenticated;
comment on function public.fn_bandeja_cobradas(jsonb) is 'c17: (C-P3 paquete B) LO QUE EL LIBRO YA COBRÓ ENTERO Y LA FICHA NO DICE (un pago en línea, un anticipo aplicado: no pasan por una tarjeta): cada factura emitida y en el libro, cobrada entera por sus cobros y sin marcar, queda cobrada, «Cobrado» de su obra sube lo que falte (nunca dos veces; en una obra atrasada, nunca más que el dinero nuevo de esa factura) y su hito pasa a cobrado si cuadra; y el hito que se quedó en facturado con su factura ya cobrada, a cobrado. La llama fn_bandeja_solo. Devuelve {marcadas, hitos, completo}. Solo el dueño, con su sesión.';

create or replace function public.fn_bandeja_deshacer(p_hecho uuid, p_motivo text, p_opciones jsonb default '{}'::jsonb) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_quien uuid;
  op      jsonb := case when jsonb_typeof(p_opciones) = 'object' then p_opciones else '{}'::jsonb end;
  h       bandeja_hechos;
  m       movimientos_banco;
  v_res   jsonb;
  x       jsonb;
  v_cobro uuid;
  v_rep   uuid;
  v_anul  boolean := false;
  v_sl    numeric;
  v_cl    numeric;
  v_ia    jsonb;
  v_apag  text;
  v_olv   text;
  v_ok    boolean;
  v_a0    numeric;
  v_a1    numeric;
  v_baja  numeric;
  v_p0    boolean;
  v_mot   text := nullif(btrim(regexp_replace(coalesce(p_motivo, ''), '\s+', ' ', 'g')), '');
begin
  v_quien := fn_bandeja_quien();
  if v_mot is null or length(v_mot) < 3 then
    raise exception using errcode = '22023', message = 'Deshacer dice por qué (queda escrito).';
  end if;
  select * into h from bandeja_hechos where id = p_hecho;
  if not found then
    raise exception using errcode = '22023', message = 'Eso no está entre lo que la Bandeja registró.';
  end if;
  perform pg_advisory_xact_lock(820261121, hashtext('bandeja:' || h.movimiento_id::text));
  select * into h from bandeja_hechos where id = p_hecho;
  if h.deshecho_el is not null then
    raise exception using errcode = 'MX008', message = 'Eso ya estaba deshecho.';
  end if;
  select * into m from movimientos_banco where id = h.movimiento_id;
  if found and m.estado <> 'pendiente' and m.asiento_id is not distinct from h.asiento_id then
    -- lo de la IA (c8) aprobado con este asiento: al reversarlo queda sin asiento vivo, y lo cierra la pantalla
    select jsonb_agg(q.id order by q.creado_el) into v_ia
      from contador_propuestas q
     where q.movimiento_id = m.id and q.asiento_id = h.asiento_id and q.estado in ('aprobada', 'editada');
    v_cobro := case when m.casado_clase = 'cobro' and coalesce(m.casado_ref, '') ~ '^[0-9a-fA-F-]{36}$' then m.casado_ref::uuid end;
    -- el pago a la cuadrilla que repartió c10: por la puerta de c10 (ella des-casa por c6 y deja su reparto deshecho)
    if to_regclass('public.jornal_repartos') is not null and to_regprocedure('public.fn_jornal_deshacer(uuid,text)') is not null then
      execute 'select r.id from public.jornal_repartos r where r.movimiento_id = $1 and r.asiento_id = $2 and r.estado = ''aplicado'' '
              'order by r.creado_el desc limit 1' into v_rep using m.id, h.asiento_id;
    end if;
    if v_rep is not null then
      execute 'select public.fn_jornal_deshacer($1, $2)' into v_res using v_rep, v_mot;
    else
      v_res := fn_banco_descasar(m.id, v_mot);
    end if;
    -- el cobro que ESTE registro creó: des-casar suelta el depósito pero deja el cobro anotado; se anula (la factura vuelve a
    -- quedar por cobrar) y c6 vuelve a proponer para el depósito
    if v_cobro is not null
       and (h.accion in ('cobro', 'anticipo') or coalesce((h.datos->>'cobro_nuevo')::boolean, false)
            or (h.accion = 'banco' and h.datos->>'llamar' = 'fn_banco_cobrar'))
       and exists (select 1 from cobros k where k.id = v_cobro and k.estado = 'vigente') then
      perform fn_cobro_anular(v_cobro, v_mot);
      perform fn_banco_casar(m.id);
      v_anul := true;
    end if;
    -- Proyectos, como dice EL LIBRO ahora: cada factura que este registro tocó.
    -- (Cuarta vuelta) A «Cobrado» de la obra se le resta lo que este registro le sumó SOLO EN LO QUE LA FACTURA DEJA DE ESTAR
    -- COBRADA en Proyectos. Al deshacer el casado de un depósito con un cobro que YA estaba anotado, el cobro sigue vivo y la
    -- factura sigue cobrada: antes se restaba igual, y al volver a tocar «Así es» ya no se sumaba (la factura ya estaba marcada):
    -- «Cobrado» y «Falta» de la obra quedaban mal
    for x in select value from jsonb_array_elements(coalesce(h.datos->'marcadas', '[]'::jsonb)) loop
      select coalesce(fc.saldo_libro, 0), coalesce(fc.cobrado_libro, 0) into v_sl, v_cl
        from facturas_cobro fc where fc.id = (x->>'id')::bigint;
      v_ok := found;
      select case when coalesce(f.pagada, false) then coalesce(f.monto, 0) else coalesce(f.cobrado, 0) end, coalesce(f.pagada, false)
        into v_a0, v_p0
        from facturas f where f.id = (x->>'id')::bigint;
      if v_ok and v_sl > 0 then
        update facturas f
           set pagada = false, cobrada_el = null, cobrado = v_cl
         where f.id = (x->>'id')::bigint
           and (coalesce(f.pagada, false) or coalesce(f.cobrado, 0) is distinct from v_cl);
      end if;
      select case when coalesce(f.pagada, false) then coalesce(f.monto, 0) else coalesce(f.cobrado, 0) end into v_a1
        from facturas f where f.id = (x->>'id')::bigint;
      v_baja := least(coalesce((x->>'sumado')::numeric, 0), greatest(coalesce(v_a0, 0) - coalesce(v_a1, 0), 0));
      if v_baja > 0 then
        update finanzas_proyecto
           set cobrado = round(greatest(coalesce(cobrado, 0) - v_baja, 0), 2)
         where proyecto_id = x->>'proyecto_id';
      end if;
      -- (C-P3 paquete B) EL HITO que un registro de esta capa pasó a «cobrado» vuelve a «facturado» SOLO si su factura deja de
      -- estar cobrada con este deshacer (la que sigue cobrada —el cobro ya estaba anotado y sigue vivo— conserva su hito). Lo
      -- movió este registro, u otro que sigue en pie (el segundo pago a cuenta cerró la factura y se deshace el primero). El que
      -- marcó Edgar a mano, o la función de QuickBooks, no lo lleva escrito ningún registro: no se toca.
      -- (9-dic, revisión) O LO MOVIÓ LA RUTINA (fn_bandeja_cobradas): un pago a cuenta por una tarjeta y el resto por un pago en
      -- línea; la rutina cerró la factura y pasó el hito, y ahora se deshace el pago a cuenta. Antes el hito se quedaba en
      -- «cobrado» (el portal decía «Paid» de una factura que debe): lo que la rutina movió está en su rastro
      -- (bandeja_config.solo_ultimo → cobradas), y ese renglón queda con su «deshecho_el»
      if coalesce(v_p0, false)
         and exists (select 1 from facturas f where f.id = (x->>'id')::bigint and not coalesce(f.pagada, false)) then
        update hitos hh
           set estado = 'facturado'
         where hh.estado = 'cobrado'
           and hh.id = (select f.hito_id from facturas f where f.id = (x->>'id')::bigint)
           and (exists (select 1
                          from bandeja_hechos o
                         cross join lateral jsonb_array_elements(case when jsonb_typeof(o.datos->'marcadas') = 'array'
                                                                      then o.datos->'marcadas' else '[]'::jsonb end) y
                         where (o.id = h.id or o.deshecho_el is null)
                           and y->>'id' = x->>'id' and y->'hito'->>'id' = hh.id::text)
                or exists (select 1
                             from bandeja_config g
                            cross join lateral jsonb_array_elements(case when jsonb_typeof(g.solo_ultimo->'cobradas') = 'array'
                                                                         then g.solo_ultimo->'cobradas' else '[]'::jsonb end) y
                            where g.id = 1 and y->>'id' = x->>'id' and y->'hito'->>'id' = hh.id::text
                              and not (y ? 'deshecho_el')));
        if exists (select 1
                     from bandeja_config g
                    cross join lateral jsonb_array_elements(case when jsonb_typeof(g.solo_ultimo->'cobradas') = 'array'
                                                                 then g.solo_ultimo->'cobradas' else '[]'::jsonb end) y
                    where g.id = 1 and y->>'id' = x->>'id' and not (y ? 'deshecho_el')) then
          perform set_config('mx_bandeja.escribe', 'bandeja_config', true);
          update bandeja_config g
             set solo_ultimo = jsonb_set(g.solo_ultimo, '{cobradas}',
                   (select jsonb_agg(case when y.e->>'id' = x->>'id' and not (y.e ? 'deshecho_el')
                                          then y.e || jsonb_build_object('deshecho_el', clock_timestamp()) else y.e end order by y.n)
                      from jsonb_array_elements(g.solo_ultimo->'cobradas') with ordinality as y(e, n)))
           where g.id = 1;
          perform set_config('mx_bandeja.escribe', '', true);
        end if;
      end if;
    end loop;
    -- la tarifa del procesador que este cobro confirmó (o enseñó): pierde esa vez
    if h.datos ? 'tarifa' then
      begin
        perform fn_bandeja_tarifa_olvidar(h.datos->'tarifa', false);
      exception when others then
        null;
      end;
    end if;
  end if;
  perform set_config('mx_bandeja.escribe', 'bandeja_hechos', true);
  update bandeja_hechos set deshecho_el = now(), deshecho_por = v_quien, deshecho_motivo = v_mot where id = h.id;
  perform set_config('mx_bandeja.escribe', '', true);
  -- «que lo siguiente entre solo» de esa contraparte se apaga (salvo que Edgar diga que siga)
  if coalesce((op->>'deja_solo')::boolean, true) and h.memoria_clave is not null then
    perform set_config('mx_bandeja.escribe', 'bandeja_memoria', true);
    update bandeja_memoria set solo = false, solo_desde = null, cambiada_por = v_quien, cambiada_el = now()
     where clave = h.memoria_clave and solo
    returning nombre into v_apag;
    perform set_config('mx_bandeja.escribe', '', true);
  end if;
  -- (cuarta vuelta) «Y OLVIDA LO QUE TE DIJE DE X»: quien deshace para corregir no quiere que la tarjeta que vuelve (ni las
  -- siguientes de ese comercio) le recomiende otra vez lo que acaba de decir que estaba mal. Si Edgar lo marca, lo recordado de
  -- esa contraparte se da de baja aquí mismo
  if coalesce((op->>'olvida')::boolean, false) and h.memoria_clave is not null then
    perform set_config('mx_bandeja.escribe', 'bandeja_memoria', true);
    update bandeja_memoria set activa = false, solo = false, solo_desde = null, cambiada_por = v_quien, cambiada_el = now()
     where clave = h.memoria_clave and activa
    returning nombre into v_olv;
    perform set_config('mx_bandeja.escribe', '', true);
  end if;
  select * into m from movimientos_banco where id = h.movimiento_id;
  return jsonb_strip_nulls(jsonb_build_object('deshecho', true, 'hecho_id', h.id, 'movimiento_id', h.movimiento_id, 'estado', m.estado,
                                              'cobro_anulado', case when v_anul then true end, 'banco', v_res,
                                              'solo_apagado', v_apag, 'olvidado', v_olv, 'ia_caducar', v_ia));
end $$;
revoke execute on function public.fn_bandeja_deshacer(uuid, text, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_deshacer(uuid, text, jsonb) to authenticated;
comment on function public.fn_bandeja_deshacer(uuid, text, jsonb) is 'c17: deshace, con su motivo, algo que la Bandeja registró: lo des-casa por c6 (el pago a la cuadrilla, por c10), anula el cobro que ese registro creó, deja Proyectos como dice el libro (la factura, su abono, «Cobrado» de la obra y el hito que este registro pasó a cobrado), quita la vez de la tarifa que confirmó, apaga «que entre solo» de esa contraparte (salvo deja_solo: false) y lo deja marcado: lo deshecho no vuelve a entrar solo.';

create or replace function public.fn_bandeja_solo(p jsonb default '{}'::jsonb) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_quien uuid;
  cfg     bandeja_config;
  mem     bandeja_memoria;
  m       movimientos_banco;
  c       jsonb;
  r       jsonb;
  v_rec   jsonb;
  v_cob   jsonb;
  v_reg   jsonb := '[]'::jsonb;
  v_ia    jsonb := '[]'::jsonb;
  v_no    int := 0;
  v_k     int := 0;
  v_comp  boolean := true;
  v_ms    numeric;
  v_fin   timestamptz;
begin
  v_quien := fn_bandeja_quien();
  -- (el reloj: «segundos» es el nombre de antes; «ms» manda)
  v_ms := least(greatest(coalesce(fn_bandeja_num(p->>'ms'), fn_bandeja_num(p->>'segundos') * 1000, 3000), 100), 25000);
  v_fin := clock_timestamp() + make_interval(secs => v_ms / 1000.0);
  begin
    v_rec := fn_bandeja_recibos(jsonb_build_object('ms', round(v_ms / 2)));
  exception when others then
    v_rec := jsonb_build_object('esperan', 0, 'error', left(sqlerrm, 300));
  end;
  -- (C-P3 paquete B) lo que el libro ya cobró entero y la ficha no dice (un pago en línea): se deja dicho aquí, esté o no
  -- encendido lo de «entra solo». Si no se puede, nada queda a medias y lo dice (`cobradas.error`); sale solo si hizo algo
  begin
    v_cob := fn_bandeja_cobradas(jsonb_build_object('ms', round(v_ms / 4), 'corrio', coalesce(p->>'corrio', 'pantalla')));
    if v_cob->'marcadas' = '[]'::jsonb and v_cob->'hitos' = '[]'::jsonb then
      v_cob := null;
    end if;
  exception when others then
    v_cob := jsonb_build_object('error', left(sqlerrm, 300));
  end;
  select * into cfg from bandeja_config where id = 1;
  if not coalesce(cfg.solo, false) or not exists (select 1 from bandeja_memoria bm where bm.activa and bm.solo) then
    return jsonb_strip_nulls(jsonb_build_object('cobradas', v_cob))
           || jsonb_build_object('encendido', coalesce(cfg.solo, false), 'registrados', '[]'::jsonb, 'esperan', 0, 'no', 0, 'completo', true,
                                 'recibos', v_rec);
  end if;
  for m in select mb.* from movimientos_banco mb
            where mb.estado = 'pendiente' and mb.monto < 0 and abs(mb.monto) <= cfg.solo_tope
              -- (cuarta vuelta: solo «sin ticket». «dudosa» no es hoy un motivo de c6; si lo fuera, no es para entrar solo)
              and coalesce(mb.propuesta->>'motivo', '') = 'sin_ticket'
              and mb.posible_duplicado_de is null
              and not exists (select 1 from bandeja_hechos h where h.movimiento_id = mb.id and h.deshecho_el is not null)
            order by mb.fecha, mb.id loop
    c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
    continue when c->>'clase' <> 'comercio' or not (c ? 'clave');
    select * into mem from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa and bm.solo and bm.accion in ('gasto', 'personal');
    continue when not found;
    -- (cuarta vuelta) «QUE LO SIGUIENTE ENTRE SOLO» es lo que el banco trajo DESPUÉS de poner la regla: lo que ya esperaba en la
    -- Bandeja se propone con lo recordado, no entra solo (antes entraba en la siguiente pasada, sin su «Así es»)
    continue when mem.solo_desde is not null and m.importado_el <= mem.solo_desde;
    -- (ni lo que sale hacia un prestamista: es la cuota de un préstamo)
    continue when fn_bandeja_prestamista(m.desc_norm) is not null;
    -- (lo que va a una obra no entra solo: se propone)
    continue when mem.datos ? 'obra'
               or (mem.accion = 'gasto' and (select k.regla_obra from cuentas k where k.codigo = mem.datos->>'cuenta') = 'obligatoria');
    -- (ni lo que el banco describe distinto de cuando se puso la regla: el permiso de una ciudad cuya regla es de la luz)
    continue when not fn_bandeja_memoria_vale(mem.accion || '|' || coalesce(mem.datos->>'cuenta', case when mem.accion = 'personal' then '3200' else '' end),
                                              mem.sugerida, m.desc_norm);
    if v_k > 0 and clock_timestamp() > v_fin then
      v_comp := false;
      exit;
    end if;
    v_k := v_k + 1;
    r := fn_bandeja_hacer(m.id, mem.accion, mem.datos - 'obra', jsonb_build_object('fuente', 'solo', 'corrio', coalesce(p->>'corrio', 'pantalla')));
    if coalesce((r->>'hecho')::boolean, false) then
      v_reg := v_reg || jsonb_build_object('hecho_id', r->>'hecho_id', 'movimiento_id', m.id, 'fecha', m.fecha, 'monto', m.monto,
                                           'descripcion', m.descripcion, 'texto', r->>'texto');
      v_ia := v_ia || coalesce(r->'propuestas_ia', '[]'::jsonb);
    else
      v_no := v_no + 1;
    end if;
  end loop;
  return jsonb_strip_nulls(jsonb_build_object('encendido', true, 'registrados', v_reg, 'esperan', 0, 'no', v_no, 'completo', v_comp,
                                              'propuestas_ia', nullif(v_ia, '[]'::jsonb), 'recibos', v_rec, 'cobradas', v_cob));
end $$;
revoke execute on function public.fn_bandeja_solo(jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_solo(jsonb) to authenticated;
comment on function public.fn_bandeja_solo(jsonb) is 'c17: LA RUTINA QUE REGISTRA SOLA (una regla de Edgar, no la IA): primero mira si llegó el recibo de algún cargo que ya estaba registrado (no cambia ninguno: esperan arriba la respuesta de Edgar) y deja dicho en Proyectos lo que el libro ya cobró entero sin pasar por una tarjeta (fn_bandeja_cobradas: un pago en línea); después, los cargos de un comercio con regla «que entre solo» de algo personal o de un gasto que no lleva obra, descritos por el banco como cuando se puso la regla, hasta el tope, que c6 da por «sin ticket», sin sospecha de duplicado, nunca deshechos, y que la puerta de c6 hoy no frena. Nunca un depósito, un Zelle, un cheque, el cajero, la nómina, un traspaso ni un costo de obra. Corta por reloj (3 s de fábrica).';

create or replace function public.fn_bandeja_solo_programado() returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  cfg      bandeja_config;
  v_dueno  uuid;
  v_claims text;
  v_sub    text;
  v_res    jsonb;
  v_cerr   int := 0;
  v_err    text;
  v_ult    jsonb;
  i        text;
begin
  if not fn_desde_editor() then
    raise exception using errcode = '42501',
      message = 'La tarea que registra sola la dispara pg_cron (o el SQL Editor); la app llama a fn_bandeja_solo.';
  end if;
  select * into cfg from bandeja_config where id = 1;
  begin
    select p.id into v_dueno
      from perfiles p
     where p.rol = 'dueno' and coalesce(p.activo, true)
     order by (p.id is not distinct from cfg.solo_por) desc, p.creado, p.id
     limit 1;
    if v_dueno is null then
      raise exception using errcode = '42501', message = 'no hay un dueño activo en cuyo nombre registrar';
    end if;
    v_claims := current_setting('request.jwt.claims', true);
    v_sub    := current_setting('request.jwt.claim.sub', true);
    perform set_config('request.jwt.claims', jsonb_build_object('sub', v_dueno, 'role', 'authenticated', 'bandeja_solo', true)::text, true);
    perform set_config('request.jwt.claim.sub', v_dueno::text, true);
    if not es_dueno() then
      raise exception using errcode = '42501', message = 'el dueño en cuyo nombre se registra ya no es el dueño';
    end if;
    -- (9-dic, revisión) CON LO DE «ENTRA SOLO» APAGADO no se registra nada, pero lo que el libro ya cobró entero se deja dicho
    -- igual en Proyectos (fn_bandeja_cobradas: no registra nada en el libro): antes la tarea salía aquí sin hacer nada, y lo de
    -- un pago en línea esperaba a que Edgar abriera la Bandeja con su código
    if coalesce(cfg.solo, false) then
      v_res := fn_bandeja_solo(jsonb_build_object('ms', 20000, 'corrio', 'rutina'));
    else
      v_res := jsonb_build_object('cobradas', fn_bandeja_cobradas(jsonb_build_object('ms', 5000, 'corrio', 'rutina')));
    end if;
    if to_regprocedure('public.fn_contador_rechazar(uuid,uuid,text)') is not null then
      for i in select jsonb_array_elements_text(coalesce(v_res->'propuestas_ia', '[]'::jsonb)) loop
        begin
          execute 'select public.fn_contador_rechazar($1, $2, $3)'
            using i::uuid, v_dueno, 'Lo registró una regla de Edgar en la Bandeja (entró solo)';
          v_cerr := v_cerr + 1;
        exception when others then
          null;  -- sigue abierta: la pantalla la cierra al abrir la Bandeja
        end;
      end loop;
    end if;
    perform set_config('request.jwt.claims', coalesce(v_claims, ''), true);
    perform set_config('request.jwt.claim.sub', coalesce(v_sub, ''), true);
  exception when others then
    v_err := sqlstate || ': ' || sqlerrm;
    v_res := null;
    v_cerr := 0;
  end;
  -- (segunda revisión) encendido, el fallo de lo cobrado viene en cobradas.error: también va a solo_ultimo.error (control 80)
  if v_err is null and nullif(v_res->'cobradas'->>'error', '') is not null then
    v_err := 'lo cobrado: no se pudo dejar dicho en las obras lo que el libro ya cobró (' || (v_res->'cobradas'->>'error')
             || '). Lo demás de la corrida sí se hizo';
  end if;
  -- (el rastro de lo que la rutina dejó dicho en Proyectos lo escribe fn_bandeja_cobradas en solo_ultimo → cobradas: se conserva;
  -- segunda revisión: con la fila TOMADA, para no pisar el de otra pasada)
  select * into cfg from bandeja_config where id = 1 for update;
  if not coalesce(cfg.solo, false) then
    -- apagado: solo_ultimo no cuenta una corrida que no hubo; solo se anota (o se quita) el fallo de lo de las cobradas
    if v_err is not null or cfg.solo_ultimo ? 'error' then
      perform set_config('mx_bandeja.escribe', 'bandeja_config', true);
      update bandeja_config
         set solo_ultimo = case when v_err is not null
                                then coalesce(solo_ultimo, '{}'::jsonb) || jsonb_build_object('el', clock_timestamp(), 'error', left(v_err, 600))
                                else solo_ultimo - 'error' end
       where id = 1;
      perform set_config('mx_bandeja.escribe', '', true);
    end if;
    return jsonb_strip_nulls(jsonb_build_object(
             'encendido', false,
             'cobradas', nullif(coalesce(jsonb_array_length(v_res->'cobradas'->'marcadas'), 0)
                                + coalesce(jsonb_array_length(v_res->'cobradas'->'hitos'), 0), 0),
             'error', left(v_err, 600)));
  end if;
  v_ult := jsonb_strip_nulls(jsonb_build_object(
    'el', clock_timestamp(), 'registrados', coalesce(jsonb_array_length(v_res->'registrados'), 0),
    'monto', (select coalesce(sum((x->>'monto')::numeric), 0) from jsonb_array_elements(coalesce(v_res->'registrados', '[]'::jsonb)) x),
    'esperan', coalesce((v_res->>'esperan')::int, 0), 'no', coalesce((v_res->>'no')::int, 0),
    'recibos', nullif(coalesce((v_res->'recibos'->>'esperan')::int, 0), 0),
    'completo', coalesce((v_res->>'completo')::boolean, v_err is null), 'ia_cerradas', v_cerr, 'error', left(v_err, 600),
    'cobradas', case when jsonb_typeof(cfg.solo_ultimo->'cobradas') = 'array' then cfg.solo_ultimo->'cobradas' end));
  perform set_config('mx_bandeja.escribe', 'bandeja_config', true);
  update bandeja_config set solo_ultimo = v_ult where id = 1;
  perform set_config('mx_bandeja.escribe', '', true);
  return (v_ult - 'cobradas') || jsonb_strip_nulls(jsonb_build_object(
           'encendido', true,
           'cobradas', nullif(coalesce(jsonb_array_length(v_res->'cobradas'->'marcadas'), 0)
                              + coalesce(jsonb_array_length(v_res->'cobradas'->'hitos'), 0), 0)));
end $$;
revoke execute on function public.fn_bandeja_solo_programado() from public, anon, authenticated, service_role;
comment on function public.fn_bandeja_solo_programado() is 'c17: la tarea de madrugada y de la tarde (pg_cron, o el SQL Editor; sin API): corre fn_bandeja_solo (20 s) en nombre del dueño que lo encendió, cierra por la puerta de c8 las propuestas de la IA que deja abiertas y deja en bandeja_config.solo_ultimo lo que pasó. Con «entra solo» apagado no registra nada: solo deja dicho en Proyectos lo que el libro ya cobró entero (fn_bandeja_cobradas). Nunca falla hacia fuera.';
-- ---------------------------------------------------------------------
-- 3 · LA FACTURACIÓN: su control, el de la c11-emision.sql de hoy, tal cual
--     (solo cambia el aviso 64: mira también el hito, en los dos sentidos).
-- ---------------------------------------------------------------------
create or replace function public.fn_emision_control()
returns table (orden int, cuadre text, nivel text, ok boolean, detalle text)
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  cfg       emision_config;
  v_hoy     date := fn_fecha_miami(now());
  v_cxc     text := fn_emision_cuenta('cxc');
  v_cret    text := fn_emision_cuenta('retencion_cxc');
  v_n       bigint;
  v_n2      bigint;
  v_n3      bigint;
  v_tot     bigint;
  v_d       text;
  v_d2      text;
  v_d3      text;
  v_patron  text;
  v_storage boolean := to_regclass('storage.objects') is not null;
  c_fn constant text[] := array['fn_emision_precondiciones', 'fn_emision_exigir_dueno', 'fn_emision_ve', 'fn_emision_guarda',
                                'fn_emision_numerar', 'fn_emision_usd', 'fn_emision_dia', 'fn_emision_numero', 'fn_emision_formato',
                                'fn_emision_tarjeta_lista', 'fn_emision_tarjeta_texto', 'fn_emision_parece_espanol',
                                'fn_emision_cuenta', 'fn_emision_saldo', 'fn_emision_retencion', 'fn_emision_retencion_de',
                                'fn_emision_destinatario', 'fn_emision_enlaces', 'fn_emision_pagos', 'fn_emision_storage',
                                'fn_emision_retenido', 'fn_emision_factura_de_hito', 'fn_emision_revisar', 'fn_emision_visto',
                                'fn_emision_contenido', 'fn_emision_documento', 'fn_emision_borrador', 'fn_emision_descartar',
                                'fn_emision_obra', 'fn_emision_config', 'fn_emision_emitir', 'fn_emision_anular', 'fn_emision_pago',
                                'fn_emision_pdf', 'fn_emision_envio', 'fn_emision_control', 'fn_emision_pegado'];
  c_tablas constant text[] := array['emision_config', 'emision_obras', 'emision_documentos', 'emision_lineas', 'emision_serie',
                                    'emision_pdfs', 'emision_envios', 'emision_soltados'];
  c_vistas constant text[] := array['v_emision_estado', 'v_emision_documentos', 'v_emision_obras', 'v_emision_control'];
  -- los candados del bucket «facturas» (Storage): los que piden el código del teléfono, y los que cierran
  c_bucket_aal constant text[] := array['facturas: el dueno sube', 'facturas: el dueno lee',
                                        'facturas: solo el dueno con su codigo lee', 'facturas: solo el dueno con su codigo sube'];
  c_bucket_cierra constant text[] := array['facturas: solo el dueno con su codigo lee', 'facturas: solo el dueno con su codigo sube',
                                           'facturas: la llave publica no entra', 'facturas: no se borra', 'facturas: no se pisa'];
begin
  if not fn_emision_ve() then
    return;
  end if;
  select * into cfg from emision_config where id = 1;
  -- (un número con la forma de las series de aquí: MXP-2027-0001 o MXP-R-2027-0001)
  v_patron := '^' || replace(replace(cfg.serie_formato, '-AAAA-', '-(R-)?[0-9]{4}-'), 'NNNN', '[0-9]{4,}') || '$';

  -- 10: cada factura emitida por la app (viva) ES su asiento de c3, al centavo
  select count(*) filter (where y.mal is not null), count(*),
         string_agg(format('la factura %s (%s): %s', y.numero, fn_emision_usd(y.monto), y.mal), '; ' order by y.numero)
           filter (where y.mal is not null)
    into v_n, v_tot, v_d
    from (select d.numero, d.monto,
                 nullif(concat_ws(', ',
                   case when a.id is null then 'no tiene asiento vivo en el libro' end,
                   case when a.id is not null and f.contabilizado_en is distinct from a.id
                        then 'su fila de facturas no apunta a su asiento' end,
                   case when a.id is not null and s.cxc <> d.a_pagar
                        then format('por cobrar en su asiento %s y debía ser %s', s.cxc, d.a_pagar) end,
                   case when a.id is not null and s.ret <> d.retencion
                        then format('retención en su asiento %s y debía ser %s', s.ret, d.retencion) end,
                   case when a.id is not null and s.ing <> -d.monto
                        then format('ingreso en su asiento %s y debía ser %s', -s.ing, d.monto) end), '') as mal
            from emision_documentos d
            join facturas f on f.id = d.factura_id
            left join lateral (select x.id from asientos x
                                where x.origen_tabla = 'facturas' and x.origen_id = d.factura_id::text
                                  and x.camino not in ('reverso', 'reverso_automatico')
                                  and not exists (select 1 from asientos r where r.reversa_a = x.id and r.camino = 'reverso')
                                order by x.cadena_pos desc limit 1) a on true
            left join lateral (select coalesce(sum(l.monto) filter (where l.cuenta = v_cxc and l.partida_tabla = 'facturas'
                                                                      and l.partida_id = d.factura_id::text), 0) as cxc,
                                      coalesce(sum(l.monto) filter (where l.cuenta = v_cret and l.partida_tabla = 'facturas'
                                                                      and l.partida_id = d.factura_id::text), 0) as ret,
                                      coalesce(sum(l.monto) filter (where l.monto < 0), 0) as ing
                                 from asiento_lineas l where l.asiento_id = a.id) s on true
           where d.estado = 'emitida' and d.anulado_el is null and f.estado <> 'anulada') y;
  orden := 10; cuadre := 'facturas: cada factura emitida por la app = su asiento, al centavo'; nivel := 'cuadre'; ok := v_n = 0;
  detalle := case when v_n = 0
                  then format('%s factura(s) viva(s) emitida(s) por la app: cada una está en el libro con su asiento, al centavo (lo '
                              'que se cobra ahora más lo retenido es su monto).', v_tot)
                  else left(v_d, 1500) || ' → no toques el libro ni la factura: avisa.' end;
  return next;

  -- 20: las series de cada año (la de las facturas y la de las facturas de la retención), seguidas y sin repetidos, y cada
  -- contador en su último número. Un consecutivo que falta solo vale si lo lleva una fila de facturas que no salió de la app:
  -- la serie lo saltó para no darlo dos veces (el trigger del número).
  select count(*), string_agg(y.que, '; ' order by y.que) into v_n, v_d
    from (select format('la serie de %s de %s tiene %s número(s), el último el %s, y su contador va en %s', a.cual, a.anio, a.n, a.mx,
                        coalesce(c.ultimo::text, '(sin contador)')) as que
            from (select s.serie, s.anio, count(*) as n, max(s.secuencia) as mx,
                         case s.serie when 'facturas' then 'las facturas' else 'las facturas de la retención' end as cual
                    from emision_serie s group by s.serie, s.anio) a
            left join contadores c on c.serie = a.serie || '-' || a.anio
           where c.ultimo is distinct from a.mx
          union all
          select format('en la serie de %s falta el número %s y ninguna factura lo lleva', a.anio,
                        fn_emision_numero(fn_emision_formato(cfg.serie_formato, a.serie), a.anio, k.k))
            from (select s.serie, s.anio, max(s.secuencia) as mx from emision_serie s group by s.serie, s.anio) a
           cross join lateral generate_series(1, a.mx) k(k)
           where not exists (select 1 from emision_serie s where s.serie = a.serie and s.anio = a.anio and s.secuencia = k.k)
             and not exists (select 1 from facturas f
                              where f.num = fn_emision_numero(fn_emision_formato(cfg.serie_formato, a.serie), a.anio, k.k)
                                and not exists (select 1 from emision_documentos d where d.factura_id = f.id))
          union all
          select format('el contador de %s de %s va en %s y no hay ningún número de ese año',
                        case split_part(c.serie, '-', 1) when 'facturas' then 'las facturas' else 'las facturas de la retención' end,
                        split_part(c.serie, '-', 2), c.ultimo)
            from contadores c
           where c.serie ~ '^(facturas|retenciones)-[0-9]{4}$' and c.ultimo > 0
             and not exists (select 1 from emision_serie s
                              where s.serie = split_part(c.serie, '-', 1) and s.anio = split_part(c.serie, '-', 2)::int)
          union all
          select format('el número %s no tiene su factura emitida', s.numero)
            from emision_serie s
           where not exists (select 1 from emision_documentos d
                              where d.id = s.documento_id and d.estado = 'emitida' and d.numero = s.numero
                                and d.anio = s.anio and d.secuencia = s.secuencia
                                and (d.forma = 'retencion') = (s.serie = 'retenciones'))
          union all
          select format('la factura %s no está en la serie', d.numero)
            from emision_documentos d
           where d.estado = 'emitida' and not exists (select 1 from emision_serie s where s.documento_id = d.id)) y;
  orden := 20; cuadre := 'facturas: la serie de cada año, sin huecos ni repetidos'; nivel := 'cuadre'; ok := v_n = 0;
  detalle := case when v_n = 0
                  then coalesce((select 'Cada serie va seguida y su contador está en el último número: '
                                        || string_agg(format('%s de %s, %s número(s)%s',
                                                             case s.serie when 'facturas' then 'facturas' else 'facturas de la retención' end,
                                                             s.anio, s.n,
                                                             case when s.mx > s.n
                                                                  then format(' (y %s que la serie saltó porque ya lo(s) llevaba una factura '
                                                                              'hecha fuera de la app)', s.mx - s.n) else '' end),
                                                      '; ' order by s.anio, s.serie) || '.'
                                   from (select x.serie, x.anio, count(*) as n, max(x.secuencia) as mx
                                           from emision_serie x group by x.serie, x.anio) s),
                                'Todavía no se ha emitido ninguna factura por la app: la serie empieza en el 1.')
                  else left(v_d, 1500) || ' → un número no se da sin su factura: avisa (no se arregla a mano).' end;
  return next;

  -- 30: cada documento emitido sigue sellado, y su fila de facturas dice lo mismo
  select count(*) filter (where y.mal is not null), count(*),
         string_agg(format('la factura %s: %s', y.numero, y.mal), '; ' order by y.numero) filter (where y.mal is not null)
    into v_n, v_tot, v_d
    from (select d.numero,
                 nullif(concat_ws(', ',
                   case when d.huella is distinct from encode(sha256(convert_to(d.contenido::text, 'UTF8')), 'hex')
                        then 'su contenido ya no es el que se selló' end,
                   case when l.suma is distinct from d.monto or l.n is distinct from jsonb_array_length(d.contenido->'lineas')
                        then 'sus líneas no suman su monto (o no son las del contenido)' end,
                   case when d.contenido->>'numero' is distinct from d.numero
                          or d.contenido->'totales'->>'subtotal' is distinct from d.monto::text
                          or d.contenido->'totales'->>'retencion' is distinct from d.retencion::text
                          or d.contenido->'totales'->>'a_pagar' is distinct from d.a_pagar::text
                        then 'su número o sus totales no son los del contenido' end,
                   case when d.forma <> 'retencion' and d.retencion <> fn_emision_retencion(d.monto, d.retencion_pct)
                        then 'su retención no es su porcentaje de su monto' end,
                   case when d.factura_id is not null
                         and (f.id is null or f.num is distinct from d.numero or f.fecha is distinct from d.fecha
                              or round(f.monto, 2) is distinct from d.monto or coalesce(f.retencion, 0) <> d.retencion
                              or f.proyecto_id is distinct from d.proyecto_id)
                        then 'su fila de facturas no dice lo mismo (número, fecha, monto, retención u obra)' end,
                   case when d.factura_id is not null and d.anulado_el is not null and f.estado is distinct from 'anulada'
                        then 'aquí está anulada y en el libro sigue viva' end), '') as mal
            from emision_documentos d
            left join facturas f on f.id = d.factura_id
            left join lateral (select coalesce(sum(x.importe), 0) as suma, count(*)::int as n
                                 from emision_lineas x where x.documento_id = d.id) l on true
           where d.estado = 'emitida') y;
  orden := 30; cuadre := 'facturas: cada documento emitido sigue sellado'; nivel := 'cuadre'; ok := v_n = 0;
  detalle := case when v_n = 0
                  then format('%s documento(s) emitido(s): su contenido es el que se selló, sus líneas suman su monto y su fila de '
                              'facturas dice lo mismo.', v_tot)
                  else left(v_d, 1500) || ' → lo que el cliente recibió ya no es lo guardado: no corrijas nada a mano; avisa.' end;
  return next;

  -- 40: ningún hito con dos facturas vivas si alguna salió de la app. EL HITO DE UNA FACTURA DE LA APP ES EL DE SU DOCUMENTO
  -- (no cambia), no el que diga hoy su fila de facturas: si alguien vacía o cambia facturas.hito_id —o borra el hito, y la
  -- llave lo deja en nulo— y el hito se factura otra vez, aquí se ve igual.
  select count(*), string_agg(format('el hito %s de %s tiene %s facturas vivas (%s)', y.titulo, y.obra, y.n, y.nums), '; '
                              order by y.obra, y.titulo)
    into v_n, v_d
    from (select coalesce('«' || h.titulo || '»', '(borrado después de facturarlo)') as titulo,
                 coalesce(p.nombre, x.proyecto_id) as obra, x.n, x.nums
            from (select coalesce(d.hito_id, f.hito_id) as hito, min(f.proyecto_id) as proyecto_id, count(*) as n,
                         string_agg(f.num, ', ' order by f.id) as nums
                    from facturas f
                    left join emision_documentos d on d.factura_id = f.id and d.anulado_el is null
                   where f.estado <> 'anulada' and coalesce(d.hito_id, f.hito_id) is not null
                   group by coalesce(d.hito_id, f.hito_id)
                  having count(*) > 1 and bool_or(d.id is not null)) x
            left join hitos h on h.id = x.hito
            left join proyectos p on p.id = x.proyecto_id) y;
  orden := 40; cuadre := 'facturas: ningún hito facturado dos veces'; nivel := 'cuadre'; ok := v_n = 0;
  detalle := case when v_n = 0 then 'Ningún hito tiene dos facturas vivas con alguna emitida por la app (el hito de cada factura de la '
                                    'app es el de su documento, diga lo que diga hoy la ficha).'
                  else left(v_d, 1500) || ' → ese hito entró dos veces al ingreso: anula la que sobre (con su nota de crédito).' end;
  return next;

  -- 42 (aviso): la fila de facturas de una factura de hito de la app ya no apunta al hito de su documento (alguien la cambió,
  -- o el hito se borró). Con el hito vivo: la ficha lo enseña sin su factura. Con el hito borrado: mientras la obra tenga
  -- hitos por facturar, uno puede ser aquel vuelto a crear.
  select count(*), string_agg(y.que, '; ' order by y.que) into v_n, v_d
    from (select case when h.id is not null
                      then format('la factura %s (%s) de %s salió del hito «%s» y su fila de facturas ya no lo dice%s', d.numero,
                                  fn_emision_usd(d.monto), coalesce(p.nombre, d.proyecto_id), h.titulo,
                                  case when f.hito_id is not null then ' (apunta a otro hito)' else '' end)
                      else format('la factura %s (%s) de %s salió de un hito que después se borró, y la obra tiene hitos por facturar '
                                  '(%s)', d.numero, fn_emision_usd(d.monto), coalesce(p.nombre, d.proyecto_id), pf.cuales) end as que
            from emision_documentos d
            join facturas f on f.id = d.factura_id
            left join hitos h on h.id = d.hito_id
            left join proyectos p on p.id = d.proyecto_id
            left join lateral (select string_agg('«' || x.titulo || '»', ', ' order by x.orden, x.id) as cuales
                                 from hitos x
                                where h.id is null and x.proyecto_id = d.proyecto_id and coalesce(x.estado, 'pendiente') = 'pendiente'
                                  and coalesce(round(x.monto, 2), 0) > 0
                                  and not exists (select 1 from fn_emision_factura_de_hito(x.id))) pf on true
           where d.forma = 'hito' and d.estado = 'emitida' and d.anulado_el is null and f.estado <> 'anulada'
             and f.hito_id is distinct from d.hito_id
             and (h.id is not null or pf.cuales is not null)) y;
  orden := 42; cuadre := 'facturas: cada factura de hito sigue enlazada a su hito'; nivel := 'aviso'; ok := v_n = 0;
  detalle := case when v_n = 0 then 'Cada factura de hito emitida por la app sigue enlazada a su hito en la ficha de la obra (o su hito '
                                    'se borró y a la obra ya no le queda ninguno por facturar).'
                  else left(v_d, 1500) || ' → la que ya no lo dice: en la ficha ese hito se ve sin su factura, pero YA está facturado '
                       '(la app no deja facturarlo otra vez): avisa para volver a enlazarla. La del hito borrado: si alguno de esos '
                       'hitos es aquel vuelto a crear, NO lo factures: ya se facturó con esa factura.' end;
  return next;

  -- 44 (aviso): en cada obra, lo facturado por hitos (vivo) no pasa de lo que suman sus hitos. Es lo que queda a la vista si
  -- un hito se factura, se borra, se vuelve a crear y se factura otra vez (son dos hitos distintos: el 40 no lo ve).
  select count(*), string_agg(format('en %s lo facturado por hitos suma %s (%s) y sus hitos suman %s', y.obra, fn_emision_usd(y.fact),
                                     y.nums, fn_emision_usd(y.hitos)), '; ' order by y.obra)
    into v_n, v_d
    from (select coalesce(p.nombre, x.proyecto_id) as obra, x.fact, x.nums, coalesce(hs.suma, 0) as hitos
            from (select f.proyecto_id, sum(round(f.monto, 2)) as fact, string_agg(f.num, ', ' order by f.id) as nums,
                         bool_or(d.id is not null) as de_la_app
                    from facturas f
                    left join emision_documentos d on d.factura_id = f.id and d.anulado_el is null
                   where f.estado <> 'anulada' and coalesce(d.hito_id, f.hito_id) is not null
                   group by f.proyecto_id) x
            left join proyectos p on p.id = x.proyecto_id
            left join lateral (select sum(round(h.monto, 2)) as suma from hitos h where h.proyecto_id = x.proyecto_id) hs on true
           where x.de_la_app and x.fact > coalesce(hs.suma, 0)) y;
  orden := 44; cuadre := 'facturas: lo facturado por hitos no pasa de los hitos de la obra'; nivel := 'aviso'; ok := v_n = 0;
  detalle := case when v_n = 0 then 'En ninguna obra con facturas de hito de la app lo facturado por hitos pasa de lo que suman sus hitos.'
                  else left(v_d, 1500) || ' → un hito se facturó dos veces (¿se borró y se volvió a crear?), o se borró o se rebajó '
                       'después de facturarlo: mira las facturas de esa obra; la que sobre se anula con su nota de crédito, y si lo '
                       'que cambió fue el contrato, pon los hitos como quedaron.' end;
  return next;

  -- 50 (aviso): cada PDF registrado sigue en Storage y mide lo mismo
  if v_storage then
    select count(*) filter (where o.ruta is null or (o.bytes is not null and o.bytes <> x.bytes)), count(*),
           string_agg(format('el PDF %s de la factura %s (%s) %s', x.n, d.numero, x.ruta,
                             case when o.ruta is null then 'ya no está' else format('mide %s y se registró con %s', o.bytes, x.bytes) end),
                      '; ' order by d.numero, x.n)
             filter (where o.ruta is null or (o.bytes is not null and o.bytes <> x.bytes))
      into v_n, v_tot, v_d
      from emision_pdfs x
      join emision_documentos d on d.id = x.documento_id
      left join fn_emision_storage() o on o.ruta = x.ruta;
  else
    v_n := 0; v_tot := (select count(*) from emision_pdfs);
  end if;
  orden := 50; cuadre := 'facturas: cada PDF registrado sigue en su sitio'; nivel := 'aviso'; ok := v_n = 0;
  detalle := case when not v_storage then format('Esta base no tiene Storage: los %s PDF registrados no se pueden comprobar aquí.', v_tot)
                  when v_n = 0 then format('%s PDF registrado(s): todos siguen en el bucket facturas y miden lo que se registró (su sha256 '
                                           'queda guardado para comparar la copia que tenga el cliente).', v_tot)
                  else left(v_d, 1500) || ' → vuelve a pintar el PDF de esa factura desde su documento (sale del mismo contenido '
                       'congelado; queda como una versión nueva).' end;
  return next;

  -- 60 (aviso): ninguna factura emitida hace más de N días sin PDF
  select count(*), string_agg(format('%s (del %s%s)', d.numero, fn_emision_dia(d.fecha),
                                     case when d.forma = 'retencion' then '; es la de la retención' else '' end), ', ' order by d.numero)
    into v_n, v_d
    from emision_documentos d
   where d.estado = 'emitida' and d.anulado_el is null and v_hoy - d.fecha > cfg.pdf_dias
     and not exists (select 1 from emision_pdfs x where x.documento_id = d.id);
  orden := 60; cuadre := format('facturas: ninguna emitida hace más de %s día(s) sin su PDF', cfg.pdf_dias); nivel := 'aviso'; ok := v_n = 0;
  detalle := case when v_n = 0 then 'Cada factura emitida tiene su PDF (o es de estos días).'
                  else left(v_d, 1500) || ' → están emitidas (las facturas, ya en el libro; la de la retención no lleva asiento), pero '
                       'sin su PDF: ábrelas en Facturación y genera el PDF.' end;
  return next;

  -- 62 (aviso): ni sin mandar
  select count(*), string_agg(format('%s (del %s)', d.numero, fn_emision_dia(d.fecha)), ', ' order by d.numero) into v_n, v_d
    from emision_documentos d
   where d.estado = 'emitida' and d.anulado_el is null and v_hoy - d.fecha > cfg.pdf_dias
     and not exists (select 1 from emision_envios e where e.documento_id = d.id);
  orden := 62; cuadre := format('facturas: ninguna emitida hace más de %s día(s) sin mandar', cfg.pdf_dias); nivel := 'aviso'; ok := v_n = 0;
  detalle := case when v_n = 0 then 'Cada factura emitida se mandó o se entregó (o es de estos días).'
                  else left(v_d, 1500) || ' → el cliente todavía no las tiene: mándalas desde Facturación, o apunta que se '
                       'entregaron en mano.' end;
  return next;

  -- 64 (aviso): una factura de la app que el LIBRO ya tiene cobrada entera (no debe nada en la cuenta por cobrar ni en la
  -- retención por cobrar) y que en la ficha de su obra sigue sin marcar como cobrada. Esta capa no toca la casilla —es de
  -- Edgar—, pero lo dice. (C-P3 paquete B, 9-dic) Desde el corte la marca la Bandeja (c17: al cobrarla por una tarjeta, o su
  -- rutina, si la cobró un pago en línea), y con ella pasa a «cobrado» su hito. Por eso este aviso mira además EL HITO: la
  -- cobrada entera en el libro, YA marcada en la ficha, cuyo hito sigue como «facturado» (el portal del cliente lo enseña
  -- «Invoiced», no «Paid»): antes no lo veía nadie. Lo que quede aquí es lo que la Bandeja no marca sola: lo que quedó sin
  -- saldo sin sus cobros, o un hito cuyo monto no cuadra con el de su factura. (9-dic, revisión) Y AL REVÉS: el hito que dice
  -- «cobrado» (el cliente lo ve «Paid») de una factura de la app que NO está marcada y que en el libro todavía debe: un pago
  -- que se deshizo o se devolvió después de que el hito pasara a cobrado.
  select count(*), string_agg(format('%s (%s, de %s)', d.numero, fn_emision_usd(d.monto), coalesce(p.nombre, d.proyecto_id)), ', '
                              order by d.numero)
    into v_n, v_d
    from emision_documentos d
    join facturas f on f.id = d.factura_id
    left join proyectos p on p.id = d.proyecto_id
   cross join lateral fn_emision_saldo(d.factura_id) s
   where d.estado = 'emitida' and d.anulado_el is null and f.estado <> 'anulada'
     and s.cxc = 0 and s.retencion = 0 and not coalesce(f.pagada, false);
  select count(*), string_agg(format('%s (su hito «%s», de %s%s)', d.numero, left(h.titulo, 60), coalesce(p.nombre, d.proyecto_id),
                                     case when abs(round(coalesce(h.monto, 0), 2) - round(coalesce(f.monto, 0), 2)) > 1
                                          then format('; el hito es de %s y la factura de %s', fn_emision_usd(round(h.monto, 2)),
                                                      fn_emision_usd(round(f.monto, 2)))
                                          else '' end), ', ' order by d.numero)
    into v_n2, v_d2
    from emision_documentos d
    join facturas f on f.id = d.factura_id
    join hitos h on h.id = f.hito_id
    left join proyectos p on p.id = d.proyecto_id
   cross join lateral fn_emision_saldo(d.factura_id) s
   where d.estado = 'emitida' and d.anulado_el is null and f.estado <> 'anulada'
     and s.cxc = 0 and s.retencion = 0 and coalesce(f.pagada, false) and h.estado = 'facturado';
  select count(*), string_agg(format('%s (su hito «%s», de %s; en el libro debe %s)', d.numero, left(h.titulo, 60),
                                     coalesce(p.nombre, d.proyecto_id), fn_emision_usd(s.cxc + s.retencion)), ', ' order by d.numero)
    into v_n3, v_d3
    from emision_documentos d
    join facturas f on f.id = d.factura_id
    join hitos h on h.id = f.hito_id
    left join proyectos p on p.id = d.proyecto_id
   cross join lateral fn_emision_saldo(d.factura_id) s
   where d.estado = 'emitida' and d.anulado_el is null and f.estado <> 'anulada'
     and s.cxc + s.retencion > 0 and not coalesce(f.pagada, false) and h.estado = 'cobrado';
  orden := 64; cuadre := 'facturas: las cobradas en el libro, marcadas como cobradas en su obra'; nivel := 'aviso';
  ok := v_n = 0 and v_n2 = 0 and v_n3 = 0;
  detalle := case when v_n = 0 and v_n2 = 0 and v_n3 = 0
                  then 'Ninguna factura de la app que el libro tenga cobrada entera está sin marcar como cobrada en la '
                       'ficha de su obra, ni con su hito todavía como facturado; y ningún hito dice cobrado de una factura que debe.'
                  else concat_ws(' ',
                    case when v_n > 0 then
                       left(v_d, 1200) || ' → el libro ya las tiene cobradas enteras y en la ficha de su obra siguen sin marcar: '
                       'mientras no se marquen, la ficha y el portal del cliente las enseñan como pendientes de pago. La Bandeja las '
                       'marca sola (al abrirla con tu código del teléfono, y dos veces al día) cuando se cobraron por sus cobros: si '
                       'siguen aquí después de abrirla, quedaron sin saldo de otra forma. Márcalas como cobradas en la obra (Dinero → '
                       'la factura → cobrada).' end,
                    case when v_n2 > 0 then
                       left(v_d2, 1200) || ' → cobradas en el libro y marcadas en su obra, pero su hito sigue como «facturado»: '
                       'el cliente lo ve en su portal como «Invoiced», no «Paid». La Bandeja lo pasa a cobrado sola cuando el monto '
                       'del hito cuadra con el de la factura; si sigue aquí, márcalo en la obra (Dinero → el hito → «Ya cobré»): ese '
                       'dinero ya está contado en «Cobrado».' end,
                    case when v_n3 > 0 then
                       left(v_d3, 1200) || ' → su hito dice «cobrado» (el cliente lo ve en su portal como «Paid») y la factura no está '
                       'marcada como cobrada y en el libro todavía debe: un pago que se deshizo o se devolvió. Si de verdad no se ha '
                       'cobrado, devuelve el hito a «facturado» en la obra (Dinero → el hito) y mira «Cobrado» de esa obra.' end) end;
  return next;

  -- 70 (aviso): una factura que no salió de la app con una «retención» que parece un porcentaje
  select count(*), string_agg(format('la factura #%s de %s (monto %s) dice retención %s%s', y.num, y.obra, fn_emision_usd(y.monto),
                                     trim_scale(y.retencion),
                                     case when y.en_libro then format(': al libro entraron %s a la retención por cobrar', fn_emision_usd(y.retencion))
                                          else '' end), '; ' order by y.num)
    into v_n, v_d
    from (select f.num, coalesce(p.nombre, f.proyecto_id) as obra, round(f.monto, 2) as monto, f.retencion,
                 f.contabilizado_en is not null as en_libro
            from facturas f
            left join proyectos p on p.id = f.proyecto_id
           where f.retencion > 0 and f.retencion <= 100 and f.estado <> 'anulada'
             and not exists (select 1 from emision_documentos d where d.factura_id = f.id)
             and f.retencion is distinct from
                 fn_emision_retencion(round(f.monto, 2), (fn_emision_retencion_de(f.proyecto_id)->>'pct')::numeric)) y;
  orden := 70; cuadre := 'facturas: ninguna retención que parezca un porcentaje'; nivel := 'aviso'; ok := v_n = 0;
  detalle := case when v_n = 0
                  then 'Ninguna factura hecha fuera de la app trae una retención entre 0 y 100 que no cuadre con el porcentaje de su obra.'
                  else left(v_d, 1500) || ' → la retención de una factura va en DÓLARES (lo que el cliente retiene de esa factura). Si ahí '
                       'se escribió el porcentaje (lo hace la función de QuickBooks en las obras por contratista), el libro tiene mal '
                       'repartido lo por cobrar y lo retenido de esa factura: avisa; se corrige con un asiento entre las dos cuentas.' end;
  return next;

  -- 72 (aviso): ninguna factura fechada desde el corte que no salió de la app; ni una hecha fuera —de la fecha que sea— con
  -- un número con la forma de la serie (la serie lo salta para no darlo dos veces) o con el mismo número que una de la app.
  select count(*), string_agg(format('#%s (del %s, %s%s)', f.num, fn_emision_dia(f.fecha), fn_emision_usd(round(f.monto, 2)),
                                     case when exists (select 1 from emision_documentos d where d.numero = f.num)
                                            then '; lleva el MISMO número que una factura de la app'
                                          when f.num ~ v_patron then '; lleva un número con la forma de la serie: la serie lo salta'
                                          else '' end), ', ' order by f.fecha, f.id)
    into v_n, v_d
    from facturas f
   where ((f.fecha >= cfg.corte and f.estado <> 'anulada') or coalesce(f.num ~ v_patron, false))
     and not exists (select 1 from emision_documentos d where d.factura_id = f.id);
  orden := 72; cuadre := 'facturas: desde el corte, todas salen de la app'; nivel := 'aviso'; ok := v_n = 0;
  detalle := case when v_n = 0 then format('Ninguna factura fechada desde el %s se hizo fuera de la app, y ninguna de fuera lleva un '
                                           'número de la serie.', fn_emision_dia(cfg.corte))
                  else left(v_d, 1500) || format(' → desde el %s se factura por la app: esas se hicieron por otro camino '
                       '(¿QuickBooks?, ¿a mano en la ficha?). Mira si están bien así. La que lleva un número con la forma de la serie: '
                       'la app salta ese número para no darlo dos veces. La que lleva el mismo número que una factura de la app: una '
                       'de las dos sobra; avisa.', fn_emision_dia(cfg.corte)) end;
  return next;

  -- 75 (aviso): anuladas en el libro y sin cerrar aquí; una factura de la retención que reclama lo de una anulada; hitos
  -- con dos facturas vivas de antes; y hitos que la ficha sigue teniendo como facturados con su factura anulada
  select count(*), string_agg(y.que, '; ' order by y.que) into v_n, v_d
    from (select format('la factura %s está anulada en el libro y aquí sigue como emitida', d.numero) as que
            from emision_documentos d
            join facturas f on f.id = d.factura_id
           where d.estado = 'emitida' and d.anulado_el is null and f.estado = 'anulada'
          union all
          select format('la factura de la retención %s reclama lo retenido de la factura %s, que está anulada', r.numero,
                        coalesce(rl.ref->>'numero', '#' || f.num))
            from emision_documentos r
            join emision_lineas rl on rl.documento_id = r.id
            join facturas f on f.id::text = rl.ref->>'factura_id'
           where r.forma = 'retencion' and r.estado = 'emitida' and r.anulado_el is null and f.estado = 'anulada'
          union all
          select format('el hito «%s» de %s tiene %s facturas vivas de antes (%s)', h.titulo, coalesce(p.nombre, h.proyecto_id), x.n, x.nums)
            from (select coalesce(d.hito_id, f.hito_id) as hito_id, count(*) as n, string_agg(f.num, ', ' order by f.id) as nums
                    from facturas f
                    left join emision_documentos d on d.factura_id = f.id and d.anulado_el is null
                   where f.estado <> 'anulada' and coalesce(d.hito_id, f.hito_id) is not null
                   group by coalesce(d.hito_id, f.hito_id)
                  having count(*) > 1 and not bool_or(d.id is not null)) x
            join hitos h on h.id = x.hito_id
            left join proyectos p on p.id = h.proyecto_id
          union all
          -- (un hito que la ficha SIGUE teniendo como facturado, sin ninguna factura viva, y con su factura ANULADA todavía
          -- apuntándolo: se anuló desde Contabilidad —por c3, que no sabe de hitos; así se anula una de QuickBooks— y nadie
          -- devolvió el hito a pendiente. La de la app que sigue sin cerrar aquí ya sale arriba: aquí no se repite)
          select format('el hito «%s» de %s sigue como facturado en la ficha y %s: no tiene ninguna factura viva', h.titulo,
                        coalesce(p.nombre, h.proyecto_id),
                        case when x.n = 1 then 'su factura ' || x.nums || ' está anulada' else 'sus facturas ' || x.nums || ' están anuladas' end)
            from hitos h
            left join proyectos p on p.id = h.proyecto_id
           cross join lateral (select count(*) as n,
                                      string_agg(f.num || coalesce(' (nota de crédito ' || n.numero || ')', ''), ', ' order by f.id) as nums
                                 from facturas f
                                 left join notas_credito n on n.anula_a = f.id
                                where f.hito_id = h.id and f.estado = 'anulada') x
           where h.estado = 'facturado' and x.n > 0
             and not exists (select 1 from fn_emision_factura_de_hito(h.id))
             and not exists (select 1 from emision_documentos d
                               join facturas f on f.id = d.factura_id
                              where d.hito_id = h.id and d.forma = 'hito' and d.estado = 'emitida' and d.anulado_el is null
                                and f.estado = 'anulada')) y;
  orden := 75; cuadre := 'facturas: ninguna anulación a medias, ningún hito con dos facturas de antes'; nivel := 'aviso'; ok := v_n = 0;
  detalle := case when v_n = 0 then 'Toda factura de la app anulada en el libro está cerrada aquí, ninguna factura de la retención reclama lo de '
                                    'una anulada, ningún hito trae dos facturas vivas de antes, y ninguno sigue como facturado en la ficha '
                                    'con su factura anulada.'
                  else left(v_d, 1500) || ' → la anulada: ábrela en Facturación y toca Anular (termina lo de aquí y suelta su hito; si ya '
                       'sale anulada y no ofrece el botón, avisa y se hace). La de la retención que reclama una anulada: anúlala y haz otra '
                       '(el cliente tiene una cuenta que ya no es). El hito con dos facturas de antes: mira cuál sobra. El hito que sigue '
                       'como facturado con su factura anulada: si no se volvió a facturar por otro lado, está SIN FACTURAR, y para hacer la '
                       'buena tiene que volver antes a pendiente; si sí se volvió a facturar (en QuickBooks), esa factura tiene que quedar '
                       'enlazada a su hito. La ficha no tiene botón para ninguna de las dos cosas: avisa y se hace.' end;
  return next;

  -- 80 (aviso): el pago en línea como se decidió (12-nov-2026: solo por cuenta de banco; la tarjeta, apagada). Cada cosa,
  -- con qué hacer.
  select count(*), string_agg(y.que, '; ' order by y.que) into v_n, v_d
    from (select format('la factura %s se cobró con tarjeta (%s): su enlace no estaba restringido a cuenta de banco, y la comisión de la '
                        'tarjeta la pagó la empresa → avisa para revisar cómo se crean los enlaces', d.numero, fn_emision_usd(s.monto)) as que
            from fn_emision_pagos() s
            join emision_documentos d on d.factura_id = s.factura_id
           where s.medio = 'tarjeta' and s.estado not in ('fallido', 'iniciado')
             and not (fn_emision_tarjeta_lista() and cfg.tarjeta_pct is not null)
          union all
          select format('el porcentaje de la tarjeta está puesto (%s %%) y la tarjeta sigue apagada → quítalo de los ajustes de facturación '
                        'hasta que la tarjeta se pueda encender', trim_scale(cfg.tarjeta_pct))
           where cfg.tarjeta_pct is not null and not fn_emision_tarjeta_lista()
          union all
          select format('la factura %s está anulada y tiene un pago por cuenta de banco en camino (%s): cuando entre, los cobros en línea '
                        'lo dejarán de anticipo de la obra → cuando llegue, aplícalo a la factura buena (o devuélvelo)', d.numero,
                        fn_emision_usd(sum(s.monto)))
            from fn_emision_pagos() s
            join emision_documentos d on d.factura_id = s.factura_id
            join facturas f on f.id = d.factura_id
           where s.estado in ('iniciado', 'en_camino') and (d.anulado_el is not null or f.estado = 'anulada')
           group by d.numero) y;
  orden := 80; cuadre := 'facturas: el pago en línea, solo por cuenta de banco'; nivel := 'aviso'; ok := v_n = 0;
  detalle := case when v_n = 0 then 'Ninguna factura de la app se cobró con tarjeta, el porcentaje de la tarjeta está vacío y ninguna '
                                    'anulada tiene un pago en camino. ' || fn_emision_tarjeta_texto()
                  else left(v_d, 1500) || '.' end;
  return next;

  -- 85 (aviso): los datos de la empresa y el «How to pay», puestos cuando se acerca el corte
  v_d := concat_ws(' y ', case when coalesce(btrim(cfg.empresa->>'nombre'), '') = '' then 'los datos de la empresa' end,
                          case when btrim(cfg.como_pagar) = '' then 'el texto «How to pay»' end);
  orden := 85; cuadre := 'facturas: los datos de la empresa y el «How to pay»'; nivel := 'aviso';
  ok := v_d = '' or v_hoy < cfg.corte - 14;
  detalle := case when v_d = '' then 'Los datos de la empresa y el «How to pay» están puestos.'
                  when v_hoy < cfg.corte - 14
                    then format('Faltan %s en los ajustes de facturación; se piden desde dos semanas antes del corte (%s).', v_d,
                                fn_emision_dia(cfg.corte))
                  else format('Faltan %s en los ajustes de facturación → sin eso no se puede emitir ninguna factura: ponlos en '
                              'Facturación → Ajustes (en inglés: los ve el cliente).', v_d) end;
  return next;

  -- 90: las protecciones de la capa (por nombre exacto), y los candados del bucket «facturas» si esta base tiene Storage
  -- (sus policies se leen del catálogo: solo el dueño, con el código del teléfono, sube y lee; nadie borra ni pisa).
  select count(*), string_agg(y.que, '; ') into v_n, v_d
    from (select pr.proname || ' es SECURITY DEFINER' as que
            from pg_catalog.pg_proc pr
           where pr.pronamespace = 'public'::regnamespace and pr.proname = any (c_fn) and pr.prosecdef and pr.proname <> 'fn_emision_numerar'
          union all
          select 'la función del número ya no es la de un trigger con los permisos del dueño de la base'
            from pg_catalog.pg_proc pr
           where pr.pronamespace = 'public'::regnamespace and pr.proname = 'fn_emision_numerar'
             and (not pr.prosecdef or pr.prorettype <> 'trigger'::regtype)
          union all
          select format('%s la puede ejecutar %s', pr.proname, g.r)
            from pg_catalog.pg_proc pr cross join (values ('anon'), ('service_role')) g(r)
           where pr.pronamespace = 'public'::regnamespace and pr.proname = any (c_fn) and has_function_privilege(g.r, pr.oid, 'execute')
          union all
          select pr.proname || ' la puede ejecutar authenticated'
            from pg_catalog.pg_proc pr
           where pr.pronamespace = 'public'::regnamespace
             and pr.proname in ('fn_emision_precondiciones', 'fn_emision_guarda', 'fn_emision_numerar', 'fn_emision_pegado')
             and has_function_privilege('authenticated', pr.oid, 'execute')
          union all
          select c.relname || case when not c.relrowsecurity then ' sin RLS' else ' sin su policy de lectura del dueño' end
            from pg_catalog.pg_class c
           where c.relnamespace = 'public'::regnamespace and c.relkind = 'r' and c.relname = any (c_tablas)
             and (not c.relrowsecurity
                  or not exists (select 1 from pg_catalog.pg_policy pl
                                  where pl.polrelid = c.oid and pl.polname = c.relname || '_dueno' and pl.polcmd = 'r'))
          union all
          select format('%s puede %s en %s', g.r, q.q, c.relname)
            from pg_catalog.pg_class c
            cross join (values ('anon'), ('service_role')) g(r)
            cross join (values ('SELECT'), ('INSERT'), ('UPDATE'), ('DELETE'), ('TRUNCATE')) q(q)
           where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'v')
             and (c.relname = any (c_tablas) or c.relname = any (c_vistas))
             and has_table_privilege(g.r, c.oid, q.q)
          union all
          select format('authenticated puede %s en %s', q.q, c.relname)
            from pg_catalog.pg_class c
            cross join (values ('DELETE'), ('TRUNCATE')) q(q)
           where c.relnamespace = 'public'::regnamespace and c.relkind = 'r' and c.relname = any (c_tablas)
             and not (q.q = 'DELETE' and c.relname in ('emision_documentos', 'emision_lineas'))
             and has_table_privilege('authenticated', c.oid, q.q)
          union all
          select c.relname || ' sin security_invoker'
            from pg_catalog.pg_class c
           where c.relnamespace = 'public'::regnamespace and c.relkind = 'v' and c.relname = any (c_vistas)
             and not coalesce((select o.option_value::boolean from pg_options_to_table(c.reloptions) o
                                where o.option_name = 'security_invoker'), false)
          union all
          select format('la guarda %s de %s %s', x.tg, x.t,
                        case when tg.oid is null then 'no está' when tg.tgenabled not in ('O', 'A') then 'está apagada'
                             else 'tiene otra función' end)
            from (select t.t, 'trg_' || t.t || s.s as tg, 'fn_emision_guarda' as fn
                    from unnest(c_tablas) t(t) cross join (values ('_guarda'), ('_sin_truncate')) s(s)
                  union all
                  select 'emision_serie', 'trg_emision_serie_numerar', 'fn_emision_numerar') x
            left join pg_catalog.pg_trigger tg on tg.tgrelid = to_regclass('public.' || x.t) and tg.tgname = x.tg
           where tg.oid is null or tg.tgenabled not in ('O', 'A')
              or tg.tgfoid is distinct from to_regprocedure('public.' || x.fn || '()')
          union all
          select 'el bucket de las facturas: ' || b.que
            from (select 'la tabla de Storage no tiene sus candados encendidos (RLS)' as que
                   where not coalesce((select c.relrowsecurity from pg_catalog.pg_class c
                                        where c.oid = to_regclass('storage.objects')), false)
                  union all
                  select format('falta el candado «%s»', n.n)
                    from unnest(c_bucket_aal || c_bucket_cierra) n(n)
                   where not exists (select 1 from pg_catalog.pg_policy pl
                                      where pl.polrelid = to_regclass('storage.objects') and pl.polname = n.n)
                   group by n.n
                  union all
                  select format('el candado «%s» no pide el código del teléfono', pl.polname)
                    from pg_catalog.pg_policy pl
                   where pl.polrelid = to_regclass('storage.objects') and pl.polname = any (c_bucket_aal)
                     and coalesce(pg_get_expr(pl.polqual, pl.polrelid), '') || coalesce(pg_get_expr(pl.polwithcheck, pl.polrelid), '')
                         not like '%aal2%'
                  union all
                  select format('el candado «%s» ya no es de los que cierran', pl.polname)
                    from pg_catalog.pg_policy pl
                   where pl.polrelid = to_regclass('storage.objects') and pl.polname = any (c_bucket_cierra) and pl.polpermissive) b
           where v_storage) y;
  orden := 90; cuadre := 'facturas: protecciones de la capa'; nivel := 'cuadre'; ok := v_n = 0;
  detalle := case when v_n = 0
                  then 'Solo la función del número corre con los permisos del dueño de la base (es de trigger y nadie la ejecuta '
                       'suelta); ninguna la ejecutan anon ni service_role; las tablas con RLS y su guarda; las vistas '
                       'security_invoker; '
                       || case when v_storage then 'y el bucket de las facturas, solo para el dueño con su código del teléfono (nadie '
                                                   'borra ni pisa).'
                               else 'esta base no tiene Storage: el bucket de las facturas no se mira aquí.' end
                  else left(v_d, 1500) || ' → vuelve a pegar c11-emision.sql (lo pone como debe).' end;
  return next;
end $$;
revoke execute on function public.fn_emision_control() from public, anon, service_role;
grant  execute on function public.fn_emision_control() to authenticated;
comment on function public.fn_emision_control() is 'c11: el control de la facturación (lo que enseña v_emision_control): orden, cuadre, nivel (cuadre o aviso), ok y el detalle en llano. Solo lee; a quien no es el dueño no le devuelve nada.';
-- ---------------------------------------------------------------------
-- 4 · LO QUE SE COMPRUEBA EN LA BASE (solo lee). Si algo no sale como se
--     espera, para con MX000 y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
do $$
declare
  v_filas text[] := '{}';
  v_ya    boolean := current_setting('mx_pb.ya', true) = 'ya';
  v_x     text;
  v_h     text;
  v_mal   text := '';
  v_gasto text;
  v_pas   text;
  v_nc    int;
  v_nd    int;
  v_no    int;
  v_nm    int;
  v_n1    int;
  v_d1    text;
  v_n2    int;
  v_d2    text;
  c_ini   constant text := '^El banco dice que este dinero (va a|lo deposita|viene de) ';
  c_fin   constant text := ' No se registró nada. Se contesta en la tarjeta nueva de ese movimiento, en la Bandeja: ahí, si de verdad es '
                           'otra cosa, lo eliges en la lista y te pregunto por qué. Si ahora no te sale así, vuelve a abrir la Bandeja en un rato.';
  c_hoy constant text[][] := array[
    array['fn_bandeja_version()', '28d1751a27e7f8fbf21e9e5fc0b605f0'],
    array['fn_bandeja_freno_c8(uuid,jsonb)', '107fc6c59894790e87d333f1d7e6c014'],
    array['fn_bandeja_hito_cobrado(bigint)', 'e347986bee1f2d1508ca47d10eb759f5'],
    array['fn_bandeja_cobrado_sube(text,numeric)', '5f85bb271a9076b2f272722592cd9628'],
    array['fn_bandeja_cobrado_tope(bigint,numeric,numeric)', 'b3754ac01a853eb0d8e7fa06a32304f3'],
    array['fn_bandeja_proyectos(uuid,date)', '7ce68be2a578b12fa7578649851f633e'],
    array['fn_bandeja_cobradas(jsonb)', '8bd4805c43e5a56646602b93717d812f'],
    array['fn_bandeja_deshacer(uuid,text,jsonb)', '6eb5508ffdc6cb966fdf1325693c453e'],
    array['fn_bandeja_solo(jsonb)', 'b7c03d26c189937838bc546b5231513a'],
    array['fn_bandeja_solo_programado()', 'a577c6a6a8a167f97e3413f1b61326a6'],
    array['fn_emision_control()', '419408acf86f5d213166b5c6fc832e82']];
begin
  if public.fn_bandeja_version() is distinct from 2026120901 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 9-dic NO se aplicó, no se tocó nada: la marca de la Bandeja quedó en %s, y es 2026120901.',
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
      message = format('El arreglo del 9-dic NO se aplicó, no se tocó nada: no quedó como debe (%s). Pega el archivo entero, sin cortar, y '
                       'ejecútalo de una vez.', v_mal);
  end if;
  -- los permisos: lo nuevo es del dueño por la API (como lo demás de la Bandeja), nunca de anon ni de service_role; el freno no es
  -- de la API; ninguna SECURITY DEFINER; y cada función de la Bandeja lleva su comentario
  select string_agg(p.proname, ', ' order by p.proname) into v_x
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace
     and ((p.proname like 'fn\_bandeja\_%'
           and (p.prosecdef or has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('service_role', p.oid, 'execute')
                or coalesce(obj_description(p.oid, 'pg_proc'), '') not like 'c17: %'))
          or (p.proname in ('fn_bandeja_hito_cobrado', 'fn_bandeja_cobrado_sube', 'fn_bandeja_cobrado_tope', 'fn_bandeja_cobradas', 'fn_bandeja_proyectos',
                            'fn_bandeja_deshacer', 'fn_bandeja_solo')
              and not has_function_privilege('authenticated', p.oid, 'execute'))
          or (p.proname in ('fn_bandeja_freno_c8', 'fn_bandeja_solo_programado') and has_function_privilege('authenticated', p.oid, 'execute'))
          or (p.proname = 'fn_emision_control'
              and (p.prosecdef or has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('service_role', p.oid, 'execute')
                   or not has_function_privilege('authenticated', p.oid, 'execute'))));
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 9-dic NO se aplicó, no se tocó nada: los permisos no quedaron como deben (%s).', left(v_x, 400));
  end if;
  v_filas := v_filas || case when v_ya
    then 'ok: ya tenía este arreglo (la Bandeja de la marca 2026120901): no cambió nada, y se comprobó otra vez'
    else 'ok: la marca de la Bandeja es 2026120901' end::text;
  v_filas := v_filas || (case when v_ya then 'ok: ya tenía lo del hito: ' else 'ok: ' end
    || 'cuando cobres una factura en la Bandeja, su hito pasa solo de «facturado» a «cobrado» si su monto cuadra con el de la factura (a un dólar); el que ya estaba cobrado o en pendiente no se toca, y «Deshacer» lo devuelve a «facturado»');
  v_filas := v_filas || (case when v_ya then 'ok: ya tenía la rutina: ' else 'ok: ' end
    || 'cuando un pago en línea deje una factura sin saldo, la app la marcará cobrada en su obra, sumará ese dinero a «Cobrado» una sola vez y pasará su hito a «cobrado»: cada vez que abras la Bandeja con tu código del teléfono, y en la tarea de la mañana y de la tarde aunque no la abras (también con lo de «entra solo» apagado). Lo que marque queda apuntado en la Bandeja, en «Lo que la app marcó sola en tus obras». Si esa rutina falla, lo dirá la Bandeja');
  -- LO QUE LA RUTINA VA A HACER LA PRIMERA VEZ (solo se cuenta, con sus mismas reglas: aquí no se marca nada)
  select count(*), string_agg('#' || t.num, ', ' order by t.id) filter (where t.rn <= 8) into v_n1, v_d1
    from (select f.id, f.num, row_number() over (order by f.id) as rn
            from public.facturas f
            join public.facturas_cobro c on c.id = f.id
           where not coalesce(f.pagada, false) and coalesce(f.estado, 'emitida') = 'emitida' and f.contabilizado_en is not null and f.monto > 0
             and coalesce(c.saldo_cxc, 0) = 0 and coalesce(c.saldo_retencion, 0) = 0 and coalesce(c.cobrado_libro, 0) > 0
             and coalesce(c.cobrado_libro, 0) + coalesce(c.descuento_libro, 0) = round(f.monto, 2)) t;
  select count(*), string_agg('#' || t.num, ', ' order by t.id) filter (where t.rn <= 8) into v_n2, v_d2
    from (select f.id, f.num, row_number() over (order by f.id) as rn
            from public.facturas f
            join public.hitos h on h.id = f.hito_id
            join public.facturas_cobro c on c.id = f.id
           where coalesce(f.pagada, false) and coalesce(f.estado, 'emitida') = 'emitida' and f.contabilizado_en is not null and f.monto > 0
             and h.estado = 'facturado' and abs(round(f.monto, 2) - round(h.monto, 2)) <= 1
             and coalesce(c.saldo_cxc, 0) = 0 and coalesce(c.saldo_retencion, 0) = 0 and coalesce(c.cobrado_libro, 0) > 0
             and coalesce(c.cobrado_libro, 0) + coalesce(c.descuento_libro, 0) = round(f.monto, 2)) t;
  v_filas := v_filas || case when v_n1 = 0 and v_n2 = 0
    then 'ok: hoy no hay ninguna factura que el libro tenga cobrada entera y la ficha no, ni ningún hito atrasado: al abrir la Bandeja (y en la tarea de la mañana y de la tarde) no cambiará nada'
    else format('ok: OJO, la primera vez que abras la Bandeja (o en la próxima tarea de la mañana o de la tarde, lo que pase antes) la app pondrá al día lo que el libro ya tiene cobrado: %s%s. Quedará apuntado en la Bandeja, en «Lo que la app marcó sola en tus obras»: míralo después en la ficha de esas obras; si algo no es así, avisa. Si en alguna de esas obras «Cobrado» ya iba por detrás de sus facturas cobradas, la app suma solo el dinero de la factura que marca: lo atrasado de antes no lo toca (la ficha lo sigue avisando como «Cobrado no cuadra»: eso lo corriges tú)%s',
                case when v_n1 = 0 then 'ninguna factura por marcar'
                     else format('marcará cobrada%s %s factura%s (%s%s), sumará a «Cobrado» de su obra lo que falte, sin contarlo dos veces, y pasará su hito a «cobrado» si cuadra',
                                 case when v_n1 = 1 then '' else 's' end, v_n1, case when v_n1 = 1 then '' else 's' end, v_d1,
                                 case when v_n1 > 8 then '…' else '' end) end,
                case when v_n2 = 0 then ''
                     else format('; y pasará a «cobrado» %s hito%s que seguía%s en «facturado» con su factura ya marcada (el de %s%s), sin sumar nada',
                                 v_n2, case when v_n2 = 1 then '' else 's' end, case when v_n2 = 1 then '' else 'n' end, v_d2,
                                 case when v_n2 > 8 then '…' else '' end) end,
                case when v_n1 + v_n2 > 30
                     then format('. Son %s: la lista de la Bandeja enseña las últimas 30 (la app guarda las últimas 100), así que míralas ese mismo día', v_n1 + v_n2)
                     else '' end) end;
  -- el aviso 64 de la facturación
  if not exists (select 1 from public.v_emision_control k where k.orden = 64 and k.nivel = 'aviso') then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 9-dic NO se aplicó, no se tocó nada: el control de la facturación no contestó su aviso 64.';
  end if;
  v_filas := v_filas || (case when v_ya then 'ok: ya tenía el aviso: ' else 'ok: ' end
    || 'el aviso 64 de Facturación ahora mira también el hito (la factura cobrada y marcada cuyo hito sigue como «facturado»; y el hito que dice «cobrado» de una factura que todavía debe). Hoy: '
    || (select case when k.ok then 'en verde' else 'avisa de ' || left(replace(k.detalle, chr(10), ' '), 300) end
          from public.v_emision_control k where k.orden = 64));
  -- EL FRENO, con lo que hoy espera en la Bandeja (solo lee): lo de un prestamista frena como un gasto entero Y con un centavo a
  -- una deuda y el resto como gasto (lo que antes pasaba); entero a la deuda de ese prestamista, pasa; y lo demás no frena
  select k.codigo into v_gasto
    from public.cuentas k
   where k.tipo in ('gasto', 'otro_gasto') and k.imputable and coalesce((to_jsonb(k)->>'activa')::boolean, true)
     and k.regla_obra is distinct from 'obligatoria' and coalesce(to_jsonb(k)->>'saldo_normal', 'debe') <> 'haber'
     and k.codigo <> '7100'
   order by (k.codigo = '6500') desc, k.codigo
   limit 1;
  select k.codigo into v_pas from public.cuentas k where k.tipo = 'pasivo' and k.imputable order by (k.codigo = '2540') desc, k.codigo limit 1;
  if v_gasto is null or v_pas is null then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 9-dic NO se aplicó, no se tocó nada: no hay en el plan una cuenta de gasto y una de deuda con las que comprobarlo.';
  end if;
  select count(*) filter (where t.pr and t.monto < 0), count(*) filter (where t.pr and t.monto > 0), count(*) filter (where not t.pr),
         count(*) filter (where (t.pr and (t.g is null or t.g !~ c_ini or right(t.g, length(c_fin)) <> c_fin
                                           or t.c is null or t.c !~ c_ini or right(t.c, length(c_fin)) <> c_fin or t.d is not null))
                             or (not t.pr and (t.g is not null or t.c is not null)))
    into v_nc, v_nd, v_no, v_nm
    from (select mb.monto, pr.pr is not null as pr,
                 public.fn_bandeja_freno_c8(mb.id, jsonb_build_array(jsonb_build_object('cuenta', v_gasto))) as g,
                 case when abs(mb.monto) > 0.01
                      then public.fn_bandeja_freno_c8(mb.id, jsonb_build_array(
                             jsonb_build_object('cuenta', v_pas, 'monto', '0.01'),
                             jsonb_build_object('cuenta', v_gasto, 'monto', (abs(mb.monto) - 0.01)::numeric(14,2)::text)))
                      else public.fn_bandeja_freno_c8(mb.id, jsonb_build_array(jsonb_build_object('cuenta', v_gasto))) end as c,
                 case when pr.pr is not null
                      then public.fn_bandeja_freno_c8(mb.id, jsonb_build_array(jsonb_build_object('cuenta', coalesce(pr.pr->>'cuenta', '2540')))) end as d
            from public.movimientos_banco mb
           cross join lateral (select public.fn_bandeja_prestamista(mb.desc_norm) as pr) pr
           where mb.estado = 'pendiente' and mb.monto <> 0) t;
  if v_nm > 0 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 9-dic NO se aplicó, no se tocó nada: en %s de los movimientos que esperan, el freno no contestó lo '
                       'que tenía que contestar.', v_nm);
  end if;
  v_filas := v_filas || (case when v_ya then 'ok: ya tenía el freno más estrecho: ' else 'ok: ' end
    || 'por el botón de antes de la IA, lo de un prestamista ya no entra con un centavo a una deuda y el resto como gasto: solo pasa lo que va entero a la deuda de ese prestamista y a sus intereses. '
    || case when v_nc + v_nd = 0
            then format('Hoy no espera en la Bandeja ningún movimiento de un prestamista (de %s que esperan)', v_no)
            else format('Comprobado con %s que hoy %s en la Bandeja (%s; %s), sin registrar nada',
                        case when v_nc + v_nd = 1 then 'el movimiento de un prestamista' else 'los ' || (v_nc + v_nd) || ' movimientos de un prestamista' end,
                        case when v_nc + v_nd = 1 then 'espera' else 'esperan' end,
                        case when v_nc = 1 then '1 que sale' else v_nc || ' que salen' end,
                        case when v_nd = 1 then '1 que entra' else v_nd || ' que entran' end) end);
  -- nada de lo guardado cambió
  execute current_setting('mx_pb.foto_sql') into v_x;
  if current_setting('mx_pb.foto', true) is distinct from v_x then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 9-dic NO se aplicó, no se tocó nada: algo de lo guardado cambió mientras se pegaba (una factura, un hito, '
                'un movimiento, un asiento). Pégalo otra vez con la app cerrada.';
  end if;
  v_filas := v_filas || 'ok: nada de lo guardado cambió al pegar: las facturas, los hitos, «Cobrado» de cada obra, los movimientos del banco, los cobros y los asientos siguen como estaban'::text;
  -- los cuadres de la Bandeja y de la facturación: los mismos que antes de pegar (si alguno ya estaba en rojo, no es de este arreglo)
  v_x := concat_ws('|',
    (select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok),
    (select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') from public.v_emision_control k where k.nivel = 'cuadre' and not k.ok));
  if v_x is distinct from current_setting('mx_pb.cuadres', true) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 9-dic NO se aplicó, no se tocó nada: algún cuadre de la Bandeja o de la facturación cambió al '
                       'pegarlo (antes en rojo: %s; después: %s).', coalesce(nullif(current_setting('mx_pb.cuadres', true), '|'), 'ninguno'),
                       coalesce(nullif(v_x, '|'), 'ninguno'));
  end if;
  v_filas := v_filas || case when v_x = '|' then 'ok: los cuadres de la Bandeja y de la facturación, en verde'
    else 'ok: los cuadres de la Bandeja y de la facturación están igual que antes de pegar. OJO, no es de este arreglo y ya estaba así: en rojo, de la Bandeja, ' || coalesce(nullif(split_part(v_x, '|', 1), ''), 'ninguno') || '; de la facturación, ' || coalesce(nullif(split_part(v_x, '|', 2), ''), 'ninguno') end::text;
  v_filas := v_filas || 'ok: listo. Falta publicar la app (para que no te ofrezca sumar dos veces a «Cobrado»). No hay que desplegar ninguna función ni tocar «Casar otra vez»'::text;
  perform set_config('mx_pb.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_pb.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
