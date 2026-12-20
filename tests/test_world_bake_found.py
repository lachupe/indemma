"""The world bake reads the client's spaces from data/overlays/found.json's `bake` section (R.4's landing 7,
docs/current/map-knowledge.md, "The found layer"), not from `tools/spaces.gd rooms`. Needs no map and no Arda: a made-up found.json
and a made-up map file, and the shipped found.json's own stamp.

  - `bake-input`'s section has the shape `spaces.gd rooms` writes (per space: rule, origin, display, rooms, footprint, and
    since FEAT.83 step 4 `front` and `portals`; positions; rects), so client_spaces() reads it as it read that file: the same
    spaces, positions, rects; the bake reads the front Portal's room and the Portals, not `anchor` or `entrances`;
  - `--spaces FILE` wins over found.json (the relief reader's and the Pandora tools' lists);
  - a section made from another map, one without a stamp or stamped for other layers than the header's, one missing
    altogether, are refused saying what to run (the stale stamp only warns with allow_stale);
  - the shipped data/overlays/found.json holds a `bake` stamped as its header's layers.

The section's own equality with `tools/spaces.gd rooms` on a map was a headless run (`found bake-input --out=F` and
`spaces.gd --shipped rooms G`, then cmp; landing 7, and again before landing 8 removed `rooms`); found_fresh_smoke checks
that the section is what the layers give now.

    python3 -m unittest discover -s tests -p 'test_*.py'
"""
import copy
import json
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
from bake.shared import found_layer  # noqa: E402
from bake import world_bake  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# What `tools/spaces.gd rooms` writes, made up: two spaces, one holding a nested one's room, a room moved by a hand, a
# room whose rectangle is not its cell.
ANSWER = {
    "schema": 1, "map": "made_up.xml", "rooms": 6, "held": 3,
    "spaces": {
        "tower:mume:11": {"rule": "tower", "origin": "rule", "display": "", "rooms": ["11", "12"],
                          "footprint": [[5, 5, 0], [6, 5, 0], [6, 5, 1]], "front": "10 north",
                          "portals": [{"key": "10 north", "room": "10", "dir": "north", "to": "11", "front": True, "look": "model", "display": "portal",
                                       "icon": "tower", "by": "front", "cells": [[5, 5, 0], [6, 5, 0], [6, 5, 1]]},
                                      {"key": "15 up", "room": "15", "dir": "up", "to": "12", "front": False, "look": "stairwell", "display": "plain",
                                       "icon": "", "by": "way", "cells": []}]},
        "village:hobbiton": {"rule": "special", "origin": "hand", "front": "", "display": "miniature", "rooms": ["13"],
                             "footprint": []},
    },
    "positions": {"10": [3, -4, 0], "99": [1, 1, 1], "14": [-78.6, 2, 0]},
    "rects": {"15": [2.5, 3.5, 2.0, 1.0, 0], "99": [0, 0, 1, 1, 0]},
}
ROOMS = {key: {} for key in ("10", "11", "12", "13", "14", "15")}


def found_file(directory, map_path, bake=None, stamp="aaaa", layout="aaaa", sha=None):
    header = {"map": {"file": "made_up.xml", "sha256": sha if sha is not None else world_bake.sha256_of(map_path),
                      "rooms": 6},
              "rules": "r" * 12, "layers": {"rule_inputs": "bbbb", "layout_inputs": layout}}
    section = dict(ANSWER if bake is None else bake)
    if section:
        section["layers"] = stamp
    path = os.path.join(directory, "found.json")
    with open(path, "w") as handle:
        json.dump({"world": "mume", "schema": 3, "found": header, "bake": section}, handle)
    return path


class BakeFromFound(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)
        self.map = os.path.join(self.dir.name, "made_up.xml")
        with open(self.map, "w") as handle:
            handle.write("<map>made up</map>")

    def test_the_section_reads_as_the_file_did(self):
        path = found_file(self.dir.name, self.map)
        source = {}
        via_found = world_bake.client_spaces(self.map, None, ROOMS, found_path=path, source=source)
        listed = os.path.join(self.dir.name, "rooms.json")
        with open(listed, "w") as handle:
            json.dump(ANSWER, handle)
        via_file = world_bake.client_spaces(self.map, listed, ROOMS, found_path=path)
        self.assertEqual(via_found, via_file)
        spaces, positions, rects = via_found
        self.assertEqual(sorted(spaces), ["tower:mume:11", "village:hobbiton"])
        tower = spaces["tower:mume:11"]
        self.assertEqual((tower["rule"], tower["front"], tower["rooms"]), ("tower", "10", {"11", "12"}))
        self.assertEqual(tower["footprint"], [(5, 5), (6, 5)], "the ground storey's cells only")
        self.assertFalse(tower["stands_front"], "no hand stood it on its front room's floor")
        self.assertEqual([(p["room"], p["front"], p["display"], p["cells"]) for p in tower["portals"]],
                         [("10", True, "portal", [(5, 5), (6, 5)]), ("15", False, "plain", [])],
                         "its Portals, the front first; a way with no model is a plain way")
        self.assertIsNone(spaces["village:hobbiton"]["portals"], "an answer made before the Portals lists none")
        self.assertEqual(spaces["village:hobbiton"]["front"], "")
        self.assertEqual(positions, {"10": (3, -4, 0), "14": (-79, 2, 0)}, "a room the map lacks is left out; a place off the cells is the cell holding it")
        self.assertEqual(rects["15"], (2.5, 3.5, 2.0, 1.0))
        self.assertEqual(rects["14"], (-79.1, 1.5, 1.0, 1.0), "a place off the cells gets its cell-sized rectangle")
        self.assertNotIn("99", rects)
        self.assertEqual(source["from"], "found")
        self.assertEqual(source["found"], {"data": found_layer.sum_of(path)}, "the data it was baked from, no stamp and no map hash")

    def test_a_given_file_wins(self):
        # Not even readable found.json is asked: a list given as a file is the answer.
        listed = os.path.join(self.dir.name, "rooms.json")
        with open(listed, "w") as handle:
            json.dump({"spaces": {"x:1": {"front": "10 north", "rooms": ["11"], "footprint": []}}, "positions": {}, "rects": {}}, handle)
        source = {}
        spaces, positions, rects = world_bake.client_spaces(self.map, listed, ROOMS,
                                                            found_path=os.path.join(self.dir.name, "none.json"), source=source)
        self.assertEqual(list(spaces), ["x:1"])
        self.assertEqual(source, {"from": "file"})

    def test_a_missing_section_is_refused(self):
        path = found_file(self.dir.name, self.map, bake={})
        with self.assertRaises(SystemExit) as raised:
            world_bake.client_spaces(self.map, None, ROOMS, found_path=path)
        self.assertIn("bake-input", str(raised.exception))
        with self.assertRaises(SystemExit):
            world_bake.client_spaces(self.map, None, ROOMS, found_path=os.path.join(self.dir.name, "none.json"))

    def test_a_stale_stamp_is_refused_unless_allowed(self):
        for stamp, layout in (("", "aaaa"), ("aaaa", "cccc")):
            path = found_file(self.dir.name, self.map, stamp=stamp, layout=layout)
            with self.assertRaises(SystemExit) as raised:
                world_bake.client_spaces(self.map, None, ROOMS, found_path=path)
            self.assertIn("stale", str(raised.exception))
            self.assertIn("bake-input", str(raised.exception))
            spaces, _positions, _rects = world_bake.client_spaces(self.map, None, ROOMS, found_path=path, allow_stale=True)
            self.assertEqual(len(spaces), 2)

    def test_non_front_portal_stands_sets_ground_room(self):
        bake = copy.deepcopy(ANSWER)
        bake["spaces"]["tower:mume:11"]["portals"][1]["stands"] = "room"
        path = found_file(self.dir.name, self.map, bake=bake)
        spaces, _positions, _rects = world_bake.client_spaces(self.map, None, ROOMS, found_path=path)
        tower = spaces["tower:mume:11"]
        self.assertFalse(tower["stands_front"])
        self.assertEqual(tower["ground_room"], "15")
        self.assertNotIn("ground_room", spaces["village:hobbiton"])


class ShippedFound(unittest.TestCase):
    def test_the_shipped_bake_is_stamped_as_the_header(self):
        with open(os.path.join(ROOT, "data", "overlays", "found.json"), encoding="utf-8") as handle:
            found = json.load(handle)
        bake = found.get("bake") or {}
        self.assertTrue(bake, "data/overlays/found.json holds a `bake` section (found bake-input)")
        self.assertEqual(bake.get("layers"), found["found"]["layers"]["layout_inputs"],
                         "the bake is stamped for the layers the header says it was made with; `found bake-input` again")
        for part in ("spaces", "positions", "rects"):
            self.assertIsInstance(bake.get(part), dict, part)
        for space_id, entry in bake["spaces"].items():
            # FEAT.83 step 5: the main way `front` ("<room> <direction>", a way out only too, which has no Portal) and
            # `portals`, the ways in from the world, the front first, and (FIX.366) `floor_by`, `front_room`; no `anchor`, `stands` or `entrances`.
            # FIX.662 (batch D2): a miniature's `room_cells` and `own_ground` (its ground owned per cell) when it has them.
            # FIX.914: `relief_at`, the spot in the front room a space on the ground stands at, when it has one.
            self.assertEqual(sorted(set(entry) - {"own_ground", "room_cells", "relief_at"}), ["display", "family", "floor_by", "footprint", "front", "front_room", "origin", "portals", "rooms", "rule"], space_id)
            fronts = [portal["key"] for portal in entry["portals"] if portal["front"]]
            self.assertIn(fronts, [[entry["front"]], []], space_id)
            if fronts:
                self.assertTrue(entry["portals"][0]["front"], space_id)
            for portal in entry["portals"]:
                self.assertEqual(portal["by"] == "front", portal["front"], space_id)
                self.assertIn(portal.get("stands", "room"), ["room"], space_id)


if __name__ == "__main__":
    unittest.main()
