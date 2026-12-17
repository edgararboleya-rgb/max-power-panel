-- =====================================================================
-- Arreglo del 18-dic-2026 (C-F38): DESMARCAR UNA FACTURA COBRADA POR ERROR.
-- Para la base que ya tiene pegados los dos arreglos de la Bandeja del
-- 18-dic (docs/conta/arreglos/2026-12-18-cargos-emisor.sql y
-- 2026-12-18-un-comercio-un-grupo.sql: la Bandeja de la marca 2026121802).
-- Se pega ENTERO en el SQL Editor y se ejecuta (Run) de una vez. Pegarlo
-- dos veces no cambia nada (la segunda dice «ya tenía»).
--
-- POR QUÉ. Varios avisos de la app te dicen «desmarca la factura en la
-- obra, devuelve su hito a facturado y corrige Cobrado», pero la ficha de la
-- obra no tiene con qué desmarcar una factura cobrada: hoy solo se puede
-- desde la consola.
--
-- QUÉ HACE: lo mismo que deja la c17-bandeja.sql de hoy (marca 2026121803),
-- sin volver a pegarla entera. Añade UNA función, la que usará el botón
-- «Desmarcar el cobro» cuando se publique la app (está en Contabilidad: en
-- Facturas, en «Facturas cobradas», y en la Bandeja, en «Lo que la app
-- marcó sola en tus obras»):
--   · La factura deja de estar marcada cobrada. Si Contabilidad tiene un
--     pago a cuenta suyo, se queda con ese abono.
--   · Su hito vuelve de «cobrado» a «facturado» (si es el suyo, su monto
--     cuadra y ninguna otra factura cobrada lo sostiene; si no, te lo dice).
--   · «Cobrado» de la obra baja lo que le sobra (nunca más que el dinero de
--     esa factura; si no lo llevaba contado, no baja, y te lo dice).
--   · Te pide el motivo, y queda escrito con cómo estaba todo. Y sigue
--     escrito: la rutina de la madrugada y de la tarde, que con «entra
--     solo» encendido anota cómo le fue, ya no pisa esa nota (por eso este
--     arreglo cambia también esa rutina: solo eso, lo demás igual).
--   · NO TOCA CONTABILIDAD: ni un asiento, ni un cobro, ni un movimiento
--     del banco. Por eso, si Contabilidad tiene esa factura cobrada entera
--     (hay un depósito o un cobro suyo), NO la desmarca: te dice qué cobro
--     es y qué hacer primero (deshacer ese registro en la Bandeja, o el
--     casado de su depósito). Hecho eso, la obra queda bien sola.
--   · Solo tú, con tu sesión, desde la app. Nadie más: ni el equipo, ni sin
--     sesión, ni desde esta consola.
--
-- LO QUE NO TOCA: al pegarlo no cambia ninguna factura, ni el libro, ni
-- ningún movimiento, ni lo que recuerdas, ni ninguna tabla ni permiso de
-- los que había. Añade una función de la Bandeja, cambia la rutina de la
-- madrugada para que conserve lo escrito, y la marca pasa a 2026121803.
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera; si no, para con
-- MX000, no toca nada y dice qué pegar antes. AL FINAL enseña filas «ok:»;
-- si algo no sale como se espera, para con MX000 y no queda nada hecho.
--
-- DESPUÉS: publicar la app con el botón «Desmarcar el cobro» (Contabilidad
-- → Facturas → «Facturas cobradas», y en la Bandeja). Hasta entonces no
-- cambia nada de lo que ves.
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
  -- función (con sus argumentos), su huella en la Bandeja de la marca 2026121802 («-»: es nueva, no estaba) y la de hoy
  c_esperado constant text[][] := array[
    array['fn_bandeja_version()', '37d49ca7a9176365e1d57bc6792ada48', 'a181a166f2c69351c162a189317d2329'],
    array['fn_bandeja_factura_desmarcar(bigint,text)', '-', '900a257a6d3c7975e49072fcc1567437'],
    array['fn_bandeja_solo_programado()', 'a577c6a6a8a167f97e3413f1b61326a6', 'dbc1e0615d2374866b42adf4b72ad205']];
begin
  if to_regprocedure('public.fn_bandeja_version()') is null or to_regprocedure('public.fn_bandeja_leer(jsonb)') is null
     or to_regprocedure('public.fn_bandeja_hacer(uuid,text,jsonb,jsonb)') is null or to_regclass('public.bandeja_config') is null
     or to_regclass('public.bandeja_hechos') is null or to_regclass('public.bandeja_memoria') is null then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 18-dic («desmarcar una factura cobrada por error») NO se aplicó, no se tocó nada: esta base no tiene la Bandeja nueva (c17-bandeja.sql) pegada.';
  end if;
  if not public.fn_desde_editor() then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 18-dic («desmarcar una factura cobrada por error») NO se aplicó, no se tocó nada: se pega en el SQL Editor de Supabase.';
  end if;
  v_ver := public.fn_bandeja_version();
  if v_ver is distinct from 2026121802 and v_ver is distinct from 2026121803 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («desmarcar una factura cobrada por error») NO se aplicó, no se tocó nada: es '
                       'para la Bandeja de la marca 2026121802, y esta base tiene la de la %s. %s', v_ver,
                       case when v_ver > 2026121803 then 'Esa Bandeja ya trae este arreglo: no hace falta pegarlo.'
                            when v_ver < 2026121802
                            then 'Falta pegar antes los dos arreglos de la Bandeja del 18-dic, en este orden: 2026-12-18-cargos-emisor.sql y 2026-12-18-un-comercio-un-grupo.sql (este último deja la marca 2026121802; y antes de ellos, el lote del 14-dic). Este va después.'
                            else 'Avisa antes de seguir.' end);
  end if;
  -- (lo que las funciones de hoy llaman, y las columnas que leen)
  foreach v_x in array array['fn_bandeja_quien', 'fn_bandeja_usd', 'fn_bandeja_cobradas', 'fn_bandeja_deshacer', 'fn_bandeja_solo', 'fn_bandeja_solo_programado', 'fn_bandeja_leer', 'fn_bandeja_control', 'fn_desde_editor', 'es_dueno'] loop
    if not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = v_x) then
      v_f := v_f || case when v_f = '' then '' else ', ' end || v_x;
    end if;
  end loop;
  select v_f || case when v_f <> '' and count(*) > 0 then ', ' else '' end || coalesce(string_agg(x.t || '.' || x.c, ', '), '') into v_f
    from (values ('facturas', 'pagada'), ('facturas', 'cobrada_el'), ('facturas', 'cobrado'), ('facturas', 'hito_id'), ('facturas', 'metodo_cobro'),
                 ('facturas', 'contabilizado_en'), ('hitos', 'estado'), ('hitos', 'monto'), ('finanzas_proyecto', 'cobrado'),
                 ('finanzas_proyecto', 'contrato'), ('bandeja_config', 'solo_ultimo'), ('cobros', 'movimiento_id'), ('cobros', 'medio'),
                 ('aplicaciones_cobro', 'factura_id'), ('bandeja_hechos', 'deshecho_el'), ('facturas_cobro', 'cobrado_libro'),
                 ('facturas_cobro', 'descuento_libro'), ('facturas_cobro', 'saldo_cxc'), ('facturas_cobro', 'saldo_retencion'))
         as x(t, c)
   where not exists (select 1 from information_schema.columns k where k.table_schema = 'public' and k.table_name = x.t and k.column_name = x.c);
  if v_f <> '' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («desmarcar una factura cobrada por error») NO se aplicó, no se tocó nada: a esta base le falta algo de lo que da por hecho (%s). '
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
      v_mal := v_mal || format('%s%s no es la de la marca 2026121802 ni la de hoy (su huella es %s)',
                               case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1], v_h);
    end if;
  end loop;
  if v_mal <> '' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («desmarcar una factura cobrada por error») NO se aplicó, no se tocó nada: %s. Alguien las cambió, y este arreglo las pisaría. Avisa '
                       'antes de seguir; si el cambio es bueno, se pega la c17-bandeja.sql de hoy, entera.', v_mal);
  end if;
  -- (la marca dice lo mismo que las funciones de la Bandeja; y no quedó a medias)
  if (v_ver = 2026121803 and v_vie > 0) or (v_ver = 2026121802 and v_nue > 0) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («desmarcar una factura cobrada por error») NO se aplicó, no se tocó nada: la Bandeja dice que es de la marca %s, pero sus funciones no '
                       'son las de esa marca. Pega la c17-bandeja.sql de hoy, entera.', v_ver);
  end if;
  -- (ninguna función de la Bandeja es SECURITY DEFINER ni es de anon: lo que este arreglo deja tampoco)
  select string_agg(p.proname, ', ' order by p.proname) into v_x
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%'
     and (p.prosecdef or has_function_privilege('anon', p.oid, 'execute'));
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («desmarcar una factura cobrada por error») NO se aplicó, no se tocó nada: los permisos de la Bandeja no están como los deja su archivo '
                       '(%s). Eso va antes: pega la c17-bandeja.sql de hoy, entera.', left(v_x, 400));
  end if;

  perform set_config('mx_f38.ya', case when v_ver = 2026121803 then 'ya' else 'antes' end, true);
  -- la foto de lo guardado, para comprobar al final que nada cambió; y los cuadres de antes
  perform set_config('mx_f38.foto_sql', $q$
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
  execute current_setting('mx_f38.foto_sql') into v_x;
  perform set_config('mx_f38.foto', v_x, true);
  perform set_config('mx_f38.cuadres',
    (select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok), true);
end $$;

-- ---------------------------------------------------------------------
-- 2 · LA BANDEJA NUEVA: lo de la c17-bandeja.sql de hoy, tal cual: la
--     marca, la función que desmarca una factura cobrada por error y la
--     rutina de la madrugada, que conserva lo que esa función deja escrito.
-- ---------------------------------------------------------------------
create or replace function public.fn_bandeja_version() returns bigint
language sql immutable
set search_path = public, pg_temp
as $$ select 2026121803::bigint $$;
revoke execute on function public.fn_bandeja_version() from public, anon, service_role;
grant  execute on function public.fn_bandeja_version() to authenticated;
comment on function public.fn_bandeja_version() is 'c17: la marca de la versión pegada de c17-bandeja.sql.';

create or replace function public.fn_bandeja_factura_desmarcar(p_factura bigint, p_motivo text) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_quien uuid;
  f       facturas;
  c       record;
  h       record;
  v_cob   jsonb;
  v_lib   numeric := 0;
  v_ent   boolean := false;
  v_hito  jsonb;
  v_obj   numeric;
  v_fp    numeric;
  v_baja  numeric := 0;
  v_obra  numeric;
  v_ras   jsonb;
  v_el    timestamptz := clock_timestamp();
  v_txt   text;
  v_av    text;
begin
  v_quien := fn_bandeja_quien();
  select * into f from facturas x where x.id = p_factura for update;
  if not found then
    raise exception using errcode = '22023', message = 'No existe esa factura.';
  end if;
  if not coalesce(f.pagada, false) then
    return jsonb_build_object('hecho', false, 'ya', true, 'factura', jsonb_build_object('id', f.id, 'num', f.num, 'proyecto_id', f.proyecto_id),
                              'texto', format('La factura #%s ya estaba sin marcar: no cambié nada.', f.num));
  end if;
  if coalesce(btrim(p_motivo), '') = '' then
    raise exception using errcode = 'MX008',
      message = format('Para desmarcar la factura #%s, di por qué (queda escrito).', f.num);
  end if;
  -- LO QUE DICE EL LIBRO de esta factura (la misma vista y la misma condición que la rutina que marca)
  select coalesce(x.cobrado_libro, 0) as cob, coalesce(x.descuento_libro, 0) as des, coalesce(x.saldo_cxc, 0) as cxc,
         coalesce(x.saldo_retencion, 0) as ret
    into c from facturas_cobro x where x.id = f.id;
  if found then
    v_lib := greatest(c.cob, 0);
    v_ent := coalesce(f.estado, 'emitida') = 'emitida' and f.contabilizado_en is not null and coalesce(f.monto, 0) > 0
             and c.cxc = 0 and c.ret = 0 and c.cob > 0 and c.cob + c.des = round(f.monto, 2);
  end if;
  if v_ent then
    -- EL LIBRO LA TIENE COBRADA ENTERA: no se desmarca aquí (la rutina la marcaría otra vez). Se dice qué cobro es y qué hacer
    select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                      'cobro_id', z.id, 'fecha', z.fecha, 'monto', z.monto, 'medio', z.medio, 'movimiento_id', z.movimiento_id,
                      'hecho_id', z.hecho_id,
                      'que_hacer', case when z.hecho_id is not null then 'deshacer' when z.movimiento_id is not null then 'banco' else 'cobro' end))
                    order by z.fecha, z.id), '[]'::jsonb) into v_cob
      from (select k.id, coalesce(max(a.fecha), k.fecha) as fecha, sum(a.monto) as monto, k.medio, nullif(k.movimiento_id, '') as movimiento_id,
                   (select bh.id from bandeja_hechos bh
                     where bh.movimiento_id::text = k.movimiento_id and bh.deshecho_el is null order by bh.el desc limit 1) as hecho_id
              from aplicaciones_cobro a join cobros k on k.id = a.cobro_id
             where a.factura_id = f.id and k.estado = 'vigente'
             group by k.id, k.fecha, k.medio, k.movimiento_id) z;
    return jsonb_build_object(
      'hecho', false, 'bloqueada', true, 'factura', jsonb_build_object('id', f.id, 'num', f.num, 'proyecto_id', f.proyecto_id),
      'cobros', v_cob,
      'texto', format('La factura #%s no se desmarca aquí: Contabilidad la tiene cobrada entera (%s), y la app la marcaría otra vez. Si ese '
                      'dinero se devolvió o no era de esta factura, primero se deshace su cobro: %s Después la obra queda como el libro.',
                      f.num, fn_bandeja_usd(v_lib),
                      case when exists (select 1 from jsonb_array_elements(v_cob) x where x->>'que_hacer' = 'deshacer')
                           then 'en Contabilidad → Bandeja, «Lo que contestaste estos días», toca «Deshacer» en ese depósito.'
                           when exists (select 1 from jsonb_array_elements(v_cob) x where x->>'que_hacer' = 'banco')
                           then 'su depósito está casado en Contabilidad → Banco → Movimientos: deshaz ahí ese casado (o, si el banco devolvió '
                                'el depósito, contesta el depósito devuelto en la Bandeja con «Devolver el cobro»).'
                           else 'es un cobro anotado o un pago en línea: se anula o se devuelve por su camino (un pago en línea devuelto '
                                'entra solo; para un cobro anotado, avisa a quien te lleva la app).' end));
  end if;
  -- LA FACTURA: sin marcar, con el abono que el libro sí tiene
  update facturas set pagada = false, cobrada_el = null, cobrado = least(v_lib, coalesce(monto, v_lib)) where id = f.id;
  -- SU HITO: de «cobrado» a «facturado», si es el suyo, cuadra y ninguna otra factura cobrada lo sostiene
  if f.hito_id is not null and coalesce(f.estado, 'emitida') <> 'anulada' and f.monto is not null then
    select y.id, y.estado, y.monto into h from hitos y where y.id = f.hito_id for update;
    if found and h.estado = 'cobrado' and h.monto is not null and abs(round(f.monto, 2) - round(h.monto, 2)) <= 1
       and not exists (select 1 from facturas f2
                        where f2.hito_id = f.hito_id and f2.id <> f.id and coalesce(f2.pagada, false)
                          and coalesce(f2.estado, 'emitida') <> 'anulada') then
      update hitos set estado = 'facturado' where id = h.id and estado = 'cobrado';
      if found then
        v_hito := jsonb_build_object('id', h.id, 'antes', 'cobrado', 'ahora', 'facturado');
      end if;
    end if;
  end if;
  -- «COBRADO» DE LA OBRA: baja lo que le sobre respecto de lo que dicen sus facturas (ya sin esta), y nunca más que el dinero
  -- de esta. Lo contrario de fn_bandeja_cobrado_sube; la #1110 y las anuladas no cuentan, como allí
  if f.num is distinct from '1110' and coalesce(f.estado, 'emitida') <> 'anulada' then
    select fp.cobrado into v_fp from finanzas_proyecto fp where fp.proyecto_id = f.proyecto_id and fp.contrato is not null for update;
    if found then
      select coalesce(sum(case when coalesce(f2.pagada, false) then coalesce(f2.monto, 0) else coalesce(f2.cobrado, 0) end), 0) into v_obj
        from facturas f2
       where f2.proyecto_id = f.proyecto_id and f2.num is distinct from '1110' and coalesce(f2.estado, 'emitida') <> 'anulada';
      v_baja := least(greatest(coalesce(v_fp, 0) - v_obj, 0), greatest(coalesce(f.monto, 0) - v_lib, 0));
      if v_baja > 0 then
        update finanzas_proyecto set cobrado = round(coalesce(cobrado, 0) - v_baja, 2) where proyecto_id = f.proyecto_id;
        select fp.cobrado into v_obra from finanzas_proyecto fp where fp.proyecto_id = f.proyecto_id;
      end if;
    end if;
  end if;
  -- EL RASTRO: quién, cuándo, por qué y cómo estaba (las últimas 100)
  perform 1 from bandeja_config g where g.id = 1 for update;
  select coalesce(jsonb_agg(z.e order by z.n), '[]'::jsonb) into v_ras
    from (select y.e, y.n, row_number() over (order by y.n desc) as rn
            from (select e, n from jsonb_array_elements(
                           (select case when jsonb_typeof(g.solo_ultimo->'desmarcadas') = 'array' then g.solo_ultimo->'desmarcadas'
                                        else '[]'::jsonb end from bandeja_config g where g.id = 1)) with ordinality as o(e, n)
                  union all
                  select jsonb_strip_nulls(jsonb_build_object(
                           'el', v_el, 'por', v_quien, 'id', f.id, 'num', f.num, 'proyecto_id', f.proyecto_id, 'motivo', left(btrim(p_motivo), 500),
                           'antes', jsonb_build_object('pagada', f.pagada, 'cobrada_el', f.cobrada_el, 'cobrado', f.cobrado,
                                                       'metodo_cobro', f.metodo_cobro),
                           'cobrado_libro', v_lib, 'hito', v_hito, 'bajado', nullif(v_baja, 0), 'cobrado_obra', v_obra)), 100000) y) z
   where z.rn <= 100;
  perform set_config('mx_bandeja.escribe', 'bandeja_config', true);
  update bandeja_config g
     set solo_ultimo = coalesce(case when jsonb_typeof(g.solo_ultimo) = 'object' then g.solo_ultimo end, '{}'::jsonb)
                       || jsonb_build_object('desmarcadas', v_ras)
   where g.id = 1;
  perform set_config('mx_bandeja.escribe', '', true);
  v_txt := format('Desmarcada la factura #%s: vuelve a estar por cobrar%s.%s%s', f.num,
                  case when v_lib > 0 then format(' (con su pago a cuenta de %s, que Contabilidad sí tiene)', fn_bandeja_usd(v_lib)) else '' end,
                  case when v_hito is not null then ' Su hito volvió a «facturado».' else '' end,
                  case when v_baja > 0 then format(' «Cobrado» de la obra bajó %s (queda en %s).', fn_bandeja_usd(v_baja), fn_bandeja_usd(v_obra))
                       else '' end);
  v_av := nullif(concat_ws(' ',
            case when v_hito is null and f.hito_id is not null
                      and exists (select 1 from hitos y where y.id = f.hito_id and y.estado = 'cobrado')
                 then 'Su hito sigue como «cobrado» (su monto no cuadra con el de la factura, o lo sostiene otra factura cobrada): si no toca, cámbialo tú en la obra.' end,
            case when v_baja = 0 and f.num is distinct from '1110' and coalesce(f.monto, 0) - v_lib > 0
                      and exists (select 1 from finanzas_proyecto fp where fp.proyecto_id = f.proyecto_id and fp.contrato is not null)
                 then '«Cobrado» de la obra no bajó: no llevaba contado ese dinero. Míralo en la obra.' end,
            case when f.metodo_cobro = 'quickbooks'
                 then 'La había marcado QuickBooks: si allí sigue pagada, la volverá a marcar.' end), '');
  return jsonb_strip_nulls(jsonb_build_object(
    'hecho', true, 'factura', jsonb_build_object('id', f.id, 'num', f.num, 'proyecto_id', f.proyecto_id),
    'antes', jsonb_build_object('pagada', f.pagada, 'cobrada_el', f.cobrada_el, 'cobrado', f.cobrado, 'metodo_cobro', f.metodo_cobro),
    'ahora', jsonb_build_object('pagada', false, 'cobrado', least(v_lib, coalesce(f.monto, v_lib))),
    'hito', v_hito, 'cobrado_bajo', nullif(v_baja, 0), 'cobrado_obra', v_obra, 'texto', v_txt, 'aviso', v_av));
end $$;
revoke execute on function public.fn_bandeja_factura_desmarcar(bigint, text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_factura_desmarcar(bigint, text) to authenticated;
comment on function public.fn_bandeja_factura_desmarcar(bigint, text) is 'c17: (C-F38) desmarca una factura marcada cobrada por error, desde la ficha de su obra: sin marcar y con el abono que el libro tiene, su hito de «cobrado» a «facturado» si cuadra y nada más lo sostiene, y «Cobrado» de la obra baja lo que le sobre (nunca más que el dinero de esta). Con motivo (MX008), que queda en bandeja_config.solo_ultimo → desmarcadas. No toca el libro: la que el libro tiene cobrada entera no se desmarca (bloqueada, con cada cobro y qué hacer). Solo el dueño con su sesión; no es SECURITY DEFINER.';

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
    'cobradas', case when jsonb_typeof(cfg.solo_ultimo->'cobradas') = 'array' then cfg.solo_ultimo->'cobradas' end,
    -- (18-dic, C-F38, revisión) y el rastro de las facturas desmarcadas (fn_bandeja_factura_desmarcar): TAMBIÉN se conserva. Esta
    -- reescritura se quedaba solo con «cobradas», y con «entra solo» encendido la primera corrida de la rutina borraba quién
    -- desmarcó qué, cuándo, por qué y cómo estaba
    'desmarcadas', case when jsonb_typeof(cfg.solo_ultimo->'desmarcadas') = 'array' then cfg.solo_ultimo->'desmarcadas' end));
  perform set_config('mx_bandeja.escribe', 'bandeja_config', true);
  update bandeja_config set solo_ultimo = v_ult where id = 1;
  perform set_config('mx_bandeja.escribe', '', true);
  return (v_ult - 'cobradas' - 'desmarcadas') || jsonb_strip_nulls(jsonb_build_object(
           'encendido', true,
           'cobradas', nullif(coalesce(jsonb_array_length(v_res->'cobradas'->'marcadas'), 0)
                              + coalesce(jsonb_array_length(v_res->'cobradas'->'hitos'), 0), 0)));
end $$;
revoke execute on function public.fn_bandeja_solo_programado() from public, anon, authenticated, service_role;
comment on function public.fn_bandeja_solo_programado() is 'c17: la tarea de madrugada y de la tarde (pg_cron, o el SQL Editor; sin API): corre fn_bandeja_solo (20 s) en nombre del dueño que lo encendió, cierra por la puerta de c8 las propuestas de la IA que deja abiertas y deja en bandeja_config.solo_ultimo lo que pasó. Con «entra solo» apagado no registra nada: solo deja dicho en Proyectos lo que el libro ya cobró entero (fn_bandeja_cobradas). Nunca falla hacia fuera.';

-- ---------------------------------------------------------------------
-- 3 · LO QUE SE COMPRUEBA EN LA BASE (solo lee). Si algo no sale como se
--     espera, para con MX000 y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
do $$
declare
  v_filas text[] := '{}';
  v_ya    boolean := current_setting('mx_f38.ya', true) = 'ya';
  v_x     text;
  v_h     text;
  v_mal   text := '';
  v_l     jsonb;
  v_n     int;
  v_q     int;
  v_b     bigint;
  v_t     text;
  c_hoy constant text[][] := array[
    array['fn_bandeja_version()', 'a181a166f2c69351c162a189317d2329'],
    array['fn_bandeja_factura_desmarcar(bigint,text)', '900a257a6d3c7975e49072fcc1567437'],
    array['fn_bandeja_solo_programado()', 'dbc1e0615d2374866b42adf4b72ad205']];
begin
  if public.fn_bandeja_version() is distinct from 2026121803 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («desmarcar una factura cobrada por error») NO se aplicó, no se tocó nada: la marca de la Bandeja quedó en %s, y es 2026121803.',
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
      message = format('El arreglo del 18-dic («desmarcar una factura cobrada por error») NO se aplicó, no se tocó nada: no quedó como debe (%s). Pega el archivo entero, sin cortar, y '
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
              and p.proname <> all (array['fn_bandeja_solo_programado'])
              and not has_function_privilege('authenticated', p.oid, 'execute')));
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («desmarcar una factura cobrada por error») NO se aplicó, no se tocó nada: los permisos no quedaron como deben (%s).', left(v_x, 400));
  end if;
  v_filas := v_filas || case when v_ya
    then 'ok: ya tenía este arreglo (la Bandeja de la marca 2026121803): no cambió nada, y se comprobó otra vez'
    else 'ok: la marca de la Bandeja es 2026121803' end::text;
  -- LA BANDEJA SE LEE como siempre (una lectura corta: las primeras tarjetas, sin registrar nada)
  v_l := public.fn_bandeja_leer('{"max": 3, "ms": 1500}');
  if v_l is null or (v_l->>'version')::bigint is distinct from 2026121803 or jsonb_typeof(v_l->'tarjetas') is distinct from 'object' then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 18-dic («desmarcar una factura cobrada por error») NO se aplicó, no se tocó nada: la Bandeja no se pudo leer después de pegarlo. Avisa.';
  end if;
  v_filas := v_filas || format('ok: la Bandeja se lee como siempre (%s movimientos esperando)', (select count(*) from jsonb_object_keys(v_l->'tarjetas')))::text;
  -- SOLO EL DUEÑO CON SU SESIÓN: desde aquí (el SQL Editor, sin sesión) la función se niega, y no toca nada
  begin
    perform public.fn_bandeja_factura_desmarcar(-1, 'arreglo del 18-dic: comprobación');
    v_t := 'PASA';
  exception when others then
    v_t := sqlstate;
  end;
  if v_t is distinct from '42501' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («desmarcar una factura cobrada por error») NO se aplicó, no se tocó nada: la función tenía que negarse sin tu sesión (42501) y salió %s. Avisa.', v_t);
  end if;
  v_filas := v_filas || 'ok: desmarcar una factura lo puedes hacer solo tú, con tu sesión, desde la app: aquí (sin sesión) se niega, y ni el equipo ni nadie sin sesión la puede llamar; no es SECURITY DEFINER'::text;
  -- LA RUTINA DE LA MADRUGADA sigue siendo solo de pg_cron y de esta consola (nunca de la app, ni del equipo), y conserva lo
  -- escrito de las desmarcadas cuando anota su corrida (se mira en su texto: aquí no se corre, registraría lo que tiene regla)
  select p.prosrc into v_x from pg_proc p where p.oid = to_regprocedure('public.fn_bandeja_solo_programado()');
  if has_function_privilege('authenticated', 'public.fn_bandeja_solo_programado()', 'execute')
     or position('''desmarcadas'', case when jsonb_typeof(cfg.solo_ultimo->''desmarcadas'') = ''array'' then cfg.solo_ultimo->''desmarcadas'' end' in v_x) = 0 then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 18-dic («desmarcar una factura cobrada por error») NO se aplicó, no se tocó nada: la rutina de la madrugada no quedó como debe (sus permisos, o no conserva lo escrito de las desmarcadas). Avisa.';
  end if;
  v_filas := v_filas || 'ok: lo que queda escrito al desmarcar (quién, cuándo, por qué y cómo estaba) no lo borra la rutina de la madrugada y de la tarde: ya lo conserva cuando anota su corrida; esa rutina sigue siendo solo de la base, no de la app'::text;
  select count(*) into v_n from public.facturas f where coalesce(f.pagada, false) and coalesce(f.estado, 'emitida') <> 'anulada';
  v_filas := v_filas || format('ok: al pegarlo no se desmarcó nada: las %s facturas marcadas cobradas siguen marcadas', v_n)::text;
  -- nada de lo guardado cambió
  execute current_setting('mx_f38.foto_sql') into v_x;
  if current_setting('mx_f38.foto', true) is distinct from v_x then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 18-dic («desmarcar una factura cobrada por error») NO se aplicó, no se tocó nada: algo de lo guardado cambió mientras se pegaba (un movimiento, un '
                'asiento, lo que recuerdas). Pégalo otra vez con la app cerrada.';
  end if;
  v_filas := v_filas || 'ok: nada de lo guardado cambió al pegar: los movimientos del banco, los asientos, lo ya contestado, lo que recuerdas y las propuestas de la IA siguen como estaban'::text;
  -- los cuadres de la Bandeja: los mismos que antes de pegar (si alguno ya estaba en rojo, no es de este arreglo)
  select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') into v_x
    from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok;
  if v_x is distinct from current_setting('mx_f38.cuadres', true) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («desmarcar una factura cobrada por error») NO se aplicó, no se tocó nada: algún cuadre de la Bandeja cambió al pegarlo (antes en rojo: %s; '
                       'después: %s).', coalesce(nullif(current_setting('mx_f38.cuadres', true), ''), 'ninguno'), coalesce(nullif(v_x, ''), 'ninguno'));
  end if;
  v_filas := v_filas || case when v_x = '' then 'ok: los cuadres de la Bandeja, en verde'
    else 'ok: los cuadres de la Bandeja están igual que antes de pegar. OJO, no es de este arreglo y ya estaba así: en rojo, ' || v_x end::text;
  v_filas := v_filas || 'ok: listo. Falta publicar la app con el botón «Desmarcar el cobro» (en Contabilidad → Facturas → «Facturas cobradas», y en la Bandeja); hasta entonces no cambia nada de lo que ves'::text;
  perform set_config('mx_f38.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_f38.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
