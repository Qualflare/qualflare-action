"""A stand-in for the Qualflare API, so the workflow needs no token.

Accepts every upload on 127.0.0.1 and writes one line per request to the log
file given as the second argument.

Usage: python stub-api.py <port> <log file>
"""

import http.server
import sys


class Handler(http.server.BaseHTTPRequestHandler):
    def do_POST(self):
        self.rfile.read(int(self.headers.get("Content-Length", 0)))
        with open(sys.argv[2], "a", encoding="utf-8") as log:
            log.write(f"{self.path} {self.headers.get('Authorization')}\n")
        self.send_response(200)
        self.end_headers()
        self.wfile.write(b'{"seq":1}')


http.server.HTTPServer(("127.0.0.1", int(sys.argv[1])), Handler).serve_forever()
