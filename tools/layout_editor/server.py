import argparse
import json
import mimetypes
import sys
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from tempfile import TemporaryDirectory
from threading import Lock
from urllib.parse import parse_qs, unquote

if not __package__:
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from bake import map_seed, paths
from tools.layout_editor.export import (
    DRAFT_NAME, draft_baseline, drawn_layout, exit_touches, export_draft, export_layout, overlap_groups, read_moves,
    room_details, text_field,
)

EXPORT_LOCK = Lock()


def draft_path(directory, name):
    if not DRAFT_NAME.fullmatch(name):
        raise ValueError("draft names may contain only letters, digits, dashes and underscores")
    path = directory / f"{name}.json"
    if path.is_symlink():
        raise PermissionError("draft path is a symbolic link")
    return path


def save_draft(path, document, layout_path, map_path):
    frame = document.get("frame")
    if not isinstance(frame, dict):
        raise ValueError("frame must be an object")
    moves = read_moves(document)
    baseline = draft_baseline(paths.read_json(layout_path), moves, map_seed.read_cached(map_path)) if moves else {
        "touching_exits": [], "sized_rooms": [],
    }
    draft = {
        "name": path.stem,
        "open": text_field(document, "open"),
        "frame": frame,
        "note": text_field(document, "note"),
        "words": text_field(document, "words"),
        "moves": [{"key": key, **move} for key, move in moves.items()],
        "saved": datetime.now(timezone.utc).isoformat(timespec="microseconds"),
        **baseline,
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
        self.map_path = map_path if map_path is not None else paths.map_path()
        self.root = Path(root)
        self.assets = self.root / "tools/layout_editor"
        super().__init__((bind, port), LayoutEditorHandler)

    def open_layout(self, name):
        if not name.strip():
            raise ValueError("an open name is required")
        with EXPORT_LOCK:
            return export_layout(self.layout_path, name, self.map_path, root=self.root)

    def room_details(self, key):
        with EXPORT_LOCK:
            return room_details(key, self.map_path, root=self.root)

    def export_draft(self, name):
        source = draft_path(self.drafts, name)
        out = self.root / "tools/place_by_hand" / f"layout_editor_{name}.json"
        with EXPORT_LOCK:
            result = export_draft(source, out, self.map_path, root=self.root, layout_path=self.layout_path)
        return {**result, **{field: Path(result[field]).relative_to(self.root).as_posix() for field in ("path", "overlay")}}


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
        elif method == "GET" and route == "/api/room":
            keys = parse_qs(query, keep_blank_values=True).get("key", [])
            if len(keys) != 1 or not keys[0].strip():
                raise ValueError("provide one room key")
            self.send_json(self.server.room_details(keys[0]))
        elif method == "GET" and route == "/api/drafts":
            self.send_json(list_drafts(self.server.drafts))
        elif route.startswith("/api/drafts/") and method in ("GET", "PUT"):
            path = draft_path(self.server.drafts, route.removeprefix("/api/drafts/"))
            if method == "GET":
                draft = paths.read_json(path)
            else:
                document = self.read_document()
                with EXPORT_LOCK:
                    draft = save_draft(path, document, self.server.layout_path, self.server.map_path)
            self.send_json(draft)
        elif method == "POST" and route.startswith("/api/export/"):
            self.send_json(self.server.export_draft(route.removeprefix("/api/export/")))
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
