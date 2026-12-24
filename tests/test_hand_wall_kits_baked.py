"""A room whose hand line states its wall kit (the room field `wall_kit`, FEAT.753) is baked in that kit: every wall it owns wears it, and no bare post
of the land's own way frames stands between two rooms of its space, where the kit or the ring's gate frames the way.

    python3 -m unittest tests.test_hand_wall_kits_baked
"""
# reads: world
import gzip
import json
import os
import unittest

import numpy as np

from bake.inputs import pandora_survey
from bake.shared import keys, mapxml, paths
from bake.side_pieces import side_pieces_file

WORLD = os.path.join(paths.ROOT, "data", "world")
EDGES = os.path.join(WORLD, "edges.json.gz")
PIECES = os.path.join(WORLD, "side_pieces.bin")
HAND = os.path.join(paths.ROOT, "data", "overlays", "layout_hand.json")
BARE = "post"


def stated():
    with open(HAND, encoding="utf-8") as handle:
        rows = {key: row["wall_kit"] for key, row in json.load(handle)["rooms"].items() if isinstance(row, dict) and row.get("wall_kit")}
    of_map = keys.overlay_keys(pandora_survey.load_mmapper(mapxml.default_map()))
    return rows, {str(room): rows[key] for room, key in of_map.items() if key in rows}


def other_walls(edges, kits):
    """(the walls the rooms `kits` own that wear their kit, those that wear another): sorted "edge room" lines."""
    kept, lost = [], []
    for edge in edges:
        for end in "ab":
            face, room = edge.get("kit_" + end), str(edge.get(end))
            if face and room in kits and not face.get("of"):
                (kept if face.get("kit") == kits[room] else lost).append("%s %s" % (edge["key"], room))
    return sorted(kept), sorted(lost)


def neighbours(frames, kits):
    """Every room of the spaces that hold a room of `kits`."""
    return {room for frame in frames.values() if any(room in kits for room in frame.get("rooms", {})) for room in frame["rooms"]}


def bare_posts(names, meshes, edge_of, mesh_of, rooms):
    """The sides between two of `rooms` with a bare post among the pieces (`edge_of`, `mesh_of`: indices into `names` and `meshes`)."""
    posts = [k for k, mesh in enumerate(meshes) if mesh == BARE]
    found = {names[k] for k in np.unique(np.asarray(edge_of)[np.isin(mesh_of, posts)])}
    return sorted(key for key in found if all(face.split(":")[0] in rooms for face in key.split("|")))


class HandWallKits(unittest.TestCase):
    def test_a_wall_in_another_kit_is_named(self):
        edges = [{"key": "1:east|2:west", "a": "1", "b": "2", "kit_a": {"kit": "logs"}, "kit_b": {"kit": "logs", "of": "1"}},
                 {"key": "1:north|", "a": "1", "b": "", "kit_a": {"kit": "stone"}}]
        self.assertEqual(other_walls(edges, {"1": "logs", "2": "hides"}), (["1:east|2:west 1"], ["1:north| 1"]))

    def test_a_bare_post_is_found_between_two_rooms_of_the_space_only(self):
        names, meshes = ["1:north|2:south", "3:north|4:south"], ["kit/post", "post", "log"]
        self.assertEqual(bare_posts(names, meshes, [0, 0, 1, 1], [0, 2, 1, 2], {"1", "2"}), [])
        self.assertEqual(bare_posts(names, meshes, [0, 1], [1, 1], {"1", "2", "3"}), ["1:north|2:south"])
        self.assertEqual(neighbours({"camp": {"rooms": {"1": [], "2": []}}, "town": {"rooms": {"3": []}}}, {"2": "logs"}), {"1", "2"})

    def test_every_stated_room_is_baked_in_its_kit_without_bare_posts(self):
        if not os.path.exists(EDGES) or not os.path.exists(PIECES):
            self.skipTest("no baked world")
        rows, kits = stated()
        self.assertEqual(len(kits), len(rows), "a stated room is not on the map")
        with gzip.open(EDGES, "rt", encoding="utf-8") as handle:
            table = json.load(handle)
        kept, lost = other_walls(table["edges"], kits)
        if not kept:
            self.skipTest("the world was baked before FEAT.753's rooms (NEEDS BAKE)")
        self.assertEqual(lost, [])
        head, rec = side_pieces_file.read(PIECES)
        self.assertEqual(bare_posts(head["edges"], head["meshes"], rec["edge"], rec["mesh"], neighbours(table["frames"], kits)), [])


if __name__ == "__main__":
    unittest.main()
