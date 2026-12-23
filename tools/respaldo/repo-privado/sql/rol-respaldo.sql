-- =====================================================================
-- rol-respaldo.sql — se pega UNA vez en el SQL Editor de Supabase.
--
-- Crea un usuario llamado "respaldo" que puede LEER todas las tablas y no
-- puede escribir en ninguna. La clave la inventa la base, sale UNA sola vez
-- en el resultado y no queda escrita en este texto. Cópiala al secreto
-- BD_CLAVE. Si la pierdes o te la roban, pega esto otra vez: hace una nueva,
-- la vieja deja de servir y se corta a quien estuviera dentro con ella.
-- =====================================================================
do $$
declare v_clave text;
begin
  if not exists (select 1 from pg_roles where rolname = 'respaldo') then
    create role respaldo;
  end if;
  -- bypassrls: que vea todas las filas aunque la tabla tenga reglas (RLS).
  alter role respaldo with login bypassrls inherit nocreatedb nocreaterole connection limit 6;
  -- pg_read_all_data: leer todas las tablas, de hoy y de mañana. Nada más.
  grant pg_read_all_data to respaldo;
  alter role respaldo set default_transaction_read_only = on;
  alter role respaldo set statement_timeout = 0;
  v_clave := replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');
  execute format('alter role respaldo password %L', v_clave);
  -- Cambiar la clave no saca al que ya entró: se cortan sus conexiones.
  execute format('grant respaldo to %I', current_user);
  perform pg_terminate_backend(pid) from pg_stat_activity where usename = 'respaldo';
  execute format('revoke respaldo from %I', current_user);
  perform set_config('respaldo.clave', v_clave, false);
end $$;

select current_setting('respaldo.clave') as "Copia esta clave al secreto BD_CLAVE";
