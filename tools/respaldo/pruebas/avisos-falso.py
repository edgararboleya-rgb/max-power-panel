"""healthchecks.io de mentira: anota cada aviso. Uso: avisos-falso.py PUERTO ARCHIVO"""
import sys
from http.server import BaseHTTPRequestHandler, HTTPServer

class H(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_GET(self):
        with open(sys.argv[2], "a") as f: f.write(self.path + "\n")
        self.send_response(200); self.end_headers(); self.wfile.write(b"OK")

HTTPServer(("127.0.0.1", int(sys.argv[1])), H).serve_forever()
