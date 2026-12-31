-- =====================================================================
-- Arreglo del 2-ene-2027: UN ZELLE, UN ACH O UN CHEQUE NO ES EL CARGO DE
-- UN RECIBO PAGADO CON TARJETA (C-F59). Pone al día el banco y la Bandeja,
-- los dos a la vez. Va DESPUÉS del arreglo del 24-dic («un cargo que es la
-- suma de varios gastos»): sin él no entra, y lo dice. Se pega ENTERO en el
-- SQL Editor y se ejecuta (Run) de una vez. Pegarlo otra vez no cambia
-- nada: dice «ya tenía».
--
-- ES UNA SOLA ORDEN: un bloque que lo hace todo (mirar antes, poner lo
-- nuevo, las marcas y comprobarlo), y detrás solo la consulta que enseña
-- las filas. O entra todo, o nada. Por eso, si al editor le llega el texto
-- cortado, no queda nada puesto: lo normal es que salga un error de
-- sintaxis, en inglés (también cuando el corte cae a mitad de la consulta
-- del final). Hay dos cortes que no dan error y dejan un «Success» sin
-- ninguna fila: dentro de estos comentarios del principio (no se puso nada)
-- y justo donde acaba el bloque (se puso todo y solo se perdió la consulta
-- de las filas). Desde fuera no se distinguen, y da igual: SI SALE «Success»
-- SIN FILAS, PEGA OTRA VEZ EL ARCHIVO ENTERO: él te dice si ya estaba puesto.
--
-- LO QUE HAY QUE VER: 8 filas, todas empezando por «ok:». Si sale otra
-- cosa: un error en español dice él mismo qué hacer; con un «Success» sin
-- filas se pega otra vez, entero; una fila que empieza por «NO:» o un error
-- en inglés es parar y avisar (salvo el de «canceling statement», más abajo).
--
-- QUÉ TRAE
--   1. UN ZELLE NO ES UNA COMPRA CON TARJETA. Un pago por Zelle, por ACH o
--      con cheque desde la cuenta del banco se quedaba frenado («Hay un
--      recibo que se le parece, pero con otro total») porque había un
--      recibo de un monto parecido… que se había pagado con tarjeta, y
--      registrarlo pedía escribir un motivo cada vez. Ya no: entre un pago
--      así y un recibo pagado con tarjeta, que los montos se parezcan no
--      cuenta. Si el banco NOMBRA al comercio del recibo, se sigue
--      preguntando, como antes. En una tarjeta de crédito no cambia nada.
--      Ante la duda se sigue frenando: solo cuenta el pago que dice
--      «Zelle», el ACH como lo escribe el banco («ORIG CO NAME») y el
--      cheque con su número.
--   2. LO MISMO EN LA BANDEJA. La tarjeta de un Zelle ya no dice «Anotaste
--      en Operaciones un gasto parecido…» por un gasto que se pagó con la
--      tarjeta de esa cuenta, ni espera por un recibo de tarjeta de un
--      total parecido.
--   3. EL MOVIMIENTO QUE YA TIENE SU GASTO UNIDO NO SE SEÑALA OTRA VEZ.
--      Cuando entraba otro recibo del mismo comercio, el banco señalaba con
--      «llegó su recibo» también el movimiento que ya estaba unido a su
--      gasto, y el control salía en rojo sin que hubiera nada dos veces.
--      Ya no. El recibo por el MISMO monto sí se sigue diciendo.
--
-- NO REGISTRA NADA, NO UNE NADA Y NO DESHACE NADA: no toca ningún
-- movimiento, asiento, recibo ni registro. Cambia funciones del banco y de
-- la Bandeja y pone dos nuevas, que solo leen. Ninguna función nueva con
-- permisos de dueño de la base, y ninguna para quien no tiene sesión. NO
-- HACE FALTA PUBLICAR NI ACTUALIZAR LA APP: la de hoy sirve tal cual.
--
-- CÓMO LLEVA LAS FUNCIONES. Casi todas van enteras, tal cual están en
-- c6-banco.sql y c17-bandeja.sql de hoy. Dos que son enormes y en las que
-- cambian pocas líneas van «por tramos»: aquí están las líneas que
-- cambian, y las demás las copia de la función que ya está en la base.
-- Antes mira que esa función sea la del 24-dic, y después que haya quedado
-- la de la capa de hoy, por su huella, como todas. Este archivo no se edita
-- a mano: lo hace pruebas/conta/arreglo-enero-banco.py.
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera: el arreglo del
-- 24-dic puesto (o ya este), cada función que cambia tal como la dejó su
-- último pegado, las huellas del banco y del libro selladas, sus
-- protecciones en verde y, sin cambios, lo que dice quién es el dueño. Si
-- no, se para con un error («NO se aplicó, no se tocó nada») y dice qué
-- hacer. AL FINAL lo comprueba en la base, sella otra vez las huellas del
-- banco y del libro, y cuenta, sin registrar nada, cuántos movimientos
-- dejan de esperar por esto.
--
-- SI DICE «la base estaba ocupada» o «la base tardó más de lo que el editor
-- espera»: no se tocó nada. Se vuelve a pegar en un minuto, mejor con la
-- app cerrada; si vuelve a salir, avisa.
--
-- SI SALE UN ERROR EN INGLÉS QUE EMPIEZA POR «canceling statement»: tampoco
-- se aplicó nada (la base cortó el pegado fuera del bloque, donde no se
-- puede decir en español). Espera un minuto y pégalo otra vez; si vuelve a
-- salir, avisa.
--
-- SI LA PANTALLA SE QUEDA SIN CONEXIÓN O SE CIERRA A MEDIAS: la base o lo
-- acaba entero o no pone nada, nunca la mitad. Pega otra vez el archivo
-- entero: él dice si ya estaba puesto.
--
-- CUÁNDO NO PEGAR: de 5:55 a 6:50 de la mañana, ni de 3:45 a 4:05 de la
-- tarde, hora de Miami (a esas horas la base trabaja sola). Si una de esas
-- tareas arranca mientras se pega, puede negarse con «algo de lo guardado
-- cambió mientras se pegaba»: no se aplicó nada, y se pega otra vez.
--
-- DESPUÉS DE PEGARLO, en la misma sentada: en la app, en la Bandeja del
-- banco, tocar «Casar otra vez», arriba. Así los movimientos que esperaban
-- frenados se miran otra vez con la regla nueva (la última fila lo
-- recuerda).
-- =====================================================================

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
    array['fn_banco_version()', 'cb3dc24b06562e8f8776041b8a105d52', '7771a0e812bc873bda3b3257be666380', 'c6', '0000', 'i|search_path=public, pg_temp', ''],
    array['fn_banco_no_tarjeta(text,text,text,text)', '-', 'aed1251593f23f734177402a74e32395', 'c6', '0000', 'i|search_path=public, pg_temp', ''],
    array['fn_banco_tickets_llegados(text[],uuid,boolean)', '1c20d71b6a6c2de9348eee978b39fd0b', 'adcdd1eab834bf2f06eb6be28d937095', 'c6', '0000', 's|search_path=public, pg_temp', ''],
    array['fn_banco_casar_interno(text,date,uuid,boolean)', 'dfcb6e92a8a40d03c6f1ead041cb2829', 'cee1b1562dfe605e8b99dc73c208ef7f', 'c6', '0000', 'v|search_path=public, pg_temp|jit=off', '1228'],
    array['fn_banco_clasificar(uuid,jsonb,text)', 'f5f01bf332f86e651da5acaef152b6e3', 'c9af92978f9f321cb0acb763f24c99cf', 'c6', '1010', 'v|search_path=public, pg_temp', ''],
    array['fn_banco_control(text,text[])', '904ad2e6b72a2d79c90c987b71af0c6b', '618829bd98fa3620f8bb19619010795d', 'c6', '0010', 'v|search_path=public, pg_temp|jit=off', '1763'],
    array['fn_bandeja_precondiciones()', '16ddb3795618fd80ba7afae5ece7c4ca', 'ffd8ef2ed59ba659c1039ba7738b8a43', 'c17', '0000', 's|search_path=public, pg_temp', ''],
    array['fn_bandeja_version()', 'cb3dc24b06562e8f8776041b8a105d52', '7771a0e812bc873bda3b3257be666380', 'c17', '0010', 'i|search_path=public, pg_temp', ''],
    array['fn_bandeja_no_tarjeta(text,text,text,text)', '-', 'aed1251593f23f734177402a74e32395', 'c17', '0010', 'i|search_path=public, pg_temp', ''],
    array['fn_bandeja_otros_recibos(uuid)', '5ba949a6ac0e6c700b2629e2636c80ed', 'd03c3e1e0f2ae033086a025b83bdfd1d', 'c17', '0010', 's|search_path=public, pg_temp', ''],
    array['fn_bandeja_sin_foto_lote(uuid)', '755d39fe65f0be7cc62c428c66b5ee78', 'adabac1fd00def30f60a4ae38afa8c27', 'c17', '0010', 's|search_path=public, pg_temp', ''],
    array['fn_bandeja_sin_foto_de(uuid[],jsonb)', 'a48330dbefa5a082a2a14430df9107d7', 'e8e5c0782b7b3b95d7194e80488ee5df', 'c17', '0010', 's|search_path=public, pg_temp', '']];
  -- y la huella del texto de cada comentario que se pone
  c_com   constant text[][] := array[
    array['fn_banco_clasificar(uuid,jsonb,text)', 'e718c0dc1d96b13e3b339fdc6e701491'],
    array['fn_banco_control(text,text[])', '6aa5a16386f76fd7e435e424f907e9ac'],
    array['fn_banco_version()', 'e54c21f9bf84b46c737782a85cd5934f'],
    array['fn_banco_no_tarjeta(text,text,text,text)', '65bfd4ef65cf56db0b072c48e9d2c088'],
    array['fn_bandeja_precondiciones()', '8ec309ab7df50478b561c80239ea2d64'],
    array['fn_bandeja_version()', 'de6b9e1947354b6761af63fc77f8f51c'],
    array['fn_bandeja_no_tarjeta(text,text,text,text)', '824366059395bf14fc7366a845337d62'],
    array['fn_bandeja_otros_recibos(uuid)', '195d9f09d98d95ee25defbba8733d77f'],
    array['fn_bandeja_sin_foto_lote(uuid)', '828363e21b4314ba17092b1a09dc6410'],
    array['fn_bandeja_sin_foto_de(uuid[],jsonb)', 'de78c57295386883b9c946a5665a180d']];
  c_foto  constant text := $mx_foto$
    select md5(concat_ws('|',
      (select count(*) || ':' || coalesce(md5(string_agg(md5(concat_ws('~', m.id, m.estado, m.asiento_id, m.casado_clase, md5(coalesce(m.propuesta::text, '')))), '' order by m.id)), '')
         from public.movimientos_banco m),
      (select count(*) || ':' || coalesce(max(a.cadena_pos), 0) from public.asientos a),
      (select count(*) from public.asiento_lineas),
      (select count(*) || ':' || coalesce(md5(string_agg(md5(concat_ws('~', r.id, r.estado, r.total, r.proyecto_id, r.co, r.categoria, r.contabilizado_en)), '' order by r.id)), '')
         from public.recibos r),
      (select count(*) || ':' || coalesce(md5(string_agg(md5(concat_ws('~', d.tabla, d.documento_id, d.estado, d.codigo, d.asiento_id, d.firma)), '' order by d.tabla, d.documento_id)), '')
         from public.puente_documentos d),
      (select count(*) || ':' || coalesce(md5(string_agg(md5(u::text), '' order by u.id)), '') from public.puente_en_banco u),
      (select count(*) || ':' || coalesce(md5(string_agg(b.id::text || coalesce(b.deshecho_el::text, ''), ',' order by b.id)), '') from public.bandeja_hechos b),
      (select count(*) || ':' || coalesce(md5(string_agg(b.clave || b.accion || b.datos::text || b.solo::text || b.activa::text, ',' order by b.clave)), '')
         from public.bandeja_memoria b),
      (select count(*) || ':' || count(*) filter (where bc.deshecho_el is null) from public.banco_casados bc),
      (select md5(to_jsonb(g)::text) from public.bandeja_config g where g.id = 1)))$mx_foto$;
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
  foreach v_x in array array['es_dueno', 'fn_banco_apertura_aviso', 'fn_banco_apertura_estado', 'fn_banco_apertura_opciones', 'fn_banco_apertura_previas',
                             'fn_banco_asiento', 'fn_banco_asiento_edgar', 'fn_banco_casar_lineas', 'fn_banco_casar_transferencia', 'fn_banco_cheque_num',
                             'fn_banco_clase_de', 'fn_banco_cobro_reclama', 'fn_banco_comercio', 'fn_banco_contexto', 'fn_banco_contexto_facturas',
                             'fn_banco_criterio_libro', 'fn_banco_deposito_explicado', 'fn_banco_dice', 'fn_banco_dijo_no', 'fn_banco_es_accionista',
                             'fn_banco_es_propia', 'fn_banco_exigir_dueno', 'fn_banco_firma', 'fn_banco_firma_mov', 'fn_banco_lados',
                             'fn_banco_lados_linea', 'fn_banco_limpio', 'fn_banco_lineas_libres', 'fn_banco_marca', 'fn_banco_norm',
                             'fn_banco_obra_de', 'fn_banco_otro_lado', 'fn_banco_otro_total', 'fn_banco_pool', 'fn_banco_proc',
                             'fn_banco_proponer', 'fn_banco_prov_mira', 'fn_banco_recibo_nombra', 'fn_banco_resumen', 'fn_banco_sanar',
                             'fn_banco_suma', 'fn_banco_tipo_cuenta', 'fn_banco_tomar', 'fn_banco_tr_fecha', 'fn_banco_transferencia_bloqueo',
                             'fn_banco_ventana', 'fn_bandeja_dia_compra', 'fn_bandeja_exigir_dueno', 'fn_bandeja_factura_cargo', 'fn_bandeja_misma_tienda',
                             'fn_bandeja_no_compra', 'fn_bandeja_nombra_cuadra', 'fn_bandeja_nombra_palabras', 'fn_bandeja_suma', 'fn_bandeja_usd',
                             'fn_desde_editor', 'fn_fecha_miami', 'fn_puente_corte', 'fn_puente_cuenta_de', 'fn_puente_cuenta_gasto_mal',
                             'fn_puente_cuenta_mal', 'fn_puente_es_mano_de_obra', 'fn_puente_monto', 'fn_puente_normalizar', 'fn_puente_recibo',
                             'fn_puente_recibo_candados', 'fn_puente_recibo_plan', 'fn_puente_recibos_suma_mirar', 'fn_puente_ultimos4', 'fn_puente_version',
                             'fn_puentes_en_banco_igual', 'fn_puentes_factura_partes'] loop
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

-- ---------------------------------------------------------------------
-- 2 · EL BANCO (c6): lo de la c6-banco.sql de hoy, en su orden: la regla
--     nueva (¿este movimiento no puede ser una compra con tarjeta?), lo que
--     se señala con «llegó su recibo», casar, clasificar y el control. Aquí
--     nadie ve nada a medias: lo que se pone no existe para la app hasta
--     que el bloque entero acaba.
-- ---------------------------------------------------------------------
  v_quien := 'la app abierta en algún aparato, u otro pegado a la vez';

  v_paso := 'fn_banco_no_tarjeta(text,text,text,text)';
  execute $mx_e59$
create or replace function public.fn_banco_no_tarjeta(p_cuenta_tipo text, p_tipo text, p_cheque text, p_dn text)
returns boolean
language sql
immutable
set search_path = public, pg_temp
as $$
  select coalesce(p_cuenta_tipo, '') = 'banco'
         and upper(btrim(coalesce(p_tipo, ''))) not in ('POS', 'ATM')
         and ((coalesce(p_dn, '') ~ '(^| )ZELLE( |$)' and coalesce(p_dn, '') !~ '(^| )(CARD|CHECKCARD|POS|PURCHASE)( |$)')
              or coalesce(p_dn, '') ~ '(^| )ORIG CO NAME( |$)'
              or (upper(btrim(coalesce(p_tipo, ''))) = 'CHECK' and btrim(coalesce(p_cheque, '')) ~ '^0*[1-9][0-9]*$')
              or coalesce(p_dn, '') ~ '^(CHECK|CHEQUE) ?#? ?[0-9]{1,10}$')
$$;
$mx_e59$;
  execute $mx_e59$
revoke execute on function public.fn_banco_no_tarjeta(text, text, text, text) from public, anon, authenticated, service_role;
$mx_e59$;

  v_paso := 'fn_banco_tickets_llegados(text[],uuid,boolean)';
  execute $mx_e59$
create or replace function public.fn_banco_tickets_llegados(p_cuentas text[] default null, p_mov uuid default null,
                                                            p_todos boolean default false)
returns table (movimiento_id uuid, cuenta text, fecha date, monto numeric, asiento_id uuid, orden int, recibo text, numero text,
               fdoc date, linea_monto numeric, repartido text, obras int, descartado boolean)
language plpgsql
stable
set search_path = public, pg_temp
as $f$
begin
  -- (Con EXECUTE: se planea con los filtros que de verdad trae. Con los de
  -- «si viene nulo, todo» el planificador creía que había cinco cargos
  -- clasificados y juntaba cada línea de la cuenta con cada cargo: con un
  -- año de banco, más de 3 s en 17.6 en cada «Casar».)
  return query execute $q$
    with cl as materialized (
      -- (los cargos clasificados del alcance, una vez)
      select m.id, m.cuenta, m.fecha, m.monto, m.fecha_transaccion, m.cheque, m.desc_norm, m.propuesta,
             -- (C-F59: ¿ya tiene su gasto unido? La unión vale mientras viva el asiento del registro)
             exists (select 1 from puente_en_banco u
                      where u.asiento_id = m.asiento_id and u.suelto_el is null and u.origen <> 'no') as unido
        from movimientos_banco m
       where m.estado = 'casado' and m.casado_clase = 'clasificado' and m.fecha >= (select fn_puente_corte())
  $q$
  || case when p_cuentas is not null then ' and m.cuenta = any ($1)' else '' end
  || case when p_mov is not null then ' and m.id = $2' else '' end
  || $q$
    ),
    -- (C-F47) LAS SUMAS de los cargos ya registrados, UNA vez para todos (preguntarla por cada pareja pasaba de los 8 segundos)
    sm as materialized (
      select z.movimiento, y.v->>'recibo' as recibo
        from fn_banco_suma(case when $2 is not null then array[$2] end, null, true) z
        cross join lateral jsonb_array_elements(z.partes) y(v)
       where not $3
      union all
      -- (y los que el cargo ya lleva: los que estaban en el libro cuando se registró con ellos. Si uno se rehízo —se corrigió su obra— no es
      -- «otro total»: la siguiente pasada lo vuelve a casar, o lo dice «un movimiento, un casado». Tampoco para
      -- la conciliación: ese dinero no está en el asiento del cargo, así que no puede estar dos veces)
      select m0.id, q.r
        from movimientos_banco m0
        join asientos a0 on a0.id = m0.asiento_id and a0.procedencia ? 'recibos_ya_en_libro'
        cross join lateral jsonb_array_elements_text(a0.procedencia->'recibos_ya_en_libro') q(r)
       where m0.estado = 'casado' and m0.casado_clase = 'clasificado' and ($2 is null or m0.id = $2)
    ),
    lib as materialized (
      -- (con OTRO total: primero las líneas LIBRES de las cuentas de esos
      -- cargos —pocas: casi todo casa con su movimiento—; después, de ellas,
      -- las de un recibo en los días de esos cargos, buscando su asiento
      -- una por una; y al final, los cargos de su cuenta en esos días. Al
      -- revés, el planificador juntaba cada línea de los recibos con cada
      -- cargo clasificado de dos meses antes de saber si estaba libre: con
      -- un año de banco, más de 8 s en cada «Casar» y en cada conciliación
      -- de una tarjeta)
      select l.asiento_id, l.orden, l.cuenta, l.monto
        from asiento_lineas l
       where exists (select 1 from cl)
         and l.cuenta = any ((select array_agg(distinct cl.cuenta) from cl)::text[])
         and not exists (select 1 from banco_casado_lineas bl where bl.asiento_id = l.asiento_id and bl.orden = l.orden and bl.vigente)
    ),
    lr as materialized (
      select l.asiento_id, l.orden, l.cuenta, l.monto, a.origen_id, a.numero, f.fdoc,
             (select r.proveedor from recibos r
               where r.id = (case when a.origen_id ~ '^-?[0-9]{1,18}$' then a.origen_id::bigint end)) as proveedor
        from lib l
        cross join lateral (select a.* from asientos a where a.id = l.asiento_id offset 0) a
        cross join lateral (select coalesce(case when a.procedencia->>'fecha_documento' ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
                                                  then (a.procedencia->>'fecha_documento')::date end, a.fecha_contable) as fdoc) f
       where a.origen_tabla = 'recibos' and a.fecha_contable >= (select fn_puente_corte())
         and f.fdoc between (select min(cl.fecha) - 60 from cl) and (select max(cl.fecha) + 3 from cl)
         and a.camino not in ('reverso', 'reverso_automatico') and not a.reversible
         and not exists (select 1 from asientos x where x.reversa_a = a.id and x.camino in ('reverso', 'reverso_automatico'))
    ),
    -- (Ronda 4: las partes de un ticket REPARTIDO —la misma foto en dos o
    -- más recibos, con su línea libre—, y los cargos que suman, en los días
    -- de la compra, como R1)
    lg as materialized (
      select l.asiento_id, l.orden, l.cuenta, l.monto, l.origen_id, l.numero, l.fdoc, btrim(rc.ruta) as ruta, rc.id as rid,
             rc.proyecto_id
        from lr l
        join recibos rc on rc.id = (case when l.origen_id ~ '^-?[0-9]{1,18}$' then l.origen_id::bigint end)
       where nullif(btrim(rc.ruta), '') is not null
    ),
    grp as (
      select g.cuenta, g.ruta, sum(g.monto) as total, min(g.fdoc) as f1, max(g.fdoc) as f2,
             string_agg(g.rid::text, ',' order by g.rid) as refs, count(distinct coalesce(g.proyecto_id, ''))::int as obras
        from lg g
       group by g.cuenta, g.ruta
      having count(*) >= 2
    ),
    gm as (
      select m.id, m.cuenta, m.fecha, m.monto, g.ruta, g.refs, g.obras,
             exists (select 1 from lg x where x.cuenta = g.cuenta and x.ruta = g.ruta
                        and coalesce(m.propuesta->'descartados', '[]'::jsonb) ? (x.asiento_id::text || ':' || x.orden)) as descart
        from cl m
        join grp g on g.cuenta = m.cuenta and g.total = m.monto
                  and g.f1 >= (case when m.fecha_transaccion is not null then least(m.fecha_transaccion, m.fecha) - 3
                                    else m.fecha - 7 end)
                  and g.f2 <= m.fecha + 3
    )
    select m.id, m.cuenta, m.fecha, m.monto, l.asiento_id, l.orden, a.origen_id, a.numero, f.fdoc, l.monto, null::text, null::int,
           coalesce(m.propuesta->'descartados', '[]'::jsonb) ? (l.asiento_id::text || ':' || l.orden)
      from cl m
      join asiento_lineas l on l.cuenta = m.cuenta and l.monto = m.monto
      join asientos a on a.id = l.asiento_id
      cross join lateral (select coalesce(case when a.procedencia->>'fecha_documento' ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
                                                then (a.procedencia->>'fecha_documento')::date end, a.fecha_contable) as fdoc) f
     where a.origen_tabla = 'recibos' and a.fecha_contable >= (select fn_puente_corte())
       and a.camino not in ('reverso', 'reverso_automatico') and not a.reversible
       and not exists (select 1 from asientos x where x.reversa_a = a.id and x.camino in ('reverso', 'reverso_automatico'))
       and not exists (select 1 from banco_casado_lineas bl where bl.asiento_id = l.asiento_id and bl.orden = l.orden and bl.vigente)
       and fn_banco_ventana(m.fecha, m.fecha_transaccion, m.cheque, f.fdoc, l.monto, false, null, null, null) = 'fuerte'
       and ($3 or not (coalesce(m.propuesta->'descartados', '[]'::jsonb) ? (l.asiento_id::text || ':' || l.orden)))
    union all
    select m.id, m.cuenta, m.fecha, m.monto, l.asiento_id, l.orden, l.origen_id, l.numero, l.fdoc, l.monto, null::text, null::int,
           coalesce(m.propuesta->'descartados', '[]'::jsonb) ? (l.asiento_id::text || ':' || l.orden)
      from lr l
      join cl m on m.cuenta = l.cuenta and m.fecha between l.fdoc - 3 and l.fdoc + 60
     where m.monto <> l.monto and sign(m.monto) = sign(l.monto)
       and fn_banco_comercio(l.proveedor, m.desc_norm)
       -- (C-F59: el que ya tiene su gasto unido no es «otro total» de otro recibo de ese comercio)
       and not m.unido
       and fn_banco_ventana(m.fecha, m.fecha_transaccion, m.cheque, l.fdoc, m.monto, false, null, null, null) = 'fuerte'
       and ($3 or not (coalesce(m.propuesta->'descartados', '[]'::jsonb) ? (l.asiento_id::text || ':' || l.orden)))
       -- (si un ticket repartido suma ese cargo, sus partes no son «otro total»)
       and not exists (select 1 from gm g where g.id = m.id and ($3 or not g.descart))
       -- (C-F47: ni el que con otros gastos suma justo ese cargo: se pregunta por todos juntos, y «corrige su total» sería mal consejo.
       -- La conciliación —con $3— sí lo sigue viendo: el dinero está dos veces, y no se confirma así)
       and not exists (select 1 from sm where sm.movimiento = m.id and sm.recibo = l.origen_id)
    union all
    select m.id, m.cuenta, m.fecha, m.monto, x.asiento_id, x.orden, x.origen_id, x.numero, x.fdoc, x.monto, m.refs, m.obras, m.descart
      from gm m
      join lg x on x.cuenta = m.cuenta and x.ruta = m.ruta
     where $3 or not m.descart
  $q$
  using p_cuentas, p_mov, coalesce(p_todos, false);
end $f$;
$mx_e59$;
  execute $mx_e59$
revoke execute on function public.fn_banco_tickets_llegados(text[], uuid, boolean) from public, anon, authenticated, service_role;
$mx_e59$;

  v_paso := 'fn_banco_casar_interno(text,date,uuid,boolean)';
  -- (por tramos: de sus 1238 líneas, 1221 son las que ya están en la base; aquí van las otras)
  if (select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) from pg_proc p where p.oid = to_regprocedure('public.fn_banco_casar_interno(text,date,uuid,boolean)')) is distinct from 'cee1b1562dfe605e8b99dc73c208ef7f' then
    v_l := string_to_array(replace((select p.prosrc from pg_proc p where p.oid = to_regprocedure('public.fn_banco_casar_interno(text,date,uuid,boolean)')), chr(13), ''), chr(10));
    execute $mx_e59$
create or replace function public.fn_banco_casar_interno(p_cuenta text, p_desde date, p_mov uuid, p_proponer boolean default true)
returns jsonb
language plpgsql
set search_path = public, pg_temp
set jit = off
as $$
$mx_e59$ || array_to_string(v_l[2:852], chr(10)) || $mx_e59$
         -- (2-ene-2027, C-F59) Y, de cada cargo, si NO PUEDE SER UNA COMPRA CON
         -- TARJETA (fn_banco_no_tarjeta: un Zelle, un ACH o un cheque de la
         -- cuenta del banco; con la columna del cheque tal cual, no la del
         -- pool, que también trae el número leído del texto), y de cada
         -- línea, si su recibo se pagó CON TARJETA (lo dice su asiento:
         -- procedencia.reglas.tarjeta, la tarjeta con que c3 lo contabilizó).
         -- Entre esos dos el parecido de los montos no cuenta; el del nombre
         -- del comercio, sí.
         pc as materialized
               (select p.id, p.cuenta, p.monto, p.fecha, string_to_array(coalesce(p.dn, ''), ' ') as pal,
                       case when p.ftx is not null then least(p.ftx, p.fecha) - 3 else p.fecha - 7 end as desde,
                       fn_banco_no_tarjeta(p.tipo, p.tipo_banco, (select mb.cheque from movimientos_banco mb where mb.id = p.id), p.dn) as nt
$mx_e59$ || array_to_string(v_l[856:862], chr(10)) || $mx_e59$
                                '{}'::text[]) as pal,
                       coalesce(jsonb_typeof(l.procedencia->'reglas'->'tarjeta') = 'object', false) as tj
$mx_e59$ || array_to_string(v_l[864:875], chr(10)) || $mx_e59$
                          where ((abs(l.monto - p.monto) <= 0.12 * greatest(abs(l.monto), abs(p.monto)) and not (p.nt and l.tj))
$mx_e59$ || array_to_string(v_l[877:1227], chr(10)) || $mx_e59$
end $$;$mx_e59$;
  end if;
  execute $mx_e59$
revoke execute on function public.fn_banco_casar_interno(text, date, uuid, boolean) from public, anon, authenticated, service_role;
$mx_e59$;

  v_paso := 'fn_banco_clasificar(uuid,jsonb,text)';
  execute $mx_e59$
create or replace function public.fn_banco_clasificar(p_movimiento uuid, p_lineas jsonb, p_motivo text default null)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  m        movimientos_banco;
  v_l      jsonb;
  v_i      int := 0;
  v_n      int;
  v_sobra  text;
  v_monto  numeric;
  v_suma   numeric := 0;
  v_lineas jsonb;
  v_c      cuentas;
  v_signo  int;
  v_res    jsonb;
  v_cand   text;
  v_motivo text := fn_banco_limpio(p_motivo);
  v_cxc    text := fn_puente_cuenta_de('cxc');
  v_ret    text := fn_puente_cuenta_de('retencion_cxc');
  v_cxp    text := fn_puente_cuenta_de('cxp');
  v_costo  boolean := false;
  v_debil  text;
  v_cuota  text;
  v_tipo   text;
  v_4920   boolean := false;
  v_baja   boolean := false;
  v_intc   text := coalesce((select d.cuenta from banco_descriptores d where d.clave = 'interes'), '4910');
  v_ap     jsonb;
  v_otro   text;
  v_otro_l jsonb;
  v_fac    facturas;
  v_fac_abierto numeric;
  v_bdj    text;
  v_ol     jsonb;
  v_personal boolean := false;
  v_acc    text;
  v_noacc  int;
  v_expl   text;
  v_contr  text;
  v_pila   text;
  v_freno  text;
  v_rid    bigint;
  v_exacto boolean := false;
  v_sfr    recibos;
  v_sfk    cuentas;
  v_sf     jsonb;
  v_sfc    jsonb;
  v_rids   bigint[] := '{}';
  v_nl     jsonb := '[]'::jsonb;
  v_enl    jsonb := '[]'::jsonb;
  v_falt   bigint[] := '{}';
  v_casa   jsonb := '[]'::jsonb;
  v_ya     numeric := 0;
begin
  perform fn_banco_exigir_dueno();
  m := fn_banco_tomar(p_movimiento);
  if jsonb_typeof(p_lineas) is distinct from 'array' or jsonb_array_length(p_lineas) = 0 then
    raise exception using errcode = '22023', message = 'Di de qué es: una lista de líneas ({"cuenta": "…", …}).';
  end if;
  -- (20-dic-2026, C-F43) CON SU GASTO DE OPERACIONES SIN FOTO. Una sola línea
  -- {"recibo": N} (y "exacto": true cuando entra solo): este CARGO es la
  -- compra que Edgar anotó en Operaciones sin foto (recibos.estado =
  -- 'sin_foto'), y se registra con la cuenta de su categoría, su obra y su
  -- CO. La cuenta, la obra y el CO son los del gasto: si llegan otros, no
  -- se registra. El recibo queda quieto, con sus candados, ANTES de
  -- escribir nada: el mismo orden que su puente (la fila del recibo, sus
  -- candados, el libro), así la foto que se sube en ese instante espera en
  -- vez de cruzarse. Aquí la línea pasa a ser una línea normal (la cuenta,
  -- la obra, el CO, su nota): todos los frenos de abajo la miran como a
  -- cualquier otra. LA REGLA (que ese gasto cuadra con este cargo, y con
  -- «exacto» que es el único) se mira más abajo, con la propuesta ya al día.
  if exists (select 1 from jsonb_array_elements(p_lineas) x where jsonb_typeof(x) = 'object' and (x ? 'recibo' or x ? 'exacto')) then
    -- (C-F47) UNA línea por gasto: uno solo ({"recibo": N}), o los que SUMAN el cargo (de 2 a 20, y nunca con «exacto»)
    v_n := jsonb_array_length(p_lineas);
    if v_n > 20 or m.monto >= 0
       or exists (select 1 from jsonb_array_elements(p_lineas) y
                   where jsonb_typeof(y) <> 'object' or coalesce(y->>'recibo', '') !~ '^-?[0-9]{1,18}$'
                      or (v_n > 1 and y ? 'exacto')
                      or exists (select 1 from jsonb_object_keys(y) k where k not in ('recibo', 'exacto', 'cuenta', 'proyecto_id', 'co')))
       or (select count(distinct y->>'recibo') from jsonb_array_elements(p_lineas) y) <> v_n then
      raise exception using errcode = '22023',
        message = 'Con sus gastos de Operaciones se registra un CARGO, con una línea por gasto: {"recibo": N} (la cuenta, la obra y el '
                  'CO son los de ese gasto; sin monto, tercero ni factura).';
    end if;
    v_rid := (select min((y->>'recibo')::bigint) from jsonb_array_elements(p_lineas) y);
    v_exacto := coalesce(p_lineas->0->>'exacto', '') = 'true';
    -- (c3 tiene que saber leer el enlace: con el de antes, la foto que llegara después metería ese gasto otra vez; y la regla es
    -- de la Bandeja nueva, c17, que se pega después de esta capa: se la llama por su nombre)
    if fn_puente_version() < 2026122001 or to_regprocedure('public.fn_puente_recibo_en_banco(bigint)') is null
       or to_regprocedure('public.fn_bandeja_sin_foto(uuid)') is null then
      raise exception using errcode = 'MX008',
        message = 'Registrar un cargo con su gasto de Operaciones sin foto pide el c3-puentes.sql y la Bandeja (c17-bandeja.sql) del '
                  '20-dic-2026 o posteriores: pégalos antes (con el c3 de antes, la foto que llegara después metería ese gasto otra vez).';
    end if;
    -- (los gastos, en el orden de su número: los candados siempre en el mismo orden)
    for v_l in select y from jsonb_array_elements(p_lineas) y order by (y->>'recibo')::bigint loop
      v_rids := v_rids || (v_l->>'recibo')::bigint;
      select * into v_sfr from recibos where id = v_rids[cardinality(v_rids)] for update;
      if not found then
        raise exception using errcode = 'MX008', message = format('El gasto %s de Operaciones ya no existe.', v_rids[cardinality(v_rids)]);
      end if;
      perform fn_puente_recibo_candados(v_rids[cardinality(v_rids)]);
      select k.* into v_sfk
        from mapeo_categoria_recibo mc
        join cuentas k on k.codigo = mc.cuenta
       where mc.categoria = fn_puente_normalizar(v_sfr.categoria);
      if v_sfk.codigo is null or fn_puente_cuenta_gasto_mal(v_sfk.codigo) is not null then
        raise exception using errcode = 'MX008',
          message = format('El gasto %s de Operaciones no tiene una cuenta de gasto por su categoría («%s»): corrígela en el gasto.', v_rids[cardinality(v_rids)],
                           coalesce(v_sfr.categoria, 'sin categoría'));
      end if;
      if (v_l ? 'cuenta' and (v_l->>'cuenta') is distinct from v_sfk.codigo)
         or (v_l ? 'proyecto_id' and (v_l->>'proyecto_id') is distinct from nullif(btrim(v_sfr.proyecto_id), ''))
         or (v_l ? 'co' and (v_l->>'co') is distinct from nullif(btrim(v_sfr.co), '')) then
        raise exception using errcode = 'MX008',
          message = format('Con el gasto %s de Operaciones, la cuenta, la obra y el CO son los de ese gasto (%s, %s%s), y llegaron otros: '
                           'vuelve a abrir su tarjeta.', v_rids[cardinality(v_rids)], v_sfk.codigo, coalesce(nullif(btrim(v_sfr.proyecto_id), ''), 'sin obra'),
                           coalesce(', CO ' || nullif(btrim(v_sfr.co), ''), ''));
      end if;
      -- (C-F47) EL QUE YA ESTÁ EN EL LIBRO POR SU RECIBO NO SE TOCA: el cargo casa además con su línea, y aquí entra solo lo que falta.
      -- Reversarlo movería un mes que quizá ya está conciliado (o cerrado)
      if v_n > 1 and v_sfr.contabilizado_en is not null then
        select jsonb_agg(jsonb_build_object('asiento_id', l.asiento_id, 'orden', l.orden)) into v_sfc
          from (select x.asiento_id, x.orden from asiento_lineas x
                 where x.asiento_id = v_sfr.contabilizado_en and x.cuenta = m.cuenta and x.monto = -round(v_sfr.total, 2)
                 order by x.orden limit 1) l;
        if v_sfc is null then
          raise exception using errcode = 'MX008',
            message = format('El gasto %s de Operaciones ya está en el libro, y no en la cuenta de este cargo (%s). Míralo en su tarjeta de la '
                             'Bandeja.', v_sfr.id, m.cuenta);
        end if;
        v_casa := v_casa || v_sfc;
        v_ya := v_ya + round(v_sfr.total, 2);
        continue;
      end if;
      v_falt := v_falt || v_sfr.id;
      v_nl := v_nl || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
        'cuenta', v_sfk.codigo, 'monto', case when v_n > 1 then round(v_sfr.total, 2)::text end,
        'proyecto_id', case when v_sfk.regla_obra <> 'prohibida' then nullif(btrim(v_sfr.proyecto_id), '') end,
        'co', case when v_sfk.regla_obra <> 'prohibida' then nullif(btrim(v_sfr.co), '') end,
        'memo', left(concat_ws(' · ', case when v_sfr.estado = 'sin_foto' then 'Gasto de Operaciones sin foto' else 'Gasto de Operaciones' end,
                               'recibo ' || v_sfr.id, nullif(btrim(v_sfr.proveedor), ''),
                               nullif(left(btrim(regexp_replace(coalesce(v_sfr.notas, ''), '\s+', ' ', 'g')), 80), ''),
                               case when v_sfk.regla_obra = 'prohibida' then 'obra ' || nullif(btrim(v_sfr.proyecto_id), '') end), 200))));
      v_enl := v_enl || jsonb_build_array(jsonb_build_object(
        'recibo', v_sfr.id, 'orden', cardinality(v_falt) + 1, 'monto', (case when v_n > 1 then round(v_sfr.total, 2) else abs(m.monto) end)::text,
        'documento', jsonb_strip_nulls(jsonb_build_object(
          'total', round(v_sfr.total, 2)::text, 'fecha', coalesce(v_sfr.fecha, fn_fecha_miami(v_sfr.creado)),
          'proyecto_id', nullif(btrim(v_sfr.proyecto_id), ''), 'co', nullif(btrim(v_sfr.co), ''),
          'categoria', fn_puente_normalizar(v_sfr.categoria), 'proveedor', nullif(btrim(v_sfr.proveedor), ''),
          'ultimos4', fn_puente_ultimos4(v_sfr.ultimos4), 'metodo_pago', fn_puente_normalizar(v_sfr.metodo_pago)))));
    end loop;
    if v_nl = '[]'::jsonb then
      raise exception using errcode = 'MX008',
        message = 'Esos gastos ya están todos en el libro, cada uno por su recibo: este cargo se casa con ellos (fn_banco_casar_con con '
                  '{"lineas": …}), no se registra otra vez.';
    end if;
    p_lineas := v_nl;
  end if;
  -- (9-dic, C-F28) EL CANDADO DEL PRESTAMISTA, antes de mirar nada más: lo
  -- que la Bandeja nueva (c17) frena en su tarjeta, y c8 en su puerta, aquí
  -- también. c17 se pega después de esta capa: se le llama por su nombre y
  -- solo si está. El pase: quien llama es fn_bandeja_hacer, la de public (un
  -- marco suyo en la pila de llamadas, que escribe el servidor: sin esquema
  -- delante y al principio de la línea); ella ya lo frenó, con su porqué
  if to_regprocedure('public.fn_bandeja_freno_c8(uuid,jsonb)') is not null then
    get diagnostics v_pila = pg_context;
    if v_pila !~ '(^|\n)PL/pgSQL function fn_bandeja_hacer\([^)\n]*\) line [0-9]+ at ' then
      execute 'select public.fn_bandeja_freno_c8($1, $2)' into v_freno using m.id, p_lineas;
      if v_freno is not null then
        raise exception using errcode = 'MX008', message = v_freno;
      end if;
    end if;
  end if;
  -- (Ronda 4d: el cobro que la app registró con este movimiento ya lo tiene
  -- en el libro: se anula antes, o se casa con él)
  v_otro := fn_banco_cobro_reclama(m.id);
  if v_otro is not null then
    raise exception using errcode = 'MX008',
      message = format('La app registró %s con este movimiento: su asiento ya tiene este dinero, y clasificarlo lo metería dos veces. '
                       'Si no es su cobro, anúlalo antes (fn_cobro_anular, con su motivo); si lo es, cásalo con él (fn_banco_casar_con '
                       'con {"cobro": …}, con su motivo si el banco dice otra cosa).', v_otro);
  end if;
  v_tipo := fn_banco_tipo_cuenta(m.cuenta);
  -- (Ronda 4) LA PROPUESTA DE HOY: los frenos de abajo que leen la
  -- propuesta del movimiento (el cobro o la factura que explica un
  -- depósito, el pago a un proveedor con partidas, el cheque devuelto, la
  -- nómina, la cuota) son los de «sin su motivo escrito». Sin motivo, la
  -- guardada tiene que ser la de hoy: si no está (nunca pasó por «Casar», o
  -- su vuelta se cortó por tiempo) o cambió lo que mira (su firma_g: lo que
  -- se cobra y las facturas, los proveedores y lo que se les debe, los
  -- préstamos, los descriptores; la factura o el proveedor que llegó
  -- después), se rehace aquí, como «Casar» este movimiento
  -- (fn_banco_casar). Antes se confiaba en la guardada, y sin ella el
  -- depósito de una factura abierta entraba al costo de la obra, el pago a
  -- CED otra vez al costo, el cheque devuelto a 6130 y la nómina a 6500, sin
  -- motivo y en verde. Si al mirarlo casa solo, no se clasifica: entraría
  -- dos veces. (Al día no se rehace: rehacerla mira todo lo pendiente de su
  -- cuenta, y con la bandeja de un año eran 0,2 s más en cada clic. Lo que
  -- casaría con él, su ticket de otro total, la cuota y la apertura se
  -- miran abajo de todos modos, en el momento.)
  if v_motivo is null
     and (m.propuesta is null or not (m.propuesta ? 'motivo')
          or (m.propuesta->>'firma_g') is distinct from
             fn_banco_firma_mov(fn_banco_firma(), v_tipo, m.monto,
                                coalesce(m.desc_norm ~* (select d.patron from banco_descriptores d where d.clave = 'cheque_devuelto'),
                                         false),
                                null, null, null, null, null, m.propuesta->'mira', null)) then
    perform fn_banco_casar_interno(null, null, m.id, true);
    select * into m from movimientos_banco where id = m.id;
    if m.estado <> 'pendiente' then
      raise exception using errcode = 'MX008',
        message = format('Este movimiento casa solo (%s): no se clasifica, entraría dos veces. Corre «Casar» (fn_banco_casar_todo) y '
                         'míralo en la bandeja.', coalesce(m.casado_regla, m.estado));
    end if;
    if m.propuesta is null or not (m.propuesta ? 'motivo') then
      raise exception using errcode = 'MX008',
        message = 'Este movimiento todavía no tiene su propuesta (se acabó el tiempo de mirarlo): corre «Casar» (fn_banco_casar_todo) '
                  'y vuelve a clasificarlo.';
    end if;
  end if;
  -- (20-dic-2026, C-F43) LA REGLA DEL GASTO SIN FOTO, EN EL MOMENTO y con el
  -- cargo y el recibo ya tomados (fn_bandeja_sin_foto, de c17: la misma que
  -- usa la Bandeja para recomendarlo): ese gasto tiene que cuadrar con este
  -- cargo (su total al centavo, su tarjeta o su forma de pago, su fecha, su
  -- obra, su categoría, sin asiento y sin enlazar); y con «exacto» —lo que
  -- entra solo— tiene que ser además el único caso. Si no, no se registra.
  if cardinality(v_rids) > 1 then
    if not exists (select 1 from fn_banco_suma(array[m.id], null, false) z
                    where (select array_agg((y->>'recibo')::bigint order by (y->>'recibo')::bigint) from jsonb_array_elements(z.partes) y) = v_rids) then
      raise exception using errcode = 'MX008',
        message = 'Esos gastos de Operaciones ya no suman este cargo (cambió un total, una fecha, una tarjeta o una obra, o alguno ya está '
                  'en otro cargo). Míralo en su tarjeta de la Bandeja.';
    end if;
    -- (y si esa factura está anotada además ENTERA, el gasto entero no frena: el dueño ya dijo que son sus partes)
    v_sf := jsonb_build_object('estrictos', (select jsonb_agg(jsonb_build_object('recibo', y.id))
                                               from (select unnest(v_rids) as id
                                                     union select f.entero from fn_puentes_factura_partes() f where f.parte = any (v_rids)) y));
  elsif v_rid is not null then
    execute 'select public.fn_bandeja_sin_foto($1)' into v_sf using m.id;
    select t.g into v_sfc
      from jsonb_array_elements(case when jsonb_typeof(v_sf->'estrictos') = 'array' then v_sf->'estrictos' else '[]'::jsonb end) as t(g)
     where t.g->>'recibo' = v_rid::text;
    if v_sfc is null or (v_sfc->>'cuenta') is distinct from v_sfk.codigo then
      raise exception using errcode = 'MX008',
        message = format('El gasto %s de Operaciones no cuadra (o ya no cuadra) con este cargo: su total, su tarjeta o su forma de pago, '
                         'su fecha, su obra, o ya está en el libro. Míralo en su tarjeta de la Bandeja.', v_rid);
    end if;
    if v_exacto and not coalesce((v_sf->>'unico')::boolean, false) then
      raise exception using errcode = 'MX008',
        message = format('El gasto %s de Operaciones ya no es el único que cuadra con este cargo (%s): no entra solo. Míralo en su '
                         'tarjeta de la Bandeja.', v_rid, coalesce(v_sf->>'por', 'cambió'));
    end if;
  end if;
  -- Primero casar: lo que ya está en el libro no se clasifica otra vez (en
  -- la ventana del cruce, fn_banco_ventana: la fecha de la compra, un
  -- cheque que tarda, el otro lado de una transferencia).
  select string_agg(x.que, ', ') filter (where x.v = 'fuerte'), string_agg(x.que, ', ') filter (where x.v = 'debil'),
         string_agg(x.c, '; ') filter (where x.v = 'fuerte')
    into v_cand, v_debil, v_contr
    from (select format('%s (%s, del %s)', coalesce(case when l.tr then 'la transferencia ' || l.numero end,
                                                    case when l.origen_tabla = 'recibos' then 'el recibo ' || l.origen_id end,
                                                    case when l.origen_tabla = 'cobros' then 'un cobro' end, 'el asiento ' || l.numero),
                        l.numero, l.fdoc) as que,
                 -- (ronda 4d: el número del cheque como lo lee el motor —el de
                 -- CHECKNUM o el de su descripción—: un cheque nunca es el otro
                 -- lado de una transferencia, fn_banco_ventana)
                 fn_banco_ventana(m.fecha, m.fecha_transaccion, fn_banco_cheque_num(m.cheque, m.descripcion), l.fdoc, l.monto, l.tr,
                                  v_tipo, fn_banco_tipo_cuenta(l.tr_otra), l.texto) as v,
                 -- (ronda 4c: si es la línea de una transferencia, ¿se contradicen
                 -- este y el que la puso? EL CRITERIO)
                 case when l.tr then fn_banco_lados_linea(m, l.asiento_id)->>'contradice' end as c
            from fn_banco_lineas_libres(array[m.cuenta], least(m.fecha, coalesce(m.fecha_transaccion, m.fecha)) - 60) l
           where l.monto = m.monto and not fn_banco_dijo_no(m.id, l.origen_tabla, l.origen_id)) x
   where x.v is not null;
  if v_cand is not null then
    raise exception using errcode = 'MX008',
      message = format('Esto ya está en el libro: casa con %s. Cásalo (fn_banco_casar_con): clasificarlo lo metería dos veces.%s',
                       v_cand,
                       -- (ronda 4c: y si la transferencia que lo espera dice otra cosa;
                       -- ronda 4d: solo entonces —format con un argumento nulo da '' y
                       -- no nulo, y el «Ojo: .» salía siempre—)
                       case when v_contr is not null
                            then format(' Ojo: %s. Si no es este dinero, des-casa el movimiento que puso esa transferencia '
                                        '(fn_banco_descasar, con su motivo: su asiento se reversa) y clasifica cada uno por lo que '
                                        'es; si sí lo es, cásalo con su motivo.', v_contr)
                            else '' end);
  end if;
  if v_debil is not null and v_motivo is null then
    raise exception using errcode = 'MX008',
      message = format('Puede ser esto del libro: %s (el mismo monto; un cheque tarda en cobrarse). Si lo es, cásalo '
                       '(fn_banco_casar_con): clasificarlo lo metería dos veces. Si de verdad es otra cosa, dilo en el motivo.',
                       v_debil);
  end if;
  -- Su TICKET CON OTRO TOTAL (la propuesta «otro_total»: la línea libre de un
  -- recibo en su cuenta, en la ventana de la compra, que se le parece; y
  -- que no casa con otro movimiento pendiente). Clasificarlo metería el
  -- gasto dos veces (el cargo de 107.00 y el ticket leído sin el tax, de
  -- 100.00): se corrige el total del recibo y casa solo. Solo con su motivo
  -- escrito; y entonces ese ticket ya no se le propone (descartados).
  if m.monto < 0 then
    select string_agg(format('el recibo %s del %s por %s', l.origen_id, l.fdoc, -l.monto), ', ' order by l.fdoc, l.numero),
           jsonb_agg(l.asiento_id::text || ':' || l.orden)
      into v_otro, v_otro_l
      from fn_banco_lineas_libres(array[m.cuenta], least(m.fecha, coalesce(m.fecha_transaccion, m.fecha)) - 10) l
      left join recibos r on r.id = (case when l.origen_id ~ '^-?[0-9]{1,18}$' then l.origen_id::bigint end)
     where l.origen_tabla = 'recibos'
       and l.fdoc between (case when m.fecha_transaccion is not null then least(m.fecha_transaccion, m.fecha) - 3 else m.fecha - 7 end)
                      and m.fecha + 3
       and fn_banco_otro_total(m.monto, m.desc_norm, l.monto, r.proveedor)
       -- (2-ene-2027, C-F59: un Zelle, un ACH o un cheque de la cuenta del banco no es el cargo de un recibo pagado con tarjeta
       -- por parecerse los montos; si el banco nombra a su comercio, sí se frena. Lo mismo que el motor, 12b)
       and not (fn_banco_no_tarjeta(v_tipo, m.tipo_banco, m.cheque, m.desc_norm)
                and coalesce(jsonb_typeof(l.procedencia->'reglas'->'tarjeta') = 'object', false)
                and not fn_banco_comercio(r.proveedor, m.desc_norm))
       and (cardinality(v_rids) < 2 or l.origen_id <> all (v_rids::text[]))   -- (C-F47: sus propias partes no son «otro total»)
       and not fn_banco_dijo_no(m.id, l.origen_tabla, l.origen_id)            -- (ni el que el dueño ya dijo que es otra compra)
       and not (coalesce(m.propuesta->'descartados', '[]'::jsonb) ? (l.asiento_id::text || ':' || l.orden))
       and not exists (select 1 from movimientos_banco o
                        where o.cuenta = m.cuenta and o.monto = l.monto and o.estado = 'pendiente' and o.id <> m.id
                          and o.fecha between l.fdoc - 10 and l.fdoc + 70
                          and fn_banco_ventana(o.fecha, o.fecha_transaccion, o.cheque, l.fdoc, l.monto, false, v_tipo, null, l.texto)
                              is not null);
    -- (C-F47) un cargo que es la suma de varios, con partes que ya están en el libro: lo para el freno de la suma, abajo, y no se manda a
    -- corregirle el total a una parte
    if v_otro is not null and v_motivo is null and v_rid is null and exists (select 1 from fn_banco_suma(array[m.id], null, false)) then
      v_otro := null;
    end if;
    if v_otro is not null and v_motivo is null then
      raise exception using errcode = 'MX008',
        message = format('Puede ser su ticket con OTRO total: %s (el banco dice %s). ¿Se leyó sin el tax, o mal? Corrige su total '
                         'en la app (✎) y este cargo casa solo con él: clasificarlo metería el gasto dos veces. Si de verdad es '
                         'otra compra, dilo en el motivo.', v_otro, -m.monto);
    end if;
  end if;
  -- (Ronda 4) SU TICKET YA SUBIDO, que espera en la BANDEJA DE LOS PUENTES
  -- (c3: sin obra, su regla en borrador, sin los 4 últimos…): el de su monto,
  -- o uno del mismo comercio que se le parece (a 12 % o menos), en la
  -- ventana de la compra, de su tarjeta (o sin los 4 últimos de una tarjeta
  -- de otra cuenta), sin asiento todavía. (Solo el monto parecido, o solo el
  -- comercio, no: la bandeja de c3 es de TODAS las cuentas, y un ticket de
  -- 60.00 de Shell no es el cargo de 64.20 de la ferretería.)
  -- Se resuelve allí y el cargo casa solo; clasificarlo metería el gasto dos
  -- veces en cuanto el ticket entre. Solo con su motivo escrito (y si
  -- después entra, «llegó su ticket» lo vuelve a preguntar). Mirado en el
  -- momento, como el de otro total: la propuesta guardada puede ser de
  -- antes de subirlo. Antes se clasificaba sin motivo, con la bandeja
  -- diciendo «súbela».
  if m.monto < 0 and v_motivo is null then
    select string_agg(format('el recibo %s del %s por %s (%s)', r.id, coalesce(r.fecha, fn_fecha_miami(r.creado)), round(r.total, 2),
                             coalesce(d.codigo, d.estado)), '; ' order by coalesce(r.fecha, fn_fecha_miami(r.creado)), r.id)
      into v_bdj
      from puente_documentos d
      join recibos r on r.id = (case when d.documento_id ~ '^-?[0-9]{1,18}$' then d.documento_id::bigint end)
     where d.tabla = 'recibos' and d.estado in ('pendiente', 'espera', 'error')
       and r.contabilizado_en is null and r.estado is distinct from 'anulado'
       and r.total is not null and round(r.total, 2) > 0
       and coalesce(r.metodo_pago, '') not in ('efectivo', 'cuenta_proveedor')
       and coalesce(r.fecha, fn_fecha_miami(r.creado))
           between (case when m.fecha_transaccion is not null then least(m.fecha_transaccion, m.fecha) - 3 else m.fecha - 7 end)
               and m.fecha + 3
       and (-round(r.total, 2) = m.monto
            or (abs(-round(r.total, 2) - m.monto) <= 0.12 * greatest(round(r.total, 2), abs(m.monto))
                and fn_banco_comercio(r.proveedor, m.desc_norm)))
       and not (nullif(btrim(r.ultimos4), '') is not null
                and exists (select 1 from tarjetas t where t.ultimos4 = btrim(r.ultimos4) and t.cuenta <> m.cuenta)
                and not exists (select 1 from tarjetas t where t.ultimos4 = btrim(r.ultimos4) and t.cuenta = m.cuenta))
       -- (20-dic-2026, C-F43) con su gasto de Operaciones sin foto: ni ese gasto, ni los otros gastos sin foto que también
       -- cuadran (se eligió entre ellos; el que no era sigue esperando su cargo), ni un recibo de otro total, ni el que el dueño ya
       -- dijo que no es de este cargo (24-dic). Otro recibo de ESE monto que espera un dato sí frena, como siempre
       and (v_rid is null
            or (-round(r.total, 2) = m.monto
                and not fn_banco_dijo_no(m.id, 'recibos', r.id::text)
                and not coalesce(v_sf->'estrictos' @> jsonb_build_array(jsonb_build_object('recibo', r.id)), false)));
    -- (20-dic-2026, C-F43) Y EL GASTO DE OPERACIONES SIN FOTO DE ESE MONTO CUYA FILA DEL PUENTE ESTÁ ATRASADA. Lo de arriba lee
    -- la lista guardada de c3 (puente_documentos); si la fila de un gasto 'sin_foto' no está, o quedó con otra cosa escrita, ese
    -- gasto no saldría aquí, el cargo entraría a mano sin enlazar y, cuando c3 lo mirase otra vez y llegase su foto, el gasto
    -- estaría dos veces. Sin la línea {"recibo": N} se mira además el recibo mismo: está 'sin_foto', es de este monto al centavo,
    -- en la ventana de la compra y de esta cuenta, y c3 —preguntado AHORA, no lo que tiene guardado— dice que espera su foto
    -- (pendiente / sin_foto: ni anulado, ni de antes del corte, ni enlazado ya a otro cargo). Frena con el mismo aviso
    if v_rid is null then
      select nullif(concat_ws('; ', v_bdj, string_agg(format('el recibo %s del %s por %s (sin_foto)', c.id, c.fdoc, c.total), '; '
                                                        order by c.fdoc, c.id)), '')
        into v_bdj
        from (select r.id, coalesce(r.fecha, fn_fecha_miami(r.creado)) as fdoc, round(r.total, 2) as total
                from recibos r
               where r.estado = 'sin_foto' and r.contabilizado_en is null
                 and r.total is not null and -round(r.total, 2) = m.monto
                 and coalesce(r.metodo_pago, '') not in ('efectivo', 'cuenta_proveedor')
                 and coalesce(r.fecha, fn_fecha_miami(r.creado))
                     between (case when m.fecha_transaccion is not null then least(m.fecha_transaccion, m.fecha) - 3 else m.fecha - 7 end)
                         and m.fecha + 3
                 and not (nullif(btrim(r.ultimos4), '') is not null
                          and exists (select 1 from tarjetas t where t.ultimos4 = btrim(r.ultimos4) and t.cuenta <> m.cuenta)
                          and not exists (select 1 from tarjetas t where t.ultimos4 = btrim(r.ultimos4) and t.cuenta = m.cuenta))
                 and not exists (select 1 from puente_documentos d
                                  where d.tabla = 'recibos' and d.documento_id = r.id::text and d.estado in ('pendiente', 'espera', 'error'))
               offset 0) c
       where (select p.x->>'accion' = 'pendiente' and p.x->>'codigo' = 'sin_foto' from (select fn_puente_recibo_plan(c.id) as x) p);
    end if;
    if v_bdj is not null then
      raise exception using errcode = 'MX008',
        message = format('Su ticket ya está subido y espera en la bandeja de los puentes: %s. Resuélvelo allí (lo que dice su motivo: '
                         'select * from puentes_bandeja;) y este cargo casa solo con él: clasificarlo metería el gasto dos '
                         'veces en cuanto el ticket entre. Si de verdad es otra compra, dilo en el motivo.', v_bdj);
    end if;
  end if;
  -- (C-F47) LA SUMA DE VARIOS GASTOS DE OPERACIONES: registrarlo sin ellos metería el dinero dos veces. Si los hay de varias tiendas, se
  -- nombran los de la que el banco nombra: los mismos que propone su tarjeta
  if m.monto < 0 and v_motivo is null and v_rid is null then
    select string_agg(format('el gasto %s (%s, %s)', y->>'recibo', y->>'total', y->>'obra'), ' y ' order by (y->>'recibo')::bigint) into v_bdj
      from (select z.partes from fn_banco_suma(array[m.id], null, false) with ordinality z(mov, reg, partes, clase, entera, lejos, otro, entero, n)
             order by fn_banco_recibo_nombra('recibos', z.partes->0->>'recibo', m.desc_norm) desc, z.n limit 1) z1
           cross join lateral jsonb_array_elements(z1.partes) y;
    if v_bdj is not null then
      raise exception using errcode = 'MX008',
        message = format('Este cargo es la suma de gastos que anotaste en Operaciones: %s. Regístralo con ellos, en su tarjeta de la Bandeja: '
                         'sin ellos, el dinero quedaría dos veces. Si de verdad es otra compra, dilo en el motivo.', v_bdj);
    end if;
  elsif m.monto < 0 and v_rid is null then
    -- (con motivo se registra; pero la foto de uno de esos gastos que se esté subiendo AHORA espera a que esto acabe, y entonces ve
    -- este registro y para en en_suma. Los candados, en el orden de su número, como con {"recibo": N})
    perform 1 from recibos r
      where r.id in (select (y->>'recibo')::bigint from fn_banco_suma(array[m.id], null, false) z cross join lateral jsonb_array_elements(z.partes) y)
      order by r.id for update;
  end if;
  -- Una cuota del préstamo ya registrada (con el statement del prestamista)
  -- que espera este cargo: se casa con ella.
  select string_agg(format('la cuota de %s del %s (%s)', p.prestamista, q.fecha, a.numero), ', ' order by q.fecha)
    into v_cuota
    from prestamo_cuotas q
    join prestamos p on p.id = q.prestamo_id
    join asientos a on a.id = q.asiento_id
   where m.monto < 0 and q.anulada_el is null and q.movimiento_id is null and p.cuenta_banco = m.cuenta
     and ((q.monto = -m.monto and q.fecha between m.fecha - 60 and m.fecha + 3)
          -- (ronda 4: o por otro monto a 10 días o menos: la cuota redondeada)
          or (q.monto <> -m.monto and q.fecha between m.fecha - 10 and m.fecha + 10
              and m.estado_motivo = 'cuota_prestamo'))
     and exists (select 1 from asiento_lineas l
                  where l.asiento_id = q.asiento_id and l.cuenta = m.cuenta
                    and not exists (select 1 from banco_casado_lineas cl
                                     where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente));
  if v_cuota is not null and v_motivo is null then
    raise exception using errcode = 'MX008',
      message = format('Ya está registrada %s, que espera su cargo del banco: cásalo con ella (fn_banco_casar_con con su asiento). '
                       'Clasificarlo pondría la cuota dos veces. Si de verdad es otra cosa, dilo en el motivo.', v_cuota);
  end if;
  -- (un depósito cuya propuesta es su COBRO: un cobro registrado, varios que
  -- suman, o una factura que lo explica, entera o una PARTE —el pago parcial
  -- de un cliente—. Antes el parcial se dejaba clasificar sin motivo contra
  -- el costo de la obra: la factura seguía entera por cobrar y el dinero
  -- del cliente entraba dos veces en la utilidad; los intereses que el
  -- banco dice que lo son, no)
  if m.monto > 0 and v_motivo is null
     and not (m.tipo_banco = 'INT' or fn_banco_dice('interes', m.desc_norm))
     and (m.estado_motivo in ('deposito_cobro', 'deposito_cobros', 'deposito_otro_cobro', 'deposito_sin_cobro', 'deposito_parcial')
          or exists (select 1 from jsonb_array_elements(case when jsonb_typeof(m.propuesta->'opciones') = 'array'
                                                             then m.propuesta->'opciones' else '[]'::jsonb end) o
                      -- (ronda 4c: la que la bandeja propone sin motivo; la que
                      -- lo pide —el cobro de un depósito que nombra una cuenta
                      -- propia— no lo explica)
                      where not coalesce((o->>'pide_motivo')::boolean, false)
                        and (o->>'llamar' = 'fn_banco_cobrar'
                             or (o->>'llamar' = 'fn_banco_casar_con' and coalesce(o->'args'->'p_con' ? 'cobro', false)))))
     -- (ronda 4: salvo la línea que la propia bandeja propone —la devolución
     -- de una compra con la débito, contra la cuenta y la obra de su ticket—)
     and not exists (select 1 from jsonb_array_elements(case when jsonb_typeof(m.propuesta->'opciones') = 'array'
                                                             then m.propuesta->'opciones' else '[]'::jsonb end) o
                      where o->>'llamar' = 'fn_banco_clasificar' and jsonb_array_length(p_lineas) = 1
                        and o->'args'->'p_lineas'->0->>'cuenta' = p_lineas->0->>'cuenta'
                        and (o->'args'->'p_lineas'->0->>'proyecto_id') is not distinct from (p_lineas->0->>'proyecto_id')) then
    raise exception using errcode = 'MX008',
      message = 'La bandeja propone un cobro o una factura que explica este depósito (entera o una parte: un pago parcial): '
                'regístralo por ahí (fn_banco_casar_con o fn_banco_cobrar). Si de verdad es otra cosa, dilo en el motivo.';
  end if;
  -- (un depósito DEVUELTO —un cheque que rebotó— no es un gasto: se
  -- devuelve su cobro y la factura vuelve a quedar por cobrar. Antes entraba
  -- sin motivo a 6130, o contra el ingreso, con la factura cobrada)
  if m.estado_motivo = 'devolucion' and v_motivo is null then
    raise exception using errcode = 'MX008',
      message = 'Es un depósito devuelto (un cheque que rebotó): se devuelve su cobro (fn_banco_devolver; si el depósito era de '
                'varios cheques, con la aplicación del que rebotó) y la factura vuelve a quedar por cobrar. No es un gasto. Si de '
                'verdad es otra cosa, dilo en el motivo.';
  end if;
  -- (13-nov-2026, Fase 11b: decía «espera su journal (f11) y casa solo». El
  -- cargo de Gusto —y su cuota— se casan desde la página de la nómina, c15,
  -- que llama aquí CON su motivo. El mensaje del débito sigue empezando «Es
  -- un débito de nómina» y terminando «dilo en el motivo»: c10 lo reconoce
  -- así. La devolución de Gusto —un depósito— dice lo suyo.)
  if m.estado_motivo = 'nomina' and v_motivo is null then
    raise exception using errcode = 'MX008',
      message = case when m.monto > 0
                     then 'Es un depósito de nómina (una devolución de Gusto): se casa desde Contabilidad → Nómina → Cargos de '
                          'Gusto, contra lo que su nómina dejó a favor. Si de verdad es otra cosa, dilo en el motivo.'
                     else 'Es un débito de nómina (Gusto): se casa desde Contabilidad → Nómina → Cargos de Gusto, con lo que su '
                          'nómina dejó por pagar (la cuota mensual de Gusto también se resuelve ahí). Si de verdad es otra cosa, '
                          'dilo en el motivo.' end;
  end if;
  -- Una partida en tránsito de la conciliación de APERTURA que este
  -- movimiento puede ser (fn_banco_apertura_opciones: lo que falta de ella
  -- por el mismo monto, su cheque, o la suma con otros pendientes): ya está
  -- en el saldo de la apertura, y clasificarlo lo mete dos veces (el cheque
  -- 1043 otra vez al costo, que QuickBooks ya gastó en septiembre; el
  -- depósito del 30 otra vez a 1010, como un aporte). Solo con su motivo
  -- escrito. Antes entraba sin decir nada, y la conciliación de octubre se
  -- confirmaba con la partida «en tránsito» y los libros por encima del
  -- banco.
  v_ap := fn_banco_apertura_opciones(m);
  if coalesce((v_ap->>'fuertes')::int, 0) > 0 and v_motivo is null then
    raise exception using errcode = 'MX008',
      message = format('Puede ser una partida en tránsito de la conciliación de apertura (%s): ya está en el saldo de la apertura y '
                       'clasificarlo la metería dos veces. Cásalo con ella (fn_banco_casar_con con {"partida_apertura": …}, lo '
                       'que propone la bandeja). Si de verdad es otra cosa, dilo en el motivo.', v_ap->'opciones'->0->>'texto');
  end if;
  -- (Ronda 4: con la apertura posteada y su conciliación sin confirmar, un
  -- cheque o un depósito de los primeros 30 días puede ser una de sus
  -- partidas: solo con su motivo. Sin la apertura posteada todavía, la
  -- propuesta lo avisa, y si entró dos veces, la conciliación de apertura
  -- lo nombra y frena: fn_banco_apertura_casadas.)
  if v_motivo is null and fn_banco_apertura_estado(m.cuenta) = 'sin_conciliar' and fn_banco_apertura_aviso(m) is not null then
    raise exception using errcode = 'MX008', message = fn_banco_apertura_aviso(m);
  end if;
  v_signo := case when m.monto < 0 then 1 else -1 end;
  v_n := jsonb_array_length(p_lineas);
  v_lineas := jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('cuenta', m.cuenta, 'monto', (m.monto + v_ya)::text,
                                                                     'memo', left(m.descripcion, 200))));
  for v_l in select value from jsonb_array_elements(p_lineas) loop
    v_i := v_i + 1;
    if jsonb_typeof(v_l) <> 'object' then
      raise exception using errcode = '22023', message = format('Línea %s: va como objeto JSON.', v_i);
    end if;
    select string_agg(k, ', ' order by k) into v_sobra from jsonb_object_keys(v_l) k
     where k not in ('cuenta', 'monto', 'proyecto_id', 'cost_code', 'co', 'fase', 'memo', 'tercero_tipo', 'tercero_id', 'factura_id');
    if v_sobra is not null then
      raise exception using errcode = '22023', message = format('Línea %s: clave desconocida: %s.', v_i, v_sobra);
    end if;
    select * into v_c from cuentas where codigo = v_l->>'cuenta';
    if not found or fn_puente_cuenta_mal(v_c.codigo) is not null then
      raise exception using errcode = 'MX004', message = format('Línea %s: %s.', v_i, coalesce(fn_puente_cuenta_mal(v_l->>'cuenta'),
                                                                                         'falta la cuenta'));
    end if;
    if v_c.codigo = m.cuenta or fn_banco_es_propia(v_c.codigo) then
      raise exception using errcode = 'MX008',
        message = format('Línea %s: %s es una cuenta propia con estado de cuenta: el dinero entre cuentas propias es una '
                         'transferencia (fn_banco_transferencia), y su otro lado casa solo.', v_i, v_c.codigo);
    end if;
    if v_c.codigo = v_cxp then
      raise exception using errcode = 'MX008',
        message = format('Línea %s: un pago a %s se aplica a las partidas del proveedor (fn_banco_pagar_proveedor).', v_i, v_cxp);
    end if;
    if m.monto > 0 and v_c.tipo = 'ingreso' then
      raise exception using errcode = 'MX008',
        message = format('Línea %s: un depósito NUNCA va a ingreso (%s). Si es de un cliente, es un cobro de su factura o un '
                         'anticipo de su obra (fn_banco_cobrar); el ingreso lo pone la factura.', v_i, v_c.codigo);
    end if;
    -- (ni un RETIRO contra un ingreso, sin su motivo: lo que baja el ingreso
    -- es una nota de crédito, o la devolución de un cobro)
    if m.monto < 0 and v_c.tipo in ('ingreso', 'otro_ingreso') and v_motivo is null then
      raise exception using errcode = 'MX008',
        message = format('Línea %s: un retiro no va contra un ingreso (%s, %s) sin su motivo escrito. Si es un cheque de un '
                         'cliente que rebotó, se devuelve su cobro (fn_banco_devolver); si le devolviste dinero, es una nota de '
                         'crédito o la devolución de su cobro. Si de verdad es otra cosa, dilo en el motivo.', v_i, v_c.codigo,
                         v_c.nombre);
    end if;
    -- (Ronda 4: «el banco dice que son intereses» con lo mismo que mira la
    -- propuesta —NAME y MEMO—: los de la reserva llegan con NAME «CREDIT» y
    -- MEMO «INTEREST EARNED», la bandeja proponía «Intereses · 4910» y su
    -- botón, pulsado tal cual, se rechazaba)
    if m.monto > 0 and v_c.tipo = 'otro_ingreso'
       and not (v_c.codigo = v_intc
                and (m.tipo_banco = 'INT'
                     or fn_banco_dice('interes', case when m.memo is null then m.desc_norm
                                                      else btrim(m.desc_norm || ' ' || fn_banco_norm(m.memo)) end)))
       and v_motivo is null then
      raise exception using errcode = 'MX008',
        message = format('Línea %s: un depósito no va a %s (%s) sin su motivo escrito. Si es de un cliente, es un cobro de su '
                         'factura o un anticipo de su obra (fn_banco_cobrar): el ingreso lo pone la factura. Los intereses del '
                         'banco van a %s cuando el banco dice que lo son; la venta de un activo, con su baja. Si de verdad es '
                         'otro ingreso, dilo en el motivo.', v_i, v_c.codigo, v_c.nombre, v_intc);
    end if;
    v_4920 := v_4920 or (m.monto > 0 and v_c.codigo = '4920');
    v_baja := v_baja or (v_c.codigo like '15%' and v_c.tipo = 'activo');
    -- (Ronda 4) EL CHEQUE DEVUELTO DE UNA FACTURA DE QUICKBOOKS (de antes
    -- del corte: cobrada allí, sin cobro en la app; el depósito del 30-sep
    -- en tránsito que rebota en octubre): vuelve a quedar por cobrar, contra
    -- SU partida (Dr 1110 de esa factura, de su obra / Cr el banco), con su
    -- motivo. Antes 1110 estaba prohibido sin excepción y lo único que
    -- entraba era contra el ingreso: la factura seguía cobrada y el cliente
    -- debía lo que nadie le iba a cobrar.
    if v_c.codigo = v_cxc and v_l ? 'factura_id' then
      select f.* into v_fac from facturas f
       where f.id = (case when v_l->>'factura_id' ~ '^-?[0-9]{1,18}$' then (v_l->>'factura_id')::bigint end);
      if not found or m.monto >= 0 or v_motivo is null
         or not (m.estado_motivo = 'devolucion' or fn_banco_dice('cheque_devuelto', m.desc_norm))
         or v_fac.fecha >= fn_puente_corte() or v_fac.estado = 'anulada' then
        raise exception using errcode = 'MX008',
          message = format('Línea %s: una factura vuelve a quedar por cobrar desde el banco solo por un cheque DEVUELTO (un retiro que '
                           'el banco da por devuelto), de una factura de antes del corte (cobrada en QuickBooks, sin cobro en la '
                           'app), y con su motivo. Las de la app se devuelven con su cobro (fn_banco_devolver).', v_i);
      end if;
      v_fac_abierto := coalesce((select sum(l.monto) from asiento_lineas l
                                  where l.partida_tabla = 'facturas' and l.partida_id = v_fac.id::text
                                    and l.cuenta in (v_cxc, v_ret)), 0);
      v_monto := case when v_n = 1 and coalesce(fn_banco_limpio(v_l->>'monto'), '') = '' then abs(m.monto)
                      else fn_puente_monto(v_l->>'monto', format('Línea %s: el monto', v_i)) end;
      if v_fac_abierto + v_monto > round(v_fac.monto, 2) then
        raise exception using errcode = 'MX008',
          message = format('Línea %s: la factura #%s es de %s y ya tiene %s por cobrar: no vuelve a quedar por cobrar por %s más.',
                           v_i, v_fac.num, v_fac.monto, v_fac_abierto, v_monto);
      end if;
      v_suma := v_suma + v_monto;
      v_lineas := v_lineas || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
                    'cuenta', v_c.codigo, 'monto', (v_signo * v_monto)::text, 'proyecto_id', v_fac.proyecto_id,
                    'partida_tabla', 'facturas', 'partida_id', v_fac.id::text,
                    'memo', coalesce(fn_banco_limpio(v_l->>'memo'),
                                     left(format('Cheque devuelto de la factura #%s (era QuickBooks): %s', v_fac.num,
                                                 coalesce(m.descripcion, '')), 200)))));
      continue;
    end if;
    if v_c.codigo in (v_cxc, v_ret) then
      raise exception using errcode = 'MX008',
        message = case when m.monto < 0
                       then format('Línea %s: lo que se cobra (%s) entra por su cobro, no a mano. Un cheque devuelto de una factura '
                                   'de la app se devuelve con su cobro (fn_banco_devolver); el de una factura de antes del corte '
                                   '(cobrada en QuickBooks), con {"cuenta": "%s", "factura_id": …} y su motivo.', v_i, v_c.codigo,
                                   v_cxc)
                       else format('Línea %s: lo que se cobra (%s) entra por su cobro (fn_banco_cobrar), no a mano.', v_i,
                                   v_c.codigo) end;
    end if;
    if fn_puente_es_mano_de_obra(v_c.codigo) then
      raise exception using errcode = 'MX008',
        message = format('Línea %s: %s es mano de obra, y entra solo por el journal de nómina (f11).', v_i, v_c.codigo);
    end if;
    -- (El sueldo de oficina y el de Edgar como oficial, 6000 y 6005, son
    -- sueldo: solo por su journal, con sus retenciones. Clasificado desde el
    -- banco entraba el neto: la compensación de oficiales (1125-E) corta
    -- en lo retenido y 2220 sin la retención que hay que depositar.)
    if v_c.codigo in ('6000', '6005') then
      raise exception using errcode = 'MX008',
        message = format('Línea %s: %s (%s) es sueldo: entra solo por el journal de su nómina, con sus retenciones (el de Gusto, '
                         'f11; antes de f11, el del proveedor anterior con fn_banco_nomina, desde el SQL Editor).', v_i, v_c.codigo,
                         v_c.nombre);
    end if;
    v_costo := v_costo or v_c.tipo in ('costo', 'gasto', 'otro_gasto');
    if v_n = 1 and coalesce(fn_banco_limpio(v_l->>'monto'), '') = '' then
      v_monto := abs(m.monto);
    else
      v_monto := fn_puente_monto(v_l->>'monto', format('Línea %s: el monto', v_i));
    end if;
    v_suma := v_suma + v_monto;
    v_lineas := v_lineas || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
                  'cuenta', v_c.codigo, 'monto', (v_signo * v_monto)::text,
                  'proyecto_id', fn_banco_limpio(v_l->>'proyecto_id'), 'cost_code', fn_banco_limpio(v_l->>'cost_code'),
                  'co', fn_banco_limpio(v_l->>'co'), 'fase', fn_banco_limpio(v_l->>'fase'),
                  'memo', coalesce(fn_banco_limpio(v_l->>'memo'), left(m.descripcion, 200)),
                  'tercero_tipo', fn_banco_limpio(v_l->>'tercero_tipo'), 'tercero_id', fn_banco_limpio(v_l->>'tercero_id'))));
  end loop;
  if v_suma <> abs(m.monto) - v_ya then
    raise exception using errcode = 'MX001',
      message = format('Las líneas suman %s y el movimiento es de %s: tienen que sumar lo mismo, al centavo.', v_suma, abs(m.monto));
  end if;
  -- (Ronda 4c) EL CRITERIO. Si el banco nombra una cuenta de la empresa por
  -- su número (fn_banco_otro_lado), esto es dinero entre cuentas propias:
  -- con una cuenta que trae estado de cuenta (la de Chase, la reserva, una
  -- tarjeta) es una transferencia —se casa con su otro lado o se confirma
  -- con fn_banco_transferencia— y clasificarlo pide su motivo; con una deuda
  -- dada de alta por su número (la línea de crédito, un préstamo) va a su
  -- cuenta, y lo que no vaya a ella ni a un gasto (sus intereses, un
  -- cargo), también con su motivo. Antes el pase a la reserva por su número
  -- se clasificaba a un gasto sin decir nada, y la reserva lo traía después
  -- sin su otro lado.
  v_ol := fn_banco_otro_lado(m);
  if v_motivo is null and v_ol->>'clase' = 'propia' then
    if v_ol->>'tipo' = 'deuda' then
      -- (Ronda 4d: sus intereses o un cargo, a su gasto, solo en lo que se le
      -- PAGA —un retiro—; lo que llega de ella —un depósito— es su
      -- desembolso, entero a su cuenta. Antes el desembolso de la línea de
      -- crédito se clasificaba a un gasto sin motivo: la deuda no subía y el
      -- gasto sí, L12.)
      if exists (select 1 from jsonb_array_elements(p_lineas) x join cuentas c on c.codigo = x->>'cuenta'
                  where c.codigo <> v_ol->>'cuenta' and (m.monto > 0 or c.tipo not in ('gasto', 'otro_gasto'))) then
        raise exception using errcode = 'MX008',
          message = case when m.monto > 0
                         then format('El banco dice que este dinero viene de ····%s, %s (%s): una deuda de la empresa, dada de alta '
                                     'por su número. Es su desembolso: va entero a %s. Si de verdad es otra cosa, dilo en el motivo.',
                                     v_ol->>'ultimos4', v_ol->>'cuenta',
                                     coalesce((select c.nombre from cuentas c where c.codigo = v_ol->>'cuenta'), 'sin nombre'),
                                     v_ol->>'cuenta')
                         else format('El banco dice que el otro lado es ····%s, %s (%s): una deuda de la empresa, dada de alta por su '
                                     'número. Va a %s (y sus intereses o un cargo, a su gasto). Si de verdad es otra cosa, dilo en el '
                                     'motivo.', v_ol->>'ultimos4', v_ol->>'cuenta',
                                     coalesce((select c.nombre from cuentas c where c.codigo = v_ol->>'cuenta'), 'sin nombre'),
                                     v_ol->>'cuenta') end;
      end if;
    else
      raise exception using errcode = 'MX008',
        message = format('El banco dice que el otro lado es tu cuenta %s (····%s): es dinero entre cuentas propias, una transferencia. '
                         'Cásalo con su otro lado (fn_banco_casar_con) o confírmalo (fn_banco_transferencia): clasificarlo lo dejaría '
                         'como otra cosa, y a %s con un movimiento sin su otro lado. Si de verdad es otra cosa, dilo en el motivo.',
                         v_ol->>'cuenta', v_ol->>'ultimos4', v_ol->>'cuenta');
    end if;
  end if;
  -- (Ronda 4b) EL PRINCIPIO. El dinero del banco que va al PATRIMONIO DEL
  -- ACCIONISTA (1130, 2900, 3000, 3100, 3200, 3900: fn_banco_es_accionista)
  -- va con su motivo escrito, salvo que el banco nombre una cuenta personal
  -- de Edgar dada de alta a propósito (fn_banco_cuenta_personal, o su
  -- tarjeta personal en 2900): en una S-corp cuenta para su base y sus
  -- distribuciones. Un número que no se conoce no es personal por defecto.
  -- Y un depósito que HOY explica un cobro anotado o una factura abierta
  -- por ese monto (la regla del cuadre 52: fn_banco_deposito_explicado) no
  -- se clasifica sin su motivo, salvo que vaya entero al patrimonio desde
  -- esa cuenta personal dada de alta. Antes el botón de la propia bandeja
  -- («De Edgar…: préstamo del accionista · 2900») pasaba sin motivo y el
  -- control salía en rojo; y con el número de la reserva recién abierta,
  -- «distribución · 3200» entraba en verde.
  select string_agg(format('%s (%s)', c.codigo, c.nombre), ', ' order by x.n) filter (where fn_banco_es_accionista(c.codigo)),
         count(*) filter (where not fn_banco_es_accionista(c.codigo))
    into v_acc, v_noacc
    from jsonb_array_elements(p_lineas) with ordinality as x(l, n)
    join cuentas c on c.codigo = x.l->>'cuenta';
  v_personal := coalesce(v_ol->>'clase' = 'personal', false);
  if v_motivo is null and m.monto > 0 and not (v_personal and v_acc is not null and v_noacc = 0) then
    v_expl := fn_banco_deposito_explicado(m);
  end if;
  if v_motivo is null and v_acc is not null and not v_personal then
    raise exception using errcode = 'MX008',
      message = format('%s es del patrimonio del accionista (lo que Edgar pone en la empresa o saca de ella: su préstamo, su '
                       'aportación, su distribución; un cargo personal en la tarjeta de la empresa): desde el banco va solo con su '
                       'motivo escrito, o sin él cuando el banco nombra una cuenta personal tuya dada de alta. %s%sDilo en el '
                       'motivo.', v_acc,
                       case when v_ol->>'clase' = 'desconocida'
                            then format('El banco dice que el otro lado es la cuenta ····%s, que no conozco: si es de la empresa (la '
                                        'reserva recién abierta, una tarjeta nueva, la línea de crédito…), da de alta su número (su '
                                        'estado de cuenta, o un lote vacío con "confirmo_cuenta": true) y es una transferencia '
                                        '(fn_banco_transferencia); si es tu cuenta personal, dala de alta desde el SQL Editor (select '
                                        'fn_banco_cuenta_personal(''%s'', ''el nombre de la cuenta'');) y entra sin motivo. ',
                                        v_ol->>'ultimos4', v_ol->>'ultimos4')
                            else '' end,
                       case when v_expl is not null
                            then format('Además, este depósito lo explica %s: si es su cobro, regístralo con él (fn_banco_casar_con o '
                                        'fn_banco_cobrar). ', v_expl)
                            else '' end);
  end if;
  if v_expl is not null then
    raise exception using errcode = 'MX008',
      message = format('Este depósito lo explica %s: clasificarlo sin motivo metería el dinero del cliente dos veces (el control lo '
                       'pondría en rojo, cuadre 52). Regístralo con su cobro (fn_banco_casar_con con {"cobro": …}, o fn_banco_cobrar '
                       'con su factura). Si de verdad es otra cosa, dilo en el motivo.', v_expl);
  end if;
  if v_4920 and not v_baja then
    raise exception using errcode = 'MX008',
      message = '4920 (la ganancia o pérdida en la venta de un activo) va junto con su baja: una línea a la cuenta del activo (15xx) '
                'o a su depreciación (1590), con el precio contra su valor en libros (f08).';
  end if;
  if m.estado_motivo = 'pago_proveedor' and v_costo and v_motivo is null then
    raise exception using errcode = 'MX008',
      message = 'Parece un pago a un proveedor con partidas abiertas: su gasto ya entró con sus tickets, y a un costo o un gasto '
                'entraría dos veces. Aplícalo a sus partidas (fn_banco_pagar_proveedor); si de verdad es otra compra, dilo en el '
                'motivo.';
  end if;
  if m.estado_motivo = 'reembolso_proveedor' and v_costo and v_motivo is null then
    raise exception using errcode = 'MX008',
      message = 'Parece el reembolso de un proveedor que tenía algo a tu favor (una devolución a su cuenta, un pago de más): va '
                'contra ese saldo (fn_banco_pagar_proveedor con este depósito), y al costo lo bajaría dos veces. Si de verdad es '
                'la devolución de una compra que no está en su cuenta, dilo en el motivo.';
  end if;
  v_res := fn_banco_asiento_edgar('movimientos_banco', m.id::text, m.fecha,
             coalesce(v_motivo, case when cardinality(v_rids) > 1 then format('Con sus gastos de Operaciones (recibos %s)', array_to_string(v_rids, ', '))
                                                                          || case when v_ya > 0 then format('; %s ya estaban en el libro', v_ya) else '' end
                                     when v_rid is not null then format('Con su gasto de Operaciones sin foto (recibo %s)', v_rid)
                                     else 'Clasificado por Edgar' end) || ': ' || coalesce(m.descripcion, m.memo, ''), v_lineas,
             fn_banco_proc(m, 'fn_banco_clasificar', coalesce(m.propuesta->>'regla', 'R10') || ' clasificado por Edgar')
             || jsonb_strip_nulls(jsonb_build_object('motivo_edgar', v_motivo, 'propuesta', m.propuesta->>'motivo',
                                                     -- (ronda 4b: la cuenta personal de Edgar dada de alta que
                                                     -- nombra el banco: el cuadre 52 la conoce)
                                                     'cuenta_personal', case when v_personal then v_ol->>'ultimos4' end,
                                                     'cuenta_personal_nombre', case when v_personal then v_ol->>'nombre' end))
             -- (20-dic-2026, C-F43) EL ENLACE: el gasto de Operaciones sin foto con que entra este cargo, su línea, su monto y
             -- el papel como es hoy. c3 lo lee de aquí (fn_puente_recibo_en_banco) y ese recibo ya no entra por su puente
             || case when v_rid is not null then jsonb_build_object('recibos_sin_foto', v_enl)
                          -- (y con cuáles de los que ya estaban en el libro casa además este cargo)
                          || case when v_ya > 0 then jsonb_build_object('recibos_ya_en_libro', (select jsonb_agg(y) from unnest(v_rids) y where y <> all (v_falt))) else '{}'::jsonb end
                     else '{}'::jsonb end);
  perform fn_banco_casar_lineas(m.id, 'clasificado', (select string_agg(x->>'cuenta', ',') from jsonb_array_elements(p_lineas) x),
                                (v_res->>'id')::uuid,
                                -- (C-F47: y las líneas de los que ya estaban en el libro por su recibo)
                                jsonb_build_array(jsonb_build_object('asiento_id', (v_res->>'id')::uuid, 'orden', 1)) || v_casa,
                                coalesce(m.propuesta->>'regla', 'R10') || ' clasificado por Edgar'
                                || coalesce(' (' || (m.propuesta->>'motivo') || ')', ''), false, true, v_motivo);
  -- (el ticket de otro total que Edgar dijo que no es: ya no se le propone,
  -- ni lo marca «llegó su ticket»; queda escrito por qué)
  if v_otro_l is not null then
    perform fn_banco_marca('movimiento:' || m.id);
    update movimientos_banco
       set propuesta = jsonb_build_object('descartados', coalesce(m.propuesta->'descartados', '[]'::jsonb) || v_otro_l,
                                          'descartado_motivo', v_motivo)
     where id = m.id;
    perform fn_banco_marca(null);
  end if;
  -- (20-dic-2026, C-F43) c3 mira el recibo otra vez aquí mismo: ya lo ve enlazado (no_aplica / en_banco) y sale de su bandeja. Si
  -- no pudiera, nada de lo de arriba queda
  foreach v_rid in array v_falt loop
    perform fn_puente_recibo(v_rid, 'banco');
  end loop;
  return fn_banco_resumen(p_movimiento);
end $$;
$mx_e59$;
  execute $mx_e59$
revoke execute on function public.fn_banco_clasificar(uuid, jsonb, text) from public, anon, authenticated, service_role;
$mx_e59$;
  execute $mx_e59$
grant  execute on function public.fn_banco_clasificar(uuid, jsonb, text) to authenticated;
$mx_e59$;

  v_paso := 'fn_banco_control(text,text[])';
  -- (por tramos: de sus 1768 líneas, 1760 son las que ya están en la base; aquí van las otras)
  if (select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) from pg_proc p where p.oid = to_regprocedure('public.fn_banco_control(text,text[])')) is distinct from '618829bd98fa3620f8bb19619010795d' then
    v_l := string_to_array(replace((select p.prosrc from pg_proc p where p.oid = to_regprocedure('public.fn_banco_control(text,text[])')), chr(13), ''), chr(10));
    execute $mx_e59$
create or replace function public.fn_banco_control(p_periodo text, p_vistas text[] default null)
returns table (orden int, vista text, filas bigint, esperadas bigint, ok boolean, detalle text)
language plpgsql
set search_path = public, pg_temp
set jit = off
as $$
$mx_e59$ || array_to_string(v_l[2:535], chr(10)) || $mx_e59$
                  case when m.fecha_transaccion is not null then least(m.fecha_transaccion, m.fecha) - 3 else m.fecha - 7 end as desde,
                  -- (2-ene-2027, C-F59: ¿ya tiene su gasto unido? Entonces el recibo de otro total de ese comercio es otra compra,
                  -- como en fn_banco_tickets_llegados)
                  exists (select 1 from puente_en_banco u
                           where u.asiento_id = m.asiento_id and u.suelto_el is null and u.origen <> 'no') as unido
$mx_e59$ || array_to_string(v_l[537:620], chr(10)) || $mx_e59$
                and not m.unido
$mx_e59$ || array_to_string(v_l[621:1762], chr(10)) || $mx_e59$
end $$;$mx_e59$;
  end if;
  execute $mx_e59$
revoke execute on function public.fn_banco_control(text, text[]) from public, anon, authenticated, service_role;
$mx_e59$;
  execute $mx_e59$
grant  execute on function public.fn_banco_control(text, text[]) to authenticated;
$mx_e59$;
  execute $mx_e59$
comment on function public.fn_banco_clasificar(uuid, jsonb, text)   is 'c6: lo que no casó con nada, con sus líneas (Edgar dice de qué es). Primero casar: lo que ya está en el libro no se clasifica. (C-F28) Antes pregunta a la Bandeja nueva, si está (fn_bandeja_freno_c8): lo de un prestamista no entra por aquí como un gasto, algo personal o un pago por trabajo (MX008), salvo que llame la propia Bandeja (fn_bandeja_hacer).';
$mx_e59$;
  execute $mx_e59$
comment on function public.fn_banco_control(text, text[])           is 'c6: lo que conta.js lee antes de pintar el banco: filas de cada vista contra las que dicen las tablas, los cuadres y las protecciones. ok = false no se pinta. p_vistas: las vistas de la pantalla (nulo, todas), o un cuadre suelto por su nombre.';
$mx_e59$;
  execute $mx_e59$
comment on function public.fn_banco_no_tarjeta(text, text, text, text) is 'c6 (C-F59): ¿este movimiento NO puede ser una compra con tarjeta? Recibe el tipo de la cuenta, el tipo que dice el banco, la columna del cheque tal cual y la descripción normalizada. Sí, solo en una cuenta del banco (en una tarjeta de crédito, nunca), si el banco no lo llama POS ni ATM y es: un Zelle (la palabra ZELLE, sin CARD, CHECKCARD, POS ni PURCHASE), un ACH («ORIG CO NAME»; el tipo DIRECTDEBIT solo, no) o un cheque (el tipo CHECK con su número en la columna del cheque, o una descripción que no es más que el cheque, «CHECK # 1234»; el tipo CHECK sin número, el número sin el tipo y un número de cheque dentro de un texto más largo, no). Ante la duda dice que no: el freno «otro total» sigue. Entre un movimiento de esos y un recibo pagado con tarjeta, el parecido de los montos no cuenta (el motor y fn_banco_clasificar); el del nombre del comercio, sí. Su copia para la Bandeja: fn_bandeja_no_tarjeta (c17). Interna.';
$mx_e59$;

-- ---------------------------------------------------------------------
-- 3 · LA BANDEJA (c17): lo de la c17-bandeja.sql de hoy, en su orden: lo
--     que pide tener debajo, la copia de la regla nueva, los recibos que la
--     puerta del banco nombraría y el gasto sin foto que «se le parece».
-- ---------------------------------------------------------------------

  v_paso := 'fn_bandeja_precondiciones()';
  execute $mx_e59$
create or replace function public.fn_bandeja_precondiciones() returns text
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  v_falta text[] := '{}';
  v_x     text;
  c_tablas constant text[] := array['bandeja_config', 'bandeja_memoria', 'bandeja_dimelo', 'bandeja_hechos'];
  c_vistas constant text[] := array['v_bandeja_control'];
begin
  -- (23-dic, C-F44; 24-dic, C-F47) los puentes y el banco de hoy: la tabla del enlace y las puertas que casan un cargo con uno o con
  -- varios gastos son suyas. Va lo primero: con los de antes se dice qué pegar, y no el nombre de lo que les falta
  if to_regprocedure('public.fn_puente_version()') is not null and to_regprocedure('public.fn_banco_version()') is not null then
    -- (2-ene-2027, C-F59) y el banco de ese día: lo que aquí se dice de «otro total» es lo que hace SU puerta desde entonces
    if fn_puente_version() < 2026122401 or fn_banco_version() < 2027010201 then
      return format('c17 pide los puentes del 24-dic-2026 y el banco del 2-ene-2027 (c3-puentes.sql con la marca 2026122401 o mayor y '
                    'c6-banco.sql con la 2027010201 o mayor; aquí están la %s y la %s): pégalos antes, en ese orden.',
                    fn_puente_version(), fn_banco_version());
    end if;
  end if;
  foreach v_x in array array['es_dueno()', 'fn_desde_editor()', 'fn_fecha_miami(timestamptz)',
                             'fn_banco_clasificar(uuid,jsonb,text)', 'fn_banco_cobrar(uuid,jsonb,text)',
                             'fn_banco_transferencia(uuid,text,text)', 'fn_banco_descasar(uuid,text)', 'fn_banco_casar(uuid)',
                             'fn_cobro_anular(uuid,text)',
                             'fn_banco_dice_nomina(text,text)', 'fn_contador_exigir()', 'fn_contador_cfg()',
                             'fn_contador_sin_datos(text)', 'fn_contador_sin_datos_norm(text,text,text)',
                             'fn_contador_sin_datos_jsonb(jsonb)', 'fn_contador_tope()',
                             -- (23-dic, C-F44) lo de c3 y de c6 con que un gasto se une a su cargo ya registrado
                             'fn_puentes_en_banco_igual(bigint,uuid)', 'fn_puentes_en_banco_sello(puente_en_banco)',
                             'fn_banco_casar_con(uuid,jsonb,text)', 'fn_banco_duplicado(uuid,boolean,text)',
                             -- (24-dic, C-F47) la factura entera y sus partes (c3), y la suma de varios gastos en la puerta del banco (c6)
                             'fn_puentes_factura_partes(bigint)', 'fn_puentes_confirmar(text,bigint,text,text)', 'fn_banco_suma(uuid[],bigint,boolean)',
                             'fn_puente_version()', 'fn_banco_version()'] loop
    if to_regprocedure('public.' || v_x) is null then
      v_falta := v_falta || v_x;
    end if;
  end loop;
  foreach v_x in array array['cuentas', 'periodos', 'asientos', 'asiento_lineas', 'perfiles', 'proyectos', 'facturas', 'recibos',
                             'horas', 'movimientos_banco', 'banco_casados', 'prestamos', 'tarjetas', 'puente_cuentas',
                             'contador_config', 'contador_propuestas', 'contador_reglas', 'asistente_uso', 'v_banco_bandeja',
                             'facturas_cobro', 'v_contador_cuentas', 'puente_documentos', 'puente_en_banco', 'conciliaciones'] loop
    if to_regclass('public.' || v_x) is null then
      v_falta := v_falta || v_x;
    end if;
  end loop;
  if cardinality(v_falta) > 0 then
    return format('c17 se pega después de c1, c2, c3, c6 y c8 (y de las demás capas si se usan), con las tablas de la app: falta %s.',
                  array_to_string(v_falta, ', '));
  end if;
  -- Las columnas de otras capas y de la app que esta capa lee por su nombre.
  select string_agg(x.t || '.' || x.c, ', ' order by x.t, x.c) into v_x
    from (values ('movimientos_banco', 'desc_norm'), ('movimientos_banco', 'propuesta'), ('movimientos_banco', 'estado'),
                 ('movimientos_banco', 'posible_duplicado_de'), ('movimientos_banco', 'duplicado'), ('movimientos_banco', 'asiento_id'),
                 ('movimientos_banco', 'tipo_banco'), ('movimientos_banco', 'cheque'), ('movimientos_banco', 'fecha_transaccion'),
                 ('facturas', 'pagada'), ('facturas', 'cobrada_el'), ('facturas', 'metodo_cobro'), ('facturas', 'estado'),
                 ('facturas_cobro', 'saldo_cxc'), ('facturas_cobro', 'saldo_retencion'), ('facturas_cobro', 'saldo_libro'),
                 ('proyectos', 'nombre'), ('proyectos', 'cliente'), ('proyectos', 'estado'),
                 ('horas', 'fecha'), ('horas', 'proyecto_id'), ('horas', 'horas'),
                 ('prestamos', 'prestamista'), ('prestamos', 'descriptor'), ('prestamos', 'cuenta'), ('prestamos', 'estado'),
                 ('tarjetas', 'cuenta'), ('tarjetas', 'activa'), ('tarjetas', 'ultimos4'), ('perfiles', 'rol'), ('perfiles', 'activo'),
                 ('perfiles', 'nombre'), ('recibos', 'contabilizado_en'), ('facturas', 'cobrado'),
                 ('cuentas', 'tipo'), ('cuentas', 'regla_obra'), ('cuentas', 'imputable'), ('cuentas', 'nombre_en'),
                 ('contador_propuestas', 'movimiento_id'), ('contador_propuestas', 'estado'), ('contador_config', 'modelo'),
                 ('asistente_uso', 'accion'), ('asistente_uso', 'costo_centavos')) as x(t, c)
   where not exists (select 1 from information_schema.columns k
                      where k.table_schema = 'public' and k.table_name = x.t and k.column_name = x.c);
  if v_x is not null then
    return format('faltan columnas que esta capa lee: %s. ¿Es la base de la app, con c3, c6 y c8 pegados?', v_x);
  end if;
  -- Una tabla con el nombre de las de c17 que no sea de c17: se para antes de
  -- tocar nada.
  foreach v_x in array array['bandeja_config:solo_tope', 'bandeja_memoria:clave', 'bandeja_dimelo:frase', 'bandeja_hechos:fuente'] loop
    if to_regclass('public.' || split_part(v_x, ':', 1)) is not null
       and not exists (select 1 from information_schema.columns
                        where table_schema = 'public' and table_name = split_part(v_x, ':', 1) and column_name = split_part(v_x, ':', 2)) then
      return format('la tabla %s ya existe en esta base y no es la de c17 (no tiene la columna %s): otra cosa usa ese nombre. No la '
                    'toco; avisa antes de seguir.', split_part(v_x, ':', 1), split_part(v_x, ':', 2));
    end if;
  end loop;
  -- Una vista o una función con nombre de c17 que no sea de c17: «create or
  -- replace» la pisaría sin avisar.
  select string_agg(x.que, ', ' order by x.que) into v_x
    from (select 'la vista ' || c.relname as que
            from pg_class c
           where c.relnamespace = 'public'::regnamespace and c.relkind in ('v', 'm') and c.relname = any (c_vistas)
             and coalesce(obj_description(c.oid, 'pg_class'), '') not like 'c17: %'
          union all
          select 'la función ' || p.oid::regprocedure::text
            from pg_proc p
           where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%'
             and coalesce(obj_description(p.oid, 'pg_proc'), '') not like 'c17: %') x;
  if v_x is not null then
    return format('ya hay en esta base, con nombre de c17 y sin ser de c17: %s. No lo piso; avisa antes de seguir.', v_x);
  end if;
  if not fn_desde_editor() then
    return 'Pégalo en el SQL Editor de Supabase: desde la app no se instala nada.';
  end if;
  if not exists (select 1 from perfiles p where p.rol = 'dueno' and coalesce(p.activo, true)) then
    return 'no hay un dueño activo en perfiles: la Bandeja la contesta el dueño.';
  end if;
  return null;
end $$;
$mx_e59$;
  execute $mx_e59$
revoke execute on function public.fn_bandeja_precondiciones() from public, anon, authenticated, service_role;
$mx_e59$;
  execute $mx_e59$
comment on function public.fn_bandeja_precondiciones() is 'c17: lo que falta para pegar c17-bandeja.sql (nulo = nada).';
$mx_e59$;

  v_paso := 'fn_bandeja_no_tarjeta(text,text,text,text)';
  execute $mx_e59$
create or replace function public.fn_bandeja_no_tarjeta(p_cuenta_tipo text, p_tipo text, p_cheque text, p_dn text)
returns boolean
language sql
immutable
set search_path = public, pg_temp
as $$
  select coalesce(p_cuenta_tipo, '') = 'banco'
         and upper(btrim(coalesce(p_tipo, ''))) not in ('POS', 'ATM')
         and ((coalesce(p_dn, '') ~ '(^| )ZELLE( |$)' and coalesce(p_dn, '') !~ '(^| )(CARD|CHECKCARD|POS|PURCHASE)( |$)')
              or coalesce(p_dn, '') ~ '(^| )ORIG CO NAME( |$)'
              or (upper(btrim(coalesce(p_tipo, ''))) = 'CHECK' and btrim(coalesce(p_cheque, '')) ~ '^0*[1-9][0-9]*$')
              or coalesce(p_dn, '') ~ '^(CHECK|CHEQUE) ?#? ?[0-9]{1,10}$')
$$;
$mx_e59$;
  execute $mx_e59$
revoke execute on function public.fn_bandeja_no_tarjeta(text, text, text, text) from public, anon, service_role;
$mx_e59$;
  execute $mx_e59$
grant  execute on function public.fn_bandeja_no_tarjeta(text, text, text, text) to authenticated;
$mx_e59$;
  execute $mx_e59$
comment on function public.fn_bandeja_no_tarjeta(text, text, text, text) is 'c17: (C-F59) ¿este movimiento NO puede ser una compra con tarjeta? La copia, letra por letra, de fn_banco_no_tarjeta (c6), que la Bandeja no puede llamar: sí, solo en una cuenta del banco y solo de un Zelle, de un ACH («ORIG CO NAME») o de un cheque (el tipo CHECK con su número, o una descripción que no es más que el cheque); ante la duda, no. Entre un movimiento de esos y un recibo o un gasto pagado con tarjeta, el parecido de los montos no cuenta; el del nombre del comercio, sí. Solo mira lo que le dan.';
$mx_e59$;

  v_paso := 'fn_bandeja_otros_recibos(uuid)';
  execute $mx_e59$
create or replace function public.fn_bandeja_otros_recibos(p_movimiento uuid) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  m    movimientos_banco;
  v_nt boolean;
begin
  select * into m from movimientos_banco where id = p_movimiento;
  if not found or m.monto >= 0 then
    return '[]'::jsonb;
  end if;
  v_nt := fn_bandeja_no_tarjeta((select case when k.tipo = 'activo' and left(k.codigo, 2) = '10' then 'banco' else 'tarjeta' end
                                   from cuentas k where k.codigo = m.cuenta), m.tipo_banco, m.cheque, m.desc_norm);
  return coalesce((
    select jsonb_agg(jsonb_strip_nulls(jsonb_build_object('recibo', x.id, 'fecha', x.fecha, 'total', -l.monto, 'proveedor', x.proveedor,
             'parecido', case when not fn_bandeja_misma_tienda(x.proveedor, m.desc_norm) then true end,
             'callado', case when coalesce(m.propuesta->'descartados', '[]'::jsonb) ? (l.asiento_id::text || ':' || l.orden)
                               or exists (select 1 from puente_en_banco n where n.recibo_id = x.id and n.movimiento_id = m.id and n.origen = 'no' and n.suelto_el is null)
                               or exists (select 1 from movimientos_banco o
                                           where o.cuenta = m.cuenta and o.monto = l.monto and o.estado = 'pendiente' and o.id <> m.id
                                             and x.fecha between (case when o.fecha_transaccion is not null then least(o.fecha_transaccion, o.fecha) - 3 else o.fecha - 7 end) and o.fecha + 3)
                             then true end)) order by x.fecha, x.id)
      from (select r.id, r.contabilizado_en, coalesce(r.fecha, fn_fecha_miami(r.creado)) as fecha, nullif(btrim(r.proveedor), '') as proveedor
              from recibos r
             where r.contabilizado_en is not null and r.estado is distinct from 'anulado'
               and coalesce(r.fecha, fn_fecha_miami(r.creado)) between (case when m.fecha_transaccion is not null then least(m.fecha_transaccion, m.fecha) - 3 else m.fecha - 7 end) and m.fecha + 3
            offset 0) x
      join asiento_lineas l on l.asiento_id = x.contabilizado_en and l.cuenta = m.cuenta and l.monto < 0 and l.monto <> m.monto
     where not exists (select 1 from banco_casado_lineas bl where bl.asiento_id = l.asiento_id and bl.orden = l.orden and bl.vigente)
       and ((abs(l.monto - m.monto) <= 0.12 * greatest(abs(l.monto), abs(m.monto))
             and not (v_nt and coalesce((select jsonb_typeof(a.procedencia->'reglas'->'tarjeta') = 'object' from asientos a where a.id = l.asiento_id), false)))
            or fn_bandeja_misma_tienda(x.proveedor, m.desc_norm))), '[]'::jsonb);
end $$;
$mx_e59$;
  execute $mx_e59$
revoke execute on function public.fn_bandeja_otros_recibos(uuid) from public, anon, service_role;
$mx_e59$;
  execute $mx_e59$
grant  execute on function public.fn_bandeja_otros_recibos(uuid) to authenticated;
$mx_e59$;
  execute $mx_e59$
comment on function public.fn_bandeja_otros_recibos(uuid) is 'c17: los recibos con foto de esa tienda (o parecidos), con otro total, que esperan su cargo en los días de este: lo que la puerta del banco nombraría al registrar una suma (C-F47). (C-F59) Como ella, no nombra el recibo pagado con tarjeta que solo se parece en el total si el movimiento es un Zelle, un ACH o un cheque de la cuenta del banco. Solo lee.';
$mx_e59$;

  v_paso := 'fn_bandeja_sin_foto_lote(uuid)';
  execute $mx_e59$
create or replace function public.fn_bandeja_sin_foto_lote(p_movimiento uuid default null) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  c_nada  constant jsonb := jsonb_build_object('cargos', '{}'::jsonb, 'cerca', '[]'::jsonb);
  v_car   jsonb;
  v_tod   jsonb;
  v_cer   jsonb;
  v_desde date;
  v_hasta date;
  v_sum   jsonb;
  v_fac   jsonb;
  v_dis   jsonb;
begin
  perform fn_bandeja_exigir_dueno();
  if to_regprocedure('public.fn_puente_recibo_en_banco(bigint)') is null
     or coalesce((select position('recibos_sin_foto' in pp.prosrc) from pg_proc pp
                   where pp.oid = to_regprocedure('public.fn_banco_clasificar(uuid,jsonb,text)')), 0) = 0 then
    return c_nada;
  end if;
  -- LOS DÍAS QUE SE MIRAN: los de ese cargo (su ventana, la de c6), o los de todos los cargos pendientes (del primero al último, con
  -- sus siete días de antes: fuera de ahí ningún gasto cuadra ni se parece a ninguno)
  if p_movimiento is not null then
    select case when mb.fecha_transaccion is not null then least(mb.fecha_transaccion, mb.fecha) - 3 else mb.fecha - 7 end, mb.fecha + 3
      into v_desde, v_hasta
      from movimientos_banco mb
     where mb.id = p_movimiento and mb.estado = 'pendiente' and mb.monto < 0;
  else
    select min(least(mb.fecha, coalesce(mb.fecha_transaccion, mb.fecha))) - 7, max(mb.fecha) + 3
      into v_desde, v_hasta
      from movimientos_banco mb
     where mb.estado = 'pendiente' and mb.monto < 0;
  end if;
  if v_desde is null then
    return c_nada;
  end if;
  -- (C-F47) LOS CARGOS QUE SON LA SUMA DE VARIOS GASTOS (fn_bandeja_suma: la regla, en un solo sitio). Se calcula con todos los
  -- pendientes a la vez, y va aparte de los que cuadran exacto (cargos): nunca entra solo
  -- (con el dia en que entraria si el mes del cargo ya esta cerrado, como en los que cuadran exacto)
  -- (y los otros recibos de esa tienda, con otro total, que la puerta del banco nombraría: la tarjeta los dice antes)
  select coalesce(jsonb_object_agg(z.mov, jsonb_strip_nulls(jsonb_build_object('de', z.a, 'clase', z.c, 'entra_el', z.abre,
                                                                               'tienda', nullif(fn_bandeja_otros_recibos(z.mov::uuid), '[]'::jsonb)))), '{}'::jsonb) into v_sum
    from (select s.movimiento::text as mov, jsonb_agg(s.partes) as a,
                 jsonb_agg(jsonb_strip_nulls(jsonb_build_object('clase', s.clase, 'entera', s.entera, 'lejos', s.lejos, 'otro', s.otro, 'entero', s.entero))) as c,
                 (select min(pa.desde) from periodos pa join movimientos_banco mb on mb.id = s.movimiento
                   where pa.tipo = 'mes' and pa.estado = 'abierto' and pa.desde > mb.fecha
                     and exists (select 1 from periodos pe where pe.tipo <> 'anio' and pe.estado is distinct from 'abierto'
                                                             and mb.fecha between pe.desde and pe.hasta)) as abre
            from fn_bandeja_suma(case when p_movimiento is not null then array[p_movimiento] end, null, false) s group by s.movimiento) z;
  -- (C-F47) las facturas anotadas enteras y por partes, una vez: van también en el lote (facturas), y fn_bandeja_leer dice con ellas las que
  -- están dos veces en el libro, sin leer los recibos otra vez. Y los cargos que son la suma de TODOS los gastos de una (distintas)
  select coalesce(jsonb_agg(to_jsonb(f)), '[]'::jsonb) into v_fac from fn_puentes_factura_partes() f;
  select coalesce(jsonb_object_agg(c.movimiento, to_jsonb(c) - 'movimiento' - 'estado' - 'fecha'), '{}'::jsonb) into v_dis
    from fn_bandeja_factura_cargo(v_fac, p_movimiento) c where c.estado = 'pendiente';
  -- (lo barato primero: sin ningún gasto sin foto —o anulado— de esos días por registrar, no hay nada más que mirar)
  if not exists (select 1 from recibos r
                  where r.estado in ('sin_foto', 'anulado') and r.total is not null and r.contabilizado_en is null
                    and coalesce(r.fecha, fn_fecha_miami(r.creado)) between v_desde and v_hasta) then
    return c_nada || jsonb_build_object('sumas', v_sum, 'facturas', v_fac, 'distintas', v_dis);
  end if;
  -- 1. LOS QUE CUADRAN EXACTO (estrictos), cargo por cargo
  with fp as materialized (select f.* from jsonb_to_recordset(v_fac) f(entero bigint, parte bigint, entero_dentro boolean, parte_dentro boolean)),
       gastos as materialized (
         select r.id, round(r.total, 2) as total, coalesce(r.fecha, fn_fecha_miami(r.creado)) as fecha, btrim(r.proyecto_id) as proyecto_id,
                p.nombre as obra, nullif(btrim(r.co), '') as co, mc.cuenta, mc.categoria, mc.confirmado_el is not null as confirmada,
                nullif(btrim(regexp_replace(coalesce(r.notas, ''), '\s+', ' ', 'g')), '') as nota, nullif(btrim(r.proveedor), '') as proveedor,
                lower(btrim(coalesce(r.metodo_pago, ''))) as metodo, nullif(btrim(r.ultimos4), '') is not null as dice_u4,
                nullif(right(regexp_replace(coalesce(r.ultimos4, ''), '[^0-9]', '', 'g'), 4), '') as u4
           from recibos r
           join puente_documentos d on d.tabla = 'recibos' and d.documento_id = r.id::text and d.estado = 'pendiente' and d.codigo = 'sin_foto'
           join proyectos p on p.id = btrim(r.proyecto_id)
           join mapeo_categoria_recibo mc on mc.categoria = lower(btrim(regexp_replace(coalesce(r.categoria, ''), '[[:space:]]+', ' ', 'g')))
           join cuentas kc on kc.codigo = mc.cuenta
          where r.estado = 'sin_foto' and r.total is not null and round(r.total, 2) > 0 and r.contabilizado_en is null
            and coalesce(r.fecha, fn_fecha_miami(r.creado)) between v_desde and v_hasta
            -- («sin_asignar» es como el conector deja una compra sin obra: para c3 es sin obra, y aquí también, aunque hubiera una
            -- obra con ese nombre)
            and lower(btrim(r.proyecto_id)) not in ('sin_asignar', 'sin asignar')
            and kc.activa and kc.imputable
            and (kc.tipo in ('costo', 'gasto', 'otro_gasto') or (kc.tipo = 'activo' and kc.codigo ~ '^1[3-6]'))
            and lower(btrim(coalesce(r.metodo_pago, ''))) not in ('efectivo', 'cuenta_proveedor')
            and not exists (select 1 from asientos a
                             where a.origen_tabla = 'recibos' and a.origen_id = r.id::text and a.camino not in ('reverso', 'reverso_automatico')
                               and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso'))
            and not exists (select 1 from asientos a
                             where a.procedencia ? 'recibos_sin_foto'
                               and (a.procedencia->'recibos_sin_foto') @> jsonb_build_array(jsonb_build_object('recibo', r.id))
                               and a.origen_tabla = 'movimientos_banco' and a.camino not in ('reverso', 'reverso_automatico')
                               and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso'))
            -- (23-dic, C-F44) ni el que ya está UNIDO a un cargo registrado (la tabla del enlace, con su asiento vivo)
            and not exists (select 1 from puente_en_banco u
                              join asientos a on a.id = u.asiento_id
                             where u.recibo_id = r.id and u.suelto_el is null and u.origen <> 'no'
                               and a.camino not in ('reverso', 'reverso_automatico')
                               and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso'))
            -- (C-F47) ni la factura entera cuyas partes ya entraron, ni la parte de una que ya entró entera: es la misma compra
            and not exists (select 1 from fp where fp.entero = r.id and fp.parte_dentro or fp.parte = r.id and fp.entero_dentro)),
       cargos as materialized (
         -- (TODOS los cargos pendientes DE ESOS MONTOS: «el único cargo que cuadra con ese gasto» se cuenta entre todos, también los
         -- que tienen un posible duplicado por decir o los que c6 explica de otra forma; `elegible`: los que esta regla puede
         -- registrar. Un cargo de otro monto no cuadra con ningún gasto: no hace falta traerlo)
         select mb.id, mb.cuenta, mb.fecha, mb.fecha_transaccion, mb.monto, mb.desc_norm, mb.descripcion, mb.memo, mb.tipo_banco, mb.cheque,
                mb.propuesta, k.tipo,
                (not (mb.posible_duplicado_de is not null and mb.duplicado is null)
                 and coalesce(mb.propuesta->>'motivo' in ('ticket_en_bandeja', 'sin_ticket'), false)) as elegible,
                -- (23-dic) el que fue un posible duplicado, ya contestado «no es el mismo»: se propone, pero no entra solo (lo mismo
                -- que exige la puerta de «entra solo» en fn_bandeja_hacer)
                (mb.posible_duplicado_de is not null) as fue_dup
           from movimientos_banco mb
           join cuentas k on k.codigo = mb.cuenta
          where mb.estado = 'pendiente' and mb.monto < 0
            and mb.monto in (select -g.total from gastos g)),
       pares as materialized (
         select c.id as mov, c.fecha as mov_fecha, c.fecha_transaccion as mov_ftx, c.monto, c.descripcion, c.desc_norm, c.memo, c.tipo_banco,
                c.cheque, c.cuenta as mov_cuenta, c.propuesta, c.elegible, c.fue_dup, g.*,
                (g.dice_u4 and exists (select 1 from tarjetas t where t.ultimos4 = g.u4 and t.activa and t.cuenta = c.cuenta)) as por_tarjeta
           from cargos c
           join gastos g
             on -g.total = c.monto
            and g.fecha between (case when c.fecha_transaccion is not null then least(c.fecha_transaccion, c.fecha) - 3 else c.fecha - 7 end)
                            and c.fecha + 3
            and case when g.dice_u4 then exists (select 1 from tarjetas t where t.ultimos4 = g.u4 and t.activa and t.cuenta = c.cuenta)
                     when g.metodo = 'credito' then c.tipo = 'pasivo'
                     when g.metodo in ('debito', 'zelle') then c.tipo = 'activo'
                     else true end
          -- (23-dic, C-F44) el par del que Edgar dijo «son dos compras» no es un par: ni entra solo ni se pregunta otra vez
          where not exists (select 1 from puente_en_banco n
                             where n.origen = 'no' and n.suelto_el is null and n.recibo_id = g.id and n.movimiento_id = c.id)),
       marc as (
         select p.*, count(*) over (partition by p.mov) as n_gastos, count(*) over (partition by p.id) as n_cargos
           from pares p),
       -- (24-dic) LOS PARES QUE SE CONTESTAN AQUÍ: los de los cargos que esta regla puede registrar (o los de ESE cargo)
       suyos as materialized (
         select q.* from marc q where q.elegible and (p_movimiento is null or q.mov = p_movimiento)),
       -- (24-dic) DE CADA NOMBRE Y DE CADA CARGO, UNA VEZ: las palabras del proveedor de cada gasto, las del nombre que escribe el
       -- banco (las compras de una misma tienda lo comparten), y de cada cargo si es una compra y de qué día
       nom_g as materialized (
         select x.proveedor, fn_bandeja_nombra_palabras(x.proveedor, true) as pal from (select distinct s.proveedor from suyos s) x),
       nom_b as materialized (
         select x.desc_norm, fn_bandeja_nombra_palabras(x.desc_norm, false) as pal from (select distinct s.desc_norm from suyos s) x),
       del as materialized (
         select x.mov, fn_bandeja_no_compra(x.desc_norm, x.memo, x.monto, x.tipo_banco, x.cheque) as no_compra,
                fn_bandeja_dia_compra(x.mov_fecha, x.mov_ftx, x.memo, x.descripcion) as compra
           from (select distinct s.mov, s.desc_norm, s.memo, s.monto, s.tipo_banco, s.cheque, s.mov_fecha, s.mov_ftx, s.descripcion from suyos s) x),
       -- (24-dic) LO QUE YA ESTÁ EN EL LIBRO Y ESPERA SU CARGO, de las cuentas de esos cargos: lo que la puerta del banco mira antes
       -- de registrar nada (fn_banco_clasificar): una línea por el MISMO monto (no deja: se casa) o un recibo de la misma tienda, o
       -- que se le parece, con OTRO total (lo pregunta). Con la misma ventana de días y las mismas cuentas que ella
       libres as materialized (
         select a.id as asiento_id, l.orden, l.cuenta, l.monto, a.numero, a.origen_tabla,
                case when a.origen_tabla = 'recibos' and a.origen_id ~ '^-?[0-9]{1,18}$' then a.origen_id::bigint end as recibo,
                coalesce(case when a.procedencia->>'fecha_documento' ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
                              then (a.procedencia->>'fecha_documento')::date end, a.fecha_contable) as fdoc,
                -- (2-ene-2027, C-F59) ¿ese recibo se pagó con tarjeta? Lo dice su asiento (la tarjeta con que c3 lo contabilizó)
                coalesce(jsonb_typeof(a.procedencia->'reglas'->'tarjeta') = 'object', false) as tj
           from asiento_lineas l
           join asientos a on a.id = l.asiento_id
          where l.cuenta = any (array(select distinct s.mov_cuenta from suyos s)) and l.monto < 0
            and a.fecha_contable >= greatest((select min(least(s.mov_fecha, coalesce(s.mov_ftx, s.mov_fecha))) from suyos s) - 60,
                                             coalesce((select max(pe.hasta) + 1 from periodos pe where pe.tipo = 'apertura'), date '2026-10-01'))
            and (a.origen_tabla = 'recibos' or l.monto = any (array(select distinct s.monto from suyos s)))
            and a.camino not in ('reverso', 'reverso_automatico') and a.tipo <> 'apertura' and not a.reversible
            and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino in ('reverso', 'reverso_automatico'))
            and not exists (select 1 from banco_casado_lineas cl where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente)),
       puerta as materialized (
         select x.mov,
                (select jsonb_strip_nulls(jsonb_build_object('recibo', b.recibo, 'fecha', b.fdoc, 'total', -b.monto, 'numero', b.numero,
                                                             'obra', (select p5.nombre from recibos r5 join proyectos p5 on p5.id = btrim(r5.proyecto_id)
                                                                       where r5.id = b.recibo)))
                   from libres b
                  where b.cuenta = x.mov_cuenta and b.monto = x.monto and b.fdoc between x.desde and x.mov_fecha + 3
                    and not exists (select 1 from puente_en_banco n where n.origen = 'no' and n.suelto_el is null
                                                                      and n.recibo_id = b.recibo and n.movimiento_id = x.mov)
                  order by (b.recibo is null), b.fdoc, b.numero limit 1) as en_libro,
                (select jsonb_agg(jsonb_strip_nulls(jsonb_build_object('recibo', b.recibo, 'fecha', b.fdoc, 'total', -b.monto,
                                                                       'proveedor', nullif(btrim(rb.proveedor), ''),
                                                                       -- (el que solo se parece en el total: no se dice que sea de esa tienda)
                                                                       'parecido', case when not fn_bandeja_misma_tienda(rb.proveedor, x.desc_norm) then true end))
                                  order by b.fdoc, b.numero)
                   from libres b
                   join recibos rb on rb.id = b.recibo
                  where b.cuenta = x.mov_cuenta and b.monto <> x.monto and b.fdoc between x.desde and x.mov_fecha + 3
                    -- (2-ene-2027, C-F59: como la puerta, el parecido del total no cuenta entre un Zelle, un ACH o un cheque de la cuenta
                    -- del banco y un recibo pagado con tarjeta; el de esa tienda, sí)
                    and ((abs(b.monto - x.monto) <= 0.12 * greatest(abs(b.monto), abs(x.monto)) and not (x.nt and b.tj))
                         or fn_bandeja_misma_tienda(rb.proveedor, x.desc_norm))
                    and not (coalesce(x.propuesta->'descartados', '[]'::jsonb) ? (b.asiento_id::text || ':' || b.orden))
                    -- (ni el que el dueño ya dijo que es otra compra: la puerta tampoco lo nombra)
                    and not exists (select 1 from puente_en_banco n where n.recibo_id = b.recibo and n.movimiento_id = x.mov and n.origen = 'no' and n.suelto_el is null)
                    -- (no, si ese recibo es el de OTRO cargo que ya espera, por su mismo monto)
                    and not exists (select 1 from movimientos_banco o
                                     where o.cuenta = x.mov_cuenta and o.monto = b.monto and o.estado = 'pendiente' and o.id <> x.mov
                                       and (b.fdoc between (case when o.fecha_transaccion is not null then least(o.fecha_transaccion, o.fecha) - 3
                                                                 else o.fecha - 7 end) and o.fecha + 3
                                            or (o.cheque ~ '^[0-9]+$' and ltrim(o.cheque, '0') <> '' and b.fdoc between o.fecha - 60 and o.fecha + 3)))) as tienda
           from (select distinct on (s.mov) s.mov, s.mov_cuenta, s.monto, s.mov_fecha, s.desc_norm, s.propuesta,
                        case when s.mov_ftx is not null then least(s.mov_ftx, s.mov_fecha) - 3 else s.mov_fecha - 7 end as desde,
                        fn_bandeja_no_tarjeta((select case when k.tipo = 'activo' and left(k.codigo, 2) = '10' then 'banco' else 'tarjeta' end
                                                 from cuentas k where k.codigo = s.mov_cuenta), s.tipo_banco, s.cheque, s.desc_norm) as nt
                   from suyos s order by s.mov) x),
       -- (lo que mira cada par se lee UNA vez para todos, y solo de los montos de esos cargos)
       -- LOS OTROS RECIBOS de esos montos que esperan un dato en la lista de c3 (lo que mira la puerta de c6); tcta: la cuenta de la
       -- tarjeta que dice, si dice una dada de alta
       esperan_d as materialized (
         select distinct case when d2.documento_id ~ '^-?[0-9]{1,18}$' then d2.documento_id::bigint end as recibo
           from puente_documentos d2
          where d2.tabla = 'recibos' and d2.estado in ('pendiente', 'espera', 'error')),
       esperan as materialized (
         select r2.id, -round(r2.total, 2) as monto, coalesce(r2.fecha, fn_fecha_miami(r2.creado)) as fecha,
                (select t.cuenta from tarjetas t where t.ultimos4 = btrim(r2.ultimos4)) as tcta
           from esperan_d d2
           join recibos r2 on r2.id = d2.recibo
          where r2.contabilizado_en is null and r2.estado is distinct from 'anulado'
            and r2.total is not null and -round(r2.total, 2) in (select c.monto from cargos c)
            and coalesce(r2.metodo_pago, '') not in ('efectivo', 'cuenta_proveedor')),
       -- (23-dic) LOS CARGOS de esos montos que YA ESTÁN REGISTRADOS a mano y sin unir (su asiento no lleva el enlace; C-F44: ni
       -- está unido a otro gasto por la tabla del enlace)
       ya as materialized (
         select m2.id as mov, m2.asiento_id, m2.monto, m2.fecha, m2.fecha_transaccion, m2.cuenta, k2.tipo
           from movimientos_banco m2
           join cuentas k2 on k2.codigo = m2.cuenta
           join asientos a2 on a2.id = m2.asiento_id
          where m2.estado = 'casado' and m2.casado_clase = 'clasificado'
            and not (a2.procedencia ? 'recibos_sin_foto')
            and not exists (select 1 from puente_en_banco u
                              join recibos ru on ru.id = u.recibo_id
                             where u.asiento_id = a2.id and u.suelto_el is null and u.origen <> 'no' and ru.estado is distinct from 'anulado')
            and m2.monto in (select c.monto from cargos c)),
       mira as materialized (
         select q.*, d1.no_compra, d1.compra, p1.en_libro, p1.tienda,
                fn_bandeja_nombra_cuadra(g1.pal, b1.pal, false) as nombra,
                -- otro recibo de ese monto que espera un dato en la lista de c3 y no es uno de estos gastos: de los días de este
                -- cargo, y no de una tarjeta de OTRA cuenta
                exists (select 1
                          from esperan e
                         where e.monto = q.monto
                           and e.fecha between (case when q.mov_ftx is not null then least(q.mov_ftx, q.mov_fecha) - 3 else q.mov_fecha - 7 end)
                                           and q.mov_fecha + 3
                           and not coalesce(e.tcta <> q.mov_cuenta, false)
                           and not exists (select 1 from pares p3 where p3.mov = q.mov and p3.id = e.id)) as otro_recibo,
                (select min(p4.mov_fecha) from pares p4 where p4.id = q.id and p4.mov <> q.mov) as otra_fecha,
                -- (23-dic) OTRO CARGO de ese gasto que YA ESTÁ REGISTRADO a mano y sin unir: del mismo monto, con el gasto dentro de SU
                -- ventana y de la cuenta que el gasto dice (la misma condición que une a un cargo pendiente con ese gasto, arriba).
                -- Puede ser la compra de verdad: este no entra solo. El día de ese otro cargo, y (C-F44) cuál es, con su asiento:
                -- la tarjeta ofrece unirlo a él. El par del que Edgar dijo «son dos compras» no cuenta
                y1.fecha as ya_fecha, y1.mov as ya_mov, y1.asiento_id as ya_asiento
           from suyos q
           left join nom_g g1 on g1.proveedor is not distinct from q.proveedor
           left join nom_b b1 on b1.desc_norm is not distinct from q.desc_norm
           left join del d1 on d1.mov = q.mov
           left join puerta p1 on p1.mov = q.mov
           left join lateral (
                select y.fecha, y.mov, y.asiento_id
                  from ya y
                 where y.monto = q.monto
                   and q.fecha between (case when y.fecha_transaccion is not null then least(y.fecha_transaccion, y.fecha) - 3 else y.fecha - 7 end)
                                   and y.fecha + 3
                   and case when q.dice_u4 then exists (select 1 from tarjetas t where t.ultimos4 = q.u4 and t.activa and t.cuenta = y.cuenta)
                            when q.metodo = 'credito' then y.tipo = 'pasivo'
                            when q.metodo in ('debito', 'zelle') then y.tipo = 'activo'
                            else true end
                   and not exists (select 1 from puente_en_banco n
                                    where n.origen = 'no' and n.suelto_el is null and n.recibo_id = q.id and n.movimiento_id = y.mov)
                 order by y.fecha, y.mov
                 limit 1) y1 on true),
       fin as materialized (
         select f.*,
                -- (24-dic) lo primero, lo que la puerta del banco no va a dejar: ya hay algo en el libro por este mismo monto
                case when f.en_libro is not null then 'recibo_en_libro'
                     when f.n_gastos > 1 then 'dos_gastos'
                     -- (C-F47) esa factura está anotada entera Y por partes, y nada ha entrado: se pregunta cuál vale
                     when exists (select 1 from fp where fp.entero = f.id) then 'partes'
                     when f.otro_recibo then 'otro_recibo'
                     when f.n_cargos > 1 then 'dos_cargos'
                     when f.ya_fecha is not null then 'ya_registrado'
                     -- (24-dic) y lo que la puerta va a preguntar: un recibo de esa tienda, con otro total, que espera su cargo
                     when f.tienda is not null then 'otro_recibo_tienda'
                     -- (24-dic) con el día de la compra, si el banco lo da: un gasto fechado más de un día después no es esa compra
                     when f.fecha > f.mov_fecha or f.fecha > f.compra + 1 then 'fecha_despues'
                     when f.no_compra is not null then 'no_es_compra'
                     -- (24-dic) LO ÚNICO QUE RESPALDA: que el banco nombre al proveedor que el gasto dice. Los últimos 4 de la tarjeta
                     -- filtran el par (arriba), pero ya no bastan: la misma tarjeta paga en todas las tiendas
                     when not coalesce(f.nombra, false) then 'sin_respaldo'
                     when not f.confirmada then 'regla_borrador'
                     when f.metodo = 'zelle' then 'zelle'
                     -- (el banco ofrece otra salida; lo de un prestamista ya es «no es una compra»)
                     when jsonb_array_length(case when jsonb_typeof(f.propuesta->'opciones') = 'array' then f.propuesta->'opciones'
                                                  else '[]'::jsonb end) > 0 then 'otras_opciones'
                     -- (23-dic, revisión) EL MES DEL CARGO YA ESTÁ CERRADO: su registro llevaría la fecha del primer día abierto (la
                     -- regla del documento tardío de c3, fn_puente_fecha). No entra solo: se pregunta, y la tarjeta dice con qué
                     -- fecha queda (entra_el, abajo)
                     when exists (select 1 from periodos pe
                                   where pe.tipo <> 'anio' and pe.estado is distinct from 'abierto'
                                     and f.mov_fecha between pe.desde and pe.hasta) then 'mes_cerrado'
                     when exists (select 1 from conciliaciones cc
                                   where cc.cuenta = f.mov_cuenta and cc.estado = 'confirmada' and cc.fecha_corte >= f.mov_fecha) then 'conciliada'
                     when f.fue_dup then 'fue_duplicado' end as por
           from mira f)
  select coalesce(jsonb_object_agg(z.mov::text, z.o), '{}'::jsonb),
         -- (todos los gastos que cuadran exacto con ALGÚN cargo pendiente: tienen su cargo, no «se parecen» a otro)
         (select coalesce(jsonb_agg(distinct p9.id), '[]'::jsonb) from pares p9)
    into v_car, v_tod
    from (select f.mov,
                 jsonb_strip_nulls(jsonb_build_object(
                   'movimiento', f.mov, 'fecha', f.mov_fecha, 'monto', f.monto, 'descripcion', f.descripcion, 'cuenta', f.mov_cuenta,
                   'unico', bool_and(f.por is null), 'por', (array_agg(f.por order by f.fecha, f.id))[1],
                   -- (24-dic) lo que hace falta para decirlo: qué es si no es una compra, el día de la compra, lo que ya está en el
                   -- libro por este monto, los recibos de esa tienda con otro total, y si otro recibo de este monto espera un dato
                   'no_compra', min(f.no_compra), 'compra', min(f.compra), 'en_libro', (array_agg(f.en_libro))[1],
                   'tienda', (array_agg(f.tienda))[1], 'espera_dato', case when bool_or(f.otro_recibo) then true end,
                   -- (23-dic, revisión) el mes del cargo ya está cerrado: el día con que entraría al libro (el primer día del
                   -- primer mes abierto posterior, como lo fecha la puerta del banco)
                   'entra_el', (select min(pa.desde) from periodos pa
                                 where pa.tipo = 'mes' and pa.estado = 'abierto' and pa.desde > f.mov_fecha
                                   and exists (select 1 from periodos pe
                                                where pe.tipo <> 'anio' and pe.estado is distinct from 'abierto'
                                                  and f.mov_fecha between pe.desde and pe.hasta))))
                 || jsonb_build_object('estrictos', jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                      'recibo', f.id, 'fecha', f.fecha, 'total', f.total, 'proyecto_id', f.proyecto_id, 'obra', f.obra, 'co', f.co,
                      'cuenta', f.cuenta, 'categoria', f.categoria, 'confirmada', f.confirmada, 'nota', f.nota, 'proveedor', f.proveedor,
                      'ultimos4', f.u4, 'metodo_pago', nullif(f.metodo, ''), 'por_tarjeta', f.por_tarjeta, 'nombra', f.nombra,
                      'cargos', f.n_cargos, 'otro_cargo', f.otra_fecha,
                      'partes', case when f.por = 'partes' then (select string_agg(fn_bandeja_usd(r6.total) || coalesce(' ' || p6.nombre, ''), ' + ' order by r6.id)
                                                                    from fp join recibos r6 on r6.id = fp.parte left join proyectos p6 on p6.id = btrim(r6.proyecto_id)
                                                                   where fp.entero = f.id) end,
                      -- (23-dic, C-F44) el otro cargo, YA REGISTRADO, con el que también cuadra: cuál es, su día y si su registro dice
                      -- lo mismo que el gasto (lo dice c3). Antes era solo su día
                      'otro_registrado', case when f.ya_mov is not null
                                              then jsonb_build_object('movimiento', f.ya_mov, 'fecha', f.ya_fecha)
                                                   || (coalesce(fn_puentes_en_banco_igual(f.id, f.ya_asiento), '{}'::jsonb) - 'linea' - 'cuenta_gasto')
                                              end)) order by f.fecha, f.id)) as o
            from fin f
           group by f.mov, f.mov_fecha, f.monto, f.descripcion, f.mov_cuenta) z;
  -- 2. LOS GASTOS SIN FOTO (O ANULADOS) DE ESOS DÍAS QUE NO TIENEN CARGO: lo que puede «parecerse» a uno (cerca). De cada uno, lo que
  --    no depende del cargo, ya hecho: sus datos, la cuenta de la tarjeta que dice (tcta), si su categoría tiene cuenta y las
  --    palabras de su proveedor (pal)
  select coalesce(jsonb_agg(jsonb_build_object(
                    'id', x.id, 'estado', x.estado, 'total', x.total, 'fecha', x.fecha, 'proyecto_id', x.proyecto_id, 'obra', x.obra,
                    'nota', x.nota, 'proveedor', x.proveedor, 'metodo', x.metodo, 'u4raw', x.u4raw, 'cat', x.cat, 'tcta', x.tcta,
                    'con_cuenta', x.con_cuenta, 'pal', array_to_string(fn_bandeja_nombra_palabras(x.proveedor, true), ' '))
                  order by x.id), '[]'::jsonb)
    into v_cer
    from (select r.id, r.estado, round(r.total, 2) as total, coalesce(r.fecha, fn_fecha_miami(r.creado)) as fecha,
                 nullif(btrim(r.proyecto_id), '') as proyecto_id, p.nombre as obra,
                 nullif(btrim(regexp_replace(coalesce(r.notas, ''), '\s+', ' ', 'g')), '') as nota,
                 nullif(btrim(r.proveedor), '') as proveedor, lower(btrim(coalesce(r.metodo_pago, ''))) as metodo,
                 nullif(btrim(r.ultimos4), '') as u4raw, nullif(btrim(r.categoria), '') as cat,
                 (select t.cuenta from tarjetas t
                   where t.ultimos4 = nullif(right(regexp_replace(coalesce(r.ultimos4, ''), '[^0-9]', '', 'g'), 4), '') and t.activa) as tcta,
                 exists (select 1 from mapeo_categoria_recibo mc join cuentas kc on kc.codigo = mc.cuenta
                          where mc.categoria = lower(btrim(regexp_replace(coalesce(r.categoria, ''), '[[:space:]]+', ' ', 'g')))
                            and kc.activa and kc.imputable
                            and (kc.tipo in ('costo', 'gasto', 'otro_gasto') or (kc.tipo = 'activo' and kc.codigo ~ '^1[3-6]'))) as con_cuenta,
                 (round(r.total, 2) > 0 and not (v_tod @> to_jsonb(r.id))
                  and not exists (select 1 from asientos a
                                   where a.procedencia ? 'recibos_sin_foto'
                                     and (a.procedencia->'recibos_sin_foto') @> jsonb_build_array(jsonb_build_object('recibo', r.id))
                                     and a.origen_tabla = 'movimientos_banco' and a.camino not in ('reverso', 'reverso_automatico')
                                     and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso'))
                  -- (23-dic, C-F44) ni el que ya está unido a un cargo registrado
                  and not exists (select 1 from puente_en_banco u
                                    join asientos a on a.id = u.asiento_id
                                   where u.recibo_id = r.id and u.suelto_el is null and u.origen <> 'no'
                                     and a.camino not in ('reverso', 'reverso_automatico')
                                     and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso'))) as vale
            from recibos r
            left join proyectos p on p.id = btrim(r.proyecto_id) and lower(btrim(r.proyecto_id)) not in ('sin_asignar', 'sin asignar')
           where r.estado in ('sin_foto', 'anulado') and nullif(btrim(r.ruta), '') is null
             and r.total is not null and r.contabilizado_en is null
             and coalesce(r.fecha, fn_fecha_miami(r.creado)) between v_desde and v_hasta) x
   where x.vale;
  return jsonb_build_object('cargos', v_car, 'cerca', v_cer, 'sumas', v_sum, 'facturas', v_fac, 'distintas', v_dis);
end $$;
$mx_e59$;
  execute $mx_e59$
revoke execute on function public.fn_bandeja_sin_foto_lote(uuid) from public, anon, service_role;
$mx_e59$;
  execute $mx_e59$
grant  execute on function public.fn_bandeja_sin_foto_lote(uuid) to authenticated;
$mx_e59$;
  execute $mx_e59$
comment on function public.fn_bandeja_sin_foto_lote(uuid) is 'c17: (C-F43, 23-dic) la regla del gasto de Operaciones sin foto, calculada UNA vez para todos los cargos pendientes (o para uno, con los gastos de sus días): {cargos: {id del cargo: sus gastos que cuadran, unico, por}, cerca: [los gastos sin foto sin cargo, con lo que hace falta para decir si se parecen a uno]}. La pide fn_bandeja_leer una vez por llamada, y fn_bandeja_sin_foto para un cargo; lo de cada cargo lo saca fn_bandeja_sin_foto_de. Solo lee. (C-F47) Y sumas: los cargos que son la suma de varios gastos (fn_bandeja_suma), que nunca entran solos; y facturas: las anotadas enteras y además por partes (fn_puentes_factura_partes).';
$mx_e59$;

  v_paso := 'fn_bandeja_sin_foto_de(uuid[],jsonb)';
  execute $mx_e59$
create or replace function public.fn_bandeja_sin_foto_de(p_movimientos uuid[], p_lote jsonb) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  c_vacio constant jsonb := jsonb_build_object('estrictos', '[]'::jsonb, 'unico', false);
  v_cer   jsonb := '{}'::jsonb;
  v       jsonb;
begin
  perform fn_bandeja_exigir_dueno();
  if p_movimientos is null or p_lote is null
     or (coalesce(p_lote->'cargos', '{}'::jsonb) = '{}'::jsonb and jsonb_array_length(coalesce(p_lote->'cerca', '[]'::jsonb)) = 0
         and coalesce(p_lote->'sumas', '{}'::jsonb) = '{}'::jsonb and coalesce(p_lote->'distintas', '{}'::jsonb) = '{}'::jsonb) then
    return '{}'::jsonb;   -- (ningún gasto sin foto: nada de nadie)
  end if;
  if jsonb_array_length(coalesce(p_lote->'cerca', '[]'::jsonb)) > 0 then
    with cer as materialized (
           select t.*
             from jsonb_to_recordset(p_lote->'cerca')
                    as t(id bigint, estado text, total numeric, fecha date, proyecto_id text, obra text, nota text, proveedor text,
                         metodo text, u4raw text, cat text, tcta text, con_cuenta boolean, pal text)),
         car as materialized (
           select mb.id, mb.monto, mb.fecha, mb.cuenta, mb.desc_norm, k.tipo,
                  case when mb.fecha_transaccion is not null then least(mb.fecha_transaccion, mb.fecha) - 3 else mb.fecha - 7 end as desde,
                  -- (2-ene-2027, C-F59) ¿no puede ser una compra con tarjeta? (un Zelle, un ACH o un cheque de la cuenta del banco)
                  fn_bandeja_no_tarjeta(case when k.tipo = 'activo' and left(k.codigo, 2) = '10' then 'banco' else 'tarjeta' end,
                                        mb.tipo_banco, mb.cheque, mb.desc_norm) as nt
             from movimientos_banco mb
             left join cuentas k on k.codigo = mb.cuenta
            where mb.id = any (p_movimientos) and mb.estado = 'pendiente' and mb.monto < 0
              and not (mb.posible_duplicado_de is not null and mb.duplicado is null)
              and mb.propuesta->>'motivo' in ('ticket_en_bandeja', 'sin_ticket')),
         par as materialized (
           select q.*,
                  -- (hace falta el nombre que escribe el banco: otro total —a 12 % o menos— que no es de la tarjeta de esta cuenta, o un
                  -- gasto mayor; nunca lo pagado en efectivo o a la cuenta del proveedor, ni lo de la tarjeta de otra cuenta)
                  -- (2-ene-2027, C-F59: y el de la tarjeta de esta cuenta, si el cargo no puede ser de tarjeta —un Zelle, un ACH, un
                  -- cheque—: por el total solo no se parecen; si el banco nombra a ese comercio, sí)
                  (q.estado <> 'anulado' and -q.total <> q.monto
                   and not (q.metodo in ('efectivo', 'cuenta_proveedor') or (q.u4raw is not null and not q.por_tarjeta))
                   and not (q.casi and q.por_tarjeta and not q.nt) and (q.casi or q.total > abs(q.monto)) and q.pal <> '') as pide_nombre
             from (select c.id as mov, c.monto, c.desc_norm, c.tipo, c.nt, x.*,
                          (x.u4raw is not null and coalesce(x.tcta = c.cuenta, false)) as por_tarjeta,
                          abs(x.total + c.monto) <= 0.12 * greatest(x.total, abs(c.monto)) as casi
                     from car c
                     join cer x on x.fecha between c.desde and c.fecha + 3) q),
         -- (solo para avisar «se parece a…»: basta con que un nombre empiece por el otro. Cada nombre que escribe el banco, una vez, con
         -- los nombres de los gastos que le tocan, también una vez cada uno: con la Bandeja llena son miles de pares y los nombres se
         -- repiten. Y lo barato primero: si ninguno empieza por el otro, no)
         casa as materialized (
           select d.desc_norm, g.pal
             from (select q.desc_norm, array_agg(q.pal) as pals
                     from (select distinct p.desc_norm, p.pal from par p where p.pide_nombre) q
                    group by q.desc_norm) d
             cross join lateral (select fn_bandeja_nombra_palabras(d.desc_norm, false) as pal offset 0) w
             cross join lateral (select ltrim(array_to_string(array(select t.x from unnest(w.pal) with ordinality t(x, i)
                                                                     where left(t.x, 1) not in ('~', '+') order by t.i), ' '), '=') || ' ' as nom offset 0) b
             cross join lateral (select u.pal, ltrim(u.pal, '=') || ' ' as nom from unnest(d.pals) u(pal) offset 0) g
            where split_part(g.nom, ' ', 1) = split_part(b.nom, ' ', 1) and (starts_with(b.nom, g.nom) or starts_with(g.nom, b.nom))
              and fn_bandeja_nombra_cuadra(string_to_array(g.pal, ' '), w.pal, true)),
         cal as (
           select p.*,
                  case
                    when p.estado = 'anulado' then case when -p.total = p.monto then 'anulado' end
                    when -p.total = p.monto then
                      case when p.metodo in ('efectivo', 'cuenta_proveedor') then 'forma'
                           when p.u4raw is not null and not p.por_tarjeta then 'tarjeta'
                           when p.u4raw is null
                                and ((p.metodo = 'credito' and p.tipo is distinct from 'pasivo')
                                     or (p.metodo in ('debito', 'zelle') and p.tipo is distinct from 'activo')) then 'forma'
                           when p.obra is null then 'sin_obra'
                           when not p.con_cuenta then 'sin_cuenta' end
                    when p.metodo in ('efectivo', 'cuenta_proveedor') or (p.u4raw is not null and not p.por_tarjeta) then null
                    -- (otro total de la tarjeta de esta cuenta o del mismo comercio; o un gasto mayor del mismo comercio)
                    -- (C-F59: el de la tarjeta, no si el cargo es un Zelle, un ACH o un cheque del banco: ese pide el nombre, y basta con
                    -- lo que le basta a la puerta del banco, una palabra del comercio en lo que escribe el banco)
                    when p.casi and p.por_tarjeta and (not p.nt or fn_bandeja_misma_tienda(p.proveedor, p.desc_norm)) then 'otro_total'
                    when p.pide_nombre and (p.desc_norm, p.pal) in (select n.desc_norm, n.pal from casa n)
                         then case when p.casi then 'otro_total' else 'parte' end
                  end as por
             from par p),
         ord as (
           select c.mov, c.id, c.fecha, w.pri,
                  row_number() over (partition by c.mov order by w.pri, c.fecha, c.id) as rn,
                  jsonb_strip_nulls(jsonb_build_object('recibo', c.id, 'por', c.por, 'fecha', c.fecha, 'total', c.total, 'obra', c.obra,
                                                       'proyecto_id', c.proyecto_id, 'nota', c.nota, 'proveedor', c.proveedor,
                                                       'ultimos4', c.u4raw, 'metodo_pago', nullif(c.metodo, ''), 'categoria', c.cat)) as o
             from cal c
             cross join lateral (select case c.por when 'otro_total' then 1 when 'tarjeta' then 2 when 'sin_obra' then 3 when 'sin_cuenta' then 4
                                                   when 'forma' then 5 when 'anulado' then 6 else 7 end as pri) w
            where c.por is not null)
    select coalesce(jsonb_object_agg(z.mov::text, z.a), '{}'::jsonb) into v_cer
      from (select o.mov, jsonb_agg(o.o order by o.pri, o.fecha, o.id) as a
              from ord o
             where o.rn <= 4
             group by o.mov) z;
  end if;
  select coalesce(jsonb_object_agg(k.id, coalesce(p_lote->'cargos'->k.id, c_vacio) || jsonb_build_object('cerca', coalesce(v_cer->k.id, '[]'::jsonb))
                                         || case when p_lote->'sumas' ? k.id then jsonb_strip_nulls(jsonb_build_object('sumas', p_lote->'sumas'->k.id->'de', 'sumas_clase', p_lote->'sumas'->k.id->'clase', 'entra_el', p_lote->'sumas'->k.id->'entra_el', 'sumas_tienda', p_lote->'sumas'->k.id->'tienda')) else '{}'::jsonb end
                                         || case when p_lote->'distintas' ? k.id then jsonb_build_object('distintas', p_lote->'distintas'->k.id) else '{}'::jsonb end),
                  '{}'::jsonb)
    into v
    from (select u.id::text as id from unnest(p_movimientos) u(id) where p_lote->'cargos' ? u.id::text or p_lote->'sumas' ? u.id::text or p_lote->'distintas' ? u.id::text
          union
          select jsonb_object_keys(v_cer)) k;
  return v;
end $$;
$mx_e59$;
  execute $mx_e59$
revoke execute on function public.fn_bandeja_sin_foto_de(uuid[], jsonb) from public, anon, service_role;
$mx_e59$;
  execute $mx_e59$
grant  execute on function public.fn_bandeja_sin_foto_de(uuid[], jsonb) to authenticated;
$mx_e59$;
  execute $mx_e59$
comment on function public.fn_bandeja_sin_foto_de(uuid[], jsonb) is 'c17: (C-F43, 23-dic) lo de UNOS cargos dentro de un lote de la regla (fn_bandeja_sin_foto_lote): {id del cargo: {estrictos, unico, por, cerca (lo que se le parece y no se une, con su razón)}}, solo de los que tienen algo. No lee los gastos otra vez: es lo que la tarjeta enseña; lo que se registra lo mira la validación en el momento. (C-F47) Con sumas, sumas_clase y entra_el si varios gastos suman ese cargo. (C-F59) El gasto pagado con la tarjeta de esa cuenta que solo se parece en el total no se dice de un Zelle, un ACH o un cheque del banco (fn_bandeja_no_tarjeta); si el banco nombra a su comercio, sí.';
$mx_e59$;

-- ---------------------------------------------------------------------
-- 4 · LAS DOS MARCAS, lo último que se pone: la base solo dice que tiene
--     este arreglo cuando todo lo de arriba entró. (La de los puentes no
--     cambia: este arreglo no los toca.)
-- ---------------------------------------------------------------------
  v_paso := 'fn_banco_version()';
  execute $mx_e59$
create or replace function public.fn_banco_version()
returns bigint
language sql
immutable
set search_path = public, pg_temp
as $$ select 2027010201::bigint $$;
$mx_e59$;
  execute $mx_e59$
revoke execute on function public.fn_banco_version() from public, anon, authenticated, service_role;
$mx_e59$;
  execute $mx_e59$
comment on function public.fn_banco_version()                       is 'c6: la marca de esta versión del banco (AAAAMMDDNN).';
$mx_e59$;

  v_paso := 'fn_bandeja_version()';
  execute $mx_e59$
create or replace function public.fn_bandeja_version() returns bigint
language sql immutable
set search_path = public, pg_temp
as $$ select 2027010201::bigint $$;
$mx_e59$;
  execute $mx_e59$
revoke execute on function public.fn_bandeja_version() from public, anon, service_role;
$mx_e59$;
  execute $mx_e59$
grant  execute on function public.fn_bandeja_version() to authenticated;
$mx_e59$;
  execute $mx_e59$
comment on function public.fn_bandeja_version() is 'c17: la marca de la versión pegada de c17-bandeja.sql.';
$mx_e59$;

-- ---------------------------------------------------------------------
-- 5 · LAS HUELLAS del banco y del libro se sellan otra vez (solo si
--     cambiaron: la segunda vez no hace nada).
-- ---------------------------------------------------------------------
  v_paso := 'el sello de las huellas del banco y del libro'; v_quien := 'la app abierta en algún aparato';
declare
  v_sello boolean := false;
begin
  if exists (select 1
               from public.fn_banco_huellas() h
               full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    perform public.fn_banco_huellas_sellar();
    v_sello := true;
  end if;
  if exists (select 1
               from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
               full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
                      on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    perform public.fn_libro_huellas_sellar('c6-banco.sql y c17-bandeja.sql (arreglo del 2-ene-2027)');
    v_sello := true;
  end if;
  perform set_config('mx_e59.sello', case when v_sello then 'si' else 'no' end, true);
end;

-- ---------------------------------------------------------------------
-- 6 · LO QUE SE COMPRUEBA EN LA BASE. Si algo no sale como se espera, se
--     para con un error y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
  v_paso := 'la comprobación del final';
declare
  v_filas text[] := '{}';
  v_per   text;
  v_tot   bigint;                  -- (los pendientes que esperan con «otro total»)
  v_ids   uuid[];                  -- (de ellos, los que no pueden ser de tarjeta: un Zelle, un ACH o un cheque de una cuenta del banco)
  v_cand  int;
  v_vis   int := 0;                -- (cuántos de esos dio tiempo a mirar otra vez)
  v_dej   int := 0;                -- (y cuántos dejan de esperar con «otro total»)
  v_no    text;                    -- (si no se pudieron contar, por qué)
  v_id    uuid;
  v_t0    timestamptz;
  v_unid  int;
  v_sig   int;
  v_rojo  text;
begin
  if public.fn_puente_version() is distinct from 2026122401 or public.fn_banco_version() is distinct from 2027010201
     or public.fn_bandeja_version() is distinct from 2027010201 then
    raise exception using errcode = 'MX000',
      message = c_no || format('las marcas no quedaron como deja este arreglo. Avisa (para quien lo revise: quedaron en %s, %s y %s).',
                               public.fn_puente_version(), public.fn_banco_version(), public.fn_bandeja_version());
  end if;
  v_filas := v_filas || case when v_ya then 'ok: ya tenía este arreglo (el banco y la Bandeja del 2 de enero): no se cambió nada'
                             else 'ok: PUESTO: el banco y la Bandeja ya son los del 2 de enero, los dos a la vez' end;
  -- las funciones son las de las capas de hoy, letra por letra, con sus permisos y su configuración
  select string_agg(e.f, ', ' order by e.n) into v_x
    from (select c_esperado[i][1] as f, c_esperado[i][3] as h, c_esperado[i][5] as acl, c_esperado[i][6] as cfg, i as n from generate_subscripts(c_esperado, 1) i) e
    left join pg_proc p on p.oid = to_regprocedure('public.' || e.f)
   where p.oid is null or md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) <> e.h
      or (p.prosecdef::int)::text || (has_function_privilege('anon', p.oid, 'execute')::int)::text
         || (has_function_privilege('authenticated', p.oid, 'execute')::int)::text
         || (has_function_privilege('service_role', p.oid, 'execute')::int)::text <> e.acl
      or p.provolatile::text || coalesce('|' || array_to_string(p.proconfig, '|'), '') <> e.cfg;
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = c_no || format('después de pegarlo, alguna función no es la de las capas de hoy, o no tiene sus permisos o su configuración. Pega el archivo entero, sin cortarlo, y ejecútalo de una vez; si vuelve a salir, avisa (para quien lo revise: %s).', left(v_x, 900));
  end if;
  -- (y sus comentarios: lo único que un texto con un trozo de menos podía dejar distinto sin que nada de lo de arriba lo viera)
  select string_agg(e.f, ', ' order by e.n) into v_x
    from (select c_com[i][1] as f, c_com[i][2] as h, i as n from generate_subscripts(c_com, 1) i) e
   where md5(regexp_replace(btrim(coalesce(obj_description(to_regprocedure('public.' || e.f), 'pg_proc'), '')), '\s+', ' ', 'g')) is distinct from e.h;
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = c_no || format('después de pegarlo, el comentario de alguna función no es el de las capas de hoy: al texto le falta un trozo. Pega el archivo entero, sin cortarlo, y ejecútalo de una vez; si vuelve a salir, avisa (para quien lo revise: %s).', left(v_x, 900));
  end if;
  if v_secdef is distinct from (select count(*) from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef)
     or exists (select 1 from pg_proc p
                 where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%'
                   and (p.prosecdef or has_function_privilege('anon', p.oid, 'execute'))) then
    raise exception using errcode = 'MX000',
      message = c_no || 'después de pegarlo hay más funciones con permisos de dueño de la base que antes, o alguna de la Bandeja para quien no tiene sesión, y este arreglo no trae ninguna. Avisa.';
  end if;
  -- (lo que la capa de la Bandeja mira al pegarse entera: lo que tiene debajo, y que todo lo suyo lleva su nombre)
  v_x := public.fn_bandeja_precondiciones();
  if v_x is not null then
    raise exception using errcode = 'MX000', message = c_no || format('la Bandeja de hoy no da por bueno lo que tiene debajo. Avisa (lo que dice: %s).', left(v_x, 600));
  end if;
  -- (la regla nueva, dos veces escrita: la del banco y su copia de la Bandeja tienen que ser la misma, letra por letra)
  if (select p.prosrc from pg_proc p where p.oid = to_regprocedure('public.fn_banco_no_tarjeta(text,text,text,text)'))
     is distinct from (select p.prosrc from pg_proc p where p.oid = to_regprocedure('public.fn_bandeja_no_tarjeta(text,text,text,text)')) then
    raise exception using errcode = 'MX000', message = c_no || 'la regla nueva no quedó igual en el banco y en la Bandeja. Avisa (para quien lo revise: fn_banco_no_tarjeta y fn_bandeja_no_tarjeta).';
  end if;
  v_filas := v_filas || format('ok: las %s funciones de este arreglo son las de las capas de hoy, con sus permisos y su configuración: ninguna nueva con permisos de dueño de la base, y ninguna para quien no tiene sesión', array_length(c_esperado, 1));
  -- las huellas, selladas; las protecciones, en verde
  if exists (select 1 from public.fn_banco_huellas() h full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5)
     or exists (select 1
                  from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla', 'candado')) h
                  full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla', 'candado')) a
                         on a.tipo = h.tipo and a.objeto = h.objeto
                 where a.md5 is distinct from h.md5) then
    raise exception using errcode = 'MX000', message = c_no || 'las huellas del banco o del libro no quedaron selladas. Avisa.';
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de este arreglo las protecciones del banco no quedan en verde. Avisa (lo que dicen: %s).', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  select bool_and(c.ok) filter (where c.control = 'triggers'), max(c.detalle::text) filter (where c.control = 'triggers'),
         coalesce(max((select coalesce(regexp_replace(string_agg(f.t, '; ' order by f.t), '\s+', ' ', 'g'), 'no dice qué')
                         from jsonb_array_elements_text(c.detalle->'fallan') f(t))) filter (where c.control = 'permisos' and c.ok is distinct from true), '')
    into v_ok, v_det, v_per
    from public.fn_verificar_cadena() c;
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de este arreglo las protecciones del libro no quedan en verde. Avisa (lo que dicen: %s).', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  -- (los permisos del libro, como estaban: si ya no estaban en verde, se dice; no es de este arreglo)
  if v_per is distinct from v_permisos then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de este arreglo los permisos del libro no quedan como estaban. Avisa (para quien lo revise, el control «permisos»: antes, «%s»; ahora, «%s»).',
                               left(v_permisos, 600), left(v_per, 600));
  end if;
  v_filas := v_filas || (case when current_setting('mx_e59.sello', true) = 'si'
                              then 'ok: las huellas del banco y del libro, selladas otra vez; las protecciones del banco y las del libro, en verde'
                              else 'ok: las huellas del banco y del libro ya estaban selladas con esto; las protecciones del banco y las del libro, en verde' end
                         || case when v_per = '' then ''
                                 else format('. OJO: el control «permisos» del libro ya estaba en rojo ANTES de pegar, y sigue igual (no lo hizo este arreglo). Avisa (para quien lo revise: %s)', left(v_per, 400)) end);
  -- los controles de los puentes y los cuadres de la Bandeja: ninguno que estuviera en verde pasa a rojo (alguno puede pasar a verde:
  -- lo que este arreglo deja de señalar)
  select coalesce(string_agg(k.control, ', ' order by k.control) filter (where not (k.control = any (v_puentes))), ''),
         coalesce(string_agg(k.control, ', ' order by k.control), '')
    into v_rojo, v_x
    from public.fn_puentes_verificar() k where k.ok is distinct from true;
  if v_rojo <> '' then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de este arreglo algún control de los puentes deja de estar en verde. Avisa (para quien lo revise: %s).', left(v_rojo, 600));
  end if;
  select coalesce(string_agg(k.orden::text, ', ' order by k.orden) filter (where not (k.orden = any (v_cuadres))), ''),
         coalesce(string_agg(k.orden::text, ', ' order by k.orden), '')
    into v_rojo, v_y
    from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok;
  if v_rojo <> '' then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de este arreglo algún cuadre de la Bandeja pasa a rojo. Avisa (para quien lo revise: el cuadre %s; antes, en rojo: «%s»).',
                               left(v_rojo, 300), array_to_string(v_cuadres, ', '));
  end if;
  v_filas := v_filas || format('ok: los controles de los puentes y los cuadres de la Bandeja: ninguno pasa a rojo (%s)',
                               case when v_x = '' and v_y = '' then 'todos en verde'
                                    else concat_ws('; ', case when v_x <> '' then 'de los puentes ya no estaba en verde: ' || v_x end,
                                                   case when v_y <> '' then 'de la Bandeja ya estaba en rojo el cuadre ' || v_y end) end);
  -- HOY, CONTADO CON LA REGLA NUEVA Y SIN REGISTRAR NADA: los pendientes que esperan con «otro total» y, de ellos, los que no pueden
  -- ser de tarjeta se miran otra vez con el motor de hoy DENTRO DE UN BLOQUE QUE SE DESHACE (el error MXE59 de abajo lo deshace
  -- siempre): solo queda la cuenta. Como mucho tres segundos; lo que no dé tiempo a mirar se dice.
  select count(*) into v_tot from public.movimientos_banco m where m.estado = 'pendiente' and m.estado_motivo = 'otro_total';
  select array_agg(m.id order by m.fecha, m.id) into v_ids
    from public.movimientos_banco m
   where m.estado = 'pendiente' and m.estado_motivo = 'otro_total'
     and public.fn_banco_no_tarjeta(public.fn_banco_tipo_cuenta(m.cuenta), m.tipo_banco, m.cheque, m.desc_norm);
  v_cand := coalesce(cardinality(v_ids), 0);
  if v_cand > 0 then
    v_paso := 'contar los movimientos que dejan de esperar con «otro total»'; v_quien := 'la app abierta en algún aparato estaba casando el banco';
    v_t0 := clock_timestamp();
    begin
      foreach v_id in array v_ids loop
        exit when clock_timestamp() - v_t0 > interval '3 seconds';
        perform public.fn_banco_casar_interno(null, null, v_id, true);
        v_vis := v_vis + 1;
      end loop;
      select count(*) into v_dej
        from public.movimientos_banco m
       where m.id = any (v_ids[1:v_vis]) and not (m.estado = 'pendiente' and m.estado_motivo is not distinct from 'otro_total');
      raise exception using errcode = 'MXE59', message = 'se deshace: era solo para contar';
    exception
      when sqlstate 'MXE59' then null;
      when lock_not_available or deadlock_detected then raise;
      when others then
        v_no := format('error %s: %s', sqlstate, left(sqlerrm, 300)); v_dej := 0;
    end;
    v_paso := 'la comprobación del final'; v_quien := 'la app abierta en algún aparato';
  end if;
  -- y los ya registrados que el banco señalaba con «llegó su recibo»: los que dejan de señalarse (ya estaban unidos a su gasto)
  select count(*) filter (where not (x.id = any (coalesce((select array_agg(distinct t.movimiento_id) from public.fn_banco_tickets_llegados(null, null, false) t), '{}')))),
         (select count(distinct t.movimiento_id) from public.fn_banco_tickets_llegados(null, null, false) t)
    into v_unid, v_sig
    from unnest(v_lleg) x(id);
  -- nada de lo guardado cambió (tampoco por la cuenta de arriba, que se deshizo)
  execute c_foto into v_x;
  if v_x is distinct from v_foto then
    raise exception using errcode = 'MX000', message = c_no || 'algo de lo guardado cambió mientras se pegaba (alguien usó la app, o corrió una tarea de la base). Espera un minuto y vuelve a pegarlo, con la app cerrada.';
  end if;
  v_filas := v_filas || text 'ok: este archivo no registró, unió ni deshizo nada: los movimientos del banco, los asientos, los recibos, lo que esperan los puentes y lo registrado y lo recordado en la Bandeja están como estaban';
  v_filas := v_filas || (case
    when v_tot = 0 then 'ok: HOY ningún movimiento del banco espera frenado con «otro total»: por esto no hay nada que mirar otra vez'
    else format('ok: HOY %s frenado%s con «otro total» (un recibo que se le parece)', case v_tot when 1 then '1 movimiento del banco espera' else v_tot || ' movimientos del banco esperan' end,
                case v_tot when 1 then '' else 's' end)
         || case when v_cand = 0 then '; ninguno es un Zelle, un ACH o un cheque de una cuenta del banco: en eso no cambia nada'
                 when v_no is not null then format('; %s un Zelle, un ACH o un cheque de una cuenta del banco, pero aquí no se pudo contar cuántos dejan de esperar: lo dirá «Casar otra vez». Avisa (para quien lo revise: %s)',
                                                   case v_cand when 1 then '1 es' else v_cand || ' son' end, v_no)
                 else format('; %s un Zelle, un ACH o un cheque de una cuenta del banco, y de %s %s por eso en cuanto toques «Casar otra vez»',
                             case v_cand when 1 then '1 es' else v_cand || ' son' end,
                             case when v_cand = 1 then 'él' when v_vis < v_cand then format('los %s que dio tiempo a mirar aquí', v_vis) else 'ellos' end,
                             case v_dej when 0 then 'ninguno deja de esperar' when 1 then '1 DEJA DE ESPERAR' else v_dej || ' DEJAN DE ESPERAR' end)
                      || case when v_vis - v_dej > 0 then format(' (%s: su recibo no se pagó con tarjeta, o el banco nombra a ese comercio)',
                                                                 case v_vis - v_dej when 1 then '1 sigue frenado' else (v_vis - v_dej) || ' siguen frenados' end) else '' end end end);
  v_filas := v_filas || (case
    when v_unid = 0 then 'ok: HOY ningún movimiento ya registrado y unido a su gasto está señalado con «llegó su recibo» por otro recibo del mismo comercio: en eso no cambia nada'
    else format('ok: HOY %s de señalarse con «llegó su recibo» por otro recibo del mismo comercio (se ve al tocar «Casar otra vez»)',
                case v_unid when 1 then '1 movimiento ya registrado y unido a su gasto deja' else v_unid || ' movimientos ya registrados y unidos a su gasto dejan' end) end
    || case v_sig when 0 then '' when 1 then '; 1 sigue señalado, como antes' else format('; %s siguen señalados, como antes', v_sig) end);
  v_filas := v_filas || text 'ok: FALTA, en esta misma sentada (si no lo hiciste ya después de pegar esto): en la app, en la Bandeja del banco, tocar «Casar otra vez», arriba, para que los movimientos que esperaban frenados se miren otra vez con la regla nueva. No hace falta actualizar la app';
  perform set_config('mx_e59.filas', array_to_string(v_filas, chr(10)), true);
end;

-- ---------------------------------------------------------------------
-- LO QUE FALLE EN EL BLOQUE SE DICE EN LLANO, y no queda nada hecho (el
-- bloque entero es una sola orden: o entra todo, o nada).
-- ---------------------------------------------------------------------
exception
  -- (la app usando la base, o la base lenta)
  when lock_not_available or deadlock_detected then
    raise exception using errcode = 'MX000',
      message = c_no || 'la base estaba ocupada (' || v_quien || '). Cierra la app, espera un minuto y vuelve a pegarlo.';
  when query_canceled then
    raise exception using errcode = 'MX000',
      message = c_no || 'la base tardó más de lo que el editor espera (estaba ocupada), o se canceló. Espera un minuto y vuelve a pegarlo, mejor con la app cerrada; si vuelve a salir, avisa.';
  when others or assert_failure then
    -- (lo que este bloque ya dijo en llano pasa tal cual)
    if sqlstate = 'MX000' and left(sqlerrm, length(c_no)) = c_no then
      raise;
    end if;
    -- (dos pegados a la vez cambiando lo mismo: la base no espera, corta al segundo)
    if sqlstate = 'XX000' and sqlerrm like 'tuple concurrently %' then
      raise exception using errcode = 'MX000',
        message = c_no || 'la base estaba ocupada (algo más la estaba cambiando en ese mismo momento: otro pegado a la vez). Espera un minuto y vuelve a pegarlo; si vuelve a salir, avisa.';
    end if;
    raise exception using errcode = 'MX000',
      message = c_no || format('falló algo que este arreglo no esperaba. No lo pegues otra vez: avisa (para quien lo revise: en el paso «%s», error %s: %s).',
                               v_paso, sqlstate, left(sqlerrm, 600));
end $mx_e59_todo$; (select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado from (select 1) x left join lateral unnest(string_to_array(nullif(current_setting('mx_e59.filas', true), ''), chr(10))) with ordinality as t(fila, n) on true order by t.n);
