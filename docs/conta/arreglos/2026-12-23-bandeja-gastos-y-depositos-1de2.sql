-- =====================================================================
-- Arreglo del 23-dic-2026, PRIMERA PARTE DE DOS: LA BANDEJA, LOS GASTOS DE
-- OPERACIONES SIN FOTO Y LOS DEPÓSITOS QUE SON TUYOS. Esta parte pone al
-- día los puentes y el banco; la segunda
-- (2026-12-23-bandeja-gastos-y-depositos-2de2.sql), la Bandeja. Es para la
-- base de producción tal como está hoy (lo del 18-dic entero). Se pega
-- ENTERA en el SQL Editor y se ejecuta (Run) de una vez; después, la
-- segunda, igual. Pegar cualquiera de las dos otra vez no cambia nada: dice
-- «ya tenía».
--
-- POR QUÉ VAN DOS. Todo lo de hoy junto no cabe en un solo pegado del
-- editor. Cada parte entra entera o no entra (si algo falla, no queda nada
-- de esa parte), y la segunda no entra si falta la primera.
--
-- CADA PARTE ES UNA SOLA ORDEN: un bloque que lo hace todo (mirar antes,
-- poner lo nuevo, las marcas, los sellos y comprobarlo), y detrás solo la
-- consulta que enseña las filas. Por eso, si al editor le llega el texto
-- cortado, no queda nada puesto: lo normal es que salga un error de
-- sintaxis, en inglés (también cuando el corte cae a mitad de la consulta
-- del final). Solo si el corte cae justo donde acaba el bloque (se pierde
-- entera la consulta de las filas, y nada del bloque) queda todo puesto y
-- no sale ninguna fila. En los dos casos se avisa y se pega otra vez,
-- entera: o entra, o dice «ya tenía», y enseña sus filas.
--
-- LO QUE HAY QUE VER PARA SEGUIR: las 7 filas de esta parte, todas
-- empezando por «ok:». Si sale otra cosa, no sigas: un error en español
-- dice él mismo qué hacer; un «Success» sin filas, una fila que empieza por
-- «NO:» o un error en inglés es parar y avisar (salvo el error en inglés de
-- «canceling statement», más abajo).
--
-- ENTRE LA PRIMERA Y LA SEGUNDA la app funciona como antes de pegar nada:
-- la Bandeja sigue siendo la de antes y nada de lo nuevo se usa hasta que
-- entra la segunda. No queda nada a medias, pero no lo dejes así: pega la
-- segunda enseguida.
--
-- QUÉ TRAE EL ARREGLO ENTERO (las dos partes):
--   1. EL CARGO DEL BANCO QUE CUADRA CON UN GASTO QUE ANOTASTE EN
--      OPERACIONES SIN FOTO ENTRA CON ESE GASTO: con su cuenta, su obra y
--      su CO. Entra solo únicamente el caso sin dudas: un solo gasto para
--      ese cargo y un solo cargo para ese gasto, el banco NOMBRA AL
--      PROVEEDOR que anotaste en el gasto y el movimiento ES UNA COMPRA. Los
--      últimos 4 de la tarjeta, si los anotaste, tienen que cuadrar, pero
--      no bastan. Todo lo demás se pregunta en su tarjeta, y la tarjeta
--      dice por qué.
--   2. EL GASTO SIN FOTO CUYO CARGO YA ESTABA REGISTRADO SE UNE A ESE
--      REGISTRO, sin tocar el libro: solo, cuando el gasto y el registro
--      dicen lo mismo (la misma cuenta, la misma obra y el mismo CO) y, en
--      una compra, el banco nombra a ese proveedor; si no, la Bandeja lo
--      avisa y dice por qué. La foto que llega después solo se adjunta:
--      esa compra no entra dos veces.
--   3. EL DEPÓSITO QUE ES TUYO, NO DE LA EMPRESA: una opción a la vista en
--      la tarjeta de un depósito, que lo deja registrado ahí mismo con su
--      explicación; el siguiente depósito de la misma persona sale
--      propuesto, y se confirma con un toque.
--   4. El aviso de un gasto al que le falta un dato dice cuál.
--
-- ESTA PRIMERA PARTE pone, tal cual están en c3-puentes.sql y c6-banco.sql
-- de hoy: la tabla nueva donde queda escrito qué gasto va unido a qué cargo
-- ya registrado (vacía; solo la lee el dueño, y solo la escriben las
-- puertas del banco), un índice del libro, las funciones de los puentes y
-- del banco que cambian o son nuevas, y las marcas de las dos capas.
-- NO REGISTRA NADA Y NO UNE NADA: no toca ningún movimiento, asiento,
-- recibo ni registro. Ninguna función nueva con permisos de dueño de la
-- base.
--
-- ANTES DE PEGAR NADA se puede mirar, sin tocar nada, qué hará la Bandeja
-- después (dos consultas que solo leen, para la base de ANTES del arreglo):
--   docs/conta/consultas/2026-12-23-gasto-sin-foto-previa.sql      (los
--     cargos pendientes que cuadran con un gasto sin foto: cuál entra solo
--     y cuál espera, y por qué)
--   docs/conta/consultas/2026-12-23-gasto-ya-registrado-previa.sql (los
--     gastos sin foto cuyo cargo ya está registrado: cuál se reconoce solo
--     y cuál sale con su aviso)
--
-- ANTES DE TOCAR NADA esta parte mira que la base esté como se espera: las
-- tres capas como quedaron el 18-dic (o ya con esta parte puesta), cada
-- función que cambia tal como la dejó su último pegado, las huellas del
-- banco y del libro como se sellaron, sus protecciones en verde y, sin
-- cambios, lo que dice quién es el dueño. Si no, se para con un error («NO
-- se aplicó, no se tocó nada») y dice qué hacer. AL FINAL lo comprueba en la
-- base y enseña unas filas que empiezan por «ok:».
-- Todo lo que el bloque encuentra mal, o lo que le falle, lo dice así, en
-- español y empezando por «… NO se aplicó, no se tocó nada: …».
--
-- SI DICE «la base estaba ocupada» o «la base tardó más de lo que el editor
-- espera»: la tabla y el índice nuevos piden un momento el libro; si la app
-- lo estaba usando, el pegado espera como mucho medio segundo y se para,
-- sin tocar nada. Se vuelve a pegar en un minuto, mejor con la app cerrada;
-- si vuelve a salir, avisa.
--
-- SI SALE UN ERROR EN INGLÉS QUE EMPIEZA POR «canceling statement»: tampoco
-- se aplicó nada (la base cortó el pegado fuera del bloque, donde no se
-- puede decir en español). Espera un minuto y pégalo otra vez; si vuelve a
-- salir, avisa.
--
-- CUÁNDO NO PEGAR: cerca de las tareas que la base corre sola (la de la
-- Bandeja corre dos veces al día; las horas están en
-- docs/conta/en-curso/2026-12-23/LEEME.md). Si una arranca mientras se
-- pega, la parte puede negarse con «algo de lo guardado cambió mientras se
-- pegaba… Pégalo otra vez»: no se aplicó nada, y se arregla pegándola otra
-- vez, entera.
--
-- EL ORDEN DE LA ENTREGA: (1) la app de hoy, que se publica ANTES de pegar
-- nada; (2) esta parte; (3) la segunda, enseguida; (4) en la app, tocar
-- «Casar otra vez», arriba en la Bandeja; (5) el archivo privado de los dos
-- depósitos (no está en este repositorio). Lo que entra solo y lo que se
-- reconoce solo NO pasa al pegar: pasa después, al abrir la Bandeja o con
-- la tarea de la base (que corre sola dos veces al día).
-- =====================================================================
do $mx_l23a$
declare
  c_no    constant text := 'La primera parte del arreglo del 23-dic («la Bandeja: gastos y depósitos») NO se aplicó, no se tocó nada: ';
  -- (para decir en llano qué estorbaba si la base estaba ocupada; y, si falla algo que nadie esperaba, en qué paso fue)
  v_quien text := 'la app abierta en algún aparato';
  v_paso  text := 'lo que se mira antes de tocar nada';
begin
  perform set_config('lock_timeout', '500ms', true);

-- ---------------------------------------------------------------------
-- 1 · LO QUE SE ESPERA ANTES (solo lee).
-- ---------------------------------------------------------------------
declare
  v_c3  bigint;
  v_c6  bigint;
  v_c17 bigint;
  v_ya  boolean;
  v_h   text;
  v_e   text;
  v_x   text;
  v_f   text := '';
  v_mal text := '';
  v_m17 text := '';
  v_hoy text := '';
  v_nue int := 0;
  v_vie int := 0;
  v_hue text;
  v_ok  boolean;
  v_det text;
  v_per text;
  -- función (con sus argumentos), su huella con lo del 18-dic («-»: es nueva, no estaba), la de hoy, su capa, y cómo quedan sus
  -- permisos (cuatro letras: con permisos de dueño de la base, para quien no tiene sesión, para el dueño con sesión, para el servicio)
  c_esperado constant text[][] := array[
    array['fn_puente_recibo_en_banco(bigint)', '-', '848e97b90e83f16cfbe6597fa852ddb1', 'c3', '0000'],
    array['fn_puentes_en_banco_igual(bigint,uuid)', '-', 'cea937b3dfab02e24396f5a24b9b517d', 'c3', '0010'],
    array['fn_puentes_en_banco_sello(puente_en_banco)', '-', '399be1a84abff577ea2ec233df56690e', 'c3', '0010'],
    array['fn_puente_en_banco_documento(bigint)', '-', '7cc300aee6c44a3a4512355f86cb30c0', 'c3', '0000'],
    array['fn_puente_en_banco_de_asiento(uuid)', '-', '4f38a7bd8e0151880e184ef31b198496', 'c3', '0000'],
    array['fn_puente_en_banco_soltar(uuid,text,uuid)', '-', 'eeebec4e231c59793fc1f52978594dde', 'c3', '0000'],
    array['fn_puente_en_banco_no(bigint,uuid,text,uuid)', '-', '6610c92648341da92539f6ec7e87ea17', 'c3', '0000'],
    array['fn_puente_en_banco_unir(bigint,uuid,text,text,uuid)', '-', 'bdf55d583e31beec7c6343fefd373e7a', 'c3', '0000'],
    array['fn_puente_en_banco_guarda()', '-', 'bfb8e250c6766d6073466a4f6b189f3c', 'c3', '0000'],
    array['fn_puente_recibo_plan(bigint)', 'bcec7934ab34e69a8f3f181647aa046c', 'c7a5d0b0cb721609feae84875c4dbdf5', 'c3', '0000'],
    array['fn_puente_no_se_borra(text,text,text)', '1e9a730abd7b4f6345a0a5a4e6648247', 'f1a33eadae355b972305418451c25c2f', 'c3', '0000'],
    array['fn_puentes_verificar()', 'afcc9f8cf163e16f975bfcccc1232011', 'f11c72345d47a541add415b4943e6fb9', 'c3', '1010'],
    array['fn_puente_version()', '28d1751a27e7f8fbf21e9e5fc0b605f0', '30948c877debbffe494d2d7f20c3df60', 'c3', '0000'],
    array['fn_banco_version()', 'a82ddc60dccb623bcd80ef3eb7be9143', '30948c877debbffe494d2d7f20c3df60', 'c6', '0000'],
    array['fn_banco_unir_gasto(uuid,jsonb,text)', '-', '4f142dd33a5e30c017f8ebee9a2638de', 'c6', '0000'],
    array['fn_banco_casar_con(uuid,jsonb,text)', '90b00c7eb6cedf7f04df19cc1c05bbc8', 'cdc1c8d3bf23078ba16edfbef845fec5', 'c6', '1010'],
    array['fn_banco_clasificar(uuid,jsonb,text)', '5a1337a02f951bc558e1d76ea3be4fdb', 'fdf4ef0dbabe780a0cb51ef83620d1d1', 'c6', '1010'],
    array['fn_banco_descasar_interno(uuid,text)', '5a946698bdc83c2eb69efeb7a46384ef', 'fa45c295f328f29f2f085b839956b626', 'c6', '0000'],
    array['fn_bandeja_precondiciones()', 'c2b96b8dbc8cb6705cff3f78e6ed04e9', 'cd6f7a49d51e2b1753c586ac73134a72', 'c17', '0000'],
    array['fn_bandeja_version()', 'a181a166f2c69351c162a189317d2329', '30948c877debbffe494d2d7f20c3df60', 'c17', '0010'],
    array['fn_bandeja_falta_llano(text,text)', '-', 'a253283d1ffc0b58bda3280239ffbefd', 'c17', '0010'],
    array['fn_bandeja_espera_llano(text,text,date,numeric,boolean)', '-', '558c7c371be72d11fa8d4827ca44c607', 'c17', '0010'],
    array['fn_bandeja_freno_llano(text,text)', '60a3e4c6b1506a334b38921e69126198', '33b2e14c0b1fa2d3a20d35f19155f05b', 'c17', '0010'],
    array['fn_bandeja_cat()', 'bddd1c07d498deda17877e80159dc4ab', 'e36187d1f6f2d6579ba60aef43806fa0', 'c17', '0010'],
    array['fn_bandeja_deposito_exacto(uuid,jsonb)', '-', '9f7bd87b12080cd24e249ee6907b403d', 'c17', '0010'],
    array['fn_bandeja_nombra_palabras(text,boolean)', '-', '1e965eb482e03540da202adf0a17e627', 'c17', '0010'],
    array['fn_bandeja_nombra_cuadra(text[],text[],boolean)', '-', 'a588023f650736d9a1b4d5b89ea1af45', 'c17', '0010'],
    array['fn_bandeja_nombra(text,text)', '-', '19b70b17e485180534a29b28e06abc25', 'c17', '0010'],
    array['fn_bandeja_no_compra(text,text,numeric,text,text)', '-', 'aff9c223257c859ce7fb6b15ff4643ae', 'c17', '0010'],
    array['fn_bandeja_dia_compra(date,date,text,text)', '-', '09d63d0ae36f7e7627334a3c64662057', 'c17', '0010'],
    array['fn_bandeja_misma_tienda(text,text)', '-', '2a2bf68e0e5d7f620e25edf716c113a2', 'c17', '0010'],
    array['fn_bandeja_co(text)', '-', '1b6ffa4c31e89ead283c978db527d0df', 'c17', '0010'],
    array['fn_bandeja_lo_deshizo(uuid)', '-', '822fbacafeda88fefcc005a841062dad', 'c17', '0010'],
    array['fn_bandeja_sin_foto_lote(uuid)', '-', '4f4e6e4cadd46147fc731c28a6b341c1', 'c17', '0010'],
    array['fn_bandeja_sin_foto_de(uuid[],jsonb)', '-', 'c500e2a7f4b0e134ae5d6b5013ccb2b0', 'c17', '0010'],
    array['fn_bandeja_sin_foto(uuid)', '-', '2af7669520abcc5c045f1c4c2c1096fe', 'c17', '0010'],
    array['fn_bandeja_gasto_claro(jsonb)', '-', '7a612b15af008b74cf6df113677be596', 'c17', '0010'],
    array['fn_bandeja_sin_foto_validar(numeric,jsonb,jsonb)', '-', '4a8d0d584a97ac6b13bbc7114f013d4c', 'c17', '0010'],
    array['fn_bandeja_sin_foto_rec(uuid,jsonb)', '-', 'f03195b2231e2cd7048b1a96b3247ea7', 'c17', '0010'],
    array['fn_bandeja_en_banco(jsonb)', '-', '0edb76f9e2f552e17a8b174e642fccde', 'c17', '0010'],
    array['fn_bandeja_unir(uuid,bigint,jsonb)', '-', '92af35e09f7eb5270c13a397b70b7d4d', 'c17', '0010'],
    array['fn_bandeja_validar(uuid,text,jsonb)', '32c06365512fe95324ddbb604a7c52d9', '444039a3208be513d12152ca32dd6c58', 'c17', '0010'],
    array['fn_bandeja_recordar(uuid,text,jsonb,boolean,text)', 'a573b42b110a8a0f2035cd36fb853933', 'eade74be6cec5c98b91e4daf70dce283', 'c17', '0010'],
    array['fn_bandeja_config(jsonb)', '65fb37b7a34c96a667fd7b239cadbcbd', 'b707b6921932083fc5ef789add9bbb37', 'c17', '0010'],
    array['fn_bandeja_puerta(uuid,text,jsonb,text)', 'e98a687d3e807a8c309495bdbd552791', 'd0e140f9c0e60c46823bf235ef34aecc', 'c17', '0010'],
    array['fn_bandeja_hacer(uuid,text,jsonb,jsonb)', '65a48b25398a6fbc3c14af70fe51e9a1', '627f72dc08933d7fb5046ec15d32637d', 'c17', '0010'],
    array['fn_bandeja_anotar(uuid,jsonb)', '6c401db6c00bdab36df8634fcead4873', '8012572c0520b6d8f94e47ab96e4d08e', 'c17', '0010'],
    array['fn_bandeja_recomendar(uuid,jsonb)', '32370246eb36fdc233bfca3bf82b8c80', '3eeefc7797786593e71a5b2e25fbbb95', 'c17', '0010'],
    array['fn_bandeja_recibos(jsonb)', 'a0977d5eab458f6242054425459a843b', '21c47c958b01e720e45ac7b6f03ca09e', 'c17', '0010'],
    array['fn_bandeja_solo(jsonb)', 'a5ecd41148cb99e7dadd1cbd7f3418f7', '2846b5cfeaa6332eb3ca96baff14d8e8', 'c17', '0010'],
    array['fn_bandeja_solo_programado()', 'dbc1e0615d2374866b42adf4b72ad205', 'c3291167af6ef29396d7bed16609ccac', 'c17', '0000'],
    array['fn_bandeja_frase_mia(text)', '-', 'bdc435feca4e00d613ebb74663a85485', 'c17', '0000'],
    array['fn_bandeja_dimelo_guardar(uuid,uuid,text,boolean,jsonb,jsonb,jsonb,text,text,text,jsonb,text)', '6bbecce1ae9acd6b44c2ca791c833540', '666b199858afa8dac26cd6aca532a15d', 'c17', '0000'],
    array['fn_bandeja_aprobar(uuid,jsonb)', '23c78edf427409c20749dbf3b8b8ed76', 'b2e552fb5a8dc8728e7baa5fc695d26a', 'c17', '0010'],
    array['fn_bandeja_uniones(text[])', '-', 'aef4b9363e12f1d5e73f8b0713075dd7', 'c17', '0010'],
    array['fn_bandeja_leer(jsonb)', 'ae4932bd800fc521968d20b6f8c60114', '2789cdcf9cb936d769ab9a7b71904e54', 'c17', '0010'],
    array['fn_bandeja_solo_de_mas()', '-', '085a024b359d75cb6d9424e3e093ab34', 'c17', '0010'],
    array['fn_bandeja_control()', 'a48f7f10054b4b891f2dccc8c1130070', '63c55714bec766beb866ad93e8196afc', 'c17', '0010']];
begin
  if to_regprocedure('public.fn_puente_version()') is null or to_regprocedure('public.fn_banco_version()') is null
     or to_regprocedure('public.fn_bandeja_version()') is null then
    raise exception using errcode = 'MX000',
      message = c_no || 'esta base no tiene pegados los puentes, el banco y la Bandeja. Avisa (para quien lo revise: faltan c3-puentes.sql, c6-banco.sql o c17-bandeja.sql).';
  end if;
  v_c3 := public.fn_puente_version(); v_c6 := public.fn_banco_version(); v_c17 := public.fn_bandeja_version();
  v_ya := v_c3 = 2026122301 and v_c6 = 2026122301 and v_c17 in (2026121803, 2026122301);
  if not v_ya and not (v_c3 = 2026120901 and v_c6 = 2026121801 and v_c17 = 2026121803) then
    raise exception using errcode = 'MX000',
      message = c_no || format('esta base no está como se esperaba (los puentes, el banco y la Bandeja tal como quedaron el 18-dic). No pegues tampoco la segunda parte, y avisa. '
                               '(Para quien lo revise: las marcas de los puentes, el banco y la Bandeja son %s, %s y %s, y este arreglo es para 2026120901, 2026121801 y 2026121803. %s)',
                               v_c3, v_c6, v_c17,
                               case when v_c3 > 2026122301 or v_c6 > 2026122301 or v_c17 > 2026122301
                                    then 'Alguna es posterior a este arreglo: va el arreglo hecho para esas marcas, o las capas de hoy enteras.'
                                    when v_c3 < 2026120901 or v_c6 < 2026121801 or v_c17 < 2026121803
                                    then 'Falta pegar antes lo del 18-dic.'
                                    when 2026122001 in (v_c3, v_c6, v_c17)
                                    then 'Tiene una versión intermedia del 20-dic que nunca fue a producción: se pegan c3-puentes.sql, c6-banco.sql (sus tres partes) y c17-bandeja.sql de hoy, enteras y en ese orden.'
                                    else 'Las tres no son de la misma entrega: se pegan c3-puentes.sql, c6-banco.sql (sus tres partes) y c17-bandeja.sql de hoy, enteras y en ese orden.' end);
  end if;
  -- (lo que las funciones de hoy llaman y ya estaba, y las columnas que leen)
  foreach v_x in array array['fn_puente_recibo', 'fn_puente_recibo_candados', 'fn_puente_cuenta_gasto_mal', 'fn_puente_marcar_error', 'fn_puente_plan_no',
                             'fn_puente_aplicar', 'fn_puente_vivo', 'fn_puente_normalizar', 'fn_puente_ultimos4', 'fn_puentes_verificar',
                             'fn_postear_interno', 'fn_reversar_interno', 'fn_banco_tomar', 'fn_banco_asiento_edgar', 'fn_banco_resumen',
                             'fn_banco_marca', 'fn_banco_limpio', 'fn_banco_proc', 'fn_banco_casar_lineas', 'fn_banco_exigir_dueno',
                             'fn_banco_huellas', 'fn_banco_huellas_calcular', 'fn_banco_huellas_sellar', 'fn_banco_control', 'fn_libro_huellas',
                             'fn_libro_huellas_calcular', 'fn_libro_huellas_sellar', 'fn_verificar_cadena', 'fn_bandeja_control', 'fn_fecha_miami',
                             'es_dueno'] loop
    if not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = v_x) then
      v_f := v_f || case when v_f = '' then '' else ', ' end || v_x;
    end if;
  end loop;
  select v_f || case when v_f <> '' and count(*) > 0 then ', ' else '' end || coalesce(string_agg(x.t || '.' || x.c, ', '), '') into v_f
    from (values ('recibos', 'estado'), ('recibos', 'total'), ('recibos', 'fecha'), ('recibos', 'proyecto_id'), ('recibos', 'co'),
                 ('recibos', 'categoria'), ('recibos', 'proveedor'), ('recibos', 'ultimos4'), ('recibos', 'metodo_pago'), ('recibos', 'notas'),
                 ('recibos', 'ruta'), ('recibos', 'contabilizado_en'), ('recibos', 'creado'), ('asientos', 'procedencia'),
                 ('asientos', 'origen_tabla'), ('asientos', 'origen_id'), ('asientos', 'camino'), ('asientos', 'reversa_a'),
                 ('asientos', 'cadena_pos'), ('asientos', 'fecha_contable'), ('asiento_lineas', 'proyecto_id'), ('asiento_lineas', 'co'),
                 ('movimientos_banco', 'fecha_transaccion'), ('movimientos_banco', 'desc_norm'), ('movimientos_banco', 'propuesta'),
                 ('movimientos_banco', 'casado_clase'), ('movimientos_banco', 'asiento_id'), ('mapeo_categoria_recibo', 'confirmado_el'),
                 ('mapeo_categoria_recibo', 'cuenta'), ('puente_documentos', 'codigo'), ('puente_documentos', 'firma'),
                 ('bandeja_config', 'solo'), ('bandeja_hechos', 'deshecho_el'), ('bandeja_memoria', 'activa'), ('banco_casados', 'deshecho_el'),
                 ('tarjetas', 'ultimos4'), ('tarjetas', 'cuenta'), ('conciliaciones', 'fecha_corte'), ('periodos', 'estado'),
                 ('cuentas', 'regla_obra'))
         as x(t, c)
   where not exists (select 1 from information_schema.columns k where k.table_schema = 'public' and k.table_name = x.t and k.column_name = x.c);
  if v_f <> '' then
    raise exception using errcode = 'MX000',
      message = c_no || format('a esta base le falta algo de lo que este arreglo da por hecho. Avisa (para quien lo revise, lo que falta: %s).', v_f);
  end if;
  -- (las huellas de lo que el arreglo cambia: sin espacios ni saltos de línea, para que no dependan de cómo se pegó. Las de los
  -- puentes y el banco las cambia esta parte; las de la Bandeja, la segunda: aquí solo se mira que estén como esa las espera)
  for v_i in 1 .. array_length(c_esperado, 1) loop
    select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) into v_h
      from pg_proc p where p.oid = to_regprocedure('public.' || c_esperado[v_i][1]);
    if c_esperado[v_i][4] = 'c17' then
      v_e := case when v_c17 = 2026122301 then c_esperado[v_i][3] else c_esperado[v_i][2] end;
      if coalesce(v_h, '-') is distinct from v_e then
        v_m17 := v_m17 || format('%s%s', case when v_m17 = '' then '' else ', ' end, c_esperado[v_i][1]);
      end if;
      continue;
    end if;
    v_hoy := v_hoy || case when v_hoy = '' then '' else ';' end || c_esperado[v_i][1] || '=' || c_esperado[v_i][3] || '=' || c_esperado[v_i][5];
    if v_h is null and c_esperado[v_i][2] = '-' then
      v_vie := v_vie + 1;   -- (una función nueva: antes no estaba)
    elsif v_h is null then
      v_mal := v_mal || format('%s%s no está', case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1]);
    elsif v_h = c_esperado[v_i][3] then
      v_nue := v_nue + 1;
    elsif v_h = c_esperado[v_i][2] then
      v_vie := v_vie + 1;
    else
      v_mal := v_mal || format('%s%s (de %s) no es la del 18-dic ni la de hoy (su huella es %s)',
                               case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1], c_esperado[v_i][4], v_h);
    end if;
  end loop;
  if v_mal <> '' then
    raise exception using errcode = 'MX000',
      message = c_no || format('alguna función de los puentes o del banco no es la que dejó su último pegado, y este arreglo la pisaría. Avisa antes de seguir (para quien lo revise: %s; si el cambio es bueno, se pegan las capas de hoy enteras).', v_mal);
  end if;
  -- (el control del banco: el arreglo del 20-dic que lo hizo más rápido no cambia ninguna marca, y después de esta parte ya no
  -- entraría —pide la marca del banco de antes—: tiene que estar pegado. Esta parte no lo toca)
  select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) into v_h
    from pg_proc p where p.oid = to_regprocedure('public.fn_banco_control(text,text[])');
  if v_h is distinct from '604d22168c09c7338ba6a335fee14501' then
    raise exception using errcode = 'MX000',
      message = c_no || format('falta pegar antes el arreglo del 20-dic que hace más rápido el control del banco (2026-12-20-control-rapido.sql). Pégalo entero, dale Run, y después pega esta parte otra vez. Si ya lo habías pegado, avisa. (Para quien lo revise: el control del banco no es el que deja ese arreglo; su huella es %s. Va ANTES que este: después ya no entraría.)', coalesce(v_h, 'ninguna: no está'));
  end if;
  -- (las marcas dicen lo mismo que las funciones; y no quedó a medias)
  if (v_ya and v_vie > 0) or (not v_ya and v_nue > 0) then
    raise exception using errcode = 'MX000',
      message = c_no || format('la base está a medias: sus marcas dicen %s, pero %s de las funciones de esta parte %s. Avisa (para quien lo revise: se pegan c3-puentes.sql, c6-banco.sql y c17-bandeja.sql de hoy, enteras y en ese orden).',
                               case when v_ya then 'que esta parte ya está pegada' else 'que no está pegada' end, case when v_ya then v_vie else v_nue end,
                               case when v_ya then 'son las de antes' else 'ya son las de hoy' end);
  end if;
  if v_m17 <> '' then
    raise exception using errcode = 'MX000',
      message = c_no || format('la Bandeja de esta base no está como la segunda parte la espera, y sin la segunda no se pega la primera. Avisa (para quien lo revise, las funciones de la Bandeja que no son las de su marca: %s).', left(v_m17, 600));
  end if;
  -- (la tabla del enlace y el índice del libro: o no están, o están los dos y esta parte ya se pegó)
  if v_ya is distinct from (to_regclass('public.puente_en_banco') is not null)
     or v_ya is distinct from (to_regclass('public.asientos_recibos_sin_foto_idx') is not null) then
    raise exception using errcode = 'MX000',
      message = c_no || format('la base está a medias: sus marcas dicen %s, y la tabla o el índice que esta parte pone %s. Avisa.',
                               case when v_ya then 'que esta parte ya está pegada' else 'que no está pegada' end,
                               case when v_ya then 'no están' else 'ya están' end);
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
      message = c_no || format('algo del banco cambió desde su último pegado, y este arreglo lo daría por bueno. Avisa antes de pegar nada (para quien lo revise, lo que cambió: %s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c
   where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = c_no || format('las protecciones del banco no están en verde, y eso va antes. Avisa (lo que dicen: %s).', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  -- (las huellas del libro, como las selló su último pegado)
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
    full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
           on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = c_no || format('algo del libro cambió desde su último pegado, y este arreglo lo daría por bueno. Avisa antes de pegar nada (para quien lo revise, lo que cambió: %s).', left(v_hue, 600));
  end if;
  -- (el candado del libro, la función que dice quién es el dueño: como la selló c2. No va en las huellas de arriba, y es lo que
  -- también pide la c6-banco.sql entera antes de pegarse)
  if exists (select 1
               from (select * from public.fn_libro_huellas() x where x.tipo = 'candado') h
               full join (select * from public.fn_libro_huellas_calcular() y where y.tipo = 'candado') a on a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    raise exception using errcode = 'MX000',
      message = c_no || 'lo que dice quién es el dueño (y por eso quién ve la contabilidad) cambió desde el último pegado del libro, y eso se mira antes. Avisa antes de pegar nada (para quien lo revise: es_dueno() no es la que selló c2-libro.sql, su huella «candado»; con ella cambiada tampoco se pega c6-banco.sql).';
  end if;
  -- (los disparadores del libro tienen que estar en verde; sus permisos se dejan como estén, y al final se mira que sigan igual)
  select bool_and(c.ok) filter (where c.control = 'triggers'), max(c.detalle::text) filter (where c.control = 'triggers'),
         coalesce(max((select coalesce(regexp_replace(string_agg(f.t, '; ' order by f.t), '\s+', ' ', 'g'), 'no dice qué')
                         from jsonb_array_elements_text(c.detalle->'fallan') f(t))) filter (where c.control = 'permisos' and c.ok is distinct from true), '')
    into v_ok, v_det, v_per
    from public.fn_verificar_cadena() c;
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = c_no || format('las protecciones del libro no están en verde, y eso va antes. Avisa antes de pegar nada (lo que dicen: %s).', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  -- (para decir al final si esto ya estaba puesto, y comprobar que nada de lo guardado ni de los permisos cambió)
  perform set_config('mx_l23a.ya', case when v_ya then 'si' else 'no' end, true);
  perform set_config('mx_l23a.c17', v_c17::text, true);
  perform set_config('mx_l23a.hoy', v_hoy, true);
  perform set_config('mx_l23a.permisos', v_per, true);
  perform set_config('mx_l23a.secdef', (select count(*)::text from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef), true);
  perform set_config('mx_l23a.foto_sql', $q$
    select md5(concat_ws('|',
      (select count(*) || ':' || coalesce(md5(string_agg(md5(concat_ws('~', m.id, m.estado, m.asiento_id, m.casado_clase, md5(coalesce(m.propuesta::text, '')))), '' order by m.id)), '')
         from public.movimientos_banco m),
      (select count(*) || ':' || coalesce(max(a.cadena_pos), 0) from public.asientos a),
      (select count(*) from public.asiento_lineas),
      (select count(*) || ':' || coalesce(md5(string_agg(md5(concat_ws('~', r.id, r.estado, r.total, r.proyecto_id, r.co, r.categoria, r.contabilizado_en)), '' order by r.id)), '')
         from public.recibos r),
      (select count(*) || ':' || coalesce(md5(string_agg(md5(concat_ws('~', d.tabla, d.documento_id, d.estado, d.codigo, d.asiento_id, d.firma)), '' order by d.tabla, d.documento_id)), '')
         from public.puente_documentos d),
      (select count(*) || ':' || coalesce(md5(string_agg(b.id::text || coalesce(b.deshecho_el::text, ''), ',' order by b.id)), '') from public.bandeja_hechos b),
      (select count(*) || ':' || coalesce(md5(string_agg(b.clave || b.accion || b.datos::text || b.solo::text || b.activa::text, ',' order by b.clave)), '')
         from public.bandeja_memoria b),
      (select count(*) || ':' || count(*) filter (where bc.deshecho_el is null) from public.banco_casados bc),
      (select md5((to_jsonb(g) - 'solo_sin_foto')::text) from public.bandeja_config g where g.id = 1)))$q$, true);
  execute current_setting('mx_l23a.foto_sql') into v_x;
  perform set_config('mx_l23a.foto', v_x, true);
  perform set_config('mx_l23a.cuadres',
    (select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok), true);
  perform set_config('mx_l23a.puentes',
    (select coalesce(string_agg(k.control, ',' order by k.control), '') from public.fn_puentes_verificar() k where k.ok is distinct from true), true);
end;

-- ---------------------------------------------------------------------
-- 2 · LOS PUENTES (c3): lo de la c3-puentes.sql de hoy, tal cual. Primero
--     el índice de los asientos que llevan enlazado un gasto sin foto y la
--     tabla nueva del enlace (el gasto unido a un cargo que ya estaba
--     registrado), con sus índices, quién la lee (solo el dueño; nadie de
--     la app la escribe) y su comentario. Piden un momento el libro: si la
--     app lo está escribiendo, se dice en llano y no se toca nada.
-- ---------------------------------------------------------------------
  v_paso := 'la tabla nueva y el índice del libro'; v_quien := 'la app abierta en algún aparato estaba escribiendo en el libro';
  if to_regclass('public.asientos_recibos_sin_foto_idx') is null then
    execute $mx_l23$create index if not exists asientos_recibos_sin_foto_idx on public.asientos
      using gin ((procedencia -> 'recibos_sin_foto') jsonb_path_ops) where procedencia ? 'recibos_sin_foto';$mx_l23$;
  end if;
  if to_regclass('public.puente_en_banco') is null then
    execute $mx_l23$create table if not exists public.puente_en_banco (
      id            uuid          primary key default gen_random_uuid(),
      recibo_id     bigint        not null,
      movimiento_id uuid          not null,
      asiento_id    uuid          references public.asientos (id),
      orden         int,
      monto         numeric(14,2) not null,
      origen        text          not null,
      documento     jsonb         not null,
      motivo        text,
      creado_por    uuid,
      creado_el     timestamptz   not null default now(),
      suelto_el     timestamptz,
      suelto_por    uuid,
      suelto_causa  text,
      sello         text          not null,
      constraint puente_en_banco_origen check (origen in ('solo', 'toque', 'no')),
      constraint puente_en_banco_causa  check (suelto_causa is null or suelto_causa in ('dueno', 'anulado')),
      constraint puente_en_banco_no     check ((origen = 'no') = (asiento_id is null)),
      constraint puente_en_banco_suelto check ((suelto_el is null) = (suelto_causa is null))
    );$mx_l23$;
    execute $mx_l23$create unique index if not exists puente_en_banco_asiento_vivo on public.puente_en_banco (asiento_id)
      where suelto_el is null and origen <> 'no';$mx_l23$;
    execute $mx_l23$create unique index if not exists puente_en_banco_no_vivo on public.puente_en_banco (recibo_id, movimiento_id)
      where suelto_el is null and origen = 'no';$mx_l23$;
    execute $mx_l23$create index if not exists puente_en_banco_recibo_idx on public.puente_en_banco (recibo_id) where suelto_el is null;$mx_l23$;
    -- (lo del bloque «quién lee» de la capa, para esta tabla)
    execute 'alter table public.puente_en_banco enable row level security';
    execute 'revoke all on public.puente_en_banco from public, anon, authenticated, service_role';
    execute 'grant select on public.puente_en_banco to authenticated, service_role';
    execute 'drop policy if exists puente_en_banco_dueno on public.puente_en_banco';
    execute 'create policy puente_en_banco_dueno on public.puente_en_banco for select to authenticated using ((select es_dueno()))';
    execute $mx_l23$comment on table public.puente_en_banco is
      'C-F44: el gasto de Operaciones sin foto unido a un cargo del banco que YA estaba registrado (origen solo | toque), sin tocar su asiento, y el «no son la misma compra» del dueño (origen no). El enlace vale mientras la fila no esté soltada y su asiento siga vivo. Solo la escribe la puerta del banco (fn_banco_casar_con); no se edita ni se borra: se suelta.';$mx_l23$;
  end if;

-- Las funciones de los puentes que cambian o son nuevas, en el orden de la
-- capa: las del enlace (leerlo, comparar el gasto con el registro, unir,
-- soltar, el «no son la misma compra», la guarda de la tabla), el plan del
-- recibo, la guarda de borrado y el control de los puentes. (La marca va
-- más abajo, con la del banco: es lo último que se pone.)
  v_quien := 'la app abierta en algún aparato, u otro pegado a la vez';

  v_paso := 'fn_puente_recibo_en_banco(bigint)';
  execute $mx_l23$
create or replace function public.fn_puente_recibo_en_banco(p_id bigint)
returns jsonb
language sql
stable
set search_path = public, pg_temp
as $$
  select jsonb_agg(z.j order by z.pos, z.fuente)
    from (select a.cadena_pos as pos, 0 as fuente,
                 jsonb_build_object(
                   'asiento_id', a.id, 'numero', a.numero, 'fecha', a.fecha_contable, 'movimiento', a.origen_id,
                   'cuenta', (select l.cuenta from asiento_lineas l where l.asiento_id = a.id and l.orden = 1),
                   'monto', e.v->>'monto', 'orden', e.v->'orden', 'documento', e.v->'documento') as j
            from asientos a
            cross join lateral (select x.v
                                  from jsonb_array_elements(case when jsonb_typeof(a.procedencia->'recibos_sin_foto') = 'array'
                                                                 then a.procedencia->'recibos_sin_foto' else '[]'::jsonb end) as x(v)
                                 where x.v->'recibo' = to_jsonb(p_id)
                                 limit 1) e
           where a.procedencia ? 'recibos_sin_foto'
             and (a.procedencia->'recibos_sin_foto') @> jsonb_build_array(jsonb_build_object('recibo', p_id))
             and a.origen_tabla = 'movimientos_banco'
             and a.camino not in ('reverso', 'reverso_automatico')
             and not exists (select 1 from asientos r where r.reversa_a = a.id and r.camino = 'reverso')
          union all
          select a.cadena_pos, 1,
                 jsonb_build_object(
                   'asiento_id', a.id, 'numero', a.numero, 'fecha', a.fecha_contable, 'movimiento', u.movimiento_id::text,
                   'cuenta', (select l.cuenta from asiento_lineas l where l.asiento_id = a.id and l.orden = 1),
                   'monto', u.monto::text, 'orden', to_jsonb(u.orden), 'documento', u.documento,
                   'union', u.id, 'origen', u.origen)
            from puente_en_banco u
            join asientos a on a.id = u.asiento_id
           where u.recibo_id = p_id and u.suelto_el is null and u.origen <> 'no'
             and a.origen_tabla = 'movimientos_banco'
             and a.camino not in ('reverso', 'reverso_automatico')
             and not exists (select 1 from asientos r where r.reversa_a = a.id and r.camino = 'reverso')
             and not (a.procedencia ? 'recibos_sin_foto'
                      and (a.procedencia->'recibos_sin_foto') @> jsonb_build_array(jsonb_build_object('recibo', p_id)))) z
$$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_puente_recibo_en_banco(bigint) from public, anon, authenticated, service_role;
$mx_l23$;

  v_paso := 'fn_puentes_en_banco_igual(bigint,uuid)';
  execute $mx_l23$
create or replace function public.fn_puentes_en_banco_igual(p_recibo bigint, p_asiento uuid)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  r      recibos;
  k      cuentas;
  l      asiento_lineas;
  v_n    int;
  v_l1   numeric;
  v_tot  numeric;
  v_obra text;
  v_co   text;
  v_difs text[] := '{}';
begin
  select * into r from recibos where id = p_recibo;
  if found then
    v_tot := round(r.total, 2);
    select c.* into k
      from mapeo_categoria_recibo mc
      join cuentas c on c.codigo = mc.cuenta
     where mc.categoria = nullif(lower(btrim(regexp_replace(coalesce(r.categoria, ''), '[[:space:]]+', ' ', 'g'))), '');
  end if;
  select count(*), min(x.monto) filter (where x.orden = 1) into v_n, v_l1 from asiento_lineas x where x.asiento_id = p_asiento;
  select * into l from asiento_lineas x where x.asiento_id = p_asiento and x.orden = 2;
  if r.id is null or v_tot is null or v_tot <= 0 or v_n <> 2 or l.asiento_id is null
     or l.monto is distinct from v_tot or v_l1 is distinct from -v_tot then
    v_difs := array['partido'];
  else
    v_obra := case when k.codigo is null or k.regla_obra <> 'prohibida' then nullif(btrim(r.proyecto_id), '') end;
    v_co   := case when k.codigo is null or k.regla_obra <> 'prohibida' then nullif(btrim(r.co), '') end;
    if k.codigo is null or l.cuenta is distinct from k.codigo then
      v_difs := v_difs || 'cuenta'::text;
    end if;
    if nullif(btrim(l.proyecto_id), '') is distinct from v_obra then
      v_difs := v_difs || 'obra'::text;
    end if;
    if nullif(btrim(l.co), '') is distinct from v_co then
      v_difs := v_difs || 'co'::text;
    end if;
  end if;
  return jsonb_build_object(
    'igual', cardinality(v_difs) = 0, 'difs', to_jsonb(v_difs), 'cuenta_gasto', k.codigo,
    'linea', case when l.asiento_id is not null
                  then jsonb_build_object('cuenta', l.cuenta, 'proyecto_id', nullif(btrim(l.proyecto_id), ''),
                                          'co', nullif(btrim(l.co), ''), 'monto', l.monto) end);
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_puentes_en_banco_igual(bigint, uuid) from public, anon, authenticated, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_puentes_en_banco_igual(bigint, uuid) to authenticated;
$mx_l23$;

  v_paso := 'fn_puentes_en_banco_sello(puente_en_banco)';
  execute $mx_l23$
create or replace function public.fn_puentes_en_banco_sello(p public.puente_en_banco)
returns text
language sql
stable
set search_path = public, pg_temp
as $$
  select encode(sha256(convert_to(concat_ws('|',
           'puente_en_banco', p.id::text, p.recibo_id::text, p.movimiento_id::text, coalesce(p.asiento_id::text, '-'),
           coalesce((select a.hash from asientos a where a.id = p.asiento_id), '-'), coalesce(p.orden::text, '-'), p.origen,
           p.monto::text, p.documento::text, coalesce(p.motivo, '-'), coalesce(p.creado_por::text, '-'),
           to_char(p.creado_el at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US')), 'UTF8')), 'hex')
$$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_puentes_en_banco_sello(public.puente_en_banco) from public, anon, authenticated, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_puentes_en_banco_sello(public.puente_en_banco) to authenticated;
$mx_l23$;

  v_paso := 'fn_puente_en_banco_documento(bigint)';
  execute $mx_l23$
create or replace function public.fn_puente_en_banco_documento(p_recibo bigint)
returns jsonb
language sql
stable
set search_path = public, pg_temp
as $$
  select jsonb_strip_nulls(jsonb_build_object(
           'total', round(r.total, 2)::text, 'fecha', coalesce(r.fecha, fn_fecha_miami(r.creado)),
           'proyecto_id', nullif(btrim(r.proyecto_id), ''), 'co', nullif(btrim(r.co), ''),
           'categoria', fn_puente_normalizar(r.categoria), 'proveedor', nullif(btrim(r.proveedor), ''),
           'ultimos4', fn_puente_ultimos4(r.ultimos4), 'metodo_pago', fn_puente_normalizar(r.metodo_pago)))
    from recibos r where r.id = p_recibo
$$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_puente_en_banco_documento(bigint) from public, anon, authenticated, service_role;
$mx_l23$;

  v_paso := 'fn_puente_en_banco_de_asiento(uuid)';
  execute $mx_l23$
create or replace function public.fn_puente_en_banco_de_asiento(p_asiento uuid)
returns bigint[]
language sql
stable
set search_path = public, pg_temp
as $$
  select coalesce(array_agg(distinct u.recibo_id order by u.recibo_id), '{}'::bigint[])
    from puente_en_banco u
   where u.asiento_id = p_asiento and u.suelto_el is null and u.origen <> 'no'
$$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_puente_en_banco_de_asiento(uuid) from public, anon, authenticated, service_role;
$mx_l23$;

  v_paso := 'fn_puente_en_banco_soltar(uuid,text,uuid)';
  execute $mx_l23$
create or replace function public.fn_puente_en_banco_soltar(p_id uuid, p_causa text, p_quien uuid)
returns boolean
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_n int;
begin
  if p_causa is null or p_causa not in ('dueno', 'anulado') then
    raise exception using errcode = '22023', message = 'Una unión se suelta por «dueno» o por «anulado».';
  end if;
  perform set_config('mx_puente.escribe', 'puente_en_banco', true);
  update puente_en_banco
     set suelto_el = clock_timestamp(), suelto_por = p_quien, suelto_causa = p_causa
   where id = p_id and suelto_el is null;
  get diagnostics v_n = row_count;
  perform set_config('mx_puente.escribe', '', true);
  return v_n > 0;
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_puente_en_banco_soltar(uuid, text, uuid) from public, anon, authenticated, service_role;
$mx_l23$;

  v_paso := 'fn_puente_en_banco_no(bigint,uuid,text,uuid)';
  execute $mx_l23$
create or replace function public.fn_puente_en_banco_no(p_recibo bigint, p_mov uuid, p_motivo text, p_quien uuid)
returns uuid
language plpgsql
set search_path = public, pg_temp
as $$
declare
  r   recibos;
  f   puente_en_banco;
  v_m text := nullif(btrim(coalesce(p_motivo, '')), '');
begin
  if p_recibo is null or p_mov is null then
    raise exception using errcode = '22023', message = 'Falta el gasto o el cargo.';
  end if;
  select u.id into f.id from puente_en_banco u
   where u.recibo_id = p_recibo and u.movimiento_id = p_mov and u.origen = 'no' and u.suelto_el is null;
  if found then
    return f.id;
  end if;
  if v_m is null then
    raise exception using errcode = '22023', message = 'Escribe por qué no son la misma compra.';
  end if;
  select * into r from recibos where id = p_recibo;
  if not found then
    raise exception using errcode = 'MX008', message = format('El gasto %s de Operaciones ya no existe.', p_recibo);
  end if;
  f.id := gen_random_uuid();
  f.recibo_id := p_recibo;
  f.movimiento_id := p_mov;
  f.asiento_id := null;
  f.orden := null;
  f.monto := coalesce(round(r.total, 2), 0);
  f.origen := 'no';
  f.documento := coalesce(fn_puente_en_banco_documento(p_recibo), '{}'::jsonb);
  f.motivo := left(v_m, 500);
  f.creado_por := p_quien;
  f.creado_el := clock_timestamp();
  f.sello := fn_puentes_en_banco_sello(f);
  perform set_config('mx_puente.escribe', 'puente_en_banco', true);
  insert into puente_en_banco (id, recibo_id, movimiento_id, asiento_id, orden, monto, origen, documento, motivo, creado_por, creado_el, sello)
  values (f.id, f.recibo_id, f.movimiento_id, f.asiento_id, f.orden, f.monto, f.origen, f.documento, f.motivo, f.creado_por, f.creado_el,
          f.sello);
  perform set_config('mx_puente.escribe', '', true);
  return f.id;
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_puente_en_banco_no(bigint, uuid, text, uuid) from public, anon, authenticated, service_role;
$mx_l23$;

  v_paso := 'fn_puente_en_banco_unir(bigint,uuid,text,text,uuid)';
  execute $mx_l23$
create or replace function public.fn_puente_en_banco_unir(p_recibo bigint, p_mov uuid, p_origen text, p_motivo text, p_quien uuid)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  r      recibos;
  a      asientos;
  f      puente_en_banco;
  u      puente_en_banco;
  v_ya   jsonb;
  v_ig   jsonb;
  v_est  text;
  v_cla  text;
  v_asi  uuid;
  v_vivo asientos;
  c_ya_no constant text := 'Ese cargo ya no está registrado como estaba: míralo otra vez.';
begin
  if p_origen is null or p_origen not in ('solo', 'toque') then
    raise exception using errcode = '22023', message = 'Un gasto se une a su cargo «solo» (la rutina) o con un «toque» (el dueño).';
  end if;
  if p_recibo is null or p_mov is null then
    raise exception using errcode = '22023', message = 'Falta el gasto o el cargo.';
  end if;
  select * into r from recibos where id = p_recibo for update;
  if not found then
    raise exception using errcode = 'MX008', message = format('El gasto %s de Operaciones ya no existe.', p_recibo);
  end if;
  if r.estado = 'anulado' then
    raise exception using errcode = 'MX008', message = 'Ese gasto está anulado en Operaciones: no se une a ningún cargo.';
  end if;
  -- el cargo (la tabla es del banco, c6, que se pega después de este archivo: se lee por su nombre)
  if to_regclass('public.movimientos_banco') is null then
    raise exception using errcode = 'MX008', message = 'Unir un gasto a su cargo pide el banco (c6-banco.sql), que no está pegado.';
  end if;
  execute 'select m.estado, m.casado_clase, m.asiento_id from public.movimientos_banco m where m.id = $1'
     into v_est, v_cla, v_asi using p_mov;
  if v_est is distinct from 'casado' or v_cla is distinct from 'clasificado' or v_asi is null then
    raise exception using errcode = 'MX008', message = c_ya_no;
  end if;
  select * into a from asientos x where x.id = v_asi;
  if not found or a.origen_tabla is distinct from 'movimientos_banco' or a.origen_id is distinct from p_mov::text
     or a.camino in ('reverso', 'reverso_automatico')
     or exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso') then
    raise exception using errcode = 'MX008', message = c_ya_no;
  end if;
  -- ¿ya está enlazado?
  v_ya := fn_puente_recibo_en_banco(p_recibo);
  if v_ya is not null then
    if exists (select 1 from jsonb_array_elements(v_ya) x where x->>'asiento_id' = a.id::text) then
      return jsonb_build_object('ya', true, 'recibo', p_recibo, 'asiento_id', a.id, 'numero', a.numero);
    end if;
    raise exception using errcode = 'MX008',
      message = format('Ese gasto ya está unido a otro cargo (asiento %s): sepáralo de aquel antes de unirlo a este.',
                       (select string_agg(x->>'numero', ', ' order by x->>'numero') from jsonb_array_elements(v_ya) x));
  end if;
  v_vivo := fn_puente_vivo('recibos', p_recibo::text);
  if v_vivo.id is not null then
    raise exception using errcode = 'MX008',
      message = format('Ese gasto ya está en el libro por su propio recibo (asiento %s): no se une a un cargo.', v_vivo.numero);
  end if;
  if a.procedencia ? 'recibos_sin_foto' then
    raise exception using errcode = 'MX008', message = 'Ese cargo ya entró al libro con otro gasto de Operaciones: no se le une este.';
  end if;
  if p_origen = 'solo'
     and exists (select 1 from puente_en_banco n
                  where n.recibo_id = p_recibo and n.movimiento_id = p_mov and n.origen = 'no' and n.suelto_el is null) then
    raise exception using errcode = 'MX008', message = 'Ya dijiste que ese gasto y ese cargo son dos compras: no se unen solos.';
  end if;
  v_ig := fn_puentes_en_banco_igual(p_recibo, a.id);
  if not coalesce((v_ig->>'igual')::boolean, false) then
    raise exception using errcode = 'MX008',
      message = format('Ese gasto y el registro de ese cargo no dicen lo mismo (%s): no se unen así.',
                       (select string_agg(case d when 'obra' then 'la obra' when 'co' then 'el CO' when 'cuenta' then 'la cuenta'
                                                 else 'el registro tiene varias partes o es de otro monto' end, ', ')
                          from jsonb_array_elements_text(v_ig->'difs') d));
  end if;
  -- otra fila viva de ese asiento: la de un gasto anulado (o que ya no existe) se suelta; la de un gasto vivo, frena
  for u in select * from puente_en_banco x where x.asiento_id = a.id and x.suelto_el is null and x.origen <> 'no' for update loop
    if exists (select 1 from recibos x where x.id = u.recibo_id and x.estado is distinct from 'anulado') then
      raise exception using errcode = 'MX008',
        message = 'Ese cargo ya está unido a otro gasto de Operaciones: sepáralo de aquel antes de unirle este.';
    end if;
    perform fn_puente_en_banco_soltar(u.id, 'anulado', p_quien);
  end loop;
  f.id := gen_random_uuid();
  f.recibo_id := p_recibo;
  f.movimiento_id := p_mov;
  f.asiento_id := a.id;
  f.orden := 2;
  f.monto := round(r.total, 2);
  f.origen := p_origen;
  f.documento := fn_puente_en_banco_documento(p_recibo);
  f.motivo := nullif(left(btrim(coalesce(p_motivo, '')), 500), '');
  f.creado_por := p_quien;
  f.creado_el := clock_timestamp();
  f.sello := fn_puentes_en_banco_sello(f);
  perform set_config('mx_puente.escribe', 'puente_en_banco', true);
  insert into puente_en_banco (id, recibo_id, movimiento_id, asiento_id, orden, monto, origen, documento, motivo, creado_por, creado_el, sello)
  values (f.id, f.recibo_id, f.movimiento_id, f.asiento_id, f.orden, f.monto, f.origen, f.documento, f.motivo, f.creado_por, f.creado_el,
          f.sello);
  if p_origen = 'toque' then
    update puente_en_banco
       set suelto_el = clock_timestamp(), suelto_por = p_quien, suelto_causa = 'dueno'
     where recibo_id = p_recibo and movimiento_id = p_mov and origen = 'no' and suelto_el is null;
  end if;
  perform set_config('mx_puente.escribe', '', true);
  perform fn_puente_recibo(p_recibo, 'banco');
  return jsonb_build_object('ya', false, 'union', f.id, 'recibo', p_recibo, 'asiento_id', a.id, 'numero', a.numero);
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_puente_en_banco_unir(bigint, uuid, text, text, uuid) from public, anon, authenticated, service_role;
$mx_l23$;

  v_paso := 'fn_puente_en_banco_guarda()';
  execute $mx_l23$
create or replace function public.fn_puente_en_banco_guarda()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_marca text := coalesce(current_setting('mx_puente.escribe', true), '');
begin
  if tg_op = 'TRUNCATE' then
    raise exception using errcode = 'MX003', message = 'puente_en_banco no se trunca: es el rastro de qué gasto se unió a qué cargo.';
  end if;
  if tg_op = 'DELETE' then
    raise exception using errcode = 'MX003',
      message = 'La unión de un gasto con su cargo no se borra: se suelta, y queda escrito quién, cuándo y por qué.';
  end if;
  if v_marca <> 'puente_en_banco' then
    raise exception using errcode = 'MX003',
      message = 'puente_en_banco solo la escribe la puerta del banco (fn_banco_casar_con, con {"recibo": N} y "une", "separa", '
                '"no" o "quita_no").';
  end if;
  if tg_op = 'UPDATE' then
    if (to_jsonb(new) - array['suelto_el', 'suelto_por', 'suelto_causa'])
       is distinct from (to_jsonb(old) - array['suelto_el', 'suelto_por', 'suelto_causa']) then
      raise exception using errcode = 'MX003', message = 'De la unión de un gasto con su cargo solo cambia que se soltó.';
    end if;
    if old.suelto_el is not null or new.suelto_el is null or new.suelto_causa is null then
      raise exception using errcode = 'MX003', message = 'Una unión se suelta una sola vez, con su causa, y no vuelve.';
    end if;
  end if;
  return new;
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_puente_en_banco_guarda() from public, anon, authenticated, service_role;
$mx_l23$;

  v_paso := 'fn_puente_recibo_plan(bigint)';
  execute $mx_l23$
create or replace function public.fn_puente_recibo_plan(p_id bigint)
returns jsonb
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  r          recibos;
  v_estado   text;
  v_fecha    date;
  v_subido   date;
  v_corte    date := fn_puente_corte();
  v_doc      jsonb;
  v_firma    text;
  v_total    numeric;
  v_cat      text;
  v_met      text;
  v_forma    text;
  v_prov     text;
  v_cc       text;
  v_u4       text;
  v_u4raw    text;
  v_ruta     text;
  v_obra_id  text;
  v_devol    boolean;
  v_dato     text;
  v_suma     numeric;
  v_tick     text;
  v_tnum     text;
  v_provk    text;
  v_clave    text;
  v_dup      record;
  v_vivo     asientos;
  v_vdoc     jsonb;
  v_vpapel   jsonb;
  v_aper     jsonb;
  v_rev      puente_revisados;
  v_mano     puente_revisados;
  v_duda     text;
  v_aviso    jsonb;
  v_mc       mapeo_categoria_recibo;
  v_mm       mapeo_metodo_pago;
  v_t        tarjetas;
  v_pr       proveedores;
  v_obra     proyectos;
  v_debe     text;
  v_cd       cuentas;
  v_haber    text;
  v_mal      text;
  v_ter_tipo text;
  v_ter_id   text;
  v_partida  boolean := false;
  v_memo     text;
  v_ldebe    jsonb;
  v_lhaber   jsonb;
  v_impuesto text;
  v_notas    jsonb := '[]'::jsonb;
  v_reglas   jsonb := '{}'::jsonb;
  v_use_tax  text := fn_puente_cuenta_de('use_tax');
  v_banco    jsonb;
  v_bk       jsonb;
  v_cambio   text;
begin
  select * into r from recibos where id = p_id;
  if not found then
    return fn_puente_plan_no('no_aplica', 'no_existe', 'El recibo ya no existe.', null, null);
  end if;
  v_estado := coalesce(r.estado, 'por_leer');
  v_fecha  := coalesce(r.fecha, fn_fecha_miami(r.creado));
  -- El día en que se subió (hora de Miami): el mismo «hoy» que cuenta
  -- cuando la lectura no trae fecha.
  v_subido := fn_fecha_miami(r.creado);
  v_cat    := fn_puente_normalizar(r.categoria);
  v_met    := fn_puente_normalizar(r.metodo_pago);
  v_prov   := fn_puente_normalizar(r.proveedor);
  v_ruta   := nullif(btrim(r.ruta), '');
  -- Los 4 últimos de la tarjeta, como los traiga la lectura («*4417»,
  -- «XXXX4417»): cuentan sus dígitos.
  v_u4raw  := nullif(btrim(r.ultimos4), '');
  v_u4     := fn_puente_ultimos4(r.ultimos4);
  v_cc     := nullif(btrim(to_jsonb(r)->>'cost_code'), '');
  -- La marca de devolución que la app pone en las notas («DEVOLUCIÓN — …»,
  -- formRecibo y formMano): la ve la rutina, la ve la lista, y la ve el puente.
  v_devol  := coalesce(r.notas, '') ~* 'devoluci';
  -- La obra. 'sin_asignar' es como el conector de Claude deja una compra
  -- cuya obra todavía no se sabe: es sin obra (📌 se la pone).
  v_obra_id := case when fn_puente_normalizar(r.proyecto_id) in ('sin_asignar', 'sin asignar') then null
                    else nullif(btrim(r.proyecto_id), '') end;

  -- La firma: lo que el puente usa del papel (fn_puente_recibo_doc).
  v_doc    := fn_puente_recibo_doc(r);
  v_firma  := md5(v_doc::text);
  v_aper   := fn_puente_en_apertura('recibos', r.id::text);
  v_vivo   := fn_puente_vivo('recibos', r.id::text);
  -- El papel con que entró su asiento vivo (para ver si una duda es nueva).
  v_vdoc   := v_vivo.procedencia->'documento';
  v_vpapel := v_vivo.procedencia->'papel';

  if v_estado = 'anulado' then
    if v_aper is not null then
      return fn_puente_plan_no('pendiente', 'en_apertura',
        format('Recibo anulado, pero la apertura (%s) lo tiene como deuda con %s por %s: anularlo en la app no la quita. Si de '
               'verdad no se debe, corrige la apertura con un ajuste (tipo ajuste_cpa, afecta_periodo = ''%s'') contra su '
               'partida recibos/%s.', v_aper->>'asientos', v_aper->>'a_quien', abs((v_aper->>'saldo')::numeric),
               v_aper->>'apertura', r.id), v_firma, v_doc);
    end if;
    return fn_puente_plan_no('no_aplica', 'anulado', 'Recibo anulado: no se contabiliza.', v_firma, v_doc);
  end if;
  -- (20-dic-2026, C-F43) EL GASTO DE OPERACIONES QUE YA ENTRÓ AL LIBRO POR EL
  -- CARGO DE SU BANCO (fn_puente_recibo_en_banco). Se mira ANTES que todo lo
  -- demás, esté como esté el recibo: sin foto todavía, o ya con ella (📷 lo
  -- deja 'leido'), o tocado con ✎. Mientras el asiento del banco que lo
  -- enlaza esté vivo, el recibo NO entra por su puente: el gasto ya está una
  -- vez, en ese asiento, con su obra y su CO, y la foto que llegue es su
  -- comprobante. (Anulado: arriba, como siempre; el asiento del banco se
  -- queda —el dinero salió— y la Bandeja lo avisa.)
  --   · con el mismo total, la misma obra, el mismo CO y la misma categoría
  --     con que se enlazó: no_aplica / en_banco. Sale de la bandeja;
  --   · si alguno de los cuatro cambió después: pendiente / en_banco_cambio,
  --     con qué cambió. No entra otra vez ni se corrige solo: se deshace el
  --     registro de ese cargo y se contesta otra vez.
  -- Su firma no es la del papel solo: así un recibo que por lo que fuera
  -- tuviera además su asiento propio (dos veces en el libro) no pasa por
  -- «sin cambios»: fn_puente_aplicar reversa el suyo (queda una vez).
  v_banco := fn_puente_recibo_en_banco(r.id);
  if v_banco is not null then
    v_bk := v_banco->0;
    v_firma := md5(v_firma || '|en_banco|' || (select string_agg(x->>'asiento_id', ',' order by x->>'asiento_id')
                                                 from jsonb_array_elements(v_banco) x));
    select string_agg(c.que, '; ' order by c.n) into v_cambio
      from (values
             (1, case when round(r.total, 2) is distinct from round((v_bk->'documento'->>'total')::numeric, 2)
                      then format('el total era %s y ahora es %s', coalesce(v_bk->'documento'->>'total', '(nada)'),
                                  coalesce(trim_scale(r.total)::text, '(nada)')) end),
             (2, case when v_obra_id is distinct from nullif(v_bk->'documento'->>'proyecto_id', '')
                      then format('la obra era %s y ahora es %s', coalesce(v_bk->'documento'->>'proyecto_id', '(ninguna)'),
                                  coalesce(v_obra_id, '(ninguna)')) end),
             (3, case when nullif(btrim(r.co), '') is distinct from nullif(v_bk->'documento'->>'co', '')
                      then format('el CO era %s y ahora es %s', coalesce(v_bk->'documento'->>'co', '(ninguno)'),
                                  coalesce(nullif(btrim(r.co), ''), '(ninguno)')) end),
             (4, case when v_cat is distinct from nullif(v_bk->'documento'->>'categoria', '')
                      then format('la categoría era %s y ahora es %s', coalesce(v_bk->'documento'->>'categoria', '(ninguna)'),
                                  coalesce(v_cat, '(ninguna)')) end)) as c(n, que)
     where c.que is not null;
    v_dato := (select string_agg(format('%s (%s, del %s, por %s)', x->>'numero', coalesce(x->>'cuenta', '-'), x->>'fecha', x->>'monto'),
                                 ' y ' order by x->>'numero')
                 from jsonb_array_elements(v_banco) x);
    if v_cambio is null then
      return fn_puente_plan_no('no_aplica', 'en_banco',
        format('Ya está en el libro por el cargo de su banco: asiento %s%s. La foto, si llega, queda como su comprobante; no entra '
               'otra vez.%s', v_dato,
               coalesce(', con la obra ' || (select p.nombre from proyectos p where p.id = v_obra_id), ''),
               case when jsonb_array_length(v_banco) > 1
                    then ' OJO: lo enlazan dos asientos del banco; uno sobra: deshaz el registro de uno de esos cargos.' else '' end),
        v_firma, v_doc);
    end if;
    return fn_puente_plan_no('pendiente', 'en_banco_cambio',
      format('Este gasto entró al libro por el cargo de su banco (asiento %s) y después cambió: %s. No entra otra vez ni se '
             'corrige solo: deshaz el registro de ese cargo (en la Bandeja o en Banco) y contéstalo otra vez; o deja el gasto como '
             'estaba.', v_dato, v_cambio),
      v_firma, v_doc);
  end if;
  if v_aper is not null and round(r.total, 2) = 0 then
    return fn_puente_plan_no('pendiente', 'en_apertura',
      format('Total en 0, pero la apertura (%s) lo tiene como deuda con %s por %s: ponerlo en 0 en la app no la quita. Si de '
             'verdad no se debe, corrige la apertura con un ajuste (tipo ajuste_cpa, afecta_periodo = ''%s'') contra su '
             'partida recibos/%s.', v_aper->>'asientos', v_aper->>'a_quien', abs((v_aper->>'saldo')::numeric),
             v_aper->>'apertura', r.id), v_firma, v_doc);
  end if;
  -- Subido ANTES del corte: es de antes del corte, diga lo que diga la
  -- lectura. Un ticket no es de después del día en que se fotografió: una
  -- fecha leída de octubre en un recibo subido el 10 de agosto es un «08/10»
  -- con el mes y el día cruzados, y ese gasto vive en QuickBooks (llega con
  -- la apertura). Así el backfill tampoco mete en el libro nuevo los
  -- recibos viejos mal leídos.
  if v_subido < v_corte then
    return fn_puente_plan_no('no_aplica', 'antes_del_corte',
      format('Subido el %s, antes del corte (%s): ese gasto vive en QuickBooks y llega con la apertura.%s%s', v_subido, v_corte,
             case when r.fecha is not null and r.fecha >= v_corte
                  then format(' La lectura dice %s, pero un recibo no es de después del día en que se subió: esa fecha está mal '
                              'leída (¿mes y día cruzados?).', r.fecha)
                  else '' end,
             case when v_aper is not null then format(' Está en la apertura (%s).', v_aper->>'asientos') else '' end),
      v_firma, v_doc);
  end if;
  if v_fecha < v_corte then
    -- De antes del corte pero SUBIDO después (un año mal leído, o un ticket
    -- de septiembre que llegó tarde, cuando QuickBooks quizá ya cerró el
    -- mes): eso no se calla. Espera a que Edgar corrija la fecha o confirme
    -- que es de antes del corte y está en QuickBooks. Si la apertura ya lo
    -- nombra, está.
    v_dato := to_char(v_fecha, 'YYYY-MM-DD');
    v_rev  := fn_puente_revisado('recibos', r.id::text, 'fecha_antes_del_corte', v_dato);
    if v_aper is null and v_rev.tabla is null then
      if v_estado = 'por_leer' then
        -- Todavía sin leer: la lectura pondrá la fecha del papel. Se pregunta
        -- después, con la fecha leída.
        return fn_puente_plan_no('espera', 'por_leer',
          'Todavía sin leer (por_leer): lo lee la rutina de las 12 y las 6, y la lectura trae la fecha, el total y la forma de '
          'pago.', v_firma, v_doc);
      end if;
      return fn_puente_plan_no('pendiente', 'fecha_antes_del_corte',
        format('Fechado el %s, antes del corte (%s), pero subido el %s: ¿la fecha está bien leída? Si el año o el mes están mal, '
               'corrígela (en el SQL Editor: update recibos set fecha = ''AAAA-MM-DD'' where id = %s;). Si de verdad es de antes '
               'del corte, confirma que está en QuickBooks: select fn_puentes_antes_del_corte(''recibos'', %s, ''motivo'');',
               v_fecha, v_corte, v_subido, r.id, r.id), v_firma, v_doc)
             || jsonb_build_object('dato', v_dato);
    end if;
    return fn_puente_plan_no('no_aplica', 'antes_del_corte',
      format('Fechado el %s, antes del corte (%s): ese gasto vive en QuickBooks y llega con la apertura.%s', v_fecha, v_corte,
             case when v_aper is not null then format(' Está en la apertura (%s).', v_aper->>'asientos')
                  when v_rev.tabla is not null then format(' Subido el %s; Edgar confirmó que es de antes del corte (%s): %s',
                                                           v_subido, (v_rev.revisado_el at time zone 'America/New_York')::date,
                                                           v_rev.motivo)
                  else '' end),
      v_firma, v_doc);
  end if;
  if v_estado = 'por_leer' then
    -- La lectura es la que trae la forma de pago: un total puesto a mano
    -- con ✎ antes de que lea deja el recibo sin ella (la app no tiene dónde
    -- escribirla), y entonces espera a que se la pongan. No es otra forma
    -- de terminar la lectura.
    return fn_puente_plan_no('espera', 'por_leer',
      format('Todavía sin leer (por_leer): lo lee la rutina de las 12 y las 6, y la lectura trae la fecha, el total y la forma de '
             'pago. Si se le pone el total a mano con ✎ antes, queda sin forma de pago (el ✎ no la tiene) y espera a que se la '
             'escriban (update recibos set metodo_pago = ''…'' where id = %s;).', r.id), v_firma, v_doc);
  end if;
  if v_estado = 'sin_foto' then
    return fn_puente_plan_no('pendiente', 'sin_foto',
      'Falta la foto del recibo: súbela con 📷. Un gasto no entra al libro sin su papel.', v_firma, v_doc);
  end if;
  if v_estado not in ('leido', 'conciliado') then
    return fn_puente_plan_no('pendiente', 'estado',
      format('Estado «%s» desconocido para el puente: contabiliza solo recibos leidos o conciliados.', v_estado), v_firma, v_doc);
  end if;
  if r.total is null then
    return fn_puente_plan_no('pendiente', 'sin_total', 'Leído pero sin total: ponle el total con ✎.', v_firma, v_doc);
  end if;
  v_total := round(r.total, 2);
  -- Los tres números del papel (el «dato» del impuesto) y si el total lo
  -- tecleó Edgar (la marca que deja la guarda del recibo al guardarlo).
  v_dato := format('%s|%s|%s', trim_scale(r.total), trim_scale(r.subtotal), trim_scale(r.tax));
  v_mano := fn_puente_revisado('recibos', r.id::text, 'total_a_mano', v_dato);
  if v_total = 0 then
    -- En 0 (o que redondea a 0). Lo que ya estaba en el libro se reversa
    -- sin preguntar, y el 0 que Edgar teclea con ✎ es anularlo (así lo
    -- hace la app). Pero un recibo que NUNCA entró y que la lectura dejó
    -- en 0 no se calla: ¿no leyó el total? Espera en la bandeja.
    if v_mano.tabla is null and v_vivo.id is null and fn_puente_sustituible('recibos', r.id::text) is null then
      return fn_puente_plan_no('pendiente', 'total_cero',
        format('Leído con total %s%s, y nunca entró al libro: ¿la lectura no leyó el total? Pónselo (con ✎, o en el SQL Editor: '
               'update recibos set total = … where id = %s;). Si no va, anúlalo: select fn_recibo_anular(%s, ''motivo'');. (Un 0 '
               'que Edgar teclea con ✎ es anularlo, como siempre.)', trim_scale(r.total),
               case when r.subtotal is not null and r.tax is not null
                    then format(', pero su subtotal (%s) + tax (%s) = %s', r.subtotal, r.tax, round(r.subtotal + r.tax, 2))
                    else '' end,
               r.id, r.id), v_firma, v_doc);
    end if;
    return fn_puente_plan_no('no_aplica', 'total_cero',
      'Total en 0: no suma nada (así se anula un recibo desde la app).', v_firma, v_doc);
  end if;
  -- Ya está en el libro por la apertura (su deuda al 30-sep): no entra otra
  -- vez. Pasa si su fecha se corrige al corte o después.
  if v_aper is not null then
    return fn_puente_plan_no('pendiente', 'en_apertura',
      format('Este recibo ya está en la apertura (%s) como deuda con %s por %s: no entra otra vez por su puente. Si de verdad es '
             'de después del corte, o está mal en la apertura, se corrige la apertura con un ajuste (tipo ajuste_cpa, '
             'afecta_periodo = ''%s'') contra su partida recibos/%s, y entonces entra.', v_aper->>'asientos', v_aper->>'a_quien',
             abs((v_aper->>'saldo')::numeric), v_aper->>'apertura', r.id), v_firma, v_doc);
  end if;

  -- LO QUE NO CUADRA EN EL PAPEL (cabecera, punto 15).
  -- a) Una fecha leída de DESPUÉS del día en que se subió (con un día de
  --    margen, por la hora de la tienda): un ticket no es de después de su
  --    foto. Casi siempre, el mes y el día cruzados.
  if r.fecha is not null and r.fecha > v_subido + 1 then
    v_dato := to_char(r.fecha, 'YYYY-MM-DD');
    v_rev  := fn_puente_revisado('recibos', r.id::text, 'fecha_posterior_a_subida', v_dato);
    if v_rev.tabla is null then
      v_duda := format('La fecha leída (%s) es posterior al día en que se subió el recibo (%s): un ticket no es de después de su '
                       'foto. ¿Mes y día cruzados? Corrígela (en el SQL Editor: update recibos set fecha = ''AAAA-MM-DD'' where id = '
                       '%s;). Si de verdad es esa, confírmalo: select fn_puentes_confirmar(''recibos'', %s, '
                       '''fecha_posterior_a_subida'', ''motivo'');', r.fecha, v_subido, r.id, r.id);
      -- Su asiento vivo ya entró con esa fecha: lo que cambió es otra cosa.
      if v_vdoc->>'fecha' is not distinct from v_dato then
        v_aviso := coalesce(v_aviso, jsonb_build_object('codigo', 'fecha_posterior_a_subida', 'dato', v_dato,
                     'motivo', format('Su asiento %s ya entró con esta fecha; lo demás que cambió sí entró. ', v_vivo.numero)
                               || v_duda));
      else
        return fn_puente_plan_no('pendiente', 'fecha_posterior_a_subida', v_duda, v_firma, v_doc)
               || jsonb_build_object('dato', v_dato);
      end if;
    else
      v_notas := v_notas || to_jsonb(format('La fecha leída (%s) es posterior a la subida (%s): Edgar confirmó que es la buena (%s).',
                                            r.fecha, v_subido, v_rev.motivo));
    end if;
  end if;
  -- b) DEVOLUCIÓN en las notas y el total en positivo: la app la enseña
  --    como devolución (↩) y el libro la contaría como compra. El total de
  --    una devolución va con signo menos (así la guarda la app).
  if v_devol and v_total > 0 then
    v_dato := v_total::text;
    v_rev  := fn_puente_revisado('recibos', r.id::text, 'devolucion', v_dato);
    if v_rev.tabla is null then
      v_duda := format('Las notas dicen DEVOLUCIÓN y el total es positivo (%s): la app lo enseña como devolución y el libro lo '
                       'contaría como compra. Si es una devolución, el total va con signo menos (en el SQL Editor: update recibos '
                       'set total = -%s where id = %s;, o con ✎); si es una compra, confírmalo: select '
                       'fn_puentes_confirmar(''recibos'', %s, ''devolucion'', ''motivo'');', v_total, v_total, r.id, r.id);
      if (v_vdoc->>'devolucion') = 'true' and (v_vdoc->>'total') is not distinct from trim_scale(r.total)::text then
        v_aviso := coalesce(v_aviso, jsonb_build_object('codigo', 'devolucion', 'dato', v_dato,
                     'motivo', format('Su asiento %s ya entró así; lo demás que cambió sí entró. ', v_vivo.numero) || v_duda));
      else
        return fn_puente_plan_no('pendiente', 'devolucion', v_duda, v_firma, v_doc) || jsonb_build_object('dato', v_dato);
      end if;
    else
      v_notas := v_notas || to_jsonb(format('Las notas dicen DEVOLUCIÓN y el total es positivo: Edgar confirmó que es una compra (%s).',
                                            v_rev.motivo));
    end if;
  end if;
  -- c) El impuesto: subtotal + tax es el total (al centavo; con el signo
  --    del total o sin él, porque una devolución a veces se lee en
  --    positivo). Si no cuadran, la lectura tomó el total sin el impuesto
  --    (o con algo de más): se pregunta. Salvo que el total lo haya
  --    tecleado Edgar (✎): ese es lo que se pagó, entra, y el descuadre del
  --    subtotal y el tax de la lectura queda como aviso. «Incluido en el
  --    total» solo se escribe cuando se comprobó.
  if r.subtotal is not null and r.tax is not null then
    v_suma := round(r.subtotal + r.tax, 2);
    if abs(v_suma - v_total) > 0.01 and abs(v_suma + v_total) > 0.01 then
      v_dato := format('%s|%s|%s', trim_scale(r.total), trim_scale(r.subtotal), trim_scale(r.tax));
      v_rev  := fn_puente_revisado('recibos', r.id::text, 'impuesto', v_dato);
      v_duda := format('Subtotal (%s) + tax (%s) = %s, y el total es %s: no cuadran. ¿La lectura tomó el total sin el impuesto (o '
                       'con algo de más)? Corrige el que esté mal (en el SQL Editor: update recibos set total = … where id = %s; o '
                       'update recibos set subtotal = …, tax = … where id = %s;). Si el total es lo que se pagó (un descuento, un '
                       'depósito, un flete aparte), confírmalo: select fn_puentes_confirmar(''recibos'', %s, ''impuesto'', '
                       '''motivo'');', r.subtotal, r.tax, v_suma, v_total, r.id, r.id, r.id);
      if v_rev.tabla is not null then
        v_impuesto := format('%s: subtotal %s + tax %s = %s no es el total (%s); Edgar confirmó que el total es lo que se pagó (%s). '
                             'Entra el total; es costo, nada a 2300', r.tax, r.subtotal, r.tax, v_suma, v_total, v_rev.motivo);
      elsif v_mano.tabla is not null
            or (v_vivo.id is not null and (v_vdoc->>'total') is not distinct from trim_scale(r.total)::text
                and (v_vpapel->>'subtotal')::numeric is not distinct from r.subtotal
                and (v_vpapel->>'tax')::numeric is not distinct from r.tax) then
        -- El total lo tecleó Edgar (o el asiento vivo ya entró con estos
        -- mismos tres números): entra, y el descuadre, como aviso.
        v_aviso := coalesce(v_aviso, jsonb_build_object('codigo', 'impuesto', 'dato', v_dato,
                     'motivo', case when v_mano.tabla is not null
                                    then format('Edgar puso el total a mano (%s) y entró así; ', v_total)
                                    else format('Su asiento %s ya entró con estos números; lo demás que cambió sí entró. ',
                                                v_vivo.numero) end
                               || v_duda));
        v_impuesto := format('%s: subtotal %s + tax %s = %s no es el total (%s); %s. Entra el total; es costo, nada a 2300. El '
                             'descuadre queda como aviso en la bandeja', r.tax, r.subtotal, r.tax, v_suma, v_total,
                             case when v_mano.tabla is not null
                                  then format('el total lo tecleó Edgar (%s, %s)', v_mano.motivo,
                                              (v_mano.revisado_el at time zone 'America/New_York')::date)
                                  else 'así entró ya su asiento anterior' end);
      else
        return fn_puente_plan_no('pendiente', 'impuesto', v_duda, v_firma, v_doc) || jsonb_build_object('dato', v_dato);
      end if;
    else
      v_impuesto := format('%s, incluido en el total (subtotal %s + tax %s = total %s): es costo, nada a 2300',
                           r.tax, r.subtotal, r.tax, v_total);
    end if;
  elsif r.tax is null then
    v_impuesto := 'desconocido (tax vacío): entra el total, que ya lo incluye si lo hubo (no se pudo comprobar); nada a 2300';
  else
    v_impuesto := format('%s: no se pudo comprobar que esté dentro del total (la lectura no trajo el subtotal); entra el total tal '
                         'cual, es costo, nada a 2300', r.tax);
  end if;
  -- d) El mismo papel en OTRO recibo no anulado: la misma foto, o el mismo
  --    ticket (el mismo número y total, del mismo proveedor —el de
  --    proveedores_alias: dos alias de CED son CED— o del mismo día). Entra
  --    uno: el que ya está en el libro, o si ninguno está, el más viejo. El
  --    otro espera, y el motivo dice cuál es. Lo que Edgar confirmó que no
  --    es el mismo gasto (para esa foto o ese ticket) ya no se pregunta.
  --    Las dos búsquedas van por índice (la foto, y el ticket: B.8, con
  --    la misma expresión que aquí: el número sin signos, y el total).
  v_tick  := fn_puente_recibo_ticket(r.num_recibo, r.total);
  v_tnum  := nullif(regexp_replace(lower(coalesce(r.num_recibo, '')), '[^0-9a-z]', '', 'g'), '');
  v_provk := fn_puente_recibo_proveedor(r.proveedor);
  v_clave := case when v_tick is not null then coalesce(v_provk, 'sin_proveedor') || '|' || v_tick end;
  select x.id, n.numero, x.dato, x.que
    into v_dup
    from (select o.id, o.contabilizado_en, 'ruta:' || v_ruta as dato, format('la misma foto (%s)', v_ruta) as que
            from recibos o
           where v_ruta is not null and btrim(o.ruta) = v_ruta
             and o.id <> r.id and o.estado is distinct from 'anulado'
             -- Un ticket repartido (otra obra, su parte del total) no es
             -- duplicado; la misma foto en la misma obra, o por el mismo
             -- total en otra, sí se pregunta.
             and (coalesce(o.proyecto_id, '') = coalesce(r.proyecto_id, '')
                  or round(o.total, 2) is not distinct from round(r.total, 2))
          union all
          select o.id, o.contabilizado_en, 'ticket:' || v_clave,
                 format('el mismo ticket (%s #%s por %s%s)', coalesce(nullif(btrim(r.proveedor), ''), 'sin proveedor'),
                        r.num_recibo, v_total,
                        case when v_provk is not null and fn_puente_recibo_proveedor(o.proveedor) = v_provk
                                  and fn_puente_normalizar(o.proveedor) is distinct from v_prov
                             then format(', del mismo proveedor aunque se leyó «%s»', o.proveedor)
                             when v_provk is null or fn_puente_recibo_proveedor(o.proveedor) is distinct from v_provk
                             then format(', el mismo día; en el otro el proveedor se leyó «%s»', coalesce(o.proveedor, '(nada)'))
                             else '' end)
            from recibos o
           where v_tick is not null
             and nullif(regexp_replace(lower(coalesce(o.num_recibo, '')), '[^0-9a-z]', '', 'g'), '') = v_tnum
             and round(o.total, 2) = v_total
             and o.id <> r.id and o.estado is distinct from 'anulado'
             and (   (v_provk is not null and fn_puente_recibo_proveedor(o.proveedor) = v_provk)
                  or coalesce(o.fecha, fn_fecha_miami(o.creado)) = v_fecha)) x
    left join lateral (select a.numero from asientos a where a.id = x.contabilizado_en) n on true
   where (   (x.contabilizado_en is not null and r.contabilizado_en is null)
          or ((x.contabilizado_en is not null) = (r.contabilizado_en is not null) and x.id < r.id))
     and not exists (select 1 from puente_revisados pr
                      where pr.tabla = 'recibos' and pr.documento_id = r.id::text and pr.codigo = 'duplicado'
                        and pr.dato = x.dato)
   order by (x.contabilizado_en is not null) desc, x.id
   limit 1;
  if v_dup.id is not null then
    v_duda := format('Parece el mismo gasto que el recibo %s: %s%s. Subido dos veces no se debe dos veces. Si es el mismo, anula '
                     'este: select fn_recibo_anular(%s, ''repetido del recibo %s''); si son dos gastos distintos, confírmalo: '
                     'select fn_puentes_confirmar(''recibos'', %s, ''duplicado'', ''motivo'');', v_dup.id, v_dup.que,
                     coalesce(', que ya está en el libro (asiento ' || v_dup.numero || ')', ', que todavía no está en el libro'),
                     r.id, v_dup.id, r.id);
    if v_vivo.id is not null then
      -- Ya está en el libro: retener su asiento no lo saca (lo que cambió sí
      -- entra), y el control duplicados lo tiene en rojo.
      v_aviso := coalesce(v_aviso, jsonb_build_object('codigo', 'duplicado', 'dato', v_dup.dato, 'duplicado_de', v_dup.id,
                   'motivo', format('Su asiento %s ya está en el libro; ', v_vivo.numero) || v_duda));
    else
      return fn_puente_plan_no('pendiente', 'duplicado', v_duda, v_firma, v_doc)
             || jsonb_build_object('dato', v_dup.dato, 'duplicado_de', v_dup.id);
    end if;
  end if;
  select * into v_rev from puente_revisados pr
   where pr.tabla = 'recibos' and pr.documento_id = r.id::text and pr.codigo = 'duplicado'
     and pr.dato in ('ruta:' || coalesce(v_ruta, ''), 'ticket:' || coalesce(v_clave, ''))
   limit 1;
  if v_rev.tabla is not null then
    v_notas := v_notas || to_jsonb(format('Comparte %s con otro recibo: Edgar confirmó que no es el mismo gasto (%s).',
                                          case when v_rev.dato like 'ruta:%' then 'la foto' else 'el ticket' end, v_rev.motivo));
  end if;

  if v_total <> r.total then
    v_notas := v_notas || to_jsonb(format('El total del papel (%s) trae más de dos decimales: entra redondeado a centavos (%s).',
                                          r.total, v_total));
  end if;
  if r.fecha is null then
    v_notas := v_notas || to_jsonb(format('La lectura no trajo la fecha del recibo: entra con la del día en que se subió (%s).',
                                          v_fecha));
  end if;
  if v_ruta is null then
    v_notas := v_notas || to_jsonb('Sin foto del recibo (anotado a mano): el respaldo será el statement de la tarjeta o del banco, '
                                   'o la foto que se le ponga con 📷.'::text);
  end if;

  -- La categoría → la cuenta del gasto.
  if v_cat is null then
    return fn_puente_plan_no('pendiente', 'categoria', 'Sin categoría: la lectura no dijo qué es (material, gasolina…).', v_firma, v_doc);
  end if;
  select * into v_mc from mapeo_categoria_recibo where categoria = v_cat;
  if not found then
    return fn_puente_plan_no('pendiente', 'categoria',
      format('La categoría «%s» no tiene cuenta: dásela con select fn_mapeo_categoria(%L, cuenta);.', r.categoria, v_cat),
      v_firma, v_doc);
  end if;
  if v_mc.confirmado_el is null then
    return fn_puente_plan_no('pendiente', 'categoria_borrador',
      format('La regla de la categoría «%s» (→ %s) está en borrador: confírmala con select fn_mapeo_confirmar(''categoria'', %L);.',
             v_cat, v_mc.cuenta, v_cat), v_firma, v_doc);
  end if;
  v_reglas := v_reglas || jsonb_build_object('categoria', to_jsonb(v_mc));
  if v_obra_id is not null then
    select * into v_obra from proyectos where id = v_obra_id;
    if not found then
      return fn_puente_plan_no('pendiente', 'obra', format('La obra %s del recibo no existe.', v_obra_id), v_firma, v_doc);
    end if;
    v_debe := v_mc.cuenta;
  else
    v_debe := coalesce(v_mc.cuenta_sin_obra,
                       (select c.codigo from cuentas c where c.codigo = v_mc.cuenta and c.regla_obra <> 'obligatoria'));
    if v_debe is null then
      return fn_puente_plan_no('pendiente', 'sin_obra',
        format('Sin obra: asígnale el proyecto con 📌 (la cuenta de «%s», %s, va por obra).', v_cat, v_mc.cuenta), v_firma, v_doc);
    end if;
  end if;
  -- (La guarda de las reglas ya no deja apuntar una categoría al banco, a
  -- una cuenta por cobrar o a una de saldo acreedor; esto lo vuelve a mirar
  -- por si la regla se escribió con la guarda apagada.)
  v_mal := fn_puente_cuenta_gasto_mal(v_debe);
  select * into v_cd from cuentas where codigo = v_debe;
  if v_mal is null and v_debe = v_use_tax then
    v_mal := format('la cuenta %s (%s) es la de use tax', v_cd.codigo, v_cd.nombre);
  end if;
  if v_mal is not null then
    return fn_puente_plan_no('pendiente', 'cuenta', format('La regla de la categoría «%s» apunta mal: %s.', v_cat, v_mal), v_firma, v_doc);
  end if;

  -- La forma de pago → la cuenta del haber (y con quién, y qué partida abre).
  if v_met is null then
    -- Sin forma de pago: la trae la lectura, y un total puesto a mano (✎, o
    -- una compra anotada a mano) no la tiene. Se deriva, y la procedencia
    -- dice de dónde:
    --   · si trae los 4 últimos de una tarjeta dada de alta, se pagó con
    --     ella: el papel lo dice. Nunca a la cuenta del proveedor, o cuando
    --     llegue el statement de la tarjeta ese cargo entraría otra vez;
    --   · si trae unos 4 últimos que no son de ninguna tarjeta, espera con
    --     la pregunta;
    --   · si no trae ninguno, a la cuenta abierta de su proveedor solo si
    --     sus términos dicen crédito (f03, «o derivada de
    --     proveedores.terminos»; fn_puente_terminos_a_cuenta). Si no,
    --     espera con el SQL exacto para escribirla.
    if v_u4 is not null and length(v_u4) = 4 then
      select * into v_t from tarjetas where ultimos4 = v_u4;
    end if;
    if v_t.ultimos4 is not null then
      v_forma  := 'tarjeta';
      v_reglas := v_reglas || jsonb_build_object('metodo_pago', jsonb_build_object(
                    'derivada_de', 'recibos.ultimos4', 'forma', 'tarjeta', 'ultimos4', v_u4));
      v_notas  := v_notas || to_jsonb(format('Sin forma de pago en el recibo, pero trae los últimos 4 de la tarjeta %s (%s): se '
                                             'pagó con ella. Si se pagó de otra forma, escríbela (update recibos set metodo_pago = '
                                             '''…'' where id = %s;) y el libro lo corrige solo.', v_u4, v_t.titular, r.id));
    elsif v_u4raw is not null then
      return fn_puente_plan_no('pendiente', 'metodo_pago',
        format('Sin forma de pago, y la lectura trajo «%s» como los últimos 4 de una tarjeta que no está dada de alta: ¿se pagó con '
               'ella? Dala de alta (select fn_tarjeta_alta(%L, cuenta, titular);) y entra sola; si no, corrige los últimos 4 o '
               'escribe la forma de pago (update recibos set metodo_pago = ''…'' where id = %s;). No va a la cuenta de su '
               'proveedor: el papel dice que se pagó con tarjeta.', v_u4raw, coalesce(v_u4, v_u4raw), r.id), v_firma, v_doc);
    else
      if v_prov is not null then
        select p.* into v_pr from proveedores_alias a join proveedores p on p.id = a.proveedor_id where a.alias = v_prov;
      end if;
      if v_pr.id is null or not fn_puente_terminos_a_cuenta(v_pr.terminos)
         or (not v_pr.activo and (v_vivo.procedencia->'reglas'->'proveedor'->>'id') is distinct from v_pr.id::text) then
        return fn_puente_plan_no('pendiente', 'metodo_pago',
          format('Sin forma de pago (metodo_pago vacío): la trae la lectura del recibo, y un total puesto a mano (✎, o una compra '
                 'anotada a mano) no la tiene; la app todavía no tiene dónde escribirla (parche de f05). Escríbela en el SQL Editor '
                 'con un texto del mapeo confirmado (select metodo_pago, forma from mapeo_metodo_pago where confirmado_el is not null '
                 'order by forma;), por ejemplo: update recibos set metodo_pago = ''tarjeta'', ultimos4 = ''NNNN'' where id = %s; '
                 '(con tarjeta) o update recibos set metodo_pago = ''cheque'' where id = %s;.%s', r.id, r.id,
                 case when v_pr.id is not null and not v_pr.activo
                        then format(' (Su proveedor, %s, está inactivo.)', v_pr.nombre)
                      when v_pr.id is not null and nullif(btrim(v_pr.terminos), '') is not null
                        then format(' (Su proveedor, %s, tiene términos «%s»: no dicen crédito (Net 30, 30 días, EOM, a cuenta…), y '
                                    'un recibo sin forma de pago no se le carga a cuenta. Si sí le compras a crédito, escribe sus '
                                    'términos: update proveedores set terminos = ''Net 30'' where id = %L;)', v_pr.nombre,
                                    v_pr.terminos, v_pr.id)
                      when v_pr.id is not null
                        then format(' (Su proveedor, %s, no tiene términos: con términos de crédito iría a su cuenta sola.)',
                                    v_pr.nombre)
                      when v_prov is not null
                        then format(' (Si es a la cuenta de «%s», dalo de alta con sus términos, select fn_proveedor_alta(%L, '
                                    '''Net 30'');, y entra a su cuenta solo.)', r.proveedor, btrim(r.proveedor))
                      else '' end), v_firma, v_doc);
      end if;
      v_forma  := 'cuenta_proveedor';
      v_reglas := v_reglas || jsonb_build_object('metodo_pago', jsonb_build_object(
                    'derivada_de', 'proveedores.terminos', 'forma', 'cuenta_proveedor', 'proveedor', v_pr.nombre,
                    'terminos', v_pr.terminos));
      v_notas  := v_notas || to_jsonb(format('Sin forma de pago en el recibo: va a la cuenta de %s porque sus términos dicen crédito '
                                             '(%s). Si se pagó de otra forma, escríbela (update recibos set metodo_pago = ''…'' where '
                                             'id = %s;) y el libro lo corrige solo.', v_pr.nombre, v_pr.terminos, r.id));
    end if;
  else
    select * into v_mm from mapeo_metodo_pago where metodo_pago = v_met;
    if not found then
      return fn_puente_plan_no('pendiente', 'metodo_pago',
        format('La forma de pago «%s» no está en el mapeo: dile cuál es con select fn_mapeo_metodo_pago(%L, forma[, cuenta]);.',
               r.metodo_pago, v_met), v_firma, v_doc);
    end if;
    if v_mm.confirmado_el is null then
      return fn_puente_plan_no('pendiente', 'metodo_pago_borrador',
        format('La regla de la forma de pago «%s» (→ %s) está en borrador: confírmala con select fn_mapeo_confirmar(''metodo_pago'', '
               '%L);.', v_met, v_mm.forma, v_met), v_firma, v_doc);
    end if;
    v_forma  := v_mm.forma;
    v_reglas := v_reglas || jsonb_build_object('metodo_pago', to_jsonb(v_mm));
  end if;

  if v_forma = 'tarjeta' then
    if v_u4raw is null then
      return fn_puente_plan_no('pendiente', 'tarjeta',
        format('Pagado con tarjeta, pero la lectura no trajo sus últimos 4: escríbelos en el recibo (en el SQL Editor: update recibos '
               'set ultimos4 = ''NNNN'' where id = %s;).', r.id), v_firma, v_doc);
    end if;
    if v_u4 is null or length(v_u4) <> 4 then
      return fn_puente_plan_no('pendiente', 'tarjeta',
        format('La lectura trajo «%s» como los últimos 4 de la tarjeta, y no son 4 dígitos: corrígelo en el recibo (en el SQL '
               'Editor: update recibos set ultimos4 = ''NNNN'' where id = %s;).', v_u4raw, r.id), v_firma, v_doc);
    end if;
    select * into v_t from tarjetas where ultimos4 = v_u4;
    if not found then
      return fn_puente_plan_no('pendiente', 'tarjeta',
        format('La tarjeta terminada en %s no está dada de alta: select fn_tarjeta_alta(%L, cuenta, titular);.', v_u4, v_u4),
        v_firma, v_doc);
    end if;
    if not v_t.activa then
      -- Inactiva frena lo NUEVO. Un recibo que ya estaba cargado a ella (un
      -- cargo que sigue en su statement) se le sigue cargando al corregirlo.
      if (v_vivo.procedencia->'reglas'->'tarjeta'->>'ultimos4') is distinct from v_u4 then
        return fn_puente_plan_no('pendiente', 'tarjeta',
          format('La tarjeta terminada en %s está inactiva: un recibo nuevo no se le carga. Si el recibo sí es de ella, '
                 'reactívala (select fn_tarjeta_alta(%L, cuenta, titular);); si es de otra, corrige sus últimos 4.', v_u4, v_u4),
          v_firma, v_doc);
      end if;
      v_notas := v_notas || to_jsonb(format('La tarjeta %s está inactiva: se le sigue cargando porque este recibo ya estaba '
                                            'cargado a ella (asiento %s).', v_u4, v_vivo.numero));
    end if;
    v_haber  := v_t.cuenta;
    v_reglas := v_reglas || jsonb_build_object('tarjeta', to_jsonb(v_t));
    if v_haber = fn_puente_cuenta_de('reembolso_empleado') then
      v_ter_tipo := 'empleado';
      v_ter_id   := v_t.empleado_id::text;
    end if;
  elsif v_forma = 'cuenta_proveedor' then
    if v_pr.id is null then
      if v_prov is null then
        return fn_puente_plan_no('pendiente', 'proveedor',
          'A cuenta del proveedor, pero el recibo no dice cuál: escríbelo con ✎.', v_firma, v_doc);
      end if;
      select p.* into v_pr from proveedores_alias a join proveedores p on p.id = a.proveedor_id where a.alias = v_prov;
      if not found then
        return fn_puente_plan_no('pendiente', 'proveedor',
          format('El proveedor «%s» no está dado de alta (o no con ese nombre): select fn_proveedor_alta(%L, ''Net 30''); (con sus '
                 'términos), o si es otro nombre de uno que ya está: select fn_proveedor_alias((select id from proveedores where '
                 'nombre = ''…''), %L);.', r.proveedor, btrim(r.proveedor), v_prov), v_firma, v_doc);
      end if;
    end if;
    if not v_pr.activo then
      -- Inactivo frena lo NUEVO. Su deuda de antes sigue viva: un recibo que
      -- ya se le cargó se le sigue cargando al corregirlo (la foto, la obra).
      if (v_vivo.procedencia->'reglas'->'proveedor'->>'id') is distinct from v_pr.id::text then
        return fn_puente_plan_no('pendiente', 'proveedor',
          format('El proveedor %s está inactivo: un recibo nuevo no se le carga a cuenta. Si sí se le debe, reactívalo (en el SQL '
                 'Editor: update proveedores set activo = true where id = ''%s'';).', v_pr.nombre, v_pr.id), v_firma, v_doc);
      end if;
      v_notas := v_notas || to_jsonb(format('El proveedor %s está inactivo: se le sigue cargando porque este recibo ya era suyo '
                                            '(asiento %s).', v_pr.nombre, v_vivo.numero));
    end if;
    v_haber    := fn_puente_cuenta_de('cxp');
    v_ter_tipo := 'proveedor';
    v_ter_id   := v_pr.id::text;
    v_reglas   := v_reglas || jsonb_build_object('proveedor', jsonb_build_object('id', v_pr.id, 'nombre', v_pr.nombre,
                                                                                 'terminos', v_pr.terminos));
  elsif v_forma in ('banco', 'efectivo') then
    if v_mm.cuenta is null then
      return fn_puente_plan_no('pendiente', 'efectivo',
        format('Pagado en efectivo («%s»): el mapeo no dice de dónde salió el efectivo; dale su cuenta con select '
               'fn_mapeo_metodo_pago(%L, ''efectivo'', cuenta);.', r.metodo_pago, v_met), v_firma, v_doc);
    end if;
    v_haber := v_mm.cuenta;
  else -- reembolso: lo pagó de su bolsillo quien subió el recibo
    if r.autor_id is null then
      return fn_puente_plan_no('pendiente', 'reembolso',
        'Reembolso, pero el recibo no dice quién lo pagó (no tiene autor).', v_firma, v_doc);
    end if;
    if exists (select 1 from perfiles p where p.id = r.autor_id and p.rol = 'dueno') then
      v_haber := fn_puente_cuenta_de('reembolso_dueno');
    else
      v_haber := fn_puente_cuenta_de('reembolso_empleado');
    end if;
  end if;
  -- Un reembolso a empleado es a nombre de alguien (el de la tarjeta, o
  -- quien subió el recibo); y todo lo que se le debe a alguien abre una
  -- partida: la de este recibo.
  if v_haber = fn_puente_cuenta_de('reembolso_empleado') and v_ter_tipo is null then
    if r.autor_id is null then
      return fn_puente_plan_no('pendiente', 'reembolso', 'Reembolso a un empleado, pero no se sabe a cuál.', v_firma, v_doc);
    end if;
    v_ter_tipo := 'empleado';
    v_ter_id   := r.autor_id::text;
  end if;
  v_partida := v_haber in (fn_puente_cuenta_de('cxp'), fn_puente_cuenta_de('reembolso_empleado'),
                           fn_puente_cuenta_de('reembolso_dueno'));
  v_mal := fn_puente_cuenta_mal(v_haber);
  if v_mal is null and v_haber = v_use_tax then
    v_mal := 'un recibo nunca va a use tax: el impuesto del ticket es costo';
  end if;
  if v_mal is not null then
    return fn_puente_plan_no('pendiente', 'cuenta',
      format('La forma de pago «%s» apunta mal: %s.', coalesce(v_met, v_forma), v_mal), v_firma, v_doc);
  end if;

  -- Las dos líneas.
  v_memo := concat_ws(' · ', 'Recibo ' || r.id, nullif(btrim(r.proveedor), ''), '#' || nullif(btrim(r.num_recibo), ''));
  if v_obra_id is not null and v_cd.regla_obra <> 'prohibida' then
    v_ldebe := jsonb_strip_nulls(jsonb_build_object(
      'cuenta', v_debe, 'monto', v_total::text, 'proyecto_id', v_obra_id, 'co', nullif(btrim(r.co), ''),
      'cost_code', case when v_cd.regla_cost_code <> 'prohibida' then v_cc end, 'memo', v_memo));
  else
    v_ldebe := jsonb_build_object('cuenta', v_debe, 'monto', v_total::text,
                                  'memo', v_memo || coalesce(' · obra ' || v_obra_id, ''));
    if v_obra_id is not null then
      v_notas := v_notas || to_jsonb(format('La cuenta %s (%s) no va por obra: la obra %s queda en la nota de la línea.',
                                            v_cd.codigo, v_cd.nombre, v_obra_id));
    end if;
  end if;
  v_lhaber := jsonb_strip_nulls(jsonb_build_object(
    'cuenta', v_haber, 'monto', (-v_total)::text, 'tercero_tipo', v_ter_tipo, 'tercero_id', v_ter_id,
    'partida_tabla', case when v_partida then 'recibos' end, 'partida_id', case when v_partida then r.id::text end,
    'memo', v_memo));

  return jsonb_build_object(
    'accion', 'postear', 'firma', v_firma, 'documento', v_doc, 'fecha_documento', v_fecha,
    'asiento', jsonb_strip_nulls(jsonb_build_object(
      'descripcion', concat_ws(' · ', 'Recibo ' || r.id, coalesce(nullif(btrim(r.proveedor), ''), 'sin proveedor'),
                               '#' || nullif(btrim(r.num_recibo), ''), v_obra.nombre),
      'lineas', jsonb_build_array(v_ldebe, v_lhaber),
      'origen_tabla', 'recibos', 'origen_id', r.id::text,
      'documento_ruta', v_ruta,
      'procedencia', jsonb_build_object(
        'funcion', 'fn_puente_recibo',
        'reglas', v_reglas,
        'impuesto', v_impuesto,
        'papel', jsonb_strip_nulls(jsonb_build_object('num_recibo', r.num_recibo, 'subtotal', r.subtotal, 'tax', r.tax,
                                                      'ruta', r.ruta, 'estado', r.estado, 'creado', r.creado, 'notas', r.notas)),
        'notas', v_notas))))
    || case when v_aviso is not null then jsonb_build_object('aviso', v_aviso) else '{}'::jsonb end;
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_puente_recibo_plan(bigint) from public, anon, authenticated, service_role;
$mx_l23$;

  v_paso := 'fn_puente_no_se_borra(text,text,text)';
  execute $mx_l23$
create or replace function public.fn_puente_no_se_borra(p_tabla text, p_id text, p_anular text)
returns text
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v_libro text := fn_puente_en_libro(p_tabla, p_id);
  v_vivo  asientos;
  v_aper  jsonb;
  v_papel text := case p_tabla when 'recibos' then 'Este recibo' else 'Este trabajo externo' end;
  v_banco jsonb;
begin
  -- (20-dic-2026, C-F43) El gasto de Operaciones sin foto que entró al libro
  -- por el cargo de su banco: el asiento del banco lo nombra (no como origen
  -- ni como partida: en su procedencia), y es el rastro de ese gasto.
  if p_tabla = 'recibos' and p_id ~ '^-?[0-9]{1,18}$' then
    v_banco := fn_puente_recibo_en_banco(p_id::bigint);
    if v_banco is not null then
      return format('%s ya está en el libro contable por el cargo de su banco (asiento %s): no se borra. Si ese gasto no va, '
                    'deshaz antes el registro de ese cargo (en la Bandeja o en Banco).', v_papel,
                    (select string_agg(x->>'numero', ', ' order by x->>'numero') from jsonb_array_elements(v_banco) x));
    end if;
  end if;
  if v_libro is null then
    return null;
  end if;
  v_vivo := fn_puente_vivo(p_tabla, p_id);
  if v_vivo.id is not null then
    return format('%s ya está en el libro contable (%s): no se borra. %s', v_papel, v_libro, p_anular);
  end if;
  v_aper := fn_puente_en_apertura(p_tabla, p_id);
  if v_aper is not null then
    return format('%s está en la apertura (%s) como deuda con %s por %s: no se borra, y ponerlo en 0 no toca la apertura. Si '
                  'está repetido o ya no se debe, se corrige la apertura con un ajuste (tipo ajuste_cpa, afecta_periodo = ''%s'') '
                  'contra su partida %s/%s.', v_papel, v_aper->>'asientos', v_aper->>'a_quien',
                  abs((v_aper->>'saldo')::numeric), v_aper->>'apertura', p_tabla, p_id);
  end if;
  if exists (select 1 from asientos a where a.origen_tabla = p_tabla and a.origen_id = p_id) then
    if p_tabla = 'recibos'
       and exists (select 1 from recibos r where r.id = p_id::bigint and r.estado is distinct from 'anulado') then
      return format('%s estuvo en el libro contable (%s, ya reversado): es el rastro de esos asientos y no se borra. En el libro ya '
                    'no suma nada. Para quitarlo también de las listas de la app («📥 Por completar», el gasto de la obra), '
                    'anúlalo: select fn_recibo_anular(%s, ''motivo''); (desde Contabilidad cuando esté). El libro no cambia.',
                    v_papel, v_libro, p_id);
    end if;
    return format('%s estuvo en el libro contable (%s, ya reversado): es el rastro de esos asientos y no se borra. Ya no suma '
                  'nada: no hace falta hacer más.', v_papel, v_libro);
  end if;
  return format('%s está en el libro contable porque otro asiento lo nombra (%s): no se borra, y ponerlo en 0 no toca ese '
                'asiento. Si está mal, se corrige ese asiento.', v_papel, v_libro);
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_puente_no_se_borra(text, text, text) from public, anon, authenticated, service_role;
$mx_l23$;

  v_paso := 'fn_puentes_verificar()';
  execute $mx_l23$
create or replace function public.fn_puentes_verificar()
returns table (control text, ok boolean, detalle jsonb)
language plpgsql
stable
security definer
set search_path = public, pg_temp
as $$
declare
  v_malos jsonb;
  v_mas   jsonb;
  v_n     jsonb;
  v_corte date := fn_puente_corte();
begin
  perform fn_puente_exigir_dueno();

  -- triggers
  select coalesce(jsonb_agg(jsonb_build_object('tabla', e.tabla, 'trigger', e.nombre,
                                               'estado', coalesce(t.tgenabled::text, 'NO EXISTE'))), '[]'::jsonb)
    into v_malos
    from (values ('recibos',                 'trg_puente_recibos_guarda',                'fn_puente_recibos_guarda'),
                 ('recibos',                 'trg_puente_recibos_despues',               'fn_puente_recibos_despues'),
                 ('facturas',                'trg_puente_facturas_guarda',               'fn_puente_facturas_guarda'),
                 ('facturas',                'trg_puente_facturas_despues',              'fn_puente_facturas_despues'),
                 ('trabajos_externos',       'trg_puente_externos_guarda',               'fn_puente_externos_guarda'),
                 ('trabajos_externos',       'trg_puente_externos_despues',              'fn_puente_externos_despues'),
                 ('horas',                   'trg_puente_horas_guarda',                  'fn_puente_horas_guarda'),
                 ('proyectos',               'trg_puente_proyectos_guarda',              'fn_puente_proyectos_guarda'),
                 ('cobros',                  'trg_puente_cobros_guarda',                 'fn_puente_papeles_guarda'),
                 ('cobros',                  'trg_puente_cobros_sin_truncate',           'fn_puente_papeles_guarda'),
                 ('aplicaciones_cobro',      'trg_puente_aplicaciones_guarda',           'fn_puente_papeles_guarda'),
                 ('aplicaciones_cobro',      'trg_puente_aplicaciones_sin_truncate',     'fn_puente_papeles_guarda'),
                 ('notas_credito',           'trg_puente_notas_credito_guarda',          'fn_puente_papeles_guarda'),
                 ('notas_credito',           'trg_puente_notas_credito_sin_truncate',    'fn_puente_papeles_guarda'),
                 ('cobros_devoluciones',     'trg_puente_devoluciones_guarda',           'fn_puente_papeles_guarda'),
                 ('cobros_devoluciones',     'trg_puente_devoluciones_sin_truncate',     'fn_puente_papeles_guarda'),
                 ('asiento_lineas',          'trg_puente_lineas_partida',                'fn_puente_lineas_partida'),
                 ('periodos',                'trg_puente_periodos_devengo',              'fn_puente_periodos_devengo'),
                 ('asientos',                'trg_puente_asientos_jornal',               'fn_puente_asientos_jornal'),
                 ('puente_reglas_historial', 'trg_puente_reglas_historial_guarda',       'fn_puente_papeles_guarda'),
                 ('puente_reglas_historial', 'trg_puente_reglas_historial_sin_truncate', 'fn_puente_papeles_guarda'),
                 ('horas_aprobaciones',      'trg_puente_horas_aprobaciones_guarda',     'fn_puente_papeles_guarda'),
                 ('horas_aprobaciones',      'trg_puente_horas_aprobaciones_sin_truncate', 'fn_puente_papeles_guarda'),
                 ('puente_revisados',        'trg_puente_revisados_guarda',              'fn_puente_papeles_guarda'),
                 ('puente_revisados',        'trg_puente_revisados_sin_truncate',        'fn_puente_papeles_guarda'),
                 ('puente_en_banco',         'trg_puente_en_banco_guarda',               'fn_puente_en_banco_guarda'),
                 ('puente_en_banco',         'trg_puente_en_banco_sin_truncate',         'fn_puente_en_banco_guarda'),
                 ('mapeo_categoria_recibo',  'trg_puente_mapeo_categoria_guarda',        'fn_puente_reglas_guarda'),
                 ('mapeo_categoria_recibo',  'trg_puente_mapeo_categoria_historial',     'fn_puente_reglas_historial'),
                 ('mapeo_metodo_pago',       'trg_puente_mapeo_metodo_pago_guarda',      'fn_puente_reglas_guarda'),
                 ('mapeo_metodo_pago',       'trg_puente_mapeo_metodo_pago_historial',   'fn_puente_reglas_historial'),
                 ('mapeo_tipo_proyecto',     'trg_puente_mapeo_tipo_proyecto_guarda',    'fn_puente_reglas_guarda'),
                 ('mapeo_tipo_proyecto',     'trg_puente_mapeo_tipo_proyecto_historial', 'fn_puente_reglas_historial'),
                 ('tarjetas',                'trg_puente_tarjetas_guarda',               'fn_puente_reglas_guarda'),
                 ('tarjetas',                'trg_puente_tarjetas_historial',            'fn_puente_reglas_historial'),
                 ('puente_cuentas',          'trg_puente_cuentas_guarda',                'fn_puente_reglas_guarda'),
                 ('puente_cuentas',          'trg_puente_cuentas_historial',             'fn_puente_reglas_historial'),
                 ('proveedores',             'trg_puente_proveedores_guarda',            'fn_puente_reglas_guarda'),
                 ('proveedores',             'trg_puente_proveedores_historial',         'fn_puente_reglas_historial'),
                 ('proveedores',             'trg_puente_proveedores_borrar',            'fn_puente_proveedores_borrar'),
                 ('proveedores_alias',       'trg_puente_proveedores_alias_historial',   'fn_puente_reglas_historial'))
         as e(tabla, nombre, funcion)
    left join pg_trigger t
           on t.tgrelid = to_regclass('public.' || e.tabla) and t.tgname = e.nombre and not t.tgisinternal
   where t.oid is null
      or t.tgenabled not in ('O', 'A')
      or t.tgfoid is distinct from to_regprocedure('public.' || e.funcion || '()')::oid;
  -- Los dos triggers de la app que este archivo rehace, si existen: el de
  -- materiales solo con la obra, las notas y el estado; el de correcciones
  -- de horas, con su condición (no corre cuando solo cambia la aprobación).
  select coalesce(jsonb_agg(s.falla), '[]'::jsonb) into v_mas
    from (select format('recibos.trg_recibo_marca_material corre con cualquier cambio del recibo (%s): la escritura del puente '
                        'volvería a marcar materiales. Vuelve a pegar c3-puentes.sql.', pg_get_triggerdef(t.oid)) as falla
            from pg_trigger t
           where t.tgrelid = 'public.recibos'::regclass and t.tgname = 'trg_recibo_marca_material' and not t.tgisinternal
             and coalesce((select array_agg(a.attname::text order by a.attname) from pg_attribute a
                            where a.attrelid = t.tgrelid and a.attnum = any (t.tgattr)), '{}')
                 is distinct from array['estado', 'notas', 'proyecto_id']
          union all
          select 'horas.trg_guarda_correccion corre también cuando solo cambia la aprobación: aprobar desde el SQL Editor chocaría '
                 'con ella y gastaría el permiso de corrección de un trabajador. Vuelve a pegar c3-puentes.sql.'
            from pg_trigger t
           where t.tgrelid = 'public.horas'::regclass and t.tgname = 'trg_guarda_correccion' and not t.tgisinternal
             and t.tgqual is null) s;
  control := 'triggers';
  ok      := jsonb_array_length(v_malos) = 0 and jsonb_array_length(v_mas) = 0;
  detalle := jsonb_build_object('fallan', v_malos, 'triggers_de_la_app', v_mas);
  return next;

  -- documentos
  with papeles as (
         select 'recibos'::text as tabla, r.id::text as id, r.contabilizado_en from recibos r
         union all select 'facturas', f.id::text, f.contabilizado_en from facturas f
         union all select 'trabajos_externos', x.id::text, x.contabilizado_en from trabajos_externos x
         union all select 'cobros', c.id::text, c.contabilizado_en from cobros c
         union all select 'aplicaciones_cobro', a.id::text, a.contabilizado_en from aplicaciones_cobro a where a.desde_anticipo
         union all select 'notas_credito', n.id::text, n.contabilizado_en from notas_credito n
         union all select 'cobros_devoluciones', d.id::text, d.contabilizado_en from cobros_devoluciones d
       ),
       vivos as (
         select a.origen_tabla as tabla, a.origen_id as id, a.id as asiento, a.numero, a.procedencia->>'firma' as firma
           from asientos a
          where a.camino = 'puente'
            and a.origen_tabla in ('recibos', 'facturas', 'trabajos_externos', 'cobros', 'aplicaciones_cobro', 'notas_credito',
                                   'cobros_devoluciones')
            and not exists (select 1 from asientos r where r.reversa_a = a.id and r.camino = 'reverso')
       )
  select coalesce(jsonb_agg(s.falla order by s.falla), '[]'::jsonb) into v_malos
    from (select format('%s %s apunta a %s y su asiento vivo es %s', p.tabla, p.id, coalesce(p.contabilizado_en::text, '(nada)'),
                        coalesce(v.numero, '(ninguno)')) as falla
            from papeles p
            left join vivos v on v.tabla = p.tabla and v.id = p.id
           where p.contabilizado_en is distinct from v.asiento
          union all
          select format('el asiento %s es de %s %s, que ya no existe', v.numero, v.tabla, v.id)
            from vivos v
           where not exists (select 1 from papeles p where p.tabla = v.tabla and p.id = v.id)
          union all
          -- (Si el puente lo retuvo —el papel cambió y hoy no se puede
          -- volver a contabilizar—, lo dice: primero se arregla lo que dice
          -- la bandeja.)
          select case when d.codigo is not null and d.estado = 'contabilizado'
                      then format('%s %s cambió y su asiento %s se quedó como estaba: el papel de hoy no se puede contabilizar (%s). '
                                  'Se arregla lo que dice la bandeja y fn_puentes_correr() lo pone al día', v.tabla, v.id, v.numero,
                                  d.codigo)
                      else format('%s %s cambió por debajo de su puente (su firma de hoy no es la de %s): fn_puentes_correr() lo pone '
                                  'al día', v.tabla, v.id, v.numero) end
            from vivos v
            left join puente_documentos d on d.tabla = v.tabla and d.documento_id = v.id
           -- (Los recibos, por su firma sola: planear cada recibo del libro,
           -- con su búsqueda de duplicados, tardaba más que el tope de la API
           -- con unos miles. Y con fn_puente_recibo_doc aquí mismo, no por
           -- fn_puente_recibo_firma: así lo que llama se planea una vez por
           -- consulta y no una por recibo; con 4.000 recibos, de 5,9 s a
           -- 0,4 s.)
           where v.tabla in ('recibos', 'trabajos_externos', 'facturas')
             and v.firma is distinct from (case v.tabla
                                             when 'recibos'
                                             then (select md5(fn_puente_recibo_doc(r)::text) from recibos r
                                                    where r.id = v.id::bigint)
                                             when 'trabajos_externos' then fn_puente_externo_plan(v.id::bigint)->>'firma'
                                             else fn_puente_factura_plan(v.id::bigint)->>'firma' end)
          limit 50) s;
  control := 'documentos';
  ok      := jsonb_array_length(v_malos) = 0;
  detalle := jsonb_build_object('fallan', v_malos);
  return next;

  -- sin_evaluar
  select coalesce(jsonb_agg(s.papel order by s.papel), '[]'::jsonb) into v_malos
    from (select 'recibos ' || r.id as papel from recibos r
           where (coalesce(r.fecha, fn_fecha_miami(r.creado)) >= v_corte or (r.creado at time zone 'America/New_York')::date >= v_corte)
             and not exists (select 1 from puente_documentos d where d.tabla = 'recibos' and d.documento_id = r.id::text)
          union all
          select 'facturas ' || f.id from facturas f
           where (f.fecha is null or f.fecha >= v_corte)
             and not exists (select 1 from puente_documentos d where d.tabla = 'facturas' and d.documento_id = f.id::text)
          union all
          select 'trabajos_externos ' || x.id from trabajos_externos x
           where (coalesce(x.fecha, fn_fecha_miami(x.creado)) >= v_corte or (x.creado at time zone 'America/New_York')::date >= v_corte)
             and not exists (select 1 from puente_documentos d where d.tabla = 'trabajos_externos' and d.documento_id = x.id::text)
          limit 50) s;
  control := 'sin_evaluar';
  ok      := jsonb_array_length(v_malos) = 0;
  detalle := jsonb_build_object('papeles', v_malos,
                                'arreglo', case when jsonb_array_length(v_malos) > 0 then 'select fn_puentes_correr();' end);
  return next;

  -- bandeja
  select coalesce(jsonb_object_agg(x.estado, x.n), '{}'::jsonb) into v_n
    from (select case when d.estado = 'contabilizado' and d.codigo is not null then 'aviso' else d.estado end as estado,
                 count(*) as n
            from puente_documentos d
           group by 1) x;
  control := 'bandeja';
  ok      := coalesce((v_n->>'error')::int, 0) = 0;
  detalle := jsonb_build_object('por_estado', v_n,
                                'errores', (select coalesce(jsonb_agg(jsonb_build_object('papel', d.tabla || ' ' || d.documento_id,
                                                                                         'codigo', d.codigo, 'motivo', d.motivo)),
                                                            '[]'::jsonb)
                                              from (select * from puente_documentos where estado = 'error' limit 20) d));
  return next;

  -- reglas
  select coalesce(jsonb_agg(s.falla order by s.falla), '[]'::jsonb) into v_malos
    from (select format('categoría «%s» → %s: %s', m.categoria, m.cuenta, fn_puente_cuenta_gasto_mal(m.cuenta)) as falla
            from mapeo_categoria_recibo m where m.confirmado_el is not null and fn_puente_cuenta_gasto_mal(m.cuenta) is not null
          union all
          select format('categoría «%s», sin obra → %s: %s', m.categoria, m.cuenta_sin_obra,
                        coalesce(fn_puente_cuenta_gasto_mal(m.cuenta_sin_obra), 'exige obra'))
            from mapeo_categoria_recibo m
            left join cuentas c on c.codigo = m.cuenta_sin_obra
           where m.confirmado_el is not null and m.cuenta_sin_obra is not null
             and (fn_puente_cuenta_gasto_mal(m.cuenta_sin_obra) is not null or c.regla_obra = 'obligatoria')
          union all
          select format('forma de pago «%s» → %s: es la cuenta del puente «%s», no de donde sale un pago', m.metodo_pago, m.cuenta, pc.rol)
            from mapeo_metodo_pago m
            join puente_cuentas pc on pc.cuenta = m.cuenta and pc.rol not in ('banco', 'reembolso_dueno', 'reembolso_empleado')
           where m.confirmado_el is not null
          union all
          select format('tarjeta %s → %s: es la cuenta del puente «%s», no la de una tarjeta', t.ultimos4, t.cuenta, pc.rol)
            from tarjetas t
            join puente_cuentas pc on pc.cuenta = t.cuenta and pc.rol not in ('banco', 'reembolso_dueno', 'reembolso_empleado')
           where t.activa
          union all
          select format('la cuenta %s es de dos papeles del puente («%s» y «%s»): cada uno tiene la suya', a.cuenta, a.rol, b.rol)
            from puente_cuentas a
            join puente_cuentas b on b.cuenta = a.cuenta and b.rol > a.rol
          union all
          select format('forma de pago «%s» → %s: %s', m.metodo_pago, m.cuenta, fn_puente_cuenta_mal(m.cuenta))
            from mapeo_metodo_pago m where m.confirmado_el is not null and m.cuenta is not null and fn_puente_cuenta_mal(m.cuenta) is not null
          union all
          select format('tipo de obra «%s» → %s: %s', m.tipo, m.cuenta, fn_puente_cuenta_mal(m.cuenta))
            from mapeo_tipo_proyecto m where m.confirmado_el is not null and fn_puente_cuenta_mal(m.cuenta) is not null
          union all
          -- (De donde sale un pago: un banco, una tarjeta o el bolsillo de
          -- alguien; nunca un pasivo de nómina, que concilia el 941 y el
          -- RT-6, ni un préstamo: fn_puente_cuenta_pago_mal.)
          select format('forma de pago «%s» (%s) → %s: %s', m.metodo_pago, m.forma, m.cuenta,
                        fn_puente_cuenta_pago_mal(m.forma, m.cuenta))
            from mapeo_metodo_pago m
           where m.confirmado_el is not null and m.cuenta is not null and fn_puente_cuenta_mal(m.cuenta) is null
             and fn_puente_cuenta_pago_mal(m.forma, m.cuenta) is not null
          union all
          select format('tarjeta %s → %s: %s', t.ultimos4, t.cuenta, fn_puente_cuenta_mal(t.cuenta))
            from tarjetas t where t.activa and fn_puente_cuenta_mal(t.cuenta) is not null
          union all
          select format('tarjeta %s → %s: %s', t.ultimos4, t.cuenta, fn_puente_cuenta_pago_mal('tarjeta', t.cuenta))
            from tarjetas t
           where t.activa and fn_puente_cuenta_mal(t.cuenta) is null and fn_puente_cuenta_pago_mal('tarjeta', t.cuenta) is not null
          union all
          select format('cuenta del puente «%s» → %s: %s', pc.rol, pc.cuenta, fn_puente_cuenta_rol_mal(pc.rol, pc.cuenta))
            from puente_cuentas pc where fn_puente_cuenta_rol_mal(pc.rol, pc.cuenta) is not null) s;
  control := 'reglas';
  ok      := jsonb_array_length(v_malos) = 0;
  detalle := jsonb_build_object(
    'mal', v_malos,
    'en_borrador', jsonb_build_object(
      'categoria',     (select count(*) from mapeo_categoria_recibo where confirmado_el is null),
      'metodo_pago',   (select count(*) from mapeo_metodo_pago where confirmado_el is null),
      'tipo_proyecto', (select count(*) from mapeo_tipo_proyecto where confirmado_el is null)),
    'nota', 'Una regla en borrador no postea: el papel espera en la bandeja hasta que Edgar la confirma (fn_mapeo_confirmar).');
  return next;

  -- use_tax
  select coalesce(jsonb_agg(a.numero order by a.cadena_pos), '[]'::jsonb) into v_malos
    from asientos a
   where a.origen_tabla = 'recibos'
     and exists (select 1 from asiento_lineas l where l.asiento_id = a.id and l.cuenta = fn_puente_cuenta_de('use_tax'));
  control := 'use_tax';
  ok      := jsonb_array_length(v_malos) = 0;
  detalle := jsonb_build_object('asientos_de_recibo_en_use_tax', v_malos);
  return next;

  -- mano_de_obra: la directa (5000, 5001) y su burden (el resto del bloque
  -- 50xx, c1). Un reverso vale siempre (es el espejo de uno que ya entró).
  -- Un ajuste_cpa, solo si es del CPA de verdad: el de un ejercicio
  -- ANTERIOR, o una reclasificación pura (todas sus líneas en costos y
  -- gastos, sin dinero ni pasivos). c2 no reserva la etiqueta para el CPA
  -- (cualquier asiento a mano que nombre un mes cerrado la lleva): unos
  -- sueldos pagados con cheque y marcados ajuste_cpa pasaban en verde.
  --   · directa: del journal (origen nomina…); y 5000, también del devengo
  --     estándar: el de fn_horas_devengar (camino puente, origen
  --     horas_devengo, reversible, solo 5000 contra 2210). Un asiento a
  --     mano marcado «reversible» no es el devengo: 5000 o 5001 pagados del
  --     banco salían en verde. 5001 (la parte de obra del sueldo de Edgar)
  --     solo del journal;
  --   · burden de obra (5010, por obra): solo por reparto desde sus bolsas
  --     (todas las otras líneas del asiento son del bloque 50xx);
  --   · bolsas sin obra (5011, 5015, 5019): entre ellas y con el de obra,
  --     desde el journal, desde 1410 (la prima de WC pagada por
  --     adelantado, c1) o contra una factura por pagar (2010, o 2050
  --     devengado: el ajuste de auditoría de WC). Pagado directo desde el
  --     banco o una tarjeta, no: los impuestos patronales llegan por el
  --     journal, y así no entran dos veces.
  select coalesce(jsonb_agg(distinct a.numero), '[]'::jsonb) into v_malos
    from asiento_lineas l
    join asientos a on a.id = l.asiento_id
    join cuentas c on c.codigo = l.cuenta
   where fn_puente_es_mano_de_obra(l.cuenta)
     and a.camino not in ('reverso', 'reverso_automatico')
     and not (a.tipo = 'ajuste_cpa'
              and (   exists (select 1 from periodos pa where pa.periodo = a.afecta_periodo and pa.anio < a.anio)
                   or not exists (select 1 from asiento_lineas m join cuentas cm on cm.codigo = m.cuenta
                                   where m.asiento_id = a.id and cm.tipo not in ('costo', 'gasto'))))
     and (   (l.cuenta = fn_puente_cuenta_de('mano_obra_oficial') and coalesce(a.origen_tabla, '') not like 'nomina%')
          or (l.cuenta = fn_puente_cuenta_de('mano_obra') and coalesce(a.origen_tabla, '') not like 'nomina%'
              and not (a.camino = 'puente' and coalesce(a.origen_tabla, '') = 'horas_devengo' and a.reversible
                       and not exists (select 1 from asiento_lineas m
                                        where m.asiento_id = a.id
                                          and m.cuenta not in (fn_puente_cuenta_de('mano_obra'),
                                                               fn_puente_cuenta_de('sueldos_devengados')))))
          or (l.cuenta not in (fn_puente_cuenta_de('mano_obra'), fn_puente_cuenta_de('mano_obra_oficial'))
              and c.regla_obra <> 'prohibida'
              and exists (select 1 from asiento_lineas m where m.asiento_id = a.id and not fn_puente_es_mano_de_obra(m.cuenta)))
          or (l.cuenta not in (fn_puente_cuenta_de('mano_obra'), fn_puente_cuenta_de('mano_obra_oficial'))
              and c.regla_obra = 'prohibida'
              and coalesce(a.origen_tabla, '') not like 'nomina%'
              and exists (select 1 from asiento_lineas m
                           where m.asiento_id = a.id and not fn_puente_es_mano_de_obra(m.cuenta)
                             and m.cuenta not in ('1410', '2050', fn_puente_cuenta_de('cxp')))));
  control := 'mano_de_obra';
  ok      := jsonb_array_length(v_malos) = 0;
  detalle := jsonb_build_object('asientos', v_malos,
                                'regla', 'La mano de obra directa solo entra por el journal de nómina (f11) o, la 5000, por el '
                                         'devengo estándar reversible de fn_horas_devengar (5000 contra 2210); 5001, solo por el '
                                         'journal. Un ajuste_cpa no la exime, salvo el de un ejercicio anterior o una '
                                         'reclasificación entre costos y gastos. El burden de obra (5010), solo por reparto '
                                         'desde sus bolsas (5011, 5015); las bolsas, desde el journal, desde 1410 (la prima de '
                                         'WC) o contra una factura por pagar (2010, 2050), nunca pagadas directo del banco.');
  return next;

  -- partidas: lo que el libro debe cumplir por partida, que la partida doble
  -- sola no ve (el libro cuadra igual).
  select coalesce(jsonb_agg(s.falla order by s.falla), '[]'::jsonb) into v_malos
    from (with fac as (
            select l.partida_id, l.cuenta, sum(l.monto) as saldo
              from asiento_lineas l
             where l.partida_tabla = 'facturas'
               and l.cuenta in (fn_puente_cuenta_de('cxc'), fn_puente_cuenta_de('retencion_cxc'))
             group by l.partida_id, l.cuenta)
          select format('la factura #%s tiene %s en %s: en negativo (se cobró de más, o su ingreso se reversó)',
                        coalesce(f.num, fac.partida_id), fac.saldo, fac.cuenta) as falla
            from fac left join facturas f on f.id::text = fac.partida_id
           where fac.saldo < 0
          union all
          -- (Por cuenta, no la suma: una retención reclasificada a 1110 deja
          -- 1110 en negativo y 1120 abierta, y la suma da cero.)
          select format('la factura #%s está anulada y tiene %s en %s', f.num, fac.saldo, fac.cuenta)
            from facturas f
            join fac on fac.partida_id = f.id::text
           where f.estado = 'anulada' and fac.saldo <> 0
          union all
          select format('el cobro %s (vigente, del %s) está aplicado a la factura anulada #%s', c.id, c.fecha, f.num)
            from aplicaciones_cobro ap
            join cobros c on c.id = ap.cobro_id
            join facturas f on f.id = ap.factura_id
           where c.estado = 'vigente' and f.estado = 'anulada'
             and not exists (select 1 from cobros_devoluciones dv where dv.cobro_id = c.id)
          union all
          -- Más por cobrar en el libro que el monto de la factura: está dos
          -- veces (la apertura y su puente, o un asiento a mano contra su
          -- partida), y así se le podía cobrar el doble.
          select format(case when f.contabilizado_en is null
                             then 'la factura #%s tiene %s por cobrar en el libro (1110 + 1120) y su monto es %s, y su puente no la '
                                  'puso en el libro: la trae así la apertura (o un asiento a mano); se corrige la apertura o el '
                                  'monto de la factura'
                             else 'la factura #%s tiene %s por cobrar en el libro (1110 + 1120) y su monto es %s: está dos veces' end,
                        f.num, sum(fac.saldo), round(f.monto, 2))
            from facturas f
            join fac on fac.partida_id = f.id::text
           where f.monto is not null
           group by f.id, f.num, f.monto, f.contabilizado_en
          having sum(fac.saldo) > round(f.monto, 2)
          union all
          -- Una partida, una obra: la de su factura (la guarda de las líneas
          -- ya lo exige; esto ve lo que entró antes).
          select format('la factura #%s tiene %s en %s con %s, y la factura es de la obra %s: la cuenta por cobrar por obra la '
                        'parte en dos. Reclasifícalo con un asiento a mano contra su partida', f.num, sum(l.monto), l.cuenta,
                        coalesce('la obra ' || l.proyecto_id, 'sin obra'), coalesce(f.proyecto_id, '(ninguna)'))
            from asiento_lineas l
            join facturas f on f.id::text = l.partida_id
           where l.partida_tabla = 'facturas'
             and l.cuenta in (fn_puente_cuenta_de('cxc'), fn_puente_cuenta_de('retencion_cxc'))
             and l.proyecto_id is distinct from f.proyecto_id
           group by f.num, l.cuenta, l.proyecto_id, f.proyecto_id
          having sum(l.monto) <> 0
          union all
          select format('el anticipo del cobro %s tiene %s en %s: saldo deudor (se aplicó más de lo que dejó)',
                        l.partida_id, sum(l.monto), l.cuenta)
            from asiento_lineas l
           where l.partida_tabla = 'cobros'
             and l.cuenta in (fn_puente_cuenta_de('cxc'), fn_puente_cuenta_de('retencion_cxc'))
           group by l.partida_id, l.cuenta
          having sum(l.monto) > 0
          union all
          select format('%s %s está dos veces en el libro: en la apertura (%s) y por su puente (%s). Se corrige la apertura con un '
                        'ajuste, o se rehace el papel.', p.tabla, p.id, fn_puente_en_apertura(p.tabla, p.id)->>'asientos', a.numero)
            from (select 'recibos'::text as tabla, r.id::text as id, r.contabilizado_en as asiento
                    from recibos r where r.contabilizado_en is not null
                  union all
                  select 'trabajos_externos', x.id::text, x.contabilizado_en
                    from trabajos_externos x where x.contabilizado_en is not null
                  union all
                  select 'facturas', f.id::text, f.contabilizado_en
                    from facturas f where f.contabilizado_en is not null) p
            join asientos a on a.id = p.asiento
           where fn_puente_en_apertura(p.tabla, p.id) is not null
          limit 50) s;
  control := 'partidas';
  ok      := jsonb_array_length(v_malos) = 0;
  detalle := jsonb_build_object('fallan', v_malos);
  return next;

  -- devengo: el estándar vivo de cada mes abierto, contra las horas
  -- aprobadas y sin pagar de hoy (las mismas cuentas que haría
  -- fn_horas_devengar). Si cuenta horas que una nómina ya pagó dentro del
  -- mes (13-nov-2026: la nómina llegó después del devengo), lo dice así, con
  -- cuántas y qué journal: están dos veces, y fn_horas_devengar lo pone al
  -- día. Lo mismo con las que pagó un JORNAL dentro del mes (14-nov-2026, la
  -- Fase 11c: el pago por Zelle repartido por horas; el devengo se pone al
  -- día solo al repartirlo o deshacerlo, y esto es lo que se ve si no pudo),
  -- con cuántas y qué asiento. Y si el mes tiene un journal de nómina que no
  -- dice qué horas pagó, el devengo cuenta dos veces lo que ese journal pagó
  -- (el 5000 del mes, journal más devengo, por encima de las horas): se
  -- deshace. Si los repartos de los jornales no se dejan leer, el devengo de
  -- un mes abierto no se puede comprobar, y se dice (con qué pegar). Un mes
  -- CERRADO con el doble dentro (el cierre ya no lo deja, pero pudo pasar
  -- antes) sigue en rojo: ya no se deshace con fn_horas_devengar, y el
  -- mensaje dice el ajuste; queda en verde cuando un asiento vivo lo corrige
  -- y lo nombra en su motivo (el número del devengo). Un mes cerrado cuyas
  -- horas cambiaron DESPUÉS de cerrarlo no pone el control en rojo (su
  -- devengo era el de entonces, y ya se reversó el día 1): se enseña en
  -- «cerrados_con_horas_cambiadas».
  -- (13-nov-2026, la revisión final de la Fase 11b) EL PLAN DE CADA MES SE
  -- CALCULA UNA VEZ (pv, materializada). Con el plan en una subconsulta sin
  -- materializar, la base lo volvía a calcular en cada sitio donde se
  -- nombraba; y desde el corte de la nómina se nombra dentro de la cuenta de
  -- las horas del documento del devengo: UNA VEZ POR CADA REPORTE DE HORAS
  -- DEVENGADO. El control tardaba (reportes del mes × lo que tarda un plan)
  -- por cada mes devengado alguna vez —siguen «vivos» para siempre—: medido
  -- en el banco con dos meses devengados de 1,440 reportes, 38 s (el tope de
  -- la API son 8), contra 0.1 s con el c3 de antes del corte; y con él se
  -- caían el control de los puentes, la fila del cierre que lo mira y la
  -- ronda. Así, 0.2 s. Lo vigila pruebas/conta/c3-nomina.sh (su escena del
  -- mes grande).
  -- (14-nov-2026) Y LAS HORAS DEL DEVENGO QUE YA TIENEN PAGO SE BUSCAN DE UNA
  -- PASADA (db): cada reporte del documento contra la lista de los pagados —
  -- por nómina y por jornal, que no se pisan— en una tabla hash, en vez de
  -- recorrer la lista entera por cada reporte (con un mes de 1,500 reportes
  -- devengados y otros 1,500 pagados por jornales eran 2 millones de
  -- comparaciones). Lo vigila pruebas/conta/c3-jornal.sh (su mes grande).
  with pv as materialized (
         select p.periodo, p.estado, v.id, v.numero, v.procedencia, fn_puente_devengo_plan(p.periodo) as plan
           from periodos p
           cross join lateral fn_puente_vivo('horas_devengo', p.periodo) v
          where p.tipo = 'mes' and v.id is not null)
  select coalesce(jsonb_agg(case when x.estado = 'cerrado' and x.doble_jn > 0
                                      and x.plan->>'codigo' is distinct from 'nomina_en_el_mes' and x.doble_n = 0
                                 then format('el devengo de %s (%s) se quedó en el mes cerrado junto con el pago de un jornal dentro '
                                             'del mes (%s), que ya había pagado %s h de las que devengó: %s tiene esas horas dos '
                                             'veces (el devengo en 5000 y su pago real; y su reverso del día 1 las saca del mes '
                                             'siguiente). El mes ya no se toca: si el mes siguiente es del mismo año, el año cuadra '
                                             'y solo el reparto por mes quedó mal; si es de otro año, el año del devengo quedó con '
                                             'ese costo de más y lo ajusta el CPA en el mes abierto. El asiento que lo corrija (o '
                                             'que lo deje dicho) nombra el devengo en su motivo («corrige el devengo %s»), y esto '
                                             'queda en verde.', x.periodo, x.numero, x.jornales, trim_scale(x.doble_jh), x.periodo,
                                             x.numero)
                                 when x.estado = 'cerrado'
                                 then format('el devengo de %s (%s) se quedó en el mes cerrado junto con el journal de nómina '
                                             'del mes (%s)%s: %s tiene esas horas dos veces en 5000 (y su reverso del día 1 las '
                                             'saca del mes siguiente). El mes ya no se toca: si el mes siguiente es del mismo '
                                             'año, el año cuadra y solo el reparto por mes quedó mal; si es de otro año, el '
                                             'año del devengo quedó con ese costo de más y lo ajusta el CPA en el mes abierto. '
                                             'El asiento que lo corrija (o que lo deje dicho) nombra el devengo en su motivo '
                                             '(«corrige el devengo %s»), y esto queda en verde.', x.periodo, x.numero, x.journals,
                                             case when x.plan->>'codigo' is distinct from 'nomina_en_el_mes'
                                                  then format(', que ya había pagado %s h de las que devengó', trim_scale(x.doble_h))
                                                  else '' end
                                             || case when x.doble_jn > 0
                                                     then format(' (y con el pago de un jornal dentro del mes, %s, que ya había '
                                                                 'pagado otras %s h)', x.jornales, trim_scale(x.doble_jh))
                                                     else '' end,
                                             x.periodo, x.numero)
                                 when x.plan->>'codigo' = 'nomina_en_el_mes'
                                 then format('el devengo de %s (%s) convive con el journal de nómina del mes (%s): cuenta dos veces '
                                             'las horas que ese journal ya pagó (en 5000, y en 2210 como por pagar). select '
                                             'fn_horas_devengar(''%s''); lo deshace.', x.periodo, x.numero, x.journals, x.periodo)
                                 when x.plan->>'codigo' = 'jornales_sin_leer'
                                 then format('el devengo de %s (%s) no se puede comprobar: no se pudo leer qué horas pagaron ya los '
                                             'jornales, los pagos repartidos por horas (%s). Vuelve a pegar c10-costo-obra.sql y '
                                             'c3-puentes.sql; si sigue igual, avisa. El devengo se queda como estaba mientras '
                                             'tanto, y el mes no se cierra así.', x.periodo, x.numero,
                                             coalesce(x.plan->'corte'->'jornales'->>'error', 'sin detalle'))
                                 -- (9-dic-2026, C-F7: un pago clasificado a mano a quien cobra por horas; solo en un mes abierto)
                                 when x.plan->>'codigo' = 'pago_a_mano'
                                 then format('el devengo de %s (%s) puede tener un costo dos veces: hay %s. Si ese pago fue por esas '
                                             'horas (%s h), están en el devengo y en el pago. %s Mientras, el devengo se queda como '
                                             'estaba y el mes no se cierra.',
                                             x.periodo, x.numero, x.plan->'a_mano'->>'que',
                                             trim_scale((x.plan->'a_mano'->>'horas')::numeric), x.plan->'a_mano'->>'como')
                                 when x.doble_n > 0 and x.doble_jn = 0
                                 then format('el devengo de %s (%s) cuenta %s h que la nómina ya pagó dentro del mes (%s): están dos '
                                             'veces en 5000 (y en 2210 como por pagar). select fn_horas_devengar(''%s''); lo pone '
                                             'al día: deja solo lo trabajado y todavía sin pagar.', x.periodo, x.numero,
                                             trim_scale(x.doble_h), x.journals, x.periodo)
                                 when x.doble_jn > 0
                                 then format('el devengo de %s (%s) cuenta %s%s h que un jornal ya pagó dentro del mes (%s): están '
                                             'dos veces en el costo del mes (el devengo, a estándar en 5000, y su pago real). '
                                             'select fn_horas_devengar(''%s''); lo pone al día: deja solo lo trabajado y todavía '
                                             'sin pagar.', x.periodo, x.numero,
                                             case when x.doble_n > 0
                                                  then format('%s h que la nómina ya pagó dentro del mes (%s) y ',
                                                              trim_scale(x.doble_h), x.journals)
                                                  else '' end,
                                             trim_scale(x.doble_jh), x.jornales, x.periodo)
                                 else format('el devengo de %s (%s) ya no es el de las horas aprobadas de hoy: select '
                                             'fn_horas_devengar(''%s'');', x.periodo, x.numero, x.periodo) end
                            order by x.periodo) filter (where x.falla), '[]'::jsonb),
         coalesce(jsonb_agg(format('%s (%s): sus horas aprobadas cambiaron después de cerrarlo; su devengo repartió las de '
                                   'entonces y ya se reversó el día 1. Si el cambio importa, se ajusta en el mes abierto.',
                                   x.periodo, x.numero) order by x.periodo) filter (where x.cambiado), '[]'::jsonb)
    into v_malos, v_mas
    from (select v.periodo, v.estado, v.numero, v.plan, db.n as doble_n, db.h as doble_h, db.jn as doble_jn, db.jh as doble_jh,
                 -- (los asientos de los jornales que pagaron horas de ESTE devengo)
                 db.ja as jornales,
                 -- (los journals que nombra el mensaje: los que no dicen qué
                 -- pagaron o, con el corte, los que pagaron horas del devengo)
                 (select string_agg(n.v, ', ')
                    from jsonb_array_elements_text(case when v.plan->>'codigo' = 'nomina_en_el_mes'
                                                        then coalesce(v.plan->'ciegos', v.plan->'nomina')
                                                        else coalesce(v.plan->'corte'->'journals', '[]'::jsonb) end) n(v)) as journals,
                 case when v.estado = 'abierto'
                      then v.procedencia->>'firma' is distinct from v.plan->>'firma' or v.plan->>'codigo' = 'nomina_en_el_mes'
                      else (v.plan->>'codigo' = 'nomina_en_el_mes' or db.n > 0 or db.jn > 0)
                           and not exists (select 1 from asientos c
                                            where c.id <> v.id and position(v.numero in coalesce(c.motivo, '')) > 0
                                              and c.camino not in ('reverso', 'reverso_automatico')
                                              and not exists (select 1 from asientos r
                                                               where r.reversa_a = c.id and r.camino = 'reverso')) end as falla,
                 v.estado = 'cerrado' and v.plan->>'codigo' is distinct from 'nomina_en_el_mes' and db.n = 0 and db.jn = 0
                   and v.plan->>'codigo' is distinct from 'jornales_sin_leer'
                   and v.procedencia->>'firma' is distinct from v.plan->>'firma' as cambiado
            from pv v
            -- (13-nov-2026) las horas que el devengo vivo cuenta y que una
            -- nómina ya pagó con fecha hasta el fin de ese mes (el corte del
            -- plan de hoy, contra el documento del devengo); y (14-nov-2026)
            -- las que pagó un jornal (jn, jh). De una pasada: ver arriba.
            cross join lateral (select count(*) filter (where k.por = 'n') as n,
                                       coalesce(sum(d.h) filter (where k.por = 'n'), 0) as h,
                                       count(*) filter (where k.por = 'j') as jn,
                                       coalesce(sum(d.h) filter (where k.por = 'j'), 0) as jh,
                                       string_agg(distinct v.plan->'corte'->'jornales'->'de'->>d.id, ', ')
                                         filter (where k.por = 'j') as ja
                                  from (select e->>'horas_id' as id,
                                               case when e->>'horas' ~ '^[0-9]+(\.[0-9]+)?$' then (e->>'horas')::numeric end as h
                                          from jsonb_array_elements(case when jsonb_typeof(v.procedencia->'documento'->'horas') = 'array'
                                                                         then v.procedencia->'documento'->'horas'
                                                                         else '[]'::jsonb end) e) d
                                  join (select i.v as id, 'n'::text as por
                                          from jsonb_array_elements_text(coalesce(v.plan->'corte'->'ids', '[]'::jsonb)) i(v)
                                        union all
                                        select i.v, 'j'
                                          from jsonb_array_elements_text(coalesce(v.plan->'corte'->'jornales'->'ids', '[]'::jsonb)) i(v)) k
                                    on k.id = d.id) db) x;
  -- (14-nov-2026, la segunda vuelta de la Fase 11c) EL DEVENGO QUE EL PUENTE
  -- DESHIZO Y QUE HOY VUELVE A TENER QUÉ DEVENGAR. Lo de arriba solo mira los
  -- devengos VIVOS. Un mes abierto que Edgar devengó y cuyo devengo deshizo
  -- el propio puente ya no tiene asiento vivo; su papel dice por qué:
  -- «no_aplica: sin_horas» (una nómina o un jornal pagaron dentro del mes
  -- todo lo que llevaba, o se quedó sin horas aprobadas) o «no_aplica:
  -- nomina_en_el_mes» (convivía con un journal de nómina que no decía qué
  -- horas pagó). Si después ese mes vuelve a tener horas aprobadas y sin
  -- pagar —se aprobó más tarde otro reporte; la nómina que lo pagó todo se
  -- anuló y no se volvió a subir; el journal que no decía qué pagó se
  -- reversó; o el trigger de los jornales no pudo—, nadie lo decía y el mes
  -- se cerraba sin ese costo. Con un jornal que se deshace vuelve solo (el
  -- trigger); esto es la red para lo demás: se dice, con cuántas horas,
  -- cuánto a estándar y la orden que lo resuelve (fn_horas_devengar lo
  -- vuelve a poner, como sustituto del que se deshizo).
  --   · QUÉ MESES: abiertos, con un devengo alguna vez (un asiento suyo que
  --     no es un reverso), sin devengo vivo y con ese papel. El mes que
  --     Edgar NUNCA devengó no tiene nada de eso: no sale (el devengo es
  --     opcional y lo pide él). El retirado a mano (su reverso puesto por
  --     dentro) no deja ese papel: tampoco (fue a propósito). Un mes CERRADO
  --     no se toca (ya no se puede devengar).
  --   · QUÉ SE DICE: si el plan de hoy es postear, que se devengue otra vez.
  --     Si los repartos de los jornales no se dejan leer y el mes tiene
  --     horas aprobadas que ninguna nómina pagó, que no se puede comprobar
  --     (no se supone nada; como con un devengo vivo). Si hoy sigue sin nada
  --     que devengar, o el mes tiene un journal de nómina que no dice qué
  --     pagó (un mes así no se devenga), nada.
  --   · EL PLAN SE CALCULA UNA VEZ POR MES («offset 0»: la subconsulta no se
  --     funde con lo de fuera), y solo de esos meses, que son pocos (los
  --     demás meses abiertos cuestan una búsqueda por índice). La guarda del
  --     cierre (fn_puente_periodos_devengo) mira lo mismo.
  select v_malos || coalesce(jsonb_agg(
           case when s.plan->>'accion' = 'postear'
                then format('el devengo de %s se deshizo porque %s, y ese mes tiene %s h aprobadas y sin pagar al terminar el mes (%s a '
                            'estándar) y ningún devengo: select fn_horas_devengar(''%s''); lo vuelve a poner. El mes no se '
                            'cierra así.', s.periodo, s.por,
                            (select trim_scale(coalesce(sum((e->>'horas')::numeric), 0))
                               from jsonb_array_elements(s.plan->'documento'->'horas') e),
                            s.plan->>'total', s.periodo)
                -- (9-dic-2026, C-F7: antes mandaba a devengar, y devengar dejaba ese costo dos veces en el mes)
                when s.plan->>'codigo' = 'pago_a_mano'
                then format('el devengo de %s se deshizo porque %s, y ese mes vuelve a tener horas sin pagar, pero no se devenga '
                            'todavía: hay %s. La app no sabe si ese pago fue por esas horas (%s h): devengarlas podría poner su '
                            'costo dos veces en el mes. %s El mes no se cierra así.',
                            s.periodo, s.por, s.plan->'a_mano'->>'que', trim_scale((s.plan->'a_mano'->>'horas')::numeric),
                            s.plan->'a_mano'->>'como')
                else format('el devengo de %s se deshizo porque %s, y hoy no se puede comprobar si ese mes vuelve a tener horas '
                            'por devengar: no se pudo leer qué horas pagaron ya los jornales, los pagos repartidos por horas (%s). '
                            'Vuelve a pegar c10-costo-obra.sql y c3-puentes.sql; si sigue igual, avisa. El mes no se cierra así.',
                            s.periodo, s.por, coalesce(s.plan->'corte'->'jornales'->>'error', 'sin detalle')) end
           order by s.periodo), '[]'::jsonb)
    into v_malos
    from (select p.periodo, fn_puente_devengo_plan(p.periodo) as plan,
                 case d.codigo when 'sin_horas' then 'no quedaba nada que devengar'
                               when 'nomina_en_el_mes' then 'convivía con un journal de nómina que no decía qué horas pagó'
                               else format('ya no se contabilizaba (%s)', coalesce(d.codigo, 'sin código')) end as por
            from periodos p
            join puente_documentos d on d.tabla = 'horas_devengo' and d.documento_id = p.periodo and d.estado = 'no_aplica'
           where p.tipo = 'mes' and p.estado = 'abierto'
             and (fn_puente_vivo('horas_devengo', p.periodo)).id is null
             and exists (select 1 from asientos a
                          where a.origen_tabla = 'horas_devengo' and a.origen_id = p.periodo
                            and a.camino not in ('reverso', 'reverso_automatico'))
           offset 0) s
   where s.plan->>'accion' = 'postear'
      or s.plan->>'codigo' = 'pago_a_mano'
      or (s.plan->>'codigo' = 'jornales_sin_leer' and jsonb_array_length(s.plan->'documento'->'horas') > 0);
  control := 'devengo';
  ok      := jsonb_array_length(v_malos) = 0;
  detalle := jsonb_build_object('fallan', v_malos, 'cerrados_con_horas_cambiadas', v_mas);
  return next;

  -- duplicados: el mismo papel dos veces en el libro. Dos recibos con
  -- asiento vivo y la misma foto, o el mismo ticket (número y total, del
  -- mismo proveedor —por sus alias— o del mismo día): un reembolso no tiene
  -- statement de un tercero que lo contradiga, y se detecta sin la IA. Lo
  -- que Edgar confirmó que no es el mismo gasto (puente_revisados,
  -- duplicado) no cuenta. Y dos cobros vigentes que son el mismo depósito.
  -- (El ticket: su número y su total, y el mismo proveedor —por sus alias—
  -- o el mismo día, como lo pregunta el puente.)
  with t as (
         select r.id, a.numero, fn_puente_recibo_ticket(r.num_recibo, r.total) as tick,
                fn_puente_recibo_proveedor(r.proveedor) as provk, nullif(btrim(r.proveedor), '') as prov,
                coalesce(fn_puente_recibo_proveedor(r.proveedor), 'sin_proveedor') || '|'
                  || fn_puente_recibo_ticket(r.num_recibo, r.total) as clave,
                coalesce(r.fecha, fn_fecha_miami(r.creado)) as fecha
           from recibos r
           join asientos a on a.id = r.contabilizado_en
          where fn_puente_recibo_ticket(r.num_recibo, r.total) is not null
       ),
       -- La foto: dos recibos con asiento vivo y la misma foto son el mismo
       -- papel dos veces si son de la misma obra o por el mismo total. De
       -- obras distintas y con su parte cada uno, es un ticket repartido.
       f as (
         select btrim(r.ruta) as dato, r.id, a.numero, coalesce(r.proyecto_id, '') as obra, round(r.total, 2) as total
           from recibos r
           join asientos a on a.id = r.contabilizado_en
          where nullif(btrim(r.ruta), '') is not null
            and not exists (select 1 from puente_revisados pr
                             where pr.tabla = 'recibos' and pr.documento_id = r.id::text and pr.codigo = 'duplicado'
                               and pr.dato = 'ruta:' || btrim(r.ruta))
       )
  select coalesce(jsonb_agg(s.falla order by s.falla), '[]'::jsonb) into v_malos
    from (select format('la foto %s está en dos recibos con asiento vivo de la misma obra o por el mismo total (recibo %s → %s, '
                        'recibo %s → %s): el mismo papel dos veces. Anula el repetido (fn_recibo_anular) y el libro lo reversa',
                        x.dato, x.id, x.numero, y.id, y.numero) as falla
            from f x
            join f y on y.dato = x.dato and y.id > x.id and (y.obra = x.obra or y.total is not distinct from x.total)
          union all
          select format('el ticket %s está en dos recibos con asiento vivo (recibo %s → %s, recibo %s → %s): el mismo gasto dos '
                        'veces%s. Anula el repetido (select fn_recibo_anular(%s, ''repetido del recibo %s'');); si son dos '
                        'gastos distintos, confírmalo: select fn_puentes_confirmar(''recibos'', %s, ''duplicado'', ''motivo'');',
                        y.tick, x.id, x.numero, y.id, y.numero,
                        case when x.provk is not null and x.provk = y.provk
                                  and x.prov is distinct from y.prov
                             then format(' (del mismo proveedor, leído «%s» y «%s»)', x.prov, y.prov)
                             when x.provk is distinct from y.provk then ' (del mismo día)' else '' end,
                        y.id, x.id, y.id)
            from t x
            join t y on y.tick = x.tick and y.id > x.id
                    and ((x.provk is not null and x.provk = y.provk) or x.fecha = y.fecha)
           where not exists (select 1 from puente_revisados pr
                              where pr.tabla = 'recibos' and pr.codigo = 'duplicado'
                                and (   (pr.documento_id = y.id::text and pr.dato = 'ticket:' || y.clave)
                                     or (pr.documento_id = x.id::text and pr.dato = 'ticket:' || x.clave)))
          union all
          -- Los cobros: el mismo depósito dos veces (la misma cuenta y el
          -- mismo monto, a 3 días o menos, la misma referencia o sin ella en
          -- uno, y no dos movimientos distintos del banco), salvo el que
          -- Edgar registró diciendo que es otro (duplicado_motivo) y los que
          -- el banco devolvió.
          select format('los cobros %s (del %s) y %s (del %s), los dos vigentes, parecen el mismo depósito: %s a %s%s. Anula el '
                        'repetido (select fn_cobro_anular(%L, ''repetido del cobro del %s'');)', a.id, a.fecha, b.id, b.fecha,
                        a.monto, a.cuenta, coalesce(', ref ' || coalesce(a.referencia, b.referencia), ''), b.id, a.fecha)
            from cobros a
            join cobros b on b.cuenta = a.cuenta and b.monto = a.monto and abs(b.fecha - a.fecha) <= 3
                         and (b.creado_el, b.id) > (a.creado_el, a.id)
           where a.estado = 'vigente' and b.estado = 'vigente' and a.duplicado_motivo is null and b.duplicado_motivo is null
             and (fn_puente_ref(a.referencia) is null or fn_puente_ref(b.referencia) is null
                  or fn_puente_ref(a.referencia) = fn_puente_ref(b.referencia))
             and not (a.movimiento_id is not null and b.movimiento_id is not null)
             and not exists (select 1 from cobros_devoluciones dv where dv.cobro_id in (a.id, b.id))
          limit 50) s;
  control := 'duplicados';
  ok      := jsonb_array_length(v_malos) = 0;
  detalle := jsonb_build_object('fallan', v_malos,
                                'pendientes', (select count(*) from puente_documentos d
                                                where d.tabla = 'recibos' and d.estado = 'pendiente' and d.codigo = 'duplicado'));
  return next;

  -- cuentas_inactivas: ninguna cuenta retirada (inactiva) con saldo vivo,
  -- medido como c1 (por obra y por código; las de resultado, en los años no
  -- cerrados). Un saldo ahí ya no lo mueve nadie: ningún asiento nuevo entra
  -- a una cuenta inactiva.
  select coalesce(jsonb_agg(s.falla order by s.falla), '[]'::jsonb) into v_malos
    from (select format('la cuenta %s (%s) está inactiva y tiene saldo vivo: %s%s %s. Reactívala para trasladarlo (update cuentas '
                        'set activa = true where codigo = %L;)', c.codigo, c.nombre, coalesce(x.obra, '(sin obra)'),
                        case when x.cc is not null then ' / ' || x.cc else '' end, x.saldo, c.codigo) as falla
            from cuentas c
            cross join lateral (
                   select l.proyecto_id as obra, l.cost_code as cc, sum(l.monto) as saldo
                     from asiento_lineas l
                     join asientos a on a.id = l.asiento_id
                    where l.cuenta = c.codigo
                      and (   c.tipo in ('activo', 'pasivo', 'capital')
                           or not exists (select 1 from periodos p
                                           where p.tipo = 'anio' and p.anio = a.anio and p.estado = 'cerrado'))
                    group by l.proyecto_id, l.cost_code
                   having sum(l.monto) <> 0) x
           where not c.activa
           limit 50) s;
  control := 'cuentas_inactivas';
  ok      := jsonb_array_length(v_malos) = 0;
  detalle := jsonb_build_object('fallan', v_malos,
                                'retenidos', (select count(*) from puente_documentos d
                                               where d.estado = 'contabilizado' and d.codigo = 'cuenta_inactiva'));
  return next;

  -- vistas: una vista que lee los papeles con los permisos de su dueño (sin
  -- security_invoker) se salta la RLS; si además la API la puede escribir,
  -- por ahí se editan papeles que el puente lleva al libro.
  with recursive dep(oid) as (
         select c.oid from pg_class c
          where c.relnamespace = 'public'::regnamespace
            and c.relname in ('recibos', 'facturas', 'trabajos_externos', 'horas', 'proyectos')
         union
         select rw.ev_class
           from dep
           join pg_depend d on d.refobjid = dep.oid and d.refclassid = 'pg_class'::regclass and d.classid = 'pg_rewrite'::regclass
           join pg_rewrite rw on rw.oid = d.objid
          where rw.ev_class <> dep.oid
       )
  select coalesce(jsonb_agg(format('%s puede hacer %s en la vista %s.%s, que lee los papeles con los permisos de su dueño (revoke '
                                   'insert, update, delete on %s.%s from anon, authenticated;)', r.rol, q.priv, n.nspname,
                                   c.relname, n.nspname, c.relname) order by c.relname, r.rol, q.priv), '[]'::jsonb)
    into v_malos
    from pg_class c
    join pg_namespace n on n.oid = c.relnamespace
    cross join (values ('anon'), ('authenticated')) as r(rol)
    cross join (values ('INSERT', 8), ('UPDATE', 4), ('DELETE', 16)) as q(priv, bit)
   where c.oid in (select dep.oid from dep) and c.relkind = 'v'
     and not coalesce((select o.option_value::boolean from pg_options_to_table(c.reloptions) o
                        where o.option_name = 'security_invoker'), false)
     and (pg_relation_is_updatable(c.oid, false) & q.bit) <> 0
     and has_table_privilege(r.rol, c.oid, q.priv);
  control := 'vistas';
  ok      := jsonb_array_length(v_malos) = 0;
  detalle := jsonb_build_object('fallan', v_malos);
  return next;

  -- enlaces (23-dic-2026, C-F44): los gastos de Operaciones unidos a un
  -- cargo que ya estaba registrado (puente_en_banco). Cada fila conserva su
  -- sello; ningún gasto tiene dos enlaces vivos (de la tabla o del asiento);
  -- y ninguno con enlace vivo tiene además su asiento propio.
  select coalesce(jsonb_agg(x.j), '[]'::jsonb) into v_malos
    from (select jsonb_build_object('union', u.id, 'recibo', u.recibo_id,
                                    'que', 'el sello de la fila no coincide: se tocó por fuera de la puerta del banco') as j
            from puente_en_banco u
           where u.sello is distinct from fn_puentes_en_banco_sello(u)
          union all
          select jsonb_build_object('recibo', g.recibo_id,
                                    'que', case when jsonb_array_length(e.b) > 1
                                                then format('lo enlazan %s asientos vivos del banco (%s): uno sobra', jsonb_array_length(e.b),
                                                            (select string_agg(y->>'numero', ', ' order by y->>'numero')
                                                               from jsonb_array_elements(e.b) y))
                                                else format('está unido al asiento %s del banco y además tiene su asiento propio (%s): está '
                                                            'dos veces en el libro', e.b->0->>'numero', (e.v).numero) end)
            from (select distinct u.recibo_id from puente_en_banco u where u.suelto_el is null and u.origen <> 'no') g
            cross join lateral (select fn_puente_recibo_en_banco(g.recibo_id) as b, fn_puente_vivo('recibos', g.recibo_id::text) as v) e
           where e.b is not null and (jsonb_array_length(e.b) > 1 or (e.v).id is not null)) x;
  control := 'enlaces';
  ok      := jsonb_array_length(v_malos) = 0;
  detalle := jsonb_build_object('fallan', v_malos);
  return next;

  -- papel (Storage)
  control := 'papel';
  if to_regclass('storage.objects') is null then
    ok      := true;
    detalle := jsonb_build_object('nota', 'No hay Storage en esta base (banco de pruebas): no aplica.');
  else
    ok      := exists (select 1 from pg_policies p
                        where p.schemaname = 'storage' and p.tablename = 'objects' and p.policyname = 'el papel no se borra'
                          and p.permissive = 'RESTRICTIVE' and p.cmd = 'DELETE')
           and exists (select 1 from pg_policies p
                        where p.schemaname = 'storage' and p.tablename = 'objects' and p.policyname = 'el papel no se mueve'
                          and p.permissive = 'RESTRICTIVE' and p.cmd = 'UPDATE' and p.with_check is not null);
    detalle := jsonb_build_object(
      'nota', 'La foto de un recibo (recibos/) y los documentos (docs/) del almacén fotos no se borran, no se mueven y no se '
              'reemplazan por la API: los protegen las policies restrictivas «el papel no se borra» (DELETE) y «el papel no se '
              'mueve» (UPDATE).',
      'faltan', (select coalesce(jsonb_agg(e.nombre), '[]'::jsonb)
                   from (values ('el papel no se borra', 'DELETE'), ('el papel no se mueve', 'UPDATE')) e(nombre, cmd)
                  where not exists (select 1 from pg_policies p
                                     where p.schemaname = 'storage' and p.tablename = 'objects' and p.policyname = e.nombre
                                       and p.permissive = 'RESTRICTIVE' and p.cmd = e.cmd)),
      'arreglo', case when not ok then 'vuelve a pegar c3-puentes.sql (desde el SQL Editor)' end);
  end if;
  return next;
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_puentes_verificar() from public, anon, authenticated, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_puentes_verificar() to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_puentes_verificar()             is 'Los controles de los puentes: triggers, papeles contra el libro, bandeja, reglas, use tax, mano de obra y burden, partidas, devengo, duplicados, cuentas inactivas con saldo, vistas del equipo, los enlaces de gastos con su cargo ya registrado y el papel en Storage.';
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_puente_en_banco_guarda()        is 'C-F44: la guarda de puente_en_banco: solo con la marca de la transacción, de una fila solo cambia una vez que se soltó, y nunca se borra ni se trunca.';
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_puentes_en_banco_igual(bigint, uuid) is 'C-F44: ¿el asiento de un cargo ya registrado dice lo mismo que ese gasto de Operaciones (dos líneas, la del gasto a la cuenta de su categoría por su total, con su obra y su CO si la cuenta los admite)? {igual, difs (obra, co, cuenta, partido), cuenta_gasto, linea}. Solo lee, con los permisos de quien la llama.';
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_puentes_en_banco_sello(public.puente_en_banco) is 'C-F44: el sello de una fila de puente_en_banco (sha256 de la fila como nació y del hash de su asiento).';
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_puente_en_banco_documento(bigint) is 'C-F44: lo que un gasto de Operaciones dice hoy, como se guarda al unirlo a su cargo.';
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_puente_en_banco_de_asiento(uuid) is 'C-F44: los gastos unidos a ese asiento por puente_en_banco (filas sin soltar).';
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_puente_en_banco_soltar(uuid, text, uuid) is 'C-F44: suelta una fila de puente_en_banco (una unión o un «no»), una vez, con su causa. Interna: la llama la puerta del banco.';
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_puente_en_banco_no(bigint, uuid, text, uuid) is 'C-F44: escribe el «no son la misma compra» del dueño para un par gasto–cargo (no repite el vivo). Interna: la llama la puerta del banco.';
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_puente_en_banco_unir(bigint, uuid, text, text, uuid) is 'C-F44: une un gasto de Operaciones sin foto a un cargo del banco que ya está registrado y dice lo mismo, sin tocar su asiento (una fila en puente_en_banco), y pide el plan del gasto otra vez. Interna: la llama la puerta del banco (fn_banco_casar_con), con todo tomado.';
$mx_l23$;

-- Las guardas de la tabla del enlace (nadie la edita ni la borra a mano).
  v_paso := 'las guardas de la tabla nueva'; v_quien := 'la app abierta en algún aparato';
  if (select count(*) from pg_trigger t
       where t.tgrelid = 'public.puente_en_banco'::regclass and not t.tgisinternal
         and t.tgname in ('trg_puente_en_banco_guarda', 'trg_puente_en_banco_sin_truncate')) < 2 then
    execute $mx_l23$create or replace trigger trg_puente_en_banco_guarda before insert or update or delete on public.puente_en_banco
      for each row execute function public.fn_puente_en_banco_guarda();$mx_l23$;
    execute $mx_l23$create or replace trigger trg_puente_en_banco_sin_truncate before truncate on public.puente_en_banco
      for each statement execute function public.fn_puente_en_banco_guarda();$mx_l23$;
  end if;

-- ---------------------------------------------------------------------
-- 3 · EL BANCO (c6): lo de la c6-banco.sql de hoy, tal cual: la puerta que
--     clasifica un cargo (acepta la línea de un gasto de Operaciones sin
--     foto y deja el enlace en el asiento), la puerta de siempre de casar
--     (une, separa, o deja dicho que no son la misma compra, sin tocar el
--     asiento), la interna que lo hace y la que deshace (el gasto vuelve a
--     esperar).
-- ---------------------------------------------------------------------
  v_quien := 'la app abierta en algún aparato, u otro pegado a la vez';

  v_paso := 'fn_banco_unir_gasto(uuid,jsonb,text)';
  execute $mx_l23$
create or replace function public.fn_banco_unir_gasto(p_mov uuid, p_con jsonb, p_motivo text)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  m        movimientos_banco;
  a        asientos;
  v_rid    bigint;
  v_op     text;
  v_modo   text;
  v_motivo text := fn_banco_limpio(p_motivo);
  v_quien  uuid := auth.uid();
  v_res    jsonb;
  v_fila   uuid;
  v_no     uuid;
  v_est    text;
  v_cod    text;
  v_antes  uuid;
  v_prop   uuid;
  v_desc   jsonb;
  v_hay    boolean;
  v_n      int := 0;
  v_viva   boolean;
  v_gt     numeric;
  v_gf     date;
  v_gm     text;
  v_gd     boolean;
  v_gu     text;
  v_tipo   text;
  v_corte  date;
  c_ya_no  constant text := 'Ese cargo ya no está registrado como estaba: míralo otra vez.';
begin
  if p_con is null or jsonb_typeof(p_con) <> 'object' or not p_con ? 'recibo'
     or (select count(*) from jsonb_object_keys(p_con) k where k in ('une', 'separa', 'no', 'quita_no')) <> 1 then
    raise exception using errcode = '22023',
      message = 'Di qué gasto de Operaciones (recibo) y UNA cosa: «une», «separa», «no» o «quita_no».';
  end if;
  select k into v_op from jsonb_object_keys(p_con) k where k in ('une', 'separa', 'no', 'quita_no');
  if coalesce(p_con->>'recibo', '') !~ '^-?[0-9]{1,18}$' then
    raise exception using errcode = '22023', message = 'Di qué gasto de Operaciones (recibo): su número.';
  end if;
  v_rid := (p_con->>'recibo')::bigint;
  if v_op = 'une' then
    v_modo := case when p_con->'une' = 'true'::jsonb then 'toque'
                   when jsonb_typeof(p_con->'une') = 'string' then p_con->>'une' end;
    if v_modo is null or v_modo not in ('solo', 'toque') then
      raise exception using errcode = '22023', message = '«une» es "solo" (la rutina) o "toque" (el dueño).';
    end if;
  elsif p_con->v_op is distinct from 'true'::jsonb then
    raise exception using errcode = '22023', message = format('«%s» va con true.', v_op);
  end if;
  if v_op in ('separa', 'no') and coalesce(length(v_motivo), 0) < 3 then
    raise exception using errcode = '22023', message = 'Di por qué no son la misma compra (motivo): queda escrito.';
  end if;
  if fn_puente_version() < 2026122301 or to_regclass('public.puente_en_banco') is null
     or to_regprocedure('public.fn_puente_en_banco_unir(bigint,uuid,text,text,uuid)') is null then
    raise exception using errcode = 'MX008',
      message = 'Unir un gasto de Operaciones a un cargo ya registrado pide los puentes de hoy (c3-puentes.sql, del 23-dic-2026): '
                'pégalo antes.';
  end if;
  perform pg_advisory_xact_lock(820261001, hashtext('casar'));
  select * into m from movimientos_banco where id = p_mov for update;
  if not found then
    raise exception using errcode = '22023', message = 'No existe ese movimiento del banco.';
  end if;
  perform 1 from recibos where id = v_rid for update;
  v_hay := found;
  if not v_hay and v_op in ('une', 'no') then
    raise exception using errcode = 'MX008', message = 'Ese gasto de Operaciones ya no existe.';
  end if;
  if v_hay then
    perform fn_puente_recibo_candados(v_rid);
  end if;

  if v_op = 'une' then
    if m.estado is distinct from 'casado' or m.casado_clase is distinct from 'clasificado' or m.asiento_id is null then
      raise exception using errcode = 'MX008', message = c_ya_no;
    end if;
    if v_modo = 'solo' then
      -- la rutina no une sola en un mes cerrado ni en una cuenta ya conciliada hasta ese día: se le ofrece al dueño, con un toque
      select * into a from asientos x where x.id = m.asiento_id;
      if not exists (select 1 from periodos p
                      where p.tipo = 'mes' and p.estado = 'abierto' and a.fecha_contable between p.desde and p.hasta) then
        raise exception using errcode = 'MX008',
          message = 'El mes de ese cargo ya está cerrado: no se une solo. Unirlo no mueve el libro: se hace con un toque, en la Bandeja.';
      end if;
      if exists (select 1 from conciliaciones cc
                  where cc.cuenta = m.cuenta and cc.estado = 'confirmada' and cc.fecha_corte >= m.fecha) then
        raise exception using errcode = 'MX008',
          message = 'Ese cargo está en una conciliación confirmada: no se une solo. Unirlo no mueve el libro: se hace con un toque, '
                    'en la Bandeja.';
      end if;
      -- (23-dic, revisión) Y LA REGLA OTRA VEZ, con el cargo y el gasto tomados: UN SOLO PAR POR CADA LADO. La rutina mira la
      -- regla antes de llamar (c17, fn_bandeja_en_banco), pero la puerta aceptaba «solo» sin mirarlo: con dos cargos que
      -- cuadraban con el mismo gasto, unía el gasto al que se le dijera. El par es el de esa regla: el mismo monto, el gasto
      -- dentro de la ventana del cargo y de la cuenta que el gasto dice (su tarjeta, o su forma de pago), y sin un «son dos
      -- compras» entre los dos. Con más de un par, no se une solo: se pregunta en la Bandeja
      select round(r.total, 2), coalesce(r.fecha, fn_fecha_miami(r.creado)), lower(btrim(coalesce(r.metodo_pago, ''))),
             nullif(btrim(r.ultimos4), '') is not null, nullif(right(regexp_replace(coalesce(r.ultimos4, ''), '[^0-9]', '', 'g'), 4), '')
        into v_gt, v_gf, v_gm, v_gd, v_gu
        from recibos r where r.id = v_rid;
      v_tipo := (select k.tipo from cuentas k where k.codigo = m.cuenta);
      v_corte := coalesce((select max(pe.hasta) + 1 from periodos pe where pe.tipo = 'apertura'), date '2026-10-01');
      -- a) OTRO CARGO con el que ese gasto también cuadra: uno pendiente, o uno ya registrado a mano y sin unir
      if exists (select 1
                   from movimientos_banco m2
                   join cuentas k2 on k2.codigo = m2.cuenta
                  where m2.id <> m.id and m2.monto < 0 and m2.monto = -v_gt
                    and (m2.estado = 'pendiente'
                         or (m2.estado = 'casado' and m2.casado_clase = 'clasificado' and m2.fecha >= v_corte
                             and exists (select 1 from asientos a2
                                          where a2.id = m2.asiento_id and a2.camino not in ('reverso', 'reverso_automatico')
                                            and not exists (select 1 from asientos z where z.reversa_a = a2.id and z.camino = 'reverso')
                                            and not (a2.procedencia ? 'recibos_sin_foto')
                                            and not exists (select 1 from puente_en_banco u
                                                              join recibos ru on ru.id = u.recibo_id
                                                             where u.asiento_id = a2.id and u.suelto_el is null and u.origen <> 'no'
                                                               and ru.estado is distinct from 'anulado'))))
                    and v_gf between (case when m2.fecha_transaccion is not null then least(m2.fecha_transaccion, m2.fecha) - 3
                                           else m2.fecha - 7 end)
                                 and m2.fecha + 3
                    and case when v_gd then exists (select 1 from tarjetas t where t.ultimos4 = v_gu and t.activa and t.cuenta = m2.cuenta)
                             when v_gm = 'credito' then k2.tipo = 'pasivo'
                             when v_gm in ('debito', 'zelle') then k2.tipo = 'activo'
                             else true end
                    and not exists (select 1 from puente_en_banco n
                                     where n.origen = 'no' and n.suelto_el is null and n.recibo_id = v_rid and n.movimiento_id = m2.id)) then
        raise exception using errcode = 'MX008',
          message = 'Ese gasto cuadra también con otro cargo del banco: no se une solo. Di cuál es su compra con un toque, en la Bandeja.';
      end if;
      -- b) OTRO GASTO sin foto que espera (con su obra y su cuenta) y que también cuadra con este cargo
      if exists (select 1
                   from recibos r2
                   join puente_documentos d2 on d2.tabla = 'recibos' and d2.documento_id = r2.id::text
                                            and d2.estado = 'pendiente' and d2.codigo = 'sin_foto'
                   join proyectos p2 on p2.id = btrim(r2.proyecto_id)
                   join mapeo_categoria_recibo mc
                     on mc.categoria = lower(btrim(regexp_replace(coalesce(r2.categoria, ''), '[[:space:]]+', ' ', 'g')))
                   join cuentas kc on kc.codigo = mc.cuenta
                  where r2.id <> v_rid and r2.estado = 'sin_foto' and round(r2.total, 2) = -m.monto and r2.contabilizado_en is null
                    and lower(btrim(r2.proyecto_id)) not in ('sin_asignar', 'sin asignar')
                    and kc.activa and kc.imputable
                    and (kc.tipo in ('costo', 'gasto', 'otro_gasto') or (kc.tipo = 'activo' and kc.codigo ~ '^1[3-6]'))
                    and lower(btrim(coalesce(r2.metodo_pago, ''))) not in ('efectivo', 'cuenta_proveedor')
                    and coalesce(r2.fecha, fn_fecha_miami(r2.creado))
                          between (case when m.fecha_transaccion is not null then least(m.fecha_transaccion, m.fecha) - 3 else m.fecha - 7 end)
                              and m.fecha + 3
                    and case when nullif(btrim(r2.ultimos4), '') is not null
                               then exists (select 1 from tarjetas t
                                             where t.ultimos4 = nullif(right(regexp_replace(coalesce(r2.ultimos4, ''), '[^0-9]', '', 'g'), 4), '')
                                               and t.activa and t.cuenta = m.cuenta)
                             when lower(btrim(coalesce(r2.metodo_pago, ''))) = 'credito' then v_tipo = 'pasivo'
                             when lower(btrim(coalesce(r2.metodo_pago, ''))) in ('debito', 'zelle') then v_tipo = 'activo'
                             else true end
                    and not exists (select 1 from puente_en_banco n
                                     where n.origen = 'no' and n.suelto_el is null and n.recibo_id = r2.id and n.movimiento_id = m.id)) then
        raise exception using errcode = 'MX008',
          message = 'Ese cargo cuadra también con otro gasto de Operaciones sin foto: no se une solo. Di cuál es con un toque, en la '
                    'Bandeja.';
      end if;
    end if;
    v_res := fn_puente_en_banco_unir(v_rid, m.id, v_modo, v_motivo, v_quien);
    return fn_banco_resumen(m.id)
           || jsonb_build_object('unido', jsonb_build_object('recibo', v_rid, 'asiento', v_res->>'asiento_id', 'numero', v_res->>'numero',
                                                             'ya', coalesce((v_res->>'ya')::boolean, false)));
  end if;

  if v_op = 'separa' then
    -- la unión de ese par (y, si la hubiera, la fila sin soltar de un registro anterior de ese cargo, ya deshecho: no vale
    -- nada, pero se suelta con ella)
    v_antes := (fn_puente_vivo('recibos', v_rid::text)).id;
    -- (23-dic, revisión) LA FILA MUERTA (su asiento ya reversado) se suelta, pero NO CUENTA como una unión que se separa. Antes
    -- contaba: con el cargo deshecho en Banco y registrado otra vez CON ese gasto, «separa» contestaba «separado» y dejaba un
    -- «son dos compras», con el gasto todavía enlazado por el asiento nuevo. Ahora, sin ninguna unión viva, contesta lo de abajo
    for v_fila, v_viva in
        select u.id, coalesce(x.camino not in ('reverso', 'reverso_automatico')
                              and not exists (select 1 from asientos z where z.reversa_a = x.id and z.camino = 'reverso'), false)
          from puente_en_banco u
          left join asientos x on x.id = u.asiento_id
         where u.recibo_id = v_rid and u.movimiento_id = m.id and u.origen <> 'no' and u.suelto_el is null
         order by u.creado_el
           for update of u loop
      perform fn_puente_en_banco_soltar(v_fila, 'dueno', v_quien);
      if v_viva then
        v_n := v_n + 1;
      end if;
    end loop;
    if v_n = 0 then
      if exists (select 1 from asientos x
                  where x.id = m.asiento_id and x.procedencia ? 'recibos_sin_foto'
                    and (x.procedencia->'recibos_sin_foto') @> jsonb_build_array(jsonb_build_object('recibo', v_rid))) then
        raise exception using errcode = 'MX008',
          message = 'Ese cargo entró al libro CON ese gasto (su obra y su CO salieron de él): no se separan. Si no son la misma '
                    'compra, deshaz el registro del cargo y contéstalo otra vez.';
      end if;
      raise exception using errcode = 'MX008', message = 'Ese gasto no está unido a ese cargo: no hay nada que separar.';
    end if;
    if v_hay then
      v_no := fn_puente_en_banco_no(v_rid, m.id, v_motivo, v_quien);
      -- suelto, c3 mira el gasto otra vez AQUÍ MISMO: sin foto vuelve a esperar; con su foto y completo, entra por su puente. Si
      -- c3 no pudiera, queda dicho en su bandeja (error) y lo separado vale igual
      begin
        perform fn_puente_recibo(v_rid, 'banco');
      exception when others then
        perform fn_puente_marcar_error('recibos', v_rid::text, sqlstate, sqlerrm);
      end;
    end if;
    select d.estado, d.codigo into v_est, v_cod from puente_documentos d where d.tabla = 'recibos' and d.documento_id = v_rid::text;
    v_prop := (fn_puente_vivo('recibos', v_rid::text)).id;
    if v_prop is not null and v_prop is distinct from v_antes and m.estado = 'casado' then
      -- entró al libro por su recibo en esta misma transacción: el dueño ya dijo que NO es la compra de este cargo, así que su
      -- línea queda descartada en él (como «no es su ticket», con el motivo) y «Casar» no propone «llegó su recibo»
      select jsonb_agg(l.asiento_id::text || ':' || l.orden order by l.orden) into v_desc
        from asiento_lineas l where l.asiento_id = v_prop and l.cuenta = m.cuenta;
      if v_desc is not null then
        perform fn_banco_marca('movimiento:' || m.id);
        update movimientos_banco
           set propuesta = jsonb_build_object('descartados', coalesce(m.propuesta->'descartados', '[]'::jsonb) || v_desc,
                                              'descartado_motivo', v_motivo)
         where id = m.id;
        perform fn_banco_marca(null);
      end if;
    end if;
    return fn_banco_resumen(m.id)
           || jsonb_build_object('separado', true,
                                 'gasto', jsonb_strip_nulls(jsonb_build_object(
                                            'recibo', v_rid, 'estado', v_est, 'codigo', v_cod,
                                            'entro', v_prop is not null and v_prop is distinct from v_antes)));
  end if;

  if v_op = 'no' then
    if exists (select 1 from puente_en_banco u
                 join asientos x on x.id = u.asiento_id
                where u.recibo_id = v_rid and u.movimiento_id = m.id and u.origen <> 'no' and u.suelto_el is null
                  and x.camino not in ('reverso', 'reverso_automatico')
                  and not exists (select 1 from asientos r where r.reversa_a = x.id and r.camino = 'reverso')) then
      raise exception using errcode = 'MX008',
        message = 'Ese gasto está unido a ese cargo: sepáralos (con su motivo), y queda dicho que son dos compras.';
    end if;
    v_no := fn_puente_en_banco_no(v_rid, m.id, v_motivo, v_quien);
    return fn_banco_resumen(m.id) || jsonb_build_object('no', true, 'recibo', v_rid);
  end if;

  -- quita_no
  select u.id into v_no from puente_en_banco u
   where u.recibo_id = v_rid and u.movimiento_id = m.id and u.origen = 'no' and u.suelto_el is null
   for update;
  if not found then
    raise exception using errcode = 'MX008',
      message = 'No habías dicho que ese gasto y ese cargo son dos compras: no hay nada que quitar.';
  end if;
  perform fn_puente_en_banco_soltar(v_no, 'dueno', v_quien);
  return fn_banco_resumen(m.id) || jsonb_build_object('quita_no', true, 'recibo', v_rid);
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_banco_unir_gasto(uuid, jsonb, text) from public, anon, authenticated, service_role;
$mx_l23$;

  v_paso := 'fn_banco_casar_con(uuid,jsonb,text)';
  execute $mx_l23$
create or replace function public.fn_banco_casar_con(p_movimiento uuid, p_con jsonb, p_motivo text default null)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  m       movimientos_banco;
  m2      movimientos_banco;
  v_sobra text;
  v_ases  uuid;
  v_lin   jsonb;
  v_clase text;
  v_ref   text;
  v_res   jsonb;
  v_pa    conciliacion_partidas;
  v_cobro cobros;
  v_resto numeric;
  v_otros jsonb;
  v_suma2 numeric;
  v_x     text;
  v_trf   jsonb;
  v_com   numeric;
  v_fee   text;
  v_q     prestamo_cuotas;
  v_p     prestamos;
  v_bc    banco_casados;
begin
  perform fn_banco_exigir_dueno();
  if p_con is null or jsonb_typeof(p_con) <> 'object' then
    raise exception using errcode = '22023', message = 'Con qué casa, como objeto JSON (lineas, asiento, recibo, cobro, partida_apertura o movimiento).';
  end if;
  select string_agg(k, ', ' order by k) into v_sobra from jsonb_object_keys(p_con) k
   where k not in ('lineas', 'asiento', 'recibo', 'cobro', 'partida_apertura', 'movimiento', 'movimientos', 'comision', 'corrige',
                   'cuota', 'diferencia', 'casado', 'une', 'separa', 'no', 'quita_no');
  if v_sobra is not null
     or (select count(*) from jsonb_object_keys(p_con) k
          where k not in ('movimientos', 'comision', 'corrige', 'diferencia', 'une', 'separa', 'no', 'quita_no')) <> 1
     -- (23-dic-2026, C-F44) «une», «separa», «no» y «quita_no»: solo con «recibo», y una sola
     or ((p_con ?| array['une', 'separa', 'no', 'quita_no']) and not p_con ? 'recibo')
     or (select count(*) from jsonb_object_keys(p_con) k where k in ('une', 'separa', 'no', 'quita_no')) > 1
     or (p_con ? 'movimientos' and not p_con ? 'partida_apertura')
     or ((p_con ? 'comision' or p_con ? 'corrige') and not p_con ? 'cobro')
     or (p_con ? 'comision' and p_con ? 'corrige')
     or (p_con ? 'diferencia' and not p_con ? 'cuota') then
    raise exception using errcode = '22023',
      message = 'Con qué casa: UNA de lineas, asiento, recibo, cobro, cuota, partida_apertura o movimiento (con partida_apertura, '
                'también movimientos: los otros movimientos que la suman con este; con cobro, su comision —el cobro con tarjeta '
                'depositado neto— o corrige —el cobro anotado por otro monto, con su motivo—; con cuota, su diferencia: '
                'capital o interes). O, en un movimiento ya casado, {"casado": …} con su motivo: por qué ese casado es correcto. '
                'O, con recibo, «une», «separa», «no» o «quita_no»: el gasto de Operaciones sin foto y el cargo que ya estaba '
                'registrado.';
  end if;
  -- (23-dic-2026, C-F44) EL GASTO DE OPERACIONES SIN FOTO Y EL CARGO QUE YA ESTABA REGISTRADO. Con {"recibo": N} y una de «une»,
  -- «separa», «no» o «quita_no» NO es «llegó su recibo» (no se reversa ni se postea nada): unirlos, separarlos o dejar dicho
  -- que no son la misma compra, sin tocar el asiento del cargo. Va ANTES del desvío de abajo.
  if p_con ?| array['une', 'separa', 'no', 'quita_no'] then
    return fn_banco_unir_gasto(p_movimiento, p_con, p_motivo);
  end if;
  -- (Ronda 4d) «ES CORRECTO, POR ESTO»: el motivo de un casado vivo que no lo
  -- tenía, escrito UNA vez (con su rastro en banco_historial). Es lo que pide
  -- EL CONTROL cuando lo que dice el banco del otro lado y lo que dice el
  -- libro se contradicen y de verdad es así (el cliente que le pagó a Edgar y
  -- él lo pasó a la empresa; el pase escrito a mano que el banco nombra de
  -- otra forma). Si no es correcto, se des-casa (fn_banco_descasar, con su
  -- motivo). No cambia ninguna cifra ni el casado: solo dice por qué.
  if p_con ? 'casado' then
    perform pg_advisory_xact_lock(820261001, hashtext('casar'));
    select * into m from movimientos_banco where id = p_movimiento for update;
    select * into v_bc from banco_casados bc
     where bc.id = (case when p_con->>'casado' ~ '^[0-9a-fA-F-]{36}$' then (p_con->>'casado')::uuid end)
       and bc.movimiento_id = p_movimiento and bc.deshecho_el is null
     for update;
    if not found then
      raise exception using errcode = 'MX008',
        message = 'Ese no es el casado vivo de este movimiento (su id está en v_banco_movimientos, o en el detalle del control).';
    end if;
    if fn_banco_limpio(p_motivo) is null then
      raise exception using errcode = '22023',
        message = 'Di por qué ese casado es correcto (el motivo): queda escrito con él. Si no lo es, des-cásalo (fn_banco_descasar).';
    end if;
    if fn_banco_limpio(v_bc.motivo) is not null then
      raise exception using errcode = 'MX008', message = format('Ese casado ya tiene su motivo: «%s».', v_bc.motivo);
    end if;
    perform fn_banco_marca('motivo:' || v_bc.id);
    update banco_casados set motivo = fn_banco_limpio(p_motivo) where id = v_bc.id;
    perform fn_banco_marca(null);
    return fn_banco_resumen(p_movimiento) || jsonb_build_object('casado', v_bc.id, 'motivo', fn_banco_limpio(p_motivo));
  end if;
  -- Llegó su ticket: el cargo ya clasificado cambia la clasificación por él.
  select * into m from movimientos_banco where id = p_movimiento;
  if found and m.estado = 'casado' and m.casado_clase = 'clasificado' and (p_con ?| array['lineas', 'asiento', 'recibo']) then
    return fn_banco_cambiar_por_ticket(p_movimiento, p_con, p_motivo);
  end if;
  -- Una partida en tránsito de la apertura que el banco trajo ANTES del
  -- corte (ignorada al entrar: el statement de la tarjeta, o del banco,
  -- cortó antes del 30-sep): casa con su partida, sin tocar el libro (ver
  -- fn_banco_apertura_previas). Antes: «ya está ignorado… primero se
  -- des-casa», y des-casarlo decía «es de antes del corte»: un círculo.
  if found and p_con ? 'partida_apertura' and not p_con ? 'movimientos' and m.estado = 'ignorado'
     and m.fecha < fn_puente_corte() and m.duplicado is null and m.monto <> 0
     and not exists (select 1 from archivos_banco a where a.id = m.archivo_id and a.retirado_el is not null) then
    perform pg_advisory_xact_lock(820261001, hashtext('casar'));
    select * into m from movimientos_banco where id = p_movimiento for update;
    select pa.* into v_pa
      from conciliacion_partidas pa join conciliaciones c on c.id = pa.conciliacion_id
     where pa.id = (case when p_con->>'partida_apertura' ~ '^[0-9a-fA-F-]{36}$' then (p_con->>'partida_apertura')::uuid end)
       and c.tipo = 'apertura' and c.estado = 'confirmada' and c.cuenta = m.cuenta
       and pa.lado = 'libro' and pa.asiento_id is null and pa.clase <> 'error'
     for update of pa;
    if not found then
      raise exception using errcode = 'MX008',
        message = 'Esa no es una partida en tránsito de la apertura de esta cuenta (la conciliación de apertura tiene que estar '
                  'confirmada).';
    end if;
    select v_pa.monto - coalesce(sum(mm.monto), 0) into v_resto
      from banco_casados bc join movimientos_banco mm on mm.id = bc.movimiento_id
     where bc.clase = 'apertura' and bc.deshecho_el is null and bc.referencia = v_pa.id::text;
    if v_resto <> m.monto
       or (v_pa.cheque is not null and fn_banco_cheque_num(m.cheque, m.descripcion) is not null
           and fn_banco_cheque_num(m.cheque, m.descripcion) <> nullif(ltrim(v_pa.cheque, '0'), '')) then
      raise exception using errcode = 'MX008',
        message = format('No cuadra con la partida en tránsito de la apertura (%s del %s): faltan %s de ella y el movimiento (del %s, '
                         'antes del corte) es de %s%s.', coalesce(v_pa.descripcion, 'la partida'), v_pa.fecha, v_resto, m.fecha,
                         m.monto, case when v_pa.cheque is not null then format(', y ella es el cheque %s', v_pa.cheque) else '' end);
    end if;
    -- (ronda 4d: EL CRITERIO, como abajo)
    if fn_banco_limpio(p_motivo) is null then
      v_x := fn_banco_criterio_libro(m, null, 'apertura')->>'contradice';
      if v_x is not null then
        raise exception using errcode = 'MX008',
          message = format('No se casa con la partida de la apertura sin su motivo: %s. Si de verdad es ella, dilo en el motivo.', v_x);
      end if;
    end if;
    perform fn_banco_casar_lineas(m.id, 'apertura', v_pa.id::text, null, '[]'::jsonb,
                                  'Apertura: Edgar casó la partida en tránsito del 30-sep con el movimiento que el banco trajo antes '
                                  'del corte (estaba ignorado)', false, false, p_motivo);
    return fn_banco_resumen(p_movimiento);
  end if;
  m := fn_banco_tomar(p_movimiento);
  -- (Ronda 4d) EL COBRO QUE LA APP REGISTRÓ CON ESTE MOVIMIENTO (y que no
  -- casó solo): su asiento ya tiene este dinero. Solo se casa con ESE cobro
  -- (con su motivo, si EL CRITERIO lo pide); con otra cosa lo metería dos
  -- veces: se anula antes (fn_cobro_anular, con su motivo).
  v_x := fn_banco_cobro_reclama(m.id);
  if v_x is not null
     and not (p_con ? 'cobro' and not p_con ? 'corrige'
              and exists (select 1 from cobros c
                           where c.id = (case when p_con->>'cobro' ~ '^[0-9a-fA-F-]{36}$' then (p_con->>'cobro')::uuid end)
                             and c.movimiento_id = m.id::text and c.estado = 'vigente')) then
    raise exception using errcode = 'MX008',
      message = format('La app registró %s con este movimiento: su asiento ya tiene este dinero. Si es ese cobro, cásalo con él '
                       '({"cobro": …}); si no, anúlalo antes (fn_cobro_anular, con su motivo) y casa este movimiento con lo que es.',
                       v_x);
  end if;

  -- (Ronda 4) LA CUOTA DEL PRÉSTAMO YA REGISTRADA (con el statement, antes
  -- que el banco) y el cargo por OTRO monto: la cuota redondeada (1,050.00
  -- por 1,029.33) o con un recargo. Es esa cuota: se anula (su asiento se
  -- reversa) y se registra otra vez con este cargo, con la diferencia a
  -- capital (lo pagado de más) o a interés (el recargo), y casada con él.
  -- Por el mismo monto, casa con su asiento sin más.
  if p_con ? 'cuota' then
    select q.* into v_q from prestamo_cuotas q
     where q.id = (case when p_con->>'cuota' ~ '^[0-9a-fA-F-]{36}$' then (p_con->>'cuota')::uuid end)
     for update;
    if not found or v_q.anulada_el is not null or v_q.movimiento_id is not null then
      raise exception using errcode = 'MX008', message = 'Esa cuota no existe, está anulada o ya tiene su cargo del banco.';
    end if;
    select p.* into v_p from prestamos p where p.id = v_q.prestamo_id;
    if m.monto >= 0 or v_p.cuenta_banco is distinct from m.cuenta or abs(v_q.fecha - m.fecha) > 10 then
      raise exception using errcode = 'MX008',
        message = format('La cuota de %s del %s se paga desde %s y a 10 días o menos de su fecha: este movimiento (%s %s, %s) no es '
                         'su cargo.', v_p.prestamista, v_q.fecha, v_p.cuenta_banco, m.cuenta, m.fecha, m.monto);
    end if;
    if -m.monto = v_q.monto then
      return fn_banco_casar_con(p_movimiento, jsonb_build_object('asiento', v_q.asiento_id), p_motivo);
    end if;
    v_com := -m.monto - v_q.monto;
    if coalesce(p_con->>'diferencia', '') not in ('capital', 'interes')
       or (p_con->>'diferencia' = 'capital' and v_q.capital + v_com < 0)
       or (p_con->>'diferencia' = 'interes' and v_q.interes + v_com < 0) then
      raise exception using errcode = 'MX008',
        message = format('El banco cobró %s y la cuota está registrada por %s: di a dónde va la diferencia (%s): "diferencia": '
                         '"capital" (lo pagado de más) o "interes" (un recargo), según el statement del prestamista. Si el statement '
                         'reparte otra cosa, des-cásala y regístrala con sus cifras.', -m.monto, v_q.monto, v_com);
    end if;
    -- (Ronda 5) Si la cuota registrada está DENTRO de una conciliación
    -- confirmada de su banco (su línea era un cargo en circulación al
    -- corte), rehacerla la cambiaría: se reabre antes, como con un casado.
    select format('La cuota del %s está dentro de la conciliación de %s al %s, confirmada (su cargo estaba en circulación al corte): '
                  'reábrela antes (fn_conciliacion_reabrir, con su motivo), vuelve a pulsar, y concíliala otra vez.',
                  v_q.fecha, cc.cuenta, cc.fecha_corte)
      into v_x
      from conciliaciones cc
     where cc.cuenta = v_p.cuenta_banco and cc.estado = 'confirmada' and cc.tipo = 'normal' and cc.fecha_corte >= v_q.fecha
     order by cc.fecha_corte limit 1;
    if v_x is not null then
      raise exception using errcode = 'MX008', message = v_x;
    end if;
    perform fn_reversar_interno(v_q.asiento_id,
                                format('El banco cobró %s y no %s: la cuota se registra otra vez con su cargo (la diferencia a %s)',
                                       -m.monto, v_q.monto, p_con->>'diferencia'),
                                'reverso', jsonb_build_object('funcion', 'fn_banco_casar_con', 'cuota', v_q.id, 'movimiento', m.id));
    perform fn_banco_marca('cuota:' || v_q.id);
    update prestamo_cuotas
       set anulada_motivo = format('El banco cobró %s (no %s) el %s: se registra otra vez con su cargo', -m.monto, v_q.monto, m.fecha)
     where id = v_q.id;
    perform fn_banco_marca(null);
    -- (Ronda 5) La que la sustituye entra aunque haya cuotas posteriores si
    -- el capital no cambia (la diferencia a interés: el saldo de las que
    -- siguen no se mueve); fn_prestamo_cuota lo comprueba con esta marca de
    -- la transacción. A capital con cuotas posteriores, no (MX008, y nada
    -- queda a medias): se anula antes la posterior (fn_prestamo_cuota_anular).
    perform set_config('mx_banco.cuota_sustituye', v_q.id::text, true);
    v_res := fn_prestamo_cuota(v_p.id, m.id, null, null,
                               (v_q.capital + case when p_con->>'diferencia' = 'capital' then v_com else 0 end)::text,
                               (v_q.interes + case when p_con->>'diferencia' = 'interes' then v_com else 0 end)::text,
                               coalesce(fn_banco_limpio(p_motivo),
                                        format('La cuota del %s (registrada por %s), con el cargo del banco: la diferencia (%s) a %s',
                                               v_q.fecha, v_q.monto, v_com, p_con->>'diferencia')))
             || jsonb_build_object('anulada', v_q.id);
    perform set_config('mx_banco.cuota_sustituye', '', true);
    return v_res;
  end if;

  if p_con ? 'movimiento' then
    -- La transferencia con sus dos lados.
    select * into m2 from movimientos_banco where id = (p_con->>'movimiento')::uuid for update;
    if not found or m2.estado <> 'pendiente' or m2.cuenta = m.cuenta or m2.monto <> -m.monto
       or not fn_banco_es_propia(m.cuenta) or not fn_banco_es_propia(m2.cuenta) then
      raise exception using errcode = 'MX008',
        message = 'El otro lado de una transferencia es un movimiento pendiente de OTRA cuenta propia por el mismo monto con el '
                  'signo contrario.';
    end if;
    -- (ronda 4d: el otro lado que la app registró como un cobro, tampoco)
    v_x := fn_banco_cobro_reclama(m2.id);
    if v_x is not null then
      raise exception using errcode = 'MX008',
        message = format('La app registró %s con el otro lado (%s del %s): su asiento ya tiene ese dinero. Si no es su cobro, anúlalo '
                         'antes (fn_cobro_anular, con su motivo) y los dos casan solos.', v_x, m2.cuenta, m2.fecha);
    end if;
    if m.monto > 0 then   -- el asiento sale del lado que sale
      v_ases := m.id; m := m2; m2 := (select x from movimientos_banco x where x.id = v_ases);
    end if;
    -- (Ronda 4b) Si el banco dice que el dinero fue a (o vino de) OTRA
    -- cuenta —una cuenta personal de Edgar dada de alta, u otra cuenta de la
    -- empresa que no es esta—, juntarlos como una transferencia pide su
    -- motivo escrito: la de Edgar es patrimonio del accionista, no dinero
    -- entre cuentas propias.
    -- (Ronda 4c) Con EL CRITERIO de los dos lados (fn_banco_lados): también
    -- un número que no se conoce y alguien que el banco nombra sin número.
    -- Antes el número que no se conocía pasaba sin motivo: el pase de Chase
    -- a ····7781 se juntaba a mano con el depósito de la reserva «FROM EDGAR
    -- M MARTINEZ» como un pase 1010 → 1030, y la bandeja lo ofrecía así.
    if fn_banco_limpio(p_motivo) is null then
      v_ref := fn_banco_lados(fn_banco_otro_lado(m), m.cuenta, fn_banco_otro_lado(m2), m2.cuenta)->>'contradice';
      if v_ref is not null then
        raise exception using errcode = 'MX008',
          message = format('No se juntan como una transferencia sin su motivo: %s. Si de verdad son el mismo dinero, dilo en el motivo.',
                           v_ref);
      end if;
    end if;
    -- (su fecha, nunca dentro de una conciliación confirmada de sus
    -- cuentas: fn_banco_tr_fecha)
    v_trf := fn_banco_tr_fecha(m.fecha, m.cuenta, m2.fecha, m2.cuenta, m.monto);
    if v_trf ? 'bloqueo' then
      raise exception using errcode = 'MX008', message = format('No se casa todavía: %s.', v_trf->>'bloqueo');
    end if;
    v_res := fn_banco_asiento('movimientos_banco', m.id::text, (v_trf->>'fecha')::date,
               format('Transferencia entre cuentas propias: %s → %s (%s)', m.cuenta, m2.cuenta, coalesce(m.descripcion, '')),
               jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('cuenta', m.cuenta, 'monto', m.monto::text,
                                                                      'memo', left(m.descripcion, 200))),
                                 jsonb_strip_nulls(jsonb_build_object('cuenta', m2.cuenta, 'monto', m2.monto::text,
                                                                      'memo', left(m2.descripcion, 200)))),
               fn_banco_proc(m, 'fn_banco_casar_con', 'R3 transferencia (Edgar eligió los dos lados)')
               || jsonb_strip_nulls(jsonb_build_object('otro_lado', fn_banco_proc(m2, 'fn_banco_casar_con', 'R3')->'movimiento',
                                                       'motivo_edgar', fn_banco_limpio(p_motivo), 'fecha_nota', v_trf->>'nota',
                                                       'fecha_por', v_trf->'por')));
    perform fn_banco_casar_lineas(m.id, 'transferencia', m2.id::text, (v_res->>'id')::uuid,
                                  jsonb_build_array(jsonb_build_object('asiento_id', (v_res->>'id')::uuid, 'orden', 1)),
                                  'R3 transferencia: Edgar eligió los dos lados', false, true, p_motivo);
    perform fn_banco_casar_lineas(m2.id, 'transferencia', m.id::text, (v_res->>'id')::uuid,
                                  jsonb_build_array(jsonb_build_object('asiento_id', (v_res->>'id')::uuid, 'orden', 2)),
                                  'R3 transferencia: Edgar eligió los dos lados', false, false, p_motivo);
    return fn_banco_resumen(p_movimiento);
  end if;

  if p_con ? 'partida_apertura' then
    -- Una partida en tránsito de la apertura (lo que QuickBooks tenía al
    -- 30-sep): este movimiento por lo que falta de ella; o este y OTROS
    -- pendientes de la cuenta que la suman («movimientos»: el depósito del
    -- 30 que el banco trajo en dos), cada uno con su casado; o, con su
    -- motivo escrito, una parte (el resto llegará en otro). Antes solo el
    -- mismo monto, uno a uno: el depósito partido no tenía cómo casar y la
    -- bandeja llevaba a meterlo otra vez como un aporte.
    select pa.* into v_pa
      from conciliacion_partidas pa join conciliaciones c on c.id = pa.conciliacion_id
     where pa.id = (case when p_con->>'partida_apertura' ~ '^[0-9a-fA-F-]{36}$' then (p_con->>'partida_apertura')::uuid end)
       and c.tipo = 'apertura' and c.estado = 'confirmada' and c.cuenta = m.cuenta
       and pa.lado = 'libro' and pa.asiento_id is null and pa.clase <> 'error'
     for update of pa;
    if not found then
      raise exception using errcode = 'MX008',
        message = 'Esa no es una partida en tránsito de la apertura de esta cuenta (la conciliación de apertura tiene que estar '
                  'confirmada).';
    end if;
    select v_pa.monto - coalesce(sum(mm.monto), 0) into v_resto
      from banco_casados bc join movimientos_banco mm on mm.id = bc.movimiento_id
     where bc.clase = 'apertura' and bc.deshecho_el is null and bc.referencia = v_pa.id::text;
    v_otros := '[]'::jsonb;
    if p_con ? 'movimientos' then
      if jsonb_typeof(p_con->'movimientos') is distinct from 'array' or jsonb_array_length(p_con->'movimientos') = 0 then
        raise exception using errcode = '22023', message = 'movimientos es una lista de los otros movimientos (sus id) que suman la partida.';
      end if;
      for v_x in select distinct x.v from jsonb_array_elements_text(p_con->'movimientos') as x(v) where x.v <> m.id::text loop
        m2 := fn_banco_tomar(case when v_x ~ '^[0-9a-fA-F-]{36}$' then v_x::uuid end);
        if m2.cuenta <> m.cuenta or sign(m2.monto) <> sign(m.monto) then
          raise exception using errcode = 'MX008',
            message = format('El movimiento del %s por %s no es de %s o va en el otro sentido: no suma esta partida.', m2.fecha, m2.monto,
                             m.cuenta);
        end if;
        v_otros := v_otros || jsonb_build_array(m2.id);
        v_suma2 := coalesce(v_suma2, 0) + m2.monto;
      end loop;
    end if;
    -- (Ronda 4d) EL CRITERIO: si el banco dice que este dinero viene de (o
    -- va a) una cuenta de la empresa o la personal de Edgar, no es la partida
    -- de QuickBooks (el cheque de un cliente, el cheque a un proveedor): solo
    -- con su motivo. La regla automática de la apertura tampoco lo casa
    -- solo, y la bandeja lo pide.
    if fn_banco_limpio(p_motivo) is null then
      v_x := fn_banco_criterio_libro(m, null, 'apertura')->>'contradice';
      if v_x is not null then
        raise exception using errcode = 'MX008',
          message = format('No se casa con la partida de la apertura sin su motivo: %s. Si de verdad es ella, dilo en el motivo.', v_x);
      end if;
    end if;
    if m.monto + coalesce(v_suma2, 0) = v_resto then
      null;   -- exacto: lo que falta de la partida
    elsif jsonb_array_length(v_otros) = 0 and sign(m.monto) = sign(v_resto) and abs(m.monto) < abs(v_resto)
          and v_pa.cheque is null and fn_banco_limpio(p_motivo) is not null then
      null;   -- una parte, con su motivo
    else
      raise exception using errcode = 'MX008',
        message = format('No cuadra con la partida en tránsito de la apertura (%s del %s): faltan %s de ella y %s %s. Si el banco la '
                         'trajo en partes, casa juntos los movimientos que la suman ({"partida_apertura": "…", "movimientos": '
                         '[los otros]}), o esta parte sola con su motivo escrito.', coalesce(v_pa.descripcion, 'la partida'),
                         v_pa.fecha, v_resto, case when jsonb_array_length(v_otros) > 0 then 'estos movimientos suman' else 'el movimiento es de' end,
                         m.monto + coalesce(v_suma2, 0));
    end if;
    perform fn_banco_casar_lineas(m.id, 'apertura', v_pa.id::text, null, '[]'::jsonb,
                                  case when jsonb_array_length(v_otros) > 0
                                       then 'Apertura: Edgar eligió la partida en tránsito del 30-sep (llegó en varios movimientos)'
                                       when m.monto <> v_resto
                                       then 'Apertura: Edgar eligió la partida en tránsito del 30-sep (una parte, con su motivo)'
                                       else 'Apertura: Edgar eligió la partida en tránsito del 30-sep' end,
                                  false, false, p_motivo);
    for v_x in select x.v from jsonb_array_elements_text(v_otros) as x(v) loop
      perform fn_banco_casar_lineas(v_x::uuid, 'apertura', v_pa.id::text, null, '[]'::jsonb,
                                    'Apertura: Edgar eligió la partida en tránsito del 30-sep (llegó en varios movimientos)',
                                    false, false, p_motivo);
    end loop;
    return fn_banco_resumen(p_movimiento)
           || case when jsonb_array_length(v_otros) > 0 then jsonb_build_object('tambien', v_otros) else '{}'::jsonb end;
  end if;

  if p_con ? 'lineas' then
    v_lin := p_con->'lineas';
    if jsonb_typeof(v_lin) is distinct from 'array' or jsonb_array_length(v_lin) = 0 then
      raise exception using errcode = '22023', message = 'lineas es una lista de {asiento_id, orden}.';
    end if;
    v_ases := (v_lin->0->>'asiento_id')::uuid;
  elsif p_con ? 'asiento' then
    v_ases := (p_con->>'asiento')::uuid;
    v_lin := fn_banco_lineas_de(v_ases, m.cuenta);
  elsif p_con ? 'recibo' then
    select r.contabilizado_en into v_ases from recibos r
     where r.id = (case when p_con->>'recibo' ~ '^-?[0-9]{1,18}$' then (p_con->>'recibo')::bigint end);
    if v_ases is null then
      raise exception using errcode = 'MX008', message = format('El recibo %s no está en el libro (míralo en la bandeja de los puentes).',
                                                                p_con->>'recibo');
    end if;
    v_lin := fn_banco_lineas_de(v_ases, m.cuenta);
  else
    select c.* into v_cobro from cobros c where c.id = (p_con->>'cobro')::uuid;
    if not found or v_cobro.estado <> 'vigente' or v_cobro.contabilizado_en is null then
      raise exception using errcode = 'MX008', message = 'Ese cobro no existe, está anulado o no está en el libro.';
    end if;
    if v_cobro.movimiento_id is not null and v_cobro.movimiento_id <> m.id::text then
      raise exception using errcode = 'MX008',
        message = format('Ese cobro ya está casado con otro movimiento del banco (%s): el mismo dinero no entra dos veces.',
                         v_cobro.movimiento_id);
    end if;
    -- (Ronda 4c) EL CRITERIO: un depósito que nombra una cuenta de la
    -- empresa por su número no es el cobro de un cliente: solo con su motivo
    -- (y la bandeja lo pide).
    if fn_banco_limpio(p_motivo) is null and not p_con ? 'corrige' then
      perform fn_banco_cobro_propia(m, 'el motivo (p_motivo)');
    end if;
    -- (Ronda 4) EL COBRO ANOTADO POR OTRO MONTO (el cheque anotado por
    -- 2,500.00 que era de 2,050.00): «corrige», con su motivo, lo anula y
    -- registra el bueno con este depósito, a lo mismo que iba (una factura
    -- o el anticipo de una obra). Antes la bandeja ni lo nombraba: ofrecía
    -- la factura de OTRO cliente y el cobro anotado quedaba en tránsito
    -- para siempre.
    if p_con ? 'corrige' then
      if fn_banco_limpio(p_motivo) is null then
        raise exception using errcode = '22023',
          message = 'Corregir un cobro anotado por otro monto dice por qué (motivo): se anula y se registra el bueno con este depósito.';
      end if;
      if v_cobro.movimiento_id is not null then
        raise exception using errcode = 'MX008', message = 'Ese cobro ya está casado con este movimiento: no hay nada que corregir.';
      end if;
      if (select count(*) from aplicaciones_cobro x where x.cobro_id = v_cobro.id) <> 1
         or exists (select 1 from aplicaciones_cobro x where x.cobro_id = v_cobro.id and (x.desde_anticipo or x.descuento <> 0)) then
        raise exception using errcode = 'MX008',
          message = format('Ese cobro (del %s por %s) va a varias facturas, o con descuento: anúlalo (fn_cobro_anular, con su motivo) '
                           'y registra el bueno con este depósito eligiendo a qué va (fn_banco_cobrar).', v_cobro.fecha,
                           v_cobro.monto);
      end if;
      select jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
               'factura_id', x.factura_id, 'proyecto_id', case when x.factura_id is null then x.proyecto_id end,
               'monto', m.monto::text, 'es_retencion', case when x.es_retencion then true end)))
        into v_otros
        from aplicaciones_cobro x where x.cobro_id = v_cobro.id;
      perform fn_cobro_anular(v_cobro.id, format('Anotado por %s y el banco depositó %s el %s: %s', v_cobro.monto, m.monto, m.fecha,
                                                 fn_banco_limpio(p_motivo)));
      return fn_banco_cobrar(m.id, v_otros, format('Corrige el cobro del %s por %s (anulado): %s', v_cobro.fecha, v_cobro.monto,
                                                   fn_banco_limpio(p_motivo)))
             || jsonb_build_object('anulado', v_cobro.id);
    end if;
    v_ases := v_cobro.contabilizado_en;
    v_lin := fn_banco_lineas_de(v_ases, m.cuenta);
    -- (Ronda 4) EL COBRO CON TARJETA DEPOSITADO NETO DE SU COMISIÓN, ya
    -- anotado por el bruto (o des-casado después de cobrarlo): se casa con
    -- él y la comisión entra como su anexo (Dr la cuenta de los cargos del
    -- banco / Cr el banco), como en fn_banco_cobrar, con su tope (3.5 % más
    -- 0.30 del cobro). Antes «las líneas suman 1000.00 y el movimiento es de
    -- 970.70» y no había vuelta a su cobro.
    if p_con ? 'comision' then
      v_com := fn_puente_monto(p_con->>'comision', 'La comisión');
      if v_lin is null or v_com <= 0 or v_cobro.monto - m.monto <> v_com
         or v_com > round(0.035 * v_cobro.monto + 0.30, 2) then
        raise exception using errcode = 'MX008',
          message = format('La comisión de un cobro con tarjeta es lo que el procesador se quedó: el cobro (%s) menos el depósito (%s), '
                           'y como mucho un 3.5 %% más 0.30 del cobro (%s). Con %s no casa; si el cobro está anotado por otro monto, '
                           'corrígelo ({"cobro": …, "corrige": true}, con su motivo).', v_cobro.monto, m.monto,
                           round(0.035 * v_cobro.monto + 0.30, 2), v_com);
      end if;
      v_fee := coalesce((select d.cuenta from banco_descriptores d where d.clave = 'cargo_banco'), '6130');
      if fn_puente_cuenta_mal(v_fee) is not null then
        raise exception using errcode = 'MX004', message = format('La comisión va a %s: %s.', v_fee, fn_puente_cuenta_mal(v_fee));
      end if;
      v_res := fn_banco_asiento('movimientos_banco', m.id::text, m.fecha,
                 format('Comisión del cobro con tarjeta (%s): %s', v_com, coalesce(m.descripcion, m.memo, '')),
                 jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('cuenta', m.cuenta, 'monto', (-v_com)::text,
                                                                        'memo', left(m.descripcion, 200))),
                                   jsonb_strip_nulls(jsonb_build_object('cuenta', v_fee, 'monto', v_com::text,
                                                                        'memo', left('Comisión · ' || coalesce(m.descripcion, ''), 200)))),
                 fn_banco_proc(m, 'fn_banco_casar_con', 'R2 comisión del cobro con tarjeta')
                 || jsonb_build_object('anexo', 'comision', 'cobro', v_cobro.id)
                 -- (ronda 4: su porcentaje y su tope, como en fn_banco_cobrar)
                 || jsonb_build_object('comision', v_com, 'bruto', v_cobro.monto, 'tope', round(0.035 * v_cobro.monto + 0.30, 2),
                                       'pct', round(100 * v_com / v_cobro.monto, 2)));
      v_lin := v_lin || fn_banco_lineas_de((v_res->>'id')::uuid, m.cuenta);
      perform fn_banco_casar_lineas(m.id, 'cobro', v_cobro.id::text, v_ases, v_lin,
                                    format('Edgar eligió: el cobro, depositado neto de %s de comisión → %s', v_com, v_fee),
                                    false, false, p_motivo);
      return fn_banco_resumen(p_movimiento) || jsonb_build_object('comision', v_res->>'numero');
    end if;
  end if;
  if v_lin is null then
    raise exception using errcode = 'MX008',
      message = format('Ese asiento no tiene líneas libres en %s (la cuenta del movimiento): no casa.', m.cuenta);
  end if;
  v_clase := coalesce(fn_banco_clase_de(v_ases), 'asiento');
  -- (Ronda 4c) EL CRITERIO: un cobro, con un depósito que nombra una cuenta
  -- de la empresa por su número, pide su motivo (como arriba).
  if v_clase = 'cobro' and fn_banco_limpio(p_motivo) is null then
    perform fn_banco_cobro_propia(m, 'el motivo (p_motivo)');
  end if;
  -- (Ronda 4d) EL CRITERIO CONTRA EL LIBRO, con lo que ya estaba en él: un
  -- asiento escrito a mano, una cuota, un cobro, lo que sea (la línea de
  -- una transferencia del banco, abajo, con los dos movimientos). Si lo que
  -- dice el banco del otro lado y lo que dice el asiento se contradicen
  -- —el pase a mano 1010 → 1030 y el banco que dice que el dinero vino de la
  -- cuenta personal de Edgar; la aportación a mano y el pase desde la
  -- reserva—, «Confirmar cruce» pide su motivo (y la bandeja lo marca).
  if v_clase not in ('transferencia', 'recibo', 'devolucion') and fn_banco_limpio(p_motivo) is null then
    v_x := fn_banco_criterio_libro(m, v_ases, v_clase)->>'contradice';
    if v_x is not null then
      raise exception using errcode = 'MX008',
        message = format('No se casa con %s sin su motivo: %s. Si de verdad es esto, dilo en el motivo; si no, cásalo o clasifícalo '
                         'por lo que es.', (select a.numero from asientos a where a.id = v_ases), v_x);
    end if;
  end if;
  if v_clase = 'transferencia' then
    -- El otro lado de una transferencia ya posteada: con ESE asiento.
    if jsonb_array_length(v_lin) <> 1 then
      raise exception using errcode = 'MX008',
        message = 'El otro lado de una transferencia casa con UNA línea: la de esta cuenta en ese asiento.';
    end if;
    -- (Ronda 4c) EL CRITERIO: si este movimiento y el que posteó la
    -- transferencia se contradicen (fn_banco_lados_linea: uno nombra una
    -- personal, un número que no se conoce, otra cuenta, o a alguien sin
    -- número), se casa solo con su motivo, y la bandeja lo pide.
    if fn_banco_limpio(p_motivo) is null then
      v_ref := fn_banco_lados_linea(m, (v_lin->0->>'asiento_id')::uuid)->>'contradice';
      if v_ref is not null then
        raise exception using errcode = 'MX008',
          message = format('No se casa como el otro lado de esa transferencia sin su motivo: %s. Si de verdad es el mismo dinero, dilo '
                           'en el motivo.', v_ref);
      end if;
    end if;
    perform fn_banco_casar_transferencia(m.id, (v_lin->0->>'asiento_id')::uuid, (v_lin->0->>'orden')::int,
                                         'R3 la otra mitad de la transferencia: Edgar la eligió', false, p_motivo);
    return fn_banco_resumen(p_movimiento);
  end if;
  select case when v_clase in ('recibo', 'cobro', 'devolucion', 'cuota_prestamo') then a.origen_id else a.numero end
    into v_ref from asientos a where a.id = v_ases;
  perform fn_banco_casar_lineas(m.id, v_clase, v_ref, v_ases, v_lin, 'Edgar eligió: ' || v_clase, false, false, p_motivo);
  return fn_banco_resumen(p_movimiento);
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_banco_casar_con(uuid, jsonb, text) from public, anon, authenticated, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_banco_casar_con(uuid, jsonb, text) to authenticated;
$mx_l23$;

  v_paso := 'fn_banco_clasificar(uuid,jsonb,text)';
  execute $mx_l23$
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
    v_l := p_lineas->0;
    if jsonb_array_length(p_lineas) <> 1 or m.monto >= 0 or coalesce(v_l->>'recibo', '') !~ '^-?[0-9]{1,18}$'
       or exists (select 1 from jsonb_object_keys(v_l) k where k not in ('recibo', 'exacto', 'cuenta', 'proyecto_id', 'co')) then
      raise exception using errcode = '22023',
        message = 'Con un gasto de Operaciones sin foto se registra un CARGO, en una sola línea: {"recibo": N} (la cuenta, la obra y el '
                  'CO son los de ese gasto; sin monto, tercero ni factura).';
    end if;
    v_rid := (v_l->>'recibo')::bigint;
    v_exacto := coalesce(v_l->>'exacto', '') = 'true';
    -- (c3 tiene que saber leer el enlace: con el de antes, la foto que llegara después metería ese gasto otra vez; y la regla es
    -- de la Bandeja nueva, c17, que se pega después de esta capa: se la llama por su nombre)
    if fn_puente_version() < 2026122001 or to_regprocedure('public.fn_puente_recibo_en_banco(bigint)') is null
       or to_regprocedure('public.fn_bandeja_sin_foto(uuid)') is null then
      raise exception using errcode = 'MX008',
        message = 'Registrar un cargo con su gasto de Operaciones sin foto pide el c3-puentes.sql y la Bandeja (c17-bandeja.sql) del '
                  '20-dic-2026 o posteriores: pégalos antes (con el c3 de antes, la foto que llegara después metería ese gasto otra vez).';
    end if;
    select * into v_sfr from recibos where id = v_rid for update;
    if not found then
      raise exception using errcode = 'MX008', message = format('El gasto %s de Operaciones ya no existe.', v_rid);
    end if;
    perform fn_puente_recibo_candados(v_rid);
    select k.* into v_sfk
      from mapeo_categoria_recibo mc
      join cuentas k on k.codigo = mc.cuenta
     where mc.categoria = fn_puente_normalizar(v_sfr.categoria);
    if v_sfk.codigo is null or fn_puente_cuenta_gasto_mal(v_sfk.codigo) is not null then
      raise exception using errcode = 'MX008',
        message = format('El gasto %s de Operaciones no tiene una cuenta de gasto por su categoría («%s»): corrígela en el gasto.', v_rid,
                         coalesce(v_sfr.categoria, 'sin categoría'));
    end if;
    if (v_l ? 'cuenta' and (v_l->>'cuenta') is distinct from v_sfk.codigo)
       or (v_l ? 'proyecto_id' and (v_l->>'proyecto_id') is distinct from nullif(btrim(v_sfr.proyecto_id), ''))
       or (v_l ? 'co' and (v_l->>'co') is distinct from nullif(btrim(v_sfr.co), '')) then
      raise exception using errcode = 'MX008',
        message = format('Con el gasto %s de Operaciones, la cuenta, la obra y el CO son los de ese gasto (%s, %s%s), y llegaron otros: '
                         'vuelve a abrir su tarjeta.', v_rid, v_sfk.codigo, coalesce(nullif(btrim(v_sfr.proyecto_id), ''), 'sin obra'),
                         coalesce(', CO ' || nullif(btrim(v_sfr.co), ''), ''));
    end if;
    p_lineas := jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
      'cuenta', v_sfk.codigo,
      'proyecto_id', case when v_sfk.regla_obra <> 'prohibida' then nullif(btrim(v_sfr.proyecto_id), '') end,
      'co', case when v_sfk.regla_obra <> 'prohibida' then nullif(btrim(v_sfr.co), '') end,
      'memo', left(concat_ws(' · ', 'Gasto de Operaciones sin foto', 'recibo ' || v_rid, nullif(btrim(v_sfr.proveedor), ''),
                             nullif(left(btrim(regexp_replace(coalesce(v_sfr.notas, ''), '\s+', ' ', 'g')), 80), ''),
                             case when v_sfk.regla_obra = 'prohibida' then 'obra ' || nullif(btrim(v_sfr.proyecto_id), '') end), 200))));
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
  if v_rid is not null then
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
           where l.monto = m.monto) x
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
       and not (coalesce(m.propuesta->'descartados', '[]'::jsonb) ? (l.asiento_id::text || ':' || l.orden))
       and not exists (select 1 from movimientos_banco o
                        where o.cuenta = m.cuenta and o.monto = l.monto and o.estado = 'pendiente' and o.id <> m.id
                          and o.fecha between l.fdoc - 10 and l.fdoc + 70
                          and fn_banco_ventana(o.fecha, o.fecha_transaccion, o.cheque, l.fdoc, l.monto, false, v_tipo, null, l.texto)
                              is not null);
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
       -- cuadran (se eligió entre ellos; el que no era sigue esperando su cargo), ni un recibo de otro total. Otro recibo de ESE
       -- monto que espera un dato sí frena, como siempre
       and (v_rid is null
            or (-round(r.total, 2) = m.monto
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
  v_lineas := jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('cuenta', m.cuenta, 'monto', m.monto::text,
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
  if v_suma <> abs(m.monto) then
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
             coalesce(v_motivo, case when v_rid is not null then format('Con su gasto de Operaciones sin foto (recibo %s)', v_rid)
                                     else 'Clasificado por Edgar' end) || ': ' || coalesce(m.descripcion, m.memo, ''), v_lineas,
             fn_banco_proc(m, 'fn_banco_clasificar', coalesce(m.propuesta->>'regla', 'R10') || ' clasificado por Edgar')
             || jsonb_strip_nulls(jsonb_build_object('motivo_edgar', v_motivo, 'propuesta', m.propuesta->>'motivo',
                                                     -- (ronda 4b: la cuenta personal de Edgar dada de alta que
                                                     -- nombra el banco: el cuadre 52 la conoce)
                                                     'cuenta_personal', case when v_personal then v_ol->>'ultimos4' end,
                                                     'cuenta_personal_nombre', case when v_personal then v_ol->>'nombre' end))
             -- (20-dic-2026, C-F43) EL ENLACE: el gasto de Operaciones sin foto con que entra este cargo, su línea, su monto y
             -- el papel como es hoy. c3 lo lee de aquí (fn_puente_recibo_en_banco) y ese recibo ya no entra por su puente
             || case when v_rid is not null
                     then jsonb_build_object('recibos_sin_foto', jsonb_build_array(jsonb_build_object(
                            'recibo', v_rid, 'orden', 2, 'monto', abs(m.monto)::text,
                            'documento', jsonb_strip_nulls(jsonb_build_object(
                              'total', round(v_sfr.total, 2)::text, 'fecha', coalesce(v_sfr.fecha, fn_fecha_miami(v_sfr.creado)),
                              'proyecto_id', nullif(btrim(v_sfr.proyecto_id), ''), 'co', nullif(btrim(v_sfr.co), ''),
                              'categoria', fn_puente_normalizar(v_sfr.categoria), 'proveedor', nullif(btrim(v_sfr.proveedor), ''),
                              'ultimos4', fn_puente_ultimos4(v_sfr.ultimos4), 'metodo_pago', fn_puente_normalizar(v_sfr.metodo_pago))))))
                     else '{}'::jsonb end);
  perform fn_banco_casar_lineas(m.id, 'clasificado', (select string_agg(x->>'cuenta', ',') from jsonb_array_elements(p_lineas) x),
                                (v_res->>'id')::uuid,
                                jsonb_build_array(jsonb_build_object('asiento_id', (v_res->>'id')::uuid, 'orden', 1)),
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
  if v_rid is not null then
    perform fn_puente_recibo(v_rid, 'banco');
  end if;
  return fn_banco_resumen(p_movimiento);
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_banco_clasificar(uuid, jsonb, text) from public, anon, authenticated, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_banco_clasificar(uuid, jsonb, text) to authenticated;
$mx_l23$;

  v_paso := 'fn_banco_descasar_interno(uuid,text)';
  execute $mx_l23$
create or replace function public.fn_banco_descasar_interno(p_mov uuid, p_motivo text)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  m     movimientos_banco;
  c     banco_casados;
  x     banco_casados;
  v_rev jsonb;
  v_msg text;
  v_sf  bigint[] := '{}';
  v_r   bigint;
begin
  select * into m from movimientos_banco where id = p_mov;
  select * into c from banco_casados where id = m.casado_id;
  if c.posteado then
    -- El asiento lo puso este casado: se reversa, y se sueltan todos los
    -- casados vivos con él (la otra mitad de una transferencia también).
    -- Si la otra mitad está en una conciliación confirmada, no: se dice
    -- CUÁL (su cuenta y su fecha de corte) y cómo se reabre; antes decía
    -- «reábrela antes» sin decir cuál, y con varias cuentas y meses había
    -- que buscarla a mano.
    select format('La otra mitad de esta transferencia (%s del %s por %s) está en la conciliación de %s al %s, confirmada: '
                  'reábrela antes (fn_conciliacion_reabrir, con su motivo), des-cásala y vuelve a conciliarla.',
                  mm.cuenta, mm.fecha, mm.monto, cc.cuenta, cc.fecha_corte)
      into v_msg
      from banco_casados bx
      join movimientos_banco mm on mm.id = bx.movimiento_id
      join conciliaciones cc on cc.cuenta = mm.cuenta and cc.estado = 'confirmada' and cc.fecha_corte >= mm.fecha
     where bx.asiento_id = c.asiento_id and bx.deshecho_el is null and bx.movimiento_id <> m.id
     order by cc.fecha_corte, cc.cuenta
     limit 1;
    if v_msg is not null then
      raise exception using errcode = 'MX008', message = v_msg;
    end if;
    -- (20-dic-2026, C-F43) LOS GASTOS DE OPERACIONES SIN FOTO que este asiento lleva enlazados (procedencia.recibos_sin_foto): sus
    -- filas quietas y sus candados ANTES del reverso (el orden de su puente: el recibo, sus candados, el libro)
    select coalesce(array_agg(distinct (e.v->>'recibo')::bigint order by (e.v->>'recibo')::bigint), '{}') into v_sf
      from asientos a
      cross join lateral jsonb_array_elements(case when jsonb_typeof(a.procedencia->'recibos_sin_foto') = 'array'
                                                   then a.procedencia->'recibos_sin_foto' else '[]'::jsonb end) as e(v)
     where a.id = c.asiento_id and coalesce(e.v->>'recibo', '') ~ '^-?[0-9]{1,18}$';
    -- (23-dic-2026, C-F44) Y LOS UNIDOS A ESTE ASIENTO POR LA TABLA puente_en_banco (el gasto cuyo cargo ya estaba registrado):
    -- lo mismo, sus candados antes y su puente al día después. Aquí NO se escribe la tabla: el enlace deja de valer cuando su
    -- asiento muere, y así deshacer no depende de ella. (c3 por su nombre: con un c3 de antes no hay nada que sumar.)
    if to_regprocedure('public.fn_puente_en_banco_de_asiento(uuid)') is not null then
      execute 'select coalesce(array_agg(distinct x order by x), ''{}''::bigint[])
                 from unnest($1 || public.fn_puente_en_banco_de_asiento($2)) x'
         into v_sf using v_sf, c.asiento_id;
    end if;
    foreach v_r in array v_sf loop
      perform 1 from recibos where id = v_r for update;
      perform fn_puente_recibo_candados(v_r);
    end loop;
    v_rev := fn_reversar_interno(c.asiento_id, p_motivo, 'reverso',
                                 jsonb_build_object('funcion', 'fn_banco_descasar', 'movimiento', m.id));
    for x in select * from banco_casados where asiento_id = c.asiento_id and deshecho_el is null loop
      perform fn_banco_marca('descasar:' || x.movimiento_id);
      update banco_casados
         set deshecho_motivo = case when x.id = c.id then p_motivo
                                    else 'Se deshizo su otra mitad (' || m.id || '): ' || p_motivo end,
             reverso_id = (v_rev->>'id')::uuid
       where id = x.id;
      update banco_casado_lineas set vigente = false where casado_id = x.id and vigente;
      perform fn_banco_marca('movimiento:' || x.movimiento_id);
      update movimientos_banco
         set estado = 'pendiente', estado_motivo = null, propuesta = null, casado_id = null, casado_clase = null, casado_ref = null,
             asiento_id = null, casado_regla = null, casado_auto = null, casado_por = null, casado_el = null
       where id = x.movimiento_id;
      perform fn_banco_marca(null);
      if x.clase = 'cuota_prestamo' then
        perform fn_banco_marca('cuota:' || x.referencia);
        update prestamo_cuotas set anulada_motivo = p_motivo where id = x.referencia::uuid and anulada_el is null;
        perform fn_banco_marca(null);
      end if;
    end loop;
    -- (C-F43) reversado el asiento, su enlace ya no vale: c3 mira cada gasto otra vez AQUÍ MISMO. Sin foto, vuelve a esperar
    -- (pendiente / sin_foto) y vuelve a ser candidato de su cargo; si ya tenía su foto y está completo, entra por su puente (una
    -- vez). Si c3 no pudiera, queda dicho en su bandeja (error) y lo deshecho vale igual
    foreach v_r in array v_sf loop
      begin
        perform fn_puente_recibo(v_r, 'banco');
      exception when others then
        perform fn_puente_marcar_error('recibos', v_r::text, sqlstate, sqlerrm);
      end;
    end loop;
  else
    perform fn_banco_marca('descasar:' || m.id);
    update banco_casados set deshecho_motivo = p_motivo where id = c.id;
    update banco_casado_lineas set vigente = false where casado_id = c.id and vigente;
    -- (lo que el banco puso junto al papel, la comisión de un cobro con
    -- tarjeta, se reversa con el casado)
    perform fn_banco_anexos_reversar(c.id, p_motivo);
    perform fn_banco_marca('movimiento:' || m.id);
    update movimientos_banco
       set estado = 'pendiente', estado_motivo = null, propuesta = null, casado_id = null, casado_clase = null, casado_ref = null,
           asiento_id = null, casado_regla = null, casado_auto = null, casado_por = null, casado_el = null
     where id = m.id;
    perform fn_banco_marca(null);
    if c.clase = 'cobro' then
      -- (La marca de c3: suelta el movimiento del cobro; sin ella, c3 no lo deja.)
      perform set_config('mx_puente.escribe', 'cobros_descasar:' || c.referencia, true);
      update cobros set movimiento_id = null where id = c.referencia::uuid and movimiento_id = m.id::text;
      perform set_config('mx_puente.escribe', '', true);
    elsif c.clase = 'apertura' then
      -- (la partida, al día: lo que queda casado con ella)
      perform fn_banco_apertura_resolver(c.referencia::uuid);
    elsif c.clase = 'transferencia' then
      perform fn_banco_transferencia_estado(c.asiento_id);
    elsif c.clase = 'cuota_prestamo' then
      -- (Ronda 5) la cuota registrada antes que el banco suelta su cargo:
      -- vuelve a esperar uno (sigue viva, con su asiento)
      perform fn_banco_marca('cuota:' || c.referencia);
      update prestamo_cuotas set movimiento_id = null
       where id = (case when c.referencia ~ '^[0-9a-fA-F-]{36}$' then c.referencia::uuid end) and movimiento_id = m.id
         and anulada_el is null;
      perform fn_banco_marca(null);
    end if;
  end if;
  return jsonb_strip_nulls(jsonb_build_object('deshecho', c.clase, 'reverso', v_rev->>'numero', 'reverso_id', v_rev->>'id'));
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_banco_descasar_interno(uuid, text) from public, anon, authenticated, service_role;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_banco_casar_con(uuid, jsonb, text)    is 'c6: Edgar elige con qué casa un movimiento (líneas, asiento, recibo, cobro, partida de la apertura o el otro lado de una transferencia); sobre un cargo clasificado cuyo ticket llegó, cambia la clasificación por el ticket.';
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_banco_clasificar(uuid, jsonb, text)   is 'c6: lo que no casó con nada, con sus líneas (Edgar dice de qué es). Primero casar: lo que ya está en el libro no se clasifica. (C-F28) Antes pregunta a la Bandeja nueva, si está (fn_bandeja_freno_c8): lo de un prestamista no entra por aquí como un gasto, algo personal o un pago por trabajo (MX008), salvo que llame la propia Bandeja (fn_bandeja_hacer).';
$mx_l23$;

-- ---------------------------------------------------------------------
-- 4 · LAS MARCAS de los puentes y del banco, lo último que se pone: la
--     base solo dice que tiene esta parte cuando todo lo de arriba entró.
-- ---------------------------------------------------------------------
  v_paso := 'fn_puente_version()';
  execute $mx_l23$
create or replace function public.fn_puente_version()
returns bigint
language sql
immutable
set search_path = public, pg_temp
as $$ select 2026122301::bigint $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_puente_version() from public, anon, authenticated, service_role;
$mx_l23$;

  v_paso := 'fn_banco_version()';
  execute $mx_l23$
create or replace function public.fn_banco_version()
returns bigint
language sql
immutable
set search_path = public, pg_temp
as $$ select 2026122301::bigint $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_banco_version() from public, anon, authenticated, service_role;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_banco_version()                       is 'c6: la marca de esta versión del banco (AAAAMMDDNN).';
$mx_l23$;

-- ---------------------------------------------------------------------
-- 5 · LAS HUELLAS del banco y del libro se sellan otra vez (solo si
--     cambiaron: la segunda vez no hace nada).
-- ---------------------------------------------------------------------
  v_paso := 'el sello de las huellas del banco y del libro'; v_quien := 'la app abierta en algún aparato';
  if exists (select 1
               from public.fn_banco_huellas() h
               full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    perform public.fn_banco_huellas_sellar();
    perform set_config('mx_l23a.sello', 'si', true);
  end if;
  if exists (select 1
               from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
               full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
                      on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    perform public.fn_libro_huellas_sellar('c3-puentes.sql y c6-banco.sql (arreglo del 23-dic-2026, primera parte)');
    perform set_config('mx_l23a.sello', 'si', true);
  end if;

-- ---------------------------------------------------------------------
-- 6 · LO QUE SE COMPRUEBA EN LA BASE. Si algo no sale como se espera, se
--     para con un error y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
  v_paso := 'la comprobación del final';
declare
  v_filas text[] := '{}';
  v_ya    boolean := current_setting('mx_l23a.ya', true) = 'si';
  v_c17   bigint := current_setting('mx_l23a.c17', true)::bigint;
  v_x     text;
  v_y     text;
  v_ok    boolean;
  v_det   text;
  v_n     int;
  v_t     int;
  v_per   text;
  -- los comentarios que esta parte pone: la función y la huella del texto de su comentario
  c_com   constant text[][] := array[
    array['fn_puentes_verificar()', 'b82002e8daa9c2fc9980a2cb3fefa539'],
    array['fn_puente_en_banco_guarda()', '2a3f0fb15ede3c0c08a459d829007b0b'],
    array['fn_puentes_en_banco_igual(bigint,uuid)', '8e1d64527209ec9708a960072625a2c7'],
    array['fn_puentes_en_banco_sello(puente_en_banco)', '64860ed402595be64d8ce4873693f9bf'],
    array['fn_puente_en_banco_documento(bigint)', '4a2981c1412eb34557ec82b2dcc88777'],
    array['fn_puente_en_banco_de_asiento(uuid)', 'b1de1b315d0e0322d15a82d13600b4b7'],
    array['fn_puente_en_banco_soltar(uuid,text,uuid)', 'd185430e391aba23a44d476bc424eeec'],
    array['fn_puente_en_banco_no(bigint,uuid,text,uuid)', 'a4016ddce537254636bc958d4bbe4939'],
    array['fn_puente_en_banco_unir(bigint,uuid,text,text,uuid)', 'a4bb4583ffb354f556115e2b91096bc8'],
    array['fn_banco_casar_con(uuid,jsonb,text)', '206fdab74123a4a4fda0d4679f9930ac'],
    array['fn_banco_clasificar(uuid,jsonb,text)', 'e718c0dc1d96b13e3b339fdc6e701491'],
    array['fn_banco_version()', 'e54c21f9bf84b46c737782a85cd5934f']];
begin
  if public.fn_puente_version() is distinct from 2026122301 or public.fn_banco_version() is distinct from 2026122301
     or public.fn_bandeja_version() is distinct from v_c17 then
    raise exception using errcode = 'MX000',
      message = c_no || format('las marcas no quedaron como deja esta parte. Avisa (para quien lo revise: quedaron en %s, %s y %s).',
                               public.fn_puente_version(), public.fn_banco_version(), public.fn_bandeja_version());
  end if;
  v_filas := v_filas || case when v_ya then 'ok: ya tenía la primera parte (los puentes y el banco de hoy): no se cambió nada'
                             else 'ok: PRIMERA PARTE PUESTA: los puentes y el banco ya son los de hoy' end;
  -- las funciones son las de las capas de hoy, letra por letra, y con sus permisos
  select coalesce(string_agg(split_part(e.par, '=', 1), ', ' order by e.n), ''), count(*), (select count(*) from unnest(string_to_array(current_setting('mx_l23a.hoy'), ';')))
    into v_x, v_n, v_t
    from unnest(string_to_array(current_setting('mx_l23a.hoy'), ';')) with ordinality as e(par, n)
    left join pg_proc p on p.oid = to_regprocedure('public.' || split_part(e.par, '=', 1))
   where p.oid is null or md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) <> split_part(e.par, '=', 2)
      or (p.prosecdef::int)::text || (has_function_privilege('anon', p.oid, 'execute')::int)::text
         || (has_function_privilege('authenticated', p.oid, 'execute')::int)::text
         || (has_function_privilege('service_role', p.oid, 'execute')::int)::text <> split_part(e.par, '=', 3);
  if v_n > 0 then
    raise exception using errcode = 'MX000',
      message = c_no || format('después de pegarla, alguna función no es la de las capas de hoy o no tiene sus permisos. Pega el archivo entero, sin cortarlo, y ejecútalo de una vez; si vuelve a salir, avisa (para quien lo revise: %s).', v_x);
  end if;
  -- (y sus comentarios: lo único que un texto con un trozo de menos podía dejar distinto sin que nada de lo de arriba lo viera)
  select string_agg(e.f, ', ' order by e.n) into v_x
    from (select c_com[i][1] as f, c_com[i][2] as h, i as n from generate_subscripts(c_com, 1) i) e
   where md5(regexp_replace(btrim(coalesce(obj_description(to_regprocedure('public.' || e.f), 'pg_proc'), '')), '\s+', ' ', 'g')) is distinct from e.h;
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = c_no || format('después de pegarla, el comentario de alguna función no es el de las capas de hoy: al texto le falta un trozo. Pega el archivo entero, sin cortarlo, y ejecútalo de una vez; si vuelve a salir, avisa (para quien lo revise: %s).', v_x);
  end if;
  if current_setting('mx_l23a.secdef') is distinct from (select count(*)::text from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef) then
    raise exception using errcode = 'MX000',
      message = c_no || 'después de pegarla hay más funciones con permisos de dueño de la base que antes, y este arreglo no trae ninguna. Avisa.';
  end if;
  v_filas := v_filas || format('ok: las %s funciones de los puentes y del banco de esta parte son las de las capas de hoy, con sus permisos: ninguna nueva con permisos de dueño de la base, y ninguna para quien no tiene sesión', v_t);
  -- la tabla del enlace y el índice del libro, como los deja su capa
  select (
    select md5(concat_ws(' # ',
      (select string_agg(a.attname || ' ' || format_type(a.atttypid, a.atttypmod) || ' ' || a.attnotnull::text || ' ' || (d.adbin is not null)::text, ', ' order by a.attnum)
         from pg_attribute a
         left join pg_attrdef d on d.adrelid = a.attrelid and d.adnum = a.attnum
        where a.attrelid = 'public.puente_en_banco'::regclass and a.attnum > 0 and not a.attisdropped),
      (select string_agg(co.conname || ' ' || co.contype::text || ' ' || co.convalidated::text || ' '
                         || coalesce((select fc.relname::text from pg_class fc where fc.oid = co.confrelid), '-'), ', ' order by co.conname)
         from pg_constraint co where co.conrelid = 'public.puente_en_banco'::regclass),
      (select string_agg(ic.relname || ' ' || i.indisunique::text || ' ' || i.indisvalid::text || ' ' || i.indnkeyatts::text || ' ' || (i.indpred is not null)::text || ' '
                         || (select string_agg(att.attname, ',' order by k.n)
                               from unnest(i.indkey::int2[]) with ordinality k(attnum, n)
                               join pg_attribute att on att.attrelid = i.indrelid and att.attnum = k.attnum), ', ' order by ic.relname)
         from pg_index i
         join pg_class ic on ic.oid = i.indexrelid
        where i.indrelid = 'public.puente_en_banco'::regclass),
      (select string_agg(t.tgname || ' ' || t.tgtype::text || ' ' || t.tgenabled::text || ' ' || (select p.proname::text from pg_proc p where p.oid = t.tgfoid), ', '
                         order by t.tgname)
         from pg_trigger t where t.tgrelid = 'public.puente_en_banco'::regclass and not t.tgisinternal),
      (select string_agg(po.polname || ' ' || po.polcmd::text || ' ' || po.polpermissive::text || ' '
                         || array_to_string(array(select r.rolname::text from pg_roles r where r.oid = any (po.polroles) order by 1), ',') || ' '
                         || (position('es_dueno()' in pg_get_expr(po.polqual, po.polrelid)) > 0)::text || ' ' || (po.polwithcheck is null)::text, ', '
                         order by po.polname)
         from pg_policy po where po.polrelid = 'public.puente_en_banco'::regclass),
      (select c.relrowsecurity::text || ' ' || c.relforcerowsecurity::text || ' ' || c.relkind::text
         from pg_class c where c.oid = 'public.puente_en_banco'::regclass),
      (select string_agg(r.rol || ':' || p.priv || '=' || has_table_privilege(r.rol, 'public.puente_en_banco', p.priv)::text, ',' order by r.rol, p.priv)
         from unnest(array['anon', 'authenticated', 'service_role']) r(rol)
        cross join unnest(array['SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER']) p(priv)),
      md5(coalesce(obj_description('public.puente_en_banco'::regclass, 'pg_class'), '')),
      (select string_agg(ic.relname || ' ' || i.indisvalid::text || ' ' || am.amname || ' ' || i.indnkeyatts::text || ' '
                         || (select o.opcname::text from pg_opclass o where o.oid = i.indclass[0]) || ' '
                         || (position('recibos_sin_foto' in coalesce(pg_get_expr(i.indexprs, i.indrelid), '')) > 0)::text || ' '
                         || (position('recibos_sin_foto' in coalesce(pg_get_expr(i.indpred, i.indrelid), '')) > 0)::text, ', ')
         from pg_index i
         join pg_class ic on ic.oid = i.indexrelid
         join pg_am am on am.oid = ic.relam
        where i.indrelid = 'public.asientos'::regclass and ic.relname = 'asientos_recibos_sin_foto_idx')))) into v_x;
  if v_x is distinct from 'fd57d44b2ea30892686bb449c5f352b5' then
    raise exception using errcode = 'MX000',
      message = c_no || 'la tabla nueva (donde queda escrito qué gasto va unido a qué cargo) o el índice del libro no quedaron como los deja su capa. Avisa.';
  end if;
  select count(*) into v_n from public.puente_en_banco;
  if not v_ya and v_n <> 0 then
    raise exception using errcode = 'MX000', message = c_no || 'la tabla nueva no quedó vacía. Avisa.';
  end if;
  v_filas := v_filas || format('ok: la tabla nueva donde queda escrito qué gasto va unido a qué cargo ya registrado está puesta%s: solo la lee el dueño, y nadie de la app la escribe ni la borra a mano; y el índice del libro que encuentra esos enlaces, puesto',
                               case when v_n = 0 then ', vacía' else format(' (hoy tiene %s filas, de lo que la Bandeja ya unió)', v_n) end);
  -- las huellas, selladas; las protecciones, en verde
  if exists (select 1 from public.fn_banco_huellas() h full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5)
     or exists (select 1
                  from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
                  full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
                         on a.tipo = h.tipo and a.objeto = h.objeto
                 where a.md5 is distinct from h.md5) then
    raise exception using errcode = 'MX000', message = c_no || 'las huellas del banco o del libro no quedaron selladas. Avisa.';
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de esta parte las protecciones del banco no quedan en verde. Avisa (lo que dicen: %s).', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  select bool_and(c.ok) filter (where c.control = 'triggers'), max(c.detalle::text) filter (where c.control = 'triggers'),
         coalesce(max((select coalesce(regexp_replace(string_agg(f.t, '; ' order by f.t), '\s+', ' ', 'g'), 'no dice qué')
                         from jsonb_array_elements_text(c.detalle->'fallan') f(t))) filter (where c.control = 'permisos' and c.ok is distinct from true), '')
    into v_ok, v_det, v_per
    from public.fn_verificar_cadena() c;
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de esta parte las protecciones del libro no quedan en verde. Avisa (lo que dicen: %s).', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  -- (los permisos del libro, como estaban: si ya no estaban en verde, se dice; no es de este arreglo)
  if v_per is distinct from current_setting('mx_l23a.permisos') then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de esta parte los permisos del libro no quedan como estaban. Avisa (para quien lo revise, el control «permisos»: antes, «%s»; ahora, «%s»).',
                               left(current_setting('mx_l23a.permisos'), 600), left(v_per, 600));
  end if;
  v_filas := v_filas || (case when coalesce(current_setting('mx_l23a.sello', true), '') = 'si'
                              then 'ok: las huellas del banco y del libro, selladas otra vez; sus protecciones, en verde'
                              else 'ok: las huellas del banco y del libro ya estaban selladas con esto; sus protecciones, en verde' end
                         || case when v_per = '' then ''
                                 else format('. OJO: el control «permisos» del libro ya estaba en rojo ANTES de pegar, y sigue igual (no lo hizo esta parte). Avisa (para quien lo revise: %s)', left(v_per, 400)) end);
  -- los controles de los puentes y los cuadres de la Bandeja (que en esta parte sigue siendo la de antes), como estaban
  select coalesce(string_agg(k.control, ',' order by k.control), '') into v_x from public.fn_puentes_verificar() k where k.ok is distinct from true;
  if v_x is distinct from current_setting('mx_l23a.puentes') then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de esta parte los controles de los puentes no quedan como estaban. Avisa (para quien lo revise: antes, sin verde: «%s»; ahora: «%s»).',
                               current_setting('mx_l23a.puentes'), v_x);
  end if;
  select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') into v_y from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok;
  if v_y is distinct from current_setting('mx_l23a.cuadres') then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de esta parte los cuadres de la Bandeja no quedan como estaban. Avisa (para quien lo revise: antes, en rojo: «%s»; ahora: «%s»).',
                               current_setting('mx_l23a.cuadres'), v_y);
  end if;
  v_filas := v_filas || format('ok: los controles de los puentes y los cuadres de la Bandeja, como antes (%s)',
                               case when v_x = '' and v_y = '' then 'todos en verde'
                                    else concat_ws('; ', case when v_x <> '' then 'de los puentes ya no estaba en verde: ' || v_x end,
                                                   case when v_y <> '' then 'de la Bandeja ya estaba en rojo el cuadre ' || v_y end) end);
  -- nada de lo guardado cambió
  execute current_setting('mx_l23a.foto_sql') into v_x;
  if v_x is distinct from current_setting('mx_l23a.foto') then
    raise exception using errcode = 'MX000', message = c_no || 'algo de lo guardado cambió mientras se pegaba (un movimiento, un asiento, un recibo o un registro). Pégalo otra vez.';
  end if;
  v_filas := v_filas || text 'ok: esta parte no registró ni unió nada: los movimientos del banco, los asientos, los recibos, lo que esperan los puentes y lo registrado y lo recordado en la Bandeja están como estaban';
  v_filas := v_filas || case when v_c17 = 2026122301
                             then 'ok: la segunda parte (la Bandeja de hoy) ya estaba pegada también: no falta nada de este arreglo'
                             else 'ok: FALTA LA SEGUNDA PARTE: pega ahora 2026-12-23-bandeja-gastos-y-depositos-2de2.sql. Hasta entonces la app funciona como antes de pegar nada (la Bandeja sigue siendo la de antes)' end;
  perform set_config('mx_l23a.filas', array_to_string(v_filas, chr(10)), true);
end;

-- ---------------------------------------------------------------------
-- LO QUE FALLE EN EL BLOQUE SE DICE EN LLANO, y no queda nada hecho (el
-- bloque entero es una sola orden: o entra todo, o nada).
-- ---------------------------------------------------------------------
exception
  -- (la app usando la base, o la base lenta)
  when lock_not_available or deadlock_detected then
    raise exception using errcode = 'MX000',
      message = c_no || 'la base estaba ocupada (' || v_quien || '). Cierra la app, espera un minuto y pégalo otra vez.';
  when query_canceled then
    raise exception using errcode = 'MX000',
      message = c_no || 'la base tardó más de lo que el editor espera (estaba ocupada), o se canceló. Espera un minuto y pégalo otra vez, mejor con la app cerrada; si vuelve a salir, avisa.';
  when others or assert_failure then
    -- (lo que este bloque ya dijo en llano pasa tal cual)
    if sqlstate = 'MX000' and left(sqlerrm, length(c_no)) = c_no then
      raise;
    end if;
    -- (dos pegados a la vez cambiando lo mismo: la base no espera, corta al segundo)
    if sqlstate = 'XX000' and sqlerrm like 'tuple concurrently %' then
      raise exception using errcode = 'MX000',
        message = c_no || 'la base estaba ocupada (algo más la estaba cambiando en ese mismo momento: otro pegado a la vez). Espera un minuto y pégalo otra vez; si vuelve a salir, avisa.';
    end if;
    raise exception using errcode = 'MX000',
      message = c_no || format('falló algo que este arreglo no esperaba. No lo pegues otra vez: avisa (para quien lo revise: en el paso «%s», error %s: %s).',
                               v_paso, sqlstate, left(sqlerrm, 600));
end $mx_l23a$; (select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado from (select 1) x left join lateral unnest(string_to_array(nullif(current_setting('mx_l23a.filas', true), ''), chr(10))) with ordinality as t(fila, n) on true order by t.n);
