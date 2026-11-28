-- PL-F2 (28/11/2026) · Las corridas de tubo que manda MXP Planos.
-- SIN CORRER: va con la publicación de PL-F2, cuando Edgar la apruebe.
--
-- Planos manda en la cabecera del estimado cada corrida de tubo con su largo,
-- pegada a SU renglón (tubo + partida), para que cada letra de una propuesta
-- lleve solo las corridas de sus renglones:
--   {"1/2\" EMT CONDUIT": {"08-ROUGH": [40, 20, 12.5], "06-FEED": [85]}}
-- y el estimador (autosConsumibles) pone por corrida 2 conectores y los straps
-- del NEC 358.30 (mínimo 2). Sin esta columna Planos crea el estimado igual,
-- sin las corridas, y el estimador sigue con la regla por pie (como hoy).
-- Una clave reservada, "__deReceta": {renglón: cantidad}, dice cuántos de los
-- conectores y straps de los renglones son de recetas COMPLETAS de luz que Planos
-- abrió (solo labor): esos son del tubo de la receta, no de las corridas.
-- Y "__aMano": {tubo: {partida: pies}}, los pies de tubo puestos A MANO en Planos que
-- van dentro del renglón de las corridas: son tubo fuera de las tiradas. Y "__merma":
-- {tubo: {partida: pies}}, la merma de un alias con factor > 1 (no es tubo de las
-- tiradas ni tubo aparte).
--
-- Solo añade una columna vacía: no toca ningún estimado que ya exista.
alter table public.estimados add column if not exists corridas jsonb;
comment on column public.estimados.corridas is
  'PL-F2: corridas de tubo de MXP Planos, {tubo: {partida: [pies de cada corrida]}}, más "__deReceta": {renglón: cantidad} de las recetas completas de luz abiertas. Null = sin corridas (regla por pie).';

-- Comprobación
select column_name, data_type from information_schema.columns
where table_schema = 'public' and table_name = 'estimados' and column_name = 'corridas';
