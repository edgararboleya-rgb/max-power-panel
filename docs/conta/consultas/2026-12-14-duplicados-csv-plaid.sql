-- =====================================================================
-- Consulta C-F35 (14-dic-2026): EL MISMO CARGO POR PLAID Y POR EL ESTADO
-- DE CUENTA DEL BANCO (el archivo QFX/OFX o un CSV). SOLO LEE: no cambia
-- nada, se puede correr las veces que haga falta, en producción o en una
-- copia. Se pega entera en el SQL Editor y se le da Run. (En el banco de
-- pruebas, con unos 1,500 movimientos, tarda unos 15 ms; en producción,
-- un segundo o poco más.)
--
-- QUÉ BUSCA. Los pares de la misma cuenta con el mismo monto y fechas a 3
-- días o menos, uno que entró por Plaid y otro por el estado de cuenta (el
-- archivo o un CSV), digan lo que digan (Plaid y el banco no escriben
-- igual el mismo cargo). Son, casi siempre, el mismo cargo dos veces: lo
-- importante es que solo UNO cuente. La importación ya los marca «posible
-- duplicado» al entrar (el que llega segundo, del que ya estaba), así que
-- lo normal es verlos «marcado, espera tu respuesta» o ya resueltos. Ojo:
-- la marca está en el que entró DESPUÉS; si el CSV entró antes que Plaid,
-- la marca la lleva el de Plaid, no el del CSV. Y con el banco de antes
-- del arreglo C-F35 (marca 2026120901), cuando dos cargos del mismo monto
-- llegaban en UNA MISMA carga y había un solo parecido del otro lado, el
-- primero se lo llevaba y el segundo entraba SIN marca: esos salen
-- «marcado de OTRO» (o «SIN LIGAR»). Revísalos uno por uno.
--
-- QUÉ ENSEÑA, en una sola tabla (el SQL Editor solo enseña la última):
--   · «1 resumen»: por cuenta, cuántos pares hay de cada clase;
--   · «2 detalle»: cada par, con lo que dice cada lado, su estado, si están
--     ligados por la marca, si ya están en el libro y qué hacer;
--   · «3 signo al revés»: pares con el MISMO monto pero de signo contrario
--     (un cargo de un lado y un abono del otro). No son duplicados que la
--     importación pueda ver: si salen muchos en una tarjeta, lo más seguro
--     es que el CSV se cargó con el signo al revés (un CSV de tarjeta que
--     trae los cargos en positivo), y eso es otro arreglo;
--   · «4 otra cuenta»: por cada dos cuentas, cuántos cargos del estado de
--     cuenta de UNA tienen uno de Plaid del mismo monto, a 3 días o menos,
--     en OTRA (los dos vivos y sin gemelo en su cuenta). La importación
--     solo compara dentro de la misma cuenta: si el CSV de una tarjeta se
--     cargó a otra cuenta que la de su conexión de Plaid, sus cargos no se
--     marcan y salen aquí, muchos juntos entre las mismas dos cuentas. Uno
--     o dos sueltos son casualidad (dos compras del mismo monto);
--   · «5 otra cuenta, detalle»: cada par de esas dos cuentas, solo cuando
--     son 3 o más (lo que no es casualidad).
-- Columnas: cuenta, cuantos (en los resúmenes), las fechas y el monto, el
-- texto y el estado de cada lado, «ligados» (la marca entre los dos; en
-- 4 y 5, las dos cuentas), «libro» (cuántos de los dos ya tienen
-- asiento), «parecidos» (cuántos del otro lado se le parecen a cada uno:
-- más de 1 = mirar cuál es su gemelo), qué hacer, y los ids (para
-- buscarlos o contestarlos).
--
-- LAS CLASES (columna «ligados»):
--   · marcado, espera tu respuesta: uno es «posible duplicado» del otro y
--     nadie ha dicho nada; no se registra hasta que se diga. Contéstalo en
--     la Bandeja («¿es el mismo?»).
--   · resuelto: dijiste que es el mismo: uno quedó ignorado. Bien.
--   · uno está ignorado: cuenta una vez. Bien (mira el motivo si extraña).
--     También el que quedó marcado y se ignoró sin contestar (a mano, o
--     porque Plaid lo quitó): ya no espera respuesta.
--   · dijiste que NO es el mismo: los dos cuentan, a sabiendas. Revisa solo
--     si el texto dice que sí lo es.
--   · antes del corte: uno es del 30-sep o antes (entró ignorado: está en
--     QuickBooks y en el saldo de apertura) y el otro, de después, cuenta
--     en la app y no está ligado a nada. Si es el mismo cargo (el banco lo
--     fechó un día antes que Plaid), cuenta DOS veces: en la apertura y en
--     la app. La importación no lo marca. Revisa.
--   · marcado de OTRO: uno de los dos ya está ligado a un tercero y el
--     otro no tiene gemelo: puede ser otro cargo (dos compras del mismo
--     monto esos días) o que la marca esté en el gemelo equivocado, y
--     entonces el que no tiene marca cuenta de más y nada lo frena. Revisa
--     cada uno.
-- (Los pares en que cada uno ya tiene su gemelo, en que el ignorado ya es
-- el gemelo de otro, o los dos de antes del corte, no salen: son otro par,
-- o los lleva QuickBooks.)
--   · SIN LIGAR: los dos cuentan y nada los frena. Es lo que hay que
--     arreglar: si es el mismo cargo, que lo diga Edgar (ignorar uno con
--     su motivo; si los dos ya están en el libro, des-casar uno antes).
-- Nada de esto lo hace la consulta: solo lo enseña.
-- =====================================================================
with corte as (
  select public.fn_puente_corte() as dia
),
mov0 as materialized (
  select x.id, x.cuenta, x.fecha, x.monto, x.descripcion, x.origen, x.estado, x.estado_motivo, x.posible_duplicado_de,
         x.duplicado, x.asiento_id, case when x.origen = 'plaid' then 'plaid' else 'banco' end as lado,
         x.fecha < (select c.dia from corte c) as antes
    from public.movimientos_banco x
   where x.origen in ('archivo', 'csv', 'plaid') and x.monto <> 0
),
-- (cada movimiento: ¿ya tiene su gemelo del otro lado? Él marcado de uno
-- del otro lado, o uno del otro lado marcado de él, sin «no es el mismo».
-- Con uniones y no con una subconsulta por fila: así no recorre todos los
-- movimientos por cada uno)
marcados as (
  select distinct o.posible_duplicado_de as id, o.lado
    from mov0 o
   where o.posible_duplicado_de is not null and o.duplicado is distinct from 'no_es_el_mismo'
),
mov as materialized (
  select m.*,
         (d.id is not null and d.lado <> m.lado and m.duplicado is distinct from 'no_es_el_mismo') or k.id is not null as ligado
    from mov0 m
    left join mov0 d on d.id = m.posible_duplicado_de
    left join marcados k on k.id = m.id and k.lado <> m.lado
),
pares as (
  select a.cuenta, a.fecha as fecha_banco, b.fecha as fecha_plaid, a.monto, a.descripcion as texto_banco, b.descripcion as texto_plaid,
         a.origen as origen_banco, a.estado as estado_banco, b.estado as estado_plaid, a.id as id_banco, b.id as id_plaid,
         (a.asiento_id is not null)::int + (b.asiento_id is not null)::int as libro,
         case
           when a.posible_duplicado_de = b.id or b.posible_duplicado_de = a.id then
             case coalesce(case when a.posible_duplicado_de = b.id then a.duplicado end,
                           case when b.posible_duplicado_de = a.id then b.duplicado end)
               when 'es_el_mismo' then 'resuelto: dijiste que es el mismo'
               when 'no_es_el_mismo' then 'dijiste que NO es el mismo'
               -- (el marcado que ya no espera: se ignoró sin contestar —a mano, o porque Plaid lo quitó—)
               else case when (a.posible_duplicado_de = b.id and a.estado = 'ignorado')
                           or (b.posible_duplicado_de = a.id and b.estado = 'ignorado')
                         then 'uno está ignorado: cuenta una vez'
                         else 'marcado, espera tu respuesta' end end
           -- (el ignorado que ya tiene su gemelo, o los dos con el suyo: es otro par, no este)
           when (a.estado = 'ignorado' and a.ligado) or (b.estado = 'ignorado' and b.ligado) or (a.ligado and b.ligado) then 'otro par'
           -- (uno de antes del corte, ignorado por eso, y el otro de después, vivo y suelto: puede contar dos veces)
           when a.antes <> b.antes
                and case when a.antes then not b.ligado and b.estado <> 'ignorado'
                         else not a.ligado and a.estado <> 'ignorado' end then 'antes del corte: revisa'
           when a.estado = 'ignorado' or b.estado = 'ignorado' then 'uno está ignorado: cuenta una vez'
           when a.ligado or b.ligado then 'marcado de OTRO: revisa cuál es su gemelo'
           else 'SIN LIGAR: los dos cuentan'
         end as ligados
    from mov a
    join mov b on b.cuenta = a.cuenta and b.monto = a.monto and b.fecha between a.fecha - 3 and a.fecha + 3
   where a.origen in ('archivo', 'csv') and b.origen = 'plaid' and not (a.antes and b.antes)
),
con_parecidos as (
  select p.*,
         count(*) over (partition by p.id_banco) as parecidos_banco,
         count(*) over (partition by p.id_plaid) as parecidos_plaid
    from pares p
),
detalle as (
  select '2 detalle'::text as seccion, c.cuenta, null::bigint as cuantos, c.fecha_banco, c.fecha_plaid, c.monto,
         c.texto_banco, c.texto_plaid, c.origen_banco, c.estado_banco, c.estado_plaid, c.ligados, c.libro,
         format('%s del banco · %s de Plaid', c.parecidos_plaid, c.parecidos_banco) as parecidos,
         case
           when c.ligados like 'SIN LIGAR%' then
             case c.libro
               when 0 then 'Los dos esperan en la Bandeja: si es el mismo cargo, que Edgar ignore uno (con su motivo).'
               when 1 then 'Uno ya está en el libro y el otro espera: si es el mismo, que Edgar ignore el que espera.'
               else 'Los dos están en el libro: si es el mismo, que Edgar des-case uno (su asiento se reversa) y lo ignore.' end
           when c.ligados like 'antes del corte%' then
             'Uno es de antes del corte (ya está en QuickBooks y en el saldo de apertura) y el otro, de después, cuenta en la app: '
             || 'si es el mismo cargo, cuenta dos veces. Si lo es, que Edgar ignore el de después (con su motivo; si ya está en el '
             || 'libro, des-casarlo antes).'
           when c.ligados like 'marcado de OTRO%' then
             'Uno de los dos ya está ligado a un tercer cargo y el otro no tiene marca. Si estos dos son el mismo cargo, el que no '
             || 'tiene marca cuenta de más: que Edgar lo ignore en la Bandeja (con su motivo; si ya está en el libro, des-casarlo '
             || 'antes), y si el otro espera su respuesta sobre el tercero, que conteste que no es el mismo. Si son dos cargos '
             || 'distintos, nada que hacer.'
           when c.ligados like 'dijiste que NO%' then 'Los dos cuentan porque así se dijo: revísalo solo si el texto dice que es el mismo.'
           when c.ligados like 'marcado,%' then 'Contéstalo en la Bandeja («¿es el mismo?»): hasta entonces el que está marcado no se registra.'
           else 'Nada que hacer.' end
         || case when c.parecidos_banco > 1 or c.parecidos_plaid > 1
                 then ' Hay más de uno del mismo monto esos días: mira cuál es su gemelo.' else '' end as que_hacer,
         c.id_banco, c.id_plaid
    from con_parecidos c
   where c.ligados <> 'otro par'
),
resumen as (
  select '1 resumen'::text as seccion, d.cuenta, count(*) as cuantos, min(d.fecha_banco) as fecha_banco, max(d.fecha_banco) as fecha_plaid,
         sum(d.monto) as monto, null::text as texto_banco, null::text as texto_plaid, null::text as origen_banco,
         null::text as estado_banco, null::text as estado_plaid, d.ligados, sum(d.libro)::int as libro, null::text as parecidos,
         'Fechas: del primero al último par de esta clase; monto: la suma.'::text as que_hacer, null::uuid as id_banco,
         null::uuid as id_plaid
    from detalle d
   group by d.cuenta, d.ligados
),
al_reves as (
  select '3 signo al revés'::text as seccion, a.cuenta, null::bigint as cuantos, a.fecha as fecha_banco, b.fecha as fecha_plaid,
         a.monto, a.descripcion as texto_banco, b.descripcion as texto_plaid, a.origen as origen_banco, a.estado as estado_banco,
         b.estado as estado_plaid, 'el mismo monto con el signo contrario'::text as ligados,
         (a.asiento_id is not null)::int + (b.asiento_id is not null)::int as libro, null::text as parecidos,
         'Si salen muchos en una cuenta, el CSV pudo cargarse con el signo al revés: avisa antes de tocar nada.'::text as que_hacer,
         a.id as id_banco, b.id as id_plaid
    from mov a
    join mov b on b.cuenta = a.cuenta and b.monto = -a.monto and b.fecha between a.fecha - 3 and a.fecha + 3
   where a.origen in ('archivo', 'csv') and b.origen = 'plaid'
),
-- (el estado de cuenta de una cuenta contra Plaid de OTRA: los dos vivos,
-- de después del corte y sin gemelo en su propia cuenta)
cruzados as (
  select a.cuenta as cuenta_banco, b.cuenta as cuenta_plaid, a.fecha as fecha_banco, b.fecha as fecha_plaid, a.monto,
         a.descripcion as texto_banco, b.descripcion as texto_plaid, a.origen as origen_banco, a.estado as estado_banco,
         b.estado as estado_plaid, (a.asiento_id is not null)::int + (b.asiento_id is not null)::int as libro, a.id as id_banco,
         b.id as id_plaid, count(*) over (partition by a.cuenta, b.cuenta) as entre_las_dos
    from mov a
    join mov b on b.monto = a.monto and b.cuenta <> a.cuenta and b.fecha between a.fecha - 3 and a.fecha + 3
   where a.origen in ('archivo', 'csv') and b.origen = 'plaid'
     and a.estado <> 'ignorado' and b.estado <> 'ignorado' and not a.antes and not b.antes and not a.ligado and not b.ligado
),
otra_cuenta as (
  select '4 otra cuenta'::text as seccion, x.cuenta_banco as cuenta, count(*) as cuantos, min(x.fecha_banco) as fecha_banco,
         max(x.fecha_banco) as fecha_plaid, sum(x.monto) as monto, null::text as texto_banco, null::text as texto_plaid,
         null::text as origen_banco, null::text as estado_banco, null::text as estado_plaid,
         format('estado de cuenta en %s, Plaid en %s', x.cuenta_banco, x.cuenta_plaid) as ligados, sum(x.libro)::int as libro,
         null::text as parecidos,
         case when count(*) >= 3
              then 'Muchos entre las mismas dos cuentas: ¿se cargó el CSV de una tarjeta a la cuenta equivocada? Avisa antes de tocar nada (el detalle, abajo).'
              else 'Uno o dos sueltos: casi seguro, dos compras distintas del mismo monto. Nada que hacer.' end as que_hacer,
         null::uuid as id_banco, null::uuid as id_plaid
    from cruzados x
   group by x.cuenta_banco, x.cuenta_plaid
),
otra_cuenta_detalle as (
  select '5 otra cuenta, detalle'::text as seccion, x.cuenta_banco as cuenta, null::bigint as cuantos, x.fecha_banco, x.fecha_plaid,
         x.monto, x.texto_banco, x.texto_plaid, x.origen_banco, x.estado_banco, x.estado_plaid,
         format('estado de cuenta en %s, Plaid en %s', x.cuenta_banco, x.cuenta_plaid) as ligados, x.libro, null::text as parecidos,
         'Si es el mismo cargo, el estado de cuenta está en la cuenta equivocada: avisa antes de tocar nada.'::text as que_hacer,
         x.id_banco, x.id_plaid
    from cruzados x
   where x.entre_las_dos >= 3
)
select * from (
  select * from resumen
  union all
  select * from detalle
  union all
  select * from al_reves
  union all
  select * from otra_cuenta
  union all
  select * from otra_cuenta_detalle
) t
order by t.seccion, t.cuenta,
         case when t.ligados like 'SIN LIGAR%' then 1 when t.ligados like 'antes del corte%' then 2 when t.ligados like 'marcado de OTRO%' then 3
              when t.ligados like 'dijiste que NO%' then 4 when t.ligados like 'marcado,%' then 5 else 6 end,
         t.ligados, t.fecha_banco, t.monto, t.id_banco, t.id_plaid;
