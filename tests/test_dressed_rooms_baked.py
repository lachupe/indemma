"""A room its words cut in rock and line with dressed stone (the room field `dressed`) is baked as cut in rock: every wall it owns says so, so a
dwarven way in it keeps the width the rock's arch had (bake/edges/kit_face.py cut_in_rock(), clear_gate()). A wall another room owns wears that
room's stone and is not asked.

    python3 -m unittest tests.test_dressed_rooms_baked
"""
# reads: world
import gzip
import json
import os
import unittest

from bake.inputs import pandora_survey
from bake.shared import keys, mapxml, paths

EDGES = os.path.join(paths.ROOT, "data", "world", "edges.json.gz")
LAYERS = ("layout_hand.json", "readings.json", "readings_places.json")


def dressed_rooms():
    asked = set()
    for name in LAYERS:
        with open(os.path.join(paths.ROOT, "data", "overlays", name), encoding="utf-8") as handle:
            asked |= {key for key, row in json.load(handle)["rooms"].items() if isinstance(row, dict) and row.get("dressed")}
    of_map = keys.overlay_keys(pandora_survey.load_mmapper(mapxml.default_map()))
    return {str(room) for room, key in of_map.items() if key in asked}


def own_walls(edges, rooms):
    for edge in edges:
        for end in "ab":
            face = edge.get("kit_" + end)
            if face and str(edge.get(end)) in rooms and not face.get("of"):
                yield edge["key"], str(edge[end]), face


class DressedRooms(unittest.TestCase):
    def test_every_wall_a_dressed_room_owns_is_cut_in_rock(self):
        if not os.path.exists(EDGES):
            self.skipTest("no baked world")
        with gzip.open(EDGES, "rt", encoding="utf-8") as handle:
            walls = list(own_walls(json.load(handle)["edges"], dressed_rooms()))
        self.assertTrue(walls, "no wall of a dressed room was baked")
        self.assertEqual([(key, room) for key, room, face in walls if not face.get("hewn")], [])


if __name__ == "__main__":
    unittest.main()
