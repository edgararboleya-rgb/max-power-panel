
-- Las guardas de la tabla del enlace (nadie la edita ni la borra a mano).
  v_paso := 'las guardas de la tabla nueva'; v_quien := 'la app abierta en algún aparato';
  if (select count(*) from pg_trigger t
       where t.tgrelid = 'public.puente_en_banco'::regclass and not t.tgisinternal
         and t.tgname in ('trg_puente_en_banco_guarda', 'trg_puente_en_banco_sin_truncate')) < 2 then
    @@TRG1@@
    @@TRG2@@
  end if;

-- ---------------------------------------------------------------------
-- 3 · EL BANCO (c6): lo de la c6-banco.sql de hoy, tal cual: la puerta que
--     clasifica un cargo (acepta la línea de un gasto de Operaciones sin
--     foto y deja el enlace en el asiento), la puerta de siempre de casar
--     (une, separa, o deja dicho que no son la misma compra, sin tocar el
--     asiento), la interna que lo hace y la que deshace (el gasto vuelve a
--     esperar).
-- ---------------------------------------------------------------------
  v_quien := 'la app abierta en algún aparato, u otro pegado a la vez';
