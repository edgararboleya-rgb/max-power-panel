-- Lo que un proyecto NUEVO de Supabase ya trae puesto (imitación pequeña).
create schema auth; create schema storage;
create table auth.users (id uuid primary key, email text);
create table auth.schema_migrations (version text);
create table storage.buckets (id text primary key, name text);
create table storage.objects (id uuid primary key default gen_random_uuid(), bucket_id text references storage.buckets (id), name text, metadata jsonb,
  owner uuid, owner_id text, user_metadata jsonb, version text, created_at timestamptz default now(), updated_at timestamptz default now(),
  path_tokens text[] generated always as (string_to_array(name, '/')) stored, unique (bucket_id, name));
create table storage.migrations (id int);
create function storage.toca() returns trigger language plpgsql as $$ begin return new; end $$;
create trigger toca_objeto before update on storage.objects for each row execute function storage.toca();
alter table storage.objects enable row level security;
alter table auth.users enable row level security;
