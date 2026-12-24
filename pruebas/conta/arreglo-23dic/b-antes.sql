-- ---------------------------------------------------------------------
-- 1 · LO QUE SE ESPERA ANTES (solo lee).
-- ---------------------------------------------------------------------
declare
  v_c3  bigint;
  v_c6  bigint;
  v_c17 bigint;
  v_ya  boolean;
  v_h   text;
  v_x   text;
  v_f   text := '';
  v_mal text := '';
  v_m1  text := '';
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
  v_ya := v_c3 = 2026122301 and v_c6 = 2026122301 and v_c17 = 2026122301;
  if not v_ya and v_c3 = 2026120901 and v_c6 = 2026121801 and v_c17 = 2026121803 then
    raise exception using errcode = 'MX000',
      message = c_no || 'FALTA LA PRIMERA PARTE. Pega antes 2026-12-23-bandeja-gastos-y-depositos-1de2.sql (entera, y Run) y después esta.';
  end if;
  if not v_ya and not (v_c3 = 2026122301 and v_c6 = 2026122301 and v_c17 = 2026121803) then
    raise exception using errcode = 'MX000',
      message = c_no || format('esta base no está como se esperaba (la primera parte puesta, y la Bandeja tal como quedó el 18-dic). Avisa. '
                               '(Para quien lo revise: las marcas de los puentes, el banco y la Bandeja son %s, %s y %s, y esta parte es para 2026122301, 2026122301 y 2026121803. %s)',
                               v_c3, v_c6, v_c17,
                               case when v_c3 > 2026122301 or v_c6 > 2026122301 or v_c17 > 2026122301
                                    then 'Alguna es posterior a este arreglo: va el arreglo hecho para esas marcas, o las capas de hoy enteras.'
                                    when 2026122001 in (v_c3, v_c6, v_c17)
                                    then 'Tiene una versión intermedia del 20-dic que nunca fue a producción: se pegan c3-puentes.sql, c6-banco.sql (sus tres partes) y c17-bandeja.sql de hoy, enteras y en ese orden.'
                                    else 'Las tres no son de la misma entrega: se pegan c3-puentes.sql, c6-banco.sql (sus tres partes) y c17-bandeja.sql de hoy, enteras y en ese orden.' end);
  end if;
  -- (lo que las funciones de hoy llaman y ya estaba)
  foreach v_x in array array['fn_bandeja_exigir_dueno', 'fn_bandeja_quien', 'fn_bandeja_usd', 'fn_bandeja_dia', 'fn_bandeja_cuenta_llana', 'fn_bandeja_prestamista',
                             'fn_bandeja_comercio', 'fn_bandeja_deshacer', 'fn_bandeja_contraparte', 'fn_bandeja_memoria_vale', 'fn_bandeja_cobradas',
                             'fn_bandeja_num', 'fn_banco_casar_con', 'fn_banco_clasificar', 'fn_banco_huellas', 'fn_banco_huellas_calcular',
                             'fn_banco_control', 'fn_libro_huellas', 'fn_libro_huellas_calcular', 'fn_verificar_cadena', 'fn_puentes_verificar',
                             'fn_puentes_en_banco_igual', 'fn_puentes_en_banco_sello', 'fn_desde_editor', 'fn_fecha_miami', 'es_dueno'] loop
    if not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = v_x) then
      v_f := v_f || case when v_f = '' then '' else ', ' end || v_x;
    end if;
  end loop;
  if v_f <> '' then
    raise exception using errcode = 'MX000',
      message = c_no || format('a esta base le falta algo de lo que esta parte da por hecho. Avisa (para quien lo revise, lo que falta: %s).', v_f);
  end if;
  -- (las huellas de lo que el arreglo cambia: sin espacios ni saltos de línea, para que no dependan de cómo se pegó. Las de los
  -- puentes y el banco las puso la primera parte: aquí se mira que estén, enteras; las de la Bandeja las cambia esta)
  for v_i in 1 .. array_length(c_esperado, 1) loop
    select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) into v_h
      from pg_proc p where p.oid = to_regprocedure('public.' || c_esperado[v_i][1]);
    if c_esperado[v_i][4] <> 'c17' then
      if v_h is distinct from c_esperado[v_i][3] then
        v_m1 := v_m1 || format('%s%s', case when v_m1 = '' then '' else ', ' end, c_esperado[v_i][1]);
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
      v_mal := v_mal || format('%s%s no es la del 18-dic ni la de hoy (su huella es %s)',
                               case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1], v_h);
    end if;
  end loop;
  if v_m1 <> '' or to_regclass('public.puente_en_banco') is null or to_regclass('public.asientos_recibos_sin_foto_idx') is null then
    raise exception using errcode = 'MX000',
      message = c_no || format('la primera parte no está entera en esta base. Pega otra vez 2026-12-23-bandeja-gastos-y-depositos-1de2.sql (entera, y Run); si vuelve a salir esto, avisa (para quien lo revise: %s).',
                               coalesce(nullif(left(v_m1, 600), ''), 'falta la tabla del enlace o el índice del libro'));
  end if;
  if v_mal <> '' then
    raise exception using errcode = 'MX000',
      message = c_no || format('alguna función de la Bandeja no es la que dejó su último pegado, y esta parte la pisaría. Avisa antes de seguir (para quien lo revise: %s; si el cambio es bueno, se pega la c17-bandeja.sql de hoy entera).', v_mal);
  end if;
  -- (la marca dice lo mismo que las funciones; y no quedó a medias)
  if (v_ya and v_vie > 0) or (not v_ya and v_nue > 0) then
    raise exception using errcode = 'MX000',
      message = c_no || format('la base está a medias: su marca dice %s, pero %s de las funciones de esta parte %s. Avisa (para quien lo revise: se pega la c17-bandeja.sql de hoy, entera).',
                               case when v_ya then 'que esta parte ya está pegada' else 'que no está pegada' end, case when v_ya then v_vie else v_nue end,
                               case when v_ya then 'son las de antes' else 'ya son las de hoy' end);
  end if;
  -- (una función de una versión intermedia de la Bandeja que nunca fue a producción: este arreglo no borra nada)
  if to_regprocedure('public.fn_bandeja_sin_foto_rec(uuid)') is not null then
    raise exception using errcode = 'MX000',
      message = c_no || 'esta base tiene algo de una versión intermedia de la Bandeja que nunca fue a producción. Avisa (para quien lo revise: se pega la c17-bandeja.sql de hoy, entera).';
  end if;
  -- (ninguna función de la Bandeja es SECURITY DEFINER ni es de anon: lo que esta parte deja tampoco)
  select string_agg(p.proname, ', ' order by p.proname) into v_x
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%'
     and (p.prosecdef or has_function_privilege('anon', p.oid, 'execute'));
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = c_no || format('los permisos de la Bandeja no están como los deja su archivo. Avisa (para quien lo revise: %s; se pega la c17-bandeja.sql de hoy, entera).', left(v_x, 400));
  end if;
  -- (las huellas del banco y del libro, como las selló la primera parte: esta no las toca)
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from public.fn_banco_huellas() h
    full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = c_no || format('algo del banco cambió desde su último pegado. Avisa antes de pegar nada (para quien lo revise, lo que cambió: %s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c
   where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = c_no || format('las protecciones del banco no están en verde, y eso va antes. Avisa (lo que dicen: %s).', coalesce(left(v_det, 600), 'no salió su fila'));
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
      message = c_no || format('algo del libro cambió desde su último pegado. Avisa antes de pegar nada (para quien lo revise, lo que cambió: %s).', left(v_hue, 600));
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
  -- (y la tabla del enlace y el índice del libro, como los deja la primera parte: sus columnas, sus índices, sus guardas, quién la
  -- lee —solo el dueño; nadie sin sesión— y su comentario. Es la misma huella que la primera parte comprueba al terminar. Va
  -- después de las huellas del libro: lo que ellas ya ven, una guarda quitada, lo dicen ellas, con su nombre)
  select (
@@FORMA@@) into v_x;
  if v_x is distinct from '@@FORMA_MD5@@' then
    raise exception using errcode = 'MX000',
      message = c_no || format('la tabla nueva de la primera parte (donde queda escrito qué gasto va unido a qué cargo) o el índice del libro no están como los deja la primera parte: algo los cambió después. No sigas, y avisa (para quien lo revise: las columnas, los índices, las guardas, los permisos o la política de puente_en_banco no son los de su capa; su huella es %s).', v_x);
  end if;
  -- (para decir al final si esto ya estaba puesto, y comprobar que nada de lo guardado ni de los permisos cambió)
  perform set_config('mx_l23b.ya', case when v_ya then 'si' else 'no' end, true);
  perform set_config('mx_l23b.hoy', v_hoy, true);
  perform set_config('mx_l23b.permisos', v_per, true);
  perform set_config('mx_l23b.secdef', (select count(*)::text from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef), true);
  perform set_config('mx_l23b.foto_sql', $q$
@@FOTO@@$q$, true);
  execute current_setting('mx_l23b.foto_sql') into v_x;
  perform set_config('mx_l23b.foto', v_x, true);
  perform set_config('mx_l23b.enlaces', (select count(*)::text from public.puente_en_banco), true);
  perform set_config('mx_l23b.cuadres',
    (select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok), true);
  perform set_config('mx_l23b.puentes',
    (select coalesce(string_agg(k.control, ',' order by k.control), '') from public.fn_puentes_verificar() k where k.ok is distinct from true), true);
end;

-- ---------------------------------------------------------------------
-- 2 · LA BANDEJA (c17): lo de la c17-bandeja.sql de hoy, tal cual. Primero
--     el interruptor nuevo (que el caso sin dudas del gasto sin foto entre
--     solo: nace encendido). Pide un momento la configuración de la
--     Bandeja: si la app la está leyendo, se dice en llano y no se toca
--     nada.
-- ---------------------------------------------------------------------
  v_paso := 'el interruptor nuevo de la Bandeja'; v_quien := 'la app abierta en algún aparato estaba usando la Bandeja';
  if not exists (select 1 from information_schema.columns k
                  where k.table_schema = 'public' and k.table_name = 'bandeja_config' and k.column_name = 'solo_sin_foto') then
    @@COLUMNA@@
  end if;

-- Las funciones de la Bandeja que cambian o son nuevas, en el orden de la
-- capa (menos la marca, que va al final: es lo último que se pone): lo que
-- la capa pide debajo, los textos llanos de lo que
-- le falta a un gasto, el catálogo con «Es mío», el depósito que cuadra
-- justo con algo por cobrar, la comparación del nombre del comercio, la
-- regla del gasto sin foto y su tarjeta, la regla del gasto cuyo cargo ya
-- estaba registrado y lo que se contesta de ella, validar, la
-- configuración, la puerta, registrar, recomendar, leer, los recibos que
-- llegan, la rutina de lo que entra solo, la frase «es mío», el «Dímelo»,
-- lo que se recuerda y el control.
  v_quien := 'la app abierta en algún aparato, u otro pegado a la vez';
