-- =====================================================================
-- Arreglo B2 (14-dic-2026): EL CONTROL DEL JORNAL JUNTA LOS PATRONES DE LA
-- CUADRILLA UNA VEZ. Para la base de Supabase, con Costo por obra
-- (c10-costo-obra.sql, marca 2026120901) pegado tal como estaba el 14-dic.
-- Se pega ENTERO en el SQL Editor y se ejecuta (Run) de una vez. Pegarlo
-- dos veces no cambia nada. No depende de los demás arreglos de esa semana
-- (ninguno toca esta vista).
--
-- POR QUÉ. Cada vez que se abre la Bandeja la app lee v_jornal_control (el
-- control del jornal: «¿está todo cuadrado?»). Su cuadre 60 («un pago casa
-- con varias personas») miraba, para CADA cargo que espera en la Bandeja y
-- para CADA persona activa de la cuadrilla, si el patrón de esa persona es
-- válido (fn_jornal_patron_mal, unas 20 expresiones regulares): 1.548
-- llamadas con 387 cargos y 4 personas, para una respuesta que no depende
-- del cargo. En producción esa lectura tardaba 4.9 s de media con la base
-- ocupada.
--
-- QUÉ HACE: lo mismo que deja la c10-costo-obra.sql de hoy, sin volver a
-- pegarla entera. Rehace v_jornal_control (la de la c10 de hoy, tal cual):
-- los patrones válidos se juntan una vez por consulta (una subconsulta que
-- no depende del cargo; Postgres la calcula una sola vez) y cada cargo se
-- compara con esa lista. Los mismos patrones, repetidos incluidos, así que
-- cuenta lo mismo («casa con 2 personas»); sin ninguno válido, 0, como
-- antes. El resto de la vista no cambia una letra. Sigue con
-- security_invoker, con sus permisos (solo authenticated lee) y su
-- comentario. No toca ninguna tabla, función, permiso ni dato, ni la marca
-- de Costo por obra (2026120901: lo que hace el jornal no cambia).
--
-- ANTES DE TOCAR NADA mira la huella de la vista (md5 de su definición, tal
-- como la escribe Postgres): si es la de producción del 14-dic
-- (a35c4f58…), sigue; si ya es la nueva (b0940255…), dice «ya estaba» y
-- no toca nada; si es otra, para con MX000 y no toca nada (alguien la
-- cambió, y este arreglo la pisaría). AL FINAL, en la misma transacción,
-- comprueba la huella nueva, sus opciones, sus permisos, su dueño y su
-- comentario, y que el dueño ve en ella EXACTAMENTE las mismas filas que
-- antes. Enseña filas que empiezan por «ok:»; si algo no sale, para con
-- MX000 y no queda nada hecho.
--
-- SI SALE 55P03 («lock timeout»): rehacer la vista pide un momento la
-- vista, y si la app la estaba leyendo el pegado espera como mucho medio
-- segundo y se para, sin tocar nada. Se vuelve a pegar en un minuto,
-- mejor con la Bandeja cerrada.
--
-- DESPUÉS: nada. La app no cambia.
-- =====================================================================
set local lock_timeout = '500ms';
-- (la huella de la vista es su texto tal como lo escribe Postgres, y eso
-- depende del search_path: el del SQL Editor, fijo)
set local search_path = public, extensions;

-- ---------------------------------------------------------------------
-- 1 · LO QUE SE ESPERA ANTES (solo lee).
-- ---------------------------------------------------------------------
do $$
declare
  c_antes  constant text := 'a35c4f58e2f8dbfa212cbd0b5a750976';  -- producción, 14-dic (= la c10 del 9-dic)
  c_nueva  constant text := 'b0940255388405e7c9119ad3e4e3bbfb';  -- la c10 de hoy
  v_h      text;
  v_ed     boolean;
  v_x      text;
  v_f      text := '';
  v_dueno  uuid;
  v_foto   text;
  v_jwt    text := current_setting('request.jwt.claims', true);
  v_sub    text := current_setting('request.jwt.claim.sub', true);
begin
  foreach v_x in array array['fn_jornal_version()', 'fn_jornal_ve()', 'fn_jornal_patron_mal(text)', 'fn_jornal_texto(text,text)',
                             'fn_desde_editor()', 'es_dueno()'] loop
    if to_regprocedure('public.' || v_x) is null then
      v_f := v_f || case when v_f = '' then '' else ', ' end || v_x;
    end if;
  end loop;
  if v_f <> '' or to_regclass('public.v_jornal_control') is null or to_regclass('public.jornal_personas') is null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo B2 NO se aplicó, no se tocó nada: esta base no tiene Costo por obra (c10-costo-obra.sql) pegado como '
                       'se espera%s.', case when v_f <> '' then ' (falta ' || v_f || ')' else '' end);
  end if;
  execute 'select public.fn_desde_editor()' into v_ed;
  if v_ed is not true then
    raise exception using errcode = 'MX000',
      message = 'El arreglo B2 NO se aplicó, no se tocó nada: se pega en el SQL Editor de Supabase.';
  end if;
  v_h := md5(pg_get_viewdef('public.v_jornal_control'::regclass, true));
  if v_h is distinct from c_antes and v_h is distinct from c_nueva then
    raise exception using errcode = 'MX000',
      message = format('El arreglo B2 NO se aplicó, no se tocó nada: la vista del control del jornal (v_jornal_control) no es la de '
                       'producción del 14-dic ni la de hoy (su huella es %s): alguien la cambió, y este arreglo la pisaría. Avisa '
                       'antes de seguir; si el cambio es bueno, se pega la c10-costo-obra.sql de hoy, entera.', v_h);
  end if;
  if (select c.reloptions from pg_class c where c.oid = 'public.v_jornal_control'::regclass) is distinct from '{security_invoker=true}' then
    raise exception using errcode = 'MX000',
      message = 'El arreglo B2 NO se aplicó, no se tocó nada: v_jornal_control no tiene sus opciones de siempre (security_invoker). '
                'Pega la c10-costo-obra.sql de hoy, entera.';
  end if;
  perform set_config('mx_b2.ya', case when v_h = c_nueva then 'si' else 'no' end, true);
  -- La foto: sus permisos, su dueño, su comentario y lo que ve el dueño. Al final, lo mismo.
  select concat_ws(' | ', c.relacl::text, pg_get_userbyid(c.relowner), obj_description(c.oid, 'pg_class')) into v_x
    from pg_class c where c.oid = 'public.v_jornal_control'::regclass;
  perform set_config('mx_b2.permisos', v_x, true);
  -- (como la app: hace falta poder ponerse su rol; el SQL Editor de Supabase puede)
  if pg_has_role('authenticated', 'member') then
    select p.id into v_dueno from public.perfiles p where p.rol = 'dueno' and coalesce(p.activo, true) order by p.creado, p.id limit 1;
  end if;
  if v_dueno is not null then
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal2')::text, true);
    perform set_config('request.jwt.claim.sub', v_dueno::text, true);
    execute 'set local role authenticated';
    select count(*) || ':' || coalesce(md5(string_agg(t::text, chr(10) order by t.orden, t.cuadre)), '') into v_foto
      from public.v_jornal_control t;
    execute 'reset role';
    perform set_config('request.jwt.claims', coalesce(v_jwt, ''), true);
    perform set_config('request.jwt.claim.sub', coalesce(v_sub, ''), true);
  end if;
  perform set_config('mx_b2.foto', coalesce(v_foto, ''), true);
end $$;

-- ---------------------------------------------------------------------
-- 2 · LA VISTA: la de la c10-costo-obra.sql de hoy, tal cual. Solo si es
--     la de antes; si ya es la nueva, no se toca.
-- ---------------------------------------------------------------------
do $$
begin
  if current_setting('mx_b2.ya') = 'si' then
    return;
  end if;
  begin
    execute $vista$
create or replace view public.v_jornal_control with (security_invoker = true) as
with rep as (
       select r.id, r.estado, r.movimiento_id, r.usuario_id, r.desde, r.hasta, r.monto, r.asiento_id, r.opciones, r.creado_el,
              a.numero as asiento, pf.nombre as persona, m.fecha as fecha_pago, m.estado as mov_estado, m.asiento_id as mov_asiento,
              exists (select 1 from public.asientos x where x.reversa_a = r.asiento_id and x.camino = 'reverso') as reversado
         from public.jornal_repartos r
         left join public.asientos a on a.id = r.asiento_id
         left join public.perfiles pf on pf.id = r.usuario_id
         left join public.movimientos_banco m on m.id = r.movimiento_id),
     viv as (select * from rep where estado = 'aplicado'),
     c10 as (
       select 'f' as k, p.oid, p.proname::text as nombre, p.prosecdef
         from pg_catalog.pg_proc p
        where p.pronamespace = 'public'::regnamespace
          and p.proname in ('fn_jornal_exigir_dueno', 'fn_jornal_ve', 'fn_jornal_precondiciones', 'fn_jornal_guarda', 'fn_jornal_usd',
                            'fn_jornal_h', 'fn_jornal_dia', 'fn_jornal_rango', 'fn_jornal_mes', 'fn_jornal_texto', 'fn_jornal_limpio',
                            'fn_jornal_patron_mal', 'fn_jornal_destinatario', 'fn_jornal_patron_sugerido', 'fn_jornal_cuenta_mal',
                            'fn_jornal_periodo', 'fn_jornal_regla', 'fn_jornal_repartir_ids', 'fn_jornal_repartir', 'fn_jornal_tardias',
                            'fn_jornal_fuera', 'fn_jornal_ia', 'fn_jornal_opciones', 'fn_jornal_calcular',
                            'fn_jornal_propuesta', 'fn_jornal_aplicar', 'fn_jornal_deshacer', 'fn_jornal_config', 'fn_jornal_persona',
                            'fn_jornal_pegado', 'fn_margen_libro_desde', 'fn_margen_horas_nomina', 'fn_margen_lineas', 'fn_margen_horas',
                            'fn_margen_estimado', 'fn_margen_obras', 'fn_margen_bajar', 'fn_margen_obra', 'fn_margen_control',
                            -- (v5: la cuadrilla, sola)
                            'fn_jornal_version', 'fn_jornal_cheque', 'fn_jornal_nombre_patron', 'fn_jornal_nombre_dudas',
                            'fn_jornal_cuadrilla', 'fn_jornal_frenos', 'fn_jornal_solo', 'fn_jornal_pago', 'fn_jornal_solo_programado'))
select z.orden, z.cuadre, z.nivel, z.ok, z.detalle
  from (
    -- 10: cada reparto aplicado (con su asiento vivo) ES las líneas de su asiento
    select 10 as orden, 'jornal: cada reparto aplicado = las líneas de su asiento'::text as cuadre, 'cuadre'::text as nivel,
           t.n = 0 as ok,
           case when t.n = 0
                then format('%s reparto(s) aplicado(s): cada parte está en su asiento con su cuenta, su obra, su CO, su monto y su persona, '
                            'todas suman el pago, y su detalle por reporte de horas suma cada parte.', t.total)
                else left(t.d, 1500) || ' → no toques el libro: mira ese reparto y su asiento (en Repartos), y avisa.' end as detalle
      from (select count(*) filter (where y.mal is not null) as n, count(*) as total,
                   string_agg(format('el reparto del pago del %s a %s (%s, asiento %s): %s', y.fecha_pago, y.persona, y.monto, y.asiento, y.mal),
                              '; ') filter (where y.mal is not null) as d
              from (select v.*,
                           concat_ws(', ',
                             (select string_agg(format('la parte %s (%s) no es la línea %s de su asiento', l.n, l.monto, l.orden), ', ' order by l.n)
                                from public.jornal_reparto_lineas l
                                left join public.asiento_lineas al on al.asiento_id = v.asiento_id and al.orden = l.orden
                               where l.reparto_id = v.id and l.orden is not null
                                 and (al.asiento_id is null or al.cuenta <> l.cuenta or al.monto <> l.monto
                                      or al.proyecto_id is distinct from l.proyecto_id or al.co is distinct from l.co
                                      or al.tercero_tipo is distinct from 'empleado' or al.tercero_id is distinct from v.usuario_id::text)),
                             case when (select coalesce(sum(l.monto), 0) from public.jornal_reparto_lineas l where l.reparto_id = v.id) <> v.monto
                                  then 'sus partes no suman el pago' end,
                             case when exists (select 1
                                                 from public.jornal_reparto_lineas l
                                                 left join lateral (select coalesce(sum(rh.monto), 0) as m, coalesce(sum(rh.horas), 0) as h
                                                                      from public.jornal_reparto_horas rh
                                                                     where rh.reparto_id = l.reparto_id and rh.n = l.n) d on true
                                                where l.reparto_id = v.id and (d.m <> l.monto or d.h <> l.horas))
                                  then 'su detalle por reporte de horas no suma sus partes' end,
                             case when (select count(*) from public.asiento_lineas al where al.asiento_id = v.asiento_id)
                                       <> (select count(*) from public.jornal_reparto_lineas l where l.reparto_id = v.id and l.orden is not null) + 1
                                  then 'su asiento trae otras líneas' end,
                             case when (select -al.monto from public.asiento_lineas al where al.asiento_id = v.asiento_id and al.orden = 1)
                                       is distinct from v.monto
                                  then 'la línea del banco no es el pago' end) as mal0
                      from viv v where not v.reversado) y0
              cross join lateral (select y0.*, nullif(y0.mal0, '') as mal) y) t
    union all
    -- 20: ningún reparto aplicado cuyo asiento se reversó por fuera, o cuyo movimiento ya no está casado con él
    select 20, 'jornal: ningún reparto aplicado con su asiento reversado o su pago suelto', 'cuadre', t.n = 0,
           case when t.n = 0 then 'Cada reparto aplicado tiene su asiento vivo y su pago casado con él.'
                else left(t.d, 1500) || ' → toca «Deshacer» en ese reparto (en Repartos), con su motivo, y, si toca, vuelve a repartir '
                     'el pago.' end
      from (select count(*) as n,
                   string_agg(format('el reparto del pago del %s a %s (%s): %s', v.fecha_pago, v.persona, v.monto,
                                     case when v.reversado then format('su asiento %s se reversó por fuera (des-casado en la Bandeja)', v.asiento)
                                          when v.asiento is null then 'su asiento no existe'
                                          else format('su pago ya no está casado con su asiento %s (está %s)', v.asiento, coalesce(v.mov_estado, '?')) end),
                              '; ') as d
              from viv v
             where v.reversado or v.asiento is null or v.mov_estado is distinct from 'casado' or v.mov_asiento is distinct from v.asiento_id) t
    union all
    -- 25: ningún reparto deshecho con su asiento todavía vivo y casado
    select 25, 'jornal: ningún reparto deshecho con su asiento todavía vivo', 'cuadre', t.n = 0,
           case when t.n = 0 then 'Cada reparto deshecho tiene su asiento reversado.'
                else left(t.d, 1500) || ' → su asiento sigue en el libro: des-casa su pago en la Bandeja (con su motivo), o avisa.' end
      from (select count(*) as n, string_agg(format('el reparto del pago del %s a %s (%s, asiento %s)', v.fecha_pago, v.persona, v.monto, v.asiento), '; ') as d
              from rep v where v.estado = 'deshecho' and not v.reversado) t
    union all
    -- 30: las horas de cada reparto aplicado siguen como se repartieron (y aprobadas)
    select 30, 'jornal: las horas de cada reparto aplicado siguen como se repartieron', 'cuadre', t.n = 0,
           case when t.n = 0 then format('%s reporte(s) de horas en repartos aplicados: siguen con su obra, su CO, su fase y sus horas, y aprobados.', t.total)
                else left(t.d, 1500) || ' → el pago se repartió con otras horas: deshaz ese reparto (con su motivo) y vuelve a repartirlo '
                     'con las de hoy.' end
      from (select count(*) filter (where y.mal is not null) as n, count(*) as total,
                   string_agg(format('%s, pago del %s: el reporte %s del %s %s', y.persona, y.fecha_pago, y.horas_id, y.fecha, y.mal), '; ')
                     filter (where y.mal is not null) as d
              from (select v.persona, v.fecha_pago, rh.horas_id, rh.fecha,
                           case when h.id is null then 'se borró'
                                when h.usuario_id is distinct from v.usuario_id then 'cambió de persona'
                                when h.fecha <> rh.fecha then format('cambió de fecha (ahora %s)', h.fecha)
                                when h.proyecto_id is distinct from rh.proyecto_id then 'cambió de obra'
                                -- (el CO y la fase, limpios como al repartir: la misma regla que c6)
                                when (case when h.proyecto_id is null then null else public.fn_jornal_limpio(h.co) end) is distinct from rh.co then 'cambió de CO'
                                when public.fn_jornal_limpio(h.fase) is distinct from rh.fase then 'cambió de fase'
                                when h.horas <> rh.horas then format('cambió de horas (de %s a %s)', public.fn_jornal_h(rh.horas), public.fn_jornal_h(h.horas))
                                when h.aprobado_el is null then 'ya no está aprobado'
                           end as mal
                      from viv v
                      join public.jornal_reparto_horas rh on rh.reparto_id = v.id
                      left join public.horas h on h.id = rh.horas_id) y) t
    union all
    -- 35 (un aviso): ninguna hora de una semana ya repartida se quedó fuera de su reparto. El 30 mira las horas que SÍ entraron;
    --     las que llegan después a esa semana (se reportaron tarde, o se les cambió la fecha) no las ve nadie: el pago sigue
    --     repartido entre las demás obras y estas salen a estándar. Es un aviso y no un cuadre: Edgar puede pagarlas con el
    --     Zelle siguiente (y entonces eran, de verdad, horas sin pago), y hasta que lo haga no hay nada roto en el libro.
    select 35, 'jornal: ninguna hora de una semana ya repartida se quedó fuera de su reparto', 'aviso', t.n = 0,
           case when t.n = 0 then 'Ninguna persona tiene horas, dentro de las fechas de un reparto suyo aplicado, fuera de sus repartos.'
                else left(t.d, 1500) || ' → se reportaron o se movieron después de repartir esa semana: no recibieron nada de ese pago, que '
                     'sigue repartido entre las demás obras, y en su obra salen a estándar. Toca «Deshacer» en ese reparto y vuelve a '
                     'repartirlo con las horas de hoy; o, si las paga otro pago, repártelas con él eligiendo sus fechas a mano.' end
      from (select count(*) as n,
                   string_agg(format('%s: %s h en %s reporte(s) (%s) dentro del reparto del pago del %s', coalesce(y.persona, '?'),
                                     public.fn_jornal_h(y.h), y.n, y.dias, y.fecha_pago), '; ' order by y.fecha_pago, y.persona) as d
              from (select x.persona, x.reparto_id, x.fecha_pago, count(*) as n, sum(x.horas) as h,
                           string_agg(distinct public.fn_jornal_dia(x.fecha) || coalesce(' en ' || x.obra, ' sin obra'), ', ') as dias
                      from public.fn_jornal_tardias(null) x
                     group by x.persona, x.reparto_id, x.fecha_pago) y) t
    union all
    -- 40: ninguna hora en dos repartos vivos sin que Edgar lo aceptara
    select 40, 'jornal: ninguna hora en dos repartos vivos sin que Edgar lo aceptara', 'cuadre', t.n = 0,
           case when t.n = 0
                then case when t.aceptadas > 0
                          then format('%s reporte(s) de horas están en dos repartos porque Edgar lo pidió (otro pago de las mismas horas).', t.aceptadas)
                          else 'Ninguna hora está en dos repartos vivos.' end
                else left(t.d, 1500) || ' → una semana pagada dos veces sin decirlo: deshaz el reparto que sobre (con su motivo).' end
      from (select count(*) filter (where not y.aceptada) as n, count(*) filter (where y.aceptada) as aceptadas,
                   string_agg(format('el reporte %s del %s de %s (en %s repartos)', y.horas_id, y.fecha, y.persona, y.veces), '; ')
                     filter (where not y.aceptada) as d
              from (select rh.horas_id, min(rh.fecha) as fecha, min(v.persona) as persona, count(*) as veces,
                           -- (aceptada: todos los repartos menos el primero se aplicaron pidiendo las cubiertas)
                           count(*) filter (where coalesce((v.opciones->>'incluir_cubiertas')::boolean, false)) >= count(*) - 1 as aceptada
                      from viv v
                      join public.jornal_reparto_horas rh on rh.reparto_id = v.id
                     where not v.reversado
                     group by rh.horas_id
                    having count(*) > 1) y) t
    union all
    -- 50: ninguna hora a la vez en un devengo estándar vivo (fn_horas_devengar, c3) y en un jornal que entró al libro DENTRO del
    --     mes de ese devengo (o antes). El devengo pone a fin de mes lo trabajado y todavía no pagado, y se deshace solo el día 1
    --     del mes siguiente: el jornal que entra después (el Zelle del lunes) no choca con él —ese mes lleva el devengo, y el
    --     siguiente su reverso y el pago real: nada dos veces—. Antes se comparaba el mes de las HORAS con el del devengo y se
    --     daba por vivo un devengo ya deshecho: el uso de manual del devengo (octubre devengado, y su Zelle el 2-nov) salía en
    --     rojo sin vuelta. Lo que ya no tiene arreglo —un mes cerrado— se dice en el detalle y no deja el cuadre en rojo: el
    --     mes siguiente lo compensa con el reverso del devengo.
    select 50, 'jornal: ninguna hora a la vez en el devengo estándar de un mes y en un jornal pagado ese mes', 'cuadre', t.n = 0,
           case when t.n = 0
                then 'Ninguna hora está a la vez en el devengo estándar de un mes abierto y en un jornal que entró al libro ese mes.'
                     || coalesce(' (Ya cerrado, sin arreglo: ' || t.cerrados || ': ese mes quedó con esa mano de obra dos veces y el '
                                 'siguiente con ella de menos, por el reverso del devengo.)', '')
                -- (v4, 14-nov-2026) con el c3 de la Fase 11c (su trigger sobre asientos, encendido) volver a devengar el mes deja
                --     fuera esas horas: se dice eso; con un c3 de antes, lo de siempre (retirar el devengo).
                else left(t.d, 1500) || ' → esa mano de obra sale dos veces en ese mes (el devengo en 5000 y el pago real) y de menos en el '
                     'siguiente, cuando el devengo se deshace solo. El devengo estándar es solo para lo trabajado y todavía no pagado: '
                     || case when exists (select 1 from pg_catalog.pg_trigger g
                                           where g.tgrelid = 'public.asientos'::regclass and g.tgname = 'trg_puente_asientos_jornal'
                                             and not g.tgisinternal and g.tgenabled in ('O', 'A'))
                             then 'vuelve a devengar ese mes (select fn_horas_devengar(''AAAA-MM''); con su mes) y esas horas quedan fuera; '
                                  'si sigue igual, avisa.'
                             else 'hay que retirarlo de ese mes antes de cerrarlo (avisa).' end end
      from (select count(*) filter (where y.abierto) as n,
                   string_agg(y.que, '; ' order by y.mes) filter (where y.abierto) as d,
                   string_agg(y.que, '; ' order by y.mes) filter (where not y.abierto) as cerrados
              from (select dv.mes, dv.abierto,
                           format('%s: el devengo %s cuenta %s h (%s reporte(s)) que ya tienen su pago real en ese mes, en %s jornal(es)',
                                  dv.mes, dv.numero, public.fn_jornal_h(sum(x.horas)), count(distinct x.horas_id),
                                  count(distinct x.reparto_id)) as que
                      from (select a.id, a.origen_id as mes, a.numero, a.procedencia,
                                   coalesce((select p.hasta from public.periodos p where p.periodo = a.origen_id), a.fecha_contable) as fin,
                                   coalesce((select to_jsonb(p)->>'estado' from public.periodos p where p.periodo = a.origen_id), 'abierto')
                                     = 'abierto' as abierto
                              from public.asientos a
                             where a.origen_tabla = 'horas_devengo' and a.camino not in ('reverso', 'reverso_automatico')
                               and not exists (select 1 from public.asientos x where x.reversa_a = a.id and x.camino = 'reverso')) dv
                      cross join lateral (select rh.horas_id, rh.horas, v.id as reparto_id
                                            from jsonb_array_elements(case when jsonb_typeof(dv.procedencia->'documento'->'horas') = 'array'
                                                                           then dv.procedencia->'documento'->'horas' else '[]'::jsonb end) d
                                            join public.jornal_reparto_horas rh
                                              on rh.horas_id = (case when d->>'horas_id' ~ '^-?[0-9]{1,18}$' then (d->>'horas_id')::bigint end)
                                            join viv v on v.id = rh.reparto_id and not v.reversado
                                            join public.asientos ja on ja.id = v.asiento_id
                                           where ja.fecha_contable <= dv.fin) x
                     group by dv.mes, dv.numero, dv.abierto) y) t
    union all
    -- 60: cada persona activa se reconoce sin dudas y va a una cuenta que sirve; la configuración también
    select 60, 'jornal: cada persona dada de alta se reconoce sin dudas y va a una cuenta que sirve', 'aviso', t.n = 0,
           case when t.n = 0 then format('%s persona(s) activa(s): patrones válidos, ningún pago casa con dos, y sus cuentas sirven.', t.total)
                else left(t.d, 1500) || ' → corrígelo en las personas del jornal (su patrón o su cuenta) o en los ajustes del jornal.' end
      from (select (select count(*) from public.jornal_personas jp where jp.activa) as total, count(*) as n, string_agg(y.que, '; ') as d
              from (select format('%s: %s', coalesce(pf.nombre, jp.usuario_id::text), public.fn_jornal_patron_mal(jp.patron)) as que
                      from public.jornal_personas jp left join public.perfiles pf on pf.id = jp.usuario_id
                     where jp.activa and public.fn_jornal_patron_mal(jp.patron) is not null
                    union all
                    select format('%s: %s', coalesce(pf.nombre, jp.usuario_id::text), public.fn_jornal_cuenta_mal(jp.cuenta, 'obra'))
                      from public.jornal_personas jp left join public.perfiles pf on pf.id = jp.usuario_id
                     where jp.activa and jp.cuenta is not null and public.fn_jornal_cuenta_mal(jp.cuenta, 'obra') is not null
                    union all
                    select 'la cuenta del jornal: ' || public.fn_jornal_cuenta_mal(c.cuenta_defecto, 'obra')
                      from public.jornal_config c where c.id = 1 and public.fn_jornal_cuenta_mal(c.cuenta_defecto, 'obra') is not null
                    union all
                    select 'la cuenta de lo sin obra: ' || public.fn_jornal_cuenta_mal(c.cuenta_sin_obra, 'sin_obra')
                      from public.jornal_config c
                     where c.id = 1 and c.cuenta_sin_obra is not null and public.fn_jornal_cuenta_mal(c.cuenta_sin_obra, 'sin_obra') is not null
                    union all
                    -- (los patrones válidos, juntados UNA vez por consulta: la subconsulta no depende del cargo y
                    -- Postgres la calcula una sola vez. Antes fn_jornal_patron_mal corría por cada cargo y cada
                    -- persona. Los mismos patrones, repetidos incluidos: el mismo número. B2, 14-dic-2026)
                    select format('el pago del %s por %s («%s») casa con %s personas', mm.fecha, -mm.monto, left(coalesce(mm.descripcion, ''), 60), k.n)
                      from public.movimientos_banco mm
                      cross join lateral (select count(*) as n
                                            from unnest((select array_agg(jp.patron) from public.jornal_personas jp
                                                          where jp.activa and public.fn_jornal_patron_mal(jp.patron) is null)) pv(patron)
                                           where public.fn_jornal_texto(mm.desc_norm, mm.memo) ~* pv.patron) k
                     where mm.estado = 'pendiente' and mm.monto < 0 and k.n > 1) y) t
    union all
    -- 70 (un aviso): ningún pago de una persona dada de alta resuelto en la Bandeja por OTRO camino (clasificado a mano, o
    --     aprobada la propuesta de la IA) mientras tiene horas sin pago en esas semanas (fn_jornal_fuera). Si era su pago por
    --     horas, su costo está entero donde se clasificó —sin su nombre: el 1099 por tercero no lo suma— y esas horas salen,
    --     además, a estándar: la semana cuenta dos veces en el costo con estándar. Un aviso: puede ser otra cosa de verdad (un
    --     reembolso), y entonces se va solo cuando esas horas tengan su pago.
    select 70, 'jornal: ningún pago de una persona dada de alta resuelto fuera del jornal', 'aviso', t.n = 0,
           case when t.n = 0
                then 'Ningún pago ya resuelto en la Bandeja por otro camino es de una persona del jornal con horas sin pago en esas semanas.'
                else left(t.d, 1500) || ' → si era su pago por horas, su costo quedó entero donde se clasificó (y sin su nombre: no suma '
                     'para su 1099), y sus horas de esas semanas salen además a estándar. Des-cásalo en la Bandeja, con su motivo, y '
                     'repártelo por sus horas. Si de verdad era otra cosa (un reembolso), déjalo: este aviso se va cuando esas horas '
                     'tengan su pago.' end
      from (select count(*) as n,
                   string_agg(format('el pago del %s a %s por %s (%s%s): %s h suyas sin pago del %s al %s', y.fecha, coalesce(y.persona, '?'),
                                     public.fn_jornal_usd(y.monto), coalesce(y.resuelto_como, 'casado'),
                                     coalesce(', asiento ' || y.asiento, ''), public.fn_jornal_h(y.h), y.desde, y.hasta),
                              '; ' order by y.fecha, y.movimiento_id) as d
              from (select f.movimiento_id, f.fecha, f.monto, f.persona, f.resuelto_como, f.asiento, f.desde, f.hasta, sum(f.horas) as h
                      from public.fn_jornal_fuera() f
                     group by f.movimiento_id, f.fecha, f.monto, f.persona, f.resuelto_como, f.asiento, f.desde, f.hasta) y) t
    union all
    -- 80 (un aviso): ninguna propuesta de la IA (c8) abierta en un pago ya repartido (fn_jornal_ia): la pendiente, que ya no se
    --     puede aprobar (el movimiento está casado) y enciende la alarma 71 de c8 a los 7 días y su cuadre 64 el día que la obra
    --     que proponía se termina; y la aprobada o editada cuyo asiento se reversó (Edgar la aceptó y después des-casó el pago
    --     para repartirlo), que deja su cuadre 60 en rojo. El cierre de c9 toma los cuadres de c8 por «detiene». c10 no las
    --     puede cerrar (c8 es de su función de borde): las enseña, con qué hacer.
    select 80, 'jornal: ninguna propuesta de la IA abierta en un pago ya repartido', 'aviso', t.n = 0,
           case when t.n = 0 then 'Ningún pago repartido tiene una propuesta de la IA pendiente, ni una aprobada cuyo asiento ya no vive.'
                else left(t.d, 1500) || ' → ya no se pueden aprobar (ese pago está repartido) y la IA contable las sigue contando como '
                     'abiertas: pueden frenar el cierre del mes. Hay que cerrarlas: a la pendiente se le dice «No es eso»; la aprobada '
                     'cuyo asiento se reversó se cierra con su motivo. Si la Bandeja no lo hizo al repartir, vuelve a abrirla; si siguen '
                     'aquí, avisa.' end
      from (select count(*) as n,
                   string_agg(format('el pago del %s a %s (%s): su propuesta de la IA %s%s', v.fecha_pago, coalesce(v.persona, '?'),
                                     public.fn_jornal_usd(v.monto),
                                     case i.clase when 'pendiente' then 'sigue pendiente'
                                          else format('está %s y su asiento %s ya no vive', i.estado, coalesce(i.asiento, '(no tiene)')) end,
                                     coalesce(' (proponía ' || i.resumen || ')', '')), '; ' order by v.fecha_pago, i.propuesta_id) as d
              from public.fn_jornal_ia(null) i
              join viv v on v.movimiento_id = i.movimiento_id) t
    union all
    -- 85 (un aviso; v5, 15-nov-2026: la cuadrilla, sola): ningún pago a la cuadrilla sigue en la Bandeja con la semana que paga
    --     ya terminada. Lo que la base reconoce como un pago a la cuadrilla (por el patrón de la persona, o porque Edgar dijo de
    --     quién es: un cheque) entra solo en cuanto termina su semana, si nada pide decidir. El que sigue ahí después NO entró
    --     solo: pide una respuesta de Edgar (su tarjeta de la Bandeja dice cuál, en una frase), Edgar lo deshizo antes, o lo
    --     automático está apagado. Se mira sin calcular cada reparto (cuesta poco: lo leen el cierre y la ronda de cada noche).
    --     Y dice cómo terminó la última corrida sin pantalla (la tarea de madrugada), en rojo si falló.
    select 85, 'jornal: ningún pago a la cuadrilla espera en la Bandeja con su semana ya terminada', 'aviso', t.n = 0 and t.err is null,
           case when t.n = 0 and t.err is null
                then format('La cuadrilla, sola (%s): ningún pago a la cuadrilla espera en la Bandeja con la semana que paga ya terminada.%s',
                            case when t.solo then 'encendida' else 'APAGADA: cada pago espera el «Así es» de Edgar' end,
                            case when t.ult_el is not null
                                 then format(' La última corrida sin pantalla, el %s: registró %s y %s quedaron esperando una respuesta.',
                                             public.fn_jornal_dia(public.fn_fecha_miami(t.ult_el), true), t.ult_reg, t.ult_preg)
                                 else '' end)
                else concat_ws(' ',
                       case when t.n > 0
                            then format('%s pago(s) a la cuadrilla por %s (el más viejo, del %s) siguen en la Bandeja con la semana que pagan ya '
                                        'terminada: %s → abre la Bandeja: cada uno dice ahí, en una frase, qué le falta; contéstalo, o '
                                        'acéptalo con «Así es».', t.n, public.fn_jornal_usd(t.monto), public.fn_jornal_dia(t.viejo, true),
                                        case when t.solo then 'no entraron solos (algo pide tu respuesta, o los deshiciste antes).'
                                             else 'el registro automático está apagado (Costo por obra → Ajustes).' end) end,
                       case when t.err is not null
                            then format('La última corrida sin pantalla (el %s) falló: %s → avisa; mientras, los pagos entran solos al '
                                        'abrir Contabilidad.', public.fn_jornal_dia(public.fn_fecha_miami(t.ult_el), true), left(t.err, 300)) end) end
      from (select count(*) as n, coalesce(sum(q.monto), 0) as monto, min(q.fecha) as viejo,
                   coalesce((select c.solo from public.jornal_config c where c.id = 1), false) as solo,
                   (select c.solo_ultimo->>'error' from public.jornal_config c where c.id = 1) as err,
                   (select (c.solo_ultimo->>'el')::timestamptz from public.jornal_config c where c.id = 1) as ult_el,
                   (select coalesce((c.solo_ultimo->>'registrados')::int, 0) from public.jornal_config c where c.id = 1) as ult_reg,
                   (select coalesce((c.solo_ultimo->>'preguntan')::int, 0) + coalesce((c.solo_ultimo->>'dijo_no')::int, 0)
                      from public.jornal_config c where c.id = 1) as ult_preg
              from (select mm.fecha, -mm.monto as monto
                      from public.movimientos_banco mm
                     where mm.estado = 'pendiente' and mm.monto < 0
                       and not exists (select 1 from public.jornal_pagos gp where gp.movimiento_id = mm.id and gp.no_cuadrilla)
                       and (exists (select 1 from public.jornal_pagos gp where gp.movimiento_id = mm.id and gp.usuario_id is not null)
                            or exists (select 1 from public.jornal_personas jp
                                        where jp.activa and public.fn_jornal_texto(mm.desc_norm, mm.memo) ~* jp.patron))
                       and (select pr.hasta from public.fn_jornal_periodo(mm.fecha) pr) < (select public.fn_fecha_miami(now()))) q) t
    union all
    -- 90: las protecciones de la capa (como el 63 de c8, por nombre exacto)
    select 90, 'jornal: protecciones de la capa', 'cuadre', t.n = 0,
           case when t.n = 0 then 'Ninguna función de c10 es SECURITY DEFINER ni la ejecutan anon o service_role; las tablas con RLS y su guarda; las vistas security_invoker.'
                else left(t.d, 1500) || ' → vuelve a pegar c10-costo-obra.sql (lo pone como debe).' end
      from (select count(*) as n, string_agg(y.que, '; ') as d
              from (select c10.nombre || ' es SECURITY DEFINER' as que from c10 where c10.prosecdef
                    union all
                    select format('%s la puede ejecutar %s', c10.nombre, g.r)
                      from c10 cross join (values ('anon'), ('service_role')) g(r)
                     where has_function_privilege(g.r, c10.oid, 'execute')
                    union all
                    select c10.nombre || ' la puede ejecutar authenticated'
                      from c10
                     where c10.nombre in ('fn_jornal_precondiciones', 'fn_jornal_guarda', 'fn_jornal_pegado', 'fn_jornal_solo_programado')
                       and has_function_privilege('authenticated', c10.oid, 'execute')
                    union all
                    select c.relname || case when not c.relrowsecurity then ' sin RLS' else ' sin su policy de lectura del dueño' end
                      from pg_catalog.pg_class c
                     where c.relnamespace = 'public'::regnamespace and c.relkind = 'r'
                       and c.relname in ('jornal_config', 'jornal_personas', 'jornal_repartos', 'jornal_reparto_lineas', 'jornal_reparto_horas',
                                         'jornal_pagos')
                       and (not c.relrowsecurity
                            or not exists (select 1 from pg_catalog.pg_policy pl
                                            where pl.polrelid = c.oid and pl.polname = c.relname || '_dueno' and pl.polcmd = 'r'))
                    union all
                    select format('%s puede %s en %s', g.r, q.q, c.relname)
                      from pg_catalog.pg_class c
                      cross join (values ('anon'), ('service_role')) g(r)
                      cross join (values ('SELECT'), ('INSERT'), ('UPDATE'), ('DELETE'), ('TRUNCATE')) q(q)
                     where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'v')
                       and c.relname in ('jornal_config', 'jornal_personas', 'jornal_repartos', 'jornal_reparto_lineas', 'jornal_reparto_horas',
                                         'jornal_pagos', 'v_jornal_pendientes', 'v_jornal_repartos', 'v_jornal_personas', 'v_jornal_control',
                                         'v_jornal_cheques', 'v_margen_obra', 'v_margen_control')
                       and has_table_privilege(g.r, c.oid, q.q)
                    union all
                    select format('authenticated puede %s en %s', q.q, c.relname)
                      from pg_catalog.pg_class c
                      cross join (values ('DELETE'), ('TRUNCATE')) q(q)
                     where c.relnamespace = 'public'::regnamespace and c.relkind = 'r'
                       and c.relname in ('jornal_config', 'jornal_personas', 'jornal_repartos', 'jornal_reparto_lineas', 'jornal_reparto_horas',
                                         'jornal_pagos')
                       and has_table_privilege('authenticated', c.oid, q.q)
                    union all
                    select c.relname || ' sin security_invoker'
                      from pg_catalog.pg_class c
                     where c.relnamespace = 'public'::regnamespace and c.relkind = 'v'
                       and c.relname in ('v_jornal_pendientes', 'v_jornal_repartos', 'v_jornal_personas', 'v_jornal_control', 'v_jornal_cheques',
                                         'v_margen_obra', 'v_margen_control')
                       and not coalesce((select o.option_value::boolean from pg_options_to_table(c.reloptions) o
                                          where o.option_name = 'security_invoker'), false)
                    union all
                    select format('la guarda %s de %s %s', x.tg, x.t,
                                  case when tg.oid is null then 'no está' when tg.tgenabled not in ('O', 'A') then 'está apagada'
                                       else 'tiene otra función' end)
                      from (select t.t, 'trg_' || t.t || s.s as tg
                              from (values ('jornal_config'), ('jornal_personas'), ('jornal_repartos'), ('jornal_reparto_lineas'),
                                           ('jornal_reparto_horas'), ('jornal_pagos')) t(t)
                              cross join (values ('_guarda'), ('_sin_truncate')) s(s)) x
                      left join pg_catalog.pg_trigger tg on tg.tgrelid = to_regclass('public.' || x.t) and tg.tgname = x.tg
                     where tg.oid is null or tg.tgenabled not in ('O', 'A')
                        or tg.tgfoid is distinct from to_regprocedure('public.fn_jornal_guarda()')) y) t
  ) z
 where (select public.fn_jornal_ve())
$vista$;
  exception when lock_not_available or deadlock_detected then
    raise exception using errcode = 'MX000',
      message = format('El arreglo B2 NO se aplicó, no se tocó nada: la vista del control del jornal estaba ocupada (la app la estaba '
                       'leyendo: %s). Pega el arreglo otra vez en un minuto, mejor con la Bandeja cerrada.', sqlstate);
  end;
end $$;

-- ---------------------------------------------------------------------
-- 3 · LO QUE SE COMPRUEBA DESPUÉS, en la misma transacción. Si algo no
--     sale, MX000 y no queda nada.
-- ---------------------------------------------------------------------
do $$
declare
  c_nueva  constant text := 'b0940255388405e7c9119ad3e4e3bbfb';
  v_filas  text[] := '{}';
  v_h      text := md5(pg_get_viewdef('public.v_jornal_control'::regclass, true));
  v_x      text;
  v_dueno  uuid;
  v_foto   text;
  v_n      int;
  v_jwt    text := current_setting('request.jwt.claims', true);
  v_sub    text := current_setting('request.jwt.claim.sub', true);
begin
  if v_h is distinct from c_nueva then
    raise exception using errcode = 'MX000',
      message = format('El arreglo B2 NO se aplicó, no se tocó nada: la vista quedó con la huella %s, y es %s.', v_h, c_nueva);
  end if;
  if (select c.reloptions from pg_class c where c.oid = 'public.v_jornal_control'::regclass) is distinct from '{security_invoker=true}'
     or (select concat_ws(' | ', c.relacl::text, pg_get_userbyid(c.relowner), obj_description(c.oid, 'pg_class'))
           from pg_class c where c.oid = 'public.v_jornal_control'::regclass) is distinct from current_setting('mx_b2.permisos') then
    raise exception using errcode = 'MX000',
      message = 'El arreglo B2 NO se aplicó, no se tocó nada: la vista no quedó con sus opciones, sus permisos, su dueño o su comentario.';
  end if;
  v_filas := v_filas || case when current_setting('mx_b2.ya') = 'si'
    then 'ok: ya estaba: el control del jornal (v_jornal_control) ya junta los patrones de la cuadrilla una vez. No se tocó nada'
    else 'ok: el control del jornal (v_jornal_control) junta los patrones de la cuadrilla una vez por consulta, no una vez por cargo y persona (la vista de la c10-costo-obra.sql de hoy)' end;
  v_filas := v_filas || format('ok: su huella es la de la c10 de hoy (%s…), sigue con security_invoker, y sus permisos, su dueño y su comentario no cambiaron',
                               left(v_h, 8));
  -- Lo que ve el dueño: las mismas filas, letra por letra.
  -- (como la app: hace falta poder ponerse su rol; el SQL Editor de Supabase puede)
  if pg_has_role('authenticated', 'member') then
    select p.id into v_dueno from public.perfiles p where p.rol = 'dueno' and coalesce(p.activo, true) order by p.creado, p.id limit 1;
  end if;
  if v_dueno is not null then
    perform set_config('request.jwt.claims', json_build_object('sub', v_dueno, 'role', 'authenticated', 'aal', 'aal2')::text, true);
    perform set_config('request.jwt.claim.sub', v_dueno::text, true);
    execute 'set local role authenticated';
    select count(*) || ':' || coalesce(md5(string_agg(t::text, chr(10) order by t.orden, t.cuadre)), '') into v_foto
      from public.v_jornal_control t;
    select count(*) into v_n from public.v_jornal_control t where t.orden = 60 and not t.ok;
    execute 'reset role';
    perform set_config('request.jwt.claims', coalesce(v_jwt, ''), true);
    perform set_config('request.jwt.claim.sub', coalesce(v_sub, ''), true);
  end if;
  if coalesce(v_foto, '') is distinct from current_setting('mx_b2.foto') then
    raise exception using errcode = 'MX000',
      message = 'El arreglo B2 NO se aplicó, no se tocó nada: el dueño no ve en el control del jornal lo mismo que antes. Puede ser que '
                'la app escribiera mientras se pegaba: pégalo otra vez con la Bandeja cerrada; si vuelve a salir, avisa.';
  end if;
  v_filas := v_filas || case when not pg_has_role('authenticated', 'member')
    then 'ok: (no se leyó el control como el dueño: desde aquí no se puede leer como la app; lo demás se comprobó igual)'
    when v_dueno is null then 'ok: (no hay un dueño activo en perfiles con quien leer el control)'
    else format('ok: el dueño ve en el control del jornal exactamente lo mismo que antes (%s filas, letra por letra; la 60, la de las personas de la cuadrilla, %s)',
                split_part(current_setting('mx_b2.foto'), ':', 1), case when v_n = 0 then 'en verde' else 'en aviso, como antes' end) end;
  v_filas := v_filas || 'ok: listo. No hay que hacer nada más: la app no cambia'::text;
  perform set_config('mx_b2.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_b2.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
