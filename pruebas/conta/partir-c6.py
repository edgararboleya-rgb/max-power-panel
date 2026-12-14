#!/usr/bin/env python3
# =====================================================================
# partir-c6.py — c6-banco.sql en PARTES (tres, desde el 14-dic-2026) para
# pegar en el SQL Editor de Supabase, cuando el archivo entero no entra (el
# editor protesta por su tamaño: pasa del 1,2 MB).
#
#   python3 pruebas/conta/partir-c6.py              escribe las partes
#   python3 pruebas/conta/partir-c6.py --comprobar  no escribe nada: dice
#                                                   si las partes que hay
#                                                   son las de c6-banco.sql
#                                                   de hoy (sale 1 si no)
#   … --fuente <archivo> --destino <carpeta>        (para las pruebas: parte
#                                                   otro archivo, y escribe
#                                                   o compara en otra
#                                                   carpeta)
#
# LA FUENTE SIGUE SIENDO docs/conta/c6-banco.sql (con su historia y sus
# explicaciones). Las partes se GENERAN con este script, no se editan a
# mano: docs/conta/c6-banco-parte1.sql, -parte2.sql y -parte3.sql (PARTES,
# abajo). Si sobra una parte de antes (una -parte4.sql, o la -parte3.sql si
# un día vuelven a ser dos), al escribir se borra y --comprobar lo dice.
#
# (14-dic-2026, C-F21) ANTES ERAN DOS, cortadas siempre al empezar una
# sección numerada. La parte 1 (secciones 0 a 4) quedó a 907 bytes del tope
# y no había otro corte: la sección 4 sola mide unos 360 KB, y la 4 con la 5,
# más de 550 KB. Ahora son TRES y el corte puede ir también DENTRO de una
# sección, entre dos «unidades» (abajo); así cada parte queda en unos
# 440 KB, con más de 200 KB de margen cada una.
#
# Cómo corta:
#   · siempre en una frontera de sentencia de nivel superior (fuera de un
#     cuerpo $$…$$ o $f$…$f$, de una cadena '…' o "…" y de un comentario):
#     ninguna sentencia se parte. El corte va al empezar la línea que sigue
#     al «;» de la sentencia de antes, así los comentarios de la siguiente
#     van con ella;
#   · solo donde empieza una UNIDAD: al empezar una sección numerada del
#     archivo («-- N · …»), o justo antes de un «create function» o de un
#     «drop function» (un drop va con el create que le sigue: nunca se corta
#     después de un drop). Así cada función va con su «revoke» y su «grant»;
#   · y nunca entre una función y un «revoke» suyo: si un revoke de más
#     abajo es de una función creada más arriba, no se corta en medio (con el
#     archivo partido, entre un pegado y el siguiente esa función quedaría
#     abierta a la API: Supabase da EXECUTE a anon y a authenticated en cada
#     función nueva, y el revoke lo quita);
#   · la parte 1 lleva entera la sección 0 (las precondiciones) y la
#     función de la marca (fn_banco_version); la última lleva el comentario
#     de siempre de esa función (sección 13) y los sellos (sección 14);
#   · de todas las maneras de cortar así, la que deja la parte más grande lo
#     más chica posible; cada parte, menos de 650.000 bytes (si no se puede,
#     no escribe nada y lo dice: entonces se sube PARTES y se cuentan las
#     partes nuevas en el README de pruebas/conta, paso 5).
# Además, antes de partir mira que fuera de las funciones ninguna sentencia
# deje algo de la sesión para la siguiente (una tabla temporal, un «set
# local» —salvo el lock_timeout del principio—, un set_config): con el
# archivo partido, la parte siguiente es otra transacción y no lo vería.
#
# Qué lleva cada una:
#   · una cabecera corta (qué es y el orden de pegado);
#   · la parte 1: del «set local lock_timeout» del principio (con las
#     precondiciones: MX000 si faltan c2, c3 o c4 o son viejas) hasta el
#     primer corte. La historia de las rondas (la cabecera larga, solo
#     comentarios) se queda en c6-banco.sql;
#   · las demás: su «set local lock_timeout» y LA GUARDA (abajo), y del
#     corte de antes al siguiente; la última, hasta el final: los sellos (las
#     huellas del banco y las de c2) y el resumen corto de siempre;
#   · el trozo de c6-banco.sql, TAL CUAL, entre dos líneas «-- >>>>> …» y
#     «-- <<<<< …» (en la última, desde la «-- >>>>> …» hasta el final): esos
#     trozos, uno detrás de otro, son c6-banco.sql entero menos su cabecera de
#     comentarios (lo comprueban --comprobar y c6-partes.sh);
#   · todas menos la última terminan dejando dicho en la base qué parte se
#     pegó: el comentario de fn_banco_version pasa a «c6-banco.sql A MEDIAS:
#     pegada la parte K de N (marca …)», y un select que dice cuál va
#     después. La última no lo toca: su sección 13 le devuelve el comentario
#     de siempre, igual que el archivo entero.
# LA GUARDA de la parte K (K > 1): fn_banco_version() tiene que ser la marca
# de esta versión, y su comentario decir que la última parte pegada de esta
# marca es la K-1 o una posterior, o ser el de siempre con las huellas
# selladas del banco iguales a las de ahora (el archivo entero, o todas sus
# partes, ya pegados: entonces se puede volver a pegar cualquiera; las
# huellas lo confirman, por si se pegó a medias algo que no deja dicho nada,
# como la parte 1 del partidor de antes). Si no, para con MX000 y no toca
# nada: la parte 2 sin la 1, la 3 sin la 2.
# Todas juntas, pegadas en orden, dejan la base IGUAL que el archivo entero
# (lo comprueba pruebas/conta/c6-partes.sh con la foto del catálogo), y cada
# una se puede pegar dos veces.
# =====================================================================
import os
import re
import sys

TOPE = 650_000
PARTES = 3
AQUI = os.path.dirname(os.path.abspath(__file__))
DOCS = os.path.normpath(os.path.join(AQUI, '..', '..', 'docs', 'conta'))
FUENTE = os.path.join(DOCS, 'c6-banco.sql')
DESDE = '-- >>>>> desde aquí, c6-banco.sql tal cual (parte {k} de {n}) >>>>>\n'
HASTA = '-- <<<<< hasta aquí, c6-banco.sql tal cual (parte {k} de {n}) <<<<<\n'
A_MEDIAS = 'c6-banco.sql A MEDIAS: pegada la parte {k} de {n} (marca {marca}).'


def nombre_parte(k):
    return f'c6-banco-parte{k}.sql'


def sentencias(s):
    """Las sentencias de nivel superior de s: (inicio, fin) de cada una,
    con su «;». Salta comentarios (-- y /* */, anidados) y no corta dentro
    de una cadena, de un identificador entre comillas ni de un cuerpo con
    dólares ($$, $f$, $b$…)."""
    i, n, inicio = 0, len(s), None
    while i < n:
        c = s[i]
        if s.startswith('--', i):
            j = s.find('\n', i)
            i = n if j < 0 else j + 1
            continue
        if s.startswith('/*', i):
            prof, i = 1, i + 2
            while i < n and prof:
                if s.startswith('/*', i):
                    prof, i = prof + 1, i + 2
                elif s.startswith('*/', i):
                    prof, i = prof - 1, i + 2
                else:
                    i += 1
            continue
        if c.isspace():
            i += 1
            continue
        if inicio is None:
            inicio = i
        if c == "'":
            i += 1
            while i < n:
                if s[i] == "'":
                    if i + 1 < n and s[i + 1] == "'":
                        i += 2
                        continue
                    i += 1
                    break
                i += 1
            continue
        if c == '"':
            j = s.find('"', i + 1)
            if j < 0:
                raise SystemExit('partir-c6: un identificador entre comillas sin cerrar')
            i = j + 1
            continue
        if c == '$':
            m = re.match(r'\$([A-Za-z_][A-Za-z0-9_]*)?\$', s[i:i + 80])
            if m:
                tag = m.group(0)
                j = s.find(tag, i + len(tag))
                if j < 0:
                    raise SystemExit('partir-c6: un cuerpo %s sin cerrar' % tag)
                i = j + len(tag)
                continue
        if c == ';':
            yield inicio, i + 1
            inicio = None
        i += 1
    if inicio is not None:
        raise SystemExit('partir-c6: el archivo termina con una sentencia sin su «;»')


def marca_de(s):
    m = re.search(r'create or replace function public\.fn_banco_version\(\)[\s\S]*?select (\d{10})::bigint', s)
    if not m:
        raise SystemExit('partir-c6: no encuentro la marca de la versión (fn_banco_version) en c6-banco.sql')
    return m.group(1)


def normal(t):
    """La sentencia en una línea y en minúsculas (para leer qué es)."""
    return ' '.join(t.split()).lower()


def nombre_limpio(n):
    """«public.fn_x» o «"fn_x"» → «fn_x»."""
    return n.strip().split('.')[-1].strip('"')


def funciones_de(lista):
    """Los nombres de las funciones de una lista «public.a(int), b(text)»:
    lo que va antes de cada «(» de nivel 0."""
    nombres, prof, actual = [], 0, ''
    for ch in lista:
        if ch == '(':
            if prof == 0:
                nombres.append(nombre_limpio(actual))
            prof += 1
        elif ch == ')':
            prof -= 1
        elif prof == 0:
            actual = '' if ch == ',' else actual + ch
    return nombres


def creada(t):
    m = re.match(r'create (?:or replace )?(?:function|procedure) ([^\s(]+)\s*\(', t)
    return nombre_limpio(m.group(1)) if m else None


def revocadas(t):
    """De un «revoke … on function a(…), b(…) from …»: ['a', 'b']; de un
    «revoke … on all functions …»: '*'; de otra cosa: []."""
    if not t.startswith('revoke '):
        return []
    if re.match(r'revoke .*? on all (functions|procedures|routines) ', t):
        return '*'
    m = re.match(r'revoke .*? on (?:function|procedure|routine) (.+) from ', t)
    return funciones_de(m.group(1)) if m else []


def deja_sesion(t):
    """Si una sentencia que no es una función deja algo de la sesión para
    las siguientes, qué (si no, None)."""
    for patron, que in ((r'\btemp(orary)?\s+(table|view|sequence)\b', 'una tabla temporal'),
                        (r'\bset\s+local\b', 'un «set local»'),
                        (r'\bset_config\s*\(', 'un set_config'),
                        (r'\bpg_temp\.', 'algo de pg_temp'),
                        (r'\bprepare\s+\w', 'un prepare')):
        if re.search(patron, t):
            return que
    return None


def linea(s, pos):
    return s.count('\n', 0, pos) + 1


def cabecera(k, n, marca):
    pasos = []
    for j in range(1, n + 1):
        if j < n:
            pasos.append(f'--   {j}. Pega {nombre_parte(j)} y ejecuta (dice «ahora la parte {j + 1}»).')
        else:
            pasos.append(f'--   {j}. Pega {nombre_parte(j)} y ejecuta: termina con el resumen corto de\n'
                         f'--      siempre, todo en true.')
    pasos = '\n'.join(pasos)
    return f"""-- =====================================================================
-- C6 · EL BANCO — c6-banco.sql, PARTE {k} DE {n} (marca {marca}).
-- GENERADA por pruebas/conta/partir-c6.py desde docs/conta/c6-banco.sql:
-- no se edita a mano. Es lo mismo que el archivo entero, en {n} pegados,
-- para cuando el SQL Editor de Supabase no deja pegarlo de una vez. La
-- historia y el porqué de cada cosa están en c6-banco.sql.
{pasos}
-- Una parte sin las de antes de esta misma marca para con MX000 y no toca
-- nada. Cada una se puede pegar otra vez. Hasta pegar la {n} el banco queda
-- a medias (sus huellas sin sellar: el control lo dice en rojo): no uses la
-- app del banco hasta entonces.
-- Lo de c6-banco.sql va tal cual entre las líneas «-- >>>>> …» y «-- <<<<< …»
-- (en la última parte, desde la «-- >>>>> …» hasta el final).
-- =====================================================================
"""


def guarda(k, n, marca, comentario):
    return f"""set local lock_timeout = '500ms';

-- LA GUARDA de la parte {k} de {n}: antes tiene que estar pegada, de ESTA
-- versión (su fn_banco_version() dice {marca}), la parte {k - 1}. Lo dice el
-- comentario de esa función: la última parte pegada; o el de siempre, si el
-- archivo entero (o todas sus partes) ya se pegó, y entonces las huellas
-- selladas del banco son las de ahora (si no lo son, algo se pegó a medias
-- después: una parte 1 de un partidor de antes, que no dejaba dicho nada).
-- Si no, para aquí y no toca nada (MX000).
do $$
declare
  v_ver    bigint;
  v_com    text;
  v_paso   int;
  v_entero boolean := false;
begin
  if to_regprocedure('public.fn_banco_version()') is not null then
    execute 'select public.fn_banco_version()' into v_ver;
    v_com := obj_description(to_regprocedure('public.fn_banco_version()'), 'pg_proc');
  end if;
  if v_ver is distinct from {marca} then
    raise exception using
      errcode = 'MX000',
      message = format('c6-banco (parte {k} de {n}) NO se aplicó, no se tocó nada: antes van las partes de esta misma versión '
                       '(marca {marca}), en orden, y la base tiene %s. Pega {nombre_parte(1)} y las siguientes; o el '
                       'archivo entero, c6-banco.sql.',
                       case when v_ver is null then 'el banco sin pegar' else 'el banco de la marca ' || v_ver end);
  end if;
  if v_com = {comentario} then
    if to_regprocedure('public.fn_banco_huellas()') is not null
       and to_regprocedure('public.fn_banco_huellas_calcular()') is not null then
      execute 'select not exists (select 1 from public.fn_banco_huellas() h
                                    full join public.fn_banco_huellas_calcular() a on a.tipo = h.tipo and a.objeto = h.objeto
                                   where a.md5 is distinct from h.md5)'
        into v_entero;
    end if;
    v_paso := case when v_entero then {n} end;
  else
    v_paso := (regexp_match(v_com, '^c6-banco\\.sql A MEDIAS: pegada la parte ([0-9]+) de {n} \\(marca {marca}\\)\\. '))[1]::int;
  end if;
  if v_paso is null or v_paso < {k - 1} then
    raise exception using
      errcode = 'MX000',
      message = format('c6-banco (parte {k} de {n}) NO se aplicó, no se tocó nada: antes va la parte %s de esta misma versión '
                       '(marca {marca}); %s. Pega las partes en orden, desde esa; o el archivo entero, c6-banco.sql.',
                       coalesce(v_paso + 1, 1),
                       case when v_paso is not null then 'la última pegada es la ' || v_paso
                            when v_com = {comentario} then 'el banco no está entero (sus huellas no son las que se sellaron)'
                            else 'la base no dice qué partes se pegaron' end);
  end if;
end $$;

"""


def final(k, n, marca):
    aviso = A_MEDIAS.format(k=k, n=n, marca=marca)
    falta = (f'Falta la parte {n}.' if k + 1 == n else f'Faltan la parte {k + 1} y la {n}, en orden.' if k + 2 == n
             else f'Faltan las partes {k + 1} a {n}, en orden.')
    comentario = f'{aviso} {falta}'
    return f"""
-- (Fin de la parte {k} de {n}.) Lo escribe partir-c6.py: deja dicho en la
-- base que esta parte se pegó (en el comentario de fn_banco_version; la
-- última parte le devuelve el de siempre, como el archivo entero), para que
-- la guarda de la siguiente lo compruebe.
comment on function public.fn_banco_version() is '{comentario}';
select 'c6 · parte {k} de {n}' as control,
       public.fn_banco_version() = {marca}
         and obj_description(to_regprocedure('public.fn_banco_version()'), 'pg_proc') = '{comentario}' as ok,
       to_jsonb('Pegada la parte {k} de {n} de c6-banco.sql (marca {marca}). Ahora pega {nombre_parte(k + 1)}: hasta pegar '
                'la {n} el banco está a medias y su control lo dice en rojo.'::text) as detalle;
"""


def generados(k, n, marca, comentario):
    """Lo que la parte k lleva antes y después del trozo de c6-banco.sql."""
    antes = cabecera(k, n, marca) + (guarda(k, n, marca, comentario) if k > 1 else '') + DESDE.format(k=k, n=n)
    despues = (HASTA.format(k=k, n=n) + final(k, n, marca)) if k < n else ''
    return antes, despues


def partes(fuente, n=PARTES):
    s = open(fuente, encoding='utf-8').read()
    marca = marca_de(s)
    sts = list(sentencias(s))
    if not sts:
        raise SystemExit('partir-c6: c6-banco.sql no tiene sentencias')
    # Dónde empieza lo que se pega: el comentario del «set local
    # lock_timeout» del principio (la cabecera larga, antes, es historia, y
    # no puede tener ninguna sentencia).
    k0 = s.find('set local lock_timeout')
    if k0 < 0 or sts[0][0] != k0:
        raise SystemExit('partir-c6: la primera sentencia de c6-banco.sql tiene que ser el «set local lock_timeout» del '
                         'principio (lo de antes es la historia, solo comentarios)')
    ini = s.rfind('\n-- (Lo primero', 0, k0)
    ini = k0 if ini < 0 else ini + 1
    if not s.endswith('\n'):
        raise SystemExit('partir-c6: c6-banco.sql tiene que terminar con un salto de línea')
    textos = [normal(s[a:b]) for a, b in sts]
    # Nada fuera de las funciones deja algo de la sesión para después.
    for i, t in enumerate(textos[1:], 1):
        if creada(t) is None:
            q = deja_sesion(t)
            if q:
                raise SystemExit(f'partir-c6: la sentencia de la línea {linea(s, sts[i][0])} de c6-banco.sql deja {q} para las '
                                 'siguientes: con el archivo partido la parte siguiente es otra transacción y no lo vería. '
                                 'Hay que mirarlo a mano (y, si de verdad hace falta, enseñarle aquí dónde no cortar)')
    # La función de la marca, en la parte 1; su comentario de siempre (y los
    # sellos, después), en la última.
    i_marca = next((i for i, t in enumerate(textos) if creada(t) == 'fn_banco_version'), None)
    if i_marca is None:
        raise SystemExit('partir-c6: no encuentro el «create function public.fn_banco_version()» como sentencia')
    m = re.search(r"(?m)^comment on function public\.fn_banco_version\(\)\s+is\s+('(?:[^']|'')*')\s*;", s)
    if not m or not any(a == m.start() for a, _ in sts):
        raise SystemExit('partir-c6: no encuentro el «comment on function public.fn_banco_version() is …» de la sección 13 '
                         'como sentencia: la guarda de las partes lo necesita')
    comentario, i_comentario = m.group(1), next(i for i, (a, _) in enumerate(sts) if a == m.start())
    if i_comentario <= i_marca:
        raise SystemExit('partir-c6: el comentario de fn_banco_version va antes que la función')
    # Donde no se corta: entre una función y un revoke suyo de más abajo.
    prohibido = [False] * (len(sts) + 1)   # prohibido[i]: no se corta justo antes de la sentencia i
    ultima = {}
    for i, t in enumerate(textos):
        f = creada(t)
        if f:
            ultima[f] = i
        rv = revocadas(t)
        de_antes = list(ultima.values()) if rv == '*' else [ultima[x] for x in rv if x in ultima]
        for c in de_antes:
            for j in range(c + 1, i + 1):
                prohibido[j] = True
    # Las fronteras donde se puede cortar.
    cortes = []    # (posición en s, línea, cómo)
    for i in range(i_marca + 1, i_comentario + 1):
        fa, a = sts[i - 1][1], sts[i][0]
        j = s.find('\n', fa)
        if j < 0 or j >= a or not re.fullmatch(r'[ \t]*(--[^\n]*)?', s[fa:j]):
            continue
        p = j + 1
        sec = re.search(r'(?m)^-- =+\n-- (\d+) · ', s[p:a])
        unidad = re.match(r'(create (or replace )?|drop )(function|procedure) ', textos[i])
        if textos[i - 1].startswith('drop ') or prohibido[i] or not (sec or unidad):
            continue
        cortes.append((p, linea(s, a), f'al empezar la sección {sec.group(1)}' if sec else
                       f'antes del «{" ".join(s[a:sts[i][1]].split()[:4])[:60]}…» de la línea {linea(s, a)}'))
    if len(cortes) < n - 1:
        raise SystemExit(f'partir-c6: no hay {n - 1} sitios donde cortar')
    # Bytes: los de cada trozo, sin codificar el archivo una vez por corte.
    pos = [ini] + [p for p, _, _ in cortes] + [len(s)]
    off, acc = [0], 0
    for x, y in zip(pos, pos[1:]):
        acc += len(s[x:y].encode('utf-8'))
        off.append(acc)
    gen = [sum(len(t.encode('utf-8')) for t in generados(k, n, marca, comentario)) for k in range(1, n + 1)]
    # La manera de cortar que deja la parte más grande lo más chica posible
    # (con PARTES partes: una por una, de izquierda a derecha).
    m_ = len(pos) - 1     # el final del archivo es pos[m_]
    INF = float('inf')
    mejor = [[INF] * (m_ + 1) for _ in range(n + 1)]
    desde = [[None] * (m_ + 1) for _ in range(n + 1)]
    for j in range(1, m_ + 1):
        mejor[1][j] = gen[0] + off[j]
    for k in range(2, n + 1):
        for j in range(k, m_ + 1):
            for i in range(k - 1, j):
                v = max(mejor[k - 1][i], gen[k - 1] + off[j] - off[i])
                if v < mejor[k][j]:
                    mejor[k][j], desde[k][j] = v, i
    if mejor[n][m_] >= TOPE:
        raise SystemExit('partir-c6: no cabe en %d partes de menos de %d bytes (lo que se pega mide %d; la parte más grande '
                         'quedaría en %d): sube PARTES y cuéntalo en el README de pruebas/conta (paso 5)'
                         % (n, TOPE, off[m_], mejor[n][m_]))
    idx, j = [], m_
    for k in range(n, 1, -1):
        j = desde[k][j]
        idx.append(j)
    idx.reverse()                      # los cortes elegidos: pos[idx[0]], …
    bordes = [ini] + [pos[i] for i in idx] + [len(s)]
    textos_partes, info = [], []
    for k in range(1, n + 1):
        antes, despues = generados(k, n, marca, comentario)
        t = antes + s[bordes[k - 1]:bordes[k]] + despues
        textos_partes.append(t)
        info.append((len(t.encode('utf-8')), linea(s, bordes[k - 1]), linea(s, bordes[k] - 1)))
    donde = [next(c for p, _, c in cortes if p == b) for b in bordes[1:-1]]
    return {'s': s, 'ini': ini, 'marca': marca, 'textos': textos_partes, 'info': info, 'donde': donde}


def trozos(textos):
    """Lo de c6-banco.sql que lleva cada parte: entre su «-- >>>>> …» y su
    «-- <<<<< …» (la última, hasta el final)."""
    n, out = len(textos), []
    for k, t in enumerate(textos, 1):
        d, h = DESDE.format(k=k, n=n), HASTA.format(k=k, n=n)
        i = t.find(d)
        if i < 0 or t.count(d) != 1:
            return None
        i += len(d)
        if k < n:
            j = t.find(h, i)
            if j < 0:
                return None
            out.append(t[i:j])
        else:
            out.append(t[i:])
    return out


def sobrantes(destino, n):
    """Las partes de más que haya en la carpeta (de cuando eran más)."""
    out = []
    for f in sorted(os.listdir(destino)):
        m = re.fullmatch(r'c6-banco-parte(\d+)\.sql', f)
        if m and not 1 <= int(m.group(1)) <= n:
            out.append(f)
    return out


def main():
    args = sys.argv[1:]
    comprobar = '--comprobar' in args
    fuente, destino = FUENTE, DOCS
    if '--fuente' in args:
        fuente = os.path.abspath(args[args.index('--fuente') + 1])
    if '--destino' in args:
        destino = os.path.abspath(args[args.index('--destino') + 1])
    r = partes(fuente)
    n, marca = len(r['textos']), r['marca']
    # Los trozos, uno detrás de otro, son c6-banco.sql menos su cabecera.
    tz = trozos(r['textos'])
    if tz is None or ''.join(tz) != r['s'][r['ini']:]:
        raise SystemExit('partir-c6: los trozos de las partes no son c6-banco.sql (esto no debería pasar: avisa)')
    tam = ', '.join(f'parte {k} {b} bytes (líneas {l1} a {l2})' for k, (b, l1, l2) in enumerate(r['info'], 1))
    cortes = '; '.join(r['donde'])
    if comprobar:
        malas = []
        for k, t in enumerate(r['textos'], 1):
            ruta = os.path.join(destino, nombre_parte(k))
            hoy = open(ruta, encoding='utf-8').read() if os.path.exists(ruta) else None
            if hoy != t:
                malas.append(nombre_parte(k) + (' (no está)' if hoy is None else ''))
        malas += [f + ' (sobra)' for f in sobrantes(destino, n)]
        if not malas:
            print(f'partir-c6: las {n} partes son las de c6-banco.sql de hoy (marca {marca}; cortes: {cortes}; {tam}; '
                  f'tope {TOPE})')
            return 0
        print(f'partir-c6: las partes NO son las de c6-banco.sql de hoy ({", ".join(malas)}): vuelve a correr '
              'python3 pruebas/conta/partir-c6.py')
        return 1
    os.makedirs(destino, exist_ok=True)
    for k, t in enumerate(r['textos'], 1):
        with open(os.path.join(destino, nombre_parte(k)), 'w', encoding='utf-8', newline='\n') as f:
            f.write(t)
    for f in sobrantes(destino, n):
        os.remove(os.path.join(destino, f))
        print(f'partir-c6: borrada {f}, que sobraba')
    print(f'partir-c6: marca {marca}; {n} partes; cortes: {cortes}; {tam} (tope {TOPE})')
    return 0


if __name__ == '__main__':
    sys.exit(main())
