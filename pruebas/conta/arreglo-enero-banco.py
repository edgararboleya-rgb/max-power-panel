#!/usr/bin/env python3
# =====================================================================
# arreglo-enero-banco.py — hace el arreglo de producción del 2-ene-2027 (un
# Zelle, un ACH o un cheque no es el cargo de un recibo pagado con tarjeta, y
# el movimiento ya unido no se señala otra vez: C-F59):
#
#   docs/conta/arreglos/2027-01-02-zelle-y-recibo-de-tarjeta.sql
#
#   python3 pruebas/conta/arreglo-enero-banco.py              lo escribe
#   python3 pruebas/conta/arreglo-enero-banco.py --comprobar  no escribe nada:
#                                                             dice si el que
#                                                             hay es el que
#                                                             sale de las
#                                                             capas de hoy
#                                                             (sale 1 si no)
#   … --capas <carpeta> --destino <carpeta>                   (para las
#                                                             pruebas: lee las
#                                                             capas de otra
#                                                             carpeta, y
#                                                             escribe o
#                                                             compara en otra)
#   … --tabla-de-git                                          rehace la tabla
#                                                             de «antes»
#   (con una opción que no conoce no escribe nada: lo dice y sale 2)
#
# HECHO SOBRE arreglo-24dic.py (y, por él, sobre arreglo-23dic.py): de ellos
# usa lo que lee SQL, la tabla de «antes» y las funciones «por tramos»; los
# carga tal cual, no los copia. Lo que ahí se explica vale aquí: el archivo se
# genera y no se edita a mano; lo de ANTES (producción: las capas del commit
# 600568c, marca 2026122401, las que deja el arreglo del 24-dic) está en una
# tabla de huellas guardada, arreglo-enero-banco/antes-600568c.txt, para que
# dé lo mismo en un clon sin historia; cada función que cambia o es nueva va
# con sus permisos y su comentario, en el orden de las capas (c6, c17); la
# marca de cada capa se pone LO ÚLTIMO; y todo es UNA SOLA ORDEN, un bloque
# con un solo manejador de errores que dice en español qué pasó, empezando
# por «… NO se aplicó, no se tocó nada: …».
#
# LO QUE ES DISTINTO DEL 24-DIC
#
# 1. DOS CAPAS, NO TRES. Este arreglo no toca los puentes (c3): los pide como
#    están en producción (marca 2026122401) y los deja igual. Para que no se
#    cuele un cambio de c3 que este archivo no lleva, el guion guarda la
#    huella de la c3 de 600568c (arreglo-enero-banco/c3-600568c.txt) y se
#    para si la de hoy no dice lo mismo (sus funciones, con sus permisos y sus
#    comentarios, y lo demás que no es comentario).
#
# 2. LAS MARCAS. Espera las tres en 2026122401 y deja el banco y la Bandeja
#    en 2027010201. Encima de otra cosa se niega sin tocar nada.
#
# 3. CUENTA, SIN REGISTRAR NADA, LO QUE CAMBIA HOY (plantilla final.sql): los
#    pendientes que esperaban con «otro total» y no pueden ser de tarjeta se
#    miran otra vez con el motor nuevo dentro de un bloque que se deshace
#    siempre; solo queda la cuenta, que va en una fila «ok:». Lo guardado se
#    compara antes y después (foto.sql), como siempre.
#
# 4. NINGÚN CONTROL PASA A ROJO, en vez de «quedan como estaban»: lo que este
#    arreglo deja de señalar puede poner en verde un cuadre que estaba en
#    rojo.
#
# SE PARA, sin escribir nada, en los mismos casos que arreglo-24dic.py (una
# función que desaparece, o que cambia de cabecera o de permisos sin cambiar
# de cuerpo; una sentencia que no es de una función y nadie ha dicho si va;
# el archivo pasa de 640.000 bytes; una función de POR_TRAMOS que es nueva,
# no cambia o cambia tanto que no sale a cuenta), y además si la c3 de hoy no
# es la de 600568c.
#
# DESPUÉS DE CAMBIAR UNA CAPA: correr este guion, mirar el resumen que
# escribe y volver a probar el archivo en el banco de pruebas
# (pruebas/conta/README.md, «El archivo del 2-ene»): que deja el catálogo
# igual que pegar las capas enteras es algo que solo dice una base.
# =====================================================================
import importlib.util
import os
import re
import sys

sys.dont_write_bytecode = True
AQUI = os.path.dirname(os.path.abspath(__file__))
_espec = importlib.util.spec_from_file_location('arreglo_24dic', os.path.join(AQUI, 'arreglo-24dic.py'))
l24 = importlib.util.module_from_spec(_espec)
_espec.loader.exec_module(l24)
sql = l24.sql
Mal, md5, llano, corta8, una = sql.Mal, sql.md5, sql.llano, sql.corta8, sql.una

DOCS = sql.DOCS
CAPAS = [('c6', 'c6-banco.sql'), ('c17', 'c17-bandeja.sql')]
CAPA_QUIETA = ('c3', 'c3-puentes.sql')   # (la que este arreglo pide y no toca)
MARCAS = {c: sql.MARCAS[c] for c, _ in CAPAS}
PLANTILLAS = os.path.join(AQUI, 'arreglo-enero-banco')
COMMIT_ANTES = '600568c'
TABLA_ANTES = 'antes-%s.txt' % COMMIT_ANTES
QUIETA_ANTES = 'c3-%s.txt' % COMMIT_ANTES
MARCA_ANTES = '2026122401'
MARCA_HOY = '2027010201'
ARCHIVO = '2027-01-02-zelle-y-recibo-de-tarjeta.sql'
TOPE = 640000
BLOQUE = '$mx_e59_todo$'                 # el bloque entero
PIEZA = '$mx_e59$'                       # cada sentencia de las capas, dentro de él
CIERRA = '$mx_e59'                       # (con lo que este arreglo cierra sus cadenas: ninguna sentencia de las capas puede traerlo)

# Las funciones que van «por tramos»: las dos enormes en que cambian pocas líneas (el motor que casa y el control del banco). Las
# demás van enteras. Quitar una de aquí es llevarla entera (el archivo cabe igual; es para que pese menos).
POR_TRAMOS = [
    'fn_banco_casar_interno(text,date,uuid,boolean)',
    'fn_banco_control(text,text[])',
]
# Lo que cambió en las capas desde 600568c, no es de una función y el arreglo NO lleva tal cual: la capa, la huella corta de la
# sentencia de hoy y por qué no va. Hoy, nada. Si aparece una, el guion se para: hay que mirarla.
SABIDAS = [
]

CABECERA_TABLA = '''\
# antes-%(c)s.txt — lo que arreglo-enero-banco.py necesita saber de las capas c6-banco.sql y c17-bandeja.sql del commit %(c)s
# (lo que hay en producción antes del arreglo del 2-ene-2027: lo que deja el arreglo del 24-dic). Sale de ese commit con
#     python3 pruebas/conta/arreglo-enero-banco.py --tabla-de-git
# y no se edita a mano. Nada de aquí es un dato de nadie: son huellas (md5) del texto de las capas.
#   F|capa|firma de la función|huella de su cuerpo (la que calcula la base)|su cabecera|sus permisos|su comentario
#     (permisos: cuatro letras — con permisos de dueño de la base, y si la ejecutan anon, authenticated y service_role)
#   S|capa|huellas cortas de las sentencias que no son de una función (ocho por línea)
#   L|capa|firma|la huella corta de cada línea de su cuerpo, en orden (catorce por línea): de las que el archivo lleva por tramos
'''
CABECERA_QUIETA = '''\
# c3-%(c)s.txt — la huella de la capa c3-puentes.sql del commit %(c)s (sus funciones, con sus permisos y sus comentarios, y lo
# demás que no es comentario). El arreglo del 2-ene-2027 no toca los puentes: arreglo-enero-banco.py se para si la c3 de hoy no
# dice lo mismo. Sale de ese commit con --tabla-de-git y no se edita a mano.
'''

# arreglo-24dic.py y arreglo-23dic.py, cargados aquí para este guion (no son los de nadie más), leen y escriben con lo de este arreglo
sql.CAPAS = CAPAS + [CAPA_QUIETA]        # (capas_de_git: las dos que cambian y la que no)
sql.COMMIT_ANTES = COMMIT_ANTES
l24.CAPAS, l24.POR_TRAMOS, l24.COMMIT_ANTES, l24.TABLA_ANTES = CAPAS, POR_TRAMOS, COMMIT_ANTES, TABLA_ANTES
l24.PLANTILLAS, l24.PIEZA, l24.CABECERA_TABLA = PLANTILLAS, PIEZA, CABECERA_TABLA
leer = l24.leer


def huella_quieta(texto):
    """La huella de lo que una capa dice (sin sus comentarios sueltos): sus funciones y lo demás."""
    _, fns, otras = sql.leer_capa(texto)
    return md5('\n'.join(['%s|%s|%s|%s|%s' % (k, f['src'], f['cab'], f['acl'], f['com']) for k, f in sorted(fns.items())] + sorted(otras)))


def quieta_de(texto):
    return CABECERA_QUIETA % {'c': COMMIT_ANTES} + '%s = %s\n' % (CAPA_QUIETA[0], huella_quieta(texto))


def pieza(s):
    """Una sentencia de una capa, tal cual, como la ejecuta el bloque."""
    if CIERRA in s:
        raise Mal('una sentencia de las capas trae «%s», que es con lo que este arreglo cierra sus cadenas: %s' % (CIERRA, llano(s)[:120]))
    return '  execute %s\n%s\n%s;' % (PIEZA, s, PIEZA)


def construir(dir_capas):
    """Devuelve (el texto del archivo, resumen)."""
    antes_fns, antes_otras, antes_lineas = l24.leer_tabla(leer(TABLA_ANTES))
    # la capa que no se toca: la de hoy dice lo mismo que la de antes
    with open(os.path.join(dir_capas, CAPA_QUIETA[1]), encoding='utf-8') as fh:
        if quieta_de(fh.read()) != leer(QUIETA_ANTES):
            raise Mal('%s de hoy no es la de %s, y este arreglo no lleva nada de los puentes: o va otro arreglo para ellos, o se '
                      'pegan las capas enteras' % (CAPA_QUIETA[1], COMMIT_ANTES))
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
        sabidas = {h8 for c, h8, _ in SABIDAS if c == capa}
        for clase, _, s in orden[capa]:
            if clase == 'OTRA' and corta8(s) not in antes_otras[capa] and corta8(s) not in sabidas:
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
            llama |= l24.llamadas(l24.cuerpo_de(s)[1])
            donde += ['', "  v_paso := '%s';" % firma]
            n_lineas = ''
            if firma in POR_TRAMOS:
                texto, copiadas, cuantas = l24.tramos(firma, s, antes_lineas[firma])
                if CIERRA in s or texto.count(CIERRA) != texto.count(PIEZA):
                    raise Mal('%s: trae «%s», que es con lo que este arreglo cierra sus cadenas' % (firma, CIERRA))
                n_lineas = str(len(antes_lineas[firma]))
                donde += ['  -- (por tramos: de sus %d líneas, %d son las que ya están en la base; aquí van las otras)' % (cuantas, copiadas),
                          '  if (%s) is distinct from \'%s\' then' % (l24.HUELLA % firma, fn['src']),
                          '    v_l := %s;' % (l24.LINEAS % firma), texto, '  end if;']
                por_tramos.append(firma)
            else:
                donde.append(pieza(s))
                de_la_capa.append(s)
            filas.append("    array['%s', '%s', '%s', '%s', '%s', '%s', '%s']" % (
                firma, antes_fns[capa][firma]['src'] if firma in antes_fns[capa] else '-', fn['src'], capa, fn['acl'], l24.config_de(s), n_lineas))
        if MARCAS[capa] not in vistas:
            raise Mal('%s: su marca (%s) no cambia desde %s, y la plantilla la pone al final' % (f, MARCAS[capa], COMMIT_ANTES))
        s = una(orden[capa], 'create or replace function public.' + MARCAS[capa][:-1])
        if not re.search(r'\b%s\b' % MARCA_HOY, s):
            raise Mal('la marca de %s no es %s: las plantillas están hechas para esa marca' % (capa, MARCA_HOY))
        bloques[capa] = '\n'.join(out).strip('\n') + '\n'
    nombres = {k.split('(')[0] for k in van}
    debajo = sorted(llama - nombres)
    mas = {
        '@@ESPERADO@@': ',\n'.join(filas), '@@COMENTARIOS@@': ',\n'.join(coms), '@@MARCAS@@': '\n'.join(marcas).strip('\n') + '\n',
        '@@FOTO@@': leer('foto.sql').rstrip('\n'),
        '@@DEBAJO@@': (',\n' + ' ' * 29).join(', '.join("'%s'" % x for x in debajo[i:i + 5]) for i in range(0, len(debajo), 5))}

    def poner(t):
        for marca, valor in mas.items():
            t = t.replace(marca, valor)
        return t
    partes = [leer('cabecera.sql'), poner(leer('antes.sql')), leer('banco.sql'), bloques['c6'], leer('bandeja.sql'), bloques['c17'],
              poner(leer('final.sql'))]
    texto = '\n'.join(p.strip('\n') + '\n' for p in partes)
    if '@@' in texto:
        raise Mal('quedó una marca @@ sin sustituir')
    if MARCA_ANTES not in leer('antes.sql') or MARCA_HOY not in leer('antes.sql') or MARCA_HOY not in leer('final.sql'):
        raise Mal('las plantillas no nombran las marcas %s y %s: están hechas para otras' % (MARCA_ANTES, MARCA_HOY))
    una_sola_orden(texto, de_la_capa, {k: (una_fn(orden, k), antes_lineas[k]) for k in por_tramos})
    tam = len(texto.encode('utf-8'))
    if tam >= TOPE:
        raise Mal('el archivo pesa %d bytes y el tope es %d: hay que llevar por tramos alguna función más (POR_TRAMOS)' % (tam, TOPE))
    cuantas = {capa: sum(1 for k in hoy[capa] if k in van) for capa, _ in CAPAS}
    resumen = ('funciones: c6 %d, c17 %d, en total %d (%d nuevas; por tramos, %d); %d bytes de %d; md5 %s' % (
        cuantas['c6'], cuantas['c17'], len(van), len(nuevas), len(por_tramos), tam, TOPE, md5(texto)))
    return texto, resumen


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
        l24.rehacer(m.group(1), m.group(2) + ';', s, antes)
        vistas.append(m.group(1))
        i += m.group(2).count(PIEZA) // 2
    if sorted(vistas) != sorted(por_tramos):
        raise Mal('no encuentro en el archivo alguna función de las que van por tramos')
    tal_cual = [x[1:-1] for x in enteras if x.startswith('\n') and x.endswith('\n') and x[1:-1] in de_la_capa]
    if len(tal_cual) != len(de_la_capa) or len(enteras) != len(tal_cual) + i:
        raise Mal('alguna pieza no es, letra por letra, una sentencia de su capa, o falta alguna')


def de_git():
    """({capa: texto} de las dos que cambian, el texto de la que no) del commit de antes; (None, None) si este clon no lo tiene."""
    try:
        textos = sql.capas_de_git()
    except OSError:
        textos = None
    if textos is None:
        return None, None
    return {c: textos[c] for c, _ in CAPAS}, textos[CAPA_QUIETA[0]]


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
            print('arreglo-enero-banco: no conozco «%s». Sin opciones escribe el archivo; --comprobar dice si el que hay es el que sale de '
                  'las capas (y no escribe nada); --capas <dir> y --destino <dir> cambian de dónde lee y dónde escribe; '
                  '--tabla-de-git rehace la tabla de antes.' % args[i])
            return 2
    if '--capas' in args:
        dir_capas = os.path.abspath(args[args.index('--capas') + 1])
    if '--destino' in args:
        destino = os.path.abspath(args[args.index('--destino') + 1])
    try:
        capas, quieta = de_git()
        if '--tabla-de-git' in args:
            if capas is None:
                raise Mal('este clon no tiene el commit %s: la tabla no se puede rehacer aquí' % COMMIT_ANTES)
            os.makedirs(PLANTILLAS, exist_ok=True)
            with open(os.path.join(PLANTILLAS, TABLA_ANTES), 'w', encoding='utf-8', newline='\n') as f:
                f.write(l24.tabla_de(capas))
            with open(os.path.join(PLANTILLAS, QUIETA_ANTES), 'w', encoding='utf-8', newline='\n') as f:
                f.write(quieta_de(quieta))
            print('arreglo-enero-banco: escritas arreglo-enero-banco/%s y %s desde el commit %s' % (TABLA_ANTES, QUIETA_ANTES, COMMIT_ANTES))
            return 0
        texto, resumen = construir(dir_capas)
        if capas is None:
            tabla = 'la tabla de antes no se pudo cotejar con git (este clon no tiene el commit %s)' % COMMIT_ANTES
        elif l24.tabla_de(capas) == leer(TABLA_ANTES) and quieta_de(quieta) == leer(QUIETA_ANTES):
            tabla = 'la tabla de antes es la que sale del commit %s' % COMMIT_ANTES
        else:
            raise Mal('arreglo-enero-banco/%s o %s NO es la que sale del commit %s: se rehace con --tabla-de-git'
                      % (TABLA_ANTES, QUIETA_ANTES, COMMIT_ANTES))
    except Mal as e:
        print('arreglo-enero-banco: NO se puede: %s' % e)
        return 1
    ruta = os.path.join(destino, ARCHIVO)
    if '--comprobar' in args:
        hay = None
        if os.path.exists(ruta):
            with open(ruta, encoding='utf-8', newline='') as f:
                hay = f.read()
        if hay != texto:
            print('arreglo-enero-banco: el archivo que hay NO es el que sale de las capas de hoy (%s%s): se rehace con python3 '
                  'pruebas/conta/arreglo-enero-banco.py, y se vuelve a probar' % (ARCHIVO, ' no está' if hay is None else ''))
            return 1
        print('arreglo-enero-banco: el archivo es el que sale de las capas de hoy (%s; %s)' % (resumen, tabla))
        return 0
    os.makedirs(destino, exist_ok=True)
    with open(ruta, 'w', encoding='utf-8', newline='\n') as f:
        f.write(texto)
    print('arreglo-enero-banco: escrito %s (%s; %s)' % (ARCHIVO, resumen, tabla))
    return 0


if __name__ == '__main__':
    sys.exit(main())
