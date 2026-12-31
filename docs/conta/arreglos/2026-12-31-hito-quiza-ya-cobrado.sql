-- =====================================================================
-- Arreglo del 31-dic-2026: EL HITO QUE QUIZÁ YA SE FACTURÓ, O SE COBRÓ, EN
-- QUICKBOOKS (C-F54). Hasta el corte las facturas salieron por QuickBooks,
-- y una factura de allá puede cobrar un hito que en la ficha de la obra
-- sigue «por facturar»: al facturarlo desde la app, el cliente recibiría
-- dos facturas por lo mismo. Con esto, al preparar la factura de un hito la
-- app mira antes las facturas de esa obra hechas fuera de la app y lo que
-- dice «Cobrado», y avisa. Se pega ENTERO en el SQL Editor y se ejecuta
-- (Run) de una vez. Pegarlo otra vez no cambia nada: dice «ya tenía».
--
-- EL ORDEN DE LA ENTREGA: PRIMERO LA APP, DESPUÉS ESTE ARCHIVO.
--   1. Se publica la app nueva: la que trae, al emitir, la casilla «Ya miré
--      en QuickBooks: no es este hito». Su número de versión lo dice quien
--      la publica.
--   2. En cada teléfono y computadora donde se factura, se cierra la app, se
--      abre otra vez y se mira que ya diga esa versión.
--   3. Se pega este archivo.
--   Si se pega antes de tiempo no se rompe nada ni se emite nada de más.
--   Solo pasa esto: en un aparato con la app de antes, el hito que salga
--   con el aviso en rojo se queda con «Emitir la factura» apagado (la app
--   de antes no enseña la casilla). Se arregla cerrando la app y abriéndola
--   otra vez. Los demás hitos y las otras formas de facturar siguen igual.
--
-- ES UNA SOLA ORDEN: un bloque que lo hace todo (mirar antes, poner las
-- funciones y comprobarlo), y detrás solo la consulta que enseña las filas.
-- O entra todo, o nada. Por eso, si al editor le llega el texto cortado, no
-- queda nada puesto: lo normal es que salga un error de sintaxis, en inglés
-- (también cuando el corte cae a mitad de la consulta del final). Hay dos
-- cortes que no dan error y dejan un «Success» sin ninguna fila: dentro de
-- estos comentarios del principio (no se puso nada) y justo donde acaba el
-- bloque (se puso todo y solo se perdió la consulta de las filas). Desde
-- fuera no se distinguen, y da igual: SI SALE «Success» SIN FILAS, PEGA
-- OTRA VEZ EL ARCHIVO ENTERO: él te dice si ya estaba puesto.
--
-- LO QUE HAY QUE VER: 6 filas, todas empezando por «ok:». Si sale otra
-- cosa: un error en español dice él mismo qué hacer; con un «Success» sin
-- filas se pega otra vez, entero; una fila que empieza por «NO:» o un error
-- en inglés es parar y avisar (salvo el de «canceling statement», más
-- abajo). Una fila «ok:» puede traer un «OJO:» con algo que ya estaba así
-- antes de pegar: no lo hizo este archivo, pero hay que avisar.
--
-- QUÉ TRAE. Solo al preparar la factura de UN HITO que se puede facturar
-- (pendiente, con monto y sin factura suya). No cambia las facturas por
-- porcentaje, las de horas y materiales ni las de la retención.
--   1. EN ROJO, y no deja emitir sin confirmarlo: en la obra hay una
--      factura hecha fuera de la app, sin unir a ningún hito, por el mismo
--      monto que este hito (un dólar arriba o abajo), y ningún otro hito ya
--      marcado como facturado o cobrado la explica. El aviso dice cuál es
--      (su número, su fecha y su monto) y qué hacer: abrirla en QuickBooks;
--      si cobra este hito, NO facturarlo otra vez (se descarta el borrador y
--      se avisa para unir esa factura a su hito); si cobra otra cosa, marcar
--      al emitir «Ya miré en QuickBooks: no es este hito».
--   2. EN AMARILLO, avisa y deja emitir:
--      · una factura de fuera, sin hito, que cobra tanto como el hito o más
--        (pudo juntar varias cosas en una sola);
--      · una factura de fuera unida a OTRO hito que cobra más que ese hito,
--        y lo que sobra alcanza para este;
--      · «Cobrado» de la obra por debajo de lo que suman sus facturas ya
--        cobradas, o por encima de todas sus facturas juntas, cuando la
--        diferencia alcanza para este hito (solo en obras con el contrato
--        puesto).
--   LO QUE NO VE: una factura de fuera por MENOS que el hito (un abono), ni
--   lo que está en QuickBooks y no en la ficha de la obra. Eso se sigue
--   mirando a mano antes de facturar un hito (docs/conta/OPERACION.md, 8.2).
--
-- NO REGISTRA NADA, NO EMITE NADA Y NO CAMBIA NADA DE LO GUARDADO: ninguna
-- factura, borrador, hito ni «Cobrado». Cambia tres funciones de la
-- facturación: la que revisa un borrador, la que emite (acepta la casilla
-- nueva) y la que dice qué necesita la facturación de la base (ahora pide
-- también la columna «cobrado»). Ninguna función nueva, ninguna con
-- permisos de dueño de la base y ninguna para quien no tiene sesión. Van
-- enteras, tal cual están en docs/conta/c11-emision.sql de hoy. Este
-- archivo no se edita a mano: lo hace pruebas/conta/arreglo-31dic.py.
--
-- ANTES DE TOCAR NADA mira que la base esté como se espera: la facturación
-- de la app puesta, y esas tres funciones tal como las dejó su último
-- arreglo (el del 9-dic) o ya como las deja este. Si no, se para con un
-- error («NO se aplicó, no se tocó nada») y dice qué hacer. AL FINAL lo
-- comprueba en la base: las tres funciones, sus permisos y sus comentarios;
-- que no hay ninguna función de más; que el control de la facturación dice
-- lo mismo que antes de pegar; y prueba la revisión nueva con los
-- borradores de hito que haya (la fila 5 dice cuántos salen con aviso).
--
-- SI DICE «la base estaba ocupada» o «la base tardó más de lo que el editor
-- espera»: no se tocó nada. Se vuelve a pegar en un minuto, mejor con la
-- app cerrada; si vuelve a salir, avisa.
--
-- SI SALE UN ERROR EN INGLÉS QUE EMPIEZA POR «canceling statement»: tampoco
-- se aplicó nada (la base cortó el pegado fuera del bloque, donde no se
-- puede decir en español). Espera un minuto y pégalo otra vez; si vuelve a
-- salir, avisa.
-- =====================================================================

do $mx_l31_todo$
declare
  c_no    constant text := 'El arreglo del 31-dic («el hito que quizá ya se facturó en QuickBooks») NO se aplicó, no se tocó nada: ';
  -- (para decir en llano qué estorbaba si la base estaba ocupada; y, si falla algo que nadie esperaba, en qué paso fue)
  v_quien text := 'la app abierta en algún aparato';
  v_paso  text := 'lo que se mira antes de tocar nada';
  -- cada función que se pone: su firma; la huella de su cuerpo con lo del 9-dic y la de hoy; sus permisos, que no cambian (cuatro
  -- letras: con permisos de dueño de la base, para quien no tiene sesión, para el dueño con sesión, para el servicio); y su configuración
  c_esperado constant text[][] := array[
    array['fn_emision_precondiciones()', '2bae13465aacddba51ef764cff3c6adb', '0d095fc098dfde96434498ac7f83351d', '0000', 's|search_path=public, pg_temp'],
    array['fn_emision_revisar(uuid)', 'ab8fb960e5e6d8aa3bf14194ce2f3f0d', 'c0e7aab9317a50ec22caed647e2a5fd3', '0010', 's|search_path=public, pg_temp'],
    array['fn_emision_emitir(uuid,text,jsonb)', 'cdc776c9cc491501d97f69457dd16d2d', '770d2a5e0f6bc3ac3dd056d712feb548', '0010', 'v|search_path=public, pg_temp']];
  -- la huella del texto de cada comentario que se pone
  c_com   constant text[][] := array[
    array['fn_emision_precondiciones()', '6bb3fb5607e0a25b9c378ddcd19c601b'],
    array['fn_emision_revisar(uuid)', '662912d8bbceaf9cd5103167221ff3df'],
    array['fn_emision_emitir(uuid,text,jsonb)', 'aae4ad324b20f95be4a1543b16d298ca']];
  -- las demás funciones de la facturación, con la huella de su cuerpo en la capa de hoy: no se tocan; al final se dice si alguna no
  -- es la suya
  c_resto constant text[][] := array[
    array['fn_emision_exigir_dueno()', 'a329a72921fea71e9bef1c0337705a58'],
    array['fn_emision_ve()', '3585f1590bd57043788641e7de282596'],
    array['fn_emision_guarda()', 'c54de81e81b60d84fac1dc44e8969e28'],
    array['fn_emision_numerar()', 'a8b261c8352040231bacc85a11277da8'],
    array['fn_emision_usd(numeric)', '4c46754c88e7477e6dc9ad9e1a9ede02'],
    array['fn_emision_dia(date)', '777d2813e0473b8fcb6bb6114ba4cf79'],
    array['fn_emision_numero(text,integer,integer)', '2371f043270ce8476445085989c9a534'],
    array['fn_emision_tarjeta_lista()', '9f038cd8f856dc2fad5b866160f26637'],
    array['fn_emision_formato(text,text)', 'b6706be2bef7f89af3e645d1cd224137'],
    array['fn_emision_tarjeta_texto()', 'f08b287098f4ced3942fccde3daa3c7c'],
    array['fn_emision_parece_espanol(text)', '8b11548302374f10081121e67a3dd80f'],
    array['fn_emision_cuenta(text)', '2c7b9513ad86ac7c7c3e1d5d094a5722'],
    array['fn_emision_saldo(bigint)', '1110195c352973bd1a5f18b9017c7b2f'],
    array['fn_emision_retencion(numeric,numeric)', '21352fe27659aeed0a58c2d76c44830e'],
    array['fn_emision_retencion_de(text)', '6792d249d24dc86c6407409fbbcc75a2'],
    array['fn_emision_destinatario(text)', 'ef00eb932b1a9f6bddb72d678b8d2722'],
    array['fn_emision_enlaces()', '5b3530e2a935712fa073fdae1024219b'],
    array['fn_emision_pagos()', '10e8cd06a9058af3910de54370aa834e'],
    array['fn_emision_storage()', '644ee2bb1edd6b68189e06c18c3392fd'],
    array['fn_emision_retenido(text)', 'b701c683b6a2f6a975188d0afc720432'],
    array['fn_emision_factura_de_hito(bigint)', 'b8437d8b60f3debfd9e42e94cc7ec8b2'],
    array['fn_emision_contenido(uuid,text,date,bigint)', 'da55efe97b77bec559842ceee76f2e71'],
    array['fn_emision_visto(uuid)', '2f853b0972e1556932d652d9f94b95f0'],
    array['fn_emision_documento(uuid)', '7b60c1321e40a1189e1cc41cc3a0a3c0'],
    array['fn_emision_borrador(jsonb)', '48e39b92cd2564fb274dfcedf8e45747'],
    array['fn_emision_descartar(uuid)', '2aaf70f3a24dea5aeed59dc3ec794d4a'],
    array['fn_emision_config(jsonb)', 'b11d7e5b4b220c2e7a141f1f1438509b'],
    array['fn_emision_obra(jsonb)', 'd7781df38c5ad138b57bccda80cb8639'],
    array['fn_emision_anular(uuid,text,date)', '87abc72787064be2fa01f2de4b86340e'],
    array['fn_emision_pago(uuid)', '5d94441185553bbc609c493e26d7472f'],
    array['fn_emision_pdf(uuid,jsonb)', 'fe4c09c38f4eeee07b6f38a4410110ad'],
    array['fn_emision_envio(uuid,jsonb)', 'd439a555fa9331c8ef14bbac09d3b957'],
    array['fn_emision_control()', '419408acf86f5d213166b5c6fc832e82'],
    array['fn_emision_pegado()', '66d465241a2cf8cf98f7b35c7943da6c']];
  v_ya    boolean;
  v_fn    bigint;                  -- (cuántas funciones hay, y cuántas con permisos de dueño de la base: al final, las mismas)
  v_secdef bigint;
  v_control text;                  -- (lo que dice el control de la facturación antes de pegar: al final, lo mismo)
  v_x     text;
begin
  perform set_config('lock_timeout', '5s', true);
  -- (el editor deja encendido el compilador de consultas de la base; en consultas cortas como estas tarda más él que la consulta)
  perform set_config('jit', 'off', true);
-- ---------------------------------------------------------------------
-- 1 · LO QUE SE ESPERA ANTES (solo lee).
-- ---------------------------------------------------------------------
declare
  v_h   text;
  v_acl text;
  v_f   text := '';
  v_mal text := '';
  v_per text := '';
  v_nue int := 0;
  v_vie int := 0;
begin
  if not pg_try_advisory_xact_lock(820261231, hashtext('hito-quiza-ya-cobrado')) then
    raise exception using errcode = 'MX000',
      message = c_no || 'este mismo archivo se está pegando ahora en otra pestaña o en otro aparato. Espera un minuto y vuelve a pegarlo: si el otro entró, este dirá «ya tenía».';
  end if;
  -- (la facturación de la app tiene que estar)
  if to_regclass('public.emision_documentos') is null or to_regclass('public.emision_config') is null
     or to_regprocedure('public.fn_emision_control()') is null then
    raise exception using errcode = 'MX000',
      message = c_no || 'esta base no tiene la facturación de la app. ¿Es la base de la app? Avisa (para quien lo revise: falta docs/conta/c11-emision.sql).';
  end if;
  -- (las huellas de lo que se cambia: sin espacios ni saltos de línea, para que no dependan de cómo se pegó. La facturación no lleva
  -- una marca de versión: la base se reconoce por estas huellas)
  for v_i in 1 .. array_length(c_esperado, 1) loop
    v_h := null; v_acl := null;
    select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')),
           (p.prosecdef::int)::text || (has_function_privilege('anon', p.oid, 'execute')::int)::text
           || (has_function_privilege('authenticated', p.oid, 'execute')::int)::text
           || (has_function_privilege('service_role', p.oid, 'execute')::int)::text
      into v_h, v_acl
      from pg_proc p where p.oid = to_regprocedure('public.' || c_esperado[v_i][1]);
    if v_h is null then
      v_mal := v_mal || format('%s%s no está', case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1]);
    elsif v_h = c_esperado[v_i][3] then
      v_nue := v_nue + 1;
    elsif v_h = c_esperado[v_i][2] then
      v_vie := v_vie + 1;
    else
      v_mal := v_mal || format('%s%s no es la del 9-dic ni la de hoy (su huella es %s)',
                               case when v_mal = '' then '' else '; ' end, c_esperado[v_i][1], v_h);
    end if;
    if v_h is not null and v_acl is distinct from c_esperado[v_i][4] then
      v_per := v_per || format('%s%s (tiene %s y su archivo deja %s)', case when v_per = '' then '' else '; ' end, c_esperado[v_i][1],
                               v_acl, c_esperado[v_i][4]);
    end if;
  end loop;
  if v_mal <> '' then
    raise exception using errcode = 'MX000',
      message = c_no || format('la facturación de esta base no está como la dejó su último arreglo (el del 9-dic), y este pisaría lo que hay. No sigas, y avisa (para quien lo revise: %s; si lo que hay es bueno, se pega docs/conta/c11-emision.sql de hoy, entera: no pisa nada de lo guardado).', left(v_mal, 900));
  end if;
  if v_nue > 0 and v_vie > 0 then
    raise exception using errcode = 'MX000',
      message = c_no || format('la base está a medias: de las %s funciones de este arreglo, %s ya %s de hoy y %s %s de antes. No sigas, y avisa (para quien lo revise: se pega docs/conta/c11-emision.sql de hoy, entera).',
                               array_length(c_esperado, 1), v_nue, case when v_nue = 1 then 'es la' else 'son las' end,
                               v_vie, case when v_vie = 1 then 'es la' else 'son las' end);
  end if;
  v_ya := v_vie = 0;
  if v_per <> '' then
    raise exception using errcode = 'MX000',
      message = c_no || format('los permisos de la facturación no están como los deja su archivo. No sigas, y avisa (para quien lo revise: %s; se pega docs/conta/c11-emision.sql de hoy, entera).', left(v_per, 600));
  end if;
  -- (lo que las funciones de hoy llaman y no pone este arreglo: tiene que estar)
  foreach v_x in array array['fn_desde_editor', 'fn_emision_contenido', 'fn_emision_cuenta', 'fn_emision_destinatario', 'fn_emision_dia',
                             'fn_emision_exigir_dueno', 'fn_emision_factura_de_hito', 'fn_emision_formato', 'fn_emision_numero', 'fn_emision_parece_espanol',
                             'fn_emision_retencion_de', 'fn_emision_retenido', 'fn_emision_usd', 'fn_emision_visto', 'fn_fecha_miami'] loop
    if not exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = v_x) then
      v_f := v_f || case when v_f = '' then '' else ', ' end || v_x;
    end if;
  end loop;
  -- (y las columnas que la revisión nueva lee de la ficha de la obra)
  select string_agg(x.t || '.' || x.c, ', ' order by x.t, x.c) into v_x
    from (values ('facturas', 'id'), ('facturas', 'proyecto_id'), ('facturas', 'num'), ('facturas', 'fecha'), ('facturas', 'monto'),
                 ('facturas', 'pagada'), ('facturas', 'hito_id'), ('facturas', 'estado'), ('facturas', 'retencion'),
                 ('hitos', 'id'), ('hitos', 'proyecto_id'), ('hitos', 'titulo'), ('hitos', 'monto'), ('hitos', 'estado'),
                 ('finanzas_proyecto', 'proyecto_id'), ('finanzas_proyecto', 'contrato'), ('finanzas_proyecto', 'cobrado'),
                 ('emision_documentos', 'id'), ('emision_documentos', 'factura_id'), ('emision_documentos', 'estado'),
                 ('emision_documentos', 'forma')) x(t, c)
   where not exists (select 1 from pg_attribute a
                      where a.attrelid = to_regclass('public.' || x.t) and a.attname = x.c and a.attnum > 0 and not a.attisdropped);
  if v_f <> '' or v_x is not null then
    raise exception using errcode = 'MX000',
      message = c_no || format('a esta base le falta algo de lo que este arreglo da por hecho. No sigas, y avisa (para quien lo revise, lo que falta: %s).',
                               left(concat_ws('; ', nullif(v_f, ''), 'las columnas ' || v_x), 600));
  end if;
  -- (cómo está todo, para comprobar al final que no hay ninguna función de más y que el control de la facturación dice lo mismo)
  v_fn := (select count(*) from pg_proc p where p.pronamespace = 'public'::regnamespace);
  v_secdef := (select count(*) from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef);
  select count(*) || ' controles: ' || coalesce('ya antes de pegar no estaba en verde ' || string_agg(format('el %s (%s)', k.orden, case when k.nivel = 'cuadre' then 'en rojo' else 'un aviso' end), ', ' order by k.orden) filter (where not k.ok), 'todos en verde')
    into v_control from public.fn_emision_control() k;
end;

-- ---------------------------------------------------------------------
-- 2 · LAS TRES FUNCIONES, tal cual están en docs/conta/c11-emision.sql de
--     hoy, cada una con sus permisos y su comentario, en el orden de su
--     archivo: lo que la facturación necesita de la base (pide además la
--     columna «cobrado»), la revisión de un borrador (los cinco avisos
--     nuevos del hito) y la emisión (la casilla «Ya miré en QuickBooks: no
--     es este hito»). Nadie ve nada a medias: lo que se pone no existe para
--     la app hasta que el bloque entero acaba. Si ya estaban, no se tocan.
-- ---------------------------------------------------------------------
  v_quien := 'la app abierta en algún aparato, u otro pegado a la vez';
  if not v_ya then
    v_paso := 'fn_emision_precondiciones()';
    execute $mx_l31$
create or replace function public.fn_emision_precondiciones() returns text
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  v_falta text[] := '{}';
  v_x     text;
  v_v     bigint;
  c_tablas constant text[] := array['emision_config', 'emision_obras', 'emision_documentos', 'emision_lineas', 'emision_serie',
                                    'emision_pdfs', 'emision_envios', 'emision_soltados'];
  c_vistas constant text[] := array['v_emision_estado', 'v_emision_documentos', 'v_emision_obras', 'v_emision_control'];
  c_fn     constant text[] := array['fn_emision_precondiciones', 'fn_emision_exigir_dueno', 'fn_emision_ve', 'fn_emision_guarda',
                                    'fn_emision_numerar', 'fn_emision_usd', 'fn_emision_dia', 'fn_emision_numero', 'fn_emision_formato',
                                    'fn_emision_tarjeta_lista', 'fn_emision_tarjeta_texto', 'fn_emision_parece_espanol',
                                    'fn_emision_cuenta', 'fn_emision_saldo', 'fn_emision_retencion', 'fn_emision_retencion_de',
                                    'fn_emision_destinatario', 'fn_emision_enlaces', 'fn_emision_pagos', 'fn_emision_storage',
                                    'fn_emision_retenido', 'fn_emision_factura_de_hito', 'fn_emision_revisar', 'fn_emision_visto',
                                    'fn_emision_contenido', 'fn_emision_documento', 'fn_emision_borrador', 'fn_emision_descartar',
                                    'fn_emision_obra', 'fn_emision_config', 'fn_emision_emitir', 'fn_emision_anular', 'fn_emision_pago',
                                    'fn_emision_pdf', 'fn_emision_envio', 'fn_emision_control', 'fn_emision_pegado'];
begin
  foreach v_x in array array['es_dueno()', 'fn_desde_editor()', 'fn_fecha_miami(timestamptz)', 'fn_libro_version()',
                             'fn_verificar_cadena()', 'fn_factura_anular(bigint,text,date)'] loop
    if to_regprocedure('public.' || v_x) is null then
      v_falta := v_falta || v_x;
    end if;
  end loop;
  foreach v_x in array array['cuentas', 'periodos', 'contadores', 'asientos', 'asiento_lineas', 'perfiles', 'proyectos', 'hitos',
                             'facturas', 'finanzas_proyecto', 'estimados', 'notas_credito', 'puente_documentos', 'puente_cuentas',
                             'mapeo_tipo_proyecto'] loop
    if to_regclass('public.' || v_x) is null then
      v_falta := v_falta || v_x;
    end if;
  end loop;
  if cardinality(v_falta) > 0 then
    return format('c11 se pega después de c1, c2 y c3 (en producción, al final de la cadena: … c9, c10 y c11), con las tablas de la '
                  'app: falta %s.', array_to_string(v_falta, ', '));
  end if;
  -- La versión de c2 que va con esta capa (la del tiempo en producción).
  execute 'select public.fn_libro_version()' into v_v;
  if coalesce(v_v, 0) < 2026100201 then
    return format('el c2-libro.sql pegado es anterior (marca %s; esta capa pide 2026100201): vuelve a pegar c2-libro.sql.', v_v);
  end if;
  -- Las columnas de la app y de c3 que esta capa lee o escribe por su nombre.
  select string_agg(x.t || '.' || x.c, ', ' order by x.t, x.c) into v_x
    from (values ('facturas', 'id'), ('facturas', 'proyecto_id'), ('facturas', 'num'), ('facturas', 'fecha'), ('facturas', 'monto'),
                 ('facturas', 'pagada'), ('facturas', 'hito_id'), ('facturas', 'a_contratista'), ('facturas', 'estado'),
                 ('facturas', 'retencion'), ('facturas', 'contabilizado_en'),
                 ('hitos', 'id'), ('hitos', 'proyecto_id'), ('hitos', 'titulo'), ('hitos', 'condicion'), ('hitos', 'monto'),
                 ('hitos', 'estado'), ('hitos', 'orden'), ('hitos', 'es_deposito'),
                 ('proyectos', 'id'), ('proyectos', 'nombre'), ('proyectos', 'tipo'), ('proyectos', 'estado'), ('proyectos', 'cliente'),
                 ('finanzas_proyecto', 'proyecto_id'), ('finanzas_proyecto', 'contrato'), ('finanzas_proyecto', 'cobrado'),
                 ('estimados', 'id'), ('estimados', 'proyecto_id'), ('estimados', 'retencion_pct'), ('estimados', 'estado'),
                 ('perfiles', 'rol'), ('perfiles', 'activo'),
                 ('contadores', 'serie'), ('contadores', 'ultimo'),
                 ('asientos', 'origen_tabla'), ('asientos', 'origen_id'), ('asientos', 'reversa_a'), ('asientos', 'camino'),
                 ('asiento_lineas', 'partida_tabla'), ('asiento_lineas', 'partida_id'), ('asiento_lineas', 'cuenta'),
                 ('asiento_lineas', 'monto'),
                 ('notas_credito', 'numero'), ('notas_credito', 'anula_a'),
                 ('puente_documentos', 'tabla'), ('puente_documentos', 'documento_id'), ('puente_documentos', 'motivo'),
                 ('puente_cuentas', 'rol'), ('puente_cuentas', 'cuenta'),
                 ('mapeo_tipo_proyecto', 'tipo'), ('mapeo_tipo_proyecto', 'confirmado_el')) as x(t, c)
   where not exists (select 1 from information_schema.columns k
                      where k.table_schema = 'public' and k.table_name = x.t and k.column_name = x.c);
  if v_x is not null then
    return format('faltan columnas que esta capa lee: %s. ¿Es la base de la app, con c3 pegado?', v_x);
  end if;
  -- El puente de facturas de c3, diferido: la emisión lo adelanta dentro de
  -- su transacción para saber que la factura quedó en el libro.
  if not exists (select 1 from pg_trigger t
                  where t.tgrelid = 'public.facturas'::regclass and t.tgname = 'trg_puente_facturas_despues'
                    and t.tgconstraint <> 0 and t.tgdeferrable) then
    return 'falta el puente diferido de las facturas (trg_puente_facturas_despues, de c3): vuelve a pegar c3-puentes.sql.';
  end if;
  -- Las cuentas por cobrar de los puentes (1110 y 1120), dichas por c3.
  if (select count(*) from puente_cuentas pc join cuentas k on k.codigo = pc.cuenta
       where pc.rol in ('cxc', 'retencion_cxc')) < 2 then
    return 'faltan las cuentas por cobrar de los puentes (cxc y retencion_cxc en puente_cuentas, de c3): vuelve a pegar '
           'c3-puentes.sql.';
  end if;
  -- Una tabla con el nombre de las de c11 que no sea de c11: se para antes
  -- de tocar nada (la lección de c8 con ia_propuestas).
  foreach v_x in array array['emision_config:serie_formato', 'emision_obras:retencion_pct', 'emision_documentos:huella',
                             'emision_lineas:importe', 'emision_serie:secuencia', 'emision_pdfs:sha256',
                             'emision_envios:resend_id', 'emision_soltados:soltado_el'] loop
    if to_regclass('public.' || split_part(v_x, ':', 1)) is not null
       and not exists (select 1 from information_schema.columns
                        where table_schema = 'public' and table_name = split_part(v_x, ':', 1) and column_name = split_part(v_x, ':', 2)) then
      return format('la tabla %s ya existe en esta base y no es la de c11 (no tiene la columna %s): otra cosa usa ese nombre. No la '
                    'toco; avisa antes de seguir.', split_part(v_x, ':', 1), split_part(v_x, ':', 2));
    end if;
  end loop;
  -- Una vista o una función con nombre de c11 que no sea de c11 (otra sesión
  -- escribe esta misma base): «create or replace» la pisaría sin avisar.
  select string_agg(x.que, ', ' order by x.que) into v_x
    from (select 'la vista ' || c.relname as que
            from pg_class c
           where c.relnamespace = 'public'::regnamespace and c.relkind in ('v', 'm', 'r') and c.relname = any (c_vistas)
             and coalesce(obj_description(c.oid, 'pg_class'), '') not like 'c11: %'
          union all
          select 'la función ' || p.oid::regprocedure::text
            from pg_proc p
           where p.pronamespace = 'public'::regnamespace and p.proname = any (c_fn)
             and coalesce(obj_description(p.oid, 'pg_proc'), '') not like 'c11: %') x;
  if v_x is not null then
    return format('ya hay en esta base, con nombre de c11 y sin ser de c11: %s. No lo piso; avisa antes de seguir.', v_x);
  end if;
  if not fn_desde_editor() then
    return 'Pégalo en el SQL Editor de Supabase: desde la app no se instala nada.';
  end if;
  if not exists (select 1 from perfiles p where p.rol = 'dueno' and coalesce(p.activo, true)) then
    return 'no hay un dueño activo en perfiles: las facturas las emite el dueño.';
  end if;
  -- Nada ajeno colgado de las vistas de c11 (se borran y se rehacen).
  select string_agg(distinct format('la vista %s', dc.oid::regclass), ', ') into v_x
    from pg_depend d
    join pg_rewrite rw on d.classid = 'pg_rewrite'::regclass and rw.oid = d.objid
    join pg_class dc on dc.oid = rw.ev_class
    join pg_class cv on d.refclassid = 'pg_class'::regclass and cv.oid = d.refobjid
   where cv.relnamespace = 'public'::regnamespace and cv.relkind = 'v' and cv.relname = any (c_vistas)
     and dc.oid <> cv.oid
     and not (dc.relnamespace = 'public'::regnamespace and dc.relname = any (c_vistas));
  if v_x is not null then
    return format('%s depende(n) de las vistas de c11, que al pegarlo se borran y se rehacen: guarda su definición, bórralas, '
                  'pega c11 y vuelve a crearlas.', v_x);
  end if;
  return null;
end $$;
$mx_l31$;
    execute $mx_l31$
revoke execute on function public.fn_emision_precondiciones() from public, anon, authenticated, service_role;
$mx_l31$;
    execute $mx_l31$
comment on function public.fn_emision_precondiciones() is 'c11: lo que falta para pegar c11-emision.sql (nulo = nada): c1, c2 (marca 2026100201) y c3 con su puente diferido de facturas y sus cuentas por cobrar, las tablas y columnas de la app que lee o escribe, el SQL Editor, un dueño activo, nada ajeno con nombre de c11 y nada ajeno sobre sus vistas.';
$mx_l31$;

    v_paso := 'fn_emision_revisar(uuid)';
    execute $mx_l31$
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
  -- (31-dic, C-F54: las cuentas de «este hito quizá ya se facturó o se cobró fuera de la app»)
  v_np   int;
  v_n2   int;
  v_ec   int;
  v_n3   int;
  v_txt2 text;
  v_s1   numeric;
  v_s2   numeric;
  v_s3   numeric;
  v_s4   numeric;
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
      -- (31-dic, C-F54) ¿ESTE HITO YA SE FACTURÓ —O YA SE COBRÓ— FUERA DE LA APP? Hasta el corte se facturó en QuickBooks, y una
      -- factura de allá puede cobrar un hito que en la ficha sigue «por facturar»: emitirlo aquí sería cobrárselo dos veces al
      -- cliente. Se mira solo en un hito que SE PUEDE facturar (pendiente, sin factura viva, con monto), y solo se LEE.
      --   · «Suelta»: una factura viva de la obra que no salió de la app y no dice de qué hito es (sin la #1110, que es dinero
      --     personal, y sin las de monto cero).
      --   · «Explicada»: por cada OTRO hito de la obra que ya no está pendiente y no tiene factura viva suya («Ya cobré sin
      --     factura», o facturado a mano) se da por explicada UNA suelta de su monto: lo normal es que sea la suya. Un hito
      --     «cobrado» solo explica una suelta que ya está cobrada (una sin cobrar no puede ser la de un hito ya cobrado).
      -- Cinco avisos; solo el primero frena:
      --   quiza_ya_facturado    hay más sueltas por el monto de este hito (± $1) que las que tienen explicación. FRENA, y se
      --                         levanta al emitir con {quickbooks_revisado: true} («ya la miré en QuickBooks: no es este hito»).
      --   factura_sin_hito      no es lo de arriba, pero hay una suelta que cobra tanto como este hito o más, y lo suelto sin
      --                         explicar alcanza para él (pudo ir junto con otras cosas en una sola factura); o hay una suelta
      --                         de su monto que se dio por explicada: se dice igual, que la explicación es una suposición.
      --   factura_cobra_de_mas  una factura de fuera unida a OTRO hito cobra más que ese hito, y lo que sobra alcanza para este.
      --   cobrado_corto         «Cobrado» de la obra no llega a lo que suman sus facturas ya cobradas (sin lo retenido), y lo que
      --                         falta alcanza para este hito.
      --   cobrado_sin_factura   «Cobrado» pasa de TODAS las facturas de la obra y de sus hitos «Ya cobré sin factura» (el que
      --                         tiene una suelta de su monto no se cuenta otra vez: su dinero ya está en esa factura), y lo que
      --                         sobra alcanza para este hito.
      -- Los dos de «Cobrado», solo en una obra con el contrato puesto («Cobrado» nace en 0, no vacío: sin contrato nadie lo
      -- lleva y no dice nada). Las listas nombran tres facturas como mucho («y N más»): el texto tiene que caber en el teléfono.
      if not v_viva and h.estado is distinct from 'cobrado' and h.estado is distinct from 'facturado'
         and round(coalesce(h.monto, 0), 2) > 0 then
        v_x := round(h.monto, 2);
        select count(*) filter (where s.igual), count(*) filter (where s.igual and s.pagada), count(*) filter (where s.alcanza),
               coalesce(sum(s.monto), 0),
               string_agg(s.que, ', ' order by s.o1) filter (where s.igual and s.o1 <= 3),
               string_agg(s.que, ', ' order by s.o2) filter (where s.alcanza and s.o2 <= 3)
          into v_n, v_np, v_n3, v_s1, v_txt, v_txt2
          from (select q.*, row_number() over (partition by q.igual order by q.fecha, q.id) as o1,
                       row_number() over (partition by q.alcanza order by q.fecha, q.id) as o2
                  from (select f.id, f.fecha, round(f.monto, 2) as monto, coalesce(f.pagada, false) as pagada,
                               abs(round(f.monto, 2) - v_x) <= 1 as igual, round(f.monto, 2) >= v_x - 1 as alcanza,
                               format('#%s (%s, %s)', f.num,
                                      case when f.fecha is null then 'sin fecha' else 'del ' || fn_emision_dia(f.fecha) end,
                                      fn_emision_usd(round(f.monto, 2))) as que
                          from facturas f
                         where f.proyecto_id = d.proyecto_id and f.estado <> 'anulada' and f.hito_id is null
                           and f.num is distinct from '1110' and round(f.monto, 2) > 0
                           and not exists (select 1 from emision_documentos e where e.factura_id = f.id)) q) s;
        select count(*) filter (where o.igual and o.estado = 'facturado'), count(*) filter (where o.igual and o.estado = 'cobrado'),
               coalesce(sum(o.monto), 0), coalesce(sum(o.monto) filter (where o.estado = 'cobrado' and not o.con_suelta), 0)
          into v_n2, v_ec, v_s2, v_s3
          from (select round(coalesce(x.monto, 0), 2) as monto, x.estado, abs(round(coalesce(x.monto, 0), 2) - v_x) <= 1 as igual,
                       exists (select 1 from facturas f
                                where f.proyecto_id = d.proyecto_id and f.estado <> 'anulada' and f.hito_id is null
                                  and f.num is distinct from '1110' and round(f.monto, 2) > 0
                                  and abs(round(f.monto, 2) - round(coalesce(x.monto, 0), 2)) <= 1
                                  and not exists (select 1 from emision_documentos e where e.factura_id = f.id)) as con_suelta
                  from hitos x
                 where x.proyecto_id = d.proyecto_id and x.id <> h.id and x.estado in ('cobrado', 'facturado')
                   and not exists (select 1 from fn_emision_factura_de_hito(x.id))) o;
        if v_n > v_n2 + least(v_ec, v_np) then
          v := v || jsonb_build_array(jsonb_build_object('codigo', 'quiza_ya_facturado', 'frena', true, 'texto',
            format('En esta obra hay %s fuera de la app (en QuickBooks) por el mismo monto que este hito y que no %s a ningún hito: '
                   '%s. Puede ser este mismo hito, ya facturado allá. %s en QuickBooks y mira qué %s. Si es este hito, NO lo factures '
                   'otra vez: descarta este borrador y avisa para que unan esa factura a su hito. Si es otra cosa, marca al emitir '
                   '«Ya miré en QuickBooks: no es este hito» (si esa casilla no te sale, cierra la app y vuelve a abrirla).',
                   case when v_n = 1 then 'una factura hecha' else v_n || ' facturas hechas' end,
                   case when v_n = 1 then 'está unida' else 'están unidas' end,
                   v_txt || case when v_n > 3 then format(' y %s más', v_n - 3) else '' end,
                   case when v_n = 1 then 'Ábrela' else 'Ábrelas' end, case when v_n = 1 then 'cobra' else 'cobran' end)));
        elsif v_n3 > 0 and (v_s1 - v_s2 >= v_x - 1 or v_n > 0) then
          v := v || jsonb_build_array(jsonb_build_object('codigo', 'factura_sin_hito', 'frena', false, 'texto',
            format('En esta obra hay %s fuera de la app (en QuickBooks) que no %s a ningún hito y %s tanto como este hito o más: %s. '
                   'Si este hito va dentro de %s, ya está facturado: %s en QuickBooks antes de emitir. Si no, sigue.',
                   case when v_n3 = 1 then 'una factura hecha' else v_n3 || ' facturas hechas' end,
                   case when v_n3 = 1 then 'está unida' else 'están unidas' end, case when v_n3 = 1 then 'cobra' else 'cobran' end,
                   v_txt2 || case when v_n3 > 3 then format(' y %s más', v_n3 - 3) else '' end,
                   case when v_n3 = 1 then 'ella' else 'alguna' end, case when v_n3 = 1 then 'mírala' else 'míralas' end)));
        end if;
        select count(*), string_agg(j.que, ', ' order by j.o) filter (where j.o <= 3) into v_n, v_txt
          from (select row_number() over (order by f.fecha, f.id) as o,
                       format('#%s (%s, %s; unida al hito «%s», de %s)', f.num,
                              case when f.fecha is null then 'sin fecha' else 'del ' || fn_emision_dia(f.fecha) end,
                              fn_emision_usd(round(f.monto, 2)), x.titulo, fn_emision_usd(round(coalesce(x.monto, 0), 2))) as que
                  from facturas f
                  join hitos x on x.id = f.hito_id
                 where f.proyecto_id = d.proyecto_id and f.estado <> 'anulada' and f.hito_id <> h.id and f.num is distinct from '1110'
                   and round(f.monto, 2) - round(coalesce(x.monto, 0), 2) >= v_x - 1
                   and round(f.monto, 2) - round(coalesce(x.monto, 0), 2) > 0.02
                   and not exists (select 1 from emision_documentos e where e.factura_id = f.id)) j;
        if v_n > 0 then
          v := v || jsonb_build_array(jsonb_build_object('codigo', 'factura_cobra_de_mas', 'frena', false, 'texto',
            format('En esta obra hay %s fuera de la app (en QuickBooks) que %s más que el hito al que %s, y lo que sobra alcanza para '
                   'este hito: %s. Si %s varias cosas y este hito va dentro, ya está facturado: %s en QuickBooks antes de emitir. Si '
                   'no, sigue.',
                   case when v_n = 1 then 'una factura hecha' else v_n || ' facturas hechas' end,
                   case when v_n = 1 then 'cobra' else 'cobran' end, case when v_n = 1 then 'está unida' else 'están unidas' end,
                   v_txt || case when v_n > 3 then format(' y %s más', v_n - 3) else '' end,
                   case when v_n = 1 then 'juntó' else 'alguna juntó' end, case when v_n = 1 then 'mírala' else 'míralas' end)));
        end if;
        select round(fp.cobrado, 2) into v_y from finanzas_proyecto fp
         where fp.proyecto_id = d.proyecto_id and fp.contrato is not null;
        if v_y is not null then
          select coalesce(sum(round(coalesce(f.monto, 0), 2) - round(coalesce(f.retencion, 0), 2)) filter (where coalesce(f.pagada, false)), 0),
                 coalesce(sum(round(coalesce(f.retencion, 0), 2)) filter (where coalesce(f.pagada, false)), 0),
                 coalesce(sum(round(coalesce(f.monto, 0), 2)), 0)
            into v_s1, v_s4, v_s2
            from facturas f
           where f.proyecto_id = d.proyecto_id and f.estado <> 'anulada' and f.num is distinct from '1110';
          if v_s1 - v_y > 0.02 and v_s1 - v_y >= v_x - 1 then
            v := v || jsonb_build_array(jsonb_build_object('codigo', 'cobrado_corto', 'frena', false, 'texto',
              format('«Cobrado» de esta obra dice %s y sus facturas ya cobradas suman %s%s: faltan %s por contar, tanto como este hito o '
                     'más. Puede ser que una de esas facturas cobrara más que su hito. Antes de emitir, mira en la ficha de la obra '
                     '(Dinero) que este hito no esté ya cobrado dentro de otra factura, y pon «Cobrado» al día: con eso este aviso deja '
                     'de salir.',
                     fn_emision_usd(v_y), fn_emision_usd(v_s1), case when v_s4 > 0 then ' (sin lo retenido)' else '' end,
                     fn_emision_usd(v_s1 - v_y))));
          elsif v_y - v_s2 - v_s3 > 0.02 and v_y - v_s2 - v_s3 >= v_x - 1 then
            v := v || jsonb_build_array(jsonb_build_object('codigo', 'cobrado_sin_factura', 'frena', false, 'texto',
              format('«Cobrado» de esta obra dice %s y todas sus facturas juntas suman %s%s: sobran %s que entraron sin ninguna factura '
                     'en la ficha, tanto como este hito o más. Si ese dinero es de este hito, ya está cobrado: no lo factures; márcalo '
                     'en la ficha con «Ya cobré sin factura» y, cuando pregunte si lo suma a «Cobrado», di que no (ya está contado). Si '
                     'es de una factura que solo está en QuickBooks, avisa para ponerla en la ficha. Y si «Cobrado» está mal, '
                     'corrígelo: con eso este aviso deja de salir.',
                     fn_emision_usd(v_y), fn_emision_usd(v_s2),
                     case when v_s3 > 0 then format(' (más %s de hitos marcados «Ya cobré sin factura»)', fn_emision_usd(v_s3)) else '' end,
                     fn_emision_usd(v_y - v_s2 - v_s3))));
          end if;
        end if;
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
$mx_l31$;
    execute $mx_l31$
revoke execute on function public.fn_emision_revisar(uuid) from public, anon, service_role;
$mx_l31$;
    execute $mx_l31$
grant  execute on function public.fn_emision_revisar(uuid) to authenticated;
$mx_l31$;
    execute $mx_l31$
comment on function public.fn_emision_revisar(uuid) is 'c11: lo que hay que mirar antes de emitir un borrador: una lista de {codigo, texto, frena}: el corte, los datos de la empresa y el «How to pay», a quién se factura («Por confirmar», «TBD»… no es un nombre; y si la obra cambió de destinatario), la regla de ingreso de la obra, que sume, el hito (ya cobrado, ya facturado —por su fila de facturas o por el documento que salió de él—, o marcado como facturado en la ficha sin factura viva aquí: solo se factura un hito pendiente, y si es por una factura que se anuló dice cuál, con su nota de crédito, y qué hacer; cambió; en la obra hay una factura viva de un hito que se borró; está pendiente y ya tuvo una factura que se anuló y todavía lo apunta: se dice, no frena, y al emitir la anulada lo suelta), el contrato (y si con esta factura lo facturado pasa de él), si el hito quizá ya se facturó o se cobró fuera de la app (31-dic: quiza_ya_facturado —una factura de fuera, sin hito, por su monto: frena, y se levanta al emitir con quickbooks_revisado—; y, sin frenar, factura_sin_hito, factura_cobra_de_mas, cobrado_corto y cobrado_sin_factura), la retención (y si es el depósito y lleva retención), un texto que parece español (también la unidad de una línea; y si es la descripción de la línea del hito, que sale también como «Milestone»), el nombre de la obra si parece español (obra_en_espanol: lo lee el cliente; no frena)… Solo lee.';
$mx_l31$;

    v_paso := 'fn_emision_emitir(uuid,text,jsonb)';
    execute $mx_l31$
create or replace function public.fn_emision_emitir(p_documento uuid, p_visto text, p_opciones jsonb default '{}'::jsonb)
returns jsonb
language plpgsql
set search_path = public, pg_temp
as $$
declare
  d        emision_documentos;
  cfg      emision_config;
  v_hoy    date;
  v_sobra  text;
  v_rev    jsonb;
  a        jsonb;
  v_anio   int;
  v_serie  text;
  v_prev   bigint;
  v_salt   jsonb;
  v_num    text;
  v_sec    int;
  v_fid    bigint;
  v_asi    uuid;
  v_asi_n  text;
  v_fc     date;
  v_motivo text;
  v_s1     numeric;
  v_s2     numeric;
  v_s3     numeric;
  v_hito   text;
  v_vista  jsonb;
  v_cont   jsonb;
  v_huella text;
  v_an     record;
  v_k      bigint;
  v_sol    jsonb;
  v_idx    text;
  v_det    text;
begin
  perform fn_emision_exigir_dueno();
  if p_documento is null then
    raise exception using errcode = '22023', message = 'Di qué borrador se emite.';
  end if;
  if p_opciones is not null and jsonb_typeof(p_opciones) <> 'object' then
    raise exception using errcode = '22023', message = 'Las opciones llegan como un objeto JSON.';
  end if;
  select string_agg(k, ', ' order by k) into v_sobra
    from jsonb_object_keys(coalesce(p_opciones, '{}'::jsonb)) k where k not in ('idioma_revisado', 'quickbooks_revisado');
  if v_sobra is not null then
    raise exception using errcode = '22023',
      message = format('Opción desconocida: %s. Las que hay: idioma_revisado y quickbooks_revisado.', v_sobra);
  end if;

  -- 1. El documento, y lo que la emisión mira, tomados antes de mirar nada
  select * into d from emision_documentos where id = p_documento for update;
  if not found then
    raise exception using errcode = '22023', message = 'No existe ese borrador.';
  end if;
  if d.estado <> 'borrador' then
    raise exception using errcode = 'MX008',
      message = format('Ese borrador ya se emitió: es la factura %s del %s%s. No se emite dos veces.', d.numero, fn_emision_dia(d.fecha),
                       case when d.anulado_el is not null then ' (anulada)' else '' end);
  end if;
  -- (la obra: sus emisiones y sus anulaciones, de una en una. La segunda mira lo que dejó la primera)
  perform pg_advisory_xact_lock(820261111, hashtext('obra:' || d.proyecto_id));
  if d.hito_id is not null then
    perform 1 from hitos x where x.id = d.hito_id for update;
    -- (y las facturas ANULADAS que todavía apuntan a ese hito: más abajo lo sueltan)
    perform 1 from facturas f where f.hito_id = d.hito_id and f.estado = 'anulada' order by f.id for update;
  end if;
  if d.forma = 'retencion' then
    perform 1 from facturas f where f.proyecto_id = d.proyecto_id order by f.id for update;
  end if;
  -- (los ajustes, quietos hasta confirmar: lo que se congela es lo que el visto vio)
  select * into cfg from emision_config where id = 1 for share;
  v_hoy := fn_fecha_miami(now());

  -- 2. Es lo que Edgar vio (la vista previa entera: el documento, sus líneas, los ajustes, la fecha, el ordinal, lo
  --    facturado antes y lo retenido a la fecha), y nada lo frena
  v_vista := fn_emision_contenido(d.id, null, null, null);
  if p_visto is null or p_visto is distinct from fn_emision_visto(d.id) then
    raise exception using errcode = 'MX011',
      message = 'El borrador ya no es el que viste (cambió en otra pestaña, cambiaron los ajustes de la factura, entró o se anuló '
                'otra factura de esta obra, o lo miraste otro día): no se emitió nada. Vuelve a mirarlo y emite otra vez.';
  end if;
  -- (31-dic, C-F54) «quiza_ya_facturado» —en la obra hay una factura hecha fuera de la app por el monto de este hito— se
  -- levanta solo con {quickbooks_revisado: true}, el true de JSON y nada más (ni "si" ni 1: es dinero del cliente). Sin
  -- él para con MX011, no con MX008: la pantalla vuelve a leer el borrador, y entonces enseña el aviso en rojo y su
  -- casilla (pudo abrirse antes de que el aviso existiera). El mensaje es corto: el texto largo ya está en el aviso.
  v_rev := fn_emision_revisar(d.id);
  for a in select value from jsonb_array_elements(v_rev) loop
    if (a->>'frena')::boolean
       and not (a->>'codigo' = 'en_espanol' and coalesce((p_opciones->>'idioma_revisado')::boolean, false))
       and not (a->>'codigo' = 'quiza_ya_facturado' and coalesce(p_opciones->'quickbooks_revisado' = 'true'::jsonb, false)) then
      raise exception using
        errcode = case when a->>'codigo' like '%\_cambio' or a->>'codigo' = 'quiza_ya_facturado' then 'MX011' else 'MX008' end,
        message = case when a->>'codigo' = 'quiza_ya_facturado'
                       then 'No se emitió nada: en esta obra hay una factura hecha fuera de la app (en QuickBooks) por el mismo monto '
                            'que este hito. Mira el aviso en rojo de este borrador y vuelve a emitir.'
                       else a->>'texto' end;
    end if;
  end loop;

  -- 3. Su número: el siguiente del año, sin huecos (el trigger de la serie). Las facturas llevan la serie del año
  --    (MXP-AAAA-NNNN); la factura de la retención, que no es una fila de facturas, la suya (MXP-R-AAAA-NNNN): así cada
  --    número de la serie de las facturas ES una fila de facturas.
  v_anio  := extract(year from v_hoy)::int;
  v_serie := case when d.forma = 'retencion' then 'retenciones' else 'facturas' end;
  select coalesce((select c.ultimo from contadores c where c.serie = v_serie || '-' || v_anio), 0) into v_prev;
  perform set_config('mx_emision.escribe', 'emision_serie', true);
  insert into emision_serie (serie, anio, documento_id, creado_por) values (v_serie, v_anio, d.id, auth.uid())
  returning numero, secuencia into v_num, v_sec;
  perform set_config('mx_emision.escribe', '', true);
  -- (los números que la serie saltó porque ya los llevaba una factura hecha fuera de la app: se dicen)
  if v_sec > v_prev + 1 then
    select jsonb_agg(fn_emision_numero(fn_emision_formato(cfg.serie_formato, v_serie), v_anio, k.k) order by k.k) into v_salt
      from generate_series(v_prev::int + 1, v_sec - 1) k(k)
     where not exists (select 1 from emision_serie s where s.serie = v_serie and s.anio = v_anio and s.secuencia = k.k);
  end if;

  -- 4. La factura, ya emitida, y su asiento (el puente de c3, adelantado)
  if d.forma <> 'retencion' then
    -- (una red: el trigger de la serie ya saltó los números que lleva otra factura, de la obra que sea)
    if exists (select 1 from facturas f where f.num = v_num) then
      raise exception using errcode = 'MX008',
        message = format('Ya hay una factura con el número %s (no salió de aquí): no se emitió nada. Avisa antes de seguir.', v_num);
    end if;
    -- EL HITO QUE SE VUELVE A FACTURAR: las filas de facturas ANULADAS que todavía apuntan a este hito lo sueltan (la base de
    -- la app admite una sola fila de facturas por hito, también contando las anuladas), y queda apuntado cuál, de qué hito y
    -- por qué documento. Siguen anuladas, con su nota de crédito y su asiento: su puente no asienta nada por esto (ni el
    -- hito ni el estado entran en su firma) y lo cobrado no cambia.
    if d.forma = 'hito' then
      for v_an in
        select f.id, f.num, f.proyecto_id,
               (select n.numero from notas_credito n where n.anula_a = f.id) as nota,
               exists (select 1 from emision_documentos x where x.factura_id = f.id) as de_la_app
          from facturas f
         where f.hito_id = d.hito_id and f.estado = 'anulada'
         order by f.id
      loop
        update facturas set hito_id = null where id = v_an.id and estado = 'anulada';
        get diagnostics v_k = row_count;
        if v_k <> 1 then
          raise exception using errcode = 'MX008',
            message = format('No se emitió nada (ni se gastó el número %s): la factura anulada %s sigue figurando como la de este hito y '
                             'la base no dejó cambiarlo. Avisa antes de seguir.', v_num, v_an.num);
        end if;
        perform set_config('mx_emision.escribe', 'emision_soltados', true);
        insert into emision_soltados (factura_id, num, hito_id, proyecto_id, nota_credito, de_la_app, documento_id, soltado_por)
        values (v_an.id, v_an.num, d.hito_id, v_an.proyecto_id, v_an.nota, v_an.de_la_app, d.id, auth.uid());
        perform set_config('mx_emision.escribe', '', true);
        v_sol := coalesce(v_sol, '[]'::jsonb)
                 || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object('factura_id', v_an.id, 'numero', v_an.num,
                                                                           'nota_credito', v_an.nota, 'de_la_app', v_an.de_la_app)));
      end loop;
    end if;
    -- (si en este mismo momento entró por otro lado una fila de facturas de este hito, o con este número —la función de
    -- QuickBooks, durante el paralelo—, los índices únicos de facturas paran a la segunda: aquí, dicho en llano)
    -- (QUÉ índice la paró va en el DETALLE del error, fuera del texto en llano: la pantalla no lo enseña, y queda en la
    -- respuesta de la API y en el registro de la base. Si un día la base tuviera otro índice único que la emisión no
    -- cumple, este MX011 saldría siempre: así se sabe cuál es)
    begin
      insert into facturas (proyecto_id, num, fecha, monto, pagada, hito_id, a_contratista, estado, retencion)
      values (d.proyecto_id, v_num, v_hoy, d.monto, false, d.hito_id, d.a_contratista, 'emitida', d.retencion)
      returning id into v_fid;
    exception when unique_violation then
      get stacked diagnostics v_idx = constraint_name, v_det = pg_exception_detail;
      raise exception using errcode = 'MX011',
        message = format('No se emitió nada (ni se gastó el número %s): mientras se emitía entró por otro lado una factura %s (¿se '
                         'facturó a la vez en QuickBooks?). Vuelve a mirar el borrador: si %s, tíralo.', v_num,
                         case when d.forma = 'hito' then 'de este mismo hito, o con ese número' else 'con ese mismo número' end,
                         case when d.forma = 'hito' then 'el hito ya quedó facturado' else 'ya está facturado' end),
        detail  = format('La fila de facturas chocó con el índice único «%s» de la base%s.', coalesce(nullif(v_idx, ''), '(sin nombre)'),
                         coalesce(' (' || nullif(v_det, '') || ')', ''));
    end;
    select f.contabilizado_en into v_asi from facturas f where f.id = v_fid;
    if v_asi is null then
      -- (el puente de c3 corre al confirmar: aquí, ya; y vuelve a quedar diferido)
      set constraints public.trg_puente_facturas_despues immediate;
      set constraints public.trg_puente_facturas_despues deferred;
      select f.contabilizado_en into v_asi from facturas f where f.id = v_fid;
    end if;
    if v_asi is null then
      select pd.motivo into v_motivo from puente_documentos pd where pd.tabla = 'facturas' and pd.documento_id = v_fid::text;
      raise exception using errcode = 'MX008',
        message = format('No se emitió nada (ni se gastó el número %s): el libro no aceptó la factura. %s', v_num,
                         coalesce(v_motivo, 'El puente de las facturas no dijo por qué: mira la bandeja de los puentes en Contabilidad.'));
    end if;
    -- al centavo: 1110 lo que se paga ahora, 1120 lo retenido, y el ingreso
    select coalesce(sum(l.monto) filter (where l.cuenta = fn_emision_cuenta('cxc') and l.partida_tabla = 'facturas'
                                           and l.partida_id = v_fid::text), 0),
           coalesce(sum(l.monto) filter (where l.cuenta = fn_emision_cuenta('retencion_cxc') and l.partida_tabla = 'facturas'
                                           and l.partida_id = v_fid::text), 0),
           coalesce(sum(l.monto) filter (where l.monto < 0), 0)
      into v_s1, v_s2, v_s3
      from asiento_lineas l where l.asiento_id = v_asi;
    if v_s1 <> d.a_pagar or v_s2 <> d.retencion or v_s3 <> -d.monto then
      raise exception using errcode = 'MX001',
        message = format('No se emitió nada: el asiento de la factura %s no es el que toca (por cobrar %s y debía ser %s; retención %s '
                         'y debía ser %s; ingreso %s y debía ser %s). Avisa: no debería pasar.', v_num, v_s1, d.a_pagar, v_s2,
                         d.retencion, -v_s3, d.monto);
    end if;
    select x.numero, x.fecha_contable into v_asi_n, v_fc from asientos x where x.id = v_asi;
  end if;

  -- 5. El hito, como lo mueve el 🧾: a facturado (nunca uno ya cobrado)
  if d.forma = 'hito' then
    update hitos set estado = 'facturado' where id = d.hito_id and estado is distinct from 'cobrado';
    select x.estado into v_hito from hitos x where x.id = d.hito_id;
  end if;

  -- 6. El contenido, congelado, y el sello. Lo que se congela ES lo que se vio, salvo el número: se comprueba (si algo de
  --    la obra cambió entre que se miró y este punto —un cobro, el contrato—, no se emite).
  v_cont := fn_emision_contenido(d.id, v_num, v_hoy, v_fid);
  if (v_cont - 'numero') is distinct from v_vista then
    raise exception using errcode = 'MX011',
      message = 'Algo de la obra cambió mientras se emitía (otra factura, un cobro, el contrato): no se emitió nada. Vuelve a mirar '
                'el borrador y emite otra vez.';
  end if;
  v_huella := encode(sha256(convert_to(v_cont::text, 'UTF8')), 'hex');
  perform set_config('mx_emision.escribe', 'emision_documentos', true);
  update emision_documentos
     set estado = 'emitida', numero = v_num, anio = v_anio, secuencia = v_sec, fecha = v_hoy, vence = v_hoy + cfg.terminos_dias,
         factura_id = v_fid, asiento_id = v_asi, contenido = v_cont, huella = v_huella,
         emitido_el = clock_timestamp(), emitido_por = auth.uid(), actualizado_el = clock_timestamp(), actualizado_por = auth.uid()
   where id = d.id;
  perform set_config('mx_emision.escribe', '', true);

  return jsonb_strip_nulls(jsonb_build_object(
    'documento', d.id, 'estado', 'emitida', 'numero', v_num, 'fecha', v_hoy, 'vence', v_hoy + cfg.terminos_dias,
    'monto', d.monto, 'retencion', d.retencion, 'a_pagar', d.a_pagar,
    'factura_id', v_fid, 'asiento', v_asi_n, 'fecha_contable', v_fc,
    'tardio', case when v_fc is not null and v_fc <> v_hoy
                   then format('El mes de hoy ya estaba cerrado: el asiento entró el %s.', fn_emision_dia(v_fc)) end,
    'hito_id', d.hito_id, 'hito_estado', v_hito, 'huella', v_huella,
    'soltadas', v_sol,
    'saltados', v_salt,
    'aviso', case when v_salt is not null
                  then format('La serie saltó %s: ya lo(s) llevaba una factura hecha fuera de la app (un número no se da dos veces). '
                              'El control de la facturación dice cuál.',
                              (select string_agg(x.x, ', ') from jsonb_array_elements_text(v_salt) x(x))) end,
    'sigue', 'El PDF y el envío: la función de facturas lo pinta con este contenido, lo sube y lo registra.'));
end $$;
$mx_l31$;
    execute $mx_l31$
revoke execute on function public.fn_emision_emitir(uuid, text, jsonb) from public, anon, service_role;
$mx_l31$;
    execute $mx_l31$
grant  execute on function public.fn_emision_emitir(uuid, text, jsonb) to authenticated;
$mx_l31$;
    execute $mx_l31$
comment on function public.fn_emision_emitir(uuid, text, jsonb) is 'c11: emite un borrador, todo o nada: comprueba que es el que Edgar vio (p_visto, la huella de la vista previa entera; si no, MX011) y que nada lo frena (el corte, los datos de la empresa, el hito, la regla de ingreso…: MX008; algo que cambió: MX011; en la obra hay una factura hecha fuera de la app por el monto de este hito y no llega quickbooks_revisado: MX011); le da el siguiente número de su serie del año, sin huecos (saltando el que ya lleve una factura hecha fuera de la app: lo dice en saltados); si el hito ya tuvo una factura que se anuló y todavía lo apunta, esa fila anulada lo suelta (queda apuntado en emision_soltados; sigue anulada) para que entre la nueva; crea la fila de facturas ya emitida (si en ese momento entró por otro lado una del mismo hito o con ese número, MX011, con el índice que chocó en el detalle del error), adelanta el puente de c3 y comprueba su asiento al centavo (si el libro no la acepta, MX008 con el porqué y no queda nada); mueve el hito a facturado; y congela el contenido con su huella (lo que se vio, salvo el número). Dos emisiones de la misma obra van de una en una. p_opciones: {idioma_revisado, quickbooks_revisado} (cada una levanta solo su aviso: en_espanol y quiza_ya_facturado). Devuelve {documento, numero, fecha, vence, monto, retencion, a_pagar, factura_id, asiento, hito_estado, huella, soltadas?: [{factura_id, numero, nota_credito, de_la_app}], saltados?, aviso?}. Solo el dueño.';
$mx_l31$;
  end if;

-- ---------------------------------------------------------------------
-- 3 · LO QUE SE COMPRUEBA EN LA BASE. Si algo no sale como se espera, se
--     para con un error y no queda nada hecho (todo lo pegado va junto).
-- ---------------------------------------------------------------------
  v_paso := 'la comprobación del final'; v_quien := 'la app abierta en algún aparato';
declare
  v_filas text[] := '{}';
  v_n     bigint;
  v_rojo  bigint;
  v_ambar bigint;
begin
  -- las funciones son las de la capa de hoy, letra por letra, con sus permisos y su configuración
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
      message = c_no || format('después de pegarlo, alguna función no es la de la facturación de hoy, o no tiene sus permisos o su configuración. Pega el archivo entero, sin cortarlo, y ejecútalo de una vez; si vuelve a salir, avisa (para quien lo revise: %s).', left(v_x, 900));
  end if;
  -- (y sus comentarios: lo único que un texto con un trozo de menos podía dejar distinto sin que nada de lo de arriba lo viera)
  select string_agg(e.f, ', ' order by e.n) into v_x
    from (select c_com[i][1] as f, c_com[i][2] as h, i as n from generate_subscripts(c_com, 1) i) e
   where md5(regexp_replace(btrim(coalesce(obj_description(to_regprocedure('public.' || e.f), 'pg_proc'), '')), '\s+', ' ', 'g')) is distinct from e.h;
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = c_no || format('después de pegarlo, el comentario de alguna función no es el de la facturación de hoy: al texto le falta un trozo. Pega el archivo entero, sin cortarlo, y ejecútalo de una vez; si vuelve a salir, avisa (para quien lo revise: %s).', left(v_x, 900));
  end if;
  -- (ninguna función de más, y ninguna más con permisos de dueño de la base)
  if v_fn is distinct from (select count(*) from pg_proc p where p.pronamespace = 'public'::regnamespace)
     or v_secdef is distinct from (select count(*) from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prosecdef) then
    raise exception using errcode = 'MX000',
      message = c_no || 'después de pegarlo no hay las mismas funciones que antes, o hay más con permisos de dueño de la base, y este arreglo no trae ninguna nueva. Espera un minuto y vuelve a pegarlo (pudo ser otro pegado a la vez); si vuelve a salir, avisa.';
  end if;
  v_filas := v_filas || case when v_ya then 'ok: ya tenía este arreglo (al preparar la factura de un hito, la app ya mira las facturas de esa obra hechas fuera de la app y «Cobrado»): no se cambió nada'
                             else 'ok: PUESTO: desde ahora, al preparar la factura de un hito, la app mira antes las facturas de esa obra hechas fuera de la app (en QuickBooks) y «Cobrado», y avisa si ese hito puede estar ya facturado o cobrado' end;
  v_filas := v_filas || format('ok: las %s funciones de este arreglo son las de la facturación de hoy, con sus permisos, su configuración y su comentario: ninguna función nueva, ninguna con permisos de dueño de la base y ninguna para quien no tiene sesión. Este archivo no registró, emitió ni cambió ninguna factura, borrador, hito ni «Cobrado»',
                               array_length(c_esperado, 1));
  -- las demás funciones de la facturación: no se tocan; se dice si alguna no es la de su archivo
  select count(*), string_agg(e.f || case when p.oid is null then ' (no está)' else '' end, ', ' order by e.n)
    into v_n, v_x
    from (select c_resto[i][1] as f, c_resto[i][2] as h, i as n from generate_subscripts(c_resto, 1) i) e
    left join pg_proc p on p.oid = to_regprocedure('public.' || e.f)
   where p.oid is null or md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) <> e.h;
  v_filas := v_filas || case when v_n = 0 then format('ok: lo demás de la facturación (sus otras %s funciones) está como lo deja su archivo', array_length(c_resto, 1))
                             else format('ok: lo demás de la facturación no lo tocó este arreglo. OJO: ya ANTES de pegar, %s de sus otras %s funciones no %s su archivo (no lo hizo este arreglo, y lo de arriba quedó puesto). Avisa (para quien lo revise: %s)',
                                         v_n, array_length(c_resto, 1), case when v_n = 1 then 'estaba como la deja' else 'estaban como las deja' end, left(v_x, 600)) end;
  -- el control de la facturación dice lo mismo que antes de pegar
  select count(*) || ' controles: ' || coalesce('ya antes de pegar no estaba en verde ' || string_agg(format('el %s (%s)', k.orden, case when k.nivel = 'cuadre' then 'en rojo' else 'un aviso' end), ', ' order by k.orden) filter (where not k.ok), 'todos en verde')
    into v_x from public.fn_emision_control() k;
  if v_x is distinct from v_control then
    raise exception using errcode = 'MX000',
      message = c_no || format('con lo de este arreglo el control de la facturación no dice lo mismo que antes de pegar. Espera un minuto y vuelve a pegarlo, con la app cerrada; si vuelve a salir, avisa (para quien lo revise: antes, «%s»; después, «%s»).', left(v_control, 400), left(v_x, 400));
  end if;
  v_filas := v_filas || format('ok: el control de la facturación dice lo mismo que antes de pegar (%s%s)', v_x,
                               case when v_x like '%no estaba en verde%' then ': no lo hizo este arreglo; se ve arriba en Contabilidad → Facturas' else '' end);
  -- la revisión nueva, probada con los borradores de hito que hay (solo lee): si fallara con lo guardado, no entra nada
  v_paso := 'la revisión nueva, probada con los borradores que hay';
  select count(*), count(*) filter (where r.rojo), count(*) filter (where r.ambar and not r.rojo)
    into v_n, v_rojo, v_ambar
    from (select exists (select 1 from jsonb_array_elements(a.av) y where y->>'codigo' = 'quiza_ya_facturado') as rojo,
                 exists (select 1 from jsonb_array_elements(a.av) y
                          where y->>'codigo' in ('factura_sin_hito', 'factura_cobra_de_mas', 'cobrado_corto', 'cobrado_sin_factura')) as ambar
            from public.emision_documentos d
           cross join lateral (select public.fn_emision_revisar(d.id) as av) a
           where d.estado = 'borrador' and d.forma = 'hito') r;
  v_filas := v_filas || case
    when v_n = 0 then text 'ok: HOY no hay ningún borrador de la factura de un hito. Cuando prepares una, si en su obra hay una factura hecha fuera de la app (en QuickBooks) por el mismo monto y sin unir a ningún hito, el borrador lo dirá en rojo, con cuál es y qué hacer'
    else format('ok: HOY hay %s de la factura de un hito: %s',
                case when v_n = 1 then '1 borrador' else v_n || ' borradores' end,
                case when v_rojo = 0 and v_ambar = 0 then case when v_n = 1 then 'no sale con ninguno de los avisos nuevos' else 'ninguno sale con los avisos nuevos' end
                     else concat_ws('; y ',
                            case when v_rojo > 0 then format('%s con el aviso en ROJO (en su obra hay una factura hecha fuera de la app por su mismo monto: ábrelo en Contabilidad → Facturas y haz lo que dice antes de emitir)',
                                                             case when v_rojo = 1 then '1 sale' else v_rojo || ' salen' end) end,
                            case when v_ambar > 0 then format('%s con un aviso en amarillo de los nuevos (dice qué mirar, y deja emitir)',
                                                              case when v_ambar = 1 then '1 sale' else v_ambar || ' salen' end) end) end) end;
  v_filas := v_filas || text 'ok: FALTA, si no lo miraste antes de pegar esto: que la app de cada teléfono y computadora donde se factura ya sea la nueva (se cierra y se abre otra vez). Si un borrador sale con ese aviso en rojo y al emitir no aparece la casilla «Ya miré en QuickBooks: no es este hito», es que ese aparato tiene la app de antes: ciérrala y ábrela otra vez. Mientras tanto ese hito no se puede emitir ahí; lo demás sigue igual';
  perform set_config('mx_l31.filas', array_to_string(v_filas, chr(10)), true);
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
end $mx_l31_todo$; (select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado from (select 1) x left join lateral unnest(string_to_array(nullif(current_setting('mx_l31.filas', true), ''), chr(10))) with ordinality as t(fila, n) on true order by t.n);
