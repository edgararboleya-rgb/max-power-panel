-- PL-F3, resto (14/12/2026): lo que quedó «nuestro» de la auditoría B/C del 09/12.
-- Ninguna de estas piezas la usa una receta, un alias o un estimado: $0 en juego hoy.
-- Cada cambio lleva el valor de hoy como condición: si Edgar ya lo cambió, no lo pisa.
--
-- C22 / C23 · conectores y coples EMT de tornillo, de ACERO, 1/2" a 1".
--   El 09/12 el verificador los tumbó creyendo que Bridgeport 230/240 eran de zamak.
--   No: en Elliott, «230 - 1/2" Steel Set/Screw Emt Connector» y «240 - 1/2" Steel
--   Set/Screw Emt Coupling»; las de zamak llevan -DC (230DC2, 241DC, 242DC).
--   Precios por pieza en Elliott (Bridgeport):
--     conector 230 / 231 / 232 → $0.32 / $0.52 / $0.75  (otras fotos de la página: $0.49 y $0.89)
--     cople    240 / 241 / 242 → $0.36 / $0.52 / $0.84  (otras fotos: $0.34–$0.42, $0.64, $1.00)
--   Se toma el del medio de lo visto. La escala queda derecha: el de 1-1/4" sigue arriba
--   ($0.85 el conector, $0.90 el cople). Las horas no se tocan.
-- B49 · 2" CABLE TO BEAM SUPPORT, en $0 y marcado «falta precio» desde el 14/09.
--   nVent Caddy CAT32HPBC (gancho J de 2" con soporte atornillable a viga): Zoro $11.19 c/u
--   en múltiplos de 50 (el verificador del 09/12 lo comprobó; el $8.49 del revisor no aparecía).
--   Queda en pareja con su gemelo a varilla (id 924, $8.39, Zoro).

-- ── aplicar ──
update public.catalogo_items set precio = 0.32, precio_fecha = date '2026-12-14', precio_fuente = 'Elliott Electric · Bridgeport 230, conector EMT 1/2" de tornillo, ACERO (el de zamak es 230DC2) (PL-F3, 14/12/2026)' where id = 282 and precio = 0.15;
update public.catalogo_items set precio = 0.52, precio_fecha = date '2026-12-14', precio_fuente = 'Elliott Electric · Bridgeport 231, conector EMT 3/4" de tornillo, ACERO (PL-F3, 14/12/2026)' where id = 283 and precio = 0.24;
update public.catalogo_items set precio = 0.75, precio_fecha = date '2026-12-14', precio_fuente = 'Elliott Electric · Bridgeport 232, conector EMT 1" de tornillo, ACERO (PL-F3, 14/12/2026)' where id = 284 and precio = 0.53;
update public.catalogo_items set precio = 0.36, precio_fecha = date '2026-12-14', precio_fuente = 'Elliott Electric · Bridgeport 240, cople EMT 1/2" de tornillo, ACERO (PL-F3, 14/12/2026)' where id = 292 and precio = 0.16;
update public.catalogo_items set precio = 0.52, precio_fecha = date '2026-12-14', precio_fuente = 'Elliott Electric · Bridgeport 241, cople EMT 3/4" de tornillo, ACERO (PL-F3, 14/12/2026)' where id = 293 and precio = 0.25;
update public.catalogo_items set precio = 0.84, precio_fecha = date '2026-12-14', precio_fuente = 'Elliott Electric · Bridgeport 242, cople EMT 1" de tornillo, ACERO (PL-F3, 14/12/2026)' where id = 294 and precio = 0.40;
update public.catalogo_items set precio = 11.19, precio_fecha = date '2026-12-14', precio_fuente = 'Zoro, nVent Caddy CAT32HPBC J-hook 2" con soporte atornillable a viga (ala 1/8"-1/2"), $11.19 c/u en múltiplos de 50 (PL-F3, 14/12/2026)', cero_motivo = null, cero_revisado = null where id = 926 and coalesce(precio, 0) = 0;

-- ── deshacer (solo si nadie lo cambió después) ──
-- update public.catalogo_items set precio = 0.15, precio_fecha = null, precio_fuente = null where id = 282 and precio = 0.32;
-- update public.catalogo_items set precio = 0.24, precio_fecha = null, precio_fuente = null where id = 283 and precio = 0.52;
-- update public.catalogo_items set precio = 0.53, precio_fecha = null, precio_fuente = null where id = 284 and precio = 0.75;
-- update public.catalogo_items set precio = 0.16, precio_fecha = null, precio_fuente = null where id = 292 and precio = 0.36;
-- update public.catalogo_items set precio = 0.25, precio_fecha = null, precio_fuente = null where id = 293 and precio = 0.52;
-- update public.catalogo_items set precio = 0.40, precio_fecha = null, precio_fuente = null where id = 294 and precio = 0.84;
-- update public.catalogo_items set precio = 0, precio_fecha = null, precio_fuente = null, cero_motivo = 'falta_precio', cero_revisado = date '2026-09-14' where id = 926 and precio = 11.19;
