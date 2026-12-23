"""Rehace la llave de un almacén DE PRUEBA para que abrirlo no cueste medio
segundo cada vez (restic lo hace lento a propósito, contra quien adivina
contraseñas). Solo para pruebas con miles de corridas.
Uso: RESTIC_PASSWORD=... llave-ligera.py CARPETA_DEL_ALMACEN"""
import base64, glob, hashlib, json, os, sys
from cryptography.hazmat.primitives.ciphers import Cipher, algorithms, modes
from cryptography.hazmat.primitives.poly1305 import Poly1305


def partes(k, N, r, p, sal):
    d = hashlib.scrypt(k, salt=sal, n=N, r=r, p=p, dklen=64, maxmem=2**30)
    return d[:32], d[32:48], d[48:]


def firma(mk, mr, iv, c):
    e = Cipher(algorithms.AES(mk), modes.ECB()).encryptor()
    return Poly1305.generate_tag(mr + e.update(iv), c)


def cifra(ek, iv, x):
    return Cipher(algorithms.AES(ek), modes.CTR(iv)).encryptor().update(x)


clave = os.environ["RESTIC_PASSWORD"].encode()
vieja, = glob.glob(sys.argv[1] + "/keys/*")
j = json.load(open(vieja))
b = base64.b64decode(j["data"]); iv, c, t = b[:16], b[16:-16], b[-16:]
ek, mk, mr = partes(clave, j["N"], j["r"], j["p"], base64.b64decode(j["salt"]))
assert firma(mk, mr, iv, c) == t
sal, iv2 = os.urandom(64), os.urandom(16)
abierta = cifra(ek, iv, c)
ek, mk, mr = partes(clave, 2, 8, 1, sal)
c2 = cifra(ek, iv2, abierta)
j.update(N=2, r=8, p=1, salt=base64.b64encode(sal).decode(), data=base64.b64encode(iv2 + c2 + firma(mk, mr, iv2, c2)).decode())
x = json.dumps(j).encode()
os.chmod(vieja, 0o600); os.remove(vieja)
open(f"{sys.argv[1]}/keys/{hashlib.sha256(x).hexdigest()}", "wb").write(x)
