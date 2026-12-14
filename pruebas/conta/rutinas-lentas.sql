-- =====================================================================
-- rutinas-lentas.sql — LA BASE LENTA, en una copia de usar y tirar (C-F39,
-- 14-dic-2026). SOLO en una base del banco cuyo nombre lleve «lento»: en
-- cualquier otra para sin tocar nada.
--
-- POR QUÉ. Las rutinas de la Bandeja (c17) y de la cuadrilla (c10) cortan
-- por reloj: no empiezan otro cargo pasado su tiempo (3 s de fábrica) y
-- dicen que no terminaron (completo = false, sigue, quedan); quien las
-- llama las vuelve a llamar. Producción va varias veces más lenta que el
-- banco, y allí una sola llamada no llega a todo: el 11-dic la prueba 54 de
-- c17-pruebas.sql registró el primer cargo y se le acabó el reloj antes del
-- segundo. En el banco eso no pasa nunca (cada cargo tarda milisegundos),
-- así que las pruebas que llamaban UNA vez salían en verde aquí y en rojo
-- allá. Esto hace que aquí cada cargo tarde lo que se le diga, sin tocar el
-- cuerpo de ninguna rutina.
--
-- CÓMO. La función de verdad se muda al esquema «lento» y en su sitio queda
-- otra con el mismo nombre, la misma firma, los mismos permisos y el mismo
-- comentario, que duerme lo pedido y llama a la de verdad. Lo que duerme se
-- lee de la sesión (PGOPTIONS='-c lento.hacer_s=3.1 …'); sin decir nada,
-- 0 s: la copia se comporta como el banco.
--   lento.hacer_s     fn_bandeja_hacer, cuando la llama la rutina (fuente
--                     «solo») o un grupo (fuente «grupo»): cada cargo
--   lento.recibos_s   fn_banco_casar, cuando la llama la rutina de los
--                     recibos que llegan después (fn_bandeja_recibos): cada
--                     recibo
--   lento.deshacer_s  fn_bandeja_deshacer, cuando la llama
--                     fn_bandeja_deshacer_tanda: cada registro de la tanda
--   lento.jornal_s    fn_jornal_frenos, cuando corre dentro de
--                     fn_jornal_solo (la rutina de la cuadrilla): cada pago
--                     que mira (fn_jornal_calcular no: la prueba 70 de c10
--                     lee su código)
-- Con lento.hacer_s=3.1 y lento.deshacer_s=3.1 (más que el reloj de 3 s)
-- cada llamada de la rutina de la Bandeja registra UNO y dice que no
-- terminó, y un grupo y deshacer una tanda hacen uno por llamada; con
-- lento.recibos_s=1.6 (más que la mitad del reloj, que es la de los
-- recibos) la rutina mira UN recibo por llamada; con lento.jornal_s=3.1, la
-- de la cuadrilla, un pago por llamada. Así corrió el 14-dic:
--   PGOPTIONS='-c lento.hacer_s=3.1 -c lento.recibos_s=1.6 -c lento.deshacer_s=3.1' psql … -1 -f docs/conta/c17-pruebas.sql
--   PGOPTIONS='-c lento.jornal_s=3.1' psql … -1 -f docs/conta/c10-pruebas.sql
-- (c17 unos 8 minutos y c10 unos 4.)
--
-- Se pega como editor_sql en la copia (psql -1 -f). No se quita: se tira la
-- copia. Con PGOPTIONS='-c lento.que=bandeja' (o jornal) solo hace lo de esa
-- capa: las pruebas de c10 miran su catálogo y el del banco (una función
-- del banco mudada de esquema les sale en rojo), y lo de la Bandeja no les
-- hace falta. OJO: con lo de la Bandeja, las huellas del banco (c6)
-- cambian (fn_banco_casar ya no es la de su pegado) y su control lo dice;
-- c17-pruebas.sql compara los controles de las otras capas con cómo
-- estaban al empezar, así que eso no le cuenta como fallo.
-- =====================================================================
do $$
begin
  if current_database() !~ 'lento' then
    raise exception using errcode = 'MX000',
      message = 'rutinas-lentas.sql NO se aplicó: solo va en una copia de usar y tirar cuyo nombre lleve «lento» (esta es '
                || current_database() || ').';
  end if;
  if to_regnamespace('lento') is not null then
    raise exception using errcode = 'MX000', message = 'rutinas-lentas.sql ya estaba aplicado en esta copia.';
  end if;
end $$;

create schema lento;
grant usage on schema lento to authenticated;

-- (cuánto duerme: lo de la sesión, en segundos; nada = 0)
create function lento.dormir(p_clave text) returns void language sql volatile as $$
  select pg_sleep(coalesce(nullif(current_setting('lento.' || p_clave, true), '')::numeric, 0))
$$;
grant execute on function lento.dormir(text) to authenticated;

-- envolver(firma, la nueva): muda la de verdad a «lento» (sus permisos van con ella), crea la nueva en su sitio y le pone los
-- permisos y el comentario que tenía la de verdad
create function lento.envolver(p_firma text, p_crear text) returns void language plpgsql as $$
declare
  f     regprocedure := ('public.' || p_firma)::regprocedure;
  v_com text := obj_description(f, 'pg_proc');
  r     text;
begin
  execute format('alter function public.%s set schema lento', p_firma);
  execute p_crear;
  execute format('revoke execute on function public.%s from public, anon, authenticated, service_role', p_firma);
  foreach r in array array['anon', 'authenticated', 'service_role'] loop
    if has_function_privilege(r, ('lento.' || p_firma)::regprocedure, 'execute') then
      execute format('grant execute on function public.%s to %I', p_firma, r);
    end if;
  end loop;
  if v_com is not null then
    execute format('comment on function public.%s is %L', p_firma, v_com);
  end if;
end $$;

do $$
declare
  v_que text := coalesce(nullif(current_setting('lento.que', true), ''), 'las dos');
begin
  -- 1. LA BANDEJA (c17)
  if v_que in ('las dos', 'bandeja') and to_regprocedure('public.fn_bandeja_solo(jsonb)') is not null then
    -- cada cargo que registra la rutina o un grupo
    perform lento.envolver('fn_bandeja_hacer(uuid, text, jsonb, jsonb)', $f$
      create function public.fn_bandeja_hacer(p_movimiento uuid, p_accion text, p_datos jsonb default '{}'::jsonb,
                                              p_opciones jsonb default '{}'::jsonb) returns jsonb
      language plpgsql set search_path = public, pg_temp as $b$
      begin
        if p_opciones->>'fuente' in ('solo', 'grupo') then
          perform lento.dormir('hacer_s');
        end if;
        return lento.fn_bandeja_hacer(p_movimiento, p_accion, p_datos, p_opciones);
      end $b$ $f$);
    -- cada recibo que la rutina de los recibos le pide a c6 que mire
    perform lento.envolver('fn_bandeja_recibos(jsonb)', $f$
      create function public.fn_bandeja_recibos(p jsonb default '{}'::jsonb) returns jsonb
      language plpgsql set search_path = public, pg_temp as $b$
      declare
        r jsonb;
      begin
        perform set_config('lento.en_recibos', '1', true);
        r := lento.fn_bandeja_recibos(p);
        perform set_config('lento.en_recibos', '', true);
        return r;
      end $b$ $f$);
    perform lento.envolver('fn_banco_casar(uuid)', $f$
      create function public.fn_banco_casar(p_movimiento uuid) returns jsonb
      language plpgsql set search_path = public, pg_temp as $b$
      begin
        if current_setting('lento.en_recibos', true) = '1' then
          perform lento.dormir('recibos_s');
        end if;
        return lento.fn_banco_casar(p_movimiento);
      end $b$ $f$);
    -- cada registro de una tanda que se deshace entera
    perform lento.envolver('fn_bandeja_deshacer_tanda(uuid, text, jsonb)', $f$
      create function public.fn_bandeja_deshacer_tanda(p_tanda uuid, p_motivo text, p_opciones jsonb default '{}'::jsonb) returns jsonb
      language plpgsql set search_path = public, pg_temp as $b$
      declare
        r jsonb;
      begin
        perform set_config('lento.en_tanda', '1', true);
        r := lento.fn_bandeja_deshacer_tanda(p_tanda, p_motivo, p_opciones);
        perform set_config('lento.en_tanda', '', true);
        return r;
      end $b$ $f$);
    perform lento.envolver('fn_bandeja_deshacer(uuid, text, jsonb)', $f$
      create function public.fn_bandeja_deshacer(p_hecho uuid, p_motivo text, p_opciones jsonb default '{}'::jsonb) returns jsonb
      language plpgsql set search_path = public, pg_temp as $b$
      begin
        if current_setting('lento.en_tanda', true) = '1' then
          perform lento.dormir('deshacer_s');
        end if;
        return lento.fn_bandeja_deshacer(p_hecho, p_motivo, p_opciones);
      end $b$ $f$);
  end if;
  -- 2. LA CUADRILLA SOLA (c10): cada pago que mira la rutina
  if v_que in ('las dos', 'jornal') and to_regprocedure('public.fn_jornal_solo(jsonb)') is not null then
    perform lento.envolver('fn_jornal_solo(jsonb)', $f$
      create function public.fn_jornal_solo(p jsonb default '{}'::jsonb) returns jsonb
      language plpgsql set search_path = public, pg_temp as $b$
      declare
        r jsonb;
      begin
        perform set_config('lento.en_jornal', '1', true);
        r := lento.fn_jornal_solo(p);
        perform set_config('lento.en_jornal', '', true);
        return r;
      end $b$ $f$);
    perform lento.envolver('fn_jornal_frenos(uuid, jsonb)', $f$
      create function public.fn_jornal_frenos(p_movimiento uuid, p_j jsonb)
      returns jsonb language plpgsql stable set search_path = public, pg_temp as $b$
      begin
        if current_setting('lento.en_jornal', true) = '1' then
          perform lento.dormir('jornal_s');
        end if;
        return lento.fn_jornal_frenos(p_movimiento, p_j);
      end $b$ $f$);
  end if;
end $$;

select 'rutinas-lentas: listo en ' || current_database() || ' (' || coalesce(nullif(current_setting('lento.que', true), ''), 'las dos')
       || '; envueltas: ' || coalesce((select string_agg(p.proname, ', ' order by p.proname) from pg_proc p where p.pronamespace = 'lento'::regnamespace
                                         and p.proname like 'fn\_%'), 'ninguna')
       || '; sin PGOPTIONS duermen 0 s)' as listo;
