-- PL-F2 (28/11/2026) · Las corridas de tubo que manda MXP Planos.
-- SIN CORRER: va con la publicación de PL-F2, cuando Edgar la apruebe.
--
-- Planos manda en la cabecera del estimado cada corrida de tubo con su largo:
--   {"1/2\" EMT CONDUIT": [40, 20, 12.5], "3/4\" EMT CONDUIT": [85]}
-- y el estimador (autosConsumibles) pone por corrida 2 conectores y los straps
-- del NEC 358.30 (mínimo 2). Sin esta columna Planos crea el estimado igual,
-- sin las corridas, y el estimador sigue con la regla por pie (como hoy).
--
-- Solo añade una columna vacía: no toca ningún estimado que ya exista.
alter table public.estimados add column if not exists corridas jsonb;
comment on column public.estimados.corridas is
  'PL-F2: corridas de tubo de MXP Planos, {renglón de tubo: [pies de cada corrida]}. Null = sin corridas (regla por pie).';

-- Comprobación
select column_name, data_type from information_schema.columns
where table_schema = 'public' and table_name = 'estimados' and column_name = 'corridas';
