-- =====================================================================
-- Arreglo del 23-dic-2026, SEGUNDA PARTE DE DOS: LA BANDEJA, LOS GASTOS DE
-- OPERACIONES SIN FOTO Y LOS DEPÓSITOS QUE SON TUYOS. Esta parte pone al
-- día la Bandeja. Va DESPUÉS de la primera
-- (2026-12-23-bandeja-gastos-y-depositos-1de2.sql, que pone los puentes y
-- el banco): sin ella no entra, y lo dice. Se pega ENTERA en el SQL Editor
-- y se ejecuta (Run) de una vez. Pegarla otra vez no cambia nada: dice «ya
-- tenía».
--
-- ESTA PARTE ES UNA SOLA ORDEN: un bloque que lo hace todo (mirar antes,
-- poner lo nuevo, la marca y comprobarlo), y detrás solo la consulta que
-- enseña las filas. Por eso, si al editor le llega el texto cortado, no
-- queda nada puesto: lo normal es que salga un error de sintaxis, en inglés
-- (también cuando el corte cae a mitad de la consulta del final). Solo si
-- el corte cae justo donde acaba el bloque (se pierde entera la consulta de
-- las filas, y nada del bloque) queda todo puesto y no sale ninguna fila.
-- En los dos casos se avisa y se pega otra vez, entera: o entra, o dice «ya
-- tenía», y enseña sus filas.
--
-- LO QUE HAY QUE VER PARA SEGUIR: las 10 filas de esta parte, todas
-- empezando por «ok:». Si sale otra cosa, no sigas: un error en español
-- dice él mismo qué hacer; un «Success» sin filas, una fila que empieza por
-- «NO:» o un error en inglés es parar y avisar (salvo el error en inglés de
-- «canceling statement», más abajo).
--
-- QUÉ TRAE EL ARREGLO ENTERO (las dos partes):
--   1. EL CARGO DEL BANCO QUE CUADRA CON UN GASTO QUE ANOTASTE EN
--      OPERACIONES SIN FOTO ENTRA CON ESE GASTO: con su cuenta, su obra y
--      su CO, y queda unido a él. ENTRA SOLO únicamente el caso sin dudas:
--      un solo gasto para ese cargo y un solo cargo para ese gasto; el
--      banco NOMBRA AL PROVEEDOR que anotaste en el gasto (su nombre
--      entero: con otra palabra que no se reconoce, pregunta); y el
--      movimiento ES UNA COMPRA (no un Zelle, un cheque, una transferencia,
--      un impuesto, un retiro, un cargo del banco ni una cuota); con la
--      regla de su categoría confirmada y lo de «entra solo» encendido. Los
--      últimos 4 de la tarjeta, si los anotaste, tienen que cuadrar, pero
--      no bastan; y un gasto sin proveedor anotado pregunta. Todo lo demás
--      se pregunta, y la tarjeta dice por qué: dos gastos por el mismo
--      monto, un gasto que cuadra con dos cargos, el gasto fechado después
--      de la compra, un recibo con su foto que espera ese mismo cargo, un
--      registro que ya deshiciste…
--      OJO, DESDE QUE ENTRA ESTA PARTE: ese caso sin dudas entra solo SEA
--      CUAL SEA SU MONTO. El tope de «hasta cuánto cada cargo» de los
--      ajustes de la Bandeja no cuenta para estos (el monto y la obra los
--      escribiste tú en Operaciones, y el banco confirma el monto al
--      centavo). Cuántos son y de cuánto lo dice, antes de pegar nada, la
--      consulta previa del gasto sin foto. Lo que entró se deshace en la
--      Bandeja, en «Registrado solo»; y se apaga con su casilla, en los
--      ajustes de la Bandeja.
--   2. EL GASTO SIN FOTO CUYO CARGO YA ESTABA REGISTRADO (a mano, o por una
--      regla) SE UNE A ESE REGISTRO, sin tocar el libro. Solo, cuando el
--      gasto y el registro dicen lo mismo: la misma cuenta, la misma obra y
--      el mismo CO, un solo gasto y un solo cargo, el banco nombra a ese
--      proveedor en una compra, el mes abierto y la cuenta sin conciliar
--      hasta ese día. Si no, o si hay dos que cuadran, la Bandeja lo avisa
--      arriba y dice por qué: se une con un toque, o se deja dicho que son
--      dos compras. La foto que llega después solo se adjunta: esa compra
--      no entra dos veces.
--   3. EL DEPÓSITO QUE ES TUYO, NO DE LA EMPRESA: en la tarjeta de un
--      depósito sale a la vista «Es mío, no de la empresa», que lo registra
--      ahí mismo con su explicación (no es una venta, y la empresa no te lo
--      queda debiendo); el siguiente depósito de la misma persona sale
--      propuesto así y se confirma con un toque. Nunca entra solo. Si ese
--      monto cuadra justo con algo que tienes por cobrar, o lo deposita
--      quien te cobra las tarjetas, la Bandeja lo frena y lo pregunta.
--   4. El aviso de un gasto al que le falta un dato dice cuál.
--
-- ESTA SEGUNDA PARTE pone, tal cual están en c17-bandeja.sql de hoy: las
-- funciones de la Bandeja que cambian o son nuevas, un interruptor nuevo
-- (que el caso sin dudas del punto 1 entre solo, y que el gasto del punto 2
-- se reconozca solo: nace ENCENDIDO; se apaga con su casilla, en los
-- ajustes de la Bandeja de la app de hoy) y la marca de la capa.
-- NO REGISTRA NADA Y NO UNE NADA: no toca ningún movimiento, asiento,
-- recibo ni registro. Lo que entra solo y lo que se reconoce solo pasa
-- DESPUÉS: al abrir la Bandeja, o con la tarea de la base (que corre sola
-- dos veces al día), lo que ocurra antes; cada uno sale en «Registrado
-- solo», con su «Deshacer». Ninguna función nueva con permisos de dueño de
-- la base, y ninguna para quien no tiene sesión.
--
-- ANTES DE PEGAR NADA (antes de la primera parte) se puede mirar, sin tocar
-- nada, qué hará la Bandeja después:
--   docs/conta/consultas/2026-12-23-gasto-sin-foto-previa.sql
--   docs/conta/consultas/2026-12-23-gasto-ya-registrado-previa.sql
-- Las últimas filas «ok:» de esta parte dicen cuántos son HOY de cada
-- clase, contados por la Bandeja nueva: tienen que ser los mismos que
-- enseñaron esas dos consultas (si entre tanto no llegó ningún gasto ni
-- ningún cargo).
--
-- ANTES DE TOCAR NADA esta parte mira que la base esté como se espera: la
-- primera parte puesta y entera (sus funciones, y la tabla nueva con su
-- forma, quién la lee y sus guardas), la Bandeja como quedó el 18-dic (o ya
-- con esta parte puesta), cada función que cambia tal como la dejó su último
-- pegado, las huellas del banco y del libro selladas, sus protecciones en
-- verde y, sin cambios, lo que dice quién es el dueño. Si no, se para con un
-- error («NO se aplicó, no se tocó nada») y dice qué hacer. AL FINAL lo
-- comprueba en la base y enseña unas filas que empiezan por «ok:». Todo lo
-- que el bloque encuentra mal, o lo que le falle, lo dice así, en español y
-- empezando por «… NO se aplicó, no se tocó nada: …».
--
-- SI DICE «la base estaba ocupada» o «la base tardó más de lo que el editor
-- espera»: el interruptor nuevo pide un momento la configuración de la
-- Bandeja; si la app la estaba usando, el pegado espera como mucho medio
-- segundo y se para, sin tocar nada. Se vuelve a pegar en un minuto, mejor
-- con la app cerrada; si vuelve a salir, avisa.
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
-- EL ORDEN DE LA ENTREGA: la app de hoy se publica ANTES de pegar nada;
-- después la primera parte, y esta enseguida. DESPUÉS DE ESTA, en la misma
-- sentada: en la app, tocar «Casar otra vez», arriba en la Bandeja (el
-- banco mira otra vez lo que espera y la Bandeja hace su pasada); y después
-- el archivo privado de los dos depósitos (no está en este repositorio).
-- =====================================================================
do $mx_l23b$
declare
  c_no    constant text := 'La segunda parte del arreglo del 23-dic («la Bandeja: gastos y depósitos») NO se aplicó, no se tocó nada: ';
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
  v_x   text;
  v_f   text := '';
  v_mal text := '';
  v_m1  text := '';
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
  v_ya := v_c3 = 2026122301 and v_c6 = 2026122301 and v_c17 = 2026122301;
  if not v_ya and v_c3 = 2026120901 and v_c6 = 2026121801 and v_c17 = 2026121803 then
    raise exception using errcode = 'MX000',
      message = c_no || 'FALTA LA PRIMERA PARTE. Pega antes 2026-12-23-bandeja-gastos-y-depositos-1de2.sql (entera, y Run) y después esta.';
  end if;
  if not v_ya and not (v_c3 = 2026122301 and v_c6 = 2026122301 and v_c17 = 2026121803) then
    raise exception using errcode = 'MX000',
      message = c_no || format('esta base no está como se esperaba (la primera parte puesta, y la Bandeja tal como quedó el 18-dic). Avisa. '
                               '(Para quien lo revise: las marcas de los puentes, el banco y la Bandeja son %s, %s y %s, y esta parte es para 2026122301, 2026122301 y 2026121803. %s)',
                               v_c3, v_c6, v_c17,
                               case when v_c3 > 2026122301 or v_c6 > 2026122301 or v_c17 > 2026122301
                                    then 'Alguna es posterior a este arreglo: va el arreglo hecho para esas marcas, o las capas de hoy enteras.'
                                    when 2026122001 in (v_c3, v_c6, v_c17)
                                    then 'Tiene una versión intermedia del 20-dic que nunca fue a producción: se pegan c3-puentes.sql, c6-banco.sql (sus tres partes) y c17-bandeja.sql de hoy, enteras y en ese orden.'
                                    else 'Las tres no son de la misma entrega: se pegan c3-puentes.sql, c6-banco.sql (sus tres partes) y c17-bandeja.sql de hoy, enteras y en ese orden.' end);
  end if;
  -- (lo que las funciones de hoy llaman y ya estaba)
  foreach v_x in array array['fn_bandeja_exigir_dueno', 'fn_bandeja_quien', 'fn_bandeja_usd', 'fn_bandeja_dia', 'fn_bandeja_cuenta_llana', 'fn_bandeja_prestamista',
                             'fn_bandeja_comercio', 'fn_bandeja_deshacer', 'fn_bandeja_contraparte', 'fn_bandeja_memoria_vale', 'fn_bandeja_cobradas',
                             'fn_bandeja_num', 'fn_banco_casar_con', 'fn_banco_clasificar', 'fn_banco_huellas', 'fn_banco_huellas_calcular',
                             'fn_banco_control', 'fn_libro_huellas', 'fn_libro_huellas_calcular', 'fn_verificar_cadena', 'fn_puentes_verificar',
                             'fn_puentes_en_banco_igual', 'fn_puentes_en_banco_sello', 'fn_desde_editor', 'fn_fecha_miami', 'es_dueno'] loop
    if not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = v_x) then
      v_f := v_f || case when v_f = '' then '' else ', ' end || v_x;
    end if;
  end loop;
  if v_f <> '' then
    raise exception using errcode = 'MX000',
      message = c_no || format('a esta base le falta algo de lo que esta parte da por hecho. Avisa (para quien lo revise, lo que falta: %s).', v_f);
  end if;
  -- (las huellas de lo que el arreglo cambia: sin espacios ni saltos de línea, para que no dependan de cómo se pegó. Las de los
  -- puentes y el banco las puso la primera parte: aquí se mira que estén, enteras; las de la Bandeja las cambia esta)
  for v_i in 1 .. array_length(c_esperado, 1) loop
    select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) into v_h
      from pg_proc p where p.oid = to_regprocedure('public.' || c_esperado[v_i][1]);
    if c_esperado[v_i][4] <> 'c17' then
      if v_h is distinct from c_esperado[v_i][3] then
        v_m1 := v_m1 || format('%s%s', case when v_m1 = '' then '' else ', ' end, c_esperado[v_i][1]);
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
      v_mal := v_mal || format('%s%s no es la del 18-dic ni la de hoy (su huella es %s)',
                               case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1], v_h);
    end if;
  end loop;
  if v_m1 <> '' or to_regclass('public.puente_en_banco') is null or to_regclass('public.asientos_recibos_sin_foto_idx') is null then
    raise exception using errcode = 'MX000',
      message = c_no || format('la primera parte no está entera en esta base. Pega otra vez 2026-12-23-bandeja-gastos-y-depositos-1de2.sql (entera, y Run); si vuelve a salir esto, avisa (para quien lo revise: %s).',
                               coalesce(nullif(left(v_m1, 600), ''), 'falta la tabla del enlace o el índice del libro'));
  end if;
  if v_mal <> '' then
    raise exception using errcode = 'MX000',
      message = c_no || format('alguna función de la Bandeja no es la que dejó su último pegado, y esta parte la pisaría. Avisa antes de seguir (para quien lo revise: %s; si el cambio es bueno, se pega la c17-bandeja.sql de hoy entera).', v_mal);
  end if;
  -- (la marca dice lo mismo que las funciones; y no quedó a medias)
  if (v_ya and v_vie > 0) or (not v_ya and v_nue > 0) then
    raise exception using errcode = 'MX000',
      message = c_no || format('la base está a medias: su marca dice %s, pero %s de las funciones de esta parte %s. Avisa (para quien lo revise: se pega la c17-bandeja.sql de hoy, entera).',
                               case when v_ya then 'que esta parte ya está pegada' else 'que no está pegada' end, case when v_ya then v_vie else v_nue end,
                               case when v_ya then 'son las de antes' else 'ya son las de hoy' end);
  end if;
  -- (una función de una versión intermedia de la Bandeja que nunca fue a producción: este arreglo no borra nada)
  if to_regprocedure('public.fn_bandeja_sin_foto_rec(uuid)') is not null then
    raise exception using errcode = 'MX000',
      message = c_no || 'esta base tiene algo de una versión intermedia de la Bandeja que nunca fue a producción. Avisa (para quien lo revise: se pega la c17-bandeja.sql de hoy, entera).';
  end if;
  -- (ninguna función de la Bandeja es SECURITY DEFINER ni es de anon: lo que esta parte deja tampoco)
  select string_agg(p.proname, ', ' order by p.proname) into v_x
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%'
     and (p.prosecdef or has_function_privilege('anon', p.oid, 'execute'));
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = c_no || format('los permisos de la Bandeja no están como los deja su archivo. Avisa (para quien lo revise: %s; se pega la c17-bandeja.sql de hoy, entera).', left(v_x, 400));
  end if;
  -- (las huellas del banco y del libro, como las selló la primera parte: esta no las toca)
  select string_agg(format('%s %s', coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto)), ', '
                    order by coalesce(h.tipo, a.tipo), coalesce(h.objeto, a.objeto))
    into v_hue
    from public.fn_banco_huellas() h
    full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
   where a.md5 is distinct from h.md5;
  if v_hue is not null then
    raise exception using errcode = 'MX000',
      message = c_no || format('algo del banco cambió desde su último pegado. Avisa antes de pegar nada (para quien lo revise, lo que cambió: %s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c
   where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = c_no || format('las protecciones del banco no están en verde, y eso va antes. Avisa (lo que dicen: %s).', coalesce(left(v_det, 600), 'no salió su fila'));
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
      message = c_no || format('algo del libro cambió desde su último pegado. Avisa antes de pegar nada (para quien lo revise, lo que cambió: %s).', left(v_hue, 600));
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
  -- (y la tabla del enlace y el índice del libro, como los deja la primera parte: sus columnas, sus índices, sus guardas, quién la
  -- lee —solo el dueño; nadie sin sesión— y su comentario. Es la misma huella que la primera parte comprueba al terminar. Va
  -- después de las huellas del libro: lo que ellas ya ven, una guarda quitada, lo dicen ellas, con su nombre)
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
      message = c_no || format('la tabla nueva de la primera parte (donde queda escrito qué gasto va unido a qué cargo) o el índice del libro no están como los deja la primera parte: algo los cambió después. No sigas, y avisa (para quien lo revise: las columnas, los índices, las guardas, los permisos o la política de puente_en_banco no son los de su capa; su huella es %s).', v_x);
  end if;
  -- (para decir al final si esto ya estaba puesto, y comprobar que nada de lo guardado ni de los permisos cambió)
  perform set_config('mx_l23b.ya', case when v_ya then 'si' else 'no' end, true);
  perform set_config('mx_l23b.hoy', v_hoy, true);
  perform set_config('mx_l23b.permisos', v_per, true);
  perform set_config('mx_l23b.secdef', (select count(*)::text from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef), true);
  perform set_config('mx_l23b.foto_sql', $q$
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
  execute current_setting('mx_l23b.foto_sql') into v_x;
  perform set_config('mx_l23b.foto', v_x, true);
  perform set_config('mx_l23b.enlaces', (select count(*)::text from public.puente_en_banco), true);
  perform set_config('mx_l23b.cuadres',
    (select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok), true);
  perform set_config('mx_l23b.puentes',
    (select coalesce(string_agg(k.control, ',' order by k.control), '') from public.fn_puentes_verificar() k where k.ok is distinct from true), true);
end;

-- ---------------------------------------------------------------------
-- 2 · LA BANDEJA (c17): lo de la c17-bandeja.sql de hoy, tal cual. Primero
--     el interruptor nuevo (que el caso sin dudas del gasto sin foto entre
--     solo: nace encendido). Pide un momento la configuración de la
--     Bandeja: si la app la está leyendo, se dice en llano y no se toca
--     nada.
-- ---------------------------------------------------------------------
  v_paso := 'el interruptor nuevo de la Bandeja'; v_quien := 'la app abierta en algún aparato estaba usando la Bandeja';
  if not exists (select 1 from information_schema.columns k
                  where k.table_schema = 'public' and k.table_name = 'bandeja_config' and k.column_name = 'solo_sin_foto') then
    execute $mx_l23$alter table public.bandeja_config add column if not exists solo_sin_foto boolean not null default true;$mx_l23$;
  end if;

-- Las funciones de la Bandeja que cambian o son nuevas, en el orden de la
-- capa (menos la marca, que va al final: es lo último que se pone): lo que
-- la capa pide debajo, los textos llanos de lo que
-- le falta a un gasto, el catálogo con «Es mío», el depósito que cuadra
-- justo con algo por cobrar, la comparación del nombre del comercio, la
-- regla del gasto sin foto y su tarjeta, la regla del gasto cuyo cargo ya
-- estaba registrado y lo que se contesta de ella, validar, la
-- configuración, la puerta, registrar, recomendar, leer, los recibos que
-- llegan, la rutina de lo que entra solo, la frase «es mío», el «Dímelo»,
-- lo que se recuerda y el control.
  v_quien := 'la app abierta en algún aparato, u otro pegado a la vez';

  v_paso := 'fn_bandeja_precondiciones()';
  execute $mx_l23$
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
  -- (23-dic, C-F44) los puentes y el banco de hoy: la tabla del enlace y la puerta que la escribe son suyas
  if fn_puente_version() < 2026122301 or fn_banco_version() < 2026122301 then
    return format('c17 pide los puentes y el banco del 23-dic-2026 (c3-puentes.sql y c6-banco.sql con la marca 2026122301 o mayor; '
                  'aquí están la %s y la %s): pégalos antes, en ese orden.', fn_puente_version(), fn_banco_version());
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
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_precondiciones() from public, anon, authenticated, service_role;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_precondiciones() is 'c17: lo que falta para pegar c17-bandeja.sql (nulo = nada).';
$mx_l23$;

  v_paso := 'fn_bandeja_falta_llano(text,text)';
  execute $mx_l23$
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
    when x.c = 'duplicado' then 'se parece a otro recibo que ya está: hay que decir si es el mismo. Se dice en Operaciones.'
    when x.c = 'impuesto' then 'el impuesto no cuadra. Se arregla en Operaciones, con ✎.'
    when x.c = 'devolucion' then 'dice devolución y su total es positivo. Se arregla en Operaciones, con ✎.'
    when x.c in ('fecha_posterior_a_subida', 'fecha_antes_del_corte') then 'su fecha no puede ser. Se arregla en Operaciones, con ✎.'
    when x.c = 'en_apertura' then 'puede estar ya en los saldos con que se abrió el libro. Se mira en Contabilidad.'
    when x.c = 'en_banco_cambio' then 'cambió después de entrar por su cargo del banco. Se resuelve aquí, en «Registrado solo».'
    else 'le falta un dato. Míralo en Operaciones.' end
    from (select coalesce(p_codigo, '') as c, coalesce(p_motivo, '') as m,
                 coalesce(' terminada en ' || substring(coalesce(p_motivo, '') from 'terminada en ([0-9]{4})'), '') as n) x
$$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_falta_llano(text, text) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_falta_llano(text, text) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_falta_llano(text, text) is 'c17: (C-F44, C1) qué le falta a un recibo que espera en la lista de c3, y dónde se arregla, en llano: por su código (y el arranque de su motivo, si se tiene). Solo mira el texto.';
$mx_l23$;

  v_paso := 'fn_bandeja_espera_llano(text,text,date,numeric,boolean)';
  execute $mx_l23$
create or replace function public.fn_bandeja_espera_llano(p_codigo text, p_motivo text, p_fecha date, p_total numeric,
                                                          p_freno boolean default false) returns text
language sql immutable
set search_path = public, pg_temp
as $$
  select case
    -- (23-dic, revisión) EL OTRO GASTO SIN FOTO POR EL MISMO MONTO: el cargo se registra con el gasto que su tarjeta propone y lo
    -- que frena es OTRO gasto anotado por ese monto (p_fecha: su día; p_motivo: su obra). Antes salía la frase de abajo, que
    -- mandaba a tocar «Así es» en lo que la tarjeta propone: lo que Edgar acababa de tocar
    when p_codigo = 'sin_foto_otro' then
      format('Anotaste en Operaciones otro gasto sin foto por este mismo monto%s. Este cargo es la compra de uno solo de los dos. Si '
             'es la del gasto con el que lo vas a registrar, escribe por qué (qué los distingue) y lo registro con él; el otro gasto '
             'se queda como está, esperando.',
             case when p_fecha is not null
                  then format(' (el del %s%s)', fn_bandeja_dia(p_fecha), coalesce(', de la obra ' || nullif(btrim(p_motivo), ''), ''))
                  else '' end)
    when p_codigo = 'sin_foto' then
      format('Esta compra parece la que ya anotaste en Operaciones sin foto%s. Esta tarjeta la registra junto con ese gasto, una sola vez, ',
             case when p_fecha is not null and p_total is not null
                  then format(' (el gasto del %s por %s)', fn_bandeja_dia(p_fecha), fn_bandeja_usd(p_total)) else '' end)
      || case when coalesce(p_freno, false)
              then 'con «Así es» en lo que ella propone; si todavía no lo propone, su aviso dice por qué. Si la registro de otra forma, '
                   'el gasto quedaría dos veces. Si de verdad es otra compra, escribe por qué.'
              else 'con «Así es» cuando lo propone; registrarla de otra forma la contaría dos veces.' end
    else
      format('Ya subiste el recibo de esta compra%s, pero todavía no entra al libro: %s Cuando lo termines, este cargo se casa solo con él '
             'y con su obra',
             case when p_fecha is not null and p_total is not null
                  then format(' (el del %s por %s)', fn_bandeja_dia(p_fecha), fn_bandeja_usd(p_total)) else '' end,
             fn_bandeja_falta_llano(p_codigo, p_motivo))
      || case when coalesce(p_freno, false)
              then '; si lo registro ahora, el gasto quedaría dos veces. Si de verdad es otra compra, escribe por qué.'
              else '.' end end
$$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_espera_llano(text, text, date, numeric, boolean) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_espera_llano(text, text, date, numeric, boolean) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_espera_llano(text, text, date, numeric, boolean) is 'c17: (C-F44, C1) la frase del recibo de una compra que espera en la lista de c3 (cuál es, qué le falta y dónde se arregla), para la tarjeta y para el freno; el gasto anotado sin foto tiene la suya (no se subió ningún recibo ni le falta un dato). Solo mira lo que le dan.';
$mx_l23$;

  v_paso := 'fn_bandeja_freno_llano(text,text)';
  execute $mx_l23$
create or replace function public.fn_bandeja_freno_llano(p text, p_c6 text default null) returns text
language plpgsql immutable
set search_path = public, pg_temp
as $$
declare
  v  text := coalesce(p, '');
  m  text[];
  mc text[];
  d  text;
  c_si constant text := ' Si de verdad es otra cosa, escribe por qué.';
begin
  if v = '' then
    return 'El banco no lo aceptó.';
  end if;
  -- su recibo, del día D por T (lo que c6 escribe «el recibo 123 del 2026-11-05 por 107.00»)
  m := regexp_match(v, 'el recibo -?[0-9]+ del ([0-9]{4}-[0-9]{2}-[0-9]{2}) por ([0-9]+(?:\.[0-9]+)?)');
  d := case when m is not null then format(' (el del %s por %s)', fn_bandeja_dia(m[1]::date), fn_bandeja_usd(m[2]::numeric)) else '' end;
  if v ~ '^Su ticket ya está subido' then
    -- (23-dic, C-F44, C1) QUÉ le falta y DÓNDE se arregla: c6 escribe, de cada recibo que espera, su código de c3 entre
    -- paréntesis («el recibo 123 del 2026-11-05 por 107.00 (sin_obra); el recibo …»). Se dice lo del primero al que le falta
    -- algo; si todos son gastos anotados SIN FOTO (sin_foto), su frase propia: a esos no les falta ningún dato ni se subió
    -- ningún recibo (antes decía «ya subiste el recibo… y le falta un dato» de todos, sin decir cuál, y del gasto sin foto no
    -- era verdad)
    select t.x into mc
      from regexp_matches(v, 'el recibo -?[0-9]+ del ([0-9]{4}-[0-9]{2}-[0-9]{2}) por ([0-9]+(?:\.[0-9]+)?)[^(;]*\(([a-z_0-9]+)[):]', 'g')
             with ordinality as t(x, n)
     order by (t.x[3] = 'sin_foto'), t.n
     limit 1;
    if mc is not null then
      return fn_bandeja_espera_llano(mc[3], null, mc[1]::date, mc[2]::numeric, true);
    end if;
    return fn_bandeja_espera_llano(null, null, case when m is not null then m[1]::date end, case when m is not null then m[2]::numeric end, true);
  elsif v ~ '^Puede ser su ticket con OTRO total' then
    return format('Hay un recibo que se le parece, pero con otro total%s. ¿Se leyó sin el impuesto? Corrige el total del recibo en la app y '
                  'este cargo se casa solo con él; si lo registro ahora, el gasto quedaría dos veces. Si de verdad es otra compra, escribe '
                  'por qué.', d);
  elsif v ~ '^Este movimiento casa solo' then
    return 'Esto ya estaba en el libro y casa solo con ello: no hay que registrarlo otra vez. Toca «Casar otra vez», arriba.';
  elsif v ~ '^Esto ya está en el libro' then
    return format('Esto ya está en el libro%s: no hay que registrarlo otra vez (quedaría dos veces). Toca «Casar otra vez», arriba, o cásalo '
                  'en «Más opciones».', case when v ~ 'el recibo' then replace(d, ' (el', ' (su recibo,') when v ~ 'un cobro' then ' (un cobro ya anotado)'
                                             when v ~ 'la transferencia' then ' (un traspaso ya registrado)' else '' end);
  elsif v ~ '^Puede ser esto del libro' then
    return 'Puede ser algo que ya está en el libro por el mismo monto (un cheque que tardó en cobrarse). Si lo es, cásalo con él en «Más '
           'opciones»: registrarlo aquí lo pondría dos veces.' || c_si;
  elsif v ~ '^Ya está registrada' then
    return 'La cuota de ese préstamo ya está registrada y espera su cargo del banco: cásala con él en «Más opciones». Registrarla aquí la '
           'pondría dos veces.' || c_si;
  elsif v ~ 'Un anticipo de la obra dejaría' then
    return 'Hay facturas por cobrar que explican este depósito: un anticipo las dejaría sin cobrar y al cliente con un saldo a favor que no '
           'es. Si es el pago de esas facturas, regístralo como su cobro. Si de verdad es un anticipo, escribe por qué.';
  elsif v ~ '(propone un cobro o una factura que explica este depósito|Este depósito lo explica)' then
    m := regexp_match(v, 'la factura #(\S+) \([^)]*\), abierta por ([0-9]+(?:\.[0-9]+)?)');
    if m is null and v !~ 'el cobro del' and p_c6 = 'deposito_parcial' then
      -- (c6 solo SUPONE un pago a cuenta: ninguna factura tiene ese monto)
      return 'Hay facturas por cobrar mayores que este depósito: podría ser una parte de una de ellas (un pago a cuenta). Si lo es, '
             'regístralo como el cobro de esa factura.' || c_si;
    end if;
    return format('Hay %s que explica este depósito. Si es el pago de un cliente, regístralo como %s.%s',
                  case when m is not null then format('una factura por cobrar (la #%s, por %s)', m[1], fn_bandeja_usd(m[2]::numeric))
                       when v ~ 'el cobro del' or p_c6 in ('deposito_cobro', 'deposito_cobros', 'deposito_otro_cobro')
                         then 'un cobro ya anotado, sin su depósito,'
                       when p_c6 = 'deposito_sin_cobro' then 'una factura por cobrar por ese mismo monto'
                       else 'una factura por cobrar (o un cobro ya anotado)' end,
                  case when v ~ 'el cobro del' or p_c6 in ('deposito_cobro', 'deposito_cobros', 'deposito_otro_cobro')
                       then 'el depósito de ese cobro (está en «Más opciones»)' else 'el cobro de esa factura' end, c_si);
  elsif v ~ 'es del patrimonio del accionista' then
    return 'Es dinero tuyo (lo que sacas de la empresa o pones en ella): escribe en una línea de qué es, para que quede en el libro.'
           || case when v ~ 'este depósito lo explica' then ' Ojo: hay una factura por cobrar por ese mismo monto; si es el pago de un cliente, es su cobro.'
                   else '' end;
  elsif v ~ '^Es un depósito devuelto' then
    return 'Parece un cheque que el banco devolvió: se devuelve su cobro (en «Más opciones») y la factura vuelve a quedar por cobrar. No es '
           'un gasto.' || c_si;
  elsif v ~ '^Es un (débito|depósito) de nómina' then
    return 'Es de la nómina (Gusto): se casa desde Contabilidad → Nómina, no aquí.' || c_si;
  elsif v ~ '(partida en tránsito de la conciliación de apertura|lo que QuickBooks tenía en tránsito)' then
    return 'Puede ser algo que venía de QuickBooks, de antes del 1 de octubre: ya está contado en el saldo con que arrancó la app, y '
           'registrarlo lo pondría dos veces.' || c_si;
  elsif v ~ 'es dinero entre cuentas propias, una transferencia' then
    return 'El banco dice que es dinero entre tus cuentas (un traspaso), no un gasto ni un cobro: regístralo como traspaso.' || c_si;
  elsif v ~ 'una deuda de la empresa, dada de alta por su número' then
    return 'El banco dice que este dinero es de una deuda de la empresa que ya está dada de alta (lo que entra de ella es deuda; lo que se '
           'le paga, baja la deuda).' || c_si;
  elsif v ~ 'viene de tu cuenta personal' then
    return 'El banco dice que este depósito viene de tu cuenta personal: es dinero tuyo a la empresa, no el cobro de un cliente.' || c_si;
  elsif v ~ '^Parece un pago a un proveedor con partidas abiertas' then
    return 'Parece el pago a un proveedor al que le debes: su gasto ya entró con sus recibos, y registrarlo como gasto lo pondría dos '
           'veces. Si de verdad es otra compra, escribe por qué.';
  elsif v ~ '^Parece el reembolso de un proveedor' then
    return 'Parece un reembolso de un proveedor que te debía dinero: va contra lo que tenía a tu favor. Si de verdad es la devolución de '
           'otra compra, escribe por qué.';
  elsif v ~ 'es más de lo que se queda un procesador' then
    m := regexp_match(v, '^La comisión \(([0-9]+(?:\.[0-9]+)?), el ([0-9.]+) %');
    return format('La diferencia%s es más de lo que se queda un procesador de tarjetas (como mucho un 3.5 %% más 30 centavos por factura). '
                  'Si el cliente pagó menos, es un pago parcial. Si de verdad es la comisión, escribe por qué.',
                  case when m is not null then format(' (%s, el %s %%)', fn_bandeja_usd(m[1]::numeric), m[2]) else '' end);
  elsif v ~ 'no nombra a ningún procesador de tarjetas' then
    return 'Este depósito no viene de un procesador de tarjetas: lo que falta para cubrir la factura puede ser que el cliente pagó menos '
           '(un pago parcial), no una comisión. Si de verdad es la comisión, escribe por qué.';
  elsif v ~ '^Las facturas suman .* si es un cobro con tarjeta depositado neto' then
    return 'Las facturas suman más que el depósito. Si pagaron con tarjeta, lo que falta es la comisión del procesador (dilo así); si no, '
           'es un pago parcial: di cuánto va a cada factura.';
  elsif v ~ '^Hay cobros anotados sin su depósito' then
    return 'Hay un cobro ya anotado, de otro monto, que espera su depósito: si es este mismo dinero, cásalo con él en «Más opciones» '
           '(registrar otro lo pondría dos veces). Si de verdad es otro, escribe por qué.';
  elsif v ~ '^Un abono en la tarjeta que no dice que es un pago' then
    return 'Un abono en la tarjeta que no dice que es un pago suele ser la devolución de una compra. Si de verdad fue un pago a la '
           'tarjeta, escribe por qué.';
  elsif v ~ 'no dice que sea dinero entre cuentas propias' then
    return 'El banco no dice que esto sea un traspaso entre tus cuentas: un cobro automático (la luz, el seguro) es un gasto. Si de verdad '
           'es un traspaso, escribe por qué.';
  elsif v ~ '^(No se postea como transferencia|En .* su otro lado ya se casó como otra cosa|Una tarjeta que manda dinero a un banco)' then
    return 'El banco no confirma que esto sea un traspaso con esa cuenta (su otro lado no aparece, o ya se registró como otra cosa). Si de '
           'verdad lo es, escribe por qué.';
  elsif v ~ '^Di por qué no es su ticket' then
    return 'Si es otra compra, el gasto queda dos veces en el libro a propósito (la que registraste y la del recibo). Escribe en una '
           'línea por qué es otra compra: queda escrito.';
  -- (cuarta vuelta) el recibo que esta compra esperaba ya casó con OTRO cargo (de dos iguales, el primero dijo «es su recibo»)
  elsif v ~ 'ya casa con otro movimiento' or v ~ '^Ese cargo ya está clasificado y no tiene un ticket que haya llegado después' then
    return 'Ese recibo ya quedó con otra compra (o ya dijiste que no era el suyo): esta se queda como la registraste.';
  elsif v ~ '^Corregir un cobro anotado por otro monto' then
    return 'Hay un cobro ya anotado por otro monto: si este depósito es ese cobro, se corrige con él. Escribe por qué el monto era otro.';
  elsif v ~ 'ya está (casado|ignorado|en_transito)' then
    return 'Ese movimiento ya no está en la Bandeja.';
  elsif v ~ 'puede ser el mismo que otro que ya entró' then
    return 'Se parece a otro movimiento que ya está: dime primero si es el mismo o es otro, en «Más opciones».';
  end if;
  return coalesce(fn_bandeja_llano(v), 'El banco no lo aceptó.');
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_freno_llano(text, text) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_freno_llano(text, text) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_freno_llano(text, text) is 'c17: lo que dice una puerta de c6 cuando frena, en palabras de Edgar (qué recibo, qué factura, cuánto), sin nombres de funciones ni códigos; con lo que c6 pensaba del movimiento (p_c6), el freno de un depósito dice si hay una factura por ese monto, un cobro ya anotado o solo alguna factura mayor.';
$mx_l23$;

  v_paso := 'fn_bandeja_cat()';
  execute $mx_l23$
create or replace function public.fn_bandeja_cat()
returns table (orden int, grupo text, grupo_nombre text, lado text, clave text, nombre text, accion text, cuenta text, extra jsonb)
language sql immutable
set search_path = public, pg_temp
as $$
  select * from (values
    (101, 'costo',    'Costo de obra',     'gasto',   'material',      'Material',                              'gasto',        '5100', null::jsonb),
    (102, 'costo',    'Costo de obra',     'gasto',   'subcontratos',  'Subcontratos',                          'contratista',  '5200', null),
    (103, 'costo',    'Costo de obra',     'gasto',   'cuadrilla',     'Cuadrilla (mano de obra)',              'cuadrilla',    null,   null),
    (104, 'costo',    'Costo de obra',     'gasto',   'permisos',      'Permisos e inspecciones',               'gasto',        '5400', null),
    (105, 'costo',    'Costo de obra',     'gasto',   'equipo',        'Equipo y renta',                        'gasto',        '5300', null),
    (106, 'costo',    'Costo de obra',     'gasto',   'consumibles',   'Consumibles',                           'gasto',        '5500', null),
    (107, 'costo',    'Costo de obra',     'gasto',   'flete',         'Flete',                                 'gasto',        '5600', null),
    -- (14-dic, C-F30) lo que se compra sin obra todavía (para varias, o para tenerlo): un activo, no un gasto del mes
    (108, 'costo',    'Costo de obra',     'gasto',   'bodega',        'Material en bodega',                    'gasto',        '1300', null),
    (201, 'general',  'Gastos generales',  'gasto',   'camioneta',     'Camioneta y gasolina',                  'gasto',        '6300', null),
    (202, 'general',  'Gastos generales',  'gasto',   'peajes',        'Peajes',                                'gasto',        '6300', null),
    (203, 'general',  'Gastos generales',  'gasto',   'seguros',       'Seguros',                               'gasto',        '6200', null),
    (204, 'general',  'Gastos generales',  'gasto',   'telefono',      'Teléfono e internet',                   'gasto',        '6120', null),
    (205, 'general',  'Gastos generales',  'gasto',   'oficina',       'Oficina y software',                    'gasto',        '6500', null),
    (206, 'general',  'Gastos generales',  'gasto',   'comidas',       'Comidas',                               'gasto',        '6350', null),
    (207, 'general',  'Gastos generales',  'gasto',   'publicidad',    'Publicidad',                            'gasto',        '6700', null),
    (208, 'general',  'Gastos generales',  'gasto',   'profesionales', 'Profesionales (contador, abogado)',     'gasto',        '6600', null),
    (209, 'general',  'Gastos generales',  'gasto',   'herramienta',   'Herramienta menor y uniformes',         'gasto',        '6400', null),
    (210, 'general',  'Gastos generales',  'gasto',   'renta',         'Renta del local',                       'gasto',        '6100', null),
    (211, 'general',  'Gastos generales',  'gasto',   'servicios',     'Luz, agua y servicios',                 'gasto',        '6110', null),
    (212, 'general',  'Gastos generales',  'gasto',   'licencias',     'Licencias y cuotas',                    'gasto',        '6800', null),
    (213, 'general',  'Gastos generales',  'gasto',   'viajes',        'Viajes y alojamiento',                  'gasto',        '6360', null),
    (214, 'general',  'Gastos generales',  'gasto',   'banco',         'Cargos del banco y de la tarjeta',      'gasto',        '6130', null),
    (215, 'general',  'Gastos generales',  'gasto',   'impuestos',     'Impuestos y tasas de la empresa',       'gasto',        '9000', null),
    (301, 'otros',    'Otros gastos',      'gasto',   'intereses',     'Intereses',                             'gasto',        '7100', null),
    (302, 'otros',    'Otros gastos',      'gasto',   'multas',        'Multas y recargos',                     'gasto',        '7920', null),
    (303, 'otros',    'Otros gastos',      'gasto',   'donaciones',    'Donaciones',                            'gasto',        '7910', null),
    (304, 'otros',    'Otros gastos',      'gasto',   'otros_gastos',  'Otro gasto',                            'gasto',        '7900', null),
    (401, 'personal', 'Personal',          'gasto',   'retiro',        'Es mío, no de la empresa (retiro del accionista)', 'personal', '3200', null),
    (501, 'cobro',    'Cobro de obra',     'ingreso', 'factura',       'El pago de una factura',                'cobro',        null,   null),
    (502, 'cobro',    'Cobro de obra',     'ingreso', 'anticipo',      'Un anticipo de una obra (sin factura todavía)', 'anticipo', null, null),
    (550, 'mio',      'Es mío',            'ingreso', 'mio',           'Es mío, no de la empresa (dinero mío que cayó aquí)', 'personal', '3200',
       '{"tipo": "mio", "pista": "Dinero tuyo (un ingreso tuyo, un pago que era para ti) que entró a esta cuenta. Baja lo que llevas retirado. No es una venta ni un ingreso del negocio, y la empresa no te lo queda debiendo."}'),
    (551, 'mio',      'Es mío',            'ingreso', 'devolucion_mia', 'La devolución de algo mío (un cargo personal)', 'personal', '3200',
       '{"tipo": "devolucion", "devolucion": true, "pista": "Un cargo personal que pagaste desde la empresa y te devolvieron. Baja lo que llevas retirado."}'),
    (601, 'ingresos', 'Otros ingresos',    'ingreso', 'otro_ingreso',  'Otro ingreso (una recompensa, un premio)', 'otro_ingreso', '4900', null),
    (602, 'ingresos', 'Otros ingresos',    'ingreso', 'intereses_banco', 'Intereses que paga el banco',         'otro_ingreso', '4910', null),
    (603, 'ingresos', 'Otros ingresos',    'ingreso', 'devolucion',    'La devolución de una compra',           'gasto',        null,   '{"devolucion": true}'),
    (701, 'prestamo', 'Préstamo o aporte', 'ingreso', 'prestamo',      'Dinero de un préstamo',                 'prestamo',     '2540', null),
    (702, 'prestamo', 'Préstamo o aporte', 'ingreso', 'mio_prestado',  'Dinero mío que le presto a la empresa', 'aporte',       '2900', '{"tipo": "prestamo_accionista", "pista": "Lo pones tú para que la empresa lo use, y la empresa te lo queda debiendo."}'),
    (703, 'prestamo', 'Préstamo o aporte', 'ingreso', 'mio_aportado',  'Dinero mío que aporto a la empresa',    'aporte',       '3100', '{"tipo": "aportacion", "pista": "Lo pones tú como capital de la empresa: la empresa no te lo queda debiendo."}'),
    (801, 'cuentas',  'Entre tus cuentas', 'ambos',   'traspaso',      'Un traspaso entre mis cuentas o el pago de mi tarjeta', 'traspaso', null, null)) as t(orden, grupo, grupo_nombre, lado, clave, nombre, accion, cuenta, extra)
$$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_cat() from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_cat() to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_cat() is 'c17: el catálogo de categorías de la Bandeja, fila a fila (grupo, categoría, acción de la lista cerrada, cuenta de fábrica y, en `extra`, lo que la distingue: el tipo, la pista que la explica).';
$mx_l23$;

  -- (de esta solo cambia el comentario)
  v_paso := 'fn_bandeja_categorias()';
  execute $mx_l23$
comment on function public.fn_bandeja_categorias() is 'c17: las categorías en dos niveles que ve Edgar (Costo de obra, Gastos generales, Otros gastos, Personal; Cobro de obra, Es mío, Otros ingresos, Préstamo o aporte, Entre tus cuentas), cada una con su acción de la lista cerrada y su cuenta de fábrica.';
$mx_l23$;

  v_paso := 'fn_bandeja_deposito_exacto(uuid,jsonb)';
  execute $mx_l23$
create or replace function public.fn_bandeja_deposito_exacto(p_movimiento uuid, p_facturas jsonb default null)
returns text
language plpgsql
stable
set search_path = public, pg_temp
as $$
declare
  m    movimientos_banco;
  c    jsonb;
  f    jsonb;
  cb   jsonb;
  v    text;
  n    text[];
  c_no constant text[] := array['LLC', 'INC', 'CORP', 'LLP', 'PLLC', 'THE', 'AND', 'DEL', 'LOS', 'LAS', 'ZELLE'];
begin
  select * into m from movimientos_banco where id = p_movimiento;
  if not found or m.monto <= 0 then
    return null;
  end if;
  -- 1. un cobro anotado, vigente y sin su depósito, de esta cuenta y este monto (la regla de c6: 30 días antes, 3 después)
  select format('hay un cobro anotado el %s por %s que todavía no tiene su depósito', fn_bandeja_dia(k.fecha), fn_bandeja_usd(k.monto)) into v
    from cobros k
   where k.estado = 'vigente' and k.movimiento_id is null and k.cuenta = m.cuenta and k.monto = m.monto
     and k.fecha between m.fecha - 30 and m.fecha + 3
   order by k.fecha, k.id limit 1;
  if v is not null then
    return v;
  end if;
  f := case when jsonb_typeof(p_facturas) = 'array' then p_facturas else fn_bandeja_facturas() end;
  -- 2. UNA factura que tiene por cobrar justo este monto (su saldo, su retención o los dos), fechada hasta 3 días después
  select format('la factura #%s%s tiene por cobrar justo este monto', x->>'num', coalesce(' de ' || (x->>'obra'), '')) into v
    from jsonb_array_elements(f) x
   where (x->>'fecha')::date <= m.fecha + 3
     and m.monto in ((x->>'saldo')::numeric, coalesce((x->>'retencion')::numeric, 0),
                     (x->>'saldo')::numeric + coalesce((x->>'retencion')::numeric, 0))
   order by (x->>'fecha')::date desc, (x->>'id')::bigint limit 1;
  if v is not null then
    return v;
  end if;
  -- 2b. (revisión del 23-dic) UNA factura emitida que NO está en el libro (de antes del corte, o que todavía no ha entrado), ni
  --     cobrada ni anulada, por justo este monto (entera, sin su retención, o su retención): las que «Dímelo» le da a la IA como
  --     facturas_fuera_del_libro (hasta 200 días atrás) menos las marcadas cobradas y las que están en borrador, fechadas hasta
  --     3 días después del depósito (los mismos días de gracia del paso 2)
  select format(case when m.monto = round(z.monto, 2) then 'la factura #%s%s es justo por este monto y no está en el libro'
                     when m.monto = round(z.monto - coalesce(z.retencion, 0), 2)
                       then 'la factura #%s%s, sin su retención, es justo por este monto y no está en el libro'
                     else 'la retención de la factura #%s%s es justo este monto, y esa factura no está en el libro' end,
                z.num, coalesce(' de ' || p.nombre, '')) into v
    from facturas_cobro z
    left join proyectos p on p.id = z.proyecto_id
   where coalesce(z.estado, 'emitida') = 'emitida' and not coalesce(z.pagada, false) and z.cobrada_el is null
     and z.contabilizado_en is null and coalesce(z.saldo_libro, 0) = 0 and coalesce(z.cobrado_libro, 0) = 0
     and z.fecha > m.fecha - 200 and z.fecha <= m.fecha + 3
     and m.monto in (round(z.monto, 2), round(z.monto - coalesce(z.retencion, 0), 2), nullif(round(z.retencion, 2), 0))
   order by z.fecha desc, z.id limit 1;
  if v is not null then
    return v;
  end if;
  -- 3. VARIAS facturas que suman justo el depósito (la misma búsqueda de la recomendación, con los 3 días de gracia)
  c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
  cb := fn_bandeja_cobro_de(f, m.monto, m.fecha + 3, case when c->>'clase' = 'procesador' then c->>'proc' end);
  if coalesce(cb, '{}'::jsonb) ? 'facturas' then
    return format('las facturas %s suman justo este depósito',
                  (select string_agg('#' || (y->>'num'), ', ' order by y->>'num') from jsonb_array_elements(cb->'facturas') y));
  elsif coalesce(cb, '{}'::jsonb) ? 'varias' then
    return 'hay varias combinaciones de facturas por cobrar que suman justo este depósito';
  end if;
  -- 4. quien lo manda paga por un cliente (lo dijo Edgar: banco_pagadores, o lo recordado de ese remitente es un cobro)
  if jsonb_typeof(m.propuesta->'pagador') = 'object' then
    return 'me dijiste que quien lo manda paga por un cliente';
  end if;
  if c ? 'clave' then
    select format('lo que recuerdo de %s es otra cosa (%s)', bm.nombre, bm.texto) into v
      from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa and bm.accion in ('cobro', 'anticipo');
    if v is not null then
      return v;
    end if;
  end if;
  -- 5. quien lo manda se llama como un cliente con facturas por cobrar
  if c->>'clase' in ('zelle_de', 'deposito') then
    n := array(select w from regexp_split_to_table(upper(translate(coalesce(c->>'nombre', ''), 'áéíóúüñÁÉÍÓÚÜÑ', 'aeiouunAEIOUUN')), '[^A-Z]+') w
                where length(w) >= 3 and w <> all (c_no));
    if cardinality(n) > 0 then
      select x->>'cliente' into v
        from jsonb_array_elements(f) x
        cross join lateral (select array(select w from regexp_split_to_table(upper(translate(coalesce(x->>'cliente', ''), 'áéíóúüñÁÉÍÓÚÜÑ', 'aeiouunAEIOUUN')), '[^A-Z]+') w
                                          where length(w) >= 3 and w <> all (c_no)) as k) z
        cross join lateral (select count(*) as comunes, max(length(a)) as largo from unnest(n) a where a = any (z.k)) q
       where q.comunes >= 2 or (q.comunes = 1 and q.largo >= 5 and least(cardinality(n), cardinality(z.k)) = 1)
       order by (x->>'fecha')::date desc limit 1;
      if v is not null then
        return format('quien lo manda se llama como tu cliente %s, que tiene facturas por cobrar', v);
      end if;
    end if;
  end if;
  -- 6. (24-dic) quien lo deposita es UN PROCESADOR DE TARJETAS: casi siempre es lo que los clientes pagaron con tarjeta, aunque
  --    ninguna factura case con él (la comisión no es de las conocidas, o la factura no está en el libro). PayPal no: ahí también cae
  --    lo de cada uno. (Tercera revisión) Pero las mismas empresas devuelven impuestos (TurboTax es de Intuit), devuelven cobros y
  --    prestan dinero: si el banco escribe algo de eso, frena igual y no se dice que lo pagó un cliente
  if c->>'clase' = 'procesador' and c->>'proc' in ('INTUIT', 'STRIPE', 'SQUARE', 'CLOVER', 'WORLDPAY', 'TARJETAS') then
    return format(case when upper(concat_ws(' ', m.desc_norm, m.memo)) ~ '(TAX|REFUND|CAPITAL|LOAN)'
                       then 'quien lo deposita es %s, y por lo que escribe el banco puede ser una devolución o un préstamo'
                       else 'quien lo deposita es %s: casi siempre es lo que tus clientes te pagan con tarjeta' end,
                  case when c->>'proc' = 'TARJETAS' then 'el servicio que te cobra las tarjetas' else c->>'nombre' end);
  end if;
  return null;
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_deposito_exacto(uuid, jsonb) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_deposito_exacto(uuid, jsonb) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_deposito_exacto(uuid, jsonb) is 'c17: (C-F45) lo que hay por cobrar que casa JUSTO con un depósito (un cobro anotado sin su depósito, una factura por ese monto fechada hasta 3 días después —con saldo en el libro, o emitida, sin cobrar y todavía fuera del libro—, varias que lo suman, un pagador de un cliente, lo recordado de ese remitente como cobro, o un remitente que se llama como un cliente con facturas por cobrar, o un procesador de tarjetas: casi siempre, lo que pagan los clientes; si el banco escribe una devolución o un préstamo, se dice eso), en una frase llana; nulo si no hay nada. Solo lee.';
$mx_l23$;

  v_paso := 'fn_bandeja_nombra_palabras(text,boolean)';
  execute $mx_l23$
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
  if k > 0 and not (w[e] = any (c_union) and not (w[e] = 'OF' and c > 0)) then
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
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_nombra_palabras(text, boolean) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_nombra_palabras(text, boolean) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_nombra_palabras(text, boolean) is 'c17: (C-F43, 24-dic) las palabras del nombre de un comercio, en su orden y sin las de relleno: del proveedor anotado en un gasto (verdadero), tal como se anotó, o del que escribe el banco (su desc_norm). Al texto del banco se le quita solo lo que se reconoce (la forma de pago, delante; números, referencias, una ciudad conocida y su estado, detrás) y lo demás es del nombre. Una cadena conocida, por su marca («=»). En el del banco: «~» delante de cada cosa reconocida detrás del nombre, y «+» al final si no se sabe cómo acaba. Solo mira el texto.';
$mx_l23$;

  v_paso := 'fn_bandeja_nombra_cuadra(text[],text[],boolean)';
  execute $mx_l23$
create or replace function public.fn_bandeja_nombra_cuadra(p_proveedor text[], p_banco text[], p_parecido boolean) returns boolean
language plpgsql immutable
set search_path = public, pg_temp
as $$
declare
  -- LAS PALABRAS QUE LLEVAN MUCHOS COMERCIOS: lo que venden, lo que son, dónde están. No son el nombre de ninguno
  c_comun constant text[] := array[
    -- (qué clase de comercio es)
    'SUPPLY', 'SUPPLIES', 'STORE', 'STORES', 'SHOP', 'SHOPS', 'MARKET', 'MART', 'DEPOT', 'HOME', 'CENTER', 'CENTRE', 'WAREHOUSE', 'OUTLET',
    'WHOLESALE', 'DISCOUNT', 'DOLLAR', 'CLUB', 'PLAZA', 'MALL', 'EXPRESS', 'STATION', 'SUPER', 'SUPERMARKET', 'GROCERY', 'GROCERIES',
    'PHARMACY', 'OFFICE', 'ONLINE', 'SERVICE', 'SERVICES', 'GROUP', 'SALES', 'TRADING', 'DISTRIBUTORS', 'DISTRIBUTION', 'ENTERPRISES',
    'SOLUTIONS', 'PRODUCTS', 'INDUSTRIAL', 'INDUSTRIES', 'CONSTRUCTION', 'CONTRACTOR', 'CONTRACTORS', 'BUILDER', 'BUILDERS', 'BUILDING',
    'IMPROVEMENT', 'EQUIPMENT', 'RENTAL', 'RENTALS', 'RENT', 'LEASING', 'REPAIR', 'INSTALLATION', 'DELIVERY', 'SHIPPING', 'STORAGE',
    'TIENDA', 'TIENDAS', 'MERCADO', 'SUPERMERCADO', 'FERRETERIA', 'ALMACEN', 'BODEGA', 'DEPOSITO', 'CASA', 'CENTRO', 'FARMACIA', 'OFICINA',
    'TALLER', 'DISTRIBUIDORA', 'COMERCIAL', 'SERVICIO', 'SERVICIOS', 'CONSTRUCCION', 'ALQUILER', 'RENTA', 'EQUIPO', 'EQUIPOS', 'ENVIO',
    'FLETE',
    -- (lo que venden: la obra)
    'MATERIAL', 'MATERIALS', 'MATERIALES', 'HARDWARE', 'LUMBER', 'WOOD', 'PLUMBING', 'ELECTRIC', 'ELECTRICAL', 'ELECTRICA', 'ELECTRICO',
    'ELECTRICOS', 'ELECTRICIDAD', 'ELECTRONICS', 'LIGHTING', 'LIGHTS', 'LAMPS', 'PAINT', 'PAINTS', 'PAINTING', 'TOOL', 'TOOLS', 'PARTS',
    'TILE', 'TILES', 'FLOOR', 'FLOORS', 'FLOORING', 'CARPET', 'STONE', 'MARBLE', 'GRANITE', 'CABINET', 'CABINETS', 'KITCHEN', 'KITCHENS',
    'BATH', 'DOOR', 'DOORS', 'WINDOW', 'WINDOWS', 'GLASS', 'ROOF', 'ROOFING', 'CONCRETE', 'CEMENT', 'BLOCK', 'SAND', 'STEEL', 'METAL',
    'METALS', 'IRON', 'FENCE', 'POOL', 'POOLS', 'LAWN', 'GARDEN', 'NURSERY', 'LANDSCAPE', 'LANDSCAPING', 'APPLIANCE', 'APPLIANCES',
    'FURNITURE', 'DRYWALL', 'INSULATION', 'CABLE', 'CABLES', 'FASTENERS', 'SCREWS', 'AIR', 'COOLING', 'HEATING', 'WASTE', 'DUMPSTER',
    'CLEANING', 'PERMIT', 'PERMITS',
    'PINTURA', 'PINTURAS', 'MADERA', 'MADERAS', 'PLOMERIA', 'HERRAMIENTA', 'HERRAMIENTAS', 'AZULEJO', 'AZULEJOS', 'LOSA', 'LOSAS', 'PISO',
    'PISOS', 'CEMENTO', 'CONCRETO', 'ARENA', 'BLOQUES', 'PUERTAS', 'VENTANAS', 'COCINA', 'COCINAS', 'BANO', 'BANOS', 'LUCES', 'LAMPARAS',
    'TORNILLOS', 'SUMINISTROS', 'LIMPIEZA', 'BASURA', 'PERMISO', 'PERMISOS', 'PIEZAS', 'REPUESTOS',
    -- (el carro, la comida y lo demás de cada día)
    'AUTO', 'CAR', 'TRUCK', 'TRUCKS', 'TIRE', 'TIRES', 'WASH', 'PARKING', 'TOLL', 'TOLLS', 'TOWING', 'GAS', 'GASOLINE', 'FUEL', 'FUELS',
    'DIESEL', 'OIL', 'PETROLEUM', 'FOOD', 'FOODS', 'RESTAURANT', 'CAFE', 'COFFEE', 'BAKERY', 'DELI', 'BAR', 'PIZZA', 'GRILL', 'BURGER',
    'BURGERS', 'TACO', 'TACOS', 'CHICKEN', 'LUNCH', 'DINNER', 'BREAKFAST', 'LIQUOR', 'WATER', 'ICE', 'HOTEL', 'MOTEL', 'INN', 'LAUNDRY',
    'INSURANCE', 'PHONE', 'WIRELESS', 'INTERNET', 'PRINTING',
    'GASOLINA', 'GASOLINERA', 'COMBUSTIBLE', 'ACEITE', 'LLANTAS', 'GOMAS', 'LAVADO', 'PEAJE', 'PEAJES', 'PARQUEO', 'ESTACIONAMIENTO',
    'CAMION', 'COMIDA', 'COMIDAS', 'ALMUERZO', 'DESAYUNO', 'CENA', 'RESTAURANTE', 'CAFETERIA', 'PANADERIA', 'CARNICERIA', 'AGUA', 'HIELO',
    'SEGURO', 'TELEFONO',
    -- (lo que pone el banco, lo que se escribe por decir algo, y dónde queda)
    'PAYMENT', 'PURCHASE', 'CARD', 'DEBIT', 'CREDIT', 'COMPRA', 'COMPRAS', 'GASTO', 'GASTOS', 'PAGO', 'PAGOS', 'TARJETA', 'MAS', 'USA',
    'AMERICA', 'AMERICAN', 'NATIONAL', 'INTERNATIONAL', 'GLOBAL', 'GENERAL', 'FLORIDA', 'CITY', 'COUNTY',
    -- (lo que se anota por no decir el nombre: antes eran de relleno; ahora no son el nombre de nadie)
    'SIN', 'DECIR', 'NOMBRE', 'PROVEEDOR', 'VARIOS', 'OTRO', 'OTROS', 'PARA', 'CON', 'DEL', 'LOS', 'LAS', 'POR', 'UNA', 'FOTO', 'RECIBO'];
  c_letras constant text := 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  v_p   text[] := coalesce(p_proveedor, '{}');
  v_n   text[] := coalesce(p_banco, '{}');
  v_pro text;
  v_nom text := '';   -- (el nombre que escribe el banco, y detrás lo que se reconoció)
  v_sin text := '';   -- (lo mismo, sin los números)
  v_ok  boolean := false;
  x     text;
begin
  if cardinality(v_p) = 0 or cardinality(v_n) = 0 then
    return false;
  end if;
  if coalesce(p_parecido, false) then
    -- (SE LE PARECE, para avisar: uno de los dos nombres empieza por el otro, palabra a palabra)
    v_n := array(select t.x from unnest(v_n) with ordinality as t(x, i) where left(t.x, 1) not in ('~', '+') order by t.i);
    x := ltrim(array_to_string(v_p, ' '), '=') || ' ';
    v_nom := ltrim(array_to_string(v_n, ' '), '=') || ' ';
    if not (left(v_nom, length(x)) = x or left(x, length(v_nom)) = v_nom) then
      return false;
    end if;
    if length(v_nom) < length(x) then
      v_p := v_n;
    end if;
  else
    -- «+»: no se sabe cómo acaba el nombre que escribe el banco. No casa con nada
    if v_n[cardinality(v_n)] = '+' then
      return false;
    end if;
    -- EL MISMO NOMBRE, ENTERO (pegado: «WAL MART» es WALMART). Lo de detrás que se reconoció (~) puede ser parte del nombre anotado,
    -- por su orden y con o sin su número («Super 8», «Home Depot Tampa»)
    v_pro := replace(array_to_string(v_p, ''), '=', '');
    foreach x in array v_n loop
      if left(x, 1) = '~' then
        v_ok := v_ok or v_nom = v_pro or v_sin = v_pro;
        v_nom := v_nom || substr(x, 2);
        v_sin := v_sin || rtrim(substr(x, 2), '0123456789');
      else
        v_nom := v_nom || ltrim(x, '=');
        v_sin := v_nom;
      end if;
    end loop;
    if not (v_ok or v_nom = v_pro or v_sin = v_pro) then
      return false;
    end if;
    -- (y lo que el banco escribe como NOMBRE lleva una palabra propia: «Tile Depot Ocala» no es «TILE DEPOT … OCALA FL»)
    v_ok := false;
    foreach x in array v_n loop
      exit when left(x, 1) = '~';
      v_ok := v_ok or left(x, 1) = '=' or (length(x) >= 3 and translate(x, c_letras, '') = '' and x <> all (c_comun));
    end loop;
    if not v_ok then
      return false;
    end if;
  end if;
  -- y con una palabra PROPIA (tres letras o más, solo letras, que no lleven muchos comercios): «Gasolina», «Tile Depot» o «ZQ
  -- Electric Supply» no son el nombre de nadie. Una cadena conocida («=») lo es siempre
  foreach x in array v_p loop
    if left(x, 1) = '=' or (length(x) >= 3 and translate(x, c_letras, '') = '' and x <> all (c_comun)) then
      return true;
    end if;
  end loop;
  return false;
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_nombra_cuadra(text[], text[], boolean) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_nombra_cuadra(text[], text[], boolean) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_nombra_cuadra(text[], text[], boolean) is 'c17: (C-F43, 24-dic) ¿dos nombres, ya en palabras (fn_bandeja_nombra_palabras), son el mismo comercio?: el del proveedor anotado y el que escribe el banco tienen que ser el mismo nombre, entero, con una palabra propia (o una cadena conocida). Con p_parecido, para avisar y nunca para registrar, basta con que uno empiece por el otro. Solo compara las palabras.';
$mx_l23$;

  v_paso := 'fn_bandeja_nombra(text,text)';
  execute $mx_l23$
create or replace function public.fn_bandeja_nombra(p_proveedor text, p_desc_norm text) returns boolean
language plpgsql immutable
set search_path = public, pg_temp
as $$
begin
  return fn_bandeja_nombra_cuadra(fn_bandeja_nombra_palabras(p_proveedor, true), fn_bandeja_nombra_palabras(p_desc_norm, false), false);
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_nombra(text, text) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_nombra(text, text) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_nombra(text, text) is 'c17: (C-F43, 24-dic) ¿el banco nombra al comercio de ese gasto?: compara el proveedor anotado con el nombre del comercio que el banco escribe, y cuenta solo si son el mismo nombre, entero, y todo lo demás que dice el banco se reconoce (la forma de pago, números, una ciudad conocida y su estado). Solo compara textos.';
$mx_l23$;

  v_paso := 'fn_bandeja_no_compra(text,text,numeric,text,text)';
  execute $mx_l23$
create or replace function public.fn_bandeja_no_compra(p_desc_norm text, p_memo text, p_monto numeric, p_tipo text, p_cheque text) returns text
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  t     text := ' ' || btrim(regexp_replace(upper(concat_ws(' ', p_desc_norm, p_memo)), '[^[:alnum:]]+', ' ', 'g')) || ' ';
  v_tip text := upper(btrim(coalesce(p_tipo, '')));
  v_com boolean;
  c     jsonb;
begin
  -- (lo escribe con las palabras de una compra con la tarjeta: «POS WITHDRAWAL», «CHECK CARD PURCHASE»)
  v_com := t ~ ' (POS|PURCHASE|CHECKCARD|CHECK CARD|DEBIT CARD) ';
  if t ~ ' ZELLE ' then
    return 'un Zelle';
  elsif t ~ ' VENMO ' then
    return 'un pago por Venmo';
  elsif t ~ ' (CASH APP|CASHAPP) ' then
    return 'un pago por Cash App';
  elsif t ~ ' (APPLE CASH|WESTERN UNION|MONEYGRAM|REMITLY|XOOM) ' then
    return 'un envío de dinero';
  elsif v_tip = 'CHECK' or ltrim(coalesce(p_cheque, ''), '0 ') ~ '^[0-9]+$' or t ~ '(^ (CHECK|CHK|CHEQUE) ([0-9]| ?$|NO |NUMBER |PAID )| (CASHIERS|CASHIER S|CERTIFIED|OFFICIAL) CHECK )' then
    return 'un cheque';
  elsif v_tip in ('FEE', 'SRVCHG')
        or t ~ ' (LATE|ANNUAL|MEMBERSHIP|PLAN|TRANSACTION|SERVICE|MONTHLY|MAINTENANCE|OVERDRAFT|WIRE|TRANSFER|ADVANCE|ITEM|NSF|ATM|PAYMENT|INTEREST) (FEE|FEES|CHARGE|CHARGES|CHARGED) '
        or t ~ ' (NSF|OVERDRAFT|FINANCE CHARGE) ' then
    return case when t ~ ' (INTEREST|FINANCE) (CHARGE|CHARGES|CHARGED) ' then 'intereses' else 'un cargo del banco' end;
  elsif t ~ ' (WIRE (TRANSFER|OUT|TRF|TRSF|XFER|PAYMENT|TYPE|DEBIT|REF)|(DOMESTIC|INTERNATIONAL|INTL|OUTGOING|OUTBOUND|ONLINE|BOOK) WIRE|FEDWIRE|FEDNOW|RTP|REAL TIME (PAYMENT|PMT|TRANSFER)) ' then
    return 'una transferencia';
  elsif t ~ ' (IRS|USATAXPYMT|USATAX|EFTPS|TAXPYMT|TREAS|US TREASURY|(DEPT|DEPARTMENT) (OF )?REVENUE|DEPT REV|TAX (PAYMENT|PYMT|PMT|DEPOSIT|COLLECTOR)|(SALES|STATE|PAYROLL|PROPERTY|FRANCHISE|FEDERAL|INCOME|FL|FLA) TAX) ' then
    return 'un pago de impuestos';
  elsif t ~ ' (CASH ADVANCE|CASH ADV|QUASI CASH) ' then
    return 'un adelanto de efectivo';
  elsif t ~ ' (BALANCE TRANSFER|BAL TRANSFER|BAL TRF) ' then
    return 'un saldo pasado de otra tarjeta';
  elsif v_tip in ('ATM', 'CASH') or (not v_com and t ~ ' (ATM|WITHDRAWAL|WITHDRAW|WITHDRWL|WTHDRWL|WDRL|RETIRO) ') then
    return 'un retiro de efectivo';
  elsif v_tip = 'INT' then
    return 'intereses';
  elsif t ~ ' (INSTALLMENT|INSTALLMENTS|INSTALMENT|AFFIRM|KLARNA|AFTERPAY|SEZZLE|QUADPAY|SPLITIT|SUNBIT|WISETACK|PAY OVER TIME|PLAN IT|MY CHASE PLAN|PLAN PAYMENT|PLAN PMT|PAY IN 4) ' then
    return 'una cuota de un plan de pagos';
  elsif t ~ ' (LOAN|MORTGAGE|LINE OF CREDIT) (PAYMENT|PMT|PYMT) ' or fn_bandeja_prestamista(p_desc_norm) is not null then
    return 'el pago de un préstamo';
  elsif v_tip = 'XFER' then
    return 'una transferencia';
  end if;
  c := fn_bandeja_contraparte(p_desc_norm, p_memo, p_monto, p_tipo, p_cheque);
  return case when c->>'emisor' = 'interes' then 'intereses'
              when c->>'emisor' is not null or c ? 'comision' then 'un cargo del banco'
              when c->>'clase' = 'cheque' and not v_com then 'un cheque'
              when c->>'clase' = 'cajero' then 'un retiro de efectivo'
              when c->>'clase' in ('zelle_a', 'zelle_de') then 'un envío de dinero'
              when c->>'clase' = 'transferencia' then 'una transferencia o el pago de una tarjeta'
              when c->>'clase' = 'nomina' then 'un pago de nómina' end;
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_no_compra(text, text, numeric, text, text) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_no_compra(text, text, numeric, text, text) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_no_compra(text, text, numeric, text, text) is 'c17: (C-F43, 24-dic) qué es un cargo que NO es una compra, en llano (un Zelle, un cheque, una transferencia, un pago de impuestos, un retiro o un adelanto de efectivo, intereses, un cargo del banco, una cuota, el pago de un préstamo…), por lo que escribe el banco y el tipo que manda; nulo si es una compra. Lo que no es una compra nunca entra solo ni se une solo a un gasto de Operaciones. Solo lee.';
$mx_l23$;

  v_paso := 'fn_bandeja_dia_compra(date,date,text,text)';
  execute $mx_l23$
create or replace function public.fn_bandeja_dia_compra(p_fecha date, p_transaccion date, p_memo text, p_descripcion text) returns date
language plpgsql immutable
set search_path = public, pg_temp
as $$
declare
  r   text[];
  v_m int;
  v_d int;
  v_a int;
  v_f date;
begin
  if p_transaccion is not null or p_fecha is null then
    return p_transaccion;
  end if;
  r := regexp_match(concat_ws(' ', p_memo, p_descripcion),
                    '(?:^|[^0-9/])(0?[1-9]|1[0-2])/(0?[1-9]|[12][0-9]|3[01])(?:/(?:20)?[0-9]{2})?(?:[^0-9/]|$)');
  if r is null then
    return null;
  end if;
  v_m := r[1]::int;
  v_d := r[2]::int;
  v_a := extract(year from p_fecha)::int
         - case when (v_m, v_d) > (extract(month from p_fecha)::int, extract(day from p_fecha)::int) then 1 else 0 end;
  if v_d > extract(day from (make_date(v_a, v_m, 1) + interval '1 month' - interval '1 day')) then
    return null;
  end if;
  v_f := make_date(v_a, v_m, v_d);
  return case when v_f between p_fecha - 10 and p_fecha then v_f end;
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_dia_compra(date, date, text, text) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_dia_compra(date, date, text, text) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_dia_compra(date, date, text, text) is 'c17: (C-F43, 24-dic) el día de la compra de un movimiento, si el banco lo da: el que manda aparte, o el «MM/DD» de su nota o su descripción si cae en los diez días de antes; si no, nulo. Solo mira lo que le dan.';
$mx_l23$;

  v_paso := 'fn_bandeja_misma_tienda(text,text)';
  execute $mx_l23$
create or replace function public.fn_bandeja_misma_tienda(p_proveedor text, p_desc_norm text) returns boolean
language plpgsql immutable
set search_path = public, pg_temp
as $$
declare
  x text;
begin
  foreach x in array string_to_array(btrim(regexp_replace(upper(coalesce(p_proveedor, '')), '[^[:alnum:]#&]+', ' ', 'g')), ' ') loop
    if length(x) >= 4 and x not in ('THE', 'INC', 'LLC', 'CORP', 'STORE', 'SUPPLY', 'COMPANY', 'SERVICES')
       and position(' ' || x || ' ' in ' ' || coalesce(p_desc_norm, '') || ' ') > 0 then
      return true;
    end if;
  end loop;
  return false;
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_misma_tienda(text, text) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_misma_tienda(text, text) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_misma_tienda(text, text) is 'c17: (C-F43, 24-dic) la pregunta que hace la puerta del banco para un recibo con otro total (¿una palabra del proveedor está en lo que escribe el banco?): para saber de antes lo que va a decir. No respalda nada: eso es fn_bandeja_nombra. Solo compara textos.';
$mx_l23$;

  v_paso := 'fn_bandeja_co(text)';
  execute $mx_l23$
create or replace function public.fn_bandeja_co(p text) returns text
language sql immutable
set search_path = public, pg_temp
as $$
  select case when upper(btrim(p)) ~ '^CO([^[:alpha:]]|$)' then btrim(p) else 'CO ' || nullif(btrim(p), '') end
$$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_co(text) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_co(text) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_co(text) is 'c17: el CO de un gasto o de un registro, como se dice en una frase: con «CO » delante solo si no lo trae ya. Nulo si no tiene.';
$mx_l23$;

  v_paso := 'fn_bandeja_lo_deshizo(uuid)';
  execute $mx_l23$
create or replace function public.fn_bandeja_lo_deshizo(p_movimiento uuid) returns boolean
language sql stable
set search_path = public, pg_temp
as $$
  select exists (select 1 from bandeja_hechos h
                  where h.movimiento_id = p_movimiento and h.deshecho_el is not null
                    and h.deshecho_motivo is distinct from 'Llegó su recibo: lo registrado se cambió por él')
         or exists (select 1 from banco_casados bc
                     where bc.movimiento_id = p_movimiento and bc.deshecho_el is not null
                       and coalesce(bc.deshecho_motivo, '') !~ '(^Su papel se (rehízo|reversó)|Llegó su ticket \()')
$$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_lo_deshizo(uuid) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_lo_deshizo(uuid) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_lo_deshizo(uuid) is 'c17: (24-dic) ¿el registro que tuvo este movimiento lo deshizo el dueño (aquí o en Banco)?: no, si el banco lo soltó solo porque su recibo se anuló o cambió, o si se cambió por su recibo. Para no decirle que deshizo algo que no deshizo. Solo lee.';
$mx_l23$;

  v_paso := 'fn_bandeja_sin_foto_lote(uuid)';
  execute $mx_l23$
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
  -- (lo barato primero: sin ningún gasto sin foto —o anulado— de esos días por registrar, no hay nada que mirar)
  if not exists (select 1 from recibos r
                  where r.estado in ('sin_foto', 'anulado') and r.total is not null and r.contabilizado_en is null
                    and coalesce(r.fecha, fn_fecha_miami(r.creado)) between v_desde and v_hasta) then
    return c_nada;
  end if;
  -- 1. LOS QUE CUADRAN EXACTO (estrictos), cargo por cargo
  with gastos as materialized (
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
                               and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso'))),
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
                  order by (b.recibo is null), b.fdoc, b.numero limit 1) as en_libro,
                (select jsonb_agg(jsonb_strip_nulls(jsonb_build_object('recibo', b.recibo, 'fecha', b.fdoc, 'total', -b.monto,
                                                                       'proveedor', nullif(btrim(rb.proveedor), ''))) order by b.fdoc, b.numero)
                   from libres b
                   join recibos rb on rb.id = b.recibo
                  where b.cuenta = x.mov_cuenta and b.monto <> x.monto and b.fdoc between x.desde and x.mov_fecha + 3
                    and (abs(b.monto - x.monto) <= 0.12 * greatest(abs(b.monto), abs(x.monto)) or fn_bandeja_misma_tienda(rb.proveedor, x.desc_norm))
                    and not (coalesce(x.propuesta->'descartados', '[]'::jsonb) ? (b.asiento_id::text || ':' || b.orden))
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
  return jsonb_build_object('cargos', v_car, 'cerca', v_cer);
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_sin_foto_lote(uuid) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_sin_foto_lote(uuid) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_sin_foto_lote(uuid) is 'c17: (C-F43, 23-dic) la regla del gasto de Operaciones sin foto, calculada UNA vez para todos los cargos pendientes (o para uno, con los gastos de sus días): {cargos: {id del cargo: sus gastos que cuadran, unico, por}, cerca: [los gastos sin foto sin cargo, con lo que hace falta para decir si se parecen a uno]}. La pide fn_bandeja_leer una vez por llamada, y fn_bandeja_sin_foto para un cargo; lo de cada cargo lo saca fn_bandeja_sin_foto_de. Solo lee.';
$mx_l23$;

  v_paso := 'fn_bandeja_sin_foto_de(uuid[],jsonb)';
  execute $mx_l23$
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
     or (coalesce(p_lote->'cargos', '{}'::jsonb) = '{}'::jsonb and jsonb_array_length(coalesce(p_lote->'cerca', '[]'::jsonb)) = 0) then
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
         nom as materialized (
           select d.desc_norm, fn_bandeja_nombra_palabras(d.desc_norm, false) as pal
             from (select distinct p.desc_norm from par p where p.pide_nombre) d),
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
                    when p.pide_nombre
                         -- (solo para avisar «se parece a…»: basta con que un nombre empiece por el otro. Lo barato primero: si no
                         -- empiezan por la misma palabra, no; con la Bandeja llena son miles de pares)
                         and split_part(ltrim(p.pal, '='), ' ', 1) = split_part(ltrim(n.pal[1], '='), ' ', 1)
                         and fn_bandeja_nombra_cuadra(string_to_array(p.pal, ' '), n.pal, true)
                         then case when p.casi then 'otro_total' else 'parte' end
                  end as por
             from par p
             left join nom n on n.desc_norm = p.desc_norm),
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
  select coalesce(jsonb_object_agg(k.id, coalesce(p_lote->'cargos'->k.id, c_vacio) || jsonb_build_object('cerca', coalesce(v_cer->k.id, '[]'::jsonb))),
                  '{}'::jsonb)
    into v
    from (select u.id::text as id from unnest(p_movimientos) u(id) where p_lote->'cargos' ? u.id::text
          union
          select jsonb_object_keys(v_cer)) k;
  return v;
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_sin_foto_de(uuid[], jsonb) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_sin_foto_de(uuid[], jsonb) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_sin_foto_de(uuid[], jsonb) is 'c17: (C-F43, 23-dic) lo de UNOS cargos dentro de un lote de la regla (fn_bandeja_sin_foto_lote): {id del cargo: {estrictos, unico, por, cerca (lo que se le parece y no se une, con su razón)}}, solo de los que tienen algo. No lee los gastos otra vez: es lo que la tarjeta enseña; lo que se registra lo mira la validación en el momento.';
$mx_l23$;

  v_paso := 'fn_bandeja_sin_foto(uuid)';
  execute $mx_l23$
create or replace function public.fn_bandeja_sin_foto(p_movimiento uuid default null) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  v   jsonb;
begin
  perform fn_bandeja_exigir_dueno();
  if p_movimiento is null then
    -- (los cargos con algún candidato, por fecha: lo que la rutina recorre)
    select coalesce(jsonb_agg(e.value order by (e.value->>'fecha')::date, (e.value->>'movimiento')::uuid), '[]'::jsonb) into v
      from jsonb_each(fn_bandeja_sin_foto_lote(null)->'cargos') e;
    return v;
  end if;
  return coalesce(fn_bandeja_sin_foto_de(array[p_movimiento], fn_bandeja_sin_foto_lote(p_movimiento))->(p_movimiento::text),
                  jsonb_build_object('estrictos', '[]'::jsonb, 'unico', false, 'cerca', '[]'::jsonb));
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_sin_foto(uuid) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_sin_foto(uuid) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_sin_foto(uuid) is 'c17: (C-F43) LA REGLA del cargo que cuadra exacto con un gasto de Operaciones sin foto, calculada en el momento (nunca guardada): de un movimiento, {estrictos (los gastos que cuadran: recibo, fecha, total, obra, CO, cuenta…), unico (el único caso que entra solo), por (por qué no), cerca (lo que se le parece y no se une, con su razón)}; sin movimiento, los cargos pendientes con algún candidato. Solo lee. La usan la recomendación, la validación, la rutina y la puerta del banco (c6), que la llama por su nombre.';
$mx_l23$;

  v_paso := 'fn_bandeja_gasto_claro(jsonb)';
  execute $mx_l23$
create or replace function public.fn_bandeja_gasto_claro(p_sf jsonb) returns boolean
language sql immutable
set search_path = public, pg_temp
as $$
  select coalesce(jsonb_array_length(p_sf->'estrictos') = 1
                  and (p_sf->'estrictos'->0->>'nombra')::boolean and not (p_sf ? 'no_compra')
                  and not ((p_sf->'estrictos'->0->>'fecha')::date > (p_sf->>'fecha')::date
                           or coalesce((p_sf->'estrictos'->0->>'fecha')::date > (p_sf->>'compra')::date + 1, false)), false)
$$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_gasto_claro(jsonb) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_gasto_claro(jsonb) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_gasto_claro(jsonb) is 'c17: (C-F43, 24-dic) ¿el único gasto de Operaciones sin foto que cuadra con un cargo es claramente el suyo? (el banco nombra a su proveedor, es una compra y el gasto no es de después): solo entonces un cargo contestado a mano con la misma cuenta y obra se une a él sin preguntar. Solo mira lo que le dan.';
$mx_l23$;

  v_paso := 'fn_bandeja_sin_foto_validar(numeric,jsonb,jsonb)';
  execute $mx_l23$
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
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_sin_foto_validar(numeric, jsonb, jsonb) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_sin_foto_validar(numeric, jsonb, jsonb) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_sin_foto_validar(numeric, jsonb, jsonb) is 'c17: (C-F43, 23-dic) lo que dice la validación de «es ese gasto de Operaciones sin foto» para un cargo, con la regla de ese cargo ya mirada (lo que devuelve fn_bandeja_sin_foto): {datos (cuenta, obra, CO y recibo de ese gasto; exacto), texto, falta, cambio}. La usan fn_bandeja_validar (con la regla del momento) y la tarjeta (con la que ya trae). Solo mira lo que le dan.';
$mx_l23$;

  v_paso := 'fn_bandeja_sin_foto_rec(uuid,jsonb)';
  execute $mx_l23$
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
  v_esp  text;
  v_pre  text;
begin
  perform fn_bandeja_exigir_dueno();
  select * into m from movimientos_banco where id = p_movimiento;
  if not found or m.estado <> 'pendiente' or m.monto >= 0 then
    return null;
  end if;
  v_mot := coalesce(m.propuesta->>'motivo', 'sin_propuesta');
  if v_mot not in ('ticket_en_bandeja', 'sin_ticket') then
    return null;
  end if;
  if p_sf is not null then
    -- (con la regla ya calculada para toda la Bandeja: lo de este cargo viene dado; si no hay nada suyo, nada que decir)
    if jsonb_typeof(p_sf) <> 'object' then
      return null;
    end if;
    sf := p_sf;
  else
    -- (lo barato primero: sin ningún gasto sin foto —o anulado sin foto— de esos días, no hay nada que mirar)
    if not exists (select 1 from recibos r
                    where r.estado in ('sin_foto', 'anulado') and nullif(btrim(r.ruta), '') is null and r.total is not null
                      and r.contabilizado_en is null
                      and coalesce(r.fecha, fn_fecha_miami(r.creado)) between least(m.fecha, coalesce(m.fecha_transaccion, m.fecha)) - 7 and m.fecha + 3) then
      return null;
    end if;
    sf := fn_bandeja_sin_foto(m.id);
  end if;
  v_n := jsonb_array_length(coalesce(sf->'estrictos', '[]'::jsonb));
  v_usd := fn_bandeja_usd(abs(m.monto));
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
  if jsonb_typeof(sf->'tienda') = 'array' then
    select string_agg(format('%s%s del %s', case when t.o->>'proveedor' is not null then '«' || left(t.o->>'proveedor', 40) || '», ' else '' end,
                             fn_bandeja_usd((t.o->>'total')::numeric), fn_bandeja_dia((t.o->>'fecha')::date)), '; ' order by t.n) filter (where t.n <= 3),
           jsonb_agg(t.o->'recibo' order by t.n)
      into v_tie, v_oid
      from jsonb_array_elements(sf->'tienda') with ordinality as t(o, n);
    v_tie := format('hay %s esperando su cargo, con otro total (%s%s)',
                    case when jsonb_array_length(v_oid) = 1 then 'otro recibo que puede ser de esa tienda'
                         else jsonb_array_length(v_oid) || ' recibos que pueden ser de esa tienda' end, v_tie,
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
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_sin_foto_rec(uuid, jsonb) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_sin_foto_rec(uuid, jsonb) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_sin_foto_rec(uuid, jsonb) is 'c17: (C-F43) la tarjeta de un cargo que cuadra (o casi) con un gasto de Operaciones sin foto: la recomendación «gasto» con su recibo, su obra y su CO (y por qué no entró solo), la pregunta con un botón por gasto si cuadran varios o si ese registro se deshizo, el aviso de lo que se le parece y no se une, {nota} si solo es algo que decir, o nulo. Con lo de ese cargo ya calculado (fn_bandeja_sin_foto_de) no hace las cuentas otra vez; sin ello, las hace para su cargo. No escribe nada. (Cierre de la revisión del 23-dic) La pregunta con un botón por gasto no nombra la obra ni el CO si la cuenta de ese gasto no los lleva (el botón lleva su nota); y la confirmación de «Es el que ya registré» dice con qué fecha quedan lo deshecho y el registro nuevo si el mes de aquel registro ya cerró.';
$mx_l23$;

  v_paso := 'fn_bandeja_en_banco(jsonb)';
  execute $mx_l23$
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
  c_cerr   constant text := ' El mes de ese cargo ya está cerrado: lo deshecho y el registro nuevo quedan con fecha del %s, el primer '
                            'día abierto.';
begin
  perform fn_bandeja_exigir_dueno();
  if to_regclass('public.puente_en_banco') is null
     or to_regprocedure('public.fn_puentes_en_banco_igual(bigint,uuid)') is null then
    return c_nada;
  end if;
  -- (lo barato primero: sin ningún gasto que espere su foto, no hay nada que mirar)
  if not exists (select 1 from puente_documentos d where d.tabla = 'recibos' and d.estado = 'pendiente' and d.codigo = 'sin_foto') then
    return c_nada;
  end if;
  select * into cfg from bandeja_config where id = 1;
  v_enc := coalesce(cfg.solo, false) and coalesce(cfg.solo_sin_foto, false);
  v_corte := coalesce((select max(pe.hasta) + 1 from periodos pe where pe.tipo = 'apertura'), date '2026-10-01');
  for e in
    with gastos as materialized (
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
                                 and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso'))),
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
  return jsonb_build_object('unir', v_unir, 'avisos', v_av);
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_en_banco(jsonb) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_en_banco(jsonb) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_en_banco(jsonb) is 'c17: (C-F44) LA REGLA del gasto de Operaciones sin foto cuyo cargo YA estaba registrado, calculada en el momento: {unir (los pares que se unen solos: un solo par, dicen lo mismo, el banco nombra al proveedor del gasto, es una compra, el gasto no es de después, mes abierto, sin conciliar y «entra solo» encendido), avisos (uno por gasto, con su motivo, su texto, sus candidatos y sus botones)}. p {recibos, movimientos} limita lo que devuelve. Solo lee.';
$mx_l23$;

  v_paso := 'fn_bandeja_unir(uuid,bigint,jsonb)';
  execute $mx_l23$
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
begin
  v_quien := fn_bandeja_quien();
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
      v_res := fn_banco_casar_con(p_mov, jsonb_build_object('recibo', p_recibo, 'no', true), v_mot);
      v_txt := 'Anotado: son dos compras. No los uno ni te lo pregunto otra vez.';
    elsif v_que = 'quita_no' then
      v_res := fn_banco_casar_con(p_mov, jsonb_build_object('recibo', p_recibo, 'quita_no', true), null);
      v_txt := 'Quitado: ya no está dicho que son dos compras.';
    else
      select * into m from movimientos_banco where id = p_mov;
      if m.id is null or m.estado <> 'casado' or m.casado_clase is distinct from 'clasificado' or m.asiento_id is null then
        raise exception using errcode = 'MX008', message = 'Ese cargo ya no está registrado como estaba: míralo otra vez.';
      end if;
      v_ig := fn_puentes_en_banco_igual(p_recibo, m.asiento_id);
      if v_ig is null then
        raise exception using errcode = 'MX008', message = 'Ese gasto de Operaciones ya no existe.';
      end if;
      if v_que = 'corrige_registro' then
        if coalesce((v_ig->>'igual')::boolean, false) then
          -- (ya dicen lo mismo: no hay nada que corregir, se unen)
          v_res := fn_banco_casar_con(p_mov, jsonb_build_object('recibo', p_recibo, 'une', 'toque'), null);
          v_txt := 'Unido: el gasto y el registro ya decían lo mismo. El libro no cambió.';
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
          v_res := fn_bandeja_hacer(m.id, 'gasto', jsonb_build_object('recibo', p_recibo), jsonb_build_object('fuente', 'recomendacion'));
          if not coalesce((v_res->>'hecho')::boolean, false) then
            -- (todo o nada: lo deshecho se queda como estaba)
            raise exception using errcode = 'MX008',
              message = 'No pude registrarlo otra vez con lo del gasto, así que no cambié nada. '
                        || coalesce(v_res->>'por_que', 'Mira ese cargo en Banco.');
          end if;
          select p.nombre into v_obra from recibos r join proyectos p on p.id = btrim(r.proyecto_id) where r.id = p_recibo;
          v_txt := format('Corregido: el cargo quedó registrado con lo del gasto (%s, «%s»). Lo de antes quedó anulado y escrito.',
                          coalesce(v_obra, 'su obra'), fn_bandeja_cuenta_llana(v_ig->>'cuenta_gasto'));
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
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_unir(uuid, bigint, jsonb) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_unir(uuid, bigint, jsonb) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_unir(uuid, bigint, jsonb) is 'c17: (C-F44) lo que el dueño contesta de un gasto de Operaciones sin foto y su cargo YA registrado: unirlos (el libro no se mueve), separarlos o decir que son dos compras (con su motivo), quitar ese «no», corregir el registro con lo del gasto (deshace y registra otra vez, todo o nada) o cambiar la obra del gasto por la del registro. Todo por las puertas del banco; lo que la regla no deja devuelve {hecho: false, por_que} sin cambiar nada. (Cierre de la revisión del 23-dic) Hecha la respuesta, los otros cargos pendientes cuya propuesta nombraba ese gasto se miran otra vez en ese momento (hasta 12; lo que falle al mirar no tumba la respuesta): su tarjeta deja de decir que parecen la compra de ese gasto.';
$mx_l23$;

  v_paso := 'fn_bandeja_validar(uuid,text,jsonb)';
  execute $mx_l23$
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
                         then jsonb_build_object('llamar', v_op->>'llamar', 'args', coalesce(v_op->'args', '{}'::jsonb)) end));
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_validar(uuid, text, jsonb) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_validar(uuid, text, jsonb) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_validar(uuid, text, jsonb) is 'c17: valida una acción de la lista cerrada para un movimiento pendiente contra las cuentas, las obras, las facturas y los montos de la base: {ok, accion, datos, texto llano, falta, pide_obra, cambio, opcion_banco (de una opción de c6: su puerta y sus argumentos)}. No escribe nada. Otra acción, 22023.';
$mx_l23$;

  v_paso := 'fn_bandeja_recordar(uuid,text,jsonb,boolean,text)';
  execute $mx_l23$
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
     or p_accion not in ('gasto', 'personal', 'cobro', 'anticipo', 'prestamo', 'aporte', 'traspaso', 'cuadrilla', 'contratista', 'otro_ingreso') then
    return null;   -- no dice quién (un cheque, el cajero) o no es algo que se recuerde (una opción de c6)
  end if;
  -- (un procesador de tarjetas deposita lo de MUCHOS clientes: de él no se recuerda «paga la obra X»)
  if c->>'clase' = 'procesador' and p_accion in ('cobro', 'anticipo') then
    return null;
  end if;
  -- (cuarta vuelta) LO QUE SALE HACIA UN PRESTAMISTA es la cuota de un préstamo: de él no se recuerda «es un gasto» (las cuotas
  -- siguientes dejaban de avisar y salían como «Intereses · ya me lo dijiste», y con «que entre solo» entraban sin un toque)
  if m.monto < 0 and p_accion in ('gasto', 'personal', 'contratista', 'cuadrilla') and fn_bandeja_prestamista(m.desc_norm) is not null then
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
                              when coalesce(t->>'cuenta', '') like '13%' then 'El material a la bodega no entra solo: te lo pregunto cada vez.'
                              else 'Solo los cargos de un comercio (un gasto general o algo personal) pueden entrar solos.' end end));
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_recordar(uuid, text, jsonb, boolean, text) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_recordar(uuid, text, jsonb, boolean, text) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_recordar(uuid, text, jsonb, boolean, text) is 'c17: guarda en bandeja_memoria lo que Edgar dijo de la contraparte de ese movimiento (la plantilla de la acción, sin obra fija ni factura); «solo» únicamente para un comercio con un gasto que no lleva obra o con algo personal. Nulo si la contraparte no dice quién, si es un procesador de tarjetas (cobra por muchos clientes) o si la acción no se recuerda; y, de un depósito personal (C-F45), si lo recordado de ese remitente es un cobro o un anticipo (no se pisa) o si «mío» no viene de una persona por Zelle.';
$mx_l23$;

  v_paso := 'fn_bandeja_config(jsonb)';
  execute $mx_l23$
create or replace function public.fn_bandeja_config(p jsonb) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_quien uuid;
  v_tope  numeric;
  r       bandeja_config;
begin
  v_quien := fn_bandeja_quien();
  if p ? 'solo_tope' then
    v_tope := fn_bandeja_num(p->>'solo_tope');
    if v_tope is null or v_tope < 0 or v_tope > 5000 then
      raise exception using errcode = '22023', message = 'El tope de lo que entra solo es un monto entre 0 y 5,000.00.';
    end if;
  end if;
  perform set_config('mx_bandeja.escribe', 'bandeja_config', true);
  update bandeja_config
     set solo = coalesce((p->>'solo')::boolean, solo),
         solo_por = case when (p->>'solo')::boolean then v_quien else solo_por end,
         solo_el = case when (p->>'solo')::boolean then now() else solo_el end,
         solo_tope = coalesce(v_tope, solo_tope),
         dimelo = coalesce((p->>'dimelo')::boolean, dimelo),
         -- (20-dic, C-F43) que el cargo que cuadra exacto con un gasto de Operaciones sin foto entre solo
         solo_sin_foto = coalesce((p->>'solo_sin_foto')::boolean, solo_sin_foto),
         actualizado = now(), actualizado_por = v_quien
   where id = 1
  returning * into r;
  perform set_config('mx_bandeja.escribe', '', true);
  return jsonb_build_object('solo', r.solo, 'solo_tope', r.solo_tope, 'dimelo', r.dimelo)
         || case when p ? 'solo_sin_foto' then jsonb_build_object('solo_sin_foto', r.solo_sin_foto) else '{}'::jsonb end;
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_config(jsonb) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_config(jsonb) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_config(jsonb) is 'c17: cambia la configuración de la Bandeja nueva: {solo}, {solo_tope}, {dimelo}, {solo_sin_foto}. Solo el dueño, con su sesión.';
$mx_l23$;

  v_paso := 'fn_bandeja_puerta(uuid,text,jsonb,text)';
  execute $mx_l23$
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
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_puerta(uuid, text, jsonb, text) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_puerta(uuid, text, jsonb, text) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_puerta(uuid, text, jsonb, text) is 'c17: llama a la puerta de c6 (o de c10) de una acción ya validada, con el motivo que se le dé (o ninguno). Lo que la puerta rechace, lo lanza. La usa fn_bandeja_hacer; por sí sola no deja rastro.';
$mx_l23$;

  v_paso := 'fn_bandeja_hacer(uuid,text,jsonb,jsonb)';
  execute $mx_l23$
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
                                                'pide_obra', v->'pide_obra', 'cambio', v->'cambio', 'fuera', v->'fuera'));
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
  elsif m.monto < 0 and not v_antes and p_accion in ('gasto', 'personal', 'contratista', 'cuadrilla') then
    pr := fn_bandeja_prestamista(m.desc_norm);
    if pr->>'por' = 'linea' then
      -- (sexta vuelta) lo que sale hacia una línea de crédito dada de alta es su pago
      v_propio := format('El banco dice que este dinero va a tu línea de crédito de %s: es un pago de la línea —lo que baja la deuda no es un '
                         'gasto, y sus intereses se dicen en su tarjeta—, no %s.', pr->>'prestamista',
                         case p_accion when 'gasto' then 'un gasto entero' when 'personal' then 'algo tuyo' else 'un pago por trabajo' end);
    elsif pr is not null then
      v_propio := format('El banco dice que este dinero va a %s, un prestamista%s: es la cuota de un préstamo —una parte baja la deuda y otra '
                         'son intereses—, no %s.%s', pr->>'prestamista',
                         case when (pr->>'conocido')::boolean then ' que ya tienes dado de alta' else '' end,
                         case p_accion when 'gasto' then 'un gasto entero' when 'personal' then 'algo tuyo' else 'un pago por trabajo' end,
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
  elsif v_propio is not null then
    begin
      perform fn_bandeja_puerta(m.id, p_accion, d, null);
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
      select format('Es el gasto de Operaciones del %s por %s. No es de los recibos de esa tienda que esperan su cargo con otro total (%s): '
                    'son otras compras (lo confirmó en la Bandeja)', fn_bandeja_dia(coalesce(r.fecha, fn_fecha_miami(r.creado))),
                    fn_bandeja_usd(abs(m.monto)),
                    (select string_agg(format('%s del %s', fn_bandeja_usd(r2.total), fn_bandeja_dia(coalesce(r2.fecha, fn_fecha_miami(r2.creado)))), ', '
                                       order by coalesce(r2.fecha, fn_fecha_miami(r2.creado)), r2.id)
                       from recibos r2 where (d->'otros_recibos') @> to_jsonb(r2.id)))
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
      v_txt := case
        when v_mio and v_exa is not null then v_propio || ' Si de verdad es tuyo, escribe por qué.'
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
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_hacer(uuid, text, jsonb, jsonb) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_hacer(uuid, text, jsonb, jsonb) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_hacer(uuid, text, jsonb, jsonb) is 'c17: «Así es»: valida una acción de la lista cerrada y la registra por la puerta de c6 (o de c10) que corresponde, SIEMPRE primero sin motivo: si la puerta frena (o esta capa: un depósito que el banco dice de un prestamista o del propio Edgar no entra como dinero de un cliente), devuelve lo que dijo (en llano) y la huella de ese freno, y un motivo solo lo levanta con ella. Devuelve {hecho: true, …} o {hecho: false, por_que, pide_motivo, freno, pide_obra, campos}; nada queda a medias. Deja el rastro en bandeja_hechos y, al cobrar, lo deja dicho en Proyectos. (C-F45) «Es mío, no de la empresa» en un depósito (personal con tipo «mio»): si c6 solo supone un pago a cuenta y nada por cobrar casa justo, entra en una llamada con su línea (la escrita, o la de la regla de ese remitente); si algo casa justo (fn_bandeja_deposito_exacto), frena siempre y lo dice (`exacto`), también para la devolución, el aporte y el otro ingreso. (Cierre de la revisión del 23-dic) El porqué de «es mío» pide al menos 3 letras o números (con menos, no registra y lo dice; el freno que hubiera sale igual, con su huella); si lo que casa justo es una factura que no está en el libro, el «Ojo» no manda a cobrarla (esa puerta la rechaza): dice que lo deje esperando y avise; y con fuente «solo» o «esperan» no entra lo que tiene un registro deshecho en Banco.';
$mx_l23$;

  v_paso := 'fn_bandeja_anotar(uuid,jsonb)';
  execute $mx_l23$
create or replace function public.fn_bandeja_anotar(p_movimiento uuid, p_opciones jsonb default '{}'::jsonb) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_quien uuid;
  op      jsonb := case when jsonb_typeof(p_opciones) = 'object' then p_opciones else '{}'::jsonb end;
  v_mas   boolean;
  m       movimientos_banco;
  q       contador_propuestas;
  k       cuentas;
  c       jsonb;
  d       jsonb;
  v_ia    boolean;
  v_acc   text;
  v_txt   text;
  v_cta   text;
  v_pid   text;
  v_obra  text;
  v_n     int;
  v_id    uuid;
  v_mem   jsonb;
  v_num   text;
  v_usd   text;
begin
  v_quien := fn_bandeja_quien();
  v_mas := coalesce(op->>'fuente', '') = 'mas';
  if p_movimiento is null then
    raise exception using errcode = '22023', message = 'Falta el movimiento.';
  end if;
  perform pg_advisory_xact_lock(820261121, hashtext('bandeja:' || p_movimiento::text));
  select * into m from movimientos_banco where id = p_movimiento;
  if not found or m.estado not in ('casado', 'en_transito') or m.asiento_id is null
     or (not v_mas and (m.estado <> 'casado' or m.casado_clase is distinct from 'clasificado')) then
    return jsonb_build_object('hecho', false, 'movimiento_id', p_movimiento, 'por_que', 'Ese movimiento no quedó registrado.');
  end if;
  select * into q from contador_propuestas p
   where p.movimiento_id = m.id and p.asiento_id = m.asiento_id and p.estado in ('aprobada', 'editada')
   order by p.aprobado_el desc nulls last limit 1;
  v_ia := found;
  if not v_ia and not v_mas then
    return jsonb_build_object('hecho', false, 'movimiento_id', m.id, 'por_que', 'Eso no lo registró la IA al aprobar su propuesta.');
  end if;
  select h.id into v_id from bandeja_hechos h where h.movimiento_id = m.id and h.asiento_id = m.asiento_id and h.deshecho_el is null limit 1;
  select a.numero into v_num from asientos a where a.id = m.asiento_id;
  v_usd := fn_bandeja_usd(abs(m.monto));
  -- lo que entró, leído del asiento: las líneas que no son la del banco
  select count(*), min(l.cuenta), min(l.proyecto_id) into v_n, v_cta, v_pid
    from asiento_lineas l where l.asiento_id = m.asiento_id and l.cuenta <> m.cuenta;
  if v_n <> 1 and not v_mas then
    return jsonb_build_object('hecho', false, 'movimiento_id', m.id, 'asiento', v_num,
                              'por_que', 'Quedó registrado repartido entre varias cuentas: para deshacerlo, pídeselo a quien te lleva la app.');
  end if;
  select * into k from cuentas k2 where k2.codigo = v_cta;
  v_obra := (select p.nombre from proyectos p where p.id = v_pid);
  if m.casado_clase = 'clasificado' and v_n = 1 and v_cta = '3200' and m.monto < 0 then
    v_acc := 'personal';
    d := jsonb_build_object('cuenta', v_cta);
    v_txt := format('Es tuyo, no de la empresa: %s que salen como retiro tuyo (no es un gasto del negocio).', v_usd);
  elsif m.casado_clase = 'clasificado' and v_n = 1 and m.monto < 0
        and (k.tipo in ('costo', 'gasto', 'otro_gasto') or (k.tipo = 'activo' and k.codigo like '15%')) then
    v_acc := 'gasto';
    d := jsonb_strip_nulls(jsonb_build_object('cuenta', v_cta, 'proyecto_id', v_pid));
    v_txt := case when k.tipo = 'activo'
                  then format('Es la compra de un equipo que se queda en la empresa («%s»): %s. No es un gasto del mes.', fn_bandeja_cuenta_llana(v_cta), v_usd)
                  else format('Es un gasto de «%s»%s: %s.', fn_bandeja_cuenta_llana(v_cta), coalesce(' de la obra ' || v_obra, ''), v_usd) end;
  else
    -- «a mano»: lo que quedó, dicho en llano por la clase de su casado y las cuentas de su asiento
    v_acc := 'mano';
    d := jsonb_strip_nulls(jsonb_build_object('clase', m.casado_clase, 'cuenta', case when v_n = 1 then v_cta end,
                                              'proyecto_id', case when v_n = 1 then v_pid end));
    v_txt := case
      when m.casado_clase = 'transferencia' and v_n = 1
        then format('Es dinero entre tus cuentas (con %s): %s. No es un gasto ni un ingreso.', coalesce(k.nombre, 'otra cuenta tuya'), v_usd)
      when m.casado_clase = 'clasificado' and v_n = 1
        then fn_bandeja_opcion_texto(jsonb_build_object('llamar', 'fn_banco_clasificar', 'args', jsonb_build_object('p_lineas',
               jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('cuenta', v_cta, 'proyecto_id', v_pid))))), m.monto, m.id)
      when m.casado_clase = 'clasificado'
        then format('Lo repartiste entre %s: %s.',
                    (select string_agg('«' || fn_bandeja_cuenta_llana(z.cuenta) || '»', ' y ' order by z.cuenta)
                       from (select distinct l.cuenta from asiento_lineas l where l.asiento_id = m.asiento_id and l.cuenta <> m.cuenta) z), v_usd)
      when m.casado_clase = 'cobro' then format('Es el cobro de un cliente: %s.', v_usd)
      else format('Lo casaste a mano con lo que ya estaba en el libro: %s.', v_usd) end;
  end if;
  if v_ia then
    d := d || jsonb_build_object('propuesta_ia', q.id);
  end if;
  c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
  if v_id is null then
    v_id := gen_random_uuid();
    perform set_config('mx_bandeja.escribe', 'bandeja_hechos', true);
    insert into bandeja_hechos (id, movimiento_id, accion, datos, texto, fuente, solo, memoria_clave, monto, asiento_id, corrio, por)
    values (v_id, m.id, v_acc, d, v_txt, case when v_mas then 'mas' else 'recomendacion' end, false, c->>'clave', m.monto, m.asiento_id,
            'pantalla', v_quien);
    perform set_config('mx_bandeja.escribe', '', true);
    if coalesce((op->>'recordar')::boolean, false) and v_acc in ('gasto', 'personal') then
      v_mem := fn_bandeja_recordar(m.id, v_acc, d - 'propuesta_ia' - 'proyecto_id', case when op ? 'solo' then (op->>'solo')::boolean end, 'tarjeta');
    end if;
    if c ? 'clave' then
      perform set_config('mx_bandeja.escribe', 'bandeja_memoria', true);
      update bandeja_memoria set veces = veces + 1, ultima_vez = now() where clave = c->>'clave' and activa and accion = v_acc;
      perform set_config('mx_bandeja.escribe', '', true);
    end if;
  end if;
  return jsonb_strip_nulls(jsonb_build_object('hecho', true, 'hecho_id', v_id, 'movimiento_id', m.id, 'estado', m.estado,
                                              'asiento_id', m.asiento_id, 'asiento', v_num, 'texto', v_txt, 'monto', m.monto,
                                              'recordado', v_mem));
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_anotar(uuid, jsonb) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_anotar(uuid, jsonb) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_anotar(uuid, jsonb) is 'c17: anota en el rastro de la Bandeja (bandeja_hechos) lo que quedó registrado por otro camino: lo que la IA de c8 registró al aprobar su propuesta desde la tarjeta nueva y, con {fuente: "mas"}, lo que Edgar registra por el camino de antes dentro de «Más opciones» («Según yo», «Otra cosa…»), para que salga en «Lo que contestaste estos días», se pueda deshacer y se recuerde como las demás respuestas. No toca el libro; dos veces no anota dos veces. Solo el dueño, con su sesión.';
$mx_l23$;

  v_paso := 'fn_bandeja_recomendar(uuid,jsonb)';
  execute $mx_l23$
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
  if m.monto < 0 and v_mot in ('ticket_en_bandeja', 'sin_ticket') then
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
          and fn_bandeja_memoria_vale(mem.accion || '|' || coalesce(mem.datos->>'cuenta', case when mem.accion = 'personal' then '3200' else '' end),
                                      mem.sugerida, m.desc_norm) then
      v_acc := mem.accion; v_dat := mem.datos - 'obra'; v_fte := 'memoria';
      v_por := 'Ya me lo dijiste antes: ' || mem.texto || '.';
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
  if m.monto < 0 and v_acc in ('gasto', 'contratista') and not (v_dat ? 'proyecto_id')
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
      v_cabe := fn_bandeja_obra_cabe(ob->>'proyecto_id', m.monto, case when v_acc = 'contratista' then '5200' else v_dat->>'cuenta' end,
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
  if m.monto < 0 and v_acc in ('gasto', 'contratista') and v_gran is null
     and exists (select 1 from jsonb_array_elements(ops) o where o->>'llamar' = 'fn_banco_pagar_proveedor') then
    select x.nombre, x.debe into v_pnom, v_pdebe from fn_bandeja_cuenta_prov(ops) x;
  end if;
  v := fn_bandeja_validar(m.id, v_acc, v_dat);
  if not coalesce((v->>'ok')::boolean, false) and not coalesce((v->>'pide_obra')::boolean, false) then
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
    'accion', v_acc, 'datos', case when (v->>'ok')::boolean then v->'datos' else v_dat end, 'texto', v->>'texto',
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
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_recomendar(uuid, jsonb) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_recomendar(uuid, jsonb) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_recomendar(uuid, jsonb) is 'c17: LA recomendación de un movimiento pendiente (una o ninguna): {accion de la lista cerrada, datos, texto llano, porque, fuente (banco, app, memoria, ia, nombre), pide_obra, pide_motivo, pide, propuesta_ia (la propuesta pendiente de c8 de la que sale: se aprueba por su camino)}, o {aviso}, o {aviso, elige} (c6 ofrece varias opciones igual de válidas: se pregunta cuál), o nulo. La primera opción de c6 solo se recomienda si es la única de su puerta que no pide un porqué; un depósito de un prestamista se propone como préstamo antes de mirar facturas, y lo que sale hacia uno se avisa (es su cuota) antes que lo recordado; dinero del propio Edgar, nunca como el cobro de un cliente; un cobro ya anotado que espera su depósito, antes que cualquier factura; un pagador recordado sin factura que cuadre, se pregunta; lo recordado de un comercio no vale si la descripción de ahora sugiere otra cosa; lo que Edgar deshizo de ese movimiento no se le propone otra vez; y la obra de ese día (la de las horas de la cuadrilla o la de la visita) solo en un cargo que puede llevarla (si no, obra_no dice por qué y la obra se pide); lo del cliente de un pagador que Edgar ya dijo, por el monto exacto, se recomienda aunque otra factura tenga ese monto (C-F33); y un pago en línea de QuickBooks, con lo que c6 encontró entre lo que QuickBooks marcó pagado (una, se recomienda; varias, se pregunta; ninguna, se dice), sin las tarifas ni el aviso de un procesador (C-F36); y lo recordado de una persona por Zelle como dinero de Edgar («mío») se propone con un toque, sin pedir el porqué, salvo que algo por cobrar case justo con el depósito: entonces se avisa y no se propone (C-F45). No escribe nada. (Cierre de la revisión del 23-dic) Lo recordado de un comercio dice «No entró solo porque ya lo deshiciste una vez» también si se deshizo en Banco; y el aviso de un depósito que casa justo con una factura que no está en el libro no manda a «El pago de una factura».';
$mx_l23$;

  v_paso := 'fn_bandeja_recibos(jsonb)';
  execute $mx_l23$
create or replace function public.fn_bandeja_recibos(p jsonb default '{}'::jsonb) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  r      record;
  m      movimientos_banco;
  v_esp  int := 0;
  v_k    int := 0;
  v_fin  timestamptz;
  v_ids  uuid[] := '{}';
begin
  perform fn_bandeja_quien();
  v_fin := clock_timestamp() + make_interval(secs => least(greatest(coalesce(fn_bandeja_num(p->>'ms'), 1500), 50), 20000) / 1000.0);
  for r in
    select distinct mb.id, x.libre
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
     order by mb.id loop
    exit when v_k > 0 and clock_timestamp() > v_fin;
    v_k := v_k + 1;
    select * into m from movimientos_banco where id = r.id;
    -- (c6 ya lo tiene mirado y a la vista: no se le pide otra vez… salvo que el recibo que esperaba ya no esté libre: entonces c6 lo
    -- mira de nuevo y quita la marca, o la deja si el suyo es un recibo de otro total o repartido)
    if m.propuesta->>'motivo' is distinct from 'llego_su_ticket' or not r.libre then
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
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_recibos(jsonb) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_recibos(jsonb) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_recibos(jsonb) is 'c17: el recibo que llega después de registrar su cargo en la Bandeja: le pide a c6 que lo mire, para que salga arriba con «Es su recibo» / «Es otra compra». No cambia nada sola (lo que Edgar contestó solo lo cambia él, de un toque): devuelve {esperan}.';
$mx_l23$;

  v_paso := 'fn_bandeja_solo(jsonb)';
  execute $mx_l23$
create or replace function public.fn_bandeja_solo(p jsonb default '{}'::jsonb) returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  v_quien uuid;
  cfg     bandeja_config;
  mem     bandeja_memoria;
  m       movimientos_banco;
  c       jsonb;
  r       jsonb;
  v_rec   jsonb;
  v_cob   jsonb;
  v_reg   jsonb := '[]'::jsonb;
  v_ia    jsonb := '[]'::jsonb;
  v_no    int := 0;
  v_k     int := 0;
  v_comp  boolean := true;
  v_ms    numeric;
  v_fin   timestamptz;
  -- (C-F31) la regla de un comercio, aplicada con el toque de Edgar a lo que ya esperaba
  v_esp   boolean := jsonb_typeof(p) = 'object' and coalesce(p->>'ya_esperaban', '') = 'true';
  v_clave text;
  v_tanda uuid;
  v_max   int;
  v_tf    date;
  v_tid   uuid;
  v_uf    date;
  v_uid   uuid;
  v_por   text;
  v_qued  jsonb := '[]'::jsonb;
  v_ia_ig jsonb := '[]'::jsonb;
  v_monto numeric := 0;
  sx      jsonb;
  -- (23-dic, C-F44) los gastos de Operaciones que se unieron a su cargo ya registrado en esta pasada
  ux      jsonb;
  v_eb    jsonb;
  v_uni   jsonb := '[]'::jsonb;
  v_otro  uuid;
  -- (23-dic, revisión) lo que esta pasada NO PUDO registrar o unir por un fallo que no es una regla: cada uno va aparte
  v_fall  jsonb := '[]'::jsonb;
begin
  v_quien := fn_bandeja_quien();
  if v_esp then
    -- (C-F31) LA REGLA QUE SE APLICA: una «que entre solo» que Edgar puso (activa, de un comercio, de algo personal o de un gasto
    -- que no va a una obra ni a un prestamista), con lo de «entra solo» encendido. Si no, nada se toca
    v_clave := nullif(btrim(coalesce(p->>'clave', '')), '');
    if v_clave is null or left(v_clave, 2) <> 'C:' then
      raise exception using errcode = '22023', message = 'Falta qué regla aplicar (la de un comercio).';
    end if;
    select * into mem from bandeja_memoria bm where bm.clave = v_clave and bm.activa;
    if not found then
      raise exception using errcode = '22023', message = 'Eso no está entre lo que la Bandeja recuerda.';
    end if;
    if not (mem.solo and mem.clase = 'comercio' and mem.accion in ('gasto', 'personal')) then
      raise exception using errcode = 'MX008',
        message = format('Lo de %s no está marcado «que lo siguiente entre solo»: lo que espera de ahí se contesta en su grupo, con «Así es».',
                         mem.nombre);
    end if;
    if mem.datos ? 'obra' or (mem.accion = 'gasto' and (select k.regla_obra from cuentas k where k.codigo = mem.datos->>'cuenta') = 'obligatoria') then
      raise exception using errcode = 'MX008',
        message = 'Lo que va a una obra no entra así: a qué obra fue cada compra no lo sabe una regla. Contéstalo en su grupo, con la obra.';
    end if;
    if fn_bandeja_prestamista(mem.nombre) is not null then
      raise exception using errcode = 'MX008',
        message = 'Lo que se le paga a un prestamista es la cuota de un préstamo (una parte baja la deuda y otra son intereses): no entra así, se contesta uno a uno.';
    end if;
    select * into cfg from bandeja_config where id = 1;
    if not coalesce(cfg.solo, false) then
      raise exception using errcode = 'MX008',
        message = 'Lo de «entra solo» está apagado (en «Lo que recuerdo»): enciéndelo para aplicar lo que me dijiste, o contesta cada grupo con «Así es».';
    end if;
    -- (la misma decisión aunque corte por reloj: una sola tanda; y desde el último que miró la llamada anterior)
    v_tanda := case when coalesce(p->>'tanda', '') ~ '^[0-9a-fA-F-]{36}$' then (p->>'tanda')::uuid else gen_random_uuid() end;
    v_max := case when coalesce(p->>'max', '') ~ '^[0-9]{1,5}$' and (p->>'max')::int > 0 then (p->>'max')::int end;
    if jsonb_typeof(p->'tras') = 'object' and coalesce(p->'tras'->>'f', '') ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
       and coalesce(p->'tras'->>'id', '') ~ '^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$' then
      v_tf := (p->'tras'->>'f')::date;
      v_tid := (p->'tras'->>'id')::uuid;
    end if;
    v_fin := clock_timestamp() + make_interval(secs => least(greatest(coalesce(fn_bandeja_num(p->>'ms'), 3000), 50), 6000) / 1000.0);
  else
    -- (el reloj: «segundos» es el nombre de antes; «ms» manda)
    v_ms := least(greatest(coalesce(fn_bandeja_num(p->>'ms'), fn_bandeja_num(p->>'segundos') * 1000, 3000), 100), 25000);
    v_fin := clock_timestamp() + make_interval(secs => v_ms / 1000.0);
    begin
      v_rec := fn_bandeja_recibos(jsonb_build_object('ms', round(v_ms / 2)));
    exception when others then
      v_rec := jsonb_build_object('esperan', 0, 'error', left(sqlerrm, 300));
    end;
    -- (C-P3 paquete B) lo que el libro ya cobró entero y la ficha no dice (un pago en línea): se deja dicho aquí, esté o no
    -- encendido lo de «entra solo». Si no se puede, nada queda a medias y lo dice (`cobradas.error`); sale solo si hizo algo
    begin
      v_cob := fn_bandeja_cobradas(jsonb_build_object('ms', round(v_ms / 4), 'corrio', coalesce(p->>'corrio', 'pantalla')));
      if v_cob->'marcadas' = '[]'::jsonb and v_cob->'hitos' = '[]'::jsonb then
        v_cob := null;
      end if;
    exception when others then
      v_cob := jsonb_build_object('error', left(sqlerrm, 300));
    end;
    select * into cfg from bandeja_config where id = 1;
    -- (23-dic, C-F44) ANTES QUE NADA, LOS GASTOS DE OPERACIONES SIN FOTO CUYO CARGO YA ESTABA REGISTRADO: los que la regla deja
    -- unir solos (fn_bandeja_en_banco: unir) se unen por la puerta del banco, que lo comprueba todo otra vez con el cargo y el
    -- gasto tomados. NO MUEVE EL LIBRO ni deja fila en bandeja_hechos: una fila en la tabla del enlace, y el gasto deja de
    -- esperar su foto para entrar otra vez. Con lo de «entra solo» y su casilla de los gastos sin foto encendidos. Va antes que
    -- la pasada de abajo: así el cargo pendiente que también cuadrara con ese gasto ya no lo encuentra. p.movimientos y
    -- p.recibos: solo esos cargos y esos gastos (las pruebas). Lo que la puerta no une (cambió entre la mirada y la puerta) se
    -- queda como estaba: la siguiente lectura lo dice en su aviso. Devuelve `unidos`: [{recibo, movimiento_id, fecha, monto,
    -- descripcion, texto}]
    if coalesce(cfg.solo, false) and coalesce(cfg.solo_sin_foto, false) then
      begin
        v_eb := fn_bandeja_en_banco(jsonb_strip_nulls(jsonb_build_object(
                  'movimientos', case when jsonb_typeof(p->'movimientos') = 'array' then p->'movimientos' end,
                  'recibos', case when jsonb_typeof(p->'recibos') = 'array' then p->'recibos' end)));
      exception when others then
        v_eb := null;   -- no se pudo mirar ahora: la siguiente pasada lo mira
      end;
      for ux in select t.value
                  from jsonb_array_elements(coalesce(v_eb->'unir', '[]'::jsonb)) t
                 order by t.value->>'fecha', t.value->>'movimiento', t.value->>'recibo'
      loop
        if v_k > 0 and clock_timestamp() > v_fin then
          v_comp := false;
          exit;
        end if;
        v_k := v_k + 1;
        begin
          r := fn_banco_casar_con((ux->>'movimiento')::uuid, jsonb_build_object('recibo', ux->'recibo', 'une', 'solo'), null);
          if not coalesce((r->'unido'->>'ya')::boolean, false) then
            v_uni := v_uni || jsonb_build_object('recibo', ux->'recibo', 'movimiento_id', ux->>'movimiento', 'fecha', ux->>'fecha',
                                                 'monto', (ux->>'monto')::numeric, 'descripcion', ux->>'descripcion', 'texto', ux->>'texto');
          end if;
          -- (23-dic, revisión) y los cargos PENDIENTES que nombraban ese gasto en su propuesta se miran otra vez (como en
          -- fn_bandeja_unir): su tarjeta decía «parece la que ya anotaste en Operaciones sin foto», y ese gasto ya quedó con otro
          -- cargo. Pocos (12), y lo que falle al mirar no deshace la unión
          for v_otro in
            select mm.id from movimientos_banco mm
             where mm.estado = 'pendiente' and mm.id <> (ux->>'movimiento')::uuid and mm.propuesta->>'motivo' = 'ticket_en_bandeja'
               and exists (select 1 from jsonb_array_elements(case when jsonb_typeof(mm.propuesta->'tickets_bandeja') = 'array'
                                                                   then mm.propuesta->'tickets_bandeja' else '[]'::jsonb end) t
                            where t->>'recibo' = ux->>'recibo')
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
        exception when others then
          -- (23-dic, revisión) CADA UNO VA APARTE. Lo que la puerta no une por una regla suya se queda como estaba (la siguiente
          -- lectura lo dice en su aviso). Cualquier otro fallo deshace SOLO lo de ese par, queda anotado (fallidas: cuál y por
          -- qué) y la pasada sigue con los demás: antes paraba la rutina entera. Una cancelación no se traga nunca
          if sqlstate like '57%' then
            raise;
          end if;
          if sqlstate !~ '^(MX[0-9A-Z]+|22023|22007|23514)$' then
            v_fall := v_fall || jsonb_build_object('recibo', ux->'recibo', 'movimiento_id', ux->>'movimiento', 'fecha', ux->>'fecha',
                                                   'monto', (ux->>'monto')::numeric, 'descripcion', ux->>'descripcion',
                                                   'error', sqlstate || ': ' || left(sqlerrm, 300));
          end if;
        end;
      end loop;
    end if;
    -- (20-dic, C-F43) LA PRIMERA PASADA: LOS CARGOS QUE CUADRAN EXACTO CON UN GASTO DE OPERACIONES SIN FOTO, y son el único caso
    -- (fn_bandeja_sin_foto: unico), entran con la cuenta, la obra y el CO de ESE gasto. No hace falta ninguna regla de comercio (por
    -- eso va antes de la salida de abajo), pero sí lo de «entra solo» y su casilla (solo_sin_foto). Lo que Edgar deshizo antes (aquí
    -- o en Banco) no entra solo otra vez: se le ofrece en su tarjeta. Cada uno pasa por fn_bandeja_hacer con la fuente «solo» y su
    -- recibo, que lo comprueba todo otra vez, y la puerta del banco otra más, con el cargo y el recibo tomados. Comparte el reloj
    -- de la llamada. p.movimientos: solo esos cargos (las pruebas, que corren sobre datos de verdad, miran solo los suyos)
    if coalesce(cfg.solo, false) and coalesce(cfg.solo_sin_foto, false) then
      for sx in select t.value
                  from jsonb_array_elements(fn_bandeja_sin_foto(null)) t
                 where coalesce((t.value->>'unico')::boolean, false)
                   and (jsonb_typeof(p->'movimientos') is distinct from 'array' or (p->'movimientos') ? (t.value->>'movimiento'))
                   and not exists (select 1 from bandeja_hechos h
                                    where h.movimiento_id = (t.value->>'movimiento')::uuid and h.deshecho_el is not null)
                   and not exists (select 1 from banco_casados bc
                                    where bc.movimiento_id = (t.value->>'movimiento')::uuid and bc.deshecho_el is not null)
                 order by t.value->>'fecha', t.value->>'movimiento'
      loop
        if v_k > 0 and clock_timestamp() > v_fin then
          v_comp := false;
          exit;
        end if;
        v_k := v_k + 1;
        -- (23-dic, revisión) CADA CARGO VA APARTE, en su propio bloque: si uno falla (un fallo que no es una regla de la puerta:
        -- esas las contesta fn_bandeja_hacer con hecho = false), lo suyo se deshace entero, queda anotado (fallidas: cuál y por
        -- qué) y la pasada sigue con los demás. Antes un solo cargo que fallara paraba la rutina entera, cada vez, y nada entraba.
        -- El cargo sigue esperando en su tarjeta. Una cancelación no se traga nunca
        begin
          r := fn_bandeja_hacer((sx->>'movimiento')::uuid, 'gasto', jsonb_build_object('recibo', sx->'estrictos'->0->'recibo'),
                                jsonb_build_object('fuente', 'solo', 'corrio', coalesce(p->>'corrio', 'pantalla')));
        exception when others then
          if sqlstate like '57%' then
            raise;
          end if;
          v_fall := v_fall || jsonb_build_object('movimiento_id', sx->>'movimiento', 'fecha', sx->>'fecha',
                                                 'monto', (sx->>'monto')::numeric, 'descripcion', sx->>'descripcion',
                                                 'error', sqlstate || ': ' || left(sqlerrm, 300));
          continue;
        end;
        if coalesce((r->>'hecho')::boolean, false) then
          v_reg := v_reg || jsonb_build_object('hecho_id', r->>'hecho_id', 'movimiento_id', sx->>'movimiento', 'fecha', sx->>'fecha',
                                               'monto', (sx->>'monto')::numeric, 'descripcion', sx->>'descripcion', 'texto', r->>'texto',
                                               'sin_foto', true);
          v_ia := v_ia || coalesce(r->'propuestas_ia', '[]'::jsonb);
        else
          v_no := v_no + 1;
        end if;
      end loop;
    end if;
    if not coalesce(cfg.solo, false) or not exists (select 1 from bandeja_memoria bm where bm.activa and bm.solo) then
      return jsonb_strip_nulls(jsonb_build_object('cobradas', v_cob, 'propuestas_ia', nullif(v_ia, '[]'::jsonb),
                                                  'unidos', nullif(v_uni, '[]'::jsonb), 'fallidas', nullif(v_fall, '[]'::jsonb)))
             || jsonb_build_object('encendido', coalesce(cfg.solo, false), 'registrados', v_reg, 'esperan', 0, 'no', v_no, 'completo', v_comp,
                                   'recibos', v_rec);
    end if;
  end if;
  for m in select mb.* from movimientos_banco mb
            where mb.estado = 'pendiente' and mb.monto < 0
              -- (lo que la pasada de siempre deja fuera antes de mirar nada; al aplicar una regla a lo que esperaba se mira abajo,
              -- cargo por cargo, para decir por qué se queda)
              and (v_esp or (abs(mb.monto) <= cfg.solo_tope
                             -- (cuarta vuelta: solo «sin ticket». «dudosa» no es hoy un motivo de c6; si lo fuera, no es para entrar solo)
                             and coalesce(mb.propuesta->>'motivo', '') = 'sin_ticket'
                             and mb.posible_duplicado_de is null
                             and not exists (select 1 from bandeja_hechos h where h.movimiento_id = mb.id and h.deshecho_el is not null)
                             -- (23-dic, revisión) NI LO QUE SE DESHIZO EN BANCO (como en la pasada de los gastos sin foto, arriba): el
                             -- cargo que entró solo y Edgar deshizo en Banco, no en la Bandeja, volvía a entrar solo en la siguiente
                             -- pasada, con lo mismo que él acababa de quitar. Ahora espera en su tarjeta, que dice por qué
                             and not exists (select 1 from banco_casados bc where bc.movimiento_id = mb.id and bc.deshecho_el is not null)))
              -- (C-F31: lo que una llamada anterior de la misma tanda ya miró no se mira otra vez)
              and (v_tf is null or (mb.fecha, mb.id) > (v_tf, v_tid))
            order by mb.fecha, mb.id loop
    c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
    continue when c->>'clase' <> 'comercio' or not (c ? 'clave');
    if v_esp then
      -- (C-F31) solo los de ESA clave, y lo que la pasada de siempre filtra antes de mirar, aquí dice por qué se queda
      continue when c->>'clave' is distinct from v_clave;
      v_por := case when m.posible_duplicado_de is not null then 'duplicado'
                    when exists (select 1 from bandeja_hechos h where h.movimiento_id = m.id and h.deshecho_el is not null)
                         or exists (select 1 from banco_casados bc where bc.movimiento_id = m.id and bc.deshecho_el is not null) then 'deshecho'
                    when coalesce(m.propuesta->>'motivo', 'sin_propuesta') = 'sin_propuesta' then 'sin_mirar'
                    when m.propuesta->>'motivo' <> 'sin_ticket' then 'otra'
                    when abs(m.monto) > cfg.solo_tope then 'tope' end;
    else
      select * into mem from bandeja_memoria bm where bm.clave = c->>'clave' and bm.activa and bm.solo and bm.accion in ('gasto', 'personal');
      continue when not found;
      -- (cuarta vuelta) «QUE LO SIGUIENTE ENTRE SOLO» es lo que el banco trajo DESPUÉS de poner la regla: lo que ya esperaba en la
      -- Bandeja se propone con lo recordado, no entra solo (antes entraba en la siguiente pasada, sin su «Así es»). Lo que ya
      -- esperaba entra solo con el toque de Edgar (C-F31: ya_esperaban)
      continue when mem.solo_desde is not null and m.importado_el <= mem.solo_desde;
      v_por := null;
    end if;
    -- (lo mismo en las dos: ni lo que sale hacia un prestamista —es la cuota de un préstamo—; ni lo que va a una obra —se
    -- propone—; ni lo que el banco describe distinto de cuando se puso la regla —el permiso de una ciudad cuya regla es de la luz—)
    v_por := coalesce(v_por,
               case when fn_bandeja_prestamista(m.desc_norm) is not null then 'prestamista'
                    when mem.datos ? 'obra'
                         or (mem.accion = 'gasto' and (select k.regla_obra from cuentas k where k.codigo = mem.datos->>'cuenta') = 'obligatoria')
                      then 'obra'
                    when not fn_bandeja_memoria_vale(mem.accion || '|' || coalesce(mem.datos->>'cuenta', case when mem.accion = 'personal' then '3200' else '' end),
                                                     mem.sugerida, m.desc_norm)
                      then 'describe' end);
    if v_por is not null then
      if v_esp then
        v_qued := v_qued || jsonb_build_object('movimiento_id', m.id, 'por', v_por, 'por_que', case v_por
                    when 'duplicado' then 'Se parece a otro movimiento: dime primero si es el mismo.'
                    when 'deshecho' then 'Ya estuvo en el libro y se deshizo: contéstalo en su tarjeta.'
                    when 'sin_mirar' then 'El banco todavía no lo ha mirado: toca «Casar otra vez» y vuelve a aplicarla.'
                    when 'otra' then 'Para este el banco tiene otra explicación (su recibo, un traspaso…): míralo en su tarjeta.'
                    when 'tope' then format('Pasa de %s, lo más que entra solo: contéstalo en su tarjeta.', fn_bandeja_usd(cfg.solo_tope))
                    when 'prestamista' then 'El banco dice que va a un prestamista: es la cuota de un préstamo, no un gasto entero.'
                    when 'obra' then 'Va a una obra, y a cuál fue no lo sabe una regla.'
                    else 'El banco lo describe distinto de cuando me lo dijiste: puede ser otra cosa. Míralo en su tarjeta.' end);
        v_uf := m.fecha;
        v_uid := m.id;
      end if;
      continue;
    end if;
    if v_k > 0 and (clock_timestamp() > v_fin or (v_max is not null and v_k >= v_max)) then
      v_comp := false;
      exit;
    end if;
    v_k := v_k + 1;
    -- (23-dic, revisión) CADA CARGO VA APARTE (como arriba): el que falla no escribe nada, queda anotado y la pasada sigue
    begin
      r := fn_bandeja_hacer(m.id, mem.accion, mem.datos - 'obra',
                            case when v_esp then jsonb_build_object('fuente', 'grupo', 'tanda', v_tanda, 'ya_esperaban', true,
                                                                    'corrio', coalesce(p->>'corrio', 'pantalla'))
                                 else jsonb_build_object('fuente', 'solo', 'corrio', coalesce(p->>'corrio', 'pantalla')) end);
    exception when others then
      if sqlstate like '57%' then
        raise;
      end if;
      v_fall := v_fall || jsonb_build_object('movimiento_id', m.id, 'fecha', m.fecha, 'monto', m.monto, 'descripcion', m.descripcion,
                                             'error', sqlstate || ': ' || left(sqlerrm, 300));
      if v_esp then
        v_uf := m.fecha;
        v_uid := m.id;
        v_qued := v_qued || jsonb_build_object('movimiento_id', m.id, 'por', 'fallo',
                                               'por_que', 'No se pudo registrar ahora: sigue en la Bandeja, contéstalo en su tarjeta.');
      end if;
      continue;
    end;
    if v_esp then
      v_uf := m.fecha;
      v_uid := m.id;
    end if;
    if coalesce((r->>'hecho')::boolean, false) then
      v_reg := v_reg || jsonb_build_object('hecho_id', r->>'hecho_id', 'movimiento_id', m.id, 'fecha', m.fecha, 'monto', m.monto,
                                           'descripcion', m.descripcion, 'texto', r->>'texto');
      v_ia := v_ia || coalesce(r->'propuestas_ia', '[]'::jsonb);
      v_ia_ig := v_ia_ig || coalesce(r->'propuestas_ia_iguales', '[]'::jsonb);
      v_monto := v_monto + m.monto;
    else
      v_no := v_no + 1;
      if v_esp then
        -- (la puerta del banco, hoy y sin motivo, lo frena: se queda, con lo que dijo en llano; su porqué se escribe en su tarjeta)
        v_qued := v_qued || jsonb_strip_nulls(jsonb_build_object('movimiento_id', m.id, 'por', 'puerta',
                    'por_que', coalesce(nullif(r->>'por_que', ''), 'No se registró: sigue en la Bandeja.'), 'pide_motivo', r->'pide_motivo'));
      end if;
    end if;
  end loop;
  if v_esp then
    return jsonb_strip_nulls(jsonb_build_object(
      'clave', v_clave, 'nombre', mem.nombre, 'tanda', v_tanda, 'encendido', true, 'registrados', v_reg, 'hechos', jsonb_array_length(v_reg),
      'monto', v_monto, 'quedan', v_qued, 'no', v_no, 'completo', v_comp,
      'sigue', case when not v_comp then jsonb_build_object('f', v_uf, 'id', v_uid) end,
      'propuestas_ia', nullif(v_ia, '[]'::jsonb), 'propuestas_ia_iguales', nullif(v_ia_ig, '[]'::jsonb),
      'fallidas', nullif(v_fall, '[]'::jsonb)));
  end if;
  return jsonb_strip_nulls(jsonb_build_object('encendido', true, 'registrados', v_reg, 'esperan', 0, 'no', v_no, 'completo', v_comp,
                                              'propuestas_ia', nullif(v_ia, '[]'::jsonb), 'recibos', v_rec, 'cobradas', v_cob,
                                              'unidos', nullif(v_uni, '[]'::jsonb), 'fallidas', nullif(v_fall, '[]'::jsonb)));
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_solo(jsonb) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_solo(jsonb) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_solo(jsonb) is 'c17: LA RUTINA QUE REGISTRA SOLA (una regla de Edgar, no la IA): primero mira si llegó el recibo de algún cargo que ya estaba registrado (no cambia ninguno: esperan arriba la respuesta de Edgar) y deja dicho en Proyectos lo que el libro ya cobró entero sin pasar por una tarjeta (fn_bandeja_cobradas: un pago en línea); después, los cargos de un comercio con regla «que entre solo» de algo personal o de un gasto que no lleva obra, descritos por el banco como cuando se puso la regla, hasta el tope, que c6 da por «sin ticket», sin sospecha de duplicado, nunca deshechos, y que la puerta de c6 hoy no frena. Nunca un depósito, un Zelle, un cheque, el cajero, la nómina, un traspaso ni un costo de obra. Corta por reloj (3 s de fábrica). (C-F31) Con {clave, ya_esperaban: true}, el toque de Edgar en una regla «que entre solo»: lo mismo, para TODOS los cargos pendientes de esa clave, también lo que ya esperaba cuando se puso la regla; cada uno como una decisión suya de grupo (una tanda, que se deshace entera); lo que no entra dice por qué (quedan); corta por reloj y dice «sigue» (desde dónde: tras). (Cierre de la revisión del 23-dic) Lo que se registró y se deshizo, en la Bandeja o en Banco, no vuelve a entrar solo: tampoco por la regla de un comercio (se pregunta, y su tarjeta dice por qué); y tras unir sola un gasto a su cargo ya registrado, los otros cargos pendientes que nombraban ese gasto se miran otra vez.';
$mx_l23$;

  v_paso := 'fn_bandeja_solo_programado()';
  execute $mx_l23$
create or replace function public.fn_bandeja_solo_programado() returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  cfg      bandeja_config;
  v_dueno  uuid;
  v_claims text;
  v_sub    text;
  v_res    jsonb;
  v_cerr   int := 0;
  v_err    text;
  v_ult    jsonb;
  i        text;
begin
  if not fn_desde_editor() then
    raise exception using errcode = '42501',
      message = 'La tarea que registra sola la dispara pg_cron (o el SQL Editor); la app llama a fn_bandeja_solo.';
  end if;
  select * into cfg from bandeja_config where id = 1;
  begin
    select p.id into v_dueno
      from perfiles p
     where p.rol = 'dueno' and coalesce(p.activo, true)
     order by (p.id is not distinct from cfg.solo_por) desc, p.creado, p.id
     limit 1;
    if v_dueno is null then
      raise exception using errcode = '42501', message = 'no hay un dueño activo en cuyo nombre registrar';
    end if;
    v_claims := current_setting('request.jwt.claims', true);
    v_sub    := current_setting('request.jwt.claim.sub', true);
    perform set_config('request.jwt.claims', jsonb_build_object('sub', v_dueno, 'role', 'authenticated', 'bandeja_solo', true)::text, true);
    perform set_config('request.jwt.claim.sub', v_dueno::text, true);
    if not es_dueno() then
      raise exception using errcode = '42501', message = 'el dueño en cuyo nombre se registra ya no es el dueño';
    end if;
    -- (9-dic, revisión) CON LO DE «ENTRA SOLO» APAGADO no se registra nada, pero lo que el libro ya cobró entero se deja dicho
    -- igual en Proyectos (fn_bandeja_cobradas: no registra nada en el libro): antes la tarea salía aquí sin hacer nada, y lo de
    -- un pago en línea esperaba a que Edgar abriera la Bandeja con su código
    if coalesce(cfg.solo, false) then
      v_res := fn_bandeja_solo(jsonb_build_object('ms', 20000, 'corrio', 'rutina'));
    else
      v_res := jsonb_build_object('cobradas', fn_bandeja_cobradas(jsonb_build_object('ms', 5000, 'corrio', 'rutina')));
    end if;
    if to_regprocedure('public.fn_contador_rechazar(uuid,uuid,text)') is not null then
      for i in select jsonb_array_elements_text(coalesce(v_res->'propuestas_ia', '[]'::jsonb)) loop
        begin
          execute 'select public.fn_contador_rechazar($1, $2, $3)'
            using i::uuid, v_dueno, 'Lo registró una regla de Edgar en la Bandeja (entró solo)';
          v_cerr := v_cerr + 1;
        exception when others then
          null;  -- sigue abierta: la pantalla la cierra al abrir la Bandeja
        end;
      end loop;
    end if;
    perform set_config('request.jwt.claims', coalesce(v_claims, ''), true);
    perform set_config('request.jwt.claim.sub', coalesce(v_sub, ''), true);
  exception when others then
    v_err := sqlstate || ': ' || sqlerrm;
    v_res := null;
    v_cerr := 0;
  end;
  -- (segunda revisión) encendido, el fallo de lo cobrado viene en cobradas.error: también va a solo_ultimo.error (control 80)
  if v_err is null and nullif(v_res->'cobradas'->>'error', '') is not null then
    v_err := 'lo cobrado: no se pudo dejar dicho en las obras lo que el libro ya cobró (' || (v_res->'cobradas'->>'error')
             || '). Lo demás de la corrida sí se hizo';
  end if;
  -- (el rastro de lo que la rutina dejó dicho en Proyectos lo escribe fn_bandeja_cobradas en solo_ultimo → cobradas: se conserva;
  -- segunda revisión: con la fila TOMADA, para no pisar el de otra pasada)
  select * into cfg from bandeja_config where id = 1 for update;
  if not coalesce(cfg.solo, false) then
    -- apagado: solo_ultimo no cuenta una corrida que no hubo; solo se anota (o se quita) el fallo de lo de las cobradas
    if v_err is not null or cfg.solo_ultimo ? 'error' then
      perform set_config('mx_bandeja.escribe', 'bandeja_config', true);
      update bandeja_config
         set solo_ultimo = case when v_err is not null
                                then coalesce(solo_ultimo, '{}'::jsonb) || jsonb_build_object('el', clock_timestamp(), 'error', left(v_err, 600))
                                else solo_ultimo - 'error' end
       where id = 1;
      perform set_config('mx_bandeja.escribe', '', true);
    end if;
    return jsonb_strip_nulls(jsonb_build_object(
             'encendido', false,
             'cobradas', nullif(coalesce(jsonb_array_length(v_res->'cobradas'->'marcadas'), 0)
                                + coalesce(jsonb_array_length(v_res->'cobradas'->'hitos'), 0), 0),
             'error', left(v_err, 600)));
  end if;
  v_ult := jsonb_strip_nulls(jsonb_build_object(
    'el', clock_timestamp(), 'registrados', coalesce(jsonb_array_length(v_res->'registrados'), 0),
    'monto', (select coalesce(sum((x->>'monto')::numeric), 0) from jsonb_array_elements(coalesce(v_res->'registrados', '[]'::jsonb)) x),
    'esperan', coalesce((v_res->>'esperan')::int, 0), 'no', coalesce((v_res->>'no')::int, 0),
    -- (23-dic, C-F44) los gastos de Operaciones que unió a su cargo ya registrado (no mueven el libro)
    'unidos', nullif(coalesce(jsonb_array_length(case when jsonb_typeof(v_res->'unidos') = 'array' then v_res->'unidos' end), 0), 0),
    'recibos', nullif(coalesce((v_res->'recibos'->>'esperan')::int, 0), 0),
    'completo', coalesce((v_res->>'completo')::boolean, v_err is null), 'ia_cerradas', v_cerr, 'error', left(v_err, 600),
    -- (23-dic, revisión) LO QUE ESTA CORRIDA NO PUDO REGISTRAR (cada cargo va aparte: los demás entraron): cuál y por qué, los
    -- 20 primeros. Se reescribe en cada corrida (no se acumula). Lo dicen el control 80 y la Bandeja mientras sigan esperando
    'fallidas', (select jsonb_agg(t.e order by t.n)
                   from jsonb_array_elements(case when jsonb_typeof(v_res->'fallidas') = 'array' then v_res->'fallidas' else '[]'::jsonb end)
                          with ordinality as t(e, n)
                  where t.n <= 20),
    'cobradas', case when jsonb_typeof(cfg.solo_ultimo->'cobradas') = 'array' then cfg.solo_ultimo->'cobradas' end,
    -- (18-dic, C-F38, revisión) y el rastro de las facturas desmarcadas (fn_bandeja_factura_desmarcar): TAMBIÉN se conserva. Esta
    -- reescritura se quedaba solo con «cobradas», y con «entra solo» encendido la primera corrida de la rutina borraba quién
    -- desmarcó qué, cuándo, por qué y cómo estaba
    'desmarcadas', case when jsonb_typeof(cfg.solo_ultimo->'desmarcadas') = 'array' then cfg.solo_ultimo->'desmarcadas' end));
  perform set_config('mx_bandeja.escribe', 'bandeja_config', true);
  update bandeja_config set solo_ultimo = v_ult where id = 1;
  perform set_config('mx_bandeja.escribe', '', true);
  return (v_ult - 'cobradas' - 'desmarcadas' - 'fallidas') || jsonb_strip_nulls(jsonb_build_object(
           'fallidas', jsonb_array_length(case when jsonb_typeof(v_ult->'fallidas') = 'array' then v_ult->'fallidas' end),
           'encendido', true,
           'cobradas', nullif(coalesce(jsonb_array_length(v_res->'cobradas'->'marcadas'), 0)
                              + coalesce(jsonb_array_length(v_res->'cobradas'->'hitos'), 0), 0)));
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_solo_programado() from public, anon, authenticated, service_role;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_solo_programado() is 'c17: la tarea de madrugada y de la tarde (pg_cron, o el SQL Editor; sin API): corre fn_bandeja_solo (20 s) en nombre del dueño que lo encendió, cierra por la puerta de c8 las propuestas de la IA que deja abiertas y deja en bandeja_config.solo_ultimo lo que pasó. Con «entra solo» apagado no registra nada: solo deja dicho en Proyectos lo que el libro ya cobró entero (fn_bandeja_cobradas). Nunca falla hacia fuera.';
$mx_l23$;

  v_paso := 'fn_bandeja_frase_mia(text)';
  execute $mx_l23$
create or replace function public.fn_bandeja_frase_mia(p_frase text) returns text
language sql
immutable
set search_path = public, pg_temp
as $f$
  with o as (select regexp_replace(coalesce(p_frase, ''), '([a-záéíóúüñ,;:][[:space:]]+)M[ií]a(?![[:alpha:]áéíóúüñ])', '\1zznombre', 'g') as f),
       n as (select ' ' || btrim(regexp_replace(regexp_replace(regexp_replace(translate(lower(f), 'áéíóúüñÁÉÍÓÚÜÑ', 'aeiouunaeiouun'),
                                                                              '[?¿]+', ' ? ', 'g'), '[,;:.!¡]+', ' , ', 'g'), '[^a-z0-9?,]+', ' ', 'g')) || ' ' as t
               from o),
       s as (select regexp_replace(regexp_replace(t, ' o sea(?= )', '', 'g'),
                                   ' no (es |son |era |eran |fue |fueron )?(de la|del) (e[mn]presa|negocio|compan[iy]a)(?= )', ' #', 'g') as u
               from n),
       -- (24-dic) lo que huele a su vida, quitado lo que es del negocio (el equipo que se renta, la casa club)
       h as (select regexp_replace(regexp_replace(t,
                      ' (rentas?|alquiler|arriendo|rent|rental)( (de|del|of|for|the|a|el|la|los|las|un|una|unos|unas))* (equipos?|equipment|maquinas?|maquinaria|generador(es)?|generators?|lifts?|scissor|boom|escaleras?|ladders?|andamios?|scaffold(ing)?|herramientas?|tools?|excavadoras?|excavator|zanjadoras?|trencher|bobcat|skid|gruas?|crane|bucket|montacargas|forklift|canasta|plataforma|van|dumpster|contenedor|bano)(?= )',
                      ' ', 'g'),
                      ' ((equipment|tool|lift|generator|scissor lift) (rent|rentals?)|mi casa (club|modelo))(?= )', ' ', 'g') as z from n),
       q as (select z ~ ' (rentas?|alquiler|arriendo|rent|rental|mine|my (own )?(money|cash)|my own|belongs to me|mis? (plata|platita|lana|feria|ahorros?|bolsillo|sueldo)|pe(so|rs|ro|ros)?nn?al(es)?|person(la|l)|perosnal|persoanl) '
                    or z ~ ' not (from |for |of )?(the |a |my )?(company|business) '
                    or z ~ ' (que ver con|aparte de|aparte del) ((la|el|mi) )?(empresa|negocio|compania) '
                    or z ~ ' no (es |son |era |eran |fue |fueron )?de (mi|nuestr[oa]) (e[mn]presa|negocio|compan[iy]a) '
                    or (z ~ (' (inquilin[oa]s?|tenants?|mi (casa|casita|carro|carrito|troca|camioneta|coche|moto|mama|mami|papa|papi|hermano|hermana|esposa|esposo|mujer|marido|hijo|hija'
                             || '|suegro|suegra|cunado|cunada|primo|prima|tio|tia|abuelo|abuela|novia|novio|compadre|comadre|familia)'
                             || '|my (house|home|car|truck|mom|mother|dad|father|brother|sister|wife|husband|son|daughter|family|cousin|uncle|aunt)) ')
                        and z !~ (' (facturas?|invoices?|obras?|trabajos?|trabajito|jobs?|panel(es)?|rough|trim|cable|cableado|instal[a-z]*|breakers?|lamparas?|ventilador(es)?|abanicos?'
                                  || '|proyectos?|clientes?|clients?|customers?|permisos?|permit|service call|upgrade|medidor|repar[a-z]*|change order) ')) as vida
               from h),
       k as (select regexp_replace(regexp_replace(u,
                      ' (de|con|para|a|al|sra|senora|srita|srta|senorita|dona|llama|llamo|nombre|mando|envio|pago|deposito|transfirio|dio|paso|dijo|puso|trajo|manda|envia|paga|deposita|zelle|fue|soy) m+i+a(?= )',
                      ' \1 zznombre', 'g'),
                      '^ m+i+a (?!(,|\?|#|es|son|no|y|o|la|el|los|las|esa|esta|ese|este|eso|esto|toda|todo|tambien|pero|que) |$)', ' zznombre ') as w
               from s),
       -- lo dicho de frente se marca con «@»: «personal» (no la plantilla), «mío» tras «es», al empezar o tras su dinero, y «mía» tras su renta o su casa
       a as (select w, regexp_replace(regexp_replace(w,
                      ' (es|son|,|#|ingresos?|dinero|asunto|tema|uso|algo|cosa|titulo|caracter|indole|tipo|regalo|m+i+o+s?|muy|todo|totalmente|si|pues|claro) (per[sz]+o?n+a?l+|pre[sz]onal)(?= (?!(de|del|en|a|al) ))',
                      ' \1 @', 'g'),
                      '^ (per[sz]+o?n+a?l+|pre[sz]onal)(?= (?!(de|del|en|a|al) ))', ' @') as x from k),
       b as (select w, regexp_replace(regexp_replace(regexp_replace(regexp_replace(x,
                      ' (es|son|,|#|@|sino|todo|todos|dinero|dinerito|ingresos?|trailer|home|local|terreno|departamento|apartamento|cuarto|si|pues|claro) m+i+o+s?(?= )',
                      ' \1 @', 'g'),
                      '^ m+i+o+s?(?= )', ' @'),
                      ' (rentas?|casas?|casita|propiedad|propiedades|lana|plata|feria|traila)( es| son)? m+i+a+s?(?= )', ' \1\2 @', 'g'),
                      ' (inquilin[oa]s?) m+i+(o+|a+)s?(?= )', ' \1', 'g') as x from a)
  select case
           when w !~ ' (m+i+(o+|a+)s?|per[sz]+o?n+a?l+(es|mente)?|pre[sz]onal(es)?|mi dinero|#) ' then case when q.vida then 'duda' end
           when x ~ ('^( (,|#|@|es|son|si|pues|claro|ok|okay|hola|gracias|favor|bueno|mira|oye|eh|ah|asi|exacto|correcto|tambien|(ja)+|sino'
                     || '|es[eao]s?|est[eao]s?|el|la|lo|los|las|un|una|unos|unas|de|del|a|al|en|por|mi|mis|me|todo|toda|todos|todas|muy|totalmente'
                     || '|dinero|dinerito|ingresos?|rentas?|casas?|casita|propiedad|propiedades|trailer|traila|mobile|home|park|local|terreno|departamento|apartamento|cuarto'
                     || '|inquilin[oa]s?|lana|plata|feria|ganancias?|asunto|tema|cosa|algo|uso|titulo|caracter|indole|tipo|regalo|mes|atras|zelle'
                     || '|enero|febrero|marzo|abril|mayo|junio|julio|agosto|septiembre|setiembre|octubre|noviembre|diciembre'
                     || '|mando|mandaron|manda|mandan|envio|envia|dio|da|llego|entro|cayo))* $')
            and (x ~ ' @ ' or x ~ '(^| es| son| ,| #) mi dinero ' or x ~ ' #( ,)* $')
           then 'si' else 'duda' end
    from b cross join q
$f$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_frase_mia(text) from public, anon, authenticated, service_role;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_frase_mia(text) is 'c17: (C-F45) ¿la frase de Edgar dice que el dinero es suyo? «si» (lo dice de frente y solo con palabras de una lista corta), «duda» (habla de lo suyo sin decirlo claro: una duda, una pregunta, una negación, otra persona, cualquier palabra de fuera de la lista; o huele a su vida sin decir «mío»: la renta, su casa, su carro, su familia, «mine») o nulo. No lee nada.';
$mx_l23$;

  v_paso := 'fn_bandeja_dimelo_guardar(uuid,uuid,text,boolean,jsonb,jsonb,jsonb,text,text,text,jsonb,text)';
  execute $mx_l23$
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
  c_dev    constant text := '(devol|devuel|reembols|regres|refund|cancel)';
  -- (23-dic, revisión) la frase misma dice que ese dinero lo presta, lo aporta, lo pone o lo mete (sin acentos, en minúsculas)
  c_pre    constant text := '(prest|aport|capital|\mmet(i|o|imos|er|iendo|ido)\M|\mpus(e|imos)\M|\mpon(go|er|emos|iendo)\M)';
  c_suyo   constant text := '(tuy[oa]s?|personal(es|mente)?|propi[oa]s?|e[mn]presa|negocio|compan[iy]a)';
  c_lista  constant text[] := array['gasto', 'personal', 'cobro', 'anticipo', 'prestamo', 'aporte', 'traspaso', 'cuadrilla', 'contratista',
                                    'otro_ingreso', 'banco'];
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
    v_exp := nullif(left(btrim(regexp_replace(regexp_replace(fn_bandeja_sin_datos(coalesce(r->>'explicacion', '')),
                                                             '(https?://|www\.)\S+', '[enlace]', 'gi'), '\s+', ' ', 'g')), 300), '');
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
    if v_acc is null or not (v_acc = any (c_lista)) or (v_acc = 'otro_ingreso' and v_mia is not null)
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
    if v_choque is not null then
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
      v_falta := coalesce(nullif(left(btrim(regexp_replace(regexp_replace(fn_bandeja_sin_datos(coalesce(r->>'falta', '')),
                                                                          '(https?://|www\.)\S+', '[enlace]', 'gi'), '\s+', ' ', 'g')), 200), ''),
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
    -- (lo que el banco pide para esa opción y no es el motivo: el capital y el interés de una cuota; se mandan al aprobar)
    -- (6b) y los intereses del pago de una línea de crédito (acción «prestamo»): sin ellos esa propuesta no se podía aprobar
    'pide', case when v_est = 'pendiente' and v_acc in ('banco', 'prestamo')
                 then (select nullif(jsonb_agg(e), '[]'::jsonb)
                         from jsonb_array_elements_text(case when jsonb_typeof(v->'datos'->'pide') = 'array' then v->'datos'->'pide'
                                                             else '[]'::jsonb end) e
                        where e not in ('p_motivo', 'p_notas', 'p_partidas.motivo')) end,
    'pide_motivo', case when v_est = 'pendiente' and v_acc in ('aporte', 'otro_ingreso') then false end,
    'recordar', v_rec, 'centavos', coalesce(v_cent, 0), 'tope', fn_contador_tope()));
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_dimelo_guardar(uuid, uuid, text, boolean, jsonb, jsonb, jsonb, text, text, text, jsonb, text)
  from public, anon, authenticated, service_role;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_dimelo_guardar(uuid, uuid, text, boolean, jsonb, jsonb, jsonb, text, text, text, jsonb, text) is 'c17: guarda lo que la IA contestó a un «Dímelo»: anota su gasto (acción contador_dimelo), caduca la propuesta anterior de ese movimiento y valida la respuesta contra la lista cerrada y la base; lo que vale queda «pendiente» (lo aprueba el dueño con fn_bandeja_aprobar), lo demás «sin_propuesta» con su porqué. (C-F45) En un depósito de banco: si la IA no dejó nada listo y la frase dice claro que el dinero es de Edgar, queda lista como suya desde la base; si la IA iba a dejarlo como ingreso del negocio o aporte y la frase dice que es suyo, no queda lista y se pregunta; y toda fila sin propuesta lleva sus respuestas para tocar (datos.respuestas). (Revisión del 23-dic) La frase solo vuelve «mío» una respuesta «personal» donde «mío» vale (un depósito de banco): el abono de una tarjeta sigue siendo la devolución, lo diga la frase o lo mande la IA; y el porqué de la IA no acompaña a un «mío» que puso la base. No registra nada en el libro. Solo desde la función de borde. (Cierre de la revisión del 23-dic) Si la frase solo duda de que sea suyo, la pregunta no le atribuye haberlo escrito («No me quedó claro si es tuyo o de la empresa: elige tú cuál es.»), y también se pregunta si la IA entendió un aporte (salvo que la frase misma diga que lo presta, lo aporta, lo pone o lo mete: ahí queda listo, como antes).';
$mx_l23$;

  v_paso := 'fn_bandeja_aprobar(uuid,jsonb)';
  execute $mx_l23$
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
                            and q.accion in ('gasto', 'anticipo', 'contratista')
                       then jsonb_build_object('proyecto_id', btrim(op->>'proyecto_id')) else '{}'::jsonb end
              -- (6b) y a la propuesta del pago de una línea de crédito, sus intereses (`campos.p_interes`)
              || case when (q.accion = 'banco' or (q.accion = 'prestamo' and coalesce(q.datos->>'linea', '') = 'true'))
                           and jsonb_typeof(op->'campos') = 'object'
                      then jsonb_build_object('campos', op->'campos') else '{}'::jsonb end;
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
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_aprobar(uuid, jsonb) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_aprobar(uuid, jsonb) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_aprobar(uuid, jsonb) is 'c17: el «Así es» de una propuesta del «Dímelo» (solo el dueño, por la API): la registra fn_bandeja_hacer con la acción ya validada que se guardó, sin motivo (la frase no levanta frenos; solo es la línea de lo que la pide). Si la puerta frena, devuelve lo que dijo y su huella (con la frase ya escrita solo en un freno flojo; con algo por cobrar que casa justo, C-F45, la caja sale vacía). La IA nunca llega aquí.';
$mx_l23$;

  v_paso := 'fn_bandeja_uniones(text[])';
  execute $mx_l23$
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
                      when 'no' then format('Dijiste que el gasto%s del %s y el cargo del %s son dos compras.',
                                            coalesce(' de ' || x.proveedor, ''), fn_bandeja_dia(x.fecha), fn_bandeja_dia(mb.fecha))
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
    from puente_en_banco u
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
              and (u.sello is distinct from fn_puentes_en_banco_sello(u)
                   or not (mb.estado = 'casado' and mb.asiento_id is not distinct from u.asiento_id)
                   or (r.estado is distinct from 'anulado'
                       and not coalesce((fn_puentes_en_banco_igual(u.recibo_id, u.asiento_id)->>'igual')::boolean, false)))));
end $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_uniones(text[]) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_uniones(text[]) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_uniones(text[]) is 'c17: (C-F44) los renglones de las uniones de un gasto de Operaciones con su cargo ya registrado (por la rutina: solo; con el toque del dueño: toque) y de los pares de los que dijo «son dos compras» (no), de los últimos 14 días y mientras valgan (o más viejas, si tienen en rojo el cuadre 26), para fn_bandeja_leer. Solo lee.';
$mx_l23$;

  v_paso := 'fn_bandeja_leer(jsonb)';
  execute $mx_l23$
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
                                                                    and jsonb_typeof(q.datos->'pide') = 'array' then q.datos->'pide' end,
                                                  'pide_obra', case when q.estado = 'pendiente' and q.falta is not null then true end))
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
                                               'av', case when rec ? 'aviso' then true end);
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
                   where y->>'u' like 'G:%' and (not (y->>'ev')::boolean or (y->>'acc' is distinct from 'banco' and y->>'av' is null))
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
                         'otro', case when exists (select 1 from jsonb_array_elements(case when jsonb_typeof(mb.propuesta->'tickets') = 'array'
                                                                                           then mb.propuesta->'tickets' else '[]'::jsonb end) t
                                                    where t ? 'otro_total')
                                      then 'Hay un recibo de ese comercio con otro total: ¿se leyó sin el impuesto? Corrige su total en la app y '
                                           'aquí saldrá para cambiarlo.' end,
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
                                                              or (bm.accion = 'gasto' and (select k.regla_obra from cuentas k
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
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_leer(jsonb) from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_leer(jsonb) to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_leer(jsonb) is 'c17: lo que la Bandeja nueva lee: la tarjeta de cada movimiento pendiente (contraparte, recomendación y propuesta del «Dímelo»), los grupos de cargos con la recomendación de sus tarjetas (si coinciden) y los depósitos de un mismo pagador (uno a uno), lo registrado cuyo recibo llegó después y espera su respuesta, lo que entró solo y lo contestado (14 días, con sus tandas), lo recordado, las tarifas confirmadas y lo del control que el dueño tiene que saber. Las recomendaciones van por reloj (ms: 2.5 s de fábrica) y por unidades (un grupo, entero): lo que no dio tiempo se devuelve en «faltan» y se pide otra vez con {ids}. Solo lee. (Cierre de la revisión del 23-dic) Su `config` trae también `solo_sin_foto` (la casilla de los gastos de Operaciones sin foto).';
$mx_l23$;

  v_paso := 'fn_bandeja_solo_de_mas()';
  execute $mx_l23$
create or replace function public.fn_bandeja_solo_de_mas()
returns table (hecho_id uuid, fecha date, monto numeric, descripcion text)
language sql stable
set search_path = public, pg_temp
as $$
  select v.id, v.fecha, v.monto, v.descripcion
    from (select h.*, mb.estado as mov_estado, mb.asiento_id as mov_asiento, mb.descripcion, mb.fecha, mb.desc_norm, mb.memo, mb.tipo_banco,
                 mb.cheque
            from bandeja_hechos h
            left join movimientos_banco mb on mb.id = h.movimiento_id
           where h.deshecho_el is null) v
   where v.solo
     and (select current_user not in ('authenticated', 'anon', 'service_role') or coalesce(es_dueno(), false))
     and not ((v.mov_estado is null or v.mov_estado = 'pendiente' or v.mov_asiento is distinct from v.asiento_id)
              and exists (select 1 from asientos z where z.reversa_a = v.asiento_id and z.camino = 'reverso'))
     -- (20-dic, C-F43) salvo el cargo que entró con SU gasto de Operaciones sin foto: lleva obra (la de ese gasto) y no
     -- es de una regla de comercio. Vale solo si su asiento, vivo, enlaza ESE recibo por ESE monto
     and not (v.accion = 'gasto' and v.monto < 0 and v.datos ? 'recibo'
              and exists (select 1
                            from asientos a
                            cross join lateral jsonb_array_elements(case when jsonb_typeof(a.procedencia->'recibos_sin_foto') = 'array'
                                                                         then a.procedencia->'recibos_sin_foto' else '[]'::jsonb end) e
                           where a.id = v.asiento_id and e->'recibo' = v.datos->'recibo' and (e->>'monto')::numeric = abs(v.monto)
                             and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso'))
              -- (24-dic) … y si es lo que hoy puede entrar solo: una compra, y el banco nombra al proveedor que el gasto decía al
              -- registrarlo (queda escrito con él; el gasto se puede corregir después)
              and fn_bandeja_nombra(coalesce(v.datos->>'proveedor', (select rs.proveedor from recibos rs where rs.id::text = v.datos->>'recibo')), v.desc_norm)
              and fn_bandeja_no_compra(v.desc_norm, v.memo, v.monto, v.tipo_banco, v.cheque) is null)
     and (v.monto >= 0 or v.accion not in ('gasto', 'personal') or coalesce(v.memoria_clave, '') not like 'C:%'
          or abs(v.monto) > 5000 or v.datos ? 'proyecto_id'
          -- (14-dic, C-F30) ni lo repartido entre obras, ni el material a la bodega
          or v.datos ? 'partes' or coalesce(v.datos->>'cuenta', '') like '13%'
          or (v.accion = 'gasto'
              and (select k.regla_obra from cuentas k where k.codigo = v.datos->>'cuenta') = 'obligatoria')
          -- (cuarta vuelta) ni lo que el banco dice que va a un prestamista: la cuota de un préstamo
          or fn_bandeja_prestamista(v.desc_norm) is not null)
$$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_solo_de_mas() from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_solo_de_mas() to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_solo_de_mas() is 'c17: lo que entró solo fuera de lo permitido y sigue en el libro, fila a fila (el cuadre 20 de fn_bandeja_control): lo cuenta el control y lo enseña fn_bandeja_leer en «Registrado solo» por viejo que sea. Lo que se deshizo en Banco no cuenta (es del aviso 60). No escribe nada.';
$mx_l23$;

  v_paso := 'fn_bandeja_control()';
  execute $mx_l23$
create or replace function public.fn_bandeja_control()
returns table (orden int, control text, nivel text, ok boolean, filas bigint, esperadas bigint, detalle text)
language sql stable
set search_path = public, pg_temp
as $$
  with ve as (select current_user not in ('authenticated', 'anon', 'service_role') or coalesce(es_dueno(), false) as si),
       cfg as (select * from bandeja_config where id = 1),
       vivo as (select h.*, mb.estado as mov_estado, mb.asiento_id as mov_asiento, mb.descripcion, mb.fecha, mb.desc_norm
                  from bandeja_hechos h left join movimientos_banco mb on mb.id = h.movimiento_id
                 where h.deshecho_el is null)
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
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_control() from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_control() to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_control() is 'c17: el control de la Bandeja nueva: la configuración, que nada entró solo fuera de lo permitido (nunca algo de obra), que cada propuesta aprobada tiene su registro, los permisos, que la puerta de la IA de antes trae el freno del prestamista (45, C-F3) y las reglas «que entre solo» (cuadres), y lo registrado que se des-casó por fuera, los recibos que llegaron después y esperan, los préstamos sin dar de alta, la tarea y lo de la IA que quedó abierto en lo ya registrado (avisos).';
$mx_l23$;

-- ---------------------------------------------------------------------
-- 3 · LA MARCA de la Bandeja, lo último que se pone: la base solo dice que
--     tiene esta parte cuando todo lo de arriba entró.
-- ---------------------------------------------------------------------
  v_paso := 'fn_bandeja_version()';
  execute $mx_l23$
create or replace function public.fn_bandeja_version() returns bigint
language sql immutable
set search_path = public, pg_temp
as $$ select 2026122301::bigint $$;
$mx_l23$;
  execute $mx_l23$
revoke execute on function public.fn_bandeja_version() from public, anon, service_role;
$mx_l23$;
  execute $mx_l23$
grant  execute on function public.fn_bandeja_version() to authenticated;
$mx_l23$;
  execute $mx_l23$
comment on function public.fn_bandeja_version() is 'c17: la marca de la versión pegada de c17-bandeja.sql.';
$mx_l23$;

-- ---------------------------------------------------------------------
-- 4 · LO QUE SE COMPRUEBA EN LA BASE. Si algo no sale como se espera, se
--     para con un error y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
  v_paso := 'la comprobación del final'; v_quien := 'la app abierta en algún aparato';
declare
  v_filas text[] := '{}';
  v_ya    boolean := current_setting('mx_l23b.ya', true) = 'si';
  v_x     text;
  v_y     text;
  v_ok    boolean;
  v_det   text;
  v_n     int;
  v_t     int;
  v_per   text;
  -- los comentarios que esta parte pone: la función y la huella del texto de su comentario
  c_com   constant text[][] := array[
    array['fn_bandeja_precondiciones()', '8ec309ab7df50478b561c80239ea2d64'],
    array['fn_bandeja_version()', 'de6b9e1947354b6761af63fc77f8f51c'],
    array['fn_bandeja_falta_llano(text,text)', '53775591102bc301f314278a37fc68c5'],
    array['fn_bandeja_espera_llano(text,text,date,numeric,boolean)', '038eca2dc1147d15b83c0bdd29984ad3'],
    array['fn_bandeja_freno_llano(text,text)', '5ab01dedc895f1cd824383094eaced2f'],
    array['fn_bandeja_cat()', '23cd41db4c525f47bc1bc9a042585e27'],
    array['fn_bandeja_categorias()', '3c406aa0fd18077353512a14cf3e74b6'],
    array['fn_bandeja_deposito_exacto(uuid,jsonb)', 'e9cc49955e49ac2feaaaeebba3eee676'],
    array['fn_bandeja_nombra_palabras(text,boolean)', 'c7aef1411ca775531d9677104d8c4000'],
    array['fn_bandeja_nombra_cuadra(text[],text[],boolean)', '94cac71daa84e5d6576fccd7561dc52c'],
    array['fn_bandeja_nombra(text,text)', 'eadd6f0d9e0a81e23e5cd76bc90e7a0b'],
    array['fn_bandeja_no_compra(text,text,numeric,text,text)', '765c98aeb9868125e3cd0e3c9747166b'],
    array['fn_bandeja_dia_compra(date,date,text,text)', 'a8ef89700cfd3f9e6a2511b96640c10d'],
    array['fn_bandeja_misma_tienda(text,text)', 'b7d01ca88b7b0e8f4c29b63178f85aa0'],
    array['fn_bandeja_co(text)', '0b9c60ec9fe7f5706d0c25dd530e2453'],
    array['fn_bandeja_lo_deshizo(uuid)', '92fb3ebc7fca13536b305a39995209ad'],
    array['fn_bandeja_sin_foto_lote(uuid)', '289d6d27448c340e6c1e451761362358'],
    array['fn_bandeja_sin_foto_de(uuid[],jsonb)', 'd277e31e706882dae81247a26bab6db0'],
    array['fn_bandeja_sin_foto(uuid)', '852289a3bd7ae264ef8b38063e79fee1'],
    array['fn_bandeja_gasto_claro(jsonb)', '2e33991d4e32d6594ac32406d9d14dcf'],
    array['fn_bandeja_sin_foto_validar(numeric,jsonb,jsonb)', 'b42649bb930a360521308f0b4eecd1c4'],
    array['fn_bandeja_sin_foto_rec(uuid,jsonb)', 'a0a52a2a0b977d20e7aa1109ef613933'],
    array['fn_bandeja_en_banco(jsonb)', '411fa2c45eb7be9ceeebf65d6a8bbe84'],
    array['fn_bandeja_unir(uuid,bigint,jsonb)', 'ee79f214b322450db8b40a2adb7ed3a6'],
    array['fn_bandeja_validar(uuid,text,jsonb)', '14ac4daba02377a8d47de1baaddbb35a'],
    array['fn_bandeja_recordar(uuid,text,jsonb,boolean,text)', '03b3e45731b7dee496e423ee5faea4d9'],
    array['fn_bandeja_config(jsonb)', 'dc52decfbdec7b2ffafea9502097915a'],
    array['fn_bandeja_puerta(uuid,text,jsonb,text)', 'ae8fd6bce878474ecfa07d66cf7325b5'],
    array['fn_bandeja_hacer(uuid,text,jsonb,jsonb)', 'cf6ce5b9c7858d9c37151841f4d2fd3e'],
    array['fn_bandeja_anotar(uuid,jsonb)', 'ed2f14103db1e17e989a84b90d4b50be'],
    array['fn_bandeja_recomendar(uuid,jsonb)', 'e8c2722b251aa393c83ee229972084c6'],
    array['fn_bandeja_recibos(jsonb)', '50c4a774ce0c73114640bd442d3e1f38'],
    array['fn_bandeja_solo(jsonb)', '0585938f95c8837f580d80e3fe12284e'],
    array['fn_bandeja_solo_programado()', 'aab11bf811ccf465e83d758b41a538de'],
    array['fn_bandeja_frase_mia(text)', '9bc2b2a2f281308f45f6c6c822bbefc0'],
    array['fn_bandeja_dimelo_guardar(uuid,uuid,text,boolean,jsonb,jsonb,jsonb,text,text,text,jsonb,text)', '0942dc53bed9daa5776dfd634e4d4f55'],
    array['fn_bandeja_aprobar(uuid,jsonb)', '01f1229d0db124f1ccc78f58f9fb2e13'],
    array['fn_bandeja_uniones(text[])', '6ab126e35c35ee971db717b528127680'],
    array['fn_bandeja_leer(jsonb)', '33277b57858330d26c527a45b6cc23fd'],
    array['fn_bandeja_solo_de_mas()', '93b20f07319a8f103f18cd09965035ec'],
    array['fn_bandeja_control()', 'd448476cab041c7c1aa48d6cf45724a7']];
  v_cfg   record;
  v_sf    jsonb;
  v_eb    jsonb;
  v_ns    int;
  v_nt    int;
  v_enc   boolean;
begin
  if public.fn_puente_version() is distinct from 2026122301 or public.fn_banco_version() is distinct from 2026122301
     or public.fn_bandeja_version() is distinct from 2026122301 then
    raise exception using errcode = 'MX000',
      message = c_no || format('las marcas no quedaron como deja esta parte. Avisa (para quien lo revise: quedaron en %s, %s y %s).',
                               public.fn_puente_version(), public.fn_banco_version(), public.fn_bandeja_version());
  end if;
  v_filas := v_filas || case when v_ya then 'ok: ya tenía la segunda parte (la Bandeja de hoy): no se cambió nada'
                             else 'ok: SEGUNDA PARTE PUESTA: la Bandeja ya es la de hoy. Con la primera, el arreglo está entero: los puentes, el banco y la Bandeja son los de hoy' end;
  -- las funciones son las de la capa de hoy, letra por letra, y con sus permisos
  select coalesce(string_agg(split_part(e.par, '=', 1), ', ' order by e.n), ''), count(*), (select count(*) from unnest(string_to_array(current_setting('mx_l23b.hoy'), ';')))
    into v_x, v_n, v_t
    from unnest(string_to_array(current_setting('mx_l23b.hoy'), ';')) with ordinality as e(par, n)
    left join pg_proc p on p.oid = to_regprocedure('public.' || split_part(e.par, '=', 1))
   where p.oid is null or md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) <> split_part(e.par, '=', 2)
      or (p.prosecdef::int)::text || (has_function_privilege('anon', p.oid, 'execute')::int)::text
         || (has_function_privilege('authenticated', p.oid, 'execute')::int)::text
         || (has_function_privilege('service_role', p.oid, 'execute')::int)::text <> split_part(e.par, '=', 3);
  if v_n > 0 then
    raise exception using errcode = 'MX000',
      message = c_no || format('después de pegarla, alguna función no es la de la capa de hoy o no tiene sus permisos. Pega el archivo entero, sin cortarlo, y ejecútalo de una vez; si vuelve a salir, avisa (para quien lo revise: %s).', v_x);
  end if;
  -- (y sus comentarios: lo único que un texto con un trozo de menos podía dejar distinto sin que nada de lo de arriba lo viera)
  select string_agg(e.f, ', ' order by e.n) into v_x
    from (select c_com[i][1] as f, c_com[i][2] as h, i as n from generate_subscripts(c_com, 1) i) e
   where md5(regexp_replace(btrim(coalesce(obj_description(to_regprocedure('public.' || e.f), 'pg_proc'), '')), '\s+', ' ', 'g')) is distinct from e.h;
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = c_no || format('después de pegarla, el comentario de alguna función no es el de la capa de hoy: al texto le falta un trozo. Pega el archivo entero, sin cortarlo, y ejecútalo de una vez; si vuelve a salir, avisa (para quien lo revise: %s).', v_x);
  end if;
  if current_setting('mx_l23b.secdef') is distinct from (select count(*)::text from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef)
     or exists (select 1 from pg_proc p
                 where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%'
                   and (p.prosecdef or has_function_privilege('anon', p.oid, 'execute'))) then
    raise exception using errcode = 'MX000',
      message = c_no || 'después de pegarla hay más funciones con permisos de dueño de la base que antes, o alguna de la Bandeja para quien no tiene sesión, y este arreglo no trae ninguna. Avisa.';
  end if;
  if to_regprocedure('public.fn_bandeja_sin_foto_rec(uuid)') is not null then
    raise exception using errcode = 'MX000', message = c_no || 'quedó una función de una versión intermedia de la Bandeja. Avisa.';
  end if;
  -- (lo que la capa mira al pegarse entera: lo que tiene debajo, y que todo lo suyo lleva su nombre)
  v_x := public.fn_bandeja_precondiciones();
  if v_x is not null then
    raise exception using errcode = 'MX000', message = c_no || format('la Bandeja de hoy no da por bueno lo que tiene debajo. Avisa (lo que dice: %s).', left(v_x, 600));
  end if;
  v_filas := v_filas || format('ok: las %s funciones de la Bandeja de esta parte son las de la capa de hoy, con sus permisos: ninguna con permisos de dueño de la base, y ninguna para quien no tiene sesión', v_t);
  -- el interruptor de la regla (nace encendido)
  if not exists (select 1 from information_schema.columns k
                  where k.table_schema = 'public' and k.table_name = 'bandeja_config' and k.column_name = 'solo_sin_foto'
                    and k.data_type = 'boolean' and k.is_nullable = 'NO' and k.column_default = 'true') then
    raise exception using errcode = 'MX000', message = c_no || 'el interruptor nuevo de la Bandeja no quedó como lo deja su capa. Avisa.';
  end if;
  select g.solo, g.solo_sin_foto into v_cfg from public.bandeja_config g where g.id = 1;
  if not found then
    raise exception using errcode = 'MX000', message = c_no || 'la Bandeja no tiene su fila de configuración. Avisa (para quien lo revise: se pega la c17-bandeja.sql de hoy, entera).';
  end if;
  v_enc := coalesce(v_cfg.solo, false) and coalesce(v_cfg.solo_sin_foto, false);
  v_filas := v_filas || format('ok: el interruptor nuevo (que el caso sin dudas de un gasto sin foto entre solo, y que el gasto cuyo cargo ya estaba registrado se reconozca solo) está %s, y lo de «entra solo» de la Bandeja, %s',
                               case when v_cfg.solo_sin_foto then 'encendido, como nace' else 'apagado' end, case when v_cfg.solo then 'encendido' else 'APAGADO: hasta que lo enciendas nada entra ni se reconoce solo, todo espera tu toque' end);
  -- las huellas del banco y del libro siguen selladas (esta parte no las toca); las protecciones, en verde
  if exists (select 1 from public.fn_banco_huellas() h full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5)
     or exists (select 1
                  from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
                  full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
                         on a.tipo = h.tipo and a.objeto = h.objeto
                 where a.md5 is distinct from h.md5) then
    raise exception using errcode = 'MX000', message = c_no || 'las huellas del banco o del libro no siguen selladas. Avisa.';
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
  if v_per is distinct from current_setting('mx_l23b.permisos') then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de esta parte los permisos del libro no quedan como estaban. Avisa (para quien lo revise, el control «permisos»: antes, «%s»; ahora, «%s»).',
                               left(current_setting('mx_l23b.permisos'), 600), left(v_per, 600));
  end if;
  v_filas := v_filas || ('ok: las huellas del banco y del libro siguen selladas (esta parte no las toca); sus protecciones, en verde'
                         || case when v_per = '' then ''
                                 else format('. OJO: el control «permisos» del libro ya estaba en rojo ANTES de pegar, y sigue igual (no lo hizo esta parte). Avisa (para quien lo revise: %s)', left(v_per, 400)) end);
  -- la tabla del enlace y el índice del libro siguen como los dejó la primera parte (esta no los toca)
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
      message = c_no || 'la tabla nueva de la primera parte (donde queda escrito qué gasto va unido a qué cargo) o el índice del libro cambiaron mientras se pegaba. Avisa.';
  end if;
  -- los controles de los puentes y los cuadres de la Bandeja, como antes; y los dos cuadres nuevos, en verde
  select coalesce(string_agg(k.control, ',' order by k.control), '') into v_x from public.fn_puentes_verificar() k where k.ok is distinct from true;
  if v_x is distinct from current_setting('mx_l23b.puentes') then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de esta parte los controles de los puentes no quedan como estaban. Avisa (para quien lo revise: antes, sin verde: «%s»; ahora: «%s»).',
                               current_setting('mx_l23b.puentes'), v_x);
  end if;
  select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') into v_y
    from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok and k.orden not in (25, 26);
  select count(*) filter (where k.ok), string_agg(left(k.detalle, 200), ' · ') filter (where not k.ok) into v_n, v_det
    from public.fn_bandeja_control() k where k.orden in (25, 26);
  if v_y is distinct from (select coalesce(string_agg(o, ',' order by o::int), '')
                             from unnest(string_to_array(nullif(current_setting('mx_l23b.cuadres'), ''), ',')) o where o not in ('25', '26'))
     or v_n is distinct from 2 then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de esta parte los cuadres de la Bandeja no quedan como estaban, o alguno de los dos nuevos no está en verde. Avisa (para quien lo revise: antes, en rojo: «%s»; ahora: «%s»; los nuevos: %s).',
                               current_setting('mx_l23b.cuadres'), v_y, coalesce(v_det, 'en verde ' || coalesce(v_n, 0) || ' de 2'));
  end if;
  v_filas := v_filas || format('ok: los controles de los puentes y los cuadres de la Bandeja, como antes (%s); y los dos cuadres nuevos, en verde: ningún gasto de Operaciones está dos veces en el libro, y los gastos unidos a un cargo siguen diciendo lo mismo que su registro',
                               case when v_x = '' and v_y = '' then 'todos en verde'
                                    else concat_ws('; ', case when v_x <> '' then 'de los puentes ya no estaba en verde: ' || v_x end,
                                                   case when v_y <> '' then 'de la Bandeja ya estaba en rojo el cuadre ' || v_y end) end);
  -- nada de lo guardado cambió
  execute current_setting('mx_l23b.foto_sql') into v_x;
  if v_x is distinct from current_setting('mx_l23b.foto')
     or current_setting('mx_l23b.enlaces') is distinct from (select count(*)::text from public.puente_en_banco) then
    raise exception using errcode = 'MX000', message = c_no || 'algo de lo guardado cambió mientras se pegaba (un movimiento, un asiento, un recibo o un registro). Pégalo otra vez.';
  end if;
  v_filas := v_filas || text 'ok: esta parte no registró ni unió nada: los movimientos del banco, los asientos, los recibos, lo que esperan los puentes y lo registrado y lo recordado en la Bandeja están como estaban';
  -- el depósito que es tuyo: la opción a la vista y la frase
  if not exists (select 1 from public.fn_bandeja_cat() c
                  where c.grupo = 'mio' and c.grupo_nombre = 'Es mío' and c.lado = 'ingreso' and c.accion = 'personal' and c.extra->>'tipo' = 'mio')
     or public.fn_bandeja_frase_mia('es mio no de la empresa') is distinct from 'si'
     or public.fn_bandeja_frase_mia('es de un cliente mio') is not distinct from 'si' then
    raise exception using errcode = 'MX000', message = c_no || 'la opción «Es mío, no de la empresa» de un depósito no quedó como la deja su capa. Avisa.';
  end if;
  v_filas := v_filas || text 'ok: en la tarjeta de un depósito ya está la opción «Es mío, no de la empresa», y la Bandeja entiende esa frase cuando se la escribes (y no la confunde con «es de un cliente mío»)';
  -- HOY, contado por la Bandeja nueva (lo mismo que enseñan las dos consultas previas), sin registrar ni unir nada
  v_sf := public.fn_bandeja_sin_foto(null);
  select count(*) filter (where coalesce((t.e->>'unico')::boolean, false) and v_enc
                            and not exists (select 1 from public.bandeja_hechos h where h.movimiento_id = (t.e->>'movimiento')::uuid and h.deshecho_el is not null)
                            and not exists (select 1 from public.banco_casados bc where bc.movimiento_id = (t.e->>'movimiento')::uuid and bc.deshecho_el is not null)),
         count(*)
    into v_ns, v_nt
    from jsonb_array_elements(v_sf) t(e);
  v_filas := v_filas || case
    when v_nt = 0 then 'ok: HOY ningún cargo pendiente del banco cuadra con un gasto de Operaciones sin foto: de eso todavía no hay nada que entre'
    else format('ok: HOY %s del banco %s con un gasto de Operaciones sin foto, y %s ya el caso sin dudas (entra solo en la próxima pasada de la Bandeja, sea cual sea su monto: el tope de «entra solo» no cuenta para estos). Los demás esperan en su tarjeta, que dice por qué; alguno puede entrar solo más adelante, cuando deje de estorbarlo otro gasto por su mismo monto (la consulta previa los dice uno a uno). Esta parte no registró ninguno',
                case v_nt when 1 then '1 cargo pendiente' else v_nt || ' cargos pendientes' end, case v_nt when 1 then 'cuadra' else 'cuadran' end,
                case v_ns when 0 then 'ninguno es' when 1 then '1 es' else v_ns || ' son' end) end;
  v_eb := public.fn_bandeja_en_banco('{}'::jsonb);
  v_filas := v_filas || case
    when jsonb_array_length(v_eb->'unir') = 0 and jsonb_array_length(v_eb->'avisos') = 0
    then 'ok: HOY ningún gasto de Operaciones sin foto tiene su cargo ya registrado para unirlo ni para avisarlo (el que cuadra además con un cargo pendiente se pregunta en la tarjeta de ese cargo)'
    else format('ok: HOY, de los gastos de Operaciones sin foto cuyo cargo ya estaba registrado, %s (en la próxima pasada de la Bandeja, sin tocar el libro) y %s con su aviso, que dice por qué. Esta parte no unió ninguno',
                case jsonb_array_length(v_eb->'unir') when 0 then 'ninguno se reconoce solo' when 1 then '1 se reconoce solo'
                     else jsonb_array_length(v_eb->'unir') || ' se reconocen solos' end,
                case jsonb_array_length(v_eb->'avisos') when 0 then 'ninguno sale' when 1 then '1 sale' else jsonb_array_length(v_eb->'avisos') || ' salen' end) end;
  v_filas := v_filas || text 'ok: FALTA, en esta misma sentada: en la app de hoy (que ya tiene que estar publicada), tocar «Casar otra vez», arriba en la Bandeja; y después, pegar el archivo privado de los dos depósitos';
  perform set_config('mx_l23b.filas', array_to_string(v_filas, chr(10)), true);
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
end $mx_l23b$; (select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado from (select 1) x left join lateral unnest(string_to_array(nullif(current_setting('mx_l23b.filas', true), ''), chr(10))) with ordinality as t(fila, n) on true order by t.n);
