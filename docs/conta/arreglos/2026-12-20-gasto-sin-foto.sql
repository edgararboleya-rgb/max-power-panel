-- =====================================================================
-- Arreglo del 20-dic-2026 (C-F43): EL CARGO DEL BANCO QUE CUADRA CON UN
-- GASTO QUE ANOTASTE EN OPERACIONES SIN FOTO ENTRA CON ESE GASTO. Para la
-- base que ya tiene pegado lo del 18-dic (los puentes de la marca
-- 2026120901, el banco de la 2026121801 y la Bandeja de la 2026121803) y
-- el otro arreglo del 20-dic, 2026-12-20-control-rapido.sql (ese va ANTES:
-- pide la marca del banco de antes, y después de este ya no entraría). Se
-- pega ENTERO en el SQL Editor y se ejecuta (Run) de una vez. Pegarlo dos
-- veces no cambia nada: la segunda vez dice «ya tenía».
-- (Revisado el 23-dic-2026, antes de pegarse en producción: el nombre del
-- comercio se compara mejor, y dos casos más se preguntan en vez de entrar
-- solos. Lo dice el punto 2.)
--
-- POR QUÉ. Cuando anotas en Operaciones una compra sin su ticket (con su
-- total, su obra y su CO), la app la dejaba esperando la foto; y el cargo
-- del banco por ese mismo monto se quedaba esperándola a ella («ya subiste
-- el recibo… le falta un dato»). Ni el gasto ni el cargo entraban al libro
-- hasta subir una foto, y la obra que ya habías dicho había que decirla
-- otra vez. Dijiste (20-dic): «sí, cambia la regla».
--
-- QUÉ HACE: lo mismo que dejan c3-puentes.sql, c6-banco.sql y
-- c17-bandeja.sql de hoy (las tres con la marca 2026122001), en ese orden
-- y sin volver a pegarlas enteras.
--   1. Cuando un cargo pendiente del banco o de la tarjeta cuadra EXACTO
--      con un gasto de Operaciones sin foto (el mismo monto al centavo; la
--      misma tarjeta o cuenta, si el gasto lo dice; la fecha del gasto
--      pocos días antes de la del banco; el gasto sin anular y sin usar), su
--      tarjeta de la Bandeja lo propone como ESE gasto: con su cuenta, su
--      obra y su CO, y dice de dónde sale (el día, la obra, el CO y la nota
--      que escribiste). Con «Así es» entra al libro con el cargo del banco,
--      y queda ENLAZADO a ese gasto.
--   2. ENTRA SOLO únicamente el caso sin dudas: un solo gasto para ese
--      cargo y un solo cargo para ese gasto, confirmado por la tarjeta o
--      porque el banco nombra al comercio (su NOMBRE: no vale que coincida
--      la ciudad, ni una palabra que llevan muchos comercios), con la regla
--      de su categoría confirmada, y con lo de «entra solo» encendido. Todo
--      lo demás se pregunta y la tarjeta dice por qué: dos gastos por el
--      mismo monto, un gasto que cuadra con dos cargos, otro cargo por ese
--      monto que ya registraste a mano sin unirlo a su gasto, un cargo que
--      se parecía a otro y dijiste que no era el mismo, la regla de la
--      categoría sin confirmar, un Zelle, un registro que ya deshiciste…
--   3. LA FOTO QUE LLEGA DESPUÉS SOLO SE ADJUNTA: el gasto ya está en el
--      libro por el cargo del banco y no entra otra vez. Si después cambias
--      el total, la obra, el CO o la categoría de ese gasto, la app lo dice
--      (un aviso en los controles de la Bandeja) y no toca el libro por
--      detrás: se deshace el registro del cargo y se registra otra vez.
--   4. DESHACER el registro (en la Bandeja, como cualquier otro) reversa
--      su asiento y el gasto vuelve a esperar: su foto, o tu «Así es». Lo
--      que deshiciste no entra solo otra vez.
--   5. Un control nuevo de la Bandeja vigila que ningún gasto de
--      Operaciones esté dos veces en el libro.
--   No toca ningún movimiento, asiento, recibo ni registro: ESTE ARCHIVO NO
--   REGISTRA NADA. Lo que entra solo entra después, al abrir la Bandeja (o
--   con la tarea de la base, que corre sola dos veces al día), y lo demás con tu
--   «Así es».
--   Cambia: en los puentes (c3), el plan del recibo, la guarda de borrado y
--   una función nueva que lee el enlace (y un índice para encontrarlo); en
--   el banco (c6), la puerta que clasifica un cargo y la que deshace; en la
--   Bandeja (c17), la regla, la tarjeta y la que compara el nombre del
--   comercio (tres funciones nuevas), validar,
--   la puerta, registrar, recomendar, la rutina de lo que entra solo, el
--   control y la configuración (un interruptor nuevo de esta regla,
--   solo_sin_foto, que nace ENCENDIDO: todavía no tiene casilla en la
--   pantalla, se apaga pidiéndolo). Y las tres marcas. Ninguna función
--   nueva con permisos de dueño de la base.
--
-- ANTES DE PEGARLO se puede mirar, sin tocar nada, qué cargos entrarían
-- solos: docs/conta/consultas/2026-12-20-gasto-sin-foto-previa.sql (una
-- consulta que solo lee, para la base de ANTES de este arreglo).
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera: esas tres
-- marcas (o ya las tres en 2026122001, si se pega otra vez), cada función
-- que cambia tal como la dejó su último pegado, el control del banco ya el
-- de 2026-12-20-control-rapido.sql, las huellas del banco y del libro como
-- se sellaron, y sus protecciones en verde. Si no, se para
-- con un error («NO se aplicó, no se tocó nada») y dice qué pegar antes. AL
-- FINAL lo comprueba en la base y enseña filas que empiezan por «ok:». Las
-- últimas son EL ENSAYO de lo que pasará después, sin registrar nada: una
-- fila «ok: HOY…» con la cuenta, y debajo una fila por cargo —«entra solo»
-- (los que registrará sola la próxima pasada de la Bandeja, cada uno con
-- su gasto, su obra y su cuenta) y «espera tu Así es» (los que cuadran
-- pero se preguntan, con su porqué)—, y filas «aviso:» si hay algo que
-- mirar antes (un cargo ya registrado a mano que cuadra con un gasto que
-- sigue esperando; lo de «entra solo» apagado; la regla de una categoría
-- sin confirmar). Si algo no sale como se
-- espera, se para con un error y no queda nada hecho.
--
-- SI DICE «la base estaba ocupada» o «la base tardó más de lo que el
-- editor espera» (o sale 55P03, «lock timeout», o 57014, «statement
-- timeout»): el índice nuevo y el interruptor nuevo piden un momento el libro
-- y la configuración de la Bandeja; si la app los estaba usando, el pegado
-- espera como mucho medio segundo y se para, sin tocar nada. Se vuelve a
-- pegar en un minuto, mejor con la app cerrada.
--
-- EL ENSAYO ES DE ESE MOMENTO: lo que dice que entra solo entra en la
-- próxima pasada de la Bandeja (al abrirla, o con la tarea de la base, que
-- corre sola hacia las 6 de la mañana y las 4 de la tarde de Miami: lo que
-- pase antes). Si entre tanto llega otro gasto u otro cargo por el mismo
-- monto, o la puerta del banco frena alguno, ese se queda en su tarjeta.
-- Y EN LAS PASADAS SIGUIENTES PUEDE ENTRAR SOLO ALGUNO MÁS de los que aquí
-- dicen «espera tu Así es», sin que nadie toque nada: el que espera porque
-- «hay además otro recibo por ese monto esperando un dato» entra solo
-- cuando ese otro recibo queda unido a su propio cargo; y el de «ese gasto
-- cuadra con dos cargos», si el otro cargo queda registrado con otro
-- recibo. Cada uno que entre así sale en «Registrado solo», con su
-- «Deshacer», como los demás. Los otros «espera» no entran solos mientras
-- no cambie el dato que lo dice.
--
-- DESPUÉS (y mejor ANTES, o en la misma sentada): publicar la app de hoy
-- (js/conta.js). Con la pantalla de hoy y la base de antes no cambia nada
-- (lo nuevo de la pantalla solo se enciende con lo que manda esta base).
-- Con esta base y la pantalla de ANTES lo principal funciona —lo que entra
-- solo entra, sale en «Registrado solo» y se deshace; «Así es» registra
-- el cargo con su gasto y lo enlaza—, pero esa pantalla: enseña en esas
-- tarjetas el selector de obra, «Repartir entre obras» y «Recordarlo», y
-- la base no los obedece (entra con la obra y el CO del gasto, y lo dice);
-- sus botones de «¿Cuál es?» contestan «Esa opción ya no está…» (ese cargo
-- sigue esperando hasta publicar); y su aviso dice «de comercios que ya me
-- dijiste».
-- =====================================================================
set local lock_timeout = '500ms';

-- ---------------------------------------------------------------------
-- 1 · LO QUE SE ESPERA ANTES (solo lee).
-- ---------------------------------------------------------------------
do $$
declare
  v_c3   bigint;
  v_c6   bigint;
  v_c17  bigint;
  v_ya   boolean;
  v_h    text;
  v_x    text;
  v_f    text := '';
  v_mal  text := '';
  v_hoy  text := '';
  v_nue  int := 0;
  v_vie  int := 0;
  v_hue  text;
  v_ok   boolean;
  v_det  text;
  -- función (con sus argumentos), su huella con lo del 18-dic («-»: es nueva, no estaba), la de hoy y su capa
  c_esperado constant text[][] := array[
    array['fn_puente_recibo_en_banco(bigint)', '-', 'b84bb9942d87646f809d411f5a77eaa3', 'c3-puentes.sql'],
    array['fn_puente_recibo_plan(bigint)', 'bcec7934ab34e69a8f3f181647aa046c', 'c7a5d0b0cb721609feae84875c4dbdf5', 'c3-puentes.sql'],
    array['fn_puente_no_se_borra(text,text,text)', '1e9a730abd7b4f6345a0a5a4e6648247', 'f1a33eadae355b972305418451c25c2f', 'c3-puentes.sql'],
    array['fn_puente_version()', '28d1751a27e7f8fbf21e9e5fc0b605f0', '63988f0a2226aa80da0823e797d79a87', 'c3-puentes.sql'],
    array['fn_banco_clasificar(uuid,jsonb,text)', '5a1337a02f951bc558e1d76ea3be4fdb', 'fdf4ef0dbabe780a0cb51ef83620d1d1', 'c6-banco.sql'],
    array['fn_banco_descasar_interno(uuid,text)', '5a946698bdc83c2eb69efeb7a46384ef', '1e1eb0668075b4629fb84970bdab8889', 'c6-banco.sql'],
    array['fn_banco_version()', 'a82ddc60dccb623bcd80ef3eb7be9143', '63988f0a2226aa80da0823e797d79a87', 'c6-banco.sql'],
    array['fn_bandeja_nombra(text,text)', '-', '246774d1ca5db80e07c87fb239e68514', 'c17-bandeja.sql'],
    array['fn_bandeja_sin_foto(uuid)', '-', '5cee5c7a7c3deba800a0009d1e1135b3', 'c17-bandeja.sql'],
    array['fn_bandeja_sin_foto_rec(uuid)', '-', '44f25f809c4631c8e206e89fee1760c6', 'c17-bandeja.sql'],
    array['fn_bandeja_validar(uuid,text,jsonb)', '32c06365512fe95324ddbb604a7c52d9', '2ee27ddb7786694cdc8b36408c27f525', 'c17-bandeja.sql'],
    array['fn_bandeja_config(jsonb)', '65fb37b7a34c96a667fd7b239cadbcbd', 'b707b6921932083fc5ef789add9bbb37', 'c17-bandeja.sql'],
    array['fn_bandeja_puerta(uuid,text,jsonb,text)', 'e98a687d3e807a8c309495bdbd552791', 'd0e140f9c0e60c46823bf235ef34aecc', 'c17-bandeja.sql'],
    array['fn_bandeja_hacer(uuid,text,jsonb,jsonb)', '65a48b25398a6fbc3c14af70fe51e9a1', '0494c9c86f80271edc99740569850a9e', 'c17-bandeja.sql'],
    array['fn_bandeja_recomendar(uuid,jsonb)', '32370246eb36fdc233bfca3bf82b8c80', '02feb28cdb08b8885c77d8e700db1646', 'c17-bandeja.sql'],
    array['fn_bandeja_solo(jsonb)', 'a5ecd41148cb99e7dadd1cbd7f3418f7', 'c48a07fb48fd9f6c3ca6cca21ae3cc57', 'c17-bandeja.sql'],
    array['fn_bandeja_control()', 'a48f7f10054b4b891f2dccc8c1130070', 'c4372fce83d850d9cbae15f381f5d360', 'c17-bandeja.sql'],
    array['fn_bandeja_version()', 'a181a166f2c69351c162a189317d2329', '63988f0a2226aa80da0823e797d79a87', 'c17-bandeja.sql']];
begin
  if to_regprocedure('public.fn_puente_version()') is null or to_regprocedure('public.fn_banco_version()') is null
     or to_regprocedure('public.fn_bandeja_version()') is null then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: esta base no tiene pegados los puentes (c3-puentes.sql), el banco (c6-banco.sql) y la Bandeja nueva (c17-bandeja.sql).';
  end if;
  v_c3 := public.fn_puente_version(); v_c6 := public.fn_banco_version(); v_c17 := public.fn_bandeja_version();
  v_ya := v_c3 = 2026122001 and v_c6 = 2026122001 and v_c17 = 2026122001;
  if not v_ya and not (v_c3 = 2026120901 and v_c6 = 2026121801 and v_c17 = 2026121803) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: es para la base con los puentes de la marca 2026120901, el banco de la 2026121801 y la Bandeja de la '
                       '2026121803 (lo del 18-dic entero), y esta tiene los puentes de la %s, el banco de la %s y la Bandeja de la %s. %s',
                       v_c3, v_c6, v_c17,
                       case when v_c3 > 2026122001 or v_c6 > 2026122001 or v_c17 > 2026122001
                            then 'Alguna de las tres es posterior a este arreglo: no lo pegues y avisa (va el arreglo hecho para esas marcas, o las capas de hoy enteras).'
                            when v_c3 < 2026120901 or v_c6 < 2026121801 or v_c17 < 2026121803
                            then 'Falta pegar antes lo del 18-dic (del banco, 2026-12-18-pagador-alta.sql; de la Bandeja, 2026-12-18-cargos-emisor.sql, '
                                 '2026-12-18-un-comercio-un-grupo.sql y 2026-12-18-desmarcar-factura.sql, en ese orden), y después este.'
                            else 'Las tres no son de la misma entrega (alguna ya es la de hoy y otra no): pega c3-puentes.sql, c6-banco.sql (sus tres '
                                 'partes) y c17-bandeja.sql de hoy, enteras y en ese orden.' end);
  end if;
  -- (lo que las funciones de hoy llaman, y las columnas que leen)
  foreach v_x in array array['fn_puente_recibo', 'fn_puente_recibo_candados', 'fn_puente_cuenta_gasto_mal', 'fn_puente_marcar_error', 'fn_puente_plan_no',
                             'fn_puente_aplicar', 'fn_puentes_verificar', 'fn_postear_interno', 'fn_banco_tomar', 'fn_banco_asiento_edgar',
                             'fn_banco_huellas', 'fn_banco_huellas_calcular', 'fn_banco_huellas_sellar', 'fn_banco_control', 'fn_libro_huellas',
                             'fn_libro_huellas_calcular', 'fn_libro_huellas_sellar', 'fn_verificar_cadena', 'fn_bandeja_exigir_dueno',
                             'fn_bandeja_quien', 'fn_bandeja_usd', 'fn_bandeja_dia', 'fn_bandeja_cuenta_llana', 'fn_bandeja_prestamista', 'fn_bandeja_comercio',
                             'fn_bandeja_recordar', 'fn_bandeja_deshacer', 'fn_bandeja_leer', 'fn_fecha_miami', 'es_dueno'] loop
    if not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = v_x) then
      v_f := v_f || case when v_f = '' then '' else ', ' end || v_x;
    end if;
  end loop;
  select v_f || case when v_f <> '' and count(*) > 0 then ', ' else '' end || coalesce(string_agg(x.t || '.' || x.c, ', '), '') into v_f
    from (values ('recibos', 'estado'), ('recibos', 'total'), ('recibos', 'fecha'), ('recibos', 'proyecto_id'), ('recibos', 'co'),
                 ('recibos', 'categoria'), ('recibos', 'proveedor'), ('recibos', 'ultimos4'), ('recibos', 'metodo_pago'), ('recibos', 'notas'),
                 ('recibos', 'ruta'), ('recibos', 'contabilizado_en'), ('recibos', 'creado'), ('asientos', 'procedencia'),
                 ('asientos', 'origen_tabla'), ('asientos', 'origen_id'), ('asientos', 'camino'), ('asientos', 'reversa_a'),
                 ('asientos', 'cadena_pos'), ('movimientos_banco', 'fecha_transaccion'), ('movimientos_banco', 'desc_norm'),
                 ('movimientos_banco', 'propuesta'), ('movimientos_banco', 'posible_duplicado_de'), ('movimientos_banco', 'casado_clase'),
                 ('mapeo_categoria_recibo', 'confirmado_el'), ('mapeo_categoria_recibo', 'cuenta'), ('puente_documentos', 'codigo'),
                 ('puente_documentos', 'firma'), ('bandeja_config', 'solo'), ('bandeja_hechos', 'deshecho_el'), ('bandeja_memoria', 'activa'),
                 ('banco_casados', 'deshecho_el'), ('tarjetas', 'ultimos4'), ('tarjetas', 'activa'), ('tarjetas', 'cuenta'),
                 ('conciliaciones', 'fecha_corte'), ('proyectos', 'nombre'), ('cuentas', 'imputable'))
         as x(t, c)
   where not exists (select 1 from information_schema.columns k where k.table_schema = 'public' and k.table_name = x.t and k.column_name = x.c);
  if v_f <> '' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: a esta base le falta algo de lo que da por hecho (%s). Falta pegar antes lo del 18-dic; si ya está pegado, avisa.', v_f);
  end if;
  -- (las huellas de lo que este arreglo cambia: sin espacios ni saltos de línea, para que no dependan de cómo se pegó)
  for v_i in 1 .. array_length(c_esperado, 1) loop
    select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) into v_h
      from pg_proc p where p.oid = to_regprocedure('public.' || c_esperado[v_i][1]);
    v_hoy := v_hoy || case when v_hoy = '' then '' else ';' end || c_esperado[v_i][1] || '=' || c_esperado[v_i][3];
    if v_h is null and c_esperado[v_i][2] = '-' then
      v_vie := v_vie + 1;   -- (una función nueva de este arreglo: antes no estaba)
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
      message = format('El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: %s. Alguien las cambió (u otro arreglo posterior), y este las pisaría. Avisa antes de seguir; si el cambio es '
                       'bueno, se pegan las capas de hoy enteras (c3-puentes.sql, c6-banco.sql y c17-bandeja.sql).', v_mal);
  end if;
  -- (las marcas dicen lo mismo que las funciones; y no quedó a medias)
  if (v_ya and v_vie > 0) or (not v_ya and v_nue > 0) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: las marcas dicen %s, pero %s de las %s funciones de este arreglo %s. Pega las capas de hoy enteras '
                       '(c3-puentes.sql, c6-banco.sql y c17-bandeja.sql, en ese orden).',
                       case when v_ya then 'que ya está pegado' else 'que no está pegado' end, case when v_ya then v_vie else v_nue end,
                       array_length(c_esperado, 1), case when v_ya then 'son las de antes' else 'ya son las de hoy' end);
  end if;
  -- (el control del banco ya es el de «el control del banco, más barato» (C-F41, 2026-12-20-control-rapido.sql). Este arreglo no
  -- lo toca, y aquel pide la marca del banco de antes: después de este ya no entraría. Va antes)
  select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) into v_h
    from pg_proc p where p.oid = to_regprocedure('public.fn_banco_control(text,text[])');
  if v_h is distinct from '604d22168c09c7338ba6a335fee14501' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: el control del banco (fn_banco_control) no es el que deja el arreglo 2026-12-20-control-rapido.sql («el control del banco, más barato»). '
                       'Ese va ANTES que este: pégalo primero y después este (después de este ya no entraría, porque pide la marca del banco de antes). Si ya lo habías pegado, avisa (para quien lo revise: la huella del control aquí es %s).',
                       coalesce(v_h, 'ninguna: la función no está'));
  end if;
  -- (ninguna función de la Bandeja es SECURITY DEFINER ni es de anon: lo que este arreglo deja tampoco)
  select string_agg(p.proname, ', ' order by p.proname) into v_x
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_bandeja\_%'
     and (p.prosecdef or has_function_privilege('anon', p.oid, 'execute'));
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: los permisos de la Bandeja no están como los deja su archivo (%s). Eso va antes: pega la c17-bandeja.sql de hoy, entera.',
                       left(v_x, 400));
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
      message = format('El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: algo del banco cambió desde su último pegado, y este arreglo lo daría por bueno. Avisa antes de pegar nada (para '
                       'quien lo revise, lo que cambió: %s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c
   where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: las protecciones del banco no están en verde, y eso va antes (o pega la c6-banco.sql de hoy, entera). Lo que '
                       'dicen: %s', coalesce(left(v_det, 600), 'no salió su fila'));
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
      message = format('El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: algo del libro cambió desde su último pegado, y este arreglo lo daría por bueno. Avisa antes de pegar nada (para '
                       'quien lo revise, lo que cambió: %s).', left(v_hue, 600));
  end if;
  select c.ok, c.detalle::text into v_ok, v_det from public.fn_verificar_cadena() c where c.control = 'triggers';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: las protecciones del libro no están en verde, y eso va antes. Avisa antes de pegar nada (lo que dicen: %s).',
                       coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  -- (para decir al final si esto ya estaba puesto, y comprobar que nada de lo guardado ni de los permisos cambió)
  perform set_config('mx_f43.ya', case when v_ya then 'si' else 'no' end, true);
  perform set_config('mx_f43.hoy', v_hoy, true);
  perform set_config('mx_f43.secdef', (select count(*)::text from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef), true);
  perform set_config('mx_f43.acl',
    (select coalesce(string_agg(e.f || ':' || p.prosecdef::text || ':' || coalesce(p.proacl::text, ''), ';' order by e.f), '')
       from (select c_esperado[i][1] as f, c_esperado[i][2] as antes from generate_subscripts(c_esperado, 1) i) e
       join pg_proc p on p.oid = to_regprocedure('public.' || e.f)
      where e.antes <> '-'), true);
  perform set_config('mx_f43.foto_sql', $q$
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
  execute current_setting('mx_f43.foto_sql') into v_x;
  perform set_config('mx_f43.foto', v_x, true);
  perform set_config('mx_f43.cuadres',
    (select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok), true);
  perform set_config('mx_f43.puentes',
    (select coalesce(string_agg(k.control, ',' order by k.control), '') from public.fn_puentes_verificar() k where k.ok is distinct from true), true);
exception
  -- (la app usando la base, o la base lenta: en llano, y no queda nada hecho)
  when lock_not_available or deadlock_detected then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: la base estaba ocupada (la app abierta en algún aparato). Cierra la app, espera un minuto y pégalo otra vez.';
  when query_canceled then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: la base tardó más de lo que el editor espera (estaba ocupada), o se canceló. Espera un minuto y pégalo otra vez, mejor con la app cerrada.';
end $$;


-- ---------------------------------------------------------------------
-- 2 · LOS PUENTES (c3): lo de la c3-puentes.sql de hoy, tal cual: el
--     índice de los asientos que llevan enlazado un gasto sin foto, la
--     función que lee ese enlace, el plan del recibo, la guarda de borrado
--     y la marca. (El índice pide un momento el libro: si la app lo está
--     escribiendo, se dice en llano y no se toca nada.)
-- ---------------------------------------------------------------------
do $$
begin
  if to_regclass('public.asientos_recibos_sin_foto_idx') is null then
    begin
      create index if not exists asientos_recibos_sin_foto_idx on public.asientos
        using gin ((procedencia -> 'recibos_sin_foto') jsonb_path_ops) where procedencia ? 'recibos_sin_foto';
    exception
      when lock_not_available or deadlock_detected then
        raise exception using errcode = 'MX000',
          message = 'El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: la base estaba ocupada (la app abierta en algún aparato estaba escribiendo en el libro). Cierra la app, espera un minuto y pégalo otra vez.';
      when query_canceled then
        raise exception using errcode = 'MX000',
          message = 'El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: la base tardó más de lo que el editor espera (estaba ocupada), o se canceló. Espera un minuto y pégalo otra vez, mejor con la app cerrada.';
    end;
  end if;
end $$;

create or replace function public.fn_puente_recibo_en_banco(p_id bigint)
returns jsonb
language sql
stable
set search_path = public, pg_temp
as $$
  select jsonb_agg(jsonb_build_object(
           'asiento_id', a.id, 'numero', a.numero, 'fecha', a.fecha_contable, 'movimiento', a.origen_id,
           'cuenta', (select l.cuenta from asiento_lineas l where l.asiento_id = a.id and l.orden = 1),
           'monto', e.v->>'monto', 'orden', e.v->'orden', 'documento', e.v->'documento') order by a.cadena_pos)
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
$$;
revoke execute on function public.fn_puente_recibo_en_banco(bigint) from public, anon, authenticated, service_role;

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
revoke execute on function public.fn_puente_recibo_plan(bigint) from public, anon, authenticated, service_role;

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
revoke execute on function public.fn_puente_no_se_borra(text, text, text) from public, anon, authenticated, service_role;

create or replace function public.fn_puente_version()
returns bigint
language sql
immutable
set search_path = public, pg_temp
as $$ select 2026122001::bigint $$;
revoke execute on function public.fn_puente_version() from public, anon, authenticated, service_role;


-- ---------------------------------------------------------------------
-- 3 · EL BANCO (c6): lo de la c6-banco.sql de hoy, tal cual: la puerta que
--     clasifica un cargo (acepta la línea de un gasto de Operaciones sin
--     foto, {"recibo": N}, y deja el enlace en el asiento), la que deshace
--     (el gasto vuelve a esperar) y la marca.
-- ---------------------------------------------------------------------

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
revoke execute on function public.fn_banco_clasificar(uuid, jsonb, text) from public, anon, authenticated, service_role;
grant  execute on function public.fn_banco_clasificar(uuid, jsonb, text) to authenticated;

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
revoke execute on function public.fn_banco_descasar_interno(uuid, text) from public, anon, authenticated, service_role;

create or replace function public.fn_banco_version()
returns bigint
language sql
immutable
set search_path = public, pg_temp
as $$ select 2026122001::bigint $$;
revoke execute on function public.fn_banco_version() from public, anon, authenticated, service_role;


-- ---------------------------------------------------------------------
-- 4 · LA BANDEJA (c17): lo de la c17-bandeja.sql de hoy, tal cual: la
--     interruptor nuevo (nace encendido), la que compara el nombre del comercio,
--     la regla y la tarjeta (tres funciones nuevas), validar, la configuración, la puerta, registrar, recomendar,
--     la rutina de lo que entra solo, el control y la marca. (El interruptor
--     pide un momento la configuración de la Bandeja: si la app la está
--     leyendo, se dice en llano y no se toca nada.)
-- ---------------------------------------------------------------------
do $$
begin
  if not exists (select 1 from information_schema.columns k
                  where k.table_schema = 'public' and k.table_name = 'bandeja_config' and k.column_name = 'solo_sin_foto') then
    begin
      alter table public.bandeja_config add column if not exists solo_sin_foto boolean not null default true;
    exception
      when lock_not_available or deadlock_detected then
        raise exception using errcode = 'MX000',
          message = 'El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: la base estaba ocupada (la app abierta en algún aparato estaba usando la Bandeja). Cierra la app, espera un minuto y pégalo otra vez.';
      when query_canceled then
        raise exception using errcode = 'MX000',
          message = 'El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: la base tardó más de lo que el editor espera (estaba ocupada), o se canceló. Espera un minuto y pégalo otra vez, mejor con la app cerrada.';
    end;
  end if;
end $$;

create or replace function public.fn_bandeja_nombra(p_proveedor text, p_desc_norm text) returns boolean
language plpgsql immutable
set search_path = public, pg_temp
as $$
declare
  c_paro  constant text[] := array['THE', 'INC', 'LLC', 'CORP', 'AND', 'COMPANY', 'SIN', 'DECIR', 'NOMBRE', 'PROVEEDOR', 'VARIOS', 'OTRO',
                                   'OTROS', 'PARA', 'CON', 'DEL', 'LOS', 'LAS', 'POR', 'UNA', 'FOTO', 'RECIBO', 'COM', 'WWW'];
  c_comun constant text[] := array['SUPPLY', 'SUPPLIES', 'STORE', 'STORES', 'SHOP', 'MARKET', 'MART', 'DEPOT', 'HOME', 'CITY', 'COUNTY',
                                   'ELECTRIC', 'ELECTRICAL', 'ELECTRICA', 'ELECTRICO', 'LIGHTING', 'HARDWARE', 'LUMBER', 'PLUMBING',
                                   'PAINT', 'PAINTS', 'TOOL', 'TOOLS', 'AUTO', 'PARTS', 'GAS', 'OIL', 'FOOD', 'FOODS', 'RESTAURANT', 'CAFE',
                                   'PIZZA', 'GRILL', 'SERVICE', 'SERVICES', 'CENTER', 'GROUP', 'BUILDING', 'MATERIALS', 'MATERIALES',
                                   'FERRETERIA', 'TIENDA', 'PINTURAS', 'MADERAS', 'PLOMERIA', 'RESTAURANTE', 'MERCADO', 'SUPER', 'ONLINE',
                                   'PAYMENT', 'PURCHASE', 'CARD', 'DEBIT', 'CREDIT', 'USA', 'AMERICA', 'AMERICAN', 'NATIONAL', 'FLORIDA',
                                   'WHOLESALE', 'INDUSTRIAL', 'CONSTRUCTION', 'EQUIPMENT', 'RENTAL', 'RENTALS', 'IMPROVEMENT', 'WAREHOUSE',
                                   'OUTLET', 'EXPRESS', 'STATION'];
  v_prov  text := btrim(regexp_replace(upper(translate(coalesce(p_proveedor, ''), 'áéíóúüñÁÉÍÓÚÜÑ', 'aeiouunAEIOUUN')), '[^A-Z0-9]+', ' ', 'g'));
  v_p     text[];
  v_n     text[];
  k       int;
begin
  if v_prov = '' or btrim(coalesce(p_desc_norm, '')) = '' then
    return false;
  end if;
  select coalesce(array_agg(w.w order by w.n), '{}') into v_p
    from regexp_split_to_table(coalesce(fn_bandeja_comercio(v_prov), v_prov), ' ') with ordinality as w(w, n)
   where length(w.w) >= 3 and w.w ~ '^[A-Z]+$' and w.w <> all (c_paro);
  select coalesce(array_agg(w.w order by w.n), '{}') into v_n
    from regexp_split_to_table(coalesce(fn_bandeja_comercio(p_desc_norm), ''), ' ') with ordinality as w(w, n)
   where length(w.w) >= 3 and w.w ~ '^[A-Z]+$' and w.w <> all (c_paro);
  k := least(cardinality(v_p), cardinality(v_n), 2);
  if k = 0 then
    return false;
  end if;
  if k = 2 and v_p = v_n then
    return true;
  end if;
  return exists (select 1
                   from generate_subscripts(v_p, 1) i
                  cross join generate_subscripts(v_n, 1) j
                  where v_p[i] = v_n[j]
                    and case when k = 1 then v_p[i] <> all (c_comun)
                             else coalesce(v_p[i + 1] = v_n[j + 1], false)
                                  and not (v_p[i] = any (c_comun) and v_p[i + 1] = any (c_comun)) end);
end $$;
revoke execute on function public.fn_bandeja_nombra(text, text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_nombra(text, text) to authenticated;
comment on function public.fn_bandeja_nombra(text, text) is 'c17: (C-F43, revisión del 23-dic) ¿el banco nombra al comercio de ese gasto?: compara el nombre del comercio que el banco escribe (fn_bandeja_comercio de su descripción: sin las palabras del banco, el número de la tienda, la ciudad ni el estado) con el proveedor anotado, pasado por lo mismo. Mismo nombre, o dos palabras seguidas en común (no las dos de las que llevan muchos comercios); con un nombre de una sola palabra, esa palabra, si no es de las comunes. La ciudad y las palabras del banco no cuentan. Solo compara textos.';

create or replace function public.fn_bandeja_sin_foto(p_movimiento uuid default null) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  v       jsonb;
  v_cerca jsonb := '[]'::jsonb;
  v_tod   jsonb;
  m       movimientos_banco;
  v_tipo  text;
  v_desde date;
begin
  perform fn_bandeja_exigir_dueno();
  if to_regprocedure('public.fn_puente_recibo_en_banco(bigint)') is null
     or coalesce((select position('recibos_sin_foto' in pp.prosrc) from pg_proc pp
                   where pp.oid = to_regprocedure('public.fn_banco_clasificar(uuid,jsonb,text)')), 0) = 0 then
    return case when p_movimiento is null then '[]'::jsonb
                else jsonb_build_object('estrictos', '[]'::jsonb, 'unico', false, 'cerca', '[]'::jsonb) end;
  end if;
  with cargos as materialized (
         -- (TODOS los cargos pendientes: «el único cargo que cuadra con ese gasto» se cuenta entre todos, también los que tienen un
         -- posible duplicado por decir o los que c6 explica de otra forma; `elegible`: los que esta regla puede registrar)
         select mb.id, mb.cuenta, mb.fecha, mb.fecha_transaccion, mb.monto, mb.desc_norm, mb.descripcion, mb.propuesta, k.tipo,
                (not (mb.posible_duplicado_de is not null and mb.duplicado is null)
                 and coalesce(mb.propuesta->>'motivo' in ('ticket_en_bandeja', 'sin_ticket'), false)) as elegible,
                -- (23-dic) el que fue un posible duplicado, ya contestado «no es el mismo»: se propone, pero no entra solo (lo mismo
                -- que exige la puerta de «entra solo» en fn_bandeja_hacer)
                (mb.posible_duplicado_de is not null) as fue_dup
           from movimientos_banco mb
           join cuentas k on k.codigo = mb.cuenta
          where mb.estado = 'pendiente' and mb.monto < 0),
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
                               and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso'))),
       pares as materialized (
         select c.id as mov, c.fecha as mov_fecha, c.fecha_transaccion as mov_ftx, c.monto, c.descripcion, c.desc_norm, c.cuenta as mov_cuenta,
                c.propuesta, c.elegible, c.fue_dup, g.*,
                (g.dice_u4 and exists (select 1 from tarjetas t where t.ultimos4 = g.u4 and t.activa and t.cuenta = c.cuenta)) as por_tarjeta,
                fn_bandeja_nombra(g.proveedor, c.desc_norm) as nombra
           from cargos c
           join gastos g
             on -g.total = c.monto
            and g.fecha between (case when c.fecha_transaccion is not null then least(c.fecha_transaccion, c.fecha) - 3 else c.fecha - 7 end)
                            and c.fecha + 3
            and case when g.dice_u4 then exists (select 1 from tarjetas t where t.ultimos4 = g.u4 and t.activa and t.cuenta = c.cuenta)
                     when g.metodo = 'credito' then c.tipo = 'pasivo'
                     when g.metodo in ('debito', 'zelle') then c.tipo = 'activo'
                     else true end),
       marc as (
         select p.*, count(*) over (partition by p.mov) as n_gastos, count(*) over (partition by p.id) as n_cargos
           from pares p),
       mira as (
         select q.*,
                -- otro recibo de ese monto que espera un dato en la lista de c3 y no es uno de estos gastos (lo que mira la puerta de c6)
                exists (select 1
                          from puente_documentos d2
                          join recibos r2 on r2.id = (case when d2.documento_id ~ '^-?[0-9]{1,18}$' then d2.documento_id::bigint end)
                         where d2.tabla = 'recibos' and d2.estado in ('pendiente', 'espera', 'error')
                           and r2.contabilizado_en is null and r2.estado is distinct from 'anulado'
                           and r2.total is not null and -round(r2.total, 2) = q.monto
                           and coalesce(r2.metodo_pago, '') not in ('efectivo', 'cuenta_proveedor')
                           and coalesce(r2.fecha, fn_fecha_miami(r2.creado))
                               between (case when q.mov_ftx is not null then least(q.mov_ftx, q.mov_fecha) - 3 else q.mov_fecha - 7 end)
                                   and q.mov_fecha + 3
                           and not (nullif(btrim(r2.ultimos4), '') is not null
                                    and exists (select 1 from tarjetas t where t.ultimos4 = btrim(r2.ultimos4) and t.cuenta <> q.mov_cuenta)
                                    and not exists (select 1 from tarjetas t where t.ultimos4 = btrim(r2.ultimos4) and t.cuenta = q.mov_cuenta))
                           and not exists (select 1 from pares p3 where p3.mov = q.mov and p3.id = r2.id)) as otro_recibo,
                (jsonb_array_length(case when jsonb_typeof(q.propuesta->'opciones') = 'array' then q.propuesta->'opciones' else '[]'::jsonb end) > 0
                 or fn_bandeja_prestamista(q.desc_norm) is not null) as otras,
                exists (select 1 from conciliaciones cc
                         where cc.cuenta = q.mov_cuenta and cc.estado = 'confirmada' and cc.fecha_corte >= q.mov_fecha) as conciliada,
                (select min(p4.mov_fecha) from pares p4 where p4.id = q.id and p4.mov <> q.mov) as otra_fecha,
                -- (23-dic) OTRO CARGO de ese gasto que YA ESTÁ REGISTRADO a mano y sin unir (su asiento no lleva el enlace): del mismo
                -- monto, con el gasto dentro de SU ventana y de la cuenta que el gasto dice (la misma condición que une a un cargo
                -- pendiente con ese gasto, arriba). Puede ser la compra de verdad: este no entra solo. El día de ese otro cargo
                (select min(m2.fecha)
                   from movimientos_banco m2
                   join cuentas k2 on k2.codigo = m2.cuenta
                   join asientos a2 on a2.id = m2.asiento_id
                  where m2.monto = q.monto and m2.estado = 'casado' and m2.casado_clase = 'clasificado'
                    and not (a2.procedencia ? 'recibos_sin_foto')
                    and q.fecha between (case when m2.fecha_transaccion is not null then least(m2.fecha_transaccion, m2.fecha) - 3 else m2.fecha - 7 end)
                                    and m2.fecha + 3
                    and case when q.dice_u4 then exists (select 1 from tarjetas t where t.ultimos4 = q.u4 and t.activa and t.cuenta = m2.cuenta)
                             when q.metodo = 'credito' then k2.tipo = 'pasivo'
                             when q.metodo in ('debito', 'zelle') then k2.tipo = 'activo'
                             else true end) as ya_fecha
           from marc q
          where q.elegible and (p_movimiento is null or q.mov = p_movimiento)),
       fin as (
         select f.*,
                case when f.n_gastos > 1 then 'dos_gastos'
                     when f.otro_recibo then 'otro_recibo'
                     when f.n_cargos > 1 then 'dos_cargos'
                     when f.ya_fecha is not null then 'ya_registrado'
                     when f.fecha > f.mov_fecha then 'fecha_despues'
                     when not (f.por_tarjeta or f.nombra) then 'sin_respaldo'
                     when not f.confirmada then 'regla_borrador'
                     when f.metodo = 'zelle' then 'zelle'
                     when f.otras then 'otras_opciones'
                     when f.conciliada then 'conciliada'
                     when f.fue_dup then 'fue_duplicado' end as por
           from mira f)
  select coalesce(jsonb_agg(z.o order by z.mov_fecha, z.mov), '[]'::jsonb),
         -- (todos los gastos que cuadran exacto con ALGÚN cargo pendiente: tienen su cargo, no «se parecen» a otro)
         (select coalesce(jsonb_agg(distinct p9.id), '[]'::jsonb) from pares p9)
    into v, v_tod
    from (select f.mov, f.mov_fecha,
                 jsonb_strip_nulls(jsonb_build_object(
                   'movimiento', f.mov, 'fecha', f.mov_fecha, 'monto', f.monto, 'descripcion', f.descripcion, 'cuenta', f.mov_cuenta,
                   'unico', bool_and(f.por is null), 'por', (array_agg(f.por order by f.fecha, f.id))[1]))
                 || jsonb_build_object('estrictos', jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                      'recibo', f.id, 'fecha', f.fecha, 'total', f.total, 'proyecto_id', f.proyecto_id, 'obra', f.obra, 'co', f.co,
                      'cuenta', f.cuenta, 'categoria', f.categoria, 'confirmada', f.confirmada, 'nota', f.nota, 'proveedor', f.proveedor,
                      'ultimos4', f.u4, 'metodo_pago', nullif(f.metodo, ''), 'por_tarjeta', f.por_tarjeta, 'nombra', f.nombra,
                      'cargos', f.n_cargos, 'otro_cargo', f.otra_fecha, 'otro_registrado', f.ya_fecha)) order by f.fecha, f.id)) as o
            from fin f
           group by f.mov, f.mov_fecha, f.monto, f.descripcion, f.mov_cuenta) z;
  if p_movimiento is null then
    return v;
  end if;
  v := coalesce(v->0, jsonb_build_object('estrictos', '[]'::jsonb, 'unico', false));
  -- LO QUE SE LE PARECE Y NO SE UNE (para decirlo en su tarjeta)
  select mb.* into m
    from movimientos_banco mb
   where mb.id = p_movimiento and mb.estado = 'pendiente' and mb.monto < 0
     and not (mb.posible_duplicado_de is not null and mb.duplicado is null)
     and mb.propuesta->>'motivo' in ('ticket_en_bandeja', 'sin_ticket');
  if found then
    select k.tipo into v_tipo from cuentas k where k.codigo = m.cuenta;
    v_desde := case when m.fecha_transaccion is not null then least(m.fecha_transaccion, m.fecha) - 3 else m.fecha - 7 end;
    select coalesce(jsonb_agg(y.o order by y.pri, y.fecha, y.id), '[]'::jsonb) into v_cerca
      from (select x.id, x.fecha, w.por,
                   case w.por when 'otro_total' then 1 when 'tarjeta' then 2 when 'sin_obra' then 3 when 'sin_cuenta' then 4 when 'forma' then 5
                              when 'anulado' then 6 else 7 end as pri,
                   jsonb_strip_nulls(jsonb_build_object('recibo', x.id, 'por', w.por, 'fecha', x.fecha, 'total', x.total, 'obra', x.obra,
                                                        'proyecto_id', x.proyecto_id, 'nota', x.nota, 'proveedor', x.proveedor,
                                                        'ultimos4', x.u4raw, 'metodo_pago', nullif(x.metodo, ''), 'categoria', x.cat)) as o
              from (select r.id, r.estado, round(r.total, 2) as total, coalesce(r.fecha, fn_fecha_miami(r.creado)) as fecha,
                           nullif(btrim(r.proyecto_id), '') as proyecto_id, p.nombre as obra,
                           nullif(btrim(regexp_replace(coalesce(r.notas, ''), '\s+', ' ', 'g')), '') as nota,
                           nullif(btrim(r.proveedor), '') as proveedor, lower(btrim(coalesce(r.metodo_pago, ''))) as metodo,
                           nullif(btrim(r.ultimos4), '') as u4raw, nullif(btrim(r.categoria), '') as cat,
                           (nullif(btrim(r.ultimos4), '') is not null
                            and exists (select 1 from tarjetas t
                                         where t.ultimos4 = nullif(right(regexp_replace(coalesce(r.ultimos4, ''), '[^0-9]', '', 'g'), 4), '')
                                           and t.activa and t.cuenta = m.cuenta)) as por_tarjeta,
                           fn_bandeja_nombra(r.proveedor, m.desc_norm) as nombra,
                           exists (select 1 from mapeo_categoria_recibo mc join cuentas kc on kc.codigo = mc.cuenta
                                    where mc.categoria = lower(btrim(regexp_replace(coalesce(r.categoria, ''), '[[:space:]]+', ' ', 'g')))
                                      and kc.activa and kc.imputable
                                      and (kc.tipo in ('costo', 'gasto', 'otro_gasto') or (kc.tipo = 'activo' and kc.codigo ~ '^1[3-6]'))) as con_cuenta
                      from recibos r
                      left join proyectos p on p.id = btrim(r.proyecto_id) and lower(btrim(r.proyecto_id)) not in ('sin_asignar', 'sin asignar')
                     where r.estado in ('sin_foto', 'anulado') and nullif(btrim(r.ruta), '') is null
                       and r.total is not null and round(r.total, 2) > 0 and r.contabilizado_en is null
                       and coalesce(r.fecha, fn_fecha_miami(r.creado)) between v_desde and m.fecha + 3
                       and not (v_tod @> to_jsonb(r.id))
                       and not exists (select 1 from asientos a
                                        where a.procedencia ? 'recibos_sin_foto'
                                          and (a.procedencia->'recibos_sin_foto') @> jsonb_build_array(jsonb_build_object('recibo', r.id))
                                          and a.origen_tabla = 'movimientos_banco' and a.camino not in ('reverso', 'reverso_automatico')
                                          and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso'))) x
              cross join lateral (
                select case
                         when x.estado = 'anulado' then case when -x.total = m.monto then 'anulado' end
                         when -x.total = m.monto then
                           case when x.metodo in ('efectivo', 'cuenta_proveedor') then 'forma'
                                when x.u4raw is not null and not x.por_tarjeta then 'tarjeta'
                                when x.u4raw is null and ((x.metodo = 'credito' and v_tipo is distinct from 'pasivo')
                                                          or (x.metodo in ('debito', 'zelle') and v_tipo is distinct from 'activo')) then 'forma'
                                when x.obra is null then 'sin_obra'
                                when not x.con_cuenta then 'sin_cuenta' end
                         when x.metodo in ('efectivo', 'cuenta_proveedor') or (x.u4raw is not null and not x.por_tarjeta) then null
                         when abs(x.total + m.monto) <= 0.12 * greatest(x.total, abs(m.monto)) and (x.nombra or x.por_tarjeta) then 'otro_total'
                         when x.total > abs(m.monto) and x.nombra then 'parte' end as por) w
             where w.por is not null
             order by 4, x.fecha, x.id
             limit 4) y;
  end if;
  return v || jsonb_build_object('cerca', v_cerca);
end $$;
revoke execute on function public.fn_bandeja_sin_foto(uuid) from public, anon, service_role;
grant  execute on function public.fn_bandeja_sin_foto(uuid) to authenticated;
comment on function public.fn_bandeja_sin_foto(uuid) is 'c17: (C-F43) LA REGLA del cargo que cuadra exacto con un gasto de Operaciones sin foto, calculada en el momento (nunca guardada): de un movimiento, {estrictos (los gastos que cuadran: recibo, fecha, total, obra, CO, cuenta…), unico (el único caso que entra solo), por (por qué no), cerca (lo que se le parece y no se une, con su razón)}; sin movimiento, los cargos pendientes con algún candidato. Solo lee. La usan la recomendación, la validación, la rutina y la puerta del banco (c6), que la llama por su nombre.';

create or replace function public.fn_bandeja_sin_foto_rec(p_movimiento uuid) returns jsonb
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
  -- (lo barato primero: sin ningún gasto sin foto —o anulado sin foto— de esos días, no hay nada que mirar)
  if not exists (select 1 from recibos r
                  where r.estado in ('sin_foto', 'anulado') and nullif(btrim(r.ruta), '') is null and r.total is not null
                    and r.contabilizado_en is null
                    and coalesce(r.fecha, fn_fecha_miami(r.creado)) between least(m.fecha, coalesce(m.fecha_transaccion, m.fecha)) - 7 and m.fecha + 3) then
    return null;
  end if;
  sf := fn_bandeja_sin_foto(m.id);
  v_n := jsonb_array_length(coalesce(sf->'estrictos', '[]'::jsonb));
  v_usd := fn_bandeja_usd(abs(m.monto));
  if v_n = 1 then
    e := sf->'estrictos'->0;
    v := fn_bandeja_validar(m.id, 'gasto', jsonb_build_object('recibo', e->'recibo'));
    if not coalesce((v->>'ok')::boolean, false) then
      return null;
    end if;
    v_lin := concat_ws(' · ', 'De Operaciones', fn_bandeja_dia((e->>'fecha')::date), e->>'obra', 'CO ' || (e->>'co'),
                       '«' || left(e->>'nota', 80) || case when length(e->>'nota') > 80 then '…' else '' end || '»', 'sin foto') || '.';
    -- (lo que Edgar deshizo no entra solo otra vez ni se le afirma: se le ofrece el mismo gasto, con un botón)
    v_des := exists (select 1 from bandeja_hechos h where h.movimiento_id = m.id and h.deshecho_el is not null)
             or exists (select 1 from banco_casados bc where bc.movimiento_id = m.id and bc.deshecho_el is not null);
    -- (23-dic) y si OTRO cargo de ese monto ya está registrado a mano, sin unir a ningún gasto, y pudo ser el de este: se pregunta
    -- igual, diciendo cuál es el otro y qué hacer si la compra era aquella. Cada botón lleva lo que enseña (la cuenta, la obra y
    -- el CO de ese gasto, además de su recibo): si el gasto cambia en Operaciones con la tarjeta ya leída, la validación lo nota
    if v_des or sf->>'por' in ('dos_cargos', 'ya_registrado') then
      return jsonb_build_object(
        'fuente', 'app', 'sin_foto', true, 'pill', case when v_des then 'Lo deshiciste' else '¿Es este?' end,
        'aviso', case when v_des
                      then format('Deshiciste el registro de este cargo. Anotaste en Operaciones un gasto que cuadra con él: %s de %s, el %s, '
                                  'a la obra %s. Si era ese, únelo otra vez:', v_usd, coalesce(e->>'proveedor', 'ese comercio'),
                                  fn_bandeja_dia((e->>'fecha')::date), e->>'obra')
                      when sf->>'por' = 'ya_registrado'
                      then format('El gasto de %s que anotaste en Operaciones el %s (%s) cuadra con este cargo y con otro del %s que ya '
                                  'registraste sin unirlo a ese gasto. No lo registro solo: si la compra es esta, toca «Sí, es este»; si era '
                                  'aquella, deshaz aquel registro en «Lo contestado» y únelo allí.', v_usd,
                                  fn_bandeja_dia((e->>'fecha')::date), e->>'obra', fn_bandeja_dia((e->>'otro_registrado')::date))
                      else format('El gasto de %s que anotaste en Operaciones el %s (%s) cuadra con dos cargos del banco: este y el del %s. '
                                  'No lo registro solo: ¿es este?', v_usd, fn_bandeja_dia((e->>'fecha')::date), e->>'obra',
                                  fn_bandeja_dia((e->>'otro_cargo')::date)) end,
        'elige', jsonb_build_array(jsonb_build_object('accion', 'gasto', 'datos', (v->'datos') - 'exacto',
                                                      'texto', v->>'texto',
                                                      'boton', case when v_des then 'Es ese gasto' else 'Sí, es este' end)));
    end if;
    v_raz := case sf->>'por'
               when 'otro_recibo' then 'No lo registro solo: hay además otro recibo por ese monto esperando un dato.'
               when 'fecha_despues' then 'No lo registro solo: lo fechaste después de que el banco lo cobró.'
               when 'sin_respaldo' then 'No lo registro solo: ni la tarjeta ni el comercio lo confirman.'
               when 'regla_borrador' then 'No lo registro solo: la regla de esa categoría está sin confirmar.'
               when 'zelle' then 'No lo registro solo: es un Zelle.'
               when 'otras_opciones' then 'No lo registro solo: el banco también lo ve como otra cosa (el pago a un proveedor, o a un prestamista): míralo en «Más opciones».'
               when 'conciliada' then 'No lo registro solo: su mes ya está conciliado.'
               when 'fue_duplicado' then 'No lo registro solo: este cargo se parecía a otro y dijiste que no era el mismo; confírmalo tú.'
               else case when not coalesce((select g.solo and g.solo_sin_foto from bandeja_config g where g.id = 1), false)
                         then 'No entró solo porque lo de «entra solo» está apagado.' end end;
    return jsonb_strip_nulls(jsonb_build_object(
      'accion', 'gasto', 'datos', v->'datos', 'texto', v->>'texto', 'porque', concat_ws(' ', v_lin, v_raz), 'fuente', 'app',
      'sin_foto', true));
  elsif v_n >= 2 then
    select jsonb_agg(jsonb_build_object(
             'accion', 'gasto',
             'datos', jsonb_strip_nulls(jsonb_build_object('cuenta', t.g->>'cuenta', 'proyecto_id', t.g->>'proyecto_id', 'co', t.g->>'co',
                                                           'recibo', t.g->'recibo')),
             'texto', fn_bandeja_validar(m.id, 'gasto', jsonb_build_object('recibo', t.g->'recibo'))->>'texto',
             'boton', concat_ws(' · ', fn_bandeja_cuenta_llana(t.g->>'cuenta'), t.g->>'obra', 'CO ' || (t.g->>'co'),
                                fn_bandeja_dia((t.g->>'fecha')::date))) order by t.n)
      into v_el
      from jsonb_array_elements(sf->'estrictos') with ordinality as t(g, n)
     where t.n <= 6;
    return jsonb_build_object(
      'fuente', 'app', 'sin_foto', true, 'pill', '¿Cuál es?', 'elige', v_el,
      'aviso', format('Anotaste en Operaciones %s gastos de %s esos días: %s. ¿Cuál es este cargo? (Si es el mismo anotado dos veces, '
                      'anula uno en Operaciones.)', case v_n when 2 then 'dos' when 3 then 'tres' else v_n::text end, v_usd,
                      (select string_agg(format('%s a %s (%s)', case when t.n = 1 then 'uno' else 'otro' end, t.g->>'obra',
                                                fn_bandeja_dia((t.g->>'fecha')::date)), case when t.n = v_n then ' y ' else ', ' end order by t.n)
                         from jsonb_array_elements(sf->'estrictos') with ordinality as t(g, n))));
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
      when 'parte' then format('Ojo: anotaste en Operaciones un gasto de ese comercio por %s %s, más que este cargo. Si este cargo es una '
                               'parte de él, no lo uno solo: regístralo con su obra.', fn_bandeja_usd((x->>'total')::numeric), v_lin)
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
  return jsonb_build_object('fuente', 'app', 'sin_foto', true, 'pill', 'Gasto de Operaciones',
    'aviso', case x->>'por'
      when 'otro_total' then format('Anotaste en Operaciones un gasto parecido %s por %s, y el banco cobró %s. Si es el mismo, corrige el '
                                    'total del gasto en Operaciones y este cargo entra con su obra.', v_lin,
                                    fn_bandeja_usd((x->>'total')::numeric), v_usd)
      when 'tarjeta' then format('Anotaste en Operaciones un gasto por este monto %s, pero dice que se pagó con la tarjeta ····%s, que es de '
                                 'otra cuenta (o no está dada de alta): corrígelo en el gasto y este cargo entra con su obra.', v_lin,
                                 right(regexp_replace(coalesce(x->>'ultimos4', ''), '[^0-9]', '', 'g'), 4))
      when 'sin_obra' then format('Anotaste en Operaciones un gasto por este monto (%s%s), pero sin obra: ponle su obra allí y este cargo '
                                  'entra con ella.', fn_bandeja_dia((x->>'fecha')::date), coalesce(', «' || left(x->>'nota', 60) || '»', ''))
      else format('Anotaste en Operaciones un gasto por este monto %s, pero su categoría (%s) no dice a qué cuenta va: corrígela en el '
                  'gasto y este cargo entra con su obra.', v_lin, coalesce('«' || (x->>'categoria') || '»', 'no tiene')) end);
end $$;
revoke execute on function public.fn_bandeja_sin_foto_rec(uuid) from public, anon, service_role;
grant  execute on function public.fn_bandeja_sin_foto_rec(uuid) to authenticated;
comment on function public.fn_bandeja_sin_foto_rec(uuid) is 'c17: (C-F43) la tarjeta de un cargo que cuadra (o casi) con un gasto de Operaciones sin foto: la recomendación «gasto» con su recibo, su obra y su CO (y por qué no entró solo), la pregunta con un botón por gasto si cuadran varios o si ese registro se deshizo, el aviso de lo que se le parece y no se une, {nota} si solo es algo que decir, o nulo. No escribe nada.';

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
        x := null;
        select t.g into x from jsonb_array_elements(coalesce(sf->'estrictos', '[]'::jsonb)) as t(g) where t.g->>'recibo' = (d->>'recibo');
        o := jsonb_build_object('recibo', d->'recibo');
        if m.monto >= 0 then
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
        elsif d ? 'cuenta' and (d->>'cuenta' is distinct from x->>'cuenta' or d->>'proyecto_id' is distinct from x->>'proyecto_id'
                                or d->>'co' is distinct from x->>'co') then
          -- (23-dic) LO QUE SE ENSEÑÓ YA NO ES LO QUE DICE EL GASTO: la pantalla manda la cuenta, la obra y el CO que la tarjeta
          -- enseñaba; si el gasto cambió en Operaciones con la tarjeta ya leída (otra obra, otro CO, otra categoría), no se registra
          -- con lo nuevo sin que Edgar lo vea: se dice, y la tarjeta se lee otra vez (antes entraba a la obra nueva, sin avisar)
          v_falta := format('Ese gasto cambió en Operaciones después de que abriste esta tarjeta (ahora dice: «%s», obra %s%s). No registré '
                            'nada: mira su tarjeta otra vez.', fn_bandeja_cuenta_llana(x->>'cuenta'), x->>'obra',
                            coalesce(', CO ' || (x->>'co'), ''));
          v_cambio := true;
        else
          o := jsonb_strip_nulls(jsonb_build_object('cuenta', x->>'cuenta', 'proyecto_id', x->>'proyecto_id', 'co', x->>'co', 'recibo', x->'recibo',
                                                    'exacto', case when coalesce((sf->>'unico')::boolean, false) then true end));
          v_texto := format('Es el gasto que anotaste en Operaciones el %s: %s de «%s» a la obra %s%s. El banco prueba el pago; si después subes '
                            'su foto, se queda con este registro y no entra otra vez.', fn_bandeja_dia((x->>'fecha')::date), v_usd,
                            fn_bandeja_cuenta_llana(x->>'cuenta'), x->>'obra', coalesce(' (CO ' || (x->>'co') || ')', ''));
        end if;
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
        if v_falta is null and m.monto < 0 and o ? 'proyecto_id' and coalesce(m.propuesta->>'motivo', '') in ('ticket_en_bandeja', 'sin_ticket')
           and exists (select 1 from recibos r
                        where r.estado = 'sin_foto' and r.total is not null and -round(r.total, 2) = m.monto and r.contabilizado_en is null
                          and btrim(r.proyecto_id) = o->>'proyecto_id') then
          sf := fn_bandeja_sin_foto(m.id);
          if jsonb_array_length(coalesce(sf->'estrictos', '[]'::jsonb)) = 1 and sf->'estrictos'->0->>'cuenta' = k.codigo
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
      else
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
        v_texto := format('Es %s: %s. No es el pago de una factura.',
                          case when v_cta = '4910' then 'intereses que te paga el banco' else 'otro ingreso (una recompensa, un premio)' end, v_usd);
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
revoke execute on function public.fn_bandeja_validar(uuid, text, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_validar(uuid, text, jsonb) to authenticated;
comment on function public.fn_bandeja_validar(uuid, text, jsonb) is 'c17: valida una acción de la lista cerrada para un movimiento pendiente contra las cuentas, las obras, las facturas y los montos de la base: {ok, accion, datos, texto llano, falta, pide_obra, cambio, opcion_banco (de una opción de c6: su puerta y sus argumentos)}. No escribe nada. Otra acción, 22023.';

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
revoke execute on function public.fn_bandeja_config(jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_config(jsonb) to authenticated;
comment on function public.fn_bandeja_config(jsonb) is 'c17: cambia la configuración de la Bandeja nueva: {solo}, {solo_tope}, {dimelo}, {solo_sin_foto}. Solo el dueño, con su sesión.';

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
revoke execute on function public.fn_bandeja_puerta(uuid, text, jsonb, text) from public, anon, service_role;
grant  execute on function public.fn_bandeja_puerta(uuid, text, jsonb, text) to authenticated;
comment on function public.fn_bandeja_puerta(uuid, text, jsonb, text) is 'c17: llama a la puerta de c6 (o de c10) de una acción ya validada, con el motivo que se le dé (o ninguno). Lo que la puerta rechace, lo lanza. La usa fn_bandeja_hacer; por sí sola no deja rastro.';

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
            and not exists (select 1 from bandeja_hechos h where h.movimiento_id = m.id and h.deshecho_el is not null)) then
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
                    else 'la devolución de una compra' end;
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
    if v_lev and v_motivo is not null and op->>'visto' = v_tok and v_fuente <> 'solo' then
      -- Edgar leyó ESTE freno y escribió su porqué: la puerta, con su motivo
      v_mot := v_motivo;
      v_con := true;
    else
      pr := case when p_accion = 'prestamo' then fn_bandeja_prestamista(m.desc_norm) end;
      -- (la factura que c6 nombra, si nombra una: se dice cuál)
      v_fac := regexp_match(coalesce(v_fr->>'mensaje', ''), 'la factura #(\S+) \([^)]*\), abierta por ([0-9]+(?:\.[0-9]+)?)');
      v_hay := case when v_fac is not null
                    then format('Hay una factura por cobrar (la #%s, por %s), y el banco frena por si este depósito fuera un pago de ella.',
                                v_fac[1], fn_bandeja_usd(v_fac[2]::numeric))
                    else 'Hay facturas por cobrar, y el banco frena por si este depósito fuera el pago de una.' end;
      -- (20-dic, C-F43) lo que frena es SU GASTO DE OPERACIONES SIN FOTO (c6 lo llama «su ticket ya subido»): no le falta ningún dato
      -- ni hay que terminarlo; se dice cuál es y cómo registrarlo con él
      if v_propio is null and m.monto < 0 and not (d ? 'recibo') and (v_fr->>'mensaje') ~ '^Su ticket ya está subido' then
        sf := fn_bandeja_sin_foto(m.id);
        if jsonb_array_length(coalesce(sf->'estrictos', '[]'::jsonb)) > 0 then
          v_sft := format('Anotaste en Operaciones un gasto por este mismo monto (el %s, a la obra %s%s, sin foto). Si es esa compra, '
                          'regístrala con ese gasto: está en su tarjeta, o elige esa misma obra. Si su obra está mal, corrígela en '
                          'Operaciones. Registrada de otra forma, el gasto quedaría dos veces cuando suba su foto. Si de verdad es otra '
                          'compra, escribe por qué.', fn_bandeja_dia((sf->'estrictos'->0->>'fecha')::date), sf->'estrictos'->0->>'obra',
                          coalesce(', CO ' || (sf->'estrictos'->0->>'co'), ''));
        end if;
      end if;
      v_txt := case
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
        else fn_bandeja_freno_llano(v_fr->>'mensaje', v_c6f) end;
      return jsonb_strip_nulls(jsonb_build_object(
        'hecho', false, 'movimiento_id', m.id, 'codigo', coalesce(v_fr->>'codigo', 'MX008'),
        'pide_motivo', case when v_lev and v_fuente <> 'solo' then true end,
        'freno', case when v_lev and v_fuente <> 'solo' then v_tok end,
        'por_que', v_txt,
        -- (cuarta vuelta) propio: el freno es de ESTA capa (un prestamista, dinero de Edgar); flojo: c6 solo SUPONE un pago a
        -- cuenta de alguna factura mayor (en producción sale en casi todo depósito). Con eso fn_bandeja_aprobar sabe si la caja
        -- del porqué puede salir con la frase que Edgar ya dijo, o tiene que salir vacía
        'propio', case when v_propio is not null then true end,
        'flojo', case when v_propio is null and v_fr is not null and v_c6 = 'deposito_parcial' and (v_fr->>'mensaje') ~ c_expl
                           and v_fac is null and (v_fr->>'mensaje') !~ 'el cobro del' then true end,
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
    if v_mot is null then
      return jsonb_build_object('hecho', false, 'movimiento_id', m.id, 'pide_motivo', true,
               'por_que', case when p_accion = 'aporte'
                                 then 'Escribe en una línea de dónde salió ese dinero tuyo (queda escrito en el libro).'
                               when p_accion = 'otro_ingreso'
                                 then 'Escribe en una línea de qué es ese ingreso (queda escrito en el libro).'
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
  return jsonb_strip_nulls(jsonb_build_object(
    'hecho', true, 'hecho_id', v_hecho, 'movimiento_id', m.id, 'estado', m.estado, 'asiento_id', m.asiento_id, 'asiento', v_num,
    'texto', v->>'texto', 'monto', m.monto,
    'facturas_cobradas', (select nullif(jsonb_agg(jsonb_build_object('id', y->'id', 'num', y->'num')), '[]'::jsonb)
                            from jsonb_array_elements(v_marc) y where y->>'que' = 'cobrada'),
    'cobrado_proyectos', (select nullif(sum((y->>'sumado')::numeric), 0) from jsonb_array_elements(v_marc) y),
    'recordado', v_mem, 'propuestas_ia', v_ia, 'propuestas_ia_iguales', v_ia_ig, 'nota', v_nota));
end $$;
revoke execute on function public.fn_bandeja_hacer(uuid, text, jsonb, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_hacer(uuid, text, jsonb, jsonb) to authenticated;
comment on function public.fn_bandeja_hacer(uuid, text, jsonb, jsonb) is 'c17: «Así es»: valida una acción de la lista cerrada y la registra por la puerta de c6 (o de c10) que corresponde, SIEMPRE primero sin motivo: si la puerta frena (o esta capa: un depósito que el banco dice de un prestamista o del propio Edgar no entra como dinero de un cliente), devuelve lo que dijo (en llano) y la huella de ese freno, y un motivo solo lo levanta con ella. Devuelve {hecho: true, …} o {hecho: false, por_que, pide_motivo, freno, pide_obra, campos}; nada queda a medias. Deja el rastro en bandeja_hechos y, al cobrar, lo deja dicho en Proyectos.';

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
    v_sf := fn_bandeja_sin_foto_rec(m.id);
    if v_sf is not null and not (v_sf ? 'nota') then
      return v_sf;
    end if;
  end if;
  -- (14-dic, integración, C-F33: varias cosas del libro por este monto, pero una sola es del cliente del pagador que Edgar dijo: esa
  -- se recomienda, abajo)
  if v_mot in ('nomina', 'ticket_en_bandeja', 'otro_total', 'quitada', 'devolucion', 'partida_apertura', 'partidas')
     or (v_mot = 'varios_candidatos' and v_n <> 1 and not (v_pagk = 1 and ops->v_pagi->>'llamar' = 'fn_banco_casar_con')) then
    return jsonb_build_object('fuente', 'banco', 'aviso', case v_mot
      when 'nomina' then 'Es de la nómina (Gusto): se casa desde Contabilidad → Nómina, no aquí.'
      when 'ticket_en_bandeja' then 'Ya subiste el recibo de esta compra, pero le falta un dato para entrar al libro. Cuando lo termines, este cargo se casa solo con él y con su obra.'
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
                                 then ' No entró solo porque ya lo deshiciste una vez.'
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
    select hh.texto into h
      from bandeja_hechos hh
     where hh.movimiento_id = m.id and hh.deshecho_el is not null and hh.accion = v_acc
       and coalesce(hh.datos->>'cuenta', '') = coalesce(v->'datos'->>'cuenta', v_dat->>'cuenta', '')
       and (v_acc <> 'cobro'
            or (select coalesce(jsonb_agg(x->>'id' order by x->>'id'), '[]'::jsonb) from jsonb_array_elements(coalesce(hh.datos->'facturas', '[]'::jsonb)) x)
               = (select coalesce(jsonb_agg(x->>'id' order by x->>'id'), '[]'::jsonb) from jsonb_array_elements(coalesce(v_dat->'facturas', '[]'::jsonb)) x))
     order by hh.deshecho_el desc limit 1;
    if found then
      return jsonb_build_object('fuente', v_fte, 'deshecha', true,
        'aviso', format('Lo habías registrado así: «%s» Como lo deshiciste, no te lo propongo otra vez: dime qué es de verdad aquí abajo, '
                        'o elígelo en «Más opciones».', h.texto));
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
    'pide_motivo', case when v_acc in ('aporte', 'otro_ingreso') or (v_acc = 'personal' and m.monto > 0)
                             or (v_acc = 'banco' and v->'datos'->'pide' ?| array['p_motivo', 'p_notas', 'p_partidas.motivo']) then true end,
    'pide', case when v_acc = 'banco' then (select nullif(jsonb_agg(e), '[]'::jsonb) from jsonb_array_elements_text(coalesce(v->'datos'->'pide', '[]'::jsonb)) e
                                             where e not in ('p_motivo', 'p_notas', 'p_partidas.motivo'))
                 -- (sexta vuelta) el pago de una línea de crédito pide sus intereses
                 when v_acc = 'prestamo' then v->'datos'->'pide' end));
end $$;
revoke execute on function public.fn_bandeja_recomendar(uuid, jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_recomendar(uuid, jsonb) to authenticated;
comment on function public.fn_bandeja_recomendar(uuid, jsonb) is 'c17: LA recomendación de un movimiento pendiente (una o ninguna): {accion de la lista cerrada, datos, texto llano, porque, fuente (banco, app, memoria, ia, nombre), pide_obra, pide_motivo, pide, propuesta_ia (la propuesta pendiente de c8 de la que sale: se aprueba por su camino)}, o {aviso}, o {aviso, elige} (c6 ofrece varias opciones igual de válidas: se pregunta cuál), o nulo. La primera opción de c6 solo se recomienda si es la única de su puerta que no pide un porqué; un depósito de un prestamista se propone como préstamo antes de mirar facturas, y lo que sale hacia uno se avisa (es su cuota) antes que lo recordado; dinero del propio Edgar, nunca como el cobro de un cliente; un cobro ya anotado que espera su depósito, antes que cualquier factura; un pagador recordado sin factura que cuadre, se pregunta; lo recordado de un comercio no vale si la descripción de ahora sugiere otra cosa; lo que Edgar deshizo de ese movimiento no se le propone otra vez; y la obra de ese día (la de las horas de la cuadrilla o la de la visita) solo en un cargo que puede llevarla (si no, obra_no dice por qué y la obra se pide); lo del cliente de un pagador que Edgar ya dijo, por el monto exacto, se recomienda aunque otra factura tenga ese monto (C-F33); y un pago en línea de QuickBooks, con lo que c6 encontró entre lo que QuickBooks marcó pagado (una, se recomienda; varias, se pregunta; ninguna, se dice), sin las tarifas ni el aviso de un procesador (C-F36). No escribe nada.';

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
        r := fn_bandeja_hacer((sx->>'movimiento')::uuid, 'gasto', jsonb_build_object('recibo', sx->'estrictos'->0->'recibo'),
                              jsonb_build_object('fuente', 'solo', 'corrio', coalesce(p->>'corrio', 'pantalla')));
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
      return jsonb_strip_nulls(jsonb_build_object('cobradas', v_cob, 'propuestas_ia', nullif(v_ia, '[]'::jsonb)))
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
                             and not exists (select 1 from bandeja_hechos h where h.movimiento_id = mb.id and h.deshecho_el is not null)))
              -- (C-F31: lo que una llamada anterior de la misma tanda ya miró no se mira otra vez)
              and (v_tf is null or (mb.fecha, mb.id) > (v_tf, v_tid))
            order by mb.fecha, mb.id loop
    c := fn_bandeja_contraparte(m.desc_norm, m.memo, m.monto, m.tipo_banco, m.cheque);
    continue when c->>'clase' <> 'comercio' or not (c ? 'clave');
    if v_esp then
      -- (C-F31) solo los de ESA clave, y lo que la pasada de siempre filtra antes de mirar, aquí dice por qué se queda
      continue when c->>'clave' is distinct from v_clave;
      v_por := case when m.posible_duplicado_de is not null then 'duplicado'
                    when exists (select 1 from bandeja_hechos h where h.movimiento_id = m.id and h.deshecho_el is not null) then 'deshecho'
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
                    when 'deshecho' then 'Ya lo deshiciste una vez: contéstalo en su tarjeta.'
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
    r := fn_bandeja_hacer(m.id, mem.accion, mem.datos - 'obra',
                          case when v_esp then jsonb_build_object('fuente', 'grupo', 'tanda', v_tanda, 'ya_esperaban', true,
                                                                  'corrio', coalesce(p->>'corrio', 'pantalla'))
                               else jsonb_build_object('fuente', 'solo', 'corrio', coalesce(p->>'corrio', 'pantalla')) end);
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
      'propuestas_ia', nullif(v_ia, '[]'::jsonb), 'propuestas_ia_iguales', nullif(v_ia_ig, '[]'::jsonb)));
  end if;
  return jsonb_strip_nulls(jsonb_build_object('encendido', true, 'registrados', v_reg, 'esperan', 0, 'no', v_no, 'completo', v_comp,
                                              'propuestas_ia', nullif(v_ia, '[]'::jsonb), 'recibos', v_rec, 'cobradas', v_cob));
end $$;
revoke execute on function public.fn_bandeja_solo(jsonb) from public, anon, service_role;
grant  execute on function public.fn_bandeja_solo(jsonb) to authenticated;
comment on function public.fn_bandeja_solo(jsonb) is 'c17: LA RUTINA QUE REGISTRA SOLA (una regla de Edgar, no la IA): primero mira si llegó el recibo de algún cargo que ya estaba registrado (no cambia ninguno: esperan arriba la respuesta de Edgar) y deja dicho en Proyectos lo que el libro ya cobró entero sin pasar por una tarjeta (fn_bandeja_cobradas: un pago en línea); después, los cargos de un comercio con regla «que entre solo» de algo personal o de un gasto que no lleva obra, descritos por el banco como cuando se puso la regla, hasta el tope, que c6 da por «sin ticket», sin sospecha de duplicado, nunca deshechos, y que la puerta de c6 hoy no frena. Nunca un depósito, un Zelle, un cheque, el cajero, la nómina, un traspaso ni un costo de obra. Corta por reloj (3 s de fábrica). (C-F31) Con {clave, ya_esperaban: true}, el toque de Edgar en una regla «que entre solo»: lo mismo, para TODOS los cargos pendientes de esa clave, también lo que ya esperaba cuando se puso la regla; cada uno como una decisión suya de grupo (una tanda, que se deshace entera); lo que no entra dice por qué (quedan); corta por reloj y dice «sigue» (desde dónde: tras).';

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
               where v.solo
                 -- (20-dic, C-F43) salvo el cargo que entró con SU gasto de Operaciones sin foto: lleva obra (la de ese gasto) y no
                 -- es de una regla de comercio. Vale solo si su asiento, vivo, enlaza ESE recibo por ESE monto
                 and not (v.accion = 'gasto' and v.monto < 0 and v.datos ? 'recibo'
                          and exists (select 1
                                        from asientos a
                                        cross join lateral jsonb_array_elements(case when jsonb_typeof(a.procedencia->'recibos_sin_foto') = 'array'
                                                                                     then a.procedencia->'recibos_sin_foto' else '[]'::jsonb end) e
                                       where a.id = v.asiento_id and e->'recibo' = v.datos->'recibo' and (e->>'monto')::numeric = abs(v.monto)
                                         and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso')))
                 and (v.monto >= 0 or v.accion not in ('gasto', 'personal') or coalesce(v.memoria_clave, '') not like 'C:%'
                      or abs(v.monto) > 5000 or v.datos ? 'proyecto_id'
                      -- (14-dic, C-F30) ni lo repartido entre obras, ni el material a la bodega
                      or v.datos ? 'partes' or coalesce(v.datos->>'cuenta', '') like '13%'
                      or (v.accion = 'gasto'
                          and (select k.regla_obra from cuentas k where k.codigo = v.datos->>'cuenta') = 'obligatoria')
                      -- (cuarta vuelta) ni lo que el banco dice que va a un prestamista: la cuota de un préstamo
                      or fn_bandeja_prestamista(v.desc_norm) is not null)) t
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
                        from (select x.v->>'recibo' as recibo, a.numero,
                                     (select p.numero from asientos p
                                       where p.origen_tabla = 'recibos' and p.origen_id = x.v->>'recibo'
                                         and p.camino not in ('reverso', 'reverso_automatico')
                                         and not exists (select 1 from asientos z where z.reversa_a = p.id and z.camino = 'reverso')
                                       limit 1) as propio
                        from asientos a
                        cross join lateral jsonb_array_elements(case when jsonb_typeof(a.procedencia->'recibos_sin_foto') = 'array'
                                                                     then a.procedencia->'recibos_sin_foto' else '[]'::jsonb end) as x(v)
                               where a.procedencia ? 'recibos_sin_foto' and a.origen_tabla = 'movimientos_banco'
                                 and a.camino not in ('reverso', 'reverso_automatico')
                                 and not exists (select 1 from asientos z where z.reversa_a = a.id and z.camino = 'reverso')) e
                       group by e.recibo
                      having count(*) > 1 or min(e.propio) is not null) y) t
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
      select 80, 'bandeja: la tarea que registra sola', 'aviso', (select (c.solo_ultimo->>'error') is null from cfg c), 0, 0,
             (select 'la última corrida falló: ' || (c.solo_ultimo->>'error') from cfg c where c.solo_ultimo ? 'error')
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
revoke execute on function public.fn_bandeja_control() from public, anon, service_role;
grant  execute on function public.fn_bandeja_control() to authenticated;
comment on function public.fn_bandeja_control() is 'c17: el control de la Bandeja nueva: la configuración, que nada entró solo fuera de lo permitido (nunca algo de obra), que cada propuesta aprobada tiene su registro, los permisos, que la puerta de la IA de antes trae el freno del prestamista (45, C-F3) y las reglas «que entre solo» (cuadres), y lo registrado que se des-casó por fuera, los recibos que llegaron después y esperan, los préstamos sin dar de alta, la tarea y lo de la IA que quedó abierto en lo ya registrado (avisos).';

create or replace function public.fn_bandeja_version() returns bigint
language sql immutable
set search_path = public, pg_temp
as $$ select 2026122001::bigint $$;
revoke execute on function public.fn_bandeja_version() from public, anon, service_role;
grant  execute on function public.fn_bandeja_version() to authenticated;
comment on function public.fn_bandeja_version() is 'c17: la marca de la versión pegada de c17-bandeja.sql.';


-- ---------------------------------------------------------------------
-- 5 · LAS HUELLAS del banco y del libro se sellan otra vez (solo si
--     cambiaron: la segunda vez no hace nada).
-- ---------------------------------------------------------------------
do $$
begin
  if exists (select 1
               from public.fn_banco_huellas() h
               full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    perform public.fn_banco_huellas_sellar();
    perform set_config('mx_f43.sello', 'si', true);
  end if;
  if exists (select 1
               from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
               full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
                      on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5) then
    perform public.fn_libro_huellas_sellar('c3-puentes.sql y c6-banco.sql (arreglo C-F43 del 20-dic-2026)');
    perform set_config('mx_f43.sello', 'si', true);
  end if;
exception
  -- (la app usando la base, o la base lenta: en llano, y no queda nada hecho)
  when lock_not_available or deadlock_detected then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: la base estaba ocupada (la app abierta en algún aparato). Cierra la app, espera un minuto y pégalo otra vez.';
  when query_canceled then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: la base tardó más de lo que el editor espera (estaba ocupada), o se canceló. Espera un minuto y pégalo otra vez, mejor con la app cerrada.';
end $$;

-- ---------------------------------------------------------------------
-- 6 · LO QUE SE COMPRUEBA EN LA BASE. Si algo no sale como se espera,
--     se para con un error y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
do $$
declare
  v_filas text[] := '{}';
  v_ya    boolean := current_setting('mx_f43.ya', true) = 'si';
  v_x     text;
  v_y     text;
  v_hue   text;
  v_ok    boolean;
  v_det   text;
  v_z     text;
  v_n     int;
  v_ns    int := 0;
  v_nt    int := 0;
  v_na    int := 0;
  v_ng    int;
  v_sf    jsonb;
  v_cfg   record;
  v_entra boolean;
  v_ids   text[] := '{}';
  v_solos text[] := '{}';
  v_esperan text[] := '{}';
  v_c     record;
  v_a     record;
  c_max   constant int := 60;   -- las filas de cada clase que se enseñan (las demás se cuentan)
begin
  if public.fn_puente_version() is distinct from 2026122001 or public.fn_banco_version() is distinct from 2026122001
     or public.fn_bandeja_version() is distinct from 2026122001 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: las marcas quedaron en %s (puentes), %s (banco) y %s (Bandeja), y las tres son 2026122001.',
                       public.fn_puente_version(), public.fn_banco_version(), public.fn_bandeja_version());
  end if;
  v_filas := v_filas || case when v_ya then 'ok: ya tenía las tres marcas en 2026122001 (este arreglo ya estaba pegado): no se cambió nada'
                             else 'ok: las marcas pasaron a 2026122001: los puentes (c3), el banco (c6) y la Bandeja (c17)' end;
  -- las funciones son las de las capas de hoy, letra por letra
  select coalesce(string_agg(split_part(e.par, '=', 1), ', ' order by e.n), ''), count(*)
    into v_x, v_n
    from unnest(string_to_array(current_setting('mx_f43.hoy'), ';')) with ordinality as e(par, n)
    left join pg_proc p on p.oid = to_regprocedure('public.' || split_part(e.par, '=', 1))
   where p.oid is null or md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) <> split_part(e.par, '=', 2);
  if v_n > 0 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: después de pegarlo, %s no es la de las capas de hoy. Pega el archivo entero, sin cortarlo, y ejecútalo de una vez.', v_x);
  end if;
  -- los permisos: lo que ya estaba, como estaba; lo nuevo, sin permisos de dueño de la base y nunca para quien no tiene sesión
  if current_setting('mx_f43.secdef') is distinct from (select count(*)::text from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef)
     or (select p.prosecdef from pg_proc p where p.oid = 'public.fn_puente_recibo_en_banco(bigint)'::regprocedure)
     or (select p.prosecdef from pg_proc p where p.oid = 'public.fn_bandeja_nombra(text,text)'::regprocedure)
     or (select p.prosecdef from pg_proc p where p.oid = 'public.fn_bandeja_sin_foto(uuid)'::regprocedure)
     or (select p.prosecdef from pg_proc p where p.oid = 'public.fn_bandeja_sin_foto_rec(uuid)'::regprocedure) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: después de pegarlo hay más funciones con permisos de dueño de la base (SECURITY DEFINER) que antes, y este arreglo no trae ninguna. Avisa.';
  end if;
  if not v_ya and current_setting('mx_f43.acl') is distinct from
       (select coalesce(string_agg(e.f || ':' || p.prosecdef::text || ':' || coalesce(p.proacl::text, ''), ';' order by e.f), '')
          from (select split_part(par, '=', 1) as f from unnest(string_to_array(current_setting('mx_f43.hoy'), ';')) as par) e
          join pg_proc p on p.oid = to_regprocedure('public.' || e.f)
         where e.f not in ('fn_puente_recibo_en_banco(bigint)', 'fn_bandeja_nombra(text,text)', 'fn_bandeja_sin_foto(uuid)', 'fn_bandeja_sin_foto_rec(uuid)')) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: los permisos de alguna función que ya estaba no quedaron como estaban. Avisa.';
  end if;
  if has_function_privilege('anon', 'public.fn_puente_recibo_en_banco(bigint)', 'execute')
     or has_function_privilege('authenticated', 'public.fn_puente_recibo_en_banco(bigint)', 'execute')
     or has_function_privilege('service_role', 'public.fn_puente_recibo_en_banco(bigint)', 'execute')
     or has_function_privilege('anon', 'public.fn_bandeja_nombra(text,text)', 'execute')
     or has_function_privilege('service_role', 'public.fn_bandeja_nombra(text,text)', 'execute')
     or not has_function_privilege('authenticated', 'public.fn_bandeja_nombra(text,text)', 'execute')
     or has_function_privilege('anon', 'public.fn_bandeja_sin_foto(uuid)', 'execute')
     or has_function_privilege('service_role', 'public.fn_bandeja_sin_foto(uuid)', 'execute')
     or not has_function_privilege('authenticated', 'public.fn_bandeja_sin_foto(uuid)', 'execute')
     or has_function_privilege('anon', 'public.fn_bandeja_sin_foto_rec(uuid)', 'execute')
     or has_function_privilege('service_role', 'public.fn_bandeja_sin_foto_rec(uuid)', 'execute')
     or not has_function_privilege('authenticated', 'public.fn_bandeja_sin_foto_rec(uuid)', 'execute') then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: los permisos de las cuatro funciones nuevas no quedaron como los deja su capa. Avisa.';
  end if;
  v_filas := v_filas || text 'ok: las 18 funciones de este arreglo son las de las capas de hoy (4 nuevas: la que lee el enlace, la que compara el nombre del comercio, la regla y la tarjeta), con los permisos de siempre: ninguna nueva con permisos de dueño de la base, y ninguna para quien no tiene sesión';
  -- el índice (el de la capa: de los asientos, sobre el enlace, solo los que lo llevan) y el interruptor de la regla (nace encendido)
  if not exists (select 1
                   from pg_index i
                   join pg_class c on c.oid = i.indexrelid
                   join pg_am am on am.oid = c.relam
                  where c.relname = 'asientos_recibos_sin_foto_idx' and c.relnamespace = 'public'::regnamespace
                    and i.indrelid = 'public.asientos'::regclass and i.indisvalid and am.amname = 'gin' and i.indnkeyatts = 1
                    and (select o.opcname from pg_opclass o where o.oid = i.indclass[0]) = 'jsonb_path_ops'
                    and position('recibos_sin_foto' in coalesce(pg_get_expr(i.indexprs, i.indrelid), '')) > 0
                    and position('recibos_sin_foto' in coalesce(pg_get_expr(i.indpred, i.indrelid), '')) > 0) then
    raise exception using errcode = 'MX000', message = 'El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: no quedó el índice de los asientos que llevan enlazado un gasto sin foto como lo deja su capa (o había otro con ese nombre). Avisa.';
  end if;
  if not exists (select 1 from information_schema.columns k
                  where k.table_schema = 'public' and k.table_name = 'bandeja_config' and k.column_name = 'solo_sin_foto'
                    and k.data_type = 'boolean' and k.is_nullable = 'NO' and k.column_default = 'true') then
    raise exception using errcode = 'MX000', message = 'El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: el interruptor nuevo de la Bandeja (solo_sin_foto) no quedó como lo deja su capa. Avisa.';
  end if;
  select g.solo, g.solo_sin_foto into v_cfg from public.bandeja_config g where g.id = 1;
  if not found then
    raise exception using errcode = 'MX000', message = 'El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: la Bandeja no tiene su fila de configuración. Pega la c17-bandeja.sql de hoy, entera.';
  end if;
  v_filas := v_filas || format('ok: el índice de los asientos enlazados está puesto; el interruptor de esta regla (que el caso sin dudas entre solo) está %s, y lo de «entra solo» de la Bandeja, %s',
                               case when v_cfg.solo_sin_foto then 'encendido, como nace' else 'apagado' end, case when v_cfg.solo then 'encendido' else 'apagado' end);
  -- las huellas, selladas; las protecciones, en verde
  if exists (select 1 from public.fn_banco_huellas() h full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
              where a.md5 is distinct from h.md5)
     or exists (select 1
                  from (select * from public.fn_libro_huellas() x where x.tipo in ('trigger', 'funcion', 'tabla')) h
                  full join (select * from public.fn_libro_huellas_calcular() y where y.tipo in ('trigger', 'funcion', 'tabla')) a
                         on a.tipo = h.tipo and a.objeto = h.objeto
                 where a.md5 is distinct from h.md5) then
    raise exception using errcode = 'MX000', message = 'El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: las huellas del banco o del libro no quedaron selladas. Avisa.';
  end if;
  select c.ok, c.detalle into v_ok, v_det
    from public.fn_banco_control('hoy', array['v_banco_saldos']) c where c.vista = 'cuadre: protecciones del banco';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: con lo de este arreglo las protecciones del banco no quedan en verde. Lo que dicen: %s', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  select c.ok, c.detalle::text into v_ok, v_det from public.fn_verificar_cadena() c where c.control = 'triggers';
  if v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: con lo de este arreglo las protecciones del libro no quedan en verde. Lo que dicen: %s', coalesce(left(v_det, 600), 'no salió su fila'));
  end if;
  v_filas := v_filas || case when coalesce(current_setting('mx_f43.sello', true), '') = 'si'
                             then 'ok: las huellas del banco y del libro, selladas otra vez; sus protecciones, en verde'
                             else 'ok: las huellas del banco y del libro ya estaban selladas con esto; sus protecciones, en verde' end;
  -- los controles de los puentes y de la Bandeja, como antes; y el cuadre nuevo, en verde
  select coalesce(string_agg(k.control, ',' order by k.control), '') into v_x from public.fn_puentes_verificar() k where k.ok is distinct from true;
  if v_x is distinct from current_setting('mx_f43.puentes') then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: con lo de este arreglo los controles de los puentes no quedan como estaban (antes, sin verde: «%s»; ahora: «%s»). Avisa.',
                       current_setting('mx_f43.puentes'), v_x);
  end if;
  select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') into v_y
    from public.fn_bandeja_control() k where k.nivel = 'cuadre' and not k.ok and k.orden <> 25;
  select k.ok, k.detalle into v_ok, v_det from public.fn_bandeja_control() k where k.orden = 25;
  if v_y is distinct from (select coalesce(string_agg(o, ',' order by o::int), '')
                             from unnest(string_to_array(nullif(current_setting('mx_f43.cuadres'), ''), ',')) o where o <> '25')
     or v_ok is distinct from true then
    raise exception using errcode = 'MX000',
      message = format('El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: con lo de este arreglo los cuadres de la Bandeja no quedan como estaban (antes, en rojo: «%s»; ahora: «%s»), o el cuadre nuevo '
                       '(ningún gasto de Operaciones está dos veces en el libro) no está en verde: %s. Avisa.',
                       current_setting('mx_f43.cuadres'), v_y, coalesce(left(v_det, 400), 'no salió su fila'));
  end if;
  v_filas := v_filas || format('ok: los controles de los puentes y los cuadres de la Bandeja, como antes (%s); el cuadre nuevo, «ningún gasto de Operaciones está dos veces en el libro», en verde',
                               case when v_x = '' and v_y = '' then 'todos en verde'
                                    else concat_ws('; ', case when v_x <> '' then 'de los puentes ya no estaba en verde: ' || v_x end,
                                                   case when v_y <> '' then 'de la Bandeja ya estaba en rojo el cuadre ' || v_y end) end);
  -- nada de lo guardado cambió
  execute current_setting('mx_f43.foto_sql') into v_x;
  if v_x is distinct from current_setting('mx_f43.foto') then
    raise exception using errcode = 'MX000', message = 'El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: algo de lo guardado cambió mientras se pegaba (un movimiento, un asiento, un recibo o un registro). Pégalo otra vez.';
  end if;
  v_filas := v_filas || text 'ok: este arreglo no registró nada: los movimientos del banco, los asientos, los recibos, lo que esperan los puentes y lo registrado y lo recordado en la Bandeja están como estaban';
  -- LAS REGLAS DE LAS CATEGORÍAS de los gastos sin foto que esperan: confirmadas o no (sin confirmar, su cargo no entra solo)
  select coalesce(sum(g.n), 0),
         string_agg(format('%s (%s)', g.cat, g.n), ', ' order by g.n desc, g.cat) filter (where mc.confirmado_el is not null),
         string_agg(format('%s (%s)', g.cat, g.n), ', ' order by g.n desc, g.cat) filter (where mc.categoria is not null and mc.confirmado_el is null),
         string_agg(format('%s (%s)', case when g.cat = '' then 'sin categoría' else g.cat end, g.n), ', ' order by g.n desc, g.cat)
           filter (where mc.categoria is null)
    into v_ng, v_x, v_y, v_z
    from (select lower(btrim(regexp_replace(coalesce(r.categoria, ''), '[[:space:]]+', ' ', 'g'))) as cat, count(*) as n
            from public.recibos r
            join public.puente_documentos d
              on d.tabla = 'recibos' and d.documento_id = r.id::text and d.estado = 'pendiente' and d.codigo = 'sin_foto'
           where r.estado = 'sin_foto' and r.total is not null and round(r.total, 2) > 0 and r.contabilizado_en is null
           group by 1) g
    left join public.mapeo_categoria_recibo mc on mc.categoria = g.cat;
  v_filas := v_filas || case
    when v_ng = 0 then 'ok: hoy no espera ningún gasto de Operaciones sin foto: las reglas de sus categorías no hacen falta todavía'
    when v_y is null and v_z is null
    then format('ok: %s de Operaciones sin foto, y la regla de su categoría está confirmada en todos (los gastos de cada una: %s)',
                case v_ng when 1 then 'espera 1 gasto' else 'esperan ' || v_ng || ' gastos' end, v_x)
    else format('aviso: %s de Operaciones sin foto. %s',
                case v_ng when 1 then 'espera 1 gasto' else 'esperan ' || v_ng || ' gastos' end,
                concat_ws(' ',
                  case when v_x is not null then format('Con la regla de su categoría confirmada: %s.', v_x) end,
                  case when v_y is not null
                       then format('SIN CONFIRMAR: %s: los cargos de esos gastos no entran solos, esperan tu «Así es» (si quieres que entren solos, avisa y se confirma la regla).', v_y) end,
                  case when v_z is not null
                       then format('Sin regla para su categoría: %s: esos gastos no se proponen para ningún cargo hasta que la tengan.', v_z) end)) end;
  -- EL ENSAYO, sin registrar nada: los cargos pendientes que cuadran exacto con un gasto sin foto, mirados como los mira la rutina
  -- (fn_bandeja_solo: el caso único, con lo de «entra solo» y el interruptor de la regla encendidos, y nunca lo que ya se deshizo una vez)
  v_sf := public.fn_bandeja_sin_foto(null);
  v_entra := coalesce(v_cfg.solo, false) and coalesce(v_cfg.solo_sin_foto, false);
  for v_c in
    select t.e, coalesce((t.e->>'unico')::boolean, false) as unico,
           (exists (select 1 from public.bandeja_hechos h where h.movimiento_id = (t.e->>'movimiento')::uuid and h.deshecho_el is not null)
            or exists (select 1 from public.banco_casados bc where bc.movimiento_id = (t.e->>'movimiento')::uuid and bc.deshecho_el is not null)) as deshecho,
           format('el cargo del %s de %s «%s» (%s)', public.fn_bandeja_dia((t.e->>'fecha')::date), public.fn_bandeja_usd(abs((t.e->>'monto')::numeric)),
                  left(btrim(regexp_replace(coalesce(t.e->>'descripcion', ''), '\s+', ' ', 'g')), 60),
                  coalesce((select k.codigo || ' ' || k.nombre from public.cuentas k where k.codigo = t.e->>'cuenta'), t.e->>'cuenta')) as cargo,
           (select string_agg(format('el gasto del %s en «%s»%s (recibo %s)', public.fn_bandeja_dia((g.e->>'fecha')::date), g.e->>'obra',
                                     coalesce(', CO ' || (g.e->>'co'), ''), g.e->>'recibo'), ' y ' order by g.n)
              from jsonb_array_elements(t.e->'estrictos') with ordinality g(e, n)) as gastos,
           (select coalesce((select k.codigo || ' ' || k.nombre from public.cuentas k where k.codigo = t.e->'estrictos'->0->>'cuenta'),
                            t.e->'estrictos'->0->>'cuenta')) as cuenta_gasto
      from jsonb_array_elements(v_sf) t(e)
     order by t.e->>'fecha', t.e->>'movimiento'
  loop
    if v_c.unico and not v_c.deshecho and v_entra then
      v_ns := v_ns + 1;
      v_ids := v_ids || (v_c.e->'estrictos'->0->>'recibo');
      if v_ns <= c_max then
        v_solos := v_solos || format('    entra solo · %s → %s, a %s', v_c.cargo, v_c.gastos, v_c.cuenta_gasto);
      end if;
    else
      v_nt := v_nt + 1;
      if v_nt <= c_max then
        v_esperan := v_esperan || format('    espera tu «Así es» · %s → %s: %s', v_c.cargo, v_c.gastos,
          case when v_c.unico and v_c.deshecho then 'ya deshiciste su registro una vez, y lo deshecho no entra solo otra vez'
               when v_c.unico and not coalesce(v_cfg.solo, false) then 'entraría solo, pero lo de «entra solo» está apagado'
               when v_c.unico then 'entraría solo, pero el interruptor de esta regla está apagado'
               else case v_c.e->>'por'
                      when 'dos_gastos' then 'hay más de un gasto por ese monto, y la tarjeta pregunta cuál es'
                      when 'otro_recibo' then 'hay además otro recibo por ese monto esperando un dato'
                      when 'dos_cargos' then 'ese gasto cuadra con dos cargos del banco, y la tarjeta pregunta si es este'
                      when 'ya_registrado' then 'ese gasto cuadra también con otro cargo que ya registraste a mano sin unirlo (el aviso de abajo), y la tarjeta pregunta si es este'
                      when 'fecha_despues' then 'el gasto está fechado después del cargo'
                      when 'sin_respaldo' then 'ni la tarjeta ni el nombre del comercio lo confirman (solo el monto y la fecha)'
                      when 'regla_borrador' then 'la regla de su categoría está sin confirmar'
                      when 'zelle' then 'es un Zelle'
                      when 'otras_opciones' then 'el banco también lo ve como otra cosa (el pago a un proveedor o a un prestamista)'
                      when 'conciliada' then 'el cargo cae dentro de una conciliación ya confirmada'
                      when 'fue_duplicado' then 'este cargo se parecía a otro y dijiste que no era el mismo: se confirma de un toque'
                      else 'se pregunta' end end);
      end if;
    end if;
  end loop;
  if jsonb_array_length(v_sf) = 0 then
    v_filas := v_filas || format('ok: HOY ningún cargo pendiente del banco cuadra exacto con un gasto de Operaciones sin foto (%s): todavía no hay nada que entre con esto',
                                 case v_ng when 0 then 'no espera ningún gasto sin foto' when 1 then 'espera 1 gasto sin foto'
                                           else 'esperan ' || v_ng || ' gastos sin foto' end);
  else
    v_filas := v_filas || format('ok: HOY %s del banco %s exacto con un gasto de Operaciones sin foto. %s Este arreglo no registró ninguno. Debajo, uno por fila.',
      case jsonb_array_length(v_sf) when 1 then '1 cargo pendiente' else jsonb_array_length(v_sf) || ' cargos pendientes' end,
      case jsonb_array_length(v_sf) when 1 then 'cuadra' else 'cuadran' end,
      concat_ws(' ',
        case when v_ns > 0
             then format('%s %s, al abrir la Bandeja o con la tarea de la base, lo que pase antes (%s %s).',
                         case v_ns when 1 then 'ENTRA SOLO' else 'ENTRAN SOLOS' end, v_ns, case v_ns when 1 then 'recibo' else 'recibos' end,
                         array_to_string(v_ids, ', '))
             else 'Ninguno entra solo.' end,
        case when v_nt > 0
             then format('%s %s, cada uno en su tarjeta con la obra y el CO de su gasto.',
                         case v_nt when 1 then 'ESPERA TU «ASÍ ES»' else 'ESPERAN TU «ASÍ ES»' end, v_nt) end));
    v_filas := v_filas || v_solos;
    if v_ns > c_max then
      v_filas := v_filas || format('    … y %s más que entran solos (aquí se enseñan los primeros %s)', v_ns - c_max, c_max);
    end if;
    v_filas := v_filas || v_esperan;
    if v_nt > c_max then
      v_filas := v_filas || format('    … y %s más que esperan tu «Así es» (aquí se enseñan los primeros %s)', v_nt - c_max, c_max);
    end if;
  end if;
  -- AVISOS: lo de «entra solo» apagado; y un cargo YA registrado (a mano, sin su gasto) que cuadra exacto con un gasto que sigue esperando
  if jsonb_array_length(v_sf) > 0 and not v_entra then
    v_filas := v_filas || case
      when not coalesce(v_cfg.solo, false)
      then 'aviso: lo de «entra solo» está APAGADO (Bandeja → «Lo que recuerdo»): ninguno de esos cargos entra solo, cada uno espera tu «Así es» en su tarjeta. Si lo enciendes, entran los que arriba dicen «entraría solo».'
      else 'aviso: el interruptor de esta regla está APAGADO (no tiene casilla en la pantalla: avisa y se enciende): ninguno de esos cargos entra solo, cada uno espera tu «Así es» en su tarjeta.' end;
  end if;
  for v_a in
    select m.id, m.fecha, m.monto, m.descripcion, r.id as recibo, p.nombre as obra, coalesce(r.fecha, public.fn_fecha_miami(r.creado)) as rfecha,
           exists (select 1 from jsonb_array_elements(v_sf) t(e) cross join lateral jsonb_array_elements(t.e->'estrictos') g(e)
                    where (g.e->>'recibo')::bigint = r.id) as tambien
      from public.recibos r
      join public.puente_documentos d on d.tabla = 'recibos' and d.documento_id = r.id::text and d.estado = 'pendiente' and d.codigo = 'sin_foto'
      join public.proyectos p on p.id = btrim(r.proyecto_id)
      join public.movimientos_banco m on m.monto = -round(r.total, 2) and m.estado = 'casado' and m.casado_clase = 'clasificado'
      join public.cuentas k on k.codigo = m.cuenta
      join public.asientos a on a.id = m.asiento_id
     where r.estado = 'sin_foto' and r.total is not null and round(r.total, 2) > 0 and r.contabilizado_en is null
       and lower(btrim(coalesce(r.metodo_pago, ''))) not in ('efectivo', 'cuenta_proveedor')
       and not (a.procedencia ? 'recibos_sin_foto')
       and coalesce(r.fecha, public.fn_fecha_miami(r.creado))
           between (case when m.fecha_transaccion is not null then least(m.fecha_transaccion, m.fecha) - 3 else m.fecha - 7 end) and m.fecha + 3
       and case when nullif(btrim(r.ultimos4), '') is not null
                then exists (select 1 from public.tarjetas t
                              where t.ultimos4 = nullif(right(regexp_replace(coalesce(r.ultimos4, ''), '[^0-9]', '', 'g'), 4), '')
                                and t.activa and t.cuenta = m.cuenta)
                when lower(btrim(coalesce(r.metodo_pago, ''))) = 'credito' then k.tipo = 'pasivo'
                when lower(btrim(coalesce(r.metodo_pago, ''))) in ('debito', 'zelle') then k.tipo = 'activo'
                else true end
     order by m.fecha, m.id, r.id
     limit 21
  loop
    v_na := v_na + 1;
    if v_na <= 20 then
      v_filas := v_filas || format('aviso: el cargo del %s de %s «%s» YA está registrado sin su gasto, y cuadra exacto con el gasto de Operaciones sin foto del %s en «%s» (recibo %s), que sigue esperando. Si es la misma compra, deshaz ese registro en la Bandeja y dale «Así es» a su tarjeta: queda con la obra y el CO del gasto, y enlazado.%s',
        public.fn_bandeja_dia(v_a.fecha), public.fn_bandeja_usd(abs(v_a.monto)), left(btrim(regexp_replace(coalesce(v_a.descripcion, ''), '\s+', ' ', 'g')), 60),
        public.fn_bandeja_dia(v_a.rfecha), v_a.obra, v_a.recibo,
        case when v_a.tambien then ' OJO: ese mismo gasto cuadra además con un cargo pendiente de los de arriba (que por eso no entra solo: espera tu «Así es»): mira cuál de los dos cargos es su compra.' else '' end);
    else
      v_filas := v_filas || text 'aviso: hay más cargos ya registrados que cuadran con un gasto sin foto que sigue esperando (aquí se enseñan los primeros 20).';
    end if;
  end loop;
  perform set_config('mx_f43.filas', array_to_string(v_filas, chr(10)), true);
exception
  -- (la app usando la base, o la base lenta: en llano, y no queda nada hecho)
  when lock_not_available or deadlock_detected then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: la base estaba ocupada (la app abierta en algún aparato). Cierra la app, espera un minuto y pégalo otra vez.';
  when query_canceled then
    raise exception using errcode = 'MX000',
      message = 'El arreglo del 20-dic («el gasto de Operaciones sin foto») NO se aplicó, no se tocó nada: la base tardó más de lo que el editor espera (estaba ocupada), o se canceló. Espera un minuto y pégalo otra vez, mejor con la app cerrada.';
end $$;
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_f43.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
