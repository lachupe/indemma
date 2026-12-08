import argparse
import json
import math
import mimetypes
import re
import sys
from collections import defaultdict
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from tempfile import TemporaryDirectory
from threading import Lock
from urllib.parse import parse_qs, unquote

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from bake import paths
from bake.drawn_sides import EPS
from tools.layout_editor.export import drawn_layout, exit_touches, export_layout, footprints_overlap

DRAFT_NAME = re.compile(r"[A-Za-z0-9_-]+")
MOVE_FIELDS = ("x", "y", "storey", "w", "h")
EXPORT_LOCK = Lock()


def text_field(document, field):
    value = document.get(field)
    if not isinstance(value, str):
        raise ValueError(f"{field} must be a string")
    return value


def draft_path(directory, name):
    if not DRAFT_NAME.fullmatch(name):
        raise ValueError("draft names may contain only letters, digits, dashes and underscores")
    path = directory / f"{name}.json"
    if path.is_symlink():
        raise PermissionError("draft path is a symbolic link")
    return path


def read_moves(document):
    moves = document.get("moves")
    if not isinstance(moves, list):
        raise ValueError("moves must be a list")
    by_key = {}
    for move in moves:
        if not isinstance(move, dict):
            raise ValueError("each move must be an object")
        key = text_field(move, "key")
        if not key or key in by_key:
            raise ValueError("move keys must be nonempty and unique")
        fields = {}
        for field in MOVE_FIELDS:
            value = move.get(field)
            if type(value) not in (int, float) or not math.isfinite(value):
                raise ValueError(f"move {key!r} needs a finite {field}")
            fields[field] = value
        if fields["storey"] % 1 or fields["w"] <= 0 or fields["h"] <= 0:
            raise ValueError(f"move {key!r} needs an integer storey and positive dimensions")
        by_key[key] = fields
    return by_key


def save_draft(path, document):
    frame = document.get("frame")
    if not isinstance(frame, dict):
        raise ValueError("frame must be an object")
    draft = {
        "name": path.stem,
        "open": text_field(document, "open"),
        "frame": frame,
        "note": text_field(document, "note"),
        "words": text_field(document, "words"),
        "moves": [{"key": key, **move} for key, move in read_moves(document).items()],
        "saved": datetime.now(timezone.utc).isoformat(timespec="microseconds"),
    }
    data = json.dumps(draft, allow_nan=False, indent=2) + "\n"
    path.parent.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(dir=path.parent, prefix=".layout-draft-") as directory:
        temporary = Path(directory) / path.name
        temporary.write_text(data, encoding="utf-8")
        temporary.replace(path)
    return draft


def list_drafts(directory):
    drafts = []
    for path in directory.glob("*.json"):
        if not DRAFT_NAME.fullmatch(path.stem) or path.is_symlink() or not path.is_file():
            continue
        draft = paths.read_json(path)
        drafts.append({
            "name": path.stem,
            "open": draft["open"],
            "saved": draft["saved"],
            "moves": len(draft["moves"]),
        })
    return sorted(drafts, key=lambda draft: (draft["saved"], draft["name"]), reverse=True)


def overlap_groups(drawn):
    by_storey = defaultdict(list)
    for key in drawn.ids():
        by_storey[drawn.cell(key)[2]].append(key)

    neighbors = defaultdict(set)
    for keys in by_storey.values():
        active = []
        for key in sorted(keys, key=lambda key: drawn.rect(key)[0]):
            rect = drawn.rect(key)
            west, _, width, _ = rect
            active = [(east, other) for east, other in active if east - west > EPS]
            for _, other_key in active:
                if footprints_overlap(rect, drawn.rect(other_key)):
                    neighbors[key].add(other_key)
                    neighbors[other_key].add(key)
            active.append((west + width, key))

    groups = []
    remaining = set(neighbors)
    while remaining:
        pending = [remaining.pop()]
        group = []
        while pending:
            key = pending.pop()
            group.append(key)
            unseen = neighbors[key] & remaining
            remaining.difference_update(unseen)
            pending.extend(unseen)
        groups.append(sorted(group))
    return sorted(groups)


def check_moves(view, moves):
    rooms = {room["key"]: room for room in view["rooms"]}
    for key, move in moves.items():
        if key not in rooms:
            raise ValueError(f"room {key!r} is outside the opened layout")
        rooms[key] = {**rooms[key], **move}

    drawn = drawn_layout(rooms)
    report = {"overlaps": overlap_groups(drawn), "broken": [], "joined": []}
    for way in view["exits"]:
        touching = exit_touches(drawn, way["from"], way["to"], way["dir"])
        if touching != way["touching"]:
            report["joined" if touching else "broken"].append({**way, "touching": touching})
    return report


class LayoutEditorServer(ThreadingHTTPServer):
    def __init__(self, layout_path, *, port=8765, drafts=None, bind="127.0.0.1",
                 map_path=None, root=Path(paths.ROOT)):
        self.layout_path = layout_path
        self.drafts = Path(drafts) if drafts is not None else Path(paths.storage()) / "layout-drafts"
        self.map_path = map_path
        self.root = Path(root)
        self.assets = self.root / "tools/layout_editor"
        super().__init__((bind, port), LayoutEditorHandler)

    def open_layout(self, name):
        if not name.strip():
            raise ValueError("an open name is required")
        with EXPORT_LOCK:
            return export_layout(self.layout_path, name, self.map_path, root=self.root)


class LayoutEditorHandler(BaseHTTPRequestHandler):
    def reply(self, body, content_type, status=200):
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def send_json(self, data, status=200):
        body = json.dumps(data, allow_nan=False).encode("utf-8")
        self.reply(body, "application/json", status)

    def send_error(self, code, message=None, explain=None):
        if code == 501:
            code, message = 405, "method not allowed"
        self.send_json({"error": message or self.responses[code][0]}, code)

    def read_document(self):
        length = int(self.headers.get("Content-Length", "0"))
        if length <= 0:
            raise ValueError("a JSON body is required")
        document = json.loads(self.rfile.read(length).decode("utf-8"))
        if not isinstance(document, dict):
            raise ValueError("the JSON body must be an object")
        return document

    def serve_asset(self, route):
        if route == "/":
            route = "/index.html"
        vendor = route.startswith("/vendor/")
        base = (self.server.assets / ("vendor" if vendor else "page")).resolve()
        relative = route.removeprefix("/vendor/" if vendor else "/")
        if ".." in relative.split("/") or "\\" in relative:
            raise PermissionError("static path is outside the allowed folder")
        path = (base / relative).resolve()
        if not path.is_relative_to(base):
            raise PermissionError("static path is outside the allowed folder")
        if not path.is_file():
            raise FileNotFoundError("static file not found")
        mime_type = mimetypes.guess_type(path)[0] or "application/octet-stream"
        self.reply(path.read_bytes(), mime_type)

    def dispatch(self, route, query):
        method = self.command
        if method == "GET" and route == "/api/open":
            names = parse_qs(query, keep_blank_values=True).get("name", [])
            if len(names) != 1:
                raise ValueError("provide one name to open")
            self.send_json(self.server.open_layout(names[0]))
        elif method == "GET" and route == "/api/drafts":
            self.send_json(list_drafts(self.server.drafts))
        elif route.startswith("/api/drafts/") and method in ("GET", "PUT"):
            path = draft_path(self.server.drafts, route.removeprefix("/api/drafts/"))
            draft = paths.read_json(path) if method == "GET" else save_draft(path, self.read_document())
            self.send_json(draft)
        elif method == "POST" and route == "/api/check":
            document = self.read_document()
            view = self.server.open_layout(text_field(document, "open"))
            self.send_json(check_moves(view, read_moves(document)))
        elif method == "GET" and not route.startswith("/api/"):
            self.serve_asset(route)
        else:
            self.send_error(404)

    def handle_editor_request(self):
        path, _, query = self.path.partition("?")
        try:
            self.dispatch(unquote(path), query)
        except FileNotFoundError as error:
            self.send_error(404, str(error))
        except PermissionError as error:
            self.send_error(403, str(error))
        except (ValueError, KeyError, TypeError, OSError, OverflowError) as error:
            self.send_error(400, str(error))

    do_GET = do_PUT = do_POST = handle_editor_request


def main(argv=None):
    parser = argparse.ArgumentParser(description="Serve the local Indemma layout editor")
    parser.add_argument("--layout", type=Path, required=True)
    parser.add_argument("--port", type=int, default=8765)
    parser.add_argument("--drafts", type=Path)
    parser.add_argument("--bind", default="127.0.0.1")
    args = parser.parse_args(argv)
    with LayoutEditorServer(args.layout, port=args.port, drafts=args.drafts, bind=args.bind) as server:
        print(f"Layout editor at http://{args.bind}:{server.server_port}/", flush=True)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass


if __name__ == "__main__":
    main()
