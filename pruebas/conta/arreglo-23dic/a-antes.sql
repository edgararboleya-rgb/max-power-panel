-- ---------------------------------------------------------------------
-- 1 · LO QUE SE ESPERA ANTES (solo lee).
-- ---------------------------------------------------------------------
declare
  v_c3  bigint;
  v_c6  bigint;
  v_c17 bigint;
  v_ya  boolean;
  v_h   text;
  v_e   text;
  v_x   text;
  v_f   text := '';
  v_mal text := '';
  v_m17 text := '';
  v_hoy text := '';
  v_nue int := 0;
  v_vie int := 0;
  v_hue text;
  v_ok  boolean;
  v_det text;
  v_per text;
  -- función (con sus argumentos), su huella con lo del 18-dic («-»: es nueva, no estaba), la de hoy, su capa, y cómo quedan sus
  -- permisos (cuatro letras: con permisos de dueño de la base, para quien no tiene sesión, para el dueño con sesión, para el servicio)
  c_esperado constant text[][] := array[
@@ESPERADO@@];
begin
  if to_regprocedure('public.fn_puente_version()') is null or to_regprocedure('public.fn_banco_version()') is null
     or to_regprocedure('public.fn_bandeja_version()') is null then
    raise exception using errcode = 'MX000',
      message = c_no || 'esta base no tiene pegados los puentes, el banco y la Bandeja. Avisa (para quien lo revise: faltan c3-puentes.sql, c6-banco.sql o c17-bandeja.sql).';
  end if;
  v_c3 := public.fn_puente_version(); v_c6 := public.fn_banco_version(); v_c17 := public.fn_bandeja_version();
  v_ya := v_c3 = 2026122301 and v_c6 = 2026122301 and v_c17 in (2026121803, 2026122301);
  if not v_ya and not (v_c3 = 2026120901 and v_c6 = 2026121801 and v_c17 = 2026121803) then
    raise exception using errcode = 'MX000',
      message = c_no || format('esta base no está como se esperaba (los puentes, el banco y la Bandeja tal como quedaron el 18-dic). No pegues tampoco la segunda parte, y avisa. '
                               '(Para quien lo revise: las marcas de los puentes, el banco y la Bandeja son %s, %s y %s, y este arreglo es para 2026120901, 2026121801 y 2026121803. %s)',
                               v_c3, v_c6, v_c17,
                               case when v_c3 > 2026122301 or v_c6 > 2026122301 or v_c17 > 2026122301
                                    then 'Alguna es posterior a este arreglo: va el arreglo hecho para esas marcas, o las capas de hoy enteras.'
                                    when v_c3 < 2026120901 or v_c6 < 2026121801 or v_c17 < 2026121803
                                    then 'Falta pegar antes lo del 18-dic.'
                                    when 2026122001 in (v_c3, v_c6, v_c17)
                                    then 'Tiene una versión intermedia del 20-dic que nunca fue a producción: se pegan c3-puentes.sql, c6-banco.sql (sus tres partes) y c17-bandeja.sql de hoy, enteras y en ese orden.'
                                    else 'Las tres no son de la misma entrega: se pegan c3-puentes.sql, c6-banco.sql (sus tres partes) y c17-bandeja.sql de hoy, enteras y en ese orden.' end);
  end if;
  -- (lo que las funciones de hoy llaman y ya estaba, y las columnas que leen)
  foreach v_x in array array['fn_puente_recibo', 'fn_puente_recibo_candados', 'fn_puente_cuenta_gasto_mal', 'fn_puente_marcar_error', 'fn_puente_plan_no',
                             'fn_puente_aplicar', 'fn_puente_vivo', 'fn_puente_normalizar', 'fn_puente_ultimos4', 'fn_puentes_verificar',
                             'fn_postear_interno', 'fn_reversar_interno', 'fn_banco_tomar', 'fn_banco_asiento_edgar', 'fn_banco_resumen',
                             'fn_banco_marca', 'fn_banco_limpio', 'fn_banco_proc', 'fn_banco_casar_lineas', 'fn_banco_exigir_dueno',
                             'fn_banco_huellas', 'fn_banco_huellas_calcular', 'fn_banco_huellas_sellar', 'fn_banco_control', 'fn_libro_huellas',
                             'fn_libro_huellas_calcular', 'fn_libro_huellas_sellar', 'fn_verificar_cadena', 'fn_bandeja_control', 'fn_fecha_miami',
                             'es_dueno'] loop
    if not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = v_x) then
      v_f := v_f || case when v_f = '' then '' else ', ' end || v_x;
    end if;
  end loop;
  select v_f || case when v_f <> '' and count(*) > 0 then ', ' else '' end || coalesce(string_agg(x.t || '.' || x.c, ', '), '') into v_f
    from (values ('recibos', 'estado'), ('recibos', 'total'), ('recibos', 'fecha'), ('recibos', 'proyecto_id'), ('recibos', 'co'),
                 ('recibos', 'categoria'), ('recibos', 'proveedor'), ('recibos', 'ultimos4'), ('recibos', 'metodo_pago'), ('recibos', 'notas'),
                 ('recibos', 'ruta'), ('recibos', 'contabilizado_en'), ('recibos', 'creado'), ('asientos', 'procedencia'),
                 ('asientos', 'origen_tabla'), ('asientos', 'origen_id'), ('asientos', 'camino'), ('asientos', 'reversa_a'),
                 ('asientos', 'cadena_pos'), ('asientos', 'fecha_contable'), ('asiento_lineas', 'proyecto_id'), ('asiento_lineas', 'co'),
                 ('movimientos_banco', 'fecha_transaccion'), ('movimientos_banco', 'desc_norm'), ('movimientos_banco', 'propuesta'),
                 ('movimientos_banco', 'casado_clase'), ('movimientos_banco', 'asiento_id'), ('mapeo_categoria_recibo', 'confirmado_el'),
                 ('mapeo_categoria_recibo', 'cuenta'), ('puente_documentos', 'codigo'), ('puente_documentos', 'firma'),
                 ('bandeja_config', 'solo'), ('bandeja_hechos', 'deshecho_el'), ('bandeja_memoria', 'activa'), ('banco_casados', 'deshecho_el'),
                 ('tarjetas', 'ultimos4'), ('tarjetas', 'cuenta'), ('conciliaciones', 'fecha_corte'), ('periodos', 'estado'),
                 ('cuentas', 'regla_obra'))
         as x(t, c)
   where not exists (select 1 from information_schema.columns k where k.table_schema = 'public' and k.table_name = x.t and k.column_name = x.c);
  if v_f <> '' then
    raise exception using errcode = 'MX000',
      message = c_no || format('a esta base le falta algo de lo que este arreglo da por hecho. Avisa (para quien lo revise, lo que falta: %s).', v_f);
  end if;
  -- (las huellas de lo que el arreglo cambia: sin espacios ni saltos de línea, para que no dependan de cómo se pegó. Las de los
  -- puentes y el banco las cambia esta parte; las de la Bandeja, la segunda: aquí solo se mira que estén como esa las espera)
  for v_i in 1 .. array_length(c_esperado, 1) loop
    select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) into v_h
      from pg_proc p where p.oid = to_regprocedure('public.' || c_esperado[v_i][1]);
    if c_esperado[v_i][4] = 'c17' then
      v_e := case when v_c17 = 2026122301 then c_esperado[v_i][3] else c_esperado[v_i][2] end;
      if coalesce(v_h, '-') is distinct from v_e then
        v_m17 := v_m17 || format('%s%s', case when v_m17 = '' then '' else ', ' end, c_esperado[v_i][1]);
      end if;
      continue;
    end if;
    v_hoy := v_hoy || case when v_hoy = '' then '' else ';' end || c_esperado[v_i][1] || '=' || c_esperado[v_i][3] || '=' || c_esperado[v_i][5];
    if v_h is null and c_esperado[v_i][2] = '-' then
      v_vie := v_vie + 1;   -- (una función nueva: antes no estaba)
    elsif v_h is null then
      v_mal := v_mal || format('%s%s no está', case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1]);
    elsif v_h = c_esperado[v_i][3] then
      v_nue := v_nue + 1;
    elsif v_h = c_esperado[v_i][2] then
      v_vie := v_vie + 1;
    else
      v_mal := v_mal || format('%s%s (de %s) no es la del 18-dic ni la de hoy (su huella es %s)',
                               case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1], c_esperado[v_i][4], v_h);
    end if;
  end loop;
  if v_mal <> '' then
    raise exception using errcode = 'MX000',
      message = c_no || format('alguna función de los puentes o del banco no es la que dejó su último pegado, y este arreglo la pisaría. Avisa antes de seguir (para quien lo revise: %s; si el cambio es bueno, se pegan las capas de hoy enteras).', v_mal);
  end if;
  -- (el control del banco: el arreglo del 20-dic que lo hizo más rápido no cambia ninguna marca, y después de esta parte ya no
  -- entraría —pide la marca del banco de antes—: tiene que estar pegado. Esta parte no lo toca)
  select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) into v_h
    from pg_proc p where p.oid = to_regprocedure('public.fn_banco_control(text,text[])');
  if v_h is distinct from '@@CONTROL_MD5@@' then
    raise exception using errcode = 'MX000',
      message = c_no || format('falta pegar antes el arreglo del 20-dic que hace más rápido el control del banco (2026-12-20-control-rapido.sql). Pégalo entero, dale Run, y después pega esta parte otra vez. Si ya lo habías pegado, avisa. (Para quien lo revise: el control del banco no es el que deja ese arreglo; su huella es %s. Va ANTES que este: después ya no entraría.)', coalesce(v_h, 'ninguna: no está'));
  end if;
  -- (las marcas dicen lo mismo que las funciones; y no quedó a medias)
  if (v_ya and v_vie > 0) or (not v_ya and v_nue > 0) then
    raise exception using errcode = 'MX000',
      message = c_no || format('la base está a medias: sus marcas dicen %s, pero %s de las funciones de esta parte %s. Avisa (para quien lo revise: se pegan c3-puentes.sql, c6-banco.sql y c17-bandeja.sql de hoy, enteras y en ese orden).',
                               case when v_ya then 'que esta parte ya está pegada' else 'que no está pegada' end, case when v_ya then v_vie else v_nue end,
                               case when v_ya then 'son las de antes' else 'ya son las de hoy' end);
  end if;
  if v_m17 <> '' then
    raise exception using errcode = 'MX000',
      message = c_no || format('la Bandeja de esta base no está como la segunda parte la espera, y sin la segunda no se pega la primera. Avisa (para quien lo revise, las funciones de la Bandeja que no son las de su marca: %s).', left(v_m17, 600));
  end if;
  -- (la tabla del enlace y el índice del libro: o no están, o están los dos y esta parte ya se pegó)
  if v_ya is distinct from (to_regclass('public.puente_en_banco') is not null)
     or v_ya is distinct from (to_regclass('public.asientos_recibos_sin_foto_idx') is not null) then
    raise exception using errcode = 'MX000',
      message = c_no || format('la base está a medias: sus marcas dicen %s, y la tabla o el índice que esta parte pone %s. Avisa.',
                               case when v_ya then 'que esta parte ya está pegada' else 'que no está pegada' end,
                               case when v_ya then 'no están' else 'ya están' end);
  end if;
  -- (las huellas del banco, como las selló su último pegado: este arreglo las vuelve a sellar, y encima de algo cambiado lo daría por bueno)
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from public.fn_banco_huellas() h
    full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = c_no || format('algo del banco cambió desde su último pegado, y este arreglo lo daría por bueno. Avisa antes de pegar nada (para quien lo revise, lo que cambió: %s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c
   where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = c_no || format('las protecciones del banco no están en verde, y eso va antes. Avisa (lo que dicen: %s).', coalesce(left(v_det, 600), 'no salió su fila'));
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
      message = c_no || format('algo del libro cambió desde su último pegado, y este arreglo lo daría por bueno. Avisa antes de pegar nada (para quien lo revise, lo que cambió: %s).', left(v_hue, 600));
  end if;
  -- (el candado del libro, la función que dice quién es el dueño: como la selló c2. No va en las huellas de arriba, y es lo que
  -- también pide la c6-banco.sql entera antes de pegarse)
  if exists (select 1
               from (select * from public.fn_libro_huellas() x where x.tipo = 'candado') h
               full join (select * from public.fn_libro_huellas_calcular() y where y.tipo = 'candado') a on a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    raise exception using errcode = 'MX000',
      message = c_no || 'lo que dice quién es el dueño (y por eso quién ve la contabilidad) cambió desde el último pegado del libro, y eso se mira antes. Avisa antes de pegar nada (para quien lo revise: es_dueno() no es la que selló c2-libro.sql, su huella «candado»; con ella cambiada tampoco se pega c6-banco.sql).';
  end if;
  -- (los disparadores del libro tienen que estar en verde; sus permisos se dejan como estén, y al final se mira que sigan igual)
  select bool_and(c.ok) filter (where c.control = 'triggers'), max(c.detalle::text) filter (where c.control = 'triggers'),
         coalesce(max((select coalesce(regexp_replace(string_agg(f.t, '; ' order by f.t), '\s+', ' ', 'g'), 'no dice qué')
                         from jsonb_array_elements_text(c.detalle->'fallan') f(t))) filter (where c.control = 'permisos' and c.ok is distinct from true), '')
    into v_ok, v_det, v_per
    from public.fn_verificar_cadena() c;
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = c_no || format('las protecciones del libro no están en verde, y eso va antes. Avisa antes de pegar nada (lo que dicen: %s).', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  -- (para decir al final si esto ya estaba puesto, y comprobar que nada de lo guardado ni de los permisos cambió)
  perform set_config('mx_l23a.ya', case when v_ya then 'si' else 'no' end, true);
  perform set_config('mx_l23a.c17', v_c17::text, true);
  perform set_config('mx_l23a.hoy', v_hoy, true);
  perform set_config('mx_l23a.permisos', v_per, true);
  perform set_config('mx_l23a.secdef', (select count(*)::text from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef), true);
  perform set_config('mx_l23a.foto_sql', $q$
@@FOTO@@$q$, true);
  execute current_setting('mx_l23a.foto_sql') into v_x;
  perform set_config('mx_l23a.foto', v_x, true);
  perform set_config('mx_l23a.cuadres',
    (select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok), true);
  perform set_config('mx_l23a.puentes',
    (select coalesce(string_agg(k.control, ',' order by k.control), '') from public.fn_puentes_verificar() k where k.ok is distinct from true), true);
end;

-- ---------------------------------------------------------------------
-- 2 · LOS PUENTES (c3): lo de la c3-puentes.sql de hoy, tal cual. Primero
--     el índice de los asientos que llevan enlazado un gasto sin foto y la
--     tabla nueva del enlace (el gasto unido a un cargo que ya estaba
--     registrado), con sus índices, quién la lee (solo el dueño; nadie de
--     la app la escribe) y su comentario. Piden un momento el libro: si la
--     app lo está escribiendo, se dice en llano y no se toca nada.
-- ---------------------------------------------------------------------
  v_paso := 'la tabla nueva y el índice del libro'; v_quien := 'la app abierta en algún aparato estaba escribiendo en el libro';
  if to_regclass('public.asientos_recibos_sin_foto_idx') is null then
    @@IDX@@
  end if;
  if to_regclass('public.puente_en_banco') is null then
    @@TABLA@@
    @@IDX1@@
    @@IDX2@@
    @@IDX3@@
    -- (lo del bloque «quién lee» de la capa, para esta tabla)
    execute 'alter table public.puente_en_banco enable row level security';
    execute 'revoke all on public.puente_en_banco from public, anon, authenticated, service_role';
    execute 'grant select on public.puente_en_banco to authenticated, service_role';
    execute 'drop policy if exists puente_en_banco_dueno on public.puente_en_banco';
    execute 'create policy puente_en_banco_dueno on public.puente_en_banco for select to authenticated using ((select es_dueno()))';
    @@COMTABLA@@
  end if;

-- Las funciones de los puentes que cambian o son nuevas, en el orden de la
-- capa: las del enlace (leerlo, comparar el gasto con el registro, unir,
-- soltar, el «no son la misma compra», la guarda de la tabla), el plan del
-- recibo, la guarda de borrado y el control de los puentes. (La marca va
-- más abajo, con la del banco: es lo último que se pone.)
  v_quien := 'la app abierta en algún aparato, u otro pegado a la vez';
