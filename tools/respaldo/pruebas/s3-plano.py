"""Un S3 de mentira, en memoria, con los nombres planos de verdad, como los de Backblaze:
"config" y "config/x" caben a la vez, y un nombre puede ser cualquier cosa (MinIO los guarda
como carpetas y no deja). Con versiones; borrar solo esconde, y borrar una version esta
prohibido, como a la llave del respaldo. Un archivo subido con llave propia (SSE-C) se lista,
pero no se deja bajar sin ella. No comprueba firmas: es solo para las pruebas.
Con "encoding-type=url" manda los nombres escapados; sin el, tal cual, aunque rompan el XML.
Lista como cuenta de Backblaze quien la midio en vivo (publicado; aqui no se ha comprobado con el de
verdad): no deja seguir desde un nombre de mas de 1023 bytes; corta la pagina donde caiga, tambien entre
dos versiones del mismo archivo; en la pagina siguiente dice que la primera es la ultima, aunque no lo
sea; y en cada pagina pone primero lo borrado.
Uso: s3-plano.py PUERTO"""
import hashlib, itertools, sys, threading, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qsl, quote, unquote
from xml.sax.saxutils import escape

cubos, numero, turno = {}, itertools.count(1), threading.Lock()   # cubos[nombre][clave] = [version, ...], la ultima al final


def hora(s): return time.strftime("%Y-%m-%dT%H:%M:%S", time.gmtime(s)) + ".%03dZ" % (s % 1 * 1000)


class H(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    wbufsize = 1 << 16   # la respuesta sale entera, de una vez
    def log_message(self, *a): pass

    def responder(self, codigo, cuerpo=b"", **cab):
        self.send_response(codigo)
        for k, v in {"Content-Length": len(cuerpo), **{k.replace("_", "-"): v for k, v in cab.items()}}.items(): self.send_header(k, str(v))
        self.end_headers()
        if self.command != "HEAD": self.wfile.write(cuerpo)

    def error(self, codigo, que): self.responder(codigo, f"<Error><Code>{que}</Code><Message>{que}</Message></Error>".encode(), Content_Type="application/xml")

    def leer(self):
        b = self.rfile.read(int(self.headers.get("Content-Length") or 0))
        if "x-amz-decoded-content-length" not in self.headers: return b
        r = b""   # "aws-chunked": trozos con su tamaño delante
        while True:
            linea, b = b.split(b"\r\n", 1); n = int(linea.split(b";")[0], 16)
            if n == 0: return r
            r += b[:n]; b = b[n + 2:]

    def atender(self):
        camino, _, resto = self.path.partition("?"); q = dict(parse_qsl(resto, keep_blank_values=True))
        cubo, _, clave = camino[1:].partition("/"); clave = unquote(clave); cuerpo = self.leer()
        with turno:
            if not clave:
                if self.command == "PUT": cubos.setdefault(cubo, {}); return self.responder(200)
                if cubo not in cubos: return self.error(404, "NoSuchBucket")
                if self.command == "HEAD": return self.responder(200)
                if "location" in q: return self.responder(200, b"<LocationConstraint></LocationConstraint>")
                return self.listar(cubo, q)
            vs = cubos[cubo].setdefault(clave, []); vid = q.get("versionId")
            if self.command == "PUT":
                if vs and not vs[-1]["t"] < time.time(): time.sleep(0.002)
                vs.append({"id": f"v{next(numero):08d}", "t": time.time(), "b": cuerpo, "e": hashlib.md5(cuerpo).hexdigest(), "c": "x-amz-server-side-encryption-customer-algorithm" in self.headers})
                return self.responder(200, ETag=f'"{vs[-1]["e"]}"', x_amz_version_id=vs[-1]["id"])
            if self.command == "DELETE":
                if vid: return self.error(403, "AccessDenied")
                if vs and vs[-1]["b"] is not None: vs.append({"id": f"v{next(numero):08d}", "t": time.time(), "b": None})
                return self.responder(204)
            v = next((v for v in vs if v["id"] == vid), None) if vid else (vs or [None])[-1]
            if v is None or v["b"] is None:
                if not vs: del cubos[cubo][clave]
                return self.error(404, "NoSuchKey")
        if v["c"] and "x-amz-server-side-encryption-customer-algorithm" not in self.headers: return self.error(400, "InvalidRequest")
        b = v["b"]; cab = dict(ETag=f'"{v["e"]}"', Last_Modified=time.strftime("%a, %d %b %Y %H:%M:%S GMT", time.gmtime(v["t"])), Accept_Ranges="bytes", x_amz_version_id=v["id"], Content_Type="application/octet-stream")
        if (r := self.headers.get("Range")) and self.command == "GET":
            i, _, f = r[6:].partition("-"); i, f = (int(i), min(int(f) if f else len(b) - 1, len(b) - 1)) if i else (max(len(b) - int(f), 0), len(b) - 1)
            return self.responder(206, b[i:f + 1], Content_Range=f"bytes {i}-{f}/{len(b)}", **cab)
        self.responder(200, b, **cab)

    def listar(self, cubo, q):
        pre, sep, tope, url = q.get("prefix", ""), q.get("delimiter", ""), int(q.get("max-keys") or 1000), q.get("encoding-type") == "url"
        n = (lambda x: quote(x, safe="/")) if url else escape
        todas = "versions" in q; desde = q.get("key-marker") if todas else q.get("continuation-token") or q.get("start-after") or q.get("marker")
        if desde and len(desde.encode("utf-8", "surrogatepass")) > 1023: return self.error(400, "InvalidRequest")
        sigue_en = q.get("version-id-marker") if todas and desde else None
        filas, carpetas, visto, mas, ultima, pasado, primera = [], [], None, False, ("", ""), not sigue_en, sigue_en
        for k in sorted(cubos[cubo], key=lambda x: x.encode()):
            vs = cubos[cubo][k]
            if not k.startswith(pre) or not vs or (not todas and vs[-1]["b"] is None): continue
            c = pre + k[len(pre):].split(sep)[0] + sep if sep and sep in k[len(pre):] else None
            if desde and (k < desde or (k == desde and not sigue_en) or (c and c <= desde)) or (c and c == visto): continue
            if c:
                if len(filas) + len(carpetas) >= tope: mas = True; break
                visto = c; ultima = (c, ""); carpetas.append(f"<CommonPrefixes><Prefix>{n(c)}</Prefix></CommonPrefixes>"); continue
            for v in reversed(vs) if todas else vs[-1:]:
                if k == desde and not pasado: pasado = v["id"] == sigue_en; continue
                if len(filas) + len(carpetas) >= tope: mas = True; break
                ultima = (k, v["id"])
                comun = f"<Key>{n(k)}</Key><LastModified>{hora(v['t'])}</LastModified>"
                if todas: comun += f"<VersionId>{v['id']}</VersionId><IsLatest>{str(v is vs[-1] or bool(primera and k == desde)).lower()}</IsLatest>"; primera = None
                if v["b"] is None: filas.append((0, f"<DeleteMarker>{comun}</DeleteMarker>")); continue
                t = "Version" if todas else "Contents"
                filas.append((1, f"<{t}>{comun}<ETag>&quot;{v['e']}&quot;</ETag><Size>{len(v['b'])}</Size><StorageClass>STANDARD</StorageClass></{t}>"))
            if mas: break
        filas = [x for _, x in sorted(filas, key=lambda f: f[0])]
        raiz = "ListVersionsResult" if todas else "ListBucketResult"
        sig = "".join(f"<{x}>{n(ultima[0])}</{x}>" for x in (["NextKeyMarker"] if todas else ["NextContinuationToken", "NextMarker"])) if mas else ""
        if todas and mas: sig += f"<NextVersionIdMarker>{ultima[1]}</NextVersionIdMarker>"
        x = f'<?xml version="1.0" encoding="UTF-8"?><{raiz}><Name>{cubo}</Name><Prefix>{n(pre)}</Prefix><MaxKeys>{tope}</MaxKeys>{"<EncodingType>url</EncodingType>" if url else ""}<IsTruncated>{str(mas).lower()}</IsTruncated>{sig}{"".join(filas)}{"".join(carpetas)}</{raiz}>'
        self.responder(200, x.encode("utf-8", "surrogatepass"), Content_Type="application/xml")

    do_GET = do_PUT = do_HEAD = do_DELETE = do_POST = atender


ThreadingHTTPServer.daemon_threads = True
ThreadingHTTPServer.request_queue_size = 128   # con 5, lo de siempre, se cortan las conexiones que llegan a la vez
ThreadingHTTPServer(("127.0.0.1", int(sys.argv[1])), H).serve_forever()
