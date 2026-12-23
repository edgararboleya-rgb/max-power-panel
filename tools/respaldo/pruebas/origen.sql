-- Base INVENTADA que se parece a un proyecto de Supabase: un dueño que no es
-- superusuario, esquemas administrados (auth, storage), RLS y rarezas.
\set ON_ERROR_STOP on
create schema extensions; grant usage on schema extensions to public;
create extension pgcrypto with schema extensions;
create schema cron; create schema vault; create schema net;
create table cron.job (jobid bigserial, schedule text, command text, jobname text, active boolean default true);
insert into cron.job (schedule, command, jobname, active) values
  ('*/5 * * * *', 'select net.http_post(''https://ejemplo.invalid/x'')', 'latido', true), ('0 0 * * 0', E'delete from public.pagos;\nselect 2;\r\nselect 3;', 'viejo', false);
create table vault.secrets (id uuid default gen_random_uuid(), name text, secret text);
insert into vault.secrets (name, secret) values ('llave_de_cron', 'VALOR-DEL-VAULT-NO-SALE');
create table net.http_request_queue (id bigserial, url text);
create publication supabase_realtime;
alter publication supabase_realtime owner to resp_admin;
insert into auth.users select ('00000000-0000-4000-8000-' || lpad(i::text, 12, '0'))::uuid, 'persona' || i || '@ejemplo.invalid' from generate_series(1, 25) i;
insert into auth.schema_migrations values ('1');
insert into storage.buckets values ('planos', 'planos'), ('recibos', 'recibos'), ('vacio', 'vacio');
insert into storage.migrations values (1);
-- Las fichas de los archivos: cada una con su dueño, su fecha y su tipo.
insert into storage.objects (bucket_id, name, metadata, owner, owner_id, user_metadata, version, created_at, updated_at)
  select b, n, jsonb_build_object('mimetype', m, 'size', 1), u::uuid, u, jsonb_build_object('nota', i), 'vieja-' || i, timestamptz '2026-02-01' + i * interval '1 day', timestamptz '2026-03-01' + i * interval '1 day'
    from (select 'planos' as b, 'obra ñ [1]/a/plano $' || i || '*.pdf' as n, 'application/pdf' as m, i from generate_series(1, 60) i
          union all select 'recibos', 'r' || chr(39) || i || '".jpg', case when i = 7 then 'image/x-rara' else 'image/jpeg' end, i from generate_series(1, 40) i) x,
         lateral (select '00000000-0000-4000-8000-' || lpad((i % 25 + 1)::text, 12, '0') as u) y;
grant usage, create on schema public to resp_admin; grant usage on schema auth, cron, net to resp_admin; grant references, select on auth.users to resp_admin; grant select on cron.job to resp_admin with grant option;
grant create on database :"DBNAME" to resp_admin;

set role resp_admin;
alter default privileges revoke execute on functions from public;
create type estado as enum ('abierta', 'cerrada');
create table obras (id bigint generated always as identity primary key, nombre text not null, estado estado default 'abierta',
  dueno uuid references auth.users (id), total numeric(14,2), datos jsonb, foto bytea, medida float8,
  creada timestamptz default now(), total_mas numeric generated always as (total * 1.07) stored);
insert into obras (nombre, dueno, total, datos, foto, medida, creada)
  select 'Obra ñandú ' || i, ('00000000-0000-4000-8000-' || lpad((i % 25 + 1)::text, 12, '0'))::uuid, i * 13.37,
         jsonb_build_object('n', i, 'x', 'á"\'), decode(md5(i::text), 'hex'), i / 7.0, timestamptz '2026-01-01' + i * interval '1 hour'
    from generate_series(1, 3000) i;
alter table obras enable row level security;
create table gastos (id bigserial primary key, obra bigint references obras (id), nota text, monto numeric(12,2));
insert into gastos (obra, nota, monto) select i % 3000 + 1, repeat(md5(i::text), 4), i / 100.0 from generate_series(1, 120000) i;
create index on gastos (obra);
alter table gastos enable row level security;
alter table gastos force row level security;
create table notas (id int primary key, t text);
insert into notas values (1, E'uno\nCOPY "public"."no_existe" ("x") FROM stdin;\ndos'), (2, '\.'), (3, null);
create table vacia (id int);
create table "Tabla ""Rara"" 'x'" ("Col 1" int, "Año" date);
insert into "Tabla ""Rara"" 'x'" values (1, '2026-02-28');
create table movs (dia date, m int) partition by range (dia);
create table movs_2025 partition of movs for values from ('2025-01-01') to ('2026-01-01');
create table movs_2026 partition of movs for values from ('2026-01-01') to ('2027-01-01');
insert into movs select date '2025-06-01' + i, i from generate_series(1, 400) i;
create sequence folio start 100; select nextval('folio'), nextval('folio');
create function es_dueno() returns boolean language sql stable as $$ select false $$;
create function sube() returns trigger language plpgsql as $$ begin raise exception 'el trigger no debe correr al restaurar'; end $$;
create trigger no_correr before insert on gastos for each row execute function sube();
alter table gastos disable trigger no_correr; alter table gastos enable trigger no_correr;
create policy "solo el dueño" on obras using (es_dueno());
create policy "solo el dueño" on gastos using (es_dueno()) with check (es_dueno());
create view v_totales as select obra, sum(monto) as s from gastos group by obra;
create materialized view mv as select count(*) as n from obras;
create view v_latidos as select jobname, active from cron.job;
create function escribe_a_escondidas() returns int language sql security definer as $$ insert into public.vacia values (1) returning id $$;
grant execute on function escribe_a_escondidas() to public;
create function fn_verificar_cadena() returns table (control text, ok boolean, detalle jsonb) language sql stable
  as $$ select 'cadena'::text, (select count(*) from public.gastos) >= 120000, '{}'::jsonb $$;
grant select on obras to resp_vendedor, anon;
-- Cerradas a todos, sin decirlo con ninguna orden: es lo que un proyecto nuevo podría abrir.
create table solo_dueno (secreto text); insert into solo_dueno values ('x');
create function secreta() returns text language sql security definer as $$ select secreto from public.solo_dueno $$;
grant update (nombre) on obras to authenticated;
alter publication supabase_realtime add table obras;
reset role;
create policy "el dueño sube" on storage.objects for insert to authenticated with check (public.es_dueno());
