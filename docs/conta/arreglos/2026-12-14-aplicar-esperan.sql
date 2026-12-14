-- =====================================================================
-- Arreglo del 14-dic-2026 (C-F31): «APLICAR A LOS QUE ESPERAN». Para la
-- base que ya tiene pegado el arreglo de la obra de ese día (la Bandeja
-- nueva de la marca 2026121401: docs/conta/arreglos/2026-12-14-obra-del-dia.sql).
-- Se pega ENTERO en el SQL Editor y se ejecuta (Run) de una vez. Pegarlo
-- dos veces no cambia nada (la segunda dice «ya tenía»).
--
-- POR QUÉ. Cuando contestas un cargo y marcas «que lo siguiente de ese
-- comercio entre solo», eso vale para lo que el banco trae DESPUÉS: los
-- cargos de ese comercio que ya esperaban en la Bandeja se quedan
-- esperando (así se decidió para que nada entrara sin tu «Así es»). Pero
-- con las reglas que ya pusiste —compras a plazos, peajes, una
-- suscripción— hay más de cien cargos esperando que ya sabes qué son, y
-- había que contestarlos uno a uno o grupo a grupo.
--
-- QUÉ HACE: lo mismo que deja la c17-bandeja.sql de hoy, sin volver a
-- pegarla entera. En cada regla «que entre solo» de «Lo que recuerdo» (y en
-- el grupo de ese comercio) sale el botón «Aplicar a los que esperan». Al
-- tocarlo, y confirmarlo, la app pasa por TODOS los cargos de ese comercio
-- que esperan (también los que están sueltos, fuera de un grupo) y registra
-- con lo que dice la regla los que pasan los MISMOS controles que lo que
-- entra solo: que no pase del tope de lo que entra solo, que el banco no
-- tenga otra explicación para él ni crea que está repetido, que nunca lo
-- hayas deshecho, que no vaya a un prestamista, que el banco lo describa
-- como cuando pusiste la regla, y que la puerta del banco, cargo por cargo,
-- no lo frene. Los demás se quedan y la app te dice por qué. Lo que entra
-- queda como una decisión tuya de una vez (no como «Registrado solo»): sale
-- en «Lo que contestaste estos días» y se deshace entero, con un solo
-- porqué. Una regla de algo que va a una obra, o de un prestamista, no se
-- puede aplicar así. Con muchos cargos va por partes, sin que se corte.
--
-- LO QUE NO TOCA: el libro (al pegarlo no se registra nada), ningún
-- movimiento del banco, lo que recuerdas, lo ya contestado, las propuestas
-- de la IA de antes, ninguna tabla ni permiso. Solo cambia dos funciones de
-- la Bandeja (la rutina que registra sola, que gana este botón, y la que
-- registra cada cargo, que lo comprueba otra vez) y su marca, que pasa a
-- 2026121402. NADA ENTRA HASTA QUE TOQUES EL BOTÓN.
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera; si no, para con
-- MX000, no toca nada y dice qué pegar antes. AL FINAL dice, sin registrar
-- nada, cuántos cargos esperan con tus reglas «que entre solo», y enseña
-- filas «ok:»; si algo no sale como se espera, para con MX000 y no queda
-- nada hecho.
--
-- DESPUÉS: publicar la app (js/conta.js y css/conta.css: el botón, su
-- confirmación y lo que dice al terminar). Hasta entonces no se ve el
-- botón. No hay que desplegar ninguna función ni tocar «Casar otra vez».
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
  -- función (con sus argumentos), su huella en la Bandeja de la marca 2026121401 (la del arreglo de la obra de ese día) y la de hoy
  c_esperado constant text[][] := array[
    array['fn_bandeja_version()', 'c454945954c2e83c5f9e1de5404eb778', 'b1901aface983a580e771ac53afdb9e2'],
    array['fn_bandeja_hacer(uuid,text,jsonb,jsonb)', '94aeb5c2bce6779854debdf3dd1bc72c', 'a9ecc2ae84a12f98779028ee73b0c0e7'],
    array['fn_bandeja_solo(jsonb)', 'b7c03d26c189937838bc546b5231513a', 'a5ecd41148cb99e7dadd1cbd7f3418f7']];
begin
  if to_regprocedure('public.fn_bandeja_version()') is null or to_regprocedure('public.fn_bandeja_solo(jsonb)') is null
     or to_regprocedure('public.fn_bandeja_hacer(uuid,text,jsonb,jsonb)') is null or to_regclass('public.bandeja_config') is null
     or to_regclass('public.bandeja_hechos') is null or to_regclass('public.bandeja_memoria') is null then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 14-dic NO se aplicó, no se tocó nada: esta base no tiene la Bandeja nueva (c17-bandeja.sql) pegada.';
  end if;
  if not public.fn_desde_editor() then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 14-dic NO se aplicó, no se tocó nada: se pega en el SQL Editor de Supabase.';
  end if;
  v_ver := public.fn_bandeja_version();
  if v_ver is distinct from 2026121401 and v_ver is distinct from 2026121402 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic («aplicar a los que esperan») NO se aplicó, no se tocó nada: es para la Bandeja de la marca '
                       '2026121401, y esta base tiene la de la %s. %s', v_ver,
                       case when v_ver > 2026121402 then 'Esa Bandeja ya trae este arreglo: no hace falta pegarlo.'
                            when v_ver < 2026121401
                            then 'Falta pegar antes el arreglo de la obra de ese día (docs/conta/arreglos/2026-12-14-obra-del-dia.sql), '
                                 'y antes el lote del 9-dic si falta. Este va después.'
                            else 'Avisa antes de seguir.' end);
  end if;
  -- (lo que las funciones de hoy llaman, y las columnas que leen)
  foreach v_x in array array['fn_bandeja_quien()', 'fn_bandeja_exigir_dueno()', 'fn_bandeja_num(text)', 'fn_bandeja_usd(numeric)',
                             'fn_bandeja_contraparte(text,text,numeric,text,text)', 'fn_bandeja_prestamista(text)',
                             'fn_bandeja_memoria_vale(text,text,text)', 'fn_bandeja_recibos(jsonb)', 'fn_bandeja_cobradas(jsonb)',
                             'fn_bandeja_validar(uuid,text,jsonb)', 'fn_bandeja_puerta(uuid,text,jsonb,text)', 'fn_bandeja_ensayo(uuid)',
                             'fn_bandeja_freno_llano(text,text)', 'fn_bandeja_proyectos(uuid,date)', 'fn_bandeja_tarifa_aprender(text,numeric[],numeric)',
                             'fn_bandeja_recordar(uuid,text,jsonb,boolean,text)', 'fn_bandeja_deshacer_tanda(uuid,text,jsonb)',
                             'fn_bandeja_leer(jsonb)', 'fn_bandeja_control()', 'fn_banco_casar(uuid)', 'fn_fecha_miami(timestamptz)',
                             'fn_desde_editor()', 'es_dueno()'] loop
    if to_regprocedure('public.' || v_x) is null then
      v_f := v_f || case when v_f = '' then '' else ', ' end || v_x;
    end if;
  end loop;
  select v_f || coalesce(string_agg(x.t || '.' || x.c, ', '), '') into v_f
    from (values ('bandeja_hechos', 'tanda'), ('bandeja_memoria', 'solo_desde'), ('bandeja_memoria', 'sugerida'), ('bandeja_config', 'solo_tope'),
                 ('movimientos_banco', 'importado_el'), ('movimientos_banco', 'posible_duplicado_de'), ('contador_propuestas', 'movimiento_id')) as x(t, c)
   where not exists (select 1 from information_schema.columns k where k.table_schema = 'public' and k.table_name = x.t and k.column_name = x.c);
  if v_f <> '' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic NO se aplicó, no se tocó nada: a esta base le falta algo de lo que da por hecho (%s). '
                       'Falta pegar antes el lote del 9-dic y el arreglo de la obra de ese día; si ya están pegados, avisa.', v_f);
  end if;
  -- (las huellas de lo que este arreglo cambia: sin espacios ni saltos de línea, para que no dependan de cómo se pegó)
  for v_i in 1 .. array_length(c_esperado, 1) loop
    select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) into v_h
      from pg_proc p where p.oid = to_regprocedure('public.' || c_esperado[v_i][1]);
    if v_h is null then
      v_mal := v_mal || format('%s%s no está', case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1]);
    elsif v_h = c_esperado[v_i][3] then
      v_nue := v_nue + 1;
    elsif v_h = c_esperado[v_i][2] then
      v_vie := v_vie + 1;
    else
      v_mal := v_mal || format('%s%s no es la de la marca 2026121401 ni la de hoy (su huella es %s)',
                               case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1], v_h);
    end if;
  end loop;
  if v_mal <> '' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic NO se aplicó, no se tocó nada: %s. Alguien las cambió, y este arreglo las pisaría. Avisa '
                       'antes de seguir; si el cambio es bueno, se pega la c17-bandeja.sql de hoy, entera.', v_mal);
  end if;
  -- (la marca dice lo mismo que las funciones de la Bandeja; y no quedó a medias)
  if (v_ver = 2026121402 and v_vie > 0) or (v_ver = 2026121401 and v_nue > 0) then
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
  perform set_config('mx_ae.ya', case when v_ver = 2026121402 then 'ya' else 'antes' end, true);
  -- la foto de lo guardado, para comprobar al final que nada cambió; y los cuadres de antes
  -- (la consulta de la foto se guarda para repetirla igual al final)
  perform set_config('mx_ae.foto_sql', $q$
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
  execute current_setting('mx_ae.foto_sql') into v_x;
  perform set_config('mx_ae.foto', v_x, true);
  perform set_config('mx_ae.cuadres',
    (select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok), true);
end $$;

-- ---------------------------------------------------------------------
-- 2 · LA BANDEJA NUEVA: lo de la c17-bandeja.sql de hoy, tal cual: la
--     marca, la función que registra cada cargo (fn_bandeja_hacer: con
--     «ya_esperaban» comprueba otra vez lo de lo que entra solo, menos
--     «llegó después de la regla») y la rutina que registra sola
--     (fn_bandeja_solo: con {clave, ya_esperaban} aplica esa regla a lo
--     que ya esperaba, como una decisión tuya de una vez).
-- ---------------------------------------------------------------------
create or replace function public.fn_bandeja_version() returns bigint
language sql immutable
set search_path = public, pg_temp
as $$ select 2026121402::bigint $$;
revoke execute on function public.fn_bandeja_version() from public, anon, service_role;
grant  execute on function public.fn_bandeja_version() to authenticated;
comment on function public.fn_bandeja_version() is 'c17: la marca de la versión pegada de c17-bandeja.sql.';

create or replace function public.fn_bandeja_hacer(p_movimiento uuid, p_accion text, p_datos jsonb default '{}'::jsonb,
                                                   p_opciones jsonb default '{}'::jsonb)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_quien  uuid;
  op       jsonb := case when jsonb_typeof(p_opciones) = 'object' then p_opciones else '{}'::jsonb end;
  v_fuente text;
  v_motivo text;
  v_corrio text;
  m        movimientos_banco;
  mem      bandeja_memoria;
  v        jsonb;
  d        jsonb;
  c        jsonb;
  x        jsonb;
  pr       jsonb;
  v_res    jsonb;
  v_fr     jsonb;
  v_tok    text;
  v_mot    text;
  v_c6     text;
  v_propio text;
  v_txt    text;
  v_con    boolean := false;
  v_lev    boolean;
  v_libre  boolean;
  v_antes  boolean;
  v_cobra  boolean;
  v_as0    uuid;
  v_hecho  uuid := gen_random_uuid();
  v_marc   jsonb := '[]'::jsonb;
  v_cobro  uuid;
  v_nuevo  boolean := false;
  v_tanda  uuid;
  v_ia     jsonb;
  v_ia_ig  jsonb;
  v_mem    jsonb;
  v_tar    jsonb;
  v_nota   text;
  v_num    text;
  v_fac    text[];
  v_hay    text;
  p        text;
  v_dup0   text;
  v_prop0  jsonb;
  v_esp    boolean;
  c_regla  constant text := '^(MX[0-9A-Z]+|22023|22007|23514)$';
  c_expl   constant text := '(propone un cobro o una factura que explica este depósito|Este depósito lo explica)';
begin
  v_quien := fn_bandeja_quien();
  v_fuente := coalesce(nullif(op->>'fuente', ''), 'recomendacion');
  v_motivo := nullif(btrim(regexp_replace(coalesce(op->>'motivo', ''), '\s+', ' ', 'g')), '');
  v_corrio := case when op->>'corrio' = 'rutina' then 'rutina' else 'pantalla' end;
  v_tanda := case when v_fuente = 'grupo' and coalesce(op->>'tanda', '') ~ '^[0-9a-fA-F-]{36}$' then (op->>'tanda')::uuid end;
  if p_movimiento is null then
    raise exception using errcode = '22023', message = 'Falta el movimiento.';
  end if;
  if v_fuente not in ('recomendacion', 'dimelo', 'grupo', 'solo', 'mas') then
    raise exception using errcode = '22023', message = 'La fuente no es una de las de la Bandeja.';
  end if;
  perform pg_advisory_xact_lock(820261121, hashtext('bandeja:' || p_movimiento::text));
  v := fn_bandeja_validar(p_movimiento, p_accion, p_datos);
  if not coalesce((v->>'ok')::boolean, false) then
    return jsonb_strip_nulls(jsonb_build_object('hecho', false, 'movimiento_id', p_movimiento, 'por_que', v->>'falta',
                                                'pide_obra', v->'pide_obra', 'cambio', v->'cambio', 'fuera', v->'fuera'));
  end if;
  d := v->'datos';
  select * into m from movimientos_banco where id = p_movimiento;
  c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
  v_antes := m.estado <> 'pendiente';   -- (un cargo ya registrado cuyo recibo llegó después)
  v_as0 := m.asiento_id;
  v_dup0 := m.duplicado::text;
  v_prop0 := m.propuesta;
  -- ¿c6 no tenía otra explicación para este movimiento? (lo que guardó la última vez que lo miró)
  v_c6 := coalesce(m.propuesta->>'motivo', 'sin_propuesta');
  v_libre := v_c6 in ('sin_ticket', 'clasificar', 'dudosa', 'sin_propuesta')
             and not (m.posible_duplicado_de is not null and m.duplicado is null);
  -- LO QUE ENTRA SOLO se comprueba aquí otra vez, entero (la rutina ya lo
  -- filtró): un cargo de un comercio con regla «que entre solo», de algo
  -- personal o de un gasto que NO lleva obra, hasta el tope, sin otra
  -- explicación de c6, sin sospecha de duplicado, nunca deshecho, y descrito
  -- por el banco como cuando Edgar puso la regla (fn_bandeja_memoria_vale).
  -- Y no lleva un motivo escrito por nadie: si la puerta, hoy, lo frena, no
  -- entra.
  -- (14-dic, C-F31) LO QUE YA ESPERABA, CON LA REGLA: Edgar toca «Aplicar a
  -- los que esperan» en una regla «que entre solo» y fn_bandeja_solo le pasa
  -- aquí, uno a uno, los cargos de ese comercio (fuente «grupo», con su tanda
  -- y ya_esperaban: lo decidió él, de una vez). Se comprueba lo mismo que en
  -- lo que entra solo, menos «llegó después de la regla» (es justo lo que ya
  -- esperaba), y además que lo que se registra es lo que dice la regla (su
  -- cuenta). Tampoco lleva motivo.
  v_esp := v_fuente = 'grupo' and coalesce(op->>'ya_esperaban', '') = 'true';
  if v_fuente = 'solo' or v_esp then
    select * into mem from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa and bm.solo and bm.accion = p_accion;
    if not (m.monto < 0 and c->>'clase' = 'comercio' and p_accion in ('gasto', 'personal') and v_libre and v_c6 = 'sin_ticket'
            and m.posible_duplicado_de is null and not (d ? 'proyecto_id')
            -- (cuarta vuelta) ni lo que sale hacia un prestamista (la cuota de un préstamo), ni lo que ya esperaba en la Bandeja
            -- cuando se puso la regla («que lo SIGUIENTE entre solo»; C-F31: salvo con el toque de Edgar)
            and fn_bandeja_prestamista(m.desc_norm) is null
            and (v_esp or mem.solo_desde is null or m.importado_el > mem.solo_desde)
            and (not v_esp or p_accion = 'personal' or d->>'cuenta' is not distinct from mem.datos->>'cuenta')
            and (p_accion = 'personal' or (select k.regla_obra from cuentas k where k.codigo = d->>'cuenta') is distinct from 'obligatoria')
            and coalesce((select g.solo and abs(m.monto) <= g.solo_tope from bandeja_config g where g.id = 1), false)
            and mem.clave is not null
            and fn_bandeja_memoria_vale(p_accion || '|' || coalesce(d->>'cuenta', ''), mem.sugerida, m.desc_norm)
            and not exists (select 1 from bandeja_hechos h where h.movimiento_id = m.id and h.deshecho_el is not null)) then
      return jsonb_build_object('hecho', false, 'movimiento_id', m.id,
                                'por_que', case when v_esp then 'Esto no cumple lo que me dijiste para que entre solo: contéstalo en su tarjeta.'
                                                else 'Esto no puede entrar solo: se te pregunta.' end);
    end if;
    v_motivo := null;
  end if;
  -- lo que una opción de c6 pide además del motivo (el capital y el interés de una cuota)
  if p_accion = 'banco' then
    foreach p in array fn_bandeja_opcion_pide(m.propuesta->'opciones'->((d->>'opcion')::int)) loop
      if p not in ('p_motivo', 'p_notas', 'p_partidas.motivo') and nullif(btrim(coalesce(d->'campos'->>p, '')), '') is null then
        return jsonb_build_object('hecho', false, 'movimiento_id', m.id,
                                  'campos', to_jsonb(fn_bandeja_opcion_pide(m.propuesta->'opciones'->((d->>'opcion')::int))),
                                  'por_que', 'Falta un dato que el banco pide para registrarlo.');
      end if;
    end loop;
  end if;
  -- (sexta vuelta) y el pago de una línea de crédito: cuánto fue de intereses (lo dice su estado de cuenta)
  if p_accion = 'prestamo' and d ? 'pide' then
    return jsonb_build_object('hecho', false, 'movimiento_id', m.id, 'campos', d->'pide',
                              'por_que', 'Falta decir cuánto de este pago fueron intereses (lo dice el estado de cuenta de la línea; si no '
                                         'hubo, pon 0).');
  end if;
  -- 0. LO QUE LA APP YA SABE DE ESE DEPÓSITO. Si el banco mismo nombra a un
  --    PRESTAMISTA, o dice que el dinero lo manda EL PROPIO EDGAR, la
  --    respuesta que lo trata como dinero de un cliente (el cobro de una
  --    factura, un anticipo, un ingreso, la devolución de una compra, o la
  --    opción de c6 que cobra) FRENA, venga de donde venga: de la lista, de
  --    lo que entendió la IA o de un botón del banco. Es el freno de ESTA
  --    capa (c6 no lo tiene en su puerta de cobrar), con su huella como los
  --    demás: Edgar lo lee y, si de verdad es eso, escribe por qué.
  --    (Cuarta vuelta) Y EL CARGO: si el banco mismo dice que ese dinero VA A un
  --    prestamista, es la cuota de un préstamo (una parte baja la deuda y otra
  --    son intereses): registrarlo como un gasto entero, como algo personal o
  --    como un pago por trabajo frena igual (antes entraba al primer toque:
  --    el capital entero quedaba como gasto y la deuda no bajaba). Y en el
  --    depósito de un prestamista también frenan «es dinero mío» y «es un
  --    traspaso»: el desembolso de un préstamo no es capital del dueño.
  if m.monto > 0 and not v_antes then
    v_cobra := p_accion in ('cobro', 'anticipo') or (p_accion = 'banco' and d->>'llamar' = 'fn_banco_cobrar');
    if v_cobra or p_accion in ('otro_ingreso', 'gasto', 'personal', 'aporte', 'traspaso') then
      pr := fn_bandeja_prestamista(m.desc_norm);
      v_txt := case when v_cobra then 'el pago de un cliente' when p_accion = 'otro_ingreso' then 'un ingreso del negocio'
                    when p_accion = 'aporte' then 'dinero tuyo' when p_accion = 'traspaso' then 'dinero entre tus cuentas'
                    else 'la devolución de una compra' end;
      if pr->>'por' = 'linea' then
        -- (sexta vuelta) lo que llega de una línea de crédito dada de alta
        v_propio := format('El banco dice que este dinero viene de tu línea de crédito de %s: es una deuda, no %s.', pr->>'prestamista', v_txt);
      elsif pr is not null then
        v_propio := format('El banco dice que este dinero lo deposita %s, un prestamista%s: es una deuda, no %s.', pr->>'prestamista',
                           case when (pr->>'conocido')::boolean then ' que ya tienes dado de alta' else '' end, v_txt);
      elsif v_c6 = 'aporte_edgar' and p_accion <> 'aporte' then
        v_propio := format('El banco dice que este dinero lo mandaste tú: es dinero tuyo a la empresa, no %s.', v_txt);
      end if;
    end if;
  elsif m.monto < 0 and not v_antes and p_accion in ('gasto', 'personal', 'contratista', 'cuadrilla') then
    pr := fn_bandeja_prestamista(m.desc_norm);
    if pr->>'por' = 'linea' then
      -- (sexta vuelta) lo que sale hacia una línea de crédito dada de alta es su pago
      v_propio := format('El banco dice que este dinero va a tu línea de crédito de %s: es un pago de la línea —lo que baja la deuda no es un '
                         'gasto, y sus intereses se dicen en su tarjeta—, no %s.', pr->>'prestamista',
                         case p_accion when 'gasto' then 'un gasto entero' when 'personal' then 'algo tuyo' else 'un pago por trabajo' end);
    elsif pr is not null then
      v_propio := format('El banco dice que este dinero va a %s, un prestamista%s: es la cuota de un préstamo —una parte baja la deuda y otra '
                         'son intereses—, no %s.%s', pr->>'prestamista',
                         case when (pr->>'conocido')::boolean then ' que ya tienes dado de alta' else '' end,
                         case p_accion when 'gasto' then 'un gasto entero' when 'personal' then 'algo tuyo' else 'un pago por trabajo' end,
                         case when (pr->>'conocido')::boolean then ''
                              -- (6b) ese prestamista ya tiene algo dado de alta: no es «un préstamo sin dar de alta»
                              when coalesce((pr->>'otra_forma')::boolean, false)
                                then format(' %s tiene %s, pero el banco escribe este cargo de otra forma: avisa a quien te lleva la app '
                                            'antes de contestarlo.', pr->>'prestamista', pr->>'tiene')
                              else ' Ese préstamo todavía no está dado de alta en la app: hay que darlo de alta una vez, con su contrato, y '
                                   'sus cuotas se reparten solas.' end);
    end if;
  end if;
  -- 1. LA PUERTA, SIN MOTIVO: de verdad; o ENSAYADA (se deshace siempre) si la respuesta es de las que c6 pide siempre por
  --    escrito, o si esta capa ya tiene un freno que enseñar (para leer de una vez lo que diga también c6)
  if p_accion in ('personal', 'aporte', 'otro_ingreso') then
    v_fr := fn_bandeja_ensayo(m.id);
  elsif v_propio is not null then
    begin
      perform fn_bandeja_puerta(m.id, p_accion, d, null);
      raise exception using errcode = 'MXB00', message = 'el ensayo se deshace siempre';
    exception
      when sqlstate 'MXB00' then
        v_fr := null;
      when others then
        if sqlstate !~ c_regla then
          raise;
        end if;
        v_fr := jsonb_build_object('codigo', sqlstate, 'mensaje', sqlerrm);
    end;
  else
    begin
      v_res := fn_bandeja_puerta(m.id, p_accion, d, null);
    exception when others then
      if sqlstate !~ c_regla then
        raise;
      end if;
      v_fr := jsonb_build_object('codigo', sqlstate, 'mensaje', sqlerrm);
    end;
  end if;
  -- 2. EL FRENO: lo que la puerta dijo sin motivo, y lo que esta capa sabe
  if v_fr is not null or v_propio is not null then
    -- (ya estaba en el libro y casa solo —su recibo, su cobro—: se casa de verdad y no hay nada que registrar)
    if v_fr->>'mensaje' ~ '^Este movimiento casa solo' then
      perform fn_banco_casar(m.id);
      select * into m from movimientos_banco where id = p_movimiento;
      if m.estado <> 'pendiente' then
        return jsonb_build_object('hecho', false, 'resuelto', true, 'movimiento_id', m.id, 'estado', m.estado,
                                  'por_que', 'Esto ya estaba en el libro: quedó casado con ello y no hay que registrarlo otra vez.');
      end if;
    end if;
    -- (cuarta vuelta) un cargo ya registrado cuyo recibo YA QUEDÓ CON OTRA COMPRA (de dos iguales, la otra dijo «es su recibo»): lo
    -- que la tarjeta ofrecía ya no es verdad. c6 lo mira otra vez (quita la marca) y la pantalla se pone al día
    if v_antes and (v_fr->>'mensaje' ~ 'ya casa con otro movimiento'
                    or v_fr->>'mensaje' ~ '^Ese cargo ya está clasificado y no tiene un ticket que haya llegado después') then
      begin
        perform fn_banco_casar(m.id);
      exception when others then
        null;
      end;
      return jsonb_build_object('hecho', false, 'cambio', true, 'movimiento_id', m.id, 'por_que', fn_bandeja_freno_llano(v_fr->>'mensaje', v_c6));
    end if;
    v_tok := md5(m.id::text || '|' || p_accion || '|' || coalesce(v_propio, '') || '|' || coalesce(v_fr->>'mensaje', ''));
    v_lev := v_fr is null or ((v_fr->>'codigo') in ('MX008', '22023') and (v_fr->>'mensaje') ~* '(dilo en |di por qué|dice por qué)');
    if v_lev and v_motivo is not null and op->>'visto' = v_tok and v_fuente <> 'solo' then
      -- Edgar leyó ESTE freno y escribió su porqué: la puerta, con su motivo
      v_mot := v_motivo;
      v_con := true;
    else
      pr := case when p_accion = 'prestamo' then fn_bandeja_prestamista(m.desc_norm) end;
      -- (la factura que c6 nombra, si nombra una: se dice cuál)
      v_fac := regexp_match(coalesce(v_fr->>'mensaje', ''), 'la factura #(\S+) \([^)]*\), abierta por ([0-9]+(?:\.[0-9]+)?)');
      v_hay := case when v_fac is not null
                    then format('Hay una factura por cobrar (la #%s, por %s), y el banco frena por si este depósito fuera un pago de ella.',
                                v_fac[1], fn_bandeja_usd(v_fac[2]::numeric))
                    else 'Hay facturas por cobrar, y el banco frena por si este depósito fuera el pago de una.' end;
      v_txt := case
        when v_fr is null then v_propio || case when m.monto < 0 then ' Si de verdad es otra cosa, escribe por qué.'
                                                else ' Si de verdad es eso, escribe por qué.' end
        when v_propio is not null then v_propio || ' Además: ' || fn_bandeja_freno_llano(v_fr->>'mensaje', v_c6)
        -- (la respuesta ES la que el banco mismo dice —un préstamo, dinero de Edgar— y c6 la frena por si fuera un cobro: el freno
        -- no manda a cobrar la factura)
        when p_accion = 'prestamo' and pr is not null and v_lev and (v_fr->>'mensaje') ~ c_expl
          then v_hay || case when pr->>'por' = 'linea'   -- (sexta vuelta: lo de una línea de crédito dada de alta)
                             then format(' Pero él mismo lo escribe como lo de tu línea de crédito de %s: si es dinero de la línea, confírmalo '
                                         'aquí abajo.', pr->>'prestamista')
                             else format(' Pero él mismo dice que lo deposita %s, un prestamista: si es el dinero del préstamo, confírmalo aquí '
                                         'abajo.', pr->>'prestamista') end
        when p_accion = 'aporte' and v_c6 = 'aporte_edgar' and v_lev and (v_fr->>'mensaje') ~ c_expl
          then v_hay || ' Pero él mismo dice que lo mandaste tú: si es dinero tuyo a la empresa, confírmalo aquí abajo.'
        else fn_bandeja_freno_llano(v_fr->>'mensaje', v_c6) end;
      return jsonb_strip_nulls(jsonb_build_object(
        'hecho', false, 'movimiento_id', m.id, 'codigo', coalesce(v_fr->>'codigo', 'MX008'),
        'pide_motivo', case when v_lev and v_fuente <> 'solo' then true end,
        'freno', case when v_lev and v_fuente <> 'solo' then v_tok end,
        'por_que', v_txt,
        -- (cuarta vuelta) propio: el freno es de ESTA capa (un prestamista, dinero de Edgar); flojo: c6 solo SUPONE un pago a
        -- cuenta de alguna factura mayor (en producción sale en casi todo depósito). Con eso fn_bandeja_aprobar sabe si la caja
        -- del porqué puede salir con la frase que Edgar ya dijo, o tiene que salir vacía
        'propio', case when v_propio is not null then true end,
        'flojo', case when v_propio is null and v_fr is not null and v_c6 = 'deposito_parcial' and (v_fr->>'mensaje') ~ c_expl
                           and v_fac is null and (v_fr->>'mensaje') !~ 'el cobro del' then true end,
        -- (el banco mismo nombra al prestamista: la respuesta al freno ya está dicha; Edgar la confirma o la cambia)
        'sugerido', case when v_lev and pr->>'por' = 'linea'
                         then format('Es dinero de la línea de crédito de %s (lo dice el banco), no el pago de un cliente', pr->>'prestamista')
                         when v_lev and pr is not null
                         then format('Es un préstamo de %s (lo dice el banco), no el pago de un cliente', pr->>'prestamista') end));
    end if;
  elsif p_accion in ('personal', 'aporte', 'otro_ingreso') then
    -- (c6 no tiene nada que decir de este movimiento: la línea que estas respuestas llevan siempre. La de esta capa, solo en «es
    -- mío» y si c6 no tenía otra explicación: un retiro del cajero, por ejemplo, lleva la línea de Edgar)
    v_mot := coalesce(v_motivo,
                      case when p_accion = 'personal' and v_libre and m.monto < 0
                           then format('Gasto personal de Edgar pagado desde la empresa (%s): %s', c->>'nombre',
                                       case when v_fuente = 'solo' then 'regla suya en la Bandeja (entró solo)'
                                            when v_esp then 'regla suya en la Bandeja (él la aplicó a lo que ya esperaba)'
                                            else 'lo dijo en la Bandeja' end) end);
    if v_mot is null then
      return jsonb_build_object('hecho', false, 'movimiento_id', m.id, 'pide_motivo', true,
               'por_que', case when p_accion = 'aporte'
                                 then 'Escribe en una línea de dónde salió ese dinero tuyo (queda escrito en el libro).'
                               when p_accion = 'otro_ingreso'
                                 then 'Escribe en una línea de qué es ese ingreso (queda escrito en el libro).'
                               when m.monto > 0
                                 then 'Escribe en una línea de qué era lo tuyo que te devolvieron (queda escrito en el libro).'
                               when c->>'clase' = 'cajero'
                                 then 'Es efectivo que salió del cajero. Si fue para ti, escribe en una línea para qué (queda escrito en el libro).'
                               else 'Para este movimiento el banco tenía otra explicación. Si de verdad es tuyo, escribe en una línea de qué '
                                    'fue (queda escrito en el libro).' end);
    end if;
    v_con := true;
  end if;
  if v_con then
    begin
      v_res := fn_bandeja_puerta(m.id, p_accion, d, v_mot);
    exception when others then
      if sqlstate !~ c_regla then
        raise;
      end if;
      return jsonb_build_object('hecho', false, 'movimiento_id', p_movimiento, 'codigo', sqlstate,
                                'por_que', fn_bandeja_freno_llano(sqlerrm, v_c6));
    end;
  end if;
  select * into m from movimientos_banco where id = p_movimiento;
  if m.estado = 'pendiente' then
    -- (quinta vuelta) LA PUERTA CORRIÓ Y EL MOVIMIENTO SIGUE ESPERANDO PORQUE ESO ES LO QUE ESA RESPUESTA HACE: «Es otro movimiento»
    -- (el posible duplicado que no lo es) no registra nada; deja dicho que los dos cuentan y c6 pasa a proponer lo normal. Antes la
    -- respuesta quedaba guardada, pero esta capa contestaba «No se registró: sigue en la Bandeja.» y la tarjeta seguía preguntando
    -- lo mismo, con los mismos dos botones (un segundo toque daba «Esa opción ya no está…»). Ahora lo dice (`anotado`) y la tarjeta
    -- se pone al día (`cambio`: la pantalla la lee otra vez)
    if p_accion = 'banco' and d->>'llamar' = 'fn_banco_duplicado' and m.duplicado::text is distinct from v_dup0 then
      return jsonb_build_object('hecho', false, 'movimiento_id', m.id, 'cambio', true, 'anotado', true,
                                'por_que', 'Anotado: es otro movimiento, distinto del que ya estaba, y los dos cuentan. Ahora dime qué es.');
    end if;
    -- la puerta no lo registró y lo dice (el pago a la cuadrilla que pide decidir algo); y si al llamarla cambió lo que el banco
    -- propone para ese movimiento, la tarjeta que se ve ya no vale (`cambio`)
    return jsonb_strip_nulls(jsonb_build_object(
      'hecho', false, 'movimiento_id', m.id, 'dicho', case when p_accion = 'cuadrilla' then true end,
      'cambio', case when p_accion = 'banco' and m.propuesta is distinct from v_prop0 then true end,
      'por_que', coalesce(v_res->>'por_que', v_res->>'nota', 'No se registró: sigue en la Bandeja.')));
  end if;
  -- UNA SOLA APP: si quedó casado con un cobro, lo que ese cobro deja dicho
  -- en Proyectos (la factura cobrada, o su abono, y «Cobrado» de la obra).
  -- Si no se puede, el cobro vale igual y se dice.
  if m.casado_clase = 'cobro' and coalesce(m.casado_ref, '') ~ '^[0-9a-fA-F-]{36}$' then
    v_cobro := m.casado_ref::uuid;
    -- (¿el cobro lo creó este registro, o ya estaba anotado y el depósito solo se casó con él? Deshacer anula solo el primero)
    v_nuevo := p_accion in ('cobro', 'anticipo') or (p_accion = 'banco' and d->>'llamar' = 'fn_banco_cobrar');
    begin
      v_marc := fn_bandeja_proyectos(v_cobro, m.fecha);
    exception when others then
      v_marc := '[]'::jsonb;
      v_nota := 'El cobro quedó registrado, pero no pude dejarlo dicho en Proyectos: marca allí la factura como cobrada.';
    end;
    -- la tarifa del procesador que este cobro confirma (o enseña): de facturas ENTERAS; de un pago a cuenta no se aprende nada
    if p_accion = 'cobro' and d ? 'comision' and c->>'clase' = 'procesador' and not coalesce((d->>'a_cuenta')::boolean, false) then
      begin
        v_tar := fn_bandeja_tarifa_aprender(c->>'proc', (select array_agg((a->>'monto')::numeric) from jsonb_array_elements(d->'facturas') a),
                                            (d->>'comision')::numeric);
      exception when others then
        v_tar := null;
      end;
    end if;
  end if;
  select a.numero into v_num from asientos a where a.id = m.asiento_id;
  perform set_config('mx_bandeja.escribe', 'bandeja_hechos', true);
  -- lo que este registro sustituye (el recibo que llegó después): lo anterior de ese movimiento queda deshecho, con su porqué
  update bandeja_hechos
     set deshecho_el = now(), deshecho_por = v_quien, deshecho_motivo = 'Llegó su recibo: lo registrado se cambió por él'
   where movimiento_id = m.id and deshecho_el is null and asiento_id is distinct from m.asiento_id;
  if not (v_antes and m.asiento_id is not distinct from v_as0) then
    insert into bandeja_hechos (id, movimiento_id, accion, datos, texto, fuente, solo, memoria_clave, dimelo_id, monto, asiento_id, corrio, por, tanda)
    values (v_hecho, m.id, p_accion,
            d || jsonb_strip_nulls(jsonb_build_object('marcadas', nullif(v_marc, '[]'::jsonb), 'cobro', v_cobro,
                                                      'cobro_nuevo', case when v_cobro is not null then v_nuevo end,
                                                      'motivo', case when v_con and (v_fr is not null or v_propio is not null) then v_mot end,
                                                      'tarifa', case when v_tar is not null then v_tar - 'veces' - 'origen' end,
                                                      -- (C-F31) entró con su regla, aplicada por Edgar a lo que ya esperaba
                                                      'ya_esperaban', case when v_esp then true end)),
            v->>'texto', v_fuente, v_fuente = 'solo', c->>'clave',
            case when coalesce(op->>'dimelo_id', '') ~ '^[0-9a-fA-F-]{36}$' then (op->>'dimelo_id')::uuid end,
            m.monto, m.asiento_id, v_corrio, v_quien, v_tanda);
  else
    v_hecho := null;
  end if;
  perform set_config('mx_bandeja.escribe', '', true);
  -- lo recordado: se guarda si Edgar lo pidió, y se cuenta si ya estaba
  if coalesce((op->>'recordar')::boolean, false) and not v_antes then
    v_mem := fn_bandeja_recordar(m.id, p_accion, d, case when op ? 'solo' then (op->>'solo')::boolean end, v_fuente);
  end if;
  if c ? 'clave' then
    perform set_config('mx_bandeja.escribe', 'bandeja_memoria', true);
    update bandeja_memoria set veces = veces + 1, ultima_vez = now() where clave = c->>'clave' and activa and accion = p_accion;
    perform set_config('mx_bandeja.escribe', '', true);
  end if;
  -- lo de la IA de c8 que este registro deja abierto: lo cierra la pantalla
  -- por la función de borde, o la tarea por la puerta de c8. Y, de ellas, las
  -- que proponían LO MISMO que se acaba de registrar (una sola línea, a esta
  -- cuenta): c8 solo sabe cerrar una pendiente «rechazándola», pero su nota
  -- no tiene por qué decir que Edgar contestó otra cosa
  select jsonb_agg(q.id order by q.creado_el),
         jsonb_agg(q.id order by q.creado_el)
           filter (where d->>'cuenta' is not null and p_accion in ('gasto', 'personal', 'contratista')
                         and case when jsonb_typeof(q.propuesta->'lineas') = 'array' then jsonb_array_length(q.propuesta->'lineas') end = 1
                         and q.propuesta->'lineas'->0->>'cuenta' = d->>'cuenta')
    into v_ia, v_ia_ig
    from contador_propuestas q where q.movimiento_id = m.id and q.estado = 'pendiente';
  -- (cuarta vuelta) «ES SU RECIBO» EN UNO DE DOS CARGOS IGUALES: el recibo ya quedó con este, y el otro seguía arriba diciendo
  -- «llegó su recibo… el gasto está dos veces» (ya no era verdad), con dos botones que fallaban, hasta la siguiente pasada de la
  -- rutina. Ahora c6 mira los demás aquí mismo: el que ya no tiene un recibo libre deja de esperar
  if v_antes then
    begin
      perform fn_bandeja_recibos(jsonb_build_object('ms', 700));
    exception when others then
      null;   -- lo dirá la siguiente pasada de la rutina
    end;
  end if;
  return jsonb_strip_nulls(jsonb_build_object(
    'hecho', true, 'hecho_id', v_hecho, 'movimiento_id', m.id, 'estado', m.estado, 'asiento_id', m.asiento_id, 'asiento', v_num,
    'texto', v->>'texto', 'monto', m.monto,
    'facturas_cobradas', (select nullif(jsonb_agg(jsonb_build_object('id', y->'id', 'num', y->'num')), '[]'::jsonb)
                            from jsonb_array_elements(v_marc) y where y->>'que' = 'cobrada'),
    'cobrado_proyectos', (select nullif(sum((y->>'sumado')::numeric), 0) from jsonb_array_elements(v_marc) y),
    'recordado', v_mem, 'propuestas_ia', v_ia, 'propuestas_ia_iguales', v_ia_ig, 'nota', v_nota));
end $$;
revoke execute on function public.fn_bandeja_hacer(uuid, text, jsonb, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_hacer(uuid, text, jsonb, jsonb) to authenticated;
comment on function public.fn_bandeja_hacer(uuid, text, jsonb, jsonb) is 'c17: «Así es»: valida una acción de la lista cerrada y la registra por la puerta de c6 (o de c10) que corresponde, SIEMPRE primero sin motivo: si la puerta frena (o esta capa: un depósito que el banco dice de un prestamista o del propio Edgar no entra como dinero de un cliente), devuelve lo que dijo (en llano) y la huella de ese freno, y un motivo solo lo levanta con ella. Devuelve {hecho: true, …} o {hecho: false, por_que, pide_motivo, freno, pide_obra, campos}; nada queda a medias. Deja el rastro en bandeja_hechos y, al cobrar, lo deja dicho en Proyectos.';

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
  -- (C-F31) la regla de un comercio, aplicada con el toque de Edgar a lo que ya esperaba
  v_esp   boolean := jsonb_typeof(p) = 'object' and coalesce(p->>'ya_esperaban', '') = 'true';
  v_clave text;
  v_tanda uuid;
  v_max   int;
  v_tf    date;
  v_tid   uuid;
  v_uf    date;
  v_uid   uuid;
  v_por   text;
  v_qued  jsonb := '[]'::jsonb;
  v_ia_ig jsonb := '[]'::jsonb;
  v_monto numeric := 0;
begin
  v_quien := fn_bandeja_quien();
  if v_esp then
    -- (C-F31) LA REGLA QUE SE APLICA: una «que entre solo» que Edgar puso (activa, de un comercio, de algo personal o de un gasto
    -- que no va a una obra ni a un prestamista), con lo de «entra solo» encendido. Si no, nada se toca
    v_clave := nullif(btrim(coalesce(p->>'clave', '')), '');
    if v_clave is null or left(v_clave, 2) <> 'C:' then
      raise exception using errcode = '22023', message = 'Falta qué regla aplicar (la de un comercio).';
    end if;
    select * into mem from bandeja_memoria bm where bm.clave = v_clave and bm.activa;
    if not found then
      raise exception using errcode = '22023', message = 'Eso no está entre lo que la Bandeja recuerda.';
    end if;
    if not (mem.solo and mem.clase = 'comercio' and mem.accion in ('gasto', 'personal')) then
      raise exception using errcode = 'MX008',
        message = format('Lo de %s no está marcado «que lo siguiente entre solo»: lo que espera de ahí se contesta en su grupo, con «Así es».',
                         mem.nombre);
    end if;
    if mem.datos ? 'obra' or (mem.accion = 'gasto' and (select k.regla_obra from cuentas k where k.codigo = mem.datos->>'cuenta') = 'obligatoria') then
      raise exception using errcode = 'MX008',
        message = 'Lo que va a una obra no entra así: a qué obra fue cada compra no lo sabe una regla. Contéstalo en su grupo, con la obra.';
    end if;
    if fn_bandeja_prestamista(mem.nombre) is not null then
      raise exception using errcode = 'MX008',
        message = 'Lo que se le paga a un prestamista es la cuota de un préstamo (una parte baja la deuda y otra son intereses): no entra así, se contesta uno a uno.';
    end if;
    select * into cfg from bandeja_config where id = 1;
    if not coalesce(cfg.solo, false) then
      raise exception using errcode = 'MX008',
        message = 'Lo de «entra solo» está apagado (en «Lo que recuerdo»): enciéndelo para aplicar lo que me dijiste, o contesta cada grupo con «Así es».';
    end if;
    -- (la misma decisión aunque corte por reloj: una sola tanda; y desde el último que miró la llamada anterior)
    v_tanda := case when coalesce(p->>'tanda', '') ~ '^[0-9a-fA-F-]{36}$' then (p->>'tanda')::uuid else gen_random_uuid() end;
    v_max := case when coalesce(p->>'max', '') ~ '^[0-9]{1,5}$' and (p->>'max')::int > 0 then (p->>'max')::int end;
    if jsonb_typeof(p->'tras') = 'object' and coalesce(p->'tras'->>'f', '') ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
       and coalesce(p->'tras'->>'id', '') ~ '^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$' then
      v_tf := (p->'tras'->>'f')::date;
      v_tid := (p->'tras'->>'id')::uuid;
    end if;
    v_fin := clock_timestamp() + make_interval(secs => least(greatest(coalesce(fn_bandeja_num(p->>'ms'), 3000), 50), 6000) / 1000.0);
  else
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
  end if;
  for m in select mb.* from movimientos_banco mb
            where mb.estado = 'pendiente' and mb.monto < 0
              -- (lo que la pasada de siempre deja fuera antes de mirar nada; al aplicar una regla a lo que esperaba se mira abajo,
              -- cargo por cargo, para decir por qué se queda)
              and (v_esp or (abs(mb.monto) <= cfg.solo_tope
                             -- (cuarta vuelta: solo «sin ticket». «dudosa» no es hoy un motivo de c6; si lo fuera, no es para entrar solo)
                             and coalesce(mb.propuesta->>'motivo', '') = 'sin_ticket'
                             and mb.posible_duplicado_de is null
                             and not exists (select 1 from bandeja_hechos h where h.movimiento_id = mb.id and h.deshecho_el is not null)))
              -- (C-F31: lo que una llamada anterior de la misma tanda ya miró no se mira otra vez)
              and (v_tf is null or (mb.fecha, mb.id) > (v_tf, v_tid))
            order by mb.fecha, mb.id loop
    c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
    continue when c->>'clase' <> 'comercio' or not (c ? 'clave');
    if v_esp then
      -- (C-F31) solo los de ESA clave, y lo que la pasada de siempre filtra antes de mirar, aquí dice por qué se queda
      continue when c->>'clave' is distinct from v_clave;
      v_por := case when m.posible_duplicado_de is not null then 'duplicado'
                    when exists (select 1 from bandeja_hechos h where h.movimiento_id = m.id and h.deshecho_el is not null) then 'deshecho'
                    when coalesce(m.propuesta->>'motivo', 'sin_propuesta') = 'sin_propuesta' then 'sin_mirar'
                    when m.propuesta->>'motivo' <> 'sin_ticket' then 'otra'
                    when abs(m.monto) > cfg.solo_tope then 'tope' end;
    else
      select * into mem from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa and bm.solo and bm.accion in ('gasto', 'personal');
      continue when not found;
      -- (cuarta vuelta) «QUE LO SIGUIENTE ENTRE SOLO» es lo que el banco trajo DESPUÉS de poner la regla: lo que ya esperaba en la
      -- Bandeja se propone con lo recordado, no entra solo (antes entraba en la siguiente pasada, sin su «Así es»). Lo que ya
      -- esperaba entra solo con el toque de Edgar (C-F31: ya_esperaban)
      continue when mem.solo_desde is not null and m.importado_el <= mem.solo_desde;
      v_por := null;
    end if;
    -- (lo mismo en las dos: ni lo que sale hacia un prestamista —es la cuota de un préstamo—; ni lo que va a una obra —se
    -- propone—; ni lo que el banco describe distinto de cuando se puso la regla —el permiso de una ciudad cuya regla es de la luz—)
    v_por := coalesce(v_por,
               case when fn_bandeja_prestamista(m.desc_norm) is not null then 'prestamista'
                    when mem.datos ? 'obra'
                         or (mem.accion = 'gasto' and (select k.regla_obra from cuentas k where k.codigo = mem.datos->>'cuenta') = 'obligatoria')
                      then 'obra'
                    when not fn_bandeja_memoria_vale(mem.accion || '|' || coalesce(mem.datos->>'cuenta', case when mem.accion = 'personal' then '3200' else '' end),
                                                     mem.sugerida, m.desc_norm)
                      then 'describe' end);
    if v_por is not null then
      if v_esp then
        v_qued := v_qued || jsonb_build_object('movimiento_id', m.id, 'por', v_por, 'por_que', case v_por
                    when 'duplicado' then 'Se parece a otro movimiento: dime primero si es el mismo.'
                    when 'deshecho' then 'Ya lo deshiciste una vez: contéstalo en su tarjeta.'
                    when 'sin_mirar' then 'El banco todavía no lo ha mirado: toca «Casar otra vez» y vuelve a aplicarla.'
                    when 'otra' then 'Para este el banco tiene otra explicación (su recibo, un traspaso…): míralo en su tarjeta.'
                    when 'tope' then format('Pasa de %s, lo más que entra solo: contéstalo en su tarjeta.', fn_bandeja_usd(cfg.solo_tope))
                    when 'prestamista' then 'El banco dice que va a un prestamista: es la cuota de un préstamo, no un gasto entero.'
                    when 'obra' then 'Va a una obra, y a cuál fue no lo sabe una regla.'
                    else 'El banco lo describe distinto de cuando me lo dijiste: puede ser otra cosa. Míralo en su tarjeta.' end);
        v_uf := m.fecha;
        v_uid := m.id;
      end if;
      continue;
    end if;
    if v_k > 0 and (clock_timestamp() > v_fin or (v_max is not null and v_k >= v_max)) then
      v_comp := false;
      exit;
    end if;
    v_k := v_k + 1;
    r := fn_bandeja_hacer(m.id, mem.accion, mem.datos - 'obra',
                          case when v_esp then jsonb_build_object('fuente', 'grupo', 'tanda', v_tanda, 'ya_esperaban', true,
                                                                  'corrio', coalesce(p->>'corrio', 'pantalla'))
                               else jsonb_build_object('fuente', 'solo', 'corrio', coalesce(p->>'corrio', 'pantalla')) end);
    if v_esp then
      v_uf := m.fecha;
      v_uid := m.id;
    end if;
    if coalesce((r->>'hecho')::boolean, false) then
      v_reg := v_reg || jsonb_build_object('hecho_id', r->>'hecho_id', 'movimiento_id', m.id, 'fecha', m.fecha, 'monto', m.monto,
                                           'descripcion', m.descripcion, 'texto', r->>'texto');
      v_ia := v_ia || coalesce(r->'propuestas_ia', '[]'::jsonb);
      v_ia_ig := v_ia_ig || coalesce(r->'propuestas_ia_iguales', '[]'::jsonb);
      v_monto := v_monto + m.monto;
    else
      v_no := v_no + 1;
      if v_esp then
        -- (la puerta del banco, hoy y sin motivo, lo frena: se queda, con lo que dijo en llano; su porqué se escribe en su tarjeta)
        v_qued := v_qued || jsonb_strip_nulls(jsonb_build_object('movimiento_id', m.id, 'por', 'puerta',
                    'por_que', coalesce(nullif(r->>'por_que', ''), 'No se registró: sigue en la Bandeja.'), 'pide_motivo', r->'pide_motivo'));
      end if;
    end if;
  end loop;
  if v_esp then
    return jsonb_strip_nulls(jsonb_build_object(
      'clave', v_clave, 'nombre', mem.nombre, 'tanda', v_tanda, 'encendido', true, 'registrados', v_reg, 'hechos', jsonb_array_length(v_reg),
      'monto', v_monto, 'quedan', v_qued, 'no', v_no, 'completo', v_comp,
      'sigue', case when not v_comp then jsonb_build_object('f', v_uf, 'id', v_uid) end,
      'propuestas_ia', nullif(v_ia, '[]'::jsonb), 'propuestas_ia_iguales', nullif(v_ia_ig, '[]'::jsonb)));
  end if;
  return jsonb_strip_nulls(jsonb_build_object('encendido', true, 'registrados', v_reg, 'esperan', 0, 'no', v_no, 'completo', v_comp,
                                              'propuestas_ia', nullif(v_ia, '[]'::jsonb), 'recibos', v_rec, 'cobradas', v_cob));
end $$;
revoke execute on function public.fn_bandeja_solo(jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_solo(jsonb) to authenticated;
comment on function public.fn_bandeja_solo(jsonb) is 'c17: LA RUTINA QUE REGISTRA SOLA (una regla de Edgar, no la IA): primero mira si llegó el recibo de algún cargo que ya estaba registrado (no cambia ninguno: esperan arriba la respuesta de Edgar) y deja dicho en Proyectos lo que el libro ya cobró entero sin pasar por una tarjeta (fn_bandeja_cobradas: un pago en línea); después, los cargos de un comercio con regla «que entre solo» de algo personal o de un gasto que no lleva obra, descritos por el banco como cuando se puso la regla, hasta el tope, que c6 da por «sin ticket», sin sospecha de duplicado, nunca deshechos, y que la puerta de c6 hoy no frena. Nunca un depósito, un Zelle, un cheque, el cajero, la nómina, un traspaso ni un costo de obra. Corta por reloj (3 s de fábrica). (C-F31) Con {clave, ya_esperaban: true}, el toque de Edgar en una regla «que entre solo»: lo mismo, para TODOS los cargos pendientes de esa clave, también lo que ya esperaba cuando se puso la regla; cada uno como una decisión suya de grupo (una tanda, que se deshace entera); lo que no entra dice por qué (quedan); corta por reloj y dice «sigue» (desde dónde: tras).';

-- ---------------------------------------------------------------------
-- 3 · LO QUE SE COMPRUEBA EN LA BASE (solo lee). Si algo no sale como se
--     espera, para con MX000 y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
do $$
declare
  v_filas text[] := '{}';
  v_ya    boolean := current_setting('mx_ae.ya', true) = 'ya';
  v_x     text;
  v_h     text;
  v_mal   text := '';
  v_l     jsonb;
  v_r     int;
  v_k     int;
  v_e     int;
  v_p     int;
  v_top   text;
  v_on    boolean;
  c_hoy constant text[][] := array[
    array['fn_bandeja_version()', 'b1901aface983a580e771ac53afdb9e2'],
    array['fn_bandeja_hacer(uuid,text,jsonb,jsonb)', 'a9ecc2ae84a12f98779028ee73b0c0e7'],
    array['fn_bandeja_solo(jsonb)', 'a5ecd41148cb99e7dadd1cbd7f3418f7']];
begin
  if public.fn_bandeja_version() is distinct from 2026121402 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic NO se aplicó, no se tocó nada: la marca de la Bandeja quedó en %s, y es 2026121402.',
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
      message = format('El arreglo del 14-dic NO se aplicó, no se tocó nada: no quedó como debe (%s). Pega el archivo entero, sin cortar, y '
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
          or (p.proname in ('fn_bandeja_version', 'fn_bandeja_hacer', 'fn_bandeja_solo')
              and not has_function_privilege('authenticated', p.oid, 'execute')));
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic NO se aplicó, no se tocó nada: los permisos no quedaron como deben (%s).', left(v_x, 400));
  end if;
  v_filas := v_filas || case when v_ya
    then 'ok: ya tenía este arreglo (la Bandeja de la marca 2026121402): no cambió nada, y se comprobó otra vez'
    else 'ok: la marca de la Bandeja es 2026121402' end::text;
  -- LA BANDEJA SE LEE como siempre (una lectura corta: las primeras tarjetas, sin registrar nada)
  v_l := public.fn_bandeja_leer('{"max": 3, "ms": 1500}');
  if v_l is null or (v_l->>'version')::bigint is distinct from 2026121402 or jsonb_typeof(v_l->'tarjetas') is distinct from 'object' then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 14-dic NO se aplicó, no se tocó nada: la Bandeja no se pudo leer después de pegarlo. Avisa.';
  end if;
  v_filas := v_filas || format('ok: la Bandeja se lee como siempre (%s movimientos esperando)', (select count(*) from jsonb_object_keys(v_l->'tarjetas')))::text;
  -- LO QUE ARREGLA, sin registrar nada: tus reglas «que entre solo» y los cargos de cada una que esperan en la Bandeja; de ellos,
  -- cuántos pasan hoy los controles que se miran antes de la puerta del banco (la puerta los mira uno a uno al tocar el botón)
  select coalesce(g.solo, false) into v_on from public.bandeja_config g where g.id = 1;
  with r as (select bm.* from public.bandeja_memoria bm
              where bm.activa and bm.solo and bm.clase = 'comercio' and bm.accion in ('gasto', 'personal') and not (bm.datos ? 'obra')
                and (bm.accion = 'personal' or (select k.regla_obra from public.cuentas k where k.codigo = bm.datos->>'cuenta') is distinct from 'obligatoria')
                and public.fn_bandeja_prestamista(bm.nombre) is null),
       p as (select mb.*, public.fn_bandeja_contraparte(mb.desc_norm, mb.memo, mb.monto, mb.tipo_banco, mb.cheque)->>'clave' as clave
               from public.movimientos_banco mb where mb.estado = 'pendiente' and mb.monto < 0),
       x as (select r.clave, r.nombre, count(p.id) as n,
                    count(p.id) filter (where p.posible_duplicado_de is null
                                          and not exists (select 1 from public.bandeja_hechos h where h.movimiento_id = p.id and h.deshecho_el is not null)
                                          and coalesce(p.propuesta->>'motivo', '') = 'sin_ticket'
                                          and abs(p.monto) <= (select g.solo_tope from public.bandeja_config g where g.id = 1)
                                          and public.fn_bandeja_prestamista(p.desc_norm) is null
                                          and public.fn_bandeja_memoria_vale(r.accion || '|' || coalesce(r.datos->>'cuenta', case when r.accion = 'personal' then '3200' else '' end),
                                                                             r.sugerida, p.desc_norm)) as pasan
               from r left join p on p.clave = r.clave
              group by r.clave, r.nombre)
  select count(*), count(*) filter (where x.n > 0), coalesce(sum(x.n), 0), coalesce(sum(x.pasan), 0),
         string_agg(format('%s %s', x.nombre, x.n), ', ' order by x.n desc, x.nombre) filter (where x.n > 0)
    into v_r, v_k, v_e, v_p, v_top
    from x;
  v_filas := v_filas || (case when v_ya then 'ok: ya tenía «aplicar a los que esperan»: ' else 'ok: ' end
    || case when v_r = 0
            then 'hoy no tienes reglas «que entre solo» que se puedan aplicar así: el botón «Aplicar a los que esperan» saldrá en la que marques, si tiene cargos esperando'
            when v_e = 0
            then format('tienes %s %s «que entre solo», y ningún cargo suyo espera en la Bandeja: no cambia lo que ves', v_r,
                        case when v_r = 1 then 'regla' else 'reglas' end)
            else format('tienes %s %s «que entre solo»; con %s de ellas esperan %s cargos en la Bandeja (%s). A simple vista %s pasan los controles (la puerta del banco los mira uno a uno al tocar el botón), y los demás se quedarán diciendo por qué. En «Lo que recuerdo», cada una tendrá su «Aplicar a los que esperan»: nada entra hasta que lo toques%s',
                        v_r, case when v_r = 1 then 'regla' else 'reglas' end, v_k, v_e, left(v_top, 300), v_p,
                        case when not v_on then '. OJO: lo de «entra solo» está apagado; enciéndelo en «Lo que recuerdo» para poder aplicarlas' else '' end) end)::text;
  -- nada de lo guardado cambió
  execute current_setting('mx_ae.foto_sql') into v_x;
  if current_setting('mx_ae.foto', true) is distinct from v_x then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 14-dic NO se aplicó, no se tocó nada: algo de lo guardado cambió mientras se pegaba (un movimiento, un '
                'asiento, lo que recuerdas). Pégalo otra vez con la app cerrada.';
  end if;
  v_filas := v_filas || 'ok: nada de lo guardado cambió al pegar: los movimientos del banco, los asientos, lo ya contestado, lo que recuerdas y las propuestas de la IA siguen como estaban'::text;
  -- los cuadres de la Bandeja: los mismos que antes de pegar (si alguno ya estaba en rojo, no es de este arreglo)
  select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') into v_x
    from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok;
  if v_x is distinct from current_setting('mx_ae.cuadres', true) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic NO se aplicó, no se tocó nada: algún cuadre de la Bandeja cambió al pegarlo (antes en rojo: %s; '
                       'después: %s).', coalesce(nullif(current_setting('mx_ae.cuadres', true), ''), 'ninguno'), coalesce(nullif(v_x, ''), 'ninguno'));
  end if;
  v_filas := v_filas || case when v_x = '' then 'ok: los cuadres de la Bandeja, en verde'
    else 'ok: los cuadres de la Bandeja están igual que antes de pegar. OJO, no es de este arreglo y ya estaba así: en rojo, ' || v_x end::text;
  v_filas := v_filas || 'ok: listo. Falta publicar la app (para que salga el botón «Aplicar a los que esperan», con su confirmación y lo que dice al terminar). No hay que desplegar ninguna función ni tocar «Casar otra vez»'::text;
  perform set_config('mx_ae.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_ae.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
