#!/usr/bin/env python3
# =====================================================================
# partir-pruebas.py — una suite de pruebas (docs/conta/cN-pruebas.sql) en
# PARTES que se pegan cada una SOLA en el SQL Editor de Supabase, cuando la
# suite entera no entra («Query is too large to be run via the SQL Editor»,
# le pasó a c6-pruebas.sql, 1,08 MB, el 17-dic-2026; lo más grande que ha
# entrado entero son 534 KB).
#
#   python3 tools/partir-pruebas.py docs/conta/c6-pruebas.sql
#   … --tope 480000            bytes como mucho por parte (por defecto)
#   … --destino <carpeta>      dónde escribirlas (por defecto, la actual)
#   … --nombre P1-pruebas-banco
#                              las partes se llaman <nombre>-parte-K-de-N.sql
#                              (por defecto, el nombre de la suite: c6-pruebas)
#   … --partes N               exactamente N partes (si caben)
#   … --sin-limpiar            no quita las líneas de solo comentario
#   … --ver                    no escribe nada: dice cómo partiría
#
# LA SUITE NO SE TOCA. Las partes se GENERAN de ella y no se editan a mano.
#
# Cómo es una suite (c6, c17, c10 y las demás largas): una cabecera de
# comentarios; LA PREPARACIÓN (los «set», la tabla temporal _pruebas, lo que
# la suite da por hecho —MX000 si falta—, los ayudantes en pg_temp, la foto
# del principio); LAS PRUEBAS, cada una un «do $$ … $$» que lo deshace todo
# (lanza MXT00 dentro de una subtransacción) y apunta su fila en _pruebas;
# la ÚLTIMA prueba, la que compara la foto del final con la del principio
# («no deja rastro» / «nada queda»); y EL FINAL: lo que se puso para la
# sesión, como estaba, el resultado copiado a pruebas.cN_resultado (que se
# vacía con «truncate»), «commit» y «select * from _pruebas order by n».
#
# Qué lleva cada parte, en este orden:
#   · una cabecera corta en español (qué parte es, qué pruebas lleva, que va
#     sola y en cualquier orden, y dónde se leen los resultados);
#   · la PREPARACIÓN tal cual: todas las sentencias hasta la primera prueba;
#   · los ayudantes que la suite define MÁS ABAJO, entre pruebas (los
#     «create function pg_temp.…» y sus «revoke»), si están antes de la
#     primera prueba de la parte: así cada prueba corre con los mismos
#     ayudantes ya definidos que en la suite entera, ni uno más ni uno menos;
#   · su tramo de pruebas, seguidas, tal cual (con los ayudantes que haya en
#     medio), sin cambiar su número;
#   · la última prueba de la suite (la de la foto), en todas las partes;
#   · EL FINAL tal cual, salvo una sentencia: el «truncate
#     pruebas.cN_resultado» pasa a ser un «delete» de las filas de LAS
#     PRUEBAS DE ESTA PARTE (sus números, y por si acaso los que haya en
#     _pruebas). Así las partes se pegan en cualquier orden, la tabla junta
#     las filas de todas, y volver a pegar una cambia solo las suyas. La de
#     la foto va en todas: en la tabla queda la de la última parte pegada.
#
# Cómo corta:
#   · solo entre sentencias de nivel superior (fuera de un cuerpo $$…$$ o
#     $x$…$x$, de una cadena '…', E'…' o "…" y de un comentario), y solo
#     entre dos pruebas: ninguna sentencia se parte;
#   · con las menos partes posibles de --tope bytes como mucho (UTF-8, la
#     cabecera incluida), y de esas maneras, la que deja la parte más grande
#     lo más chica posible. Si no cabe, no escribe nada y lo dice.
#
# LAS LÍNEAS DE SOLO COMENTARIO (las que empiezan, tras los espacios, por
# «--») se quitan para ahorrar sitio, pero solo donde son comentario para
# Postgres: fuera de todo, dentro de una sentencia, y dentro del cuerpo de
# un «do» o de un «create function … as $$» (ahí plpgsql y sql leen los
# comentarios igual que el SQL de fuera). Nunca dentro de una cadena, de
# otro cuerpo con dólares (un $q$…$q$ que es un texto) ni de un comentario
# /* … */. Quitar una línea entera de comentario no cambia lo que se
# ejecuta: el salto de línea de la anterior sigue separando, y dos cadenas
# seguidas se siguen juntando igual. Lo único que cambia es el texto de los
# ayudantes de pg_temp (y los números de línea de un error de plpgsql), y
# ninguna prueba lo lee: las que miran pg_proc miran solo el esquema public.
# Lo comprobaron las corridas del banco del 17-dic (pruebas/conta/README.md):
# mismas filas con la suite entera que con sus partes.
# =====================================================================
import argparse
import os
import re

TOPE = 480_000
DOLAR = re.compile(r'\$([A-Za-z_][A-Za-z0-9_]*)?\$')
SIGUE_IDENT = re.compile(r'[A-Za-z0-9_$\x80-\U0010ffff]')


class Lexico:
    """Recorre un texto SQL como el analizador de Postgres: sentencias de
    nivel superior (con su «;»), y dónde empieza cada comentario «--» que
    Postgres lee como comentario (fuera, o dentro de un cuerpo de código)."""

    def __init__(self, s):
        self.s = s
        self.sentencias = []     # (inicio, fin) con su «;»
        self.comentarios = set()  # posiciones de «--» que son comentario
        self._arriba()

    def _cadena(self, i):
        """i está en la comilla de apertura de '…' (o E'…'); devuelve el fin."""
        s, n = self.s, len(self.s)
        e = i > 0 and s[i - 1] in 'eE' and (i < 2 or not SIGUE_IDENT.match(s[i - 2]))
        j = i + 1
        while j < n:
            c = s[j]
            if e and c == '\\':
                j += 2
                continue
            if c == "'":
                if j + 1 < n and s[j + 1] == "'":
                    j += 2
                    continue
                return j + 1
            j += 1
        raise SystemExit('partir-pruebas: una cadena sin cerrar (posición %d)' % i)

    def _ident(self, i):
        s = self.s
        j = i + 1
        while True:
            j = s.find('"', j)
            if j < 0:
                raise SystemExit('partir-pruebas: un identificador entre comillas sin cerrar (posición %d)' % i)
            if s.startswith('""', j):
                j += 2
                continue
            return j + 1

    def _bloque(self, i):
        s, n = self.s, len(self.s)
        prof, j = 1, i + 2
        while j < n and prof:
            if s.startswith('/*', j):
                prof, j = prof + 1, j + 2
            elif s.startswith('*/', j):
                prof, j = prof - 1, j + 2
            else:
                j += 1
        if prof:
            raise SystemExit('partir-pruebas: un comentario /* sin cerrar (posición %d)' % i)
        return j

    def _dolar(self, i):
        """Si en i empieza un $tag$ (y no es parte de un identificador ni un
        $1), devuelve (fin de la etiqueta de apertura, fin del cierre, largo
        de la etiqueta); si no, None."""
        s = self.s
        if i > 0 and SIGUE_IDENT.match(s[i - 1]):
            return None
        m = DOLAR.match(s, i)
        if not m:
            return None
        tag = m.group(0)
        j = s.find(tag, m.end())
        if j < 0:
            raise SystemExit('partir-pruebas: un cuerpo %s sin cerrar (posición %d)' % (tag, i))
        return m.end(), j + len(tag), len(tag)

    def _codigo(self, a, b, arriba):
        """Lee s[a:b]. arriba: nivel superior (corta sentencias y decide qué
        cuerpos con dólares son código); si no, es un cuerpo de código, y
        cualquier $x$ de dentro es un texto (no se mira por dentro)."""
        s = self.s
        i, inicio = a, None
        while i < b:
            c = s[i]
            if s.startswith('--', i):
                self.comentarios.add(i)
                j = s.find('\n', i, b)
                i = b if j < 0 else j + 1
                continue
            if s.startswith('/*', i):
                i = self._bloque(i)
                continue
            if c.isspace():
                i += 1
                continue
            if arriba and inicio is None:
                inicio = i
            if c == "'":
                i = self._cadena(i)
                continue
            if c == '"':
                i = self._ident(i)
                continue
            if c == '$':
                d = self._dolar(i)
                if d:
                    fin_tag, fin, largo = d
                    if arriba and self._es_cuerpo(inicio, i):
                        self._codigo(fin_tag, fin - largo, False)
                    i = fin
                    continue
            if arriba and c == ';':
                self.sentencias.append((inicio, i + 1))
                inicio = None
            i += 1
        if arriba and inicio is not None:
            raise SystemExit('partir-pruebas: el archivo termina con una sentencia sin su «;»')

    def _arriba(self):
        self._codigo(0, len(self.s), True)

    def _es_cuerpo(self, inicio, i):
        """¿El $…$ que empieza en i es el cuerpo de un «do» o de un «create
        function … as»? (Si no se sabe, no: no quitar nada es lo seguro.)"""
        antes = ' '.join(self.s[inicio:i].lower().split())
        if re.fullmatch(r'do( language \w+)?', antes):
            return True
        return bool(re.match(r'create (or replace )?(function|procedure)\b', antes)) and antes.endswith(' as')


def limpiar(s, lex, a, b):
    """s[a:b] sin las líneas de solo comentario (las que Postgres lee como
    comentario, según lex)."""
    out, i = [], a
    while i < b:
        j = s.find('\n', i, b)
        fin = b if j < 0 else j + 1
        k = i
        while k < fin and s[k] in ' \t\r':
            k += 1
        if not (s.startswith('--', k) and k in lex.comentarios):
            out.append(s[i:fin])
        i = fin
    return ''.join(out)


def _filas_values(t, i):
    """Desde i (justo después de «values»), el primer valor de cada fila de
    la lista «(N, …), (M, …)» si es un número escrito tal cual."""
    ns, n = [], len(t)
    while True:
        while i < n and t[i].isspace():
            i += 1
        if i >= n or t[i] != '(':
            return ns
        m = re.match(r'\(\s*(\d+)\s*,', t[i:i + 40])
        if m:
            ns.append(int(m.group(1)))
        prof = 0
        while i < n:  # hasta su «)», sin mirar dentro de las cadenas
            c = t[i]
            if c == "'":
                j = i + 1
                while j < n and not (t[j] == "'" and not t.startswith("''", j)):
                    j += 2 if t.startswith("''", j) else 1
                i = j + 1
                continue
            if c == '(':
                prof += 1
            elif c == ')':
                prof -= 1
                if prof == 0:
                    i += 1
                    break
            i += 1
        while i < n and t[i].isspace():
            i += 1
        if i >= n or t[i] != ',':
            return ns
        i += 1


def numeros(t, ayudantes):
    """Los números de prueba que apunta una sentencia en _pruebas: «insert
    into _pruebas values (N, …), (M, …)» y las llamadas a un ayudante que
    apunta (pg_temp.x_omitir(N, …))."""
    ns = []
    for m in re.finditer(r'insert\s+into\s+_pruebas\s*(?:\([^)]*\)\s*)?values\b', t, re.I):
        ns += _filas_values(t, m.end())
    for a in ayudantes:
        ns += [int(x) for x in re.findall(r'pg_temp\.' + re.escape(a) + r'\s*\(\s*(\d+)\s*,', t, re.I)]
    return sorted(set(ns))


def tramos(ns, todos=None):
    """[1,2,3,5,7,8] → «1 a 3, 5, 7 y 8». Con todos (los números que hay en
    la suite), seguidos son los que van seguidos ahí: si la 28 no existe, «1
    a 30» (y no «1 a 27 y 29 a 30»)."""
    ns = sorted(set(ns))
    pos = {x: i for i, x in enumerate(sorted(set(todos or [])))}
    if not all(x in pos for x in ns):
        pos = {}

    def seguidos(a, b):
        return pos[b] == pos[a] + 1 if pos else b == a + 1
    grupos, i = [], 0
    while i < len(ns):
        j = i
        while j + 1 < len(ns) and seguidos(ns[j], ns[j + 1]):
            j += 1
        if j - i >= 2:
            grupos.append('%d a %d' % (ns[i], ns[j]))
        else:
            grupos.extend(str(x) for x in ns[i:j + 1])
        i = j + 1
    return grupos[0] if len(grupos) == 1 else ', '.join(grupos[:-1]) + ' y ' + grupos[-1]


def leer_suite(s, quitar):
    lex = Lexico(s)
    sts = lex.sentencias
    textos = [s[a:b] for a, b in sts]
    # el texto de cada sentencia en la parte: desde el fin de la anterior
    # (con sus comentarios y espacios) hasta su «;» y el resto de su línea
    trozos, prev = [], 0
    for k, (a, b) in enumerate(sts):
        fin = s.find('\n', b)
        fin = len(s) if fin < 0 else fin + 1
        if k + 1 < len(sts):
            fin = min(fin, sts[k + 1][0])
        trozos.append(limpiar(s, lex, prev, fin) if quitar else s[prev:fin])
        prev = fin
    resto = limpiar(s, lex, prev, len(s)) if quitar else s[prev:]
    if resto.strip():
        raise SystemExit('partir-pruebas: queda texto después de la última sentencia')
    norm = [' '.join(t.split()).lower() for t in textos]
    # los ayudantes que apuntan en _pruebas (b17_omitir, c10_omitir…)
    ayudantes = []
    for t in norm:
        m = re.match(r'create (?:or replace )?function pg_temp\.(\w+)\s*\(', t)
        if m and 'insert into _pruebas' in t:
            ayudantes.append(m.group(1))
    es_prueba, ns = [], []
    for t, tn in zip(textos, norm):
        p = tn.startswith('do ') and ('insert into _pruebas' in tn or any(('pg_temp.' + a.lower() + '(') in tn.replace(' (', '(') for a in ayudantes))
        es_prueba.append(p)
        ns.append(numeros(t, ayudantes) if p else [])
    pruebas = [k for k, p in enumerate(es_prueba) if p]
    if len(pruebas) < 2:
        raise SystemExit('partir-pruebas: no encuentro las pruebas (bloques «do» que apuntan en _pruebas)')
    for k in pruebas:
        if not ns[k]:
            raise SystemExit('partir-pruebas: no sé qué número apunta la prueba de la línea %d' % (s.count('\n', 0, sts[k][0]) + 1))
    foto = pruebas[-1]
    # el final: la tabla de resultados y su «truncate»
    tabla = None
    trunc = [k for k in range(foto + 1, len(sts)) if re.fullmatch(r'truncate( table)? pruebas\.(\w+) ?;', norm[k])]
    if len(trunc) != 1:
        raise SystemExit('partir-pruebas: no encuentro, después de la última prueba, el único «truncate pruebas.…_resultado»')
    tabla = re.fullmatch(r'truncate( table)? pruebas\.(\w+) ?;', norm[trunc[0]]).group(2)
    if not any(re.match(r'insert into pruebas\.' + tabla + r'\b', norm[k]) for k in range(trunc[0] + 1, len(sts))):
        raise SystemExit('partir-pruebas: después del truncate no hay «insert into pruebas.%s»' % tabla)
    if not any(norm[k] == 'commit;' for k in range(trunc[0] + 1, len(sts))):
        raise SystemExit('partir-pruebas: el final no tiene su «commit»')
    todos = sorted({n for k in pruebas for n in ns[k]})
    ordinarios = sorted({n for k in pruebas[:-1] for n in ns[k]})
    return dict(s=s, sts=sts, trozos=trozos, norm=norm, es_prueba=es_prueba, ns=ns, pruebas=pruebas,
                primera=pruebas[0], foto=foto, trunc=trunc[0], tabla=tabla, todos=todos, ordinarios=ordinarios)


def cabecera(suite, k, n, tr, n_foto, tabla, total):
    if n == 1:
        return f"""-- =====================================================================
-- {suite} SIN SUS COMENTARIOS (cabe en el SQL Editor de una vez)
-- Lleva las {total} pruebas de {suite}, la {n_foto} al final (la que mira que
-- no quedó rastro), igual que la suite entera; solo le faltan los
-- comentarios. SE PEGA ENTERA en el SQL Editor de Supabase y se le da a Run.
-- Al terminar enseña sus filas (ok = true: bien). Las guarda también en
-- pruebas.{tabla} (borra antes las de estas pruebas). Si el editor deja de
-- esperar, la corrida sigue en el servidor y se lee después con
--   select * from pruebas.{tabla} order by n;
-- Hecha con tools/partir-pruebas.py desde docs/conta/{suite}. No se edita
-- a mano.
-- =====================================================================
"""
    return f"""-- =====================================================================
-- {suite} EN PARTES · PARTE {k} DE {n}
-- Lleva las pruebas {tr} y, al final, la {n_foto} (la que mira que no
-- quedó rastro). Las {n} partes juntas son las {total} pruebas de {suite}.
-- SE PEGA ENTERA en el SQL Editor de Supabase y se le da a Run. CADA PARTE
-- VA SOLA: no hace falta pegar antes las otras, y da igual el orden. Cada
-- una prepara lo suyo, corre sus pruebas, lo deshace todo y mira al final
-- que no dejó rastro (la {n_foto}).
-- Al terminar enseña sus filas (ok = true: bien). Las guarda también en
-- pruebas.{tabla}, LA MISMA TABLA para todas las partes (y para la suite
-- entera): cada parte borra solo las filas de sus pruebas y pone las suyas;
-- volver a pegar una cambia solo las de esa. Si el editor deja de esperar,
-- la corrida sigue en el servidor; todas las filas se leen después con
--   select * from pruebas.{tabla} order by n;
-- (la {n_foto} que queda en la tabla es la de la última parte pegada).
-- Hecha con tools/partir-pruebas.py desde docs/conta/{suite}: lo mismo,
-- sin sus comentarios y en partes. No se edita a mano.
-- =====================================================================
"""


def armar(d, cortes, suite):
    """cortes: índices (en d['pruebas']) donde empieza cada parte."""
    sts, trozos, pr = d['sts'], d['trozos'], d['pruebas']
    primera, foto, trunc = d['primera'], d['foto'], d['trunc']
    n = len(cortes)
    partes = []
    ordinarias = pr[:-1]
    ultima = ordinarias[-1]
    for k in range(n):
        ia = cortes[k]
        ib = cortes[k + 1] if k + 1 < n else len(ordinarias)
        # el tramo: desde la sentencia que sigue a la última prueba de la
        # parte anterior (o desde la primera prueba) hasta su última prueba
        desde = primera if ia == 0 else ordinarias[ia - 1] + 1
        hasta = ordinarias[ib - 1]
        ns_parte = sorted({x for j in range(desde, hasta + 1) for x in d['ns'][j]})
        n_foto = d['ns'][foto]
        nums = sorted(set(ns_parte) | set(n_foto))
        antes = [j for j in range(primera, desde) if not d['es_prueba'][j]]   # ayudantes de más arriba
        tramo = list(range(desde, hasta + 1))                                  # su tramo, tal cual
        hasta_foto = list(range(ultima + 1, foto + 1))                         # (lo que haya entre la última prueba y la foto) y la foto
        orden = list(range(primera)) + antes + tramo + hasta_foto + list(range(foto + 1, len(sts)))
        if len(set(orden)) != len(orden):
            raise SystemExit('partir-pruebas: una sentencia dos veces en una parte')
        cuerpo = []
        for j in orden[:len(orden) - (len(sts) - foto - 1)]:
            cuerpo.append(trozos[j])
        for j in range(foto + 1, len(sts)):
            if j == trunc:
                t = trozos[j]
                a = t.lower().rfind('truncate')
                cuerpo.append(t[:a] + "-- (en partes) en vez del truncate: borra solo las filas de las pruebas de esta parte\n"
                              + "delete from pruebas.%s where n = any ('{%s}'::int[]) or n in (select n from _pruebas);\n"
                              % (d['tabla'], ','.join(map(str, nums))))
            else:
                cuerpo.append(trozos[j])
        texto = ''.join(cuerpo)
        partes.append(dict(ns=ns_parte, nums=nums, cuerpo=texto, desde=desde, hasta=hasta, orden=orden))
    total = len(d['todos'])
    for k, p in enumerate(partes):
        p['tramos'] = tramos(p['ns'], d['ordinarios'])
        p['texto'] = cabecera(suite, k + 1, n, p['tramos'], tramos(d['ns'][foto]), d['tabla'], total) + p['cuerpo']
        p['bytes'] = len(p['texto'].encode('utf-8'))
    return partes


def elegir(d, tope, suite, fijas=None):
    """Las menos partes que caben (o fijas), y de esas la que deja la más
    grande lo más chica: programación dinámica sobre los cortes entre
    pruebas, con el tamaño de cada parte medido sin cabecera, y después se
    comprueba con la cabecera de verdad."""
    trozos, pr = d['trozos'], d['pruebas']
    ordinarias = pr[:-1]
    b = [len(t.encode('utf-8')) for t in trozos]
    ultima = ordinarias[-1]
    fijo = sum(b[:d['primera']]) + sum(b[ultima + 1:]) + 400  # la preparación, la foto y el final (el delete es más largo que el truncate)
    cab = len(cabecera(suite, 99, 99, tramos(range(0, 2000, 2)), '999', d['tabla'], 999).encode('utf-8'))
    ayud = [0] * (len(trozos) + 1)  # ayudantes antes de j (fuera de la preparación)
    acum = [0] * (len(trozos) + 1)
    for j in range(len(trozos)):
        acum[j + 1] = acum[j] + b[j]
        ayud[j + 1] = ayud[j] + (b[j] if j >= d['primera'] and not d['es_prueba'][j] else 0)
    T = len(ordinarias)

    def tam(ia, ib):
        desde = d['primera'] if ia == 0 else ordinarias[ia - 1] + 1
        hasta = ordinarias[ib - 1]
        return fijo + cab + (ayud[desde] - ayud[d['primera']]) + (acum[hasta + 1] - acum[desde])

    margen = 0
    while True:
        lim = tope - margen
        if fijas is not None:
            # exactamente «fijas» partes: best[(fin, k)] = (la más grande, inicio de la última)
            best = {(0, 0): (0, None)}
            for ib in range(1, T + 1):
                for kk in range(1, fijas + 1):
                    for ia in range(ib):
                        if (ia, kk - 1) not in best:
                            continue
                        t = tam(ia, ib)
                        if t > lim:
                            continue
                        v = max(best[(ia, kk - 1)][0], t)
                        if (ib, kk) not in best or v < best[(ib, kk)][0]:
                            best[(ib, kk)] = (v, ia)
            if (T, fijas) not in best:
                raise SystemExit('partir-pruebas: no cabe en %d partes de %d bytes' % (fijas, tope))
            cortes, ib, kk = [], T, fijas
            while kk:
                ia = best[(ib, kk)][1]
                cortes.append(ia)
                ib, kk = ia, kk - 1
        else:
            # las menos partes y, con esas, la más grande lo más chica:
            # mejor[fin] = (partes, la más grande) del mejor reparto de las pruebas [0, fin)
            INF = (10 ** 9, 10 ** 9)
            mejor = [INF] * (T + 1)
            desde_de = [None] * (T + 1)
            mejor[0] = (0, 0)
            for ib in range(1, T + 1):
                for ia in range(ib):
                    if mejor[ia] == INF:
                        continue
                    t = tam(ia, ib)
                    if t > lim:
                        continue
                    cand = (mejor[ia][0] + 1, max(mejor[ia][1], t))
                    if cand < mejor[ib]:
                        mejor[ib], desde_de[ib] = cand, ia
            if mejor[T] == INF:
                raise SystemExit('partir-pruebas: no cabe ni con una prueba por parte en %d bytes' % tope)
            cortes, ib = [], T
            while ib:
                ia = desde_de[ib]
                cortes.append(ia)
                ib = ia
        cortes.reverse()
        partes = armar(d, cortes, suite)
        grande = max(p['bytes'] for p in partes)
        if grande <= tope:
            return partes
        margen += grande - tope


def comprobar(d, partes):
    """Lo que tiene que ser verdad de las partes (si no, no se escribe nada)."""
    vistos = []
    for p in partes:
        lex = Lexico(p['texto'])
        n_st = len(lex.sentencias)
        esperadas = len(p['orden'])
        if n_st != esperadas:
            raise SystemExit('partir-pruebas: una parte no tiene las sentencias que debe (%d, no %d)' % (n_st, esperadas))
        vistos += p['ns']
        if 'truncate pruebas.' in p['texto'].lower():
            raise SystemExit('partir-pruebas: quedó un truncate de la tabla de resultados')
    ordinarios = sorted(x for k in d['pruebas'][:-1] for x in d['ns'][k])
    if sorted(vistos) != ordinarios:
        raise SystemExit('partir-pruebas: las partes no llevan cada prueba una sola vez')


def main():
    ap = argparse.ArgumentParser(description='Parte una suite de pruebas en partes que se pegan solas.')
    ap.add_argument('suite')
    ap.add_argument('--tope', type=int, default=TOPE)
    ap.add_argument('--destino', default='.')
    ap.add_argument('--nombre')
    ap.add_argument('--partes', type=int)
    ap.add_argument('--sin-limpiar', action='store_true')
    ap.add_argument('--ver', action='store_true')
    a = ap.parse_args()
    s = open(a.suite, encoding='utf-8').read()
    suite = os.path.basename(a.suite)
    nombre = a.nombre or os.path.splitext(suite)[0]
    d = leer_suite(s, not a.sin_limpiar)
    partes = elegir(d, a.tope, suite, a.partes)
    comprobar(d, partes)
    n = len(partes)
    print('%s: %d bytes, %d pruebas (la de la foto, la %s) · tabla pruebas.%s · %d partes de %d bytes como mucho'
          % (suite, len(s.encode('utf-8')), len(d['todos']), tramos(d['ns'][d['foto']]), d['tabla'], n, a.tope))
    for k, p in enumerate(partes, 1):
        arch = '%s-parte-%d-de-%d.sql' % (nombre, k, n)
        print('  %s  %7d bytes  pruebas %s  (+ la %s)' % (arch, p['bytes'], p['tramos'], tramos(d['ns'][d['foto']])))
        if not a.ver:
            os.makedirs(a.destino, exist_ok=True)
            with open(os.path.join(a.destino, arch), 'w', encoding='utf-8') as f:
                f.write(p['texto'])


if __name__ == '__main__':
    main()
