"""A tiny stand-in for a Supabase REST table, used by tests/meta_smoke.gd (and to try a web build's online board).

Run: python3 tests/mock_supabase.py PORT KEY
Accepts POST /rest/v1/scores (JSON row) and GET /rest/v1/scores?board=eq.X&order=score.desc,time.asc&limit=N,
and checks the `apikey` header like the real service does. Rows are kept in memory only.
"""
import json
import sys
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import parse_qs, urlparse

PORT = int(sys.argv[1])
KEY = sys.argv[2]
ROWS = []
FIELDS = {"board": str, "name": str, "score": int, "time": int, "fists": bool}


class Handler(BaseHTTPRequestHandler):
    def _reply(self, code, payload=None):
        body = b"" if payload is None else json.dumps(payload).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self._cors()
        self.end_headers()
        self.wfile.write(body)

    def _cors(self):
        # Browsers (the web build) ask first; Supabase answers the same way.
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Headers", "apikey, authorization, content-type, prefer")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")

    def do_OPTIONS(self):
        self.send_response(204)
        self._cors()
        self.end_headers()

    def _authorized(self):
        if self.headers.get("apikey") != KEY:
            self._reply(401, {"message": "Invalid API key"})
            return False
        auth = self.headers.get("Authorization")
        if KEY.startswith("eyJ") and auth != "Bearer " + KEY:
            self._reply(401, {"message": "Missing bearer token"})
            return False
        return True

    def do_POST(self):
        if urlparse(self.path).path != "/rest/v1/scores" or not self._authorized():
            if not self.wfile.closed and urlparse(self.path).path != "/rest/v1/scores":
                self._reply(404)
            return
        row = json.loads(self.rfile.read(int(self.headers.get("Content-Length", 0))))
        if set(row) != set(FIELDS) or any(not isinstance(row[k], t) for k, t in FIELDS.items()):
            self._reply(400, {"message": "bad row", "row": row})
            return
        ROWS.append(row)
        self._reply(201)

    def do_GET(self):
        url = urlparse(self.path)
        if url.path == "/health":
            self._reply(200, {"ok": True})
            return
        if url.path != "/rest/v1/scores" or not self._authorized():
            return
        query = parse_qs(url.query)
        board = query.get("board", ["eq."])[0].removeprefix("eq.")
        limit = int(query.get("limit", ["10"])[0])
        if query.get("order", [""])[0] != "score.desc,time.asc":
            self._reply(400, {"message": "unexpected order"})
            return
        rows = sorted((r for r in ROWS if r["board"] == board), key=lambda r: (-r["score"], r["time"]))[:limit]
        fields = query.get("select", ["*"])[0].split(",")
        self._reply(200, [{k: r[k] for k in fields} for r in rows])

    def log_message(self, *args):
        pass


HTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
