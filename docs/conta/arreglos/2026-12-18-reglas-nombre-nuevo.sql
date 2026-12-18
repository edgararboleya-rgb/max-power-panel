-- =====================================================================
-- Arreglo del 18-dic-2026 (C-F34, las reglas): LO QUE RECUERDAS DE UN
-- COMERCIO, CON SU NOMBRE DE AHORA. Para la base que ya tiene pegado «un
-- comercio, un grupo» (docs/conta/arreglos/2026-12-18-un-comercio-un-grupo.sql:
-- la Bandeja de la marca 2026121802, o la 2026121803 si ya pegaste también
-- el de desmarcar una factura). Se pega ENTERO en el SQL Editor y se
-- ejecuta (Run) de una vez. Pegarlo dos veces no cambia nada (la segunda
-- dice «ya estaba hecho»).
--
-- POR QUÉ. Lo que la Bandeja recuerda de un comercio va guardado con el
-- nombre del comercio. Con «un comercio, un grupo» unos pocos nombres
-- cambiaron (el banco ya no cuenta el «AplPay» de delante, el número de la
-- tienda ni la ciudad), y las reglas guardadas con el nombre de antes
-- dejaron de aplicarse: las que tenías con «que entre solo» dejaron de
-- entrar solas, sin que tú lo pidieras. Aquel arreglo las nombró en su
-- fila «OJO».
--
-- QUÉ HACE. Pasa cada una de esas reglas a su nombre de ahora, con todo lo
-- suyo: lo que dice (a qué categoría va, o que es tuyo), si entra sola y
-- desde cuándo, cuántas veces la usaste y quién la puso.
--   · EL NOMBRE DE AHORA no se saca del nombre guardado: sale de los cargos
--     del banco con que usaste esa regla (lo que registraste en la Bandeja
--     con ella), mirados con la Bandeja de hoy. Solo se pasa si TODOS dan
--     el mismo nombre.
--   · Si dos reglas de antes son hoy el mismo comercio y dicen LO MISMO,
--     quedan en una: entra sola solo si las dos entraban solas, y las veces
--     se suman. Si dicen cosas distintas, no se toca ninguna.
--   · Si ya tienes una regla con el nombre de ahora, NO se pisa: manda la
--     que ya tienes, y la de antes se queda como está.
--   · Si no hay con qué saber el nombre de ahora, se queda como está.
--   De todo lo que no pasa, una fila «OJO» dice cuál es y por qué.
--   · La regla de antes no se borra (la Bandeja no borra lo que recuerda):
--     queda dada de baja, con una nota de a qué nombre pasó.
--
-- LO QUE NO HACE. No registra nada: ningún movimiento, ningún asiento,
-- nada de lo ya contestado. No pasa la rutina de «entra solo» (lo que deba
-- entrar solo entra como siempre, cuando la Bandeja pase su rutina, no al
-- pegar esto). No cambia lo que dice ninguna regla. No cambia ninguna
-- función ni la marca de la Bandeja. No toca lo que recuerdas de un Zelle
-- o de un depósito, ni las reglas cuyo comercio sigue saliendo con su
-- nombre.
--
-- ANTES DE TOCAR NADA mira que la base sea la que espera; si no, para con
-- MX000, no toca nada y dice qué pegar antes. AL FINAL enseña filas «ok:»;
-- si algo no sale como se espera, para con MX000 y no queda nada hecho.
--
-- DESPUÉS: nada que tocar. Las filas «OJO», si salen, dicen qué puedes
-- hacer tú en la Bandeja («Lo que recuerdo») si quieres.
-- =====================================================================
set local lock_timeout = '500ms';

-- ---------------------------------------------------------------------
-- 1 · LO QUE SE ESPERA ANTES (solo lee).
-- ---------------------------------------------------------------------
do $$
declare
  v_ver bigint;
  v_x   text;
begin
  if to_regprocedure('public.fn_bandeja_version()') is null or to_regclass('public.movimientos_banco') is null
     or to_regclass('public.bandeja_hechos') is null or to_regclass('public.bandeja_memoria') is null
     or to_regprocedure('public.fn_bandeja_contraparte(text,text,numeric,text,text)') is null then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 18-dic («lo que recuerdas, con su nombre de ahora») NO se aplicó, no se tocó nada: esta base no tiene la Bandeja (c17-bandeja.sql) pegada.';
  end if;
  v_ver := public.fn_bandeja_version();
  if v_ver is distinct from 2026121802 and v_ver is distinct from 2026121803 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («lo que recuerdas, con su nombre de ahora») NO se aplicó, no se tocó nada: es para la Bandeja de la marca 2026121802 o '
                       '2026121803, y esta base tiene la de la %s. %s', v_ver,
                       case when v_ver < 2026121802
                            then 'Falta pegar antes «un comercio, un grupo» (2026-12-18-un-comercio-un-grupo.sql, que deja la marca 2026121802; y antes de él, el de lo que cobra la propia tarjeta). Este va después.'
                            else 'Esa Bandeja es más nueva que este arreglo: no lo pegues, y avisa.' end);
  end if;
  select string_agg(t.c, ', ') into v_x
    from (values ('movimientos_banco', 'desc_norm'), ('bandeja_hechos', 'memoria_clave'), ('bandeja_memoria', 'clave'), ('bandeja_memoria', 'activa'),
                 ('bandeja_memoria', 'solo_desde'), ('bandeja_memoria', 'sugerida'), ('bandeja_memoria', 'privado'), ('bandeja_memoria', 'cambiada_el'))
         as c(t, c)
    cross join lateral (select c.t || '.' || c.c as c) t
   where not exists (select 1 from information_schema.columns k where k.table_schema = 'public' and k.table_name = c.t and k.column_name = c.c);
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 18-dic («lo que recuerdas, con su nombre de ahora») NO se aplicó, no se tocó nada: a esta base le falta algo que la Bandeja de esa marca trae (%s). Avisa.', v_x);
  end if;
  -- nadie más escribe lo recordado mientras se pasa (se sigue leyendo); si la app lo está escribiendo, se dice y no se toca nada
  begin
    lock table public.bandeja_memoria in share row exclusive mode;
  exception when lock_not_available then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 18-dic («lo que recuerdas, con su nombre de ahora») NO se aplicó, no se tocó nada: la base estaba ocupada (la app abierta en algún aparato). Cierra la app, espera un minuto y pégalo otra vez con la app cerrada.';
  end;
  -- la foto de lo guardado que este arreglo NO toca, para comprobar al final que sigue igual; lo recordado, contado; y los cuadres
  perform set_config('mx_r16.foto_sql', $q$
    select md5(concat_ws('|',
      (select count(*) || ':' || coalesce(md5(string_agg(m.id::text || m.estado || coalesce(m.asiento_id::text, '') || coalesce(m.casado_clase, ''), ',' order by m.id)), '')
         from public.movimientos_banco m),
      (select count(*) || ':' || coalesce(max(a.creado_el)::text, '') from public.asientos a),
      (select count(*) || ':' || coalesce(md5(string_agg(b.id::text || coalesce(b.memoria_clave, '') || coalesce(b.deshecho_el::text, ''), ',' order by b.id)), '')
         from public.bandeja_hechos b),
      -- (lo recordado que no es de un comercio, y lo que dice cada regla de un comercio que no se pasa: entero)
      (select count(*) || ':' || coalesce(md5(string_agg(b.clave || b.accion || b.datos::text || b.solo::text || b.activa::text || b.texto, ',' order by b.clave)), '')
         from public.bandeja_memoria b where b.clave not like 'C:%'),
      (select count(*) || ':' || coalesce(md5(string_agg(d.id::text || d.estado, ',' order by d.id)), '') from public.bandeja_dimelo d),
      (select count(*) || ':' || coalesce(md5(string_agg(k.id::text || k.estado, ',' order by k.id)), '') from public.contador_propuestas k),
      (select md5(g::text) from public.bandeja_config g where g.id = 1)))$q$, true);
  execute current_setting('mx_r16.foto_sql') into v_x;
  perform set_config('mx_r16.foto', v_x, true);
  perform set_config('mx_r16.antes',
    (select jsonb_build_object('filas', count(*), 'activas', count(*) filter (where b.activa), 'solas', count(*) filter (where b.activa and b.solo),
                               'veces', coalesce(sum(b.veces) filter (where b.activa), 0),
                               -- (lo que dice cada regla activa, sin su nombre: de esto no puede aparecer nada nuevo)
                               'dicen', coalesce(jsonb_agg(distinct b.accion || ' ' || b.datos::text) filter (where b.activa), '[]'::jsonb))::text
       from public.bandeja_memoria b), true);
  perform set_config('mx_r16.cuadres',
    (select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok), true);
end $$;

-- ---------------------------------------------------------------------
-- 2 · PASARLAS. La rutina vive solo mientras dura este pegado (pg_temp) y
--     se quita al final: no queda ninguna función nueva en la base.
-- ---------------------------------------------------------------------
-- >>> mx_r16_pasar: este bloque, hasta «<<< mx_r16_pasar», es EL MISMO, letra por letra, en
-- docs/conta/arreglos/2026-12-18-reglas-nombre-nuevo.sql y en docs/conta/c17-pruebas.sql (la 119 lo prueba).
create or replace function pg_temp.mx_r16_pasar(p_filtro text)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $r16$
declare
  v_plan jsonb;
  v_out  jsonb := '[]'::jsonb;
  x      jsonb;
  g      record;
  a      record;
  h      bandeja_memoria;
  p      bandeja_memoria;
  v_n    int;
begin
  -- QUÉ REGLAS: las de un comercio, activas, cuya clave hoy no da NINGÚN cargo del banco. Y CON QUÉ CARGOS SE USÓ cada una: lo
  -- registrado en la Bandeja (bandeja_hechos) guarda la clave que el cargo tenía ese día (memoria_clave); la clave de ahora de
  -- esos mismos cargos la dice la función de hoy sobre lo que escribió el banco. El nombre guardado no se mira para decidir.
  with hoy as materialized (
    select distinct fn_bandeja_contraparte(mb.desc_norm, mb.memo, mb.monto, mb.tipo_banco, mb.cheque)->>'clave' as clave
      from movimientos_banco mb
     where mb.monto < 0),
  cand as materialized (
    select bm.clave, bm.nombre, bm.clase, bm.accion, bm.datos, bm.texto, bm.solo
      from bandeja_memoria bm
     where bm.activa and bm.clave like 'C:%' and (p_filtro is null or bm.clave like p_filtro)
       and not exists (select 1 from hoy y where y.clave = bm.clave)),
  pista as materialized (
    select c.clave as vieja, k.c->>'clave' as nueva, k.c->>'clase' as clase, k.c->>'nombre' as nombre
      from cand c
      join bandeja_hechos bh on bh.memoria_clave = c.clave
      join movimientos_banco mb on mb.id = bh.movimiento_id and mb.monto < 0
     cross join lateral (select fn_bandeja_contraparte(mb.desc_norm, mb.memo, mb.monto, mb.tipo_banco, mb.cheque) as c) k),
  res as (
    select c.clave, c.nombre, c.clase, c.accion, c.datos, c.texto, c.solo,
           (select count(distinct coalesce(q.clase, '') || chr(10) || coalesce(q.nueva, '')) from pista q where q.vieja = c.clave) as n,
           (select min(q.nueva) from pista q where q.vieja = c.clave) as nueva,
           (select min(q.clase) from pista q where q.vieja = c.clave) as clase_n,
           (select min(q.nombre) from pista q where q.vieja = c.clave) as nombre_n,
           (select string_agg(distinct coalesce(q.nombre, '?'), ', ') from pista q where q.vieja = c.clave) as destinos,
           -- (sin ningún cargo registrado: solo se dice si el nombre guardado, pasado por la función de hoy, ya no sale igual
           --  —es de los de antes—; una regla de un comercio que todavía no cobró no es de este arreglo)
           fn_bandeja_contraparte(substr(c.clave, 3), null, -1, 'DEBIT', null)->>'clave' is distinct from c.clave
           and c.clave !~ ' (COMISIONES|PERMISOS|SERVICIOS)$' and c.clave not like 'C:EMISOR %' as de_antes
      from cand c)
  select coalesce(jsonb_agg(to_jsonb(r) order by r.clave), '[]'::jsonb) into v_plan
    from (select res.*,
                 case when res.n = 0 then 'sin_pista' when res.n > 1 then 'varias'
                      when res.nueva is null or res.clase_n is distinct from res.clase or res.nueva = res.clave then 'otra'
                      else 'una' end as que
            from res
           where res.n > 0 or res.de_antes) r;
  -- las que no tienen UN nombre de ahora: se quedan como están, y se dicen
  for x in select y from jsonb_array_elements(v_plan) y where y->>'que' <> 'una' loop
    v_out := v_out || jsonb_build_object('que', x->>'que', 'vieja', x->>'clave', 'nombre_vieja', x->>'nombre', 'texto', x->>'texto',
                                         'solo_antes', (x->>'solo')::boolean, 'destinos', x->>'destinos');
  end loop;
  -- las que sí: por cada nombre de ahora
  for g in select t.nueva, min(t.nombre_n) as nombre, array_agg(t.clave order by t.clave) as viejas
             from jsonb_to_recordset(v_plan) as t(clave text, nueva text, nombre_n text, que text)
            where t.que = 'una'
            group by t.nueva
            order by t.nueva loop
    -- YA HAY una regla con el nombre de ahora (activa o dada de baja): no se pisa
    select * into h from bandeja_memoria bm where bm.clave = g.nueva;
    if found then
      for p in select * from bandeja_memoria bm where bm.clave = any (g.viejas) order by bm.clave loop
        v_out := v_out || jsonb_build_object('que', 'ya_hay', 'vieja', p.clave, 'nombre_vieja', p.nombre, 'texto', p.texto, 'solo_antes', p.solo,
                                             'nueva', h.clave, 'nombre_nueva', h.nombre, 'hay_texto', h.texto, 'hay_solo', h.solo,
                                             'hay_activa', h.activa, 'igual', h.accion = p.accion and h.datos = p.datos);
      end loop;
      continue;
    end if;
    -- VARIAS de antes van al mismo nombre: solo se juntan si dicen lo mismo (la misma acción y los mismos datos)
    select count(distinct bm.accion || chr(10) || bm.datos::text) into v_n from bandeja_memoria bm where bm.clave = any (g.viejas);
    if v_n > 1 then
      for p in select * from bandeja_memoria bm where bm.clave = any (g.viejas) order by bm.clave loop
        v_out := v_out || jsonb_build_object('que', 'distintas', 'vieja', p.clave, 'nombre_vieja', p.nombre, 'texto', p.texto, 'solo_antes', p.solo,
                                             'nueva', g.nueva, 'nombre_nueva', g.nombre);
      end loop;
      continue;
    end if;
    -- SE PASA. La tabla no deja cambiar la clave de una fila ni borrarla (es rastro): la regla se escribe con su nombre de ahora
    -- y todo lo suyo, y la de antes queda dada de baja con una nota. De varias: entra sola solo si TODAS entraban solas, las
    -- veces se suman, y lo demás es de la más usada.
    select * into p from bandeja_memoria bm where bm.clave = any (g.viejas) order by bm.veces desc, bm.creada_el, bm.clave limit 1;
    select bool_and(bm.solo) as solo, sum(bm.veces)::int as veces, max(bm.ultima_vez) as ultima_vez, min(bm.creada_el) as creada_el,
           bool_or(bm.privado) as privado, max(bm.solo_desde) as solo_desde, count(*)::int as n
      into a
      from bandeja_memoria bm where bm.clave = any (g.viejas);
    perform set_config('mx_bandeja.escribe', 'bandeja_memoria', true);
    insert into bandeja_memoria (clave, nombre, clase, accion, datos, texto, solo, activa, origen, veces, ultima_vez, creada_por, creada_el,
                                 cambiada_por, cambiada_el, sugerida, privado, solo_desde)
    values (g.nueva, g.nombre, p.clase, p.accion, p.datos,
            case when left(p.texto, length(p.nombre) + 3) = p.nombre || ' → ' then g.nombre || substr(p.texto, length(p.nombre) + 1) else p.texto end,
            a.solo, true, p.origen, a.veces, a.ultima_vez, p.creada_por, a.creada_el,
            null, now(), p.sugerida, a.privado, case when a.solo then coalesce(a.solo_desde, now()) end);
    update bandeja_memoria bm
       set activa = false, solo = false, solo_desde = null, cambiada_por = null, cambiada_el = now(),
           texto = bm.texto || format(' [pasada al nombre de ahora «%s»]', g.nombre)
     where bm.clave = any (g.viejas);
    perform set_config('mx_bandeja.escribe', '', true);
    for x in select y from jsonb_array_elements(v_plan) y where y->>'que' = 'una' and y->>'nueva' = g.nueva order by y->>'clave' loop
      v_out := v_out || jsonb_build_object('que', case when a.n > 1 then 'juntada' else 'pasada' end, 'vieja', x->>'clave',
                                           'nombre_vieja', x->>'nombre', 'solo_antes', (x->>'solo')::boolean,
                                           'nueva', g.nueva, 'nombre_nueva', g.nombre, 'solo', a.solo, 'veces', a.veces,
                                           'texto', (select bm.texto from bandeja_memoria bm where bm.clave = g.nueva));
    end loop;
  end loop;
  return v_out;
end $r16$;
-- <<< mx_r16_pasar

-- ---------------------------------------------------------------------
-- 3 · HACERLO Y COMPROBARLO (todo lo pegado va junto: si algo no sale como
--     se espera, para con MX000 y no queda nada hecho).
-- ---------------------------------------------------------------------
do $$
declare
  c_no    constant text := 'El arreglo del 18-dic («lo que recuerdas, con su nombre de ahora») NO se aplicó, no se tocó nada: ';
  v_filas text[] := '{}';
  v_res   jsonb;
  v_ant   jsonb := current_setting('mx_r16.antes', true)::jsonb;
  v_x     text;
  v_t     text;
  g       record;
  x       jsonb;
  v_pas   int;      -- reglas de antes que se pasaron
  v_nue   int;      -- reglas con su nombre de ahora que quedaron
  v_nsol  int;      -- de ellas, las que entran solas
  v_psol  int;      -- de las de antes que se pasaron, las que entraban solas
  v_que   int;      -- las que se quedan como estaban
  v_ya    int;      -- las que ya se habían pasado (de un pegado anterior)
  v_esp   int := 0; -- cargos que esperan de los comercios que quedan entrando solos
  v_solo  constant text := 'lo siguiente sigue entrando solo';
  v_prop  constant text := 'como antes, no entra solo (te lo propongo y tú tocas «Así es»)';
begin
  if v_ant is null then
    raise exception using errcode = 'MX000', message = c_no || 'no corrió la primera parte. Pega el archivo entero, sin cortar, y ejecútalo de una vez.';
  end if;
  -- lo que ya se pasó en un pegado anterior (para decirlo)
  select count(*), string_agg(format('«%s» → «%s»', b.nombre, substring(b.texto from '\[pasada al nombre de ahora «(.*)»\]$')), ', ' order by b.clave)
    into v_ya, v_t
    from public.bandeja_memoria b
   where not b.activa and b.clave like 'C:%' and b.texto ~ '\[pasada al nombre de ahora «.*»\]$';

  v_res := pg_temp.mx_r16_pasar(null);

  select count(*) filter (where y->>'que' in ('pasada', 'juntada')),
         count(distinct y->>'nueva') filter (where y->>'que' in ('pasada', 'juntada')),
         count(distinct y->>'nueva') filter (where y->>'que' in ('pasada', 'juntada') and (y->>'solo')::boolean),
         count(*) filter (where y->>'que' in ('pasada', 'juntada') and (y->>'solo_antes')::boolean),
         count(*) filter (where y->>'que' not in ('pasada', 'juntada'))
    into v_pas, v_nue, v_nsol, v_psol, v_que
    from jsonb_array_elements(v_res) y;

  -- COMPROBAR, regla por regla: la de ahora está, activa, dice lo mismo que las de antes, entra sola solo si todas entraban
  -- solas y lleva sus veces; y las de antes quedaron dadas de baja
  select string_agg(t.nueva, ', ') into v_x
    from (select y->>'nueva' as nueva, bool_and((y->>'solo_antes')::boolean) as s, array_agg(y->>'vieja') as vs
            from jsonb_array_elements(v_res) y
           where y->>'que' in ('pasada', 'juntada')
           group by 1) t
   where not exists (select 1 from public.bandeja_memoria n
                      where n.clave = t.nueva and n.activa and n.solo = t.s and (n.solo_desde is not null) = t.s
                        and n.veces = (select sum(o.veces) from public.bandeja_memoria o where o.clave = any (t.vs))
                        and (select count(*) from public.bandeja_memoria o where o.clave = any (t.vs)) = cardinality(t.vs)
                        and not exists (select 1 from public.bandeja_memoria o
                                         where o.clave = any (t.vs) and (o.activa or o.solo or o.accion <> n.accion or o.datos <> n.datos)));
  if v_x is not null then
    raise exception using errcode = 'MX000', message = c_no || format('alguna regla no quedó como debe con su nombre de ahora (%s). Avisa.', left(v_x, 300));
  end if;
  -- y en conjunto: ni una regla de más ni de menos, ninguna que entre sola sin que entrara antes, las mismas veces, y nada
  -- que diga algo que antes no decía ninguna
  select concat_ws(', ',
           case when n.filas <> (v_ant->>'filas')::int + v_nue then format('hay %s cosas recordadas y debían ser %s', n.filas, (v_ant->>'filas')::int + v_nue) end,
           case when n.activas <> (v_ant->>'activas')::int - v_pas + v_nue then format('%s activas y debían ser %s', n.activas, (v_ant->>'activas')::int - v_pas + v_nue) end,
           case when n.solas <> (v_ant->>'solas')::int - v_psol + v_nsol or v_nsol > v_psol
                then format('%s entran solas y debían ser %s', n.solas, (v_ant->>'solas')::int - v_psol + v_nsol) end,
           case when n.veces <> (v_ant->>'veces')::bigint then 'las veces no suman lo mismo' end,
           case when not ((v_ant->'dicen') @> n.dicen) then 'alguna regla dice algo que antes no decía ninguna' end)
    into v_x
    from (select count(*)::int as filas, (count(*) filter (where b.activa))::int as activas, (count(*) filter (where b.activa and b.solo))::int as solas,
                 coalesce(sum(b.veces) filter (where b.activa), 0)::bigint as veces,
                 coalesce(jsonb_agg(distinct b.accion || ' ' || b.datos::text) filter (where b.activa), '[]'::jsonb) as dicen
            from public.bandeja_memoria b) n;
  if nullif(v_x, '') is not null then
    raise exception using errcode = 'MX000', message = c_no || format('lo recordado no quedó como debe (%s). Avisa.', v_x);
  end if;

  -- LAS FILAS. Primero, el resumen
  v_filas := v_filas || (case
    when v_pas = 0 and v_ya > 0
      then format('ok: ya estaba hecho: %s que ya %s a su nombre de ahora en un pegado anterior (%s). Esta vez no cambió nada',
                  case when v_ya = 1 then '1 regla' else v_ya || ' reglas' end, case when v_ya = 1 then 'se pasó' else 'se pasaron' end, left(v_t, 700))
    when v_pas = 0 and v_que = 0
      then 'ok: ninguna de las cosas que recuerdas de un comercio está guardada con un nombre de los de antes: no había nada que pasar'
    when v_pas = 0
      then 'ok: no se pasó ninguna regla a su nombre de ahora (abajo, cuáles se quedan como estaban y por qué)'
    else format('ok: %s de las cosas que recuerdas %s a su nombre de ahora%s%s',
                v_pas, case when v_pas = 1 then 'pasó' else 'pasaron' end,
                case when v_nue < v_pas then format(' (quedan en %s, porque algunas eran el mismo comercio)', v_nue) else '' end,
                case when v_nsol = 0 then '; ninguna era de las que entran solas'
                     when v_nsol = 1 then '; 1 de ellas sigue entrando sola'
                     else format('; %s de ellas siguen entrando solas', v_nsol) end) end)::text;
  -- una fila por cada regla que queda con su nombre de ahora
  for g in select y->>'nueva' as nueva, min(y->>'nombre_nueva') as nombre, min(y->>'texto') as texto, bool_and((y->>'solo')::boolean) as solo,
                  bool_or((y->>'solo_antes')::boolean) as alguna, count(*) as n,
                  string_agg('«' || (y->>'nombre_vieja') || '»', ' y ' order by y->>'vieja') as viejas,
                  string_agg('«' || (y->>'nombre_vieja') || '»', ' y ' order by y->>'vieja') filter (where not (y->>'solo_antes')::boolean) as las_no
             from jsonb_array_elements(v_res) y
            where y->>'que' in ('pasada', 'juntada')
            group by 1 order by 1 loop
    v_filas := v_filas || (case
      when g.n = 1
        then format('ok: %s ahora se llama «%s»: dice lo mismo que decía (%s)%s', g.viejas, g.nombre, g.texto,
                    case when g.solo then ' y ' || v_solo else '; ' || v_prop end)
      else format('ok: %s son hoy el mismo comercio y decían lo mismo: quedan en una sola, «%s» (%s), con las veces de todas; %s', g.viejas, g.nombre, g.texto,
                  case when g.solo then v_solo
                       when g.alguna then format('OJO, NO entra solo, porque %s no entraba solo: si quieres que entre solo, márcalo en la Bandeja, en «Lo que recuerdo»', g.las_no)
                       else v_prop end) end)::text;
  end loop;
  -- y una por cada una que se queda como estaba, con su porqué
  for x in select y from jsonb_array_elements(v_res) y where y->>'que' = 'ya_hay' order by y->>'vieja' loop
    v_filas := v_filas || format('ok: OJO, «%s»%s NO se pasó: ya tienes otra regla con el nombre de ahora, «%s»%s, que %s. %s',
      x->>'nombre_vieja', case when (x->>'solo_antes')::boolean then ' (entraba sola)' else '' end, x->>'nombre_nueva',
      case when not (x->>'hay_activa')::boolean then ' (la olvidaste: está dada de baja)' else '' end,
      case when (x->>'igual')::boolean then 'dice lo mismo' else format('dice otra cosa (%s; la de antes decía: %s)', x->>'hay_texto', x->>'texto') end
        || case when not (x->>'hay_activa')::boolean then ''
                when (x->>'hay_solo')::boolean then ' y entra sola'
                else case when (x->>'igual')::boolean then ' pero' else ' y' end || ' no entra sola' end,
      case when not (x->>'hay_activa')::boolean
             then format('No se tocó ninguna de las dos: la próxima vez que contestes un cargo de «%s» queda guardado lo que digas.', x->>'nombre_nueva')
           when not (x->>'igual')::boolean
             then format('Manda la de «%s», y no se tocó. Si la buena era la de antes, contesta otra vez un cargo de «%s» con lo que decía; la de «%s» ya no se aplica y la puedes olvidar en la Bandeja, en «Lo que recuerdo».',
                         x->>'nombre_nueva', x->>'nombre_nueva', x->>'nombre_vieja')
           when (x->>'solo_antes')::boolean and not (x->>'hay_solo')::boolean
             then format('Manda la de «%s», y no se tocó. Si quieres que lo de «%s» entre solo, márcalo tú en la Bandeja, en «Lo que recuerdo»; la de «%s» ya no se aplica y la puedes olvidar ahí mismo.',
                         x->>'nombre_nueva', x->>'nombre_nueva', x->>'nombre_vieja')
           else format('Manda la de «%s», y no se tocó; la de «%s» ya no se aplica y la puedes olvidar en la Bandeja, en «Lo que recuerdo».',
                       x->>'nombre_nueva', x->>'nombre_vieja') end)::text;
  end loop;
  for g in select y->>'nueva' as nueva, min(y->>'nombre_nueva') as nombre,
                  string_agg(format('«%s» (%s)', y->>'nombre_vieja', y->>'texto'), ' y ' order by y->>'vieja') as viejas
             from jsonb_array_elements(v_res) y
            where y->>'que' = 'distintas'
            group by 1 order by 1 loop
    v_filas := v_filas || format('ok: OJO, %s son hoy el mismo comercio («%s») pero dicen cosas distintas: NO se pasó ninguna ni se juntaron, y siguen sin aplicarse. '
                                 'La próxima vez que contestes un cargo de «%s» queda guardado lo que digas.', g.viejas, g.nombre, g.nombre)::text;
  end loop;
  for x in select y from jsonb_array_elements(v_res) y where y->>'que' in ('varias', 'otra', 'sin_pista') order by y->>'vieja' loop
    v_filas := v_filas || format('ok: OJO, «%s»%s NO se pasó: %s. Se queda como está, sin aplicarse; la próxima vez que contestes un cargo de ese comercio queda guardado con su nombre de ahora.',
      x->>'nombre_vieja', case when (x->>'solo_antes')::boolean then ' (entraba sola)' else '' end,
      case x->>'que'
        when 'varias' then format('los cargos con que la usaste salen hoy con más de un nombre (%s), y no se sabe cuál es el suyo', left(x->>'destinos', 200))
        when 'otra' then 'los cargos con que la usaste ya no salen hoy como un comercio con otro nombre'
        else 'tiene un nombre de los de antes, pero no hay ningún cargo registrado con ella con que saber su nombre de ahora' end)::text;
  end loop;

  -- NADA DE LO DEMÁS CAMBIÓ
  execute current_setting('mx_r16.foto_sql') into v_x;
  if current_setting('mx_r16.foto', true) is distinct from v_x then
    raise exception using errcode = 'MX000',
      message = c_no || 'algo de lo guardado cambió mientras se pegaba (un movimiento, un asiento, lo ya contestado). Pégalo otra vez con la app cerrada.';
  end if;
  v_filas := v_filas || 'ok: nada se registró al pegar: los movimientos del banco, los asientos, lo ya contestado, las propuestas de la IA y lo que recuerdas de un Zelle o de un depósito siguen como estaban; y ninguna regla dice otra cosa que antes'::text;
  select count(*) filter (where b.activa), count(*) filter (where b.activa and b.solo) into v_pas, v_psol from public.bandeja_memoria b;
  select count(*) into v_que from jsonb_array_elements(v_res) y where y->>'que' not in ('pasada', 'juntada') and (y->>'solo_antes')::boolean;
  v_filas := v_filas || format('ok: la Bandeja recuerda %s cosas (antes de pegar, %s); %s tienen «que entre solo» (antes, %s)%s', v_pas, v_ant->>'activas', v_psol,
                               v_ant->>'solas',
                               case when v_que = 0 then ''
                                    else format(': de ellas, %s con un nombre de los de antes, que no %s (arriba, en %s «OJO», por qué)',
                                                v_que, case when v_que = 1 then 'se aplica' else 'se aplican' end,
                                                case when v_que = 1 then 'su fila' else 'sus filas' end) end)::text;
  -- los cuadres de la Bandeja: los mismos que antes de pegar (si alguno ya estaba en rojo, no es de este arreglo)
  select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') into v_x
    from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok;
  if v_x is distinct from current_setting('mx_r16.cuadres', true) then
    raise exception using errcode = 'MX000',
      message = c_no || format('algún cuadre de la Bandeja cambió al pegarlo (antes en rojo: %s; después: %s).',
                               coalesce(nullif(current_setting('mx_r16.cuadres', true), ''), 'ninguno'), coalesce(nullif(v_x, ''), 'ninguno'));
  end if;
  v_filas := v_filas || case when v_x = '' then 'ok: los cuadres de la Bandeja, en verde'
    else 'ok: los cuadres de la Bandeja están igual que antes de pegar. OJO, no es de este arreglo y ya estaba así: en rojo, ' || v_x end::text;
  -- los cargos que esperan de los comercios que quedan entrando solos (no entran ahora)
  if v_nsol > 0 then
    select count(*) into v_esp
      from public.movimientos_banco mb
     where mb.estado = 'pendiente' and mb.monto < 0
       and public.fn_bandeja_contraparte(mb.desc_norm, mb.memo, mb.monto, mb.tipo_banco, mb.cheque)->>'clave'
           in (select y->>'nueva' from jsonb_array_elements(v_res) y where y->>'que' in ('pasada', 'juntada') and (y->>'solo')::boolean);
  end if;
  v_filas := v_filas || ('ok: listo. No hay que tocar nada más'
    || case when v_esp > 0
            then format(': al pegar no entró nada. De los comercios que siguen entrando solos %s en la Bandeja: %s después de que dijeras «que entre solo» %s como siempre, la próxima vez que abras la Bandeja; %s',
                        case when v_esp = 1 then 'espera 1 cargo' else 'esperan ' || v_esp || ' cargos' end,
                        case when v_esp = 1 then 'si llegó' else 'los que llegaron' end, case when v_esp = 1 then 'entra' else 'entran' end,
                        case when v_esp = 1 then 'si esperaba de antes, se queda para ti' else 'los que esperaban de antes se quedan para ti' end)
            else '' end)::text;
  perform set_config('mx_r16.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- (la rutina era solo para este pegado)
drop function pg_temp.mx_r16_pasar(text);

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_r16.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
