#!/usr/bin/env python3
# =====================================================================
# arreglo-23dic.py — hace las dos partes del arreglo de producción del
# 23-dic-2026 (la Bandeja: los gastos de Operaciones sin foto y los
# depósitos que son del dueño):
#
#   docs/conta/arreglos/2026-12-23-bandeja-gastos-y-depositos-1de2.sql
#   docs/conta/arreglos/2026-12-23-bandeja-gastos-y-depositos-2de2.sql
#
#   python3 pruebas/conta/arreglo-23dic.py              escribe las dos
#   python3 pruebas/conta/arreglo-23dic.py --comprobar  no escribe nada:
#                                                       dice si las dos que
#                                                       hay son las que
#                                                       salen de las capas
#                                                       de hoy (sale 1 si
#                                                       no)
#   … --capas <carpeta> --destino <carpeta>             (para las pruebas:
#                                                       lee las tres capas
#                                                       de otra carpeta, y
#                                                       escribe o compara
#                                                       en otra)
#   … --forma                                           escribe la consulta
#                                                       de la huella de la
#                                                       tabla nueva (abajo)
#   … --tabla-de-git                                    rehace la tabla de
#                                                       «antes» (abajo)
#   (con una opción que no conoce no escribe nada: lo dice y sale 2)
#
# LAS DOS PARTES SE GENERAN, no se editan a mano. Lo que llevan sale de:
#
#   · las CAPAS DE HOY, leídas de este mismo repositorio (docs/conta/, dos
#     carpetas por encima de este guion; nunca una ruta fija):
#     c3-puentes.sql y c6-banco.sql para la primera parte, c17-bandeja.sql
#     para la segunda. De cada función que cambia o es nueva se copia TAL
#     CUAL su «create or replace function», sus permisos y su comentario, en
#     el orden de la capa; y de la capa salen también la tabla nueva, sus
#     índices y sus guardas, y la columna nueva;
#
#   · lo de ANTES (producción: las capas del commit 7452eb8), que está en una
#     tabla pequeña guardada con este guion:
#     arreglo-23dic/antes-7452eb8.txt. De cada función de las tres capas de
#     ese commit dice la huella de su cuerpo (la misma que calcula la base:
#     md5 del cuerpo sin contar espacios ni saltos de línea), y una huella
#     corta de su cabecera, de sus permisos y de su comentario; y de cada
#     sentencia que no es de una función, una huella corta. POR QUÉ UNA TABLA
#     Y NO GIT: el arreglo se rehace en clones que solo traen las últimas
#     decenas de commits (los de las sesiones en la nube), y ahí 7452eb8 deja
#     de estar a los pocos días; con la tabla, el guion da lo mismo en
#     cualquier copia del repositorio. Donde el commit sí está, --comprobar
#     mira además que la tabla sea la que sale de él, y --tabla-de-git la
#     rehace;
#
#   · las PLANTILLAS de arreglo-23dic/ (la cabecera de cada parte, lo que
#     mira antes de tocar nada, lo que comprueba al final), con marcas
#     @@ASÍ@@ donde va lo que sale de las capas.
#
# CADA PARTE ES UNA SOLA ORDEN, y el guion se para si no le sale así
# (una_sola_orden). Todo va dentro de un bloque «do $mx_l23a$ … end
# $mx_l23a$;» (la segunda parte, $mx_l23b$) con un solo manejador de
# errores: lo que mira antes de tocar nada, cada sentencia de las capas (tal
# cual, letra por letra, ejecutada con «execute $mx_l23$ … $mx_l23$;»), las
# marcas de las capas, que se ponen LO ÚLTIMO, el sello de las huellas y la
# comprobación del final. Detrás del bloque, en su misma línea, solo va la
# consulta que enseña las filas «ok:», entre paréntesis. Por eso un texto
# pegado a medias no puede dejar nada a medias: cortado antes de que el
# bloque cierre no es SQL (la base lo rechaza entero sin ejecutar nada);
# cortado después, el bloque ya entró entero. Y por eso todo lo que falle
# dentro lo dice el manejador en español, empezando por «… NO se aplicó, no
# se tocó nada: …». Una sentencia de una capa que llevara dentro «$mx_l23»
# no se puede meter así: el guion se para y lo dice.
#
# LO QUE MIRA CADA PARTE AL FINAL lo pone también este guion: la huella del
# cuerpo de cada función y sus permisos, y la huella del texto de cada
# comentario que esa parte pone (sin contar espacios ni saltos de línea). Los
# comentarios son lo único de las capas que a un texto con un trozo de menos
# le podía faltar sin que lo demás lo viera.
#
# QUÉ DECIDE SOLO. Comparando las capas de hoy con la tabla de antes: qué
# funciones son nuevas, cuáles cambian de cuerpo (van enteras, con permisos y
# comentario) y de cuáles solo cambia el comentario (va solo el comentario).
# Y SE PARA, sin escribir nada, si algo no lo sabe llevar:
#   · una función que desaparece, o que cambia de cabecera o de permisos sin
#     cambiar de cuerpo (el arreglo distingue lo de antes de lo de hoy por la
#     huella del cuerpo);
#   · una sentencia que no es de una función y que no estaba así en 7452eb8,
#     si no es de las que las plantillas ya llevan (LLEVADAS) ni de las que
#     se sabe que no hay que llevar (SABIDAS, con su porqué): alguien tiene
#     que decidir si el arreglo la necesita;
#   · el control del banco distinto del de 7452eb8 (el arreglo no lo lleva:
#     pide que esté pegado el del 20-dic);
#   · las sentencias que dan forma a la tabla nueva distintas de las que
#     tenía cuando se calculó su huella (arreglo-23dic/forma.txt).
#
# LA HUELLA DE LA TABLA NUEVA (forma.txt). La primera parte comprueba al
# final que la tabla puente_en_banco y el índice del libro quedaron como los
# deja su capa: columnas, restricciones, índices, guardas, la política, la
# RLS, los permisos y el comentario, todo en un md5 (la consulta es
# arreglo-23dic/forma.sql). Ese md5 solo lo sabe una base: se calcula en una
# copia del banco de pruebas con la c3-puentes.sql de hoy pegada,
#     python3 pruebas/conta/arreglo-23dic.py --forma | psql -X -At … -d <bd>
# y se apunta en forma.txt junto a la huella de las sentencias de las que
# sale. Si esas sentencias cambian, el guion se para y pide calcularlo otra
# vez.
#
# DESPUÉS DE CAMBIAR UNA CAPA: correr este guion (rehace las dos partes),
# mirar el resumen que escribe (cuántas funciones, cuáles nuevas) y volver a
# probar las dos partes en el banco de pruebas (pruebas/conta/README.md, «La
# tanda del 23-dic»): que dejan el catálogo igual que pegar las capas
# enteras es algo que solo dice una base.
# =====================================================================
import hashlib
import os
import re
import subprocess
import sys

AQUI = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(AQUI, '..', '..'))
DOCS = os.path.join(REPO, 'docs', 'conta')
PLANTILLAS = os.path.join(AQUI, 'arreglo-23dic')
COMMIT_ANTES = '7452eb8'
TABLA_ANTES = 'antes-%s.txt' % COMMIT_ANTES
CAPAS = [('c3', 'c3-puentes.sql'), ('c6', 'c6-banco.sql'), ('c17', 'c17-bandeja.sql')]
PARTES = ['2026-12-23-bandeja-gastos-y-depositos-1de2.sql', '2026-12-23-bandeja-gastos-y-depositos-2de2.sql']
MARCA_HOY = '2026122301'
MARCAS = {'c3': 'fn_puente_version()', 'c6': 'fn_banco_version()', 'c17': 'fn_bandeja_version()'}
CONTROL = 'fn_banco_control(text,text[])'
# Cada parte es UNA sola orden: un bloque «do $mx_l23a$ … $mx_l23a$» (la segunda, $mx_l23b$) que ejecuta una a una las sentencias
# de las capas, cada una entre $mx_l23$ … $mx_l23$, y en la misma línea en que cierra el bloque, la consulta que enseña las filas.
BLOQUE = {PARTES[0]: '$mx_l23a$', PARTES[1]: '$mx_l23b$'}
PIEZA = '$mx_l23$'

# Lo que las plantillas llevan de las capas además de las funciones: la marca de la plantilla, la capa y cómo empieza la sentencia.
LLEVADAS = [
    ('@@IDX@@', 'c3', 'create index if not exists asientos_recibos_sin_foto_idx '),
    ('@@TABLA@@', 'c3', 'create table if not exists public.puente_en_banco '),
    ('@@IDX1@@', 'c3', 'create unique index if not exists puente_en_banco_asiento_vivo '),
    ('@@IDX2@@', 'c3', 'create unique index if not exists puente_en_banco_no_vivo '),
    ('@@IDX3@@', 'c3', 'create index if not exists puente_en_banco_recibo_idx '),
    ('@@COMTABLA@@', 'c3', 'comment on table public.puente_en_banco is '),
    ('@@TRG1@@', 'c3', 'create or replace trigger trg_puente_en_banco_guarda '),
    ('@@TRG2@@', 'c3', 'create or replace trigger trg_puente_en_banco_sin_truncate '),
    ('@@COLUMNA@@', 'c17', 'alter table public.bandeja_config add column if not exists solo_sin_foto '),
]
# Lo que cambió en las capas desde 7452eb8, no es de una función y el arreglo NO lleva tal cual: la capa, la huella corta de la
# sentencia de hoy y por qué no va. Si una de estas cambia, su huella deja de estar aquí y el guion se para: hay que mirarla.
SABIDAS = [
    ('c3', 'c8ade8f3', 'el bloque «quién lee» de c3 (RLS, permisos y política de cada tabla de los puentes): hoy nombra además la tabla nueva, '
                       'y la plantilla de la primera parte hace lo mismo solo para ella (encender la RLS, quitar permisos, dar lectura y su política)'),
    ('c17', 'bce63849', 'el «drop function if exists fn_bandeja_sin_foto_rec(uuid)» de c17: es de una versión intermedia que nunca fue a '
                        'producción; el arreglo no borra nada, se niega si esa función está'),
]
# Las tablas cuyo tipo de fila es argumento de alguna función (así las escribe la base en la firma).
TABLAS_COMO_TIPO = {'recibos', 'puente_en_banco', 'movimientos_banco', 'prepagados'}
TIPOS = {
    'int': 'integer', 'int4': 'integer', 'integer': 'integer', 'int8': 'bigint', 'bigint': 'bigint', 'smallint': 'smallint',
    'bool': 'boolean', 'boolean': 'boolean', 'text': 'text', 'uuid': 'uuid', 'jsonb': 'jsonb', 'json': 'json',
    'numeric': 'numeric', 'date': 'date', 'timestamptz': 'timestamp with time zone',
    'timestamp with time zone': 'timestamp with time zone', 'regprocedure': 'regprocedure', 'regclass': 'regclass',
}
RE_ETIQUETA = re.compile(r'\$(?:[A-Za-z_][A-Za-z_0-9]*)?\$')
RE_ALGO = re.compile(r'--|/\*|\'|"|\$')
BLANCOS = re.compile(r'[ \t\n\r\f\v]+')


class Mal(Exception):
    pass


def md5(s):
    return hashlib.md5(s.encode('utf-8')).hexdigest()


# ---------------------------------------------------------------------
# Leer SQL: trozos (código, cadena, comentario), sentencias, funciones
# ---------------------------------------------------------------------
def trozos(s):
    """Parte un texto SQL en [(clase, texto)]: 'c' código, 's' cadena ('…', "…" o $x$…$x$), 'k' comentario."""
    out, i, n, ini = [], 0, len(s), 0

    def corta(j, clase, fin):
        nonlocal ini
        if j > ini:
            out.append(('c', s[ini:j]))
        out.append((clase, s[j:fin]))
        ini = fin

    while True:
        m = RE_ALGO.search(s, i)
        if not m:
            break
        i = m.start()
        c = s[i]
        if c == '-':
            j = s.find('\n', i)
            j = n if j < 0 else j
            corta(i, 'k', j)
            i = j
        elif c == '/':
            j = s.find('*/', i + 2)
            j = n if j < 0 else j + 2
            corta(i, 'k', j)
            i = j
        elif c == "'":
            esc = i > 0 and s[i - 1] in 'eE' and (i < 2 or not (s[i - 2].isalnum() or s[i - 2] == '_'))
            j = i + 1
            while j < n:
                if esc and s[j] == '\\':
                    j += 2
                    continue
                if s[j] == "'":
                    if j + 1 < n and s[j + 1] == "'":
                        j += 2
                        continue
                    break
                j += 1
            if j >= n:
                raise Mal('una cadena sin cerrar')
            corta(i, 's', j + 1)
            i = j + 1
        elif c == '"':
            j = s.find('"', i + 1)
            if j < 0:
                raise Mal('un nombre entre comillas sin cerrar')
            corta(i, 's', j + 1)
            i = j + 1
        else:
            t = RE_ETIQUETA.match(s, i)
            if t and not (i > 0 and (s[i - 1].isalnum() or s[i - 1] == '_')):
                tag = t.group(0)
                j = s.find(tag, i + len(tag))
                if j < 0:
                    raise Mal('una etiqueta %s sin cerrar' % tag)
                corta(i, 's', j + len(tag))
                i = j + len(tag)
            else:
                i += 1
    if n > ini:
        out.append(('c', s[ini:n]))
    return out


def sentencias(texto):
    """Las sentencias de primer nivel de un archivo, cada una desde su primera letra hasta su «;» (sin los comentarios de delante)."""
    out, act = [], []
    for clase, t in trozos(texto):
        if clase != 'c':
            if clase == 's' or act:
                act.append(t)
            continue
        while True:
            if not act:
                t = t.lstrip()
            j = t.find(';')
            if j < 0:
                if t:
                    act.append(t)
                break
            act.append(t[:j + 1])
            out.append(''.join(act))
            act = []
            t = t[j + 1:]
    resto = ''.join(act).strip()
    if resto:
        out.append(resto)
    return out


def llano(s):
    """Una sentencia sin sus comentarios y con cada tira de blancos en un espacio (las cadenas, tal cual): para comparar y reconocer."""
    out = []
    for clase, t in trozos(s):
        t = t if clase == 's' else BLANCOS.sub(' ', t) if clase == 'c' else ' '
        if clase != 's' and out and out[-1].endswith(' '):
            t = t.lstrip(' ')
        if t:
            out.append(t)
    return ''.join(out).strip(' ')


def corta8(s):
    return md5(llano(s))[:8]


def cierre(s, i):
    """Dónde cierra el paréntesis que abre en s[i] (fuera de cadenas y comentarios)."""
    prof, pos = 0, 0
    for clase, t in trozos(s[i:]):
        if clase == 'c':
            for k, c in enumerate(t):
                if c == '(':
                    prof += 1
                elif c == ')':
                    prof -= 1
                    if prof == 0:
                        return i + pos + k
        pos += len(t)
    raise Mal('un paréntesis sin cerrar')


def tipo_de(t):
    t = re.sub(r'\s+', ' ', t.strip().lower())
    cola = ''
    while t.endswith('[]'):
        cola += '[]'
        t = t[:-2].strip()
    t = re.sub(r'^public\.', '', t)
    if t in TIPOS:
        return TIPOS[t] + cola
    if t in TABLAS_COMO_TIPO:
        return t + cola
    raise Mal('un tipo de argumento que este guion no conoce: «%s» (se añade a TIPOS, o a TABLAS_COMO_TIPO si es una tabla)' % t)


def firma_de(nombre, args):
    """La firma como la escribe la base (regprocedure): nombre(tipo,tipo…), sin nombres de argumento ni valores por defecto."""
    partes, prof, act = [], 0, []
    for clase, t in trozos(args):
        if clase == 'k':
            continue
        if clase == 's':
            act.append(t)
            continue
        for c in t:
            if c in '([':
                prof += 1
            elif c in ')]':
                prof -= 1
            if c == ',' and prof == 0:
                partes.append(''.join(act))
                act = []
            else:
                act.append(c)
    if ''.join(act).strip():
        partes.append(''.join(act))
    tipos = []
    for a in partes:
        a = re.split(r'\s+default\s+|\s*:?=\s*', re.sub(r'\s+', ' ', a).strip(), maxsplit=1, flags=re.I)[0].strip()
        p = a.split(' ')
        if p[0].lower() in ('in', 'inout', 'variadic'):
            p = p[1:]
        elif p[0].lower() == 'out':
            continue
        try:                      # ¿solo el tipo (de una o varias palabras)…
            tipos.append(tipo_de(' '.join(p)))
        except Mal:               # …o el nombre del argumento y su tipo?
            if len(p) < 2:
                raise
            tipos.append(tipo_de(' '.join(p[1:])))
    return '%s(%s)' % (nombre, ','.join(tipos))


RE_FN = re.compile(r'create\s+(?:or\s+replace\s+)?function\s+(?:public\.)?([a-z0-9_]+)\s*\(', re.I)
RE_ACL = re.compile(r'(revoke|grant)\s+([a-z ]+?)\s+on\s+function\s+(?:public\.)?([a-z0-9_]+)\s*\(', re.I)
RE_COM = re.compile(r'comment\s+on\s+function\s+(?:public\.)?([a-z0-9_]+)\s*\(', re.I)


def clasificar(s):
    """('FN' | 'ACL' | 'COM' | 'OTRA', firma, datos) de una sentencia."""
    m = RE_FN.match(s)
    if m:
        a = m.end() - 1
        b = cierre(s, a)
        firma = firma_de(m.group(1).lower(), s[a + 1:b])
        cuerpos = [(pos, t) for pos, (clase, t) in enumerate(trozos(s[b + 1:])) if clase == 's' and t.startswith('$')]
        if len(cuerpos) != 1:
            raise Mal('%s: no encuentro su cuerpo (uno solo, entre $…$)' % firma)
        tz = trozos(s[b + 1:])
        tag = RE_ETIQUETA.match(cuerpos[0][1]).group(0)
        cuerpo = cuerpos[0][1][len(tag):-len(tag)]
        if re.search(r'[^\S \t\n\r\f\v]', cuerpo):
            raise Mal('%s: su cuerpo lleva un blanco que no es espacio, tabulador ni salto de línea; la base y este guion podrían '
                      'no contar igual su huella' % firma)
        cab = llano(s[:b + 1] + ''.join(t for pos, (clase, t) in enumerate(tz) if pos != cuerpos[0][0])).lower()
        return 'FN', firma, {
            'src': md5(BLANCOS.sub(' ', cuerpo.strip(' '))),      # como la base: md5(regexp_replace(btrim(prosrc), '\s+', ' ', 'g'))
            'cab': md5(cab)[:8], 'secdef': bool(re.search(r'\bsecurity\s+definer\b', cab))}
    m = RE_ACL.match(s)
    if m:
        a = m.end() - 1
        b = cierre(s, a)
        firma = firma_de(m.group(3).lower(), s[a + 1:b])
        r = re.fullmatch(r'(from|to)\s+([a-z_, ]+);', llano(s[b + 1:]), re.I)
        if not r or BLANCOS.sub(' ', m.group(2).lower()) not in ('execute', 'all', 'all privileges') or (m.group(1).lower() == 'revoke') != (r.group(1).lower() == 'from'):
            raise Mal('un permiso que este guion no entiende: %s' % llano(s)[:200])
        return 'ACL', firma, {'da': m.group(1).lower() == 'grant', 'roles': [x.strip().lower() for x in r.group(2).split(',')]}
    m = RE_COM.match(s)
    if m:
        a = m.end() - 1
        b = cierre(s, a)
        firma = firma_de(m.group(1).lower(), s[a + 1:b])
        return 'COM', firma, {'com': md5(llano(s[b + 1:]))[:8], 'txt': huella_comentario(firma, s[b + 1:])}
    return 'OTRA', None, None


def huella_comentario(firma, cola):
    """La huella del texto de un comentario («… is '…';»), contada como la cuenta la comprobación del final en la base."""
    m = re.fullmatch(r"\s*is\s+'((?:[^']|'')*)'\s*;", cola)
    if not m:
        raise Mal('%s: su comentario no es una sola cadena entre comillas simples, y este guion no sabe leerlo' % firma)
    texto = m.group(1).replace("''", "'")
    if re.search(r'[^\S \t\n\r\f\v]', texto):
        raise Mal('%s: su comentario lleva un blanco que no es espacio, tabulador ni salto de línea; la base y este guion podrían '
                  'no contar igual su huella' % firma)
    return md5(BLANCOS.sub(' ', texto.strip(' ')))


def leer_capa(texto):
    """De una capa: sus sentencias en orden [(clase, firma, texto)], sus funciones {firma: datos} y las huellas cortas de lo demás."""
    orden, fns, otras, permisos, coms, textos = [], {}, [], {}, {}, {}
    for s in sentencias(texto):
        clase, firma, d = clasificar(s)
        orden.append((clase, firma, s))
        if clase == 'FN':
            if firma in fns:
                raise Mal('%s está definida dos veces en la capa' % firma)
            fns[firma] = d
        elif clase == 'ACL':
            for r in d['roles']:
                if r not in ('public', 'anon', 'authenticated', 'service_role'):
                    raise Mal('%s: permiso para un rol que este guion no conoce: %s' % (firma, r))
                permisos.setdefault(firma, {})[r] = d['da']
        elif clase == 'COM':
            coms[firma], textos[firma] = d['com'], d['txt']
        else:
            otras.append(corta8(s))
    for firma, f in fns.items():
        p = permisos.get(firma, {})
        if set(p) != {'public', 'anon', 'authenticated', 'service_role'}:
            raise Mal('%s: su capa no dice el permiso de cada uno (public, anon, authenticated y service_role); así no se sabe '
                      'cómo queda' % firma)
        # las cuatro letras de la base: con permisos de dueño de la base, y si la ejecutan anon, authenticated y service_role
        f['acl'] = '%d%d%d%d' % (f.pop('secdef'), p['anon'] or p['public'], p['authenticated'] or p['public'],
                                 p['service_role'] or p['public'])
        f['com'] = coms.get(firma, '-')
        f['txt'] = textos.get(firma)
    return orden, fns, otras


# ---------------------------------------------------------------------
# La tabla de antes (las capas de 7452eb8)
# ---------------------------------------------------------------------
CABECERA_TABLA = '''\
# antes-%(c)s.txt — lo que arreglo-23dic.py necesita saber de las capas c3-puentes.sql, c6-banco.sql y c17-bandeja.sql del
# commit %(c)s (lo que hay en producción antes del arreglo del 23-dic-2026). Sale de ese commit con
#     python3 pruebas/conta/arreglo-23dic.py --tabla-de-git
# y no se edita a mano. Nada de aquí es un dato de nadie: son huellas (md5) del texto de las capas.
#   F|capa|firma de la función|huella de su cuerpo (la que calcula la base)|su cabecera|sus permisos|su comentario
#     (permisos: cuatro letras — con permisos de dueño de la base, y si la ejecutan anon, authenticated y service_role)
#   S|capa|huellas cortas de las sentencias que no son de una función (ocho por línea)
'''


def tabla_de(textos):
    """El texto de la tabla de antes a partir de {capa: texto de la capa}."""
    out = [CABECERA_TABLA % {'c': COMMIT_ANTES}]
    for capa, _ in CAPAS:
        _, fns, otras = leer_capa(textos[capa])
        for firma, f in fns.items():
            out.append('F|%s|%s|%s|%s|%s|%s\n' % (capa, firma, f['src'], f['cab'], f['acl'], f['com']))
        otras = sorted(set(otras))
        for i in range(0, len(otras), 8):
            out.append('S|%s|%s\n' % (capa, ' '.join(otras[i:i + 8])))
    return ''.join(out)


def leer_tabla(texto):
    fns = {c: {} for c, _ in CAPAS}
    otras = {c: set() for c, _ in CAPAS}
    for l in texto.split('\n'):
        if not l or l.startswith('#'):
            continue
        p = l.split('|')
        if p[0] == 'F' and len(p) == 7 and p[1] in fns:
            fns[p[1]][p[2]] = {'src': p[3], 'cab': p[4], 'acl': p[5], 'com': p[6]}
        elif p[0] == 'S' and len(p) == 3 and p[1] in otras:
            otras[p[1]].update(p[2].split(' '))
        else:
            raise Mal('%s: una línea que no se entiende: %s' % (TABLA_ANTES, l[:80]))
    return fns, otras


def capas_de_git():
    """{capa: texto} del commit de antes, o None si este clon no lo tiene."""
    textos = {}
    for capa, f in CAPAS:
        r = subprocess.run(['git', '-C', REPO, 'show', '%s:docs/conta/%s' % (COMMIT_ANTES, f)], capture_output=True)
        if r.returncode != 0:
            return None
        textos[capa] = r.stdout.decode('utf-8')
    return textos


# ---------------------------------------------------------------------
# Armar las dos partes
# ---------------------------------------------------------------------
def leer(n):
    with open(os.path.join(PLANTILLAS, n), encoding='utf-8') as f:
        return f.read()


def sangrar(s, n=4):
    return ('\n' + ' ' * n).join(s.split('\n'))


def construir(dir_capas):
    """Devuelve ({nombre de la parte: su texto}, resumen)."""
    antes_fns, antes_otras = leer_tabla(leer(TABLA_ANTES))
    orden, hoy = {}, {}
    nuevas, cambian, solo_com = [], [], []
    for capa, f in CAPAS:
        with open(os.path.join(dir_capas, f), encoding='utf-8') as fh:
            orden[capa], hoy[capa], otras = leer_capa(fh.read())
        a, h = antes_fns[capa], hoy[capa]
        fuera = [k for k in a if k not in h]
        if fuera:
            raise Mal('%s: hay funciones de %s que hoy no están (%s); el arreglo no borra nada: hay que decidir qué hace con ellas'
                      % (f, COMMIT_ANTES, ', '.join(fuera)))
        for k in h:
            if k not in a:
                nuevas.append((capa, k))
            elif h[k]['src'] != a[k]['src']:
                cambian.append((capa, k))
            elif (h[k]['cab'], h[k]['acl']) != (a[k]['cab'], a[k]['acl']):
                raise Mal('%s: %s cambia de cabecera o de permisos sin cambiar de cuerpo; el arreglo reconoce lo de antes y lo de '
                          'hoy por la huella del cuerpo y así no sabría llevarla' % (f, k))
            elif h[k]['com'] != a[k]['com']:
                solo_com.append((capa, k))
        # lo que no es de una función y no estaba así en 7452eb8: o lo llevan las plantillas, o se sabe por qué no va
        llevadas = {corta8(una(orden[capa], pref)) for _, c, pref in LLEVADAS if c == capa}
        sabidas = {h8 for c, h8, _ in SABIDAS if c == capa}
        for clase, _, s in orden[capa]:
            if clase == 'OTRA' and corta8(s) not in antes_otras[capa] and corta8(s) not in llevadas | sabidas:
                raise Mal('%s: esta sentencia no estaba así en %s, no es de una función y el arreglo no la lleva. Hay que decidir si '
                          'la necesita (y llevarla en una plantilla) o no (y apuntarla en SABIDAS con su huella %s y su porqué):\n    %s'
                          % (f, COMMIT_ANTES, corta8(s), llano(s)[:300]))
    van = set(nuevas) | set(cambian)
    # de cada capa, en su orden, las sentencias (la función, sus permisos y su comentario) de lo que cambia o es nuevo, cada una
    # como una pieza que el bloque ejecuta; la marca de la capa va aparte: es lo último que el bloque pone
    bloques, marcas, esperado, llevadas_n, comentarios = {}, {}, {}, {}, {}
    for capa, f in CAPAS:
        out, marca, filas, vistas, coms = [], [], [], set(), []
        for clase, firma, s in orden[capa]:
            if clase == 'OTRA':
                continue
            donde = marca if firma == MARCAS[capa] else out
            if clase == 'COM' and ((capa, firma) in van or (capa, firma) in solo_com):
                coms.append("    array['%s', '%s']" % (firma, hoy[capa][firma]['txt']))
            if (capa, firma) in solo_com:
                if clase == 'COM':
                    donde += ['', '  -- (de esta solo cambia el comentario)', "  v_paso := '%s';" % firma, pieza(s)]
                continue
            if (capa, firma) not in van:
                continue
            if clase != 'FN' and firma not in vistas:
                raise Mal('%s: un permiso o un comentario de %s va antes de su definición' % (f, firma))
            if clase == 'FN':
                vistas.add(firma)
                donde += ['', "  v_paso := '%s';" % firma]
                fn = hoy[capa][firma]
                filas.append("    array['%s', '%s', '%s', '%s', '%s']" % (
                    firma, antes_fns[capa][firma]['src'] if firma in antes_fns[capa] else '-', fn['src'], capa, fn['acl']))
            donde.append(pieza(s))
        if MARCAS[capa] not in vistas:
            raise Mal('%s: su marca (%s) no cambia desde %s, y las plantillas la ponen al final' % (f, MARCAS[capa], COMMIT_ANTES))
        bloques[capa] = '\n'.join(out).strip('\n') + '\n'
        marcas[capa] = '\n'.join(marca).strip('\n') + '\n'
        esperado[capa] = filas
        comentarios[capa] = coms
        llevadas_n[capa] = sum(x.startswith('  execute ') for x in out + marca)
    todo = ',\n'.join(esperado['c3'] + esperado['c6'] + esperado['c17'])
    # las marcas de hoy, y el control del banco (que el arreglo no lleva)
    for capa, fn in MARCAS.items():
        s = [x for clase, firma, x in orden[capa] if clase == 'FN' and firma == fn]
        if len(s) != 1 or not re.search(r'\b%s\b' % MARCA_HOY, s[0]):
            raise Mal('la marca de %s no es %s: las plantillas están hechas para esa marca' % (capa, MARCA_HOY))
    if CONTROL not in hoy['c6'] or CONTROL not in antes_fns['c6'] or hoy['c6'][CONTROL]['src'] != antes_fns['c6'][CONTROL]['src']:
        raise Mal('el control del banco (%s) no es el mismo en %s y hoy: el arreglo tendría que llevarlo' % (CONTROL, COMMIT_ANTES))
    foto = leer('foto.sql').rstrip('\n')
    forma = leer('forma.sql').rstrip('\n')
    forma_md5 = huella_forma(orden, forma)
    piezas = {marca: 'execute %s%s%s;' % (PIEZA, sangrar(una(orden[capa], pref)), PIEZA) for marca, capa, pref in LLEVADAS}

    def poner(t, mas):
        for marca, valor in list(piezas.items()) + list(mas.items()):
            t = t.replace(marca, valor)
        return t

    comunes = {'@@ESPERADO@@': todo, '@@FOTO@@': foto, '@@FORMA@@': forma, '@@FORMA_MD5@@': forma_md5,
               '@@CONTROL_MD5@@': hoy['c6'][CONTROL]['src']}
    p1 = [leer('a-cabecera.sql'), poner(leer('a-antes.sql'), comunes), bloques['c3'], poner(leer('a-trig.sql'), comunes), bloques['c6'],
          poner(leer('a-final.sql'), dict(comunes, **{'@@MARCAS@@': marcas['c3'] + '\n' + marcas['c6'],
                                                      '@@COMENTARIOS@@': ',\n'.join(comentarios['c3'] + comentarios['c6'])}))]
    p2 = [leer('b-cabecera.sql'), poner(leer('b-antes.sql'), comunes), bloques['c17'],
          poner(leer('b-final.sql'), dict(comunes, **{'@@MARCAS@@': marcas['c17'], '@@COMENTARIOS@@': ',\n'.join(comentarios['c17'])}))]
    textos = {}
    for nombre, partes in zip(PARTES, (p1, p2)):
        texto = '\n'.join(p.strip('\n') + '\n' for p in partes)
        if '@@' in texto:
            raise Mal('quedó una marca @@ sin sustituir en ' + nombre)
        una_sola_orden(nombre, texto, [s for capa in (('c3', 'c6') if nombre == PARTES[0] else ('c17',))
                                       for clase, firma, s in orden[capa] if clase != 'OTRA'])
        textos[nombre] = texto
    resumen = ('funciones: c3 %d, c6 %d, c17 %d (%d nuevas); solo el comentario: %s; sentencias de las capas, tal cual: %d en la primera '
               'parte y %d en la segunda; huella de la tabla nueva %s' % (
                   len(esperado['c3']), len(esperado['c6']), len(esperado['c17']), len(nuevas),
                   ', '.join(k for _, k in solo_com) or 'ninguna', llevadas_n['c3'] + llevadas_n['c6'], llevadas_n['c17'], forma_md5))
    return textos, resumen


def pieza(s):
    """Una sentencia de una capa, tal cual, como la ejecuta el bloque."""
    if '$mx_l23' in s:
        raise Mal('una sentencia de las capas trae «$mx_l23», que es con lo que este arreglo cierra sus cadenas: %s' % llano(s)[:120])
    return '  execute %s\n%s\n%s;' % (PIEZA, s, PIEZA)


def una_sola_orden(nombre, texto, de_la_capa):
    """Se para si la parte no es lo que promete: una sola orden (el bloque) y, en la línea en que el bloque cierra, la consulta de las
    filas entre paréntesis; así un texto cortado por cualquier sitio no se puede ejecutar a medias."""
    b = BLOQUE[nombre]
    ss = sentencias(texto)
    ultima = texto.rstrip('\n').split('\n')[-1]
    cuerpo = texto.split(b)[1] if texto.count(b) == 2 else ''
    if not (len(ss) == 2 and ss[0].startswith('do %s\n' % b) and ss[0].endswith('\nend %s;' % b)
            and ss[1].startswith('(select ') and ss[1].endswith(');') and '\n' not in ss[1]
            and ultima == 'end %s; %s' % (b, ss[1]) and texto.endswith(ss[1] + '\n')):
        raise Mal('%s no quedó como una sola orden y, en su última línea, la consulta de las filas' % nombre)
    # dentro del bloque: nada que lo cierre antes de tiempo, las cadenas bien cerradas, y cada pieza es una sentencia de la capa
    for otro in BLOQUE.values():
        if otro != b and otro in texto:
            raise Mal('%s trae la etiqueta de la otra parte' % nombre)
    piezas = [t[len(PIEZA):-len(PIEZA)] for clase, t in trozos(cuerpo) if clase == 's' and t.startswith(PIEZA)]
    if cuerpo.count(PIEZA) != 2 * len(piezas):
        raise Mal('%s: alguna pieza no cierra donde debe' % nombre)
    de_capa = [x[1:-1] for x in piezas if x.startswith('\n')]
    if any(x not in de_la_capa for x in de_capa):
        raise Mal('%s: una pieza no es, letra por letra, una sentencia de su capa' % nombre)


def una(orden_capa, prefijo):
    x = [s for _, _, s in orden_capa if llano(s).startswith(prefijo)]
    if len(x) != 1:
        raise Mal('%d sentencias de la capa empiezan por «%s» (tiene que ser una)' % (len(x), prefijo))
    return x[0]


def de_forma(orden, forma):
    """La huella de las sentencias de las que sale la forma de la tabla nueva (con la consulta que la mide)."""
    return md5('\n'.join([llano(una(orden[capa], pref)) for marca, capa, pref in LLEVADAS if marca != '@@COLUMNA@@']
                         + [leer('a-antes.sql').split('-- (lo del bloque «quién lee» de la capa, para esta tabla)')[1].split('@@COMTABLA@@')[0],
                            forma]))


def huella_forma(orden, forma):
    m = re.fullmatch(r'(?:#[^\n]*\n)*forma = ([0-9a-f]{32})\nde = ([0-9a-f]{32})\n', leer('forma.txt'))
    if not m:
        raise Mal('arreglo-23dic/forma.txt no se entiende')
    de = de_forma(orden, forma)
    if m.group(2) != de:
        raise Mal('las sentencias que dan forma a la tabla nueva (o la consulta que la mide) no son las de cuando se calculó su huella. '
                  'Hay que calcularla otra vez en una copia del banco de pruebas con la c3-puentes.sql de hoy pegada:\n'
                  '    python3 pruebas/conta/arreglo-23dic.py --forma | psql -X -At … -d <bd>\n'
                  'y apuntar en arreglo-23dic/forma.txt:\n    forma = <lo que salga>\n    de = %s' % de)
    return m.group(1)


def main():
    args = sys.argv[1:]
    dir_capas, destino = DOCS, os.path.join(DOCS, 'arreglos')
    # una opción que no existe (o una mal escrita: «--comprovar») no puede acabar escribiendo las dos partes
    i = 0
    while i < len(args):
        if args[i] in ('--capas', '--destino') and i + 1 < len(args):
            i += 2
        elif args[i] in ('--comprobar', '--forma', '--tabla-de-git'):
            i += 1
        else:
            print('arreglo-23dic: no conozco «%s». Sin opciones escribe las dos partes; --comprobar dice si las que hay son '
                  'las que salen de las capas (y no escribe nada); --capas <dir> y --destino <dir> cambian de dónde lee y '
                  'dónde escribe; --forma saca la consulta que mide la tabla nueva; --tabla-de-git rehace la tabla de antes.'
                  % args[i])
            return 2
    if '--capas' in args:
        dir_capas = os.path.abspath(args[args.index('--capas') + 1])
    if '--destino' in args:
        destino = os.path.abspath(args[args.index('--destino') + 1])
    try:
        if '--forma' in args:
            print('select (\n' + leer('forma.sql').rstrip('\n') + '\n);')
            return 0
        try:
            de_git = capas_de_git()
        except OSError:
            de_git = None
        if '--tabla-de-git' in args:
            if de_git is None:
                raise Mal('este clon no tiene el commit %s: la tabla no se puede rehacer aquí' % COMMIT_ANTES)
            with open(os.path.join(PLANTILLAS, TABLA_ANTES), 'w', encoding='utf-8', newline='\n') as f:
                f.write(tabla_de(de_git))
            print('arreglo-23dic: escrita arreglo-23dic/%s desde el commit %s' % (TABLA_ANTES, COMMIT_ANTES))
            return 0
        textos, resumen = construir(dir_capas)
        if de_git is None:
            tabla = 'la tabla de antes no se pudo cotejar con git (este clon no tiene el commit %s)' % COMMIT_ANTES
        elif tabla_de(de_git) == leer(TABLA_ANTES):
            tabla = 'la tabla de antes es la que sale del commit %s' % COMMIT_ANTES
        else:
            raise Mal('arreglo-23dic/%s NO es la que sale del commit %s: se rehace con --tabla-de-git' % (TABLA_ANTES, COMMIT_ANTES))
    except Mal as e:
        print('arreglo-23dic: NO se puede: %s' % e)
        return 1
    tam = '; '.join('%s: %d bytes, md5 %s' % (n, len(t.encode('utf-8')), md5(t)) for n, t in textos.items())
    if '--comprobar' in args:
        malas = []
        for n, t in textos.items():
            ruta = os.path.join(destino, n)
            hay = None
            if os.path.exists(ruta):
                with open(ruta, encoding='utf-8', newline='') as f:
                    hay = f.read()
            if hay != t:
                malas.append(n + (' (no está)' if hay is None else ''))
        if malas:
            print('arreglo-23dic: las partes que hay NO son las que salen de las capas de hoy (%s): se rehacen con '
                  'python3 pruebas/conta/arreglo-23dic.py, y se vuelven a probar' % ', '.join(malas))
            return 1
        print('arreglo-23dic: las dos partes son las que salen de las capas de hoy (%s; %s; %s)' % (resumen, tam, tabla))
        return 0
    os.makedirs(destino, exist_ok=True)
    for n, t in textos.items():
        with open(os.path.join(destino, n), 'w', encoding='utf-8', newline='\n') as f:
            f.write(t)
    print('arreglo-23dic: escritas las dos partes (%s; %s; %s)' % (resumen, tam, tabla))
    return 0


if __name__ == '__main__':
    sys.exit(main())
