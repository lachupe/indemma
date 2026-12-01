#!/usr/bin/env python3
"""Serve the exported build locally; no external server dependencies."""
import argparse
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--port', type=int, default=8060)
args = parser.parse_args()
build = Path(__file__).resolve().parents[1] / 'build/web'
if not (build / 'index.html').is_file():
    parser.error('Build missing. Run tools/export_web.sh first.')


class Handler(SimpleHTTPRequestHandler):
    extensions_map = {**SimpleHTTPRequestHandler.extensions_map, '.wasm': 'application/wasm', '.pck': 'application/octet-stream'}

    def end_headers(self):
        self.send_header('Cache-Control', 'no-cache')
        super().end_headers()


with ThreadingHTTPServer(('127.0.0.1', args.port), partial(Handler, directory=str(build))) as server:
    print(f'MUME browser build: http://127.0.0.1:{args.port} (Ctrl-C to stop)', flush=True)
    server.serve_forever()
