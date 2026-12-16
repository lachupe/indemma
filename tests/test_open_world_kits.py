"""No kit wall in the open world (FEAT.271 step 5; the user, 2026-11-25: no kit walls anywhere in the open world): on the world's land and
its storeys the bake lays a kit wall only as a building model's inside (side_kits.model_inside(), side_small.under_model(): the header's
`inside_only`, seen with the model taken off); every other side with kit facts is the land's own course. A rule test on synthetic edges and
a contract on the baked side_pieces.bin (MUME_WORLD_FINE, else data/world): no kit module on the world's frame outside a building's inside,
but the rooms tools/place_by_hand/house_exceptions.json names (a ratchet at 0, it only falls).

    python3 -m unittest tests.test_open_world_kits
"""
# reads: world
import gzip
import json
import os
import struct
import unittest

from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_kits as sk
from tests.test_side_kits import closed, face, room, stone

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# The kit modules (side_kits: a cave kit's rock, a worked stone kit, a culture's wall kit, a wall look's built piece); a town's wall modules
# (props), a ring's and a row's house models (town) are not kit walls.
MODULES = ("kit:cavekit/", "kit:dungeonkit/", "kit:wallkits/", "kit:look/")
CEILING = 0      # only falls


def open_world(over=None, **rooms):
    return {"rooms": rooms, "open_world": True, "over": over or {}}


class Rule(unittest.TestCase):
    def test_no_kit_wall_on_the_open_world_but_under_a_model(self):
        world = open_world(f=room(0, 0), h=room(1, 0, "INDOORS"))
        for e in (closed("f", "east", "h", "west", kit_a=face(), kit_b=face()),           # a cave's rock on the land
                  closed("h", "east", kit_a=stone("building")),                           # a house's wall with nobody across
                  closed("f", "east", "h", "west", kit_a=stone(), kit_b=stone("building")),
                  closed("f", "east", "h", "west", kit_a=face())):                        # a face its room's builders kept
            self.assertIsNone(sk.decide(world, e), e["key"])
        world["over"] = {"h": "building"}
        self.assertEqual(sk.decide(world, closed("h", "east", kit_a=stone("building"))), "lay")      # the building's inside
        self.assertEqual(sk.decide(world, closed("f", "east", "h", "west", kit_a=face())), "client")    # its lone face (side_kits.lone_face())

    def test_a_field_wall_stays_a_course(self):
        world = open_world(f=room(0, 0), g=room(0, 1))
        self.assertEqual(sk.decide(world, closed("f", "north", "g", "south", kit_a=stone(), kit_b=stone())), "field")

    def test_a_frame_keeps_its_kit_walls(self):
        world = {"rooms": {"f": room(0, 0), "c": room(1, 0)}, "framed": True}
        self.assertEqual(sk.decide(world, closed("f", "east", "c", "west", kit_a=face(), kit_b=face())), "lay")

    def test_an_indoors_room_of_the_open_world_takes_the_land_its_name_says(self):
        world = open_world()
        self.assertEqual(sc.land_terrain(world, "1", {"terrain": "INDOORS", "name": "Utterly Dark Forest"}), "FOREST")
        self.assertEqual(sc.land_terrain(world, "1", {"terrain": "INDOORS", "name": "On High Branches"}), "FOREST")
        self.assertEqual(sc.land_terrain(world, "1", {"terrain": "INDOORS", "name": "A Very Dark Misty Place"}), "INDOORS")
        world["over"] = {"1": "building"}
        self.assertEqual(sc.land_terrain(world, "1", {"terrain": "INDOORS", "name": "Forest Shelter"}), "INDOORS")     # a model's room is its building
        self.assertEqual(sc.land_terrain({"rooms": {}}, "1", {"terrain": "INDOORS", "name": "Dark Forest"}), "INDOORS")   # a frame's room


def kit_sides(folder):
    """{edge key: kit modules} laid on the world's frame (frame 0, any storey) of folder's side_pieces.bin outside the header's `inside_only`;
    None where there is no baked file, or one baked before the rule."""
    path = os.path.join(folder, "side_pieces.bin")
    if not os.path.exists(path):
        return None
    with open(path, "rb") as handle:
        raw = handle.read()
    if raw[:1] == b"Z":
        from compression import zstd
        raw = zstd.decompress(raw[1:])
    elif raw[:1] == b"D":
        import zlib
        raw = zlib.decompress(raw[1:])
    import numpy as np
    from bake.side_pieces.side_pieces import RECORD
    size = struct.unpack_from("<I", raw, 4)[0]
    header = json.loads(raw[8:8 + size])
    body = np.frombuffer(raw, RECORD, header["count"], 8 + size)
    if header.get("open_world_kits") != "model_inside":
        return None         # baked before the rule (bake/side_pieces/side_frames.py encode()): the next bake is held to it
    world = np.zeros(len(body), bool)
    for _, _, first, count, frame, _ in header.get("tiles") or ():
        world[first:first + count] = frame == 0
    modules = np.array([str(m).startswith(MODULES) for m in header["meshes"]] or [False])
    inside = set(header.get("inside_only") or ())
    out = {}
    for i in np.nonzero(world & modules[body["mesh"]])[0]:
        key = header["edges"][int(body["edge"][i])]
        if key not in inside:
            out[key] = out.get(key, 0) + 1
    return out


class Baked(unittest.TestCase):
    def test_no_kit_module_on_the_world_outside_a_buildings_inside(self):
        folder = os.environ.get("MUME_WORLD_FINE") or os.path.join(ROOT, "data", "world")
        sides = kit_sides(folder)
        if sides is None:
            self.skipTest("no side_pieces.bin baked with the rule in " + folder)
        with open(os.path.join(ROOT, "tools", "place_by_hand", "house_exceptions.json"), encoding="utf-8") as handle:
            excepted = set(json.load(handle)["rooms"])
        left = sorted(k for k in sides if not {h.split(":")[0] for h in k.split("|") if h} & excepted)
        self.assertLessEqual(len(left), CEILING, "kit walls in the open world, seen from outside: %s" % left[:12])


if __name__ == "__main__":
    unittest.main()
