-- =====================================================================
-- Arreglo del 14-dic-2026 (C-F29): LA OBRA DE ESE DÍA, SOLO EN LO QUE
-- PUEDE LLEVARLA. Para la base que ya tiene pegado el lote del 9-dic (la
-- Bandeja nueva de la marca 2026120901: el archivo 15 de ese lote,
-- docs/conta/arreglos/2026-12-09-cobrado-y-freno.sql). Se pega ENTERO en el
-- SQL Editor y se ejecuta (Run) de una vez. Pegarlo dos veces no cambia
-- nada (la segunda dice «ya tenía»).
--
-- POR QUÉ. Cuando un cargo sale con una cuenta que va a una obra (material,
-- equipo y renta, subcontratos…), la Bandeja le propone la obra donde
-- estuvo la cuadrilla ese día («La obra: ese día la cuadrilla trabajó solo
-- en esa obra»), o la de la visita del calendario. Al preparar el cierre de
-- octubre y noviembre salía en cargos que nunca van a una obra: la
-- hipoteca, cuotas de un prestamista, seguros, la suscripción del programa
-- de contabilidad, compras a plazos, Zelle personales, peajes, gasolina,
-- cosas de la casa, la renta de un contenedor y una impresora. Bastaba con
-- que la cuenta que salía (casi siempre la de la IA de antes) fuera de las
-- que piden obra. Con un «Así es», ese gasto se iba al costo de una obra.
--
-- QUÉ HACE: lo mismo que deja la c17-bandeja.sql de hoy, sin volver a
-- pegarla entera. La obra de ese día se propone SOLO si el cargo puede
-- llevarla. No se propone si:
--   · no es una compra: la nómina, dinero entre tus cuentas, un retiro de
--     cajero, o algo que el banco ya reconoce como la cuota de un préstamo
--     o un cargo del banco o de la tarjeta;
--   · va a un prestamista (un préstamo o una línea dados de alta);
--   · se repite cada mes por el mismo monto, al centavo y cerca del mismo
--     día del mes (una cuota, un seguro, una suscripción, una renta),
--     contando lo de antes del corte (lo de septiembre, que entró
--     «ignorado»). Basta con dos meses si esa contraparte no cobra nada
--     más en esas semanas (la hipoteca de octubre y la de noviembre). Un
--     monto parecido no cuenta, ni lo que se paga cada semana por lo mismo
--     (el Zelle a un subcontratista), ni lo que se compra a menudo por el
--     mismo precio (una tienda de material siempre tiene otras compras);
--   · lo que me dijiste de ese comercio, o lo que ya se registró de él, es
--     algo tuyo o un gasto que no va a una obra;
--   · el nombre del comercio dice que es algo personal o un gasto que no va
--     a una obra (gasolina y peajes, seguros, teléfono, programas…).
-- Entonces la tarjeta sigue proponiendo la cuenta, pero sin obra: te la
-- pide y dice por qué no te propone la de ese día («No te propongo la obra
-- de ese día: se repite cada mes por el mismo monto…»), sin hablar de la
-- cuadrilla, y al «Dímelo» no le llega la obra del día (ni lo que el banco
-- escribe de la obra de la visita). Una tienda de material (o un
-- proveedor) sigue con su obra de ese día, como hasta hoy.
-- EN UN GRUPO, «la del día de cada uno» le sigue poniendo a cada compra la
-- obra de su día; la que no puede llevarla se queda, pide su obra y dice
-- por qué (en la lista del grupo y al decidirlo). El grupo deja de
-- ofrecerla solo si no se la pondría a ninguna: una sola compra así ya no
-- se la quita a todas las demás de una tienda de material. La marca de la
-- Bandeja pasa a 2026121401.
--
-- QUE NO SE ALARGUE LA LECTURA (segunda revisión del mismo día): con la
-- Bandeja de un cierre —cientos de compras de una tienda en días con la
-- cuadrilla, y el libro con su historia— mirar todo esto en cada tarjeta
-- llevaba la primera lectura de la Bandeja por encima del corte de la
-- API. Ahora lo ya registrado de una contraparte y «se repite cada mes»
-- se miran una vez por grupo, y lo contestado en la Bandeja se lee por un
-- índice nuevo: la lectura tarda como antes de este arreglo.
--
-- UN GRUPO SIN RECOMENDACIÓN (tercera revisión del mismo día; el arreglo
-- sigue sin pegarse): al leer la Bandeja, la compra de un grupo sin
-- recomendación (un comercio que la app no reconoce) o con solo un aviso
-- (la cuota de un prestamista) se quedaba con la obra de la cuadrilla sin
-- mirar si podía llevarla, y el grupo seguía ofreciendo «la del día de
-- cada uno» aunque al decidirlo se quedaran todos esperando. Ahora también
-- se mira en esas: si no se le puede poner a ninguna, el grupo te pide la
-- obra para todos.
--
-- LO QUE NO TOCA: el libro (ningún asiento), ningún movimiento del banco,
-- lo que recuerdas, lo ya contestado, las propuestas de la IA de antes,
-- ninguna tabla ni permiso (solo añade un índice para leer más rápido lo
-- contestado en la Bandeja). Solo cambia lo que la Bandeja PROPONE: nada se
-- registra sin tu «Así es».
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera; si no, para con
-- MX000, no toca nada y dice qué pegar antes. AL FINAL comprueba lo que
-- arregla con los cargos que hoy esperan en la Bandeja (sin registrar
-- nada) y enseña filas «ok:»; si algo no sale como se espera, para con
-- MX000 y no queda nada hecho.
--
-- DESPUÉS: publicar la app (js/conta.js: para que la lista de un grupo
-- diga, compra por compra, cuál se queda porque no te propongo la obra de
-- ese día y por qué, para que un grupo no ofrezca «la del día de cada
-- uno» cuando no se la pondría a ninguna, tampoco sin recomendación, y
-- para que «Lo que dice el banco», en «Más opciones», no enseñe la obra de
-- la visita en una tarjeta a la que no se le propone la obra de ese día).
-- Hasta entonces la base ya no pone esa obra aunque se elija. No hay que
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
  -- función (con sus argumentos), su huella en el lote del 9-dic (c17 2026120901) y la de hoy. Las nuevas no tienen huella de antes.
  -- (Segunda revisión del 14-dic: las versiones anteriores de este arreglo, que no llegaron a pegarse, no son ni la de antes ni la
  -- de hoy: paran con MX000 sin tocar nada.)
  c_esperado constant text[][] := array[
    array['fn_bandeja_version()', '28d1751a27e7f8fbf21e9e5fc0b605f0', 'c454945954c2e83c5f9e1de5404eb778'],
    array['fn_bandeja_obra_dia_no(uuid,jsonb)', '', 'c8c1151041e8ab818617201859941e0b'],
    array['fn_bandeja_obra_dia_hist(text)', '', '14d8411b0cd53ac0d9606e42ebafc720'],
    array['fn_bandeja_obra_dia_mes(jsonb)', '', '1a9ab8747e3e4de52de04cb86a4b1694'],
    array['fn_bandeja_recomendar(uuid,jsonb)', '200be4419ea28eb9dd932d062b3a0e9a', 'd1f2083150e11312df610ec39a1e2790'],
    array['fn_bandeja_grupo(text,text,jsonb,jsonb)', 'c480f6c179aa3125aaac1da09584955c', '0939095c4e8be9dbfc9d9dfa0f0f56e1'],
    array['fn_bandeja_leer(jsonb)', 'aba956acc7d6511c7b9e5f2df6f6d440', '255e19d872269abb95bab156f0b66aae'],
    array['fn_bandeja_dimelo_contexto(uuid,uuid,text)', '7b7954c99c9e32c0d8f628fd213ef48e', '86f05d08ebef7d4b647ed28228496005']];
  -- (lo que recomienda un grupo cambia de firma: antes tres argumentos, hoy cuatro —el último, {n, de, por}—; está una de las dos)
  c_rec_vieja constant text := 'a89868469572deaff2d38221e3722096';
  c_rec_nueva constant text := 'a4ae8125a3b644fd216162551f94ded0';
begin
  if to_regprocedure('public.fn_bandeja_version()') is null or to_regprocedure('public.fn_bandeja_recomendar(uuid,jsonb)') is null
     or to_regprocedure('public.fn_bandeja_leer(jsonb)') is null or to_regclass('public.bandeja_config') is null
     or to_regclass('public.bandeja_hechos') is null or to_regclass('public.bandeja_memoria') is null then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 14-dic NO se aplicó, no se tocó nada: esta base no tiene la Bandeja nueva (c17-bandeja.sql) pegada.';
  end if;
  if not public.fn_desde_editor() then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 14-dic NO se aplicó, no se tocó nada: se pega en el SQL Editor de Supabase.';
  end if;
  v_ver := public.fn_bandeja_version();
  if v_ver is distinct from 2026120901 and v_ver is distinct from 2026121401 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic NO se aplicó, no se tocó nada: es para la Bandeja de la marca 2026120901, y esta base tiene '
                       'la de la %s. %s', v_ver,
                       case when v_ver > 2026121401 then 'Esa Bandeja ya trae este arreglo: no hace falta pegarlo.'
                            when v_ver < 2026120901
                            then 'Falta pegar antes el lote del 9-dic, en su orden (el archivo 15 es '
                                 'docs/conta/arreglos/2026-12-09-cobrado-y-freno.sql). Este va después.'
                            else 'Avisa antes de seguir.' end);
  end if;
  -- (lo que las funciones de hoy llaman)
  foreach v_x in array array['fn_bandeja_exigir_dueno()', 'fn_bandeja_contraparte(text,text,numeric,text,text)', 'fn_bandeja_prestamista(text)',
                             'fn_bandeja_prestamista_quiza(uuid[])', 'fn_bandeja_sugerida(text)', 'fn_bandeja_memoria_vale(text,text,text)',
                             'fn_bandeja_cuenta_llana(text)', 'fn_bandeja_obra_del_dia(date)', 'fn_bandeja_dia(date)', 'fn_bandeja_usd(numeric)',
                             'fn_bandeja_validar(uuid,text,jsonb)', 'fn_bandeja_hacer(uuid,text,jsonb,jsonb)',
                             'fn_bandeja_recordar(uuid,text,jsonb,boolean,text)', 'fn_bandeja_facturas()', 'fn_bandeja_elige(uuid)',
                             'fn_bandeja_opcion_cero(jsonb)', 'fn_bandeja_opcion_huella(jsonb)', 'fn_bandeja_categorias()',
                             'fn_bandeja_cuentas_propias()', 'fn_bandeja_control()', 'fn_bandeja_sin_datos(text)',
                             'fn_contador_exigir()', 'fn_contador_sin_datos_norm(text,text,text)', 'fn_fecha_miami(timestamptz)',
                             'fn_desde_editor()', 'es_dueno()'] loop
    if to_regprocedure('public.' || v_x) is null then
      v_f := v_f || case when v_f = '' then '' else ', ' end || v_x;
    end if;
  end loop;
  foreach v_x in array array['movimientos_banco', 'asiento_lineas', 'cuentas', 'horas', 'proyectos', 'contador_propuestas', 'bandeja_dimelo'] loop
    if to_regclass('public.' || v_x) is null then
      v_f := v_f || case when v_f = '' then '' else ', ' end || v_x;
    end if;
  end loop;
  if v_f <> '' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic NO se aplicó, no se tocó nada: a esta base le falta algo de lo que da por hecho (%s). '
                       'Falta pegar antes el lote del 9-dic; si ya está pegado, avisa.', v_f);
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
      v_mal := v_mal || format('%s%s no es la del lote del 9-dic ni la de hoy (su huella es %s)',
                               case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1], v_h);
    end if;
  end loop;
  -- (la de cuatro con la razón en texto es de una versión de este arreglo que no llegó a pegarse: no es ni la de antes ni la de hoy)
  if to_regprocedure('public.fn_bandeja_grupo_rec(text,text,boolean,text)') is not null then
    v_mal := v_mal || format('%sfn_bandeja_grupo_rec(text,text,boolean,text) no es la del lote del 9-dic ni la de hoy',
                             case when v_mal = '' then '' else '; ' end);
  end if;
  select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) into v_h
    from pg_proc p where p.oid = to_regprocedure('public.fn_bandeja_grupo_rec(text,text,boolean)');
  if v_h is not null and to_regprocedure('public.fn_bandeja_grupo_rec(text,text,boolean,jsonb)') is not null then
    v_mal := v_mal || format('%sfn_bandeja_grupo_rec está dos veces (con tres y con cuatro argumentos)', case when v_mal = '' then '' else '; ' end);
  elsif v_h is not null then
    if v_h = c_rec_vieja then
      v_vie := v_vie + 1;
    else
      v_mal := v_mal || format('%sfn_bandeja_grupo_rec(text,text,boolean) no es la del lote del 9-dic (su huella es %s)',
                               case when v_mal = '' then '' else '; ' end, v_h);
    end if;
  else
    select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) into v_h
      from pg_proc p where p.oid = to_regprocedure('public.fn_bandeja_grupo_rec(text,text,boolean,jsonb)');
    if v_h is null then
      if to_regprocedure('public.fn_bandeja_grupo_rec(text,text,boolean,text)') is null then
        v_mal := v_mal || format('%sfn_bandeja_grupo_rec no está', case when v_mal = '' then '' else '; ' end);
      end if;
    elsif v_h = c_rec_nueva then
      v_nue := v_nue + 1;
    else
      v_mal := v_mal || format('%sfn_bandeja_grupo_rec(text,text,boolean,jsonb) no es la de hoy (su huella es %s)',
                               case when v_mal = '' then '' else '; ' end, v_h);
    end if;
  end if;
  if v_mal <> '' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic NO se aplicó, no se tocó nada: %s. Alguien las cambió, y este arreglo las pisaría. Avisa '
                       'antes de seguir; si el cambio es bueno, se pega la c17-bandeja.sql de hoy, entera.', v_mal);
  end if;
  -- (la marca dice lo mismo que las funciones de la Bandeja; y no quedó a medias)
  if (v_ver = 2026121401) is distinct from (to_regprocedure('public.fn_bandeja_obra_dia_no(uuid,jsonb)') is not null)
     or (v_nue > 0 and v_vie > 0) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic NO se aplicó, no se tocó nada: la Bandeja dice que es de la marca %s, pero sus funciones no '
                       'son las de esa marca. Pega la c17-bandeja.sql de hoy, entera.', v_ver);
  end if;
  -- (ninguna función de la Bandeja es SECURITY DEFINER ni es de anon: lo que este arreglo deja tampoco)
  select string_agg(p.proname, ', ' order by p.proname) into v_x
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%'
     and (p.prosecdef or has_function_privilege('anon', p.oid, 'execute'));
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic NO se aplicó, no se tocó nada: los permisos de la Bandeja no están como los deja su archivo '
                       '(%s). Eso va antes: pega la c17-bandeja.sql de hoy, entera.', left(v_x, 400));
  end if;
  perform set_config('mx_od.ya', case when v_vie = 0 then 'ya' else 'antes' end, true);
  -- la foto de lo guardado, para comprobar al final que nada cambió; y los cuadres de antes
  -- (la consulta de la foto se guarda para repetirla igual al final)
  perform set_config('mx_od.foto_sql', $q$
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
  execute current_setting('mx_od.foto_sql') into v_x;
  perform set_config('mx_od.foto', v_x, true);
  perform set_config('mx_od.cuadres',
    (select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok), true);
end $$;

-- ---------------------------------------------------------------------
-- 2 · LA BANDEJA NUEVA: lo de la c17-bandeja.sql de hoy, tal cual: la
--     marca, la función que dice si un cargo puede llevar la obra de ese
--     día (con las dos que miran, una vez por grupo, lo ya registrado de
--     una contraparte y si un cargo se repite cada mes, y el índice de lo
--     contestado en la Bandeja), y las cuatro que la usan (la
--     recomendación de cada tarjeta, decidir por grupo, lo que recomienda
--     un grupo —con un argumento más: a cuántas no se les propone la obra
--     de ese día, y por qué— y leer la Bandeja), y lo que se le enseña a
--     la IA del «Dímelo».
-- ---------------------------------------------------------------------
create or replace function public.fn_bandeja_version() returns bigint
language sql immutable
set search_path = public, pg_temp
as $$ select 2026121401::bigint $$;
revoke execute on function public.fn_bandeja_version() from public, anon, service_role;
grant  execute on function public.fn_bandeja_version() to authenticated;
comment on function public.fn_bandeja_version() is 'c17: la marca de la versión pegada de c17-bandeja.sql.';

-- (14-dic, C-F29) ¿SE PUEDE PROPONER LA OBRA DE ESE DÍA EN ESTE CARGO? Nulo si se puede; si no, el porqué en palabras de
-- Edgar (ver «LA OBRA DEL DÍA» en la sección 7 de c17-bandeja.sql).
create or replace function public.fn_bandeja_obra_dia_no(p_movimiento uuid, p_ctx jsonb default null) returns text
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  m      movimientos_banco;
  mem    bandeja_memoria;
  c      jsonb;
  pr     jsonb;
  sg     jsonb;
  v_mot  text;
  v_cl   text;
  v_hist text;
begin
  select * into m from movimientos_banco where id = p_movimiento;
  if not found or m.monto >= 0 then
    return null;   -- (solo los cargos: de un depósito no se propone la obra por el día en que llegó)
  end if;
  c := coalesce(p_ctx->'c', fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque));
  v_cl := c->>'clave';
  -- 1. LO QUE NO ES UNA COMPRA
  if c->>'clase' = 'nomina' then
    return 'es de la nómina';
  elsif c->>'clase' = 'transferencia' then
    return 'es dinero entre tus cuentas';
  elsif c->>'clase' = 'cajero' then
    return 'es un retiro de cajero';
  end if;
  v_mot := coalesce(m.propuesta->>'motivo', '');
  if v_mot = 'cuota_prestamo'
     or exists (select 1 from jsonb_array_elements(case when jsonb_typeof(m.propuesta->'opciones') = 'array' then m.propuesta->'opciones'
                                                        else '[]'::jsonb end) o
                 where o->>'llamar' = 'fn_prestamo_cuota') then
    return 'el banco lo reconoce como la cuota de un préstamo';
  elsif v_mot = 'nomina' then
    return 'es de la nómina';
  elsif v_mot in ('transferencia_otro_lado', 'transferencia_un_lado') then
    return 'el banco lo reconoce como dinero entre tus cuentas';
  elsif v_mot in ('interes_tarjeta', 'cargo_banco') then
    return 'el banco lo reconoce como un cargo del banco o de la tarjeta';
  end if;
  -- 2. LO QUE VA A UN PRESTAMISTA
  pr := case when p_ctx ? 'prest' and not (p_ctx->'prest' ? m.id::text) then null else fn_bandeja_prestamista(m.desc_norm) end;
  if pr->>'por' = 'linea' then
    return format('es un pago de tu línea de crédito de %s', pr->>'prestamista');
  elsif pr is not null then
    return format('va a %s, un prestamista: es la cuota de un préstamo', pr->>'prestamista');
  end if;
  if v_cl is not null then
    -- 3. CADA MES POR EL MISMO MONTO, AL CENTAVO (fn_bandeja_obra_dia_mes): lo que leer la Bandeja ya miró de todas sus tarjetas en
    --    UNA consulta (mes: {movimiento: sí o no}), o se mira aquí
    if coalesce(case when p_ctx->'mes' ? m.id::text then (p_ctx->'mes'->>m.id::text)::boolean
                     else (fn_bandeja_obra_dia_mes(jsonb_build_object(m.id::text, v_cl))->>m.id::text)::boolean end, false) then
      return 'se repite cada mes por el mismo monto, como una cuota, un seguro o una suscripción';
    end if;
    -- 4. LO QUE EDGAR DIJO de esa contraparte (si vale para lo que el banco describe ahora)
    select * into mem from bandeja_memoria bm where bm.clave = v_cl and bm.activa;
    if found and fn_bandeja_memoria_vale(mem.accion || '|' || coalesce(mem.datos->>'cuenta', case when mem.accion = 'personal' then '3200' else '' end),
                                         mem.sugerida, m.desc_norm) then
      if mem.accion in ('contratista', 'cuadrilla')
         or (mem.accion = 'gasto' and (select k.regla_obra from cuentas k where k.codigo = mem.datos->>'cuenta') = 'obligatoria') then
        return null;
      end if;
      return case mem.accion
               when 'personal' then format('me dijiste que lo de «%s» es tuyo', c->>'nombre')
               when 'gasto' then format('me dijiste que lo de «%s» es «%s», que no va a una obra', c->>'nombre',
                                        fn_bandeja_cuenta_llana(mem.datos->>'cuenta'))
               when 'traspaso' then format('me dijiste que lo de «%s» es dinero entre tus cuentas', c->>'nombre')
               when 'prestamo' then format('me dijiste que lo de «%s» es dinero de un préstamo', c->>'nombre')
               else format('lo que me dijiste de «%s» no va a una obra', c->>'nombre') end;
    end if;
    -- 5. LO QUE YA SE REGISTRÓ de esa contraparte (en la Bandeja y en el libro): lo que ya calculó quien llama para todo su grupo,
    --    o se mira aquí
    v_hist := case when p_ctx->'hist'->>'clave' = v_cl then p_ctx->'hist'->>'v' else fn_bandeja_obra_dia_hist(v_cl) end;
    if v_hist = 'con' then
      return null;   -- (algo de lo de antes llevaba obra: se propone la del día, diga lo que diga el nombre)
    elsif v_hist = 'sin' then
      return format('lo que ya se registró de «%s» no iba a una obra', c->>'nombre');
    end if;
  end if;
  -- 6. LO QUE SUGIERE EL NOMBRE DEL COMERCIO
  sg := fn_bandeja_sugerida(m.desc_norm);
  if sg->>'accion' = 'personal' then
    return format('por el nombre del comercio (%s), es algo tuyo', c->>'nombre');
  elsif sg->>'accion' = 'gasto' and (select k.regla_obra from cuentas k where k.codigo = sg->>'cuenta') = 'prohibida' then
    return format('por el nombre del comercio (%s), es «%s», que no va a una obra', c->>'nombre', fn_bandeja_cuenta_llana(sg->>'cuenta'));
  end if;
  return null;
end $$;
revoke execute on function public.fn_bandeja_obra_dia_no(uuid, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_obra_dia_no(uuid, jsonb) to authenticated;
comment on function public.fn_bandeja_obra_dia_no(uuid, jsonb) is 'c17: si en un cargo se puede proponer la obra de ese día (la de las horas de la cuadrilla o la de la visita): nulo si se puede; si no, el porqué en llano (no es una compra, va a un prestamista, se repite cada mes por el mismo monto —también con lo de antes del corte—, lo que Edgar dijo o lo que ya se registró de esa contraparte no va a una obra, o el nombre del comercio dice que no). p_ctx puede traer lo ya calculado ({c, prest, hist}). Solo lee.';

-- (14-dic, C-F29, segunda revisión) LO CONTESTADO EN LA BANDEJA, por contraparte: un índice para leerlo sin recorrer la tabla
-- (solo se añade; no cambia nada de lo guardado).
create index if not exists bandeja_hechos_clave_idx on public.bandeja_hechos (memoria_clave, el desc) where deshecho_el is null;

-- (segunda revisión) LO YA REGISTRADO DE UNA CONTRAPARTE, ¿llevaba obra? El paso 5 de la de arriba, aparte: leer la Bandeja
-- y decidir un grupo lo miran una vez por grupo (ver «LO YA REGISTRADO DE UNA CONTRAPARTE» en c17-bandeja.sql).
create or replace function public.fn_bandeja_obra_dia_hist(p_clave text) returns text
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  x     record;
  v_tok text;
  v_o   boolean;
  v_p   boolean;
  v_sin boolean := false;
begin
  if p_clave is null then
    return null;
  end if;
  -- en la Bandeja
  for x in select h.accion, h.datos
             from bandeja_hechos h
            where h.memoria_clave = p_clave and h.deshecho_el is null
              and not exists (select 1 from movimientos_banco mb where mb.id = h.movimiento_id and mb.estado = 'pendiente')
            order by h.el desc
            limit 6 loop
    if x.accion in ('contratista', 'cuadrilla') or x.datos ? 'proyecto_id' then
      return 'con';
    elsif x.accion in ('personal', 'traspaso', 'prestamo', 'aporte')
          or (x.accion = 'gasto' and (select k.regla_obra from cuentas k where k.codigo = x.datos->>'cuenta') = 'prohibida') then
      v_sin := true;
    end if;
  end loop;
  -- … y en el libro, lo registrado por otro camino (los candidatos, por la palabra más larga de su nombre)
  select w.w into v_tok
    from unnest(string_to_array(substr(p_clave, position(':' in p_clave) + 1), ' ')) as w(w)
   where length(w.w) >= 3 and w.w not in ('PERMISOS', 'SERVICIOS', 'COMISIONES')
   order by length(w.w) desc, w.w
   limit 1;
  if v_tok is not null then
    for x in select y.cuenta, y.asiento_id
               from (select z.desc_norm, z.memo, z.monto, z.tipo_banco, z.cheque, z.cuenta, z.asiento_id
                       from movimientos_banco z
                      where z.monto < 0 and z.estado in ('casado', 'en_transito') and z.asiento_id is not null
                        and position(v_tok in upper(z.desc_norm)) > 0
                        and not exists (select 1 from bandeja_hechos h where h.movimiento_id = z.id and h.deshecho_el is null)
                      order by z.fecha desc
                      limit 12) y
              where fn_bandeja_contraparte(y.desc_norm, y.memo, y.monto, y.tipo_banco, y.cheque)->>'clave' = p_clave
              limit 6 loop
      select coalesce(bool_or(k.regla_obra = 'obligatoria'), false), coalesce(bool_and(k.regla_obra = 'prohibida'), false) into v_o, v_p
        from asiento_lineas l
        join cuentas k on k.codigo = l.cuenta
       where l.asiento_id = x.asiento_id and l.cuenta <> x.cuenta;
      if v_o then
        return 'con';
      elsif v_p then
        v_sin := true;
      end if;
    end loop;
  end if;
  return case when v_sin then 'sin' end;
end $$;
revoke execute on function public.fn_bandeja_obra_dia_hist(text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_obra_dia_hist(text) to authenticated;
comment on function public.fn_bandeja_obra_dia_hist(text) is 'c17: lo ya registrado de una contraparte (lo contestado en la Bandeja y lo del libro por otro camino): con si algo llevaba obra, sin si todo fue algo de Edgar o un gasto que no va a una obra, nulo si no hay nada. El paso 5 de fn_bandeja_obra_dia_no, que leer la Bandeja y decidir un grupo miran una vez por grupo. Solo lee.';

-- (segunda revisión) ¿SE REPITE CADA MES POR EL MISMO MONTO? El paso 3 de la de arriba, para muchos cargos en una consulta
-- (lo de antes del corte cuenta; un cargo fijo se ve con dos meses). Ver «¿SE REPITE CADA MES…?» en c17-bandeja.sql.
create or replace function public.fn_bandeja_obra_dia_mes(p jsonb) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
-- (en plpgsql y no en sql: así su plan se guarda y no se vuelve a hacer en cada llamada)
declare
  r jsonb;
begin
  with corte as (
    select coalesce((select max(pe.hasta) + 1 from periodos pe where pe.tipo = 'apertura'), date '2026-10-01') as d),
  m as (
    -- (las palabras del nombre de su contraparte, para buscar sus otros cargos sin pasar cada movimiento por fn_bandeja_contraparte:
    -- cualquiera de ellas, porque el nombre de una marca conocida puede no estar entero en el texto —QBOOKS es QUICKBOOKS—)
    select mb.id, mb.cuenta, mb.monto, mb.fecha, e.value as cl,
           array(select w.w from unnest(string_to_array(substr(e.value, position(':' in e.value) + 1), ' ')) as w(w)
                  where length(w.w) >= 3 and w.w not in ('PERMISOS', 'SERVICIOS', 'COMISIONES')) as pal
      from jsonb_each_text(case when jsonb_typeof(p) = 'object' then p else '{}'::jsonb end) e
      join movimientos_banco mb
        on mb.id = case when e.key ~ '^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$' then e.key::uuid end
     where mb.monto < 0 and e.value is not null),
  -- LOS CANDIDATOS: la misma cuenta y el mismo monto (en un solo recorrido del banco para todos); los 24 más cercanos de cada cargo
  z as (
    select x.* from (
      select m.id, m.cl, m.fecha as mf, z.fecha, z.desc_norm, z.memo, z.tipo_banco, z.cheque,
             row_number() over (partition by m.id order by abs(z.fecha - m.fecha), z.id) as r
        from m
        cross join corte
        join movimientos_banco z on z.cuenta = m.cuenta and z.monto = m.monto
       where z.id <> m.id and z.fecha <> m.fecha and z.fecha between m.fecha - 400 and m.fecha + 400
         and (z.estado <> 'ignorado' or (z.fecha < corte.d and z.duplicado is null))) x
     where x.r <= 24),
  -- (de quién es cada texto distinto, una vez —materialized: si no, el plan puede volver a preguntarlo en cada fila—: muchos
  -- candidatos dicen lo mismo, el mismo cargo de cada mes)
  zk as materialized (
    select t.desc_norm, t.memo, t.tipo_banco, t.cheque,
           fn_bandeja_contraparte(t.desc_norm, t.memo, -1, t.tipo_banco, t.cheque)->>'clave' as cl
      from (select distinct z.desc_norm, z.memo, z.tipo_banco, z.cheque from z) t),
  y as (
    select z.id, x.k, x.k <> 0 and abs(z.fecha - (z.mf + make_interval(months => x.k))::date) <= 4 as paso
      from z
      join zk on zk.desc_norm is not distinct from z.desc_norm and zk.memo is not distinct from z.memo
             and zk.tipo_banco is not distinct from z.tipo_banco and zk.cheque is not distinct from z.cheque
      cross join lateral (select round((z.fecha - z.mf) / 30.44)::int as k) x
     where zk.cl = z.cl),
  v as materialized (
    select m.id, m.cuenta, m.monto, m.fecha, m.cl, m.pal,
           count(distinct y.k) filter (where y.paso) as n, count(y.id) filter (where not y.paso) as fue
      from m left join y on y.id = m.id
     group by m.id, m.cuenta, m.monto, m.fecha, m.cl, m.pal),
  -- CON UN SOLO MES MÁS EN EL PASO, los otros cargos de esa contraparte por otro monto en esas semanas: se leen una vez por
  -- contraparte (y no cargo por cargo; los que llevan alguna palabra de su nombre) y se mira cada cargo contra ellos
  g as (
    select v.cuenta, v.cl, v.pal, min(v.fecha) - 35 as desde, max(v.fecha) + 35 as hasta
      from v where v.n = 1 and v.fue = 0 and cardinality(v.pal) > 0
     group by v.cuenta, v.cl, v.pal),
  gz as (
    select g.cl, z.fecha, z.monto, z.desc_norm, z.memo, z.tipo_banco, z.cheque
      from g
      cross join corte
      join movimientos_banco z on z.cuenta = g.cuenta and z.fecha between g.desde and g.hasta
     where z.monto < 0 and (z.estado <> 'ignorado' or (z.fecha < corte.d and z.duplicado is null))
       and exists (select 1 from unnest(g.pal) w(w) where position(w.w in z.desc_norm) > 0 or position(w.w in upper(coalesce(z.memo, ''))) > 0)),
  gk as materialized (
    select t.desc_norm, t.memo, t.tipo_banco, t.cheque,
           fn_bandeja_contraparte(t.desc_norm, t.memo, -1, t.tipo_banco, t.cheque)->>'clave' as cl
      from (select distinct gz.desc_norm, gz.memo, gz.tipo_banco, gz.cheque from gz) t),
  gd as materialized (
    select gz.cl, gz.fecha, gz.monto
      from gz
      join gk on gk.desc_norm is not distinct from gz.desc_norm and gk.memo is not distinct from gz.memo
             and gk.tipo_banco is not distinct from gz.tipo_banco and gk.cheque is not distinct from gz.cheque
     where gk.cl = gz.cl)
  select coalesce(jsonb_object_agg(v.id::text,
           case when v.fue > 0 or v.n = 0 then false
                when v.n >= 2 then true
                when cardinality(v.pal) = 0 then false
                else not exists (select 1 from gd where gd.cl = v.cl and gd.monto <> v.monto and abs(gd.fecha - v.fecha) <= 35) end),
         '{}'::jsonb) into r
    from v;
  return r;
end $$;
revoke execute on function public.fn_bandeja_obra_dia_mes(jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_obra_dia_mes(jsonb) to authenticated;
comment on function public.fn_bandeja_obra_dia_mes(jsonb) is 'c17: de muchos cargos a la vez ({movimiento: clave de su contraparte}), si cada uno se repite cada mes por el mismo monto al centavo en la misma cuenta (dos meses o más en el paso, o uno solo sin otros cargos de esa contraparte por otro monto en esas semanas; ninguno fuera del paso; lo ignorado de antes del corte cuenta): {movimiento: true o false}. El paso 3 de fn_bandeja_obra_dia_no, que leer la Bandeja mira una vez para todas sus tarjetas. Solo lee.';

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
  c_tr    constant text[] := array['transferencia_otro_lado', 'cobro_que_lo_nombra', 'otro_lado_clasificado'];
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
  if v_mot in ('nomina', 'ticket_en_bandeja', 'otro_total', 'quitada', 'devolucion', 'partida_apertura', 'partidas')
     or (v_mot = 'varios_candidatos' and v_n <> 1) then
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
      elsif c->>'clase' = 'procesador' and not v_neto then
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
    if ob is not null then
      v_dat := v_dat || jsonb_build_object('proyecto_id', ob->>'proyecto_id');
    end if;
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
  elsif v_acc = 'banco' and v->'datos'->>'llamar' = 'fn_banco_casar_con' and coalesce(ops->0->'args'->'p_con' ? 'cobro', false) then
    -- (quinta vuelta) y EL DEPÓSITO CASADO CON UN COBRO ANOTADO que Edgar deshizo («no era ese depósito»): la tarjeta que volvía
    -- le proponía otra vez lo mismo (lo que viene del banco no entraba en «no te lo propongo otra vez»). La misma opción (su huella)
    -- deshecha en este movimiento ya no se recomienda: sigue en «Más opciones», si de verdad era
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
                                                when v_obno is not null then 'No te propongo la obra de ese día: ' || v_obno || '.' end), ''),
    -- (la obra floja de una propuesta de c8, sin otra que poner en su lugar: hay que elegirla)
    'fuente', v_fte, 'pide_obra', case when v_oia is not null and not v_firme and not (v_dat ? 'proyecto_id') then to_jsonb(true)
                                       else v->'pide_obra' end,
    -- (14-dic, C-F29) por qué no se propuso la obra de ese día, habiéndola: la tarjeta no la enseña, y en su grupo «la del día de
    -- cada uno» la deja (se queda y pide su obra)
    'obra_no', v_obno,
    'propuesta_ia', v_ia,
    'pide_motivo', case when v_acc in ('aporte', 'otro_ingreso') or (v_acc = 'personal' and m.monto > 0)
                             or (v_acc = 'banco' and v->'datos'->'pide' ?| array['p_motivo', 'p_notas', 'p_partidas.motivo']) then true end,
    'pide', case when v_acc = 'banco' then (select nullif(jsonb_agg(e), '[]'::jsonb) from jsonb_array_elements_text(coalesce(v->'datos'->'pide', '[]'::jsonb)) e
                                             where e not in ('p_motivo', 'p_notas', 'p_partidas.motivo'))
                 -- (sexta vuelta) el pago de una línea de crédito pide sus intereses
                 when v_acc = 'prestamo' then v->'datos'->'pide' end));
end $$;
revoke execute on function public.fn_bandeja_recomendar(uuid, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_recomendar(uuid, jsonb) to authenticated;
comment on function public.fn_bandeja_recomendar(uuid, jsonb) is 'c17: LA recomendación de un movimiento pendiente (una o ninguna): {accion de la lista cerrada, datos, texto llano, porque, fuente (banco, app, memoria, ia, nombre), pide_obra, pide_motivo, pide, propuesta_ia (la propuesta pendiente de c8 de la que sale: se aprueba por su camino)}, o {aviso}, o {aviso, elige} (c6 ofrece varias opciones igual de válidas: se pregunta cuál), o nulo. La primera opción de c6 solo se recomienda si es la única de su puerta que no pide un porqué; un depósito de un prestamista se propone como préstamo antes de mirar facturas, y lo que sale hacia uno se avisa (es su cuota) antes que lo recordado; dinero del propio Edgar, nunca como el cobro de un cliente; un cobro ya anotado que espera su depósito, antes que cualquier factura; un pagador recordado sin factura que cuadre, se pregunta; lo recordado de un comercio no vale si la descripción de ahora sugiere otra cosa; lo que Edgar deshizo de ese movimiento no se le propone otra vez; y la obra de ese día (la de las horas de la cuadrilla o la de la visita) solo en un cargo que puede llevarla (si no, obra_no dice por qué y la obra se pide). No escribe nada.';

create or replace function public.fn_bandeja_grupo(p_clave text, p_accion text default null, p_datos jsonb default '{}'::jsonb,
                                                   p_opciones jsonb default '{}'::jsonb)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_quien  uuid;
  op       jsonb := case when jsonb_typeof(p_opciones) = 'object' then p_opciones else '{}'::jsonb end;
  d0       jsonb := case when jsonb_typeof(p_datos) = 'object' then p_datos else '{}'::jsonb end;
  v_lote   boolean := coalesce(p_clave, '') like 'M:%';
  v_fin    timestamptz;
  v_tanda  uuid := case when coalesce(op->>'tanda', '') ~ '^[0-9a-fA-F-]{36}$' then (op->>'tanda')::uuid else gen_random_uuid() end;
  m        movimientos_banco;
  c        jsonb;
  d        jsonb;
  r        jsonb;
  ob       jsonb;
  v_ono    text;
  v_hctx   jsonb;
  v_hechos jsonb := '[]'::jsonb;
  v_quedan jsonb := '[]'::jsonb;
  v_ia     jsonb := '[]'::jsonb;
  v_ia_ig  jsonb := '[]'::jsonb;
  v_mem    jsonb;
  v_monto  numeric := 0;
  v_sigue  boolean := false;
  v_ultimo uuid;
  v_obra   boolean := false;
  v_k      int := 0;
begin
  v_quien := fn_bandeja_quien();
  if coalesce(p_clave, '') !~ '^(C|D|P|M|Z[<>]):.+' then
    raise exception using errcode = '22023', message = 'Falta el grupo.';
  end if;
  if v_lote then
    if substring(p_clave from 3) not in ('interes_tarjeta', 'cargo_banco', 'interes', 'cuota_prestamo') then
      raise exception using errcode = '22023',
        message = 'De una vez solo se aceptan los intereses de la tarjeta, los cargos del banco, los intereses que paga el banco y las cuotas de un préstamo.';
    end if;
  else
    if p_clave ~ '^(D|P|Z<):' then
      raise exception using errcode = 'MX008',
        message = 'Los depósitos se contestan de uno en uno: cada uno paga sus propias facturas (o es otra cosa), y una respuesta para todos los registraría mal.';
    end if;
    if p_accion is null or p_accion not in ('gasto', 'personal', 'traspaso', 'cuadrilla', 'contratista') then
      raise exception using errcode = '22023', message = 'Falta decir qué son los cargos de ese grupo.';
    end if;
    v_obra := p_accion = 'contratista'
              or (p_accion = 'gasto' and (select k.regla_obra from cuentas k where k.codigo = d0->>'cuenta') = 'obligatoria');
  end if;
  v_fin := clock_timestamp() + make_interval(secs => least(greatest(coalesce(fn_bandeja_num(op->>'ms'), 3000), 50), 6000) / 1000.0);
  for m in select mb.* from movimientos_banco mb
            where mb.estado = 'pendiente'
              -- (la pantalla manda los que enseñó: lo que llegó después, o lo que tiene su propia tarjeta, no entra en esta respuesta)
              and (jsonb_typeof(op->'movimientos') is distinct from 'array' or op->'movimientos' ? mb.id::text)
            order by mb.fecha, mb.id loop
    if v_lote then
      continue when coalesce(m.propuesta->>'motivo', '') <> substring(p_clave from 3)
                 or jsonb_typeof(m.propuesta->'opciones') is distinct from 'array' or jsonb_array_length(m.propuesta->'opciones') < 1;
    else
      c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
      continue when c->>'clave' is distinct from p_clave;
    end if;
    -- (el reloj: siempre al menos uno por llamada; los que falten, en la siguiente, con «sigue»)
    if v_k > 0 and clock_timestamp() > v_fin then
      v_sigue := true;
      exit;
    end if;
    v_k := v_k + 1;
    v_ultimo := m.id;
    if m.posible_duplicado_de is not null and m.duplicado is null then
      v_quedan := v_quedan || jsonb_build_object('movimiento_id', m.id, 'por_que', 'Se parece a otro movimiento: dime primero si es el mismo.');
      continue;
    end if;
    if v_lote then
      -- (cuarta vuelta) la primera opción de c6 solo se acepta de una vez si es la ÚNICA de su puerta que no pide un porqué
      if fn_bandeja_opcion_cero(m.propuesta->'opciones') is distinct from 'unica' then
        v_quedan := v_quedan || jsonb_build_object('movimiento_id', m.id,
                                                   'por_que', 'Para este el banco tiene más de una respuesta posible: míralo en su tarjeta.');
        continue;
      end if;
      r := fn_bandeja_hacer(m.id, 'banco', jsonb_build_object('opcion', 0), jsonb_build_object('fuente', 'grupo', 'tanda', v_tanda));
    else
      -- (lo que c6 reconoce de otra forma —su recibo, un traspaso, la nómina— no es de este grupo: tiene su propia tarjeta)
      if coalesce(m.propuesta->>'motivo', 'sin_propuesta') not in ('sin_ticket', 'clasificar', 'dudosa', 'sin_propuesta') then
        v_quedan := v_quedan || jsonb_build_object('movimiento_id', m.id,
                                                   'por_que', 'Para este el banco tiene otra explicación: míralo aparte.');
        continue;
      end if;
      d := d0;
      v_ono := null;
      if v_obra and not (d ? 'proyecto_id') then
        ob := fn_bandeja_obra_del_dia(coalesce(m.fecha_transaccion, m.fecha));
        -- (14-dic, C-F29) «la del día de cada uno» solo en lo que puede llevarla (fn_bandeja_obra_dia_no): lo demás se queda y
        -- pide su obra
        -- (segunda revisión: lo ya registrado de la contraparte y «se repite cada mes» de los cargos que la pantalla enseñó, una vez
        -- por llamada y no en cada cargo: todos son del mismo grupo)
        if ob is not null then
          if v_hctx is null then
            v_hctx := jsonb_build_object('hist', jsonb_build_object('clave', p_clave, 'v', fn_bandeja_obra_dia_hist(p_clave)))
                      || case when jsonb_typeof(op->'movimientos') = 'array'
                              then jsonb_build_object('mes', fn_bandeja_obra_dia_mes(
                                     (select coalesce(jsonb_object_agg(e, p_clave), '{}'::jsonb)
                                        from jsonb_array_elements_text(op->'movimientos') e)))
                              else '{}'::jsonb end;
          end if;
          v_ono := fn_bandeja_obra_dia_no(m.id, jsonb_build_object('c', c) || v_hctx);
          if v_ono is null then
            d := d || jsonb_build_object('proyecto_id', ob->>'proyecto_id');
          end if;
        end if;
      end if;
      r := fn_bandeja_hacer(m.id, p_accion, d, jsonb_build_object('fuente', 'grupo', 'tanda', v_tanda));
    end if;
    if coalesce((r->>'hecho')::boolean, false) then
      v_hechos := v_hechos || jsonb_build_object('movimiento_id', m.id, 'hecho_id', r->>'hecho_id', 'monto', m.monto, 'texto', r->>'texto');
      v_monto := v_monto + m.monto;
      v_ia := v_ia || coalesce(r->'propuestas_ia', '[]'::jsonb);
      v_ia_ig := v_ia_ig || coalesce(r->'propuestas_ia_iguales', '[]'::jsonb);
    else
      -- (14-dic, C-F29, revisión) el que se queda porque no se le propone la obra de ese día dice por qué, y que su obra se dice
      -- en su tarjeta (antes, solo «falta la obra»)
      v_quedan := v_quedan || jsonb_strip_nulls(jsonb_build_object('movimiento_id', m.id,
                    'por_que', case when not v_lote and v_ono is not null and coalesce((r->>'pide_obra')::boolean, false)
                                    then 'No te propongo la obra de ese día: ' || v_ono || '. Dime su obra en su tarjeta.'
                                    else r->>'por_que' end,
                    'pide_obra', r->'pide_obra', 'pide_motivo', r->'pide_motivo'));
    end if;
  end loop;
  -- lo que se recuerda del grupo, aunque ninguno haya entrado (a todos les falta la obra)
  if not v_lote and coalesce((op->>'recordar')::boolean, true) and v_ultimo is not null then
    v_mem := fn_bandeja_recordar(v_ultimo, p_accion, d0 - 'proyecto_id', case when op ? 'solo' then (op->>'solo')::boolean end, 'grupo');
  end if;
  return jsonb_strip_nulls(jsonb_build_object(
    'clave', p_clave, 'tanda', v_tanda, 'hechos', jsonb_array_length(v_hechos), 'monto', v_monto, 'registrados', v_hechos, 'quedan', v_quedan,
    'recordado', v_mem, 'propuestas_ia', nullif(v_ia, '[]'::jsonb), 'propuestas_ia_iguales', nullif(v_ia_ig, '[]'::jsonb),
    'sigue', case when v_sigue then true end));
end $$;
revoke execute on function public.fn_bandeja_grupo(text, text, jsonb, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_grupo(text, text, jsonb, jsonb) to authenticated;
comment on function public.fn_bandeja_grupo(text, text, jsonb, jsonb) is 'c17: una decisión para todos los CARGOS pendientes de una contraparte (o el lote de uno de cuatro motivos de c6, «M:…»): cada uno pasa por fn_bandeja_hacer con sus guardas; el que algo frena se queda y se dice por qué. Los depósitos no se deciden por grupo (MX008). Guarda lo dicho en la memoria y deja su tanda (para deshacerla entera). Corta por reloj (3 s de fábrica) y dice «sigue».';

-- (lo que recomienda un grupo, con un argumento más: a cuántas de sus tarjetas no se les propone la obra de ese día, y por qué;
-- la de antes, de tres argumentos, se quita sin avisos)
do $do$
begin
  -- (las de antes: la de tres argumentos y la del primer 14-dic, con la razón en texto; sin avisos si no están)
  if to_regprocedure('public.fn_bandeja_grupo_rec(text,text,boolean)') is not null then
    drop function public.fn_bandeja_grupo_rec(text, text, boolean);
  end if;
  if to_regprocedure('public.fn_bandeja_grupo_rec(text,text,boolean,text)') is not null then
    drop function public.fn_bandeja_grupo_rec(text, text, boolean, text);
  end if;
end $do$;
create or replace function public.fn_bandeja_grupo_rec(p_k text, p_fuente text, p_falta_obra boolean default false, p_sin_dia jsonb default null)
returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  v_acc  text := split_part(coalesce(p_k, ''), '|', 1);
  v_dato text := split_part(coalesce(p_k, ''), '|', 2);
  v_n    int := coalesce(case when p_sin_dia->>'n' ~ '^[0-9]{1,6}$' then (p_sin_dia->>'n')::int end, 0);
  v_de   int := coalesce(case when p_sin_dia->>'de' ~ '^[0-9]{1,6}$' then (p_sin_dia->>'de')::int end, 0);
  v_por  text := nullif(p_sin_dia->>'por', '');
  v_obra text;
begin
  if v_acc not in ('gasto', 'personal', 'cuadrilla', 'contratista', 'traspaso') then
    return null;
  end if;
  v_obra := case
    when coalesce(p_falta_obra, false) and v_n > 0 and v_n >= v_de
      then '. A estos no te propongo la obra de ese día' || coalesce(': ' || v_por, ' (en la lista dice por qué de cada uno)')
           || '. Elige la obra para todos, o contéstalos uno por uno'
    when coalesce(p_falta_obra, false) and v_n > 0
      then format('. A estos les falta la obra: a %s no te propongo la de ese día (en la lista dice por qué), y en los demás ese día la '
                  'cuadrilla no estuvo en una sola obra. Elige la obra para todos, o contéstalos uno por uno',
                  case when v_n = 1 then 'uno' else v_n::text end)
    when coalesce(p_falta_obra, false)
      then '. A estos les falta la obra: ese día la cuadrilla no estuvo en una sola. Elige la obra para todos, o '
           'contéstalos uno por uno'
    else '. Cada uno va a la obra donde estuvo la cuadrilla ese día (el que no tenga una sola, se queda para que '
         'digas la obra), o a la que tú digas para todos'
         || case when v_n = 1 then '. A uno no te propongo la obra de ese día: con «la del día» se queda para que digas la suya, y en '
                                   'la lista dice por qué'
                 when v_n > 1 then format('. A %s no te propongo la obra de ese día: con «la del día» se quedan para que digas la suya, y '
                                          'en la lista dice por qué', v_n)
                 else '' end end;
  return jsonb_build_object(
    'accion', v_acc, 'fuente', coalesce(p_fuente, 'app'),
    'datos', case v_acc
               when 'gasto' then jsonb_build_object('cuenta', v_dato)
               when 'traspaso' then jsonb_build_object('cuenta', v_dato)
               when 'cuadrilla' then jsonb_build_object('usuario_id', v_dato)
               when 'contratista' then jsonb_strip_nulls(jsonb_build_object('proveedor_id', nullif(v_dato, '')))
               else '{}'::jsonb end,
    'texto', case v_acc
               when 'personal' then 'Son tuyos, no de la empresa: salen como retiro tuyo, no como gasto del negocio.'
               when 'contratista' then 'Son pagos a un subcontratista' || v_obra || '.'
               when 'cuadrilla' then format('Son pagos a %s, de la cuadrilla: se reparten entre las obras según sus horas.',
                                            coalesce((select pf.nombre from perfiles pf where pf.id::text = v_dato), 'alguien de la cuadrilla'))
               when 'traspaso' then format('Son dinero entre tus cuentas (con %s): no son un gasto.',
                                           coalesce((select y->>'nombre' from jsonb_array_elements(fn_bandeja_cuentas_propias()) y
                                                      where y->>'codigo' = v_dato), 'otra cuenta tuya'))
               else format('Son «%s»%s.', fn_bandeja_cuenta_llana(v_dato),
                           case when (select k2.regla_obra from cuentas k2 where k2.codigo = v_dato) = 'obligatoria' then v_obra else '' end) end,
    'falta_obra', case when coalesce(p_falta_obra, false) then true end);
end $$;
revoke execute on function public.fn_bandeja_grupo_rec(text, text, boolean, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_grupo_rec(text, text, boolean, jsonb) to authenticated;
comment on function public.fn_bandeja_grupo_rec(text, text, boolean, jsonb) is 'c17: lo que recomienda un grupo de cargos cuyas tarjetas coinciden: {accion, datos, texto llano, fuente} a partir de la clave de sus tarjetas; dice cuándo a todos les falta la obra (falta_obra) y, si a algunos no se les propone la obra de ese día, cuántos y por qué (p_sin_dia {n, de, por}): sin falta_obra si a otros sí se les pone.';

create or replace function public.fn_bandeja_leer(p jsonb default '{}'::jsonb) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  cfg       bandeja_config;
  u         record;
  x         jsonb;
  c         jsonb;
  rec       jsonb;
  dim       jsonb;
  ctx       jsonb;
  v_k       text;
  v_id      uuid;
  v_base    jsonb;
  v_tarj    jsonb;
  v_tk      text[] := '{}';     -- (las tarjetas se juntan en arreglos y se arman al final: pegar jsonb a jsonb en cada vuelta
  v_tv      jsonb[] := '{}';    --  copia todo lo anterior, y con mil pendientes eso solo era un segundo)
  v_lista   jsonb[] := '{}';
  v_uids    uuid[];
  v_uentre  uuid[];
  v_grupos  jsonb := '[]'::jsonb;
  v_dep     jsonb := '[]'::jsonb;
  v_lotes   jsonb := '[]'::jsonb;
  v_ctl     jsonb := '[]'::jsonb;
  v_sin     jsonb := '{}'::jsonb;
  v_faltan  uuid[] := '{}';
  v_res     jsonb;
  v_ids     jsonb := case when jsonb_typeof(p->'ids') = 'array' then p->'ids' end;
  v_entre   jsonb := case when jsonb_typeof(p->'entre') = 'array' then p->'entre' end;
  v_parte   boolean;
  v_max     int;
  v_n       int := 0;
  v_fin     timestamptz;
  v_corta   boolean := false;
  v_dias    jsonb := '{}'::jsonb;
  v_odia    jsonb;
  v_ono     text;
  v_hctx    jsonb := '{}'::jsonb;
  v_mes     jsonb;
  v_mesp    jsonb;
  v_mesu    jsonb;
  v_cctx    jsonb;
  v_sabe    text;
  c_libre   constant text[] := array['sin_ticket', 'clasificar', 'dudosa', 'sin_propuesta'];
  c_lote    constant text[] := array['interes_tarjeta', 'cargo_banco', 'interes', 'cuota_prestamo'];
begin
  perform fn_bandeja_exigir_dueno();
  if current_user = 'service_role' then
    return null;
  end if;
  v_parte := v_ids is not null;
  v_max := case when coalesce(p->>'max', '') ~ '^[0-9]{1,5}$' then (p->>'max')::int end;
  v_fin := clock_timestamp() + make_interval(secs => least(greatest(coalesce(fn_bandeja_num(p->>'ms'), 2500), 20), 4000) / 1000.0);
  select * into cfg from bandeja_config where id = 1;
  if v_ids is not null then
    select coalesce(array_agg(distinct e::uuid), '{}') into v_uids
      from jsonb_array_elements_text(v_ids) e where e ~ '^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$';
  end if;
  if v_entre is not null then
    select coalesce(array_agg(distinct e::uuid), '{}') into v_uentre
      from jsonb_array_elements_text(v_entre) e where e ~ '^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$';
  end if;
  -- (lo que las recomendaciones comparten: las facturas por cobrar, y qué pendientes pueden ser de un prestamista. 6b: va antes
  -- de lo barato, que lo usa para saber qué es de una línea de crédito)
  ctx := jsonb_build_object('facturas', fn_bandeja_facturas());
  begin
    ctx := ctx || jsonb_build_object('prest', fn_bandeja_prestamista_quiza(coalesce(v_uids, v_uentre)));
  exception when others then
    null;   -- sin eso, cada tarjeta lo mira por su cuenta (más lento, igual de bien)
  end;
  -- 1. LO BARATO de cada pendiente: de quién es (la contraparte) y qué pensaba c6. Con ello se sabe qué GRUPO forma con otros.
  --    (Cuando la pantalla pide unas tarjetas —ids—, solo las de esas: las pide por unidades enteras, como vinieron en «faltan» o
  --    todas las de una misma contraparte; así lo que cuesta una llamada de seguir va con lo pedido y no con la Bandeja entera)
  select coalesce(jsonb_agg(z.x order by z.fecha, z.id), '[]'::jsonb) into v_base
    from (select mb.id, mb.fecha,
                 jsonb_build_object('id', mb.id, 'f', mb.fecha, 'monto', mb.monto, 'motivo', coalesce(mb.propuesta->>'motivo', 'sin_propuesta'),
                                    'c', fn_bandeja_contraparte(mb.desc_norm, mb.memo, mb.monto, mb.tipo_banco, mb.cheque),
                                    -- (cuarta vuelta) el día de la compra (para la obra del día) y la huella de cada opción de c6:
                                    -- con ella los botones de «Más opciones» registran por esta capa lo que Edgar leyó
                                    'fd', coalesce(mb.fecha_transaccion, mb.fecha),
                                    -- (6b) lo que la app sabe del prestamista de ese movimiento (solo de los pocos que pueden
                                    -- serlo): con ello la tarjeta dice `sabe` y `linea`, y lo de una línea no entra en un grupo
                                    'pr', case when ctx ? 'prest' and ctx->'prest' ? mb.id::text then fn_bandeja_prestamista(mb.desc_norm) end,
                                    'ops', (select jsonb_agg(fn_bandeja_opcion_huella(t.o) order by t.n)
                                              from jsonb_array_elements(case when jsonb_typeof(mb.propuesta->'opciones') = 'array'
                                                                             then mb.propuesta->'opciones' end) with ordinality as t(o, n))) as x
            from movimientos_banco mb
           where mb.estado = 'pendiente' and (v_uids is null or mb.id = any (v_uids)) and (v_uentre is null or mb.id = any (v_uentre))) z;
  -- (cuarta vuelta) LA OBRA DEL DÍA de cada fecha con cargos pendientes, una vez por llamada: la tarjeta la lleva (obra_dia) para
  -- que un grupo enseñe, compra por compra, a qué obra iría cada una con «la del día de cada uno» ANTES de confirmar
  -- (14-dic, C-F29, revisión: con el id de la obra, {id, nombre}: así se sabe si la recomendación de una tarjeta ya la miró)
  select coalesce(jsonb_object_agg(d.f, jsonb_build_object('id', o.ob->>'proyecto_id', 'nombre', o.ob->>'nombre')), '{}'::jsonb) into v_dias
    from (select distinct t.x->>'fd' as f from jsonb_array_elements(v_base) as t(x)
           where (t.x->>'monto')::numeric < 0 and t.x->'c'->>'clase' in ('comercio', 'zelle_a') and t.x->>'fd' is not null) d
    cross join lateral (select fn_bandeja_obra_del_dia(d.f::date) as ob) o
   where o.ob->>'nombre' is not null;
  -- 2. LAS RECOMENDACIONES, por UNIDADES: un grupo de cargos de una misma contraparte (o un lote de c6) se recomienda ENTERO o
  --    no se recomienda (lo que dice el grupo sale de lo que dicen todas sus tarjetas); lo demás, de uno en uno. Primero los
  --    grupos, del más grande al más chico (es lo que la pantalla enseña arriba), y después el resto por fecha; o, si la
  --    pantalla pide unos (ids), las unidades de esos, en su orden. El reloj se mira entre unidad y unidad.
  for u in
    with b as (select t.x, t.n,
                      -- (6b) LO DE UNA LÍNEA DE CRÉDITO dada de alta va SIEMPRE de uno en uno: cada pago lleva sus intereses (con
                      -- dos pagos esperando salía un grupo «una respuesta vale para todos», que no podía registrar ninguno)
                      case when t.x->'pr'->>'por' = 'linea' then 'M:' || (t.x->>'id')
                           when t.x->>'motivo' = any (c_lote) then 'L:' || (t.x->>'motivo')
                           when t.x->'c'->>'clave' is not null and t.x->'c'->>'clase' in ('comercio', 'zelle_a')
                                and (t.x->>'monto')::numeric < 0 and t.x->>'motivo' = any (c_libre) then 'G:' || (t.x->'c'->>'clave')
                           else 'M:' || (t.x->>'id') end as uk
                 from jsonb_array_elements(v_base) with ordinality as t(x, n)),
         i as (select e.id, min(e.pos) as pos from jsonb_array_elements_text(coalesce(v_ids, '[]'::jsonb)) with ordinality as e(id, pos) group by e.id),
         un as (select b.uk, count(*) as n, sum(abs((b.x->>'monto')::numeric)) as total, min(b.n) as primero,
                       jsonb_agg(b.x order by b.n) as xs, min(i.pos) as pedido
                  from b left join i on i.id = b.x->>'id'
                 group by b.uk)
    select un.uk, un.xs
      from un
     where not v_parte or un.pedido is not null
     order by case when v_parte then un.pedido end,
              (un.n >= 2) desc, case when un.n >= 2 then un.n end desc, case when un.n >= 2 then un.total end desc, un.primero
  loop
    if v_n > 0 and (clock_timestamp() > v_fin or (v_max is not null and v_n >= v_max)) then
      v_corta := true;
    end if;
    -- (14-dic, C-F29, segunda revisión) LO QUE LA OBRA DE ESE DÍA PIDE MIRAR DE UN GRUPO, una vez por grupo y no en cada tarjeta:
    -- lo ya registrado de su contraparte (hist: fn_bandeja_obra_dia_hist) y si cada uno de sus cargos se repite cada mes por el
    -- mismo monto (mes: fn_bandeja_obra_dia_mes, todos en UNA consulta; tarjeta por tarjeta se leía la cuenta entera en cada una).
    -- Con la Bandeja de un cierre, mirarlo en cada compra de una tienda llevaba la primera lectura por encima del tope. Solo si
    -- alguno de sus cargos es de un día con la cuadrilla en una sola obra: es lo único que lo usa
    -- (El «cada mes» se mira grupo por grupo mientras van los grupos de varias compras —la primera lectura recomienda entero el más
    -- grande y corta por reloj: no se mira lo que no llegará a recomendar—; en una lectura por partes —ids—, o al llegar a la primera
    -- compra suelta, el de TODAS las que quedan, de una vez: v_mesp)
    v_hctx := '{}'::jsonb;
    v_mesu := '{}'::jsonb;
    if not v_corta and u.uk like 'G:%' then
      select coalesce(jsonb_object_agg(t.y->>'id', t.y->'c'->>'clave'), '{}'::jsonb) into v_mes
        from jsonb_array_elements(u.xs) t(y)
       where (t.y->>'monto')::numeric < 0 and v_dias ? (t.y->>'fd');
      if v_mes <> '{}'::jsonb then
        if v_mesp is null and (v_parte or jsonb_array_length(u.xs) = 1) then
          select fn_bandeja_obra_dia_mes(coalesce(jsonb_object_agg(t.x->>'id', t.x->'c'->>'clave'), '{}'::jsonb)) into v_mesp
            from jsonb_array_elements(v_base) as t(x)
           where (t.x->>'monto')::numeric < 0 and t.x->'c'->>'clase' in ('comercio', 'zelle_a') and t.x->'c'->>'clave' is not null
             and v_dias ? (t.x->>'fd');
        end if;
        v_hctx := jsonb_build_object('hist', jsonb_build_object('clave', substr(u.uk, 3), 'v', fn_bandeja_obra_dia_hist(substr(u.uk, 3))));
        v_mesu := case when v_mesp ?& array(select jsonb_object_keys(v_mes)) then v_mesp else fn_bandeja_obra_dia_mes(v_mes) end;
      end if;
    end if;
    for x in select value from jsonb_array_elements(u.xs) loop
      c := x->'c';
      v_id := (x->>'id')::uuid;
      -- (a cada tarjeta, solo lo suyo: pasarle lo de todo su grupo era copiar cientos de veces lo mismo)
      v_cctx := v_hctx || case when v_mesu ? (x->>'id') then jsonb_build_object('mes', jsonb_build_object(x->>'id', v_mesu->(x->>'id')))
                               else '{}'::jsonb end;
      if v_corta then
        v_faltan := v_faltan || v_id;
        rec := null;
        continue when v_parte;   -- (lo pedido que no dio tiempo: la pantalla conserva lo que tenía y lo vuelve a pedir)
      else
        rec := fn_bandeja_recomendar(v_id, ctx || jsonb_build_object('c', c) || v_cctx);
        v_n := v_n + 1;
      end if;
      select jsonb_strip_nulls(jsonb_build_object('dimelo_id', q.id, 'estado', q.estado, 'frase', q.frase, 'accion', q.accion, 'datos', q.datos,
                                                  'texto', q.texto, 'porque', q.porque, 'falta', q.falta, 'recordar', q.recordar,
                                                  -- (lo que le falta lo escribió la IA, no la base: la tarjeta lo dice)
                                                  'falta_de_la_ia', case when q.uso->>'falta_de_la_ia' = 'true' then true end,
                                                  -- (6b) el pago de una línea de crédito que entendió el «Dímelo»: pide sus intereses
                                                  'pide', case when q.estado = 'pendiente' and q.accion = 'prestamo'
                                                                    and jsonb_typeof(q.datos->'pide') = 'array' then q.datos->'pide' end,
                                                  'pide_obra', case when q.estado = 'pendiente' and q.falta is not null then true end))
        into dim
        from bandeja_dimelo q
       where q.movimiento_id = v_id and q.estado in ('pendiente', 'sin_propuesta') and q.creado_el > now() - interval '7 days'
         and not exists (select 1 from bandeja_dimelo z where z.movimiento_id = q.movimiento_id and z.creado_el > q.creado_el)
       order by q.creado_el desc limit 1;
      if not found then
        dim := null;
      end if;
      -- lo que la tarjeta recomienda, en una clave: con ella se ve si las de un grupo dicen lo mismo
      v_k := case rec->>'accion'
               when 'gasto' then 'gasto|' || coalesce(rec->'datos'->>'cuenta', '')
               when 'personal' then 'personal|'
               when 'cuadrilla' then 'cuadrilla|' || coalesce(rec->'datos'->>'usuario_id', '')
               when 'contratista' then 'contratista|' || coalesce(rec->'datos'->>'proveedor_id', '')
               when 'traspaso' then 'traspaso|' || coalesce(rec->'datos'->>'cuenta', '')
             end;
      if rec ? 'sin_alta' then
        v_sin := v_sin || jsonb_build_object(rec->>'sin_alta', coalesce((v_sin->>(rec->>'sin_alta'))::int, 0) + 1);
      end if;
      -- (cuarta vuelta) LO QUE LA APP SABE de ese dinero, para «Más opciones»: el banco mismo nombra a un prestamista, o dice que
      -- lo manda el propio Edgar. Con ello la pantalla no pinta los botones del banco que lo cobrarían como el pago de un cliente
      v_sabe := case when (x->>'monto')::numeric > 0 and x->>'motivo' = 'aporte_edgar' then 'edgar'
                     when jsonb_typeof(x->'pr') = 'object' then 'prestamista' end;
      -- (14-dic, C-F29, revisión) LA OBRA DEL DÍA DE ESTA TARJETA: la que le pondría «la del día de cada uno» de su grupo (la de
      -- las horas de la cuadrilla ese día), si este cargo puede llevarla; si no, por qué (obra_no). Lo dice su recomendación
      -- cuando la miró (una cuenta de obra sin obra propia). En un grupo, si la recomendación no la miró (es otra cosa, no la
      -- hay, es solo un aviso, o trae otra obra), se mira aquí: Edgar puede elegir para todo el grupo una cuenta de obra, y
      -- fn_bandeja_grupo deja entonces cada cargo que no puede llevarla. Mientras la tarjeta se piensa (pensando), no se sabe
      -- todavía
      -- (14-dic, C-F29, tercera revisión) «LA RECOMENDACIÓN YA LA MIRÓ» ES SÍ O NO, NUNCA NULO: sin recomendación (un comercio que
      -- no se reconoce) o con solo un aviso (la cuota de un prestamista, la IA de antes repartida en dos cuentas, lo que se
      -- deshizo), la condición salía nula, el «no» de abajo también, y no se miraba nada: la tarjeta seguía con la obra de la
      -- cuadrilla y el grupo nunca decía falta_obra. Ahora nulo es «no la miró»: se mira aquí, con lo que ya se leyó una vez por
      -- grupo (lo ya registrado de su contraparte, «se repite cada mes»)
      v_odia := case when (x->>'monto')::numeric < 0 and c->>'clase' in ('comercio', 'zelle_a') then v_dias->(x->>'fd') end;
      v_ono := null;
      if v_odia is not null and not v_corta then
        if rec ? 'obra_no' then
          v_ono := rec->>'obra_no';
        elsif u.uk like 'G:%'
              and not coalesce((rec->>'accion' = 'contratista'
                                or (rec->>'accion' = 'gasto'
                                    and (select k.regla_obra from cuentas k where k.codigo = rec->'datos'->>'cuenta') = 'obligatoria'))
                               and coalesce(rec->'datos'->>'proyecto_id', v_odia->>'id') = v_odia->>'id', false) then
          v_ono := fn_bandeja_obra_dia_no(v_id, jsonb_build_object('c', c)
                                                || case when ctx ? 'prest' then jsonb_build_object('prest', ctx->'prest') else '{}'::jsonb end
                                                || v_cctx);
        end if;
      end if;
      v_tk := v_tk || v_id::text;
      v_tv := v_tv || jsonb_strip_nulls(jsonb_build_object(
                  'clave', c->>'clave', 'nombre', c->>'nombre', 'clase', c->>'clase', 'rec', rec - 'sin_alta', 'dimelo', dim,
                  'ops', x->'ops', 'sabe', v_sabe,
                  -- (6b) LO DE UNA LÍNEA DE CRÉDITO dada de alta se dice (`linea`: la pantalla no habla de «la cuota de un
                  -- préstamo») y no se recuerda (`no_recordar`: la pantalla no ofrece la casilla; fn_bandeja_recordar no guarda nada)
                  'linea', case when x->'pr'->>'por' = 'linea' then true end,
                  'no_recordar', case when x->'pr'->>'por' = 'linea' then true end,
                  -- (14-dic, C-F29: no, si a esa tarjeta no se le propone la obra de ese día; obra_no dice por qué)
                  'obra_dia', case when v_ono is null then v_odia->>'nombre' end,
                  'obra_no', v_ono,
                  -- (pensando: su recomendación no dio tiempo en esta llamada; viene en la siguiente)
                  'pensando', case when v_corta then true end,
                  'deshecho', case when exists (select 1 from bandeja_hechos h where h.movimiento_id = v_id and h.deshecho_el is not null)
                                   then true end));
      v_lista := v_lista || jsonb_build_object('id', v_id, 'f', x->>'f', 'monto', x->'monto', 'clave', c->>'clave', 'nombre', c->>'nombre',
                                               'clase', c->>'clase', 'motivo', x->>'motivo', 'u', u.uk, 'ev', not v_corta,
                                               'acc', rec->>'accion', 'k', v_k, 'fte', rec->>'fuente', 'pide', rec->'pide',
                                               'pm', rec->'pide_motivo', 'po', rec->'pide_obra', 'no', v_ono,
                                               'od', case when v_odia is not null and v_ono is null then true end,
                                               'av', case when rec ? 'aviso' then true end);
    end loop;
  end loop;
  select coalesce(jsonb_object_agg(t.k, t.v), '{}'::jsonb) into v_tarj from unnest(v_tk, v_tv) as t(k, v);
  -- 3. LOS GRUPOS DE CARGOS: dos o más pendientes de la misma contraparte, de los que c6 no dice otra cosa. Su recomendación
  --    es la de SUS TARJETAS cuando coinciden (todas las que dicen algo, y al menos seis de cada diez); «pendiente» si todavía
  --    no dio tiempo a mirarlas.
  select coalesce(jsonb_agg(z.g order by z.n desc, z.total), '[]'::jsonb) into v_grupos
    from (select a.n, a.total,
                 jsonb_strip_nulls(jsonb_build_object(
                   'clave', a.clave, 'nombre', a.nombre, 'clase', a.clase, 'n', a.n, 'total', a.total, 'movimientos', a.movs,
                   'solo_ok', case when a.clase = 'comercio' then true end,
                   'pendiente', case when not a.ev then true end,
                   'mixto', case when a.ev and a.nk > 1 then true end,
                   'memoria', (select jsonb_build_object('accion', bm.accion, 'datos', bm.datos, 'texto', bm.texto, 'solo', bm.solo)
                                 from bandeja_memoria bm where bm.clave = a.clave and bm.activa),
                   -- (14-dic, C-F29, revisión) a cuántas de sus tarjetas no se les propone la obra de ese día, y por qué si es lo mismo
                   -- para todas: el texto lo dice, y a las demás «la del día de cada uno» les sigue poniendo la suya
                   'rec', case when a.ev and a.nk = 1 and a.nr * 10 >= a.n * 6
                               then fn_bandeja_grupo_rec(a.k, coalesce(a.fte, 'app'), a.npo = a.n,
                                                         case when a.nno > 0 then jsonb_strip_nulls(jsonb_build_object('n', a.nno, 'de', a.n, 'por', a.vno)) end) end,
                   -- (y si a NINGUNA se le pondría la obra de ese día porque a alguna no se le propone, el grupo no ofrece «la del día de
                   -- cada uno», tampoco con otra categoría que elija Edgar: no avanzaría. Con una sola que la lleve, la sigue ofreciendo)
                   'falta_obra', case when a.nno > 0 and a.nod = 0 then true end)) as g
            from (select y->>'clave' as clave, min(y->>'nombre') as nombre, min(y->>'clase') as clase, count(*) as n,
                         sum((y->>'monto')::numeric) as total, jsonb_agg(y->>'id' order by y->>'f', y->>'id') as movs,
                         count(distinct y->>'k') as nk, count(y->>'k') as nr, min(y->>'k') as k,
                         mode() within group (order by y->>'fte') as fte,
                         bool_and((y->>'ev')::boolean) as ev, count(*) filter (where y->>'po' = 'true') as npo,
                         count(*) filter (where y->>'no' is not null) as nno, count(*) filter (where y->>'od' = 'true') as nod,
                         case when count(distinct y->>'no') = 1 then min(y->>'no') end as vno
                    from unnest(v_lista) as y
                   -- (lo que el banco ya reconoce va en su lote; lo que se contesta en otra parte no entra en un grupo)
                   where y->>'u' like 'G:%' and (not (y->>'ev')::boolean or (y->>'acc' is distinct from 'banco' and y->>'av' is null))
                   group by y->>'clave'
                  having count(*) >= 2) a) z;
  -- LOS DEPÓSITOS DE UN MISMO PAGADOR (un procesador de tarjetas, un cliente por Zelle o por transferencia): juntos a la vista,
  -- pero cada uno con su respuesta
  if not v_parte then
    select coalesce(jsonb_agg(z.g order by z.n desc, z.total desc), '[]'::jsonb) into v_dep
      from (select count(*) as n, sum((y->>'monto')::numeric) as total,
                   jsonb_build_object('clave', y->>'clave', 'nombre', min(y->>'nombre'), 'clase', min(y->>'clase'), 'n', count(*),
                                      'total', sum((y->>'monto')::numeric), 'movimientos', jsonb_agg(y->>'id' order by y->>'f', y->>'id'),
                                      'uno_a_uno', true) as g
              from unnest(v_lista) as y
             where y->>'clave' is not null and y->>'clase' in ('zelle_de', 'deposito', 'procesador') and (y->>'monto')::numeric > 0
             group by y->>'clave'
            having count(*) >= 2) z;
  end if;
  -- LOS LOTES de c6: lo que c6 ya reconoce igual en varios (intereses, cargos del banco, cuotas): aceptar todos de una vez.
  select coalesce(jsonb_agg(z.g order by z.n desc), '[]'::jsonb) into v_lotes
    from (select count(*) as n,
                 jsonb_build_object('clave', 'M:' || (y->>'motivo'), 'clase', 'lote', 'n', count(*), 'total', sum((y->>'monto')::numeric),
                                    'movimientos', jsonb_agg(y->>'id' order by y->>'f', y->>'id'),
                                    'nombre', case y->>'motivo' when 'interes_tarjeta' then 'Intereses de la tarjeta'
                                                                when 'cargo_banco' then 'Cargos del banco'
                                                                when 'interes' then 'Intereses que paga el banco'
                                                                else 'Cuotas de préstamos' end,
                                    'rec', jsonb_build_object('accion', 'banco', 'fuente', 'banco',
                                                              'texto', 'El banco ya los reconoce: se registra cada uno como dice su tarjeta.')) as g
            from unnest(v_lista) as y
           where y->>'u' like 'L:%' and (y->>'ev')::boolean and y->>'acc' = 'banco' and y->>'pide' is null and y->>'pm' is null
           group by y->>'motivo'
          having count(*) >= 2) z;
  -- LO DEL CONTROL que Edgar tiene que saber, en llano (lo demás lo ve quien pega, en v_bandeja_control)
  select coalesce(jsonb_agg(jsonb_build_object('orden', k.orden, 'nivel', k.nivel, 'texto', k.texto) order by k.orden), '[]'::jsonb) into v_ctl
    from (select t.orden, t.nivel,
                 case t.orden
                   when 20 then 'Algo entró solo que no debía entrar solo. Míralo abajo, en «Registrado solo», y deshazlo.'
                   when 50 then 'Hay una regla «que entre solo» que no debería estar. Apágala abajo, en «Lo que recuerdo».'
                   when 60 then format('%s cosa(s) que registraste aquí se cambiaron después por otro lado: vuelve a mirarlas en Banco → Movimientos.', t.filas)
                   when 70 then 'Registraste dinero de un préstamo que todavía no está dado de alta en la app. Darlo de alta no se hace desde '
                                'aquí: pídeselo a quien te lleva la app (una vez, con su contrato). Mientras tanto no se pierde nada: sus '
                                'cuotas se te preguntan una a una, y no se pueden repartir entre lo que baja la deuda y los intereses.'
                   when 80 then 'La tarea que registra sola falló la última vez. Lo que tenía que entrar solo entra igual al abrir la Bandeja.'
                   else 'El control de la Bandeja no cuadra: no registres nada más desde aquí hasta que se revise.' end as texto
            from fn_bandeja_control() t
           where not t.ok and t.orden in (10, 20, 30, 40, 50, 60, 70, 80)) k;
  select v_ctl || coalesce(jsonb_agg(jsonb_build_object('orden', 75, 'nivel', 'aviso', 'texto', format(
           '%s de un préstamo de %s que todavía no está dado de alta en la app. Darlo de alta no se hace desde aquí: pídeselo a quien te '
           'lleva la app (una vez, con su contrato). Desde entonces sus cuotas se reparten solas entre lo que baja la deuda y los '
           'intereses; mientras tanto %s.',
           case when e.value::int = 1 then '1 cargo parece la cuota' else e.value || ' cargos parecen cuotas' end, e.key,
           case when e.value::int = 1 then 'espera en la Bandeja, y no es un gasto entero' else 'esperan en la Bandeja, y no son un gasto entero' end))
           order by e.key),
           '[]'::jsonb)
    into v_ctl
    from jsonb_each_text(v_sin) e;
  v_res := jsonb_build_object(
    'version', fn_bandeja_version(),
    'config', jsonb_build_object('solo', cfg.solo, 'solo_tope', cfg.solo_tope, 'dimelo', cfg.dimelo,
                                 'c10', to_regprocedure('public.fn_jornal_pago(jsonb)') is not null, 'solo_ultimo', cfg.solo_ultimo),
    'tarjetas', v_tarj,
    'grupos', v_lotes || v_grupos || v_dep,
    -- (parte: la pantalla pidió unas tarjetas —ids—; lo demás lo conserva. faltan: las que no dio tiempo a recomendar, en su
    -- orden: se piden otra vez con {ids: faltan}. parcial: quedó alguna)
    'parte', v_parte,
    'faltan', to_jsonb(v_faltan),
    'parcial', cardinality(v_faltan) > 0,
    -- LO YA REGISTRADO CUYO RECIBO LLEGÓ DESPUÉS y no se cambió solo: el gasto está dos veces hasta que Edgar diga
    'recibos', (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                         'movimiento_id', mb.id, 'fecha', mb.fecha, 'monto', mb.monto, 'descripcion', mb.descripcion,
                         'registrado', (select h.texto from bandeja_hechos h
                                         where h.movimiento_id = mb.id and h.deshecho_el is null order by h.el desc limit 1),
                         'otro', case when exists (select 1 from jsonb_array_elements(case when jsonb_typeof(mb.propuesta->'tickets') = 'array'
                                                                                           then mb.propuesta->'tickets' else '[]'::jsonb end) t
                                                    where t ? 'otro_total')
                                      then 'Hay un recibo de ese comercio con otro total: ¿se leyó sin el impuesto? Corrige su total en la app y '
                                           'aquí saldrá para cambiarlo.' end,
                         'opciones', (select coalesce(jsonb_agg(jsonb_build_object(
                                               'opcion', (t.n - 1)::int, 'huella', fn_bandeja_opcion_huella(t.o),
                                               'es', case when t.o->>'llamar' = 'fn_banco_casar_con' then 'recibo' else 'otra' end,
                                               'texto', fn_bandeja_opcion_texto(t.o, mb.monto, mb.id)) order by t.n), '[]'::jsonb)
                                        from jsonb_array_elements(case when jsonb_typeof(mb.propuesta->'opciones') = 'array'
                                                                       then mb.propuesta->'opciones' else '[]'::jsonb end) with ordinality as t(o, n)
                                       where t.o->>'llamar' in ('fn_banco_casar_con', 'fn_banco_duplicado'))))
                         order by mb.fecha, mb.id), '[]'::jsonb)
                  from movimientos_banco mb
                 where mb.estado = 'casado' and mb.propuesta->>'motivo' = 'llego_su_ticket'),
    'solos', (select coalesce(jsonb_agg(jsonb_build_object('hecho_id', h.id, 'movimiento_id', h.movimiento_id, 'fecha', mb.fecha,
                                                           'monto', h.monto, 'descripcion', mb.descripcion, 'texto', h.texto, 'el', h.el,
                                                           'asiento', a.numero, 'corrio', h.corrio, 'clave', h.memoria_clave,
                                                           'nombre', substring(h.memoria_clave from '^[A-Z]+[<>]?:(.*)$')) order by h.el desc), '[]'::jsonb)
                from bandeja_hechos h
                join movimientos_banco mb on mb.id = h.movimiento_id
                left join asientos a on a.id = h.asiento_id
               where h.solo and h.deshecho_el is null and h.el > now() - interval '14 days'),
    -- (con su clave: al deshacer se sabe si lo de esa contraparte «entra solo», para apagarlo o preguntarlo)
    'recientes', (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                                              'hecho_id', z.id, 'movimiento_id', z.movimiento_id, 'fecha', z.fecha, 'monto', z.monto,
                                              'descripcion', z.descripcion, 'texto', z.texto, 'el', z.el, 'fuente', z.fuente, 'tanda', z.tanda,
                                              'clave', z.memoria_clave))
                                            order by z.el desc), '[]'::jsonb)
                    from (select h.id, h.movimiento_id, mb.fecha, h.monto, mb.descripcion, h.texto, h.el, h.fuente, h.tanda, h.memoria_clave
                            from bandeja_hechos h
                            join movimientos_banco mb on mb.id = h.movimiento_id
                           where not h.solo and h.deshecho_el is null and h.el > now() - interval '14 days'
                             and mb.estado <> 'pendiente' and mb.asiento_id is not distinct from h.asiento_id
                           order by h.el desc limit 300) z),
    -- LAS DECISIONES POR GRUPO (su tanda), para deshacerlas enteras con un solo porqué
    'tandas', (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object('tanda', t.tanda, 'n', t.n, 'monto', t.monto, 'el', t.el,
                                                            'nombre', t.nombre, 'texto', t.que, 'clave', t.clave)) order by t.el desc), '[]'::jsonb)
                 from (select h.tanda, count(*) as n, sum(h.monto) as monto, max(h.el) as el,
                              case when min(h.accion) = 'banco'
                                     then case when bool_and(h.datos->>'llamar' = 'fn_prestamo_cuota') then 'Cuotas de préstamos'
                                               else 'Lo que el banco ya reconocía' end
                                   when count(distinct h.memoria_clave) = 1 then min(substring(h.memoria_clave from '^[A-Z]+[<>]?:(.*)$'))
                                   else 'Varios' end as nombre,
                              case when count(distinct h.memoria_clave) = 1 and min(h.accion) <> 'banco' then min(h.memoria_clave) end as clave,
                              case min(h.accion)
                                when 'personal' then 'tuyos (personales)'
                                when 'gasto' then case when count(distinct h.datos->>'cuenta') = 1 then '«' || fn_bandeja_cuenta_llana(min(h.datos->>'cuenta')) || '»'
                                                       else 'gastos' end
                                when 'cuadrilla' then 'pagos a la cuadrilla'
                                when 'contratista' then 'pagos a un subcontratista'
                                when 'traspaso' then 'dinero entre tus cuentas'
                                else 'como decía cada tarjeta' end as que
                         from bandeja_hechos h
                         join movimientos_banco mb on mb.id = h.movimiento_id
                        where h.tanda is not null and h.deshecho_el is null and h.el > now() - interval '14 days'
                          and mb.estado <> 'pendiente' and mb.asiento_id is not distinct from h.asiento_id
                        group by h.tanda
                       having count(*) >= 2) t),
    -- (obra: lo recordado va a una obra —nunca entra solo: la pantalla no ofrece la casilla—)
    'memoria', (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                                            'clave', bm.clave, 'nombre', bm.nombre, 'clase', bm.clase, 'accion', bm.accion,
                                            'texto', bm.texto, 'solo', bm.solo, 'veces', bm.veces,
                                            'obra', case when bm.datos ? 'obra' or bm.accion = 'contratista'
                                                              or (bm.accion = 'gasto' and (select k.regla_obra from cuentas k
                                                                                            where k.codigo = bm.datos->>'cuenta') = 'obligatoria')
                                                         then true end)) order by bm.nombre), '[]'::jsonb)
                  from bandeja_memoria bm where bm.activa),
    -- LAS TARIFAS de los procesadores que Edgar confirmó con un cobro, o que la app apuntó de uno (se pueden olvidar)
    'tarifas', (select coalesce(jsonb_agg(y - 'conf' order by y->>'proc', (y->>'pct')::numeric), '[]'::jsonb)
                  from jsonb_array_elements(cfg.tarifas) y
                 where coalesce((y->>'veces')::int, 0) > 0 or y->>'origen' = 'aprendida'),
    -- lo de la IA (c8) que quedó abierto en movimientos que esta capa ya registró: la pantalla lo cierra por la función de borde
    'ia_abiertas', (select coalesce(jsonb_agg(q.id order by q.creado_el), '[]'::jsonb)
                      from contador_propuestas q
                     where q.estado = 'pendiente'
                       and exists (select 1 from bandeja_hechos h join movimientos_banco mb on mb.id = h.movimiento_id
                                    where h.movimiento_id = q.movimiento_id and h.deshecho_el is null and mb.estado <> 'pendiente')),
    -- y lo que la IA tenía APROBADO con un asiento que la Bandeja deshizo: ya no tiene asiento vivo; la pantalla lo cierra igual
    'ia_caducar', (select coalesce(jsonb_agg(q.id order by q.creado_el), '[]'::jsonb)
                     from contador_propuestas q
                    where q.estado in ('aprobada', 'editada') and q.asiento_id is not null
                      and exists (select 1 from bandeja_hechos h
                                   where h.movimiento_id = q.movimiento_id and h.asiento_id = q.asiento_id and h.deshecho_el is not null)
                      and exists (select 1 from asientos r where r.reversa_a = q.asiento_id and r.camino in ('reverso', 'reverso_automatico'))),
    'control', v_ctl);
  if not v_parte then
    -- (lo fijo, que la pantalla conserva entre una llamada y otra)
    v_res := v_res || jsonb_build_object(
      'categorias', fn_bandeja_categorias(),
      'cuentas_propias', fn_bandeja_cuentas_propias(),
      'prestamos', (select coalesce(jsonb_agg(jsonb_build_object('id', pr.id, 'prestamista', pr.prestamista) order by pr.creado_el), '[]'::jsonb)
                      from prestamos pr),
      'cuadrilla', case when to_regprocedure('public.fn_jornal_pago(jsonb)') is null then '[]'::jsonb
                        else (select coalesce(jsonb_agg(jsonb_build_object('usuario_id', pf.id, 'nombre', pf.nombre) order by pf.nombre), '[]'::jsonb)
                                from perfiles pf where pf.rol <> 'dueno' and coalesce(pf.activo, true)) end,
      -- (a quién se le paga un subcontrato: con él, el pago sale con su nombre en el 1099)
      'proveedores', (select coalesce(jsonb_agg(jsonb_build_object('proveedor_id', pv.id, 'nombre', pv.nombre) order by lower(pv.nombre)), '[]'::jsonb)
                        from proveedores pv where pv.activo));
  end if;
  return v_res;
end $$;
revoke execute on function public.fn_bandeja_leer(jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_leer(jsonb) to authenticated;
comment on function public.fn_bandeja_leer(jsonb) is 'c17: lo que la Bandeja nueva lee: la tarjeta de cada movimiento pendiente (contraparte, recomendación y propuesta del «Dímelo»), los grupos de cargos con la recomendación de sus tarjetas (si coinciden) y los depósitos de un mismo pagador (uno a uno), lo registrado cuyo recibo llegó después y espera su respuesta, lo que entró solo y lo contestado (14 días, con sus tandas), lo recordado, las tarifas confirmadas y lo del control que el dueño tiene que saber. Las recomendaciones van por reloj (ms: 2.5 s de fábrica) y por unidades (un grupo, entero): lo que no dio tiempo se devuelve en «faltan» y se pide otra vez con {ids}. Solo lee.';

create or replace function public.fn_bandeja_dimelo_contexto(p_movimiento uuid, p_dueno uuid, p_frase text) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  cfg8     contador_config;
  cfg      bandeja_config;
  m        movimientos_banco;
  mem      bandeja_memoria;
  c        jsonb;
  c_ia     jsonb;
  pr       jsonb;
  v_c6     text;
  v_frase  text := nullif(btrim(regexp_replace(coalesce(p_frase, ''), '\s+', ' ', 'g')), '');
  v_fl     text;
  v_tope   jsonb;
  v_fijo   jsonb;
  v_mov    jsonb;
  v_fact   jsonb;
  v_env    jsonb;
  v_cli    text;
  v_od     jsonb;
  v_t      text;
  v_i      int;
  v_j      int;
  c_max    constant int := 40;
begin
  perform fn_contador_exigir();
  if p_dueno is null or not exists (select 1 from perfiles p where p.id = p_dueno and p.rol = 'dueno' and coalesce(p.activo, true)) then
    raise exception using errcode = '42501', message = 'La Bandeja la contesta solo Edgar (el dueño).';
  end if;
  cfg8 := fn_contador_cfg();
  select * into cfg from bandeja_config where id = 1;
  if not coalesce(cfg.dimelo, false) then
    raise exception using errcode = 'MX008', message = 'La caja «Dímelo con tus palabras» está apagada.';
  end if;
  if v_frase is null or length(v_frase) < 3 or length(v_frase) > 600 then
    raise exception using errcode = '22023', message = 'Escribe qué es en una frase (hasta 600 letras).';
  end if;
  select * into m from movimientos_banco where id = p_movimiento;
  if not found or m.estado <> 'pendiente' then
    raise exception using errcode = 'MX008', message = 'Ese movimiento ya no está en la Bandeja.';
  end if;
  v_tope := fn_contador_tope();
  if coalesce((v_tope->>'bloqueado')::boolean, false) then
    return jsonb_build_object('bloqueado', true, 'motivo', v_tope->>'motivo', 'tope', v_tope);
  end if;
  c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
  -- (el NOMBRE de la contraparte que se le da a la IA sale de la descripción YA TAPADA: el de un Zelle es a veces un correo, que
  -- c6 deja normalizado —«JPEREZ OBRAS EJEMPLO COM»— y la máscara de texto ya no reconoce)
  c_ia := fn_bandeja_contraparte(fn_contador_sin_datos_norm(m.desc_norm, m.descripcion, m.memo), m.memo, m.monto, m.tipo_banco, m.cheque);
  -- (lo que la app ya sabe de ese dinero: lo deposita un prestamista, o lo manda el propio Edgar; y —cuarta vuelta— también de un
  -- CARGO: va a un prestamista, o sea que es la cuota de un préstamo. Antes eso solo lo sabía la tarjeta: a la IA no se le decía,
  -- y «es un gasto de Intereses» quedaba pendiente)
  pr := fn_bandeja_prestamista(m.desc_norm);
  v_c6 := coalesce(m.propuesta->>'motivo', 'sin_propuesta');
  select * into mem from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa;
  v_fact := fn_bandeja_facturas();
  v_fl := lower(v_frase);
  v_cli := (select nullif(lower(btrim(p.cliente)), '') from proyectos p where p.id = mem.datos->>'proyecto_id');
  -- LAS FACTURAS QUE LE SIRVEN A ESTE MOVIMIENTO (un depósito), por orden de lo que pueden explicarlo
  select coalesce(jsonb_agg(z.f - 'monto' order by z.orden, z.dias, z.n) filter (where z.pos <= c_max), '[]'::jsonb) into v_env
    from (select y.*, row_number() over (order by y.orden, y.dias, y.n) as pos
            from (select t.f, t.n,
                         abs((t.f->>'fecha')::date - m.fecha) as dias,
                         case when length(coalesce(t.f->>'num', '')) >= 3 and position(lower(t.f->>'num') in v_fl) > 0 then 0
                              when length(coalesce(t.f->>'obra', '')) >= 4 and position(lower(t.f->>'obra') in v_fl) > 0 then 0
                              when length(coalesce(t.f->>'cliente', '')) >= 4 and position(lower(t.f->>'cliente') in v_fl) > 0 then 0
                              when (t.f->>'saldo')::numeric = m.monto or coalesce((t.f->>'retencion')::numeric, 0) = m.monto then 1
                              when c->>'clase' = 'procesador' and (t.f->>'saldo')::numeric > m.monto
                                   and (t.f->>'saldo')::numeric - m.monto <= round(0.035 * (t.f->>'saldo')::numeric + 0.30, 2) then 1
                              when mem.accion = 'cobro' and (t.f->>'proyecto_id' = mem.datos->>'proyecto_id'
                                                             or (v_cli is not null and lower(btrim(t.f->>'cliente')) = v_cli)) then 2
                              when coalesce((t.f->>'marcada')::boolean, false)
                                   and (t.f->>'cobrada_el' is null or (t.f->>'cobrada_el')::date between m.fecha - 12 and m.fecha + 3) then 3
                              else 5 end as orden
                    from jsonb_array_elements(v_fact) with ordinality as t(f, n)
                   where m.monto > 0) y) z;
  v_fijo := jsonb_build_object(
    'categorias', (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                            'grupo', g->>'nombre', 'categoria', s->>'nombre', 'accion', s->>'accion', 'cuenta', s->>'cuenta',
                            'tipo', s->>'tipo', 'pide_obra', s->'obra')) order by gi, si), '[]'::jsonb)
                     from jsonb_array_elements(fn_bandeja_categorias()) with ordinality as a(g, gi)
                     cross join lateral jsonb_array_elements(a.g->'sub') with ordinality as b(s, si)),
    'cuentas', (select coalesce(jsonb_agg(jsonb_build_object('cuenta', k.codigo, 'nombre', k.nombre, 'obra', k.regla_obra) order by k.codigo), '[]'::jsonb)
                  from v_contador_cuentas vc join cuentas k on k.codigo = vc.codigo
                 where k.tipo in ('costo', 'gasto', 'otro_gasto') or k.codigo ~ '^15'),
    'obras', (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object('id', x.id, 'nombre', x.nombre, 'cliente', x.cliente, 'estado', x.estado))
                                        order by x.act desc, x.nombre), '[]'::jsonb)
                from (select p.id, p.nombre, p.cliente, p.estado, (p.estado in ('aprobado', 'ejecucion', 'pausa')) as act
                        from proyectos p
                       where p.estado in ('aprobado', 'ejecucion', 'pausa')
                          or exists (select 1 from jsonb_array_elements(v_fact) f where f->>'proyecto_id' = p.id)
                          or p.actualizado > now() - interval '400 days'
                       order by (p.estado in ('aprobado', 'ejecucion', 'pausa')) desc, p.actualizado desc nulls last
                       limit 80) x),
    'cuentas_propias', (select coalesce(jsonb_agg(jsonb_build_object(
                                 'cuenta', x->>'codigo', 'nombre', x->>'nombre',
                                 'tipo', case when (x->>'tarjeta')::boolean then 'tarjeta' else 'banco' end) order by x->>'codigo'), '[]'::jsonb)
                          from jsonb_array_elements(fn_bandeja_cuentas_propias()) x),
    'prestamos', (select coalesce(jsonb_agg(jsonb_build_object('prestamo_id', p.id, 'prestamista', p.prestamista) order by p.creado_el), '[]'::jsonb)
                    from prestamos p),
    'cuadrilla', case when to_regprocedure('public.fn_jornal_pago(jsonb)') is null then '[]'::jsonb
                      else (select coalesce(jsonb_agg(jsonb_build_object('usuario_id', p.id, 'nombre', p.nombre) order by p.nombre), '[]'::jsonb)
                              from perfiles p where p.rol <> 'dueno' and coalesce(p.activo, true)) end,
    'proveedores', case when to_regclass('public.proveedores') is null then '[]'::jsonb
                        else (select coalesce(jsonb_agg(jsonb_build_object('proveedor_id', x.id, 'nombre', x.nombre) order by x.nombre), '[]'::jsonb)
                                from (select pv.id, pv.nombre from proveedores pv where coalesce(pv.activo, true) order by pv.creado_el desc limit 60) x) end);
  -- (14-dic, C-F29) LA OBRA DEL DÍA, en un cargo solo si puede llevarla (fn_bandeja_obra_dia_no): si no, la IA no la recibe y no
  -- la pone (la hipoteca, un seguro, lo que se repite cada mes, lo personal…: la obra se pregunta). Y lo que c6 escribe de la obra
  -- de la visita («Obra propuesta: … (la obra con visita…).»), tampoco: sale de lo que dice el banco
  v_od := fn_bandeja_obra_del_dia(coalesce(m.fecha_transaccion, m.fecha));
  v_t := m.propuesta->>'texto';
  if m.monto < 0 and (v_od is not null or position(' Obra propuesta: ' in coalesce(v_t, '')) > 0)
     and fn_bandeja_obra_dia_no(m.id, jsonb_build_object('c', c)) is not null then
    v_od := null;
    v_i := position(' Obra propuesta: ' in coalesce(v_t, ''));
    if v_i > 0 then
      v_j := position(').' in substr(v_t, v_i));
      v_t := left(v_t, v_i - 1) || case when v_j > 0 then substr(v_t, v_i + v_j + 1) else '' end;
    end if;
  end if;
  v_mov := jsonb_strip_nulls(jsonb_build_object(
    'fecha', m.fecha, 'monto', m.monto, 'es', case when m.monto < 0 then 'dinero que salió' else 'dinero que entró' end,
    'descripcion', m.descripcion, 'memo', m.memo,
    'cuenta', m.cuenta, 'cuenta_nombre', (select k.nombre from cuentas k where k.codigo = m.cuenta), 'tipo_banco', m.tipo_banco,
    'contraparte', jsonb_build_object('clase', c->>'clase', 'nombre', c_ia->>'nombre'),
    'obra_del_dia', v_od - 'por',
    'prestamista', pr - 'cuenta' - 'por',
    'lo_manda_edgar', case when m.monto > 0 and v_c6 = 'aporte_edgar' then true end,
    -- (de un prestamista, lo que c6 dice del depósito —«estas facturas abiertas lo explican»— no se le pasa a la IA: empujaría a cobrarlo)
    'lo_que_dice_el_banco', case when pr->>'por' = 'linea' and m.monto > 0
                                 then format('Viene de la línea de crédito de %s, que está dada de alta: es dinero prestado (una deuda de '
                                             'la empresa), no el pago de un cliente.', pr->>'prestamista')
                                 when pr->>'por' = 'linea'
                                 then format('Este dinero salió hacia la línea de crédito de %s, que está dada de alta: es un pago de la '
                                             'línea (baja lo que se debe; la parte de intereses la dice su estado de cuenta), no un gasto '
                                             'entero. Se registra con la recomendación de su tarjeta.', pr->>'prestamista')
                                 -- (6b) de un prestamista que ya tiene algo dado de alta, escrito de otra forma
                                 when coalesce((pr->>'otra_forma')::boolean, false)
                                 then format('Este dinero %s %s, un prestamista que tiene %s en la app, pero el banco escribe este '
                                             'movimiento de otra forma y no se sabe de cuál es: no se registra desde aquí hasta que lo '
                                             'revise quien lleva la app. No es %s.',
                                             case when m.monto > 0 then 'lo deposita' else 'salió hacia' end, pr->>'prestamista',
                                             pr->>'tiene', case when m.monto > 0 then 'el pago de un cliente' else 'un gasto' end)
                                 when pr is not null and m.monto > 0
                                 then format('Lo deposita %s, un prestamista: es dinero de un préstamo (una deuda de la empresa), no el pago de '
                                             'un cliente.', pr->>'prestamista')
                                 when pr is not null and v_c6 <> 'cuota_prestamo'
                                 then format('Este dinero salió hacia %s, un prestamista: es la cuota de un préstamo (una parte baja la deuda y '
                                             'otra son intereses), no un gasto. %s', pr->>'prestamista',
                                             case when (pr->>'conocido')::boolean
                                                  then 'El préstamo está dado de alta, pero el banco lo escribe distinto de como quedó apuntado.'
                                                  else 'Ese préstamo todavía no está dado de alta en la app: hay que darlo de alta (una vez, con '
                                                       'su contrato) antes de poder repartir sus cuotas.' end)
                                 else left(fn_bandeja_llano(v_t), 500) end,
    'opciones_del_banco', (select nullif(jsonb_agg(jsonb_build_object('opcion', (n - 1)::int, 'texto', fn_bandeja_opcion_texto(o, m.monto, m.id),
                                                                      'huella', fn_bandeja_opcion_huella(o)) order by n), '[]'::jsonb)
                             from jsonb_array_elements(case when jsonb_typeof(m.propuesta->'opciones') = 'array' then m.propuesta->'opciones'
                                                            else '[]'::jsonb end) with ordinality as t(o, n)
                            where o->>'llamar' = any (fn_bandeja_puertas())
                              -- (un depósito de un prestamista, o del propio Edgar: las opciones de c6 que lo cobran como el pago
                              -- de un cliente no se le ofrecen a la IA. Si lo es de verdad, lo dirá Edgar, y la base frena)
                              and not ((pr is not null or v_c6 = 'aporte_edgar') and o->>'llamar' = 'fn_banco_cobrar'))));
  return fn_bandeja_sin_datos_jsonb(jsonb_build_object(
    'bloqueado', false,
    'config', jsonb_build_object('modelo', cfg8.modelo, 'effort', cfg.dimelo_effort),
    'tope', v_tope,
    'fijo', v_fijo,
    'ya_enseno', (select coalesce(jsonb_agg(x.t order by x.t), '[]'::jsonb)
                    -- (sin el nombre que sale de un correo: lo demás de lo recordado —qué es, de qué obra— sí va)
                    from (select case when bm.privado then replace(bm.texto, bm.nombre, '[correo]') else bm.texto end as t
                            from bandeja_memoria bm where bm.activa order by bm.ultima_vez desc nulls last limit 60) x),
    'movimiento', v_mov,
    'facturas_por_cobrar', v_env,
    'facturas_no_enviadas', case when m.monto > 0 then greatest(jsonb_array_length(v_fact) - jsonb_array_length(v_env), 0) else 0 end,
    'facturas_fuera_del_libro', (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                                          'num', fc.num, 'obra', p.nombre, 'cliente', p.cliente, 'fecha', fc.fecha, 'monto', fc.monto,
                                          'marcada_cobrada', coalesce(fc.pagada, false))) order by fc.fecha desc), '[]'::jsonb)
                                   from (select * from facturas_cobro z
                                          where coalesce(z.estado, 'emitida') <> 'anulada' and coalesce(z.saldo_libro, 0) = 0
                                            and coalesce(z.cobrado_libro, 0) = 0 and z.fecha > m.fecha - 200 and m.monto > 0
                                          order by z.fecha desc limit 15) fc
                                   left join proyectos p on p.id = fc.proyecto_id),
    'parecidos_ya_resueltos', (select coalesce(jsonb_agg(jsonb_build_object('fecha', x.fecha, 'monto', x.monto, 'fue', x.texto) order by x.el desc), '[]'::jsonb)
                                 from (select mb.fecha, h.monto, h.texto, h.el
                                         from bandeja_hechos h join movimientos_banco mb on mb.id = h.movimiento_id
                                        where h.deshecho_el is null and c ? 'clave' and h.memoria_clave = c->>'clave'
                                        order by h.el desc limit 6) x),
    'frase', v_frase));
end $$;
revoke execute on function public.fn_bandeja_dimelo_contexto(uuid, uuid, text) from public, anon, authenticated, service_role;
comment on function public.fn_bandeja_dimelo_contexto(uuid, uuid, text) is 'c17: lo que la función de borde le da a la IA para «Dímelo con tus palabras»: lo fijo (categorías, cuentas, obras, cuentas propias, préstamos, cuadrilla, proveedores), lo ya enseñado, el movimiento, las 40 facturas por cobrar que le sirven a ese movimiento (y cuántas quedaron fuera), las de fuera del libro, lo parecido ya resuelto y la frase; todo tapado por la máscara. Con el tope gastado, {bloqueado}. Solo desde la función de borde (fn_contador_exigir).';

-- ---------------------------------------------------------------------
-- 3 · LO QUE SE COMPRUEBA EN LA BASE (solo lee). Si algo no sale como se
--     espera, para con MX000 y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
do $$
declare
  v_filas text[] := '{}';
  v_ya    boolean := current_setting('mx_od.ya', true) = 'ya';
  v_x     text;
  v_h     text;
  v_mal   text := '';
  v_l     jsonb;
  v_r     jsonb;
  v_fin   timestamptz := clock_timestamp() + interval '40 seconds';
  v_n     int := 0;
  v_k     int := 0;
  v_w     int := 0;
  v_m     int := 0;
  v_tot   int := 0;
  v_por   jsonb := '{}'::jsonb;
  v_q     text;
  x       record;
  c_hoy constant text[][] := array[
    array['fn_bandeja_version()', 'c454945954c2e83c5f9e1de5404eb778'],
    array['fn_bandeja_obra_dia_no(uuid,jsonb)', 'c8c1151041e8ab818617201859941e0b'],
    array['fn_bandeja_obra_dia_hist(text)', '14d8411b0cd53ac0d9606e42ebafc720'],
    array['fn_bandeja_obra_dia_mes(jsonb)', '1a9ab8747e3e4de52de04cb86a4b1694'],
    array['fn_bandeja_recomendar(uuid,jsonb)', 'd1f2083150e11312df610ec39a1e2790'],
    array['fn_bandeja_grupo(text,text,jsonb,jsonb)', '0939095c4e8be9dbfc9d9dfa0f0f56e1'],
    array['fn_bandeja_grupo_rec(text,text,boolean,jsonb)', 'a4ae8125a3b644fd216162551f94ded0'],
    array['fn_bandeja_leer(jsonb)', '255e19d872269abb95bab156f0b66aae'],
    array['fn_bandeja_dimelo_contexto(uuid,uuid,text)', '86f05d08ebef7d4b647ed28228496005']];
begin
  if public.fn_bandeja_version() is distinct from 2026121401 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic NO se aplicó, no se tocó nada: la marca de la Bandeja quedó en %s, y es 2026121401.',
                       public.fn_bandeja_version());
  end if;
  for v_i in 1 .. array_length(c_hoy, 1) loop
    select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) into v_h
      from pg_proc p where p.oid = to_regprocedure('public.' || c_hoy[v_i][1]);
    if v_h is distinct from c_hoy[v_i][2] then
      v_mal := v_mal || format('%s%s', case when v_mal = '' then '' else ', ' end, c_hoy[v_i][1]);
    end if;
  end loop;
  if to_regclass('public.bandeja_hechos_clave_idx') is null then
    v_mal := v_mal || format('%sel índice de lo contestado en la Bandeja (bandeja_hechos_clave_idx)', case when v_mal = '' then '' else ', ' end);
  end if;
  if v_mal <> '' or to_regprocedure('public.fn_bandeja_grupo_rec(text,text,boolean)') is not null
     or to_regprocedure('public.fn_bandeja_grupo_rec(text,text,boolean,text)') is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic NO se aplicó, no se tocó nada: no quedó como debe (%s). Pega el archivo entero, sin cortar, y '
                       'ejecútalo de una vez.', coalesce(nullif(v_mal, ''), 'lo que recomienda un grupo sigue con su firma de antes'));
  end if;
  -- los permisos: lo nuevo es del dueño por la API (como lo demás de la Bandeja), nunca de anon ni de service_role; lo del «Dímelo»
  -- sigue fuera de la API; ninguna SECURITY DEFINER; y cada función de la Bandeja lleva su comentario
  select string_agg(p.proname, ', ' order by p.proname) into v_x
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace
     and ((p.proname like 'fn\_bandeja\_%'
           and (p.prosecdef or has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('service_role', p.oid, 'execute')
                or coalesce(obj_description(p.oid, 'pg_proc'), '') not like 'c17: %'))
          or (p.proname in ('fn_bandeja_obra_dia_no', 'fn_bandeja_obra_dia_hist', 'fn_bandeja_obra_dia_mes', 'fn_bandeja_recomendar',
                            'fn_bandeja_grupo', 'fn_bandeja_grupo_rec', 'fn_bandeja_leer')
              and not has_function_privilege('authenticated', p.oid, 'execute'))
          or (p.proname = 'fn_bandeja_dimelo_contexto' and has_function_privilege('authenticated', p.oid, 'execute')));
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic NO se aplicó, no se tocó nada: los permisos no quedaron como deben (%s).', left(v_x, 400));
  end if;
  v_filas := v_filas || case when v_ya
    then 'ok: ya tenía este arreglo (la Bandeja de la marca 2026121401): no cambió nada, y se comprobó otra vez'
    else 'ok: la marca de la Bandeja es 2026121401' end::text;
  -- LA BANDEJA SE LEE como siempre (una lectura corta: las primeras tarjetas, sin registrar nada)
  v_l := public.fn_bandeja_leer('{"max": 3, "ms": 1500}');
  if v_l is null or (v_l->>'version')::bigint is distinct from 2026121401 or jsonb_typeof(v_l->'tarjetas') is distinct from 'object' then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 14-dic NO se aplicó, no se tocó nada: la Bandeja no se pudo leer después de pegarlo. Avisa.';
  end if;
  v_filas := v_filas || format('ok: la Bandeja se lee como siempre (%s movimientos esperando)', (select count(*) from jsonb_object_keys(v_l->'tarjetas')))::text;
  -- LO QUE ARREGLA, con los cargos que hoy esperan en un día con una obra (horas de la cuadrilla en una sola obra, o una visita): la
  -- recomendación de cada uno (solo lee; los más recientes primero, hasta 40 segundos)
  for x in select mb.id
             from public.movimientos_banco mb
            where mb.estado = 'pendiente' and mb.monto < 0
              and (public.fn_bandeja_obra_del_dia(coalesce(mb.fecha_transaccion, mb.fecha)) is not null or mb.propuesta->'obra' ? 'proyecto_id')
            order by mb.fecha desc, mb.id loop
    v_tot := v_tot + 1;
    continue when clock_timestamp() > v_fin;
    v_n := v_n + 1;
    v_r := public.fn_bandeja_recomendar(x.id);
    if v_r ? 'obra_no' then
      -- (lo que no se propone no se dice: ni la obra puesta por el día, ni «la cuadrilla» o «la visita» en el porqué)
      if coalesce(v_r->>'porque', '') ~ '(La obra: ese día|la cuadrilla trabajó|hubo una visita)' then
        raise exception using errcode = 'MX000',
          message = 'El arreglo del 14-dic NO se aplicó, no se tocó nada: una tarjeta que no propone la obra de ese día todavía habla de la cuadrilla. Avisa.';
      end if;
      v_w := v_w + 1;
      v_q := case when v_r->>'obra_no' like 'se repite cada mes%' then 'se repiten cada mes por el mismo monto'
                  when v_r->>'obra_no' like 'por el nombre del comercio%' then 'por el nombre del comercio'
                  when v_r->>'obra_no' like 'va a %' or v_r->>'obra_no' like 'es un pago de tu línea%' then 'van a un prestamista'
                  when v_r->>'obra_no' like 'lo que ya se registró%' then 'por lo que ya se registró de ellos'
                  when v_r->>'obra_no' like '%me dijiste%' then 'por lo que me dijiste de ellos'
                  else 'no son una compra' end;
      v_por := v_por || jsonb_build_object(v_q, coalesce((v_por->>v_q)::int, 0) + 1);
    elsif coalesce(v_r->>'porque', '') like '%La obra: ese día%' then
      v_k := v_k + 1;
    else
      v_m := v_m + 1;
    end if;
  end loop;
  v_filas := v_filas || (case when v_ya then 'ok: ya tenía lo de la obra de ese día: ' else 'ok: ' end
    || case when v_tot = 0
            then 'hoy no espera en la Bandeja ningún cargo de un día con una obra (horas de la cuadrilla en una sola obra, o una visita): no cambia lo que ves'
            else format('de los %s cargos que esperan en un día con una obra (horas de la cuadrilla en una sola obra, o una visita)%s, a %s se les sigue proponiendo esa obra (compras que pueden llevarla) y a %s ya no%s; los otros %s no piden obra',
                        v_tot, case when v_n < v_tot then format(' (miré los %s más recientes: el resto, igual, al abrir la Bandeja)', v_n) else '' end,
                        v_k, v_w,
                        case when v_w = 0 then ''
                             else ' (' || (select string_agg(format('%s %s', e.value, e.key), ', ' order by e.value::int desc, e.key) from jsonb_each_text(v_por) e)
                                  || '): la tarjeta te pide la obra y dice por qué' end,
                        v_m) end);
  -- nada de lo guardado cambió
  execute current_setting('mx_od.foto_sql') into v_x;
  if current_setting('mx_od.foto', true) is distinct from v_x then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 14-dic NO se aplicó, no se tocó nada: algo de lo guardado cambió mientras se pegaba (un movimiento, un '
                'asiento, lo que recuerdas). Pégalo otra vez con la app cerrada.';
  end if;
  v_filas := v_filas || 'ok: nada de lo guardado cambió al pegar: los movimientos del banco, los asientos, lo ya contestado, lo que recuerdas y las propuestas de la IA siguen como estaban'::text;
  -- los cuadres de la Bandeja: los mismos que antes de pegar (si alguno ya estaba en rojo, no es de este arreglo)
  select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') into v_x
    from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok;
  if v_x is distinct from current_setting('mx_od.cuadres', true) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic NO se aplicó, no se tocó nada: algún cuadre de la Bandeja cambió al pegarlo (antes en rojo: %s; '
                       'después: %s).', coalesce(nullif(current_setting('mx_od.cuadres', true), ''), 'ninguno'), coalesce(nullif(v_x, ''), 'ninguno'));
  end if;
  v_filas := v_filas || case when v_x = '' then 'ok: los cuadres de la Bandeja, en verde'
    else 'ok: los cuadres de la Bandeja están igual que antes de pegar. OJO, no es de este arreglo y ya estaba así: en rojo, ' || v_x end::text;
  v_filas := v_filas || 'ok: listo. Falta publicar la app (para que la lista de un grupo diga, compra por compra, cuál se queda porque no te propongo la obra de ese día y por qué, y para que «Lo que dice el banco» no enseñe la obra de la visita donde no te la propongo). No hay que desplegar ninguna función ni tocar «Casar otra vez»'::text;
  perform set_config('mx_od.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_od.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
