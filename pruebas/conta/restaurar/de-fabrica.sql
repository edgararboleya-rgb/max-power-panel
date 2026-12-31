-- =====================================================================
-- de-fabrica.sql — SOLO BANCO LOCAL. No se pega en Supabase.
--
-- Los permisos que en Supabase vienen DE FÁBRICA sobre lo que no es de la
-- app (auth, storage, extensions). La copia trae esas tablas sin dueños ni
-- permisos (gestionado.sql se vuelca así a propósito: en un Supabase de
-- verdad ya están puestas y no se cargan). En un Postgres cualquiera, sin
-- esto, todo contesta «permission denied for schema auth», hasta es_dueno().
-- Son los mismos permisos que pone pruebas/conta/00-shim-supabase.sql.
-- Lo corre el superusuario DESPUÉS de cargar la copia.
-- =====================================================================
grant usage on schema extensions to anon, authenticated, service_role, editor_sql;
grant execute on all functions in schema extensions to anon, authenticated, service_role, editor_sql;
grant usage on schema auth to anon, authenticated, service_role, editor_sql;
grant execute on function auth.uid(), auth.role(), auth.jwt() to anon, authenticated, service_role, editor_sql;
grant select, insert, update, delete on auth.users to editor_sql, service_role;
grant references on auth.users to editor_sql;
grant select, insert, update, delete on auth.mfa_factors to editor_sql;
grant usage on schema storage to anon, authenticated, service_role, editor_sql;
grant select, insert, update, delete on storage.objects to anon, authenticated, service_role, editor_sql;
grant select, insert, update, delete on storage.buckets to editor_sql, service_role;
