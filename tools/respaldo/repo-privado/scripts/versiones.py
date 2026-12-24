"""versiones.py — mira y baja lo que hay en el bucket del almacén, también lo escondido y lo tapado.
  versiones.py lista PREFIJO...    escribe, en JSON, todas las veces que se subió (o se escondió) cada
                                   archivo: n, su nombre; id, el número que le puso Backblaze; hora en
                                   que se subió; bytes; borra, si lo que se subió es esconderlo; ultima.
  versiones.py trae CARPETA        baja a CARPETA/nombre/id cada "nombre/id" que lee. Uno que no se
                                   deje bajar no para a los demás; termina con 1 si alguno no vino.
Un PREFIJO que acaba en "/" es una carpeta de restic; si no, el nombre de un solo archivo.

Lo usan el rescate, las casillas y la prueba de que se ve lo escondido. No lo hace rclone porque él
elige por el nombre, y el nombre lo pone quien sube: aquí cada cosa se pide por el número que le puso
Backblaze. Lo que no se llama como lo que hace restic se salta sin mirarlo, y la lista nunca sigue
desde un nombre ajeno: con uno de 1024 letras, el más largo que cabe, Backblaze no deja seguir.
La dirección y la llave vienen de comun.sh (COPIAS_...). Solo lee.
"""
import concurrent.futures, datetime, hashlib, hmac, html, json, os, re, sys, time, urllib.error, urllib.parse, urllib.request

HEX = "0123456789abcdef"
SUELTOS = ("config", "prueba-de-borrado.txt")
CARPETA = re.compile(r"(keys|snapshots|index|locks|data/[0-9a-f]{2})/\Z")
NOMBRE = re.compile(r"(?:(?:keys|snapshots|index|locks|data/[0-9a-f]{2})/[0-9a-f]{64}|config|prueba-de-borrado\.txt)\Z")
NUMERO = re.compile(r"[A-Za-z0-9][A-Za-z0-9._-]{0,199}\Z")
PAGINA = os.environ.get("VERSIONES_PAGINA", "1000")   # solo las pruebas piden menos
PUNTO, REGION, CUBO = os.environ["COPIAS_PUNTO"].rstrip("/"), os.environ["COPIAS_REGION"], os.environ["COPIAS_BUCKET"]
LLAVE, SECRETA = os.environ["COPIAS_LLAVE_ID"], os.environ["COPIAS_LLAVE_SECRETA"]


class Falla(Exception): pass


class SinDesvios(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *a): return None


abrir = urllib.request.build_opener(SinDesvios).open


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
    k = ("AWS4" + SECRETA).encode()
    for parte in ambito.split("/"): k = hmac.new(k, parte.encode(), hashlib.sha256).digest()
    firma = hmac.new(k, f"AWS4-HMAC-SHA256\n{ahora}\n{ambito}\n{hashlib.sha256(pide.encode()).hexdigest()}".encode(), hashlib.sha256).hexdigest()
    cab["Authorization"] = f"AWS4-HMAC-SHA256 Credential={LLAVE}/{ambito}, SignedHeaders={nombres}, Signature={firma}"
    return urllib.request.Request(f"{PUNTO}{camino}?{consulta}", headers=cab)


def pedir(que, camino, consulta, archivo=None):
    """Lo que contesta el bucket; con archivo, lo deja ahí. Si se corta, lo pide otra vez."""
    for vez in range(5):
        if vez: time.sleep(2 ** vez / 2)
        try:
            with abrir(firmada(camino, consulta), timeout=60) as r:
                if archivo is None: return r.read()
                faltan = int(r.headers["Content-Length"])
                with open(archivo + ".parte", "wb") as f:
                    while trozo := r.read(1 << 20): f.write(trozo); faltan -= len(trozo)
                if faltan == 0: return os.replace(archivo + ".parte", archivo)
                porque = "se corto a medias"
        except urllib.error.HTTPError as e:
            try: codigo = re.search(rb"<Code>(\w+)</Code>", e.read(4096))
            except Exception: codigo = None
            porque = f"contesto {e.code} {codigo[1].decode() if codigo else ''}".strip()
            if e.code < 500 and e.code not in (408, 429): break
        except Exception as e:   # sin internet, tiempo agotado, respuesta cortada...
            porque = str(getattr(e, "reason", "") or type(e).__name__)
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
    todas, desde, voy = [], ("", ""), ("", "")
    while True:
        filas, ultimo, sigue = pagina(nombre, *desde); todas += [f for f in sin_repetir(filas, voy[0]) if f["n"] == nombre]
        if not sigue or ultimo != nombre: return todas
        voy, desde = avanza(nombre, voy, ultimo, sigue[1]), sigue


def despues(r):
    """r no es un nombre de restic: por dónde empieza el primero que puede venir después de él."""
    j = next((i for i, c in enumerate(r[:64]) if c not in HEX), 64)
    for i in range(min(j, 63), -1, -1):
        mayor = next((h for h in HEX if h > r[i]), None)
        if mayor: return r[:i] + mayor
    return None


def carpeta(p):
    todas, desde, voy = [], ("", ""), ("", "")
    while True:
        filas, ultimo, sigue = pagina(p, *desde); todas += sin_repetir(filas, voy[0])
        if not sigue: return todas
        r = ultimo[len(p):]
        if r and not NOMBRE.match(ultimo) and not (len(r) < 64 and set(r) <= set(HEX)):   # la página acaba en un nombre ajeno
            s = despues(r)
            if s is None: return todas
            if len(s) == 64: todas += uno(p + s)   # puede ser el nombre justo, y la lista sigue después de él
            ultimo = p + s; sigue = (ultimo, "")
        voy, desde = avanza(p, voy, ultimo, sigue[1]), sigue


def lista(prefijos):
    for p in prefijos:
        if p not in SUELTOS and not CARPETA.match(p): raise Falla(f"no es una carpeta de restic: {p}")
    with concurrent.futures.ThreadPoolExecutor(16) as h:
        partes = list(h.map(lambda p: carpeta(p) if p.endswith("/") else uno(p), prefijos))
    todas = {}
    for parte in partes:
        for f in parte:
            if NOMBRE.match(f["n"]): todas.setdefault((f["n"], f["id"]), f)
    if any(not NUMERO.match(i) for _, i in todas): raise Falla("la lista trae una version sin numero")
    json.dump(list(todas.values()), sys.stdout)


def trae(destino):
    def baja(ruta):
        n, _, i = ruta.rpartition("/")
        try:
            if not NOMBRE.match(n) or not NUMERO.match(i): raise Falla(f"no es una ruta: {ruta[:80]}")
            os.makedirs(os.path.join(destino, n), exist_ok=True)
            pedir(n, n, {"versionId": i}, os.path.join(destino, n, i))
            return True
        except Falla as e: print(e, file=sys.stderr); return False
    os.makedirs(destino, exist_ok=True)
    with concurrent.futures.ThreadPoolExecutor(16) as h: bien = list(h.map(baja, sorted(set(sys.stdin.read().split("\n")) - {""})))
    return 0 if all(bien) else 1


try: sys.exit(lista(sys.argv[2:]) if sys.argv[1] == "lista" else trae(sys.argv[2]))
except Falla as e: print(e, file=sys.stderr); sys.exit(1)
