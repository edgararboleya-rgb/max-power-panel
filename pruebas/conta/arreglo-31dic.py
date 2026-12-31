#!/usr/bin/env python3
# =====================================================================
# arreglo-31dic.py — hace el arreglo de producción del 31-dic-2026 (el hito
# que quizá ya se facturó, o se cobró, en QuickBooks: C-F54):
#
#   docs/conta/arreglos/2026-12-31-hito-quiza-ya-cobrado.sql
#
#   python3 pruebas/conta/arreglo-31dic.py              lo escribe
#   python3 pruebas/conta/arreglo-31dic.py --comprobar  no escribe nada:
#                                                       dice si el que hay
#                                                       es el que sale de
#                                                       la capa de hoy
#                                                       (sale 1 si no)
#   … --capas <carpeta> --destino <carpeta>             (para las pruebas:
#                                                       lee la capa de otra
#                                                       carpeta, y escribe
#                                                       o compara en otra)
#   … --tabla-de-git                                    rehace la tabla de
#                                                       «antes» (abajo)
#   (con una opción que no conoce no escribe nada: lo dice y sale 2)
#
# HECHO SOBRE arreglo-24dic.py (y, por él, sobre arreglo-23dic.py): de ellos
# usa lo que lee SQL —los trozos, las sentencias, la firma, los permisos, la
# configuración y el comentario de cada función—; los carga tal cual, no los
# copia. Lo que ahí se explica vale aquí: el archivo se genera y no se edita
# a mano; lo de ANTES (producción: la capa c11-emision.sql del commit
# 65b05fc, la que dejó el arreglo del 9-dic) está en una tabla de huellas
# guardada, arreglo-31dic/antes-65b05fc.txt, para que dé lo mismo en un clon
# sin historia; cada función que cambia va con sus permisos y su comentario,
# en el orden de la capa; y todo es UNA SOLA ORDEN, un bloque con un solo
# manejador de errores que dice en español qué pasó, empezando por «… NO se
# aplicó, no se tocó nada: …».
#
# LO QUE ES DISTINTO DEL 24-DIC
#
# 1. UNA SOLA CAPA, la de la facturación (c11), y SIN MARCA: c11 no tiene
#    función de versión. La base se reconoce por la huella del cuerpo de cada
#    función que cambia (la que calcula la base: md5 del cuerpo con cada tira
#    de blancos en un espacio): todas las de antes, se aplica; todas las de
#    hoy, «ya tenía»; unas sí y otras no, o cualquier otra cosa, se niega sin
#    tocar nada. No se inventa una función de versión para esto.
# 2. NINGUNA FUNCIÓN NUEVA. El control de la facturación lleva la lista de
#    las suyas (37); si la capa trae una más, este guion se para: hay que
#    decidir cómo va.
# 3. NADA POR TRAMOS: las funciones que cambian van enteras (caben de sobra).
# 4. LAS DEMÁS FUNCIONES DE LA CAPA NO SE TOCAN, pero el archivo dice, en una
#    de sus filas, si alguna no es la de la capa de hoy (no se niega por eso:
#    lo deja dicho para quien lo revise).
# 5. EL BLOQUE NO ESCRIBE NADA MÁS QUE LAS FUNCIONES: el guion se para si en
#    su código (fuera de las piezas de la capa) aparece una orden que cambie
#    algo guardado.
#
# SE PARA, sin escribir nada: si una función de antes ya no está, si hay una
# nueva, si una cambia de cabecera, de permisos o de comentario sin cambiar
# de cuerpo (o de cabecera o de permisos al cambiar de cuerpo), si alguna
# tendría permisos de dueño de la base o sería para quien no tiene sesión, si
# cambió algo de la capa que no es de una función y nadie ha dicho si va
# (SABIDAS), si no cambian las funciones que las plantillas dicen (CUANTAS),
# o si el archivo pasa de 640.000 bytes.
#
# DESPUÉS DE CAMBIAR LA CAPA: correr este guion, mirar el resumen que escribe
# y volver a probar el archivo en el banco de pruebas
# (pruebas/conta/README.md, «El archivo del 31-dic»): que deja el catálogo
# igual que pegar la capa entera es algo que solo dice una base.
# =====================================================================
import importlib.util
import os
import re
import sys

sys.dont_write_bytecode = True
AQUI = os.path.dirname(os.path.abspath(__file__))
_espec = importlib.util.spec_from_file_location('arreglo_24dic', os.path.join(AQUI, 'arreglo-24dic.py'))
a24 = importlib.util.module_from_spec(_espec)
_espec.loader.exec_module(a24)
sql = a24.sql                                   # (arreglo-23dic.py, tal como lo cargó el del 24-dic)
Mal, md5, llano, corta8 = sql.Mal, sql.md5, sql.llano, sql.corta8

DOCS = sql.DOCS
CAPA, ARCHIVO_CAPA = 'c11', 'c11-emision.sql'
CAPAS = [(CAPA, ARCHIVO_CAPA)]
PLANTILLAS = os.path.join(AQUI, 'arreglo-31dic')
COMMIT_ANTES = '65b05fc'
TABLA_ANTES = 'antes-%s.txt' % COMMIT_ANTES
sql.CAPAS, sql.COMMIT_ANTES = CAPAS, COMMIT_ANTES   # (capas_de_git lee esta capa de este commit)
ARCHIVO = '2026-12-31-hito-quiza-ya-cobrado.sql'
TOPE = 640000
BLOQUE = '$mx_l31_todo$'                 # el bloque entero
PIEZA = '$mx_l31$'                       # cada sentencia de la capa, dentro de él
# Las funciones que las plantillas dicen que cambian (la cabecera del archivo las cuenta y las nombra en llano): si la capa cambia
# otras, el guion se para y hay que poner al día las plantillas y esta lista.
CUANTAS = ['fn_emision_precondiciones()', 'fn_emision_revisar(uuid)', 'fn_emision_emitir(uuid,text,jsonb)']
# Lo que cambió en la capa desde 65b05fc, no es de una función y el arreglo NO lleva: la huella corta de la sentencia de hoy y por
# qué no va. Hoy, nada. Si algo así cambia y no está aquí, el guion se para: hay que mirarlo.
SABIDAS = []
# Lo que el bloque no puede hacer por su cuenta (fuera de las piezas de la capa): cambiar nada guardado ni nada del catálogo.
RE_PROHIBIDO = re.compile(r'\b(insert|update|delete|truncate|drop|alter|create|grant|revoke|copy|merge|comment)\b', re.I)

CABECERA_TABLA = '''\
# antes-%(c)s.txt — lo que arreglo-31dic.py necesita saber de la capa c11-emision.sql del commit %(c)s (lo que hay en producción
# antes del arreglo del 31-dic-2026: la que dejó el arreglo del 9-dic). Sale de ese commit con
#     python3 pruebas/conta/arreglo-31dic.py --tabla-de-git
# y no se edita a mano. Nada de aquí es un dato de nadie: son huellas (md5) del texto de la capa.
#   F|capa|firma de la función|huella de su cuerpo (la que calcula la base)|su cabecera|sus permisos|su comentario
#     (permisos: cuatro letras — con permisos de dueño de la base, y si la ejecutan anon, authenticated y service_role)
#   S|capa|huellas cortas de las sentencias que no son de una función (ocho por línea)
'''


# ---------------------------------------------------------------------
# La tabla de antes (la capa de 65b05fc)
# ---------------------------------------------------------------------
def tabla_de(textos):
    """El texto de la tabla de antes a partir de {capa: texto de la capa}."""
    out = [CABECERA_TABLA % {'c': COMMIT_ANTES}]
    _, fns, otras = sql.leer_capa(textos[CAPA])
    for firma, f in fns.items():
        out.append('F|%s|%s|%s|%s|%s|%s\n' % (CAPA, firma, f['src'], f['cab'], f['acl'], f['com']))
    otras = sorted(set(otras))
    for i in range(0, len(otras), 8):
        out.append('S|%s|%s\n' % (CAPA, ' '.join(otras[i:i + 8])))
    return ''.join(out)


def leer_tabla(texto):
    fns, otras = {}, set()
    for l in texto.split('\n'):
        if not l or l.startswith('#'):
            continue
        p = l.split('|')
        if p[0] == 'F' and len(p) == 7 and p[1] == CAPA:
            fns[p[2]] = {'src': p[3], 'cab': p[4], 'acl': p[5], 'com': p[6]}
        elif p[0] == 'S' and len(p) == 3 and p[1] == CAPA:
            otras.update(p[2].split(' '))
        else:
            raise Mal('%s: una línea que no se entiende: %s' % (TABLA_ANTES, l[:80]))
    return fns, otras


# ---------------------------------------------------------------------
# Armar el archivo
# ---------------------------------------------------------------------
def leer(n):
    with open(os.path.join(PLANTILLAS, n), encoding='utf-8') as f:
        return f.read()


def pieza(s):
    """Una sentencia de la capa, tal cual, como la ejecuta el bloque."""
    if '$mx_l31' in s:
        raise Mal('una sentencia de la capa trae «$mx_l31», que es con lo que este arreglo cierra sus cadenas: %s' % llano(s)[:120])
    return '    execute %s\n%s\n%s;' % (PIEZA, s, PIEZA)


def de_cinco(xs, sangria):
    return (',\n' + ' ' * sangria).join(', '.join(xs[i:i + 5]) for i in range(0, len(xs), 5))


def construir(dir_capas):
    """Devuelve (el texto del archivo, resumen)."""
    antes, antes_otras = leer_tabla(leer(TABLA_ANTES))
    with open(os.path.join(dir_capas, ARCHIVO_CAPA), encoding='utf-8') as fh:
        orden, hoy, hoy_otras = sql.leer_capa(fh.read())
    f = ARCHIVO_CAPA
    fuera = [k for k in antes if k not in hoy]
    if fuera:
        raise Mal('%s: hay funciones de %s que hoy no están (%s); el arreglo no borra nada: hay que decidir qué hace con ellas'
                  % (f, COMMIT_ANTES, ', '.join(fuera)))
    van = []
    for k, h in hoy.items():
        if k not in antes:
            raise Mal('%s: %s es nueva. Este arreglo no trae funciones nuevas (el control de la facturación lleva la lista de las '
                      'suyas, y fn_emision_precondiciones la de lo que es de la capa): hay que decidir cómo va' % (f, k))
        a = antes[k]
        if h['src'] != a['src']:
            van.append(k)
            if h['acl'] != a['acl']:
                raise Mal('%s: %s cambia de permisos (de %s a %s); el arreglo mira los de antes y los de hoy con las mismas cuatro '
                          'letras, y así no sabría llevarla' % (f, k, a['acl'], h['acl']))
            if h['acl'][0] != '0':
                raise Mal('%s: %s tiene permisos de dueño de la base (SECURITY DEFINER): este arreglo no lleva ninguna así' % (f, k))
            if h['acl'][1] != '0':
                raise Mal('%s: %s la ejecutaría quien no tiene sesión (anon)' % (f, k))
            if h['cab'] != a['cab']:
                raise Mal('%s: %s cambia de cabecera (sus argumentos, lo que devuelve o su configuración) además de cuerpo; hay que '
                          'mirar si la base lo admite con «create or replace» y decirlo aquí' % (f, k))
        elif (h['cab'], h['acl'], h['com']) != (a['cab'], a['acl'], a['com']):
            raise Mal('%s: %s cambia de cabecera, de permisos o de comentario sin cambiar de cuerpo; el arreglo reconoce lo de antes y '
                      'lo de hoy por la huella del cuerpo y así no sabría llevarla' % (f, k))
    if sorted(van) != sorted(CUANTAS):
        raise Mal('las funciones que cambian desde %s (%s) no son las que dicen las plantillas (%s): se ponen al día CUANTAS y lo que '
                  'cuentan arreglo-31dic/cabecera.sql y antes.sql' % (COMMIT_ANTES, ', '.join(van) or 'ninguna', ', '.join(CUANTAS)))
    sabidas = {h8 for h8, _ in SABIDAS}
    for clase, _, s in orden:
        if clase == 'OTRA' and corta8(s) not in antes_otras and corta8(s) not in sabidas:
            raise Mal('%s: esta sentencia no estaba así en %s, no es de una función y el arreglo no la lleva. Hay que decidir si '
                      'la necesita (y llevarla en una plantilla) o no (y apuntarla en SABIDAS con su huella %s y su porqué):\n    %s'
                      % (f, COMMIT_ANTES, corta8(s), llano(s)[:300]))
    quitadas = sorted(antes_otras - set(hoy_otras) - sabidas)
    if quitadas:
        raise Mal('%s: de %s a hoy desaparece alguna sentencia que no es de una función (huellas %s); el arreglo no quita nada: hay '
                  'que decidir si importa (y apuntarla en SABIDAS con su porqué)' % (f, COMMIT_ANTES, ', '.join(quitadas)))
    # en el orden de la capa, las sentencias (la función, sus permisos y su comentario) de lo que cambia
    piezas, filas, coms, de_la_capa, llama, vistas = [], [], [], [], set(), set()
    for clase, firma, s in orden:
        if clase == 'OTRA' or firma not in van:
            continue
        if clase == 'FN':
            vistas.add(firma)
            llama |= a24.llamadas(a24.cuerpo_de(s)[1])
            piezas += ['', "    v_paso := '%s';" % firma]
            filas.append("    array['%s', '%s', '%s', '%s', '%s']" % (firma, antes[firma]['src'], hoy[firma]['src'], hoy[firma]['acl'],
                                                                  a24.config_de(s)))
        else:
            if firma not in vistas:
                raise Mal('%s: un permiso o un comentario de %s va antes de su definición' % (f, firma))
            if clase == 'COM':
                coms.append("    array['%s', '%s']" % (firma, hoy[firma]['txt']))
        piezas.append(pieza(s))
        de_la_capa.append(s)
    if len(coms) != len(van):
        raise Mal('%s: alguna de las funciones que cambian no tiene su comentario en la capa' % f)
    resto = ["    array['%s', '%s']" % (k, h['src']) for k, h in hoy.items() if k not in van]
    debajo = sorted(llama - {k.split('(')[0] for k in van})
    mas = {
        '@@ESPERADO@@': ',\n'.join(filas), '@@COMENTARIOS@@': ',\n'.join(coms), '@@RESTO@@': ',\n'.join(resto),
        '@@DEBAJO@@': de_cinco(["'%s'" % x for x in debajo], 29),
        '@@FUNCIONES@@': '\n'.join(piezas).strip('\n')}

    def poner(t):
        for marca, valor in mas.items():
            t = t.replace(marca, valor)
        return t
    partes = [leer('cabecera.sql'), poner(leer('antes.sql')), poner(leer('final.sql'))]
    texto = '\n'.join(p.strip('\n') + '\n' for p in partes)
    if '@@' in texto:
        raise Mal('quedó una marca @@ sin sustituir')
    una_sola_orden(texto, de_la_capa)
    tam = len(texto.encode('utf-8'))
    if tam >= TOPE:
        raise Mal('el archivo pesa %d bytes y el tope es %d' % (tam, TOPE))
    resumen = ('funciones: %d de las %d de c11 (ninguna nueva): %s; %d bytes de %d; md5 %s'
               % (len(van), len(hoy), ', '.join(k for k in hoy if k in van), tam, TOPE, md5(texto)))
    return texto, resumen


def una_sola_orden(texto, de_la_capa):
    """Se para si el archivo no es lo que promete: una sola orden (el bloque) y, en la línea en que el bloque cierra, la consulta de las
    filas entre paréntesis; así un texto cortado por cualquier sitio no se puede ejecutar a medias. Cada pieza, letra por letra, una
    sentencia de su capa. Y fuera de las piezas, el bloque no cambia nada."""
    ss = sql.sentencias(texto)
    ultima = texto.rstrip('\n').split('\n')[-1]
    cuerpo = texto.split(BLOQUE)[1] if texto.count(BLOQUE) == 2 else ''
    if not (len(ss) == 2 and ss[0].startswith('do %s\n' % BLOQUE) and ss[0].endswith('\nend %s;' % BLOQUE)
            and ss[1].startswith('(select ') and ss[1].endswith(');') and '\n' not in ss[1]
            and ultima == 'end %s; %s' % (BLOQUE, ss[1]) and texto.endswith(ss[1] + '\n')):
        raise Mal('no quedó como una sola orden y, en su última línea, la consulta de las filas')
    if '\r' in texto or '\t' in texto:
        raise Mal('lleva un tabulador o un retorno de carro')
    enteras, codigo = [], []
    for clase, t in sql.trozos(cuerpo):
        if clase == 's' and t.startswith(PIEZA):
            enteras.append(t[len(PIEZA):-len(PIEZA)])
        elif clase == 'c':
            codigo.append(t)
    if cuerpo.count(PIEZA) != 2 * len(enteras):
        raise Mal('alguna pieza no cierra donde debe')
    tal_cual = [x[1:-1] for x in enteras if x.startswith('\n') and x.endswith('\n')]
    if tal_cual != de_la_capa:
        raise Mal('alguna pieza no es, letra por letra, una sentencia de su capa, o falta alguna, o no van en su orden')
    m = RE_PROHIBIDO.search(' '.join(codigo))
    if m:
        raise Mal('el bloque, fuera de las piezas de la capa, lleva «%s»: las plantillas no cambian nada por su cuenta' % m.group(0))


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
            print('arreglo-31dic: no conozco «%s». Sin opciones escribe el archivo; --comprobar dice si el que hay es el que sale de '
                  'la capa (y no escribe nada); --capas <dir> y --destino <dir> cambian de dónde lee y dónde escribe; '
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
            os.makedirs(PLANTILLAS, exist_ok=True)
            with open(os.path.join(PLANTILLAS, TABLA_ANTES), 'w', encoding='utf-8', newline='\n') as f:
                f.write(tabla_de(de_git))
            print('arreglo-31dic: escrita arreglo-31dic/%s desde el commit %s' % (TABLA_ANTES, COMMIT_ANTES))
            return 0
        texto, resumen = construir(dir_capas)
        if de_git is None:
            tabla = 'la tabla de antes no se pudo cotejar con git (este clon no tiene el commit %s)' % COMMIT_ANTES
        elif tabla_de(de_git) == leer(TABLA_ANTES):
            tabla = 'la tabla de antes es la que sale del commit %s' % COMMIT_ANTES
        else:
            raise Mal('arreglo-31dic/%s NO es la que sale del commit %s: se rehace con --tabla-de-git' % (TABLA_ANTES, COMMIT_ANTES))
    except Mal as e:
        print('arreglo-31dic: NO se puede: %s' % e)
        return 1
    ruta = os.path.join(destino, ARCHIVO)
    if '--comprobar' in args:
        hay = None
        if os.path.exists(ruta):
            with open(ruta, encoding='utf-8', newline='') as f:
                hay = f.read()
        if hay != texto:
            print('arreglo-31dic: el archivo que hay NO es el que sale de la capa de hoy (%s%s): se rehace con python3 '
                  'pruebas/conta/arreglo-31dic.py, y se vuelve a probar' % (ARCHIVO, ' no está' if hay is None else ''))
            return 1
        print('arreglo-31dic: el archivo es el que sale de la capa de hoy (%s; %s)' % (resumen, tabla))
        return 0
    os.makedirs(destino, exist_ok=True)
    with open(ruta, 'w', encoding='utf-8', newline='\n') as f:
        f.write(texto)
    print('arreglo-31dic: escrito %s (%s; %s)' % (ARCHIVO, resumen, tabla))
    return 0


if __name__ == '__main__':
    sys.exit(main())
