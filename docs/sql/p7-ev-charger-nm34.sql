-- P7 (14/12/2026) · la receta «EV CHARGER OUTLET (NEMA 14-50)» llevaba 2 conectores NM de 1/2"
-- para un cable 6/3: el conector NM de 1/2" no recibe un 6/3 (llega a 10/3, algunos a 8/3); va
-- el de 3/4". Se da de alta el «NM CABLE CONNECTOR 3/4"» y la receta lo usa en vez del de 1/2".
-- Precio: Home Depot, Halex 05107B (3/4" NM clamp, caja de 50 a $48.71) → $0.97 c/u.
-- Horas: las del de 1/2" (0.05). Diferencia por cargador: 2 × ($0.97 − $0.65) = +$0.64.
-- (La otra receta de P7, «PENDANT LED — EMT», ya existe: id 148, clonada de «PENDANT — EMT».)

-- ── aplicar ──
insert into public.catalogo_items (seccion, item, unidad, precio, horas_unidad, orden, codigo, precio_fecha, precio_fuente)
select 'WIRING', 'NM CABLE CONNECTOR 3/4"', 'E', 0.97, 0.05, 599, '08-ROUGH', date '2026-12-14',
       'Home Depot, Halex 05107B conector NM 3/4" de abrazadera, caja de 50 a $48.71 (P7, 14/12/2026)'
 where not exists (select 1 from public.catalogo_items where item = 'NM CABLE CONNECTOR 3/4"');
update public.ensamble_items set item = 'NM CABLE CONNECTOR 3/4"'
 where id = 70 and item = 'NM CABLE CONNECTOR 1/2"'
   and ensamble_id = (select id from public.ensambles where nombre = 'EV CHARGER OUTLET (NEMA 14-50)');

-- ── deshacer ──
-- update public.ensamble_items set item = 'NM CABLE CONNECTOR 1/2"' where id = 70 and item = 'NM CABLE CONNECTOR 3/4"';
-- delete from public.catalogo_items where item = 'NM CABLE CONNECTOR 3/4"' and precio_fuente like '%(P7, 14/12/2026)%'
--   and not exists (select 1 from public.ensamble_items where item = 'NM CABLE CONNECTOR 3/4"');
