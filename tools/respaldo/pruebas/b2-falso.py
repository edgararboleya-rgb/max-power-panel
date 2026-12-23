"""API nativa de B2 de mentira, por HTTP, encima del simulador OFICIAL de
Backblaze (b2sdk RawSimulator). Escribe la llave maestra en el archivo que
recibe. Uso: b2-falso.py PUERTO ARCHIVO"""
import base64, io, json, sys, time
from http.server import BaseHTTPRequestHandler, HTTPServer
from b2sdk._internal.raw_simulator import RawSimulator
from b2sdk._internal.file_lock import BucketRetentionSetting, FileRetentionSetting, RetentionMode, RetentionPeriod
from b2sdk._internal.exception import B2Error

puerto, archivo = int(sys.argv[1]), sys.argv[2]
aqui = f"http://127.0.0.1:{puerto}"
sim = RawSimulator()
mid, mclave = sim.create_account()
open(archivo, "w").write(f"{mid}\n{mclave}\n")
API = sim.API_URL

# El simulador no le pasa el bucket a su propia comprobación en estas
# llamadas, y rechazaría cualquier llave limitada a un bucket. Se lo pasamos.
de_verdad = sim._assert_account_auth
en_curso = [None]
sim._assert_account_auth = lambda *a, **k: de_verdad(*a, **(k if len(a) > 4 else {**k, "bucket_id": k.get("bucket_id") or en_curso[0]}))


class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass

    def responder(self, codigo, cuerpo):
        b = json.dumps(cuerpo, default=list).encode()
        self.send_response(codigo); self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)

    def atender(self, f):
        try: self.responder(200, f())
        except B2Error as e:
            c = 401 if type(e).__name__ in ("Unauthorized", "InvalidAuthToken", "AccessDenied") else 400
            self.responder(c, {"status": c, "code": type(e).__name__.lower(), "message": "no"})

    def do_GET(self):
        i, k = base64.b64decode(self.headers["Authorization"].split()[1]).decode().split(":", 1)
        def f():
            r = sim.authorize_account("x", i, k)
            r["apiInfo"]["storageApi"].update(apiUrl=aqui, s3ApiUrl="https://s3.region-falsa.ejemplo.invalid")
            return r
        self.atender(f)

    def do_POST(self):
        cuerpo = self.rfile.read(int(self.headers.get("Content-Length", 0)))
        tok = self.headers["Authorization"]
        if self.path.startswith("/subir/"):
            url = base64.urlsafe_b64decode(self.path[7:]).decode()
            def sube():
                r = sim.upload_file(url, tok, self.headers["X-Bz-File-Name"], len(cuerpo), "text/plain",
                                    self.headers["X-Bz-Content-Sha1"], {}, io.BytesIO(cuerpo))
                # El simulador no aplica el cerrojo del bucket al subir; B2 sí.
                b = sim._get_bucket_by_id(r["bucketId"]); d = b.default_retention
                if d.mode == RetentionMode.COMPLIANCE:
                    b.file_id_to_file[r["fileId"]].file_retention = FileRetentionSetting(d.mode, int(time.time()) + d.period.duration * 86400)
                return r
            return self.atender(sube)
        d = json.loads(cuerpo); op = self.path.rsplit("/", 1)[1]
        if op == "b2_cambiar_regla":   # solo de la prueba: alguien cambia la regla de todos los buckets
            for b in sim.bucket_name_to_bucket.values(): b.lifecycle_rules[0]["daysFromHidingToDeleting"] = d["dias"]
            return self.responder(200, {})
        en_curso[0] = d.get("bucketId") or sim.file_id_to_bucket_id.get(d.get("fileId"))
        def f():
            if op == "b2_create_bucket":
                return sim.create_bucket(API, tok, d["accountId"], d["bucketName"], d["bucketType"],
                                         lifecycle_rules=d["lifecycleRules"], is_file_lock_enabled=d["fileLockEnabled"])
            if op == "b2_list_buckets": return sim.list_buckets(API, tok, d["accountId"], d["bucketId"])
            if op == "b2_update_bucket":
                r = d["defaultRetention"]
                return sim.update_bucket(API, tok, d["accountId"], d["bucketId"], bucket_type="allPrivate",
                                         default_retention=BucketRetentionSetting(RetentionMode(r["mode"]), RetentionPeriod(**{r["period"]["unit"]: r["period"]["duration"]})))
            if op == "b2_create_key":
                return sim.create_key(API, tok, d["accountId"], d["capabilities"], d["keyName"], None, d["bucketIds"], None)
            if op == "b2_get_upload_url":
                r = sim.get_upload_url(API, tok, d["bucketId"])
                r["uploadUrl"] = f"{aqui}/subir/" + base64.urlsafe_b64encode(r["uploadUrl"].encode()).decode()
                return r
            if op == "b2_hide_file": return sim.hide_file(API, tok, d["bucketId"], d["fileName"])
            if op == "b2_delete_file_version": return sim.delete_file_version(API, tok, d["fileId"], d["fileName"])
            raise SystemExit(op)
        self.atender(f)


HTTPServer(("127.0.0.1", puerto), H).serve_forever()
