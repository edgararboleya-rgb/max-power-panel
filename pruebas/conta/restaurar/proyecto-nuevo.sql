-- =====================================================================
-- proyecto-nuevo.sql — SOLO BANCO LOCAL. No se pega en Supabase.
--
-- Deja un Postgres VACÍO como está un proyecto nuevo de Supabase ANTES de
-- cargarle la copia: los roles de fábrica con sus atributos (los mismos que
-- pone pruebas/conta/00-shim-supabase.sql), el camino de búsqueda de la base
-- y el esquema «net». Lo corre el superusuario, conectado a la base vacía.
-- Después ensayo.sh carga, también como superusuario, Vault y pg_net
-- (pruebas/seguridad/00-vault-shim.sql) y pg_cron (cron-de-mentira.sql): en
-- Supabase, Vault viene puesto y las otras dos se encienden en el panel
-- (Database → Extensions) antes de restaurar.
--
-- No crea NADA en public, ni auth, ni storage: eso lo trae la copia.
-- =====================================================================
do $$
declare r record;
begin
  for r in select * from (values
      ('anon',          'create role anon nologin noinherit'),
      ('authenticated', 'create role authenticated nologin noinherit'),
      ('service_role',  'create role service_role nologin noinherit bypassrls'),
      -- el rol del SQL Editor (en Supabase se llama postgres y no es superusuario)
      ('editor_sql',    'create role editor_sql login nosuperuser inherit createrole createdb bypassrls password ''editor_sql''')
    ) as v(nombre, ddl)
  loop
    if not exists (select 1 from pg_roles where rolname = r.nombre) then execute r.ddl; end if;
  end loop;
  grant anon, authenticated, service_role to editor_sql with admin option;
  alter role editor_sql    set search_path = "$user", public, extensions;
  alter role anon          set search_path = "$user", public, extensions;
  alter role authenticated set search_path = "$user", public, extensions;
  alter role service_role  set search_path = "$user", public, extensions;
  execute format('alter database %I owner to editor_sql', current_database());
  execute format('alter database %I set search_path = "$user", public, extensions', current_database());
end $$;
create schema if not exists net;
