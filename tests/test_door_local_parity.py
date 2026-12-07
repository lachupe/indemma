import json
import os
import sys
import types
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.room_facts.catalogue import Catalogue  # noqa: E402
from bake.room_facts.layout import WORLD, Layout  # noqa: E402
from bake.sides import geometry  # noqa: E402

FIXTURE = os.path.join(ROOT, "tests", "fixtures", "parity", "door_local.json")


def world_of(rooms):
    made, pieces = {}, {}
    for rid, given in rooms.items():
        exits = {direction: {"outgoing": [to], "flags": ["EXIT"], "door_flags": [], "door_name": ""} for direction, to in given.get("exits", {}).items()}
        made[rid] = {"room_id": rid, "server_id": "", "name": "", "fields": {"terrain": ["FIELD"]}, "exits": exits, "coord": tuple(given["cell"]),
                     "key": "mm:" + rid}
        pieces[rid] = {"frame": WORLD, "space": WORLD, "cell": list(given["cell"]), "centre": given.get("centre", given["cell"][:2]),
                       "size": given.get("size", [1.0, 1.0])}
    layout = Layout(pieces)
    at = {}
    for rid, given in rooms.items():
        at.setdefault(tuple(given["cell"]), []).append(rid)
    for rid in rooms:
        pieces[rid]["edge_rooms"] = [[at.get(cell, []) for cell in geometry.edge_cells(layout, rid, side)] for side in range(4)]
    return types.SimpleNamespace(catalogue=Catalogue(made), layout=layout)


def answer(world, room, side):
    return [float(part) for part in geometry.door_local(world, room, side)]


class DoorLocalParity(unittest.TestCase):
    def test_the_python_mirror_answers_the_shared_rows(self):
        with open(FIXTURE, encoding="utf-8") as handle:
            fixture = json.load(handle)
        self.assertTrue(fixture["rows"])
        world = world_of(fixture["rooms"])
        for row in fixture["rows"]:
            self.assertEqual(answer(world, row["room"], row["side"]), row["is"], "%s side %d" % (row["room"], row["side"]))

    def test_the_rows_hold_every_way_a_stretch_is_chosen(self):
        with open(FIXTURE, encoding="utf-8") as handle:
            fixture = json.load(handle)
        world = world_of(fixture["rooms"])
        seen = set()
        for row in fixture["rows"]:
            rid, side = row["room"], row["side"]
            if not world.layout.of(rid):
                seen.add("no room")
                continue
            on_side = world.layout.edge_rooms(rid, side)
            leads = world.catalogue.targets(rid, geometry.HORIZONTAL[side])
            if any(target in rooms for rooms in on_side for target in leads):
                seen.add("led to")
            elif any(all(room == rid for room in rooms) for rooms in on_side):
                seen.add("free")
            else:
                seen.add("middle")
            if len(on_side) > 1 and row["is"] != [float(v) for v in (geometry.NORMALS[side][0] * 8.0, geometry.NORMALS[side][1] * 8.0)]:
                seen.add("off the middle")
        self.assertEqual(seen, {"no room", "led to", "free", "middle", "off the middle"})


if __name__ == "__main__":
    unittest.main()
