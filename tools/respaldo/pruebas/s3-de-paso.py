"""Se pone delante de un S3 de prueba y le pasa todo, menos una cosa:
  calla   al pedir las versiones, quita lo escondido y lo tapado: como si no hubiera nada debajo;
  corta   el "config", la primera llave y la primera copia que se suben quedan guardados, pero
          la respuesta se pierde (un corte de internet): restic los sube otra vez;
  tope    deja bajar 40 archivos y luego contesta que se llegó al límite de gasto de la cuenta;
  falla   al bajar una versión de lo que se llama NOMBRE contesta siempre 500.
Uso: s3-de-paso.py PUERTO PUERTO_DEL_S3 calla|corta|tope|falla [NOMBRE]"""
import http.client, re, sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

aqui, destino, modo = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3]
cortado, bajados = [], []


class H(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    wbufsize = 1 << 16
    def log_message(self, *a): pass

    def pasar(self):
        cuerpo = self.rfile.read(int(self.headers.get("Content-Length") or 0))
        if modo == "tope" and self.command == "GET" and "versionId=" in self.path:
            bajados.append(1)
            if len(bajados) > 40:
                datos = b"<Error><Code>AccessDenied</Code><Message>Cannot download file, download bandwidth or transaction (Class B) cap exceeded. See the Caps &amp; Alerts page to increase your cap.</Message></Error>"
                self.send_response_only(403, "Forbidden"); self.send_header("Content-Length", str(len(datos))); self.end_headers(); self.wfile.write(datos); return
        if modo == "falla" and self.command == "GET" and "versionId=" in self.path and sys.argv[4] in self.path:
            self.send_response_only(500, "Internal Server Error"); self.send_header("Content-Length", "0"); self.end_headers(); return
        c = http.client.HTTPConnection("127.0.0.1", destino, timeout=60)
        c.putrequest(self.command, self.path, skip_host=True, skip_accept_encoding=True)
        for k, v in self.headers.items(): c.putheader(k, v)
        c.endheaders(cuerpo or None)
        r = c.getresponse(); datos = r.read(); c.close()
        que = re.search(r"/(config$|keys/|snapshots/)", self.path.split("?")[0])
        if modo == "corta" and self.command == "PUT" and que and que[1] not in cortado and r.status == 200:
            cortado.append(que[1]); self.close_connection = True; self.connection.close(); return
        if modo == "calla" and b"<ListVersionsResult" in datos:
            datos = re.sub(rb"<DeleteMarker>.*?</DeleteMarker>", b"", datos, flags=re.S)
            datos = re.sub(rb"<Version>(?:(?!</Version>).)*<IsLatest>false</IsLatest>.*?</Version>", b"", datos, flags=re.S)
        self.send_response_only(r.status, r.reason)
        largo = r.getheader("Content-Length") if self.command == "HEAD" else None
        for k, v in r.getheaders():
            if k.lower() not in ("transfer-encoding", "content-length", "connection"): self.send_header(k, v)
        self.send_header("Content-Length", largo or str(len(datos))); self.end_headers()
        if self.command != "HEAD": self.wfile.write(datos)

    do_GET = do_PUT = do_HEAD = do_DELETE = do_POST = pasar


ThreadingHTTPServer.daemon_threads = True
ThreadingHTTPServer.request_queue_size = 128
ThreadingHTTPServer(("127.0.0.1", aqui), H).serve_forever()
