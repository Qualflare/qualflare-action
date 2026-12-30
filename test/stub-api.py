"""A stand-in for the Qualflare API, so the workflow needs no token.

Accepts every upload on 127.0.0.1 as launch 1, returns that launch, and writes
one line per request to the log file given as the second argument.

Usage: python stub-api.py <port> <log file>
"""

import http.server
import sys


URL = "https://app.example.com/project/myapp/launches?p=launch&p.seq=1"


class Handler(http.server.BaseHTTPRequestHandler):
    def do_POST(self):
        self.rfile.read(int(self.headers.get("Content-Length", 0)))
        self.answer(200, '{"seq":1,"url":"%s"}' % URL)

    def do_GET(self):
        if self.path == "/api/v1/launch/1":
            self.answer(200, '{"seq":1,"url":"%s","totalCount":2,"passedCount":2}' % URL)
        else:
            self.answer(404, "{}")

    def answer(self, status, body):
        with open(sys.argv[2], "a", encoding="utf-8") as log:
            log.write(f"{self.path} {self.headers.get('Authorization')}\n")
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(body.encode())


http.server.HTTPServer(("127.0.0.1", int(sys.argv[1])), Handler).serve_forever()
