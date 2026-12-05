-- =====================================================================
-- Arreglo del paquete A de C-P3 (5-dic-2026): LO QUE EL CLIENTE VERÍA EN
-- LA FACTURA. Para la base de Supabase, con la facturación de la app
-- (c11-emision.sql) pegada: la de su revisión del 12-nov (la que trae la
-- tabla emision_soltados). Se pega ENTERO en el SQL Editor y se ejecuta
-- (Run) de una vez. Pegarlo dos veces no cambia nada, y pegar después la
-- c11-emision.sql de hoy entera deja lo mismo.
--
-- POR QUÉ. La auditoría del 5-dic armó facturas de prueba, con datos
-- inventados, como saldrían el 2 de enero, y encontró cuatro cosas que el
-- cliente vería:
--   1. «POR CONFIRMAR» EN LA FACTURA. Una obra creada sin datos guarda
--      «Por confirmar» en el cliente y en la dirección, y «Por definir» en
--      la referencia. La factura lo copiaba tal cual («Bill to: Por
--      confirmar», «Ref. Por definir») sin ningún aviso.
--   2. EL TÍTULO DEL HITO EN ESPAÑOL. Arriba, en el recuadro de la obra, la
--      factura escribía el título del hito de la ficha tal cual
--      («Milestone: Pago único al completar»), aunque la línea de la factura
--      ya estuviera escrita en inglés y el aviso del idioma no dijera nada.
--   3. EL AVISO DEL ESPAÑOL NO VEÍA «PAGO ÚNICO AL COMPLETAR» (el título que
--      la app pone a las obras de un solo pago), ni «movilización», ni
--      «Milestone 2 de 4»: casi la mitad de las frases con que la app
--      escribe los hitos. Tampoco lo que se escribe a mano en una factura
--      por horas («Instalar 3 tomacorrientes», «Medidor nuevo», «rough y
--      trim»), ni la unidad de sus líneas («8 horas», «2 piezas»), que el
--      cliente lee junto a la cantidad.
--   4. EL NOMBRE DE LA OBRA sale en la factura y en la primera frase del
--      correo («… for Taller Tres»), y las obras se nombran en español, sin
--      que nada lo dijera.
-- Y, al repasar este mismo arreglo (su segunda vuelta), que el detector del
-- español confundía el inglés de una factura eléctrica con palabras que
-- también son inglés o un nombre —«taller» («Install taller light
-- poles»), «pies» («Pies and cakes bakery»), la «y» de «wired in y
-- configuration», «Luz» («Luz approved change order #3»: una clienta),
-- «pared» («Scope pared down»), «Camara» o «Dias» (apellidos)—, y en una
-- línea el aviso frena; y que no veía «Interruptor de 3 vías», «Detector
-- de humo», «Luz exterior» ni «Conectar el calentador». Y, al revisarlo
-- otra vez, que algunas de sus palabras son también apellidos («Hi Mr.
-- Paredes, attached is…», «Customer: Pilar Cámara») o nombres de negocios
-- y calles («La Caja China», «Cocina 305», «Via Nueva»), y que una
-- dirección de correo («pagos@…» en el «How to pay») no es texto. Y, al
-- revisarlo una vez más, que desde los retoques no veía «Por favor confirme
-- que la recibió» ni «8 horas@$95», que producción sí veía, ni las palabras
-- de un correo («Muchas gracias por su negocio») o el pasado de lo que se
-- escribe a mano («Cambié el breaker», «Breaker quemado»); y que los
-- nombres con «de la» («Attn: María del Carmen de la Rosa», «Plaza de la
-- Cruz», «El Palacio de los Jugos»), que frenaban ya en producción, y las
-- marcas con guion («techo-bloc», «Nueva-Tech») todavía lo confundían. Y,
-- al revisar eso, que no ver esos nombres le hacía perder lo que en T&M se
-- escribe con mayúscula («Se cambió el Panel de la Casa», «El Panel de la
-- Casa»), que producción veía, y que una lista con «Y» («Permit pulled:
-- Y. …») o «Three-phase y …» todavía lo confundían. Y, al revisarlo otra
-- vez, que no veía lo escrito todo en MAYÚSCULAS o en Title Case («EL
-- PANEL DE LA CASA», «SE LA MANDO POR AQUÍ», «Se Fue La Luz En La
-- Cocina»), que producción veía, y que juntar las palabras unidas por un
-- guion le hacía perder «16 horas-hombre» o «Sala-comedor».
--
-- QUÉ HACE: lo mismo que deja la c11-emision.sql de hoy, sin volver a
-- pegarla entera. Cambia cuatro funciones de la facturación y nada más:
--   · fn_emision_destinatario y fn_emision_contenido: lo que no es un dato
--     («Por confirmar», «Por definir», «TBD», «pendiente», «N/A»…: la misma
--     lista que usa la app) cuenta como vacío y no llega a la factura;
--   · fn_emision_revisar: sin un nombre de verdad, el borrador frena
--     («falta a quién se le factura»), también uno que ya lo tenía guardado;
--     si la línea del hito parece español, el aviso dice que sale también
--     como «Milestone»; el aviso del español mira también la unidad de cada
--     línea («horas» → hr); y si el nombre de la obra parece español
--     («Oficina NCH», «Taller Ruiz», «Tienda Doral»), un aviso que NO frena
--     lo dice (es un nombre propio: puede quedarse);
--   · fn_emision_contenido: en el recuadro de la obra, «Milestone: …» es la
--     descripción de la línea del hito (la que se deja en inglés), nunca el
--     título de la ficha;
--   · fn_emision_parece_espanol: el detector conoce pago, único, completar,
--     movilización, pasar, saldo, alcance, fase, servicio, contrato… y «N de
--     M»; lo que se escribe a mano (instalar, cambiar, reparación, hito,
--     luces, medidor, nuevo, interruptor, humo, «Luz exterior», calentador,
--     vías…), las unidades (horas, piezas, «50 pies»…), las palabras de un
--     nombre de obra (oficina, residencia, «taller de…»…) y la «y» suelta
--     entre dos palabras, pero no la inglesa («in y configuration», «model
--     y charger», «4-wire y …»), ni «taller», «pies» o «pared» del inglés,
--     ni los nombres: una tilde sola (los clientes la llevan), un «de» o
--     «del» con su artículo delante de un nombre, o la palabra con
--     mayúscula al empezar una frase delante de un nombre («María del
--     Carmen de la Rosa», «El Palacio de los Jugos», «Con Edison»; las
--     palabras de la casa que en T&M van con mayúscula —Sala, Cocina,
--     Casa, Panel, Breaker…— no son un nombre: «El Panel de la Casa»
--     cuenta; y si al nombre le sigue «de la» y una minúscula, es T&M: «El
--     Fan de la sala no prende» cuenta), «Luz» de una clienta (cuenta «la
--     luz», «Luz exterior»), los
--     apellidos Paredes, Cámara, Viejo o Dias, «Tienda …», «Cocina …», «La
--     Caja …», «Atico …» o «Via Nueva» con mayúscula (cuentan en minúscula
--     o al principio de una línea en español: «Cámaras del parqueo», «Caja
--     de paso»), ni «techo», «nuevo»… seguidos de un guion («techo-bloc»,
--     «Nueva-Tech»; «16 horas-hombre» sí cuenta), ni la «Y» de una lista
--     («Permit pulled: Y. …»), ni las direcciones web ni las de correo
--     (con un dominio con punto: «8 horas@$95» sí cuenta), que se quitan
--     antes de mirar; y las tres palabras sueltas cuentan también con
--     mayúscula al empezar una frase («Por favor confirme que la
--     recibió»), y ve las palabras de un correo (gracias, saludos, «por
--     favor», aquí, aviso, confirme, recibido…; «Gracias Don Pedro»; no
--     detrás de Mr. o Mrs., con cualquier blanco: «Hi Mr. Cambie») y el
--     pasado de T&M (cambié, instalé, puse…; se cambió, se aprobó, tiramos,
--     instalaron…; quemado, falta). En un texto todo en MAYÚSCULAS o en
--     Title Case, donde la mayúscula no dice si algo es un nombre, las tres
--     palabras se cuentan en minúscula si una no puede ser de un nombre
--     (con, para, en, que, se… o «el/la/de» delante de una palabra de la
--     casa; «al» y «se» detrás de un calibre de aluminio, y «se» delante de
--     una cifra o de una calle, no: son el aluminio y el cable SE de una
--     lista de materiales o el SE de una dirección, «#4/0 AL», «2/0 AL SE»,
--     «#4 AWG AL», «3-350 AL», «4/0 XHHW-2 AL», «4500 SE 1ST AVE»; la
--     medida de un cable NM o de un breaker no es un calibre: «TIRAR 12/2 AL
--     OUTLET DE LA COCINA» y «EL BREAKER DE 20/2 SE DISPARA» cuentan) y no hay una palabra
--     inglesa de factura ni de un negocio (the, for, new, install,
--     upgrade…; Job, Attn, Hi, LLC…): «EL PANEL DE LA CASA», «EL BREAKER DE
--     20 SE DISPARA» y «TIRAR CABLE DE LA CAJA AL PANEL» cuentan, «ATTN:
--     MARÍA DEL CARMEN DE LA ROSA» no.
--     Medido con frases escritas para eso (no es una garantía): ve 101 de
--     106 frases de la app (antes 56), 548 de 594 escritas a mano (antes
--     131), y de 2495 frases en español, 2262 (antes 1254); pasadas a
--     MAYÚSCULAS, 1827 (antes 1028), y a Title Case, 1818. De lo que veía el
--     de producción no ve, de lo medido, «La de Wilfredo ya se la mandé»,
--     «Para El AC de la Sala», «El Smoke detector de la sala suena», «El
--     Fan de la Sala no prende» (con «Sala» también con mayúscula: la forma
--     de «El Patio de la Casa Restaurant»), «TIRAR #4 AL PANEL DE LA BOMBA»
--     o «TIRAR 1/0 AL SUBPANEL …» («#4 AL» y «1/0 AL» son también el
--     aluminio), «EL BREAKER DE 2-100 SE DISPARA» (el «-100» tiene la forma
--     del «3-350» de un juego en paralelo), «TIRAR 3 #10 THWN-2 AL PANEL
--     DE LA COCINA» (el «-2» del aislante es el de una lista de aluminio)
--     ni, en MAYÚSCULAS, «CÁMARAS DEL
--     FRENTE Y DE ATRÁS» o «EL INSPECTOR DE LA CIUDAD VINO HOY» (con la
--     forma de «EL PALACIO DE LOS JUGOS»). De 1813 líneas en
--     inglés de factura eléctrica (direcciones de Florida con nombres
--     españoles, clientes con tilde o apellidados Paredes, Cámara o Dias,
--     negocios, correos) le parecen español tres (antes 9), las tres con
--     una palabra española que el cliente lee («per hora», «cajas»,
--     «Gracias!»); y de 4014 en inglés (con nombres con «de la» o con
--     artículo, negocios hispanos, marcas con guion, correos, listas,
--     conductores de aluminio y direcciones con SE), 134 (antes 467); en
--     MAYÚSCULAS, 115, y en Title Case, 109 (antes 391), con
--     una palabra española, un negocio o un apellido que es una palabra de
--     la lista («Falta Cafe», «Attn: Mr. Robert Quemado»), una lista de
--     aluminio en MAYÚSCULAS sin «#» con la forma del T&M «TIRAR 12/2 AL …»
--     («3-2 AL, 1-4 AL GND, …», «6/3 SE CABLE, …», «3/4 AL FLEX, …», que
--     el de producción también frenaba), un nombre con «DE LA» y un solo
--     material de aluminio («DE LA CRUZ RESIDENCE - 6/3 AL SER CABLE»,
--     también en producción) o un nombre forzado para probarlo. Un nombre
--     propio en español dentro de un texto en inglés todavía puede
--     confundirlo; eso se confirma con la casilla.
-- No toca ninguna tabla, vista ni permiso, ni nada guardado: los ajustes,
-- los borradores, las facturas, las obras y los hitos quedan como estaban.
-- No emite nada. Una factura ya emitida no cambia (hoy no hay ninguna).
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera: la facturación
-- de la app con su revisión del 12-nov, el libro (c2) de la marca que pide
-- (2026100201 o después), y esas cuatro funciones tal como las dejó su
-- archivo (el del 12-nov, el de hoy, o una versión anterior de este
-- arreglo: la primera, sin sus retoques, o la de los retoques, sin su
-- segunda vuelta). Si no, para con MX000, no toca nada y dice por qué. AL
-- FINAL lo comprueba en la base: el detector con frases de la app y escritas
-- a mano, las obras que tienen «Por confirmar» o el nombre en español (sin
-- cambiar ninguna) y una obra de mentira creada sin datos, con el nombre en
-- español y un hito «Pago único al completar», y una línea por horas en
-- «horas» y la descripción en inglés con «taller», que se deshace al
-- momento. Enseña filas que empiezan por «ok:»;
-- si algo no sale como se espera, para con MX000 y no queda nada hecho.
--
-- DESPUÉS: desplegar la función «facturas» nueva (supabase/functions/
-- facturas: index.ts y pdf.ts) y publicar la app; y pegar
-- docs/conta/c11-pruebas.sql: 66 filas en true (con la facturación de
-- antes de este arreglo, c11-pruebas para con MX000 y dice que antes va
-- este arreglo).
-- =====================================================================
set local lock_timeout = '500ms';

-- ---------------------------------------------------------------------
-- 1 · LO QUE SE ESPERA ANTES (solo lee).
-- ---------------------------------------------------------------------
do $$
declare
  v_x   text;
  v_f   text := '';
  v_h   text;
  v_mal text := '';
  v_nue int := 0;
  v_vie int := 0;
  v_int int := 0;
  v_seg int := 0;
  v_v   bigint;
  c_esperado constant text[][] := array[
    -- función, su huella en la c11 de antes (12-nov), en la de hoy (5-dic, con sus retoques y su segunda vuelta), en la
    -- primera versión de este arreglo (5-dic, sin sus retoques) y en la de los retoques (5-dic, sin su segunda vuelta): las dos
    -- estuvieron en el repositorio unas horas; en dos de las cuatro funciones son la de hoy
    array['fn_emision_parece_espanol', '2c7e6bb08524796924ff039b6a1e63e2', '8b11548302374f10081121e67a3dd80f', 'cd6679cc2488cd0eba55cfd817194ac7', 'fcbbfd14ba4f9d0481b9e9524df3edeb'],
    array['fn_emision_destinatario',   'ccf263091521a2878efdb6ad38919af3',   'ef00eb932b1a9f6bddb72d678b8d2722',   'ef00eb932b1a9f6bddb72d678b8d2722',   'ef00eb932b1a9f6bddb72d678b8d2722'],
    array['fn_emision_contenido',      '61833c2ec65d35164c20076bcc88ad86',      'da55efe97b77bec559842ceee76f2e71',      'da55efe97b77bec559842ceee76f2e71',      'da55efe97b77bec559842ceee76f2e71'],
    array['fn_emision_revisar',        '006ae7af5bcd3d38526d5310af3bf166',        'ab8fb960e5e6d8aa3bf14194ce2f3f0d',        '66c791a2e66c28afd4d27ee2024ea531',        'c6517a8cb3a2592c2f61001f9b03f3cd']];
begin
  if to_regclass('public.emision_config') is null or to_regclass('public.emision_documentos') is null
     or to_regclass('public.emision_lineas') is null or to_regprocedure('public.fn_emision_pegado()') is null then
    raise exception using errcode = 'MX000',
      message = 'El arreglo de las facturas NO se aplicó, no se tocó nada: esta base no tiene la facturación de la app (c11-emision.sql) pegada.';
  end if;
  if to_regclass('public.emision_soltados') is null
     or not exists (select 1 from pg_proc p
                     where p.oid = to_regprocedure('public.fn_emision_documento(uuid)') and p.prosrc like '%sustituida_por%') then
    raise exception using errcode = 'MX000',
      message = 'El arreglo de las facturas NO se aplicó, no se tocó nada: la facturación de esta base es anterior a su revisión del 12-nov. '
                'Pega en su lugar la docs/conta/c11-emision.sql de hoy, entera (no pisa nada).';
  end if;
  foreach v_x in array array['fn_emision_ve()', 'fn_emision_exigir_dueno()', 'fn_emision_usd(numeric)', 'fn_emision_dia(date)',
                             'fn_emision_cuenta(text)', 'fn_emision_retencion_de(text)', 'fn_emision_retenido(text)',
                             'fn_emision_factura_de_hito(bigint)', 'fn_emision_borrador(jsonb)', 'fn_emision_documento(uuid)',
                             'fn_emision_descartar(uuid)', 'fn_emision_control()', 'fn_fecha_miami(timestamptz)', 'fn_desde_editor()',
                             'es_dueno()'] loop
    if to_regprocedure('public.' || v_x) is null then
      v_f := v_f || case when v_f = '' then '' else ', ' end || v_x;
    end if;
  end loop;
  if v_f <> '' or to_regclass('public.proyectos') is null or to_regclass('public.hitos') is null
     or to_regclass('public.v_emision_control') is null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo de las facturas NO se aplicó, no se tocó nada: a la facturación de esta base le falta algo de lo que '
                       'da por hecho (%s). Pega en su lugar la docs/conta/c11-emision.sql de hoy, entera.',
                       coalesce(nullif(v_f, ''), 'proyectos, hitos o v_emision_control'));
  end if;
  if not public.fn_desde_editor() then
    raise exception using errcode = 'MX000',
      message = 'El arreglo de las facturas NO se aplicó, no se tocó nada: se pega en el SQL Editor de Supabase.';
  end if;
  -- (la marca del libro que pide la facturación: la misma que mira c11-emision.sql al pegarse)
  if to_regprocedure('public.fn_libro_version()') is null then
    raise exception using errcode = 'MX000',
      message = 'El arreglo de las facturas NO se aplicó, no se tocó nada: el libro (c2-libro.sql) de esta base no dice su marca.';
  end if;
  execute 'select public.fn_libro_version()' into v_v;
  if coalesce(v_v, 0) < 2026100201 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo de las facturas NO se aplicó, no se tocó nada: el libro (c2-libro.sql) pegado es anterior (marca %s; '
                       'la facturación pide 2026100201 o después).', coalesce(v_v::text, 'ninguna'));
  end if;
  -- (las huellas de lo que este arreglo cambia: sin espacios ni saltos de línea, para que no dependan de cómo se pegó)
  for v_i in 1 .. array_length(c_esperado, 1) loop
    select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) into v_h
      from pg_proc p
     where p.pronamespace = 'public'::regnamespace and p.proname = c_esperado[v_i][1]
       and coalesce(obj_description(p.oid, 'pg_proc'), '') like 'c11: %';
    if v_h is null then
      v_mal := v_mal || format('%s%s no está (o no es de c11)', case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1]);
    elsif v_h = c_esperado[v_i][3] then
      v_nue := v_nue + 1;
    elsif v_h = c_esperado[v_i][2] then
      v_vie := v_vie + 1;
    elsif v_h = c_esperado[v_i][4] then
      v_int := v_int + 1;
    elsif v_h = c_esperado[v_i][5] then
      v_seg := v_seg + 1;
    else
      v_mal := v_mal || format('%s%s no es la de c11-emision.sql del 12-nov ni la de hoy (su huella es %s)',
                               case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1], v_h);
    end if;
  end loop;
  if v_mal <> '' then
    raise exception using errcode = 'MX000',
      message = format('El arreglo de las facturas NO se aplicó, no se tocó nada: %s. Alguien las cambió, y este arreglo las pisaría. '
                       'Avisa antes de seguir; si el cambio es bueno, se pega la c11-emision.sql de hoy, entera.', v_mal);
  end if;
  -- (ninguna función de la facturación es SECURITY DEFINER salvo la del número, ni la ejecuta anon: lo que deja este arreglo tampoco)
  select string_agg(p.proname, ', ' order by p.proname) into v_x
    from pg_proc p
   where p.pronamespace = 'public'::regnamespace and p.proname like 'fn\_emision\_%'
     and ((p.prosecdef and p.proname <> 'fn_emision_numerar') or has_function_privilege('anon', p.oid, 'execute'));
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo de las facturas NO se aplicó, no se tocó nada: los permisos de la facturación no están como los deja '
                       'su archivo (%s). Eso va antes: pega la c11-emision.sql de hoy, entera.', left(v_x, 400));
  end if;
  perform set_config('mx_cpa.ya', case when v_nue = 4 then 'ya' when v_vie = 0 and v_int > 0 then 'primera'
                                       when v_vie = 0 and v_seg > 0 then 'segunda' else 'antes' end, true);
  -- la foto de lo guardado, para comprobar al final que nada cambió; y los cuadres de la facturación de antes
  perform set_config('mx_cpa.foto', (
    select md5(concat_ws('|',
      (select count(*) || ':' || coalesce(md5(string_agg(to_jsonb(d)::text, ',' order by d.id)), '') from public.emision_documentos d),
      (select count(*) || ':' || coalesce(md5(string_agg(to_jsonb(l)::text, ',' order by l.documento_id, l.n)), '') from public.emision_lineas l),
      (select md5(to_jsonb(c)::text) from public.emision_config c where c.id = 1),
      (select count(*) || ':' || coalesce(md5(string_agg(to_jsonb(p)::text, ',' order by p.id)), '') from public.proyectos p),
      (select count(*) || ':' || coalesce(md5(string_agg(to_jsonb(h)::text, ',' order by h.id)), '') from public.hitos h),
      (select count(*) || ':' || coalesce(max(f.id)::text, '') from public.facturas f),
      (select count(*) from public.asientos)))), true);
  perform set_config('mx_cpa.cuadres', (select coalesce(string_agg(k.orden::text, ',' order by k.orden), '')
                                          from public.v_emision_control k where k.nivel = 'cuadre' and not k.ok), true);
end $$;

-- ---------------------------------------------------------------------
-- 2 · LAS CUATRO FUNCIONES, tal cual las deja la c11-emision.sql de hoy
--     (su sección 4, «Lo común», y su sección 5, «El borrador»).
-- ---------------------------------------------------------------------
-- ¿Parece español? Una ayuda, no una garantía: lo que ve el cliente va en
-- inglés. Verdad si trae ¿ o ¡, una palabra de obra o de cobro en español,
-- «N de M» («Milestone 2 de 4»), o tres o más palabras sueltas de las que
-- el inglés casi no usa.
-- (5-dic, paquete A de C-P3) Las palabras, repasadas contra las frases con
-- que la app escribe los hitos y sus condiciones (las de js/portal-frases.js,
-- que el portal traduce): se le escapaban casi la mitad, entre ellas «Pago
-- único al completar», la de las obras de un solo pago, y «Milestone 1 —
-- 20% movilización». Ahora también pago, pagado, cobrado, único, completar,
-- completo, movilización, pasar, saldo, alcance, adicional, fase, servicio,
-- contrato, propuesta, permiso, equipo… (con ellas, 100 de 106 de esas
-- frases; las seis que no, ya son inglés: «Milestone 3 — 30% final»). Las
-- que en inglés se escriben igual sin el acento solo cuentan con él
-- (revisión, supervisión, único: «Unico» es una marca), y ninguna de 140
-- frases en inglés de la casa —sus traducciones, los «How to pay» y los
-- términos de f10, las líneas T&M— da verdad.
-- (5-dic, retoques) Y lo que Edgar escribe a mano en T&M y en «Cambiar»,
-- que no es una frase de la app: instalar, cambiar, reparación, hito,
-- luces, medidor, nuevo, amperios, tomacorriente…; las unidades de una
-- línea (horas, piezas, pies, metros, días, rollos…: «dia» sin acento no,
-- que en inglés es el diámetro); las palabras de un nombre de obra
-- (oficina, residencia, edificio, tienda, remodelación…: el nombre de la
-- obra sale en la factura y en el correo); y la «y» suelta entre dos
-- palabras («rough y trim»), solo en minúscula («Building Y and Z» es un
-- rótulo).
-- (5-dic, segunda vuelta) Tres de esas palabras también son inglés, y en
-- una línea el aviso frena: «taller» (más alto: «Install taller light
-- poles»), «pies» (pasteles: «Pies and cakes bakery») y la «y» de la
-- conexión en estrella («wired in y configuration»). Ahora «taller» cuenta
-- solo como «talleres» o «taller de/del…» («taller de-rated» no);
-- «pies» y «dias», detrás de un número («50 pies», «2 dias») o solas (la
-- unidad), y «pies lineales/cuadrados»; y la «y» suelta, solo delante de
-- una palabra en minúscula («Gomez y Asociados» es un nombre), no detrás
-- de una palabra inglesa («in», «the», «install», «model», «wired»…) ni
-- delante de una que la usa («configuration», «connector», «splitter»,
-- «branch», «splice», «charger», «harness»…); «Panel y cable» sí. Y LOS
-- NOMBRES NO CUENTAN: «Luz» es un nombre de clienta («Luz approved change
-- order #3», «luz@…»), así que cuenta en «la luz», «de luz», «sin luz»…
-- y en «Luz/luz exterior», «Luz del frente», «Luz de emergencia», «Luz en
-- el patio» (no en «Luz del Carmen» ni en «Luz de la Cruz»); «casa»,
-- «pared» y «timbre», detrás de un artículo («la casa», «la pared», «el
-- timbre»: «pared down» y «Casa Grande Ave» no) o en «timbre de…»;
-- «tienda», «edificio», «comercial», «techo» y «nuevo» solo en minúscula,
-- que con mayúscula son un nombre o una marca («Tienda La Fe», «Edificio
-- Brickell Bay», «Comercial office» mal escrito, «Techo-Bloc», «100 Nueva
-- Vista Dr»; «Nuevo panel» sí, que lo que sigue va en minúscula), y
-- «tienda/edificio de…»; «cámara» con tilde o en plural, y «galón» con
-- tilde («Camara», «Dias» y «galon» son apellidos o inglés mal escrito);
-- y las tres palabras sueltas, en minúscula («El Rey de las Fritas» es un
-- restaurante). El nombre de obra «Taller Ruiz» o «Tienda Doral» lo sigue
-- viendo el aviso del nombre de la obra (fn_emision_revisar), que no
-- frena. Y lo que Edgar escribe a mano y se le escapaba: interruptor,
-- humo, conectar, calentador, vías (con tilde: «vias» es inglés),
-- conexión, alambre, ayudante, piscina, caja, cuarto, lámpara, empotrada,
-- revisar, reemplazar, arreglar, bajar, subir, colocar, paredes, cámaras,
-- seguridad, precio, descuento, cliente, galones, lote, viaje, viejo…
-- Una tilde sola no cuenta: los nombres de los clientes la llevan (José,
-- Peña) y van en el correo.
-- (5-dic, tras revisar la segunda vuelta) Varias de esas palabras son
-- también un apellido o el nombre de un negocio o de una calle de Florida,
-- y la lista se mira en minúscula: «Hi Mr. Paredes, attached is…» frenaba
-- «Mandar», y una nota «Change order #3 approved by Mr. Paredes», la
-- emisión. Ahora «paredes», «cámara(s)», «viejo», «varillas», «sabado»,
-- «cajas», «cocina», «comedor» y «hora» cuentan solo en minúscula (Paredes,
-- Pilar Cámara, «Cocina 305» o «Maria de la Hora» son nombres), o solas
-- («Cocina», «hora», la unidad «caja»); al principio de la línea, «Nuevo/
-- Nueva …» y «Hora …» delante de una palabra en minúscula («Nuevo panel»,
-- «Hora extra»; «Nueva Vista Dr» no) y «Paredes/Cámaras/Varillas/Caja
-- de/del/para …» («Cámaras del parqueo», «Varillas de tierra», «Caja de
-- 4x4»; «Paredes de la Torre» no); «caja» detrás de un artículo o en «caja
-- de/para…» («La Caja China», «caja china» no); «comercial» solo en «local
-- comercial» o «centro comercial» («comercial-grade», mal escrito, no);
-- «Nuevo/Nueva» con mayúscula, solo al principio («Via Nueva», «Calle
-- Nueva», «Ferreteria La Nueva» no); un «de-» o «un-» con guion no es una
-- palabra suelta («de-energize»: «Crew en route to … Ponce de Leon Blvd;
-- will de-energize…» ya no suma tres); la «y» de «grounded y system» es la
-- inglesa; y LAS DIRECCIONES DE CORREO NO SON TEXTO: se quitan antes de
-- mirar («pagos@…» o «facturas@…» en el «How to pay», «mario.paredes@…»
-- en el mensaje). Medido en el banco con frases escritas para eso (no es
-- una garantía): de 106 frases de la app y de la casa en español ve 101
-- (las cinco que no, ya son inglés: «Milestone 3 — 3% final»); de 594
-- escritas a mano, 545; y de 1813 líneas en inglés (las 140 de la casa, 51
-- de T&M, 96, 270 y 697 de las tres revisiones y 559 mías de factura
-- eléctrica: T&M, materiales, direcciones de Florida con nombres españoles
-- —Calle Ocho, Casa Grande Ave, Via Nueva, Ponce de Leon Blvd—, clientes
-- con tilde o apellidados Paredes, Cámara o Viejo, negocios como «La Caja
-- China» o «Cocina 305», correos, unidades) da verdad en tres, las tres con
-- una palabra española en minúscula: «Unit price per hora», «luz interior
-- design» (una marca escrita en minúscula) y «Replace 3 cajas? …». Lo
-- escrito a mano que todavía no ve: un nombre de obra solo («Casa Pérez»,
-- «Tienda Doral»: lo ve el aviso del nombre de la obra), «Bodega», «Cable
-- THHN 12», «Viejo panel» o un verbo que no está en la lista («Etiquetar el
-- panel»); el aviso se confirma con la casilla y sigue.
-- (5-dic, tras revisarlo otra vez, y tras revisar eso) Medido antes de
-- tocarlo, con frases nuevas escritas a mano (de correo y de T&M, también
-- con las palabras en mayúscula) y en inglés (nombres con «de la», negocios
-- hispanos al principio de la línea, marcas con guion, correos, listas):
--   · LAS TRES PALABRAS SUELTAS miraban solo la minúscula, y «Por favor
--     confirme que la recibió» o «Se la mando por aquí», que producción
--     veía, se le escapaban. Ahora cuentan también con mayúscula al
--     principio del texto o detrás de . ! ? : ; o un salto de línea (la «Y»
--     no: «Permit: Y. Final: Y.»). Y NO CUENTAN LAS DE UN NOMBRE, que
--     frenaban una línea en inglés ya en producción: un «de» o un «del»
--     delante de un nombre, solo o con su artículo, ni ese artículo
--     («María del Carmen de la Rosa», «Plaza de la Cruz», «Ponce de
--     Leon»), ni la palabra con mayúscula al principio de una frase delante
--     de un nombre («El Palacio de los Jugos», «La Quinta Inn», «Del Taco»,
--     «Las Olas Blvd», «Con Edison», «Para Ti Boutique»), salvo si detrás
--     del nombre sigue «de» o «del», con su artículo o sin él, y una
--     palabra en minúscula: eso es T&M con una palabra en mayúscula («El
--     Fan de la sala no prende», «El Inspector de la ciudad vino hoy», «La
--     Cámara de la entrada no graba»), no un negocio («El Patio de la Casa
--     Restaurant» no cuenta). Un nombre es una
--     palabra con mayúscula y minúsculas; no lo son Sr., Sra., Srta., Dr.,
--     Dra., Don ni Doña («de la Sra. García» cuenta), ni una sigla («el
--     AC»), ni las palabras de la casa que en T&M se escriben con mayúscula:
--     Sala, Cocina, Casa, Garage, Garaje, Baño, Cuarto, Piscina, Lanai,
--     Oficina, Pasillo, Comedor, Closet, Ático, Panel, Bomba, Nevera,
--     Secadora, Lavadora, Calentador, Breaker, Outlet, Meter, Switch y
--     Cable («El Panel de la Casa», «Cable para el AC de la Sala»). Fuera
--     de eso, «el», «la», «los» y «las» en minúscula cuentan aunque les siga
--     una mayúscula («Le dejé el Cable en la Cocina»). «en route» no cuenta.
--   · LAS PALABRAS DE UN CORREO que el inglés no tiene: gracias, saludos,
--     «por favor», aquí, aviso y avisamos (con mayúscula, no delante de un
--     nombre —«Gracias Madre», «Por Favor Taqueria» son negocios—, sí
--     delante de Sr., Sra., Don o Doña —«Gracias Don Pedro», «Saludos Sra.
--     López»—, y no detrás de Mr., Mrs., Ms. o Dr., con cualquier blanco
--     detrás del punto, también el duro: «Hi Mr. Cambie»);
--     confirme/confirmar, recibió/recibido/recibo, atentamente, cordiales,
--     disculpe, quedo, usted, pregunta, avísame y tardes, en la lista.
--     (Tras revisarlo otra vez) «quemado» va con ellas: con mayúscula,
--     no detrás de Mr. ni delante de un nombre o de «'s» («Hi Mr.
--     Quemado», «Quemado's BBQ», «Quemado Ranch» no; «Breaker Quemado» sí).
--   · LO QUE SE ESCRIBE A MANO EN T&M: el pasado con tilde de quien lo
--     escribe (cambié, instalé, conecté, reconecté, puse, quité, revisé,
--     terminé, arreglé, pasé, probé, coloqué) y el de lo que se hizo
--     (cambió, instaló, conectó, reemplazó, revisó, quemó, movió, arregló,
--     probó, terminó, colocó, bajó, subió, aprobó, dañó, cortó, fundió,
--     quedó, hizo, puso…), el de «nosotros» y el de «ellos» (cambiamos,
--     instalamos, tiramos, pusimos, hicimos…; cambiaron, instalaron,
--     pusieron…), falta y faltan; y sin tilde los que el inglés no tiene
--     (cambie, instale, conecte, reconecte, arregle, coloque; con
--     mayúscula, como las de un correo: «Cambie Street»), quemado (como
--     las de un correo), reconectar y receptáculo. «revise», «quite», «probe» y «pase» sin
--     tilde no: son inglés.
--   · LA «Y» de la estrella en inglés va detrás de un número, en cifra o
--     en letra («4-wire y feeder», «3-phase y transformer», «Three phase y
--     feeder»), detrás de «wired» («Pre-wired y …», «Hard-wired y …») o de
--     una palabra que acaba en phase o wire con algo delante («Polyphase y
--     …», «Singlephase y …»): ahí es inglesa, y sin eso no («Wire y
--     conduit», «Phase y neutro» son español). La de «y or n» y la de
--     «delta y transformer», inglesas.
--   · NO CONFUNDE más nombres ni marcas: una palabra de las que cuentan
--     solo en minúscula (techo, nuevo, cocina…) no cuenta seguida de un
--     guion («techo-bloc»), ni «Nueva/Nuevo/Atico» al empezar seguidos de
--     un guion («Nueva-Tech»; tras revisarlo otra vez: antes juntaba en
--     una todas las palabras unidas por un guion, y perdía «16
--     horas-hombre», «Sala-comedor: …» o «Timbre-cámara …»; ya no);
--     «ático» cuenta con tilde, «atico» en minúscula y «Atico» al
--     empezar, no delante de un nombre («Atico International»); «Nuevo's»
--     no; «Luz exterior/interior/principal» no
--     delante de una palabra en minúscula que no sea española («Luz
--     interior design studio»; «Luz exterior en el garaje», «Luz exterior
--     rota» sí), ni «Luz en route»; y «50 pies» o «2 dias» cuentan en
--     minúscula («2 Pies Bakery» no).
--   · LAS DIRECCIONES DE CORREO que se quitan son solo lo que lo parece, con
--     un dominio con punto («pagos@example.com»): «Labor 8 horas@$95» o «2
--     piezas@$12», que producción frenaba, vuelven a frenar. (Tras
--     revisarlo otra vez) Y las direcciones web («www.casa-nueva.example»,
--     «https://…»), en mayúscula o en minúscula, también se quitan.
--   · (Tras revisarlo otra vez) LO ESCRITO TODO EN MAYÚSCULAS O EN TITLE
--     CASE (ninguna palabra empieza con minúscula): ahí la mayúscula no
--     dice si algo es un nombre, y las reglas de antes no veían «EL PANEL
--     DE LA CASA», «SE LA MANDO POR AQUÍ» o «Se Fue La Luz En La Cocina»,
--     que producción veía (contaba sin mirar la mayúscula, y frenaba
--     también «ATTN: MARÍA DEL CARMEN DE LA ROSA»). Ahí las tres palabras
--     sueltas se cuentan sobre el texto en minúscula (la «y» solo entre dos
--     palabras: «PERMIT: Y.» no), si una no puede ser de un nombre —con,
--     sin, para, por, al, en, un, una, que o se, o el/la/los/las/de/del
--     delante de una palabra de la casa: «EL PANEL», «DE LA SALA»; «al» y
--     «se» no cuentan ni anclan detrás de un calibre de aluminio («#4 AL»,
--     «4/0 AL», «2-2-2-4 AL», «4/0-4/0-4/0-2/0 AL», «3-350 AL», «#4 AWG
--     AL», «500 KCMIL AL», «2/0 AL SE»), ni detrás del aislante «-2» de un
--     conductor («4/0 XHHW-2 AL», «USE-2 AL», «RHH/RHW-2 AL», «THWN-2 AL»;
--     una lista cerrada: «EL PANEL DEL APTO B-2 SE CALIENTA» sí cuenta), ni
--     pegados a «#» o a «/» («AL/CU»),
--     y «se» tampoco delante de una cifra o de una calle (ST, AVE, BLVD,
--     HWY…): son el aluminio y el cable SE de una lista de materiales o el
--     SE de una dirección de Florida («4500 SE 1ST AVE»); la medida de un
--     cable NM o de un breaker («12/2», «12-2», «20/2», «2/20») no es un
--     calibre de aluminio (solo lo son «1/0»–«4/0», la serie de un cable
--     —«2-2-2-4», «1/0-1/0-1/0-2»— y el «3-350» de un juego en paralelo);
--     «EL BREAKER SE DISPARA CUANDO PRENDEN EL AC», «EL BREAKER DE 20 SE
--     DISPARA», «TIRAR CABLE DE LA CAJA AL PANEL», «CABLE DE LA CAJA 1 AL
--     PANEL», «TIRAR 12/2 AL OUTLET DE LA COCINA» o «EL BREAKER DE 20/2 SE
--     DISPARA» sí— y si el
--     texto no tiene una palabra inglesa de factura (the, and, for, with,
--     at, of, to, in, your, please, thanks, invoice, attached, new,
--     install, replace, repair, upgrade, circuit, lighting…) ni de un
--     negocio o de un saludo (Job, Bill to, Customer, Attn, Hi, Dear, LLC,
--     Inc, Restaurant, Bakery, Store, Church, Apartments, Warehouse…):
--     «ATTN: MARÍA DEL CARMEN DE LA ROSA», «EL PALACIO DE LOS JUGOS -
--     INSTALL NEW 100A SUBPANEL» o «LA FONDA DE LA CASA - KITCHEN PANEL
--     UPGRADE» no. Las de un correo y «quemado» cuentan solas o delante de
--     una palabra española («MUCHAS GRACIAS POR SU NEGOCIO», «GRACIAS DON
--     PEDRO», «LE AVISO CUANDO ESTÉ LISTA», «BREAKER QUEMADO»; «GRACIAS
--     MADRE CAFE» no).
--   Medido en el banco (no es una garantía) con 2495 frases en español y
--   4014 en inglés, las de todas las vueltas y sus revisiones (T&M y correo
--   escritos a mano, también con mayúsculas y con guion, y en MAYÚSCULAS con
--   una cifra junto al «SE» o al «AL» o con la medida de un cable NM o de un
--   breaker; negocios, nombres y direcciones hispanas, marcas con guion,
--   webs, conductores de aluminio —con el aislante «-2» y sin «#»— y
--   direcciones con SE en MAYÚSCULAS), y con TODAS ellas pasadas también a
--   MAYÚSCULAS y a Title Case: de 106 frases de la app ve 101; de 594
--   escritas a mano, 548 (con la de producción, 131); de todo el español,
--   2262 (producción, 1254), en MAYÚSCULAS 1827 y en Title Case 1818
--   (producción, 1028). De lo que producción veía, no ve
--   «La de Wilfredo ya se la mandé» («La» y «de» delante de un nombre no
--   cuentan), «Para El AC de la Sala» (la mayúscula en medio de una frase),
--   «El Smoke detector de la sala suena» (dos palabras con mayúscula delante
--   de «de la»), «El Fan de la Sala no prende» o «El Inspector de la Ciudad
--   vino hoy» (con mayúscula también la palabra de detrás de «de la»: es la
--   forma de «El Patio de la Casa Restaurant»; «El Fan de la sala no
--   prende», sí), «TIRAR #4 AL PANEL DE LA BOMBA» o «TIRAR #6 AL …» («#4
--   AL» es también el #4 de aluminio), «TIRAR 1/0 AL SUBPANEL DE LA CASA» o
--   «TIRAR 4/0 AL METER …» («1/0 AL» es el 1/0 de aluminio), «EL BREAKER DE
--   2-100 SE DISPARA» o «EL PANEL DEL APTO B-120 SE CALIENTA» (el «-100»
--   tiene la forma del «3-350» de un juego en paralelo), «TIRAR 3 #10
--   THWN-2 AL PANEL DE LA COCINA» (el «-2» del aislante delante de «AL» es
--   el de una lista de aluminio; con «THHN», sí) ni, en MAYÚSCULAS o
--   en Title Case,
--   «CÁMARAS DEL FRENTE Y DE ATRÁS» o «EL INSPECTOR DE LA CIUDAD VINO HOY»
--   (solo palabras que pueden ser de un nombre: la forma de «EL PALACIO DE
--   LOS JUGOS»). De 1813 líneas en inglés da verdad en tres (con la de
--   producción, 9; en MAYÚSCULAS y en Title Case, en una); y de las 4014,
--   en 134 (producción, 467), en MAYÚSCULAS en 115 y en Title Case en 109
--   (producción, 391). Todas traen
--   una palabra española que el cliente lee («Unit price per hora»,
--   «Replace 3 cajas? …», «… attached is the invoice. Gracias!», «Thanks
--   again! Saludos, Ramiro», «Que tenga un buen día», «300 Calle de la
--   Única»), una dirección de correo sin dominio («pagos@maxpower»), un
--   negocio o un apellido que es una palabra de la lista o de la casa con
--   «de la» («Falta Cafe», «Puso Properties», «Usted Salon», «Customer:
--   Hector Quemado», «Customer: Robert Cambie», «Attn: Mr. Robert Cambie»,
--   «Attn: Mr. Robert Quemado» (con el nombre de pila entre «Mr.» y el
--   apellido),
--   «Job: La Sala de Juegos arcade», «RESTAURANTE EL PATIO DE LA CASA - OUTDOOR FANS»), una
--   dirección en MAYÚSCULAS con SE y una calle que no acaba en ST, AVE,
--   BLVD… («DE LA CRUZ RESIDENCE - 4500 SE ZZ TRL»), una lista de aluminio
--   en MAYÚSCULAS sin «#» con la cuenta y el calibre («3-2 AL, 1-4 AL GND,
--   …»), con una serie de dos («1/0-2 AL, …») o con la medida de un cable NM
--   o de un tubo («12/2 AL MC, …», «6/3 SE CABLE, …», «6-3 SE CABLE, …»,
--   «SE 6/3 AL, …», «3/4 AL FLEX, …»: la forma del T&M español «TIRAR 12/2
--   AL …»; producción también las frenaba) o con el aislante sin el «-2»
--   («(3) 4/0 XHHW AL, (1) 2/0 XHHW AL, …», como antes), un nombre con
--   «DE LA» y un solo material de aluminio con la medida de un cable NM o
--   de un tubo, o un SE CABLE («DE LA CRUZ RESIDENCE - 6/3 AL SER CABLE»;
--   producción también lo frenaba), o son un
--   nombre forzado para probarlo («Atico, LLC», «Familia de la Torre y de
--   la Vega», «Hi Gracias, …», «El Rincon de la abuela», con la segunda
--   palabra en minúscula); se confirma con la casilla. No ve todavía, entre otras,
--   «Mover el meter», «Buenas noches», «Con mucho gusto», «El Panel del
--   Garage» o «LA LUZ DEL PORCH NO PRENDE» (dos palabras sueltas), «FAN DEL
--   ATICO» (en MAYÚSCULAS, «ATICO» es también «Atico International») ni
--   «50 Pies De Cable» en Title Case («2 Pies Bakery»).
-- (Cómo se mira: la última línea de la función, «from (select
-- regexp_replace(regexp_replace(p, …), …) as p) sin_correos», da una
-- columna p con el texto sin las direcciones web ni las de correo, y
-- dentro de la consulta p es esa columna —en una función SQL la columna
-- gana al parámetro del mismo nombre—: todas las reglas miran ese texto.
-- La regla de las MAYÚSCULAS es la última: «p !~ '\m[[:lower:]]'» es
-- «ninguna palabra empieza con minúscula».)
create or replace function public.fn_emision_parece_espanol(p text) returns boolean
language sql immutable
set search_path = public, pg_temp
as $$
  select p is not null
     and (   p ~ '[¿¡]'
          or lower(p) ~ ('\m(trabajos?|inspecci[oó]n|instalaci[oó]n|dep[oó]sito|facturas?|facturad[oa]s?|a[ñn]adido|aprobad[oa]|el[eé]ctric[oa]s?|'
                         || 'terminar|terminad[oa]s?|firmar|firmad[oa]|seg[uú]n|hasta|pagar|pagos?|pagad[oa]s?|cobro|cobrad[oa]s?|obra|avance|'
                         || 'anticipo|retenci[oó]n|cambio|materiales|horas|tuber[ií]a|tablero|cableado|luminarias?|pendiente|incluye|entrega|'
                         || 'únic[oa]s?|completar|complet[oa]s?|completad[oa]s?|movilizaci[oó]n|movilizar|pasar|saldo|alcance|adicional|'
                         || 'generador|fase|evaluaci[oó]n|programaci[oó]n|garaje|probad[oa]|conectad[oa]|montad[oa]|equipos?|servicio|'
                         || 'contrato|propuesta|aceptar|arrancar|requerido|ba[ñn]o|due[ñn]o|permiso|revisión|tr[aá]mite|'
                         || 'canalizaci[oó]n|circuitos?|funcionando|reemplazad[oa]|terminaciones|supervisión|adjunt[oa]|env[ií]o|'
                         || 'instalar|instalad[oa]s?|cambiar|cambiad[oa]s?|reparar|reparaci[oó]n|reparad[oa]s?|hitos?|luces|medidor(es)?|'
                         || 'amperios?|tomacorrientes?|reemplazo|piezas?|pzas?|unidad(es)?|metros|días|día|rollos?|viajes?|visitas?|'
                         || 'oficinas?|talleres|residencia|remodelaci[oó]n|ampliaci[oó]n|apartamentos?|local(es)? comercial(es)?|centros? comercial(es)?|'
                         || 'interruptor(es)?|humo|conectar|desconectar|desconectad[oa]s?|calentador(es)?|vías?|conexi[oó]n(es)?|'
                         || 'alambres?|ayudantes?|piscinas?|cuartos?|l[aá]mparas?|empotrad[oa]s?|traser[oa]s?|'
                         || 'reemplazar|revisar|corregir|pasillos?|tubos?|ventilador(es)?|galón|galones|lotes?|juegos?|'
                         || 'arreglar|arreglos?|ajustes?|bajar|subir|colocar|desmontar|resanar|picar|cotizar|cotizaci[oó]n|comprad[oa]s?|compras?|'
                         || 'canaletas?|zanjas?|port[oó]n|seguridad|f[ií]sica|subterr[aá]ne[oa]s?|'
                         || 'ático|estufas?|lavadoras?|secadoras?|abanicos?|bombillos?|movimiento|afuera|diagn[oó]stico|problemas?|'
                         || 'limpieza|precios?|descuentos?|sábados?|clientes?|'
                         || 'cambié|instalé|conecté|reconecté|puse|quité|revisé|terminé|arreglé|pasé|probé|coloqué|'
                         || 'reconectar|recept[aá]culos?|'
                         || 'cambió|instaló|conectó|reconectó|reemplazó|revisó|quemó|movió|arregló|quitó|probó|terminó|colocó|bajó|subió|aprobó|'
                         || 'hizo|puso|dañó|cortó|fundió|quedó|faltan?|cambiamos|instalamos|conectamos|reconectamos|reemplazamos|revisamos|'
                         || 'arreglamos|quitamos|probamos|terminamos|colocamos|pusimos|tiramos|pasamos|hicimos|cambiaron|instalaron|conectaron|'
                         || 'reemplazaron|revisaron|arreglaron|quitaron|probaron|terminaron|colocaron|pusieron|hicieron|'
                         || 'confirm(e|ar|o|a|amos|ad[oa]s?|aci[oó]n)|recib(í|i|i[oó]|id[oa]s?|imos|an?|os?)|atentamente|cordiales|cordialmente|disculp[ea]|'
                         || 'quedo|usted(es)?|preguntas?|av[ií]s(a|e|ame|eme)|tardes)\M')
          or lower(p) ~ '\m[0-9]+ de [0-9]+\M'
          or lower(p) ~ '\m(taller|timbres?|tiendas?|edificios?) del? [[:alpha:]]'
          or lower(p) ~ '(^\s*(pies|dias|cajas?|hora|cocinas?|comedor(es)?)\s*$|\mpies (lineales|cuadrados)|\mpie (lineal|cuadrado))\M'
          or p ~ '\m[0-9]+([.,/][0-9]+)? ?(pies|dias|PIES|DIAS)\M'
          or p ~ '\m(tiendas?|edificios?|techos?|nuev[oa]s?|paredes|cámaras?|camaras|viej[oa]s?|varillas?|sabados?|cajas|cocinas?|comedor(es)?|hora|atico)\M(?!-)'
          or p ~ '^\s*(Nuev[oa]s?|Hora|Atico)\M(?! [[:upper:]]|[''’-])'
          or p ~ '\m(gracias|saludos?|por favor|aqu[ií]|av[ií]s[oó]|avisamos|cambie|instale|conecte|reconecte|arregle|coloque|quemad[oa]s?)\M'
          or p ~ '(?<!\m(Mr|Mrs|Ms|Dr)\.?[[:space:]\u00a0\u2007\u202f\ufeff]+)\m(Gracias|Saludos?|Por favor|Aqu[ií]|Av[ií]so|Avisamos|Cambie|Instale|Conecte|Reconecte|Arregle|Coloque|Quemad[oa]s?)\M(?! (?!(Sra?|Srta|Sres|Dra?|Don|Doña)\M)[[:upper:]]|[''’])'
          or p ~ '(^\s*(Paredes|C[aá]maras?|Varillas?|Cajas?)|\mcajas?) (del?|para) (?!(el|la|los|las) [[:upper:]])[[:lower:]0-9]'
          or p ~ '\m([Ee]l|[Ll]os|[Ll]as?|[Uu]na?|[Dd]el?|[Ee]n|[Ss]in|[Cc]on|[Pp]oste|[Cc]aja|[Ee]sta|[Ee]sa|[Cc]ada|[Tt]oda|[Ss]u|[Mm]i) (luz|casa|pared|timbre|caja)\M'
          or p ~ '(^\s*Luz|\mluz) ((exterior|interior|principal)\M(?! (?!(del?|en|para|con|sin|y|que|no|nuevas?|rotas?|fundidas?|apagadas?|prendidas?|da[ñn]adas?)\M)[[:lower:]])|(trasera|delantera|quemada)\M|(del?|en) (?!route\M)(?!(el|la|los|las) [[:upper:]])[[:lower:]])'
          or exists (select 1 from regexp_matches(p, '((?:[0-9]|\m(?:[Ss]ingle|[Tt]wo|[Tt]hree|[Ff]our))[- ]?)?\m([[:alpha:]]{2,}) y ([[:lower:]][[:alpha:]]+)\M', 'g') m
                      where lower(m[2]) not in ('in', 'an', 'the', 'and', 'or', 'of', 'to', 'for', 'with', 'on', 'at', 'by', 'per', 'as', 'into', 'from',
                                                'install', 'installed', 'use', 'used', 'using', 'run', 'add', 'added', 'replace', 'provide', 'supply',
                                                'connect', 'new', 'spare', 'model', 'wired', 'grounded')
                        and lower(m[3]) not in ('configuration', 'connection', 'connections', 'connected', 'connector', 'connectors', 'axis', 'splitter',
                                                'adapter', 'adaptor', 'fitting', 'fittings', 'point', 'type', 'branch', 'splice', 'coordinate',
                                                'coordinates', 'charger', 'harness', 'system', 'systems', 'transformer', 'transformers', 'or')
                        and (m[1] is null or lower(m[2]) not in ('wire', 'phase'))
                        and lower(m[2]) !~ '.(phase|wired?)$')
          or (select count(*) from regexp_matches(p, replace(
                       '\m(el|la|los|las)\M(?!-)(?:(?<!\m[Dd]el? (?:el|la|los|las))|(?! @N))'
                    || '|\m(del|de)\M(?!-)(?! ((el|la|los|las) )?@N)'
                    || '|(^|[.!?:;\n])\s*(El|La|Los|Las|Del|De)\M(?!-)(?! ((el|la|los|las|del|de) )*@N[[:alpha:]]*\M(?! ((del?|el|la|los|las) )+(?!(del?|el|la|los|las)\M)[[:lower:]]))'
                    || '|(\m(con|sin|para|por|al|y|en|un|una|que|se)\M|(^|[.!?:;\n])\s*(Con|Sin|Para|Por|Al|En|Un|Una|Que|Se)\M(?! @N))(?!-)(?! route\M)',
                       '@N', '(?!(Sra?|Srta|Sres|Dra?|Don|Doña|Sala|Cocina|Casa|Garage|Garaje|Baño|Cuartos?|Piscina|Lanai|Oficina|Pasillo|Comedor|'
                             || 'Closet|Ático|Panel|Bomba|Nevera|Secadora|Lavadora|Calentador|Breakers?|Outlets?|Meter|Switch|Cables?)\M)[[:upper:]][[:lower:]]'),
                    'g')) >= 3
          or (p !~ '\m[[:lower:]]'
              and (   (    (select count(*) from regexp_matches(lower(p), '\m(el|la|los|las|del|de|con|sin|para|por|en|un|una|que)\M(?!-)(?! route\M)'
                                                                          || '|(?<!#[1-8] |/0 |-[0-9]{3,4} |\m(xhh[wn]|xhwn|th[hw]n|thh?w|use|rh[hw])-2 |[0-9]-[0-9/]{1,4}-[0-9]{1,4} |\m[1-8] awg |/[0-9] awg |\mkcmil |\mmcm |[#/])\mal\M(?!-)(?! ?[#/])'
                                                                          || '|(?<!#[1-8] |/0 |-[0-9]{3,4} |\m(xhh[wn]|xhwn|th[hw]n|thh?w|use|rh[hw])-2 |[0-9]-[0-9/]{1,4}-[0-9]{1,4} |[#/]|\mal )\mse\M(?!-)(?! ?[0-9#/])(?! ([[:alnum:]]+ ){0,2}(st|ave|blvd|hwy|dr|rd|'
                                                                          || 'ct|ter|pl|ln|cir|way|pkwy|street|avenue|boulevard|highway|drive|road|court|terrace|place|lane|circle|parkway)\M)'
                                                                          || '|(?<=[[:alpha:]] )y(?= [[:alpha:]]{2})', 'g')) >= 3
                       and (   lower(p) ~ ('\m(con|sin|para|por|en|un|una|que)\M(?!-)(?! route\M)'
                                           || '|(?<!#[1-8] |/0 |-[0-9]{3,4} |\m(xhh[wn]|xhwn|th[hw]n|thh?w|use|rh[hw])-2 |[0-9]-[0-9/]{1,4}-[0-9]{1,4} |\m[1-8] awg |/[0-9] awg |\mkcmil |\mmcm |[#/])\mal\M(?!-)(?! ?[#/])'
                                           || '|(?<!#[1-8] |/0 |-[0-9]{3,4} |\m(xhh[wn]|xhwn|th[hw]n|thh?w|use|rh[hw])-2 |[0-9]-[0-9/]{1,4}-[0-9]{1,4} |[#/]|\mal )\mse\M(?!-)(?! ?[0-9#/])(?! ([[:alnum:]]+ ){0,2}(st|ave|blvd|hwy|dr|rd|'
                                           || 'ct|ter|pl|ln|cir|way|pkwy|street|avenue|boulevard|highway|drive|road|court|terrace|place|lane|circle|parkway)\M)')
                            or lower(p) ~ ('\m(el|la|los|las|del|de)( (el|la|los|las))? (sala|cocina|casa|garage|garaje|baño|cuartos?|piscina|'
                                           || 'lanai|oficina|pasillo|comedor|closet|ático|atico|panel|bomba|nevera|secadora|lavadora|calentador|'
                                           || 'breakers?|outlets?|meter|switch|cables?)\M'))
                       and lower(p) !~ ('\m(job|bill to|ship to|customer|attn|hi|hello|dear|restaurant|bakery|grill|lounge|boutique|shop|store|'
                                        || 'salon|llc|inc|corp|apartments|apts|condos?|hoa|church|market|supermarket|daycare|school|motel|'
                                        || 'showroom|warehouse|steakhouse|realty|properties|holdings|group|studio|clinic)\M')
                       and lower(p) !~ ('\m(the|and|for|with|at|of|to|from|by|on|in|is|are|your|our|please|thanks?|invoice|attached|new|'
                                        || 'install|installed|replace|replaced|repair|upgrade|circuits?|lighting)\M'))
                   or lower(p) ~ ('(?<!\m(mr|mrs|ms|dr)\.?[[:space:]\u00a0\u2007\u202f\ufeff]+)\m(gracias|saludos?|por favor|aqu[ií]|av[ií]s[oó]|avisamos|cambie|instale|conecte|'
                                  || 'reconecte|arregle|coloque|quemad[oa]s?)\M(?:(?![''’])(?!\s*[[:alnum:]])| (el|la|los|las|del|de|con|sin|'
                                  || 'para|por|al|en|un|una|que|se|sra?|srta|sres|dra?|don|doña|y|a|le|les|lo|su|sus|mi|cuando|si|ma[ñn]ana|'
                                  || 'hoy|ya|no|muchas|señora?)\M)'))))
    from (select regexp_replace(regexp_replace(p, '(https?://|\mwww[.])[^[:space:]]+', ' ', 'gi'),
                                '[^[:space:]]+@[[:alnum:]-]+([.][[:alnum:]-]+)*[.][[:alpha:]][[:alnum:]-]*', ' ', 'g') as p) sin_correos
$$;
revoke execute on function public.fn_emision_parece_espanol(text) from public, anon, service_role;
grant  execute on function public.fn_emision_parece_espanol(text) to authenticated;
comment on function public.fn_emision_parece_espanol(text) is 'c11: si un texto parece español (¿ o ¡, una palabra de obra o de cobro en español —pago, único, completar, movilización, instalar, reparación, medidor, interruptor, calentador…—, lo que se escribe a mano en T&M —cambié, instalé, puse, se cambió, tiramos, instalaron, falta, quemado, receptáculo…—, una palabra de correo —gracias, saludos, «por favor», aquí, aviso, confirme, recibido, usted…—, una unidad —horas, piezas, «50 pies», «2 dias»…—, «taller de…», «la luz», «Luz exterior», «N de M», la «y» suelta delante de una palabra en minúscula —no la inglesa de «in y configuration», «model y charger», «4-wire y …» o «Three-phase y …»—, o tres palabras sueltas del español, en minúscula o con mayúscula al empezar una frase —no la «Y» de una lista—; en un texto todo en MAYÚSCULAS o en Title Case, sobre el texto en minúscula, si una no puede ser de un nombre —con, para, en, que, se… o «el/la/de» delante de una palabra de la casa; «al» y «se» detrás de un calibre de aluminio o del aislante «-2» de un conductor, y «se» delante de una cifra o de una calle, no: «#4/0 AL», «2/0 AL SE», «#4 AWG AL», «3-350 AL», «4/0 XHHW-2 AL», «4500 SE 1ST AVE»; «EL BREAKER DE 20 SE DISPARA» o, con la medida de un cable NM o de un breaker, «TIRAR 12/2 AL OUTLET DE LA COCINA» y «EL BREAKER DE 20/2 SE DISPARA» sí— y no hay una palabra inglesa de factura ni de un negocio —the, for, at, new, install, upgrade, circuit…; Job, Attn, Hi, LLC, Restaurant…—, y las de un correo solas o delante de una palabra española: «EL PANEL DE LA CASA», «GRACIAS DON PEDRO»). Los nombres no cuentan: una tilde sola (José, Peña), «de»/«del» con su artículo delante de un nombre y la palabra con mayúscula al empezar una frase delante de un nombre (María del Carmen de la Rosa, Plaza de la Cruz, El Palacio de los Jugos, Con Edison; Sra., Don o las palabras de la casa que en T&M van con mayúscula —Sala, Cocina, Casa, Panel, Breaker…— no son un nombre: «El Panel de la Casa» sí cuenta; y si al nombre le sigue «de la» y una minúscula, tampoco: «El Fan de la sala no prende»), «Luz» de nombre de clienta, «Casa», «Tienda», «Edificio», «Cocina», «Nueva» o «Atico» con mayúscula delante de un nombre, los apellidos Paredes, Cámara, Viejo o Dias, «La Caja China», ni «taller», «pies», «pared» o «comercial-grade» del inglés, ni «techo», «nuevo», «cocina»… seguidos de un guion (techo-bloc, Nueva-Tech; «16 horas-hombre» o «sala-comedor» sí cuentan), ni «Quemado» o «Cambie» detrás de Mr., Mrs., Ms. o Dr. —con cualquier blanco, también el duro— o delante de un nombre; ni las direcciones de correo (con un dominio con punto) ni las web, que se quitan antes de mirar. Una ayuda para que lo que ve el cliente vaya en inglés; no una garantía. La usan el borrador (fn_emision_revisar: las líneas y sus unidades, las notas, los ajustes y el nombre de la obra) y la pantalla, para el asunto y el mensaje del correo.';

-- A quién se le factura una obra: al contratista si la obra es por contrato
-- con él (como decide hoy la función qb); si no, al cliente. Lee contratistas
-- si existe (es de otra parte de la app).
-- (5-dic, paquete A de C-P3) LO QUE NO ES UN DATO CUENTA COMO VACÍO. Una
-- obra creada sin datos guarda «Por confirmar» en el cliente y en la
-- dirección, y «Por definir» en la referencia (js/app.js, al crearla), y la
-- app los trata como vacíos (js/app.js, alcVacio: «"Por confirmar", "TBD",
-- "pendiente" no son datos»). Aquí pasaban tal cual a la factura: «Bill to:
-- Por confirmar», sin ningún aviso. Ahora, con LA MISMA LISTA que la app
-- (por confirmar, por definir, por decidir, TBD, TBC, TBA, pendiente,
-- pending, to be confirmed/determined/decided/announced, N/A, NA, none,
-- unknown, guiones, interrogaciones, un [hueco] o <hueco> entre corchetes,
-- ___, ..., xxx; sin distinguir mayúsculas), un dato así no se pasa: sin el
-- nombre, el borrador frena con falta_cliente. La misma lista está en
-- fn_emision_contenido (la dirección y la referencia de la obra, y lo que
-- se escribió a mano en el borrador) y en fn_emision_revisar (el nombre).
create or replace function public.fn_emision_destinatario(p_proyecto text) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  v_pr  jsonb;
  v_gc  jsonb;
  v_con boolean;
  -- (lo que no es un dato: la lista de js/app.js, alcVacio)
  c_hueco constant text := '^(por confirmar|por definir|por decidir|tbd|tbc|tba|pendiente|pending|'
                           || 'to be (confirmed|determined|decided|announced)|n/a|na|none|unknown|-+|\?+|\[[^]]*\]|<[^>]*>|_{3,}|\.{3,}|x{3,})$';
begin
  if not fn_emision_ve() then
    return '{}'::jsonb;
  end if;
  select to_jsonb(p) into v_pr from proyectos p where p.id = p_proyecto;
  if v_pr is null then
    return '{}'::jsonb;
  end if;
  v_con := coalesce(v_pr->>'contratista_modo', '') = 'contrato';
  if v_con and nullif(v_pr->>'contratista_id', '') is not null and to_regclass('public.contratistas') is not null then
    execute 'select to_jsonb(c) from public.contratistas c where c.id::text = $1' into v_gc using v_pr->>'contratista_id';
  end if;
  return jsonb_build_object(
    'a_contratista', v_con,
    'cliente', (select coalesce(jsonb_object_agg(e.key, btrim(e.value #>> '{}')), '{}'::jsonb)
                  from jsonb_each(jsonb_strip_nulls(jsonb_build_object(
                         'nombre',    nullif(btrim(case when v_gc is not null then v_gc->>'nombre' else v_pr->>'cliente' end), ''),
                         -- (la persona de esta obra; si no hay, o no es un dato, la del contratista)
                         'atencion',  case when v_gc is not null
                                           then case when btrim(coalesce(v_pr->>'contratista_contacto', '')) <> ''
                                                          and btrim(v_pr->>'contratista_contacto') !~* c_hueco
                                                     then btrim(v_pr->>'contratista_contacto')
                                                     else nullif(btrim(v_gc->>'contacto'), '') end end,
                         'direccion', case when v_gc is null then nullif(btrim(v_pr->>'direccion'), '') end,
                         'correo',    nullif(btrim(case when v_gc is not null then v_gc->>'email' else v_pr->>'cliente_email' end), '')))) e
                 where btrim(e.value #>> '{}') !~* c_hueco));
end $$;
revoke execute on function public.fn_emision_destinatario(text) from public, anon, service_role;
grant  execute on function public.fn_emision_destinatario(text) to authenticated;
comment on function public.fn_emision_destinatario(text) is 'c11: a quién se le factura una obra: {a_contratista, cliente: {nombre, atencion, direccion, correo}}: el contratista si la obra es por contrato con él; si no, el cliente de la obra. Lo que no es un dato («Por confirmar», «Por definir», «TBD», «pendiente»…: la lista de js/app.js) cuenta como vacío y no se pasa.';

-- EL CONTENIDO: el documento entero como lo recibe el cliente. Para un
-- borrador es la vista previa (sin número: p_numero nulo); al emitir es lo
-- que se congela. p_factura: la fila de facturas de este documento si ya
-- está en el libro (para no contar dos veces lo suyo). Los montos van como
-- texto de dos decimales: la pantalla los pinta, no los suma.
--   contrato: el de finanzas_proyecto ese día, lo facturado antes en la obra
--     (las facturas emitidas y sin anular), esta, y el % con esta.
--   totales.retenido_a_la_fecha: lo que el libro tiene en la retención por
--     cobrar de las facturas de la obra, con esta.
--   (5-dic, paquete A de C-P3) hito.titulo: lo que el PDF y la vista previa
--     escriben en el recuadro de la obra («Milestone: …»). Es LA
--     DESCRIPCIÓN DE LA LÍNEA DEL HITO —la que se deja en inglés en el
--     borrador y la que mira el aviso del idioma—, NO el título de la ficha:
--     la app arma esos títulos en español («Milestone 3 — 20% depósito
--     final», «Pago único al completar») y antes salían tal cual aunque la
--     línea se hubiera escrito en inglés. El título de la ficha no va en el
--     contenido.
--   Y lo que no es un dato («Por confirmar», «Por definir», «TBD»…: la lista
--     de fn_emision_destinatario, la de js/app.js) no se imprime: ni en la
--     dirección ni en la referencia de la obra, ni en a quién se factura.
create or replace function public.fn_emision_contenido(p_documento uuid, p_numero text, p_fecha date, p_factura bigint)
returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  d        emision_documentos;
  cfg      emision_config;
  v_pr     jsonb;
  v_h      jsonb;
  v_lin    jsonb;
  v_ret    numeric;
  v_antes  numeric;
  v_n      int;
  v_con    numeric;
  v_ach    boolean;
  v_fecha  date := coalesce(p_fecha, fn_fecha_miami(now()));
  v_cli    jsonb;
  -- (lo que no es un dato: la lista de js/app.js, alcVacio; la misma de fn_emision_destinatario)
  c_hueco constant text := '^(por confirmar|por definir|por decidir|tbd|tbc|tba|pendiente|pending|'
                           || 'to be (confirmed|determined|decided|announced)|n/a|na|none|unknown|-+|\?+|\[[^]]*\]|<[^>]*>|_{3,}|\.{3,}|x{3,})$';
begin
  if not fn_emision_ve() then
    return null;
  end if;
  select * into d from emision_documentos where id = p_documento;
  if not found then
    return null;
  end if;
  select * into cfg from emision_config where id = 1;
  v_ach := cfg.ach and d.forma <> 'retencion' and to_regclass('public.stripe_enlaces') is not null;
  select to_jsonb(p) into v_pr from proyectos p where p.id = d.proyecto_id;
  if d.hito_id is not null then
    -- (el «Milestone» del recuadro de la obra: la descripción de la línea del hito, no el título de la ficha)
    select jsonb_build_object('id', x.id,
                              'titulo', (select nullif(btrim(l.descripcion), '') from emision_lineas l
                                          where l.documento_id = d.id and l.tipo = 'hito' order by l.n limit 1),
                              'es_deposito', coalesce(x.es_deposito, false)) into v_h
      from hitos x where x.id = d.hito_id;
  end if;
  -- a quién se factura, sin lo que no es un dato (lo escrito a mano en el borrador, o lo guardado antes de esta revisión)
  select coalesce(jsonb_object_agg(e.key, e.value), '{}'::jsonb) into v_cli
    from jsonb_each(coalesce(d.cliente, '{}'::jsonb)) e
   where jsonb_typeof(e.value) <> 'string' or btrim(e.value #>> '{}') !~* c_hueco;
  select coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
           'n', l.n, 'tipo', l.tipo, 'descripcion', l.descripcion, 'detalle', l.detalle,
           'cantidad', trim_scale(l.cantidad)::text, 'unidad', l.unidad,
           'precio', case when scale(l.precio) <= 2 then round(l.precio, 2)::text else trim_scale(l.precio)::text end,
           'importe', l.importe::text, 'ref', l.ref)) order by l.n), '[]'::jsonb)
    into v_lin
    from emision_lineas l where l.documento_id = d.id;
  -- lo retenido de la obra en el libro (con esta factura, esté ya o no)
  select coalesce(sum(l.monto), 0) into v_ret
    from asiento_lineas l
    join facturas f on l.partida_tabla = 'facturas' and l.partida_id = f.id::text
   where f.proyecto_id = d.proyecto_id and l.cuenta = fn_emision_cuenta('retencion_cxc');
  if p_factura is null and d.forma <> 'retencion' then
    v_ret := v_ret + d.retencion;
  end if;
  -- lo facturado antes en la obra, y el contrato de hoy
  select coalesce(sum(round(f.monto, 2)), 0), count(*) into v_antes, v_n
    from facturas f
   where f.proyecto_id = d.proyecto_id and f.estado = 'emitida' and (p_factura is null or f.id <> p_factura);
  select round(fp.contrato, 2) into v_con from finanzas_proyecto fp where fp.proyecto_id = d.proyecto_id;
  return jsonb_strip_nulls(jsonb_build_object(
    'v', 1,
    'forma', d.forma,
    'numero', p_numero,
    'fecha', v_fecha,
    'vence', v_fecha + cfg.terminos_dias,
    'terminos', jsonb_build_object('dias', cfg.terminos_dias,
                                   'etiqueta', case when cfg.terminos_dias = 0 then 'Due on receipt' else 'Net ' || cfg.terminos_dias end,
                                   'texto', nullif(btrim(cfg.terminos_texto), '')),
    'empresa', cfg.empresa,
    'cliente', v_cli,
    'a_contratista', d.a_contratista,
    'obra', jsonb_build_object('id', d.proyecto_id, 'nombre', v_pr->>'nombre',
                               'direccion', case when btrim(v_pr->>'direccion') !~* c_hueco then nullif(btrim(v_pr->>'direccion'), '') end,
                               'ref', case when btrim(v_pr->>'ref') !~* c_hueco then nullif(btrim(v_pr->>'ref'), '') end),
    'hito', v_h,
    'ordinal', case when d.forma <> 'retencion' then v_n + 1 end,
    'lineas', v_lin,
    'totales', jsonb_build_object('subtotal', d.monto::text, 'retencion_pct', trim_scale(d.retencion_pct)::text,
                                  'retencion', d.retencion::text, 'a_pagar', d.a_pagar::text,
                                  'retenido_a_la_fecha', v_ret::numeric(14,2)::text),
    'contrato', case when coalesce(v_con, 0) > 0
                     then jsonb_build_object(
                            'monto', v_con::text,
                            'facturado_antes', v_antes::numeric(14,2)::text,
                            'esta', (case when d.forma = 'retencion' then 0 else d.monto end)::numeric(14,2)::text,
                            'facturado_con_esta', (v_antes + case when d.forma = 'retencion' then 0 else d.monto end)::numeric(14,2)::text,
                            'pct', round((v_antes + case when d.forma = 'retencion' then 0 else d.monto end) * 100 / v_con, 1)::text) end,
    'como_pagar', nullif(btrim(cfg.como_pagar), ''),
    -- (el pago en línea: solo por cuenta de banco; la tarjeta no se le ofrece al cliente. «texto» es lo que la factura le
    -- dice, en inglés, cuando hay pago en línea)
    'pago_en_linea', jsonb_build_object('ach', v_ach, 'tarjeta', false,
                                        'texto', case when v_ach then 'Online payment is by bank account (ACH) only.' end),
    -- (la factura de la retención no es una factura del libro: lo que el cliente cita al pagar son los números de las
    -- facturas cuya retención reclama)
    'referencias', case when d.forma = 'retencion'
                        then (select jsonb_agg(l.ref->>'numero' order by l.n)
                                from emision_lineas l where l.documento_id = d.id and l.ref->>'numero' is not null) end,
    'notas', d.notas));
end $$;
revoke execute on function public.fn_emision_contenido(uuid, text, date, bigint) from public, anon, service_role;
grant  execute on function public.fn_emision_contenido(uuid, text, date, bigint) to authenticated;
comment on function public.fn_emision_contenido(uuid, text, date, bigint) is 'c11: el documento entero como lo recibe el cliente: {v, forma, numero, fecha, vence, terminos, empresa, cliente, a_contratista, obra, hito: {id, titulo (la descripción de la línea del hito: lo que sale como «Milestone»; no el título de la ficha), es_deposito}, ordinal, lineas, totales, contrato, como_pagar, pago_en_linea: {ach, tarjeta: false, texto}, referencias (la de la retención), notas}, con los montos como texto de dos decimales; lo que no es un dato («Por confirmar», «Por definir», «TBD»…) no va. Para un borrador es la vista previa (sin número); al emitir es lo que se congela. Solo lee.';

-- ---------------------------------------------------------------------
-- 5. EL BORRADOR: lo que lo frena o lo avisa, su huella («visto»), el
--    contenido que tendría emitido, el documento entero para la pantalla, y
--    crearlo, cambiarlo, refrescarlo y tirarlo.
-- ---------------------------------------------------------------------
-- LO QUE HAY QUE MIRAR ANTES DE EMITIR un borrador: una lista de {codigo,
-- texto, frena}. «frena» = con eso no se emite. Los códigos que acaban en
-- «_cambio» dicen que algo de fuera cambió desde que se armó el borrador
-- (el hito, el contrato, la retención, a quién se factura la obra): se
-- refresca y se vuelve a mirar.
-- La leen la pantalla (fn_emision_documento) y la emisión.
create or replace function public.fn_emision_revisar(p_documento uuid) returns jsonb
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  d      emision_documentos;
  cfg    emision_config;
  pr     proyectos;
  h      hitos;
  v      jsonb := '[]'::jsonb;
  v_hoy  date := fn_fecha_miami(now());
  v_tipo text;
  v_m    mapeo_tipo_proyecto;
  v_x    numeric;
  v_y    numeric;
  v_n    int;
  v_txt  text;
  v_ret  jsonb;
  v_dest jsonb;
  v_viva boolean := false;
  v_uni  text;
  -- (lo que no es un dato: la lista de js/app.js, alcVacio; la misma de fn_emision_destinatario)
  c_hueco constant text := '^(por confirmar|por definir|por decidir|tbd|tbc|tba|pendiente|pending|'
                           || 'to be (confirmed|determined|decided|announced)|n/a|na|none|unknown|-+|\?+|\[[^]]*\]|<[^>]*>|_{3,}|\.{3,}|x{3,})$';
begin
  select * into d from emision_documentos where id = p_documento;
  if not found or d.estado <> 'borrador' then
    return v;
  end if;
  select * into cfg from emision_config where id = 1;

  -- El corte
  if v_hoy < cfg.corte then
    v := v || jsonb_build_array(jsonb_build_object('codigo', 'antes_del_corte', 'frena', true, 'texto',
      format('Todavía no se factura por la app: hasta el %s las facturas salen por QuickBooks (el 🧾 de siempre). Este borrador se '
             'queda guardado para probar; se podrá emitir desde el %s.', fn_emision_dia(cfg.corte - 1), fn_emision_dia(cfg.corte))));
  end if;
  -- Lo que la factura tiene que llevar de la casa
  if coalesce(btrim(cfg.empresa->>'nombre'), '') = '' then
    v := v || jsonb_build_array(jsonb_build_object('codigo', 'falta_empresa', 'frena', true, 'texto',
      'Faltan los datos de la empresa (por lo menos el nombre) en los ajustes de facturación: sin ellos la factura saldría sin '
      'membrete.'));
  end if;
  if btrim(cfg.como_pagar) = '' then
    v := v || jsonb_build_array(jsonb_build_object('codigo', 'falta_como_pagar', 'frena', true, 'texto',
      'Falta el texto «How to pay» en los ajustes de facturación: la factura tiene que decirle al cliente cómo pagar.'));
  end if;
  if coalesce(btrim(d.cliente->>'nombre'), '') = '' then
    v := v || jsonb_build_array(jsonb_build_object('codigo', 'falta_cliente', 'frena', true, 'texto',
      'Falta a quién se le factura (el nombre del cliente o del contratista): ponlo en el borrador o en la obra.'));
  elsif btrim(d.cliente->>'nombre') ~* c_hueco then
    -- (5-dic, paquete A de C-P3) «Por confirmar», «TBD»… no es un nombre: la lista de fn_emision_destinatario (la de
    -- js/app.js). Un borrador de antes de esta revisión lo puede tener guardado; uno nuevo ya no lo toma de la obra.
    v := v || jsonb_build_array(jsonb_build_object('codigo', 'falta_cliente', 'frena', true, 'texto',
      format('A quién se le factura dice «%s», y eso no es un nombre: ponlo en la obra y toca «Tomar el de la obra», o '
             'escríbelo en el borrador (Cambiar).', btrim(d.cliente->>'nombre'))));
  end if;
  -- La obra
  select * into pr from proyectos where id = d.proyecto_id;
  if not found then
    return v || jsonb_build_array(jsonb_build_object('codigo', 'sin_obra', 'frena', true, 'texto',
      'La obra de este borrador ya no existe: descártalo.'));
  end if;
  if pr.estado in ('completado', 'no_aprobado') then
    v := v || jsonb_build_array(jsonb_build_object('codigo', 'obra_cerrada', 'frena', false, 'texto',
      format('La obra «%s» está %s: se puede facturar igual; solo mira que sea lo que quieres.', pr.nombre,
             case pr.estado when 'completado' then 'terminada' else 'marcada como no aprobada' end)));
  end if;
  -- (5-dic, retoques) EL NOMBRE DE LA OBRA sale en la factura (el recuadro Project) y en la primera frase del correo («… for
  -- <obra>»), y las obras se nombran en español. Es un nombre propio y puede quedarse así: se dice y NO frena.
  -- (5-dic, segunda vuelta) Además del detector, las palabras con que empieza el nombre de un sitio en español, con mayúscula
  -- («Taller Ruiz», «Casa del Lago», «Tienda Doral», «Edificio Brickell», «Restaurante El Sabor»): el detector ya no las cuenta
  -- solas —«taller» también es inglés, y «Casa», «Tienda» o «Edificio» con mayúscula son un nombre propio en una línea en inglés,
  -- donde el aviso frena—, y aquí no frena. (Tras revisar la segunda vuelta) también «Cocina …» y «Comedor …» («Cocina Gómez»),
  -- que el detector ya no cuenta con mayúscula («Cocina 305» es un restaurante).
  if fn_emision_parece_espanol(pr.nombre)
     or pr.nombre ~ '\m(Taller|Casa|Tienda|Edificio|Restaurante|Escuela|Iglesia|Bodega|Colegio|Finca|Cocina|Comedor) [[:alpha:]]' then
    v := v || jsonb_build_array(jsonb_build_object('codigo', 'obra_en_espanol', 'frena', false, 'texto',
      format('El nombre de la obra («%s») parece español, y el cliente lo lee: sale en la factura (Project) y en la primera frase del '
             'correo («… for %s»). Es un nombre propio y puede quedarse así; si prefieres que lo lea en inglés, cámbiale el nombre a '
             'la obra antes de emitir.', pr.nombre, pr.nombre)));
  end if;
  -- A quién se factura, según la obra HOY: si la obra cambió de destinatario
  -- (del cliente al contratista, o al revés) desde que se armó el borrador,
  -- se refresca; si solo difieren los datos (Edgar los escribió, o cambiaron
  -- en la obra), se dice y se deja.
  v_dest := fn_emision_destinatario(d.proyecto_id);
  if coalesce((v_dest->>'a_contratista')::boolean, false) is distinct from d.a_contratista then
    v := v || jsonb_build_array(jsonb_build_object('codigo', 'destinatario_cambio', 'frena', true, 'texto',
      format('La obra «%s» ahora se factura %s y este borrador se armó para facturarle %s: refresca el borrador y vuelve a mirarlo.',
             pr.nombre, case when d.a_contratista then 'al cliente' else 'al contratista' end,
             case when d.a_contratista then 'al contratista' else 'al cliente' end)));
  elsif d.cliente is distinct from coalesce(v_dest->'cliente', '{}'::jsonb) then
    v := v || jsonb_build_array(jsonb_build_object('codigo', 'cliente_distinto', 'frena', false, 'texto',
      format('A quién se factura en este borrador (%s) no es lo que tiene la obra ahora (%s): si lo escribiste así a propósito, está '
             'bien; si no, vuelve al de la obra.',
             coalesce(nullif(concat_ws(' · ', d.cliente->>'nombre', d.cliente->>'atencion', d.cliente->>'correo'), ''), 'sin datos'),
             coalesce(nullif(concat_ws(' · ', v_dest->'cliente'->>'nombre', v_dest->'cliente'->>'atencion',
                                       v_dest->'cliente'->>'correo'), ''), 'sin datos'))));
  end if;
  -- El ingreso de su tipo de obra (lo decide c3): sin regla confirmada, el
  -- libro no aceptaría la factura. Se dice antes de gastar nada.
  if d.forma <> 'retencion' then
    v_tipo := nullif(lower(btrim(regexp_replace(coalesce(pr.tipo, ''), '[[:space:]]+', ' ', 'g'))), '');
    select * into v_m from mapeo_tipo_proyecto m where m.tipo = v_tipo;
    if v_tipo is null or v_m.tipo is null then
      v := v || jsonb_build_array(jsonb_build_object('codigo', 'sin_ingreso', 'frena', true, 'texto',
        format('La obra «%s» %s: el libro no sabría a qué ingreso va esta factura. Ponle su tipo a la obra o dale su cuenta en '
               'Contabilidad antes de emitir.', pr.nombre,
               case when v_tipo is null then 'no tiene tipo (residencial, comercial o servicio)'
                    else format('es de tipo «%s» y ese tipo no tiene cuenta de ingreso', pr.tipo) end)));
    elsif v_m.confirmado_el is null then
      v := v || jsonb_build_array(jsonb_build_object('codigo', 'ingreso_sin_confirmar', 'frena', true, 'texto',
        format('La regla de ingreso del tipo de obra «%s» (va a la cuenta %s) está sin confirmar: el libro no aceptaría la factura. '
               'Confírmala en Contabilidad y vuelve a emitir.', v_m.tipo, v_m.cuenta)));
    end if;
  end if;
  -- Las líneas y el monto
  select count(*) into v_n from emision_lineas l where l.documento_id = d.id;
  if v_n = 0 or d.monto <= 0 then
    v := v || jsonb_build_array(jsonb_build_object('codigo', 'sin_monto', 'frena', true, 'texto',
      'El borrador no tiene líneas o suma cero: una factura tiene que sumar más de cero.'));
  end if;
  -- Por su forma
  if d.forma = 'hito' then
    select * into h from hitos where id = d.hito_id;
    if not found or h.proyecto_id is distinct from d.proyecto_id then
      v := v || jsonb_build_array(jsonb_build_object('codigo', 'hito_borrado', 'frena', true, 'texto',
        'El hito de este borrador ya no existe (o cambió de obra): descarta el borrador.'));
    else
      if h.estado = 'cobrado' then
        v := v || jsonb_build_array(jsonb_build_object('codigo', 'hito_cobrado', 'frena', true, 'texto',
          format('El hito «%s» ya está marcado como cobrado: no se factura otra vez. Si de verdad hay que facturarlo, ponlo antes en '
                 'pendiente (la ficha no tiene botón para eso: avisa y se hace).', h.titulo)));
      end if;
      -- (la factura viva de ese hito, la sepa quien la sepa: la fila de facturas o el documento que salió de aquí)
      select format('%s del %s', x.num, fn_emision_dia(x.fecha)) into v_txt
        from fn_emision_factura_de_hito(d.hito_id) x order by x.factura_id limit 1;
      v_viva := v_txt is not null;
      if v_viva then
        v := v || jsonb_build_array(jsonb_build_object('codigo', 'hito_facturado', 'frena', true, 'texto',
          format('El hito «%s» ya se facturó: factura %s. No se hace otra; si aquella está mal, se anula con su nota de crédito.',
                 h.titulo, v_txt)));
      elsif h.estado = 'facturado' then
        -- (la ficha lo tiene como FACTURADO y aquí no hay ninguna factura viva suya. Solo se factura un hito pendiente, como
        -- en la app; se dice POR QUÉ está así y qué hacer —el mismo texto que da fn_emision_borrador—:
        --  · una factura de la app de este hito está anulada en el libro y aquí sigue sin cerrar (se anuló desde
        --    Contabilidad): se cierra aquí, y el hito vuelve a pendiente;
        --  · una factura anulada —de fuera, de QuickBooks, o de la app y ya cerrada— todavía apunta a este hito: la ficha
        --    se quedó como estaba cuando se anuló; el hito tiene que volver a pendiente y la ficha no tiene botón para eso;
        --  · ninguna de las dos: se facturó fuera de la app —QuickBooks a mano— o su factura se anotó sin su hito.)
        select string_agg(ed.numero || coalesce(' (nota de crédito ' || n.numero || ')', ''), ', ' order by ed.numero), count(*)
          into v_txt, v_n
          from emision_documentos ed
          join facturas f on f.id = ed.factura_id
          left join notas_credito n on n.anula_a = f.id
         where ed.hito_id = d.hito_id and ed.forma = 'hito' and ed.estado = 'emitida' and ed.anulado_el is null and f.estado = 'anulada';
        if v_txt is not null then
          v_txt := format('El hito «%s» sigue marcado como facturado en la ficha de la obra porque %s en el libro y aquí %s sin '
                          'cerrar. Hay que cerrar esa anulación aquí (Facturación → la factura → Anular; si ya sale anulada y no '
                          'ofrece el botón, avisa y se hace): el hito vuelve a pendiente y entonces se hace la buena.', h.titulo,
                          case when v_n = 1 then 'su factura ' || v_txt || ' está anulada' else 'sus facturas ' || v_txt || ' están anuladas' end,
                          case when v_n = 1 then 'sigue' else 'siguen' end);
        else
          select string_agg(format('%s del %s%s', f.num, fn_emision_dia(f.fecha), coalesce(' (nota de crédito ' || n.numero || ')', '')),
                            ', ' order by f.id), count(*)
            into v_txt, v_n
            from facturas f
            left join notas_credito n on n.anula_a = f.id
           where f.hito_id = d.hito_id and f.estado = 'anulada';
          v_txt := case
            when v_txt is not null
              then format('El hito «%s» sigue marcado como facturado en la ficha de la obra y %s: hoy no tiene ninguna factura viva. Si '
                          'no se volvió a facturar por otro lado (en QuickBooks), está sin facturar: para hacer aquí la buena, el hito '
                          'tiene que volver antes a pendiente (la ficha no tiene botón para eso: avisa y se hace).', h.titulo,
                          case when v_n = 1 then 'su factura ' || v_txt || ' está anulada' else 'sus facturas ' || v_txt || ' están anuladas' end)
            else format('El hito «%s» ya está marcado como facturado en la ficha de la obra y aquí no hay ninguna factura suya (¿se '
                        'facturó en QuickBooks, o su factura se anotó sin su hito?): no se factura otra vez. Si de verdad falta '
                        'facturarlo, ponlo antes en pendiente (la ficha no tiene botón para eso: avisa y se hace).', h.titulo) end;
        end if;
        v := v || jsonb_build_array(jsonb_build_object('codigo', 'hito_marcado_facturado', 'frena', true, 'texto', v_txt));
      end if;
      if round(coalesce(h.monto, 0), 2) is distinct from d.monto or coalesce(h.es_deposito, false) is distinct from d.es_deposito then
        v := v || jsonb_build_array(jsonb_build_object('codigo', 'hito_cambio', 'frena', true, 'texto',
          format('El hito «%s» ahora vale %s y este borrador dice %s: refresca el borrador y vuelve a mirarlo.', h.titulo,
                 fn_emision_usd(round(coalesce(h.monto, 0), 2)), fn_emision_usd(d.monto))));
      end if;
      -- Con esta, lo facturado de la obra pasa de su contrato: avisa y deja (puede faltar una orden de cambio en la ficha).
      select round(fp.contrato, 2) into v_x from finanzas_proyecto fp where fp.proyecto_id = d.proyecto_id;
      select coalesce(sum(round(f.monto, 2)), 0) into v_y from facturas f where f.proyecto_id = d.proyecto_id and f.estado = 'emitida';
      if v_x is not null and v_y + d.monto > v_x then
        v := v || jsonb_build_array(jsonb_build_object('codigo', 'pasa_del_contrato', 'frena', false, 'texto',
          format('Con esta factura lo facturado de la obra (%s) pasa del contrato (%s): mira que este hito no esté ya facturado con otro '
                 'nombre, o que no falte una orden de cambio en el contrato de la obra.', fn_emision_usd(v_y + d.monto), fn_emision_usd(v_x))));
      end if;
      -- Una factura viva de esta obra salió de un hito que después se BORRÓ: este puede ser aquel vuelto a crear.
      select string_agg(format('%s (%s)', ed.numero, fn_emision_usd(ed.monto)), ', ' order by ed.numero) into v_txt
        from emision_documentos ed
        join facturas f on f.id = ed.factura_id
       where ed.proyecto_id = d.proyecto_id and ed.forma = 'hito' and ed.estado = 'emitida' and ed.anulado_el is null
         and f.estado <> 'anulada' and not exists (select 1 from hitos x where x.id = ed.hito_id);
      if v_txt is not null then
        v := v || jsonb_build_array(jsonb_build_object('codigo', 'hito_borrado_facturado', 'frena', false, 'texto',
          format('En esta obra, la factura %s salió de un hito que después se borró. Mira que este hito no sea aquel vuelto a crear: se '
                 'facturaría dos veces. Si lo es, descarta este borrador.', v_txt)));
      end if;
      -- EL HITO YA TUVO UNA FACTURA QUE SE ANULÓ y su fila de facturas todavía lo apunta (la emitió la app o es de fuera, de
      -- QuickBooks): esta la sustituye. Se dice y NO frena: al emitir, la anulada deja de figurar como la factura de este
      -- hito (cabecera, «El hito que se vuelve a facturar»). Solo cuando de verdad la va a sustituir: con una factura VIVA
      -- del hito (ya lo frena «ya se facturó») o con la ficha teniéndolo todavía como facturado (ya lo frena, y nombra la
      -- anulada), «esta la sustituye» sería decir dos cosas a la vez.
      v_txt := null;
      if not v_viva and h.estado is distinct from 'facturado' then
        select string_agg(format('%s del %s%s', f.num, fn_emision_dia(f.fecha), coalesce(' (nota de crédito ' || n.numero || ')', '')),
                          ', ' order by f.id), count(*)
          into v_txt, v_n
          from facturas f
          left join notas_credito n on n.anula_a = f.id
         where f.hito_id = d.hito_id and f.estado = 'anulada';
      end if;
      if v_txt is not null then
        v := v || jsonb_build_array(jsonb_build_object('codigo', 'hito_factura_anulada', 'frena', false, 'texto',
          format('El hito «%s» ya tuvo %s: %s. Esta %s sustituye: al emitirla, %s de figurar como la factura de este hito (en lo '
                 'demás %s) y queda apuntado.', h.titulo,
                 case when v_n = 1 then 'una factura que se anuló' else 'facturas que se anularon' end, v_txt,
                 case when v_n = 1 then 'la' else 'las' end,
                 case when v_n = 1 then 'la anulada deja' else 'las anuladas dejan' end,
                 case when v_n = 1 then 'no cambia: sigue anulada' else 'no cambian: siguen anuladas' end)));
      end if;
    end if;
  elsif d.forma = 'porcentaje' then
    select round(fp.contrato, 2) into v_x from finanzas_proyecto fp where fp.proyecto_id = d.proyecto_id;
    if v_x is distinct from d.base then
      v := v || jsonb_build_array(jsonb_build_object('codigo', 'contrato_cambio', 'frena', true, 'texto',
        format('El contrato de la obra ahora es %s y este borrador se calculó sobre %s: refresca el borrador y vuelve a mirarlo.',
               fn_emision_usd(v_x), fn_emision_usd(d.base))));
    else
      select coalesce(sum(round(f.monto, 2)), 0) into v_y from facturas f where f.proyecto_id = d.proyecto_id and f.estado = 'emitida';
      if v_y + d.monto > v_x then
        v := v || jsonb_build_array(jsonb_build_object('codigo', 'pasa_del_contrato', 'frena', false, 'texto',
          format('Con esta factura lo facturado de la obra (%s) pasa del contrato (%s).', fn_emision_usd(v_y + d.monto),
                 fn_emision_usd(v_x))));
      end if;
    end if;
  elsif d.forma = 'retencion' then
    if exists (select 1 from (select r.factura_id, r.saldo from fn_emision_retenido(d.proyecto_id) r) a
                 full join (select (l.ref->>'factura_id')::bigint as factura_id, l.importe as saldo
                              from emision_lineas l where l.documento_id = d.id) b using (factura_id)
                where a.saldo is distinct from b.saldo) then
      v := v || jsonb_build_array(jsonb_build_object('codigo', 'retencion_cambio', 'frena', true, 'texto',
        'Lo retenido de la obra que falta reclamar ya no es lo que dice este borrador (entró un cobro, o una factura nueva): '
        'refresca el borrador y vuelve a mirarlo.'));
    end if;
  end if;
  if d.forma in ('porcentaje', 'tm')
     and exists (select 1 from hitos x where x.proyecto_id = d.proyecto_id and x.estado = 'pendiente') then
    v := v || jsonb_build_array(jsonb_build_object('codigo', 'obra_con_hitos', 'frena', false, 'texto',
      'Esta obra tiene hitos pendientes de facturar: una factura que no sale de un hito no mueve ninguno.'));
  end if;
  -- La retención de la obra (si el borrador no trae la suya)
  if d.forma <> 'retencion' and d.retencion_origen <> 'borrador' then
    v_ret := fn_emision_retencion_de(d.proyecto_id);
    if (v_ret->>'pct')::numeric is distinct from d.retencion_pct then
      v := v || jsonb_build_array(jsonb_build_object('codigo', 'retencion_cambio', 'frena', true, 'texto',
        format('La retención de la obra ahora es %s %% y este borrador dice %s %%: refresca el borrador y vuelve a mirarlo.',
               trim_scale((v_ret->>'pct')::numeric), trim_scale(d.retencion_pct))));
    end if;
  end if;
  if d.forma <> 'retencion' and d.a_contratista and d.retencion_pct = 0 then
    v := v || jsonb_build_array(jsonb_build_object('codigo', 'contratista_sin_retencion', 'frena', false, 'texto',
      'Es a un contratista y va sin retención: si él retiene un porcentaje, ponlo en la obra antes de emitir.'));
  end if;
  if d.forma = 'hito' and d.es_deposito and d.retencion > 0 then
    v := v || jsonb_build_array(jsonb_build_object('codigo', 'deposito_con_retencion', 'frena', false, 'texto',
      format('Es el depósito y lleva retención (%s %%: se le retienen %s y paga ahora %s). Si del depósito no se retiene, pon en 0 la '
             'retención de este borrador.', trim_scale(d.retencion_pct), fn_emision_usd(d.retencion), fn_emision_usd(d.a_pagar))));
  end if;
  -- El idioma (una ayuda): lo que ve el cliente va en inglés. (5-dic, paquete A de C-P3) La descripción de la línea del hito
  -- es también lo que sale como «Milestone» en el recuadro de la obra (fn_emision_contenido: hito.titulo; antes salía ahí el
  -- título de la ficha, crudo y sin mirar): si parece español, el aviso lo dice, para que se sepa que llega al cliente por
  -- dos sitios. (5-dic, retoques) LA UNIDAD de una línea («8 horas», «2 piezas») sale también, junto a la cantidad (la columna
  -- Qty del PDF): se mira, se nombra y se dice qué poner en inglés.
  select string_agg(distinct '«' || btrim(l.unidad) || '»', ', '), count(distinct btrim(l.unidad)) into v_uni, v_n
    from emision_lineas l
   where l.documento_id = d.id and fn_emision_parece_espanol(l.unidad);
  select string_agg(distinct x.que, ', ') into v_txt
    from (select 'una línea' as que from emision_lineas l
           where l.documento_id = d.id and (fn_emision_parece_espanol(l.descripcion) or fn_emision_parece_espanol(l.detalle))
          union all select case when v_n > 1 then 'las unidades ' else 'la unidad ' end || v_uni where v_uni is not null
          union all select 'las notas' where fn_emision_parece_espanol(d.notas)
          union all select 'el «How to pay»' where fn_emision_parece_espanol(cfg.como_pagar)
          union all select 'los términos' where fn_emision_parece_espanol(cfg.terminos_texto)) x;
  if v_txt is not null then
    v := v || jsonb_build_array(jsonb_build_object('codigo', 'en_espanol', 'frena', true, 'texto',
      format('Parece que hay texto en español (%s) y lo que ve el cliente va en inglés: cámbialo, o confirma que está bien así.%s%s',
             v_txt,
             case when d.forma = 'hito'
                       and exists (select 1 from emision_lineas l
                                    where l.documento_id = d.id and l.tipo = 'hito' and fn_emision_parece_espanol(l.descripcion))
                  then ' La descripción de la línea del hito sale también como «Milestone» en el recuadro de la obra.' else '' end,
             case when v_uni is not null
                  then ' La unidad sale junto a la cantidad («8 hr»): en inglés, hr, ea, ft, day o lot.' else '' end)));
  end if;
  return v;
end $$;
revoke execute on function public.fn_emision_revisar(uuid) from public, anon, service_role;
grant  execute on function public.fn_emision_revisar(uuid) to authenticated;
comment on function public.fn_emision_revisar(uuid) is 'c11: lo que hay que mirar antes de emitir un borrador: una lista de {codigo, texto, frena}: el corte, los datos de la empresa y el «How to pay», a quién se factura («Por confirmar», «TBD»… no es un nombre; y si la obra cambió de destinatario), la regla de ingreso de la obra, que sume, el hito (ya cobrado, ya facturado —por su fila de facturas o por el documento que salió de él—, o marcado como facturado en la ficha sin factura viva aquí: solo se factura un hito pendiente, y si es por una factura que se anuló dice cuál, con su nota de crédito, y qué hacer; cambió; en la obra hay una factura viva de un hito que se borró; está pendiente y ya tuvo una factura que se anuló y todavía lo apunta: se dice, no frena, y al emitir la anulada lo suelta), el contrato (y si con esta factura lo facturado pasa de él), la retención (y si es el depósito y lleva retención), un texto que parece español (también la unidad de una línea; y si es la descripción de la línea del hito, que sale también como «Milestone»), el nombre de la obra si parece español (obra_en_espanol: lo lee el cliente; no frena)… Solo lee.';

-- ---------------------------------------------------------------------
-- 3 · LO QUE QUEDA, comprobado en la base (y lo que enseña el SQL Editor).
-- ---------------------------------------------------------------------
do $$
declare
  v_filas  text[] := '{}';
  v_x      text;
  v_n      int;
  v_m      int;
  v_k      int;
  v_ref    boolean := exists (select 1 from information_schema.columns
                               where table_schema = 'public' and table_name = 'proyectos' and column_name = 'ref');
  v_b      jsonb;
  v_doc    uuid;
  v_a      text;
  v_c      text;
  v_semb   text;
  v_err    text;
  cfg      public.emision_config;
  c_hueco  constant text := '^(por confirmar|por definir|por decidir|tbd|tbc|tba|pendiente|pending|'
                            || 'to be (confirmed|determined|decided|announced)|n/a|na|none|unknown|-+|\?+|\[[^]]*\]|<[^>]*>|_{3,}|\.{3,}|x{3,})$';
  c_esperado constant text[][] := array[
    array['fn_emision_parece_espanol', '8b11548302374f10081121e67a3dd80f'],
    array['fn_emision_destinatario',   'ef00eb932b1a9f6bddb72d678b8d2722'],
    array['fn_emision_contenido',      'da55efe97b77bec559842ceee76f2e71'],
    array['fn_emision_revisar',        'ab8fb960e5e6d8aa3bf14194ce2f3f0d']];
begin
  -- las cuatro, las de hoy; y sus permisos, los de la capa (solo authenticated, que por dentro mira que sea el dueño)
  v_x := null;
  for v_i in 1 .. array_length(c_esperado, 1) loop
    if not exists (select 1 from pg_proc p
                    where p.pronamespace = 'public'::regnamespace and p.proname = c_esperado[v_i][1]
                      and md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) = c_esperado[v_i][2] and not p.prosecdef
                      and has_function_privilege('authenticated', p.oid, 'execute')
                      and not has_function_privilege('anon', p.oid, 'execute')
                      and not has_function_privilege('service_role', p.oid, 'execute')
                      and not has_function_privilege('public', p.oid, 'execute')
                      and coalesce(obj_description(p.oid, 'pg_proc'), '') like 'c11: %') then
      v_x := concat_ws(', ', v_x, c_esperado[v_i][1]);
    end if;
  end loop;
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo de las facturas NO se aplicó, no se tocó nada: no quedaron como deben %s.', v_x);
  end if;
  v_filas := v_filas || case current_setting('mx_cpa.ya', true)
    when 'ya' then 'ok: la facturación de la app ya tenía este arreglo (o la c11-emision.sql de hoy): sus cuatro funciones se volvieron a poner igual, y nada guardado se tocó'
    when 'primera' then 'ok: la facturación de la app tenía la primera versión de este arreglo (sin sus retoques): cambiaron dos de sus funciones (el aviso del español mira la unidad de la línea y el nombre de la obra, y el detector ve lo que se escribe a mano —«Instalar 3 tomacorrientes», «Interruptor de 3 vías», «Cambié el breaker», «Se aprobó el Change Order», «Breaker quemado», «Muchas gracias por su negocio», «Gracias Don Pedro», también en MAYÚSCULAS— y no confunde nombres como «Cocina 305», «María del Carmen de la Rosa» (tampoco en MAYÚSCULAS) o «El Palacio de los Jugos», ni una lista con «Y» como «Permit pulled: Y. …», ni una dirección de correo como «pagos@…», ni una lista de conductores de aluminio («#4/0 AL, … #4 AL GND») o «… 4500 SE 1ST AVE» en MAYÚSCULAS); ninguna tabla, vista ni permiso'
    when 'segunda' then 'ok: la facturación de la app tenía este arreglo sin su segunda vuelta (la versión de los retoques): cambiaron dos de sus funciones (el detector del español ya no confunde «taller», «pies» ni la «y» del inglés —tampoco la de «Three-phase y …»—, ni nombres como «Dias», «Tienda …», «Cocina 305», «Nueva-Tech», «María del Carmen de la Rosa» (tampoco en MAYÚSCULAS) o «El Palacio de los Jugos», ni una lista con «Y» como «Permit pulled: Y. …», ni una dirección de correo como «pagos@…», ni una lista de conductores de aluminio («#4/0 AL, … #4 AL GND») o «… 4500 SE 1ST AVE» en MAYÚSCULAS, y ve lo que se escribe a mano —«Interruptor de 3 vías», «Detector de humo», «Cambié el breaker», «Se aprobó el Change Order», «Breaker quemado», «Muchas gracias por su negocio», «Gracias Don Pedro», también en MAYÚSCULAS—, y el aviso del nombre de la obra mira también «Casa …», «Restaurante …», «Iglesia …», «Escuela …», «Colegio …», «Bodega …» y «Finca …»); ninguna tabla, vista ni permiso'
    else 'ok: la facturación de la app estaba como la dejó su archivo del 12-nov: cambiaron cuatro de sus funciones (lo que no es un dato, el «Milestone», el detector del español, la unidad de la línea y el nombre de la obra); ninguna tabla, vista ni permiso'
    end;
  -- EL DETECTOR, con las frases con que la app escribe los hitos, y con las de la casa en inglés
  select count(*) filter (where not public.fn_emision_parece_espanol(t)) into v_n
    from unnest(array['Pago único al completar', 'Pago unico al completar', 'Milestone 1 — 20% movilización', 'Milestone 2 de 4 — 40%',
                      'Al pasar la inspección final', 'Saldo del alcance base', 'Fase 2 completa', 'Al completar',
                      'Instalar 3 tomacorrientes', 'Medidor nuevo', 'Reparación de luces', 'Milestone 3 — 3% rough y trim', 'horas',
                      'piezas', 'Interruptor de 3 vías', 'Detector de humo', 'Luz exterior', 'Conectar el calentador', '50 pies de cable',
                      'Talleres Ruiz', 'Revisar la luz del pasillo', 'Panel y cable', 'Cámaras del parqueo', 'Caja de paso', 'Hora extra',
                      'Muchas gracias por su negocio', 'Cambié el breaker', 'Breaker quemado', 'Por favor confirme que la recibió',
                      'Labor 8 horas@$95', 'Se aprobó el Change Order', 'Gracias Don Pedro', 'Le aviso cuando esté lista',
                      'El Panel de la Casa', 'Se cambió el Panel de la Casa', 'EL PANEL DE LA CASA', 'SE LA MANDO POR AQUÍ',
                      'MUCHAS GRACIAS POR SU NEGOCIO', 'GRACIAS DON PEDRO', 'CAMBIÉ EL BREAKER', 'BREAKER QUEMADO',
                      'Se Fue La Luz En La Cocina', '16 horas-hombre', 'Sala-comedor: 4 recessed y 2 outlets',
                      'El Fan de la sala no prende', 'El Inspector de la ciudad vino hoy', 'EL BREAKER SE DISPARA CUANDO PRENDEN EL AC',
                      'TIRAR CABLE DE LA CAJA AL PANEL', 'EL BREAKER DE 20 SE DISPARA', 'CABLE DE LA CAJA 1 AL PANEL',
                      'TIRAR 12/2 AL OUTLET DE LA COCINA', 'EL BREAKER DE 20/2 SE DISPARA', 'EL PANEL DEL APTO B-2 SE CALIENTA']) t;
  select count(*) filter (where public.fn_emision_parece_espanol(t)) into v_m
    from unnest(array['Single payment on completion', 'Milestone 1 — 20% mobilization', 'Milestone 2 of 4 — 40%',
                      'On passing the final inspection', 'Balance of the base scope', 'Phase 2 complete',
                      'Supervision and review fee for the permit', 'Please include the invoice number with your payment.',
                      'By bank transfer (ACH or wire): please call us to confirm our bank details before sending; we never change them by email.',
                      'Billed per the signed proposal and any approved change orders. Questions about this invoice: call us or reply to this email.',
                      'Progress billing — 30% of contract amount ($50,000.00)', 'Install 3 receptacles', 'New meter base',
                      'Milestone 3 — 3% rough and trim', 'hr', 'ea', '1/2 in EMT conduit, 3/4" dia', 'Building Y and Z',
                      'Install taller light poles in the parking lot', 'Pies and cakes bakery', 'Panel wired in y configuration',
                      '101 Casa Grande Ave, Coral Gables', 'Service at SW 8th St (Calle Ocho), Miami', 'Bill to: José Peña',
                      'Hello Luz, here is the invoice for the panel upgrade.', 'Luz approved change order #3 on 12/10.',
                      'Scope pared down per owner request', 'Attn: Maria Dias', 'Bill to: Luis Camara',
                      'Install y connector for landscape lights', 'Tienda La Fe — new storefront sign circuit',
                      'Hi Mr. Paredes, attached is the invoice.', 'Customer: Pilar Cámara', 'Zelle: pagos@example.com',
                      'La Caja China - outdoor receptacles', 'Cocina 305 - kitchen hood circuit', 'Job site: 1234 Via Nueva, Coral Gables, FL 33134',
                      'Install comercial-grade receptacles (spec grade)',
                      'Crew en route to 2200 Ponce de Leon Blvd; will de-energize panel at 8 am',
                      'Attn: María del Carmen de la Rosa', 'Hi Mrs. de la Rosa, the invoice for Plaza de la Cruz is attached.',
                      'El Palacio de los Jugos - walk-in cooler circuit', 'Remove and reinstall 6 techo-bloc pavers for conduit trench',
                      'Atico International - warehouse high-bay retrofit', 'Verify 4-wire y feeder rotation',
                      'Permit pulled: Y. Inspection passed: Y. Final walkthrough: Y.', 'Three-phase y feeder to the new panel',
                      'Hi Mr. Cambie, the invoice is attached.', 'Con Edison meter base, 200A', 'ATTN: MARÍA DEL CARMEN DE LA ROSA',
                      'EL PALACIO DE LOS JUGOS - INSTALL NEW 100A SUBPANEL', 'LA FONDA DE LA CASA - KITCHEN PANEL UPGRADE',
                      'Hi Mr. Quemado, the invoice is attached.', 'Pay online at WWW.CASA-NUEVA.EXAMPLE',
                      'El Patio de la Casa Restaurant - patio string lights', 'FEEDER: (3) #4/0 AL, (1) #2/0 AL, (1) #4 AL GND, 2" PVC SCH 40',
                      '4/0 AL SER, 2/0 AL SE, #4 AL GEC', 'DE LA CRUZ RESIDENCE - 4500 SE 1ST AVE',
                      'Hi Mr.' || chr(160) || 'Quemado, invoice attached', '(3) 4/0 AWG AL, (1) 2/0 AWG AL, (1) #4 AWG AL GND',
                      'FEEDER: 3-350 AL, 3-350 AL, 3-250 AL, 1-4/0 AL GND', 'SER CABLE: 2-2-2-4 AL, 4-4-4-6 AL, 6-6-6-6 AL',
                      'FEEDER: (3) 4/0 XHHW-2 AL, (1) 2/0 XHHW-2 AL, (1) #4 XHHW-2 AL GND, 2" PVC SCH 40']) t;
  if v_n > 0 or v_m > 0 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo de las facturas NO se aplicó, no se tocó nada: el detector del español no contestó lo que debía (%s en '
                       'español que no vio, %s en inglés que confundió).', v_n, v_m);
  end if;
  v_filas := v_filas || 'ok: el aviso del español ya ve «Pago único al completar», «Milestone 2 de 4 — 40%», «Instalar 3 tomacorrientes», «Interruptor de 3 vías», «Detector de humo», «Luz exterior», «Cámaras del parqueo», «Caja de paso», «rough y trim», lo de T&M y de un correo —«Cambié el breaker», «Se aprobó el Change Order», «Breaker quemado», «Muchas gracias por su negocio», «Gracias Don Pedro», «Le aviso cuando esté lista», también en MAYÚSCULAS— y las unidades «horas» y «piezas» (antes no), y no confunde el inglés de una factura: los «How to pay» y los términos de la guía, «Install taller light poles», «Pies and cakes bakery», «wired in y configuration», «101 Casa Grande Ave», «Calle Ocho», «Via Nueva», «Luz approved change order #3», «Scope pared down», «Hi Mr. Paredes», «Customer: Pilar Cámara», «La Caja China», «Cocina 305», «techo-bloc», «4-wire y …», «Three-phase y …», «Hi Mr. Cambie», un cliente «José Peña», un correo «pagos@…», «hr», «ea», ni lo que antes sí confundía: «Attn: María del Carmen de la Rosa» —tampoco en MAYÚSCULAS—, «Hi Mrs. de la Rosa, the invoice for Plaza de la Cruz…», «El Palacio de los Jugos», «Permit pulled: Y. Inspection passed: Y. …», una lista de conductores de aluminio («#4/0 AL, … #4 AL GND», «2/0 AL SE») o «… 4500 SE 1ST AVE»'::text;
  select * into cfg from public.emision_config where id = 1;
  v_x := concat_ws(' y ', case when public.fn_emision_parece_espanol(cfg.como_pagar) then 'tu «How to pay»' end,
                          case when public.fn_emision_parece_espanol(cfg.terminos_texto) then 'tus términos' end);
  v_filas := v_filas || case
    when coalesce(btrim(cfg.como_pagar), '') = '' and coalesce(btrim(cfg.terminos_texto), '') = ''
      then 'ok: los ajustes de facturación todavía no tienen el «How to pay» ni los términos: cuando los pongas (en inglés), el aviso los mira con el detector nuevo'
    when v_x = '' then 'ok: tu «How to pay» y tus términos de los ajustes siguen pareciendo inglés con el detector nuevo'
    else format('ok: OJO, con el detector nuevo %s %s español: el borrador lo dirá hasta que lo cambies en Facturas → Ajustes (no frena nada hoy)',
                v_x, case when v_x like '% y %' then 'parecen' else 'parece' end) end;
  -- LAS OBRAS CON «POR CONFIRMAR» (solo se leen: ninguna cambia). Lo que la factura tomaría de cada una ya no lo lleva
  select count(*) filter (where e.h), count(*) filter (where e.nombre) into v_n, v_m
    from (select (btrim(coalesce(x->>'cliente', '')) ~* c_hueco or btrim(coalesce(x->>'direccion', '')) ~* c_hueco
                  or btrim(coalesce(x->>'ref', '')) ~* c_hueco) as h,
                 btrim(coalesce(x->>'cliente', '')) ~* c_hueco as nombre,
                 x->>'id' as id
            from (select to_jsonb(p) as x from public.proyectos p) y) e;
  select count(*) into v_k
    from public.proyectos p
   cross join lateral (select public.fn_emision_destinatario(p.id) as d) z
   where exists (select 1 from jsonb_each_text(coalesce(z.d->'cliente', '{}'::jsonb)) w where btrim(w.value) ~* c_hueco);
  if v_k > 0 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo de las facturas NO se aplicó, no se tocó nada: a quién se factura todavía sale con «Por confirmar» en %s obra(s).', v_k);
  end if;
  v_filas := v_filas || case when v_n = 0
    then 'ok: ninguna obra tiene hoy «Por confirmar» ni «Por definir» en el cliente, la dirección o la referencia; si una lo tiene algún día, no llegará a la factura'
    else format('ok: %s con «Por confirmar» o «Por definir» en el cliente, la dirección o la referencia: eso ya no llega a la factura (no se cambió ninguna obra)%s',
                case when v_n = 1 then '1 obra' else v_n || ' obras' end,
                case when v_m = 0 then ''
                     when v_m = 1 then '. Una lo tiene en el nombre del cliente: su factura frenará hasta que se lo pongas en la obra'
                     else format('. %s lo tienen en el nombre del cliente: sus facturas frenarán hasta que se lo pongas en la obra', v_m) end) end;
  -- LAS OBRAS CON EL NOMBRE EN ESPAÑOL (solo se leen: ninguna cambia). Su nombre sale en la factura y en el correo; el borrador
  -- lo dirá con un aviso que no frena. Las que se pueden facturar (no las terminadas ni las no aprobadas), y hasta tres de ejemplo
  select count(*), string_agg('«' || x.nombre || '»', ', ' order by x.nombre) filter (where x.k <= 3) into v_n, v_x
    from (select p.nombre, row_number() over (order by p.nombre) as k
            from public.proyectos p
           where p.estado not in ('completado', 'no_aprobado')
             and (public.fn_emision_parece_espanol(p.nombre)
                  or p.nombre ~ '\m(Taller|Casa|Tienda|Edificio|Restaurante|Escuela|Iglesia|Bodega|Colegio|Finca|Cocina|Comedor) [[:alpha:]]')) x;
  v_filas := v_filas || case when v_n = 0
    then 'ok: ninguna obra abierta tiene el nombre en español; si una lo tiene algún día, su borrador lo dirá (sin frenar)'
    else format('ok: %s con el nombre en español (%s%s): el nombre sale en la factura y en el correo, y su borrador lo dirá con un aviso que no frena (es un nombre propio: puede quedarse; no se cambió ninguna obra)',
                case when v_n = 1 then '1 obra abierta' else v_n || ' obras abiertas' end, v_x, case when v_n > 3 then '…' else '' end) end;
  select count(*), count(*) filter (where btrim(coalesce(d.cliente->>'nombre', '')) ~* c_hueco) into v_n, v_m
    from public.emision_documentos d where d.estado = 'borrador';
  v_filas := v_filas || case when v_n = 0 then 'ok: no hay borradores de factura abiertos: nada que mirar'
    when v_m = 0 then format('ok: %s abierto(s): ninguno tiene «Por confirmar» como nombre', v_n)
    else format('ok: %s abierto(s); %s con «Por confirmar» como nombre: ahora frena(n) y dice(n) qué hacer («Tomar el de la obra»)', v_n, v_m) end;
  -- CON UNA OBRA DE MENTIRA, creada sin datos (como la crea la app) y con un hito «Pago único al completar»: se deshace al
  -- momento (MXT05). Si la base no deja crearla, se dice y no se para: lo demás ya está comprobado.
  v_semb := null; v_a := null; v_err := null;
  begin
    begin
      insert into public.proyectos (id, tipo, nombre, estado, cliente, direccion)
      values ('zz-arreglo-facturas-a', 'servicio', 'ZZ PRUEBA Oficina del arreglo', 'ejecucion', 'Por confirmar', 'Por confirmar');
      if v_ref then
        execute 'update public.proyectos set ref = ''Por definir'' where id = ''zz-arreglo-facturas-a''';
      end if;
      insert into public.hitos (id, proyecto_id, titulo, condicion, monto, estado, orden, es_deposito) overriding system value
      values (-1205000001, 'zz-arreglo-facturas-a', 'Pago único al completar', 'Al completar el trabajo', 500.00, 'pendiente', 1, false);
    exception when others then
      v_semb := sqlstate || ': ' || left(sqlerrm, 200);
      raise exception using errcode = 'MXT05';
    end;
    v_b := public.fn_emision_borrador(jsonb_build_object('forma', 'hito', 'hito_id', -1205000001));
    v_doc := (v_b->'documento'->>'id')::uuid;
    v_b := public.fn_emision_documento(v_doc);
    v_a := concat_ws(', ',
      case when not exists (select 1 from jsonb_array_elements(v_b->'avisos') x where x->>'codigo' = 'falta_cliente' and (x->>'frena')::boolean)
           then 'no frenó por el nombre' end,
      case when not exists (select 1 from jsonb_array_elements(v_b->'avisos') x
                             where x->>'codigo' = 'en_espanol' and (x->>'frena')::boolean and x->>'texto' like '%«Milestone»%')
           then 'no avisó del español' end,
      case when (v_b->'vista_previa')::text ~ 'Por (confirmar|definir)' then 'la vista previa lleva «Por confirmar»' end,
      case when not exists (select 1 from jsonb_array_elements(v_b->'avisos') x
                             where x->>'codigo' = 'obra_en_espanol' and not (x->>'frena')::boolean
                               and x->>'texto' like '%«ZZ PRUEBA Oficina del arreglo»%')
           then 'no avisó (sin frenar) del nombre de la obra' end);
    v_b := public.fn_emision_borrador(jsonb_build_object('documento', v_doc, 'descripcion', 'Single payment on completion',
                                                         'detalle', 'On completion of the work'));
    v_b := public.fn_emision_documento(v_doc);
    v_a := concat_ws(', ', nullif(v_a, ''),
      case when exists (select 1 from jsonb_array_elements(v_b->'avisos') x where x->>'codigo' = 'en_espanol')
           then 'escrita en inglés siguió el aviso del español' end,
      case when v_b->'vista_previa'->'hito'->>'titulo' is distinct from 'Single payment on completion' or (v_b->'vista_previa')::text like '%Pago único%'
           then 'el «Milestone» no salió de la línea' end);
    -- y una por horas, con la descripción en inglés («taller» es inglés) y la unidad en español: el aviso nombra solo la
    -- unidad; con «hr», nada
    v_b := public.fn_emision_borrador(jsonb_build_object('forma', 'tm', 'proyecto_id', 'zz-arreglo-facturas-a', 'lineas',
             jsonb_build_array(jsonb_build_object('tipo', 'horas', 'descripcion', 'Install taller light poles in the parking lot',
                                                  'cantidad', 8, 'unidad', 'horas', 'precio', 95))));
    v_doc := (v_b->'documento'->>'id')::uuid;
    v_a := concat_ws(', ', nullif(v_a, ''),
      case when not exists (select 1 from jsonb_array_elements(v_b->'avisos') x
                             where x->>'codigo' = 'en_espanol' and (x->>'frena')::boolean and x->>'texto' like '%(la unidad «horas»)%')
           then 'la unidad «horas» no avisó (o avisó también de la línea en inglés)' end);
    v_b := public.fn_emision_borrador(jsonb_build_object('documento', v_doc, 'lineas',
             jsonb_build_array(jsonb_build_object('tipo', 'horas', 'descripcion', 'Install taller light poles in the parking lot',
                                                  'cantidad', 8, 'unidad', 'hr', 'precio', 95))));
    v_a := concat_ws(', ', nullif(v_a, ''),
      case when exists (select 1 from jsonb_array_elements(v_b->'avisos') x where x->>'codigo' = 'en_espanol')
           then 'con «hr» siguió el aviso del español' end);
    raise exception using errcode = 'MXT05';
  exception
    when sqlstate 'MXT05' then null;
    when others then v_err := sqlstate || ': ' || left(sqlerrm, 300);
  end;
  if v_err is not null or (v_semb is null and coalesce(v_a, 'no llegó') <> '') then
    raise exception using errcode = 'MX000',
      message = format('El arreglo de las facturas NO se aplicó, no se tocó nada: probado con una obra de mentira, %s%s',
                       coalesce(v_err, v_a), case when v_err like '55P03%' then '. La base estaba ocupada en ese momento: pega el arreglo otra vez en un minuto.' else '.' end);
  end if;
  v_filas := v_filas || case when v_semb is not null
    then format('ok: no se pudo probar con una obra de mentira (la base no dejó crearla: %s); lo demás está comprobado arriba', v_semb)
    else 'ok: probado con una obra de mentira creada sin datos, con el nombre en español y un hito «Pago único al completar» (ya no queda nada de ella): el borrador frena por el nombre del cliente y por el español, avisa sin frenar del nombre de la obra, y con la línea escrita en inglés la factura dice «Milestone: Single payment on completion»; y una línea por horas («Install taller light poles…») en «horas» avisa solo de la unidad (con «hr», de nada)' end;
  -- nada de lo guardado cambió; y los cuadres de la facturación, como estaban
  if current_setting('mx_cpa.foto', true) is distinct from (
    select md5(concat_ws('|',
      (select count(*) || ':' || coalesce(md5(string_agg(to_jsonb(d)::text, ',' order by d.id)), '') from public.emision_documentos d),
      (select count(*) || ':' || coalesce(md5(string_agg(to_jsonb(l)::text, ',' order by l.documento_id, l.n)), '') from public.emision_lineas l),
      (select md5(to_jsonb(c)::text) from public.emision_config c where c.id = 1),
      (select count(*) || ':' || coalesce(md5(string_agg(to_jsonb(p)::text, ',' order by p.id)), '') from public.proyectos p),
      (select count(*) || ':' || coalesce(md5(string_agg(to_jsonb(h)::text, ',' order by h.id)), '') from public.hitos h),
      (select count(*) || ':' || coalesce(max(f.id)::text, '') from public.facturas f),
      (select count(*) from public.asientos)))) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo de las facturas NO se aplicó, no se tocó nada: algo de lo guardado cambió mientras se pegaba (una obra, un hito, '
                'una factura). Pégalo otra vez con la app cerrada.';
  end if;
  v_filas := v_filas || 'ok: nada de lo guardado cambió: los ajustes de facturación, los borradores, las facturas, las obras, los hitos y el libro siguen como estaban'::text;
  select coalesce(string_agg(k.orden::text, ',' order by k.orden), '') into v_x
    from public.v_emision_control k where k.nivel = 'cuadre' and not k.ok;
  if v_x is distinct from current_setting('mx_cpa.cuadres', true) then
    raise exception using errcode = 'MX000',
      message = format('El arreglo de las facturas NO se aplicó, no se tocó nada: los cuadres de la facturación cambiaron (antes en rojo: %s; '
                       'ahora: %s).', coalesce(nullif(current_setting('mx_cpa.cuadres', true), ''), 'ninguno'), coalesce(nullif(v_x, ''), 'ninguno'));
  end if;
  select count(*) into v_n from public.v_emision_control k where k.nivel = 'cuadre';
  v_filas := v_filas || case when v_x = '' then format('ok: los cuadres de la facturación, en verde (%s de %s), como estaban', v_n, v_n)
    else format('ok: los cuadres de la facturación, como estaban. OJO, no es de este arreglo y ya estaba así: en rojo el %s', v_x) end;
  v_filas := v_filas || 'ok: listo. Lo que sigue: desplegar la función «facturas» nueva (index.ts y pdf.ts) y publicar la app; después, pegar docs/conta/c11-pruebas.sql (66 filas en true)'::text;
  perform set_config('mx_cpa.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_cpa.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
