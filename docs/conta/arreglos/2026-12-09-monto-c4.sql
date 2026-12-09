-- =====================================================================
-- Arreglo C-F27 (9-dic-2026): UN MONTO ESCRITO CON UN ESPACIO DENTRO, AL
-- CARGAR LA BALANZA DE QUICKBOOKS O ANOTAR UNA DIFERENCIA. Para la base de
-- Supabase, con los estados (c4-estados.sql) de la marca 2026100901
-- pegados. Se pega ENTERO en el SQL Editor y se ejecuta (Run) de una vez.
-- Pegarlo dos veces no cambia nada. Va DESPUÉS de los archivos 8, 9, 10 y
-- 11 del lote, aunque no depende de ellos (no toca el banco, los puentes,
-- la Bandeja ni las facturas).
--
-- POR QUÉ. Cada monto que llega de fuera a los estados lo lee una misma
-- función (fn_estados_monto): el debe, el haber, el saldo y la retención
-- de cada fila de la balanza de QuickBooks (la de la apertura y la de cada
-- mes) y el monto de una diferencia explicada (fn_diferencia_anotar), que
-- se escribe en el SQL Editor. Quitaba TODOS los espacios antes de leer:
-- «6 50» se leía 650.00, «25 000.00» se leía 25000.00 y «(1 234.56)»,
-- -1234.56, sin avisar. Un dedo de más, o una cifra copiada de un PDF con
-- un espacio en medio, entraba como otra cantidad en la comparación con
-- QuickBooks o en la apertura. Es lo mismo que ya se arregló en la Bandeja
-- y en el banco (C-F2, C-F23, C-F25). Desde ahora no entra: se pide
-- escrito bien.
--
-- QUÉ HACE: lo mismo que deja la c4-estados.sql de hoy (marca 2026120901),
-- sin volver a pegarla entera.
--   1. fn_estados_monto lee como el banco: con un espacio dentro del número
--      (también uno que no se ve, si se copió) no lee y dice qué escribir
--      («… escríbelo sin espacios, como 25000.00 o 25,000.00.»). Con una
--      coma que no es de miles («6,50») ya no leía; ahora dice además cómo
--      escribirlo («… escríbelo con punto: 6.50.»). Lo que no es un número
--      sigue diciendo «… no es un monto.»; también «(-5)», que se leía 5,
--      y un «$» en medio («1$2», que se leía 12). «25,000.00»,
--      «-1,029.33», «(1,234.56)», «($1,234.56)», «$54,172.37», «-1234.5»,
--      «1000», los espacios de los extremos y el «$» delante o detrás se
--      leen como siempre.
--   2. La marca de los estados sube a 2026120901 (fn_estados_version).
--   3. Las huellas de los estados se sellan otra vez (cambian las de esas
--      dos funciones; las demás quedan igual). Pegado otra vez, ya no hace
--      falta y no se toca nada.
--   No toca ninguna tabla, vista ni permiso, ni nada de lo guardado: las
--   balanzas ya cargadas, la apertura, las diferencias ya anotadas y los
--   estados quedan como estaban. No corrige nada hacia atrás: si una
--   balanza ya cargada traía una cifra con un espacio, sigue como entró
--   (se vería en la comparación con QuickBooks, que no cuadraría).
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera: los estados de
-- la marca 2026100901 (o ya de la 2026120901, si se pega otra vez), la
-- función que cambia tal como la dejó su archivo, las huellas de los
-- estados como las dejó su último pegado y sus protecciones en verde. Si
-- no, para con MX000, no toca nada y dice por qué. AL FINAL comprueba en
-- la base lo que arregla y enseña filas que empiezan por «ok:»; si algo no
-- sale como se espera, para con MX000 y no queda nada hecho.
--
-- DESPUÉS: nada. No hay que tocar «Casar otra vez» ni volver a pegar
-- ningún otro archivo (el banco y el tablero piden la marca de antes o una
-- posterior, y esta lo es).
-- =====================================================================
set local lock_timeout = '500ms';

-- ---------------------------------------------------------------------
-- 1 · LO QUE SE ESPERA ANTES (solo lee).
-- ---------------------------------------------------------------------
do $$
declare
  v_ver bigint;
  v_h   text;
  v_hue text;
  v_ok  boolean;
  v_det text;
  v_x   text;
  v_f   text := '';
begin
  foreach v_x in array array['fn_estados_version()', 'fn_estados_monto(jsonb,text)', 'fn_estados_huellas()',
                             'fn_estados_huellas_calcular()', 'fn_estados_huellas_sellar()', 'fn_estados_control(text,text[])',
                             'fn_diferencia_anotar(text,text,text,text,text,text,uuid)',
                             'fn_comparacion_qb_cargar(text,text,jsonb,boolean,date,text)',
                             'fn_apertura_balanza_cargar(text,jsonb)', 'fn_desde_editor()'] loop
    if to_regprocedure('public.' || v_x) is null then
      v_f := v_f || case when v_f = '' then '' else ', ' end || v_x;
    end if;
  end loop;
  if v_f <> '' or to_regclass('public.comparacion_qb') is null or to_regclass('public.apertura_balanza_qb') is null
     or to_regclass('public.diferencias') is null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F27 NO se aplicó, no se tocó nada: esta base no tiene los estados (c4-estados.sql) pegados como '
                       'se espera%s.', case when v_f <> '' then ' (falta ' || v_f || ')' else '' end);
  end if;
  if not public.fn_desde_editor() then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F27 NO se aplicó, no se tocó nada: se pega en el SQL Editor de Supabase.';
  end if;
  v_ver := public.fn_estados_version();
  if v_ver is distinct from 2026100901 and v_ver is distinct from 2026120901 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F27 NO se aplicó, no se tocó nada: es para los estados de la marca 2026100901, y esta base tiene '
                       'los de la %s. %s', v_ver,
                       case when v_ver > 2026120901 then 'Esos estados ya traen este arreglo: no hace falta pegarlo.'
                            else 'Pega antes la c4-estados.sql de hoy, entera, en vez de este arreglo.' end);
  end if;
  -- (la huella de la función que este arreglo cambia: sin espacios ni saltos de línea, para que no dependa de cómo se pegó)
  select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) into v_h
    from pg_proc p where p.oid = to_regprocedure('public.fn_estados_monto(jsonb,text)');
  if v_h is distinct from '5d62cc946b861a9a77d71362556d211a' and v_h is distinct from 'abb06bd549818a5cd411022731158091' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F27 NO se aplicó, no se tocó nada: la función que lee los montos (fn_estados_monto) no es la de '
                       'c4-estados.sql del 9-oct ni la de hoy (su huella es %s): alguien la cambió, y este arreglo la pisaría. Avisa '
                       'antes de seguir; si el cambio es bueno, se pega la c4-estados.sql de hoy, entera.', v_h);
  end if;
  if (v_ver = 2026120901) is distinct from (v_h = 'abb06bd549818a5cd411022731158091') then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F27 NO se aplicó, no se tocó nada: los estados dicen que son de la marca %s, pero la función que '
                       'lee los montos no es la de esa marca. Pega la c4-estados.sql de hoy, entera.', v_ver);
  end if;
  -- (las huellas de los estados, como las selló su último pegado: este arreglo las vuelve a sellar, y encima de algo cambiado lo
  -- daría por bueno)
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from public.fn_estados_huellas() h
    full join public.fn_estados_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F27 NO se aplicó, no se tocó nada: lo de los estados cambió desde su último pegado (%s). Este '
                       'arreglo vuelve a sellar sus huellas y, encima de algo cambiado, lo daría por bueno. Avisa antes de seguir; si '
                       'el cambio es bueno, se pega la c4-estados.sql de hoy, entera.', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_estados_control('hoy', array['v_estados_mapeo']) c
   where c.vista = 'cuadre: protecciones de c4';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F27 NO se aplicó, no se tocó nada: las protecciones de los estados no están en verde, y eso va '
                       'antes (o pega la c4-estados.sql de hoy, entera). Lo que dicen: %s', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  perform set_config('mx_cf27.ya', case when v_ver = 2026120901 then 'si' else 'no' end, true);
  -- la foto de lo guardado, para comprobar al final que nada cambió
  perform set_config('mx_cf27.foto', (
    select md5(concat_ws('|',
      (select count(*) || ':' || coalesce(md5(string_agg(md5(b::text), ',' order by md5(b::text))), '') from public.apertura_balanza_qb b),
      (select count(*) || ':' || coalesce(md5(string_agg(md5(q::text), ',' order by md5(q::text))), '') from public.comparacion_qb q),
      (select count(*) || ':' || coalesce(md5(string_agg(md5(d::text), ',' order by md5(d::text))), '') from public.diferencias d),
      (select count(*)::text from public.estados_historial)))), true);
end $$;

-- ---------------------------------------------------------------------
-- 2 · LA FUNCIÓN: la de la c4-estados.sql de hoy (su sección 7.0), tal
--     cual.
-- ---------------------------------------------------------------------
-- Un monto que llega de fuera (un CSV de QuickBooks, lo que Edgar teclea):
-- texto o número JSON, con coma de miles o sin ella, con signo menos o entre
-- paréntesis (como los pone QuickBooks), con «$» delante o detrás. Nunca
-- más de dos decimales. Vacío = nulo. Lee como fn_banco_saldo_texto (c6):
-- los blancos raros cuentan como un espacio; los de los extremos y los
-- pegados al «$» o al paréntesis se quitan; un blanco DENTRO del número
-- («6 50», «25 000.00») no se lee, y dice cómo escribirlo (MX005).
create or replace function public.fn_estados_monto(p_valor jsonb, p_que text)
returns numeric
language plpgsql immutable
set search_path = public, pg_temp
as $$
declare
  v_ori text;
  v_txt text;
  v_neg boolean := false;
  v_n   numeric;
begin
  if p_valor is null or jsonb_typeof(p_valor) = 'null' then
    return null;
  end if;
  v_ori := case when jsonb_typeof(p_valor) = 'string' then p_valor #>> '{}' else p_valor::text end;
  v_txt := btrim(regexp_replace(v_ori,
             '[\u0009-\u000D\u0085\u00A0\u1680\u2000-\u200D\u2028\u2029\u202F\u205F\u2060\u3000\uFEFF]', ' ', 'g'));
  if v_txt = '' then
    return null;
  end if;
  if v_txt ~ '^\(.*\)$' then
    v_neg := true;
    v_txt := btrim(substr(v_txt, 2, length(v_txt) - 2));
  end if;
  v_txt := regexp_replace(regexp_replace(v_txt, '^([+-]?) *[$] *', '\1'), ' *[$]$', '');
  if replace(replace(v_txt, ' ', ''), ',', '') !~ '^[+-]?([0-9]+(\.[0-9]*)?|\.[0-9]+)$' or (v_neg and v_txt ~ '^[+-]') then
    raise exception using errcode = 'MX005', message = format('%s: «%s» no es un monto.', p_que, v_ori);
  end if;
  if position(' ' in v_txt) > 0 then
    raise exception using errcode = 'MX005',
      message = format('%s: «%s» lleva un espacio dentro (puede ser uno que no se ve, si se copió) y así no es un monto; escríbelo '
                       'sin espacios, como 25000.00 o 25,000.00.', p_que, v_ori);
  end if;
  if position(',' in v_txt) > 0 and v_txt !~ '^[+-]?[0-9]{1,3}(,[0-9]{3})+(\.[0-9]*)?$' then
    raise exception using errcode = 'MX005',
      message = format('%s: «%s» lleva una coma que no es de miles; escríbelo con punto%s.', p_que, v_ori,
                       case when v_txt ~ '^[+-]?[0-9]+,[0-9]{1,2}$' then ': ' || replace(v_txt, ',', '.')
                            else ', como 6.50 (la coma, solo para los miles: 25,000.00)' end);
  end if;
  v_txt := replace(v_txt, ',', '');
  v_n := v_txt::numeric;
  if scale(v_n) > 2 and v_n <> round(v_n, 2) then
    raise exception using errcode = 'MX005',
      message = format('%s: %s trae más de dos decimales; el libro va en centavos.', p_que, v_txt);
  end if;
  if abs(v_n) >= 1000000000000 then
    raise exception using errcode = 'MX005', message = format('%s: %s está fuera de rango.', p_que, v_txt);
  end if;
  return round(case when v_neg then -v_n else v_n end, 2);
end $$;
revoke execute on function public.fn_estados_monto(jsonb, text) from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------
-- 3 · LA MARCA: la de la c4-estados.sql de hoy (su sección 7), tal cual.
-- ---------------------------------------------------------------------
create or replace function public.fn_estados_version()
returns bigint
language sql
immutable
set search_path = public, pg_temp
as $$ select 2026120901::bigint $$;
revoke execute on function public.fn_estados_version() from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------
-- 4 · EL SELLO de las huellas de los estados, como al final de
--     c4-estados.sql. Solo si algo cambió: pegado otra vez, todo está ya
--     como queda, y no se vuelve a sellar (ni la hora del sello cambia).
-- ---------------------------------------------------------------------
do $$
begin
  if exists (select 1
               from public.fn_estados_huellas() h
               full join public.fn_estados_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    perform public.fn_estados_huellas_sellar();
  end if;
end $$;

-- ---------------------------------------------------------------------
-- 5 · LO QUE SE COMPRUEBA EN LA BASE. Si algo no sale como se espera,
--     para con MX000 y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
do $$
declare
  v_filas text[] := '{}';
  v_err   text;
  v_n     numeric;
  v_hue   text;
  v_ok    boolean;
  v_det   text;
  v_x     text;
  r       record;
begin
  if public.fn_estados_version() is distinct from 2026120901 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F27 NO se aplicó, no se tocó nada: la marca de los estados quedó en %s, y es 2026120901.',
                       public.fn_estados_version());
  end if;
  select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) into v_x
    from pg_proc p where p.oid = to_regprocedure('public.fn_estados_monto(jsonb,text)');
  if v_x is distinct from 'abb06bd549818a5cd411022731158091' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F27 NO se aplicó, no se tocó nada: la función que lee los montos no quedó como la de hoy (su '
                       'huella es %s). Pega el archivo entero, sin cambiarle nada, y avisa si vuelve a pasar.', v_x);
  end if;
  v_filas := v_filas || case when current_setting('mx_cf27.ya', true) = 'si'
                             then 'ok: esta base ya tenía este arreglo: no se cambió nada (la marca de los estados es 2026120901)'
                             else 'ok: el arreglo se aplicó: la marca de los estados es 2026120901 (antes, 2026100901)' end;
  -- lo que ya no se lee: con un espacio dentro, o con coma decimal
  for r in select * from (values (1, '6 50', 'lleva un espacio dentro'), (2, '25 000.00', 'lleva un espacio dentro'),
                                 (3, '(1 234.56)', 'lleva un espacio dentro'),
                                 (4, '6,50', 'lleva una coma que no es de miles; escríbelo con punto: 6.50.')) as t(k, x, dice)
           order by t.k loop
    v_err := null;
    v_n := null;
    begin
      v_n := public.fn_estados_monto(to_jsonb(r.x), 'El monto');
    exception when sqlstate 'MX005' then
      v_err := sqlerrm;
    end;
    if v_err is null or position(r.dice in v_err) = 0 then
      raise exception using errcode = 'MX000',
        message = format('El arreglo C-F27 NO se aplicó, no se tocó nada: «%s» %s.', r.x,
                         coalesce('no dijo lo que tenía que decir: ' || v_err, 'se sigue leyendo, como ' || coalesce(v_n::text, 'nulo')));
    end if;
    v_filas := v_filas || format('ok: «%s» ya no se lee: %s', r.x, v_err);
  end loop;
  -- lo que se sigue leyendo como siempre
  for r in select * from (values (5, '25,000.00', 25000.00), (6, '-1,029.33', -1029.33), (7, '(1,234.56)', -1234.56),
                                 (8, '$54,172.37', 54172.37), (9, '-1234.5', -1234.50)) as t(k, x, e)
           order by t.k loop
    v_err := null;
    v_n := null;
    begin
      v_n := public.fn_estados_monto(to_jsonb(r.x), 'El monto');
    exception when others then
      v_err := sqlerrm;
    end;
    if v_n is distinct from r.e then
      raise exception using errcode = 'MX000',
        message = format('El arreglo C-F27 NO se aplicó, no se tocó nada: «%s» tiene que leerse %s, y %s.', r.x, r.e,
                         coalesce('dijo: ' || v_err, 'se leyó ' || coalesce(v_n::text, 'nulo')));
    end if;
    v_filas := v_filas || format('ok: «%s» se lee %s', r.x, v_n);
  end loop;
  -- por su puerta de verdad: anotar una diferencia de «6 50» para y no deja nada (se prueba en la base y se deshace sola)
  v_err := null;
  begin
    perform public.fn_diferencia_anotar((select p.periodo from public.periodos p where p.tipo in ('mes', 'apertura')
                                          order by p.desde desc limit 1),
                                        (select c.codigo from public.cuentas c order by c.codigo limit 1),
                                        '6 50', 'puente', 'Arreglo C-F27: una prueba que no se guarda');
    raise exception using errcode = 'MXT27';
  exception
    when sqlstate 'MX005' then v_err := sqlerrm;
    when sqlstate 'MXT27' then v_err := null;
  end;
  if v_err is null or position('«6 50» lleva un espacio dentro' in v_err) = 0 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F27 NO se aplicó, no se tocó nada: anotar una diferencia de «6 50» %s.',
                       coalesce('no dijo lo que tenía que decir: ' || v_err, 'se sigue aceptando'));
  end if;
  v_filas := v_filas || 'ok: anotar una diferencia de «6 50» (fn_diferencia_anotar) ya no entra: para y pide escribirlo sin espacios'::text;
  -- las huellas, selladas con lo de hoy, y las protecciones de los estados en verde
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from public.fn_estados_huellas() h
    full join public.fn_estados_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F27 NO se aplicó, no se tocó nada: las huellas de los estados no quedaron selladas (%s).',
                       left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_estados_control('hoy', array['v_estados_mapeo']) c
   where c.vista = 'cuadre: protecciones de c4';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F27 NO se aplicó, no se tocó nada: las protecciones de los estados no quedaron en verde. Lo que '
                       'dicen: %s', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  v_filas := v_filas || format('ok: las huellas de los estados, selladas con lo de hoy (%s), y sus protecciones en verde',
                               (select count(*) from public.fn_estados_huellas()));
  -- nada de lo guardado cambió
  if current_setting('mx_cf27.foto', true) is distinct from (
    select md5(concat_ws('|',
      (select count(*) || ':' || coalesce(md5(string_agg(md5(b::text), ',' order by md5(b::text))), '') from public.apertura_balanza_qb b),
      (select count(*) || ':' || coalesce(md5(string_agg(md5(q::text), ',' order by md5(q::text))), '') from public.comparacion_qb q),
      (select count(*) || ':' || coalesce(md5(string_agg(md5(d::text), ',' order by md5(d::text))), '') from public.diferencias d),
      (select count(*)::text from public.estados_historial)))) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F27 NO se aplicó, no se tocó nada: algo de lo guardado (las balanzas de QuickBooks, las diferencias o su '
                'historial) cambió mientras se pegaba. Vuelve a pegarlo sin nadie cargando balanzas a la vez, y avisa si se repite.';
  end if;
  v_filas := v_filas || 'ok: nada de lo guardado cambió: las balanzas de QuickBooks ya cargadas, las diferencias anotadas y su historial siguen como estaban'::text;
  v_filas := v_filas || 'ok: listo. No hay que hacer nada más (ni «Casar otra vez», ni volver a pegar otro archivo)'::text;
  perform set_config('mx_cf27.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_cf27.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
