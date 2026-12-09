-- F15 · (09/12/2026) Precios de las pull box NEMA-1 y NEMA-3R, buscados en línea.
-- CORRIDO el 09/12/2026 (Edgar, 09/12: «los pullbox que busque online… en cuánto salen,
-- ya sea en Home Depot o en otros lugares… y que actualice los precios, porque a lo mejor
-- esos precios están desactualizados»).
--
-- Lo que había no tenía fecha ni fuente y estaba muy por debajo del mercado en las grandes
-- (la de 24" a $42 cuando cuesta unos $300) y al revés en la de 16" ($185, más cara que la
-- de 18" a $36.75). El catálogo dice «6x6x6 … 36x36x36»; las cajas que se venden son de
-- 4" a 8" de fondo: el precio es el de esa caja (la medida que cuenta para el NEC 314.28
-- es el lado, no el fondo).
--
-- Fuente por caja (Home Depot primero; si no la vende, un distribuidor eléctrico):
--   NEMA-1  6"  $27.89   Home Depot · Southwire SC-664-UPC 6x6x4
--   NEMA-1  8"  $30.86   Home Depot · Southwire SC-884-UPC 8x8x4
--   NEMA-1 10"  $41.44   Home Depot · Southwire SC-10104-UPC 10x10x4
--   NEMA-1 12"  $39.02   Walmart · 12x12x4 (marca genérica; Home Depot no la tiene) — LA MÁS FLOJA
--   NEMA-1 16" $131.74   Platt · nVent Hoffman ASE16X16X6
--   NEMA-1 18" $151.08   Platt · nVent Hoffman ASE18X18X6
--   NEMA-1 24" $324.87   Crown Supply · 24x24x6 NEMA 1 galvanizada
--   NEMA-1 36" $698.56   Platt · nVent Hoffman ASG36X36X8NK
--   NEMA-3R 6"  $40.33   Home Depot · 6x6x4 NEMA 3R
--   NEMA-3R 8"  $52.79   Home Depot · 8x8x4 NEMA 3R
--   NEMA-3R 10" $60.00   Elliott Electric (lista) · 10x10x4 NEMA 3R
--   NEMA-3R 12" $73.33   Elliott Electric (lista) · 12x12x4 NEMA 3R
--   NEMA-3R 24" $297.78  Elliott Electric · 24246RTSCNK
--   NEMA-3R 36" $800.00  Elliott Electric · 36368RTSCNK
-- No se tocan: la NEMA-3R de 18" ($385, no salió precio), las NEMA-4R, la BROOK # 36 y las
-- de concreto (son de obra subterránea). Las horas no cambian.
-- Precios leídos del buscador el 09/12/2026, sin abrir cada página en vivo: confírmalos.
--
-- Cada sentencia lleva el precio viejo como condición: si alguien ya lo cambió, no hace nada.
update public.catalogo_items c set precio = v.nuevo, precio_fecha = date '2026-12-09', precio_fuente = v.fuente
from (values
  (424, 9.083,   27.89,  'Home Depot · Southwire SC-664-UPC 6x6x4 (buscador, 09/12/2026)'),
  (425, 10.5,    30.86,  'Home Depot · Southwire SC-884-UPC 8x8x4 (buscador, 09/12/2026)'),
  (426, 11.55,   41.44,  'Home Depot · Southwire SC-10104-UPC 10x10x4 (buscador, 09/12/2026)'),
  (427, 14.7,    39.02,  'Walmart · 12x12x4 genérica; Home Depot no la vende (buscador, 09/12/2026) — confirmar'),
  (440, 185,     131.74, 'Platt · nVent Hoffman ASE16X16X6 (buscador, 09/12/2026)'),
  (428, 36.75,   151.08, 'Platt · nVent Hoffman ASE18X18X6 (buscador, 09/12/2026)'),
  (429, 42,      324.87, 'Crown Supply · 24x24x6 NEMA 1 galvanizada (buscador, 09/12/2026)'),
  (430, 100,     698.56, 'Platt · nVent Hoffman ASG36X36X8NK (buscador, 09/12/2026)'),
  (431, 15.12,   40.33,  'Home Depot · 6x6x4 NEMA 3R (buscador, 09/12/2026)'),
  (432, 19.278,  52.79,  'Home Depot · 8x8x4 NEMA 3R (buscador, 09/12/2026)'),
  (433, 24.045,  60.00,  'Elliott Electric, precio de lista · 10x10x4 NEMA 3R (buscador, 09/12/2026)'),
  (434, 47.187,  73.33,  'Elliott Electric, precio de lista · 12x12x4 NEMA 3R (buscador, 09/12/2026)'),
  (435, 80.787,  297.78, 'Elliott Electric · 24246RTSCNK 24x24x6 NEMA 3R (buscador, 09/12/2026)'),
  (436, 102.9,   800.00, 'Elliott Electric · 36368RTSCNK 36x36x8 NEMA 3R (buscador, 09/12/2026)')
) as v(id, viejo, nuevo, fuente)
where c.id = v.id and c.precio = v.viejo;

-- Comprobación
select id, item, precio, precio_fecha from public.catalogo_items where item ilike '%PULL BOX NEMA%' order by item;

-- PARA DESHACERLO (los precios de antes, sin fecha ni fuente):
-- update public.catalogo_items c set precio = v.viejo, precio_fecha = null, precio_fuente = null
-- from (values (424,9.083),(425,10.5),(426,11.55),(427,14.7),(440,185),(428,36.75),(429,42),(430,100),
--              (431,15.12),(432,19.278),(433,24.045),(434,47.187),(435,80.787),(436,102.9)) as v(id, viejo)
-- where c.id = v.id and c.precio_fecha = date '2026-12-09';
