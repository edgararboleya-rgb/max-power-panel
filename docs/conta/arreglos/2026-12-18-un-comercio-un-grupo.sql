-- =====================================================================
-- Arreglo del 18-dic-2026 (C-F34): UN COMERCIO, UN GRUPO. Para la base que
-- ya tiene pegado el arreglo de lo que cobra la propia tarjeta
-- (docs/conta/arreglos/2026-12-18-cargos-emisor.sql: la Bandeja de la marca
-- 2026121801). Se pega ENTERO en el SQL Editor y se ejecuta (Run) de una
-- vez. Pegarlo dos veces no cambia nada (la segunda dice «ya tenía»).
--
-- POR QUÉ. El banco escribe el mismo comercio de formas distintas: con el
-- número de la tienda, con un teléfono, con la ciudad, con «AplPay» delante
-- cuando pagas con el teléfono, con el nombre cortado y la ciudad pegada
-- («THE HOME DEPOTAMPA FL»), con otra ortografía («WAL-MART», «WM
-- SUPERCENTER», «Walmart2000…»). La Bandeja hacía un grupo por cada forma:
-- una misma ferretería salía en tres o cuatro grupos, y había que contestar
-- cada uno.
--
-- QUÉ HACE: lo mismo que deja la c17-bandeja.sql de hoy (marca 2026121802),
-- sin volver a pegarla entera.
--   · Todas las formas de un mismo comercio van a UN grupo: no cuentan la
--     cartera del teléfono («AplPay»), lo que pone delante el procesador, el
--     número de la tienda, el teléfono, la fecha, la ciudad (también la de
--     dos o tres palabras) ni un número largo pegado al nombre; y una
--     cadena conocida se reconoce aunque el banco la corte y le pegue la
--     ciudad (lo hace cuando pagas con el teléfono).
--   · Lo comprado a plazos (Klarna, Affirm, Afterpay, Sezzle) va en el
--     grupo de la financiadora, NUNCA mezclado con la tienda donde se
--     compró. PayPal sigue como estaba (con su tienda de detrás, aparte de
--     esa tienda).
--   · Dos comercios distintos nunca se juntan: una cadena solo se
--     reconoce escrita entera (o cortada por el banco, como arriba). Un
--     comercio cuyo nombre solo EMPIEZA como el de una cadena («City
--     Electronics» y «City Electric») es otro comercio, con su grupo y
--     sus reglas: lo que dijiste que «entre solo» de la cadena no lo toca.
--   · LO QUE NO PUEDE: si el banco corta el nombre de un comercio que la app
--     no conoce y le pega la ciudad, esa forma sigue en un grupo aparte.
--   · OJO CON LO QUE RECUERDAS: lo recordado va por el nombre del grupo. Si
--     una regla tuya estaba guardada con un nombre de los de antes («APLPAY
--     …»), deja de aplicarse (no se borra, sigue en «Lo que recuerdo»): la
--     primera vez que contestes ese comercio se guarda con el nombre nuevo.
--     Una fila «ok» dice cuáles son, si hay alguna.
--
-- LO QUE NO TOCA: el libro (al pegarlo no se registra nada), ningún
-- movimiento del banco, lo que recuerdas, lo ya contestado, ninguna tabla
-- ni permiso. Cambia UNA función de la Bandeja (la que saca el nombre del
-- comercio de lo que escribe el banco) y la marca pasa a 2026121802.
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera; si no, para con
-- MX000, no toca nada y dice qué pegar antes. AL FINAL enseña filas «ok:»;
-- si algo no sale como se espera, para con MX000 y no queda nada hecho.
--
-- DESPUÉS: nada que tocar. Al abrir la Bandeja, los grupos ya salen juntos
-- (no hace falta «Casar otra vez»).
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
  -- función (con sus argumentos), su huella en la Bandeja de la marca 2026121801 («-»: es nueva, no estaba) y la de hoy
  c_esperado constant text[][] := array[
    array['fn_bandeja_version()', 'a82ddc60dccb623bcd80ef3eb7be9143', '37d49ca7a9176365e1d57bc6792ada48'],
    array['fn_bandeja_comercio(text)', '2ce7313fad34b9bbd397b0b27ea702d0', '5ca4aab24e93e3ed51dd4d0f3590ebb9']];
begin
  if to_regprocedure('public.fn_bandeja_version()') is null or to_regprocedure('public.fn_bandeja_leer(jsonb)') is null
     or to_regprocedure('public.fn_bandeja_hacer(uuid,text,jsonb,jsonb)') is null or to_regclass('public.bandeja_config') is null
     or to_regclass('public.bandeja_hechos') is null or to_regclass('public.bandeja_memoria') is null then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 18-dic («un comercio, un grupo») NO se aplicó, no se tocó nada: esta base no tiene la Bandeja nueva (c17-bandeja.sql) pegada.';
  end if;
  if not public.fn_desde_editor() then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 18-dic («un comercio, un grupo») NO se aplicó, no se tocó nada: se pega en el SQL Editor de Supabase.';
  end if;
  v_ver := public.fn_bandeja_version();
  if v_ver is distinct from 2026121801 and v_ver is distinct from 2026121802 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («un comercio, un grupo») NO se aplicó, no se tocó nada: es '
                       'para la Bandeja de la marca 2026121801, y esta base tiene la de la %s. %s', v_ver,
                       case when v_ver > 2026121802 then 'Esa Bandeja ya trae este arreglo: no hace falta pegarlo.'
                            when v_ver < 2026121801
                            then 'Falta pegar antes el arreglo de lo que cobra la propia tarjeta (2026-12-18-cargos-emisor.sql, que deja la marca 2026121801; y antes de él, el lote del 14-dic). Este va después.'
                            else 'Avisa antes de seguir.' end);
  end if;
  -- (lo que las funciones de hoy llaman, y las columnas que leen)
  foreach v_x in array array['fn_bandeja_contraparte', 'fn_bandeja_emisor', 'fn_bandeja_sugerida', 'fn_bandeja_leer', 'fn_bandeja_control', 'fn_desde_editor', 'es_dueno'] loop
    if not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = v_x) then
      v_f := v_f || case when v_f = '' then '' else ', ' end || v_x;
    end if;
  end loop;
  select v_f || case when v_f <> '' and count(*) > 0 then ', ' else '' end || coalesce(string_agg(x.t || '.' || x.c, ', '), '') into v_f
    from (values ('movimientos_banco', 'propuesta'), ('movimientos_banco', 'desc_norm'), ('bandeja_memoria', 'clave'), ('bandeja_memoria', 'activa'))
         as x(t, c)
   where not exists (select 1 from information_schema.columns k where k.table_schema = 'public' and k.table_name = x.t and k.column_name = x.c);
  if v_f <> '' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («un comercio, un grupo») NO se aplicó, no se tocó nada: a esta base le falta algo de lo que da por hecho (%s). '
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
      v_mal := v_mal || format('%s%s no es la de la marca 2026121801 ni la de hoy (su huella es %s)',
                               case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1], v_h);
    end if;
  end loop;
  if v_mal <> '' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («un comercio, un grupo») NO se aplicó, no se tocó nada: %s. Alguien las cambió, y este arreglo las pisaría. Avisa '
                       'antes de seguir; si el cambio es bueno, se pega la c17-bandeja.sql de hoy, entera.', v_mal);
  end if;
  -- (la marca dice lo mismo que las funciones de la Bandeja; y no quedó a medias)
  if (v_ver = 2026121802 and v_vie > 0) or (v_ver = 2026121801 and v_nue > 0) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («un comercio, un grupo») NO se aplicó, no se tocó nada: la Bandeja dice que es de la marca %s, pero sus funciones no '
                       'son las de esa marca. Pega la c17-bandeja.sql de hoy, entera.', v_ver);
  end if;
  -- (ninguna función de la Bandeja es SECURITY DEFINER ni es de anon: lo que este arreglo deja tampoco)
  select string_agg(p.proname, ', ' order by p.proname) into v_x
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%'
     and (p.prosecdef or has_function_privilege('anon', p.oid, 'execute'));
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («un comercio, un grupo») NO se aplicó, no se tocó nada: los permisos de la Bandeja no están como los deja su archivo '
                       '(%s). Eso va antes: pega la c17-bandeja.sql de hoy, entera.', left(v_x, 400));
  end if;
  -- (en cuántos comercios distintos salen hoy los cargos que esperan: para decirlo al final)
  perform set_config('mx_f34.antes',
    (select count(distinct public.fn_bandeja_contraparte(mb.desc_norm, mb.memo, mb.monto, mb.tipo_banco, mb.cheque)->>'clave')::text
       from public.movimientos_banco mb
      where mb.estado = 'pendiente' and mb.monto < 0
        and coalesce(mb.propuesta->>'motivo', 'sin_propuesta') in ('sin_ticket', 'clasificar', 'dudosa', 'sin_propuesta')), true);
  -- (y lo que recuerdas de un comercio que HOY casa con algún cargo: para decir al final cuáles dejan de casar)
  perform set_config('mx_f34.mem',
    (select coalesce(string_agg(bm.clave, chr(10)), '')
       from public.bandeja_memoria bm
      where bm.activa and bm.clave like 'C:%'
        and exists (select 1 from public.movimientos_banco mb
                     where mb.monto < 0
                       and public.fn_bandeja_contraparte(mb.desc_norm, mb.memo, mb.monto, mb.tipo_banco, mb.cheque)->>'clave' = bm.clave)), true);
  perform set_config('mx_f34.ya', case when v_ver = 2026121802 then 'ya' else 'antes' end, true);
  -- la foto de lo guardado, para comprobar al final que nada cambió; y los cuadres de antes
  perform set_config('mx_f34.foto_sql', $q$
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
  execute current_setting('mx_f34.foto_sql') into v_x;
  perform set_config('mx_f34.foto', v_x, true);
  perform set_config('mx_f34.cuadres',
    (select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok), true);
end $$;

-- ---------------------------------------------------------------------
-- 2 · LA BANDEJA NUEVA: lo de la c17-bandeja.sql de hoy, tal cual: la
--     marca y la función que saca el nombre del comercio de lo que escribe
--     el banco.
-- ---------------------------------------------------------------------
create or replace function public.fn_bandeja_version() returns bigint
language sql immutable
set search_path = public, pg_temp
as $$ select 2026121802::bigint $$;
revoke execute on function public.fn_bandeja_version() from public, anon, service_role;
grant  execute on function public.fn_bandeja_version() to authenticated;
comment on function public.fn_bandeja_version() is 'c17: la marca de la versión pegada de c17-bandeja.sql.';

create or replace function public.fn_bandeja_comercio(p text) returns text
language plpgsql immutable
set search_path = public, pg_temp
as $$
declare
  c_delante   constant text[] := array['POS', 'DEBIT', 'CREDIT', 'PURCHASE', 'CHECKCARD', 'CARD', 'DBT', 'CRD', 'VISA', 'MASTERCARD',
                                       'RECURRING', 'ONLINE', 'ACH', 'WEB', 'PPD', 'CCD', 'ELECTRONIC', 'WITHDRAWAL', 'EXTERNAL',
                                       'PAYMENT', 'PMT', 'BILL', 'BILLPAY', 'SQ', 'TST', 'PP', 'SP', 'PY', 'DD', 'THE', 'PREAUTHORIZED',
                                       'DIRECT', 'DEP', 'MISC', 'INTERNET', 'AUTHORIZED', 'ON',
                                       -- (18-dic, C-F34) la cartera del teléfono y lo que pone delante el procesador del cobro
                                       'APLPAY', 'APPLEPAY', 'GGLPAY', 'GOOGLEPAY', 'GPAY', 'BT'];
  -- (sin los que también son una palabra o una sigla de empresa: CO, PA, IN, LA, ME, OR, OK, DE, AL, HI, OH, ID. «ZZ LUMBER CO» no
  -- es una ferretería de Colorado)
  c_estados   constant text[] := array['AK', 'AZ', 'AR', 'CA', 'CT', 'FL', 'GA', 'IL', 'IA', 'KS', 'KY', 'MD', 'MA', 'MI', 'MN', 'MS',
                                       'MO', 'MT', 'NE', 'NV', 'NH', 'NJ', 'NM', 'NY', 'NC', 'ND', 'RI', 'SC', 'SD', 'TN', 'TX', 'UT',
                                       'VT', 'VA', 'WA', 'WV', 'WI', 'WY', 'DC', 'PR'];
  c_sueltas   constant text[] := array['WWW', 'COM', 'NET', 'ORG', 'HTTPS', 'HTTP', 'INC', 'LLC', 'CORP', 'LTD'];
  -- (cómo se paga, no a quién: detrás del nombre no cuenta; tampoco las siglas de un cobro por ACH)
  c_ruido     constant text[] := array['AUTOPAY', 'PAYMENT', 'PAYMENTS', 'PMT', 'PMTS', 'PYMT', 'EPAY', 'EPAYMENT', 'BILLPAY', 'PPD', 'CCD', 'ACH',
                                       'ID'];
  c_genericas constant text[] := array['CHECK', 'CHEQUE', 'CHK', 'ATM', 'DEPOSIT', 'TRANSFER', 'XFER', 'FEE', 'WIRE', 'ZELLE', 'VENMO',
                                       'CASHAPP', 'MOBILE', 'REMOTE', 'CASH', 'COUNTER', 'BRANCH', 'TELLER', 'INTEREST', 'ID', 'REF',
                                       'NUMBER', 'NO', 'PAYMENT', 'PURCHASE', 'DEBIT', 'CREDIT', 'CARD', 'ONLINE', 'WITHDRAWAL',
                                       'FEDWIRE', 'RTP', 'CHIPS', 'THANK', 'AUTOPAY'];
  c_una       constant text[] := array['DOORDASH', 'GRUBHUB', 'INSTACART', 'LYFT', 'AMAZON', 'NETFLIX', 'SPOTIFY', 'KLARNA', 'AFFIRM',
                                       'AFTERPAY', 'SEZZLE', 'APPLE', 'SUNPASS', 'HULU'];
  c_marcas    constant text[] := array['HOME DEPOT', 'LOWES', 'ACE HARDWARE', 'HARBOR FREIGHT', 'NORTHERN TOOL', 'CITY ELECTRIC',
                                       'GRAYBAR', 'FERGUSON', 'GRAINGER', 'WESCO', 'REXEL', 'WALMART', 'WAL MART', 'SAMS CLUB', 'COSTCO',
                                       'TARGET', 'PUBLIX', 'WINN DIXIE', 'WAWA', 'RACETRAC', 'CIRCLE K', '7 ELEVEN', 'SHELL', 'CHEVRON',
                                       'EXXON', 'EXXONMOBIL', 'MOBIL', 'SUNOCO', 'MARATHON', 'SPEEDWAY', 'MURPHY', 'CITGO', 'VALERO',
                                       'MCDONALDS', 'BURGER KING', 'WENDYS', 'CHICK FIL A', 'SUBWAY', 'STARBUCKS', 'DUNKIN', 'TACO BELL',
                                       'CHIPOTLE', 'POLLO TROPICAL', 'AUTOZONE', 'OREILLY', 'ADVANCE AUTO', 'SUNBELT', 'UNITED RENTALS',
                                       -- (18-dic, C-F34) y las otras formas en que el banco escribe algunas (abajo, c_alias)
                                       'WALMART', 'WM SUPERCENTER', 'SAMSCLUB', 'O REILLY', 'WALGREENS', 'WALGREEN', 'CVS'];
  -- (18-dic, C-F34) LA MISMA CADENA ESCRITA DE OTRA FORMA: «forma=marca»
  c_alias     constant text[] := array['WAL MART=WALMART', 'WM SUPERCENTER=WALMART', 'SAMSCLUB=SAMS CLUB', 'O REILLY=OREILLY',
                                       'WALGREEN=WALGREENS'];
  -- (18-dic, C-F34) LA CARTERA DEL TELÉFONO. Con ella delante, el banco escribe el nombre en veinte letras justas y le pega la
  -- ciudad: «APLPAY THE HOME DEPO» + «ZZTOWN FL». Solo ahí (abajo) se reconoce una cadena cortada
  c_cartera   constant text[] := array['APLPAY', 'APPLEPAY', 'GGLPAY', 'GOOGLEPAY', 'GPAY'];
  c_letras    constant text := 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  -- (18-dic, C-F34) LA CIUDAD DE DOS O TRES PALABRAS delante del estado: por cómo empieza («SAN FRANCISCO», «NEW PORT RICHEY»,
  -- «WEST PALM BEACH») o por cómo acaba («MIAMI BEACH», «LAKE CITY»)
  c_ciudad    constant text[] := array['SAN', 'SAINT', 'ST', 'SANTA', 'FORT', 'FT', 'NEW', 'PORT', 'LAS', 'LOS', 'BOCA', 'CAPE', 'PUNTA',
                                       'WINTER', 'CORAL', 'PALM', 'LAKE', 'WEST', 'NORTH', 'SOUTH', 'EAST'];
  c_ciudad_f  constant text[] := array['BEACH', 'CITY', 'SPRINGS', 'PARK', 'GARDENS', 'LAKES', 'HEIGHTS', 'HILLS', 'HARBOR', 'SHORES'];
  c_union     constant text[] := array['DE', 'DEL', 'LA', 'LAS', 'LOS', 'EL', 'Y', 'OF', 'AND', 'THE'];
  c_dig       constant text := '0123456789';
  v  text := upper(btrim(coalesce(p, '')));
  v0 text;
  s  text;
  e  text;
  m  text[];
  w  text[];
  r  text[] := '{}';
  x  text;
  y  text;
  i  int := 1;
  n  int;
  k  int;
begin
  if v = '' then
    return null;
  end if;
  if position('ORIG CO NAME ' in v) > 0 then
    m := regexp_match(v, 'ORIG CO NAME (.+?)(?: ORIG ID| CO ENTRY| SEC | DESC | IND ID| IND NAME| TRN |$)');
    if m is not null then
      v := m[1];
    end if;
  end if;
  v := translate(v, '#*&', '   ');
  v0 := btrim(v);
  -- (el apóstrofo que c6 volvió un espacio: «LOWE S» → «LOWES», «MCDONALD S» → «MCDONALDS»)
  if position(' S ' in v || ' ') > 0 then
    v := regexp_replace(v, '\m([A-Z]{3,}) S\M', '\1S', 'g');
  end if;
  w := array_remove(string_to_array(btrim(v), ' '), '');
  n := coalesce(array_length(w, 1), 0);
  e := ' ' || v || ' ';
  -- lo que el banco pone delante (la forma de pago, la fecha, el número de la tarjeta), fuera; nunca hasta dejarlo vacío
  while i < n loop
    x := w[i];
    if x = any (c_delante) or (length(x) >= 4 and translate(x, c_dig, '') = '')
       or (left(x, 1) = 'X' and ltrim(x, 'X') <> '' and translate(ltrim(x, 'X'), c_dig, '') = '') then
      i := i + 1;
    elsif length(x) <= 2 and translate(x, c_dig, '') = '' and length(w[i + 1]) <= 2 and translate(w[i + 1], c_dig, '') = '' and i + 1 < n then
      i := i + 2;   -- una fecha: «11 02»
    elsif length(x) <= 2 and translate(x, c_dig, '') = x and length(w[i + 1]) >= 3 and translate(w[i + 1], c_dig, '') = '' and i + 1 < n then
      i := i + 2;   -- (18-dic, C-F34) dos letras del procesador y su número delante del nombre: «PC 9999 ZZ SUPPLY»
    else
      exit;
    end if;
  end loop;
  -- (18-dic, C-F34) UNA CADENA CORTADA CON LA CIUDAD PEGADA («APLPAY THE HOME DEPOZZTOWN FL», «APLPAY BT DD DOORDAZZTOWN FL»).
  -- Solo donde el banco corta de verdad: con la cartera del teléfono delante, el estado al final y el corte en la letra veinte,
  -- en mitad de una palabra (o hasta tres letras antes: una por cada cosa del procesador que había delante con su signo, que c6
  -- dejó en un espacio menos). Ahí, lo que queda del nombre tiene que ser, ENTERO, el comienzo de una cadena conocida (seis
  -- letras o más), o una plataforma (de siete letras o más) con la tienda de detrás pegada. En cualquier otro sitio un nombre
  -- que empieza como una cadena es OTRO comercio («CITY ELECTRONICS REPAIR» no es «CITY ELECTRIC», ni «HOME DEPOSIT» es «HOME
  -- DEPOT»): la clave decide el grupo, lo recordado y lo que entra solo, y ahí no se adivina
  y := null;
  if n >= 3 and i >= 2 and w[1] = any (c_cartera) and w[n] = any (c_estados) then
    k := 0;
    for j in 2 .. i - 1 loop
      k := k + case when w[j] = 'THE' then 0 else 1 end;
    end loop;
    for j in reverse 20 .. 20 - least(k, 3) loop
      continue when position(substr(v0, j, 1) in c_letras) = 0 or position(substr(v0, j + 1, 1) in c_letras) = 0;
      m := array_remove(string_to_array(left(v0, j), ' '), '');
      s := array_to_string(m[i:], ' ');
      continue when length(s) < 6;
      select b.b into y from unnest(c_marcas || c_una) as b(b)
       where left(b.b, length(s)) = s or (length(b.b) >= 7 and b.b = any (c_una) and left(s, length(b.b)) = b.b)
       order by length(b.b) desc limit 1;
      exit when y is not null;
    end loop;
  end if;
  if y is not null then
    r := string_to_array(y, ' ');
  else
    for j in i .. n loop
      x := w[j];
      exit when translate(x, c_dig, '') <> x and cardinality(r) > 0;
      continue when x = any (c_sueltas) or (cardinality(r) > 0 and x = any (c_ruido));
      -- (18-dic, C-F34) la primera palabra con un número LARGO pegado detrás (seis cifras o más: una referencia, «ZZMART200099999999»):
      -- la palabra, y ahí acaba el nombre. Con un número corto es parte del nombre («SUPER8 MOTEL» no es «SUPER1 FOODS»)
      if cardinality(r) = 0 and translate(x, c_dig, '') <> x then
        y := rtrim(x, c_dig);
        if length(y) >= 4 and translate(y, c_dig, '') = y and length(x) - length(y) >= 6 then
          r := r || y;
          exit;
        end if;
      end if;
      -- (la plataforma escrita dos veces seguidas: «GOOGLE GOOGLE ONE»)
      continue when cardinality(r) = 1 and x = r[1];
      r := r || x;
      -- (18-dic, C-F34: hasta siete, para ver la ciudad y el estado detrás de un nombre de tres palabras; el nombre sigue siendo de tres)
      exit when cardinality(r) >= 7;
    end loop;
  end if;
  if cardinality(r) = 0 then
    return null;
  end if;
  if r[1] = 'AMZN' then
    r[1] := 'AMAZON';
  elsif r[1] = 'MSFT' then
    r[1] := 'MICROSOFT';
  end if;
  if r[1] = 'GOOGLE' then
    -- (por la descripción entera: «GOOGLE ADS1234567» trae el número pegado, y la palabra con números ya no está en el nombre)
    r := case when position(' GOOGLE ADS' in e) > 0 or position(' GOOGLE ADWORDS' in e) > 0 then array['GOOGLE', 'ADS']
              when position(' GOOGLE YOUTUBE' in e) > 0 then array['GOOGLE', 'YOUTUBE']
              when r[2] in ('WORKSPACE', 'GSUITE', 'STORAGE', 'CLOUD', 'ONE', 'DOMAINS', 'FI', 'PLAY', 'NEST', 'VOICE') then r[1:2]
              else r[1:1] end;
  elsif r[1] = 'MICROSOFT' then
    r := case when 'XBOX' = any (r) then array['MICROSOFT', 'XBOX'] else r[1:1] end;
  elsif r[1] = 'INTUIT' then
    r := case when position('QBOOKS' in e) > 0 or position('QUICKBOOKS' in e) > 0 or position(' QB ' in e) > 0 or position(' QBO ' in e) > 0
              then array['INTUIT', 'QUICKBOOKS'] else r[1:1] end;
  elsif r[1] = 'PAYPAL' then
    r := r[1:least(3, cardinality(r))];
  elsif r[1] = any (c_una) then
    r := r[1:1];
  elsif r[1] = 'UBER' then
    r := case when cardinality(r) > 1 and r[2] = 'EATS' then r[1:2] else r[1:1] end;
  else
    select b.b into x from unnest(c_marcas) as b(b) where array_to_string(r, ' ') || ' ' like b.b || ' %' order by length(b.b) desc limit 1;
    if x is not null then
      -- (18-dic, C-F34) la misma cadena escrita de otra forma: una sola marca
      select split_part(a.a, '=', 2) into y from unnest(c_alias) as a(a) where split_part(a.a, '=', 1) = x;
      r := string_to_array(coalesce(y, x), ' ');
    elsif cardinality(r) >= 3 and r[cardinality(r)] = any (c_estados) then
      -- (18-dic, C-F34) el estado y su ciudad: de una palabra, o de dos o tres si empieza o acaba como las que lo son («SAN
      -- FRANCISCO», «MIAMI BEACH», «NEW PORT RICHEY»). Por la ciudad de más de una palabra el nombre nunca baja de DOS: «ZZ WEST
      -- ELECTRIC FL» y «ZZ NORTH PLUMBING FL» no son la misma «ZZ» (esas palabras también son de nombres de empresa)
      k := cardinality(r) - 2;
      if k >= 3 and (r[k] = any (c_ciudad) or r[k + 1] = any (c_ciudad_f)) then
        k := k - 1;
        if k >= 3 and r[k] = any (c_ciudad) then
          k := k - 1;
        end if;
      end if;
      r := r[1:k];
    elsif cardinality(r) = 2 and r[2] = any (c_estados) then
      r := r[1:1];
    end if;
    if cardinality(r) > 3 then
      r := case when r[3] = any (c_union) then r[1:4] else r[1:3] end;
    end if;
  end if;
  x := array_to_string(r, ' ');
  if length(x) < 3 or translate(x, c_dig || ' ', '') = '' or r[1] = any (c_genericas) then
    return null;
  end if;
  return x;
end $$;
revoke execute on function public.fn_bandeja_comercio(text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_comercio(text) to authenticated;
comment on function public.fn_bandeja_comercio(text) is 'c17: el nombre del comercio de una descripción normalizada del banco (sin la forma de pago ni la cartera del teléfono, la fecha, el número de tienda, la ciudad ni el estado; una cadena conocida, su marca, también escrita de otra forma o cortada por el banco con la ciudad pegada; una financiadora, ella sola; una plataforma de uso mixto, con qué es; tres palabras como mucho); nulo si no hay comercio.';

-- ---------------------------------------------------------------------
-- 3 · LO QUE SE COMPRUEBA EN LA BASE (solo lee). Si algo no sale como se
--     espera, para con MX000 y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
do $$
declare
  v_filas text[] := '{}';
  v_ya    boolean := current_setting('mx_f34.ya', true) = 'ya';
  v_x     text;
  v_h     text;
  v_mal   text := '';
  v_l     jsonb;
  v_n     int;
  v_q     int;
  v_b     bigint;
  v_t     text;
  c_hoy constant text[][] := array[
    array['fn_bandeja_version()', '37d49ca7a9176365e1d57bc6792ada48'],
    array['fn_bandeja_comercio(text)', '5ca4aab24e93e3ed51dd4d0f3590ebb9']];
begin
  if public.fn_bandeja_version() is distinct from 2026121802 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («un comercio, un grupo») NO se aplicó, no se tocó nada: la marca de la Bandeja quedó en %s, y es 2026121802.',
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
      message = format('El arreglo del 18-dic («un comercio, un grupo») NO se aplicó, no se tocó nada: no quedó como debe (%s). Pega el archivo entero, sin cortar, y '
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
      message = format('El arreglo del 18-dic («un comercio, un grupo») NO se aplicó, no se tocó nada: los permisos no quedaron como deben (%s).', left(v_x, 400));
  end if;
  v_filas := v_filas || case when v_ya
    then 'ok: ya tenía este arreglo (la Bandeja de la marca 2026121802): no cambió nada, y se comprobó otra vez'
    else 'ok: la marca de la Bandeja es 2026121802' end::text;
  -- LA BANDEJA SE LEE como siempre (una lectura corta: las primeras tarjetas, sin registrar nada)
  v_l := public.fn_bandeja_leer('{"max": 3, "ms": 1500}');
  if v_l is null or (v_l->>'version')::bigint is distinct from 2026121802 or jsonb_typeof(v_l->'tarjetas') is distinct from 'object' then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 18-dic («un comercio, un grupo») NO se aplicó, no se tocó nada: la Bandeja no se pudo leer después de pegarlo. Avisa.';
  end if;
  v_filas := v_filas || format('ok: la Bandeja se lee como siempre (%s movimientos esperando)', (select count(*) from jsonb_object_keys(v_l->'tarjetas')))::text;
  -- EN CUÁNTOS COMERCIOS SALEN LOS CARGOS QUE ESPERAN (sin registrar nada)
  select count(*), count(distinct k.k) into v_n, v_q
    from public.movimientos_banco mb
    cross join lateral (select public.fn_bandeja_contraparte(mb.desc_norm, mb.memo, mb.monto, mb.tipo_banco, mb.cheque)->>'clave' as k) k
   where mb.estado = 'pendiente' and mb.monto < 0
     and coalesce(mb.propuesta->>'motivo', 'sin_propuesta') in ('sin_ticket', 'clasificar', 'dudosa', 'sin_propuesta');
  if not v_ya and v_q > coalesce(nullif(current_setting('mx_f34.antes', true), '')::int, v_q) + 1 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («un comercio, un grupo») NO se aplicó, no se tocó nada: los cargos que esperan salían en %s comercios y con el arreglo saldrían en %s, que son más. Avisa.',
                       current_setting('mx_f34.antes', true), v_q);
  end if;
  v_filas := v_filas || (case when v_ya or nullif(current_setting('mx_f34.antes', true), '') is null
    then format('ok: los %s cargos de comercios que esperan salen en %s comercios distintos', v_n, v_q)
    else format('ok: los %s cargos de comercios que esperan salían en %s comercios distintos; ahora salen en %s (los mismos cargos, mejor juntos: nada se registró)',
                v_n, current_setting('mx_f34.antes', true), v_q) end)::text;
  -- las cadenas y las financiadoras, como deben (con nombres de ejemplo: no miran ningún movimiento)
  select string_agg(t.d, ', ') into v_t
    from (values ('APLPAY THE HOME DEPOZZTOWN FL', 'HOME DEPOT'), ('THE HOME DEPOT #0001 ZZTOWN FL 000001 10 03', 'HOME DEPOT'),
                 ('APLPAY BT DD DOORDASAN FRANCISCO CA', 'DOORDASH'), ('WM SUPERCENTER #001 ZZTOWN FL 10 20', 'WALMART'),
                 ('WALMART20000000000000000000000 AR', 'WALMART'), ('APLPAY LOWE S OF CENZZTOWN FL', 'LOWES'),
                 ('KLARNA DOORDASH WWW KLARNA CO DE 12 13', 'KLARNA'), ('KLARNA THE HOME DEPO WWW KLARNA CO DE', 'KLARNA'),
                 ('AFFIRM PAY 0000AA A 855 000 0000 CA 12 03', 'AFFIRM'), ('PAYPAL HOME DEPOT 402 000 0000', 'PAYPAL HOME DEPOT'),
                 ('HOMEGOODS #001 ZZTOWN FL', 'HOMEGOODS'), ('TARGETZZ SOLUTIONS', 'TARGETZZ SOLUTIONS'),
                 ('CITY ELECTRONICS REPAIR ZZTOWN FL', 'CITY ELECTRONICS REPAIR'), ('HOME DEPOSIT ZZ SERVICES', 'HOME DEPOSIT ZZ'),
                 ('WALMARTINEZ ZZ ELECTRIC', 'WALMARTINEZ ZZ ELECTRIC'), ('APLPAY HOME DEPOSIT ZZ FL', 'HOME DEPOSIT'),
                 ('ZZSUPER8 MOTEL', 'ZZSUPER8 MOTEL'), ('ZZ WEST ELECTRIC FL', 'ZZ WEST')) as t(d, e)
   where public.fn_bandeja_comercio(t.d) is distinct from t.e;
  if v_t is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («un comercio, un grupo») NO se aplicó, no se tocó nada: el nombre del comercio no sale como debe en: %s. Avisa.', left(v_t, 300));
  end if;
  v_filas := v_filas || 'ok: una cadena escrita de varias formas da un solo nombre; lo comprado a plazos va con su financiadora y no con la tienda; y un comercio que solo empieza como una cadena no es ella (comprobado con dieciocho ejemplos)'::text;
  -- LO QUE RECUERDAS de un comercio cuyo nombre cambia con este arreglo (no se toca: se dice). Las reglas que antes casaban con
  -- algún cargo y ahora con ninguno
  if not v_ya then
    select count(*), string_agg('«' || coalesce(nullif(bm.nombre, ''), substr(bm.clave, 3)) || '»', ', ' order by bm.clave)
      into v_n, v_t
      from public.bandeja_memoria bm
     where bm.activa and bm.clave = any (string_to_array(coalesce(current_setting('mx_f34.mem', true), ''), chr(10)))
       and not exists (select 1 from public.movimientos_banco mb
                        where mb.monto < 0
                          and public.fn_bandeja_contraparte(mb.desc_norm, mb.memo, mb.monto, mb.tipo_banco, mb.cheque)->>'clave' = bm.clave);
    v_filas := v_filas || (case when v_n = 0
      then 'ok: todo lo que recuerdas de un comercio sigue valiendo con su nombre de ahora'
      else format('ok: OJO, %s de las cosas que recuerdas %s con un nombre de los de antes (%s): no se %s, pero no se %s hasta que contestes otra vez ese comercio (entonces se guarda con el nombre nuevo)',
                  v_n, case when v_n = 1 then 'está guardada' else 'están guardadas' end, left(v_t, 600),
                  case when v_n = 1 then 'borra' else 'borran' end, case when v_n = 1 then 'aplica' else 'aplican' end) end)::text;
  end if;
  -- nada de lo guardado cambió
  execute current_setting('mx_f34.foto_sql') into v_x;
  if current_setting('mx_f34.foto', true) is distinct from v_x then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 18-dic («un comercio, un grupo») NO se aplicó, no se tocó nada: algo de lo guardado cambió mientras se pegaba (un movimiento, un '
                'asiento, lo que recuerdas). Pégalo otra vez con la app cerrada.';
  end if;
  v_filas := v_filas || 'ok: nada de lo guardado cambió al pegar: los movimientos del banco, los asientos, lo ya contestado, lo que recuerdas y las propuestas de la IA siguen como estaban'::text;
  -- los cuadres de la Bandeja: los mismos que antes de pegar (si alguno ya estaba en rojo, no es de este arreglo)
  select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') into v_x
    from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok;
  if v_x is distinct from current_setting('mx_f34.cuadres', true) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («un comercio, un grupo») NO se aplicó, no se tocó nada: algún cuadre de la Bandeja cambió al pegarlo (antes en rojo: %s; '
                       'después: %s).', coalesce(nullif(current_setting('mx_f34.cuadres', true), ''), 'ninguno'), coalesce(nullif(v_x, ''), 'ninguno'));
  end if;
  v_filas := v_filas || case when v_x = '' then 'ok: los cuadres de la Bandeja, en verde'
    else 'ok: los cuadres de la Bandeja están igual que antes de pegar. OJO, no es de este arreglo y ya estaba así: en rojo, ' || v_x end::text;
  v_filas := v_filas || 'ok: listo. No hay que tocar nada más: al abrir la Bandeja, los grupos ya salen juntos'::text;
  perform set_config('mx_f34.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_f34.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
