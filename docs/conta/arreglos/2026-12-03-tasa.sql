-- =====================================================================
-- Arreglo C-F25 (3-dic-2026): LA TASA DE UN PRÉSTAMO ESCRITA CON UN
-- ESPACIO DENTRO. Para la base de Supabase, con el banco (c6-banco.sql) de
-- la marca 2026112801 pegado (la del arreglo C-F23, el del saldo). Se pega
-- ENTERO en el SQL Editor y se ejecuta (Run) de una vez. Pegarlo dos veces
-- no cambia nada.
--
-- POR QUÉ. Al dar de alta o cambiar un préstamo desde el SQL Editor
-- (fn_prestamo_guardar), la tasa de interés se leía quitando TODOS los
-- espacios y todos los «%»: «6 9» se leía 69 %, «1 5», 15 %, y «6%9», 69 %,
-- sin avisar. La tasa reparte cada cuota entre capital e interés: una tasa
-- mal leída pondría mal el interés de cada cuota en el libro. Desde ahora
-- no entra: se pide escrita bien. Y de paso, cuando lo que se escribe como
-- saldo o monto ni siquiera es un número («(1,234.56)», «1,234.56 CR»,
-- «USD 25.00»), el mensaje dice que no es un monto, en vez de hablar de la
-- coma o del espacio.
--
-- QUÉ HACE: lo mismo que deja la c6-banco.sql de hoy (marca 2026120301),
-- sin volver a pegarla entera.
--   1. fn_banco_saldo_texto: lo que ni siquiera es un número dice «… no es
--      un monto.». Lee y rechaza exactamente lo mismo que antes, con el
--      mismo código.
--   2. fn_prestamo_guardar lee la tasa quitando solo los blancos de los
--      extremos y el «%» de delante o de detrás («6.99 %», «% 6.99»). Un
--      espacio dentro del número no se lee y dice qué escribir («…
--      escríbela sin espacios, como 6.99.»); un «%» entre las cifras
--      tampoco. «6.99», «6,99», «6.99%» y «6.99 %» se leen como siempre:
--      6.99 %. Lo demás del préstamo, igual.
--   3. La marca del banco sube a 2026120301 (fn_banco_version).
--   4. Las huellas del banco se sellan otra vez (cambian las de esas tres
--      funciones; las demás quedan igual). Pegado otra vez, ya no hace
--      falta y no se toca nada.
--   No toca ninguna tabla, vista ni permiso, ni nada de lo guardado: los
--   préstamos que ya están no cambian (su tasa está guardada como número).
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera: el banco de la
-- marca 2026112801 (o ya de la 2026120301, si se pega otra vez), sus
-- huellas como las dejó su último pegado y sus protecciones en verde. Si
-- no, para con MX000, no toca nada y dice por qué. AL FINAL comprueba en
-- la base lo que arregla (la tasa, con un préstamo de prueba que se
-- deshace al momento: no queda nada) y enseña filas que empiezan por
-- «ok:»; si algo no sale como se espera, para con MX000 y no queda nada
-- hecho.
--
-- DESPUÉS: en Contabilidad → Bandeja, toca «Casar otra vez» una vez. Con la
-- marca nueva, lo pendiente se vuelve a proponer (pasa en cada pegado del
-- banco con marca nueva); lo que se propone no cambia. Si todavía no lo
-- tocaste después del arreglo del saldo (C-F23), pega este antes y basta
-- con tocarlo una vez para los dos.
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
     or to_regprocedure('public.fn_banco_monto(text,text)') is null or to_regprocedure('public.fn_prestamo_guardar(jsonb)') is null
     or to_regprocedure('public.fn_banco_huellas()') is null or to_regprocedure('public.fn_banco_huellas_calcular()') is null
     or to_regprocedure('public.fn_banco_huellas_sellar()') is null or to_regprocedure('public.fn_banco_control(text,text[])') is null then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F25 NO se aplicó, no se tocó nada: esta base no tiene el banco (c6-banco.sql) pegado.';
  end if;
  v_ver := public.fn_banco_version();
  if v_ver is distinct from 2026112801 and v_ver is distinct from 2026120301 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F25 NO se aplicó, no se tocó nada: es para el banco de la marca 2026112801, y esta base tiene '
                       'el de la %s. %s', v_ver,
                       case when v_ver > 2026120301 then 'Ese banco ya trae este arreglo: no hace falta pegarlo.'
                            when v_ver = 2026111401 then 'Antes va el arreglo del saldo, docs/conta/arreglos/2026-11-28-saldo-texto.sql, '
                                                         'y después este (o la c6-banco.sql de hoy, entera, en vez de los dos).'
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
      message = format('El arreglo C-F25 NO se aplicó, no se tocó nada: lo del banco cambió desde su último pegado (%s). Este arreglo '
                       'vuelve a sellar sus huellas y, encima de algo cambiado, lo daría por bueno. Mira qué es (select * from '
                       'fn_banco_control(''hoy'');) y, si el cambio es bueno, pega la c6-banco.sql de hoy, entera.', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c
   where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F25 NO se aplicó, no se tocó nada: las protecciones del banco no están en verde, y eso va antes '
                       '(o pega la c6-banco.sql de hoy, entera). Lo que dicen: %s', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
end $$;

-- ---------------------------------------------------------------------
-- 2 · LAS FUNCIONES: las de la c6-banco.sql de hoy (fn_banco_saldo_texto,
--     de su sección 2, y fn_prestamo_guardar, de la 7), tal cual.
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
  if replace(replace(v, ' ', ''), ',', '') !~ '^[+-]?([0-9]+(\.[0-9]*)?|\.[0-9]+)$' then
    return fn_banco_monto(p, p_que);  -- C-F25: ni es un número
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

-- fn_prestamo_guardar(prestamo jsonb) — da de alta (o cambia) un préstamo
-- desde el SQL Editor, con rastro. No es de la API. (El comentario entero,
-- con su ejemplo, en la c6-banco.sql.)
create or replace function public.fn_prestamo_guardar(p_prestamo jsonb)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_sobra text;
  v_old   prestamos;
  v_new   prestamos;
  v_id    uuid;
  v_hay   boolean;
  v_x     text;
  v_t     text;
  v_si    numeric;
  v_apl   numeric;
  v_ctas  text;
  v_aviso text;
begin
  perform fn_banco_exigir_dueno();
  if p_prestamo is null or jsonb_typeof(p_prestamo) <> 'object' then
    raise exception using errcode = '22023', message = 'El préstamo va como objeto JSON.';
  end if;
  select string_agg(k, ', ' order by k) into v_sobra from jsonb_object_keys(p_prestamo) k
   where k not in ('id', 'prestamista', 'descripcion', 'principal', 'tasa_anual', 'cuota', 'primer_pago', 'dia_pago',
                   'plazo_meses', 'cuenta', 'cuenta_largo', 'cuenta_interes', 'cuenta_banco', 'saldo_inicial',
                   'saldo_inicial_al', 'descriptor', 'estado', 'notas', 'frecuencia', 'cuotas_al_anio');
  if v_sobra is not null then
    raise exception using errcode = '22023', message = format('Clave desconocida en el préstamo: %s.', v_sobra);
  end if;
  if p_prestamo ? 'id' then
    select * into v_old from prestamos where id = (p_prestamo->>'id')::uuid for update;
    if not found then
      raise exception using errcode = '22023', message = 'No existe ese préstamo.';
    end if;
    v_new := v_old;
  else
    v_new.id := gen_random_uuid();
    v_new.cuenta := '2520'; v_new.cuenta_largo := '2530'; v_new.cuenta_interes := '7100';
    v_new.cuenta_banco := coalesce(fn_puente_cuenta_de('banco'), '1010');
    v_new.estado := 'vigente';
    v_new.cuotas_al_anio := 12;
  end if;
  -- (Ronda 5) Cuántas cuotas tiene el año: «frecuencia» en palabras o
  -- cuotas_al_anio en número; las de antes y lo que no lo diga, 12. Se
  -- puede cambiar con cuotas registradas (no mueve el saldo: solo las
  -- cuotas que vengan y la porción corriente).
  -- (Lo que Edgar escribe, leído como lo escribe: mayúsculas, espacios de
  -- más, «cada 2 semanas», «cada semana», «cada mes». Quincenal es dos al
  -- mes, 24 —los días 15 y 30—; cada dos semanas, 26.)
  v_t := regexp_replace(lower(fn_banco_limpio(p_prestamo->>'frecuencia')), '\s+', ' ', 'g');
  if v_t is not null then
    v_new.cuotas_al_anio := case
      when v_t in ('mensual', 'cada mes', 'al mes', 'por mes', 'mes', 'una al mes') then 12
      when v_t in ('semanal', 'cada semana', 'a la semana', 'por semana', 'semana', 'una a la semana') then 52
      when v_t in ('cada dos semanas', 'cada 2 semanas', 'bisemanal', 'dos semanas', 'cada catorce dias', 'cada catorce días',
                   'cada 14 dias', 'cada 14 días') then 26
      when v_t in ('quincenal', 'dos al mes', 'dos veces al mes', 'cada quincena', 'por quincena', 'quincena', 'cada quince dias',
                   'cada quince días', 'cada 15 dias', 'cada 15 días') then 24
      when v_t in ('bimestral', 'cada dos meses', 'cada 2 meses') then 6
      when v_t in ('trimestral', 'cada tres meses', 'cada 3 meses') then 4
      when v_t in ('semestral', 'cada seis meses', 'cada 6 meses') then 2
      when v_t in ('anual', 'cada año', 'al año', 'por año', 'año', 'una al año') then 1 end;
    if v_new.cuotas_al_anio is null then
      raise exception using errcode = '22023',
        message = format('frecuencia es cada cuánto se paga la cuota: mensual, semanal, cada dos semanas (26 al año), quincenal (dos al '
                         'mes, 24), bimestral, trimestral, semestral o anual; llegó «%s». (O cuotas_al_anio en número: 12, 52, 26, '
                         '24, 6, 4, 2 o 1.)', p_prestamo->>'frecuencia');
    end if;
  end if;
  v_t := fn_banco_limpio(p_prestamo->>'cuotas_al_anio');
  if v_t is not null then
    if v_t !~ '^[0-9]{1,2}$' or v_t::int not in (1, 2, 4, 6, 12, 24, 26, 52) then
      raise exception using errcode = '22023',
        message = format('cuotas_al_anio es cuántas cuotas tiene el año: 12 (mensual), 52 (semanal), 26 (cada dos semanas), 24 (quincenal, '
                         'dos al mes), 6, 4, 2 o 1; llegó «%s».', v_t);
    end if;
    if fn_banco_limpio(p_prestamo->>'frecuencia') is not null and v_new.cuotas_al_anio <> v_t::int then
      raise exception using errcode = '22023',
        message = format('frecuencia («%s») y cuotas_al_anio (%s) no dicen lo mismo: di una de las dos.', p_prestamo->>'frecuencia', v_t);
    end if;
    v_new.cuotas_al_anio := v_t::int;
  end if;
  v_new.cuotas_al_anio := coalesce(v_new.cuotas_al_anio, 12);
  v_new.prestamista    := coalesce(fn_banco_limpio(p_prestamo->>'prestamista'), v_new.prestamista);
  v_new.descripcion    := case when p_prestamo ? 'descripcion' then fn_banco_limpio(p_prestamo->>'descripcion') else v_new.descripcion end;
  v_new.principal      := coalesce(fn_banco_saldo_texto(p_prestamo->>'principal', 'El principal'), v_new.principal);
  -- (Lo que Edgar copia del statement, leído como lo escribe: la tasa con
  -- su «%» o con coma decimal, «6.99%», «6,99». Lo que no se entiende se
  -- dice en español, con lo que se espera; antes salía el error de Postgres
  -- en inglés, o el check de la tabla con la fila entera.)
  -- (C-F25, 3-dic: ver «C-F25», arriba) Se quitan solo los blancos de los
  -- extremos (los de fn_banco_saldo_texto) y el «%» de delante o de detrás,
  -- con sus blancos («6.99 %», «% 6.99»). Un blanco dentro del número («6 9»
  -- se leía 69 %) no se lee: MX005, y dice cómo escribirla (si sin los
  -- blancos queda un número; si no, «6.99% APR», el 22023, como lo que no es
  -- una tasa). Un «%» en medio («6%9»), tampoco (22023). La coma es decimal:
  -- una tasa no tiene miles.
  v_t := regexp_replace(regexp_replace(coalesce(p_prestamo->>'tasa_anual', ''),
           '[\u0009-\u000D\u0085\u00A0\u1680\u2000-\u200D\u2028\u2029\u202F\u205F\u2060\u3000\uFEFF]', ' ', 'g'), '^[ %]+|[ %]+$', '', 'g');
  if position(' ' in v_t) > 0 and replace(v_t, ' ', '') ~ '^[0-9]+([.,][0-9]+)?$' then
    raise exception using errcode = 'MX005',
      message = format('La tasa (tasa_anual): «%s» lleva un espacio dentro (puede ser uno que no se ve, si se copió) y así no es una '
                       'tasa; escríbela sin espacios, como 6.99.', p_prestamo->>'tasa_anual');
  end if;
  if v_t ~ '^[0-9]+,[0-9]+$' then
    v_t := replace(v_t, ',', '.');
  end if;
  if v_t <> '' and v_t !~ '^[0-9]{1,2}([.][0-9]{1,4})?$' then
    raise exception using errcode = '22023',
      message = format('tasa_anual es el por ciento al año, un número de 0 a 99 con 4 decimales como mucho (6.99, «6.99%%» o «6,99»): '
                       'llegó «%s».', p_prestamo->>'tasa_anual');
  end if;
  v_new.tasa_anual     := coalesce(nullif(v_t, '')::numeric(8,4), v_new.tasa_anual);
  v_new.cuota          := coalesce(fn_banco_saldo_texto(p_prestamo->>'cuota', 'La cuota'), v_new.cuota);
  v_new.primer_pago    := coalesce(case when fn_banco_limpio(p_prestamo->>'primer_pago') is not null then fn_puente_fecha_texto(p_prestamo->>'primer_pago', 'El primer pago') end, v_new.primer_pago);
  v_t := fn_banco_limpio(p_prestamo->>'dia_pago');
  if v_t is not null and (case when v_t !~ '^[0-9]{1,2}$' then true else v_t::int not between 1 and 31 end) then
    raise exception using errcode = '22023',
      message = format('dia_pago es el día del mes en que se paga la cuota, un número de 1 a 31 (en un préstamo que no es mensual solo '
                       'se guarda: el día del primer pago): llegó «%s».', v_t);
  end if;
  v_new.dia_pago       := coalesce(v_t::int, v_new.dia_pago, extract(day from v_new.primer_pago)::int);
  v_t := fn_banco_limpio(p_prestamo->>'plazo_meses');
  if v_t is not null and (case when v_t !~ '^[0-9]{1,3}$' then true else v_t::int = 0 end) then
    raise exception using errcode = '22023',
      message = format('plazo_meses es el número de cuotas del préstamo (60 en uno mensual de cinco años; en uno semanal, sus semanas), '
                       'un número entero: llegó «%s».', v_t);
  end if;
  v_new.plazo_meses    := case when p_prestamo ? 'plazo_meses' then v_t::int else v_new.plazo_meses end;
  v_new.cuenta         := coalesce(fn_banco_limpio(p_prestamo->>'cuenta'), v_new.cuenta);
  v_new.cuenta_largo   := case when p_prestamo ? 'cuenta_largo' then fn_banco_limpio(p_prestamo->>'cuenta_largo') else v_new.cuenta_largo end;
  v_new.cuenta_interes := coalesce(fn_banco_limpio(p_prestamo->>'cuenta_interes'), v_new.cuenta_interes);
  v_new.cuenta_banco   := coalesce(fn_banco_limpio(p_prestamo->>'cuenta_banco'), v_new.cuenta_banco);
  v_new.saldo_inicial  := coalesce(fn_banco_saldo_texto(p_prestamo->>'saldo_inicial', 'El saldo inicial'), v_new.saldo_inicial,
                                   v_new.principal);
  v_new.saldo_inicial_al := coalesce(case when fn_banco_limpio(p_prestamo->>'saldo_inicial_al') is not null
                                          then fn_puente_fecha_texto(p_prestamo->>'saldo_inicial_al', 'La fecha del saldo inicial') end,
                                     v_new.saldo_inicial_al);
  v_new.descriptor     := case when p_prestamo ? 'descriptor' then fn_banco_limpio(p_prestamo->>'descriptor') else v_new.descriptor end;
  v_new.estado         := coalesce(fn_banco_limpio(p_prestamo->>'estado'), v_new.estado);
  v_new.notas          := case when p_prestamo ? 'notas' then fn_banco_limpio(p_prestamo->>'notas') else v_new.notas end;
  if v_new.prestamista is null or v_new.principal is null or v_new.tasa_anual is null or v_new.cuota is null
     or v_new.primer_pago is null or v_new.saldo_inicial_al is null then
    raise exception using errcode = '22023',
      message = 'Un préstamo dice prestamista, principal, tasa_anual (en %), cuota, primer_pago y saldo_inicial_al (y saldo_inicial).';
  end if;
  if v_new.principal <= 0 or v_new.cuota <= 0 then
    raise exception using errcode = '22023',
      message = format('El principal (%s) y la cuota (%s) son de más de cero.', v_new.principal, v_new.cuota);
  end if;
  if v_new.saldo_inicial < 0 or v_new.saldo_inicial > v_new.principal then
    raise exception using errcode = '22023',
      message = format('El saldo inicial (%s, lo que se debía al %s) va de 0 al principal (%s): ¿están al revés?', v_new.saldo_inicial,
                       v_new.saldo_inicial_al, v_new.principal);
  end if;
  if v_new.estado not in ('vigente', 'pagado', 'cancelado') then
    raise exception using errcode = '22023',
      message = format('El estado de un préstamo es vigente, pagado o cancelado: llegó «%s».', v_new.estado);
  end if;
  foreach v_x in array array[v_new.cuenta, v_new.cuenta_largo, v_new.cuenta_interes, v_new.cuenta_banco] loop
    if v_x is not null and fn_puente_cuenta_mal(v_x) is not null then
      raise exception using errcode = 'MX004', message = format('Préstamo: %s.', fn_puente_cuenta_mal(v_x));
    end if;
  end loop;
  if (select c.tipo from cuentas c where c.codigo = v_new.cuenta) <> 'pasivo'
     or (v_new.cuenta_largo is not null and (select c.tipo from cuentas c where c.codigo = v_new.cuenta_largo) <> 'pasivo') then
    raise exception using errcode = 'MX004', message = 'Las cuentas de un préstamo (cuenta, cuenta_largo) son de pasivo (2510, 2520, 2530…).';
  end if;
  -- (Ronda 4b: no el préstamo del accionista, 2900. Su cuota se propone y se
  -- registra con un botón; el dinero del banco que va al patrimonio del
  -- accionista no entra sin su motivo escrito, salvo a una cuenta personal
  -- de Edgar dada de alta: lo que la empresa le devuelve es eso.)
  if fn_banco_es_accionista(v_new.cuenta) or (v_new.cuenta_largo is not null and fn_banco_es_accionista(v_new.cuenta_largo)) then
    raise exception using errcode = 'MX004',
      message = 'El préstamo del accionista (2900) no es un préstamo de un prestamista: lo que la empresa le devuelve a Edgar sale a su '
                'cuenta personal (dada de alta con fn_banco_cuenta_personal) o se clasifica con su motivo escrito.';
  end if;
  if (select c.tipo from cuentas c where c.codigo = v_new.cuenta_interes) not in ('gasto', 'otro_gasto') then
    raise exception using errcode = 'MX004', message = 'El interés de un préstamo es un gasto (7100).';
  end if;
  if fn_banco_tipo_cuenta(v_new.cuenta_banco) is distinct from 'banco' then
    raise exception using errcode = 'MX004', message = format('%s no es un banco de la empresa: la cuota sale de un banco.', v_new.cuenta_banco);
  end if;
  if v_new.descriptor is not null then
    begin
      perform '' ~* v_new.descriptor;
    exception when others then
      raise exception using errcode = '22023', message = format('El descriptor no es una expresión regular válida: %s', sqlerrm);
    end;
  end if;
  v_hay := v_old.id is not null and exists (select 1 from prestamo_cuotas q where q.prestamo_id = v_old.id and q.anulada_el is null);
  if v_hay and (v_new.saldo_inicial <> v_old.saldo_inicial or v_new.saldo_inicial_al <> v_old.saldo_inicial_al
                or v_new.cuenta <> v_old.cuenta or v_new.cuenta_interes <> v_old.cuenta_interes
                or v_new.cuenta_banco <> v_old.cuenta_banco) then
    raise exception using errcode = 'MX008',
      message = 'Ese préstamo ya tiene cuotas: su saldo inicial, su fecha y sus cuentas no cambian (des-casa y anula sus cuotas antes).';
  end if;
  perform fn_banco_marca('prestamo:' || v_new.id);
  if v_old.id is null then
    insert into prestamos (id, prestamista, descripcion, principal, tasa_anual, cuota, primer_pago, dia_pago, plazo_meses, cuenta,
                           cuenta_largo, cuenta_interes, cuenta_banco, saldo_inicial, saldo_inicial_al, descriptor, estado, notas,
                           cuotas_al_anio)
    values (v_new.id, v_new.prestamista, v_new.descripcion, v_new.principal, v_new.tasa_anual, v_new.cuota, v_new.primer_pago,
            v_new.dia_pago, v_new.plazo_meses, v_new.cuenta, v_new.cuenta_largo, v_new.cuenta_interes, v_new.cuenta_banco,
            v_new.saldo_inicial, v_new.saldo_inicial_al, v_new.descriptor, v_new.estado, v_new.notas, v_new.cuotas_al_anio)
    returning * into v_new;
  else
    update prestamos
       set prestamista = v_new.prestamista, descripcion = v_new.descripcion, principal = v_new.principal,
           tasa_anual = v_new.tasa_anual, cuota = v_new.cuota, primer_pago = v_new.primer_pago, dia_pago = v_new.dia_pago,
           plazo_meses = v_new.plazo_meses, cuenta = v_new.cuenta, cuenta_largo = v_new.cuenta_largo,
           cuenta_interes = v_new.cuenta_interes, cuenta_banco = v_new.cuenta_banco, saldo_inicial = v_new.saldo_inicial,
           saldo_inicial_al = v_new.saldo_inicial_al, descriptor = v_new.descriptor, estado = v_new.estado, notas = v_new.notas,
           cuotas_al_anio = v_new.cuotas_al_anio
     where id = v_new.id
    returning * into v_new;
  end if;
  perform fn_banco_marca(null);
  -- (Ronda 4) UN PRÉSTAMO DE ANTES DEL CORTE: su saldo_inicial es el del
  -- statement del prestamista al 30-sep, y la apertura (QuickBooks) trae lo
  -- suyo en las mismas cuentas. Si no dicen lo mismo se avisa ya, con los
  -- caminos (el cuadre de préstamos lo dirá en rojo): faltan préstamos por
  -- registrar, o QuickBooks no tenía el saldo del prestamista (parte las
  -- cuotas con su propia tabla) y se corrige la apertura. Antes nada lo
  -- decía y el control mandaba a «registrar un préstamo, su desembolso o una
  -- cuota»; lo fácil era poner aquí el número de QuickBooks, y el préstamo
  -- del libro ya no era el del prestamista.
  if v_new.saldo_inicial_al < fn_puente_corte() and v_new.estado <> 'cancelado' then
    select coalesce(sum(p.saldo_inicial), 0) into v_si
      from prestamos p where p.estado <> 'cancelado' and p.saldo_inicial_al < fn_puente_corte();
    select string_agg(distinct x.c, ', ') into v_ctas
      from prestamos p cross join lateral (values (p.cuenta), (p.cuenta_largo)) as x(c)
     where p.estado <> 'cancelado' and x.c is not null;
    if not exists (select 1 from asientos a
                    where a.tipo = 'apertura' and a.camino not in ('reverso', 'reverso_automatico')
                      and not exists (select 1 from asientos r where r.reversa_a = a.id and r.camino = 'reverso')) then
      v_aviso := format('La apertura todavía no está en el libro: los préstamos de antes del corte (%s al %s) entran con ella (fn_apertura, '
                        'c4), y hasta entonces el cuadre de préstamos sale en rojo. Lo que la apertura traiga en %s tiene que ser esa '
                        'suma (el statement de cada prestamista).', v_si, fn_puente_corte() - 1, v_ctas);
    else
      select coalesce(-sum(l.monto), 0) into v_apl
        from asiento_lineas l join asientos a on a.id = l.asiento_id
       where l.cuenta in (select p.cuenta from prestamos p where p.estado <> 'cancelado'
                          union select p.cuenta_largo from prestamos p where p.estado <> 'cancelado' and p.cuenta_largo is not null)
         and ((a.tipo = 'apertura' and a.camino not in ('reverso', 'reverso_automatico')
               and not exists (select 1 from asientos r where r.reversa_a = a.id and r.camino = 'reverso'))
              or (a.tipo = 'ajuste_cpa'
                  and a.afecta_periodo = (select pa.periodo from periodos pa where pa.tipo = 'apertura' order by pa.desde limit 1)));
      if v_apl <> v_si then
        v_aviso := format('Con este, los préstamos de antes del corte suman %s al %s y la apertura (QuickBooks) trae %s en sus cuentas (%s): '
                          '%s %s en la apertura. Si faltan préstamos por registrar, regístralos; si ya están todos, es QuickBooks el que '
                          'no tenía el saldo del prestamista: corrige la apertura (abierta, con la balanza corregida y fn_apertura con su '
                          'motivo; cerrada, con un ajuste a la apertura: fn_postear con tipo ajuste_cpa, afecta_periodo «%s», contra '
                          '3900). El saldo_inicial es el del statement, no el de QuickBooks.', v_si, fn_puente_corte() - 1, v_apl, v_ctas,
                          abs(v_apl - v_si), case when v_apl > v_si then 'de más' else 'de menos' end,
                          (select pa.periodo from periodos pa where pa.tipo = 'apertura' order by pa.desde limit 1));
      end if;
    end if;
  end if;
  return to_jsonb(v_new) || case when v_aviso is not null then jsonb_build_object('aviso', v_aviso) else '{}'::jsonb end;
end $$;
revoke execute on function public.fn_prestamo_guardar(jsonb) from public, anon, authenticated, service_role;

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
as $$ select 2026120301::bigint $$;
revoke execute on function public.fn_banco_version() from public, anon, authenticated, service_role;
comment on function public.fn_banco_version()                       is 'c6: la marca de esta versión del banco (AAAAMMDDNN).';

-- ---------------------------------------------------------------------
-- 4 · EL SELLO de las huellas del banco, como al final de c6-banco.sql (las
--     del libro, las de c2, no cambian: no miran estas funciones). Solo si
--     algo cambió: pegado otra vez, todo está ya como queda, y no se vuelve
--     a sellar (ni la hora del sello cambia).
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
  v_hoy   date := public.fn_fecha_miami(now());
  v_hue   text;
  v_ok    boolean;
  v_det   text;
  r       record;
begin
  if public.fn_banco_version() is distinct from 2026120301 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F25 NO se aplicó, no se tocó nada: la marca del banco quedó en %s, y es 2026120301.',
                       public.fn_banco_version());
  end if;
  v_filas := v_filas || 'ok: la marca del banco es 2026120301'::text;
  -- la tasa con un espacio dentro ya no se lee (fn_prestamo_guardar para ahí, antes de guardar nada)
  for r in select * from (values (1, '6 9', '69'), (2, '1 5', '15')) as t(k, x, antes) order by t.k loop
    v_err := null;
    begin
      perform public.fn_prestamo_guardar(jsonb_build_object('tasa_anual', r.x));
    exception when others then
      v_err := sqlstate || ': ' || sqlerrm;
    end;
    if v_err is distinct from format('MX005: La tasa (tasa_anual): «%s» lleva un espacio dentro (puede ser uno que no se ve, si se '
                                     'copió) y así no es una tasa; escríbela sin espacios, como 6.99.', r.x) then
      raise exception using errcode = 'MX000',
        message = format('El arreglo C-F25 NO se aplicó, no se tocó nada: la tasa «%s» %s.', r.x,
                         coalesce('no dijo lo que tenía que decir: ' || rtrim(v_err, '.'), 'no dijo nada'));
    end if;
    v_filas := v_filas || format('ok: la tasa «%s» ya no se lee como tasa (antes, %s %%): %s', r.x, r.antes, substr(v_err, 8));
  end loop;
  -- la de siempre, sí: un préstamo de prueba que se guarda y se deshace al momento (no queda nada)
  for r in select * from (values (3, '6,99'), (4, '6.99 %'), (5, '% 6.99')) as t(k, x) order by t.k loop
    v_err := null;
    v_n := null;
    begin
      v_n := (public.fn_prestamo_guardar(jsonb_build_object('prestamista', 'ZZ PRUEBA DEL ARREGLO C-F25 (se deshace)', 'principal',
                '1000.00', 'tasa_anual', r.x, 'cuota', '100.00', 'primer_pago', (v_hoy + 30)::text,
                'saldo_inicial_al', v_hoy::text))->>'tasa_anual')::numeric;
      raise exception using errcode = 'MXT25';
    exception
      when sqlstate 'MXT25' then null;
      when others then v_err := sqlstate || ': ' || sqlerrm;
    end;
    if v_n is distinct from 6.99 then
      raise exception using errcode = 'MX000',
        message = format('El arreglo C-F25 NO se aplicó, no se tocó nada: la tasa «%s» tiene que leerse 6.99, y %s.', r.x,
                         coalesce('dijo: ' || rtrim(v_err, '.'), 'se leyó ' || coalesce(v_n::text, 'nula')));
    end if;
    v_filas := v_filas || format('ok: la tasa «%s» se lee %s %% (un préstamo de prueba, que se deshizo al momento)', r.x,
                                 v_n::numeric(6, 2));
  end loop;
  if exists (select 1 from public.prestamos p where p.prestamista = 'ZZ PRUEBA DEL ARREGLO C-F25 (se deshace)') then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F25 NO se aplicó, no se tocó nada: el préstamo de prueba no se deshizo.';
  end if;
  -- de paso: el saldo que ni siquiera es un número dice que no es un monto; lo de C-F23 sigue igual
  for r in select * from (values (6, '(1,234.56)', 'no es un monto.'), (7, 'USD 25.00', 'no es un monto.'),
                                 (8, '6 50', 'lleva un espacio dentro')) as t(k, x, dice)
           order by t.k loop
    v_err := null;
    v_n := null;
    begin
      v_n := public.fn_banco_saldo_texto(r.x, 'El saldo del statement');
    exception when others then
      v_err := sqlstate || ': ' || sqlerrm;
    end;
    if v_err is null or v_err not like 'MX005: %' or position(r.dice in v_err) = 0 then
      raise exception using errcode = 'MX000',
        message = format('El arreglo C-F25 NO se aplicó, no se tocó nada: el saldo «%s» %s.', r.x,
                         coalesce('no dijo lo que tenía que decir: ' || rtrim(v_err, '.'), 'se leyó, como ' || coalesce(v_n::text, 'nulo')));
    end if;
    v_filas := v_filas || format('ok: el saldo «%s» no se lee: %s', r.x, substr(v_err, 8));
  end loop;
  v_err := null;
  v_n := null;
  begin
    v_n := public.fn_banco_saldo_texto('25,000.00', 'El saldo del statement');
  exception when others then
    v_err := sqlstate || ': ' || sqlerrm;
  end;
  if v_n is distinct from 25000.00 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F25 NO se aplicó, no se tocó nada: el saldo «25,000.00» tiene que leerse 25000.00, y %s.',
                       coalesce('dijo: ' || rtrim(v_err, '.'), 'se leyó ' || coalesce(v_n::text, 'nulo')));
  end if;
  v_filas := v_filas || format('ok: el saldo «25,000.00» se lee %s, como siempre', v_n);
  -- las huellas, selladas con lo de hoy, y las protecciones del banco en verde
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from public.fn_banco_huellas() h
    full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F25 NO se aplicó, no se tocó nada: las huellas del banco no quedaron selladas (%s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c
   where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F25 NO se aplicó, no se tocó nada: las protecciones del banco no quedaron en verde. Lo que dicen: %s',
                       coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  v_filas := v_filas || format('ok: las huellas del banco, selladas con lo de hoy (%s), y sus protecciones en verde',
                               (select count(*) from public.fn_banco_huellas()));
  v_filas := v_filas || 'ok: listo. Ahora, en Contabilidad → Bandeja, toca «Casar otra vez» una vez (lo pendiente se vuelve a proponer con la marca nueva; si no lo tocaste desde el arreglo del saldo, esa vez vale para los dos)'::text;
  perform set_config('mx_cf25.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_cf25.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
