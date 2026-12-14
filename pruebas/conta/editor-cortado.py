#!/usr/bin/env python3
# =====================================================================
# editor-cortado.py — un archivo .sql mandado COMO LO MANDA EL SQL EDITOR
# de Supabase, y la pantalla que deja de esperar a media corrida (C-F39,
# 14-dic-2026).
#
#   python3 -I pruebas/conta/editor-cortado.py <bd> <archivo.sql> [segundos]
#
# El SQL Editor manda TODO lo pegado en UNA sola petición (el protocolo
# simple de Postgres: un solo mensaje Query con todas las sentencias), y
# Postgres lo corre como una sola transacción. psql -1 -f, en cambio, manda
# sentencia a sentencia y lee la respuesta de cada una: no se parece en lo
# que importa aquí. Este script habla el protocolo a mano (sin bibliotecas:
# la conexión, la contraseña con SCRAM-SHA-256 y un solo Query), como
# editor_sql por TCP (PGHOST, 127.0.0.1; PGPORT, 5433; la contraseña en
# PGPASSWORD, editor_sql).
#
# Sin [segundos] espera hasta el final y dice CUÁNDO llegó cada cosa: si
# antes de la confirmación (el COMMIT del archivo, o el final) llegó algo
# —un aviso, una tabla, cualquier byte—, la corrida mandaba cosas a media
# corrida, y con la pantalla ya cerrada eso la tumba entera.
# Con [segundos], a esos segundos CIERRA la conexión de golpe, como el
# editor cuando deja de esperar (el 11-dic, a los 3 minutos: en el registro
# del servidor, «could not send data to client: Broken pipe», y no quedó
# nada guardado). Dice el número del proceso del servidor (pid) para que
# quien lo llama espere a que termine y mire si guardó su tabla
# (pruebas.cN_resultado) y qué dice el registro del servidor.
#
# Escribe una línea por cosa, para leer con grep:
#   PID <n>                         el proceso del servidor de esta corrida
#   LLEGA <s> <tipos>               a los <s> segundos llegó un trozo con
#                                   esos mensajes (N aviso, C fin de una
#                                   sentencia, T/D una tabla, E error, Z fin)
#   ANTES_DE_CONFIRMAR <n> <tipos>  mensajes que llegaron en trozos ANTES
#                                   del trozo que trae el COMMIT del archivo;
#                                   lo bueno es 0. Si el archivo no confirma
#                                   antes de su última tabla, dice SIN_COMMIT:
#                                   todo lo que manda llega antes de que se
#                                   guarde nada (la corrida de antes del
#                                   14-dic).
#   AVISO <texto>                   cada aviso (NOTICE/WARNING) que llegó
#   ERROR <texto>                   el error, si lo hubo
#   CORTE <s>                       cerró la conexión a los <s> segundos
#   FIN <s>                         la corrida terminó y llegó todo
# =====================================================================
import base64
import hashlib
import hmac
import os
import secrets
import socket
import struct
import sys
import time


def leer_exacto(s, n):
    b = b''
    while len(b) < n:
        p = s.recv(n - len(b))
        if not p:
            raise EOFError('la base cerró la conexión')
        b += p
    return b


def mensaje(s):
    t = leer_exacto(s, 1)
    (n,) = struct.unpack('!I', leer_exacto(s, 4))
    return t, leer_exacto(s, n - 4)


def mandar(s, tipo, cuerpo):
    s.sendall(tipo + struct.pack('!I', len(cuerpo) + 4) + cuerpo)


def campos(cuerpo):
    # los campos de un aviso o error: lo que importa es la severidad (V o S) y el texto (M)
    d = {}
    for parte in cuerpo.split(b'\0'):
        if parte:
            d[chr(parte[0])] = parte[1:].decode('utf-8', 'replace')
    return d


def conectar(bd):
    host = os.environ.get('PGHOST', '127.0.0.1')
    port = int(os.environ.get('PGPORT', '5433'))
    usuario = 'editor_sql'
    clave = os.environ.get('PGPASSWORD', 'editor_sql')
    s = socket.create_connection((host, port))
    params = b''.join(k + b'\0' + v + b'\0' for k, v in
                      [(b'user', usuario.encode()), (b'database', bd.encode()),
                       (b'application_name', b'editor-cortado')]) + b'\0'
    cuerpo = struct.pack('!I', 196608) + params
    s.sendall(struct.pack('!I', len(cuerpo) + 4) + cuerpo)
    pid = None
    nonce = base64.b64encode(secrets.token_bytes(18)).decode()
    primero = 'n=,r=' + nonce
    firma_servidor = None
    while True:
        t, c = mensaje(s)
        if t == b'R':
            (cod,) = struct.unpack('!I', c[:4])
            if cod == 0:
                continue
            if cod == 10:  # SASL: SCRAM-SHA-256
                ini = ('n,,' + primero).encode()
                mandar(s, b'p', b'SCRAM-SHA-256\0' + struct.pack('!I', len(ini)) + ini)
            elif cod == 11:  # el reto del servidor
                srv = c[4:].decode()
                a = dict(x.split('=', 1) for x in srv.split(','))
                sal = hashlib.pbkdf2_hmac('sha256', clave.encode(), base64.b64decode(a['s']), int(a['i']))
                ck = hmac.new(sal, b'Client Key', hashlib.sha256).digest()
                sk = hashlib.sha256(ck).digest()
                fin_sin_prueba = 'c=biws,r=' + a['r']
                auth = (primero + ',' + srv + ',' + fin_sin_prueba).encode()
                firma = hmac.new(sk, auth, hashlib.sha256).digest()
                prueba = bytes(x ^ y for x, y in zip(ck, firma))
                skey = hmac.new(sal, b'Server Key', hashlib.sha256).digest()
                firma_servidor = base64.b64encode(hmac.new(skey, auth, hashlib.sha256).digest()).decode()
                mandar(s, b'p', (fin_sin_prueba + ',p=' + base64.b64encode(prueba).decode()).encode())
            elif cod == 12:  # el servidor demuestra que conoce la clave
                if c[4:].decode() != 'v=' + firma_servidor:
                    raise SystemExit('la firma del servidor no cuadra')
            elif cod == 3:  # contraseña en claro (bancos viejos)
                mandar(s, b'p', clave.encode() + b'\0')
            else:
                raise SystemExit('autenticación no soportada: %d' % cod)
        elif t == b'K':
            pid = struct.unpack('!I', c[:4])[0]
        elif t == b'E':
            raise SystemExit('no entra: ' + campos(c).get('M', '?'))
        elif t == b'Z':
            return s, pid


def main():
    if len(sys.argv) < 3:
        print('uso: editor-cortado.py <bd> <archivo.sql> [segundos]', file=sys.stderr)
        sys.exit(64)
    bd, archivo = sys.argv[1], sys.argv[2]
    corte = float(sys.argv[3]) if len(sys.argv) > 3 else None
    sql = open(archivo, encoding='utf-8').read()
    s, pid = conectar(bd)
    print('PID', pid, flush=True)
    t0 = time.monotonic()
    mandar(s, b'Q', sql.encode('utf-8') + b'\0')
    s.settimeout(0.2)
    buf = b''
    confirmado = False   # ya llegó el trozo con el COMMIT del archivo
    antes = []           # los mensajes de los trozos que llegaron antes de ese
    fin = False
    while not fin:
        ahora = time.monotonic() - t0
        if corte is not None and ahora >= corte:
            # como el editor: la conexión se cierra de golpe, sin avisar a la base
            s.setsockopt(socket.SOL_SOCKET, socket.SO_LINGER, struct.pack('ii', 1, 0))
            s.close()
            print('CORTE %.1f' % ahora, flush=True)
            print('ANTES_DE_CONFIRMAR %d %s' % (len(antes), ''.join(sorted(set(antes)))), flush=True)
            return
        try:
            p = s.recv(65536)
        except socket.timeout:
            continue
        if not p:
            print('LA BASE CERRÓ %.1f' % ahora, flush=True)
            break
        buf += p
        tipos = []
        trae_commit = False
        while len(buf) >= 5:
            (n,) = struct.unpack('!I', buf[1:5])
            if len(buf) < n + 1:
                break
            t, c = buf[:1], buf[5:n + 1]
            buf = buf[n + 1:]
            tipos.append(t.decode())
            if t == b'C' and c.rstrip(b'\0') == b'COMMIT':
                trae_commit = True
            if t == b'N':
                f = campos(c)
                print('AVISO %s: %s' % (f.get('V', f.get('S', '?')), f.get('M', '')[:200]), flush=True)
            elif t == b'E':
                f = campos(c)
                print('ERROR %s: %s' % (f.get('C', '?'), f.get('M', '')[:300]), flush=True)
            elif t == b'Z':
                fin = True
        if tipos:
            if not confirmado and not trae_commit:
                antes.extend(tipos)
            confirmado = confirmado or trae_commit
            resumen = {}
            for x in tipos:
                resumen[x] = resumen.get(x, 0) + 1
            print('LLEGA %.1f %s%s' % (ahora, ' '.join('%s×%d' % kv for kv in resumen.items()),
                                      ' (con el COMMIT)' if trae_commit else ''), flush=True)
    if confirmado:
        print('ANTES_DE_CONFIRMAR %d %s' % (len(antes), ''.join(sorted(set(antes)))), flush=True)
    else:
        print('ANTES_DE_CONFIRMAR SIN_COMMIT %d %s' % (len(antes), ''.join(sorted(set(antes)))), flush=True)
    print('FIN %.1f' % (time.monotonic() - t0), flush=True)
    s.close()


if __name__ == '__main__':
    main()
