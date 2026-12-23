"""One list of layers for every layout run of the bake (fact layout.layers: overlay_load.shipped()), and one place for
a nested space whichever way the run knows its ways: placed by the rules (3l, 6e, 6w, 8s) or read from the way records (8).

    python3 -m unittest tests.test_layout_layers
"""
import ast
import gzip
import inspect
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake import step_folders  # noqa: E402
from bake.layout import baked_layout, room_rows, transform_layout  # noqa: E402
from bake.layout_py import layout_load, map_layout, overlay_load, space_rules_load  # noqa: E402
from bake.layout_rooms import solve  # noqa: E402
from bake.room_rules.room_facts.overlay import Overlay  # noqa: E402
from bake.shared import overlay_defaults, paths  # noqa: E402
from bake.shared import store as piece_store  # noqa: E402
from bake.tools import layout_pieces  # noqa: E402
from bake.verification import checks  # noqa: E402
from bake.ways import land_ways, placed_ways  # noqa: E402
from tests.test_room_facts import write_map  # noqa: E402

LAYOUT_RUNS = {"layout_load.load": layout_load.load, "load_files": overlay_load.load_files}
OWN_LAYERS = {
    "bake/tools/room_facts_fixture.py": "a Godot test's made-up overlay over a made-up map",
    "bake/layout_py/layout_load.py": "hands a fixture's own layers on",
    "bake/layout_py/found_fresh.py": "the stamps of found.json, made by the Godot found tool from the shipped layers: no layout",
}
CAVE = "space:the-hollow"


def rooms(stairs_down=True):
    return {
        1: ["101", "A Street", "Bree", "CITY", (0, 0, 0), {"east": [2], **({"down": [4]} if stairs_down else {})}, {}, "A street."],
        2: ["102", "A Street End", "Bree", "CITY", (1, 0, 0), {"west": [1]}, {}, "The street ends."],
        4: ["104", "A Hollow", "Bree", "CAVERN", (20, 0, -1), {"up": [1], "east": [5]}, {}, "A hollow under the street."],
        5: ["105", "Deep in the Hollow", "Bree", "CAVERN", (21, 0, -1), {"west": [4]}, {}, "The hollow ends."],
    }


FOUND_SPACE = {
    "rooms": ["mume:104", "mume:105"], "own": ["mume:104", "mume:105"], "front": "mume:101 down", "kind": "cave", "family": "patch", "rule": "displaced",
    "frame": {"base": [20, 0, -1]}, "parent": "", "depth": 1, "number": 1, "name": "The Hollow", "icon": "stair", "flags": [], "notes": [], "skies": {},
}


class Small:
    def __init__(self, folder, stairs_down=True, hand=None):
        self.project, self.map = os.path.join(folder, "project"), os.path.join(folder, "map")
        data = os.path.join(self.project, "data")
        os.makedirs(os.path.join(data, "overlays"))
        for name in os.listdir(os.path.join(ROOT, "data")):
            if name not in ("overlays", "map"):
                os.symlink(os.path.join(ROOT, "data", name), os.path.join(data, name))
        for rel in overlay_defaults.DEFAULTS:
            doc = {"schema": 4, "world": "mume"}
            if rel == overlay_defaults.FOUND:
                doc.update(found={"layers": {"rule_inputs": space_rules_load.fingerprint_of({})}}, spaces={CAVE: FOUND_SPACE}, rooms={}, facts={})
            doc.update(hand or {} if rel == overlay_defaults.HAND else {})
            self.write(rel, doc)
        self.write(overlay_load.SPACE_IDS, {})
        write_map(self.map, rooms(stairs_down))

    def write(self, rel, doc):
        with open(os.path.join(self.project, rel), "w", encoding="utf-8") as handle:
            json.dump(doc, handle)

    def placed_by_the_rules(self):
        return solve.lay_out(self.map, {}, {}, solve.PROPS_LAYER, self.project)

    def by_both_paths(self):
        """The map laid out with its ways placed by the rules, then once more with them read from the first run's way records."""
        made, first = placed_ways.Ways, []

        def kept(*given):
            first.append(made(*given))
            return first[-1]

        with mock.patch.object(placed_ways, "Ways", kept):
            by_rules = self.placed_by_the_rules()
        ends = {rid: records for rid in first[0].rooms() if (records := first[0].records(rid))}
        with mock.patch.object(placed_ways, "Ways", lambda *given: made(*given[:6], ends)):
            return by_rules, self.placed_by_the_rules()


def drawn(made):
    return layout_pieces.Laid(baked_layout.join(baked_layout.split(land_ways.baked_ways(made))))


def place_of(layout, room):
    return tuple(int(part) for part in map_layout.cell_of(layout, room))


class OneList(unittest.TestCase):
    def test_a_layout_run_names_no_layers_of_its_own(self):
        named = set()
        for folder, _folders, files in os.walk(os.path.join(ROOT, "bake")):
            for path in (os.path.join(folder, name) for name in files if name.endswith(".py")):
                with open(path, encoding="utf-8") as handle:
                    tree = ast.parse(handle.read())
                if any(self.own_list(call) for call in ast.walk(tree) if isinstance(call, ast.Call)):
                    named.add(os.path.relpath(path, ROOT).replace(os.sep, "/"))
        self.assertEqual(named, set(OWN_LAYERS))

    @staticmethod
    def own_list(call):
        run = LAYOUT_RUNS.get(ast.unparse(call.func).removeprefix("overlay_load."))
        if run is None:
            return False
        if any(word.arg in ("layers", None) for word in call.keywords) or any(isinstance(part, ast.Starred) for part in call.args):
            return True
        return len(call.args) > list(inspect.signature(run).parameters).index("layers")

    def test_the_rooms_rules_of_a_layout_run_read_the_same_layers(self):
        for path in ("bake/layout_rooms/solve.py",):
            with open(os.path.join(ROOT, path), encoding="utf-8") as handle:
                calls = [call for call in ast.walk(ast.parse(handle.read())) if isinstance(call, ast.Call)
                         and ast.unparse(call.func) == "Overlay.load"]
            self.assertTrue(calls, path)
            for call in calls:
                given = inspect.signature(Overlay.load).bind(*[ast.unparse(part) for part in call.args], **{word.arg: "" for word in call.keywords})
                self.assertNotIn("layers", given.arguments, path)


class AMoveInTheHandLayer(unittest.TestCase):
    def test_a_line_in_the_hand_layer_moves_a_nested_room_whichever_way_the_ways_are_known(self):
        moved = {"rooms": {"mume:105": {"local": {"space": CAVE, "at": [22, 0, -1]}}}}
        with tempfile.TemporaryDirectory() as folder:
            still, hand = (Small(os.path.join(folder, name), hand=said).by_both_paths() for name, said in (("still", None), ("hand", moved)))
        for before, after in zip(still, hand, strict=True):
            self.assertEqual(place_of(after.state.layout, "5"), (22, 0, -1))
            self.assertNotEqual(place_of(before.state.layout, "5"), place_of(after.state.layout, "5"))
            self.assertEqual(place_of(before.state.layout, "4"), place_of(after.state.layout, "4"))


class OnePlace(unittest.TestCase):
    def test_a_space_stands_in_one_place_whether_its_ways_are_placed_or_read(self):
        for stairs_down in (True, False):
            with self.subTest(stairs_down=stairs_down), tempfile.TemporaryDirectory() as folder:
                placed, read = (drawn(made) for made in Small(folder, stairs_down).by_both_paths())
                coords = {str(room): entry[4] for room, entry in rooms().items()}
                self.assertEqual({placed.frame_of(room) for room in ("4", "5")}, {CAVE})
                self.assertEqual(layout_pieces.differences({}, placed, read, coords), [])


class OnlyTheLayout(checks.Verdicts):
    def run(self, name, fn, records, code=""):
        if name == "layout_pieces":
            super().run(name, fn, records, code)


class TheReleaseCheck(unittest.TestCase):
    """The release check layout_pieces on a store that holds step 8s's layout and step 8's, and a folder with the files made of step 8's."""

    def setUp(self):
        held = tempfile.TemporaryDirectory()
        self.addCleanup(held.cleanup)
        self.tmp, self.folder = held.name, os.path.join(held.name, "world")
        for name in ("still", "moved", "world"):
            os.makedirs(os.path.join(self.tmp, name))
        still = Small(os.path.join(self.tmp, "still"))
        env = mock.patch.dict(os.environ, {"MUME_BAKE_STORE": os.path.join(self.tmp, "store", "pieces.sqlite"),
                                           "MUME_CACHE": os.path.join(self.tmp, "cache"), "MUME_MAP": still.map})
        env.start()
        self.addCleanup(env.stop)
        seated, laid = still.by_both_paths()
        self.lay(seated, baked_layout.SEAT)
        self.lay(laid, baked_layout.WORLD)
        files = {transform_layout.OUT: b"layout", room_rows.OUT: b"rows", "world.json": b"{}", "edges.json.gz": gzip.compress(b'{"world": {}}')}
        for name, data in files.items():
            with open(os.path.join(self.folder, name), "wb") as handle:
                handle.write(data)
        store = piece_store.Store(paths.bake_store())
        with store.tx() as tx:
            transform_layout.record_files(tx, files[transform_layout.OUT], files[room_rows.OUT])
        store.close()

    @staticmethod
    def lay(made, stage):
        store = piece_store.Store(paths.bake_store())
        transform_layout.put(store, land_ways.baked_ways(made), stage)
        store.close()

    def verdict(self):
        pieces = OnlyTheLayout(quiet=True, stage=checks.PIECES)
        records = checks.verify_fine(self.folder, quiet=True, pieces=pieces, exported=True)
        pieces.done()
        row, = [record for record in records if record["check"] == "layout_pieces"]
        return pieces.ran, row["ok"]

    def test_the_rows_of_the_judging_step_and_of_the_last_one_name_every_piece_kind_the_check_reads(self):
        with piece_store.recording() as record:
            self.assertEqual(layout_pieces.of_folder(self.folder), [])
        self.assertIn(baked_layout.kind_of(baked_layout.ROOM, baked_layout.SEAT), record.read)
        for tag in ("8y", "10"):
            self.assertEqual(record.read - set(step_folders.kind_reads(tag)), set(), tag)

    def test_a_kept_verdict_ends_when_only_the_layout_of_the_ways_changed(self):
        self.assertEqual(self.verdict(), (["layout_pieces"], True))
        self.assertEqual(self.verdict(), ([], True))
        moved = Small(os.path.join(self.tmp, "moved"), hand={"rooms": {"mume:105": {"local": {"space": CAVE, "at": [22, 0, -1]}}}})
        self.lay(moved.placed_by_the_rules(), baked_layout.SEAT)
        self.assertEqual(self.verdict(), (["layout_pieces"], False))

    def test_a_kept_verdict_ends_when_the_layout_of_step_8_changed_and_no_file_did(self):
        self.assertEqual(self.verdict(), (["layout_pieces"], True))
        moved = Small(os.path.join(self.tmp, "moved"), hand={"rooms": {"mume:105": {"local": {"space": CAVE, "at": [22, 0, -1]}}}})
        self.lay(moved.placed_by_the_rules(), baked_layout.WORLD)
        self.assertEqual(self.verdict(), (["layout_pieces"], False))

    def test_a_kept_verdict_names_every_piece_kind_the_check_reads(self):
        with piece_store.recording() as record:
            layout_pieces.of_folder(self.folder)
        pieces = OnlyTheLayout(quiet=True, stage=checks.PIECES)
        named = {word.rsplit(":", 1)[0] for word in checks.layouts_code(True, pieces).split()}
        pieces.done()
        self.assertEqual(record.read - named, set())


if __name__ == "__main__":
    unittest.main()
