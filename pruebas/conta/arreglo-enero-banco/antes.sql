do $mx_e59_todo$
declare
  c_no    constant text := 'El arreglo del 2-ene («un Zelle no es el cargo de un recibo pagado con tarjeta») NO se aplicó, no se tocó nada: ';
  -- (para decir en llano qué estorbaba si la base estaba ocupada; y, si falla algo que nadie esperaba, en qué paso fue)
  v_quien text := 'la app abierta en algún aparato';
  v_paso  text := 'lo que se mira antes de tocar nada';
  -- cada función que se pone: su firma; la huella de su cuerpo con lo del 24-dic («-»: es nueva, no estaba) y la de hoy; su capa; cómo
  -- quedan sus permisos (cuatro letras: con permisos de dueño de la base, para quien no tiene sesión, para el dueño con sesión, para el
  -- servicio); su configuración; y, de las que van por tramos, cuántas líneas tiene la del 24-dic
  c_esperado constant text[][] := array[
@@ESPERADO@@];
  -- y la huella del texto de cada comentario que se pone
  c_com   constant text[][] := array[
@@COMENTARIOS@@];
  c_foto  constant text := $mx_foto$
@@FOTO@@$mx_foto$;
  v_l     text[];                  -- (las líneas de la función que se arma por tramos)
  v_ya    boolean;
  v_foto  text;                    -- (cómo estaba todo antes, para comprobar al final que sigue igual)
  v_secdef bigint;
  v_puentes text[];
  v_cuadres int[];
  v_permisos text;
  v_lleg  uuid[];                  -- (los movimientos ya registrados que el banco señalaba con «llegó su recibo», antes)
  v_x     text;
  v_y     text;
  v_ok    boolean;
  v_det   text;
begin
  perform set_config('lock_timeout', '5s', true);
  -- (el editor deja encendido el compilador de consultas de la base; en consultas cortas como estas tarda más él que la consulta)
  perform set_config('jit', 'off', true);
-- ---------------------------------------------------------------------
-- 1 · LO QUE SE ESPERA ANTES (solo lee).
-- ---------------------------------------------------------------------
declare
  v_c3  bigint;
  v_c6  bigint;
  v_c17 bigint;
  v_h   text;
  v_f   text := '';
  v_mal text := '';
  v_ren text := '';
  v_nue int := 0;
  v_vie int := 0;
  v_hue text;
  v_t   int;
begin
  if not pg_try_advisory_xact_lock(820270102, hashtext('zelle-y-recibo-de-tarjeta')) then
    raise exception using errcode = 'MX000',
      message = c_no || 'este mismo archivo se está pegando ahora en otra pestaña o en otro aparato. Espera un minuto y vuelve a pegarlo: si el otro entró, este dirá «ya tenía».';
  end if;
  if to_regprocedure('public.fn_puente_version()') is null or to_regprocedure('public.fn_banco_version()') is null
     or to_regprocedure('public.fn_bandeja_version()') is null then
    raise exception using errcode = 'MX000',
      message = c_no || 'esta base no tiene pegados los puentes, el banco y la Bandeja. ¿Es la base de la app? Avisa (para quien lo revise: faltan c3-puentes.sql, c6-banco.sql o c17-bandeja.sql).';
  end if;
  v_c3 := public.fn_puente_version(); v_c6 := public.fn_banco_version(); v_c17 := public.fn_bandeja_version();
  v_ya := v_c3 = 2026122401 and v_c6 = 2027010201 and v_c17 = 2027010201;
  if v_c3 < 2026122401 and v_c6 < 2026122401 and v_c17 < 2026122401 then
    raise exception using errcode = 'MX000',
      message = c_no || format('FALTA EL ARREGLO DEL 24-DIC («un cargo que es la suma de varios gastos»). Pega antes ese archivo (2026-12-24-cargo-de-varios-gastos.sql), entero (enseña sus filas «ok:»), y después vuelve a pegar este. (Para quien lo revise: las marcas de los puentes, el banco y la Bandeja son %s, %s y %s.)',
                               v_c3, v_c6, v_c17);
  elsif not v_ya and not (v_c3 = 2026122401 and v_c6 = 2026122401 and v_c17 = 2026122401) then
    raise exception using errcode = 'MX000',
      message = c_no || format('esta base no está como la deja el arreglo del 24-dic. No sigas, y avisa. '
                               '(Para quien lo revise: las marcas de los puentes, el banco y la Bandeja son %s, %s y %s, y este arreglo es para las tres en 2026122401. %s)',
                               v_c3, v_c6, v_c17,
                               case when v_c3 > 2026122401 or v_c6 > 2027010201 or v_c17 > 2027010201
                                    then 'Alguna es posterior a este arreglo: ya no hace falta, o va el hecho para esas marcas.'
                                    when 2027010201 in (v_c6, v_c17)
                                    then 'El banco o la Bandeja ya es el de este arreglo y el otro no: se pegan c6-banco.sql (sus tres partes) y c17-bandeja.sql de hoy, enteras y en ese orden.'
                                    when v_c3 < 2026122401 or v_c6 < 2026122401 or v_c17 < 2026122401
                                    then 'Las tres no son de la misma entrega: antes va lo que falte hasta el 24-dic.'
                                    else 'El banco o la Bandeja lleva la marca de otro arreglo, posterior al del 24-dic: este se rehace encima de ese (con su guion) antes de pegarlo.' end);
  end if;
  -- (lo que las funciones de hoy llaman y no pone este arreglo: tiene que estar)
  foreach v_x in array array[@@DEBAJO@@] loop
    if not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = v_x) then
      v_f := v_f || case when v_f = '' then '' else ', ' end || v_x;
    end if;
  end loop;
  if v_f <> '' then
    raise exception using errcode = 'MX000',
      message = c_no || format('a esta base le falta algo de lo que este arreglo da por hecho. No sigas, y avisa (para quien lo revise, lo que falta: %s).', left(v_f, 600));
  end if;
  -- (las huellas de lo que se cambia: sin espacios ni saltos de línea, para que no dependan de cómo se pegó)
  for v_i in 1 .. array_length(c_esperado, 1) loop
    select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')), cardinality(string_to_array(replace(p.prosrc, chr(13), ''), chr(10))) into v_h, v_t
      from pg_proc p where p.oid = to_regprocedure('public.' || c_esperado[v_i][1]);
    if v_h is null and c_esperado[v_i][2] = '-' then
      v_vie := v_vie + 1;   -- (una función nueva: antes no estaba)
    elsif v_h is null then
      v_mal := v_mal || format('%s%s no está', case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1]);
    elsif v_h = c_esperado[v_i][3] then
      v_nue := v_nue + 1;
    elsif v_h = c_esperado[v_i][2] then
      v_vie := v_vie + 1;
      if c_esperado[v_i][7] <> '' and v_t <> c_esperado[v_i][7]::int then
        v_ren := v_ren || format('%s%s tiene %s líneas y no %s', case when v_ren = '' then '' else '; ' end, c_esperado[v_i][1], v_t, c_esperado[v_i][7]);
      end if;
    else
      v_mal := v_mal || format('%s%s (de %s) no es la del 24-dic ni la de hoy (su huella es %s)',
                               case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1], c_esperado[v_i][4], v_h);
    end if;
  end loop;
  if v_mal <> '' then
    raise exception using errcode = 'MX000',
      message = c_no || format('alguien cambió a mano alguna función después de su último pegado, y este arreglo la pisaría. No sigas, y avisa (para quien lo revise: %s; si el cambio es bueno, se pegan las capas de hoy enteras).', left(v_mal, 900));
  end if;
  -- (las marcas dicen lo mismo que las funciones; y no quedó a medias)
  if (v_ya and v_vie > 0) or (not v_ya and v_nue > 0) then
    raise exception using errcode = 'MX000',
      message = c_no || format('la base está a medias: sus marcas dicen %s, pero %s de las funciones de este arreglo %s. No sigas, y avisa (para quien lo revise: se pegan c6-banco.sql y c17-bandeja.sql de hoy, enteras y en ese orden).',
                               case when v_ya then 'que este arreglo ya está pegado' else 'que no está pegado' end, case when v_ya then v_vie else v_nue end,
                               case when v_ya then 'son las de antes' else 'ya son las de hoy' end);
  end if;
  -- (las que van por tramos copian líneas de la que hay: el mismo cuerpo, y además en las mismas líneas)
  if v_ren <> '' then
    raise exception using errcode = 'MX000',
      message = c_no || format('una de las funciones grandes está escrita con otros renglones, y este archivo copia de ella los que no cambian. No sigas, y avisa (para quien lo revise: %s; se pegan las capas de hoy enteras).', v_ren);
  end if;
  -- (ninguna función de la Bandeja es SECURITY DEFINER ni es de anon: lo que este arreglo deja tampoco)
  select string_agg(p.proname, ', ' order by p.proname) into v_x
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%'
     and (p.prosecdef or has_function_privilege('anon', p.oid, 'execute'));
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = c_no || format('los permisos de la Bandeja no están como los deja su archivo. No sigas, y avisa (para quien lo revise: %s; se pega la c17-bandeja.sql de hoy, entera).', left(v_x, 400));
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
      message = c_no || format('algo del banco cambió desde su último pegado, y este arreglo lo daría por bueno. No sigas, y avisa (para quien lo revise, lo que cambió: %s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c
   where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = c_no || format('las protecciones del banco no están en verde, y eso va antes. No sigas, y avisa (lo que dicen: %s).', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  -- (las huellas del libro, como las selló su último pegado; y, con ellas, su candado: la función que dice quién es el dueño)
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)) filter (where coalesce(h.tipo, a.tipo) <> 'candado'),
         bool_or(coalesce(h.tipo, a.tipo) = 'candado')
    into v_hue, v_ok
    from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla', 'candado')) h
    full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla', 'candado')) a
           on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = c_no || format('algo del libro cambió desde su último pegado, y este arreglo lo daría por bueno. No sigas, y avisa (para quien lo revise, lo que cambió: %s).', left(v_hue, 600));
  end if;
  if v_ok then
    raise exception using errcode = 'MX000',
      message = c_no || 'lo que dice quién es el dueño (y por eso quién ve la contabilidad) cambió desde el último pegado del libro, y eso se mira antes. No sigas, y avisa (para quien lo revise: es_dueno() no es la que selló c2-libro.sql, su huella «candado»; con ella cambiada tampoco se pega c6-banco.sql).';
  end if;
  -- (los disparadores del libro tienen que estar en verde; sus permisos se dejan como estén, y al final se mira que sigan igual)
  select bool_and(c.ok) filter (where c.control = 'triggers'), max(c.detalle::text) filter (where c.control = 'triggers'),
         coalesce(max((select coalesce(regexp_replace(string_agg(f.t, '; ' order by f.t), '\s+', ' ', 'g'), 'no dice qué')
                         from jsonb_array_elements_text(c.detalle->'fallan') f(t))) filter (where c.control = 'permisos' and c.ok is distinct from true), '')
    into v_ok, v_det, v_permisos
    from public.fn_verificar_cadena() c;
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = c_no || format('las protecciones del libro no están en verde, y eso va antes. No sigas, y avisa (lo que dicen: %s).', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  -- (cómo está todo, para comprobar al final que nada de lo guardado ni de los permisos cambió, y que ningún control pasa a rojo)
  v_secdef := (select count(*) from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef);
  execute c_foto into v_foto;
  select coalesce(array_agg(k.orden order by k.orden), '{}') into v_cuadres
    from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok;
  select coalesce(array_agg(k.control order by k.control), '{}') into v_puentes from public.fn_puentes_verificar() k where k.ok is distinct from true;
  -- (y lo que el banco señala HOY con «llegó su recibo», con la regla que hay puesta: al final se cuenta otra vez, con la de hoy)
  select coalesce(array_agg(distinct t.movimiento_id), '{}') into v_lleg from public.fn_banco_tickets_llegados(null, null, false) t;
end;

