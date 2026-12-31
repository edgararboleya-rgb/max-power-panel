do $mx_l31_todo$
declare
  c_no    constant text := 'El arreglo del 31-dic («el hito que quizá ya se facturó en QuickBooks») NO se aplicó, no se tocó nada: ';
  -- (para decir en llano qué estorbaba si la base estaba ocupada; y, si falla algo que nadie esperaba, en qué paso fue)
  v_quien text := 'la app abierta en algún aparato';
  v_paso  text := 'lo que se mira antes de tocar nada';
  -- cada función que se pone: su firma; la huella de su cuerpo con lo del 9-dic y la de hoy; sus permisos, que no cambian (cuatro
  -- letras: con permisos de dueño de la base, para quien no tiene sesión, para el dueño con sesión, para el servicio); y su configuración
  c_esperado constant text[][] := array[
@@ESPERADO@@];
  -- la huella del texto de cada comentario que se pone
  c_com   constant text[][] := array[
@@COMENTARIOS@@];
  -- las demás funciones de la facturación, con la huella de su cuerpo en la capa de hoy: no se tocan; al final se dice si alguna no
  -- es la suya
  c_resto constant text[][] := array[
@@RESTO@@];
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
  foreach v_x in array array[@@DEBAJO@@] loop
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
@@FUNCIONES@@
  end if;
