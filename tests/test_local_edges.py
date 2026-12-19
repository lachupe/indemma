import copy
import json
import os
import tempfile
import unittest
from types import SimpleNamespace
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

    def test_only_the_near_wall_tint_can_change_with_the_finish(self):
        old = dict(edge("stone"), kit_a={"tint": [1, 1, 1], "family": "worked"})
        new = dict(edge("wood"), kit_a={"tint": [0.95, 1, 1], "family": "worked"})
        self.assertTrue(exports.same_shape(old, new))
        new["kit_a"]["family"] = "rough"
        self.assertFalse(exports.same_shape(old, new))
        self.assertFalse(exports.same_shape({"kit_b": {"tint": [1]}}, {"kit_b": {"tint": [2]}}))

    def test_a_house_split_without_a_model_preserves_the_summary(self):
        from bake.edges import per_room as units, queued
        step = SimpleNamespace(catalogue=SimpleNamespace(keys={"a": "x", "b": "y"}),
                               layout=SimpleNamespace(frame_of=lambda rid: "portal"))
        row = dict(unplaced=[], house=dict(key="a", record={}, inside=[]), shell={})
        before = {(units.FRAME, "portal"): frame(1), (units.ROOM, "x"): row, (units.ROOM, "y"): row}
        after = {(units.ROOM, "y"): dict(row, house=dict(row["house"], key="b"))}
        self.assertTrue(queued.same_summary(step, before, after, ["b"]))
        after[units.ROOM, "y"]["house"]["record"] = {"model": "mill"}
        self.assertFalse(queued.same_summary(step, before, after, ["b"]))

    def test_a_room_taken_under_a_miniatures_model_is_no_same_summary(self):
        from bake.edges import per_room as units, queued
        step = SimpleNamespace(catalogue=SimpleNamespace(keys={"b": "y"}), layout=SimpleNamespace(frame_of=lambda rid: "portal"))
        row = dict(unplaced=[], house=dict(key="b", record={}, inside=[]), shell={})
        before = {(units.FRAME, "portal"): frame(1), (units.ROOM, "y"): row}
        after = {(units.ROOM, "y"): dict(row, shell={"space": "space:inn", "model": "res://inn.glb"})}
        self.assertFalse(queued.same_summary(step, before, after, ["b"]))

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

    def test_retiring_fact_links_keeps_external_users_and_removes_unreachable_cycles(self):
        from bake.edges import per_room as units, queued, transform_edges
        from bake.room_rules.room_facts import reads
        keys = {rid: rid for rid in "abcde"}
        step = SimpleNamespace(catalogue=SimpleNamespace(keys=keys, ids=keys), facts=SimpleNamespace(held={}))
        a, b, c, d, e = (reads.fact_token(key, "sky") for key in keys)
        with self.store.tx() as tx:
            for key, dependencies in zip(keys, ([b, c, d], [a], [], [], [c])):
                tx.put(units.FACTS, key, {"sky": [True, dependencies]}, "edges")
            tx.put(units.READS, "old", [a], "edges")
            tx.put(units.READS, "other", [d, e], "edges")
            tx.refresh_index(units.FACTS, queued.dependencies)
            tx.refresh_index(units.READS, iter)
        with self.store.tx() as tx, patch.object(store.Tx, "all", side_effect=AssertionError):
            previous = transform_edges.Previous(tx, True)
            owners = {(units.READS, "old")}
            updated = queued.changed_facts(step, previous, set(), {}, owners)
            self.assertEqual(set(updated), {(units.FACTS, "c"), (units.FACTS, "d")})
            self.assertEqual({key for kind, key in owners if kind == units.FACTS}, set("abcd"))
            self.assertNotIn((units.READS, "other"), previous)
