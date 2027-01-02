#!/usr/bin/env python3
# =====================================================================
# arreglo-2ene-parte.py — hace el arreglo de producción del 2-ene-2027 (un
# cargo que es parte de la empresa y parte de Edgar: C-F64):
#
#   docs/conta/arreglos/2027-01-02-parte-empresa-parte-tuya.sql
#
#   python3 pruebas/conta/arreglo-2ene-parte.py              lo escribe
#   python3 pruebas/conta/arreglo-2ene-parte.py --comprobar  no escribe nada:
#                                          dice si el que hay es el que sale
#                                          de la capa de hoy (sale 1 si no)
#   … --capas <carpeta> --destino <carpeta>   (para las pruebas)
#   … --tabla-de-git                       rehace la tabla de «antes»
#   (con una opción que no conoce no escribe nada: lo dice y sale 2)
#
# HECHO SOBRE arreglo-24dic.py (y, por él, sobre arreglo-23dic.py): usa lo que
# lee SQL y la tabla de huellas de antes; lo carga tal cual, no lo copia. Lo
# que ahí se explica vale aquí: el archivo se genera y no se edita a mano; lo
# de ANTES (producción: la capa del commit 6a01f5c, marca 2026122401) está en
# una tabla de huellas guardada, arreglo-2ene-parte/antes-6a01f5c.txt; la marca
# se pone LO ÚLTIMO; y todo es UNA SOLA ORDEN con un solo manejador de errores.
#
# LO QUE ES DISTINTO: solo cambia la Bandeja (c17); c3 y c6 tienen que seguir
# en 2026122401. Las funciones van enteras (ninguna «por tramos»: caben). Y
# lleva una cosa que no es una función: la lista de lo que se puede recordar
# (bandeja_memoria_accion), sacada de la misma capa.
#
# SE PARA, sin escribir nada, si una función desaparece, cambia de cabecera o
# de permisos sin cambiar de cuerpo, o es SECURITY DEFINER o de anon; si cambió
# una sentencia que no es de una función y nadie ha dicho si va (SABIDAS); o si
# el archivo pasa de 640.000 bytes.
#
# DESPUÉS DE CAMBIAR LA CAPA: correr este guion y volver a probar el archivo en
# el banco (pruebas/conta/arreglo-2ene-parte.sh).
# =====================================================================
import importlib.util
import os
import re
import sys

sys.dont_write_bytecode = True
AQUI = os.path.dirname(os.path.abspath(__file__))
_espec = importlib.util.spec_from_file_location('arreglo_24dic', os.path.join(AQUI, 'arreglo-24dic.py'))
g = importlib.util.module_from_spec(_espec)
_espec.loader.exec_module(g)
sql = g.sql
Mal, md5, llano, corta8, una = sql.Mal, sql.md5, sql.llano, sql.corta8, sql.una

NOMBRE = 'arreglo-2ene-parte'
PLANTILLAS = os.path.join(AQUI, NOMBRE)
COMMIT_ANTES = '6a01f5c'
TABLA_ANTES = 'antes-%s.txt' % COMMIT_ANTES
MARCA_HOY = '2027010201'
ARCHIVO = '2027-01-02-parte-empresa-parte-tuya.sql'
CAPA, CAPA_SQL = 'c17', 'c17-bandeja.sql'
VERSION = 'fn_bandeja_version()'
TOPE = 640000
BLOQUE = '$mx_l02_todo$'                 # el bloque entero
PIEZA = '$mx_l02$'                       # cada sentencia de la capa, dentro de él
# (lo que usan las funciones que se toman de los otros dos guiones)
sql.COMMIT_ANTES = g.COMMIT_ANTES = COMMIT_ANTES
sql.CAPAS = g.CAPAS = [(CAPA, CAPA_SQL)]
g.PLANTILLAS, g.TABLA_ANTES, g.POR_TRAMOS, g.PIEZA, g.BLOQUE = PLANTILLAS, TABLA_ANTES, [], PIEZA, BLOQUE
g.CABECERA_TABLA = '''\
# antes-%(c)s.txt — lo que arreglo-2ene-parte.py necesita saber de la capa c17-bandeja.sql del commit %(c)s (lo que hay en producción
# antes del arreglo del 2-ene-2027: lo que deja el del 24-dic). Sale de ese commit con
#     python3 pruebas/conta/arreglo-2ene-parte.py --tabla-de-git
# y no se edita a mano. Nada de aquí es un dato de nadie: son huellas (md5) del texto de la capa.
#   F|capa|firma de la función|huella de su cuerpo (la que calcula la base)|su cabecera|sus permisos|su comentario
#     (permisos: cuatro letras — con permisos de dueño de la base, y si la ejecutan anon, authenticated y service_role)
#   S|capa|huellas cortas de las sentencias que no son de una función (ocho por línea)
'''
# Lo que cambió en la capa desde 6a01f5c, no es de una función y el arreglo NO lleva tal cual: la huella corta de la sentencia de hoy y
# por qué no va. Si una cambia, su huella deja de estar aquí y el guion se para: hay que mirarla.
SABIDAS = [
    ('993f1fc6', 'el «create table if not exists» de lo recordado: la tabla ya está; su lista nueva la pone la pieza de abajo'),
    ('97516caf', 'el bloque que pone al día las tablas de una base de antes: de él, el archivo lleva lo de la lista'),
]


def leer(n):
    with open(os.path.join(PLANTILLAS, n), encoding='utf-8') as f:
        return f.read()


def pieza(s):
    """Una sentencia de la capa, tal cual, como la ejecuta el bloque."""
    if '$mx_l02' in s:
        raise Mal('una sentencia de la capa trae «$mx_l02», que es con lo que este arreglo cierra sus cadenas: %s' % llano(s)[:120])
    return '  execute %s\n%s\n%s;' % (PIEZA, s, PIEZA)


def la_lista(texto):
    """De la capa: las dos órdenes que cambian la lista de lo que se recuerda, y las acciones que admite (en el «create table», igual)."""
    m = re.findall(r'\n( +alter table public\.bandeja_memoria drop constraint bandeja_memoria_accion;\n'
                   r' +alter table public\.bandeja_memoria add constraint bandeja_memoria_accion\n +check \((.*?)\);)\n', texto, re.S)
    c = re.findall(r'\n  constraint bandeja_memoria_accion check \((.*?)\),\n', texto, re.S)
    if len(m) != 1 or len(c) != 1:
        raise Mal('no encuentro en la capa la lista de lo que se recuerda (bandeja_memoria_accion)')
    a, b = [sorted(re.findall(r"'([a-z_]+)'", x)) for x in (m[0][1], c[0])]
    if a != b or 'compartido' not in a or len(set(a)) != len(a):
        raise Mal('la lista de lo que se recuerda no es la misma en el «create table» y en el «alter table» de la capa')
    return m[0][0], a


def construir(dir_capas):
    """Devuelve (el texto del archivo, resumen)."""
    antes_fns, antes_otras, _ = g.leer_tabla(leer(TABLA_ANTES))
    with open(os.path.join(dir_capas, CAPA_SQL), encoding='utf-8') as fh:
        capa = fh.read()
    orden, hoy, _ = sql.leer_capa(capa)
    a = antes_fns[CAPA]
    fuera = [k for k in a if k not in hoy]
    if fuera:
        raise Mal('hay funciones de %s que hoy no están (%s); el arreglo no borra nada' % (COMMIT_ANTES, ', '.join(fuera)))
    van, nuevas = set(), []
    for k, h in hoy.items():
        if k not in a:
            nuevas.append(k)
            van.add(k)
        elif h['src'] != a[k]['src']:
            van.add(k)
        elif (h['cab'], h['acl'], h['com']) != (a[k]['cab'], a[k]['acl'], a[k]['com']):
            raise Mal('%s cambia de cabecera, de permisos o de comentario sin cambiar de cuerpo: el arreglo no sabría llevarla' % k)
        if k in van and h['acl'][:2] != '00':
            raise Mal('%s: con permisos de dueño de la base (SECURITY DEFINER), o para quien no tiene sesión' % k)
    lista, acciones = la_lista(capa)
    sabidas = {h8 for h8, _ in SABIDAS}
    for clase, _, s in orden:
        if clase == 'OTRA' and corta8(s) not in antes_otras[CAPA] and corta8(s) not in sabidas:
            raise Mal('esta sentencia no estaba así en %s, no es de una función y el arreglo no la lleva. Hay que decidir si la necesita o no '
                      '(y apuntarla en SABIDAS con su huella %s y su porqué):\n    %s' % (COMMIT_ANTES, corta8(s), llano(s)[:300]))
    out, marca, filas, coms, de_la_capa, vistas, llama = [], [], [], [], [], set(), set()
    for clase, firma, s in orden:
        if clase == 'OTRA' or firma not in van:
            continue
        donde = marca if firma == VERSION else out
        fn = hoy[firma]
        if clase == 'FN':
            vistas.add(firma)
            llama |= g.llamadas(g.cuerpo_de(s)[1])
            donde += ['', "  v_paso := '%s';" % firma]
            filas.append("    array['%s', '%s', '%s', '%s', '%s']" % (firma, a[firma]['src'] if firma in a else '-', fn['src'], fn['acl'], g.config_de(s)))
        elif firma not in vistas:
            raise Mal('un permiso o un comentario de %s va antes de su definición' % firma)
        elif clase == 'COM':
            coms.append("    array['%s', '%s']" % (firma, fn['txt']))
        donde.append(pieza(s))
        de_la_capa.append(s)
    if VERSION not in vistas or not re.search(r'\b%s\b' % MARCA_HOY, una(orden, 'create or replace function public.' + VERSION[:-1])):
        raise Mal('la marca de la capa no es %s: las plantillas están hechas para esa marca' % MARCA_HOY)
    debajo = sorted(llama - {k.split('(')[0] for k in van})
    mas = {'@@ESPERADO@@': ',\n'.join(filas), '@@COMENTARIOS@@': ',\n'.join(coms), '@@MARCAS@@': '\n'.join(marca).strip('\n') + '\n',
           '@@FOTO@@': leer('foto.sql').rstrip('\n'), '@@LISTA@@': lista, '@@ACCIONES@@': ', '.join("'%s'" % x for x in acciones),
           '@@DEBAJO@@': (',\n' + ' ' * 29).join(', '.join("'%s'" % x for x in debajo[i:i + 5]) for i in range(0, len(debajo), 5))}

    def poner(t):
        for k, v in mas.items():
            t = t.replace(k, v)
        return t
    texto = '\n'.join(p.strip('\n') + '\n' for p in
                      [leer('cabecera.sql'), poner(leer('antes.sql')), '\n'.join(out).strip('\n'), poner(leer('final.sql'))])
    if '@@' in texto:
        raise Mal('quedó una marca @@ sin sustituir')
    una_sola_orden(texto, de_la_capa)
    tam = len(texto.encode('utf-8'))
    if tam >= TOPE:
        raise Mal('el archivo pesa %d bytes y el tope es %d: hay que partirlo' % (tam, TOPE))
    return texto, 'funciones: %d (%d nuevas); %d bytes de %d; md5 %s' % (len(van), len(nuevas), tam, TOPE, md5(texto))


def una_sola_orden(texto, de_la_capa):
    """Se para si el archivo no es una sola orden (el bloque) y, en la línea en que cierra, la consulta de las filas entre paréntesis (así,
    cortado por cualquier sitio, no se ejecuta a medias); o si alguna pieza no es, letra por letra, la de la capa."""
    ss = sql.sentencias(texto)
    cuerpo = texto.split(BLOQUE)[1] if texto.count(BLOQUE) == 2 else ''
    if not (len(ss) == 2 and ss[0].startswith('do %s\n' % BLOQUE) and ss[0].endswith('\nend %s;' % BLOQUE)
            and ss[1].startswith('(select ') and ss[1].endswith(');') and '\n' not in ss[1]
            and texto.endswith('\nend %s; %s\n' % (BLOQUE, ss[1]))):
        raise Mal('no quedó como una sola orden y, en su última línea, la consulta de las filas')
    if '\r' in texto or '\t' in texto:
        raise Mal('lleva un tabulador o un retorno de carro')
    enteras = [t[len(PIEZA):-len(PIEZA)] for clase, t in sql.trozos(cuerpo) if clase == 's' and t.startswith(PIEZA)]
    if cuerpo.count(PIEZA) != 2 * len(enteras) or [x[1:-1] for x in enteras] != de_la_capa_en_orden(enteras, de_la_capa):
        raise Mal('alguna pieza no es, letra por letra, una sentencia de la capa, o falta alguna')


def de_la_capa_en_orden(enteras, de_la_capa):
    """Las sentencias de la capa en el orden del archivo: el suyo, con las de la marca al final."""
    de_marca = [s for s in de_la_capa if 'fn_bandeja_version()' in llano(s)[:120]]
    return [s for s in de_la_capa if s not in de_marca] + de_marca


def main():
    args = sys.argv[1:]
    dir_capas, destino, i = sql.DOCS, os.path.join(sql.DOCS, 'arreglos'), 0
    while i < len(args):
        if args[i] in ('--capas', '--destino') and i + 1 < len(args):
            i += 2
        elif args[i] in ('--comprobar', '--tabla-de-git'):
            i += 1
        else:
            print('%s: no conozco «%s». Sin opciones escribe el archivo; --comprobar dice si el que hay es el que sale de la capa (y no escribe '
                  'nada); --capas <dir> y --destino <dir> cambian de dónde lee y dónde escribe; --tabla-de-git rehace la tabla de antes.' % (NOMBRE, args[i]))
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
                f.write(g.tabla_de(de_git))
            print('%s: escrita %s/%s desde el commit %s' % (NOMBRE, NOMBRE, TABLA_ANTES, COMMIT_ANTES))
            return 0
        texto, resumen = construir(dir_capas)
        if de_git is None:
            tabla = 'la tabla de antes no se pudo cotejar con git (este clon no tiene el commit %s)' % COMMIT_ANTES
        elif g.tabla_de(de_git) == leer(TABLA_ANTES):
            tabla = 'la tabla de antes es la que sale del commit %s' % COMMIT_ANTES
        else:
            raise Mal('%s/%s NO es la que sale del commit %s: se rehace con --tabla-de-git' % (NOMBRE, TABLA_ANTES, COMMIT_ANTES))
    except Mal as e:
        print('%s: NO se puede: %s' % (NOMBRE, e))
        return 1
    ruta = os.path.join(destino, ARCHIVO)
    if '--comprobar' in args:
        hay = None
        if os.path.exists(ruta):
            with open(ruta, encoding='utf-8', newline='') as f:
                hay = f.read()
        if hay != texto:
            print('%s: el archivo que hay NO es el que sale de la capa de hoy (%s%s): se rehace con python3 pruebas/conta/%s.py, y se vuelve a '
                  'probar' % (NOMBRE, ARCHIVO, ' no está' if hay is None else '', NOMBRE))
            return 1
        print('%s: el archivo es el que sale de la capa de hoy (%s; %s)' % (NOMBRE, resumen, tabla))
        return 0
    os.makedirs(destino, exist_ok=True)
    with open(ruta, 'w', encoding='utf-8', newline='\n') as f:
        f.write(texto)
    print('%s: escrito %s (%s; %s)' % (NOMBRE, ARCHIVO, resumen, tabla))
    return 0


if __name__ == '__main__':
    sys.exit(main())
