# tier: fast
import json
import os
import unittest
from datetime import datetime
from http.client import HTTPResponse
from http.server import ThreadingHTTPServer
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest import mock
from urllib.parse import urlencode

from bake.shared import map_seed
from tests.test_layout_editor_export import make_room, write_json, write_ticket
from tests.test_layout_editor_page import MemoryConnection
from tools.layout_editor.export import check_after, export_draft
from tools.layout_editor.server import LayoutEditorHandler, LayoutEditorServer

SPACE = "space:glass"
DISPLAY = "The Glass Caves"
WEST = "mume:81010"
EAST = "mm:102"
FAR = "mm:103"
ABOVE = "mm:104"


def move(key, x, y=0, storey=0, w=0.5, h=0.5):
    return {"key": key, "x": x, "y": y, "storey": storey, "w": w, "h": h}


class LayoutEditorServerTests(unittest.TestCase):
    def setUp(self):
        directory = TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        root = Path(directory.name)
        seed_path = root / "seed"
        map_seed.write(seed_path, map_seed.Seed([], [
            make_room(101, WEST, "Western Ledge", [
                ("east", [102, 103, 102], ["EXIT"]), ("up", [104], ["EXIT"]),
                ("north", [103], ["NO_EXIT"]), ("down", [], ["EXIT"]),
            ], description="A narrow ledge.\nThe cavern opens below."),
            make_room(102, EAST, "Eastern Ledge"),
            make_room(103, FAR, "Far Landing"),
            make_room(104, ABOVE, "Upper Landing"),
        ], []))
        layout = root / "layout.json"
        write_json(layout, {
            "spaces": {SPACE: {"display": DISPLAY}},
            "rooms": {
                101: [SPACE, SPACE, "(0, 0)", 0, "(1, 1)", False],
                102: [SPACE, SPACE, "(1, 0)", 0, "(1, 1)", False],
                103: [SPACE, SPACE, "(2, 0)", 0, "(0.5, 0.5)", False],
                104: [SPACE, SPACE, "(0, 0)", 1, "(1, 1)", False],
            },
        })
        assets = root / "tools/layout_editor"
        page = assets / "page"
        page.mkdir(parents=True)
        (page / "index.html").write_text("<p>Layout editor</p>", encoding="utf-8")
        (page / "editor.js").write_text("export {};", encoding="utf-8")
        vendor = assets / "vendor"
        vendor.mkdir()
        (vendor / "three.js").write_text("export {};", encoding="utf-8")
        (page / "outside.json").symlink_to(layout)
        write_ticket(root, 31, "open", f"Widen {WEST} and {ABOVE}.", title="Widen the ledges — both storeys")
        write_json(root / "data/overlays/layout_hand.json", {"rooms": {WEST: {"local": {"space": SPACE}}}})
        with (
            mock.patch.dict(os.environ, {"MUME_STORAGE": str(root / "storage")}),
            mock.patch.object(ThreadingHTTPServer, "__init__", return_value=None),
        ):
            self.editor = LayoutEditorServer(layout, root=root, map_path=seed_path)

    def request(self, method, route, document=None):
        body = json.dumps(document).encode("utf-8") if document is not None else b""
        headers = (f"{method} {route} HTTP/1.1\r\nHost: localhost\r\n"
                   f"Content-Type: application/json\r\nContent-Length: {len(body)}\r\n\r\n")
        connection = MemoryConnection(headers.encode() + body)
        LayoutEditorHandler(connection, ("127.0.0.1", 0), self.editor)
        response = HTTPResponse(MemoryConnection(connection.output))
        response.begin()
        data = response.read()
        if response.getheader("Content-Type") == "application/json":
            data = json.loads(data)
        return response.status, data

    def open_layout(self):
        status, data = self.request("GET", "/api/open?" + urlencode({"name": DISPLAY}))
        self.assertEqual(status, 200)
        return data

    def test_open_and_serve_static_files(self):
        self.assertEqual(self.request("GET", "/health"), (200, {"editor": "layout-editor"}))
        view = self.open_layout()
        self.assertEqual(view["open"], {"requested": DISPLAY, "kind": "space", "id": SPACE, "name": DISPLAY})
        self.assertEqual(view["frame"], {"id": SPACE, "kind": "space", "grid": 1.0})
        self.assertEqual(view["storeys"], [0, 1])
        self.assertEqual([room["key"] for room in view["rooms"]], [WEST, EAST, FAR, ABOVE])
        self.assertEqual(view["mapedit_titles"], {"MAPEDIT.31": "Widen the ledges — both storeys"})
        self.assertEqual([room["key"] for room in view["rooms"] if "MAPEDIT.31" in room["mapedits"]], [WEST, ABOVE])
        self.assertEqual(self.request("GET", "/"), (200, b"<p>Layout editor</p>"))
        self.assertEqual(self.request("GET", "/editor.js?v=1"), (200, b"export {};"))
        self.assertEqual(self.request("GET", "/vendor/three.js"), (200, b"export {};"))
        status, error = self.request("GET", "/api/open?name=missing")
        self.assertEqual(status, 400)
        self.assertIn("unknown space or area", error["error"])

    def test_save_list_and_load_drafts(self):
        self.assertEqual(self.request("GET", "/api/drafts"), (200, []))
        document = {
            "open": DISPLAY,
            "frame": self.open_layout()["frame"],
            "note": "Try a narrower ledge",
            "words": "  Squeeze the ledge.\nKeep the stairs, please. é\n",
            "moves": [move(EAST, 0.25)],
        }
        status, first = self.request("PUT", "/api/drafts/first-draft_1", document)
        self.assertEqual(status, 200)
        self.assertEqual(datetime.fromisoformat(first["saved"]).utcoffset().total_seconds(), 0)
        self.assertEqual(first, {
            **document,
            "name": "first-draft_1",
            "tickets": [],
            "handed_over": None,
            "saved": first["saved"],
            "touching_exits": [{"from": WEST, "to": EAST, "dir": "e", "ud": False, "touching": True}],
            "sized_rooms": [],
        })
        self.assertEqual(self.request("GET", "/api/drafts/first-draft_1"), (200, first))

        status, second = self.request("PUT", "/api/drafts/second", {**document, "moves": []})
        self.assertEqual(status, 200)
        self.assertEqual(self.request("GET", "/api/drafts"), (200, [
            {"name": "second", "open": DISPLAY, "saved": second["saved"], "moves": 0, "tickets": [], "handed_over": None},
            {"name": "first-draft_1", "open": DISPLAY, "saved": first["saved"], "moves": 1, "tickets": [],
             "handed_over": None},
        ]))
        drafts = self.editor.drafts
        self.assertEqual(sorted(path.name for path in drafts.iterdir()), ["first-draft_1.json", "second.json"])
        self.assertEqual(json.loads((drafts / "first-draft_1.json").read_text(encoding="utf-8")), first)

        status, updated = self.request("PUT", "/api/drafts/first-draft_1", {**document, "note": "Revised"})
        self.assertEqual(status, 200)
        self.assertNotEqual(updated["saved"], first["saved"])
        self.assertEqual(self.request("GET", "/api/drafts/first-draft_1"), (200, updated))

    def test_a_draft_is_handed_over_with_its_tickets(self):
        records = self.editor.root / "docs/tasks/backlog/mapedits"
        records.mkdir(parents=True, exist_ok=True)
        for number in (7, 12):
            (records / f"MAPEDIT.{number}.md").write_text("# ledge\n", encoding="utf-8")
        document = {"open": DISPLAY, "frame": self.open_layout()["frame"], "note": "", "words": "",
                    "moves": [move(EAST, 0.25)], "tickets": "MAPEDIT.7, 12 7", "handed_over": True}
        status, draft = self.request("PUT", "/api/drafts/ledge", document)
        self.assertEqual(status, 200)
        self.assertEqual(draft["tickets"], ["MAPEDIT.7", "MAPEDIT.12"])
        self.assertEqual(draft["handed_over"], draft["saved"])
        self.assertEqual(self.request("GET", "/api/drafts")[1][0]["handed_over"], draft["saved"])
        status, again = self.request("PUT", "/api/drafts/ledge", {**document, "handed_over": False})
        self.assertIsNone(again["handed_over"])
        for change in ({"tickets": "MAPEDIT.99"}, {"tickets": "ledge"}, {"tickets": ""}, {"moves": []}):
            status, error = self.request("PUT", "/api/drafts/refused", {**document, **change})
            self.assertEqual(status, 400, change)
            self.assertIn("error", error)

    def test_room_details_read_the_map_seed_and_shared_annotations(self):
        status, details = self.request("GET", "/api/room?" + urlencode({"key": WEST}))
        self.assertEqual(status, 200)
        self.assertEqual(details, {
            "key": WEST,
            "name": "Western Ledge",
            "description": "A narrow ledge.\nThe cavern opens below.",
            "terrain": "CAVERN",
            "area": "the Glass Valley",
            "exits": [
                {"dir": "e", "to": EAST, "to_name": "Eastern Ledge"},
                {"dir": "e", "to": FAR, "to_name": "Far Landing"},
                {"dir": "u", "to": ABOVE, "to_name": "Upper Landing"},
                {"dir": "d", "to": None, "to_name": ""},
            ],
            "mapedits": ["MAPEDIT.31"],
            "hand": True,
        })
        self.assertEqual(self.request("GET", "/api/room?key=map%3A101"), (200, details))
        status, details = self.request("GET", "/api/room?" + urlencode({"key": EAST}))
        self.assertEqual(status, 200)
        self.assertEqual((details["description"], details["exits"], details["mapedits"], details["hand"]), ("", [], [], False))
        for route in ("/api/room", "/api/room?key=", "/api/room?key=mm%3A102&key=mm%3A103"):
            with self.subTest(route=route):
                self.assertEqual(self.request("GET", route)[0], 400)
        self.assertEqual(self.request("GET", "/api/room?key=mm%3A999")[0], 404)

    def assert_json_error(self, method, route, expected):
        status, error = self.request(method, route)
        self.assertEqual(status, expected)
        self.assertIsInstance(error["error"], str)

    def test_invalid_draft_name_returns_json_error(self):
        self.assert_json_error("PUT", "/api/drafts/bad%20name", 400)

    def test_traversal_in_draft_name_returns_json_error(self):
        self.assert_json_error("GET", "/api/drafts/%2e%2e%2Flayout", 400)

    def test_missing_draft_returns_json_error(self):
        self.assert_json_error("GET", "/api/drafts/missing", 404)

    def test_traversal_from_page_to_vendor_returns_json_error(self):
        self.assert_json_error("GET", "/%2e%2e/vendor/three.js", 403)

    def test_traversal_from_vendor_to_page_returns_json_error(self):
        self.assert_json_error("GET", "/vendor/%2e%2e/page/index.html", 403)

    def test_static_symlink_outside_page_returns_json_error(self):
        self.assert_json_error("GET", "/outside.json", 403)

    def test_check_uses_footprints_and_exported_exits(self):
        self.assertEqual(self.request("POST", "/api/check", {"open": DISPLAY, "moves": []}), (
            200, {"overlaps": [], "broken": [], "joined": []},
        ))
        document = {"open": DISPLAY, "moves": [move(EAST, 0.25), move(FAR, 0.75)]}
        self.assertEqual(self.request("POST", "/api/check", document), (200, {
            "overlaps": [[EAST, WEST]],
            "broken": [{"from": WEST, "to": EAST, "dir": "e", "ud": False, "touching": False}],
            "joined": [{"from": WEST, "to": FAR, "dir": "e", "ud": False, "touching": True}],
        }))
        view = self.open_layout()
        self.assertEqual(next(room for room in view["rooms"] if room["key"] == EAST)["x"], 1)
        status, error = self.request("POST", "/api/check", {"open": DISPLAY, "moves": [move("mm:999", 0)]})
        self.assertEqual(status, 400)
        self.assertIn("outside the opened layout", error["error"])

    def test_export_writes_a_saved_draft_and_its_overlay(self):
        document = {"open": DISPLAY, "frame": self.open_layout()["frame"], "note": "Try a squeeze",
                    "words": "  Keep it reachable.\n", "moves": [move(EAST, 0.75)]}
        route = "/api/export/ledge"
        self.assertEqual(self.request("POST", route)[0], 404)
        self.assertEqual(self.request("PUT", "/api/drafts/ledge", document)[0], 200)
        status, result = self.request("POST", route)
        self.assertEqual(status, 200)
        self.assertEqual(result["path"], "tools/place_by_hand/layout_editor_ledge.json")
        self.assertEqual(result["overlay"], "tools/place_by_hand/layout_editor_ledge.overlay.json")
        spec = self.editor.root / result["path"]
        self.assertEqual(json.loads(spec.read_text())["rooms"], result["lines"])
        self.assertEqual(json.loads((self.editor.root / result["overlay"]).read_text())["rooms"][EAST]["local"]["space"], SPACE)
        self.assertEqual(self.request("POST", route), (200, result))

        unrelated = '{"name": "another-tool", "who": "the user"}\n'
        spec.write_text(unrelated, encoding="utf-8")
        self.assertEqual(self.request("POST", route)[0], 403)
        self.assertEqual(spec.read_text(), unrelated)
        self.assertEqual(self.request("POST", "/api/export/%2e%2e%2Fledge")[0], 400)

    def test_saved_draft_carries_the_before_layout_for_the_cli(self):
        document = {"open": DISPLAY, "frame": self.open_layout()["frame"], "note": "", "words": "",
                    "moves": [move(EAST, 0.25), move(FAR, 2, w=1, h=1)]}
        status, saved = self.request("PUT", "/api/drafts/ledge", document)
        self.assertEqual(status, 200)
        self.assertEqual(saved["sized_rooms"], [FAR])
        source = self.editor.drafts / "ledge.json"
        result = export_draft(source, self.editor.root / "ledge.json", self.editor.map_path, root=self.editor.root)
        self.assertEqual(result["lines"][1]["size"], [1, 1])

        layout = json.loads(self.editor.layout_path.read_text())
        layout["rooms"]["102"][2:5] = ["(0.25, 0)", 0, "(0.5, 0.5)"]
        layout["rooms"]["103"][4] = "(1, 1)"
        after = self.editor.root / "after.json"
        write_json(after, layout)
        report = check_after(source, after, self.editor.map_path)
        self.assertTrue(all(placement["equal"] for placement in report["placements"]))
        self.assertTrue(report["baseline_available"])
        self.assertEqual(report["broken"], [{"from": WEST, "to": EAST, "dir": "e", "ud": False, "touching": False}])
