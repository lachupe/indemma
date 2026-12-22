"""One list of layers for every layout run of the bake (fact layout.layers: overlay_load.layout_layers(), the editor's file last), and one
place for a nested space whichever way the run knows its ways: placed by the rules (3l, 6e, 6w, 8s) or read from the way records (8).

    python3 -m unittest tests.test_layout_layers
"""
import ast
import inspect
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.layout import baked_layout  # noqa: E402
from bake.layout_py import found_fresh, layout_load, map_layout, overlay_load, space_rules_load  # noqa: E402
from bake.layout_rooms import portal_move, solve  # noqa: E402
from bake.shared import overlay_defaults  # noqa: E402
from bake.tools import layout_pieces  # noqa: E402
from bake.ways import land_ways, placed_ways  # noqa: E402
from tests.test_room_facts import write_map  # noqa: E402

LAYOUT_RUNS = {"layout_load.load": layout_load.load, "load_files": overlay_load.load_files}
OWN_LAYERS = {
    "bake/tools/room_facts_fixture.py": "a Godot test's made-up overlay over a made-up map",
    "bake/layout_py/layout_load.py": "hands a fixture's own layers on",
    "bake/layout_py/found_fresh.py": "the stamps of found.json, made by the Godot found tool from the shipped layers: no layout",
    "bake/layout_py/overlay_load.py": "the editor's file alone, asked before a one-room step: no layout",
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
    def __init__(self, folder, stairs_down=True, hand=None, edited=None):
        self.project, self.map = os.path.join(folder, "project"), os.path.join(folder, "map")
        data = os.path.join(self.project, "data")
        os.makedirs(os.path.join(data, "overlays"))
        for name in os.listdir(os.path.join(ROOT, "data")):
            if name not in ("overlays", "map", os.path.basename(overlay_defaults.EDITOR)):
                os.symlink(os.path.join(ROOT, "data", name), os.path.join(data, name))
        for rel in overlay_defaults.LAYOUT:
            doc = {"schema": 4, "world": "mume"}
            if rel == overlay_defaults.FOUND:
                doc.update(found={"layers": {"rule_inputs": space_rules_load.fingerprint_of({})}}, spaces={CAVE: FOUND_SPACE}, rooms={}, facts={})
            doc.update({overlay_defaults.HAND: hand or {}, overlay_defaults.EDITOR: edited or {}}.get(rel, {}))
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
    def test_the_editors_file_is_the_last_layer_and_stands_once(self):
        editor = overlay_load.GAME_OVERLAY
        for props_path in ("", solve.PROPS_LAYER):
            layers = overlay_load.layout_layers(props_path)
            self.assertEqual((layers[-1], layers.count(editor)), (editor, 1))
            self.assertEqual([path for path in layers if path not in (editor, props_path)], found_fresh.found_layers())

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
        for path in ("bake/layout_rooms/solve.py", "bake/layout_rooms/portal_move.py"):
            with open(os.path.join(ROOT, path), encoding="utf-8") as handle:
                calls = [call for call in ast.walk(ast.parse(handle.read())) if isinstance(call, ast.Call)
                         and ast.unparse(call.func) == "Overlay.load"]
            self.assertTrue(calls, path)
            for call in calls:
                self.assertIn("LAYOUT", [ast.unparse(part) for part in call.args], path)


class AMoveInTheEditor(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.folder = folder.name

    def small(self, name, **given):
        return Small(os.path.join(self.folder, name), **given)

    def test_a_move_saved_in_the_editor_counts_as_one_in_the_hand_layer(self):
        moved = {"rooms": {"mume:105": {"local": {"space": CAVE, "at": [22, 0, -1]}}}}
        still, by_hand, edited = (self.small(*made[:1], **made[1]).placed_by_the_rules() for made in (
            ("still", {}), ("hand", {"hand": moved}), ("edited", {"edited": moved})))
        self.assertEqual(place_of(edited.state.layout, "5"), (22, 0, -1))
        self.assertNotEqual(place_of(still.state.layout, "5"), place_of(edited.state.layout, "5"))
        self.assertEqual(drawn(edited).chain, drawn(by_hand).chain)
        self.assertEqual(place_of(by_hand.state.layout, "5"), place_of(edited.state.layout, "5"))

    def test_the_editors_file_wins_over_the_hand_layer(self):
        said = lambda at: {"rooms": {"mume:105": {"local": {"space": CAVE, "at": at}}}}
        made = self.small("both", hand=said([23, 0, -1]), edited=said([22, 0, -1])).placed_by_the_rules()
        self.assertEqual(place_of(made.state.layout, "5"), (22, 0, -1))

    def test_a_one_room_step_leaves_a_frame_the_editors_file_speaks_of(self):
        moved = {"rooms": {"mume:105": {"local": {"space": CAVE, "at": [22, 0, -1]}}}}
        for name, edited, spoken in (("quiet", {}, False), ("room", moved, True), ("space", {"spaces": {CAVE: {"display": "miniature"}}}, True)):
            small = self.small(name, edited=edited)
            catalogue = layout_load.load(small.map, small.project, {}, {}, solve.PROPS_LAYER).catalogue
            self.assertEqual(portal_move.by_editor(catalogue, small.project, CAVE, {"4"}), spoken, name)


class OnePlace(unittest.TestCase):
    def test_a_space_stands_in_one_place_whether_its_ways_are_placed_or_read(self):
        for stairs_down in (True, False):
            with self.subTest(stairs_down=stairs_down), tempfile.TemporaryDirectory() as folder:
                placed, read = (drawn(made) for made in Small(folder, stairs_down).by_both_paths())
                coords = {str(room): entry[4] for room, entry in rooms().items()}
                self.assertEqual({placed.frame_of(room) for room in ("4", "5")}, {CAVE})
                self.assertEqual(layout_pieces.differences({}, placed, read, coords), [])


if __name__ == "__main__":
    unittest.main()
