-- PL-F3 · (09/12/2026) Bloques B y C de la auditoría del catálogo (e9g, 16/09): lo que se APLICA.
-- Edgar, 09/12: «Las cosas que sean preguntas que no sean muy eso, tomen la decisión ustedes… Solamente
-- déjame cosas bien particulares de dinero». Decidido por 9 revisores (uno por grupo) con la base y precios
-- en línea, y cada «aplicar» pasado por un escéptico que intentó tumbarlo. Resultado de los 122:
--   30 se aplican (este archivo) · 28 van a Edgar (docs/PREGUNTAS-JUEVES-2026-12-10.md en Planos)
--   · 59 se descartan (Edgar ya los cambió, ya no existen, o no se usan y no hay precio fiable)
--   · 5 los tumbó el escéptico.
-- Reglas: los números de Edgar mandan; sus horas solo se tocan si es un error de tecleo claro (o la fila no es
-- de su Excel); precios de tienda o distribuidor con su fuente; equipos grandes y luminarias no se tocan.
-- Cada sentencia lleva el valor de hoy como condición: si alguien ya lo cambió, no hace nada.
-- RESPALDO: public.catalogo_items_respaldo_20261209 (copia entera, 1,149 filas, con RLS) hecho antes de correrlo.
-- CORRIDO el 09/12/2026.

begin;

-- B11 · 1 1/2" ENT COUPLING · antes: E · $1.60 · 0.035 h (id 356, igual que el 16/09) → E · $1.60 · 0.045 h
--   En tu tabla de ENT, el acople lleva las mismas horas que el conector en todos los tamaños (0.02, 0.025, 0.03, 0.04). Solo el de 1-1/2" se sale: 0.035, menos que el de 1-1/4", cuando su conector lleva 0.045. Es un dígito mal tecleado, y el cambio no llega ni a 40 centavos por pieza.
update public.catalogo_items set horas_unidad = 0.045 where id = 356 and horas_unidad = 0.035;

-- B14 · 3/4" EXPLOSION PROOF SEAL-OFF · antes: E · $10.364 · 0.65 h (id 496, igual que el 16/09) → E · $48.95 · 0.65 h
--   Un sello a prueba de explosión de 3/4" (tipo EYS) no cuesta $10.36: en distribuidores sale entre $34 y $57. Se usa el de Elliott, Crouse-Hinds EYS21 a $48.95, que queda por debajo de la unión ($55.40) como corresponde. Las horas, 0.65, se dejan.
update public.catalogo_items set precio = 48.95, precio_fecha = date '2026-12-09', precio_fuente = 'Elliott Electric · Crouse-Hinds EYS21 sello 3/4" a prueba de explosión, $48.95 c/u (buscador, 09/12/2026, sin confirmar en vivo) (auditoría B/C, 09/12/2026)' where id = 496 and precio = 10.364;

-- B17 · 6" PVC CONDUIT .SCH 40 · antes: LF · $0 · 0.09 h → LF · $7.39 · 0.09 h
--   El tubo de 6" estaba en $0, con horas puestas: se regalaba el material. Se pone el precio del distribuidor eléctrico, no uno sacado de la escalera. Ningún estimado ni receta lo usa todavía.
update public.catalogo_items set precio = 7.39, precio_fecha = date '2026-12-09', precio_fuente = 'Elliott Electric PVC6 (Cantex A52GA12) 6" SCH 40 10 ft $73.92 = $7.39/ft (auditoría B/C, 09/12/2026)' where id = 28 and precio = 0;

-- B18 · 5" PVC CONDUIT .SCH 40 · antes: LF · $0 · 0.09 h → LF · $5.39 · 0.09 h
--   Igual que el de 6": el material estaba en $0 aunque tenía horas. Se pone el precio del distribuidor. Queda bien escalonado con el de 4" de su catálogo ($4,52/ft). Nadie lo usa todavía.
update public.catalogo_items set precio = 5.65, precio_fecha = date '2026-12-09', precio_fuente = 'Elliott Electric PVC5 (A52FA12) 5" SCH 40 10 ft $56.52 = $5.65/ft (auditoría B/C, 09/12/2026)' where id = 27 and precio = 0;

-- B19 · 5" PVC CONDUIT.SCH 80 · antes: LF · $0 · 0.075 h → LF · $9.65 · 0.075 h
--   El SCH 80 de 5" estaba en $0. Se pone el precio del distribuidor, comparado con Platt, en vez de sacarlo multiplicando el SCH 40. Nadie lo usa todavía.
update public.catalogo_items set precio = 9.65, precio_fecha = date '2026-12-09', precio_fuente = 'Elliott Electric 80PVC5 5" SCH 80 10 ft $96.55 = $9.65/ft; Platt 0069316 $10.23/ft (auditoría B/C, 09/12/2026)' where id = 39 and precio = 0;

-- B21 · 3" PVC-LB-FITTING · antes: E · $0.242 · 0.55 h → E · $52.92 · 0.55 h
--   Un LB de PVC de 3" no cuesta 24 centavos. El de 2-1/2" está en $28,96. Se pone el precio de Home Depot. Nadie lo usa y no se tocan las horas.
update public.catalogo_items set precio = 52.92, precio_fecha = date '2026-12-09', precio_fuente = 'Home Depot Cantex R5133670 3" LB PVC $52.92, precio de tienda (auditoría B/C, 09/12/2026)' where id = 105 and precio = 0.242;

-- B22 · 3 1/2" PVC-LB-FITTING · antes: E · $0.263 · 0.55 h → E · $94.58 · 0.55 h
--   Segundo LB de la serie que estaba a centavos. Se pone el precio del distribuidor eléctrico. Nadie lo usa y no se tocan las horas.
update public.catalogo_items set precio = 94.58, precio_fecha = date '2026-12-09', precio_fuente = 'Elliott Electric Cantex 5133671 3-1/2" LB PVC $94.58 (auditoría B/C, 09/12/2026)' where id = 106 and precio = 0.263;

-- B23 · 4" PVC-LB-FITTING · antes: E · $0.305 · 0.6 h → E · $96.79 · 0.6 h
--   LB de 4" a 30 centavos. Se pone el precio de Elliott, el mismo distribuidor y la misma marca que el de 3-1/2", para que el de 4" no quede más barato que el de 3-1/2". Nadie lo usa.
update public.catalogo_items set precio = 96.79, precio_fecha = date '2026-12-09', precio_fuente = 'Elliott Electric LB4 (Cantex 5133672) 4" LB PVC $96.79; Zoro $78.79 (auditoría B/C, 09/12/2026)' where id = 107 and precio = 0.305;

-- B24 · 5" PVC-LB-FITTING · antes: E · $0.368 · 0.65 h → E · $0 (va por cotización) · 0.65 h
--   No se encontró a la venta un LB de PVC de 5", así que no hay precio real que poner. En vez de dejar un precio falso de 37 centavos, va a $0 «por cotización», para que salte a la vista si algún día se usa. Nadie lo usa hoy.
update public.catalogo_items set precio = 0, cero_motivo = 'falta_precio', cero_revisado = date '2026-12-09', precio_fecha = date '2026-12-09', precio_fuente = 'Sin precio: no hay LB de PVC de 5" a la venta (Cantex y Carlon llegan a 4"); si un trabajo lo pide, precio del proveedor (auditoría B/C, 09/12/2026)' where id = 108 and precio = 0.368;

-- B25 · # 6 BARE COPPER WIRE · antes: LF · $0.16 · 0.009 h → LF · $0.75 · 0.009 h
--   A 16 centavos el pie, el cobre desnudo #6 vale menos que el cobre que trae. Se pone el precio de Home Depot por rollo, sin tocar las horas. Solo lo usa una receta (el rack IDF, 20 pies) y ningún estimado.
update public.catalogo_items set precio = 0.75, precio_fecha = date '2026-12-09', precio_fuente = 'Home Depot Southwire 10638566 #6 sólido desnudo 500 ft $374.67 = $0.75/ft, precio de tienda (auditoría B/C, 09/12/2026)' where id = 10 and precio = 0.16;

-- B28 · 6" PVC COUPLING · antes: E · $4.7 · 0.055 h → E · $19.82 · 0.055 h
--   El coupling de 6" tiene el precio del de 5" copiado ($4,70 los dos). Se pone el precio del distribuidor eléctrico, no los $8,50 que salían de la escalera. Queda en línea con el tubo de 6" (B17), que también va a precio de Elliott. Nadie lo usa.
update public.catalogo_items set precio = 19.82, precio_fecha = date '2026-12-09', precio_fuente = 'Elliott Electric Cantex 6141634 coupling 6" SCH 40 $19.82; Zoro $29.19 (auditoría B/C, 09/12/2026)' where id = 74 and precio = 4.7;

-- B29 · 4" PVC END BELL · antes: E · $4.358 · 0.5 h (id 116) → E · $4.358 · 0.3 h
--   La campana de 4" pide 0.5 h, más que la de 5" (0.4 h): la serie está al revés. Con 0.3 h queda en orden (3-1/2" 0.28, 4" 0.30, 5" 0.40). Nadie la ha usado en un estimado y es muy poca plata.
update public.catalogo_items set horas_unidad = 0.3 where id = 116 and horas_unidad = 0.5;

-- B33 · BREAKER 2P 60A · antes: E · $30 · 0.2 h (id 1014) → E · $30 · 0.35 h
--   Todos los breakers de 2 polos de 20A a 50A van a 0.3 h y el de 70A a 0.35 h. El de 60A se quedó en 0.2 h, menos que uno de 20A, y eso no tiene sentido. Es una de las dos filas que se agregaron aparte, al final de la lista. Se pone igual que el de 70A, que es del mismo tamaño. El precio de $30 está b
update public.catalogo_items set horas_unidad = 0.35 where id = 1014 and horas_unidad = 0.2;

-- B34 · BREAKER 2P 25A · antes: E · $25 · 0.2 h (id 1015) → E · $25 · 0.3 h
--   Sus vecinos de 2 polos (20A, 30A, 40A, 50A) van todos a 0.3 h, y este se quedó en 0.2 h. Se iguala a 0.3 h. El precio $25 se deja.
update public.catalogo_items set horas_unidad = 0.3 where id = 1015 and horas_unidad = 0.2;

-- B36 · # 2/0 LUGS · antes: E · $36.75 · 0.2 h (id 568) → E · $4.62 · 0.2 h
--   Un lug de 2/0 a $36.75 costaba más que uno de 500 MCM ($22.89); parece un punto decimal corrido ($3.675). El precio real de distribuidor es $4.62, que encaja entre el de 1/0 ($3.49) y el de 250 ($9.66). Nadie lo ha usado en un estimado.
update public.catalogo_items set precio = 4.62, precio_fecha = date '2026-12-09', precio_fuente = 'Zoro: ILSCO TA-2/0-EC, paquete de 4 a $18.49 = $4.62 c/u (auditoría B/C, 09/12/2026)' where id = 568 and precio = 36.75;

-- B37 · # 250 MCM POLARIS CONNECTORS · antes: E · $92.40 · 0.5 h (id 574) → E · $92.40 · 0.25 h
--   El conector de 250 pide 0.5 h, el doble que el de 350 (0.25 h) y más que el de 500 (0.3 h). Uno más chico no puede llevar más tiempo. Se pone en 0.25 h, igual que el de 350, y la serie queda en orden. Nadie lo ha usado. El precio no cambia.
update public.catalogo_items set horas_unidad = 0.25 where id = 574 and horas_unidad = 0.5;

-- B38 · # 250 MCM LUGS · antes: E · $9.66 · 0.5 h (id 569) → E · $9.66 · 0.25 h
--   Mismo problema que su hermano Polaris: el lug de 250 pide 0.5 h y el de 350 solo 0.25 h. Se pone en 0.25 h. El de 350, que sí se usa (40 en un estimado), ya va a 0.25 h. Nadie ha usado el de 250. El precio no cambia.
update public.catalogo_items set horas_unidad = 0.25 where id = 569 and horas_unidad = 0.5;

-- B43 · CABLE HOLDER · antes: E · $0 · 0.3 h (id 792, pararrayos, sin motivo de cero) → E · $2.60 · 0.3 h
--   Es una pieza de cobre que se compra y está a $0 sin ningún motivo, mientras sus vecinas de la misma sección sí tienen precio. Le pongo el precio de distribuidor. Las horas (0,3) son tuyas y no son un error de tecleo, así que no las toco aunque la auditoría proponía 0,12.
update public.catalogo_items set precio = 2.60, precio_fecha = date '2026-12-09', precio_fuente = 'Steiner Electric, Harger 262 Cu Adhesive Cable Holder, $2.60 c/u (auditoría B/C, 09/12/2026)' where id = 792 and coalesce(precio,0) = 0;

-- B44 · TEE CABLE SPLICE · antes: E · $0 · 0.6 h (id 794, pararrayos, sin motivo de cero) → E · $48.86 · 0.6 h
--   El empalme en T está a $0 y el recto de al lado cuesta $12. Los $18 de la auditoría salían de comparar con otras filas, no de un precio real. El precio de distribuidor más bajo que encontré es $48.86, y otros lo venden a $102 y a $137. Lo pongo a $48.86. Si tu proveedor de pararrayos te lo da más ba
update public.catalogo_items set precio = 48.86, precio_fecha = date '2026-12-09', precio_fuente = 'KSC Direct (Kirby Risk), nVent ERICO LPC510 cable T-connector cobre, $48.86 c/u (auditoría B/C, 09/12/2026)' where id = 794 and coalesce(precio,0) = 0;

-- B45 · BONDING PLATE · antes: E · $0 · 0.6 h (id 791, pararrayos, sin motivo de cero) → E · $23.27 · 0.6 h
--   La placa de unión es de bronce y está a $0 sin motivo. Le pongo el precio real de distribuidor ($23.27), no los $20 que estimó la auditoría. Las horas no se tocan.
update public.catalogo_items set precio = 23.27, precio_fecha = date '2026-12-09', precio_fuente = 'Steiner Electric, Harger 217 Bonding Plate bronce estañado, $23.27 c/u (auditoría B/C, 09/12/2026)' where id = 791 and coalesce(precio,0) = 0;

-- B46 · BONDING LUG · antes: E · $0 · 0.4 h (id 795, pararrayos, sin motivo de cero) → E · $2.35 · 0.4 h
--   El terminal de unión está a $0 sin motivo. La auditoría puso $10 comparando con otras filas, pero el precio real de distribuidor del terminal de cobre es mucho menor: $2.35 la pieza (se vende en caja de 10). Las horas no se tocan.
update public.catalogo_items set precio = 2.35, precio_fecha = date '2026-12-09', precio_fuente = 'ISP Supplies, Harger 214 Copper Bonding Lug, caja de 10 a $23.46 = $2.35 c/u (auditoría B/C, 09/12/2026)' where id = 795 and coalesce(precio,0) = 0;

-- B48 · 2" CABLE TO ROD SUPPORT · antes: E · $0 · 0.12 h (id 924, TELECOM, marcado «falta precio») → E · $8.39 · 0.12 h
--   Es un gancho J de 2" que se compra en el almacén. El propio sistema ya lo había marcado como «falta precio», o sea un error de dato y no una decisión tuya. Los $4.50 de la auditoría eran provisionales y copiados de otra fila, así que pongo el precio real de distribuidor. Las horas se quedan. También
update public.catalogo_items set precio = 8.39, precio_fecha = date '2026-12-09', precio_fuente = 'Zoro, nVent Caddy CAT32HP4Z34 J-hook 2" con clip a varilla 1/4", $8.39 c/u en múltiplos de 50 (auditoría B/C, 09/12/2026)', cero_motivo = null, cero_revisado = null where id = 924 and coalesce(precio,0) = 0;

-- B55 · Extra LF Romex 6/3 NM · antes: LF · $5.15 · 0.025 h (id 973, fila importada, no está en tu Excel) → LF · $5.15 · 0.04 h
--   Esta fila importada le da al 6/3 en remodelación las mismas 0,025 h por pie que al 14/2. Eso es menos que tu propio 6/3 en obra nueva (31 h por millar, o sea 0,031 por pie), y en remodelación no puede costar menos. 0,04 es tu 31 h por millar más un 30 % por remodelación. El 14/2 y el 12/2 no se toca
update public.catalogo_items set horas_unidad = 0.04 where id = 973 and horas_unidad = 0.025;

-- B58 · VOICE EVAC SPEAKER · antes: EA · $145 · 0.75 h (id 856) → EA · $53.99 · 0.5 h
--   Los $145 se copiaron del módulo de alarma por error: esta fila no existía en tu Excel. Se pone el precio real de una bocina sola de techo y las 0,5 h de tu FIRE ALARM SPEAKER, que es el mismo montaje.
update public.catalogo_items set precio = 53.99, horas_unidad = 0.5, precio_fecha = date '2026-12-09', precio_fuente = 'firealarm.com, System Sensor SPCWL bocina de techo blanca $53.99, precio de tienda en linea (auditoría B/C, 09/12/2026)' where id = 856 and precio = 145 and horas_unidad = 0.75;

-- B61 · LED HIGH-BAY · antes: EA · $145 · 1 h (id 742) → EA · $145 · 1.5 h (el precio no se toca)
--   Un high-bay se cuelga a 25-30 ft desde un lift y hoy tiene menos horas que un troffer de superficie (1,25 h). Esta fila no es de tu Excel: vino de Bluebeam y el alta original le ponía 1,5 h. Queda igual que el vapor-tight y el track de 8' (1,5 h).
update public.catalogo_items set horas_unidad = 1.5 where id = 742 and horas_unidad = 1;

-- B63 · Lutron Pico Remote (wall mount) · antes: EA · $48 · 0.4 h (id 957) → EA · $48 · 0.25 h
--   Es el mismo control de pilas que el Caseta Pico (0,25 h) más un soporte de pared: no lleva cable ni caja. Hoy cuesta el doble de horas que un interruptor cableado. Es una fila importada el 14/09, no de tu Excel. El precio de $48 se queda.
update public.catalogo_items set horas_unidad = 0.25 where id = 957 and horas_unidad = 0.4;

-- B75 · SECONDARY CONDUCTOR · antes: MLF · $0 · 15 h (id 790), igual que el 16/09 → LF · $0 · 0.015 h (el precio NO se pone en $5)
--   Solo se cambia la forma de contar, de miles de pies a pies, con tus mismas horas. Así queda igual que su pareja, el conductor principal. Además, si alguien escribe a mano 300 en esa línea, ya no cuenta como 300,000 pies. El $5/pie de la auditoría era provisional y en línea no hay un precio confiable
update public.catalogo_items set unidad = 'LF', horas_unidad = 0.015 where id = 790 and unidad = 'MLF' and precio = 0 and horas_unidad = 15;

-- C10 · ULTRASONIC OCCUPANCY SENSOR WT-1105 · antes: E · $105 · 0,5 h (igual que el 16/09; id 777) → E · $105 · 1,1 h
--   En tu Excel este sensor tiene 1,1 h, en línea con sus hermanos WT-605 (1,05 h) y WT-2205 (1,0 h) y con lo que cobraste por los sensores en Stuart (1 a 1,26 h). El 0,5 h no es tuyo: se coló al pasar al catálogo. Se le devuelve tu número. El precio no se toca: $105 contra $106.72 en tu Excel.
update public.catalogo_items set horas_unidad = 1.1 where id = 777 and horas_unidad = 0.5;

-- C21 · 5/8" GROUND ROD CLAMP · antes: E · $0.75 · 0.3 h (igual que el 16/09) → E · $4.35 · 0.3 h. Además la de 1/2" pasa de $0.85 a $3.13 y la de 3/4" de $1.25 a $5.22; 
--   Una abrazadera de bronce no cuesta $0.75 (en tienda anda en $3 a $5), y la familia estaba al revés: la de 5/8" salía más barata que la de 1/2". Se ponen las tres con precio de Home Depot; tus horas (0.25 y 0.3 h) se quedan como están.
update public.catalogo_items set precio = 4.35, precio_fecha = date '2026-12-09', precio_fuente = 'Home Depot · Southwire 65176440 abrazadera de bronce para varilla 5/8", precio de tienda (auditoría B/C, 09/12/2026)' where id = 803 and precio = 0.75;
update public.catalogo_items set precio = 3.13, precio_fecha = date '2026-12-09', precio_fuente = 'Home Depot · Southwire 65176340 abrazadera de bronce para varilla 1/2", precio de tienda (auditoría B/C, 09/12/2026)' where id = 802 and precio = 0.85;
update public.catalogo_items set precio = 5.22, precio_fecha = date '2026-12-09', precio_fuente = 'Home Depot · NSi GRC-3834 abrazadera de bronce para varilla 3/8"-3/4", precio de tienda (auditoría B/C, 09/12/2026)' where id = 804 and precio = 1.25;

-- C32 · # 6 RE-BAR · antes: LF · $0.37 · 0.03 h (id 9, igual que el 16/09) → LF · $1.10 · 0.03 h
--   $0,37 el pie es lo que cuesta la varilla #3 (3/8"). La #6 (3/4") pesa cuatro veces más y hoy se vende a unos $1,10-1,16 el pie. Nadie la usa en estimados ni recetas, así que se corrige sin riesgo. Las horas no se tocan.
update public.catalogo_items set precio = 1.10, precio_fecha = date '2026-12-09', precio_fuente = 'Steel Supply LP (steelsupplylp.com): varilla #6 grado 60 de 20 ft a $22.07 (1-49 barras) = $1.10/ft; Ernest Maier REBAR6 $1.16/ft (auditoría B/C, 09/12/2026)' where id = 9 and precio = 0.37;

commit;

-- Comprobación: lo que cambió contra el respaldo
select c.id, c.item, r.unidad||' · '||r.precio||' · '||r.horas_unidad as antes, c.unidad||' · '||c.precio||' · '||c.horas_unidad as ahora
from public.catalogo_items c join public.catalogo_items_respaldo_20261209 r using (id)
where (c.precio, c.horas_unidad, c.unidad) is distinct from (r.precio, r.horas_unidad, r.unidad) order by c.id;

-- PARA DESHACERLO (vuelve esas filas a como estaban en el respaldo):
-- update public.catalogo_items c set precio = r.precio, horas_unidad = r.horas_unidad, unidad = r.unidad,
--        precio_fecha = r.precio_fecha, precio_fuente = r.precio_fuente, cero_motivo = r.cero_motivo, cero_revisado = r.cero_revisado
-- from public.catalogo_items_respaldo_20261209 r
-- where c.id = r.id and c.id in (9, 10, 27, 28, 39, 74, 105, 106, 107, 108, 116, 356, 496, 568, 569, 574, 742, 777, 790, 791, 792, 794, 795, 802, 803, 804, 856, 924, 957, 973, 1014, 1015);
