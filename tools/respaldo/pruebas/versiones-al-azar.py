"""Comprueba versiones.py contra la verdad: sube a s3-plano.py archivos con nombres de restic y otros
muchos que se les parecen, los esconde y los tapa al azar, y mira que la lista traiga justo los de
restic, con todas sus versiones, sea cual sea el tamaño de la pagina, y que se bajen iguales.
Uso: versiones-al-azar.py versiones.py s3-plano.py PUERTO VECES [PRIMERA_SEMILLA]"""
import http.client, json, os, random, re, shutil, subprocess, sys, tempfile, time, urllib.parse

V, PLANO, P, VECES = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
CARPETAS = ("keys/", "snapshots/", "index/", "locks/", "data/00/", "data/ff/")
BUENO = re.compile(r"(?:(?:keys|snapshots|index|locks|data/[0-9a-f]{2})/[0-9a-f]{64}|config|prueba-de-borrado\.txt)\Z")
RAROS = ["z", "/", "`", "g", "G", ":", "~", "\U0010ffff", "\uffff", "\ud7ff", "é", "+", " ", "%2F", "&lt;", "</Key>", "-v2027-01-01-000000-000", "@", "[minio_cache:v2]"]


def pide(metodo, clave, cuerpo=b""):
    c = http.client.HTTPConnection("127.0.0.1", P); c.request(metodo, "/x" + ("/" + urllib.parse.quote(clave, safe="/") if clave else ""), cuerpo)
    r = c.getresponse(); r.read(); c.close(); return r.status, r.getheader("x-amz-version-id")


def una(semilla):
    azar, verdad = random.Random(semilla), {}
    h = lambda: "".join(azar.choice("0123456789abcdef") for _ in range(64))
    base = h(); reales = [c + h() for c in CARPETAS for _ in range(azar.randint(1, 8))] + ["snapshots/" + base[:63] + c for c in "089abf"]
    reales += ["snapshots/" + "f" * 64, "snapshots/" + "0" * 64, "config", "prueba-de-borrado.txt"]
    def ajeno(n):
        p, b = (n[:n.rindex("/") + 1], n[n.rindex("/") + 1:]) if "/" in n else ("", n)
        j, c = azar.randint(0, len(b)), azar.choice(RAROS)
        k = p + azar.choice([b[:j] + c, b[:j] + c * azar.randint(1, 300), b + c, b[:j], b + "0", b[:63] + "/z", b[:63] + "`", b[:63] + "9/", b[:j] + c + "z" * 1100])
        while len(k.encode()) > 1024: k = k[:-1]
        if len(c) == 1 and azar.random() < .4:
            while len((k + c).encode()) <= 1024: k += c
        return k
    def sube(k, b): verdad.setdefault(k, []).append((pide("PUT", k, b)[1], b))
    nombres = reales + [ajeno(azar.choice(reales)) for _ in range(260)]
    for _ in range(900):
        k = azar.choice(nombres)
        if azar.random() < .35: pide("DELETE", k)
        else: sube(k, azar.randbytes(azar.randint(0, 30)))
    for k in reales:
        if k not in verdad: sube(k, b"x")
    espera = {(k, i, len(b)) for k, l in verdad.items() if BUENO.match(k) for i, b in l}
    ent = dict(os.environ, COPIAS_PUNTO=f"http://127.0.0.1:{P}", COPIAS_REGION="us-east-1", COPIAS_BUCKET="x", COPIAS_LLAVE_ID="a", COPIAS_LLAVE_SECRETA="b")
    for pagina in (1, 2, 3, 7, 50, 1000):
        r = subprocess.run([sys.executable, "-I", V, "lista", "config", "prueba-de-borrado.txt", *CARPETAS, "data/77/"], env=dict(ent, VERSIONES_PAGINA=str(pagina)), capture_output=True)
        if r.returncode: raise SystemExit(f"semilla {semilla}, pagina {pagina}: {r.stderr.decode()[:300]}")
        l = json.loads(r.stdout); arriba = {f["n"]: f for f in l if f["ultima"]}
        if sum(f["ultima"] for f in l) != len({f["n"] for f in l}) or len(arriba) != len({f["n"] for f in l}): raise SystemExit(f"semilla {semilla}, pagina {pagina}: no hay una sola ultima de cada archivo")
        if {(f["n"], f["id"], f["bytes"]) for f in l if not f["borra"]} != espera: raise SystemExit(f"semilla {semilla}, pagina {pagina}: la lista no es la verdad")
        for n, f in arriba.items():
            if pide("HEAD", n) != ((404, None) if f["borra"] else (200, f["id"])): raise SystemExit(f"semilla {semilla}, pagina {pagina}: no acierta cual se ve de {n}")
    d = tempfile.mkdtemp()
    try:
        r = subprocess.run([sys.executable, "-I", V, "trae", d], env=ent, input="\n".join(f"{k}/{i}" for k, i, _ in espera).encode(), capture_output=True)
        if r.returncode or any(open(f"{d}/{k}/{i}", "rb").read() != b for k, l in verdad.items() if BUENO.match(k) for i, b in l): raise SystemExit(f"semilla {semilla}: lo bajado no es lo subido")
    finally: shutil.rmtree(d)
    print(f"semilla {semilla}: {len(espera)} versiones de {len(verdad)} nombres, bien")


for semilla in range(primera := int(sys.argv[5]) if len(sys.argv) > 5 else 1, primera + VECES):
    try: pide("HEAD", ""); raise SystemExit(f"el puerto {P} ya lo usa otro programa")
    except OSError: pass
    s = subprocess.Popen([sys.executable, "-I", PLANO, str(P)], stderr=subprocess.DEVNULL)
    try:
        for _ in range(100):
            try: pide("PUT", ""); break
            except OSError: time.sleep(.1)
        una(semilla)
    finally: s.kill(); s.wait()
