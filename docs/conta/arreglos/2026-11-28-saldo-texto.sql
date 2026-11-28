-- =====================================================================
-- Arreglo C-F23 (28-nov-2026): EL SALDO ESCRITO CON UN ESPACIO O CON COMA
-- DECIMAL. Para la base de Supabase, con el banco (c6-banco.sql) de la
-- marca 2026111401 pegado. Se pega ENTERO en el SQL Editor y se ejecuta
-- (Run) de una vez. Pegarlo dos veces no cambia nada.
--
-- POR QUÉ. En Contabilidad → Conciliar, la casilla «Saldo final del
-- statement» la lee fn_banco_saldo_texto, la misma que lee lo que se
-- escribe en la apertura, los préstamos, los prepagados, el journal de la
-- nómina y los lotes a mano o en CSV. Quitaba TODOS los espacios antes de
-- leer: «25 000.00» se leía 25000.00 y «6 50», 650.00, sin avisar; y
-- «6,50» entraba como 6.50. En Conciliar no registraba nada mal (el saldo
-- del statement no postea), pero podía enseñar una diferencia que no era;
-- en lo que se escribe desde el SQL Editor (apertura, préstamos, pólizas,
-- journal de la nómina, lotes a mano) un número con un espacio dentro sí
-- habría entrado mal. Desde ahora no entra: se pide escrito bien.
--
-- QUÉ HACE: lo mismo que deja la c6-banco.sql de hoy (marca 2026112801),
-- sin volver a pegarla entera.
--   1. fn_banco_saldo_texto lee como la Bandeja (C-F2): con un espacio
--      dentro del número, o con una coma que no es de miles, no lee y dice
--      qué escribir («… escríbelo sin espacios, como 25000.00 o
--      25,000.00.», «… escríbelo con punto: 6.50.»). «25,000.00»,
--      «-1,029.33», «$54,172.37», «-1234.5», «1000», los espacios de los
--      extremos y el «$» delante o detrás se leen como siempre.
--   2. La marca del banco sube a 2026112801 (fn_banco_version).
--   3. Las huellas del banco se sellan otra vez (cambian las de esas dos
--      funciones; las demás quedan igual). Pegado otra vez, ya no hace
--      falta y no se toca nada.
--   No toca ninguna tabla, vista ni permiso, ni nada de lo guardado.
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera: el banco de la
-- marca 2026111401 (o ya de la 2026112801, si se pega otra vez), sus
-- huellas como las dejó su último pegado y sus protecciones en verde. Si
-- no, para con MX000, no toca nada y dice por qué. AL FINAL comprueba en
-- la base lo que arregla y enseña filas que empiezan por «ok:»; si algo no
-- sale como se espera, para con MX000 y no queda nada hecho.
--
-- DESPUÉS: en Contabilidad → Bandeja, toca «Casar otra vez» una vez. Con la
-- marca nueva, lo pendiente se vuelve a proponer (pasa en cada pegado del
-- banco con marca nueva); lo que se propone no cambia.
-- =====================================================================
set local lock_timeout = '500ms';

-- ---------------------------------------------------------------------
-- 1 · LO QUE SE ESPERA ANTES (solo lee).
-- ---------------------------------------------------------------------
do $$
declare
  v_ver bigint;
  v_hue text;
  v_ok  boolean;
  v_det text;
begin
  if to_regprocedure('public.fn_banco_version()') is null or to_regprocedure('public.fn_banco_saldo_texto(text,text)') is null
     or to_regprocedure('public.fn_banco_monto(text,text)') is null or to_regprocedure('public.fn_banco_huellas()') is null
     or to_regprocedure('public.fn_banco_huellas_calcular()') is null or to_regprocedure('public.fn_banco_huellas_sellar()') is null
     or to_regprocedure('public.fn_banco_control(text,text[])') is null then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F23 NO se aplicó, no se tocó nada: esta base no tiene el banco (c6-banco.sql) pegado.';
  end if;
  v_ver := public.fn_banco_version();
  if v_ver is distinct from 2026111401 and v_ver is distinct from 2026112801 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F23 NO se aplicó, no se tocó nada: es para el banco de la marca 2026111401, y esta base tiene '
                       'el de la %s. %s', v_ver,
                       case when v_ver > 2026112801 then 'Ese banco ya trae este arreglo: no hace falta pegarlo.'
                            else 'Pega la c6-banco.sql de hoy, entera (o sus dos partes).' end);
  end if;
  -- (las huellas del banco, como las selló su último pegado: este arreglo
  -- las vuelve a sellar, y encima de algo cambiado lo daría por bueno)
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from public.fn_banco_huellas() h
    full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F23 NO se aplicó, no se tocó nada: lo del banco cambió desde su último pegado (%s). Este arreglo '
                       'vuelve a sellar sus huellas y, encima de algo cambiado, lo daría por bueno. Mira qué es (select * from '
                       'fn_banco_control(''hoy'');) y, si el cambio es bueno, pega la c6-banco.sql de hoy, entera.', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c
   where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F23 NO se aplicó, no se tocó nada: las protecciones del banco no están en verde, y eso va antes '
                       '(o pega la c6-banco.sql de hoy, entera). Lo que dicen: %s', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
end $$;

-- ---------------------------------------------------------------------
-- 2 · LA FUNCIÓN: la de la c6-banco.sql de hoy (su sección 2), tal cual.
-- ---------------------------------------------------------------------
-- Un saldo o un monto que escribe Edgar, o que copia de un statement
-- («25,000.00», «-1,029.33», «$54,172.37», «-1234.5»): con coma de miles o
-- sin ella, dos decimales como mucho. Vacío o nulo: nulo. Es el lector de
-- todo lo que se teclea: la conciliación, la apertura, los préstamos, los
-- prepagados, el journal de la nómina y los lotes a mano o en CSV (antes
-- un lote rechazaba «54,172.37», que fn_conciliar sí aceptaba).
-- (C-F23, 28-nov: ver «C-F23», arriba) Como fn_bandeja_monto_escrito (c17),
-- con signo: un blanco dentro («6 50») o una coma que no es de miles
-- («6,50») no se lee (MX005, y dice cómo escribirlo).
create or replace function public.fn_banco_saldo_texto(p text, p_que text)
returns numeric
language plpgsql
immutable
set search_path = public, pg_temp
as $$
declare
  v text := regexp_replace(regexp_replace(btrim(regexp_replace(coalesce(p, ''),
              '[\u0009-\u000D\u0085\u00A0\u1680\u2000-\u200D\u2028\u2029\u202F\u205F\u2060\u3000\uFEFF]', ' ', 'g')),
              '^([+-]?) *[$] *', '\1'), ' *[$]$', '');
begin
  if v = '' then
    return null;   -- no vino: quien llama decide si hacía falta
  end if;
  if position(' ' in v) > 0 then
    raise exception using errcode = 'MX005',
      message = format('%s: «%s» lleva un espacio dentro (puede ser uno que no se ve, si se copió) y así no es un monto; escríbelo '
                       'sin espacios, como 25000.00 o 25,000.00.', p_que, p);
  end if;
  if position(',' in v) > 0 and v !~ '^[+-]?[0-9]{1,3}(,[0-9]{3})+(\.[0-9]*)?$' then
    raise exception using errcode = 'MX005',
      message = format('%s: «%s» lleva una coma que no es de miles; escríbelo con punto%s.', p_que, p,
                       case when v ~ '^[+-]?[0-9]+,[0-9]{1,2}$' then ': ' || replace(v, ',', '.')
                            else ', como 6.50 (la coma, solo para los miles: 25,000.00)' end);
  end if;
  return fn_banco_monto(replace(v, ',', ''), p_que);
end $$;
revoke execute on function public.fn_banco_saldo_texto(text, text) from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------
-- 3 · LA MARCA: la de la c6-banco.sql de hoy (su sección 0, y su
--     comentario, de la 13), tal cual.
-- ---------------------------------------------------------------------
-- La MARCA de esta versión (AAAAMMDDNN), como las de c2, c3 y c4: la fase
-- que necesite un c6 más nuevo la mira. No lee nada; nadie de la API la
-- ejecuta.
create or replace function public.fn_banco_version()
returns bigint
language sql
immutable
set search_path = public, pg_temp
as $$ select 2026112801::bigint $$;
revoke execute on function public.fn_banco_version() from public, anon, authenticated, service_role;
comment on function public.fn_banco_version()                       is 'c6: la marca de esta versión del banco (AAAAMMDDNN).';

-- ---------------------------------------------------------------------
-- 4 · EL SELLO de las huellas del banco, como al final de c6-banco.sql (las
--     del libro, las de c2, no cambian: no miran estas dos funciones). Solo
--     si algo cambió: pegado otra vez, todo está ya como queda, y no se
--     vuelve a sellar (ni la hora del sello cambia).
-- ---------------------------------------------------------------------
do $$
begin
  if exists (select 1
               from public.fn_banco_huellas() h
               full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    perform public.fn_banco_huellas_sellar();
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
  r       record;
begin
  if public.fn_banco_version() is distinct from 2026112801 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F23 NO se aplicó, no se tocó nada: la marca del banco quedó en %s, y es 2026112801.',
                       public.fn_banco_version());
  end if;
  v_filas := v_filas || 'ok: la marca del banco es 2026112801'::text;
  -- lo que ya no se lee: con un espacio dentro, o con coma decimal
  for r in select * from (values (1, '6 50', 'lleva un espacio dentro'), (2, '25 000.00', 'lleva un espacio dentro'),
                                 (3, '6,50', 'lleva una coma que no es de miles; escríbelo con punto: 6.50.')) as t(k, x, dice)
           order by t.k loop
    v_err := null;
    v_n := null;
    begin
      v_n := public.fn_banco_saldo_texto(r.x, 'El saldo del statement');
    exception when sqlstate 'MX005' then
      v_err := sqlerrm;
    end;
    if v_err is null or position(r.dice in v_err) = 0 then
      raise exception using errcode = 'MX000',
        message = format('El arreglo C-F23 NO se aplicó, no se tocó nada: «%s» %s.', r.x,
                         coalesce('no dijo lo que tenía que decir: ' || v_err, 'se sigue leyendo, como ' || coalesce(v_n::text, 'nulo')));
    end if;
    v_filas := v_filas || format('ok: «%s» ya no se lee: %s', r.x, v_err);
  end loop;
  -- lo que se sigue leyendo como siempre
  for r in select * from (values (4, '25,000.00', 25000.00), (5, '$54,172.37', 54172.37), (6, '-1234.5', -1234.50)) as t(k, x, e)
           order by t.k loop
    v_err := null;
    v_n := null;
    begin
      v_n := public.fn_banco_saldo_texto(r.x, 'El saldo del statement');
    exception when others then
      v_err := sqlerrm;
    end;
    if v_n is distinct from r.e then
      raise exception using errcode = 'MX000',
        message = format('El arreglo C-F23 NO se aplicó, no se tocó nada: «%s» tiene que leerse %s, y %s.', r.x, r.e,
                         coalesce('dijo: ' || v_err, 'se leyó ' || coalesce(v_n::text, 'nulo')));
    end if;
    v_filas := v_filas || format('ok: «%s» se lee %s', r.x, v_n);
  end loop;
  -- las huellas, selladas con lo de hoy, y las protecciones del banco en verde
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from public.fn_banco_huellas() h
    full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F23 NO se aplicó, no se tocó nada: las huellas del banco no quedaron selladas (%s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c
   where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F23 NO se aplicó, no se tocó nada: las protecciones del banco no quedaron en verde. Lo que dicen: %s',
                       coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  v_filas := v_filas || format('ok: las huellas del banco, selladas con lo de hoy (%s), y sus protecciones en verde',
                               (select count(*) from public.fn_banco_huellas()));
  v_filas := v_filas || 'ok: listo. Ahora, en Contabilidad → Bandeja, toca «Casar otra vez» una vez (lo pendiente se vuelve a proponer con la marca nueva)'::text;
  perform set_config('mx_cf23.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_cf23.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
