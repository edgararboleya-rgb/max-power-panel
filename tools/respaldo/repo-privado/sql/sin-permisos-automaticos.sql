-- =====================================================================
-- sin-permisos-automaticos.sql — se corre en el proyecto NUEVO, justo antes
-- de crear las tablas y dentro de la misma transacción.
--
-- Supabase puede dar permiso a "anon" (cualquiera con la llave pública) sobre
-- cada tabla o función nueva, en el momento de crearla. El volcado no lo
-- quita: solo sabe repetir los permisos que SÍ había. Sin esto, lo que estaba
-- cerrado volvería abierto. Al final, el propio volcado deja puestos los
-- permisos automáticos que tenía el proyecto de origen.
-- =====================================================================
do $$
declare d record; g record; v_sitio text;
begin
  for d in
    select a.defaclacl, a.defaclnamespace, a.defaclobjtype, n.nspname,
           case a.defaclobjtype when 'r' then 'tables' when 'S' then 'sequences' when 'f' then 'functions'
                                when 'T' then 'types' when 'n' then 'schemas' end as que
      from pg_default_acl a left join pg_namespace n on n.oid = a.defaclnamespace
     where a.defaclrole = (select oid from pg_roles where rolname = current_user)
  loop
    continue when d.que is null;
    v_sitio := case when d.nspname is null then '' else format('in schema %I', d.nspname) end;
    for g in select distinct case when grantee = 0 then 'public' else quote_ident(pg_get_userbyid(grantee)) end as quien
               from aclexplode(d.defaclacl) loop
      execute format('alter default privileges %s revoke all on %s from %s', v_sitio, d.que, g.quien);
    end loop;
    -- Sin esquema no son permisos de más: reemplazan a los normales de Postgres. Se devuelven esos.
    if d.nspname is null then
      execute format('alter default privileges grant all on %s to %I', d.que, current_user);
      if d.que in ('functions', 'types') then
        execute format('alter default privileges grant %s on %s to public', case d.que when 'functions' then 'execute' else 'usage' end, d.que);
      end if;
    end if;
  end loop;
end $$;
