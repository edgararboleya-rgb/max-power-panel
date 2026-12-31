#!/usr/bin/env python3
# =====================================================================
# arreglo-enero-contador.py — hace el arreglo de producción del 2-ene-2027
# (C-F63: las propuestas de la IA que ya no hacen falta se cierran solas):
#
#   docs/conta/arreglos/2027-01-02-propuestas-que-ya-no-hacen-falta.sql
#
#   python3 pruebas/conta/arreglo-enero-contador.py              lo escribe
#   python3 pruebas/conta/arreglo-enero-contador.py --comprobar  no escribe
#                                                 nada: dice si el que hay es
#                                                 el que sale de la capa de
#                                                 hoy (sale 1 si no)
#   … --capas <carpeta> --destino <carpeta>       (para las pruebas: lee
#                                                 c8-contador.sql de otra
#                                                 carpeta, y escribe o
#                                                 compara en otra)
#   … --vista                                     escribe la consulta que da
#                                                 la huella del control en
#                                                 una base (abajo, 2)
#   (con una opción que no conoce no escribe nada: lo dice y sale 2)
#
# HECHO SOBRE arreglo-24dic.py y arreglo-23dic.py, y de ellos usa lo que lee
# SQL (los trozos, las sentencias, la firma, los permisos, la configuración
# y el comentario de una función): los carga tal cual, no los copia. Lo que
# ahí se explica vale aquí: el archivo se genera y no se edita a mano; lleva
# las sentencias de la capa letra por letra; y todo es UNA SOLA ORDEN, un
# bloque con un solo manejador de errores que dice en español qué pasó,
# empezando por «… NO se aplicó, no se tocó nada: …».
#
# LO QUE ES DISTINTO
#
# 1. LA CAPA c8 NO TIENE NÚMERO DE VERSIÓN. El archivo reconoce lo que hay
#    por dos huellas, y se niega si alguna no es la de antes ni la de hoy:
#      · la de la tarea, fn_contador_programado(): md5 de su cuerpo con los
#        blancos juntos, como en los arreglos de diciembre. La de ANTES es
#        la de la capa del commit e21bb98 (5-dic-2026, lo que hay en
#        producción: leída allí el 31-dic); este guion la coteja con git
#        cuando el clon tiene ese commit. La de HOY sale de la capa.
#      · la del control, v_contador_control: md5 de su definición tal como la
#        escribe Postgres (pg_get_viewdef). Esa solo la sabe una base.
#
# 2. LA HUELLA DEL CONTROL ESTÁ GUARDADA, en arreglo-enero-contador/vista.txt:
#    la de antes (la de producción, leída el 31-dic-2026; el banco de pruebas
#    da la misma con la capa de e21bb98 desde que 01-replica-esquema.sql
#    tiene asistente_costo_mes como producción) y la de hoy, cada una con la
#    huella del texto de la vista del que salió («de»). Si la vista de la
#    capa cambia, este guion se para y dice cómo volver a calcularla:
#        python3 pruebas/conta/arreglo-enero-contador.py --vista \
#          | PGPASSWORD=editor_sql psql -X -At -h 127.0.0.1 -p 5433 -U editor_sql -d <bd>
#    en una base del banco con la cadena de c8 de hoy pegada.
#
# 3. LA VISTA NO SE QUITA. La capa hace «drop view» y «create view» (se pega
#    entera y rehace todas); aquí v_contador_estado, que lee de ese control,
#    sigue en pie, así que el archivo lleva la misma sentencia con «create or
#    replace view». Es la única letra que no es de la capa, y este guion
#    comprueba que es la única.
#
# SE PARA, sin escribir nada: si en la capa falta o sobra alguna de las cinco
# sentencias que lleva (la función, su permiso y su comentario; la vista y
# su comentario); si la función cambia de permisos, pasa a correr con
# permisos de dueño de la base o la podría llamar la app; si la tarea no
# cambia respecto a la de antes; si la huella guardada de la vista no es de
# la vista de hoy; o si el archivo pasa de 640.000 bytes.
#
# DESPUÉS DE CAMBIAR LA CAPA: correr este guion, y volver a probar el
# archivo en el banco de pruebas (pruebas/conta/README.md, «El arreglo del
# 2-ene»): que deja el catálogo igual que pegar la capa entera es algo que
# solo dice una base.
# =====================================================================
import importlib.util
import os
import re
import subprocess
import sys

sys.dont_write_bytecode = True
AQUI = os.path.dirname(os.path.abspath(__file__))
_espec = importlib.util.spec_from_file_location('arreglo_24dic', os.path.join(AQUI, 'arreglo-24dic.py'))
a24 = importlib.util.module_from_spec(_espec)
_espec.loader.exec_module(a24)
sql = a24.sql
Mal, md5, llano, una = sql.Mal, sql.md5, sql.llano, sql.una

DOCS = sql.DOCS
REPO = sql.REPO
PLANTILLAS = os.path.join(AQUI, 'arreglo-enero-contador')
CAPA = 'c8-contador.sql'
ARCHIVO = '2027-01-02-propuestas-que-ya-no-hacen-falta.sql'
COMMIT_ANTES = 'e21bb98'
TOPE = 640000
BLOQUE = '$mx_e63_todo$'                 # el bloque entero
PIEZA = '$mx_e63$'                       # cada sentencia de la capa, dentro de él
FN = 'fn_contador_programado()'
VISTA = 'v_contador_control'
# la huella del cuerpo de la tarea en producción (la capa de COMMIT_ANTES): md5(regexp_replace(btrim(prosrc), '\s+', ' ', 'g'))
FN_ANTES = '02056c13e2b6fd38a28512c1f5081bd3'
# cómo empieza cada sentencia de la capa que el archivo lleva
P_FN = 'create or replace function public.fn_contador_programado() '
P_ACL = 'revoke execute on function public.fn_contador_programado() '
P_COM = 'comment on function public.fn_contador_programado() '
P_VISTA = 'create view public.v_contador_control with (security_invoker = true) as '
P_VCOM = 'comment on view public.v_contador_control '
CONSULTA_VISTA = "select md5(pg_get_viewdef('public.v_contador_control'::regclass, true));\n"


def leer(n):
    with open(os.path.join(PLANTILLAS, n), encoding='utf-8') as f:
        return f.read()


def de_la_capa(texto):
    """De la capa, las cinco sentencias que el archivo lleva y lo que se sabe de ellas."""
    orden = [(None, None, s) for s in sql.sentencias(texto)]
    s_fn, s_acl, s_com = una(orden, P_FN), una(orden, P_ACL), una(orden, P_COM)
    s_vi, s_vcom = una(orden, P_VISTA), una(orden, P_VCOM)
    # ningún otro permiso de la tarea en la capa: el que lleva el archivo es todo lo que la capa dice de quién la llama
    otros = [s for _, _, s in orden
             if re.match(r'(grant|revoke)\b.*\bon function public\.fn_contador_programado\(', llano(s), re.I) and s != s_acl]
    if otros:
        raise Mal('la capa da o quita otro permiso de %s además del que este arreglo lleva: %s' % (FN, llano(otros[0])[:200]))
    clase, firma, d = sql.clasificar(s_fn)
    if (clase, firma) != ('FN', FN):
        raise Mal('no entiendo la definición de %s' % FN)
    if d['secdef']:
        raise Mal('%s correría con permisos de dueño de la base (SECURITY DEFINER): no se pone ninguna' % FN)
    clase, firma, p = sql.clasificar(s_acl)
    if (clase, firma) != ('ACL', FN) or p['da'] or sorted(p['roles']) != ['anon', 'authenticated', 'public', 'service_role']:
        raise Mal('el permiso de %s en la capa no es «revoke execute … from public, anon, authenticated, service_role»: la podría llamar la app' % FN)
    clase, firma, c = sql.clasificar(s_com)
    if (clase, firma) != ('COM', FN):
        raise Mal('no entiendo el comentario de %s' % FN)
    m = re.match(r'comment\s+on\s+view\s+public\.v_contador_control', s_vcom, re.I)
    return {
        's_fn': s_fn, 's_acl': s_acl, 's_com': s_com, 's_vi': s_vi, 's_vcom': s_vcom,
        'fn': d['src'], 'acl': '0000', 'cfg': a24.config_de(s_fn), 'com': c['txt'],
        'vcom': sql.huella_comentario(VISTA, s_vcom[m.end():]), 'de': md5(llano(s_vi))}


def capa_de_git():
    """El texto de la capa en el commit de antes, o None si este clon no lo tiene."""
    try:
        r = subprocess.run(['git', '-C', REPO, 'show', '%s:docs/conta/%s' % (COMMIT_ANTES, CAPA)], capture_output=True)
    except OSError:
        return None
    return r.stdout.decode('utf-8') if r.returncode == 0 else None


def vista_guardada():
    m = re.fullmatch(r'(?:#[^\n]*\n)*antes = ([0-9a-f]{32})\nde_antes = ([0-9a-f]{32})\nhoy = ([0-9a-f]{32})\nde = ([0-9a-f]{32})\n', leer('vista.txt'))
    if not m:
        raise Mal('arreglo-enero-contador/vista.txt no se entiende')
    return dict(zip(('antes', 'de_antes', 'hoy', 'de'), m.groups()))


def pieza(s):
    """Una sentencia de la capa, tal cual, como la ejecuta el bloque."""
    if '$mx_e63' in s:
        raise Mal('una sentencia de la capa trae «$mx_e63», que es con lo que este arreglo cierra sus cadenas: %s' % llano(s)[:120])
    return '    execute %s\n%s\n%s;' % (PIEZA, s, PIEZA)


def construir(dir_capas):
    with open(os.path.join(dir_capas, CAPA), encoding='utf-8') as f:
        hoy = de_la_capa(f.read())
    v = vista_guardada()
    if hoy['fn'] == FN_ANTES:
        raise Mal('la tarea %s de la capa es la misma que la de antes (%s): no hay nada que llevar' % (FN, COMMIT_ANTES))
    if v['de'] != hoy['de']:
        raise Mal('la vista %s de la capa no es la de cuando se calculó su huella. Hay que calcularla otra vez en una base del banco de '
                  'pruebas con la cadena de c8 de hoy pegada:\n'
                  '    python3 pruebas/conta/arreglo-enero-contador.py --vista | PGPASSWORD=editor_sql psql -X -At -h 127.0.0.1 -p 5433 -U editor_sql -d <bd>\n'
                  'y apuntar en arreglo-enero-contador/vista.txt:\n    hoy = <lo que salga>\n    de = %s' % (VISTA, hoy['de']))
    if v['hoy'] == v['antes'] or v['de'] == v['de_antes']:
        raise Mal('la vista %s no cambia respecto a la de antes: no hay nada que llevar' % VISTA)
    # lo de antes, cotejado con git cuando se puede
    antes = capa_de_git()
    if antes is None:
        cotejo = 'lo de antes no se pudo cotejar con git (este clon no tiene el commit %s)' % COMMIT_ANTES
    else:
        a = de_la_capa(antes)
        if a['fn'] != FN_ANTES:
            raise Mal('la huella de antes de %s (%s) no es la de la capa del commit %s (%s)' % (FN, FN_ANTES, COMMIT_ANTES, a['fn']))
        if a['de'] != v['de_antes']:
            raise Mal('arreglo-enero-contador/vista.txt: «de_antes» no es la huella de la vista del commit %s (%s)' % (COMMIT_ANTES, a['de']))
        if (a['acl'], a['cfg']) != (hoy['acl'], hoy['cfg']):
            raise Mal('%s cambia de permisos o de configuración respecto a la de antes: el archivo espera los mismos antes y después' % FN)
        cotejo = 'lo de antes es lo del commit %s' % COMMIT_ANTES
    s_vista = 'create or replace view' + hoy['s_vi'][len('create view'):]
    mas = {
        '@@FN_ANTES@@': FN_ANTES, '@@FN_HOY@@': hoy['fn'], '@@FN_ACL@@': hoy['acl'], '@@FN_CFG@@': hoy['cfg'], '@@FN_COM@@': hoy['com'],
        '@@VI_ANTES@@': v['antes'], '@@VI_HOY@@': v['hoy'], '@@VI_COM@@': hoy['vcom'],
        '@@P_FN@@': '\n'.join([pieza(hoy['s_fn']), pieza(hoy['s_acl']), pieza(hoy['s_com'])]),
        '@@P_VISTA@@': '\n'.join([pieza(s_vista), pieza(hoy['s_vcom'])])}
    bloque = leer('bloque.sql')
    for marca, valor in mas.items():
        if bloque.count(marca) != 1:
            raise Mal('la plantilla no trae una vez la marca %s' % marca)
        bloque = bloque.replace(marca, valor)
    texto = leer('cabecera.sql').strip('\n') + '\n' + bloque.strip('\n') + '\n'
    if '@@' in texto:
        raise Mal('quedó una marca @@ sin sustituir')
    una_sola_orden(texto, [hoy['s_fn'], hoy['s_acl'], hoy['s_com'], hoy['s_vcom']], hoy['s_vi'])
    tam = len(texto.encode('utf-8'))
    if tam >= TOPE:
        raise Mal('el archivo pesa %d bytes y el tope es %d' % (tam, TOPE))
    resumen = ('la tarea %s → %s; el control %s → %s; %d bytes de %d; md5 %s; %s' % (
        FN_ANTES[:8], hoy['fn'][:8], v['antes'][:8], v['hoy'][:8], tam, TOPE, md5(texto), cotejo))
    return texto, resumen


def una_sola_orden(texto, tal_cual, s_vista):
    """Se para si el archivo no es lo que promete: una sola orden (el bloque) y, en la línea en que el bloque cierra, la consulta de las
    filas entre paréntesis; así un texto cortado por cualquier sitio no se puede ejecutar a medias. Y cada pieza, la de la capa: cuatro
    letra por letra, y la vista con «create or replace view» donde la capa dice «create view», y nada más."""
    ss = sql.sentencias(texto)
    ultima = texto.rstrip('\n').split('\n')[-1]
    cuerpo = texto.split(BLOQUE)[1] if texto.count(BLOQUE) == 2 else ''
    if not (len(ss) == 2 and ss[0].startswith('do %s\n' % BLOQUE) and ss[0].endswith('\nend %s;' % BLOQUE)
            and ss[1].startswith('(select ') and ss[1].endswith(');') and '\n' not in ss[1]
            and ultima == 'end %s; %s' % (BLOQUE, ss[1]) and texto.endswith(ss[1] + '\n')):
        raise Mal('no quedó como una sola orden y, en su última línea, la consulta de las filas')
    if '\r' in texto or '\t' in texto:
        raise Mal('lleva un tabulador o un retorno de carro')
    piezas = [t[len(PIEZA):-len(PIEZA)] for clase, t in sql.trozos(cuerpo) if clase == 's' and t.startswith(PIEZA)]
    if cuerpo.count(PIEZA) != 2 * len(piezas) or len(piezas) != 5:
        raise Mal('alguna pieza no cierra donde debe, o no son cinco')
    enteras = [x[1:-1] for x in piezas if x.startswith('\n') and x.endswith('\n')]
    if sorted(x for x in enteras if x in tal_cual) != sorted(tal_cual):
        raise Mal('alguna pieza no es, letra por letra, una sentencia de la capa, o falta alguna')
    otras = [x for x in enteras if x not in tal_cual]
    if len(otras) != 1 or not otras[0].startswith('create or replace view public.v_contador_control ') \
            or 'create view' + otras[0][len('create or replace view'):] != s_vista:
        raise Mal('la vista que lleva el archivo no es la de la capa con «create or replace view»')


def main():
    args = sys.argv[1:]
    dir_capas, destino = DOCS, os.path.join(DOCS, 'arreglos')
    i = 0
    while i < len(args):
        if args[i] in ('--capas', '--destino') and i + 1 < len(args):
            i += 2
        elif args[i] in ('--comprobar', '--vista'):
            i += 1
        else:
            print('arreglo-enero-contador: no conozco «%s». Sin opciones escribe el archivo; --comprobar dice si el que hay es el que sale '
                  'de la capa (y no escribe nada); --capas <dir> y --destino <dir> cambian de dónde lee y dónde escribe; --vista escribe '
                  'la consulta que da la huella del control en una base.' % args[i])
            return 2
    if '--vista' in args:
        sys.stdout.write(CONSULTA_VISTA)
        return 0
    if '--capas' in args:
        dir_capas = os.path.abspath(args[args.index('--capas') + 1])
    if '--destino' in args:
        destino = os.path.abspath(args[args.index('--destino') + 1])
    try:
        texto, resumen = construir(dir_capas)
    except Mal as e:
        print('arreglo-enero-contador: NO se puede: %s' % e)
        return 1
    ruta = os.path.join(destino, ARCHIVO)
    if '--comprobar' in args:
        hay = None
        if os.path.exists(ruta):
            with open(ruta, encoding='utf-8', newline='') as f:
                hay = f.read()
        if hay != texto:
            print('arreglo-enero-contador: el archivo que hay NO es el que sale de la capa de hoy (%s%s): se rehace con python3 '
                  'pruebas/conta/arreglo-enero-contador.py, y se vuelve a probar' % (ARCHIVO, ' no está' if hay is None else ''))
            return 1
        print('arreglo-enero-contador: el archivo es el que sale de la capa de hoy (%s)' % resumen)
        return 0
    os.makedirs(destino, exist_ok=True)
    with open(ruta, 'w', encoding='utf-8', newline='\n') as f:
        f.write(texto)
    print('arreglo-enero-contador: escrito %s (%s)' % (ARCHIVO, resumen))
    return 0


if __name__ == '__main__':
    sys.exit(main())
