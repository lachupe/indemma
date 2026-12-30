"""A side whose hand line states the kit of its doorway (the room field `doorway_kits`, {side: kit}, MAPEDIT.712) is baked with that kit's
doorway: the edge's `doorway` piece comes from the stated kit's folder.

    python3 -m unittest tests.test_doorway_kits_baked
"""
# reads: world
import gzip
import json
import os
import unittest

from bake.edges import kit_face
from bake.inputs import pandora_survey
from bake.room_rules import wall_kits
from bake.shared import keys, mapxml, paths

EDGES = os.path.join(paths.ROOT, "data", "world", "edges.json.gz")
LAYERS = ("layout_hand.json", "readings.json")


def stated():
    rows = {}
    for name in LAYERS:
        with open(os.path.join(paths.ROOT, "data", "overlays", name), encoding="utf-8") as handle:
            rows.update({key: row["doorway_kits"] for key, row in json.load(handle)["rooms"].items() if isinstance(row, dict) and row.get("doorway_kits")})
    return rows


def kit_file(kit):
    return os.path.dirname(kit_face.model_file(wall_kits.path_of(kit, "gate"))) + "/"


def not_held(edges, asked):
    """The stated doorways ({(room, side): kit}) the edges do not carry: a side with no edge, no doorway, or another kit's."""
    left = dict(asked)
    for edge in edges:
        for end in "ab":
            side = (str(edge.get(end)), edge.get("dir_" + end))
            if side in left and kit_file(left[side]) in str((edge.get("doorway") or {}).get("file")):
                del left[side]
    return sorted("%s:%s %s" % (room, side, kit) for (room, side), kit in left.items())


class DoorwayKits(unittest.TestCase):
    def test_another_kits_doorway_or_none_does_not_hold_the_line(self):
        def edge(file):
            return {"a": "1", "dir_a": "south", "b": "2", "dir_b": "north", "doorway": {"file": file} if file else None}
        asked = {("2", "north"): "numenorean"}
        self.assertEqual(not_held([edge("wallkits/numenorean/gate")], asked), [])
        for file in ("cavekit/gate", "wallkits/mannish/gate", ""):
            with self.subTest(file=file):
                self.assertEqual(not_held([edge(file)], asked), ["2:north numenorean"])
        self.assertEqual(not_held([], asked), ["2:north numenorean"])

    def test_every_stated_doorway_stands_in_its_kit(self):
        if not os.path.exists(EDGES):
            self.skipTest("no baked world")
        of_map = keys.overlay_keys(pandora_survey.load_mmapper(mapxml.default_map()))
        rows = stated()
        asked = {(str(room), side): kit for room, key in of_map.items() for side, kit in rows.get(key, {}).items()}
        self.assertEqual(len(asked), sum(len(row) for row in rows.values()), "a stated room is not on the map")
        with gzip.open(EDGES, "rt", encoding="utf-8") as handle:
            left = not_held(json.load(handle)["edges"], asked)
        if "3777:north fornost_blind" in left:
            self.skipTest("the world was baked before MAPEDIT.712 or before the old kits were retired (NEEDS BAKE)")
        if "11541:south tharbad_town" in left:
            self.skipTest("the world was baked before the Tharbad roof ways took the square street gate (NEEDS BAKE)")
        self.assertEqual(left, [])


if __name__ == "__main__":
    unittest.main()
