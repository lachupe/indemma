import copy
import json
import os
import tempfile
import unittest
from unittest.mock import patch

from bake import land_exports as exports
from bake.inputs import input_view
from bake.shared import game_file, game_rows, store


def frame(x):
    return {"kind": "portal", "rooms": {"a": [x, 1, 1, 1], "b": [0, 0, 1, 1]}}


def edge(accent):
    return {"key": "a:west|", "a": "a", "kind": "closed", "dir_a": "west", "runs_a": {"": {"side": {"accent": accent}}}}


class PortalExports(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.store = store.Store(os.path.join(folder.name, "pieces.sqlite"))
        self.addCleanup(self.store.close)
        self.entry = input_view.LAYOUT_ROOM + "local"
        self.view = {"cell": [2, 1, 1], "realised": False, "frame": "portal", "fronts_from": []}
        with self.store.tx() as tx:
            tx.put("layout_room", "local", dict(self.view, cell=[1, 1, 1]), "layout")
            tx.put("frame", "portal", frame(1), "edges")
            tx.put("edge", "local:west|", edge("stone"), "edges")
            tx.put("room_fact", "local", {"id": "a"}, "rooms")
            self.held = {"seq": tx.seq, "tag": "5", "kinds": tx.seqs(["layout_room", "room_fact", "frame", "edge", "ledge_course"])}
        with self.store.tx() as tx:
            tx.put("entry", self.entry, {"local": {"at": [2, 1, 1]}}, "layer", fields=True)
            tx.put("layout_room", "local", self.view, "layout", fields=True)
            tx.put("frame", "portal", frame(2), "edges")
            tx.put("edge", "local:west|", edge("wood"), "edges")
            tx.db.execute("INSERT INTO meta VALUES ('input_sources', ?)", (json.dumps({"layers": {exports.HAND: "new"}}),))

    def plan(self):
        with patch.object(exports.reads, "digest", return_value="new"):
            return exports.plan(self.store.reader(), self.held, "old")

    def test_only_the_changed_row_is_encoded(self):
        change = self.plan()
        self.assertEqual(change["edges"], ["local:west|"])
        second = dict(edge("glass"), key="b:west|", a="b")
        table = {"frames": {"portal": frame(1)}, "edges": [edge("stone"), second]}
        original = game_file.read_bytes(game_rows.file_of("edges.json.gz", table))
        updates = {}
        self.assertTrue(exports.refresh(self.store.reader(), table, change, original["tables"]["edges"]["index"], updates))
        self.assertEqual(updates, {0: edge("wood")})
        self.assertEqual(table["frames"]["portal"], frame(2))
        with patch.object(game_file, "encoded_row", wraps=game_file.encoded_row) as encode:
            actual = exports.edge_rows(original, updates)
            self.assertEqual(encode.call_count, 1)
        self.assertEqual(actual, game_rows.file_of("edges.json.gz", table))

    def test_terrain_or_unknown_history_requires_solver(self):
        for tracked in (True, False):
            with self.store.tx() as tx:
                tx.put("layout_room", "local", dict(self.view, realised=tracked), "layout", fields=tracked)
            self.assertIsNone(self.plan())

    def test_another_room_or_nonlocal_edit_requires_solver(self):
        with self.store.tx() as tx:
            tx.put("entry", self.entry, {"level": 1}, "layer", fields=True)
        self.assertIsNone(self.plan())

    def test_ledge_change_requires_world(self):
        self.held["tag"] = "7"
        self.assertTrue(self.plan()["world"])
        with self.store.tx() as tx:
            tx.put("ledge_course", "b", [1], "ways")
        self.assertIsNone(self.plan())

    def test_shape_or_other_frame_member_requires_solver(self):
        base = {"frames": {"portal": frame(1)}, "edges": [edge("stone")]}
        for key in ("member", "level", "wall"):
            table = copy.deepcopy(base)
            if key == "member":
                table["frames"]["portal"]["rooms"]["b"][0] += 1
            if key == "level":
                table["frames"]["portal"]["rooms"]["a"][2] += 1
            if key == "wall":
                table["edges"][0]["kind"] = "open"
            self.assertFalse(exports.refresh(self.store.reader(), table, self.plan(), {"a:west": 0}, {}))
