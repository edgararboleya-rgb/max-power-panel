"""versiones.py — mira y baja lo que hay en el bucket del almacén, también lo escondido y lo tapado.
  prueba SALIDA              ¿se ve lo escondido y se puede traer? Apunta en SALIDA con qué lo probó; si no, sale con 3.
  escondido DESDE LEIDAS     cuántas copias, listas, llaves o "config" subidos después de DESDE (en segundos)
                             están escondidos o tapados, o a la vista sin estar en LEIDAS. Sale con 3 si "prueba" no va.
  abren CARPETA              las llaves y los "config" que se subieron primero, en CARPETA y en ese orden
                             (llaves.txt y configs.txt).
  firmados QUE ALMACEN CARPETA HORA vistas|todas|una YA SALIDA
                             las copias (snapshots/, o snapshots/NUMERO) o los índices (index/) de verdad: los que se
                             llaman como la huella de lo que llevan dentro, van firmados con la contraseña de ALMACEN
                             y son un archivo entero de restic, no un pedazo sacado de un bulto (va firmado igual).
                             Los que se veían a esa HORA, todos, o uno y basta; sin los de la lista YA. Apunta en SALIDA
                             "nombre cuándo se subió 1|0 (si se veía a esa HORA)", y en SALIDA.nombres cuántos nombres miró.
  abre ALMACEN CARPETA       descifra los índices de ALMACEN que lee, uno por línea; lo que no es un índice, fuera.
  vistos HORA SALIDA         de los nombres que lee, los que se veían a esa hora.
  trae CARPETA               baja los bultos que lee ("nombre bytes").
  lista PREFIJO...           todo lo que hay, en JSON (para las pruebas, y para quien ayude): n, su nombre; id, el número que le
                             puso Backblaze; hora en que se subió; bytes; borra, si lo que se subió es esconderlo; ultima.
Un prefijo que acaba en "/" es una carpeta de restic; si no, el nombre de un solo archivo.

Lo usan el rescate, las casillas y la prueba de que se ve lo escondido. No lo hace rclone porque él elige por
el nombre, y el nombre lo pone quien sube: aquí cada cosa se pide por el número que le puso Backblaze. Lo que no
se llama como lo que hace restic se salta sin mirarlo, y la lista nunca sigue desde un nombre ajeno: con uno de
1024 letras, el más largo que cabe, Backblaze no deja seguir.

Da igual cuánta basura haya: la lista se lee página a página sin guardarla, cada archivo se comprueba
mientras llega (su huella y, en copias e índices, la firma y cómo empieza) y al disco solo llega lo bueno. Nada que pese más
de lo que puede pesar se baja, y nunca hay más de JUNTOS bytes a medio bajar.

Sale con 1 si no se pudo mirar, con 28 si se llenó el disco y con 4 si Backblaze corta por el límite de gasto. Lo que
no se dejó bajar no para a lo demás: queda apuntado en el archivo NO_VINIERON. Cada CADA segundos dice por dónde va.
La dirección y la llave vienen de comun.sh (COPIAS_...). Solo lee.
"""
import base64, collections, concurrent.futures, contextlib, datetime, errno, functools, hashlib, hmac, html, http.client, itertools, json, os, re, ssl
import subprocess, sys, threading, time, urllib.parse, urllib.request

HEX = "0123456789abcdef"
SUELTOS = ("config", "prueba-de-borrado.txt")
CARPETA = re.compile(r"(keys|snapshots|index|locks|data/[0-9a-f]{2})/\Z")
NOMBRE = re.compile(r"(?:(?:keys|snapshots|index|locks|data/[0-9a-f]{2})/[0-9a-f]{64}|config|prueba-de-borrado\.txt)\Z")
NUMERO = re.compile(r"[A-Za-z0-9][A-Za-z0-9._-]{0,199}\Z")
PAGINA, CADA = os.environ.get("VERSIONES_PAGINA", "1000"), float(os.environ.get("VERSIONES_CADA", "15"))   # solo las pruebas los cambian
PUNTO, REGION, CUBO = os.environ["COPIAS_PUNTO"].rstrip("/"), os.environ["COPIAS_REGION"], os.environ["COPIAS_BUCKET"]
LLAVE, SECRETA = os.environ["COPIAS_LLAVE_ID"], os.environ["COPIAS_LLAVE_SECRETA"]
# Lo más que puede pesar cada cosa, con mucho margen: una copia, una llave o un candado son unos 500 bytes, y restic parte
# los índices antes de los 10 MB. Lo que pese más no es suyo y no se baja.
CHICO, INDICE = 10_000, 40_000_000
JUNTOS = 128_000_000


class Falla(Exception): pass
class Llena(Falla): pass
class Tope(Falla): pass
class Cerrado(Falla): pass   # lo cerró con su propia llave quien lo subió: no es de restic, y no se dejará bajar nunca


HILOS = concurrent.futures.ThreadPoolExecutor(32)
hilo, sitio, ocupado, avance, nombres_vistos = threading.local(), threading.Condition(), [0], [None], [0]


def reloj():
    while True:
        time.sleep(CADA)
        if avance[0]: print(time.strftime("%H:%M:%S", time.gmtime()), "", avance[0](), flush=True)


def a_la_vez(f, cosas, hilos=HILOS):
    """f de cada cosa, muchas a la vez, en orden, y sin tener nunca muchas esperando."""
    espera = collections.deque()
    try:
        for c in cosas:
            espera.append(hilos.submit(f, c))
            if len(espera) > 128: yield espera.popleft().result()
        while espera: yield espera.popleft().result()
    finally:
        for e in espera: e.cancel()


@functools.lru_cache(4)
def clave_del_dia(dia):
    k = ("AWS4" + SECRETA).encode()
    for parte in (dia, REGION, "s3", "aws4_request"): k = hmac.new(k, parte.encode(), hashlib.sha256).digest()
    return k


def firmada(camino, consulta):
    """La petición, firmada como pide S3 (AWS Signature Version 4)."""
    ahora = datetime.datetime.now(datetime.timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    escapa = lambda x, deja="": urllib.parse.quote(x, safe=deja, errors="surrogateescape")
    camino = escapa(f"/{CUBO}/{camino}" if camino else f"/{CUBO}", "/")
    consulta = "&".join(f"{escapa(k)}={escapa(v)}" for k, v in sorted(consulta.items()))
    cab = {"host": urllib.parse.urlsplit(PUNTO).netloc, "x-amz-content-sha256": hashlib.sha256(b"").hexdigest(), "x-amz-date": ahora}
    nombres = ";".join(cab)
    pide = "\n".join(["GET", camino, consulta, *(f"{k}:{v}" for k, v in cab.items()), "", nombres, cab["x-amz-content-sha256"]])
    ambito = f"{ahora[:8]}/{REGION}/s3/aws4_request"
    firma = hmac.new(clave_del_dia(ahora[:8]), f"AWS4-HMAC-SHA256\n{ahora}\n{ambito}\n{hashlib.sha256(pide.encode()).hexdigest()}".encode(), hashlib.sha256).hexdigest()
    cab["Authorization"] = f"AWS4-HMAC-SHA256 Credential={LLAVE}/{ambito}, SignedHeaders={nombres}, Signature={firma}"
    return f"{camino}?{consulta}", cab


def conecta():
    """Una conexión con el bucket, que cada hilo reutiliza. El certificado se comprueba siempre."""
    u = urllib.parse.urlsplit(PUNTO); clase = http.client.HTTPSConnection if u.scheme == "https" else http.client.HTTPConnection
    por = urllib.request.getproxies().get(u.scheme)
    if not por or urllib.request.proxy_bypass(u.hostname): return clase(u.hostname, u.port, timeout=60)
    p = urllib.parse.urlsplit(por); c = clase(p.hostname, p.port, timeout=60); c.set_tunnel(u.hostname, u.port); return c


def pedir(que, camino, consulta, recibe=lambda r: r.read()):
    """Lo que recibe saca de la respuesta del bucket. Si se corta, lo pide otra vez."""
    for vez in range(5):
        if vez: time.sleep(2 ** vez / 2)
        try:
            for usada in (getattr(hilo, "c", None), None):   # una conexión ya usada puede estar cerrada: entonces, otra nueva
                if not usada: hilo.c = conecta()
                try: ruta, cab = firmada(camino, consulta); hilo.c.request("GET", ruta, headers=cab); r = hilo.c.getresponse(); break
                except (http.client.HTTPException, OSError):
                    if not usada: raise
            if r.status == 200: return recibe(r)
            cuerpo = r.read(4096); codigo = re.search(rb"<Code>(\w+)</Code>", cuerpo); hilo.c = None
            if b"cap exceeded" in cuerpo.lower(): raise Tope(f"{que}: Backblaze corto por el limite de gasto de la cuenta")
            porque = f"contesto {r.status} {codigo[1].decode() if codigo else ''}".strip()
            if r.status == 400 and codigo and codigo[1] == b"InvalidRequest" and "versionId" in consulta: raise Cerrado(f"{que}: {porque}")
            if r.status < 500 and r.status not in (408, 429): break
        except (Llena, Tope, Cerrado): hilo.c = None; raise
        except Exception as e:   # sin internet, tiempo agotado, respuesta cortada...
            hilo.c = None; porque = str(e) if isinstance(e, Falla) else str(getattr(e, "strerror", "") or type(e).__name__)
    raise Falla(f"{que}: {porque}")


def pagina(prefijo, desde, id_desde):
    """Una página de la lista de versiones; el último nombre que trae; y desde dónde sigue, como lo dice
    el servidor (None si no hay más)."""
    c = {"versions": "", "prefix": prefijo, "max-keys": PAGINA, "encoding-type": "url"}
    if desde: c["key-marker"] = desde
    if id_desde: c["version-id-marker"] = id_desde
    x = pedir(f"la lista de {prefijo}", "", c).decode("utf-8", "surrogateescape")
    if "<ListVersionsResult" not in x or not x.rstrip().endswith("</ListVersionsResult>"): raise Falla(f"la lista de {prefijo}: respuesta rara")
    url = "<EncodingType>url</EncodingType>" in x
    def campo(b, k, nombre=False):
        m = re.search(f"<{k}>(.*?)</{k}>", b, re.S); v = html.unescape(m[1]) if m else ""
        return urllib.parse.unquote_plus(v, errors="surrogateescape") if url and nombre else v
    filas = []
    for m in re.finditer(r"<(Version|DeleteMarker)>(.*?)</\1>", x, re.S):
        b = m[2]; h = re.fullmatch(r"(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d)(?:\.(\d+))?Z", campo(b, "LastModified"))
        if not h: raise Falla(f"la lista de {prefijo}: hora rara")
        filas.append({"n": campo(b, "Key", True), "id": campo(b, "VersionId"), "hora": f"{h[1]}.{((h[2] or '') + '000')[:3]}Z",
                      "bytes": int(campo(b, "Size") or 0), "borra": m[1] == "DeleteMarker", "ultima": campo(b, "IsLatest") == "true"})
    resto = re.sub(r"<(Version|DeleteMarker|CommonPrefixes)>.*?</\1>", "", x, flags=re.S)
    ultimo = max((f["n"] for f in filas), key=en_orden, default="")
    if campo(resto, "IsTruncated") != "true": return filas, ultimo, None
    sigue = campo(resto, "NextKeyMarker", True) or ultimo
    if not sigue: raise Falla(f"la lista de {prefijo}: no dice como sigue")
    return filas, ultimo, (sigue, campo(resto, "NextVersionIdMarker"))


def en_orden(x): return x.encode("utf-8", "surrogateescape")   # el orden en que lista el bucket


def avanza(que, antes, ultimo, numero):
    """Que la página siguiente sea de verdad la siguiente; si no, esto no acabaría nunca."""
    if (ultimo, numero) == antes or en_orden(ultimo) < en_orden(antes[0]): raise Falla(f"la lista de {que}: no avanza")
    return ultimo, numero


def sin_repetir(filas, antes):
    """La última vez de un archivo es la primera de la lista. Si el archivo ya salía en la página de antes, no
    está en esta, aunque aquí también la llame última (en Backblaze, la primera de cada página lo dice)."""
    for f in filas:
        if f["n"] == antes: f["ultima"] = False
    return filas


def uno(nombre):
    """Todas las veces de un solo archivo. Su nombre va antes que los que empiezan igual."""
    desde, voy = ("", ""), ("", "")
    while True:
        filas, ultimo, sigue = pagina(nombre, *desde); yield from (f for f in sin_repetir(filas, voy[0]) if f["n"] == nombre)
        if not sigue or ultimo != nombre: return
        voy, desde = avanza(nombre, voy, ultimo, sigue[1]), sigue


def despues(r):
    """r no es un nombre de restic: por dónde empieza el primero que puede venir después de él."""
    j = next((i for i, c in enumerate(r[:64]) if c not in HEX), 64)
    for i in range(min(j, 63), -1, -1):
        mayor = next((h for h in HEX if h > r[i]), None)
        if mayor: return r[:i] + mayor
    return None


def carpeta(p):
    """Todas las veces de cada archivo de una carpeta (o de los que empiezan así), página a página."""
    c, desde, voy = p[:p.rindex("/") + 1], ("", ""), ("", "")
    while True:
        filas, ultimo, sigue = pagina(p, *desde); yield from sorted(sin_repetir(filas, voy[0]), key=lambda f: en_orden(f["n"]))
        if not sigue: return
        r = ultimo[len(c):]
        if r and not NOMBRE.match(ultimo) and not (len(r) < 64 and set(r) <= set(HEX)):   # la página acaba en un nombre ajeno
            s = despues(r)
            if s is None or not (c + s).startswith(p): return
            if len(s) == 64: yield from uno(c + s)   # puede ser el nombre justo, y la lista sigue después de él
            ultimo = c + s; sigue = (ultimo, "")
        voy, desde = avanza(p, voy, ultimo, sigue[1]), sigue


def por_archivo(p):
    """Cada archivo de restic que hay ahí, con todas las veces que se subió o se escondió."""
    def suyos():
        for f in carpeta(p) if "/" in p else uno(p):
            if not NOMBRE.match(f["n"]): continue
            if not NUMERO.match(f["id"]): raise Falla("la lista trae una version sin numero")
            yield f
    for n, veces in itertools.groupby(suyos(), key=lambda f: f["n"]): nombres_vistos[0] += 1; yield n, veces


def mas_nueva(f, g): return g is None or (f["hora"], f["ultima"]) >= (g["hora"], g["ultima"])


def debajo(veces, toma):
    """La última de todas las veces que se subió un archivo; las de debajo que no son un borrado se le dan a toma."""
    arriba = None
    for f in veces:
        if arriba and f["id"] == arriba["id"]: continue
        if mas_nueva(f, arriba): f, arriba = arriba, f
        if f and not f["borra"]: toma(f)
    return arriba


def resume(veces, hasta, puede):
    """De todas las veces que se subió un archivo: las que pueden ser la buena, cien como mucho y desde la primera que
    se subió (que es la de restic: nadie sabe el nombre antes de que exista lo de dentro), y si se veía a esa hora."""
    buenas, vista = [], None
    for f in veces:
        if f["hora"] <= hasta and mas_nueva(f, vista): vista = f
        if not f["borra"] and puede(f): buenas.append(f)
        if len(buenas) > 1000: buenas.sort(key=lambda f: f["hora"]); del buenas[100:]
    buenas.sort(key=lambda f: f["hora"])
    return buenas[:100], vista is not None and not vista["borra"]


def baja(f, archivo=None):
    """Baja esa versión mirando su huella mientras llega. Con archivo, lo deja ahí solo si lo de dentro es lo que dice su
    nombre, y devuelve si lo era; sin él, devuelve lo que trae."""
    largo, huella = f["bytes"], hashlib.sha256()
    def recibe(r):
        if archivo is None:
            b = r.read(largo + 1)
            if len(b) != largo: raise Falla("se corto a medias")
            return b
        nonlocal huella
        huella, van = hashlib.sha256(), 0
        try:
            with open(archivo + ".parte", "wb") as d:
                while trozo := r.read(1 << 20): d.write(trozo); huella.update(trozo); van += len(trozo)
            if van != largo: raise Falla("se corto a medias")
            if huella.hexdigest() != f["n"].rpartition("/")[2]: os.remove(archivo + ".parte"); return False
            os.replace(archivo + ".parte", archivo); return True
        except BaseException as e:
            if os.path.exists(archivo + ".parte"): os.remove(archivo + ".parte")
            if isinstance(e, OSError) and e.errno == errno.ENOSPC: raise Llena(str(largo)) from e
            raise
    return pedir(f["n"], f["n"], {"versionId": f["id"]}, recibe)


@contextlib.contextmanager
def turno(largo):
    """Para que nunca haya más de JUNTOS bytes a medias. Lo chico no espera."""
    largo = min(largo, JUNTOS) if largo > 1 << 20 else 0
    with sitio: sitio.wait_for(lambda: ocupado[0] + largo <= JUNTOS); ocupado[0] += largo
    try: yield
    finally:
        with sitio: ocupado[0] -= largo; sitio.notify_all()


apuntadas = [0]
def no_vino(n, e):
    apuntadas[0] += 1
    if apuntadas[0] > 1000: return   # quien cierre un millón de archivos con su llave tampoco llena el disco con esto
    print(e, file=sys.stderr)
    if os.environ.get("NO_VINIERON"):
        with open(os.environ["NO_VINIERON"], "a") as s: print(n, file=s)


def buena(n, filas):
    """Lo que lleva dentro la primera versión que cuadra con su nombre; None si ninguna."""
    fallo = None
    for f in filas:
        try: b = baja(f)
        except (Llena, Tope): raise
        except Cerrado: continue
        except Falla as e: fallo = e; continue
        if hashlib.sha256(b).hexdigest() == n.rpartition("/")[2]: return b
    if fallo: no_vino(n, fallo)
    return None


def aes(clave):
    """Un bloque de AES, con llave de 16 bytes (la firma de restic) o de 32 (su cifrado). (Python no trae AES.)"""
    s, p, q = [0x63] + [0] * 255, 1, 1
    while True:
        p ^= (p << 1) & 255 ^ (0x1b if p & 128 else 0)
        for k in (1, 2, 4): q ^= q << k & 255
        q ^= 9 if q & 128 else 0
        x = q * 0x101; s[p] = (q ^ x >> 7 ^ x >> 6 ^ x >> 5 ^ x >> 4) & 255 ^ 0x63
        if p == 1: break
    por2 = [x << 1 & 255 ^ (0x1b if x & 128 else 0) for x in range(256)]
    t0 = [por2[x] << 24 | x << 16 | x << 8 | por2[x] ^ x for x in s]; t1, t2, t3 = ([x >> k | x << 32 - k & 0xffffffff for x in t0] for k in (8, 16, 24))
    w, vuelta = [int.from_bytes(clave[i:i + 4], "big") for i in range(0, len(clave), 4)], 1; n = len(w); fin = 4 * n + 24
    for i in range(n, fin + 4):
        x = w[-1]
        if i % n == 0: x = (s[x >> 16 & 255] ^ vuelta) << 24 | s[x >> 8 & 255] << 16 | s[x & 255] << 8 | s[x >> 24]; vuelta = por2[vuelta]
        elif n == 8 and i % n == 4: x = s[x >> 24] << 24 | s[x >> 16 & 255] << 16 | s[x >> 8 & 255] << 8 | s[x & 255]
        w.append(w[-n] ^ x)
    def cifra(b):
        a, d, e, f = (int.from_bytes(b[4 * i:4 * i + 4], "big") ^ w[i] for i in range(4))
        for i in range(4, fin, 4):
            a, d, e, f = (t0[a >> 24] ^ t1[d >> 16 & 255] ^ t2[e >> 8 & 255] ^ t3[f & 255] ^ w[i], t0[d >> 24] ^ t1[e >> 16 & 255] ^ t2[f >> 8 & 255] ^ t3[a & 255] ^ w[i + 1],
                          t0[e >> 24] ^ t1[f >> 16 & 255] ^ t2[a >> 8 & 255] ^ t3[d & 255] ^ w[i + 2], t0[f >> 24] ^ t1[a >> 16 & 255] ^ t2[d >> 8 & 255] ^ t3[e & 255] ^ w[i + 3])
        o = ((a, d, e, f), (d, e, f, a), (e, f, a, d), (f, a, d, e))
        return b"".join(((s[x >> 24] << 24 | s[y >> 16 & 255] << 16 | s[z >> 8 & 255] << 8 | s[u & 255]) ^ w[fin + i]).to_bytes(4, "big") for i, (x, y, z, u) in enumerate(o))
    return cifra


# Cómo empieza, una vez descifrado, un archivo entero de restic (copia, índice, candado o "config"): comprimido, o en claro. Un
# pedazo de un bulto empieza por lo comprimido, sin el 2 delante; y la lista de lo que lleva un bulto, por 0, 1, 2 o 3 y un tamaño.
EMPIEZA = (b"\2\x28\xb5\x2f\xfd", b"{")


def firma(almacen):
    """Una función que dice si algo es un archivo entero hecho con la contraseña de ese almacén, como lo mira restic:
    un número de 16 bytes que no se repite, lo cifrado (AES-256-CTR), y 16 bytes de firma (Poly1305-AES). La firma sola
    no basta: cada pedazo que va dentro de un bulto lleva la suya, y quien tenga la llave del bucket puede bajar un bulto,
    cortarlo, y subir el pedazo como si fuera una copia o un índice. restic se para con el primero que encuentra."""
    r = subprocess.run(["restic", "-r", almacen, "cat", "masterkey", "--no-lock", "--no-cache"], capture_output=True)
    if r.returncode: raise Falla("restic no pudo abrir el almacen para mirar las firmas")
    r = json.loads(r.stdout); m = r["mac"]; cifra, cifra_dentro = aes(base64.b64decode(m["k"])), aes(base64.b64decode(r["encrypt"])); primo = 2 ** 130 - 5
    veces = int.from_bytes(base64.b64decode(m["r"]), "little") & 0x0ffffffc0ffffffc0ffffffc0fffffff
    def bien(b):
        if len(b) < 32 or not bytes(x ^ y for x, y in zip(b[16:-16], cifra_dentro(b[:16]))).startswith(EMPIEZA): return False
        a = 0
        for i in range(16, len(b) - 16, 16): a = (a + int.from_bytes(b[i:min(i + 16, len(b) - 16)] + b"\1", "little")) * veces % primo
        return (a + int.from_bytes(cifra(b[:16]), "little")) % 2 ** 128 == int.from_bytes(b[-16:], "little")
    return bien


def leer(archivo): return open(archivo, encoding="utf-8").read().split() if archivo else []
def entrada(): return [x.split() for x in sys.stdin.read().splitlines() if x.strip()]


def guarda(archivo, b):
    with open(archivo + ".parte", "wb") as d: d.write(b)
    os.replace(archivo + ".parte", archivo)


def prueba():
    """Trae algo escondido, como lo trae el rescate, y comprueba lo que lleva dentro: el archivo de prueba del primer
    día, o un candado que restic ya quitó. Con los más viejos y los más nuevos: quien ensucie el bucket con
    archivos parecidos no puede ponerlos antes que los que ya estaban. Dice con qué, o None."""
    cosas = []
    for p, cuantas in (("prueba-de-borrado.txt", 3), ("locks/", 10)):
        viejas, nuevas = [], []
        def toma(f):
            if f["bytes"] > CHICO: return
            for l, reves in ((viejas, False), (nuevas, True)):
                l.append(f)
                if len(l) > 1000: l.sort(key=lambda f: f["hora"], reverse=reves); del l[cuantas:]
        for _, veces in por_archivo(p): debajo(veces, toma)
        viejas.sort(key=lambda f: f["hora"]); nuevas.sort(key=lambda f: f["hora"], reverse=True)
        cosas += viejas[:cuantas] + [f for f in nuevas[:cuantas] if f not in viejas[:cuantas]]
    def va(f):
        try: b = baja(f)
        except Tope: raise
        except Falla as e: print(e, file=sys.stderr); return None
        if f["n"].startswith("locks/"): return "un candado que restic ya quito" if hashlib.sha256(b).hexdigest() == f["n"][6:] else None
        return "el archivo de prueba escondido" if b.strip() == b"prueba" else None
    return next((x for x in a_la_vez(va, cosas) if x), None)


def di_prueba(salida):
    avance[0] = lambda: f"mirando el bucket: {nombres_vistos[0]} nombres"
    con = prueba()
    if not con: return 3
    with open(salida, "w") as s: print(con, file=s)


def escondido(desde, leidas):
    """No cuenta una cosa: lo mismo subido dos veces (a restic se le corta internet y lo repite), si esa copia estaba entre
    las leídas y el archivo bueno está a la vista. Se bajan los dos y se comparan; con más de 40 no se miran: cuentan todas."""
    desde, leidas = time.strftime("%Y-%m-%dT%H:%M:%S", time.gmtime(int(desde))), set(leer(leidas)); total, pares = 0, []
    for p in ("config", "keys/", "snapshots/"):
        for n, veces in por_archivo(p):
            nuevas = []
            def toma(f):
                if f["hora"][:19] > desde and len(nuevas) <= 40: nuevas.append(f)
            arriba, leida = debajo(veces, toma), n in leidas or p == "keys/"
            if nuevas and leida and not arriba["borra"] and len(pares) <= 40 and all(f["bytes"] == arriba["bytes"] <= CHICO for f in nuevas): pares += [(arriba, f) for f in nuevas]
            elif nuevas or not leida and not arriba["borra"] and arriba["hora"][:19] > desde: total += 1
    if len(pares) <= 40:
        def igual(par):
            try: a, b = baja(par[0]), baja(par[1])
            except Tope: raise
            except Falla as e: print(e, file=sys.stderr); return False
            return a == b and (par[0]["n"] == "config" or hashlib.sha256(a).hexdigest() == par[0]["n"].rpartition("/")[2])
        pares = [par for par, si in zip(pares, list(a_la_vez(igual, pares))) if not si]
    total += len({a["n"] for a, _ in pares})
    if not prueba(): return 3
    print(total)


def abren(destino):
    llaves, chico = [], lambda f: f["bytes"] <= CHICO
    avance[0] = lambda: f"mirando las llaves del bucket: {nombres_vistos[0]} nombres"
    for n, veces in por_archivo("keys/"):
        filas, _ = resume(veces, "", chico)
        if filas: llaves.append((filas[0]["hora"], n, filas))
        if len(llaves) > 1000: llaves.sort(); del llaves[200:]
    llaves.sort(); configs = [f for _, veces in por_archivo("config") for f in resume(veces, "", chico)[0]]
    def un_config(f):
        try: return baja(f)
        except (Llena, Tope): raise
        except Cerrado: return None
        except Falla as e: no_vino("config", e)
    os.makedirs(destino, exist_ok=True)
    for que, traidos in (("llaves", a_la_vez(lambda x: (x[1][5:], buena(x[1], x[2])), llaves[:200])), ("configs", ((f"config{i}", b) for i, b in enumerate(a_la_vez(un_config, configs))))):
        with open(os.path.join(destino, que + ".txt"), "w") as s:
            for n, b in traidos:
                if b is not None: guarda(os.path.join(destino, n), b); print(n, file=s)


def firmados(prefijo, almacen, destino, hora, cuales, ya, salida):
    tipo, ya, hasta, bien = prefijo.split("/")[0], set(leer(ya)), (hora[:19] or "9999") + ".000Z", firma(almacen); vistos = buenos = 0
    os.makedirs(destino, exist_ok=True)
    avance[0] = lambda: f"mirando {'las copias' if tipo == 'snapshots' else 'los indices'} del bucket: {vistos} nombres, {buenos} son del respaldo"
    puede = (lambda f: f["bytes"] <= CHICO and f["hora"][:19] <= hasta[:19]) if tipo == "snapshots" else lambda f: f["bytes"] <= INDICE
    def candidatos():
        nonlocal vistos
        for n, veces in por_archivo(prefijo):
            vistos += 1
            if n in ya: continue
            filas, vista = resume(veces, hasta, puede)
            if filas and (vista or cuales != "vistas"): yield n, filas, vista
    def una(c):
        n, filas, vista = c
        with turno(max(f["bytes"] for f in filas)):
            b = buena(n, filas)
            if b is None or not bien(b): return None
            guarda(os.path.join(destino, n.rpartition("/")[2]), b)
        return n, filas[0]["hora"], int(vista)
    with open(salida, "w") as s:
        for x in a_la_vez(una, candidatos()):
            if x: buenos += 1; print(*x, file=s)
            if x and cuales == "una": break
    with open(salida + ".nombres", "w") as s: print(vistos, file=s)


def abre(almacen, destino):
    nombres, van = [x[0] for x in entrada()], 0; os.makedirs(destino, exist_ok=True)
    avance[0] = lambda: f"abriendo los indices: {van} de {len(nombres)}"
    def uno_(n):
        a = os.path.join(destino, n)
        with open(a, "wb") as s: r = subprocess.run(["restic", "-r", almacen, "cat", "index", n, "--no-lock", "--no-cache"], stdout=s, stderr=subprocess.PIPE)
        if b"no space left" in r.stderr.lower(): raise Llena("0")
        with open(a, "rb") as s: es = not r.returncode and b'"packs"' in s.read()   # una copia o un candado de verdad, puestos ahí, también se abren
        if not es: os.remove(a)
    for _ in a_la_vez(uno_, nombres, concurrent.futures.ThreadPoolExecutor(4)): van += 1


def vistos(hora, salida):
    nombres, van = [x[0] for x in entrada()], 0
    avance[0] = lambda: f"mirando los bultos del bucket: {van} de {len(nombres)}"
    with open(salida, "w") as s:
        for n, se_ve in a_la_vez(lambda n: (n, resume(uno(n), hora[:19] + ".000Z", lambda f: False)[1]), nombres):
            van += 1
            if se_ve: print(n, file=s)


def trae(destino):
    """El tamaño justo de cada bulto lo dice el índice, que va firmado: una versión que pese otra cosa no es la buena, y solo
    se prueba, por si acaso, cuando no hay ninguna de ese tamaño que lo sea."""
    bultos = list({n: int(b) for n, b in entrada()}.items()); total, van = sum(b for _, b in bultos), 0
    avance[0] = lambda: f"bajando los bultos: {van // 1048576} de {total // 1048576} MB"
    def uno_(c):
        n, largo = c; a, fallo = os.path.join(destino, n), None
        if not NOMBRE.match(n): raise Falla(f"no es un bulto: {n[:80]}")
        os.makedirs(os.path.dirname(a), exist_ok=True)
        for puede, cuantas in ((lambda f: f["bytes"] == largo, 100), (lambda f: f["bytes"] != largo and f["bytes"] <= 2 * JUNTOS, 10)):
            try: filas = resume(uno(n), "", puede)[0][:cuantas]
            except (Llena, Tope): raise
            except Falla as e: fallo = e; break
            for f in filas:
                try:
                    with turno(f["bytes"]):
                        if baja(f, a): return largo
                except (Llena, Tope): raise
                except Cerrado: pass
                except Falla as e: fallo = e
        if fallo: no_vino(n, fallo)
        return 0
    try:
        for b in a_la_vez(uno_, bultos): van += b
    except (Llena, OSError) as e:
        if isinstance(e, OSError) and e.errno != errno.ENOSPC: raise
        raise Llena(str(total - van)) from e


def lista(*prefijos):
    todas = {}
    for p in prefijos:
        if p not in SUELTOS and not CARPETA.match(p): raise Falla(f"no es una carpeta de restic: {p}")
        for _, veces in por_archivo(p):
            for f in veces: todas.setdefault((f["n"], f["id"]), f)
    json.dump(list(todas.values()), sys.stdout)


def principal():
    threading.Thread(target=reloj, daemon=True).start()
    def di(e):
        try: print(e, file=sys.stderr, flush=True)
        except OSError: pass   # con el disco lleno, ni eso cabe
    try: return {"prueba": di_prueba, "escondido": escondido, "abren": abren, "firmados": firmados, "abre": abre, "vistos": vistos, "trae": trae, "lista": lista}[sys.argv[1]](*sys.argv[2:]) or 0
    except Llena as e:
        if int(str(e)): print(f"          se lleno el disco: faltan por bajar {(int(str(e)) + 1048575) // 1048576} MB")
        di("No space left on device"); return 28
    except Tope as e: di(e); return 4
    except Falla as e: di(e); return 1
    except OSError as e: di(e.strerror or type(e).__name__); return 28 if e.errno == errno.ENOSPC else 1


if __name__ == "__main__":
    sale = principal(); sys.stdout.flush()
    os._exit(sale)   # sin esperar a lo que quede a medio bajar
