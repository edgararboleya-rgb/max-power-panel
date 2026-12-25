#!/usr/bin/env python3
# =====================================================================
# arreglo-24dic.py — hace el arreglo de producción del 24-dic-2026 (el
# cargo del banco que es la suma de varios gastos: C-F47 a C-F50):
#
#   docs/conta/arreglos/2026-12-24-cargo-de-varios-gastos.sql
#
#   python3 pruebas/conta/arreglo-24dic.py              lo escribe
#   python3 pruebas/conta/arreglo-24dic.py --comprobar  no escribe nada:
#                                                       dice si el que hay
#                                                       es el que sale de
#                                                       las capas de hoy
#                                                       (sale 1 si no)
#   … --capas <carpeta> --destino <carpeta>             (para las pruebas:
#                                                       lee las tres capas
#                                                       de otra carpeta, y
#                                                       escribe o compara
#                                                       en otra)
#   … --tabla-de-git                                    rehace la tabla de
#                                                       «antes» (abajo)
#   (con una opción que no conoce no escribe nada: lo dice y sale 2)
#
# HECHO SOBRE arreglo-23dic.py, y de él usa lo que lee SQL (los trozos, las
# sentencias, la firma, los permisos y el comentario de cada función): lo
# carga tal cual, no lo copia. Lo que ahí se explica vale aquí: el archivo se
# genera y no se edita a mano; lo de ANTES (producción: las capas del commit
# 556ab95, marca 2026122301, las que dejan las dos partes del 23-dic) está en
# una tabla de huellas guardada, arreglo-24dic/antes-556ab95.txt, para que dé
# lo mismo en un clon sin historia; cada función que cambia o es nueva va con
# sus permisos y su comentario, en el orden de las capas (c3, c6, c17); la
# marca de cada capa se pone LO ÚLTIMO; y todo es UNA SOLA ORDEN, un bloque
# con un solo manejador de errores que dice en español qué pasó, empezando
# por «… NO se aplicó, no se tocó nada: …».
#
# LO QUE ES DISTINTO DEL 23-DIC
#
# 1. UN SOLO ARCHIVO, y no dos. Las funciones que cambian suman 943.000
#    bytes y el archivo no puede pasar de 640.000 (lo que el SQL Editor
#    traga sin quejarse). El diseño (cf47-diseno.md, apartado 12) decía
#    partirlo, con la Bandeja primero. Se probó y no sirve:
#      · la Bandeja sola ni siquiera entra (su control nombra una función
#        nueva de los puentes, y la base la busca al crearla);
#      · y dándole esa función, entre una parte y la otra la Bandeja
#        propone la suma, el banco la rechaza y las fotos entran: el dinero
#        queda dos veces, que es lo que se venía a arreglar.
#    Con un solo archivo no hay «entre una parte y la otra».
#
# 2. LAS FUNCIONES «POR TRAMOS» (POR_TRAMOS). Seis funciones enormes en las
#    que cambian unas pocas líneas (en el control del banco, una frase de
#    1.753 líneas) no van enteras. De ellas el archivo lleva la cabecera, las
#    líneas que cambian y, de lo demás, qué líneas son: el bloque las copia
#    de la función que ya está en la base. No es una aproximación:
#      · antes de tocar nada, el bloque mira que esa función sea la del
#        23-dic (la huella de su cuerpo) y que tenga las líneas que tiene
#        que tener;
#      · después de armarla, mira que su cuerpo sea el de la capa de hoy (la
#        misma huella con que se miran las demás). Si no, no se aplica nada.
#    El guion hace lo mismo antes de escribir: con la huella de cada línea
#    de antes (guardada en la tabla) rehace cada función y se para si no le
#    sale la de hoy, línea por línea.
#    Si una base tuviera el mismo cuerpo escrito con otros renglones, el
#    archivo se niega y lo dice; entonces se pegan las capas enteras.
#
# 3. LA CONFIGURACIÓN de cada función también se comprueba al final (si es
#    estable o inmutable, y sus «set»: «jit = off», «enable_seqscan = off»…):
#    de ella depende que las nuevas tarden 10 ms y no segundos.
#
# SE PARA, sin escribir nada, en los mismos casos que arreglo-23dic.py (una
# función que desaparece, o que cambia de cabecera o de permisos sin cambiar
# de cuerpo; una sentencia que no es de una función y nadie ha dicho si va),
# y además: si el archivo pasa de 640.000 bytes; si una función de POR_TRAMOS
# es nueva, no cambia o cambia tanto que no sale a cuenta.
#
# DESPUÉS DE CAMBIAR UNA CAPA: correr este guion, mirar el resumen que
# escribe y volver a probar el archivo en el banco de pruebas
# (pruebas/conta/README.md, «El archivo del 24-dic»): que deja el catálogo
# igual que pegar las capas enteras es algo que solo dice una base.
# =====================================================================
import difflib
import importlib.util
import os
import re
import sys

sys.dont_write_bytecode = True
AQUI = os.path.dirname(os.path.abspath(__file__))
_espec = importlib.util.spec_from_file_location('arreglo_23dic', os.path.join(AQUI, 'arreglo-23dic.py'))
sql = importlib.util.module_from_spec(_espec)
_espec.loader.exec_module(sql)
Mal, md5, llano, corta8, una = sql.Mal, sql.md5, sql.llano, sql.corta8, sql.una

DOCS = sql.DOCS
CAPAS = sql.CAPAS
MARCAS = sql.MARCAS
PLANTILLAS = os.path.join(AQUI, 'arreglo-24dic')
COMMIT_ANTES = '556ab95'
TABLA_ANTES = 'antes-%s.txt' % COMMIT_ANTES
sql.COMMIT_ANTES = COMMIT_ANTES          # (capas_de_git lee de este commit)
MARCA_ANTES = '2026122301'
MARCA_HOY = '2026122401'
ARCHIVO = '2026-12-24-cargo-de-varios-gastos.sql'
TOPE = 640000
BLOQUE = '$mx_l24_todo$'                 # el bloque entero
PIEZA = '$mx_l24$'                       # cada sentencia de las capas, dentro de él

# Las funciones que van «por tramos» (arriba, 2): las enormes en que cambian pocas líneas. Con estas seis el archivo cabe; las demás
# van enteras. Quitar una de aquí es llevarla entera.
POR_TRAMOS = [
    'fn_banco_casar_interno(text,date,uuid,boolean)',
    'fn_banco_casar_con(uuid,jsonb,text)',
    'fn_banco_control(text,text[])',
    'fn_bandeja_hacer(uuid,text,jsonb,jsonb)',
    'fn_bandeja_recomendar(uuid,jsonb)',
    'fn_bandeja_leer(jsonb)',
]
# Lo que las plantillas llevan de las capas además de las funciones: la marca de la plantilla, la capa y cómo empieza la sentencia.
LLEVADAS = [
    ('@@TRG_QUITA@@', 'c3', 'drop trigger if exists trg_puente_recibos_despues '),
    ('@@TRG_PONE@@', 'c3', 'create constraint trigger trg_puente_recibos_despues '),
]
# Lo que cambió en las capas desde 556ab95, no es de una función y el arreglo NO lleva tal cual: la capa, la huella corta de la
# sentencia de hoy y por qué no va. Si una de estas cambia, su huella deja de estar aquí y el guion se para: hay que mirarla.
SABIDAS = [
    ('c3', 'f6dc972d', 'el «drop function if exists fn_puentes_factura_partes(bigint)» de c3: por si se pega encima de una versión de antes de '
                       'cerrar la entrega, que devolvía una columna menos y nunca fue a producción; el archivo no borra nada, se niega si esa está'),
    ('c6', '4a97beec', 'el bloque con que c6 mira lo que tiene debajo antes de pegarse entera (pide los puentes de hoy): el archivo '
                       'mira las marcas él mismo, y pone los puentes antes que el banco'),
    ('c17', 'ce832916', 'el «drop function if exists fn_bandeja_suma_maneras(jsonb)» de c17: es de una versión intermedia que nunca fue '
                        'a producción; el archivo no borra nada, se niega si esa función está'),
]


# ---------------------------------------------------------------------
# La tabla de antes (las capas de 556ab95): la del 23-dic, y además la huella
# de cada línea de las funciones que van por tramos
# ---------------------------------------------------------------------
CABECERA_TABLA = '''\
# antes-%(c)s.txt — lo que arreglo-24dic.py necesita saber de las capas c3-puentes.sql, c6-banco.sql y c17-bandeja.sql del
# commit %(c)s (lo que hay en producción antes del arreglo del 24-dic-2026: lo que dejan las dos partes del 23-dic). Sale de ese
# commit con
#     python3 pruebas/conta/arreglo-24dic.py --tabla-de-git
# y no se edita a mano. Nada de aquí es un dato de nadie: son huellas (md5) del texto de las capas.
#   F|capa|firma de la función|huella de su cuerpo (la que calcula la base)|su cabecera|sus permisos|su comentario
#     (permisos: cuatro letras — con permisos de dueño de la base, y si la ejecutan anon, authenticated y service_role)
#   S|capa|huellas cortas de las sentencias que no son de una función (ocho por línea)
#   L|capa|firma|la huella corta de cada línea de su cuerpo, en orden (catorce por línea): de las que el archivo lleva por tramos
'''


def cuerpo_de(s):
    """(lo de delante hasta $$ incluido, el cuerpo, lo de detrás desde $$ incluido) de un «create or replace function»."""
    b = sql.cierre(s, s.index('('))
    pos = b + 1
    for clase, t in sql.trozos(s[b + 1:]):
        if clase == 's' and t.startswith('$'):
            tag = sql.RE_ETIQUETA.match(t).group(0)
            return s[:pos] + tag, t[len(tag):-len(tag)], tag + s[pos + len(t):]
        pos += len(t)
    raise Mal('no encuentro el cuerpo de %s' % llano(s)[:80])


def huellas_lineas(cuerpo):
    return [md5(x)[:8] for x in cuerpo.split('\n')]


def tabla_de(textos):
    """El texto de la tabla de antes a partir de {capa: texto de la capa}."""
    out = [CABECERA_TABLA % {'c': COMMIT_ANTES}]
    for capa, _ in CAPAS:
        orden, fns, otras = sql.leer_capa(textos[capa])
        for firma, f in fns.items():
            out.append('F|%s|%s|%s|%s|%s|%s\n' % (capa, firma, f['src'], f['cab'], f['acl'], f['com']))
        otras = sorted(set(otras))
        for i in range(0, len(otras), 8):
            out.append('S|%s|%s\n' % (capa, ' '.join(otras[i:i + 8])))
        for clase, firma, s in orden:
            if clase == 'FN' and firma in POR_TRAMOS:
                hs = huellas_lineas(cuerpo_de(s)[1])
                for i in range(0, len(hs), 14):
                    out.append('L|%s|%s|%s\n' % (capa, firma, ' '.join(hs[i:i + 14])))
    return ''.join(out)


def leer_tabla(texto):
    fns, otras, lineas = {c: {} for c, _ in CAPAS}, {c: set() for c, _ in CAPAS}, {}
    for l in texto.split('\n'):
        if not l or l.startswith('#'):
            continue
        p = l.split('|')
        if p[0] == 'F' and len(p) == 7 and p[1] in fns:
            fns[p[1]][p[2]] = {'src': p[3], 'cab': p[4], 'acl': p[5], 'com': p[6]}
        elif p[0] == 'S' and len(p) == 3 and p[1] in otras:
            otras[p[1]].update(p[2].split(' '))
        elif p[0] == 'L' and len(p) == 4 and p[1] in otras:
            lineas.setdefault(p[2], []).extend(p[3].split(' '))
        else:
            raise Mal('%s: una línea que no se entiende: %s' % (TABLA_ANTES, l[:80]))
    return fns, otras, lineas


# ---------------------------------------------------------------------
# Una función «por tramos»
# ---------------------------------------------------------------------
def tramos(firma, s, antes):
    """La pieza que arma la función con las líneas que ya están en la base («antes»: la huella de cada una) y las que cambian.
    Devuelve (el texto SQL, cuántas líneas se copian, cuántas tiene hoy)."""
    pre, cuerpo, post = cuerpo_de(s)
    hoy = cuerpo.split('\n')
    hh = huellas_lineas(cuerpo)
    if hoy[0] != '':
        raise Mal('%s: su cuerpo no empieza en la línea de debajo de la cabecera; no va por tramos' % firma)
    # qué líneas de hoy son las de antes: tiras de tres o más, sin contar la primera (vacía: va con la cabecera) ni la última (va con
    # el cierre). [(a, b, c)]: las líneas a..b-1 de hoy son las que en la base empiezan en la c (desde 0)
    tiras = [(b.b, b.b + b.size, b.a) for b in difflib.SequenceMatcher(None, antes, hh, autojunk=False).get_matching_blocks() if b.size >= 3]
    tiras = [(max(a, 1), min(b, len(hoy) - 1), c + max(a, 1) - a) for a, b, c in tiras]
    tiras = [t for t in tiras if t[1] - t[0] >= 3]
    trozos_, lit, pos, copiadas = [], '\n' + pre, 0, 0

    def mete(j1, j2):          # (las líneas j1..j2-1 de hoy, escritas; delante de cada una va su salto, menos de la primera de todas)
        nonlocal lit
        for j in range(j1, j2):
            lit += ('' if j == 0 else '\n') + hoy[j]
    for a, b, c in tiras:
        mete(pos, a)
        trozos_.append(('L', lit + '\n'))
        trozos_.append(('B', c + 1, c + b - a))         # (en la base se cuenta desde 1)
        lit, pos, copiadas = '', b, copiadas + b - a
    mete(pos, len(hoy))
    trozos_.append(('L', lit + post))
    if not tiras or copiadas * 2 < len(hoy):
        raise Mal('%s: cambia tanto que no sale a cuenta llevarla por tramos (de %d líneas solo se copian %d): se quita de POR_TRAMOS y '
                  'va entera' % (firma, len(hoy), copiadas))
    out = []
    for t in trozos_:
        if t[0] == 'L':
            if '$mx_l24' in t[1]:
                raise Mal('%s: trae «$mx_l24», que es con lo que este arreglo cierra sus cadenas' % firma)
            out.append(PIEZA + t[1] + PIEZA)
        else:
            out.append('array_to_string(v_l[%d:%d], chr(10))' % (t[1], t[2]))
    texto = '    execute ' + ' || '.join(out) + ';'
    rehacer(firma, texto, s, antes)
    return texto, copiadas, len(hoy)


def rehacer(firma, texto, s, antes):
    """Hace lo que hará la base con una pieza por tramos (con la huella de cada línea de antes) y se para si no sale la función de hoy."""
    esperado = s.split('\n')
    lineas, sigue = [''], False                       # (la última, a medio escribir, en claro)
    resto = texto[len('    execute '):-1]
    while resto:
        if resto.startswith(PIEZA):
            j = resto.index(PIEZA, len(PIEZA))
            p = resto[len(PIEZA):j].split('\n')
            if sigue:
                if p[0] != '':
                    raise Mal('%s: detrás de un tramo copiado no va un salto de línea' % firma)
            else:
                lineas[-1] += p[0]
            lineas += p[1:]
            sigue, resto = False, resto[j + len(PIEZA):]
        else:
            m = re.match(r'array_to_string\(v_l\[(\d+):(\d+)\], chr\(10\)\)', resto)
            if not m or lineas[-1] != '':
                raise Mal('%s: un tramo que no se entiende' % firma)
            a, b = int(m.group(1)), int(m.group(2))
            if not 1 <= a <= b <= len(antes):
                raise Mal('%s: un tramo que se sale de la función de antes' % firma)
            lineas = lineas[:-1] + [('#', h) for h in antes[a - 1:b]]
            sigue, resto = True, resto[m.end():]
        if resto.startswith(' || '):
            resto = resto[4:]
        elif resto:
            raise Mal('%s: una pieza que no se entiende' % firma)
    lineas = lineas[1:]                               # (el salto que va detrás de la etiqueta)
    if len(lineas) != len(esperado) or any((x[1] != md5(y)[:8]) if isinstance(x, tuple) else x != y for x, y in zip(lineas, esperado)):
        raise Mal('%s: armada por tramos no sale la de la capa de hoy' % firma)


# ---------------------------------------------------------------------
# Lo que la base guarda de la cabecera de una función
# ---------------------------------------------------------------------
def config_de(s):
    """Cómo guarda la base la configuración de una función: i/s/v (inmutable, estable, volátil) y sus «set», en su orden."""
    pre, _, post = cuerpo_de(s)
    b = sql.cierre(s, s.index('('))
    c = llano(pre[b + 1:].rsplit('$', 2)[0] + ' ' + post.split('$', 2)[2].rstrip(';')).lower()
    vol = re.findall(r'\b(immutable|stable|volatile)\b', c)
    if len(vol) > 1:
        raise Mal('dos veces si es estable o inmutable: %s' % c[:200])
    pares = re.findall(r"\bset ([a-z_]+) (?:=|to) ('[^']*'|[^ ,']+(?:, [^ ,']+)*)(?= |$)", c)
    if len(pares) != len(re.findall(r'\bset\b', c)):
        raise Mal('un «set» de una función que este guion no entiende: %s' % c[:200])
    return '|'.join([{'immutable': 'i', 'stable': 's', 'volatile': 'v'}[vol[0]] if vol else 'v']
                    + ['%s=%s' % (k, v.strip("'")) for k, v in pares])


# ---------------------------------------------------------------------
# Armar el archivo
# ---------------------------------------------------------------------
def leer(n):
    with open(os.path.join(PLANTILLAS, n), encoding='utf-8') as f:
        return f.read()


def pieza(s):
    """Una sentencia de una capa, tal cual, como la ejecuta el bloque."""
    if '$mx_l24' in s:
        raise Mal('una sentencia de las capas trae «$mx_l24», que es con lo que este arreglo cierra sus cadenas: %s' % llano(s)[:120])
    return '  execute %s\n%s\n%s;' % (PIEZA, s, PIEZA)


def llamadas(cuerpo):
    """Las funciones fn_… (y es_dueno) que un cuerpo llama en su código (no en un comentario ni en un texto)."""
    codigo = ' '.join(t for clase, t in sql.trozos(cuerpo) if clase == 'c')
    return set(re.findall(r'(?<![.\w])(?:public\.)?((?:fn_|es_dueno)[a-z0-9_]*)\s*\(', codigo))


def construir(dir_capas):
    """Devuelve (el texto del archivo, resumen)."""
    antes_fns, antes_otras, antes_lineas = leer_tabla(leer(TABLA_ANTES))
    orden, hoy = {}, {}
    nuevas, van = [], set()
    for capa, f in CAPAS:
        with open(os.path.join(dir_capas, f), encoding='utf-8') as fh:
            orden[capa], hoy[capa], _ = sql.leer_capa(fh.read())
        a, h = antes_fns[capa], hoy[capa]
        fuera = [k for k in a if k not in h]
        if fuera:
            raise Mal('%s: hay funciones de %s que hoy no están (%s); el arreglo no borra nada: hay que decidir qué hace con ellas'
                      % (f, COMMIT_ANTES, ', '.join(fuera)))
        for k in h:
            if k not in a:
                nuevas.append(k)
                van.add(k)
            elif h[k]['src'] != a[k]['src']:
                van.add(k)
                if h[k]['acl'][0] != a[k]['acl'][0]:
                    raise Mal('%s: %s cambia de permisos de dueño de la base (SECURITY DEFINER)' % (f, k))
            elif (h[k]['cab'], h[k]['acl'], h[k]['com']) != (a[k]['cab'], a[k]['acl'], a[k]['com']):
                raise Mal('%s: %s cambia de cabecera, de permisos o de comentario sin cambiar de cuerpo; el arreglo reconoce lo de antes y '
                          'lo de hoy por la huella del cuerpo y así no sabría llevarla' % (f, k))
            if k not in a and h[k]['acl'][0] != '0':
                raise Mal('%s: %s es nueva y con permisos de dueño de la base (SECURITY DEFINER): no se pone ninguna' % (f, k))
            if k in van and h[k]['acl'][1] != '0':
                raise Mal('%s: %s la ejecutaría quien no tiene sesión (anon)' % (f, k))
        llevadas = {corta8(una(orden[capa], pref)) for _, c, pref in LLEVADAS if c == capa}
        sabidas = {h8 for c, h8, _ in SABIDAS if c == capa}
        for clase, _, s in orden[capa]:
            if clase == 'OTRA' and corta8(s) not in antes_otras[capa] and corta8(s) not in llevadas | sabidas:
                raise Mal('%s: esta sentencia no estaba así en %s, no es de una función y el arreglo no la lleva. Hay que decidir si '
                          'la necesita (y llevarla en una plantilla) o no (y apuntarla en SABIDAS con su huella %s y su porqué):\n    %s'
                          % (f, COMMIT_ANTES, corta8(s), llano(s)[:300]))
    for k in POR_TRAMOS:
        if k not in van or k in nuevas or k not in antes_lineas:
            raise Mal('%s está en POR_TRAMOS y no es una función que cambie' % k)
    # de cada capa, en su orden, las sentencias (la función, sus permisos y su comentario) de lo que cambia o es nuevo; la marca de la
    # capa va aparte: es lo último que el bloque pone
    bloques, marcas, filas, coms, de_la_capa, llama, por_tramos = {}, [], [], [], [], set(), []
    for capa, f in CAPAS:
        out, vistas = [], set()
        for clase, firma, s in orden[capa]:
            if clase == 'OTRA' or firma not in van:
                continue
            donde = marcas if firma == MARCAS[capa] else out
            fn = hoy[capa][firma]
            if clase != 'FN':
                if firma not in vistas:
                    raise Mal('%s: un permiso o un comentario de %s va antes de su definición' % (f, firma))
                if clase == 'COM':
                    coms.append("    array['%s', '%s']" % (firma, fn['txt']))
                donde.append(pieza(s))
                de_la_capa.append(s)
                continue
            vistas.add(firma)
            llama |= llamadas(cuerpo_de(s)[1])
            donde += ['', "  v_paso := '%s';" % firma]
            n_lineas = ''
            if firma in POR_TRAMOS:
                texto, copiadas, cuantas = tramos(firma, s, antes_lineas[firma])
                n_lineas = str(len(antes_lineas[firma]))
                donde += ['  -- (por tramos: de sus %d líneas, %d son las que ya están en la base; aquí van las otras)' % (cuantas, copiadas),
                          '  if (%s) is distinct from \'%s\' then' % (HUELLA % firma, fn['src']),
                          '    v_l := %s;' % (LINEAS % firma), texto, '  end if;']
                por_tramos.append(firma)
            else:
                donde.append(pieza(s))
                de_la_capa.append(s)
            filas.append("    array['%s', '%s', '%s', '%s', '%s', '%s', '%s']" % (
                firma, antes_fns[capa][firma]['src'] if firma in antes_fns[capa] else '-', fn['src'], capa, fn['acl'], config_de(s), n_lineas))
        if MARCAS[capa] not in vistas:
            raise Mal('%s: su marca (%s) no cambia desde %s, y la plantilla la pone al final' % (f, MARCAS[capa], COMMIT_ANTES))
        s = una(orden[capa], 'create or replace function public.' + MARCAS[capa][:-1])
        if not re.search(r'\b%s\b' % MARCA_HOY, s):
            raise Mal('la marca de %s no es %s: las plantillas están hechas para esa marca' % (capa, MARCA_HOY))
        bloques[capa] = '\n'.join(out).strip('\n') + '\n'
    nombres = {k.split('(')[0] for k in van}
    debajo = sorted(llama - nombres)
    mas = {marca: 'execute %s%s%s;' % (PIEZA, sql.sangrar(una(orden[capa], pref)), PIEZA) for marca, capa, pref in LLEVADAS}
    mas.update({
        '@@ESPERADO@@': ',\n'.join(filas), '@@COMENTARIOS@@': ',\n'.join(coms), '@@MARCAS@@': '\n'.join(marcas).strip('\n') + '\n',
        '@@FOTO@@': leer('foto.sql').rstrip('\n'),
        '@@DEBAJO@@': (',\n' + ' ' * 29).join(', '.join("'%s'" % x for x in debajo[i:i + 5]) for i in range(0, len(debajo), 5))})

    def poner(t):
        for marca, valor in mas.items():
            t = t.replace(marca, valor)
        return t
    partes = [leer('cabecera.sql'), poner(leer('antes.sql')), bloques['c3'], leer('banco.sql'), bloques['c6'], leer('bandeja.sql'),
              bloques['c17'], poner(leer('final.sql'))]
    texto = '\n'.join(p.strip('\n') + '\n' for p in partes)
    if '@@' in texto:
        raise Mal('quedó una marca @@ sin sustituir')
    una_sola_orden(texto, de_la_capa, {k: (una_fn(orden, k), antes_lineas[k]) for k in por_tramos})
    tam = len(texto.encode('utf-8'))
    if tam >= TOPE:
        raise Mal('el archivo pesa %d bytes y el tope es %d: hay que llevar por tramos alguna función más (POR_TRAMOS)' % (tam, TOPE))
    cuantas = {capa: sum(1 for k in hoy[capa] if k in van) for capa, _ in CAPAS}
    resumen = ('funciones: c3 %d, c6 %d, c17 %d, en total %d (%d nuevas; por tramos, %d); %d bytes de %d; md5 %s' % (
        cuantas['c3'], cuantas['c6'], cuantas['c17'], len(van), len(nuevas), len(por_tramos), tam, TOPE, md5(texto)))
    return texto, resumen


HUELLA = r"select md5(regexp_replace(btrim(p.prosrc), '\s+', ' ', 'g')) from pg_proc p where p.oid = to_regprocedure('public.%s')"
LINEAS = "string_to_array(replace((select p.prosrc from pg_proc p where p.oid = to_regprocedure('public.%s')), chr(13), ''), chr(10))"


def una_fn(orden, firma):
    return [s for capa, _ in CAPAS for clase, k, s in orden[capa] if clase == 'FN' and k == firma][0]


def una_sola_orden(texto, de_la_capa, por_tramos):
    """Se para si el archivo no es lo que promete: una sola orden (el bloque) y, en la línea en que el bloque cierra, la consulta de las
    filas entre paréntesis; así un texto cortado por cualquier sitio no se puede ejecutar a medias. Y cada pieza, la de su capa."""
    ss = sql.sentencias(texto)
    ultima = texto.rstrip('\n').split('\n')[-1]
    cuerpo = texto.split(BLOQUE)[1] if texto.count(BLOQUE) == 2 else ''
    if not (len(ss) == 2 and ss[0].startswith('do %s\n' % BLOQUE) and ss[0].endswith('\nend %s;' % BLOQUE)
            and ss[1].startswith('(select ') and ss[1].endswith(');') and '\n' not in ss[1]
            and ultima == 'end %s; %s' % (BLOQUE, ss[1]) and texto.endswith(ss[1] + '\n')):
        raise Mal('no quedó como una sola orden y, en su última línea, la consulta de las filas')
    if '\r' in texto or '\t' in texto:
        raise Mal('lleva un tabulador o un retorno de carro')
    enteras, vistas, i = [], [], 0
    for clase, t in sql.trozos(cuerpo):
        if clase == 's' and t.startswith(PIEZA):
            enteras.append(t[len(PIEZA):-len(PIEZA)])
    if cuerpo.count(PIEZA) != 2 * len(enteras):
        raise Mal('alguna pieza no cierra donde debe')
    # las de por tramos: lo que el archivo lleva, vuelto a armar, es la función de hoy
    for m in re.finditer(r"\n  v_paso := '([^']+)';\n  -- \(por tramos: [^\n]*\n  if [^\n]*\n    v_l := [^\n]*\n(    execute .*?);\n  end if;\n", cuerpo, re.S):
        s, antes = por_tramos[m.group(1)]
        rehacer(m.group(1), m.group(2) + ';', s, antes)
        vistas.append(m.group(1))
        i += m.group(2).count(PIEZA) // 2
    if sorted(vistas) != sorted(por_tramos):
        raise Mal('no encuentro en el archivo alguna función de las que van por tramos')
    tal_cual = [x[1:-1] for x in enteras if x.startswith('\n') and x.endswith('\n') and x[1:-1] in de_la_capa]
    if len(tal_cual) != len(de_la_capa) or len(enteras) != len(tal_cual) + i + len(LLEVADAS):
        raise Mal('alguna pieza no es, letra por letra, una sentencia de su capa, o falta alguna')


def main():
    args = sys.argv[1:]
    dir_capas, destino = DOCS, os.path.join(DOCS, 'arreglos')
    i = 0
    while i < len(args):
        if args[i] in ('--capas', '--destino') and i + 1 < len(args):
            i += 2
        elif args[i] in ('--comprobar', '--tabla-de-git'):
            i += 1
        else:
            print('arreglo-24dic: no conozco «%s». Sin opciones escribe el archivo; --comprobar dice si el que hay es el que sale de '
                  'las capas (y no escribe nada); --capas <dir> y --destino <dir> cambian de dónde lee y dónde escribe; '
                  '--tabla-de-git rehace la tabla de antes.' % args[i])
            return 2
    if '--capas' in args:
        dir_capas = os.path.abspath(args[args.index('--capas') + 1])
    if '--destino' in args:
        destino = os.path.abspath(args[args.index('--destino') + 1])
    try:
        try:
            de_git = sql.capas_de_git()
        except OSError:
            de_git = None
        if '--tabla-de-git' in args:
            if de_git is None:
                raise Mal('este clon no tiene el commit %s: la tabla no se puede rehacer aquí' % COMMIT_ANTES)
            with open(os.path.join(PLANTILLAS, TABLA_ANTES), 'w', encoding='utf-8', newline='\n') as f:
                f.write(tabla_de(de_git))
            print('arreglo-24dic: escrita arreglo-24dic/%s desde el commit %s' % (TABLA_ANTES, COMMIT_ANTES))
            return 0
        texto, resumen = construir(dir_capas)
        if de_git is None:
            tabla = 'la tabla de antes no se pudo cotejar con git (este clon no tiene el commit %s)' % COMMIT_ANTES
        elif tabla_de(de_git) == leer(TABLA_ANTES):
            tabla = 'la tabla de antes es la que sale del commit %s' % COMMIT_ANTES
        else:
            raise Mal('arreglo-24dic/%s NO es la que sale del commit %s: se rehace con --tabla-de-git' % (TABLA_ANTES, COMMIT_ANTES))
    except Mal as e:
        print('arreglo-24dic: NO se puede: %s' % e)
        return 1
    ruta = os.path.join(destino, ARCHIVO)
    if '--comprobar' in args:
        hay = None
        if os.path.exists(ruta):
            with open(ruta, encoding='utf-8', newline='') as f:
                hay = f.read()
        if hay != texto:
            print('arreglo-24dic: el archivo que hay NO es el que sale de las capas de hoy (%s%s): se rehace con python3 '
                  'pruebas/conta/arreglo-24dic.py, y se vuelve a probar' % (ARCHIVO, ' no está' if hay is None else ''))
            return 1
        print('arreglo-24dic: el archivo es el que sale de las capas de hoy (%s; %s)' % (resumen, tabla))
        return 0
    os.makedirs(destino, exist_ok=True)
    with open(ruta, 'w', encoding='utf-8', newline='\n') as f:
        f.write(texto)
    print('arreglo-24dic: escrito %s (%s; %s)' % (ARCHIVO, resumen, tabla))
    return 0


if __name__ == '__main__':
    sys.exit(main())
