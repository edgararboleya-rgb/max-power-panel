-- =====================================================================
-- Arreglo C-F35 (14-dic-2026): EL MISMO CARGO QUE LLEGA POR PLAID Y POR
-- EL ESTADO DE CUENTA DEL BANCO (el archivo o un CSV), CON OTRO TEXTO.
-- Para la base de Supabase, con el banco de la marca 2026120901 (el del
-- lote de diciembre, con el arreglo del 9-dic del freno del prestamista).
-- Se pega ENTERO en el SQL Editor y se ejecuta (Run) de una vez. Pegarlo
-- dos veces no cambia nada: la segunda vez dice «ya tenía».
--
-- POR QUÉ. Plaid y el banco no escriben igual el mismo cargo («Mascotin»
-- de un lado, «MASCOTIN SEGURO 800 …» del otro) y lo fechan con uno a
-- tres días de diferencia. Al entrar, la base ya marca «posible
-- duplicado» al que llega segundo si hay uno del otro lado con el mismo
-- monto a 3 días o menos, diga lo que diga, y ese cargo espera tu
-- respuesta («¿es el mismo?»). Lo que fallaba era DE CUÁL lo marcaba:
-- con dos cargos del mismo monto y los mismos días (un peaje y un seguro
-- de 25.17, por ejemplo), los dos de Plaid quedaban marcados del MISMO
-- cargo del banco. Al contestar «no es el mismo» en el que no era, el otro
-- cargo quedaba contado dos veces. Y si los dos llegaban en la MISMA carga
-- (Plaid manda todo lo nuevo de una cuenta junto), el segundo entraba sin
-- marca. Y dos cargos del mismo monto de un mismo CSV, en dos cargas
-- distintas (dos tiendas, dos personas), se marcaban como si fueran uno.
-- Y cuando Plaid QUITA un cargo y lo manda otra vez con otro número (pasa
-- cuando el banco corrige un cargo o le cambia el número), el que se quitó
-- seguía contando como gemelo: el reemplazo podía quedar marcado de uno
-- que ya no existe, y decir «es el mismo» dejaba el cargo fuera de la
-- contabilidad. Y si antes de quitarlo Plaid lo había corregido (el mismo
-- cargo con otra fecha u otro monto, que entra como una segunda fila
-- marcada de la primera), esa corrección se quedaba viva, de un cargo que
-- ya no existe.
--
-- QUÉ HACE: lo mismo que deja la c6-banco.sql de hoy (marca 2026121403),
-- sin volver a pegarla entera.
--   1. Al entrar un cargo, primero busca su gemelo DEL OTRO LADO (Plaid
--      contra el banco), con el mismo monto a 3 días o menos y diga lo
--      que diga, y si hay uno, siempre lo marca de alguno: entre varios,
--      el que comparte palabras con su texto, después el que todavía no
--      tiene gemelo, y después el más cercano. Si el único que hay ya
--      tiene un gemelo (propuesto y sin contestar, tomado por otro cargo
--      de la misma carga, o, si lo que llega es el estado de cuenta, uno
--      que dijiste que es el mismo), lo marca de él igual: la propuesta
--      puede ser la equivocada, y el estado de cuenta puede traer otra
--      vez, con otra fecha u otro texto, un cargo que ya contestaste. Así
--      el cargo nunca queda dos veces sin nada que preguntar.
--   2. Lo que Plaid quitó (en una carga de antes o en esta misma) ya no
--      es gemelo de nadie ni ocupa al suyo. Si Plaid quita un cargo que
--      ya habías contestado «es el mismo» y lo manda otra vez con otro
--      número, el nuevo queda marcado del mismo cargo del banco y te lo
--      pregunta otra vez. El reemplazo de un cargo que se quita en la
--      misma carga entra limpio, sin marca del que se va. Y un cargo del
--      banco con la misma fecha, monto y texto que uno que Plaid quitó ya
--      no se da por repetido: entra.
--      Si Plaid había corregido ese cargo antes de quitarlo, la corrección
--      que todavía esperaba se va con él (queda ignorada con su motivo). La
--      que ya habías registrado no se va: sigue contando, y el cargo que
--      Plaid mande en su lugar entra marcado «posible duplicado» de ella
--      (di que es el mismo y cuenta una vez; la carga te lo dice). Y lo
--      que Plaid manda con otro número ya no se junta en silencio con una
--      corrección: entra como un cargo aparte.
--      Y un caso que solo se puede avisar: si Plaid manda el reemplazo
--      ANTES de quitar el cargo que ya habías contestado «es el mismo», el
--      reemplazo entra sin marca (en ese momento el otro seguía ahí); al
--      quitarse después, la carga te AVISA de que ese cargo puede estar
--      contando dos veces, y cuál es.
--      Y el caso al revés, que también se avisa: Plaid trajo el cargo
--      primero, dijiste que el del banco era el mismo (ese quedó
--      ignorado), y Plaid quita el suyo sin mandar otro en su lugar. El
--      cargo se quedaría fuera de la contabilidad sin que nada lo dijera:
--      la carga te AVISA, con los dos, y te dice cómo volver a poner el
--      del banco.
--   3. «Es el mismo» que uno que Plaid quitó no se deja decir: te dice
--      que ese ya no cuenta y que el que vale es el que tienes delante
--      (si no, el cargo se quedaría fuera de la contabilidad). Salvo que
--      el que tienes delante sea la corrección de ese mismo cargo: ahí
--      «es el mismo» es la respuesta buena, y se deja.
--   4. Dos cargos del mismo monto de un mismo CSV ya no se marcan: entran
--      los dos y la carga lo avisa, por si fuera el mismo.
--   5. Lo de antes del corte sigue entrando ignorado (está en la
--      apertura); si el otro lado ya trae uno del mismo monto a 3 días o
--      menos después del corte, la carga lo avisa.
--   6. Nada se ignora ni se borra solo: la marca solo hace esperar al
--      cargo (no se registra por ningún camino) hasta que tú dices si es
--      el mismo, como siempre.
--   7. La marca del banco sube a 2026121403 y sus huellas (y las del
--      libro, si hiciera falta) se sellan otra vez.
--   No toca ninguna tabla, vista ni permiso, ni nada de lo guardado: los
--   movimientos, sus marcas, los asientos y los préstamos quedan como
--   estaban.
--
-- LO QUE YA ENTRÓ NO SE VUELVE A MARCAR: la marca es parte de lo que dijo
-- cada carga, la base no deja cambiarla después, y su revisión compara
-- cuántas marcó cada carga. El banco que tienes hoy (2026120901) marcaba
-- de alguno casi siempre, pero no en dos casos, y esos pares pueden estar
-- ya en la base, contando dos veces: el segundo cargo del mismo monto de
-- una misma carga cuando el primero se llevó al único parecido, y lo de
-- antes del corte. Para VERLOS está la consulta
-- docs/conta/consultas/2026-12-14-duplicados-csv-plaid.sql (solo lee):
-- revisa UNO POR UNO los que salgan «marcado de OTRO», «SIN LIGAR» o
-- «antes del corte», y decide en la Bandeja (si es el mismo cargo, ignora
-- uno con su motivo). Si salen muchos en «otra cuenta» (el CSV de una
-- tarjeta cargado a otra cuenta que su Plaid), avisa antes de tocar nada.
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera: el banco de la
-- marca 2026120901 (o ya de la 2026121403, si se pega otra vez), sus
-- huellas y las del libro como las dejó su último pegado, y sus
-- protecciones en verde. Si no, se para con un error («NO se aplicó, no
-- se tocó nada»), y dice qué pegar antes. AL FINAL lo comprueba en la base
-- con una cuenta de prueba (unas cargas del banco y de Plaid que se
-- deshacen al momento: no queda nada) y enseña filas que empiezan por
-- «ok:»; si algo no sale como se espera, se para con un error y no queda
-- nada hecho.
--
-- DESPUÉS: en Contabilidad → Bandeja, toca «Casar otra vez» una vez (con la
-- marca nueva lo pendiente se vuelve a proponer, como en cada pegado del
-- banco; lo que se propone no cambia).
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
  v_src text;
  v_dup text;
begin
  if to_regprocedure('public.fn_banco_version()') is null
     or to_regprocedure('public.fn_banco_importar_interno(text,text,text,text,text,text,jsonb,integer,boolean)') is null
     or to_regprocedure('public.fn_banco_importar_filas(jsonb)') is null or to_regprocedure('public.fn_banco_huellas()') is null
     or to_regprocedure('public.fn_banco_duplicado(uuid,boolean,text)') is null
     or to_regprocedure('public.fn_banco_huellas_calcular()') is null or to_regprocedure('public.fn_banco_huellas_sellar()') is null
     or to_regprocedure('public.fn_banco_control(text,text[])') is null or to_regprocedure('public.fn_puente_corte()') is null
     or to_regprocedure('public.fn_libro_huellas()') is null or to_regprocedure('public.fn_libro_huellas_calcular()') is null
     or to_regprocedure('public.fn_libro_huellas_sellar(text)') is null or to_regprocedure('public.fn_verificar_cadena()') is null then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F35 NO se aplicó, no se tocó nada: esta base no tiene el banco (c6-banco.sql) pegado.';
  end if;
  v_ver := public.fn_banco_version();
  if v_ver is distinct from 2026120901 and v_ver is distinct from 2026121403 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F35 NO se aplicó, no se tocó nada: es para el banco de la marca 2026120901 (el del lote de '
                       'diciembre, con el freno del prestamista del 9-dic), y esta base tiene el de la %s. %s', v_ver,
                       case when v_ver > 2026121403 then 'Ese banco ya trae este arreglo: no hace falta pegarlo.'
                            when v_ver in (2026121401, 2026121402)
                            then 'Esa es la de un borrador de este mismo arreglo, que no debía llegar a producción: pega la '
                                 'c6-banco.sql de hoy, entera (o sus tres partes, en orden).'
                            when v_ver = 2026120301 then 'Antes va el arreglo del freno del prestamista, '
                                                         'docs/conta/arreglos/2026-12-09-freno-banco.sql, y después este (o la '
                                                         'c6-banco.sql de hoy, entera o en sus tres partes, en vez de los dos).'
                            else 'Pega la c6-banco.sql de hoy, entera (o sus tres partes, en orden).' end);
  end if;
  -- (la función de hoy, o ya la de este arreglo: nada más encima)
  select p.prosrc into v_src from pg_proc p
   where p.oid = to_regprocedure('public.fn_banco_importar_interno(text,text,text,text,text,text,jsonb,integer,boolean)');
  if (v_ver = 2026120901) is distinct from (v_src !~ 'C-F35') then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F35 NO se aplicó, no se tocó nada: la marca del banco es %s pero su importación %s lo de este '
                       'arreglo: no es lo que deja ninguno de sus archivos. Pega la c6-banco.sql de hoy, entera.',
                       v_ver, case when v_src ~ 'C-F35' then 'ya trae' else 'no trae' end);
  end if;
  -- (un borrador de este mismo arreglo, con la misma marca, daba por seguro
  -- el gemelo de Plaid que Plaid ya había quitado; otro dejaba viva la
  -- corrección de un cargo que Plaid quita; y otro se llevaba también la
  -- corrección ya registrada: no son lo de hoy. Y la otra función, la de
  -- «es el mismo»: la de antes, o ya la de hoy.)
  select p.prosrc into v_dup from pg_proc p where p.oid = to_regprocedure('public.fn_banco_duplicado(uuid,boolean,text)');
  if (v_ver = 2026121403 and (v_src !~ 'v_quita' or v_dup !~ 'C-F35' or v_src !~ 'v_nrem' or v_dup !~ 'MISMA TRANSACCIÓN'
                              or v_src !~ 'v_nfue'))
     or (v_ver = 2026120901 and v_dup ~ 'C-F35') then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F35 NO se aplicó, no se tocó nada: la marca del banco es %s, pero lo que tiene no es ni el banco de '
                       'antes ni el de este arreglo (%s). Pega la c6-banco.sql de hoy, entera (o sus tres partes, en orden).', v_ver,
                       case when v_ver = 2026121403 then 'es un borrador de este mismo arreglo, que no debía llegar a producción'
                            else 'ya trae una parte de este arreglo' end);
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
      message = format('El arreglo C-F35 NO se aplicó, no se tocó nada: algo del banco cambió desde su último pegado, y este arreglo '
                       'lo daría por bueno. Avisa antes de pegar nada (para quien lo revise, lo que cambió: %s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c
   where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F35 NO se aplicó, no se tocó nada: las protecciones del banco no están en verde, y eso va antes '
                       '(o pega la c6-banco.sql de hoy, entera). Lo que dicen: %s', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  -- (las huellas del libro, como las selló su último pegado: si el libro
  -- vigilara esta función del banco, este arreglo las vuelve a sellar, y
  -- encima de algo cambiado lo daría por bueno)
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
    full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
           on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F35 NO se aplicó, no se tocó nada: algo del libro cambió desde su último pegado, y este arreglo '
                       'lo daría por bueno. Avisa antes de pegar nada (para quien lo revise, lo que cambió: %s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle::text into v_ok, v_det from public.fn_verificar_cadena() c where c.control = 'triggers';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F35 NO se aplicó, no se tocó nada: las protecciones del libro no están en verde, y eso va antes. '
                       'Avisa antes de pegar nada (lo que dicen: %s).', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  -- (para decir al final si esto ya estaba puesto, y que nada de lo guardado cambió)
  perform set_config('mx_cf35.antes', v_ver::text, true);
  perform set_config('mx_cf35.foto', (select md5(concat_ws('|',
            (select count(*) || ':' || coalesce(md5(string_agg(md5(concat_ws('~', m.id, m.estado, m.asiento_id, m.casado_regla, m.estado_motivo, m.posible_duplicado_de, m.duplicado, md5(coalesce(m.propuesta::text, '')))), '' order by m.id)), '') from public.movimientos_banco m),
            (select count(*) from public.archivos_banco),
            (select count(*) || ':' || coalesce(max(a.cadena_pos), 0) from public.asientos a),
            (select count(*) from public.asiento_lineas),
            (select count(*) || ':' || coalesce(md5(string_agg(md5(to_jsonb(p)::text), '' order by p.id)), '') from public.prestamos p)))), true);
end $$;

-- ---------------------------------------------------------------------
-- 2 · LA FUNCIÓN DE LA IMPORTACIÓN: la de la c6-banco.sql de hoy
--     (fn_banco_importar_interno, de su sección 3), tal cual. Por cada fila que entra decide si es
--     repetida, nueva o «posible duplicado» de otra (ver la cabecera de la
--     sección 3 de c6-banco.sql, el paso 3, y «C-F35»). No es de la API:
--     la llaman fn_banco_importar_ofx y fn_banco_importar_filas.
-- ---------------------------------------------------------------------
create or replace function public.fn_banco_importar_interno(p_cuenta text, p_origen text, p_formato text, p_nombre text,
                                                           p_texto text, p_sha text, p_leido jsonb, p_fuera int default 0,
                                                           p_confirmada boolean default false)
returns jsonb
language plpgsql
set search_path = public, pg_temp
-- (Cada fila se decide con búsquedas por índice. Sin esto, con las
-- estadísticas de una tabla recién vaciada o nunca analizada, el planificador
-- elegía recorrer la tabla entera en cada fila, y un archivo de 3.000
-- tardaba 15 s en vez de uno.)
set enable_seqscan = off
as $$
declare
  v_arch    uuid := gen_random_uuid();
  v_corte   date := fn_puente_corte();
  v_u4      text := fn_banco_limpio(p_leido->>'ultimos4');
  v_dec     jsonb[] := '{}';
  v_i       int := 0;
  v_usados  uuid[] := '{}';
  v_seguros uuid[] := '{}';
  v_quita   uuid[] := '{}';
  v_mm      movimientos_banco;
  v_m       uuid;
  v_dup     uuid;
  v_reusa   boolean;
  v_porid   text;
  v_gasta   boolean;
  v_estado  text;
  v_motivo  text;
  v_nuevo   int := 0;
  v_rep     int := 0;
  v_posib   int := 0;
  v_antes   int := 0;
  v_cero    int := 0;
  v_reus    int := 0;
  v_reus_tx text[] := '{}';
  v_rdup    int := 0;
  v_rdup_tx text[] := '{}';
  v_par     int := 0;
  v_par_tx  text[] := '{}';
  v_vcor    int := 0;
  v_vcor_tx text[] := '{}';
  v_ncor    int := 0;
  v_cor_tx  text[] := '{}';
  v_nquit   int := 0;
  v_quit_tx text[] := '{}';
  v_cp      movimientos_banco;
  v_nrem    int := 0;
  v_rem_tx  text[] := '{}';
  v_nfue    int := 0;
  v_fue_tx  text[] := '{}';
  v_leidas  int := 0;
  v_avisos  jsonb := coalesce(p_leido->'avisos', '[]'::jsonb);
  v_iguales jsonb;
  v_ult     date;
  v_q       jsonb;
  v_qm      movimientos_banco;
  v_qtx     text;
  v_quitar  jsonb := '[]'::jsonb;
  v_saldo   numeric := nullif(p_leido->>'saldo', '')::numeric;
  v_salal   date := nullif(p_leido->>'saldo_al', '')::date;
  v_otros   text;
  r         record;
begin
  -- (C-F35, tercera ronda) LO QUE ESTA CARGA QUITA (lo que Plaid manda en
  -- «removed», o el CORRECTACTION DELETE del banco: p_leido->'borradas') se
  -- sabe ANTES de decidir sus filas: lo que se quita ya no es gemelo de
  -- nadie, y lo normal es que Plaid quite un cargo y mande su reemplazo, con
  -- otro id, en la misma carga. (Se quita al final, como siempre; aquí solo
  -- se apunta cuáles son.)
  -- (C-F35, cuarta ronda) Y CON ÉL, SUS COPIAS. Cuando Plaid corrige la fecha
  -- o el monto de un cargo que ya entró («modified»: el mismo id), la
  -- corrección entra como otra fila, marcada «posible duplicado» de la que
  -- ya estaba, con ese mismo id escrito pero sin id propio en sus ids (paso
  -- 1). Es la MISMA transacción de Plaid: si Plaid quita ese id, se van las
  -- dos. Antes solo se quitaba la primera, y la copia se quedaba viva,
  -- esperando una respuesta que ya no tenía sentido (y el freno de «es el
  -- mismo» mandaba decir que no: el cargo contaba dos veces). La copia que
  -- ya tiene un id propio (otra transacción de Plaid se juntó con ella, con
  -- el banco de antes) no se va: es esa otra.
  -- (C-F35, quinta ronda) SOLO LA COPIA QUE ESPERA. La copia que Edgar ya
  -- REGISTRÓ (dijo «no es el mismo», ignoró el cargo viejo y clasificó la
  -- corrección, como manda el aviso de la carga) no se va: sigue contando,
  -- así que SIGUE SIENDO el gemelo de lo que llegue. El borrador de la
  -- cuarta ronda la apuntaba aquí también: el reemplazo que Plaid manda con
  -- otro id en la misma carga entraba SIN marca (3 b no mira lo que se
  -- quita, y el paso 2 ya no junta dos ids de Plaid) y la copia seguía
  -- registrada: el cargo, dos veces, sin nada que preguntar (el banco de
  -- producción juntaba el reemplazo con ella o lo marcaba de ella). Ahora
  -- el reemplazo entra MARCADO de la copia registrada, y Edgar dice que es
  -- el mismo: cuenta una vez.
  select coalesce(array_agg(z.id), '{}') into v_quita
    from (select i.movimiento_id as id
            from jsonb_array_elements(coalesce(p_leido->'borradas', '[]'::jsonb)) x
            join movimientos_banco_ids i on i.cuenta = p_cuenta and i.origen = p_origen and i.id_externo = x->>'corrige'
          union
          select c.id
            from jsonb_array_elements(coalesce(p_leido->'borradas', '[]'::jsonb)) x
            join movimientos_banco_ids i on i.cuenta = p_cuenta and i.origen = p_origen and i.id_externo = x->>'corrige'
            join movimientos_banco c on c.posible_duplicado_de = i.movimiento_id
           where p_origen = 'plaid' and c.cuenta = p_cuenta and c.origen = 'plaid' and c.id_externo = x->>'corrige'
             and c.estado = 'pendiente'
             and not exists (select 1 from movimientos_banco_ids j where j.movimiento_id = c.id)) z;
  -- Primero se decide todo (sin escribir): el archivo es inmutable y entra
  -- de una vez con sus cuentas; después sus movimientos, todos juntos.
  for r in
    with f as (
      select t.o as ord, coalesce((t.x->>'n')::int, t.o::int) as n, (t.x->>'fecha')::date as fecha,
             nullif(t.x->>'fecha_transaccion', '')::date as fu, (t.x->>'monto')::numeric as monto,
             upper(fn_banco_limpio(t.x->>'tipo')) as tipo, fn_banco_limpio(t.x->>'cheque') as cheque,
             fn_banco_limpio(t.x->>'descripcion') as descripcion, fn_banco_limpio(t.x->>'memo') as memo,
             fn_banco_norm(coalesce(fn_banco_limpio(t.x->>'descripcion'), fn_banco_limpio(t.x->>'memo'))) as dn,
             fn_banco_limpio(t.x->>'id') as ext, fn_banco_limpio(t.x->>'corrige') as corrige
        from jsonb_array_elements(coalesce(p_leido->'filas', '[]'::jsonb)) with ordinality as t(x, o))
    select f.*,
           case when f.ext is not null then first_value(f.ord) over w end as primera,
           first_value(f.fecha) over w as p_fecha, first_value(f.monto) over w as p_monto, first_value(f.dn) over w as p_dn
      from f
    window w as (partition by f.ext order by f.ord)
     order by f.ord
  loop
    v_leidas := v_leidas + 1;
    v_m := null;
    v_dup := null;
    v_reusa := false;
    v_porid := null;
    v_gasta := true;
    -- 0. su id ya salió antes en este mismo archivo
    if r.primera is not null and r.primera < r.ord then
      if r.p_fecha = r.fecha and r.p_monto = r.monto and r.p_dn = r.dn then
        v_rep := v_rep + 1;
        continue;
      end if;
      v_reusa := true;
    end if;
    -- 1. su id ya está (en la base). (Por su llave, primero el id y después
    -- el movimiento: con un join, y la tabla con las estadísticas de vacía,
    -- el planificador recorría todos los ids de la cuenta en cada fila. Por
    -- lo mismo, abajo, las ventanas de fecha van como rangos y el monto
    -- fuera del «o»: cada búsqueda, por índice.)
    if r.ext is not null and not v_reusa then
      select m.* into v_mm
        from movimientos_banco m
       where m.id = (select i.movimiento_id from movimientos_banco_ids i
                      where i.cuenta = p_cuenta and i.origen = p_origen and i.id_externo = r.ext);
      if found then
        if v_mm.fecha = r.fecha and v_mm.monto = r.monto and (p_origen = 'plaid' or v_mm.desc_norm = r.dn) then
          v_m := v_mm.id;
        else
          -- ¿el que ya entró antes con ese mismo id reutilizado?
          select m.id into v_m
            from movimientos_banco m
           where m.cuenta = p_cuenta and m.origen = p_origen and m.id_externo = r.ext and m.fecha = r.fecha and m.monto = r.monto
             and (p_origen = 'plaid' or m.desc_norm = r.dn)
             and not (m.id = any (v_usados))
           order by m.importado_el, m.fila
           limit 1;
          if v_m is null then
            -- (el id ya es de otro: esta fila no lo toma; ¿puede ser el mismo
            -- movimiento, corregido? Se marca y espera, sin gastarlo.)
            v_reusa := true;
            if p_origen = 'plaid' or (v_mm.monto = r.monto and r.fecha between v_mm.fecha - 3 and v_mm.fecha + 3)
               or v_mm.fecha = r.fecha then
              v_dup := v_mm.id;
              v_gasta := false;
              v_porid := format('%s: %s %s «%s» (ya estaba el %s por %s%s)', r.ext, r.fecha, r.monto, coalesce(r.descripcion, ''),
                                v_mm.fecha, v_mm.monto,
                                case when v_mm.desc_norm <> r.dn then format(' «%s»', coalesce(v_mm.descripcion, '')) else '' end);
            end if;
          end if;
        end if;
      end if;
    end if;
    -- (Ronda 4) LA CORRECCIÓN DEL BANCO (CORRECTACTION REPLACE): esta fila
    -- sustituye al movimiento de su CORRECTFITID. Entra marcada «posible
    -- duplicado» de él y Edgar decide (si vale la corrección, el corregido
    -- se ignora): nunca como otro cargo callado.
    if v_m is null and v_dup is null and r.corrige is not null then
      select m.* into v_qm
        from movimientos_banco m
       where m.id = (select i.movimiento_id from movimientos_banco_ids i
                      where i.cuenta = p_cuenta and i.origen = p_origen and i.id_externo = r.corrige);
      v_ncor := v_ncor + 1;
      if found then
        v_dup := v_qm.id;
        v_gasta := false;
      end if;
      if cardinality(v_cor_tx) < 5 then
        v_cor_tx := v_cor_tx || format('%s corrige a %s%s', coalesce(r.ext, 'una fila'), r.corrige,
                                       case when v_qm.id is not null then format(' (del %s por %s)', v_qm.fecha, v_qm.monto)
                                            else ', que no entró: entra como nuevo' end);
      end if;
      v_qm := null;
    end if;
    -- 2. el mismo movimiento por el otro camino (o sin id). (C-F35, tercera
    -- ronda) Pero no el del OTRO camino que se quitó: lo que Plaid quitó no
    -- fue, y si el estado de cuenta trae un cargo con su misma fecha, monto
    -- y texto, ese cargo es de verdad y entra; antes se daba por repetido
    -- del quitado, y no entraba nunca. (El del MISMO camino sí: el mismo CSV
    -- subido otra vez es repetido, esté como esté su fila.)
    -- (C-F35, cuarta ronda) Y DOS IDS DE PLAID SON DOS TRANSACCIONES: lo que
    -- trae Plaid con un id no se junta con una fila de Plaid que lleva
    -- escrito OTRO id (la copia «modified» de otra transacción, que no tiene
    -- id propio en sus ids). Antes se juntaba con ella en silencio, aunque
    -- la copia estuviera ignorada («es el mismo» que su original) o su
    -- original ya quitado: el cargo nuevo no entraba nunca, o quedaba
    -- colgado de una pregunta de otra transacción. Ahora entra, y si la
    -- copia sigue viva con su misma fecha y texto, marcado de ella (3 b).
    if v_m is null and v_dup is null then
      select m.id into v_m
        from movimientos_banco m
       where m.cuenta = p_cuenta and m.fecha = r.fecha and m.monto = r.monto and m.desc_norm = r.dn
         and not (m.id = any (v_usados))
         and not (p_origen = 'plaid' and m.origen = 'plaid' and r.ext is not null and m.id_externo is distinct from r.ext)
         and (m.origen = p_origen
              or not exists (select 1 from movimientos_banco_ids q where q.movimiento_id = m.id and q.id_externo like 'quitada:%'))
         and (r.ext is null
              or not exists (select 1 from movimientos_banco_ids i where i.movimiento_id = m.id and i.origen = p_origen))
       order by m.importado_el, m.archivo_id, m.fila
       limit 1;
    end if;
    -- 2. el mismo cheque (su número y su monto), que entró por el otro
    -- camino: repetida. (Ronda 4) Con OTRO id de este mismo camino, o en una
    -- fila escrita a mano, puede ser otro cargo (el cheque que rebotó y se
    -- cobró otra vez): «posible duplicado», nunca descartada en silencio.
    if v_m is null and v_dup is null and r.cheque is not null and ltrim(r.cheque, '0') <> '' then
      select m.* into v_qm
        from movimientos_banco m
       where m.cuenta = p_cuenta and m.cheque is not null and ltrim(m.cheque, '0') = ltrim(r.cheque, '0')
         and m.monto = r.monto and m.fecha between r.fecha - 5 and r.fecha + 5
         and not (m.id = any (v_usados))
       order by abs(m.fecha - r.fecha), m.importado_el, m.fila
       limit 1;
      if v_qm.id is not null then
        if p_origen <> 'mano'
           and not exists (select 1 from movimientos_banco_ids i where i.movimiento_id = v_qm.id and i.origen = p_origen) then
          v_m := v_qm.id;
        elsif r.monto <> 0 and r.fecha >= v_corte then
          v_dup := v_qm.id;
        end if;
      end if;
      v_qm := null;
    end if;
    if v_m is not null then
      v_rep := v_rep + 1;
      v_usados := v_usados || v_m;
      v_seguros := v_seguros || v_m;
      v_i := v_i + 1;
      v_dec[v_i] := jsonb_strip_nulls(jsonb_build_object('accion', 'repetida', 'mov', v_m, 'id', r.ext,
                                                          'sin_id', case when v_reusa then true end));
      continue;
    end if;
    -- 3. ¿posible duplicado?
    if v_dup is null and r.monto <> 0 and r.fecha >= v_corte then
      -- (C-F35) a) EL MISMO CARGO POR EL OTRO CAMINO: lo que trae Plaid y lo
      -- que trae el estado de cuenta del banco (el archivo o un CSV), con el
      -- mismo monto a 3 días o menos, DIGAN LO QUE DIGAN (Plaid y el banco
      -- no lo escriben igual). Siempre se marca de uno, si lo hay. Entre
      -- varios así, primero el que comparte más palabras con su texto (de 4
      -- letras o más, con alguna letra); después el LIBRE antes que el que
      -- ya tiene un gemelo de este camino; y después el más cercano. Que ya
      -- tiene un gemelo de este camino es: uno de este camino marcado
      -- «posible duplicado» de él, o él marcado de uno de este camino, vivos
      -- y sin contestar (PROPUESTO); el que ya tomó otra fila de ESTA MISMA
      -- carga (también propuesto: aún sin contestar); y, para el estado de
      -- cuenta, uno de este camino que se dijo «es el mismo» que él (DICHO).
      -- Nada de eso se descarta:
      --   · lo propuesto puede ser lo equivocado (un cargo de Plaid que no
      --     es el suyo llegó antes, o en la misma carga, que es lo normal:
      --     Plaid manda todo lo nuevo de una cuenta junto, y un CSV, el mes
      --     entero), y si se descartara, el gemelo de verdad entraría sin
      --     marca y, al decir «no es el mismo» del otro, el cargo quedaría
      --     dos veces sin nada que preguntar;
      --   · y un CSV no trae ids, y el banco puede cambiar el FITID de un
      --     archivo: otra descarga del estado de cuenta puede traer OTRA VEZ,
      --     con otra fecha u otro texto, el cargo que ya se dijo «es el
      --     mismo» que el de Plaid. Lo dicho va a la par de lo propuesto,
      --     detrás de lo libre, y entre ellos el más cercano.
      -- Lo que sí se descarta es el que ya tiene su gemelo SEGURO: un id de
      -- este camino (ya casaron por su fecha, monto y texto), el que ya es
      -- la repetida de otra fila de esta carga (dos filas de una carga son
      -- dos cargos) y, para Plaid, que trae un id por cargo, uno de Plaid
      -- que se dijo «es el mismo» que él. Y nunca lo ignorado (lo que Plaid
      -- quitó no fue: si se marcara de él, decir «es el mismo» dejaría fuera
      -- el cargo de verdad), salvo lo de antes del corte, como siempre.
      -- (C-F35, tercera ronda) LO QUE SE QUITÓ NO CUENTA, de ningún lado.
      -- Plaid quita un cargo («removed») y lo manda otra vez con OTRO id
      -- (cuando el banco lo corrige o le cambia el número; lo que Plaid trae
      -- como pendiente no entra nunca), casi siempre en la misma carga.
      -- «Se quitó» es: lleva la marca «quitada:» en sus ids (lo quitó una
      -- carga de antes: si esperaba, quedó ignorado; si ya estaba
      -- registrado, sigue registrado hasta que Edgar lo des-casa, y lo dice
      -- la bandeja) o lo quita esta misma carga (v_quita). Entonces:
      --   · el gemelo DICHO por Plaid que Plaid quitó ya no es un gemelo
      --     seguro: su reemplazo se marca del mismo cargo del estado de
      --     cuenta (el borrador de antes lo descartaba, y el reemplazo
      --     entraba sin marca: el cargo, dos veces);
      --   · el gemelo propuesto o dicho que se quitó ya no ocupa al suyo
      --     (está libre otra vez);
      --   · y lo que se quitó no es gemelo de nadie, ni aquí ni en b): si
      --     se marcara de él, decir «es el mismo» dejaría fuera el cargo de
      --     verdad.
      -- LA REGLA ENTERA (lo que esta búsqueda garantiza). Para una fila de
      -- después del corte, con monto, que no es una repetida: si del OTRO
      -- camino hay alguno VIVO (ni ignorado —salvo antes del corte—, ni
      -- quitado) de su cuenta, con su monto, a 3 días o menos, la fila
      -- entra MARCADA, salvo que CADA UNO de ellos tenga ya su gemelo seguro
      -- y vivo de este camino: (1) un id de este camino; (2) ser la repetida
      -- de otra fila de esta carga; o (3), solo si la fila es de Plaid, uno
      -- de Plaid dicho «es el mismo» que él y que Plaid no ha quitado. Se
      -- cumple porque el «where» de abajo deja pasar a todos los vivos
      -- menos esos tres, el «order by» solo ordena, y nada después le quita
      -- la marca a la fila.
      -- Antes, con dos cargos del mismo monto y día en el CSV (un peaje y un
      -- seguro), los dos de Plaid quedaban marcados del mismo: al decir
      -- «no es el mismo» de uno, el otro cargo quedaba dos veces.
      if p_origen in ('plaid', 'archivo', 'csv') then
        select m.id into v_dup
          from movimientos_banco m
         where m.cuenta = p_cuenta and m.monto = r.monto and m.fecha between r.fecha - 3 and r.fecha + 3
           and (m.estado <> 'ignorado' or m.fecha < v_corte) and not (m.id = any (v_seguros))
           and not exists (select 1 from movimientos_banco_ids q where q.movimiento_id = m.id and q.id_externo like 'quitada:%')
           and case when p_origen = 'plaid' then m.origen in ('archivo', 'csv') else m.origen = 'plaid' end
           and not exists (select 1 from movimientos_banco_ids i where i.movimiento_id = m.id and i.origen = p_origen)
           and (p_origen <> 'plaid'
                or not exists (select 1 from movimientos_banco x
                                where x.posible_duplicado_de = m.id and x.origen = 'plaid' and x.duplicado = 'es_el_mismo'
                                  and not (x.id = any (v_quita))
                                  and not exists (select 1 from movimientos_banco_ids q
                                                   where q.movimiento_id = x.id and q.id_externo like 'quitada:%')))
         order by (select count(*)
                     from (select w from unnest(string_to_array(m.desc_norm, ' ')) w where length(w) >= 4 and w ~ '[A-Z]'
                           intersect
                           select w from unnest(string_to_array(r.dn, ' ')) w where length(w) >= 4 and w ~ '[A-Z]') c) desc,
                  (m.id = any (v_usados)
                   or exists (select 1 from movimientos_banco x
                               where x.posible_duplicado_de = m.id and x.origen = p_origen
                                 and ((x.duplicado is null and x.estado <> 'ignorado') or x.duplicado = 'es_el_mismo')
                                 and not (x.id = any (v_quita))
                                 and not exists (select 1 from movimientos_banco_ids q
                                                  where q.movimiento_id = x.id and q.id_externo like 'quitada:%'))
                   or exists (select 1 from movimientos_banco y
                               where y.id = m.posible_duplicado_de and m.duplicado is null and y.origen = p_origen
                                 and y.estado <> 'ignorado' and not (y.id = any (v_quita))
                                 and not exists (select 1 from movimientos_banco_ids q
                                                  where q.movimiento_id = y.id and q.id_externo like 'quitada:%'))),
                  abs(m.fecha - r.fecha), m.importado_el, m.fila
         limit 1;
      end if;
      -- b) lo demás, como antes: un movimiento escrito a mano (de cualquier
      -- lado), el que tiene la misma fecha, monto y descripción y ya un id
      -- de este camino (el banco cambió el FITID entre dos descargas), y
      -- entre el archivo y un CSV. (El monto y la ventana, fuera del «o»:
      -- los casos los piden, y así la búsqueda va siempre por el índice de
      -- monto y fecha. Lo de antes del corte, ignorado, también cuenta:
      -- ronda 4.) Lo demás de Plaid contra el estado de cuenta ya lo vio
      -- a): si llega aquí, los de ese lado ya tienen su gemelo seguro, y
      -- solo vuelve el de la misma fecha, monto y descripción (el banco que
      -- cambió el FITID). (C-F35) Y DEL MISMO CSV, sin la misma fecha y
      -- descripción, tampoco: dos cargos del mismo monto a 3 días o menos
      -- en dos lotes del mismo CSV (con otro texto, o con el mismo y otro
      -- día) son dos casi siempre (dos personas, dos tiendas, el mismo
      -- peaje dos días); se avisa, abajo.
      if v_dup is null then
        select m.id into v_dup
          from movimientos_banco m
         where m.cuenta = p_cuenta and m.monto = r.monto and m.fecha between r.fecha - 3 and r.fecha + 3
           and (m.estado <> 'ignorado' or m.fecha < v_corte) and not (m.id = any (v_usados))
           and not (m.id = any (v_quita))
           and not exists (select 1 from movimientos_banco_ids q where q.movimiento_id = m.id and q.id_externo like 'quitada:%')
           and ((m.fecha = r.fecha and m.desc_norm = r.dn)
                or (not (case when p_origen = 'plaid' then m.origen in ('archivo', 'csv')
                              when p_origen in ('archivo', 'csv') then m.origen = 'plaid' else false end)
                    and not (p_origen = 'csv' and m.origen = 'csv')
                    and (r.ext is null
                         or not exists (select 1 from movimientos_banco_ids i where i.movimiento_id = m.id and i.origen = p_origen))))
         order by abs(m.fecha - r.fecha), m.importado_el, m.fila
         limit 1;
      end if;
      if v_dup is null and r.cheque is not null and ltrim(r.cheque, '0') <> '' then
        select m.id into v_dup
          from movimientos_banco m
         where m.cuenta = p_cuenta and m.cheque is not null and ltrim(m.cheque, '0') = ltrim(r.cheque, '0')
           and (m.estado <> 'ignorado' or m.fecha < v_corte) and m.fecha between r.fecha - 60 and r.fecha + 60
           and not (m.id = any (v_usados))
         order by abs(m.fecha - r.fecha), m.importado_el, m.fila
         limit 1;
      end if;
    end if;
    v_estado := 'pendiente';
    v_motivo := null;
    if r.fecha < v_corte then
      v_estado := 'ignorado';
      v_motivo := format('Del %s, antes del corte (%s): está en QuickBooks y en el saldo de apertura. Si seguía en tránsito al '
                         '30-sep, lo dice la conciliación de apertura.', r.fecha, v_corte);
      v_antes := v_antes + 1;
      v_dup := null;
      -- (C-F35, segunda ronda) Y SI EL OTRO CAMINO YA LO TRAE DESPUÉS DEL
      -- CORTE: el banco y Plaid pueden fechar el mismo cargo con uno a tres
      -- días de diferencia, uno el 29-sep y el otro el 1-oct. Este entra
      -- ignorado (está en la apertura), como siempre, y el de después del
      -- corte cuenta en la app: si es el mismo, cuenta dos veces. No se
      -- marca nada (lo ignorado no espera respuesta, y el otro ya entró):
      -- la carga lo AVISA, con hasta cinco ejemplos. No avisa si aquel ya
      -- tiene su gemelo de este camino (propuesto o dicho), ni a más de 3
      -- días.
      if p_origen in ('plaid', 'archivo', 'csv') and r.monto <> 0 and r.fecha >= v_corte - 3 then
        select m.* into v_qm
          from movimientos_banco m
         where m.cuenta = p_cuenta and m.monto = r.monto and m.fecha between v_corte and r.fecha + 3
           and m.estado <> 'ignorado'
           and case when p_origen = 'plaid' then m.origen in ('archivo', 'csv') else m.origen = 'plaid' end
           and not exists (select 1 from movimientos_banco_ids i where i.movimiento_id = m.id and i.origen = p_origen)
           and not exists (select 1 from movimientos_banco x
                            where x.posible_duplicado_de = m.id and x.origen = p_origen
                              and ((x.duplicado is null and x.estado <> 'ignorado') or x.duplicado = 'es_el_mismo'))
           and not exists (select 1 from movimientos_banco y
                            where y.id = m.posible_duplicado_de and m.duplicado is null and y.origen = p_origen
                              and y.estado <> 'ignorado')
         order by abs(m.fecha - r.fecha), m.importado_el, m.fila
         limit 1;
        if v_qm.id is not null then
          v_vcor := v_vcor + 1;
          if cardinality(v_vcor_tx) < 5 then
            v_vcor_tx := v_vcor_tx || format('%s %s «%s» (%s lo trae el %s, «%s»)', r.fecha, r.monto, coalesce(r.descripcion, ''),
                                             case when v_qm.origen = 'plaid' then 'Plaid' else 'el estado de cuenta' end,
                                             v_qm.fecha, coalesce(v_qm.descripcion, ''));
          end if;
        end if;
        v_qm := null;
      end if;
    elsif r.monto = 0 then
      v_estado := 'ignorado';
      v_motivo := 'El banco lo trae en 0: no mueve dinero.';
      v_cero := v_cero + 1;
      v_dup := null;
    elsif v_dup is not null then
      v_motivo := 'posible_duplicado';
      v_posib := v_posib + 1;
      if v_gasta then
        v_usados := v_usados || v_dup;
      end if;
    elsif p_origen = 'csv' then
      -- (C-F35) DEL MISMO CSV, un cargo del mismo monto a 3 días o menos,
      -- con otro texto o con el mismo y otro día (ver 3 b): entra como
      -- nuevo, sin marca, y se avisa.
      select m.* into v_qm
        from movimientos_banco m
       where m.cuenta = p_cuenta and m.monto = r.monto and m.fecha between r.fecha - 3 and r.fecha + 3
         and m.origen = 'csv' and m.estado <> 'ignorado' and not (m.id = any (v_usados))
       order by abs(m.fecha - r.fecha), m.importado_el, m.fila
       limit 1;
      if v_qm.id is not null then
        v_par := v_par + 1;
        if cardinality(v_par_tx) < 5 then
          v_par_tx := v_par_tx || format('%s %s «%s» (ya estaba el %s «%s»)', r.fecha, r.monto, coalesce(r.descripcion, ''), v_qm.fecha,
                                         coalesce(v_qm.descripcion, ''));
        end if;
      end if;
      v_qm := null;
    end if;
    if v_reusa then
      if v_dup is not null then
        v_rdup := v_rdup + 1;
        if cardinality(v_rdup_tx) < 5 then
          v_rdup_tx := v_rdup_tx || coalesce(v_porid, format('%s: %s %s «%s»', r.ext, r.fecha, r.monto, coalesce(r.descripcion, '')));
        end if;
      else
        v_reus := v_reus + 1;
        if cardinality(v_reus_tx) < 5 then
          v_reus_tx := v_reus_tx || format('%s: %s %s', r.ext, r.fecha, r.monto);
        end if;
      end if;
    end if;
    v_nuevo := v_nuevo + 1;
    v_i := v_i + 1;
    v_dec[v_i] := jsonb_strip_nulls(jsonb_build_object(
      'accion', 'nueva', 'mov', gen_random_uuid(), 'ord', r.ord, 'fila', r.n, 'fecha', r.fecha, 'fecha_transaccion', r.fu,
      'monto', r.monto::text, 'tipo', r.tipo, 'cheque', r.cheque, 'descripcion', r.descripcion, 'memo', r.memo,
      'desc_norm', r.dn, 'id', r.ext, 'sin_id', case when v_reusa then true end, 'dup', v_dup, 'estado', v_estado,
      'motivo', v_motivo));
  end loop;
  if v_reus > 0 then
    v_avisos := v_avisos || to_jsonb(format('El banco repitió el identificador (FITID) de otro movimiento en %s fila(s) (%s%s): no es '
                                            'el mismo (otra fecha y otro monto), así que entraron como movimientos nuevos, con ese id '
                                            'solo de referencia.', v_reus, array_to_string(v_reus_tx, '; '),
                                            case when v_reus > 5 then '; …' else '' end));
  end if;
  if v_rdup > 0 then
    v_avisos := v_avisos || to_jsonb(case when p_origen = 'plaid'
      then format('Plaid volvió a mandar %s transacción(es) que ya entraron, con otra fecha u otro monto (%s%s): es la misma '
                  'transacción, corregida («modified»). Entraron marcadas «posible duplicado» de la que ya estaba: si no cambió nada '
                  'que importe, di que es la misma (fn_banco_duplicado, true: no entra otra vez); si vale la nueva (el monto '
                  'corregido), di que no es la misma (false) e ignora la vieja (fn_banco_ignorar; si ya está casada, des-cásala '
                  'antes).', v_rdup, array_to_string(v_rdup_tx, '; '), case when v_rdup > 5 then '; …' else '' end)
      else format('El banco repitió el identificador (FITID) de %s movimiento(s) que ya entraron, con otra fecha, otro monto u otra '
                  'descripción (%s%s): puede ser el mismo, corregido, u otro (un banco que numera sus FITID por archivo). Entraron '
                  'marcados «posible duplicado» (del que ya tenía ese id, o de uno igual): di si es el mismo (fn_banco_duplicado). '
                  'Si es el mismo con el monto corregido, vale el nuevo: di que no es el mismo e ignora el viejo.', v_rdup,
                  array_to_string(v_rdup_tx, '; '), case when v_rdup > 5 then '; …' else '' end) end);
  end if;
  if v_par > 0 then
    v_avisos := v_avisos || to_jsonb(format('%s cargo(s) de este CSV tienen el mismo monto que otro de un CSV de antes, a 3 días o menos '
                                            '(con otro texto, o con el mismo y otro día: %s%s). Entraron como cargos nuevos, sin marca: lo '
                                            'normal es que sean dos (dos tiendas, dos personas, el mismo comercio dos días). Si alguno es el '
                                            'mismo (el banco le cambió la fecha), ignóralo y escribe por qué.', v_par,
                                            array_to_string(v_par_tx, '; '), case when v_par > 5 then '; …' else '' end));
  end if;
  if v_vcor > 0 then
    v_avisos := v_avisos || to_jsonb(format('%s cargo(s) de esta carga son de antes del corte (%s) y entraron ignorados, como siempre (ya '
                                            'están en QuickBooks y en el saldo de apertura), pero %s ya trae uno del mismo monto a 3 días '
                                            'o menos, después del corte, que sí cuenta en la app (%s%s). Si es el mismo cargo, cuenta dos '
                                            'veces: ignora el de después del corte y escribe por qué (si ya está registrado, des-cásalo '
                                            'antes).', v_vcor, v_corte,
                                            case when p_origen = 'plaid' then 'el estado de cuenta del banco' else 'Plaid' end,
                                            array_to_string(v_vcor_tx, '; '), case when v_vcor > 5 then '; …' else '' end));
  end if;
  if v_ncor > 0 then
    v_avisos := v_avisos || to_jsonb(format('El banco corrige %s movimiento(s) con este archivo (CORRECTACTION REPLACE: %s%s). Cada '
                                            'corrección entró marcada «posible duplicado» del que corrige: si vale la corrección (lo '
                                            'normal), di que no es el mismo (fn_banco_duplicado, false) e ignora el corregido '
                                            '(fn_banco_ignorar; si ya está casado, des-cásalo antes).', v_ncor,
                                            array_to_string(v_cor_tx, '; '), case when v_ncor > 5 then '; …' else '' end));
  end if;
  -- (Ronda 4) El PRIMER estado de cuenta de un banco no se toma a ciegas:
  -- lo que dice el archivo frente a la cuenta elegida, y cómo retirarlo si
  -- no es de ella (antes el QFX de Chase subido a la reserva entraba sin
  -- aviso y no tenía vuelta).
  if p_formato in ('ofx_sgml', 'ofx_xml') and fn_banco_tipo_cuenta(p_cuenta) = 'banco'
     and not exists (select 1 from archivos_banco a
                      where a.cuenta = p_cuenta and a.retirado_el is null and (a.formato in ('ofx_sgml', 'ofx_xml') or a.cuenta_confirmada)) then
    v_avisos := v_avisos || to_jsonb(format(
      'Es el primer estado de cuenta de %s (%s): el archivo dice %s····%s%s. Si no es de esta cuenta, retíralo antes de casar nada '
      '(desde el SQL Editor: select fn_banco_archivo_retirar(%L, ''el motivo'');) y súbelo a la suya.',
      p_cuenta, coalesce((select c.nombre from cuentas c where c.codigo = p_cuenta), 'sin nombre'),
      coalesce(nullif(fn_banco_limpio(p_leido->>'acct_tipo'), '') || ' ', ''), coalesce(v_u4, '????'),
      coalesce(', banco ' || fn_banco_limpio(p_leido->>'bankid'), ''), v_arch));
  end if;
  -- (Ronda 4) LO QUE SE QUITA: lo que el banco borra (CORRECTACTION DELETE)
  -- y lo que Plaid quita («quitadas»). Se decide aquí (lo dice el archivo,
  -- en sus avisos) y se hace al final: su marca queda en sus ids; pendiente,
  -- se ignora con su motivo (no fue: ignorarlo no toca el libro, tampoco en
  -- un mes conciliado); casado, sigue casado y lo dicen la bandeja y el
  -- control hasta que Edgar lo des-case (y entonces queda ignorado).
  select coalesce(max(c.fecha_corte), v_corte - 1) into v_ult
    from conciliaciones c where c.cuenta = p_cuenta and c.estado = 'confirmada' and c.tipo = 'normal';
  for v_q in select x from jsonb_array_elements(coalesce(p_leido->'borradas', '[]'::jsonb)) x loop
    select m.* into v_qm
      from movimientos_banco m
     where m.id = (select i.movimiento_id from movimientos_banco_ids i
                    where i.cuenta = p_cuenta and i.origen = p_origen and i.id_externo = v_q->>'corrige');
    v_nquit := v_nquit + 1;
    if v_qm.id is null then
      v_qtx := format('%s, que no había entrado: no entra nada', v_q->>'corrige');
    else
      v_quitar := v_quitar || jsonb_build_object('mov', v_qm.id, 'id', v_q->>'corrige', 'ignorar', v_qm.estado = 'pendiente');
      v_qtx := case when v_qm.estado = 'pendiente'
                    then format('%s (%s %s «%s») queda ignorado', v_q->>'corrige', v_qm.fecha, v_qm.monto, coalesce(v_qm.descripcion, ''))
                    when v_qm.estado = 'ignorado'
                    then format('%s (%s %s) ya estaba ignorado', v_q->>'corrige', v_qm.fecha, v_qm.monto)
                    else format('%s (%s %s «%s») está %s%s: des-cásalo (fn_banco_descasar, con su motivo) y queda ignorado',
                                v_q->>'corrige', v_qm.fecha, v_qm.monto, coalesce(v_qm.descripcion, ''), v_qm.estado,
                                case when v_qm.fecha <= v_ult then ' dentro de una conciliación confirmada (reábrela antes)' else '' end) end;
    end if;
    if cardinality(v_quit_tx) < 5 then
      v_quit_tx := v_quit_tx || v_qtx;
    end if;
    -- (C-F35, cuarta ronda) SUS COPIAS «modified» (la misma transacción de
    -- Plaid, con la fecha o el monto corregidos: ver arriba, v_quita) se van
    -- con él: la que espera queda ignorada con el mismo motivo (su pregunta
    -- ya no tiene sentido). (Quinta ronda) La que ya se registró sigue
    -- registrada y sigue contando (no lleva la marca «quitada:», que es una
    -- por id): el reemplazo que Plaid mande, en esta carga o después, entra
    -- marcado «posible duplicado» de ella, y la carga dice qué contestar (y
    -- qué hacer si el reemplazo no llega). Sin nombres de funciones: lo lee
    -- Edgar.
    if p_origen = 'plaid' and v_qm.id is not null then
      for v_cp in
        select c.* from movimientos_banco c
         where c.posible_duplicado_de = v_qm.id and c.cuenta = p_cuenta and c.origen = 'plaid' and c.id_externo = v_q->>'corrige'
           and not exists (select 1 from movimientos_banco_ids j where j.movimiento_id = c.id)
         order by c.importado_el, c.fila
      loop
        if v_cp.estado = 'pendiente' then
          v_quitar := v_quitar || jsonb_build_object('mov', v_cp.id, 'id', v_q->>'corrige', 'ignorar', true, 'copia', true);
        end if;
        if v_cp.estado <> 'ignorado' and cardinality(v_quit_tx) < 5 then
          v_quit_tx := v_quit_tx
            || case when v_cp.estado = 'pendiente'
                    then format('y su corrección, la misma transacción con otra fecha u otro monto (%s %s), queda ignorada también',
                                v_cp.fecha, v_cp.monto)
                    else format('y su corrección, la misma transacción con otra fecha u otro monto (%s %s), ya está registrada y así '
                                'sigue: si Plaid manda el mismo cargo con otro número, entra marcado «posible duplicado» de ella; '
                                'di que es el mismo y cuenta una sola vez. Si no llega ninguno (o llega por otro monto), el cargo '
                                'registrado ya no existe para Plaid: quítale su registro (des-cásala, con su motivo) e ignórala',
                                v_cp.fecha, v_cp.monto) end;
        end if;
      end loop;
    end if;
    -- (C-F35, cuarta ronda) EL GEMELO DICHO QUE SE VA, CON SU REEMPLAZO YA
    -- DENTRO. Un cargo de Plaid se dijo «es el mismo» que el del estado de
    -- cuenta (que es el que cuenta); Plaid manda su reemplazo, con otro id,
    -- ANTES de quitarlo: el reemplazo entró sin marca (el del estado de
    -- cuenta tenía su gemelo de Plaid, vivo). Al quitarse ahora el dicho, el
    -- cargo queda dos veces (el del estado de cuenta y el reemplazo) sin
    -- nada que preguntar: lo que ya entró no se vuelve a marcar, así que la
    -- carga lo AVISA, con hasta cinco ejemplos. (Si el reemplazo llega en
    -- esta misma carga o después, entra marcado: no hace falta avisar.)
    if p_origen = 'plaid' and v_qm.id is not null and v_qm.duplicado = 'es_el_mismo' then
      select f.* into v_cp
        from movimientos_banco s
        join movimientos_banco f on f.cuenta = s.cuenta and f.monto = s.monto and f.fecha between s.fecha - 3 and s.fecha + 3
       where s.id = v_qm.posible_duplicado_de and s.origen in ('archivo', 'csv') and s.estado <> 'ignorado'
         and not exists (select 1 from movimientos_banco_ids q where q.movimiento_id = s.id and q.id_externo like 'quitada:%')
         and f.origen = 'plaid' and f.estado <> 'ignorado' and f.posible_duplicado_de is null and not (f.id = any (v_quita))
         and not exists (select 1 from movimientos_banco_ids q where q.movimiento_id = f.id and q.id_externo like 'quitada:%')
         and not exists (select 1 from movimientos_banco_ids i where i.movimiento_id = f.id and i.origen in ('archivo', 'csv'))
         and not exists (select 1 from movimientos_banco x
                          where x.posible_duplicado_de = f.id and x.origen in ('archivo', 'csv')
                            and ((x.duplicado is null and x.estado <> 'ignorado') or x.duplicado = 'es_el_mismo'))
       order by abs(f.fecha - v_qm.fecha), f.importado_el, f.fila
       limit 1;
      if v_cp.id is not null then
        v_nrem := v_nrem + 1;
        if cardinality(v_rem_tx) < 5 then
          v_rem_tx := v_rem_tx || format('%s %s «%s» (dijiste que el que se quita, del %s, era el mismo que el del estado de cuenta del %s)',
                                         v_cp.fecha, v_cp.monto, coalesce(v_cp.descripcion, ''), v_qm.fecha,
                                         (select s.fecha from movimientos_banco s where s.id = v_qm.posible_duplicado_de));
        end if;
      end if;
      v_cp := null;
    end if;
    -- (C-F35, quinta ronda) EL QUE CONTABA SE VA, Y SU GEMELO YA ESTÁ
    -- IGNORADO. El otro orden: Plaid trajo el cargo primero; el del estado
    -- de cuenta llegó después, quedó marcado de él y Edgar dijo «es el
    -- mismo» (el del estado de cuenta quedó ignorado: el que cuenta es el de
    -- Plaid). Si ahora Plaid lo quita y NO hay otro de Plaid en su lugar (ni
    -- en esta carga ni de antes: vivo, con su monto, a 3 días o menos del
    -- del estado de cuenta), el cargo se queda sin ninguna fila viva: fuera
    -- de la contabilidad, callado. Nada se des-ignora solo: la carga lo
    -- AVISA, con hasta cinco ejemplos, y dice qué hacer. (Con su reemplazo
    -- a la vista no avisa: ese es el que cuenta ahora.)
    if p_origen = 'plaid' and v_qm.id is not null and v_qm.estado <> 'ignorado' then
      select s.* into v_cp
        from movimientos_banco s
       where s.posible_duplicado_de = v_qm.id and s.duplicado = 'es_el_mismo' and s.origen in ('archivo', 'csv')
         and not exists (select 1 from movimientos_banco f
                          where f.cuenta = p_cuenta and f.monto = s.monto and f.fecha between s.fecha - 3 and s.fecha + 3
                            and f.origen = 'plaid' and f.estado <> 'ignorado' and not (f.id = any (v_quita))
                            and not exists (select 1 from movimientos_banco_ids q
                                             where q.movimiento_id = f.id and q.id_externo like 'quitada:%'))
         and not exists (select 1 from unnest(v_dec) as u(d)
                          where d->>'estado' = 'pendiente' and (d->>'monto')::numeric = s.monto
                            and (d->>'fecha')::date between s.fecha - 3 and s.fecha + 3)
       order by s.importado_el, s.fila
       limit 1;
      if v_cp.id is not null then
        v_nfue := v_nfue + 1;
        if cardinality(v_fue_tx) < 5 then
          v_fue_tx := v_fue_tx || format('%s %s «%s» (el del estado de cuenta, ignorado: %s «%s»)', v_qm.fecha, v_qm.monto,
                                         coalesce(v_qm.descripcion, ''), v_cp.fecha, coalesce(v_cp.descripcion, ''));
        end if;
      end if;
      v_cp := null;
    end if;
    v_qm := null;
  end loop;
  if v_nquit > 0 then
    v_avisos := v_avisos || to_jsonb(format('%s quita %s movimiento(s): %s%s.',
                                            case when p_origen = 'plaid' then 'Plaid («removed»)'
                                                 else 'El banco (CORRECTACTION DELETE)' end,
                                            v_nquit, array_to_string(v_quit_tx, '; '), case when v_nquit > 5 then '; …' else '' end));
  end if;
  if v_nrem > 0 then
    v_avisos := v_avisos || to_jsonb(format('Plaid quita %s cargo(s) que habías dicho que eran el mismo que uno del estado de cuenta del banco, '
                                            'y ya había mandado antes otro del mismo monto, a 3 días o menos, que entró sin marca (%s%s). Si '
                                            'ese es su reemplazo (el mismo cargo con otro número), ahora cuenta dos veces: el del estado de '
                                            'cuenta y él. Ignóralo y escribe por qué (si ya está registrado, des-cásalo antes). Si es otro '
                                            'cargo de verdad, no hagas nada.', v_nrem, array_to_string(v_rem_tx, '; '),
                                            case when v_nrem > 5 then '; …' else '' end));
  end if;
  if v_nfue > 0 then
    v_avisos := v_avisos || to_jsonb(format('Plaid quita %s cargo(s) que eran los que contaban: de cada uno habías dicho que el del estado de '
                                            'cuenta del banco era el mismo, y ese quedó ignorado (%s%s). Plaid no ha mandado otro en su '
                                            'lugar. Si no llega, el cargo se queda fuera de la contabilidad: vuelve a poner en la Bandeja '
                                            'el del estado de cuenta (quítale el ignorado, con su motivo) y di que NO es el mismo.',
                                            v_nfue, array_to_string(v_fue_tx, '; '), case when v_nfue > 5 then '; …' else '' end));
  end if;
  -- (Ronda 4) EL SALDO QUE NO DICE LO MISMO que otro archivo vivo de esa
  -- cuenta al mismo día: para conciliar vale el del estado de cuenta del
  -- banco (el OFX), y dos del banco que no coinciden piden su motivo y su
  -- documento al conciliar ese día. Se dice ya, al subirlo.
  if v_saldo is not null and v_salal is not null then
    select string_agg(format('%s (%s, «%s»)', a.saldo, case when a.formato in ('ofx_sgml', 'ofx_xml') then 'del banco' else a.formato end,
                             coalesce(a.nombre, a.id::text)), '; ' order by a.importado_el)
      into v_otros
      from archivos_banco a
     where a.cuenta = p_cuenta and a.saldo_al = v_salal and a.saldo is not null and a.retirado_el is null and a.saldo <> v_saldo;
    if v_otros is not null then
      v_avisos := v_avisos || to_jsonb(format(
        'El saldo de este %s (%s al %s) no es el que dice %s ese mismo día: %s. Para conciliar vale el del estado de cuenta del banco '
        '(el OFX); si dos del banco no coinciden, la conciliación de ese día pide su motivo y su documento.',
        case when p_formato in ('ofx_sgml', 'ofx_xml') then 'archivo' else 'lote' end, v_saldo, v_salal,
        case when (select count(*) from archivos_banco a
                    where a.cuenta = p_cuenta and a.saldo_al = v_salal and a.saldo is not null and a.retirado_el is null
                      and a.saldo <> v_saldo) = 1 then 'otro archivo' else 'otros archivos' end, v_otros));
    end if;
  end if;

  -- El archivo, entero y de una vez.
  perform fn_banco_marca('archivo:' || v_arch);
  insert into archivos_banco (id, cuenta, ultimos4, nombre, formato, sha256, texto, desde, hasta, saldo, saldo_al, moneda,
                              filas_leidas, filas_nuevas, filas_repetidas, filas_fuera, duplicados_posibles, avisos, cuenta_confirmada)
  values (v_arch, p_cuenta, v_u4, fn_banco_limpio(p_nombre), p_formato, p_sha, p_texto,
          nullif(p_leido->>'desde', '')::date, nullif(p_leido->>'hasta', '')::date, v_saldo, v_salal, coalesce(p_leido->>'moneda', 'USD'),
          v_leidas + p_fuera, v_nuevo, v_rep, p_fuera, v_posib, v_avisos, coalesce(p_confirmada, false));

  -- Sus movimientos nuevos, de una vez, cada uno con su llave (n: los
  -- iguales que ya había, más su lugar entre los iguales de este archivo).
  -- Los iguales que ya había (misma fecha, monto y descripción) se cuentan
  -- ANTES de escribir, en una sola consulta: contados dentro del mismo
  -- insert, cada fila recorría en el índice las que ese insert acababa de
  -- meter (invisibles para él, pero ahí), y un archivo de 3.000 pagaba el
  -- cuadrado: más de un segundo solo en eso.
  select coalesce(jsonb_object_agg(x.k, x.n), '{}'::jsonb) into v_iguales
    from (select concat_ws('|', m.fecha, m.monto, m.desc_norm) as k, count(*) as n
            from movimientos_banco m
            join (select distinct (d->>'fecha')::date as fecha, round((d->>'monto')::numeric, 2) as monto, d->>'desc_norm' as dn
                    from unnest(v_dec) as u(d)
                   where d->>'accion' = 'nueva') q
              on m.cuenta = p_cuenta and m.fecha = q.fecha and m.monto = q.monto and m.desc_norm = q.dn
           group by 1) x;
  insert into movimientos_banco (id, cuenta, ultimos4, fecha, fecha_transaccion, monto, tipo_banco, cheque, descripcion, memo,
                                 desc_norm, origen, id_externo, llave, archivo_id, fila, posible_duplicado_de, estado, estado_motivo)
  select (d->>'mov')::uuid, p_cuenta, v_u4, (d->>'fecha')::date, (d->>'fecha_transaccion')::date, (d->>'monto')::numeric,
         d->>'tipo', d->>'cheque', d->>'descripcion', d->>'memo', d->>'desc_norm', p_origen, d->>'id',
         md5(concat_ws('|', p_cuenta, d->>'fecha', d->>'monto', d->>'desc_norm') || '|'
             || (coalesce((v_iguales->>concat_ws('|', (d->>'fecha')::date, round((d->>'monto')::numeric, 2), d->>'desc_norm'))::bigint, 0)
                 + row_number() over (partition by d->>'fecha', d->>'monto', d->>'desc_norm' order by (d->>'ord')::int))),
         v_arch, (d->>'fila')::int, (d->>'dup')::uuid, d->>'estado', d->>'motivo'
    from unnest(v_dec) as u(d)
   where d->>'accion' = 'nueva';
  -- Y sus ids (el de un movimiento nuevo; el de uno que ya estaba y llegó
  -- por el otro camino). Un id reutilizado por el banco no: ya es de otro.
  insert into movimientos_banco_ids (cuenta, origen, id_externo, movimiento_id, archivo_id)
  select p_cuenta, p_origen, d->>'id', (d->>'mov')::uuid, v_arch
    from unnest(v_dec) as u(d)
   where d ? 'id' and not d ? 'sin_id'
     and (d->>'accion' = 'nueva'
          or not exists (select 1 from movimientos_banco_ids i
                          where i.cuenta = p_cuenta and i.origen = p_origen and i.id_externo = d->>'id'));

  -- (lo que se quita, como se decidió arriba)
  for v_q in select x from jsonb_array_elements(v_quitar) x loop
    -- (la marca «quitada:<id>» es una por id: la lleva el que tiene ese id
    -- en sus ids; su copia «modified» solo queda ignorada, con el motivo)
    if not coalesce((v_q->>'copia')::boolean, false) then
      insert into movimientos_banco_ids (cuenta, origen, id_externo, movimiento_id, archivo_id)
      values (p_cuenta, p_origen, 'quitada:' || (v_q->>'id'), (v_q->>'mov')::uuid, v_arch)
      on conflict do nothing;
    end if;
    if (v_q->>'ignorar')::boolean then
      perform fn_banco_marca('movimiento:' || (v_q->>'mov'));
      update movimientos_banco
         set estado = 'ignorado', propuesta = null,
             estado_motivo = format('%s «%s» del %s): no fue. No entra.',
                                    case when p_origen = 'plaid' then 'Plaid lo quitó (su lote'
                                         else 'El banco lo borró (CORRECTACTION DELETE de su archivo' end,
                                    coalesce(fn_banco_limpio(p_nombre), v_arch::text), fn_fecha_miami(now()))
       where id = (v_q->>'mov')::uuid and estado = 'pendiente';
      perform fn_banco_marca('archivo:' || v_arch);
    end if;
  end loop;
  perform fn_banco_marca(null);

  return jsonb_strip_nulls(jsonb_build_object(
    'archivo', v_arch, 'ya_estaba', false, 'cuenta', p_cuenta, 'ultimos4', v_u4, 'formato', p_formato,
    'desde', p_leido->>'desde', 'hasta', p_leido->>'hasta', 'saldo', p_leido->>'saldo', 'saldo_al', p_leido->>'saldo_al',
    'filas_leidas', v_leidas + p_fuera, 'filas_nuevas', v_nuevo, 'filas_repetidas', v_rep, 'filas_fuera', p_fuera,
    'duplicados_posibles', v_posib, 'fitid_reusados', case when v_reus + v_rdup > 0 then v_reus + v_rdup end,
    'correcciones', case when v_ncor > 0 then v_ncor end, 'quitados', case when v_nquit > 0 then v_nquit end,
    'antes_del_corte', v_antes, 'en_cero', v_cero, 'cuenta_confirmada', case when p_confirmada then true end,
    'avisos', v_avisos,
    'siguiente', 'select fn_banco_casar_todo(' || quote_literal(p_cuenta) || ');'));
end $$;
revoke execute on function public.fn_banco_importar_interno(text, text, text, text, text, text, jsonb, int, boolean)
  from public, anon, authenticated, service_role;

-- ---------------------------------------------------------------------
-- 2b · LA OTRA FUNCIÓN: la de la c6-banco.sql de hoy (fn_banco_duplicado,
--      de su sección 5), tal cual. Es la de siempre, con un freno más:
--      «es el mismo» que uno que ya no cuenta (Plaid lo quitó) no se deja
--      decir, porque el cargo se quedaría fuera de la contabilidad.
-- ---------------------------------------------------------------------
-- ---------------------------------------------------------------------
-- fn_banco_duplicado(movimiento, es_el_mismo, motivo) — lo que entró
-- marcado «posible duplicado» (otro id, misma cuenta y monto, fecha
-- cercana): si es el mismo, queda ignorado (el dinero ya está en el
-- otro); si no, sigue su camino (se casa o se propone).
-- Y un cargo CLASIFICADO cuyo ticket llegó después (la bandeja lo dice:
-- «llego_su_ticket»): true, es su ticket (la clasificación se cambia por
-- él, como fn_banco_casar_con; con más de un ticket posible, se elige
-- ahí); false, es otra compra del mismo monto, con su motivo escrito (el
-- gasto queda dos veces a sabiendas, y ese ticket ya no se le propone).
-- (C-F35) «Es el mismo» que uno que se quitó (Plaid lo quitó, o el banco
-- lo borró) no se deja decir: el cargo quedaría fuera (MX008).
-- ---------------------------------------------------------------------
create or replace function public.fn_banco_duplicado(p_movimiento uuid, p_es_el_mismo boolean, p_motivo text default null)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  m    movimientos_banco;
  o    movimientos_banco;
  v_o  movimientos_banco;
  v_t  jsonb;
  v_ap text;
  v_cr jsonb;
begin
  perform fn_banco_exigir_dueno();
  if p_es_el_mismo is null then
    raise exception using errcode = '22023', message = 'Di si es el mismo movimiento (true) o no (false).';
  end if;
  select * into m from movimientos_banco where id = p_movimiento;
  -- (Ronda 4) ¿Una partida de la apertura que el banco ya trajo y está
  -- casada con otra cosa (fn_banco_apertura_casadas)? true: se des-casa y
  -- se casa con ella (se dice cómo); false, con su motivo: no lo es, queda
  -- escrito y ya no se le junta (la conciliación deja de frenar por eso).
  if found and m.estado in ('casado', 'en_transito') then
    -- (lo dicho va por la clave de la partida —fecha, monto y cheque—: vale
    -- aunque la conciliación de apertura se vuelva a calcular)
    select jsonb_agg(distinct fn_banco_partida_clave(p.fecha, p.monto, p.cheque)), min(x.texto) into v_t, v_ap
      from conciliaciones c
      cross join lateral fn_banco_apertura_casadas(c.cuenta, c.id) x
      join conciliacion_partidas p on p.id = x.partida
     where c.cuenta = m.cuenta and c.tipo = 'apertura' and x.movimiento = m.id;
    if v_t is not null then
      if p_es_el_mismo then
        raise exception using errcode = 'MX008', message = format('Para casarlo con la partida de la apertura, %s.',
          substring(v_ap from ': si lo es, (.*)\. Si es otro dinero'));
      end if;
      if coalesce(length(fn_banco_limpio(p_motivo)), 0) < 3 then
        raise exception using errcode = '22023',
          message = 'Di por qué no es la partida de la apertura (motivo): queda escrito, y la conciliación deja de juntarlos.';
      end if;
      perform pg_advisory_xact_lock(820261001, hashtext('casar'));
      select * into m from movimientos_banco where id = p_movimiento for update;
      perform fn_banco_marca('movimiento:' || m.id);
      update movimientos_banco
         set propuesta = coalesce(m.propuesta, '{}'::jsonb)
                         || jsonb_build_object('apertura_no', coalesce(m.propuesta->'apertura_no', '[]'::jsonb) || v_t,
                                               'apertura_no_motivo', fn_banco_limpio(p_motivo))
       where id = m.id;
      perform fn_banco_marca(null);
      return fn_banco_resumen(p_movimiento);
    end if;
  end if;
  -- ¿Llegó su ticket? (un cargo ya clasificado)
  if found and m.estado = 'casado' and m.casado_clase = 'clasificado' then
    perform pg_advisory_xact_lock(820261001, hashtext('casar'));
    select jsonb_agg(jsonb_build_object('asiento_id', t.asiento_id, 'orden', t.orden) order by t.fdoc, t.numero) into v_t
      from fn_banco_tickets_llegados(null, m.id) t;
    if v_t is null then
      raise exception using errcode = 'MX008',
        message = 'Ese cargo ya está clasificado y no tiene un ticket que haya llegado después (o ya dijiste que no era el suyo).';
    end if;
    if p_es_el_mismo then
      -- (un ticket de OTRO total no se cambia por la clasificación: el dinero
      -- no es el mismo; primero se corrige su total. Ronda 4: el ticket
      -- REPARTIDO entre obras —la misma foto— cuyas partes suman el cargo es
      -- UN ticket: se cambia con todas sus partes. Antes se negaba por «OTRO
      -- total» y el único camino dejaba el gasto dos veces.)
      select jsonb_agg(c.lineas order by c.f, c.k) into v_t
        from (select coalesce(t.repartido, t.asiento_id::text || ':' || t.orden) as k, min(t.fdoc) as f,
                     jsonb_agg(jsonb_build_object('asiento_id', t.asiento_id, 'orden', t.orden) order by t.fdoc, t.recibo) as lineas
                from fn_banco_tickets_llegados(null, m.id) t
               where t.linea_monto = t.monto or t.repartido is not null
               group by 1) c;
      if v_t is null then
        raise exception using errcode = 'MX008',
          message = format('El ticket que llegó tiene OTRO total que el cargo (%s): ¿se leyó sin el tax, o mal? Corrige primero su '
                           'total en la app (✎); con el total del banco, se cambia por la clasificación. Si es otra compra, dilo '
                           '(false, con su motivo).', -m.monto);
      end if;
      if jsonb_array_length(v_t) > 1 then
        raise exception using errcode = 'MX008',
          message = 'Hay más de un ticket que puede ser el suyo: elige cuál (fn_banco_casar_con con sus líneas).';
      end if;
      return fn_banco_cambiar_por_ticket(m.id, jsonb_build_object('lineas', v_t->0), p_motivo);
    end if;
    if coalesce(length(fn_banco_limpio(p_motivo)), 0) < 3 then
      raise exception using errcode = '22023',
        message = 'Di por qué no es su ticket (motivo): el gasto queda dos veces en el libro, y queda escrito por qué.';
    end if;
    select * into m from movimientos_banco where id = p_movimiento for update;
    perform fn_banco_marca('movimiento:' || m.id);
    update movimientos_banco
       set propuesta = jsonb_build_object(
                         'descartados', coalesce(m.propuesta->'descartados', '[]'::jsonb)
                                        || (select jsonb_agg((t->>'asiento_id') || ':' || (t->>'orden')) from jsonb_array_elements(v_t) t),
                         'descartado_motivo', fn_banco_limpio(p_motivo))
     where id = m.id;
    perform fn_banco_marca(null);
    return fn_banco_resumen(p_movimiento);
  end if;
  m := fn_banco_tomar(p_movimiento, true);
  if m.posible_duplicado_de is null or m.duplicado is not null then
    raise exception using errcode = 'MX008', message = 'Ese movimiento no está marcado como posible duplicado (o ya se dijo).';
  end if;
  select * into o from movimientos_banco where id = m.posible_duplicado_de for update;
  -- (C-F35, tercera ronda) «ES EL MISMO» QUE UNO QUE YA NO CUENTA. Si aquel
  -- del que este quedó marcado se quitó DESPUÉS (Plaid lo quitó, o el banco
  -- lo borró: su marca «quitada:»), decir «es el mismo» dejaría el cargo
  -- fuera de la contabilidad: este quedaría ignorado, y aquel ya lo está
  -- (o lo estará en cuanto se des-case). No se deja: este es el que vale, y
  -- se dice. Si aquel se dijo a su vez «es el mismo» que otro, se mira ese
  -- otro, que es el que lleva el dinero. (La importación ya no marca a
  -- nadie de uno quitado; esto es para lo que se quitó con la pregunta
  -- pendiente.)
  if p_es_el_mismo then
    v_o := o;
    for v_i in 1 .. 10 loop
      exit when v_o.duplicado is distinct from 'es_el_mismo' or v_o.posible_duplicado_de is null;
      select * into v_o from movimientos_banco where id = v_o.posible_duplicado_de;
    end loop;
    -- (C-F35, cuarta ronda) SALVO QUE ESTE SEA LA MISMA TRANSACCIÓN DE
    -- PLAID que aquel: su corrección («modified»: el mismo id de Plaid
    -- escrito en los dos, y este sin id propio en sus ids). Lo que Plaid
    -- quitó es esa transacción entera, así que «es el mismo» es la
    -- respuesta buena (este queda ignorado, como aquel). El freno mandaba
    -- decir que no, y la copia de un cargo que ya no existe se quedaba
    -- viva: el cargo, dos veces. (La importación de hoy ya ignora la copia
    -- al quitar su id; esto es para lo que se quitó con el banco de antes.
    -- Solo Plaid: su id es uno por transacción; el FITID de un banco puede
    -- repetirse en otro movimiento, y ahí el freno sigue.)
    if exists (select 1 from movimientos_banco_ids q where q.movimiento_id = v_o.id and q.id_externo like 'quitada:%')
       and not (m.origen = 'plaid' and v_o.origen = 'plaid' and m.id_externo is not null and m.id_externo = v_o.id_externo
                and not exists (select 1 from movimientos_banco_ids j where j.movimiento_id = m.id)) then
      raise exception using errcode = 'MX008',
        message = format('El otro movimiento (el del %s por %s) ya no cuenta: %s. Si este fuera «el mismo», el cargo se quedaría fuera '
                         'de la contabilidad. Este es el que vale: di que NO es el mismo.', v_o.fecha, v_o.monto,
                         case when v_o.origen = 'plaid' or exists (select 1 from movimientos_banco_ids q
                                                                    where q.movimiento_id = v_o.id and q.origen = 'plaid'
                                                                      and q.id_externo like 'quitada:%')
                              then 'Plaid lo quitó' else 'el banco lo borró' end);
    end if;
  end if;
  perform fn_banco_marca('movimiento:' || m.id);
  if p_es_el_mismo then
    update movimientos_banco
       set estado = 'ignorado', duplicado = 'es_el_mismo', propuesta = null,
           estado_motivo = format('Es el mismo movimiento que el del %s por %s (entró por %s, %s): no entra dos veces.%s', o.fecha,
                                  o.monto, o.origen, o.id, coalesce(' ' || fn_banco_limpio(p_motivo), ''))
     where id = m.id;
    perform fn_banco_marca(null);
    -- (Ronda 4d) LO QUE DICE EL DUPLICADO VALE PARA EL ORIGINAL: EL CRITERIO
    -- lee el número que trae el QFX con el nombre entero de lo que Plaid
    -- trajo cortado («por_duplicado»). Si el original ya está casado y eso
    -- contradice su casado (el pase a ····7781, que es 1030, casado como el
    -- cheque de un proveedor), no se dice «es el mismo» sin su motivo: se
    -- des-casa aquel antes, o el motivo dice por qué su casado es correcto y
    -- queda escrito también en él. Si el original espera en la bandeja, se
    -- vuelve a mirar con lo que ahora se sabe. Antes el número quedaba en el
    -- ignorado y el original seguía casado como si nada (L10).
    if o.estado in ('casado', 'en_transito') and o.casado_id is not null then
      v_cr := fn_banco_criterio_casado(o.casado_id);
      if v_cr->>'contradice' is not null and v_cr->>'motivo' is null then
        if fn_banco_limpio(p_motivo) is null then
          raise exception using errcode = 'MX008',
            message = format('Si es el mismo movimiento, lo que dice de su otro lado vale para el del %s por %s (%s), que está casado '
                             '(%s): %s. Des-casa aquel antes (fn_banco_descasar, con su motivo) y dilo otra vez; o, si su casado es '
                             'correcto, dilo con su motivo (queda escrito también en su casado).', o.fecha, o.monto, o.id,
                             o.casado_clase, v_cr->>'contradice');
        end if;
        perform fn_banco_marca('motivo:' || o.casado_id);
        update banco_casados set motivo = fn_banco_limpio(p_motivo) where id = o.casado_id;
        perform fn_banco_marca(null);
      end if;
    elsif o.estado = 'pendiente' then
      perform fn_banco_casar_interno(null, null, o.id, true);
    end if;
  else
    update movimientos_banco set duplicado = 'no_es_el_mismo', propuesta = null, estado_motivo = null where id = m.id;
    perform fn_banco_marca(null);
    perform fn_banco_casar_interno(null, null, m.id, true);
  end if;
  return fn_banco_resumen(p_movimiento);
end $$;
revoke execute on function public.fn_banco_duplicado(uuid, boolean, text) from public, anon, authenticated, service_role;
grant  execute on function public.fn_banco_duplicado(uuid, boolean, text) to authenticated;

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
as $$ select 2026121403::bigint $$;
revoke execute on function public.fn_banco_version() from public, anon, authenticated, service_role;
comment on function public.fn_banco_version()                       is 'c6: la marca de esta versión del banco (AAAAMMDDNN).';

-- ---------------------------------------------------------------------
-- 4 · EL SELLO de las huellas del banco y de las del libro, como al final
--     de c6-banco.sql. Solo si algo cambió: pegado otra vez, todo está ya
--     como queda, y no se vuelve a sellar (ni la hora del sello cambia).
-- ---------------------------------------------------------------------
do $$
begin
  if exists (select 1
               from public.fn_banco_huellas() h
               full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    perform public.fn_banco_huellas_sellar();
    perform set_config('mx_cf35.sello', 'si', true);
  end if;
  if exists (select 1
               from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
               full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
                      on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    perform public.fn_libro_huellas_sellar('c6-banco.sql (arreglo C-F35 del 14-dic-2026)');
  end if;
end $$;

-- ---------------------------------------------------------------------
-- 5 · LO QUE SE COMPRUEBA EN LA BASE. Si algo no sale como se espera,
--     se para con un error y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
do $$
declare
  v_filas text[] := '{}';
  v_ya    boolean := current_setting('mx_cf35.antes', true) = '2026121403';
  v_sello boolean := coalesce(current_setting('mx_cf35.sello', true), '') = 'si';
  v_src   text;
  v_hue   text;
  v_ok    boolean;
  v_det   text;
  v_cta   text;
  v_d     date;
  v_r     jsonb;
  v_res   text;
  v_err   text;
  v_fre   text;
  v_fue   text;
  v_dup   text;
begin
  if public.fn_banco_version() is distinct from 2026121403 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F35 NO se aplicó, no se tocó nada: la marca del banco quedó en %s, y es 2026121403.',
                       public.fn_banco_version());
  end if;
  v_filas := v_filas || case when v_ya then 'ok: ya tenía la marca del banco 2026121403 (este arreglo ya estaba pegado): no se cambió nada'
                             else 'ok: la marca del banco pasó a 2026121403' end;
  select p.prosrc into v_src from pg_proc p
   where p.oid = to_regprocedure('public.fn_banco_importar_interno(text,text,text,text,text,text,jsonb,integer,boolean)');
  select p.prosrc into v_dup from pg_proc p where p.oid = to_regprocedure('public.fn_banco_duplicado(uuid,boolean,text)');
  if v_src !~ 'C-F35' or v_src !~ 'intersect' or v_src !~ 'gemelo SEGURO' or v_src !~ 'v_seguros' or v_src !~ 'v_vcor'
     or v_src !~ 'v_quita' or v_dup !~ 'C-F35' or v_dup !~ 'ya no cuenta' or v_src !~ 'v_nrem' or v_dup !~ 'MISMA TRANSACCIÓN'
     or v_src !~ 'v_nfue'
     or has_function_privilege('anon', 'public.fn_banco_duplicado(uuid,boolean,text)', 'execute')
     or not has_function_privilege('authenticated', 'public.fn_banco_duplicado(uuid,boolean,text)', 'execute')
     or (select not p.prosecdef from pg_proc p where p.oid = to_regprocedure('public.fn_banco_duplicado(uuid,boolean,text)'))
     or has_function_privilege('anon', 'public.fn_banco_importar_interno(text,text,text,text,text,text,jsonb,integer,boolean)', 'execute')
     or has_function_privilege('authenticated', 'public.fn_banco_importar_interno(text,text,text,text,text,text,jsonb,integer,boolean)', 'execute')
     or has_function_privilege('service_role', 'public.fn_banco_importar_interno(text,text,text,text,text,text,jsonb,integer,boolean)', 'execute')
     or not has_function_privilege('authenticated', 'public.fn_banco_importar_filas(jsonb)', 'execute')
     or not has_function_privilege('authenticated', 'public.fn_banco_importar_ofx(text,text,text)', 'execute') then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F35 NO se aplicó, no se tocó nada: la importación no quedó como la de hoy, o sus permisos no son los de '
                'siempre. Avisa.';
  end if;
  v_filas := v_filas || case when v_ya then 'ok: ya tenía la importación nueva: el mismo cargo por Plaid y por el banco queda marcado de su gemelo (sigue puesto)'
                             else 'ok: la importación nueva quedó puesta: el mismo cargo por Plaid y por el banco queda marcado «posible duplicado» de su gemelo, diga lo que diga cada uno, y siempre de alguno; lo que Plaid quitó ya no cuenta como gemelo de nadie' end;
  -- LA PRUEBA, con una cuenta de prueba que no existe (se crea y se deshace
  -- al momento, con todo lo que entra en ella: no queda nada):
  --   · una carga del banco (CSV) con un peaje y un seguro del mismo monto
  --     el mismo día; Plaid trae el seguro al día siguiente, y en otra
  --     sincronización el peaje: cada uno tiene que quedar marcado de SU
  --     gemelo;
  --   · otra carga del mismo CSV con otro cargo del mismo monto al día
  --     siguiente de uno que ya estaba: no se marca, y la carga lo avisa;
  --   · el CSV trae un servicio de video; Plaid trae primero una compra de
  --     otra tienda del mismo monto (queda marcada del video: es el único)
  --     y después el video: tiene que quedar marcado él también;
  --   · lo mismo con la tienda y el video en UNA SOLA carga de Plaid: los
  --     dos marcados;
  --   · una alarma por Plaid; el CSV la trae, marcada de ella, y se dice
  --     «es el mismo»; otro CSV la trae otra vez dos días después: tiene
  --     que quedar marcada de la de Plaid;
  --   · un riego por el CSV; Plaid lo trae, marcado de él, y se dice «es el
  --     mismo»; Plaid lo quita y lo manda otra vez con otro número en la
  --     misma carga: el nuevo tiene que quedar marcado del riego del CSV;
  --   · un vidrio por Plaid; el CSV lo trae, marcado de él; con la pregunta
  --     pendiente Plaid lo quita: «es el mismo» no se deja decir;
  --   · un espejo por el CSV; Plaid lo trae, marcado de él, y después lo
  --     corrige (otra fecha: una segunda fila, marcada de la primera); sin
  --     contestar nada, Plaid lo quita y manda su reemplazo con otro
  --     número: la corrección tiene que quedar ignorada, y el reemplazo,
  --     marcado del espejo del CSV;
  --   · un jardín por Plaid; el CSV lo trae, marcado de él, y se dice «es
  --     el mismo» (el del CSV queda ignorado); Plaid quita el suyo sin
  --     mandar otro: la carga tiene que avisarlo.
  select x into v_cta from unnest(array['1096', '1095', '1094']) x
   where not exists (select 1 from public.cuentas c where c.codigo = x)
     and not exists (select 1 from public.archivos_banco a where a.cuenta = x or a.ultimos4 = x)
     and not exists (select 1 from public.movimientos_banco m where m.cuenta = x)
   order by x
   limit 1;
  v_d := greatest(public.fn_puente_corte(), current_date - 40);
  if v_cta is not null then
    begin
      insert into public.cuentas (codigo, nombre, nombre_en, tipo, saldo_normal, imputable, regla_obra, regla_cost_code)
      values (v_cta, 'ZZ PRUEBA DEL ARREGLO C-F35 (se deshace)', 'ZZ C-F35 test (undone)', 'activo', 'debe', true, 'prohibida', 'prohibida');
      perform public.fn_banco_importar_filas(jsonb_build_object('origen', 'csv', 'cuenta', v_cta, 'nombre', 'ZZ prueba del arreglo C-F35 (1)',
                'filas', jsonb_build_array(
                  jsonb_build_object('fecha', v_d, 'monto', '-25.17', 'descripcion', 'ZZ PRUEBA ARREGLO PEAJE 0417'),
                  jsonb_build_object('fecha', v_d, 'monto', '-25.17', 'descripcion', 'ZZ PRUEBA ARREGLO SEGURO MASCOTA'),
                  jsonb_build_object('fecha', v_d + 4, 'monto', '-40.03', 'descripcion', 'ZZ PRUEBA ARREGLO UNA TIENDA'),
                  jsonb_build_object('fecha', v_d + 8, 'monto', '-15.49', 'descripcion', 'ZZ PRUEBA ARREGLO PANTALLIN 866'))));
      perform public.fn_banco_importar_filas(jsonb_build_object('origen', 'plaid', 'cuenta', v_cta, 'nombre', 'ZZ prueba del arreglo C-F35 (2)',
                'filas', jsonb_build_array(
                  jsonb_build_object('id', 'zz-arreglo-cf35-seguro', 'fecha', v_d + 1, 'plaid_monto', '25.17', 'descripcion', 'Seguro Mascota'))));
      perform public.fn_banco_importar_filas(jsonb_build_object('origen', 'plaid', 'cuenta', v_cta, 'nombre', 'ZZ prueba del arreglo C-F35 (3)',
                'filas', jsonb_build_array(
                  jsonb_build_object('id', 'zz-arreglo-cf35-peaje', 'fecha', v_d, 'plaid_monto', '25.17', 'descripcion', 'Peaje 0417'))));
      perform public.fn_banco_importar_filas(jsonb_build_object('origen', 'plaid', 'cuenta', v_cta, 'nombre', 'ZZ prueba del arreglo C-F35 (5)',
                'filas', jsonb_build_array(
                  jsonb_build_object('id', 'zz-arreglo-cf35-tienda', 'fecha', v_d + 10, 'plaid_monto', '15.49', 'descripcion', 'Ferreteria Sur'))));
      perform public.fn_banco_importar_filas(jsonb_build_object('origen', 'plaid', 'cuenta', v_cta, 'nombre', 'ZZ prueba del arreglo C-F35 (6)',
                'filas', jsonb_build_array(
                  jsonb_build_object('id', 'zz-arreglo-cf35-video', 'fecha', v_d + 8, 'plaid_monto', '15.49', 'descripcion', 'Pantallin'))));
      perform public.fn_banco_importar_filas(jsonb_build_object('origen', 'csv', 'cuenta', v_cta, 'nombre', 'ZZ prueba del arreglo C-F35 (7)',
                'filas', jsonb_build_array(
                  jsonb_build_object('fecha', v_d + 8, 'monto', '-16.49', 'descripcion', 'ZZ PRUEBA ARREGLO PANTALLIN 867'))));
      perform public.fn_banco_importar_filas(jsonb_build_object('origen', 'plaid', 'cuenta', v_cta, 'nombre', 'ZZ prueba del arreglo C-F35 (8)',
                'filas', jsonb_build_array(
                  jsonb_build_object('id', 'zz-arreglo-cf35-tienda2', 'fecha', v_d + 10, 'plaid_monto', '16.49', 'descripcion', 'Ferreteria Sur'),
                  jsonb_build_object('id', 'zz-arreglo-cf35-video2', 'fecha', v_d + 8, 'plaid_monto', '16.49', 'descripcion', 'Pantallin'),
                  jsonb_build_object('id', 'zz-arreglo-cf35-alarma', 'fecha', v_d + 12, 'plaid_monto', '43.07', 'descripcion', 'Casavigil'))));
      perform public.fn_banco_importar_filas(jsonb_build_object('origen', 'csv', 'cuenta', v_cta, 'nombre', 'ZZ prueba del arreglo C-F35 (10)',
                'filas', jsonb_build_array(
                  jsonb_build_object('fecha', v_d + 13, 'monto', '-43.07', 'descripcion', 'ZZ PRUEBA ARREGLO ALARMA 0099'))));
      perform public.fn_banco_duplicado((select m.id from public.movimientos_banco m
                                          where m.cuenta = v_cta and m.descripcion = 'ZZ PRUEBA ARREGLO ALARMA 0099'),
                                        true, 'ZZ prueba del arreglo C-F35: la misma alarma');
      perform public.fn_banco_importar_filas(jsonb_build_object('origen', 'csv', 'cuenta', v_cta, 'nombre', 'ZZ prueba del arreglo C-F35 (9)',
                'filas', jsonb_build_array(
                  jsonb_build_object('fecha', v_d + 15, 'monto', '-43.07', 'descripcion', 'ZZ PRUEBA ARREGLO ALARMA 0099'))));
      perform public.fn_banco_importar_filas(jsonb_build_object('origen', 'csv', 'cuenta', v_cta, 'nombre', 'ZZ prueba del arreglo C-F35 (11)',
                'filas', jsonb_build_array(
                  jsonb_build_object('fecha', v_d + 17, 'monto', '-51.09', 'descripcion', 'ZZ PRUEBA ARREGLO RIEGO 0101'))));
      perform public.fn_banco_importar_filas(jsonb_build_object('origen', 'plaid', 'cuenta', v_cta, 'nombre', 'ZZ prueba del arreglo C-F35 (12)',
                'filas', jsonb_build_array(
                  jsonb_build_object('id', 'zz-arreglo-cf35-riego1', 'fecha', v_d + 18, 'plaid_monto', '51.09', 'descripcion', 'Riegomax'),
                  jsonb_build_object('id', 'zz-arreglo-cf35-vidrio1', 'fecha', v_d + 20, 'plaid_monto', '52.09', 'descripcion', 'Vidrimax'))));
      perform public.fn_banco_duplicado((select m.id from public.movimientos_banco m
                                          where m.cuenta = v_cta and m.id_externo = 'zz-arreglo-cf35-riego1'),
                                        true, 'ZZ prueba del arreglo C-F35: el mismo riego');
      perform public.fn_banco_importar_filas(jsonb_build_object('origen', 'csv', 'cuenta', v_cta, 'nombre', 'ZZ prueba del arreglo C-F35 (13)',
                'filas', jsonb_build_array(
                  jsonb_build_object('fecha', v_d + 21, 'monto', '-52.09', 'descripcion', 'ZZ PRUEBA ARREGLO VIDRIO 0102'))));
      perform public.fn_banco_importar_filas(jsonb_build_object('origen', 'plaid', 'cuenta', v_cta, 'nombre', 'ZZ prueba del arreglo C-F35 (14)',
                'quitadas', jsonb_build_array('zz-arreglo-cf35-riego1', 'zz-arreglo-cf35-vidrio1'),
                'filas', jsonb_build_array(
                  jsonb_build_object('id', 'zz-arreglo-cf35-riego2', 'fecha', v_d + 18, 'plaid_monto', '51.09', 'descripcion', 'Riegomax'))));
      begin
        perform public.fn_banco_duplicado((select m.id from public.movimientos_banco m
                                            where m.cuenta = v_cta and m.descripcion = 'ZZ PRUEBA ARREGLO VIDRIO 0102'),
                                          true, 'ZZ prueba del arreglo C-F35: el mismo vidrio');
        v_fre := 'se dejó';
      exception when sqlstate 'MX008' then v_fre := 'no se deja';
      end;
      perform public.fn_banco_importar_filas(jsonb_build_object('origen', 'csv', 'cuenta', v_cta, 'nombre', 'ZZ prueba del arreglo C-F35 (15)',
                'filas', jsonb_build_array(
                  jsonb_build_object('fecha', v_d + 23, 'monto', '-53.09', 'descripcion', 'ZZ PRUEBA ARREGLO ESPEJO 0103'))));
      perform public.fn_banco_importar_filas(jsonb_build_object('origen', 'plaid', 'cuenta', v_cta, 'nombre', 'ZZ prueba del arreglo C-F35 (16)',
                'filas', jsonb_build_array(
                  jsonb_build_object('id', 'zz-arreglo-cf35-espejo1', 'fecha', v_d + 23, 'plaid_monto', '53.09', 'descripcion', 'Espejomax'))));
      perform public.fn_banco_importar_filas(jsonb_build_object('origen', 'plaid', 'cuenta', v_cta, 'nombre', 'ZZ prueba del arreglo C-F35 (17)',
                'filas', jsonb_build_array(
                  jsonb_build_object('id', 'zz-arreglo-cf35-espejo1', 'fecha', v_d + 24, 'plaid_monto', '53.09', 'descripcion', 'Espejomax'))));
      perform public.fn_banco_importar_filas(jsonb_build_object('origen', 'plaid', 'cuenta', v_cta, 'nombre', 'ZZ prueba del arreglo C-F35 (18)',
                'quitadas', jsonb_build_array('zz-arreglo-cf35-espejo1'),
                'filas', jsonb_build_array(
                  jsonb_build_object('id', 'zz-arreglo-cf35-espejo2', 'fecha', v_d + 24, 'plaid_monto', '53.09', 'descripcion', 'Espejomax'))));
      perform public.fn_banco_importar_filas(jsonb_build_object('origen', 'plaid', 'cuenta', v_cta, 'nombre', 'ZZ prueba del arreglo C-F35 (19)',
                'filas', jsonb_build_array(
                  jsonb_build_object('id', 'zz-arreglo-cf35-jardin1', 'fecha', v_d + 26, 'plaid_monto', '54.09', 'descripcion', 'Jardimax'))));
      perform public.fn_banco_importar_filas(jsonb_build_object('origen', 'csv', 'cuenta', v_cta, 'nombre', 'ZZ prueba del arreglo C-F35 (20)',
                'filas', jsonb_build_array(
                  jsonb_build_object('fecha', v_d + 26, 'monto', '-54.09', 'descripcion', 'ZZ PRUEBA ARREGLO JARDIN 0104'))));
      perform public.fn_banco_duplicado((select m.id from public.movimientos_banco m
                                          where m.cuenta = v_cta and m.descripcion = 'ZZ PRUEBA ARREGLO JARDIN 0104'),
                                        true, 'ZZ prueba del arreglo C-F35: el mismo jardín');
      v_r := public.fn_banco_importar_filas(jsonb_build_object('origen', 'plaid', 'cuenta', v_cta, 'nombre', 'ZZ prueba del arreglo C-F35 (21)',
                'quitadas', jsonb_build_array('zz-arreglo-cf35-jardin1'), 'filas', '[]'::jsonb));
      v_fue := case when (v_r->'avisos')::text like '%eran los que contaban%ZZ PRUEBA ARREGLO JARDIN 0104%' then 'avisa' else 'callada' end;
      v_r := public.fn_banco_importar_filas(jsonb_build_object('origen', 'csv', 'cuenta', v_cta, 'nombre', 'ZZ prueba del arreglo C-F35 (4)',
                'filas', jsonb_build_array(
                  jsonb_build_object('fecha', v_d + 5, 'monto', '-40.03', 'descripcion', 'ZZ PRUEBA ARREGLO OTRA TIENDA'))));
      select format('seguro=%s peaje=%s tienda=%s aviso=%s otra=%s video=%s lote=%s,%s otra_vez=%s vuelto=%s freno=%s correccion=%s nuevo=%s se_va=%s',
                    (select coalesce(o.descripcion, 'sin marca') from public.movimientos_banco p
                       left join public.movimientos_banco o on o.id = p.posible_duplicado_de
                      where p.cuenta = v_cta and p.id_externo = 'zz-arreglo-cf35-seguro'),
                    (select coalesce(o.descripcion, 'sin marca') from public.movimientos_banco p
                       left join public.movimientos_banco o on o.id = p.posible_duplicado_de
                      where p.cuenta = v_cta and p.id_externo = 'zz-arreglo-cf35-peaje'),
                    (select case when p.posible_duplicado_de is null then 'sin marca' else 'marcada' end from public.movimientos_banco p
                      where p.cuenta = v_cta and p.descripcion = 'ZZ PRUEBA ARREGLO OTRA TIENDA'),
                    coalesce((select bool_or(a #>> '{}' like '%ZZ PRUEBA ARREGLO OTRA TIENDA%') from jsonb_array_elements(v_r->'avisos') a), false),
                    (select coalesce(o.descripcion, 'sin marca') from public.movimientos_banco p
                       left join public.movimientos_banco o on o.id = p.posible_duplicado_de
                      where p.cuenta = v_cta and p.id_externo = 'zz-arreglo-cf35-tienda'),
                    (select coalesce(o.descripcion, 'sin marca') from public.movimientos_banco p
                       left join public.movimientos_banco o on o.id = p.posible_duplicado_de
                      where p.cuenta = v_cta and p.id_externo = 'zz-arreglo-cf35-video'),
                    (select coalesce(o.descripcion, 'sin marca') from public.movimientos_banco p
                       left join public.movimientos_banco o on o.id = p.posible_duplicado_de
                      where p.cuenta = v_cta and p.id_externo = 'zz-arreglo-cf35-tienda2'),
                    (select coalesce(o.descripcion, 'sin marca') from public.movimientos_banco p
                       left join public.movimientos_banco o on o.id = p.posible_duplicado_de
                      where p.cuenta = v_cta and p.id_externo = 'zz-arreglo-cf35-video2'),
                    (select coalesce(o.descripcion, 'sin marca') from public.movimientos_banco p
                       left join public.movimientos_banco o on o.id = p.posible_duplicado_de
                      where p.cuenta = v_cta and p.origen = 'csv' and p.fecha = v_d + 15 and p.monto = -43.07),
                    (select coalesce(o.descripcion, 'sin marca') from public.movimientos_banco p
                       left join public.movimientos_banco o on o.id = p.posible_duplicado_de
                      where p.cuenta = v_cta and p.id_externo = 'zz-arreglo-cf35-riego2'),
                    v_fre,
                    (select coalesce(string_agg(p.estado, ','), 'no entró') from public.movimientos_banco p
                      where p.cuenta = v_cta and p.id_externo = 'zz-arreglo-cf35-espejo1' and p.fecha = v_d + 24),
                    (select coalesce(o.descripcion, 'sin marca') from public.movimientos_banco p
                       left join public.movimientos_banco o on o.id = p.posible_duplicado_de
                      where p.cuenta = v_cta and p.id_externo = 'zz-arreglo-cf35-espejo2'),
                    v_fue)
        into v_res;
      raise exception using errcode = 'MXT35';
    exception
      when sqlstate 'MXT35' then null;
      when lock_not_available then
        raise exception using errcode = 'MX000',
          message = 'El arreglo C-F35 NO se aplicó, no se tocó nada: la app estaba usando el banco en ese momento y no se pudo hacer '
                    'la prueba. Vuelve a pegarlo en un minuto.';
      when others then
        v_err := sqlstate || ': ' || left(sqlerrm, 300);
    end;
    if v_err is not null or v_res is distinct from
         'seguro=ZZ PRUEBA ARREGLO SEGURO MASCOTA peaje=ZZ PRUEBA ARREGLO PEAJE 0417 tienda=sin marca aviso=t '
         'otra=ZZ PRUEBA ARREGLO PANTALLIN 866 video=ZZ PRUEBA ARREGLO PANTALLIN 866 '
         'lote=ZZ PRUEBA ARREGLO PANTALLIN 867,ZZ PRUEBA ARREGLO PANTALLIN 867 otra_vez=Casavigil '
         'vuelto=ZZ PRUEBA ARREGLO RIEGO 0101 freno=no se deja correccion=ignorado nuevo=ZZ PRUEBA ARREGLO ESPEJO 0103 se_va=avisa'
       or exists (select 1 from public.cuentas c where c.codigo = v_cta)
       or exists (select 1 from public.movimientos_banco m where m.cuenta = v_cta)
       or exists (select 1 from public.archivos_banco a where a.cuenta = v_cta) then
      raise exception using errcode = 'MX000',
        message = format('El arreglo C-F35 NO se aplicó, no se tocó nada: la prueba no salió como se espera (%s). Avisa.',
                         coalesce(v_err, v_res, 'no salió nada'));
    end if;
    v_filas := v_filas || 'ok: probado con una cuenta de prueba que se deshizo al momento (no quedó nada): dos cargos del mismo monto, cada uno marcado de su gemelo; el gemelo de verdad que llega después de otro, o junto con él, marcado también; el cargo ya contestado que vuelve a llegar, marcado; y el que Plaid quitó y mandó otra vez, marcado'::text;
    v_filas := v_filas || 'ok: «es el mismo» que un cargo que Plaid ya quitó no se deja decir (el cargo se quedaría fuera): probado'::text;
    v_filas := v_filas || 'ok: la corrección de un cargo que Plaid después quita se va con él, y su reemplazo queda marcado del cargo del banco: probado'::text;
    v_filas := v_filas || 'ok: si Plaid quita el cargo que contaba y el del banco ya estaba ignorado por ser el mismo, la carga lo avisa: probado'::text;
  else
    v_filas := v_filas || 'ok: no hay una cuenta libre para la prueba (1096, 1095 o 1094); la importación nueva se comprobó en la función'::text;
  end if;
  -- las huellas, selladas con lo de hoy, y las protecciones del banco en verde
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from public.fn_banco_huellas() h
    full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F35 NO se aplicó, no se tocó nada: las huellas del banco no quedaron selladas (%s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c
   where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F35 NO se aplicó, no se tocó nada: las protecciones del banco no quedaron en verde. Lo que dicen: %s',
                       coalesce(left(v_det, 600), 'no salió su fila'));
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
      message = format('El arreglo C-F35 NO se aplicó, no se tocó nada: las huellas del libro no quedaron selladas (%s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle::text into v_ok, v_det from public.fn_verificar_cadena() c where c.control = 'triggers';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo C-F35 NO se aplicó, no se tocó nada: las protecciones del libro no quedaron en verde. Lo que dicen: %s',
                       coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  if v_ya is distinct from (not v_sello) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F35 NO se aplicó, no se tocó nada: lo que había en la base no era ni el banco de antes ni el de este '
                'arreglo, tal cual (sus huellas cambiaron de una forma que no se espera). Pega la c6-banco.sql de hoy, entera.';
  end if;
  v_filas := v_filas || format(case when v_ya then 'ok: ya tenía las huellas del banco (%s) y las del libro (%s) selladas con esto, y sus protecciones siguen en verde'
                                    else 'ok: las huellas del banco (%s) y las del libro (%s), selladas con lo de hoy, y sus protecciones en verde' end,
                               (select count(*) from public.fn_banco_huellas()), (select count(*) from public.fn_libro_huellas()));
  if current_setting('mx_cf35.foto', true) is distinct from (select md5(concat_ws('|',
            (select count(*) || ':' || coalesce(md5(string_agg(md5(concat_ws('~', m.id, m.estado, m.asiento_id, m.casado_regla, m.estado_motivo, m.posible_duplicado_de, m.duplicado, md5(coalesce(m.propuesta::text, '')))), '' order by m.id)), '') from public.movimientos_banco m),
            (select count(*) from public.archivos_banco),
            (select count(*) || ':' || coalesce(max(a.cadena_pos), 0) from public.asientos a),
            (select count(*) from public.asiento_lineas),
            (select count(*) || ':' || coalesce(md5(string_agg(md5(to_jsonb(p)::text), '' order by p.id)), '') from public.prestamos p)))) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo C-F35 NO se aplicó, no se tocó nada: los movimientos del banco, sus marcas, los asientos o los préstamos no '
                'quedaron como estaban (¿alguien usaba la app en ese momento?). Vuelve a pegarlo en un minuto; si se repite, avisa.';
  end if;
  v_filas := v_filas || 'ok: nada de lo guardado cambió: los movimientos del banco y sus marcas, las cargas, los asientos y los préstamos siguen como estaban'::text;
  v_filas := v_filas || 'ok: lo que ya entró no se vuelve a marcar. Puede haber pares de antes que cuentan dos veces: corre la consulta de duplicados que va con este arreglo (solo lee) y revisa uno por uno los que salgan «marcado de OTRO», «SIN LIGAR» o «antes del corte»'::text;
  v_filas := v_filas || case when v_ya then 'ok: listo, ya estaba todo puesto. Si no tocaste «Casar otra vez» en Contabilidad → Bandeja después de pegarlo la primera vez, tócalo una vez'
                             else 'ok: listo. Ahora, en Contabilidad → Bandeja, toca «Casar otra vez» una vez (lo pendiente se vuelve a proponer con la marca nueva; lo que se propone no cambia)' end;
  perform set_config('mx_cf35.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_cf35.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
