-- =====================================================================
-- cron-de-mentira.sql — SOLO BANCO LOCAL. No se pega en Supabase.
--
-- El banco no tiene pg_cron (la extensión de las tareas programadas). Las
-- capas de la contabilidad programan sus tareas solas al pegarse, pero solo
-- si existe el esquema «cron». Esto pone ese esquema con la misma forma que
-- el de verdad (la tabla cron.job y cron.schedule / cron.unschedule) para
-- que el ensayo tenga las nueve tareas, como producción, y se vea qué les
-- pasa al respaldar y restaurar.
--
-- Aquí las tareas solo quedan APUNTADAS: nada las corre nunca.
-- Lo corre el superusuario (en Supabase, cron es de supabase_admin) antes
-- de pegar la primera capa que programa algo (c7).
-- =====================================================================
create schema if not exists cron;
create sequence if not exists cron.jobid_seq;
create table if not exists cron.job (
  jobid     bigint  primary key default nextval('cron.jobid_seq'),
  schedule  text    not null,
  command   text    not null,
  nodename  text    not null default 'localhost',
  nodeport  integer not null default 5432,
  database  text    not null default current_database(),
  username  text    not null default current_user,
  active    boolean not null default true,
  jobname   text,
  constraint jobname_username_uniq unique (jobname, username)
);
create table if not exists cron.job_run_details (
  jobid          bigint,
  runid          bigint,
  job_pid        integer,
  database       text,
  username       text,
  command        text,
  status         text,
  return_message text,
  start_time     timestamptz,
  end_time       timestamptz
);

-- Sin SECURITY DEFINER: quien programa escribe en cron.job con su permiso.
create or replace function cron.schedule(job_name text, schedule text, command text)
returns bigint language sql as $$
  insert into cron.job (jobname, schedule, command) values ($1, $2, $3)
  on conflict (jobname, username) do update set schedule = excluded.schedule, command = excluded.command
  returning jobid
$$;
create or replace function cron.unschedule(job_id bigint)
returns boolean language sql as $$
  with quitada as (delete from cron.job where jobid = $1 returning 1)
  select exists (select 1 from quitada)
$$;
create or replace function cron.unschedule(job_name text)
returns boolean language sql as $$
  with quitada as (delete from cron.job where jobname = $1 and username = current_user returning 1)
  select exists (select 1 from quitada)
$$;

revoke all on schema cron from public;
grant usage on schema cron to editor_sql;
grant select, insert, update, delete on cron.job to editor_sql;
grant select on cron.job_run_details to editor_sql;
grant usage on sequence cron.jobid_seq to editor_sql;
revoke all on all functions in schema cron from public;
grant execute on all functions in schema cron to editor_sql;
