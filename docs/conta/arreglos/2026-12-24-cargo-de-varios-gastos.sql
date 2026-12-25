-- =====================================================================
-- Arreglo del 24-dic-2026: UN CARGO DEL BANCO QUE ES LA SUMA DE VARIOS
-- GASTOS (C-F47, C-F48, C-F49, C-F50 y C-F46(s)). Pone al día los puentes,
-- el banco y la Bandeja, los tres a la vez. Va DESPUÉS de las dos partes
-- del arreglo del 23-dic (25-1 y 25-2): sin ellas no entra, y lo dice. Se
-- pega ENTERO en el SQL Editor y se ejecuta (Run) de una vez. Pegarlo otra
-- vez no cambia nada: dice «ya tenía».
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
--   1. EL CARGO QUE ES LA SUMA DE VARIOS GASTOS. Una compra que se anotó en
--      Operaciones repartida (cada parte en su obra) y que el banco cobró de
--      una vez: si los gastos suman el cargo al centavo, su tarjeta lo dice
--      y se registra con un toque, cada gasto en su obra. Si hay más de una
--      manera de sumarlo, pregunta cuáles son. NUNCA ENTRA SOLO.
--   2. EL QUE YA REGISTRASTE A MANO Y ERA ESA SUMA. Antes, al subir después
--      las fotos de esos gastos, el dinero quedaba dos veces en el libro.
--      Ahora la foto espera a que contestes, y la pregunta sale arriba en la
--      Bandeja. Si ya entraron las fotos, también lo dice, con cuánto.
--   3. LA MISMA FACTURA ANOTADA ENTERA Y ADEMÁS POR PARTES se pregunta una
--      vez, y entra un solo lado. Si no es la misma (varias compras con el
--      mismo número, y una suma justo lo que las otras juntas), se dice con
--      su botón, «Son 3 gastos distintos», y entra cada una; no se vuelve a
--      preguntar. Con una excepción: si la entera ya está en
--      el libro y una parte llega con su foto cuando la otra todavía no está
--      anotada, esa parte entra (con una sola no hay nada que sumar). Al
--      anotar la otra lo dice la Bandeja, arriba y en rojo (el cuadre 28):
--      la tienda, el número de la factura y los montos. Si es una sola
--      compra, se arregla anulando en Operaciones el lado que no vale; si
--      no, con ese botón. También dice arriba si un gasto
--      sigue esperando y sobra, y si un recibo se quedó fuera del libro por
--      otro que ya no es igual.
--   4. «ES OTRA COMPRA» descarta solo lo que la tarjeta enseñó; y lo que
--      dijiste que no es de un cargo, el banco no lo vuelve a casar solo.
--   5. UN RECIBO CASA SOLO SI EL BANCO NOMBRA A SU TIENDA. Si el nombre no se
--      parece, se pregunta una vez y se recuerda.
--   Al anular, corregir o borrar un gasto, los que esperaban por él se
--   miran otra vez solos.
--
-- NO REGISTRA NADA, NO UNE NADA Y NO DESHACE NADA: no toca ningún
-- movimiento, asiento, recibo ni registro. Cambia funciones y un
-- disparador (el aviso que da la tabla de recibos cuando un gasto entra o
-- cambia: ahora también cuando se borra). Ninguna función nueva con
-- permisos de dueño de la base, y ninguna para quien no tiene sesión.
--
-- CÓMO LLEVA LAS FUNCIONES. Casi todas van enteras, tal cual están en
-- c3-puentes.sql, c6-banco.sql y c17-bandeja.sql de hoy. Seis que son
-- enormes y en las que cambian pocas líneas van «por tramos»: aquí están
-- las líneas que cambian, y las demás las copia de la función que ya está
-- en la base. Antes mira que esa función sea la del 23-dic, y después que
-- haya quedado la de la capa de hoy, por su huella, como todas. Este
-- archivo no se edita a mano: lo hace pruebas/conta/arreglo-24dic.py.
--
-- ANTES DE PEGARLO se puede mirar, sin tocar nada, qué hará la Bandeja
-- después, y si ya hay dinero dos veces:
--   docs/conta/consultas/2026-12-24-cargo-de-varios-gastos-previa.sql
-- Las últimas filas «ok:» dicen cuántos son HOY, contados por la regla
-- nueva: tienen que ser los mismos que enseñó esa consulta (si entre tanto
-- no llegó ningún gasto ni ningún cargo).
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera: las dos partes
-- del 23-dic puestas (o ya este arreglo), cada función que cambia tal como
-- la dejó su último pegado, las huellas del banco y del libro selladas, sus
-- protecciones en verde y, sin cambios, lo que dice quién es el dueño. Si
-- no, se para con un error («NO se aplicó, no se tocó nada») y dice qué
-- hacer. AL FINAL lo comprueba en la base. Los dos cuadres nuevos de la
-- Bandeja (el 27, dinero dos veces en una suma; el 28, una factura entera y
-- por partes) pueden salir en rojo por lo que ya había: NO detienen el
-- pegado; las filas 6 y 7 lo dicen. El 27 se arregla después con los botones
-- que salen arriba en la Bandeja. El 28 sale ahí también, en rojo, con cada
-- factura (hasta tres): si es una sola compra, se arregla anulando en
-- Operaciones el lado que no vale; si son gastos distintos, con su botón.
--
-- SI DICE «la base estaba ocupada» o «la base tardó más de lo que el editor
-- espera»: el disparador necesita la tabla de recibos para él solo; si la app
-- la estaba usando, el pegado espera como mucho cinco segundos y se para, sin
-- tocar nada. Se vuelve a pegar en un minuto, mejor con la app cerrada; si
-- vuelve a salir, avisa.
--
-- MIENTRAS SE PEGA, LOS GASTOS ESPERAN: desde que cambia el disparador hasta
-- que acaba (de la mitad a dos tercios de lo que tarda), la tabla de recibos
-- está parada. Quien esté anotando o mirando un gasto en Operaciones espera esos
-- segundos y, si son muchos, le sale un error. Mejor pegarlo cuando nadie
-- esté anotando gastos; a quien le salga un error en ese minuto, que mire
-- si su gasto quedó y, si no, lo anote otra vez.
--
-- SI SALE UN ERROR EN INGLÉS QUE EMPIEZA POR «canceling statement»: tampoco
-- se aplicó nada (la base cortó el pegado fuera del bloque, donde no se
-- puede decir en español). Espera un minuto y pégalo otra vez; si vuelve a
-- salir, avisa.
--
-- CUÁNDO NO PEGAR: de 5:55 a 6:50 de la mañana, ni de 3:45 a 4:05 de la
-- tarde, hora de Miami (a esas horas la base trabaja sola). Si una de esas
-- tareas arranca mientras se pega, puede negarse con «algo de lo guardado
-- cambió mientras se pegaba»: no se aplicó nada, y se pega otra vez.
--
-- EL ORDEN DE LA ENTREGA: las tres pegadas del 23-dic (25-1, 25-2 y 26); la
-- consulta previa; la app de hoy (v330), publicada ANTES de pegar; este
-- archivo; y en la misma sentada, en la app, «Casar otra vez», arriba en la
-- Bandeja, y mirar lo que pregunta.
-- =====================================================================

do $mx_l24_todo$
declare
  c_no    constant text := 'El arreglo del 24-dic («un cargo que es la suma de varios gastos») NO se aplicó, no se tocó nada: ';
  -- (para decir en llano qué estorbaba si la base estaba ocupada; y, si falla algo que nadie esperaba, en qué paso fue)
  v_quien text := 'la app abierta en algún aparato';
  v_paso  text := 'lo que se mira antes de tocar nada';
  -- cada función que se pone: su firma; la huella de su cuerpo con lo del 23-dic («-»: es nueva, no estaba) y la de hoy; su capa; cómo
  -- quedan sus permisos (cuatro letras: con permisos de dueño de la base, para quien no tiene sesión, para el dueño con sesión, para el
  -- servicio); su configuración; y, de las que van por tramos, cuántas líneas tiene la del 23-dic
  c_esperado constant text[][] := array[
    array['fn_puente_en_banco_no(bigint,uuid,text,uuid)', '6610c92648341da92539f6ec7e87ea17', '62fdc065bdfdc019355c9c4c3ba0acd8', 'c3', '0000', 'v|search_path=public, pg_temp', ''],
    array['fn_puentes_factura_partes(bigint)', '-', 'd3846cf4d63a9d8e0eeff11b8b8ffb75', 'c3', '0010', 's|search_path=public, pg_temp|enable_seqscan=off|jit=off', ''],
    array['fn_puente_recibo_plan(bigint)', 'c7a5d0b0cb721609feae84875c4dbdf5', 'db5d50cec848eb0f96e98c26ee51eee8', 'c3', '0000', 's|search_path=public, pg_temp', ''],
    array['fn_puente_recibos_repetidos_mirar(text,text)', '-', 'eab51023a08099bdfea7c7c7b7d2bdce', 'c3', '0000', 'v|search_path=public, pg_temp', ''],
    array['fn_puente_recibos_suma_mirar()', '-', '282d111faca0baf5bb427e27d42b022f', 'c3', '0000', 'v|search_path=public, pg_temp', ''],
    array['fn_puente_recibos_despues()', '2a50454f3e6cdb9226cce85eaf9b381b', '352632cb477071417f9378f32aae6d52', 'c3', '1000', 'v|search_path=public, pg_temp', ''],
    array['fn_puente_confirmar(text,bigint,text,text)', '1124735f085dfa488f7d5d378373d92b', '065193c0e53aaca6495a97391b802330', 'c3', '0000', 'v|search_path=public, pg_temp', ''],
    array['fn_puente_version()', '30948c877debbffe494d2d7f20c3df60', 'cb3dc24b06562e8f8776041b8a105d52', 'c3', '0000', 'i|search_path=public, pg_temp', ''],
    array['fn_banco_version()', '30948c877debbffe494d2d7f20c3df60', 'cb3dc24b06562e8f8776041b8a105d52', 'c6', '0000', 'i|search_path=public, pg_temp', ''],
    array['fn_banco_sanar()', '98efddab3c5a5fa73aca4921ea86bfce', '23b690ce8df01d7998496cef9253dae1', 'c6', '0000', 'v|search_path=public, pg_temp', ''],
    array['fn_banco_suma(uuid[],bigint,boolean)', '-', '07e083f591b0a019c2bd95010d85f760', 'c6', '0000', 's|search_path=public, pg_temp', ''],
    array['fn_banco_dijo_no(uuid,text,text)', '-', '2b80ed0291e53bd9580f376aec75e200', 'c6', '0000', 's|search_path=public, pg_temp', ''],
    array['fn_banco_recibo_nombra(text,text,text)', '-', 'd48b33fead85cb963c0fcb2ca9f1b9d4', 'c6', '0000', 's|search_path=public, pg_temp', ''],
    array['fn_banco_tickets_llegados(text[],uuid,boolean)', '398ba5a413c10db3c9ee0c249a7c6bdc', '1c20d71b6a6c2de9348eee978b39fd0b', 'c6', '0000', 's|search_path=public, pg_temp', ''],
    array['fn_banco_casar_interno(text,date,uuid,boolean)', '6ee7205e6ab8a00e80043d75d2cf3f9d', 'dfcb6e92a8a40d03c6f1ead041cb2829', 'c6', '0000', 'v|search_path=public, pg_temp|jit=off', '1211'],
    array['fn_banco_cambiar_por_ticket(uuid,jsonb,text)', '11ac7c3a7cceb1be8969d28d8b5444a2', 'c4f566b8df08c792047e002dc2db703a', 'c6', '0000', 'v|search_path=public, pg_temp', ''],
    array['fn_banco_unir_gasto(uuid,jsonb,text)', '4f142dd33a5e30c017f8ebee9a2638de', '5fe0aadee197f3e2a26c3a32b55ee5bc', 'c6', '0000', 'v|search_path=public, pg_temp', ''],
    array['fn_banco_casar_con(uuid,jsonb,text)', 'cdc1c8d3bf23078ba16edfbef845fec5', '15bd3111493725b44b035d575ea0dc0c', 'c6', '1010', 'v|search_path=public, pg_temp', '519'],
    array['fn_banco_clasificar(uuid,jsonb,text)', 'fdf4ef0dbabe780a0cb51ef83620d1d1', 'f5f01bf332f86e651da5acaef152b6e3', 'c6', '1010', 'v|search_path=public, pg_temp', ''],
    array['fn_banco_duplicado(uuid,boolean,text)', '6315bd9eda1aa367f8fff5ad11cbb5ab', '58aac3c6f048bf0be792090833e56dec', 'c6', '1010', 'v|search_path=public, pg_temp', ''],
    array['fn_banco_descasar(uuid,text)', '550bcee8d619a680a81ef5ddac9cb1aa', '5b1a47a5e21259347d21b90b87d3e0ca', 'c6', '1010', 'v|search_path=public, pg_temp', ''],
    array['fn_banco_control(text,text[])', '604d22168c09c7338ba6a335fee14501', '904ad2e6b72a2d79c90c987b71af0c6b', 'c6', '0010', 'v|search_path=public, pg_temp|jit=off', '1741'],
    array['fn_bandeja_precondiciones()', 'cd6f7a49d51e2b1753c586ac73134a72', '16ddb3795618fd80ba7afae5ece7c4ca', 'c17', '0000', 's|search_path=public, pg_temp', ''],
    array['fn_bandeja_version()', '30948c877debbffe494d2d7f20c3df60', 'cb3dc24b06562e8f8776041b8a105d52', 'c17', '0010', 'i|search_path=public, pg_temp', ''],
    array['fn_bandeja_falta_llano(text,text)', 'a253283d1ffc0b58bda3280239ffbefd', 'bb802e5f375a73c25250d3d04c44c420', 'c17', '0010', 'i|search_path=public, pg_temp', ''],
    array['fn_bandeja_nombra_palabras(text,boolean)', '1e965eb482e03540da202adf0a17e627', 'aad9cac48f56073f0c26a8a42cc7415d', 'c17', '0010', 'i|search_path=public, pg_temp', ''],
    array['fn_bandeja_recibo_nombra(text,text)', '-', '9ed93eb6853040e4982cb9e32f0220fd', 'c17', '0010', 's|search_path=public, pg_temp', ''],
    array['fn_bandeja_suma(uuid[],bigint,boolean)', '-', '06fc110aaf8e1d8c61d9ed74421b21b7', 'c17', '0010', 's|search_path=public, pg_temp|plan_cache_mode=force_custom_plan|enable_nestloop=off|jit=off', ''],
    array['fn_bandeja_suma_parte(jsonb)', '-', 'd82531f4b6b9788635bfde32abd35636', 'c17', '0010', 's|search_path=public, pg_temp', ''],
    array['fn_bandeja_suma_huella(jsonb)', '-', '0618f2d83fdd54ec68cd76df7b8736b0', 'c17', '0010', 'i|search_path=public, pg_temp', ''],
    array['fn_bandeja_otros_recibos(uuid)', '-', '5ba949a6ac0e6c700b2629e2636c80ed', 'c17', '0010', 's|search_path=public, pg_temp', ''],
    array['fn_bandeja_otros_llano(jsonb,jsonb)', '-', '6fd8137ef3dea65445480904d8108326', 'c17', '0010', 'i|search_path=public, pg_temp', ''],
    array['fn_bandeja_recibo_con_cargo(bigint)', '-', '88f82a82bbddc4d553147c408465d108', 'c17', '0010', 's|search_path=public, pg_temp', ''],
    array['fn_bandeja_factura_cargo(jsonb,uuid)', '-', '4d9724ee1663f1935ce48eabdd0f97ab', 'c17', '0010', 's|search_path=public, pg_temp', ''],
    array['fn_bandeja_suma_maneras(jsonb,text)', '-', 'e7387f6378d269ff1bedf17afb848dc4', 'c17', '0010', 's|search_path=public, pg_temp', ''],
    array['fn_bandeja_suma_lineas(text,jsonb)', '-', '25ba4a8003a51a5ecb8382d105669119', 'c17', '0010', 's|search_path=public, pg_temp', ''],
    array['fn_bandeja_sin_foto_lote(uuid)', '4f4e6e4cadd46147fc731c28a6b341c1', '755d39fe65f0be7cc62c428c66b5ee78', 'c17', '0010', 's|search_path=public, pg_temp', ''],
    array['fn_bandeja_sin_foto_de(uuid[],jsonb)', 'c500e2a7f4b0e134ae5d6b5013ccb2b0', 'a48330dbefa5a082a2a14430df9107d7', 'c17', '0010', 's|search_path=public, pg_temp', ''],
    array['fn_bandeja_sin_foto_validar(numeric,jsonb,jsonb)', '4a8d0d584a97ac6b13bbc7114f013d4c', '1f3801b22616dd4ac14be47585e64db0', 'c17', '0010', 's|search_path=public, pg_temp', ''],
    array['fn_bandeja_sin_foto_rec(uuid,jsonb)', 'f03195b2231e2cd7048b1a96b3247ea7', '1f04c83354444231f562a0b2fa88dcbd', 'c17', '0010', 's|search_path=public, pg_temp', ''],
    array['fn_bandeja_en_banco(jsonb)', '0edb76f9e2f552e17a8b174e642fccde', '00e0f237dd7266db31d8030cabb5c1d5', 'c17', '0010', 's|search_path=public, pg_temp', ''],
    array['fn_bandeja_unir(uuid,bigint,jsonb)', '92af35e09f7eb5270c13a397b70b7d4d', 'cb8731b935e5fdbf0b9be9eb539b94c6', 'c17', '0010', 'v|search_path=public, pg_temp', ''],
    array['fn_bandeja_opcion_huella(jsonb)', '171123a9b8a80d1e283c29def5fcf4a3', '4ebf7aef3a986f8cc33aee9780b82f99', 'c17', '0010', 'i|search_path=public, pg_temp', ''],
    array['fn_bandeja_opcion_texto(jsonb,numeric,uuid)', 'c69e90a4869246bf36c446a0f697ff31', '0df3197aa1f9971746db932d30b5752f', 'c17', '0010', 's|search_path=public, pg_temp', ''],
    array['fn_bandeja_puerta(uuid,text,jsonb,text)', 'd0e140f9c0e60c46823bf235ef34aecc', '6113d70248602865084f88464363db85', 'c17', '0010', 'v|search_path=public, pg_temp', ''],
    array['fn_bandeja_hacer(uuid,text,jsonb,jsonb)', '627f72dc08933d7fb5046ec15d32637d', '54c2b077348281263aedf0c4cc61a8b4', 'c17', '0010', 'v|search_path=public, pg_temp', '638'],
    array['fn_bandeja_recomendar(uuid,jsonb)', '3eeefc7797786593e71a5b2e25fbbb95', '02dae640f016ebf924d68f7677f275ec', 'c17', '0010', 's|search_path=public, pg_temp', '725'],
    array['fn_bandeja_recibos(jsonb)', '21c47c958b01e720e45ac7b6f03ca09e', '80d50c7edea86ee7ef15e6ad1c53c13d', 'c17', '0010', 'v|search_path=public, pg_temp', ''],
    array['fn_bandeja_uniones(text[])', 'aef4b9363e12f1d5e73f8b0713075dd7', 'a18b00913ec9b488b083324ac9357285', 'c17', '0010', 's|search_path=public, pg_temp', ''],
    array['fn_bandeja_leer(jsonb)', '2789cdcf9cb936d769ab9a7b71904e54', 'efcb9cbc57b680f8496c9e962d636003', 'c17', '0010', 's|search_path=public, pg_temp', '590'],
    array['fn_bandeja_repetidos(jsonb)', '-', 'a752ab74840b1ce088f7023694cc652b', 'c17', '0010', 's|search_path=public, pg_temp', ''],
    array['fn_bandeja_control()', '63c55714bec766beb866ad93e8196afc', '5f2af64ec10ed06b0cc389a637a19eb5', 'c17', '0010', 's|search_path=public, pg_temp', '']];
  -- y la huella del texto de cada comentario que se pone
  c_com   constant text[][] := array[
    array['fn_puente_en_banco_no(bigint,uuid,text,uuid)', 'a4016ddce537254636bc958d4bbe4939'],
    array['fn_puentes_factura_partes(bigint)', '498705a843384a70fdf42400c2c6784a'],
    array['fn_puente_recibos_repetidos_mirar(text,text)', '6c84152f1c6904e2cdaade4dd0fd8365'],
    array['fn_puente_recibos_suma_mirar()', 'c4a39daf5406702867138a155f25b3ae'],
    array['fn_banco_casar_con(uuid,jsonb,text)', '206fdab74123a4a4fda0d4679f9930ac'],
    array['fn_banco_clasificar(uuid,jsonb,text)', 'e718c0dc1d96b13e3b339fdc6e701491'],
    array['fn_banco_duplicado(uuid,boolean,text)', '48e507c12f178a56ccdce5f6c6e845f0'],
    array['fn_banco_descasar(uuid,text)', '4e9da9bf892c4871a290522b0500d91d'],
    array['fn_banco_control(text,text[])', '6aa5a16386f76fd7e435e424f907e9ac'],
    array['fn_banco_version()', 'e54c21f9bf84b46c737782a85cd5934f'],
    array['fn_banco_suma(uuid[],bigint,boolean)', 'fbbacfbc31c6cd6ec65d75b3a04d5c9b'],
    array['fn_banco_dijo_no(uuid,text,text)', 'b479c665ec43633f9b2571d2a5a0d06b'],
    array['fn_banco_recibo_nombra(text,text,text)', 'ebf54c443852a27386921b58a27ba467'],
    array['fn_bandeja_precondiciones()', '8ec309ab7df50478b561c80239ea2d64'],
    array['fn_bandeja_version()', 'de6b9e1947354b6761af63fc77f8f51c'],
    array['fn_bandeja_falta_llano(text,text)', '53775591102bc301f314278a37fc68c5'],
    array['fn_bandeja_nombra_palabras(text,boolean)', 'e6673ba3456e378440d89e9bb863be97'],
    array['fn_bandeja_recibo_nombra(text,text)', '407817414ab0273977a6fd4ab873c9da'],
    array['fn_bandeja_suma(uuid[],bigint,boolean)', 'c6226fbccfe49c8d4d09a2f0d4c5c12f'],
    array['fn_bandeja_suma_parte(jsonb)', 'd23bf05f8747a67222bb62f9dd5fcc5c'],
    array['fn_bandeja_suma_huella(jsonb)', 'afb01323bf95aba0859330a1d060dbc5'],
    array['fn_bandeja_otros_recibos(uuid)', 'f04e349dd202c2fd2fd0a7067a4905ee'],
    array['fn_bandeja_otros_llano(jsonb,jsonb)', '58cdff852f3341cbdaf16f4f49e07e62'],
    array['fn_bandeja_recibo_con_cargo(bigint)', 'c655724cd262c0775761626c36c820eb'],
    array['fn_bandeja_factura_cargo(jsonb,uuid)', '29e508b7d62c777daac0c0db1d24a512'],
    array['fn_bandeja_suma_maneras(jsonb,text)', '061b5f98df35d0793d4d6f86d992b670'],
    array['fn_bandeja_suma_lineas(text,jsonb)', 'ca60300be5a0ac126fcb949ca063a39c'],
    array['fn_bandeja_sin_foto_lote(uuid)', '828363e21b4314ba17092b1a09dc6410'],
    array['fn_bandeja_sin_foto_de(uuid[],jsonb)', 'dd356f59c1b751b2ec78c5f4829a33f7'],
    array['fn_bandeja_sin_foto_validar(numeric,jsonb,jsonb)', '2249af91038142559719f0918fb94083'],
    array['fn_bandeja_sin_foto_rec(uuid,jsonb)', '666c8c8e070b2b20702a8efff9306acb'],
    array['fn_bandeja_en_banco(jsonb)', 'fe70fb820c8ccabc020157a3d797f8a4'],
    array['fn_bandeja_unir(uuid,bigint,jsonb)', 'fbd9126079540b9727627066b790dcbb'],
    array['fn_bandeja_opcion_huella(jsonb)', 'b9af933f75b962bdef7ee260e7ec2184'],
    array['fn_bandeja_opcion_texto(jsonb,numeric,uuid)', '38d2ad8ce7a3044e4aa3a7f47ac5537b'],
    array['fn_bandeja_puerta(uuid,text,jsonb,text)', 'ae8fd6bce878474ecfa07d66cf7325b5'],
    array['fn_bandeja_hacer(uuid,text,jsonb,jsonb)', 'cf6ce5b9c7858d9c37151841f4d2fd3e'],
    array['fn_bandeja_recomendar(uuid,jsonb)', '4ce124c9ac791219c4de3b08a74e3567'],
    array['fn_bandeja_recibos(jsonb)', '14dd0f8e7591964447d6c7c47f5f73c0'],
    array['fn_bandeja_uniones(text[])', 'faa0e75efa74b5882531e0bf3515fa1e'],
    array['fn_bandeja_leer(jsonb)', '7ef19f87f3a038be10044ac976a2fb25'],
    array['fn_bandeja_repetidos(jsonb)', '65f415057ea70115c4f9ae158fb78b33'],
    array['fn_bandeja_control()', 'e9b643f7a2fc7690c9702edde48566f8']];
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
  v_puentes text;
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
  v_ren text := '';
  v_nue int := 0;
  v_vie int := 0;
  v_hue text;
  v_t   int;
begin
  if not pg_try_advisory_xact_lock(820261224, hashtext('cargo-de-varios-gastos')) then
    raise exception using errcode = 'MX000',
      message = c_no || 'este mismo archivo se está pegando ahora en otra pestaña o en otro aparato. Espera un minuto y vuelve a pegarlo: si el otro entró, este dirá «ya tenía».';
  end if;
  if to_regprocedure('public.fn_puente_version()') is null or to_regprocedure('public.fn_banco_version()') is null
     or to_regprocedure('public.fn_bandeja_version()') is null then
    raise exception using errcode = 'MX000',
      message = c_no || 'esta base no tiene pegados los puentes, el banco y la Bandeja. ¿Es la base de la app? Avisa (para quien lo revise: faltan c3-puentes.sql, c6-banco.sql o c17-bandeja.sql).';
  end if;
  v_c3 := public.fn_puente_version(); v_c6 := public.fn_banco_version(); v_c17 := public.fn_bandeja_version();
  v_ya := v_c3 = 2026122401 and v_c6 = 2026122401 and v_c17 = 2026122401;
  if v_c3 = 2026120901 and v_c6 = 2026121801 and v_c17 = 2026121803 then
    raise exception using errcode = 'MX000',
      message = c_no || 'FALTA EL ARREGLO DEL 23-DIC, que son dos archivos. Pega antes 25-1 y 25-2, enteros y en ese orden (cada uno enseña sus filas «ok:»), y después vuelve a pegar este.';
  elsif v_c3 = 2026122301 and v_c6 = 2026122301 and v_c17 = 2026121803 then
    raise exception using errcode = 'MX000',
      message = c_no || 'FALTA LA SEGUNDA PARTE DEL ARREGLO DEL 23-DIC. Pega antes 25-2, entero (enseña sus filas «ok:»), y después vuelve a pegar este.';
  elsif not v_ya and not (v_c3 = 2026122301 and v_c6 = 2026122301 and v_c17 = 2026122301) then
    raise exception using errcode = 'MX000',
      message = c_no || format('esta base no está como la deja el arreglo del 23-dic. No sigas, y avisa. '
                               '(Para quien lo revise: las marcas de los puentes, el banco y la Bandeja son %s, %s y %s, y este arreglo es para las tres en 2026122301. %s)',
                               v_c3, v_c6, v_c17,
                               case when v_c3 > 2026122401 or v_c6 > 2026122401 or v_c17 > 2026122401
                                    then 'Alguna es posterior a este arreglo: ya no hace falta, o va el hecho para esas marcas.'
                                    when 2026122401 in (v_c3, v_c6, v_c17)
                                    then 'Alguna ya es la de este arreglo y otra no: se pegan c3-puentes.sql, c6-banco.sql (sus tres partes) y c17-bandeja.sql de hoy, enteras y en ese orden.'
                                    else 'Las tres no son de la misma entrega: antes va lo que falte hasta el 23-dic.' end);
  end if;
  -- (lo que las funciones de hoy llaman y no pone este arreglo: tiene que estar)
  foreach v_x in array array['es_dueno', 'fn_banco_anexos_reversar', 'fn_banco_apertura_aviso', 'fn_banco_apertura_casadas', 'fn_banco_apertura_estado',
                             'fn_banco_apertura_opciones', 'fn_banco_apertura_previas', 'fn_banco_asiento', 'fn_banco_asiento_edgar', 'fn_banco_casar',
                             'fn_banco_casar_lineas', 'fn_banco_casar_transferencia', 'fn_banco_cheque_num', 'fn_banco_clase_de', 'fn_banco_cobrar',
                             'fn_banco_cobro_propia', 'fn_banco_cobro_reclama', 'fn_banco_comercio', 'fn_banco_contexto', 'fn_banco_contexto_facturas',
                             'fn_banco_criterio_casado', 'fn_banco_criterio_libro', 'fn_banco_deposito_explicado', 'fn_banco_descasar_interno', 'fn_banco_dice',
                             'fn_banco_es_accionista', 'fn_banco_es_propia', 'fn_banco_exigir_dueno', 'fn_banco_firma', 'fn_banco_firma_mov',
                             'fn_banco_lados', 'fn_banco_lados_linea', 'fn_banco_limpio', 'fn_banco_lineas_de', 'fn_banco_lineas_libres',
                             'fn_banco_marca', 'fn_banco_norm', 'fn_banco_obra_de', 'fn_banco_otro_lado', 'fn_banco_otro_total',
                             'fn_banco_partida_clave', 'fn_banco_pool', 'fn_banco_proc', 'fn_banco_proponer', 'fn_banco_prov_mira',
                             'fn_banco_quitada', 'fn_banco_resumen', 'fn_banco_saldo_libros', 'fn_banco_tipo_cuenta', 'fn_banco_tomar',
                             'fn_banco_tr_fecha', 'fn_banco_transferencia', 'fn_banco_transferencia_bloqueo', 'fn_banco_ventana', 'fn_bandeja_categorias',
                             'fn_bandeja_co', 'fn_bandeja_cobro_de', 'fn_bandeja_contraparte', 'fn_bandeja_cuenta_llana', 'fn_bandeja_cuenta_prov',
                             'fn_bandeja_cuentas_propias', 'fn_bandeja_deposito_exacto', 'fn_bandeja_deshacer', 'fn_bandeja_dia', 'fn_bandeja_dia_compra',
                             'fn_bandeja_elige', 'fn_bandeja_ensayo', 'fn_bandeja_espera_llano', 'fn_bandeja_exigir_dueno', 'fn_bandeja_facturas',
                             'fn_bandeja_freno_llano', 'fn_bandeja_gasto_claro', 'fn_bandeja_grande', 'fn_bandeja_grupo_rec', 'fn_bandeja_llano',
                             'fn_bandeja_lo_deshizo', 'fn_bandeja_memoria_vale', 'fn_bandeja_misma_tienda', 'fn_bandeja_no_compra', 'fn_bandeja_nombra',
                             'fn_bandeja_nombra_cuadra', 'fn_bandeja_num', 'fn_bandeja_obra_cabe', 'fn_bandeja_obra_del_dia', 'fn_bandeja_obra_dia_hist',
                             'fn_bandeja_obra_dia_mes', 'fn_bandeja_obra_dia_no', 'fn_bandeja_obra_topes', 'fn_bandeja_opcion_cero', 'fn_bandeja_opcion_pide',
                             'fn_bandeja_prestamista', 'fn_bandeja_prestamista_quiza', 'fn_bandeja_proyectos', 'fn_bandeja_puertas', 'fn_bandeja_quien',
                             'fn_bandeja_recordar', 'fn_bandeja_sin_foto', 'fn_bandeja_solo_de_mas', 'fn_bandeja_sugerida', 'fn_bandeja_tarifa',
                             'fn_bandeja_tarifa_aprender', 'fn_bandeja_usd', 'fn_bandeja_validar', 'fn_cobro_anular', 'fn_conciliacion_items',
                             'fn_desde_editor', 'fn_fecha_miami', 'fn_prestamo_cuota', 'fn_puente_corte', 'fn_puente_cuenta_de',
                             'fn_puente_cuenta_gasto_mal', 'fn_puente_cuenta_mal', 'fn_puente_en_apertura', 'fn_puente_en_banco_documento', 'fn_puente_en_banco_soltar',
                             'fn_puente_en_banco_unir', 'fn_puente_es_mano_de_obra', 'fn_puente_externo', 'fn_puente_externo_plan', 'fn_puente_marcar_error',
                             'fn_puente_monto', 'fn_puente_normalizar', 'fn_puente_plan_no', 'fn_puente_recibo', 'fn_puente_recibo_candados',
                             'fn_puente_recibo_doc', 'fn_puente_recibo_en_banco', 'fn_puente_recibo_proveedor', 'fn_puente_recibo_ticket', 'fn_puente_revisado',
                             'fn_puente_sustituible', 'fn_puente_terminos_a_cuenta', 'fn_puente_ultimos4', 'fn_puente_vivo', 'fn_puentes_confirmar',
                             'fn_puentes_en_banco_igual', 'fn_puentes_en_banco_sello', 'fn_reversar_interno', 'fn_rol_llamante'] loop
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
      v_mal := v_mal || format('%s%s (de %s) no es la del 23-dic ni la de hoy (su huella es %s)',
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
      message = c_no || format('la base está a medias: sus marcas dicen %s, pero %s de las funciones de este arreglo %s. No sigas, y avisa (para quien lo revise: se pegan c3-puentes.sql, c6-banco.sql y c17-bandeja.sql de hoy, enteras y en ese orden).',
                               case when v_ya then 'que este arreglo ya está pegado' else 'que no está pegado' end, case when v_ya then v_vie else v_nue end,
                               case when v_ya then 'son las de antes' else 'ya son las de hoy' end);
  end if;
  -- (las que van por tramos copian líneas de la que hay: el mismo cuerpo, y además en las mismas líneas)
  if v_ren <> '' then
    raise exception using errcode = 'MX000',
      message = c_no || format('una de las funciones grandes está escrita con otros renglones, y este archivo copia de ella los que no cambian. No sigas, y avisa (para quien lo revise: %s; se pegan las capas de hoy enteras).', v_ren);
  end if;
  -- (una función de una versión intermedia de la Bandeja que nunca fue a producción: este arreglo no borra nada)
  if to_regprocedure('public.fn_bandeja_suma_maneras(jsonb)') is not null then
    raise exception using errcode = 'MX000',
      message = c_no || 'esta base tiene algo de una versión intermedia de la Bandeja que nunca fue a producción. No sigas, y avisa (para quien lo revise: fn_bandeja_suma_maneras(jsonb); se pega la c17-bandeja.sql de hoy, entera).';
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
  -- (el disparador de los recibos: el de antes mira lo que entra y lo que cambia; el de hoy, también lo que se borra)
  if not exists (select 1 from pg_trigger t
                  where t.tgrelid = 'public.recibos'::regclass and t.tgname = 'trg_puente_recibos_despues'
                    and t.tgfoid = to_regprocedure('public.fn_puente_recibos_despues()') and t.tgtype = case when v_ya then 29 else 21 end
                    and t.tgdeferrable and t.tginitdeferred and t.tgenabled = 'O') then
    raise exception using errcode = 'MX000',
      message = c_no || 'el aviso que da la tabla de recibos cuando un gasto entra o cambia no está como lo deja su archivo. No sigas, y avisa (para quien lo revise: el disparador trg_puente_recibos_despues; se pega la c3-puentes.sql de hoy, entera).';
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
  -- (cómo está todo, para comprobar al final que nada de lo guardado, de los permisos ni de los controles cambió. Los cuadres 27 y 28
  -- son nuevos: miran lo que nadie miraba, y su rojo no detiene nada)
  v_secdef := (select count(*) from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef);
  execute c_foto into v_foto;
  select coalesce(string_agg(k.orden::text, ', ' order by k.orden), '') into v_cuadres
    from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok and k.orden not in (27, 28);
  select coalesce(string_agg(k.control, ', ' order by k.control), '') into v_puentes from public.fn_puentes_verificar() k where k.ok is distinct from true;
end;

-- ---------------------------------------------------------------------
-- 2 · LOS PUENTES (c3): lo de la c3-puentes.sql de hoy, tal cual, en su
--     orden: el «no» del dueño a varios gastos, la factura entera y sus
--     partes, los recibos que esperan por un repetido o por una suma y se
--     miran otra vez, y el plan del recibo. Aquí nadie ve nada a medias: lo
--     que se pone no existe para la app hasta que el bloque entero acaba.
-- ---------------------------------------------------------------------
  v_quien := 'la app abierta en algún aparato, u otro pegado a la vez';

  v_paso := 'fn_puente_en_banco_no(bigint,uuid,text,uuid)';
  execute $mx_l24$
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
  -- (C-F47) los «no» que se escriben de un mismo toque —los de todos los gastos de una suma, con su mismo porqué— son UNA respuesta:
  -- llevan la hora del primero, y así salen en un solo renglón y se quitan juntos
  f.creado_el := coalesce((select max(n.creado_el) from puente_en_banco n
                            where n.movimiento_id = p_mov and n.origen = 'no' and n.suelto_el is null and n.motivo = left(v_m, 500)
                              and n.creado_el >= now()), clock_timestamp());
  f.sello := fn_puentes_en_banco_sello(f);
  perform set_config('mx_puente.escribe', 'puente_en_banco', true);
  insert into puente_en_banco (id, recibo_id, movimiento_id, asiento_id, orden, monto, origen, documento, motivo, creado_por, creado_el, sello)
  values (f.id, f.recibo_id, f.movimiento_id, f.asiento_id, f.orden, f.monto, f.origen, f.documento, f.motivo, f.creado_por, f.creado_el,
          f.sello);
  perform set_config('mx_puente.escribe', '', true);
  return f.id;
end $$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_puente_en_banco_no(bigint, uuid, text, uuid) from public, anon, authenticated, service_role;
$mx_l24$;

  v_paso := 'fn_puentes_factura_partes(bigint)';
  execute $mx_l24$
create or replace function public.fn_puentes_factura_partes(p_recibo bigint default null)
returns table (entero bigint, parte bigint, entero_dentro boolean, parte_dentro boolean, dato text)
language plpgsql stable
set search_path = public, pg_temp
set enable_seqscan = off   -- (con pocos cientos de recibos la base prefiere leerlos todos, y son diez veces más que ir por el índice)
set jit = off              -- (con lo de arriba el costo calculado pasa del tope del JIT, como en fn_bandeja_suma de c17)
as $$
declare
  v_num text;
  v_ids bigint[];
begin
  -- PRIMERO, SI HAY DE QUÉ HABLAR: esto corre con cada recibo que entra, y casi nunca otros dos llevan su número. Salen por
  -- recibos_ticket_idx (guarda los ceros de delante: con ninguno, con uno… y, por tramo, con más de veinte). Sin p_recibo, un repaso
  if p_recibo is not null then
    select ltrim(lower(regexp_replace(r.num_recibo, '[^0-9A-Za-z]', '', 'g')), '0') into v_num from recibos r where r.id = p_recibo;
    if v_num is null or length(v_num) < 3 then
      return;
    end if;
    select array_agg(x.id) into v_ids
      from (select r.id, nullif(regexp_replace(lower(coalesce(r.num_recibo, '')), '[^0-9a-z]', '', 'g'), '') as n from recibos r where r.num_recibo is not null) x
     where x.n = any (array(select repeat('0', z) || v_num from generate_series(0, 20) z))
        or x.n >= repeat('0', 21) and x.n < repeat('0', 20) || '1' and ltrim(x.n, '0') = v_num;
  else
    select array_agg(i.id) into v_ids
      from (select array_agg(r.id) as ids from recibos r
             where r.estado in ('sin_foto', 'leido', 'conciliado', 'anulado') and r.num_recibo is not null and round(r.total, 2) > 0
             group by ltrim(upper(regexp_replace(r.num_recibo, '[^0-9A-Za-z]', '', 'g')), '0')
            having count(*) >= 3) x cross join lateral unnest(x.ids) i(id);
  end if;
  if v_ids is null or cardinality(v_ids) < 3 then
    return;
  end if;
  -- (de 3 a 21 recibos del mismo proveedor y el mismo número, y uno es la suma exacta de todos los demás. «dentro»: ya está en el
  -- libro por su recibo, o enlazado a su cargo. Si el dueño dijo que estos mismos son distintos, no son nada)
  return query
  with b as (
    select r.id, round(r.total, 2) as total, r.contabilizado_en, r.estado <> 'anulado' as viva,
           ltrim(upper(regexp_replace(r.num_recibo, '[^0-9A-Za-z]', '', 'g')), '0') as num,
           coalesce('id:' || pa.proveedor_id::text, nullif(regexp_replace(lower(coalesce(r.proveedor, '')), '[^a-z0-9]', '', 'g'), '')) as pk
      from recibos r
      left join proveedores_alias pa on pa.alias = lower(btrim(regexp_replace(coalesce(r.proveedor, ''), '[[:space:]]+', ' ', 'g')))
     where r.estado in ('sin_foto', 'leido', 'conciliado', 'anulado') and r.num_recibo is not null and round(r.total, 2) > 0
       and r.id = any (v_ids)),
  h as (
    select b.*, count(*) over w as n, max(b.total) filter (where b.viva) over w as mayor, bool_or(b.id = p_recibo) over w as con_ese
      from b where length(b.num) >= 3 and b.pk is not null
    window w as (partition by b.pk, b.num)),
  -- (falta: la entera menos las partes vivas; ha de ser cero o lo anulado: todo, todo sin repetidos, o uno)
  g as (
    select h.*, 2 * h.mayor - sum(h.total) filter (where h.viva) over w as falta,
           array_agg(h.total) filter (where not h.viva and h.total < h.mayor) over w as anul
      from h window w as (partition by h.pk, h.num)),
  -- (los que lo son. Solo de ellos se mira si ya están dentro)
  s as (
    select g.id, g.pk, g.num, g.total = g.mayor as es,
           string_agg(g.id || '=' || g.total, ',') over (partition by g.pk, g.num order by g.id range between unbounded preceding and unbounded following) as todos,
           g.contabilizado_en is not null
           or exists (select 1 from asientos a
                       where a.procedencia ? 'recibos_sin_foto'
                         and (a.procedencia->'recibos_sin_foto') @> jsonb_build_array(jsonb_build_object('recibo', g.id))
                         and a.origen_tabla = 'movimientos_banco' and a.camino not in ('reverso', 'reverso_automatico')
                         and not exists (select 1 from asientos x where x.reversa_a = a.id and x.camino = 'reverso'))
           or exists (select 1 from puente_en_banco u join asientos a on a.id = u.asiento_id
                       where u.recibo_id = g.id and u.suelto_el is null and u.origen <> 'no'
                         and a.camino not in ('reverso', 'reverso_automatico')
                         and not exists (select 1 from asientos x where x.reversa_a = a.id and x.camino = 'reverso')) as dentro
      from g where g.viva and g.n between 3 and 21 and (p_recibo is null or g.con_ese)
                   and (g.falta = 0 or g.falta = any (g.anul) or g.falta in (select sum(t) from unnest(g.anul) t union all select sum(distinct t) from unnest(g.anul) t)))
  select e.id, p.id, e.dentro, p.dentro, 'partes:' || e.id || ':' || e.todos
    from s e
    join s p on p.pk = e.pk and p.num = e.num and not p.es
   where e.es
     and not exists (select 1 from puente_revisados pr
                      where pr.tabla = 'recibos' and pr.codigo = 'duplicado' and pr.dato = 'partes:' || e.id || ':' || e.todos);
end $$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_puentes_factura_partes(bigint) from public, anon, authenticated, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_puentes_factura_partes(bigint) to authenticated;
$mx_l24$;

  v_paso := 'fn_puente_recibo_plan(bigint)';
  execute $mx_l24$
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
  v_su       record;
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
  -- (C-F47) LA FACTURA ENTERA Y SUS PARTES: entra un lado. El que llega con el otro ya en el libro (o en su cargo) espera
  if v_dup.id is null and v_vivo.id is null and v_provk is not null and length(v_tnum) >= 3 then
    select x.id, coalesce(a.numero, fn_puente_recibo_en_banco(x.id)->0->>'numero') as numero, x.dato, x.que into v_dup
      from (select case when f.entero = r.id then min(f.parte) filter (where f.parte_dentro) else f.entero end as id, min(f.dato) as dato,
                   format('la factura #%s de %s está entera en el recibo %s y repartida en los recibos %s, que suman lo mismo%s',
                          r.num_recibo, r.proveedor, f.entero, string_agg(f.parte::text, ', ' order by f.parte),
                          case when sum(round(p.total, 2)) <> max(round(e.total, 2)) then ' con lo que anulaste' end) as que
              from fn_puentes_factura_partes(r.id) f join recibos p on p.id = f.parte join recibos e on e.id = f.entero
             group by f.entero
            having case when f.entero = r.id then bool_or(f.parte_dentro) else bool_or(f.entero_dentro) end) x
      left join recibos o on o.id = x.id
      left join asientos a on a.id = o.contabilizado_en;
  end if;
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

  -- (C-F47) SU CARGO YA ESTÁ REGISTRADO A MANO, SOLO QUE SUMADO CON OTROS GASTOS: este recibo, con otros sueltos del mismo proveedor
  -- (la misma factura o el mismo día), suma al centavo un cargo registrado sin ellos. Entrar ahora lo pondría dos veces: espera a
  -- que Edgar diga, en la Bandeja. Solo la primera vez que entra (lo que ya está en el libro no se saca solo)
  -- (la regla es de c17, que se pega después: sin ella no se frena, como siempre; y suma_ya la pone c6 mientras los cambia por su cargo)
  if v_vivo.id is null and coalesce(current_setting('mx_puente.suma_ya', true), '') = '' and to_regprocedure('public.fn_bandeja_suma(uuid[],bigint,boolean)') is not null then
    execute 'select s.partes, m.fecha, -m.monto as monto, a.numero from public.fn_bandeja_suma(null, $1, true) s '
            'join movimientos_banco m on m.id = s.movimiento join asientos a on a.id = s.registrado order by m.fecha, m.id limit 1'
       into v_su using r.id;
    if v_su.numero is not null then
      return fn_puente_plan_no('pendiente', 'en_suma',
        format('Con %s suma el cargo del %s por %s que ya registraste a mano (%s): si entra ahora, ese dinero queda dos veces. '
               'Contéstalo arriba en la Bandeja.',
               (select string_agg(format('el gasto %s (%s)', x->>'recibo', x->>'total'), ' y ' order by (x->>'recibo')::bigint)
                  from jsonb_array_elements(v_su.partes) x where x->>'recibo' <> r.id::text),
               to_char(v_su.fecha, 'YYYY-MM-DD'), v_su.monto, v_su.numero), v_firma, v_doc);
    end if;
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
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_puente_recibo_plan(bigint) from public, anon, authenticated, service_role;
$mx_l24$;

  v_paso := 'fn_puente_recibos_repetidos_mirar(text,text)';
  execute $mx_l24$
create or replace function public.fn_puente_recibos_repetidos_mirar(p_num text default null, p_ruta text default null) returns void
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v     bigint;
  v_ids bigint[];
  v_mis bigint[] := '{}';
begin
  select array_agg(x.id order by x.id) into v_ids
    from (select r.id, nullif(btrim(r.ruta), '') as ruta, ltrim(regexp_replace(lower(coalesce(r.num_recibo, '')), '[^0-9a-z]', '', 'g'), '0') as num, round(r.total, 2) as total
            from puente_documentos d join recibos r on r.id = d.documento_id::bigint
           where d.tabla = 'recibos' and d.estado = 'pendiente' and d.codigo = 'duplicado' and r.estado is distinct from 'anulado') x
   where case when coalesce(p_num, p_ruta) is not null
              then x.ruta = btrim(p_ruta) or x.num <> '' and x.num = ltrim(regexp_replace(lower(p_num), '[^0-9a-z]', '', 'g'), '0')
              else not exists (select 1 from recibos o where btrim(o.ruta) = x.ruta and o.id <> x.id and o.estado is distinct from 'anulado')
                   and not exists (select 1 from recibos o
                                    where nullif(regexp_replace(lower(coalesce(o.num_recibo, '')), '[^0-9a-z]', '', 'g'), '')
                                          = any (array(select repeat('0', z) || x.num from generate_series(0, 9) z where x.num <> ''))
                                      and o.id <> x.id and o.estado is distinct from 'anulado'
                                      and (round(o.total, 2) = x.total or o.contabilizado_en is not null or fn_puente_recibo_en_banco(o.id) is not null)) end;
  -- (todos sin su «duplicado» antes de planear el primero: la suma los ve juntos)
  foreach v in array coalesce(v_ids, '{}') loop
    perform 1 from recibos where id = v for update skip locked;
    if found and fn_puente_recibo_candados(v, true) then
      update puente_documentos set codigo = null where tabla = 'recibos' and documento_id = v::text;
      v_mis := v_mis || v;
    end if;
  end loop;
  foreach v in array v_mis loop
    begin
      perform fn_puente_recibo(v, 'banco');
    exception when others then
      if sqlstate like '57%' then
        raise;
      end if;
      perform fn_puente_marcar_error('recibos', v::text, sqlstate, sqlerrm);
    end;
  end loop;
end $$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_puente_recibos_repetidos_mirar(text, text) from public, anon, authenticated, service_role;
$mx_l24$;

  v_paso := 'fn_puente_recibos_suma_mirar()';
  execute $mx_l24$
create or replace function public.fn_puente_recibos_suma_mirar() returns int
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v bigint;
  n int := 0;
begin
  -- (C-F47) LOS QUE ESPERAN POR UNA SUMA (en_suma), OTRA VEZ: cuando lo que los paró cambió (se deshizo el registro, se dijo que no, se
  -- corrigió o se anuló otro gasto). Pocos; lo que falle al mirar uno no tumba al que llama
  for v in select d.documento_id::bigint from puente_documentos d
            where d.tabla = 'recibos' and d.estado = 'pendiente' and d.codigo = 'en_suma' and d.documento_id ~ '^-?[0-9]{1,18}$'
            order by 1 limit 200 loop
    begin
      perform fn_puente_recibo(v, 'banco');
      n := n + 1;
    exception when others then
      if sqlstate like '57%' then
        raise;
      end if;
      perform fn_puente_marcar_error('recibos', v::text, sqlstate, sqlerrm);
    end;
  end loop;
  perform fn_puente_recibos_repetidos_mirar();
  return n;
end $$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_puente_recibos_suma_mirar() from public, anon, authenticated, service_role;
$mx_l24$;

  v_paso := 'fn_puente_recibos_despues()';
  execute $mx_l24$
create or replace function public.fn_puente_recibos_despues()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if tg_op = 'DELETE' then
    perform fn_puente_recibos_repetidos_mirar(old.num_recibo, old.ruta);
    return null;
  end if;
  if tg_op = 'UPDATE' and (to_jsonb(new) - 'contabilizado_en') = (to_jsonb(old) - 'contabilizado_en') then
    return null;
  end if;
  begin
    perform fn_puente_recibo(new.id, lower(tg_op));
  exception when others then
    perform fn_puente_marcar_error('recibos', new.id::text, sqlstate, sqlerrm);
  end;
  -- (y los que esperaban por ser repetidos de este)
  if tg_op = 'UPDATE' and old.estado is distinct from 'anulado'
     and (new.estado = 'anulado' or (new.num_recibo, new.proveedor, new.ruta) is distinct from (old.num_recibo, old.proveedor, old.ruta)) then
    perform fn_puente_recibos_repetidos_mirar(old.num_recibo, old.ruta);
  end if;
  return null;
end $$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_puente_recibos_despues() from public, anon, authenticated, service_role;
$mx_l24$;

  v_paso := 'fn_puente_confirmar(text,bigint,text,text)';
  execute $mx_l24$
create or replace function public.fn_puente_confirmar(p_tabla text, p_id bigint, p_codigo text, p_motivo text)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_plan jsonb;
  v_res  jsonb;
  v_dato text;
begin
  if coalesce(btrim(p_motivo), '') = '' then
    raise exception using errcode = '22023',
      message = 'Confirmarlo dice por qué (motivo): p. ej. «ticket de septiembre, ya está en QuickBooks».';
  end if;
  if p_tabla is null or p_tabla not in ('recibos', 'trabajos_externos') then
    raise exception using errcode = '22023',
      message = format('Se confirman recibos o trabajos_externos (llegó «%s»).', coalesce(p_tabla, ''));
  end if;
  if p_codigo is null or p_codigo not in ('fecha_antes_del_corte', 'fecha_posterior_a_subida', 'duplicado', 'impuesto', 'devolucion', 'partes')
     or (p_tabla = 'trabajos_externos' and p_codigo <> 'fecha_antes_del_corte') then
    raise exception using errcode = '22023',
      message = format('«%s» no es una pregunta que se confirme en %s (fecha_antes_del_corte, y en recibos también '
                       'fecha_posterior_a_subida, duplicado, impuesto, devolucion, partes).', coalesce(p_codigo, ''), p_tabla);
  end if;
  perform 1 from periodos for share;
  if p_tabla = 'recibos' then
    perform 1 from recibos where id = p_id for update;
    v_plan := fn_puente_recibo_plan(p_id);
  else
    perform 1 from trabajos_externos where id = p_id for update;
    v_plan := fn_puente_externo_plan(p_id);
  end if;
  -- Lo que pregunta: la duda por la que espera, o la del aviso con que ya
  -- entró (un total tecleado por Edgar que el subtotal y el tax no suman:
  -- confirmarlo quita el aviso).
  if v_plan->>'accion' = 'postear' then
    v_plan := coalesce(v_plan->'aviso', '{}'::jsonb) || jsonb_build_object('accion', 'postear', 'documento', v_plan->'documento');
  end if;
  if p_codigo = 'partes' then
    select min(f.dato) into v_dato from fn_puentes_factura_partes(p_id) f;
    if v_dato is null then
      raise exception using errcode = 'MX008', message = 'Esos gastos ya no son una factura anotada entera y además por partes: míralos otra vez.';
    end if;
  elsif v_plan->>'codigo' is distinct from p_codigo then
    raise exception using errcode = 'MX008',
      message = format('%s %s no está esperando por eso (%s): está en «%s». %s', p_tabla, p_id, p_codigo,
                       coalesce(v_plan->>'codigo', v_plan->>'accion'), coalesce(v_plan->>'motivo', ''));
  end if;
  v_dato := coalesce(v_dato, v_plan->>'dato', to_char((v_plan->'documento'->>'fecha')::date, 'YYYY-MM-DD'));
  insert into puente_revisados (tabla, documento_id, codigo, dato, motivo, revisado_por, revisado_rol)
  values (p_tabla, p_id::text, case p_codigo when 'partes' then 'duplicado' else p_codigo end, v_dato, btrim(p_motivo), auth.uid(), fn_rol_llamante())
  on conflict do nothing;
  v_res := case p_tabla when 'recibos' then fn_puente_recibo(p_id, 'confirmar')
                        else fn_puente_externo(p_id, 'confirmar') end;
  -- (y los otros de esa factura que esperaban por lo mismo)
  if v_dato like 'partes:%' then
    perform fn_puente_recibos_repetidos_mirar((select r.num_recibo from recibos r where r.id = p_id));
  end if;
  return jsonb_strip_nulls(jsonb_build_object('tabla', p_tabla, 'id', p_id, 'confirmado', p_codigo, 'dato', v_dato,
                                              'estado', v_res->>'accion', 'asiento', v_res->>'asiento',
                                              'codigo', v_res->>'codigo', 'motivo', v_res->>'motivo'));
end $$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_puente_confirmar(text, bigint, text, text) from public, anon, authenticated, service_role;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_puente_en_banco_no(bigint, uuid, text, uuid) is 'C-F44: escribe el «no son la misma compra» del dueño para un par gasto–cargo (no repite el vivo). Interna: la llama la puerta del banco.';
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_puentes_factura_partes(bigint) is 'c3: la misma factura anotada entera y ademas por partes (C-F47): los recibos vivos, uno la suma de los demas (cuenta lo que anulaste), y que lado esta ya en el libro. Solo lee.';
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_puente_recibos_repetidos_mirar(text, text) is 'c3: vuelve a planear los recibos que esperan como repetidos (duplicado) cuando el otro se anulo, se borro o cambio de numero, proveedor o foto. Interna.';
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_puente_recibos_suma_mirar() is 'c3: vuelve a planear los recibos que esperan por una suma (en_suma), hasta 200 (C-F47). Interna: la llaman fn_banco_descasar, fn_banco_unir_gasto y la pasada general de fn_banco_casar_interno.';
$mx_l24$;

-- ---------------------------------------------------------------------
-- 3 · EL BANCO (c6): lo de la c6-banco.sql de hoy, en su orden: la regla de
--     la suma vista desde el banco, lo que el dueño dijo que no, si el banco
--     nombra a la tienda del recibo, casar, clasificar (con varios gastos),
--     unir, cambiar por su ticket, «es otra compra», deshacer y el control.
-- ---------------------------------------------------------------------

  v_paso := 'fn_banco_sanar()';
  execute $mx_l24$
create or replace function public.fn_banco_sanar()
returns int
language plpgsql
set search_path = public, pg_temp
as $$
declare
  c      record;
  v_sust uuid;
  v_lin  jsonb;
  v_suma numeric;
  v_n    int := 0;
  v_num  text;
  v_viva jsonb;
  v_sviv numeric;
begin
  for c in
    select bc.*, m.cuenta, m.monto, a.numero as numero_viejo
      from banco_casados bc
      join movimientos_banco m on m.id = bc.movimiento_id and m.casado_id = bc.id
      join asientos a on a.id = bc.asiento_id
     where bc.deshecho_el is null and not bc.posteado and bc.asiento_id is not null
       and exists (select 1 from banco_casado_lineas bl
                    where bl.casado_id = bc.id and bl.vigente
                      and exists (select 1 from asientos r
                                   where r.reversa_a = bl.asiento_id and r.camino in ('reverso', 'reverso_automatico')))
       and not exists (select 1 from conciliaciones cc
                        where cc.cuenta = m.cuenta and cc.estado = 'confirmada' and cc.fecha_corte >= m.fecha)
  loop
    -- El que lo sustituye (vivo), si lo hay.
    select s.id, s.numero into v_sust, v_num
      from asientos s
     where s.sustituye_a = c.asiento_id
       and not exists (select 1 from asientos r where r.reversa_a = s.id and r.camino = 'reverso');
    v_lin := null;
    if v_sust is not null then
      select jsonb_agg(jsonb_build_object('asiento_id', l.asiento_id, 'orden', l.orden) order by l.orden), sum(l.monto)
        into v_lin, v_suma
        from asiento_lineas l
       where l.asiento_id = v_sust and l.cuenta = c.cuenta
         and not exists (select 1 from banco_casado_lineas cl where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente);
      -- (con las líneas del casado que siguen vivas: la comisión que puso el
      -- banco junto al cobro sigue con él)
      select jsonb_agg(jsonb_build_object('asiento_id', bl.asiento_id, 'orden', bl.orden) order by bl.asiento_id, bl.orden),
             sum(l.monto)
        into v_viva, v_sviv
        from banco_casado_lineas bl
        join asiento_lineas l on l.asiento_id = bl.asiento_id and l.orden = bl.orden
       where bl.casado_id = c.id and bl.vigente and bl.asiento_id <> c.asiento_id
         and not exists (select 1 from asientos r where r.reversa_a = bl.asiento_id and r.camino in ('reverso', 'reverso_automatico'));
      if v_viva is not null then
        v_lin := v_lin || v_viva;
        v_suma := v_suma + v_sviv;
      end if;
      if v_suma is distinct from c.monto then
        v_lin := null;
      end if;
    end if;
    perform fn_banco_marca('descasar:' || c.movimiento_id);
    update banco_casados
       set deshecho_motivo = case when v_lin is not null
                                  then format('Su papel se rehízo: %s se reversó y lo sustituye %s (se vuelve a casar con él).',
                                              c.numero_viejo, v_num)
                                  else format('Su papel se reversó (%s) y ya no tiene una línea en %s por %s: vuelve a la bandeja.',
                                              c.numero_viejo, c.cuenta, c.monto) end
     where id = c.id;
    update banco_casado_lineas set vigente = false where casado_id = c.id and vigente;
    perform fn_banco_marca('movimiento:' || c.movimiento_id);
    update movimientos_banco
       set estado = 'pendiente', estado_motivo = null, propuesta = null, casado_id = null, casado_clase = null, casado_ref = null,
           asiento_id = null, casado_regla = null, casado_auto = null, casado_por = null, casado_el = null
     where id = c.movimiento_id;
    perform fn_banco_marca(null);
    if c.clase = 'cobro' and v_lin is null then
      perform set_config('mx_puente.escribe', 'cobros_descasar:' || c.referencia, true);
      update cobros set movimiento_id = null where id = c.referencia::uuid and movimiento_id = c.movimiento_id::text;
      perform set_config('mx_puente.escribe', '', true);
    end if;
    if v_lin is null then
      perform fn_banco_anexos_reversar(c.id, format('Su papel se reversó (%s): la comisión se va con él.', c.numero_viejo));
    end if;
    if v_lin is not null then
      perform fn_banco_casar_lineas(c.movimiento_id, c.clase, c.referencia, v_sust, v_lin,
                                    c.regla || ' · su papel se rehízo (' || v_num || ')', c.automatico, false, c.motivo);
    end if;
    v_n := v_n + 1;
  end loop;
  -- (C-F47) EL CARGO REGISTRADO CON UNOS GASTOS Y CASADO ADEMÁS CON LA LÍNEA DE OTROS QUE YA ESTABAN EN EL LIBRO. Si el asiento de uno de
  -- esos se rehízo por el mismo monto (se corrigió su obra o su categoría), casa con el nuevo; si no (su total cambió, se anuló), se
  -- deshace lo que puso, como «Deshacer», y el cargo vuelve a la Bandeja
  for c in
    select bc.*, m.cuenta, m.monto,
           (select jsonb_agg(jsonb_build_object('asiento_id', q.asiento_id, 'orden', q.orden)) filter (where q.asiento_id is not null)
              from banco_casado_lineas bl
              join asientos a on a.id = bl.asiento_id
              join asiento_lineas l0 on l0.asiento_id = bl.asiento_id and l0.orden = bl.orden
              left join lateral (select l.asiento_id, l.orden
                                   from asientos s join asiento_lineas l on l.asiento_id = s.id and l.cuenta = m.cuenta and l.monto = l0.monto
                                  where (s.id = a.id or a.id <> bc.asiento_id and s.origen_tabla = a.origen_tabla and s.origen_id = a.origen_id)
                                    and s.camino not in ('reverso', 'reverso_automatico')
                                    and not exists (select 1 from asientos r where r.reversa_a = s.id and r.camino in ('reverso', 'reverso_automatico'))
                                    and not exists (select 1 from banco_casado_lineas cl
                                                     where cl.asiento_id = l.asiento_id and cl.orden = l.orden and cl.vigente and cl.casado_id <> bc.id)
                                  order by (s.id = a.id) desc, l.orden limit 1) q on true
             where bl.casado_id = bc.id and bl.vigente) as nuevas,
           (select count(*) from banco_casado_lineas bl where bl.casado_id = bc.id and bl.vigente) as n_lin
      from banco_casados bc
      join movimientos_banco m on m.id = bc.movimiento_id and m.casado_id = bc.id
     where bc.deshecho_el is null and bc.posteado and bc.clase = 'clasificado'
       and exists (select 1 from banco_casado_lineas bl
                    where bl.casado_id = bc.id and bl.vigente and bl.asiento_id <> bc.asiento_id
                      and exists (select 1 from asientos r where r.reversa_a = bl.asiento_id and r.camino in ('reverso', 'reverso_automatico')))
       and not exists (select 1 from conciliaciones cc
                        where cc.cuenta = m.cuenta and cc.estado = 'confirmada' and cc.fecha_corte >= m.fecha)
  loop
    if jsonb_array_length(coalesce(c.nuevas, '[]'::jsonb)) = c.n_lin then
      perform fn_banco_marca('descasar:' || c.movimiento_id);
      update banco_casados set deshecho_motivo = 'Uno de sus recibos se rehízo en el libro: se vuelve a casar con el nuevo.' where id = c.id;
      update banco_casado_lineas set vigente = false where casado_id = c.id and vigente;
      perform fn_banco_marca('movimiento:' || c.movimiento_id);
      update movimientos_banco
         set estado = 'pendiente', estado_motivo = null, propuesta = null, casado_id = null, casado_clase = null, casado_ref = null,
             asiento_id = null, casado_regla = null, casado_auto = null, casado_por = null, casado_el = null
       where id = c.movimiento_id;
      perform fn_banco_marca(null);
      perform fn_banco_casar_lineas(c.movimiento_id, c.clase, c.referencia, c.asiento_id, c.nuevas,
                                    c.regla || ' · uno de sus recibos se rehízo', c.automatico, true, c.motivo);
    else
      perform fn_banco_descasar_interno(c.movimiento_id, 'Uno de los recibos que lo sumaban cambió o se anuló: ya no suman este cargo.');
    end if;
    v_n := v_n + 1;
  end loop;
  return v_n;
end $$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_banco_sanar() from public, anon, authenticated, service_role;
$mx_l24$;

  v_paso := 'fn_banco_suma(uuid[],bigint,boolean)';
  execute $mx_l24$
create or replace function public.fn_banco_suma(p_movimientos uuid[], p_recibo bigint, p_registrados boolean)
returns table (movimiento uuid, registrado uuid, partes jsonb, clase text, entera boolean, lejos boolean, otro boolean, entero bigint)
language plpgsql
stable
set search_path = public, pg_temp
as $$
begin
  -- (C-F47) la regla es de c17, que se pega después: sin ella no hay sumas, como siempre
  if to_regprocedure('public.fn_bandeja_suma(uuid[],bigint,boolean)') is null then
    return;
  end if;
  return query execute 'select * from public.fn_bandeja_suma($1, $2, $3)' using p_movimientos, p_recibo, p_registrados;
end $$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_banco_suma(uuid[], bigint, boolean) from public, anon, authenticated, service_role;
$mx_l24$;

  v_paso := 'fn_banco_dijo_no(uuid,text,text)';
  execute $mx_l24$
create or replace function public.fn_banco_dijo_no(p_mov uuid, p_origen_tabla text, p_origen_id text)
returns boolean
language sql
stable
set search_path = public, pg_temp
as $$
  select p_origen_tabla = 'recibos' and p_origen_id ~ '^-?[0-9]{1,18}$'
         and exists (select 1 from puente_en_banco n
                      where n.recibo_id = (case when p_origen_id ~ '^-?[0-9]{1,18}$' then p_origen_id::bigint end)
                        and n.movimiento_id = p_mov and n.origen = 'no' and n.suelto_el is null)
$$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_banco_dijo_no(uuid, text, text) from public, anon, authenticated, service_role;
$mx_l24$;

  v_paso := 'fn_banco_recibo_nombra(text,text,text)';
  execute $mx_l24$
create or replace function public.fn_banco_recibo_nombra(p_origen_tabla text, p_origen_id text, p_desc_norm text)
returns boolean
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  v boolean;
begin
  -- (solo de un recibo; la regla del nombre es de c17, que se pega despues: sin ella, como siempre)
  if p_origen_tabla is distinct from 'recibos' or to_regprocedure('public.fn_bandeja_recibo_nombra(text,text)') is null then
    return true;
  end if;
  execute 'select public.fn_bandeja_recibo_nombra((select rc.proveedor from recibos rc where rc.id::text = $1), $2)' into v using p_origen_id, p_desc_norm;
  return coalesce(v, false);
end $$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_banco_recibo_nombra(text, text, text) from public, anon, authenticated, service_role;
$mx_l24$;

  v_paso := 'fn_banco_tickets_llegados(text[],uuid,boolean)';
  execute $mx_l24$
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
      select m.id, m.cuenta, m.fecha, m.monto, m.fecha_transaccion, m.cheque, m.desc_norm, m.propuesta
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
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_banco_tickets_llegados(text[], uuid, boolean) from public, anon, authenticated, service_role;
$mx_l24$;

  v_paso := 'fn_banco_casar_interno(text,date,uuid,boolean)';
  -- (por tramos: de sus 1228 líneas, 1198 son las que ya están en la base; aquí van las otras)
  if (select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) from pg_proc p where p.oid = to_regprocedure('public.fn_banco_casar_interno(text,date,uuid,boolean)')) is distinct from 'dfcb6e92a8a40d03c6f1ead041cb2829' then
    v_l := string_to_array(replace((select p.prosrc from pg_proc p where p.oid = to_regprocedure('public.fn_banco_casar_interno(text,date,uuid,boolean)')), chr(13), ''), chr(10));
    execute $mx_l24$
create or replace function public.fn_banco_casar_interno(p_cuenta text, p_desde date, p_mov uuid, p_proponer boolean default true)
returns jsonb
language plpgsql
set search_path = public, pg_temp
set jit = off
as $$
$mx_l24$ || array_to_string(v_l[2:75], chr(10)) || $mx_l24$
    -- (C-F47) los que esperaban por una suma que ya no es (se corrigió o se anuló otro gasto): entran, y casan en esta misma pasada
    perform fn_puente_recibos_suma_mirar();
$mx_l24$ || array_to_string(v_l[76:224], chr(10)) || $mx_l24$
                         -- (C-F49: ni lo que Edgar dijo que son dos compras)
                         and not fn_banco_dijo_no(p.id, l.origen_tabla, l.origen_id)
$mx_l24$ || array_to_string(v_l[225:259], chr(10)) || $mx_l24$
             -- (C-F50) UN RECIBO CASA SOLO SI EL BANCO NOMBRA A SU PROVEEDOR (o empieza igual), o si coincide su numero de cheque: del mismo
             -- monto, la misma tarjeta y los mismos dias hay dos compras en dos tiendas. Y el cargo de otra tienda no le quita el sitio al
             -- que si lo nombra (nl cuenta solo los que lo nombran). Si no, se propone y se pregunta
             cv1 as materialized (select c.*, c.num or fn_banco_recibo_nombra(c.origen_tabla, c.origen_id,
                                                         (select mb.desc_norm from movimientos_banco mb where mb.id = c.mov)) as nom from cv c),
             cc as (select c.*, count(*) over (partition by c.mov) as nm, count(*) filter (where c.num) over (partition by c.mov) as nmn,
                           count(*) filter (where c.nom) over (partition by c.asiento_id, c.orden) as nl,
                           count(*) filter (where c.num) over (partition by c.asiento_id, c.orden) as nln
                      from cv1 c)
        select cc.mov, cc.fecha, cc.asiento_id, cc.orden, cc.origen_tabla, cc.origen_id, cc.tr
          from cc
         where cc.al and cc.v = 'fuerte' and cc.nom
$mx_l24$ || array_to_string(v_l[267:385], chr(10)) || $mx_l24$
                         is not null
                     and not fn_banco_dijo_no(p.id, l.origen_tabla, l.origen_id))
$mx_l24$ || array_to_string(v_l[387:418], chr(10)) || $mx_l24$
                       and not exists (select 1 from unnest(string_to_array(g.refs, ',')) as q(id) where fn_banco_dijo_no(p.id, 'recibos', q.id))
                       -- (C-F50: y el banco nombra al proveedor de alguna de sus partes; es la misma foto)
                       and exists (select 1 from unnest(string_to_array(g.refs, ',')) as q(id) where fn_banco_recibo_nombra('recibos', q.id, p.dn))
$mx_l24$ || array_to_string(v_l[419:801], chr(10)) || $mx_l24$
                                             and q.movimiento_id is not null and q.movimiento_id <> p.id))
                     and not fn_banco_dijo_no(p.id, l.origen_tabla, l.origen_id)),
$mx_l24$ || array_to_string(v_l[803:861], chr(10)) || $mx_l24$
                          where (abs(l.monto - p.monto) <= 0.12 * greatest(abs(l.monto), abs(p.monto))
                                 or l.pal && p.pal)
                            and not fn_banco_dijo_no(p.id, 'recibos', l.origen_id)) o
$mx_l24$ || array_to_string(v_l[864:1156], chr(10)) || $mx_l24$
                                                              -- (C-F48) los que esta pregunta enseña: si cambian, la tarjeta se lee otra vez
                                                              'vistos', (select jsonb_agg((t->>'asiento_id') || ':' || (t->>'orden') order by t->>'asiento_id', t->>'orden') from jsonb_array_elements(v_llego->(m.id::text)) t),
$mx_l24$ || array_to_string(v_l[1157:1210], chr(10)) || $mx_l24$
end $$;$mx_l24$;
  end if;
  execute $mx_l24$
revoke execute on function public.fn_banco_casar_interno(text, date, uuid, boolean) from public, anon, authenticated, service_role;
$mx_l24$;

  v_paso := 'fn_banco_cambiar_por_ticket(uuid,jsonb,text)';
  execute $mx_l24$
create or replace function public.fn_banco_cambiar_por_ticket(p_mov uuid, p_con jsonb, p_motivo text default null)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  m       movimientos_banco;
  v_conc  conciliaciones;
  v_ases  uuid;
  v_lin   jsonb;
  v_rec   text;
  v_mal   text;
  v_res   jsonb;
  v_r     bigint;
  v_uno   jsonb;
  v_todas jsonb := '[]'::jsonb;
begin
  perform pg_advisory_xact_lock(820261001, hashtext('casar'));
  select * into m from movimientos_banco where id = p_mov for update;
  if not found or m.estado <> 'casado' or m.casado_clase is distinct from 'clasificado' then
    raise exception using errcode = 'MX008', message = 'Solo un cargo ya clasificado cambia su clasificación por su ticket.';
  end if;
  -- (Ronda 4: dentro de una conciliación confirmada ya no se pide reabrirla
  -- de entrada: se mira al final, ver abajo.)
  if p_con ? 'lineas' then
    v_lin := p_con->'lineas';
    if jsonb_typeof(v_lin) is distinct from 'array' or jsonb_array_length(v_lin) = 0 then
      raise exception using errcode = '22023', message = 'lineas es una lista de {asiento_id, orden}.';
    end if;
    -- (C-F47) LOS RECIBOS QUE LO SUMAN, POR SU NÚMERO ({"recibo": N} en vez de la línea): los que esperan porque este registro existe
    -- (en_suma) entran ahora por su puente, en cuanto el registro se reversa. Todo o nada: el que no pueda entrar lo dice
    if v_lin->0 ? 'recibo' then
      if exists (select 1 from jsonb_array_elements(v_lin) y where coalesce(y->>'recibo', '') !~ '^-?[0-9]{1,18}$') then
        raise exception using errcode = '22023', message = 'lineas es una lista de {asiento_id, orden}, o de {recibo}.';
      end if;
      if not exists (select 1 from fn_banco_suma(array[m.id], null, true) z
                      where (select array_agg((y->>'recibo')::bigint order by (y->>'recibo')::bigint) from jsonb_array_elements(z.partes) y)
                            = (select array_agg((y->>'recibo')::bigint order by (y->>'recibo')::bigint) from jsonb_array_elements(v_lin) y)) then
        raise exception using errcode = 'MX008',
          message = 'Esos gastos de Operaciones ya no suman este cargo (cambió alguno, o ya está con otro cargo). Míralo otra vez.';
      end if;
      v_res := fn_banco_descasar_interno(m.id, coalesce(fn_banco_limpio(p_motivo) || ' · ', '')
                 || 'Llegaron los recibos que suman el cargo: la clasificación se reversa y el cargo casa con ellos.');
      -- (el dueño ya dijo de qué cargo son: otro cargo del mismo monto, también registrado a mano, no los para aquí —se paraban uno al
      -- otro, y los dos «Sí» se negaban—. La pregunta de ese otro se queda sin gastos, porque ya tienen el suyo)
      perform set_config('mx_puente.suma_ya', 'si', true);
      for v_r in select (y->>'recibo')::bigint from jsonb_array_elements(v_lin) y order by 1 loop
        perform 1 from recibos where id = v_r for update;
        if (select r.contabilizado_en from recibos r where r.id = v_r) is null then
          perform fn_puente_recibo(v_r, 'banco');
        end if;
        v_uno := fn_banco_lineas_de((select r.contabilizado_en from recibos r where r.id = v_r), m.cuenta);
        if v_uno is null then
          raise exception using errcode = 'MX008',
            message = format('El gasto %s todavía no puede entrar al libro. %s', v_r,
                             coalesce((select d.motivo from puente_documentos d where d.tabla = 'recibos' and d.documento_id = v_r::text), ''));
        end if;
        v_todas := v_todas || v_uno;
      end loop;
      perform set_config('mx_puente.suma_ya', '', true);
      v_lin := v_todas;
    end if;
    v_ases := (v_lin->0->>'asiento_id')::uuid;
  elsif p_con ? 'asiento' then
    v_ases := (p_con->>'asiento')::uuid;
    v_lin := fn_banco_lineas_de(v_ases, m.cuenta);
  else
    select r.contabilizado_en into v_ases from recibos r
     where r.id = (case when p_con->>'recibo' ~ '^-?[0-9]{1,18}$' then (p_con->>'recibo')::bigint end);
    v_lin := fn_banco_lineas_de(v_ases, m.cuenta);
  end if;
  select string_agg(format('%s/%s', x.asiento_id, x.orden), ', ') into v_mal
    from jsonb_to_recordset(coalesce(v_lin, '[]'::jsonb)) as x(asiento_id uuid, orden int)
    left join asientos a on a.id = x.asiento_id
   where a.origen_tabla is distinct from 'recibos';
  if v_lin is null or v_mal is not null then
    raise exception using errcode = 'MX008',
      message = 'Una clasificación solo la sustituye su ticket (un recibo de la app ya en el libro, con su línea libre en esta cuenta).';
  end if;
  -- (Ronda 4: el ticket repartido entre obras trae las líneas de varios
  -- recibos —la misma foto—: el casado los nombra todos, como R1: 110,111)
  select string_agg(x.oid, ',' order by x.n, x.oid) into v_rec
    from (select distinct a.origen_id as oid, case when a.origen_id ~ '^-?[0-9]{1,18}$' then a.origen_id::bigint end as n
            from jsonb_to_recordset(v_lin) as y(asiento_id uuid, orden int)
            join asientos a on a.id = y.asiento_id) x;
  if v_res is null then
    v_res := fn_banco_descasar_interno(m.id,
               coalesce(fn_banco_limpio(p_motivo) || ' · ', '')
               || format('Llegó su ticket (%s %s): la clasificación se reversa y el cargo casa con el ticket.',
                         case when v_rec like '%,%' then 'repartido entre obras, los recibos' else 'recibo' end, v_rec));
  end if;
  perform fn_banco_casar_lineas(m.id, 'recibo', v_rec, v_ases, v_lin,
                                'R1 llegó su ticket: sustituye la clasificación (Edgar lo confirmó)', false, false, p_motivo);
  -- (Ronda 4) DENTRO DE UNA CONCILIACIÓN CONFIRMADA: hecho el cambio, cada
  -- confirmada de la cuenta que lo tiene (su corte, el día del cargo o
  -- después) tiene que seguir diciendo lo mismo: sus partidas y su saldo en
  -- libros, como la revisión (fn_banco_verificar). Con el mes del corte
  -- cerrado (el ticket que llega en noviembre del cargo del 30-oct), la
  -- clasificación se reversa el 1-nov y el ticket entra el 1-nov: al corte
  -- el cargo casaba con la clasificación (fn_conciliacion_items, el casado
  -- que valía al corte) y octubre no cambia. Antes se pedía reabrirla
  -- siempre, y rehecha salía la clasificación como «cargo en circulación».
  -- Si la cambiaría, no se hace nada (la excepción lo deshace todo) y se
  -- pide reabrirla, como antes.
  for v_conc in select * from conciliaciones cc
                 where cc.cuenta = m.cuenta and cc.estado = 'confirmada' and cc.tipo = 'normal' and cc.fecha_corte >= m.fecha
                 order by cc.fecha_corte loop
    if fn_banco_saldo_libros(v_conc.cuenta, v_conc.fecha_corte) <> v_conc.saldo_libros
       or exists (with hoy as (select i.lado, i.asiento_id, i.orden, i.movimiento_id, i.apertura_partida_id, i.monto
                                 from fn_conciliacion_items(v_conc.cuenta, v_conc.fecha_corte, false) i),
                       antes as (select p.lado, p.asiento_id, p.orden, p.movimiento_id, p.apertura_partida_id, p.monto
                                   from conciliacion_partidas p where p.conciliacion_id = v_conc.id)
                  (select * from hoy except all select * from antes)
                  union all
                  (select * from antes except all select * from hoy)) then
      raise exception using errcode = 'MX008',
        message = format('La conciliación de %s al %s está confirmada con este cargo y el cambio la cambiaría: reábrela antes '
                         '(fn_conciliacion_reabrir, con su motivo), cambia la clasificación por el ticket y vuelve a conciliar.',
                         v_conc.cuenta, v_conc.fecha_corte);
    end if;
  end loop;
  return fn_banco_resumen(p_mov) || jsonb_strip_nulls(jsonb_build_object('reverso', v_res->>'reverso',
                                                                         'deshecho', 'clasificado'));
end $$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_banco_cambiar_por_ticket(uuid, jsonb, text) from public, anon, authenticated, service_role;
$mx_l24$;

  v_paso := 'fn_banco_unir_gasto(uuid,jsonb,text)';
  execute $mx_l24$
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
    -- (24-dic, revisión) NI SI EL CARGO YA QUEDÓ REGISTRADO CON ESE GASTO (en otra ventana, un momento antes): anotar el «no» dejaba
    -- escritas las dos respuestas, y «son otras compras» encima de un asiento que dice que es la misma
    if m.estado = 'casado'
       and (exists (select 1 from asientos x
                     where x.id = m.asiento_id
                       and ((x.procedencia->'recibos_sin_foto') @> jsonb_build_array(jsonb_build_object('recibo', v_rid))
                            or exists (select 1 from jsonb_array_elements_text(case when jsonb_typeof(x.procedencia->'recibos_ya_en_libro') = 'array'
                                                                                    then x.procedencia->'recibos_ya_en_libro' else '[]'::jsonb end) t where t = v_rid::text)))
            or exists (select 1 from banco_casados bc join banco_casado_lineas bl on bl.casado_id = bc.id and bl.vigente join asientos x on x.id = bl.asiento_id
                        where bc.movimiento_id = m.id and bc.deshecho_el is null and x.origen_tabla = 'recibos' and x.origen_id = v_rid::text)) then
      raise exception using errcode = 'MX008',
        message = 'Eso ya se contestó: ese cargo quedó registrado con ese gasto. Si no es su compra, deshaz ese registro y contéstalo otra vez.';
    end if;
    -- (C-F47) DE UNA SUMA («suma»: true), los «no» de todos sus gastos son UNA respuesta, con la misma hora: el que ya tenía su «no» suelto
    -- de antes («no es su recibo») se escribe otra vez con ellos. Uno suelto no dice nada de la suma (fn_bandeja_suma)
    if p_con->'suma' = 'true'::jsonb then
      for v_fila in select u.id from puente_en_banco u
                     where u.recibo_id = v_rid and u.movimiento_id = m.id and u.origen = 'no' and u.suelto_el is null
                       and (u.creado_el < now() or u.motivo is distinct from left(btrim(v_motivo), 500)) for update loop
        perform fn_puente_en_banco_soltar(v_fila, 'dueno', v_quien);
      end loop;
    end if;
    v_no := fn_puente_en_banco_no(v_rid, m.id, v_motivo, v_quien);
    -- (C-F47) si esperaba por eso (en_suma), c3 lo mira otra vez AQUÍ MISMO: con su foto y completo, entra como la otra compra que es
    perform fn_puente_recibos_suma_mirar();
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
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_banco_unir_gasto(uuid, jsonb, text) from public, anon, authenticated, service_role;
$mx_l24$;

  v_paso := 'fn_banco_casar_con(uuid,jsonb,text)';
  -- (por tramos: de sus 521 líneas, 513 son las que ya están en la base; aquí van las otras)
  if (select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) from pg_proc p where p.oid = to_regprocedure('public.fn_banco_casar_con(uuid,jsonb,text)')) is distinct from '15bd3111493725b44b035d575ea0dc0c' then
    v_l := string_to_array(replace((select p.prosrc from pg_proc p where p.oid = to_regprocedure('public.fn_banco_casar_con(uuid,jsonb,text)')), chr(13), ''), chr(10));
    execute $mx_l24$
create or replace function public.fn_banco_casar_con(p_movimiento uuid, p_con jsonb, p_motivo text default null)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
$mx_l24$ || array_to_string(v_l[2:29], chr(10)) || $mx_l24$
                   'cuota', 'diferencia', 'casado', 'une', 'separa', 'no', 'quita_no', 'suma');
  if v_sobra is not null
     or (select count(*) from jsonb_object_keys(p_con) k
          where k not in ('movimientos', 'comision', 'corrige', 'diferencia', 'une', 'separa', 'no', 'quita_no', 'suma')) <> 1
$mx_l24$ || array_to_string(v_l[34:36], chr(10)) || $mx_l24$
     -- (C-F47, revisión) «suma»: ese «no» es de varios gastos a la vez (la respuesta a su suma), no el de uno solo
     or (p_con ? 'suma' and not p_con ? 'no')
$mx_l24$ || array_to_string(v_l[37:518], chr(10)) || $mx_l24$
end $$;$mx_l24$;
  end if;
  execute $mx_l24$
revoke execute on function public.fn_banco_casar_con(uuid, jsonb, text) from public, anon, authenticated, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_banco_casar_con(uuid, jsonb, text) to authenticated;
$mx_l24$;

  v_paso := 'fn_banco_clasificar(uuid,jsonb,text)';
  execute $mx_l24$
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
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_banco_clasificar(uuid, jsonb, text) from public, anon, authenticated, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_banco_clasificar(uuid, jsonb, text) to authenticated;
$mx_l24$;

  v_paso := 'fn_banco_duplicado(uuid,boolean,text)';
  execute $mx_l24$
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
  v_r  bigint;
  v_n  int;
  v_cada boolean;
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
    -- (C-F48) SOLO LOS QUE SE ENSEÑARON: los de su propuesta guardada, que es lo que la tarjeta pintó. El que llegó después, por el
    -- mismo monto, no se ha enseñado: sigue siendo una pregunta
    if m.propuesta->>'motivo' = 'llego_su_ticket' and jsonb_typeof(m.propuesta->'tickets') = 'array' then
      select jsonb_agg(t.v) into v_t
        from jsonb_array_elements(v_t) t(v)
       where exists (select 1 from jsonb_array_elements(m.propuesta->'tickets') q
                      where q->>'asiento_id' = t.v->>'asiento_id' and q->>'orden' = t.v->>'orden');
      if v_t is null then
        raise exception using errcode = 'MX008',
          message = 'Los recibos que te enseñé ya no son los que esperan: mira la tarjeta otra vez.';
      end if;
    end if;
    -- (24-dic, revisión) Y DE ELLOS, LOS QUE LA PREGUNTA NOMBRA: si uno es del mismo monto (o el repartido entre obras lo suma), «no es su
    -- recibo» habla de ese, y los de OTRO total que venían en la lista siguen siendo una pregunta. Antes el «no» caía también en ellos,
    -- y con él se apagaba la de la suma de esos mismos gastos: el dinero quedaba dos veces sin avisar
    select coalesce(jsonb_agg(t.v) filter (where s.justo), v_t), not coalesce(bool_or(s.justo), false) into v_t, v_cada
      from jsonb_array_elements(v_t) t(v)
      cross join lateral (select exists (select 1 from fn_banco_tickets_llegados(null, m.id) k
                                          where k.asiento_id = (t.v->>'asiento_id')::uuid and k.orden = (t.v->>'orden')::int
                                            and (k.linea_monto = k.monto or k.repartido is not null)) as justo) s;
    -- (C-F49) y queda dicho del PAR (este cargo y ese recibo), no solo de su asiento: si el registro se deshace, no casa solo con él
    -- (varios de otro total son varias respuestas, una por recibo: su motivo lleva cuál, y no cuentan como el «no» de una suma)
    for v_r, v_n in select a.origen_id::bigint, count(*) over () from jsonb_array_elements(v_t) t join asientos a on a.id = (t->>'asiento_id')::uuid
                     where a.origen_tabla = 'recibos' and a.origen_id ~ '^-?[0-9]{1,18}$' group by 1 order by 1 loop
      perform fn_puente_en_banco_no(v_r, m.id, fn_banco_limpio(p_motivo) || case when v_cada and v_n > 1 then format(' (el recibo %s)', v_r) else '' end, auth.uid());
    end loop;
    perform fn_banco_marca('movimiento:' || m.id);
    update movimientos_banco
       set propuesta = jsonb_build_object(
                         'descartados', coalesce(m.propuesta->'descartados', '[]'::jsonb)
                                        || (select jsonb_agg((t->>'asiento_id') || ':' || (t->>'orden')) from jsonb_array_elements(v_t) t),
                         'descartado_motivo', fn_banco_limpio(p_motivo))
     where id = m.id;
    perform fn_banco_marca(null);
    -- (C-F48) y se mira otra vez: si queda otro que no se había enseñado, la pregunta sale con él
    perform fn_banco_casar_interno(null, null, m.id, true);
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
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_banco_duplicado(uuid, boolean, text) from public, anon, authenticated, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_banco_duplicado(uuid, boolean, text) to authenticated;
$mx_l24$;

  v_paso := 'fn_banco_descasar(uuid,text)';
  execute $mx_l24$
create or replace function public.fn_banco_descasar(p_movimiento uuid, p_motivo text)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  m        movimientos_banco;
  v_conc   conciliaciones;
  v_res    jsonb;
  v_quit   text;
  v_motivo text := fn_banco_limpio(p_motivo);
begin
  perform fn_banco_exigir_dueno();
  if coalesce(length(v_motivo), 0) < 3 then
    raise exception using errcode = '22023', message = 'Des-casar dice por qué (motivo): queda escrito.';
  end if;
  perform pg_advisory_xact_lock(820261001, hashtext('casar'));
  select * into m from movimientos_banco where id = p_movimiento for update;
  if not found then
    raise exception using errcode = '22023', message = 'No existe ese movimiento del banco.';
  end if;
  if m.estado = 'pendiente' then
    raise exception using errcode = 'MX008', message = 'Ese movimiento está pendiente: no hay nada que des-casar.';
  end if;
  -- (Ronda 4: el de un archivo retirado —entró a la cuenta equivocada— no
  -- vuelve: se sube su archivo a la cuenta buena.)
  if exists (select 1 from archivos_banco a where a.id = m.archivo_id and a.retirado_el is not null) then
    raise exception using errcode = 'MX008',
      message = format('Ese movimiento es de un archivo retirado de %s (entró a la cuenta equivocada): no vuelve. Sube su archivo a la '
                       'cuenta buena.', m.cuenta);
  end if;
  -- Uno de antes del corte casado con una partida de la apertura (el
  -- statement cortó antes del 30-sep: fn_banco_apertura_previas) se suelta
  -- de ella y vuelve a ignorado, con su motivo de siempre. Dentro de una
  -- conciliación confirmada no (la partida ya no estaba en tránsito en
  -- ella): se reabre antes, de la última hacia atrás.
  if m.fecha < fn_puente_corte() and m.estado = 'casado' and m.casado_clase = 'apertura' then
    select * into v_conc from conciliaciones cc
     where cc.cuenta = m.cuenta and cc.estado = 'confirmada' and cc.tipo = 'normal'
     order by cc.fecha_corte desc limit 1;
    if found then
      raise exception using errcode = 'MX008',
        message = format('Esa partida de la apertura ya contó como llegada en las conciliaciones confirmadas de %s: reábrelas antes, de '
                         'la última (la del %s) hacia atrás (fn_conciliacion_reabrir, con su motivo), des-cásalo y vuelve a '
                         'conciliarlas.', v_conc.cuenta, v_conc.fecha_corte);
    end if;
    v_res := fn_banco_descasar_interno(m.id, v_motivo);
    perform fn_banco_marca('movimiento:' || m.id);
    update movimientos_banco
       set estado = 'ignorado', propuesta = null,
           estado_motivo = format('Del %s, antes del corte (%s): está en QuickBooks y en el saldo de apertura. Si seguía en tránsito al '
                                  '30-sep, lo dice la conciliación de apertura.', m.fecha, fn_puente_corte())
     where id = m.id;
    perform fn_banco_marca(null);
    return fn_banco_resumen(p_movimiento) || jsonb_build_object('deshecho', 'apertura', 'motivo_deshecho', v_motivo);
  end if;
  if m.fecha < fn_puente_corte() then
    raise exception using errcode = 'MX002', message = 'Ese movimiento es de antes del corte: está en QuickBooks y se queda ignorado.';
  end if;
  select * into v_conc from conciliaciones cc
   where cc.cuenta = m.cuenta and cc.estado = 'confirmada' and cc.fecha_corte >= m.fecha
   order by cc.fecha_corte limit 1;
  if found then
    raise exception using errcode = 'MX008',
      message = format('La conciliación de %s al %s está confirmada con este movimiento: reábrela antes (fn_conciliacion_reabrir, '
                       'con su motivo), des-cásalo y vuelve a conciliar.', v_conc.cuenta, v_conc.fecha_corte);
  end if;
  -- (Ronda 4) Lo que el banco borró o Plaid quitó (fn_banco_quitada) no
  -- fue: ignorado no vuelve a pendiente (nada lo casaría con razón), y
  -- casado, al des-casarlo queda ignorado con ese motivo. Si de verdad fue,
  -- el banco lo trae otra vez con su nuevo id y entra como nuevo.
  v_quit := fn_banco_quitada(m.id);
  if m.estado = 'ignorado' and v_quit is not null then
    raise exception using errcode = 'MX008',
      message = format('Ese movimiento no fue: %s. No vuelve a pendiente; si de verdad fue, el banco lo traerá otra vez (con su nuevo '
                       'id) y entrará como nuevo.', v_quit);
  end if;
  if m.estado = 'ignorado' then
    perform fn_banco_marca('movimiento:' || m.id);
    update movimientos_banco
       set estado = 'pendiente', estado_motivo = null, propuesta = null,
           duplicado = case when duplicado = 'es_el_mismo' then null else duplicado end
     where id = m.id;
    perform fn_banco_marca(null);
    perform fn_banco_casar_interno(null, null, m.id, true);
    return fn_banco_resumen(p_movimiento) || jsonb_build_object('deshecho', 'ignorado', 'motivo_deshecho', v_motivo);
  end if;
  v_res := fn_banco_descasar_interno(m.id, v_motivo);
  -- (C-F47) los gastos que esperaban por la suma de ESTE registro ya no tienen por qué esperar
  perform fn_puente_recibos_suma_mirar();
  if v_quit is not null then
    perform fn_banco_marca('movimiento:' || m.id);
    update movimientos_banco
       set estado = 'ignorado', propuesta = null,
           estado_motivo = format('No fue: %s. Des-casado (%s): no entra.', v_quit, v_motivo)
     where id = m.id and estado = 'pendiente';
    perform fn_banco_marca(null);
    return fn_banco_resumen(p_movimiento)
           || jsonb_strip_nulls(jsonb_build_object('deshecho', v_res->>'deshecho', 'motivo_deshecho', v_motivo,
                                                   'reverso', v_res->>'reverso', 'quitado', v_quit));
  end if;
  perform fn_banco_casar_interno(null, null, m.id, true);
  return fn_banco_resumen(p_movimiento)
         || jsonb_strip_nulls(jsonb_build_object('deshecho', v_res->>'deshecho', 'motivo_deshecho', v_motivo,
                                                 'reverso', v_res->>'reverso'));
end $$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_banco_descasar(uuid, text) from public, anon, authenticated, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_banco_descasar(uuid, text) to authenticated;
$mx_l24$;

  v_paso := 'fn_banco_control(text,text[])';
  -- (por tramos: de sus 1763 líneas, 1732 son las que ya están en la base; aquí van las otras)
  if (select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) from pg_proc p where p.oid = to_regprocedure('public.fn_banco_control(text,text[])')) is distinct from '904ad2e6b72a2d79c90c987b71af0c6b' then
    v_l := string_to_array(replace((select p.prosrc from pg_proc p where p.oid = to_regprocedure('public.fn_banco_control(text,text[])')), chr(13), ''), chr(10));
    execute $mx_l24$
create or replace function public.fn_banco_control(p_periodo text, p_vistas text[] default null)
returns table (orden int, vista text, filas bigint, esperadas bigint, ok boolean, detalle text)
language plpgsql
set search_path = public, pg_temp
set jit = off
as $$
$mx_l24$ || array_to_string(v_l[2:520], chr(10)) || $mx_l24$
    -- Salvo lo que el dueño ya dijo que es otra compra: en la propuesta del
    -- cargo (descartados) o, desde C-F49, en su «no» vivo (puente_en_banco),
    -- que vale en el mismo toque y aunque el registro se haga otra vez. Del
    -- ticket repartido, si lo dijo de TODAS sus partes: el «no» de una sola
    -- no contesta su suma. (fn_banco_dijo_no es interna, y este control
    -- corre como quien lo pide: se mira la tabla.)
$mx_l24$ || array_to_string(v_l[521:560], chr(10)) || $mx_l24$
         -- (los «no» vivos del dueño, una vez)
         no as materialized (
           select u.movimiento_id as mov, u.recibo_id as recibo from puente_en_banco u where u.origen = 'no' and u.suelto_el is null),
$mx_l24$ || array_to_string(v_l[561:580], chr(10)) || $mx_l24$
                                 and coalesce(m.propuesta->'descartados', '[]'::jsonb) ? (x.asiento_id::text || ':' || x.orden))
              and exists (select 1 from lg x
                           where x.cuenta = g.cuenta and x.ruta = g.ruta
                             and not exists (select 1 from no n where n.mov = m.id and n.recibo = x.rid)))
$mx_l24$ || array_to_string(v_l[582:589], chr(10)) || $mx_l24$
               and not (coalesce(m.propuesta->'descartados', '[]'::jsonb) ? (l.asiento_id::text || ':' || l.orden))
               and not exists (select 1 from no n where n.mov = m.id and n.recibo::text = l.origen_id))
            union all
            (select format('el cargo %s (%s %s %s «%s») se clasificó y hay un ticket de ese comercio con OTRO total (el recibo %s, '
                           '%s del %s, por %s): %s', m.id, m.cuenta,
                           m.fecha, m.monto, coalesce(m.descripcion, ''), l.origen_id, l.numero, l.fdoc, l.monto,
                           -- (C-F47, revisión: el que es la foto de uno de los gastos con que se registró el cargo)
                           case when exists (select 1 from movimientos_banco mb join asientos a on a.id = mb.asiento_id
                                              cross join lateral jsonb_array_elements(case when jsonb_typeof(a.procedencia->'recibos_sin_foto') = 'array'
                                                                                           then a.procedencia->'recibos_sin_foto' else '[]'::jsonb end) s
                                              where mb.id = m.id and s->>'monto' = (-l.monto)::text)
                                then 'parece la foto de uno de los gastos con que se registró, y ese gasto está dos veces. Anula el recibo nuevo y ponle '
                                     'esa foto al gasto en Operaciones, o di que es otra compra (fn_banco_duplicado, false, con su motivo)'
                                else '¿leído sin el tax? El gasto está dos veces. Corrige su total en la app (✎) y cámbialo '
                                     'por la clasificación, o di que es otra compra (fn_banco_duplicado, false, con su motivo)' end)
$mx_l24$ || array_to_string(v_l[596:601], chr(10)) || $mx_l24$
                and not exists (select 1 from no n where n.mov = m.id and n.recibo::text = l.origen_id)
$mx_l24$ || array_to_string(v_l[602:1740], chr(10)) || $mx_l24$
end $$;$mx_l24$;
  end if;
  execute $mx_l24$
revoke execute on function public.fn_banco_control(text, text[]) from public, anon, authenticated, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_banco_control(text, text[]) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_banco_casar_con(uuid, jsonb, text)    is 'c6: Edgar elige con qué casa un movimiento (líneas, asiento, recibo, cobro, partida de la apertura o el otro lado de una transferencia); sobre un cargo clasificado cuyo ticket llegó, cambia la clasificación por el ticket.';
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_banco_clasificar(uuid, jsonb, text)   is 'c6: lo que no casó con nada, con sus líneas (Edgar dice de qué es). Primero casar: lo que ya está en el libro no se clasifica. (C-F28) Antes pregunta a la Bandeja nueva, si está (fn_bandeja_freno_c8): lo de un prestamista no entra por aquí como un gasto, algo personal o un pago por trabajo (MX008), salvo que llame la propia Bandeja (fn_bandeja_hacer).';
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_banco_duplicado(uuid, boolean, text)  is 'c6: dice si un «posible duplicado» es el mismo movimiento que ya entró (se ignora) o no; y si el ticket que llegó después de clasificar un cargo es el suyo.';
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_banco_descasar(uuid, text)            is 'c6: deshace un casado con su motivo (reversa su asiento si lo puso él) y el movimiento vuelve a la bandeja.';
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_banco_control(text, text[])           is 'c6: lo que conta.js lee antes de pintar el banco: filas de cada vista contra las que dicen las tablas, los cuadres y las protecciones. ok = false no se pinta. p_vistas: las vistas de la pantalla (nulo, todas), o un cuadre suelto por su nombre.';
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_banco_suma(uuid[], bigint, boolean)  is 'c6: la regla de la suma (C-F47), que es de c17: la llama si está pegada; sin ella, nada. Interna.';
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_banco_dijo_no(uuid, text, text)      is 'c6: si el dueño dijo que ese recibo y ese movimiento son dos compras (C-F49). Interna.';
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_banco_recibo_nombra(text, text, text) is 'c6: si el banco nombra al proveedor de ese recibo (C-F50); sin c17, que tiene la regla, como siempre. Interna.';
$mx_l24$;

-- ---------------------------------------------------------------------
-- 4 · LA BANDEJA (c17): lo de la c17-bandeja.sql de hoy, en su orden: la
--     regla de la suma, sus textos, la tarjeta, la pregunta del cargo ya
--     registrado, lo que se contesta, leer y el control.
-- ---------------------------------------------------------------------

  v_paso := 'fn_bandeja_precondiciones()';
  execute $mx_l24$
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
    if fn_puente_version() < 2026122401 or fn_banco_version() < 2026122401 then
      return format('c17 pide los puentes y el banco del 24-dic-2026 (c3-puentes.sql y c6-banco.sql con la marca 2026122401 o mayor; '
                    'aquí están la %s y la %s): pégalos antes, en ese orden.', fn_puente_version(), fn_banco_version());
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
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_precondiciones() from public, anon, authenticated, service_role;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_precondiciones() is 'c17: lo que falta para pegar c17-bandeja.sql (nulo = nada).';
$mx_l24$;

  v_paso := 'fn_bandeja_falta_llano(text,text)';
  execute $mx_l24$
create or replace function public.fn_bandeja_falta_llano(p_codigo text, p_motivo text default null) returns text
language sql immutable
set search_path = public, pg_temp
as $$
  select case
    when x.c = 'sin_foto' then 'no le falta nada: lo anotaste sin foto.'
    when x.c = 'sin_obra' then 'le falta la obra. Se le pone en Operaciones, en ese recibo, con 📌.'
    when x.c = 'obra' then 'su obra ya no existe. Se le pone otra en Operaciones, con 📌.'
    when x.c = 'categoria' and x.m like 'Sin categoría%' then 'no dice qué se compró. Se arregla en Operaciones, con ✎.'
    when x.c in ('categoria_borrador', 'cuenta') or (x.c = 'categoria' and x.m <> '')
      then 'su tipo de compra todavía no tiene cuenta en el libro. Eso no tiene pantalla: avisa a quien lleva el sistema.'
    when x.c = 'categoria' then 'no está claro qué se compró (su categoría). Míralo en Operaciones, con ✎.'
    when x.c in ('sin_total', 'total_cero') then 'le falta el total. Se arregla en Operaciones, con ✎.'
    when x.c = 'metodo_pago' and x.m like '%la lectura trajo%'
      then 'no dice con qué se pagó, y trae los últimos 4 de una tarjeta que no está dada de alta. Eso no tiene pantalla todavía: avisa '
           'a quien lleva el sistema.'
    when x.c = 'metodo_pago' and (x.m = '' or x.m like 'Sin forma de pago%')
      then 'no dice con qué se pagó. Eso no tiene pantalla todavía: avisa a quien lleva el sistema.'
    when x.c in ('metodo_pago', 'metodo_pago_borrador')
      then 'su forma de pago todavía no está reconocida. Eso no tiene pantalla todavía: avisa a quien lleva el sistema.'
    when x.c = 'tarjeta' and x.m like 'Pagado con tarjeta, pero%'
      then 'le faltan los últimos 4 de la tarjeta. Eso no tiene pantalla todavía: avisa a quien lleva el sistema.'
    when x.c = 'tarjeta' and x.m like '%no son 4 dígitos%'
      then 'los últimos 4 de la tarjeta se leyeron mal. Eso no tiene pantalla todavía: avisa a quien lleva el sistema.'
    when x.c = 'tarjeta' and x.m like '%está inactiva%'
      then format('la tarjeta%s está de baja. Eso no tiene pantalla todavía: avisa a quien lleva el sistema.', x.n)
    when x.c = 'tarjeta' and x.m like '%no está dada de alta%'
      then format('la tarjeta%s no está dada de alta. Eso no tiene pantalla todavía: avisa a quien lleva el sistema.', x.n)
    when x.c = 'tarjeta'
      then 'falta saber con qué tarjeta se pagó. Eso no tiene pantalla todavía: avisa a quien lleva el sistema.'
    when x.c = 'proveedor' and x.m like '%no dice cuál%' then 'no dice a qué proveedor se le debe. Se arregla en Operaciones, con ✎.'
    when x.c = 'proveedor' and x.m like '%está inactivo%' then 'ese proveedor está de baja. Se arregla en Contabilidad.'
    when x.c = 'proveedor' and x.m like '%no está dado de alta%' then 'ese proveedor no está dado de alta. Se da de alta en Contabilidad.'
    when x.c = 'proveedor' then 'falta saber a qué proveedor se le debe. Míralo en Operaciones, con ✎.'
    when x.c = 'efectivo' then 'se pagó en efectivo y falta decir de qué caja. Avisa a quien lleva el sistema.'
    when x.c = 'reembolso' then 'es un reembolso y no dice a quién. Avisa a quien lleva el sistema.'
    when x.c = 'duplicado' and x.m like '%está entera en el recibo%'
      then 'con otros de su misma factura parece una compra anotada dos veces, y espera a que digas si lo es. Se contesta aquí, en la Bandeja: sale arriba, con su botón.'
    when x.c = 'duplicado' then 'se parece a otro recibo que ya está: hay que decir si es el mismo. Se dice en Operaciones.'
    when x.c = 'impuesto' then 'el impuesto no cuadra. Se arregla en Operaciones, con ✎.'
    when x.c = 'devolucion' then 'dice devolución y su total es positivo. Se arregla en Operaciones, con ✎.'
    when x.c in ('fecha_posterior_a_subida', 'fecha_antes_del_corte') then 'su fecha no puede ser. Se arregla en Operaciones, con ✎.'
    when x.c = 'en_apertura' then 'puede estar ya en los saldos con que se abrió el libro. Se mira en Contabilidad.'
    when x.c = 'en_suma' then 'con otros gastos suma un cargo que ya registraste a mano, y espera a que digas si son esa compra. Se contesta aquí, en la Bandeja: sale arriba, con sus botones.'
    when x.c = 'en_banco_cambio' then 'cambió después de entrar por su cargo del banco. Se resuelve aquí, en «Registrado solo».'
    else 'le falta un dato. Míralo en Operaciones.' end
    from (select coalesce(p_codigo, '') as c, coalesce(p_motivo, '') as m,
                 coalesce(' terminada en ' || substring(coalesce(p_motivo, '') from 'terminada en ([0-9]{4})'), '') as n) x
$$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_falta_llano(text, text) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_falta_llano(text, text) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_falta_llano(text, text) is 'c17: (C-F44, C1) qué le falta a un recibo que espera en la lista de c3, y dónde se arregla, en llano: por su código (y el arranque de su motivo, si se tiene). Solo mira el texto.';
$mx_l24$;

  v_paso := 'fn_bandeja_nombra_palabras(text,boolean)';
  execute $mx_l24$
create or replace function public.fn_bandeja_nombra_palabras(p_texto text, p_proveedor boolean) returns text[]
language plpgsql immutable
set search_path = public, pg_temp
as $$
declare
  -- LAS DE RELLENO: no son del nombre de nadie (la forma de la empresa, la unión y lo de una dirección de internet)
  c_relleno  constant text[] := array['THE', 'OF', 'AND', 'Y', 'E', 'INC', 'LLC', 'CORP', 'LTD', 'CO', 'COMPANY', 'COM', 'WWW', 'NET', 'ORG',
                                      'HTTP', 'HTTPS'];
  c_union    constant text[] := array['THE', 'OF', 'AND', 'Y', 'E'];
  -- LAS CADENAS: «|como se escribe entero, pegado=la marca|». Su marca, su apellido de siempre y las otras formas en que el banco
  -- las escribe. Solo nombres ENTEROS: lo que empieza como una cadena y sigue con otra cosa no es la cadena
  c_cadena   constant text := '|HOMEDEPOT=HOMEDEPOT|LOWES=LOWES|LOWESHOMECENTERS=LOWES|LOWESHOMECENTER=LOWES|LOWESHOMEIMPROVEMENT=LOWES|'
              'ACEHARDWARE=ACEHARDWARE|HARBORFREIGHT=HARBORFREIGHT|HARBORFREIGHTTOOLS=HARBORFREIGHT|NORTHERNTOOL=NORTHERNTOOL|'
              'NORTHERNTOOLEQUIP=NORTHERNTOOL|NORTHERNTOOLEQUIPMENT=NORTHERNTOOL|CITYELECTRIC=CITYELECTRIC|CITYELECTRICSUPPLY=CITYELECTRIC|'
              'GRAYBAR=GRAYBAR|GRAYBARELECTRIC=GRAYBAR|FERGUSON=FERGUSON|FERGUSONENT=FERGUSON|FERGUSONENTERPRISES=FERGUSON|'
              'GRAINGER=GRAINGER|WWGRAINGER=GRAINGER|WESCO=WESCO|WESCODIST=WESCO|WESCODISTRIBUTION=WESCO|REXEL=REXEL|REXELUSA=REXEL|'
              'HDSUPPLY=HDSUPPLY|ULINE=ULINE|ULINESHIPSUPPLIES=ULINE|SUNBELT=SUNBELT|SUNBELTRENTALS=SUNBELT|UNITEDRENTALS=UNITEDRENTALS|'
              'SHERWINWILLIAMS=SHERWINWILLIAMS|WALMART=WALMART|WALMARTSUPERCENTER=WALMART|WMSUPERCENTER=WALMART|SAMSCLUB=SAMSCLUB|'
              'COSTCO=COSTCO|COSTCOWHSE=COSTCO|COSTCOWHOLESALE=COSTCO|TARGET=TARGET|TARGETT=TARGET|PUBLIX=PUBLIX|PUBLIXSUPERMAR=PUBLIX|'
              'PUBLIXSUPERMARKET=PUBLIX|PUBLIXSUPERMARKETS=PUBLIX|WINNDIXIE=WINNDIXIE|DOLLARGENERAL=DOLLARGENERAL|DOLLARTREE=DOLLARTREE|'
              'FAMILYDOLLAR=FAMILYDOLLAR|OFFICEDEPOT=OFFICEDEPOT|STAPLES=STAPLES|WALGREEN=WALGREENS|WALGREENS=WALGREENS|CVS=CVS|'
              'CVSPHARMACY=CVS|WAWA=WAWA|RACETRAC=RACETRAC|RACETRACPETROLEUM=RACETRAC|CIRCLEK=CIRCLEK|7ELEVEN=7ELEVEN|SEVENELEVEN=7ELEVEN|SHELL=SHELL|'
              'SHELLOIL=SHELL|SHELLSERVICE=SHELL|SHELLSERVICESTATION=SHELL|SHELLGAS=SHELL|SHELLGASSTATION=SHELL|CHEVRON=CHEVRON|EXXON=EXXON|'
              'EXXONMOBIL=EXXON|MOBIL=MOBIL|SUNOCO=SUNOCO|MARATHON=MARATHON|MARATHONPETRO=MARATHON|MARATHONPETROLEUM=MARATHON|'
              'SPEEDWAY=SPEEDWAY|MURPHY=MURPHY|MURPHYUSA=MURPHY|MURPHYEXPRESS=MURPHY|CITGO=CITGO|VALERO=VALERO|BP=BP|MCDONALDS=MCDONALDS|'
              'BURGERKING=BURGERKING|WENDYS=WENDYS|CHICKFILA=CHICKFILA|SUBWAY=SUBWAY|STARBUCKS=STARBUCKS|DUNKIN=DUNKIN|DUNKINDONUTS=DUNKIN|'
              'TACOBELL=TACOBELL|CHIPOTLE=CHIPOTLE|POLLOTROPICAL=POLLOTROPICAL|AUTOZONE=AUTOZONE|OREILLY=OREILLY|OREILLYAUTOPARTS=OREILLY|'
              'ADVANCEAUTO=ADVANCEAUTO|ADVANCEAUTOPARTS=ADVANCEAUTO|NAPAAUTOPARTS=NAPA|NAPA=NAPA|AMAZON=AMAZON|AMAZONMARKETPLACE=AMAZON|'
              'AMAZONMKTPL=AMAZON|AMAZONMKTPLACE=AMAZON|WORLDELECTRIC=WORLDELECTRIC|WORLDELECTRICSUPPLY=WORLDELECTRIC|84LUMBER=84LUMBER|'
              'FASTENAL=FASTENAL|BESTBUY=BESTBUY|PEPBOYS=PEPBOYS|';
  -- LO QUE EL BANCO PONE DELANTE DEL NOMBRE: la forma de pago, la cartera del teléfono y las letras del procesador
  c_delante  constant text[] := array['POS', 'DEBIT', 'PURCHASE', 'CHECKCARD', 'DBT', 'CRD', 'VISA', 'MASTERCARD', 'RECURRING', 'PREAUTHORIZED',
                                      'AUTHORIZED', 'PIN', 'SQ', 'TST', 'SP', 'PY', 'PP', 'DD', 'BT',
                                      'APLPAY', 'APPLEPAY', 'GGLPAY', 'GOOGLEPAY', 'GPAY'];
  c_proc     constant text[] := array['SQ', 'TST', 'SP', 'PY', 'PP', 'DD', 'BT'];
  c_cartera  constant text[] := array['APLPAY', 'APPLEPAY', 'GGLPAY', 'GOOGLEPAY', 'GPAY'];
  -- LO QUE ESCRIBE DE UNA COMPRA EN AMAZON, además de su nombre, los números y su referencia
  c_amazon   constant text[] := array['AMAZON', 'AMZN', 'NAMZN', 'MKTP', 'MKTPL', 'MKTPLACE', 'MARKETPLACE', 'US', 'COM', 'BILL', 'RETAIL', 'RETA',
                                      'NPAYMENTS', 'SEATTLE', 'WA'];
  c_estados  constant text := '|AL|AK|AZ|AR|CA|CO|CT|DE|FL|GA|HI|ID|IL|IN|IA|KS|KY|LA|ME|MD|MA|MI|MN|MS|MO|MT|NE|NV|NH|NJ|NM|NY|NC|ND|OH|OK|OR|'
              'PA|RI|SC|SD|TN|TX|UT|VT|VA|WA|WV|WI|WY|DC|PR|';
  -- LAS CIUDADES QUE SE CONOCEN: las de Florida (los municipios y los sitios de siempre sin ayuntamiento), y las grandes de otros
  -- estados con el suyo. c_fl_num: los pueblos cuyo nombre es también un apellido o una palabra de negocio: solo detrás de un número
  c_fl       constant text := '|ALACHUA|ALFORD|ALLENTOWN|ALTAMONTE SPRINGS|ALTHA|ALTOONA|ALVA|ANNA MARIA|APALACHICOLA|APOLLO BEACH|APOPKA|ARCADIA|ARCHER|'
              'ASTATULA|ATLANTIC BEACH|ATLANTIS|AUBURNDALE|AVENTURA|AVON PARK|AZALEA PARK|BABSON PARK|BAL HARBOUR|BALDWIN|BARTOW|'
              'BAY HARBOR ISLANDS|BAYONET POINT|BAYSHORE GARDENS|BEACON SQUARE|BELLE GLADE|BELLE ISLE|BELLEAIR|BELLEAIR BEACH|BELLEAIR BLUFFS|'
              'BELLEAIR SHORE|BELLEVIEW|BELLVIEW|BEVERLY BEACH|BEVERLY HILLS|BIG PINE KEY|BISCAYNE PARK|BITHLO|BLOOMINGDALE|BLOUNTSTOWN|'
              'BOCA RATON|BOKEELIA|BONIFAY|BONITA|BONITA SPRINGS|BOWLING GREEN|BOYNTON BEACH|BRADENTON|BRADENTON BEACH|BRANDON|BRANFORD|'
              'BRINY BREEZES|BRONSON|BROOKER|BROOKSVILLE|BUCKHEAD RIDGE|BUENAVENTURA LAKES|BUNNELL|BUSHNELL|CALLAHAN|CALLAWAY|CAMPBELLTON|'
              'CANTONMENT|CAPE CANAVERAL|CAPE CORAL|CAPTIVA|CARRABELLE|CARROLLWOOD|CARYVILLE|CASSELBERRY|CEDAR KEY|CENTER HILL|CHAMPIONS GATE|'
              'CHAMPIONSGATE|CHATTAHOOCHEE|CHIEFLAND|CHIPLEY|CHOKOLOSKEE|CHULUOTA|CINCO BAYOU|CITRA|CITRUS PARK|CITRUS SPRINGS|CLARCONA|'
              'CLEARWATER|CLERMONT|CLEWISTON|CLOUD LAKE|COCOA|COCOA BEACH|COCONUT CREEK|COOPER CITY|CORAL GABLES|CORAL SPRINGS|COTTONDALE|'
              'CRAWFORDVILLE|CRESCENT CITY|CRESTVIEW|CROSS CITY|CRYSTAL BEACH|CRYSTAL RIVER|CUTLER BAY|DADE CITY|DANIA BEACH|DAVENPORT|DAVIE|'
              'DAYTONA BEACH|DAYTONA BEACH SHORES|DE LEON SPRINGS|DEBARY|DEERFIELD BEACH|DEFUNIAK SPRINGS|DELAND|DELEON SPRINGS|DELRAY BEACH|'
              'DELTONA|DESTIN|DOCTORS PHILLIPS|DORAL|DUNEDIN|DUNNELLON|EAGLE LAKE|EATONVILLE|EBRO|EDGEWATER|EGYPT LAKE|EL PORTAL|ELFERS|'
              'ELLENTON|ENGLEWOOD|ENSLEY|ESTERO|EUSTIS|EVERGLADES CITY|FANNING SPRINGS|FELLSMERE|FERN PARK|FERNANDINA BEACH|FERRY PASS|'
              'FISHER ISLAND|FLAGLER BEACH|FLEMING ISLAND|FLORIDA CITY|FORT LAUDERDALE|FORT MCCOY|FORT MEADE|FORT MYERS|FORT MYERS BEACH|'
              'FORT PIERCE|FORT WALTON BEACH|FORT WHITE|FOUNTAINEBLEAU|FREEPORT|FROSTPROOF|FRUIT COVE|FRUITLAND PARK|FRUITVILLE|GAINESVILLE|'
              'GIBSONTON|GLEN RIDGE|GLEN SAINT MARY|GOLDEN BEACH|GOLDENROD|GOTHA|GRACEVILLE|GRAND RIDGE|GREATER CARROLLWOOD|GREEN COVE SPRINGS|'
              'GREENACRES|GREENSBORO|GREENVILLE|GRETNA|GROVELAND|GULF BREEZE|GULF STREAM|GULFPORT|HAINES CITY|HALLANDALE|HALLANDALE BEACH|'
              'HASTINGS|HAVERHILL|HERNANDO|HERNANDO BEACH|HIALEAH|HIALEAH GARDENS|HIGH SPRINGS|HIGHLAND BEACH|HIGHLAND PARK|HILLCREST HEIGHTS|'
              'HILLIARD|HILLSBORO BEACH|HOBE SOUND|HOLDEN HEIGHTS|HOLLY HILL|HOLLYWOOD|HOLMES BEACH|HOMESTEAD|HOMOSASSA|HOMOSASSA SPRINGS|'
              'HORSESHOE BEACH|HOWEY IN THE HILLS|HUNTERS CREEK|HYPOLUXO|IMMOKALEE|INDIALANTIC|INDIAN CREEK|INDIAN HARBOUR BEACH|'
              'INDIAN RIVER SHORES|INDIAN ROCKS BEACH|INDIAN SHORES|INDIANTOWN|INGLIS|INTERCESSION CITY|INTERLACHEN|INVERNESS|ISLAMORADA|'
              'IVES ESTATES|JACKSONVILLE|JACKSONVILLE BEACH|JACOB CITY|JENSEN BEACH|JUNO BEACH|JUPITER|JUPITER INLET COLONY|JUPITER ISLAND|'
              'KATHLEEN|KENDALL|KENNETH CITY|KEY BISCAYNE|KEY COLONY BEACH|KEY LARGO|KEY WEST|KEYSTONE HEIGHTS|KISSIMMEE|LA CROSSE|LABELLE|'
              'LACOOCHEE|LADY LAKE|LAKE ALFRED|LAKE BUENA VISTA|LAKE BUTLER|LAKE CITY|LAKE CLARKE SHORES|LAKE HAMILTON|LAKE HELEN|'
              'LAKE MAGDALENE|LAKE MARY|LAKE PANASOFFKEE|LAKE PARK|LAKE PLACID|LAKE WALES|LAKE WORTH|LAKE WORTH BEACH|LAKELAND|LAKEWOOD RANCH|'
              'LANARK VILLAGE|LAND O LAKES|LANTANA|LARGO|LAUDERDALE BY THE SEA|LAUDERDALE LAKES|LAUDERHILL|LAUREL HILL|LAWTEY|LAZY LAKE|'
              'LECANTO|LEESBURG|LEHIGH ACRES|LELY|LIGHTHOUSE POINT|LITHIA|LIVE OAK|LONGBOAT KEY|LONGWOOD|LORIDA|LOUGHMAN|LOXAHATCHEE|'
              'LOXAHATCHEE GROVES|LUTZ|LYNN HAVEN|MACCLENNY|MADEIRA BEACH|MAITLAND|MALABAR|MANALAPAN|MANGONIA PARK|MARCO ISLAND|MARGATE|'
              'MARIANNA|MARINELAND|MARY ESTHER|MASCOTTE|MCINTOSH|MEDLEY|MELBOURNE|MELBOURNE BEACH|MELBOURNE VILLAGE|MEXICO BEACH|MIAMI|'
              'MIAMI BEACH|MIAMI GARDENS|MIAMI LAKES|MIAMI SHORES|MIAMI SPRINGS|MICANOPY|MIDDLEBURG|MILTON|MIMS|MINNEOLA|MIRAMAR|MIRAMAR BEACH|'
              'MOLINO|MONTICELLO|MONTVERDE|MOORE HAVEN|MOUNT DORA|MOUNT PLYMOUTH|MURDOCK|NALCREST|NAPLES|NARCOOSSEE|NAVARRE|NEPTUNE BEACH|'
              'NEW PORT RICHEY|NEW SMYRNA BEACH|NEWBERRY|NICEVILLE|NOBLETON|NOCATEE|NOKOMIS|NORTH BAY VILLAGE|NORTH FORT MYERS|'
              'NORTH LAUDERDALE|NORTH MIAMI|NORTH MIAMI BEACH|NORTH PALM BEACH|NORTH PORT|NORTH REDINGTON BEACH|OAK HILL|OAKLAND|OAKLAND PARK|'
              'OAKLEAF PLANTATION|OCALA|OCEAN BREEZE|OCEAN RIDGE|OCHOPEE|OCKLAWAHA|OCOEE|ODESSA|OKAHUMPKA|OKEECHOBEE|OLDSMAR|OLUSTEE|ONECO|'
              'OPA LOCKA|ORANGE CITY|ORANGE PARK|ORANGE SPRINGS|ORLANDO|ORMOND BEACH|ORMOND BY THE SEA|OSTEEN|OTTER CREEK|OVIEDO|PAHOKEE|'
              'PAISLEY|PALATKA|PALM BAY|PALM BEACH|PALM BEACH GARDENS|PALM BEACH SHORES|PALM CITY|PALM COAST|PALM HARBOR|PALM RIVER|'
              'PALM SHORES|PALM SPRINGS|PALMETTO|PALMETTO BAY|PANACEA|PANAMA CITY|PANAMA CITY BEACH|PARKLAND|PARRISH|PATRICK AFB|PAXTON|'
              'PEMBROKE PARK|PEMBROKE PINES|PENNEY FARMS|PENSACOLA|PERRY|PINE HILLS|PINE ISLAND|PINECREST|PINELAND|PINELLAS PARK|PINETTA|'
              'PLACIDA|PLANT CITY|PLANTATION|PLANTATION KEY|POINCIANA|POLK CITY|POMONA PARK|POMPANO BEACH|PONCE DE LEON|PONCE INLET|'
              'PONTE VEDRA|PONTE VEDRA BEACH|PORT CHARLOTTE|PORT ORANGE|PORT RICHEY|PORT SAINT JOE|PORT SAINT LUCIE|PORT SALERNO|POTTSBURG|'
              'PUNTA GORDA|PUTNAM HALL|QUINCY|RAIFORD|REDDICK|REDINGTON BEACH|REDINGTON SHORES|RIDGE MANOR|RIVERVIEW|RIVIERA BEACH|ROCKLEDGE|'
              'ROSEMARY BEACH|ROTONDA WEST|ROYAL PALM|ROYAL PALM BEACH|RUSKIN|SAFETY HARBOR|SAINT AUGUSTINE|SAINT AUGUSTINE BEACH|SAINT CLOUD|'
              'SAINT JAMES CITY|SAINT JOHNS|SAINT LEO|SAINT LUCIE VILLAGE|SAINT MARKS|SAINT PETE|SAINT PETE BEACH|SAINT PETERSBURG|SAN ANTONIO|'
              'SAN MATEO|SANFORD|SANIBEL|SANTA ROSA BEACH|SARASOTA|SARASOTA SPRINGS|SATELLITE BEACH|SATSUMA|SEA RANCH LAKES|SEBASTIAN|SEBRING|'
              'SEFFNER|SEMINOLE|SEWALLS POINT|SHADY HILLS|SHALIMAR|SILVER SPRINGS|SILVER SPRINGS SHORES|SNEADS|SOPCHOPPY|SORRENTO|SOUTH BAY|'
              'SOUTH DAYTONA|SOUTH MIAMI|SOUTH PALM BEACH|SOUTH PASADENA|SOUTHWEST RANCHES|SPARR|SPRING HILL|STARKE|STUART|SUGARLOAF KEY|'
              'SUMMERFIELD|SUMMERLAND KEY|SUMTERVILLE|SUN CITY|SUN CITY CENTER|SUNNY ISLES|SUNNY ISLES BEACH|SUNRISE|SUNSET BEACH|SWEETWATER|'
              'SWITZERLAND|TALLAHASSEE|TAMARAC|TAMIAMI|TAMPA|TARPON SPRINGS|TAVARES|TAVERNIER|TELOGIA|TEMPLE TERRACE|TEQUESTA|TERRA CEIA|'
              'THE VILLAGES|THONOTOSASSA|TIERRA VERDE|TITUSVILLE|TOWN N COUNTRY|TREASURE ISLAND|TRENTON|TRILBY|UMATILLA|UNIVERSITY PARK|'
              'VALPARAISO|VALRICO|VAMO|VENICE|VERO BEACH|VIRGINIA GARDENS|WABASSO|WAKULLA SPRINGS|WALNUT HILL|WARRINGTON|WATERSOUND|WAUCHULA|'
              'WAUSAU|WEEKI WACHEE|WEIRSDALE|WEKIWA SPRINGS|WELAKA|WELLINGTON|WESLEY CHAPEL|WEST MELBOURNE|WEST MIAMI|WEST PALM BEACH|'
              'WEST PARK|WESTCHASE|WESTCHESTER|WESTLAKE|WESTON|WESTVILLE|WESTWOOD LAKES|WEWAHITCHKA|WHITE SPRINGS|WILDWOOD|WILLISTON|'
              'WILTON MANORS|WIMAUMA|WINDERMERE|WINTER BEACH|WINTER GARDEN|WINTER HAVEN|WINTER PARK|WINTER SPRINGS|WORTHINGTON SPRINGS|YALAHA|'
              'YANKEETOWN|YBOR CITY|YULEE|ZELLWOOD|ZEPHYRHILLS|ZOLFO SPRINGS|';
  c_fl_num   constant text := '|BALM|BRENT|BRISTOL|CELEBRATION|CENTURY|COLEMAN|CONWAY|CORTEZ|DOVER|DUNDEE|EASTPOINT|EDGEWOOD|ESTO|FOREST CITY|GENEVA|'
              'GOLDEN GATE|GOLF|GRANT|GREENWOOD|HAMPTON|HAVANA|HAWTHORNE|HOLIDAY|HOLT|HUDSON|JASPER|JAY|JENNINGS|KEYSTONE|LAKESIDE|LAYTON|LEE|'
              'MADISON|MALONE|MANGO|MARATHON|MAYO|MIDWAY|MULBERRY|NOMA|OLD TOWN|ONA|ORCHID|OSPREY|OXFORD|PACE|PARKER|PIERSON|PLYMOUTH|'
              'PRINCETON|REUNION|RIO|SEVILLE|SPRINGFIELD|SURFSIDE|SYDNEY|TAFT|TANGERINE|TRINITY|VENUS|VERNON|WALDO|WEBSTER|WHITE CITY|';
  c_otras    constant text := '|AL AUBURN|AL BIRMINGHAM|AL DAPHNE|AL DOTHAN|AL FOLEY|AL GULF SHORES|AL HUNTSVILLE|AL MOBILE|AL MONTGOMERY|AL ORANGE BEACH|'
              'AL TUSCALOOSA|AR BENTONVILLE|AR LITTLE ROCK|AZ PHOENIX|AZ TEMPE|CA LOS ANGELES|CA MOUNTAIN VIEW|CA SACRAMENTO|CA SAN DIEGO|'
              'CA SAN FRANCISCO|CA SAN JOSE|CO DENVER|DC WASHINGTON|GA ALBANY|GA ALPHARETTA|GA ATHENS|GA ATLANTA|GA AUGUSTA|GA BRUNSWICK|'
              'GA COLUMBUS|GA DECATUR|GA DULUTH|GA KENNESAW|GA KINGSLAND|GA LAWRENCEVILLE|GA MACON|GA MARIETTA|GA NORCROSS|GA ROSWELL|'
              'GA SAINT MARYS|GA SANDY SPRINGS|GA SAVANNAH|GA SMYRNA|GA THOMASVILLE|GA TIFTON|GA VALDOSTA|GA WAYCROSS|IL CHICAGO|'
              'IL LAKE FOREST|IN INDIANAPOLIS|KY LOUISVILLE|LA BATON ROUGE|LA LAFAYETTE|LA NEW ORLEANS|LA SHREVEPORT|MA BOSTON|MD BALTIMORE|'
              'MI DETROIT|MN MINNEAPOLIS|MO KANSAS CITY|MO SAINT LOUIS|MS BILOXI|MS GULFPORT|MS JACKSON|NC ASHEVILLE|NC CARY|NC CHARLOTTE|'
              'NC DURHAM|NC FAYETTEVILLE|NC GREENSBORO|NC MOORESVILLE|NC RALEIGH|NC WILKESBORO|NC WILMINGTON|NC WINSTON SALEM|NJ NEWARK|'
              'NV LAS VEGAS|NY BROOKLYN|NY NEW YORK|OH CINCINNATI|OH CLEVELAND|OH COLUMBUS|OR PORTLAND|PA PHILADELPHIA|PA PITTSBURGH|'
              'SC CHARLESTON|SC COLUMBIA|SC FORT MILL|SC GREENVILLE|SC HILTON HEAD|SC MYRTLE BEACH|SC NORTH CHARLESTON|SC ROCK HILL|'
              'SC SPARTANBURG|TN CHATTANOOGA|TN FRANKLIN|TN GOODLETTSVILLE|TN KNOXVILLE|TN MEMPHIS|TN NASHVILLE|TX AUSTIN|TX DALLAS|TX EL PASO|'
              'TX FORT WORTH|TX HOUSTON|TX IRVING|TX PLANO|TX SAN ANTONIO|UT SALT LAKE CITY|VA NORFOLK|VA RESTON|VA RICHMOND|VA VIRGINIA BEACH|'
              'WA BELLEVUE|WA ISSAQUAH|WA SEATTLE|WA TACOMA|WI MILWAUKEE|WI PLEASANT PRAIRIE|';
  -- (cómo abrevia el banco las palabras de una ciudad)
  c_abrev    constant text := '|ST=SAINT|FT=FORT|PT=PORT|N=NORTH|S=SOUTH|E=EAST|W=WEST|MT=MOUNT|BCH=BEACH|SPGS=SPRINGS|HTS=HEIGHTS|GDNS=GARDENS|PK=PARK|';
  c_letras   constant text := 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  c_dig      constant text := '0123456789';
  v0     text;             -- (el texto del banco, sin quitarle ni ponerle letras: donde se cuenta el corte)
  x      text;
  y      text;
  z      text;
  m      text[];
  w      text[] := '{}';   -- (sus palabras)
  f      int[] := '{}';    -- (dónde acaba cada una en v0)
  r      text[] := '{}';   -- (las del nombre)
  v_it   text[] := '{}';   -- (lo de detrás del nombre que se reconoció, por su orden)
  n      int;
  p      int := 0;
  s      int := 1;         -- (dónde empieza el nombre)
  e      int;              -- (dónde acaba)
  q      int;
  k      int;
  c      int := 0;         -- (la primera palabra de la ciudad; 0: no hay ciudad)
  v_mas  boolean := false; -- (no se sabe cómo acaba)
  v_pre  boolean := false;
  v_menos int := 0;        -- (los signos que el banco escribió delante y aquí ya no están)
  v_otro boolean := false; -- (delante va la forma de pago de otro banco, que no corta el nombre ahí)
  v_num  boolean := false; -- (detrás del nombre va un número)
  v_ciu  text;
  v_est  text;
begin
  if coalesce(p_proveedor, false) then
    -- EL PROVEEDOR, como se anotó: sin acentos ni signos, y «LOWE S» es LOWES
    x := btrim(regexp_replace(upper(translate(coalesce(p_texto, ''), 'áéíóúüñÁÉÍÓÚÜÑ', 'aeiouunAEIOUUN')), '[^A-Z0-9]+', ' ', 'g'));
    if position(' S ' in x || ' ') > 0 then
      x := regexp_replace(x, '\m([A-Z]{3,}) S\M', '\1S', 'g');
    end if;
    foreach y in array string_to_array(x, ' ') loop
      if y <> '' and y <> all (c_relleno) then
        r := r || y;
      end if;
    end loop;
    y := array_to_string(r, '');
    p := position('|' || y || '=' in c_cadena);
    return case when p > 0 and y <> '' then array['=' || split_part(substr(c_cadena, p + length(y) + 2), '|', 1)] else r end;
  end if;

  -- EL BANCO. 1. Sus palabras, y dónde acaba cada una (los signos que se usan aquí por dentro no pueden venir del texto)
  v0 := upper(translate(btrim(translate(coalesce(p_texto, ''), '?+|=~#*', '       ')), 'áéíóúüñÁÉÍÓÚÜÑ', 'aeiouunAEIOUUN'));
  v0 := translate(replace(v0 || ' ', ' & ', ' + '), '&', ' ');
  foreach x in array string_to_array(v0, ' ') loop
    p := p + length(x) + 1;
    continue when x = '';
    n := cardinality(w);
    if x = 'S' and n > 0 and length(w[n]) >= 3 and translate(w[n], c_letras, '') = '' then
      w[n] := w[n] || 'S';   -- (el apóstrofo que se volvió un espacio: «LOWE S»)
      f[n] := p - 1;
    else
      w := w || case when x = '+' then 'AND' else x end;
      f := f || (p - 1);
    end if;
  end loop;
  n := cardinality(w);
  if n = 0 then
    return '{}';
  end if;

  -- 2. LO DE DELANTE: solo lo que se conoce. Un número de cuatro cifras o más, o una fecha, solo junto a una palabra de esas
  while s < n loop
    x := w[s];
    if x = any (c_delante) then
      v_menos := v_menos + case when x = any (c_proc) then 1 else 0 end;
      v_otro := v_otro or not (x = any (c_proc) or x = any (c_cartera));
      v_pre := true;
      s := s + 1;
    elsif x = 'THE' then
      s := s + 1;
    elsif (x = 'CARD' and ((s > 1 and w[s - 1] in ('DEBIT', 'VISA')) or w[s + 1] = 'PURCHASE')) or (x = 'ON' and s > 1 and w[s - 1] = 'AUTHORIZED')
          or (x = 'PAYMENT' and s > 1 and w[s - 1] = 'RECURRING') or (x = 'WITH' and w[s + 1] = 'PIN') then
      s := s + 1;
    elsif x = 'PC' and length(w[s + 1]) >= 3 and translate(w[s + 1], c_dig, '') = '' and s + 1 < n then
      v_menos := v_menos + 2;
      v_pre := true;
      s := s + 2;
    elsif translate(x, c_dig, '') = '' and (v_pre or w[s + 1] = any (c_delante)) and length(x) >= 4 then
      s := s + 1;
    elsif translate(x, c_dig, '') = '' and v_pre and length(x) <= 2 and length(w[s + 1]) <= 2 and translate(w[s + 1], c_dig, '') = '' and s + 1 < n then
      s := s + 2;            -- (una fecha: «12 07», y su año)
      if s < n and w[s] between '23' and '39' and length(w[s]) = 2 and translate(w[s], c_dig, '') = '' then
        s := s + 1;
      end if;
    elsif left(x, 1) = 'X' and ltrim(x, 'X') <> '' and translate(ltrim(x, 'X'), c_dig, '') = '' then
      s := s + 1;            -- (la tarjeta tapada: «XXXXX1234»)
    else
      exit;
    end if;
  end loop;

  -- 3. AMAZON se lee entero: su nombre y, detrás, solo lo que escribe de una compra suya
  if w[s] in ('AMAZON', 'AMZN') then
    for i in s + 1 .. n loop
      x := w[i];
      if not (x = any (c_amazon) or translate(x, c_dig, '') = '' or (length(x) >= 7 and translate(x, c_dig, '') <> x)) then
        v_mas := true;
      end if;
    end loop;
    return case when v_mas then array['=AMAZON', '+'] else array['=AMAZON'] end;
  end if;

  -- 4. LO DE DETRÁS, desde el final. EL ESTADO: detrás de él solo números, referencias y los cuatro últimos de la tarjeta
  e := n;
  q := n;
  while q > s loop
    x := w[q];
    exit when position('|' || x || '|' in c_estados) > 0;
    if translate(x, c_dig, '') = '' or (x in ('US', 'USA') and q = n) or (x = 'CARD' and q < n and translate(w[q + 1], c_dig, '') = '')
       or ltrim(x, 'X') = '' or (left(x, 1) = 'X' and translate(ltrim(x, 'X'), c_dig, '') = '')
       or (length(x) >= 5 and translate(left(x, 1), c_letras, '') = '' and translate(substr(x, 4), c_dig, '') = '' and translate(x, c_dig, '') <> x) then
      q := q - 1;
    else
      q := 0;
    end if;
  end loop;
  if q > s then
    v_est := w[q];
    -- SU CIUDAD: la más larga que se conozca justo delante (hasta cuatro palabras; a la primera le puede venir un número pegado:
    -- «000042OCALA»), sin llevarse nunca el nombre entero
    for j in reverse least(4, q - s - 1) .. 0 loop
      exit when j = 0;
      z := '';
      y := '';
      for i in q - j .. q - 1 loop
        x := w[i];
        if i = q - j then
          x := ltrim(x, c_dig);
          exit when x = '';
        end if;
        y := y || case when y = '' then '' else ' ' end || x;
        p := position('|' || x || '=' in c_abrev);
        z := z || case when z = '' then '' else ' ' end
               || case when p > 0 then split_part(substr(c_abrev, p + length(x) + 2), '|', 1) else x end;
      end loop;
      continue when z = '' or translate(z, c_dig, '') <> z;
      v_num := translate(left(w[q - j], 1), c_dig, '') = '' or translate(w[q - j - 1], c_dig, '') = '';
      if (v_est = 'FL' and (position('|' || z || '|' in c_fl) > 0 or (v_num and position('|' || z || '|' in c_fl_num) > 0)
                            -- (y la que el banco cortó a trece letras: «FORT LAUDERDA»)
                            or (length(y) = 13 and position('|' || z in c_fl) > 0)))
         or (v_est <> 'FL' and (position('|' || v_est || ' ' || z || '|' in c_otras) > 0
                                or (length(y) = 13 and position('|' || v_est || ' ' || z in c_otras) > 0))) then
        c := q - j;
        v_ciu := z;
        exit;
      end if;
    end loop;
    if c > 0 then
      e := c - 1;
      if translate(left(w[c], 1), c_dig, '') = '' then
        v_it := array['~' || left(w[c], length(w[c]) - length(ltrim(w[c], c_dig)))];
        w[c] := ltrim(w[c], c_dig);
        v_num := true;
      else
        v_num := false;
      end if;
      v_it := v_it || ('~' || array_to_string(w[c:q - 1], ''));
    elsif v_est = 'FL' or translate(w[q - 1], c_dig, '') = '' then
      e := q - 1;            -- (sin ciudad: detrás de un número —el teléfono—, o el de aquí)
      v_num := false;
    else
      v_est := null;
    end if;
  end if;
  if v_est is null then
    e := n;                  -- (sin un estado que se reconozca, lo de detrás es del nombre: de ahí solo se quitan los números)
    v_it := '{}';
    v_num := false;
  else
    v_it := v_it || ('~' || v_est);
  end if;
  -- LOS NÚMEROS entre el nombre y la ciudad: el de la tienda, el teléfono, la referencia, la fecha («Q35», solo detrás de otro)
  while e > s loop
    x := w[e];
    exit when not (translate(x, c_dig, '') = ''
                   or (length(x) >= 3 and translate(left(x, 1), c_letras, '') = '' and translate(substr(x, 2), c_dig, '') = ''
                       and e - 1 > s and translate(w[e - 1], c_dig, '') = '')
                   or (length(x) - length(ltrim(x, c_letras)) between 1 and 3 and length(x) >= 8 and translate(ltrim(x, c_letras), c_dig, '') = ''));
    v_it := ('~' || x) || v_it;
    v_num := true;
    e := e - 1;
  end loop;

  -- (y el que va pegado a la última palabra del nombre: «ZZMART0042»; de una o dos cifras puede ser el nombre: «SUPER8»)
  x := rtrim(w[e], c_dig);
  if length(w[e]) - length(x) >= 3 and length(x) >= 3 and translate(x, c_letras, '') = '' then
    v_it := ('~' || substr(w[e], length(x) + 1)) || v_it;
    w[e] := x;
    v_num := true;
  end if;

  -- 5. EL NOMBRE: lo que queda, entero
  for i in s .. e loop
    if w[i] <> all (c_relleno) then
      r := r || w[i];
    end if;
  end loop;
  if cardinality(r) = 0 then
    return '{}';
  end if;
  -- ¿UNA CADENA? Entera, con «STORE» o su número pegado de una letra detrás («F12345»), o «de» la ciudad que sigue («LOWE S OF OCALA FL»)
  y := array_to_string(r, '');
  if position('|' || y || '=' in c_cadena) = 0 and cardinality(r) > 1 then
    if r[cardinality(r)] = 'STORE'
       or (length(r[cardinality(r)]) >= 4 and translate(left(r[cardinality(r)], 1), c_letras, '') = '' and translate(substr(r[cardinality(r)], 2), c_dig, '') = '') then
      z := array_to_string(r[1:cardinality(r) - 1], '');
      if position('|' || z || '=' in c_cadena) > 0 then
        y := z;
      end if;
    end if;
  end if;
  k := position('|' || y || '=' in c_cadena);
  if k > 0 and not (w[e] = any (c_union) and not (w[e] = 'OF' and c > 0))
     and not (v_menos > 0 and not v_num and not v_otro and f[e] between 19 - least(v_menos, 3) and 20) then
    return array['=' || split_part(substr(c_cadena, k + length(y) + 2), '|', 1)] || v_it;
  end if;
  -- EL CORTE DEL BANCO: escribe el nombre en veinte letras justas y le pega la ciudad («… THE HOME DEPO» + «OCALA FL»). Donde cayó (la
  -- letra veinte, o la de antes) lo de la izquierda tiene que ser, exacto, el nombre de una cadena al que le faltan como mucho dos
  -- letras (o la cadena y «OF» con el comienzo de esa ciudad: «LOWE S OF PALM» + «PALM COAST FL»), y lo de la derecha, una ciudad
  -- conocida con su estado. (24-dic, tercera revisión) Y SIN PROCESADOR DELANTE (v_menos cuenta sus signos): con «APLPAY SQ *» quedan
  -- ocho letras, y «CITY ELEC…» o «HARBOR FR…» puede ser otro negocio: una cadena no cobra con el procesador de otro. Con procesador,
  -- o con más letras de menos, se pregunta
  if q > s and v_menos = 0 then
    for j in reverse 20 .. 19 loop
      continue when j >= length(v0) or j <= f[s] - length(w[s]) or j >= f[q];
      -- (con una palabra partida, el corte es ahí; entre dos palabras, solo si es «OF» y el comienzo de la ciudad)
      z := '';
      y := '';
      for i in s .. q - 1 loop
        x := w[i];
        k := f[i] - length(x);                     -- (dónde empieza, menos uno)
        if f[i] <= j then
          z := z || case when x = any (c_relleno) and x <> 'OF' then '' when x = 'OF' then '>' else x end;
        elsif k >= j then
          p := position('|' || x || '=' in c_abrev);
          y := y || case when y = '' then '' else ' ' end || case when p > 0 then split_part(substr(c_abrev, p + length(x) + 2), '|', 1) else x end;
        else
          z := z || left(x, j - k);
          x := substr(x, j - k + 1);
          p := position('|' || x || '=' in c_abrev);
          y := y || case when p > 0 then split_part(substr(c_abrev, p + length(x) + 2), '|', 1) else x end;
        end if;
      end loop;
      continue when y = '' or translate(y, c_dig, '') <> y
                    or not case when v_est = 'FL' or w[q] = 'FL' then position('|' || y || '|' in c_fl) > 0 or position('|' || y || '|' in c_fl_num) > 0
                                else position('|' || w[q] || ' ' || y || '|' in c_otras) > 0 end;
      if position('>' in z) > 0 then
        x := split_part(z, '>', 2);
        p := position('|' || x || '=' in c_abrev);
        x := case when p > 0 then split_part(substr(c_abrev, p + length(x) + 2), '|', 1) else x end;
        k := position('|' || split_part(z, '>', 1) || '=' in c_cadena);
        if k > 0 and split_part(z, '>', 3) = '' and left(replace(y, ' ', ''), length(x)) = x then
          return array['=' || split_part(substr(c_cadena, k + length(split_part(z, '>', 1)) + 2), '|', 1), '~' || y, '~' || w[q]];
        end if;
      elsif length(z) >= 8 and position('|' || z in c_cadena) > 0 and substr(v0, j, 1) <> ' ' and substr(v0, j + 1, 1) <> ' ' then
        -- (de los nombres de cadena que empiezan así, el más corto: el que menos letras pierde)
        select split_part(t.n, '=', 2) into x
          from unnest(string_to_array(c_cadena, '|')) as t(n)
         where left(split_part(t.n, '=', 1), length(z)) = z and length(split_part(t.n, '=', 1)) - length(z) <= 2
         order by length(split_part(t.n, '=', 1)) limit 1;
        if x is not null then
          return array['=' || x, '~' || y, '~' || w[q]];
        end if;
      end if;
    end loop;
  end if;
  -- ¿SE SABE CÓMO ACABA? No, si acaba en una unión («RUIZ AND», «RUIZ Y CO»: falta algo); si acaba justo donde el banco corta y detrás
  -- no va un número; o si el texto entero se acaba con el nombre y ya es así de largo (lo pudo cortar)
  k := e;
  while k > s and w[k] = any (c_relleno) and w[k] <> all (c_union) loop
    k := k - 1;
  end loop;
  if w[k] = any (c_union)
     or (not v_num and ((not v_otro and f[e] between 19 - least(v_menos, 3) and 20) or (e = n and f[e] >= 19 - least(v_menos, 3)))) then
    return r || v_it || '+'::text;
  end if;
  return r || v_it;
end $$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_nombra_palabras(text, boolean) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_nombra_palabras(text, boolean) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_nombra_palabras(text, boolean) is 'c17: (C-F43, 24-dic) las palabras del nombre de un comercio, en su orden y sin las de relleno: del proveedor anotado en un gasto (verdadero), tal como se anotó, o del que escribe el banco (su desc_norm). Al texto del banco se le quita solo lo que se reconoce (la forma de pago, delante; números, referencias, una ciudad conocida y su estado, detrás) y lo demás es del nombre. Una cadena conocida, por su marca («=»). En el del banco: «~» delante de cada cosa reconocida detrás del nombre, y «+» al final si no se sabe cómo acaba. Solo mira el texto. (C-F46(s)) Una cadena que acaba justo donde el banco corta, con un procesador de pagos delante, se tiene por cortada.';
$mx_l24$;

  v_paso := 'fn_bandeja_recibo_nombra(text,text)';
  execute $mx_l24$
create or replace function public.fn_bandeja_recibo_nombra(p_proveedor text, p_desc_norm text) returns boolean
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  -- (LAS QUE NO NOMBRAN A NADIE en la línea de un cargo: las del banco, las de la forma de pago y los intermediarios)
  c_nadie constant text[] := array['PAY', 'BILL', 'BILLPAY', 'ONLINE', 'DEBIT', 'CREDIT', 'CARD', 'PURCHASE', 'POS', 'PIN', 'ACH', 'WEB', 'PMT', 'PYMT', 'PAYMENT',
    'PAYMENTS', 'AUTOPAY', 'CHECK', 'CHECKCARD', 'CHK', 'WITHDRAWAL', 'TRANSFER', 'XFER', 'INST', 'INSTANT', 'WIRE', 'OUT', 'TO', 'FROM', 'THE', 'ELECTRONIC', 'EXTERNAL',
    'DOMESTIC', 'RECURRING', 'PREAUTHORIZED', 'SERVICE', 'CHARGE', 'FEE', 'VISA', 'MASTERCARD', 'DBT', 'CRD', 'PAYPAL', 'VENMO', 'SQUARE', 'SQ', 'STRIPE', 'CLOVER', 'TOAST', 'TST',
    'AMAZON', 'AMZN', 'MKTP', 'MKTPL', 'MKTPLACE', 'MARKETPLACE', 'EMISOR', 'CARGOS', 'INTERESES', 'COMISIONES', 'TARJETAS'];
  k jsonb  := fn_bandeja_contraparte(p_desc_norm, null, -1, null, null);
  -- (sin el numero de tienda del final: «Home Depot #1234» es «Home Depot»)
  p text[] := fn_bandeja_nombra_palabras(regexp_replace(p_proveedor, '[[:space:]]*#[[:space:]]*[0-9]+[[:space:]]*$', ''), true);
  b text[];
  x text; y text; n int; c int;
begin
  -- (un Zelle dice a quien detras de «ZELLE PAYMENT TO»: se compara ese nombre)
  b := fn_bandeja_nombra_palabras(case when k->>'clase' = 'zelle_a' and k ? 'clave' then k->>'nombre' else p_desc_norm end, false);
  if fn_bandeja_nombra_cuadra(p, b, false) then
    return true;
  end if;
  -- (o ya lo dijo el dueño de esa misma pareja: un cargo vivo de la MISMA contraparte que ÉL casó con un recibo de ese proveedor. La
  -- contraparte es la clave de siempre de la Bandeja —fn_bandeja_contraparte: el nombre detrás de «ZELLE PAYMENT TO», la tienda sin su
  -- número, su ciudad ni su referencia—, la misma en los dos lados. Sin clave, o con una que solo son palabras del banco o de un
  -- intermediario, esa línea no nombra a nadie: vale lo mismo para la compra de cualquiera, y no se recuerda)
  if exists (select 1 from regexp_split_to_table(regexp_replace(coalesce(k->>'clave', ''), '^[A-Z]+[<>]?:', ''), '[^[:alnum:]]+') w
              where length(w) >= 2 and w !~ '^[0-9]+$' and w <> all (c_nadie))
     and nullif(btrim(coalesce(p_proveedor, '')), '') is not null
     and exists (select 1 from banco_casados bc
                   join movimientos_banco m2 on m2.id = bc.movimiento_id
                   join recibos r2 on r2.id = (case when bc.referencia ~ '^-?[0-9]{1,18}$' then bc.referencia::bigint end)
                  where bc.clase = 'recibo' and bc.deshecho_el is null and not bc.automatico
                    and regexp_replace(lower(coalesce(r2.proveedor, '')), '[^a-z0-9]', '', 'g') = regexp_replace(lower(p_proveedor), '[^a-z0-9]', '', 'g')
                    and fn_bandeja_contraparte(m2.desc_norm, null, -1, null, null)->>'clave' = k->>'clave') then
    return true;
  end if;
  -- (y si no lo nombra entero, los dos nombres pegados empiezan igual:
  --   · 10 letras, o el corto entero si tiene de 4 a 9, y el del recibo con alguna palabra propia: «Zzbreaker Outlet» y «ZZBREAKEROUTLET.COM»;
  --   · o el del recibo ENTERO, de dos palabras y 8 letras o mas, aunque sean de cualquiera: «The Tool Store» y «THE TOOL STORE OCALA»)
  select string_agg(ltrim(t.w, '='), '' order by t.n), count(*) filter (where length(ltrim(t.w, '=')) >= 2) into x, c
    from unnest(p) with ordinality t(w, n) where t.w !~ '^[~+]';
  y := (select string_agg(ltrim(t.w, '='), '' order by t.n) from unnest(b) with ordinality t(w, n) where t.w !~ '^[~+]');
  n := least(length(x), length(y));
  return coalesce(c >= 2 and length(x) >= 8 and left(y, length(x)) = x
                  or (n >= 10 and left(x, 10) = left(y, 10) or n between 4 and 9 and left(x, n) = left(y, n)) and fn_bandeja_nombra_cuadra(p, p, false), false);
end $$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_recibo_nombra(text, text) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_recibo_nombra(text, text) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_recibo_nombra(text, text) is 'c17: si la línea del banco es del comercio de un recibo CON foto (C-F50): lo nombra, los dos nombres empiezan igual, o el dueño ya lo dijo de esa pareja (salvo que la línea no nombre a nadie). Solo lee.';
$mx_l24$;

  v_paso := 'fn_bandeja_suma(uuid[],bigint,boolean)';
  execute $mx_l24$
create or replace function public.fn_bandeja_suma(p_movimientos uuid[] default null, p_recibo bigint default null,
                                                  p_registrados boolean default null)
returns table (movimiento uuid, registrado uuid, partes jsonb, clase text, entera boolean, lejos boolean, otro boolean, entero bigint)
language plpgsql stable
set search_path = public, pg_temp
-- (el plan, siempre con los valores de verdad: con el generico, desde la sexta llamada de la sesion, tardaba diez veces mas)
set plan_cache_mode = 'force_custom_plan'
-- (y cruzando por igualdad: el planificador cree que hay veinte gastos donde hay miles, y los recorria todos contra todos)
set enable_nestloop = off
-- (y sin el compilador JIT, como fn_estados_control: con lo de arriba el costo que calcula el planificador pasa siempre del tope en que
-- compila, y en un servidor que lo tiene cada llamada tardaba 7 s y no 10 ms. La app ya lo lleva apagado en su rol; service_role —la
-- foto que lee el servidor— y el SQL Editor, no)
set jit = off
as $$
declare
  v_corte date;
  v_desde date;
  v_hasta date;
  v_f     date;
  v_p     text;
  v_num   text;
  v_ruta  text;
  v_t     numeric;
  v_ids   bigint[];    -- (con p_recibo: él y los que comparten algo con él)
  v_menor numeric;     -- (el cargo más pequeño, y los montos de todos)
  v_mont  numeric[];
  v_cl    int[];       -- (los gastos que comparten algo con otro: qué comparten, en qué grupo, cuál es y cuánto)
  v_gk    text[];
  v_id    bigint[];
  v_tot   numeric[];
  v_man   float8;      -- (de cuántas maneras se pueden sumar)
begin
  -- (el banco, c6, se pega después: sin él no hay cargos)
  if to_regclass('public.movimientos_banco') is null then
    return;
  end if;
  v_corte := coalesce((select max(pe.hasta) + 1 from periodos pe where pe.tipo = 'apertura'), date '2026-10-01');
  if p_recibo is not null then
    select coalesce(r.fecha, fn_fecha_miami(r.creado)), nullif(btrim(r.proveedor), ''),
           nullif(ltrim(upper(regexp_replace(coalesce(r.num_recibo, ''), '[^0-9A-Za-z]', '', 'g')), '0'), ''), nullif(btrim(r.ruta), ''), round(r.total, 2)
      into v_f, v_p, v_num, v_ruta, v_t
      from recibos r where r.id = p_recibo;
    if v_f is null or v_t is null then
      return;
    end if;
    -- (lo barato primero, porque esto corre con CADA recibo que entra: sin otro gasto con su misma foto, ni del mismo día o de la
    -- misma factura con un proveedor que se escriba igual —o con el mismo alias—, no hay suma que buscar. Los de su factura salen por
    -- el índice de c3, recibos_ticket_idx, que guarda los ceros de delante; los números de menos de tres letras no juntan nada)
    if length(v_num) >= 3 then
      select array_agg(x.id) into v_ids
        from (select o.id, nullif(regexp_replace(lower(coalesce(o.num_recibo, '')), '[^0-9a-z]', '', 'g'), '') as n from recibos o where o.num_recibo is not null) x
       where x.n = any (array(select repeat('0', z) || lower(v_num) from generate_series(0, 20) z))
          or x.n >= repeat('0', 21) and x.n < repeat('0', 20) || '1';
    end if;
    select array_agg(o.id) into v_ids
      from recibos o
     where o.id <> p_recibo and o.estado in ('sin_foto', 'leido', 'conciliado')
       and (btrim(o.ruta) = v_ruta
            or v_p is not null and (coalesce(o.fecha, fn_fecha_miami(o.creado)) = v_f or o.id = any (v_ids))
               and (regexp_replace(lower(coalesce(o.proveedor, '')), '[^a-z0-9]', '', 'g') = regexp_replace(lower(v_p), '[^a-z0-9]', '', 'g')
                    or exists (select 1 from proveedores_alias a1 join proveedores_alias a2 on a2.proveedor_id = a1.proveedor_id
                                where a1.alias = lower(btrim(regexp_replace(v_p, '[[:space:]]+', ' ', 'g')))
                                  and a2.alias = lower(btrim(regexp_replace(coalesce(o.proveedor, ''), '[[:space:]]+', ' ', 'g'))))));
    if v_ids is null then
      return;
    end if;
    v_ids := v_ids || p_recibo;
  end if;
  -- LOS DÍAS QUE HACEN FALTA: los de los cargos de que se trata (los que miran a ESE recibo, si se pregunta por uno)
  select min(case when mb.fecha_transaccion is not null then least(mb.fecha_transaccion, mb.fecha) - 3 else mb.fecha - 7 end) - 38, max(mb.fecha) + 3,
         min(-mb.monto), array_agg(distinct -mb.monto)
    into v_desde, v_hasta, v_menor, v_mont
    from movimientos_banco mb
   where mb.monto < 0 and mb.fecha >= v_corte and (p_movimientos is null or mb.id = any (p_movimientos))
     and case when mb.estado = 'pendiente' then p_registrados is distinct from true
              when mb.estado = 'casado' and mb.casado_clase = 'clasificado' then p_registrados is distinct from false
              else false end
     and (p_recibo is null
          or -mb.monto > v_t and mb.fecha + 3 >= v_f
             and (case when mb.fecha_transaccion is not null then least(mb.fecha_transaccion, mb.fecha) - 3 else mb.fecha - 7 end) - 38 <= v_f);
  if v_desde is null then
    return;
  end if;
  -- LO NORMAL ES QUE NO HAYA NINGUNA SUMA, y se sabe enseguida, sin mirar los cargos uno por uno. Esto se pregunta en cada lectura de la
  -- Bandeja, y no dice que haya una: solo quita lo que no puede serlo. QUÉ LOS JUNTA: la misma foto; y del mismo proveedor, la misma
  -- factura o el mismo día. Si ningún gasto de esos días comparte nada con otro, aquí se acaba
  with r0 as materialized (
         select r.id, round(r.total, 2) as total, coalesce(r.fecha, fn_fecha_miami(r.creado)) as fecha,
                coalesce('id:' || pa.proveedor_id::text, nullif(regexp_replace(lower(coalesce(r.proveedor, '')), '[^a-z0-9]', '', 'g'), '')) as pk,
                nullif(ltrim(upper(regexp_replace(coalesce(r.num_recibo, ''), '[^0-9A-Za-z]', '', 'g')), '0'), '') as num, nullif(btrim(r.ruta), '') as ruta
           from recibos r
           left join proveedores_alias pa on pa.alias = lower(btrim(regexp_replace(coalesce(r.proveedor, ''), '[[:space:]]+', ' ', 'g')))
          where r.estado in ('sin_foto', 'leido', 'conciliado') and r.total is not null and round(r.total, 2) > 0
            -- (la fecha sola, además: con la sesión del dueño la base la mira antes que el permiso, que se pregunta recibo a recibo)
            and (r.fecha is null or r.fecha between v_desde and v_hasta)
            and coalesce(r.fecha, fn_fecha_miami(r.creado)) between v_desde and v_hasta
            -- (los 38 días de más son para los de la misma foto o la misma factura: el que no trae ni una ni otra, solo en los días del cargo)
            and (coalesce(r.fecha, fn_fecha_miami(r.creado)) >= v_desde + 38 or btrim(r.ruta) <> '' or r.num_recibo is not null)
            and (p_recibo is null or r.id = any (v_ids))
            and lower(btrim(coalesce(r.metodo_pago, ''))) not in ('efectivo', 'cuenta_proveedor'))
  select array_agg(y.cl), array_agg(y.gk), array_agg(y.id), array_agg(y.total), sum(2::float8 ^ least(y.n, 20) / y.n)
    into v_cl, v_gk, v_id, v_tot, v_man
    from (select z.*, count(*) over w as n, sum(z.total) over w as suma, bool_or(z.id = p_recibo) over w as con_ese
            from (select 1 as cl, 'p|' || g.ruta as gk, g.id, g.total from r0 g where g.ruta is not null
                  union all
                  select 2, 'f|' || g.pk || '|' || g.num, g.id, g.total from r0 g where g.pk is not null and length(g.num) >= 3
                  union all
                  select 3, 'd|' || g.pk || '|' || g.fecha, g.id, g.total from r0 g where g.pk is not null and g.fecha >= v_desde + 38) z
          window w as (partition by z.gk)) y
   where y.n >= 2 and y.suma >= v_menor and (p_recibo is null or y.con_ese);
  if v_id is null then
    return;
  end if;
  -- Y LO QUE ESOS PUEDEN SUMAR, si son pocos: si no es el monto de ningún cargo, también se acaba; y si lo es, solo hacen falta los
  -- cargos de esos montos. Con muchos (más de 4,096 maneras) no se cuenta aquí: se miran todos
  if v_man <= 4096 then
    with recursive x as materialized (
           select t.gk, t.total, row_number() over (partition by t.gk) as n from unnest(v_gk, v_tot) t(gk, total)),
         s (gk, ult, van, suma) as (
           select x.gk, x.n, 1, x.total from x
           union all
           select s.gk, x.n, s.van + 1, s.suma + x.total from s join x on x.gk = s.gk and x.n > s.ult)
    select array_agg(distinct s.suma) into v_mont from s where s.van >= 2 and s.suma = any (v_mont);
    if v_mont is null then
      return;
    end if;
  else
    v_mont := null;
  end if;
  return query
  with recursive
  -- 1. LOS CARGOS: pendientes, o registrados a mano sin ningún gasto enlazado; cada uno con su ventana (sus días, su cuenta, y los gastos
  --    de los que el dueño ya dijo que no lo suman: dijo_no; dijo_uno, además, los que descartó uno a uno). Dos cargos con la misma ventana miran los mismos gastos: se cuentan una vez
  car as materialized (
    select c.*, dense_rank() over (order by c.cuenta, c.desde, c.fecha, c.dijo_no) as w
      from (select m.id, m.cuenta, m.fecha, -m.monto as total, k.tipo, case when m.estado = 'casado' then m.asiento_id end as reg,
                   case when m.fecha_transaccion is not null then least(m.fecha_transaccion, m.fecha) - 3 else m.fecha - 7 end as desde,
                   coalesce((select array_agg(n.recibo_id order by n.recibo_id) from puente_en_banco n
                              where n.movimiento_id = m.id and n.origen = 'no' and n.suelto_el is null
                                and exists (select 1 from puente_en_banco o where o.movimiento_id = n.movimiento_id and o.origen = 'no' and o.suelto_el is null
                                                                              and o.creado_el = n.creado_el and o.motivo is not distinct from n.motivo and o.recibo_id <> n.recibo_id)), '{}') as dijo_no,
                   coalesce((select array_agg(n.recibo_id) from puente_en_banco n
                              where n.movimiento_id = m.id and n.origen = 'no' and n.suelto_el is null), '{}') as dijo_uno
              from movimientos_banco m
              join cuentas k on k.codigo = m.cuenta
             where m.monto < 0 and m.fecha >= v_corte and (p_movimientos is null or m.id = any (p_movimientos))
               and (v_mont is null or -m.monto = any (v_mont))
               and (p_recibo is null or -m.monto > v_t and m.fecha between v_f - 3 and v_hasta)
               and case when m.estado = 'pendiente' then p_registrados is distinct from true and not (m.posible_duplicado_de is not null and m.duplicado is null)
                        when m.estado = 'casado' and m.casado_clase = 'clasificado' then p_registrados is distinct from false
                             and exists (select 1 from asientos a where a.id = m.asiento_id and not (a.procedencia ? 'recibos_sin_foto')
                                            and a.camino not in ('reverso', 'reverso_automatico')
                                            and not exists (select 1 from asientos x where x.reversa_a = a.id and x.camino = 'reverso'))
                             and not exists (select 1 from puente_en_banco u where u.asiento_id = m.asiento_id and u.suelto_el is null and u.origen <> 'no')
                        else false end) c),
  ven as materialized (select c.w, c.cuenta, c.tipo, c.desde, c.fecha as hasta, c.dijo_no, min(c.total) as menor, max(c.total) as mayor from car c group by 1, 2, 3, 4, 5, 6),
  -- 2. LOS GASTOS QUE COMPARTEN ALGO, los que tienen obra y cuenta
  g0 as materialized (
    select r.id, round(r.total, 2) as total, coalesce(r.fecha, fn_fecha_miami(r.creado)) as fecha, btrim(r.proyecto_id) as proyecto_id,
           p.nombre as obra, nullif(btrim(r.co), '') as co, mc.cuenta, nullif(btrim(r.proveedor), '') as proveedor,
           nullif(btrim(r.num_recibo), '') as num,   -- (como está escrito: para enseñarlo)
           lower(btrim(coalesce(r.metodo_pago, ''))) as metodo, nullif(btrim(r.ultimos4), '') is not null as dice_u4,
           nullif(right(regexp_replace(coalesce(r.ultimos4, ''), '[^0-9]', '', 'g'), 4), '') as u4, r.estado <> 'sin_foto' as foto, r.contabilizado_en,
           left(nullif(btrim(regexp_replace(coalesce(r.notas, ''), '[[:space:]]+', ' ', 'g')), ''), 40) as nota
      from recibos r
      join proyectos p on p.id = btrim(r.proyecto_id)
      join mapeo_categoria_recibo mc on mc.categoria = lower(btrim(regexp_replace(coalesce(r.categoria, ''), '[[:space:]]+', ' ', 'g')))
      join cuentas kc on kc.codigo = mc.cuenta
     where r.id = any (v_id)
       and lower(btrim(r.proyecto_id)) not in ('sin_asignar', 'sin asignar')
       and kc.activa and kc.imputable
       and (kc.tipo in ('costo', 'gasto', 'otro_gasto') or (kc.tipo = 'activo' and kc.codigo ~ '^1[3-6]'))),
  k0 as materialized (
    select y.* from (select z.*, count(*) over (partition by z.gk) as n from unnest(v_cl, v_gk, v_id) z(cl, gk, id) where z.id in (select g.id from g0 g)) y
     where y.n >= 2),
  fp as materialized (select f.* from fn_puentes_factura_partes() f),
  -- 3. LOS QUE ESTÁN SUELTOS (se mira ANTES de contar cuántos son): ni enlazados, ni casados, ni descartados por c3, ni una parte de una
  --    factura que ya entró entera (o al revés). Con las cuentas en que caben: la de su tarjeta, y la de su línea si ya está en el libro
  lib as materialized (
    select g.*,
           case when g.dice_u4 then array(select t.cuenta from tarjetas t where t.ultimos4 = g.u4 and t.activa) end as ctas,
           case when g.metodo = 'credito' then 'pasivo' when g.metodo in ('debito', 'zelle') then 'activo' end as tp,
           (select coalesce(array_agg(l.cuenta) filter (where l.monto = -g.total), '{}') from asientos a join asiento_lineas l on l.asiento_id = a.id
             where a.id = g.contabilizado_en and a.camino not in ('reverso', 'reverso_automatico')
               and not exists (select 1 from asientos x where x.reversa_a = a.id and x.camino = 'reverso') having count(*) > 0) as en
      from g0 g
     where g.id in (select k.id from k0 k)
       -- (cada pregunta, por su indice y para ese gasto: en un «case» no se convierte en un cruce con toda la tabla)
       and case when exists (select 1 from asientos a
                              where a.procedencia ? 'recibos_sin_foto'
                                and (a.procedencia->'recibos_sin_foto') @> jsonb_build_array(jsonb_build_object('recibo', g.id))
                                and a.origen_tabla = 'movimientos_banco' and a.camino not in ('reverso', 'reverso_automatico')
                                and not exists (select 1 from asientos x where x.reversa_a = a.id and x.camino = 'reverso')) then false
                when exists (select 1 from puente_en_banco u join asientos a on a.id = u.asiento_id
                              where u.recibo_id = g.id and u.suelto_el is null and u.origen <> 'no'
                                and a.camino not in ('reverso', 'reverso_automatico')
                                and not exists (select 1 from asientos x where x.reversa_a = a.id and x.camino = 'reverso')) then false
                when exists (select 1 from asientos a
                              where a.origen_tabla = 'recibos' and a.origen_id = g.id::text
                                and exists (select 1 from banco_casado_lineas bl where bl.asiento_id = a.id and bl.vigente)) then false
                when exists (select 1 from puente_documentos d
                              where d.tabla = 'recibos' and d.documento_id = g.id::text
                                and (d.estado = 'no_aplica' or d.codigo in ('duplicado', 'en_apertura', 'en_banco_cambio', 'fecha_antes_del_corte'))
                                -- (el plan de c3 pregunta por el recibo que está mirando: su fila es la de ANTES. Uno des-anulado, o el que
                                -- esperaba como repetido de otro que se anuló, decía aún «no aplica», y entraba por encima del cargo)
                                and not (g.id is not distinct from p_recibo and p_registrados is true)) then false
                when exists (select 1 from fp where fp.parte = g.id and fp.entero_dentro or fp.entero = g.id and fp.parte_dentro) then false
                else true end),
  -- 4. LOS QUE CABEN EN CADA VENTANA, por lo que los junta: sus días (con la misma foto o la misma factura, hasta 38 más atrás: la
  --    ferretería que cobra al despachar), su tarjeta o su forma de pago, y sin un «no» del dueño. De 2 a 20, y que lleguen al cargo
  gru as materialized (
    select v.w, k.gk, k.cl, array_agg(g.id order by g.id) as todos, sum(g.total) as suma, v.menor, v.mayor
      from ven v
      cross join lateral generate_series(v.desde - 38, v.hasta + 3, interval '1 day') d(dia)
      join lib g on g.fecha = d.dia::date
      join k0 k on k.id = g.id
     where (k.cl <= 2 or g.fecha >= v.desde)
       and (g.en is null or v.cuenta = any (g.en))
       and case when g.ctas is not null then v.cuenta = any (g.ctas) when g.tp is not null then v.tipo = g.tp else true end
       and g.id <> all (v.dijo_no)
     group by v.w, k.gk, k.cl, v.menor, v.mayor
    having count(*) between 2 and 20 and sum(g.total) >= v.menor),
  jue as materialized (
    select row_number() over () as j, x.todos, x.menor, x.mayor from (select u.todos, min(u.menor) as menor, max(u.mayor) as mayor from gru u group by u.todos) x),
  jn as materialized (
    select j.j, j.mayor, cardinality(j.todos) as nn, t.n as rn, g.id, g.total
      from jue j cross join lateral unnest(j.todos) with ordinality t(id, n) join lib g on g.id = t.id),
  -- 5. LAS SUMAS: con hasta 8 gastos, cada combinación de 2 o más (247 como mucho); con más, solo todos juntos
  sub (j, nn, mayor, ult, ids, suma) as (
    select x.j, x.nn, x.mayor, x.rn, array[x.id], x.total from jn x where x.nn <= 8 and x.total < x.mayor
    union all
    select s.j, s.nn, s.mayor, x.rn, s.ids || x.id, s.suma + x.total from sub s join jn x on x.j = s.j and x.rn > s.ult and s.suma + x.total <= s.mayor),
  comb as materialized (
    select s.j, s.ids, s.suma from sub s where cardinality(s.ids) >= 2
    union all
    select x.j, array_agg(x.id order by x.id), sum(x.total) from jn x where x.nn > 8 group by x.j),
  -- 6. CADA CARGO CON SU SUMA (la misma combinación por dos caminos —la factura y el día— es una sola: con la clase más fuerte)
  bien as materialized (
    select c.id, b.ids, min(u.cl) as cl,
           -- (¿son todos los que caben? Sin contar el otro lado de una factura entera y sus partes)
           bool_or(cardinality(b.ids) + (select count(*) from unnest(u.todos) t(id)
                                          where t.id <> all (b.ids)
                                            and exists (select 1 from fp where fp.entero = t.id and fp.parte = any (b.ids) or fp.parte = t.id and fp.entero = any (b.ids)))
                   = cardinality(u.todos)) as ent
      from car c
      join gru u on u.w = c.w
      join jue j on j.todos = u.todos
      join comb b on b.j = j.j and b.suma = c.total
     where (p_recibo is null or p_recibo = any (b.ids))
       and not exists (select 1 from fp where fp.entero = any (b.ids) and fp.parte = any (b.ids))
     group by c.id, b.ids),
  fin as materialized (
    select c.*, b.ids, b.cl, b.ent,
           -- (y si esos gastos son las partes de una factura que también está anotada entera: cuál es la entera)
           (select e.entero from (select f.entero, array_agg(f.parte order by f.parte) as ps from fp f group by f.entero) e where e.ps = b.ids limit 1) as entero
      from bien b join car c on c.id = b.id)
  select c.id, c.reg,
         (select jsonb_agg(jsonb_strip_nulls(jsonb_build_object('recibo', g.id, 'fecha', g.fecha, 'total', g.total, 'proyecto_id', g.proyecto_id,
                                                                'obra', g.obra, 'co', g.co, 'cuenta', g.cuenta, 'proveedor', g.proveedor,
                                                                'num', g.num, 'nota', g.nota, 'foto', case when g.foto then true end,
                                                                'libro', case when g.en is not null then true end)) order by g.id)
            from lib g where g.id = any (c.ids)),
         (array['foto', 'factura', 'dia'])[c.cl], c.ent,
         exists (select 1 from lib g where g.id = any (c.ids) and g.fecha < c.desde),
         -- (OTRO CARGO de ese mismo monto, a 10 días o menos y en CUALQUIER cuenta en que esos gastos quepan, pendiente o registrado a
         -- mano sin ellos: pueden ser de aquel)
         exists (select 1 from movimientos_banco o join cuentas ko on ko.codigo = o.cuenta
                  where o.id <> c.id and o.monto = -c.total and o.fecha between c.fecha - 10 and c.fecha + 10
                    and (o.estado = 'pendiente'
                         or o.estado = 'casado' and o.casado_clase = 'clasificado'
                            and exists (select 1 from asientos a where a.id = o.asiento_id and not (a.procedencia ? 'recibos_sin_foto'))
                            and not exists (select 1 from puente_en_banco u where u.asiento_id = o.asiento_id and u.suelto_el is null and u.origen <> 'no'))
                    and not exists (select 1 from lib g
                                     where g.id = any (c.ids)
                                       and (not (g.fecha between (case when o.fecha_transaccion is not null then least(o.fecha_transaccion, o.fecha) - 3 else o.fecha - 7 end)
                                                                 - case when c.cl <= 2 then 38 else 0 end and o.fecha + 3)
                                            or not (g.en is null or o.cuenta = any (g.en))
                                            or not case when g.ctas is not null then o.cuenta = any (g.ctas) when g.tp is not null then ko.tipo = g.tp else true end
                                            or exists (select 1 from puente_en_banco n join puente_en_banco n2 on n2.movimiento_id = n.movimiento_id and n2.origen = 'no'
                                                                                             and n2.suelto_el is null and n2.creado_el = n.creado_el and n2.motivo is not distinct from n.motivo
                                                                                             and n2.recibo_id <> n.recibo_id
                                                        where n.recibo_id = g.id and n.movimiento_id = o.id and n.origen = 'no' and n.suelto_el is null)))),
         c.entero
    from fin c
   where -- (y el gasto EXACTO manda, aunque le falte la obra: con uno solo de ese monto, suelto, que quepa, la pregunta es la de siempre.
         -- Salvo que sea la factura entera de esas mismas partes: entonces la pregunta es «la entera o sus partes»)
         not exists (
           select 1 from recibos r
            where round(r.total, 2) = c.total and coalesce(r.fecha, fn_fecha_miami(r.creado)) between c.desde and c.fecha + 3
              and r.id is distinct from c.entero and r.id <> all (c.dijo_uno)
              and r.estado in ('sin_foto', 'leido', 'conciliado') and lower(btrim(coalesce(r.metodo_pago, ''))) not in ('efectivo', 'cuenta_proveedor')
              and case when nullif(btrim(r.ultimos4), '') is not null
                       then exists (select 1 from tarjetas t where t.ultimos4 = right(regexp_replace(r.ultimos4, '[^0-9]', '', 'g'), 4) and t.activa and t.cuenta = c.cuenta)
                       when lower(btrim(coalesce(r.metodo_pago, ''))) = 'credito' then c.tipo = 'pasivo'
                       when lower(btrim(coalesce(r.metodo_pago, ''))) in ('debito', 'zelle') then c.tipo = 'activo'
                       else true end
              and not exists (select 1 from puente_documentos d where d.tabla = 'recibos' and d.documento_id = r.id::text
                                                                        -- (ni la factura entera que espera porque ya está por partes)
                                                                        and (d.estado = 'no_aplica' or d.codigo = 'duplicado'))
              and not exists (select 1 from asientos a join banco_casado_lineas bl on bl.asiento_id = a.id and bl.vigente
                               where a.origen_tabla = 'recibos' and a.origen_id = r.id::text))
     -- (y si CADA gasto tiene su propio cargo pendiente por su monto, no es una suma: es cada uno con el suyo)
     and exists (select 1 from lib g
                  where g.id = any (c.ids)
                    and not exists (select 1 from movimientos_banco o join cuentas ko on ko.codigo = o.cuenta
                                     where o.estado = 'pendiente' and o.monto = -g.total and o.id <> c.id
                                       and (g.en is null or o.cuenta = any (g.en))
                                       and case when g.ctas is not null then o.cuenta = any (g.ctas) when g.tp is not null then ko.tipo = g.tp else true end
                                       and g.fecha between (case when o.fecha_transaccion is not null then least(o.fecha_transaccion, o.fecha) - 3
                                                                 else o.fecha - 7 end) and o.fecha + 3))
   order by c.fecha, c.id, c.ids;
end $$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_suma(uuid[], bigint, boolean) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_suma(uuid[], bigint, boolean) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_suma(uuid[], bigint, boolean) is 'c17: LA REGLA DE LA SUMA (C-F47): cada cargo del banco, pendiente o ya registrado a mano, cuyo monto es la suma exacta de 2 o más gastos de Operaciones de la misma foto, o del mismo proveedor y la misma factura o el mismo día, con sus partes. Solo lee.';
$mx_l24$;

  v_paso := 'fn_bandeja_suma_parte(jsonb)';
  execute $mx_l24$
create or replace function public.fn_bandeja_suma_parte(p_parte jsonb) returns text
language sql stable
set search_path = public, pg_temp
as $$
  select fn_bandeja_usd((p_parte->>'total')::numeric)
         || case when exists (select 1 from cuentas k where k.codigo = p_parte->>'cuenta' and k.regla_obra = 'prohibida')
                 then ' de «' || fn_bandeja_cuenta_llana(p_parte->>'cuenta') || '»' else ' a ' || coalesce(p_parte->>'obra', 'su obra') end
$$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_suma_parte(jsonb) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_suma_parte(jsonb) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_suma_parte(jsonb) is 'c17: un gasto de una suma (C-F47) en una frase corta: su monto y su obra, o su cuenta si no lleva obra. Solo lee.';
$mx_l24$;

  v_paso := 'fn_bandeja_suma_huella(jsonb)';
  execute $mx_l24$
create or replace function public.fn_bandeja_suma_huella(p_partes jsonb) returns text
language sql immutable
set search_path = public, pg_temp
as $$
  select left(md5(jsonb_agg(jsonb_build_array(y->>'recibo', y->>'total', y->>'proyecto_id', y->>'co', y->>'cuenta') order by (y->>'recibo')::bigint)::text), 12)
    from jsonb_array_elements(p_partes) y
$$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_suma_huella(jsonb) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_suma_huella(jsonb) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_suma_huella(jsonb) is 'c17: la huella de los gastos de una suma tal como se enseñaron (C-F47). Solo mira lo que le dan.';
$mx_l24$;

  v_paso := 'fn_bandeja_otros_recibos(uuid)';
  execute $mx_l24$
create or replace function public.fn_bandeja_otros_recibos(p_movimiento uuid) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  m movimientos_banco;
begin
  select * into m from movimientos_banco where id = p_movimiento;
  if not found or m.monto >= 0 then
    return '[]'::jsonb;
  end if;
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
       and (abs(l.monto - m.monto) <= 0.12 * greatest(abs(l.monto), abs(m.monto)) or fn_bandeja_misma_tienda(x.proveedor, m.desc_norm))), '[]'::jsonb);
end $$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_otros_recibos(uuid) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_otros_recibos(uuid) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_otros_recibos(uuid) is 'c17: los recibos con foto de esa tienda (o parecidos), con otro total, que esperan su cargo en los días de este: lo que la puerta del banco nombraría al registrar una suma (C-F47). Solo lee.';
$mx_l24$;

  v_paso := 'fn_bandeja_otros_llano(jsonb,jsonb)';
  execute $mx_l24$
create or replace function public.fn_bandeja_otros_llano(p_otros jsonb, p_menos jsonb) returns text
language sql immutable
set search_path = public, pg_temp
as $$
  select format('%s (%s%s)', case when count(*) = 1 then 'otro recibo' else 'otros ' || count(*) || ' recibos' end
                             || case count(*) filter (where t.o ? 'parecido')
                                  when 0 then case when count(*) = 1 then ' que puede ser' else ' que pueden ser' end || ' de esa tienda, con otro total'
                                  when count(*) then ' con un total parecido'
                                  else ' de esos días, con otro total' end,
                string_agg(format('%s%s del %s', coalesce('«' || left(t.o->>'proveedor', 40) || '», ', ''), fn_bandeja_usd((t.o->>'total')::numeric), fn_bandeja_dia((t.o->>'fecha')::date)),
                           '; ' order by t.n) filter (where t.n <= 3), case when count(*) > 3 then '; y más' else '' end)
    from (select z.o, row_number() over (order by z.i) as n from jsonb_array_elements(p_otros) with ordinality z(o, i)
           where not (z.o ? 'callado') and not (coalesce(p_menos, '[]'::jsonb) @> jsonb_build_array(z.o->'recibo'))) t
  having count(*) > 0
$$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_otros_llano(jsonb, jsonb) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_otros_llano(jsonb, jsonb) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_otros_llano(jsonb, jsonb) is 'c17: cómo se dicen los otros recibos de esa tienda, o con un total parecido (fn_bandeja_otros_recibos), quitando los que ya se enseñan. Solo mira lo que le dan.';
$mx_l24$;

  v_paso := 'fn_bandeja_recibo_con_cargo(bigint)';
  execute $mx_l24$
create or replace function public.fn_bandeja_recibo_con_cargo(p_recibo bigint) returns boolean
language sql stable
set search_path = public, pg_temp
as $$
  select exists (select 1 from asientos a
                  where a.procedencia ? 'recibos_sin_foto' and (a.procedencia->'recibos_sin_foto') @> jsonb_build_array(jsonb_build_object('recibo', p_recibo))
                    and a.origen_tabla = 'movimientos_banco' and a.camino not in ('reverso', 'reverso_automatico')
                    and not exists (select 1 from asientos x where x.reversa_a = a.id and x.camino = 'reverso'))
         or exists (select 1 from puente_en_banco u join asientos a on a.id = u.asiento_id
                     where u.recibo_id = p_recibo and u.suelto_el is null and u.origen <> 'no' and a.camino not in ('reverso', 'reverso_automatico')
                       and not exists (select 1 from asientos x where x.reversa_a = a.id and x.camino = 'reverso'))
         or exists (select 1 from asientos a join banco_casado_lineas bl on bl.asiento_id = a.id and bl.vigente
                     where a.origen_tabla = 'recibos' and a.origen_id = p_recibo::text)
$$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_recibo_con_cargo(bigint) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_recibo_con_cargo(bigint) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_recibo_con_cargo(bigint) is 'c17: ¿este recibo ya tiene su cargo del banco (registrado con él, unido o casado)? Solo lee.';
$mx_l24$;

  v_paso := 'fn_bandeja_factura_cargo(jsonb,uuid)';
  execute $mx_l24$
create or replace function public.fn_bandeja_factura_cargo(p_fac jsonb, p_movimiento uuid default null)
returns table (entero bigint, movimiento uuid, fecha date, estado text, total numeric, recibos bigint[], gastos text, num text, tienda text)
language plpgsql stable
set search_path = public, pg_temp
as $$
#variable_conflict use_column
begin
  if coalesce(p_fac, '[]'::jsonb) = '[]'::jsonb then
    return;
  end if;
  return query
  with f as (select z.entero, array_prepend(z.entero, array_agg(z.parte order by z.parte)) as ids from jsonb_to_recordset(p_fac) z(entero bigint, parte bigint) group by z.entero),
       g as materialized (
         select f.entero, f.ids, k.n, r.id, round(r.total, 2) as total, coalesce(r.fecha, fn_fecha_miami(r.creado)) as fecha, r.num_recibo, r.proveedor,
                lower(btrim(coalesce(r.metodo_pago, ''))) as metodo, nullif(btrim(r.ultimos4), '') is not null as dice_u4,
                right(regexp_replace(coalesce(r.ultimos4, ''), '[^0-9]', '', 'g'), 4) as u4,
                fn_bandeja_suma_parte(jsonb_build_object('total', r.total, 'cuenta', mc.cuenta, 'obra', p.nombre)) as frase
           from f cross join lateral unnest(f.ids) with ordinality k(id, n) join recibos r on r.id = k.id
           left join proyectos p on p.id = btrim(r.proyecto_id)
           left join mapeo_categoria_recibo mc on mc.categoria = lower(btrim(regexp_replace(coalesce(r.categoria, ''), '[[:space:]]+', ' ', 'g')))),
       t as (
         select g.entero, g.ids, sum(g.total) as total, min(g.fecha) as desde, max(g.fecha) as hasta, bool_or(g.metodo in ('efectivo', 'cuenta_proveedor')) as fuera,
                max(btrim(g.num_recibo)) filter (where g.n = 1) as num,
                max(btrim(regexp_replace(g.proveedor, '\s+', ' ', 'g'))) filter (where g.n = 1) as tienda,
                string_agg(case when g.n = 1 then '' when g.n = least(cardinality(g.ids), 5) then ' y ' else ', ' end
                           || case when g.n = 5 and cardinality(g.ids) > 5 then (cardinality(g.ids) - 4) || ' más' else g.frase end, '' order by g.n) filter (where g.n <= 5) as gastos
           from g group by g.entero, g.ids)
  select t.entero, m.id, m.fecha, m.estado, t.total, t.ids, t.gastos, left(t.num, 40), left(t.tienda, 60)
    from t join movimientos_banco m on m.monto = -t.total join cuentas k on k.codigo = m.cuenta
   where not t.fuera and (p_movimiento is null or m.id = p_movimiento)
     and t.hasta <= m.fecha + 3 and t.desde >= (case when m.fecha_transaccion is not null then least(m.fecha_transaccion, m.fecha) - 3 else m.fecha - 7 end) - 38
     and (m.estado = 'pendiente' and not (m.posible_duplicado_de is not null and m.duplicado is null)
          or m.estado = 'casado' and m.casado_clase = 'clasificado'
             and exists (select 1 from asientos a where a.id = m.asiento_id and not (a.procedencia ? 'recibos_sin_foto'))
             and not exists (select 1 from puente_en_banco u where u.asiento_id = m.asiento_id and u.suelto_el is null and u.origen <> 'no'))
     and not exists (select 1 from g
                      where g.entero = t.entero
                        and (case when g.dice_u4 then not exists (select 1 from tarjetas c where c.ultimos4 = g.u4 and c.activa and c.cuenta = m.cuenta)
                                  when g.metodo = 'credito' then k.tipo <> 'pasivo' when g.metodo in ('debito', 'zelle') then k.tipo <> 'activo' else false end
                             or fn_bandeja_recibo_con_cargo(g.id)))
     and (select count(*) from puente_en_banco n where n.movimiento_id = m.id and n.origen = 'no' and n.suelto_el is null and n.recibo_id = any (t.ids)) < 2
   order by m.fecha, m.id;
end $$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_factura_cargo(jsonb, uuid) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_factura_cargo(jsonb, uuid) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_factura_cargo(jsonb, uuid) is 'c17: (C-F47) el cargo del banco que es justo la suma de TODOS los gastos de una factura que parece anotada entera y por partes: orienta para preguntar si son gastos distintos. Solo lee.';
$mx_l24$;

  v_paso := 'fn_bandeja_suma_maneras(jsonb,text)';
  execute $mx_l24$
create or replace function public.fn_bandeja_suma_maneras(p_sumas jsonb, p_desc_norm text default null)
returns table(n int, k int, van int, partes jsonb, boton text, todos jsonb, suman int, tiendas text[], otras text)
language sql stable
set search_path = public, pg_temp
as $$
  -- n: su lugar en p_sumas; k: el que se enseña; van: cuántas quedan; todos: los gastos de todas las de esas tiendas; suman: cuántas eran antes
  -- de juntar las iguales; tiendas: sus nombres; otras: las tiendas que se callan porque el banco no las nombra
  with t as materialized (
         select g.g, g.n::int as n, nullif(left(g.g->0->>'proveedor', 40), '') as tienda, regexp_replace(lower(coalesce(g.g->0->>'proveedor', '')), '[^a-z0-9]', '', 'g') as tk,
                (select jsonb_agg(c.c order by c.c::text)
                   from (select jsonb_build_array(y->>'total', case when ko.regla_obra <> 'prohibida' then y->>'proyecto_id' end, case when ko.regla_obra <> 'prohibida' then y->>'co' end,
                                                  y->>'cuenta', y->>'fecha', y->>'foto', y ? 'libro') as c
                           from jsonb_array_elements(g.g) y left join cuentas ko on ko.codigo = y->>'cuenta') c) as que
           from jsonb_array_elements(p_sumas) with ordinality g(g, n)),
       nom as materialized (
         select x.tk, x.tienda, x.cuantas > 1 and p_desc_norm is not null and fn_bandeja_recibo_nombra(x.tienda, p_desc_norm) as si
           from (select d.*, count(*) over () as cuantas from (select distinct on (t.tk) t.tk, t.tienda from t order by t.tk, t.n) d) x),
       v as materialized (select t.* from t join nom on nom.tk = t.tk where nom.si or not exists (select 1 from nom n2 where n2.si)),
       u as (select distinct on (v.tk, v.que) v.* from v order by v.tk, v.que, v.n),
       b as (select u.*,
                    (select string_agg(fn_bandeja_suma_parte(y), ' y ' order by i) filter (where i <= 3)
                            || case when count(*) > 3 then format(' y %s más', count(*) - 3) else '' end
                       from jsonb_array_elements(u.g) with ordinality q(y, i)) as corto,
                    (select string_agg(fn_bandeja_suma_parte(y) || format(' (%s)', concat_ws(', ', fn_bandeja_co(y->>'co'), fn_bandeja_dia((y->>'fecha')::date), '«' || left(y->>'nota', 24) || '»')), ' y ' order by i)
                       from jsonb_array_elements(u.g) with ordinality q(y, i)) as medio,
                    (select string_agg(fn_bandeja_suma_parte(y) || format(' (%s)', concat_ws(', ', fn_bandeja_co(y->>'co'), fn_bandeja_dia((y->>'fecha')::date), '«' || left(y->>'nota', 24) || '»', 'gasto ' || (y->>'recibo'))), ' y ' order by i)
                       from jsonb_array_elements(u.g) with ordinality q(y, i)) as largo
               from u),
       f as (select b.*, case when count(*) over (partition by b.tk, b.corto) = 1 then b.corto when count(*) over (partition by b.tk, b.medio) = 1 then b.medio else b.largo end as bot from b)
  select f.n, (row_number() over (order by f.n))::int, (count(*) over ())::int, f.g,
         case when (select count(distinct v.tk) from v) > 1 then coalesce('«' || f.tienda || '»', 'Sin tienda') || ': ' else '' end || f.bot,
         (select jsonb_agg(distinct y->'recibo') from v cross join lateral jsonb_array_elements(v.g) y), (select count(*)::int from v),
         (select array_agg(d.tienda order by d.n) from (select distinct on (v.tk) v.tienda, v.n from v order by v.tk, v.n) d),
         (select string_agg(coalesce('«' || nom.tienda || '»', 'una tienda que no dicen'), ' y ' order by nom.tienda) from nom where not nom.si and exists (select 1 from nom n2 where n2.si))
    from f order by f.n
$$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_suma_maneras(jsonb, text) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_suma_maneras(jsonb, text) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_suma_maneras(jsonb, text) is 'c17: las maneras de sumar un cargo con sus gastos (C-F47) tal como se enseñan: sin repetir las que dejan lo mismo en el libro, con botones que no se repiten, y solo las de la tienda que el banco nombra si las hay de varias. Solo lee.';
$mx_l24$;

  v_paso := 'fn_bandeja_suma_lineas(text,jsonb)';
  execute $mx_l24$
create or replace function public.fn_bandeja_suma_lineas(p_cuenta text, p_recibos jsonb) returns jsonb
language sql stable
set search_path = public, pg_temp
as $$
  -- (C-F47) si TODOS esos gastos ya están en el libro, cada uno con su línea libre en la cuenta del cargo: esas líneas. Si falta uno, nulo
  select case when count(*) = jsonb_array_length(p_recibos) then jsonb_agg(jsonb_build_object('asiento_id', l.asiento_id, 'orden', l.orden) order by r.id) end
    from recibos r
    join asiento_lineas l on l.asiento_id = r.contabilizado_en and l.cuenta = p_cuenta and l.monto = -round(r.total, 2)
   where to_jsonb(r.id) in (select t.a from jsonb_array_elements(p_recibos) t(a))
     and not exists (select 1 from banco_casado_lineas bl where bl.asiento_id = l.asiento_id and bl.orden = l.orden and bl.vigente)
$$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_suma_lineas(text, jsonb) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_suma_lineas(text, jsonb) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_suma_lineas(text, jsonb) is 'c17: las líneas del libro de unos gastos de Operaciones, si todos están ya en él y ninguno tiene su cargo (C-F47); si falta uno, nulo. Solo lee.';
$mx_l24$;

  v_paso := 'fn_bandeja_sin_foto_lote(uuid)';
  execute $mx_l24$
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
                              then (a.procedencia->>'fecha_documento')::date end, a.fecha_contable) as fdoc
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
                    and (abs(b.monto - x.monto) <= 0.12 * greatest(abs(b.monto), abs(x.monto)) or fn_bandeja_misma_tienda(rb.proveedor, x.desc_norm))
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
                        case when s.mov_ftx is not null then least(s.mov_ftx, s.mov_fecha) - 3 else s.mov_fecha - 7 end as desde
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
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_sin_foto_lote(uuid) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_sin_foto_lote(uuid) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_sin_foto_lote(uuid) is 'c17: (C-F43, 23-dic) la regla del gasto de Operaciones sin foto, calculada UNA vez para todos los cargos pendientes (o para uno, con los gastos de sus días): {cargos: {id del cargo: sus gastos que cuadran, unico, por}, cerca: [los gastos sin foto sin cargo, con lo que hace falta para decir si se parecen a uno]}. La pide fn_bandeja_leer una vez por llamada, y fn_bandeja_sin_foto para un cargo; lo de cada cargo lo saca fn_bandeja_sin_foto_de. Solo lee. (C-F47) Y sumas: los cargos que son la suma de varios gastos (fn_bandeja_suma), que nunca entran solos; y facturas: las anotadas enteras y además por partes (fn_puentes_factura_partes).';
$mx_l24$;

  v_paso := 'fn_bandeja_sin_foto_de(uuid[],jsonb)';
  execute $mx_l24$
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
                  case when mb.fecha_transaccion is not null then least(mb.fecha_transaccion, mb.fecha) - 3 else mb.fecha - 7 end as desde
             from movimientos_banco mb
             left join cuentas k on k.codigo = mb.cuenta
            where mb.id = any (p_movimientos) and mb.estado = 'pendiente' and mb.monto < 0
              and not (mb.posible_duplicado_de is not null and mb.duplicado is null)
              and mb.propuesta->>'motivo' in ('ticket_en_bandeja', 'sin_ticket')),
         par as materialized (
           select q.*,
                  -- (hace falta el nombre que escribe el banco: otro total —a 12 % o menos— que no es de la tarjeta de esta cuenta, o un
                  -- gasto mayor; nunca lo pagado en efectivo o a la cuenta del proveedor, ni lo de la tarjeta de otra cuenta)
                  (q.estado <> 'anulado' and -q.total <> q.monto
                   and not (q.metodo in ('efectivo', 'cuenta_proveedor') or (q.u4raw is not null and not q.por_tarjeta))
                   and not (q.casi and q.por_tarjeta) and (q.casi or q.total > abs(q.monto)) and q.pal <> '') as pide_nombre
             from (select c.id as mov, c.monto, c.desc_norm, c.tipo, x.*,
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
                    when p.casi and p.por_tarjeta then 'otro_total'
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
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_sin_foto_de(uuid[], jsonb) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_sin_foto_de(uuid[], jsonb) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_sin_foto_de(uuid[], jsonb) is 'c17: (C-F43, 23-dic) lo de UNOS cargos dentro de un lote de la regla (fn_bandeja_sin_foto_lote): {id del cargo: {estrictos, unico, por, cerca (lo que se le parece y no se une, con su razón)}}, solo de los que tienen algo. No lee los gastos otra vez: es lo que la tarjeta enseña; lo que se registra lo mira la validación en el momento. (C-F47) Con sumas, sumas_clase y entra_el si varios gastos suman ese cargo.';
$mx_l24$;

  v_paso := 'fn_bandeja_sin_foto_validar(numeric,jsonb,jsonb)';
  execute $mx_l24$
create or replace function public.fn_bandeja_sin_foto_validar(p_monto numeric, p_datos jsonb, p_sf jsonb) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  d        jsonb := case when jsonb_typeof(p_datos) = 'object' then p_datos else '{}'::jsonb end;
  o        jsonb;
  x        jsonb;
  v_falta  text;
  v_texto  text;
  v_cambio boolean := false;
  v_sob    boolean;
begin
  perform fn_bandeja_exigir_dueno();
  -- (C-F47) LOS GASTOS QUE SUMAN EL CARGO: los que la tarjeta enseñó, con lo que dicen AHORA
  if jsonb_typeof(d->'recibos') = 'array' then
    select t.g into x from jsonb_array_elements(coalesce(p_sf->'sumas', '[]'::jsonb)) as t(g)
     where (select jsonb_agg(y->'recibo' order by (y->>'recibo')::bigint) from jsonb_array_elements(t.g) y)
           = (select jsonb_agg(z order by (z#>>'{}')::bigint) from jsonb_array_elements(d->'recibos') z);
    if x is null then
      return jsonb_build_object('datos', '{}'::jsonb, 'cambio', true,
        'falta', 'Esos gastos de Operaciones ya no suman este cargo (cambió alguno, o ya está en el libro con otro cargo). No registré nada: '
                 'mira su tarjeta otra vez.');
    end if;
    o := jsonb_build_object('recibo', x->0->'recibo', 'recibos', d->'recibos',
           'cuenta', case when (select count(distinct y->>'cuenta') from jsonb_array_elements(x) y) = 1 then x->0->>'cuenta' else '' end,
           'partes', (select jsonb_agg(jsonb_strip_nulls(jsonb_build_object('recibo', y->'recibo', 'cuenta', y->'cuenta', 'monto', y->>'total',
                                         'proyecto_id', case when k.regla_obra <> 'prohibida' then y->'proyecto_id' end,
                                         'co', case when k.regla_obra <> 'prohibida' then y->'co' end)) order by n)
                        from jsonb_array_elements(x) with ordinality q(y, n) join cuentas k on k.codigo = y->>'cuenta'));
    if d ? 'partes' and d->'partes' is distinct from o->'partes' then
      return jsonb_build_object('datos', '{}'::jsonb, 'cambio', true,
        'falta', 'Uno de esos gastos cambió en Operaciones después de que abriste esta tarjeta. No registré nada: mírala otra vez.');
    end if;
    select format('Son los %s gastos que anotaste en Operaciones: %s. Suman %s.%s '
                  -- (a su obra van los que la llevan: la gasolina o el almuerzo entran a su cuenta, sin obra, aunque el gasto la diga)
                  || case when bool_and(k.regla_obra <> 'prohibida') then 'Cada uno va a su obra. '
                          when bool_or(k.regla_obra <> 'prohibida') then 'Cada uno va a su cuenta, y a su obra el que la lleva. '
                          else 'Cada uno va a su cuenta, sin obra. ' end
                  -- (los que ya están en el libro por su recibo se quedan donde están: se dice antes de tocar)
                  || case when bool_and(y ? 'libro') then 'Sus recibos ya están en el libro: el cargo queda con ellos y el dinero cuenta una sola vez.'
                          when bool_or(y ? 'libro')
                          then replace(string_agg(fn_bandeja_usd((y->>'total')::numeric), ' y ' order by n) filter (where y ? 'libro'), '%', '%%')
                               || case when count(*) filter (where y ? 'libro') = 1 then ' ya está en el libro con su recibo y se queda como está' else ' ya están en el libro con sus recibos y se quedan como están' end
                               || ': solo registro lo que falta.' || case when bool_and(coalesce((y->>'foto')::boolean, false)) then '' else ' Si después subes la foto que falta, se queda con este registro y no entra otra vez.' end
                          when bool_and(coalesce((y->>'foto')::boolean, false)) then 'Sus fotos ya están: se quedan con este registro y no entran otra vez.'
                          when bool_or(coalesce((y->>'foto')::boolean, false)) then 'Las fotos que ya subiste, y las que faltan cuando las subas, se quedan con este registro y no entran otra vez.'
                          else 'Si después subes sus fotos, se quedan con este registro y no entran otra vez.' end,
                  jsonb_array_length(x),
                  string_agg(format('%s de «%s»%s', fn_bandeja_usd((y->>'total')::numeric), fn_bandeja_cuenta_llana(y->>'cuenta'),
                                    case when k.regla_obra = 'prohibida' then '' else ' a ' || (y->>'obra') || coalesce(' (' || fn_bandeja_co(y->>'co') || ')', '') end),
                             '; ' order by n),
                  fn_bandeja_usd(abs(p_monto)),
                  case when p_sf->>'entra_el' is not null
                       then format(' El mes de este cargo ya está cerrado: en el libro queda con fecha del %s, el primer día abierto.',
                                   fn_bandeja_dia((p_sf->>'entra_el')::date)) else '' end)
      into v_texto
      from jsonb_array_elements(x) with ordinality q(y, n) join cuentas k on k.codigo = y->>'cuenta';
    -- (los otros recibos de esa tienda que la tarjeta o el aviso nombraron: el toque de Edgar, con eso a la vista, ya lo contestó)
    if jsonb_typeof(d->'otros_recibos') = 'array' then
      o := o || jsonb_build_object('otros_recibos', d->'otros_recibos');
    end if;
    return jsonb_build_object('datos', o, 'texto', v_texto);
  end if;
  select t.g into x from jsonb_array_elements(coalesce(p_sf->'estrictos', '[]'::jsonb)) as t(g) where t.g->>'recibo' = (d->>'recibo');
  -- (23-dic, revisión) LA CUENTA DE ESE GASTO NO LLEVA OBRA (la gasolina, un activo): su línea del libro va sin obra y sin CO, y
  -- la frase no los nombra (antes decía «a la obra X (CO Y)», que no es lo que queda escrito)
  v_sob := coalesce((select k.regla_obra = 'prohibida' from cuentas k where k.codigo = x->>'cuenta'), false);
  o := jsonb_build_object('recibo', d->'recibo');
  if p_monto >= 0 then
    v_falta := 'Un gasto de Operaciones se une a un cargo (dinero que salió), no a un depósito.';
  elsif x is null then
    v_falta := 'Ese gasto de Operaciones ya no cuadra con este cargo (cambió su total, su tarjeta, su fecha o su obra, o ya está en el libro).';
    v_cambio := true;
  elsif d ? 'partes' then
    -- (23-dic) con su gasto de Operaciones no se reparte: entra entero, a la obra de ese gasto (antes las partes se ignoraban
    -- sin decirlo)
    v_falta := 'Con su gasto de Operaciones este cargo entra entero, a la obra de ese gasto: no se reparte entre obras. Mira su '
               'tarjeta otra vez.';
    v_cambio := true;
  elsif (d ? 'cuenta' and (d->>'cuenta' is distinct from x->>'cuenta' or d->>'proyecto_id' is distinct from x->>'proyecto_id'
                           or d->>'co' is distinct from x->>'co'))
        or (d ? 'proyecto_id' and d->>'proyecto_id' is distinct from x->>'proyecto_id')
        or (d ? 'co' and d->>'co' is distinct from x->>'co') then
    -- (23-dic) LO QUE SE ENSEÑÓ YA NO ES LO QUE DICE EL GASTO: la pantalla manda la cuenta, la obra y el CO que la tarjeta
    -- enseñaba; si el gasto cambió en Operaciones con la tarjeta ya leída (otra obra, otro CO, otra categoría), no se registra
    -- con lo nuevo sin que Edgar lo vea: se dice, y la tarjeta se lee otra vez (antes entraba a la obra nueva, sin avisar).
    -- (23-dic, cierre) CADA DATO QUE LLEGA SE COMPARA: antes, con el recibo y OTRA obra u OTRO CO pero sin la cuenta, lo que
    -- llegaba se cambiaba por lo del gasto sin decirlo, y se registraba. Con la cuenta llegan los tres (el que falta es «no
    -- tiene»: si el gasto ganó un CO con la tarjeta leída, también se dice); solo con el recibo (la rutina), se toman los del gasto
    v_falta := format('Ese gasto cambió en Operaciones después de que abriste esta tarjeta (ahora dice: «%s»%s). No registré '
                      'nada: mira su tarjeta otra vez.', fn_bandeja_cuenta_llana(x->>'cuenta'),
                      case when v_sob then '' else ', obra ' || coalesce(x->>'obra', '') || coalesce(', ' || fn_bandeja_co(x->>'co'), '') end);
    v_cambio := true;
  else
    o := jsonb_strip_nulls(jsonb_build_object('cuenta', x->>'cuenta', 'proyecto_id', x->>'proyecto_id', 'co', x->>'co', 'recibo', x->'recibo',
                                              'exacto', case when coalesce((p_sf->>'unico')::boolean, false) then true end));
    -- (24-dic) lo que respalda que entre solo, con lo que se registra: el proveedor que el banco nombra (lo mira el cuadre 20)
    if o ? 'exacto' then
      o := o || jsonb_build_object('proveedor', x->>'proveedor');
    end if;
    -- (24-dic) los recibos de esa tienda, con otro total, que la tarjeta nombró: si la puerta del banco pregunta por ellos, el toque
    -- de Edgar ya lo contestó (fn_bandeja_hacer)
    if jsonb_typeof(d->'otros_recibos') = 'array' then
      o := o || jsonb_build_object('otros_recibos', d->'otros_recibos');
    end if;
    -- (24-dic) «EL BANCO PRUEBA EL PAGO» solo se dice si es verdad: el banco nombra a ese proveedor y es una compra
    v_texto := format('Es el gasto que anotaste en Operaciones el %s: %s de «%s»%s.%s %s después subes '
                      'su foto, se queda con este registro y no entra otra vez.', fn_bandeja_dia((x->>'fecha')::date),
                      fn_bandeja_usd(abs(p_monto)), fn_bandeja_cuenta_llana(x->>'cuenta'),
                      case when v_sob then ''
                           else ' a la obra ' || coalesce(x->>'obra', '') || coalesce(' (' || fn_bandeja_co(x->>'co') || ')', '') end,
                      -- (23-dic, revisión) EL MES DEL CARGO YA ESTÁ CERRADO: su registro lleva la fecha del primer día abierto
                      -- (p_sf.entra_el, de la regla). Lo dicen la tarjeta, la confirmación y lo que queda escrito
                      case when p_sf->>'entra_el' is not null
                           then format(' El mes de este cargo ya está cerrado: en el libro queda con fecha del %s, el primer día abierto.',
                                       fn_bandeja_dia((p_sf->>'entra_el')::date))
                           else '' end,
                      case when coalesce((x->>'nombra')::boolean, false) and not (p_sf ? 'no_compra') then 'El banco prueba el pago; si'
                           else 'Si' end);
  end if;
  return jsonb_strip_nulls(jsonb_build_object('datos', o, 'texto', v_texto, 'falta', v_falta, 'cambio', case when v_cambio then true end));
end $$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_sin_foto_validar(numeric, jsonb, jsonb) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_sin_foto_validar(numeric, jsonb, jsonb) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_sin_foto_validar(numeric, jsonb, jsonb) is 'c17: (C-F43, 23-dic) lo que dice la validación de «es ese gasto de Operaciones sin foto» para un cargo, con la regla de ese cargo ya mirada (lo que devuelve fn_bandeja_sin_foto): {datos (cuenta, obra, CO y recibo de ese gasto; exacto), texto, falta, cambio}. La usan fn_bandeja_validar (con la regla del momento) y la tarjeta (con la que ya trae). Solo mira lo que le dan. (C-F47) Con recibos, lo mismo de los varios gastos que suman el cargo.';
$mx_l24$;

  v_paso := 'fn_bandeja_sin_foto_rec(uuid,jsonb)';
  execute $mx_l24$
create or replace function public.fn_bandeja_sin_foto_rec(p_movimiento uuid, p_sf jsonb default null) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  m      movimientos_banco;
  sf     jsonb;
  e      jsonb;
  x      jsonb;
  v      jsonb;
  v_n    int;
  v_mot  text;
  v_usd  text;
  v_lin  text;
  v_raz  text;
  v_el   jsonb;
  v_des  boolean;
  v_suyo boolean;
  v_nom  text;
  v_tie  text;
  v_oid  jsonb;
  v_par  int;
  v_esp  text;
  v_pre  text;
  v_cl    jsonb;
  v_pro   text;
  v_ojo   text;
  v_sus   jsonb;
  v_cla   jsonb;
  v_tod   jsonb;
  v_nob   jsonb;
  v_ent   bigint;
  v_sum   int;
  v_tds   jsonb;
  v_otras text;
begin
  perform fn_bandeja_exigir_dueno();
  select * into m from movimientos_banco where id = p_movimiento;
  if not found or m.estado <> 'pendiente' or m.monto >= 0 then
    return null;
  end if;
  v_mot := coalesce(m.propuesta->>'motivo', 'sin_propuesta');
  if v_mot not in ('ticket_en_bandeja', 'sin_ticket', 'otro_total') then
    return null;
  end if;
  if p_sf is not null then
    -- (con la regla ya calculada para toda la Bandeja: lo de este cargo viene dado; si no hay nada suyo, nada que decir)
    if jsonb_typeof(p_sf) <> 'object' then
      return null;
    end if;
    sf := p_sf;
  else
    sf := fn_bandeja_sin_foto(m.id);
  end if;
  v_n := jsonb_array_length(coalesce(sf->'estrictos', '[]'::jsonb));
  v_usd := fn_bandeja_usd(abs(m.monto));
  -- (C-F47) LA SUMA DE VARIOS GASTOS: ningún gasto cuadra solo, y dos o más del mismo proveedor (la misma factura, o el mismo día)
  -- suman este cargo al centavo. Una combinación: se propone con un toque. Más de una: se pregunta cuál. Nunca entra sola. Y si el que
  -- cuadra solo es la factura ENTERA de esas mismas partes, se pregunta cuál de los dos lados vale
  if jsonb_typeof(sf->'sumas') = 'array' and (v_n = 0 or v_n = 1 and sf->>'por' = 'partes') then
    -- (las que dejan LO MISMO en el libro son una sola manera, y dos botones no pueden decir lo mismo: fn_bandeja_suma_maneras)
    -- (y cada una lleva apuntados los otros recibos de esa tienda que la puerta del banco nombraría: abajo se dicen)
    select jsonb_agg(z.partes order by z.n), jsonb_agg(sf->'sumas_clase'->(z.n - 1) order by z.n),
           jsonb_agg(jsonb_build_object('accion', 'gasto', 'datos', z.v->'datos', 'texto', z.v->>'texto', 'boton', z.boton) order by z.n) filter (where z.k <= 6),
           (array_agg(z.todos))[1], (array_agg(z.suman))[1], (jsonb_agg(z.tiendas)->0), (array_agg(z.otras))[1]
      into v_sus, v_cla, v_el, v_tod, v_sum, v_tds, v_otras
      from (select q.*, case when q.k <= 6 then fn_bandeja_sin_foto_validar(m.monto, jsonb_strip_nulls(jsonb_build_object('recibos', i.ids,
                                                 'otros_recibos', (select jsonb_agg(t->'recibo') from jsonb_array_elements(sf->'sumas_tienda') t where not (i.ids @> jsonb_build_array(t->'recibo'))))), sf) end as v
              from fn_bandeja_suma_maneras(sf->'sumas', m.desc_norm) q
              cross join lateral (select jsonb_agg(y->'recibo') as ids from jsonb_array_elements(q.partes) y) i) z;
    x := v_sus->0;
    v_cl := v_cla->0;
    v_ent := (v_cl->>'entero')::bigint;
    v_tie := fn_bandeja_otros_llano(coalesce(sf->'sumas_tienda', '[]'::jsonb), v_tod || case when v_ent is not null then to_jsonb(array[v_ent]) else '[]'::jsonb end);
    -- («no» es de TODOS los que se enseñan: los de cualquiera de las maneras, y la factura entera)
    v_tod := v_tod || case when v_ent is not null then to_jsonb(array[v_ent]) else '[]'::jsonb end;
    v_pro := coalesce((select string_agg(case when t.z is null then 'sin el nombre de la tienda' else 'de «' || t.z || '»' end, ' o ' order by t.n) from jsonb_array_elements_text(v_tds) with ordinality t(z, n)),
                      'sin el nombre de la tienda');
    v_nom := case when fn_bandeja_recibo_nombra(x->0->>'proveedor', m.desc_norm) then ''
                  when x->0->>'proveedor' is null then format(' Ojo: esos gastos no dicen de qué proveedor son, y el banco escribe «%s».', btrim(coalesce(m.descripcion, '')))
                  when jsonb_array_length(v_tds) > 1 then format(' Ojo: el banco escribe «%s», y no puedo asegurar que sea ninguna de esas tiendas.', btrim(coalesce(m.descripcion, '')))
                  else format(' Ojo: los gastos dicen «%s» y el banco escribe «%s», y no puedo asegurar que sea el mismo comercio.',
                              left(x->0->>'proveedor', 60), btrim(coalesce(m.descripcion, ''))) end;
    v_ojo := concat_ws('', v_nom,
               case when (v_cl->>'lejos')::boolean then format(' Ojo: hay alguno de hasta %s días antes del cargo.', m.fecha - (select min((y->>'fecha')::date) from jsonb_array_elements(x) y)) end,
               -- (OTRO CARGO por ese mismo monto, de esos días, en cualquier cuenta en que esos gastos quepan: lo dice la regla)
               case when exists (select 1 from jsonb_array_elements(v_cla) c where (c->>'otro')::boolean)
                    then format(' Ojo: hay otro cargo de %s por esos días, y pueden ser de aquel.', v_usd) end);
    -- (lo que la puerta del banco preguntaría, dicho antes: no es una duda de esta suma, y no quita el toque)
    v_tie := ' Hay además ' || v_tie || ': si este cargo es de estos gastos, aquello es otra compra y sigue esperando su cargo.';
    v_nob := jsonb_build_object('boton', 'No son esos', 'une', jsonb_build_object('movimiento', m.id, 'recibo', x->0->'recibo'),
                                'op', jsonb_build_object('no', true, 'recibos', v_tod,
                                                         'motivo', 'El dueño dijo en la tarjeta que este cargo no es la suma de esos gastos'),
                                -- (todavía no se ha guardado nada: en futuro. El «Anotado…» lo dice la base, cuando ya está)
                                'confirma', 'Voy a anotar que este cargo no es la suma de esos gastos, y no te lo vuelvo a preguntar.');
    if v_n = 1 then
      -- LA MISMA FACTURA, ANOTADA ENTERA Y POR PARTES, y nada en el libro todavía
      e := sf->'estrictos'->0;
      v := fn_bandeja_sin_foto_validar(m.monto, jsonb_strip_nulls(jsonb_build_object('recibo', e->'recibo',
             'otros_recibos', (select jsonb_agg(t->'recibo') from jsonb_array_elements(sf->'sumas_tienda') t where t->'recibo' <> e->'recibo'))), sf);
      if v_ent is null or v_ent <> (e->>'recibo')::bigint or v ? 'falta' then
        v_el := null;   -- (no es de ellas: la pregunta es la del gasto solo, abajo)
      else
        return jsonb_build_object('fuente', 'app', 'sin_foto', true, 'pill', '¿Entera o por partes?',
          'aviso', format('La factura %s %s parece anotada dos veces en Operaciones: entera (%s) y por partes (%s). Si es una sola compra, elige cuál '
                          'vale y anula la otra en Operaciones. Si son compras distintas, elige la de este cargo: por las demás te pregunto después.', coalesce(x->0->>'num', ''), v_pro, fn_bandeja_suma_parte(e),
                          (select string_agg(fn_bandeja_suma_parte(y), ' y ' order by k) from jsonb_array_elements(x) with ordinality q(y, k))) || v_ojo || coalesce(v_tie, '') || ' ¿Cuál vale?',
          'elige', jsonb_build_array((v_el->0) || jsonb_build_object('boton', case when exists (select 1 from jsonb_array_elements(x) y join cuentas k on k.codigo = y->>'cuenta'
                                                                                                where k.regla_obra = 'prohibida')
                                                                                   then 'Sus partes, una por una' else 'Sus partes, cada una a su obra' end),
                                     jsonb_build_object('accion', 'gasto', 'datos', (v->'datos') - 'exacto', 'texto', v->>'texto',
                                                        'boton', 'La factura entera, ' || regexp_replace(fn_bandeja_suma_parte(e), '^[^ ]+ ', '')),
                                     v_nob || jsonb_build_object('boton', 'Ninguna: es otra compra',
                                                                 'confirma', 'Voy a anotar que este cargo no es de esa factura, ni entera ni por partes, y no te lo vuelvo a preguntar.')));
      end if;
    elsif jsonb_array_length(v_sus) = 1 then
      v_lin := format('De Operaciones: %s gastos %s%s.', jsonb_array_length(x), v_pro,
                      case v_cl->>'clase' when 'foto' then ', de la misma foto (un recibo repartido)'
                                          when 'factura' then format(', de la misma factura (%s)', x->0->>'num')
                                          else format(', del mismo día (%s)', fn_bandeja_dia((x->0->>'fecha')::date)) end);
      -- EL CASO CLARO, con un toque: el banco nombra al proveedor, son de los días de la compra, y son todos los de esa foto, de esa
      -- factura o de ese día; y no hay otro cargo por ese mismo monto esperando. Lo demás se pregunta con «Sí» y «No»
      v_ojo := concat_ws('', v_ojo,
                 case when v_ent is not null
                      then format(' Ojo: esa factura está anotada además entera (un gasto de %s, el %s). Si es la misma compra, anúlalo en Operaciones.', v_usd, v_ent) end,
                 case when v_sum > 1
                      then format(' Ojo: hay varios gastos iguales, y son %s maneras de sumarlo que dejan lo mismo en el libro.', v_sum)
                      when not (v_cl->>'entera')::boolean
                      then case v_cl->>'clase' when 'dia' then ' Ojo: ese día anotaste además otros gastos de ese proveedor.'
                                               when 'foto' then ' Ojo: esa foto tiene además otros gastos.'
                                               else ' Ojo: esa factura tiene además otros gastos.' end end);
      if v_ojo = '' then
        return jsonb_build_object('accion', 'gasto', 'datos', v_el->0->'datos', 'texto', v_el->0->>'texto', 'fuente', 'app', 'sin_foto', true,
          'porque', v_lin || ' Ninguno es de ' || v_usd || ', pero juntos suman eso, al centavo. No lo registro solo: varios gastos en un cargo te los pregunto siempre.'
                    || case when v_mot = 'otro_total' then ' No les cambies el total: están bien, es que son varios.' else '' end
                    || coalesce(' También suman eso unos gastos de ' || v_otras || ', pero el banco no la nombra.', '') || coalesce(v_tie, ''));
      end if;
      return jsonb_build_object('fuente', 'app', 'sin_foto', true, 'pill', '¿Son esos?',
        'aviso', v_lin || ' Juntos suman ' || v_usd || ', justo este cargo.' || v_ojo || coalesce(v_tie, '') || ' ¿Son esos?',
        'elige', jsonb_build_array((v_el->0) || jsonb_build_object('boton', 'Sí, son esos gastos'), v_nob));
    else
      return jsonb_build_object('fuente', 'app', 'sin_foto', true, 'pill', '¿Cuáles son?',
        'elige', v_el || jsonb_build_array(v_nob || jsonb_build_object('boton', 'Ninguno: es otra compra',
                                                                       'confirma', 'Voy a anotar que este cargo no es de ninguno de esos gastos, y no te lo vuelvo a preguntar.')),
        'aviso', format('Hay %s maneras de sumar %s con los gastos %s que anotaste en Operaciones.', jsonb_array_length(v_sus), v_usd, v_pro)
                 || case when jsonb_array_length(v_sus) > 6 then ' Aquí van 6: si la tuya no está, déjalo esperando y avisa a quien te lleva la app. No cambies ni borres gastos que están bien.' else '' end
                 || v_ojo || coalesce(v_tie, '') || ' ¿Cuáles son los de este cargo?');
    end if;
  end if;
  -- (24-dic, cierre) TODOS LOS GASTOS DE UNA FACTURA SUMAN JUSTO ESTE CARGO, pero uno es justo la suma de los demás: puede ser casualidad (una
  -- compra en tres partes) o la misma compra, entera y por partes. Mientras no se sepa, la suma no se propone, y la tarjeta se quedaba sin
  -- decir nada: se pregunta. Si son distintos, queda dicho (fn_bandeja_unir), y la tarjeta los propone como cualquier suma
  if v_n = 0 and jsonb_typeof(sf->'distintas') = 'object' then
    x := sf->'distintas';
    return jsonb_build_object('fuente', 'app', 'sin_foto', true, 'pill', '¿Son distintos?',
      'aviso', format('De Operaciones: %s gastos %s, con el mismo número de factura (%s): %s. Juntos suman %s, justo este cargo. Pero el de %s es también '
                      'justo la suma de los otros, y puede ser la misma compra anotada dos veces: entera y por partes. ¿Son %s gastos distintos?',
                      jsonb_array_length(x->'recibos'), coalesce('de «' || (x->>'tienda') || '»', 'sin el nombre de la tienda'), x->>'num', x->>'gastos', v_usd,
                      (select fn_bandeja_usd(r.total) from recibos r where r.id = (x->>'entero')::bigint), jsonb_array_length(x->'recibos')),
      'elige', jsonb_build_array(
        jsonb_build_object('boton', format('Sí, son %s gastos distintos', jsonb_array_length(x->'recibos')), 'une', jsonb_build_object('movimiento', m.id, 'recibo', x->'entero'),
                           'op', jsonb_build_object('distintas', true, 'recibos', x->'recibos'),
                           'confirma', format('Voy a anotar que son %s gastos distintos: cada uno cuenta en el libro (%s entre todos), y no te lo pregunto otra vez '
                                              'mientras no cambie ninguno. Después te los propongo para este cargo.', jsonb_array_length(x->'recibos'), v_usd)),
        jsonb_build_object('boton', 'No son esos', 'une', jsonb_build_object('movimiento', m.id, 'recibo', x->'entero'),
                           'op', jsonb_build_object('no', true, 'recibos', x->'recibos', 'motivo', 'El dueño dijo en la tarjeta que este cargo no es la suma de esos gastos'),
                           'confirma', 'Voy a anotar que este cargo no es la suma de esos gastos, y no te lo vuelvo a preguntar. Si uno de ellos sobra, porque es la '
                                       'misma compra, anúlalo en Operaciones.')));
  end if;
  -- (24-dic) YA HAY ALGO EN EL LIBRO POR ESTE MISMO MONTO que espera su cargo (casi siempre, el recibo con foto de otra compra
  -- igual). La puerta del banco no deja registrar este cargo hasta que eso se case, ni con un porqué: no se ofrece ningún botón que
  -- vaya a decir que no. Se dice qué hay y el camino que sí vale: «Casar otra vez» lo casa si solo puede ser un cargo, y si puede ser
  -- más de uno, la tarjeta pasa a preguntarlo («Es su recibo»). Casado ese, los demás vuelven a preguntar por su gasto
  if v_n > 0 and sf->>'por' = 'recibo_en_libro' then
    return jsonb_build_object('fuente', 'app', 'sin_foto', true, 'pill', 'Antes, su recibo',
      'aviso', case when sf->'en_libro' ? 'recibo'
                    then format('Hay un recibo con su foto por este mismo monto (%s, del %s%s) que ya está en el libro y espera su cargo: puede '
                                'ser este.', v_usd, fn_bandeja_dia((sf->'en_libro'->>'fecha')::date), coalesce(', ' || (sf->'en_libro'->>'obra'), ''))
                    else format('Ya hay algo en el libro por este mismo monto (%s, del %s) que espera su cargo del banco: puede ser este.', v_usd,
                                fn_bandeja_dia((sf->'en_libro'->>'fecha')::date)) end
               || ' Toca «Casar otra vez», arriba: si es de este cargo, queda casado; si puede ser de varios, te pregunto de cuál. Después te '
               || case when v_n = 1 then 'pregunto por el gasto sin foto que anotaste en Operaciones por ese mismo monto.'
                       else format('pregunto por los %s gastos sin foto que anotaste en Operaciones por ese mismo monto.', v_n) end);
  end if;
  -- (24-dic) LO QUE LA PUERTA DEL BANCO VA A PREGUNTAR, dicho antes de tocar: los recibos de esa tienda, con otro total, que esperan su
  -- cargo. Los botones los llevan apuntados (otros_recibos): el toque de Edgar, con esto a la vista, es la respuesta
  v_tie := null;
  if jsonb_typeof(sf->'tienda') = 'array' then
    select string_agg(format('%s%s del %s', case when t.o->>'proveedor' is not null then '«' || left(t.o->>'proveedor', 40) || '», ' else '' end,
                             fn_bandeja_usd((t.o->>'total')::numeric), fn_bandeja_dia((t.o->>'fecha')::date)), '; ' order by t.n) filter (where t.n <= 3),
           jsonb_agg(t.o->'recibo' order by t.n)
      into v_tie, v_oid
      from jsonb_array_elements(sf->'tienda') with ordinality as t(o, n);
    -- (cuántos entran solo porque su total se parece: de esos no se dice que sean de esa tienda)
    select count(*) into v_par from jsonb_array_elements(sf->'tienda') t(o) where t.o ? 'parecido';
    v_tie := format('hay %s%s esperando su cargo, con %s (%s%s)',
                    case when jsonb_array_length(v_oid) = 1 then 'otro recibo' else jsonb_array_length(v_oid) || ' recibos' end,
                    case when v_par = 0 then case when jsonb_array_length(v_oid) = 1 then ' que puede ser' else ' que pueden ser' end || ' de esa tienda'
                         when v_par < jsonb_array_length(v_oid) then ' de esos días' else '' end,
                    case when v_par = jsonb_array_length(v_oid) then 'un total parecido' else 'otro total' end, v_tie,
                    case when jsonb_array_length(v_oid) > 3 then '; y más' else '' end);
  end if;
  -- (24-dic) y si otro recibo de ESTE monto espera un dato: la puerta pide un porqué
  v_esp := case when sf ? 'espera_dato'
                then 'hay además otro recibo por ese monto al que le falta un dato (complétalo en Operaciones si este cargo es ese)' end;
  -- (24-dic, cierre) EL BANCO NOMBRA A UN PRESTAMISTA: registrar ese cargo como un gasto entero pide siempre un porqué (fn_bandeja_hacer:
  -- puede ser la cuota de un préstamo). Se dice antes de tocar, en las tres formas de la tarjeta que traen botón
  v_pre := case when v_n > 0 and sf ? 'no_compra' and fn_bandeja_prestamista(m.desc_norm) is not null
                then ' Como el banco nombra a un prestamista, te voy a pedir que escribas por qué.' else '' end;
  if v_n = 1 then
    e := sf->'estrictos'->0;
    -- (lo que la validación diría de él, con la regla que ya se tiene: las mismas palabras, sin hacer las cuentas otra vez)
    v := fn_bandeja_sin_foto_validar(m.monto, jsonb_build_object('recibo', e->'recibo'), sf);
    if v ? 'falta' then
      return null;
    end if;
    -- (23-dic, revisión) la cuenta de ese gasto no lleva obra: ni la línea de Operaciones ni los avisos nombran su obra ni su CO
    -- (lo que se registra no los lleva)
    if coalesce((select k.regla_obra = 'prohibida' from cuentas k where k.codigo = e->>'cuenta'), false) then
      e := e - 'obra' - 'co';
    end if;
    -- (24-dic) LOS DOS NOMBRES, cuando no se puede asegurar que sean el mismo: lo que el gasto dice y lo que escribe el banco, para
    -- que Edgar decida. La frase es una sola y vale siempre: también con «Home Depot» y «THE HOME DEPOT» cortado o con un procesador
    v_nom := case when coalesce((e->>'nombra')::boolean, false) then null
                  when e->>'proveedor' is null then format('el gasto no dice en qué comercio fue, y el banco escribe «%s»', btrim(coalesce(m.descripcion, '')))
                  else format('el gasto dice «%s» y el banco escribe «%s», y no puedo asegurar que sea el mismo comercio',
                              left(e->>'proveedor', 60), btrim(coalesce(m.descripcion, ''))) end;
    v_lin := concat_ws(' · ', 'De Operaciones', fn_bandeja_dia((e->>'fecha')::date), e->>'obra', fn_bandeja_co(e->>'co'),
                       '«' || left(e->>'nota', 80) || case when length(e->>'nota') > 80 then '…' else '' end || '»', 'sin foto') || '.';
    -- (lo que Edgar deshizo no entra solo otra vez ni se le afirma: se le ofrece el mismo gasto, con un botón)
    v_des := exists (select 1 from bandeja_hechos h where h.movimiento_id = m.id and h.deshecho_el is not null)
             or exists (select 1 from banco_casados bc where bc.movimiento_id = m.id and bc.deshecho_el is not null);
    -- (24-dic) … y si no lo deshizo él (el recibo con que estaba casado se anuló o cambió, y el banco lo soltó), no se le achaca
    v_suyo := v_des and fn_bandeja_lo_deshizo(m.id);
    if v_oid is not null then
      v := jsonb_set(v, '{datos,otros_recibos}', v_oid);
    end if;
    -- (23-dic) y si OTRO cargo de ese monto ya está registrado a mano, sin unir a ningún gasto, y pudo ser el de este: se pregunta
    -- igual, diciendo cuál es el otro y qué hacer si la compra era aquella. Cada botón lleva lo que enseña (la cuenta, la obra y
    -- el CO de ese gasto, además de su recibo): si el gasto cambia en Operaciones con la tarjeta ya leída, la validación lo nota
    if v_des or sf->>'por' in ('dos_cargos', 'ya_registrado') then
      return jsonb_build_object(
        'fuente', 'app', 'sin_foto', true, 'pill', case when v_suyo then 'Lo deshiciste' else '¿Es este?' end,
        'aviso', case when v_des
                      then format('%s Anotaste en Operaciones un gasto que cuadra con él: %s de %s, el %s%s.',
                                  case when v_suyo then 'Deshiciste el registro de este cargo.'
                                       else 'Este cargo ya estuvo en el libro y volvió a la Bandeja (el recibo con que estaba se anuló o cambió).' end,
                                  v_usd, coalesce(e->>'proveedor', 'un comercio que no dice'),
                                  fn_bandeja_dia((e->>'fecha')::date), coalesce(', a la obra ' || (e->>'obra'), ''))
                      -- (23-dic, C-F44) ya no manda a deshacer aquel registro: lo une a él con un botón
                      when sf->>'por' = 'ya_registrado'
                      then format('El gasto de %s que anotaste en Operaciones el %s%s cuadra con este cargo y con otro del %s que ya '
                                  'registraste%s. ¿Cuál es su compra?', coalesce(e->>'proveedor', v_usd),
                                  fn_bandeja_dia((e->>'fecha')::date), coalesce(' (' || (e->>'obra') || ')', ''),
                                  fn_bandeja_dia((e->'otro_registrado'->>'fecha')::date),
                                  case when coalesce((e->'otro_registrado'->>'igual')::boolean, false) then ''
                                       else ' (aquel registro no dice lo mismo que el gasto)' end)
                      else format('El gasto de %s que anotaste en Operaciones el %s%s cuadra con dos cargos del banco: este y el del %s. '
                                  'No lo registro solo: ¿es este?', v_usd, fn_bandeja_dia((e->>'fecha')::date),
                                  coalesce(' (' || (e->>'obra') || ')', ''), fn_bandeja_dia((e->>'otro_cargo')::date)) end
                 -- (24-dic) lo que además hay que saber antes de tocar: los dos nombres si no son el mismo, qué es si no es una compra,
                 -- y los recibos que la puerta del banco va a nombrar
                 || case when coalesce(v_nom, sf->>'no_compra', v_tie, v_esp) is not null
                         then ' Ojo: ' || concat_ws('; ', v_nom, 'el banco dice que es ' || (sf->>'no_compra') || ', no una compra', v_tie, v_esp) || '.'
                         else '' end
                 || v_pre
                 -- (24-dic, tercera revisión) y lo último, lo que manda al botón: sus dos puntos van pegados a él
                 || case when v_des then case when v_suyo then ' Si era ese, únelo otra vez:' else ' Si es ese, únelo:' end else '' end,
        'elige', jsonb_build_array(jsonb_build_object('accion', 'gasto', 'datos', (v->'datos') - 'exacto',
                                                      'texto', v->>'texto',
                                                      'boton', case when v_des then 'Es ese gasto'
                                                                    when sf->>'por' = 'ya_registrado' then 'Es este cargo'
                                                                    else 'Sí, es este' end))
                 -- (23-dic, C-F44) «Es el que ya registré»: el gasto se une a AQUEL cargo (fn_bandeja_unir), sin mover el libro; si
                 -- aquel registro no dice lo mismo que el gasto, el botón lo corrige con lo del gasto (deshace y registra otra vez),
                 -- y lo dice antes (confirma)
                 || case when not v_des and sf->>'por' = 'ya_registrado' and e->'otro_registrado' ? 'movimiento'
                         then jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
                                'boton', 'Es el que ya registré',
                                'une', jsonb_build_object('movimiento', e->'otro_registrado'->>'movimiento', 'recibo', e->'recibo'),
                                'op', case when coalesce((e->'otro_registrado'->>'igual')::boolean, false)
                                           then jsonb_build_object('une', true) else jsonb_build_object('corrige', 'registro') end,
                                'texto', case when coalesce((e->'otro_registrado'->>'igual')::boolean, false)
                                              then format('El gasto queda unido al cargo del %s que ya registraste. El libro no cambia.',
                                                          fn_bandeja_dia((e->'otro_registrado'->>'fecha')::date)) end,
                                'confirma', case when not coalesce((e->'otro_registrado'->>'igual')::boolean, false)
                                                 then format('Aquel registro no dice lo mismo que el gasto. Voy a deshacer el registro de ese '
                                                             'cargo y a registrarlo otra vez con lo del gasto (%s«%s»). Lo de antes queda '
                                                             'anulado y escrito.', coalesce((e->>'obra') || coalesce(', ' || fn_bandeja_co(e->>'co'), '') || ', ', ''),
                                                             fn_bandeja_cuenta_llana(e->>'cuenta'))
                                                      -- (23-dic, revisión) EL MES DE AQUEL REGISTRO YA ESTÁ CERRADO: lo deshecho y el registro
                                                      -- nuevo llevan la fecha del primer día abierto. Se dice antes de tocar, con las
                                                      -- mismas palabras que el aviso del gasto (fn_bandeja_en_banco)
                                                      || coalesce((select format(' El mes de ese cargo ya está cerrado: lo deshecho y el registro '
                                                                                 'nuevo quedan con fecha del %s, el primer día abierto.',
                                                                                 fn_bandeja_dia(min(pa.desde)))
                                                                     from movimientos_banco m2
                                                                     join asientos a2 on a2.id = m2.asiento_id
                                                                     join periodos pa on pa.tipo = 'mes' and pa.estado = 'abierto' and pa.desde > a2.fecha_contable
                                                                    where m2.id::text = e->'otro_registrado'->>'movimiento'
                                                                      and not exists (select 1 from periodos pe
                                                                                       where pe.tipo = 'mes' and pe.estado = 'abierto'
                                                                                         and a2.fecha_contable between pe.desde and pe.hasta)
                                                                   having min(pa.desde) is not null), '') end)))
                         else '[]'::jsonb end);
    end if;
    v_raz := case sf->>'por'
               when 'otro_recibo' then 'No lo registro solo: ' || v_esp || '. Si es este gasto, toca «Así es» y te pido que escribas por qué.'
               when 'otro_recibo_tienda' then 'No lo registro solo: ' || v_tie || '. Si este cargo es de ese recibo, corrige su total en la app; si '
                                              'es este gasto, toca «Así es».'
               -- (24-dic) después de la compra (si el banco da el día) o después del cargo: cada una, con su verdad
               when 'fecha_despues' then case when sf ? 'compra' and (e->>'fecha')::date > (sf->>'compra')::date
                                              then format('No lo registro solo: el gasto tiene fecha del %s y el banco dice que la compra fue el %s.',
                                                          fn_bandeja_dia((e->>'fecha')::date), fn_bandeja_dia((sf->>'compra')::date))
                                              else format('No lo registro solo: el gasto tiene fecha del %s y el cargo es del %s, de antes.',
                                                          fn_bandeja_dia((e->>'fecha')::date), fn_bandeja_dia(m.fecha)) end
               when 'no_es_compra' then format('No lo registro solo: el banco dice que esto es %s, no una compra. Si así pagaste ese gasto, toca '
                                               '«Así es».', sf->>'no_compra')
               when 'sin_respaldo' then 'No lo registro solo: ' || v_nom || '. Si es la misma compra, toca «Así es».'
               when 'regla_borrador' then 'No lo registro solo: la regla de esa categoría está sin confirmar.'
               -- (C-F47) la factura entera, con sus partes anotadas aparte, y las partes no son de este cargo
               when 'partes' then format('No lo registro solo: esa factura está anotada además por partes (%s). Si este cargo es la factura entera, toca «Así es» y anula las partes en Operaciones.', e->>'partes')
               when 'zelle' then 'No lo registro solo: es un Zelle.'
               when 'otras_opciones' then 'No lo registro solo: el banco también lo ve como otra cosa (el pago a un proveedor): míralo en «Más opciones».'
               when 'mes_cerrado' then 'No lo registro solo: su mes ya está cerrado.'
               when 'conciliada' then 'No lo registro solo: su mes ya está conciliado.'
               when 'fue_duplicado' then 'No lo registro solo: este cargo se parecía a otro y dijiste que no era el mismo; confírmalo tú.'
               else case when not coalesce((select g.solo and g.solo_sin_foto from bandeja_config g where g.id = 1), false)
                         then 'No entró solo porque lo de «entra solo» está apagado.' end end;
    -- (24-dic) la primera razón manda; y si además el banco no nombra a ese comercio, también se dice
    if v_nom is not null and v_raz is not null and sf->>'por' <> 'sin_respaldo' then
      v_raz := v_raz || ' Además, ' || v_nom || '.';
    end if;
    return jsonb_strip_nulls(jsonb_build_object(
      'accion', 'gasto', 'datos', v->'datos', 'texto', v->>'texto', 'porque', concat_ws(' ', v_lin, v_raz) || v_pre, 'fuente', 'app',
      'sin_foto', true));
  elsif v_n >= 2 then
    select jsonb_agg(jsonb_build_object(
             'accion', 'gasto',
             'datos', jsonb_strip_nulls(jsonb_build_object('cuenta', t.g->>'cuenta', 'proyecto_id', t.g->>'proyecto_id', 'co', t.g->>'co',
                                                           'recibo', t.g->'recibo', 'otros_recibos', v_oid)),
             'texto', fn_bandeja_sin_foto_validar(m.monto, jsonb_build_object('recibo', t.g->'recibo'), sf)->>'texto',
             -- (23-dic, revisión) LA CUENTA DE ESE GASTO NO LLEVA OBRA (la gasolina, un activo): su botón no nombra la obra ni el CO
             -- (lo que se registra no los lleva; como la tarjeta de un solo gasto). En su lugar, la nota del gasto, si la tiene
             'boton', concat_ws(' · ', fn_bandeja_cuenta_llana(t.g->>'cuenta'),
                                case when k.sob then '«' || nullif(left(btrim(coalesce(t.g->>'nota', '')), 40), '') || '»' else t.g->>'obra' end,
                                case when not k.sob then fn_bandeja_co(t.g->>'co') end,
                                fn_bandeja_dia((t.g->>'fecha')::date))) order by t.n)
      into v_el
      from jsonb_array_elements(sf->'estrictos') with ordinality as t(g, n)
      cross join lateral (select coalesce((select c2.regla_obra = 'prohibida' from cuentas c2 where c2.codigo = t.g->>'cuenta'), false) as sob) k
     where t.n <= 6;
    return jsonb_build_object(
      'fuente', 'app', 'sin_foto', true, 'pill', '¿Cuál es?', 'elige', v_el,
      'aviso', format('Anotaste en Operaciones %s gastos de %s esos días: %s. ¿Cuál es este cargo? (Si es el mismo anotado dos veces, '
                      'anula uno en Operaciones.)', case v_n when 2 then 'dos' when 3 then 'tres' else v_n::text end, v_usd,
                      (select string_agg(case when coalesce((select c2.regla_obra = 'prohibida' from cuentas c2 where c2.codigo = t.g->>'cuenta'), false)
                                              then format('%s de «%s» (%s)', case when t.n = 1 then 'uno' else 'otro' end,
                                                          fn_bandeja_cuenta_llana(t.g->>'cuenta'), fn_bandeja_dia((t.g->>'fecha')::date))
                                              else format('%s a %s (%s)', case when t.n = 1 then 'uno' else 'otro' end, t.g->>'obra',
                                                          fn_bandeja_dia((t.g->>'fecha')::date)) end,
                                         case when t.n = v_n then ' y ' else ', ' end order by t.n)
                         from jsonb_array_elements(sf->'estrictos') with ordinality as t(g, n)))
               -- (24-dic) y lo que hay que saber antes de elegir (lo que la puerta del banco va a nombrar)
               || case when coalesce(v_tie, v_esp) is not null
                       then ' Ojo: ' || concat_ws('; ', v_tie || ': si este cargo es de ese recibo, corrige su total en la app', v_esp) || '.' else '' end
               || v_pre);
  end if;
  -- ninguno cuadra: lo que se le parece, y por qué no se une
  x := sf->'cerca'->0;
  if x is null then
    return null;
  end if;
  v_lin := format('(%s%s)', coalesce(x->>'obra' || ', ', ''), fn_bandeja_dia((x->>'fecha')::date));
  if x->>'por' in ('forma', 'anulado', 'parte') then
    return jsonb_build_object('nota', case x->>'por'
      when 'anulado' then format('Había un gasto de %s en Operaciones por este monto %s, pero está anulado: no lo uso.', v_usd, v_lin)
      -- (24-dic, tercera revisión) «de ese comercio», solo si el banco lo nombra: aquí basta con que un nombre empiece por el otro
      when 'parte' then format('Ojo: anotaste en Operaciones un gasto %s %s %s, más que este cargo. Si este cargo es una '
                               'parte de él, no lo uno solo: regístralo con su obra.',
                               case when fn_bandeja_nombra(x->>'proveedor', m.desc_norm) then 'de ese comercio por'
                                    else 'de un comercio que se llama parecido, por' end,
                               fn_bandeja_usd((x->>'total')::numeric), v_lin)
      else format('Anotaste en Operaciones un gasto por este monto %s, pero dice que se pagó %s: no lo uno a este cargo. Si sí es este, '
                  'corrige su forma de pago en Operaciones.', v_lin,
                  case x->>'metodo_pago' when 'efectivo' then 'en efectivo' when 'cuenta_proveedor' then 'a la cuenta del proveedor'
                                         when 'credito' then 'con tarjeta de crédito, y este cargo es del banco'
                                         else 'desde el banco, y este cargo es de una tarjeta' end) end);
  end if;
  -- (con «ticket en la bandeja», solo si lo que espera en la lista de c3 son gastos sin foto: si espera un recibo con su foto al
  -- que le falta un dato, la tarjeta sigue diciendo lo de siempre)
  if v_mot = 'ticket_en_bandeja'
     and exists (select 1 from jsonb_array_elements(case when jsonb_typeof(m.propuesta->'tickets_bandeja') = 'array'
                                                         then m.propuesta->'tickets_bandeja' else '[]'::jsonb end) t
                  where t->>'codigo' is distinct from 'sin_foto') then
    return null;
  end if;
  -- (24-dic, tercera revisión) arreglado el gasto, el cargo cuadra con él y «se podrá registrar»: que entre solo depende además del
  -- nombre, de que sea una compra y de la casilla, y eso no se promete
  return jsonb_build_object('fuente', 'app', 'sin_foto', true, 'pill', 'Gasto de Operaciones',
    'aviso', case x->>'por'
      when 'otro_total' then format('Anotaste en Operaciones un gasto parecido %s por %s, y el banco cobró %s. Si es el mismo, corrige el '
                                    'total del gasto en Operaciones y este cargo se podrá registrar con su obra.', v_lin,
                                    fn_bandeja_usd((x->>'total')::numeric), v_usd)
      when 'tarjeta' then format('Anotaste en Operaciones un gasto por este monto %s, pero dice que se pagó con la tarjeta ····%s, que es de '
                                 'otra cuenta (o no está dada de alta): corrígelo en el gasto y este cargo se podrá registrar con su obra.', v_lin,
                                 right(regexp_replace(coalesce(x->>'ultimos4', ''), '[^0-9]', '', 'g'), 4))
      when 'sin_obra' then format('Anotaste en Operaciones un gasto por este monto (%s%s), pero sin obra: ponle su obra allí y este cargo '
                                  'se podrá registrar con ella.', fn_bandeja_dia((x->>'fecha')::date), coalesce(', «' || left(x->>'nota', 60) || '»', ''))
      else format('Anotaste en Operaciones un gasto por este monto %s, pero su categoría (%s) no dice a qué cuenta va: corrígela en el '
                  'gasto y este cargo se podrá registrar con su obra.', v_lin, coalesce('«' || (x->>'categoria') || '»', 'no tiene')) end);
end $$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_sin_foto_rec(uuid, jsonb) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_sin_foto_rec(uuid, jsonb) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_sin_foto_rec(uuid, jsonb) is 'c17: (C-F43) la tarjeta de un cargo que cuadra (o casi) con un gasto de Operaciones sin foto: la recomendación «gasto» con su recibo, su obra y su CO (y por qué no entró solo), la pregunta con un botón por gasto si cuadran varios o si ese registro se deshizo, el aviso de lo que se le parece y no se une, {nota} si solo es algo que decir, o nulo. Con lo de ese cargo ya calculado (fn_bandeja_sin_foto_de) no hace las cuentas otra vez; sin ello, las hace para su cargo. No escribe nada. (Cierre de la revisión del 23-dic) La pregunta con un botón por gasto no nombra la obra ni el CO si la cuenta de ese gasto no los lleva (el botón lleva su nota); y la confirmación de «Es el que ya registré» dice con qué fecha quedan lo deshecho y el registro nuevo si el mes de aquel registro ya cerró. (C-F47) Y la de varios gastos que lo suman: un toque si no hay duda, y si la hay se pregunta, siempre con su «no».';
$mx_l24$;

  v_paso := 'fn_bandeja_en_banco(jsonb)';
  execute $mx_l24$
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
                               'nombra', q.nombra, 'no_compra', q.no_compra, 'compra', q.compra,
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
               where t.n <= 4) q;
      v_bot := v_bot || (v_nob || jsonb_build_object('boton', 'Ninguno: son otras compras'));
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
      'candidatos', (select jsonb_agg(t - 'n_gastos' - 'mes_abierto' - 'conciliada' - 'asiento' - 'monto' - 'abre' - 'nombra' - 'no_compra' - 'compra') from jsonb_array_elements(e.cands) t),
      'botones', v_bot));
  end loop;
  -- (C-F47) EL CARGO YA REGISTRADO A MANO QUE ES LA SUMA DE VARIOS GASTOS (sin foto, con foto esperando, o ya en el libro por su
  -- recibo): se pregunta con un toque. «Sí» deshace aquel registro y lo pone otra vez con sus gastos, repartido por obra
  for e in
    select s.movimiento, mb.fecha, mb.monto, mb.descripcion, mb.desc_norm, a.numero, jsonb_agg(s.partes order by s.n) as sumas, jsonb_agg(to_jsonb(s.entero) order by s.n) as enteros,
           bool_or(s.otro) as otro, k.tipo,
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
             || case when v_ent is not null then ' ¿Cuál vale?' when v_van > 1 then ' ¿Cuáles son?' else ' ¿Son esos?' end;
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
    if v_ent is not null then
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
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_en_banco(jsonb) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_en_banco(jsonb) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_en_banco(jsonb) is 'c17: (C-F44) LA REGLA del gasto de Operaciones sin foto cuyo cargo YA estaba registrado, calculada en el momento: {unir (los pares que se unen solos: un solo par, dicen lo mismo, el banco nombra al proveedor del gasto, es una compra, el gasto no es de después, mes abierto, sin conciliar y «entra solo» encendido), avisos (uno por gasto, con su motivo, su texto, sus candidatos y sus botones)}. p {recibos, movimientos} limita lo que devuelve. Solo lee. (C-F47) Y un aviso (por: suma) por cada cargo registrado a mano que es la suma de varios gastos.';
$mx_l24$;

  v_paso := 'fn_bandeja_unir(uuid,bigint,jsonb)';
  execute $mx_l24$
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
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_unir(uuid, bigint, jsonb) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_unir(uuid, bigint, jsonb) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_unir(uuid, bigint, jsonb) is 'c17: (C-F44) lo que el dueño contesta de un gasto de Operaciones sin foto y su cargo YA registrado: unirlos (el libro no se mueve), separarlos o decir que son dos compras (con su motivo), quitar ese «no», corregir el registro con lo del gasto (deshace y registra otra vez, todo o nada) o cambiar la obra del gasto por la del registro. Todo por las puertas del banco; lo que la regla no deja devuelve {hecho: false, por_que} sin cambiar nada. (Cierre de la revisión del 23-dic) Hecha la respuesta, los otros cargos pendientes cuya propuesta nombraba ese gasto se miran otra vez en ese momento (hasta 12; lo que falle al mirar no tumba la respuesta): su tarjeta deja de decir que parecen la compra de ese gasto. (C-F47) Con recibos, lo mismo de los varios gastos que suman un cargo.';
$mx_l24$;

  v_paso := 'fn_bandeja_opcion_huella(jsonb)';
  execute $mx_l24$
create or replace function public.fn_bandeja_opcion_huella(p_opcion jsonb) returns text
language sql immutable
set search_path = public, pg_temp
as $$
  -- (sexta vuelta) y LO QUE LA OPCIÓN PIDE a quien la toca (el capital y el interés de su estado de cuenta): «la cuota más un
  -- abono» y «con el capital y el interés del estado de cuenta» llaman a la misma puerta con los mismos argumentos y tenían LA
  -- MISMA huella, siendo dos respuestas distintas. La opción que no pide ningún dato conserva la huella de siempre (un porqué
  -- escrito no es un dato de la opción: no entra)
  select md5(coalesce(p_opcion->>'llamar', '') || '|' || coalesce((p_opcion->'args')::text, '')
             || coalesce((select '|pide:' || string_agg(e, ',' order by e)
                            from jsonb_array_elements_text(case when jsonb_typeof(p_opcion->'pide') = 'array' then p_opcion->'pide'
                                                                else '[]'::jsonb end) e
                           where e not in ('p_motivo', 'p_notas', 'p_partidas.motivo')), '')
             -- (C-F48) y LOS RECIBOS QUE LA PREGUNTA ENSEÑABA: si llegó otro, la tarjeta se lee otra vez
             || coalesce('|vistos:' || (p_opcion->'vistos')::text, ''))
$$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_opcion_huella(jsonb) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_opcion_huella(jsonb) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_opcion_huella(jsonb) is 'c17: la huella de una opción de c6 (la puerta que llama, sus argumentos y los datos que pide): lo que se registra es la opción que Edgar leyó, no la que haya hoy en ese número. (C-F48) Con los recibos que la pregunta enseñaba.';
$mx_l24$;

  v_paso := 'fn_bandeja_opcion_texto(jsonb,numeric,uuid)';
  execute $mx_l24$
create or replace function public.fn_bandeja_opcion_texto(p_opcion jsonb, p_monto numeric, p_movimiento uuid default null) returns text
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  c_uuid constant text := '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$';
  v_fn   text := coalesce(p_opcion->>'llamar', '');
  a      jsonb := case when jsonb_typeof(p_opcion->'args') = 'object' then p_opcion->'args' else '{}'::jsonb end;
  v_usd  text := fn_bandeja_usd(abs(p_monto));
  m      movimientos_banco;
  x      jsonb;
  r      record;
  v_cta  text;
  v_nom  text;
  v_obra text;
  v_tipo text;
  v_tarj boolean;
  v_f    date;
  v_num  numeric;
  v_com  numeric := 0;
  v_id   uuid;
  v_n    int;
  v_txt  text[] := '{}';
  v_t    text;
begin
  if p_movimiento is not null then
    select * into m from movimientos_banco where id = p_movimiento;
  end if;
  if v_fn = 'fn_banco_clasificar' and jsonb_typeof(a->'p_lineas') = 'array' and jsonb_array_length(a->'p_lineas') = 1 then
    x := a->'p_lineas'->0;
    v_cta := x->>'cuenta';
    if x ? 'factura_id' then
      return format('Es un cheque devuelto de la factura #%s: vuelve a quedar por cobrar (%s).',
                    coalesce((select f.num from facturas f where f.id = case when x->>'factura_id' ~ '^-?[0-9]{1,18}$' then (x->>'factura_id')::bigint end), '?'), v_usd);
    end if;
    select k.tipo, k.nombre into v_tipo, v_nom from cuentas k where k.codigo = v_cta;
    v_obra := (select p.nombre from proyectos p where p.id = x->>'proyecto_id');
    return case
             when v_cta = '3200' then format('Es tuyo, no de la empresa: %s que salen como retiro tuyo.', v_usd)
             when v_cta = '2900' then format('Es dinero tuyo que le prestas a la empresa: %s.', v_usd)
             when v_cta = '3100' then format('Es dinero tuyo que aportas a la empresa: %s.', v_usd)
             when v_cta = '1050' then format('Es efectivo para la caja chica: %s.', v_usd)
             when v_tipo = 'pasivo' and p_monto < 0 then format('Es un pago a «%s»: %s (baja lo que se debe).', coalesce(v_nom, 'una deuda'), v_usd)
             when v_tipo = 'pasivo' then format('Es dinero de «%s»: %s (sube lo que se debe; no es un ingreso).', coalesce(v_nom, 'una deuda'), v_usd)
             when p_monto > 0 and v_tipo in ('costo', 'gasto', 'otro_gasto')
               then format('Es la devolución de una compra de «%s»%s: entran %s.', fn_bandeja_cuenta_llana(v_cta), coalesce(' de la obra ' || v_obra, ''), v_usd)
             else format('Es «%s»%s: %s.', fn_bandeja_cuenta_llana(v_cta), coalesce(' de la obra ' || v_obra, ''), v_usd) end;
  elsif v_fn = 'fn_banco_transferencia' then
    select k.nombre, exists (select 1 from tarjetas t where t.cuenta = k.codigo) into v_nom, v_tarj
      from cuentas k where k.codigo = a->>'p_cuenta';
    if v_nom is not null then
      return case when v_tarj and p_monto < 0
                    then format('Es el pago de tu tarjeta %s: %s (sale del banco y baja lo que debes en la tarjeta).', v_nom, v_usd)
                  when p_monto > 0 and m.id is not null and exists (select 1 from tarjetas t where t.cuenta = m.cuenta)
                    then format('Es el pago de esta tarjeta, hecho desde %s: %s.', v_nom, v_usd)
                  when p_monto < 0 then format('Es dinero que pasaste a tu cuenta %s: %s (un traspaso, no un gasto).', v_nom, v_usd)
                  else format('Es dinero que llegó de tu cuenta %s: %s (un traspaso, no un ingreso).', v_nom, v_usd) end;
    end if;
  elsif v_fn = 'fn_banco_casar_con' and jsonb_typeof(a->'p_con') = 'object' then
    x := a->'p_con';
    if coalesce(x->>'movimiento', '') ~ c_uuid then
      select mb.fecha, k.nombre into v_f, v_nom
        from movimientos_banco mb join cuentas k on k.codigo = mb.cuenta where mb.id = (x->>'movimiento')::uuid;
      return format('Es un traspaso entre tus cuentas (%s): su otro lado es el movimiento del %s en %s.', v_usd, fn_bandeja_dia(v_f),
                    coalesce(v_nom, 'tu otra cuenta'));
    elsif coalesce(x->>'cobro', '') ~ c_uuid then
      select c.fecha, c.monto into v_f, v_num from cobros c where c.id = (x->>'cobro')::uuid;
      -- (quinta vuelta) EL COBRO ANOTADO POR OTRO MONTO se dice CON SUS MONTOS. Antes las dos lecturas de c6 («depositado neto de su
      -- comisión» y «anotado por otro monto: corrígelo») decían la misma frase, sin decir que la diferencia iba a comisiones
      if x ? 'comision' then
        return format('Es el depósito de un cobro que ya estaba anotado (el del %s por %s): llegaron %s, y los %s que faltan se registran como '
                      'la comisión del procesador de tarjetas.', fn_bandeja_dia(v_f), fn_bandeja_usd(v_num), v_usd,
                      fn_bandeja_usd(coalesce(fn_bandeja_num(x->>'comision'), v_num - abs(p_monto))));
      elsif x->>'corrige' = 'true' then
        select a.factura_id, fc.num, coalesce(fc.saldo_cxc, 0) + a.monto - abs(p_monto) as queda, a.es_retencion into r
          from aplicaciones_cobro a left join facturas_cobro fc on fc.id = a.factura_id
         where a.cobro_id = (x->>'cobro')::uuid
         limit 1;
        return format('Es el cobro que anotaste el %s por %s, pero al banco llegaron %s: el cobro se corrige a %s (el anotado se anula y se '
                      'registra el bueno con este depósito)%s.', fn_bandeja_dia(v_f), fn_bandeja_usd(v_num), v_usd, v_usd,
                      case when r.factura_id is not null and not coalesce(r.es_retencion, false) and r.queda > 0
                           then format(', y a su factura (#%s) le quedan %s por cobrar', r.num, fn_bandeja_usd(r.queda)) else '' end);
      end if;
      return format('Es el depósito de un cobro que ya estaba anotado (el del %s por %s).', fn_bandeja_dia(v_f), fn_bandeja_usd(v_num));
    elsif x ? 'partida_apertura' then
      return 'Es algo que venía de QuickBooks, de antes del 1 de octubre: ya está contado en el saldo con que arrancó la app.';
    end if;
    v_id := coalesce(case when coalesce(x->>'asiento', '') ~ c_uuid then (x->>'asiento')::uuid end,
                     case when jsonb_typeof(x->'lineas') = 'array' and coalesce(x->'lineas'->0->>'asiento_id', '') ~ c_uuid
                          then (x->'lineas'->0->>'asiento_id')::uuid end,
                     (select rc.contabilizado_en from recibos rc
                       where rc.id = case when x->>'recibo' ~ '^-?[0-9]{1,18}$' then (x->>'recibo')::bigint end));
    select z.origen_tabla, z.origen_id, z.fecha_contable into r from asientos z where z.id = v_id;
    if r.origen_tabla = 'recibos' then
      v_n := coalesce((select count(distinct l->>'asiento_id') from jsonb_array_elements(case when jsonb_typeof(x->'lineas') = 'array' then x->'lineas'
                                                                                               else '[]'::jsonb end) l), 1);
      select coalesce(rc.fecha, r.fecha_contable), rc.total, p.nombre into v_f, v_num, v_obra
        from recibos rc left join proyectos p on p.id = rc.proyecto_id
       where rc.id = case when r.origen_id ~ '^-?[0-9]{1,18}$' then r.origen_id::bigint end;
      return case when v_n > 1 then format('Es su recibo, repartido entre %s obras (la misma foto, %s).', v_n, v_usd)
                  else format('Es su recibo: el del %s por %s%s.', fn_bandeja_dia(v_f), fn_bandeja_usd(coalesce(v_num, abs(p_monto))),
                              coalesce(', de la obra ' || v_obra, '')) end
             || case when m.estado = 'casado' then ' Se cambia lo que se había registrado por el recibo (el gasto queda una sola vez).' else '' end
             -- (24-dic, revisión) si aquel registro llevaba VARIOS gastos (C-F47), se dice que se sueltan
             || case when m.estado = 'casado' then coalesce((
                       select format(' Ojo: este cargo lo registraste con %s gastos de Operaciones (%s). Si lo cambias se sueltan, y esperan otra vez su cargo.',
                                     count(*), string_agg(fn_bandeja_usd(rs.total) || coalesce(' a ' || ps.nombre, ''), '; ' order by rs.id))
                         from asientos z
                         join recibos rs on (z.procedencia->'recibos_sin_foto') @> jsonb_build_array(jsonb_build_object('recibo', rs.id))
                                         or (z.procedencia->'recibos_ya_en_libro') @> to_jsonb(rs.id)
                         left join proyectos ps on ps.id = rs.proyecto_id
                        where z.id = m.asiento_id and z.procedencia ? 'recibos_sin_foto' and rs.contabilizado_en is distinct from v_id
                       having count(*) > 1), '') else '' end;
    elsif r.origen_tabla = 'cobros' then
      return format('Es el depósito de un cobro que ya estaba anotado (del %s).', fn_bandeja_dia(r.fecha_contable));
    elsif v_id is not null and exists (select 1 from prestamo_cuotas q where q.asiento_id = v_id) then
      return (select format('Es la cuota de %s del %s, que ya estaba registrada: se casa con ella.', p.prestamista, fn_bandeja_dia(q.fecha))
                from prestamo_cuotas q join prestamos p on p.id = q.prestamo_id where q.asiento_id = v_id limit 1);
    elsif v_id is not null then
      return format('Ya está en el libro: es el otro lado de un traspaso del %s (%s).', fn_bandeja_dia(r.fecha_contable), v_usd);
    end if;
  elsif v_fn = 'fn_banco_cobrar' and jsonb_typeof(a->'p_aplicaciones') = 'array' then
    v_n := (select count(*) from jsonb_array_elements(a->'p_aplicaciones') y where y ? 'factura_id' or y ? 'proyecto_id');
    select coalesce(sum(fn_bandeja_num(y->>'comision')), 0) into v_com from jsonb_array_elements(a->'p_aplicaciones') y where y ? 'comision';
    for x in select value from jsonb_array_elements(a->'p_aplicaciones') loop
      if x ? 'factura_id' then
        select fc.num, coalesce(fc.saldo_cxc, 0) as saldo, coalesce(fc.saldo_retencion, 0) as ret, p.nombre as obra into r
          from facturas_cobro fc left join proyectos p on p.id = fc.proyecto_id
         where fc.id = case when x->>'factura_id' ~ '^-?[0-9]{1,18}$' then (x->>'factura_id')::bigint end;
        v_num := coalesce(fn_bandeja_num(x->>'monto'), case when v_n = 1 then p_monto + v_com end);
        v_txt := v_txt || case
          when coalesce((x->>'es_retencion')::boolean, false)
            then format('la retención de la factura #%s de %s (%s)', r.num, coalesce(r.obra, 'una obra'), fn_bandeja_usd(v_num))
          when v_num < r.saldo
            then format('una parte de la factura #%s de %s (%s de los %s que le quedan: quedarían %s por cobrar)', r.num, coalesce(r.obra, 'una obra'),
                        fn_bandeja_usd(v_num), fn_bandeja_usd(r.saldo), fn_bandeja_usd(r.saldo - v_num))
          else format('la factura #%s de %s (%s)', r.num, coalesce(r.obra, 'una obra'), fn_bandeja_usd(v_num)) end;
      elsif x ? 'proyecto_id' then
        v_txt := v_txt || format('un anticipo de la obra %s (%s)', coalesce((select p.nombre from proyectos p where p.id = x->>'proyecto_id'), '?'),
                                 fn_bandeja_usd(coalesce(fn_bandeja_num(x->>'monto'), p_monto)));
      end if;
    end loop;
    if cardinality(v_txt) > 0 then
      return format('Es el cobro de %s.', array_to_string(v_txt, ' y de '))
             || case when v_com > 0 then format(' Pagaron con tarjeta: el procesador se quedó %s de comisión y llegaron %s.', fn_bandeja_usd(v_com), v_usd)
                     else '' end;
    end if;
  elsif v_fn = 'fn_banco_pagar_proveedor' then
    v_nom := (select pv.nombre from proveedores pv where pv.id = case when coalesce(a->>'p_proveedor', '') ~ c_uuid then (a->>'p_proveedor')::uuid end);
    if v_nom is not null then
      return case when p_monto < 0 then format('Es el pago a %s: %s (baja lo que le debes; su gasto ya entró con sus recibos).', v_nom, v_usd)
                  else format('Es un reembolso de %s: %s (contra lo que tenía a tu favor).', v_nom, v_usd) end;
    end if;
  elsif v_fn = 'fn_banco_duplicado' then
    return case when coalesce((a->>'p_es_el_mismo')::boolean, false) then 'Es el mismo movimiento que ya entró por otro lado: este no cuenta.'
                when m.estado = 'casado' then 'No es su recibo: es otra compra (las dos cuentan).'
                else 'Es otro movimiento, distinto del que ya estaba: los dos cuentan.' end;
  elsif v_fn = 'fn_banco_devolver' and coalesce(a->>'p_cobro', '') ~ c_uuid then
    select c.fecha, c.monto into v_f, v_num from cobros c where c.id = (a->>'p_cobro')::uuid;
    return format('Es un cheque que el banco devolvió: se deshace el cobro del %s por %s y la factura vuelve a quedar por cobrar.',
                  fn_bandeja_dia(v_f), fn_bandeja_usd(v_num));
  elsif v_fn = 'fn_prestamo_cuota' and coalesce(a->>'p_prestamo', '') ~ c_uuid then
    v_nom := (select p.prestamista from prestamos p where p.id = (a->>'p_prestamo')::uuid);
    if p_opcion->'pide' ?| array['p_capital', 'p_interes'] then
      return format('Es un pago a %s: %s. Dime cuánto bajó la deuda y cuánto fue de intereses (lo dice su estado de cuenta).',
                    coalesce(v_nom, 'un préstamo'), v_usd);
    end if;
    x := case when a ? 'p_capital' then jsonb_build_object('capital', a->>'p_capital', 'interes', a->>'p_interes') else m.propuesta->'particion' end;
    return format('Es la cuota de %s: %s%s.', coalesce(v_nom, 'un préstamo'), v_usd,
                  case when fn_bandeja_num(x->>'capital') is not null and fn_bandeja_num(x->>'interes') is not null
                       then format(' (%s bajan la deuda y %s son intereses)', fn_bandeja_usd(fn_bandeja_num(x->>'capital')),
                                   fn_bandeja_usd(fn_bandeja_num(x->>'interes'))) else '' end);
  end if;
  -- lo demás: el texto de c6, sin jerga y con el nombre de la obra donde trae su identificador
  v_t := coalesce(regexp_replace(fn_bandeja_llano(p_opcion->>'texto'), '[.:;, ]+$', ''), 'Lo que propone el banco');
  for r in select distinct p.id, p.nombre from regexp_matches(v_t, '\(([a-z0-9]+(?:-[a-z0-9]+)+)\)', 'g') g join proyectos p on p.id = g[1] loop
    v_t := replace(v_t, '(' || r.id || ')', '(' || r.nombre || ')');
  end loop;
  return v_t || '.';
end $$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_opcion_texto(jsonb, numeric, uuid) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_opcion_texto(jsonb, numeric, uuid) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_opcion_texto(jsonb, numeric, uuid) is 'c17: una opción de c6 en palabras llanas, por lo que HACE (su puerta y sus argumentos) y con el monto: sin códigos de cuenta ni nombres de funciones.';
$mx_l24$;

  v_paso := 'fn_bandeja_puerta(uuid,text,jsonb,text)';
  execute $mx_l24$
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
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_puerta(uuid, text, jsonb, text) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_puerta(uuid, text, jsonb, text) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_puerta(uuid, text, jsonb, text) is 'c17: llama a la puerta de c6 (o de c10) de una acción ya validada, con el motivo que se le dé (o ninguno). Lo que la puerta rechace, lo lanza. La usa fn_bandeja_hacer; por sí sola no deja rastro.';
$mx_l24$;

  v_paso := 'fn_bandeja_hacer(uuid,text,jsonb,jsonb)';
  -- (por tramos: de sus 643 líneas, 630 son las que ya están en la base; aquí van las otras)
  if (select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) from pg_proc p where p.oid = to_regprocedure('public.fn_bandeja_hacer(uuid,text,jsonb,jsonb)')) is distinct from '54c2b077348281263aedf0c4cc61a8b4' then
    v_l := string_to_array(replace((select p.prosrc from pg_proc p where p.oid = to_regprocedure('public.fn_bandeja_hacer(uuid,text,jsonb,jsonb)')), chr(13), ''), chr(10));
    execute $mx_l24$
create or replace function public.fn_bandeja_hacer(p_movimiento uuid, p_accion text, p_datos jsonb default '{}'::jsonb,
                                                   p_opciones jsonb default '{}'::jsonb)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
$mx_l24$ || array_to_string(v_l[2:354], chr(10)) || $mx_l24$
      select case when d ? 'recibos' then format('Son %s gastos de Operaciones que suman este cargo (%s).', jsonb_array_length(d->'recibos'), fn_bandeja_usd(abs(m.monto)))
                  else format('Es el gasto de Operaciones del %s por %s.', fn_bandeja_dia(coalesce(r.fecha, fn_fecha_miami(r.creado))), fn_bandeja_usd(abs(m.monto))) end
             || format(' No es de los recibos de esa tienda que esperan su cargo con otro total (%s): son otras compras (lo confirmó en la Bandeja)',
                    (select string_agg(format('%s del %s', fn_bandeja_usd(r2.total), fn_bandeja_dia(coalesce(r2.fecha, fn_fecha_miami(r2.creado)))), ', '
                                       order by coalesce(r2.fecha, fn_fecha_miami(r2.creado)), r2.id)
                       from recibos r2 where r2.id in (select t.x[1]::bigint from regexp_matches(v_fr->>'mensaje', 'el recibo (-?[0-9]{1,18}) del', 'g') t(x))))
$mx_l24$ || array_to_string(v_l[361:411], chr(10)) || $mx_l24$
      end if;
      -- (24-dic, revisión) SE REGISTRA CON LOS GASTOS QUE LO SUMAN y la puerta nombra otro recibo (de esa tienda, o parecido) que la tarjeta no había dicho
      -- (llegó después de abrirla): no se manda a corregir un total que está bien
      if v_propio is null and d ? 'recibos' and (v_fr->>'mensaje') ~ '^Puede ser su ticket con OTRO total' then
        v_sft := 'Hay otro recibo parecido, con otro total, que no estaba cuando abriste esto. No registré nada: míralo otra vez y contéstalo con ese a la vista.';
$mx_l24$ || array_to_string(v_l[412:637], chr(10)) || $mx_l24$
end $$;$mx_l24$;
  end if;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_hacer(uuid, text, jsonb, jsonb) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_hacer(uuid, text, jsonb, jsonb) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_hacer(uuid, text, jsonb, jsonb) is 'c17: «Así es»: valida una acción de la lista cerrada y la registra por la puerta de c6 (o de c10) que corresponde, SIEMPRE primero sin motivo: si la puerta frena (o esta capa: un depósito que el banco dice de un prestamista o del propio Edgar no entra como dinero de un cliente), devuelve lo que dijo (en llano) y la huella de ese freno, y un motivo solo lo levanta con ella. Devuelve {hecho: true, …} o {hecho: false, por_que, pide_motivo, freno, pide_obra, campos}; nada queda a medias. Deja el rastro en bandeja_hechos y, al cobrar, lo deja dicho en Proyectos. (C-F45) «Es mío, no de la empresa» en un depósito (personal con tipo «mio»): si c6 solo supone un pago a cuenta y nada por cobrar casa justo, entra en una llamada con su línea (la escrita, o la de la regla de ese remitente); si algo casa justo (fn_bandeja_deposito_exacto), frena siempre y lo dice (`exacto`), también para la devolución, el aporte y el otro ingreso. (Cierre de la revisión del 23-dic) El porqué de «es mío» pide al menos 3 letras o números (con menos, no registra y lo dice; el freno que hubiera sale igual, con su huella); si lo que casa justo es una factura que no está en el libro, el «Ojo» no manda a cobrarla (esa puerta la rechaza): dice que lo deje esperando y avise; y con fuente «solo» o «esperan» no entra lo que tiene un registro deshecho en Banco.';
$mx_l24$;

  v_paso := 'fn_bandeja_recomendar(uuid,jsonb)';
  -- (por tramos: de sus 745 líneas, 722 son las que ya están en la base; aquí van las otras)
  if (select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) from pg_proc p where p.oid = to_regprocedure('public.fn_bandeja_recomendar(uuid,jsonb)')) is distinct from '02dae640f016ebf924d68f7677f275ec' then
    v_l := string_to_array(replace((select p.prosrc from pg_proc p where p.oid = to_regprocedure('public.fn_bandeja_recomendar(uuid,jsonb)')), chr(13), ''), chr(10));
    execute $mx_l24$
create or replace function public.fn_bandeja_recomendar(p_movimiento uuid, p_ctx jsonb default null) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
$mx_l24$ || array_to_string(v_l[2:112], chr(10)) || $mx_l24$
  if m.monto < 0 and v_mot in ('ticket_en_bandeja', 'sin_ticket', 'otro_total') then
$mx_l24$ || array_to_string(v_l[114:455], chr(10)) || $mx_l24$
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
$mx_l24$ || array_to_string(v_l[456:724], chr(10)) || $mx_l24$
end $$;$mx_l24$;
  end if;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_recomendar(uuid, jsonb) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_recomendar(uuid, jsonb) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_recomendar(uuid, jsonb) is 'c17: LA recomendación de un movimiento pendiente (una o ninguna): {accion de la lista cerrada, datos, texto llano, porque, fuente (banco, app, memoria, ia, nombre), pide_obra, pide_motivo, pide, propuesta_ia (la propuesta pendiente de c8 de la que sale: se aprueba por su camino)}, o {aviso}, o {aviso, elige} (c6 ofrece varias opciones igual de válidas: se pregunta cuál), o nulo. La primera opción de c6 solo se recomienda si es la única de su puerta que no pide un porqué; un depósito de un prestamista se propone como préstamo antes de mirar facturas, y lo que sale hacia uno se avisa (es su cuota) antes que lo recordado; dinero del propio Edgar, nunca como el cobro de un cliente; un cobro ya anotado que espera su depósito, antes que cualquier factura; un pagador recordado sin factura que cuadre, se pregunta; lo recordado de un comercio no vale si la descripción de ahora sugiere otra cosa; lo que Edgar deshizo de ese movimiento no se le propone otra vez; y la obra de ese día (la de las horas de la cuadrilla o la de la visita) solo en un cargo que puede llevarla (si no, obra_no dice por qué y la obra se pide); lo del cliente de un pagador que Edgar ya dijo, por el monto exacto, se recomienda aunque otra factura tenga ese monto (C-F33); y un pago en línea de QuickBooks, con lo que c6 encontró entre lo que QuickBooks marcó pagado (una, se recomienda; varias, se pregunta; ninguna, se dice), sin las tarifas ni el aviso de un procesador (C-F36); y lo recordado de una persona por Zelle como dinero de Edgar («mío») se propone con un toque, sin pedir el porqué, salvo que algo por cobrar case justo con el depósito: entonces se avisa y no se propone (C-F45). No escribe nada. (Cierre de la revisión del 23-dic) Lo recordado de un comercio dice «No entró solo porque ya lo deshiciste una vez» también si se deshizo en Banco; y el aviso de un depósito que casa justo con una factura que no está en el libro no manda a «El pago de una factura». (24-dic) También si varios gastos suman el cargo (C-F47); y si el banco no nombra al comercio del único recibo de ese monto, pregunta si es el suyo (C-F50).';
$mx_l24$;

  v_paso := 'fn_bandeja_recibos(jsonb)';
  execute $mx_l24$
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
     where h.deshecho_el is null and h.accion in ('gasto', 'personal', 'contratista')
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
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_recibos(jsonb) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_recibos(jsonb) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_recibos(jsonb) is 'c17: el recibo que llega después de registrar su cargo en la Bandeja: le pide a c6 que lo mire, para que salga arriba con «Es su recibo» / «Es otra compra». No cambia nada sola (lo que Edgar contestó solo lo cambia él, de un toque): devuelve {esperan}. (C-F48) Mira también el cargo con un recibo que su tarjeta no enseña, y primero lo nuevo.';
$mx_l24$;

  v_paso := 'fn_bandeja_uniones(text[])';
  execute $mx_l24$
create or replace function public.fn_bandeja_uniones(p_origenes text[]) returns table (el timestamptz, o jsonb)
language plpgsql stable
set search_path = public, pg_temp
as $$
begin
  perform fn_bandeja_exigir_dueno();
  return query
  select u.creado_el,
         jsonb_strip_nulls(jsonb_build_object(
           'union', jsonb_build_object('recibo', u.recibo_id, 'movimiento_id', u.movimiento_id, 'fila', u.id, 'origen', u.origen,
                                       'tiene_foto', x.foto, 'anulado', case when x.anulado then true end),
           'movimiento_id', u.movimiento_id, 'fecha', mb.fecha, 'monto', mb.monto, 'descripcion', mb.descripcion,
           'texto', case u.origen
                      when 'no' then case when u.varios is not null then format('Dijiste que el cargo del %s por %s no es de estos gastos%s: %s.', fn_bandeja_dia(mb.fecha),
                                                                                fn_bandeja_usd(abs(mb.monto)), coalesce(' de ' || x.proveedor, ''), u.varios) else format('Dijiste que el gasto%s del %s y el cargo del %s son dos compras.',
                                            coalesce(' de ' || x.proveedor, ''), fn_bandeja_dia(x.fecha), fn_bandeja_dia(mb.fecha)) end
                      when 'toque' then format('Gasto%s que anotaste en Operaciones el %s (%s): dijiste que es el cargo del %s que ya '
                                               'estaba registrado. No moví el libro.', coalesce(' de ' || x.proveedor, ''),
                                               fn_bandeja_dia(x.fecha), coalesce(p.nombre, 'sin obra'), fn_bandeja_dia(mb.fecha))
                      else format('Gasto%s que anotaste en Operaciones el %s (%s): es el cargo del %s que ya estaba registrado. No moví '
                                  'el libro%s.', coalesce(' de ' || x.proveedor, ''), fn_bandeja_dia(x.fecha),
                                  coalesce(p.nombre, 'sin obra'), fn_bandeja_dia(mb.fecha),
                                  case when x.anulado then '' when x.archivo then '; su foto queda como comprobante'
                                       else '; si subes su foto queda como comprobante' end) end
                    || case when x.anulado then ' Ojo: ese gasto está anulado en Operaciones.' else '' end,
           'el', u.creado_el, 'asiento', a.numero))
    -- (C-F47) LO QUE SE CONTESTÓ EN UN SOLO TOQUE —el «no» de los gastos de una suma— es un renglón, con su único «Quitar»
    from (select u0.*, v.varios
            from puente_en_banco u0
            left join lateral (select string_agg(fn_bandeja_usd(r1.total), ' y ' order by n1.recibo_id) as varios, min(n1.recibo_id) as primero, count(*) as n
                                 from puente_en_banco n1 join recibos r1 on r1.id = n1.recibo_id
                                where u0.origen = 'no' and n1.origen = 'no' and n1.suelto_el is null and n1.movimiento_id = u0.movimiento_id
                                  and n1.creado_el = u0.creado_el having count(*) > 1) v on true
           where v.n is null or u0.recibo_id = v.primero) u
    join movimientos_banco mb on mb.id = u.movimiento_id
    join recibos r on r.id = u.recibo_id
    left join proyectos p on p.id = btrim(r.proyecto_id)
    left join asientos a on a.id = u.asiento_id
    cross join lateral (select nullif(btrim(r.proveedor), '') as proveedor, coalesce(r.fecha, fn_fecha_miami(r.creado)) as fecha,
                               nullif(btrim(r.ruta), '') is not null as archivo, coalesce(r.estado = 'anulado', false) as anulado,
                               (r.estado is distinct from 'anulado'
                                and (r.estado is distinct from 'sin_foto' or nullif(btrim(r.ruta), '') is not null)) as foto) x
   where u.origen = any (p_origenes) and u.suelto_el is null
     and (u.origen = 'no'
          or (a.camino not in ('reverso', 'reverso_automatico')
              and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso')))
     -- (23-dic, revisión) las de los últimos 14 días que valen (su cargo casado con ESE asiento); Y LA QUE TIENE EN ROJO EL
     -- CUADRE 26 de fn_bandeja_control (su sello, su cargo ya no registrado con ese asiento, o el gasto ya no dice lo mismo que
     -- el registro), POR VIEJA QUE SEA: lo que frena el cierre tiene que poder separarse desde la pantalla. Las tres
     -- condiciones son las de ese cuadre
     and ((u.creado_el > now() - interval '14 days'
           and (u.origen = 'no' or (mb.estado = 'casado' and mb.asiento_id = u.asiento_id)))
          or (u.origen <> 'no'
              and (u.sello is distinct from fn_puentes_en_banco_sello((select u9 from puente_en_banco u9 where u9.id = u.id))
                   or not (mb.estado = 'casado' and mb.asiento_id is not distinct from u.asiento_id)
                   or (r.estado is distinct from 'anulado'
                       and not coalesce((fn_puentes_en_banco_igual(u.recibo_id, u.asiento_id)->>'igual')::boolean, false)))));
end $$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_uniones(text[]) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_uniones(text[]) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_uniones(text[]) is 'c17: (C-F44) los renglones de las uniones de un gasto de Operaciones con su cargo ya registrado (por la rutina: solo; con el toque del dueño: toque) y de los pares de los que dijo «son dos compras» (no), de los últimos 14 días y mientras valgan (o más viejas, si tienen en rojo el cuadre 26), para fn_bandeja_leer. Solo lee. (C-F47) Los «no» de un mismo toque, en un renglón.';
$mx_l24$;

  v_paso := 'fn_bandeja_leer(jsonb)';
  -- (por tramos: de sus 663 líneas, 583 son las que ya están en la base; aquí van las otras)
  if (select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) from pg_proc p where p.oid = to_regprocedure('public.fn_bandeja_leer(jsonb)')) is distinct from 'efcb9cbc57b680f8496c9e962d636003' then
    v_l := string_to_array(replace((select p.prosrc from pg_proc p where p.oid = to_regprocedure('public.fn_bandeja_leer(jsonb)')), chr(13), ''), chr(10));
    execute $mx_l24$
create or replace function public.fn_bandeja_leer(p jsonb default '{}'::jsonb) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
$mx_l24$ || array_to_string(v_l[2:411], chr(10)) || $mx_l24$
  -- (24-dic, C-F47) las filas del control que cuestan (las de las sumas, que aquí no se enseñan, y la 28, la 64 y la 69, que se piden
  -- abajo) no se calculan: `leer`
  perform set_config('mx_bandeja.control', 'leer', true);
$mx_l24$ || array_to_string(v_l[412:438], chr(10)) || $mx_l24$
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
$mx_l24$ || array_to_string(v_l[439:467], chr(10)) || $mx_l24$
                         -- (24-dic, revisión) el de otro total que es LA FOTO DE UNO DE LOS GASTOS con que se registró (C-F47: el cargo de
                         -- varios): corregirle el total cambiaría el cargo entero por él, y las otras obras perderían su costo
                         'otro', (select nullif(concat_ws(' ',
                                           string_agg(format('El recibo de %s que llegó parece la foto del gasto %s, uno de los que registraste con este cargo: '
                                                             'si es el mismo, ese dinero está dos veces. Anula el recibo nuevo y ponle esa foto al gasto, en '
                                                             'Operaciones. No le cambies el total.', fn_bandeja_usd(fn_bandeja_num(z.total)), z.parte), ' ')
                                             filter (where z.parte is not null),
                                           case when bool_or(z.parte is null)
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
$mx_l24$ || array_to_string(v_l[473:589], chr(10)) || $mx_l24$
end $$;$mx_l24$;
  end if;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_leer(jsonb) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_leer(jsonb) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_leer(jsonb) is 'c17: lo que la Bandeja nueva lee: la tarjeta de cada movimiento pendiente (contraparte, recomendación y propuesta del «Dímelo»), los grupos de cargos con la recomendación de sus tarjetas (si coinciden) y los depósitos de un mismo pagador (uno a uno), lo registrado cuyo recibo llegó después y espera su respuesta, lo que entró solo y lo contestado (14 días, con sus tandas), lo recordado, las tarifas confirmadas y lo del control que el dueño tiene que saber (con lo que está anotado dos veces en Operaciones, de fn_bandeja_repetidos). Las recomendaciones van por reloj (ms: 2.5 s de fábrica) y por unidades (un grupo, entero): lo que no dio tiempo se devuelve en «faltan» y se pide otra vez con {ids}. Solo lee. (Cierre de la revisión del 23-dic) Su `config` trae también `solo_sin_foto` (la casilla de los gastos de Operaciones sin foto).';
$mx_l24$;

  v_paso := 'fn_bandeja_repetidos(jsonb)';
  execute $mx_l24$
create or replace function public.fn_bandeja_repetidos(p_fac jsonb default null)
returns table (orden int, recibo bigint, partes bigint[], detalle text, llano text, boton jsonb)
language plpgsql stable
set search_path = public, pg_temp
as $$
#variable_conflict use_column
declare
  v_fac jsonb := p_fac;
  v_sol bigint[]; v_otro bigint[];
begin
  if v_fac is null then
    select coalesce(jsonb_agg(to_jsonb(f)), '[]'::jsonb) into v_fac from fn_puentes_factura_partes() f;
  end if;
  -- LOS QUE ESPERAN COMO REPETIDOS (64) y no son un lado de una factura, y el otro recibo que nombra su motivo: por su número, que es
  -- barato (con el cruce directo la base repasaba los recibos dos veces, y su regla de lectura pregunta por cada uno)
  select array_agg(z.id), array_agg(z.otro) into v_sol, v_otro
    from (select case when d.documento_id ~ '^-?[0-9]{1,18}$' then d.documento_id::bigint end as id, substring(d.motivo from 'el recibo ([0-9]{1,18}):')::bigint as otro
            from puente_documentos d where d.tabla = 'recibos' and d.estado = 'pendiente' and d.codigo = 'duplicado') z
   where z.id is not null and not exists (select 1 from jsonb_to_recordset(v_fac) f(entero bigint, parte bigint) where z.id in (f.entero, f.parte));
  -- (si ese otro sigue vivo y sigue siendo igual —la misma foto, o el mismo número y total—, espera con razón)
  if v_sol is not null then
    with g as materialized (
           select r.id, nullif(btrim(r.ruta), '') as ruta, coalesce(r.proyecto_id, '') as proy, round(r.total, 2) as total,
                  nullif(regexp_replace(lower(coalesce(r.num_recibo, '')), '[^0-9a-z]', '', 'g'), '') as num
             from recibos r where r.id = any (v_sol || v_otro) and r.estado is distinct from 'anulado')
    select array_agg(s.id) into v_sol
      from unnest(v_sol, v_otro) z(id, otro) join g s on s.id = z.id
     where not exists (select 1 from g o where o.id = z.otro and o.id <> s.id and (o.ruta = s.ruta and (o.proy = s.proy or o.total = s.total)
                                                                                   or o.num = s.num and o.total = s.total));
  end if;
  -- (y de los que quedan, si es igual que CUALQUIER otro vivo: un solo repaso de los recibos para todos)
  if v_sol is not null then
    with s as materialized (
           select r.id, nullif(btrim(r.ruta), '') as ruta, coalesce(r.proyecto_id, '') as proy, round(r.total, 2) as total,
                  nullif(regexp_replace(lower(coalesce(r.num_recibo, '')), '[^0-9a-z]', '', 'g'), '') as num
             from recibos r where r.id = any (v_sol)),
         o as materialized (
           select r.id, btrim(r.ruta) as ruta, coalesce(r.proyecto_id, '') as proy, round(r.total, 2) as total, r.num_recibo
             from recibos r
            where r.estado is distinct from 'anulado' and (round(r.total, 2) = any (array(select s.total from s)) or btrim(r.ruta) = any (array(select s.ruta from s))))
    select array_agg(s.id) into v_sol
      from s
     where not exists (select 1 from o where o.id <> s.id and (o.ruta = s.ruta and (o.proy = s.proy or o.total = s.total)
                                                               or o.total = s.total and regexp_replace(lower(o.num_recibo), '[^0-9a-z]', '', 'g') = s.num));
  end if;
  if v_sol is null
     and not exists (select 1 from jsonb_to_recordset(v_fac) f(entero_dentro boolean, parte_dentro boolean) where f.entero_dentro or f.parte_dentro) then
    return;
  end if;
  return query
  with fac as materialized (
         select f.entero, bool_or(f.entero_dentro) as ed, bool_or(f.parte_dentro) as pd, array_agg(f.parte order by f.parte) as ps
           from jsonb_to_recordset(v_fac) f(entero bigint, parte bigint, entero_dentro boolean, parte_dentro boolean)
          group by f.entero
         having bool_or(f.entero_dentro) or bool_or(f.parte_dentro)),
       -- (cada uno de esos gastos, en una frase corta: «$60.10 a la obra», o «$60.10 de «Gasolina»»; sin obra, solo el monto)
       g as materialized (
         select r.id, r.total, nullif(btrim(r.num_recibo), '') as num, nullif(btrim(regexp_replace(coalesce(r.proveedor, ''), '\s+', ' ', 'g')), '') as tienda,
                case when p.nombre is null and not exists (select 1 from cuentas k where k.codigo = mc.cuenta and k.regla_obra = 'prohibida') then fn_bandeja_usd(r.total)
                     else fn_bandeja_suma_parte(jsonb_build_object('total', r.total, 'cuenta', mc.cuenta, 'obra', p.nombre)) end as frase
           from recibos r
           left join proyectos p on p.id = btrim(r.proyecto_id)
           left join mapeo_categoria_recibo mc on mc.categoria = lower(btrim(regexp_replace(coalesce(r.categoria, ''), '[[:space:]]+', ' ', 'g')))
          where r.id = any (array(select f.entero from fac f union select unnest(f.ps) from fac f union select unnest(v_sol)))),
       -- (y los de una factura que está dos veces: ¿ya tienen su cargo del banco?)
       cc as materialized (
         select i.id, fn_bandeja_recibo_con_cargo(i.id) as con
           from (select f.entero as id from fac f where f.ed and f.pd union select unnest(f.ps) from fac f where f.ed and f.pd) i),
       -- (¿y hay un cargo que es justo la suma de TODOS? Entonces lo más probable es que sean gastos distintos)
       jt as materialized (select distinct on (c.entero) c.entero, c.total from fn_bandeja_factura_cargo(v_fac) c order by c.entero, c.fecha),
       caso as (
         select f.*, array_to_string(f.ps, ' + ') as ids, cardinality(f.ps) as n,
                -- (¿las partes vivas suman la entera? Si alguna está anulada, no se dice qué lado sobra: puede ser el que quedó a medias)
                (select sum(round(x.total, 2)) from g x where x.id = any (f.ps)) = round(e.total, 2) as todas,
                'la ' || left(e.num, 40) || ' de «' || left(coalesce(e.tienda, 'sin tienda'), 60) || '»' as cual, e.frase as entera,
                (select c.con from cc c where c.id = f.entero) as ec, (select bool_or(c.con) from cc c where c.id = any (f.ps)) as pc,
                coalesce((select format(' —y el banco tiene un cargo de %s, justo lo que suman los %s: parecen gastos distintos—', fn_bandeja_usd(jt.total), cardinality(f.ps) + 1)
                            from jt where jt.entero = f.entero), '') as junta,
                -- (la salida, si no es la misma compra: fn_bandeja_unir, «distintas»)
                jsonb_build_object('num', left(e.num, 40), 'boton', format('Son %s gastos distintos', cardinality(f.ps) + 1), 'recibo', f.entero,
                  'op', jsonb_build_object('distintas', true, 'recibos', to_jsonb(array(select y.i from unnest(f.ps || f.entero) y(i) order by 1))),
                  -- (dice de qué factura: con dos o más, la caja sale debajo de todos los botones)
                  'confirma', format('De la %s de «%s»: voy a anotar que son %s gastos distintos. Cada uno cuenta en el libro (%s entre todos), y no te lo '
                                     'pregunto otra vez mientras no cambie ninguno. Si después ves que era la misma compra, anula en Operaciones lo que sobre.',
                                     left(e.num, 40), left(coalesce(e.tienda, 'sin tienda'), 60), cardinality(f.ps) + 1,
                                     fn_bandeja_usd(round(e.total, 2) + (select sum(round(x.total, 2)) from g x where x.id = any (f.ps))))) as salida,
                -- (hasta tres partes, una por una; con más, las dos primeras «y N más»)
                (select string_agg(case when y.k = 1 then '' when y.k = least(cardinality(f.ps), 3) then ' y ' else ', ' end
                                   || case when y.k = 3 and cardinality(f.ps) > 3 then (cardinality(f.ps) - 2) || ' más' else x.frase end, '' order by y.k)
                   from unnest(f.ps) with ordinality y(id, k) join g x on x.id = y.id where y.k <= 3) as partes
           from fac f join g e on e.id = f.entero)
  select 28, c.entero, null::bigint[], format('la entera es el recibo %s; las partes, %s', c.entero, c.ids),
         format(case when c.n = 1 then '%s, entera (%s) y además una de sus partes (%s)' else '%s, entera (%s) y además por partes (%s)' end, c.cual, c.entera, c.partes)
         || case when c.pc and not c.ec and c.todas then ' —de ser una sola compra, sobra la entera: sus partes ya tienen su cargo del banco—'
                 when c.ec and not c.pc then format(' —de ser una sola compra, %s: la entera ya tiene su cargo del banco—', case when c.n = 1 then 'sobra la parte' else 'sobran las partes' end)
                 else c.junta end, c.salida
    from caso c where c.ed and c.pd
  union all
  select 69, c.entero, case when c.pd then c.ps end,
         case when c.ed then format('las partes %s son de una factura que ya entró entera (recibo %s)', c.ids, c.entero)
              else format('el recibo %s es la factura entera de unas partes que ya entraron (%s)', c.entero, c.ids) end,
         case when c.ed then format(case when c.n = 1 then '%s ya entró al libro entera (%s), y su parte (%s) sigue esperando'
                                         else '%s ya entró al libro entera (%s), y sus partes (%s) siguen esperando' end, c.cual, c.entera, c.partes)
              when c.todas then format('%s ya entró al libro por partes (%s), y la entera (%s) sigue esperando', c.cual, c.partes, c.entera)
              else format(case when c.n = 1 then 'de %s ya entró al libro una de sus partes (%s), otra está anulada, y la entera (%s) sigue esperando'
                               else 'de %s ya entraron al libro %s (%s), otra está anulada, y la entera (%s) sigue esperando' end, variadic
                          case when c.n = 1 then array[c.cual, c.partes, c.entera] else array[c.cual, c.n || ' de sus partes', c.partes, c.entera] end) end
         || c.junta, c.salida
    from caso c where c.ed <> c.pd
  union all
  select 64, r.id, null, format('recibo %s (%s, %s)', r.id, coalesce(nullif(btrim(r.proveedor), ''), 'sin tienda'), fn_bandeja_usd(r.total)),
         case when x.tienda is null then 'uno que no dice la tienda' else 'el de «' || left(x.tienda, 60) || '»' end || ', ' || x.frase
         || coalesce(' (factura ' || left(x.num, 40) || ')', ''), null
    from g x join recibos r on r.id = x.id where x.id = any (v_sol);
end $$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_repetidos(jsonb) from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_repetidos(jsonb) to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_repetidos(jsonb) is 'c17: (C-F47) lo que puede estar anotado dos veces en Operaciones, caso a caso: la factura que está en el libro entera y además por partes (28), el lado que sigue esperando (69; los dos, con el botón «Son gastos distintos») y el recibo que espera como repetido de otro que ya no lo es (64), con la frase del control y la de la pantalla. La leen fn_bandeja_control y fn_bandeja_leer. No escribe nada.';
$mx_l24$;

  v_paso := 'fn_bandeja_control()';
  execute $mx_l24$
create or replace function public.fn_bandeja_control()
returns table (orden int, control text, nivel text, ok boolean, filas bigint, esperadas bigint, detalle text)
language sql stable
set search_path = public, pg_temp
as $$
  with ve as (select current_user not in ('authenticated', 'anon', 'service_role') or coalesce(es_dueno(), false) as si),
       cfg as (select * from bandeja_config where id = 1),
       vivo as (select h.*, mb.estado as mov_estado, mb.asiento_id as mov_asiento, mb.descripcion, mb.fecha, mb.desc_norm
                  from bandeja_hechos h left join movimientos_banco mb on mb.id = h.movimiento_id
                 where h.deshecho_el is null),
       -- (C-F47: lo que dicen el 28, el 69 y el 64, caso a caso; para `leer` no se mira aquí: fn_bandeja_leer lo pide ella)
       rep as materialized (select x.* from fn_bandeja_repetidos() x where coalesce(current_setting('mx_bandeja.control', true), '') <> 'leer')
  select z.orden, z.control, z.nivel, z.ok, z.filas, z.esperadas, z.detalle
    from ve
    cross join lateral (
      select 10 as orden, 'bandeja: la configuración (una fila)'::text as control, 'cuadre'::text as nivel,
             (select count(*) from cfg) = 1 as ok, (select count(*) from cfg) as filas, 1::bigint as esperadas,
             case when (select count(*) from cfg) <> 1 then 'falta la fila de bandeja_config: vuelve a pegar c17-bandeja.sql' end as detalle
      union all
      -- 20: lo que entró solo es SOLO lo permitido: un cargo de un comercio, de algo personal o de un gasto que NO lleva obra,
      --     y que no va a un prestamista (el tope de entonces no se sabe: se mira el máximo que la tabla deja poner)
      select 20, 'bandeja: nada entró solo fuera de lo permitido', 'cuadre', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → deshazlo en la Bandeja (Registrado solo → Deshacer) y avisa' end
        from (select count(*) as n, left(string_agg(format('%s %s «%s»', v.fecha, v.monto, coalesce(v.descripcion, '')), '; '), 1200) as d
                from vivo v
               where v.id in (select w.hecho_id from fn_bandeja_solo_de_mas() w)) t
      union all
      -- 25 (20-dic, C-F43): NINGÚN GASTO DE OPERACIONES ESTÁ DOS VECES EN EL LIBRO: el que entró por el cargo de su banco (un asiento
      --     vivo del banco lo enlaza: procedencia.recibos_sin_foto) no tiene además su asiento propio (el de su puente), ni lo
      --     enlazan dos asientos vivos. La puerta del banco y el puente de c3 no lo dejan pasar; si pasara, aquí se ve (y frena el cierre)
      select 25, 'bandeja: ningún gasto de Operaciones está dos veces en el libro', 'cuadre', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → deshaz el registro de uno de esos cargos (en la Bandeja o en Banco) y avisa' end
        from (select count(*) as n, left(string_agg(format('el recibo %s, %s', y.recibo, y.que), '; '), 1200) as d
                from (select e.recibo,
                             case when count(*) > 1 then format('enlazado en %s asientos del banco (%s)', count(*), string_agg(e.numero, ', '))
                                  else format('enlazado en el asiento %s y además con su asiento propio (%s)', min(e.numero), min(e.propio)) end as que
                        from (select l.recibo, l.numero,
                                     (select p.numero from asientos p
                                       where p.origen_tabla = 'recibos' and p.origen_id = l.recibo
                                         and p.camino not in ('reverso', 'reverso_automatico')
                                         and not exists (select 1 from asientos z where z.reversa_a = p.id and z.camino = 'reverso')
                                       limit 1) as propio
                                from (select x.v->>'recibo' as recibo, a.numero
                                        from asientos a
                                        cross join lateral jsonb_array_elements(case when jsonb_typeof(a.procedencia->'recibos_sin_foto') = 'array'
                                                                                     then a.procedencia->'recibos_sin_foto' else '[]'::jsonb end) as x(v)
                                       where a.procedencia ? 'recibos_sin_foto' and a.origen_tabla = 'movimientos_banco'
                                         and a.camino not in ('reverso', 'reverso_automatico')
                                         and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso')
                                      union all
                                      -- (23-dic, C-F44) y los enlaces de la tabla: el gasto unido a un cargo que ya estaba registrado
                                      select u.recibo_id::text, a.numero
                                        from puente_en_banco u
                                        join asientos a on a.id = u.asiento_id
                                       where u.suelto_el is null and u.origen <> 'no'
                                         and a.camino not in ('reverso', 'reverso_automatico')
                                         and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso')) l) e
                       group by e.recibo
                      having count(*) > 1 or min(e.propio) is not null) y) t
      union all
      -- 26 (23-dic, C-F44): LOS GASTOS UNIDOS A UN CARGO YA REGISTRADO SIGUEN DICIENDO LO MISMO que su registro. De cada unión
      --     que vale (su fila sin soltar, el asiento del cargo vivo): la fila es la que se escribió (su sello), el cargo sigue
      --     casado con ESE asiento, y el gasto dice lo mismo que el registro (lo dice c3: la cuenta de su categoría, su obra y
      --     su CO, una sola línea por su monto). El gasto que cambió después de unirse deja esto en rojo (y frena el cierre)
      --     hasta que Edgar lo separe o lo corrija; el anulado o el que ya no existe son del aviso 66
      select 26, 'bandeja: los gastos unidos a un cargo ya registrado siguen diciendo lo mismo', 'cuadre', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → en la Bandeja, sepáralo con «Separar» en la lista que se dice de cada uno, o corrige el gasto o el registro' end
        from (select count(*) as n,
                     left(string_agg(format('recibo %s, asiento %s: %s (está en %s)', e.recibo_id, e.numero, e.que, e.donde), '; '), 1200) as d
                from (select u.recibo_id, a.numero,
                             -- (23-dic, revisión) DÓNDE ESTÁ en la pantalla: lo que unió la rutina, en «Registrado solo»; lo que
                             -- Edgar unió con su toque, en «Lo que contestaste estos días» (antes mandaba siempre a «Registrado
                             -- solo»). fn_bandeja_uniones las trae aunque tengan más de 14 días
                             case when u.origen = 'solo' then '«Registrado solo»' else '«Lo que contestaste estos días»' end as donde,
                             case when u.sello is distinct from fn_puentes_en_banco_sello(u) then 'su fila no es la que se escribió'
                                  when not exists (select 1 from movimientos_banco mb
                                                    where mb.id = u.movimiento_id and mb.estado = 'casado' and mb.asiento_id = u.asiento_id)
                                    then 'su cargo ya no está registrado con ese asiento'
                                  when r.id is not null and r.estado is distinct from 'anulado'
                                       and not coalesce((fn_puentes_en_banco_igual(u.recibo_id, u.asiento_id)->>'igual')::boolean, false)
                                    then 'el gasto ya no dice lo mismo que el registro (su total, su obra, su CO o su categoría)' end as que
                        from puente_en_banco u
                        join asientos a on a.id = u.asiento_id
                        left join recibos r on r.id = u.recibo_id
                       where u.suelto_el is null and u.origen <> 'no'
                         and a.camino not in ('reverso', 'reverso_automatico')
                         and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso')) e
               where e.que is not null) t
      union all
      -- 27 (C-F47): NINGÚN CARGO REGISTRADO A MANO ES ADEMÁS LA SUMA DE GASTOS QUE YA ENTRARON POR SU RECIBO: ese dinero está dos veces.
      --     Mientras los gastos no han entrado (esperan su foto, o frenados por la suma) no hay nada doble: es el aviso 67
      --     (La Bandeja no enseña del control ni esta fila ni la 67 ni la 68: las sumas las enseña con sus botones, de fn_bandeja_en_banco.
      --     Cuando pregunta ella, `leer`, no se calculan: hacían la regla de las sumas otra vez en CADA llamada. Ni la 28, la 69 y la 64,
      --     que SÍ enseña: las lee ella misma, en llano, de fn_bandeja_repetidos)
      select t.o, t.c, t.v, t.n = 0, t.n, 0, case when t.n > 0 then t.d || ' → contéstalo en la Bandeja: sale arriba, con sus botones' end
        from (select q.o, q.c, q.v, count(z.que) as n, left(string_agg(z.que, '; '), 1200) as d
                from (values (27, 'bandeja: ningún cargo registrado a mano está además en sus gastos sueltos (una suma)', 'cuadre', true),
                             (67, 'bandeja: ningún cargo registrado a mano espera que digas si es la suma de varios gastos', 'aviso', false)) q(o, c, v, dentro)
                left join (select s.movimiento,
                                  format('%s %s = gastos %s', mb.fecha, mb.monto, (select string_agg(y->>'recibo', ' + ' order by y->>'recibo') from jsonb_array_elements(s.partes) y)) as que,
                                  exists (select 1 from jsonb_array_elements(s.partes) y join asientos ap on ap.origen_tabla = 'recibos' and ap.origen_id = y->>'recibo'
                                           where ap.camino not in ('reverso', 'reverso_automatico')
                                             and not exists (select 1 from asientos z where z.reversa_a = ap.id and z.camino = 'reverso')) as dentro
                             from fn_bandeja_suma(null, null, true) s join movimientos_banco mb on mb.id = s.movimiento) z on z.dentro = q.dentro
               group by q.o, q.c, q.v) t
       where coalesce(current_setting('mx_bandeja.control', true), '') <> 'leer'
      union all
      -- 28 (C-F47): NINGUNA FACTURA ESTÁ EN EL LIBRO ENTERA Y ADEMÁS POR PARTES: ese dinero puede estar dos veces. Se anula un lado, o se
      --     dice que son gastos distintos (queda escrito, y ya no cuenta aquí)
      -- 69 (aviso): y el lado que espera, cuando el otro ya entró, no se queda así para siempre sin que se diga
      --     (caso a caso, en fn_bandeja_repetidos, con el 64: los tres salen también en la pantalla, y fn_bandeja_leer los pide ahí)
      select q.o, q.c, q.v, count(r.orden) = 0, count(r.orden), 0,
             case when count(r.orden) > 0 then left(string_agg(r.detalle, '; ' order by r.recibo), 1200) || q.que end
        from (values (28, 'bandeja: ninguna factura está en el libro entera y además por partes', 'cuadre', ' → si es la misma compra, anula en Operaciones el lado que no vale; si son gastos distintos, dilo arriba en la Bandeja, con su botón'),
                     (69, 'bandeja: ningún gasto espera siendo la misma factura que otros que ya entraron', 'aviso', ' → si es la misma compra, anúlalo en Operaciones; si son gastos distintos, dilo arriba en la Bandeja, con su botón')) q(o, c, v, que)
        left join rep r on r.orden = q.o
       where coalesce(current_setting('mx_bandeja.control', true), '') <> 'leer'
       group by q.o, q.c, q.v, q.que
      union all
      -- 68 (aviso, C-F47): NINGÚN RECIBO CON FOTO ESPERA POR UNA SUMA QUE NO SE PREGUNTA EN NINGÚN SITIO: lo que c3 dejó en en_suma tiene que
      --     estar en una de las sumas de HOY (el aviso 67 y las tarjetas salen de ahí mismo)
      select 68, 'bandeja: ningún recibo con foto espera por una suma que ya no es', 'aviso', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → toca «Casar otra vez» en la Bandeja: entran al libro' end
        from (select count(*) as n, left(string_agg('recibo ' || d.documento_id, ', ' order by d.documento_id), 600) as d
                from puente_documentos d
               where d.tabla = 'recibos' and d.estado = 'pendiente' and d.codigo = 'en_suma'
                 and not exists (select 1 from fn_bandeja_suma(null, null, true) s cross join lateral jsonb_array_elements(s.partes) y where y->>'recibo' = d.documento_id)) t
       where coalesce(current_setting('mx_bandeja.control', true), '') <> 'leer'
      union all
      -- 30: una propuesta del «Dímelo» aprobada tiene su registro
      select 30, 'bandeja: cada propuesta aprobada del «Dímelo» tiene su registro', 'cuadre', t.n = 0, t.n, 0,
             case when t.n > 0 then format('%s propuesta(s) aprobada(s) sin su registro en bandeja_hechos', t.n) end
        from (select count(*) as n from bandeja_dimelo q
               where q.estado = 'aprobada' and not exists (select 1 from bandeja_hechos h where h.id = q.hecho_id)) t
      union all
      -- 40: permisos: ninguna función de la capa es SECURITY DEFINER, las tablas con RLS, y anon no ejecuta nada
      select 40, 'bandeja: permisos (sin SECURITY DEFINER, RLS, nada para anon)', 'cuadre', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → vuelve a pegar c17-bandeja.sql' end
        from (select count(*) as n, left(string_agg(x.que, '; '), 1200) as d
                from (select 'SECURITY DEFINER: ' || p.proname as que
                        from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%' and p.prosecdef
                      union all
                      select 'anon ejecuta ' || p.proname
                        from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%'
                         and has_function_privilege('anon', p.oid, 'execute')
                      union all
                      select 'la API ejecuta ' || p.proname
                        from pg_proc p where p.pronamespace = 'public'::regnamespace
                         and p.proname in ('fn_bandeja_dimelo_contexto', 'fn_bandeja_dimelo_guardar', 'fn_bandeja_solo_programado',
                                           'fn_bandeja_precondiciones', 'fn_bandeja_guarda', 'fn_bandeja_sin_datos', 'fn_bandeja_sin_datos_jsonb',
                                           'fn_bandeja_freno_c8')
                         and (has_function_privilege('authenticated', p.oid, 'execute') or has_function_privilege('service_role', p.oid, 'execute'))
                      union all
                      select 'sin RLS: ' || k.relname
                        from pg_class k where k.relnamespace = 'public'::regnamespace
                         and k.relname in ('bandeja_config', 'bandeja_memoria', 'bandeja_dimelo', 'bandeja_hechos') and not k.relrowsecurity
                      union all
                      select 'anon lee ' || k.relname
                        from pg_class k where k.relnamespace = 'public'::regnamespace
                         and k.relname in ('bandeja_config', 'bandeja_memoria', 'bandeja_dimelo', 'bandeja_hechos')
                         and (has_table_privilege('anon', k.oid, 'select') or has_table_privilege('service_role', k.oid, 'select'))) x) t
      union all
      -- 45 (C-F3): la puerta de la IA de antes (c8: fn_contador_clasificar) trae el candado del prestamista: pregunta a
      --     fn_bandeja_freno_c8 antes de registrar. Si alguien vuelve a pegar una c8-contador.sql anterior al 5-dic, el candado
      --     se va sin avisar (la pantalla seguiría sin pintar el botón solo mientras la Bandeja nueva cargue): aquí se ve
      select 45, 'bandeja: el freno del prestamista está también en la puerta de la IA de antes', 'cuadre', t.ok, case when t.ok then 0 else 1 end, 0,
             case when not t.ok then 'fn_contador_clasificar (c8) no pregunta a fn_bandeja_freno_c8: la cuota de un préstamo puede entrar '
                                     'entera como un gasto por «Según la IA · ✓ Así es» → pega la c8-contador.sql de hoy (o el arreglo '
                                     'docs/conta/arreglos/2026-12-05-freno-prestamista.sql)' end
        from (select coalesce((select p.prosrc ~ 'fn_bandeja_freno_c8\(\$1, \$2\)'
                                 from pg_proc p
                                where p.oid = to_regprocedure('public.fn_contador_clasificar(uuid,uuid,jsonb,text,boolean,uuid)')), false)
                     and to_regprocedure('public.fn_bandeja_freno_c8(uuid,jsonb)') is not null as ok) t
      union all
      -- 50: una regla «que entre solo» es de un comercio, y de algo personal o de un gasto que no lleva obra (lo impide la
      --     tabla, salvo la regla de la cuenta, que puede cambiar después; aquí se ve)
      select 50, 'bandeja: las reglas «que entre solo» son de comercios y no llevan obra', 'cuadre', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → apágala en la Bandeja (Lo que recuerdo)' end
        from (select count(*) as n, left(string_agg(bm.clave, '; '), 600) as d
                from bandeja_memoria bm
               where bm.solo and not (bm.clase = 'comercio' and bm.accion in ('gasto', 'personal') and not (bm.datos ? 'obra')
                                      -- (C-F30: ni el material a la bodega)
                                      and coalesce(bm.datos->>'cuenta', '') not like '13%'
                                      and (bm.accion = 'personal'
                                           or (select k.regla_obra from cuentas k where k.codigo = bm.datos->>'cuenta') is distinct from 'obligatoria'))) t
      union all
      -- 60 (aviso): lo registrado que alguien des-casó por otro lado (sigue marcado como hecho)
      select 60, 'bandeja: lo registrado sigue como se dejó', 'aviso', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → se des-casó fuera de la Bandeja: vuelve a contestarlo allí' end
        from (select count(*) as n, left(string_agg(format('%s %s «%s»', v.fecha, v.monto, coalesce(v.descripcion, '')), '; '), 1200) as d
                from vivo v
               where v.mov_estado is null or v.mov_estado = 'pendiente' or v.mov_asiento is distinct from v.asiento_id) t
      union all
      -- 64 (aviso; 24-dic, revisión): NINGÚN RECIBO ESPERA COMO REPETIDO DE OTRO QUE YA NO ESTÁ. Al anular o corregir el otro, c3 lo planea
      --     otra vez solo; el que siga aquí no entra al libro y nadie lo decía
      select 64, 'bandeja: ningún recibo espera como repetido de otro que ya no vale', 'aviso', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → toca «Casar otra vez» en la Bandeja. Si sigue aquí, al otro le cambiaron el total: si es la '
                                           'misma compra, anula este; si es otra, ábrelo en Operaciones, escribe en su nota que es otra compra y guárdalo, y entra' end
        from (select count(*) as n, left(string_agg(r.detalle, '; ' order by r.recibo), 900) as d from rep r where r.orden = 64) t
       where coalesce(current_setting('mx_bandeja.control', true), '') <> 'leer'
      union all
      -- 65 (aviso): lo registrado cuyo recibo llegó después y espera a Edgar (el gasto está dos veces hasta que diga; c6 lo
      --     tiene en rojo en su control: aquí se dice dónde se contesta)
      select 65, 'bandeja: ningún recibo esperando por lo ya registrado', 'aviso', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → abre la Bandeja: salen arriba con «Es su recibo» / «Es otra compra»' end
        from (select count(*) as n, left(string_agg(format('%s %s «%s»', mb.fecha, mb.monto, coalesce(mb.descripcion, '')), '; '), 1200) as d
                from movimientos_banco mb
               where mb.estado = 'casado' and mb.propuesta->>'motivo' = 'llego_su_ticket') t
      union all
      -- 66 (aviso; 20-dic, C-F43): el gasto de Operaciones con que entró un cargo cambió después (su total, su obra, su CO o su
      --     categoría: lo dice c3, «en_banco_cambio»), se anuló o ya no existe. El cargo sigue registrado como entró
      select 66, 'bandeja: los gastos de Operaciones con que entró un cargo siguen como entonces', 'aviso', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → si ese cargo ya no es de ese gasto, deshaz su registro (en la Bandeja, o en Banco) y contéstalo otra vez' end
        from (select count(*) as n, left(string_agg(format('asiento %s, recibo %s: %s', e.numero, e.recibo, e.que), '; '), 1200) as d
                from (select a.numero, x.v->>'recibo' as recibo,
                             case when r.id is null then 'ya no existe'
                                  when r.estado = 'anulado' then 'está anulado en Operaciones (el cargo sigue registrado: el dinero salió)'
                                  else 'cambió después de entrar (su total, su obra, su CO o su categoría)' end as que
                        from asientos a
                        cross join lateral jsonb_array_elements(case when jsonb_typeof(a.procedencia->'recibos_sin_foto') = 'array'
                                                                     then a.procedencia->'recibos_sin_foto' else '[]'::jsonb end) as x(v)
                        left join recibos r on r.id = (case when x.v->>'recibo' ~ '^-?[0-9]{1,18}$' then (x.v->>'recibo')::bigint end)
                       where a.procedencia ? 'recibos_sin_foto' and a.origen_tabla = 'movimientos_banco'
                         and a.camino not in ('reverso', 'reverso_automatico')
                         and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso')
                         and (r.id is null or r.estado = 'anulado'
                              or exists (select 1 from puente_documentos d
                                          where d.tabla = 'recibos' and d.documento_id = r.id::text and d.codigo = 'en_banco_cambio'))
                      union all
                      -- (23-dic, C-F44) y el gasto UNIDO a un cargo que ya estaba registrado (la tabla del enlace)
                      select a.numero, u.recibo_id::text,
                             case when r.id is null then 'ya no existe'
                                  when r.estado = 'anulado' then 'está anulado en Operaciones (el cargo sigue registrado: el dinero salió)'
                                  else 'cambió después de unirse (su total, su obra, su CO o su categoría)' end
                        from puente_en_banco u
                        join asientos a on a.id = u.asiento_id
                        left join recibos r on r.id = u.recibo_id
                       where u.suelto_el is null and u.origen <> 'no'
                         and a.camino not in ('reverso', 'reverso_automatico')
                         and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso')
                         and (r.id is null or r.estado = 'anulado'
                              or exists (select 1 from puente_documentos d
                                          where d.tabla = 'recibos' and d.documento_id = r.id::text and d.codigo = 'en_banco_cambio'))) e) t
      union all
      -- 70 (aviso): dinero de un préstamo registrado sin que el préstamo esté dado de alta
      select 70, 'bandeja: los préstamos recibidos están dados de alta', 'aviso', t.n = 0, t.n, 0,
             case when t.n > 0 then t.d || ' → da de alta el préstamo con su contrato (fn_prestamo_guardar, en el SQL Editor): sin eso sus cuotas no se reparten entre capital e intereses' end
        from (select count(*) as n, left(string_agg(format('%s %s de %s', v.fecha, v.monto, coalesce(v.datos->>'prestamista', '?')), '; '), 800) as d
                from vivo v
               where v.accion = 'prestamo' and not (v.datos ? 'prestamo_id') and not (v.datos ? 'linea')
                 and not exists (select 1 from prestamos p
                                  where position(upper(btrim(p.prestamista)) in upper(coalesce(v.datos->>'prestamista', '¿'))) > 0
                                     or position(upper(btrim(coalesce(v.datos->>'prestamista', '¿'))) in upper(p.prestamista)) > 0)) t
      union all
      -- 80 (aviso): la tarea que registra sola falló la última vez
      --     (23-dic, revisión) o no pudo registrar ALGÚN cargo (cada uno va aparte: los demás entraron) que sigue esperando:
      --     cuál y por qué (solo_ultimo → fallidas; el gasto que no pudo unir a su cargo ya registrado, mientras espere su foto)
      select 80, 'bandeja: la tarea que registra sola', 'aviso', (select (c.solo_ultimo->>'error') is null from cfg c) and f.n = 0, f.n, 0,
             nullif(concat_ws('; ',
                      (select 'la última corrida falló: ' || (c.solo_ultimo->>'error') from cfg c where c.solo_ultimo ? 'error'),
                      case when f.n > 0 then format('%s que la última corrida no pudo registrar y sigue(n) esperando: %s', f.n, f.d) end), '')
        from (select count(*) as n,
                     left(string_agg(format('%s %s «%s» (%s)', mb.fecha, mb.monto, coalesce(mb.descripcion, ''), y.e->>'error'), '; '
                                     order by mb.fecha, abs(mb.monto), mb.id), 1200) as d
                from cfg c
                cross join lateral jsonb_array_elements(case when jsonb_typeof(c.solo_ultimo->'fallidas') = 'array'
                                                             then c.solo_ultimo->'fallidas' else '[]'::jsonb end) y(e)
                join movimientos_banco mb on mb.id::text = y.e->>'movimiento_id'
               where case when y.e ? 'recibo'
                          then exists (select 1 from puente_documentos pd
                                        where pd.tabla = 'recibos' and pd.documento_id = y.e->>'recibo'
                                          and pd.estado = 'pendiente' and pd.codigo = 'sin_foto')
                          else mb.estado = 'pendiente' end) f
      union all
      -- 90 (aviso): lo de la IA (c8) que sigue pendiente en un movimiento que la Bandeja ya registró (la pantalla lo cierra
      --     al abrirse, y la tarea lo suyo; si queda, el cierre del mes lo cuenta como «esperando tu toque»)
      select 90, 'bandeja: ninguna propuesta de la IA abierta en lo ya registrado', 'aviso', t.n = 0, t.n, 0,
             case when t.n > 0 then format('%s propuesta(s) de la IA siguen pendientes en movimientos que ya se registraron desde la Bandeja → abre la Bandeja con el código del teléfono: se cierran solas', t.n) end
        from (select count(*) as n from contador_propuestas q
               where q.estado = 'pendiente'
                 and exists (select 1 from vivo v where v.movimiento_id = q.movimiento_id and v.mov_estado is distinct from 'pendiente'
                                                    and v.mov_estado is not null)) t
    ) z
   where ve.si
$$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_control() from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_control() to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_control() is 'c17: el control de la Bandeja nueva: la configuración, que nada entró solo fuera de lo permitido (nunca algo de obra), que cada propuesta aprobada tiene su registro, los permisos, que la puerta de la IA de antes trae el freno del prestamista (45, C-F3) y las reglas «que entre solo» (cuadres), y lo registrado que se des-casó por fuera, los recibos que llegaron después y esperan, los préstamos sin dar de alta, la tarea y lo de la IA que quedó abierto en lo ya registrado (avisos). (C-F47) Y que ningún cargo registrado a mano esté además en sus gastos sueltos, ni una factura entera y por partes (27 y 28, cuadres); con las sumas por contestar y los recibos que esperan de más (67, 68 y 69, avisos).';
$mx_l24$;

-- ---------------------------------------------------------------------
-- 5 · EL AVISO DE LOS RECIBOS, que ahora mira también los que se borran (el
--     que esperaba como repetido de uno borrado se mira otra vez). Un
--     disparador así no se puede cambiar en su sitio: se quita y se pone, y
--     para eso pide la tabla de recibos, que queda parada hasta que acaba el
--     bloque (las marcas, el sello y las comprobaciones: de la mitad a dos
--     tercios de lo que tarda). Va casi al final por eso. Si la app la está
--     usando, espera cinco segundos como mucho, lo dice en llano y no se
--     toca nada. Si ya es el de hoy, ni la pide.
-- ---------------------------------------------------------------------
  v_paso := 'el aviso de los recibos'; v_quien := 'la app abierta en algún aparato estaba usando los recibos';
  if not v_ya then
    execute $mx_l24$drop trigger if exists trg_puente_recibos_despues on public.recibos;$mx_l24$;
    execute $mx_l24$create constraint trigger trg_puente_recibos_despues
      after insert or update or delete on public.recibos
      deferrable initially deferred
      for each row execute function public.fn_puente_recibos_despues();$mx_l24$;
  end if;

-- ---------------------------------------------------------------------
-- 6 · LAS TRES MARCAS, lo último que se pone: la base solo dice que tiene
--     este arreglo cuando todo lo de arriba entró.
-- ---------------------------------------------------------------------
  v_paso := 'fn_puente_version()';
  execute $mx_l24$
create or replace function public.fn_puente_version()
returns bigint
language sql
immutable
set search_path = public, pg_temp
as $$ select 2026122401::bigint $$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_puente_version() from public, anon, authenticated, service_role;
$mx_l24$;

  v_paso := 'fn_banco_version()';
  execute $mx_l24$
create or replace function public.fn_banco_version()
returns bigint
language sql
immutable
set search_path = public, pg_temp
as $$ select 2026122401::bigint $$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_banco_version() from public, anon, authenticated, service_role;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_banco_version()                       is 'c6: la marca de esta versión del banco (AAAAMMDDNN).';
$mx_l24$;

  v_paso := 'fn_bandeja_version()';
  execute $mx_l24$
create or replace function public.fn_bandeja_version() returns bigint
language sql immutable
set search_path = public, pg_temp
as $$ select 2026122401::bigint $$;
$mx_l24$;
  execute $mx_l24$
revoke execute on function public.fn_bandeja_version() from public, anon, service_role;
$mx_l24$;
  execute $mx_l24$
grant  execute on function public.fn_bandeja_version() to authenticated;
$mx_l24$;
  execute $mx_l24$
comment on function public.fn_bandeja_version() is 'c17: la marca de la versión pegada de c17-bandeja.sql.';
$mx_l24$;

-- ---------------------------------------------------------------------
-- 7 · LAS HUELLAS del banco y del libro se sellan otra vez (solo si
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
    perform public.fn_libro_huellas_sellar('c3-puentes.sql, c6-banco.sql y c17-bandeja.sql (arreglo del 24-dic-2026)');
    v_sello := true;
  end if;
  perform set_config('mx_l24.sello', case when v_sello then 'si' else 'no' end, true);
end;

-- ---------------------------------------------------------------------
-- 8 · LO QUE SE COMPRUEBA EN LA BASE. Si algo no sale como se espera, se
--     para con un error y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
  v_paso := 'la comprobación del final';
declare
  v_filas text[] := '{}';
  v_n     bigint;
  v_t     bigint;
  v_per   text;
  v_pen   bigint;
  v_reg   bigint;
  v_dob   bigint;
  v_mas   numeric;
begin
  if public.fn_puente_version() is distinct from 2026122401 or public.fn_banco_version() is distinct from 2026122401
     or public.fn_bandeja_version() is distinct from 2026122401 then
    raise exception using errcode = 'MX000',
      message = c_no || format('las marcas no quedaron como deja este arreglo. Avisa (para quien lo revise: quedaron en %s, %s y %s).',
                               public.fn_puente_version(), public.fn_banco_version(), public.fn_bandeja_version());
  end if;
  v_filas := v_filas || case when v_ya then 'ok: ya tenía este arreglo (los puentes, el banco y la Bandeja de hoy): no se cambió nada'
                             else 'ok: PUESTO: los puentes, el banco y la Bandeja ya son los de hoy, los tres a la vez' end;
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
  v_filas := v_filas || format('ok: las %s funciones de este arreglo son las de las capas de hoy, con sus permisos y su configuración: ninguna nueva con permisos de dueño de la base, y ninguna para quien no tiene sesión', array_length(c_esperado, 1));
  -- el disparador de los recibos; las huellas, selladas; las protecciones, en verde
  if not exists (select 1 from pg_trigger t
                  where t.tgrelid = 'public.recibos'::regclass and t.tgname = 'trg_puente_recibos_despues'
                    and t.tgfoid = to_regprocedure('public.fn_puente_recibos_despues()') and t.tgtype = 29
                    and t.tgdeferrable and t.tginitdeferred and t.tgenabled = 'O') then
    raise exception using errcode = 'MX000', message = c_no || 'el aviso de la tabla de recibos no quedó como lo deja su capa. Avisa (para quien lo revise: trg_puente_recibos_despues).';
  end if;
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
  v_filas := v_filas || (case when current_setting('mx_l24.sello', true) = 'si'
                              then 'ok: las huellas del banco y del libro, selladas otra vez; sus protecciones, en verde'
                              else 'ok: las huellas del banco y del libro ya estaban selladas con esto; sus protecciones, en verde' end
                         || case when v_per = '' then ''
                                 else format('. OJO: el control «permisos» del libro ya estaba en rojo ANTES de pegar, y sigue igual (no lo hizo este arreglo). Avisa (para quien lo revise: %s)', left(v_per, 400)) end);
  -- los controles de los puentes y los cuadres de la Bandeja que ya había, como antes (los dos nuevos, el 27 y el 28, se dicen abajo)
  select coalesce(string_agg(k.control, ', ' order by k.control), '') into v_x from public.fn_puentes_verificar() k where k.ok is distinct from true;
  if v_x is distinct from v_puentes then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de este arreglo los controles de los puentes no quedan como estaban. Avisa (para quien lo revise: antes, sin verde: «%s»; ahora: «%s»).', v_puentes, v_x);
  end if;
  select coalesce(string_agg(k.orden::text, ', ' order by k.orden) filter (where not k.ok and k.orden not in (27, 28)), ''), count(*) filter (where k.orden in (27, 28)),
         count(*) filter (where k.orden = 27 and not k.ok)
    into v_y, v_n, v_t
    from public.fn_bandeja_control() k where k.nivel = 'cuadre';
  if v_y is distinct from v_cuadres or v_n <> 2 then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de este arreglo los cuadres de la Bandeja no quedan como estaban. Avisa (para quien lo revise: antes, en rojo: «%s»; ahora: «%s»; de los dos nuevos salen %s).', v_cuadres, v_y, v_n);
  end if;
  v_filas := v_filas || format('ok: los controles de los puentes y los cuadres de la Bandeja que ya había, como antes (%s)',
                               case when v_x = '' and v_y = '' then 'todos en verde'
                                    else concat_ws('; ', case when v_x <> '' then 'de los puentes ya no estaba en verde: ' || v_x end,
                                                   case when v_y <> '' then 'de la Bandeja ya estaba en rojo el cuadre ' || v_y end) end);
  -- nada de lo guardado cambió
  execute c_foto into v_x;
  if v_x is distinct from v_foto then
    raise exception using errcode = 'MX000', message = c_no || 'algo de lo guardado cambió mientras se pegaba (alguien usó la app, o corrió una tarea de la base). Espera un minuto y vuelve a pegarlo, con la app cerrada.';
  end if;
  v_filas := v_filas || text 'ok: este archivo no registró, unió ni deshizo nada: los movimientos del banco, los asientos, los recibos, lo que esperan los puentes y lo registrado y lo recordado en la Bandeja están como estaban';
  -- HOY, contado por la regla nueva, sin registrar nada (los cuadres 27 y 28 en rojo son esto, y no detienen el pegado)
  select count(*) filter (where not z.reg), count(*) filter (where z.reg), count(*) filter (where z.reg and z.dentro > 0), coalesce(sum(z.dentro) filter (where z.reg), 0)
    into v_pen, v_reg, v_dob, v_mas
    from (select s.movimiento, bool_or(s.registrado is not null) as reg,
                 max((select coalesce(sum((y->>'total')::numeric), 0) from jsonb_array_elements(s.partes) y where y ? 'libro')) as dentro
            from public.fn_bandeja_suma(null, null, null) s group by s.movimiento) z;
  if (v_dob > 0) is distinct from (v_t > 0) then
    raise exception using errcode = 'MX000', message = c_no || 'la regla nueva y el cuadre 27 de la Bandeja no cuentan lo mismo. Avisa.';
  end if;
  v_filas := v_filas || (case when v_pen + v_reg = 0 then 'ok: HOY ningún cargo del banco es la suma de varios gastos de Operaciones: por esto no hay nada que contestar'
    else 'ok: HOY ' || case v_pen when 0 then 'ningún cargo pendiente del banco es la suma de varios gastos de Operaciones'
                                  when 1 then 'hay 1 cargo pendiente del banco que es la suma de varios gastos de Operaciones: lo dice su tarjeta, y no entra solo'
                                  else format('hay %s cargos pendientes del banco que son la suma de varios gastos de Operaciones: lo dice su tarjeta, y ninguno entra solo', v_pen) end
         || case v_reg when 0 then '; y de los que ya registraste a mano, ninguno'
                       when 1 then '; y 1 que ya registraste a mano puede serlo: sale arriba en la Bandeja, con sus botones'
                       else format('; y %s que ya registraste a mano pueden serlo: salen arriba en la Bandeja, con sus botones', v_reg) end
         || case when v_dob > 0 then format('. OJO: %s tiene su dinero HOY DOS VECES en el libro, %s de más: contéstalo hoy mismo', case when v_reg = 1 then 'ese' when v_dob = 1 then '1 de esos'
                                            else v_dob || ' de esos, cada uno,' end, public.fn_bandeja_usd(v_mas))
                 when v_reg > 0 then '. Hoy no hay dinero dos veces por esto' else '' end end);
  -- (las que ya entraron por los dos lados van con su nombre, como en la pantalla de la Bandeja: el cuadre 28)
  select count(*), count(*) filter (where f.dos), string_agg(f.txt, '; ' order by f.n) filter (where f.dos and f.n <= 3)
    into v_n, v_t, v_x
    from (select g.dos, row_number() over (partition by g.dos order by r.total desc, r.id) as n,
                 format('la %s de «%s», de %s', btrim(left(regexp_replace(coalesce(r.num_recibo, ''), '\s+', ' ', 'g'), 30)),
                        btrim(left(regexp_replace(coalesce(r.proveedor, ''), '\s+', ' ', 'g'), 40)), public.fn_bandeja_usd(r.total)) as txt
            from (select f.entero, bool_or(f.entero_dentro) and bool_or(f.parte_dentro) as dos from public.fn_puentes_factura_partes(null) f group by f.entero) g
            join public.recibos r on r.id = g.entero) f;
  v_filas := v_filas || (case v_n when 0 then 'ok: HOY ninguna factura de Operaciones está anotada entera y además por partes'
                                  when 1 then 'ok: HOY hay 1 factura de Operaciones anotada entera y además por partes: si es la misma compra, desde ahora no entran los dos lados; y si son compras distintas, se dice en la Bandeja, con su botón'
                                  else format('ok: HOY hay %s facturas de Operaciones anotadas enteras y además por partes: si son la misma compra, desde ahora no entran los dos lados; y si son compras distintas, se dice en la Bandeja, con su botón', v_n) end
         || case when v_t > 0 then format('. OJO: %s ya entró por los dos lados y, si es una sola compra, ese dinero está HOY DOS VECES en el libro: %s%s. También sale arriba en la Bandeja, en rojo, con lo que hay que hacer: anular en Operaciones el lado que no vale o, si son gastos distintos, decirlo con su botón',
                                          case when v_n = 1 then 'esa' when v_t = 1 then '1 de esas' else v_t || ' de esas, cada una,' end,
                                          v_x, case when v_t > 3 then format('; y %s más', v_t - 3) else '' end) else '' end);
  v_filas := v_filas || text 'ok: FALTA, en esta misma sentada (si no lo hiciste ya después de pegar esto): en la app, que ya tiene que decir «Versión 330», tocar «Casar otra vez», arriba en la Bandeja, y contestar lo que salga arriba';
  perform set_config('mx_l24.filas', array_to_string(v_filas, chr(10)), true);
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
end $mx_l24_todo$; (select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado from (select 1) x left join lateral unnest(string_to_array(nullif(current_setting('mx_l24.filas', true), ''), chr(10))) with ordinality as t(fila, n) on true order by t.n);
