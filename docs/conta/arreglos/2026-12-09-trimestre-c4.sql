-- =====================================================================
-- Arreglo C-P23 (9-dic-2026): EL TRIMESTRE Y EL PORCENTAJE DE CADA GASTO
-- EN LOS ESTADOS FINANCIEROS. Para la base de Supabase, con los estados
-- (c4-estados.sql) de la marca 2026120901 pegados: es decir, DESPUÉS del
-- lote (los archivos 8, 9, 10 y 11) y de los arreglos de esta noche
-- (2026-12-09-freno-banco.sql y, sobre todo, 2026-12-09-monto-c4.sql, que
-- es el que deja los estados en esa marca). Se pega ENTERO en el SQL
-- Editor y se ejecuta (Run) de una vez. Pegarlo dos veces no cambia nada.
--
-- PARA QUÉ. En Contabilidad → Estados se podía ver un mes o el año. Con
-- esto se puede ver también un TRIMESTRE (Q1 a Q4 de cada año, y el
-- trimestre que va en curso hasta hoy), en el estado de resultados y en
-- el balance (al último día del trimestre), con el mismo control de
-- cuadre que ya tiene el mes. Y el estado de resultados trae, en cada
-- renglón, cuánto es de los ingresos del período (el costo de obra sobre
-- ventas, cada gasto sobre ventas, la utilidad sobre ventas); si el
-- período no tiene ingresos, no hay porcentaje (la pantalla pone «—»).
--
-- QUÉ HACE: lo mismo que deja la c4-estados.sql de hoy (marca 2026120902),
-- sin volver a pegarla entera.
--   1. Una vista nueva, v_trimestres: los trimestres de los meses que el
--      libro tiene, y el que va en curso. Solo son fechas: el libro sigue
--      teniendo meses y años, y nada se postea ni se cierra «en un
--      trimestre».
--   2. v_resultados y v_balance_general dan también el trimestre, y
--      v_resultados lleva una columna más al final (pct_ingresos). Lo de
--      los meses, los años, la apertura y «hoy» queda EXACTAMENTE igual
--      (se comprueba aquí mismo, antes y después).
--   3. fn_estados_control (el control que la app lee antes de pintar)
--      acepta un trimestre, y las dos funciones que llevan la lista de
--      vistas de los estados la cuentan (son 29).
--   4. La marca de los estados sube a 2026120902 y sus huellas se sellan
--      otra vez. Pegado otra vez, ya no hace falta y no se toca nada.
--   No toca ninguna tabla ni nada de lo guardado: el libro, las balanzas
--   de QuickBooks, la apertura, las diferencias, los períodos y sus
--   cierres quedan como estaban. No da ningún permiso nuevo fuera de leer
--   la vista nueva (como las demás: solo el dueño ve algo).
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera: los estados de
-- la marca 2026120901 (o ya de la 2026120902, si se pega otra vez), las
-- funciones que cambia tal como las dejó su archivo, las huellas de los
-- estados como las dejó su último pegado y sus protecciones en verde. Si
-- no, para con MX000, no toca nada y dice por qué. AL FINAL comprueba en
-- la base lo que hace y enseña filas que empiezan por «ok:»; si algo no
-- sale como se espera, para con MX000 y no queda nada hecho.
--
-- DESPUÉS: nada en la base. La pantalla nueva (los botones de trimestre y
-- la columna «% de ingresos») llega con la app de hoy: cerrar y volver a
-- abrir la app. No hay que volver a pegar ningún otro archivo (el banco,
-- el tablero y el paquete del contador piden la marca de antes o una
-- posterior, y esta lo es).
--
-- CÓMO SE PRUEBA EN EL BANCO (para quien lo revise; a Edgar no le hace
-- falta). El archivo pesa más de 128 KB: el SQL Editor lo acepta entero
-- (como acepta c4-estados.sql, que es mayor), pero ya no cabe en
--   psql -v ON_ERROR_STOP=1 -c "$(cat archivo)"
-- («Argument list too long»: es el tope del sistema para un argumento, no
-- de la base). «Un solo mensaje» se prueba mandándolo entero por libpq
-- con PQexec (protocolo simple, que es lo que hace el SQL Editor): por
-- ejemplo, con psycopg, cursor.execute(open(archivo).read()) sin
-- parámetros. NO vale «psql -f» ni «psql < archivo»: mandan sentencia por
-- sentencia. No lleva metacomandos ni begin/commit; no hace falta partirlo.
-- =====================================================================
set local lock_timeout = '500ms';

-- ---------------------------------------------------------------------
-- 1 · LO QUE SE ESPERA ANTES (solo lee).
-- ---------------------------------------------------------------------
do $$
declare
  v_ver   bigint;
  v_hue   text;
  v_ok    boolean;
  v_det   text;
  v_x     text;
  v_f     text := '';
  v_nue   int := 0;
  v_vie   int := 0;
  v_otra  text := '';
  v_hoy   date;
  v_foto  text := '';
  v_tiene boolean;
  r       record;
begin
  foreach v_x in array array['fn_estados_version()', 'fn_estados_huellas()', 'fn_estados_huellas_calcular()',
                             'fn_estados_huellas_sellar()', 'fn_estados_control(text,text[])', 'fn_estados_vistas_ajenas()',
                             'fn_desde_editor()', 'fn_fecha_miami(timestamp with time zone)'] loop
    if to_regprocedure('public.' || v_x) is null then
      v_f := v_f || case when v_f = '' then '' else ', ' end || v_x;
    end if;
  end loop;
  if v_f <> '' or to_regclass('public.v_resultados') is null or to_regclass('public.v_balance_general') is null
     or to_regclass('public.v_cortes') is null or to_regclass('public.periodos') is null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-P23 NO se aplicó, no se tocó nada: esta base no tiene los estados (c4-estados.sql) pegados como '
                       'se espera%s.', case when v_f <> '' then ' (falta ' || v_f || ')' else '' end);
  end if;
  if not public.fn_desde_editor() then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-P23 NO se aplicó, no se tocó nada: se pega en el SQL Editor de Supabase.';
  end if;
  v_ver := public.fn_estados_version();
  if v_ver is distinct from 2026120901 and v_ver is distinct from 2026120902 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-P23 NO se aplicó, no se tocó nada: es para los estados de la marca 2026120901, y esta base tiene '
                       'los de la %s. %s', v_ver,
                       case when v_ver > 2026120902 then 'Esos estados ya traen este arreglo: no hace falta pegarlo.'
                            when v_ver = 2026100901
                              then 'Pega antes el arreglo 2026-12-09-monto-c4.sql (el del monto con un espacio dentro), que es el que '
                                   'deja los estados en la 2026120901, y después este.'
                            else 'Pega antes la c4-estados.sql de hoy, entera, en vez de este arreglo.' end);
  end if;
  -- (la huella de cada función que este arreglo cambia: sin espacios ni saltos de línea, para que no dependa de cómo se pegó)
  for r in
    select h.f, h.antes, h.hoy, md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) as tiene
      from (values
      ('fn_estados_vistas_ajenas()', 'd962bee59b042a3d0a1dd7df4dce5f2f', '2924674c2e2510440f033ecbe99e5602'),
      ('fn_estados_huellas_calcular()', 'fe013e987a2d1179d90c2ef796a4e1d6', '5f5334e75255dd0456900e53c1a34de9'),
      ('fn_estados_control(text,text[])', 'c3b4f04373655e1e6535f4317bbba7ef', '2787e30ea57a158b865ac9a87d6972a9')
      ) as h(f, antes, hoy)
      left join pg_proc p on p.oid = to_regprocedure('public.' || h.f)
  loop
    if r.tiene = r.hoy then v_nue := v_nue + 1;
    elsif r.tiene = r.antes then v_vie := v_vie + 1;
    else v_otra := v_otra || format('%s (su huella es %s) ', r.f, coalesce(r.tiene, 'no está'));
    end if;
  end loop;
  if v_otra <> '' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-P23 NO se aplicó, no se tocó nada: una función de los estados no es la de su archivo ni la de '
                       'hoy: %s. Alguien la cambió, y este arreglo la pisaría. Avisa antes de seguir; si el cambio es bueno, se pega '
                       'la c4-estados.sql de hoy, entera.', btrim(v_otra));
  end if;
  v_tiene := to_regclass('public.v_trimestres') is not null
             and exists (select 1 from pg_attribute a where a.attrelid = 'public.v_resultados'::regclass
                                                        and a.attname = 'pct_ingresos' and not a.attisdropped);
  if (v_ver = 2026120902) is distinct from (v_vie = 0 and v_tiene)
     or (v_ver = 2026120901 and (v_nue > 0 or to_regclass('public.v_trimestres') is not null)) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-P23 NO se aplicó, no se tocó nada: los estados dicen que son de la marca %s, pero sus funciones o '
                       'sus vistas no son las de esa marca (está a medias). Pega la c4-estados.sql de hoy, entera.', v_ver);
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
      message = format('El arreglo C-P23 NO se aplicó, no se tocó nada: lo de los estados cambió desde su último pegado (%s). Este '
                       'arreglo vuelve a sellar sus huellas y, encima de algo cambiado, lo daría por bueno. Avisa antes de seguir; si '
                       'el cambio es bueno, se pega la c4-estados.sql de hoy, entera.', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_estados_control('hoy', array['v_estados_mapeo']) c
   where c.vista = 'cuadre: protecciones de c4';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-P23 NO se aplicó, no se tocó nada: las protecciones de los estados no están en verde, y eso va '
                       'antes (o pega la c4-estados.sql de hoy, entera). Lo que dicen: %s', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  -- (algo de fuera que dependa de las dos vistas que cambian: se rehacen en su sitio, sin borrarlas, y lo de fuera seguiría en
  -- pie; pero mejor saberlo antes)
  v_x := public.fn_estados_vistas_ajenas();
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-P23 NO se aplicó, no se tocó nada: hay algo de fuera de los estados montado sobre sus vistas '
                       '(%s). Avisa antes de seguir.', left(v_x, 600));
  end if;
  perform set_config('mx_cp23.ya', case when v_ver = 2026120902 then 'si' else 'no' end, true);
  -- la foto de los estados de los períodos que ya empezaron (cada mes, la apertura, el año) y de «hoy», para comprobar al final
  -- que no cambian: cada fila entera del estado de resultados y del balance, con su «bajar»
  v_hoy := public.fn_fecha_miami(now());
  for r in select p.periodo from public.periodos p where p.desde <= v_hoy
           union all select 'hoy' order by 1 loop
    v_foto := v_foto || r.periodo || '='
      || (select count(*) || ':' || coalesce(md5(string_agg(md5((to_jsonb(x) - 'pct_ingresos')::text), ','
                                                              order by md5((to_jsonb(x) - 'pct_ingresos')::text))), '')
            from public.v_resultados x where x.periodo = r.periodo)
      || '/' || (select count(*) || ':' || coalesce(md5(string_agg(md5(to_jsonb(x)::text), ',' order by md5(to_jsonb(x)::text))), '')
                   from public.v_balance_general x where x.periodo = r.periodo) || ' ';
  end loop;
  perform set_config('mx_cp23.foto', md5(v_foto), true);
end $$;

-- ---------------------------------------------------------------------
-- 2 · LA VISTA NUEVA: los trimestres (la de la c4-estados.sql de hoy, su
--     sección 3.1b, tal cual). Solo fechas, de los meses que el libro
--     tiene; 'trimestre' es el que va en curso hasta hoy.
-- ---------------------------------------------------------------------
create or replace view public.v_trimestres with (security_invoker = true) as
with m as (
  select p.anio, (extract(month from p.desde)::int + 2) / 3 as q, p.paralelo,
         jsonb_path_query_first(to_jsonb(p), 'strict $.estado') #>> '{}' as estado   -- (sin fijarle el tipo: ver 2.1)
    from public.periodos p
   where p.tipo = 'mes'
)
select (t.anio::text || '-Q' || t.q::text)::text as periodo, 'trimestre'::text as tipo, t.anio, t.q as trimestre,
       make_date(t.anio, 3 * t.q - 2, 1) as desde,
       (make_date(t.anio, 3 * t.q - 2, 1) + interval '3 months')::date - 1 as corte,
       case when t.meses = 3 and t.cerrados = 3 then 'cerrado' else 'abierto' end::text as estado,
       t.paralelo, t.meses
  from (select m.anio, m.q, count(*)::int as meses, (count(*) filter (where m.estado = 'cerrado'))::int as cerrados,
               bool_or(m.paralelo) as paralelo
          from m
         group by m.anio, m.q) t
union all
select 'trimestre', 'trimestre_hoy', extract(year from h.hoy)::int, extract(quarter from h.hoy)::int,
       date_trunc('quarter', h.hoy::timestamp)::date, h.hoy, 'abierto',
       coalesce((select bool_or(p.paralelo) from public.periodos p
                  where p.tipo = 'mes' and p.desde >= date_trunc('quarter', h.hoy::timestamp)::date and p.desde <= h.hoy), false),
       (select count(*)::int from public.periodos p
         where p.tipo = 'mes' and p.desde >= date_trunc('quarter', h.hoy::timestamp)::date and p.desde <= h.hoy)
  from (select public.fn_fecha_miami(now()) as hoy) h
 where exists (select 1 from public.periodos);
revoke all on public.v_trimestres from public, anon, authenticated, service_role;
grant select on public.v_trimestres to authenticated;

-- ---------------------------------------------------------------------
-- 3 · EL BALANCE GENERAL, también al cierre de cada trimestre (la de la
--     c4-estados.sql de hoy, su sección 4.2, tal cual; se rehace en su
--     sitio, con las mismas columnas y los mismos permisos).
-- ---------------------------------------------------------------------
create or replace view public.v_balance_general with (security_invoker = true) as
with apr as materialized (
  -- EL RESULTADO DE ANTES DE LA APERTURA, TAL COMO LO POSTEÓ fn_apertura:
  -- la línea de 3900 del último asiento que posteó (si sigue vivo; si se
  -- reversó, 3900 ya no lo trae). Su lugar en el asiento lo guarda la
  -- procedencia (resultado_qb.orden: 0 si no hubo resultado); en uno de
  -- una versión anterior de este archivo, es la línea de 3900 con la nota
  -- del resultado. Una vez por consulta, no por corte.
  select a.id as asiento_id, a.numero, al.orden, al.monto as q
    from (select x.id, x.numero, x.procedencia,
                 not exists (select 1 from public.asientos r where r.reversa_a = x.id and r.camino = 'reverso') as vivo
            from public.asientos x
           where x.origen_tabla = 'apertura_balanza_qb' and x.tipo = 'apertura'
             and coalesce(x.procedencia->>'funcion', '') = 'fn_apertura'
             and x.camino not in ('reverso', 'reverso_automatico')
           order by x.cadena_pos desc
           limit 1) a
    join public.asiento_lineas al on al.asiento_id = a.id
   where a.vivo
     and case when a.procedencia->'resultado_qb' ? 'orden'
              then al.orden = (a.procedencia->'resultado_qb'->>'orden')::int
              else al.cuenta = '3900' and al.memo like 'Resultado de enero a septiembre%' end
)
select c.periodo, c.tipo as periodo_tipo, c.corte, c.anio, x.*
  from (select c0.periodo, c0.tipo, c0.corte, c0.anio from public.v_cortes c0
        union all
        -- (C-P23: el cierre de cada trimestre, y 'trimestre', que es hoy)
        select t.periodo, t.tipo, t.corte, t.anio from public.v_trimestres t) c
  cross join lateral (
    with l as materialized (
      -- Lo que cuenta al corte; y, en los cortes de un período (no en
      -- 'hoy' ni en 'trimestre', que también es hoy), los ajustes del CPA
      -- fechados después que corrigen hasta él (al_corte = false): van
      -- aparte, a las columnas «ajustadas».
      select v.cuenta, v.estado, v.seccion, v.linea, v.signo, v.contra, v.efectivo, v.caja, v.monto, v.asiento_id, v.numero,
             v.ejercicio, v.proyecto_id, v.tercero_tipo, v.tercero_id, v.partida_tabla, v.partida_id, v.fecha <= c.corte as al_corte
        from public.v_libro v
       where v.fecha <= c.corte
          or (c.tipo in ('mes', 'apertura', 'anio', 'trimestre') and v.tipo = 'ajuste_cpa'
              and case when c.tipo = 'anio' then v.ejercicio <= c.anio else v.efectivo_hasta <= c.corte end)
    ), pf as materialized (
      -- Con qué filtros se baja a esos ajustes posteriores (por FECHA: el
      -- período que corrige termina a más tardar el día del corte).
      select c.tipo in ('mes', 'apertura', 'anio', 'trimestre') as hay,
             case when c.tipo = 'anio' then jsonb_build_object('tipo', 'ajuste_cpa', 'ejercicio_hasta', c.anio)
                  else jsonb_build_object('tipo', 'ajuste_cpa', 'efectivo_hasta_hasta', c.corte) end as filtros
    ), k as materialized (
      select (select pc.cuenta from public.puente_cuentas pc where pc.rol = 'cxc')           as cxc,
             (select pc.cuenta from public.puente_cuentas pc where pc.rol = 'retencion_cxc') as ret,
             (select pc.cuenta from public.puente_cuentas pc where pc.rol = 'cxp')           as cxp
    ), cfg as materialized (
      select coalesce((select k.valor from public.estados_config k where k.clave = 'plegar_3200'), 'no') = 'si' as plegar
    ), ej as materialized (
      select e.anio, e.cerrado from public.v_ejercicios e
    ), apx as materialized (
      -- La apertura (su año y su día): el libro tiene resultados desde el día siguiente.
      select p.periodo, p.anio, p.hasta from public.periodos p where p.tipo = 'apertura' order by p.desde limit 1
    ), ap as materialized (
      -- El resultado de antes de la apertura en su año, tal como lo posteó
      -- fn_apertura (apr, arriba): q = el monto de su línea en 3900
      -- (negativo = utilidad). En los cortes desde el día de la apertura:
      -- los de su año lo ponen en el resultado del ejercicio; los de años
      -- siguientes, mientras ese año NO se cierre, en «ejercicios anteriores
      -- por cerrar» (con lo de octubre a diciembre del libro: el resultado
      -- de TODO 2026). Cerrado el año, los dos van dentro de utilidades
      -- retenidas y no hace falta moverlo. (Antes solo en su año: al
      -- 31-ene-2027 las utilidades retenidas saltaban de 10,000 a 49,000 y
      -- «por cerrar» decía 8,000, sin que se cerrara nada.)
      select apx.periodo, apr.q, apr.asiento_id::text as asiento, apr.numero, apr.orden,
             case when apx.anio = c.anio then 'resultado_ejercicio' else 'ejercicios_por_cerrar' end as destino
        from apx
        cross join apr
       where c.corte >= apx.hasta
         and (apx.anio = c.anio
              or (apx.anio < c.anio and not coalesce((select e.cerrado from ej e where e.anio = apx.anio), false)))
         and apr.q <> 0
    ), r as materialized (
      -- Las reclasificaciones de presentación, una fila por partida,
      -- proveedor o cuenta que va contra su renglón (al corte). comp: la
      -- reclasificación; su renglón de destino y el signo de ese renglón;
      -- filtros: con qué se baja a sus líneas.
      select 'reclasif_anticipos'::text as comp, 'pasivo_circulante'::text as d_seccion, 'anticipos_clientes'::text as d_linea,
             -1 as d_signo, y.seccion, y.linea, y.signo, sum(y.monto) as s, array_agg(distinct y.asiento_id) as ids,
             min(y.numero) as numero_min, y.filtros
        from (select l.*, jsonb_build_object('cuenta', l.cuenta)
                          || case when l.partida_tabla is null
                                  then jsonb_build_object('partida_tabla', null, 'proyecto_id', l.proyecto_id)
                                  else jsonb_build_object('partida_tabla', l.partida_tabla, 'partida_id', l.partida_id) end as filtros
                from l, k
               where l.al_corte and l.cuenta in (k.cxc, k.ret)) y
       group by y.seccion, y.linea, y.signo, y.filtros
      having sum(y.monto) < 0
      union all
      select 'reclasif_a_favor', 'activo_circulante', 'saldos_a_favor', 1, y.seccion, y.linea, y.signo, sum(y.monto),
             array_agg(distinct y.asiento_id), min(y.numero), y.filtros
        from (select l.*, case when l.linea = 'tarjetas' then jsonb_build_object('cuenta', l.cuenta)
                               else jsonb_build_object('cuenta', l.cuenta, 'tercero_tipo', l.tercero_tipo,
                                                       'tercero_id', l.tercero_id) end as filtros
                from l, k
               where l.al_corte and l.estado = 'balance'
                 and (l.cuenta = k.cxp or l.linea in ('retencion_por_pagar', 'tarjetas'))) y
       group by y.seccion, y.linea, y.signo, y.filtros
      having sum(y.monto) > 0
      union all
      select 'reclasif_sobregiro', 'pasivo_circulante', 'sobregiro_bancario', -1, l.seccion, l.linea, l.signo, sum(l.monto),
             array_agg(distinct l.asiento_id), min(l.numero), jsonb_build_object('cuenta', l.cuenta)
        from l
       where l.al_corte and l.efectivo and not l.caja
       group by l.seccion, l.linea, l.signo, l.cuenta
      having sum(l.monto) < 0
      union all
      -- La caja chica en rojo: al pasivo, con su nombre (no es un sobregiro).
      select 'reclasif_caja', 'pasivo_circulante', 'caja_en_rojo', -1, l.seccion, l.linea, l.signo, sum(l.monto),
             array_agg(distinct l.asiento_id), min(l.numero), jsonb_build_object('cuenta', l.cuenta)
        from l
       where l.al_corte and l.caja
       group by l.seccion, l.linea, l.signo, l.cuenta
      having sum(l.monto) < 0
      union all
      -- Y TODA otra cuenta de activo o de pasivo con saldo contrario al suyo
      -- (no una contra-cuenta, que es así de por sí), cuenta por cuenta.
      -- Antes solo las tres de arriba: el préstamo del accionista (2900)
      -- deudor salía como pasivo NEGATIVO —es una cuenta por cobrar al
      -- accionista: en el 1120-S, otro renglón del Schedule L (el 7, no el
      -- 19)— y un 941 pagado de más restaba a los sueldos que se deben.
      --   · un pasivo deudor va al activo: 2900 a «Cuenta por cobrar al
      --     accionista»; nómina e impuestos, a «Nómina e impuestos pagados de
      --     más»; los demás, a «Otros pasivos pagados de más»;
      --   · un activo acreedor va al pasivo: 1130 a «Préstamo del
      --     accionista»; los demás, a «Otros pasivos circulantes».
      select 'reclasif_pasivo_deudor', case when l.linea = 'prestamo_accionista' then 'otros_activos' else 'activo_circulante' end,
             case when l.linea = 'prestamo_accionista' then 'accionista_por_cobrar'
                  when l.linea in ('nomina_por_pagar', 'impuestos_por_pagar') then 'impuestos_a_favor'
                  else 'otros_saldos_deudores' end,
             1, l.seccion, l.linea, l.signo, sum(l.monto), array_agg(distinct l.asiento_id), min(l.numero),
             jsonb_build_object('cuenta', l.cuenta)
        from l, k
       where l.al_corte and l.estado = 'balance' and l.seccion in ('pasivo_circulante', 'pasivo_largo_plazo') and not l.contra
         and not (l.cuenta = k.cxp or l.linea in ('retencion_por_pagar', 'tarjetas'))
       group by l.seccion, l.linea, l.signo, l.cuenta
      having sum(l.monto) > 0
      union all
      select 'reclasif_activo_acreedor', case when l.linea = 'accionista_por_cobrar' then 'pasivo_largo_plazo' else 'pasivo_circulante' end,
             case when l.linea = 'accionista_por_cobrar' then 'prestamo_accionista' else 'otros_pasivos' end,
             -1, l.seccion, l.linea, l.signo, sum(l.monto), array_agg(distinct l.asiento_id), min(l.numero),
             jsonb_build_object('cuenta', l.cuenta)
        from l, k
       where l.al_corte and l.estado = 'balance' and l.seccion in ('activo_circulante', 'activo_fijo', 'otros_activos')
         and not l.contra and not l.efectivo and l.cuenta not in (k.cxc, k.ret)
       group by l.seccion, l.linea, l.signo, l.cuenta
      having sum(l.monto) < 0
    ), d as materialized (
      -- El detalle: cada cuenta de balance…
      select 'cuenta'::text as nivel, l.seccion, l.linea, l.cuenta, null::text as componente, l.signo,
             coalesce(sum(l.monto) filter (where l.al_corte), 0)     as saldo,
             coalesce(sum(l.monto) filter (where not l.al_corte), 0) as post,
             count(distinct l.asiento_id) filter (where l.al_corte)  as asientos,
             min(l.asiento_id::text) filter (where l.al_corte)       as asiento_min,
             min(l.numero) filter (where l.al_corte)                 as numero_min,
             jsonb_build_array(jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', l.signo,
                                                  'filtros', jsonb_build_object('cuenta', l.cuenta), 'hasta', c.corte::text)) as specs,
             case when bool_or(not l.al_corte)
                  then jsonb_build_array(jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', l.signo,
                                                            'filtros', jsonb_build_object('cuenta', l.cuenta) || (select pf.filtros from pf),
                                                            'desde', (c.corte + 1)::text))
                  else '[]'::jsonb end as specs_post
        from l
       where l.estado = 'balance'
       group by l.seccion, l.linea, l.cuenta, l.signo
      union all
      -- …los resultados, por ejercicio: el del corte, los cerrados y los
      -- por cerrar…
      select 'componente', 'capital', r2.linea_c, null, r2.componente, -1::smallint,
             coalesce(sum(r2.monto) filter (where r2.al_corte), 0), coalesce(sum(r2.monto) filter (where not r2.al_corte), 0),
             count(distinct r2.asiento_id) filter (where r2.al_corte), min(r2.asiento_id::text) filter (where r2.al_corte),
             min(r2.numero) filter (where r2.al_corte),
             case when bool_or(r2.al_corte)
                  then jsonb_build_array(jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', -1,
                         'filtros', jsonb_build_object('estado', 'resultados',
                                                       'ejercicio', jsonb_agg(distinct r2.ejercicio) filter (where r2.al_corte)),
                         'hasta', c.corte::text))
                  else '[]'::jsonb end,
             case when bool_or(not r2.al_corte)
                  then jsonb_build_array(jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', -1,
                         'filtros', jsonb_build_object('estado', 'resultados',
                                                       'ejercicio', jsonb_agg(distinct r2.ejercicio) filter (where not r2.al_corte))
                                    || (select pf.filtros from pf),
                         'desde', (c.corte + 1)::text))
                  else '[]'::jsonb end
        from (select l.*,
                     case when l.ejercicio = c.anio then 'resultado'
                          when coalesce(ej.cerrado, false) then 'arrastre'
                          else 'por_cerrar' end as componente,
                     case when l.ejercicio = c.anio then 'resultado_ejercicio'
                          when coalesce(ej.cerrado, false) then 'utilidades_retenidas'
                          else 'ejercicios_por_cerrar' end as linea_c
                from l left join ej on ej.anio = l.ejercicio
               where l.estado = 'resultados') r2
       group by r2.linea_c, r2.componente
      union all
      -- Las distribuciones de los ejercicios cerrados, plegadas a
      -- utilidades retenidas (solo si el CPA lo pidió): salen de una línea y
      -- entran en la otra.
      select 'componente', 'capital', z.linea, null, 'plegado_3200', -1::smallint,
             z.s * sum(l.monto), 0, count(distinct l.asiento_id), min(l.asiento_id::text), min(l.numero),
             jsonb_build_array(jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', -z.s,
                                                  'filtros', jsonb_build_object('linea', 'distribuciones',
                                                                                'ejercicio', jsonb_agg(distinct l.ejercicio)),
                                                  'hasta', c.corte::text)),
             '[]'::jsonb
        from l
        join ej on ej.anio = l.ejercicio and ej.cerrado
        cross join cfg
        cross join (values ('utilidades_retenidas', 1), ('distribuciones', -1)) as z(linea, s)
       where l.al_corte and cfg.plegar and l.estado = 'balance' and l.linea = 'distribuciones'
       group by z.linea, z.s
      union all
      -- El resultado de antes de la apertura: sale de utilidades retenidas y
      -- entra en el resultado del ejercicio (en su año) o en «ejercicios
      -- anteriores por cerrar» (después, mientras su año no se cierre).
      select 'componente', 'capital', z.linea, null, 'resultado_apertura', -1::smallint,
             z.s * ap.q, 0, 1::bigint, ap.asiento, ap.numero,
             jsonb_build_array(jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', -z.s,
                                                  'filtros', jsonb_build_object('asiento_id', ap.asiento, 'orden', ap.orden))),
             '[]'::jsonb
        from ap
        cross join lateral (values ('utilidades_retenidas', -1), (ap.destino, 1)) as z(linea, s)
      union all
      -- Las reclasificaciones: salen de su renglón…
      select 'componente', r.seccion, r.linea, null, r.comp, r.signo, -sum(r.s), 0,
             (select count(distinct u) from r x, unnest(x.ids) u where x.comp = r.comp and x.seccion = r.seccion and x.linea = r.linea),
             (select min(u::text) from r x, unnest(x.ids) u where x.comp = r.comp and x.seccion = r.seccion and x.linea = r.linea),
             min(r.numero_min),
             jsonb_agg(jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', -r.signo, 'filtros', r.filtros,
                                          'hasta', c.corte::text) order by r.filtros::text),
             '[]'::jsonb
        from r
       group by r.comp, r.seccion, r.linea, r.signo
      union all
      -- …y entran en el otro.
      select 'componente', r.d_seccion, r.d_linea, null, r.comp, r.d_signo::smallint, sum(r.s), 0,
             (select count(distinct u) from r x, unnest(x.ids) u where x.comp = r.comp),
             (select min(u::text) from r x, unnest(x.ids) u where x.comp = r.comp),
             min(r.numero_min),
             jsonb_agg(jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', r.d_signo, 'filtros', r.filtros,
                                          'hasta', c.corte::text) order by r.filtros::text),
             '[]'::jsonb
        from r
       group by r.comp, r.d_seccion, r.d_linea, r.d_signo
    ), dm as materialized (
      -- cifra = signo × saldo: la misma lista de líneas, con el signo de la
      -- cifra o con el del saldo (debe − haber); y las «ajustadas», con los
      -- ajustes posteriores.
      select d.*,
             d.specs as b_cifra,
             (select coalesce(jsonb_agg(jsonb_set(e.v, '{signo}', to_jsonb((e.v->>'signo')::int * d.signo)) order by e.o), '[]'::jsonb)
                from jsonb_array_elements(d.specs) with ordinality as e(v, o)) as b_saldo,
             d.specs || d.specs_post as b_cifra_aj,
             (select coalesce(jsonb_agg(jsonb_set(e.v, '{signo}', to_jsonb((e.v->>'signo')::int * d.signo)) order by e.o), '[]'::jsonb)
                from jsonb_array_elements(d.specs || d.specs_post) with ordinality as e(v, o)) as b_saldo_aj,
             ll.orden as linea_orden, ls.orden as seccion_orden,
             coalesce(m.orden, case d.componente when 'arrastre' then 1 when 'plegado_3200' then 2 when 'resultado_apertura' then 3
                                                 when 'reclasif_anticipos' then 4 when 'reclasif_a_favor' then 5
                                                 when 'reclasif_sobregiro' then 6 when 'reclasif_pasivo_deudor' then 7
                                                 when 'reclasif_activo_acreedor' then 8 when 'reclasif_caja' then 9
                                                 else 0 end) as orden,
             coalesce(m.etiqueta_es, case d.componente
               when 'arrastre'     then 'Resultados de ejercicios cerrados'
               when 'por_cerrar'   then 'Resultados de ejercicios anteriores por cerrar'
               when 'resultado'    then 'Resultado del ejercicio ' || c.anio
                                        || case when c.anio = apx.anio
                                                then ' desde el ' || to_char(apx.hasta + 1, 'DD-MM-YYYY') || ' (el libro)' else '' end
               when 'plegado_3200' then 'Distribuciones de ejercicios cerrados'
               when 'resultado_apertura' then
                 case when d.linea in ('resultado_ejercicio', 'ejercicios_por_cerrar')
                      then format('Resultado del 01-01-%s al %s según QuickBooks (la balanza de la apertura)', apx.anio,
                                  to_char(apx.hasta, 'DD-MM-YYYY'))
                      else format('Menos: el resultado del 01-01-%s al %s (va en %s)', apx.anio,
                                  to_char(apx.hasta, 'DD-MM-YYYY'),
                                  case when c.anio = apx.anio then 'el resultado del ejercicio'
                                       else 'los ejercicios anteriores por cerrar' end) end
               when 'reclasif_anticipos' then
                 case when d.linea = 'anticipos_clientes' then 'Anticipos y saldos a favor de clientes (sus partidas de cobrar)'
                      else 'Más: anticipos y saldos a favor de clientes (van al pasivo)' end
               when 'reclasif_a_favor' then
                 case when d.linea = 'saldos_a_favor' then 'Saldos a favor con proveedores y tarjetas'
                      else 'Más: saldos a favor con proveedores o tarjetas (van al activo)' end
               when 'reclasif_sobregiro' then
                 case when d.linea = 'sobregiro_bancario' then 'Sobregiro de las cuentas de efectivo en rojo'
                      else 'Más: cuentas de efectivo en rojo (van al pasivo, sobregiro)' end
               when 'reclasif_caja' then
                 case when d.linea = 'caja_en_rojo'
                      then 'Caja chica en rojo: efectivo que alguien adelantó y el libro no tiene (por corregir)'
                      else 'Más: la caja chica en rojo (va al pasivo; no es un sobregiro)' end
               when 'reclasif_pasivo_deudor' then
                 case when d.seccion in ('pasivo_circulante', 'pasivo_largo_plazo')
                      then 'Más: saldos deudores de esta cuenta de pasivo (van al activo)'
                      when d.linea = 'accionista_por_cobrar' then 'Préstamo del accionista con saldo deudor: el accionista le debe a la empresa'
                      when d.linea = 'impuestos_a_favor' then 'Nómina e impuestos pagados de más (saldo deudor)'
                      else 'Pasivos con saldo deudor (pagados de más)' end
               when 'reclasif_activo_acreedor' then
                 case when d.seccion in ('activo_circulante', 'activo_fijo', 'otros_activos')
                      then 'Más: saldos acreedores de esta cuenta de activo (van al pasivo)'
                      when d.linea = 'prestamo_accionista' then 'Cuenta por cobrar al accionista con saldo acreedor: la empresa le debe'
                      else 'Activos con saldo acreedor' end
             end) as etiqueta_es,
             coalesce(m.etiqueta_en, case d.componente
               when 'arrastre'     then 'Closed-year results'
               when 'por_cerrar'   then 'Prior-year results not yet closed'
               when 'resultado'    then 'Net income for ' || c.anio
                                        || case when c.anio = apx.anio
                                                then ' since ' || to_char(apx.hasta + 1, 'YYYY-MM-DD') || ' (books)' else '' end
               when 'plegado_3200' then 'Closed-year distributions'
               when 'resultado_apertura' then
                 case when d.linea in ('resultado_ejercicio', 'ejercicios_por_cerrar')
                      then format('Net income %s-01-01 to %s per QuickBooks (opening trial balance)', apx.anio,
                                  to_char(apx.hasta, 'YYYY-MM-DD'))
                      else format('Less: net income %s-01-01 to %s (shown in %s)', apx.anio,
                                  to_char(apx.hasta, 'YYYY-MM-DD'),
                                  case when c.anio = apx.anio then 'net income for the year'
                                       else 'prior-year results not yet closed' end) end
               when 'reclasif_anticipos' then
                 case when d.linea = 'anticipos_clientes' then 'Customer deposits and credit balances (from receivables)'
                      else 'Add back: customer deposits and credit balances (shown as liabilities)' end
               when 'reclasif_a_favor' then
                 case when d.linea = 'saldos_a_favor' then 'Supplier and credit card debit balances'
                      else 'Add back: supplier or credit card debit balances (shown as assets)' end
               when 'reclasif_sobregiro' then
                 case when d.linea = 'sobregiro_bancario' then 'Overdrawn cash accounts'
                      else 'Add back: overdrawn cash accounts (shown as liabilities)' end
               when 'reclasif_caja' then
                 case when d.linea = 'caja_en_rojo'
                      then 'Negative petty cash: cash someone advanced that the books do not show (to be corrected)'
                      else 'Add back: negative petty cash (shown as a liability; not a bank overdraft)' end
               when 'reclasif_pasivo_deudor' then
                 case when d.seccion in ('pasivo_circulante', 'pasivo_largo_plazo')
                      then 'Add back: debit balances of this liability (shown as assets)'
                      when d.linea = 'accionista_por_cobrar' then 'Shareholder loan with a debit balance: due from shareholder'
                      when d.linea = 'impuestos_a_favor' then 'Overpaid payroll and taxes (debit balances)'
                      else 'Liabilities with debit balances (overpaid)' end
               when 'reclasif_activo_acreedor' then
                 case when d.seccion in ('activo_circulante', 'activo_fijo', 'otros_activos')
                      then 'Add back: credit balances of this asset (shown as liabilities)'
                      when d.linea = 'prestamo_accionista' then 'Due from shareholder with a credit balance: owed to the shareholder'
                      else 'Assets with credit balances' end
             end) as etiqueta_en
        from d
        left join apx on true
        left join public.v_estados_mapeo m on m.cuenta = d.cuenta
        left join public.estados_lineas ll on ll.estado = 'balance' and ll.seccion = d.seccion and ll.linea = d.linea
        left join public.estados_lineas ls on ls.estado = 'balance' and ls.seccion = d.seccion and ls.linea = d.seccion
    ), tot as materialized (
      select sum(dm.signo * dm.saldo) filter (where dm.seccion in ('activo_circulante', 'activo_fijo', 'otros_activos')) as activo,
             sum(dm.signo * dm.saldo) filter (where dm.seccion in ('pasivo_circulante', 'pasivo_largo_plazo'))           as pasivo,
             sum(dm.signo * dm.saldo) filter (where dm.seccion = 'capital')                                             as capital,
             sum(dm.signo * (dm.saldo + dm.post))
               filter (where dm.seccion in ('activo_circulante', 'activo_fijo', 'otros_activos'))                       as activo_aj,
             sum(dm.signo * (dm.saldo + dm.post)) filter (where dm.seccion in ('pasivo_circulante', 'pasivo_largo_plazo')) as pasivo_aj,
             sum(dm.signo * (dm.saldo + dm.post)) filter (where dm.seccion = 'capital')                                 as capital_aj,
             (select count(distinct l.asiento_id) from l where l.al_corte) as asientos,
             -- Los componentes del activo y del pasivo (las reclasificaciones):
             -- el total baja también a ellos.
             (select coalesce(jsonb_agg(e.v order by x.orden, e.o), '[]'::jsonb)
                from dm x, jsonb_array_elements(x.b_cifra) with ordinality as e(v, o)
               where x.nivel = 'componente' and x.seccion in ('activo_circulante', 'activo_fijo', 'otros_activos')) as comp_activo,
             (select coalesce(jsonb_agg(e.v order by x.orden, e.o), '[]'::jsonb)
                from dm x, jsonb_array_elements(x.b_cifra) with ordinality as e(v, o)
               where x.nivel = 'componente' and x.seccion in ('pasivo_circulante', 'pasivo_largo_plazo')) as comp_pasivo
        from dm
    ), tp as materialized (
      -- Los ajustes posteriores de los totales, por familia de cuentas.
      select case when pf.hay then jsonb_build_array(
                    jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', 1, 'desde', (c.corte + 1)::text,
                      'filtros', jsonb_build_object('estado', 'balance',
                                   'seccion', jsonb_build_array('activo_circulante', 'activo_fijo', 'otros_activos')) || pf.filtros))
                  else '[]'::jsonb end as activo,
             case when pf.hay then jsonb_build_array(
                    jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', -1, 'desde', (c.corte + 1)::text,
                      'filtros', jsonb_build_object('estado', 'balance',
                                   'seccion', jsonb_build_array('pasivo_circulante', 'pasivo_largo_plazo')) || pf.filtros))
                  else '[]'::jsonb end as pasivo,
             case when pf.hay then jsonb_build_array(
                    jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', -1, 'desde', (c.corte + 1)::text,
                      'filtros', jsonb_build_object('estado', 'balance', 'seccion', 'capital') || pf.filtros),
                    jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', -1, 'desde', (c.corte + 1)::text,
                      'filtros', jsonb_build_object('estado', 'resultados') || pf.filtros))
                  else '[]'::jsonb end as capital,
             case when pf.hay then jsonb_build_array(
                    jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', 1, 'desde', (c.corte + 1)::text,
                      'filtros', pf.filtros))
                  else '[]'::jsonb end as todo
        from pf
    )
    select dm.nivel, dm.seccion, dm.seccion_orden, dm.linea, dm.linea_orden, dm.orden, dm.cuenta, dm.componente,
           dm.etiqueta_es, dm.etiqueta_en, dm.saldo::numeric(14,2) as saldo, (dm.signo * dm.saldo)::numeric(14,2) as cifra,
           (dm.saldo + dm.post)::numeric(14,2) as saldo_ajustado, (dm.signo * (dm.saldo + dm.post))::numeric(14,2) as cifra_ajustada,
           dm.asientos, case when dm.asientos = 1 then dm.asiento_min::uuid end as asiento_id,
           case when dm.asientos = 1 then dm.numero_min end as numero, null::boolean as cuadra,
           jsonb_build_object('saldo', dm.b_saldo, 'cifra', dm.b_cifra, 'saldo_ajustado', dm.b_saldo_aj,
                              'cifra_ajustada', dm.b_cifra_aj) as bajar
      from dm
    union all
    -- El renglón: la suma de su detalle (y baja a todas sus piezas).
    select 'linea', g.seccion, g.seccion_orden, g.linea, g.linea_orden, g.linea_orden, null, null, g.etiqueta_es, g.etiqueta_en,
           g.saldo::numeric(14,2), g.cifra::numeric(14,2), g.saldo_aj::numeric(14,2), g.cifra_aj::numeric(14,2),
           null::bigint, null, null, null,
           jsonb_build_object(
             'saldo', (select coalesce(jsonb_agg(e.v order by x.orden, x.cuenta, x.componente, e.o), '[]'::jsonb)
                         from dm x, jsonb_array_elements(x.b_saldo) with ordinality as e(v, o)
                        where x.seccion = g.seccion and x.linea = g.linea),
             'cifra', (select coalesce(jsonb_agg(e.v order by x.orden, x.cuenta, x.componente, e.o), '[]'::jsonb)
                         from dm x, jsonb_array_elements(x.b_cifra) with ordinality as e(v, o)
                        where x.seccion = g.seccion and x.linea = g.linea),
             'saldo_ajustado', (select coalesce(jsonb_agg(e.v order by x.orden, x.cuenta, x.componente, e.o), '[]'::jsonb)
                                  from dm x, jsonb_array_elements(x.b_saldo_aj) with ordinality as e(v, o)
                                 where x.seccion = g.seccion and x.linea = g.linea),
             'cifra_ajustada', (select coalesce(jsonb_agg(e.v order by x.orden, x.cuenta, x.componente, e.o), '[]'::jsonb)
                                  from dm x, jsonb_array_elements(x.b_cifra_aj) with ordinality as e(v, o)
                                 where x.seccion = g.seccion and x.linea = g.linea))
      from (select dm.seccion, dm.linea, min(dm.seccion_orden) as seccion_orden, min(dm.linea_orden) as linea_orden,
                   min(ll.etiqueta_es) as etiqueta_es, min(ll.etiqueta_en) as etiqueta_en,
                   sum(dm.saldo) as saldo, sum(dm.signo * dm.saldo) as cifra,
                   sum(dm.saldo + dm.post) as saldo_aj, sum(dm.signo * (dm.saldo + dm.post)) as cifra_aj
              from dm
              left join public.estados_lineas ll on ll.estado = 'balance' and ll.seccion = dm.seccion and ll.linea = dm.linea
             group by dm.seccion, dm.linea) g
    union all
    -- La sección: su subtotal.
    select 'seccion', g.seccion, g.seccion_orden, g.seccion, g.seccion_orden, g.seccion_orden, null, null, g.etiqueta_es,
           g.etiqueta_en, g.saldo::numeric(14,2), g.cifra::numeric(14,2), g.saldo_aj::numeric(14,2), g.cifra_aj::numeric(14,2),
           null::bigint, null, null, null,
           jsonb_build_object(
             'saldo', (select coalesce(jsonb_agg(e.v order by x.linea_orden, x.orden, x.cuenta, x.componente, e.o), '[]'::jsonb)
                         from dm x, jsonb_array_elements(x.b_saldo) with ordinality as e(v, o) where x.seccion = g.seccion),
             'cifra', (select coalesce(jsonb_agg(e.v order by x.linea_orden, x.orden, x.cuenta, x.componente, e.o), '[]'::jsonb)
                         from dm x, jsonb_array_elements(x.b_cifra) with ordinality as e(v, o) where x.seccion = g.seccion),
             'saldo_ajustado', (select coalesce(jsonb_agg(e.v order by x.linea_orden, x.orden, x.cuenta, x.componente, e.o), '[]'::jsonb)
                                  from dm x, jsonb_array_elements(x.b_saldo_aj) with ordinality as e(v, o) where x.seccion = g.seccion),
             'cifra_ajustada', (select coalesce(jsonb_agg(e.v order by x.linea_orden, x.orden, x.cuenta, x.componente, e.o), '[]'::jsonb)
                                  from dm x, jsonb_array_elements(x.b_cifra_aj) with ordinality as e(v, o) where x.seccion = g.seccion))
      from (select dm.seccion, min(dm.seccion_orden) as seccion_orden, min(ls.etiqueta_es) as etiqueta_es,
                   min(ls.etiqueta_en) as etiqueta_en, sum(dm.saldo) as saldo, sum(dm.signo * dm.saldo) as cifra,
                   sum(dm.saldo + dm.post) as saldo_aj, sum(dm.signo * (dm.saldo + dm.post)) as cifra_aj
              from dm
              left join public.estados_lineas ls on ls.estado = 'balance' and ls.seccion = dm.seccion and ls.linea = dm.seccion
             group by dm.seccion) g
    union all
    -- Los totales.
    select 'total', 'totales', 9000, t.linea, lt.orden, lt.orden, null, null, lt.etiqueta_es, lt.etiqueta_en,
           null::numeric(14,2), t.cifra::numeric(14,2), null::numeric(14,2), t.cifra_aj::numeric(14,2), tot.asientos, null, null,
           case when t.linea = 'cuadra' then coalesce(t.cifra, 0) = 0 and coalesce(t.cifra_aj, 0) = 0 end,
           jsonb_build_object('cifra', t.bajar, 'cifra_ajustada', t.bajar || t.bajar_post)
      from tot
      cross join tp
      cross join lateral (values
        ('total_activo', coalesce(tot.activo, 0), coalesce(tot.activo_aj, 0),
         jsonb_build_array(jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', 1, 'hasta', c.corte::text,
           'filtros', jsonb_build_object('estado', 'balance',
                                         'seccion', jsonb_build_array('activo_circulante', 'activo_fijo', 'otros_activos'))))
         || tot.comp_activo,
         tp.activo),
        ('total_pasivo', coalesce(tot.pasivo, 0), coalesce(tot.pasivo_aj, 0),
         jsonb_build_array(jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', -1, 'hasta', c.corte::text,
           'filtros', jsonb_build_object('estado', 'balance',
                                         'seccion', jsonb_build_array('pasivo_circulante', 'pasivo_largo_plazo'))))
         || tot.comp_pasivo,
         tp.pasivo),
        ('total_capital', coalesce(tot.capital, 0), coalesce(tot.capital_aj, 0),
         jsonb_build_array(jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', -1, 'hasta', c.corte::text,
                                              'filtros', jsonb_build_object('estado', 'balance', 'seccion', 'capital')),
                           jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', -1, 'hasta', c.corte::text,
                                              'filtros', jsonb_build_object('estado', 'resultados'))),
         tp.capital),
        ('pasivo_mas_capital', coalesce(tot.pasivo, 0) + coalesce(tot.capital, 0), coalesce(tot.pasivo_aj, 0) + coalesce(tot.capital_aj, 0),
         jsonb_build_array(jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', -1, 'hasta', c.corte::text,
           'filtros', jsonb_build_object('estado', 'balance',
                                         'seccion', jsonb_build_array('pasivo_circulante', 'pasivo_largo_plazo', 'capital'))),
                           jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', -1, 'hasta', c.corte::text,
                                              'filtros', jsonb_build_object('estado', 'resultados')))
         || tot.comp_pasivo,
         tp.pasivo || tp.capital),
        ('cuadra', coalesce(tot.activo, 0) - coalesce(tot.pasivo, 0) - coalesce(tot.capital, 0),
         coalesce(tot.activo_aj, 0) - coalesce(tot.pasivo_aj, 0) - coalesce(tot.capital_aj, 0),
         jsonb_build_array(jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', 1, 'hasta', c.corte::text,
                                              'filtros', '{}'::jsonb)),
         tp.todo)
      ) as t(linea, cifra, cifra_aj, bajar, bajar_post)
      left join public.estados_lineas lt on lt.estado = 'balance' and lt.seccion = 'totales' and lt.linea = t.linea
     where exists (select 1 from dm)
  ) x;

-- ---------------------------------------------------------------------
-- 4 · EL ESTADO DE RESULTADOS, también por trimestre y con el porcentaje
--     de cada renglón sobre los ingresos, pct_ingresos, la última columna
--     (la de la c4-estados.sql de hoy, su sección 4.3, tal cual; se rehace
--     en su sitio).
-- ---------------------------------------------------------------------
create or replace view public.v_resultados with (security_invoker = true) as
select p.periodo, p.tipo as periodo_tipo, p.desde, p.hasta, p.anio, x.*
  from (select p0.periodo, p0.tipo, p0.desde, p0.hasta, p0.anio from public.periodos p0
        union all
        -- (C-P23: cada trimestre, y 'trimestre', el que va en curso hasta hoy)
        select t.periodo, t.tipo, t.desde, t.corte, t.anio from public.v_trimestres t) p
  cross join lateral (
    with k as materialized (
      -- Los límites: el período, el anterior y el año; y el primer día con
      -- resultados en el libro (el siguiente a la apertura). El anterior
      -- de un trimestre es el trimestre anterior, entero (también el de
      -- 'trimestre', el que va en curso).
      select y.*, y.ant_desde >= y.libro_desde as hay_ant,
             greatest(make_date(p.anio, 1, 1), y.libro_desde) as acum_desde
        from (select case when p.tipo = 'anio' then make_date(p.anio - 1, 1, 1)
                          when p.tipo in ('trimestre', 'trimestre_hoy') then (p.desde - interval '3 months')::date
                          else (p.desde - interval '1 month')::date end                     as ant_desde,
                     p.desde - 1                                                            as ant_hasta,
                     case when p.tipo = 'anio' then p.anio - 1
                          when p.tipo in ('trimestre', 'trimestre_hoy')
                            then extract(year from (p.desde - interval '3 months'))::int
                          else extract(year from (p.desde - interval '1 month'))::int end   as ant_anio,
                     make_date(p.anio, 1, 1)                                                as anio_desde,
                     coalesce((select pa.hasta + 1 from public.periodos pa where pa.tipo = 'apertura' order by pa.desde limit 1),
                              (select min(pm.desde) from public.periodos pm))               as libro_desde) y
    ), l as materialized (
      select v.cuenta, v.seccion, v.linea, v.signo, v.monto, v.asiento_id, v.numero, v.fecha, v.ejercicio,
             v.periodo_efectivo,
             (v.ejercicio = p.anio and v.fecha between p.desde and p.hasta)                           as en_mes,
             (v.ejercicio = k.ant_anio and v.fecha between k.ant_desde and k.ant_hasta)               as en_ant,
             (v.ejercicio = p.anio and v.fecha between k.anio_desde and p.hasta)                      as en_acum,
             -- (Por FECHA: el período que corrige termina a más tardar el
             -- último día de este; un ajuste al AÑO 2026 es del 31-dic, no
             -- de octubre.)
             (v.ejercicio = p.anio and v.fecha > p.hasta and v.tipo = 'ajuste_cpa'
              and (p.tipo = 'anio' or v.efectivo_hasta <= p.hasta))                                  as en_post
        from public.v_libro v, k
       where v.estado = 'resultados'
         and v.ejercicio in (p.anio, k.ant_anio)
    ), c as materialized (
      select l.seccion, l.linea, l.cuenta, l.signo,
             coalesce(sum(l.monto) filter (where l.en_mes), 0)  as s_mes,
             coalesce(sum(l.monto) filter (where l.en_ant), 0)  as s_ant,
             coalesce(sum(l.monto) filter (where l.en_acum), 0) as s_acum,
             coalesce(sum(l.monto) filter (where l.en_post), 0) as s_post,
             count(distinct l.asiento_id) filter (where l.en_mes) as asientos,
             min(l.asiento_id::text) filter (where l.en_mes)       as asiento_min,
             min(l.numero) filter (where l.en_mes)                 as numero_min
        from l
       where l.en_mes or l.en_ant or l.en_acum or l.en_post
       group by l.seccion, l.linea, l.cuenta, l.signo
    ), cm as materialized (
      select c.*, m.orden, m.etiqueta_es, m.etiqueta_en, coalesce(ls.orden, 0) as seccion_orden,
             coalesce(ll.orden, 0) as linea_orden, ll.etiqueta_es as linea_es, ll.etiqueta_en as linea_en,
             ls.etiqueta_es as seccion_es, ls.etiqueta_en as seccion_en
        from c
        join public.v_estados_mapeo m on m.cuenta = c.cuenta
        left join public.estados_lineas ls on ls.estado = 'resultados' and ls.seccion = c.seccion and ls.linea = c.seccion
        left join public.estados_lineas ll on ll.estado = 'resultados' and ll.seccion = c.seccion and ll.linea = c.linea
    ), g as materialized (
      -- Una fila por cifra que se pinta: la cuenta, el renglón agrupado, la
      -- sección y las utilidades. filtros: con qué líneas de v_libro se
      -- baja (el período lo ponen desde y hasta).
      select 'cuenta'::text as nivel, cm.seccion, cm.seccion_orden, cm.linea, cm.linea_orden, cm.orden, cm.cuenta,
             cm.etiqueta_es, cm.etiqueta_en, cm.signo, cm.s_mes, cm.s_ant, cm.s_acum, cm.s_post, cm.asientos,
             cm.asiento_min, cm.numero_min, jsonb_build_object('cuenta', cm.cuenta) as filtros
        from cm
      union all
      select 'linea', cm.seccion, min(cm.seccion_orden), cm.linea, min(cm.linea_orden), min(cm.linea_orden), null,
             min(cm.linea_es), min(cm.linea_en), min(cm.signo), sum(cm.s_mes), sum(cm.s_ant), sum(cm.s_acum), sum(cm.s_post),
             null, null, null, jsonb_build_object('seccion', cm.seccion, 'linea', cm.linea)
        from cm
       where cm.linea <> cm.seccion
       group by cm.seccion, cm.linea
      union all
      select 'seccion', cm.seccion, min(cm.seccion_orden), cm.seccion, min(cm.seccion_orden), min(cm.seccion_orden), null,
             min(cm.seccion_es), min(cm.seccion_en), min(cm.signo), sum(cm.s_mes), sum(cm.s_ant), sum(cm.s_acum),
             sum(cm.s_post), null, null, null, jsonb_build_object('seccion', cm.seccion)
        from cm
       group by cm.seccion
      union all
      select 'total', 'totales', 9000, t.linea, lt.orden, lt.orden, null, lt.etiqueta_es, lt.etiqueta_en, -1::smallint,
             coalesce(sum(cm.s_mes), 0), coalesce(sum(cm.s_ant), 0), coalesce(sum(cm.s_acum), 0), coalesce(sum(cm.s_post), 0),
             null, null, null, jsonb_build_object('seccion', to_jsonb(t.secciones))
        from (values ('utilidad_bruta',     array['ingresos', 'costo']),
                     ('utilidad_operacion', array['ingresos', 'costo', 'gastos']),
                     ('utilidad_neta',      array['ingresos', 'costo', 'gastos', 'otros_ingresos', 'otros_gastos'])) as t(linea, secciones)
        left join cm on cm.seccion = any (t.secciones)
        left join public.estados_lineas lt on lt.estado = 'resultados' and lt.seccion = 'totales' and lt.linea = t.linea
       where exists (select 1 from cm)
       group by t.linea, t.secciones, lt.orden, lt.etiqueta_es, lt.etiqueta_en
    ), ti as materialized (
      -- Los ingresos del período (la sección 'ingresos': las ventas), para
      -- el porcentaje de cada renglón (C-P23).
      select coalesce(sum(cm.signo * cm.s_mes), 0) as ingresos from cm where cm.seccion = 'ingresos'
    )
    select g.nivel, g.seccion, g.seccion_orden, g.linea, g.linea_orden, g.orden, g.cuenta, g.etiqueta_es, g.etiqueta_en,
           (g.signo * g.s_mes)::numeric(14,2)                        as mes,
           (case when k.hay_ant then g.signo * g.s_ant end)::numeric(14,2) as mes_anterior,
           (case when k.hay_ant then g.signo * (g.s_mes - g.s_ant) end)::numeric(14,2) as variacion,
           -- variacion sobre |mes_anterior|: con el signo del estado (una
           -- venta que baja, en negativo; una pérdida que pasa a ganancia, en
           -- positivo).
           case when k.hay_ant and g.s_ant <> 0 then round(100 * g.signo * (g.s_mes - g.s_ant) / abs(g.s_ant), 1) end as variacion_pct,
           (g.signo * g.s_acum)::numeric(14,2)                       as acumulado,
           k.acum_desde                                              as acumulado_desde,
           (g.signo * g.s_post)::numeric(14,2)                       as posteriores,
           (g.signo * (g.s_acum + g.s_post))::numeric(14,2)          as acumulado_ajustado,
           g.asientos,
           case when g.asientos = 1 then g.asiento_min::uuid end     as asiento_id,
           case when g.asientos = 1 then g.numero_min end            as numero,
           jsonb_build_object(
             'mes',          jsonb_build_array(jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', g.signo,
                               'filtros', g.filtros || jsonb_build_object('estado', 'resultados', 'ejercicio', p.anio),
                               'desde', p.desde::text, 'hasta', p.hasta::text)),
             'mes_anterior', jsonb_build_array(jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', g.signo,
                               'filtros', g.filtros || jsonb_build_object('estado', 'resultados', 'ejercicio', k.ant_anio),
                               'desde', k.ant_desde::text, 'hasta', k.ant_hasta::text)),
             'variacion',    jsonb_build_array(jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', g.signo,
                               'filtros', g.filtros || jsonb_build_object('estado', 'resultados', 'ejercicio', p.anio),
                               'desde', p.desde::text, 'hasta', p.hasta::text),
                                               jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', -g.signo,
                               'filtros', g.filtros || jsonb_build_object('estado', 'resultados', 'ejercicio', k.ant_anio),
                               'desde', k.ant_desde::text, 'hasta', k.ant_hasta::text)),
             'acumulado',    jsonb_build_array(jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', g.signo,
                               'filtros', g.filtros || jsonb_build_object('estado', 'resultados', 'ejercicio', p.anio),
                               'desde', k.anio_desde::text, 'hasta', p.hasta::text)),
             'posteriores',  jsonb_build_array(jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', g.signo,
                               'filtros', g.filtros || jsonb_build_object('estado', 'resultados', 'ejercicio', p.anio,
                                                                          'tipo', 'ajuste_cpa')
                                          || case when p.tipo = 'anio' then '{}'::jsonb
                                                  else jsonb_build_object('efectivo_hasta_hasta', p.hasta) end,
                               'desde', (p.hasta + 1)::text)),
             'acumulado_ajustado', jsonb_build_array(jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', g.signo,
                               'filtros', g.filtros || jsonb_build_object('estado', 'resultados', 'ejercicio', p.anio),
                               'desde', k.anio_desde::text, 'hasta', p.hasta::text),
                                                     jsonb_build_object('vista', 'v_libro', 'campo', 'monto', 'signo', g.signo,
                               'filtros', g.filtros || jsonb_build_object('estado', 'resultados', 'ejercicio', p.anio,
                                                                          'tipo', 'ajuste_cpa')
                                          || case when p.tipo = 'anio' then '{}'::jsonb
                                                  else jsonb_build_object('efectivo_hasta_hasta', p.hasta) end,
                               'desde', (p.hasta + 1)::text))) as bajar,
           -- (C-P23) cuánto es de los ingresos del período: 100 × mes /
           -- ingresos, con un decimal. Nulo si el período no tiene ingresos
           -- (o salen en negativo): la pantalla pinta «—», no un 0 %. Va la
           -- última: una columna nueva de una vista solo cabe al final.
           case when ti.ingresos > 0 then round(100 * g.signo * g.s_mes / ti.ingresos, 1) end as pct_ingresos
      from g, k, ti
  ) x;

comment on view public.v_trimestres          is 'c4: los trimestres de los meses que el libro tiene (2026-Q4…) y ''trimestre'', el que va en curso hasta hoy: sus fechas, para v_resultados, v_balance_general y fn_estados_control.';
comment on view public.v_balance_general     is 'c4: el balance general a cada corte (el fin de cada período, de cada trimestre y hoy): activo = pasivo + capital (con el resultado del ejercicio, el arrastre y lo por cerrar).';
comment on view public.v_resultados          is 'c4: el estado de resultados de cada período (mes, trimestre o año): el período, el anterior, la variación, lo del año, los ajustes posteriores y cuánto es cada renglón de los ingresos (pct_ingresos).';

-- ---------------------------------------------------------------------
-- 5 · LAS FUNCIONES que llevan la lista de las vistas de los estados (son
--     29 con la nueva) y EL CONTROL, que acepta un trimestre: las de la
--     c4-estados.sql de hoy (secciones 1.6, 7.7 y 8), tal cual.
-- ---------------------------------------------------------------------
create or replace function public.fn_estados_vistas_ajenas()
returns text
language sql
stable
set search_path = public, pg_temp
as $$
  with c4(v) as (
    select unnest(array['v_estados_mapeo_propuesto', 'v_estados_mapeo', 'v_cortes', 'v_trimestres', 'v_ejercicios', 'v_libro', 'v_mayor',
                        'v_asiento_papel', 'v_qb_balanzas', 'v_balanza_base', 'v_balanza', 'v_balanza_obra',
                        'v_balance_general', 'v_resultados', 'v_flujo_lineas', 'v_flujo_caja', 'v_efectivo_movimientos',
                        'v_flujo_real_por_mes', 'v_saldos_dinero', 'v_cxc_antiguedad', 'v_cxp_antiguedad', 'v_gasto_lineas',
                        'v_gasto_por_categoria', 'v_gasto_por_proveedor', 'v_costo_por_obra', 'v_obras_dinero',
                        'v_comparacion', 'v_comparacion_obra', 'v_comparacion_resumen'])
  )
  select string_agg(distinct x.que, ', ')
    from (select format('la vista %s', dc.oid::regclass) as que
            from pg_depend d
            join pg_rewrite rw on d.classid = 'pg_rewrite'::regclass and rw.oid = d.objid
            join pg_class dc on dc.oid = rw.ev_class
            join pg_class cv on d.refclassid = 'pg_class'::regclass and cv.oid = d.refobjid
           where cv.relnamespace = 'public'::regnamespace and cv.relkind = 'v' and cv.relname in (select c4.v from c4)
             and dc.oid <> cv.oid
             and not (dc.relnamespace = 'public'::regnamespace and dc.relname in (select c4.v from c4))
          union all
          select format('la función %s', f.oid::regprocedure)
            from pg_depend d
            join pg_proc f on d.classid = 'pg_proc'::regclass and f.oid = d.objid
            join pg_class cv on d.refclassid = 'pg_class'::regclass and cv.oid = d.refobjid
           where cv.relnamespace = 'public'::regnamespace and cv.relkind = 'v' and cv.relname in (select c4.v from c4)
          union all
          select format('la función %s', f.oid::regprocedure)
            from pg_depend d
            join pg_proc f on d.classid = 'pg_proc'::regclass and f.oid = d.objid
            join pg_type ty on d.refclassid = 'pg_type'::regclass and ty.oid = d.refobjid
            join pg_class cv on cv.oid = ty.typrelid
           where cv.relnamespace = 'public'::regnamespace and cv.relkind = 'v' and cv.relname in (select c4.v from c4)) x
$$;
revoke execute on function public.fn_estados_vistas_ajenas() from public, anon, authenticated, service_role;

create or replace function public.fn_estados_huellas_calcular()
returns table (tipo text, objeto text, md5 text)
language sql
stable
set search_path = public, pg_temp
as $$
  select 'funcion'::text, p.oid::regprocedure::text, md5(pg_get_functiondef(p.oid))
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.prokind = 'f'
     and (p.proname like 'fn\_estados\_%' or p.proname like 'fn\_apertura%' or p.proname like 'fn\_comparacion\_%'
          or p.proname like 'fn\_diferencia\_%')
     and p.proname <> 'fn_estados_huellas'
  union all
  select 'trigger'::text, c.relname || '.' || t.tgname, md5(pg_get_triggerdef(t.oid))
    from pg_trigger t
    join pg_class c on c.oid = t.tgrelid
   where c.relnamespace = 'public'::regnamespace and not t.tgisinternal
     and c.relname in ('estados_historial', 'estados_lineas', 'estados_mapeo', 'estados_config', 'apertura_mapeo_qb',
                       'apertura_balanza_qb', 'comparacion_qb', 'diferencias')
  union all
  select 'regla'::text, c.relname || '.' || r.rulename, md5(pg_get_ruledef(r.oid))
    from pg_rewrite r
    join pg_class c on c.oid = r.ev_class
   where c.relnamespace = 'public'::regnamespace and r.rulename <> '_RETURN'
     and c.relname in ('estados_historial', 'estados_lineas', 'estados_mapeo', 'estados_config', 'apertura_mapeo_qb',
                       'apertura_balanza_qb', 'comparacion_qb', 'diferencias')
  union all
  -- (Cada vista por su árbol guardado —la regla _RETURN de pg_rewrite— y
  -- sus opciones, como las del banco en c6: cualquier cambio de su
  -- definición lo cambia, sin reconstruir su texto. Con pg_get_viewdef las
  -- 28 de entonces tardaban de 30 a 70 ms en CADA llamada al control, que las
  -- recalcula; así, unos 10 ms. Ronda 4 de c6.)
  select 'vista'::text, c.relname, md5(r.ev_action::text || coalesce(array_to_string(c.reloptions, ','), ''))
    from pg_class c
    join pg_rewrite r on r.ev_class = c.oid and r.rulename = '_RETURN'
   where c.relnamespace = 'public'::regnamespace and c.relkind = 'v'
     and c.relname in ('v_estados_mapeo_propuesto', 'v_estados_mapeo', 'v_cortes', 'v_trimestres', 'v_ejercicios', 'v_libro', 'v_mayor',
                       'v_asiento_papel', 'v_qb_balanzas', 'v_balanza_base', 'v_balanza', 'v_balanza_obra',
                       'v_balance_general', 'v_resultados', 'v_flujo_lineas', 'v_flujo_caja', 'v_efectivo_movimientos',
                       'v_flujo_real_por_mes', 'v_saldos_dinero', 'v_cxc_antiguedad', 'v_cxp_antiguedad', 'v_gasto_lineas',
                       'v_gasto_por_categoria', 'v_gasto_por_proveedor', 'v_costo_por_obra', 'v_obras_dinero',
                       'v_comparacion', 'v_comparacion_obra', 'v_comparacion_resumen')
$$;
revoke execute on function public.fn_estados_huellas_calcular() from public, anon, authenticated, service_role;

create or replace function public.fn_estados_control(p_periodo text, p_vistas text[] default null)
returns table (orden int, vista text, filas bigint, esperadas bigint, ok boolean, detalle text)
language plpgsql
set search_path = public, pg_temp
set jit = off
as $$
declare
  -- Las vistas que el control conoce (las de pantalla y a las que se
  -- baja), y las que van por corte (valen con 'hoy').
  v_conoce  text[] := array['v_estados_mapeo', 'v_cortes', 'v_libro', 'v_mayor', 'v_asiento_papel', 'v_balanza',
                            'v_balanza_obra', 'v_balance_general', 'v_resultados', 'v_flujo_lineas', 'v_flujo_caja',
                            'v_efectivo_movimientos', 'v_flujo_real_por_mes', 'v_saldos_dinero', 'v_cxc_antiguedad',
                            'v_cxp_antiguedad', 'v_gasto_lineas', 'v_gasto_por_categoria', 'v_gasto_por_proveedor',
                            'v_costo_por_obra', 'v_obras_dinero', 'v_qb_balanzas', 'v_comparacion', 'v_comparacion_resumen',
                            'v_comparacion_obra'];
  v_corte   text[] := array['v_estados_mapeo', 'v_cortes', 'v_balance_general', 'v_saldos_dinero', 'v_cxc_antiguedad',
                            'v_cxp_antiguedad', 'v_obras_dinero'];
  -- Las que valen con un trimestre (C-P23): el estado de resultados y el
  -- balance, con su cuadre entre los dos, y el mapeo.
  v_trim    text[] := array['v_estados_mapeo', 'v_balance_general', 'v_resultados'];
  v_es_trim boolean := false;
  v_hoy     boolean := p_periodo = 'hoy';
  v_pp      periodos;
  v_pid     text;          -- el período ('hoy' con 'hoy')
  v_tipo    text;
  v_desde   date;
  v_hasta   date;
  v_anio    int;
  v_pedidas text[];
  v_x       text;
  v_esp     jsonb;
  v_err_e   text;
  v_en      text;
  r         record;
  v_err     text;
  v_n       bigint;
  v_cuadra  boolean;
  v_valor   numeric;
  v_det     text;
  v_cuad    jsonb := '[]'::jsonb;
  v_res     numeric;
  v_bal     numeric;
  v_ef_fl   numeric;       -- el efectivo al final del flujo (v_flujo_caja)
  v_ef_re   numeric;       -- el del Panel (v_flujo_real_por_mes)
  v_ef_pd   boolean := false;
  v_apn     text;
  v_hsel    text;
  v_hcal    text;
  v_prot    text[] := '{}';
  v_hue     text[] := '{}';
  v_tablas  text[] := array['estados_historial', 'estados_lineas', 'estados_mapeo', 'estados_config', 'apertura_mapeo_qb',
                            'apertura_balanza_qb', 'comparacion_qb', 'diferencias'];
  v_vistas  text[] := array['v_estados_mapeo_propuesto', 'v_estados_mapeo', 'v_cortes', 'v_trimestres', 'v_ejercicios', 'v_libro', 'v_mayor',
                            'v_asiento_papel', 'v_balanza_base', 'v_balanza', 'v_balanza_obra', 'v_balance_general',
                            'v_resultados', 'v_flujo_lineas', 'v_flujo_caja', 'v_efectivo_movimientos',
                            'v_flujo_real_por_mes', 'v_saldos_dinero', 'v_cxc_antiguedad', 'v_cxp_antiguedad',
                            'v_gasto_lineas', 'v_gasto_por_categoria', 'v_gasto_por_proveedor', 'v_costo_por_obra',
                            'v_obras_dinero', 'v_qb_balanzas', 'v_comparacion', 'v_comparacion_obra', 'v_comparacion_resumen'];
  -- La versión de QuickBooks que la sesión esté mirando (3.6): el control
  -- mira siempre la última, y al terminar la sesión sigue como estaba.
  -- (Un «set c4.… » en la cabecera de la función no se puede: Postgres no
  -- deja a quien no es superusuario fijar ahí una variable propia.)
  v_cmp     text := current_setting('c4.comparar_documento', true);
  -- (lo ajeno que lee las tablas de c4: ver las protecciones, en 3)
  v_rel     oid[];
  v_fn_c4   oid[];
  v_c2ok    oid[] := '{}';
  v_lee     oid[];
  v_nuevas  oid[];
  v_simples text;
  v_compues text;
  v_fnn     text;
  v_rx_c    text;
  v_rx_k    text;
  v_rx_s    text;
  v_rx_f    text;
  v_c2sel   text;
  v_ajenas  text[] := '{}';
  -- (lo sellado por c6 y sin cambios, y las candidatas de lo ajeno con su
  -- texto sin comentarios, calculadas una vez: ver las protecciones, en 3)
  v_c6sel   text;
  v_c6ok    oid[] := '{}';
  v_cand    oid[] := '{}';
  v_csrc    text[] := '{}';
  v_prev    oid[];
  v_vuelta  int := 0;
  -- EL TOPE POR RELOJ (ronda 4 de c6): la API de Supabase corta cada llamada
  -- a los 8 s (57014) y la instancia de producción es unas diez veces más
  -- lenta que el banco de pruebas. Pasado el tope, las vistas que faltan
  -- salen con ok nulo y «Sigue…»: conta.js las vuelve a pedir en otra
  -- llamada (ver la cabecera de la función).
  v_t0      timestamptz := clock_timestamp();
  v_tope    interval;
  v_sigue   text[] := '{}';
  v_hechos  text[] := '{}';
  v_sql_gl  text;
  v_err_gp  text;
  v_nl      text;
begin
  perform set_config('c4.comparar_documento', '', true);
  -- El tope: 3 s desde la API (authenticated o anon: lo que conta.js
  -- llama), sin tope desde el SQL Editor; c4.control_tope lo cambia
  -- (milisegundos, o un intervalo; 0 = sin tope): las pruebas y
  -- c4-volumen.sh lo fijan, la API no puede (PostgREST no deja poner un
  -- ajuste a quien llama). ¿Por qué 3 y no 7? Pasado el tope todavía
  -- termina la vista que estaba corriendo (y el estado de resultados si
  -- el balance ya se controló), y después los cuadres y las protecciones:
  -- con un año de libro, en el banco, hasta 0,3 s más (unos 3 s en
  -- producción). 3 + 3 + medio segundo de red caben en los 8 s.
  v_x := nullif(btrim(current_setting('c4.control_tope', true)), '');
  begin
    v_tope := case when v_x is null then case when current_user in ('authenticated', 'anon') then interval '3 s' end
                   when v_x ~ '^[0-9]{1,9}$' then nullif(v_x::bigint, 0) * interval '1 millisecond'
                   else nullif(v_x::interval, interval '0') end;
  exception when others then
    raise exception using errcode = '22023',
      message = format('c4.control_tope no se entiende («%s»): milisegundos (300) o un intervalo (''3 s''); 0 es sin tope.', v_x);
  end;
  v_x := null;
  -- (Solo es_dueno(): fn_desde_editor no es de la API, y Postgres pide
  -- permiso sobre cada función de la expresión aunque no la llegue a
  -- evaluar. Desde el SQL Editor el usuario no es authenticated.)
  if current_user in ('authenticated', 'anon') and not coalesce(es_dueno(), false) then
    raise exception using errcode = '42501', message = 'Los estados los ve solo Edgar (el dueño).';
  end if;
  if v_hoy then
    -- El corte del Panel, como v_cortes: del primero del mes a hoy.
    v_hasta := fn_fecha_miami(now());
    v_pid := 'hoy'; v_tipo := 'hoy'; v_desde := date_trunc('month', v_hasta::timestamp)::date;
    v_anio := extract(year from v_hasta)::int;
  else
    select * into v_pp from periodos pp where pp.periodo = p_periodo;
    if found then
      v_pid := v_pp.periodo; v_tipo := v_pp.tipo; v_desde := v_pp.desde; v_hasta := v_pp.hasta; v_anio := v_pp.anio;
    else
      -- (C-P23) o un trimestre: '2026-Q4', o 'trimestre' (el que va en
      -- curso hasta hoy). No son períodos del libro: sus fechas las da
      -- v_trimestres, de los meses que el libro tiene.
      select t.periodo, t.tipo, t.desde, t.corte, t.anio into v_pid, v_tipo, v_desde, v_hasta, v_anio
        from v_trimestres t where t.periodo = p_periodo;
      if not found then
        raise exception using errcode = '22023',
          message = format('No existe el período %s (un mes como ''2026-10'', la apertura, un año, un trimestre como '
                           '''2026-Q4'', ''trimestre'' —el que va en curso— o ''hoy'').', coalesce(p_periodo, '(nulo)'));
      end if;
      v_es_trim := true;
    end if;
  end if;

  -- 0. Lo que se pide. Lo que el control no conoce, una lista vacía, un
  -- nulo, o una vista por período con 'hoy': una fila en false cada una
  -- (no se pinta: nunca un silencio que la pantalla lea como «todo bien»).
  if p_vistas is not null and cardinality(p_vistas) = 0 then
    orden := 0; vista := '(ninguna)'; filas := null; esperadas := null; ok := false;
    detalle := 'p_vistas llegó vacía: no se controla nada, y así no se pinta. Pide las vistas de la pantalla, o nulo para todas.';
    return next;
  end if;
  for v_x in select distinct x.v from unnest(coalesce(p_vistas, '{}'::text[])) as x(v)
              where x.v is null or not (x.v = any (v_conoce)) loop
    orden := 0; vista := coalesce(v_x, '(nula)'); filas := null; esperadas := null; ok := false;
    detalle := format('La vista «%s» no la conoce el control (¿un error de dedo, o una vista de paso?): no se pinta. Las que '
                      'conoce: %s.', coalesce(v_x, 'nula'), array_to_string(v_conoce, ', '));
    return next;
  end loop;
  v_pedidas := case when p_vistas is null then case when v_hoy then v_corte when v_es_trim then v_trim else v_conoce end
                    else array(select distinct x.v from unnest(p_vistas) as x(v) where x.v = any (v_conoce)) end;
  if 'v_gasto_por_proveedor' = any (v_pedidas) and not 'v_gasto_lineas' = any (v_pedidas) then
    v_pedidas := v_pedidas || 'v_gasto_lineas'::text;
  end if;
  if v_hoy then
    for v_x in select x.v from unnest(v_pedidas) as x(v) where not (x.v = any (v_corte)) order by 1 loop
      orden := 0; vista := v_x; filas := null; esperadas := null; ok := false;
      detalle := format('La vista %s va por período (un mes o el año), no por corte: con ''hoy'' no se controla ni se pinta. '
                        'Pídela con el mes (fn_estados_control(%L)).', v_x, to_char(v_hasta, 'YYYY-MM'));
      return next;
    end loop;
    v_pedidas := array(select x.v from unnest(v_pedidas) as x(v) where x.v = any (v_corte));
  end if;
  if v_es_trim then
    for v_x in select x.v from unnest(v_pedidas) as x(v) where not (x.v = any (v_trim)) order by 1 loop
      orden := 0; vista := v_x; filas := null; esperadas := null; ok := false;
      detalle := format('La vista %s no va por trimestre: con %L solo se controlan y se pintan el estado de resultados y el '
                        'balance (v_resultados, v_balance_general). Pídela con un mes o con el año.', v_x, v_pid);
      return next;
    end loop;
    v_pedidas := array(select x.v from unnest(v_pedidas) as x(v) where x.v = any (v_trim));
  end if;

  -- 1. Lo que el libro dice que cada vista tiene que devolver, en UNA
  -- pasada por sus tablas (asiento_lineas, asientos, el mapeo, las
  -- balanzas de QuickBooks), sin pasar por las vistas. Solo lo de las
  -- vistas pedidas: cada cuenta va en un case, y Postgres no corre la
  -- subconsulta (ni los CTE que solo ella lee) de la rama que no toma.
  begin
    with p as (select v_pid as periodo, v_tipo as tipo, v_desde as desde, v_hasta as hasta, v_anio as anio,
                      make_date(v_anio, 1, 1) as ene,
                      case when v_tipo = 'anio' then make_date(v_anio - 1, 1, 1)
                           when v_es_trim then (v_desde - interval '3 months')::date
                           else (v_desde - interval '1 month')::date end as ad,
                      v_desde - 1 as ah,
                      case when v_tipo = 'anio' then v_anio - 1
                           when v_es_trim then extract(year from (v_desde - interval '3 months'))::int
                           else extract(year from (v_desde - interval '1 month'))::int end as aa,
                      v_tipo in ('mes', 'apertura', 'anio', 'trimestre') as con_post),
    m as materialized (select * from v_estados_mapeo),
    k as materialized (select (select pc.cuenta from puente_cuentas pc where pc.rol = 'cxc') as cxc,
                              (select pc.cuenta from puente_cuentas pc where pc.rol = 'retencion_cxc') as ret,
                              (select pc.cuenta from puente_cuentas pc where pc.rol = 'cxp') as cxp),
    ej as materialized (select e.anio, e.estado = 'cerrado' as cerrado from periodos e where e.tipo = 'anio'),
    apx as materialized (select pa.periodo, pa.anio, pa.hasta from periodos pa where pa.tipo = 'apertura' order by pa.desde limit 1),
    lb as materialized (select coalesce((select apx.hasta + 1 from apx), (select min(pm.desde) from periodos pm where pm.tipo = 'mes'))
                                 as libro_desde),
    -- (Las líneas del libro con su mapeo, una vez. El año de su ejercicio y
    -- el último día de su período efectivo salen de periodos por un join:
    -- antes, una subconsulta por línea —7.644 con un año de libro— que
    -- costaba 20 ms en cada control; y sin las columnas que aquí nadie lee,
    -- como la procedencia de cada asiento. Ronda 4 de c6.)
    l as materialized (
      select al.cuenta, al.monto, al.proyecto_id, al.cost_code, al.partida_tabla, al.partida_id, al.tercero_tipo,
             al.tercero_id, a.id as asiento_id, a.fecha_contable as fecha, a.periodo, a.tipo, a.anio,
             case when a.afecta_periodo is null then a.anio else coalesce(pa.anio, a.anio) end as ejercicio,
             pe.hasta as efectivo_hasta,
             m.estado, m.seccion, m.linea, m.efectivo, m.contra, c.regla_obra, m.caja
        from asiento_lineas al
        join asientos a on a.id = al.asiento_id
        join m on m.cuenta = al.cuenta
        join cuentas c on c.codigo = al.cuenta
        left join periodos pa on pa.periodo = a.afecta_periodo
        left join periodos pe on pe.periodo = case when a.tipo = 'ajuste_cpa' then a.afecta_periodo else a.periodo end
    ),
    lp as materialized (select l.* from l, p
                         where (p.tipo = 'anio' and l.anio = p.anio)
                            or (p.tipo not in ('anio', 'hoy', 'trimestre', 'trimestre_hoy') and l.periodo = p.periodo)),
    b as materialized (select l.* from l, p where l.fecha <= p.hasta),
    -- Lo del corte más los ajustes del CPA posteriores que lo corrigen
    -- (las columnas «ajustadas» del balance).
    bx as materialized (select l.*, l.fecha <= p.hasta as al_corte from l, p
                         where l.fecha <= p.hasta
                            or (p.con_post and l.tipo = 'ajuste_cpa'
                                and case when p.tipo = 'anio' then l.ejercicio <= p.anio else l.efectivo_hasta <= p.hasta end)),
    -- el balance general: cuentas, componentes (resultados por ejercicio,
    -- plegado, resultado de la apertura, reclasificaciones), renglones,
    -- secciones y totales
    bgc as (select distinct bx.seccion, bx.linea, bx.cuenta::text as clave from bx where bx.estado = 'balance'
            union
            select distinct 'capital', case when bx.ejercicio = p.anio then 'resultado_ejercicio'
                                            when coalesce(ej.cerrado, false) then 'utilidades_retenidas'
                                            else 'ejercicios_por_cerrar' end,
                            case when bx.ejercicio = p.anio then 'c:resultado' when coalesce(ej.cerrado, false) then 'c:arrastre'
                                 else 'c:por_cerrar' end
              from bx left join ej on ej.anio = bx.ejercicio, p
             where bx.estado = 'resultados'
            union
            select 'capital', z.linea, 'c:plegado_3200'
              from (values ('utilidades_retenidas'), ('distribuciones')) z(linea)
             where coalesce((select c.valor from estados_config c where c.clave = 'plegar_3200'), 'no') = 'si'
               and exists (select 1 from bx join ej on ej.anio = bx.ejercicio and ej.cerrado
                            where bx.al_corte and bx.estado = 'balance' and bx.linea = 'distribuciones')
            union
            -- el resultado de antes de la apertura, tal como lo posteó
            -- fn_apertura (la línea de 3900 de su último asiento, vivo): en
            -- su año, al resultado del ejercicio; después, mientras ese año
            -- no se cierre, a «ejercicios anteriores por cerrar»
            select 'capital', z.linea, 'c:resultado_apertura'
              from p, apx
              cross join lateral (values ('utilidades_retenidas'),
                                         (case when apx.anio = p.anio then 'resultado_ejercicio'
                                               else 'ejercicios_por_cerrar' end)) z(linea)
             where p.hasta >= apx.hasta
               and (apx.anio = p.anio
                    or (apx.anio < p.anio and not coalesce((select e2.cerrado from ej e2 where e2.anio = apx.anio), false)))
               and exists (select 1
                             from (select a.id, a.procedencia,
                                          not exists (select 1 from asientos x where x.reversa_a = a.id and x.camino = 'reverso') as vivo
                                     from asientos a
                                    where a.tipo = 'apertura' and a.origen_tabla = 'apertura_balanza_qb'
                                      and coalesce(a.procedencia->>'funcion', '') = 'fn_apertura'
                                      and a.camino not in ('reverso', 'reverso_automatico')
                                    order by a.cadena_pos desc limit 1) a
                             join asiento_lineas al on al.asiento_id = a.id
                            where a.vivo and al.monto <> 0
                              and case when a.procedencia->'resultado_qb' ? 'orden'
                                       then al.orden = (a.procedencia->'resultado_qb'->>'orden')::int
                                       else al.cuenta = '3900' and al.memo like 'Resultado de enero a septiembre%' end)
            union
            -- las reclasificaciones: salen de cada renglón que tiene un saldo
            -- contrario y entran en el suyo
            select distinct y.seccion, y.linea, 'r:' || y.comp
              from (select 'reclasif_anticipos' as comp, bx.seccion, bx.linea
                      from bx, k where bx.al_corte and bx.cuenta in (k.cxc, k.ret)
                     group by bx.seccion, bx.linea, bx.cuenta, bx.partida_tabla, bx.partida_id,
                              case when bx.partida_tabla is null then bx.proyecto_id end
                    having sum(bx.monto) < 0
                    union all
                    select 'reclasif_a_favor', bx.seccion, bx.linea
                      from bx, k where bx.al_corte and bx.estado = 'balance'
                                   and (bx.cuenta = k.cxp or bx.linea in ('retencion_por_pagar', 'tarjetas'))
                     group by bx.seccion, bx.linea, bx.cuenta,
                              case when bx.linea <> 'tarjetas' then bx.tercero_tipo end,
                              case when bx.linea <> 'tarjetas' then bx.tercero_id end
                    having sum(bx.monto) > 0
                    union all
                    select 'reclasif_sobregiro', bx.seccion, bx.linea
                      from bx where bx.al_corte and bx.efectivo and not bx.caja
                     group by bx.seccion, bx.linea, bx.cuenta
                    having sum(bx.monto) < 0
                    union all
                    select 'reclasif_caja', bx.seccion, bx.linea
                      from bx where bx.al_corte and bx.caja
                     group by bx.seccion, bx.linea, bx.cuenta
                    having sum(bx.monto) < 0
                    union all
                    select 'reclasif_pasivo_deudor', bx.seccion, bx.linea
                      from bx, k where bx.al_corte and bx.estado = 'balance' and bx.seccion in ('pasivo_circulante', 'pasivo_largo_plazo')
                                   and not bx.contra and not (bx.cuenta = k.cxp or bx.linea in ('retencion_por_pagar', 'tarjetas'))
                     group by bx.seccion, bx.linea, bx.cuenta
                    having sum(bx.monto) > 0
                    union all
                    select 'reclasif_activo_acreedor', bx.seccion, bx.linea
                      from bx, k where bx.al_corte and bx.estado = 'balance'
                                   and bx.seccion in ('activo_circulante', 'activo_fijo', 'otros_activos')
                                   and not bx.contra and not bx.efectivo and bx.cuenta not in (k.cxc, k.ret)
                     group by bx.seccion, bx.linea, bx.cuenta
                    having sum(bx.monto) < 0) y
            union
            -- (y dónde entran: el renglón de destino de cada una)
            select distinct y.s, y.l, 'd:' || y.comp
              from (select 'reclasif_pasivo_deudor' as comp,
                           case when bx.linea = 'prestamo_accionista' then 'otros_activos' else 'activo_circulante' end as s,
                           case when bx.linea = 'prestamo_accionista' then 'accionista_por_cobrar'
                                when bx.linea in ('nomina_por_pagar', 'impuestos_por_pagar') then 'impuestos_a_favor'
                                else 'otros_saldos_deudores' end as l
                      from bx, k where bx.al_corte and bx.estado = 'balance' and bx.seccion in ('pasivo_circulante', 'pasivo_largo_plazo')
                                   and not bx.contra and not (bx.cuenta = k.cxp or bx.linea in ('retencion_por_pagar', 'tarjetas'))
                     group by bx.linea, bx.cuenta
                    having sum(bx.monto) > 0
                    union all
                    select 'reclasif_activo_acreedor',
                           case when bx.linea = 'accionista_por_cobrar' then 'pasivo_largo_plazo' else 'pasivo_circulante' end,
                           case when bx.linea = 'accionista_por_cobrar' then 'prestamo_accionista' else 'otros_pasivos' end
                      from bx, k where bx.al_corte and bx.estado = 'balance'
                                   and bx.seccion in ('activo_circulante', 'activo_fijo', 'otros_activos')
                                   and not bx.contra and not bx.efectivo and bx.cuenta not in (k.cxc, k.ret)
                     group by bx.linea, bx.cuenta
                    having sum(bx.monto) < 0) y
            union
            select distinct z.s, z.l, 'd:' || y.comp
              from (select 'reclasif_anticipos' as comp from bx, k where bx.al_corte and bx.cuenta in (k.cxc, k.ret)
                     group by bx.cuenta, bx.partida_tabla, bx.partida_id, case when bx.partida_tabla is null then bx.proyecto_id end
                    having sum(bx.monto) < 0
                    union all
                    select 'reclasif_a_favor' from bx, k where bx.al_corte and bx.estado = 'balance'
                                   and (bx.cuenta = k.cxp or bx.linea in ('retencion_por_pagar', 'tarjetas'))
                     group by bx.cuenta, case when bx.linea <> 'tarjetas' then bx.tercero_tipo end,
                              case when bx.linea <> 'tarjetas' then bx.tercero_id end
                    having sum(bx.monto) > 0
                    union all
                    select 'reclasif_sobregiro' from bx where bx.al_corte and bx.efectivo and not bx.caja
                     group by bx.cuenta having sum(bx.monto) < 0
                    union all
                    select 'reclasif_caja' from bx where bx.al_corte and bx.caja
                     group by bx.cuenta having sum(bx.monto) < 0) y
              join (values ('reclasif_anticipos', 'pasivo_circulante', 'anticipos_clientes'),
                           ('reclasif_a_favor', 'activo_circulante', 'saldos_a_favor'),
                           ('reclasif_sobregiro', 'pasivo_circulante', 'sobregiro_bancario'),
                           ('reclasif_caja', 'pasivo_circulante', 'caja_en_rojo')) as z(c, s, l) on z.c = y.comp),
    -- el estado de resultados
    rc as (select distinct l.seccion, l.linea, l.cuenta
             from l, p
            where l.estado = 'resultados'
              and ((l.ejercicio = p.anio and l.fecha between p.ene and p.hasta)
                   or (l.ejercicio = p.aa and l.fecha between p.ad and p.ah)
                   or (l.ejercicio = p.anio and l.fecha > p.hasta and l.tipo = 'ajuste_cpa'
                       and (p.tipo = 'anio' or l.efectivo_hasta <= p.hasta)))),
    -- el flujo: sus renglones fijos (una sección sin renglones propios es
    -- su propio renglón), si el período tiene algo
    fr as (select el.estado, el.seccion
             from estados_lineas el
            where el.estado in ('flujo_directo', 'flujo_indirecto') and el.seccion <> 'totales'
              and (el.linea <> el.seccion
                   or not exists (select 1 from estados_lineas o
                                   where o.estado = el.estado and o.seccion = el.seccion and o.linea <> o.seccion))),
    fh as (select exists (select 1 from l, p where l.fecha between p.desde and p.hasta and not l.efectivo)
                  or exists (select 1 from l, p where l.fecha between p.desde and p.hasta and l.efectivo)
                  or exists (select 1 from l, p where l.efectivo and l.fecha < p.desde
                              group by l.cuenta having sum(l.monto) <> 0) as hay),
    -- el dinero que se movió, asiento por asiento
    em as (select 1 from lp where lp.efectivo group by lp.asiento_id having sum(lp.monto) <> 0),
    -- cobrar y pagar
    cx as (select 1 from b, k where b.cuenta in (k.cxc, k.ret)
            group by b.partida_tabla, b.partida_id, case when b.partida_tabla is null then b.proyecto_id end
           having coalesce(sum(b.monto) filter (where b.cuenta = k.cxc), 0) <> 0
               or coalesce(sum(b.monto) filter (where b.cuenta = k.ret), 0) <> 0),
    -- (pagar: lo pagado sin partida salda los papeles de su proveedor, que
    -- van en su fila; la misma regla que v_cxp_antiguedad, desde las tablas)
    px0 as materialized (
      select b.fecha, b.monto, b.tercero_tipo, b.tercero_id, b.partida_tabla, b.partida_id, b.cuenta = k.cxp as es_cxp,
             concat_ws('|', coalesce(b.partida_tabla, '-'), coalesce(b.partida_id, '-'),
                       case when b.partida_tabla is null then coalesce(b.tercero_id, '-') else '-' end) as gk
        from b, k
       where b.cuenta = k.cxp or (b.estado = 'balance' and b.linea = 'retencion_por_pagar')),
    pxg as (select px0.gk, min(px0.partida_tabla) as pt, min(px0.partida_id) as pid,
                   min(case when px0.partida_tabla is null then px0.tercero_id end) as tsp,
                   min(px0.tercero_id) filter (where px0.tercero_tipo = 'proveedor') as ter,
                   coalesce(-sum(px0.monto) filter (where px0.es_cxp), 0) as pp, min(px0.fecha) as primera
              from px0 group by px0.gk),
    pxp as (select pxg.gk, pxg.ter, pxg.pp, pxg.pt, pxg.pid,
                   coalesce(case when pxg.pt = 'recibos' then rcb.fecha when pxg.pt = 'trabajos_externos' then te.fecha end,
                            pxg.primera) as fp
              from pxg
              left join recibos rcb
                     on pxg.pt = 'recibos'
                    and rcb.id = (case when pxg.pt = 'recibos' and pxg.pid ~ '^-?[0-9]{1,18}$' then pxg.pid::bigint end)
              left join trabajos_externos te
                     on pxg.pt = 'trabajos_externos'
                    and te.id = (case when pxg.pt = 'trabajos_externos' and pxg.pid ~ '^-?[0-9]{1,18}$' then pxg.pid::bigint end)
             where pxg.pt is not null and pxg.ter is not null and pxg.pp <> 0),
    pxa as (select x.gk, x.ter
              from (select pxp.*, rp.r,
                           coalesce(sum(greatest(pxp.pp, 0)) over (partition by pxp.ter order by pxp.fp, pxp.pt, pxp.pid
                                                                   rows between unbounded preceding and 1 preceding), 0) as antes
                      from pxp
                      join (select q.ter, -(coalesce((select s.pp from pxg s where s.pt is null and s.tsp = q.ter), 0)
                                            + coalesce(sum(q.pp) filter (where q.pp < 0), 0)) as r
                              from pxp q group by q.ter) rp on rp.ter = pxp.ter) x
             where x.pp < 0 or (x.r > 0 and x.antes < x.r)),
    px as (select 1 from px0 left join pxa on pxa.gk = px0.gk
            group by case when pxa.gk is not null then '-|-|' || pxa.ter else px0.gk end
           having coalesce(sum(px0.monto) filter (where px0.es_cxp), 0) <> 0
               or coalesce(sum(px0.monto) filter (where not px0.es_cxp), 0) <> 0),
    -- el gasto
    gc as (select distinct l.cuenta from l, p
            where l.estado = 'resultados' and l.seccion in ('costo', 'gastos', 'otros_gastos')
              and l.ejercicio = p.anio and l.fecha between p.ene and p.hasta),
    -- por obra
    co as (select b.proyecto_id, b.cuenta from b
            where b.estado = 'resultados'
              and (b.regla_obra <> 'prohibida' or b.proyecto_id is not null or b.seccion in ('ingresos', 'costo'))
            group by b.proyecto_id, b.cuenta),
    -- (las cuentas del control, que salen del mayor: las de ingresos y costo
    -- con algo en el año, y las del auxiliar)
    coc as (select distinct x.cuenta
              from (select co.cuenta from co
                    union
                    select b.cuenta from b, p where b.estado = 'resultados' and b.seccion in ('ingresos', 'costo')
                                                and b.ejercicio = p.anio) x),
    -- QuickBooks, desde las tablas: la balanza que vale en el período (la
    -- de comparacion_qb de tipo 'balanza' cargada más tarde y no retirada;
    -- si no hay, en la apertura, la que posteó la apertura viva), con su
    -- cuenta y su obra; y el complemento por obra ('por_obra'), si lo hay.
    qd as (select q.documento, q.al from comparacion_qb q
            where q.periodo = v_pid and q.tipo = 'balanza' and q.retirada_el is null
            order by q.cargado_el desc, q.documento desc limit 1),
    qdo as (select q.documento, q.al from comparacion_qb q
             where q.periodo = v_pid and q.tipo = 'por_obra' and q.retirada_el is null
             order by q.cargado_el desc, q.documento desc limit 1),
    -- la balanza de la apertura: la del último asiento de fn_apertura,
    -- vivo o reversado (si se reversó, la comparación dice que el libro ya
    -- no la tiene); si nunca posteó, la cargada más tarde
    qa0 as materialized (
      select coalesce((select a.documento_ruta from asientos a
                        where a.tipo = 'apertura' and a.origen_tabla = 'apertura_balanza_qb'
                          and coalesce(a.procedencia->>'funcion', '') = 'fn_apertura'
                          and a.camino not in ('reverso', 'reverso_automatico')
                        order by a.cadena_pos desc limit 1),
                      (select b.documento from apertura_balanza_qb b order by b.cargado_el desc, b.documento desc limit 1))
               as documento_ruta,
             (select pa.periodo from periodos pa where pa.tipo = 'apertura' order by pa.desde limit 1) as periodo),
    qa as (select qa0.documento_ruta, qa0.periodo from qa0 where qa0.periodo = v_pid and qa0.documento_ruta is not null),
    qal as (select coalesce((select qd.al from qd), v_hasta) as al),
    qt as materialized (
      select x.cuenta_qb, x.clave, x.saldo, x.con_posteriores, mc.cuenta, c.tipo as cuenta_tipo,
             coalesce(x.proyecto_id, mt.proyecto_id, f.proyecto_id) as proyecto_id
        from (select q.cuenta_qb, q.clave, q.saldo, q.con_posteriores, q.cliente_clave, q.proyecto_id, null::bigint as factura_id
                from comparacion_qb q join qd on qd.documento = q.documento
               where q.periodo = v_pid
              union all
              select qb.cuenta_qb, qb.clave, coalesce(qb.debe, 0) - coalesce(qb.haber, 0), false, qb.cliente_clave, qb.proyecto_id,
                     qb.factura_id
                from apertura_balanza_qb qb join qa on qa.documento_ruta = qb.documento
               where not exists (select 1 from qd) and qb.control is null) x
        left join apertura_mapeo_qb mc on mc.tipo = 'cuenta' and mc.clave = x.clave
        left join apertura_mapeo_qb mt on mt.tipo = 'trabajo' and mt.clave = x.cliente_clave
        left join facturas f on f.id = x.factura_id
        left join cuentas c on c.codigo = mc.cuenta
    ),
    -- (en la apertura, sus ajustes posteriores siempre: ver v_comparacion)
    qp as (select coalesce(bool_or(qt.con_posteriores), false) or v_tipo = 'apertura' as con from qt),
    -- el complemento por obra: sus filas, con su cuenta y su obra; si no
    -- hay, v_comparacion_obra usa las de la balanza (qt)
    qto as materialized (
      select x.cuenta_qb, x.saldo, x.con_posteriores, mc.cuenta, c.tipo as cuenta_tipo,
             coalesce(x.proyecto_id, mt.proyecto_id) as proyecto_id
        from comparacion_qb x
        join qdo on qdo.documento = x.documento
        left join apertura_mapeo_qb mc on mc.tipo = 'cuenta' and mc.clave = x.clave
        left join apertura_mapeo_qb mt on mt.tipo = 'trabajo' and mt.clave = x.cliente_clave
        left join cuentas c on c.codigo = mc.cuenta
       where x.periodo = v_pid
      union all
      select qt.cuenta_qb, qt.saldo, qt.con_posteriores, qt.cuenta, qt.cuenta_tipo, qt.proyecto_id
        from qt
       where not exists (select 1 from qdo)),
    qpo as (select coalesce(bool_or(qto.con_posteriores), false) or v_tipo = 'apertura' as con from qto),
    qalo as (select coalesce((select qdo.al from qdo), (select qd.al from qd), v_hasta) as al),
    -- lo que la apertura POSTEÓ como resultado (la línea de 3900 de su último
    -- asiento de fn_apertura, vivo o reversado): lo que se le resta a 3900
    qr as (select al.monto as q
             from apx, p
             cross join lateral (select a.id, a.procedencia from asientos a
                                  where a.tipo = 'apertura' and a.origen_tabla = 'apertura_balanza_qb'
                                    and coalesce(a.procedencia->>'funcion', '') = 'fn_apertura'
                                    and a.camino not in ('reverso', 'reverso_automatico')
                                  order by a.cadena_pos desc limit 1) a
             join asiento_lineas al on al.asiento_id = a.id
            where p.anio = apx.anio and p.hasta > apx.hasta and p.periodo <> apx.periodo
              and case when a.procedencia->'resultado_qb' ? 'orden'
                       then al.orden = (a.procedencia->'resultado_qb'->>'orden')::int
                       else al.cuenta = '3900' and al.memo like 'Resultado de enero a septiembre%' end),
    -- lo que la balanza de apertura traía en cada cuenta de resultados
    -- (enero a septiembre), para los períodos de su año posteriores a ella
    qj as (select mq.cuenta, qb.proyecto_id as p1, mt.proyecto_id as p2, f.proyecto_id as p3,
                  coalesce(qb.debe, 0) - coalesce(qb.haber, 0) as saldo
             from apx, p, qa0
             join apertura_balanza_qb qb on qb.documento = qa0.documento_ruta and qb.control is null
             join apertura_mapeo_qb mq on mq.tipo = 'cuenta' and mq.clave = qb.clave
             join cuentas cq on cq.codigo = mq.cuenta
             left join apertura_mapeo_qb mt on mt.tipo = 'trabajo' and mt.clave = qb.cliente_clave
             left join facturas f on f.id = qb.factura_id
            where qa0.periodo = apx.periodo
              and cq.tipo not in ('activo', 'pasivo', 'capital')
              and p.anio = apx.anio and p.hasta > apx.hasta and p.periodo <> apx.periodo),
    -- v_comparacion: una fila por cuenta con algo (libro, QuickBooks,
    -- arrastre, posteriores o anotaciones), y una por nombre sin mapeo
    vc_q as (select case when p.tipo = 'apertura' and qt.cuenta_tipo not in ('activo', 'pasivo', 'capital') then '3900'
                         else qt.cuenta end as cuenta, sum(qt.saldo) as qb
               from qt, p where qt.cuenta is not null group by 1),
    vc_l as (select l.cuenta, coalesce(sum(l.monto) filter (where l.fecha <= qal.al), 0) as libro,
                    coalesce(sum(l.monto) filter (where l.fecha > p.hasta), 0) as post
               from l, p, qp, qal
              where (l.estado = 'balance' or l.ejercicio = p.anio)
                and (l.fecha <= qal.al
                     or (qp.con and l.tipo = 'ajuste_cpa' and l.fecha > p.hasta
                         and case when p.tipo = 'anio' then l.ejercicio <= p.anio else l.efectivo_hasta <= p.hasta end))
                and exists (select 1 from qt)
              group by l.cuenta),
    vc_j as (select qj.cuenta, sum(qj.saldo) as saldo from qj group by qj.cuenta),
    vc_d as (select d.cuenta, count(*) as n from diferencias d where d.periodo = v_pid and d.retirada_el is null group by d.cuenta),
    vc as (select x.cuenta
             from (select vc_q.cuenta from vc_q union select vc_l.cuenta from vc_l
                   union select vc_j.cuenta from vc_j union select vc_d.cuenta from vc_d) x
             left join vc_q on vc_q.cuenta = x.cuenta
             left join vc_l on vc_l.cuenta = x.cuenta
             left join vc_j on vc_j.cuenta = x.cuenta
             left join vc_d on vc_d.cuenta = x.cuenta
            where coalesce(vc_l.libro, 0) <> 0 or coalesce(vc_q.qb, 0) <> 0 or coalesce(vc_l.post, 0) <> 0
               or coalesce(vc_d.n, 0) > 0
               or coalesce(vc_j.saldo, 0) - case when x.cuenta = '3900' then coalesce((select sum(qr.q) from qr), 0)
                                                 else 0 end <> 0),
    vs as (select 1 from qt where qt.cuenta is null group by qt.cuenta_qb, qt.clave having sum(qt.saldo) <> 0),
    -- v_comparacion_obra: por obra, solo en las cuentas que QuickBooks trae
    -- por obra en el período
    vo_q as (select qto.cuenta, qto.proyecto_id, sum(qto.saldo) as qb from qto, p
              where qto.cuenta is not null and qto.proyecto_id is not null
                and (p.tipo <> 'apertura' or qto.cuenta_tipo in ('activo', 'pasivo', 'capital'))
              group by qto.cuenta, qto.proyecto_id),
    vo_l as (select l.cuenta, l.proyecto_id, coalesce(sum(l.monto) filter (where l.fecha <= qalo.al), 0) as libro,
                    coalesce(sum(l.monto) filter (where l.fecha > p.hasta), 0) as post
               from l, p, qpo, qalo
              where (l.estado = 'balance' or l.ejercicio = p.anio)
                and (l.fecha <= qalo.al
                     or (qpo.con and l.tipo = 'ajuste_cpa' and l.fecha > p.hasta
                         and case when p.tipo = 'anio' then l.ejercicio <= p.anio else l.efectivo_hasta <= p.hasta end))
                and l.cuenta in (select vo_q.cuenta from vo_q) and l.proyecto_id is not null
              group by l.cuenta, l.proyecto_id),
    vo_j as (select qj.cuenta, coalesce(qj.p1, qj.p2, qj.p3) as proyecto_id, sum(qj.saldo) as saldo from qj
              where coalesce(qj.p1, qj.p2, qj.p3) is not null and qj.cuenta in (select vo_q.cuenta from vo_q)
              group by 1, 2),
    vo_d as (select d.cuenta, d.proyecto_id, sum(d.monto) as monto from diferencias d
              where d.periodo = v_pid and d.retirada_el is null and d.proyecto_id is not null
                and d.cuenta in (select vo_q.cuenta from vo_q)
              group by d.cuenta, d.proyecto_id),
    vo as (select x.cuenta, x.proyecto_id
             from (select vo_q.cuenta, vo_q.proyecto_id from vo_q union select vo_l.cuenta, vo_l.proyecto_id from vo_l
                   union select vo_j.cuenta, vo_j.proyecto_id from vo_j union select vo_d.cuenta, vo_d.proyecto_id from vo_d) x
             left join vo_q on vo_q.cuenta = x.cuenta and vo_q.proyecto_id = x.proyecto_id
             left join vo_l on vo_l.cuenta = x.cuenta and vo_l.proyecto_id = x.proyecto_id
             left join vo_j on vo_j.cuenta = x.cuenta and vo_j.proyecto_id = x.proyecto_id
             left join vo_d on vo_d.cuenta = x.cuenta and vo_d.proyecto_id = x.proyecto_id
            where coalesce(vo_l.libro, 0) <> 0 or coalesce(vo_q.qb, 0) <> 0 or coalesce(vo_d.monto, 0) <> 0
               or coalesce(vo_j.saldo, 0) <> 0 or coalesce(vo_l.post, 0) <> 0)
    select jsonb_build_object(
      'v_estados_mapeo', case when 'v_estados_mapeo' = any (v_pedidas) then
                         (select count(*) from cuentas) end,
      'v_cortes', case when 'v_cortes' = any (v_pedidas) then
                  1 end,
      'v_libro', case when 'v_libro' = any (v_pedidas) then
                 (select count(*) from lp) end,
      'v_mayor', case when 'v_mayor' = any (v_pedidas) then
                 (select count(*) from lp) end,
      'v_asiento_papel', case when 'v_asiento_papel' = any (v_pedidas) then
                         (select count(distinct lp.asiento_id) from lp) end,
      'v_balanza', case when 'v_balanza' = any (v_pedidas) then
                   (select count(distinct b.cuenta) from b, p where b.estado = 'balance' or b.ejercicio = p.anio)
                     + (select count(distinct coalesce(ej.cerrado, false)) from b left join ej on ej.anio = b.ejercicio, p
                         where b.estado = 'resultados' and b.ejercicio <> p.anio)
                     + (select case when exists (select 1 from b) then 1 else 0 end) end,
      'v_balanza_obra', case when 'v_balanza_obra' = any (v_pedidas) then
                        (select count(*) from (select distinct b.cuenta, b.proyecto_id, b.cost_code from b, p
                                                  where b.estado = 'balance' or b.ejercicio = p.anio) x)
                          + (select count(distinct coalesce(ej.cerrado, false)) from b left join ej on ej.anio = b.ejercicio, p
                              where b.estado = 'resultados' and b.ejercicio <> p.anio)
                          + (select case when exists (select 1 from b) then 1 else 0 end) end,
      -- (cuentas y componentes + sus renglones + sus secciones + 5 totales)
      'v_balance_general', case when 'v_balance_general' = any (v_pedidas) then
                           (select count(*) from bgc) + (select count(distinct (bgc.seccion, bgc.linea)) from bgc)
                             + (select count(distinct bgc.seccion) from bgc)
                             + (select case when exists (select 1 from bgc) then 5 else 0 end) end,
      'v_resultados', case when 'v_resultados' = any (v_pedidas) then
                      (select count(*) from rc) + (select count(distinct (rc.seccion, rc.linea)) from rc where rc.linea <> rc.seccion)
                        + (select count(distinct rc.seccion) from rc) + (select case when exists (select 1 from rc) then 3 else 0 end) end,
      -- (las piezas base: una por línea que no es dinero)
      'v_flujo_lineas', case when 'v_flujo_lineas' = any (v_pedidas) then
                        (select count(*) from lp where not lp.efectivo) end,
      -- (por método: sus renglones, sus secciones, 3 totales y un control
      -- por sección que suma más el general)
      'v_flujo_caja', case when 'v_flujo_caja' = any (v_pedidas) then
                      (select case when fh.hay
                                   then (select count(*) from fr) + (select count(distinct (fr.estado, fr.seccion)) from fr)
                                        + 2 * 3
                                        + (select count(distinct (fr.estado, fr.seccion)) from fr where fr.seccion <> 'sin_dinero')
                                        + 2
                                   else 0 end from fh) end,
      'v_efectivo_movimientos', case when 'v_efectivo_movimientos' = any (v_pedidas) then
                                (select count(*) from em) end,
      'v_flujo_real_por_mes', case when 'v_flujo_real_por_mes' = any (v_pedidas) then
                              (select case when p.tipo = 'mes'
                                              and p.desde <= greatest(fn_fecha_miami(now()),
                                                                      (select max(a.fecha_contable) from asientos a))
                                              and (exists (select 1 from l where l.efectivo and l.fecha between p.desde and p.hasta)
                                                   or exists (select 1 from l where l.efectivo and l.fecha < p.desde
                                                               group by l.cuenta having sum(l.monto) <> 0))
                                             then 1 else 0 end from p) end,
      'v_saldos_dinero', case when 'v_saldos_dinero' = any (v_pedidas) then
                         (select count(*) from m join cuentas c on c.codigo = m.cuenta
                             where c.imputable and (m.efectivo or (m.estado = 'balance' and m.linea in ('tarjetas', 'linea_credito')))
                               and (c.activa or exists (select 1 from b where b.cuenta = m.cuenta))) end,
      'v_cxc_antiguedad', case when 'v_cxc_antiguedad' = any (v_pedidas) then
                          (select count(*) from cx) + (select case when exists (select 1 from b, k where b.cuenta in (k.cxc, k.ret))
                                                                     then 1 else 0 end) end,
      'v_cxp_antiguedad', case when 'v_cxp_antiguedad' = any (v_pedidas) then
                          (select count(*) from px)
                            + (select case when exists (select 1 from b, k
                                                         where b.cuenta = k.cxp or (b.estado = 'balance' and b.linea = 'retencion_por_pagar'))
                                           then 1 else 0 end) end,
      'v_gasto_lineas', case when 'v_gasto_lineas' = any (v_pedidas) then
                        (select count(*) from lp where lp.estado = 'resultados' and lp.seccion in ('costo', 'gastos', 'otros_gastos')) end,
      'v_gasto_por_categoria', case when 'v_gasto_por_categoria' = any (v_pedidas) then
                               (select count(*) from gc) + (select case when exists (select 1 from gc) then 1 else 0 end) end,
      -- (v_gasto_por_proveedor: el proveedor de cada línea lo resuelve
      -- v_gasto_lineas, que se controla con ella; sus proveedores los cuenta
      -- la MISMA lectura de v_gasto_lineas que la controla, en 2: antes se
      -- leía aquí aparte, del primero del año al corte, 80 o 90 ms más en
      -- cada control del Panel. Ronda 4 de c6.)
      -- (obra y cuenta + 4 renglones por obra + un control por cuenta —las
      -- del auxiliar y las de ingresos y costo del mayor— + 2 por sección)
      'v_costo_por_obra', case when 'v_costo_por_obra' = any (v_pedidas) then
                          (select count(*) from co) + 4 * (select count(distinct coalesce(co.proyecto_id, '')) from co)
                            + (select count(*) from coc)
                            + (select case when exists (select 1 from co) then 2 else 0 end) end,
      -- (el efectivo del balance al corte: el renglón «efectivo», con las
      -- cuentas en rojo fuera, como las pasa v_balance_general al sobregiro)
      'efectivo_balance', case when not v_hoy and ('v_flujo_caja' = any (v_pedidas) or 'v_flujo_real_por_mes' = any (v_pedidas)) then
                          (select coalesce(sum(case when x.s < 0 and not x.contra then 0 else x.s end), 0)
                             from (select b.cuenta, bool_or(b.contra) as contra, sum(b.monto) as s
                                     from b where b.estado = 'balance' and b.linea = 'efectivo'
                                    group by b.cuenta) x) end,
      'v_obras_dinero', case when 'v_obras_dinero' = any (v_pedidas) then
                        (select count(distinct b.proyecto_id) from b where b.proyecto_id is not null) end,
      'v_qb_balanzas', case when 'v_qb_balanzas' = any (v_pedidas) then
                       (select count(*) from qt)
                         + (select count(*) from comparacion_qb x join qdo on qdo.documento = x.documento where x.periodo = v_pid) end,
      -- (solo si el período tiene balanza de QuickBooks: sin ella, la vista
      -- no da filas)
      'v_comparacion', case when 'v_comparacion' = any (v_pedidas) then
                       (select case when exists (select 1 from qt) then (select count(*) from vc) + (select count(*) from vs)
                                    else 0 end) end,
      'v_comparacion_resumen', case when 'v_comparacion_resumen' = any (v_pedidas) then
                               (select case when exists (select 1 from qt) then 1 else 0 end) end,
      'v_comparacion_obra', case when 'v_comparacion_obra' = any (v_pedidas) then
                            (select case when exists (select 1 from qto) then (select count(*) from vo) else 0 end) end)
      into v_esp;
  exception when others then
    v_esp := null;
    v_err_e := format('%s: %s', sqlstate, sqlerrm);
  end;

  -- 2. Cada vista, para el período: cuántas filas, y lo que cuadra en ella.
  v_en := case when v_tipo = 'anio' then format('anio = %s', v_anio) else format('periodo = %L', v_pid) end;
  -- (Con v_gasto_por_proveedor pedida, v_gasto_lineas se lee del primero
  -- del año al corte —donde caen también las del período— y la misma
  -- lectura cuenta sus filas del período y los proveedores que espera
  -- v_gasto_por_proveedor, en su tercera columna. Ronda 4 de c6.)
  v_sql_gl := format('select count(*) filter (where %s), null::boolean, '
                     || '(count(distinct proveedor_clave) filter (where ejercicio = %s) '
                     || '+ case when count(*) filter (where ejercicio = %s) > 0 then 1 else 0 end)::numeric, null::text '
                     || 'from public.v_gasto_lineas where fecha between %L::date and %L::date',
                     v_en, v_anio, v_anio, make_date(v_anio, 1, 1), v_hasta);
  v_nl := current_setting('enable_nestloop');
  for r in
    select * from (values
      (1,  'v_estados_mapeo', 'select count(*), not coalesce(bool_or(sin_fila), false), null::numeric, '
                              || 'string_agg(cuenta, '', '' order by cuenta) filter (where sin_fila) from public.v_estados_mapeo'),
      (2,  'v_cortes', 'select count(*), null::boolean, null::numeric, null::text from public.v_cortes where periodo = $1'),
      (3,  'v_libro', 'select count(*), null::boolean, null::numeric, null::text from public.v_libro where ' || v_en),
      (4,  'v_mayor', 'select count(*), null::boolean, null::numeric, null::text from public.v_mayor where ' || v_en),
      (5,  'v_asiento_papel', 'select count(*), null::boolean, null::numeric, null::text from public.v_asiento_papel where '
                              || case when v_tipo = 'anio' then format('extract(year from fecha) = %s', v_anio)
                                      else format('periodo = %L', v_pid) end),
      (10, 'v_balanza', $q$ select count(*), bool_and(cuadra) filter (where nivel = 'total'), null::numeric,
                               string_agg(format('saldo final %s, debe %s, haber %s', saldo_final, debe, haber), '; ')
                                 filter (where nivel = 'total')
                          from public.v_balanza where periodo = $1 $q$),
      (11, 'v_balanza_obra', 'select count(*), null::boolean, null::numeric, null::text from public.v_balanza_obra where periodo = $1'),
      -- (El resultado del libro: el de v_resultados es desde que empieza el
      -- libro; el de antes de la apertura, del balance, es de QuickBooks.)
      (12, 'v_balance_general', $q$ select count(*), bool_and(cuadra) filter (where nivel = 'total' and linea = 'cuadra'),
                                       coalesce(sum(cifra) filter (where nivel = 'componente' and componente = 'resultado'), 0),
                                       string_agg(format('activo − pasivo − capital = %s (ajustado %s)', cifra, cifra_ajustada), '; ')
                                         filter (where nivel = 'total' and linea = 'cuadra')
                                  from public.v_balance_general where periodo = $1 $q$),
      (13, 'v_resultados', $q$ select count(*), null::boolean,
                                  coalesce(sum(acumulado) filter (where nivel = 'total' and linea = 'utilidad_neta'), 0), null::text
                             from public.v_resultados where periodo = $1 $q$),
      (14, 'v_flujo_lineas', 'select count(*) filter (where pieza = ''linea''), null::boolean, null::numeric, null::text '
                             || 'from public.v_flujo_lineas where ' || v_en),
      (15, 'v_flujo_caja', $q$ select count(*), bool_and(cuadra) filter (where nivel = 'control'),
                                  max(importe) filter (where metodo = 'directo' and nivel = 'total' and linea = 'efectivo_final'),
                                  string_agg(format('%s %s: diferencia %s', metodo, linea, importe), '; ')
                                    filter (where nivel = 'control' and not cuadra)
                             from public.v_flujo_caja where periodo = $1 $q$),
      (16, 'v_efectivo_movimientos', 'select count(*), null::boolean, null::numeric, null::text from public.v_efectivo_movimientos where '
                                     || v_en),
      (17, 'v_flujo_real_por_mes', 'select count(*), null::boolean, max(efectivo_final), null::text from public.v_flujo_real_por_mes where periodo = $1'),
      (20, 'v_saldos_dinero', 'select count(*), null::boolean, null::numeric, null::text from public.v_saldos_dinero where periodo = $1'),
      (21, 'v_cxc_antiguedad', $q$ select count(*), bool_and(cuadra) filter (where nivel = 'total'), null::numeric,
                                      string_agg(format('antigüedad %s, mayor %s', total, mayor), '; ') filter (where nivel = 'total')
                                 from public.v_cxc_antiguedad where periodo = $1 $q$),
      (22, 'v_cxp_antiguedad', $q$ select count(*), bool_and(cuadra) filter (where nivel = 'total'), null::numeric,
                                      string_agg(format('antigüedad %s, mayor %s', total, mayor), '; ') filter (where nivel = 'total')
                                 from public.v_cxp_antiguedad where periodo = $1 $q$),
      (23, 'v_gasto_lineas', 'select count(*), null::boolean, null::numeric, null::text from public.v_gasto_lineas where ' || v_en),
      (24, 'v_gasto_por_categoria', 'select count(*), null::boolean, null::numeric, null::text from public.v_gasto_por_categoria where periodo = $1'),
      (25, 'v_gasto_por_proveedor', 'select count(*), null::boolean, null::numeric, null::text from public.v_gasto_por_proveedor where periodo = $1'),
      (26, 'v_costo_por_obra', $q$ select count(*), bool_and(cuadra) filter (where nivel = 'control'), null::numeric,
                                      string_agg(case when del_anio + sin_repartir <> mayor
                                                      then format('%s: repartido por obra %s + sin repartir %s ≠ mayor %s',
                                                                  coalesce(cuenta, seccion), del_anio, sin_repartir, mayor)
                                                      when cuenta is null
                                                      then format('%s: lo sin repartir incluye cuentas que exigen obra (sin '
                                                                  'explicar; ver sus filas)', seccion)
                                                      else format('%s: %s sin repartir por obra en una cuenta que exige obra (sin '
                                                                  'explicar: sus guardas no lo dejan entrar)', cuenta, sin_repartir)
                                                 end, '; ')
                                        filter (where nivel = 'control' and not cuadra)
                                 from public.v_costo_por_obra where periodo = $1 $q$),
      (27, 'v_obras_dinero', $q$ select count(*), bool_and(cuadra), null::numeric,
                                    string_agg(format('%s: apertura %s + facturado %s − cobrado %s + otros %s ≠ por cobrar %s + '
                                                      'retención %s', coalesce(obra, proyecto_id), por_cobrar_apertura, facturado,
                                                      cobrado, otros, por_cobrar, retencion), '; ') filter (where not cuadra)
                               from public.v_obras_dinero where periodo = $1 $q$),
      (30, 'v_qb_balanzas', 'select count(*), null::boolean, null::numeric, null::text from public.v_qb_balanzas where periodo = $1 and vigente'),
      (31, 'v_comparacion', $q$ select count(*), bool_and(ok), null::numeric,
                                   string_agg(format('%s: %s sin explicar', coalesce(cuenta, cuenta_qb), sin_explicar), '; ')
                                     filter (where not ok)
                              from public.v_comparacion where periodo = $1 $q$),
      (32, 'v_comparacion_resumen', 'select count(*), null::boolean, null::numeric, null::text from public.v_comparacion_resumen where periodo = $1'),
      (33, 'v_comparacion_obra', $q$ select count(*), bool_and(ok), null::numeric,
                                        string_agg(format('%s %s: %s sin explicar', cuenta, coalesce(obra, proyecto_id, 'sin obra'),
                                                          sin_explicar), '; ') filter (where not ok)
                                   from public.v_comparacion_obra where periodo = $1 $q$)
    ) as t(orden, vista, sql)
    where t.vista = any (v_pedidas)
    order by t.orden
  loop
    orden := r.orden;
    vista := r.vista;
    -- EL TOPE POR RELOJ: pasado el tope (y con al menos una vista ya
    -- controlada en esta llamada: así cada llamada avanza), lo que falta no
    -- se corre: sale con ok nulo y «Sigue…», y la pantalla no lo pinta
    -- hasta que otra llamada lo controle. El estado de resultados va
    -- siempre detrás del balance si se piden los dos (su cuadre los
    -- compara en la misma llamada).
    if cardinality(v_sigue) = 0 and v_tope is not null and cardinality(v_hechos) > 0
       and clock_timestamp() - v_t0 > v_tope
       and not (r.vista = 'v_resultados' and 'v_balance_general' = any (v_hechos)) then
      v_sigue := array(select x.v from unnest(v_pedidas) as x(v) where not (x.v = any (v_hechos)) order by x.v);
    end if;
    if cardinality(v_sigue) > 0 then
      filas := null;
      esperadas := (v_esp->>r.vista)::bigint;
      ok := null;
      detalle := format('Sigue: esta llamada ya llevaba %s ms (su tope por reloj es de %s ms: la API corta a los 8 s) y %s no se '
                        'controló todavía; no se pinta hasta que se controle. Pide otra vez las que faltan: '
                        'fn_estados_control(%L, array[%s]).',
                        round(extract(epoch from clock_timestamp() - v_t0) * 1000), round(extract(epoch from v_tope) * 1000),
                        r.vista, v_pid, (select string_agg(quote_literal(x.v), ', ') from unnest(v_sigue) as x(v)));
      return next;
      continue;
    end if;
    v_hechos := v_hechos || r.vista;
    v_err := null;
    v_n := null; v_cuadra := null; v_valor := null; v_det := null;
    begin
      -- (Las tres de gasto se leen sin «nested loop»: van por período con
      -- las fechas de su fila de periodos, que Postgres no conoce al
      -- planear, y creía leer diez líneas del libro donde hay miles: casaba
      -- cada cuenta del mapeo con todas ellas, de 40 a 50 ms de más en cada
      -- una. Solo mientras se cuentan; las mismas filas. Ronda 4 de c6.)
      if r.vista in ('v_gasto_lineas', 'v_gasto_por_categoria', 'v_gasto_por_proveedor') then
        perform set_config('enable_nestloop', 'off', true);
      end if;
      execute case when r.vista = 'v_gasto_lineas' and 'v_gasto_por_proveedor' = any (v_pedidas) then v_sql_gl else r.sql end
        using v_pid into v_n, v_cuadra, v_valor, v_det;
      perform set_config('enable_nestloop', v_nl, true);
    exception when others then
      v_err := format('%s: %s', sqlstate, sqlerrm);
    end;
    if r.vista = 'v_gasto_lineas' and 'v_gasto_por_proveedor' = any (v_pedidas) then
      v_esp := v_esp || jsonb_build_object('v_gasto_por_proveedor', v_valor);
      v_err_gp := v_err;
      v_valor := null;
    end if;
    filas := v_n;
    esperadas := (v_esp->>r.vista)::bigint;
    ok := v_err is null and v_err_e is null and filas is not distinct from esperadas
          and not (r.vista = 'v_gasto_por_proveedor' and v_err_gp is not null);
    detalle := case when v_err is not null then format('La vista %s falló: %s. No se pinta.', r.vista, v_err)
                    when v_err_e is not null then format('No se pudo calcular lo que el libro espera (%s): no se pinta.', v_err_e)
                    when r.vista = 'v_gasto_por_proveedor' and v_err_gp is not null
                      then format('No se pudo calcular lo que el libro espera (sus proveedores los cuenta v_gasto_lineas, que '
                                  'falló: %s): no se pinta.', v_err_gp)
                    when not ok then format('La vista %s devolvió %s filas y el libro dice %s: no se pinta.', r.vista, filas,
                                            esperadas) end;
    return next;
    -- Lo que cuadra, para después. Sin su fila de total (la vista no dio
    -- filas) un cuadre vale solo si el libro no esperaba nada.
    v_cuadra := coalesce(v_cuadra, coalesce(esperadas, 0) = 0 and v_err is null);
    if v_err is not null then
      v_cuadra := false;
      v_det := format('la vista %s falló', r.vista);
    end if;
    if r.vista = 'v_estados_mapeo' then
      v_cuad := v_cuad || jsonb_build_object('orden', 57, 'vista', 'cuadre: mapeo completo', 'ok', v_cuadra,
                                             'detalle', 'cuentas sin fila en estados_mapeo (select fn_estados_mapeo_derivar();): '
                                                        || coalesce(v_det, '(la vista no respondió)'));
    elsif r.vista = 'v_balanza' then
      v_cuad := v_cuad || jsonb_build_object('orden', 50, 'vista', 'cuadre: balanza en cero', 'ok', v_cuadra,
                                             'detalle', coalesce(v_det, 'la vista no dio su fila de total'));
    elsif r.vista = 'v_balance_general' then
      v_bal := case when v_err is null then v_valor end;
      v_cuad := v_cuad || jsonb_build_object('orden', 51, 'vista', 'cuadre: activo = pasivo + capital', 'ok', v_cuadra,
                                             'detalle', coalesce(v_det, 'la vista no dio su fila de cuadre'));
    elsif r.vista = 'v_resultados' then
      v_res := case when v_err is null then v_valor end;
    elsif r.vista = 'v_flujo_caja' then
      v_cuad := v_cuad || jsonb_build_object('orden', 52, 'vista', 'cuadre: flujo directo = indirecto = cambio del efectivo',
                                             'ok', v_cuadra, 'detalle', coalesce(v_det, 'la vista no dio sus filas de control'));
      v_ef_pd := true;
      v_ef_fl := case when v_err is null then coalesce(v_valor, case when coalesce(esperadas, 0) = 0 then 0 end) end;
    elsif r.vista = 'v_flujo_real_por_mes' then
      -- (Solo los meses: en la apertura y en el año, la vista no da filas.)
      if v_tipo = 'mes' then
        v_ef_pd := true;
        v_ef_re := case when v_err is null then coalesce(v_valor, case when coalesce(esperadas, 0) = 0 then 0 end) end;
      end if;
    elsif r.vista = 'v_cxc_antiguedad' then
      v_cuad := v_cuad || jsonb_build_object('orden', 53, 'vista', 'cuadre: antigüedad de cobrar = mayor', 'ok', v_cuadra,
                                             'detalle', coalesce(v_det, 'la vista no dio su fila de total'));
    elsif r.vista = 'v_cxp_antiguedad' then
      v_cuad := v_cuad || jsonb_build_object('orden', 54, 'vista', 'cuadre: antigüedad de pagar = mayor', 'ok', v_cuadra,
                                             'detalle', coalesce(v_det, 'la vista no dio su fila de total'));
    elsif r.vista = 'v_costo_por_obra' then
      v_cuad := v_cuad || jsonb_build_object('orden', 55, 'vista', 'cuadre: auxiliar por obra = mayor', 'ok', v_cuadra,
                                             'detalle', coalesce(v_det, 'la vista no dio sus filas de control'));
    elsif r.vista = 'v_obras_dinero' then
      v_cuad := v_cuad || jsonb_build_object('orden', 60, 'vista',
                                             'cuadre: dinero por obra (apertura + facturado − cobrado + otros = por cobrar)',
                                             'ok', v_cuadra, 'detalle', coalesce(v_det, 'la vista no dio filas'));
    elsif r.vista = 'v_comparacion' then
      v_cuad := v_cuad || jsonb_build_object('orden', 58, 'vista', 'cuadre: QuickBooks sin diferencias sin explicar',
                                             'ok', v_cuadra, 'detalle', coalesce(v_det, 'la vista no dio filas'));
    elsif r.vista = 'v_comparacion_obra' then
      v_cuad := v_cuad || jsonb_build_object('orden', 59, 'vista', 'cuadre: QuickBooks por obra sin diferencias sin explicar',
                                             'ok', v_cuadra, 'detalle', coalesce(v_det, 'la vista no dio filas'));
    end if;
  end loop;
  -- (Los cuadres que comparan vistas, con las controladas en ESTA llamada:
  -- lo que siguió para otra llamada se compara en ella.)
  if 'v_resultados' = any (v_hechos) and 'v_balance_general' = any (v_hechos) then
    v_cuad := v_cuad || jsonb_build_object('orden', 56, 'vista', 'cuadre: resultado del estado = resultado del balance',
                                           'ok', v_res is not null and v_bal is not null and v_res = v_bal,
                                           'detalle', format('estado de resultados %s, balance %s', coalesce(v_res::text, '(no dio)'),
                                                             coalesce(v_bal::text, '(no dio)')));
  end if;
  -- El efectivo al final del flujo (y el del Panel) es el del balance al
  -- corte: el mismo renglón «efectivo» (con las cuentas en rojo fuera, en
  -- el sobregiro). Antes el cuadre del flujo se comparaba contra el
  -- efectivo del libro, y con un banco en rojo el flujo decía 19,300 y el
  -- balance 20,000, todo en verde.
  if v_ef_pd then
    v_valor := (v_esp->>'efectivo_balance')::numeric;
    v_cuad := v_cuad || jsonb_build_object('orden', 62, 'vista', 'cuadre: efectivo del flujo = efectivo del balance',
      'ok', v_valor is not null
            and ('v_flujo_caja' <> all (v_hechos) or v_ef_fl = v_valor)
            and ('v_flujo_real_por_mes' <> all (v_hechos) or v_tipo <> 'mes' or v_ef_re = v_valor),
      'detalle', format('balance (renglón efectivo) %s; flujo de caja %s; flujo del Panel %s', coalesce(v_valor::text, '(no se pudo)'),
                        case when 'v_flujo_caja' = any (v_hechos) then coalesce(v_ef_fl::text, '(no dio)')
                             when 'v_flujo_caja' = any (v_sigue) then '(sigue: en otra llamada)' else '(no se pidió)' end,
                        case when 'v_flujo_real_por_mes' = any (v_hechos) and v_tipo = 'mes'
                             then coalesce(v_ef_re::text, '(no dio)')
                             when 'v_flujo_real_por_mes' = any (v_sigue) and v_tipo = 'mes' then '(sigue: en otra llamada)'
                             else '(no se pidió)' end));
  end if;

  -- LA CAJA CHICA NO QUEDA EN ROJO (con el balance, el flujo o los saldos):
  -- una caja (estados_mapeo.caja) con saldo acreedor al corte es efectivo
  -- que alguien adelantó y el libro no tiene, o un retiro sin registrar. El
  -- balance y el flujo la enseñan como pasivo, con su nombre; aquí sale en
  -- rojo hasta que se corrija con un asiento (esperaba: ninguna).
  if 'v_balance_general' = any (v_pedidas) or 'v_flujo_caja' = any (v_pedidas) or 'v_flujo_real_por_mes' = any (v_pedidas)
     or 'v_saldos_dinero' = any (v_pedidas) then
    select string_agg(format('%s en %s', x.cuenta, x.s), ', ' order by x.cuenta) into v_det
      from (select al.cuenta, sum(al.monto) as s
              from asiento_lineas al
              join asientos a on a.id = al.asiento_id
             where al.cuenta in (select m.cuenta from v_estados_mapeo m where m.caja) and a.fecha_contable <= v_hasta
             group by al.cuenta
            having sum(al.monto) < 0) x;
    v_cuad := v_cuad || jsonb_build_object('orden', 64, 'vista', 'cuadre: la caja chica no queda en rojo', 'ok', v_det is null,
      'detalle', format('al %s la caja chica está en rojo (%s): es efectivo que alguien adelantó (Edgar, 2900; un empleado, '
                        '2250) o un retiro del banco sin registrar. Corrígelo con un asiento; mientras tanto el balance y el '
                        'flujo la enseñan como pasivo, «Caja chica en rojo»', v_hasta, v_det));
  end if;

  -- LA APERTURA EN EL LIBRO, siempre (todo período es desde la apertura, y
  -- 'hoy'): un asiento de apertura vivo que posteó fn_apertura, con su
  -- balanza como entró (su huella), y ninguna apertura hecha a mano viva.
  -- Si alguien la reversa «para rehacerla luego», o todavía no se postea,
  -- esto sale en rojo y la pantalla no pinta (f05: las cifras no se
  -- publican hasta que la apertura amarre). Antes, reversada, la balanza
  -- de QuickBooks desaparecía de la comparación y todo salía en verde con
  -- el banco en 0.
  select a.numero into v_apn
    from asientos a
   where a.tipo = 'apertura' and a.origen_tabla = 'apertura_balanza_qb'
     and coalesce(a.procedencia->>'funcion', '') = 'fn_apertura'
     and a.camino not in ('reverso', 'reverso_automatico')
     and not exists (select 1 from asientos x where x.reversa_a = a.id and x.camino = 'reverso')
   order by a.cadena_pos desc
   limit 1;
  -- (Una apertura hecha a mano, viva, no es la de la balanza: se dice
  -- cuál es, para que no parezca que el libro está sin apertura.)
  select a.numero into v_x
    from asientos a
   where a.tipo = 'apertura' and coalesce(a.procedencia->>'funcion', '') <> 'fn_apertura'
     and a.camino not in ('reverso', 'reverso_automatico')
     and not exists (select 1 from asientos x where x.reversa_a = a.id and x.camino = 'reverso')
   order by a.cadena_pos desc
   limit 1;
  v_det := case
             when v_apn is null then
               concat_ws('; ',
                 coalesce((select format('la apertura (asiento %s, con la balanza %s) está REVERSADA: el libro no tiene la '
                                         'apertura de QuickBooks. Vuelve a postearla con fn_apertura (y su motivo)',
                                         a.numero, a.documento_ruta)
                             from asientos a
                            where a.tipo = 'apertura' and coalesce(a.procedencia->>'funcion', '') = 'fn_apertura'
                              and a.camino not in ('reverso', 'reverso_automatico')
                            order by a.cadena_pos desc limit 1),
                          case when v_x is null
                               then 'no hay apertura en el libro: carga la balanza de QuickBooks (fn_apertura_balanza_cargar), '
                                    'mapea sus cuentas y postéala con fn_apertura' end),
                 case when v_x is not null
                      then format('la apertura viva (asiento %s) es una hecha a mano: no es la de la balanza de QuickBooks. '
                                  'Postea la de la balanza con fn_apertura y reversa la hecha a mano', v_x) end)
             when exists (select 1 from asientos a
                           where a.tipo = 'apertura' and coalesce(a.procedencia->>'funcion', '') <> 'fn_apertura'
                             and a.camino not in ('reverso', 'reverso_automatico')
                             and not exists (select 1 from asientos x where x.reversa_a = a.id and x.camino = 'reverso')) then
               format('además de la apertura %s hay un asiento de apertura hecho a mano vivo: la apertura estaría dos veces', v_apn)
             when exists (select 1 from asientos a
                           where a.numero = v_apn and a.procedencia ? 'huella_balanza'
                             and a.procedencia->>'huella_balanza' is distinct from
                                 (select md5(coalesce(string_agg(row(qb.linea, qb.cuenta_qb, qb.debe, qb.haber, qb.factura_id,
                                                                     qb.retencion, qb.cliente_trabajo, qb.proyecto_id,
                                                                     qb.proveedor_qb, qb.proveedor_id, qb.recibo_id,
                                                                     qb.trabajo_externo_id, qb.referencia, qb.notas,
                                                                     qb.fecha_documento, qb.vence, qb.factura_num)::text,
                                                                 E'\n' order by qb.linea), ''))
                                    from apertura_balanza_qb qb where qb.documento = a.documento_ruta)) then
               format('la balanza de la apertura (asiento %s) cambió desde que entró al libro (su huella)', v_apn)
           end;
  v_cuad := v_cuad || jsonb_build_object('orden', 63, 'vista', 'cuadre: apertura en el libro', 'ok', v_det is null,
                                         'detalle', coalesce(v_det, format('asiento %s', v_apn)));

  -- 3. Las protecciones de c4, siempre: lo que la API y el SQL Editor no
  -- deben poder saltarse sin que se vea.
  --   · sus triggers, encendidos ('O' o 'A') y con su función;
  select coalesce(array_agg(format('trigger %s en %s %s', t.nombre, t.tabla,
                                   case when tg.oid is null then 'no está'
                                        when tg.tgenabled not in ('O', 'A') then 'apagado'
                                        else 'con otra función (' || tg.tgfoid::regproc::text || ')' end)
                            order by t.nombre), '{}')
    into v_prot
    from (values ('trg_estados_mapeo_guarda', 'estados_mapeo', 'fn_estados_mapeo_guarda'),
                 ('trg_estados_mapeo_historial', 'estados_mapeo', 'fn_estados_historial'),
                 ('trg_estados_lineas_historial', 'estados_lineas', 'fn_estados_historial'),
                 ('trg_estados_config_historial', 'estados_config', 'fn_estados_historial'),
                 ('trg_apertura_mapeo_qb_historial', 'apertura_mapeo_qb', 'fn_estados_historial'),
                 ('trg_diferencias_historial', 'diferencias', 'fn_estados_historial'),
                 ('trg_estados_historial_inmutable', 'estados_historial', 'fn_estados_inmutable'),
                 ('trg_estados_historial_sin_truncate', 'estados_historial', 'fn_estados_inmutable'),
                 ('trg_comparacion_qb_inmutable', 'comparacion_qb', 'fn_estados_inmutable'),
                 ('trg_comparacion_qb_sin_truncate', 'comparacion_qb', 'fn_estados_inmutable'),
                 ('trg_comparacion_qb_sin_filas_nuevas', 'comparacion_qb', 'fn_comparacion_qb_sin_filas_nuevas'),
                 ('trg_diferencias_inmutable', 'diferencias', 'fn_estados_inmutable'),
                 ('trg_diferencias_sin_truncate', 'diferencias', 'fn_estados_inmutable'),
                 ('trg_apertura_balanza_guarda', 'apertura_balanza_qb', 'fn_apertura_balanza_guarda'),
                 ('trg_apertura_balanza_sin_truncate', 'apertura_balanza_qb', 'fn_apertura_balanza_guarda'),
                 ('trg_estados_mapeo_sin_truncate', 'estados_mapeo', 'fn_estados_inmutable'),
                 ('trg_estados_lineas_sin_truncate', 'estados_lineas', 'fn_estados_inmutable'),
                 ('trg_estados_config_sin_truncate', 'estados_config', 'fn_estados_inmutable'),
                 ('trg_apertura_mapeo_qb_sin_truncate', 'apertura_mapeo_qb', 'fn_estados_inmutable'),
                 ('trg_estados_historial_solo_su_trigger', 'estados_historial', 'fn_estados_inmutable'),
                 ('trg_comparacion_qb_quien', 'comparacion_qb', 'fn_estados_quien'),
                 ('trg_apertura_balanza_quien', 'apertura_balanza_qb', 'fn_estados_quien'),
                 ('trg_diferencias_quien', 'diferencias', 'fn_estados_quien'),
                 ('trg_comparacion_qb_historial', 'comparacion_qb', 'fn_estados_historial'),
                 ('trg_apertura_balanza_historial', 'apertura_balanza_qb', 'fn_estados_historial')) as t(nombre, tabla, funcion)
    left join pg_trigger tg on tg.tgrelid = to_regclass('public.' || t.tabla) and tg.tgname = t.nombre
   where tg.oid is null or tg.tgenabled not in ('O', 'A') or tg.tgfoid <> to_regproc('public.' || t.funcion);
  --   · sus HUELLAS (las de este pegado, fn_estados_huellas): cada función
  --     de c4 (fn_estados_…, fn_apertura…, fn_comparacion_…,
  --     fn_diferencia_…), cada trigger y cada regla de sus tablas y la
  --     definición de cada vista, como quedaron al pegarlo. Mirar solo el
  --     nombre dejaba pasar en verde una guarda vaciada con create or
  --     replace (mismo nombre, mismo oid), un trigger rehecho para otros
  --     eventos, un trigger ajeno que se traga las altas del historial o
  --     una regla «do instead nothing»;
  --     (Corre también desde la app, como el dueño: authenticated no
  --     ejecuta fn_estados_huellas ni fn_estados_huellas_calcular —de la API
  --     solo este control—, así que aquí se corre el TEXTO de las dos,
  --     que está en pg_proc y cualquiera lee: las selladas son valores
  --     literales, y las de ahora, lecturas del catálogo. Antes, desde la
  --     app, este control se caía con 42501.)
  select max(p.prosrc) filter (where p.oid = to_regprocedure('public.fn_estados_huellas()')),
         max(p.prosrc) filter (where p.oid = to_regprocedure('public.fn_estados_huellas_calcular()'))
    into v_hsel, v_hcal
    from pg_proc p
   where p.oid in (to_regprocedure('public.fn_estados_huellas()'), to_regprocedure('public.fn_estados_huellas_calcular()'));
  if v_hsel is null or v_hcal is null then
    v_hue := array['faltan las huellas de c4 (fn_estados_huellas): vuelve a pegar c4-estados.sql'];
  else
    execute 'select coalesce(array_agg(format(''%s %s %s'', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto),
                                              case when h.objeto is null then ''es nuevo: no es de c4 (volver a pegar c4 lo quita)''
                                                   when a.objeto is null then ''ya no está''
                                                   else ''cambió desde que se pegó c4'' end)
                                       order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ''{}'')
               from (' || v_hsel || ') h(tipo, objeto, md5)
               full join (' || v_hcal || ') a(tipo, objeto, md5) on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5'
      into v_hue;
  end if;
  v_prot := v_prot || v_hue;
  --   · lo AJENO que abre sus tablas a la API: una vista (de cualquier
  --     esquema que no sea del sistema) que las lee, directo o a través de
  --     otra vista, sin security_invoker (lee con los permisos de su dueño y
  --     se salta la RLS: en Supabase nace así, y con SELECT para anon y
  --     authenticated); una vista materializada que las copia y que la API
  --     puede leer; y una función SECURITY DEFINER que la API puede
  --     ejecutar y que las lee: porque las nombra, porque depende de ellas,
  --     o porque llama a otra función que las lee (una de c4, o una de
  --     ayuda SECURITY INVOKER: llamada desde la DEFINER, corre con los
  --     permisos de su dueño), hasta que no aparezca nada nuevo. En el
  --     texto de cada función, sin sus comentarios («from/**/diferencias»
  --     no se escondía más que «from diferencias»); un nombre compuesto
  --     (estados_mapeo, v_libro) cuenta dondequiera que aparezca como
  --     palabra, también dentro de un SQL dinámico; uno simple
  --     (diferencias), detrás de from, join, into, update, using… o de una
  --     coma o un paréntesis (el join de coma: «from asientos a,
  --     diferencias d»), fuera de las cadenas. Lo de c1, c2 y c3 sellado por
  --     c2 (fn_libro_huellas) y sin cambios no es ajeno. (Es el error
  --     honesto que c2 caza para el libro: una vista de ayuda para el CPA
  --     hecha en el SQL Editor sobre la balanza de QuickBooks, sin
  --     security_invoker, se la daba a la llave pública; un SQL dinámico
  --     armado a propósito para esconderse no se ve.)
  --     (Ronda 4 de c6) Lo del banco sellado por c6 (fn_banco_huellas, su
  --     TEXTO, como el de c2) y sin cambios tampoco se vuelve a leer: con c6
  --     pegado, este control leía en CADA pantalla el texto de sus cien
  --     funciones internas (1,2 MB) y daba cuatro vueltas (dos leen tablas
  --     de c4 a propósito: la cuenta de una tarjeta en el mapeo de
  --     QuickBooks y las filas de la balanza de la apertura; y una nombraba
  --     funciones de c4 en sus mensajes): de 50 a 250 ms más por pantalla,
  --     sin cambiar nada. Para no perder la cadena (una DEFINER ajena que
  --     llama a una función del banco que lee las tablas de c4), las
  --     selladas por c6 cuentan como funciones que pueden leerlas: quien las
  --     llama se mira. Las suyas que la app llama son SECURITY DEFINER a
  --     propósito, con es_dueno() dentro, y van en el reparto de c2 (sus
  --     huellas): esas no salen como ajenas; una sellada por c6 que se
  --     volvió SECURITY DEFINER ya no es la sellada y se mira como
  --     cualquiera. Y las candidatas se juntan UNA vez, con su texto
  --     ya sin comentarios, antes de buscar: las vueltas solo miran lo que
  --     queda (antes cada vuelta limpiaba y miraba todas las funciones, y
  --     con el catálogo analizado, también las del sistema).
  with recursive dep(oid) as (
         select c.oid from pg_class c where c.relnamespace = 'public'::regnamespace and c.relname = any (v_tablas)
         union
         select rw.ev_class
           from dep
           join pg_depend d on d.refobjid = dep.oid and d.refclassid = 'pg_class'::regclass and d.classid = 'pg_rewrite'::regclass
           join pg_rewrite rw on rw.oid = d.objid
          where rw.ev_class <> dep.oid)
  select coalesce(array_agg(dep.oid), '{}') into v_rel from dep;
  select string_agg(distinct c.relname::text, '|') filter (where c.relname::text !~ '_'),
         string_agg(distinct c.relname::text, '|') filter (where c.relname::text ~ '_')
    into v_simples, v_compues
    from pg_class c
   where c.oid = any (v_rel) and c.relname ~ '^[[:alnum:]_]+$';
  select coalesce(array_agg(f.oid), '{}') into v_fn_c4
    from pg_proc f
   where f.pronamespace = 'public'::regnamespace
     and (f.proname like 'fn\_estados\_%' or f.proname like 'fn\_apertura%' or f.proname like 'fn\_comparacion\_%'
          or f.proname like 'fn\_diferencia\_%');
  -- (lo sellado por c2 y sin cambios: se corre el TEXTO de sus huellas,
  -- como las de c4 arriba)
  select p.prosrc into v_c2sel from pg_proc p where p.oid = to_regprocedure('public.fn_libro_huellas()');
  if v_c2sel is not null then
    begin
      execute 'select coalesce(array_agg(p.oid), ''{}'') from (' || v_c2sel || ') h(tipo, objeto, md5)
                 join pg_proc p on p.oid = to_regprocedure(''public.'' || h.objeto)
                where h.tipo = ''funcion'' and md5(pg_get_functiondef(p.oid)) = h.md5'
        into v_c2ok;
    exception when others then
      v_c2ok := '{}';
    end;
  end if;
  -- (y lo sellado por c6 y sin cambios, igual; sin c6, nada. El nombre va
  -- partido para que este texto no parezca una llamada a esa función)
  select p.prosrc into v_c6sel from pg_proc p where p.oid = to_regprocedure('public.fn_banco_huellas' || '()');
  if v_c6sel is not null then
    begin
      execute 'select coalesce(array_agg(p.oid), ''{}'') from (' || v_c6sel || ') h(tipo, objeto, md5)
                 join pg_proc p on p.oid = to_regprocedure(''public.'' || h.objeto)
                where h.tipo = ''funcion'' and md5(pg_get_functiondef(p.oid)) = h.md5'
        into v_c6ok;
    exception when others then
      v_c6ok := '{}';
    end;
  end if;
  -- Las candidatas, una vez: lo que no es del sistema ni de una extensión,
  -- ni de c4, ni sellado por c2 o por c6, con su texto sin comentarios.
  -- (El «offset 0» deja el filtro barato antes que limpiar el texto: sin
  -- él, con el catálogo analizado, Postgres limpiaba el de cada función.)
  select coalesce(array_agg(x.oid order by x.oid), '{}'),
         coalesce(array_agg(regexp_replace(regexp_replace(x.prosrc, '/\*.*?\*/', ' ', 'g'), '--[^\n]*', ' ', 'g')
                            order by x.oid), '{}')
    into v_cand, v_csrc
    from (select f.oid, f.prosrc
            from pg_proc f
            join pg_namespace n on n.oid = f.pronamespace
           where n.nspname !~ '^pg_' and n.nspname <> 'information_schema'
             and f.prokind in ('f', 'p')
             and not (f.oid = any (v_fn_c4)) and not (f.oid = any (v_c2ok)) and not (f.oid = any (v_c6ok))
             and not exists (select 1 from pg_depend e
                              where e.classid = 'pg_proc'::regclass and e.objid = f.oid and e.deptype = 'e')
          offset 0) x;
  v_lee := v_fn_c4 || v_c6ok;
  v_rx_c := case when v_compues is not null then '[[:<:]](' || v_compues || ')[[:>:]]' end;
  v_rx_k := case when v_simples is not null
                 then '[[:<:]](from|join|into|update|table|only|truncate|using)[[:space:]]+'
                      || '(([[:alnum:]_]+|"[^"]+")[[:space:]]*[.][[:space:]]*)?"?(' || v_simples || ')"?[[:>:]]' end;
  v_rx_s := case when v_simples is not null
                 then '[,(][[:space:]]*(([[:alnum:]_]+|"[^"]+")[[:space:]]*[.][[:space:]]*)?"?(' || v_simples || ')"?[[:>:]]' end;
  -- (La primera vuelta busca los nombres de las tablas y vistas y las
  -- llamadas a todo lo de v_lee; las siguientes, solo las llamadas a lo
  -- que se acaba de encontrar: lo demás ya se miró.)
  v_nuevas := v_lee;
  loop
    v_vuelta := v_vuelta + 1;
    select string_agg(distinct f.proname::text, '|') into v_fnn from pg_proc f where f.oid = any (v_nuevas) and f.proname ~ '^[[:alnum:]_]+$';
    v_rx_f := case when v_fnn is not null then '[[:<:]](' || v_fnn || ')[[:space:]]*[(]' end;
    v_prev := v_nuevas;
    select coalesce(array_agg(x.oid), '{}') into v_nuevas
      from unnest(v_cand, v_csrc) as x(oid, src)
     where not (x.oid = any (v_lee))
       and (   (v_vuelta = 1 and v_rx_c is not null and x.src ~* v_rx_c)
            or (v_vuelta = 1 and v_rx_k is not null and x.src ~* v_rx_k)
            or (v_vuelta = 1 and v_rx_s is not null and regexp_replace(x.src, '''([^'']|'''')*''', ' ', 'g') ~* v_rx_s)
            or (v_rx_f is not null and x.src ~* v_rx_f)
            or exists (select 1 from pg_depend d
                        where d.classid = 'pg_proc'::regclass and d.objid = x.oid
                          and ((v_vuelta = 1 and d.refclassid = 'pg_class'::regclass and d.refobjid = any (v_rel))
                               or (d.refclassid = 'pg_proc'::regclass and d.refobjid = any (v_prev)))));
    exit when cardinality(v_nuevas) = 0;
    v_lee := v_lee || v_nuevas;
  end loop;
  select coalesce(array_agg(x.f order by x.f), '{}') into v_ajenas
    from (select format('la vista %s.%s lee las tablas de c4 sin security_invoker: la API la lee con los permisos de su '
                        'dueño (with (security_invoker = true), y revoke de anon)', n.nspname, c.relname) as f
            from pg_class c
            join pg_namespace n on n.oid = c.relnamespace
           where c.oid = any (v_rel) and c.relkind = 'v'
             and not coalesce((select o.option_value::boolean from pg_options_to_table(c.reloptions) o
                                where o.option_name = 'security_invoker'), false)
          union all
          select format('la vista materializada %s.%s copia tablas de c4 y la API la puede leer', n.nspname, c.relname)
            from pg_class c
            join pg_namespace n on n.oid = c.relnamespace
           where c.oid = any (v_rel) and c.relkind = 'm'
             and (has_table_privilege('anon', c.oid, 'SELECT') or has_table_privilege('authenticated', c.oid, 'SELECT')
                  or has_table_privilege('service_role', c.oid, 'SELECT'))
          union all
          select format('la función %s es SECURITY DEFINER, lee tablas o vistas de c4 (directo, o llamando a otra función que '
                        'las lee o que puede leerlas: una de c4 o una del banco) y la puede ejecutar %s', f.oid::regprocedure,
                        (select string_agg(g, ', ' order by g)
                           from unnest(array['anon', 'authenticated', 'service_role']) g
                          where has_schema_privilege(g, f.pronamespace, 'USAGE')
                            and has_function_privilege(g, f.oid, 'EXECUTE')))
            from pg_proc f
           where f.oid = any (v_lee) and not (f.oid = any (v_fn_c4)) and not (f.oid = any (v_c2ok))
             and f.prosecdef and f.prokind = 'f'
             and f.prorettype not in ('trigger'::regtype, 'event_trigger'::regtype)
             and exists (select 1 from unnest(array['anon', 'authenticated', 'service_role']) g
                          where has_schema_privilege(g, f.pronamespace, 'USAGE')
                            and has_function_privilege(g, f.oid, 'EXECUTE'))) x;
  --   · sus tablas: RLS encendida, UNA policy (la de lectura del dueño,
  --     «es_dueno()» o «(select es_dueno())»), y de privilegios solo
  --     SELECT para authenticated y service_role; nada para anon ni PUBLIC.
  --     Los privilegios se leen de la ACL de la tabla (aclexplode), no de
  --     una lista fija: así se ve también MAINTAIN (Postgres 17: el «grant
  --     all» de Supabase lo incluye, y con él la API podía hacer VACUUM
  --     FULL o REINDEX sobre la tabla) y cualquier privilegio que venga; y
  --     has_table_privilege, además, ve el que llega heredado de otro rol;
  v_prot := v_prot
    || coalesce((select array_agg(format('tabla %s sin RLS', t.t) order by t.t)
                   from unnest(v_tablas) as t(t)
                   join pg_class c on c.oid = to_regclass('public.' || t.t)
                  where not c.relrowsecurity), '{}')
    || coalesce((select array_agg(format('tabla %s con la policy %s (%s)', pl.tablename, pl.policyname,
                                         coalesce(pl.qual, 'sin using')) order by pl.tablename, pl.policyname)
                   from pg_policies pl
                  where pl.schemaname = 'public' and pl.tablename = any (v_tablas)
                    and not (pl.policyname = pl.tablename || '_dueno' and pl.cmd = 'SELECT' and pl.roles = '{authenticated}'
                             and pl.permissive = 'PERMISSIVE'
                             and regexp_replace(pl.qual, '[[:space:]]', '', 'g')
                                   in ('es_dueno()', '(SELECTes_dueno()ASes_dueno)'))), '{}')
    || coalesce((select array_agg(format('tabla %s sin su policy de lectura', t.t) order by t.t)
                   from unnest(v_tablas) as t(t)
                  where not exists (select 1 from pg_policies pl
                                     where pl.schemaname = 'public' and pl.tablename = t.t and pl.policyname = t.t || '_dueno')),
                '{}')
    || coalesce((select array_agg(distinct format('tabla %s: %s puede %s', g.t, g.r, g.priv))
                   from (select t.t, g0.r, x.priv
                           from unnest(v_tablas) as t(t)
                           cross join (values ('anon'), ('authenticated'), ('service_role')) as g0(r)
                           cross join unnest(array['SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES',
                                                   'TRIGGER']) as x(priv)
                          where to_regclass('public.' || t.t) is not null
                            and has_table_privilege(g0.r, 'public.' || t.t, x.priv)
                            and not (x.priv = 'SELECT' and g0.r in ('authenticated', 'service_role'))
                         union all
                         select t.t, case when e.grantee = 0 then 'public' else ro.rolname::text end, e.privilege_type
                           from unnest(v_tablas) as t(t)
                           join pg_class c on c.oid = to_regclass('public.' || t.t)
                           cross join lateral aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) e
                           left join pg_roles ro on ro.oid = e.grantee
                          where (e.grantee = 0 or ro.rolname in ('anon', 'authenticated', 'service_role'))
                            and not (e.privilege_type = 'SELECT' and ro.rolname in ('authenticated', 'service_role'))) g),
                '{}')
  --   · sus vistas: security_invoker, y solo SELECT para authenticated;
    || coalesce((select array_agg(format('vista %s %s', v.v,
                                         case when c.oid is null then 'no está'
                                              when not ('security_invoker=true' = any (coalesce(c.reloptions, '{}')))
                                                then 'sin security_invoker'
                                              else 'con permisos de más o de menos' end) order by v.v)
                   from unnest(v_vistas) as v(v)
                   left join pg_class c on c.oid = to_regclass('public.' || v.v) and c.relkind = 'v'
                  where c.oid is null
                     or not ('security_invoker=true' = any (coalesce(c.reloptions, '{}')))
                     or not has_table_privilege('authenticated', c.oid, 'SELECT')
                     or has_table_privilege('authenticated', c.oid, 'INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER')
                     or has_table_privilege('anon', c.oid, 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER')
                     or has_table_privilege('service_role', c.oid, 'SELECT, INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER')
                     -- (y por su ACL: MAINTAIN y lo que venga)
                     or exists (select 1 from aclexplode(coalesce(c.relacl, acldefault('r', c.relowner))) e
                                  left join pg_roles ro on ro.oid = e.grantee
                                 where (e.grantee = 0 or ro.rolname in ('anon', 'authenticated', 'service_role'))
                                   and not (e.privilege_type = 'SELECT' and ro.rolname = 'authenticated'))),
                '{}')
  --   · sus funciones: ninguna SECURITY DEFINER; de la API, solo
  --     fn_estados_control (y solo para authenticated);
    || coalesce((select array_agg(format('función %s %s', f.oid::regprocedure,
                                         case when f.prosecdef then 'es SECURITY DEFINER'
                                              when f.proname = 'fn_estados_control' then 'no la puede correr el dueño desde la app, o sí anon'
                                              else 'la puede correr la API' end) order by f.oid::regprocedure::text)
                   from pg_proc f
                  where f.pronamespace = 'public'::regnamespace
                    and (f.proname like 'fn\_estados\_%' or f.proname like 'fn\_apertura%' or f.proname like 'fn\_comparacion\_%'
                         or f.proname like 'fn\_diferencia\_%')
                    and (f.prosecdef
                         or has_function_privilege('anon', f.oid, 'EXECUTE')
                         or (f.proname = 'fn_estados_control' and not has_function_privilege('authenticated', f.oid, 'EXECUTE'))
                         or (f.proname <> 'fn_estados_control' and has_function_privilege('authenticated', f.oid, 'EXECUTE')))),
                '{}')
  --   · los permisos por COLUMNA de sus tablas y vistas (la pantalla
  --     «Column privileges» de Supabase; has_table_privilege no los ve): a
  --     la API, ninguno. Con uno de insert por columnas, service_role
  --     plantaba la balanza vigente de QuickBooks y todo seguía en verde;
    || coalesce((select array_agg(format('%s %s: %s puede %s la columna %s', case when c.relkind = 'v' then 'vista' else 'tabla' end,
                                         c.relname, case when e.grantee = 0 then 'PUBLIC' else ro.rolname::text end,
                                         e.privilege_type, at.attname)
                                  order by c.relname, at.attname, e.privilege_type)
                   from pg_class c
                   join pg_attribute at on at.attrelid = c.oid and at.attnum > 0 and not at.attisdropped and at.attacl is not null
                   cross join lateral aclexplode(at.attacl) e
                   left join pg_roles ro on ro.oid = e.grantee
                  where c.relnamespace = 'public'::regnamespace and c.relname = any (v_tablas || v_vistas)
                    and (e.grantee = 0 or ro.rolname in ('anon', 'authenticated', 'service_role'))), '{}')
  --   · el RASTRO de cada regla, mapeo, anotación y balanza de QuickBooks:
  --     cada fila de estados_mapeo, estados_lineas, estados_config,
  --     apertura_mapeo_qb, diferencias, comparacion_qb y apertura_balanza_qb
  --     es como la dejó su último renglón de estados_historial (buscado por
  --     tabla y clave, la del trigger), y lo que el historial dice que
  --     existe, existe. Como c2 cruza cuentas con cuentas_historial: un
  --     cambio con el trigger de historial apagado un instante (o una fila
  --     de QuickBooks metida así) ya no pasa callado;
    || coalesce((
         with h as (select distinct on (x.tabla, x.clave) x.tabla, x.clave, x.operacion, x.despues
                      from estados_historial x
                     where x.tabla in ('estados_mapeo', 'estados_lineas', 'estados_config', 'apertura_mapeo_qb', 'diferencias',
                                       'comparacion_qb', 'apertura_balanza_qb')
                     order by x.tabla, x.clave, x.cambiado_el desc, x.id desc),
              v as (select 'estados_mapeo'::text as tabla, coalesce(t.cuenta, '-') as clave, to_jsonb(t) as fila
                      from estados_mapeo t
                    union all
                    select 'estados_lineas', concat_ws('|', coalesce(t.estado, '-'), coalesce(t.seccion, '-'), coalesce(t.linea, '-')),
                           to_jsonb(t)
                      from estados_lineas t
                    union all
                    select 'estados_config', coalesce(t.clave, '-'), to_jsonb(t) from estados_config t
                    union all
                    select 'apertura_mapeo_qb', coalesce(t.tipo, '-') || '|' || coalesce(t.clave, '-'), to_jsonb(t)
                      from apertura_mapeo_qb t
                    union all
                    select 'diferencias', coalesce(t.periodo, '-') || '|' || coalesce(t.cuenta, '-') || '|' || t.id::text, to_jsonb(t)
                      from diferencias t
                    union all
                    select 'comparacion_qb', t.periodo || '|' || t.documento || '|' || t.linea, to_jsonb(t) from comparacion_qb t
                    union all
                    select 'apertura_balanza_qb', t.documento || '|' || t.linea, to_jsonb(t) from apertura_balanza_qb t)
         select array_agg(format('%s %s %s', coalesce(v.tabla, h.tabla), coalesce(v.clave, h.clave),
                                 case when h.clave is null then 'no tiene su renglón en estados_historial (entró sin su trigger)'
                                      when v.clave is null then 'ya no está, y su historial no dice que se borró'
                                      when h.operacion = 'DELETE' then 'está, y su historial dice que se borró'
                                      else 'no es como la dejó su último cambio en estados_historial' end)
                          order by coalesce(v.tabla, h.tabla), coalesce(v.clave, h.clave))
           from v
           full join h on h.tabla = v.tabla and h.clave = v.clave
          where h.clave is null
             or (v.clave is null and h.operacion <> 'DELETE')
             or (v.clave is not null and (h.operacion = 'DELETE' or not (v.fila @> h.despues)))), '{}')
  --   · lo AJENO que abre sus tablas a la API (se calcula arriba, antes de
  --     esta lista: v_ajenas);
    || v_ajenas
  --   · y el papel de la apertura: su balanza sigue siendo la que se posteó
  --     (la huella que guardó fn_apertura, la misma cuenta que allí).
    || coalesce((select array_agg(format('la balanza %s de la apertura (asiento %s) cambió desde que entró al libro',
                                         a.documento_ruta, a.numero))
                   from asientos a
                  where a.tipo = 'apertura' and a.origen_tabla = 'apertura_balanza_qb'
                    and coalesce(a.procedencia->>'funcion', '') = 'fn_apertura' and a.procedencia ? 'huella_balanza'
                    and a.camino not in ('reverso', 'reverso_automatico')
                    and not exists (select 1 from asientos x where x.reversa_a = a.id and x.camino = 'reverso')
                    and a.procedencia->>'huella_balanza' is distinct from
                        (select md5(coalesce(string_agg(row(qb.linea, qb.cuenta_qb, qb.debe, qb.haber, qb.factura_id, qb.retencion,
                                                             qb.cliente_trabajo, qb.proyecto_id, qb.proveedor_qb, qb.proveedor_id,
                                                             qb.recibo_id, qb.trabajo_externo_id, qb.referencia, qb.notas,
                                                             qb.fecha_documento, qb.vence, qb.factura_num)::text,
                                                         E'\n' order by qb.linea), ''))
                           from apertura_balanza_qb qb where qb.documento = a.documento_ruta)), '{}');
  --   · y c2 y c3 AL DÍA: su marca de versión (fn_libro_version en c2,
  --     fn_puente_version en c3; se lee su texto, que es de catálogo) al
  --     menos la que este archivo necesita, y sus policies de lectura de la
  --     forma de una llamada por consulta. Con un c2 o un c3 anteriores
  --     faltan arreglos de verdad (y c2-pruebas y c3-pruebas salen en rojo):
  --     se dice qué volver a pegar.
  v_prot := v_prot || coalesce((select array_agg(x.f order by x.f)
                                  from (select format('%s es de una versión anterior (%s; hace falta %s o más): vuelve a pegar %s',
                                                      q.fn, coalesce(q.v::text, 'sin su marca'), q.minimo, q.archivo) as f
                                          from (select q0.fn, q0.minimo, q0.archivo,
                                                       (select substring(pp.prosrc from '([0-9]{10})')::bigint
                                                          from pg_proc pp where pp.oid = to_regprocedure('public.' || q0.fn)) as v
                                                  from (values ('fn_libro_version()', 2026092504::bigint, 'c2-libro.sql'),
                                                               ('fn_puente_version()', 2026092504::bigint, 'c3-puentes.sql'))
                                                       as q0(fn, minimo, archivo)) q
                                         where q.v is null or q.v < q.minimo
                                        union all
                                        select format('la tabla %s lee con su policy de la forma vieja (es_dueno() una vez por fila): '
                                                      'vuelve a pegar %s', pl.tablename,
                                                      case when pl.tablename in ('periodos', 'contadores', 'asientos', 'asiento_lineas')
                                                           then 'c2-libro.sql' else 'c3-puentes.sql' end)
                                          from pg_policies pl
                                         where pl.schemaname = 'public' and pl.policyname = pl.tablename || '_dueno'
                                           and pl.tablename in ('periodos', 'contadores', 'asientos', 'asiento_lineas',
                                                                'puente_cuentas', 'mapeo_categoria_recibo', 'mapeo_metodo_pago',
                                                                'mapeo_tipo_proyecto', 'tarjetas', 'proveedores',
                                                                'proveedores_alias', 'puente_reglas_historial', 'cobros',
                                                                'aplicaciones_cobro', 'notas_credito', 'puente_documentos',
                                                                'horas_aprobaciones', 'puente_revisados', 'cobros_devoluciones')
                                           and regexp_replace(pl.qual, '[[:space:]]', '', 'g') = 'es_dueno()') x), '{}');
  v_cuad := v_cuad || jsonb_build_object('orden', 61, 'vista', 'cuadre: protecciones de c4', 'ok', cardinality(v_prot) = 0,
                                         'detalle', left(array_to_string(v_prot, '; '), 1500)
                                                    || '. Vuelve a pegar c4-estados.sql (lo pone todo en su sitio) y revisa quién '
                                                    || 'lo cambió');

  -- 4. Los cuadres.
  for r in select (e->>'orden')::int as o, e->>'vista' as v, (e->>'ok')::boolean as k, e->>'detalle' as d
             from jsonb_array_elements(v_cuad) e order by 1 loop
    orden := r.o;
    vista := r.v;
    filas := null;
    esperadas := null;
    ok := r.k;
    detalle := case when not r.k then format('No cuadra: %s.', coalesce(r.d, '(sin detalle)')) end;
    return next;
  end loop;
  perform set_config('c4.comparar_documento', coalesce(v_cmp, ''), true);
end $$;
revoke execute on function public.fn_estados_control(text, text[]) from public, anon, authenticated, service_role;
grant  execute on function public.fn_estados_control(text, text[]) to authenticated;

-- ---------------------------------------------------------------------
-- 6 · LA MARCA: la de la c4-estados.sql de hoy (su sección 7), tal cual.
-- ---------------------------------------------------------------------
create or replace function public.fn_estados_version()
returns bigint
language sql
immutable
set search_path = public, pg_temp
as $$ select 2026120902::bigint $$;
revoke execute on function public.fn_estados_version() from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------
-- 7 · EL SELLO de las huellas de los estados, como al final de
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
-- 8 · LO QUE SE COMPRUEBA EN LA BASE. Si algo no sale como se espera,
--     para con MX000 y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
do $$
declare
  v_filas text[] := '{}';
  v_hue   text;
  v_ok    boolean;
  v_det   text;
  v_x     text;
  v_hoy   date := public.fn_fecha_miami(now());
  v_foto  text := '';
  v_t     record;
  v_um    text;
  v_n     bigint;
  v_m     bigint;
  r       record;
begin
  if public.fn_estados_version() is distinct from 2026120902 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-P23 NO se aplicó, no se tocó nada: la marca de los estados quedó en %s, y es 2026120902.',
                       public.fn_estados_version());
  end if;
  select string_agg(h.f, ', ') into v_x
    from (values
      ('fn_estados_vistas_ajenas()', 'd962bee59b042a3d0a1dd7df4dce5f2f', '2924674c2e2510440f033ecbe99e5602'),
      ('fn_estados_huellas_calcular()', 'fe013e987a2d1179d90c2ef796a4e1d6', '5f5334e75255dd0456900e53c1a34de9'),
      ('fn_estados_control(text,text[])', 'c3b4f04373655e1e6535f4317bbba7ef', '2787e30ea57a158b865ac9a87d6972a9')
      ) as h(f, antes, hoy)
    left join pg_proc p on p.oid = to_regprocedure('public.' || h.f)
   where md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) is distinct from h.hoy;
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-P23 NO se aplicó, no se tocó nada: %s no quedó como la de hoy. Pega el archivo entero, sin '
                       'cambiarle nada, y avisa si vuelve a pasar.', v_x);
  end if;
  v_filas := v_filas || case when current_setting('mx_cp23.ya', true) = 'si'
                             then 'ok: esta base ya tenía este arreglo: no se cambió nada (la marca de los estados es 2026120902)'
                             else 'ok: el arreglo se aplicó: la marca de los estados es 2026120902 (antes, 2026120901)' end;
  -- la vista nueva: como las demás (lee con los permisos de quien mira, solo SELECT para la app, nada para anon)
  if not exists (select 1 from pg_class c where c.oid = 'public.v_trimestres'::regclass
                                           and 'security_invoker=true' = any (coalesce(c.reloptions, '{}')))
     or not has_table_privilege('authenticated', 'public.v_trimestres', 'select')
     or has_table_privilege('anon', 'public.v_trimestres', 'select')
     or has_table_privilege('service_role', 'public.v_trimestres', 'select')
     or has_table_privilege('authenticated', 'public.v_trimestres', 'insert,update,delete,truncate,references,trigger') then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-P23 NO se aplicó, no se tocó nada: la vista de los trimestres no quedó con sus permisos (solo lectura '
                'para la app, y solo el dueño ve algo). Pega el archivo entero, sin cambiarle nada, y avisa si vuelve a pasar.';
  end if;
  select count(*), string_agg(t.periodo, ', ' order by t.desde) into v_n, v_x
    from public.v_trimestres t where t.tipo = 'trimestre';
  select * into v_t from public.v_trimestres t where t.tipo = 'trimestre_hoy';
  if v_n = 0 and exists (select 1 from public.periodos p where p.tipo = 'mes') or (v_t.periodo is null and exists (select 1 from public.periodos)) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-P23 NO se aplicó, no se tocó nada: la vista de los trimestres no da los trimestres de los meses del libro.';
  end if;
  v_filas := v_filas || format('ok: los trimestres que la app puede enseñar: %s (%s)%s', v_n, coalesce(v_x, 'ninguno: el libro no tiene meses'),
                               case when v_t.periodo is not null
                                    then format('; y el que va en curso, del %s a hoy (%s)', to_char(v_t.desde, 'DD-MM-YYYY'),
                                                to_char(v_t.corte, 'DD-MM-YYYY')) else '' end);
  -- el trimestre que va en curso, entero ('2026-Q4'): su estado de resultados suma lo de sus meses, su balance es el de su
  -- último mes, y su control sale como el de ese mes
  select t.* into v_t from public.v_trimestres t where t.tipo = 'trimestre' and v_hoy between t.desde and t.corte;
  if v_t.periodo is null then
    select t.* into v_t from public.v_trimestres t where t.tipo = 'trimestre' and t.desde <= v_hoy order by t.desde desc limit 1;
  end if;
  if v_t.periodo is null then
    v_filas := v_filas || 'ok: el libro todavía no tiene ningún trimestre empezado: no hay cifras que comparar'::text;
  else
    select count(*) filter (where q.nivel is not null),
           count(*) filter (where q.nivel is null or coalesce(q.mes, 0) <> coalesce(m.mes, 0))
      into v_n, v_m
      from (select x.nivel, x.seccion, x.linea, x.cuenta, x.mes from public.v_resultados x where x.periodo = v_t.periodo) q
      full join (select x.nivel, x.seccion, x.linea, x.cuenta, sum(x.mes) as mes
                   from public.v_resultados x
                  where x.periodo in (select p.periodo from public.periodos p
                                       where p.tipo = 'mes' and p.desde between v_t.desde and v_t.corte)
                  group by x.nivel, x.seccion, x.linea, x.cuenta) m
        on m.nivel = q.nivel and m.seccion = q.seccion and m.linea = q.linea and m.cuenta is not distinct from q.cuenta;
    if v_m > 0 then
      raise exception using errcode = 'MX000',
        message = format('El arreglo C-P23 NO se aplicó, no se tocó nada: el estado de resultados del trimestre %s no suma lo mismo '
                         'que sus meses (%s renglones no coinciden). Avisa.', v_t.periodo, v_m);
    end if;
    v_filas := v_filas || format('ok: el estado de resultados del trimestre %s suma, renglón por renglón, lo mismo que sus meses (%s)',
                                 v_t.periodo, case when v_n = 0 then 'todavía sin ingresos ni gastos en el libro'
                                                   else v_n || ' renglones' end);
    select p.periodo into v_um from public.periodos p where p.tipo = 'mes' and p.hasta = v_t.corte;
    if v_um is not null then
      select count(*) filter (where x.periodo = v_t.periodo),
             count(*) filter (where x.periodo = v_t.periodo and x.nivel = 'total' and x.linea = 'cuadra' and x.cuadra)
        into v_n, v_m
        from public.v_balance_general x where x.periodo = v_t.periodo;
      if (select coalesce(md5(string_agg((to_jsonb(x) - 'periodo' - 'periodo_tipo')::text, '|'
                                         order by (to_jsonb(x) - 'periodo' - 'periodo_tipo')::text)), '')
            from public.v_balance_general x where x.periodo = v_t.periodo)
         is distinct from
         (select coalesce(md5(string_agg((to_jsonb(x) - 'periodo' - 'periodo_tipo')::text, '|'
                                         order by (to_jsonb(x) - 'periodo' - 'periodo_tipo')::text)), '')
            from public.v_balance_general x where x.periodo = v_um)
         or (v_n > 0 and v_m <> 1) then
        raise exception using errcode = 'MX000',
          message = format('El arreglo C-P23 NO se aplicó, no se tocó nada: el balance al cierre del trimestre %s no es el de su último '
                           'mes (%s), o no cuadra. Avisa.', v_t.periodo, v_um);
      end if;
      v_filas := v_filas || format('ok: el balance al cierre del trimestre %s es, fila por fila, el de su último mes (%s)%s',
                                   v_t.periodo, v_um, case when v_n = 0 then ': todavía sin la apertura en el libro'
                                                           else format(', y cuadra (%s filas)', v_n) end);
    end if;
    -- el control: las dos vistas con las filas que el libro dice, y los dos cuadres del trimestre en verde
    select count(*) filter (where c.vista in ('v_resultados', 'v_balance_general') and c.ok and c.filas = c.esperadas),
           count(*) filter (where c.vista in ('cuadre: activo = pasivo + capital', 'cuadre: resultado del estado = resultado del balance',
                                              'cuadre: protecciones de c4') and c.ok),
           string_agg(c.vista || ': ' || coalesce(c.detalle, ''), '; ')
             filter (where c.ok is not true
                       and c.vista in ('v_resultados', 'v_balance_general', 'cuadre: activo = pasivo + capital',
                                       'cuadre: resultado del estado = resultado del balance', 'cuadre: protecciones de c4'))
      into v_n, v_m, v_x
      from public.fn_estados_control(v_t.periodo) c;
    -- (lo que ya estuviera en rojo de antes y no es de este arreglo —una cuenta sin su fila en el mapeo, la apertura sin postear,
    -- la caja chica en rojo— sigue igual que en el mes, y no lo para)
    if v_n <> 2 or v_m <> 3 then
      raise exception using errcode = 'MX000',
        message = format('El arreglo C-P23 NO se aplicó, no se tocó nada: el control del trimestre %s no sale en verde: %s. Avisa.',
                         v_t.periodo, coalesce(left(v_x, 600), 'faltan filas'));
    end if;
    v_filas := v_filas || format('ok: el control del trimestre %s, en verde: el estado de resultados y el balance traen las filas que '
                                 'dice el libro, activo = pasivo + capital, y la utilidad del estado es la del balance', v_t.periodo);
    select count(*) filter (where c.orden = 0 and c.ok is false) into v_n
      from public.fn_estados_control(v_t.periodo, array['v_balanza']) c;
    if v_n <> 1 then
      raise exception using errcode = 'MX000',
        message = 'El arreglo C-P23 NO se aplicó, no se tocó nada: el control no dice en rojo una vista que no va por trimestre. Avisa.';
    end if;
  end if;
  -- el porcentaje: en cada renglón de cada período que ya empezó, 100 × renglón / ingresos; sin ingresos, vacío
  select count(*), count(*) filter (where x.pct_ingresos is distinct from
                                          case when i.mes > 0 then round(100 * x.mes / i.mes, 1) end),
         count(*) filter (where x.pct_ingresos is not null)
    into v_n, v_m, v_x
    from public.v_resultados x
    left join lateral (select y.mes from public.v_resultados y
                        where y.periodo = x.periodo and y.nivel = 'seccion' and y.seccion = 'ingresos') i on true
   where x.periodo in (select p.periodo from public.periodos p where p.desde <= v_hoy
                       union all select t.periodo from public.v_trimestres t where t.desde <= v_hoy);
  if v_m > 0 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-P23 NO se aplicó, no se tocó nada: el porcentaje sobre los ingresos no sale bien en %s renglones. '
                       'Avisa.', v_m);
  end if;
  if v_x::bigint = 0 then
    v_filas := v_filas || 'ok: todavía no hay ingresos en el libro en los períodos empezados: la columna «% de ingresos» saldrá con '
                          '«—» hasta que los haya'::text;
  else
    v_filas := v_filas || format('ok: la columna «%% de ingresos» sale bien en los %s renglones del estado de resultados de los períodos '
                                 'que ya empezaron: %s llevan su porcentaje y los de un período sin ingresos van con «—»', v_n, v_x);
  end if;
  -- lo de antes no cambió
  for r in select p.periodo from public.periodos p where p.desde <= v_hoy
           union all select 'hoy' order by 1 loop
    v_foto := v_foto || r.periodo || '='
      || (select count(*) || ':' || coalesce(md5(string_agg(md5((to_jsonb(x) - 'pct_ingresos')::text), ','
                                                              order by md5((to_jsonb(x) - 'pct_ingresos')::text))), '')
            from public.v_resultados x where x.periodo = r.periodo)
      || '/' || (select count(*) || ':' || coalesce(md5(string_agg(md5(to_jsonb(x)::text), ',' order by md5(to_jsonb(x)::text))), '')
                   from public.v_balance_general x where x.periodo = r.periodo) || ' ';
  end loop;
  if current_setting('mx_cp23.foto', true) is distinct from md5(v_foto) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-P23 NO se aplicó, no se tocó nada: el estado de resultados o el balance de un mes, del año, de la '
                'apertura o de «hoy» no salió igual que antes de pegarlo (o alguien posteó algo mientras se pegaba). Vuelve a pegarlo '
                'con la app quieta, y avisa si se repite.';
  end if;
  v_filas := v_filas || 'ok: el estado de resultados y el balance de cada mes, del año, de la apertura y de «hoy» salen exactamente igual que antes (fila por fila, con sus cifras)'::text;
  -- las huellas, selladas con lo de hoy, y las protecciones de los estados en verde
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from public.fn_estados_huellas() h
    full join public.fn_estados_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-P23 NO se aplicó, no se tocó nada: las huellas de los estados no quedaron selladas (%s).',
                       left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_estados_control('hoy', array['v_estados_mapeo']) c
   where c.vista = 'cuadre: protecciones de c4';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-P23 NO se aplicó, no se tocó nada: las protecciones de los estados no quedaron en verde. Lo que '
                       'dicen: %s', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  v_filas := v_filas || format('ok: las huellas de los estados, selladas con lo de hoy (%s, una más: la vista de los trimestres), y sus protecciones en verde',
                               (select count(*) from public.fn_estados_huellas()));
  v_filas := v_filas || 'ok: listo. En la base no hay que hacer nada más; los botones de trimestre y la columna «% de ingresos» se ven al cerrar y volver a abrir la app'::text;
  perform set_config('mx_cp23.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_cp23.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
