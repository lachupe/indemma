"""The status board as a page (FEAT.583, step 2): the blocks of tools/status_board.py in a browser, read-only.

    tools/status.py page [--port=N] [--bind=ADDRESS] [--rows=N]    serve it (default 127.0.0.1:8583)
    tools/status.py page --out=FILE                                 write it once
"""
import datetime
import html
import http.server
import threading

import status_board
import status_store

PORT = 8583
BIND = "127.0.0.1"
FRESH_SECONDS = 60
SINCE_HOURS = 24
STYLE = """
:root { color-scheme: light dark; --edge: #8884; --warn: #c2410c; }
body { font: 15px/1.45 system-ui, sans-serif; margin: 0 auto; max-width: 70rem; padding: 0.75rem; }
header { display: flex; flex-wrap: wrap; gap: 0.5rem 1rem; align-items: baseline; }
h1 { font-size: 1.15rem; margin: 0; }
h2 { font-size: 1rem; margin: 0 0 0.4rem; }
nav a { margin-right: 0.75rem; }
section { border: 1px solid var(--edge); border-radius: 8px; padding: 0.6rem 0.8rem; margin: 0.75rem 0; }
section.lost { border-color: var(--warn); }
section.lost h2 { color: var(--warn); }
pre { font: 13px/1.4 ui-monospace, monospace; margin: 0; overflow-x: auto; white-space: pre; }
.note { color: var(--warn); }
"""


def anchor(title: str) -> str:
    return "".join(c if c.isalnum() else "-" for c in title.split("(")[0].split(":")[0].strip().lower()).strip("-")


def page(board: dict, now: datetime.datetime, since: datetime.datetime | None = None, rows: int = 12) -> str:
    found = status_board.blocks(board, now, since, rows)
    head, rest = found[0][1], found[1:]
    out = ["<!DOCTYPE html>", '<html lang="en"><head><meta charset="utf-8">',
           '<meta name="viewport" content="width=device-width, initial-scale=1">',
           f'<meta http-equiv="refresh" content="{FRESH_SECONDS}">', "<title>Indemma status</title>", f"<style>{STYLE}</style></head><body>",
           f"<header><h1>{html.escape(head[0]) if head else 'Indemma status'}</h1><nav>"]
    out += [f'<a href="#{anchor(title)}">{html.escape(title.split("(")[0].split(":")[0].strip())}</a>' for title, _ in rest]
    out.append("</nav></header>")
    out += [f'<p class="note">{html.escape(line.strip())}</p>' for line in head[1:]]
    for title, said in rest:
        kind = ' class="lost"' if title.startswith("lost") else ""
        out.append(f'<section id="{anchor(title)}"{kind}><h2>{html.escape(title)}</h2><pre>{html.escape(chr(10).join(said))}</pre></section>')
    out.append("</body></html>")
    return "\n".join(out) + "\n"


class Source:
    def __init__(self, collect=status_board.collect, rows: int = 12, fresh: float = FRESH_SECONDS):
        self.collect, self.rows, self.fresh = collect, rows, fresh
        self.lock = threading.Lock()
        self.made: tuple[datetime.datetime, str] | None = None

    def text(self) -> str:
        with self.lock:
            now = status_store.now()
            if not self.made or (now - self.made[0]).total_seconds() >= self.fresh:
                self.made = (now, page(self.collect(), now, now - datetime.timedelta(hours=SINCE_HOURS), self.rows))
            return self.made[1]


def handler(source: Source) -> type:
    class Page(http.server.BaseHTTPRequestHandler):
        def do_GET(self):
            if self.path.split("?")[0] != "/":
                self.send_error(404)
                return
            body = source.text().encode()
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(body)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, *args):
            pass

    return Page


def server(source: Source, bind: str = BIND, port: int = PORT) -> http.server.ThreadingHTTPServer:
    return http.server.ThreadingHTTPServer((bind, port), handler(source))
