-- =====================================================================
-- Arreglo B1 (14-dic-2026): LAS POLICIES DE LA APP PREGUNTAN «¿ES EL
-- DUEÑO?» UNA VEZ POR CONSULTA, NO UNA VEZ POR FILA. Para la base de
-- Supabase, tal como estaba el 14-dic (se puede pegar antes o después de
-- los arreglos de esa semana: ninguno toca estas policies). Se pega ENTERO
-- en el SQL Editor y se ejecuta (Run) de una vez. Pegarlo dos veces no
-- cambia nada. Mejor con la app quieta (ver «SI SALE 55P03»).
--
-- POR QUÉ. Muchas tablas de la app (proyectos, recibos, materiales,
-- horas, perfiles, pendientes, eventos, el catálogo, las fotos, los
-- documentos…) y las del plan de cuentas (c1: cuentas y su historial)
-- dejan leer o escribir según tres preguntas: «¿es el dueño?»
-- (es_dueno()), «¿está activo?» (es_activo()) y «¿quién pide?»
-- (auth.uid()). Escritas así, sueltas, Postgres las hace UNA VEZ POR FILA:
-- la Bandeja (v_contador_bandeja) preguntaba 23 mil veces «¿es el dueño?»
-- porque lee las 57 obras una vez por cada fila de la Bandeja (543). La
-- respuesta no cambia de una fila a otra (depende de quién pide, no de la
-- fila), y escrita como «(select es_dueno())» Postgres la hace una sola
-- vez por consulta y la usa en todas las filas. En el banco, con el
-- volumen de producción, la Bandeja pasa de unos 220 a unos 55 ms de CPU
-- (31 llamadas), y cada lectura de esas tablas (las del arranque de la
-- app) ahorra una llamada por fila. Lo demás de la base ya se escribió así
-- (c2, c3, c4, c6 y siguientes, y la nómina).
--
-- QUÉ HACE. En 112 policies de 67 tablas, envuelve cada llamada suelta a
-- es_dueno(), es_activo() o auth.uid() (171 en total) en «(select …)», y
-- nada más: la misma tabla, el mismo nombre, lo mismo que permite (cmd),
-- a quién (roles), si es permisiva, y la misma condición letra por letra.
-- Las llamadas que ya iban envueltas se quedan como estaban (no se
-- envuelven dos veces), y nada que dependa de la fila ni ninguna función
-- con argumentos se toca. No toca ninguna función, tabla, permiso ni dato.
--   La lista de abajo («0 · LA LISTA») sale de pg_policies de producción
--   del 14-dic (solo lectura): de cada policy, cómo estaba («antes») y
--   cómo queda («después»: su «antes» con cada llamada suelta —fuera de
--   cualquier «( SELECT …)»— envuelta, como la escribe Postgres).
--   Las otras 221 policies de public no se tocan: ya van una vez por
--   consulta. Entre ellas, las 42 de nómina que marca el asesor de
--   Supabase («auth_rls_initplan»): ya llevan «( SELECT es_dueno() …)» y
--   «( SELECT (auth.jwt() ->> 'aal'::text))», y el asesor las marca por
--   el texto, no porque vayan por fila. Y las 3 de costos_revision, que
--   ya van dentro de su «(select coalesce(es_dueno(), false))».
--
-- ANTES DE TOCAR NADA mira que cada una de las 112 esté EXACTAMENTE como
-- estaba en producción el 14-dic (su using y su with check letra por
-- letra, su cmd, sus roles y si es permisiva) o ya envuelta (si se pega
-- otra vez). Si una no, para con MX000, dice cuál y no toca nada: alguien
-- la cambió, y este arreglo la pisaría. Si ya estaban todas envueltas,
-- dice «ya estaba» y no toca nada.
--
-- AL FINAL, en la misma transacción, comprueba: que cada policy tocada
-- dice lo mismo que antes (quitando el envoltorio «( SELECT f() AS f)»,
-- su using y su with check son iguales letra por letra a los de antes) y
-- no le queda ninguna llamada suelta; que las demás policies de public no
-- cambiaron; y que el dueño y una persona activa del equipo ven en cada
-- una de las 67 tablas las mismas filas que antes (cuántas). Enseña filas
-- que empiezan por «ok:»; si algo no sale, para con MX000 y no queda nada
-- hecho.
--
-- SI SALE 55P03 («lock timeout»): cambiar una policy pide un momento la
-- tabla entera, y si la app la estaba leyendo el pegado espera como mucho
-- medio segundo y se para, sin tocar nada. Se vuelve a pegar en un minuto,
-- mejor con la app cerrada.
--
-- DESPUÉS: nada. La app no cambia. c1-plan-de-cuentas.sql ya crea las de
-- cuentas así: volver a pegarlo no deshace este arreglo.
-- =====================================================================
set local lock_timeout = '500ms';
-- (el texto de las policies se compara tal como lo escribe Postgres, y eso
-- depende del search_path: el del SQL Editor, fijo)
set local search_path = public, extensions;

-- ---------------------------------------------------------------------
-- 0 · LA LISTA: las 112 policies, cómo estaban el 14-dic y cómo quedan.
-- ---------------------------------------------------------------------
create temp table _rls_una_vez (
  tabla         text not null,
  politica      text not null,
  cmd           text not null,
  roles         text not null,
  permisiva     text not null,
  using_antes   text,
  check_antes   text,
  using_despues text,
  check_despues text,
  primary key (tabla, politica)
) on commit drop;
insert into _rls_una_vez values
  ('alcance_lecturas', 'dueno borra las lecturas', 'DELETE', '{authenticated}', 'PERMISSIVE', 'es_dueno()', null, '( SELECT es_dueno() AS es_dueno)', null),
  ('alcance_lecturas', 'dueno ve las lecturas', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_dueno()', null, '( SELECT es_dueno() AS es_dueno)', null),
  ('alcance_puntos', 'dueno maneja puntos', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('alcance_puntos', 'equipo agrega puntos', 'INSERT', '{authenticated}', 'PERMISSIVE', null, 'es_activo()', null, '( SELECT es_activo() AS es_activo)'),
  ('alcance_puntos', 'equipo palomea puntos', 'UPDATE', '{authenticated}', 'PERMISSIVE', 'es_activo()', 'es_activo()', '( SELECT es_activo() AS es_activo)', '( SELECT es_activo() AS es_activo)'),
  ('alcance_puntos', 'leer puntos', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_activo()', null, '( SELECT es_activo() AS es_activo)', null),
  ('alcances', 'alcances solo dueno', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('alertas_silencio', 'dueno maneja silencios', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('alias_takeoff', 'alias solo dueno', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('asistente_ajustes', 'dueno cambia los ajustes', 'UPDATE', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('asistente_ajustes', 'dueno ve los ajustes', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_dueno()', null, '( SELECT es_dueno() AS es_dueno)', null),
  ('asistente_memoria', 'dueno lee la memoria del asistente', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_dueno()', null, '( SELECT es_dueno() AS es_dueno)', null),
  ('asistente_uso', 'dueno ve el gasto del asistente', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_dueno()', null, '( SELECT es_dueno() AS es_dueno)', null),
  ('cambios_solicitados', 'cambios_solicitados_dueno', 'ALL', '{public}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('catalogo_items', 'catalogo solo dueno', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('catalogo_items_respaldo_20260916', 'solo_dueno_lee', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_dueno()', null, '( SELECT es_dueno() AS es_dueno)', null),
  ('catalogo_items_respaldo_ced_20260916', 'solo_dueno_lee', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_dueno()', null, '( SELECT es_dueno() AS es_dueno)', null),
  ('cobros_pendientes', 'cobros_pendientes_dueno', 'ALL', '{public}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('codigos_partida', 'dueno maneja codigos', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('config_estimador', 'config solo dueno', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('contratista_llaves', 'llaves de contratista solo dueno', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('contratistas', 'contratistas solo dueno', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('costos_equipo', 'costos solo dueno', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('cuentas', 'cuentas_dueno', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_dueno()', null, '( SELECT es_dueno() AS es_dueno)', null),
  ('cuentas_historial', 'cuentas_historial_dueno', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_dueno()', null, '( SELECT es_dueno() AS es_dueno)', null),
  ('decisiones_cliente', 'dueno maneja decisiones', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('decisiones_cliente', 'leer decisiones', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_activo()', null, '( SELECT es_activo() AS es_activo)', null),
  ('diario', 'dueno maneja diario', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('diario', 'leer diario', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_activo()', null, '( SELECT es_activo() AS es_activo)', null),
  ('documentos', 'docs solo dueno', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('documentos', 'rfis los ven todos', 'SELECT', '{authenticated}', 'PERMISSIVE', '(es_activo() AND (clase = ''rfi''::text))', null, '(( SELECT es_activo() AS es_activo) AND (clase = ''rfi''::text))', null),
  ('documentos_empresa', 'dueno maneja docs empresa', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('documentos_empresa', 'equipo lee docs empresa', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_activo()', null, '( SELECT es_activo() AS es_activo)', null),
  ('ensamble_items', 'ensamble items solo dueno', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('ensambles', 'ensambles solo dueno', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('escenarios', 'escenarios solo dueno', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('estimado_ensambles', 'est ensambles solo dueno', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('estimado_items', 'estimado items solo dueno', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('estimado_items_respaldo_20260916', 'solo_dueno_lee', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_dueno()', null, '( SELECT es_dueno() AS es_dueno)', null),
  ('estimados', 'estimados solo dueno', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('estimados_respaldo_20260916', 'solo_dueno_lee', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_dueno()', null, '( SELECT es_dueno() AS es_dueno)', null),
  ('eventos', 'agregar eventos', 'INSERT', '{authenticated}', 'PERMISSIVE', null, '((autor_id = ( SELECT auth.uid() AS uid)) AND es_activo())', null, '((autor_id = ( SELECT auth.uid() AS uid)) AND ( SELECT es_activo() AS es_activo))'),
  ('eventos', 'dueno borra eventos', 'DELETE', '{authenticated}', 'PERMISSIVE', 'es_dueno()', null, '( SELECT es_dueno() AS es_dueno)', null),
  ('eventos', 'dueno edita eventos', 'UPDATE', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('eventos', 'leer eventos', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_activo()', null, '( SELECT es_activo() AS es_activo)', null),
  ('externos_equipo', 'ayudantes solo dueno', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('facturas', 'facturas solo dueno', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('finanzas_proyecto', 'finanzas solo dueno', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('fotos', 'autor corrige su foto', 'UPDATE', '{authenticated}', 'PERMISSIVE', '((autor_id = ( SELECT auth.uid() AS uid)) AND es_activo())', '((autor_id = ( SELECT auth.uid() AS uid)) AND es_activo())', '((autor_id = ( SELECT auth.uid() AS uid)) AND ( SELECT es_activo() AS es_activo))', '((autor_id = ( SELECT auth.uid() AS uid)) AND ( SELECT es_activo() AS es_activo))'),
  ('fotos', 'dueno borra fotos', 'DELETE', '{authenticated}', 'PERMISSIVE', 'es_dueno()', null, '( SELECT es_dueno() AS es_dueno)', null),
  ('fotos', 'dueno cambia fotos', 'UPDATE', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('fotos', 'leer fotos', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_activo()', null, '( SELECT es_activo() AS es_activo)', null),
  ('fotos', 'subir mis fotos', 'INSERT', '{authenticated}', 'PERMISSIVE', null, '((autor_id = ( SELECT auth.uid() AS uid)) AND es_activo() AND ((portal IS NOT TRUE) OR es_dueno()))', null, '((autor_id = ( SELECT auth.uid() AS uid)) AND ( SELECT es_activo() AS es_activo) AND ((portal IS NOT TRUE) OR ( SELECT es_dueno() AS es_dueno)))'),
  ('gastos_generales', 'generales solo dueno', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('gestiones', 'agregar gestiones', 'INSERT', '{authenticated}', 'PERMISSIVE', null, '((autor_id = ( SELECT auth.uid() AS uid)) AND es_activo())', null, '((autor_id = ( SELECT auth.uid() AS uid)) AND ( SELECT es_activo() AS es_activo))'),
  ('gestiones', 'dueno borra gestiones', 'DELETE', '{authenticated}', 'PERMISSIVE', 'es_dueno()', null, '( SELECT es_dueno() AS es_dueno)', null),
  ('gestiones', 'dueno maneja gestiones', 'UPDATE', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('gestiones', 'leer gestiones', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_activo()', null, '( SELECT es_activo() AS es_activo)', null),
  ('hitos', 'hitos solo dueno', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('horas', 'borrar horas', 'DELETE', '{authenticated}', 'PERMISSIVE', 'es_dueno()', null, '( SELECT es_dueno() AS es_dueno)', null),
  ('horas', 'corregir horas', 'UPDATE', '{authenticated}', 'PERMISSIVE', '(es_dueno() OR ((usuario_id = ( SELECT auth.uid() AS uid)) AND es_activo()))', '(es_dueno() OR ((usuario_id = ( SELECT auth.uid() AS uid)) AND es_activo()))', '(( SELECT es_dueno() AS es_dueno) OR ((usuario_id = ( SELECT auth.uid() AS uid)) AND ( SELECT es_activo() AS es_activo)))', '(( SELECT es_dueno() AS es_dueno) OR ((usuario_id = ( SELECT auth.uid() AS uid)) AND ( SELECT es_activo() AS es_activo)))'),
  ('horas', 'leer horas', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_activo()', null, '( SELECT es_activo() AS es_activo)', null),
  ('horas', 'reportar mis horas', 'INSERT', '{authenticated}', 'PERMISSIVE', null, '((usuario_id = ( SELECT auth.uid() AS uid)) AND es_activo())', null, '((usuario_id = ( SELECT auth.uid() AS uid)) AND ( SELECT es_activo() AS es_activo))'),
  ('horas_estimadas_fase', 'leer horas_estimadas_fase', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_activo()', null, '( SELECT es_activo() AS es_activo)', null),
  ('horas_tareas', 'el dueno corrige horas_tareas', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('horas_tareas', 'leer horas_tareas', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_activo()', null, '( SELECT es_activo() AS es_activo)', null),
  ('ia_lecciones_conteo', 'lecciones: borrar las mías', 'DELETE', '{authenticated}', 'PERMISSIVE', '(dueno = auth.uid())', null, '(dueno = ( SELECT auth.uid() AS uid))', null),
  ('ia_lecciones_conteo', 'lecciones: cambiar las mías', 'UPDATE', '{authenticated}', 'PERMISSIVE', '(dueno = auth.uid())', '(dueno = auth.uid())', '(dueno = ( SELECT auth.uid() AS uid))', '(dueno = ( SELECT auth.uid() AS uid))'),
  ('ia_lecciones_conteo', 'lecciones: crear las mías', 'INSERT', '{authenticated}', 'PERMISSIVE', null, '(dueno = auth.uid())', null, '(dueno = ( SELECT auth.uid() AS uid))'),
  ('ia_lecciones_conteo', 'lecciones: ver las mías', 'SELECT', '{authenticated}', 'PERMISSIVE', '(dueno = auth.uid())', null, '(dueno = ( SELECT auth.uid() AS uid))', null),
  ('ia_propuestas', 'dueno lee ia_propuestas', 'SELECT', '{authenticated}', 'PERMISSIVE', 'COALESCE(es_dueno(), false)', null, 'COALESCE(( SELECT es_dueno() AS es_dueno), false)', null),
  ('inspecciones', 'dueno maneja inspecciones', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('inspecciones', 'leer inspecciones', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_activo()', null, '( SELECT es_activo() AS es_activo)', null),
  ('jurisdicciones', 'dueno maneja jurisdicciones', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('lev_cuartos', 'levc_dueno', 'ALL', '{public}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('lev_recetas', 'levr_dueno', 'ALL', '{public}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('levantamientos', 'lev_dueno', 'ALL', '{public}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('materiales', 'agregar materiales', 'INSERT', '{authenticated}', 'PERMISSIVE', null, '((autor_id = ( SELECT auth.uid() AS uid)) AND es_activo())', null, '((autor_id = ( SELECT auth.uid() AS uid)) AND ( SELECT es_activo() AS es_activo))'),
  ('materiales', 'dueno borra materiales', 'DELETE', '{authenticated}', 'PERMISSIVE', 'es_dueno()', null, '( SELECT es_dueno() AS es_dueno)', null),
  ('materiales', 'dueno maneja materiales', 'UPDATE', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('materiales', 'materiales solo dueno', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_dueno()', null, '( SELECT es_dueno() AS es_dueno)', null),
  ('mensajes', 'dueno borra mensajes', 'DELETE', '{authenticated}', 'PERMISSIVE', 'es_dueno()', null, '( SELECT es_dueno() AS es_dueno)', null),
  ('mensajes', 'escribir mensajes', 'INSERT', '{authenticated}', 'PERMISSIVE', null, E'(es_activo() AND (autor_id = ( SELECT auth.uid() AS uid)) AND ((destinatario_id IS NOT NULL) OR (EXISTS ( SELECT 1\n   FROM perfiles p\n  WHERE ((p.id = ( SELECT auth.uid() AS uid)) AND COALESCE(p.en_grupo, true))))))', null, E'(( SELECT es_activo() AS es_activo) AND (autor_id = ( SELECT auth.uid() AS uid)) AND ((destinatario_id IS NOT NULL) OR (EXISTS ( SELECT 1\n   FROM perfiles p\n  WHERE ((p.id = ( SELECT auth.uid() AS uid)) AND COALESCE(p.en_grupo, true))))))'),
  ('mensajes', 'leer mensajes', 'SELECT', '{authenticated}', 'PERMISSIVE', E'(es_activo() AND (((destinatario_id IS NULL) AND (EXISTS ( SELECT 1\n   FROM perfiles p\n  WHERE ((p.id = ( SELECT auth.uid() AS uid)) AND COALESCE(p.en_grupo, true))))) OR (autor_id = ( SELECT auth.uid() AS uid)) OR (destinatario_id = ( SELECT auth.uid() AS uid))))', null, E'(( SELECT es_activo() AS es_activo) AND (((destinatario_id IS NULL) AND (EXISTS ( SELECT 1\n   FROM perfiles p\n  WHERE ((p.id = ( SELECT auth.uid() AS uid)) AND COALESCE(p.en_grupo, true))))) OR (autor_id = ( SELECT auth.uid() AS uid)) OR (destinatario_id = ( SELECT auth.uid() AS uid))))', null),
  ('modelo_precios', 'dueno ve los precios', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_dueno()', null, '( SELECT es_dueno() AS es_dueno)', null),
  ('pendientes', 'agregar pendientes', 'INSERT', '{authenticated}', 'PERMISSIVE', null, '((autor_id = ( SELECT auth.uid() AS uid)) AND es_activo())', null, '((autor_id = ( SELECT auth.uid() AS uid)) AND ( SELECT es_activo() AS es_activo))'),
  ('pendientes', 'dueno borra pendientes', 'DELETE', '{authenticated}', 'PERMISSIVE', 'es_dueno()', null, '( SELECT es_dueno() AS es_dueno)', null),
  ('pendientes', 'dueno resuelve', 'UPDATE', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('pendientes', 'equipo maneja pendientes', 'UPDATE', '{authenticated}', 'PERMISSIVE', 'es_activo()', 'es_activo()', '( SELECT es_activo() AS es_activo)', '( SELECT es_activo() AS es_activo)'),
  ('pendientes', 'leer pendientes', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_activo()', null, '( SELECT es_activo() AS es_activo)', null),
  ('perfiles', 'dueno agrega perfiles', 'INSERT', '{authenticated}', 'PERMISSIVE', null, 'es_dueno()', null, '( SELECT es_dueno() AS es_dueno)'),
  ('perfiles', 'dueno edita perfiles', 'UPDATE', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('perfiles', 'leer perfiles', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_activo()', null, '( SELECT es_activo() AS es_activo)', null),
  ('planos_proyectos', 'planos: borrar los míos', 'DELETE', '{authenticated}', 'PERMISSIVE', '(dueno = auth.uid())', null, '(dueno = ( SELECT auth.uid() AS uid))', null),
  ('planos_proyectos', 'planos: cambiar los míos', 'UPDATE', '{authenticated}', 'PERMISSIVE', '(dueno = auth.uid())', '(dueno = auth.uid())', '(dueno = ( SELECT auth.uid() AS uid))', '(dueno = ( SELECT auth.uid() AS uid))'),
  ('planos_proyectos', 'planos: crear los míos', 'INSERT', '{authenticated}', 'PERMISSIVE', null, '(dueno = auth.uid())', null, '(dueno = ( SELECT auth.uid() AS uid))'),
  ('planos_proyectos', 'planos: ver los míos', 'SELECT', '{authenticated}', 'PERMISSIVE', '(dueno = auth.uid())', null, '(dueno = ( SELECT auth.uid() AS uid))', null),
  ('portal_llaves', 'llaves solo dueno', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('portal_visitas', 'dueno ve visitas', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_dueno()', null, '( SELECT es_dueno() AS es_dueno)', null),
  ('precios_observados', 'dueno precios', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('propuesta_opciones', 'propuesta_opciones_dueno', 'ALL', '{public}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('propuestas', 'propuestas_dueno', 'ALL', '{public}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('proyectos', 'editar proyectos', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('proyectos', 'leer proyectos', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_dueno()', null, '( SELECT es_dueno() AS es_dueno)', null),
  ('qb_llamadas', 'qb_llamadas_dueno', 'ALL', '{public}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('recibos', 'dueno borra recibos', 'DELETE', '{authenticated}', 'PERMISSIVE', 'es_dueno()', null, '( SELECT es_dueno() AS es_dueno)', null),
  ('recibos', 'dueno maneja recibos', 'UPDATE', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('recibos', 'recibos solo dueno', 'SELECT', '{authenticated}', 'PERMISSIVE', 'es_dueno()', null, '( SELECT es_dueno() AS es_dueno)', null),
  ('recibos', 'subir recibos', 'INSERT', '{authenticated}', 'PERMISSIVE', null, '((autor_id = ( SELECT auth.uid() AS uid)) AND es_activo())', null, '((autor_id = ( SELECT auth.uid() AS uid)) AND ( SELECT es_activo() AS es_activo))'),
  ('textos_legales', 'textos_legales_dueno', 'ALL', '{public}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('textos_vistos', 'textos_vistos_dueno', 'ALL', '{public}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)'),
  ('trabajos_externos', 'externos solo dueno', 'ALL', '{authenticated}', 'PERMISSIVE', 'es_dueno()', 'es_dueno()', '( SELECT es_dueno() AS es_dueno)', '( SELECT es_dueno() AS es_dueno)');

-- ---------------------------------------------------------------------
-- 1 · LO QUE SE ESPERA ANTES (solo lee).
-- ---------------------------------------------------------------------
do $$
declare
  v_x     text;
  v_mal   text;
  v_n     int;
  v_ya    int;
  v_tot   int;
  v_ed    boolean;
  v_dueno uuid;
  v_eq    uuid;
  v_ven   text := '';
  v_jwt   text := current_setting('request.jwt.claims', true);
  v_sub   text := current_setting('request.jwt.claim.sub', true);
  r       record;
  q       uuid;
begin
  -- Las tres preguntas existen, sin argumentos, y no cambian dentro de una consulta (STABLE): por eso se pueden hacer una vez.
  if to_regprocedure('public.es_dueno()') is null or to_regprocedure('public.es_activo()') is null
     or to_regprocedure('auth.uid()') is null then
    raise exception using errcode = 'MX000',
      message = 'El arreglo B1 NO se aplicó, no se tocó nada: esta base no tiene es_dueno(), es_activo() o auth.uid(). ¿Es la base de la app?';
  end if;
  select string_agg(p.oid::regprocedure::text, ', ' order by p.oid::regprocedure::text) into v_x
    from pg_proc p
   where p.oid in ('public.es_dueno()'::regprocedure, 'public.es_activo()'::regprocedure, 'auth.uid()'::regprocedure)
     and p.provolatile not in ('s', 'i');
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo B1 NO se aplicó, no se tocó nada: %s ya no es STABLE (alguien la cambió): con ella, preguntar una vez '
                       'por consulta podría no dar lo mismo que una vez por fila. Avisa antes de seguir.', v_x);
  end if;
  -- (la guarda del libro, si está: sin el libro estas policies también existen, y entonces cambiarlas ya pide ser su dueño)
  if to_regprocedure('public.fn_desde_editor()') is not null then
    execute 'select public.fn_desde_editor()' into v_ed;
    if v_ed is not true then
      raise exception using errcode = 'MX000',
        message = 'El arreglo B1 NO se aplicó, no se tocó nada: se pega en el SQL Editor de Supabase.';
    end if;
  end if;
  -- Cambiar una policy pide ser el dueño de su tabla (en Supabase, postgres): si no, se dice antes de tocar nada.
  select string_agg(distinct format('%s (de %s)', c.relname, pg_get_userbyid(c.relowner)), ', ') into v_x
    from _rls_una_vez l join pg_class c on c.oid = to_regclass('public.' || quote_ident(l.tabla))
   where not pg_has_role(c.relowner, 'member');
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo B1 NO se aplicó, no se tocó nada: estas tablas no son de este usuario (%s), y sus policies no se '
                       'pueden cambiar desde aquí: %s. Pégalo en el SQL Editor de Supabase.', current_user, left(v_x, 800));
  end if;
  -- Cada una de la lista, como estaba el 14-dic o ya envuelta. Si no, se dice cuál y por qué.
  select count(*), string_agg(format('«%s» de %s (%s)', l.politica, l.tabla,
                                     case when p.policyname is null then 'no existe'
                                          when p.cmd <> l.cmd or p.roles::text <> l.roles or p.permissive <> l.permisiva
                                            then format('es %s %s para %s; el 14-dic era %s %s para %s', p.permissive, p.cmd, p.roles,
                                                        l.permisiva, l.cmd, l.roles)
                                          else format('dice using %s with check %s', coalesce(p.qual, '-'), coalesce(p.with_check, '-')) end),
                              '; ' order by l.tabla, l.politica)
    into v_n, v_mal
    from _rls_una_vez l
    left join pg_policies p on p.schemaname = 'public' and p.tablename = l.tabla and p.policyname = l.politica
   where p.policyname is null or p.cmd <> l.cmd or p.roles::text <> l.roles or p.permissive <> l.permisiva
      or not ((p.qual is not distinct from l.using_antes and p.with_check is not distinct from l.check_antes)
              or (p.qual is not distinct from l.using_despues and p.with_check is not distinct from l.check_despues));
  if v_n > 0 then
    raise exception using errcode = 'MX000',
      message = format('El arreglo B1 NO se aplicó, no se tocó nada: %s de las 112 policies no %s como estaba%s en producción el 14-dic '
                       'ni ya envuelta%s: %s. Alguien %s, y este arreglo %s. Avisa antes de seguir.',
                       v_n, case when v_n = 1 then 'está' else 'están' end, case when v_n = 1 then '' else 'n' end,
                       case when v_n = 1 then '' else 's' end, left(v_mal, 1500),
                       case when v_n = 1 then 'la cambió' else 'las cambió' end, case when v_n = 1 then 'la pisaría' else 'las pisaría' end);
  end if;
  select count(*), count(*) filter (where p.qual is not distinct from l.using_despues and p.with_check is not distinct from l.check_despues)
    into v_tot, v_ya
    from _rls_una_vez l
    join pg_policies p on p.schemaname = 'public' and p.tablename = l.tabla and p.policyname = l.politica;
  perform set_config('mx_b1.ya', v_ya::text, true);
  -- La foto de las demás policies de public: al final tienen que seguir igual.
  perform set_config('mx_b1.otras', (
    select count(*) || ':' || coalesce(md5(string_agg(concat_ws('|', p.tablename, p.policyname, p.cmd, p.roles::text, p.permissive,
                                                                coalesce(p.qual, '-'), coalesce(p.with_check, '-')), chr(10)
                                                      order by p.tablename, p.policyname)), '')
      from pg_policies p
     where p.schemaname = 'public'
       and not exists (select 1 from _rls_una_vez l where l.tabla = p.tablename and l.politica = p.policyname)), true);
  -- Lo que ven el dueño y una persona activa del equipo en cada tabla (cuántas filas). Al final tiene que ser lo mismo.
  -- (como la app: hace falta poder ponerse su rol; el SQL Editor de Supabase puede. Si no, no se cuenta y se dice)
  if pg_has_role('authenticated', 'member') then
    select p.id into v_dueno from public.perfiles p where p.rol = 'dueno' and coalesce(p.activo, true) order by p.creado, p.id limit 1;
    select p.id into v_eq from public.perfiles p where p.rol is distinct from 'dueno' and coalesce(p.activo, true) order by p.creado, p.id limit 1;
  end if;
  for r in select distinct l.tabla from _rls_una_vez l order by 1 loop
    foreach q in array array[v_dueno, v_eq] loop
      continue when q is null;
      perform set_config('request.jwt.claims', json_build_object('sub', q, 'role', 'authenticated', 'aal', 'aal2')::text, true);
      perform set_config('request.jwt.claim.sub', q::text, true);
      execute 'set local role authenticated';
      begin
        execute format('select count(*) from public.%I', r.tabla) into v_n;
      exception when others then v_n := null;  -- (sin permiso u otro error: lo mismo antes y después)
        v_ven := v_ven || sqlstate;
      end;
      execute 'reset role';
      v_ven := v_ven || r.tabla || ':' || q || ':' || coalesce(v_n::text, '-') || ' ';
    end loop;
  end loop;
  perform set_config('request.jwt.claims', coalesce(v_jwt, ''), true);
  perform set_config('request.jwt.claim.sub', coalesce(v_sub, ''), true);
  perform set_config('mx_b1.ven', v_ven, true);
  perform set_config('mx_b1.rol', case when pg_has_role('authenticated', 'member') then 'si' else 'no' end, true);
  perform set_config('mx_b1.quien', concat_ws(',', case when v_dueno is not null then 'el dueño' end,
                                                   case when v_eq is not null then 'una persona del equipo' end), true);
end $$;

-- ---------------------------------------------------------------------
-- 2 · EL CAMBIO: cada policy que está como el 14-dic pasa a su «después».
--     Las que ya lo están no se tocan.
-- ---------------------------------------------------------------------
do $$
declare
  r record;
begin
  for r in select l.*
             from _rls_una_vez l
             join pg_policies p on p.schemaname = 'public' and p.tablename = l.tabla and p.policyname = l.politica
            where p.qual is not distinct from l.using_antes and p.with_check is not distinct from l.check_antes
            order by l.tabla, l.politica loop
    begin
      execute format('alter policy %I on public.%I', r.politica, r.tabla)
              || coalesce(' using (' || r.using_despues || ')', '') || coalesce(' with check (' || r.check_despues || ')', '');
    exception when lock_not_available or deadlock_detected then
      raise exception using errcode = 'MX000',
        message = format('El arreglo B1 NO se aplicó, no se tocó nada: la tabla %s estaba ocupada (la app la estaba usando: %s). Pega el '
                         'arreglo otra vez en un minuto, mejor con la app cerrada.', r.tabla, sqlstate);
    end;
  end loop;
end $$;

-- ---------------------------------------------------------------------
-- 3 · LO QUE SE COMPRUEBA DESPUÉS, en la misma transacción. Si algo no
--     sale, MX000 y no queda nada.
-- ---------------------------------------------------------------------
do $$
declare
  v_filas text[] := '{}';
  v_x     text;
  v_n     int;
  v_ya    int := current_setting('mx_b1.ya')::int;
  v_dueno uuid;
  v_eq    uuid;
  v_ven   text := '';
  v_jwt   text := current_setting('request.jwt.claims', true);
  v_sub   text := current_setting('request.jwt.claim.sub', true);
  r       record;
  q       uuid;
begin
  -- Cada una, en su «después» letra por letra, con su cmd, sus roles y su permisiva de siempre.
  select string_agg(format('«%s» de %s', l.politica, l.tabla), ', ' order by l.tabla, l.politica) into v_x
    from _rls_una_vez l
    left join pg_policies p on p.schemaname = 'public' and p.tablename = l.tabla and p.policyname = l.politica
   where p.policyname is null or p.cmd <> l.cmd or p.roles::text <> l.roles or p.permissive <> l.permisiva
      or p.qual is distinct from l.using_despues or p.with_check is distinct from l.check_despues;
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo B1 NO se aplicó, no se tocó nada: no quedaron como debían: %s.', left(v_x, 1500));
  end if;
  -- Dicen lo mismo que antes: quitando «( SELECT f() AS f)», el texto es el de antes, letra por letra. Y ninguna llamada suelta.
  select string_agg(format('«%s» de %s', l.politica, l.tabla), ', ' order by l.tabla, l.politica) into v_x
    from _rls_una_vez l
    join pg_policies p on p.schemaname = 'public' and p.tablename = l.tabla and p.policyname = l.politica
   where regexp_replace(regexp_replace(p.qual, '\( SELECT (es_dueno|es_activo)\(\) AS \1\)', '\1()', 'g'),
                        '\( SELECT auth\.uid\(\) AS uid\)', 'auth.uid()', 'g')
           is distinct from regexp_replace(regexp_replace(l.using_antes, '\( SELECT (es_dueno|es_activo)\(\) AS \1\)', '\1()', 'g'),
                                           '\( SELECT auth\.uid\(\) AS uid\)', 'auth.uid()', 'g')
      or regexp_replace(regexp_replace(p.with_check, '\( SELECT (es_dueno|es_activo)\(\) AS \1\)', '\1()', 'g'),
                        '\( SELECT auth\.uid\(\) AS uid\)', 'auth.uid()', 'g')
           is distinct from regexp_replace(regexp_replace(l.check_antes, '\( SELECT (es_dueno|es_activo)\(\) AS \1\)', '\1()', 'g'),
                                           '\( SELECT auth\.uid\(\) AS uid\)', 'auth.uid()', 'g')
      or regexp_replace(regexp_replace(coalesce(p.qual, '') || ' ' || coalesce(p.with_check, ''),
                                       '\( SELECT (es_dueno|es_activo)\(\) AS \1\)', '', 'g'),
                        '\( SELECT auth\.uid\(\) AS uid\)', '', 'g') ~ '(es_dueno|es_activo)\(\)|auth\.uid\(\)';
  if v_x is not null then
    raise exception using errcode = 'MX000',
      message = format('El arreglo B1 NO se aplicó, no se tocó nada: quitando el «(select …)», no dicen lo mismo que antes, o les queda '
                       'una llamada suelta: %s.', left(v_x, 1500));
  end if;
  v_filas := v_filas || case when v_ya = 112
    then 'ok: ya estaba: las 112 policies de la lista ya preguntan una vez por consulta. No se tocó nada'
    when v_ya = 0
    then 'ok: las 112 policies (67 tablas) que preguntaban «¿es el dueño?», «¿está activo?» o «¿quién pide?» una vez por fila ahora lo preguntan una vez por consulta: 171 llamadas envueltas en «(select …)»'
    else format('ok: %s de las 112 policies preguntaban una vez por fila y ahora una vez por consulta; las otras %s ya estaban así y no se tocaron',
                112 - v_ya, v_ya) end;
  v_filas := v_filas || 'ok: cada una dice lo mismo que antes: quitando el «(select …)», su using y su with check son los del 14-dic letra por letra, con el mismo cmd, los mismos roles y la misma permisiva, y no le queda ninguna llamada suelta'::text;
  -- Las demás policies de public, igual.
  if current_setting('mx_b1.otras') is distinct from (
    select count(*) || ':' || coalesce(md5(string_agg(concat_ws('|', p.tablename, p.policyname, p.cmd, p.roles::text, p.permissive,
                                                                coalesce(p.qual, '-'), coalesce(p.with_check, '-')), chr(10)
                                                      order by p.tablename, p.policyname)), '')
      from pg_policies p
     where p.schemaname = 'public'
       and not exists (select 1 from _rls_una_vez l where l.tabla = p.tablename and l.politica = p.policyname)) then
    raise exception using errcode = 'MX000',
      message = 'El arreglo B1 NO se aplicó, no se tocó nada: cambió alguna policy que no es de la lista (¿otra sesión pegó algo a la vez?). '
                'Pégalo otra vez.';
  end if;
  v_filas := v_filas || format('ok: las otras %s policies de public no se tocaron', split_part(current_setting('mx_b1.otras'), ':', 1));
  -- Lo que ven el dueño y una persona del equipo, igual que antes.
  -- (como la app: hace falta poder ponerse su rol; el SQL Editor de Supabase puede. Si no, no se cuenta y se dice)
  if pg_has_role('authenticated', 'member') then
    select p.id into v_dueno from public.perfiles p where p.rol = 'dueno' and coalesce(p.activo, true) order by p.creado, p.id limit 1;
    select p.id into v_eq from public.perfiles p where p.rol is distinct from 'dueno' and coalesce(p.activo, true) order by p.creado, p.id limit 1;
  end if;
  for r in select distinct l.tabla from _rls_una_vez l order by 1 loop
    foreach q in array array[v_dueno, v_eq] loop
      continue when q is null;
      perform set_config('request.jwt.claims', json_build_object('sub', q, 'role', 'authenticated', 'aal', 'aal2')::text, true);
      perform set_config('request.jwt.claim.sub', q::text, true);
      execute 'set local role authenticated';
      begin
        execute format('select count(*) from public.%I', r.tabla) into v_n;
      exception when others then v_n := null;  -- (sin permiso u otro error: lo mismo antes y después)
        v_ven := v_ven || sqlstate;
      end;
      execute 'reset role';
      v_ven := v_ven || r.tabla || ':' || q || ':' || coalesce(v_n::text, '-') || ' ';
    end loop;
  end loop;
  perform set_config('request.jwt.claims', coalesce(v_jwt, ''), true);
  perform set_config('request.jwt.claim.sub', coalesce(v_sub, ''), true);
  if v_ven is distinct from current_setting('mx_b1.ven') then
    raise exception using errcode = 'MX000',
      message = 'El arreglo B1 NO se aplicó, no se tocó nada: el dueño o la persona del equipo no ven en alguna tabla las mismas filas que '
                'antes. Puede ser que la app escribiera mientras se pegaba: pégalo otra vez con la app cerrada; si vuelve a salir, avisa.';
  end if;
  v_filas := v_filas || case when current_setting('mx_b1.rol') = 'no'
    then 'ok: (no se contaron las filas: desde aquí no se puede leer como la app; lo demás se comprobó igual)'
    when current_setting('mx_b1.quien') = '' then 'ok: (no hay nadie activo en perfiles con quien contar las filas)'
    else format('ok: %s ven en cada una de las 67 tablas las mismas filas que antes (lo mismo, contado tabla por tabla)',
                replace(current_setting('mx_b1.quien'), ',', ' y ')) end;
  -- Lo que este arreglo no conoce: una policy nueva (posterior al 14-dic) que pregunte por fila. No se toca; se dice.
  select string_agg(format('«%s» de %s', p.policyname, p.tablename), ', ' order by p.tablename, p.policyname) into v_x
    from pg_policies p
   where p.schemaname = 'public'
     and not exists (select 1 from _rls_una_vez l where l.tabla = p.tablename and l.politica = p.policyname)
     and regexp_replace(regexp_replace(regexp_replace(coalesce(p.qual, '') || ' ' || coalesce(p.with_check, ''),
                                                      '\( SELECT (es_dueno|es_activo)\(\) AS \1\)', '', 'g'),
                                       '\( SELECT auth\.uid\(\) AS uid\)', '', 'g'),
                        '\( SELECT COALESCE\((es_dueno|es_activo)\(\), (true|false)\) AS "coalesce"\)', '', 'g')
         ~ '(es_dueno|es_activo)\(\)|auth\.uid\(\)';
  v_filas := v_filas || case when v_x is null
    then 'ok: ninguna otra policy de public pregunta una vez por fila'::text
    else 'ok: este arreglo no toca otras policies. OJO, estas, que no son de la lista del 14-dic, parecen preguntar una vez por fila (no es un error; se arreglan aparte): '
         || left(v_x, 800) end;
  v_filas := v_filas || 'ok: listo. No hay que hacer nada más: la app no cambia'::text;
  perform set_config('mx_b1.filas', array_to_string(v_filas, chr(10)), true);
end $$;

-- Lo que enseña el SQL Editor: todas las filas empiezan por «ok:». Si sale
-- una que no, para y avisa.
select coalesce(t.fila, 'NO: no salió la comprobación. Pega el archivo entero y ejecútalo de una vez (Run), y avisa.') as resultado
  from (select 1) x
  left join lateral unnest(string_to_array(nullif(current_setting('mx_b1.filas', true), ''), chr(10))) with ordinality as t(fila, n)
    on true
 order by t.n;
