"""The bake answer's contract (BAKE.19): every key bake/inputs/spaces.py reads of found.json's `bake` section is in
data/schemas/bake_answer.json, the shape BakeAnswer.of() (tools/found_gd/steps/bake_answer.gd) writes and tests/found_fresh_smoke.gd
holds it to. A fixture made from the schema alone is read through spaces_of() and bake_paths(); the keys asked for are
recorded and compared with the schema's.

    python3 -m unittest tests.test_bake_spaces
"""
import json
import os
import sys
import tempfile
import unittest
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT))
from bake.inputs import spaces  # noqa: E402

SCHEMA = json.loads((ROOT / "data" / "schemas" / "bake_answer.json").read_text())


class Recording(dict):
    """A dict that notes, in `asked` under its record kind, every key read of it (get, [] and in)."""

    def __init__(self, kind, asked, *args):
        super().__init__(*args)
        self.kind, self.asked = kind, asked

    def _note(self, key):
        self.asked.setdefault(self.kind, set()).add(key)

    def get(self, key, default=None):
        self._note(key)
        return super().get(key, default)

    def __getitem__(self, key):
        self._note(key)
        return super().__getitem__(key)

    def __contains__(self, key):
        self._note(key)
        return super().__contains__(key)


def fixture(asked):
    """One answer with one space, one front Portal (with every optional key), one path and one land room."""
    portal = Recording("portal", asked, {"key": "1 north", "room": "1", "dir": "north", "to": "2", "front": True, "look": "door", "display": "legendhome",
                                         "icon": "", "by": "rule", "at": [0.0, 0.5], "size": [1.0, 0.1], "facing": 0.0,
                                         "storey": 0, "cells": [[0, 0, 0]], "stands": "room"})
    space = Recording("space", asked, {"rule": "house", "family": "house", "origin": "rule", "display": "portal", "rooms": ["2"],
                                       "footprint": [[0, 1, 0]], "front": "1 north", "portals": [portal],
                                       "floor_by": "room", "front_room": "1", "room_cells": [[0, 1, 0]], "own_ground": False,
                                       "relief_at": [0.0, 4.496]})
    path = Recording("path", asked, {"kind": "path", "from": "1", "to": "3", "cells": [[1, 0]], "river": False, "steep": False})
    land_room = Recording("land_room", asked, {"space": "s", "lift": 0.0})
    level = Recording("level", asked, {"space": "s", "lift": 0.26, "storey": 0})
    return Recording("answer", asked, {"schema": 1, "map": "m.xml", "rooms": 3, "held": 1, "spaces": {"s": space},
                                       "positions": {"1": [0, 0, 0]}, "rects": {"1": [-0.5, -0.5, 1.0, 1.0, 0]},
                                       "realised": {"2": [0.0, 0.5, 0.5, 0.5, 0]}, "land_rooms": {"2": land_room}, "levels": {"2": level},
                                       "paths": {"1|east": path}, "aloft": ["3"], "streets": {"1": ""}})


def stood_space(*rooms):
    ways = [{"room": "1", "dir": "north", "to": "2", "front": True, "stands": "room", "cells": [[0, 0, 0]]}]
    ways += [{"room": room, "dir": "east", "to": "2", "front": False, "stands": "room", "cells": []} for room in rooms]
    return {"floor_by": "cells", "front_room": "1", "front": "1 north", "footprint": [[0, 1, 0]], "portals": ways, "rooms": []}


class GroundRoom(unittest.TestCase):
    def read(self, *rooms, known=("1", "5", "6", "7", "8")):
        answer = {"spaces": {"s": stood_space(*rooms)}, "levels": {"8": {"space": "s"}}, "realised": {"8": [0, 0, 1, 1, 0]}}
        source = {}
        found, _positions, _rects = spaces.spaces_of(answer, set(known), source)
        return found["s"].get("ground_room", ""), source["space_levels"]["s"].get("ground_room", "")

    def test_both_readers_give_the_same_room(self):
        for rooms in [(), ("5",), ("5", "6"), ("6", "5", "7"), ("9", "6", "5"), ("9",)]:
            with self.subTest(rooms=rooms):
                land, level = self.read(*rooms)
                self.assertEqual(land, level)

    def test_the_first_room_of_the_map_in_the_answer_order(self):
        self.assertEqual(self.read("6", "5")[0], "6")
        self.assertEqual(self.read("9", "6", "5")[0], "6")
        self.assertEqual(self.read("9")[0], "")


class BakeAnswerContract(unittest.TestCase):
    def test_fixture_is_the_schema(self):
        asked = {}
        answer = fixture(asked)
        for kind, record in [("answer", answer), ("space", answer["spaces"]["s"]), ("portal", answer["spaces"]["s"]["portals"][0]),
                             ("path", answer["paths"]["1|east"]), ("land_room", answer["land_rooms"]["2"]), ("level", answer["levels"]["2"])]:
            shape = SCHEMA[kind]
            self.assertEqual(set(record), set(shape["keys"]) | set(shape.get("optional", [])), kind)

    def test_spaces_reads_only_schema_keys(self):
        asked = {}
        answer = fixture(asked)
        source = {}
        found, positions, rects = spaces.spaces_of(answer, {"1", "2", "3"}, source)
        self.assertEqual(set(found), {"s"})
        self.assertEqual(positions, {"1": (0, 0, 0)})
        self.assertEqual(rects, {"1": (-0.5, -0.5, 1.0, 1.0)})
        self.assertEqual(source["land_rooms"], {"2": {"space": "s", "lift": 0.0}})
        self.assertEqual(source["levels"], {"2": {"space": "s", "lift": 0.26, "storey": 0}})
        self.assertEqual(source["space_levels"], {"s": {"by": "room", "front": "1", "display": "portal", "footprint": [(0, 1)], "front_at": (0.0, 0.5),
                                                        "relief_at": (0.0, 4.496)}})
        loaded = spaces.json.load
        with tempfile.TemporaryDirectory() as folder:
            given = os.path.join(folder, "answer.json")
            with open(given, "w") as handle:
                json.dump({}, handle)
            spaces.json.load = lambda handle: answer
            try:
                paths = spaces.bake_paths(given)
            finally:
                spaces.json.load = loaded
        self.assertEqual([p["from"] for p in paths], ["1"])
        for kind, keys in asked.items():
            shape = SCHEMA[kind]
            allowed = set(shape["keys"]) | set(shape.get("optional", [])) | set(shape.get("added", []))
            self.assertLessEqual(keys, allowed, "spaces.py reads %s keys the schema does not name" % kind)

    def test_a_cellars_storey_reaches_the_bake(self):
        """FIX.716 (b): the answer's `storey` is carried into the bake's levels, so miniature_levels() digs the cellar under its land (s1130k's
        bake dropped it here: 9175 A Hidden Cellar stood on 9174 Flimsy Hut's floor, the way down climbed nothing)."""
        from bake.inputs import miniature_levels
        answer = {"realised": {"1": [0, 0, 1, 1, 0], "2": [0, 0, 1, 1, -1]},
                  "levels": {"1": {"space": "s", "lift": 0.0, "storey": 0}, "2": {"space": "s", "lift": -4.6, "storey": -1}},
                  "spaces": {"s": {"floor_by": "room", "front_room": "1"}}}
        source = {}
        spaces.spaces_of(answer, {"1", "2"}, source)
        self.assertEqual(source["levels"]["2"]["storey"], -1)
        floors, levels, stands = miniature_levels.miniature_levels({"rooms": source["levels"], "spaces": source["space_levels"]},
                                                                   {"1": (10.0, 0.0, 0.0), "2": (10.0, 0.0, 0.0)})
        self.assertAlmostEqual(stands["2"], 5.4)

    def test_a_miniatures_empty_cells_are_the_lands(self):
        """FIX.662 (FEAT.216 point 2): an L-shaped house with a cellar under one room and an empty corner in a 2 x 2 box. The answer's
        `room_cells` (LayoutLand.ground_cells(): the cells its rooms take on any storey, the cellar's under its room) leave the corner out;
        land_cells() gives the corner alone, and the surface owns it (bake/surface/owned_cells.py) while the house's own cells stay unowned.
        A space with no `room_cells` (an answer made before them, or no miniature) gives none."""
        import types
        from bake.surface.owned_cells import owned_cells
        house = {"footprint": [(10, 10), (11, 10), (10, 11), (11, 11)], "room_cells": [(10, 10), (11, 10), (10, 11)]}
        portal = {"footprint": [(20, 20)]}
        self.assertEqual(spaces.land_cells({"house": house, "portal": portal}), [[11, 11]])
        self.assertEqual(spaces.land_cells({"portal": portal}), [])
        cellar = {"rect": (9.5, 9.5, 1.0, 1.0), "realised": True, "id": "a"}
        C = types.SimpleNamespace(box={"west": 9, "east": 12, "south": 9, "north": 12}, rooms={"a": cellar}, traps={}, bridges={}, entrances=[],
                                  terraces=[], realised_over_cellars=["a"], land_cells=[tuple(c) for c in spaces.land_cells({"house": house})])
        owned = owned_cells(C)
        at = lambda x, y: bool(owned[C.box["north"] - y, x - C.box["west"]])
        self.assertTrue(at(11, 11), "the empty corner is the land's")
        self.assertFalse(at(10, 10) or at(11, 10) or at(10, 11), "the house over a cellar keeps its own ground")

    def test_the_cells_of_a_gem_without_a_drawn_portal_are_the_lands(self):
        import types

        from bake.surface.owned_cells import owned_cells
        gem = {"laid": True, "bed": "-1", "space": "valley", "cells": [[10, 10]]}

        def owned(entrances, **over):
            C = types.SimpleNamespace(box={"west": 9, "east": 12, "south": 9, "north": 12}, rooms={}, traps={}, bridges={}, entrances=entrances,
                                      sockets=[dict(gem, **over)])
            return np.argwhere(owned_cells(C)).tolist()
        no_cell = {"space": "valley", "display": "portal", "cells": []}
        self.assertEqual(owned([no_cell]), [[2, 1]])
        self.assertEqual(owned([dict(no_cell, cells=[[11, 11]])]), [[1, 2]], "its portal's cells, not the gem's")
        for over in ({"laid": False}, {"bed": None}, {"space": None}):
            self.assertEqual(owned([no_cell], **over), [], over)

    def test_portal_display_has_one_owner(self):
        """BakeAnswer.portal_display() decides a Portal's `display`; Python reads it. A second copy of the rule (a def of the
        name, or the look-to-display words next to a `look` test) in tools/ is a failure (BAKE.19). The hand's display words
        (SpaceSchema.said_display, fact space.display) are another fact: its registered Python mirror says them."""
        mirrors = {ROOT / mirror["file"].split(":", 1)[0] for row in json.loads((ROOT / "docs" / "contracts" / "facts.json").read_text())["rows"]
                   if row["id"] == "space.display" for mirror in row["mirrors"]}
        for path in sorted((ROOT / "tools").rglob("*.py")) + sorted((ROOT / "bake").rglob("*.py")):
            text = path.read_text()
            self.assertNotIn("def portal_display", text, "%s decides portal_display; BakeAnswer owns it" % path)
            if "bake" in path.parts and path not in mirrors:
                self.assertFalse('"miniature"' in text and '"legendhome"' in text and "look" in text,
                                 "%s maps a Portal's look to its display; read the answer's `display`" % path)


class SpaceDisplay(unittest.TestCase):
    """bake/layout_py/space_schema.py says a space's display as SpaceSchema.said_display() does (tests/space_schema_predicates_smoke.gd's cases)."""

    def test_the_hands_display_words_read_as_the_game_reads_them(self):
        from bake.layout_py import space_schema
        for layout_word, file_word in space_schema.DISPLAYS.items():
            self.assertEqual(space_schema.DISPLAYS[space_schema.said_word(file_word)], file_word, layout_word)
        self.assertEqual(sorted(set(space_schema.DISPLAYS.values())), ["group", "hidden", "instance", "miniature"])
        self.assertEqual(space_schema.said_display({"display": "instance"}), "portal")
        self.assertEqual(space_schema.said_display({"display": "miniature"}), "miniature")
        self.assertEqual(space_schema.said_display({"portals": {"front": {"look": "door"}}, "display": "instance"}), space_schema.LEGEND_HOME)
        self.assertEqual(space_schema.said_display({}), "")
        self.assertEqual(space_schema.LEGEND_HOME, "legendhome")


if __name__ == "__main__":
    unittest.main()
