# tier: fast
import json
from datetime import datetime
from http.client import HTTPResponse
from http.server import ThreadingHTTPServer
from urllib.parse import urlencode

import pytest

from bake import map_seed
from test_layout_editor_export import make_room, write_json, write_ticket
from test_layout_editor_page import MemoryConnection
from tools.layout_editor.export import check_after, export_draft
from tools.layout_editor.server import LayoutEditorHandler, LayoutEditorServer

SPACE = "space:glass"
DISPLAY = "The Glass Caves"
WEST = "mume:81010"
EAST = "mm:102"
FAR = "mm:103"
ABOVE = "mm:104"


@pytest.fixture
def editor(tmp_path, monkeypatch):
    seed_path = tmp_path / "seed"
    map_seed.write(seed_path, map_seed.Seed([], [
        make_room(101, WEST, "Western Ledge", [("east", [102, 103], ["EXIT"]), ("up", [104], ["EXIT"])]),
        make_room(102, EAST, "Eastern Ledge"),
        make_room(103, FAR, "Far Landing"),
        make_room(104, ABOVE, "Upper Landing"),
    ], []))
    layout = tmp_path / "layout.json"
    write_json(layout, {
        "spaces": {SPACE: {"display": DISPLAY}},
        "rooms": {
            101: [SPACE, SPACE, "(0, 0)", 0, "(1, 1)", False],
            102: [SPACE, SPACE, "(1, 0)", 0, "(1, 1)", False],
            103: [SPACE, SPACE, "(2, 0)", 0, "(0.5, 0.5)", False],
            104: [SPACE, SPACE, "(0, 0)", 1, "(1, 1)", False],
        },
    })
    assets = tmp_path / "tools/layout_editor"
    page = assets / "page"
    page.mkdir(parents=True)
    (page / "index.html").write_text("<p>Layout editor</p>", encoding="utf-8")
    (page / "editor.js").write_text("export {};", encoding="utf-8")
    vendor = assets / "vendor"
    vendor.mkdir()
    (vendor / "three.js").write_text("export {};", encoding="utf-8")
    (page / "outside.json").symlink_to(layout)
    write_ticket(tmp_path, 31, "open", f"Widen {WEST} and {ABOVE}.", title="Widen the ledges — both storeys")
    monkeypatch.setenv("MUME_STORAGE", str(tmp_path / "storage"))
    monkeypatch.setattr(ThreadingHTTPServer, "__init__", lambda self, address, handler: None)
    return LayoutEditorServer(layout, root=tmp_path, map_path=seed_path)


def request(editor, method, route, document=None):
    body = json.dumps(document).encode("utf-8") if document is not None else b""
    headers = (f"{method} {route} HTTP/1.1\r\nHost: localhost\r\n"
               f"Content-Type: application/json\r\nContent-Length: {len(body)}\r\n\r\n")
    connection = MemoryConnection(headers.encode() + body)
    LayoutEditorHandler(connection, ("127.0.0.1", 0), editor)
    response = HTTPResponse(MemoryConnection(connection.output))
    response.begin()
    data = response.read()
    if response.getheader("Content-Type") == "application/json":
        data = json.loads(data)
    return response.status, data


def open_layout(editor):
    status, data = request(editor, "GET", "/api/open?" + urlencode({"name": DISPLAY}))
    assert status == 200
    return data


def move(key, x, y=0, storey=0, w=0.5, h=0.5):
    return {"key": key, "x": x, "y": y, "storey": storey, "w": w, "h": h}


def test_open_and_serve_static_files(editor):
    view = open_layout(editor)
    assert view["open"] == {"requested": DISPLAY, "kind": "space", "id": SPACE, "name": DISPLAY}
    assert view["frame"] == {"id": SPACE, "kind": "space", "grid": 1.0}
    assert view["storeys"] == [0, 1]
    assert [room["key"] for room in view["rooms"]] == [WEST, EAST, FAR, ABOVE]
    assert view["mapedit_titles"] == {"MAPEDIT.31": "Widen the ledges — both storeys"}
    assert [room["key"] for room in view["rooms"] if "MAPEDIT.31" in room["mapedits"]] == [WEST, ABOVE]
    assert request(editor, "GET", "/") == (200, b"<p>Layout editor</p>")
    assert request(editor, "GET", "/editor.js?v=1") == (200, b"export {};")
    assert request(editor, "GET", "/vendor/three.js") == (200, b"export {};")
    status, error = request(editor, "GET", "/api/open?name=missing")
    assert status == 400
    assert "unknown space or area" in error["error"]


def test_save_list_and_load_drafts(editor):
    assert request(editor, "GET", "/api/drafts") == (200, [])
    document = {
        "open": DISPLAY,
        "frame": open_layout(editor)["frame"],
        "note": "Try a narrower ledge",
        "words": "  Squeeze the ledge.\nKeep the stairs, please. é\n",
        "moves": [move(EAST, 0.25)],
    }
    status, first = request(editor, "PUT", "/api/drafts/first-draft_1", document)
    assert status == 200
    assert datetime.fromisoformat(first["saved"]).utcoffset().total_seconds() == 0
    assert first == {**document, "name": "first-draft_1", "saved": first["saved"],
                     "touching_exits": [{"from": WEST, "to": EAST, "dir": "e", "ud": False, "touching": True}],
                     "sized_rooms": []}
    assert request(editor, "GET", "/api/drafts/first-draft_1") == (200, first)

    status, second = request(editor, "PUT", "/api/drafts/second", {**document, "moves": []})
    assert status == 200
    assert request(editor, "GET", "/api/drafts") == (200, [
        {"name": "second", "open": DISPLAY, "saved": second["saved"], "moves": 0},
        {"name": "first-draft_1", "open": DISPLAY, "saved": first["saved"], "moves": 1},
    ])
    drafts = editor.drafts
    assert sorted(path.name for path in drafts.iterdir()) == ["first-draft_1.json", "second.json"]
    assert json.loads((drafts / "first-draft_1.json").read_text(encoding="utf-8")) == first

    status, updated = request(editor, "PUT", "/api/drafts/first-draft_1", {**first, "note": "Revised"})
    assert status == 200
    assert updated["saved"] != first["saved"]
    assert request(editor, "GET", "/api/drafts/first-draft_1") == (200, updated)


@pytest.mark.parametrize(("method", "route", "expected"), [
    ("PUT", "/api/drafts/bad%20name", 400),
    ("GET", "/api/drafts/%2e%2e%2Flayout", 400),
    ("GET", "/api/drafts/missing", 404),
    ("GET", "/%2e%2e/vendor/three.js", 403),
    ("GET", "/vendor/%2e%2e/page/index.html", 403),
    ("GET", "/outside.json", 403),
])
def test_errors_are_json(editor, method, route, expected):
    status, error = request(editor, method, route)
    assert status == expected
    assert isinstance(error["error"], str)


def test_check_uses_footprints_and_exported_exits(editor):
    assert request(editor, "POST", "/api/check", {"open": DISPLAY, "moves": []}) == (
        200, {"overlaps": [], "broken": [], "joined": []},
    )
    document = {"open": DISPLAY, "moves": [move(EAST, 0.25), move(FAR, 0.75)]}
    assert request(editor, "POST", "/api/check", document) == (200, {
        "overlaps": [[EAST, WEST]],
        "broken": [{"from": WEST, "to": EAST, "dir": "e", "ud": False, "touching": False}],
        "joined": [{"from": WEST, "to": FAR, "dir": "e", "ud": False, "touching": True}],
    })
    view = open_layout(editor)
    assert next(room for room in view["rooms"] if room["key"] == EAST)["x"] == 1
    status, error = request(editor, "POST", "/api/check", {"open": DISPLAY, "moves": [move("mm:999", 0)]})
    assert status == 400
    assert "outside the opened layout" in error["error"]


def test_export_writes_a_saved_draft_and_its_overlay(editor):
    document = {"open": DISPLAY, "frame": open_layout(editor)["frame"], "note": "Try a squeeze",
                "words": "  Keep it reachable.\n", "moves": [move(EAST, 0.75)]}
    route = "/api/export/ledge"
    assert request(editor, "POST", route)[0] == 404
    assert request(editor, "PUT", "/api/drafts/ledge", document)[0] == 200
    status, result = request(editor, "POST", route)
    assert status == 200
    assert result["path"] == "tools/place_by_hand/layout_editor_ledge.json"
    assert result["overlay"] == "tools/place_by_hand/layout_editor_ledge.overlay.json"
    spec = editor.root / result["path"]
    assert json.loads(spec.read_text())["rooms"] == result["lines"]
    assert json.loads((editor.root / result["overlay"]).read_text())["rooms"][EAST]["local"]["space"] == SPACE
    assert request(editor, "POST", route) == (200, result)

    unrelated = '{"name": "another-tool", "who": "the user"}\n'
    spec.write_text(unrelated, encoding="utf-8")
    assert request(editor, "POST", route)[0] == 403
    assert spec.read_text() == unrelated
    assert request(editor, "POST", "/api/export/%2e%2e%2Fledge")[0] == 400


def test_saved_draft_carries_the_before_layout_for_the_cli(editor):
    document = {"open": DISPLAY, "frame": open_layout(editor)["frame"], "note": "", "words": "",
                "moves": [move(EAST, 0.25), move(FAR, 2, w=1, h=1)]}
    status, saved = request(editor, "PUT", "/api/drafts/ledge", document)
    assert status == 200
    assert saved["sized_rooms"] == [FAR]
    source = editor.drafts / "ledge.json"
    result = export_draft(source, editor.root / "ledge.json", editor.map_path, root=editor.root)
    assert result["lines"][1]["size"] == [1, 1]

    layout = json.loads(editor.layout_path.read_text())
    layout["rooms"]["102"][2:5] = ["(0.25, 0)", 0, "(0.5, 0.5)"]
    layout["rooms"]["103"][4] = "(1, 1)"
    after = editor.root / "after.json"
    write_json(after, layout)
    report = check_after(source, after, editor.map_path)
    assert all(placement["equal"] for placement in report["placements"])
    assert report["baseline_available"]
    assert report["broken"] == [{"from": WEST, "to": EAST, "dir": "e", "ud": False, "touching": False}]
