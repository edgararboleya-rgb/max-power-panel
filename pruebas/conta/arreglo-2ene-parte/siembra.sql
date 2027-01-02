-- Lo que una base en uso ya tiene antes del arreglo: cosas recordadas de
-- varias clases (una que entra sola), un registro y una propuesta. Todo
-- inventado. La usa arreglo-2ene-parte.sh.
select set_config('mx_bandeja.escribe', 'bandeja_memoria', false);
insert into public.bandeja_memoria (clave, nombre, clase, accion, datos, texto, solo, origen) values
  ('C:ZZSIEMBRA GASOLINA', 'ZZSIEMBRA GASOLINA', 'comercio', 'gasto', '{"cuenta":"6300"}', 'ZZSIEMBRA GASOLINA → Camioneta y gasolina', true, 'tarjeta'),
  ('C:ZZSIEMBRA GIMNASIO', 'ZZSIEMBRA GIMNASIO', 'comercio', 'personal', '{}', 'ZZSIEMBRA GIMNASIO → es tuyo', false, 'tarjeta'),
  ('C:ZZSIEMBRA MATERIAL', 'ZZSIEMBRA MATERIAL', 'comercio', 'gasto', '{"cuenta":"5100","obra":"dia"}', 'ZZSIEMBRA MATERIAL → Material', false, 'tarjeta'),
  ('D:ZZSIEMBRA INGRESO', 'ZZSIEMBRA INGRESO', 'deposito', 'otro_ingreso', '{"cuenta":"4900"}', 'ZZSIEMBRA INGRESO → otro ingreso', false, 'tarjeta');
select set_config('mx_bandeja.escribe', '', false);
