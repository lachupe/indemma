"""bake/reach.py (FEAT.207 step 2): what a change since the kept release reaches. Synthetic files only: the rules (a changed entry gives the
rooms it names, a position-only entry a rectangle, what cannot be placed is unbounded), no real map and no bake."""
import gzip
import json
import os
import tempfile
import unittest
from unittest import mock

from bake import reach, stale

HEIGHTS = "data/overlays/heights_hand.json"
LAND = "data/overlays/land_hand.json"
LAYOUT = "data/overlays/layout_hand.json"


def statement(ident, rooms, **more):
    return dict({"id": ident, "kind": "above", "rooms": rooms, "by_at_least": 2.0}, **more)


class Case(unittest.TestCase):
    def setUp(self):
        self._dir = tempfile.TemporaryDirectory()
        self.addCleanup(self._dir.cleanup)
        self.project = os.path.join(self._dir.name, "project")
        self.keep = os.path.join(self._dir.name, "keep")
        os.makedirs(self.keep)
        self.old = {}

    def write(self, rel, data):
        path = os.path.join(self.project, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w") as handle:
            json.dump(data, handle)
        return path

    def assess(self, names, arguments=None):
        return reach.assess(names, self.project, self.keep, arguments, lambda rel: self.old.get(rel))


class HandLayers(Case):
    def test_changed_statement_gives_its_rooms_old_and_new(self):
        self.old[HEIGHTS] = {"statements": [statement("HS.1", ["1", "2"]), statement("HS.2", ["9"])]}
        self.write(HEIGHTS, {"statements": [statement("HS.1", ["1", "3"]), statement("HS.2", ["9"])]})
        got = self.assess([HEIGHTS])
        self.assertEqual(got["rooms"], {"1", "2", "3"})
        self.assertEqual((got["unbounded"], got["entries"][HEIGHTS]), ([], 1))

    def test_added_and_removed_statements_count(self):
        self.old[HEIGHTS] = {"statements": [statement("HS.1", ["1"])]}
        self.write(HEIGHTS, {"statements": [statement("HS.2", ["7", "8"])]})
        self.assertEqual(self.assess([HEIGHTS])["rooms"], {"1", "7", "8"})

    def test_text_comments_do_not_reach(self):
        self.old[HEIGHTS] = {"_comment": ["a"], "statements": [statement("HS.1", ["1"])]}
        self.write(HEIGHTS, {"_comment": ["b"], "statements": [statement("HS.1", ["1"])]})
        self.assertEqual(self.assess([HEIGHTS])["rooms"], set())

    def test_added_summit_is_a_rect(self):
        self.old[LAND] = {"summits": [], "lakes": []}
        self.write(LAND, {"summits": [{"id": "LH.9", "at": [10.0, -20.5], "height": 50, "radius": 3.0}], "lakes": []})
        got = self.assess([LAND])
        self.assertEqual((got["rooms"], sorted(got["rects"]), got["unbounded"]), (set(), [(7, -24, 13, -17)], []))

    def test_entry_without_rooms_or_position_is_unbounded_and_named(self):
        self.old[LAND] = {"summits": []}
        self.write(LAND, {"summits": [{"id": "LH.5", "height": 4}]})
        self.assertEqual(self.assess([LAND])["unbounded"], [LAND + "#summits.LH.5"])

    def test_layout_room_entry_is_its_key(self):
        self.old[LAYOUT] = {"rooms": {"100": {"elevation": 1.0}}, "spaces": {}}
        self.write(LAYOUT, {"rooms": {"100": {"elevation": 2.0}, "101": {"elevation": 1.0}}, "spaces": {}})
        self.assertEqual(self.assess([LAYOUT])["rooms"], {"100", "101"})

    def test_layout_space_takes_the_found_spaces_rooms(self):
        self.old[LAYOUT] = {"spaces": {"space:a": {"display": "instance"}}}
        self.write(LAYOUT, {"spaces": {"space:a": {"display": "portal"}}})
        self.write(reach.FOUND, {"spaces": {"space:a": {"rooms": ["mume:5", "mume:6"]}}})
        self.assertEqual(self.assess([LAYOUT])["rooms"], {"5", "6"})
        os.remove(os.path.join(self.project, reach.FOUND))
        self.assertEqual(len(self.assess([LAYOUT])["unbounded"]), 1)

    def test_nested_room_references_and_sides_items(self):
        self.old["data/overlays/sides_hand.json"] = {"lines": {}}
        self.write("data/overlays/sides_hand.json", {"lines": {"x": {"sides": ["1199 north", "5 south"]}}})
        self.assertEqual(self.assess(["data/overlays/sides_hand.json"])["rooms"], {"1199", "5"})

    def test_missing_old_commit_is_unbounded(self):
        self.write(HEIGHTS, {"statements": []})
        def gone(rel):
            raise LookupError("no commit")
        got = reach.assess([HEIGHTS], self.project, self.keep, None, gone)
        self.assertEqual(got["unbounded"], [HEIGHTS])


class ScratchFiles(Case):
    def test_changed_edge_gives_both_ends(self):
        old = {"edges": [{"a": "1", "b": "2", "dir_a": "east", "dir_b": "west", "class_pair": "x"}, {"a": "3", "b": "4", "dir_a": "east", "dir_b": "west"}], "doors": {}}
        new = {"edges": [{"a": "1", "b": "2", "dir_a": "east", "dir_b": "west", "class_pair": "y"}, {"a": "3", "b": "4", "dir_a": "east", "dir_b": "west"}], "doors": {}}
        with gzip.open(os.path.join(self.keep, "edges.json.gz"), "wt") as handle:
            json.dump(old, handle)
        path = os.path.join(self._dir.name, "edges.json.gz")
        with gzip.open(path, "wt") as handle:
            json.dump(new, handle)
        got = self.assess(["arg:edges"], {"edges": path})
        self.assertEqual((got["rooms"], got["unbounded"]), ({"1", "2"}, []))

    def test_settle_lists_and_keyed_records(self):
        old = {"map": "a", "bridges": ["1", "2"], "cells": {"1": [3, 0, 0], "2": [4, 0, 0]}, "under": [["7", "8"]], "death_kinds": {"fall": 1}}
        new = {"map": "a", "bridges": ["1", "2", "9"], "cells": {"1": [3, 0, 0], "2": [5, 0, 0]}, "under": [["7", "8"]], "death_kinds": {"fall": 2}}
        with open(os.path.join(self.keep, "settle_input.json"), "w") as handle:
            json.dump(old, handle)
        path = os.path.join(self._dir.name, "settle.json")
        with open(path, "w") as handle:
            json.dump(new, handle)
        self.assertEqual(self.assess(["arg:settle"], {"settle": path})["rooms"], {"9", "2"})

    def test_census_record_change(self):
        with open(os.path.join(self.keep, "census_storyoff.json"), "w") as handle:
            json.dump({"map": "a", "rooms": {"1": {"cell": [1, 1, 0]}, "2": {"cell": [2, 1, 0]}}}, handle)
        path = os.path.join(self._dir.name, "census.json")
        with open(path, "w") as handle:
            json.dump({"map": "a", "rooms": {"1": {"cell": [1, 1, 0]}, "2": {"cell": [3, 1, 0]}}}, handle)
        self.assertEqual(self.assess(["arg:census"], {"census": path})["rooms"], {"2"})

    def test_kept_copy_missing_is_unbounded(self):
        path = os.path.join(self._dir.name, "census.json")
        self.write("x", {})
        with open(path, "w") as handle:
            json.dump({"rooms": {}}, handle)
        self.assertEqual(self.assess(["arg:census"], {"census": path})["unbounded"], ["arg:census"])


class Unbounded(Case):
    def test_code_knob_map_and_unparsed_inputs(self):
        got = self.assess(["code:world", "knob:MUME_X", "arg:map", "arg:arda", "arg:readings", "data/vocab/step_words.json"])
        self.assertEqual(len(got["unbounded"]), 6)

    def test_overlay_pattern_without_a_kept_commit_is_unbounded(self):
        got = reach.assess([reach.OVERLAYS], self.project, self.keep, None, lambda rel: None)
        self.assertEqual(got["unbounded"], [reach.OVERLAYS])


class Reach(Case):
    """reach() end to end over a stubbed freshness answer: nothing changed gives 0 rooms, a changed code step is unbounded."""

    def run_reach(self, changed):
        world = os.path.join(self._dir.name, "world")
        run = os.path.join(self._dir.name, "run")
        os.makedirs(run)
        with open(os.path.join(run, "run.json"), "w") as handle:
            json.dump({"commit": None}, handle)
        with open(os.path.join(self.keep, "state.json"), "w") as handle:
            json.dump({"key": "k", "stage1": run}, handle)
        record = {"key": "k", "inputs": {}}
        with mock.patch.object(stale, "load", return_value=record), \
             mock.patch.object(stale, "current", return_value={"inputs": {}}), \
             mock.patch.object(stale, "diff", return_value={"changed": changed, "code": {}}):
            return reach.reach(world, self.keep, {}, project=self.project)

    def test_nothing_changed_is_zero_rooms(self):
        got = self.run_reach([])
        self.assertEqual((got["rooms"], got["rects"]), ([], []))
        self.assertEqual(got["line"], "reach: 0 rooms (nothing changed)")

    def test_godot_code_and_ledges_are_skipped(self):
        self.assertEqual(self.run_reach(["code:settle", "arg:ledges"])["rooms"], [])

    def test_code_change_is_unbounded(self):
        got = self.run_reach(["code:solve", "arg:map"])
        self.assertIsNone(got["rooms"])
        self.assertEqual(got["line"], "reach: unbounded (arg:map, code:solve)")

    def test_no_kept_release_is_unbounded(self):
        with mock.patch.object(stale, "load", return_value=None):
            got = reach.reach(os.path.join(self._dir.name, "w"), self.keep, {}, project=self.project)
        self.assertIsNone(got["rooms"])


if __name__ == "__main__":
    unittest.main()
