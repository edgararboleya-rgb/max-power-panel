-- =====================================================================
-- Arreglo del 14-dic-2026 (integración de la semana: C-F33 y C-F36 en la
-- Bandeja): LO QUE EL BANCO YA SABE DE UN DEPÓSITO, EN LA TARJETA. Para la
-- base que ya tiene pegado el arreglo del tope de la obra (la Bandeja de la
-- marca 2026121403: docs/conta/arreglos/2026-12-14-tope-obra.sql). Va el
-- último del lote del 14-dic, después de los del banco (el del pago en
-- línea de QuickBooks, 2026-12-14-pago-en-linea.sql, deja el banco en la
-- marca 2026121406, que es la que trae lo que esta Bandeja usa). Se pega
-- ENTERO en el SQL Editor y se ejecuta (Run) de una vez. Pegarlo dos veces
-- no cambia nada (la segunda dice «ya tenía»).
--
-- POR QUÉ. El banco ya sabe dos cosas de un depósito que la tarjeta de la
-- Bandeja no usaba:
--   · QUIÉN PAGA POR UN CLIENTE: si dijiste que una empresa paga por un
--     cliente, el banco pone primero lo de ese cliente por el monto exacto.
--     Pero si otra factura abierta tenía el mismo monto, la tarjeta no te
--     recomendaba nada.
--   · EL PAGO EN LÍNEA DE QUICKBOOKS: el banco encuentra la factura que
--     QuickBooks marcó pagada por ese monto. Pero la tarjeta lo trataba como
--     el depósito de un procesador de tarjetas («lo que tus clientes
--     pagaron con tarjeta, con la comisión ya descontada»), que no es: el
--     pago llega entero y la comisión, aparte.
--
-- QUÉ HACE: lo mismo que deja la c17-bandeja.sql de hoy (marca 2026121404),
-- sin volver a pegarla entera.
--   · Si dijiste que un pagador paga por un cliente y el banco puso primero
--     lo de ese cliente por el monto exacto, la tarjeta te lo recomienda
--     («Me dijiste que «…» paga por …: es lo suyo por este monto exacto»),
--     aunque otra factura tenga el mismo monto. Si hay dos cosas suyas por
--     ese monto, o un cobro ya anotado de otro por ese mismo monto, te
--     pregunta, como antes.
--   · En un pago en línea de QuickBooks: la factura que QuickBooks marcó
--     pagada por ese monto (o dos o tres que juntas lo suman), te la
--     recomienda con su número y su día; si son varias del mismo monto, te
--     pregunta cuál, con un botón por factura; si no hay ninguna, te dice
--     que lo mires en QuickBooks; si ya anotaste ese cobro, te propone
--     casarlo. Si un cobro anotado de otro monto sigue sin su depósito, te
--     pide una nota.
--   · Lo que deshagas de un depósito así no te lo vuelve a proponer.
--   · NADA SE REGISTRA SOLO: son recomendaciones con su «Así es».
--
-- LO QUE NO TOCA: el libro (al pegarlo no se registra nada), ningún
-- movimiento del banco, lo que recuerdas, lo ya contestado, ninguna tabla
-- ni permiso. Cambia dos funciones de la Bandeja (la recomendación y lo
-- que dice cuando el banco frena) y la marca pasa a 2026121404.
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera; si no, para con
-- MX000, no toca nada y dice qué pegar antes. AL FINAL enseña filas «ok:»;
-- si algo no sale como se espera, para con MX000 y no queda nada hecho.
--
-- DESPUÉS: publicar la app (js/conta.js: la caja de quién paga dice que lo
-- suyo ya va arriba). «Casar otra vez» lo piden ya los arreglos del banco:
-- con ese toque, los depósitos que esperan traen lo nuevo del banco y esta
-- Bandeja lo usa.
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
  -- función (con sus argumentos), su huella en la Bandeja de la marca 2026121403 (la del arreglo del tope de la obra) y la de hoy
  c_esperado constant text[][] := array[
    array['fn_bandeja_version()', '8d2ca49752df71f6ae8e185c07e0f901', '5f521f6543d23c892a01f26d7658e61b'],
    array['fn_bandeja_hacer(uuid,text,jsonb,jsonb)', 'ee51866c1c862cc4897c8908122a3043', '65a48b25398a6fbc3c14af70fe51e9a1'],
    array['fn_bandeja_recomendar(uuid,jsonb)', '106c692adc84873cd478852fb66096cf', 'bb25e097d9a3b6c6365127862be10193']];
begin
  if to_regprocedure('public.fn_bandeja_version()') is null or to_regprocedure('public.fn_bandeja_leer(jsonb)') is null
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
  if v_ver is distinct from 2026121403 and v_ver is distinct from 2026121404 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic («lo que el banco ya sabe de un depósito, en la tarjeta») NO se aplicó, no se tocó nada: es '
                       'para la Bandeja de la marca 2026121403, y esta base tiene la de la %s. %s', v_ver,
                       case when v_ver > 2026121404 then 'Esa Bandeja ya trae este arreglo: no hace falta pegarlo.'
                            when v_ver < 2026121403
                            then 'Falta pegar antes los arreglos de la Bandeja del 14-dic, en este orden: 2026-12-14-obra-del-dia.sql, '
                                 '2026-12-14-aplicar-esperan.sql y 2026-12-14-tope-obra.sql (los que falten). Este va después.'
                            else 'Avisa antes de seguir.' end);
  end if;
  -- (lo que las funciones de hoy llaman, y las columnas que leen)
  foreach v_x in array array['fn_banco_clasificar', 'fn_banco_casar', 'fn_banco_cobrar', 'fn_bandeja_cobro_de', 'fn_bandeja_contraparte',
                             'fn_bandeja_dia', 'fn_bandeja_elige', 'fn_bandeja_exigir_dueno', 'fn_bandeja_facturas', 'fn_bandeja_freno_llano',
                             'fn_bandeja_grande', 'fn_bandeja_memoria_vale', 'fn_bandeja_num', 'fn_bandeja_obra_cabe', 'fn_bandeja_obra_del_dia',
                             'fn_bandeja_obra_dia_no', 'fn_bandeja_opcion_cero', 'fn_bandeja_opcion_huella', 'fn_bandeja_opcion_pide',
                             'fn_bandeja_opcion_texto', 'fn_bandeja_prestamista', 'fn_bandeja_puerta', 'fn_bandeja_quien', 'fn_bandeja_sugerida',
                             'fn_bandeja_tarifa', 'fn_bandeja_tarifa_aprender', 'fn_bandeja_usd', 'fn_bandeja_validar', 'fn_bandeja_cuenta_prov',
                             'fn_desde_editor', 'es_dueno'] loop
    if not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = v_x) then
      v_f := v_f || case when v_f = '' then '' else ', ' end || v_x;
    end if;
  end loop;
  select v_f || case when v_f <> '' and count(*) > 0 then ', ' else '' end || coalesce(string_agg(x.t || '.' || x.c, ', '), '') into v_f
    from (values ('movimientos_banco', 'propuesta'), ('bandeja_hechos', 'tanda'), ('bandeja_hechos', 'deshecho_el'), ('cuentas', 'regla_obra'))
         as x(t, c)
   where not exists (select 1 from information_schema.columns k where k.table_schema = 'public' and k.table_name = x.t and k.column_name = x.c);
  if v_f <> '' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic NO se aplicó, no se tocó nada: a esta base le falta algo de lo que da por hecho (%s). '
                       'Falta pegar antes el lote del 9-dic y los arreglos de la Bandeja del 14-dic; si ya están pegados, avisa.', v_f);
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
      v_mal := v_mal || format('%s%s no es la de la marca 2026121403 ni la de hoy (su huella es %s)',
                               case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1], v_h);
    end if;
  end loop;
  if v_mal <> '' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic NO se aplicó, no se tocó nada: %s. Alguien las cambió, y este arreglo las pisaría. Avisa '
                       'antes de seguir; si el cambio es bueno, se pega la c17-bandeja.sql de hoy, entera.', v_mal);
  end if;
  -- (la marca dice lo mismo que las funciones de la Bandeja; y no quedó a medias)
  if (v_ver = 2026121404 and v_vie > 0) or (v_ver = 2026121403 and v_nue > 0) then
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
  perform set_config('mx_bc.ya', case when v_ver = 2026121404 then 'ya' else 'antes' end, true);
  -- la foto de lo guardado, para comprobar al final que nada cambió; y los cuadres de antes
  perform set_config('mx_bc.foto_sql', $q$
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
  execute current_setting('mx_bc.foto_sql') into v_x;
  perform set_config('mx_bc.foto', v_x, true);
  perform set_config('mx_bc.cuadres',
    (select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok), true);
end $$;

-- ---------------------------------------------------------------------
-- 2 · LA BANDEJA NUEVA: lo de la c17-bandeja.sql de hoy, tal cual: la
--     marca; lo que la Bandeja registra (lo que dice cuando el banco frena
--     un pago en línea de QuickBooks); y la recomendación (quién paga por
--     un cliente y el pago en línea de QuickBooks).
-- ---------------------------------------------------------------------
create or replace function public.fn_bandeja_version() returns bigint
language sql immutable
set search_path = public, pg_temp
as $$ select 2026121404::bigint $$;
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
  v_c6f    text;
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
  -- (14-dic, integración, C-F36) lo que dice un freno del banco de un PAGO EN LÍNEA DE QUICKBOOKS que una factura (o una suma)
  -- explica: es esa factura, no «un cobro ya anotado» (aunque un cobro anotado de otro monto siga libre y el motivo de c6 lo diga)
  v_c6f := case when m.propuesta->'pago_qb'->>'clase' = 'pago' and m.propuesta->'pago_qb'->>'resultado' in ('unica', 'varias', 'suma', 'sumas')
                then 'deposito_sin_cobro' else v_c6 end;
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
            -- (14-dic, C-F30) ni lo repartido entre obras, ni el material a la bodega: son de obras, se deciden cada vez
            and not (d ? 'partes') and coalesce(d->>'cuenta', '') not like '13%'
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
      return jsonb_build_object('hecho', false, 'cambio', true, 'movimiento_id', m.id, 'por_que', fn_bandeja_freno_llano(v_fr->>'mensaje', v_c6f));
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
        when v_propio is not null then v_propio || ' Además: ' || fn_bandeja_freno_llano(v_fr->>'mensaje', v_c6f)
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
        else fn_bandeja_freno_llano(v_fr->>'mensaje', v_c6f) end;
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
                                'por_que', fn_bandeja_freno_llano(sqlerrm, v_c6f));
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
  v_ya    boolean := current_setting('mx_bc.ya', true) = 'ya';
  v_x     text;
  v_h     text;
  v_mal   text := '';
  v_l     jsonb;
  v_n     int;
  v_q     int;
  v_b     bigint;
  c_hoy constant text[][] := array[
    array['fn_bandeja_version()', '5f521f6543d23c892a01f26d7658e61b'],
    array['fn_bandeja_hacer(uuid,text,jsonb,jsonb)', '65a48b25398a6fbc3c14af70fe51e9a1'],
    array['fn_bandeja_recomendar(uuid,jsonb)', 'bb25e097d9a3b6c6365127862be10193']];
begin
  if public.fn_bandeja_version() is distinct from 2026121404 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic NO se aplicó, no se tocó nada: la marca de la Bandeja quedó en %s, y es 2026121404.',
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
          or (p.oid = any (select to_regprocedure('public.' || c_hoy[i][1]) from generate_subscripts(c_hoy, 1) i)
              and not has_function_privilege('authenticated', p.oid, 'execute')));
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic NO se aplicó, no se tocó nada: los permisos no quedaron como deben (%s).', left(v_x, 400));
  end if;
  v_filas := v_filas || case when v_ya
    then 'ok: ya tenía este arreglo (la Bandeja de la marca 2026121404): no cambió nada, y se comprobó otra vez'
    else 'ok: la marca de la Bandeja es 2026121404' end::text;
  -- LA BANDEJA SE LEE como siempre (una lectura corta: las primeras tarjetas, sin registrar nada)
  v_l := public.fn_bandeja_leer('{"max": 3, "ms": 1500}');
  if v_l is null or (v_l->>'version')::bigint is distinct from 2026121404 or jsonb_typeof(v_l->'tarjetas') is distinct from 'object' then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 14-dic NO se aplicó, no se tocó nada: la Bandeja no se pudo leer después de pegarlo. Avisa.';
  end if;
  v_filas := v_filas || format('ok: la Bandeja se lee como siempre (%s movimientos esperando)', (select count(*) from jsonb_object_keys(v_l->'tarjetas')))::text;
  -- LO QUE EL BANCO YA DIJO DE LOS DEPÓSITOS QUE ESPERAN (sin registrar nada): de quién paga por un cliente, y del pago en línea de
  -- QuickBooks. Lo que el banco todavía no miró con su marca de hoy lo dirá después de «Casar otra vez»
  v_b := case when to_regprocedure('public.fn_banco_version()') is not null then public.fn_banco_version() end;
  select count(*) filter (where mb.propuesta->'pagador'->>'exacta' = 'true'),
         count(*) filter (where mb.propuesta->'pago_qb'->>'clase' = 'pago')
    into v_n, v_q
    from public.movimientos_banco mb
   where mb.estado = 'pendiente' and mb.monto > 0;
  v_filas := v_filas || (case when coalesce(v_b, 0) < 2026121406
    then format('ok: el banco de esta base es de la marca %s: hasta que tenga los arreglos del banco del 14-dic (el último deja la 2026121406), las tarjetas de los depósitos siguen como antes', coalesce(v_b::text, 'que no está'))
    when v_n = 0 and v_q = 0
    then 'ok: ahora ningún depósito que espera trae lo de quién paga por un cliente ni un pago en línea de QuickBooks; si acabas de pegar los arreglos del banco, toca «Casar otra vez» y las tarjetas lo dirán'
    else format('ok: de los depósitos que esperan, %s %s lo de un pagador que dijiste, por el monto exacto, y %s %s un pago en línea de QuickBooks: sus tarjetas ya lo usan (nada se registra solo)',
                v_n, case when v_n = 1 then 'trae' else 'traen' end, v_q, case when v_q = 1 then 'es' else 'son' end) end)::text;
  -- nada de lo guardado cambió
  execute current_setting('mx_bc.foto_sql') into v_x;
  if current_setting('mx_bc.foto', true) is distinct from v_x then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 14-dic NO se aplicó, no se tocó nada: algo de lo guardado cambió mientras se pegaba (un movimiento, un '
                'asiento, lo que recuerdas). Pégalo otra vez con la app cerrada.';
  end if;
  v_filas := v_filas || 'ok: nada de lo guardado cambió al pegar: los movimientos del banco, los asientos, lo ya contestado, lo que recuerdas y las propuestas de la IA siguen como estaban'::text;
  -- los cuadres de la Bandeja: los mismos que antes de pegar (si alguno ya estaba en rojo, no es de este arreglo)
  select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') into v_x
    from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok;
  if v_x is distinct from current_setting('mx_bc.cuadres', true) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic NO se aplicó, no se tocó nada: algún cuadre de la Bandeja cambió al pegarlo (antes en rojo: %s; '
                       'después: %s).', coalesce(nullif(current_setting('mx_bc.cuadres', true), ''), 'ninguno'), coalesce(nullif(v_x, ''), 'ninguno'));
  end if;
  v_filas := v_filas || case when v_x = '' then 'ok: los cuadres de la Bandeja, en verde'
    else 'ok: los cuadres de la Bandeja están igual que antes de pegar. OJO, no es de este arreglo y ya estaba así: en rojo, ' || v_x end::text;
  v_filas := v_filas || 'ok: listo. Falta publicar la app (la caja de quién paga dice que lo suyo ya va arriba). «Casar otra vez» ya lo piden los arreglos del banco: un solo toque vale para todos'::text;
  perform set_config('mx_bc.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_bc.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
