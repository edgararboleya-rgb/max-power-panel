-- PL-F2 · F11/F12 (28/11/2026) · Unistrut straps para EMT de 1-1/4" a 4".
-- SIN CORRER: va con la publicación, cuando Edgar la apruebe.
--
-- Edgar (28/11): de 1-1/4" en adelante el EMT va en unistrut con cualquier soporte:
-- un unistrut strap de su talla por punto de apoyo, 1 ft de canal (fino hasta 2-1/2",
-- deep de 3" a 4") y 2 tapcons. El catálogo solo tenía el strap de 1/2", 3/4" y 1":
-- hasta correr esto, el estimado avisa «no encuentro … de 1-1/4"» (el canal y los
-- tapcons de esos apoyos salen igual).
--
-- PRECIOS: los pidió «como están en Home Depot» de base. Salen de las fichas de
-- Home Depot (Superstrut) que dio el buscador el 28/11/2026; 3-1/2" y 4" no los
-- vende Home Depot en acero y salen de Elliott Electric Supply. NO se pudieron
-- abrir en vivo (esas tiendas no están permitidas en la red de la sesión): hay
-- que confirmarlos. OJO: son precios de TIENDA; el de 1" que ya está en el
-- catálogo ($0.95) es de distribuidor, por eso el salto a 1-1/4" ($4.51).
--   1-1/4"  $4.51  Superstrut Z703-1-1/4EG  (universal Rigid/IMC/EMT)  homedepot.com/p/202077401
--   1-1/2"  $5.92  Superstrut Z703-1-1/2EG  (universal)                homedepot.com/p/202077402
--   2"      $6.78  Superstrut Z703-2EG      (universal)                homedepot.com/p/202077403
--   2-1/2"  $7.52  Superstrut Z702-2-1/2EG  (pipe strap, EMT = rígido) homedepot.com/p/202077424
--   3"      $7.84  Superstrut Z702-3EG                                 homedepot.com/p/100343311
--   3-1/2"  $10.39 Superstrut 702 3 1/2 EG                             elliottelectric.com 702312EG
--   4"      $11.70 Superstrut 702 4 EG                                 elliottelectric.com 7024EG
-- HORAS: propuesta (Edgar las revisa). Siguen las del strap de 1" ($0.035 h) y
-- suben con la talla como los power straps del catálogo.
--
-- Mismo nombre que los que ya hay («1"    EMT UNISTRUT STRAP»), con la talla delante:
-- el estimador busca la talla al principio del nombre (con guion o espacio).
-- No duplica: si ya existe un renglón con ese nombre (sin mirar espacios), no hace nada.
insert into public.catalogo_items (item, seccion, unidad, precio, horas_unidad, codigo, orden, precio_fecha, precio_fuente)
select v.item, 'RACEWAY', 'E', v.precio, v.horas, '09-COND', 465, date '2026-11-28', v.fuente
from (values
  ('1-1/4"  EMT UNISTRUT STRAP', 4.51,  0.040, 'Home Depot · Superstrut Z703-1-1/4EG (buscador, 28/11/2026, sin confirmar en vivo)'),
  ('1-1/2"  EMT UNISTRUT STRAP', 5.92,  0.045, 'Home Depot · Superstrut Z703-1-1/2EG (buscador, 28/11/2026, sin confirmar en vivo)'),
  ('2"  EMT UNISTRUT STRAP',     6.78,  0.050, 'Home Depot · Superstrut Z703-2EG (buscador, 28/11/2026, sin confirmar en vivo)'),
  ('2-1/2"  EMT UNISTRUT STRAP', 7.52,  0.060, 'Home Depot · Superstrut Z702-2-1/2EG (buscador, 28/11/2026, sin confirmar en vivo)'),
  ('3"  EMT UNISTRUT STRAP',     7.84,  0.070, 'Home Depot · Superstrut Z702-3EG (buscador, 28/11/2026, sin confirmar en vivo)'),
  ('3-1/2"  EMT UNISTRUT STRAP', 10.39, 0.080, 'Elliott Electric · Superstrut 702 3 1/2 EG (buscador, 28/11/2026, sin confirmar en vivo)'),
  ('4"  EMT UNISTRUT STRAP',     11.70, 0.090, 'Elliott Electric · Superstrut 702 4 EG (buscador, 28/11/2026, sin confirmar en vivo)')
) as v(item, precio, horas, fuente)
where not exists (
  select 1 from public.catalogo_items c
  where upper(regexp_replace(c.item, '\s+', ' ', 'g')) = upper(regexp_replace(v.item, '\s+', ' ', 'g'))
);

-- Comprobación: los 10 unistrut straps de EMT, de 1/2" a 4"
select item, precio, horas_unidad, precio_fuente from public.catalogo_items
where item ilike '%EMT UNISTRUT STRAP%' order by orden, item;
