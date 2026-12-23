
-- Las guardas de la tabla del enlace (nadie la edita ni la borra a mano).
do $$
declare
  c_no constant text := 'La primera parte del arreglo del 23-dic («la Bandeja: gastos y depósitos») NO se aplicó, no se tocó nada: ';
begin
  if (select count(*) from pg_trigger t
       where t.tgrelid = 'public.puente_en_banco'::regclass and not t.tgisinternal
         and t.tgname in ('trg_puente_en_banco_guarda', 'trg_puente_en_banco_sin_truncate')) < 2 then
    @@TRG1@@
    @@TRG2@@
  end if;
exception
  when lock_not_available or deadlock_detected then
    raise exception using errcode = 'MX000',
      message = c_no || 'la base estaba ocupada (la app abierta en algún aparato). Cierra la app, espera un minuto y pégalo otra vez.';
  when query_canceled then
    raise exception using errcode = 'MX000',
      message = c_no || 'la base tardó más de lo que el editor espera (estaba ocupada), o se canceló. Espera un minuto y pégalo otra vez, mejor con la app cerrada.';
end $$;

-- ---------------------------------------------------------------------
-- 3 · EL BANCO (c6): lo de la c6-banco.sql de hoy, tal cual: la puerta que
--     clasifica un cargo (acepta la línea de un gasto de Operaciones sin
--     foto y deja el enlace en el asiento), la puerta de siempre de casar
--     (une, separa, o deja dicho que no son la misma compra, sin tocar el
--     asiento), la interna que lo hace, la que deshace (el gasto vuelve a
--     esperar) y la marca.
-- ---------------------------------------------------------------------
