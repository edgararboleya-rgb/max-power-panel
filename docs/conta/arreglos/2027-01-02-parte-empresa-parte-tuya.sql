-- =====================================================================
-- Arreglo del 2-ene-2027: UN CARGO QUE ES PARTE DE LA EMPRESA Y PARTE TUYA
-- (C-F64). Pone al día la Bandeja, y nada más. Va DESPUÉS del arreglo del
-- 24-dic («un cargo que es la suma de varios gastos»): sin él no entra, y lo
-- dice. Se pega ENTERO en el SQL Editor y se ejecuta (Run) de una vez.
-- Pegarlo otra vez no cambia nada: dice «ya tenía».
--
-- ES UNA SOLA ORDEN: un bloque que lo hace todo (mirar antes, poner lo
-- nuevo, la marca y comprobarlo), y detrás solo la consulta que enseña las
-- filas. O entra todo, o nada. Si al editor le llega el texto cortado no
-- queda nada puesto: lo normal es que salga un error de sintaxis, en inglés.
-- SI SALE «Success» SIN FILAS, PEGA OTRA VEZ EL ARCHIVO ENTERO: él te dice
-- si ya estaba puesto.
--
-- LO QUE HAY QUE VER: 7 filas, todas empezando por «ok:». Si sale otra cosa:
-- un error en español dice él mismo qué hacer; con un «Success» sin filas se
-- pega otra vez, entero; una fila que empieza por «NO:» o un error en inglés
-- es parar y avisar (salvo el de «canceling statement», más abajo).
--
-- QUÉ TRAE
--   1. UN CARGO QUE ES DE LOS DOS. La cuota de algo que usas para la empresa
--      y para ti se registra de una vez, repartida: una parte va al gasto de
--      la empresa y la tuya sale como retiro tuyo. Basta con decir un número
--      (el porcentaje de la empresa, o cuánto dinero es tuyo); la app calcula
--      el resto y las dos partes suman el cargo.
--   2. DESDE TU FRASE. Si escribes que es «parte de la empresa y parte mía»,
--      la tarjeta queda lista así. Si no dices el número, te lo pide ahí, con
--      el de la última vez ya puesto si lo hubo. Si escribes un número y no
--      queda claro de quién es, te lo pide vacío: no adivina.
--   3. CADA MES. Si lo dejas recordado, el siguiente cargo sale ya repartido
--      igual, y entra con tu «Así es». NUNCA ENTRA SOLO. Si ese comercio ya
--      tenía otra cosa recordada, lo dice antes de cambiarla.
--   4. LO QUE TE CONTESTA LA IA se lee entero: antes se cortaba a media
--      palabra.
--
-- NO REGISTRA NADA Y NO DESHACE NADA: no toca ningún movimiento, asiento,
-- recibo ni registro, ni lo que la Bandeja ya recuerda. Cambia funciones de la
-- Bandeja, pone unas nuevas, y a la lista de lo que se puede recordar le
-- añade una cosa. Ninguna función con permisos de dueño de la base, y
-- ninguna para quien no tiene sesión. El banco y los puentes no cambian.
--
-- Las funciones van enteras, tal cual están en c17-bandeja.sql de hoy. Este
-- archivo no se edita a mano: lo hace pruebas/conta/arreglo-2ene-parte.py.
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera: el arreglo del
-- 24-dic puesto (o ya este), cada función que cambia tal como la dejó su
-- último pegado, las huellas del banco y del libro selladas, sus protecciones
-- en verde y, sin cambios, lo que dice quién es el dueño. Si no, se para con
-- un error («NO se aplicó, no se tocó nada») y dice qué hacer. AL FINAL lo
-- comprueba en la base.
--
-- SI DICE «la base estaba ocupada» o «la base tardó más de lo que el editor
-- espera»: no se tocó nada. Se vuelve a pegar en un minuto, mejor con la app
-- cerrada; si vuelve a salir, avisa.
--
-- SI SALE UN ERROR EN INGLÉS QUE EMPIEZA POR «canceling statement»: tampoco
-- se aplicó nada. Espera un minuto y pégalo otra vez; si vuelve a salir,
-- avisa.
--
-- CUÁNDO NO PEGAR: de 5:55 a 6:50 de la mañana, ni de 3:45 a 4:05 de la
-- tarde, hora de Miami (a esas horas la base trabaja sola). Si una de esas
-- tareas arranca mientras se pega, puede negarse con «algo de lo guardado
-- cambió mientras se pegaba»: no se aplicó nada, y se pega otra vez.
--
-- EL ORDEN: este archivo primero; después la función de la IA y la app de
-- hoy. Entre una cosa y otra todo sigue funcionando.
-- =====================================================================

do $mx_l02_todo$
declare
  c_no    constant text := 'El arreglo del 2-ene («parte de la empresa y parte tuya») NO se aplicó, no se tocó nada: ';
  -- (para decir en llano qué estorbaba si la base estaba ocupada; y, si falla algo que nadie esperaba, en qué paso fue)
  v_quien text := 'la app abierta en algún aparato';
  v_paso  text := 'lo que se mira antes de tocar nada';
  -- cada función que se pone: su firma; la huella de su cuerpo con lo del 24-dic («-»: es nueva, no estaba) y la de hoy; cómo quedan sus
  -- permisos (cuatro letras: con permisos de dueño de la base, para quien no tiene sesión, para el dueño con sesión, para el servicio);
  -- y su configuración
  c_esperado constant text[][] := array[
    array['fn_bandeja_version()', 'cb3dc24b06562e8f8776041b8a105d52', '7771a0e812bc873bda3b3257be666380', '0010', 'i|search_path=public, pg_temp'],
    array['fn_bandeja_corta(text,integer)', '-', 'abc14d969349c7217f4d0ffa1f4ce1ee', '0010', 'i|search_path=public, pg_temp'],
    array['fn_bandeja_obra_dia_no(uuid,jsonb)', 'c8c1151041e8ab818617201859941e0b', 'e1aaed63275f88010f4b1780adecf63d', '0010', 's|search_path=public, pg_temp'],
    array['fn_bandeja_obra_dia_hist(text)', '14d8411b0cd53ac0d9606e42ebafc720', '87fb5f699ca039cf07adcb3377641e1a', '0010', 's|search_path=public, pg_temp'],
    array['fn_bandeja_pct_escrito(text)', '-', 'da94a1625c197482d8b7b2b2fec297b6', '0010', 'i|search_path=public, pg_temp'],
    array['fn_bandeja_pct_llano(numeric)', '-', 'a9e87d37e761c46c82dd02854347ae38', '0010', 'i|search_path=public, pg_temp'],
    array['fn_bandeja_parte_suya(uuid)', '-', '462cd24221285a3aeb4908db9070b6b3', '0010', 's|search_path=public, pg_temp'],
    array['fn_bandeja_compartido_antes(uuid)', '-', '5d6ff8385aabb0bf928126a6edf4b9fc', '0010', 's|search_path=public, pg_temp'],
    array['fn_bandeja_en_banco(jsonb)', '00e0f237dd7266db31d8030cabb5c1d5', '243d4fb6f817a23ffdb298788e531828', '0010', 's|search_path=public, pg_temp'],
    array['fn_bandeja_unir(uuid,bigint,jsonb)', 'cb8731b935e5fdbf0b9be9eb539b94c6', '47c6ff1dec632f7cbacd6df0e1dde9ae', '0010', 'v|search_path=public, pg_temp'],
    array['fn_bandeja_validar(uuid,text,jsonb)', '444039a3208be513d12152ca32dd6c58', '59225fa042a75148d387d1c457db57dd', '0010', 's|search_path=public, pg_temp'],
    array['fn_bandeja_recordar(uuid,text,jsonb,boolean,text)', 'eade74be6cec5c98b91e4daf70dce283', '80a2b24161e625005444c7218c3af630', '0010', 'v|search_path=public, pg_temp'],
    array['fn_bandeja_puerta(uuid,text,jsonb,text)', '6113d70248602865084f88464363db85', '58753fd5a30650c46ccc3e8ed4d71506', '0010', 'v|search_path=public, pg_temp'],
    array['fn_bandeja_hacer(uuid,text,jsonb,jsonb)', '54c2b077348281263aedf0c4cc61a8b4', 'db59d8f4e3871c603c0c66f2b784cfa4', '0010', 'v|search_path=public, pg_temp'],
    array['fn_bandeja_recomendar(uuid,jsonb)', '02dae640f016ebf924d68f7677f275ec', '433f84cfb561cbd45c5470b5ba0f0337', '0010', 's|search_path=public, pg_temp'],
    array['fn_bandeja_grupo(text,text,jsonb,jsonb)', 'e37619e9474dd76282c29b0e0de581ed', '0250539a96ef263483c20385deed8ce9', '0010', 'v|search_path=public, pg_temp'],
    array['fn_bandeja_recibos(jsonb)', '80d50c7edea86ee7ef15e6ad1c53c13d', 'fec95b73eb8d4d47a6971219ee97991f', '0010', 'v|search_path=public, pg_temp'],
    array['fn_bandeja_frase_llana(text)', '-', 'c1fbc5b70882ee1caac7bbd59249e944', '0000', 'i|search_path=public, pg_temp'],
    array['fn_bandeja_frase_parte(text)', '-', '8476f74ad6b51f9c7c9e27904907cde6', '0000', 'i|search_path=public, pg_temp'],
    array['fn_bandeja_frase_reparto(text,numeric)', '-', 'a9623b8f449e50d4847f95b4f5423fee', '0000', 'i|search_path=public, pg_temp'],
    array['fn_bandeja_frase_numero(text,text,numeric)', '-', '945e8b182b2e2283c7e2b0ecbe40f1c8', '0000', 'i|search_path=public, pg_temp'],
    array['fn_bandeja_dimelo_contexto(uuid,uuid,text)', 'd099dd5f7800953fb8ea14fb77135f9d', '61c5a09b53ea4f2a0dc627e421a17ef5', '0000', 's|search_path=public, pg_temp'],
    array['fn_bandeja_dimelo_guardar(uuid,uuid,text,boolean,jsonb,jsonb,jsonb,text,text,text,jsonb,text)', '666b199858afa8dac26cd6aca532a15d', '121033625fc66c9e47a556ac51516724', '0000', 'v|search_path=public, pg_temp'],
    array['fn_bandeja_aprobar(uuid,jsonb)', 'b2e552fb5a8dc8728e7baa5fc695d26a', '4575443bee31a7e3ddeb8a414f02f80b', '0010', 'v|search_path=public, pg_temp'],
    array['fn_bandeja_leer(jsonb)', 'efcb9cbc57b680f8496c9e962d636003', '7b2461bb381d5a5b3124949bbd4b3996', '0010', 's|search_path=public, pg_temp']];
  -- y la huella del texto de cada comentario que se pone
  c_com   constant text[][] := array[
    array['fn_bandeja_version()', 'de6b9e1947354b6761af63fc77f8f51c'],
    array['fn_bandeja_corta(text,integer)', '1e2a10e86868c7caa3a51d4c0dfbf8d6'],
    array['fn_bandeja_obra_dia_no(uuid,jsonb)', '9b09e61932c97937aa6f60f46e1fed19'],
    array['fn_bandeja_obra_dia_hist(text)', '2cd4077351cfd7726a446fd052ed1911'],
    array['fn_bandeja_pct_escrito(text)', '36a85c102c984fcccfbc2511133ab6f4'],
    array['fn_bandeja_pct_llano(numeric)', '7687e80542fa83b4b979180a3a6873c1'],
    array['fn_bandeja_parte_suya(uuid)', 'd8d182649197564a94e5d0d2626e3e4a'],
    array['fn_bandeja_compartido_antes(uuid)', '437ceee4c7ac1fe4dfcbac57ab2a2525'],
    array['fn_bandeja_en_banco(jsonb)', 'fe70fb820c8ccabc020157a3d797f8a4'],
    array['fn_bandeja_unir(uuid,bigint,jsonb)', 'fbd9126079540b9727627066b790dcbb'],
    array['fn_bandeja_validar(uuid,text,jsonb)', 'b9c336f239a2830289c2e02ccb4c896b'],
    array['fn_bandeja_recordar(uuid,text,jsonb,boolean,text)', '03b3e45731b7dee496e423ee5faea4d9'],
    array['fn_bandeja_puerta(uuid,text,jsonb,text)', 'ae8fd6bce878474ecfa07d66cf7325b5'],
    array['fn_bandeja_hacer(uuid,text,jsonb,jsonb)', 'cf6ce5b9c7858d9c37151841f4d2fd3e'],
    array['fn_bandeja_recomendar(uuid,jsonb)', '4ce124c9ac791219c4de3b08a74e3567'],
    array['fn_bandeja_grupo(text,text,jsonb,jsonb)', 'b1e795f6d52a52e4495b6bf35c5c9793'],
    array['fn_bandeja_recibos(jsonb)', '14dd0f8e7591964447d6c7c47f5f73c0'],
    array['fn_bandeja_frase_llana(text)', 'e6f151c847ce1d02af93027986f5e221'],
    array['fn_bandeja_frase_parte(text)', 'f103e0c8ce36e299221d68551d7eb3ae'],
    array['fn_bandeja_frase_reparto(text,numeric)', '93f3dd38786472f771d7ce1ebc9d7ba3'],
    array['fn_bandeja_frase_numero(text,text,numeric)', 'a0935036234791f9cf50c944390f2396'],
    array['fn_bandeja_dimelo_contexto(uuid,uuid,text)', '2a79768318fc7dade4546c36c98dbfcd'],
    array['fn_bandeja_dimelo_guardar(uuid,uuid,text,boolean,jsonb,jsonb,jsonb,text,text,text,jsonb,text)', 'd5ce163184f1ce7c41c643e64314f2dd'],
    array['fn_bandeja_aprobar(uuid,jsonb)', 'ec5a0be4ccfa18027def42ea9e32d9fd'],
    array['fn_bandeja_leer(jsonb)', '7ef19f87f3a038be10044ac976a2fb25']];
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
  v_ya    boolean;
  v_foto  text;                    -- (cómo estaba todo antes, para comprobar al final que sigue igual)
  v_secdef bigint;
  v_cuadres text;
  v_permisos text;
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
  v_nue int := 0;
  v_vie int := 0;
  v_hue text;
begin
  if not pg_try_advisory_xact_lock(820270102, hashtext('parte-empresa-parte-tuya')) then
    raise exception using errcode = 'MX000',
      message = c_no || 'este mismo archivo se está pegando ahora en otra pestaña o en otro aparato. Espera un minuto y vuelve a pegarlo: si el otro entró, este dirá «ya tenía».';
  end if;
  if to_regprocedure('public.fn_puente_version()') is null or to_regprocedure('public.fn_banco_version()') is null
     or to_regprocedure('public.fn_bandeja_version()') is null then
    raise exception using errcode = 'MX000',
      message = c_no || 'esta base no tiene pegados los puentes, el banco y la Bandeja. ¿Es la base de la app? Avisa (para quien lo revise: faltan c3-puentes.sql, c6-banco.sql o c17-bandeja.sql).';
  end if;
  v_c3 := public.fn_puente_version(); v_c6 := public.fn_banco_version(); v_c17 := public.fn_bandeja_version();
  v_ya := v_c17 = 2027010201;
  if not (v_c3 = 2026122401 and v_c6 = 2026122401 and v_c17 in (2026122401, 2027010201)) then
    raise exception using errcode = 'MX000',
      message = c_no || case when v_c3 < 2026122401 and v_c6 < 2026122401 and v_c17 < 2026122401
        then 'FALTA EL ARREGLO DEL 24-DIC («un cargo que es la suma de varios gastos»). Pégalo antes, entero (enseña sus filas «ok:»), y después vuelve a pegar este.'
        else format('esta base no está como la deja el arreglo del 24-dic. No sigas, y avisa. (Para quien lo revise: las marcas de los puentes, el banco y la Bandeja '
                    'son %s, %s y %s, y este arreglo es para las tres en 2026122401. %s)', v_c3, v_c6, v_c17,
                    case when v_c17 > 2027010201 then 'La de la Bandeja es posterior a este arreglo: ya no hace falta, o va el hecho para esa marca.'
                         when v_c3 > 2026122401 or v_c6 > 2026122401 then 'La de los puentes o la del banco es posterior: va un arreglo hecho para esas marcas.'
                         else 'Las tres no son de la misma entrega: antes va lo que falte hasta el 24-dic.' end) end;
  end if;
  -- (lo que las funciones de hoy llaman y no pone este arreglo: tiene que estar)
  foreach v_x in array array['fn_banco_casar', 'fn_banco_casar_con', 'fn_banco_clasificar', 'fn_banco_cobrar', 'fn_banco_descasar',
                             'fn_banco_duplicado', 'fn_banco_transferencia', 'fn_bandeja_cat', 'fn_bandeja_categorias', 'fn_bandeja_co',
                             'fn_bandeja_cobro_de', 'fn_bandeja_contraparte', 'fn_bandeja_control', 'fn_bandeja_cuenta_llana', 'fn_bandeja_cuenta_prov',
                             'fn_bandeja_cuentas_propias', 'fn_bandeja_deposito_exacto', 'fn_bandeja_deshacer', 'fn_bandeja_dia', 'fn_bandeja_dia_compra',
                             'fn_bandeja_elige', 'fn_bandeja_ensayo', 'fn_bandeja_espera_llano', 'fn_bandeja_exigir_dueno', 'fn_bandeja_facturas',
                             'fn_bandeja_frase_mia', 'fn_bandeja_freno_llano', 'fn_bandeja_gasto_claro', 'fn_bandeja_grande', 'fn_bandeja_grupo_rec',
                             'fn_bandeja_llano', 'fn_bandeja_lo_deshizo', 'fn_bandeja_memoria_vale', 'fn_bandeja_monto_escrito', 'fn_bandeja_no_compra',
                             'fn_bandeja_nombra', 'fn_bandeja_num', 'fn_bandeja_obra_cabe', 'fn_bandeja_obra_del_dia', 'fn_bandeja_obra_dia_mes',
                             'fn_bandeja_obra_topes', 'fn_bandeja_opcion_cero', 'fn_bandeja_opcion_huella', 'fn_bandeja_opcion_pide', 'fn_bandeja_opcion_texto',
                             'fn_bandeja_otros_llano', 'fn_bandeja_otros_recibos', 'fn_bandeja_prestamista', 'fn_bandeja_prestamista_quiza', 'fn_bandeja_proyectos',
                             'fn_bandeja_puertas', 'fn_bandeja_quien', 'fn_bandeja_recibo_nombra', 'fn_bandeja_repetidos', 'fn_bandeja_sin_datos',
                             'fn_bandeja_sin_datos_jsonb', 'fn_bandeja_sin_foto', 'fn_bandeja_sin_foto_de', 'fn_bandeja_sin_foto_lote', 'fn_bandeja_sin_foto_rec',
                             'fn_bandeja_sin_foto_validar', 'fn_bandeja_solo_de_mas', 'fn_bandeja_sugerida', 'fn_bandeja_suma', 'fn_bandeja_suma_huella',
                             'fn_bandeja_suma_lineas', 'fn_bandeja_suma_maneras', 'fn_bandeja_suma_parte', 'fn_bandeja_tarifa', 'fn_bandeja_tarifa_aprender',
                             'fn_bandeja_uniones', 'fn_bandeja_usd', 'fn_contador_cfg', 'fn_contador_exigir', 'fn_contador_sin_datos_norm',
                             'fn_contador_soltar', 'fn_contador_suplantar', 'fn_contador_tope', 'fn_fecha_miami', 'fn_puentes_confirmar',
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
    select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) into v_h
      from pg_proc p where p.oid = to_regprocedure('public.' || c_esperado[v_i][1]);
    if v_h is null and c_esperado[v_i][2] = '-' then
      v_vie := v_vie + 1;   -- (una función nueva: antes no estaba)
    elsif v_h is null then
      v_mal := v_mal || format('%s%s no está', case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1]);
    elsif v_h = c_esperado[v_i][3] then
      v_nue := v_nue + 1;
    elsif v_h = c_esperado[v_i][2] then
      v_vie := v_vie + 1;
    else
      v_mal := v_mal || format('%s%s no es la del 24-dic ni la de hoy (su huella es %s)',
                               case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1], v_h);
    end if;
  end loop;
  if v_mal <> '' then
    raise exception using errcode = 'MX000',
      message = c_no || format('alguien cambió a mano alguna función después de su último pegado, y este arreglo la pisaría. No sigas, y avisa (para quien lo revise: %s; si el cambio es bueno, se lleva a c17-bandeja.sql y se pega entera).', left(v_mal, 900));
  end if;
  -- (las marcas dicen lo mismo que las funciones; y no quedó a medias)
  if (v_ya and v_vie > 0) or (not v_ya and v_nue > 0) then
    raise exception using errcode = 'MX000',
      message = c_no || format('la base está a medias: sus marcas dicen %s, pero %s de las funciones de este arreglo %s. No sigas, y avisa (para quien lo revise: se pega la c17-bandeja.sql de hoy, entera).',
                               case when v_ya then 'que este arreglo ya está pegado' else 'que no está pegado' end, case when v_ya then v_vie else v_nue end,
                               case when v_ya then 'son las de antes' else 'ya son las de hoy' end);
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
  -- (la lista de lo que se recuerda: la del 24-dic, o ya la de hoy)
  select pg_get_constraintdef(k.oid) into v_x
    from pg_constraint k where k.conrelid = 'public.bandeja_memoria'::regclass and k.conname = 'bandeja_memoria_accion';
  if v_x is null or v_x not like '%otro_ingreso%' or (v_x like '%compartido%') is distinct from v_ya then
    raise exception using errcode = 'MX000',
      message = c_no || format('la lista de lo que la Bandeja puede recordar no está como la deja su archivo. No sigas, y avisa (para quien lo revise: bandeja_memoria_accion, %s).', coalesce(left(v_x, 300), 'no está'));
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
  -- (cómo está todo, para comprobar al final que nada de lo guardado, de los permisos ni de los controles cambió)
  v_secdef := (select count(*) from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef);
  execute c_foto into v_foto;
  select coalesce(string_agg(k.orden::text, ', ' order by k.orden), '') into v_cuadres
    from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok;
end;

-- ---------------------------------------------------------------------
-- 2 · LA BANDEJA (c17): las funciones que cambian y las nuevas, de la
--     c17-bandeja.sql de hoy, tal cual y en su orden. Aquí nadie ve nada a
--     medias: no existe para la app hasta que el bloque entero acaba.
-- ---------------------------------------------------------------------
  v_quien := 'la app abierta en algún aparato, u otro pegado a la vez';

  v_paso := 'fn_bandeja_corta(text,integer)';
  execute $mx_l02$
create or replace function public.fn_bandeja_corta(p text, p_tope int) returns text
language sql immutable
set search_path = public, pg_temp
as $$
  select case when p is null or p_tope is null or char_length(p) <= p_tope then p
              when p_tope < 2 then left(p, greatest(p_tope, 0))
              -- (la palabra que justo cabe se queda; una sola palabra más larga que el tope se corta dura)
              else coalesce(nullif(rtrim(regexp_replace(
                     case when substr(p, p_tope, 1) ~ '\s' then left(p, p_tope - 1)
                          else regexp_replace(left(p, p_tope - 1), '\s+\S*$', '') end, '[\s,;:(«—-]+$', '')), ''), left(p, p_tope - 1)) || '…' end
$$;
$mx_l02$;
  execute $mx_l02$
revoke execute on function public.fn_bandeja_corta(text, int) from public, anon, service_role;
$mx_l02$;
  execute $mx_l02$
grant  execute on function public.fn_bandeja_corta(text, int) to authenticated;
$mx_l02$;
  execute $mx_l02$
comment on function public.fn_bandeja_corta(text, int) is 'c17: (C-F64) un texto hasta el tope de letras: si cabe, igual; si no, hasta la última palabra entera y «…».';
$mx_l02$;

  v_paso := 'fn_bandeja_obra_dia_no(uuid,jsonb)';
  execute $mx_l02$
create or replace function public.fn_bandeja_obra_dia_no(p_movimiento uuid, p_ctx jsonb default null) returns text
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  m      movimientos_banco;
  mem    bandeja_memoria;
  c      jsonb;
  pr     jsonb;
  sg     jsonb;
  v_mot  text;
  v_cl   text;
  v_hist text;
begin
  select * into m from movimientos_banco where id = p_movimiento;
  if not found or m.monto >= 0 then
    return null;   -- (solo los cargos: de un depósito no se propone la obra por el día en que llegó)
  end if;
  c := coalesce(p_ctx->'c', fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque));
  v_cl := c->>'clave';
  -- 1. LO QUE NO ES UNA COMPRA
  if c->>'clase' = 'nomina' then
    return 'es de la nómina';
  elsif c->>'clase' = 'transferencia' then
    return 'es dinero entre tus cuentas';
  elsif c->>'clase' = 'cajero' then
    return 'es un retiro de cajero';
  end if;
  v_mot := coalesce(m.propuesta->>'motivo', '');
  if v_mot = 'cuota_prestamo'
     or exists (select 1 from jsonb_array_elements(case when jsonb_typeof(m.propuesta->'opciones') = 'array' then m.propuesta->'opciones'
                                                        else '[]'::jsonb end) o
                 where o->>'llamar' = 'fn_prestamo_cuota') then
    return 'el banco lo reconoce como la cuota de un préstamo';
  elsif v_mot = 'nomina' then
    return 'es de la nómina';
  elsif v_mot in ('transferencia_otro_lado', 'transferencia_un_lado') then
    return 'el banco lo reconoce como dinero entre tus cuentas';
  elsif v_mot in ('interes_tarjeta', 'cargo_banco') then
    return 'el banco lo reconoce como un cargo del banco o de la tarjeta';
  end if;
  -- 2. LO QUE VA A UN PRESTAMISTA
  pr := case when p_ctx ? 'prest' and not (p_ctx->'prest' ? m.id::text) then null else fn_bandeja_prestamista(m.desc_norm) end;
  if pr->>'por' = 'linea' then
    return format('es un pago de tu línea de crédito de %s', pr->>'prestamista');
  elsif pr is not null then
    return format('va a %s, un prestamista: es la cuota de un préstamo', pr->>'prestamista');
  end if;
  if v_cl is not null then
    -- 3. CADA MES POR EL MISMO MONTO, AL CENTAVO (fn_bandeja_obra_dia_mes): lo que leer la Bandeja ya miró de todas sus tarjetas en
    --    UNA consulta (mes: {movimiento: sí o no}), o se mira aquí
    if coalesce(case when p_ctx->'mes' ? m.id::text then (p_ctx->'mes'->>m.id::text)::boolean
                     else (fn_bandeja_obra_dia_mes(jsonb_build_object(m.id::text, v_cl))->>m.id::text)::boolean end, false) then
      return 'se repite cada mes por el mismo monto, como una cuota, un seguro o una suscripción';
    end if;
    -- 4. LO QUE EDGAR DIJO de esa contraparte (si vale para lo que el banco describe ahora)
    select * into mem from bandeja_memoria bm where bm.clave = v_cl and bm.activa;
    -- (C-F64: lo compartido va a la cuenta de la parte de la empresa: vale, y lleva obra, como un gasto de esa cuenta)
    if found and fn_bandeja_memoria_vale(case mem.accion when 'compartido' then 'gasto' else mem.accion end || '|'
                                           || coalesce(mem.datos->>'cuenta', case when mem.accion = 'personal' then '3200' else '' end),
                                         mem.sugerida, m.desc_norm) then
      if mem.accion in ('contratista', 'cuadrilla')
         or (mem.accion in ('gasto', 'compartido') and (select k.regla_obra from cuentas k where k.codigo = mem.datos->>'cuenta') = 'obligatoria') then
        return null;
      end if;
      return case mem.accion
               when 'personal' then format('me dijiste que lo de «%s» es tuyo', c->>'nombre')
               when 'gasto' then format('me dijiste que lo de «%s» es «%s», que no va a una obra', c->>'nombre',
                                        fn_bandeja_cuenta_llana(mem.datos->>'cuenta'))
               when 'compartido' then format('me dijiste que lo de «%s» es parte de la empresa («%s», que no va a una obra) y parte tuyo',
                                             c->>'nombre', fn_bandeja_cuenta_llana(mem.datos->>'cuenta'))
               when 'traspaso' then format('me dijiste que lo de «%s» es dinero entre tus cuentas', c->>'nombre')
               when 'prestamo' then format('me dijiste que lo de «%s» es dinero de un préstamo', c->>'nombre')
               else format('lo que me dijiste de «%s» no va a una obra', c->>'nombre') end;
    end if;
    -- 5. LO QUE YA SE REGISTRÓ de esa contraparte (en la Bandeja y en el libro): lo que ya calculó quien llama para todo su grupo,
    --    o se mira aquí
    v_hist := case when p_ctx->'hist'->>'clave' = v_cl then p_ctx->'hist'->>'v' else fn_bandeja_obra_dia_hist(v_cl) end;
    if v_hist = 'con' then
      return null;   -- (algo de lo de antes llevaba obra: se propone la del día, diga lo que diga el nombre)
    elsif v_hist = 'sin' then
      return format('lo que ya se registró de «%s» no iba a una obra', c->>'nombre');
    end if;
  end if;
  -- 6. LO QUE SUGIERE EL NOMBRE DEL COMERCIO
  sg := fn_bandeja_sugerida(m.desc_norm);
  if sg->>'accion' = 'personal' then
    return format('por el nombre del comercio (%s), es algo tuyo', c->>'nombre');
  elsif sg->>'accion' = 'gasto' and (select k.regla_obra from cuentas k where k.codigo = sg->>'cuenta') = 'prohibida' then
    return format('por el nombre del comercio (%s), es «%s», que no va a una obra', c->>'nombre', fn_bandeja_cuenta_llana(sg->>'cuenta'));
  end if;
  return null;
end $$;
$mx_l02$;
  execute $mx_l02$
revoke execute on function public.fn_bandeja_obra_dia_no(uuid, jsonb) from public, anon, service_role;
$mx_l02$;
  execute $mx_l02$
grant  execute on function public.fn_bandeja_obra_dia_no(uuid, jsonb) to authenticated;
$mx_l02$;
  execute $mx_l02$
comment on function public.fn_bandeja_obra_dia_no(uuid, jsonb) is 'c17: si en un cargo se puede proponer la obra de ese día (la de las horas de la cuadrilla o la de la visita): nulo si se puede; si no, el porqué en llano (no es una compra, va a un prestamista, se repite cada mes por el mismo monto —también con lo de antes del corte—, lo que Edgar dijo o lo que ya se registró de esa contraparte no va a una obra, o el nombre del comercio dice que no). p_ctx puede traer lo ya calculado ({c, prest, hist}). Solo lee.';
$mx_l02$;

  v_paso := 'fn_bandeja_obra_dia_hist(text)';
  execute $mx_l02$
create or replace function public.fn_bandeja_obra_dia_hist(p_clave text) returns text
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  x     record;
  v_tok text;
  v_o   boolean;
  v_p   boolean;
  v_sin boolean := false;
begin
  if p_clave is null then
    return null;
  end if;
  -- en la Bandeja
  for x in select h.accion, h.datos
             from bandeja_hechos h
            where h.memoria_clave = p_clave and h.deshecho_el is null
              and not exists (select 1 from movimientos_banco mb where mb.id = h.movimiento_id and mb.estado = 'pendiente')
            order by h.el desc
            limit 6 loop
    if x.accion in ('contratista', 'cuadrilla') or x.datos ? 'proyecto_id' then
      return 'con';
    elsif x.accion in ('personal', 'traspaso', 'prestamo', 'aporte')
          or (x.accion in ('gasto', 'compartido') and (select k.regla_obra from cuentas k where k.codigo = x.datos->>'cuenta') = 'prohibida') then
      v_sin := true;
    end if;
  end loop;
  -- … y en el libro, lo registrado por otro camino (los candidatos, por la palabra más larga de su nombre)
  select w.w into v_tok
    from unnest(string_to_array(substr(p_clave, position(':' in p_clave) + 1), ' ')) as w(w)
   where length(w.w) >= 3 and w.w not in ('PERMISOS', 'SERVICIOS', 'COMISIONES')
   order by length(w.w) desc, w.w
   limit 1;
  if v_tok is not null then
    for x in select y.cuenta, y.asiento_id
               from (select z.desc_norm, z.memo, z.monto, z.tipo_banco, z.cheque, z.cuenta, z.asiento_id
                       from movimientos_banco z
                      where z.monto < 0 and z.estado in ('casado', 'en_transito') and z.asiento_id is not null
                        and position(v_tok in upper(z.desc_norm)) > 0
                        and not exists (select 1 from bandeja_hechos h where h.movimiento_id = z.id and h.deshecho_el is null)
                      order by z.fecha desc
                      limit 12) y
              where fn_bandeja_contraparte(y.desc_norm, y.memo, y.monto, y.tipo_banco, y.cheque)->>'clave' = p_clave
              limit 6 loop
      select coalesce(bool_or(k.regla_obra = 'obligatoria'), false), coalesce(bool_and(k.regla_obra = 'prohibida'), false) into v_o, v_p
        from asiento_lineas l
        join cuentas k on k.codigo = l.cuenta
       where l.asiento_id = x.asiento_id and l.cuenta <> x.cuenta;
      if v_o then
        return 'con';
      elsif v_p then
        v_sin := true;
      end if;
    end loop;
  end if;
  return case when v_sin then 'sin' end;
end $$;
$mx_l02$;
  execute $mx_l02$
revoke execute on function public.fn_bandeja_obra_dia_hist(text) from public, anon, service_role;
$mx_l02$;
  execute $mx_l02$
grant  execute on function public.fn_bandeja_obra_dia_hist(text) to authenticated;
$mx_l02$;
  execute $mx_l02$
comment on function public.fn_bandeja_obra_dia_hist(text) is 'c17: lo ya registrado de una contraparte (lo contestado en la Bandeja y lo del libro por otro camino): con si algo llevaba obra, sin si todo fue algo de Edgar o un gasto que no va a una obra, nulo si no hay nada. El paso 5 de fn_bandeja_obra_dia_no, que leer la Bandeja y decidir un grupo miran una vez por grupo. Solo lee.';
$mx_l02$;

  v_paso := 'fn_bandeja_pct_escrito(text)';
  execute $mx_l02$
create or replace function public.fn_bandeja_pct_escrito(p text) returns text
language sql immutable
set search_path = public, pg_temp
as $$
  select case when z.t is null or z.t in ('coma', 'espacio') then z.t
              when position('$' in coalesce(p, '')) > 0 or z.t !~ '^-?[0-9]{1,12}(\.[0-9]{1,6})?$' then 'mal'
              else z.t end
    from (select fn_bandeja_monto_escrito(regexp_replace(coalesce(p, ''), '[[:space:]\u00A0\u202F]*%[[:space:]\u00A0\u202F]*$', '')) as t) z
$$;
$mx_l02$;
  execute $mx_l02$
revoke execute on function public.fn_bandeja_pct_escrito(text) from public, anon, service_role;
$mx_l02$;
  execute $mx_l02$
grant  execute on function public.fn_bandeja_pct_escrito(text) to authenticated;
$mx_l02$;
  execute $mx_l02$
comment on function public.fn_bandeja_pct_escrito(text) is 'c17: (C-F64) un porcentaje escrito por Edgar («60», «60%», «60 %», hasta 6 decimales), limpio para leerlo; «coma» o «espacio» como fn_bandeja_monto_escrito; «mal» si no es un número (o lleva «$»); nulo si está vacío. No redondea.';
$mx_l02$;

  v_paso := 'fn_bandeja_pct_llano(numeric)';
  execute $mx_l02$
create or replace function public.fn_bandeja_pct_llano(p numeric) returns text
language sql immutable
set search_path = public, pg_temp
as $$ select trim_scale(case when round(p, 2) in (0, 100) then round(p, 6) else round(p, 2) end)::text $$;
$mx_l02$;
  execute $mx_l02$
revoke execute on function public.fn_bandeja_pct_llano(numeric) from public, anon, service_role;
$mx_l02$;
  execute $mx_l02$
grant  execute on function public.fn_bandeja_pct_llano(numeric) to authenticated;
$mx_l02$;
  execute $mx_l02$
comment on function public.fn_bandeja_pct_llano(numeric) is 'c17: (C-F64) un porcentaje en texto: 60, 33.33.';
$mx_l02$;

  v_paso := 'fn_bandeja_parte_suya(uuid)';
  execute $mx_l02$
create or replace function public.fn_bandeja_parte_suya(p_asiento uuid) returns numeric
language sql stable
set search_path = public, pg_temp
as $$
  select sum(al.monto) filter (where al.cuenta = '3200')
    from asiento_lineas al join cuentas k on k.codigo = al.cuenta
   where al.asiento_id = p_asiento and al.monto > 0
  having count(*) filter (where al.cuenta = '3200') > 0 and count(*) filter (where k.tipo in ('costo', 'gasto', 'otro_gasto')) > 0
$$;
$mx_l02$;
  execute $mx_l02$
revoke execute on function public.fn_bandeja_parte_suya(uuid) from public, anon, service_role;
$mx_l02$;
  execute $mx_l02$
grant  execute on function public.fn_bandeja_parte_suya(uuid) to authenticated;
$mx_l02$;
  execute $mx_l02$
comment on function public.fn_bandeja_parte_suya(uuid) is 'c17: (C-F64) de un asiento que es parte de la empresa y parte de Edgar, cuánto es de Edgar; nulo si es entero de uno de los dos. Por sus líneas, entrara por donde entrara. Solo lee.';
$mx_l02$;

  v_paso := 'fn_bandeja_compartido_antes(uuid)';
  execute $mx_l02$
create or replace function public.fn_bandeja_compartido_antes(p_movimiento uuid) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  m     movimientos_banco;
  mem   bandeja_memoria;
  x     record;
  v_cl  text;
  v_tok text;
  v_i   int;
  v_dia text;
  v_pct text;
  c_mes constant text[] := array['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', 'julio', 'agosto', 'septiembre', 'octubre',
                                 'noviembre', 'diciembre'];
begin
  select * into m from movimientos_banco where id = p_movimiento;
  if not found or m.monto >= 0 then
    return null;
  end if;
  v_cl := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque)->>'clave';
  if v_cl is null then
    return null;
  end if;
  select * into mem from bandeja_memoria bm where bm.clave = v_cl and bm.activa and bm.accion = 'compartido';
  if found and coalesce(mem.datos->>'pct', '') ~ '^[0-9]{1,3}(\.[0-9]{1,6})?$' then
    return jsonb_build_object('cuenta', mem.datos->>'cuenta', 'pct', mem.datos->>'pct', 'fecha', fn_fecha_miami(coalesce(mem.cambiada_el, mem.creada_el)),
             'por', 'Es lo que recuerdo de ese comercio.',
             'texto', format('Te puse lo que recuerdo: %s %% de la empresa. Cámbialo si este es distinto.', fn_bandeja_pct_llano((mem.datos->>'pct')::numeric)));
  end if;
  select w.w into v_tok
    from unnest(string_to_array(substr(v_cl, position(':' in v_cl) + 1), ' ')) as w(w)
   where length(w.w) >= 3 and w.w not in ('PERMISOS', 'SERVICIOS', 'COMISIONES')
   order by length(w.w) desc, w.w
   limit 1;
  for v_i in 1..2 loop
    select l.cta, l.emp, l.mio, y.fecha, y.asiento_id into x
      from (select z.asiento_id, z.cuenta, z.monto, z.fecha, z.id
              from (select h.movimiento_id as id, h.el from bandeja_hechos h
                     where v_i = 1 and h.memoria_clave = v_cl and h.deshecho_el is null and h.monto < 0 and h.movimiento_id <> m.id
                     order by h.el desc limit 12) u
              join movimientos_banco z on z.id = u.id and z.estado = 'casado' and z.asiento_id is not null
            union all
            select t.asiento_id, t.cuenta, t.monto, t.fecha, t.id
              from (select z.* from movimientos_banco z
                     where v_i = 2 and v_tok is not null and z.monto < 0 and z.estado in ('casado', 'en_transito') and z.asiento_id is not null
                       and z.id <> m.id and position(v_tok in upper(z.desc_norm)) > 0
                     order by z.fecha desc, z.id limit 12) t
             where fn_bandeja_contraparte(t.desc_norm, t.memo, t.monto, t.tipo_banco, t.cheque)->>'clave' = v_cl) y
      cross join lateral (
        select min(al.cuenta) filter (where al.cuenta <> '3200') as cta, sum(al.monto) filter (where al.cuenta <> '3200') as emp,
               sum(al.monto) filter (where al.cuenta = '3200') as mio
          from asiento_lineas al join cuentas k on k.codigo = al.cuenta
         where al.asiento_id = y.asiento_id and al.cuenta <> y.cuenta
        having count(distinct al.cuenta) filter (where al.cuenta <> '3200') = 1 and count(*) filter (where al.cuenta = '3200') > 0
           and bool_and(al.monto > 0) and bool_and(al.cuenta = '3200' or k.tipo in ('costo', 'gasto', 'otro_gasto'))
           and sum(al.monto) = -y.monto) l
     where not exists (select 1 from asientos r where r.reversa_a = y.asiento_id and r.camino in ('reverso', 'reverso_automatico'))
     order by y.fecha desc, y.id
     limit 1;
    if found then
      v_dia := extract(day from x.fecha)::int || ' de ' || c_mes[extract(month from x.fecha)::int]
               || case when x.fecha < fn_fecha_miami(now()) - 300 then ' de ' || extract(year from x.fecha)::int else '' end;
      v_pct := coalesce((select h.datos->>'pct' from bandeja_hechos h
                          where h.asiento_id = x.asiento_id and h.deshecho_el is null and h.accion = 'compartido'
                            and case when h.datos->>'pct' ~ '^[0-9]{1,3}(\.[0-9]{1,6})?$'
                                     then round((x.emp + x.mio) * (h.datos->>'pct')::numeric / 100, 2) = x.emp else false end
                          order by h.el desc limit 1), round(x.emp * 100 / (x.emp + x.mio), 6)::text);
      return jsonb_build_object('cuenta', x.cta, 'pct', v_pct, 'fecha', x.fecha,
               'por', format('Así quedó la última vez, el %s.', v_dia),
               'texto', format('Te puse lo mismo de la última vez (%s): %s %% de la empresa. Cámbialo si este es distinto.', v_dia,
                               fn_bandeja_pct_llano(v_pct::numeric)));
    end if;
  end loop;
  return null;
end $$;
$mx_l02$;
  execute $mx_l02$
revoke execute on function public.fn_bandeja_compartido_antes(uuid) from public, anon, service_role;
$mx_l02$;
  execute $mx_l02$
grant  execute on function public.fn_bandeja_compartido_antes(uuid) to authenticated;
$mx_l02$;
  execute $mx_l02$
comment on function public.fn_bandeja_compartido_antes(uuid) is 'c17: (C-F64) cómo se repartió entre la empresa y Edgar el último cargo de la misma contraparte (lo recordado; si no, lo contestado en la Bandeja, también «a mano»; si no, lo del libro por otro camino): {cuenta, pct con 6 decimales, fecha, por, texto} o nulo. Solo rellena el número cuando Edgar dice que un cargo es de los dos. Solo lee.';
$mx_l02$;

  v_paso := 'fn_bandeja_en_banco(jsonb)';
  execute $mx_l02$
create or replace function public.fn_bandeja_en_banco(p jsonb default '{}'::jsonb) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  c_nada   constant jsonb := jsonb_build_object('unir', '[]'::jsonb, 'avisos', '[]'::jsonb);
  c_no     constant text := 'No los uno, ni solo ni te lo pregunto otra vez. El gasto sigue esperando su foto. Escribe por qué.';
  cfg      bandeja_config;
  v_enc    boolean;
  v_corte  date;
  v_rs     jsonb := case when jsonb_typeof(p->'recibos') = 'array' then p->'recibos' end;
  v_ms     jsonb := case when jsonb_typeof(p->'movimientos') = 'array' then p->'movimientos' end;
  v_unir   jsonb := '[]'::jsonb;
  v_av     jsonb := '[]'::jsonb;
  e        record;
  c0       jsonb;
  x        jsonb;
  v_n      int;
  v_por    text;
  v_g      text;
  v_p      text;
  v_txt    text;
  v_bot    jsonb;
  v_fo     text;
  v_fc     text;
  v_fk     text;
  v_corr   jsonb;
  v_gasto  jsonb;
  v_si     jsonb;
  v_nob    jsonb;
  v_todos  jsonb;
  v_cf     text;
  v_nom    text;
  v_sum    jsonb;
  v_ents   jsonb := '{}'::jsonb;
  v_ent    bigint;
  v_entero bigint;
  v_ya     int;
  v_van    int;
  v_tod    jsonb;
  v_tds    jsonb;
  v_otr    jsonb;
  c_cerr   constant text := ' El mes de ese cargo ya está cerrado: lo deshecho y el registro nuevo quedan con fecha del %s, el primer '
                            'día abierto.';
begin
  perform fn_bandeja_exigir_dueno();
  if to_regclass('public.puente_en_banco') is null
     or to_regprocedure('public.fn_puentes_en_banco_igual(bigint,uuid)') is null then
    return c_nada;
  end if;
  -- (lo barato primero: sin ningún gasto que espere su foto, no hay nada que mirar)
  select * into cfg from bandeja_config where id = 1;
  v_enc := coalesce(cfg.solo, false) and coalesce(cfg.solo_sin_foto, false);
  v_corte := coalesce((select max(pe.hasta) + 1 from periodos pe where pe.tipo = 'apertura'), date '2026-10-01');
  -- (C-F47) LAS SUMAS de los cargos ya registrados, antes que nada: si el gasto que cuadra exacto es la factura ENTERA de unas partes que
  -- también suman ese cargo, la pregunta es UNA (abajo), y el gasto entero no se une solo ni se pregunta aparte
  select coalesce(jsonb_agg(jsonb_build_object('mov', s.movimiento, 'reg', s.registrado, 'partes', s.partes, 'otro', s.otro, 'entero', s.entero) order by s.n), '[]'::jsonb)
    into v_sum
    from fn_bandeja_suma(case when v_ms is not null then array(select (t.z#>>'{}')::uuid from jsonb_array_elements(v_ms) t(z)) end, null, true)
         with ordinality s(movimiento, registrado, partes, clase, entera, lejos, otro, entero, n);
  for e in
    with fp as materialized (select f.* from fn_puentes_factura_partes() f),
         gastos as materialized (
           select r.id, round(r.total, 2) as total, coalesce(r.fecha, fn_fecha_miami(r.creado)) as fecha, btrim(r.proyecto_id) as proyecto_id,
                  p.nombre as obra, nullif(btrim(r.co), '') as co, mc.cuenta, nullif(btrim(r.proveedor), '') as proveedor,
                  lower(btrim(coalesce(r.metodo_pago, ''))) as metodo, nullif(btrim(r.ultimos4), '') is not null as dice_u4,
                  nullif(right(regexp_replace(coalesce(r.ultimos4, ''), '[^0-9]', '', 'g'), 4), '') as u4
             from recibos r
             join puente_documentos d on d.tabla = 'recibos' and d.documento_id = r.id::text and d.estado = 'pendiente' and d.codigo = 'sin_foto'
             join proyectos p on p.id = btrim(r.proyecto_id)
             join mapeo_categoria_recibo mc on mc.categoria = lower(btrim(regexp_replace(coalesce(r.categoria, ''), '[[:space:]]+', ' ', 'g')))
             join cuentas kc on kc.codigo = mc.cuenta
            where r.estado = 'sin_foto' and r.total is not null and round(r.total, 2) > 0 and r.contabilizado_en is null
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
              and not exists (select 1 from puente_en_banco u
                                join asientos a on a.id = u.asiento_id
                               where u.recibo_id = r.id and u.suelto_el is null and u.origen <> 'no'
                                 and a.camino not in ('reverso', 'reverso_automatico')
                                 and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso'))
              -- (C-F47) ni la factura entera cuyas partes ya entraron, ni la parte de una que ya entró entera
              and not exists (select 1 from fp where fp.entero = r.id and fp.parte_dentro or fp.parte = r.id and fp.entero_dentro)),
         -- LOS CARGOS YA REGISTRADOS a mano, de esos montos: con su asiento vivo y sin enlace (ni en el asiento ni en la tabla; la
         -- fila sin soltar de un gasto que se anuló o ya no existe no cuenta: la puerta la suelta al unir)
         cargos as materialized (
           select m2.id, m2.cuenta, m2.fecha, m2.fecha_transaccion, m2.monto, m2.descripcion, m2.desc_norm, m2.memo, m2.tipo_banco, m2.cheque,
                  m2.asiento_id, a2.numero, a2.fecha_contable, k2.tipo
             from movimientos_banco m2
             join cuentas k2 on k2.codigo = m2.cuenta
             join asientos a2 on a2.id = m2.asiento_id
            where m2.estado = 'casado' and m2.casado_clase = 'clasificado' and m2.monto < 0 and m2.fecha >= v_corte
              and m2.monto in (select -g.total from gastos g)
              and a2.camino not in ('reverso', 'reverso_automatico')
              and not exists (select 1 from asientos z where z.reversa_a = a2.id and z.camino = 'reverso')
              and not (a2.procedencia ? 'recibos_sin_foto')
              and not exists (select 1 from puente_en_banco u
                                join recibos ru on ru.id = u.recibo_id
                               where u.asiento_id = a2.id and u.suelto_el is null and u.origen <> 'no'
                                 and ru.estado is distinct from 'anulado')),
         -- (y los PENDIENTES de esos montos: el gasto que cuadra además con uno se pregunta en la tarjeta de ese cargo)
         pend as materialized (
           select mp.id, mp.cuenta, mp.fecha, mp.fecha_transaccion, mp.monto, kp.tipo
             from movimientos_banco mp
             join cuentas kp on kp.codigo = mp.cuenta
            where mp.estado = 'pendiente' and mp.monto < 0
              and mp.monto in (select -g.total from gastos g)),
         pares as materialized (
           select g.*, c.id as mov, c.fecha as mov_fecha, c.fecha_transaccion as mov_ftx, c.descripcion, c.desc_norm, c.memo, c.tipo_banco, c.cheque,
                  c.asiento_id, c.numero, c.fecha_contable, c.cuenta as mov_cuenta
             from gastos g
             join cargos c
               on -g.total = c.monto
              and g.fecha between (case when c.fecha_transaccion is not null then least(c.fecha_transaccion, c.fecha) - 3 else c.fecha - 7 end)
                              and c.fecha + 3
              and case when g.dice_u4 then exists (select 1 from tarjetas t where t.ultimos4 = g.u4 and t.activa and t.cuenta = c.cuenta)
                       when g.metodo = 'credito' then c.tipo = 'pasivo'
                       when g.metodo in ('debito', 'zelle') then c.tipo = 'activo'
                       else true end
            where not exists (select 1 from puente_en_banco n
                               where n.origen = 'no' and n.suelto_el is null and n.recibo_id = g.id and n.movimiento_id = c.id)),
         marc as materialized (
           select q.*, count(*) over (partition by q.id) as n_cargos, count(*) over (partition by q.mov) as n_gastos,
                  fn_puentes_en_banco_igual(q.id, q.asiento_id) as ig,
                  -- (24-dic) EL MISMO RESPALDO QUE EL CARGO PENDIENTE (7b): que el banco nombre al proveedor del gasto, que sea una
                  -- compra, y de qué día
                  fn_bandeja_nombra(q.proveedor, q.desc_norm) as nombra,
                  fn_bandeja_no_compra(q.desc_norm, q.memo, -q.total, q.tipo_banco, q.cheque) as no_compra,
                  fn_bandeja_dia_compra(q.mov_fecha, q.mov_ftx, q.memo, q.descripcion) as compra,
                  -- (C-F64) lo de Edgar, si ese registro es parte de la empresa y parte suyo
                  fn_bandeja_parte_suya(q.asiento_id) as suyo,
                  exists (select 1 from periodos pe
                           where pe.tipo = 'mes' and pe.estado = 'abierto' and q.fecha_contable between pe.desde and pe.hasta) as mes_abierto,
                  exists (select 1 from conciliaciones cc
                           where cc.cuenta = q.mov_cuenta and cc.estado = 'confirmada' and cc.fecha_corte >= q.mov_fecha) as conciliada,
                  -- (23-dic, revisión) con el mes de ese registro cerrado: el primer día abierto (la fecha que llevarían su
                  -- reverso y el registro nuevo, si se corrige)
                  (select min(pa.desde) from periodos pa
                    where pa.tipo = 'mes' and pa.estado = 'abierto' and pa.desde > q.fecha_contable) as abre
             from pares q)
    select z.id, z.total, z.fecha, z.proyecto_id, z.obra, z.co, z.cuenta, z.proveedor,
           exists (select 1 from pend y
                    where y.monto = -z.total
                      and z.fecha between (case when y.fecha_transaccion is not null then least(y.fecha_transaccion, y.fecha) - 3 else y.fecha - 7 end)
                                      and y.fecha + 3
                      and case when z.dice_u4 then exists (select 1 from tarjetas t where t.ultimos4 = z.u4 and t.activa and t.cuenta = y.cuenta)
                               when z.metodo = 'credito' then y.tipo = 'pasivo'
                               when z.metodo in ('debito', 'zelle') then y.tipo = 'activo'
                               else true end
                      and not exists (select 1 from puente_en_banco n
                                       where n.origen = 'no' and n.suelto_el is null and n.recibo_id = z.id and n.movimiento_id = y.id)) as pendiente,
           z.cands
      from (select q.id, q.total, q.fecha, q.proyecto_id, q.obra, q.co, q.cuenta, q.proveedor, q.dice_u4, q.u4, q.metodo,
                   jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                               'movimiento', q.mov, 'fecha', q.mov_fecha, 'descripcion', q.descripcion, 'numero', q.numero,
                               'asiento', q.asiento_id, 'monto', -q.total, 'igual', coalesce((q.ig->>'igual')::boolean, false),
                               'difs', coalesce(q.ig->'difs', '[]'::jsonb), 'n_gastos', q.n_gastos, 'mes_abierto', q.mes_abierto,
                               'conciliada', q.conciliada, 'abre', case when not q.mes_abierto then q.abre end,
                               'nombra', q.nombra, 'no_compra', q.no_compra, 'compra', q.compra, 'suyo', q.suyo,
                               'gasto', jsonb_strip_nulls(jsonb_build_object('obra', q.obra, 'co', q.co, 'cuenta', q.cuenta)),
                               'registrado', jsonb_strip_nulls(jsonb_build_object(
                                               'obra', (select pr.nombre from proyectos pr where pr.id = q.ig->'linea'->>'proyecto_id'),
                                               'proyecto_id', q.ig->'linea'->>'proyecto_id', 'co', q.ig->'linea'->>'co',
                                               'cuenta', q.ig->'linea'->>'cuenta'))))
                             order by q.mov_fecha, q.mov) as cands
              from marc q
             group by q.id, q.total, q.fecha, q.proyecto_id, q.obra, q.co, q.cuenta, q.proveedor, q.dice_u4, q.u4, q.metodo) z
     order by z.fecha, z.id
  loop
    -- 1. cuadra además con un cargo PENDIENTE: se pregunta allí, en la tarjeta de ese cargo
    continue when e.pendiente;
    -- (el alcance: solo lo pedido)
    continue when v_rs is not null and not (v_rs @> to_jsonb(e.id) or v_rs ? e.id::text);
    continue when v_ms is not null and not exists (select 1 from jsonb_array_elements(e.cands) t where v_ms ? (t->>'movimiento'));
    -- (C-F47) la factura entera de unas partes que suman ese mismo cargo: se pregunta una vez, con las partes
    if exists (select 1 from jsonb_array_elements(v_sum) z where z->'entero' = to_jsonb(e.id) and e.cands @> jsonb_build_array(jsonb_build_object('movimiento', z->>'mov'))) then
      v_ents := v_ents || jsonb_build_object(e.id::text, true);
      continue;
    end if;
    v_n := jsonb_array_length(e.cands);
    c0 := e.cands->0;
    v_por := case
      when v_n > 1 then 'dos_cargos'
      -- (2-ene-2027, C-F64) ese registro es parte de la empresa y parte de Edgar: el gasto entra entero, y cambiarlo le quitaría su parte
      when c0 ? 'suyo' then 'compartido'
      when (c0->>'n_gastos')::int > 1 then 'dos_gastos'
      when not (c0->>'igual')::boolean
        then case when c0->'difs' ? 'partido' then 'partido' when c0->'difs' ? 'cuenta' then 'otra_cuenta'
                  when c0->'difs' ? 'obra' then 'otra_obra' else 'otro_co' end
      -- (24-dic) las mismas razones, en el mismo orden, que las del cargo pendiente
      when e.fecha > (c0->>'fecha')::date or e.fecha > (c0->>'compra')::date + 1 then 'fecha_despues'
      when c0 ? 'no_compra' then 'no_es_compra'
      when not coalesce((c0->>'nombra')::boolean, false) then 'sin_respaldo'
      when not (c0->>'mes_abierto')::boolean then 'mes_cerrado'
      when (c0->>'conciliada')::boolean then 'conciliada'
      when not v_enc then 'apagado' end;
    if v_por is null then
      v_unir := v_unir || jsonb_build_object(
        'recibo', e.id, 'movimiento', c0->>'movimiento', 'asiento', c0->>'asiento', 'fecha', c0->>'fecha', 'monto', -e.total,
        'descripcion', c0->>'descripcion', 'obra', e.obra,
        'texto', format('Gasto%s que anotaste en Operaciones el %s (%s): es el cargo del %s que ya estaba registrado. No moví el libro; '
                        'si subes su foto queda como comprobante.', coalesce(' de ' || e.proveedor, ''), fn_bandeja_dia(e.fecha), e.obra,
                        fn_bandeja_dia((c0->>'fecha')::date)));
      continue;
    end if;
    v_g := format('El gasto%s por %s que anotaste en Operaciones el %s (%s)', coalesce(' de ' || e.proveedor, ''), fn_bandeja_usd(e.total),
                  fn_bandeja_dia(e.fecha), e.obra);
    v_p := format(' parece el cargo del %s que ya registraste', fn_bandeja_dia((c0->>'fecha')::date));
    -- (24-dic) LOS DOS NOMBRES, si no se puede asegurar que sean el mismo (la misma frase que la tarjeta del cargo), y qué es el cargo
    -- si no es una compra: con el primer motivo que sea, se dice
    v_nom := concat_ws('; ',
               case when v_por <> 'dos_cargos' and not coalesce((c0->>'nombra')::boolean, false)
                    then case when e.proveedor is null then format('el gasto no dice en qué comercio fue, y el banco escribe «%s»', btrim(coalesce(c0->>'descripcion', '')))
                              else format('el gasto dice «%s» y el banco escribe «%s», y no puedo asegurar que sea el mismo comercio',
                                          left(e.proveedor, 60), btrim(coalesce(c0->>'descripcion', ''))) end end,
               case when v_por <> 'dos_cargos' and c0 ? 'no_compra' then format('el banco dice que ese cargo es %s, no una compra', c0->>'no_compra') end);
    -- (los botones de siempre, de UN candidato)
    v_si := jsonb_build_object('boton', 'Sí, es este', 'op', jsonb_build_object('une', true),
                               'movimientos', jsonb_build_array(c0->>'movimiento'));
    v_todos := (select jsonb_agg(t->>'movimiento') from jsonb_array_elements(e.cands) t);
    v_nob := jsonb_build_object('boton', 'Son dos compras', 'op', jsonb_build_object('no', true), 'movimientos', v_todos,
                                'pide_motivo', true, 'confirma', c_no);
    v_cf := format('Voy a deshacer el registro de ese cargo y a registrarlo otra vez con lo del gasto (%s, «%s»). Lo de antes queda '
                   'anulado y escrito.', e.obra || coalesce(', ' || fn_bandeja_co(e.co), ''), fn_bandeja_cuenta_llana(e.cuenta));
    -- (23-dic, revisión) CON EL MES DE ESE CARGO CERRADO, lo deshecho y el registro nuevo llevan la fecha del primer día abierto:
    -- se dice antes de tocar (antes la confirmación no lo decía)
    v_corr := jsonb_build_object(
      'boton', 'Vale lo del gasto: corrige el registro', 'op', jsonb_build_object('corrige', 'registro'),
      'movimientos', jsonb_build_array(c0->>'movimiento'),
      'confirma', v_cf || case when c0->>'abre' is not null then format(c_cerr, fn_bandeja_dia((c0->>'abre')::date)) else '' end);
    -- (lo que difiere, dicho: la obra, el CO, la cuenta)
    v_fo := case when c0->'registrado'->>'obra' is null then format('el gasto dice %s y el registro no tiene obra', e.obra)
                 else format('el gasto dice %s y el registro dice %s', e.obra, c0->'registrado'->>'obra') end;
    v_fc := case when e.co is null then format('el gasto no tiene CO y el registro dice el %s', fn_bandeja_co(c0->'registrado'->>'co'))
                 when c0->'registrado'->>'co' is null then format('el gasto dice el %s y el registro no tiene CO', fn_bandeja_co(e.co))
                 else format('el gasto dice el %s y el registro dice el %s', fn_bandeja_co(e.co), fn_bandeja_co(c0->'registrado'->>'co')) end;
    v_fk := format('el gasto es de «%s» y el registro fue a «%s»', fn_bandeja_cuenta_llana(e.cuenta),
                   fn_bandeja_cuenta_llana(c0->'registrado'->>'cuenta'));
    -- («cambia el gasto»: solo si lo único que difiere es la obra o el CO, y el registro tiene una obra dada de alta)
    v_gasto := case when v_por in ('otra_obra', 'otro_co') and c0->'registrado'->>'obra' is not null
                         and lower(c0->'registrado'->>'proyecto_id') not in ('sin_asignar', 'sin asignar')
                    then jsonb_build_object(
                           'boton', 'Vale lo registrado: cambia el gasto', 'op', jsonb_build_object('corrige', 'gasto'),
                           'movimientos', jsonb_build_array(c0->>'movimiento'),
                           'confirma', concat_ws(' y ',
                                         case when c0->'difs' ? 'obra'
                                              then format('Voy a cambiar la obra del gasto en Operaciones a %s', c0->'registrado'->>'obra') end,
                                         case when c0->'difs' ? 'co'
                                              then case when c0->'difs' ? 'obra' then '' else 'Voy ' end
                                                   || case when c0->'registrado'->>'co' is null then 'a quitarle el CO'
                                                           else format('a ponerle el %s', fn_bandeja_co(c0->'registrado'->>'co')) end
                                                   || case when c0->'difs' ? 'obra' then '' else ' al gasto en Operaciones' end end)
                                       || '. El libro no se toca.') end;
    if v_por = 'dos_cargos' then
      v_txt := v_g || format(' cuadra con %s cargos que ya registraste (%s). ¿Cuál es?',
                             case v_n when 2 then 'dos' when 3 then 'tres' else v_n::text end,
                             (select string_agg('el del ' || fn_bandeja_dia((t.c->>'fecha')::date),
                                                case when t.n = v_n then ' y ' else ', ' end order by t.n)
                                from jsonb_array_elements(e.cands) with ordinality as t(c, n)));
      -- (un botón por cargo: su día y cómo lo escribe el banco; si dos se llaman igual, «1.º» y «2.º», por su orden)
      select jsonb_agg(case when (q.c->>'igual')::boolean
                            then jsonb_build_object('boton', q.et, 'op', jsonb_build_object('une', true),
                                                    'movimientos', jsonb_build_array(q.c->>'movimiento'))
                            else jsonb_build_object('boton', q.et || ' (corrige su registro)',
                                                    'op', jsonb_build_object('corrige', 'registro'),
                                                    'movimientos', jsonb_build_array(q.c->>'movimiento'),
                                                    'confirma', v_cf || case when q.c->>'abre' is not null
                                                                             then format(c_cerr, fn_bandeja_dia((q.c->>'abre')::date))
                                                                             else '' end) end order by q.n)
        into v_bot
        from (select t.c, t.n,
                     w.et || case when count(*) over (partition by w.et) > 1
                                  then format(' · %s.º', row_number() over (partition by w.et order by t.n)) else '' end as et
                from jsonb_array_elements(e.cands) with ordinality as t(c, n)
               cross join lateral (select format('El del %s · %s', fn_bandeja_dia((t.c->>'fecha')::date),
                                                 btrim(left(coalesce(t.c->>'descripcion', ''), 22))) as et) w
               -- (C-F64: el que es parte de Edgar no se cambia por el gasto; se dice abajo)
               where t.n <= 4 and not (t.c ? 'suyo')) q;
      v_txt := v_txt || coalesce((select string_agg(format(' Ojo: el del %s lo registraste parte de la empresa y parte tuyo (%s tuyos). Si es ese, anula este '
                                                           'gasto en Operaciones y deja el reparto como está: no lo cambio desde aquí, porque se quitaría tu parte.',
                                                           fn_bandeja_dia((t.c->>'fecha')::date), fn_bandeja_usd((t.c->>'suyo')::numeric)), '' order by t.n)
                                    from jsonb_array_elements(e.cands) with ordinality as t(c, n) where t.c ? 'suyo'), '');
      v_bot := coalesce(v_bot, '[]'::jsonb) || (v_nob || jsonb_build_object('boton', 'Ninguno: son otras compras'));
    elsif v_por = 'compartido' then
      v_txt := v_g || v_p || format(' parte de la empresa y parte tuyo (%s tuyos). Si es la misma compra, anula este gasto en Operaciones y deja el reparto '
                                    'como está: no lo cambio desde aquí, porque el gasto entra entero como de la empresa y se quitaría tu parte. Si todo era de la '
                                    'empresa, avisa a quien te lleva la app.', fn_bandeja_usd((c0->>'suyo')::numeric));
      v_bot := jsonb_build_array(v_nob);
    elsif v_por = 'dos_gastos' then
      v_txt := v_g || v_p || ', y anotaste otro gasto por ese monto que también cuadra con él. ¿Es este?';
      v_bot := jsonb_build_array(case when (c0->>'igual')::boolean then v_si else v_corr end, v_nob);
    elsif v_por = 'partido' then
      v_txt := v_g || v_p || ', pero ese registro está repartido entre varias obras o cuentas.';
      v_bot := jsonb_build_array(v_corr, v_nob);
    elsif v_por = 'otra_cuenta' then
      v_txt := v_g || v_p || ', pero ' || v_fk
               || case when c0->'difs' ? 'obra' then '; además, ' || v_fo when c0->'difs' ? 'co' then '; además, ' || v_fc else '' end || '.';
      v_bot := jsonb_build_array(v_corr, v_nob);
    elsif v_por = 'otra_obra' then
      v_txt := v_g || v_p || ', pero ' || v_fo || case when c0->'difs' ? 'co' then '; además, ' || v_fc else '' end || '.';
      v_bot := jsonb_build_array(v_corr) || coalesce(jsonb_build_array(v_gasto), '[]'::jsonb) || jsonb_build_array(v_nob);
    elsif v_por = 'otro_co' then
      v_txt := v_g || v_p || ', pero ' || v_fc || '.';
      v_bot := jsonb_build_array(v_corr) || coalesce(jsonb_build_array(v_gasto), '[]'::jsonb) || jsonb_build_array(v_nob);
    else
      v_txt := v_g || v_p
               || case v_por when 'mes_cerrado' then ' (su mes ya está cerrado: unirlo no mueve el libro)'
                             when 'conciliada' then ' (esa cuenta ya está conciliada: unirlo no mueve el libro)'
                             when 'fecha_despues' then case when c0 ? 'compra' and e.fecha > (c0->>'compra')::date
                                                              then format(' (el gasto tiene fecha del %s y el banco dice que la compra fue el %s)',
                                                                          fn_bandeja_dia(e.fecha), fn_bandeja_dia((c0->>'compra')::date))
                                                            else ' (el gasto tiene fecha posterior al cargo)' end
                             else '' end
               || case when v_por in ('no_es_compra', 'sin_respaldo') then ', pero ' || v_nom || '. ¿Es la misma compra?' else '. ¿Es este?' end;
      v_bot := jsonb_build_array(v_si, v_nob);
    end if;
    -- (24-dic) con otro motivo por delante, los dos nombres se dicen igual
    if v_por not in ('no_es_compra', 'sin_respaldo') and v_nom <> '' then
      v_txt := v_txt || ' Ojo: ' || v_nom || '.';
    end if;
    v_av := v_av || jsonb_strip_nulls(jsonb_build_object(
      'recibo', e.id, 'por', v_por, 'texto', v_txt, 'fecha', e.fecha, 'total', e.total, 'proveedor', e.proveedor, 'obra', e.obra,
      'candidatos', (select jsonb_agg(t - 'n_gastos' - 'mes_abierto' - 'conciliada' - 'asiento' - 'monto' - 'abre' - 'nombra' - 'no_compra' - 'compra' - 'suyo') from jsonb_array_elements(e.cands) t),
      'botones', v_bot));
  end loop;
  -- (C-F47) EL CARGO YA REGISTRADO A MANO QUE ES LA SUMA DE VARIOS GASTOS (sin foto, con foto esperando, o ya en el libro por su
  -- recibo): se pregunta con un toque. «Sí» deshace aquel registro y lo pone otra vez con sus gastos, repartido por obra
  for e in
    select s.movimiento, mb.fecha, mb.monto, mb.descripcion, mb.desc_norm, a.numero, jsonb_agg(s.partes order by s.n) as sumas, jsonb_agg(to_jsonb(s.entero) order by s.n) as enteros,
           bool_or(s.otro) as otro, k.tipo, max(fn_bandeja_parte_suya(a.id)) as suyo,
           (select min(pa.desde) from periodos pa
             where pa.tipo = 'mes' and pa.estado = 'abierto' and pa.desde > a.fecha_contable
               and not exists (select 1 from periodos pe where pe.tipo = 'mes' and pe.estado = 'abierto' and a.fecha_contable between pe.desde and pe.hasta)) as abre
      from (select (z.v->>'mov')::uuid as movimiento, (z.v->>'reg')::uuid as registrado, z.v->'partes' as partes, (z.v->>'otro')::boolean as otro,
                   (z.v->>'entero')::bigint as entero, z.n
              from jsonb_array_elements(v_sum) with ordinality z(v, n)) s
      join movimientos_banco mb on mb.id = s.movimiento
      join asientos a on a.id = s.registrado
      join cuentas k on k.codigo = mb.cuenta
     group by s.movimiento, mb.fecha, mb.monto, mb.descripcion, mb.desc_norm, a.numero, a.fecha_contable, k.tipo
     order by mb.fecha, s.movimiento
  loop
    -- (la misma foto en varios recibos que YA están en el libro: c6 lo pregunta arriba con su botón —«Es su recibo, repartido entre…»—, y al
    -- deshacer el registro el banco los casaría solo. Una sola pregunta, la que tiene el botón que funciona)
    continue when exists (select 1 from movimientos_banco q,
                                        jsonb_array_elements(case when jsonb_typeof(q.propuesta->'opciones') = 'array' then q.propuesta->'opciones' else '[]'::jsonb end) o
                           where q.id = e.movimiento and q.propuesta->>'motivo' = 'llego_su_ticket' and o->>'llamar' = 'fn_banco_casar_con');
    -- (las maneras que se enseñan —de la tienda que el banco nombra, si las hay de varias—, sus gastos, y la factura entera si la hay)
    select min(z.van), max(z.partes::text) filter (where z.k = 1), (array_agg(z.todos))[1], min((e.enteros->>(z.n - 1))::bigint), jsonb_agg(z.tiendas)->0
      into v_van, x, v_tod, v_entero, v_tds
      from fn_bandeja_suma_maneras(e.sumas, e.desc_norm) z;
    continue when v_rs is not null and not exists (select 1 from jsonb_array_elements(v_tod) y where v_rs @> jsonb_build_array(y))
                                   and not coalesce(v_rs @> to_jsonb(v_entero), false);
    -- (la entera, si también cuadra con ese cargo y nada de esa factura ha entrado: sale como otra respuesta)
    v_ent := case when v_ents ? v_entero::text then v_entero end;
    v_ya := (select count(*) from jsonb_array_elements(x) y where y ? 'libro');
    select string_agg(fn_bandeja_suma_parte(y), ' y ' order by n) filter (where n <= 2)
           || case when count(*) > 2 then format(' y %s más', count(*) - 2) else '' end
      into v_g from jsonb_array_elements(x) with ordinality q(y, n);
    v_nom := coalesce((select string_agg(case when t.z is null then 'sin el nombre de la tienda' else 'de «' || t.z || '»' end, ' o ' order by t.n) from jsonb_array_elements_text(v_tds) with ordinality t(z, n)),
                      'sin el nombre de la tienda');
    -- (lo que la puerta del banco preguntaría al registrarlo otra vez: los otros recibos de esa tienda, con otro total. Se dicen aquí, y el
    -- «Sí», con eso a la vista, es la respuesta: viajan en otros_recibos)
    v_otr := fn_bandeja_otros_recibos(e.movimiento);
    v_txt := case when v_van > 1
                  then format('Hay %s maneras de sumar %s con los gastos %s que anotaste en Operaciones: justo el cargo del %s que ya registraste a mano, sin ellos.',
                              v_van, fn_bandeja_usd(abs(e.monto)), v_nom, fn_bandeja_dia(e.fecha))
                  else format('%s gastos %s que anotaste en Operaciones (%s) suman %s: justo el cargo del %s que ya registraste a mano, sin ellos.',
                              case jsonb_array_length(x) when 2 then 'Dos' when 3 then 'Tres' else jsonb_array_length(x)::text end,
                              v_nom, v_g, fn_bandeja_usd(abs(e.monto)), fn_bandeja_dia(e.fecha)) end
             || case when v_ya > 0
                         then format(' %s ya entró además por su recibo: ese dinero está dos veces en el libro hasta que me digas.',
                                     case when v_ya = jsonb_array_length(x) then 'Todo eso' when v_ya = 1 then 'Uno' else v_ya::text end) else '' end
             || case when v_ent is null and v_van > 6 then ' Aquí van 6: si la tuya no está, déjalo así y avisa a quien te lleva la app. No cambies ni borres gastos que están bien.' else '' end
             || case when v_ent is not null then format(' Y esa misma factura la anotaste además entera (%s): parece una sola compra.', fn_bandeja_usd(abs(e.monto)))
                     when v_entero is not null then format(' Ojo: esa factura está anotada además entera (el gasto %s): si es la misma compra, anúlalo en Operaciones.', v_entero)
                     else '' end
             || case when coalesce(e.otro, false) then format(' Ojo: hay otro cargo de %s por esos días, y pueden ser de aquel.', fn_bandeja_usd(abs(e.monto))) else '' end
             || case when fn_bandeja_recibo_nombra(x->0->>'proveedor', e.desc_norm) then ''
                     when jsonb_array_length(v_tds) > 1 then format(' Ojo: el banco escribe «%s», y no puedo asegurar que sea ninguna de esas tiendas.', btrim(coalesce(e.descripcion, '')))
                     else format(' Ojo: el banco escribe «%s», y no puedo asegurar que sea el mismo comercio.', btrim(coalesce(e.descripcion, ''))) end
             || coalesce(' Hay además ' || fn_bandeja_otros_llano(v_otr, v_tod || case when v_entero is not null then to_jsonb(array[v_entero]) else '[]'::jsonb end)
                         || ': si dices que sí, aquello es otra compra y sigue esperando su cargo.', '')
             -- (la pregunta, lo último: detrás van los botones)
             || case when e.suyo is not null
                     -- (2-ene-2027, C-F64) parte de Edgar: esos gastos entran enteros, y su parte se perdería
                     then format(' Pero ese cargo lo registraste parte de la empresa y parte tuyo (%s tuyos): no lo cambio desde aquí, porque esos gastos entran '
                                 'enteros como de la empresa y se quitaría tu parte. Si son la misma compra, anula esos gastos en Operaciones y deja el reparto como '
                                 'está. Si todo era de la empresa, avisa a quien te lleva la app.', fn_bandeja_usd(e.suyo))
                     when v_ent is not null then ' ¿Cuál vale?' when v_van > 1 then ' ¿Cuáles son?' else ' ¿Son esos?' end;
    select jsonb_agg(jsonb_build_object(
             'boton', case when v_ent is not null and c.van = 1 then case when c.obras < c.cuantos then 'Sus partes, una por una' else 'Sus partes, cada una a su obra' end
                           when c.van = 1 then 'Sí, son esos gastos' else 'Son ' || c.boton end,
             'op', jsonb_strip_nulls(jsonb_build_object('corrige', 'registro', 'recibos', c.ids, 'visto', c.huella,
                     'otros_recibos', (select jsonb_agg(t->'recibo') from jsonb_array_elements(v_otr) t where not (c.ids @> jsonb_build_array(t->'recibo'))))),
             'movimientos', jsonb_build_array(e.movimiento),
             'confirma', format('Voy a deshacer el registro de ese cargo y a registrarlo otra vez con %s: %s. %s. Lo de antes queda anulado y escrito.%s',
                                case when c.cuantos = 2 then 'esos dos gastos' else 'esos ' || c.cuantos || ' gastos' end, c.cada,
                                case when c.obras = c.cuantos then 'Cada uno a su obra' when c.obras > 0 then 'Cada uno a su cuenta, y a su obra el que la lleva' else 'Cada uno a su cuenta, sin obra' end,
                                case when c.ya > 0 then ' Lo que ya entró por su recibo se queda como está.' else '' end) || case when e.abre is not null then format(c_cerr, fn_bandeja_dia(e.abre)) else '' end) order by c.n)
      into v_bot
      from (select z.n, z.boton, z.van, i.*
              from fn_bandeja_suma_maneras(e.sumas, e.desc_norm) z
              cross join lateral (select jsonb_agg(y->'recibo') as ids, count(*) filter (where y ? 'libro') as ya, count(*) as cuantos, fn_bandeja_suma_huella(z.partes) as huella,
                                         -- (uno a uno, todos: es lo que se lee antes de confirmar)
                                         string_agg(fn_bandeja_suma_parte(y), '; ' order by q.i) as cada, count(*) filter (where k.regla_obra is distinct from 'prohibida') as obras
                                    from jsonb_array_elements(z.partes) with ordinality q(y, i) left join cuentas k on k.codigo = y->>'cuenta') i
             where z.k <= 6) c;
    if e.suyo is not null then
      v_bot := '[]'::jsonb;
    elsif v_ent is not null then
      v_bot := v_bot || jsonb_build_array(jsonb_build_object(
        'boton', 'La factura entera', 'op', jsonb_strip_nulls(jsonb_build_object('corrige', 'registro', 'otros_recibos', (select jsonb_agg(t->'recibo') from jsonb_array_elements(v_otr) t where t->'recibo' <> to_jsonb(v_ent)))),
        'movimientos', jsonb_build_array(e.movimiento),
        'confirma', 'Voy a dejar ese cargo con el gasto de la factura entera, en su obra. Si el registro dice otra cosa, lo deshago y lo pongo otra vez; lo de antes '
                    'queda anulado y escrito. Las partes no entran: anúlalas en Operaciones.' || case when e.abre is not null then format(c_cerr, fn_bandeja_dia(e.abre)) else '' end));
    end if;
    -- (QUÉ PASA CON ESOS GASTOS SI DICE QUE NO: no es lo mismo el que ya está en el libro, el que entra ahora mismo —su foto está y solo
    -- lo paraba esta pregunta— y el que espera su foto o un dato)
    select case when count(*) filter (where z.libro) = count(*) then 'y esos gastos también: ya están en el libro, cada uno con su recibo'
                when count(*) filter (where z.ahora) = count(*) then 'y esos gastos entran ahora al libro, aparte'
                when count(*) filter (where z.espera) = count(*) then 'y esos gastos entran al libro aparte, cuando tengan su foto'
                else 'y esos gastos cuentan aparte: ' || concat_ws('; ', case when bool_or(z.libro) then 'lo que ya está en el libro se queda' end, case when bool_or(z.ahora) then 'lo que tiene su foto entra ahora' end,
                                                                   case when bool_or(z.espera) then 'lo que no tiene foto entra cuando la tenga' end, case when bool_or(z.falta) then 'a lo que le falta un dato, cuando lo completes en Operaciones' end) end
      into v_cf
      from (select c.id, c.libro, not c.libro and d.codigo is not distinct from 'en_suma' as ahora, not c.libro and c.sin_foto as espera,
                   not c.libro and not c.sin_foto and d.codigo is distinct from 'en_suma' as falta
              from (select distinct (y->>'recibo') as id, y ? 'libro' as libro, not coalesce((y->>'foto')::boolean, false) as sin_foto
                      from jsonb_array_elements(e.sumas) g, jsonb_array_elements(g) y where v_tod @> jsonb_build_array(y->'recibo')) c
              left join puente_documentos d on d.tabla = 'recibos' and d.documento_id = c.id) z;
    v_av := v_av || jsonb_build_object(
      'recibo', coalesce(to_jsonb(v_ent), x->0->'recibo'), 'por', 'suma', 'texto', v_txt, 'fecha', e.fecha, 'total', abs(e.monto), 'proveedor', x->0->>'proveedor',
      'obra', (select string_agg(distinct y->>'obra', ', ') from jsonb_array_elements(x) y),
      'candidatos', jsonb_build_array(jsonb_build_object('movimiento', e.movimiento, 'fecha', e.fecha, 'descripcion', e.descripcion, 'numero', e.numero)),
      'botones', v_bot || jsonb_build_array(jsonb_build_object(
        'boton', 'No, son otras compras', 'movimientos', jsonb_build_array(e.movimiento), 'pide_motivo', true,
        'op', jsonb_build_object('no', true, 'recibos', v_tod || case when v_entero is not null then to_jsonb(array[v_entero]) else '[]'::jsonb end),
        'confirma', format('El registro del cargo se queda como está, %s. Escribe por qué.', v_cf))));
  end loop;
  return jsonb_build_object('unir', v_unir, 'avisos', v_av);
end $$;
$mx_l02$;
  execute $mx_l02$
revoke execute on function public.fn_bandeja_en_banco(jsonb) from public, anon, service_role;
$mx_l02$;
  execute $mx_l02$
grant  execute on function public.fn_bandeja_en_banco(jsonb) to authenticated;
$mx_l02$;
  execute $mx_l02$
comment on function public.fn_bandeja_en_banco(jsonb) is 'c17: (C-F44) LA REGLA del gasto de Operaciones sin foto cuyo cargo YA estaba registrado, calculada en el momento: {unir (los pares que se unen solos: un solo par, dicen lo mismo, el banco nombra al proveedor del gasto, es una compra, el gasto no es de después, mes abierto, sin conciliar y «entra solo» encendido), avisos (uno por gasto, con su motivo, su texto, sus candidatos y sus botones)}. p {recibos, movimientos} limita lo que devuelve. Solo lee. (C-F47) Y un aviso (por: suma) por cada cargo registrado a mano que es la suma de varios gastos.';
$mx_l02$;

  v_paso := 'fn_bandeja_unir(uuid,bigint,jsonb)';
  execute $mx_l02$
create or replace function public.fn_bandeja_unir(p_mov uuid, p_recibo bigint, p_op jsonb) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  c_regla  constant text := '^(MX[0-9A-Z]+|22023|22007|23514)$';
  op       jsonb := case when jsonb_typeof(p_op) = 'object' then p_op else '{}'::jsonb end;
  v_quien  uuid;
  v_mot    text := nullif(btrim(coalesce(op->>'motivo', '')), '');
  v_que    text;
  v_n      int;
  m        movimientos_banco;
  h        bandeja_hechos;
  v_res    jsonb;
  v_ig     jsonb;
  v_txt    text;
  v_obra   text;
  v_por    text;
  v_cod    text;
  v_num    text;
  v_otro   uuid;
  v_r      bigint;
  v_h2     uuid;
  v_cada   text;
  v_sum    jsonb;
  v_ids    bigint[];
begin
  v_quien := fn_bandeja_quien();
  if op->'distintas' = 'true'::jsonb and p_recibo is not null then
    -- (C-F47) «SON GASTOS DISTINTOS». Los de esa factura, HOY: si no son los que se enseñaron, no se anota nada
    select array_agg(distinct x.id order by x.id) into v_ids from fn_puentes_factura_partes(p_recibo) f cross join lateral (values (f.entero), (f.parte)) x(id);
    if v_ids is null or op ? 'recibos' and to_jsonb(v_ids) is distinct from (select jsonb_agg(z order by (z#>>'{}')::bigint) from jsonb_array_elements(op->'recibos') z) then
      return jsonb_build_object('hecho', false, 'movimiento_id', p_mov, 'recibo', p_recibo,
                                'por_que', 'Esos gastos cambiaron en Operaciones después de que abriste esta pregunta, o ya la contestaste. No anoté nada: mírala otra vez.');
    end if;
    v_sum := (select jsonb_agg(d.documento_id) from puente_documentos d
               where d.tabla = 'recibos' and d.documento_id = any (v_ids::text[]) and d.estado = 'pendiente' and d.codigo = 'duplicado');
    begin
      v_res := fn_puentes_confirmar('recibos', p_recibo, 'partes', coalesce(v_mot, 'El dueño dijo en la Bandeja que son gastos distintos'));
    exception when others then
      if sqlstate !~ c_regla then
        raise;
      end if;
      return jsonb_build_object('hecho', false, 'movimiento_id', p_mov, 'recibo', p_recibo, 'por_que', sqlerrm);
    end;
    -- (y el que espera por ser IGUAL a otro de ellos —el mismo número y el mismo total—: acaba de decir que ese también es otra compra. Si
    -- tiene la misma foto, o es igual además a uno de fuera, sigue esperando: de eso no dijo nada)
    for v_r in select r.id from puente_documentos d join recibos r on r.id::text = d.documento_id
                where d.tabla = 'recibos' and d.estado = 'pendiente' and d.codigo = 'duplicado' and r.id = any (v_ids)
                  and substring(d.motivo from '^Parece el mismo gasto que el recibo (-?[0-9]{1,18}): el mismo ticket ')::bigint = any (v_ids)
                  and not exists (select 1 from recibos o
                                   where o.id <> all (v_ids) and o.estado is distinct from 'anulado' and round(o.total, 2) = round(r.total, 2)
                                     and regexp_replace(lower(o.num_recibo), '[^0-9a-z]', '', 'g') = regexp_replace(lower(r.num_recibo), '[^0-9a-z]', '', 'g'))
                order by 1 loop
      begin
        perform fn_puentes_confirmar('recibos', v_r, 'duplicado', coalesce(v_mot, 'El dueño dijo en la Bandeja que son gastos distintos'));
      exception when others then
        if sqlstate !~ c_regla then
          raise;
        end if;
      end;
    end loop;
    -- (y los cargos que esperan por el monto de uno de ellos, o de todos juntos, se miran otra vez: su tarjeta decía que faltaba esto)
    for v_otro in select mb.id from movimientos_banco mb
                   where mb.estado = 'pendiente'
                     and (mb.monto in (select -round(r.total, 2) from recibos r where r.id = any (v_ids))
                          or mb.monto = (select -sum(round(r.total, 2)) from recibos r where r.id = any (v_ids)))
                   order by mb.fecha desc, mb.id limit 12 loop
      begin
        perform fn_banco_casar(v_otro);
      exception when others then
        if sqlstate !~ c_regla then
          raise;
        end if;
      end;
    end loop;
    -- (los que esperaban por eso: los que entraron, y los que esperan todavía por otra cosa)
    select format('Anotado: son %s gastos distintos.', cardinality(v_ids))
           || coalesce(' ' || case when count(*) filter (where d.codigo is null) = 1 then 'Ya entró al libro el que esperaba' else 'Ya entraron al libro los que esperaban' end
                       || ' (' || string_agg(fn_bandeja_usd(r.total), ' y ' order by r.id) filter (where d.codigo is null) || ').', '')
           || coalesce(' Falta por entrar ' || string_agg(fn_bandeja_usd(r.total), ' y ' order by r.id) filter (where d.codigo is not null)
                       || case when bool_or(d.codigo = 'en_suma') then ': te lo pregunto arriba.' else ': le falta algo, míralo en Operaciones.' end, '')
      into v_txt
      from recibos r left join puente_documentos d on d.tabla = 'recibos' and d.documento_id = r.id::text and d.estado <> 'contabilizado'
     where v_sum ? r.id::text and r.id = any (v_ids);
    return jsonb_build_object('hecho', true, 'que', 'distintas', 'movimiento_id', p_mov, 'recibo', p_recibo, 'texto', v_txt);
  end if;
  if p_mov is null or p_recibo is null then
    raise exception using errcode = '22023', message = 'Falta el gasto o el cargo.';
  end if;
  select count(*), min(k) into v_n, v_que from jsonb_object_keys(op) k where k in ('une', 'separa', 'no', 'quita_no', 'corrige');
  if v_n <> 1
     or (v_que <> 'corrige' and op->v_que is distinct from 'true'::jsonb)
     or (v_que = 'corrige' and coalesce(op->>'corrige', '') not in ('registro', 'gasto')) then
    raise exception using errcode = '22023', message = 'Di UNA cosa: unir, separar, que son dos compras, quitar eso, o qué se corrige.';
  end if;
  if v_que = 'corrige' then
    v_que := 'corrige_' || (op->>'corrige');
  end if;
  if v_que in ('separa', 'no') and coalesce(length(v_mot), 0) < 3 then
    return jsonb_build_object('hecho', false, 'movimiento_id', p_mov, 'recibo', p_recibo, 'pide_motivo', true,
                              'por_que', 'Escribe por qué no son la misma compra (queda escrito).');
  end if;
  -- (el mismo candado de «Así es» y de «Deshacer»: dos toques a la vez sobre el mismo cargo, uno detrás del otro)
  perform pg_advisory_xact_lock(820261121, hashtext('bandeja:' || p_mov::text));
  begin
    if v_que = 'une' then
      v_res := fn_banco_casar_con(p_mov, jsonb_build_object('recibo', p_recibo, 'une', 'toque'), null);
      v_txt := 'Unido: el gasto queda con el cargo que ya estaba registrado. El libro no cambió.';
    elsif v_que = 'separa' then
      v_res := fn_banco_casar_con(p_mov, jsonb_build_object('recibo', p_recibo, 'separa', true), v_mot);
      v_txt := case when coalesce((v_res->'gasto'->>'entro')::boolean, false) then 'Separado: el gasto entró al libro como otra compra.'
                    when v_res->'gasto'->>'codigo' = 'sin_foto' then 'Separado: el gasto espera su foto.'
                    else 'Separado: el gasto vuelve a esperar (le falta algo para entrar al libro: míralo en Operaciones).' end;
    elsif v_que = 'no' then
      -- (C-F47: de una suma, el «no» es de cada uno de sus gastos con ese cargo)
      for v_r in select z::bigint from jsonb_array_elements_text(case when jsonb_typeof(op->'recibos') = 'array' then op->'recibos'
                                                                       else jsonb_build_array(p_recibo) end) z order by 1 loop
        -- (de dos o más a la vez, es la respuesta a la pregunta de su suma: c6 los deja con la misma hora)
        v_res := fn_banco_casar_con(p_mov, jsonb_build_object('recibo', v_r, 'no', true)
                                           || case when jsonb_typeof(op->'recibos') = 'array' and jsonb_array_length(op->'recibos') > 1 then '{"suma": true}'::jsonb else '{}'::jsonb end, v_mot);
      end loop;
      -- (C-F50: el cargo que esperaba por ese recibo se mira otra vez, y su tarjeta deja de preguntar por él)
      if exists (select 1 from movimientos_banco mm where mm.id = p_mov and mm.estado = 'pendiente') then
        perform fn_banco_casar(p_mov);
      end if;
      v_txt := case when op ? 'recibos' then 'Anotado: ese cargo no es la suma de esos gastos. No te lo pregunto otra vez.'
                    else 'Anotado: son dos compras. No los uno ni te lo pregunto otra vez.' end;
    elsif v_que = 'quita_no' then
      -- (C-F47) el «no» de una suma es UNA respuesta: se quita el de todos los gastos que se contestaron en ese mismo toque
      v_txt := 'Quitado: ya no está dicho que son dos compras.';
      for v_r in select n.recibo_id from puente_en_banco n
                  where n.movimiento_id = p_mov and n.origen = 'no' and n.suelto_el is null
                    and n.creado_el = (select n0.creado_el from puente_en_banco n0
                                        where n0.movimiento_id = p_mov and n0.recibo_id = p_recibo and n0.origen = 'no' and n0.suelto_el is null)
                    and n.recibo_id <> p_recibo
                  order by 1 loop
        perform fn_banco_casar_con(p_mov, jsonb_build_object('recibo', v_r, 'quita_no', true), null);
        v_txt := 'Quitado: ya no está dicho que esos gastos son otras compras.';
      end loop;
      v_res := fn_banco_casar_con(p_mov, jsonb_build_object('recibo', p_recibo, 'quita_no', true), null);
    else
      select * into m from movimientos_banco where id = p_mov;
      if m.id is null or m.estado <> 'casado' or m.casado_clase is distinct from 'clasificado' or m.asiento_id is null then
        raise exception using errcode = 'MX008', message = 'Ese cargo ya no está registrado como estaba: míralo otra vez.';
      end if;
      v_ig := fn_puentes_en_banco_igual(p_recibo, m.asiento_id);
      if v_ig is null then
        raise exception using errcode = 'MX008', message = 'Ese gasto de Operaciones ya no existe.';
      end if;
      -- (2-ene-2027, C-F64) EL REGISTRO ES PARTE DE LA EMPRESA Y PARTE DE EDGAR: los gastos entran enteros, y su parte se perdería
      if v_que = 'corrige_registro' and fn_bandeja_parte_suya(m.asiento_id) is not null then
        raise exception using errcode = 'MX008',
          message = format('Ese cargo lo registraste parte de la empresa y parte tuyo (%s tuyos): si lo cambio por lo del gasto, se quita tu parte. No cambié nada. '
                           'Si es la misma compra, anula el gasto en Operaciones y deja el reparto como está.', fn_bandeja_usd(fn_bandeja_parte_suya(m.asiento_id)));
      end if;
      if v_que = 'corrige_registro' and op ? 'recibos' then
        -- (C-F47) LO QUE SE ENSEÑÓ ES LO QUE HAY: los mismos gastos, con el mismo total, obra, CO y cuenta
        select s.partes into v_sum from fn_bandeja_suma(array[p_mov], null, true) s
         where (select jsonb_agg(y->'recibo' order by (y->>'recibo')::bigint) from jsonb_array_elements(s.partes) y)
               = (select jsonb_agg(z order by (z#>>'{}')::bigint) from jsonb_array_elements(op->'recibos') z);
        if v_sum is null or op ? 'visto' and op->>'visto' is distinct from fn_bandeja_suma_huella(v_sum) then
          raise exception using errcode = 'MX008',
            message = case when v_sum is null then 'Esos gastos de Operaciones ya no suman ese cargo (cambió alguno, o ya está con otro cargo). '
                           else 'Uno de esos gastos cambió en Operaciones después de que abriste esta pregunta. ' end || 'No cambié nada: mírala otra vez.';
        end if;
      end if;
      if v_que = 'corrige_registro' then
        -- (a su obra, los que la llevan: la gasolina entra a su cuenta, sin obra)
        v_cada := case when op ? 'recibos'
                            and exists (select 1 from recibos rc
                                          join mapeo_categoria_recibo mc on mc.categoria = lower(btrim(regexp_replace(coalesce(rc.categoria, ''), '[[:space:]]+', ' ', 'g')))
                                          join cuentas k on k.codigo = mc.cuenta and k.regla_obra = 'prohibida'
                                         where to_jsonb(rc.id) in (select t.a from jsonb_array_elements(op->'recibos') t(a)))
                       then 'cada uno en su cuenta, y en su obra el que la lleva' else 'cada uno en su obra' end;
        if coalesce((v_ig->>'igual')::boolean, false) and not (op ? 'recibos') then
          -- (ya dicen lo mismo: no hay nada que corregir, se unen)
          v_res := fn_banco_casar_con(p_mov, jsonb_build_object('recibo', p_recibo, 'une', 'toque'), null);
          v_txt := 'Unido: el gasto y el registro ya decían lo mismo. El libro no cambió.';
        elsif op ? 'recibos' and not exists (select 1 from recibos rc where to_jsonb(rc.id) in (select t.a from jsonb_array_elements(op->'recibos') t(a))
                                                                        and rc.contabilizado_en is null
                                                                        and not exists (select 1 from puente_documentos d where d.tabla = 'recibos' and d.documento_id = rc.id::text
                                                                                                                             and d.estado = 'pendiente' and d.codigo = 'en_suma')) then
          -- (C-F47) TODOS ESTÁN EN EL LIBRO, O CON SU FOTO Y LISTOS PARA ENTRAR (en_suma): el registro a mano se cambia por ellos, como «Es su
          -- recibo». Cada uno queda en el libro con su recibo, y sirve también con el mes cerrado o con la conciliación del banco ya confirmada.
          -- (24-dic, revisión) Al que tiene foto pero le falta un dato (los últimos 4 de su tarjeta) su puente no lo deja entrar: ese va por
          -- abajo, con lo del cargo, como desde la tarjeta. Antes contestaba con una orden para el SQL Editor
          v_res := fn_banco_casar_con(p_mov, jsonb_build_object('lineas', (select jsonb_agg(jsonb_build_object('recibo', t.a)) from jsonb_array_elements(op->'recibos') t(a))),
                                      coalesce(v_mot, 'Son los gastos de Operaciones que lo suman'));
          v_txt := format('Corregido: el cargo quedó con sus %s recibos, %s. Lo de antes quedó anulado y escrito.', jsonb_array_length(op->'recibos'), v_cada);
          select * into m from movimientos_banco where id = p_mov;
          perform set_config('mx_bandeja.escribe', 'bandeja_hechos', true);
          update bandeja_hechos set deshecho_el = now(), deshecho_por = v_quien, deshecho_motivo = 'Llegaron sus recibos: lo registrado se cambió por ellos'
           where movimiento_id = m.id and deshecho_el is null and asiento_id is distinct from m.asiento_id;
          insert into bandeja_hechos (id, movimiento_id, accion, datos, texto, fuente, solo, memoria_clave, monto, asiento_id, corrio, por)
          values (gen_random_uuid(), m.id, 'mano', jsonb_build_object('clase', m.casado_clase, 'recibos', op->'recibos'),
                  format('Son %s gastos que anotaste en Operaciones, con sus recibos: %s.', jsonb_array_length(op->'recibos'), fn_bandeja_usd(abs(m.monto))),
                  'recomendacion', false, fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque)->>'clave', m.monto, m.asiento_id, 'pantalla', v_quien)
          returning id into v_h2;
          perform set_config('mx_bandeja.escribe', '', true);
          v_res := v_res || jsonb_build_object('hecho_id', v_h2);
        elsif op ? 'recibos' and exists (select 1 from conciliaciones cc where cc.cuenta = m.cuenta and cc.estado = 'confirmada' and cc.tipo = 'normal' and cc.fecha_corte >= m.fecha) then
          -- (C-F47) ese mes ya está conciliado y a alguno le falta su foto: con todas las fotos no hay que reabrir nada
          raise exception using errcode = 'MX008',
            message = format('El banco de esas fechas ya está conciliado. Para cambiarlo sin reabrir la conciliación, completa antes en Operaciones lo que falta (%s) y '
                             'contéstalo otra vez aquí. No cambié nada.',
                             (select string_agg(format(case when rc.estado = 'sin_foto' then 'la foto del gasto de %s' else 'los datos del gasto de %s' end, fn_bandeja_usd(rc.total)), ' y ' order by rc.id)
                                from recibos rc
                               where rc.contabilizado_en is null and to_jsonb(rc.id) in (select t.a from jsonb_array_elements(op->'recibos') t(a))
                                 and not exists (select 1 from puente_documentos d where d.tabla = 'recibos' and d.documento_id = rc.id::text and d.estado = 'pendiente' and d.codigo = 'en_suma')));
        else
          v_mot := coalesce(v_mot, 'Lo corrijo con lo que dice su gasto de Operaciones');
          select x.* into h from bandeja_hechos x
           where x.movimiento_id = m.id and x.deshecho_el is null and x.asiento_id = m.asiento_id
           order by x.el desc limit 1;
          if h.id is not null then
            perform fn_bandeja_deshacer(h.id, v_mot, jsonb_build_object('deja_solo', false));
          else
            perform fn_banco_descasar(m.id, v_mot);
          end if;
          v_res := fn_bandeja_hacer(m.id, 'gasto', jsonb_strip_nulls(jsonb_build_object('recibo', p_recibo, 'recibos', op->'recibos', 'otros_recibos', op->'otros_recibos')),
                                    jsonb_build_object('fuente', 'recomendacion'));
          if not coalesce((v_res->>'hecho')::boolean, false) then
            -- (todo o nada: lo deshecho se queda como estaba)
            raise exception using errcode = 'MX008',
              message = case when v_res->>'por_que' like '%No registré nada: míralo otra vez%' then replace(v_res->>'por_que', 'No registré nada', 'No cambié nada')
                             else 'No pude registrarlo otra vez con lo del gasto, así que no cambié nada. '
                                  || coalesce(v_res->>'por_que', 'Mira ese cargo en Banco.') end;
          end if;
          if op ? 'recibos' then
            v_txt := format('Corregido: el cargo quedó registrado con sus %s gastos, %s. Lo de antes quedó anulado y escrito.',
                            jsonb_array_length(op->'recibos'), v_cada);
          else
          select p.nombre into v_obra from recibos r join proyectos p on p.id = btrim(r.proyecto_id) where r.id = p_recibo;
          v_txt := format('Corregido: el cargo quedó registrado con lo del gasto (%s, «%s»). Lo de antes quedó anulado y escrito.',
                          coalesce(v_obra, 'su obra'), fn_bandeja_cuenta_llana(v_ig->>'cuenta_gasto'));
          end if;
        end if;
      else
        if coalesce((v_ig->>'igual')::boolean, false) then
          v_res := fn_banco_casar_con(p_mov, jsonb_build_object('recibo', p_recibo, 'une', 'toque'), null);
          v_txt := 'Unido: el gasto y el registro ya decían lo mismo. El libro no cambió.';
        else
          if exists (select 1 from jsonb_array_elements_text(coalesce(v_ig->'difs', '[]'::jsonb)) t where t not in ('obra', 'co'))
             or jsonb_array_length(coalesce(v_ig->'difs', '[]'::jsonb)) = 0 then
            raise exception using errcode = 'MX008',
              message = 'El gasto y el registro de ese cargo no difieren solo en la obra: el gasto no se cambia desde aquí. Corrige el '
                        'registro, o di que son dos compras.';
          end if;
          select p.nombre into v_obra from proyectos p
           where p.id = v_ig->'linea'->>'proyecto_id' and lower(btrim(p.id)) not in ('sin_asignar', 'sin asignar');
          if v_obra is null then
            raise exception using errcode = 'MX008',
              message = 'El registro de ese cargo no tiene una obra dada de alta: no hay con qué cambiar el gasto. Corrige el registro, '
                        'o di que son dos compras.';
          end if;
          -- (el gasto es de Operaciones: lo cambia el dueño, con su permiso de siempre sobre los recibos; el libro no se toca)
          update recibos set proyecto_id = v_ig->'linea'->>'proyecto_id', co = nullif(btrim(coalesce(v_ig->'linea'->>'co', '')), '')
           where id = p_recibo;
          if not found then
            raise exception using errcode = 'MX008', message = 'Ese gasto de Operaciones ya no existe.';
          end if;
          v_res := fn_banco_casar_con(p_mov, jsonb_build_object('recibo', p_recibo, 'une', 'toque'), null);
          v_txt := format('Cambiado: el gasto ahora dice %s%s y quedó unido a su cargo. El libro no cambió.', v_obra,
                          coalesce(', ' || fn_bandeja_co(v_ig->'linea'->>'co'), ''));
        end if;
      end if;
    end if;
  exception when others then
    if sqlstate !~ c_regla then
      raise;
    end if;
    v_cod := sqlstate;
    v_por := sqlerrm;
    return jsonb_build_object('hecho', false, 'movimiento_id', p_mov, 'recibo', p_recibo, 'codigo', v_cod,
                              'por_que', case when v_por like 'Ese gasto y el registro de ese cargo no dicen lo mismo%'
                                                then 'Ese gasto y el registro de ese cargo ya no dicen lo mismo: míralo otra vez.'
                                              else coalesce(fn_bandeja_llano(regexp_replace(v_por, '\s*\(asiento [^)]*\)', '', 'g')), v_por) end);
  end;
  -- (23-dic, revisión) LOS OTROS CARGOS QUE NOMBRABAN ESE GASTO SE MIRAN OTRA VEZ, AHORA. Un cargo PENDIENTE del mismo monto guarda en
  -- su propuesta «parece la compra de ese gasto»; contestado aquí el gasto (unido a otro cargo, separado, o dicho que son dos
  -- compras), esa tarjeta seguía diciendo «Esta compra parece la que ya anotaste en Operaciones sin foto…» hasta la siguiente
  -- pasada del banco, y ya no era verdad. Como hace fn_bandeja_hacer en su caso: pocos (12), y lo que falle al mirar no tumba la
  -- respuesta, que ya está dada (la siguiente pasada del banco lo mira). Una cancelación no se traga nunca
  for v_otro in
    select mm.id from movimientos_banco mm
     where mm.estado = 'pendiente' and mm.id <> p_mov and mm.propuesta->>'motivo' = 'ticket_en_bandeja'
       and exists (select 1 from jsonb_array_elements(case when jsonb_typeof(mm.propuesta->'tickets_bandeja') = 'array'
                                                           then mm.propuesta->'tickets_bandeja' else '[]'::jsonb end) t
                    where t->>'recibo' = p_recibo::text)
     order by mm.fecha, mm.id limit 12
  loop
    begin
      perform fn_banco_casar(v_otro);
    exception when others then
      if sqlstate like '57%' then
        raise;
      end if;
    end;
  end loop;
  select a.numero into v_num from movimientos_banco mb join asientos a on a.id = mb.asiento_id where mb.id = p_mov;
  return jsonb_strip_nulls(jsonb_build_object(
    'hecho', true, 'que', v_que, 'movimiento_id', p_mov, 'recibo', p_recibo, 'texto', v_txt,
    'gasto', case when v_que = 'separa' then v_res->'gasto' end,
    'hecho_id', case when v_que = 'corrige_registro' then v_res->>'hecho_id' end, 'asiento', v_num));
end $$;
$mx_l02$;
  execute $mx_l02$
revoke execute on function public.fn_bandeja_unir(uuid, bigint, jsonb) from public, anon, service_role;
$mx_l02$;
  execute $mx_l02$
grant  execute on function public.fn_bandeja_unir(uuid, bigint, jsonb) to authenticated;
$mx_l02$;
  execute $mx_l02$
comment on function public.fn_bandeja_unir(uuid, bigint, jsonb) is 'c17: (C-F44) lo que el dueño contesta de un gasto de Operaciones sin foto y su cargo YA registrado: unirlos (el libro no se mueve), separarlos o decir que son dos compras (con su motivo), quitar ese «no», corregir el registro con lo del gasto (deshace y registra otra vez, todo o nada) o cambiar la obra del gasto por la del registro. Todo por las puertas del banco; lo que la regla no deja devuelve {hecho: false, por_que} sin cambiar nada. (Cierre de la revisión del 23-dic) Hecha la respuesta, los otros cargos pendientes cuya propuesta nombraba ese gasto se miran otra vez en ese momento (hasta 12; lo que falle al mirar no tumba la respuesta): su tarjeta deja de decir que parecen la compra de ese gasto. (C-F47) Con recibos, lo mismo de los varios gastos que suman un cargo.';
$mx_l02$;

  v_paso := 'fn_bandeja_validar(uuid,text,jsonb)';
  execute $mx_l02$
create or replace function public.fn_bandeja_validar(p_movimiento uuid, p_accion text, p_datos jsonb) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  m        movimientos_banco;
  d        jsonb := case when jsonb_typeof(p_datos) = 'object' then p_datos else '{}'::jsonb end;
  o        jsonb := '{}'::jsonb;
  k        cuentas;
  f        record;
  x        jsonb;
  c        jsonb;
  v_falta  text;
  v_texto  text;
  v_obra   text;
  v_est    text;
  v_pide   boolean := false;
  v_cambio boolean := false;
  v_usd    text;
  v_apps   jsonb := '[]'::jsonb;
  v_suma   numeric := 0;
  v_tope   numeric := 0;
  v_com    numeric;
  v_n      int;
  v_m      numeric;
  v_rt     numeric;
  v_txt    text[] := '{}';
  v_nom    text;
  v_cta    text;
  v_id     text;
  v_i      int;
  v_op     jsonb;
  v_tarj   boolean;
  v_cta_a  boolean := false;
  v_fuera  boolean := false;
  v_int    text;
  v_cti    text;
  pr       jsonb;
  sf       jsonb;
  v_rec    jsonb := '{}'::jsonb;   -- (C-F64) de lo compartido: si «Recordarlo» sale marcado, y qué se recuerda hoy
  c_uuid   constant text := '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
  c_activa constant text[] := array['aprobado', 'ejecucion', 'pausa'];
begin
  perform fn_bandeja_exigir_dueno();
  select * into m from movimientos_banco where id = p_movimiento;
  if not found then
    return jsonb_build_object('ok', false, 'falta', 'Ese movimiento ya no existe.');
  end if;
  -- (un cargo ya registrado cuyo recibo llegó después se contesta con las opciones que c6 le puso: «es su recibo» o «es otra compra»)
  if m.estado <> 'pendiente' and not (coalesce(p_accion, '') = 'banco' and m.estado = 'casado' and m.propuesta->>'motivo' = 'llego_su_ticket') then
    -- (fuera: ya no espera respuesta —se registró desde otra pestaña, o la contestación de antes se perdió por el camino—; la
    -- pantalla no lo da por «no guardado»: vuelve a leer la Bandeja)
    return jsonb_build_object('ok', false, 'fuera', true, 'falta', 'Ese movimiento ya no está en la Bandeja: ya estaba contestado.');
  end if;
  v_usd := fn_bandeja_usd(abs(m.monto));
  case coalesce(p_accion, '')
    when 'gasto' then
      select * into k from cuentas c2 where c2.codigo = nullif(btrim(coalesce(d->>'cuenta', '')), '');
      if d ? 'recibo' then
        -- (20-dic, C-F43) CON EL GASTO DE OPERACIONES SIN FOTO que cuadra exacto con este cargo: la cuenta, la obra y el CO son los
        -- de ESE gasto, mirado en este momento (fn_bandeja_sin_foto). `exacto`: es el único caso que puede entrar solo. Si ya no
        -- cuadra, o si con el recibo llegan una cuenta, una obra o un CO que ya no son los del gasto, se dice y la tarjeta se lee
        -- otra vez (cambio). Solo con el recibo (la rutina), se toman los del gasto
        sf := fn_bandeja_sin_foto(m.id);
        x := fn_bandeja_sin_foto_validar(m.monto, d, sf);
        o := coalesce(x->'datos', '{}'::jsonb);
        v_texto := x->>'texto';
        v_falta := x->>'falta';
        v_cambio := coalesce((x->>'cambio')::boolean, false);
      elsif not found then
        v_falta := 'Falta decir qué tipo de gasto es.';
      elsif k.codigo in ('3200', '1130') or not exists (select 1 from v_contador_cuentas c2 where c2.codigo = k.codigo)
            -- (un gasto es un costo o un gasto; en un cargo, también la compra de un equipo —15xx—. Una deuda, el patrimonio o lo
            -- que se debe de nómina tienen su propia respuesta, no «gasto». C-F30: y el material en bodega, que se compra o se
            -- devuelve: la cuenta de esa categoría, 1300, no otra del inventario)
            or not (k.tipo in ('costo', 'gasto', 'otro_gasto') or (m.monto < 0 and k.tipo = 'activo' and k.codigo like '15%')
                    or (k.tipo = 'activo' and k.codigo = (select c3.cuenta from fn_bandeja_cat() c3 where c3.clave = 'bodega'))) then
        v_falta := format('«%s» no se puede usar desde la Bandeja como un gasto.', k.nombre);
      elsif d ? 'partes' then
        -- (14-dic, C-F30) REPARTIR ENTRE OBRAS: un cargo que paga material de varias obras (la tarjeta con la que se pagan varias
        -- facturas de un proveedor). Cada parte, su obra y su monto; de dos a doce obras distintas, y suman el cargo al centavo. La
        -- puerta de c6 ya registra varias líneas, cada una con su obra (fn_banco_clasificar): un asiento, que se deshace entero
        o := jsonb_build_object('cuenta', k.codigo);
        if m.monto >= 0 then
          v_falta := 'Repartir entre obras es para un cargo (dinero que salió).';
        elsif k.regla_obra not in ('obligatoria', 'opcional') then
          v_falta := format('«%s» no va a una obra: no se reparte entre obras.', fn_bandeja_cuenta_llana(k.codigo));
        elsif jsonb_typeof(d->'partes') is distinct from 'array' or jsonb_array_length(d->'partes') < 2 then
          v_falta := 'Para repartirlo, di al menos dos obras, cada una con su parte.';
        elsif jsonb_array_length(d->'partes') > 12 then
          v_falta := 'Como mucho doce obras en un mismo cargo.';
        else
          for x in select value from jsonb_array_elements(d->'partes') loop
            exit when v_falta is not null;
            v_id := case when jsonb_typeof(x) = 'object' then nullif(btrim(coalesce(x->>'proyecto_id', '')), '') end;
            v_int := fn_bandeja_monto_escrito(case when jsonb_typeof(x) = 'object' then x->>'monto' end);
            v_m := case when v_int is distinct from 'coma' and v_int is distinct from 'espacio' then fn_bandeja_num(v_int) end;
            v_obra := null;
            select p.nombre, p.estado into v_obra, v_est from proyectos p where p.id = v_id;
            if v_id is null then
              v_falta := 'Falta la obra de una de las partes.';
            elsif v_obra is null then
              v_falta := 'Una de las obras no existe en Proyectos.';
            elsif v_int = 'coma' then
              v_falta := 'Escribe los centavos con punto, como 61.37.';
            elsif v_m is null or v_m <= 0 or v_int ~ '\.[0-9]{3,}$' then
              v_falta := format('Falta cuánto va a la obra %s: un monto mayor que cero, como 123.45.', v_obra);
            elsif exists (select 1 from jsonb_array_elements(v_apps) y where y->>'proyecto_id' = v_id) then
              v_falta := format('La obra %s está dos veces: junta sus montos en una sola parte.', v_obra);
            else
              v_apps := v_apps || jsonb_build_object('proyecto_id', v_id, 'monto', to_char(v_m, 'FM999999999990.00'));
              v_suma := v_suma + v_m;
              v_txt := v_txt || format('%s%s %s', v_obra, case when v_est = any (c_activa) then '' else ' (que ya no está en marcha)' end,
                                       fn_bandeja_usd(v_m));
            end if;
          end loop;
          if v_falta is null and v_suma <> abs(m.monto) then
            v_falta := format('Las partes suman %s y el cargo es de %s: tienen que sumar lo mismo, al centavo (%s %s).', fn_bandeja_usd(v_suma),
                              v_usd, case when v_suma < abs(m.monto) then 'faltan' else 'sobran' end, fn_bandeja_usd(abs(abs(m.monto) - v_suma)));
          end if;
          if v_falta is null then
            o := o || jsonb_build_object('partes', v_apps);
          end if;
        end if;
        v_texto := format('Es un gasto de «%s» repartido entre %s obras: %s (en total, %s).', fn_bandeja_cuenta_llana(k.codigo),
                          coalesce(nullif(jsonb_array_length(v_apps), 0), jsonb_array_length(case when jsonb_typeof(d->'partes') = 'array'
                                                                                                  then d->'partes' else '[]'::jsonb end)),
                          coalesce(nullif(array_to_string(v_txt, ', '), ''), '…'), v_usd);
      else
        o := jsonb_build_object('cuenta', k.codigo);
        v_id := nullif(btrim(coalesce(d->>'proyecto_id', '')), '');
        if k.regla_obra in ('obligatoria', 'opcional') and v_id is not null then
          select p.nombre, p.estado into v_obra, v_est from proyectos p where p.id = v_id;
          if v_obra is null then
            v_falta := 'Esa obra no existe en Proyectos.';
          else
            o := o || jsonb_build_object('proyecto_id', v_id);
            v_obra := v_obra || case when v_est = any (c_activa) then '' else ' (que ya no está en marcha)' end;
          end if;
        end if;
        if v_falta is null and k.regla_obra = 'obligatoria' and not (o ? 'proyecto_id') then
          v_falta := format('Falta decir de qué obra es: «%s» va siempre a una obra.', fn_bandeja_cuenta_llana(k.codigo));
          v_pide := true;
        end if;
        v_texto := case when k.tipo = 'activo' and k.codigo = (select c3.cuenta from fn_bandeja_cat() c3 where c3.clave = 'bodega')
                        -- (14-dic, C-F30) EL MATERIAL EN BODEGA: lo que se compra sin obra todavía. Queda en la bodega (un activo), no en
                        -- el costo de una obra; pasarlo a una obra cuando se use no se hace desde la Bandeja
                        then case when m.monto < 0
                                  then format('Es material que se queda en la bodega («%s»): %s. No va todavía al costo de ninguna obra; cuando lo '
                                              'uses en una, pídele a quien te lleva la app que lo pase a esa obra.',
                                              fn_bandeja_cuenta_llana(k.codigo), v_usd)
                                  else format('Es la devolución de material de la bodega («%s»): entran %s y baja lo que hay en la bodega.',
                                              fn_bandeja_cuenta_llana(k.codigo), v_usd) end
                        when m.monto < 0 and k.tipo = 'activo'
                        -- (cuarta vuelta: una compra que va al activo fijo —15xx— no es «un gasto de Vehículos»)
                        then format('Es la compra de un equipo que se queda en la empresa («%s»): %s. No es un gasto del mes.',
                                    fn_bandeja_cuenta_llana(k.codigo), v_usd)
                        when m.monto < 0
                        then format('Es un gasto de «%s»%s: %s.', fn_bandeja_cuenta_llana(k.codigo),
                                    coalesce(' de la obra ' || v_obra, case when v_pide then ' (falta la obra)' else '' end), v_usd)
                        else format('Es la devolución de una compra de «%s»%s: entran %s.', fn_bandeja_cuenta_llana(k.codigo),
                                    coalesce(' de la obra ' || v_obra, case when v_pide then ' (falta la obra)' else '' end), v_usd) end;
        -- (20-dic, C-F43) LO MISMO QUE DICE SU GASTO DE OPERACIONES SIN FOTO: si este cargo cuadra con UN solo gasto sin foto y lo que
        -- se contesta es justo su cuenta y su obra, el registro se une a ese gasto (lleva su recibo y su CO) en vez de frenarse por
        -- «su recibo espera»: es la misma compra, dicha igual. Con otra cuenta u otra obra no se une (la puerta del banco frena)
        -- (24-dic) Y SOLO SI ES CLARO QUE ES SU GASTO (fn_bandeja_gasto_claro). Con el nombre de otra tienda, un Zelle o un gasto de
        -- después de la compra se unía callado, aunque Edgar acabara de decir que era otra compra: ahora se pregunta
        if v_falta is null and m.monto < 0 and o ? 'proyecto_id' and coalesce(m.propuesta->>'motivo', '') in ('ticket_en_bandeja', 'sin_ticket')
           and exists (select 1 from recibos r
                        where r.estado = 'sin_foto' and r.total is not null and -round(r.total, 2) = m.monto and r.contabilizado_en is null
                          and btrim(r.proyecto_id) = o->>'proyecto_id') then
          sf := fn_bandeja_sin_foto(m.id);
          if fn_bandeja_gasto_claro(sf) and sf->'estrictos'->0->>'cuenta' = k.codigo
             and sf->'estrictos'->0->>'proyecto_id' = o->>'proyecto_id' then
            o := o || jsonb_strip_nulls(jsonb_build_object('recibo', sf->'estrictos'->0->'recibo', 'co', sf->'estrictos'->0->>'co'));
            v_texto := v_texto || format(' Lo uno al gasto que anotaste en Operaciones el %s (sin foto): si después subes su foto, no entra '
                                         'otra vez.', fn_bandeja_dia((sf->'estrictos'->0->>'fecha')::date));
          end if;
        end if;
      end if;
    when 'personal' then
      o := jsonb_build_object('cuenta', '3200');
      if m.monto < 0 then
        v_texto := format('Es tuyo, no de la empresa: %s que salen como retiro tuyo (no es un gasto del negocio).', v_usd);
      -- (23-dic, C-F45) EN UN DEPÓSITO, `tipo` dice cuál de las dos: «mio» (dinero o un ingreso personal de Edgar que cayó en la
      -- cuenta de la empresa; solo en una cuenta de banco) o «devolucion» (le devuelven un cargo personal). Sin `tipo`, la
      -- devolución, como siempre (la pantalla y la IA de antes no lo mandan). En un cargo no se mira
      elsif coalesce(d->>'tipo', 'devolucion') not in ('mio', 'devolucion') then
        v_falta := 'Dime si es dinero tuyo que cayó en esta cuenta o la devolución de algo tuyo: las dos están en «Más opciones».';
      elsif d->>'tipo' = 'mio' and left(m.cuenta, 2) <> '10' then
        v_falta := 'Eso es para dinero que entra a una cuenta de banco. Si te devolvieron un cargo personal, elige «La devolución de algo mío».';
      elsif d->>'tipo' = 'mio' then
        o := o || jsonb_build_object('tipo', 'mio');
        v_texto := format('Es tuyo, no de la empresa: %s que entran y bajan lo que llevas retirado (no es una venta ni un ingreso del negocio).', v_usd);
      else
        if d->>'tipo' = 'devolucion' then
          o := o || jsonb_build_object('tipo', 'devolucion');
        end if;
        -- (la devolución de un cargo personal: lo que salió como retiro tuyo, vuelve; no es un ingreso del negocio)
        v_texto := format('Es la devolución de algo tuyo (un cargo personal que te devolvieron): entran %s y baja lo que llevas '
                          'retirado. No es un ingreso del negocio.', v_usd);
      end if;
    when 'compartido' then
      -- (2-ene-2027, C-F64) UN CARGO QUE ES PARTE DE LA EMPRESA Y PARTE DE EDGAR (algo que usa para los dos). Un solo dato basta: el
      -- porcentaje de la empresa (`pct`), lo suyo en dinero (`mio`) o lo de la empresa (`empresa`); con los dos montos, mandan si
      -- suman el cargo exacto. Lo que él escribe en la tarjeta (`campos`) manda sobre lo guardado: antes se quitan los montos de la
      -- propuesta y se recalcula. La cuenta y la obra, con las reglas de un gasto. Si falta el número, la categoría o la obra, se
      -- dice y se pide (`pide`, `pide_cuenta`, `pide_obra`), SIEMPRE con su texto: la propuesta se guarda así
      -- (una llave que no es ninguna de las dos no se pasa por alto: lo que él escribió no sería lo que entra)
      if jsonb_typeof(d->'campos') = 'object'
         and exists (select 1 from jsonb_object_keys(d->'campos') z where z not in ('porcentaje de la empresa', 'dinero tuyo')) then
        v_falta := 'No entendí lo que pusiste. Pon el porcentaje de la empresa, o cuánto dinero es tuyo: no registré nada.';
      end if;
      x := case when jsonb_typeof(d->'campos') = 'object' and d->'campos' ?| array['porcentaje de la empresa', 'dinero tuyo'] then d->'campos' end;
      if x is not null then
        d := d - 'empresa' - 'mio' - 'pct' - 'pide' - 'sugerido'
             || jsonb_strip_nulls(jsonb_build_object('pct', nullif(btrim(coalesce(x->>'porcentaje de la empresa', '')), ''),
                                                     'mio', nullif(btrim(coalesce(x->>'dinero tuyo', '')), '')));
      end if;
      if v_falta is not null then
        null;
      elsif m.monto >= 0 then
        v_falta := 'Lo de «parte de la empresa y parte mía» es para un cargo (dinero que salió). Esto es dinero que entró.';
      elsif d ? 'partes' then
        v_falta := 'Un cargo no se puede repartir entre varias obras y además ser parte tuyo. Elige una de las dos cosas: no registré nada.';
      elsif d ?| array['recibo', 'recibos'] then
        v_falta := 'Este cargo ya va con una compra de Operaciones, que entra entera. No lo puedo partir aquí: no registré nada. Dime qué parte '
                   'fue tuya y avisa a quien te lleva la app.';
      elsif nullif(btrim(coalesce(d->>'co', '')), '') is not null then
        v_falta := 'Aquí todavía no puedo anotar el cambio de orden. Puedo poner la obra, sin el cambio de orden: no registré nada.';
      else
        pr := fn_bandeja_compartido_antes(m.id);
        -- la categoría de la parte de la empresa: la dicha; si no, la de la vez pasada; si no, se pide
        v_cta := coalesce(nullif(btrim(coalesce(d->>'cuenta', '')), ''), pr->>'cuenta');
        select * into k from cuentas c2 where c2.codigo = v_cta;
        if v_cta is not null and (k.codigo is null or k.codigo in ('3200', '1130') or k.tipo not in ('costo', 'gasto', 'otro_gasto')
                                  or not exists (select 1 from v_contador_cuentas c2 where c2.codigo = k.codigo)) then
          v_falta := format('«%s» no se puede usar como la parte de la empresa: elige otra categoría.', coalesce(fn_bandeja_cuenta_llana(v_cta), 'Eso'));
          v_cta := null;
          o := o || jsonb_build_object('pide_cuenta', true);
        elsif v_cta is null then
          v_falta := 'Falta decir en qué fue la parte de la empresa: elige la categoría.';
          o := o || jsonb_build_object('pide_cuenta', true);
        else
          o := o || jsonb_build_object('cuenta', k.codigo);
        end if;
        v_nom := case when v_cta is not null then fn_bandeja_cuenta_llana(v_cta) end;
        v_id := nullif(btrim(coalesce(d->>'proyecto_id', '')), '');
        if v_cta is not null and k.regla_obra in ('obligatoria', 'opcional') and v_id is not null then
          select p.nombre, p.estado into v_obra, v_est from proyectos p where p.id = v_id;
          if v_obra is null then
            v_falta := 'Esa obra no existe en Proyectos.';
            v_pide := k.regla_obra = 'obligatoria';
          else
            o := o || jsonb_build_object('proyecto_id', v_id);
            v_obra := v_obra || case when v_est = any (c_activa) then '' else ' (que ya no está en marcha)' end;
          end if;
        elsif v_cta is not null and k.regla_obra = 'obligatoria' then
          v_falta := format('La parte de la empresa va en «%s», que lleva obra: elige de cuál es.', v_nom);
          v_pide := true;
        end if;
        if v_pide then
          o := o || jsonb_build_object('pide_obra', true);
        end if;
        -- EL NÚMERO. v_m: lo de la empresa; v_rt: lo de Edgar; v_com: el porcentaje
        v_tope := abs(m.monto);
        v_int := fn_bandeja_pct_escrito(d->>'pct');
        v_txt := array[fn_bandeja_monto_escrito(d->>'empresa'), fn_bandeja_monto_escrito(d->>'mio')];
        x := null;   -- (el porqué de que ese número no valga)
        if 'coma' = any (v_txt) or v_int = 'coma' then
          x := to_jsonb(case when v_int = 'coma' then 'Escríbelo con punto, como 33.5.' else 'Escribe los centavos con punto, como 61.37.' end::text);
        elsif v_int in ('espacio', 'mal')
              or exists (select 1 from unnest(v_txt) y(y) where y.y is not null and (fn_bandeja_num(y.y) is null or y.y ~ '\.[0-9]{3,}$')) then
          x := to_jsonb('No entiendo ese número. Escríbelo así: 60 para un porcentaje, o 200.05 para dinero.'::text);
        elsif v_txt[1] is not null or v_txt[2] is not null then
          v_rt := coalesce(fn_bandeja_num(v_txt[2]), v_tope - fn_bandeja_num(v_txt[1]));
          v_m := coalesce(fn_bandeja_num(v_txt[1]), v_tope - v_rt);
          v_com := v_int::numeric;
          x := case when v_rt < 0 and v_txt[2] is not null or v_m < 0 and v_txt[1] is not null
                      then to_jsonb('No entiendo ese número. Escríbelo así: 60 para un porcentaje, o 200.05 para dinero.'::text)
                    when v_rt > v_tope then to_jsonb(format('El cargo es de %s: tu parte tiene que ser menos que eso.', v_usd))
                    when v_m > v_tope then to_jsonb(format('El cargo es de %s: la parte de la empresa tiene que ser menos que eso.', v_usd))
                    when v_m + v_rt <> v_tope then to_jsonb(format('Los dos montos no suman el cargo (%s): pon uno solo.', v_usd))
                    when v_rt = 0 then to_jsonb('Eso es todo de la empresa: dímelo como un gasto.'::text)
                    when v_m = 0 then to_jsonb('Eso es todo tuyo: dímelo como «Es mío, no de la empresa».'::text)
                    -- (con los dos montos, el porcentaje es informativo: vale si da esos centavos; con uno solo, se contradicen)
                    when v_com is not null and round(v_tope * v_com / 100, 2) <> v_m and (v_txt[1] is null or v_txt[2] is null)
                      then to_jsonb('El porcentaje y el dinero no dan lo mismo: pon uno solo.'::text) end;
          if x is null and (v_com is null or round(v_tope * v_com / 100, 2) <> v_m) then
            v_com := round(v_m * 100 / v_tope, 6);
            v_int := to_char(v_com, 'FM990.000000');
          end if;
        elsif v_int is not null then
          v_com := v_int::numeric;
          v_m := round(v_tope * v_com / 100, 2);
          v_rt := v_tope - v_m;
          x := case when v_com = 100 then to_jsonb('Eso es todo de la empresa: dímelo como un gasto.'::text)
                    when v_com = 0 then to_jsonb('Eso es todo tuyo: dímelo como «Es mío, no de la empresa».'::text)
                    when v_com < 0 or v_com > 100 then to_jsonb('El porcentaje va entre 0 y 100.'::text)
                    when v_m <= 0 or v_rt <= 0
                      then to_jsonb('Con ese porcentaje, una de las dos partes queda en $0.00. Pon otro, o dímelo entero.'::text) end;
        end if;
        if x is not null or v_m is null then
          -- (sin número, o con uno que no vale: se pide. El de la vez pasada se ofrece solo si Edgar no dijo ninguno)
          o := o || jsonb_build_object('pide', jsonb_build_array('porcentaje de la empresa'));
          -- (sin_sugerir: por qué no se ofrece. numero: la frase trae uno y no se sabe de qué parte es; suelto: trae uno que quizá no es del
          -- reparto; ia: la IA mandó uno que no está en la frase; mayor: el de la vez pasada contradice «la mayor parte»)
          if x is not null then
            o := o || jsonb_build_object('sin_sugerir', 'numero');
          elsif d->>'sin_sugerir' in ('numero', 'suelto', 'ia', 'mayor') then
            o := o || jsonb_build_object('sin_sugerir', d->>'sin_sugerir');
          elsif pr is not null then
            o := o || jsonb_build_object('sugerido', jsonb_build_object('pct', pr->>'pct', 'por', pr->>'por', 'texto', pr->>'texto'));
          end if;
          v_falta := concat_ws(' ', coalesce(x #>> '{}', case d->>'sin_sugerir'
                                                              when 'numero' then 'Dijiste un número y no supe de cuál parte es: ponlo aquí.'
                                                              when 'suelto' then 'Vi un número en lo que escribiste y no sé si es del reparto: pon aquí el porcentaje '
                                                                                 'de la empresa, o cuánto dinero es tuyo.'
                                                              else 'Falta decir cuánto es de la empresa: pon el porcentaje, o cuánto dinero es tuyo.' end), v_falta);
          v_texto := format('Es parte de la empresa%s y parte tuyo.', coalesce(' («' || v_nom || '»' || coalesce(', de la obra ' || v_obra, '') || ')', ''));
        else
          o := o || jsonb_build_object('empresa', to_char(v_m, 'FM999999999990.00'), 'mio', to_char(v_rt, 'FM999999999990.00'), 'pct', v_int);
          v_texto := format('Es parte de la empresa y parte tuyo: %s de la empresa%s y %s tuyos, que salen como retiro tuyo (en total, %s).',
                            fn_bandeja_usd(v_m), coalesce(' («' || v_nom || '»' || coalesce(', de la obra ' || v_obra, '') || ')', ''),
                            fn_bandeja_usd(v_rt), v_usd);
        end if;
        -- (una categoría que no lleva obra: la que se mandó no entra, y se dice)
        if v_id is not null and k.regla_obra = 'prohibida' then
          v_texto := v_texto || format(' «%s» no lleva obra: va sin ella.', v_nom);
        end if;
        -- ¿SALE MARCADO «RECORDARLO»? Lo recordado es una sola cosa por comercio, y lo nuevo pisa lo viejo: una compra mezclada suelta no
        -- puede cambiar la regla de todo un comercio. Marcado solo si no hay otra cosa recordada y ya hubo un reparto suyo, o se
        -- repite cada mes. Si hay otra cosa, se dice cuál (recuerda_hoy)
        c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
        if c ? 'clave' then
          select case bm.accion when 'gasto' then format('Hoy recuerdo que lo de «%s» es «%s»', bm.nombre, fn_bandeja_cuenta_llana(bm.datos->>'cuenta'))
                                when 'personal' then format('Hoy recuerdo que lo de «%s» es tuyo', bm.nombre)
                                else format('Hoy recuerdo esto: %s', bm.texto) end
                 || case when bm.solo then ', y entra solo' else '' end || '. Si marcas «Recordarlo», lo cambio por este reparto.'
            into v_est
            from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa and bm.accion <> 'compartido';
          v_rec := jsonb_strip_nulls(jsonb_build_object('recuerda_hoy', case when found then v_est end, 'recordar', not found and
                     (pr is not null or coalesce((fn_bandeja_obra_dia_mes(jsonb_build_object(m.id::text, c->>'clave'))->>m.id::text)::boolean, false))));
        end if;
      end if;
    when 'cobro' then
      if m.monto <= 0 then
        v_falta := 'Un cobro es dinero que entra, y esto es dinero que salió.';
      elsif jsonb_typeof(d->'facturas') is distinct from 'array' or jsonb_array_length(d->'facturas') = 0 then
        v_falta := 'Falta decir qué factura paga este depósito.';
      else
        v_com := coalesce(fn_bandeja_num(d->>'comision'), 0);
        v_n := jsonb_array_length(d->'facturas');
        c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
        if v_com < 0 then
          v_falta := 'La comisión no puede ser negativa.';
        elsif v_com > 0 and c->>'clase' is distinct from 'procesador' then
          -- (una comisión es lo que se queda un procesador de tarjetas: un Zelle o un cheque corto es un pago parcial)
          v_falta := 'Este depósito no viene de un procesador de tarjetas: lo que falta para cubrir la factura no es una comisión. Si el '
                     'cliente pagó menos, es un pago parcial: di cuánto va a cada factura.';
        elsif v_com >= m.monto then
          v_falta := 'La comisión no puede ser más que lo que llegó al banco.';
        end if;
        for x in select value from jsonb_array_elements(d->'facturas') loop
          exit when v_falta is not null;
          v_id := case when jsonb_typeof(x) = 'object' then x->>'id' else x #>> '{}' end;
          select fc.id, fc.num, fc.proyecto_id, coalesce(fc.saldo_cxc, 0) as saldo, coalesce(fc.saldo_retencion, 0) as ret,
                 coalesce(fc.estado, 'emitida') as estado, p.nombre as obra
            into f
            from facturas_cobro fc
            left join proyectos p on p.id = fc.proyecto_id
           where fc.id = case when v_id ~ '^-?[0-9]{1,18}$' then v_id::bigint end;
          if not found then
            v_falta := 'Una de las facturas no existe en Proyectos.';
          elsif f.estado = 'anulada' then
            v_falta := format('La factura #%s está anulada.', f.num);
          elsif f.saldo <= 0 and f.ret <= 0 then
            v_falta := format('La factura #%s no tiene nada por cobrar en el libro: ya está cobrada allí, o todavía no ha entrado.', f.num);
          else
            -- lo que se le aplica: primero a lo que se le debe y, lo que pase de eso, a su retención
            v_m := coalesce(case when jsonb_typeof(x) = 'object' then fn_bandeja_num(x->>'monto') end,
                            case when v_n = 1 then m.monto + v_com when f.saldo > 0 then f.saldo else f.ret end);
            v_rt := greatest(v_m - f.saldo, 0);
            if v_m <= 0 or v_rt > f.ret then
              v_falta := case when f.saldo <= 0
                              then format('A la factura #%s solo le queda su retención (%s), y aquí le tocarían %s.', f.num, fn_bandeja_usd(f.ret),
                                          fn_bandeja_usd(v_m))
                              else format('A la factura #%s le quedan %s por cobrar%s, y aquí le tocarían %s.', f.num, fn_bandeja_usd(f.saldo),
                                          case when f.ret > 0 then format(' (más %s de retención)', fn_bandeja_usd(f.ret)) else '' end,
                                          fn_bandeja_usd(v_m)) end;
            else
              v_apps := v_apps || jsonb_strip_nulls(jsonb_build_object('id', f.id, 'num', f.num, 'obra', f.obra, 'proyecto_id', f.proyecto_id,
                                                                       'monto', v_m, 'retencion', nullif(v_rt, 0)));
              v_cta_a := v_cta_a or (f.saldo > 0 and v_m < f.saldo);
              v_suma := v_suma + v_m;
              v_tope := v_tope + round(0.035 * v_m + 0.30, 2);
              v_txt := v_txt || case when f.saldo <= 0
                                       then format('#%s de %s, su retención (%s)', f.num, coalesce(f.obra, 'una obra'), fn_bandeja_usd(v_m))
                                     when v_rt > 0
                                       then format('#%s de %s (%s, con su retención)', f.num, coalesce(f.obra, 'una obra'), fn_bandeja_usd(v_m))
                                     when v_m < f.saldo
                                       then format('#%s de %s (%s de los %s que le quedan)', f.num, coalesce(f.obra, 'una obra'),
                                                   fn_bandeja_usd(v_m), fn_bandeja_usd(f.saldo))
                                     else format('#%s de %s (%s)', f.num, coalesce(f.obra, 'una obra'), fn_bandeja_usd(v_m)) end;
            end if;
          end if;
        end loop;
        if v_falta is null and (select count(distinct a->>'id') from jsonb_array_elements(v_apps) a) <> jsonb_array_length(v_apps) then
          v_falta := 'La misma factura está dos veces.';
        end if;
        if v_falta is null and v_suma - v_com <> m.monto then
          v_falta := format('Las facturas suman %s%s y el depósito es de %s: no cuadra.', fn_bandeja_usd(v_suma),
                            case when v_com > 0 then format(' (menos %s de comisión)', fn_bandeja_usd(v_com)) else '' end, v_usd);
        end if;
        -- (el tope de c6, factura a factura: 3.5 % más 30 centavos de cada una)
        if v_falta is null and v_com > v_tope then
          v_falta := format('La diferencia (%s) es más de lo que se queda un procesador de tarjetas (como mucho un 3.5 %% más 30 centavos '
                            'por factura: %s). Si el cliente pagó menos, es un pago parcial: di cuánto va a cada factura.',
                            fn_bandeja_usd(v_com), fn_bandeja_usd(v_tope));
        end if;
        -- (a_cuenta: alguna factura no queda saldada. De un pago a cuenta no se aprende la tarifa de un procesador)
        o := jsonb_strip_nulls(jsonb_build_object('facturas', v_apps, 'comision', nullif(v_com, 0), 'a_cuenta', case when v_cta_a then true end));
        v_texto := case when v_n = 1 then format('Es el cobro de la factura %s.', v_txt[1])
                        else format('Es el cobro de %s facturas: %s.', v_n, array_to_string(v_txt, ', ')) end
                   || case when v_com > 0
                           then format(' Pagaron con tarjeta: %s se quedó %s de comisión y llegaron %s.',
                                       coalesce(c->>'nombre', 'el procesador'), fn_bandeja_usd(v_com), v_usd)
                           else '' end;
      end if;
    when 'anticipo' then
      v_id := nullif(btrim(coalesce(d->>'proyecto_id', '')), '');
      select p.nombre into v_obra from proyectos p where p.id = v_id;
      if m.monto <= 0 then
        v_falta := 'Un anticipo es dinero que entra, y esto es dinero que salió.';
      elsif v_obra is null then
        v_falta := 'Falta decir de qué obra es el anticipo.';
        v_pide := true;
      else
        o := jsonb_build_object('proyecto_id', v_id);
      end if;
      v_texto := format('Es un anticipo de la obra %s (dinero a cuenta, sin aplicarlo a ninguna factura): %s.', coalesce(v_obra, '(falta la obra)'), v_usd);
    when 'prestamo' then
      pr := fn_bandeja_prestamista(m.desc_norm);
      if m.monto < 0 and pr->>'por' = 'linea' then
        -- (sexta vuelta) EL PAGO DE UNA LÍNEA DE CRÉDITO dada de alta (fn_bandeja_linea). No es la cuota de un préstamo a plazo (no
        -- hay cuota fija ni tabla que la reparta): lo que baja la deuda va a la cuenta de la línea y sus intereses a su gasto. Cuánto
        -- fue de intereses lo dice su estado de cuenta: se le pide a Edgar en la tarjeta (0 si no hubo), y sin eso no se registra
        v_nom := pr->>'prestamista';
        v_cta := pr->>'cuenta';
        v_cti := coalesce((select y->>'cuenta_interes' from bandeja_config g cross join lateral jsonb_array_elements(g.lineas) y
                            where g.id = 1 and y->>'nombre' = v_nom limit 1), '7100');
        -- (6b) lo que Edgar escribió, leído con fn_bandeja_monto_escrito: una coma que no es de miles no se quita (ni se lee)
        -- (C-F2) ni un blanco dentro del número («6 50» entraba como $650.00 de intereses)
        v_int := fn_bandeja_monto_escrito(coalesce(d->'campos'->>'p_interes', d->>'interes'));
        v_m := case when v_int is distinct from 'coma' and v_int is distinct from 'espacio' then fn_bandeja_num(v_int) end;
        o := jsonb_build_object('linea', true, 'prestamista', v_nom, 'cuenta', v_cta);
        if not exists (select 1 from cuentas c2 where c2.codigo = v_cta and c2.imputable)
           or not exists (select 1 from cuentas c2 where c2.codigo = v_cti and c2.imputable) then
          v_falta := 'La cuenta de esa línea de crédito no está en el plan de cuentas.';
        elsif v_int is null then
          o := o || jsonb_build_object('pide', jsonb_build_array('p_interes'));
          -- (6b: «Pon abajo…», no «Dime…», que invitaba a contestarlo en la caja del «Dímelo»)
          v_texto := format('Es un pago a tu línea de crédito de %s: %s. Pon abajo cuánto de este pago fueron intereses (lo dice su estado de '
                            'cuenta; si no hubo, pon 0): lo demás baja lo que debes en la línea.', v_nom, v_usd);
        elsif v_int = 'coma' then
          o := o || jsonb_build_object('pide', jsonb_build_array('p_interes'));
          v_falta := 'Escribe los centavos con punto, como 61.37.';
        elsif v_int = 'espacio' then
          o := o || jsonb_build_object('pide', jsonb_build_array('p_interes'));
          v_falta := 'Eso no es un monto: escríbelo con números, como 61.37.';
        elsif v_m is null or v_m < 0 or v_m > abs(m.monto) then
          o := o || jsonb_build_object('pide', jsonb_build_array('p_interes'));
          v_falta := format('Los intereses de este pago son un monto entre 0 y %s (lo dice el estado de cuenta de la línea).', v_usd);
        else
          o := o || jsonb_build_object('interes', to_char(v_m, 'FM999999999990.00'), 'cuenta_interes', v_cti);
          v_texto := format('Es un pago a tu línea de crédito de %s: %s%s', v_nom, v_usd,
                            case when v_m = 0 then '. Todo baja lo que debes en la línea.'
                                 when v_m = abs(m.monto) then '. Todo son intereses: lo que debes en la línea no baja.'
                                 else format(' (%s bajan lo que debes en la línea y %s son intereses).', fn_bandeja_usd(abs(m.monto) - v_m),
                                             fn_bandeja_usd(v_m)) end);
        end if;
      elsif m.monto <= 0 then
        v_falta := 'Un préstamo recibido es dinero que entra; la cuota de un préstamo tiene su propia opción.';
      else
        if pr->>'por' = 'linea' then
          -- (sexta vuelta) el banco lo escribe como lo de una LÍNEA DE CRÉDITO dada de alta: es dinero de la línea, a su cuenta. Antes
          -- que nada: tampoco lo cambia elegir en la lista «de qué préstamo» (ahí salen solo los préstamos a plazo, y el del mismo
          -- prestamista es el que se elegiría sin querer: el desembolso de la línea acabaría en la cuenta del préstamo)
          v_nom := pr->>'prestamista';
          v_cta := pr->>'cuenta';
          o := jsonb_build_object('linea', true);
        elsif coalesce((pr->>'otra_forma')::boolean, false) then
          -- (6b) ESE PRESTAMISTA YA TIENE ALGO DADO DE ALTA y el banco escribe este depósito de una forma que no es la de
          -- ninguno: no se sabe de cuál es. No se registra como dinero de un préstamo desde la Bandeja, tampoco eligiendo el
          -- préstamo en la lista ni si lo propone la IA (iría a la cuenta de un préstamo que lleva su saldo por sus cuotas)
          v_nom := pr->>'prestamista';
          v_cta := pr->>'cuenta';
          v_falta := format('%s tiene %s y el banco escribe este depósito de otra forma: no lo contestes y avisa a quien te lleva la app.',
                            pr->>'prestamista', pr->>'tiene');
        elsif coalesce(d->>'prestamo_id', '') ~ c_uuid then
          select p.prestamista, p.cuenta into v_nom, v_cta from prestamos p where p.id = (d->>'prestamo_id')::uuid;
          if v_nom is null then
            v_falta := 'Ese préstamo no está dado de alta.';
          else
            o := jsonb_build_object('prestamo_id', d->>'prestamo_id');
          end if;
        elsif coalesce((pr->>'conocido')::boolean, false) then
          -- (el banco mismo nombra a uno DADO DE ALTA: es ese, con su cuenta, aunque de fuera venga solo un nombre. Antes salía
          -- «todavía no está dado de alta» de un préstamo que sí lo estaba, y su dinero iba a la cuenta de los que no)
          v_nom := pr->>'prestamista';
          v_cta := pr->>'cuenta';
          o := jsonb_build_object('prestamo_id', pr->>'prestamo_id');
        else
          -- (el nombre puede venir de la IA: solo letras, números y . & ' -, sin números largos, cuarenta letras)
          v_nom := regexp_replace(coalesce(d->>'prestamista', ''), '[0-9][0-9 .()-]{6,}[0-9]', ' ', 'g');
          v_nom := nullif(left(btrim(regexp_replace(regexp_replace(v_nom, '[^[:alnum:] .&''-]+', ' ', 'g'), '\s+', ' ', 'g')), 40), '');
          v_cta := case when d->>'cuenta' in ('2510', '2520', '2540') then d->>'cuenta' else '2540' end;
          if v_nom is null then
            v_falta := 'Falta decir de quién es el préstamo.';
          end if;
          -- (cuarta vuelta) ¿ese nombre lo dice el banco, o viene de fuera (lo escribió Edgar, o lo entendió la IA)? De fuera va
          -- entre comillas, y si es de la IA se dice: antes salía dentro de la frase de la app como si la app lo supiera
          v_fuera := v_nom is not null and (pr is null or lower(pr->>'prestamista') is distinct from lower(v_nom));
        end if;
        if v_falta is null and not exists (select 1 from cuentas c2 where c2.codigo = v_cta and c2.imputable) then
          v_falta := 'La cuenta de ese préstamo no está en el plan de cuentas.';
        end if;
        o := o || jsonb_strip_nulls(jsonb_build_object('prestamista', v_nom, 'cuenta', v_cta,
                                                       'nombre_de', case when v_fuera and d->>'nombre_de' = 'ia' then 'ia' end));
        v_texto := case when o ? 'linea'
                        then format('Es dinero de tu línea de crédito de %s: %s. Sube lo que debes en la línea; no es el pago de un cliente.',
                                    v_nom, v_usd)
                        else format('Es dinero de un préstamo de %s: %s. Es una deuda, no el pago de un cliente.%s',
                          case when v_nom is null then '…'
                               when v_fuera and d->>'nombre_de' = 'ia' then '«' || v_nom || '» (el nombre es lo que entendió la IA: el banco no lo dice)'
                               when v_fuera then '«' || v_nom || '»'
                               else v_nom end, v_usd,
                          case when o ? 'prestamo_id' or v_nom is null then '' else ' (Ese préstamo todavía no está dado de alta en la app.)' end) end;
      end if;
    when 'aporte' then
      if m.monto <= 0 then
        v_falta := 'Dinero tuyo a la empresa es dinero que entra, y esto es dinero que salió.';
      else
        v_cta := case when d->>'tipo' = 'aportacion' then '3100' else '2900' end;
        o := jsonb_build_object('tipo', case when v_cta = '3100' then 'aportacion' else 'prestamo_accionista' end, 'cuenta', v_cta);
        v_texto := case when v_cta = '3100' then format('Es dinero tuyo que aportas a la empresa: %s.', v_usd)
                        else format('Es dinero tuyo que le prestas a la empresa: %s (la empresa te lo debe).', v_usd) end;
      end if;
    when 'traspaso' then
      v_cta := nullif(btrim(coalesce(d->>'cuenta', '')), '');
      -- (las cuentas entre las que se traspasa: los bancos y las tarjetas, sin las de paso de los cobros en línea)
      select y->>'nombre', (y->>'tarjeta')::boolean into v_nom, v_tarj
        from jsonb_array_elements(fn_bandeja_cuentas_propias()) y
       where y->>'codigo' = v_cta and y->>'codigo' <> m.cuenta;
      if v_nom is null then
        v_falta := 'Falta decir con cuál de tus cuentas es el traspaso.';
      else
        o := jsonb_build_object('cuenta', v_cta);
        v_texto := case when v_tarj and m.monto < 0 then format('Es el pago de tu tarjeta %s: %s.', v_nom, v_usd)
                        when exists (select 1 from tarjetas t where t.cuenta = m.cuenta) and m.monto > 0
                          then format('Es el pago de esta tarjeta, hecho desde %s: %s.', v_nom, v_usd)
                        when m.monto < 0 then format('Es un traspaso a tu cuenta %s: %s.', v_nom, v_usd)
                        else format('Es un traspaso desde tu cuenta %s: %s.', v_nom, v_usd) end;
      end if;
    when 'cuadrilla' then
      if m.monto >= 0 then
        v_falta := 'El pago a la cuadrilla es dinero que sale, y esto es dinero que entró.';
      elsif to_regprocedure('public.fn_jornal_pago(jsonb)') is null then
        v_falta := 'El reparto de la mano de obra por horas todavía no está instalado.';
      else
        if coalesce(d->>'usuario_id', '') ~ c_uuid then
          select p.nombre into v_nom from perfiles p where p.id = (d->>'usuario_id')::uuid and p.rol <> 'dueno' and coalesce(p.activo, true);
        end if;
        if v_nom is null then
          v_falta := 'Falta decir a quién de la cuadrilla se le pagó (alguien que siga dado de alta).';
        else
          o := jsonb_build_object('usuario_id', d->>'usuario_id');
          v_texto := format('Es el pago a %s, de la cuadrilla: %s. Se reparte entre las obras según sus horas.', v_nom, v_usd);
        end if;
      end if;
    when 'contratista' then
      v_id := nullif(btrim(coalesce(d->>'proyecto_id', '')), '');
      select p.nombre || case when p.estado = any (c_activa) then '' else ' (que ya no está en marcha)' end into v_obra from proyectos p where p.id = v_id;
      if coalesce(d->>'proveedor_id', '') ~ c_uuid then
        select p.nombre into v_nom from proveedores p where p.id = (d->>'proveedor_id')::uuid;
      end if;
      if m.monto >= 0 then
        v_falta := 'El pago a un subcontratista es dinero que sale, y esto es dinero que entró.';
      elsif v_obra is null then
        v_falta := 'Falta decir de qué obra es el pago al subcontratista.';
        v_pide := true;
      end if;
      o := jsonb_strip_nulls(jsonb_build_object('cuenta', '5200', 'proyecto_id', case when v_obra is not null then v_id end,
                                                'proveedor_id', case when v_nom is not null then d->>'proveedor_id' end));
      v_texto := format('Es el pago a un subcontratista%s por la obra %s: %s.', coalesce(' (' || v_nom || ')', ''),
                        coalesce(v_obra, '(falta la obra)'), v_usd);
    when 'otro_ingreso' then
      if m.monto <= 0 then
        v_falta := 'Un ingreso es dinero que entra, y esto es dinero que salió.';
      else
        v_cta := case when d->>'cuenta' = '4910' then '4910' else '4900' end;
        o := jsonb_build_object('cuenta', v_cta);
        -- (24-dic) QUE CUENTA COMO GANANCIA DEL NEGOCIO se dice: sin eso, lo suyo (la renta de una casa) pasaba por aquí sin que se notara
        v_texto := format('%s: %s. Sube lo que gana la empresa. No es el pago de una factura ni dinero tuyo.',
                          case when v_cta = '4910' then 'Son intereses que el banco le paga al negocio' else 'Es otro ingreso del negocio (una recompensa, un premio)' end,
                          v_usd);
      end if;
    when 'banco' then
      v_i := case when coalesce(d->>'opcion', '') ~ '^[0-9]{1,2}$' then (d->>'opcion')::int end;
      v_op := case when v_i is not null and jsonb_typeof(m.propuesta->'opciones') = 'array' then m.propuesta->'opciones'->v_i end;
      if v_op is null or jsonb_typeof(v_op) <> 'object' then
        v_falta := 'Esa opción ya no está entre las que el banco propone para este movimiento.';
        v_cambio := d ? 'huella';
      elsif d ? 'huella' and d->>'huella' is distinct from fn_bandeja_opcion_huella(v_op) then
        -- (c6 rehízo sus opciones desde que se enseñó: lo que hay hoy en ese número es otra cosa)
        v_falta := 'Lo que el banco proponía para este movimiento cambió desde que lo viste: mira lo que propone ahora.';
        v_cambio := true;
      elsif not (coalesce(v_op->>'llamar', '') = any (fn_bandeja_puertas())) then
        v_falta := 'Esa opción se contesta en «Más opciones».';
      elsif v_op->>'llamar' = 'fn_banco_cobrar' and jsonb_typeof(v_op->'args'->'p_aplicaciones') = 'array'
            and exists (select 1
                          from jsonb_array_elements(v_op->'args'->'p_aplicaciones') y
                          join facturas_cobro fc on fc.id = case when y->>'factura_id' ~ '^-?[0-9]{1,18}$' then (y->>'factura_id')::bigint end
                         where coalesce(fc.saldo_cxc, 0) + coalesce(fc.saldo_retencion, 0) <= 0) then
        -- (quinta vuelta) LA OPCIÓN SE QUEDÓ VIEJA: c6 no rehace sus opciones hasta el siguiente «Casar», y esa factura ya quedó
        -- cobrada por otro lado (otra respuesta de esta misma sesión). Antes la caja la daba por buena («Es el cobro de la factura
        -- #…») y al tocar «Así es» salía el texto crudo de la puerta («…tiene abiertos 0.00 en 1110 y esta aplicación le cobra…»)
        v_falta := format('La factura #%s ya quedó cobrada: lo que el banco proponía aquí se quedó viejo. Dime abajo qué es este depósito, o '
                          'elígelo en la lista.',
                          (select fc.num from jsonb_array_elements(v_op->'args'->'p_aplicaciones') y
                             join facturas_cobro fc on fc.id = case when y->>'factura_id' ~ '^-?[0-9]{1,18}$' then (y->>'factura_id')::bigint end
                            where coalesce(fc.saldo_cxc, 0) + coalesce(fc.saldo_retencion, 0) <= 0 limit 1));
      else
        -- (6b) LOS MONTOS QUE LA OPCIÓN PIDE y Edgar escribe (el capital y el interés de su estado de cuenta) se leen aquí, antes
        -- de llegar a la puerta: con coma decimal no se leen (se pide con punto), y lo que entra a la puerta va limpio («1,000.00»
        -- → «1000.00»). (C-F2) Con un blanco dentro del número («1 400.00») tampoco se leen: no es un monto
        c := case when jsonb_typeof(d->'campos') = 'object' then d->'campos' end;
        if c is not null then
          foreach v_id in array fn_bandeja_opcion_pide(v_op) loop
            if v_id in ('p_capital', 'p_interes') and nullif(btrim(coalesce(c->>v_id, '')), '') is not null then
              v_int := fn_bandeja_monto_escrito(c->>v_id);
              if v_int = 'coma' then
                v_falta := 'Escribe los centavos con punto, como 61.37.';
              elsif v_int = 'espacio' or fn_bandeja_num(v_int) is null or fn_bandeja_num(v_int) < 0 then
                v_falta := coalesce(v_falta, 'Eso no es un monto: escríbelo con números, como 61.37.');
              else
                c := c || jsonb_build_object(v_id, v_int);
              end if;
            end if;
          end loop;
        end if;
        o := jsonb_strip_nulls(jsonb_build_object(
               'opcion', v_i, 'llamar', v_op->>'llamar', 'huella', fn_bandeja_opcion_huella(v_op),
               'pide', nullif(to_jsonb(fn_bandeja_opcion_pide(v_op)), '[]'::jsonb),
               'campos', c));
        v_texto := fn_bandeja_opcion_texto(v_op, m.monto, m.id);
        -- (6b) «CON LO QUE DICE SU ESTADO DE CUENTA», con los dos montos ya escritos: el texto dice LO QUE ENTRA (es lo que queda en
        -- «Registrado: …» y en «Lo que contestaste estos días»), no la pregunta («Dime cuánto bajó la deuda…»)
        if v_falta is null and v_op->>'llamar' = 'fn_prestamo_cuota' and v_op->'pide' ?& array['p_capital', 'p_interes']
           and fn_bandeja_num(c->>'p_capital') is not null and fn_bandeja_num(c->>'p_interes') is not null then
          v_texto := format('Es un pago a %s: %s (%s bajan la deuda y %s son intereses, según su estado de cuenta).',
                            coalesce((select p.prestamista from prestamos p
                                       where p.id = case when coalesce(v_op->'args'->>'p_prestamo', '') ~ c_uuid
                                                         then (v_op->'args'->>'p_prestamo')::uuid end), 'un préstamo'),
                            v_usd, fn_bandeja_usd(fn_bandeja_num(c->>'p_capital')), fn_bandeja_usd(fn_bandeja_num(c->>'p_interes')));
        end if;
      end if;
    else
      raise exception using errcode = '22023',
        message = format('«%s» no está en la lista de lo que la Bandeja sabe registrar.', coalesce(p_accion, ''));
  end case;
  return jsonb_strip_nulls(jsonb_build_object(
    'ok', v_falta is null, 'accion', p_accion, 'datos', o, 'texto', v_texto, 'falta', v_falta, 'pide_obra', case when v_pide then true end,
    'cambio', case when v_cambio then true end,
    -- (quinta vuelta) LA OPCIÓN DEL BANCO QUE SE VALIDÓ, tal cual la guarda c6 (su puerta y sus argumentos): la pantalla la compara
    -- con el botón que Edgar tocó y, si no es la misma, no enseña la caja (el segundo candado de «el botón que toco es lo que se
    -- registra»; el primero es el número de la opción EN LA BASE, que la pantalla ya no cuenta sobre su lista recortada)
    'opcion_banco', case when p_accion = 'banco' and v_falta is null
                         then jsonb_build_object('llamar', v_op->>'llamar', 'args', coalesce(v_op->'args', '{}'::jsonb)) end,
    -- (C-F64) lo que falta por decir de un cargo compartido
    'pide', case when p_accion = 'compartido' then o->'pide' end, 'pide_cuenta', case when p_accion = 'compartido' then o->'pide_cuenta' end,
    'sugerido', case when p_accion = 'compartido' then o->'sugerido' end)) || v_rec;
end $$;
$mx_l02$;
  execute $mx_l02$
revoke execute on function public.fn_bandeja_validar(uuid, text, jsonb) from public, anon, service_role;
$mx_l02$;
  execute $mx_l02$
grant  execute on function public.fn_bandeja_validar(uuid, text, jsonb) to authenticated;
$mx_l02$;
  execute $mx_l02$
comment on function public.fn_bandeja_validar(uuid, text, jsonb) is 'c17: valida una acción de la lista cerrada para un movimiento pendiente contra las cuentas, las obras, las facturas y los montos de la base: {ok, accion, datos, texto llano, falta, pide_obra, cambio, opcion_banco (de una opción de c6: su puerta y sus argumentos)}. (C-F64) «compartido» (parte de la empresa y parte de Edgar) lleva además pide, pide_cuenta, sugerido, recordar y recuerda_hoy, y siempre su texto. No escribe nada. Otra acción, 22023.';
$mx_l02$;

  v_paso := 'fn_bandeja_recordar(uuid,text,jsonb,boolean,text)';
  execute $mx_l02$
create or replace function public.fn_bandeja_recordar(p_movimiento uuid, p_accion text, p_datos jsonb, p_solo boolean, p_origen text)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_quien uuid;
  m       movimientos_banco;
  c       jsonb;
  t       jsonb;
  v_txt   text;
  v_solo  boolean;
  v_pid   text;
  v_sg    text;
  sg      jsonb;
  r       bandeja_memoria;
begin
  v_quien := fn_bandeja_quien();
  select * into m from movimientos_banco where id = p_movimiento;
  if not found then
    return null;
  end if;
  c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
  -- (lo que sugería la descripción de ESTE movimiento: con ello se sabe después si otro del mismo nombre es lo mismo)
  sg := case when m.monto < 0 then fn_bandeja_sugerida(m.desc_norm) end;
  v_sg := case when sg is not null then (sg->>'accion') || '|' || coalesce(sg->>'cuenta', '') end;
  if not (c ? 'clave') or (c->>'clase') not in ('comercio', 'zelle_a', 'zelle_de', 'deposito', 'procesador')
     or p_accion not in ('gasto', 'personal', 'cobro', 'anticipo', 'prestamo', 'aporte', 'traspaso', 'cuadrilla', 'contratista', 'otro_ingreso',
                         'compartido') then
    return null;   -- no dice quién (un cheque, el cajero) o no es algo que se recuerde (una opción de c6)
  end if;
  -- (un procesador de tarjetas deposita lo de MUCHOS clientes: de él no se recuerda «paga la obra X»)
  if c->>'clase' = 'procesador' and p_accion in ('cobro', 'anticipo') then
    return null;
  end if;
  -- (cuarta vuelta) LO QUE SALE HACIA UN PRESTAMISTA es la cuota de un préstamo: de él no se recuerda «es un gasto» (las cuotas
  -- siguientes dejaban de avisar y salían como «Intereses · ya me lo dijiste», y con «que entre solo» entraban sin un toque)
  if m.monto < 0 and p_accion in ('gasto', 'personal', 'contratista', 'cuadrilla', 'compartido') and fn_bandeja_prestamista(m.desc_norm) is not null then
    return null;
  end if;
  -- (sexta vuelta) ni lo de una línea de crédito dada de alta: la app ya la reconoce por cómo la escribe el banco, y la clave de
  -- su contraparte puede ser la misma que la de las cuotas de un préstamo a plazo del mismo prestamista
  -- (6b: sea cual sea la respuesta —también la que entra con su porqué—: la tarjeta de una línea no ofrece «Recordarlo», y lo
  -- dice fn_bandeja_leer con `no_recordar`)
  if (p_accion = 'prestamo' and coalesce(p_datos->>'linea', '') = 'true') or fn_bandeja_prestamista(m.desc_norm)->>'por' = 'linea' then
    return null;
  end if;
  case p_accion
    when 'gasto' then
      t := jsonb_strip_nulls(jsonb_build_object(
             'cuenta', p_datos->>'cuenta',
             'obra', case when (select k.regla_obra from cuentas k where k.codigo = p_datos->>'cuenta') = 'obligatoria' then 'dia' end));
      v_txt := format('%s → %s%s', c->>'nombre', fn_bandeja_cuenta_llana(p_datos->>'cuenta'),
                      case when t ? 'obra' then ' (la obra, la del día de la cuadrilla; si no, te la pregunto)' else '' end);
    when 'compartido' then
      -- (2-ene-2027, C-F64) LA PROPORCIÓN Y LA CUENTA, nunca los montos ni una obra fija: el mes que viene salen los dos montos de ESE
      -- cargo. Nunca entra solo
      if m.monto >= 0 or coalesce(p_datos->>'pct', '') !~ '^[0-9]{1,3}(\.[0-9]{1,6})?$' or p_datos->>'cuenta' is null then
        return null;
      end if;
      t := jsonb_strip_nulls(jsonb_build_object(
             'cuenta', p_datos->>'cuenta', 'pct', p_datos->>'pct',
             'obra', case when (select k.regla_obra from cuentas k where k.codigo = p_datos->>'cuenta') = 'obligatoria' then 'dia' end));
      v_txt := format('%s → %s %% de la empresa («%s») y %s %% tuyo%s', c->>'nombre', fn_bandeja_pct_llano((t->>'pct')::numeric),
                      fn_bandeja_cuenta_llana(t->>'cuenta'), fn_bandeja_pct_llano(100 - (t->>'pct')::numeric),
                      case when t ? 'obra' then ' (la obra, la del día de la cuadrilla; si no, te la pregunto)' else '' end);
    when 'personal' then
      -- (23-dic, C-F45) EN UN DEPÓSITO: lo recordado de ese remitente como cobro o anticipo NO se pisa (fn_bandeja_hacer lo dice en
      -- la nota); y «mío» solo se recuerda de una persona por Zelle (lo siguiente de un depósito sin nombre, o de una empresa,
      -- puede ser otra cosa). Se guarda cuál de las dos era (`tipo`)
      if m.monto > 0 and exists (select 1 from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa and bm.accion in ('cobro', 'anticipo')) then
        return null;
      end if;
      if m.monto > 0 and p_datos->>'tipo' = 'mio' and c->>'clase' <> 'zelle_de' then
        return null;
      end if;
      t := case when m.monto > 0 and p_datos->>'tipo' in ('mio', 'devolucion') then jsonb_build_object('tipo', p_datos->>'tipo') else '{}'::jsonb end;
      v_txt := case when t->>'tipo' = 'mio' then format('%s → lo que te manda es tuyo, no de la empresa', c->>'nombre')
                    else format('%s → es tuyo, no de la empresa', c->>'nombre') end;
    when 'cobro', 'anticipo' then
      select min(x->>'proyecto_id') into v_pid from jsonb_array_elements(coalesce(p_datos->'facturas', '[]'::jsonb)) x
      having count(distinct x->>'proyecto_id') = 1;
      v_pid := coalesce(p_datos->>'proyecto_id', v_pid);
      if v_pid is null then
        return null;   -- cobró facturas de varias obras: no hay un cliente que recordar
      end if;
      t := jsonb_build_object('proyecto_id', v_pid);
      v_txt := format('%s → paga la obra %s', c->>'nombre', coalesce((select p.nombre from proyectos p where p.id = v_pid), v_pid));
      p_accion := 'cobro';
    when 'prestamo' then
      t := jsonb_strip_nulls(jsonb_build_object('prestamo_id', p_datos->>'prestamo_id', 'prestamista', p_datos->>'prestamista',
                                                'cuenta', p_datos->>'cuenta'));
      v_txt := format('%s → dinero de un préstamo (%s)', c->>'nombre', coalesce(p_datos->>'prestamista', 'un prestamista'));
    when 'aporte' then
      t := jsonb_build_object('tipo', p_datos->>'tipo');
      v_txt := format('%s → dinero tuyo a la empresa', c->>'nombre');
    when 'traspaso' then
      t := jsonb_build_object('cuenta', p_datos->>'cuenta');
      v_txt := format('%s → entre tus cuentas (%s)', c->>'nombre', coalesce((select k.nombre from cuentas k where k.codigo = p_datos->>'cuenta'), ''));
    when 'cuadrilla' then
      t := jsonb_build_object('usuario_id', p_datos->>'usuario_id');
      v_txt := format('%s → pago a la cuadrilla', c->>'nombre');
    when 'contratista' then
      t := jsonb_strip_nulls(jsonb_build_object('proveedor_id', p_datos->>'proveedor_id'));
      v_txt := format('%s → pago a un subcontratista (te pregunto la obra)', c->>'nombre');
    else
      t := jsonb_build_object('cuenta', p_datos->>'cuenta');
      v_txt := format('%s → otros ingresos', c->>'nombre');
  end case;
  -- «que entre solo»: solo un comercio, y solo lo que NO lleva obra (un gasto general, o algo personal). Un costo de obra se
  -- PROPONE cada vez con la obra del día: qué obra fue no lo sabe una regla, y de esas compras suele llegar el recibo
  -- (14-dic, C-F30) ni el material a la bodega (13xx): es material de obras, que se decide cada vez
  v_solo := coalesce(p_solo, false) and c->>'clase' = 'comercio'
            and (p_accion = 'personal' or (p_accion = 'gasto' and not (t ? 'obra') and coalesce(t->>'cuenta', '') not like '13%'));
  perform set_config('mx_bandeja.escribe', 'bandeja_memoria', true);
  insert into bandeja_memoria as bm (clave, nombre, clase, accion, datos, texto, solo, activa, origen, creada_por, sugerida, privado, solo_desde)
  values (c->>'clave', c->>'nombre', c->>'clase', p_accion, t, v_txt, v_solo, true,
          case when p_origen in ('grupo', 'dimelo') then p_origen else 'tarjeta' end, v_quien, v_sg,
          -- (el nombre de quien manda o recibe sale de un correo: no va a la IA)
          c->>'clase' in ('zelle_a', 'zelle_de', 'deposito')
          and concat_ws(' ', m.descripcion, m.memo) ~ '[[:alnum:]._%+-]+@[[:alnum:].-]+\.[[:alpha:]]{2,}',
          case when v_solo then clock_timestamp() end)
  on conflict (clave) do update
     set accion = excluded.accion, datos = excluded.datos, texto = excluded.texto, nombre = excluded.nombre, clase = excluded.clase,
         sugerida = excluded.sugerida, privado = excluded.privado,
         -- (lo que ya entraba solo sigue entrando solo si la acción es la misma; si cambia, hay que volver a decirlo)
         solo = excluded.solo or (bm.solo and bm.accion = excluded.accion and bm.datos = excluded.datos and p_solo is null
                                  and not (excluded.datos ? 'obra')),
         -- (desde cuándo: si ya entraba solo con esto mismo, desde entonces; si se enciende ahora, desde ahora)
         solo_desde = case when bm.solo and bm.accion = excluded.accion and bm.datos = excluded.datos and not (excluded.datos ? 'obra')
                                and (excluded.solo or p_solo is null) then coalesce(bm.solo_desde, clock_timestamp())
                           when excluded.solo then clock_timestamp() end,
         activa = true, origen = excluded.origen, cambiada_por = v_quien, cambiada_el = now()
  returning * into r;
  perform set_config('mx_bandeja.escribe', '', true);
  return jsonb_strip_nulls(jsonb_build_object(
    'clave', r.clave, 'nombre', r.nombre, 'texto', r.texto, 'solo', r.solo,
    'solo_no', case when coalesce(p_solo, false) and not r.solo
                    then case when t ? 'obra' then 'Lo que va a una obra no entra solo: te lo propongo cada vez con la obra del día.'
                              when p_accion = 'compartido' then 'Lo que es parte de la empresa y parte tuyo no entra solo: te lo propongo cada vez, ya repartido.'
                              when coalesce(t->>'cuenta', '') like '13%' then 'El material a la bodega no entra solo: te lo pregunto cada vez.'
                              else 'Solo los cargos de un comercio (un gasto general o algo personal) pueden entrar solos.' end end));
end $$;
$mx_l02$;
  execute $mx_l02$
revoke execute on function public.fn_bandeja_recordar(uuid, text, jsonb, boolean, text) from public, anon, service_role;
$mx_l02$;
  execute $mx_l02$
grant  execute on function public.fn_bandeja_recordar(uuid, text, jsonb, boolean, text) to authenticated;
$mx_l02$;
  execute $mx_l02$
comment on function public.fn_bandeja_recordar(uuid, text, jsonb, boolean, text) is 'c17: guarda en bandeja_memoria lo que Edgar dijo de la contraparte de ese movimiento (la plantilla de la acción, sin obra fija ni factura); «solo» únicamente para un comercio con un gasto que no lleva obra o con algo personal. Nulo si la contraparte no dice quién, si es un procesador de tarjetas (cobra por muchos clientes) o si la acción no se recuerda; y, de un depósito personal (C-F45), si lo recordado de ese remitente es un cobro o un anticipo (no se pisa) o si «mío» no viene de una persona por Zelle.';
$mx_l02$;

  v_paso := 'fn_bandeja_puerta(uuid,text,jsonb,text)';
  execute $mx_l02$
create or replace function public.fn_bandeja_puerta(p_movimiento uuid, p_accion text, p_datos jsonb, p_motivo text default null)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  d       jsonb := coalesce(p_datos, '{}'::jsonb);
  m       movimientos_banco;
  x       jsonb;
  v_args  jsonb;
  v_fn    text;
  v_sql   text;
  v_res   jsonb;
  p       text;
begin
  perform fn_bandeja_quien();
  select * into m from movimientos_banco where id = p_movimiento;
  case p_accion
    when 'gasto' then
      -- (C-F47) CON LOS GASTOS QUE LO SUMAN: una línea por gasto; la cuenta, la obra, el CO y el monto los toma la puerta de cada uno
      if jsonb_typeof(d->'recibos') = 'array' then
        -- (si ya están TODOS en el libro por sus recibos, el cargo casa con ellos: ni un asiento más, y sirve con el mes cerrado)
        if fn_bandeja_suma_lineas(m.cuenta, d->'recibos') is not null then
          return fn_banco_casar_con(m.id, jsonb_build_object('lineas', fn_bandeja_suma_lineas(m.cuenta, d->'recibos')), p_motivo);
        end if;
        return fn_banco_clasificar(m.id, (select jsonb_agg(jsonb_build_object('recibo', t.a)) from jsonb_array_elements(d->'recibos') t(a)), p_motivo);
      end if;
      -- (14-dic, C-F30) REPARTIDO ENTRE OBRAS: una línea por obra, con su parte (ya validadas: suman el cargo al centavo)
      if jsonb_typeof(d->'partes') = 'array' then
        return fn_banco_clasificar(m.id, (select jsonb_agg(jsonb_build_object('cuenta', d->>'cuenta', 'proyecto_id', t.a->>'proyecto_id',
                                                                              'monto', t.a->>'monto') order by t.n)
                                            from jsonb_array_elements(d->'partes') with ordinality as t(a, n)), p_motivo);
      end if;
      -- (20-dic, C-F43) CON SU GASTO DE OPERACIONES SIN FOTO: la línea lleva el recibo (y «exacto», si entra solo: la puerta exige
      -- entonces que siga siendo el único). La cuenta, la obra y el CO que van aquí son los que la validación acaba de leer del
      -- gasto (fn_bandeja_validar: si la pantalla mandó otros, ya contestó «cambió» y no se llega aquí). La puerta los toma otra
      -- vez del gasto, con él ya quieto, y si entre la validación y el candado cambiaron, no registra
      if d ? 'recibo' then
        return fn_banco_clasificar(m.id, jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
                 'cuenta', d->>'cuenta', 'proyecto_id', d->>'proyecto_id', 'co', d->>'co', 'recibo', d->'recibo',
                 'exacto', case when d->>'exacto' = 'true' then true end))), p_motivo);
      end if;
      return fn_banco_clasificar(m.id, jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
               'cuenta', d->>'cuenta', 'proyecto_id', d->>'proyecto_id'))), p_motivo);
    when 'personal' then
      return fn_banco_clasificar(m.id, jsonb_build_array(jsonb_build_object('cuenta', '3200')), p_motivo);
    when 'compartido' then
      -- (2-ene-2027, C-F64) PARTE DE LA EMPRESA Y PARTE DE EDGAR: un asiento con dos líneas (ya validadas: suman el cargo al centavo). La
      -- obra, solo en la de la empresa. Cada línea dice de quién es y qué parte
      return fn_banco_clasificar(m.id, jsonb_build_array(
               jsonb_strip_nulls(jsonb_build_object('cuenta', d->>'cuenta', 'monto', d->>'empresa', 'proyecto_id', d->>'proyecto_id',
                                                    'memo', format('Parte de la empresa (%s %%)', fn_bandeja_pct_llano((d->>'pct')::numeric)))),
               jsonb_build_object('cuenta', '3200', 'monto', d->>'mio',
                                  'memo', format('Parte de Edgar (%s %%)', fn_bandeja_pct_llano(100 - (d->>'pct')::numeric)))), p_motivo);
    when 'cobro' then
      -- cada factura: lo que va a lo que se le debe y, si lo hay, lo que va a su retención
      select jsonb_agg(z.a order by z.n, z.k) into v_args
        from (select t.n, 1 as k,
                     jsonb_build_object('factura_id', (t.a->>'id')::bigint,
                                        'monto', ((t.a->>'monto')::numeric - coalesce((t.a->>'retencion')::numeric, 0))::text) as a
                from jsonb_array_elements(d->'facturas') with ordinality as t(a, n)
               where (t.a->>'monto')::numeric - coalesce((t.a->>'retencion')::numeric, 0) > 0
              union all
              select t.n, 2, jsonb_build_object('factura_id', (t.a->>'id')::bigint, 'monto', t.a->>'retencion', 'es_retencion', true)
                from jsonb_array_elements(d->'facturas') with ordinality as t(a, n)
               where coalesce((t.a->>'retencion')::numeric, 0) > 0) z;
      if d ? 'comision' then
        v_args := v_args || jsonb_build_array(jsonb_build_object('comision', d->>'comision'));
      end if;
      return fn_banco_cobrar(m.id, v_args, p_motivo);
    when 'anticipo' then
      return fn_banco_cobrar(m.id, jsonb_build_array(jsonb_build_object('proyecto_id', d->>'proyecto_id', 'monto', m.monto::text)), p_motivo);
    when 'prestamo', 'aporte', 'otro_ingreso' then
      -- (sexta vuelta) el pago de una línea de crédito con intereses: lo que baja la deuda a su cuenta y los intereses a su gasto
      -- (las dos líneas suman el cargo al centavo; si todo fue de intereses, una sola)
      if p_accion = 'prestamo' and m.monto < 0 and coalesce(fn_bandeja_num(d->>'interes'), 0) > 0 then
        return fn_banco_clasificar(m.id, case when fn_bandeja_num(d->>'interes') >= abs(m.monto)
                 then jsonb_build_array(jsonb_build_object('cuenta', d->>'cuenta_interes'))
                 else jsonb_build_array(
                        jsonb_build_object('cuenta', d->>'cuenta', 'monto', (abs(m.monto) - fn_bandeja_num(d->>'interes'))::text),
                        jsonb_build_object('cuenta', d->>'cuenta_interes', 'monto', fn_bandeja_num(d->>'interes')::text)) end, p_motivo);
      end if;
      return fn_banco_clasificar(m.id, jsonb_build_array(jsonb_build_object('cuenta', d->>'cuenta')), p_motivo);
    when 'traspaso' then
      return fn_banco_transferencia(m.id, d->>'cuenta', p_motivo);
    when 'cuadrilla' then
      execute 'select public.fn_jornal_pago($1)'
        using jsonb_build_object('movimiento_id', m.id, 'usuario_id', d->>'usuario_id') into v_res;
      return v_res;
    when 'contratista' then
      return fn_banco_clasificar(m.id, jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
               'cuenta', '5200', 'proyecto_id', d->>'proyecto_id',
               'tercero_tipo', case when d ? 'proveedor_id' then 'proveedor' end, 'tercero_id', d->>'proveedor_id'))), p_motivo);
    when 'banco' then
      -- la opción de c6, TAL CUAL la guardó (la huella ya se comprobó al validar): su puerta y sus argumentos; de fuera solo
      -- entran los datos que ella misma pide (el capital y el interés de una cuota) y el motivo
      x := m.propuesta->'opciones'->((d->>'opcion')::int);
      v_fn := x->>'llamar';
      v_args := coalesce(x->'args', '{}'::jsonb) || jsonb_build_object('p_movimiento', m.id);
      foreach p in array fn_bandeja_opcion_pide(x) loop
        if p not in ('p_motivo', 'p_notas', 'p_partidas.motivo') then
          v_args := v_args || jsonb_build_object(p, btrim(d->'campos'->>p));
        end if;
      end loop;
      if p_motivo is not null then
        if v_fn = 'fn_banco_pagar_proveedor' then
          v_args := v_args || jsonb_build_object('p_partidas', jsonb_build_object(
                      'motivo', p_motivo,
                      'partidas', case when jsonb_typeof(v_args->'p_partidas') = 'array' then v_args->'p_partidas'
                                       else v_args->'p_partidas'->'partidas' end));
        else
          v_args := v_args || jsonb_build_object(case when v_fn = 'fn_banco_cobrar' then 'p_notas' else 'p_motivo' end, p_motivo);
        end if;
      end if;
      select format('select public.%I(%s)', pr.proname,
                    string_agg(format('%I => %s', a.nombre,
                                      case when a.tipo = 'jsonb'::regtype::oid then format('($1->%L)', a.nombre)
                                           else format('($1->>%L)::%s', a.nombre, a.tipo::regtype) end), ', ' order by a.i))
        into v_sql
        from pg_proc pr
        cross join lateral (select n.nombre, t.tipo, n.i
                              from unnest(pr.proargnames) with ordinality as n(nombre, i)
                              join unnest(pr.proargtypes::oid[]) with ordinality as t(tipo, i) using (i)) a
       where pr.pronamespace = 'public'::regnamespace and pr.proname = v_fn and v_fn = any (fn_bandeja_puertas())
         and v_args ? a.nombre
       group by pr.oid, pr.proname
       limit 1;
      if v_sql is null then
        raise exception using errcode = 'MX008', message = 'Esa opción se contesta en «Más opciones».';
      end if;
      execute v_sql using v_args into v_res;
      return v_res;
    else
      raise exception using errcode = '22023', message = 'Esa acción no tiene puerta.';
  end case;
end $$;
$mx_l02$;
  execute $mx_l02$
revoke execute on function public.fn_bandeja_puerta(uuid, text, jsonb, text) from public, anon, service_role;
$mx_l02$;
  execute $mx_l02$
grant  execute on function public.fn_bandeja_puerta(uuid, text, jsonb, text) to authenticated;
$mx_l02$;
  execute $mx_l02$
comment on function public.fn_bandeja_puerta(uuid, text, jsonb, text) is 'c17: llama a la puerta de c6 (o de c10) de una acción ya validada, con el motivo que se le dé (o ninguno). Lo que la puerta rechace, lo lanza. La usa fn_bandeja_hacer; por sí sola no deja rastro.';
$mx_l02$;

  v_paso := 'fn_bandeja_hacer(uuid,text,jsonb,jsonb)';
  execute $mx_l02$
create or replace function public.fn_bandeja_hacer(p_movimiento uuid, p_accion text, p_datos jsonb default '{}'::jsonb,
                                                   p_opciones jsonb default '{}'::jsonb)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_quien  uuid;
  op       jsonb := case when jsonb_typeof(p_opciones) = 'object' then p_opciones else '{}'::jsonb end;
  v_fuente text;
  v_motivo text;
  v_corrio text;
  m        movimientos_banco;
  mem      bandeja_memoria;
  v        jsonb;
  d        jsonb;
  c        jsonb;
  x        jsonb;
  pr       jsonb;
  v_res    jsonb;
  v_fr     jsonb;
  v_tok    text;
  v_mot    text;
  v_c6     text;
  v_c6f    text;
  v_propio text;
  v_txt    text;
  v_con    boolean := false;
  v_lev    boolean;
  v_libre  boolean;
  v_antes  boolean;
  v_cobra  boolean;
  v_as0    uuid;
  v_hecho  uuid := gen_random_uuid();
  v_marc   jsonb := '[]'::jsonb;
  v_cobro  uuid;
  v_nuevo  boolean := false;
  v_tanda  uuid;
  v_otro   uuid;
  v_ia     jsonb;
  v_ia_ig  jsonb;
  v_mem    jsonb;
  v_tar    jsonb;
  v_nota   text;
  v_num    text;
  v_fac    text[];
  v_hay    text;
  p        text;
  v_dup0   text;
  v_prop0  jsonb;
  v_esp    boolean;
  sf       jsonb;
  v_sft    text;
  v_mio    boolean := false;
  v_corto  boolean := false;   -- (23-dic, revisión) el porqué de «es mío» llegó con menos de 3 letras o números
  v_exa    text;
  v_flojo  boolean := false;
  v_visto  boolean := false;   -- (24-dic: la tarjeta ya nombró los recibos por los que la puerta pregunta)
  v_linea  text;
  v_regla  text;
  c_regla  constant text := '^(MX[0-9A-Z]+|22023|22007|23514)$';
  c_expl   constant text := '(propone un cobro o una factura que explica este depósito|Este depósito lo explica)';
begin
  v_quien := fn_bandeja_quien();
  v_fuente := coalesce(nullif(op->>'fuente', ''), 'recomendacion');
  v_motivo := nullif(btrim(regexp_replace(coalesce(op->>'motivo', ''), '\s+', ' ', 'g')), '');
  v_corrio := case when op->>'corrio' = 'rutina' then 'rutina' else 'pantalla' end;
  v_tanda := case when v_fuente = 'grupo' and coalesce(op->>'tanda', '') ~ '^[0-9a-fA-F-]{36}$' then (op->>'tanda')::uuid end;
  if p_movimiento is null then
    raise exception using errcode = '22023', message = 'Falta el movimiento.';
  end if;
  if v_fuente not in ('recomendacion', 'dimelo', 'grupo', 'solo', 'mas') then
    raise exception using errcode = '22023', message = 'La fuente no es una de las de la Bandeja.';
  end if;
  perform pg_advisory_xact_lock(820261121, hashtext('bandeja:' || p_movimiento::text));
  v := fn_bandeja_validar(p_movimiento, p_accion, p_datos);
  if not coalesce((v->>'ok')::boolean, false) then
    return jsonb_strip_nulls(jsonb_build_object('hecho', false, 'movimiento_id', p_movimiento, 'por_que', v->>'falta',
                                                'pide_obra', v->'pide_obra', 'cambio', v->'cambio', 'fuera', v->'fuera',
                                                -- (C-F64) de un cargo compartido, lo que falta por decir (el número, la categoría)
                                                'campos', v->'pide', 'pide', v->'pide', 'pide_cuenta', v->'pide_cuenta', 'sugerido', v->'sugerido'));
  end if;
  d := v->'datos';
  select * into m from movimientos_banco where id = p_movimiento;
  c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
  v_antes := m.estado <> 'pendiente';   -- (un cargo ya registrado cuyo recibo llegó después)
  v_as0 := m.asiento_id;
  v_dup0 := m.duplicado::text;
  v_prop0 := m.propuesta;
  -- (23-dic, C-F45) «ES MÍO, NO DE LA EMPRESA» EN UN DEPÓSITO (personal con tipo «mio»). v_regla: la línea que queda en el libro
  -- cuando lo de ese remitente ya está recordado como suyo (una persona por Zelle) y Edgar lo confirma con un toque
  v_mio := p_accion = 'personal' and m.monto > 0 and coalesce(d->>'tipo', '') = 'mio' and m.estado = 'pendiente';
  -- (23-dic, revisión) SU PORQUÉ NO ES UNA O DOS LETRAS. Los demás porqués de la app piden al menos 3 caracteres (deshacer, separar
  -- un gasto de su cargo, ignorar un movimiento); este entraba con «a», «..» o «12» y así quedaba escrito en el libro. Ahora, con
  -- menos de 3 letras o números, es como no haber escrito nada: no se registra, se dice que es muy corto y se pide otra vez (ni
  -- lo cubre la línea de su regla: si escribió algo, que diga algo). El freno que hubiera sigue en pie, con su huella
  v_corto := v_mio and v_motivo is not null and length(regexp_replace(v_motivo, '[^A-Za-z0-9áéíóúüñÁÉÍÓÚÜÑ]', '', 'g')) < 3;
  if v_corto then
    v_motivo := null;
  end if;
  if v_mio and not v_corto and v_fuente in ('recomendacion', 'dimelo', 'mas') and (c ? 'clave') and exists (select 1 from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa and bm.accion = 'personal'
                     and bm.clase = 'zelle_de' and coalesce(bm.datos->>'tipo', 'mio') = 'mio') then
    v_regla := format('Dinero personal del dueño que entró a la cuenta de la empresa (%s): regla suya en la Bandeja, confirmada con un toque', c->>'nombre');
  end if;
  -- ¿c6 no tenía otra explicación para este movimiento? (lo que guardó la última vez que lo miró)
  v_c6 := coalesce(m.propuesta->>'motivo', 'sin_propuesta');
  -- (14-dic, integración, C-F36) lo que dice un freno del banco de un PAGO EN LÍNEA DE QUICKBOOKS que una factura (o una suma)
  -- explica: es esa factura, no «un cobro ya anotado» (aunque un cobro anotado de otro monto siga libre y el motivo de c6 lo diga)
  v_c6f := case when m.propuesta->'pago_qb'->>'clase' = 'pago' and m.propuesta->'pago_qb'->>'resultado' in ('unica', 'varias', 'suma', 'sumas')
                then 'deposito_sin_cobro' else v_c6 end;
  v_libre := v_c6 in ('sin_ticket', 'clasificar', 'dudosa', 'sin_propuesta')
             and not (m.posible_duplicado_de is not null and m.duplicado is null);
  -- LO QUE ENTRA SOLO se comprueba aquí otra vez, entero (la rutina ya lo
  -- filtró): un cargo de un comercio con regla «que entre solo», de algo
  -- personal o de un gasto que NO lleva obra, hasta el tope, sin otra
  -- explicación de c6, sin sospecha de duplicado, nunca deshecho, y descrito
  -- por el banco como cuando Edgar puso la regla (fn_bandeja_memoria_vale).
  -- Y no lleva un motivo escrito por nadie: si la puerta, hoy, lo frena, no
  -- entra.
  -- (14-dic, C-F31) LO QUE YA ESPERABA, CON LA REGLA: Edgar toca «Aplicar a
  -- los que esperan» en una regla «que entre solo» y fn_bandeja_solo le pasa
  -- aquí, uno a uno, los cargos de ese comercio (fuente «grupo», con su tanda
  -- y ya_esperaban: lo decidió él, de una vez). Se comprueba lo mismo que en
  -- lo que entra solo, menos «llegó después de la regla» (es justo lo que ya
  -- esperaba), y además que lo que se registra es lo que dice la regla (su
  -- cuenta). Tampoco lleva motivo.
  v_esp := v_fuente = 'grupo' and coalesce(op->>'ya_esperaban', '') = 'true';
  if v_fuente = 'solo' and d ? 'recibo' then
    -- (20-dic, C-F43) EL CARGO QUE ENTRA SOLO CON SU GASTO DE OPERACIONES SIN FOTO. No es de una regla de comercio, y lleva obra: la
    -- del gasto que Edgar anotó (no la supone nadie). Entra solo únicamente si la validación acaba de decir que es el caso exacto y
    -- único (`exacto`: fn_bandeja_sin_foto, mirado ahora; la puerta del banco lo exige otra vez con el cargo y el recibo tomados),
    -- con lo de «entra solo» y su casilla encendidos, sin sospecha de duplicado (ni contestada: la regla tampoco lo da por único
    -- —fue_duplicado—, y aquí se exige otra vez), y si nadie deshizo antes un registro de este cargo (ni aquí ni en Banco). Sin
    -- tope: la obra no es una suposición. Tampoco lleva motivo
    if not (m.monto < 0 and p_accion = 'gasto' and coalesce(d->>'exacto', '') = 'true' and not v_antes
            and m.posible_duplicado_de is null
            and coalesce((select g.solo and g.solo_sin_foto from bandeja_config g where g.id = 1), false)
            and not exists (select 1 from bandeja_hechos h where h.movimiento_id = m.id and h.deshecho_el is not null)
            and not exists (select 1 from banco_casados bc where bc.movimiento_id = m.id and bc.deshecho_el is not null)) then
      return jsonb_build_object('hecho', false, 'movimiento_id', m.id, 'por_que', 'Esto no puede entrar solo: se te pregunta.');
    end if;
    v_motivo := null;
  elsif v_fuente = 'solo' or v_esp then
    select * into mem from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa and bm.solo and bm.accion = p_accion;
    if not (m.monto < 0 and c->>'clase' = 'comercio' and p_accion in ('gasto', 'personal') and v_libre and v_c6 = 'sin_ticket'
            and m.posible_duplicado_de is null and not (d ? 'proyecto_id')
            -- (14-dic, C-F30) ni lo repartido entre obras, ni el material a la bodega: son de obras, se deciden cada vez
            and not (d ? 'partes') and coalesce(d->>'cuenta', '') not like '13%'
            -- (cuarta vuelta) ni lo que sale hacia un prestamista (la cuota de un préstamo), ni lo que ya esperaba en la Bandeja
            -- cuando se puso la regla («que lo SIGUIENTE entre solo»; C-F31: salvo con el toque de Edgar)
            and fn_bandeja_prestamista(m.desc_norm) is null
            and (v_esp or mem.solo_desde is null or m.importado_el > mem.solo_desde)
            and (not v_esp or p_accion = 'personal' or d->>'cuenta' is not distinct from mem.datos->>'cuenta')
            and (p_accion = 'personal' or (select k.regla_obra from cuentas k where k.codigo = d->>'cuenta') is distinct from 'obligatoria')
            and coalesce((select g.solo and abs(m.monto) <= g.solo_tope from bandeja_config g where g.id = 1), false)
            and mem.clave is not null
            and fn_bandeja_memoria_vale(p_accion || '|' || coalesce(d->>'cuenta', ''), mem.sugerida, m.desc_norm)
            and not exists (select 1 from bandeja_hechos h where h.movimiento_id = m.id and h.deshecho_el is not null)
            -- (23-dic, revisión) ni si un registro de este cargo se deshizo EN BANCO (como arriba, con el gasto sin foto)
            and not exists (select 1 from banco_casados bc where bc.movimiento_id = m.id and bc.deshecho_el is not null)) then
      return jsonb_build_object('hecho', false, 'movimiento_id', m.id,
                                'por_que', case when v_esp then 'Esto no cumple lo que me dijiste para que entre solo: contéstalo en su tarjeta.'
                                                else 'Esto no puede entrar solo: se te pregunta.' end);
    end if;
    v_motivo := null;
  end if;
  -- lo que una opción de c6 pide además del motivo (el capital y el interés de una cuota)
  if p_accion = 'banco' then
    foreach p in array fn_bandeja_opcion_pide(m.propuesta->'opciones'->((d->>'opcion')::int)) loop
      if p not in ('p_motivo', 'p_notas', 'p_partidas.motivo') and nullif(btrim(coalesce(d->'campos'->>p, '')), '') is null then
        return jsonb_build_object('hecho', false, 'movimiento_id', m.id,
                                  'campos', to_jsonb(fn_bandeja_opcion_pide(m.propuesta->'opciones'->((d->>'opcion')::int))),
                                  'por_que', 'Falta un dato que el banco pide para registrarlo.');
      end if;
    end loop;
  end if;
  -- (sexta vuelta) y el pago de una línea de crédito: cuánto fue de intereses (lo dice su estado de cuenta)
  if p_accion = 'prestamo' and d ? 'pide' then
    return jsonb_build_object('hecho', false, 'movimiento_id', m.id, 'campos', d->'pide',
                              'por_que', 'Falta decir cuánto de este pago fueron intereses (lo dice el estado de cuenta de la línea; si no '
                                         'hubo, pon 0).');
  end if;
  -- 0. LO QUE LA APP YA SABE DE ESE DEPÓSITO. Si el banco mismo nombra a un
  --    PRESTAMISTA, o dice que el dinero lo manda EL PROPIO EDGAR, la
  --    respuesta que lo trata como dinero de un cliente (el cobro de una
  --    factura, un anticipo, un ingreso, la devolución de una compra, o la
  --    opción de c6 que cobra) FRENA, venga de donde venga: de la lista, de
  --    lo que entendió la IA o de un botón del banco. Es el freno de ESTA
  --    capa (c6 no lo tiene en su puerta de cobrar), con su huella como los
  --    demás: Edgar lo lee y, si de verdad es eso, escribe por qué.
  --    (Cuarta vuelta) Y EL CARGO: si el banco mismo dice que ese dinero VA A un
  --    prestamista, es la cuota de un préstamo (una parte baja la deuda y otra
  --    son intereses): registrarlo como un gasto entero, como algo personal o
  --    como un pago por trabajo frena igual (antes entraba al primer toque:
  --    el capital entero quedaba como gasto y la deuda no bajaba). Y en el
  --    depósito de un prestamista también frenan «es dinero mío» y «es un
  --    traspaso»: el desembolso de un préstamo no es capital del dueño.
  if m.monto > 0 and not v_antes then
    v_cobra := p_accion in ('cobro', 'anticipo') or (p_accion = 'banco' and d->>'llamar' = 'fn_banco_cobrar');
    if v_cobra or p_accion in ('otro_ingreso', 'gasto', 'personal', 'aporte', 'traspaso') then
      pr := fn_bandeja_prestamista(m.desc_norm);
      v_txt := case when v_cobra then 'el pago de un cliente' when p_accion = 'otro_ingreso' then 'un ingreso del negocio'
                    when p_accion = 'aporte' then 'dinero tuyo' when p_accion = 'traspaso' then 'dinero entre tus cuentas'
                    when v_mio then 'un ingreso tuyo que cayó aquí' else 'la devolución de una compra' end;
      if pr->>'por' = 'linea' then
        -- (sexta vuelta) lo que llega de una línea de crédito dada de alta
        v_propio := format('El banco dice que este dinero viene de tu línea de crédito de %s: es una deuda, no %s.', pr->>'prestamista', v_txt);
      elsif pr is not null then
        v_propio := format('El banco dice que este dinero lo deposita %s, un prestamista%s: es una deuda, no %s.', pr->>'prestamista',
                           case when (pr->>'conocido')::boolean then ' que ya tienes dado de alta' else '' end, v_txt);
      elsif v_c6 = 'aporte_edgar' and p_accion <> 'aporte' then
        v_propio := format('El banco dice que este dinero lo mandaste tú: es dinero tuyo a la empresa, no %s.', v_txt);
      end if;
    end if;
  elsif m.monto < 0 and not v_antes and p_accion in ('gasto', 'personal', 'contratista', 'cuadrilla', 'compartido') then
    pr := fn_bandeja_prestamista(m.desc_norm);
    if pr->>'por' = 'linea' then
      -- (sexta vuelta) lo que sale hacia una línea de crédito dada de alta es su pago
      v_propio := format('El banco dice que este dinero va a tu línea de crédito de %s: es un pago de la línea —lo que baja la deuda no es un '
                         'gasto, y sus intereses se dicen en su tarjeta—, no %s.', pr->>'prestamista',
                         case p_accion when 'gasto' then 'un gasto entero' when 'personal' then 'algo tuyo'
                                       when 'compartido' then 'un cargo que sea parte de la empresa y parte tuyo' else 'un pago por trabajo' end);
    elsif pr is not null then
      v_propio := format('El banco dice que este dinero va a %s, un prestamista%s: es la cuota de un préstamo —una parte baja la deuda y otra '
                         'son intereses—, no %s.%s', pr->>'prestamista',
                         case when (pr->>'conocido')::boolean then ' que ya tienes dado de alta' else '' end,
                         case p_accion when 'gasto' then 'un gasto entero' when 'personal' then 'algo tuyo'
                                       when 'compartido' then 'un cargo que sea parte de la empresa y parte tuyo' else 'un pago por trabajo' end,
                         case when (pr->>'conocido')::boolean then ''
                              -- (6b) ese prestamista ya tiene algo dado de alta: no es «un préstamo sin dar de alta»
                              when coalesce((pr->>'otra_forma')::boolean, false)
                                then format(' %s tiene %s, pero el banco escribe este cargo de otra forma: avisa a quien te lleva la app '
                                            'antes de contestarlo.', pr->>'prestamista', pr->>'tiene')
                              else ' Ese préstamo todavía no está dado de alta en la app: hay que darlo de alta una vez, con su contrato, y '
                                   'sus cuotas se reparten solas.' end);
    end if;
  end if;
  -- 1. LA PUERTA, SIN MOTIVO: de verdad; o ENSAYADA (se deshace siempre) si la respuesta es de las que c6 pide siempre por
  --    escrito, o si esta capa ya tiene un freno que enseñar (para leer de una vez lo que diga también c6)
  if p_accion in ('personal', 'aporte', 'otro_ingreso') then
    v_fr := fn_bandeja_ensayo(m.id);
  elsif v_propio is not null or p_accion = 'compartido' then
    -- (C-F64) lo compartido lleva siempre su motivo (la parte de Edgar), y con motivo c6 ya no frena: se ensaya antes, entero, como
    -- el gasto de la parte de la empresa, con su cuenta y su obra
    begin
      if p_accion = 'compartido' then
        perform fn_bandeja_puerta(m.id, 'gasto', jsonb_strip_nulls(jsonb_build_object('cuenta', d->>'cuenta', 'proyecto_id', d->>'proyecto_id')), null);
      else
        perform fn_bandeja_puerta(m.id, p_accion, d, null);
      end if;
      raise exception using errcode = 'MXB00', message = 'el ensayo se deshace siempre';
    exception
      when sqlstate 'MXB00' then
        v_fr := null;
      when others then
        if sqlstate !~ c_regla then
          raise;
        end if;
        v_fr := jsonb_build_object('codigo', sqlstate, 'mensaje', sqlerrm);
    end;
  else
    begin
      v_res := fn_bandeja_puerta(m.id, p_accion, d, null);
    exception when others then
      if sqlstate !~ c_regla then
        raise;
      end if;
      v_fr := jsonb_build_object('codigo', sqlstate, 'mensaje', sqlerrm);
    end;
  end if;
  -- (23-dic, C-F45) «ES MÍO» Y HAY ALGO POR COBRAR QUE CASA JUSTO con el depósito, que c6 no nombra (él mira las facturas fechadas
  -- hasta el día del depósito, de una en una o de dos en dos): es un freno de ESTA capa, con su porqué escrito después de leerlo
  if v_mio and v_propio is null and not v_antes
     and (v_fr is null or (v_c6 = 'deposito_parcial' and (v_fr->>'mensaje') ~ c_expl and (v_fr->>'mensaje') !~ '(la factura #|el cobro del)')) then
    v_exa := fn_bandeja_deposito_exacto(m.id);
    if v_exa is not null then
      -- (23-dic, revisión) CON UNA FACTURA QUE NO ESTÁ EN EL LIBRO, «El pago de una factura» no la deja cobrar (no tiene nada por
      -- cobrar en el libro, y la lista ni la enseña): el freno no manda a un botón que va a decir que no. Dice lo que sí se puede:
      -- dejarlo esperando y avisar; o, si de verdad es suyo, escribir por qué
      v_propio := case when v_exa ~ 'no está en el libro$'
                       then format('Ojo: %s. Si este depósito es el pago de esa factura, déjalo esperando y avisa a quien te lleva la app: '
                                   'aquí no se puede registrar como su cobro mientras la factura no esté en el libro.', v_exa)
                       else format('Ojo: %s. Si este depósito es el pago de un cliente, regístralo como su cobro (está en «Más opciones»).', v_exa) end;
      v_fr := null;
    end if;
  end if;
  -- 2. EL FRENO: lo que la puerta dijo sin motivo, y lo que esta capa sabe
  if v_fr is not null or v_propio is not null then
    -- (ya estaba en el libro y casa solo —su recibo, su cobro—: se casa de verdad y no hay nada que registrar)
    if v_fr->>'mensaje' ~ '^Este movimiento casa solo' then
      perform fn_banco_casar(m.id);
      select * into m from movimientos_banco where id = p_movimiento;
      if m.estado <> 'pendiente' then
        return jsonb_build_object('hecho', false, 'resuelto', true, 'movimiento_id', m.id, 'estado', m.estado,
                                  'por_que', 'Esto ya estaba en el libro: quedó casado con ello y no hay que registrarlo otra vez.');
      end if;
    end if;
    -- (cuarta vuelta) un cargo ya registrado cuyo recibo YA QUEDÓ CON OTRA COMPRA (de dos iguales, la otra dijo «es su recibo»): lo
    -- que la tarjeta ofrecía ya no es verdad. c6 lo mira otra vez (quita la marca) y la pantalla se pone al día
    if v_antes and (v_fr->>'mensaje' ~ 'ya casa con otro movimiento'
                    or v_fr->>'mensaje' ~ '^Ese cargo ya está clasificado y no tiene un ticket que haya llegado después') then
      begin
        perform fn_banco_casar(m.id);
      exception when others then
        null;
      end;
      return jsonb_build_object('hecho', false, 'cambio', true, 'movimiento_id', m.id, 'por_que', fn_bandeja_freno_llano(v_fr->>'mensaje', v_c6f));
    end if;
    -- (23-dic, revisión de C-F43) LO QUE LA PUERTA DEL BANCO DICE DEL GASTO DE OPERACIONES con que se iba a registrar (ya no
    -- existe, su categoría ya no tiene cuenta, llegaron otra cuenta, otra obra u otro CO, ya no cuadra, ya no es el único): la
    -- tarjeta que se ve ya no vale. Antes salía con el número interno del gasto («El gasto 4311 de Operaciones…») y mandaba a
    -- «su tarjeta de la Bandeja», que es donde Edgar ya está. Ahora se dice con el día y la obra del gasto, y con `cambio`: la
    -- pantalla lee la tarjeta otra vez. Nada se registró
    if d ? 'recibo' and (v_fr->>'mensaje') ~ '^(El gasto -?[0-9]+ de Operaciones |Con el gasto -?[0-9]+ de Operaciones, )' then
      select format(' (el del %s%s)', fn_bandeja_dia(coalesce(r.fecha, fn_fecha_miami(r.creado))), coalesce(', obra ' || p2.nombre, ''))
        into v_sft
        from recibos r
        left join proyectos p2 on p2.id = btrim(r.proyecto_id)
       where r.id = (case when d->>'recibo' ~ '^-?[0-9]{1,18}$' then (d->>'recibo')::bigint end);
      return jsonb_build_object('hecho', false, 'cambio', true, 'movimiento_id', m.id, 'codigo', v_fr->>'codigo',
        'por_que', case when (v_fr->>'mensaje') ~ 'ya no existe' then 'El gasto de Operaciones de esta tarjeta ya no existe. No registré nada.'
                        when (v_fr->>'mensaje') ~ 'ya no es el único' then format('El gasto que anotaste en Operaciones%s ya no es el único '
                               'que cuadra con este cargo: no entra solo. No registré nada.', coalesce(v_sft, ''))
                        else format('El gasto que anotaste en Operaciones%s cambió, o ya no cuadra con este cargo. No registré nada.',
                                    coalesce(v_sft, '')) end
                   || ' Aquí tienes su tarjeta al día.');
    end if;
    v_tok := md5(m.id::text || '|' || p_accion || '|' || coalesce(v_propio, '') || '|' || coalesce(v_fr->>'mensaje', ''));
    v_lev := v_fr is null or ((v_fr->>'codigo') in ('MX008', '22023') and (v_fr->>'mensaje') ~* '(dilo en |di por qué|dice por qué)');
    -- (la factura que c6 nombra, si nombra una: se dice cuál)
    v_fac := regexp_match(coalesce(v_fr->>'mensaje', ''), 'la factura #(\S+) \([^)]*\), abierta por ([0-9]+(?:\.[0-9]+)?)');
    -- (23-dic, C-F45) EL FRENO FLOJO (c6 solo SUPONE un pago a cuenta de alguna factura mayor, sin nombrar ninguna) deja de
    -- serlo si ESTA capa encuentra algo que casa justo con el depósito: también para la devolución, el aporte y el otro ingreso
    v_flojo := v_propio is null and v_fr is not null and v_c6 = 'deposito_parcial' and (v_fr->>'mensaje') ~ c_expl
               and v_fac is null and (v_fr->>'mensaje') !~ 'el cobro del';
    if v_flojo and not v_mio and m.monto > 0 and not v_antes then
      v_exa := fn_bandeja_deposito_exacto(m.id);
      v_flojo := v_exa is null;
    end if;
    -- (23-dic, C-F45) «ES MÍO» CON FRENO FLOJO Y SU LÍNEA (la que Edgar escribió al elegirlo, o la de su regla): no hacen falta
    -- dos pasos. El banco mira el movimiento otra vez en el momento (por si ya casa con algo del libro) y, si sigue siendo
    -- solo una suposición y nada casa justo, entra en ESTA llamada con esa línea de motivo
    if v_mio and v_flojo and v_lev and v_fuente <> 'solo' and not (v_motivo is not null and coalesce(op->>'visto', '') = v_tok) then
      v_linea := coalesce(v_motivo, v_regla);
      if v_linea is not null then
        perform fn_banco_casar(m.id);
        select * into m from movimientos_banco where id = p_movimiento;
        if m.estado <> 'pendiente' then
          return jsonb_build_object('hecho', false, 'resuelto', true, 'movimiento_id', m.id, 'estado', m.estado,
                                    'por_que', 'Esto ya estaba en el libro: quedó casado con ello y no hay que registrarlo otra vez.');
        end if;
        v_c6 := coalesce(m.propuesta->>'motivo', 'sin_propuesta');
        v_c6f := v_c6;
        v_flojo := v_c6 = 'deposito_parcial' and fn_bandeja_deposito_exacto(m.id) is null;
      end if;
    end if;
    -- (24-dic) LO QUE LA PUERTA PREGUNTA YA ESTABA DICHO EN LA TARJETA: hay recibos de esa tienda, con otro total, esperando su cargo.
    -- La tarjeta los nombró (otros_recibos) y Edgar tocó «Así es» con eso a la vista: es la respuesta, y no se le pide que la escriba.
    -- Solo si los que la puerta nombra AHORA son de los que él vio, y si no hay nada más que preguntar de este cargo (otro recibo de
    -- este monto que espera un dato, una cuota que lo espera, una partida de antes de octubre): con un porqué escrito, la puerta ya
    -- no preguntaría por lo demás
    if v_lev and v_fuente <> 'solo' and v_motivo is null and v_propio is null and m.monto < 0 and p_accion = 'gasto' and d ? 'recibo'
       and jsonb_typeof(d->'otros_recibos') = 'array' and (v_fr->>'mensaje') ~ '^Puede ser su ticket con OTRO total'
       and not exists (select 1 from regexp_matches(v_fr->>'mensaje', 'el recibo (-?[0-9]{1,18}) del', 'g') t(x)
                        where not ((d->'otros_recibos') @> to_jsonb(t.x[1]::bigint)))
       and not (fn_bandeja_sin_foto(m.id) ? 'espera_dato')
       and not exists (select 1 from prestamo_cuotas q where q.anulada_el is null and q.movimiento_id is null and q.monto = -m.monto)
       and not exists (select 1 from conciliacion_partidas pa where pa.resuelta_por_movimiento is null and pa.monto = m.monto) then
      v_visto := true;
      select case when d ? 'recibos' then format('Son %s gastos de Operaciones que suman este cargo (%s).', jsonb_array_length(d->'recibos'), fn_bandeja_usd(abs(m.monto)))
                  else format('Es el gasto de Operaciones del %s por %s.', fn_bandeja_dia(coalesce(r.fecha, fn_fecha_miami(r.creado))), fn_bandeja_usd(abs(m.monto))) end
             || format(' No es de los recibos de esa tienda que esperan su cargo con otro total (%s): son otras compras (lo confirmó en la Bandeja)',
                    (select string_agg(format('%s del %s', fn_bandeja_usd(r2.total), fn_bandeja_dia(coalesce(r2.fecha, fn_fecha_miami(r2.creado)))), ', '
                                       order by coalesce(r2.fecha, fn_fecha_miami(r2.creado)), r2.id)
                       from recibos r2 where r2.id in (select t.x[1]::bigint from regexp_matches(v_fr->>'mensaje', 'el recibo (-?[0-9]{1,18}) del', 'g') t(x))))
        into v_linea
        from recibos r
       where r.id = (d->>'recibo')::bigint;
    end if;
    if v_lev and v_fuente <> 'solo' and ((v_motivo is not null and coalesce(op->>'visto', '') = v_tok) or (v_mio and v_flojo and v_linea is not null)
                                         or (v_visto and v_linea is not null)) then
      -- Edgar leyó ESTE freno y escribió su porqué (o es «mío» con freno flojo y su línea): la puerta, con su motivo
      v_mot := coalesce(v_motivo, v_linea);
      v_con := true;
    else
      pr := case when p_accion = 'prestamo' then fn_bandeja_prestamista(m.desc_norm) end;
      v_hay := case when v_fac is not null
                    then format('Hay una factura por cobrar (la #%s, por %s), y el banco frena por si este depósito fuera un pago de ella.',
                                v_fac[1], fn_bandeja_usd(v_fac[2]::numeric))
                    else 'Hay facturas por cobrar, y el banco frena por si este depósito fuera el pago de una.' end;
      -- (20-dic, C-F43) lo que frena es SU GASTO DE OPERACIONES SIN FOTO (c6 lo llama «su ticket ya subido»): no le falta ningún dato
      -- ni hay que terminarlo; se dice cuál es y cómo registrarlo con él
      if v_propio is null and m.monto < 0 and not (d ? 'recibo') and (v_fr->>'mensaje') ~ '^Su ticket ya está subido' then
        sf := fn_bandeja_sin_foto(m.id);
        if jsonb_array_length(coalesce(sf->'estrictos', '[]'::jsonb)) > 0 then
          -- (24-dic: «o elige esa misma obra» solo si contestarlo a mano lo une a ese gasto; si no es claro que es él, solo su tarjeta)
          v_sft := format('Anotaste en Operaciones un gasto por este mismo monto (el %s, a la obra %s%s, sin foto). Si es esa compra, '
                          'regístrala con ese gasto: está en su tarjeta%s. Si su obra está mal, corrígela en '
                          'Operaciones. Registrada de otra forma, el gasto quedaría dos veces cuando suba su foto. Si de verdad es otra '
                          'compra, escribe por qué.', fn_bandeja_dia((sf->'estrictos'->0->>'fecha')::date), sf->'estrictos'->0->>'obra',
                          coalesce(', ' || fn_bandeja_co(sf->'estrictos'->0->>'co'), ''),
                          case when fn_bandeja_gasto_claro(sf) then ', o elige esa misma obra' else '' end);
        -- (23-dic, C-F44) lo que espera son gastos sin foto de los que Edgar ya dijo que NO son la compra de este cargo: el
        -- freno de c6 sigue pidiendo el motivo, pero no se le dice que esta tarjeta lo registra con ese gasto
        elsif exists (select 1 from regexp_matches(v_fr->>'mensaje', 'el recibo (-?[0-9]+) del [^(;]*\(([a-z_0-9]+)[):]', 'g') t(x))
              and not exists (select 1 from regexp_matches(v_fr->>'mensaje', 'el recibo (-?[0-9]+) del [^(;]*\(([a-z_0-9]+)[):]', 'g') t(x)
                               where not (t.x[2] = 'sin_foto'
                                          and exists (select 1 from puente_en_banco u
                                                       where u.movimiento_id = m.id and u.origen = 'no' and u.suelto_el is null
                                                         and u.recibo_id::text = t.x[1]))) then
          v_sft := 'Anotaste en Operaciones un gasto por este mismo monto y ya dijiste que no es la compra de este cargo. Si este '
                   'cargo es otra compra, escribe por qué y lo registro.';
        end if;
      end if;
      -- (23-dic, revisión) SE REGISTRA CON SU GASTO (lo que la tarjeta propone) y lo que frena es OTRO gasto sin foto por el mismo
      -- monto: se dice cuál es el otro (su día y su obra) y qué hacer. Antes la frase mandaba a tocar «Así es» en lo que la
      -- tarjeta propone, que es lo que Edgar acababa de tocar
      if v_propio is null and m.monto < 0 and d ? 'recibo' and (v_fr->>'mensaje') ~ '^Su ticket ya está subido' then
        select fn_bandeja_espera_llano('sin_foto_otro', p2.nombre, coalesce(r.fecha, fn_fecha_miami(r.creado)), round(r.total, 2), true)
          into v_sft
          from regexp_matches(v_fr->>'mensaje', 'el recibo (-?[0-9]+) del [^(;]*\(([a-z_0-9]+)[):]', 'g') with ordinality as t(x, n)
          join recibos r on r.id::text = t.x[1]
          left join proyectos p2 on p2.id = btrim(r.proyecto_id)
         where t.x[2] = 'sin_foto' and t.x[1] is distinct from (d->>'recibo')
         order by t.n
         limit 1;
      end if;
      -- (24-dic, revisión) SE REGISTRA CON LOS GASTOS QUE LO SUMAN y la puerta nombra otro recibo (de esa tienda, o parecido) que la tarjeta no había dicho
      -- (llegó después de abrirla): no se manda a corregir un total que está bien
      if v_propio is null and d ? 'recibos' and (v_fr->>'mensaje') ~ '^Puede ser su ticket con OTRO total' then
        v_sft := 'Hay otro recibo parecido, con otro total, que no estaba cuando abriste esto. No registré nada: míralo otra vez y contéstalo con ese a la vista.';
      end if;
      v_txt := case
        when v_mio and v_exa is not null then v_propio || ' Si de verdad es tuyo, escribe por qué.'
        when p_accion = 'compartido' and v_fr is null then v_propio || ' Si de verdad es parte de la empresa y parte tuyo, escribe por qué.'
        -- (C-F64) su compra está en Operaciones y entra entera: no se parte aquí
        when p_accion = 'compartido' and v_propio is null and (v_fr->>'mensaje') ~ '^Su ticket ya está subido'
          then 'Este cargo ya va con una compra de Operaciones, que entra entera. No lo puedo partir aquí: no registré nada. Dime qué parte fue '
               'tuya y avisa a quien te lleva la app. Si de verdad es otra compra, escribe por qué.'
        when v_fr is null then v_propio || case when m.monto < 0 then ' Si de verdad es otra cosa, escribe por qué.'
                                                else ' Si de verdad es eso, escribe por qué.' end
        when v_propio is not null then v_propio || ' Además: ' || fn_bandeja_freno_llano(v_fr->>'mensaje', v_c6f)
        -- (la respuesta ES la que el banco mismo dice —un préstamo, dinero de Edgar— y c6 la frena por si fuera un cobro: el freno
        -- no manda a cobrar la factura)
        when p_accion = 'prestamo' and pr is not null and v_lev and (v_fr->>'mensaje') ~ c_expl
          then v_hay || case when pr->>'por' = 'linea'   -- (sexta vuelta: lo de una línea de crédito dada de alta)
                             then format(' Pero él mismo lo escribe como lo de tu línea de crédito de %s: si es dinero de la línea, confírmalo '
                                         'aquí abajo.', pr->>'prestamista')
                             else format(' Pero él mismo dice que lo deposita %s, un prestamista: si es el dinero del préstamo, confírmalo aquí '
                                         'abajo.', pr->>'prestamista') end
        when p_accion = 'aporte' and v_c6 = 'aporte_edgar' and v_lev and (v_fr->>'mensaje') ~ c_expl
          then v_hay || ' Pero él mismo dice que lo mandaste tú: si es dinero tuyo a la empresa, confírmalo aquí abajo.'
        when v_sft is not null then v_sft
        -- (23-dic, C-F45) la devolución, el aporte o el otro ingreso, con algo que casa justo: se dice qué es
        when v_exa ~ 'no está en el libro$'   -- (23-dic, revisión) … y esa factura no está en el libro: no se manda a cobrarla
          then format('Ojo: %s. Si este depósito es el pago de esa factura, déjalo esperando y avisa a quien te lleva la app: aquí no se '
                      'puede registrar como su cobro mientras la factura no esté en el libro. Si de verdad es otra cosa, escribe por qué.', v_exa)
        when v_exa is not null
          then format('Ojo: %s. Si este depósito es el pago de un cliente, regístralo como su cobro. Si de verdad es otra cosa, escribe por qué.', v_exa)
        else fn_bandeja_freno_llano(v_fr->>'mensaje', v_c6f) end;
      return jsonb_strip_nulls(jsonb_build_object(
        'hecho', false, 'movimiento_id', m.id, 'codigo', coalesce(v_fr->>'codigo', 'MX008'),
        'pide_motivo', case when v_lev and v_fuente <> 'solo' then true end,
        'freno', case when v_lev and v_fuente <> 'solo' then v_tok end,
        'por_que', case when v_corto then 'Lo que escribiste es muy corto para un porqué. ' else '' end || v_txt,
        -- (cuarta vuelta) propio: el freno es de ESTA capa (un prestamista, dinero de Edgar); flojo: c6 solo SUPONE un pago a
        -- cuenta de alguna factura mayor (en producción sale en casi todo depósito). Con eso fn_bandeja_aprobar sabe si la caja
        -- del porqué puede salir con la frase que Edgar ya dijo, o tiene que salir vacía. (C-F45) exacto: hay algo por cobrar que
        -- casa justo con el depósito (lo encontró esta capa, o c6 lo nombra): la caja sale vacía siempre
        'propio', case when v_propio is not null then true end,
        'flojo', case when v_flojo then true end,
        'exacto', case when v_exa is not null or (v_propio is null and (v_fr->>'mensaje') ~ c_expl and not v_flojo) then true end,
        -- (el banco mismo nombra al prestamista: la respuesta al freno ya está dicha; Edgar la confirma o la cambia)
        'sugerido', case when v_lev and pr->>'por' = 'linea'
                         then format('Es dinero de la línea de crédito de %s (lo dice el banco), no el pago de un cliente', pr->>'prestamista')
                         when v_lev and pr is not null
                         then format('Es un préstamo de %s (lo dice el banco), no el pago de un cliente', pr->>'prestamista') end));
    end if;
  elsif p_accion = 'compartido' then
    -- (C-F64) c6 no tiene nada que decir: la línea la pone esta capa, con los dos montos. Si el banco tenía otra explicación, la de Edgar
    v_mot := coalesce(v_motivo, case when v_libre then 'Cargo compartido' end);
    if v_mot is null then
      return jsonb_build_object('hecho', false, 'movimiento_id', m.id, 'pide_motivo', true,
               'por_que', 'Para este movimiento el banco tenía otra explicación. Si de verdad es parte de la empresa y parte tuyo, escribe por qué '
                          '(queda escrito en el libro).');
    end if;
    v_con := true;
  elsif p_accion in ('personal', 'aporte', 'otro_ingreso') then
    -- (c6 no tiene nada que decir de este movimiento: la línea que estas respuestas llevan siempre. La de esta capa, solo en «es
    -- mío» y si c6 no tenía otra explicación: un retiro del cajero, por ejemplo, lleva la línea de Edgar)
    v_mot := coalesce(v_motivo,
                      case when p_accion = 'personal' and v_libre and m.monto < 0
                           then format('Gasto personal de Edgar pagado desde la empresa (%s): %s', c->>'nombre',
                                       case when v_fuente = 'solo' then 'regla suya en la Bandeja (entró solo)'
                                            when v_esp then 'regla suya en la Bandeja (él la aplicó a lo que ya esperaba)'
                                            else 'lo dijo en la Bandeja' end) end);
    -- (23-dic, C-F45) «es mío» de un remitente ya recordado como suyo: la línea la pone su regla
    if v_mot is null and v_mio then
      v_mot := v_regla;
    end if;
    if v_mot is null then
      return jsonb_build_object('hecho', false, 'movimiento_id', m.id, 'pide_motivo', true,
               'por_que', case when p_accion = 'aporte'
                                 then 'Escribe en una línea de dónde salió ese dinero tuyo (queda escrito en el libro).'
                               when p_accion = 'otro_ingreso'
                                 then 'Escribe en una línea de qué es ese ingreso (queda escrito en el libro).'
                               when v_corto
                                 then 'Eso es muy corto: escribe en una línea de qué es ese dinero tuyo (queda escrito en el libro).'
                               when v_mio
                                 then 'Escribe en una línea de qué es ese dinero tuyo (queda escrito en el libro).'
                               when m.monto > 0
                                 then 'Escribe en una línea de qué era lo tuyo que te devolvieron (queda escrito en el libro).'
                               when c->>'clase' = 'cajero'
                                 then 'Es efectivo que salió del cajero. Si fue para ti, escribe en una línea para qué (queda escrito en el libro).'
                               else 'Para este movimiento el banco tenía otra explicación. Si de verdad es tuyo, escribe en una línea de qué '
                                    'fue (queda escrito en el libro).' end);
    end if;
    v_con := true;
  end if;
  if v_con then
    -- (C-F64) los dos montos quedan siempre en el motivo del libro, también si lo escribió Edgar
    if p_accion = 'compartido' then
      v_mot := concat_ws('. ', case when v_motivo is not null then rtrim(v_motivo, '. ') end,
                 format('Cargo compartido: %s de la empresa y %s de Edgar; lo dijo en la Bandeja', fn_bandeja_usd((d->>'empresa')::numeric),
                        fn_bandeja_usd((d->>'mio')::numeric)));
    end if;
    begin
      v_res := fn_bandeja_puerta(m.id, p_accion, d, v_mot);
    exception when others then
      if sqlstate !~ c_regla then
        raise;
      end if;
      return jsonb_build_object('hecho', false, 'movimiento_id', p_movimiento, 'codigo', sqlstate,
                                'por_que', fn_bandeja_freno_llano(sqlerrm, v_c6f));
    end;
  end if;
  select * into m from movimientos_banco where id = p_movimiento;
  if m.estado = 'pendiente' then
    -- (quinta vuelta) LA PUERTA CORRIÓ Y EL MOVIMIENTO SIGUE ESPERANDO PORQUE ESO ES LO QUE ESA RESPUESTA HACE: «Es otro movimiento»
    -- (el posible duplicado que no lo es) no registra nada; deja dicho que los dos cuentan y c6 pasa a proponer lo normal. Antes la
    -- respuesta quedaba guardada, pero esta capa contestaba «No se registró: sigue en la Bandeja.» y la tarjeta seguía preguntando
    -- lo mismo, con los mismos dos botones (un segundo toque daba «Esa opción ya no está…»). Ahora lo dice (`anotado`) y la tarjeta
    -- se pone al día (`cambio`: la pantalla la lee otra vez)
    if p_accion = 'banco' and d->>'llamar' = 'fn_banco_duplicado' and m.duplicado::text is distinct from v_dup0 then
      return jsonb_build_object('hecho', false, 'movimiento_id', m.id, 'cambio', true, 'anotado', true,
                                'por_que', 'Anotado: es otro movimiento, distinto del que ya estaba, y los dos cuentan. Ahora dime qué es.');
    end if;
    -- la puerta no lo registró y lo dice (el pago a la cuadrilla que pide decidir algo); y si al llamarla cambió lo que el banco
    -- propone para ese movimiento, la tarjeta que se ve ya no vale (`cambio`)
    return jsonb_strip_nulls(jsonb_build_object(
      'hecho', false, 'movimiento_id', m.id, 'dicho', case when p_accion = 'cuadrilla' then true end,
      'cambio', case when p_accion = 'banco' and m.propuesta is distinct from v_prop0 then true end,
      'por_que', coalesce(v_res->>'por_que', v_res->>'nota', 'No se registró: sigue en la Bandeja.')));
  end if;
  -- UNA SOLA APP: si quedó casado con un cobro, lo que ese cobro deja dicho
  -- en Proyectos (la factura cobrada, o su abono, y «Cobrado» de la obra).
  -- Si no se puede, el cobro vale igual y se dice.
  if m.casado_clase = 'cobro' and coalesce(m.casado_ref, '') ~ '^[0-9a-fA-F-]{36}$' then
    v_cobro := m.casado_ref::uuid;
    -- (¿el cobro lo creó este registro, o ya estaba anotado y el depósito solo se casó con él? Deshacer anula solo el primero)
    v_nuevo := p_accion in ('cobro', 'anticipo') or (p_accion = 'banco' and d->>'llamar' = 'fn_banco_cobrar');
    begin
      v_marc := fn_bandeja_proyectos(v_cobro, m.fecha);
    exception when others then
      v_marc := '[]'::jsonb;
      v_nota := 'El cobro quedó registrado, pero no pude dejarlo dicho en Proyectos: marca allí la factura como cobrada.';
    end;
    -- la tarifa del procesador que este cobro confirma (o enseña): de facturas ENTERAS; de un pago a cuenta no se aprende nada
    if p_accion = 'cobro' and d ? 'comision' and c->>'clase' = 'procesador' and not coalesce((d->>'a_cuenta')::boolean, false) then
      begin
        v_tar := fn_bandeja_tarifa_aprender(c->>'proc', (select array_agg((a->>'monto')::numeric) from jsonb_array_elements(d->'facturas') a),
                                            (d->>'comision')::numeric);
      exception when others then
        v_tar := null;
      end;
    end if;
  end if;
  select a.numero into v_num from asientos a where a.id = m.asiento_id;
  perform set_config('mx_bandeja.escribe', 'bandeja_hechos', true);
  -- lo que este registro sustituye (el recibo que llegó después): lo anterior de ese movimiento queda deshecho, con su porqué
  update bandeja_hechos
     set deshecho_el = now(), deshecho_por = v_quien, deshecho_motivo = 'Llegó su recibo: lo registrado se cambió por él'
   where movimiento_id = m.id and deshecho_el is null and asiento_id is distinct from m.asiento_id;
  if not (v_antes and m.asiento_id is not distinct from v_as0) then
    insert into bandeja_hechos (id, movimiento_id, accion, datos, texto, fuente, solo, memoria_clave, dimelo_id, monto, asiento_id, corrio, por, tanda)
    values (v_hecho, m.id, p_accion,
            d || jsonb_strip_nulls(jsonb_build_object('marcadas', nullif(v_marc, '[]'::jsonb), 'cobro', v_cobro,
                                                      'cobro_nuevo', case when v_cobro is not null then v_nuevo end,
                                                      'motivo', case when v_con and (v_fr is not null or v_propio is not null) then v_mot end,
                                                      'tarifa', case when v_tar is not null then v_tar - 'veces' - 'origen' end,
                                                      -- (C-F31) entró con su regla, aplicada por Edgar a lo que ya esperaba
                                                      'ya_esperaban', case when v_esp then true end)),
            v->>'texto', v_fuente, v_fuente = 'solo', c->>'clave',
            case when coalesce(op->>'dimelo_id', '') ~ '^[0-9a-fA-F-]{36}$' then (op->>'dimelo_id')::uuid end,
            m.monto, m.asiento_id, v_corrio, v_quien, v_tanda);
  else
    v_hecho := null;
  end if;
  perform set_config('mx_bandeja.escribe', '', true);
  -- lo recordado: se guarda si Edgar lo pidió, y se cuenta si ya estaba
  -- (20-dic, C-F43: lo que se registró con un gasto de Operaciones no se recuerda —su obra es la de ESA compra—; y si un gasto
  -- contestado a mano se unió al suyo, se recuerda sin su recibo ni su CO)
  if coalesce((op->>'recordar')::boolean, false) and not v_antes
     and not (jsonb_typeof(p_datos) = 'object' and p_datos ? 'recibo') then
    v_mem := fn_bandeja_recordar(m.id, p_accion, d - 'recibo' - 'co' - 'exacto', case when op ? 'solo' then (op->>'solo')::boolean end, v_fuente);
    -- (23-dic, C-F45) lo que NO se recordó de un depósito personal, dicho: lo recordado de ese remitente es un cobro y no se
    -- pisa; o «mío» no viene de una persona por Zelle
    if v_mem is null and p_accion = 'personal' and m.monto > 0 and c ? 'clave' then
      v_nota := concat_ws(' · ', v_nota, coalesce(
                  (select format('no cambié lo que recuerdo de %s (%s): si ya no es así, quítalo en «Lo que recuerdo» y contéstalo otra vez', bm.nombre, bm.texto)
                     from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa and bm.accion in ('cobro', 'anticipo')),
                  case when d->>'tipo' = 'mio' and c->>'clase' <> 'zelle_de'
                       then 'no lo dejo recordado: como tuyo solo recuerdo lo que te manda una persona por Zelle, y lo siguiente que llegue así puede ser otra cosa' end));
    end if;
  end if;
  if c ? 'clave' then
    perform set_config('mx_bandeja.escribe', 'bandeja_memoria', true);
    update bandeja_memoria set veces = veces + 1, ultima_vez = now() where clave = c->>'clave' and activa and accion = p_accion;
    perform set_config('mx_bandeja.escribe', '', true);
  end if;
  -- lo de la IA de c8 que este registro deja abierto: lo cierra la pantalla
  -- por la función de borde, o la tarea por la puerta de c8. Y, de ellas, las
  -- que proponían LO MISMO que se acaba de registrar (una sola línea, a esta
  -- cuenta): c8 solo sabe cerrar una pendiente «rechazándola», pero su nota
  -- no tiene por qué decir que Edgar contestó otra cosa
  select jsonb_agg(q.id order by q.creado_el),
         jsonb_agg(q.id order by q.creado_el)
           filter (where d->>'cuenta' is not null and p_accion in ('gasto', 'personal', 'contratista')
                         and case when jsonb_typeof(q.propuesta->'lineas') = 'array' then jsonb_array_length(q.propuesta->'lineas') end = 1
                         and q.propuesta->'lineas'->0->>'cuenta' = d->>'cuenta')
    into v_ia, v_ia_ig
    from contador_propuestas q where q.movimiento_id = m.id and q.estado = 'pendiente';
  -- (cuarta vuelta) «ES SU RECIBO» EN UNO DE DOS CARGOS IGUALES: el recibo ya quedó con este, y el otro seguía arriba diciendo
  -- «llegó su recibo… el gasto está dos veces» (ya no era verdad), con dos botones que fallaban, hasta la siguiente pasada de la
  -- rutina. Ahora c6 mira los demás aquí mismo: el que ya no tiene un recibo libre deja de esperar
  if v_antes then
    begin
      perform fn_bandeja_recibos(jsonb_build_object('ms', 700));
    exception when others then
      null;   -- lo dirá la siguiente pasada de la rutina
    end;
  end if;
  -- (23-dic, cierre de C-F43) EL GASTO DE OPERACIONES SIN FOTO QUE YA QUEDÓ CON ESTE CARGO, EN LA TARJETA DE OTRO: si cuadraba
  -- también con otro cargo (o se le parecía), a ese el banco le seguía diciendo «su ticket ya está subido y espera», y su tarjeta,
  -- «Ya subiste el recibo de esta compra, pero le falta un dato… este cargo se casa solo con él»: ya no era verdad (ese gasto ya
  -- está en el libro, con este cargo), y seguía así hasta la siguiente pasada del banco. Ahora el banco mira esos otros aquí
  -- mismo (fn_banco_casar, lo que la pantalla del banco llama al abrir un movimiento: lo casa si casa solo, o rehace lo que
  -- propone). Pocos (los que nombran ese gasto), y si alguno no se puede mirar, lo dirá la siguiente pasada
  -- (24-dic) Y «ES SU RECIBO» EN UNO DE VARIOS CARGOS IGUALES QUE TODAVÍA NO ESTABAN REGISTRADOS: los demás seguían proponiendo ese
  -- mismo recibo, con un «Así es» que decía que no («ya quedó con otra compra»), y su gasto de Operaciones no se veía. Se miran igual
  if not v_antes and (d ? 'recibo' or (p_accion = 'banco' and d->>'llamar' = 'fn_banco_casar_con')) then
    for v_otro in
      select mm.id
        from movimientos_banco mm
       where mm.estado = 'pendiente' and mm.id <> m.id
         and ((d ? 'recibo' and mm.propuesta->>'motivo' = 'ticket_en_bandeja'
               and exists (select 1 from jsonb_array_elements(case when jsonb_typeof(mm.propuesta->'tickets_bandeja') = 'array'
                                                                   then mm.propuesta->'tickets_bandeja' else '[]'::jsonb end) t
                            where t->>'recibo' = d->>'recibo'))
              or (p_accion = 'banco' and mm.propuesta->>'motivo' = 'varios_candidatos' and mm.cuenta = m.cuenta and mm.monto = m.monto))
       order by mm.fecha, mm.id
       limit 12
    loop
      begin
        perform fn_banco_casar(v_otro);
      exception when others then
        null;   -- lo dirá la siguiente pasada de la rutina
      end;
    end loop;
  end if;
  return jsonb_strip_nulls(jsonb_build_object(
    'hecho', true, 'hecho_id', v_hecho, 'movimiento_id', m.id, 'estado', m.estado, 'asiento_id', m.asiento_id, 'asiento', v_num,
    'texto', v->>'texto', 'monto', m.monto,
    'facturas_cobradas', (select nullif(jsonb_agg(jsonb_build_object('id', y->'id', 'num', y->'num')), '[]'::jsonb)
                            from jsonb_array_elements(v_marc) y where y->>'que' = 'cobrada'),
    'cobrado_proyectos', (select nullif(sum((y->>'sumado')::numeric), 0) from jsonb_array_elements(v_marc) y),
    'recordado', v_mem, 'propuestas_ia', v_ia, 'propuestas_ia_iguales', v_ia_ig, 'nota', v_nota));
end $$;
$mx_l02$;
  execute $mx_l02$
revoke execute on function public.fn_bandeja_hacer(uuid, text, jsonb, jsonb) from public, anon, service_role;
$mx_l02$;
  execute $mx_l02$
grant  execute on function public.fn_bandeja_hacer(uuid, text, jsonb, jsonb) to authenticated;
$mx_l02$;
  execute $mx_l02$
comment on function public.fn_bandeja_hacer(uuid, text, jsonb, jsonb) is 'c17: «Así es»: valida una acción de la lista cerrada y la registra por la puerta de c6 (o de c10) que corresponde, SIEMPRE primero sin motivo: si la puerta frena (o esta capa: un depósito que el banco dice de un prestamista o del propio Edgar no entra como dinero de un cliente), devuelve lo que dijo (en llano) y la huella de ese freno, y un motivo solo lo levanta con ella. Devuelve {hecho: true, …} o {hecho: false, por_que, pide_motivo, freno, pide_obra, campos}; nada queda a medias. Deja el rastro en bandeja_hechos y, al cobrar, lo deja dicho en Proyectos. (C-F45) «Es mío, no de la empresa» en un depósito (personal con tipo «mio»): si c6 solo supone un pago a cuenta y nada por cobrar casa justo, entra en una llamada con su línea (la escrita, o la de la regla de ese remitente); si algo casa justo (fn_bandeja_deposito_exacto), frena siempre y lo dice (`exacto`), también para la devolución, el aporte y el otro ingreso. (Cierre de la revisión del 23-dic) El porqué de «es mío» pide al menos 3 letras o números (con menos, no registra y lo dice; el freno que hubiera sale igual, con su huella); si lo que casa justo es una factura que no está en el libro, el «Ojo» no manda a cobrarla (esa puerta la rechaza): dice que lo deje esperando y avise; y con fuente «solo» o «esperan» no entra lo que tiene un registro deshecho en Banco.';
$mx_l02$;

  v_paso := 'fn_bandeja_recomendar(uuid,jsonb)';
  execute $mx_l02$
create or replace function public.fn_bandeja_recomendar(p_movimiento uuid, p_ctx jsonb default null) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  m       movimientos_banco;
  mem     bandeja_memoria;
  q       record;
  h       record;
  c       jsonb;
  ops     jsonb;
  v_fact  jsonb;
  v_suyas jsonb;
  cb      jsonb;
  pr      jsonb;
  ob      jsonb;
  sg      jsonb;
  v       jsonb;
  v_mot   text;
  v_acc   text;
  v_dat   jsonb := '{}'::jsonb;
  v_por   text;
  v_fte   text;
  v_dia   date;
  v_proc  text;
  v_cli   text;
  v_n     int;
  v_k     int;
  v_cta   text;
  v_tope  numeric;
  v_ia    uuid;
  v_oia   text;
  v_firme boolean := false;
  v_cero  text;
  v_unica boolean;
  v_varias boolean;
  v_otra  text;
  v_of    date;
  v_neto  boolean := false;
  v_netok boolean := false;
  v_cf    date;
  v_cm    numeric;
  v_obno  text;
  v_cabe  text;
  v_cabia boolean := false;
  v_caia  text;
  v_gran  jsonb;
  v_gtxt  text;
  v_pnom  text;
  v_pdebe numeric;
  v_qb    jsonb;
  v_qbi   int;
  v_pagi  int;
  v_pagk  int := 0;
  v_suyo  boolean := false;
  v_emi   text;
  v_sf    jsonb;
  v_exa   text;
  c_tr    constant text[] := array['transferencia_otro_lado', 'cobro_que_lo_nombra', 'otro_lado_clasificado'];
  -- (14-dic, integración) los motivos de c6 de un depósito que puede ser el cobro de un cliente
  c_dep   constant text[] := array['deposito_sin_cobro', 'deposito_parcial', 'deposito_sin_factura', 'deposito_cobro', 'deposito_cobros',
                                   'deposito_otro_cobro', 'varios_candidatos'];
begin
  perform fn_bandeja_exigir_dueno();
  select * into m from movimientos_banco where id = p_movimiento;
  if not found or m.estado <> 'pendiente' then
    return null;
  end if;
  -- (fn_bandeja_leer ya calculó la contraparte de cada movimiento y qué pendientes pueden ser de un prestamista: no se repite)
  c := coalesce(p_ctx->'c', fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque));
  v_mot := coalesce(m.propuesta->>'motivo', 'sin_propuesta');
  ops := case when jsonb_typeof(m.propuesta->'opciones') = 'array' then m.propuesta->'opciones' else '[]'::jsonb end;
  v_n := jsonb_array_length(ops);
  v_dia := coalesce(m.fecha_transaccion, m.fecha);
  v_proc := case when c->>'clase' = 'procesador' then c->>'proc' end;
  -- (14-dic, integración, C-F36) EL PAGO EN LÍNEA DE QUICKBOOKS (lo dice c6: propuesta.pago_qb, clase «pago»). QuickBooks Payments
  -- manda el pago ENTERO de una factura (o de dos o tres juntas) y su comisión llega aparte, en otro cargo: no es el depósito de un
  -- procesador que junta cobros con tarjeta ya descontada su comisión. Ni sus tarifas (fn_bandeja_tarifa), ni su aviso
  v_qb := case when m.monto > 0 and m.propuesta->'pago_qb'->>'clase' = 'pago' then m.propuesta->'pago_qb' end;
  if v_qb is not null then
    v_proc := null;
  end if;
  -- (14-dic, integración, C-F33) QUIÉN PAGA POR UN CLIENTE: c6 puso primero lo del cliente de un pagador que Edgar ya dijo, por el
  -- monto EXACTO, y lo marcó «pagador». Cuántas opciones así hay, y la primera
  if m.monto > 0 and coalesce(m.propuesta->'pagador'->>'exacta', '') = 'true' then
    select min(t.n)::int - 1, count(*) into v_pagi, v_pagk
      from jsonb_array_elements(ops) with ordinality as t(o, n)
     where coalesce(t.o->>'pagador', '') = 'true';
  end if;
  -- (cuarta vuelta) la opción 0 de c6: ¿la única de su puerta sin porqué, una de varias, o «con su motivo»?
  v_cero := case when v_n > 0 then fn_bandeja_opcion_cero(ops) end;
  v_unica := coalesce(v_cero = 'unica', false);
  v_varias := coalesce(v_cero = 'varias', false);
  -- (quinta vuelta) EL COBRO ANOTADO «DEPOSITADO NETO DE SU COMISIÓN» ES UNA SUPOSICIÓN DE c6, NO UNA CERTEZA. Para c6 vale con que
  -- al depósito le falte hasta un 3.5 % más 0.30 respecto de un cobro anotado sin depositar de los últimos 30 días: no mira quién
  -- deposita ni si el cobro fue con tarjeta. La cuarta vuelta lo recomendaba arriba, con su «Así es»: con un cheque anotado a mano y
  -- el Zelle de OTRA persona por un poco menos, un toque casaba ese Zelle con el cobro del cheque y mandaba la diferencia a
  -- comisiones (y el cheque, al llegar, ya no tenía con qué casar). Ahora se recomienda solo si lo deposita un PROCESADOR DE
  -- TARJETAS y lo que falta es lo que ese procesador se queda por un cobro así (una de sus tarifas: fn_bandeja_tarifa); si no, la
  -- tarjeta sigue su orden de siempre (lo recordado, las facturas) y, si nada lo explica, PREGUNTA (el aviso de abajo)
  v_neto := m.monto > 0 and v_mot = 'deposito_otro_cobro' and ops->0->>'llamar' = 'fn_banco_casar_con'
            and coalesce(ops->0->'args'->'p_con' ? 'comision', false);
  if v_neto then
    select k.fecha, k.monto into v_cf, v_cm from cobros k where k.id::text = ops->0->'args'->'p_con'->>'cobro';
    v_netok := v_proc is not null and v_cm is not null and fn_bandeja_tarifa(v_proc, array[v_cm], v_cm - m.monto) is not null;
  end if;
  -- Lo que se contesta en otra parte, o en «Más opciones»: se dice en llano.
  if m.posible_duplicado_de is not null and m.duplicado is null then
    return jsonb_build_object('fuente', 'banco',
      'aviso', 'Se parece a otro movimiento que ya está. Dime primero si es el mismo o es otro: está en «Más opciones».');
  end if;
  -- (20-dic, C-F43) EL GASTO DE OPERACIONES SIN FOTO que cuadra con este cargo (o casi): su tarjeta la arma fn_bandeja_sin_foto_rec
  -- (la recomendación con la obra y el CO de ese gasto, la pregunta si cuadran varios, o por qué no se une lo que se le parece).
  -- Antes que «ya subiste el recibo… le falta un dato»: a un gasto sin foto no le falta un dato. Si solo trae una nota (algo que
  -- se le parece y no se une), la tarjeta sigue como siempre y la nota se añade a su porqué
  if m.monto < 0 and v_mot in ('ticket_en_bandeja', 'sin_ticket', 'otro_total') then
    -- (23-dic, cierre de C-F43: fn_bandeja_leer calcula la regla una vez para toda la Bandeja y trae en p_ctx.sf lo de este cargo;
    -- un nulo dice que ya se miró y no hay nada: ni se pregunta)
    if not coalesce(p_ctx ? 'sf', false) then
      v_sf := fn_bandeja_sin_foto_rec(m.id);
    elsif jsonb_typeof(p_ctx->'sf') = 'object' then
      v_sf := fn_bandeja_sin_foto_rec(m.id, p_ctx->'sf');
    end if;
    if v_sf is not null and not (v_sf ? 'nota') then
      return v_sf;
    end if;
  end if;
  -- (14-dic, integración, C-F33: varias cosas del libro por este monto, pero una sola es del cliente del pagador que Edgar dijo: esa
  -- se recomienda, abajo)
  -- (23-dic, C-F44) si lo único que espera en la lista de c3 son gastos anotados sin foto de los que Edgar YA DIJO que no son
  -- la compra de este cargo («Son dos compras»), no hay nada que avisar: la tarjeta sigue como la de un cargo sin recibo
  if v_mot = 'ticket_en_bandeja' and jsonb_typeof(m.propuesta->'tickets_bandeja') = 'array'
     and exists (select 1 from jsonb_array_elements(m.propuesta->'tickets_bandeja') t(e)
                  where (t.e->>'monto')::numeric is not distinct from m.monto)
     and not exists (select 1 from jsonb_array_elements(m.propuesta->'tickets_bandeja') t(e)
                      where (t.e->>'monto')::numeric is not distinct from m.monto
                        and not (t.e->>'codigo' is not distinct from 'sin_foto'
                                 and exists (select 1 from puente_en_banco u
                                              where u.movimiento_id = m.id and u.origen = 'no' and u.suelto_el is null
                                                and u.recibo_id::text = t.e->>'recibo'))) then
    v_mot := 'sin_ticket';
  end if;
  if v_mot in ('nomina', 'ticket_en_bandeja', 'otro_total', 'quitada', 'devolucion', 'partida_apertura', 'partidas')
     or (v_mot = 'varios_candidatos' and v_n <> 1 and not (v_pagk = 1 and ops->v_pagi->>'llamar' = 'fn_banco_casar_con')) then
    return jsonb_build_object('fuente', 'banco', 'aviso', case v_mot
      when 'nomina' then 'Es de la nómina (Gusto): se casa desde Contabilidad → Nómina, no aquí.'
      -- (23-dic, C-F44, C1) qué le falta y dónde se arregla, con lo que c6 guardó de ese recibo (su código y su motivo de c3): el
      -- primero al que le falta algo; si todos son gastos anotados sin foto, su frase propia (ni «ya subiste el recibo» ni «le
      -- falta un dato»: no es verdad de un gasto sin foto)
      when 'ticket_en_bandeja' then coalesce(
        (select fn_bandeja_espera_llano(t.e->>'codigo', t.e->>'motivo', (t.e->>'fecha')::date, abs((t.e->>'monto')::numeric), false)
           from jsonb_array_elements(case when jsonb_typeof(m.propuesta->'tickets_bandeja') = 'array' then m.propuesta->'tickets_bandeja'
                                          else '[]'::jsonb end) with ordinality as t(e, n)
          -- (los de ESTE monto: la lista de c6 trae también los del mismo comercio con otro total; y no el gasto sin foto del
          -- que Edgar ya dijo que no es la compra de este cargo)
          where (t.e->>'monto')::numeric is not distinct from m.monto
            and not (t.e->>'codigo' is not distinct from 'sin_foto'
                     and exists (select 1 from puente_en_banco u
                                  where u.movimiento_id = m.id and u.origen = 'no' and u.suelto_el is null
                                    and u.recibo_id::text = t.e->>'recibo'))
          order by (t.e->>'codigo' is not distinct from 'sin_foto'), t.n
          limit 1),
        fn_bandeja_espera_llano(null, null, null, null, false))
        -- (y, si lo que espera son solo gastos sin foto y la regla dejó una nota de por qué no lo une —su forma de pago—, la nota)
        || case when v_sf ? 'nota'
                     and not exists (select 1 from jsonb_array_elements(case when jsonb_typeof(m.propuesta->'tickets_bandeja') = 'array'
                                                                             then m.propuesta->'tickets_bandeja' else '[]'::jsonb end) t(e)
                                      where (t.e->>'monto')::numeric is not distinct from m.monto
                                        and t.e->>'codigo' is distinct from 'sin_foto')
                then ' ' || (v_sf->>'nota') else '' end
      when 'otro_total' then 'Hay un recibo que se le parece, pero con otro total. Corrige el total del recibo en la app y este cargo se casa solo con él.'
      when 'quitada' then 'El banco quitó este movimiento. Mira qué hacer con él en «Más opciones».'
      when 'devolucion' then 'Parece un cheque o un depósito que el banco devolvió. Dime de cuál es en «Más opciones».'
      when 'varios_candidatos' then 'Coincide con varias cosas que ya están en el libro. Elige cuál en «Más opciones».'
      else 'Puede ser algo que venía de QuickBooks, de antes del 1 de octubre. Míralo en «Más opciones».' end);
  end if;
  select * into mem from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa;
  pr := case when p_ctx ? 'prest' and not (p_ctx->'prest' ? m.id::text) then null else fn_bandeja_prestamista(m.desc_norm) end;
  if m.monto > 0 then
    if v_mot = any (c_tr) and v_unica then
      v_acc := 'banco'; v_dat := jsonb_build_object('opcion', 0); v_fte := 'banco';
    elsif v_mot = any (c_tr) and v_varias then
      return fn_bandeja_elige(m.id);
    elsif coalesce((pr->>'otra_forma')::boolean, false) then
      -- (6b) LO QUE EL BANCO ESCRIBE DE UNA TERCERA FORMA de un prestamista que ya tiene algo dado de alta: tampoco el depósito
      -- se recomienda (antes salía «Es dinero de un préstamo de …» con su «Así es», e iba a la cuenta de un préstamo): se avisa
      return jsonb_build_object('fuente', 'app', 'pill', 'No lo contestes',
        'aviso', format('%s tiene %s y el banco escribe este depósito de otra forma: no lo contestes y avisa a quien te lleva la app. '
                        'No es el pago de un cliente.', pr->>'prestamista', pr->>'tiene'));
    elsif pr is not null then
      -- UN PRÉSTAMO NO ES UN COBRO: antes que cualquier factura (si c6 lo tomaba por el pago de una, lo dirá al tocar «Así es»)
      v_acc := 'prestamo'; v_dat := pr - 'conocido' - 'por'; v_fte := 'app';
      v_por := case when pr->>'por' = 'linea'
                    then format('El banco lo escribe como lo de tu línea de crédito de %s, que ya está dada de alta.', pr->>'prestamista')
                    else format('El banco dice que lo deposita %s, un prestamista%s.', pr->>'prestamista',
                                case when (pr->>'conocido')::boolean then ' que ya tienes dado de alta' else '' end) end;
    elsif v_qb is not null and v_mot = any (c_dep) then
      -- (14-dic, integración, C-F36) EL PAGO EN LÍNEA DE QUICKBOOKS, con lo que c6 encontró entre las facturas que QuickBooks marcó
      -- pagadas esos días (sus opciones van marcadas «pago_qb»): UNA factura (o UNA suma de dos o tres) por este monto, esa; VARIAS,
      -- se pregunta cuál, con el número de cada factura y el día en que QuickBooks la marcó pagada; NINGUNA, lo que dice c6 (mirarlo
      -- en QuickBooks), sin proponer un anticipo ni hablar de comisiones; un cobro YA ANOTADO por este monto, ese (casarlo: otro
      -- cobro metería el mismo dinero dos veces). Si un cobro anotado de OTRO monto sigue libre, la opción de QuickBooks pide su nota
      -- (la puerta del banco la exige): la recomendación la pide también (pide_motivo)
      select min(t.n)::int - 1 into v_qbi
        from jsonb_array_elements(ops) with ordinality as t(o, n)
       where coalesce(t.o->>'pago_qb', '') = 'true';
      if v_qb->>'resultado' in ('unica', 'suma') and v_qbi is not null then
        v_acc := 'banco'; v_dat := jsonb_build_object('opcion', v_qbi); v_fte := 'banco'; v_suyo := true;
        select case when count(*) = 0 then null
                    when count(*) = 1
                    then format('QuickBooks marcó pagada la factura %s el %s, justo por este monto: este depósito es ese pago (QuickBooks '
                                'Payments lo manda entero; su comisión llega aparte, en otro cargo).', min(x.f), min(x.d))
                    else format('QuickBooks marcó pagadas las facturas %s (%s), y juntas suman justo este depósito: QuickBooks a veces junta '
                                'varios pagos en uno.', string_agg(x.f, ' y ' order by x.k), string_agg('el ' || x.d, ', ' order by x.k)) end
          into v_por
          from (select '#' || (f->>'num') as f, fn_bandeja_dia((f->>'pagada_el')::date) as d, k
                  from jsonb_array_elements(coalesce(v_qb->'facturas', '[]'::jsonb)) with ordinality as t(f, k)
                 where (f->>'id') in (select e->>'factura_id'
                                        from jsonb_array_elements(coalesce(ops->v_qbi->'args'->'p_aplicaciones', '[]'::jsonb)) e)) x;
        if v_por is not null and fn_bandeja_opcion_pide(ops->v_qbi) && array['p_motivo', 'p_notas'] then
          v_por := v_por || ' Hay además un cobro anotado de otro monto que sigue sin su depósito: por eso te pido una nota que diga por '
                            'qué este dinero no es ese cobro.';
        end if;
      elsif v_qb->>'resultado' in ('varias', 'sumas') and v_qbi is not null then
        return jsonb_build_object(
          'fuente', 'banco', 'pill', 'Pago de QuickBooks',
          'aviso', case when v_qb->>'resultado' = 'varias'
                        then format('Es un pago en línea de QuickBooks (%s), y QuickBooks marcó pagadas varias facturas por este mismo monto '
                                    'esos días. ¿Cuál cobró? En QuickBooks, ese pago dice qué factura es.', fn_bandeja_usd(m.monto))
                        else format('Es un pago en línea de QuickBooks (%s). Ninguna factura sola es de este monto, pero hay varias '
                                    'combinaciones de facturas que QuickBooks marcó pagadas esos días y que juntas lo suman. ¿Cuál es? En '
                                    'QuickBooks, ese pago dice qué facturas cobró.', fn_bandeja_usd(m.monto)) end,
          'elige', (select jsonb_agg(jsonb_build_object(
                             'opcion', (t.n - 1)::int, 'huella', fn_bandeja_opcion_huella(t.o), 'texto', fn_bandeja_opcion_texto(t.o, m.monto, m.id),
                             -- (el botón: el número de cada factura y el día en que QuickBooks la marcó pagada)
                             'boton', coalesce((select string_agg(format('#%s (pagada el %s)', f->>'num', fn_bandeja_dia((f->>'pagada_el')::date)),
                                                                  ' + ' order by k)
                                                  from jsonb_array_elements(coalesce(v_qb->'facturas', '[]'::jsonb)) with ordinality as w(f, k)
                                                 where (f->>'id') in (select e->>'factura_id'
                                                                        from jsonb_array_elements(coalesce(t.o->'args'->'p_aplicaciones', '[]'::jsonb)) e)
                                                   -- (en una suma, cada factura una vez)
                                                   and k = (select min(k2) from jsonb_array_elements(v_qb->'facturas') with ordinality as w2(f2, k2)
                                                             where f2->>'id' = f->>'id')),
                                               t.o->>'texto'))
                           order by t.n)
                      from jsonb_array_elements(ops) with ordinality as t(o, n)
                     where coalesce(t.o->>'pago_qb', '') = 'true'));
      elsif v_qb->>'resultado' = 'cobro' and ops->0->>'llamar' = 'fn_banco_casar_con' and v_varias then
        return fn_bandeja_elige(m.id);
      elsif v_qb->>'resultado' = 'cobro' and ops->0->>'llamar' = 'fn_banco_casar_con' and v_unica then
        v_acc := 'banco'; v_dat := jsonb_build_object('opcion', 0); v_fte := 'banco'; v_suyo := true;
        v_por := 'Es un pago en línea de QuickBooks, y ya hay un cobro anotado por este mismo monto (o algo en el libro) que lo explica: es '
                 'este dinero. Registrar otro cobro lo metería dos veces.';
      else
        return jsonb_build_object('fuente', 'banco', 'pill', 'Pago de QuickBooks',
          'aviso', coalesce(nullif(m.propuesta->>'texto', ''),
                            'Es un pago en línea de QuickBooks: mira en QuickBooks qué factura cobró y elígela en «Más opciones».'));
      end if;
    elsif v_pagk = 1 and v_mot = any (c_dep || array['otro_lado_nombrado'])
          -- (si lo suyo es una factura y además hay un cobro ya anotado por este mismo monto —de otro—, hay dos lecturas: se pregunta,
          -- como siempre, abajo)
          and not (ops->v_pagi->>'llamar' = 'fn_banco_cobrar'
                   and exists (select 1 from jsonb_array_elements(ops) with ordinality as t(o, n)
                                where t.n - 1 <> v_pagi and t.o->>'llamar' = 'fn_banco_casar_con'
                                  and not coalesce(t.o->'args'->'p_con' ? 'corrige', false)
                                  and not coalesce(t.o->'args'->'p_con' ? 'comision', false))) then
      -- (14-dic, integración, C-F33) LO DEL CLIENTE DE UN PAGADOR QUE EDGAR YA DIJO, POR EL MONTO EXACTO (c6 lo puso primero en su
      -- bloque y lo marcó «pagador»): se recomienda, aunque otra factura abierta tenga el mismo monto (antes, «varias»: nada). Sigue
      -- siendo una recomendación con su «Así es»: nada se registra solo. Con dos opciones suyas, no (se pregunta, como antes)
      v_acc := 'banco'; v_dat := jsonb_build_object('opcion', v_pagi); v_fte := 'banco'; v_suyo := true;
      select format('Me dijiste que %s paga por %s: es lo suyo por este monto exacto.',
                    string_agg(distinct '«' || (x->>'pagador') || '»', ' / '), string_agg(distinct x->>'cliente', ' o '))
        into v_por
        from jsonb_array_elements(case when jsonb_typeof(m.propuesta->'pagador'->'alias') = 'array' then m.propuesta->'pagador'->'alias'
                                       else '[]'::jsonb end) x;
    elsif v_mot in ('transferencia_un_lado', 'interes') and (v_unica or v_varias) then
      -- (cuarta vuelta) EL PAGO QUE LLEGA A UNA TARJETA: si hace poco se registró un pago por ese mismo monto como el de OTRA
      -- tarjeta y sigue sin llegar a ella, puede ser este mismo dinero (Edgar se equivocó de tarjeta): otra transferencia sacaría
      -- el dinero del banco dos veces. No se recomienda: se avisa
      if v_mot = 'transferencia_un_lado' and exists (select 1 from tarjetas t where t.cuenta = m.cuenta) then
        select k.nombre, x.fecha into v_otra, v_of
          from movimientos_banco x
          join asiento_lineas l on l.asiento_id = x.asiento_id and l.cuenta <> x.cuenta and l.cuenta <> m.cuenta
          join tarjetas t on t.cuenta = l.cuenta
          join cuentas k on k.codigo = l.cuenta
         where x.estado = 'en_transito' and x.monto = -m.monto and x.cuenta <> m.cuenta
           and x.fecha between m.fecha - 10 and m.fecha + 3
         order by x.fecha desc limit 1;
        if found then
          return jsonb_build_object('fuente', 'banco', 'pill', 'Pago de la tarjeta',
            'aviso', format('Es un pago a esta tarjeta por %s. Ojo: el %s registraste un pago por ese mismo monto como el de tu tarjeta %s, y '
                            'sigue sin llegar a esa tarjeta: puede ser este mismo dinero. Si te equivocaste de tarjeta, deshaz aquel en «Lo '
                            'que contestaste estos días» y este se casa solo. Si de verdad son dos pagos, elígelo en «Más opciones».',
                            fn_bandeja_usd(m.monto), fn_bandeja_dia(v_of), v_otra));
        end if;
      end if;
      if v_varias then
        return fn_bandeja_elige(m.id);
      end if;
      v_acc := 'banco'; v_dat := jsonb_build_object('opcion', 0); v_fte := 'banco';
    elsif v_mot = 'abono_tarjeta' then
      -- (cuarta vuelta) UN ABONO EN LA TARJETA QUE NO DICE QUE ES UN PAGO: la devolución de una compra. Si c6 encontró su recibo
      -- (una opción que la clasifica contra la cuenta y la obra de aquel gasto), esa; si encontró varias, se pregunta cuál. Si no
      -- (solo ofrece «fue un pago a la tarjeta», CON SU MOTIVO: nunca se recomienda), se propone la devolución por el nombre del
      -- comercio, pidiendo la obra, o se pregunta. Antes se afirmaba «Es el pago de esta tarjeta», y con un porqué cualquiera
      -- el dinero salía del banco del libro sin haber salido
      if v_unica and ops->0->>'llamar' = 'fn_banco_clasificar' then
        v_acc := 'banco'; v_dat := jsonb_build_object('opcion', 0); v_fte := 'banco';
      elsif v_varias and ops->0->>'llamar' = 'fn_banco_clasificar' then
        return fn_bandeja_elige(m.id);
      else
        sg := fn_bandeja_sugerida(m.desc_norm);
        if sg->>'accion' = 'gasto' then
          v_acc := 'gasto'; v_dat := jsonb_build_object('cuenta', sg->>'cuenta'); v_fte := 'nombre';
          v_por := format('Un abono en la tarjeta que no dice que es un pago suele ser la devolución de una compra; por el nombre del '
                          'comercio (%s), de «%s».', c->>'nombre', fn_bandeja_cuenta_llana(sg->>'cuenta'));
        elsif sg->>'accion' = 'personal' then
          v_acc := 'personal'; v_dat := '{}'::jsonb; v_fte := 'nombre';
          v_por := format('Un abono en la tarjeta que no dice que es un pago suele ser una devolución; por el nombre del comercio (%s), de '
                          'algo tuyo.', c->>'nombre');
        else
          return jsonb_build_object('fuente', 'banco', 'pill', 'Devolución de una compra',
            'aviso', 'Es un abono en la tarjeta que no dice que es un pago: suele ser la devolución de una compra. Dime abajo de qué era '
                     '(y de qué obra), o elígelo en «Más opciones» («La devolución de una compra»). Si de verdad fue un pago a la '
                     'tarjeta, también está ahí.');
        end if;
      end if;
    elsif v_mot = 'aporte_edgar' then
      -- DINERO DEL PROPIO EDGAR: nunca el cobro de un cliente, aunque una factura tenga ese mismo monto
      v_acc := 'aporte'; v_dat := jsonb_build_object('tipo', 'prestamo_accionista'); v_fte := 'banco';
      v_por := 'El banco dice que este dinero lo mandaste tú: es dinero tuyo a la empresa, no el pago de un cliente.';
    elsif v_mot in ('deposito_cobro', 'deposito_cobros', 'deposito_otro_cobro') and (v_unica or v_varias) and ops->0->>'llamar' = 'fn_banco_casar_con'
          and (not v_neto or v_netok) then
      -- UN COBRO QUE YA ESTABA ANOTADO y espera su depósito (por ese monto, o neto de la comisión del procesador: c6 ya lo
      -- calculó): es lo que ya está en el libro. Pero si además una factura por cobrar tiene ese mismo monto, hay dos lecturas
      -- (casarlo con el cobro, o cobrar esa otra factura: el dinero quedaría dos veces): no se recomienda ninguna
      v_fact := coalesce(p_ctx->'facturas', fn_bandeja_facturas());
      cb := fn_bandeja_cobro_de(v_fact, m.monto, m.fecha, v_proc);
      if cb is not null then
        return jsonb_build_object('fuente', 'banco',
          'aviso', 'Este depósito puede ser el de un cobro que ya estaba anotado por ese monto, o el pago de otra factura por cobrar '
                   'con ese mismo monto. Elige cuál en «Más opciones», o dímelo abajo: si se registran los dos, el dinero queda dos veces.');
      end if;
      if v_varias then
        return fn_bandeja_elige(m.id);
      end if;
      v_acc := 'banco'; v_dat := jsonb_build_object('opcion', 0); v_fte := 'banco';
    elsif mem.clave is not null then
      v_fte := 'memoria'; v_por := 'Ya me lo dijiste antes: ' || mem.texto || '.';
      if mem.accion = 'cobro' then
        v_fact := coalesce(p_ctx->'facturas', fn_bandeja_facturas());
        -- SUS facturas: las de la obra recordada y las de las demás obras de ese mismo cliente
        v_cli := (select nullif(lower(btrim(p.cliente)), '') from proyectos p where p.id = mem.datos->>'proyecto_id');
        select coalesce(jsonb_agg(x), '[]'::jsonb) into v_suyas
          from jsonb_array_elements(v_fact) x
         where x->>'proyecto_id' = mem.datos->>'proyecto_id' or (v_cli is not null and lower(btrim(x->>'cliente')) = v_cli);
        cb := fn_bandeja_cobro_de(v_suyas, m.monto, m.fecha, v_proc);
        if coalesce(cb, '{}'::jsonb) ? 'facturas' then
          v_acc := 'cobro'; v_dat := jsonb_strip_nulls(jsonb_build_object('facturas', cb->'facturas', 'comision', cb->'comision'));
        else
          -- UN PAGO A CUENTA: no cuadra con una factura entera. Si de las suyas hay UNA sola por cobrar, y por más que el
          -- depósito, es una parte de ella
          select count(*), min(x->>'id') filter (where (x->>'saldo')::numeric > m.monto) into v_k, v_cta
            from jsonb_array_elements(v_suyas) x where (x->>'saldo')::numeric > 0 and (x->>'fecha')::date <= m.fecha;
          if v_k = 1 and v_cta is not null then
            v_acc := 'cobro'; v_dat := jsonb_build_object('facturas', jsonb_build_array(jsonb_build_object('id', v_cta::bigint, 'monto', m.monto)));
            v_por := v_por || ' No cuadra con una factura entera: va como una parte de la única que tiene por cobrar.';
          else
            -- ni entera ni a cuenta de las SUYAS. Si cuadra justo con la factura de OTRO cliente se propone esa, diciéndolo (no con
            -- la razón de lo recordado: antes salía «Ya me lo dijiste: paga la obra X» delante de la factura de otra obra); si
            -- no, se pregunta: un «anticipo» supuesto dejaría la factura entera por cobrar
            cb := fn_bandeja_cobro_de(v_fact, m.monto, m.fecha, v_proc);
            if coalesce(cb, '{}'::jsonb) ? 'facturas' and not (cb ? 'comision') then
              v_acc := 'cobro'; v_fte := 'app';
              v_dat := jsonb_build_object('facturas', cb->'facturas');
              v_por := format('Me dijiste que %s, pero este depósito no cuadra con ninguna factura suya: cuadra justo con %s, que es de '
                              'otra obra. Míralo bien antes de tocar.', mem.texto,
                              case when jsonb_array_length(cb->'facturas') = 1 then 'esta factura' else 'estas facturas' end);
            else
              return jsonb_build_object('fuente', 'memoria',
                'aviso', format('Ya me dijiste esto: %s. Pero este depósito no cuadra con ninguna factura suya por cobrar. Dime abajo qué es: '
                                'el pago de una factura, una parte de ella o un anticipo.', mem.texto));
            end if;
          end if;
        end if;
      elsif mem.accion = 'personal' then
        -- (23-dic, C-F45) LO DE ESE REMITENTE ES DE EDGAR («mío») o la devolución de algo suyo. Si hay algo por cobrar que casa
        -- JUSTO con este depósito, no se propone: se avisa (no se adivina con un toque). Una memoria de antes, sin `tipo`, es
        -- «mío» si es de una persona por Zelle y la devolución si no. «Mío» de memoria entra con un toque (la línea del libro
        -- la pone su regla) y la suposición del banco, si la hay, sigue a la vista en «Más opciones»
        v_fact := coalesce(p_ctx->'facturas', fn_bandeja_facturas());
        v_exa := fn_bandeja_deposito_exacto(m.id, v_fact);
        if v_exa is not null then
          return jsonb_build_object('fuente', 'memoria',
            -- (23-dic, revisión) si lo que casa justo es una factura que NO está en el libro, «El pago de una factura» no la deja
            -- cobrar: el aviso no manda allí
            'aviso', case when v_exa ~ 'no está en el libro$'
                          then format('Lo de %s me dijiste que es tuyo, pero esta vez %s. No adivino: si es el pago de esa factura, déjalo '
                                      'esperando y avisa a quien te lleva la app (aquí no se puede registrar como su cobro mientras la factura '
                                      'no esté en el libro); si es tuyo, elige «Es mío, no de la empresa» en «Más opciones» y escribe por qué.',
                                      mem.nombre, v_exa)
                          else format(case when v_exa ~ '^quien lo deposita es' then 'Lo de %s me dijiste que es tuyo, pero %s. No adivino:' else 'Lo de %s me dijiste que es tuyo, pero esta vez %s. No adivino:' end || ' si es el pago de un cliente, elige «El pago de una factura»; '
                                      'si es tuyo, elige «Es mío, no de la empresa» y escribe por qué. Las dos están en «Más opciones».', mem.nombre, v_exa) end);
        end if;
        v_acc := 'personal';
        v_dat := jsonb_build_object('tipo', coalesce(mem.datos->>'tipo', case when mem.clase = 'zelle_de' then 'mio' else 'devolucion' end));
        if v_dat->>'tipo' = 'mio' then
          v_por := v_por || ' En el libro queda escrito que es una regla tuya.'
                   || case when v_mot = 'deposito_parcial' then ' Si esta vez fuera el pago de un cliente, está en «Más opciones».' else '' end;
        end if;
      else
        v_acc := mem.accion; v_dat := mem.datos;
      end if;
    elsif c->>'clase' <> 'cajero' then
      v_fact := coalesce(p_ctx->'facturas', fn_bandeja_facturas());
      cb := fn_bandeja_cobro_de(v_fact, m.monto, m.fecha, v_proc);
      if coalesce(cb, '{}'::jsonb) ? 'facturas' then
        v_acc := 'cobro'; v_fte := 'app';
        v_dat := jsonb_strip_nulls(jsonb_build_object('facturas', cb->'facturas', 'comision', cb->'comision'));
        v_por := case when (cb->>'marcadas')::int = jsonb_array_length(cb->'facturas')
                      then case when jsonb_array_length(cb->'facturas') = 1 then 'La marcaste cobrada en Proyectos y su saldo es justo este depósito'
                                else 'Las marcaste cobradas en Proyectos y juntas suman este depósito' end
                      else case when jsonb_array_length(cb->'facturas') = 1 then 'Es la única factura por cobrar con ese monto'
                                else 'Son las únicas facturas por cobrar que juntas suman este depósito' end end
                 || case when cb ? 'comision'
                           then format(', menos la comisión de la tarjeta (el %s %%%s de cada factura).', cb->'tarifa'->>'pct',
                                       case when coalesce((cb->'tarifa'->>'fijo')::numeric, 0) > 0
                                            then ' más ' || fn_bandeja_usd((cb->'tarifa'->>'fijo')::numeric) else '' end)
                         else '.' end;
      elsif v_n = 1 and v_unica and not v_neto
            and v_mot in ('deposito_cobro', 'deposito_otro_cobro', 'deposito_sin_cobro', 'reembolso_proveedor', 'varios_candidatos') then
        -- (la única opción de c6, si no pide un porqué: el cobro que ya estaba anotado, la retención de una factura, el reembolso de
        -- un proveedor)
        v_acc := 'banco'; v_dat := jsonb_build_object('opcion', 0); v_fte := 'banco';
      elsif c->>'clase' = 'procesador' and not v_neto and v_qb is null then
        -- (cuarta vuelta) EL DEPÓSITO DE UN PROCESADOR DE TARJETAS sin facturas que cuadren: se dice lo que es y cómo contestarlo
        -- (antes, «Todavía no sé qué es este depósito», sin decir ni de quién era)
        return jsonb_build_object('fuente', 'app', 'pill', 'Cobros con tarjeta',
          'aviso', format('Es un depósito de %s: lo que tus clientes pagaron con tarjeta, junto y con la comisión ya descontada. %s '
                          'Márcalas en «Más opciones» («El pago de una factura»), o dímelo abajo.', c->>'nombre',
                          case when cb ? 'varias' then 'Hay varias combinaciones de facturas que podrían ser las que paga, y no adivino.'
                               else 'No encuentro qué facturas paga.' end));
      end if;
    end if;
  else
    if pr->>'por' = 'linea' then
      -- (sexta vuelta) EL PAGO DE UNA LÍNEA DE CRÉDITO dada de alta, antes que nada: lo que el banco escribe como lo de la línea
      -- es de la línea (si c6 lo tomara por la cuota de un préstamo a plazo del mismo prestamista, sus opciones siguen en «Más
      -- opciones»). Pide los intereses de ese pago; lo demás baja la deuda
      v_acc := 'prestamo'; v_dat := pr - 'conocido' - 'por'; v_fte := 'app';
      v_por := format('El banco lo escribe como lo de tu línea de crédito de %s, que ya está dada de alta.', pr->>'prestamista');
    elsif v_mot in ('transferencia_otro_lado', 'transferencia_un_lado', 'interes_tarjeta', 'cargo_banco', 'cuota_prestamo',
                 'cobro_que_lo_nombra', 'otro_lado_clasificado') and v_unica then
      v_acc := 'banco'; v_dat := jsonb_build_object('opcion', 0); v_fte := 'banco';
    elsif v_mot in ('transferencia_otro_lado', 'transferencia_un_lado', 'interes_tarjeta', 'cargo_banco', 'cuota_prestamo',
                    'cobro_que_lo_nombra', 'otro_lado_clasificado') and v_varias then
      -- (el pago de la tarjeta desde el banco, con dos tarjetas dadas de alta: ¿de cuál?)
      return fn_bandeja_elige(m.id);
    elsif v_mot = 'varios_candidatos' and v_n = 1 and v_unica
          and (select rc.id from asientos a join recibos rc on rc.id = (case when a.origen_id ~ '^-?[0-9]{1,18}$' then a.origen_id::bigint end)
                where a.origen_tabla = 'recibos' and a.id::text = ops->0->'args'->'p_con'->'lineas'->0->>'asiento_id'
                  and not fn_bandeja_recibo_nombra(rc.proveedor, m.desc_norm)) is not null then
      -- (C-F50) EL ÚNICO RECIBO DE ESE MONTO, PERO EL BANCO NO NOMBRA A SU PROVEEDOR: se pregunta, con los dos nombres
      return (select jsonb_build_object('fuente', 'app', 'pill', '¿Es su recibo?',
                'aviso', format('Hay un recibo con foto de %s del %s%s, de la misma %s. El recibo dice «%s» y el banco escribe «%s»: no puedo '
                                'asegurar que sea el mismo comercio. ¿Es su recibo?', fn_bandeja_usd(abs(m.monto)),
                                fn_bandeja_dia(coalesce(rc.fecha, fn_fecha_miami(rc.creado))), coalesce(' (' || pj.nombre || ')', ''),
                                case when (select kt.tipo from cuentas kt where kt.codigo = m.cuenta) = 'pasivo' then 'tarjeta' else 'cuenta del banco' end,
                                coalesce(nullif(btrim(rc.proveedor), ''), 'sin nombre'), btrim(coalesce(m.descripcion, ''))),
                'elige', jsonb_build_array(
                  jsonb_build_object('boton', 'Sí, es su recibo', 'accion', 'banco', 'datos', jsonb_build_object('opcion', 0, 'huella', fn_bandeja_opcion_huella(ops->0)),
                                     'texto', format('Es el recibo de «%s»: este cargo queda casado con él. El gasto ya está en el libro y no entra otra vez.',
                                                     coalesce(nullif(btrim(rc.proveedor), ''), 'sin nombre'))),
                  jsonb_build_object('boton', 'No, es otra compra', 'une', jsonb_build_object('movimiento', m.id, 'recibo', rc.id),
                                     'op', jsonb_build_object('no', true, 'motivo', 'El recibo es de otro comercio'),
                                     'confirma', 'Voy a anotar que ese recibo no es de este cargo, y no te lo vuelvo a preguntar.')))
                from asientos a join recibos rc on rc.id = a.origen_id::bigint left join proyectos pj on pj.id = btrim(rc.proyecto_id)
               where a.origen_tabla = 'recibos' and a.id::text = ops->0->'args'->'p_con'->'lineas'->0->>'asiento_id');
    elsif v_mot in ('pago_proveedor', 'deuda_propia', 'varios_candidatos') and v_n = 1 and v_unica then
      v_acc := 'banco'; v_dat := jsonb_build_object('opcion', 0); v_fte := 'banco';
    elsif coalesce((c->>'comision')::boolean, false) and abs(m.monto) <= 500 then
      -- LO QUE COBRA EL PROCESADOR por los pagos con tarjeta (antes que lo recordado: no es la suscripción de QuickBooks)
      v_acc := 'gasto'; v_dat := jsonb_build_object('cuenta', '6130'); v_fte := 'app';
      v_por := 'Es lo que cobra el procesador de tarjetas por los pagos de tus clientes.';
    elsif coalesce((pr->>'otra_forma')::boolean, false) then
      -- (6b) y el CARGO de esa tercera forma: el mismo aviso (antes, «Parece la cuota de un préstamo de … que todavía no está
      -- dado de alta», de un prestamista que sí tiene lo suyo dado de alta; y el control mandaba a darlo de alta)
      return jsonb_build_object('fuente', 'app', 'pill', 'No lo contestes',
        'aviso', format('%s tiene %s y el banco escribe este cargo de otra forma: no lo contestes y avisa a quien te lleva la app. '
                        'No es un gasto entero.', pr->>'prestamista', pr->>'tiene'));
    elsif pr is not null then
      -- (cuarta vuelta: ANTES que lo recordado) LO QUE SALE HACIA UN PRESTAMISTA es la cuota de un préstamo. Si c6 la reconoce,
      -- salió arriba; si no (el préstamo no está dado de alta, o el banco lo escribe distinto), se avisa: nunca «es un gasto»
      return jsonb_strip_nulls(jsonb_build_object('fuente', 'app', 'pill', 'Cuota de un préstamo',
        'sin_alta', case when not coalesce((pr->>'conocido')::boolean, false) then pr->>'prestamista' end,
        'aviso', case when (pr->>'conocido')::boolean
                      then format('Parece un pago a %s, un préstamo que ya tienes dado de alta, pero el banco lo escribe distinto de como quedó '
                                  'apuntado: por eso no se reparte solo entre lo que baja la deuda y los intereses. Dímelo abajo, o míralo '
                                  'en «Más opciones». No es un gasto entero.', pr->>'prestamista')
                      else format('Parece la cuota de un préstamo de %s que todavía no está dado de alta en Contabilidad. No es un gasto '
                                  'entero: una parte baja la deuda y otra son intereses, y hasta que el préstamo se dé de alta (una vez, '
                                  'con su contrato: pídeselo a quien te lleva la app) no se puede repartir. Mientras tanto, este cargo '
                                  'espera aquí.', pr->>'prestamista') end));
    elsif mem.clave is not null
          -- (lo recordado vale para lo que el banco describe como entonces: el permiso y la luz de una misma ciudad no son lo mismo)
          -- (C-F64: lo compartido, por la cuenta de la parte de la empresa)
          and fn_bandeja_memoria_vale(case mem.accion when 'compartido' then 'gasto' else mem.accion end || '|' || coalesce(mem.datos->>'cuenta', case when mem.accion = 'personal' then '3200' else '' end),
                                      mem.sugerida, m.desc_norm) then
      v_acc := mem.accion; v_dat := mem.datos - 'obra'; v_fte := 'memoria';
      v_por := case when mem.accion = 'compartido' and coalesce(mem.datos->>'pct', '') ~ '^[0-9]{1,3}(\.[0-9]{1,6})?$'
                    then format('Ya me lo dijiste antes: %s %% de la empresa y el resto tuyo.', fn_bandeja_pct_llano((mem.datos->>'pct')::numeric))
                    else 'Ya me lo dijiste antes: ' || mem.texto || '.' end;
      if mem.solo then
        select g.solo_tope into v_tope from bandeja_config g where g.id = 1 and g.solo;
        v_por := v_por || case when v_tope is not null and abs(m.monto) > v_tope
                                 then format(' No entró solo porque pasa de %s.', fn_bandeja_usd(v_tope))
                               when exists (select 1 from bandeja_hechos h2 where h2.movimiento_id = m.id and h2.deshecho_el is not null)
                                    -- (23-dic, revisión) también si se deshizo en Banco: ya no entra solo otra vez
                                    or exists (select 1 from banco_casados bc2 where bc2.movimiento_id = m.id and bc2.deshecho_el is not null)
                                 then case when fn_bandeja_lo_deshizo(m.id) then ' No entró solo porque ya lo deshiciste una vez.'
                                           else ' No entró solo porque este cargo ya estuvo en el libro y volvió a la Bandeja.' end
                               when mem.solo_desde is not null and m.importado_el <= mem.solo_desde
                                 then ' No entró solo porque ya esperaba aquí cuando me dijiste que lo siguiente entrara solo.'
                               else '' end;
      end if;
    elsif c->>'emisor' in ('interes', 'cargo') and c->>'clase' = 'comercio'
          and v_mot in ('sin_ticket', 'clasificar', 'dudosa', 'sin_propuesta') then
      -- (18-dic, C-F32) LO QUE COBRA EL PROPIO EMISOR de la tarjeta (o el banco) y c6 no reconoció por su descriptor (la renovación
      -- de la anualidad, un recargo): no tiene ni tendrá recibo, ni obra. Se propone su gasto, a la cuenta que el banco ya usa para
      -- eso (la de su descriptor: los intereses de la tarjeta, o los cargos del banco y de la tarjeta). Después de lo recordado (lo
      -- que Edgar haya dicho de ellos manda) y antes de la IA de antes. Es una recomendación: con su «Así es»
      v_cta := coalesce((select d.cuenta from banco_descriptores d
                          where d.clave = case c->>'emisor' when 'interes' then 'interes_tarjeta' else 'cargo_banco' end),
                        case c->>'emisor' when 'interes' then '7100' else '6130' end);
      v_acc := 'gasto'; v_dat := jsonb_build_object('cuenta', v_cta); v_fte := 'app'; v_emi := c->>'emisor';
      v_por := case v_emi when 'interes' then 'Son intereses que cobra la propia tarjeta: no tienen recibo ni van a una obra.'
                          else 'Lo cobra la propia tarjeta (o el banco): la anualidad, un recargo o una comisión suya. No tiene recibo ni va a '
                               'una obra.' end;
    else
      select p.id, p.propuesta, p.fuente into q
        from contador_propuestas p
       where p.movimiento_id = m.id and p.estado = 'pendiente'
       order by p.creado_el desc limit 1;
      if found and jsonb_typeof(q.propuesta->'lineas') = 'array' and jsonb_array_length(q.propuesta->'lineas') = 1 then
        -- LA PROPUESTA PENDIENTE DE LA IA DE ANTES (c8), dicha como las demás: «es tuyo» si va a tu retiro, o el gasto de su
        -- categoría (con la obra que traía, si era firme). El porqué es fijo: el motivo libre de c8 trae códigos de cuenta y jerga.
        -- Se aprueba por SU camino (la función de borde: ella la registra, aprende su regla y cuenta el acierto) y la Bandeja
        -- anota el registro (fn_bandeja_anotar): por eso lleva propuesta_ia
        v_cta := q.propuesta->'lineas'->0->>'cuenta';
        v_ia := q.id; v_fte := 'ia';
        if v_cta = '3200' then
          v_acc := 'personal';
        else
          v_acc := 'gasto';
          -- (la obra de la propuesta se preselecciona SOLO si es firme —flags.obra_fuerte, lo mismo que mira la tarjeta de c8— y
          -- sigue en marcha. Una floja, o una que ya se cerró, SE PIDE: sin la obra de Edgar, la puerta de c8 registraría la
          -- que trae la línea, que no es la que esta tarjeta enseña)
          v_oia := nullif(q.propuesta->'lineas'->0->>'proyecto_id', '');
          v_firme := v_oia is not null and coalesce((q.propuesta->'flags'->>'obra_fuerte')::boolean, false)
                     and (select k.regla_obra from cuentas k where k.codigo = v_cta) in ('obligatoria', 'opcional')
                     and exists (select 1 from proyectos pj where pj.id = v_oia and pj.estado in ('aprobado', 'ejecucion', 'pausa'));
          -- (14-dic, C-F30) ni la obra firme de la IA de antes si el cargo no cabe en ella (el tope de sensatez): se pide, y se dice por qué
          if v_firme and m.monto < 0 then
            v_caia := fn_bandeja_obra_cabe(v_oia, m.monto, v_cta, p_ctx->'topes');
            if v_caia is not null then
              v_firme := false;
            end if;
          end if;
          v_dat := jsonb_strip_nulls(jsonb_build_object('cuenta', v_cta, 'proyecto_id', case when v_firme then v_oia end));
        end if;
        v_por := case q.fuente when 'regla' then 'Por una regla que la app ya aprendió de ti.'
                               when 'edgar' then 'Ya lo habías dicho tú.'
                               else 'Lo propone la IA, por el comercio y por lo que ya contestaste otras veces.' end
                 || case when v_dat ? 'proyecto_id' then ' La obra la propone ella: mírala.' else '' end;
      elsif found and jsonb_typeof(q.propuesta->'lineas') = 'array' and jsonb_array_length(q.propuesta->'lineas') > 1 then
        return jsonb_build_object('fuente', 'ia',
          'aviso', format('La IA propone repartirlo entre %s. Míralo en «Más opciones» (ahí está su «Así es»), o dímelo abajo.',
                          (select string_agg('«' || fn_bandeja_cuenta_llana(l->>'cuenta') || '»', ' y ' order by n)
                             from jsonb_array_elements(q.propuesta->'lineas') with ordinality as t(l, n))));
      else
        -- lo que sugiere la descripción ENTERA del banco (no el nombre ya recortado)
        sg := fn_bandeja_sugerida(m.desc_norm);
        if sg is not null and c->>'clase' = 'comercio' then
          v_acc := sg->>'accion'; v_dat := case when v_acc = 'gasto' then jsonb_build_object('cuenta', sg->>'cuenta') else '{}'::jsonb end;
          v_fte := 'nombre'; v_por := format('Por el nombre del comercio (%s).', c->>'nombre');
        end if;
      end if;
    end if;
  end if;
  if v_acc is null and v_neto then
    -- (quinta vuelta) nada más lo explica: se PREGUNTA, diciendo el cobro anotado que podría ser y cuánto le falta
    return jsonb_build_object('fuente', 'banco', 'pill', '¿Cobro que anotaste?',
      'aviso', case when v_proc is not null
        then format('Este depósito de %s (%s) puede ser el del cobro de %s que anotaste el %s, pero los %s que le faltan no cuadran con lo '
                    'que %s suele quedarse por un cobro así. Si es ese cobro, elígelo en «Más opciones»; si no, dime abajo qué es.',
                    c->>'nombre', fn_bandeja_usd(m.monto), fn_bandeja_usd(v_cm), fn_bandeja_dia(v_cf), fn_bandeja_usd(v_cm - m.monto),
                    c->>'nombre')
        else format('Este depósito (%s) puede ser el del cobro de %s que anotaste el %s: le faltarían %s. Así llega un pago con tarjeta, '
                    'cuando el procesador se queda su comisión; pero este depósito no viene de un procesador de tarjetas, así que puede '
                    'ser otra cosa. Si es ese cobro, elígelo en «Más opciones»; si no, dime abajo qué es.',
                    fn_bandeja_usd(m.monto), fn_bandeja_usd(v_cm), fn_bandeja_dia(v_cf), fn_bandeja_usd(v_cm - m.monto)) end);
  end if;
  if v_acc is null then
    -- (C-F43: sin nada que recomendar, lo que se le parece en Operaciones y no se une se dice igual)
    return case when v_sf ? 'nota' then jsonb_build_object('fuente', 'app', 'aviso', v_sf->>'nota') end;
  end if;
  -- la obra de un gasto de obra: la del día de la cuadrilla, o la de la visita que vio c6 (en una compra: de una devolución no
  -- se supone la obra por el día en que llegó el abono; se pide)
  if m.monto < 0 and v_acc in ('gasto', 'contratista', 'compartido') and not (v_dat ? 'proyecto_id')
     and (v_acc = 'contratista' or (select k.regla_obra from cuentas k where k.codigo = v_dat->>'cuenta') = 'obligatoria') then
    ob := coalesce(fn_bandeja_obra_del_dia(v_dia),
                   case when m.propuesta->'obra' ? 'proyecto_id'
                        then jsonb_build_object('proyecto_id', m.propuesta->'obra'->>'proyecto_id', 'nombre', m.propuesta->'obra'->>'nombre',
                                                'por', 'ese día hubo una visita a esa obra') end);
    -- (14-dic, C-F29) SOLO EN LO QUE PUEDE LLEVARLA: la hipoteca, la cuota de un prestamista, un seguro, una suscripción, lo
    -- personal, un peaje o la gasolina no van a la obra donde estuvo la cuadrilla aunque la cuenta que sale pida obra (la de la
    -- IA de antes, la de lo recordado o la del nombre). Entonces la obra se pide, y el porqué dice por qué no se propone
    -- (segunda revisión: con lo que leer la Bandeja ya miró de todas sus tarjetas —mes— y de esa contraparte para todo su grupo —hist—)
    if ob is not null then
      v_obno := fn_bandeja_obra_dia_no(m.id, jsonb_build_object('c', c)
                                             || case when p_ctx ? 'prest' then jsonb_build_object('prest', p_ctx->'prest') else '{}'::jsonb end
                                             || case when p_ctx ? 'hist' then jsonb_build_object('hist', p_ctx->'hist') else '{}'::jsonb end
                                             || case when p_ctx ? 'mes' then jsonb_build_object('mes', p_ctx->'mes') else '{}'::jsonb end);
      if v_obno is not null then
        ob := null;
      end if;
    end if;
    -- (14-dic, C-F30) Y SOLO SI EL CARGO CABE EN ESA OBRA (el tope de sensatez: fn_bandeja_obra_cabe): un cargo de miles no va a una
    -- visita de servicio de unos cientos. Entonces la obra se pide, el porqué lo dice y la tarjeta ofrece las salidas (grande)
    -- (revisión: con la cuenta a la que iría; el pago a un subcontratista va a 5200, y su presupuesto de material no cuenta)
    if ob is not null then
      -- (C-F64: de un cargo compartido, solo la parte de la empresa va a la obra)
      v_cabe := fn_bandeja_obra_cabe(ob->>'proyecto_id', case when v_acc = 'compartido' then round(m.monto * (v_dat->>'pct')::numeric / 100, 2)
                                                              else m.monto end, case when v_acc = 'contratista' then '5200' else v_dat->>'cuenta' end,
                                     p_ctx->'topes');
      if v_cabe is not null then
        ob := null;
      end if;
    end if;
    if ob is not null then
      v_dat := v_dat || jsonb_build_object('proyecto_id', ob->>'proyecto_id');
    end if;
  end if;
  -- (la obra firme de la IA de antes que no cabía, si no se propone otra en su lugar)
  if v_cabe is null and ob is null and v_caia is not null then
    v_cabe := v_caia;
    v_cabia := true;
  end if;
  if v_cabe is not null then
    v_obno := v_cabe;
    -- (revisión del 14-dic) LAS SALIDAS SON DE UNA COMPRA (un gasto): repartirla entre obras y, si es material (51xx), la bodega. El
    -- pago a un subcontratista no se reparte ni se va a la bodega (perdería su obra y su nombre para el 1099): su obra se pide
    if v_acc = 'gasto' then
      v_gran := fn_bandeja_grande(m.id);
      if coalesce(v_dat->>'cuenta', '') not like '51%' then
        v_gran := v_gran - 'bodega';
      end if;
      v_gtxt := concat_ws(' ',
                  case when coalesce(v_dat->>'cuenta', '') like '51%' then 'Si es material para varias obras' else 'Si es de varias obras' end
                  -- (la tarjeta de una propuesta de la IA de antes se aprueba por su puerta, de una línea: repartirlo está en «Más opciones»)
                  || case when v_ia is not null
                          then format(', repártelo entre ellas (en «Más opciones», elige «%s» y toca «Repartir entre obras»)',
                                      fn_bandeja_cuenta_llana(v_dat->>'cuenta'))
                          else ', repártelo entre ellas («Repartir entre obras»)' end
                  || case when v_gran ? 'bodega' then '; si es para tenerlo en la bodega, ponlo como «Material en bodega».' else '.' end,
                  case when v_gran ? 'proveedor'
                       then format('Y si con él pagaste recibos de %s que ya subiste a su cuenta (le debes %s), es el pago de su cuenta: está en '
                                   '«Lo que dice el banco».', v_gran->>'proveedor', fn_bandeja_usd(fn_bandeja_num(v_gran->>'debe'))) end);
    end if;
  end if;
  -- (14-dic, C-F30) LO QUE YA ESTÁ EN EL LIBRO POR SUS RECIBOS: si c6 dice que ese proveedor tiene recibos subidos a su cuenta sin
  -- pagar (una opción de pagarle), un gasto lo avisa: si este cargo paga alguno, como gasto ese material quedaría dos veces (y el pago
  -- a un subcontratista, ese trabajo)
  if m.monto < 0 and v_acc in ('gasto', 'contratista', 'compartido') and v_gran is null
     and exists (select 1 from jsonb_array_elements(ops) o where o->>'llamar' = 'fn_banco_pagar_proveedor') then
    select x.nombre, x.debe into v_pnom, v_pdebe from fn_bandeja_cuenta_prov(ops) x;
  end if;
  v := fn_bandeja_validar(m.id, v_acc, v_dat);
  if not coalesce((v->>'ok')::boolean, false)
     -- (C-F64: una proporción que en este cargo deja una parte en $0.00, o una cuenta que ya no vale, no se propone)
     and (not coalesce((v->>'pide_obra')::boolean, false) or (v_acc = 'compartido' and v ?| array['pide', 'pide_cuenta'])) then
    if v_ia is not null then
      -- (la IA de antes propuso algo que la tarjeta nueva no sabe decir: una cuenta que no es de gasto)
      return jsonb_build_object('fuente', 'ia', 'aviso', 'La IA tiene una propuesta para este cargo: mírala en «Más opciones» (ahí está su «Así es»), o dímelo abajo.');
    end if;
    return null;   -- lo recordado ya no vale (la cuenta, la persona o el préstamo cambiaron): se pregunta
  end if;
  -- (cuarta vuelta) LO QUE EDGAR ACABA DE DESHACER NO SE LE RECOMIENDA OTRA VEZ. Quien deshace para corregir encontraba, en la
  -- tarjeta que volvía, la misma respuesta con su «Así es» grande («Ya me lo dijiste antes…»). Si lo que saldría aquí (de lo
  -- recordado, del nombre, de la IA de antes o de las facturas) es lo mismo que él deshizo de ESTE movimiento, se pregunta
  -- (sexta vuelta: lo de una línea de crédito dada de alta SÍ se propone otra vez: se deshace para corregir sus intereses)
  if v_fte in ('memoria', 'nombre', 'ia', 'app') and not (v_dat ? 'linea') then
    select hh.texto, hh.deshecho_motivo into h
      from bandeja_hechos hh
     where hh.movimiento_id = m.id and hh.deshecho_el is not null and hh.accion = v_acc
       and coalesce(hh.datos->>'cuenta', '') = coalesce(v->'datos'->>'cuenta', v_dat->>'cuenta', '')
       and (v_acc <> 'cobro'
            or (select coalesce(jsonb_agg(x->>'id' order by x->>'id'), '[]'::jsonb) from jsonb_array_elements(coalesce(hh.datos->'facturas', '[]'::jsonb)) x)
               = (select coalesce(jsonb_agg(x->>'id' order by x->>'id'), '[]'::jsonb) from jsonb_array_elements(coalesce(v_dat->'facturas', '[]'::jsonb)) x))
       -- (C-F64) de un cargo compartido, lo mismo es la misma cuenta y el mismo reparto: con otro número sí se propone
       and (v_acc <> 'compartido' or hh.datos->>'empresa' is not distinct from v->'datos'->>'empresa')
     order by hh.deshecho_el desc limit 1;
    if found then
      return jsonb_build_object('fuente', v_fte, 'deshecha', true,
        'aviso', format('Lo habías registrado así: «%s» %s, no te lo propongo otra vez: dime qué es de verdad aquí abajo, '
                        'o elígelo en «Más opciones».', h.texto,
                        -- (24-dic) lo que se cambió por su recibo no lo deshizo él
                        case when h.deshecho_motivo = 'Llegó su recibo: lo registrado se cambió por él'
                             then 'Luego se cambió por su recibo, y ese recibo ya no está. Por eso' else 'Como lo deshiciste' end));
    end if;
  elsif v_acc = 'banco' and (v_suyo or (v->'datos'->>'llamar' = 'fn_banco_casar_con' and coalesce(ops->0->'args'->'p_con' ? 'cobro', false))) then
    -- (quinta vuelta) y EL DEPÓSITO CASADO CON UN COBRO ANOTADO que Edgar deshizo («no era ese depósito»): la tarjeta que volvía
    -- le proponía otra vez lo mismo (lo que viene del banco no entraba en «no te lo propongo otra vez»). La misma opción (su huella)
    -- deshecha en este movimiento ya no se recomienda: sigue en «Más opciones», si de verdad era. (14-dic, integración: también lo
    -- del cliente de un pagador y el pago en línea de QuickBooks)
    select hh.texto into h
      from bandeja_hechos hh
     where hh.movimiento_id = m.id and hh.deshecho_el is not null and hh.accion = 'banco' and hh.datos->>'huella' = v->'datos'->>'huella'
     order by hh.deshecho_el desc limit 1;
    if found then
      return jsonb_build_object('fuente', 'banco', 'deshecha', true,
        'aviso', format('Lo habías registrado así: «%s» Como lo deshiciste, no te lo propongo otra vez: dime qué es de verdad aquí abajo, '
                        'o elígelo en «Más opciones».', h.texto));
    end if;
  end if;
  return jsonb_strip_nulls(jsonb_build_object(
    'accion', v_acc, 'datos', case when (v->>'ok')::boolean or v_acc = 'compartido' then v->'datos' else v_dat end, 'texto', v->>'texto',
    'porque', nullif(concat_ws(' ', v_por, case when ob is not null then 'La obra: ' || (ob->>'por') || '.'
                                                when v_obno is not null and v_cabia then 'No te propongo la obra que proponía la IA: ' || v_obno || '.'
                                                when v_obno is not null then 'No te propongo la obra de ese día: ' || v_obno || '.' end,
                                 v_gtxt, v_sf->>'nota',
                                 case when v_pnom is not null
                                      then format('Ojo: %s tiene recibos a su cuenta sin pagar (le debes %s). Si este cargo paga alguno, es el '
                                                  'pago de su cuenta, en «Lo que dice el banco»: %s quedaría dos veces.',
                                                  v_pnom, fn_bandeja_usd(v_pdebe),
                                                  case when v_acc = 'contratista' then 'como pago a un subcontratista, ese trabajo'
                                                       else 'como gasto, ese material' end) end), ''),
    -- (la obra floja de una propuesta de c8, sin otra que poner en su lugar: hay que elegirla)
    'fuente', v_fte, 'pide_obra', case when v_oia is not null and not v_firme and not (v_dat ? 'proyecto_id') then to_jsonb(true)
                                       else v->'pide_obra' end,
    -- (14-dic, C-F29) por qué no se propuso la obra de ese día, habiéndola: la tarjeta no la enseña, y en su grupo «la del día de
    -- cada uno» la deja (se queda y pide su obra)
    'obra_no', v_obno,
    -- (14-dic, C-F30) el cargo no cabe en la obra que se iba a proponer: las salidas que la tarjeta ofrece (repartir entre obras, la
    -- bodega, el pago de la cuenta del proveedor); y el proveedor con recibos a su cuenta sin pagar, en un gasto que no es «grande»
    'grande', v_gran,
    'proveedor', case when v_pnom is not null then jsonb_build_object('nombre', v_pnom, 'debe', v_pdebe) end,
    'propuesta_ia', v_ia,
    -- (18-dic, C-F32) lo cobra el propio emisor de la tarjeta («interes» o «cargo»): no hay recibo que pedir
    'emisor', v_emi,
    'pide_motivo', case when v_acc in ('aporte', 'otro_ingreso') or (v_acc = 'personal' and m.monto > 0 and not (v_fte = 'memoria' and v->'datos'->>'tipo' = 'mio' and c->>'clase' = 'zelle_de'))
                             or (v_acc = 'banco' and v->'datos'->'pide' ?| array['p_motivo', 'p_notas', 'p_partidas.motivo']) then true end,
    'pide', case when v_acc = 'banco' then (select nullif(jsonb_agg(e), '[]'::jsonb) from jsonb_array_elements_text(coalesce(v->'datos'->'pide', '[]'::jsonb)) e
                                             where e not in ('p_motivo', 'p_notas', 'p_partidas.motivo'))
                 -- (sexta vuelta) el pago de una línea de crédito pide sus intereses
                 when v_acc = 'prestamo' then v->'datos'->'pide' end));
end $$;
$mx_l02$;
  execute $mx_l02$
revoke execute on function public.fn_bandeja_recomendar(uuid, jsonb) from public, anon, service_role;
$mx_l02$;
  execute $mx_l02$
grant  execute on function public.fn_bandeja_recomendar(uuid, jsonb) to authenticated;
$mx_l02$;
  execute $mx_l02$
comment on function public.fn_bandeja_recomendar(uuid, jsonb) is 'c17: LA recomendación de un movimiento pendiente (una o ninguna): {accion de la lista cerrada, datos, texto llano, porque, fuente (banco, app, memoria, ia, nombre), pide_obra, pide_motivo, pide, propuesta_ia (la propuesta pendiente de c8 de la que sale: se aprueba por su camino)}, o {aviso}, o {aviso, elige} (c6 ofrece varias opciones igual de válidas: se pregunta cuál), o nulo. La primera opción de c6 solo se recomienda si es la única de su puerta que no pide un porqué; un depósito de un prestamista se propone como préstamo antes de mirar facturas, y lo que sale hacia uno se avisa (es su cuota) antes que lo recordado; dinero del propio Edgar, nunca como el cobro de un cliente; un cobro ya anotado que espera su depósito, antes que cualquier factura; un pagador recordado sin factura que cuadre, se pregunta; lo recordado de un comercio no vale si la descripción de ahora sugiere otra cosa; lo que Edgar deshizo de ese movimiento no se le propone otra vez; y la obra de ese día (la de las horas de la cuadrilla o la de la visita) solo en un cargo que puede llevarla (si no, obra_no dice por qué y la obra se pide); lo del cliente de un pagador que Edgar ya dijo, por el monto exacto, se recomienda aunque otra factura tenga ese monto (C-F33); y un pago en línea de QuickBooks, con lo que c6 encontró entre lo que QuickBooks marcó pagado (una, se recomienda; varias, se pregunta; ninguna, se dice), sin las tarifas ni el aviso de un procesador (C-F36); y lo recordado de una persona por Zelle como dinero de Edgar («mío») se propone con un toque, sin pedir el porqué, salvo que algo por cobrar case justo con el depósito: entonces se avisa y no se propone (C-F45). No escribe nada. (Cierre de la revisión del 23-dic) Lo recordado de un comercio dice «No entró solo porque ya lo deshiciste una vez» también si se deshizo en Banco; y el aviso de un depósito que casa justo con una factura que no está en el libro no manda a «El pago de una factura». (24-dic) También si varios gastos suman el cargo (C-F47); y si el banco no nombra al comercio del único recibo de ese monto, pregunta si es el suyo (C-F50).';
$mx_l02$;

  v_paso := 'fn_bandeja_grupo(text,text,jsonb,jsonb)';
  execute $mx_l02$
create or replace function public.fn_bandeja_grupo(p_clave text, p_accion text default null, p_datos jsonb default '{}'::jsonb,
                                                   p_opciones jsonb default '{}'::jsonb)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_quien  uuid;
  op       jsonb := case when jsonb_typeof(p_opciones) = 'object' then p_opciones else '{}'::jsonb end;
  d0       jsonb := case when jsonb_typeof(p_datos) = 'object' then p_datos else '{}'::jsonb end;
  v_lote   boolean := coalesce(p_clave, '') like 'M:%';
  v_fin    timestamptz;
  v_tanda  uuid := case when coalesce(op->>'tanda', '') ~ '^[0-9a-fA-F-]{36}$' then (op->>'tanda')::uuid else gen_random_uuid() end;
  m        movimientos_banco;
  c        jsonb;
  d        jsonb;
  r        jsonb;
  ob       jsonb;
  v_ono    text;
  v_hctx   jsonb;
  v_hechos jsonb := '[]'::jsonb;
  v_quedan jsonb := '[]'::jsonb;
  v_ia     jsonb := '[]'::jsonb;
  v_ia_ig  jsonb := '[]'::jsonb;
  v_mem    jsonb;
  v_monto  numeric := 0;
  v_sigue  boolean := false;
  v_ultimo uuid;
  v_obra   boolean := false;
  v_k      int := 0;
  v_topes  jsonb := '{}'::jsonb;
begin
  v_quien := fn_bandeja_quien();
  if coalesce(p_clave, '') !~ '^(C|D|P|M|Z[<>]):.+' then
    raise exception using errcode = '22023', message = 'Falta el grupo.';
  end if;
  if v_lote then
    if substring(p_clave from 3) not in ('interes_tarjeta', 'cargo_banco', 'interes', 'cuota_prestamo') then
      raise exception using errcode = '22023',
        message = 'De una vez solo se aceptan los intereses de la tarjeta, los cargos del banco, los intereses que paga el banco y las cuotas de un préstamo.';
    end if;
  else
    if p_clave ~ '^(D|P|Z<):' then
      raise exception using errcode = 'MX008',
        message = 'Los depósitos se contestan de uno en uno: cada uno paga sus propias facturas (o es otra cosa), y una respuesta para todos los registraría mal.';
    end if;
    -- (2-ene-2027, C-F64) lo compartido es de un cargo: su reparto sale de ESE cargo
    if p_accion = 'compartido' then
      raise exception using errcode = '22023',
        message = 'Lo que es parte de la empresa y parte tuyo se contesta cargo por cargo, en su tarjeta.';
    end if;
    if p_accion is null or p_accion not in ('gasto', 'personal', 'traspaso', 'cuadrilla', 'contratista') then
      raise exception using errcode = '22023', message = 'Falta decir qué son los cargos de ese grupo.';
    end if;
    -- (14-dic, C-F30) repartir entre obras es de un cargo: sus partes suman ESE cargo
    if d0 ? 'partes' then
      raise exception using errcode = '22023', message = 'Repartir entre obras se hace cargo por cargo, en su tarjeta: las partes suman ese cargo.';
    end if;
    v_obra := p_accion = 'contratista'
              or (p_accion = 'gasto' and (select k.regla_obra from cuentas k where k.codigo = d0->>'cuenta') = 'obligatoria');
  end if;
  v_fin := clock_timestamp() + make_interval(secs => least(greatest(coalesce(fn_bandeja_num(op->>'ms'), 3000), 50), 6000) / 1000.0);
  for m in select mb.* from movimientos_banco mb
            where mb.estado = 'pendiente'
              -- (la pantalla manda los que enseñó: lo que llegó después, o lo que tiene su propia tarjeta, no entra en esta respuesta)
              and (jsonb_typeof(op->'movimientos') is distinct from 'array' or op->'movimientos' ? mb.id::text)
            order by mb.fecha, mb.id loop
    if v_lote then
      continue when coalesce(m.propuesta->>'motivo', '') <> substring(p_clave from 3)
                 or jsonb_typeof(m.propuesta->'opciones') is distinct from 'array' or jsonb_array_length(m.propuesta->'opciones') < 1;
    else
      c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
      continue when c->>'clave' is distinct from p_clave;
    end if;
    -- (el reloj: siempre al menos uno por llamada; los que falten, en la siguiente, con «sigue»)
    if v_k > 0 and clock_timestamp() > v_fin then
      v_sigue := true;
      exit;
    end if;
    v_k := v_k + 1;
    v_ultimo := m.id;
    if m.posible_duplicado_de is not null and m.duplicado is null then
      v_quedan := v_quedan || jsonb_build_object('movimiento_id', m.id, 'por_que', 'Se parece a otro movimiento: dime primero si es el mismo.');
      continue;
    end if;
    if v_lote then
      -- (cuarta vuelta) la primera opción de c6 solo se acepta de una vez si es la ÚNICA de su puerta que no pide un porqué
      if fn_bandeja_opcion_cero(m.propuesta->'opciones') is distinct from 'unica' then
        v_quedan := v_quedan || jsonb_build_object('movimiento_id', m.id,
                                                   'por_que', 'Para este el banco tiene más de una respuesta posible: míralo en su tarjeta.');
        continue;
      end if;
      r := fn_bandeja_hacer(m.id, 'banco', jsonb_build_object('opcion', 0), jsonb_build_object('fuente', 'grupo', 'tanda', v_tanda));
    else
      -- (lo que c6 reconoce de otra forma —su recibo, un traspaso, la nómina— no es de este grupo: tiene su propia tarjeta)
      if coalesce(m.propuesta->>'motivo', 'sin_propuesta') not in ('sin_ticket', 'clasificar', 'dudosa', 'sin_propuesta') then
        v_quedan := v_quedan || jsonb_build_object('movimiento_id', m.id,
                                                   'por_que', 'Para este el banco tiene otra explicación: míralo aparte.');
        continue;
      end if;
      d := d0;
      v_ono := null;
      if v_obra and not (d ? 'proyecto_id') then
        ob := fn_bandeja_obra_del_dia(coalesce(m.fecha_transaccion, m.fecha));
        -- (14-dic, C-F29) «la del día de cada uno» solo en lo que puede llevarla (fn_bandeja_obra_dia_no): lo demás se queda y
        -- pide su obra
        -- (segunda revisión: lo ya registrado de la contraparte y «se repite cada mes» de los cargos que la pantalla enseñó, una vez
        -- por llamada y no en cada cargo: todos son del mismo grupo)
        if ob is not null then
          if v_hctx is null then
            v_hctx := jsonb_build_object('hist', jsonb_build_object('clave', p_clave, 'v', fn_bandeja_obra_dia_hist(p_clave)))
                      || case when jsonb_typeof(op->'movimientos') = 'array'
                              then jsonb_build_object('mes', fn_bandeja_obra_dia_mes(
                                     (select coalesce(jsonb_object_agg(e, p_clave), '{}'::jsonb)
                                        from jsonb_array_elements_text(op->'movimientos') e)))
                              else '{}'::jsonb end;
          end if;
          v_ono := fn_bandeja_obra_dia_no(m.id, jsonb_build_object('c', c) || v_hctx);
          -- (14-dic, C-F30) y solo si el cargo cabe en esa obra (el tope de sensatez): lo que cada obra puede llevar se lee una vez
          -- por obra en cada llamada (revisión: con la cuenta a la que va; el pago a un subcontratista, 5200, no se compara con el
          -- presupuesto de material)
          if v_ono is null then
            if not (v_topes ? (ob->>'proyecto_id')) then
              v_topes := v_topes || fn_bandeja_obra_topes(array[ob->>'proyecto_id']);
            end if;
            v_ono := fn_bandeja_obra_cabe(ob->>'proyecto_id', m.monto, case when p_accion = 'contratista' then '5200' else d0->>'cuenta' end,
                                          v_topes);
          end if;
          if v_ono is null then
            d := d || jsonb_build_object('proyecto_id', ob->>'proyecto_id');
          end if;
        end if;
      end if;
      r := fn_bandeja_hacer(m.id, p_accion, d, jsonb_build_object('fuente', 'grupo', 'tanda', v_tanda));
    end if;
    if coalesce((r->>'hecho')::boolean, false) then
      v_hechos := v_hechos || jsonb_build_object('movimiento_id', m.id, 'hecho_id', r->>'hecho_id', 'monto', m.monto, 'texto', r->>'texto');
      v_monto := v_monto + m.monto;
      -- (C-F30: lo que acaba de entrar a esa obra cuenta para el tope de los siguientes cargos de esta llamada)
      if not v_lote and d ? 'proyecto_id' and v_topes ? (d->>'proyecto_id') then
        v_topes := jsonb_set(v_topes, array[d->>'proyecto_id'], (v_topes->(d->>'proyecto_id')) || jsonb_build_object(
                     'gastado', coalesce(fn_bandeja_num(v_topes->(d->>'proyecto_id')->>'gastado'), 0) + abs(m.monto),
                     'gastado_material', coalesce(fn_bandeja_num(v_topes->(d->>'proyecto_id')->>'gastado_material'), 0)
                                         + case when coalesce(d->>'cuenta', '') like '51%' then abs(m.monto) else 0 end));
      end if;
      v_ia := v_ia || coalesce(r->'propuestas_ia', '[]'::jsonb);
      v_ia_ig := v_ia_ig || coalesce(r->'propuestas_ia_iguales', '[]'::jsonb);
    else
      -- (14-dic, C-F29, revisión) el que se queda porque no se le propone la obra de ese día dice por qué, y que su obra se dice
      -- en su tarjeta (antes, solo «falta la obra»)
      v_quedan := v_quedan || jsonb_strip_nulls(jsonb_build_object('movimiento_id', m.id,
                    'por_que', case when not v_lote and v_ono is not null and coalesce((r->>'pide_obra')::boolean, false)
                                    then 'No te propongo la obra de ese día: ' || v_ono || '. Dime su obra en su tarjeta.'
                                    else r->>'por_que' end,
                    'pide_obra', r->'pide_obra', 'pide_motivo', r->'pide_motivo'));
    end if;
  end loop;
  -- lo que se recuerda del grupo, aunque ninguno haya entrado (a todos les falta la obra)
  if not v_lote and coalesce((op->>'recordar')::boolean, true) and v_ultimo is not null then
    v_mem := fn_bandeja_recordar(v_ultimo, p_accion, d0 - 'proyecto_id', case when op ? 'solo' then (op->>'solo')::boolean end, 'grupo');
  end if;
  return jsonb_strip_nulls(jsonb_build_object(
    'clave', p_clave, 'tanda', v_tanda, 'hechos', jsonb_array_length(v_hechos), 'monto', v_monto, 'registrados', v_hechos, 'quedan', v_quedan,
    'recordado', v_mem, 'propuestas_ia', nullif(v_ia, '[]'::jsonb), 'propuestas_ia_iguales', nullif(v_ia_ig, '[]'::jsonb),
    'sigue', case when v_sigue then true end));
end $$;
$mx_l02$;
  execute $mx_l02$
revoke execute on function public.fn_bandeja_grupo(text, text, jsonb, jsonb) from public, anon, service_role;
$mx_l02$;
  execute $mx_l02$
grant  execute on function public.fn_bandeja_grupo(text, text, jsonb, jsonb) to authenticated;
$mx_l02$;
  execute $mx_l02$
comment on function public.fn_bandeja_grupo(text, text, jsonb, jsonb) is 'c17: una decisión para todos los CARGOS pendientes de una contraparte (o el lote de uno de cuatro motivos de c6, «M:…»): cada uno pasa por fn_bandeja_hacer con sus guardas; el que algo frena se queda y se dice por qué. Los depósitos no se deciden por grupo (MX008). Guarda lo dicho en la memoria y deja su tanda (para deshacerla entera). Corta por reloj (3 s de fábrica) y dice «sigue».';
$mx_l02$;

  v_paso := 'fn_bandeja_recibos(jsonb)';
  execute $mx_l02$
create or replace function public.fn_bandeja_recibos(p jsonb default '{}'::jsonb) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  r      record;
  m      movimientos_banco;
  v_esp  int := 0;
  v_k    int := 0;
  v_ini  timestamptz;
  v_fin  timestamptz;
  v_ids  uuid[] := '{}';
begin
  perform fn_bandeja_quien();
  v_ini := clock_timestamp();
  v_fin := v_ini + make_interval(secs => least(greatest(coalesce(fn_bandeja_num(p->>'ms'), 1500), 50), 20000) / 1000.0);
  for r in
    -- (primero lo que falta por mirar; el repaso de los que ya lo dicen y no tienen su recibo libre —«otro total», repartido— va al final)
    select distinct mb.id, x.libre, mb.propuesta->>'motivo' is not distinct from 'llego_su_ticket' and not x.libre as repaso
      from bandeja_hechos h
      join movimientos_banco mb on mb.id = h.movimiento_id
     -- (barato: una línea libre de un recibo por ese monto en su cuenta, de esos días; si puede ser SU recibo lo decide c6)
     cross join lateral (select exists (select 1 from asiento_lineas l join asientos a on a.id = l.asiento_id
                                         where l.cuenta = mb.cuenta and l.monto = mb.monto and a.origen_tabla = 'recibos'
                                           and a.fecha_contable between mb.fecha - 70 and mb.fecha + 35
                                           and a.camino not in ('reverso', 'reverso_automatico')
                                           and not exists (select 1 from asientos z where z.reversa_a = a.id)
                                           and not exists (select 1 from banco_casado_lineas bl
                                                            where bl.asiento_id = l.asiento_id and bl.orden = l.orden and bl.vigente)) as libre) x
     where h.deshecho_el is null and h.accion in ('gasto', 'personal', 'contratista', 'compartido')
       and mb.estado = 'casado' and mb.casado_clase = 'clasificado' and mb.asiento_id is not distinct from h.asiento_id
       and mb.monto < 0 and mb.fecha >= fn_fecha_miami(now()) - 120
       -- (o el que ya decía «llegó su recibo» y ya no tiene ninguno libre: su recibo casó con otro cargo, o se anuló)
       and (x.libre or mb.propuesta->>'motivo' = 'llego_su_ticket')
     order by repaso, mb.id loop
    -- (y ese repaso deja siempre un tercio del tiempo para lo ya contestado, abajo)
    exit when v_k > 0 and clock_timestamp() > v_fin - case when r.repaso then (v_fin - v_ini) / 3 else interval '0' end;
    v_k := v_k + 1;
    select * into m from movimientos_banco where id = r.id;
    -- (c6 ya lo tiene mirado y a la vista: no se le pide otra vez… salvo que el recibo que esperaba ya no esté libre: entonces c6 lo
    -- mira de nuevo y quita la marca, o la deja si el suyo es un recibo de otro total o repartido)
    -- (C-F48: o que haya llegado OTRO que la tarjeta no enseña —ni está en su propuesta ni lo descartó Edgar—: se mira otra vez)
    if m.propuesta->>'motivo' is distinct from 'llego_su_ticket' or not r.libre
       or exists (select 1 from asiento_lineas l join asientos a on a.id = l.asiento_id
                   where l.cuenta = m.cuenta and l.monto = m.monto and a.origen_tabla = 'recibos'
                     and a.fecha_contable between m.fecha - 70 and m.fecha + 35 and a.camino not in ('reverso', 'reverso_automatico')
                     and not exists (select 1 from asientos z where z.reversa_a = a.id)
                     and not exists (select 1 from banco_casado_lineas bl where bl.asiento_id = l.asiento_id and bl.orden = l.orden and bl.vigente)
                     and not (coalesce(m.propuesta->'descartados', '[]'::jsonb) ? (l.asiento_id::text || ':' || l.orden))
                     and not exists (select 1 from jsonb_array_elements(case when jsonb_typeof(m.propuesta->'tickets') = 'array' then m.propuesta->'tickets' else '[]'::jsonb end) t
                                      where t->>'asiento_id' = l.asiento_id::text and (t->>'orden')::int = l.orden)
                     and not exists (select 1 from puente_en_banco n where n.origen = 'no' and n.suelto_el is null and n.movimiento_id = m.id
                                                                       and n.recibo_id::text = a.origen_id)) then
      begin
        perform fn_banco_casar(r.id);
      exception when others then
        continue;   -- c6 no lo pudo mirar ahora: lo dirá su control, y la próxima pasada lo vuelve a intentar
      end;
      select * into m from movimientos_banco where id = r.id;
    end if;
    if m.estado = 'casado' and m.propuesta->>'motivo' = 'llego_su_ticket' then
      v_esp := v_esp + 1;
      v_ids := v_ids || m.id;
    end if;
  end loop;
  -- (23-dic, C-F44) LO YA CONTESTADO NO SE PREGUNTA OTRA VEZ. Edgar dijo de un gasto de Operaciones y de un cargo ya registrado
  -- que «son dos compras» (o los separó); después subió la foto de ese gasto: entra al libro por su recibo, y el banco diría de
  -- ese cargo «llegó su recibo». Si TODOS los recibos que le llegaron son gastos de los que ya dijo eso, se contesta aquí con lo
  -- que él dijo («es otra compra», con su motivo), por la puerta de siempre. Sale de la tabla del enlace (el «no» vivo de cada
  -- par), no de lo que la Bandeja registró: vale también para el cargo registrado en Banco. Antes se mira el cargo otra vez (que
  -- lo que se descarta sea lo de ahora); si la puerta no lo acepta, se queda preguntando
  for r in
    select mb.id, min(n.motivo) as motivo
      from puente_en_banco n
      join movimientos_banco mb on mb.id = n.movimiento_id
     where n.origen = 'no' and n.suelto_el is null
       and mb.estado = 'casado' and mb.casado_clase = 'clasificado' and mb.propuesta->>'motivo' = 'llego_su_ticket'
     group by mb.id
     order by mb.id loop
    exit when clock_timestamp() > v_fin and v_k > 0;
    v_k := v_k + 1;
    begin
      perform fn_banco_casar(r.id);
      select * into m from movimientos_banco where id = r.id;
      if m.estado = 'casado' and m.propuesta->>'motivo' = 'llego_su_ticket' and jsonb_typeof(m.propuesta->'tickets') = 'array'
         and jsonb_array_length(m.propuesta->'tickets') > 0
         and not exists (select 1 from jsonb_array_elements(m.propuesta->'tickets') t
                          where not exists (select 1 from puente_en_banco n
                                             where n.origen = 'no' and n.suelto_el is null and n.movimiento_id = m.id
                                               and n.recibo_id::text = t.value->>'recibo')) then
        perform fn_banco_duplicado(m.id, false, left('Ya dijiste que son dos compras: ' || coalesce(r.motivo, 'lo dijiste en la Bandeja'), 400));
      end if;
    exception when others then
      null;   -- no se pudo ahora: sigue preguntando arriba, y la próxima pasada lo intenta otra vez
    end;
  end loop;
  if cardinality(v_ids) > 0 then
    select count(*) into v_esp from movimientos_banco mb
     where mb.id = any (v_ids) and mb.estado = 'casado' and mb.propuesta->>'motivo' = 'llego_su_ticket';
  end if;
  return jsonb_build_object('esperan', v_esp);
end $$;
$mx_l02$;
  execute $mx_l02$
revoke execute on function public.fn_bandeja_recibos(jsonb) from public, anon, service_role;
$mx_l02$;
  execute $mx_l02$
grant  execute on function public.fn_bandeja_recibos(jsonb) to authenticated;
$mx_l02$;
  execute $mx_l02$
comment on function public.fn_bandeja_recibos(jsonb) is 'c17: el recibo que llega después de registrar su cargo en la Bandeja: le pide a c6 que lo mire, para que salga arriba con «Es su recibo» / «Es otra compra». No cambia nada sola (lo que Edgar contestó solo lo cambia él, de un toque): devuelve {esperan}. (C-F48) Mira también el cargo con un recibo que su tarjeta no enseña, y primero lo nuevo.';
$mx_l02$;

  v_paso := 'fn_bandeja_frase_llana(text)';
  execute $mx_l02$
create or replace function public.fn_bandeja_frase_llana(p_frase text) returns text
language plpgsql immutable
set search_path = public, pg_temp
as $$
declare
  t      text;
  x      text[];
  w      text;
  v_i    int;
  v_g    int;       -- (un número con letras: lo que va desde el último «mil», lo de antes, y cuántas palabras lleva)
  v_m    int;
  v_k    int;
  v_v    int;
  v_sal  text := '';
  c_num  constant jsonb := '{"dos":2,"tres":3,"cuatro":4,"cinco":5,"seis":6,"siete":7,"ocho":8,"nueve":9,"diez":10,"once":11,"doce":12,"trece":13,"catorce":14,
    "quince":15,"dieciseis":16,"diecisiete":17,"dieciocho":18,"diecinueve":19,"veinte":20,"veintiun":21,"veintiuno":21,"veintidos":22,"veintitres":23,
    "veinticuatro":24,"veinticinco":25,"veintiseis":26,"veintisiete":27,"veintiocho":28,"veintinueve":29,"treinta":30,"cuarenta":40,"cincuenta":50,"sesenta":60,
    "setenta":70,"ochenta":80,"noventa":90,"cien":100,"ciento":100,"doscientos":200,"trescientos":300,"cuatrocientos":400,"quinientos":500,"seiscientos":600,
    "setecientos":700,"ochocientos":800,"novecientos":900}';
  c_emp  constant text := '(e[mn]presa|negocio|compan[iy]a|company|business)';
  c_mio  constant text := '(m+i+[oa]+s?|personal|yo|mi)';
  c_de   constant text := '(anticipo|deposito|enganche|adelanto|propina|tip|descuento|rebaja|interes|intereses|impuestos?|tax|taxes|iva|recargo|multa|comision|retencion|fee|aumento|alza|subida)';
  -- (lo que puede seguir a «la empresa» sin ser el nombre de otra)
  c_sig  constant text := '(partes?|y|e|o|pero|es|son|era|lo|la|las|los|el|yo|mi|mis|m+i+[oa]+s?|personal|paga|pagara|pone|pago|puso|pondra|cubre|cubrio|lleva|aporta|debe|tambien|porque|por|para|pa|que|con|en|'
    || 'como|si|no|ni|est[aeo]|hoy|enter[oa]|complet[oa]|sol[oa]|solamente|nada|todo|toda|todos|cuando|aunque|al|a|de|del|gastos?|uso|usa|edgar|gracias|ahora|siempre|cada|mas|menos|otr[oa]s?|resto|un|una|'
    || 'zz[a-z]*|[0-9$][0-9.$%]*|max|,|[?])';
begin
  -- (un nombre propio en medio de la frase: «de Mía» no es «mía»)
  t := regexp_replace(coalesce(p_frase, ''), '([a-záéíóúüñ,;:][[:space:]]+)M[ií]a(?![[:alpha:]áéíóúüñ])', '\1zznombre', 'g');
  -- («la compañía Granito Tal»: el nombre de otra, si no es una palabra corriente)
  t := regexp_replace(t, '\m([Ee]mpresa|[Nn]egocio|[Cc]ompa[ñn][ií]a) ([A-ZÁÉÍÓÚÑ][a-záéíóúñ]{2,})', '\1 zzmay \2', 'g');
  t := translate(lower(t), 'áéíóúüñÁÉÍÓÚÜÑ', 'aeiouunaeiouun');
  -- («50/50», «60/40», «60-40»: dos porcentajes, si suman cien)
  for w, v_i, v_v in select r[1], r[2]::int, r[3]::int from regexp_matches(t, '((?<![0-9/$.,-])([0-9]{1,2}) ?[/-] ?([0-9]{1,2})(?![0-9/%.-]))', 'g') r loop
    if v_i + v_v = 100 then
      t := replace(t, w, v_i || '% ' || v_v || '%');
    end if;
  end loop;
  -- los números: «1,000.50» entero, el punto de los centavos se queda; «33,5» no se junta (no se sabe qué es)
  t := regexp_replace(t, '([0-9]),([0-9]{3})(?![0-9])', '\1\2', 'g');
  t := regexp_replace(t, '([0-9])\.([0-9])', '\1_\2', 'g');
  t := regexp_replace(t, '[?¿]+', ' ? ', 'g');
  t := regexp_replace(t, '[,;:.!¡()]+', ' , ', 'g');
  t := ' ' || btrim(regexp_replace(regexp_replace(t, '[^a-z0-9?,%$_]+', ' ', 'g'), ' +', ' ', 'g')) || ' ';
  -- los números escritos con letras («quince», «sesenta y cinco», «doscientos cincuenta», «mil doscientos»). De dos a diez, solo si detrás
  -- dice de qué son («diez por ciento»): «las dos obras» no es un número del reparto
  x := string_to_array(btrim(t), ' ');
  v_i := 1;
  while v_i <= cardinality(x) loop
    w := x[v_i];
    v_g := case when c_num ? w and not (w = 'ciento' and v_i > 1 and x[v_i - 1] = 'por') then (c_num->>w)::int
                when w ~ '^[0-9]{1,3}$' and x[v_i + 1] = 'mil' then w::int when w = 'mil' then 0 end;
    if v_g is null then
      v_sal := v_sal || ' ' || w;
      v_i := v_i + 1;
      continue;
    end if;
    v_m := 0; v_k := 1;
    if w = 'mil' then
      v_m := 1000;
    end if;
    loop
      w := x[v_i + v_k];
      if w = 'mil' and v_m = 0 then
        v_m := greatest(v_g, 1) * 1000; v_g := 0; v_k := v_k + 1;
      elsif w = 'cientos' and v_g between 2 and 9 then
        v_g := v_g * 100; v_k := v_k + 1;
      elsif w = 'y' and v_g % 100 between 20 and 90 and v_g % 10 = 0 and (c_num ? x[v_i + v_k + 1] or x[v_i + v_k + 1] in ('un', 'uno'))
            and coalesce((c_num->>x[v_i + v_k + 1])::int, 1) < 10 then
        v_g := v_g + coalesce((c_num->>x[v_i + v_k + 1])::int, 1); v_k := v_k + 2;
      elsif c_num ? w and (v_g > 0 and v_g % 100 = 0 and (c_num->>w)::int < 100 or v_g = 0 and v_m > 0) then
        v_g := v_g + (c_num->>w)::int; v_k := v_k + 1;
      else
        exit;
      end if;
    end loop;
    v_v := v_m + v_g;
    if v_k = 1 and v_v <= 10 and not (coalesce(x[v_i + 1], '') ~ '^(%.*|porciento|percent|dolar(es)?|dollars?|dls|usd|pesos|bucks)$' or x[v_i + 1] = 'por' and x[v_i + 2] = 'ciento') then
      v_sal := v_sal || ' ' || x[v_i];
    else
      v_sal := v_sal || ' ' || v_v;
    end if;
    v_i := v_i + v_k;
  end loop;
  t := v_sal || ' ';
  -- las fracciones
  t := regexp_replace(t, ' a mitad de(?= )', ' ', 'g');
  t := regexp_replace(t, ' (fifty fifty|mitad y mitad|mita y mita|medio y medio|a medias|mitad mitad|half and half)(?= )', ' 50% 50%', 'g');
  t := regexp_replace(t, ' (a|en|por) partes iguales(?= )', ' 50% 50%', 'g');
  t := regexp_replace(t, ' (la |las |una |otra |la otra )?(mitad|mita)(?= )', ' 50%', 'g');
  t := regexp_replace(t, ' por medio de(?= )', ' con', 'g');
  t := regexp_replace(t, ' medio (?=((de |del |de la |la )?(empresa|negocio|compania)|m+i+[oa]+|personal) )', ' 50% ', 'g');
  t := regexp_replace(t, ' (las |los )?dos (tercios|terceras partes)(?= )', ' 66_67%', 'g');
  t := regexp_replace(t, ' (las |los )?tres (cuartas partes|cuartos|cuartas)(?= )', ' 75%', 'g');
  t := regexp_replace(t, ' ((un |el )?tercio|(una |la )?tercera parte)(?= )', ' 33_33%', 'g');
  t := regexp_replace(t, ' (una |la )?cuarta parte(?= )', ' 25%', 'g');
  t := regexp_replace(t, ' (las |los )?cuatro (quintas partes|quintos|quintas)(?= )', ' 80%', 'g');
  t := regexp_replace(t, ' (las |los )?tres (quintas partes|quintos|quintas)(?= )', ' 60%', 'g');
  t := regexp_replace(t, ' (las |los )?dos (quintas partes|quintos|quintas)(?= )', ' 40%', 'g');
  t := regexp_replace(t, ' (una |la )?quinta parte(?= )', ' 20%', 'g');
  t := regexp_replace(t, ' (una |la )?sexta parte(?= )', ' 16_67%', 'g');
  t := regexp_replace(t, ' (una |la )?octava parte(?= )', ' 12_5%', 'g');
  t := regexp_replace(t, ' (una |la )?decima parte(?= )', ' 10%', 'g');
  -- («un cuarto» es también una habitación: solo si detrás dice de quién es)
  t := regexp_replace(t, ' (un|el) cuarto(?=( (es|seria|de|del|la|el|lo|para|pa))* (' || c_emp || '|m+i+[oa]+|personal) )', ' 25%', 'g');
  t := regexp_replace(t, ' (un|el) quinto(?=( (es|seria|de|del|la|el|lo|para|pa))* (' || c_emp || '|m+i+[oa]+|personal) )', ' 20%', 'g');
  -- cada número, con lo que es, pegado: «60%», «$300»
  t := regexp_replace(t, ' ?% ?', '% ', 'g');
  t := regexp_replace(t, ' ([0-9_]+) (por ?ciento|percent)(?= )', ' \1%', 'g');
  t := regexp_replace(t, '[$] ?([0-9])', ' $\1', 'g');
  t := regexp_replace(t, ' ([0-9_]+) (dolares|dolar|dollars?|dls|usd|pesos|bucks)(?= )', ' $\1', 'g');
  t := ' ' || btrim(regexp_replace(t, ' +', ' ', 'g')) || ' ';
  -- OTRA EMPRESA, por su nombre: «para la compañía Granito Tal»
  t := regexp_replace(t, ' (la |una |otra )?' || c_emp || ' zzmay (?!' || c_sig || ' )', ' zzotra ', 'g');
  t := replace(t, ' zzmay ', ' ');
  t := regexp_replace(t, ' (para|pa|a|de|con) (la |una |otra )?compania (?=[^ ])(?!' || c_sig || ' )', ' \1 zzotra ', 'g');
  if t !~ (' ' || c_mio || ' ') then
    t := regexp_replace(t, ' (para|pa|a) (la |una |otra )?empresa (?=[^ ])(?!' || c_sig || ' )', ' \1 zzotra ', 'g');
  end if;
  -- QUIÉN LO PAGA, dicho al revés: «el 60% lo paga la empresa», «la mitad la pago yo»
  t := regexp_replace(t, ' ([$]?[0-9_]+%?) (lo |la |los |las )?(paga|pagara|pone|cubre|pago|puso|lleva) (la |el )?' || c_emp || '(?= )', ' \1 es de la empresa', 'g');
  t := regexp_replace(t, ' ([$]?[0-9_]+%?) (lo |la |los |las )?(pago|pague|pongo|puse|cubro) yo(?= )', ' \1 es mio', 'g');
  -- LOS PORCENTAJES QUE NO SON DE UN REPARTO: un anticipo, una propina, una subida. (El 50% DEL anticipo sí lo puede ser)
  t := regexp_replace(t, ' ' || c_de || '(( (del|de|fue|es|era|con|un|el|al|por|como|en))*) [0-9_]+%(?= )', ' \1\2 zznum', 'g');
  t := regexp_replace(t, ' [0-9_]+% ((de|como|por|en) )?' || c_de || '(?= )', ' zznum \3', 'g');
  t := regexp_replace(t, ' ((le |me |nos |lo |la )?(sub(io|ieron|e|en)|aument(o|aron|a)|baj(o|aron)|cobr(o|aron|an) de mas))(( (un|el|al|en|como|casi))*) [0-9_]+%(?= )', ' \1\7 zznum', 'g');
  -- LOS ENTEROS QUE TAMPOCO: el modelo o el año de un vehículo («el camión 2500», «modelo 2019», «la X-150»), y cuántos meses, cuotas o cosas
  t := regexp_replace(t, ' ((camion|camioneta|troca|trokita|truck|carro|coche|van|vehiculo|trailer|traila|moto|motor|modelo|serie|ano|year|edicion)( (del|de|ano|modelo))*) [0-9]{2,4}(?= )', ' \1', 'g');
  t := regexp_replace(t, ' ([b-df-nq-xz]) [0-9]{2,4}(?= )', ' \1', 'g');
  t := regexp_replace(t, ' (19[5-9][0-9]|20[0-4][0-9])(?= )(?! (son|dolar|dolares) )', ' zzano', 'g');
  t := regexp_replace(t, ' (cuota|pago|numero|num) (numero |num )?[0-9]{1,3} de [0-9]{1,3}(?= )', ' \1', 'g');
  t := regexp_replace(t, ' (cuota|numero|num) (numero |num )?[0-9]+(?= )', ' \1', 'g');
  t := regexp_replace(t, ' [0-9]+ (mes|meses|dias?|semanas?|anos|ano|vez|veces|pagos|cuotas|millas|galones|personas|muchachos|obras|horas|llantas|pies|libras|piezas|cosas)(?= )', ' \1', 'g');
  return ' ' || btrim(regexp_replace(replace(t, '_', '.'), ' +', ' ', 'g')) || ' ';
end $$;
$mx_l02$;
  execute $mx_l02$
revoke execute on function public.fn_bandeja_frase_llana(text) from public, anon, authenticated, service_role;
$mx_l02$;
  execute $mx_l02$
comment on function public.fn_bandeja_frase_llana(text) is 'c17: (C-F64) una frase de Edgar en minúsculas, sin tildes ni signos, con cada número en una sola forma (60%, $200.05, 300; la mitad = 50%, un cuarto = 25%, quince por ciento = 15%, doscientos dólares = $200), y sin los que no son de un reparto: el modelo o el año de un vehículo, los meses, las cuotas; el porcentaje de un anticipo o una propina queda como «zznum», y otra compañía, como «zzotra». No lee nada.';
$mx_l02$;

  v_paso := 'fn_bandeja_frase_parte(text)';
  execute $mx_l02$
create or replace function public.fn_bandeja_frase_parte(p_frase text) returns text
language plpgsql immutable
set search_path = public, pg_temp
as $$
declare
  t       text := fn_bandeja_frase_llana(p_frase);
  v_neg   boolean;
  v_emp   boolean;
  v_mio   boolean;
  v_parte boolean;
  v_nomio boolean;    -- (dice que NO es suyo)
  v_luego boolean;    -- (habla de ahora y después: una parte puede ser un plazo)
  c_emp   constant text := '(e[mn]presa|negocio|compan[iy]a|company|business)';
  c_mio   constant text := '(m+i+[oa]+s?|per[sz]+o?n+a?l+(es)?|pre[sz]onal|personalmente)';
  c_num   constant text := '[$]?[0-9]+([.][0-9]+)?%?';
begin
  -- 1. lo que nombra a la empresa y no dice de quién es el gasto
  t := regexp_replace(t, ' (la |una |mi |esa |esta |el |un |mis |las |los )?(tarjetas?|card|cuentas?|chequeras?|cheques?|banco|zelle|credito|debito|dinero|plata|efectivo|fondos|lana)'
                         || '( de (credito|debito|cheques|banco))?( chase| visa| amex)?( de| del| con)( la| el| mi)? ' || c_emp || '(?= )', ' ', 'g');
  t := regexp_replace(t, ' (pag[a-z]*|compr[a-z]*|carg[a-z]*|cobr[a-z]*|puse|puso|sal(io|e))( (con|por|de|desde|en))? (la |el )?' || c_emp || '(?= )', ' ', 'g');
  t := regexp_replace(t, ' (una|otra|esa|aquella|cualquier|alguna|dos|otras|unas) (empresas?|companias?|negocios?)(?= )', ' ', 'g');
  t := regexp_replace(t, ' (una|la|esta|otra) (empresa|compania)( (de|del|que)( la| el| los| las)? (?!(mi|nosotros|edgar|parte|m+i+[oa]+|personal|es|uso|yo|el|la|un|una|ambos|todos) )[a-z]+'
                         || '| (electrica|telefonica|aseguradora|financiera|constructora))(?= )', ' ', 'g');
  t := regexp_replace(t, ' personal (de|del|en|al)(?= )', ' gente \1', 'g');
  t := regexp_replace(t, ' (el|al|del) personal(?= )(?! (el |un )?[$]?[0-9])', ' \1 gente', 'g');
  t := regexp_replace(t, ' (en |de |para |pa )?mi (empresa|negocio|compania)(?= )', ' de la empresa', 'g');
  -- lo suyo dicho de otra forma
  t := regexp_replace(t, ' para mi(?= (,|y|[?]|tambien|uso|casa|familia|mismo|solo)? )', ' personal', 'g');
  t := regexp_replace(t, ' (para |pa |de |en )mi(?= [,?]* ?$)', ' personal', 'g');
  t := regexp_replace(t, ' (de |para |pa |en )?mi (casa|familia|uso|bolsillo|hogar|vida)( personal)?(?= )', ' personal', 'g');
  t := regexp_replace(t, ' (para|pa) ((el|mi) )?trabajo(?= )', ' de la empresa', 'g');
  -- («la empresa y yo», si habla de partir; «yo lo demás»)
  if t ~ ' (divid[a-z]*|repart[a-z]*|compart[a-z]*|part(e|ir)l[oa]s?|entre|partes?|[0-9.]+%) ' then
    t := regexp_replace(t, ' ' || c_emp || ' (y|e) (a )?(yo|mi)(?= )', ' \1 y personal', 'g');
    t := regexp_replace(t, ' (yo|mi) (y|e) ((la|el) )?' || c_emp || '(?= )', ' personal y \5', 'g');
  end if;
  t := regexp_replace(t, ' yo( (pago|pongo|cubro|pague|puse))? (lo demas|el resto|lo otro|el otro|la otra)(?= )', ' personal \3', 'g');
  t := regexp_replace(t, ' yo( (el|un|pago|pongo|pague|puse))*(?= ' || c_num || ' )', ' personal', 'g');
  -- 2. «parte» que no es una parte del gasto
  t := regexp_replace(t, ' (de|por) parte de(?= )', ' ', 'g');
  t := regexp_replace(t, ' form[a-z]* parte de(l)?(?= )', ' es de', 'g');
  -- (una pieza que se compró: «es una parte mía que compré»)
  t := regexp_replace(t, ' (una|la|esa|esta|otra|unas|las) partes?( (mia|mias|mio|(de|para) la empresa))? que (le |me |nos )?(compr|ped|orden|cambi|puse|pusi|instal)[a-z]*(?= )', ' \3 ', 'g');
  t := regexp_replace(t, ' (una |la |esa |esta |otra |las |unas )?partes? (de )?(arriba|abajo|atras|adelante|enfrente|afuera|adentro|delantera|trasera|superior|inferior|del frente|del techo)(?= )', ' ', 'g');
  t := regexp_replace(t, ' (una|unas|la|las|otra|otras|esa|esta|varias|unos|compre|son) partes? (para|pa) (el |la |mi |un |una |los |las )?(troca|trokita|camion|camioneta|carro|coche|van|truck|trailer|traila|moto|vehiculo|maquina|generador|aire|panel|lavadora)(?= )', ' ', 'g');
  t := regexp_replace(t, ' partes (de|del|para|pa) (el |la |mi |un |una |los |las )?(troca|camion|camioneta|carro|coche|van|truck|trailer|traila|moto|vehiculo|maquina|motor)(?= )', ' ', 'g');
  t := regexp_replace(t, ' (pago|abono|cuota|pague|pagar|debia|debo) (de )?(una|la|otra) parte(?= )', ' ', 'g');
  t := regexp_replace(t, ' (la|una|esa|otra) parte (que )?(faltaba|falta|debia|debo|quedaba|queda|restante|pendiente)(?= )', ' ', 'g');
  t := regexp_replace(t, ' (repart|compart|divid)[a-z]*( (a|en|entre|la|el|los|las|un|una|unos|unas|de|del|por|para|dos|tres|varias|varios|mas))* (comida|almuerzos?|lunch|desayunos?|material(es)?|obras?|proyectos?|trabajos?|cables?|agua|hielo|herramientas?|muchachos|cuadrilla|gente|trabajadores|volantes|flyers|tarjetas)(?= )', ' ', 'g');
  -- «100% de la empresa» no es un reparto
  t := regexp_replace(t, ' (un |al )?100%(?= )', ' ', 'g');
  -- 3. lo negado: «no es todo de la empresa» SÍ dice que es por partes; «no es de la empresa», que no lo es
  v_nomio := t ~ (' no( (es|son|era|fue))?( nada)?( (de|del|para|pa))? ' || c_mio || ' ');
  v_luego := t ~ ' (ahora|despues|luego|proxim[oa]|que viene|siguiente|al final|al terminar) ';
  t := regexp_replace(t, ' no( (es|son|era|fue))? (todo|toda|todos|solo|solamente|nomas|nada mas)( (es|son|era|fue))?( (de|del|para|pa))?( (la|el))? ' || c_emp || '(?= )', ' parte empresa', 'g');
  t := regexp_replace(t, ' no( (es|son|era|fue))? (todo|toda|todos|solo|solamente|nomas|nada mas)( (es|son|era|fue))?( (de|del|para|pa))? ' || c_mio || '(?= )', ' parte personal', 'g');
  t := regexp_replace(t, ' no( (es|son|era|fue|seria))?( nada)?( (de|del|para|pa))?( (la|el))? ' || c_emp || '(?= )', ' ', 'g');
  t := regexp_replace(t, ' no( (es|son|era|fue|seria))?( nada)?( (de|del|para|pa))? ' || c_mio || '(?= )', ' ', 'g');
  t := regexp_replace(t, ' +', ' ', 'g');
  -- («no es mío, es parte de la empresa»: que le pertenece, no que sea una parte)
  if v_nomio then
    t := regexp_replace(t, ' (es|son|era|seria) parte ((de|del|para) )?((la|el) )?' || c_emp || '(?= )', ' es de la empresa', 'g');
  end if;
  v_neg := t ~ ' (no|ni|nunca|tampoco|[?]) ';
  v_emp := t ~ (' ' || c_emp || ' ');
  v_mio := t ~ (' ' || c_mio || ' ');
  v_parte := t ~ ' (partes?|resto|lo demas|mayoria|porcentaje|compartid[oa]s?|comparto|repart[a-z]*|divid[a-z]*|part(e|ir)l[oa]s?|ambos|los dos|las dos) '
             or t ~ ' [0-9.]+% '
             or t ~ (' ' || c_num || ' ((es|son|de|del|la|el|para|pa) )*(' || c_emp || '|' || c_mio || ') ');
  -- (c) «mío y también de la empresa», «de la empresa y para mí»
  v_parte := v_parte or t ~ (' ' || c_mio || ' y (tambien )?((de|del|para|pa) )?((la|el) )?' || c_emp || ' ')
                     or t ~ (' ' || c_emp || ' y (tambien )?((de|para|pa|uso) )*' || c_mio || ' ');
  if v_parte and ((v_emp and v_mio)
                  -- (b) una sola de las dos, pero dicho como parte: «la mayor parte es de la empresa», «la mitad es mía»
                  -- («el 50% para la compañía», sin nada suyo, puede ser lo de otra: no basta)
                  or t ~ (' (parte|mayoria|[0-9.]+%) ((es|son|era|seria|va|de|del|la|el|lo|para|pa|uso) )*' || c_emp || ' ')
                     and t !~ ' (para|pa|a) (la )?compan[iy]a '
                  or t ~ (' (parte|mayoria|[0-9.]+%) ((es|son|era|seria|va|uso|para|de) )*' || c_mio || ' ')
                  -- «la empresa paga el 60%», «yo pago la mitad»; «a medias con la empresa»
                  or t ~ (' ' || c_emp || '( (paga|pagara|pone|pondra|cubre|cubrio|lleva|aporta|pago|puso|el|la|un|como|solo))* [0-9.]+% ((,|y|pero) |$)') and not v_luego
                  or t ~ (' ' || c_mio || '( (pago|pongo|cubro|pague|puse|el|la|un|como|solo))* [0-9.]+% ((,|y|pero) |$)') and not v_luego
                  or t ~ (' 50% 50% (con|entre) ((la|el) )?' || c_emp || ' ')) then
    return case when v_neg then 'duda' else 'si' end;
  end if;
  -- las dos cosas afirmadas, sin decir que es por partes
  if v_emp and v_mio
     and t ~ ('( (es|son|era|fue)( [a-z]+){0,3}|^)( si| pues| la| el| lo)* ' || c_mio || ' ')
     and t ~ (' (es|son|era|fue|y|tambien|si|pero|,)( (es|son|tambien|si|todo|un|gasto))* (de|del|para) ((la|el) )?' || c_emp || ' ') then
    return 'duda';
  end if;
  return null;
end $$;
$mx_l02$;
  execute $mx_l02$
revoke execute on function public.fn_bandeja_frase_parte(text) from public, anon, authenticated, service_role;
$mx_l02$;
  execute $mx_l02$
comment on function public.fn_bandeja_frase_parte(text) is 'c17: (C-F64) ¿la frase de Edgar dice que un cargo es parte de la empresa y parte suyo? «si», «duda» (dice las dos cosas sin decir que es por partes, lo pregunta o lo niega en parte) o nulo. Con qué se pagó («la tarjeta de la empresa»), otra empresa («la empresa de mudanza») y las piezas («una parte para la troca») no cuentan. No lee nada.';
$mx_l02$;

  v_paso := 'fn_bandeja_frase_reparto(text,numeric)';
  execute $mx_l02$
create or replace function public.fn_bandeja_frase_reparto(p_frase text, p_monto numeric) returns jsonb
language plpgsql immutable
set search_path = public, pg_temp
as $$
declare
  t      text := fn_bandeja_frase_llana(p_frase);
  v_car  numeric := abs(coalesce(p_monto, 0));
  n      text;
  v      numeric;
  v_tk   text[] := '{}';
  v_pct  int := 0;
  v_din  int := 0;
  v_a    jsonb := '[]'::jsonb;   -- lo que dice cada número si su dueño va DETRÁS («60% de la empresa»)
  v_b    jsonb := '[]'::jsonb;   -- y si va DELANTE («la empresa 60%»)
  v_ea   numeric;
  v_eb   numeric;
  v_s    text;
  v_i    int := 0;
  x      text[];
  v_ant  text;
  v_sig  text;
  v_des  boolean := false;       -- (se leyó un entero sin «$» ni centavos como dinero)
  v_sue  boolean := false;       -- (hay un número que no se sabe si es del reparto)
  v_cd   text;
  c_emp  constant text := '(?:e[mn]presa|negocio|compan[iy]a|company)';
  c_mio  constant text := '(?:m+i+[oa]+s?|per[sz]+o?n+a?l+(?:es)?|mi(?! )|yo|mi(?= [,y?])|mi(?= $))';
  c_des  constant text := '(?: (?:es|son|seria|serian|va|van|de|del|para|pa|a|la|el|lo|que|gasto|la parte|mi parte|uso|cosa|todo))*';
  c_del  constant text := '(?: (?:es|son|paga|pagara|pone|pondra|pongo|pago|pague|puso|puse|lleva|cubre|cubro|cubrio|aporta|el|un|una|la|como))*';
begin
  v_sue := t ~ ' (zznum|zzotra) ';
  -- («mi parte es $200», «la parte de la empresa es 300»)
  t := regexp_replace(t, ' (?:mi parte|(?:la )?parte mia) (?:es|son|seria)(?: de)? ([$]?[0-9.]+%?)(?= )', ' \1 es mio', 'g');
  t := regexp_replace(t, ' (?:la )?parte (?:de |del )?(?:la |el )?' || c_emp || ' (?:es|son|seria)(?: de)? ([$]?[0-9.]+%?)(?= )', ' \1 es de la empresa', 'g');
  -- («60/40 empresa y yo»: el primero es del primero)
  t := regexp_replace(t, ' ([0-9.]+%)(?: (?:,|y))? ([0-9.]+%)(?: (?:entre|para|de|la|el|,))* (' || c_emp || ')(?: (?:,|y|e|para))* (' || c_mio || ')(?= )', ' \1 \3 \2 \4', 'g');
  t := regexp_replace(t, ' ([0-9.]+%)(?: (?:,|y))? ([0-9.]+%)(?: (?:entre|para|de|,))* (' || c_mio || ')(?: (?:,|y|e|para|la|el))* (' || c_emp || ')(?= )', ' \1 \3 \2 \4', 'g');
  -- UN ENTERO SIN «$», SIN «%» Y SIN CENTAVOS («300 son míos») es dinero solo si su dueño va pegado («es», «son», «de») y delante no hay un
  -- nombre cualquiera: «la Tal 1500 mía y de la empresa» es el modelo de algo. Con cien o menos puede ser un porcentaje: no se adivina
  x := string_to_array(btrim(t), ' ');
  for v_i in 1..cardinality(x) loop
    continue when x[v_i] !~ '^[0-9]+$' or abs(x[v_i]::numeric - v_car) < least(1, v_car / 100) or x[v_i]::numeric = v_car;
    v_ant := ' ' || array_to_string(x[:v_i - 1], ' ');
    v_sig := ' ' || array_to_string(x[v_i + 1:], ' ') || ' ';
    if x[v_i]::numeric > 100
       and (v_sig ~ ('^(?: (?:es|son|seria|serian|de|del|la|el|lo|para|pa))* (?:' || c_emp || '|' || c_mio || ') ')
              and (v_ant ~ '^ ?$|( |^)(,|y|pero|son|es|los|unos|solo|solamente|nomas|que|porque|entonces|pago|pague|puse|pongo|paga|pone|puso)$' or v_sig ~ '^ son ')
            or v_ant ~ (' (?:' || c_emp || '|m+i+[oa]+s?|yo) (?:me |le )?(?:paga|pagara|pone|pondra|pongo|pago|pague|puso|puse|lleva|cubre|cubro|aporta)(?: (?:los|unos|como|solo))?$')) then
      x[v_i] := '$' || x[v_i];
      v_des := true;
    elsif x[v_i]::numeric > 100 or v_sig !~ ('^(?: (?:es|son|seria|serian|de|del|la|el|lo|para|pa))* (?:' || c_emp || '|' || c_mio || ') ') then
      -- (ni de un reparto claro, ni con dueño: se aparta)
      x[v_i] := 'zznum';
      v_sue := true;
    end if;
  end loop;
  t := ' ' || array_to_string(x, ' ') || ' ';
  v_i := 0;
  for n in select r[1] from regexp_matches(t, ' ([$]?[0-9]+(?:[.][0-9]+)?%?)(?= )', 'g') r loop
    -- (el total del cargo, repetido en la frase, no es una parte)
    continue when n !~ '%' and (replace(n, '$', '')::numeric = v_car or abs(replace(n, '$', '')::numeric - v_car) < least(1, v_car / 100));
    v_tk := v_tk || n;
    if n ~ '%' then
      v_pct := v_pct + 1;
    elsif n ~ '^[$]' or n ~ '[.][0-9]{2}$' or n::numeric > 100 then
      v_din := v_din + 1;
    end if;
  end loop;
  if cardinality(v_tk) = 0 then
    -- (un número que no se supo leer —«33,5», «60porciento»— es un número)
    -- (ni el que se dijo con letras de una forma que no se conoce: «veintipico por ciento», «la novena parte»)
    return case when t ~ ' ([^ ]*%|por ?ciento|porciento|percent|un (quinto|sexto|octavo|noveno|decimo)|[a-z]*(avo|ava)s?( partes?)?|(cuart|quint|sext|septim|octav|noven|decim)as? partes?|(dos|tres|cuatro|cinco|seis|siete) cuartos) '
                     or regexp_replace(t, ' [$]?[0-9]+([.][0-9]+)?(?= )', ' ', 'g') ~ '[0-9]' then '{"hay": true}'::jsonb
                when v_sue then '{"hay": true, "suelto": true}'::jsonb end;
  end if;
  -- («a medias entre la empresa y yo»: ese «entre» no es «entre 50 y 60»)
  t := regexp_replace(t, ' entre (?=((la|el|mi) )?(e[mn]presa|negocio|compan[iy]a|yo|mi|ambos|nosotros|los dos|las dos) )', ' con ', 'g');
  -- de dos clases, uno que puede ser las dos («60 de la empresa»), o una frase que duda, niega o habla de otra vez: no se lee
  if (v_pct > 0 and v_din > 0) or v_pct + v_din <> cardinality(v_tk)
     -- (o un número que es de los dos a la vez: «$500 de la empresa y mío», sin decir lo demás: es el cargo, no una parte)
     or t ~ (' [$]?[0-9.]+%?' || c_des || ' (?:' || c_emp || '(?: (?:,|y|e|pero))+(?: (?:tambien|es|son|de|del|la|el|para|pa|uso))* ' || c_mio || '|'
             || '(?:m+i+[oa]+s?|personal)(?: (?:,|y|e|pero))+(?: (?:tambien|es|son|de|del|la|el|para|pa|uso))* ' || c_emp || ')'
             || '(?! (?:es |son |en )?(?:lo demas|el resto|resto|lo otro|la otra|el otro|(?:el |la )?[$]?[0-9]))(?= )')
     or t ~ ' (mas de|mas del|menos de|menos del|arriba del?|cerca del?|alrededor del?|al final|al terminar) '
     or t ~ ' (no|ni|creo|casi|quizas?|acaso|tal vez|mas o menos|aproximad[a-z]*|aprox|como|antes|pasad[oa]s?|anterior(es)?|otr[oa]s? (mes|meses|vez|veces|ano)|normalmente|entre|o|[?]) ' then
    return '{"hay": true}'::jsonb;
  end if;
  v_cd := case when v_pct > 0 then replace(c_des, '|uso|', '|parte|uso|') else c_des end;
  if v_pct >= 2 and v_tk <@ array['50%'] then
    return '{"de": "pct_empresa", "numero": "50"}'::jsonb;
  end if;
  foreach n in array v_tk loop
    v := replace(replace(n, '$', ''), '%', '')::numeric;
    v_s := replace(replace(n, '$', '[$]'), '.', '[.]');
    if t ~ (' ' || v_s || v_cd || ' ' || c_emp || ' ') then
      v_a := v_a || to_jsonb(v);
    end if;
    if t ~ (' ' || v_s || v_cd || ' ' || c_mio || ' ') then
      v_a := v_a || to_jsonb(case when v_pct > 0 then 100 else v_car end - v);
    end if;
    if jsonb_array_length(v_a) = v_i + 1 then
      null;
    else
      v_ea := -1;   -- (sin dueño detrás, o con dos)
    end if;
    if t ~ (' ' || c_emp || c_del || ' ' || v_s || ' ') then
      v_b := v_b || to_jsonb(v);
    end if;
    if t ~ (' ' || c_mio || c_del || ' ' || v_s || ' ') then
      v_b := v_b || to_jsonb(case when v_pct > 0 then 100 else v_car end - v);
    end if;
    if jsonb_array_length(v_b) <> v_i + 1 then
      v_eb := -1;
    end if;
    v_i := v_i + 1;
  end loop;
  -- todos los números con su dueño detrás y diciendo lo mismo; o todos con él delante. Si las dos lecturas valen y no dicen lo mismo, no
  v_ea := case when v_ea is null and (select count(distinct e) from jsonb_array_elements(v_a) e) = 1 then (v_a->>0)::numeric end;
  v_eb := case when v_eb is null and (select count(distinct e) from jsonb_array_elements(v_b) e) = 1 then (v_b->>0)::numeric end;
  if v_ea is null and v_eb is null or v_ea is not null and v_eb is not null and v_ea <> v_eb then
    return '{"hay": true}'::jsonb;
  end if;
  v := coalesce(v_ea, v_eb);
  return case when v_pct > 0 then jsonb_build_object('de', 'pct_empresa', 'numero', trim_scale(v)::text)
              else jsonb_build_object('de', 'monto_mio', 'numero', trim_scale(v_car - v)::text) end
         || case when v_des then '{"desnudo": true}'::jsonb else '{}'::jsonb end;
end $$;
$mx_l02$;
  execute $mx_l02$
revoke execute on function public.fn_bandeja_frase_reparto(text, numeric) from public, anon, authenticated, service_role;
$mx_l02$;
  execute $mx_l02$
comment on function public.fn_bandeja_frase_reparto(text, numeric) is 'c17: (C-F64) el número del reparto que dice la frase, solo si se lee sin duda de quién es: {de: pct_empresa o monto_mio, numero, y desnudo si es un entero sin «$» ni centavos}; {hay: true, suelto: true} si trae uno que quizá no es del reparto (un modelo, el porcentaje de un anticipo); {hay: true} si trae un número y no se sabe de qué parte es (o duda, niega o habla de otra vez); nulo si no trae ninguno. No lee nada.';
$mx_l02$;

  v_paso := 'fn_bandeja_frase_numero(text,text,numeric)';
  execute $mx_l02$
create or replace function public.fn_bandeja_frase_numero(p_frase text, p_de text, p_numero numeric) returns boolean
language sql immutable
set search_path = public, pg_temp
as $$
  select p_numero is not null and p_de in ('pct_empresa', 'pct_mio', 'monto_empresa', 'monto_mio')
         and exists (select 1
                       from regexp_matches(fn_bandeja_frase_llana(p_frase), ' ([$]?)([0-9]+(?:[.][0-9]+)?)(%?)(?= )', 'g') r
                      where abs(r[2]::numeric - p_numero) < 0.01
                        and case when p_de like 'pct%' then r[1] = '' else r[3] = '' end)
$$;
$mx_l02$;
  execute $mx_l02$
revoke execute on function public.fn_bandeja_frase_numero(text, text, numeric) from public, anon, authenticated, service_role;
$mx_l02$;
  execute $mx_l02$
comment on function public.fn_bandeja_frase_numero(text, text, numeric) is 'c17: (C-F64) si el número del reparto que manda la IA está escrito en la frase de Edgar (con cifras, con letras o como fracción), y es de la misma clase (un «$» no es un porcentaje, ni un «%» un dinero). Si no está, la base no lo usa. No lee nada.';
$mx_l02$;

  v_paso := 'fn_bandeja_dimelo_contexto(uuid,uuid,text)';
  execute $mx_l02$
create or replace function public.fn_bandeja_dimelo_contexto(p_movimiento uuid, p_dueno uuid, p_frase text) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  cfg8     contador_config;
  cfg      bandeja_config;
  m        movimientos_banco;
  mem      bandeja_memoria;
  c        jsonb;
  c_ia     jsonb;
  pr       jsonb;
  v_c6     text;
  v_frase  text := nullif(btrim(regexp_replace(coalesce(p_frase, ''), '\s+', ' ', 'g')), '');
  v_fl     text;
  v_tope   jsonb;
  v_fijo   jsonb;
  v_mov    jsonb;
  v_fact   jsonb;
  v_env    jsonb;
  v_cli    text;
  v_od     jsonb;
  v_t      text;
  v_i      int;
  v_j      int;
  v_no     boolean;
  c_max    constant int := 40;
begin
  perform fn_contador_exigir();
  if p_dueno is null or not exists (select 1 from perfiles p where p.id = p_dueno and p.rol = 'dueno' and coalesce(p.activo, true)) then
    raise exception using errcode = '42501', message = 'La Bandeja la contesta solo Edgar (el dueño).';
  end if;
  cfg8 := fn_contador_cfg();
  select * into cfg from bandeja_config where id = 1;
  if not coalesce(cfg.dimelo, false) then
    raise exception using errcode = 'MX008', message = 'La caja «Dímelo con tus palabras» está apagada.';
  end if;
  if v_frase is null or length(v_frase) < 3 or length(v_frase) > 600 then
    raise exception using errcode = '22023', message = 'Escribe qué es en una frase (hasta 600 letras).';
  end if;
  select * into m from movimientos_banco where id = p_movimiento;
  if not found or m.estado <> 'pendiente' then
    raise exception using errcode = 'MX008', message = 'Ese movimiento ya no está en la Bandeja.';
  end if;
  v_tope := fn_contador_tope();
  if coalesce((v_tope->>'bloqueado')::boolean, false) then
    return jsonb_build_object('bloqueado', true, 'motivo', v_tope->>'motivo', 'tope', v_tope);
  end if;
  c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
  -- (el NOMBRE de la contraparte que se le da a la IA sale de la descripción YA TAPADA: el de un Zelle es a veces un correo, que
  -- c6 deja normalizado —«JPEREZ OBRAS EJEMPLO COM»— y la máscara de texto ya no reconoce)
  c_ia := fn_bandeja_contraparte(fn_contador_sin_datos_norm(m.desc_norm, m.descripcion, m.memo), m.memo, m.monto, m.tipo_banco, m.cheque);
  -- (lo que la app ya sabe de ese dinero: lo deposita un prestamista, o lo manda el propio Edgar; y —cuarta vuelta— también de un
  -- CARGO: va a un prestamista, o sea que es la cuota de un préstamo. Antes eso solo lo sabía la tarjeta: a la IA no se le decía,
  -- y «es un gasto de Intereses» quedaba pendiente)
  pr := fn_bandeja_prestamista(m.desc_norm);
  v_c6 := coalesce(m.propuesta->>'motivo', 'sin_propuesta');
  select * into mem from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa;
  v_fact := fn_bandeja_facturas();
  v_fl := lower(v_frase);
  v_cli := (select nullif(lower(btrim(p.cliente)), '') from proyectos p where p.id = mem.datos->>'proyecto_id');
  -- LAS FACTURAS QUE LE SIRVEN A ESTE MOVIMIENTO (un depósito), por orden de lo que pueden explicarlo
  select coalesce(jsonb_agg(z.f - 'monto' order by z.orden, z.dias, z.n) filter (where z.pos <= c_max), '[]'::jsonb) into v_env
    from (select y.*, row_number() over (order by y.orden, y.dias, y.n) as pos
            from (select t.f, t.n,
                         abs((t.f->>'fecha')::date - m.fecha) as dias,
                         case when length(coalesce(t.f->>'num', '')) >= 3 and position(lower(t.f->>'num') in v_fl) > 0 then 0
                              when length(coalesce(t.f->>'obra', '')) >= 4 and position(lower(t.f->>'obra') in v_fl) > 0 then 0
                              when length(coalesce(t.f->>'cliente', '')) >= 4 and position(lower(t.f->>'cliente') in v_fl) > 0 then 0
                              when (t.f->>'saldo')::numeric = m.monto or coalesce((t.f->>'retencion')::numeric, 0) = m.monto then 1
                              when c->>'clase' = 'procesador' and (t.f->>'saldo')::numeric > m.monto
                                   and (t.f->>'saldo')::numeric - m.monto <= round(0.035 * (t.f->>'saldo')::numeric + 0.30, 2) then 1
                              when mem.accion = 'cobro' and (t.f->>'proyecto_id' = mem.datos->>'proyecto_id'
                                                             or (v_cli is not null and lower(btrim(t.f->>'cliente')) = v_cli)) then 2
                              when coalesce((t.f->>'marcada')::boolean, false)
                                   and (t.f->>'cobrada_el' is null or (t.f->>'cobrada_el')::date between m.fecha - 12 and m.fecha + 3) then 3
                              else 5 end as orden
                    from jsonb_array_elements(v_fact) with ordinality as t(f, n)
                   where m.monto > 0) y) z;
  v_fijo := jsonb_build_object(
    'categorias', (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                            'grupo', g->>'nombre', 'categoria', s->>'nombre', 'accion', s->>'accion', 'cuenta', s->>'cuenta',
                            'tipo', s->>'tipo', 'pide_obra', s->'obra')) order by gi, si), '[]'::jsonb)
                     from jsonb_array_elements(fn_bandeja_categorias()) with ordinality as a(g, gi)
                     cross join lateral jsonb_array_elements(a.g->'sub') with ordinality as b(s, si)),
    'cuentas', (select coalesce(jsonb_agg(jsonb_build_object('cuenta', k.codigo, 'nombre', k.nombre, 'obra', k.regla_obra) order by k.codigo), '[]'::jsonb)
                  from v_contador_cuentas vc join cuentas k on k.codigo = vc.codigo
                 -- (C-F30: y el material en bodega, la cuenta de esa categoría, que la validación ya admite)
                 where k.tipo in ('costo', 'gasto', 'otro_gasto') or k.codigo ~ '^15'
                       or k.codigo = (select c3.cuenta from fn_bandeja_cat() c3 where c3.clave = 'bodega')),
    'obras', (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object('id', x.id, 'nombre', x.nombre, 'cliente', x.cliente, 'estado', x.estado))
                                        order by x.act desc, x.nombre), '[]'::jsonb)
                from (select p.id, p.nombre, p.cliente, p.estado, (p.estado in ('aprobado', 'ejecucion', 'pausa')) as act
                        from proyectos p
                       where p.estado in ('aprobado', 'ejecucion', 'pausa')
                          or exists (select 1 from jsonb_array_elements(v_fact) f where f->>'proyecto_id' = p.id)
                          or p.actualizado > now() - interval '400 days'
                       order by (p.estado in ('aprobado', 'ejecucion', 'pausa')) desc, p.actualizado desc nulls last
                       limit 80) x),
    'cuentas_propias', (select coalesce(jsonb_agg(jsonb_build_object(
                                 'cuenta', x->>'codigo', 'nombre', x->>'nombre',
                                 'tipo', case when (x->>'tarjeta')::boolean then 'tarjeta' else 'banco' end) order by x->>'codigo'), '[]'::jsonb)
                          from jsonb_array_elements(fn_bandeja_cuentas_propias()) x),
    'prestamos', (select coalesce(jsonb_agg(jsonb_build_object('prestamo_id', p.id, 'prestamista', p.prestamista) order by p.creado_el), '[]'::jsonb)
                    from prestamos p),
    'cuadrilla', case when to_regprocedure('public.fn_jornal_pago(jsonb)') is null then '[]'::jsonb
                      else (select coalesce(jsonb_agg(jsonb_build_object('usuario_id', p.id, 'nombre', p.nombre) order by p.nombre), '[]'::jsonb)
                              from perfiles p where p.rol <> 'dueno' and coalesce(p.activo, true)) end,
    'proveedores', case when to_regclass('public.proveedores') is null then '[]'::jsonb
                        else (select coalesce(jsonb_agg(jsonb_build_object('proveedor_id', x.id, 'nombre', x.nombre) order by x.nombre), '[]'::jsonb)
                                from (select pv.id, pv.nombre from proveedores pv where coalesce(pv.activo, true) order by pv.creado_el desc limit 60) x) end);
  -- (14-dic, C-F29) LA OBRA DEL DÍA, en un cargo solo si puede llevarla (fn_bandeja_obra_dia_no): si no, la IA no la recibe y no
  -- la pone (la hipoteca, un seguro, lo que se repite cada mes, lo personal…: la obra se pregunta). Y lo que c6 escribe de la obra
  -- de la visita («Obra propuesta: … (la obra con visita…).»), tampoco: sale de lo que dice el banco
  -- (14-dic, C-F30) ni la obra en la que el cargo no cabe (el tope de sensatez: fn_bandeja_obra_cabe), la del día o la de la visita
  -- (revisión: lo más estricto, como si fuera material —5100—: todavía no se sabe qué es, y la IA puede ponerlo como material en esa
  -- obra. Si es el pago a un subcontratista, sin la obra la IA la pide: Edgar la elige)
  v_od := fn_bandeja_obra_del_dia(coalesce(m.fecha_transaccion, m.fecha));
  v_t := m.propuesta->>'texto';
  if m.monto < 0 and (v_od is not null or position(' Obra propuesta: ' in coalesce(v_t, '')) > 0) then
    v_no := fn_bandeja_obra_dia_no(m.id, jsonb_build_object('c', c)) is not null;
    if v_no or (v_od is not null and fn_bandeja_obra_cabe(v_od->>'proyecto_id', m.monto, '5100') is not null) then
      v_od := null;
    end if;
    v_i := position(' Obra propuesta: ' in coalesce(v_t, ''));
    if v_i > 0 and (v_no or fn_bandeja_obra_cabe(m.propuesta->'obra'->>'proyecto_id', m.monto, '5100') is not null) then
      v_j := position(').' in substr(v_t, v_i));
      v_t := left(v_t, v_i - 1) || case when v_j > 0 then substr(v_t, v_i + v_j + 1) else '' end;
    end if;
  end if;
  v_mov := jsonb_strip_nulls(jsonb_build_object(
    'fecha', m.fecha, 'monto', m.monto, 'es', case when m.monto < 0 then 'dinero que salió' else 'dinero que entró' end,
    'descripcion', m.descripcion, 'memo', m.memo,
    'cuenta', m.cuenta, 'cuenta_nombre', (select k.nombre from cuentas k where k.codigo = m.cuenta), 'tipo_banco', m.tipo_banco,
    'contraparte', jsonb_build_object('clase', c->>'clase', 'nombre', c_ia->>'nombre'),
    'obra_del_dia', v_od - 'por',
    'prestamista', pr - 'cuenta' - 'por',
    'lo_manda_edgar', case when m.monto > 0 and v_c6 = 'aporte_edgar' then true end,
    -- (C-F64) cómo se repartió la última vez entre la empresa y Edgar
    'reparto_antes', (select case when a.a is not null then jsonb_build_object('cuenta', a.a->>'cuenta', 'pct_empresa', fn_bandeja_pct_llano((a.a->>'pct')::numeric)) end
                        from (select fn_bandeja_compartido_antes(m.id) as a) a),
    -- (de un prestamista, lo que c6 dice del depósito —«estas facturas abiertas lo explican»— no se le pasa a la IA: empujaría a cobrarlo)
    'lo_que_dice_el_banco', case when pr->>'por' = 'linea' and m.monto > 0
                                 then format('Viene de la línea de crédito de %s, que está dada de alta: es dinero prestado (una deuda de '
                                             'la empresa), no el pago de un cliente.', pr->>'prestamista')
                                 when pr->>'por' = 'linea'
                                 then format('Este dinero salió hacia la línea de crédito de %s, que está dada de alta: es un pago de la '
                                             'línea (baja lo que se debe; la parte de intereses la dice su estado de cuenta), no un gasto '
                                             'entero. Se registra con la recomendación de su tarjeta.', pr->>'prestamista')
                                 -- (6b) de un prestamista que ya tiene algo dado de alta, escrito de otra forma
                                 when coalesce((pr->>'otra_forma')::boolean, false)
                                 then format('Este dinero %s %s, un prestamista que tiene %s en la app, pero el banco escribe este '
                                             'movimiento de otra forma y no se sabe de cuál es: no se registra desde aquí hasta que lo '
                                             'revise quien lleva la app. No es %s.',
                                             case when m.monto > 0 then 'lo deposita' else 'salió hacia' end, pr->>'prestamista',
                                             pr->>'tiene', case when m.monto > 0 then 'el pago de un cliente' else 'un gasto' end)
                                 when pr is not null and m.monto > 0
                                 then format('Lo deposita %s, un prestamista: es dinero de un préstamo (una deuda de la empresa), no el pago de '
                                             'un cliente.', pr->>'prestamista')
                                 when pr is not null and v_c6 <> 'cuota_prestamo'
                                 then format('Este dinero salió hacia %s, un prestamista: es la cuota de un préstamo (una parte baja la deuda y '
                                             'otra son intereses), no un gasto. %s', pr->>'prestamista',
                                             case when (pr->>'conocido')::boolean
                                                  then 'El préstamo está dado de alta, pero el banco lo escribe distinto de como quedó apuntado.'
                                                  else 'Ese préstamo todavía no está dado de alta en la app: hay que darlo de alta (una vez, con '
                                                       'su contrato) antes de poder repartir sus cuotas.' end)
                                 else left(fn_bandeja_llano(v_t), 500) end,
    'opciones_del_banco', (select nullif(jsonb_agg(jsonb_build_object('opcion', (n - 1)::int, 'texto', fn_bandeja_opcion_texto(o, m.monto, m.id),
                                                                      'huella', fn_bandeja_opcion_huella(o)) order by n), '[]'::jsonb)
                             from jsonb_array_elements(case when jsonb_typeof(m.propuesta->'opciones') = 'array' then m.propuesta->'opciones'
                                                            else '[]'::jsonb end) with ordinality as t(o, n)
                            where o->>'llamar' = any (fn_bandeja_puertas())
                              -- (un depósito de un prestamista, o del propio Edgar: las opciones de c6 que lo cobran como el pago
                              -- de un cliente no se le ofrecen a la IA. Si lo es de verdad, lo dirá Edgar, y la base frena)
                              and not ((pr is not null or v_c6 = 'aporte_edgar') and o->>'llamar' = 'fn_banco_cobrar'))));
  return fn_bandeja_sin_datos_jsonb(jsonb_build_object(
    'bloqueado', false,
    -- (2-ene-2027, C-F64) lo que esta base sabe hacer y la función de borde mira antes de usarlo: «parte de la empresa y parte mía»
    -- (compartido), y cuántas letras caben en lo que contesta (con menos, se cortaba a media palabra)
    'config', jsonb_build_object('modelo', cfg8.modelo, 'effort', cfg.dimelo_effort, 'compartido', true,
                                 'letras', jsonb_build_object('explicacion', 600, 'falta', 600)),
    'tope', v_tope,
    'fijo', v_fijo,
    'ya_enseno', (select coalesce(jsonb_agg(x.t order by x.t), '[]'::jsonb)
                    -- (sin el nombre que sale de un correo: lo demás de lo recordado —qué es, de qué obra— sí va)
                    from (select case when bm.privado then replace(bm.texto, bm.nombre, '[correo]') else bm.texto end as t
                            from bandeja_memoria bm where bm.activa order by bm.ultima_vez desc nulls last limit 60) x),
    'movimiento', v_mov,
    'facturas_por_cobrar', v_env,
    'facturas_no_enviadas', case when m.monto > 0 then greatest(jsonb_array_length(v_fact) - jsonb_array_length(v_env), 0) else 0 end,
    'facturas_fuera_del_libro', (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                                          'num', fc.num, 'obra', p.nombre, 'cliente', p.cliente, 'fecha', fc.fecha, 'monto', fc.monto,
                                          'marcada_cobrada', coalesce(fc.pagada, false))) order by fc.fecha desc), '[]'::jsonb)
                                   from (select * from facturas_cobro z
                                          where coalesce(z.estado, 'emitida') <> 'anulada' and coalesce(z.saldo_libro, 0) = 0
                                            and coalesce(z.cobrado_libro, 0) = 0 and z.fecha > m.fecha - 200 and m.monto > 0
                                          order by z.fecha desc limit 15) fc
                                   left join proyectos p on p.id = fc.proyecto_id),
    'parecidos_ya_resueltos', (select coalesce(jsonb_agg(jsonb_build_object('fecha', x.fecha, 'monto', x.monto, 'fue', x.texto) order by x.el desc), '[]'::jsonb)
                                 from (select mb.fecha, h.monto, h.texto, h.el
                                         from bandeja_hechos h join movimientos_banco mb on mb.id = h.movimiento_id
                                        where h.deshecho_el is null and c ? 'clave' and h.memoria_clave = c->>'clave'
                                        order by h.el desc limit 6) x),
    'frase', v_frase));
end $$;
$mx_l02$;
  execute $mx_l02$
revoke execute on function public.fn_bandeja_dimelo_contexto(uuid, uuid, text) from public, anon, authenticated, service_role;
$mx_l02$;
  execute $mx_l02$
comment on function public.fn_bandeja_dimelo_contexto(uuid, uuid, text) is 'c17: lo que la función de borde le da a la IA para «Dímelo con tus palabras»: lo fijo (categorías, cuentas, obras, cuentas propias, préstamos, cuadrilla, proveedores), lo ya enseñado, el movimiento, las 40 facturas por cobrar que le sirven a ese movimiento (y cuántas quedaron fuera), las de fuera del libro, lo parecido ya resuelto y la frase; todo tapado por la máscara. Con el tope gastado, {bloqueado}. Solo desde la función de borde (fn_contador_exigir).';
$mx_l02$;

  v_paso := 'fn_bandeja_dimelo_guardar(uuid,uuid,text,boolean,jsonb,jsonb,jsonb,text,text,text,jsonb,text)';
  execute $mx_l02$
create or replace function public.fn_bandeja_dimelo_guardar(p_movimiento uuid, p_dueno uuid, p_frase text, p_grupo boolean, p_entrada jsonb,
                                                            p_salida jsonb, p_respuesta jsonb, p_modelo text, p_effort text,
                                                            p_prompt_version text, p_usage jsonb, p_error text default null)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  r        jsonb := case when jsonb_typeof(p_respuesta) = 'object' then p_respuesta else null end;
  v_frase  text := fn_bandeja_sin_datos(nullif(btrim(regexp_replace(coalesce(p_frase, ''), '\s+', ' ', 'g')), ''));
  v_cent   int;
  v_k      char;
  v_acc    text;
  v_dat    jsonb;
  v        jsonb;
  v2       jsonb;              -- (revisión del 23-dic) «personal» comprobado otra vez sin el tipo «mio»
  v_falta  text;
  v_est    text := 'sin_propuesta';
  v_id     uuid := gen_random_uuid();
  v_s      jsonb;
  v_rec    boolean := false;
  v_de_ia  boolean := false;
  v_exp    text;
  v_mia    text;               -- (C-F45) ¿la frase dice que el dinero es suyo? (fn_bandeja_frase_mia)
  vm       jsonb;              -- (C-F45) «es mío» validado para ESTE movimiento, o nulo si no vale (un cargo, un abono de tarjeta)
  v_choque text;
  v_resp   jsonb;
  v_base   boolean := false;
  v_cual   boolean := false;
  v_mon    numeric;            -- (C-F64) el monto del movimiento
  v_parte  text;               -- (C-F64) ¿la frase dice que el cargo es parte de la empresa y parte suyo? (fn_bandeja_frase_parte)
  v_lee    jsonb;              -- (C-F64) el número del reparto que se lee en la frase (fn_bandeja_frase_reparto)
  v_num    numeric;            -- (C-F64) el que manda la IA
  v_may    text;               -- (C-F64) de quién dice la frase que es la parte mayor
  v_antes  jsonb;              -- (C-F64) cómo se repartió la última vez
  v_solo_n boolean := false;   -- (C-F64) la frase no lo dice claro, pero da de quién es un número
  c_dev    constant text := '(devol|devuel|reembols|regres|refund|cancel)';
  -- (23-dic, revisión) la frase misma dice que ese dinero lo presta, lo aporta, lo pone o lo mete (sin acentos, en minúsculas)
  c_pre    constant text := '(prest|aport|capital|\mmet(i|o|imos|er|iendo|ido)\M|\mpus(e|imos)\M|\mpon(go|er|emos|iendo)\M)';
  c_suyo   constant text := '(tuy[oa]s?|personal(es|mente)?|propi[oa]s?|e[mn]presa|negocio|compan[iy]a)';
  c_lista  constant text[] := array['gasto', 'personal', 'cobro', 'anticipo', 'prestamo', 'aporte', 'traspaso', 'cuadrilla', 'contratista',
                                    'otro_ingreso', 'banco', 'compartido'];
begin
  perform fn_contador_exigir();
  if p_dueno is null or not exists (select 1 from perfiles p where p.id = p_dueno and p.rol = 'dueno' and coalesce(p.activo, true)) then
    raise exception using errcode = '42501', message = 'La Bandeja la contesta solo Edgar (el dueño).';
  end if;
  if v_frase is null then
    raise exception using errcode = '22023', message = 'Falta la frase.';
  end if;
  perform pg_advisory_xact_lock(820261121, hashtext('bandeja:' || p_movimiento::text));
  -- el gasto (los precios de c8: entrada 400, caché creado 500, caché leído 20, salida 2000 centavos por millón)
  v_cent := round((coalesce((p_usage->>'input')::numeric, 0) * 400 + coalesce((p_usage->>'cache_creacion')::numeric, 0) * 500
                   + coalesce((p_usage->>'cache_lectura')::numeric, 0) * 20 + coalesce((p_usage->>'output')::numeric, 0) * 2000) / 1000000.0)::int;
  if coalesce((p_usage->>'input')::numeric, 0) + coalesce((p_usage->>'output')::numeric, 0)
     + coalesce((p_usage->>'cache_creacion')::numeric, 0) + coalesce((p_usage->>'cache_lectura')::numeric, 0) > 0 then
    select k.relkind into v_k from pg_class k where k.oid = to_regclass('public.asistente_costo_mes');
    if v_k = 'r' then
      execute 'insert into asistente_costo_mes (mes, accion, llamadas, centavos, entrada, salida, cache_lectura) values ($1, $2, 1, $3, $4, $5, $6) '
              'on conflict (mes, accion) do update set llamadas = asistente_costo_mes.llamadas + 1, centavos = asistente_costo_mes.centavos + excluded.centavos, '
              'entrada = asistente_costo_mes.entrada + excluded.entrada, salida = asistente_costo_mes.salida + excluded.salida, '
              'cache_lectura = asistente_costo_mes.cache_lectura + excluded.cache_lectura'
        using to_char(fn_fecha_miami(now()), 'YYYY-MM'), 'contador_dimelo', v_cent, coalesce((p_usage->>'input')::bigint, 0),
              coalesce((p_usage->>'output')::bigint, 0), coalesce((p_usage->>'cache_lectura')::bigint, 0);
    else
      insert into asistente_uso (usuario_id, rol, modelo, entrada, salida, vueltas, accion, cache_lectura, cache_escritura, resultado, costo_centavos)
      values (p_dueno, 'dueno', p_modelo, coalesce((p_usage->>'input')::int, 0), coalesce((p_usage->>'output')::int, 0), 1, 'contador_dimelo',
              coalesce((p_usage->>'cache_lectura')::int, 0), coalesce((p_usage->>'cache_creacion')::int, 0), coalesce(left(p_error, 200), 'ok'), v_cent);
    end if;
  end if;
  -- la respuesta, a una acción de la lista cerrada
  if p_error is not null or r is null then
    -- (el porqué técnico queda en «uso»; a Edgar, en llano)
    -- (primero el plazo: su mensaje también dice que la llamada «se cortó», y a Edgar se le decía «dímelo más corto»)
    v_falta := case when coalesce(p_error, '') ~* '(tiempo|plazo|no contestó|tard[oó])' then 'La IA tardó demasiado en contestar. Prueba otra vez, o elige en «Más opciones».'
                    when coalesce(p_error, '') ~* 'cort' then 'La IA se quedó a medias pensándolo. Dímelo más corto, o elige tú en «Más opciones».'
                    else 'La IA no pudo contestar esta vez. Prueba otra vez, o elige en «Más opciones».' end;
  else
    v_acc := r->>'accion';
    -- (el texto libre de la IA llega a la tarjeta marcado como suyo, tapado, corto y SIN ENLACES: una orden metida en la nota de
    -- un Zelle —«entra a esta dirección y escribe tu código»— que la IA repita no sale con la voz de la app ni con un enlace)
    -- (2-ene-2027, C-F64) cabe hasta 600 letras y, si no cabe, se corta en una palabra entera: con 300 (200 en lo que falta) y
    -- left(), Edgar leía la explicación partida a media palabra
    v_exp := nullif(fn_bandeja_corta(btrim(regexp_replace(regexp_replace(fn_bandeja_sin_datos(coalesce(r->>'explicacion', '')),
                                                                         '(https?://|www\.)\S+', '[enlace]', 'gi'), '\s+', ' ', 'g')), 600), '');
    -- (2-ene-2027, C-F64) UN CARGO QUE ES PARTE DE LA EMPRESA Y PARTE DE EDGAR. Si su frase lo dice claro y la IA lo dejaba entero
    -- de uno de los dos (o no dejó nada), queda COMPARTIDO, puesto por la base: sin el porqué de la IA, que explicaba otra cosa. Lo
    -- que la IA entienda de otra clase (lo del banco, un traspaso, la cuadrilla…) no se toca. Si la frase solo dice las dos cosas
    -- («es mío, sí es de la empresa»), no se deja entero de nadie: se pregunta
    select mb.monto into v_mon from movimientos_banco mb where mb.id = p_movimiento;
    v_parte := case when v_mon < 0 then fn_bandeja_frase_parte(v_frase) end;
    v_lee := case when v_mon < 0 then fn_bandeja_frase_reparto(v_frase, v_mon) end;
    -- (la frase dice de quién es un número y la IA lo dejó entero: no se deja listo, se pregunta)
    -- (no un pago a otra empresa —«el 50% a la compañía de pisos»— ni uno a plazos)
    v_solo_n := v_parte is null and v_lee ? 'de' and v_acc in ('gasto', 'personal')
                and (v_lee->>'numero')::numeric > 0 and (v_lee->>'numero')::numeric < case when v_lee->>'de' = 'pct_empresa' then 100 else abs(v_mon) end
                and fn_bandeja_frase_llana(v_frase) !~ ' (ahora|despues|luego|al final|al terminar|que viene) '
                and (fn_bandeja_frase_llana(v_frase) !~ ' (para|pa|a) (la |una |otra )?(empresa|compania) '
                     or fn_bandeja_frase_llana(v_frase) ~ ' (a mi|para mi|yo|mio|mia|mios|mias|personal) ');
    if v_solo_n then
      v_parte := 'duda';
    end if;
    if v_parte = 'si' and (v_acc is null or not (v_acc = any (c_lista)) or v_acc in ('gasto', 'personal')) then
      v_acc := 'compartido'; v_base := true; v_exp := null;
    elsif v_parte = 'duda' and (v_acc is null or not (v_acc = any (c_lista)) or v_acc in ('gasto', 'personal')) then
      v_choque := coalesce(v_acc, 'nada');
      v_acc := null; v_exp := null;
      v_falta := case when v_solo_n then 'Escribiste un número que parece un reparto, y no me quedó claro' else 'Dices que es tuyo y también de la empresa' end
                 || '. ¿Es todo de uno, o una parte de cada uno? Si es una parte de cada uno, '
                 'escríbelo otra vez con el número: «60 % de la empresa».';
    end if;
    -- (23-dic, C-F45) «ES MÍO» EN UN DEPÓSITO. La base ensaya «personal» con tipo «mio» solo cuando hace falta: la IA no dio
    -- acción; o dijo otro ingreso y la frase habla de lo suyo, o aporte y la frase dice claro que es suyo (CHOQUE: no queda
    -- listo, se pregunta); o dijo «personal» sin decir cuál y la frase ni lo dice claro ni habla de una devolución (CUÁL). A la
    -- IA nunca se la pisa hacia un registro: solo hacia una pregunta
    -- (Revisión del 23-dic) También se ensaya si la IA dijo «personal» sin decir cuál y la frase dice claro que es suyo: la
    -- frase solo lo vuelve «mio» donde «mio» vale (dinero que entra a una cuenta de banco). En el abono de una tarjeta se queda
    -- como la IA lo dejó, la devolución de antes (quedaba sin propuesta: «mio» no vale en una tarjeta)
    v_mia := fn_bandeja_frase_mia(v_frase);
    -- (23-dic, revisión) y si la IA entendió un aporte y la frase solo DUDA de si es suyo («no es de la empresa, es de mi
    -- hermano», «es dinero mío de mi cuenta personal»), también se pregunta: antes quedaba listo el aporte, sin que nadie lo
    -- hubiera dicho. Salvo que la frase misma diga que lo presta, lo aporta, lo pone o lo mete («es dinero mío que le presto a la
    -- empresa», «es mío, lo puse para la nómina», «es dinero mío que metí para cubrir la semana»): ahí la IA entendió lo que
    -- Edgar dijo, y queda listo como antes (son las frases que el reconocedor deja en «duda» a propósito desde C-F45)
    -- (C-F64: «compartido» no vale en un depósito: se pregunta con los mismos botones)
    if v_acc is null or not (v_acc = any (c_lista)) or (v_acc = 'otro_ingreso' and v_mia is not null) or (v_acc = 'compartido' and v_mon > 0)
       or (v_acc = 'aporte' and (v_mia = 'si' or (v_mia is not null and translate(lower(v_frase), 'áéíóúüñ', 'aeiouun') !~ c_pre)))
       or (v_acc = 'personal' and coalesce(r->>'tipo', '') not in ('mio', 'devolucion')
           and (v_mia = 'si' or translate(lower(v_frase), 'áéíóúüñ', 'aeiouun') !~ c_dev)) then
      begin
        v_s := fn_contador_suplantar();
        vm := fn_bandeja_validar(p_movimiento, 'personal', '{"tipo": "mio"}'::jsonb);
        perform fn_contador_soltar(v_s);
      exception when others then
        vm := null;
      end;
      if not coalesce((vm->>'ok')::boolean, false) or vm->'datos'->>'tipo' is distinct from 'mio' then
        vm := null;
      end if;
    end if;
    if vm is not null and v_acc in ('otro_ingreso', 'aporte') then
      v_choque := v_acc;
    elsif vm is not null and v_acc = 'personal' and v_mia is distinct from 'si' then
      v_cual := true;
    end if;
    if v_choque is not null and v_parte = 'duda' then
      null;   -- (C-F64: ya está dicho arriba; se pregunta con botones)
    elsif v_choque is not null then
      -- (23-dic, revisión) «Escribiste que es tuyo» solo si la frase lo dice claro; si solo lo duda, se dice que no quedó claro
      v_falta := case when v_mia is distinct from 'si' then 'No me quedó claro si es tuyo o de la empresa: elige tú cuál es.'
                      when v_choque = 'otro_ingreso'
                        then 'Escribiste que es tuyo, y la IA lo iba a dejar como un ingreso del negocio. No lo dejo listo así: elige tú cuál es.'
                      else 'Escribiste que es tuyo, y la IA entendió que se lo dejas a la empresa (un préstamo tuyo o un aporte). No es lo mismo: elige tú cuál es.' end;
      v_acc := null; v_exp := null;
    elsif v_cual then
      v_falta := 'Entendí que es tuyo. Falta saber si es dinero tuyo que cayó en esta cuenta o la devolución de un cargo personal: elige cuál.';
      v_acc := null; v_exp := null;
    elsif v_acc is null or not (v_acc = any (c_lista)) then
      v_falta := coalesce(nullif(fn_bandeja_corta(btrim(regexp_replace(regexp_replace(fn_bandeja_sin_datos(coalesce(r->>'falta', '')),
                                                                          '(https?://|www\.)\S+', '[enlace]', 'gi'), '\s+', ' ', 'g')), 600), ''),
                          'No encontré a qué corresponde con lo que la app sabe. Dime algo más: la obra, el cliente o de qué fue.');
      -- (de_la_ia: ese «falta» lo escribió la IA, no la base: la tarjeta lo dice)
      v_de_ia := nullif(btrim(coalesce(r->>'falta', '')), '') is not null;
      v_acc := null;
      -- (23-dic, C-F45) la IA no dejó nada listo y la frase dice claro que es suyo: queda LISTA desde la base («Es tuyo, no de
      -- la empresa…»), sin porqué de la IA. No registra nada: falta su «Así es»
      if vm is not null and v_mia = 'si' then
        v_acc := 'personal'; v := vm; v_est := 'pendiente'; v_dat := vm->'datos'; v_falta := null; v_de_ia := false; v_base := true;
        v_exp := null;
      end if;
    elsif v_acc = 'compartido' then
      -- (2-ene-2027, C-F64) EL NÚMERO: el que se lee sin duda en la frase; si no, el que manda la IA, solo si está escrito en la frase
      -- (uno que nadie dijo no se usa, y su porqué tampoco). Si la frase trae un número y no se sabe de qué parte es, se pide
      -- VACÍO: con el de la vez pasada puesto, un toque registraría lo que Edgar no dijo
      -- (la IA que sí sabe decir el número, y que entendió el reparto, dijo que no hay ninguno: uno sin «$», «%» ni centavos no se usa)
      if r->>'accion' = 'compartido' and r->>'reparto_de' = 'nada' then
        v_lee := case when v_lee ? 'desnudo' then '{"hay": true, "suelto": true}'::jsonb
                      when v_lee ? 'suelto' then null else v_lee end;
      end if;
      v_num := case when coalesce(r->>'reparto_numero', '') ~ '^[0-9]{1,9}(\.[0-9]{1,6})?$' then (r->>'reparto_numero')::numeric end;
      if coalesce(r->>'reparto_de', '') not in ('pct_empresa', 'pct_mio', 'monto_empresa', 'monto_mio') then
        v_num := null;
      end if;
      v_dat := jsonb_strip_nulls(jsonb_build_object('proyecto_id', r->>'proyecto_id'));
      if v_lee ? 'de' then
        -- (si lo que dice de la empresa pasa del cargo, se manda como lo dijo, para que el porqué hable de eso)
        v_dat := v_dat || case when v_lee->>'de' = 'pct_empresa' then jsonb_build_object('pct', v_lee->>'numero')
                               when (v_lee->>'numero')::numeric < 0
                                 then jsonb_build_object('empresa', (abs(v_mon) - (v_lee->>'numero')::numeric)::text)
                               else jsonb_build_object('mio', v_lee->>'numero') end;
        -- (la IA leyó otro: su porqué hablaría de otro reparto)
        if v_num is not null
           and abs(case r->>'reparto_de' when 'pct_empresa' then v_num * abs(v_mon) / 100 when 'pct_mio' then (100 - v_num) * abs(v_mon) / 100
                                         when 'monto_empresa' then v_num else abs(v_mon) - v_num end
                   - case v_lee->>'de' when 'pct_empresa' then (v_lee->>'numero')::numeric * abs(v_mon) / 100
                                       else abs(v_mon) - (v_lee->>'numero')::numeric end) > 0.01 then
          v_exp := null;
        end if;
      elsif v_num is not null and fn_bandeja_frase_numero(v_frase, r->>'reparto_de', v_num) then
        v_dat := v_dat || case r->>'reparto_de' when 'pct_empresa' then jsonb_build_object('pct', v_num::text)
                                                when 'pct_mio' then jsonb_build_object('pct', (100 - v_num)::text)
                                                when 'monto_empresa' then jsonb_build_object('empresa', v_num::text)
                                                else jsonb_build_object('mio', v_num::text) end;
      else
        -- (la IA leyó un número que la base no encuentra en la frase: o se lo inventó, o está escrito de una forma que la base no conoce. En
        -- los dos casos la caja sale vacía)
        if v_num is not null then
          v_exp := null;
          v_dat := v_dat || '{"sin_sugerir": "ia"}'::jsonb;
        end if;
        if v_lee ? 'hay' then
          v_dat := v_dat || jsonb_build_object('sin_sugerir', case when v_lee ? 'suelto' then 'suelto' else 'numero' end);
        end if;
      end if;
      begin
        v_s := fn_contador_suplantar();
        -- la categoría que dijo la IA, si es de las que valen; si no, la de la vez pasada (la pone fn_bandeja_validar)
        if exists (select 1 from cuentas k where k.codigo = r->>'cuenta' and k.tipo in ('costo', 'gasto', 'otro_gasto')) then
          v_dat := v_dat || jsonb_build_object('cuenta', r->>'cuenta');
        elsif fn_bandeja_compartido_antes(p_movimiento) is null then
          -- (ni una ni otra: la que dice el nombre del comercio, si lleva a una)
          select case when g.g->>'accion' = 'gasto' then jsonb_build_object('cuenta', g.g->>'cuenta') else '{}'::jsonb end || v_dat into v_dat
            from (select fn_bandeja_sugerida(mb.desc_norm) as g from movimientos_banco mb where mb.id = p_movimiento) g;
        end if;
        v := fn_bandeja_validar(p_movimiento, v_acc, v_dat);
        -- «la mayor parte es de la empresa» y la vez pasada fue la mitad o menos (o al revés): ese número no es el de ahora
        v_may := case when fn_bandeja_frase_llana(v_frase) ~ ' (mayor parte|mayoria|casi todo)( (es|son|va|de|del|la|el|para|lo))* (e[mn]presa|negocio|compan[iy]a) ' then 'empresa'
                      when fn_bandeja_frase_llana(v_frase) ~ ' (mayor parte|mayoria|casi todo)( (es|son|va|de|del|la|el|para|lo|uso))* (m+i+[oa]+s?|personal) ' then 'mio' end;
        if v->'sugerido' ? 'pct' and (v_may = 'empresa' and (v->'sugerido'->>'pct')::numeric <= 50
                                      or v_may = 'mio' and (v->'sugerido'->>'pct')::numeric >= 50) then
          v := fn_bandeja_validar(p_movimiento, v_acc, v_dat || '{"sin_sugerir": "mayor"}'::jsonb);
        end if;
        perform fn_contador_soltar(v_s);
      exception when others then
        v := jsonb_build_object('ok', false, 'falta', 'No pude comprobar lo que entendió la IA. Prueba otra vez, o elige en «Más opciones».');
      end;
      if p_grupo and (coalesce((v->>'ok')::boolean, false) or v ?| array['pide', 'pide_cuenta', 'pide_obra']) then
        -- (dicho para todo un grupo: el reparto sale de cada cargo)
        v_falta := 'Lo que es parte de la empresa y parte tuyo se contesta cargo por cargo, en su tarjeta.';
      elsif coalesce((v->>'ok')::boolean, false) or v ?| array['pide', 'pide_cuenta', 'pide_obra'] then
        -- (pendiente también si solo falta el número, la categoría o la obra: se pone en la misma tarjeta)
        v_est := 'pendiente';
        v_falta := case when not (v->>'ok')::boolean then v->>'falta' end;
        v_dat := v->'datos' || case when v ? 'recuerda_hoy' then jsonb_build_object('recuerda_hoy', v->'recuerda_hoy') else '{}'::jsonb end;
        -- («Recordarlo» sale marcado según fn_bandeja_validar; o si la IA lo entendió de la frase y no hay otra cosa recordada)
        v_rec := coalesce((v->>'recordar')::boolean, false) or (coalesce(r->>'recordar', '') = 'true' and not v ? 'recuerda_hoy');
      else
        v_falta := coalesce(v->>'falta', 'No se puede registrar así.');
      end if;
    else
      v_dat := jsonb_strip_nulls(case v_acc
        when 'gasto' then jsonb_build_object('cuenta', r->>'cuenta', 'proyecto_id', r->>'proyecto_id')
        when 'cobro' then jsonb_build_object('facturas', case when jsonb_typeof(r->'facturas') = 'array' then r->'facturas' end,
                                             'comision', r->>'comision')
        when 'anticipo' then jsonb_build_object('proyecto_id', r->>'proyecto_id')
        -- (el nombre del prestamista lo escribe la IA: la tarjeta lo dice entre comillas y como suyo)
        when 'prestamo' then jsonb_build_object('prestamo_id', r->>'prestamo_id', 'prestamista', r->>'prestamista',
                                                'nombre_de', case when nullif(btrim(coalesce(r->>'prestamista', '')), '') is not null then 'ia' end)
        when 'aporte' then jsonb_build_object('tipo', r->>'tipo')
        when 'traspaso' then jsonb_build_object('cuenta', r->>'cuenta_destino')
        when 'cuadrilla' then jsonb_build_object('usuario_id', r->>'usuario_id')
        when 'contratista' then jsonb_build_object('proyecto_id', r->>'proyecto_id', 'proveedor_id', r->>'proveedor_id')
        when 'otro_ingreso' then jsonb_build_object('cuenta', r->>'cuenta')
        -- (23-dic, C-F45) cuál de las dos: la que mande la IA (un asistente ya desplegado); si no, «mio» cuando la frase lo dice
        -- claro Y «mio» vale para este movimiento (el ensayo de arriba); si no, sin tipo (la devolución, como antes)
        when 'personal' then jsonb_build_object('tipo', case when r->>'tipo' in ('mio', 'devolucion') then r->>'tipo'
                                                             when v_mia = 'si' and vm is not null then 'mio' end)
        -- (la opción, con la huella de la que se le ENSEÑÓ a la IA: si c6 la cambió mientras pensaba, no vale)
        when 'banco' then jsonb_build_object('opcion', r->>'opcion',
                            'huella', coalesce((select o->>'huella'
                                                  from jsonb_array_elements(case when jsonb_typeof(p_entrada->'movimiento'->'opciones_del_banco') = 'array'
                                                                                 then p_entrada->'movimiento'->'opciones_del_banco' else '[]'::jsonb end) o
                                                 where o->>'opcion' = r->>'opcion' limit 1), 'no estaba entre las que se le dieron'))
        else '{}'::jsonb end);
      if v_acc = 'banco' and v_dat->>'huella' = 'no estaba entre las que se le dieron' then
        -- (cuarta vuelta) la IA eligió una opción del banco que NO se le dio (las que cobran, en un depósito de un prestamista). No
        -- es que el banco haya cambiado nada («lo que el banco proponía cambió desde que lo viste» no era verdad): no hay propuesta
        v := jsonb_build_object('ok', false, 'falta', 'No encontré a qué corresponde con lo que la app sabe. Dime algo más (la obra, el '
                                                      'cliente o de qué fue), o elige en «Más opciones».');
      else
        begin
          -- (la validación lee como el dueño: en su nombre, solo dentro de esta transacción)
          v_s := fn_contador_suplantar();
          v := fn_bandeja_validar(p_movimiento, v_acc, v_dat);
          perform fn_contador_soltar(v_s);
        exception when others then
          v := jsonb_build_object('ok', false, 'falta', 'No pude comprobar lo que entendió la IA. Prueba otra vez, o elige en «Más opciones».');
        end;
        -- (revisión del 23-dic) LA RED: «personal» con tipo «mio» que no vale aquí (lo mandó la IA en el abono de una tarjeta) se
        -- comprueba otra vez SIN el tipo —la devolución de antes—, y sin el porqué de la IA, que explicaba otra cosa
        if v_acc = 'personal' and v_dat->>'tipo' = 'mio' and not coalesce((v->>'ok')::boolean, false)
           and not coalesce((v->>'pide_obra')::boolean, false) then
          begin
            v_s := fn_contador_suplantar();
            v2 := fn_bandeja_validar(p_movimiento, v_acc, v_dat - 'tipo');
            perform fn_contador_soltar(v_s);
          exception when others then
            v2 := null;
          end;
          if coalesce((v2->>'ok')::boolean, false) then
            v := v2; v_exp := null;
          end if;
        end if;
      end if;
      if coalesce((v->>'ok')::boolean, false) or coalesce((v->>'pide_obra')::boolean, false) then
        v_est := 'pendiente';
        v_dat := v->'datos';
        v_falta := case when not (v->>'ok')::boolean then v->>'falta' end;
        -- (lo que la IA cree que vale «para siempre» solo deja MARCADA la casilla: recordar lo decide Edgar al aprobar)
        v_rec := coalesce(r->>'recordar', '') = 'true';
        -- (revisión del 23-dic) el tipo «mio» lo puso la base por la frase (la IA no lo mandó): el porqué de la IA explicaba
        -- otra cosa y no se enseña debajo de «Es tuyo, no de la empresa…» (como en el choque y en lo que la base deja listo)
        if v_acc = 'personal' and v_dat->>'tipo' = 'mio' and r->>'tipo' is distinct from 'mio' then
          v_exp := null;
        end if;
      else
        v_falta := coalesce(v->>'falta', 'No se puede registrar así.');
      end if;
    end if;
  end if;
  -- (23-dic, C-F45) LAS RESPUESTAS PARA TOCAR de un punto muerto en un depósito de banco (se guardan en la fila y la tarjeta las
  -- enseña como botones, que son atajos a «Más opciones»: nada se registra sin su «Así es»). Las que mande la IA (de la lista
  -- cerrada, en su orden; solo un asistente ya desplegado, y nunca con choque); si no, «Es mío, no de la empresa» siempre, y las
  -- otras dos cuando él o la pregunta hablan de lo suyo o de la empresa
  if v_est = 'sin_propuesta' and vm is not null then
    v_resp := case
      when v_cual then jsonb_build_array(jsonb_build_object('k', 'mio/mio', 'nombre', 'Es mío, no de la empresa'),
                                         jsonb_build_object('k', 'mio/devolucion_mia', 'nombre', 'Es la devolución de algo mío'))
      when jsonb_typeof(r->'respuestas') = 'array' and jsonb_array_length(r->'respuestas') > 0 and v_choque is null then
        (select nullif(jsonb_agg(jsonb_build_object('k', z.k, 'nombre', z.nombre) order by e.n), '[]'::jsonb)
           from jsonb_array_elements_text(r->'respuestas') with ordinality as e(v, n)
           join (values ('mio', 'mio/mio', 'Es mío, no de la empresa'), ('devolucion_mia', 'mio/devolucion_mia', 'Es la devolución de algo mío'),
                        ('mio_prestado', 'prestamo/mio_prestado', 'Se lo presto a la empresa'), ('mio_aportado', 'prestamo/mio_aportado', 'Lo aporto a la empresa'),
                        ('otro_ingreso', 'ingresos/otro_ingreso', 'Es de la empresa (otro ingreso del negocio)')) as z(v, k, nombre) on z.v = e.v)
      end;
    v_resp := coalesce(v_resp, jsonb_build_array(jsonb_build_object('k', 'mio/mio', 'nombre', 'Es mío, no de la empresa'))
                               || case when v_mia is not null or v_choque is not null
                                            or translate(lower(coalesce(v_falta, '')), 'áéíóúüñ', 'aeiouun') ~ ('(^|[^a-z])' || c_suyo || '([^a-z]|$)')
                                       then jsonb_build_array(jsonb_build_object('k', 'prestamo/mio_prestado', 'nombre', 'Se lo presto a la empresa'),
                                                              jsonb_build_object('k', 'ingresos/otro_ingreso', 'nombre', 'Es de la empresa (otro ingreso del negocio)'))
                                       else '[]'::jsonb end);
  end if;
  -- (2-ene-2027, C-F64) y las de un CARGO que la frase dice suyo y de la empresa: son claves de un cargo (las de arriba son de dinero
  -- que entra: en un cargo el botón no abriría nada). La de la empresa, con la categoría que dijo la IA o la de la vez pasada
  if v_est = 'sin_propuesta' and v_parte = 'duda' and v_choque is not null then
    begin
      v_s := fn_contador_suplantar();
      v_antes := fn_bandeja_compartido_antes(p_movimiento);
      perform fn_contador_soltar(v_s);
    exception when others then
      v_antes := null;
    end;
    v_resp := jsonb_build_array(jsonb_build_object('k', 'personal/retiro', 'nombre', 'Es mío, no de la empresa'))
              || coalesce((select jsonb_build_array(jsonb_build_object('k', g.grupo || '/' || g.clave, 'nombre', format('Es de la empresa («%s»)', g.nombre)))
                             from fn_bandeja_cat() g
                            where g.lado = 'gasto' and g.accion = 'gasto' and g.cuenta in (r->>'cuenta', v_antes->>'cuenta')
                            order by g.cuenta = r->>'cuenta' desc nulls last, g.orden limit 1), '[]'::jsonb)
              || jsonb_build_array(jsonb_build_object('k', 'compartido', 'nombre', 'Parte y parte'));
  end if;
  perform set_config('mx_bandeja.escribe', 'bandeja_dimelo', true);
  update bandeja_dimelo
     set estado = 'caducada', resuelto_por = p_dueno, resuelto_el = now(), resuelto_motivo = 'Edgar lo volvió a decir'
   where movimiento_id = p_movimiento and estado = 'pendiente';
  insert into bandeja_dimelo (id, movimiento_id, frase, grupo, modelo, effort, prompt_version, entrada, salida, accion, datos, texto, porque,
                              falta, recordar, estado, centavos, uso, pedido_por)
  values (v_id, p_movimiento, v_frase, coalesce(p_grupo, false), p_modelo, p_effort, nullif(btrim(coalesce(p_prompt_version, '')), ''),
          fn_bandeja_sin_datos_jsonb(p_entrada), p_salida,
          case when v_est = 'pendiente' then v_acc end,
          case when v_est = 'pendiente' then v_dat when v_resp is not null then jsonb_build_object('respuestas', v_resp) end,
          case when v_est = 'pendiente' then v->>'texto' end, v_exp, v_falta, v_rec, v_est, coalesce(v_cent, 0),
          -- (falta_de_la_ia se guarda aquí: la tarjeta lo sigue diciendo —«La IA dice»— cuando la Bandeja se lee otra vez)
          coalesce(p_usage, '{}'::jsonb) || jsonb_strip_nulls(jsonb_build_object('error', left(p_error, 300),
                                                                                 'falta_de_la_ia', case when v_de_ia then true end,
                                                                                 'de_la_base', case when v_base then true end, 'choque', coalesce(v_choque, case when v_cual then 'personal' end))), p_dueno);
  perform set_config('mx_bandeja.escribe', '', true);
  return jsonb_strip_nulls(jsonb_build_object(
    'dimelo_id', v_id, 'movimiento_id', p_movimiento, 'estado', v_est, 'accion', case when v_est = 'pendiente' then v_acc end,
    'datos', case when v_est = 'pendiente' then v_dat end, 'texto', case when v_est = 'pendiente' then v->>'texto' end,
    'porque', v_exp, 'falta', v_falta, 'falta_de_la_ia', case when v_de_ia then true end, 'respuestas', v_resp,
    'pide_obra', case when v_est = 'pendiente' then v->'pide_obra' end,
    -- (C-F64) lo que falta por decir de un cargo compartido, lo que se ofrece para rellenarlo, y lo que hoy se recuerda de ese comercio
    'pide_cuenta', case when v_est = 'pendiente' and v_acc = 'compartido' then v->'pide_cuenta' end,
    'sugerido', case when v_est = 'pendiente' and v_acc = 'compartido' then v->'sugerido' end,
    'recuerda_hoy', case when v_est = 'pendiente' and v_acc = 'compartido' then v->'recuerda_hoy' end,
    -- (lo que el banco pide para esa opción y no es el motivo: el capital y el interés de una cuota; se mandan al aprobar)
    -- (6b) y los intereses del pago de una línea de crédito (acción «prestamo»): sin ellos esa propuesta no se podía aprobar
    'pide', case when v_est = 'pendiente' and v_acc in ('banco', 'prestamo', 'compartido')
                 then (select nullif(jsonb_agg(e), '[]'::jsonb)
                         from jsonb_array_elements_text(case when jsonb_typeof(v->'datos'->'pide') = 'array' then v->'datos'->'pide'
                                                             else '[]'::jsonb end) e
                        where e not in ('p_motivo', 'p_notas', 'p_partidas.motivo')) end,
    'pide_motivo', case when v_est = 'pendiente' and v_acc in ('aporte', 'otro_ingreso') then false end,
    'recordar', v_rec, 'centavos', coalesce(v_cent, 0), 'tope', fn_contador_tope()));
end $$;
$mx_l02$;
  execute $mx_l02$
revoke execute on function public.fn_bandeja_dimelo_guardar(uuid, uuid, text, boolean, jsonb, jsonb, jsonb, text, text, text, jsonb, text)
  from public, anon, authenticated, service_role;
$mx_l02$;
  execute $mx_l02$
comment on function public.fn_bandeja_dimelo_guardar(uuid, uuid, text, boolean, jsonb, jsonb, jsonb, text, text, text, jsonb, text) is 'c17: guarda lo que la IA contestó a un «Dímelo»: anota su gasto (acción contador_dimelo), caduca la propuesta anterior de ese movimiento y valida la respuesta contra la lista cerrada y la base; lo que vale queda «pendiente» (lo aprueba el dueño con fn_bandeja_aprobar), lo demás «sin_propuesta» con su porqué. (C-F45) En un depósito de banco: si la IA no dejó nada listo y la frase dice claro que el dinero es de Edgar, queda lista como suya desde la base; si la IA iba a dejarlo como ingreso del negocio o aporte y la frase dice que es suyo, no queda lista y se pregunta; y toda fila sin propuesta lleva sus respuestas para tocar (datos.respuestas). (Revisión del 23-dic) La frase solo vuelve «mío» una respuesta «personal» donde «mío» vale (un depósito de banco): el abono de una tarjeta sigue siendo la devolución, lo diga la frase o lo mande la IA; y el porqué de la IA no acompaña a un «mío» que puso la base. No registra nada en el libro. Solo desde la función de borde. (Cierre de la revisión del 23-dic) Si la frase solo duda de que sea suyo, la pregunta no le atribuye haberlo escrito («No me quedó claro si es tuyo o de la empresa: elige tú cuál es.»), y también se pregunta si la IA entendió un aporte (salvo que la frase misma diga que lo presta, lo aporta, lo pone o lo mete: ahí queda listo, como antes). (C-F64) En un cargo, si la frase dice que es parte de la empresa y parte suyo y la IA lo dejaba entero de uno (o no dejó nada), queda «compartido», puesto por la base; el número, solo si está en la frase, y si falta (o la categoría, o la obra) queda pendiente con lo que pide; si la frase solo dice las dos cosas, se pregunta con botones de cargo. La explicación y lo que falta, hasta 600 letras, sin cortar palabras.';
$mx_l02$;

  v_paso := 'fn_bandeja_aprobar(uuid,jsonb)';
  execute $mx_l02$
create or replace function public.fn_bandeja_aprobar(p_dimelo uuid, p_opciones jsonb default '{}'::jsonb) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_quien uuid;
  op      jsonb := case when jsonb_typeof(p_opciones) = 'object' then p_opciones else '{}'::jsonb end;
  q       bandeja_dimelo;
  d       jsonb;
  r       jsonb;
  v_mot   text;
begin
  v_quien := fn_bandeja_quien();
  select * into q from bandeja_dimelo where id = p_dimelo;
  if not found then
    raise exception using errcode = '22023', message = 'Esa propuesta no existe.';
  end if;
  if q.estado <> 'pendiente' then
    raise exception using errcode = 'MX008', message = 'Esa propuesta ya no está pendiente: vuelve a abrir la Bandeja.';
  end if;
  d := q.datos || case when nullif(btrim(coalesce(op->>'proyecto_id', '')), '') is not null
                            and q.accion in ('gasto', 'anticipo', 'contratista', 'compartido')
                       then jsonb_build_object('proyecto_id', btrim(op->>'proyecto_id')) else '{}'::jsonb end
              -- (6b) y a la propuesta del pago de una línea de crédito, sus intereses (`campos.p_interes`)
              || case when (q.accion = 'banco' or (q.accion = 'prestamo' and coalesce(q.datos->>'linea', '') = 'true'))
                           and jsonb_typeof(op->'campos') = 'object'
                      then jsonb_build_object('campos', op->'campos') else '{}'::jsonb end;
  -- (2-ene-2027, C-F64) DE UN CARGO COMPARTIDO, lo que Edgar pone en la tarjeta: el número (`campos`: «porcentaje de la empresa» o
  -- «dinero tuyo») y la categoría (`cuenta`), si faltaba. Lo que él pone manda sobre lo guardado: los montos de la propuesta se quitan
  -- y se calculan otra vez (si no, el número nuevo se contradecía con los viejos, o ganaban los viejos)
  if q.accion = 'compartido' then
    d := d - 'pide' - 'pide_cuenta' - 'pide_obra' - 'sugerido' - 'recuerda_hoy' - 'sin_sugerir';
    -- (una llave que no es de las dos llega tal cual, y fn_bandeja_validar la rechaza: pasarla por alto registraría lo de antes)
    if jsonb_typeof(op->'campos') = 'object'
       and exists (select 1 from jsonb_object_keys(op->'campos') z where z not in ('porcentaje de la empresa', 'dinero tuyo')) then
      d := d || jsonb_build_object('campos', op->'campos');
    elsif jsonb_typeof(op->'campos') = 'object' and (nullif(btrim(coalesce(op->'campos'->>'porcentaje de la empresa', '')), '') is not null
                                                  or nullif(btrim(coalesce(op->'campos'->>'dinero tuyo', '')), '') is not null) then
      d := d - 'empresa' - 'mio' - 'pct' || jsonb_build_object('campos', op->'campos');
    end if;
    if nullif(btrim(coalesce(op->>'cuenta', '')), '') is not null then
      d := d || jsonb_build_object('cuenta', btrim(op->>'cuenta'));
    end if;
  end if;
  -- (quinta vuelta) la frase que Edgar escribió ANTES de ver un freno no es su respuesta a ese freno: si la llamada trae la huella
  -- de un freno leído (`visto`), el porqué es el que él escriba, o ninguno (antes, con dinero suyo, otro ingreso o la devolución de
  -- algo suyo, una segunda llamada con solo la huella levantaba el freno del prestamista con «Edgar dijo: «…»»)
  v_mot := coalesce(nullif(btrim(coalesce(op->>'motivo', '')), ''),
                    case when not (op ? 'visto')
                              and (q.accion in ('aporte', 'otro_ingreso')
                                   or (q.accion = 'personal' and (select mb.monto from movimientos_banco mb where mb.id = q.movimiento_id) > 0))
                         then 'Edgar dijo: «' || q.frase || '»' end);
  r := fn_bandeja_hacer(q.movimiento_id, q.accion, d, jsonb_strip_nulls(jsonb_build_object(
         'fuente', 'dimelo', 'dimelo_id', q.id, 'motivo', v_mot, 'visto', op->>'visto',
         'recordar', coalesce((op->>'recordar')::boolean, false), 'solo', op->'solo')));
  -- (el banco frenó y deja seguir con un porqué: la caja sale con lo que Edgar YA le dijo a la IA, para que no lo escriba dos
  -- veces. No levanta nada sola: él lee el freno con su frase debajo y, si aun así es eso, vuelve a tocar, con la huella)
  -- (Cuarta vuelta) PERO SOLO CON EL FRENO FLOJO («podría ser una parte de una factura»: en producción sale en casi todo
  -- depósito) o cuando la respuesta lleva siempre su línea (dinero suyo, otro ingreso, la devolución de algo suyo). En los
  -- demás —el freno de esta capa por un prestamista, y los de «quedaría dos veces» de c6: su recibo ya subido, la nómina, la
  -- apertura, un proveedor con partidas— la caja sale VACÍA: la frase se escribió antes de ver el freno y no lo contesta, y
  -- rellena, un segundo «Así es» sin escribir nada la mandaba con la huella y entraba. Va solo como ejemplo
  if not coalesce((r->>'hecho')::boolean, false) and coalesce((r->>'pide_motivo')::boolean, false) and r ? 'freno'
     and not (r ? 'sugerido') and nullif(btrim(q.frase), '') is not null then
    -- (23-dic, C-F45) ni con algo por cobrar que casa justo con el depósito (`exacto`): la caja sale vacía, con la frase de ejemplo
    if not coalesce((r->>'propio')::boolean, false) and not coalesce((r->>'exacto')::boolean, false)
       and (coalesce((r->>'flojo')::boolean, false) or q.accion in ('aporte', 'otro_ingreso')
            or (q.accion = 'personal' and (select mb.monto from movimientos_banco mb where mb.id = q.movimiento_id) > 0)) then
      r := r || jsonb_build_object('sugerido', left(q.frase, 300));
    else
      r := r || jsonb_build_object('ejemplo', left(q.frase, 300));
    end if;
  end if;
  if coalesce((r->>'hecho')::boolean, false) or coalesce((r->>'cambio')::boolean, false) then
    perform set_config('mx_bandeja.escribe', 'bandeja_dimelo', true);
    update bandeja_dimelo
       set estado = case when (r->>'hecho')::boolean then 'aprobada' else 'caducada' end, resuelto_por = v_quien, resuelto_el = now(),
           hecho_id = (r->>'hecho_id')::uuid,
           resuelto_motivo = case when (r->>'hecho')::boolean then null else 'Lo que el banco proponía cambió antes de aprobarla' end
     where id = q.id;
    perform set_config('mx_bandeja.escribe', '', true);
  end if;
  return r || jsonb_build_object('dimelo_id', q.id);
end $$;
$mx_l02$;
  execute $mx_l02$
revoke execute on function public.fn_bandeja_aprobar(uuid, jsonb) from public, anon, service_role;
$mx_l02$;
  execute $mx_l02$
grant  execute on function public.fn_bandeja_aprobar(uuid, jsonb) to authenticated;
$mx_l02$;
  execute $mx_l02$
comment on function public.fn_bandeja_aprobar(uuid, jsonb) is 'c17: el «Así es» de una propuesta del «Dímelo» (solo el dueño, por la API): la registra fn_bandeja_hacer con la acción ya validada que se guardó, sin motivo (la frase no levanta frenos; solo es la línea de lo que la pide). Si la puerta frena, devuelve lo que dijo y su huella (con la frase ya escrita solo en un freno flojo; con algo por cobrar que casa justo, C-F45, la caja sale vacía). (C-F64) De un cargo compartido, p_opciones lleva lo que Edgar pone en la tarjeta: campos {porcentaje de la empresa | dinero tuyo}, cuenta y proyecto_id; manda sobre lo guardado. La IA nunca llega aquí.';
$mx_l02$;

  v_paso := 'fn_bandeja_leer(jsonb)';
  execute $mx_l02$
create or replace function public.fn_bandeja_leer(p jsonb default '{}'::jsonb) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  cfg       bandeja_config;
  u         record;
  x         jsonb;
  c         jsonb;
  rec       jsonb;
  dim       jsonb;
  ctx       jsonb;
  v_k       text;
  v_id      uuid;
  v_base    jsonb;
  v_tarj    jsonb;
  v_tk      text[] := '{}';     -- (las tarjetas se juntan en arreglos y se arman al final: pegar jsonb a jsonb en cada vuelta
  v_tv      jsonb[] := '{}';    --  copia todo lo anterior, y con mil pendientes eso solo era un segundo)
  v_lista   jsonb[] := '{}';
  v_uids    uuid[];
  v_uentre  uuid[];
  v_grupos  jsonb := '[]'::jsonb;
  v_dep     jsonb := '[]'::jsonb;
  v_lotes   jsonb := '[]'::jsonb;
  v_ctl     jsonb := '[]'::jsonb;
  v_t80     text;
  v_sin     jsonb := '{}'::jsonb;
  v_faltan  uuid[] := '{}';
  v_res     jsonb;
  v_ids     jsonb := case when jsonb_typeof(p->'ids') = 'array' then p->'ids' end;
  v_entre   jsonb := case when jsonb_typeof(p->'entre') = 'array' then p->'entre' end;
  v_parte   boolean;
  v_max     int;
  v_n       int := 0;
  v_fin     timestamptz;
  v_corta   boolean := false;
  v_dias    jsonb := '{}'::jsonb;
  v_odia    jsonb;
  v_ono     text;
  v_hctx    jsonb := '{}'::jsonb;
  v_mes     jsonb;
  v_mesp    jsonb;
  v_mesu    jsonb;
  v_cctx    jsonb;
  v_eb      jsonb;              -- (23-dic, C-F44) los avisos de los gastos cuyo cargo ya estaba registrado (lectura entera)
  v_sf      jsonb;              -- (23-dic, cierre de C-F43) la regla de los gastos sin foto: el lote de esta llamada,
  v_sfo     uuid[];             --  los cargos que esa regla mira, en el orden en que se van a recomendar,
  v_sfg     jsonb;              --  lo de los cargos del grupo que se está recomendando,
  v_sfu     jsonb;              --  y lo de las tarjetas sueltas, de 24 en 24 (de la v_sfa a la v_sfb de v_sfo)
  v_sfa     int := 0;
  v_sfb     int := 0;
  v_sfi     int;
  v_sabe    text;
  c_libre   constant text[] := array['sin_ticket', 'clasificar', 'dudosa', 'sin_propuesta'];
  c_lote    constant text[] := array['interes_tarjeta', 'cargo_banco', 'interes', 'cuota_prestamo'];
begin
  perform fn_bandeja_exigir_dueno();
  if current_user = 'service_role' then
    return null;
  end if;
  v_parte := v_ids is not null;
  v_max := case when coalesce(p->>'max', '') ~ '^[0-9]{1,5}$' then (p->>'max')::int end;
  v_fin := clock_timestamp() + make_interval(secs => least(greatest(coalesce(fn_bandeja_num(p->>'ms'), 2500), 20), 4000) / 1000.0);
  select * into cfg from bandeja_config where id = 1;
  if v_ids is not null then
    select coalesce(array_agg(distinct e::uuid), '{}') into v_uids
      from jsonb_array_elements_text(v_ids) e where e ~ '^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$';
  end if;
  if v_entre is not null then
    select coalesce(array_agg(distinct e::uuid), '{}') into v_uentre
      from jsonb_array_elements_text(v_entre) e where e ~ '^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$';
  end if;
  -- (lo que las recomendaciones comparten: las facturas por cobrar, y qué pendientes pueden ser de un prestamista. 6b: va antes
  -- de lo barato, que lo usa para saber qué es de una línea de crédito)
  ctx := jsonb_build_object('facturas', fn_bandeja_facturas());
  begin
    ctx := ctx || jsonb_build_object('prest', fn_bandeja_prestamista_quiza(coalesce(v_uids, v_uentre)));
  exception when others then
    null;   -- sin eso, cada tarjeta lo mira por su cuenta (más lento, igual de bien)
  end;
  -- (23-dic, cierre de C-F43) LA REGLA DE LOS GASTOS DE OPERACIONES SIN FOTO, UNA VEZ POR LLAMADA para toda la Bandeja: de ella se
  -- saca, grupo a grupo, lo de sus tarjetas (abajo: v_sfu), y a cada una se le pasa lo suyo. Antes cada tarjeta hacía todas las
  -- cuentas otra vez: con la Bandeja llena y unos pocos gastos sin foto, la primera llamada pasaba del tope y la lectura entera
  -- tardaba cuatro o cinco veces más
  begin
    v_sf := fn_bandeja_sin_foto_lote(null);
  exception when others then
    v_sf := null;   -- sin eso, cada tarjeta lo mira por su cuenta (más lento, igual de bien)
  end;
  -- (23-dic, C-F44) LOS GASTOS DE OPERACIONES SIN FOTO CUYO CARGO YA ESTABA REGISTRADO y que no se unen solos: sus avisos, con sus
  -- botones (fn_bandeja_en_banco). Solo en la lectura entera: una llamada de seguir (ids) no los trae y la pantalla conserva los
  -- que tenía. Los que sí se unen solos los une la rutina (fn_bandeja_solo), que la pantalla llama al abrir
  if v_ids is null then
    begin
      v_eb := fn_bandeja_en_banco('{}'::jsonb)->'avisos';
    exception when others then
      v_eb := null;   -- no se pudo mirar ahora: la siguiente lectura lo dice
    end;
  end if;
  -- 1. LO BARATO de cada pendiente: de quién es (la contraparte) y qué pensaba c6. Con ello se sabe qué GRUPO forma con otros.
  --    (Cuando la pantalla pide unas tarjetas —ids—, solo las de esas: las pide por unidades enteras, como vinieron en «faltan» o
  --    todas las de una misma contraparte; así lo que cuesta una llamada de seguir va con lo pedido y no con la Bandeja entera)
  --    (24-dic) La contraparte, UNA vez por texto distinto y no por cargo (de) —las compras de una misma tienda lo comparten, y es lo
  --    que más cuesta de este paso—: lo que dice sale del texto, del tipo, del cheque y de si es un cargo o un abono, no del monto
  with mb as materialized (
         select b.id, b.fecha, b.fecha_transaccion, b.monto, b.propuesta, b.desc_norm, b.memo, b.tipo_banco, b.cheque,
                row(b.desc_norm, b.memo, sign(b.monto), b.tipo_banco, b.cheque)::text as clave
           from movimientos_banco b
          where b.estado = 'pendiente' and (v_uids is null or b.id = any (v_uids)) and (v_uentre is null or b.id = any (v_uentre))),
       de as materialized (
         select y.clave, fn_bandeja_contraparte(y.desc_norm, y.memo, y.monto, y.tipo_banco, y.cheque) as c
           from (select b.clave, min(b.desc_norm) as desc_norm, min(b.memo) as memo, min(b.monto) as monto, min(b.tipo_banco) as tipo_banco,
                        min(b.cheque) as cheque
                   from mb b group by b.clave) y)
  select coalesce(jsonb_agg(z.x order by z.fecha, z.id), '[]'::jsonb) into v_base
    from (select mb.id, mb.fecha,
                 jsonb_build_object('id', mb.id, 'f', mb.fecha, 'monto', mb.monto, 'motivo', coalesce(mb.propuesta->>'motivo', 'sin_propuesta'),
                                    'c', de.c,
                                    -- (cuarta vuelta) el día de la compra (para la obra del día) y la huella de cada opción de c6:
                                    -- con ella los botones de «Más opciones» registran por esta capa lo que Edgar leyó
                                    'fd', coalesce(mb.fecha_transaccion, mb.fecha),
                                    -- (6b) lo que la app sabe del prestamista de ese movimiento (solo de los pocos que pueden
                                    -- serlo): con ello la tarjeta dice `sabe` y `linea`, y lo de una línea no entra en un grupo
                                    'pr', case when ctx ? 'prest' and ctx->'prest' ? mb.id::text then fn_bandeja_prestamista(mb.desc_norm) end,
                                    'ops', (select jsonb_agg(fn_bandeja_opcion_huella(t.o) order by t.n)
                                              from jsonb_array_elements(case when jsonb_typeof(mb.propuesta->'opciones') = 'array'
                                                                             then mb.propuesta->'opciones' end) with ordinality as t(o, n))) as x
            from mb
            join de on de.clave = mb.clave) z;
  -- (23-dic, cierre de C-F43) los cargos que la regla de los gastos sin foto mira (los que c6 no explica de otra forma), en el
  -- orden en que las tarjetas sueltas se van a recomendar: por fecha, o como se pidieron (ids)
  if v_sf is not null then
    select coalesce(array_agg((t.x->>'id')::uuid order by i.pos, t.n), '{}') into v_sfo
      from jsonb_array_elements(v_base) with ordinality as t(x, n)
      left join (select e.id, min(e.pos) as pos
                   from jsonb_array_elements_text(coalesce(v_ids, '[]'::jsonb)) with ordinality as e(id, pos) group by e.id) i
        on i.id = t.x->>'id'
     where (t.x->>'monto')::numeric < 0 and t.x->>'motivo' in ('ticket_en_bandeja', 'sin_ticket');
  end if;
  -- (cuarta vuelta) LA OBRA DEL DÍA de cada fecha con cargos pendientes, una vez por llamada: la tarjeta la lleva (obra_dia) para
  -- que un grupo enseñe, compra por compra, a qué obra iría cada una con «la del día de cada uno» ANTES de confirmar
  -- (14-dic, C-F29, revisión: con el id de la obra, {id, nombre}: así se sabe si la recomendación de una tarjeta ya la miró)
  -- (24-dic: «materialized», para que de verdad sea UNA vez por fecha: sin él la base miraba la obra del día cargo por cargo)
  with d as materialized (
         select distinct t.x->>'fd' as f from jsonb_array_elements(v_base) as t(x)
          where (t.x->>'monto')::numeric < 0 and t.x->'c'->>'clase' in ('comercio', 'zelle_a') and t.x->>'fd' is not null),
       o as materialized (
         select d.f, fn_bandeja_obra_del_dia(d.f::date) as ob from d)
  select coalesce(jsonb_object_agg(o.f, jsonb_build_object('id', o.ob->>'proyecto_id', 'nombre', o.ob->>'nombre')), '{}'::jsonb) into v_dias
    from o
   where o.ob->>'nombre' is not null;
  -- (14-dic, C-F30) LO QUE CADA OBRA PUEDE LLEVAR (su contrato, su presupuesto de material y lo ya gastado), una vez por llamada
  -- para todas: el tope de sensatez de cada compra que se le propondría (fn_bandeja_obra_cabe). Las de esos días y las que están en
  -- marcha (la de una visita o la firme de la IA de antes también se miran: sin ellas aquí, cada tarjeta las leería otra vez)
  ctx := ctx || jsonb_build_object('topes', fn_bandeja_obra_topes(array(select e.value->>'id' from jsonb_each(v_dias) e
                                                                        union
                                                                        select pj.id from proyectos pj where pj.estado in ('aprobado', 'ejecucion', 'pausa'))));
  -- 2. LAS RECOMENDACIONES, por UNIDADES: un grupo de cargos de una misma contraparte (o un lote de c6) se recomienda ENTERO o
  --    no se recomienda (lo que dice el grupo sale de lo que dicen todas sus tarjetas); lo demás, de uno en uno. Primero los
  --    grupos, del más grande al más chico (es lo que la pantalla enseña arriba), y después el resto por fecha; o, si la
  --    pantalla pide unos (ids), las unidades de esos, en su orden. El reloj se mira entre unidad y unidad.
  for u in
    with b as (select t.x, t.n,
                      -- (6b) LO DE UNA LÍNEA DE CRÉDITO dada de alta va SIEMPRE de uno en uno: cada pago lleva sus intereses (con
                      -- dos pagos esperando salía un grupo «una respuesta vale para todos», que no podía registrar ninguno)
                      case when t.x->'pr'->>'por' = 'linea' then 'M:' || (t.x->>'id')
                           when t.x->>'motivo' = any (c_lote) then 'L:' || (t.x->>'motivo')
                           when t.x->'c'->>'clave' is not null and t.x->'c'->>'clase' in ('comercio', 'zelle_a')
                                and (t.x->>'monto')::numeric < 0 and t.x->>'motivo' = any (c_libre) then 'G:' || (t.x->'c'->>'clave')
                           else 'M:' || (t.x->>'id') end as uk
                 from jsonb_array_elements(v_base) with ordinality as t(x, n)),
         i as (select e.id, min(e.pos) as pos from jsonb_array_elements_text(coalesce(v_ids, '[]'::jsonb)) with ordinality as e(id, pos) group by e.id),
         un as (select b.uk, count(*) as n, sum(abs((b.x->>'monto')::numeric)) as total, min(b.n) as primero,
                       jsonb_agg(b.x order by b.n) as xs, min(i.pos) as pedido
                  from b left join i on i.id = b.x->>'id'
                 group by b.uk)
    select un.uk, un.xs
      from un
     where not v_parte or un.pedido is not null
     order by case when v_parte then un.pedido end,
              (un.n >= 2) desc, case when un.n >= 2 then un.n end desc, case when un.n >= 2 then un.total end desc, un.primero
  loop
    if v_n > 0 and (clock_timestamp() > v_fin or (v_max is not null and v_n >= v_max)) then
      v_corta := true;
    end if;
    -- (14-dic, C-F29, segunda revisión) LO QUE LA OBRA DE ESE DÍA PIDE MIRAR DE UN GRUPO, una vez por grupo y no en cada tarjeta:
    -- lo ya registrado de su contraparte (hist: fn_bandeja_obra_dia_hist) y si cada uno de sus cargos se repite cada mes por el
    -- mismo monto (mes: fn_bandeja_obra_dia_mes, todos en UNA consulta; tarjeta por tarjeta se leía la cuenta entera en cada una).
    -- Con la Bandeja de un cierre, mirarlo en cada compra de una tienda llevaba la primera lectura por encima del tope. Solo si
    -- alguno de sus cargos es de un día con la cuadrilla en una sola obra: es lo único que lo usa
    -- (El «cada mes» se mira grupo por grupo mientras van los grupos de varias compras —la primera lectura recomienda entero el más
    -- grande y corta por reloj: no se mira lo que no llegará a recomendar—; en una lectura por partes —ids—, o al llegar a la primera
    -- compra suelta, el de TODAS las que quedan, de una vez: v_mesp)
    v_hctx := '{}'::jsonb;
    v_mesu := '{}'::jsonb;
    if not v_corta and u.uk like 'G:%' then
      select coalesce(jsonb_object_agg(t.y->>'id', t.y->'c'->>'clave'), '{}'::jsonb) into v_mes
        from jsonb_array_elements(u.xs) t(y)
       where (t.y->>'monto')::numeric < 0 and v_dias ? (t.y->>'fd');
      if v_mes <> '{}'::jsonb then
        if v_mesp is null and (v_parte or jsonb_array_length(u.xs) = 1) then
          select fn_bandeja_obra_dia_mes(coalesce(jsonb_object_agg(t.x->>'id', t.x->'c'->>'clave'), '{}'::jsonb)) into v_mesp
            from jsonb_array_elements(v_base) as t(x)
           where (t.x->>'monto')::numeric < 0 and t.x->'c'->>'clase' in ('comercio', 'zelle_a') and t.x->'c'->>'clave' is not null
             and v_dias ? (t.x->>'fd');
        end if;
        v_hctx := jsonb_build_object('hist', jsonb_build_object('clave', substr(u.uk, 3), 'v', fn_bandeja_obra_dia_hist(substr(u.uk, 3))));
        v_mesu := case when v_mesp ?& array(select jsonb_object_keys(v_mes)) then v_mesp else fn_bandeja_obra_dia_mes(v_mes) end;
      end if;
    end if;
    -- (23-dic, cierre de C-F43) LO DE LOS CARGOS DE ESTA UNIDAD EN LA REGLA DE LOS GASTOS SIN FOTO (solo si se va a recomendar): lo
    -- de un grupo, de una vez; lo de una tarjeta suelta, con lo de las 23 que vienen detrás (pedirlo de una en una costaba medio
    -- milisegundo por tarjeta, casi todo en preparar la consulta)
    v_sfg := null;
    if not v_corta and v_sf is not null then
      if jsonb_array_length(u.xs) > 1 then
        v_sfg := fn_bandeja_sin_foto_de(array(select (t.y->>'id')::uuid from jsonb_array_elements(u.xs) t(y)
                                               where (t.y->>'monto')::numeric < 0), v_sf);
      else
        v_sfi := array_position(v_sfo, (u.xs->0->>'id')::uuid);
        if v_sfi is not null and not (v_sfi between v_sfa and v_sfb) then
          v_sfa := v_sfi;
          v_sfb := v_sfi + 23;
          v_sfu := fn_bandeja_sin_foto_de(v_sfo[v_sfa : v_sfb], v_sf);
        end if;
      end if;
    end if;
    for x in select value from jsonb_array_elements(u.xs) loop
      c := x->'c';
      v_id := (x->>'id')::uuid;
      -- (a cada tarjeta, solo lo suyo: pasarle lo de todo su grupo era copiar cientos de veces lo mismo)
      v_cctx := v_hctx || case when v_mesu ? (x->>'id') then jsonb_build_object('mes', jsonb_build_object(x->>'id', v_mesu->(x->>'id')))
                               else '{}'::jsonb end;
      if v_corta then
        v_faltan := v_faltan || v_id;
        rec := null;
        continue when v_parte;   -- (lo pedido que no dio tiempo: la pantalla conserva lo que tenía y lo vuelve a pedir)
      else
        -- (23-dic: y lo suyo de la regla de los gastos sin foto, si ya se miró arriba; un nulo dice «ya se miró: nada». Si no se
        -- miró —no se pudo, o no es un cargo de los de v_sfo—, la tarjeta lo mira por su cuenta si le toca)
        rec := fn_bandeja_recomendar(v_id, ctx || jsonb_build_object('c', c) || v_cctx
                                           || case when v_sfg is not null then jsonb_build_object('sf', v_sfg->(x->>'id'))
                                                   when v_sf is not null and jsonb_array_length(u.xs) = 1
                                                        and array_position(v_sfo, v_id) between v_sfa and v_sfb
                                                        then jsonb_build_object('sf', v_sfu->(x->>'id'))
                                                   else '{}'::jsonb end);
        v_n := v_n + 1;
      end if;
      select jsonb_strip_nulls(jsonb_build_object('dimelo_id', q.id, 'estado', q.estado, 'frase', q.frase, 'accion', q.accion, 'datos', q.datos,
                                                  'texto', q.texto, 'porque', q.porque, 'falta', q.falta, 'recordar', q.recordar,
                                                  -- (lo que le falta lo escribió la IA, no la base: la tarjeta lo dice)
                                                  'falta_de_la_ia', case when q.uso->>'falta_de_la_ia' = 'true' then true end,
                                                  -- (6b) el pago de una línea de crédito que entendió el «Dímelo»: pide sus intereses
                                                  'pide', case when q.estado = 'pendiente' and q.accion = 'prestamo'
                                                                    and jsonb_typeof(q.datos->'pide') = 'array' then q.datos->'pide'
                                                               -- (C-F64) y el cargo compartido: su número
                                                               when q.estado = 'pendiente' and q.accion = 'compartido' then q.datos->'pide' end,
                                                  'pide_cuenta', case when q.estado = 'pendiente' and q.accion = 'compartido' then q.datos->'pide_cuenta' end,
                                                  'sugerido', case when q.estado = 'pendiente' and q.accion = 'compartido' then q.datos->'sugerido' end,
                                                  'recuerda_hoy', case when q.estado = 'pendiente' and q.accion = 'compartido' then q.datos->'recuerda_hoy' end,
                                                  'pide_obra', case when q.estado = 'pendiente' and q.falta is not null
                                                                         -- (C-F64: a lo compartido le puede faltar otra cosa)
                                                                         and (q.accion <> 'compartido' or q.datos ? 'pide_obra') then true end))
        into dim
        from bandeja_dimelo q
       where q.movimiento_id = v_id and q.estado in ('pendiente', 'sin_propuesta') and q.creado_el > now() - interval '7 days'
         and not exists (select 1 from bandeja_dimelo z where z.movimiento_id = q.movimiento_id and z.creado_el > q.creado_el)
       order by q.creado_el desc limit 1;
      if not found then
        dim := null;
      end if;
      -- lo que la tarjeta recomienda, en una clave: con ella se ve si las de un grupo dicen lo mismo
      v_k := case rec->>'accion'
               when 'gasto' then 'gasto|' || coalesce(rec->'datos'->>'cuenta', '')
               when 'personal' then 'personal|'
               when 'cuadrilla' then 'cuadrilla|' || coalesce(rec->'datos'->>'usuario_id', '')
               when 'contratista' then 'contratista|' || coalesce(rec->'datos'->>'proveedor_id', '')
               when 'traspaso' then 'traspaso|' || coalesce(rec->'datos'->>'cuenta', '')
             end;
      if rec ? 'sin_alta' then
        v_sin := v_sin || jsonb_build_object(rec->>'sin_alta', coalesce((v_sin->>(rec->>'sin_alta'))::int, 0) + 1);
      end if;
      -- (cuarta vuelta) LO QUE LA APP SABE de ese dinero, para «Más opciones»: el banco mismo nombra a un prestamista, o dice que
      -- lo manda el propio Edgar. Con ello la pantalla no pinta los botones del banco que lo cobrarían como el pago de un cliente
      v_sabe := case when (x->>'monto')::numeric > 0 and x->>'motivo' = 'aporte_edgar' then 'edgar'
                     when jsonb_typeof(x->'pr') = 'object' then 'prestamista' end;
      -- (14-dic, C-F29, revisión) LA OBRA DEL DÍA DE ESTA TARJETA: la que le pondría «la del día de cada uno» de su grupo (la de
      -- las horas de la cuadrilla ese día), si este cargo puede llevarla; si no, por qué (obra_no). Lo dice su recomendación
      -- cuando la miró (una cuenta de obra sin obra propia). En un grupo, si la recomendación no la miró (es otra cosa, no la
      -- hay, es solo un aviso, o trae otra obra), se mira aquí: Edgar puede elegir para todo el grupo una cuenta de obra, y
      -- fn_bandeja_grupo deja entonces cada cargo que no puede llevarla. Mientras la tarjeta se piensa (pensando), no se sabe
      -- todavía
      -- (14-dic, C-F29, tercera revisión) «LA RECOMENDACIÓN YA LA MIRÓ» ES SÍ O NO, NUNCA NULO: sin recomendación (un comercio que
      -- no se reconoce) o con solo un aviso (la cuota de un prestamista, la IA de antes repartida en dos cuentas, lo que se
      -- deshizo), la condición salía nula, el «no» de abajo también, y no se miraba nada: la tarjeta seguía con la obra de la
      -- cuadrilla y el grupo nunca decía falta_obra (la revisión de C-F30 le había puesto solo el tope). Ahora nulo es «no la
      -- miró»: se mira aquí, con lo que ya se leyó una vez por grupo (lo ya registrado de su contraparte, «se repite cada mes»)
      v_odia := case when (x->>'monto')::numeric < 0 and c->>'clase' in ('comercio', 'zelle_a') then v_dias->(x->>'fd') end;
      v_ono := null;
      if v_odia is not null and not v_corta then
        if rec ? 'obra_no' then
          v_ono := rec->>'obra_no';
        elsif u.uk like 'G:%'
              and not coalesce((rec->>'accion' = 'contratista'
                                or (rec->>'accion' = 'gasto'
                                    and (select k.regla_obra from cuentas k where k.codigo = rec->'datos'->>'cuenta') = 'obligatoria'))
                               and coalesce(rec->'datos'->>'proyecto_id', v_odia->>'id') = v_odia->>'id', false) then
          v_ono := fn_bandeja_obra_dia_no(v_id, jsonb_build_object('c', c)
                                                || case when ctx ? 'prest' then jsonb_build_object('prest', ctx->'prest') else '{}'::jsonb end
                                                || v_cctx);
          -- (14-dic, C-F30) y si cabe en esa obra (el tope de sensatez), como lo mirará el grupo (con la cuenta de lo que la
          -- tarjeta recomienda: el pago a un subcontratista, 5200; otra cosa, o sin recomendación, no se sabe qué es: su contrato.
          -- Si Edgar decide el grupo como material, el grupo lo mira con esa cuenta y deja el que no cabe, diciendo por qué)
          if v_ono is null then
            v_ono := fn_bandeja_obra_cabe(v_odia->>'id', (x->>'monto')::numeric,
                                          case rec->>'accion' when 'gasto' then rec->'datos'->>'cuenta' when 'contratista' then '5200' end,
                                          ctx->'topes');
          end if;
        end if;
      end if;
      v_tk := v_tk || v_id::text;
      v_tv := v_tv || jsonb_strip_nulls(jsonb_build_object(
                  'clave', c->>'clave', 'nombre', c->>'nombre', 'clase', c->>'clase', 'rec', rec - 'sin_alta', 'dimelo', dim,
                  'ops', x->'ops', 'sabe', v_sabe,
                  -- (6b) LO DE UNA LÍNEA DE CRÉDITO dada de alta se dice (`linea`: la pantalla no habla de «la cuota de un
                  -- préstamo») y no se recuerda (`no_recordar`: la pantalla no ofrece la casilla; fn_bandeja_recordar no guarda nada)
                  'linea', case when x->'pr'->>'por' = 'linea' then true end,
                  'no_recordar', case when x->'pr'->>'por' = 'linea' then true end,
                  -- (14-dic, C-F29: no, si a esa tarjeta no se le propone la obra de ese día; obra_no dice por qué)
                  'obra_dia', case when v_ono is null then v_odia->>'nombre' end,
                  'obra_no', v_ono,
                  -- (pensando: su recomendación no dio tiempo en esta llamada; viene en la siguiente)
                  'pensando', case when v_corta then true end,
                  'deshecho', case when exists (select 1 from bandeja_hechos h where h.movimiento_id = v_id and h.deshecho_el is not null)
                                   then true end));
      v_lista := v_lista || jsonb_build_object('id', v_id, 'f', x->>'f', 'monto', x->'monto', 'clave', c->>'clave', 'nombre', c->>'nombre',
                                               'clase', c->>'clase', 'motivo', x->>'motivo', 'u', u.uk, 'ev', not v_corta,
                                               'acc', rec->>'accion', 'k', v_k, 'fte', rec->>'fuente', 'pide', rec->'pide',
                                               'pm', rec->'pide_motivo', 'po', rec->'pide_obra', 'no', v_ono,
                                               'od', case when v_odia is not null and v_ono is null then true end,
                                               'av', case when rec ? 'aviso' then true end,
                                               -- (C-F64) parte de la empresa y parte suyo: se contesta en su tarjeta, no en un grupo
                                               'parte', case when rec->>'accion' = 'compartido'
                                                                  or (dim->>'accion' = 'compartido' and dim->>'estado' = 'pendiente') then true end);
    end loop;
  end loop;
  select coalesce(jsonb_object_agg(t.k, t.v), '{}'::jsonb) into v_tarj from unnest(v_tk, v_tv) as t(k, v);
  -- 3. LOS GRUPOS DE CARGOS: dos o más pendientes de la misma contraparte, de los que c6 no dice otra cosa. Su recomendación
  --    es la de SUS TARJETAS cuando coinciden (todas las que dicen algo, y al menos seis de cada diez); «pendiente» si todavía
  --    no dio tiempo a mirarlas.
  select coalesce(jsonb_agg(z.g order by z.n desc, z.total), '[]'::jsonb) into v_grupos
    from (select a.n, a.total,
                 jsonb_strip_nulls(jsonb_build_object(
                   'clave', a.clave, 'nombre', a.nombre, 'clase', a.clase, 'n', a.n, 'total', a.total, 'movimientos', a.movs,
                   'solo_ok', case when a.clase = 'comercio' then true end,
                   'pendiente', case when not a.ev then true end,
                   'mixto', case when a.ev and a.nk > 1 then true end,
                   'memoria', (select jsonb_build_object('accion', bm.accion, 'datos', bm.datos, 'texto', bm.texto, 'solo', bm.solo)
                                 from bandeja_memoria bm where bm.clave = a.clave and bm.activa),
                   -- (14-dic, C-F29, revisión) a cuántas de sus tarjetas no se les propone la obra de ese día, y por qué si es lo mismo
                   -- para todas: el texto lo dice, y a las demás «la del día de cada uno» les sigue poniendo la suya
                   'rec', case when a.ev and a.nk = 1 and a.nr * 10 >= a.n * 6
                               then fn_bandeja_grupo_rec(a.k, coalesce(a.fte, 'app'), a.npo = a.n,
                                                         case when a.nno > 0 then jsonb_strip_nulls(jsonb_build_object('n', a.nno, 'de', a.n, 'por', a.vno)) end) end,
                   -- (y si a NINGUNA se le pondría la obra de ese día porque a alguna no se le propone, el grupo no ofrece «la del día de
                   -- cada uno», tampoco con otra categoría que elija Edgar: no avanzaría. Con una sola que la lleve, la sigue ofreciendo)
                   'falta_obra', case when a.nno > 0 and a.nod = 0 then true end)) as g
            from (select y->>'clave' as clave, min(y->>'nombre') as nombre, min(y->>'clase') as clase, count(*) as n,
                         sum((y->>'monto')::numeric) as total, jsonb_agg(y->>'id' order by y->>'f', y->>'id') as movs,
                         count(distinct y->>'k') as nk, count(y->>'k') as nr, min(y->>'k') as k,
                         mode() within group (order by y->>'fte') as fte,
                         bool_and((y->>'ev')::boolean) as ev, count(*) filter (where y->>'po' = 'true') as npo,
                         count(*) filter (where y->>'no' is not null) as nno, count(*) filter (where y->>'od' = 'true') as nod,
                         case when count(distinct y->>'no') = 1 then min(y->>'no') end as vno
                    from unnest(v_lista) as y
                   -- (lo que el banco ya reconoce va en su lote; lo que se contesta en otra parte no entra en un grupo)
                   where y->>'u' like 'G:%' and y->>'parte' is null and (not (y->>'ev')::boolean or (y->>'acc' is distinct from 'banco' and y->>'av' is null))
                   group by y->>'clave'
                  having count(*) >= 2) a) z;
  -- LOS DEPÓSITOS DE UN MISMO PAGADOR (un procesador de tarjetas, un cliente por Zelle o por transferencia): juntos a la vista,
  -- pero cada uno con su respuesta
  if not v_parte then
    select coalesce(jsonb_agg(z.g order by z.n desc, z.total desc), '[]'::jsonb) into v_dep
      from (select count(*) as n, sum((y->>'monto')::numeric) as total,
                   jsonb_build_object('clave', y->>'clave', 'nombre', min(y->>'nombre'), 'clase', min(y->>'clase'), 'n', count(*),
                                      'total', sum((y->>'monto')::numeric), 'movimientos', jsonb_agg(y->>'id' order by y->>'f', y->>'id'),
                                      'uno_a_uno', true) as g
              from unnest(v_lista) as y
             where y->>'clave' is not null and y->>'clase' in ('zelle_de', 'deposito', 'procesador') and (y->>'monto')::numeric > 0
             group by y->>'clave'
            having count(*) >= 2) z;
  end if;
  -- LOS LOTES de c6: lo que c6 ya reconoce igual en varios (intereses, cargos del banco, cuotas): aceptar todos de una vez.
  select coalesce(jsonb_agg(z.g order by z.n desc), '[]'::jsonb) into v_lotes
    from (select count(*) as n,
                 jsonb_build_object('clave', 'M:' || (y->>'motivo'), 'clase', 'lote', 'n', count(*), 'total', sum((y->>'monto')::numeric),
                                    'movimientos', jsonb_agg(y->>'id' order by y->>'f', y->>'id'),
                                    'nombre', case y->>'motivo' when 'interes_tarjeta' then 'Intereses de la tarjeta'
                                                                when 'cargo_banco' then 'Cargos del banco'
                                                                when 'interes' then 'Intereses que paga el banco'
                                                                else 'Cuotas de préstamos' end,
                                    'rec', jsonb_build_object('accion', 'banco', 'fuente', 'banco',
                                                              'texto', 'El banco ya los reconoce: se registra cada uno como dice su tarjeta.')) as g
            from unnest(v_lista) as y
           where y->>'u' like 'L:%' and (y->>'ev')::boolean and y->>'acc' = 'banco' and y->>'pide' is null and y->>'pm' is null
           group by y->>'motivo'
          having count(*) >= 2) z;
  -- LO DEL CONTROL que Edgar tiene que saber, en llano (lo demás lo ve quien pega, en v_bandeja_control)
  -- (23-dic, revisión) LA TAREA QUE REGISTRA SOLA NO PUDO REGISTRAR ALGÚN CARGO (cada uno va aparte: los demás entraron): cuáles
  -- son (día, monto, cómo lo escribe el banco), de los que SIGUEN esperando, y que esperan su respuesta en su tarjeta
  select case when count(*) > 0
              then format('La tarea que registra sola no pudo registrar %s: %s%s. %s tu respuesta en su tarjeta.',
                          case when count(*) = 1 then 'un cargo' else count(*) || ' cargos' end,
                          string_agg(format('el del %s por %s («%s»)', fn_bandeja_dia(q.fecha), fn_bandeja_usd(abs(q.monto)),
                                            btrim(left(coalesce(q.descripcion, ''), 40))), '; ' order by q.n) filter (where q.n <= 3),
                          case when count(*) > 3 then format('; y %s más', count(*) - 3) else '' end,
                          case when count(*) = 1 then 'Espera' else 'Esperan' end) end
    into v_t80
    from (select mb.fecha, mb.monto, mb.descripcion, row_number() over (order by mb.fecha, abs(mb.monto), mb.id) as n
            from bandeja_config g
            cross join lateral jsonb_array_elements(case when jsonb_typeof(g.solo_ultimo->'fallidas') = 'array'
                                                         then g.solo_ultimo->'fallidas' else '[]'::jsonb end) y(e)
            join movimientos_banco mb on mb.id::text = y.e->>'movimiento_id' and mb.estado = 'pendiente'
           where g.id = 1 and not (y.e ? 'recibo')) q;
  -- (24-dic, C-F47) las filas del control que cuestan (las de las sumas, que aquí no se enseñan, y la 28, la 64 y la 69, que se piden
  -- abajo) no se calculan: `leer`
  perform set_config('mx_bandeja.control', 'leer', true);
  select coalesce(jsonb_agg(jsonb_build_object('orden', k.orden, 'nivel', k.nivel, 'texto', k.texto) order by k.orden), '[]'::jsonb) into v_ctl
    from (select t.orden, t.nivel,
                 case t.orden
                   when 20 then 'Algo entró solo que no debía entrar solo. Míralo abajo, en «Registrado solo», y deshazlo.'
                   -- (23-dic, revisión) el cuadre 25 también frena el cierre, y aquí no se decía (salía la frase de «no cuadra»)
                   when 25 then 'Un gasto de Operaciones está dos veces en el libro. Hay que deshacer uno de sus dos registros: si no lo '
                                'encuentras abajo, en lo que se registró, avisa a quien te lleva la app.'
                   when 26 then 'Un gasto unido a un cargo ya no dice lo mismo que su registro. Míralo abajo y sepáralo o corrígelo.'
                   when 50 then 'Hay una regla «que entre solo» que no debería estar. Apágala abajo, en «Lo que recuerdo».'
                   when 60 then format('%s cosa(s) que registraste aquí se cambiaron después por otro lado: vuelve a mirarlas en Banco → Movimientos.', t.filas)
                   when 70 then 'Registraste dinero de un préstamo que todavía no está dado de alta en la app. Darlo de alta no se hace desde '
                                'aquí: pídeselo a quien te lleva la app (una vez, con su contrato). Mientras tanto no se pierde nada: sus '
                                'cuotas se te preguntan una a una, y no se pueden repartir entre lo que baja la deuda y los intereses.'
                   -- (23-dic, revisión) ya no promete que «entra igual al abrir la Bandeja»: si el fallo es de un cargo, tampoco
                   -- entra desde la pantalla. Se dice cuál no entró y que espera su respuesta; y si la corrida entera falló, que
                   -- lo que no entró sigue en la Bandeja
                   when 80 then concat_ws(' ',
                     case when cfg.solo_ultimo ? 'error'
                          then 'La tarea que registra sola tuvo un fallo la última vez. Lo que no entró solo sigue en la Bandeja, '
                               'esperando tu respuesta en su tarjeta.' end,
                     v_t80,
                     case when not (cfg.solo_ultimo ? 'error') and v_t80 is null
                          then 'La tarea que registra sola no pudo unir un gasto de Operaciones a su cargo ya registrado: el gasto sigue '
                               'esperando.' end)
                   else 'El control de la Bandeja no cuadra: no registres nada más desde aquí hasta que se revise.' end as texto
            from fn_bandeja_control() t
           where not t.ok and t.orden in (10, 20, 25, 26, 30, 40, 50, 60, 70, 80)) k;
  perform set_config('mx_bandeja.control', '', true);
  -- (24-dic, C-F47) LO QUE PUEDE ESTAR ANOTADO DOS VECES EN OPERACIONES (fn_bandeja_repetidos), con su tienda, sus montos y qué hacer: la
  -- factura que está en el libro entera y por partes (28, en rojo: frena el cierre del mes y no se veía hasta cerrarlo), el lado que espera
  -- (69) y el recibo que espera por otro que ya no es (64). El 28 y el 69 preguntan, y traen `botones` («Son 3 gastos distintos»: fn_bandeja_unir,
  -- «distintas»). Hasta tres casos de cada uno. EL 69 QUE YA SE DICE EN LA PANTALLA NO SALE DOS VECES:
  -- el aviso de una suma ya registrada a mano y la tarjeta que propone esas partes dicen «esa factura está anotada además entera…» (la
  -- tarjeta, si hay una sola manera de sumarlo; y si el banco pregunta otra cosa de ese cargo, no lo dicen, y sale aquí)
  begin
    select coalesce(jsonb_agg(x.o order by (x.o->>'orden')::int), '[]'::jsonb) into v_ctl
      from (select e.o from jsonb_array_elements(v_ctl) e(o)
            union all
            select case when z.botones is not null then jsonb_build_object('botones', z.botones) else '{}'::jsonb end
                   || jsonb_build_object('orden', z.orden, 'nivel', case z.orden when 28 then 'cuadre' else 'aviso' end, 'texto',
                     case z.orden
                       when 28 then format('%s en el libro: %s. Si es una sola compra, anula en Operaciones el lado que sobra. Si son gastos distintos, dilo aquí:',
                                           case when z.n = 1 then 'Puede que una factura esté dos veces' else 'Puede que ' || z.n || ' facturas estén dos veces' end, z.cuales)
                       when 69 then format('%s en Operaciones: %s. Si es una sola compra, anula en Operaciones lo que sigue esperando. Si son gastos distintos, dilo aquí:',
                                           case when z.n = 1 then 'Puede que una factura esté anotada dos veces' else 'Puede que ' || z.n || ' facturas estén anotadas dos veces' end, z.cuales)
                       else case when z.n = 1
                                 then format('Un recibo no ha entrado al libro: %s. Espera porque era igual que otro, y ese otro ya no es igual. Toca '
                                             '«Casar otra vez», arriba. Si sigue aquí y es la misma compra, anúlalo en Operaciones; si es otra, ábrelo en '
                                             'Operaciones con ✎, escribe en su descripción que es otra compra y guárdalo: entra solo.', z.cuales)
                                 else format('%s recibos no han entrado al libro: %s. Esperan porque eran iguales que otros, y esos otros ya no lo son. '
                                             'Toca «Casar otra vez», arriba. Si siguen aquí, los que sean la misma compra anúlalos en Operaciones; los que '
                                             'sean otra, ábrelos en Operaciones con ✎, escribe en su descripción que es otra compra y guárdalos: entran '
                                             'solos.', z.n, z.cuales) end end)
              from (select q.orden, count(*) as n, string_agg(q.llano, '; ' order by q.n) filter (where q.n <= 3)
                                                   || case when count(*) > 3 then format('; y %s más', count(*) - 3) else '' end as cuales,
                           -- (con más de una factura, cada botón dice la suya)
                           jsonb_agg(case when q.de = 1 then q.boton else q.boton || jsonb_build_object('boton', format('%s: s%s', q.boton->>'num', substr(q.boton->>'boton', 2))) end
                                     order by q.n) filter (where q.n <= 3 and q.boton is not null) as botones
                      from (select r.orden, r.llano, r.boton, row_number() over (partition by r.orden order by r.recibo) as n, count(*) over (partition by r.orden) as de
                              from fn_bandeja_repetidos(v_sf->'facturas') r
                             where r.partes is null
                                or not exists (select 1 from jsonb_each(coalesce(v_sf->'sumas', '{}'::jsonb)) s
                                                 join movimientos_banco mb on mb.id = s.key::uuid
                                                where jsonb_array_length(s.value->'de') = 1 and (s.value->'clase'->0->>'entero')::bigint = r.recibo
                                                  and mb.propuesta->>'motivo' in ('ticket_en_bandeja', 'sin_ticket', 'otro_total'))
                                   -- (la regla de la suma, solo si hay un cargo ya registrado de ese monto)
                                   and not case when exists (select 1 from movimientos_banco mb
                                                              where mb.estado = 'casado' and mb.casado_clase = 'clasificado'
                                                                and mb.monto = (select -sum(round(p.total, 2)) from recibos p where p.id = any (r.partes)))
                                                then exists (select 1 from fn_bandeja_suma(null, r.partes[1], true) s
                                                              where s.entero = r.recibo
                                                                and not exists (select 1 from movimientos_banco mb,
                                                                                        jsonb_array_elements(case when jsonb_typeof(mb.propuesta->'opciones') = 'array'
                                                                                                                  then mb.propuesta->'opciones' else '[]'::jsonb end) o
                                                                                 where mb.id = s.movimiento and mb.propuesta->>'motivo' = 'llego_su_ticket'
                                                                                   and o->>'llamar' = 'fn_banco_casar_con'))
                                                else false end) q
                     group by q.orden) z) x;
  exception when others then
    null;   -- no se pudo mirar ahora: la siguiente lectura lo dice (y el cierre del mes, siempre)
  end;
  select v_ctl || coalesce(jsonb_agg(jsonb_build_object('orden', 75, 'nivel', 'aviso', 'texto', format(
           '%s de un préstamo de %s que todavía no está dado de alta en la app. Darlo de alta no se hace desde aquí: pídeselo a quien te '
           'lleva la app (una vez, con su contrato). Desde entonces sus cuotas se reparten solas entre lo que baja la deuda y los '
           'intereses; mientras tanto %s.',
           case when e.value::int = 1 then '1 cargo parece la cuota' else e.value || ' cargos parecen cuotas' end, e.key,
           case when e.value::int = 1 then 'espera en la Bandeja, y no es un gasto entero' else 'esperan en la Bandeja, y no son un gasto entero' end))
           order by e.key),
           '[]'::jsonb)
    into v_ctl
    from jsonb_each_text(v_sin) e;
  v_res := jsonb_build_object(
    'version', fn_bandeja_version(),
    -- (23-dic, revisión) solo_sin_foto: la casilla de «que el cargo que cuadra exacto con un gasto de Operaciones sin foto entre
    -- solo» (fn_bandeja_config la cambia; hasta hoy la pantalla no podía saber cómo estaba)
    'config', jsonb_build_object('solo', cfg.solo, 'solo_tope', cfg.solo_tope, 'dimelo', cfg.dimelo,
                                 'solo_sin_foto', coalesce(cfg.solo_sin_foto, false),
                                 -- (2-ene-2027, C-F64) esta base sabe registrar un cargo que es parte de la empresa y parte de Edgar
                                 'compartido', true,
                                 'c10', to_regprocedure('public.fn_jornal_pago(jsonb)') is not null, 'solo_ultimo', cfg.solo_ultimo),
    'tarjetas', v_tarj,
    'grupos', v_lotes || v_grupos || v_dep,
    -- (parte: la pantalla pidió unas tarjetas —ids—; lo demás lo conserva. faltan: las que no dio tiempo a recomendar, en su
    -- orden: se piden otra vez con {ids: faltan}. parcial: quedó alguna)
    'parte', v_parte,
    'faltan', to_jsonb(v_faltan),
    'parcial', cardinality(v_faltan) > 0,
    -- LO YA REGISTRADO CUYO RECIBO LLEGÓ DESPUÉS y no se cambió solo: el gasto está dos veces hasta que Edgar diga
    'recibos', (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                         'movimiento_id', mb.id, 'fecha', mb.fecha, 'monto', mb.monto, 'descripcion', mb.descripcion,
                         'registrado', (select h.texto from bandeja_hechos h
                                         where h.movimiento_id = mb.id and h.deshecho_el is null order by h.el desc limit 1),
                         -- (24-dic, revisión) el de otro total que es LA FOTO DE UNO DE LOS GASTOS con que se registró (C-F47: el cargo de
                         -- varios): corregirle el total cambiaría el cargo entero por él, y las otras obras perderían su costo
                         -- (2-ene-2027, C-F64) y de un cargo COMPARTIDO, lo que haría «Es su recibo»: el recibo entra entero como de la
                         -- empresa y la parte de Edgar se pierde. Se dice antes de tocar
                         'otro', (select nullif(concat_ws(' ',
                                           -- (solo si ese botón está: con un recibo de otro total no lo hay)
                                           (select format('Ojo: este cargo lo registraste parte de la empresa y parte tuyo (%s tuyos). Si tocas «Es su recibo: '
                                                          'cámbialo», queda entero como de la empresa y se quita tu parte. Si quieres que siga repartido, no lo '
                                                          'cambies: avisa a quien te lleva la app.', fn_bandeja_usd(y.s))
                                              from fn_bandeja_parte_suya(mb.asiento_id) y(s)
                                             where y.s is not null
                                               and exists (select 1 from jsonb_array_elements(case when jsonb_typeof(mb.propuesta->'opciones') = 'array'
                                                                                                   then mb.propuesta->'opciones' else '[]'::jsonb end) o
                                                            where o->>'llamar' = 'fn_banco_casar_con')),
                                           string_agg(format('El recibo de %s que llegó parece la foto del gasto %s, uno de los que registraste con este cargo: '
                                                             'si es el mismo, ese dinero está dos veces. Anula el recibo nuevo y ponle esa foto al gasto, en '
                                                             'Operaciones. No le cambies el total.', fn_bandeja_usd(fn_bandeja_num(z.total)), z.parte), ' ')
                                             filter (where z.parte is not null),
                                           -- (C-F64) EL DE OTRO TOTAL, EN UN CARGO PARTIDO: lo natural es que Edgar suba el recibo de lo de la empresa. Ese gasto ya
                                           -- está en el libro; y corregirle el total llevaría el cargo entero a la empresa
                                           case when fn_bandeja_parte_suya(mb.asiento_id) is not null
                                                then string_agg(case when fn_bandeja_num(z.total) = abs(mb.monto) - fn_bandeja_parte_suya(mb.asiento_id)
                                                                     then format('El recibo de %s que llegó parece el de la parte de la empresa de este cargo, que '
                                                                                 'registraste parte de la empresa y parte tuyo (%s tuyos): si lo es, ese gasto está dos veces. '
                                                                                 'Anula ese recibo en Operaciones y deja el reparto como está.',
                                                                                 fn_bandeja_usd(fn_bandeja_num(z.total)), fn_bandeja_usd(fn_bandeja_parte_suya(mb.asiento_id)))
                                                                     else format('Llegó un recibo de ese comercio por %s, y este cargo lo registraste parte de la empresa y parte '
                                                                                 'tuyo (%s tuyos). Si es de esta misma compra, ese gasto está dos veces: anula ese recibo en '
                                                                                 'Operaciones y deja el reparto como está. No le cambies el total: el cargo podría quedar entero '
                                                                                 'como de la empresa.', fn_bandeja_usd(fn_bandeja_num(z.total)), fn_bandeja_usd(fn_bandeja_parte_suya(mb.asiento_id))) end, ' ')
                                                       filter (where z.parte is null)
                                                when bool_or(z.parte is null)
                                                then 'Hay un recibo de ese comercio con otro total: ¿se leyó sin el impuesto? Corrige su total en la app y '
                                                     'aquí saldrá para cambiarlo.' end), '')
                                    from (select t.t->>'otro_total' as total,
                                                 (select 'del ' || fn_bandeja_dia((s.s->'documento'->>'fecha')::date) || coalesce(' en ' || p.nombre, '')
                                                    from asientos a
                                                    cross join lateral jsonb_array_elements(case when jsonb_typeof(a.procedencia->'recibos_sin_foto') = 'array'
                                                                                                 then a.procedencia->'recibos_sin_foto' else '[]'::jsonb end) s(s)
                                                    left join proyectos p on p.id = s.s->'documento'->>'proyecto_id'
                                                   where a.id = mb.asiento_id and fn_bandeja_num(s.s->>'monto') = fn_bandeja_num(t.t->>'otro_total')
                                                   order by s.s->>'recibo' limit 1) as parte
                                            from jsonb_array_elements(case when jsonb_typeof(mb.propuesta->'tickets') = 'array'
                                                                           then mb.propuesta->'tickets' else '[]'::jsonb end) t(t)
                                           where t.t ? 'otro_total') z),
                         'opciones', (select coalesce(jsonb_agg(jsonb_build_object(
                                               'opcion', (t.n - 1)::int, 'huella', fn_bandeja_opcion_huella(t.o),
                                               'es', case when t.o->>'llamar' = 'fn_banco_casar_con' then 'recibo' else 'otra' end,
                                               'texto', fn_bandeja_opcion_texto(t.o, mb.monto, mb.id)) order by t.n), '[]'::jsonb)
                                        from jsonb_array_elements(case when jsonb_typeof(mb.propuesta->'opciones') = 'array'
                                                                       then mb.propuesta->'opciones' else '[]'::jsonb end) with ordinality as t(o, n)
                                       where t.o->>'llamar' in ('fn_banco_casar_con', 'fn_banco_duplicado'))))
                         order by mb.fecha, mb.id), '[]'::jsonb)
                  from movimientos_banco mb
                 where mb.estado = 'casado' and mb.propuesta->>'motivo' = 'llego_su_ticket'),
    -- (23-dic, C-F44) y LOS GASTOS DE OPERACIONES QUE LA RUTINA UNIÓ A SU CARGO YA REGISTRADO: no son un registro (no hay fila en
    -- bandeja_hechos ni hecho_id: el libro no se movió); salen de la tabla del enlace, mientras la unión valga (sin soltar, con
    -- el asiento del cargo vivo y el cargo casado con él). Cada uno lleva `union` {recibo, movimiento_id, fila, origen,
    -- tiene_foto}: su botón es «Separar» (fn_bandeja_unir), no «Deshacer»
    'solos', (select coalesce(jsonb_agg(s.o order by s.el desc), '[]'::jsonb)
                from (select h.el,
                             jsonb_build_object('hecho_id', h.id, 'movimiento_id', h.movimiento_id, 'fecha', mb.fecha,
                                                'monto', h.monto, 'descripcion', mb.descripcion, 'texto', h.texto, 'el', h.el,
                                                'asiento', a.numero, 'corrio', h.corrio, 'clave', h.memoria_clave,
                                                'nombre', substring(h.memoria_clave from '^[A-Z]+[<>]?:(.*)$')) as o
                        from bandeja_hechos h
                        join movimientos_banco mb on mb.id = h.movimiento_id
                        left join asientos a on a.id = h.asiento_id
                       where h.solo and h.deshecho_el is null
                         -- (23-dic, revisión) SOLO LO QUE SIGUE REGISTRADO ASÍ (como «recientes»): lo que se deshizo en Banco ya
                         -- no está registrado y no se enseña como si lo estuviera (su cargo espera otra vez en su tarjeta)
                         -- de los últimos 14 días; Y LO QUE TIENE EN ROJO EL CUADRE 20, por viejo que sea: se deshace aquí
                         and ((mb.estado <> 'pendiente' and mb.asiento_id is not distinct from h.asiento_id
                               and h.el > now() - interval '14 days')
                              or h.id in (select w.hecho_id from fn_bandeja_solo_de_mas() w))
                      union all
                      select w.el, w.o from fn_bandeja_uniones(array['solo']) w) s),
    -- (con su clave: al deshacer se sabe si lo de esa contraparte «entra solo», para apagarlo o preguntarlo)
    -- (23-dic, C-F44) y lo que Edgar contestó de un gasto y su cargo ya registrado: «Sí, es este» (la unión con su toque:
    -- «Separar») y «Son dos compras» (el «no» vivo de ese par: «Quitar»), con su `union`, sin hecho_id
    'recientes', (select coalesce(jsonb_agg(s.o order by s.el desc), '[]'::jsonb)
                    from (select z.el,
                                 jsonb_strip_nulls(jsonb_build_object(
                                   'hecho_id', z.id, 'movimiento_id', z.movimiento_id, 'fecha', z.fecha, 'monto', z.monto,
                                   'descripcion', z.descripcion, 'texto', z.texto, 'el', z.el, 'fuente', z.fuente, 'tanda', z.tanda,
                                   'clave', z.memoria_clave)) as o
                            from (select h.id, h.movimiento_id, mb.fecha, h.monto, mb.descripcion, h.texto, h.el, h.fuente, h.tanda, h.memoria_clave
                                    from bandeja_hechos h
                                    join movimientos_banco mb on mb.id = h.movimiento_id
                                   where not h.solo and h.deshecho_el is null and h.el > now() - interval '14 days'
                                     and mb.estado <> 'pendiente' and mb.asiento_id is not distinct from h.asiento_id
                                   order by h.el desc limit 300) z
                          union all
                          select w.el, w.o from fn_bandeja_uniones(array['toque', 'no']) w) s),
    -- LAS DECISIONES POR GRUPO (su tanda), para deshacerlas enteras con un solo porqué
    'tandas', (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object('tanda', t.tanda, 'n', t.n, 'monto', t.monto, 'el', t.el,
                                                            'nombre', t.nombre, 'texto', t.que, 'clave', t.clave)) order by t.el desc), '[]'::jsonb)
                 from (select h.tanda, count(*) as n, sum(h.monto) as monto, max(h.el) as el,
                              case when min(h.accion) = 'banco'
                                     then case when bool_and(h.datos->>'llamar' = 'fn_prestamo_cuota') then 'Cuotas de préstamos'
                                               else 'Lo que el banco ya reconocía' end
                                   when count(distinct h.memoria_clave) = 1 then min(substring(h.memoria_clave from '^[A-Z]+[<>]?:(.*)$'))
                                   else 'Varios' end as nombre,
                              case when count(distinct h.memoria_clave) = 1 and min(h.accion) <> 'banco' then min(h.memoria_clave) end as clave,
                              case min(h.accion)
                                when 'personal' then 'tuyos (personales)'
                                when 'gasto' then case when count(distinct h.datos->>'cuenta') = 1 then '«' || fn_bandeja_cuenta_llana(min(h.datos->>'cuenta')) || '»'
                                                       else 'gastos' end
                                when 'cuadrilla' then 'pagos a la cuadrilla'
                                when 'contratista' then 'pagos a un subcontratista'
                                when 'traspaso' then 'dinero entre tus cuentas'
                                else 'como decía cada tarjeta' end as que
                         from bandeja_hechos h
                         join movimientos_banco mb on mb.id = h.movimiento_id
                        where h.tanda is not null and h.deshecho_el is null and h.el > now() - interval '14 days'
                          and mb.estado <> 'pendiente' and mb.asiento_id is not distinct from h.asiento_id
                        group by h.tanda
                       having count(*) >= 2) t),
    -- (obra: lo recordado va a una obra —nunca entra solo: la pantalla no ofrece la casilla—)
    'memoria', (select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                                            'clave', bm.clave, 'nombre', bm.nombre, 'clase', bm.clase, 'accion', bm.accion,
                                            'texto', bm.texto, 'solo', bm.solo, 'veces', bm.veces,
                                            'obra', case when bm.datos ? 'obra' or bm.accion = 'contratista'
                                                              or (bm.accion in ('gasto', 'compartido') and (select k.regla_obra from cuentas k
                                                                                            where k.codigo = bm.datos->>'cuenta') = 'obligatoria')
                                                         then true end)) order by bm.nombre), '[]'::jsonb)
                  from bandeja_memoria bm where bm.activa),
    -- LAS TARIFAS de los procesadores que Edgar confirmó con un cobro, o que la app apuntó de uno (se pueden olvidar)
    'tarifas', (select coalesce(jsonb_agg(y - 'conf' order by y->>'proc', (y->>'pct')::numeric), '[]'::jsonb)
                  from jsonb_array_elements(cfg.tarifas) y
                 where coalesce((y->>'veces')::int, 0) > 0 or y->>'origen' = 'aprendida'),
    -- lo de la IA (c8) que quedó abierto en movimientos que esta capa ya registró: la pantalla lo cierra por la función de borde
    'ia_abiertas', (select coalesce(jsonb_agg(q.id order by q.creado_el), '[]'::jsonb)
                      from contador_propuestas q
                     where q.estado = 'pendiente'
                       and exists (select 1 from bandeja_hechos h join movimientos_banco mb on mb.id = h.movimiento_id
                                    where h.movimiento_id = q.movimiento_id and h.deshecho_el is null and mb.estado <> 'pendiente')),
    -- y lo que la IA tenía APROBADO con un asiento que la Bandeja deshizo: ya no tiene asiento vivo; la pantalla lo cierra igual
    'ia_caducar', (select coalesce(jsonb_agg(q.id order by q.creado_el), '[]'::jsonb)
                     from contador_propuestas q
                    where q.estado in ('aprobada', 'editada') and q.asiento_id is not null
                      and exists (select 1 from bandeja_hechos h
                                   where h.movimiento_id = q.movimiento_id and h.asiento_id = q.asiento_id and h.deshecho_el is not null)
                      and exists (select 1 from asientos r where r.reversa_a = q.asiento_id and r.camino in ('reverso', 'reverso_automatico'))),
    'control', v_ctl);
  if not v_parte then
    -- (lo fijo, que la pantalla conserva entre una llamada y otra)
    v_res := v_res || jsonb_build_object(
      -- (23-dic, C-F44) los avisos de los gastos de Operaciones cuyo cargo ya estaba registrado y no se unen solos
      'en_banco', jsonb_build_object('avisos', coalesce(v_eb, '[]'::jsonb)),
      'categorias', fn_bandeja_categorias(),
      'cuentas_propias', fn_bandeja_cuentas_propias(),
      'prestamos', (select coalesce(jsonb_agg(jsonb_build_object('id', pr.id, 'prestamista', pr.prestamista) order by pr.creado_el), '[]'::jsonb)
                      from prestamos pr),
      'cuadrilla', case when to_regprocedure('public.fn_jornal_pago(jsonb)') is null then '[]'::jsonb
                        else (select coalesce(jsonb_agg(jsonb_build_object('usuario_id', pf.id, 'nombre', pf.nombre) order by pf.nombre), '[]'::jsonb)
                                from perfiles pf where pf.rol <> 'dueno' and coalesce(pf.activo, true)) end,
      -- (a quién se le paga un subcontrato: con él, el pago sale con su nombre en el 1099)
      'proveedores', (select coalesce(jsonb_agg(jsonb_build_object('proveedor_id', pv.id, 'nombre', pv.nombre) order by lower(pv.nombre)), '[]'::jsonb)
                        from proveedores pv where pv.activo));
  end if;
  return v_res;
end $$;
$mx_l02$;
  execute $mx_l02$
revoke execute on function public.fn_bandeja_leer(jsonb) from public, anon, service_role;
$mx_l02$;
  execute $mx_l02$
grant  execute on function public.fn_bandeja_leer(jsonb) to authenticated;
$mx_l02$;
  execute $mx_l02$
comment on function public.fn_bandeja_leer(jsonb) is 'c17: lo que la Bandeja nueva lee: la tarjeta de cada movimiento pendiente (contraparte, recomendación y propuesta del «Dímelo»), los grupos de cargos con la recomendación de sus tarjetas (si coinciden) y los depósitos de un mismo pagador (uno a uno), lo registrado cuyo recibo llegó después y espera su respuesta, lo que entró solo y lo contestado (14 días, con sus tandas), lo recordado, las tarifas confirmadas y lo del control que el dueño tiene que saber (con lo que está anotado dos veces en Operaciones, de fn_bandeja_repetidos). Las recomendaciones van por reloj (ms: 2.5 s de fábrica) y por unidades (un grupo, entero): lo que no dio tiempo se devuelve en «faltan» y se pide otra vez con {ids}. Solo lee. (Cierre de la revisión del 23-dic) Su `config` trae también `solo_sin_foto` (la casilla de los gastos de Operaciones sin foto).';
$mx_l02$;

-- ---------------------------------------------------------------------
-- 3 · LA LISTA DE LO QUE SE RECUERDA admite una cosa más: «parte de la
--     empresa y parte tuya». Las filas que ya hay siguen todas dentro. Pide
--     la tabla para ella sola un momento; si ya la admite, ni la pide.
-- ---------------------------------------------------------------------
  v_paso := 'la lista de lo que se recuerda'; v_quien := 'la app abierta en algún aparato estaba usando la Bandeja';
  if exists (select 1 from pg_constraint k where k.conname = 'bandeja_memoria_accion' and k.conrelid = 'public.bandeja_memoria'::regclass
                and pg_get_constraintdef(k.oid) not like '%compartido%') then
    alter table public.bandeja_memoria drop constraint bandeja_memoria_accion;
    alter table public.bandeja_memoria add constraint bandeja_memoria_accion
      check (accion in ('gasto', 'personal', 'cobro', 'anticipo', 'prestamo', 'aporte', 'traspaso', 'cuadrilla', 'contratista',
                        'otro_ingreso', 'compartido'));
  end if;

-- ---------------------------------------------------------------------
-- 4 · LA MARCA, lo último que se pone: la base solo dice que tiene
--     este arreglo cuando todo lo de arriba entró.
-- ---------------------------------------------------------------------
  v_paso := 'fn_bandeja_version()';
  execute $mx_l02$
create or replace function public.fn_bandeja_version() returns bigint
language sql immutable
set search_path = public, pg_temp
as $$ select 2027010201::bigint $$;
$mx_l02$;
  execute $mx_l02$
revoke execute on function public.fn_bandeja_version() from public, anon, service_role;
$mx_l02$;
  execute $mx_l02$
grant  execute on function public.fn_bandeja_version() to authenticated;
$mx_l02$;
  execute $mx_l02$
comment on function public.fn_bandeja_version() is 'c17: la marca de la versión pegada de c17-bandeja.sql.';
$mx_l02$;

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
    perform public.fn_libro_huellas_sellar('c17-bandeja.sql (arreglo del 2-ene-2027)');
    v_sello := true;
  end if;
  perform set_config('mx_l02.sello', case when v_sello then 'si' else 'no' end, true);
end;

-- ---------------------------------------------------------------------
-- 6 · LO QUE SE COMPRUEBA EN LA BASE. Si algo no sale como se espera, se
--     para con un error y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
  v_paso := 'la comprobación del final';
declare
  v_filas text[] := '{}';
  v_n     bigint;
  v_per   text;
begin
  if public.fn_puente_version() is distinct from 2026122401 or public.fn_banco_version() is distinct from 2026122401
     or public.fn_bandeja_version() is distinct from 2027010201 then
    raise exception using errcode = 'MX000',
      message = c_no || format('las marcas no quedaron como deja este arreglo. Avisa (para quien lo revise: quedaron en %s, %s y %s).',
                               public.fn_puente_version(), public.fn_banco_version(), public.fn_bandeja_version());
  end if;
  v_filas := v_filas || case when v_ya then 'ok: ya tenía este arreglo (la Bandeja de hoy): no se cambió nada'
                             else 'ok: PUESTO: la Bandeja ya sabe registrar un cargo que es parte de la empresa y parte tuyo' end;
  -- las funciones son las de las capas de hoy, letra por letra, con sus permisos y su configuración
  select string_agg(e.f, ', ' order by e.n) into v_x
    from (select c_esperado[i][1] as f, c_esperado[i][3] as h, c_esperado[i][4] as acl, c_esperado[i][5] as cfg, i as n from generate_subscripts(c_esperado, 1) i) e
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
  v_filas := v_filas || format('ok: las %s funciones de este arreglo son las de las capas de hoy, con sus permisos y su configuración: ninguna nueva con permisos de dueño de la base, y ninguna para quien no tiene sesión', array_length(c_esperado, 1));
  -- la lista de lo que se recuerda; las huellas, selladas; las protecciones, en verde
  select pg_get_constraintdef(k.oid) into v_x
    from pg_constraint k where k.conrelid = 'public.bandeja_memoria'::regclass and k.conname = 'bandeja_memoria_accion' and k.convalidated;
  if array(select z.z[1] from regexp_matches(coalesce(v_x, ''), '''([a-z_]+)''', 'g') z order by 1) is distinct from array['anticipo', 'aporte', 'cobro', 'compartido', 'contratista', 'cuadrilla', 'gasto', 'otro_ingreso', 'personal', 'prestamo', 'traspaso']::text[] then
    raise exception using errcode = 'MX000', message = c_no || format('la lista de lo que la Bandeja puede recordar no quedó como la deja su capa. Avisa (para quien lo revise: bandeja_memoria_accion, %s).', coalesce(left(v_x, 400), 'no está'));
  end if;
  v_filas := v_filas || format('ok: lo que la Bandeja recuerda (%s comercios y personas) está como estaba, y desde ahora puede recordar también «parte de la empresa y parte tuya»; eso nunca entra solo',
                               (select count(*) from public.bandeja_memoria b where b.activa));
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
  v_filas := v_filas || (case when current_setting('mx_l02.sello', true) = 'si'
                              then 'ok: las huellas del banco y del libro, selladas otra vez; sus protecciones, en verde'
                              else 'ok: las huellas del banco y del libro ya estaban selladas con esto; sus protecciones, en verde' end
                         || case when v_per = '' then ''
                                 else format('. OJO: el control «permisos» del libro ya estaba en rojo ANTES de pegar, y sigue igual (no lo hizo este arreglo). Avisa (para quien lo revise: %s)', left(v_per, 400)) end);
  -- los cuadres de la Bandeja, como antes
  select coalesce(string_agg(k.orden::text, ', ' order by k.orden), ''), (select count(*) from public.fn_bandeja_control() z where z.nivel = 'cuadre')
    into v_y, v_n
    from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok;
  if v_y is distinct from v_cuadres then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de este arreglo los cuadres de la Bandeja no quedan como estaban. Avisa (para quien lo revise: antes, en rojo: «%s»; ahora: «%s»).', v_cuadres, v_y);
  end if;
  v_filas := v_filas || format('ok: los %s cuadres de la Bandeja, como antes (%s)', v_n, case when v_y = '' then 'todos en verde' else 'ya estaba en rojo el ' || v_y end);
  -- nada de lo guardado cambió
  execute c_foto into v_x;
  if v_x is distinct from v_foto then
    raise exception using errcode = 'MX000', message = c_no || 'algo de lo guardado cambió mientras se pegaba (alguien usó la app, o corrió una tarea de la base). Espera un minuto y vuelve a pegarlo, con la app cerrada.';
  end if;
  v_filas := v_filas || text 'ok: este archivo no registró, unió ni deshizo nada: los movimientos del banco, los asientos, los recibos, lo que esperan los puentes y lo registrado y lo recordado en la Bandeja están como estaban';
  v_filas := v_filas || text 'ok: ya está. Un cargo que sea de los dos se contesta en su tarjeta de la Bandeja: escribe cuánto es de cada uno, por ejemplo «60 % de la empresa»';
  perform set_config('mx_l02.filas', array_to_string(v_filas, chr(10)), true);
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
end $mx_l02_todo$; (select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado from (select 1) x left join lateral unnest(string_to_array(nullif(current_setting('mx_l02.filas', true), ''), chr(10))) with ordinality as t(fila, n) on true order by t.n);
