-- =====================================================================
-- Arreglo C-F7 y C-F8 (9-dic-2026): EL PAGO DE LOS AYUDANTES. Para la base
-- de Supabase, con los puentes (c3-puentes.sql) de la marca 2026120301,
-- Costo por obra (c10-costo-obra.sql) de la marca 2026111501 y la nómina
-- (c15-nomina.sql) pegados. Se pega ENTERO en el SQL Editor y se ejecuta
-- (Run) de una vez. Pegarlo dos veces no cambia nada. Va DESPUÉS de los
-- archivos 8, 9, 10 y 11 del lote y de los arreglos del 9-dic
-- (2026-12-09-freno-banco.sql y 2026-12-09-monto-c4.sql), aunque no depende
-- de ellos (no toca el banco, la Bandeja, los estados ni las facturas).
--
-- POR QUÉ. Dos fallas del pago de los ayudantes:
--   · C-F7. Cuando el Zelle de un ayudante no se acepta con «Así es» (que lo
--     reparte por sus horas) sino que se clasifica a mano en la Bandeja
--     («Otra cosa… → un costo»), la app no sabe qué horas pagó. Si después
--     se devengaba ese mes (select fn_horas_devengar('AAAA-MM');), esas
--     horas entraban otra vez: el mismo costo, dos veces en el mes. Y si el
--     devengo del mes se había deshecho, la app misma mandaba devengarlas.
--   · C-F8. La app reconoce el pago de cada ayudante por su nombre en la
--     descripción del banco. Si en la app tiene UN solo nombre, un Zelle a
--     otra persona que se llame igual podía entrar solo como pago de sus
--     horas.
--
-- QUÉ HACE: lo mismo que dejan la c3-puentes.sql, la c10-costo-obra.sql y
-- la c15-nomina.sql de hoy, sin volver a pegarlas enteras.
--   1. Los puentes (c3; su marca sube a 2026120901). Devengar un mes FRENA
--      Y LO EXPLICA si hay un pago a quien cobra por horas clasificado a
--      mano en la Bandeja, con horas suyas aprobadas de esa semana o de la
--      anterior sin pago repartido: dice de quién es el pago, de qué día y
--      cuántas horas, y cómo se resuelve (des-casarlo y aceptarlo con «Así
--      es», o decir «No es de la cuadrilla» y clasificarlo otra vez). No
--      adivina: ni da esas horas por pagadas ni las devenga. Lo mismo dicen
--      el control «devengo» de los puentes y el cierre del mes (que no deja
--      cerrar así). Solo en un mes abierto y solo si ese mes se devenga: el
--      mes que nunca se devengó sigue como estaba.
--   2. Costo por obra (c10; su marca sube a 2026120901). A quien la app dio
--      de alta sola con un nombre de UNA palabra, su pago se propone en la
--      Bandeja (su tarjeta, con el reparto hecho) y espera el «Así es»: ya
--      no entra solo. Entra solo quien se reconoce por nombre y apellido, o
--      por el patrón puesto en Costo por obra → Personas.
--   3. La nómina (c15). Su aviso de «lo trabajado y sin pagar» (el 80) ya no
--      dice «si quieres, devéngalo» del mes que los puentes piden devengar
--      otra vez: dice lo mismo que ellos.
--   4. Las huellas del libro se sellan otra vez (cambian las de las cuatro
--      funciones de los puentes; las demás quedan igual). Pegado otra vez,
--      ya no hace falta y no se toca nada.
--   No toca ninguna tabla, vista, trigger ni permiso, ni nada de lo
--   guardado: los asientos, las horas, los pagos del banco, las personas y
--   los repartos quedan como estaban. No deshace nada de lo ya registrado.
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera: las tres capas
-- pegadas, cada una en su marca de antes (o ya en la de hoy, si se pega
-- otra vez), las seis funciones que cambia tal como las dejó su archivo,
-- las huellas del libro como las dejó su último pegado y las protecciones
-- del libro y de los puentes en verde. Si no, para con MX000, no toca nada
-- y dice por qué. AL FINAL comprueba en la base lo que arregla y enseña
-- filas que empiezan por «ok:»; si algo no sale como se espera, para con
-- MX000 y no queda nada hecho.
--
-- DESPUÉS: nada obligatorio. Si la fila de Costo por obra nombra a alguien
-- con un solo nombre —porque ya está así en Costo por obra → Personas, o
-- porque todavía no está y la app lo daría de alta sola con ese nombre—,
-- pon su nombre y apellido en Costo por obra → Personas (como los escribe
-- el banco) para que sus pagos entren solos; mientras, esperan el «Así
-- es». Si la fila del control «devengo» sale en rojo por un pago
-- clasificado a mano en un mes ya devengado, contéstalo como dice. Mejor pegarlo con la app cerrada: si alguien está registrando algo
-- en ese instante, para (un candado no llegó en medio segundo), no toca
-- nada y se vuelve a pegar.
-- =====================================================================
set local lock_timeout = '500ms';

-- ---------------------------------------------------------------------
-- 1 · LO QUE SE ESPERA ANTES (solo lee). Y la foto de lo guardado: al
--     final se comprueba que nada cambió.
-- ---------------------------------------------------------------------
do $$
declare
  v_x   text;
  v_f   text := '';
  v_v3  bigint;
  v_v10 bigint;
  v_h   text;
  v_n3  int := 0;
  v_hue text;
  v_lib jsonb;
  v_pue jsonb;
  v_ya3 boolean; v_ya10 boolean; v_ya15 boolean;
  r     record;
begin
  foreach v_x in array array['fn_puente_version()', 'fn_puente_devengo_corte(bigint[],date)', 'fn_puente_devengo_plan(text)',
                             'fn_puente_periodos_devengo()', 'fn_puentes_verificar()', 'fn_horas_devengar(text)',
                             'fn_verificar_cadena()', 'fn_libro_huellas()', 'fn_libro_huellas_calcular()',
                             'fn_libro_huellas_sellar(text)', 'fn_desde_editor()',
                             'fn_jornal_version()', 'fn_jornal_frenos(uuid,jsonb)', 'fn_jornal_solo(jsonb)', 'fn_jornal_pago(jsonb)',
                             'fn_jornal_cuadrilla()',
                             'fn_nomina_control_filas(boolean)', 'fn_nomina_control()'] loop
    if to_regprocedure('public.' || v_x) is null then
      v_f := v_f || case when v_f = '' then '' else ', ' end || v_x;
    end if;
  end loop;
  if v_f <> '' or to_regclass('public.puente_documentos') is null or to_regclass('public.jornal_personas') is null
     or to_regclass('public.jornal_pagos') is null or to_regclass('public.jornal_repartos') is null
     or to_regclass('public.movimientos_banco') is null or to_regclass('public.nomina_corridas') is null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo de los ayudantes (C-F7 y C-F8) NO se aplicó, no se tocó nada: esta base no tiene pegados como se '
                       'espera los puentes (c3-puentes.sql), Costo por obra (c10-costo-obra.sql) y la nómina (c15-nomina.sql)%s. Va '
                       'después de los archivos del lote de diciembre.', case when v_f <> '' then ' (falta ' || v_f || ')' else '' end);
  end if;
  if not public.fn_desde_editor() then
    raise exception using errcode = 'MX000',
      message = 'El arreglo de los ayudantes (C-F7 y C-F8) NO se aplicó, no se tocó nada: se pega en el SQL Editor de Supabase.';
  end if;
  -- Las marcas.
  v_v3 := public.fn_puente_version();
  if v_v3 is distinct from 2026120301 and v_v3 is distinct from 2026120901 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo de los ayudantes (C-F7 y C-F8) NO se aplicó, no se tocó nada: es para los puentes de la marca '
                       '2026120301, y esta base tiene los de la %s. %s', v_v3,
                       case when v_v3 > 2026120901 then 'Esos puentes son más nuevos que este arreglo: pega las capas de hoy enteras '
                                                        '(c3-puentes.sql, c10-costo-obra.sql y c15-nomina.sql) en vez de este archivo.'
                            else 'Pega antes los archivos del lote de diciembre (el arreglo 2026-12-03-retencion-cero.sql deja esa '
                                 'marca), o la c3-puentes.sql de hoy, entera.' end);
  end if;
  execute 'select public.fn_jornal_version()' into v_v10;
  if v_v10 is distinct from 2026111501 and v_v10 is distinct from 2026120901 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo de los ayudantes (C-F7 y C-F8) NO se aplicó, no se tocó nada: es para Costo por obra de la marca '
                       '2026111501, y esta base tiene la %s. Pega la c10-costo-obra.sql de hoy, entera (y la c3-puentes.sql y la '
                       'c15-nomina.sql de hoy), en vez de este archivo.', v_v10);
  end if;
  -- Las funciones que este arreglo cambia, tal como las dejó su archivo: la de antes o la de hoy (su huella: el texto de la
  -- función sin espacios ni saltos de línea de más, para que no dependa de cómo se pegó).
  for r in select * from (values
             ('fn_puente_devengo_corte(bigint[],date)', '41db5bf074d1e7c26102118284e6c21c', '715103599bfff9b2548a314b393559dc', 'c3-puentes.sql'),
             ('fn_puente_devengo_plan(text)',           'c8b2f9fd5286753a62a757f97cb83233', 'e0c56d7d4d59b8a182fd5f5be0950b94', 'c3-puentes.sql'),
             ('fn_puente_periodos_devengo()',           '20bc46b39866a05f9f1c56ac6283ee81', 'a634e1b66a8cdac5d1e7bfcadc3fb63f', 'c3-puentes.sql'),
             ('fn_puentes_verificar()',                 '97bf36c85da7f419e523c8afb87d4f0a', 'afcc9f8cf163e16f975bfcccc1232011', 'c3-puentes.sql'),
             ('fn_jornal_frenos(uuid,jsonb)',           'e3572b34483b1b9d1a3a285cf6f08582', '1afde30f65e46623a00dfeaf916caca0', 'c10-costo-obra.sql'),
             ('fn_nomina_control_filas(boolean)',       '6911bbd89483299647097e86a052b4bf', '2305c23c2f5bd849acaaf52e011ef061', 'c15-nomina.sql'))
           as t(fn, antes, hoy, archivo)
  loop
    select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) into v_h
      from pg_proc p where p.oid = to_regprocedure('public.' || r.fn);
    if v_h is distinct from r.antes and v_h is distinct from r.hoy then
      raise exception using errcode = 'MX000',
        message = format('El arreglo de los ayudantes (C-F7 y C-F8) NO se aplicó, no se tocó nada: la función %s no es la de %s que se '
                         'espera, ni la de antes ni la de hoy (su huella es %s): alguien la cambió, y este arreglo la pisaría. Avisa '
                         'antes de seguir; si el cambio es bueno, se pega la %s de hoy, entera.', r.fn, r.archivo, v_h, r.archivo);
    end if;
    if r.archivo = 'c3-puentes.sql' and v_h = r.hoy then v_n3 := v_n3 + 1; end if;
    if r.archivo = 'c10-costo-obra.sql' then v_ya10 := (v_h = r.hoy); end if;
    if r.archivo = 'c15-nomina.sql' then v_ya15 := (v_h = r.hoy); end if;
  end loop;
  v_ya3 := (v_v3 = 2026120901);
  if (v_ya3 and v_n3 <> 4) or (not v_ya3 and v_n3 <> 0) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo de los ayudantes (C-F7 y C-F8) NO se aplicó, no se tocó nada: los puentes dicen que son de la marca '
                       '%s, pero %s de sus 4 funciones del devengo son las de hoy: están a medias. Pega la c3-puentes.sql de hoy, '
                       'entera.', v_v3, v_n3);
  end if;
  if v_ya10 is distinct from (v_v10 = 2026120901) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo de los ayudantes (C-F7 y C-F8) NO se aplicó, no se tocó nada: Costo por obra dice que es de la '
                       'marca %s, pero su función fn_jornal_frenos no es la de esa marca. Pega la c10-costo-obra.sql de hoy, entera.',
                       v_v10);
  end if;
  -- Las huellas del libro, como las selló su último pegado (vigilan también las funciones y los triggers de los puentes): este
  -- arreglo las vuelve a sellar, y encima de algo cambiado lo daría por bueno.
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
    full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
           on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo de los ayudantes (C-F7 y C-F8) NO se aplicó, no se tocó nada: lo del libro o de los puentes cambió '
                       'desde su último pegado (%s). Este arreglo vuelve a sellar sus huellas y, encima de algo cambiado, lo daría '
                       'por bueno. Mira qué es (select * from fn_verificar_cadena();) y avisa antes de pegar nada.', left(v_hue, 600));
  end if;
  select jsonb_object_agg(c.control, jsonb_build_object('ok', c.ok, 'detalle', c.detalle)) into v_lib from public.fn_verificar_cadena() c;
  if (v_lib->'triggers'->>'ok')::boolean is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo de los ayudantes (C-F7 y C-F8) NO se aplicó, no se tocó nada: las protecciones del libro no están '
                       'en verde (control triggers de fn_verificar_cadena), y eso va antes. Lo que dicen: %s. Avisa antes de pegar '
                       'nada.', coalesce(left(v_lib->'triggers'->>'detalle', 600), 'no salió su fila'));
  end if;
  select jsonb_object_agg(p.control, jsonb_build_object('ok', p.ok, 'detalle', p.detalle)) into v_pue from public.fn_puentes_verificar() p;
  if (v_pue->'triggers'->>'ok')::boolean is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo de los ayudantes (C-F7 y C-F8) NO se aplicó, no se tocó nada: las protecciones de los puentes no '
                       'están en verde (control triggers de fn_puentes_verificar), y eso va antes (pega la c3-puentes.sql de hoy, '
                       'entera). Lo que dicen: %s', coalesce(left(v_pue->'triggers'->>'detalle', 600), 'no salió su fila'));
  end if;
  perform set_config('mx_cf7.ya', concat_ws(',', case when v_ya3 then 'c3' end, case when v_ya10 then 'c10' end,
                                            case when v_ya15 then 'c15' end), true);
  perform set_config('mx_cf7.devengo_antes', coalesce(v_pue->'devengo'->>'ok', ''), true);
  -- La foto de lo guardado.
  perform set_config('mx_cf7.foto', (
    select md5(concat_ws('|',
      (select count(*) || ':' || coalesce(max(a.cadena_pos), 0) from public.asientos a),
      (select count(*)::text from public.asiento_lineas),
      (select count(*) || ':' || coalesce(md5(string_agg(format('%s|%s|%s|%s', h.id, h.horas, h.proyecto_id, h.aprobado_el), ',' order by h.id)), '')
         from public.horas h),
      (select count(*) || ':' || coalesce(md5(string_agg(format('%s|%s|%s', m.id, m.estado, m.asiento_id), ',' order by m.id)), '')
         from public.movimientos_banco m),
      (select count(*) || ':' || coalesce(md5(string_agg(md5(j::text), ',' order by j.usuario_id)), '') from public.jornal_personas j),
      (select count(*) || ':' || coalesce(md5(string_agg(md5(g::text), ',' order by g.movimiento_id)), '') from public.jornal_pagos g),
      (select count(*) || ':' || coalesce(md5(string_agg(format('%s|%s|%s', x.id, x.estado, x.asiento_id), ',' order by x.id)), '')
         from public.jornal_repartos x),
      (select count(*) || ':' || coalesce(md5(string_agg(format('%s|%s|%s|%s|%s|%s', d.tabla, d.documento_id, d.estado, d.codigo,
                                                                d.asiento_id, d.firma), ',' order by d.tabla, d.documento_id)), '')
         from public.puente_documentos d),
      (select count(*) || ':' || coalesce(md5(string_agg(format('%s|%s', k.id, k.estado), ',' order by k.id)), '')
         from public.nomina_corridas k),
      (select string_agg(format('%s:%s', p.periodo, p.estado), ',' order by p.periodo) from public.periodos p)))), true);
end $$;

-- ---------------------------------------------------------------------
-- 2 · LOS PUENTES (c3): las cuatro funciones del devengo y la marca, las
--     de la c3-puentes.sql de hoy, tal cual. (El porqué de cada una, en la
--     cabecera de ese archivo: «CAMBIO DEL 9-dic-2026 (C-F7)».)
-- ---------------------------------------------------------------------
create or replace function public.fn_puente_devengo_corte(p_ids bigint[], p_hasta date)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_marca text := 'no_esta';
  v_error text;
  v_h     bigint[] := '{}';
  v_c     uuid[]   := '{}';
  v_pag   jsonb;
  -- (14-nov-2026: los jornales)
  v_jor   text := 'no_esta';
  v_jerr  text;
  v_pagj  jsonb := '[]'::jsonb;
  -- (9-dic-2026, C-F7: los pagos clasificados a mano)
  v_mano  jsonb := '[]'::jsonb;
begin
  if to_regprocedure('public.fn_nomina_horas_con_pago()') is not null then
    -- (leída entera a dos listas antes de usar nada: si la lectura falla, no
    -- queda media respuesta)
    begin
      execute 'select coalesce(array_agg(n.horas_id::bigint), ''{}''), coalesce(array_agg(n.corrida_id::uuid), ''{}'') '
           || 'from public.fn_nomina_horas_con_pago() n '
           || 'where n.horas_id = any ($1) and n.corrida_id is not null'
         into v_h, v_c
        using coalesce(p_ids, '{}'::bigint[]);
      v_marca := 'ok';
    exception when others then
      v_marca := 'error';
      v_error := sqlstate || ': ' || left(sqlerrm, 200);
      v_h := '{}';
      v_c := '{}';
    end;
  end if;
  select coalesce(jsonb_agg(jsonb_build_object('horas_id', q.h, 'asiento', q.numero, 'fecha', q.fecha) order by q.h), '[]'::jsonb)
    into v_pag
    from (select distinct on (u.h) u.h, a.numero, a.fecha_contable as fecha
            from unnest(v_h, v_c) as u(h, c)
            join asientos a on a.origen_tabla = 'nomina_corridas' and a.origen_id = u.c::text
           where a.camino not in ('reverso', 'reverso_automatico')
             and not exists (select 1 from asientos r where r.reversa_a = a.id and r.camino = 'reverso')
             and a.fecha_contable <= p_hasta
           order by u.h, a.fecha_contable, a.cadena_pos) q;
  -- LOS JORNALES (14-nov-2026): los reportes que cubre un reparto aplicado
  -- cuyo asiento sigue vivo con fecha hasta p_hasta. (Leídos enteros antes
  -- de usar nada, como la marca: si la lectura falla, no queda media
  -- respuesta. CADA REPORTE SE BUSCA POR SU ÍNDICE, Y EN ESTE ORDEN: el
  -- reporte en el detalle de los repartos, su reparto, su asiento y su
  -- reverso. La consulta lo obliga —cada paso es una subconsulta que
  -- depende del anterior («lateral», con «offset 0» para que el
  -- planificador no la funda con las demás)—: un mes de miles de reportes y
  -- años de repartos se leen en milisegundos. Escrita como un cruce
  -- corriente, con las estadísticas de unas tablas recién cargadas o recién
  -- vaciadas el planificador creía los repartos de unas pocas filas y los
  -- recorría ENTEROS por cada reporte: medido en el banco con un mes de
  -- 3,000 reportes y 3,000 repartos, 12 s —el control de los puentes y el
  -- «Así es» de un Zelle, cortados por el tope de la API— en vez de 0.03 s.)
  if to_regclass('public.jornal_repartos') is not null and to_regclass('public.jornal_reparto_horas') is not null then
    begin
      if row_security_active('public.jornal_repartos'::regclass) or row_security_active('public.jornal_reparto_horas'::regclass) then
        raise exception using errcode = '42501',
          message = 'esta sesión no lee los repartos de los jornales enteros (sus permisos por fila)';
      end if;
      execute 'select coalesce(jsonb_agg(jsonb_build_object(''horas_id'', u.h, ''asiento'', q.numero, ''fecha'', q.fecha) order by u.h), '
           ||        '''[]''::jsonb) '
           ||   'from (select distinct t.h from unnest($1) as t(h)) u '
           ||  'cross join lateral ( '
           ||    'select a.numero, a.fecha_contable as fecha '
           ||      'from (select rh.reparto_id from public.jornal_reparto_horas rh where rh.horas_id = u.h offset 0) d '
           ||     'cross join lateral (select r.asiento_id from public.jornal_repartos r '
           ||                          'where r.id = d.reparto_id and r.estado = ''aplicado'' offset 0) r '
           ||     'cross join lateral (select a.id, a.numero, a.fecha_contable, a.cadena_pos from public.asientos a '
           ||                          'where a.id = r.asiento_id and a.camino not in (''reverso'', ''reverso_automatico'') '
           ||                            'and a.fecha_contable <= $2 offset 0) a '
           ||     'where not exists (select 1 from public.asientos x where x.reversa_a = a.id and x.camino = ''reverso'') '
           ||     'order by a.fecha_contable, a.cadena_pos '
           ||     'limit 1) q'
         into v_pagj
        using coalesce(p_ids, '{}'::bigint[]), p_hasta;
      -- (9-dic-2026, C-F7) LOS PAGOS CLASIFICADOS A MANO a quien cobra por
      -- horas: ver arriba. Primero las personas de esos reportes que cobran
      -- por horas (o de quienes Edgar dijo que es un pago); después, SUS
      -- pagos resueltos por otro camino en las fechas que tocan (desde la
      -- semana del reporte más viejo: el pago de una semana cubre esa y la
      -- anterior); y al final cada reporte con el primero de esos pagos en
      -- cuya ventana cae. El texto del banco se arma como lo arma c10
      -- (fn_jornal_texto: la descripción normalizada y la nota).
      if to_regclass('public.jornal_personas') is not null and to_regclass('public.movimientos_banco') is not null then
        if row_security_active('public.jornal_personas'::regclass) or row_security_active('public.movimientos_banco'::regclass)
           or (to_regclass('public.jornal_pagos') is not null and row_security_active('public.jornal_pagos'::regclass)) then
          raise exception using errcode = '42501',
            message = 'esta sesión no lee enteros los pagos del banco a quien cobra por horas (sus permisos por fila)';
        end if;
        execute 'with hh as materialized (select h.id, h.usuario_id, h.fecha from public.horas h where h.id = any ($1)), '
             ||      'jp as materialized (select j.usuario_id, j.patron from public.jornal_personas j '
             ||                           'where j.activa and j.usuario_id in (select hh.usuario_id from hh)), '
             ||      'mv as materialized ( '
             ||        'select m.id, m.fecha, a.numero, a.cadena_pos, q.usuario_id, '
             ||               'm.fecha - (extract(isodow from m.fecha)::int - 1) as lunes '
             ||          'from public.movimientos_banco m '
             ||          'join public.asientos a on a.id = m.asiento_id '
             ||         'cross join lateral ( '
             ||           'select j.usuario_id from jp j '
             ||            'where btrim(coalesce(m.desc_norm, '''') || '' '' '
             ||                         '|| btrim(regexp_replace(upper(coalesce(m.memo, '''')), ''[^[:alnum:]#&]+'', '' '', ''g''))) ~* j.patron '
             || case when to_regclass('public.jornal_pagos') is not null
                     then 'union select g.usuario_id from public.jornal_pagos g '
                       || 'where g.movimiento_id = m.id and g.usuario_id in (select hh.usuario_id from hh) '
                     else '' end
             ||         ') q '
             ||         'where (select count(*) from hh) > 0 '
             ||           'and m.estado = ''casado'' and m.monto < 0 '
             ||           'and m.fecha between (select min(hh.fecha) from hh) - 6 and $2 + 13 '
             ||           'and a.camino not in (''reverso'', ''reverso_automatico'') and a.fecha_contable <= $2 '
             ||           'and not exists (select 1 from public.asientos x where x.reversa_a = a.id and x.camino = ''reverso'') '
             ||           'and exists (select 1 from public.asiento_lineas l join public.cuentas c on c.codigo = l.cuenta '
             ||                        'where l.asiento_id = a.id and l.monto > 0 and c.tipo in (''costo'', ''gasto'', ''otro_gasto'')) '
             || case when to_regclass('public.jornal_repartos') is not null
                     then 'and not exists (select 1 from public.jornal_repartos r where r.movimiento_id = m.id and r.estado = ''aplicado'') '
                     else '' end
             || case when to_regclass('public.jornal_pagos') is not null
                     then 'and not exists (select 1 from public.jornal_pagos g where g.movimiento_id = m.id and g.no_cuadrilla) '
                     else '' end
             ||      ') '
             || 'select coalesce(jsonb_agg(jsonb_build_object(''horas_id'', hh.id, ''usuario_id'', hh.usuario_id, ''movimiento'', q.id, '
             ||                                              '''fecha'', q.fecha, ''asiento'', q.numero) order by hh.id), ''[]''::jsonb) '
             ||   'from hh '
             ||  'cross join lateral (select mv.id, mv.fecha, mv.numero from mv '
             ||                       'where mv.usuario_id = hh.usuario_id and hh.fecha between mv.lunes - 7 and mv.lunes + 6 '
             ||                       'order by mv.fecha, mv.cadena_pos limit 1) q'
           into v_mano
          using coalesce(p_ids, '{}'::bigint[]), p_hasta;
      end if;
      v_jor := 'ok';
    exception when others then
      v_jor  := 'error';
      v_jerr := sqlstate || ': ' || left(sqlerrm, 200);
      v_pagj := '[]'::jsonb;
      v_mano := '[]'::jsonb;
    end;
  end if;
  return jsonb_strip_nulls(jsonb_build_object('marca', v_marca, 'error', v_error, 'pagadas', v_pag,
                                              'jornales', v_jor, 'jornales_error', v_jerr, 'pagadas_jornal', v_pagj))
         -- (9-dic-2026, C-F7: la clave solo va si hay alguno; sin pagos a mano, lo que devuelve es lo de siempre)
         || case when jsonb_array_length(v_mano) > 0 then jsonb_build_object('a_mano', v_mano) else '{}'::jsonb end;
end $$;

create or replace function public.fn_puente_devengo_plan(p_mes text)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_per     periodos;
  v_debe    text := fn_puente_cuenta_de('mano_obra');
  v_haber   text := fn_puente_cuenta_de('sueldos_devengados');
  v_lineas  jsonb;
  v_total   numeric;
  v_detalle jsonb;
  v_fuera   jsonb;
  v_firma   text;
  v_nomina  jsonb;
  v_nom_txt text;
  -- (13-nov-2026: el corte de la nómina)
  v_corte   jsonb;
  v_pag     bigint[];
  v_pag_n   int;
  v_pag_h   numeric;
  v_pag_j   jsonb;
  v_pag_txt text;
  v_pag_ids jsonb;
  v_ciegos  jsonb;
  v_cie_txt text;
  v_ajenos  boolean;
  v_por     text;
  v_res     jsonb;
  -- (14-nov-2026: el corte de los jornales)
  v_jpag    bigint[];
  v_jor_n   int;
  v_jor_h   numeric;
  v_jor_a   jsonb;
  v_jor_txt text;
  v_jor_ids jsonb;
  v_jor_de  jsonb;
  v_jor_cor text;
  -- (9-dic-2026, C-F7: los pagos clasificados a mano)
  v_man_n   int;
  v_man_h   numeric;
  v_man_ids jsonb;
  v_man_pag jsonb;
  v_man_que text;
begin
  select * into v_per from periodos where periodo = p_mes and tipo = 'mes';
  if not found then
    return null;
  end if;
  -- EL CORTE (13-nov-2026): de las horas aprobadas del mes, las que una
  -- nómina ya pagó con su journal en el libro con fecha hasta el fin del
  -- mes. No entran: su costo real ya está en 5000. (v_pag_n, v_pag_h,
  -- v_pag_j y v_pag_ids: cuántos reportes, cuántas horas, qué journals y
  -- cuáles, de las que sin el corte entrarían.)
  v_corte := fn_puente_devengo_corte(
               array(select h.id from horas h
                      where h.fecha between v_per.desde and v_per.hasta and h.aprobado_el is not null),
               v_per.hasta);
  v_pag := array(select (x->>'horas_id')::bigint from jsonb_array_elements(v_corte->'pagadas') x);
  select count(*), coalesce(sum(h.horas), 0), jsonb_agg(distinct x.asiento), string_agg(distinct x.asiento, ', '),
         jsonb_agg(h.id order by h.id)
    into v_pag_n, v_pag_h, v_pag_j, v_pag_txt, v_pag_ids
    from jsonb_to_recordset(v_corte->'pagadas') as x(horas_id bigint, asiento text)
    join horas h on h.id = x.horas_id
    join costos_equipo ce on ce.usuario_id = h.usuario_id
   where h.fecha between v_per.desde and v_per.hasta and h.aprobado_el is not null and h.proyecto_id is not null
     and scale(h.horas) is not null and h.horas > 0 and h.horas <= 24
     and not exists (select 1 from perfiles p where p.id = h.usuario_id and p.rol = 'dueno');
  -- LOS JORNALES (14-nov-2026, la Fase 11c): de esas mismas horas, las que un
  -- jornal (el pago por Zelle o efectivo repartido por horas, c10) ya pagó
  -- con su asiento vivo en el libro con fecha hasta el fin del mes. Tampoco
  -- entran: su costo real ya está en el mes. La que pagaron una nómina Y un
  -- jornal cuenta UNA vez, con la nómina (v_jpag: solo las que no están ya en
  -- v_pag; v_jor_n, v_jor_h, v_jor_a, v_jor_ids y v_jor_de: cuántos reportes,
  -- cuántas horas, qué asientos, cuáles y cada uno con el asiento que lo
  -- pagó, de las que sin el corte entrarían).
  v_jpag := array(select (x->>'horas_id')::bigint
                    from jsonb_array_elements(coalesce(v_corte->'pagadas_jornal', '[]'::jsonb)) x
                   where (x->>'horas_id')::bigint <> all (v_pag));
  select count(*), coalesce(sum(h.horas), 0), jsonb_agg(distinct x.asiento), string_agg(distinct x.asiento, ', '),
         jsonb_agg(h.id order by h.id), jsonb_object_agg(h.id::text, x.asiento)
    into v_jor_n, v_jor_h, v_jor_a, v_jor_txt, v_jor_ids, v_jor_de
    from jsonb_to_recordset(coalesce(v_corte->'pagadas_jornal', '[]'::jsonb)) as x(horas_id bigint, asiento text)
    join horas h on h.id = x.horas_id
    join costos_equipo ce on ce.usuario_id = h.usuario_id
   where h.fecha between v_per.desde and v_per.hasta and h.aprobado_el is not null and h.proyecto_id is not null
     and scale(h.horas) is not null and h.horas > 0 and h.horas <= 24
     and not exists (select 1 from perfiles p where p.id = h.usuario_id and p.rol = 'dueno')
     and x.horas_id <> all (v_pag);
  -- (los asientos de los jornales, para la descripción del devengo: en un
  -- mes con muchos Zelle, los doce primeros y cuántos más; la lista entera
  -- va en su documento)
  v_jor_cor := case when jsonb_array_length(coalesce(v_jor_a, '[]'::jsonb)) > 12
                    then (select string_agg(q.v, ', ' order by q.v)
                            from (select n.v from jsonb_array_elements_text(v_jor_a) n(v) order by n.v limit 12) q)
                         || format(' y %s más', jsonb_array_length(v_jor_a) - 12)
                    else v_jor_txt end;
  -- El journal de nómina del mes: sus asientos vivos, fechados en el mes. Y
  -- de ellos, LOS QUE NO DICEN QUÉ HORAS PAGARON (v_ciegos): los que no son
  -- de una corrida de la nómina de c15 (el del proveedor anterior, a mano; o
  -- uno con ese origen que no lleva el id de una corrida), y los de c15
  -- mientras su marca no esté o no conteste.
  select jsonb_agg(a.numero order by a.cadena_pos), string_agg(a.numero, ', ' order by a.cadena_pos),
         jsonb_agg(a.numero order by a.cadena_pos) filter (where b.ajeno or v_corte->>'marca' <> 'ok'),
         string_agg(a.numero, ', ' order by a.cadena_pos) filter (where b.ajeno or v_corte->>'marca' <> 'ok'),
         coalesce(bool_or(b.ajeno), false)
    into v_nomina, v_nom_txt, v_ciegos, v_cie_txt, v_ajenos
    from asientos a
    cross join lateral (select not (a.origen_tabla in ('nomina_corridas', 'nomina_burden')
                                    and coalesce(a.origen_id, '') ~ '^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$') as ajeno) b
   where coalesce(a.origen_tabla, '') like 'nomina%'
     and a.fecha_contable between v_per.desde and v_per.hasta
     and a.camino not in ('reverso', 'reverso_automatico')
     and not exists (select 1 from asientos r where r.reversa_a = a.id and r.camino = 'reverso');
  -- Lo que entra: horas aprobadas del mes, con obra y con costo por hora, de
  -- quien no es el dueño, y con medida (más de 0 y hasta 24 por reporte:
  -- unas horas negativas pasaban costo de una obra a otra sin mover el
  -- total, y unas de miles inflaban el 5000; la guarda de horas ya no las
  -- deja entrar desde el equipo, y aquí quedan fuera, contadas, las que
  -- hubiera escrito el dueño). Y que ningún pago haya cubierto ya al fin
  -- del mes (el corte): ni una nómina ni, desde el 14-nov-2026, un jornal.
  with h as (
    select h.id, h.proyecto_id, nullif(btrim(h.co), '') as co, h.horas, ce.costo_hora
      from horas h
      join costos_equipo ce on ce.usuario_id = h.usuario_id
     where h.fecha between v_per.desde and v_per.hasta and h.aprobado_el is not null and h.proyecto_id is not null
       and scale(h.horas) is not null and h.horas > 0 and h.horas <= 24
       and not exists (select 1 from perfiles p where p.id = h.usuario_id and p.rol = 'dueno')
       and h.id <> all (v_pag) and h.id <> all (v_jpag)
  ), g as (
    select h.proyecto_id, h.co, sum(h.horas) as horas, round(sum(h.horas * h.costo_hora), 2) as monto
      from h group by h.proyecto_id, h.co
  )
  select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
           'cuenta', v_debe, 'monto', g.monto::text, 'proyecto_id', g.proyecto_id, 'co', g.co,
           'memo', format('ESTÁNDAR: %s h aprobadas × costo_hora', trim_scale(g.horas)))) order by g.proyecto_id, g.co)
           filter (where g.monto <> 0), '[]'::jsonb),
         coalesce(sum(g.monto), 0)
    into v_lineas, v_total
    from g;
  select jsonb_agg(jsonb_build_object('horas_id', h.id, 'horas', h.horas, 'costo_hora', ce.costo_hora,
                                      'proyecto_id', h.proyecto_id, 'co', nullif(btrim(h.co), ''), 'fase', h.fase)
                   order by h.id)
    into v_detalle
    from horas h join costos_equipo ce on ce.usuario_id = h.usuario_id
   where h.fecha between v_per.desde and v_per.hasta and h.aprobado_el is not null and h.proyecto_id is not null
     and scale(h.horas) is not null and h.horas > 0 and h.horas <= 24
     and not exists (select 1 from perfiles p where p.id = h.usuario_id and p.rol = 'dueno')
     and h.id <> all (v_pag) and h.id <> all (v_jpag);
  select jsonb_build_object(
           'sin_aprobar', count(*) filter (where h.aprobado_el is null),
           'sin_obra',    count(*) filter (where h.aprobado_el is not null and h.proyecto_id is null),
           'oficial',     count(*) filter (where h.aprobado_el is not null and h.proyecto_id is not null
                                             and exists (select 1 from perfiles p where p.id = h.usuario_id and p.rol = 'dueno')),
           'sin_costo',   count(*) filter (where h.aprobado_el is not null and h.proyecto_id is not null
                                             and not exists (select 1 from perfiles p where p.id = h.usuario_id and p.rol = 'dueno')
                                             and not exists (select 1 from costos_equipo ce where ce.usuario_id = h.usuario_id)),
           'fuera_de_medida', count(*) filter (where h.aprobado_el is not null and h.proyecto_id is not null
                                             and not exists (select 1 from perfiles p where p.id = h.usuario_id and p.rol = 'dueno')
                                             and not (scale(h.horas) is not null and h.horas > 0 and h.horas <= 24)))
    into v_fuera
    from horas h
   where h.fecha between v_per.desde and v_per.hasta;
  -- (las que ya pagó una nómina, contadas con lo demás que queda fuera; la
  -- clave solo va si hay alguna: sin nómina, «fuera» es el de siempre)
  if v_pag_n > 0 then
    v_fuera := v_fuera || jsonb_build_object('pagadas', v_pag_n);
  end if;
  -- (y las que ya pagó un jornal, aparte: «pagadas» sigue siendo lo de la
  -- nómina; la clave solo va si hay alguna)
  if v_jor_n > 0 then
    v_fuera := v_fuera || jsonb_build_object('pagadas_jornal', v_jor_n);
  end if;
  -- Lo que el plan dice del corte (no va en la firma: la firma son las horas
  -- que entran). «ids»: los reportes que entrarían y ya pagó una nómina. Y
  -- «jornales» (14-nov-2026): si se pudieron leer (lectura: no_esta | ok |
  -- error) y los reportes que entrarían y ya pagó un jornal (reportes, horas,
  -- sus asientos, cuáles —ids— y cada uno con su asiento —de—), sin los que
  -- ya cuenta la nómina.
  v_res := jsonb_strip_nulls(jsonb_build_object(
             'nomina', v_nomina,
             'corte', jsonb_strip_nulls(jsonb_build_object(
                        'marca', v_corte->>'marca', 'error', v_corte->>'error', 'hasta', v_per.hasta,
                        'reportes', v_pag_n, 'horas', v_pag_h, 'journals', v_pag_j, 'ids', v_pag_ids,
                        'jornales', jsonb_strip_nulls(jsonb_build_object(
                                      'lectura', coalesce(v_corte->>'jornales', 'no_esta'), 'error', v_corte->>'jornales_error',
                                      'reportes', v_jor_n, 'horas', v_jor_h, 'asientos', v_jor_a, 'ids', v_jor_ids,
                                      'de', v_jor_de))))));
  v_firma := md5(coalesce(v_detalle, '[]'::jsonb)::text);
  if v_ciegos is not null then
    -- Con un journal de nómina en el mes que no dice qué horas pagó: no se
    -- devenga (ver arriba). Su firma lleva el journal: un devengo que ya
    -- estaba deja de ser «el de hoy».
    v_por := case when v_ajenos
                  then 'no viene de la página de Nómina (es del proveedor anterior, registrado a mano, o entró por otro camino). '
                       'Un mes así no se devenga.'
                  when v_corte->>'marca' = 'no_esta'
                  then 'la nómina de esta base todavía no lo dice. Vuelve a pegar c15-nomina.sql (su versión más nueva, la que '
                       'dice qué horas pagó cada nómina) y devenga otra vez: entrará solo lo trabajado y todavía sin pagar.'
                  else format('la nómina no pudo contestarlo (%s). Vuelve a pegar c15-nomina.sql y devenga otra vez; si sigue '
                              'igual, avisa.', coalesce(v_corte->>'error', 'sin detalle')) end;
    v_firma := md5(jsonb_build_object('horas', coalesce(v_detalle, '[]'::jsonb), 'nomina', v_nomina)::text);
    return v_res || jsonb_build_object(
      'accion', 'no_aplica', 'codigo', 'nomina_en_el_mes', 'firma', v_firma, 'total', 0, 'fuera', v_fuera, 'nomina', v_nomina,
      'ciegos', v_ciegos,
      'documento', jsonb_build_object('mes', p_mes, 'horas', coalesce(v_detalle, '[]'::jsonb), 'nomina', v_nomina),
      'motivo', format('El mes %s ya tiene journal de nómina (%s): ya pagó parte de estas horas, y el devengo estándar las contaría '
                       'dos veces (en 5000 por el journal y otra vez por el devengo, con un 2210 que ya se pagó). El devengo de '
                       'cierre es solo lo trabajado y todavía no pagado, y aquí no se sabe qué horas pagó ese journal: %s',
                       p_mes, v_cie_txt, v_por));
  end if;
  if v_corte->>'jornales' = 'error' then
    -- (14-nov-2026) Los repartos de los jornales están y NO SE DEJAN LEER: no
    -- se supone nada. No se devenga a ciegas (contaría otra vez las horas que
    -- un jornal pagó dentro del mes) y, si ya había un devengo, se queda como
    -- estaba (fn_puente_aplicar no reversa por un dato que falta): el control
    -- devengo lo dice, y el mes no se cierra así. Su firma no es la de
    -- ningún devengo.
    v_firma := md5(jsonb_build_object('horas', coalesce(v_detalle, '[]'::jsonb), 'jornales', 'sin_leer')::text);
    return v_res || jsonb_build_object(
      'accion', 'pendiente', 'codigo', 'jornales_sin_leer', 'firma', v_firma, 'total', 0, 'fuera', v_fuera,
      'documento', jsonb_build_object('mes', p_mes, 'horas', coalesce(v_detalle, '[]'::jsonb)),
      'motivo', format('No se pudo leer qué horas de %s pagaron ya los jornales (los pagos por Zelle o efectivo repartidos por '
                       'horas): %s. El devengo de cierre es solo lo trabajado y todavía no pagado, y a ciegas contaría otra vez '
                       'las que un jornal pagó dentro del mes: no se devenga. Vuelve a pegar c10-costo-obra.sql y '
                       'c3-puentes.sql y devenga otra vez; si sigue igual, avisa.',
                       p_mes, coalesce(v_corte->>'jornales_error', 'sin detalle')));
  end if;
  -- (9-dic-2026, C-F7) UN PAGO CLASIFICADO A MANO A QUIEN COBRA POR HORAS: SE
  -- FRENA Y SE EXPLICA. De las horas que entrarían (aprobadas, con obra y con
  -- costo, sin pago de una nómina ni de un jornal al fin del mes), las de una
  -- persona con un pago suyo clasificado a mano en la Bandeja —no repartido
  -- como jornal— en la semana de ese pago o en la anterior, con su asiento
  -- vivo y fechado hasta el fin del mes (fn_puente_devengo_corte: a_mano).
  -- Ese pago no dice qué horas pagó: si fue por esas, devengarlas dejaría su
  -- costo DOS VECES en el mes (el devengo a estándar en 5000 y el pago real
  -- donde Edgar lo clasificó); si fue por otra cosa, hay que devengarlas. No
  -- se sabe, y no se adivina en ninguno de los dos sentidos: el mes NO SE
  -- DEVENGA hasta que Edgar lo diga, por las puertas de siempre —des-casar
  -- ese pago en la Bandeja y aceptarlo con «Así es» (queda repartido por sus
  -- horas, y el devengo las aparta), o decir «No es de la cuadrilla» en su
  -- tarjeta y clasificarlo otra vez (y el devengo las lleva)—. Si ya había
  -- un devengo, se queda como estaba (fn_puente_aplicar no reversa por un
  -- dato que falta): lo dice el control devengo, en rojo, y el mes no se
  -- cierra así. Su firma no es la de ningún devengo. SOLO EN UN MES ABIERTO:
  -- uno cerrado ya no se devenga ni se toca, y se mira como siempre.
  --   Antes de este cambio: c3 no veía ese pago, el devengo llevaba esas
  --   horas, y el control «devengo» (con el devengo deshecho) mandaba a
  --   devengarlas: el costo quedaba dos veces en el mes sin que nada lo
  --   dijera (solo el aviso 70 de c10, que no detiene).
  if v_per.estado = 'abierto' and jsonb_array_length(coalesce(v_corte->'a_mano', '[]'::jsonb)) > 0 then
    select count(*), coalesce(sum(h.horas), 0), jsonb_agg(h.id order by h.id)
      into v_man_n, v_man_h, v_man_ids
      from jsonb_to_recordset(v_corte->'a_mano') as x(horas_id bigint)
      join horas h on h.id = x.horas_id
      join costos_equipo ce on ce.usuario_id = h.usuario_id
     where h.fecha between v_per.desde and v_per.hasta and h.aprobado_el is not null and h.proyecto_id is not null
       and scale(h.horas) is not null and h.horas > 0 and h.horas <= 24
       and not exists (select 1 from perfiles p where p.id = h.usuario_id and p.rol = 'dueno')
       and h.id <> all (v_pag) and h.id <> all (v_jpag);
    if v_man_n > 0 then
      -- (los pagos, uno por fila: de quién, de qué día, su asiento y cuántas de esas horas caen en su ventana; y la frase que
      -- los nombra: los tres primeros y cuántos más —la fila del cierre enseña 700 letras—)
      select jsonb_agg(jsonb_build_object('usuario_id', g.usuario_id, 'persona', g.persona, 'fecha', g.fecha, 'asiento', g.asiento,
                                          'reportes', g.n, 'horas', g.h) order by g.fecha, g.asiento)
        into v_man_pag
        from (select x.usuario_id, coalesce(nullif(btrim(pf.nombre), ''), 'alguien sin nombre en la app') as persona, x.fecha, x.asiento,
                     count(*) as n, sum(h.horas) as h
                from jsonb_to_recordset(v_corte->'a_mano') as x(horas_id bigint, usuario_id uuid, fecha date, asiento text)
                join horas h on h.id = x.horas_id
                left join perfiles pf on pf.id = x.usuario_id
               where x.horas_id in (select (i.v)::bigint from jsonb_array_elements_text(v_man_ids) i(v))
               group by x.usuario_id, pf.nombre, x.fecha, x.asiento) g;
      select string_agg(format('%s, el %s (asiento %s; %s h suyas)', e.v->>'persona', to_char((e.v->>'fecha')::date, 'DD/MM/YYYY'),
                               e.v->>'asiento', trim_scale((e.v->>'horas')::numeric)), '; ' order by e.o) filter (where e.o <= 3)
             || case when count(*) > 3 then format('; y %s más', count(*) - 3) else '' end
        into v_man_que
        from jsonb_array_elements(v_man_pag) with ordinality as e(v, o);
      v_firma := md5(jsonb_build_object('horas', coalesce(v_detalle, '[]'::jsonb), 'a_mano', 'sin_decir')::text);
      return v_res || jsonb_build_object(
        'accion', 'pendiente', 'codigo', 'pago_a_mano', 'firma', v_firma, 'total', 0, 'fuera', v_fuera,
        'documento', jsonb_build_object('mes', p_mes, 'horas', coalesce(v_detalle, '[]'::jsonb)),
        'a_mano', jsonb_build_object(
          'reportes', v_man_n, 'horas', v_man_h, 'ids', v_man_ids, 'pagos', v_man_pag,
          -- (qué hay, y cómo se resuelve: las dos frases que repiten el control devengo y la guarda del cierre)
          'que', format('%s pago(s) clasificado(s) a mano en la Bandeja a quien cobra por horas, sin repartir por sus horas: %s',
                        jsonb_array_length(v_man_pag), v_man_que),
          'como', format('Des-casa ese pago en la Bandeja (con su motivo) y, si era su pago por horas, acéptalo con «Así es»: queda '
                         'repartido y esas horas ya no se devengan. Si era otra cosa (un reembolso, un bono), di «No es de la '
                         'cuadrilla» en su tarjeta y clasifícalo otra vez. Después: select fn_horas_devengar(%L);', p_mes)),
        'motivo', format('El mes %s no se devenga todavía. Hay %s pago(s) clasificado(s) a mano en la Bandeja a quien cobra por horas, '
                         'sin repartir por sus horas: %s. Son %s h aprobadas de la semana de ese pago o de la anterior, y la app no '
                         'sabe si ese pago fue por ellas: si lo fue, devengarlas pondría su costo dos veces en el mes. Dilo tú. '
                         'Des-casa ese pago en la Bandeja (con su motivo) y, si era su pago por horas, acéptalo con «Así es»: queda '
                         'repartido y esas horas ya no se devengan. Si era otra cosa (un reembolso, un bono), di «No es de la '
                         'cuadrilla» en su tarjeta y clasifícalo otra vez. Después: select fn_horas_devengar(%L);',
                         p_mes, jsonb_array_length(v_man_pag), v_man_que, trim_scale(v_man_h), p_mes));
    end if;
  end if;
  if v_total = 0 then
    return v_res || jsonb_build_object(
      'accion', 'no_aplica', 'codigo', 'sin_horas', 'firma', v_firma, 'total', 0, 'fuera', v_fuera,
      'documento', jsonb_build_object('mes', p_mes, 'horas', coalesce(v_detalle, '[]'::jsonb)),
      'motivo', case when v_pag_n > 0 and v_jor_n = 0
                     then format('En %s no queda nada trabajado y sin pagar: sus %s h aprobadas con obra y con costo (%s '
                                 'reporte(s)) ya las pagó la nómina (%s), con fecha de ese mes o de antes, y su costo real ya '
                                 'está en el libro (fuera: %s). No hay nada que devengar.',
                                 p_mes, trim_scale(v_pag_h), v_pag_n, v_pag_txt, v_fuera)
                     when v_jor_n > 0
                     then format('En %s no queda nada trabajado y sin pagar: sus %s h aprobadas con obra y con costo (%s '
                                 'reporte(s)) ya las pagaron %s, con fecha de ese mes o de antes, y su costo real ya está en el '
                                 'libro (fuera: %s). No hay nada que devengar.',
                                 p_mes, trim_scale(v_pag_h + v_jor_h), v_pag_n + v_jor_n,
                                 -- (los asientos de los jornales, como en la descripción del devengo: los doce
                                 -- primeros y cuántos más; este texto es el motivo del reverso que lo deshace)
                                 case when v_pag_n > 0
                                      then format('la nómina (%s) y los jornales, los pagos repartidos por horas (%s)',
                                                  v_pag_txt, v_jor_cor)
                                      else format('los jornales, los pagos repartidos por horas (%s)', v_jor_cor) end,
                                 v_fuera)
                     else format('No hay horas aprobadas con obra y con costo en %s (fuera: %s): no hay nada que devengar.',
                                 p_mes, v_fuera) end);
  end if;
  return v_res || jsonb_build_object(
    'accion', 'postear', 'firma', v_firma, 'fecha_documento', v_per.hasta, 'total', v_total, 'fuera', v_fuera,
    'documento', jsonb_build_object('mes', p_mes, 'horas', v_detalle)
                 || case when v_pag_n > 0
                         then jsonb_build_object('pagadas', jsonb_build_object('reportes', v_pag_n, 'horas', v_pag_h,
                                                                               'journals', v_pag_j))
                         else '{}'::jsonb end
                 || case when v_jor_n > 0
                         then jsonb_build_object('pagadas_jornal', jsonb_build_object('reportes', v_jor_n, 'horas', v_jor_h,
                                                                                      'asientos', v_jor_a))
                         else '{}'::jsonb end,
    'asiento', jsonb_build_object(
      'descripcion', format('Devengo ESTÁNDAR de mano de obra de %s (horas aprobadas × costo por hora; se reversa solo el día 1). ',
                            p_mes)
                     || case when v_pag_n > 0 and v_jor_n > 0
                             then format('Solo lo trabajado y todavía sin pagar al %s: fuera %s h que la nómina ya había pagado '
                                         '(%s) y %s h que un jornal ya había pagado (%s). ', v_per.hasta, trim_scale(v_pag_h),
                                         v_pag_txt, trim_scale(v_jor_h), v_jor_cor)
                             when v_pag_n > 0
                             then format('Solo lo trabajado y todavía sin pagar al %s: fuera %s h que la nómina ya había pagado '
                                         '(%s). ', v_per.hasta, trim_scale(v_pag_h), v_pag_txt)
                             when v_jor_n > 0
                             then format('Solo lo trabajado y todavía sin pagar al %s: fuera %s h que un jornal ya había pagado '
                                         '(%s). ', v_per.hasta, trim_scale(v_jor_h), v_jor_cor)
                             else '' end
                     || 'No es la nómina real: esa es del journal del proveedor.',
      'reversible', true,
      'lineas', v_lineas || jsonb_build_array(jsonb_build_object('cuenta', v_haber, 'monto', (-v_total)::text,
                                                                  'memo', 'ESTÁNDAR: sueldos devengados del mes')),
      'origen_tabla', 'horas_devengo', 'origen_id', p_mes,
      'procedencia', jsonb_build_object('funcion', 'fn_horas_devengar', 'etiqueta', 'estándar',
                                        'regla', 'horas aprobadas × costos_equipo.costo_hora, por obra y CO; sin las del dueño '
                                                 '(oficial: su parte de obra es del journal, 5001) ni las de fuera de medida '
                                                 '(de más de 0 a 24 por reporte)',
                                        'corte_nomina',
                                          case when v_pag_n > 0
                                               then format('solo lo trabajado y todavía sin pagar al %s: fuera %s reporte(s), %s h, '
                                                           'que la nómina ya había pagado con su journal fechado hasta ese día (%s); '
                                                           'entran las aprobadas que nadie había pagado a esa fecha, también las que '
                                                           'una nómina paga después (su costo real entra con ella, y este devengo se '
                                                           'deshace el día 1)', v_per.hasta, v_pag_n, trim_scale(v_pag_h), v_pag_txt)
                                               when v_corte->>'marca' = 'ok'
                                               then format('ninguna de sus horas aprobadas tenía el pago de una nómina en el libro '
                                                           'al %s (lo dice la nómina, reporte por reporte)%s',
                                                           v_per.hasta,
                                                           case when v_jor_n > 0 then '' else ': todas están sin pagar' end)
                                               else 'sin journal de nómina en el mes al devengar'
                                                    || case when v_jor_n > 0 then '' else ': todas sus horas aprobadas están sin pagar' end
                                               end,
                                        'fuera', v_fuera)
                     -- (14-nov-2026: el corte de los jornales; sin c10, la clave no va)
                     || case when v_jor_n > 0
                             then jsonb_build_object('corte_jornal',
                                    format('fuera %s reporte(s), %s h, que un jornal (el pago por Zelle o efectivo repartido por horas) '
                                           'ya había pagado con su asiento fechado hasta el %s (%s): su costo real ya está en el '
                                           'libro de ese mes; entran las aprobadas que ningún pago había cubierto a esa fecha, '
                                           'también las que un jornal paga después (su costo real entra con él, y este devengo se '
                                           'deshace el día 1)', v_jor_n, trim_scale(v_jor_h), v_per.hasta, v_jor_cor))
                             when v_corte->>'jornales' = 'ok'
                             then jsonb_build_object('corte_jornal',
                                    format('ninguna de sus horas aprobadas tenía el pago de un jornal en el libro al %s (lo dicen '
                                           'sus repartos, reporte por reporte)', v_per.hasta))
                             else '{}'::jsonb end));
end $$;

create or replace function public.fn_puente_periodos_devengo()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_vivo asientos;
  v_plan jsonb;
  v_cod  text;
  v_por  text;
begin
  -- (La condición va aquí y no en el WHEN del trigger: un trigger que nombra
  -- columnas impide el ALTER TABLE … TYPE de esas columnas, y c2 lo usa
  -- para comprobar que un cambio así se delata.)
  if not (old.estado = 'abierto' and new.estado = 'cerrado' and new.tipo = 'mes') then
    return new;
  end if;
  v_vivo := fn_puente_vivo('horas_devengo', new.periodo);
  if v_vivo.id is null then
    -- (14-nov-2026, segunda vuelta) Sin devengo vivo: ¿lo deshizo el puente
    -- (su papel, «no_aplica») después de que Edgar devengara el mes? Entonces
    -- el mes no se cierra si hoy vuelve a tener qué devengar. Ver arriba.
    select d.codigo into v_cod
      from puente_documentos d
     where d.tabla = 'horas_devengo' and d.documento_id = new.periodo and d.estado = 'no_aplica';
    if found and exists (select 1 from asientos a
                          where a.origen_tabla = 'horas_devengo' and a.origen_id = new.periodo
                            and a.camino not in ('reverso', 'reverso_automatico')) then
      v_plan := fn_puente_devengo_plan(new.periodo);
      v_por  := case v_cod when 'sin_horas' then 'no quedaba nada que devengar'
                           when 'nomina_en_el_mes' then 'convivía con un journal de nómina que no decía qué horas pagó'
                           else format('ya no se contabilizaba (%s)', coalesce(v_cod, 'sin código')) end;
      if v_plan->>'accion' = 'postear' then
        raise exception using errcode = 'MX008',
          message = format('El mes %s no se cierra así: su devengo estándar se deshizo porque %s, y el mes tiene %s h aprobadas '
                           'y sin pagar al terminar el mes (%s a estándar) y ningún devengo; cerrado ya no se devenga. Devéngalo antes: select '
                           'fn_horas_devengar(%L); y ciérralo después.', new.periodo, v_por,
                           (select trim_scale(coalesce(sum((e->>'horas')::numeric), 0))
                              from jsonb_array_elements(v_plan->'documento'->'horas') e),
                           v_plan->>'total', new.periodo);
      end if;
      if v_plan->>'codigo' = 'jornales_sin_leer' and jsonb_array_length(v_plan->'documento'->'horas') > 0 then
        raise exception using errcode = 'MX008',
          message = format('El mes %s no se cierra así: su devengo estándar se deshizo porque %s, y hoy no se puede comprobar si '
                           'vuelve a tener horas por devengar: no se pudo leer qué horas pagaron ya los jornales (%s), y cerrado '
                           'ya no se devenga. Vuelve a pegar c10-costo-obra.sql y c3-puentes.sql, devéngalo si hace falta (select '
                           'fn_horas_devengar(%L);) y ciérralo después.',
                           new.periodo, v_por, coalesce(v_plan->'corte'->'jornales'->>'error', 'sin detalle'), new.periodo);
      end if;
      -- (9-dic-2026, C-F7) Y si lo que frena devengarlo es un pago clasificado a mano a quien cobra por horas: tampoco se
      -- cierra así (antes mandaba a devengar, y devengar dejaba ese costo dos veces en el mes).
      if v_plan->>'codigo' = 'pago_a_mano' then
        raise exception using errcode = 'MX008',
          message = format('El mes %s no se cierra así: su devengo estándar se deshizo porque %s, y el mes vuelve a tener horas '
                           'aprobadas y sin pagar, pero no se puede devengar todavía: hay %s. La app no sabe si ese pago fue por esas '
                           'horas (%s h); cerrado ya no se devenga. %s Y ciérralo después.',
                           new.periodo, v_por, v_plan->'a_mano'->>'que', trim_scale((v_plan->'a_mano'->>'horas')::numeric),
                           v_plan->'a_mano'->>'como');
      end if;
    end if;
    return new;
  end if;
  v_plan := fn_puente_devengo_plan(new.periodo);
  if v_plan->>'codigo' = 'nomina_en_el_mes' then
    raise exception using errcode = 'MX008',
      message = format('El mes %s no se cierra con su devengo estándar (%s) y el journal de nómina del mes (%s) juntos: contaría '
                       'dos veces esas horas, y cerrado ya no se deshace. Deshazlo antes: select fn_horas_devengar(%L); y '
                       'ciérralo después.', new.periodo, v_vivo.numero,
                       (select string_agg(n.v, ', ') from jsonb_array_elements_text(coalesce(v_plan->'ciegos', v_plan->'nomina')) n(v)),
                       new.periodo);
  end if;
  if v_plan->>'codigo' = 'jornales_sin_leer' then
    raise exception using errcode = 'MX008',
      message = format('El mes %s no se cierra con su devengo estándar (%s) sin comprobar: no se pudo leer qué horas pagaron ya '
                       'los jornales (%s), y cerrado ya no se pone al día. Vuelve a pegar c10-costo-obra.sql y c3-puentes.sql, '
                       'ponlo al día (select fn_horas_devengar(%L);) y ciérralo después.',
                       new.periodo, v_vivo.numero, coalesce(v_plan->'corte'->'jornales'->>'error', 'sin detalle'), new.periodo);
  end if;
  -- (9-dic-2026, C-F7) Con un pago clasificado a mano a quien cobra por horas y horas suyas de esas semanas sin pago
  -- repartido: no se sabe si el devengo y ese pago son el mismo costo dos veces, y cerrado ya no se pone al día.
  if v_plan->>'codigo' = 'pago_a_mano' then
    raise exception using errcode = 'MX008',
      message = format('El mes %s no se cierra con su devengo estándar (%s) sin aclarar esto: hay %s. Si ese pago fue por esas horas '
                       '(%s h), su costo puede estar dos veces en el mes (en el devengo y en el pago), y cerrado ya no se pone al '
                       'día. %s Y ciérralo después.',
                       new.periodo, v_vivo.numero, v_plan->'a_mano'->>'que', trim_scale((v_plan->'a_mano'->>'horas')::numeric),
                       v_plan->'a_mano'->>'como');
  end if;
  if v_vivo.procedencia->>'firma' is distinct from v_plan->>'firma' then
    raise exception using errcode = 'MX008',
      message = format('El mes %s no se cierra con su devengo estándar (%s) desfasado: las horas aprobadas del mes cambiaron '
                       'después de devengarlo (o una nómina o un jornal pagaron parte de ellas), y cerrado ya no se pone al día. '
                       'Ponlo al día antes: select fn_horas_devengar(%L); (lo rehace con las horas de hoy que siguen sin pagar, '
                       'o lo deshace si ya no hay), y ciérralo después.',
                       new.periodo, v_vivo.numero, new.periodo);
  end if;
  return new;
end $$;

create or replace function public.fn_puentes_verificar()
returns table (control text, ok boolean, detalle jsonb)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
  v_malos jsonb;
  v_mas   jsonb;
  v_n     jsonb;
  v_corte date := fn_puente_corte();
begin
  perform fn_puente_exigir_dueno();

  -- triggers
  select coalesce(jsonb_agg(jsonb_build_object('tabla', e.tabla, 'trigger', e.nombre,
                                               'estado', coalesce(t.tgenabled::text, 'NO EXISTE'))), '[]'::jsonb)
    into v_malos
    from (values ('recibos',                 'trg_puente_recibos_guarda',                'fn_puente_recibos_guarda'),
                 ('recibos',                 'trg_puente_recibos_despues',               'fn_puente_recibos_despues'),
                 ('facturas',                'trg_puente_facturas_guarda',               'fn_puente_facturas_guarda'),
                 ('facturas',                'trg_puente_facturas_despues',              'fn_puente_facturas_despues'),
                 ('trabajos_externos',       'trg_puente_externos_guarda',               'fn_puente_externos_guarda'),
                 ('trabajos_externos',       'trg_puente_externos_despues',              'fn_puente_externos_despues'),
                 ('horas',                   'trg_puente_horas_guarda',                  'fn_puente_horas_guarda'),
                 ('proyectos',               'trg_puente_proyectos_guarda',              'fn_puente_proyectos_guarda'),
                 ('cobros',                  'trg_puente_cobros_guarda',                 'fn_puente_papeles_guarda'),
                 ('cobros',                  'trg_puente_cobros_sin_truncate',           'fn_puente_papeles_guarda'),
                 ('aplicaciones_cobro',      'trg_puente_aplicaciones_guarda',           'fn_puente_papeles_guarda'),
                 ('aplicaciones_cobro',      'trg_puente_aplicaciones_sin_truncate',     'fn_puente_papeles_guarda'),
                 ('notas_credito',           'trg_puente_notas_credito_guarda',          'fn_puente_papeles_guarda'),
                 ('notas_credito',           'trg_puente_notas_credito_sin_truncate',    'fn_puente_papeles_guarda'),
                 ('cobros_devoluciones',     'trg_puente_devoluciones_guarda',           'fn_puente_papeles_guarda'),
                 ('cobros_devoluciones',     'trg_puente_devoluciones_sin_truncate',     'fn_puente_papeles_guarda'),
                 ('asiento_lineas',          'trg_puente_lineas_partida',                'fn_puente_lineas_partida'),
                 ('periodos',                'trg_puente_periodos_devengo',              'fn_puente_periodos_devengo'),
                 ('asientos',                'trg_puente_asientos_jornal',               'fn_puente_asientos_jornal'),
                 ('puente_reglas_historial', 'trg_puente_reglas_historial_guarda',       'fn_puente_papeles_guarda'),
                 ('puente_reglas_historial', 'trg_puente_reglas_historial_sin_truncate', 'fn_puente_papeles_guarda'),
                 ('horas_aprobaciones',      'trg_puente_horas_aprobaciones_guarda',     'fn_puente_papeles_guarda'),
                 ('horas_aprobaciones',      'trg_puente_horas_aprobaciones_sin_truncate', 'fn_puente_papeles_guarda'),
                 ('puente_revisados',        'trg_puente_revisados_guarda',              'fn_puente_papeles_guarda'),
                 ('puente_revisados',        'trg_puente_revisados_sin_truncate',        'fn_puente_papeles_guarda'),
                 ('mapeo_categoria_recibo',  'trg_puente_mapeo_categoria_guarda',        'fn_puente_reglas_guarda'),
                 ('mapeo_categoria_recibo',  'trg_puente_mapeo_categoria_historial',     'fn_puente_reglas_historial'),
                 ('mapeo_metodo_pago',       'trg_puente_mapeo_metodo_pago_guarda',      'fn_puente_reglas_guarda'),
                 ('mapeo_metodo_pago',       'trg_puente_mapeo_metodo_pago_historial',   'fn_puente_reglas_historial'),
                 ('mapeo_tipo_proyecto',     'trg_puente_mapeo_tipo_proyecto_guarda',    'fn_puente_reglas_guarda'),
                 ('mapeo_tipo_proyecto',     'trg_puente_mapeo_tipo_proyecto_historial', 'fn_puente_reglas_historial'),
                 ('tarjetas',                'trg_puente_tarjetas_guarda',               'fn_puente_reglas_guarda'),
                 ('tarjetas',                'trg_puente_tarjetas_historial',            'fn_puente_reglas_historial'),
                 ('puente_cuentas',          'trg_puente_cuentas_guarda',                'fn_puente_reglas_guarda'),
                 ('puente_cuentas',          'trg_puente_cuentas_historial',             'fn_puente_reglas_historial'),
                 ('proveedores',             'trg_puente_proveedores_guarda',            'fn_puente_reglas_guarda'),
                 ('proveedores',             'trg_puente_proveedores_historial',         'fn_puente_reglas_historial'),
                 ('proveedores',             'trg_puente_proveedores_borrar',            'fn_puente_proveedores_borrar'),
                 ('proveedores_alias',       'trg_puente_proveedores_alias_historial',   'fn_puente_reglas_historial'))
         as e(tabla, nombre, funcion)
    left join pg_trigger t
           on t.tgrelid = to_regclass('public.' || e.tabla) and t.tgname = e.nombre and not t.tgisinternal
   where t.oid is null
      or t.tgenabled not in ('O', 'A')
      or t.tgfoid is distinct from to_regprocedure('public.' || e.funcion || '()')::oid;
  -- Los dos triggers de la app que este archivo rehace, si existen: el de
  -- materiales solo con la obra, las notas y el estado; el de correcciones
  -- de horas, con su condición (no corre cuando solo cambia la aprobación).
  select coalesce(jsonb_agg(s.falla), '[]'::jsonb) into v_mas
    from (select format('recibos.trg_recibo_marca_material corre con cualquier cambio del recibo (%s): la escritura del puente '
                        'volvería a marcar materiales. Vuelve a pegar c3-puentes.sql.', pg_get_triggerdef(t.oid)) as falla
            from pg_trigger t
           where t.tgrelid = 'public.recibos'::regclass and t.tgname = 'trg_recibo_marca_material' and not t.tgisinternal
             and coalesce((select array_agg(a.attname::text order by a.attname) from pg_attribute a
                            where a.attrelid = t.tgrelid and a.attnum = any (t.tgattr)), '{}')
                 is distinct from array['estado', 'notas', 'proyecto_id']
          union all
          select 'horas.trg_guarda_correccion corre también cuando solo cambia la aprobación: aprobar desde el SQL Editor chocaría '
                 'con ella y gastaría el permiso de corrección de un trabajador. Vuelve a pegar c3-puentes.sql.'
            from pg_trigger t
           where t.tgrelid = 'public.horas'::regclass and t.tgname = 'trg_guarda_correccion' and not t.tgisinternal
             and t.tgqual is null) s;
  control := 'triggers';
  ok      := jsonb_array_length(v_malos) = 0 and jsonb_array_length(v_mas) = 0;
  detalle := jsonb_build_object('fallan', v_malos, 'triggers_de_la_app', v_mas);
  return next;

  -- documentos
  with papeles as (
         select 'recibos'::text as tabla, r.id::text as id, r.contabilizado_en from recibos r
         union all select 'facturas', f.id::text, f.contabilizado_en from facturas f
         union all select 'trabajos_externos', x.id::text, x.contabilizado_en from trabajos_externos x
         union all select 'cobros', c.id::text, c.contabilizado_en from cobros c
         union all select 'aplicaciones_cobro', a.id::text, a.contabilizado_en from aplicaciones_cobro a where a.desde_anticipo
         union all select 'notas_credito', n.id::text, n.contabilizado_en from notas_credito n
         union all select 'cobros_devoluciones', d.id::text, d.contabilizado_en from cobros_devoluciones d
       ),
       vivos as (
         select a.origen_tabla as tabla, a.origen_id as id, a.id as asiento, a.numero, a.procedencia->>'firma' as firma
           from asientos a
          where a.camino = 'puente'
            and a.origen_tabla in ('recibos', 'facturas', 'trabajos_externos', 'cobros', 'aplicaciones_cobro', 'notas_credito',
                                   'cobros_devoluciones')
            and not exists (select 1 from asientos r where r.reversa_a = a.id and r.camino = 'reverso')
       )
  select coalesce(jsonb_agg(s.falla order by s.falla), '[]'::jsonb) into v_malos
    from (select format('%s %s apunta a %s y su asiento vivo es %s', p.tabla, p.id, coalesce(p.contabilizado_en::text, '(nada)'),
                        coalesce(v.numero, '(ninguno)')) as falla
            from papeles p
            left join vivos v on v.tabla = p.tabla and v.id = p.id
           where p.contabilizado_en is distinct from v.asiento
          union all
          select format('el asiento %s es de %s %s, que ya no existe', v.numero, v.tabla, v.id)
            from vivos v
           where not exists (select 1 from papeles p where p.tabla = v.tabla and p.id = v.id)
          union all
          -- (Si el puente lo retuvo —el papel cambió y hoy no se puede
          -- volver a contabilizar—, lo dice: primero se arregla lo que dice
          -- la bandeja.)
          select case when d.codigo is not null and d.estado = 'contabilizado'
                      then format('%s %s cambió y su asiento %s se quedó como estaba: el papel de hoy no se puede contabilizar (%s). '
                                  'Se arregla lo que dice la bandeja y fn_puentes_correr() lo pone al día', v.tabla, v.id, v.numero,
                                  d.codigo)
                      else format('%s %s cambió por debajo de su puente (su firma de hoy no es la de %s): fn_puentes_correr() lo pone '
                                  'al día', v.tabla, v.id, v.numero) end
            from vivos v
            left join puente_documentos d on d.tabla = v.tabla and d.documento_id = v.id
           -- (Los recibos, por su firma sola: planear cada recibo del libro,
           -- con su búsqueda de duplicados, tardaba más que el tope de la API
           -- con unos miles. Y con fn_puente_recibo_doc aquí mismo, no por
           -- fn_puente_recibo_firma: así lo que llama se planea una vez por
           -- consulta y no una por recibo; con 4.000 recibos, de 5,9 s a
           -- 0,4 s.)
           where v.tabla in ('recibos', 'trabajos_externos', 'facturas')
             and v.firma is distinct from (case v.tabla
                                             when 'recibos'
                                             then (select md5(fn_puente_recibo_doc(r)::text) from recibos r
                                                    where r.id = v.id::bigint)
                                             when 'trabajos_externos' then fn_puente_externo_plan(v.id::bigint)->>'firma'
                                             else fn_puente_factura_plan(v.id::bigint)->>'firma' end)
          limit 50) s;
  control := 'documentos';
  ok      := jsonb_array_length(v_malos) = 0;
  detalle := jsonb_build_object('fallan', v_malos);
  return next;

  -- sin_evaluar
  select coalesce(jsonb_agg(s.papel order by s.papel), '[]'::jsonb) into v_malos
    from (select 'recibos ' || r.id as papel from recibos r
           where (coalesce(r.fecha, fn_fecha_miami(r.creado)) >= v_corte or (r.creado at time zone 'America/New_York')::date >= v_corte)
             and not exists (select 1 from puente_documentos d where d.tabla = 'recibos' and d.documento_id = r.id::text)
          union all
          select 'facturas ' || f.id from facturas f
           where (f.fecha is null or f.fecha >= v_corte)
             and not exists (select 1 from puente_documentos d where d.tabla = 'facturas' and d.documento_id = f.id::text)
          union all
          select 'trabajos_externos ' || x.id from trabajos_externos x
           where (coalesce(x.fecha, fn_fecha_miami(x.creado)) >= v_corte or (x.creado at time zone 'America/New_York')::date >= v_corte)
             and not exists (select 1 from puente_documentos d where d.tabla = 'trabajos_externos' and d.documento_id = x.id::text)
          limit 50) s;
  control := 'sin_evaluar';
  ok      := jsonb_array_length(v_malos) = 0;
  detalle := jsonb_build_object('papeles', v_malos,
                                'arreglo', case when jsonb_array_length(v_malos) > 0 then 'select fn_puentes_correr();' end);
  return next;

  -- bandeja
  select coalesce(jsonb_object_agg(x.estado, x.n), '{}'::jsonb) into v_n
    from (select case when d.estado = 'contabilizado' and d.codigo is not null then 'aviso' else d.estado end as estado,
                 count(*) as n
            from puente_documentos d
           group by 1) x;
  control := 'bandeja';
  ok      := coalesce((v_n->>'error')::int, 0) = 0;
  detalle := jsonb_build_object('por_estado', v_n,
                                'errores', (select coalesce(jsonb_agg(jsonb_build_object('papel', d.tabla || ' ' || d.documento_id,
                                                                                         'codigo', d.codigo, 'motivo', d.motivo)),
                                                            '[]'::jsonb)
                                              from (select * from puente_documentos where estado = 'error' limit 20) d));
  return next;

  -- reglas
  select coalesce(jsonb_agg(s.falla order by s.falla), '[]'::jsonb) into v_malos
    from (select format('categoría «%s» → %s: %s', m.categoria, m.cuenta, fn_puente_cuenta_gasto_mal(m.cuenta)) as falla
            from mapeo_categoria_recibo m where m.confirmado_el is not null and fn_puente_cuenta_gasto_mal(m.cuenta) is not null
          union all
          select format('categoría «%s», sin obra → %s: %s', m.categoria, m.cuenta_sin_obra,
                        coalesce(fn_puente_cuenta_gasto_mal(m.cuenta_sin_obra), 'exige obra'))
            from mapeo_categoria_recibo m
            left join cuentas c on c.codigo = m.cuenta_sin_obra
           where m.confirmado_el is not null and m.cuenta_sin_obra is not null
             and (fn_puente_cuenta_gasto_mal(m.cuenta_sin_obra) is not null or c.regla_obra = 'obligatoria')
          union all
          select format('forma de pago «%s» → %s: es la cuenta del puente «%s», no de donde sale un pago', m.metodo_pago, m.cuenta, pc.rol)
            from mapeo_metodo_pago m
            join puente_cuentas pc on pc.cuenta = m.cuenta and pc.rol not in ('banco', 'reembolso_dueno', 'reembolso_empleado')
           where m.confirmado_el is not null
          union all
          select format('tarjeta %s → %s: es la cuenta del puente «%s», no la de una tarjeta', t.ultimos4, t.cuenta, pc.rol)
            from tarjetas t
            join puente_cuentas pc on pc.cuenta = t.cuenta and pc.rol not in ('banco', 'reembolso_dueno', 'reembolso_empleado')
           where t.activa
          union all
          select format('la cuenta %s es de dos papeles del puente («%s» y «%s»): cada uno tiene la suya', a.cuenta, a.rol, b.rol)
            from puente_cuentas a
            join puente_cuentas b on b.cuenta = a.cuenta and b.rol > a.rol
          union all
          select format('forma de pago «%s» → %s: %s', m.metodo_pago, m.cuenta, fn_puente_cuenta_mal(m.cuenta))
            from mapeo_metodo_pago m where m.confirmado_el is not null and m.cuenta is not null and fn_puente_cuenta_mal(m.cuenta) is not null
          union all
          select format('tipo de obra «%s» → %s: %s', m.tipo, m.cuenta, fn_puente_cuenta_mal(m.cuenta))
            from mapeo_tipo_proyecto m where m.confirmado_el is not null and fn_puente_cuenta_mal(m.cuenta) is not null
          union all
          -- (De donde sale un pago: un banco, una tarjeta o el bolsillo de
          -- alguien; nunca un pasivo de nómina, que concilia el 941 y el
          -- RT-6, ni un préstamo: fn_puente_cuenta_pago_mal.)
          select format('forma de pago «%s» (%s) → %s: %s', m.metodo_pago, m.forma, m.cuenta,
                        fn_puente_cuenta_pago_mal(m.forma, m.cuenta))
            from mapeo_metodo_pago m
           where m.confirmado_el is not null and m.cuenta is not null and fn_puente_cuenta_mal(m.cuenta) is null
             and fn_puente_cuenta_pago_mal(m.forma, m.cuenta) is not null
          union all
          select format('tarjeta %s → %s: %s', t.ultimos4, t.cuenta, fn_puente_cuenta_mal(t.cuenta))
            from tarjetas t where t.activa and fn_puente_cuenta_mal(t.cuenta) is not null
          union all
          select format('tarjeta %s → %s: %s', t.ultimos4, t.cuenta, fn_puente_cuenta_pago_mal('tarjeta', t.cuenta))
            from tarjetas t
           where t.activa and fn_puente_cuenta_mal(t.cuenta) is null and fn_puente_cuenta_pago_mal('tarjeta', t.cuenta) is not null
          union all
          select format('cuenta del puente «%s» → %s: %s', pc.rol, pc.cuenta, fn_puente_cuenta_rol_mal(pc.rol, pc.cuenta))
            from puente_cuentas pc where fn_puente_cuenta_rol_mal(pc.rol, pc.cuenta) is not null) s;
  control := 'reglas';
  ok      := jsonb_array_length(v_malos) = 0;
  detalle := jsonb_build_object(
    'mal', v_malos,
    'en_borrador', jsonb_build_object(
      'categoria',     (select count(*) from mapeo_categoria_recibo where confirmado_el is null),
      'metodo_pago',   (select count(*) from mapeo_metodo_pago where confirmado_el is null),
      'tipo_proyecto', (select count(*) from mapeo_tipo_proyecto where confirmado_el is null)),
    'nota', 'Una regla en borrador no postea: el papel espera en la bandeja hasta que Edgar la confirma (fn_mapeo_confirmar).');
  return next;

  -- use_tax
  select coalesce(jsonb_agg(a.numero order by a.cadena_pos), '[]'::jsonb) into v_malos
    from asientos a
   where a.origen_tabla = 'recibos'
     and exists (select 1 from asiento_lineas l where l.asiento_id = a.id and l.cuenta = fn_puente_cuenta_de('use_tax'));
  control := 'use_tax';
  ok      := jsonb_array_length(v_malos) = 0;
  detalle := jsonb_build_object('asientos_de_recibo_en_use_tax', v_malos);
  return next;

  -- mano_de_obra: la directa (5000, 5001) y su burden (el resto del bloque
  -- 50xx, c1). Un reverso vale siempre (es el espejo de uno que ya entró).
  -- Un ajuste_cpa, solo si es del CPA de verdad: el de un ejercicio
  -- ANTERIOR, o una reclasificación pura (todas sus líneas en costos y
  -- gastos, sin dinero ni pasivos). c2 no reserva la etiqueta para el CPA
  -- (cualquier asiento a mano que nombre un mes cerrado la lleva): unos
  -- sueldos pagados con cheque y marcados ajuste_cpa pasaban en verde.
  --   · directa: del journal (origen nomina…); y 5000, también del devengo
  --     estándar: el de fn_horas_devengar (camino puente, origen
  --     horas_devengo, reversible, solo 5000 contra 2210). Un asiento a
  --     mano marcado «reversible» no es el devengo: 5000 o 5001 pagados del
  --     banco salían en verde. 5001 (la parte de obra del sueldo de Edgar)
  --     solo del journal;
  --   · burden de obra (5010, por obra): solo por reparto desde sus bolsas
  --     (todas las otras líneas del asiento son del bloque 50xx);
  --   · bolsas sin obra (5011, 5015, 5019): entre ellas y con el de obra,
  --     desde el journal, desde 1410 (la prima de WC pagada por
  --     adelantado, c1) o contra una factura por pagar (2010, o 2050
  --     devengado: el ajuste de auditoría de WC). Pagado directo desde el
  --     banco o una tarjeta, no: los impuestos patronales llegan por el
  --     journal, y así no entran dos veces.
  select coalesce(jsonb_agg(distinct a.numero), '[]'::jsonb) into v_malos
    from asiento_lineas l
    join asientos a on a.id = l.asiento_id
    join cuentas c on c.codigo = l.cuenta
   where fn_puente_es_mano_de_obra(l.cuenta)
     and a.camino not in ('reverso', 'reverso_automatico')
     and not (a.tipo = 'ajuste_cpa'
              and (   exists (select 1 from periodos pa where pa.periodo = a.afecta_periodo and pa.anio < a.anio)
                   or not exists (select 1 from asiento_lineas m join cuentas cm on cm.codigo = m.cuenta
                                   where m.asiento_id = a.id and cm.tipo not in ('costo', 'gasto'))))
     and (   (l.cuenta = fn_puente_cuenta_de('mano_obra_oficial') and coalesce(a.origen_tabla, '') not like 'nomina%')
          or (l.cuenta = fn_puente_cuenta_de('mano_obra') and coalesce(a.origen_tabla, '') not like 'nomina%'
              and not (a.camino = 'puente' and coalesce(a.origen_tabla, '') = 'horas_devengo' and a.reversible
                       and not exists (select 1 from asiento_lineas m
                                        where m.asiento_id = a.id
                                          and m.cuenta not in (fn_puente_cuenta_de('mano_obra'),
                                                               fn_puente_cuenta_de('sueldos_devengados')))))
          or (l.cuenta not in (fn_puente_cuenta_de('mano_obra'), fn_puente_cuenta_de('mano_obra_oficial'))
              and c.regla_obra <> 'prohibida'
              and exists (select 1 from asiento_lineas m where m.asiento_id = a.id and not fn_puente_es_mano_de_obra(m.cuenta)))
          or (l.cuenta not in (fn_puente_cuenta_de('mano_obra'), fn_puente_cuenta_de('mano_obra_oficial'))
              and c.regla_obra = 'prohibida'
              and coalesce(a.origen_tabla, '') not like 'nomina%'
              and exists (select 1 from asiento_lineas m
                           where m.asiento_id = a.id and not fn_puente_es_mano_de_obra(m.cuenta)
                             and m.cuenta not in ('1410', '2050', fn_puente_cuenta_de('cxp')))));
  control := 'mano_de_obra';
  ok      := jsonb_array_length(v_malos) = 0;
  detalle := jsonb_build_object('asientos', v_malos,
                                'regla', 'La mano de obra directa solo entra por el journal de nómina (f11) o, la 5000, por el '
                                         'devengo estándar reversible de fn_horas_devengar (5000 contra 2210); 5001, solo por el '
                                         'journal. Un ajuste_cpa no la exime, salvo el de un ejercicio anterior o una '
                                         'reclasificación entre costos y gastos. El burden de obra (5010), solo por reparto '
                                         'desde sus bolsas (5011, 5015); las bolsas, desde el journal, desde 1410 (la prima de '
                                         'WC) o contra una factura por pagar (2010, 2050), nunca pagadas directo del banco.');
  return next;

  -- partidas: lo que el libro debe cumplir por partida, que la partida doble
  -- sola no ve (el libro cuadra igual).
  select coalesce(jsonb_agg(s.falla order by s.falla), '[]'::jsonb) into v_malos
    from (with fac as (
            select l.partida_id, l.cuenta, sum(l.monto) as saldo
              from asiento_lineas l
             where l.partida_tabla = 'facturas'
               and l.cuenta in (fn_puente_cuenta_de('cxc'), fn_puente_cuenta_de('retencion_cxc'))
             group by l.partida_id, l.cuenta)
          select format('la factura #%s tiene %s en %s: en negativo (se cobró de más, o su ingreso se reversó)',
                        coalesce(f.num, fac.partida_id), fac.saldo, fac.cuenta) as falla
            from fac left join facturas f on f.id::text = fac.partida_id
           where fac.saldo < 0
          union all
          -- (Por cuenta, no la suma: una retención reclasificada a 1110 deja
          -- 1110 en negativo y 1120 abierta, y la suma da cero.)
          select format('la factura #%s está anulada y tiene %s en %s', f.num, fac.saldo, fac.cuenta)
            from facturas f
            join fac on fac.partida_id = f.id::text
           where f.estado = 'anulada' and fac.saldo <> 0
          union all
          select format('el cobro %s (vigente, del %s) está aplicado a la factura anulada #%s', c.id, c.fecha, f.num)
            from aplicaciones_cobro ap
            join cobros c on c.id = ap.cobro_id
            join facturas f on f.id = ap.factura_id
           where c.estado = 'vigente' and f.estado = 'anulada'
             and not exists (select 1 from cobros_devoluciones dv where dv.cobro_id = c.id)
          union all
          -- Más por cobrar en el libro que el monto de la factura: está dos
          -- veces (la apertura y su puente, o un asiento a mano contra su
          -- partida), y así se le podía cobrar el doble.
          select format(case when f.contabilizado_en is null
                             then 'la factura #%s tiene %s por cobrar en el libro (1110 + 1120) y su monto es %s, y su puente no la '
                                  'puso en el libro: la trae así la apertura (o un asiento a mano); se corrige la apertura o el '
                                  'monto de la factura'
                             else 'la factura #%s tiene %s por cobrar en el libro (1110 + 1120) y su monto es %s: está dos veces' end,
                        f.num, sum(fac.saldo), round(f.monto, 2))
            from facturas f
            join fac on fac.partida_id = f.id::text
           where f.monto is not null
           group by f.id, f.num, f.monto, f.contabilizado_en
          having sum(fac.saldo) > round(f.monto, 2)
          union all
          -- Una partida, una obra: la de su factura (la guarda de las líneas
          -- ya lo exige; esto ve lo que entró antes).
          select format('la factura #%s tiene %s en %s con %s, y la factura es de la obra %s: la cuenta por cobrar por obra la '
                        'parte en dos. Reclasifícalo con un asiento a mano contra su partida', f.num, sum(l.monto), l.cuenta,
                        coalesce('la obra ' || l.proyecto_id, 'sin obra'), coalesce(f.proyecto_id, '(ninguna)'))
            from asiento_lineas l
            join facturas f on f.id::text = l.partida_id
           where l.partida_tabla = 'facturas'
             and l.cuenta in (fn_puente_cuenta_de('cxc'), fn_puente_cuenta_de('retencion_cxc'))
             and l.proyecto_id is distinct from f.proyecto_id
           group by f.num, l.cuenta, l.proyecto_id, f.proyecto_id
          having sum(l.monto) <> 0
          union all
          select format('el anticipo del cobro %s tiene %s en %s: saldo deudor (se aplicó más de lo que dejó)',
                        l.partida_id, sum(l.monto), l.cuenta)
            from asiento_lineas l
           where l.partida_tabla = 'cobros'
             and l.cuenta in (fn_puente_cuenta_de('cxc'), fn_puente_cuenta_de('retencion_cxc'))
           group by l.partida_id, l.cuenta
          having sum(l.monto) > 0
          union all
          select format('%s %s está dos veces en el libro: en la apertura (%s) y por su puente (%s). Se corrige la apertura con un '
                        'ajuste, o se rehace el papel.', p.tabla, p.id, fn_puente_en_apertura(p.tabla, p.id)->>'asientos', a.numero)
            from (select 'recibos'::text as tabla, r.id::text as id, r.contabilizado_en as asiento
                    from recibos r where r.contabilizado_en is not null
                  union all
                  select 'trabajos_externos', x.id::text, x.contabilizado_en
                    from trabajos_externos x where x.contabilizado_en is not null
                  union all
                  select 'facturas', f.id::text, f.contabilizado_en
                    from facturas f where f.contabilizado_en is not null) p
            join asientos a on a.id = p.asiento
           where fn_puente_en_apertura(p.tabla, p.id) is not null
          limit 50) s;
  control := 'partidas';
  ok      := jsonb_array_length(v_malos) = 0;
  detalle := jsonb_build_object('fallan', v_malos);
  return next;

  -- devengo: el estándar vivo de cada mes abierto, contra las horas
  -- aprobadas y sin pagar de hoy (las mismas cuentas que haría
  -- fn_horas_devengar). Si cuenta horas que una nómina ya pagó dentro del
  -- mes (13-nov-2026: la nómina llegó después del devengo), lo dice así, con
  -- cuántas y qué journal: están dos veces, y fn_horas_devengar lo pone al
  -- día. Lo mismo con las que pagó un JORNAL dentro del mes (14-nov-2026, la
  -- Fase 11c: el pago por Zelle repartido por horas; el devengo se pone al
  -- día solo al repartirlo o deshacerlo, y esto es lo que se ve si no pudo),
  -- con cuántas y qué asiento. Y si el mes tiene un journal de nómina que no
  -- dice qué horas pagó, el devengo cuenta dos veces lo que ese journal pagó
  -- (el 5000 del mes, journal más devengo, por encima de las horas): se
  -- deshace. Si los repartos de los jornales no se dejan leer, el devengo de
  -- un mes abierto no se puede comprobar, y se dice (con qué pegar). Un mes
  -- CERRADO con el doble dentro (el cierre ya no lo deja, pero pudo pasar
  -- antes) sigue en rojo: ya no se deshace con fn_horas_devengar, y el
  -- mensaje dice el ajuste; queda en verde cuando un asiento vivo lo corrige
  -- y lo nombra en su motivo (el número del devengo). Un mes cerrado cuyas
  -- horas cambiaron DESPUÉS de cerrarlo no pone el control en rojo (su
  -- devengo era el de entonces, y ya se reversó el día 1): se enseña en
  -- «cerrados_con_horas_cambiadas».
  -- (13-nov-2026, la revisión final de la Fase 11b) EL PLAN DE CADA MES SE
  -- CALCULA UNA VEZ (pv, materializada). Con el plan en una subconsulta sin
  -- materializar, la base lo volvía a calcular en cada sitio donde se
  -- nombraba; y desde el corte de la nómina se nombra dentro de la cuenta de
  -- las horas del documento del devengo: UNA VEZ POR CADA REPORTE DE HORAS
  -- DEVENGADO. El control tardaba (reportes del mes × lo que tarda un plan)
  -- por cada mes devengado alguna vez —siguen «vivos» para siempre—: medido
  -- en el banco con dos meses devengados de 1,440 reportes, 38 s (el tope de
  -- la API son 8), contra 0.1 s con el c3 de antes del corte; y con él se
  -- caían el control de los puentes, la fila del cierre que lo mira y la
  -- ronda. Así, 0.2 s. Lo vigila pruebas/conta/c3-nomina.sh (su escena del
  -- mes grande).
  -- (14-nov-2026) Y LAS HORAS DEL DEVENGO QUE YA TIENEN PAGO SE BUSCAN DE UNA
  -- PASADA (db): cada reporte del documento contra la lista de los pagados —
  -- por nómina y por jornal, que no se pisan— en una tabla hash, en vez de
  -- recorrer la lista entera por cada reporte (con un mes de 1,500 reportes
  -- devengados y otros 1,500 pagados por jornales eran 2 millones de
  -- comparaciones). Lo vigila pruebas/conta/c3-jornal.sh (su mes grande).
  with pv as materialized (
         select p.periodo, p.estado, v.id, v.numero, v.procedencia, fn_puente_devengo_plan(p.periodo) as plan
           from periodos p
           cross join lateral fn_puente_vivo('horas_devengo', p.periodo) v
          where p.tipo = 'mes' and v.id is not null)
  select coalesce(jsonb_agg(case when x.estado = 'cerrado' and x.doble_jn > 0
                                      and x.plan->>'codigo' is distinct from 'nomina_en_el_mes' and x.doble_n = 0
                                 then format('el devengo de %s (%s) se quedó en el mes cerrado junto con el pago de un jornal dentro '
                                             'del mes (%s), que ya había pagado %s h de las que devengó: %s tiene esas horas dos '
                                             'veces (el devengo en 5000 y su pago real; y su reverso del día 1 las saca del mes '
                                             'siguiente). El mes ya no se toca: si el mes siguiente es del mismo año, el año cuadra '
                                             'y solo el reparto por mes quedó mal; si es de otro año, el año del devengo quedó con '
                                             'ese costo de más y lo ajusta el CPA en el mes abierto. El asiento que lo corrija (o '
                                             'que lo deje dicho) nombra el devengo en su motivo («corrige el devengo %s»), y esto '
                                             'queda en verde.', x.periodo, x.numero, x.jornales, trim_scale(x.doble_jh), x.periodo,
                                             x.numero)
                                 when x.estado = 'cerrado'
                                 then format('el devengo de %s (%s) se quedó en el mes cerrado junto con el journal de nómina '
                                             'del mes (%s)%s: %s tiene esas horas dos veces en 5000 (y su reverso del día 1 las '
                                             'saca del mes siguiente). El mes ya no se toca: si el mes siguiente es del mismo '
                                             'año, el año cuadra y solo el reparto por mes quedó mal; si es de otro año, el '
                                             'año del devengo quedó con ese costo de más y lo ajusta el CPA en el mes abierto. '
                                             'El asiento que lo corrija (o que lo deje dicho) nombra el devengo en su motivo '
                                             '(«corrige el devengo %s»), y esto queda en verde.', x.periodo, x.numero, x.journals,
                                             case when x.plan->>'codigo' is distinct from 'nomina_en_el_mes'
                                                  then format(', que ya había pagado %s h de las que devengó', trim_scale(x.doble_h))
                                                  else '' end
                                             || case when x.doble_jn > 0
                                                     then format(' (y con el pago de un jornal dentro del mes, %s, que ya había '
                                                                 'pagado otras %s h)', x.jornales, trim_scale(x.doble_jh))
                                                     else '' end,
                                             x.periodo, x.numero)
                                 when x.plan->>'codigo' = 'nomina_en_el_mes'
                                 then format('el devengo de %s (%s) convive con el journal de nómina del mes (%s): cuenta dos veces '
                                             'las horas que ese journal ya pagó (en 5000, y en 2210 como por pagar). select '
                                             'fn_horas_devengar(''%s''); lo deshace.', x.periodo, x.numero, x.journals, x.periodo)
                                 when x.plan->>'codigo' = 'jornales_sin_leer'
                                 then format('el devengo de %s (%s) no se puede comprobar: no se pudo leer qué horas pagaron ya los '
                                             'jornales, los pagos repartidos por horas (%s). Vuelve a pegar c10-costo-obra.sql y '
                                             'c3-puentes.sql; si sigue igual, avisa. El devengo se queda como estaba mientras '
                                             'tanto, y el mes no se cierra así.', x.periodo, x.numero,
                                             coalesce(x.plan->'corte'->'jornales'->>'error', 'sin detalle'))
                                 -- (9-dic-2026, C-F7: un pago clasificado a mano a quien cobra por horas; solo en un mes abierto)
                                 when x.plan->>'codigo' = 'pago_a_mano'
                                 then format('el devengo de %s (%s) puede tener un costo dos veces: hay %s. Si ese pago fue por esas '
                                             'horas (%s h), están en el devengo y en el pago. %s Mientras, el devengo se queda como '
                                             'estaba y el mes no se cierra.',
                                             x.periodo, x.numero, x.plan->'a_mano'->>'que',
                                             trim_scale((x.plan->'a_mano'->>'horas')::numeric), x.plan->'a_mano'->>'como')
                                 when x.doble_n > 0 and x.doble_jn = 0
                                 then format('el devengo de %s (%s) cuenta %s h que la nómina ya pagó dentro del mes (%s): están dos '
                                             'veces en 5000 (y en 2210 como por pagar). select fn_horas_devengar(''%s''); lo pone '
                                             'al día: deja solo lo trabajado y todavía sin pagar.', x.periodo, x.numero,
                                             trim_scale(x.doble_h), x.journals, x.periodo)
                                 when x.doble_jn > 0
                                 then format('el devengo de %s (%s) cuenta %s%s h que un jornal ya pagó dentro del mes (%s): están '
                                             'dos veces en el costo del mes (el devengo, a estándar en 5000, y su pago real). '
                                             'select fn_horas_devengar(''%s''); lo pone al día: deja solo lo trabajado y todavía '
                                             'sin pagar.', x.periodo, x.numero,
                                             case when x.doble_n > 0
                                                  then format('%s h que la nómina ya pagó dentro del mes (%s) y ',
                                                              trim_scale(x.doble_h), x.journals)
                                                  else '' end,
                                             trim_scale(x.doble_jh), x.jornales, x.periodo)
                                 else format('el devengo de %s (%s) ya no es el de las horas aprobadas de hoy: select '
                                             'fn_horas_devengar(''%s'');', x.periodo, x.numero, x.periodo) end
                            order by x.periodo) filter (where x.falla), '[]'::jsonb),
         coalesce(jsonb_agg(format('%s (%s): sus horas aprobadas cambiaron después de cerrarlo; su devengo repartió las de '
                                   'entonces y ya se reversó el día 1. Si el cambio importa, se ajusta en el mes abierto.',
                                   x.periodo, x.numero) order by x.periodo) filter (where x.cambiado), '[]'::jsonb)
    into v_malos, v_mas
    from (select v.periodo, v.estado, v.numero, v.plan, db.n as doble_n, db.h as doble_h, db.jn as doble_jn, db.jh as doble_jh,
                 -- (los asientos de los jornales que pagaron horas de ESTE devengo)
                 db.ja as jornales,
                 -- (los journals que nombra el mensaje: los que no dicen qué
                 -- pagaron o, con el corte, los que pagaron horas del devengo)
                 (select string_agg(n.v, ', ')
                    from jsonb_array_elements_text(case when v.plan->>'codigo' = 'nomina_en_el_mes'
                                                        then coalesce(v.plan->'ciegos', v.plan->'nomina')
                                                        else coalesce(v.plan->'corte'->'journals', '[]'::jsonb) end) n(v)) as journals,
                 case when v.estado = 'abierto'
                      then v.procedencia->>'firma' is distinct from v.plan->>'firma' or v.plan->>'codigo' = 'nomina_en_el_mes'
                      else (v.plan->>'codigo' = 'nomina_en_el_mes' or db.n > 0 or db.jn > 0)
                           and not exists (select 1 from asientos c
                                            where c.id <> v.id and position(v.numero in coalesce(c.motivo, '')) > 0
                                              and c.camino not in ('reverso', 'reverso_automatico')
                                              and not exists (select 1 from asientos r
                                                               where r.reversa_a = c.id and r.camino = 'reverso')) end as falla,
                 v.estado = 'cerrado' and v.plan->>'codigo' is distinct from 'nomina_en_el_mes' and db.n = 0 and db.jn = 0
                   and v.plan->>'codigo' is distinct from 'jornales_sin_leer'
                   and v.procedencia->>'firma' is distinct from v.plan->>'firma' as cambiado
            from pv v
            -- (13-nov-2026) las horas que el devengo vivo cuenta y que una
            -- nómina ya pagó con fecha hasta el fin de ese mes (el corte del
            -- plan de hoy, contra el documento del devengo); y (14-nov-2026)
            -- las que pagó un jornal (jn, jh). De una pasada: ver arriba.
            cross join lateral (select count(*) filter (where k.por = 'n') as n,
                                       coalesce(sum(d.h) filter (where k.por = 'n'), 0) as h,
                                       count(*) filter (where k.por = 'j') as jn,
                                       coalesce(sum(d.h) filter (where k.por = 'j'), 0) as jh,
                                       string_agg(distinct v.plan->'corte'->'jornales'->'de'->>d.id, ', ')
                                         filter (where k.por = 'j') as ja
                                  from (select e->>'horas_id' as id,
                                               case when e->>'horas' ~ '^[0-9]+(\.[0-9]+)?$' then (e->>'horas')::numeric end as h
                                          from jsonb_array_elements(case when jsonb_typeof(v.procedencia->'documento'->'horas') = 'array'
                                                                         then v.procedencia->'documento'->'horas'
                                                                         else '[]'::jsonb end) e) d
                                  join (select i.v as id, 'n'::text as por
                                          from jsonb_array_elements_text(coalesce(v.plan->'corte'->'ids', '[]'::jsonb)) i(v)
                                        union all
                                        select i.v, 'j'
                                          from jsonb_array_elements_text(coalesce(v.plan->'corte'->'jornales'->'ids', '[]'::jsonb)) i(v)) k
                                    on k.id = d.id) db) x;
  -- (14-nov-2026, la segunda vuelta de la Fase 11c) EL DEVENGO QUE EL PUENTE
  -- DESHIZO Y QUE HOY VUELVE A TENER QUÉ DEVENGAR. Lo de arriba solo mira los
  -- devengos VIVOS. Un mes abierto que Edgar devengó y cuyo devengo deshizo
  -- el propio puente ya no tiene asiento vivo; su papel dice por qué:
  -- «no_aplica: sin_horas» (una nómina o un jornal pagaron dentro del mes
  -- todo lo que llevaba, o se quedó sin horas aprobadas) o «no_aplica:
  -- nomina_en_el_mes» (convivía con un journal de nómina que no decía qué
  -- horas pagó). Si después ese mes vuelve a tener horas aprobadas y sin
  -- pagar —se aprobó más tarde otro reporte; la nómina que lo pagó todo se
  -- anuló y no se volvió a subir; el journal que no decía qué pagó se
  -- reversó; o el trigger de los jornales no pudo—, nadie lo decía y el mes
  -- se cerraba sin ese costo. Con un jornal que se deshace vuelve solo (el
  -- trigger); esto es la red para lo demás: se dice, con cuántas horas,
  -- cuánto a estándar y la orden que lo resuelve (fn_horas_devengar lo
  -- vuelve a poner, como sustituto del que se deshizo).
  --   · QUÉ MESES: abiertos, con un devengo alguna vez (un asiento suyo que
  --     no es un reverso), sin devengo vivo y con ese papel. El mes que
  --     Edgar NUNCA devengó no tiene nada de eso: no sale (el devengo es
  --     opcional y lo pide él). El retirado a mano (su reverso puesto por
  --     dentro) no deja ese papel: tampoco (fue a propósito). Un mes CERRADO
  --     no se toca (ya no se puede devengar).
  --   · QUÉ SE DICE: si el plan de hoy es postear, que se devengue otra vez.
  --     Si los repartos de los jornales no se dejan leer y el mes tiene
  --     horas aprobadas que ninguna nómina pagó, que no se puede comprobar
  --     (no se supone nada; como con un devengo vivo). Si hoy sigue sin nada
  --     que devengar, o el mes tiene un journal de nómina que no dice qué
  --     pagó (un mes así no se devenga), nada.
  --   · EL PLAN SE CALCULA UNA VEZ POR MES («offset 0»: la subconsulta no se
  --     funde con lo de fuera), y solo de esos meses, que son pocos (los
  --     demás meses abiertos cuestan una búsqueda por índice). La guarda del
  --     cierre (fn_puente_periodos_devengo) mira lo mismo.
  select v_malos || coalesce(jsonb_agg(
           case when s.plan->>'accion' = 'postear'
                then format('el devengo de %s se deshizo porque %s, y ese mes tiene %s h aprobadas y sin pagar al terminar el mes (%s a '
                            'estándar) y ningún devengo: select fn_horas_devengar(''%s''); lo vuelve a poner. El mes no se '
                            'cierra así.', s.periodo, s.por,
                            (select trim_scale(coalesce(sum((e->>'horas')::numeric), 0))
                               from jsonb_array_elements(s.plan->'documento'->'horas') e),
                            s.plan->>'total', s.periodo)
                -- (9-dic-2026, C-F7: antes mandaba a devengar, y devengar dejaba ese costo dos veces en el mes)
                when s.plan->>'codigo' = 'pago_a_mano'
                then format('el devengo de %s se deshizo porque %s, y ese mes vuelve a tener horas sin pagar, pero no se devenga '
                            'todavía: hay %s. La app no sabe si ese pago fue por esas horas (%s h): devengarlas podría poner su '
                            'costo dos veces en el mes. %s El mes no se cierra así.',
                            s.periodo, s.por, s.plan->'a_mano'->>'que', trim_scale((s.plan->'a_mano'->>'horas')::numeric),
                            s.plan->'a_mano'->>'como')
                else format('el devengo de %s se deshizo porque %s, y hoy no se puede comprobar si ese mes vuelve a tener horas '
                            'por devengar: no se pudo leer qué horas pagaron ya los jornales, los pagos repartidos por horas (%s). '
                            'Vuelve a pegar c10-costo-obra.sql y c3-puentes.sql; si sigue igual, avisa. El mes no se cierra así.',
                            s.periodo, s.por, coalesce(s.plan->'corte'->'jornales'->>'error', 'sin detalle')) end
           order by s.periodo), '[]'::jsonb)
    into v_malos
    from (select p.periodo, fn_puente_devengo_plan(p.periodo) as plan,
                 case d.codigo when 'sin_horas' then 'no quedaba nada que devengar'
                               when 'nomina_en_el_mes' then 'convivía con un journal de nómina que no decía qué horas pagó'
                               else format('ya no se contabilizaba (%s)', coalesce(d.codigo, 'sin código')) end as por
            from periodos p
            join puente_documentos d on d.tabla = 'horas_devengo' and d.documento_id = p.periodo and d.estado = 'no_aplica'
           where p.tipo = 'mes' and p.estado = 'abierto'
             and (fn_puente_vivo('horas_devengo', p.periodo)).id is null
             and exists (select 1 from asientos a
                          where a.origen_tabla = 'horas_devengo' and a.origen_id = p.periodo
                            and a.camino not in ('reverso', 'reverso_automatico'))
           offset 0) s
   where s.plan->>'accion' = 'postear'
      or s.plan->>'codigo' = 'pago_a_mano'
      or (s.plan->>'codigo' = 'jornales_sin_leer' and jsonb_array_length(s.plan->'documento'->'horas') > 0);
  control := 'devengo';
  ok      := jsonb_array_length(v_malos) = 0;
  detalle := jsonb_build_object('fallan', v_malos, 'cerrados_con_horas_cambiadas', v_mas);
  return next;

  -- duplicados: el mismo papel dos veces en el libro. Dos recibos con
  -- asiento vivo y la misma foto, o el mismo ticket (número y total, del
  -- mismo proveedor —por sus alias— o del mismo día): un reembolso no tiene
  -- statement de un tercero que lo contradiga, y se detecta sin la IA. Lo
  -- que Edgar confirmó que no es el mismo gasto (puente_revisados,
  -- duplicado) no cuenta. Y dos cobros vigentes que son el mismo depósito.
  -- (El ticket: su número y su total, y el mismo proveedor —por sus alias—
  -- o el mismo día, como lo pregunta el puente.)
  with t as (
         select r.id, a.numero, fn_puente_recibo_ticket(r.num_recibo, r.total) as tick,
                fn_puente_recibo_proveedor(r.proveedor) as provk, nullif(btrim(r.proveedor), '') as prov,
                coalesce(fn_puente_recibo_proveedor(r.proveedor), 'sin_proveedor') || '|'
                  || fn_puente_recibo_ticket(r.num_recibo, r.total) as clave,
                coalesce(r.fecha, fn_fecha_miami(r.creado)) as fecha
           from recibos r
           join asientos a on a.id = r.contabilizado_en
          where fn_puente_recibo_ticket(r.num_recibo, r.total) is not null
       ),
       -- La foto: dos recibos con asiento vivo y la misma foto son el mismo
       -- papel dos veces si son de la misma obra o por el mismo total. De
       -- obras distintas y con su parte cada uno, es un ticket repartido.
       f as (
         select btrim(r.ruta) as dato, r.id, a.numero, coalesce(r.proyecto_id, '') as obra, round(r.total, 2) as total
           from recibos r
           join asientos a on a.id = r.contabilizado_en
          where nullif(btrim(r.ruta), '') is not null
            and not exists (select 1 from puente_revisados pr
                             where pr.tabla = 'recibos' and pr.documento_id = r.id::text and pr.codigo = 'duplicado'
                               and pr.dato = 'ruta:' || btrim(r.ruta))
       )
  select coalesce(jsonb_agg(s.falla order by s.falla), '[]'::jsonb) into v_malos
    from (select format('la foto %s está en dos recibos con asiento vivo de la misma obra o por el mismo total (recibo %s → %s, '
                        'recibo %s → %s): el mismo papel dos veces. Anula el repetido (fn_recibo_anular) y el libro lo reversa',
                        x.dato, x.id, x.numero, y.id, y.numero) as falla
            from f x
            join f y on y.dato = x.dato and y.id > x.id and (y.obra = x.obra or y.total is not distinct from x.total)
          union all
          select format('el ticket %s está en dos recibos con asiento vivo (recibo %s → %s, recibo %s → %s): el mismo gasto dos '
                        'veces%s. Anula el repetido (select fn_recibo_anular(%s, ''repetido del recibo %s'');); si son dos '
                        'gastos distintos, confírmalo: select fn_puentes_confirmar(''recibos'', %s, ''duplicado'', ''motivo'');',
                        y.tick, x.id, x.numero, y.id, y.numero,
                        case when x.provk is not null and x.provk = y.provk
                                  and x.prov is distinct from y.prov
                             then format(' (del mismo proveedor, leído «%s» y «%s»)', x.prov, y.prov)
                             when x.provk is distinct from y.provk then ' (del mismo día)' else '' end,
                        y.id, x.id, y.id)
            from t x
            join t y on y.tick = x.tick and y.id > x.id
                    and ((x.provk is not null and x.provk = y.provk) or x.fecha = y.fecha)
           where not exists (select 1 from puente_revisados pr
                              where pr.tabla = 'recibos' and pr.codigo = 'duplicado'
                                and (   (pr.documento_id = y.id::text and pr.dato = 'ticket:' || y.clave)
                                     or (pr.documento_id = x.id::text and pr.dato = 'ticket:' || x.clave)))
          union all
          -- Los cobros: el mismo depósito dos veces (la misma cuenta y el
          -- mismo monto, a 3 días o menos, la misma referencia o sin ella en
          -- uno, y no dos movimientos distintos del banco), salvo el que
          -- Edgar registró diciendo que es otro (duplicado_motivo) y los que
          -- el banco devolvió.
          select format('los cobros %s (del %s) y %s (del %s), los dos vigentes, parecen el mismo depósito: %s a %s%s. Anula el '
                        'repetido (select fn_cobro_anular(%L, ''repetido del cobro del %s'');)', a.id, a.fecha, b.id, b.fecha,
                        a.monto, a.cuenta, coalesce(', ref ' || coalesce(a.referencia, b.referencia), ''), b.id, a.fecha)
            from cobros a
            join cobros b on b.cuenta = a.cuenta and b.monto = a.monto and abs(b.fecha - a.fecha) <= 3
                         and (b.creado_el, b.id) > (a.creado_el, a.id)
           where a.estado = 'vigente' and b.estado = 'vigente' and a.duplicado_motivo is null and b.duplicado_motivo is null
             and (fn_puente_ref(a.referencia) is null or fn_puente_ref(b.referencia) is null
                  or fn_puente_ref(a.referencia) = fn_puente_ref(b.referencia))
             and not (a.movimiento_id is not null and b.movimiento_id is not null)
             and not exists (select 1 from cobros_devoluciones dv where dv.cobro_id in (a.id, b.id))
          limit 50) s;
  control := 'duplicados';
  ok      := jsonb_array_length(v_malos) = 0;
  detalle := jsonb_build_object('fallan', v_malos,
                                'pendientes', (select count(*) from puente_documentos d
                                                where d.tabla = 'recibos' and d.estado = 'pendiente' and d.codigo = 'duplicado'));
  return next;

  -- cuentas_inactivas: ninguna cuenta retirada (inactiva) con saldo vivo,
  -- medido como c1 (por obra y por código; las de resultado, en los años no
  -- cerrados). Un saldo ahí ya no lo mueve nadie: ningún asiento nuevo entra
  -- a una cuenta inactiva.
  select coalesce(jsonb_agg(s.falla order by s.falla), '[]'::jsonb) into v_malos
    from (select format('la cuenta %s (%s) está inactiva y tiene saldo vivo: %s%s %s. Reactívala para trasladarlo (update cuentas '
                        'set activa = true where codigo = %L;)', c.codigo, c.nombre, coalesce(x.obra, '(sin obra)'),
                        case when x.cc is not null then ' / ' || x.cc else '' end, x.saldo, c.codigo) as falla
            from cuentas c
            cross join lateral (
                   select l.proyecto_id as obra, l.cost_code as cc, sum(l.monto) as saldo
                     from asiento_lineas l
                     join asientos a on a.id = l.asiento_id
                    where l.cuenta = c.codigo
                      and (   c.tipo in ('activo', 'pasivo', 'capital')
                           or not exists (select 1 from periodos p
                                           where p.tipo = 'anio' and p.anio = a.anio and p.estado = 'cerrado'))
                    group by l.proyecto_id, l.cost_code
                   having sum(l.monto) <> 0) x
           where not c.activa
           limit 50) s;
  control := 'cuentas_inactivas';
  ok      := jsonb_array_length(v_malos) = 0;
  detalle := jsonb_build_object('fallan', v_malos,
                                'retenidos', (select count(*) from puente_documentos d
                                               where d.estado = 'contabilizado' and d.codigo = 'cuenta_inactiva'));
  return next;

  -- vistas: una vista que lee los papeles con los permisos de su dueño (sin
  -- security_invoker) se salta la RLS; si además la API la puede escribir,
  -- por ahí se editan papeles que el puente lleva al libro.
  with recursive dep(oid) as (
         select c.oid from pg_class c
          where c.relnamespace = 'public'::regnamespace
            and c.relname in ('recibos', 'facturas', 'trabajos_externos', 'horas', 'proyectos')
         union
         select rw.ev_class
           from dep
           join pg_depend d on d.refobjid = dep.oid and d.refclassid = 'pg_class'::regclass and d.classid = 'pg_rewrite'::regclass
           join pg_rewrite rw on rw.oid = d.objid
          where rw.ev_class <> dep.oid
       )
  select coalesce(jsonb_agg(format('%s puede hacer %s en la vista %s.%s, que lee los papeles con los permisos de su dueño (revoke '
                                   'insert, update, delete on %s.%s from anon, authenticated;)', r.rol, q.priv, n.nspname,
                                   c.relname, n.nspname, c.relname) order by c.relname, r.rol, q.priv), '[]'::jsonb)
    into v_malos
    from pg_class c
    join pg_namespace n on n.oid = c.relnamespace
    cross join (values ('anon'), ('authenticated')) as r(rol)
    cross join (values ('INSERT', 8), ('UPDATE', 4), ('DELETE', 16)) as q(priv, bit)
   where c.oid in (select dep.oid from dep) and c.relkind = 'v'
     and not coalesce((select o.option_value::boolean from pg_options_to_table(c.reloptions) o
                        where o.option_name = 'security_invoker'), false)
     and (pg_relation_is_updatable(c.oid, false) & q.bit) <> 0
     and has_table_privilege(r.rol, c.oid, q.priv);
  control := 'vistas';
  ok      := jsonb_array_length(v_malos) = 0;
  detalle := jsonb_build_object('fallan', v_malos);
  return next;

  -- papel (Storage)
  control := 'papel';
  if to_regclass('storage.objects') is null then
    ok      := true;
    detalle := jsonb_build_object('nota', 'No hay Storage en esta base (banco de pruebas): no aplica.');
  else
    ok      := exists (select 1 from pg_policies p
                        where p.schemaname = 'storage' and p.tablename = 'objects' and p.policyname = 'el papel no se borra'
                          and p.permissive = 'RESTRICTIVE' and p.cmd = 'DELETE')
           and exists (select 1 from pg_policies p
                        where p.schemaname = 'storage' and p.tablename = 'objects' and p.policyname = 'el papel no se mueve'
                          and p.permissive = 'RESTRICTIVE' and p.cmd = 'UPDATE' and p.with_check is not null);
    detalle := jsonb_build_object(
      'nota', 'La foto de un recibo (recibos/) y los documentos (docs/) del almacén fotos no se borran, no se mueven y no se '
              'reemplazan por la API: los protegen las policies restrictivas «el papel no se borra» (DELETE) y «el papel no se '
              'mueve» (UPDATE).',
      'faltan', (select coalesce(jsonb_agg(e.nombre), '[]'::jsonb)
                   from (values ('el papel no se borra', 'DELETE'), ('el papel no se mueve', 'UPDATE')) e(nombre, cmd)
                  where not exists (select 1 from pg_policies p
                                     where p.schemaname = 'storage' and p.tablename = 'objects' and p.policyname = e.nombre
                                       and p.permissive = 'RESTRICTIVE' and p.cmd = e.cmd)),
      'arreglo', case when not ok then 'vuelve a pegar c3-puentes.sql (desde el SQL Editor)' end);
  end if;
  return next;
end $$;

create or replace function public.fn_puente_version()
returns bigint
language sql
immutable
set search_path = public, pg_temp
as $$ select 2026120901::bigint $$;

-- ---------------------------------------------------------------------
-- 3 · COSTO POR OBRA (c10): lo que frena el registro solo de un pago, y la
--     marca, los de la c10-costo-obra.sql de hoy, tal cual («CAMBIO DEL
--     9-dic-2026 (C-F8)», en su cabecera).
-- ---------------------------------------------------------------------
create or replace function public.fn_jornal_frenos(p_movimiento uuid, p_j jsonb)
returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  cfg      jornal_config;
  v_dicho  jornal_pagos;
  v_f      jsonb := '[]'::jsonb;
  v_u      uuid;
  v_nombre text;
  v_hoy    date := fn_fecha_miami(now());
  v_desde  date;
  v_hasta  date;
  v_a      jsonb;
  v_x      text;
  v_h      numeric;
  v_d      timestamptz;
  v_d1     date;
  v_d2     date;
  v_aparta boolean;
  v_estado text;
  v_n      int;
  v_re     boolean := false;
begin
  if p_j is null or not coalesce((p_j->>'reconocido')::boolean, false) or not fn_jornal_ve() then
    return jsonb_build_object('estado', 'ninguno', 'frenos', '[]'::jsonb);
  end if;
  select * into cfg from jornal_config where id = 1;
  select * into v_dicho from jornal_pagos x where x.movimiento_id = p_movimiento;
  v_u      := (p_j->'persona'->>'usuario_id')::uuid;
  v_nombre := coalesce(p_j->'persona'->>'nombre', 'esa persona');
  v_desde  := (p_j->'periodo'->>'desde')::date;
  v_hasta  := (p_j->'periodo'->>'hasta')::date;

  -- Lo automático, apagado.
  if not coalesce(cfg.solo, false) then
    v_f := v_f || jsonb_build_object('codigo', 'apagado', 'clase', 'no', 'corto', 'Lo automático está apagado', 'texto',
      'El registro automático de los pagos a la cuadrilla está apagado (Costo por obra → Ajustes): este pago espera tu «Así es».');
  end if;

  -- EDGAR DIJO QUE NO: lo deshizo (el reparto deshecho, con su motivo) o lo
  -- des-casó en la Bandeja, y no ha pedido después que vuelva a entrar solo.
  select max(x.el), (array_agg(x.motivo order by x.el desc))[1]
    into v_d, v_x
    from (select r.deshecho_el as el, r.deshecho_motivo as motivo
            from jornal_repartos r where r.movimiento_id = p_movimiento and r.estado = 'deshecho'
          union all
          select c.deshecho_el, c.deshecho_motivo
            from banco_casados c where c.movimiento_id = p_movimiento and c.deshecho_el is not null) x;
  if v_d is not null and v_d > coalesce(v_dicho.solo_pedido_el, '-infinity'::timestamptz) then
    v_f := v_f || jsonb_build_object('codigo', 'edgar_dijo_no', 'clase', 'no', 'corto', 'Edgar dijo que no', 'texto',
      format('Lo deshiciste el %s («%s»): no vuelve a entrar solo. Si ya está bien, acéptalo tú con «Así es», o di que vuelva a '
             'entrar solo.', fn_jornal_dia(fn_fecha_miami(v_d), true), left(coalesce(nullif(btrim(v_x), ''), 'sin motivo'), 160)));
  end if;

  -- Lo que no deja aplicar, y cada aviso del cálculo que pide decidir (todos,
  -- menos los del calendario, el del devengo que se pone al día solo y los de
  -- la obra terminada, no aprobada o sin aprobar: su parte va a esa obra igual).
  v_aparta := exists (select 1 from pg_trigger t
                       where t.tgrelid = 'public.asientos'::regclass and t.tgname = 'trg_puente_asientos_jornal'
                         and not t.tgisinternal and t.tgenabled in ('O', 'A'));
  if not coalesce((p_j->>'puede_aplicar')::boolean, false)
     and not exists (select 1 from jsonb_array_elements(p_j->'avisos') a where a->>'texto' = p_j->>'por_que') then
    v_f := v_f || jsonb_build_object('codigo', 'no_se_puede', 'clase', 'pregunta', 'corto', 'No se puede repartir todavía', 'texto',
      coalesce(p_j->>'por_que', 'Este pago no se puede repartir todavía.'));
  end if;
  for v_a in select a.x from jsonb_array_elements(p_j->'avisos') with ordinality as a(x, o) order by a.o loop
    continue when v_a->>'codigo' in ('otro_mes', 'otro_anio', 'obra_terminada', 'obra_sin_aprobar')
                  or (v_a->>'codigo' = 'devengo_estandar' and v_aparta);
    v_f := v_f || jsonb_build_object('codigo', v_a->>'codigo', 'clase', 'pregunta', 'corto', v_a->>'corto', 'texto', v_a->>'texto');
  end loop;

  -- LA PERSONA QUE YA COBRA POR NÓMINA: una nómina le pagó horas en los
  -- últimos 90 días. (Si alguna hora de ESTE reparto la pagó una nómina, ya lo
  -- dijo el cálculo: pagadas_por_nomina.)
  if not exists (select 1 from jsonb_array_elements(p_j->'avisos') a where a->>'codigo' = 'pagadas_por_nomina') then
    select coalesce(sum(h.horas), 0) into v_h
      from horas h
     where h.usuario_id = v_u and h.fecha >= v_hoy - 90 and h.horas > 0
       and (h.id in (select n.horas_id from fn_margen_horas_nomina() n)) is true;
    if v_h > 0 then
      v_f := v_f || jsonb_build_object('codigo', 'cobra_por_nomina', 'clase', 'pregunta', 'corto', 'Ya cobra por nómina', 'texto',
        format('%s ya cobra por nómina (%s h de los últimos 90 días las pagó su nómina): este pago no se registra solo. Si es por '
               'horas que su nómina no paga, acéptalo tú con «Así es»; si es otra cosa (un bono, un reembolso), di que no es de la '
               'cuadrilla y clasifícalo como siempre.', v_nombre, fn_jornal_h(v_h)));
    end if;
  end if;

  -- UN NOMBRE QUE YA NO DISTINGUE: a quien la base dio de alta sola por su
  -- nombre, cuando el banco lo escribe con dos apellidos distintos.
  if p_j->'persona'->>'por' = 'patron' and p_j->'persona'->>'alta' = 'sola' then
    v_x := fn_jornal_nombre_dudas(v_u, substring(p_j->'persona'->>'patron' from '^\\m(.*)\\M$'), false);
    if v_x is not null then
      v_f := v_f || jsonb_build_object('codigo', 'nombre_ambiguo', 'clase', 'pregunta', 'corto', 'Su nombre casa con dos personas', 'texto',
        format('A %s la base la reconoce sola por su nombre, y %s: mira que este pago sea suyo. Para que no vuelva a dudar, pon en '
               'Costo por obra → Personas su nombre completo, como lo escribe el banco.', v_nombre, v_x));
    end if;
  end if;

  -- (C-F8, 9-dic-2026) SOLO COINCIDE SU NOMBRE: a quien la base dio de alta
  -- sola y cuyo nombre en la app es UNA palabra («Zzana») se le reconoce por
  -- esa palabra entera, y el banco puede traer un pago a OTRA persona que se
  -- llame igual («ZZANA OTRA»): con un solo destinatario en el banco no hay
  -- cómo saberlo (con dos ya pregunta: arriba). Entra solo únicamente quien
  -- se reconoce por nombre Y apellido (dos palabras o más), o por el patrón
  -- que Edgar puso en Costo por obra → Personas (alta «edgar»). Con el
  -- nombre solo, el pago SE PROPONE (su tarjeta, con el reparto hecho) y
  -- espera el «Así es». No toca a quien Edgar dio de alta, ni un cheque del
  -- que él dijo de quién es.
  if p_j->'persona'->>'por' = 'patron' and p_j->'persona'->>'alta' = 'sola'
     and coalesce(substring(p_j->'persona'->>'patron' from '^\\m(.*)\\M$'), p_j->'persona'->>'patron', '') !~ '[[:alnum:]][^[:alnum:]]+[[:alnum:]]' then
    v_f := v_f || jsonb_build_object('codigo', 'solo_nombre', 'clase', 'pregunta', 'corto', 'Solo coincide su nombre', 'texto',
      format('La app conoce a %s solo por su nombre («%s»), y el banco puede traer un pago a otra persona que se llame igual: mira '
             'que este pago sea suyo y acéptalo tú con «Así es». Para que sus pagos entren solos, pon en Costo por obra → Personas su '
             'nombre y apellido, como los escribe el banco.', v_nombre,
             coalesce(substring(p_j->'persona'->>'patron' from '^\\m(.*)\\M$'), p_j->'persona'->>'patron', '')));
  end if;

  -- LA SEMANA ANTERIOR SIN PAGO: el pago, por su día, paga la semana en
  -- curso, y la anterior tiene horas suyas sin pago. ¿De cuál es?
  if p_j->'periodo'->>'regla' = 'semana_en_curso' then
    select (o.x->>'horas_sin_pago')::numeric, (o.x->>'desde')::date, (o.x->>'hasta')::date
      into v_h, v_d1, v_d2
      from jsonb_array_elements(p_j->'periodo'->'opciones') as o(x)
     where o.x->>'regla' = 'semana_anterior';
    if coalesce(v_h, 0) > 0 then
      v_f := v_f || jsonb_build_object('codigo', 'semana_anterior_sin_pago', 'clase', 'pregunta', 'corto', 'La semana anterior está sin pago',
        'texto',
        format('La semana anterior (%s) tiene %s h de %s sin pago, y este pago, por su día, pagaría la suya (%s): ¿de cuál de las dos '
               'es? Elige la semana en la tarjeta y acéptalo con «Así es».', fn_jornal_rango(v_d1, v_d2), fn_jornal_h(v_h), v_nombre,
               fn_jornal_rango(v_desde, v_hasta)));
    end if;
  end if;

  -- EL ÚLTIMO INTENTO QUE NO ENTRÓ (lo frenó el banco, las horas o el libro),
  -- si lo que se intentó es lo mismo de hoy (la misma huella).
  if v_dicho.intento_el is not null and v_dicho.intento_visto is not distinct from p_j->>'visto' then
    v_re := v_dicho.intento_el < now() - interval '20 hours';
    v_f := v_f || jsonb_build_object('codigo', 'no_entro', 'clase', 'pregunta', 'corto', 'No entró solo', 'texto',
      case when coalesce(v_dicho.intento_codigo, '') ~ '^(MX[0-9]+|22023|42501)$'
           then 'No entró solo: ' || coalesce(v_dicho.intento_texto, 'el banco no lo dejó pasar.')
           else format('No entró solo: la base contestó con un error que no es de sus reglas (%s). Avisa.',
                       coalesce(v_dicho.intento_codigo, '?')) end);
  end if;

  -- LA SEMANA QUE PAGA TODAVÍA NO TERMINA: espera, y entra solo el lunes.
  if v_hasta >= v_hoy then
    v_f := v_f || jsonb_build_object('codigo', 'semana_sin_terminar', 'clase', 'espera', 'corto', 'Su semana no ha terminado',
      'entra_el', v_hasta + 1, 'texto',
      format('Paga la semana %s, que termina el %s: entra solo el %s, con todas sus horas. Si quieres registrarlo ya, acéptalo tú '
             'con «Así es».', fn_jornal_rango(v_desde, v_hasta), fn_jornal_dia(v_hasta), fn_jornal_dia(v_hasta + 1)));
  end if;

  select case when bool_or(f.x->>'clase' = 'no') then 'no'
              when bool_or(f.x->>'clase' = 'pregunta') then 'pregunta'
              when bool_or(f.x->>'clase' = 'espera') then 'espera' end,
         count(*)
    into v_estado, v_n
    from jsonb_array_elements(v_f) as f(x);
  v_estado := coalesce(v_estado, 'entra');
  select f.x->>'texto' into v_x
    from jsonb_array_elements(v_f) with ordinality as f(x, o)
   where f.x->>'clase' = v_estado
   order by f.o
   limit 1;
  return jsonb_strip_nulls(jsonb_build_object(
    'estado', v_estado,
    'por_que', case when v_n > 1 then format('%s (Y %s cosa(s) más: míralas en la tarjeta.)', v_x, v_n - 1) else v_x end,
    'entra_el', case when v_estado = 'espera' then v_hasta + 1 end,
    'reintenta', case when v_re and v_n = 1 then true end))
    || jsonb_build_object('frenos', v_f);
end $$;
comment on function public.fn_jornal_frenos(uuid, jsonb) is 'c10: lo que frena el registro solo de un pago reconocido, dado su cálculo con la semana que toca: estado (entra, espera —entrará solo—, pregunta —pide una respuesta de Edgar—, no —Edgar dijo que no, o lo automático está apagado—, ninguno), por_que (una frase clara), frenos [{codigo, clase, corto, texto}], entra_el y reintenta. Entra solo lo que se puede aplicar sin ningún aviso que pida decidir (todos los avisos del cálculo frenan menos otro_mes, otro_anio, el del devengo que se pone al día solo y los de la obra terminada, no aprobada o sin aprobar —obra_terminada, obra_sin_aprobar: su parte va a esa obra igual—), sin que la persona cobre ya por nómina, sin dudas con su nombre —y (C-F8, 9-dic-2026) reconocida por nombre y apellido o por el patrón que puso Edgar: a quien la base dio de alta sola con un nombre de una sola palabra, su pago se propone y no entra solo (solo_nombre)—, sin la semana anterior sin pago, con la semana que paga ya terminada, sin un intento reciente que el banco frenó y sin que Edgar lo deshiciera antes. Solo lee; a quien no es el dueño, ninguno.';

create or replace function public.fn_jornal_version() returns bigint
language sql immutable
set search_path = public, pg_temp
as $$ select 2026120901::bigint $$;
comment on function public.fn_jornal_version() is 'c10: la marca de esta versión del jornal y el costo por obra (AAAAMMDDNN; 2026120901: C-F8, con solo el nombre de pila un pago no entra solo; la anterior, 2026111501: la cuadrilla, sola). La pantalla la mira para saber si la base ya registra sola los pagos a la cuadrilla.';

-- ---------------------------------------------------------------------
-- 4 · LA NÓMINA (c15): las filas de su control (cambia el texto del aviso
--     80), las de la c15-nomina.sql de hoy, tal cual («C-F7 (9-dic-2026)»,
--     en su cabecera).
-- ---------------------------------------------------------------------
create or replace function public.fn_nomina_control_filas(p_solo_cuadres boolean default false)
returns table (orden int, control text, nivel text, ok boolean, detalle text, corto text)
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  cfg     nomina_config;
  v_hoy   date := fn_nomina_hoy();
  v_ve    boolean := fn_nomina_ve();
  v_vp    boolean := fn_nomina_ve_personas();
  v_hay   int;
  v_n     int;
  v_txt   text;
  v_s     numeric;
  v_ctas  text[];
  v_mes   text;
  v_ini   date;
  v_tapa  boolean;
  v_n2    int;
  v_devn  text;
  v_devd  boolean;
  v_dvb   int := 0;
  v_cerr  boolean;
  v_x     text;
  c_sin   constant text := 'Hay nóminas en la base y para comprobar esto hace falta el código del teléfono: entra con él.';
  -- (los controles que miran el dinero de una nómina: sin el código del teléfono no se leen, y no se dan por buenos)
  c_dinero constant int[] := array[10, 15, 20, 25, 30, 32, 35, 45, 50, 55, 60, 62, 65, 80];
  c_tablas constant text[] := array['nomina_config', 'nomina_columnas', 'nomina_personas', 'nomina_archivos', 'nomina_corridas',
                                    'nomina_corrida_personas', 'nomina_lineas', 'nomina_reparto', 'nomina_reparto_horas', 'nomina_pagos',
                                    'nomina_pago_partes', 'nomina_declaraciones', 'nomina_lotes', 'nomina_lote_horas', 'nomina_historial'];
  c_fn     constant text[] := array['fn_nomina_precondiciones', 'fn_nomina_por_api', 'fn_nomina_exigir_dueno', 'fn_nomina_ve', 'fn_nomina_aal2',
                                    'fn_nomina_exigir_codigo', 'fn_nomina_ve_personas', 'fn_nomina_guarda', 'fn_nomina_al_libro',
                                    'fn_nomina_usd', 'fn_nomina_h', 'fn_nomina_dia', 'fn_nomina_hoy', 'fn_nomina_lista', 'fn_nomina_norm', 'fn_nomina_clave',
                                    'fn_nomina_monto', 'fn_nomina_fecha', 'fn_nomina_delicado', 'fn_nomina_delicado_texto', 'fn_nomina_dentro',
                                    'fn_nomina_etiqueta', 'fn_nomina_cuenta_mal',
                                    'fn_nomina_cuenta_sin_obra', 'fn_nomina_cuentas', 'fn_nomina_fecha_asiento', 'fn_nomina_apunta',
                                    'fn_nomina_config', 'fn_nomina_columna', 'fn_nomina_journal', 'fn_nomina_leer', 'fn_nomina_propone', 'fn_nomina_ya',
                                    'fn_nomina_ensayo', 'fn_nomina_importar',
                                    'fn_nomina_corrida', 'fn_nomina_descartar', 'fn_nomina_persona', 'fn_nomina_decidir', 'fn_nomina_plan',
                                    'fn_nomina_propuesta', 'fn_nomina_postear', 'fn_nomina_anular', 'fn_nomina_pendiente', 'fn_nomina_cargos',
                                    'fn_nomina_cargo_propuesta', 'fn_nomina_cargo_casar', 'fn_nomina_cargo_cuota', 'fn_nomina_cargo_deshacer',
                                    'fn_nomina_cargos_fuera', 'fn_nomina_cargos_esperan',
                                    'fn_nomina_declaracion', 'fn_nomina_amarre', 'fn_nomina_por_horas', 'fn_nomina_horas_gusto', 'fn_nomina_lote',
                                    'fn_nomina_lote_csv',
                                    'fn_nomina_horas_pagadas', 'fn_nomina_horas_con_pago', 'fn_nomina_cola', 'fn_nomina_pagado_hasta',
                                    'fn_nomina_auxiliar',
                                    'fn_nomina_bolsa', 'fn_nomina_bolsa_repartir', 'fn_nomina_control', 'fn_nomina_control_filas',
                                    'fn_nomina_cierre',
                                    'fn_nomina_pegado'];
begin
  if not v_ve then
    return;
  end if;
  select * into cfg from nomina_config where id = 1;
  select count(*) into v_hay from nomina_corridas k where k.estado in ('posteada', 'anulada');
  -- (por la API y sin el código del teléfono, las corridas no se leen: si algún archivo entró alguna vez, lo que mira el dinero
  -- de una nómina no se da por bueno y lo dice; con el código, o desde el SQL Editor y la ronda, se mira todo)
  v_tapa := not v_vp and exists (select 1 from nomina_archivos);
  if v_tapa then
    v_hay := greatest(v_hay, 1);
  end if;

  -- 10. Cada corrida posteada es su asiento.
  select count(*), fn_nomina_lista(array_agg(q.t order by q.t)) into v_n, v_txt
    from (select format('la nómina del %s (%s): %s', fn_nomina_dia(k.dia_pago), coalesce(k.asiento_numero, 'sin asiento'), x.que) as t
            from nomina_corridas k
            left join asientos a on a.id = k.asiento_id
            cross join lateral (
              select concat_ws(', ',
                case when a.id is null then 'su asiento no está en el libro' end,
                case when a.id is not null and (a.origen_tabla is distinct from 'nomina_corridas' or a.origen_id is distinct from k.id::text)
                     then 'su asiento no dice que es de esta corrida' end,
                case when k.estado = 'posteada' and exists (select 1 from asientos r where r.reversa_a = a.id and r.camino = 'reverso')
                     then 'su asiento se reversó en el libro sin anular la corrida' end,
                case when k.estado = 'anulada' and not exists (select 1 from asientos r where r.reversa_a = a.id and r.camino = 'reverso')
                     then 'está anulada y su asiento sigue vivo' end,
                case when k.estado = 'posteada' and k.burden_asiento_id is not null
                          and exists (select 1 from asientos r where r.reversa_a = k.burden_asiento_id and r.camino = 'reverso')
                     then 'el reparto de su burden se reversó sin anular la corrida' end,
                case when a.id is not null
                          and exists (select 1 from jsonb_each_text(k.pasivos) e
                                       where (e.value)::numeric <> coalesce((select -sum(l.monto) from asiento_lineas l
                                                                              where l.asiento_id = a.id and l.cuenta = e.key), 0))
                     then 'lo que dejó por pagar no es lo que dice su asiento' end,
                -- (la bolsa es la cuenta que está en los dos asientos: lo que el journal le metió y lo que el reparto le sacó
                -- suman cero, sea cual sea su signo —una corrección que devuelve lo trae todo al revés—)
                case when k.estado = 'posteada' and k.burden_asiento_id is not null
                          and (   not exists (select 1 from asiento_lineas b join asiento_lineas j2 on j2.cuenta = b.cuenta
                                               where b.asiento_id = k.burden_asiento_id and j2.asiento_id = a.id)
                               or exists (select 1 from (select l.cuenta, sum(l.monto) as s from asiento_lineas l
                                                          where l.asiento_id = k.burden_asiento_id group by l.cuenta) b
                                                   join (select l2.cuenta, sum(l2.monto) as s from asiento_lineas l2
                                                          where l2.asiento_id = a.id group by l2.cuenta) j2 on j2.cuenta = b.cuenta
                                           where b.s + j2.s <> 0))
                     then 'lo que su journal metió en la bolsa del burden no es lo que su reparto sacó a las obras' end,
                case when a.id is not null
                          and (select coalesce(sum(l.monto), 0) from asiento_lineas l where l.asiento_id = a.id and l.monto > 0)
                              <> k.bruto + k.imp_patron + k.ben_patron + k.reembolsos
                          and k.bruto >= 0 and k.imp_patron >= 0 and k.ben_patron >= 0 and k.reembolsos >= 0
                     then format('su asiento lleva %s al debe y su journal dice %s',
                                 fn_nomina_usd((select coalesce(sum(l.monto), 0) from asiento_lineas l where l.asiento_id = a.id and l.monto > 0)),
                                 fn_nomina_usd(k.bruto + k.imp_patron + k.ben_patron + k.reembolsos)) end) as que) x
           where k.estado in ('posteada', 'anulada') and x.que <> ''
          union all
          select format('el asiento %s dice ser de una nómina y no es el de ninguna corrida posteada', a.numero)
            from asientos a
           where a.origen_tabla in ('nomina_corridas', 'nomina_burden') and a.camino not in ('reverso', 'reverso_automatico')
             and not exists (select 1 from asientos r where r.reversa_a = a.id and r.camino = 'reverso')
             and not exists (select 1 from nomina_corridas k
                              where k.estado = 'posteada' and a.id in (k.asiento_id, k.burden_asiento_id))) q;
  orden := 10; control := 'cada corrida posteada es su asiento'; nivel := 'cuadre'; ok := v_n = 0;
  detalle := case when v_n = 0 then format('%s corrida(s) en el libro: cada una con su asiento, y cada asiento de la nómina con su corrida.', v_hay)
                  else format('%s no cuadra(n): %s. Avisa antes de tocar nada: el libro y la nómina ya no dicen lo mismo.', v_n, v_txt) end;
  -- (13-nov, la revisión de la Fase 11b: el 10, el 25, el 35 y el 62 no tenían texto corto, y su detalle —con importes de una
  -- nómina— era lo que el cierre guardaba y mandaba al teléfono)
  corto := case when v_n > 0 then format('%s nómina(s) no cuadra(n) con su asiento en el libro: avisa antes de tocar nada.', v_n) end;
  if v_tapa and orden = any (c_dinero) then ok := false; detalle := c_sin; corto := c_sin; end if;
  corto := coalesce(corto, detalle);
  return next;
  corto := null;

  -- 15. Cada corrida posteada cuadra con su journal.
  select count(*), fn_nomina_lista(array_agg(q.t order by q.t)) into v_n, v_txt
    from (select format('la nómina del %s: %s', fn_nomina_dia(k.dia_pago),
                        concat_ws(', ', case when not k.cuadra then 'se posteó sin cuadrar con su archivo' end,
                                        case when k.bruto - k.imp_empleado - k.deducciones + k.reembolsos_en_neto <> k.neto
                                             then format('bruto − retenido − deducciones da %s y su neto es %s',
                                                         fn_nomina_usd(k.bruto - k.imp_empleado - k.deducciones + k.reembolsos_en_neto),
                                                         fn_nomina_usd(k.neto)) end,
                                        case when jsonb_array_length(k.sin_clasificar) > 0 then 'tiene columnas con cifras sin clasificar' end)) as t
            from nomina_corridas k
           where k.estado = 'posteada'
             and (not k.cuadra or k.bruto - k.imp_empleado - k.deducciones + k.reembolsos_en_neto <> k.neto
                  or jsonb_array_length(k.sin_clasificar) > 0)
          union all
          select format('la nómina del %s: las líneas de %s no suman sus totales', fn_nomina_dia(k.dia_pago), cp.nombre)
            from nomina_corridas k
            join nomina_corrida_personas cp on cp.corrida_id = k.id
            cross join lateral (
              select coalesce(sum(l.monto) filter (where l.clase = 'bruto'), 0) as bruto,
                     coalesce(sum(l.monto) filter (where l.clase = 'imp_empleado'), 0) as imp_empleado,
                     coalesce(sum(l.monto) filter (where l.clase = 'deduccion'), 0) as deducciones,
                     coalesce(sum(l.monto) filter (where l.clase = 'neto'), 0) as neto,
                     coalesce(sum(l.monto) filter (where l.clase = 'reembolso'), 0) as reembolsos,
                     coalesce(sum(l.monto) filter (where l.clase = 'imp_patron'), 0) as imp_patron,
                     coalesce(sum(l.monto) filter (where l.clase = 'ben_patron'), 0) as ben_patron
                from nomina_lineas l where l.corrida_id = k.id and l.persona_id = cp.persona_id) s
           where k.estado = 'posteada' and v_vp
             and (cp.bruto <> s.bruto or cp.imp_empleado <> s.imp_empleado or cp.deducciones <> s.deducciones or cp.neto <> s.neto
                  or cp.reembolsos <> s.reembolsos or cp.imp_patron <> s.imp_patron or cp.ben_patron <> s.ben_patron)) q;
  orden := 15; control := 'cada corrida posteada cuadra con su journal'; nivel := 'cuadre';
  ok := v_n = 0 and (v_vp or v_hay = 0);
  detalle := case when v_n > 0 then format('%s no cuadra(n): %s.', v_n, v_txt)
                  when not v_vp and v_hay > 0 then c_sin
                  else 'Cada corrida posteada cuadra al centavo con su journal: bruto − retenido − deducciones = neto, persona por persona y en total.' end;
  corto := case when v_n > 0 then format('%s cosa(s) de una nómina posteada no cuadran con su journal.', v_n) end;
  if v_tapa and orden = any (c_dinero) then ok := false; detalle := c_sin; corto := c_sin; end if;
  corto := coalesce(corto, detalle);
  return next;
  corto := null;

  -- 20. El reparto y el lote.
  if v_vp then
    select count(*), fn_nomina_lista(array_agg(q.t order by q.t)) into v_n, v_txt
      from (select format('la nómina del %s: el reparto de %s suma %s de sueldo y %s de lo patronal, y su journal dice %s y %s',
                          fn_nomina_dia(k.dia_pago), cp.nombre, fn_nomina_usd(r.b), fn_nomina_usd(r.p), fn_nomina_usd(cp.bruto),
                          fn_nomina_usd(cp.imp_patron + cp.ben_patron)) as t
              from nomina_corridas k
              join nomina_corrida_personas cp on cp.corrida_id = k.id
              cross join lateral (select coalesce(sum(r.monto) filter (where r.clase = 'bruto'), 0) as b,
                                         coalesce(sum(r.monto) filter (where r.clase = 'patron'), 0) as p
                                    from nomina_reparto r where r.corrida_id = k.id and r.persona_id = cp.persona_id) r
             where k.estado = 'posteada' and (r.b <> cp.bruto or r.p <> cp.imp_patron + cp.ben_patron)
            union all
            select format('la nómina del %s: el lote de %s reparte %s por sus horas y su reparto por horas es de %s', fn_nomina_dia(k.dia_pago),
                          cp.nombre, fn_nomina_usd(h.b), fn_nomina_usd(r.b))
              from nomina_corridas k
              join nomina_corrida_personas cp on cp.corrida_id = k.id
              cross join lateral (select coalesce(sum(rh.bruto), 0) as b from nomina_reparto_horas rh
                                   where rh.corrida_id = k.id and rh.persona_id = cp.persona_id) h
              cross join lateral (select coalesce(sum(r.monto), 0) as b from nomina_reparto r
                                   where r.corrida_id = k.id and r.persona_id = cp.persona_id and r.clase = 'bruto' and r.horas is not null) r
             where k.estado = 'posteada' and h.b <> r.b
            union all
            select format('la nómina del %s (%s): su lote %s', fn_nomina_dia(k.dia_pago), k.estado,
                          case when k.estado = 'posteada' then 'tiene horas que ya no están vivas' else 'sigue teniendo horas vivas' end)
              from nomina_corridas k
             where k.estado in ('posteada', 'anulada')
               and exists (select 1 from nomina_reparto_horas rh where rh.corrida_id = k.id and rh.vivo <> (k.estado = 'posteada'))) q;
  else
    v_n := 0; v_txt := null;
  end if;
  orden := 20; control := 'el reparto de cada corrida suma su journal, y su lote es el de sus horas'; nivel := 'cuadre';
  ok := v_n = 0 and (v_vp or v_hay = 0);
  detalle := case when v_n > 0 then format('%s no cuadra(n): %s.', v_n, v_txt)
                  when not v_vp and v_hay > 0 then c_sin
                  else 'El reparto de cada persona suma su bruto y lo patronal al centavo, cada lote reparte lo que dice su reparto, y ninguna hora '
                       'está en dos nóminas vivas.' end;
  corto := case when v_n > 0 then format('%s cosa(s) del reparto de una nómina no suman lo de su journal.', v_n) end;
  if v_tapa and orden = any (c_dinero) then ok := false; detalle := c_sin; corto := c_sin; end if;
  corto := coalesce(corto, detalle);
  return next;
  corto := null;

  -- 25. Los cargos casados.
  select count(*), fn_nomina_lista(array_agg(q.t order by q.t)) into v_n, v_txt
    from (select format('el cargo del %s por %s: %s', fn_nomina_dia(g.fecha), fn_nomina_usd(g.monto),
                        concat_ws(', ',
                          case when m.id is null or m.estado not in ('casado', 'en_transito') or m.asiento_id is distinct from g.asiento_id
                               then 'ya no está casado con su asiento en el banco (se des-casó en la Bandeja)'
                                    || case when exists (select 1 from asientos r where r.reversa_a = g.asiento_id and r.camino = 'reverso')
                                            then ', y su asiento ya está reversado' else '' end
                                    || ': en Cargos de Gusto, deshazlo aquí también, o cásalo otra vez y se apunta solo'
                               when exists (select 1 from asientos r where r.reversa_a = g.asiento_id and r.camino = 'reverso')
                               then 'su asiento se reversó' end,
                          case when g.clase <> 'cuota' and g.monto <> coalesce((select sum(pp.monto) from nomina_pago_partes pp where pp.pago_id = g.id), 0)
                               then 'sus partes no suman el cargo' end,
                          case when g.clase <> 'cuota' and exists (select 1 from nomina_pago_partes pp join nomina_corridas k on k.id = pp.corrida_id
                                                                    where pp.pago_id = g.id and k.estado <> 'posteada')
                               then 'paga una nómina que ya no está posteada' end,
                          case when g.traspaso_id is not null and exists (select 1 from asientos r where r.reversa_a = g.traspaso_id)
                               then 'su traspaso (el asiento que pasó lo que había a favor de una cuenta a otra) se reversó sin deshacer el cargo' end)) as t
            from nomina_pagos g
            left join movimientos_banco m on m.id = g.movimiento_id
           where g.estado = 'aplicado'
             and (m.id is null or m.estado not in ('casado', 'en_transito') or m.asiento_id is distinct from g.asiento_id
                  or (g.traspaso_id is not null and exists (select 1 from asientos r where r.reversa_a = g.traspaso_id))
                  or exists (select 1 from asientos r where r.reversa_a = g.asiento_id and r.camino = 'reverso')
                  or (g.clase <> 'cuota' and g.monto <> coalesce((select sum(pp.monto) from nomina_pago_partes pp where pp.pago_id = g.id), 0))
                  or (g.clase <> 'cuota' and exists (select 1 from nomina_pago_partes pp join nomina_corridas k on k.id = pp.corrida_id
                                                      where pp.pago_id = g.id and k.estado <> 'posteada')))
          union all
          -- (un cargo ya deshecho cuyo traspaso sigue vivo en el libro)
          select format('el cargo del %s por %s está deshecho y su traspaso (el asiento %s, que pasó lo que había a favor de una cuenta a '
                        'otra) sigue vivo: reversa ese asiento en el Libro', fn_nomina_dia(g.fecha), fn_nomina_usd(g.monto), a.numero)
            from nomina_pagos g join asientos a on a.id = g.traspaso_id
           where g.estado = 'deshecho' and not exists (select 1 from asientos r where r.reversa_a = g.traspaso_id)
          union all
          select format('la nómina del %s tiene pagado de más en %s: dejó %s %s y sus cargos suman %s', fn_nomina_dia(p.dia_pago), p.cuenta,
                        case when p.acreditado < 0 then 'a favor' else 'por pagar' end, fn_nomina_usd(abs(p.acreditado)), fn_nomina_usd(p.pagado))
            from fn_nomina_pendiente() p
           where (p.acreditado >= 0 and p.pendiente < 0) or (p.acreditado < 0 and p.pendiente > 0)) q;
  orden := 25; control := 'cada cargo de Gusto casado sigue casado, sus partes suman el cargo y nada está pagado de más'; nivel := 'cuadre';
  ok := v_n = 0;
  detalle := case when v_n = 0 then format('%s cargo(s) de Gusto resueltos desde la nómina, cada uno con su asiento del banco.',
                                           (select count(*) from nomina_pagos g where g.estado = 'aplicado'))
                  else format('%s no cuadra(n): %s.', v_n, v_txt) end;
  corto := case when v_n > 0 then format('%s cargo(s) de Gusto casado(s) —o lo pagado de una nómina— ya no cuadra(n) con su asiento del '
                                         'banco: míralo en Nómina → Cargos de Gusto.', v_n) end;
  if v_tapa and orden = any (c_dinero) then ok := false; detalle := c_sin; corto := c_sin; end if;
  corto := coalesce(corto, detalle);
  return next;
  corto := null;

  -- (14-nov, los arreglos de la verificación de la Fase 11c) LOS AVISOS, del 30 al 85: quien pide solo los cuadres se los salta.
  -- (Su texto no va más sangrado para no mover ni una línea de ellos.)
  if not coalesce(p_solo_cuadres, false) then

  -- 30. Corridas importadas sin postear.
  select count(*), fn_nomina_lista(array_agg(format('la del %s (%s, bruto %s)%s', fn_nomina_dia(k.dia_pago), k.tipo, fn_nomina_usd(k.bruto),
                                                    case when not k.cuadra then ': NO cuadra con su archivo'
                                                         when jsonb_array_length(k.sin_clasificar) > 0 then ': trae columnas sin clasificar'
                                                         else '' end) order by k.dia_pago, k.id))
    into v_n, v_txt from nomina_corridas k where k.estado = 'importada';
  orden := 30; control := 'corridas importadas sin postear'; nivel := 'aviso'; ok := v_n = 0;
  detalle := case when v_n = 0 then 'Ninguna nómina importada espera por postear.'
                  else format('%s nómina(s) importada(s) y sin postear: %s. Mientras no se posteen no están en el libro: ábrelas, resuelve lo que '
                              'las frene y postéalas (o descártalas si se subieron por error).', v_n, v_txt) end;
  corto := case when v_n > 0 then format('%s nómina(s) importada(s) y sin postear: mientras no se posteen no están en el libro.', v_n) end;
  if v_tapa and orden = any (c_dinero) then ok := false; detalle := c_sin; corto := c_sin; end if;
  corto := coalesce(corto, detalle);
  return next;
  corto := null;

  -- 32. Nóminas que parecen la misma, dos veces (las mismas personas con el mismo bruto y el mismo neto, el mismo día de pago o
  -- con un período que se pisa; o, si a una le falta el período, a menos de una semana; o la misma nómina del mismo archivo,
  -- subido otra vez), sin que Edgar haya dicho por qué son dos.
  -- (13-nov, la revisión de la Fase 11b) … o POR PARTES: todas las personas de una, cada una con su mismo bruto y su mismo neto,
  -- están dentro de la otra (el journal de un empleado y el de todos), el mismo día, con un período que se pisa o, si a una le
  -- falta el período, a menos de una semana.
  select count(*), fn_nomina_lista(array_agg(q.t order by q.t)), count(*) filter (where q.dos) into v_n, v_txt, v_n2
    from (with kp as materialized (
            select k.id, k.estado, k.dia_pago, k.periodo_desde, k.periodo_hasta, k.firma_personas, k.otra_porque, k.importada_el, k.n,
                   k.archivo_id, k.asiento_numero, k.personas, k.bruto,
                   (select coalesce(array_agg(round(cp.bruto, 2) || ':' || round(cp.neto, 2)), '{}')
                      from nomina_corrida_personas cp where cp.corrida_id = k.id) as pares
              from nomina_corridas k where k.estado in ('importada', 'posteada'))
          select format('la del %s (%s%s) y la del %s (%s%s): %s', fn_nomina_dia(a1.dia_pago), a1.estado,
                        coalesce(', asiento ' || a1.asiento_numero, ''), fn_nomina_dia(b1.dia_pago), b1.estado,
                        coalesce(', asiento ' || b1.asiento_numero, ''),
                        case when b1.firma_personas = a1.firma_personas then format('%s persona(s), bruto %s', a1.personas, fn_nomina_usd(a1.bruto))
                             else format('las %s persona(s) de una están en la otra, cada una con su mismo bruto y su mismo neto (por partes)',
                                         least(a1.personas, b1.personas)) end) as t,
                 a1.estado = 'posteada' and b1.estado = 'posteada' as dos
            from kp a1
            join kp b1 on (b1.importada_el, b1.id) > (a1.importada_el, a1.id) and b1.otra_porque is null
                      and (   (a1.firma_personas is not null and b1.firma_personas = a1.firma_personas
                               and (b1.dia_pago = a1.dia_pago
                                    or (b1.periodo_desde is not null and a1.periodo_desde is not null
                                        and b1.periodo_desde <= a1.periodo_hasta and b1.periodo_hasta >= a1.periodo_desde)
                                    or ((b1.periodo_desde is null or a1.periodo_desde is null) and abs(b1.dia_pago - a1.dia_pago) <= 6)
                                    or (b1.n = a1.n and b1.archivo_id <> a1.archivo_id
                                        and exists (select 1 from nomina_archivos f1 join nomina_archivos f2 on f2.sha256 = f1.sha256
                                                     where f1.id = a1.archivo_id and f2.id = b1.archivo_id))))
                           or (b1.firma_personas is distinct from a1.firma_personas
                               and (b1.dia_pago = a1.dia_pago
                                    or (b1.periodo_desde is not null and a1.periodo_desde is not null
                                        and b1.periodo_desde <= a1.periodo_hasta and b1.periodo_hasta >= a1.periodo_desde)
                                    or ((b1.periodo_desde is null or a1.periodo_desde is null) and abs(b1.dia_pago - a1.dia_pago) <= 6))
                               and (fn_nomina_dentro(a1.pares, b1.pares) or fn_nomina_dentro(b1.pares, a1.pares))))) q;
  orden := 32; control := 'nóminas que parecen la misma, dos veces'; nivel := 'aviso'; ok := v_n = 0;
  detalle := case when v_n = 0 then 'Ninguna nómina viva trae a las mismas personas con las mismas cifras que otra del mismo día (o del mismo período).'
                  else format('%s caso(s): %s. Traen a las mismas personas, cada una con su mismo bruto y su mismo neto: parecen la misma '
                              'nómina subida dos veces%s. Si es la misma, descarta la que sobra (o anúlala, si ya se posteó); si de verdad '
                              'son dos, di por qué en la segunda.', v_n, v_txt,
                              case when v_n2 > 0 then format(' (%s ya con las DOS en el libro: su sueldo está dos veces)', v_n2) else '' end) end;
  corto := case when v_n > 0 then format('%s par(es) de nóminas parecen la misma, subida dos veces%s.', v_n,
                                         case when v_n2 > 0 then ' (y ya está dos veces en el libro)' else '' end) end;
  if v_tapa and orden = any (c_dinero) then ok := false; detalle := c_sin; corto := c_sin; end if;
  corto := coalesce(corto, detalle);
  return next;
  corto := null;

  -- 35. Cargos de Gusto sin casar.
  select count(*), coalesce(sum(g.monto), 0), fn_nomina_lista(array_agg(format('%s del %s («%s»)', fn_nomina_usd(g.monto), fn_nomina_dia(g.fecha),
                                                                               left(coalesce(g.descripcion, ''), 40)) order by g.fecha, g.movimiento_id))
    into v_n, v_s, v_txt from fn_nomina_cargos_esperan() g where g.estado = 'pendiente';   -- (sin armar la propuesta de cada uno)
  orden := 35; control := 'cargos de Gusto en el banco sin casar con su nómina'; nivel := 'aviso'; ok := v_n = 0;
  detalle := case when v_n = 0 then 'Ningún cargo de Gusto espera en la Bandeja del banco.'
                  else format('%s cargo(s) de Gusto por %s esperan en el banco: %s. Cada uno se casa con lo que su nómina dejó por pagar (o se '
                              'dice que es la cuota mensual): mientras no, la conciliación del banco no se confirma.', v_n, fn_nomina_usd(v_s), v_txt) end;
  corto := case when v_n > 0 then format('%s cargo(s) de Gusto esperan en el banco sin casar con su nómina: mientras no, la conciliación del '
                                         'banco no se confirma.', v_n) end;
  if v_tapa and orden = any (c_dinero) then ok := false; detalle := c_sin; corto := c_sin; end if;
  corto := coalesce(corto, detalle);
  return next;
  corto := null;

  -- 40. Personas sin enlazar o sin confirmar.
  select count(*), fn_nomina_lista(array_agg(format('%s (%s)', pe.nombre,
                                                    case when pe.usuario_id is null then 'sin enlazar'
                                                         when not exists (select 1 from perfiles pf where pf.id = pe.usuario_id) then 'su perfil ya no existe'
                                                         else 'sin confirmar' end) order by pe.nombre))
    into v_n, v_txt
    from nomina_personas pe
   where pe.activo and (pe.usuario_id is null or pe.confirmado_el is null or not exists (select 1 from perfiles pf where pf.id = pe.usuario_id));
  orden := 40; control := 'personas de la nómina sin enlazar o sin confirmar'; nivel := 'aviso'; ok := v_n = 0;
  detalle := case when v_n = 0 then 'Cada persona de la nómina está enlazada con su perfil de la app y confirmada.'
                  else format('%s persona(s): %s. Sus nóminas no se postean hasta decir quién es cada una en la app y su clase (campo, oficial u '
                              'oficina).', v_n, v_txt) end;
  corto := case when v_n > 0 then format('%s persona(s) de la nómina sin enlazar o sin confirmar: sus nóminas no se postean hasta decir quién es '
                                         'cada una.', v_n) end;
  if v_tapa and orden = any (c_dinero) then ok := false; detalle := c_sin; corto := c_sin; end if;
  corto := coalesce(corto, detalle);
  return next;
  corto := null;

  -- 45. Horas de Gusto distintas de las aprobadas (corridas vivas de los últimos 120 días).
  if v_vp then
    select count(*), fn_nomina_lista(array_agg(q.t order by q.t)) into v_n, v_txt
      from (select format('%s en la nómina del %s: Gusto le pagó %s h y en la app tiene %s h aprobadas del período', cp.nombre,
                          fn_nomina_dia(k.dia_pago), fn_nomina_h(cp.horas), fn_nomina_h(h.ap)) as t
              from nomina_corridas k
              join nomina_corrida_personas cp on cp.corrida_id = k.id
              join nomina_personas pe on pe.id = cp.persona_id and pe.clase = 'campo' and pe.usuario_id is not null
              cross join lateral (select coalesce(sum(h.horas), 0) as ap from horas h
                                   where h.usuario_id = pe.usuario_id and h.fecha between k.periodo_desde and k.periodo_hasta
                                     and h.aprobado_el is not null and h.horas > 0 and h.horas < 100000) h
             where k.estado in ('importada', 'posteada') and k.periodo_desde is not null and k.dia_pago >= v_hoy - 120
               and k.toma_horas   -- (un bono o una corrección no pagan las horas del período: su columna de horas no dice nada)
               and cp.horas is not null and cp.horas <> h.ap) q;
  else
    v_n := 0; v_txt := null;
  end if;
  orden := 45; control := 'horas que pagó Gusto distintas de las aprobadas en la app'; nivel := 'aviso';
  ok := v_n = 0 and (v_vp or v_hay = 0);
  detalle := case when v_n > 0 then format('%s caso(s): %s. El sueldo se repartió (o se repartirá) por las horas de la app: si faltan por aprobar o '
                                           'sobran en Gusto, míralo.', v_n, v_txt)
                  when not v_vp and v_hay > 0 then c_sin
                  else 'Las horas que pagó Gusto son las aprobadas en la app, persona por persona (nóminas de los últimos 120 días).' end;
  corto := case when v_n > 0 then format('%s caso(s) en que las horas que pagó Gusto no son las aprobadas en la app.', v_n) end;
  if v_tapa and orden = any (c_dinero) then ok := false; detalle := c_sin; corto := c_sin; end if;
  corto := coalesce(corto, detalle);
  return next;
  corto := null;

  -- 50. Horas aprobadas de un período ya pagado que no entraron en ninguna nómina.
  if v_vp then
    select count(*), coalesce(sum(q.h), 0), fn_nomina_lista(array_agg(q.t order by q.t)) into v_n, v_s, v_txt
      from (select sum(h.horas) as h,
                   format('%s: %s h del %s al %s (período de la nómina del %s)', pe.nombre, fn_nomina_h(sum(h.horas)), fn_nomina_dia(min(h.fecha)),
                          fn_nomina_dia(max(h.fecha)), fn_nomina_dia(k.dia_pago)) as t
              from nomina_corridas k
              join nomina_corrida_personas cp on cp.corrida_id = k.id
              join nomina_personas pe on pe.id = cp.persona_id and pe.clase = 'campo' and pe.usuario_id is not null
              join horas h on h.usuario_id = pe.usuario_id and h.fecha between k.periodo_desde and k.periodo_hasta
                          and h.aprobado_el is not null and h.horas > 0 and h.horas < 100000
             where k.estado = 'posteada' and k.toma_horas and k.periodo_desde is not null and k.dia_pago >= v_hoy - 120
               and not exists (select 1 from nomina_reparto_horas rh where rh.horas_id = h.id and rh.titular and rh.vivo)
               and not exists (select 1 from jornal_reparto_horas jh join jornal_repartos jr on jr.id = jh.reparto_id
                                where jh.horas_id = h.id and jr.estado = 'aplicado')
             group by k.id, k.dia_pago, pe.id, pe.nombre) q;
  else
    v_n := 0; v_txt := null; v_s := 0;
  end if;
  orden := 50; control := 'horas aprobadas de un período ya pagado que no entraron en ninguna nómina'; nivel := 'aviso';
  ok := v_n = 0 and (v_vp or v_hay = 0);
  detalle := case when v_n > 0 then format('%s h en %s caso(s): %s. Se aprobaron (o cambiaron de fecha) después de postear su nómina: ninguna nómina '
                                           'las pagó ni les repartió sueldo. Si Gusto ya las pagó en esa nómina, anúlala y vuelve a subirla; si '
                                           'se pagan en la siguiente, entrarán con su corrección.', fn_nomina_h(v_s), v_n, v_txt)
                  when not v_vp and v_hay > 0 then c_sin
                  else 'Todas las horas aprobadas de los períodos ya pagados entraron en su nómina (últimos 120 días).' end;
  corto := case when v_n > 0 then format('%s h aprobadas de un período ya pagado no entraron en ninguna nómina (%s caso(s)).', fn_nomina_h(v_s), v_n) end;
  if v_tapa and orden = any (c_dinero) then ok := false; detalle := c_sin; corto := c_sin; end if;
  corto := coalesce(corto, detalle);
  return next;
  corto := null;

  -- 55. Horas de un lote ya repartido que cambiaron después.
  if v_vp then
    select count(*), fn_nomina_lista(array_agg(q.t order by q.t)) into v_n, v_txt
      from (select format('el reporte %s de la nómina del %s: %s', rh.horas_id, fn_nomina_dia(k.dia_pago),
                          case when h.id is null then 'ya no existe'
                               when h.aprobado_el is null then 'perdió su aprobación (le cambiaron algo)'
                               else concat_ws(', ', case when h.horas <> rh.horas then format('eran %s h y ahora son %s', fn_nomina_h(rh.horas), fn_nomina_h(h.horas)) end,
                                                    case when h.proyecto_id is distinct from rh.proyecto_id then 'cambió de obra' end,
                                                    case when nullif(btrim(h.co, E' \t\r\n'), '') is distinct from rh.co then 'cambió de CO' end,
                                                    case when h.fecha <> rh.fecha then 'cambió de fecha' end,
                                                    case when h.usuario_id <> rh.usuario_id then 'cambió de persona' end) end) as t
              from nomina_reparto_horas rh
              join nomina_corridas k on k.id = rh.corrida_id
              left join horas h on h.id = rh.horas_id
             where rh.vivo and k.estado = 'posteada'
               and (h.id is null or h.aprobado_el is null or h.horas <> rh.horas or h.proyecto_id is distinct from rh.proyecto_id
                    or nullif(btrim(h.co, E' \t\r\n'), '') is distinct from rh.co or h.fecha <> rh.fecha or h.usuario_id <> rh.usuario_id)) q;
  else
    v_n := 0; v_txt := null;
  end if;
  orden := 55; control := 'horas de una nómina ya repartida que cambiaron después'; nivel := 'aviso';
  ok := v_n = 0 and (v_vp or v_hay = 0);
  detalle := case when v_n > 0 then format('%s reporte(s): %s. El sueldo se repartió con las horas de entonces: si el cambio mueve dinero entre '
                                           'obras, anula la nómina y vuelve a subirla (se repartirá con las de hoy).', v_n, v_txt)
                  when not v_vp and v_hay > 0 then c_sin
                  else 'Las horas con que se repartió cada nómina siguen como estaban.' end;
  if v_tapa and orden = any (c_dinero) then ok := false; detalle := c_sin; corto := c_sin; end if;
  corto := coalesce(corto, detalle);
  return next;
  corto := null;

  -- 60. Lo que quedó por pagar (o a favor) y no baja. Cada cosa con su camino: el neto y los impuestos los cobra Gusto; el neto
  -- de quien cobró con cheque de papel baja cuando el cheque se cobra; las deducciones las paga quien las cobra (la manutención,
  -- Gusto; una cuota sindical, un seguro o un 401(k) por fuera, a ese tercero); y lo que una corrección dejó a favor lo descuenta
  -- o lo devuelve Gusto.
  select count(*), coalesce(sum(abs(p.pendiente)), 0),
         fn_nomina_lista(array_agg(format('%s %sen %s de la nómina del %s', fn_nomina_usd(abs(p.pendiente)),
                                          case when p.pendiente < 0 then 'a favor ' else '' end, p.cuenta, fn_nomina_dia(p.dia_pago))
                                   order by p.dia_pago, p.cuenta)),
         concat_ws(' ',
           case when bool_or(p.pendiente > 0 and p.clase in ('neto', 'impuestos'))
                then 'El neto y los impuestos los cobra Gusto: si ya los cobró, falta casar su cargo (Cargos de Gusto); si no, míralo en '
                     'Gusto. Si a alguien se le pagó con cheque de papel, su neto baja cuando ese cheque se cobra en el banco: ese cargo '
                     'se casa aquí, como pagado por fuera de Gusto.' end,
           case when bool_or(p.pendiente > 0 and p.clase = 'deducciones')
                then 'Las deducciones las paga quien las cobra: la manutención, Gusto (su cargo se casa aquí); una cuota sindical, un '
                     'seguro o un 401(k) que no pasan por Gusto se le pagan a ese tercero, y ese pago del banco se casa aquí como pagado '
                     'por fuera de Gusto (no se clasifica en la Bandeja).' end,
           case when bool_or(p.pendiente < 0)
                then 'Lo que está a favor (una corrección que devolvió) lo descuenta Gusto de un cargo o lo devuelve al banco: ese '
                     'movimiento se casa aquí.' end)
    into v_n, v_s, v_txt, v_mes
    from fn_nomina_pendiente() p where p.pendiente <> 0 and p.dia_pago + cfg.saldo_dias < v_hoy;
  orden := 60; control := 'lo que una nómina dejó por pagar y sigue sin su cargo'; nivel := 'aviso'; ok := v_n = 0;
  detalle := case when v_n = 0 then format('Nada de lo que dejaron por pagar las nóminas lleva más de %s días sin su cargo.', cfg.saldo_dias)
                  else format('%s en %s saldo(s) con más de %s días: %s. %s', fn_nomina_usd(v_s), v_n, cfg.saldo_dias, v_txt, v_mes) end;
  corto := case when v_n > 0 then format('%s saldo(s) de una nómina llevan más de %s días sin su cargo del banco.', v_n, cfg.saldo_dias) end;
  if v_tapa and orden = any (c_dinero) then ok := false; detalle := c_sin; corto := c_sin; end if;
  corto := coalesce(corto, detalle);
  return next;
  corto := null;

  -- 62. Lo que entró a las cuentas por pagar de la nómina por otro lado. Se mira desde unos días ANTES de la primera nómina
  --     (los mismos en que se busca su cargo: Gusto cobra antes del día de pago, y un cargo suyo clasificado en la Bandeja
  --     sin pasar por la nómina cae antes de su primera corrida). Un asiento reversado y su reverso no cuentan: se anulan,
  --     caigan o no los dos dentro de lo que se mira (el devengo de horas de un mes y su reverso del día 1).
  select coalesce(array_agg(distinct x.c), '{}') into v_ctas
    from (select e.key as c from nomina_corridas k cross join lateral jsonb_each_text(k.pasivos) e where k.pasivos is not null) x;
  select min(least(k.fecha_asiento, k.dia_pago)) into v_ini from nomina_corridas k where k.asiento_id is not null;
  select least(v_ini, min(g.fecha)) into v_ini from nomina_pagos g where g.clase <> 'cuota';
  v_ini := v_ini - cfg.cargo_dias_antes;
  if v_ini is null then
    v_n := 0; v_txt := null;
  else
    select count(*), fn_nomina_lista(array_agg(format('%s: %s que la %s, en %s asiento(s) que no son de la nómina (%s)', q.cuenta,
                                                      fn_nomina_usd(abs(q.neto)), case when q.neto > 0 then 'suben' else 'bajan' end, q.n, q.cuales)
                                               order by q.cuenta))
      into v_n, v_txt
      from (select l.cuenta, -sum(l.monto) as neto, count(distinct a.id) as n,
                   left(string_agg(distinct a.numero, ', '), 200) as cuales
              from asiento_lineas l
              join asientos a on a.id = l.asiento_id
             where l.cuenta = any (v_ctas) and a.fecha_contable >= v_ini
               and a.reversa_a is null and not exists (select 1 from asientos r where r.reversa_a = a.id)
               and not exists (select 1 from nomina_corridas k where a.id in (k.asiento_id, k.reverso_id, k.burden_asiento_id, k.burden_reverso_id))
               and not exists (select 1 from nomina_pagos g
                                where a.id = g.asiento_id or a.reversa_a = g.asiento_id or a.id = g.traspaso_id or a.reversa_a = g.traspaso_id)
             group by l.cuenta having sum(l.monto) <> 0) q;
  end if;
  orden := 62; control := 'en las cuentas por pagar de la nómina, lo que entró por otro lado'; nivel := 'aviso'; ok := v_n = 0;
  detalle := case when v_ini is null then 'Todavía no hay ninguna nómina en el libro.'
                  when v_n = 0 then format('Desde el %s (unos días antes de la primera nómina, cuando Gusto empieza a cobrar), todo lo que se mueve '
                                           'en sus cuentas por pagar (%s) viene de sus corridas y de sus cargos casados.', fn_nomina_dia(v_ini),
                                           array_to_string(v_ctas, ', '))
                  else format('%s cuenta(s) con movimientos que no son de la nómina desde el %s: %s. Entró por otro lado (un asiento a mano, un '
                              'devengo de horas que sigue vivo, un cargo de Gusto —o el pago de una deducción— clasificado en la Bandeja sin '
                              'pasar por la nómina): míralo en el mayor de esa cuenta; el auxiliar de la nómina no lo explica. Si es un '
                              'movimiento del banco que paga lo de una nómina, des-cásalo en Movimientos y cásalo desde Nómina → Cargos de '
                              'Gusto: así la nómina sabe que está pagado.', v_n, fn_nomina_dia(v_ini), v_txt) end;
  corto := case when v_ini is not null and v_n > 0
                then format('%s cuenta(s) por pagar de la nómina tienen movimientos que no vienen de la nómina (un asiento a mano, un cargo '
                            'de Gusto clasificado en la Bandeja): míralo en Nómina.', v_n) end;
  if v_tapa and orden = any (c_dinero) then ok := false; detalle := c_sin; corto := c_sin; end if;
  corto := coalesce(corto, detalle);
  return next;
  corto := null;

  -- 65. El amarre con las declaraciones.
  select count(*), fn_nomina_lista(array_agg(q.t order by q.o, q.t)) into v_n, v_txt
    from (select 1 as o, a.detalle as t from fn_nomina_amarre(null) a where a.ok is false
          union all
          select 0, format('la nómina del %s trae %s de impuestos sin su renglón de las declaraciones (la retención, Social Security, Medicare, '
                           'FUTA, reempleo): están en el libro, pero el amarre no los puede contar. Dile su renglón a esa columna (o baja el '
                           'archivo con el detalle de impuestos), anúlala y vuelve a subirla', fn_nomina_dia(k.dia_pago),
                           fn_nomina_usd((k.declara->>'sin_renglon')::numeric))
            from nomina_corridas k
           where k.estado = 'posteada' and coalesce((k.declara->>'sin_renglon')::numeric, 0) <> 0
          union all
          select 2, format('falta teclear %s%s de %s (terminó el %s y tiene %s nómina(s))',
                           case a.forma when '941' then 'el 941' when '940' then 'el 940' else 'el RT-6' end,
                           coalesce(' del trimestre ' || a.trimestre, ''), a.anio, fn_nomina_dia(a.hasta), max(a.corridas))
            from fn_nomina_amarre(null) a
           where a.declarado is null and a.hasta + 31 < v_hoy
           group by a.forma, a.anio, a.trimestre, a.hasta) q;
  orden := 65; control := 'el 941, el 940 y el RT-6 amarran con lo posteado'; nivel := 'aviso'; ok := v_n = 0;
  detalle := case when v_n = 0 then 'Cada declaración tecleada amarra con lo posteado por día de pago, y no falta ninguna de un período ya vencido.'
                  else format('%s por mirar: %s', v_n, v_txt) end;
  corto := case when v_n > 0 then format('%s cosa(s) por mirar en el amarre con el 941, el 940 y el RT-6 (una que no amarra, una que falta '
                                         'teclear o impuestos sin su renglón).', v_n) end;
  if v_tapa and orden = any (c_dinero) then ok := false; detalle := c_sin; corto := c_sin; end if;
  corto := coalesce(corto, detalle);
  return next;
  corto := null;

  -- 70. Un lote de horas pasado a Gusto que ya no es el de hoy.
  select count(*), fn_nomina_lista(array_agg(q.t order by q.t)) into v_n, v_txt
    from (select format('el del %s al %s: %s', fn_nomina_dia(l.desde), fn_nomina_dia(l.hasta),
                        concat_ws(', ', case when x.cambiadas > 0 then format('%s reporte(s) suyos cambiaron o ya no están aprobados', x.cambiadas) end,
                                        case when x.nuevas > 0 then format('hay %s reporte(s) aprobados después (%s h) que no iban', x.nuevas, fn_nomina_h(x.nuevas_h)) end)) as t
            from nomina_lotes l
            cross join lateral (
              select (select count(*) from nomina_lote_horas lh left join horas h on h.id = lh.horas_id
                       where lh.lote_id = l.id and (h.id is null or h.aprobado_el is null or h.horas <> lh.horas or h.fecha <> lh.fecha
                                                    or h.usuario_id <> lh.usuario_id)) as cambiadas,
                     (select count(*) from horas h
                       where h.fecha between l.desde and l.hasta and h.aprobado_el is not null and h.horas > 0 and h.horas < 100000
                         and fn_nomina_por_horas(h.usuario_id)
                         and not exists (select 1 from nomina_lote_horas lh where lh.lote_id = l.id and lh.horas_id = h.id)) as nuevas,
                     (select coalesce(sum(h.horas), 0) from horas h
                       where h.fecha between l.desde and l.hasta and h.aprobado_el is not null and h.horas > 0 and h.horas < 100000
                         and fn_nomina_por_horas(h.usuario_id)
                         and not exists (select 1 from nomina_lote_horas lh where lh.lote_id = l.id and lh.horas_id = h.id)) as nuevas_h) x
           where l.vigente and l.hasta >= v_hoy - 120 and (x.cambiadas > 0 or x.nuevas > 0)) q;
  orden := 70; control := 'el lote de horas que se pasó a Gusto sigue siendo el de hoy'; nivel := 'aviso'; ok := v_n = 0;
  detalle := case when v_n = 0 then 'Los lotes de horas pasados a Gusto (últimos 120 días) siguen siendo las horas aprobadas de su período.'
                  else format('%s lote(s) ya no son las horas de hoy: %s. Si Gusto todavía no corrió esa nómina, arma el lote otra vez y pásaselo; '
                              'si ya la corrió, lo que cambió va de corrección en la siguiente.', v_n, v_txt) end;
  if v_tapa and orden = any (c_dinero) then ok := false; detalle := c_sin; corto := c_sin; end if;
  corto := coalesce(corto, detalle);
  return next;
  corto := null;

  -- 75. La bolsa del burden real.
  select coalesce(sum(l.monto), 0) into v_s from asiento_lineas l where l.cuenta = cfg.cuenta_bolsa;
  -- (13-nov, la revisión de la Fase 11b: un reparto de la bolsa VIVO que llevó parte a una obra en la que ya ninguna nómina
  -- posteada de ese mes pagó horas —se anuló su nómina después de repartir—. Mira lo de cada nómina: solo con el código)
  v_x := null;
  if v_vp then
    select fn_nomina_lista(array_agg(format('el de %s (asiento %s)', q.mes, q.numero) order by q.mes, q.numero), 300) into v_x
      from (select a.numero, substring(a.descripcion from 'al terminar ([0-9]{4}-[0-9]{2}) \(') as mes, a.id
              from asientos a
             where a.camino = 'mano' and a.reversa_a is null
               and a.descripcion like 'Reparto a las obras de lo que quedó en la bolsa del burden real al terminar % (%'
               and not exists (select 1 from asientos r where r.reversa_a = a.id)) q
     where exists (select 1 from asiento_lineas l
                    where l.asiento_id = q.id and l.cuenta = cfg.cuenta_burden_obra
                      and not exists (select 1 from nomina_reparto_horas rh
                                        join nomina_corridas k on k.id = rh.corrida_id
                                        join periodos p on p.periodo = q.mes
                                       where k.estado = 'posteada' and rh.vivo and rh.titular
                                         and rh.proyecto_id is not distinct from l.proyecto_id and rh.co is not distinct from l.co
                                         and k.fecha_asiento between p.desde and p.hasta));
  end if;
  orden := 75; control := 'la bolsa del burden real, repartida a las obras'; nivel := 'aviso'; ok := v_s = 0 and v_x is null;
  detalle := case when v_s = 0 and v_x is null then format('La bolsa del burden real (%s) no tiene nada sin repartir.', cfg.cuenta_bolsa)
                  when v_s = 0
                    then format('La bolsa del burden real (%s) está en cero, pero un reparto suyo ya no es el de las horas que la nómina '
                                'pagó: %s llevó parte a una obra en la que hoy ninguna nómina posteada de ese mes pagó horas (se anuló una '
                                'nómina después de repartir). Reversa ese reparto en el Libro y repártelo otra vez (Nómina → Ajustes: «lo '
                                'que queda en la bolsa del burden»).', cfg.cuenta_bolsa, v_x)
                  when v_s < 0
                    then format('La bolsa del burden real (%s) está AL REVÉS: %s. O se repartió a las obras más de lo que había (un mes '
                                'repartido dos veces: reversa en el Libro el reparto que sobra), o entró un ajuste a favor (la auditoría de '
                                'WC devolvió prima): ese se reparte igual al terminar su mes, y les baja el costo a las obras (Nómina → '
                                'Ajustes: «lo que queda en la bolsa del burden»).%s', cfg.cuenta_bolsa, fn_nomina_usd(v_s),
                                case when v_x is not null
                                     then format(' Además, %s llevó parte a una obra en la que hoy ninguna nómina posteada de ese mes pagó '
                                                 'horas: reversa ese reparto y repártelo otra vez.', v_x)
                                     else '' end)
                  else format('La bolsa del burden real (%s) tiene %s sin repartir a las obras. Lo que el patrón paga en cada nómina por la gente '
                              'de obra sale solo a sus obras; lo que queda es lo que entra por otro lado (la prima de WC que se amortiza cada mes, '
                              'su ajuste de auditoría). Al terminar cada mes se reparte a las obras, por las horas que la nómina pagó ese mes '
                              '(Nómina → Ajustes: «lo que queda en la bolsa del burden»): así el costo de cada obra lleva su parte. Si el CPA '
                              'prefiere no repartirlo, lo cierra él a la variación de burden al cierre del año.%s',
                              cfg.cuenta_bolsa, fn_nomina_usd(v_s),
                              case when v_x is not null
                                   then format(' Además, %s llevó parte a una obra en la que hoy ninguna nómina posteada de ese mes pagó '
                                               'horas (se anuló una nómina después de repartir): reversa ese reparto y repártelo otra vez.',
                                               v_x)
                                   else '' end) end;
  if v_tapa and orden = any (c_dinero) then ok := false; detalle := c_sin; corto := c_sin; end if;
  corto := coalesce(corto, detalle);
  return next;
  corto := null;

  -- 80. La cola del último mes terminado que tiene nómina.
  select max(p.periodo) into v_mes
    from periodos p
   where p.tipo = 'mes' and p.hasta < v_hoy
     and exists (select 1 from nomina_corridas k where k.estado = 'posteada' and k.fecha_asiento between p.desde and p.hasta);
  -- (13-nov, la verificación de la Fase 11b. La cola es lo que NINGUNA NÓMINA HABÍA PAGADO AL TERMINAR EL MES —el corte del
  -- devengo de c3: antes contaba lo sin pagar HOY, y dejaba de salir en cuanto lo pagaba la nómina del mes siguiente—. Y dice
  -- la verdad sobre el devengo: desde la Fase 11b c3 SÍ devenga un mes con nómina, por lo que ninguna nómina pagó. Devengado
  -- el mes, o ya cerrado, no queda nada que hacer: el aviso no se pone en rojo.)
  v_devn := null; v_cerr := false;
  if v_mes is not null then
    select a.numero into v_devn from asientos a
     where a.origen_tabla = 'horas_devengo' and a.origen_id = v_mes and a.camino not in ('reverso', 'reverso_automatico')
       and not exists (select 1 from asientos r where r.reversa_a = a.id and r.camino = 'reverso')
     order by a.numero desc limit 1;
    select coalesce(to_jsonb(p)->>'estado', 'abierto') <> 'abierto' into v_cerr from periodos p where p.periodo = v_mes;
  end if;
  -- (9-dic-2026, C-F7) ¿ESE MES LO DEVENGÓ EDGAR Y SU DEVENGO LO DESHIZO EL PUENTE? (un devengo alguna vez, ninguno vivo, y su
  -- papel en c3 «no_aplica»: lo mismo que mira el control «devengo» de c3). Entonces devengarlo otra vez no es «si quieres»:
  -- c3 lo pide en rojo y el mes no se cierra sin eso. Este aviso decía del mismo mes «si quieres… no es un error», y se
  -- contradecían. Quien no lee los papeles de los puentes (no es el dueño) ve el texto de siempre.
  v_devd := v_mes is not null and v_devn is null and not coalesce(v_cerr, false)
            and exists (select 1 from asientos a
                         where a.origen_tabla = 'horas_devengo' and a.origen_id = v_mes and a.camino not in ('reverso', 'reverso_automatico'))
            and exists (select 1 from puente_documentos d
                         where d.tabla = 'horas_devengo' and d.documento_id = v_mes and d.estado = 'no_aplica');
  if v_mes is not null and v_vp then
    select count(distinct q.usuario_id), coalesce(sum(q.horas), 0),
           format('%s h de %s persona(s)%s', fn_nomina_h(coalesce(sum(q.horas), 0)), count(distinct q.usuario_id),
                  case when sum(q.estandar) is null then ''
                       else format(', unos %s a su tarifa estándar', fn_nomina_usd(sum(q.estandar))) end
                  || case when count(*) filter (where q.estandar is null) > 0
                          then ' (parte, de quien no tiene tarifa estándar en Costos: esas no se pueden devengar)' else '' end),
           count(*) filter (where q.proyecto_id is not null and q.estandar is not null)
      into v_n, v_s, v_txt, v_dvb from fn_nomina_cola(v_mes) q;
  else
    v_n := 0; v_s := 0; v_txt := null;
  end if;
  -- (9-dic-2026, C-F7) «Hay que devengarlo otra vez» solo si en esa cola queda algo que el devengo llevaría: una hora con obra,
  -- de alguien con tarifa en Costos. Con el resto (horas sin obra, o de quien no tiene tarifa) c3 no pide nada y el mes se
  -- cierra: el aviso no puede decir «el mes no se cierra sin eso».
  v_devd := v_devd and coalesce(v_dvb, 0) > 0;
  orden := 80; control := 'lo trabajado en el mes y todavía no pagado por ninguna nómina'; nivel := 'aviso';
  ok := (v_s = 0 or v_devn is not null or coalesce(v_cerr, false)) and (v_vp or v_mes is null);
  detalle := case when v_mes is null then 'Todavía no hay un mes terminado con nómina.'
                  when not v_vp then c_sin
                  when v_s = 0 then format('En %s no quedó nada trabajado sin pagar al terminar el mes: todas sus horas aprobadas las había '
                                           'pagado una nómina.', v_mes)
                  when v_devn is not null
                    then format('En %s quedaron %s trabajadas y sin pagar al terminar el mes, y el mes está devengado (asiento %s): su costo '
                                'está en %s a tarifa estándar, y se deshace solo el día 1 del mes siguiente, cuando lo paga su nómina. No '
                                'hay nada que hacer.', v_mes, v_txt, v_devn, v_mes)
                  when coalesce(v_cerr, false)
                    then format('En %s quedaron %s trabajadas y sin pagar al terminar el mes, y %s se cerró sin devengarlas: su costo entra '
                                'con la nómina que las paga, en el mes siguiente. No es un error: es el desfase de siempre entre lo '
                                'trabajado y lo pagado; al cierre del año el CPA decide si lo ajusta.', v_mes, v_txt, v_mes)
                  when v_devd
                    then format('En %s quedaron %s trabajadas y sin pagar al terminar el mes, y el devengo que ese mes tenía se deshizo: '
                                'hay que devengarlo otra vez antes de cerrarlo (select fn_horas_devengar(%L);), y el mes no se cierra sin '
                                'eso. Es lo mismo que pide el control de los puentes («devengo»). Si al devengar la app pregunta por un '
                                'pago clasificado a mano en la Bandeja, contesta eso primero.', v_mes, v_txt, v_mes)
                  else format('En %s quedaron %s trabajadas y sin pagar al terminar el mes: sin devengo, su costo entra con la nómina que las '
                              'paga, en el mes siguiente. Si quieres ese costo en su mes, devéngalo antes de cerrarlo: select '
                              'fn_horas_devengar(%L); (lleva lo trabajado y todavía no pagado, a su tarifa estándar, y se deshace solo el día '
                              '1). No es un error: es el desfase de siempre entre lo trabajado y lo pagado; al cierre del año el CPA decide '
                              'si lo ajusta.', v_mes, v_txt, v_mes) end;
  corto := case when v_mes is not null and v_vp and v_s <> 0 and v_devd
                then format('En %s quedaron %s h trabajadas y sin pagar al terminar el mes, y su devengo se deshizo: devéngalo otra vez '
                            'antes de cerrarlo.', v_mes, fn_nomina_h(v_s))
                when v_mes is not null and v_vp and v_s <> 0 and v_devn is null and not coalesce(v_cerr, false)
                then format('En %s quedaron %s h trabajadas y sin pagar al terminar el mes, sin devengar: su costo entra con la nómina que '
                            'las pague.', v_mes, fn_nomina_h(v_s)) end;
  if v_tapa and orden = any (c_dinero) then ok := false; detalle := c_sin; corto := c_sin; end if;
  corto := coalesce(corto, detalle);
  return next;
  corto := null;

  -- 85. Lo que falta de configurar.
  select concat_ws(' ',
           case when fn_nomina_cuenta_sin_obra() is null and exists (select 1 from nomina_personas pe where pe.clase = 'campo')
                then 'Falta decir a qué cuenta van las horas sin obra de la gente de campo (una vez, en los ajustes de la nómina).' end,
           case when exists (select 1 from nomina_columnas nc where nc.cuenta is not null and fn_nomina_cuenta_mal(nc.cuenta, 'pasivo') is not null)
                then 'Una cuenta del mapeo de columnas ya no sirve: ' ||
                     (select string_agg(distinct fn_nomina_cuenta_mal(nc.cuenta, 'pasivo'), '; ') from nomina_columnas nc
                       where nc.cuenta is not null and fn_nomina_cuenta_mal(nc.cuenta, 'pasivo') is not null) || '.' end)
    into v_txt;
  orden := 85; control := 'la configuración de la nómina'; nivel := 'aviso'; ok := coalesce(v_txt, '') = '';
  detalle := case when coalesce(v_txt, '') = '' then 'Las cuentas de la nómina y las del mapeo de columnas sirven.' else v_txt end;
  if v_tapa and orden = any (c_dinero) then ok := false; detalle := c_sin; corto := c_sin; end if;
  corto := coalesce(corto, detalle);
  return next;
  corto := null;

  end if;   -- (los avisos)

  -- 90. Las protecciones de la capa (por nombre exacto).
  select count(*), string_agg(y.que, '; ') into v_n, v_txt
    from (select pr.proname || ' corre con permisos de más' as que
            from pg_catalog.pg_proc pr
           where pr.pronamespace = 'public'::regnamespace and pr.proname = any (c_fn) and pr.prosecdef
             and pr.proname not in ('fn_nomina_al_libro', 'fn_nomina_horas_con_pago')
          union all
          select 'el puente al libro ya no es un trigger con los permisos del dueño de la base'
            from pg_catalog.pg_proc pr
           where pr.pronamespace = 'public'::regnamespace and pr.proname = 'fn_nomina_al_libro'
             and (not pr.prosecdef or pr.prorettype <> 'trigger'::regtype)
          union all
          -- (la marca sin dinero que c10 y c12 leen sin el código —Fase 11b—: corre con los permisos del dueño de la base, y por
          -- eso su forma está fijada: sin argumentos, en SQL —no arma consultas—, con su search_path, y devuelve SOLO el reporte
          -- de horas, su corrida y su día de pago. Con otra forma ya no es la que se revisó: podría sacar dinero de una nómina
          -- sin el código.)
          select 'la marca de las horas con pago (la que se lee sin el código) ya no devuelve solo el reporte de horas, su corrida y su día de pago'
            from pg_catalog.pg_proc pr
           where pr.pronamespace = 'public'::regnamespace and pr.proname = 'fn_nomina_horas_con_pago'
             and (pr.pronargs <> 0 or not pr.proretset or pr.provolatile <> 's'
                  or pr.prolang <> (select l.oid from pg_catalog.pg_language l where l.lanname = 'sql')
                  or pr.proargnames is distinct from array['horas_id', 'corrida_id', 'dia_pago']::text[]
                  or pr.proallargtypes is distinct from array['bigint'::regtype, 'uuid'::regtype, 'date'::regtype]::oid[]
                  or not coalesce(pr.proconfig @> array['search_path=public, pg_temp'], false))
          union all
          select format('%s la puede ejecutar %s', pr.proname, g.r)
            from pg_catalog.pg_proc pr cross join (values ('anon'), ('service_role')) g(r)
           where pr.pronamespace = 'public'::regnamespace and pr.proname = any (c_fn) and has_function_privilege(g.r, pr.oid, 'execute')
          union all
          select pr.proname || ' la puede ejecutar la app'
            from pg_catalog.pg_proc pr
           where pr.pronamespace = 'public'::regnamespace
             and pr.proname in ('fn_nomina_precondiciones', 'fn_nomina_guarda', 'fn_nomina_al_libro', 'fn_nomina_pegado')
             and has_function_privilege('authenticated', pr.oid, 'execute')
          union all
          select t.t || case when c.oid is null then ' no existe' when not c.relrowsecurity then ' sin RLS' else ' sin su guarda' end
            from unnest(c_tablas) t(t)
            left join pg_catalog.pg_class c on c.oid = to_regclass('public.' || t.t)
           where c.oid is null or not c.relrowsecurity
              or not exists (select 1 from pg_catalog.pg_trigger tg
                              where tg.tgrelid = c.oid and tg.tgname = 'trg_' || t.t || '_guarda' and tg.tgenabled = 'O'
                                and tg.tgfoid = to_regproc('public.fn_nomina_guarda'))
          union all
          select t.t || ' la puede leer o escribir quien no debe'
            from unnest(c_tablas) t(t)
           where to_regclass('public.' || t.t) is not null
             and (has_table_privilege('anon', 'public.' || t.t, 'select, insert, update, delete')
                  or has_table_privilege('service_role', 'public.' || t.t, 'select, insert, update, delete'))
          union all
          select t.t || ' (lo que lleva dinero de una nómina) se lee sin el código del teléfono'
            from unnest(array['nomina_corridas', 'nomina_corrida_personas', 'nomina_lineas', 'nomina_reparto', 'nomina_reparto_horas',
                              'nomina_pagos', 'nomina_pago_partes']) t(t)
           where to_regclass('public.' || t.t) is not null
             and not exists (select 1 from pg_catalog.pg_policy pl
                              where pl.polrelid = to_regclass('public.' || t.t) and pl.polcmd = 'r'
                                and coalesce(pg_get_expr(pl.polqual, pl.polrelid), '') like '%aal2%'
                                and coalesce(pg_get_expr(pl.polqual, pl.polrelid), '') like '%es_dueno()%')
          union all
          select t.t || ' tiene una policy de más'
            from unnest(c_tablas) t(t)
           where to_regclass('public.' || t.t) is not null
             and exists (select 1 from pg_catalog.pg_policy pl
                          where pl.polrelid = to_regclass('public.' || t.t)
                            and coalesce(pg_get_expr(pl.polqual, pl.polrelid), pg_get_expr(pl.polwithcheck, pl.polrelid), '') not like '%es_dueno()%')
          union all
          select 'el puente de las corridas no está puesto o está apagado'
           where not exists (select 1 from pg_catalog.pg_trigger tg
                              where tg.tgrelid = to_regclass('public.nomina_corridas') and tg.tgname = 'trg_nomina_corridas_libro'
                                and tg.tgenabled = 'O' and tg.tgfoid = to_regproc('public.fn_nomina_al_libro'))
          union all
          select v.v || ' no lee con los permisos de quien la mira'
            from unnest(array['v_nomina_corridas', 'v_nomina_personas', 'v_nomina_cargos', 'v_nomina_amarre', 'v_nomina_lotes',
                              'v_nomina_control', 'v_nomina_papel']) v(v)
            join pg_catalog.pg_class c on c.oid = to_regclass('public.' || v.v)
           where not coalesce((select o.option_value::boolean from pg_options_to_table(c.reloptions) o where o.option_name = 'security_invoker'), false)
              or has_table_privilege('anon', c.oid, 'select') or has_table_privilege('service_role', c.oid, 'select')) y;
  orden := 90; control := 'las protecciones de la nómina'; nivel := 'cuadre'; ok := v_n = 0;
  detalle := case when v_n = 0 then 'Solo el dueño ve la nómina y lo que lleva su dinero pide su código; nada se escribe a mano; el equipo, la '
                                    'llave pública y la de servicio no ven nada; y al libro solo se entra por el puente de las corridas.'
                  else format('%s cosa(s) no están como deben: %s. Vuelve a pegar el archivo de la nómina.', v_n, left(v_txt, 1200)) end;
  if v_tapa and orden = any (c_dinero) then ok := false; detalle := c_sin; corto := c_sin; end if;
  corto := coalesce(corto, detalle);
  return next;
  corto := null;
end $$;
comment on function public.fn_nomina_control_filas(boolean) is 'c15: las filas del control de la nómina (las de fn_nomina_control: orden, control, nivel, ok, detalle, corto). Con p_solo_cuadres en verdadero, SOLO LOS CUADRES (10, 15, 20, 25 y 90: lo que detiene el cierre), sin calcular los 14 avisos: lo que pide la portada (c16) para decir si la nómina cuadra con el libro. Con falso (de fábrica), las 19: es lo que devuelve fn_nomina_control. Lo que mira el dinero de una nómina pide el código del teléfono (sin él lo dice y no se da por bueno). A quien no es el dueño, nada. (9-dic-2026, C-F7: el aviso 80, si el devengo que ese mes tenía se deshizo, dice que hay que devengarlo otra vez antes de cerrar, como lo pide c3.)';

-- ---------------------------------------------------------------------
-- 5 · EL SELLO de las huellas del libro, como al final de c3-puentes.sql
--     (las funciones de los puentes se vigilan desde ellas). Solo si algo
--     cambió: pegado otra vez, todo está ya como queda, y no se vuelve a
--     sellar (ni la hora del sello cambia).
-- ---------------------------------------------------------------------
do $$
begin
  if exists (select 1
               from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
               full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
                      on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    perform public.fn_libro_huellas_sellar('c3-puentes.sql (arreglo C-F7 del 9-dic-2026)');
  end if;
end $$;

-- ---------------------------------------------------------------------
-- 6 · LO QUE SE COMPRUEBA EN LA BASE. Si algo no sale como se espera,
--     para con MX000 y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
do $$
declare
  v_ya    text := coalesce(current_setting('mx_cf7.ya', true), '');
  v_todo  boolean;
  v_filas text[] := '{}';
  v_h     text;
  v_hue   text;
  v_lib   jsonb;
  v_pue   jsonb;
  v_n     int;
  v_txt   text;
  v_foto  text;
  r       record;
  v_plan  jsonb;
  v_mano  text := '';
  v_manod text := '';
  v_n2    int;
  v_txt2  text;
  v_rojo  boolean;
  v_queda text := '';
begin
  v_todo := (v_ya = 'c3,c10,c15');
  -- Las seis funciones y las dos marcas quedaron como las de hoy.
  for r in select * from (values
             ('fn_puente_devengo_corte(bigint[],date)', '715103599bfff9b2548a314b393559dc'),
             ('fn_puente_devengo_plan(text)',           'e0c56d7d4d59b8a182fd5f5be0950b94'),
             ('fn_puente_periodos_devengo()',           'a634e1b66a8cdac5d1e7bfcadc3fb63f'),
             ('fn_puentes_verificar()',                 'afcc9f8cf163e16f975bfcccc1232011'),
             ('fn_jornal_frenos(uuid,jsonb)',           '1afde30f65e46623a00dfeaf916caca0'),
             ('fn_nomina_control_filas(boolean)',       '2305c23c2f5bd849acaaf52e011ef061')) as t(fn, hoy)
  loop
    select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) into v_h
      from pg_proc p where p.oid = to_regprocedure('public.' || r.fn);
    if v_h is distinct from r.hoy then
      raise exception using errcode = 'MX000',
        message = format('El arreglo de los ayudantes (C-F7 y C-F8) NO se aplicó, no se tocó nada: la función %s no quedó como la de '
                         'hoy (su huella es %s). Pega el archivo entero, sin cambiarle nada, y ejecútalo de una vez.', r.fn, v_h);
    end if;
  end loop;
  if public.fn_puente_version() is distinct from 2026120901 or public.fn_jornal_version() is distinct from 2026120901 then
    raise exception using errcode = 'MX000',
      message = 'El arreglo de los ayudantes (C-F7 y C-F8) NO se aplicó, no se tocó nada: las marcas de los puentes y de Costo por '
                'obra no quedaron en 2026120901. Pega el archivo entero y ejecútalo de una vez.';
  end if;
  -- C-F7 · los puentes. Lo que hay hoy: cada mes abierto con horas que el devengo llevaría y un pago clasificado a mano que
  -- puede haberlas pagado ya (el plan del devengo de hoy, sin escribir nada).
  for r in select p.periodo from public.periodos p where p.tipo = 'mes' and p.estado = 'abierto' order by p.periodo loop
    v_plan := public.fn_puente_devengo_plan(r.periodo);
    if v_plan->>'codigo' = 'pago_a_mano' then
      -- (¿ese mes se devengó alguna vez? Entonces no es «si lo devengas»: el control ya lo pide, y el mes no se cierra así)
      if exists (select 1 from public.asientos a
                  where a.origen_tabla = 'horas_devengo' and a.origen_id = r.periodo
                    and a.camino not in ('reverso', 'reverso_automatico')) then
        v_manod := v_manod || case when v_manod = '' then '' else ' · ' end
                   || format('%s: %s', r.periodo, v_plan->'a_mano'->>'que');
      else
        v_mano := v_mano || case when v_mano = '' then '' else ' · ' end
                  || format('%s: %s', r.periodo, v_plan->'a_mano'->>'que');
      end if;
    end if;
  end loop;
  v_filas := v_filas || (case when v_ya ~ '(^|,)c3(,|$)'
                              then 'ok: los puentes ya estaban en la marca 2026120901'
                              else 'ok: los puentes pasaron a la marca 2026120901' end
                         || ': si el Zelle de un ayudante se clasificó a mano en la Bandeja (sin repartirlo por sus horas), devengar '
                         || 'ese mes ya no cuenta ese costo dos veces: frena, dice de quién es el pago y qué hacer');
  v_filas := v_filas || case when v_mano = '' and v_manod = ''
                             then 'ok: hoy ningún mes abierto está en ese caso (ningún pago a un ayudante clasificado a mano con horas '
                                  'suyas aprobadas de esa semana sin repartir)'
                             else left('ok: hoy están en ese caso: '
                                       || case when v_manod <> ''
                                               then v_manod || '. Ese mes ya se devengó: contesta ese pago (cómo, en la fila '
                                                    || 'siguiente); mientras, el mes no se cierra'
                                               else '' end
                                       || case when v_manod <> '' and v_mano <> '' then '. Y además: ' else '' end
                                       || case when v_mano <> ''
                                               then v_mano || '. De este no hay que hacer nada si no vas a devengar ese mes; si lo '
                                                    || 'devengas, la app te lo va a preguntar antes'
                                               else '' end, 1500) end;
  select jsonb_object_agg(p.control, jsonb_build_object('ok', p.ok, 'detalle', p.detalle)) into v_pue from public.fn_puentes_verificar() p;
  v_rojo := (v_pue->'devengo'->>'ok')::boolean is distinct from true;
  v_filas := v_filas || case when (v_pue->'devengo'->>'ok')::boolean is not distinct from true
                             then 'ok: el control «devengo» de los puentes está en verde'
                             when current_setting('mx_cf7.devengo_antes', true) = 'true'
                             then left('ok: el control «devengo» de los puentes pasó a rojo: es lo que este arreglo hace ver. Dice: '
                                       || coalesce(v_pue->'devengo'->'detalle'->'fallan'->>0, 'por qué en select * from fn_puentes_verificar();'), 1500)
                             else left('ok: el control «devengo» de los puentes ya estaba en rojo antes de este arreglo; ahora dice: '
                                       || coalesce(v_pue->'devengo'->'detalle'->'fallan'->>0, 'por qué en select * from fn_puentes_verificar();'), 1500)
                        end;
  -- C-F8 · Costo por obra. Quién queda con solo su nombre.
  select count(*), string_agg(coalesce(nullif(btrim(pf.nombre), ''), 'alguien sin nombre'), ', ' order by pf.nombre, j.usuario_id)
    into v_n, v_txt
    from public.jornal_personas j
    left join public.perfiles pf on pf.id = j.usuario_id
   where j.activa and j.alta = 'sola'
     and coalesce(substring(j.patron from '^\\m(.*)\\M$'), j.patron, '') !~ '[[:alnum:]][^[:alnum:]]+[[:alnum:]]';
  -- Y a quién daría de alta la app SOLA con un solo nombre en su próxima pasada: quien tiene horas recientes, no está todavía en
  -- Costo por obra → Personas y en la app se llama con UNA palabra (lo mismo que mira esa pasada: fn_jornal_cuadrilla). Desde
  -- ese momento sus pagos esperan el «Así es»: hay que decirlo aquí, aunque hoy Personas esté vacía.
  select count(*), string_agg(coalesce(nullif(btrim(c.nombre), ''), 'alguien sin nombre'), ', ' order by c.nombre, c.usuario_id)
    into v_n2, v_txt2
    from public.fn_jornal_cuadrilla() c
   where c.sola
     and coalesce(substring(c.patron from '^\\m(.*)\\M$'), c.patron, '') !~ '[[:alnum:]][^[:alnum:]]+[[:alnum:]]';
  v_filas := v_filas || (case when v_ya ~ '(^|,)c10(,|$)'
                              then 'ok: Costo por obra ya estaba en la marca 2026120901'
                              else 'ok: Costo por obra pasó a la marca 2026120901' end
                         || ': a quien la app dio de alta sola con un solo nombre, su pago se propone en la Bandeja y espera tu «Así '
                         || 'es»; ya no entra solo. '
                         || case when v_n = 0 and v_n2 = 0
                                 then 'Hoy nadie está así, ni lo va a estar cuando la app dé de alta a quien tiene horas'
                                 else left(case when v_n > 0
                                                then format('Hoy %s así %s persona(s): %s. ',
                                                            case when v_n = 1 then 'está' else 'están' end, v_n, v_txt)
                                                else '' end
                                           || case when v_n2 > 0
                                                   then format('%s %s un solo nombre en la app y todavía no %s en Costo por obra → '
                                                               'Personas: cuando la app %s dé de alta (lo hace sola, al ver sus horas), '
                                                               'sus Zelle van a esperar tu «Así es». ',
                                                               v_txt2, case when v_n2 = 1 then 'tiene' else 'tienen' end,
                                                               case when v_n2 = 1 then 'está' else 'están' end,
                                                               case when v_n2 = 1 then 'lo' else 'los' end)
                                                   else '' end
                                           || 'Para que sus pagos entren solos, pon su nombre y apellido en Costo por obra → Personas, '
                                           || 'como los escribe el banco', 1200) end);
  -- C-F7 · la nómina.
  v_filas := v_filas || (case when v_ya ~ '(^|,)c15(,|$)'
                              then 'ok: el aviso de la nómina sobre lo trabajado y sin pagar (el 80) ya decía lo mismo que los puentes'
                              else 'ok: el aviso de la nómina sobre lo trabajado y sin pagar (el 80) ya dice lo mismo que los puentes' end
                         || ': si el devengo de ese mes se deshizo, que hay que devengarlo otra vez antes de cerrarlo (antes decía «si '
                         || 'quieres»)');
  -- Las huellas, selladas con lo de hoy, y las protecciones en verde.
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
    full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
           on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo de los ayudantes (C-F7 y C-F8) NO se aplicó, no se tocó nada: las huellas del libro no quedaron '
                       'selladas (%s).', left(v_hue, 600));
  end if;
  select jsonb_object_agg(c.control, jsonb_build_object('ok', c.ok, 'detalle', c.detalle)) into v_lib from public.fn_verificar_cadena() c;
  if (v_lib->'triggers'->>'ok')::boolean is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo de los ayudantes (C-F7 y C-F8) NO se aplicó, no se tocó nada: las protecciones del libro no '
                       'quedaron en verde. Lo que dicen: %s', coalesce(left(v_lib->'triggers'->>'detalle', 600), 'no salió su fila'));
  end if;
  if (v_pue->'triggers'->>'ok')::boolean is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo de los ayudantes (C-F7 y C-F8) NO se aplicó, no se tocó nada: las protecciones de los puentes no '
                       'quedaron en verde. Lo que dicen: %s', coalesce(left(v_pue->'triggers'->>'detalle', 600), 'no salió su fila'));
  end if;
  v_filas := v_filas || format('ok: las huellas del libro, selladas con lo de hoy (%s), y las protecciones del libro y de los puentes en verde',
                               (select count(*) from public.fn_libro_huellas()));
  -- Nada de lo guardado cambió.
  select md5(concat_ws('|',
      (select count(*) || ':' || coalesce(max(a.cadena_pos), 0) from public.asientos a),
      (select count(*)::text from public.asiento_lineas),
      (select count(*) || ':' || coalesce(md5(string_agg(format('%s|%s|%s|%s', h.id, h.horas, h.proyecto_id, h.aprobado_el), ',' order by h.id)), '')
         from public.horas h),
      (select count(*) || ':' || coalesce(md5(string_agg(format('%s|%s|%s', m.id, m.estado, m.asiento_id), ',' order by m.id)), '')
         from public.movimientos_banco m),
      (select count(*) || ':' || coalesce(md5(string_agg(md5(j::text), ',' order by j.usuario_id)), '') from public.jornal_personas j),
      (select count(*) || ':' || coalesce(md5(string_agg(md5(g::text), ',' order by g.movimiento_id)), '') from public.jornal_pagos g),
      (select count(*) || ':' || coalesce(md5(string_agg(format('%s|%s|%s', x.id, x.estado, x.asiento_id), ',' order by x.id)), '')
         from public.jornal_repartos x),
      (select count(*) || ':' || coalesce(md5(string_agg(format('%s|%s|%s|%s|%s|%s', d.tabla, d.documento_id, d.estado, d.codigo,
                                                                d.asiento_id, d.firma), ',' order by d.tabla, d.documento_id)), '')
         from public.puente_documentos d),
      (select count(*) || ':' || coalesce(md5(string_agg(format('%s|%s', k.id, k.estado), ',' order by k.id)), '')
         from public.nomina_corridas k),
      (select string_agg(format('%s:%s', p.periodo, p.estado), ',' order by p.periodo) from public.periodos p)))
    into v_foto;
  if v_foto is distinct from current_setting('mx_cf7.foto', true) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo de los ayudantes (C-F7 y C-F8) NO se aplicó, no se tocó nada: algo de lo guardado cambió mientras se pegaba '
                '(alguien estaba usando la app). Vuelve a pegarlo en un rato, con la app cerrada.';
  end if;
  v_filas := v_filas || 'ok: nada de lo guardado cambió: los asientos, las horas, los pagos del banco, las personas, los repartos y las '
                        'nóminas siguen como estaban'::text;
  -- Lo que queda en manos de Edgar va ANTES que «ya estaba todo puesto»: pegado otra vez, sigue quedando.
  if v_manod <> '' then
    v_queda := 'contesta el pago clasificado a mano del mes ya devengado (lo dicen la segunda y la tercera fila): ese mes no se '
               'cierra hasta entonces';
  elsif v_rojo then
    v_queda := 'el control «devengo» de los puentes está en rojo (lo dice la tercera fila): mira qué pide';
  end if;
  if v_n + v_n2 > 0 then
    v_queda := v_queda || case when v_queda = '' then '' else '. Y, sin prisa: ' end
               || 'a quien la fila de Costo por obra nombra, ponle nombre y apellido en Costo por obra → Personas; mientras, sus '
               || 'pagos esperan tu «Así es» en la Bandeja';
  end if;
  v_filas := v_filas || case when v_queda <> ''
                             then case when v_todo then 'ok: listo, ya estaba todo puesto. ' else 'ok: listo. ' end
                                  || 'No hay que pegar nada más. Lo que queda es tuyo: ' || v_queda
                             when v_todo then 'ok: listo, ya estaba todo puesto. No hay que hacer nada más'
                             else 'ok: listo. No hay que hacer nada más (ni «Casar otra vez», ni volver a pegar otro archivo)' end;
  perform set_config('mx_cf7.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_cf7.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
