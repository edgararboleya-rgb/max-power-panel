-- =====================================================================
-- Arreglo del 14-dic-2026 (C-F30): UN CARGO DE MILES NO VA A UNA OBRA
-- CHICA, Y UN PAGO SE PUEDE REPARTIR ENTRE OBRAS. Para la base que ya tiene
-- pegado el arreglo de «aplicar a los que esperan» (la Bandeja de la marca
-- 2026121402: docs/conta/arreglos/2026-12-14-aplicar-esperan.sql). Se pega
-- ENTERO en el SQL Editor y se ejecuta (Run) de una vez. Pegarlo dos veces
-- no cambia nada (la segunda dice «ya tenía»).
--
-- POR QUÉ. La Bandeja propone la obra donde estuvo la cuadrilla ese día (o
-- la de la visita, o la que dijo la IA de antes) sin mirar el tamaño del
-- cargo: un pago con la tarjeta de varios miles al proveedor de material
-- salía propuesto para una obra de unos cientos, y con un «Así es» quedaba
-- todo en ella. Y un pago que cubre material de varias obras no se podía
-- repartir: había que ponerlo entero en una.
--
-- QUÉ HACE: lo mismo que deja la c17-bandeja.sql de hoy, sin volver a
-- pegarla entera.
--   · EL TOPE: antes de proponer la obra de un cargo, la Bandeja mira la
--     ficha de esa obra. Si el cargo es más que todo su contrato, o con él
--     lo gastado en ella pasaría del contrato (sin contrato en la ficha, si
--     es material: más que su presupuesto de material, o el material
--     pasaría del doble), NO la propone: lo dice en llano y, en una compra,
--     te ofrece las salidas. Una obra sin contrato ni presupuesto en su
--     ficha se propone como siempre. El pago a un subcontratista solo se
--     compara con el contrato, y nunca se ofrece mandarlo a la bodega ni
--     repartirlo; en una obra por tiempo y material (de servicio, o marcada
--     así en el WIP) solo cuenta un cargo de más que todo su contrato.
--   · «REPARTIR ENTRE OBRAS»: en un cargo de algo que va a obras, cada obra
--     con su parte (de dos a doce). Mientras escribes, la app te dice
--     cuánto falta; las partes tienen que sumar el cargo al centavo. Queda
--     UN asiento, con una línea por obra, y se deshace entero.
--   · «MATERIAL EN BODEGA»: si esa cuenta está en tu plan, el cargo puede ir
--     a la bodega, sin obra (no entra solo nunca; te lo pregunto cada vez).
--   · Y si ese proveedor tiene recibos subidos a su cuenta sin pagar, la
--     Bandeja te avisa de que ese cargo puede ser el pago de su cuenta (si
--     lo pones como gasto, ese material quedaría dos veces en el libro).
--   · (Rehecho el mismo día, sin pegarse todavía, con el arreglo de la obra
--     de ese día.) Al leer la Bandeja, la compra de un grupo sin
--     recomendación, o con solo un aviso, mira si cabe en la obra de ese día
--     y también si se le puede proponer: si no se le puede poner a ninguna,
--     el grupo te pide la obra para todos.
--
-- LO QUE NO TOCA: el libro (al pegarlo no se registra nada), ningún
-- movimiento del banco, lo que recuerdas, lo ya contestado, las propuestas
-- de la IA de antes, ninguna tabla ni permiso, ni la puerta del banco (ya
-- sabía registrar un cargo en varias líneas, cada una con su obra). Cambia
-- doce funciones de la Bandeja, añade cuatro que solo leen (el tope de cada
-- obra, lo que cabe, a qué proveedor se le debe y las salidas) y la marca
-- pasa a 2026121403. NADA SE REGISTRA HASTA QUE TOQUES «ASÍ ES».
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera; si no, para con
-- MX000, no toca nada y dice qué pegar antes. AL FINAL dice, sin registrar
-- nada, cuántas obras en marcha tienen con qué compararlo, si «Material en
-- bodega» está en tu plan y cuántos cargos que esperan tienen la opción de
-- pagar la cuenta de un proveedor, y enseña filas «ok:»; si algo no sale
-- como se espera, para con MX000 y no queda nada hecho.
--
-- DESPUÉS: publicar la app (js/conta.js y css/conta.css: el aviso del cargo
-- que no cabe, «Repartir entre obras» y «Material en bodega»). Hasta
-- entonces la Bandeja ya no propone la obra que no cabe, pero los botones
-- nuevos no se ven. No hay que desplegar ninguna función ni tocar «Casar
-- otra vez».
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
  v_fal int := 0;
  -- función (con sus argumentos), su huella en la Bandeja de la marca 2026121402 (la del arreglo de «aplicar a los que esperan»;
  -- vacía: no existía) y la de hoy
  c_esperado constant text[][] := array[
    array['fn_bandeja_version()', 'b1901aface983a580e771ac53afdb9e2', '8d2ca49752df71f6ae8e185c07e0f901'],
    array['fn_bandeja_cat()', '794c2b7da97fac6f19524f5cb034b249', 'bddd1c07d498deda17877e80159dc4ab'],
    array['fn_bandeja_cuenta_llana(text)', 'fc09d7c6c39119319a6e5b20708aaa3b', 'd2e5db8978f46b8ee6b40a8f083beae6'],
    array['fn_bandeja_obra_topes(text[])', '', '2a308cc95c9e7c5dd161601c741a3ade'],
    array['fn_bandeja_obra_cabe(text,numeric,text,jsonb)', '', '530ec5cc3144fc6d19532688e5d8c4bc'],
    array['fn_bandeja_cuenta_prov(jsonb)', '', '2f95de9e7c1fd271bc26adf50d714cdf'],
    array['fn_bandeja_grande(uuid)', '', '5ae1ea563b6bab834a55e27697408d05'],
    array['fn_bandeja_validar(uuid,text,jsonb)', '4bf340609c1340a3baf79c863652df77', '32c06365512fe95324ddbb604a7c52d9'],
    array['fn_bandeja_recordar(uuid,text,jsonb,boolean,text)', '2bdde57b209be7c414ccee8ff202c0a0', 'a573b42b110a8a0f2035cd36fb853933'],
    array['fn_bandeja_puerta(uuid,text,jsonb,text)', '9a1a76eea4d1f128af30c47448a83eb7', 'e98a687d3e807a8c309495bdbd552791'],
    array['fn_bandeja_hacer(uuid,text,jsonb,jsonb)', 'a9ecc2ae84a12f98779028ee73b0c0e7', 'ee51866c1c862cc4897c8908122a3043'],
    array['fn_bandeja_recomendar(uuid,jsonb)', 'd1f2083150e11312df610ec39a1e2790', '106c692adc84873cd478852fb66096cf'],
    array['fn_bandeja_grupo(text,text,jsonb,jsonb)', '0939095c4e8be9dbfc9d9dfa0f0f56e1', 'e37619e9474dd76282c29b0e0de581ed'],
    array['fn_bandeja_dimelo_contexto(uuid,uuid,text)', '86f05d08ebef7d4b647ed28228496005', 'd099dd5f7800953fb8ea14fb77135f9d'],
    array['fn_bandeja_leer(jsonb)', '255e19d872269abb95bab156f0b66aae', 'ae4932bd800fc521968d20b6f8c60114'],
    array['fn_bandeja_control()', '738dfeb781d17cd337373f68387dbfc5', 'a48f7f10054b4b891f2dccc8c1130070']];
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
  if v_ver is distinct from 2026121402 and v_ver is distinct from 2026121403 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic («el tope de la obra y repartir entre obras») NO se aplicó, no se tocó nada: es para la '
                       'Bandeja de la marca 2026121402, y esta base tiene la de la %s. %s', v_ver,
                       case when v_ver > 2026121403 then 'Esa Bandeja ya trae este arreglo: no hace falta pegarlo.'
                            when v_ver < 2026121402
                            then 'Falta pegar antes el arreglo de «aplicar a los que esperan» (docs/conta/arreglos/2026-12-14-aplicar-esperan.sql), '
                                 'y antes el de la obra de ese día (2026-12-14-obra-del-dia.sql) si falta. Este va después.'
                            else 'Avisa antes de seguir.' end);
  end if;
  -- (lo que las funciones de hoy llaman, y las columnas que leen)
  foreach v_x in array array['fn_banco_clasificar', 'fn_banco_casar', 'fn_banco_cobrar', 'fn_banco_transferencia', 'fn_bandeja_categorias',
                             'fn_bandeja_cobro_de', 'fn_bandeja_contraparte', 'fn_bandeja_cuentas_propias', 'fn_bandeja_dia', 'fn_bandeja_elige',
                             'fn_bandeja_ensayo', 'fn_bandeja_exigir_dueno', 'fn_bandeja_facturas', 'fn_bandeja_freno_c8', 'fn_bandeja_freno_llano',
                             'fn_bandeja_grupo_rec', 'fn_bandeja_llano', 'fn_bandeja_memoria_vale', 'fn_bandeja_monto_escrito', 'fn_bandeja_num',
                             'fn_bandeja_obra_del_dia', 'fn_bandeja_obra_dia_hist', 'fn_bandeja_obra_dia_mes', 'fn_bandeja_obra_dia_no',
                             'fn_bandeja_opcion_cero', 'fn_bandeja_opcion_huella', 'fn_bandeja_opcion_pide', 'fn_bandeja_opcion_texto',
                             'fn_bandeja_prestamista', 'fn_bandeja_prestamista_quiza', 'fn_bandeja_proyectos', 'fn_bandeja_puertas',
                             'fn_bandeja_quien', 'fn_bandeja_recibos', 'fn_bandeja_sin_datos_jsonb', 'fn_bandeja_sugerida', 'fn_bandeja_tarifa',
                             'fn_bandeja_tarifa_aprender', 'fn_bandeja_usd', 'fn_contador_cfg', 'fn_contador_clasificar', 'fn_contador_exigir',
                             'fn_contador_sin_datos_norm', 'fn_contador_tope', 'fn_jornal_pago', 'fn_desde_editor', 'es_dueno'] loop
    if not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = v_x) then
      v_f := v_f || case when v_f = '' then '' else ', ' end || v_x;
    end if;
  end loop;
  select v_f || case when v_f <> '' and count(*) > 0 then ', ' else '' end || coalesce(string_agg(x.t || '.' || x.c, ', '), '') into v_f
    from (values ('asiento_lineas', 'proyecto_id'), ('asiento_lineas', 'cuenta'), ('asiento_lineas', 'monto'), ('cuentas', 'regla_obra'),
                 ('cuentas', 'imputable'), ('cuentas', 'tipo'), ('proyectos', 'estado'), ('proyectos', 'nombre'), ('proveedores', 'nombre'),
                 ('movimientos_banco', 'propuesta'), ('bandeja_hechos', 'tanda'), ('bandeja_memoria', 'solo_desde')) as x(t, c)
   where not exists (select 1 from information_schema.columns k where k.table_schema = 'public' and k.table_name = x.t and k.column_name = x.c);
  -- (la ficha de cada obra: si está en esta base, con su contrato y su presupuesto de material)
  if to_regclass('public.finanzas_proyecto') is not null then
    select v_f || case when v_f <> '' and count(*) > 0 then ', ' else '' end || coalesce(string_agg('finanzas_proyecto.' || x.c, ', '), '') into v_f
      from (values ('proyecto_id'), ('contrato'), ('presupuesto_materiales')) as x(c)
     where not exists (select 1 from information_schema.columns k where k.table_schema = 'public' and k.table_name = 'finanzas_proyecto'
                          and k.column_name = x.c);
  end if;
  if v_f <> '' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic NO se aplicó, no se tocó nada: a esta base le falta algo de lo que da por hecho (%s). '
                       'Falta pegar antes el lote del 9-dic y los arreglos del 14-dic de la obra de ese día y de «aplicar a los que '
                       'esperan»; si ya están pegados, avisa.', v_f);
  end if;
  -- (las huellas de lo que este arreglo cambia: sin espacios ni saltos de línea, para que no dependan de cómo se pegó)
  for v_i in 1 .. array_length(c_esperado, 1) loop
    select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) into v_h
      from pg_proc p where p.oid = to_regprocedure('public.' || c_esperado[v_i][1]);
    if v_h is null and c_esperado[v_i][2] = '' then
      v_fal := v_fal + 1;
    elsif v_h is null then
      v_mal := v_mal || format('%s%s no está', case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1]);
    elsif v_h = c_esperado[v_i][3] then
      v_nue := v_nue + 1;
    elsif v_h = c_esperado[v_i][2] then
      v_vie := v_vie + 1;
    else
      v_mal := v_mal || format('%s%s no es la de la marca 2026121402 ni la de hoy (su huella es %s)',
                               case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1], v_h);
    end if;
  end loop;
  if v_mal <> '' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic NO se aplicó, no se tocó nada: %s. Alguien las cambió, y este arreglo las pisaría. Avisa '
                       'antes de seguir; si el cambio es bueno, se pega la c17-bandeja.sql de hoy, entera.', v_mal);
  end if;
  -- (la marca dice lo mismo que las funciones de la Bandeja; y no quedó a medias)
  if (v_ver = 2026121403 and (v_vie > 0 or v_fal > 0)) or (v_ver = 2026121402 and v_nue > 0) then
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
  perform set_config('mx_to.ya', case when v_ver = 2026121403 then 'ya' else 'antes' end, true);
  -- la foto de lo guardado, para comprobar al final que nada cambió; y los cuadres de antes
  -- (la consulta de la foto se guarda para repetirla igual al final)
  perform set_config('mx_to.foto_sql', $q$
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
  execute current_setting('mx_to.foto_sql') into v_x;
  perform set_config('mx_to.foto', v_x, true);
  perform set_config('mx_to.cuadres',
    (select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok), true);
end $$;

-- ---------------------------------------------------------------------
-- 2 · LA BANDEJA NUEVA: lo de la c17-bandeja.sql de hoy, tal cual: la
--     marca; el catálogo y los nombres llanos («Material en bodega», si
--     está en el plan); las cuatro nuevas, que solo leen (lo que cabe en
--     cada obra, el tope, a qué proveedor se le debe, las salidas); la
--     validación, la puerta y lo que registra (las partes de cada obra y la
--     bodega); lo que se recuerda (la bodega nunca entra sola); la
--     recomendación, el grupo, la lectura y el contexto del «Dímelo» (el
--     tope); y el control (lo repartido y la bodega son decisiones de una
--     vez).
-- ---------------------------------------------------------------------
create or replace function public.fn_bandeja_version() returns bigint
language sql immutable
set search_path = public, pg_temp
as $$ select 2026121403::bigint $$;
revoke execute on function public.fn_bandeja_version() from public, anon, service_role;
grant  execute on function public.fn_bandeja_version() to authenticated;
comment on function public.fn_bandeja_version() is 'c17: la marca de la versión pegada de c17-bandeja.sql.';

create or replace function public.fn_bandeja_cat()
returns table (orden int, grupo text, grupo_nombre text, lado text, clave text, nombre text, accion text, cuenta text, extra jsonb)
language sql immutable
set search_path = public, pg_temp
as $$
  select * from (values
    (101, 'costo',    'Costo de obra',     'gasto',   'material',      'Material',                              'gasto',        '5100', null::jsonb),
    (102, 'costo',    'Costo de obra',     'gasto',   'subcontratos',  'Subcontratos',                          'contratista',  '5200', null),
    (103, 'costo',    'Costo de obra',     'gasto',   'cuadrilla',     'Cuadrilla (mano de obra)',              'cuadrilla',    null,   null),
    (104, 'costo',    'Costo de obra',     'gasto',   'permisos',      'Permisos e inspecciones',               'gasto',        '5400', null),
    (105, 'costo',    'Costo de obra',     'gasto',   'equipo',        'Equipo y renta',                        'gasto',        '5300', null),
    (106, 'costo',    'Costo de obra',     'gasto',   'consumibles',   'Consumibles',                           'gasto',        '5500', null),
    (107, 'costo',    'Costo de obra',     'gasto',   'flete',         'Flete',                                 'gasto',        '5600', null),
    -- (14-dic, C-F30) lo que se compra sin obra todavía (para varias, o para tenerlo): un activo, no un gasto del mes
    (108, 'costo',    'Costo de obra',     'gasto',   'bodega',        'Material en bodega',                    'gasto',        '1300', null),
    (201, 'general',  'Gastos generales',  'gasto',   'camioneta',     'Camioneta y gasolina',                  'gasto',        '6300', null),
    (202, 'general',  'Gastos generales',  'gasto',   'peajes',        'Peajes',                                'gasto',        '6300', null),
    (203, 'general',  'Gastos generales',  'gasto',   'seguros',       'Seguros',                               'gasto',        '6200', null),
    (204, 'general',  'Gastos generales',  'gasto',   'telefono',      'Teléfono e internet',                   'gasto',        '6120', null),
    (205, 'general',  'Gastos generales',  'gasto',   'oficina',       'Oficina y software',                    'gasto',        '6500', null),
    (206, 'general',  'Gastos generales',  'gasto',   'comidas',       'Comidas',                               'gasto',        '6350', null),
    (207, 'general',  'Gastos generales',  'gasto',   'publicidad',    'Publicidad',                            'gasto',        '6700', null),
    (208, 'general',  'Gastos generales',  'gasto',   'profesionales', 'Profesionales (contador, abogado)',     'gasto',        '6600', null),
    (209, 'general',  'Gastos generales',  'gasto',   'herramienta',   'Herramienta menor y uniformes',         'gasto',        '6400', null),
    (210, 'general',  'Gastos generales',  'gasto',   'renta',         'Renta del local',                       'gasto',        '6100', null),
    (211, 'general',  'Gastos generales',  'gasto',   'servicios',     'Luz, agua y servicios',                 'gasto',        '6110', null),
    (212, 'general',  'Gastos generales',  'gasto',   'licencias',     'Licencias y cuotas',                    'gasto',        '6800', null),
    (213, 'general',  'Gastos generales',  'gasto',   'viajes',        'Viajes y alojamiento',                  'gasto',        '6360', null),
    (214, 'general',  'Gastos generales',  'gasto',   'banco',         'Cargos del banco y de la tarjeta',      'gasto',        '6130', null),
    (215, 'general',  'Gastos generales',  'gasto',   'impuestos',     'Impuestos y tasas de la empresa',       'gasto',        '9000', null),
    (301, 'otros',    'Otros gastos',      'gasto',   'intereses',     'Intereses',                             'gasto',        '7100', null),
    (302, 'otros',    'Otros gastos',      'gasto',   'multas',        'Multas y recargos',                     'gasto',        '7920', null),
    (303, 'otros',    'Otros gastos',      'gasto',   'donaciones',    'Donaciones',                            'gasto',        '7910', null),
    (304, 'otros',    'Otros gastos',      'gasto',   'otros_gastos',  'Otro gasto',                            'gasto',        '7900', null),
    (401, 'personal', 'Personal',          'gasto',   'retiro',        'Es mío, no de la empresa (retiro del accionista)', 'personal', '3200', null),
    (501, 'cobro',    'Cobro de obra',     'ingreso', 'factura',       'El pago de una factura',                'cobro',        null,   null),
    (502, 'cobro',    'Cobro de obra',     'ingreso', 'anticipo',      'Un anticipo de una obra (sin factura todavía)', 'anticipo', null, null),
    (601, 'ingresos', 'Otros ingresos',    'ingreso', 'otro_ingreso',  'Otro ingreso (una recompensa, un premio)', 'otro_ingreso', '4900', null),
    (602, 'ingresos', 'Otros ingresos',    'ingreso', 'intereses_banco', 'Intereses que paga el banco',         'otro_ingreso', '4910', null),
    (603, 'ingresos', 'Otros ingresos',    'ingreso', 'devolucion',    'La devolución de una compra',           'gasto',        null,   '{"devolucion": true}'),
    (604, 'ingresos', 'Otros ingresos',    'ingreso', 'devolucion_mia', 'La devolución de algo mío (un cargo personal)', 'personal', '3200', '{"devolucion": true}'),
    (701, 'prestamo', 'Préstamo o aporte', 'ingreso', 'prestamo',      'Dinero de un préstamo',                 'prestamo',     '2540', null),
    (702, 'prestamo', 'Préstamo o aporte', 'ingreso', 'mio_prestado',  'Dinero mío que le presto a la empresa', 'aporte',       '2900', '{"tipo": "prestamo_accionista"}'),
    (703, 'prestamo', 'Préstamo o aporte', 'ingreso', 'mio_aportado',  'Dinero mío que aporto a la empresa',    'aporte',       '3100', '{"tipo": "aportacion"}'),
    (801, 'cuentas',  'Entre tus cuentas', 'ambos',   'traspaso',      'Un traspaso entre mis cuentas o el pago de mi tarjeta', 'traspaso', null, null)) as t(orden, grupo, grupo_nombre, lado, clave, nombre, accion, cuenta, extra)
$$;
revoke execute on function public.fn_bandeja_cat() from public, anon, service_role;
grant  execute on function public.fn_bandeja_cat() to authenticated;
comment on function public.fn_bandeja_cat() is 'c17: el catálogo de categorías de la Bandeja, fila a fila (grupo, categoría, acción de la lista cerrada, cuenta de fábrica).';

create or replace function public.fn_bandeja_cuenta_llana(p_cuenta text) returns text
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  v text;
begin
  v := case p_cuenta
         when '5100' then 'Material'
         when '5200' then 'Subcontratos'
         when '5400' then 'Permisos e inspecciones'
         when '5300' then 'Equipo y renta'
         when '5500' then 'Consumibles'
         when '5600' then 'Flete'
         when '1300' then 'Material en bodega'
         when '6300' then 'Camioneta y gasolina'
         when '6200' then 'Seguros'
         when '6120' then 'Teléfono e internet'
         when '6500' then 'Oficina y software'
         when '6350' then 'Comidas'
         when '6700' then 'Publicidad'
         when '6600' then 'Profesionales (contador, abogado)'
         when '6400' then 'Herramienta menor y uniformes'
         when '6100' then 'Renta del local'
         when '6110' then 'Luz, agua y servicios'
         when '6800' then 'Licencias y cuotas'
         when '6360' then 'Viajes y alojamiento'
         when '6130' then 'Cargos del banco y de la tarjeta'
         when '9000' then 'Impuestos y tasas de la empresa'
         when '7100' then 'Intereses'
         when '7920' then 'Multas y recargos'
         when '7910' then 'Donaciones'
         when '7900' then 'Otro gasto'
         when '3200' then 'Es mío, no de la empresa (retiro del accionista)'
         when '4900' then 'Otro ingreso (una recompensa, un premio)'
         when '4910' then 'Intereses que paga el banco'
       end;
  if v is null then
    select k.nombre into v from cuentas k where k.codigo = p_cuenta;
  end if;
  return coalesce(v, p_cuenta);
end $$;
revoke execute on function public.fn_bandeja_cuenta_llana(text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_cuenta_llana(text) to authenticated;
comment on function public.fn_bandeja_cuenta_llana(text) is 'c17: el nombre llano de una cuenta (el de su categoría de la Bandeja, o el de la cuenta).';

create or replace function public.fn_bandeja_obra_topes(p_ids text[]) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  r jsonb;
begin
  if coalesce(cardinality(p_ids), 0) = 0 then
    return '{}'::jsonb;
  end if;
  -- (lo gastado: las líneas de costo con esa obra, por su índice de obra; el contrato y el presupuesto, de la ficha de la app,
  -- si está en esta base)
  with o as (select p.id, p.nombre from proyectos p where p.id = any (p_ids)),
       g as (select l.proyecto_id, sum(l.monto) as costo, sum(l.monto) filter (where l.cuenta like '51%') as material
               from asiento_lineas l
               join cuentas k on k.codigo = l.cuenta and k.tipo = 'costo'
              where l.proyecto_id = any (p_ids)
              group by l.proyecto_id)
  select coalesce(jsonb_object_agg(o.id, jsonb_build_object('nombre', o.nombre, 'gastado', round(coalesce(g.costo, 0), 2),
                                                            'gastado_material', round(coalesce(g.material, 0), 2))), '{}'::jsonb)
    into r
    from o left join g on g.proyecto_id = o.id;
  if to_regclass('public.finanzas_proyecto') is not null then
    select r || coalesce(jsonb_object_agg(f.proyecto_id, (r->f.proyecto_id) || jsonb_strip_nulls(jsonb_build_object(
                  'contrato', case when f.contrato > 0 then round(f.contrato, 2) end,
                  'material', case when f.presupuesto_materiales > 0 then round(f.presupuesto_materiales, 2) end))), '{}'::jsonb)
      into r
      from finanzas_proyecto f
     where f.proyecto_id = any (p_ids) and r ? f.proyecto_id;
  end if;
  -- (C-F30, revisión) LA OBRA POR TIEMPO Y MATERIAL, como la ve el WIP de c12: la que su marca dice «tm», o la de servicio sin la
  -- marca «contrato» (sin c12 en esta base, solo la de servicio). Su contrato es una estimación
  if to_regclass('public.wip_obras') is not null then
    select r || coalesce(jsonb_object_agg(p.id, (r->p.id) || jsonb_build_object('tm', true)), '{}'::jsonb)
      into r
      from proyectos p
      left join wip_obras o on o.proyecto_id = p.id
     where p.id = any (p_ids) and r ? p.id
       and coalesce(o.modo = 'tm', lower(btrim(coalesce(p.tipo, ''))) = 'servicio');
  else
    select r || coalesce(jsonb_object_agg(p.id, (r->p.id) || jsonb_build_object('tm', true)), '{}'::jsonb)
      into r
      from proyectos p
     where p.id = any (p_ids) and r ? p.id and lower(btrim(coalesce(p.tipo, ''))) = 'servicio';
  end if;
  return r;
end $$;
revoke execute on function public.fn_bandeja_obra_topes(text[]) from public, anon, service_role;
grant  execute on function public.fn_bandeja_obra_topes(text[]) to authenticated;
comment on function public.fn_bandeja_obra_topes(text[]) is 'c17: lo que cada obra puede llevar, para el tope de sensatez de la obra propuesta (C-F30): {obra: {nombre, contrato (el de su ficha), material (su presupuesto de material), gastado (sus líneas de costo en el libro), gastado_material (51xx), tm (por tiempo y material: de servicio o marcada «tm» en el WIP; su contrato es una estimación)}}. Solo lee.';

create or replace function public.fn_bandeja_obra_cabe(p_proyecto text, p_monto numeric, p_cuenta text default null, p_topes jsonb default null)
returns text
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  t    jsonb;
  v_m  numeric := abs(coalesce(p_monto, 0));
  v_c  numeric;
  v_p  numeric;
  v_g  numeric;
  v_gm numeric;
  v_n  text;
  v_tm boolean;
begin
  if p_proyecto is null or v_m = 0 then
    return null;
  end if;
  t := case when jsonb_typeof(p_topes) = 'object' and p_topes ? p_proyecto then p_topes->p_proyecto
            else fn_bandeja_obra_topes(array[p_proyecto])->p_proyecto end;
  if t is null then
    return null;   -- (esa obra no está en Proyectos: lo dirá la validación)
  end if;
  v_n := t->>'nombre';
  v_c := fn_bandeja_num(t->>'contrato');
  v_p := fn_bandeja_num(t->>'material');
  v_g := coalesce(fn_bandeja_num(t->>'gastado'), 0);
  v_gm := coalesce(fn_bandeja_num(t->>'gastado_material'), 0);
  -- (C-F30, revisión) la obra por tiempo y material: su contrato es una estimación; solo cuenta «más que todo él»
  v_tm := coalesce((t->>'tm')::boolean, false);
  if v_c is not null then
    if v_m > v_c then
      return format('este cargo (%s) es más que todo el contrato de la obra %s (%s)', fn_bandeja_usd(v_m), v_n, fn_bandeja_usd(v_c));
    elsif v_g + v_m > v_c and not v_tm then
      return format('con este cargo (%s), lo gastado en la obra %s llegaría a %s, más que todo su contrato (%s)', fn_bandeja_usd(v_m), v_n,
                    fn_bandeja_usd(v_g + v_m), fn_bandeja_usd(v_c));
    end if;
  -- (C-F30, revisión) el presupuesto de MATERIAL, solo con lo que es material (un gasto a una cuenta 51xx): no con el pago a un
  -- subcontratista (5200), ni con otra cuenta de obra, ni con lo que todavía no se sabe qué es (p_cuenta nula)
  elsif v_p is not null and coalesce(p_cuenta, '') like '51%' then
    if v_m > v_p then
      return format('este cargo (%s) es más que todo el material presupuestado para la obra %s (%s)', fn_bandeja_usd(v_m), v_n,
                    fn_bandeja_usd(v_p));
    elsif v_gm + v_m > 2 * v_p and not v_tm then
      return format('con este cargo (%s), el material de la obra %s llegaría a %s, más del doble de lo presupuestado (%s)', fn_bandeja_usd(v_m),
                    v_n, fn_bandeja_usd(v_gm + v_m), fn_bandeja_usd(v_p));
    end if;
  end if;
  return null;
end $$;
revoke execute on function public.fn_bandeja_obra_cabe(text, numeric, text, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_obra_cabe(text, numeric, text, jsonb) to authenticated;
comment on function public.fn_bandeja_obra_cabe(text, numeric, text, jsonb) is 'c17: el tope de sensatez de la obra que se iba a proponer en un cargo (C-F30): nulo si cabe (o si su ficha no tiene contrato ni presupuesto de material con que comparar); si no, el porqué en llano (es más que todo su contrato, o con él lo gastado pasaría de su contrato —no en una obra por tiempo y material—; sin contrato, lo mismo con su presupuesto de material y el doble, solo si p_cuenta es material —51xx—: el pago a un subcontratista, 5200, otra cuenta o p_cuenta nula, no se sabe qué es, solo con el contrato). p_topes: lo ya leído por fn_bandeja_obra_topes. Solo lee.';

create or replace function public.fn_bandeja_cuenta_prov(p_opciones jsonb)
returns table (nombre text, debe numeric)
language sql stable
set search_path = public, pg_temp
as $$
  select coalesce((select pv.nombre from proveedores pv where pv.id::text = o->>'proveedor'),
                  nullif(regexp_replace(coalesce(o->>'texto', ''), '^(Pago a|Abono a) ([^(]+?)( \(.*)?$', '\2'), '')),
         (select coalesce(sum(fn_bandeja_num(i->>'saldo')), 0)
            from jsonb_array_elements(case when jsonb_typeof(o->'partidas_abiertas') = 'array' then o->'partidas_abiertas' else '[]'::jsonb end) i)
    from jsonb_array_elements(case when jsonb_typeof(p_opciones) = 'array' then p_opciones else '[]'::jsonb end) o
   where o->>'llamar' = 'fn_banco_pagar_proveedor'
     -- (solo si de verdad se le debe algo: c6 nombra también al proveedor que no tiene nada abierto)
     and (select coalesce(sum(fn_bandeja_num(i->>'saldo')), 0)
            from jsonb_array_elements(case when jsonb_typeof(o->'partidas_abiertas') = 'array' then o->'partidas_abiertas' else '[]'::jsonb end) i) > 0
   order by 2 desc
   limit 1
$$;
revoke execute on function public.fn_bandeja_cuenta_prov(jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_cuenta_prov(jsonb) to authenticated;
comment on function public.fn_bandeja_cuenta_prov(jsonb) is 'c17: de las opciones de c6 de un cargo, el proveedor con recibos a su cuenta sin pagar (la opción de pagarle) y cuánto se le debe; con varios, el que más (C-F30). Solo lee.';

create or replace function public.fn_bandeja_grande(p_movimiento uuid) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  m      movimientos_banco;
  v_bod  text;
  v_prov text;
  v_debe numeric;
begin
  select * into m from movimientos_banco where id = p_movimiento;
  select c.cuenta into v_bod
    from fn_bandeja_cat() c join cuentas k on k.codigo = c.cuenta
   where c.clave = 'bodega' and k.imputable and coalesce((to_jsonb(k)->>'activa')::boolean, true);
  select x.nombre, x.debe into v_prov, v_debe from fn_bandeja_cuenta_prov(m.propuesta->'opciones') x;
  return jsonb_strip_nulls(jsonb_build_object('bodega', v_bod, 'proveedor', v_prov, 'debe', v_debe));
end $$;
revoke execute on function public.fn_bandeja_grande(uuid) from public, anon, service_role;
grant  execute on function public.fn_bandeja_grande(uuid) to authenticated;
comment on function public.fn_bandeja_grande(uuid) is 'c17: las salidas de una compra que no cabe en la obra que se iba a proponer (C-F30): {bodega (la cuenta de «Material en bodega», si está en el plan), proveedor y debe (si c6 dice que ese proveedor tiene recibos a su cuenta sin pagar)}. Lo que se le dice a Edgar lo escribe fn_bandeja_recomendar (solo en un gasto; la bodega, solo en material). Solo lee.';

create or replace function public.fn_bandeja_validar(p_movimiento uuid, p_accion text, p_datos jsonb) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  m        movimientos_banco;
  d        jsonb := case when jsonb_typeof(p_datos) = 'object' then p_datos else '{}'::jsonb end;
  o        jsonb := '{}'::jsonb;
  k        cuentas;
  f        record;
  x        jsonb;
  c        jsonb;
  v_falta  text;
  v_texto  text;
  v_obra   text;
  v_est    text;
  v_pide   boolean := false;
  v_cambio boolean := false;
  v_usd    text;
  v_apps   jsonb := '[]'::jsonb;
  v_suma   numeric := 0;
  v_tope   numeric := 0;
  v_com    numeric;
  v_n      int;
  v_m      numeric;
  v_rt     numeric;
  v_txt    text[] := '{}';
  v_nom    text;
  v_cta    text;
  v_id     text;
  v_i      int;
  v_op     jsonb;
  v_tarj   boolean;
  v_cta_a  boolean := false;
  v_fuera  boolean := false;
  v_int    text;
  v_cti    text;
  pr       jsonb;
  c_uuid   constant text := '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
  c_activa constant text[] := array['aprobado', 'ejecucion', 'pausa'];
begin
  perform fn_bandeja_exigir_dueno();
  select * into m from movimientos_banco where id = p_movimiento;
  if not found then
    return jsonb_build_object('ok', false, 'falta', 'Ese movimiento ya no existe.');
  end if;
  -- (un cargo ya registrado cuyo recibo llegó después se contesta con las opciones que c6 le puso: «es su recibo» o «es otra compra»)
  if m.estado <> 'pendiente' and not (coalesce(p_accion, '') = 'banco' and m.estado = 'casado' and m.propuesta->>'motivo' = 'llego_su_ticket') then
    -- (fuera: ya no espera respuesta —se registró desde otra pestaña, o la contestación de antes se perdió por el camino—; la
    -- pantalla no lo da por «no guardado»: vuelve a leer la Bandeja)
    return jsonb_build_object('ok', false, 'fuera', true, 'falta', 'Ese movimiento ya no está en la Bandeja: ya estaba contestado.');
  end if;
  v_usd := fn_bandeja_usd(abs(m.monto));
  case coalesce(p_accion, '')
    when 'gasto' then
      select * into k from cuentas c2 where c2.codigo = nullif(btrim(coalesce(d->>'cuenta', '')), '');
      if not found then
        v_falta := 'Falta decir qué tipo de gasto es.';
      elsif k.codigo in ('3200', '1130') or not exists (select 1 from v_contador_cuentas c2 where c2.codigo = k.codigo)
            -- (un gasto es un costo o un gasto; en un cargo, también la compra de un equipo —15xx—. Una deuda, el patrimonio o lo
            -- que se debe de nómina tienen su propia respuesta, no «gasto». C-F30: y el material en bodega, que se compra o se
            -- devuelve: la cuenta de esa categoría, 1300, no otra del inventario)
            or not (k.tipo in ('costo', 'gasto', 'otro_gasto') or (m.monto < 0 and k.tipo = 'activo' and k.codigo like '15%')
                    or (k.tipo = 'activo' and k.codigo = (select c3.cuenta from fn_bandeja_cat() c3 where c3.clave = 'bodega'))) then
        v_falta := format('«%s» no se puede usar desde la Bandeja como un gasto.', k.nombre);
      elsif d ? 'partes' then
        -- (14-dic, C-F30) REPARTIR ENTRE OBRAS: un cargo que paga material de varias obras (la tarjeta con la que se pagan varias
        -- facturas de un proveedor). Cada parte, su obra y su monto; de dos a doce obras distintas, y suman el cargo al centavo. La
        -- puerta de c6 ya registra varias líneas, cada una con su obra (fn_banco_clasificar): un asiento, que se deshace entero
        o := jsonb_build_object('cuenta', k.codigo);
        if m.monto >= 0 then
          v_falta := 'Repartir entre obras es para un cargo (dinero que salió).';
        elsif k.regla_obra not in ('obligatoria', 'opcional') then
          v_falta := format('«%s» no va a una obra: no se reparte entre obras.', fn_bandeja_cuenta_llana(k.codigo));
        elsif jsonb_typeof(d->'partes') is distinct from 'array' or jsonb_array_length(d->'partes') < 2 then
          v_falta := 'Para repartirlo, di al menos dos obras, cada una con su parte.';
        elsif jsonb_array_length(d->'partes') > 12 then
          v_falta := 'Como mucho doce obras en un mismo cargo.';
        else
          for x in select value from jsonb_array_elements(d->'partes') loop
            exit when v_falta is not null;
            v_id := case when jsonb_typeof(x) = 'object' then nullif(btrim(coalesce(x->>'proyecto_id', '')), '') end;
            v_int := fn_bandeja_monto_escrito(case when jsonb_typeof(x) = 'object' then x->>'monto' end);
            v_m := case when v_int is distinct from 'coma' and v_int is distinct from 'espacio' then fn_bandeja_num(v_int) end;
            v_obra := null;
            select p.nombre, p.estado into v_obra, v_est from proyectos p where p.id = v_id;
            if v_id is null then
              v_falta := 'Falta la obra de una de las partes.';
            elsif v_obra is null then
              v_falta := 'Una de las obras no existe en Proyectos.';
            elsif v_int = 'coma' then
              v_falta := 'Escribe los centavos con punto, como 61.37.';
            elsif v_m is null or v_m <= 0 or v_int ~ '\.[0-9]{3,}$' then
              v_falta := format('Falta cuánto va a la obra %s: un monto mayor que cero, como 123.45.', v_obra);
            elsif exists (select 1 from jsonb_array_elements(v_apps) y where y->>'proyecto_id' = v_id) then
              v_falta := format('La obra %s está dos veces: junta sus montos en una sola parte.', v_obra);
            else
              v_apps := v_apps || jsonb_build_object('proyecto_id', v_id, 'monto', to_char(v_m, 'FM999999999990.00'));
              v_suma := v_suma + v_m;
              v_txt := v_txt || format('%s%s %s', v_obra, case when v_est = any (c_activa) then '' else ' (que ya no está en marcha)' end,
                                       fn_bandeja_usd(v_m));
            end if;
          end loop;
          if v_falta is null and v_suma <> abs(m.monto) then
            v_falta := format('Las partes suman %s y el cargo es de %s: tienen que sumar lo mismo, al centavo (%s %s).', fn_bandeja_usd(v_suma),
                              v_usd, case when v_suma < abs(m.monto) then 'faltan' else 'sobran' end, fn_bandeja_usd(abs(abs(m.monto) - v_suma)));
          end if;
          if v_falta is null then
            o := o || jsonb_build_object('partes', v_apps);
          end if;
        end if;
        v_texto := format('Es un gasto de «%s» repartido entre %s obras: %s (en total, %s).', fn_bandeja_cuenta_llana(k.codigo),
                          coalesce(nullif(jsonb_array_length(v_apps), 0), jsonb_array_length(case when jsonb_typeof(d->'partes') = 'array'
                                                                                                  then d->'partes' else '[]'::jsonb end)),
                          coalesce(nullif(array_to_string(v_txt, ', '), ''), '…'), v_usd);
      else
        o := jsonb_build_object('cuenta', k.codigo);
        v_id := nullif(btrim(coalesce(d->>'proyecto_id', '')), '');
        if k.regla_obra in ('obligatoria', 'opcional') and v_id is not null then
          select p.nombre, p.estado into v_obra, v_est from proyectos p where p.id = v_id;
          if v_obra is null then
            v_falta := 'Esa obra no existe en Proyectos.';
          else
            o := o || jsonb_build_object('proyecto_id', v_id);
            v_obra := v_obra || case when v_est = any (c_activa) then '' else ' (que ya no está en marcha)' end;
          end if;
        end if;
        if v_falta is null and k.regla_obra = 'obligatoria' and not (o ? 'proyecto_id') then
          v_falta := format('Falta decir de qué obra es: «%s» va siempre a una obra.', fn_bandeja_cuenta_llana(k.codigo));
          v_pide := true;
        end if;
        v_texto := case when k.tipo = 'activo' and k.codigo = (select c3.cuenta from fn_bandeja_cat() c3 where c3.clave = 'bodega')
                        -- (14-dic, C-F30) EL MATERIAL EN BODEGA: lo que se compra sin obra todavía. Queda en la bodega (un activo), no en
                        -- el costo de una obra; pasarlo a una obra cuando se use no se hace desde la Bandeja
                        then case when m.monto < 0
                                  then format('Es material que se queda en la bodega («%s»): %s. No va todavía al costo de ninguna obra; cuando lo '
                                              'uses en una, pídele a quien te lleva la app que lo pase a esa obra.',
                                              fn_bandeja_cuenta_llana(k.codigo), v_usd)
                                  else format('Es la devolución de material de la bodega («%s»): entran %s y baja lo que hay en la bodega.',
                                              fn_bandeja_cuenta_llana(k.codigo), v_usd) end
                        when m.monto < 0 and k.tipo = 'activo'
                        -- (cuarta vuelta: una compra que va al activo fijo —15xx— no es «un gasto de Vehículos»)
                        then format('Es la compra de un equipo que se queda en la empresa («%s»): %s. No es un gasto del mes.',
                                    fn_bandeja_cuenta_llana(k.codigo), v_usd)
                        when m.monto < 0
                        then format('Es un gasto de «%s»%s: %s.', fn_bandeja_cuenta_llana(k.codigo),
                                    coalesce(' de la obra ' || v_obra, case when v_pide then ' (falta la obra)' else '' end), v_usd)
                        else format('Es la devolución de una compra de «%s»%s: entran %s.', fn_bandeja_cuenta_llana(k.codigo),
                                    coalesce(' de la obra ' || v_obra, case when v_pide then ' (falta la obra)' else '' end), v_usd) end;
      end if;
    when 'personal' then
      o := jsonb_build_object('cuenta', '3200');
      if m.monto < 0 then
        v_texto := format('Es tuyo, no de la empresa: %s que salen como retiro tuyo (no es un gasto del negocio).', v_usd);
      else
        -- (la devolución de un cargo personal: lo que salió como retiro tuyo, vuelve; no es un ingreso del negocio)
        v_texto := format('Es la devolución de algo tuyo (un cargo personal que te devolvieron): entran %s y baja lo que llevas '
                          'retirado. No es un ingreso del negocio.', v_usd);
      end if;
    when 'cobro' then
      if m.monto <= 0 then
        v_falta := 'Un cobro es dinero que entra, y esto es dinero que salió.';
      elsif jsonb_typeof(d->'facturas') is distinct from 'array' or jsonb_array_length(d->'facturas') = 0 then
        v_falta := 'Falta decir qué factura paga este depósito.';
      else
        v_com := coalesce(fn_bandeja_num(d->>'comision'), 0);
        v_n := jsonb_array_length(d->'facturas');
        c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
        if v_com < 0 then
          v_falta := 'La comisión no puede ser negativa.';
        elsif v_com > 0 and c->>'clase' is distinct from 'procesador' then
          -- (una comisión es lo que se queda un procesador de tarjetas: un Zelle o un cheque corto es un pago parcial)
          v_falta := 'Este depósito no viene de un procesador de tarjetas: lo que falta para cubrir la factura no es una comisión. Si el '
                     'cliente pagó menos, es un pago parcial: di cuánto va a cada factura.';
        elsif v_com >= m.monto then
          v_falta := 'La comisión no puede ser más que lo que llegó al banco.';
        end if;
        for x in select value from jsonb_array_elements(d->'facturas') loop
          exit when v_falta is not null;
          v_id := case when jsonb_typeof(x) = 'object' then x->>'id' else x #>> '{}' end;
          select fc.id, fc.num, fc.proyecto_id, coalesce(fc.saldo_cxc, 0) as saldo, coalesce(fc.saldo_retencion, 0) as ret,
                 coalesce(fc.estado, 'emitida') as estado, p.nombre as obra
            into f
            from facturas_cobro fc
            left join proyectos p on p.id = fc.proyecto_id
           where fc.id = case when v_id ~ '^-?[0-9]{1,18}$' then v_id::bigint end;
          if not found then
            v_falta := 'Una de las facturas no existe en Proyectos.';
          elsif f.estado = 'anulada' then
            v_falta := format('La factura #%s está anulada.', f.num);
          elsif f.saldo <= 0 and f.ret <= 0 then
            v_falta := format('La factura #%s no tiene nada por cobrar en el libro: ya está cobrada allí, o todavía no ha entrado.', f.num);
          else
            -- lo que se le aplica: primero a lo que se le debe y, lo que pase de eso, a su retención
            v_m := coalesce(case when jsonb_typeof(x) = 'object' then fn_bandeja_num(x->>'monto') end,
                            case when v_n = 1 then m.monto + v_com when f.saldo > 0 then f.saldo else f.ret end);
            v_rt := greatest(v_m - f.saldo, 0);
            if v_m <= 0 or v_rt > f.ret then
              v_falta := case when f.saldo <= 0
                              then format('A la factura #%s solo le queda su retención (%s), y aquí le tocarían %s.', f.num, fn_bandeja_usd(f.ret),
                                          fn_bandeja_usd(v_m))
                              else format('A la factura #%s le quedan %s por cobrar%s, y aquí le tocarían %s.', f.num, fn_bandeja_usd(f.saldo),
                                          case when f.ret > 0 then format(' (más %s de retención)', fn_bandeja_usd(f.ret)) else '' end,
                                          fn_bandeja_usd(v_m)) end;
            else
              v_apps := v_apps || jsonb_strip_nulls(jsonb_build_object('id', f.id, 'num', f.num, 'obra', f.obra, 'proyecto_id', f.proyecto_id,
                                                                       'monto', v_m, 'retencion', nullif(v_rt, 0)));
              v_cta_a := v_cta_a or (f.saldo > 0 and v_m < f.saldo);
              v_suma := v_suma + v_m;
              v_tope := v_tope + round(0.035 * v_m + 0.30, 2);
              v_txt := v_txt || case when f.saldo <= 0
                                       then format('#%s de %s, su retención (%s)', f.num, coalesce(f.obra, 'una obra'), fn_bandeja_usd(v_m))
                                     when v_rt > 0
                                       then format('#%s de %s (%s, con su retención)', f.num, coalesce(f.obra, 'una obra'), fn_bandeja_usd(v_m))
                                     when v_m < f.saldo
                                       then format('#%s de %s (%s de los %s que le quedan)', f.num, coalesce(f.obra, 'una obra'),
                                                   fn_bandeja_usd(v_m), fn_bandeja_usd(f.saldo))
                                     else format('#%s de %s (%s)', f.num, coalesce(f.obra, 'una obra'), fn_bandeja_usd(v_m)) end;
            end if;
          end if;
        end loop;
        if v_falta is null and (select count(distinct a->>'id') from jsonb_array_elements(v_apps) a) <> jsonb_array_length(v_apps) then
          v_falta := 'La misma factura está dos veces.';
        end if;
        if v_falta is null and v_suma - v_com <> m.monto then
          v_falta := format('Las facturas suman %s%s y el depósito es de %s: no cuadra.', fn_bandeja_usd(v_suma),
                            case when v_com > 0 then format(' (menos %s de comisión)', fn_bandeja_usd(v_com)) else '' end, v_usd);
        end if;
        -- (el tope de c6, factura a factura: 3.5 % más 30 centavos de cada una)
        if v_falta is null and v_com > v_tope then
          v_falta := format('La diferencia (%s) es más de lo que se queda un procesador de tarjetas (como mucho un 3.5 %% más 30 centavos '
                            'por factura: %s). Si el cliente pagó menos, es un pago parcial: di cuánto va a cada factura.',
                            fn_bandeja_usd(v_com), fn_bandeja_usd(v_tope));
        end if;
        -- (a_cuenta: alguna factura no queda saldada. De un pago a cuenta no se aprende la tarifa de un procesador)
        o := jsonb_strip_nulls(jsonb_build_object('facturas', v_apps, 'comision', nullif(v_com, 0), 'a_cuenta', case when v_cta_a then true end));
        v_texto := case when v_n = 1 then format('Es el cobro de la factura %s.', v_txt[1])
                        else format('Es el cobro de %s facturas: %s.', v_n, array_to_string(v_txt, ', ')) end
                   || case when v_com > 0
                           then format(' Pagaron con tarjeta: %s se quedó %s de comisión y llegaron %s.',
                                       coalesce(c->>'nombre', 'el procesador'), fn_bandeja_usd(v_com), v_usd)
                           else '' end;
      end if;
    when 'anticipo' then
      v_id := nullif(btrim(coalesce(d->>'proyecto_id', '')), '');
      select p.nombre into v_obra from proyectos p where p.id = v_id;
      if m.monto <= 0 then
        v_falta := 'Un anticipo es dinero que entra, y esto es dinero que salió.';
      elsif v_obra is null then
        v_falta := 'Falta decir de qué obra es el anticipo.';
        v_pide := true;
      else
        o := jsonb_build_object('proyecto_id', v_id);
      end if;
      v_texto := format('Es un anticipo de la obra %s (dinero a cuenta, sin aplicarlo a ninguna factura): %s.', coalesce(v_obra, '(falta la obra)'), v_usd);
    when 'prestamo' then
      pr := fn_bandeja_prestamista(m.desc_norm);
      if m.monto < 0 and pr->>'por' = 'linea' then
        -- (sexta vuelta) EL PAGO DE UNA LÍNEA DE CRÉDITO dada de alta (fn_bandeja_linea). No es la cuota de un préstamo a plazo (no
        -- hay cuota fija ni tabla que la reparta): lo que baja la deuda va a la cuenta de la línea y sus intereses a su gasto. Cuánto
        -- fue de intereses lo dice su estado de cuenta: se le pide a Edgar en la tarjeta (0 si no hubo), y sin eso no se registra
        v_nom := pr->>'prestamista';
        v_cta := pr->>'cuenta';
        v_cti := coalesce((select y->>'cuenta_interes' from bandeja_config g cross join lateral jsonb_array_elements(g.lineas) y
                            where g.id = 1 and y->>'nombre' = v_nom limit 1), '7100');
        -- (6b) lo que Edgar escribió, leído con fn_bandeja_monto_escrito: una coma que no es de miles no se quita (ni se lee)
        -- (C-F2) ni un blanco dentro del número («6 50» entraba como $650.00 de intereses)
        v_int := fn_bandeja_monto_escrito(coalesce(d->'campos'->>'p_interes', d->>'interes'));
        v_m := case when v_int is distinct from 'coma' and v_int is distinct from 'espacio' then fn_bandeja_num(v_int) end;
        o := jsonb_build_object('linea', true, 'prestamista', v_nom, 'cuenta', v_cta);
        if not exists (select 1 from cuentas c2 where c2.codigo = v_cta and c2.imputable)
           or not exists (select 1 from cuentas c2 where c2.codigo = v_cti and c2.imputable) then
          v_falta := 'La cuenta de esa línea de crédito no está en el plan de cuentas.';
        elsif v_int is null then
          o := o || jsonb_build_object('pide', jsonb_build_array('p_interes'));
          -- (6b: «Pon abajo…», no «Dime…», que invitaba a contestarlo en la caja del «Dímelo»)
          v_texto := format('Es un pago a tu línea de crédito de %s: %s. Pon abajo cuánto de este pago fueron intereses (lo dice su estado de '
                            'cuenta; si no hubo, pon 0): lo demás baja lo que debes en la línea.', v_nom, v_usd);
        elsif v_int = 'coma' then
          o := o || jsonb_build_object('pide', jsonb_build_array('p_interes'));
          v_falta := 'Escribe los centavos con punto, como 61.37.';
        elsif v_int = 'espacio' then
          o := o || jsonb_build_object('pide', jsonb_build_array('p_interes'));
          v_falta := 'Eso no es un monto: escríbelo con números, como 61.37.';
        elsif v_m is null or v_m < 0 or v_m > abs(m.monto) then
          o := o || jsonb_build_object('pide', jsonb_build_array('p_interes'));
          v_falta := format('Los intereses de este pago son un monto entre 0 y %s (lo dice el estado de cuenta de la línea).', v_usd);
        else
          o := o || jsonb_build_object('interes', to_char(v_m, 'FM999999999990.00'), 'cuenta_interes', v_cti);
          v_texto := format('Es un pago a tu línea de crédito de %s: %s%s', v_nom, v_usd,
                            case when v_m = 0 then '. Todo baja lo que debes en la línea.'
                                 when v_m = abs(m.monto) then '. Todo son intereses: lo que debes en la línea no baja.'
                                 else format(' (%s bajan lo que debes en la línea y %s son intereses).', fn_bandeja_usd(abs(m.monto) - v_m),
                                             fn_bandeja_usd(v_m)) end);
        end if;
      elsif m.monto <= 0 then
        v_falta := 'Un préstamo recibido es dinero que entra; la cuota de un préstamo tiene su propia opción.';
      else
        if pr->>'por' = 'linea' then
          -- (sexta vuelta) el banco lo escribe como lo de una LÍNEA DE CRÉDITO dada de alta: es dinero de la línea, a su cuenta. Antes
          -- que nada: tampoco lo cambia elegir en la lista «de qué préstamo» (ahí salen solo los préstamos a plazo, y el del mismo
          -- prestamista es el que se elegiría sin querer: el desembolso de la línea acabaría en la cuenta del préstamo)
          v_nom := pr->>'prestamista';
          v_cta := pr->>'cuenta';
          o := jsonb_build_object('linea', true);
        elsif coalesce((pr->>'otra_forma')::boolean, false) then
          -- (6b) ESE PRESTAMISTA YA TIENE ALGO DADO DE ALTA y el banco escribe este depósito de una forma que no es la de
          -- ninguno: no se sabe de cuál es. No se registra como dinero de un préstamo desde la Bandeja, tampoco eligiendo el
          -- préstamo en la lista ni si lo propone la IA (iría a la cuenta de un préstamo que lleva su saldo por sus cuotas)
          v_nom := pr->>'prestamista';
          v_cta := pr->>'cuenta';
          v_falta := format('%s tiene %s y el banco escribe este depósito de otra forma: no lo contestes y avisa a quien te lleva la app.',
                            pr->>'prestamista', pr->>'tiene');
        elsif coalesce(d->>'prestamo_id', '') ~ c_uuid then
          select p.prestamista, p.cuenta into v_nom, v_cta from prestamos p where p.id = (d->>'prestamo_id')::uuid;
          if v_nom is null then
            v_falta := 'Ese préstamo no está dado de alta.';
          else
            o := jsonb_build_object('prestamo_id', d->>'prestamo_id');
          end if;
        elsif coalesce((pr->>'conocido')::boolean, false) then
          -- (el banco mismo nombra a uno DADO DE ALTA: es ese, con su cuenta, aunque de fuera venga solo un nombre. Antes salía
          -- «todavía no está dado de alta» de un préstamo que sí lo estaba, y su dinero iba a la cuenta de los que no)
          v_nom := pr->>'prestamista';
          v_cta := pr->>'cuenta';
          o := jsonb_build_object('prestamo_id', pr->>'prestamo_id');
        else
          -- (el nombre puede venir de la IA: solo letras, números y . & ' -, sin números largos, cuarenta letras)
          v_nom := regexp_replace(coalesce(d->>'prestamista', ''), '[0-9][0-9 .()-]{6,}[0-9]', ' ', 'g');
          v_nom := nullif(left(btrim(regexp_replace(regexp_replace(v_nom, '[^[:alnum:] .&''-]+', ' ', 'g'), '\s+', ' ', 'g')), 40), '');
          v_cta := case when d->>'cuenta' in ('2510', '2520', '2540') then d->>'cuenta' else '2540' end;
          if v_nom is null then
            v_falta := 'Falta decir de quién es el préstamo.';
          end if;
          -- (cuarta vuelta) ¿ese nombre lo dice el banco, o viene de fuera (lo escribió Edgar, o lo entendió la IA)? De fuera va
          -- entre comillas, y si es de la IA se dice: antes salía dentro de la frase de la app como si la app lo supiera
          v_fuera := v_nom is not null and (pr is null or lower(pr->>'prestamista') is distinct from lower(v_nom));
        end if;
        if v_falta is null and not exists (select 1 from cuentas c2 where c2.codigo = v_cta and c2.imputable) then
          v_falta := 'La cuenta de ese préstamo no está en el plan de cuentas.';
        end if;
        o := o || jsonb_strip_nulls(jsonb_build_object('prestamista', v_nom, 'cuenta', v_cta,
                                                       'nombre_de', case when v_fuera and d->>'nombre_de' = 'ia' then 'ia' end));
        v_texto := case when o ? 'linea'
                        then format('Es dinero de tu línea de crédito de %s: %s. Sube lo que debes en la línea; no es el pago de un cliente.',
                                    v_nom, v_usd)
                        else format('Es dinero de un préstamo de %s: %s. Es una deuda, no el pago de un cliente.%s',
                          case when v_nom is null then '…'
                               when v_fuera and d->>'nombre_de' = 'ia' then '«' || v_nom || '» (el nombre es lo que entendió la IA: el banco no lo dice)'
                               when v_fuera then '«' || v_nom || '»'
                               else v_nom end, v_usd,
                          case when o ? 'prestamo_id' or v_nom is null then '' else ' (Ese préstamo todavía no está dado de alta en la app.)' end) end;
      end if;
    when 'aporte' then
      if m.monto <= 0 then
        v_falta := 'Dinero tuyo a la empresa es dinero que entra, y esto es dinero que salió.';
      else
        v_cta := case when d->>'tipo' = 'aportacion' then '3100' else '2900' end;
        o := jsonb_build_object('tipo', case when v_cta = '3100' then 'aportacion' else 'prestamo_accionista' end, 'cuenta', v_cta);
        v_texto := case when v_cta = '3100' then format('Es dinero tuyo que aportas a la empresa: %s.', v_usd)
                        else format('Es dinero tuyo que le prestas a la empresa: %s (la empresa te lo debe).', v_usd) end;
      end if;
    when 'traspaso' then
      v_cta := nullif(btrim(coalesce(d->>'cuenta', '')), '');
      -- (las cuentas entre las que se traspasa: los bancos y las tarjetas, sin las de paso de los cobros en línea)
      select y->>'nombre', (y->>'tarjeta')::boolean into v_nom, v_tarj
        from jsonb_array_elements(fn_bandeja_cuentas_propias()) y
       where y->>'codigo' = v_cta and y->>'codigo' <> m.cuenta;
      if v_nom is null then
        v_falta := 'Falta decir con cuál de tus cuentas es el traspaso.';
      else
        o := jsonb_build_object('cuenta', v_cta);
        v_texto := case when v_tarj and m.monto < 0 then format('Es el pago de tu tarjeta %s: %s.', v_nom, v_usd)
                        when exists (select 1 from tarjetas t where t.cuenta = m.cuenta) and m.monto > 0
                          then format('Es el pago de esta tarjeta, hecho desde %s: %s.', v_nom, v_usd)
                        when m.monto < 0 then format('Es un traspaso a tu cuenta %s: %s.', v_nom, v_usd)
                        else format('Es un traspaso desde tu cuenta %s: %s.', v_nom, v_usd) end;
      end if;
    when 'cuadrilla' then
      if m.monto >= 0 then
        v_falta := 'El pago a la cuadrilla es dinero que sale, y esto es dinero que entró.';
      elsif to_regprocedure('public.fn_jornal_pago(jsonb)') is null then
        v_falta := 'El reparto de la mano de obra por horas todavía no está instalado.';
      else
        if coalesce(d->>'usuario_id', '') ~ c_uuid then
          select p.nombre into v_nom from perfiles p where p.id = (d->>'usuario_id')::uuid and p.rol <> 'dueno' and coalesce(p.activo, true);
        end if;
        if v_nom is null then
          v_falta := 'Falta decir a quién de la cuadrilla se le pagó (alguien que siga dado de alta).';
        else
          o := jsonb_build_object('usuario_id', d->>'usuario_id');
          v_texto := format('Es el pago a %s, de la cuadrilla: %s. Se reparte entre las obras según sus horas.', v_nom, v_usd);
        end if;
      end if;
    when 'contratista' then
      v_id := nullif(btrim(coalesce(d->>'proyecto_id', '')), '');
      select p.nombre || case when p.estado = any (c_activa) then '' else ' (que ya no está en marcha)' end into v_obra from proyectos p where p.id = v_id;
      if coalesce(d->>'proveedor_id', '') ~ c_uuid then
        select p.nombre into v_nom from proveedores p where p.id = (d->>'proveedor_id')::uuid;
      end if;
      if m.monto >= 0 then
        v_falta := 'El pago a un subcontratista es dinero que sale, y esto es dinero que entró.';
      elsif v_obra is null then
        v_falta := 'Falta decir de qué obra es el pago al subcontratista.';
        v_pide := true;
      end if;
      o := jsonb_strip_nulls(jsonb_build_object('cuenta', '5200', 'proyecto_id', case when v_obra is not null then v_id end,
                                                'proveedor_id', case when v_nom is not null then d->>'proveedor_id' end));
      v_texto := format('Es el pago a un subcontratista%s por la obra %s: %s.', coalesce(' (' || v_nom || ')', ''),
                        coalesce(v_obra, '(falta la obra)'), v_usd);
    when 'otro_ingreso' then
      if m.monto <= 0 then
        v_falta := 'Un ingreso es dinero que entra, y esto es dinero que salió.';
      else
        v_cta := case when d->>'cuenta' = '4910' then '4910' else '4900' end;
        o := jsonb_build_object('cuenta', v_cta);
        v_texto := format('Es %s: %s. No es el pago de una factura.',
                          case when v_cta = '4910' then 'intereses que te paga el banco' else 'otro ingreso (una recompensa, un premio)' end, v_usd);
      end if;
    when 'banco' then
      v_i := case when coalesce(d->>'opcion', '') ~ '^[0-9]{1,2}$' then (d->>'opcion')::int end;
      v_op := case when v_i is not null and jsonb_typeof(m.propuesta->'opciones') = 'array' then m.propuesta->'opciones'->v_i end;
      if v_op is null or jsonb_typeof(v_op) <> 'object' then
        v_falta := 'Esa opción ya no está entre las que el banco propone para este movimiento.';
        v_cambio := d ? 'huella';
      elsif d ? 'huella' and d->>'huella' is distinct from fn_bandeja_opcion_huella(v_op) then
        -- (c6 rehízo sus opciones desde que se enseñó: lo que hay hoy en ese número es otra cosa)
        v_falta := 'Lo que el banco proponía para este movimiento cambió desde que lo viste: mira lo que propone ahora.';
        v_cambio := true;
      elsif not (coalesce(v_op->>'llamar', '') = any (fn_bandeja_puertas())) then
        v_falta := 'Esa opción se contesta en «Más opciones».';
      elsif v_op->>'llamar' = 'fn_banco_cobrar' and jsonb_typeof(v_op->'args'->'p_aplicaciones') = 'array'
            and exists (select 1
                          from jsonb_array_elements(v_op->'args'->'p_aplicaciones') y
                          join facturas_cobro fc on fc.id = case when y->>'factura_id' ~ '^-?[0-9]{1,18}$' then (y->>'factura_id')::bigint end
                         where coalesce(fc.saldo_cxc, 0) + coalesce(fc.saldo_retencion, 0) <= 0) then
        -- (quinta vuelta) LA OPCIÓN SE QUEDÓ VIEJA: c6 no rehace sus opciones hasta el siguiente «Casar», y esa factura ya quedó
        -- cobrada por otro lado (otra respuesta de esta misma sesión). Antes la caja la daba por buena («Es el cobro de la factura
        -- #…») y al tocar «Así es» salía el texto crudo de la puerta («…tiene abiertos 0.00 en 1110 y esta aplicación le cobra…»)
        v_falta := format('La factura #%s ya quedó cobrada: lo que el banco proponía aquí se quedó viejo. Dime abajo qué es este depósito, o '
                          'elígelo en la lista.',
                          (select fc.num from jsonb_array_elements(v_op->'args'->'p_aplicaciones') y
                             join facturas_cobro fc on fc.id = case when y->>'factura_id' ~ '^-?[0-9]{1,18}$' then (y->>'factura_id')::bigint end
                            where coalesce(fc.saldo_cxc, 0) + coalesce(fc.saldo_retencion, 0) <= 0 limit 1));
      else
        -- (6b) LOS MONTOS QUE LA OPCIÓN PIDE y Edgar escribe (el capital y el interés de su estado de cuenta) se leen aquí, antes
        -- de llegar a la puerta: con coma decimal no se leen (se pide con punto), y lo que entra a la puerta va limpio («1,000.00»
        -- → «1000.00»). (C-F2) Con un blanco dentro del número («1 400.00») tampoco se leen: no es un monto
        c := case when jsonb_typeof(d->'campos') = 'object' then d->'campos' end;
        if c is not null then
          foreach v_id in array fn_bandeja_opcion_pide(v_op) loop
            if v_id in ('p_capital', 'p_interes') and nullif(btrim(coalesce(c->>v_id, '')), '') is not null then
              v_int := fn_bandeja_monto_escrito(c->>v_id);
              if v_int = 'coma' then
                v_falta := 'Escribe los centavos con punto, como 61.37.';
              elsif v_int = 'espacio' or fn_bandeja_num(v_int) is null or fn_bandeja_num(v_int) < 0 then
                v_falta := coalesce(v_falta, 'Eso no es un monto: escríbelo con números, como 61.37.');
              else
                c := c || jsonb_build_object(v_id, v_int);
              end if;
            end if;
          end loop;
        end if;
        o := jsonb_strip_nulls(jsonb_build_object(
               'opcion', v_i, 'llamar', v_op->>'llamar', 'huella', fn_bandeja_opcion_huella(v_op),
               'pide', nullif(to_jsonb(fn_bandeja_opcion_pide(v_op)), '[]'::jsonb),
               'campos', c));
        v_texto := fn_bandeja_opcion_texto(v_op, m.monto, m.id);
        -- (6b) «CON LO QUE DICE SU ESTADO DE CUENTA», con los dos montos ya escritos: el texto dice LO QUE ENTRA (es lo que queda en
        -- «Registrado: …» y en «Lo que contestaste estos días»), no la pregunta («Dime cuánto bajó la deuda…»)
        if v_falta is null and v_op->>'llamar' = 'fn_prestamo_cuota' and v_op->'pide' ?& array['p_capital', 'p_interes']
           and fn_bandeja_num(c->>'p_capital') is not null and fn_bandeja_num(c->>'p_interes') is not null then
          v_texto := format('Es un pago a %s: %s (%s bajan la deuda y %s son intereses, según su estado de cuenta).',
                            coalesce((select p.prestamista from prestamos p
                                       where p.id = case when coalesce(v_op->'args'->>'p_prestamo', '') ~ c_uuid
                                                         then (v_op->'args'->>'p_prestamo')::uuid end), 'un préstamo'),
                            v_usd, fn_bandeja_usd(fn_bandeja_num(c->>'p_capital')), fn_bandeja_usd(fn_bandeja_num(c->>'p_interes')));
        end if;
      end if;
    else
      raise exception using errcode = '22023',
        message = format('«%s» no está en la lista de lo que la Bandeja sabe registrar.', coalesce(p_accion, ''));
  end case;
  return jsonb_strip_nulls(jsonb_build_object(
    'ok', v_falta is null, 'accion', p_accion, 'datos', o, 'texto', v_texto, 'falta', v_falta, 'pide_obra', case when v_pide then true end,
    'cambio', case when v_cambio then true end,
    -- (quinta vuelta) LA OPCIÓN DEL BANCO QUE SE VALIDÓ, tal cual la guarda c6 (su puerta y sus argumentos): la pantalla la compara
    -- con el botón que Edgar tocó y, si no es la misma, no enseña la caja (el segundo candado de «el botón que toco es lo que se
    -- registra»; el primero es el número de la opción EN LA BASE, que la pantalla ya no cuenta sobre su lista recortada)
    'opcion_banco', case when p_accion = 'banco' and v_falta is null
                         then jsonb_build_object('llamar', v_op->>'llamar', 'args', coalesce(v_op->'args', '{}'::jsonb)) end));
end $$;
revoke execute on function public.fn_bandeja_validar(uuid, text, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_validar(uuid, text, jsonb) to authenticated;
comment on function public.fn_bandeja_validar(uuid, text, jsonb) is 'c17: valida una acción de la lista cerrada para un movimiento pendiente contra las cuentas, las obras, las facturas y los montos de la base: {ok, accion, datos, texto llano, falta, pide_obra, cambio, opcion_banco (de una opción de c6: su puerta y sus argumentos)}. No escribe nada. Otra acción, 22023.';

create or replace function public.fn_bandeja_recordar(p_movimiento uuid, p_accion text, p_datos jsonb, p_solo boolean, p_origen text)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_quien uuid;
  m       movimientos_banco;
  c       jsonb;
  t       jsonb;
  v_txt   text;
  v_solo  boolean;
  v_pid   text;
  v_sg    text;
  sg      jsonb;
  r       bandeja_memoria;
begin
  v_quien := fn_bandeja_quien();
  select * into m from movimientos_banco where id = p_movimiento;
  if not found then
    return null;
  end if;
  c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
  -- (lo que sugería la descripción de ESTE movimiento: con ello se sabe después si otro del mismo nombre es lo mismo)
  sg := case when m.monto < 0 then fn_bandeja_sugerida(m.desc_norm) end;
  v_sg := case when sg is not null then (sg->>'accion') || '|' || coalesce(sg->>'cuenta', '') end;
  if not (c ? 'clave') or (c->>'clase') not in ('comercio', 'zelle_a', 'zelle_de', 'deposito', 'procesador')
     or p_accion not in ('gasto', 'personal', 'cobro', 'anticipo', 'prestamo', 'aporte', 'traspaso', 'cuadrilla', 'contratista', 'otro_ingreso') then
    return null;   -- no dice quién (un cheque, el cajero) o no es algo que se recuerde (una opción de c6)
  end if;
  -- (un procesador de tarjetas deposita lo de MUCHOS clientes: de él no se recuerda «paga la obra X»)
  if c->>'clase' = 'procesador' and p_accion in ('cobro', 'anticipo') then
    return null;
  end if;
  -- (cuarta vuelta) LO QUE SALE HACIA UN PRESTAMISTA es la cuota de un préstamo: de él no se recuerda «es un gasto» (las cuotas
  -- siguientes dejaban de avisar y salían como «Intereses · ya me lo dijiste», y con «que entre solo» entraban sin un toque)
  if m.monto < 0 and p_accion in ('gasto', 'personal', 'contratista', 'cuadrilla') and fn_bandeja_prestamista(m.desc_norm) is not null then
    return null;
  end if;
  -- (sexta vuelta) ni lo de una línea de crédito dada de alta: la app ya la reconoce por cómo la escribe el banco, y la clave de
  -- su contraparte puede ser la misma que la de las cuotas de un préstamo a plazo del mismo prestamista
  -- (6b: sea cual sea la respuesta —también la que entra con su porqué—: la tarjeta de una línea no ofrece «Recordarlo», y lo
  -- dice fn_bandeja_leer con `no_recordar`)
  if (p_accion = 'prestamo' and coalesce(p_datos->>'linea', '') = 'true') or fn_bandeja_prestamista(m.desc_norm)->>'por' = 'linea' then
    return null;
  end if;
  case p_accion
    when 'gasto' then
      t := jsonb_strip_nulls(jsonb_build_object(
             'cuenta', p_datos->>'cuenta',
             'obra', case when (select k.regla_obra from cuentas k where k.codigo = p_datos->>'cuenta') = 'obligatoria' then 'dia' end));
      v_txt := format('%s → %s%s', c->>'nombre', fn_bandeja_cuenta_llana(p_datos->>'cuenta'),
                      case when t ? 'obra' then ' (la obra, la del día de la cuadrilla; si no, te la pregunto)' else '' end);
    when 'personal' then
      t := '{}'::jsonb;
      v_txt := format('%s → es tuyo, no de la empresa', c->>'nombre');
    when 'cobro', 'anticipo' then
      select min(x->>'proyecto_id') into v_pid from jsonb_array_elements(coalesce(p_datos->'facturas', '[]'::jsonb)) x
      having count(distinct x->>'proyecto_id') = 1;
      v_pid := coalesce(p_datos->>'proyecto_id', v_pid);
      if v_pid is null then
        return null;   -- cobró facturas de varias obras: no hay un cliente que recordar
      end if;
      t := jsonb_build_object('proyecto_id', v_pid);
      v_txt := format('%s → paga la obra %s', c->>'nombre', coalesce((select p.nombre from proyectos p where p.id = v_pid), v_pid));
      p_accion := 'cobro';
    when 'prestamo' then
      t := jsonb_strip_nulls(jsonb_build_object('prestamo_id', p_datos->>'prestamo_id', 'prestamista', p_datos->>'prestamista',
                                                'cuenta', p_datos->>'cuenta'));
      v_txt := format('%s → dinero de un préstamo (%s)', c->>'nombre', coalesce(p_datos->>'prestamista', 'un prestamista'));
    when 'aporte' then
      t := jsonb_build_object('tipo', p_datos->>'tipo');
      v_txt := format('%s → dinero tuyo a la empresa', c->>'nombre');
    when 'traspaso' then
      t := jsonb_build_object('cuenta', p_datos->>'cuenta');
      v_txt := format('%s → entre tus cuentas (%s)', c->>'nombre', coalesce((select k.nombre from cuentas k where k.codigo = p_datos->>'cuenta'), ''));
    when 'cuadrilla' then
      t := jsonb_build_object('usuario_id', p_datos->>'usuario_id');
      v_txt := format('%s → pago a la cuadrilla', c->>'nombre');
    when 'contratista' then
      t := jsonb_strip_nulls(jsonb_build_object('proveedor_id', p_datos->>'proveedor_id'));
      v_txt := format('%s → pago a un subcontratista (te pregunto la obra)', c->>'nombre');
    else
      t := jsonb_build_object('cuenta', p_datos->>'cuenta');
      v_txt := format('%s → otros ingresos', c->>'nombre');
  end case;
  -- «que entre solo»: solo un comercio, y solo lo que NO lleva obra (un gasto general, o algo personal). Un costo de obra se
  -- PROPONE cada vez con la obra del día: qué obra fue no lo sabe una regla, y de esas compras suele llegar el recibo
  -- (14-dic, C-F30) ni el material a la bodega (13xx): es material de obras, que se decide cada vez
  v_solo := coalesce(p_solo, false) and c->>'clase' = 'comercio'
            and (p_accion = 'personal' or (p_accion = 'gasto' and not (t ? 'obra') and coalesce(t->>'cuenta', '') not like '13%'));
  perform set_config('mx_bandeja.escribe', 'bandeja_memoria', true);
  insert into bandeja_memoria as bm (clave, nombre, clase, accion, datos, texto, solo, activa, origen, creada_por, sugerida, privado, solo_desde)
  values (c->>'clave', c->>'nombre', c->>'clase', p_accion, t, v_txt, v_solo, true,
          case when p_origen in ('grupo', 'dimelo') then p_origen else 'tarjeta' end, v_quien, v_sg,
          -- (el nombre de quien manda o recibe sale de un correo: no va a la IA)
          c->>'clase' in ('zelle_a', 'zelle_de', 'deposito')
          and concat_ws(' ', m.descripcion, m.memo) ~ '[[:alnum:]._%+-]+@[[:alnum:].-]+\.[[:alpha:]]{2,}',
          case when v_solo then clock_timestamp() end)
  on conflict (clave) do update
     set accion = excluded.accion, datos = excluded.datos, texto = excluded.texto, nombre = excluded.nombre, clase = excluded.clase,
         sugerida = excluded.sugerida, privado = excluded.privado,
         -- (lo que ya entraba solo sigue entrando solo si la acción es la misma; si cambia, hay que volver a decirlo)
         solo = excluded.solo or (bm.solo and bm.accion = excluded.accion and bm.datos = excluded.datos and p_solo is null
                                  and not (excluded.datos ? 'obra')),
         -- (desde cuándo: si ya entraba solo con esto mismo, desde entonces; si se enciende ahora, desde ahora)
         solo_desde = case when bm.solo and bm.accion = excluded.accion and bm.datos = excluded.datos and not (excluded.datos ? 'obra')
                                and (excluded.solo or p_solo is null) then coalesce(bm.solo_desde, clock_timestamp())
                           when excluded.solo then clock_timestamp() end,
         activa = true, origen = excluded.origen, cambiada_por = v_quien, cambiada_el = now()
  returning * into r;
  perform set_config('mx_bandeja.escribe', '', true);
  return jsonb_strip_nulls(jsonb_build_object(
    'clave', r.clave, 'nombre', r.nombre, 'texto', r.texto, 'solo', r.solo,
    'solo_no', case when coalesce(p_solo, false) and not r.solo
                    then case when t ? 'obra' then 'Lo que va a una obra no entra solo: te lo propongo cada vez con la obra del día.'
                              when coalesce(t->>'cuenta', '') like '13%' then 'El material a la bodega no entra solo: te lo pregunto cada vez.'
                              else 'Solo los cargos de un comercio (un gasto general o algo personal) pueden entrar solos.' end end));
end $$;
revoke execute on function public.fn_bandeja_recordar(uuid, text, jsonb, boolean, text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_recordar(uuid, text, jsonb, boolean, text) to authenticated;
comment on function public.fn_bandeja_recordar(uuid, text, jsonb, boolean, text) is 'c17: guarda en bandeja_memoria lo que Edgar dijo de la contraparte de ese movimiento (la plantilla de la acción, sin obra fija ni factura); «solo» únicamente para un comercio con un gasto que no lleva obra o con algo personal. Nulo si la contraparte no dice quién, si es un procesador de tarjetas (cobra por muchos clientes) o si la acción no se recuerda.';

create or replace function public.fn_bandeja_puerta(p_movimiento uuid, p_accion text, p_datos jsonb, p_motivo text default null)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  d       jsonb := coalesce(p_datos, '{}'::jsonb);
  m       movimientos_banco;
  x       jsonb;
  v_args  jsonb;
  v_fn    text;
  v_sql   text;
  v_res   jsonb;
  p       text;
begin
  perform fn_bandeja_quien();
  select * into m from movimientos_banco where id = p_movimiento;
  case p_accion
    when 'gasto' then
      -- (14-dic, C-F30) REPARTIDO ENTRE OBRAS: una línea por obra, con su parte (ya validadas: suman el cargo al centavo)
      if jsonb_typeof(d->'partes') = 'array' then
        return fn_banco_clasificar(m.id, (select jsonb_agg(jsonb_build_object('cuenta', d->>'cuenta', 'proyecto_id', t.a->>'proyecto_id',
                                                                              'monto', t.a->>'monto') order by t.n)
                                            from jsonb_array_elements(d->'partes') with ordinality as t(a, n)), p_motivo);
      end if;
      return fn_banco_clasificar(m.id, jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
               'cuenta', d->>'cuenta', 'proyecto_id', d->>'proyecto_id'))), p_motivo);
    when 'personal' then
      return fn_banco_clasificar(m.id, jsonb_build_array(jsonb_build_object('cuenta', '3200')), p_motivo);
    when 'cobro' then
      -- cada factura: lo que va a lo que se le debe y, si lo hay, lo que va a su retención
      select jsonb_agg(z.a order by z.n, z.k) into v_args
        from (select t.n, 1 as k,
                     jsonb_build_object('factura_id', (t.a->>'id')::bigint,
                                        'monto', ((t.a->>'monto')::numeric - coalesce((t.a->>'retencion')::numeric, 0))::text) as a
                from jsonb_array_elements(d->'facturas') with ordinality as t(a, n)
               where (t.a->>'monto')::numeric - coalesce((t.a->>'retencion')::numeric, 0) > 0
              union all
              select t.n, 2, jsonb_build_object('factura_id', (t.a->>'id')::bigint, 'monto', t.a->>'retencion', 'es_retencion', true)
                from jsonb_array_elements(d->'facturas') with ordinality as t(a, n)
               where coalesce((t.a->>'retencion')::numeric, 0) > 0) z;
      if d ? 'comision' then
        v_args := v_args || jsonb_build_array(jsonb_build_object('comision', d->>'comision'));
      end if;
      return fn_banco_cobrar(m.id, v_args, p_motivo);
    when 'anticipo' then
      return fn_banco_cobrar(m.id, jsonb_build_array(jsonb_build_object('proyecto_id', d->>'proyecto_id', 'monto', m.monto::text)), p_motivo);
    when 'prestamo', 'aporte', 'otro_ingreso' then
      -- (sexta vuelta) el pago de una línea de crédito con intereses: lo que baja la deuda a su cuenta y los intereses a su gasto
      -- (las dos líneas suman el cargo al centavo; si todo fue de intereses, una sola)
      if p_accion = 'prestamo' and m.monto < 0 and coalesce(fn_bandeja_num(d->>'interes'), 0) > 0 then
        return fn_banco_clasificar(m.id, case when fn_bandeja_num(d->>'interes') >= abs(m.monto)
                 then jsonb_build_array(jsonb_build_object('cuenta', d->>'cuenta_interes'))
                 else jsonb_build_array(
                        jsonb_build_object('cuenta', d->>'cuenta', 'monto', (abs(m.monto) - fn_bandeja_num(d->>'interes'))::text),
                        jsonb_build_object('cuenta', d->>'cuenta_interes', 'monto', fn_bandeja_num(d->>'interes')::text)) end, p_motivo);
      end if;
      return fn_banco_clasificar(m.id, jsonb_build_array(jsonb_build_object('cuenta', d->>'cuenta')), p_motivo);
    when 'traspaso' then
      return fn_banco_transferencia(m.id, d->>'cuenta', p_motivo);
    when 'cuadrilla' then
      execute 'select public.fn_jornal_pago($1)'
        using jsonb_build_object('movimiento_id', m.id, 'usuario_id', d->>'usuario_id') into v_res;
      return v_res;
    when 'contratista' then
      return fn_banco_clasificar(m.id, jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
               'cuenta', '5200', 'proyecto_id', d->>'proyecto_id',
               'tercero_tipo', case when d ? 'proveedor_id' then 'proveedor' end, 'tercero_id', d->>'proveedor_id'))), p_motivo);
    when 'banco' then
      -- la opción de c6, TAL CUAL la guardó (la huella ya se comprobó al validar): su puerta y sus argumentos; de fuera solo
      -- entran los datos que ella misma pide (el capital y el interés de una cuota) y el motivo
      x := m.propuesta->'opciones'->((d->>'opcion')::int);
      v_fn := x->>'llamar';
      v_args := coalesce(x->'args', '{}'::jsonb) || jsonb_build_object('p_movimiento', m.id);
      foreach p in array fn_bandeja_opcion_pide(x) loop
        if p not in ('p_motivo', 'p_notas', 'p_partidas.motivo') then
          v_args := v_args || jsonb_build_object(p, btrim(d->'campos'->>p));
        end if;
      end loop;
      if p_motivo is not null then
        if v_fn = 'fn_banco_pagar_proveedor' then
          v_args := v_args || jsonb_build_object('p_partidas', jsonb_build_object(
                      'motivo', p_motivo,
                      'partidas', case when jsonb_typeof(v_args->'p_partidas') = 'array' then v_args->'p_partidas'
                                       else v_args->'p_partidas'->'partidas' end));
        else
          v_args := v_args || jsonb_build_object(case when v_fn = 'fn_banco_cobrar' then 'p_notas' else 'p_motivo' end, p_motivo);
        end if;
      end if;
      select format('select public.%I(%s)', pr.proname,
                    string_agg(format('%I => %s', a.nombre,
                                      case when a.tipo = 'jsonb'::regtype::oid then format('($1->%L)', a.nombre)
                                           else format('($1->>%L)::%s', a.nombre, a.tipo::regtype) end), ', ' order by a.i))
        into v_sql
        from pg_proc pr
        cross join lateral (select n.nombre, t.tipo, n.i
                              from unnest(pr.proargnames) with ordinality as n(nombre, i)
                              join unnest(pr.proargtypes::oid[]) with ordinality as t(tipo, i) using (i)) a
       where pr.pronamespace = 'public'::regnamespace and pr.proname = v_fn and v_fn = any (fn_bandeja_puertas())
         and v_args ? a.nombre
       group by pr.oid, pr.proname
       limit 1;
      if v_sql is null then
        raise exception using errcode = 'MX008', message = 'Esa opción se contesta en «Más opciones».';
      end if;
      execute v_sql using v_args into v_res;
      return v_res;
    else
      raise exception using errcode = '22023', message = 'Esa acción no tiene puerta.';
  end case;
end $$;
revoke execute on function public.fn_bandeja_puerta(uuid, text, jsonb, text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_puerta(uuid, text, jsonb, text) to authenticated;
comment on function public.fn_bandeja_puerta(uuid, text, jsonb, text) is 'c17: llama a la puerta de c6 (o de c10) de una acción ya validada, con el motivo que se le dé (o ninguno). Lo que la puerta rechace, lo lanza. La usa fn_bandeja_hacer; por sí sola no deja rastro.';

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
  v_topes  jsonb := '{}'::jsonb;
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
    -- (14-dic, C-F30) repartir entre obras es de un cargo: sus partes suman ESE cargo
    if d0 ? 'partes' then
      raise exception using errcode = '22023', message = 'Repartir entre obras se hace cargo por cargo, en su tarjeta: las partes suman ese cargo.';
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
          -- (14-dic, C-F30) y solo si el cargo cabe en esa obra (el tope de sensatez): lo que cada obra puede llevar se lee una vez
          -- por obra en cada llamada (revisión: con la cuenta a la que va; el pago a un subcontratista, 5200, no se compara con el
          -- presupuesto de material)
          if v_ono is null then
            if not (v_topes ? (ob->>'proyecto_id')) then
              v_topes := v_topes || fn_bandeja_obra_topes(array[ob->>'proyecto_id']);
            end if;
            v_ono := fn_bandeja_obra_cabe(ob->>'proyecto_id', m.monto, case when p_accion = 'contratista' then '5200' else d0->>'cuenta' end,
                                          v_topes);
          end if;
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
      -- (C-F30: lo que acaba de entrar a esa obra cuenta para el tope de los siguientes cargos de esta llamada)
      if not v_lote and d ? 'proyecto_id' and v_topes ? (d->>'proyecto_id') then
        v_topes := jsonb_set(v_topes, array[d->>'proyecto_id'], (v_topes->(d->>'proyecto_id')) || jsonb_build_object(
                     'gastado', coalesce(fn_bandeja_num(v_topes->(d->>'proyecto_id')->>'gastado'), 0) + abs(m.monto),
                     'gastado_material', coalesce(fn_bandeja_num(v_topes->(d->>'proyecto_id')->>'gastado_material'), 0)
                                         + case when coalesce(d->>'cuenta', '') like '51%' then abs(m.monto) else 0 end));
      end if;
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
  v_no     boolean;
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
                 -- (C-F30: y el material en bodega, la cuenta de esa categoría, que la validación ya admite)
                 where k.tipo in ('costo', 'gasto', 'otro_gasto') or k.codigo ~ '^15'
                       or k.codigo = (select c3.cuenta from fn_bandeja_cat() c3 where c3.clave = 'bodega')),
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
  -- (14-dic, C-F30) ni la obra en la que el cargo no cabe (el tope de sensatez: fn_bandeja_obra_cabe), la del día o la de la visita
  -- (revisión: lo más estricto, como si fuera material —5100—: todavía no se sabe qué es, y la IA puede ponerlo como material en esa
  -- obra. Si es el pago a un subcontratista, sin la obra la IA la pide: Edgar la elige)
  v_od := fn_bandeja_obra_del_dia(coalesce(m.fecha_transaccion, m.fecha));
  v_t := m.propuesta->>'texto';
  if m.monto < 0 and (v_od is not null or position(' Obra propuesta: ' in coalesce(v_t, '')) > 0) then
    v_no := fn_bandeja_obra_dia_no(m.id, jsonb_build_object('c', c)) is not null;
    if v_no or (v_od is not null and fn_bandeja_obra_cabe(v_od->>'proyecto_id', m.monto, '5100') is not null) then
      v_od := null;
    end if;
    v_i := position(' Obra propuesta: ' in coalesce(v_t, ''));
    if v_i > 0 and (v_no or fn_bandeja_obra_cabe(m.propuesta->'obra'->>'proyecto_id', m.monto, '5100') is not null) then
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
  -- (14-dic, C-F30) LO QUE CADA OBRA PUEDE LLEVAR (su contrato, su presupuesto de material y lo ya gastado), una vez por llamada
  -- para todas: el tope de sensatez de cada compra que se le propondría (fn_bandeja_obra_cabe). Las de esos días y las que están en
  -- marcha (la de una visita o la firme de la IA de antes también se miran: sin ellas aquí, cada tarjeta las leería otra vez)
  ctx := ctx || jsonb_build_object('topes', fn_bandeja_obra_topes(array(select e.value->>'id' from jsonb_each(v_dias) e
                                                                        union
                                                                        select pj.id from proyectos pj where pj.estado in ('aprobado', 'ejecucion', 'pausa'))));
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
      -- cuadrilla y el grupo nunca decía falta_obra (la revisión de C-F30 le había puesto solo el tope). Ahora nulo es «no la
      -- miró»: se mira aquí, con lo que ya se leyó una vez por grupo (lo ya registrado de su contraparte, «se repite cada mes»)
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
          -- (14-dic, C-F30) y si cabe en esa obra (el tope de sensatez), como lo mirará el grupo (con la cuenta de lo que la
          -- tarjeta recomienda: el pago a un subcontratista, 5200; otra cosa, o sin recomendación, no se sabe qué es: su contrato.
          -- Si Edgar decide el grupo como material, el grupo lo mira con esa cuenta y deja el que no cabe, diciendo por qué)
          if v_ono is null then
            v_ono := fn_bandeja_obra_cabe(v_odia->>'id', (x->>'monto')::numeric,
                                          case rec->>'accion' when 'gasto' then rec->'datos'->>'cuenta' when 'contratista' then '5200' end,
                                          ctx->'topes');
          end if;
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

create or replace function public.fn_bandeja_control()
returns table (orden int, control text, nivel text, ok boolean, filas bigint, esperadas bigint, detalle text)
language sql stable
set search_path = public, pg_temp
as $$
  with ve as (select current_user not in ('authenticated', 'anon', 'service_role') or coalesce(es_dueno(), false) as si),
       cfg as (select * from bandeja_config where id = 1),
       vivo as (select h.*, mb.estado as mov_estado, mb.asiento_id as mov_asiento, mb.descripcion, mb.fecha, mb.desc_norm
                  from bandeja_hechos h left join movimientos_banco mb on mb.id = h.movimiento_id
                 where h.deshecho_el is null)
  select z.orden, z.control, z.nivel, z.ok, z.filas, z.esperadas, z.detalle
    from ve
    cross join lateral (
      select 10 as orden, 'bandeja: la configuración (una fila)'::text as control, 'cuadre'::text as nivel,
             (select count(*) from cfg) = 1 as ok, (select count(*) from cfg) as filas, 1::bigint as esperadas,
             case when (select count(*) from cfg) <> 1 then 'falta la fila de bandeja_config: vuelve a pegar c17-bandeja.sql' end as detalle
      union all
      -- 20: lo que entró solo es SOLO lo permitido: un cargo de un comercio, de algo personal o de un gasto que NO lleva obra,
      --     y que no va a un prestamista (el tope de entonces no se sabe: se mira el máximo que la tabla deja poner)
      select 20, 'bandeja: nada entró solo fuera de lo permitido', 'cuadre', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → deshazlo en la Bandeja (Registrado solo → Deshacer) y avisa' end
        from (select count(*) as n, left(string_agg(format('%s %s «%s»', v.fecha, v.monto, coalesce(v.descripcion, '')), '; '), 1200) as d
                from vivo v
               where v.solo
                 and (v.monto >= 0 or v.accion not in ('gasto', 'personal') or coalesce(v.memoria_clave, '') not like 'C:%'
                      or abs(v.monto) > 5000 or v.datos ? 'proyecto_id'
                      -- (14-dic, C-F30) ni lo repartido entre obras, ni el material a la bodega
                      or v.datos ? 'partes' or coalesce(v.datos->>'cuenta', '') like '13%'
                      or (v.accion = 'gasto'
                          and (select k.regla_obra from cuentas k where k.codigo = v.datos->>'cuenta') = 'obligatoria')
                      -- (cuarta vuelta) ni lo que el banco dice que va a un prestamista: la cuota de un préstamo
                      or fn_bandeja_prestamista(v.desc_norm) is not null)) t
      union all
      -- 30: una propuesta del «Dímelo» aprobada tiene su registro
      select 30, 'bandeja: cada propuesta aprobada del «Dímelo» tiene su registro', 'cuadre', t.n = 0, t.n, 0,
             case when t.n > 0 then format('%s propuesta(s) aprobada(s) sin su registro en bandeja_hechos', t.n) end
        from (select count(*) as n from bandeja_dimelo q
               where q.estado = 'aprobada' and not exists (select 1 from bandeja_hechos h where h.id = q.hecho_id)) t
      union all
      -- 40: permisos: ninguna función de la capa es SECURITY DEFINER, las tablas con RLS, y anon no ejecuta nada
      select 40, 'bandeja: permisos (sin SECURITY DEFINER, RLS, nada para anon)', 'cuadre', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → vuelve a pegar c17-bandeja.sql' end
        from (select count(*) as n, left(string_agg(x.que, '; '), 1200) as d
                from (select 'SECURITY DEFINER: ' || p.proname as que
                        from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%' and p.prosecdef
                      union all
                      select 'anon ejecuta ' || p.proname
                        from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%'
                         and has_function_privilege('anon', p.oid, 'execute')
                      union all
                      select 'la API ejecuta ' || p.proname
                        from pg_proc p where p.pronamespace = 'public'::regnamespace
                         and p.proname in ('fn_bandeja_dimelo_contexto', 'fn_bandeja_dimelo_guardar', 'fn_bandeja_solo_programado',
                                           'fn_bandeja_precondiciones', 'fn_bandeja_guarda', 'fn_bandeja_sin_datos', 'fn_bandeja_sin_datos_jsonb',
                                           'fn_bandeja_freno_c8')
                         and (has_function_privilege('authenticated', p.oid, 'execute') or has_function_privilege('service_role', p.oid, 'execute'))
                      union all
                      select 'sin RLS: ' || k.relname
                        from pg_class k where k.relnamespace = 'public'::regnamespace
                         and k.relname in ('bandeja_config', 'bandeja_memoria', 'bandeja_dimelo', 'bandeja_hechos') and not k.relrowsecurity
                      union all
                      select 'anon lee ' || k.relname
                        from pg_class k where k.relnamespace = 'public'::regnamespace
                         and k.relname in ('bandeja_config', 'bandeja_memoria', 'bandeja_dimelo', 'bandeja_hechos')
                         and (has_table_privilege('anon', k.oid, 'select') or has_table_privilege('service_role', k.oid, 'select'))) x) t
      union all
      -- 45 (C-F3): la puerta de la IA de antes (c8: fn_contador_clasificar) trae el candado del prestamista: pregunta a
      --     fn_bandeja_freno_c8 antes de registrar. Si alguien vuelve a pegar una c8-contador.sql anterior al 5-dic, el candado
      --     se va sin avisar (la pantalla seguiría sin pintar el botón solo mientras la Bandeja nueva cargue): aquí se ve
      select 45, 'bandeja: el freno del prestamista está también en la puerta de la IA de antes', 'cuadre', t.ok, case when t.ok then 0 else 1 end, 0,
             case when not t.ok then 'fn_contador_clasificar (c8) no pregunta a fn_bandeja_freno_c8: la cuota de un préstamo puede entrar '
                                     'entera como un gasto por «Según la IA · ✓ Así es» → pega la c8-contador.sql de hoy (o el arreglo '
                                     'docs/conta/arreglos/2026-12-05-freno-prestamista.sql)' end
        from (select coalesce((select p.prosrc ~ 'fn_bandeja_freno_c8\(\$1, \$2\)'
                                 from pg_proc p
                                where p.oid = to_regprocedure('public.fn_contador_clasificar(uuid,uuid,jsonb,text,boolean,uuid)')), false)
                     and to_regprocedure('public.fn_bandeja_freno_c8(uuid,jsonb)') is not null as ok) t
      union all
      -- 50: una regla «que entre solo» es de un comercio, y de algo personal o de un gasto que no lleva obra (lo impide la
      --     tabla, salvo la regla de la cuenta, que puede cambiar después; aquí se ve)
      select 50, 'bandeja: las reglas «que entre solo» son de comercios y no llevan obra', 'cuadre', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → apágala en la Bandeja (Lo que recuerdo)' end
        from (select count(*) as n, left(string_agg(bm.clave, '; '), 600) as d
                from bandeja_memoria bm
               where bm.solo and not (bm.clase = 'comercio' and bm.accion in ('gasto', 'personal') and not (bm.datos ? 'obra')
                                      -- (C-F30: ni el material a la bodega)
                                      and coalesce(bm.datos->>'cuenta', '') not like '13%'
                                      and (bm.accion = 'personal'
                                           or (select k.regla_obra from cuentas k where k.codigo = bm.datos->>'cuenta') is distinct from 'obligatoria'))) t
      union all
      -- 60 (aviso): lo registrado que alguien des-casó por otro lado (sigue marcado como hecho)
      select 60, 'bandeja: lo registrado sigue como se dejó', 'aviso', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → se des-casó fuera de la Bandeja: vuelve a contestarlo allí' end
        from (select count(*) as n, left(string_agg(format('%s %s «%s»', v.fecha, v.monto, coalesce(v.descripcion, '')), '; '), 1200) as d
                from vivo v
               where v.mov_estado is null or v.mov_estado = 'pendiente' or v.mov_asiento is distinct from v.asiento_id) t
      union all
      -- 65 (aviso): lo registrado cuyo recibo llegó después y espera a Edgar (el gasto está dos veces hasta que diga; c6 lo
      --     tiene en rojo en su control: aquí se dice dónde se contesta)
      select 65, 'bandeja: ningún recibo esperando por lo ya registrado', 'aviso', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → abre la Bandeja: salen arriba con «Es su recibo» / «Es otra compra»' end
        from (select count(*) as n, left(string_agg(format('%s %s «%s»', mb.fecha, mb.monto, coalesce(mb.descripcion, '')), '; '), 1200) as d
                from movimientos_banco mb
               where mb.estado = 'casado' and mb.propuesta->>'motivo' = 'llego_su_ticket') t
      union all
      -- 70 (aviso): dinero de un préstamo registrado sin que el préstamo esté dado de alta
      select 70, 'bandeja: los préstamos recibidos están dados de alta', 'aviso', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → da de alta el préstamo con su contrato (fn_prestamo_guardar, en el SQL Editor): sin eso sus cuotas no se reparten entre capital e intereses' end
        from (select count(*) as n, left(string_agg(format('%s %s de %s', v.fecha, v.monto, coalesce(v.datos->>'prestamista', '?')), '; '), 800) as d
                from vivo v
               where v.accion = 'prestamo' and not (v.datos ? 'prestamo_id') and not (v.datos ? 'linea')
                 and not exists (select 1 from prestamos p
                                  where position(upper(btrim(p.prestamista)) in upper(coalesce(v.datos->>'prestamista', '¿'))) > 0
                                     or position(upper(btrim(coalesce(v.datos->>'prestamista', '¿'))) in upper(p.prestamista)) > 0)) t
      union all
      -- 80 (aviso): la tarea que registra sola falló la última vez
      select 80, 'bandeja: la tarea que registra sola', 'aviso', (select (c.solo_ultimo->>'error') is null from cfg c), 0, 0,
             (select 'la última corrida falló: ' || (c.solo_ultimo->>'error') from cfg c where c.solo_ultimo ? 'error')
      union all
      -- 90 (aviso): lo de la IA (c8) que sigue pendiente en un movimiento que la Bandeja ya registró (la pantalla lo cierra
      --     al abrirse, y la tarea lo suyo; si queda, el cierre del mes lo cuenta como «esperando tu toque»)
      select 90, 'bandeja: ninguna propuesta de la IA abierta en lo ya registrado', 'aviso', t.n = 0, t.n, 0,
             case when t.n > 0 then format('%s propuesta(s) de la IA siguen pendientes en movimientos que ya se registraron desde la Bandeja → abre la Bandeja con el código del teléfono: se cierran solas', t.n) end
        from (select count(*) as n from contador_propuestas q
               where q.estado = 'pendiente'
                 and exists (select 1 from vivo v where v.movimiento_id = q.movimiento_id and v.mov_estado is distinct from 'pendiente'
                                                    and v.mov_estado is not null)) t
    ) z
   where ve.si
$$;
revoke execute on function public.fn_bandeja_control() from public, anon, service_role;
grant  execute on function public.fn_bandeja_control() to authenticated;
comment on function public.fn_bandeja_control() is 'c17: el control de la Bandeja nueva: la configuración, que nada entró solo fuera de lo permitido (nunca algo de obra), que cada propuesta aprobada tiene su registro, los permisos, que la puerta de la IA de antes trae el freno del prestamista (45, C-F3) y las reglas «que entre solo» (cuadres), y lo registrado que se des-casó por fuera, los recibos que llegaron después y esperan, los préstamos sin dar de alta, la tarea y lo de la IA que quedó abierto en lo ya registrado (avisos).';

-- ---------------------------------------------------------------------
-- 3 · LO QUE SE COMPRUEBA EN LA BASE (solo lee). Si algo no sale como se
--     espera, para con MX000 y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
do $$
declare
  v_filas text[] := '{}';
  v_ya    boolean := current_setting('mx_to.ya', true) = 'ya';
  v_x     text;
  v_h     text;
  v_mal   text := '';
  v_l     jsonb;
  v_n     int;
  v_t     int;
  v_bod   text;
  c_activa constant text[] := array['aprobado', 'ejecucion', 'pausa'];
  c_hoy constant text[][] := array[
    array['fn_bandeja_version()', '8d2ca49752df71f6ae8e185c07e0f901'],
    array['fn_bandeja_cat()', 'bddd1c07d498deda17877e80159dc4ab'],
    array['fn_bandeja_cuenta_llana(text)', 'd2e5db8978f46b8ee6b40a8f083beae6'],
    array['fn_bandeja_obra_topes(text[])', '2a308cc95c9e7c5dd161601c741a3ade'],
    array['fn_bandeja_obra_cabe(text,numeric,text,jsonb)', '530ec5cc3144fc6d19532688e5d8c4bc'],
    array['fn_bandeja_cuenta_prov(jsonb)', '2f95de9e7c1fd271bc26adf50d714cdf'],
    array['fn_bandeja_grande(uuid)', '5ae1ea563b6bab834a55e27697408d05'],
    array['fn_bandeja_validar(uuid,text,jsonb)', '32c06365512fe95324ddbb604a7c52d9'],
    array['fn_bandeja_recordar(uuid,text,jsonb,boolean,text)', 'a573b42b110a8a0f2035cd36fb853933'],
    array['fn_bandeja_puerta(uuid,text,jsonb,text)', 'e98a687d3e807a8c309495bdbd552791'],
    array['fn_bandeja_hacer(uuid,text,jsonb,jsonb)', 'ee51866c1c862cc4897c8908122a3043'],
    array['fn_bandeja_recomendar(uuid,jsonb)', '106c692adc84873cd478852fb66096cf'],
    array['fn_bandeja_grupo(text,text,jsonb,jsonb)', 'e37619e9474dd76282c29b0e0de581ed'],
    array['fn_bandeja_dimelo_contexto(uuid,uuid,text)', 'd099dd5f7800953fb8ea14fb77135f9d'],
    array['fn_bandeja_leer(jsonb)', 'ae4932bd800fc521968d20b6f8c60114'],
    array['fn_bandeja_control()', 'a48f7f10054b4b891f2dccc8c1130070']];
begin
  if public.fn_bandeja_version() is distinct from 2026121403 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic NO se aplicó, no se tocó nada: la marca de la Bandeja quedó en %s, y es 2026121403.',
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
  -- DEFINER; y cada función de la Bandeja lleva su comentario. Lo que el «Dímelo» le da a la IA no es de nadie por la API (lo
  -- llama la función de borde por dentro): sigue igual
  select string_agg(p.proname, ', ' order by p.proname) into v_x
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace
     and ((p.proname like 'fn\_bandeja\_%'
           and (p.prosecdef or has_function_privilege('anon', p.oid, 'execute') or has_function_privilege('service_role', p.oid, 'execute')
                or coalesce(obj_description(p.oid, 'pg_proc'), '') not like 'c17: %'))
          or (p.oid = any (select to_regprocedure('public.' || c_hoy[i][1]) from generate_subscripts(c_hoy, 1) i)
              and has_function_privilege('authenticated', p.oid, 'execute')
                  is distinct from (p.proname <> 'fn_bandeja_dimelo_contexto')));
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic NO se aplicó, no se tocó nada: los permisos no quedaron como deben (%s).', left(v_x, 400));
  end if;
  v_filas := v_filas || case when v_ya
    then 'ok: ya tenía este arreglo (la Bandeja de la marca 2026121403): no cambió nada, y se comprobó otra vez'
    else 'ok: la marca de la Bandeja es 2026121403' end::text;
  -- LA BANDEJA SE LEE como siempre (una lectura corta: las primeras tarjetas, sin registrar nada)
  v_l := public.fn_bandeja_leer('{"max": 3, "ms": 1500}');
  if v_l is null or (v_l->>'version')::bigint is distinct from 2026121403 or jsonb_typeof(v_l->'tarjetas') is distinct from 'object' then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 14-dic NO se aplicó, no se tocó nada: la Bandeja no se pudo leer después de pegarlo. Avisa.';
  end if;
  v_filas := v_filas || format('ok: la Bandeja se lee como siempre (%s movimientos esperando)', (select count(*) from jsonb_object_keys(v_l->'tarjetas')))::text;
  -- EL TOPE, sin registrar nada: las obras en marcha y cuántas tienen en su ficha con qué compararlo (el contrato, o el presupuesto
  -- de material)
  select count(*) into v_t from public.proyectos p where p.estado = any (c_activa);
  if to_regclass('public.finanzas_proyecto') is not null then
    execute $q$ select count(*) from public.proyectos p join public.finanzas_proyecto f on f.proyecto_id = p.id
                 where p.estado = any ($1) and (f.contrato > 0 or f.presupuesto_materiales > 0) $q$ into v_n using c_activa;
  else
    v_n := 0;
  end if;
  v_filas := v_filas || (case when v_ya then 'ok: ya tenía el tope de la obra: ' else 'ok: ' end
    || case when v_t = 0
            then 'ahora no tienes obras en marcha; cuando las haya, la Bandeja mirará la ficha de cada una (su contrato, o su presupuesto de material) antes de proponerla para un cargo'
            when v_n = 0
            then format('ninguna de tus %s obras en marcha tiene en su ficha el contrato ni el presupuesto de material: la Bandeja no tiene con qué compararlo y te las propone como siempre. Con el contrato puesto en la ficha, ya no te propondrá una obra para un cargo que no cabe en ella', v_t)
            else format('de tus %s obras en marcha, %s %s en su ficha el contrato o el presupuesto de material: en %s, la Bandeja ya no te propone la obra para un cargo que no cabe en ella (te dice por qué y, si es una compra, te ofrece repartirla entre obras o, si es material para tenerlo, la bodega; el pago a un subcontratista solo se compara con el contrato)%s',
                        v_t, v_n, case when v_n = 1 then 'tiene' else 'tienen' end, case when v_n = 1 then 'esa' else 'esas' end,
                        case when v_t - v_n = 1 then '. En la otra no tiene con qué compararlo y te la propone como siempre'
                             when v_t > v_n then format('. En las otras %s no tiene con qué compararlo y te las propone como siempre', v_t - v_n)
                             else '' end) end)::text;
  -- «MATERIAL EN BODEGA»: si está en el plan de cuentas (y se puede usar)
  select c.cuenta into v_bod
    from public.fn_bandeja_cat() c join public.cuentas k on k.codigo = c.cuenta
   where c.clave = 'bodega' and k.imputable and coalesce((to_jsonb(k)->>'activa')::boolean, true);
  v_filas := v_filas || case when v_bod is not null
    then 'ok: «Material en bodega» está en tu plan de cuentas: sale en esos cargos y en «Más opciones» (Costo de obra), y nunca entra solo'
    else 'ok: «Material en bodega» no está en tu plan de cuentas (o no se puede usar): esa salida no sale; «Repartir entre obras» sí' end::text;
  -- LO QUE YA ESTÁ EN EL LIBRO POR SUS RECIBOS: los cargos que esperan con la opción de pagar la cuenta de un proveedor al que se le debe
  select count(*) into v_n
    from public.movimientos_banco mb
   where mb.estado = 'pendiente' and mb.monto < 0
     and exists (select 1 from public.fn_bandeja_cuenta_prov(mb.propuesta->'opciones'));
  v_filas := v_filas || case when v_n = 0
    then 'ok: ningún cargo que espera en la Bandeja tiene ahora la opción de pagar la cuenta de un proveedor al que le debes recibos; cuando lo haya, la Bandeja te avisará para que ese material no quede dos veces en el libro'
    else format('ok: %s %s que espera%s en la Bandeja %s también la opción de pagar la cuenta de un proveedor al que le debes recibos ya subidos: en %s, la Bandeja te avisa para que ese material no quede dos veces en el libro',
                v_n, case when v_n = 1 then 'cargo' else 'cargos' end, case when v_n = 1 then '' else 'n' end,
                case when v_n = 1 then 'tiene' else 'tienen' end, case when v_n = 1 then 'él' else 'ellos' end) end::text;
  -- nada de lo guardado cambió
  execute current_setting('mx_to.foto_sql') into v_x;
  if current_setting('mx_to.foto', true) is distinct from v_x then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 14-dic NO se aplicó, no se tocó nada: algo de lo guardado cambió mientras se pegaba (un movimiento, un '
                'asiento, lo que recuerdas). Pégalo otra vez con la app cerrada.';
  end if;
  v_filas := v_filas || 'ok: nada de lo guardado cambió al pegar: los movimientos del banco, los asientos, lo ya contestado, lo que recuerdas y las propuestas de la IA siguen como estaban'::text;
  -- los cuadres de la Bandeja: los mismos que antes de pegar (si alguno ya estaba en rojo, no es de este arreglo)
  select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') into v_x
    from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok;
  if v_x is distinct from current_setting('mx_to.cuadres', true) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 14-dic NO se aplicó, no se tocó nada: algún cuadre de la Bandeja cambió al pegarlo (antes en rojo: %s; '
                       'después: %s).', coalesce(nullif(current_setting('mx_to.cuadres', true), ''), 'ninguno'), coalesce(nullif(v_x, ''), 'ninguno'));
  end if;
  v_filas := v_filas || case when v_x = '' then 'ok: los cuadres de la Bandeja, en verde'
    else 'ok: los cuadres de la Bandeja están igual que antes de pegar. OJO, no es de este arreglo y ya estaba así: en rojo, ' || v_x end::text;
  v_filas := v_filas || 'ok: listo. Falta publicar la app (el aviso del cargo que no cabe, «Repartir entre obras» y «Material en bodega»). No hay que desplegar ninguna función ni tocar «Casar otra vez»'::text;
  perform set_config('mx_to.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_to.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
