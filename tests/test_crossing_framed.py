import os
import sys
import types
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.edges import edge_pieces  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402
from bake.room_rules.room_facts.layout import WORLD, Layout  # noqa: E402
from bake.room_rules.side_records import geometry  # noqa: E402

WEST, NORTH, EAST, SOUTH = range(4)


def street():
    made, pieces = {}, {}
    for at in range(8):
        rid = str(at + 1)
        exits = {direction: {"outgoing": [str(to)], "flags": ["EXIT"], "door_flags": [], "door_name": ""}
                 for direction, to in (("west", at), ("east", at + 2)) if 1 <= to <= 8}
        made[rid] = {"room_id": rid, "server_id": "", "name": "", "fields": {"terrain": ["FIELD"]}, "exits": exits, "coord": (at, 0, 0),
                     "key": "mm:" + rid}
        pieces[rid] = {"frame": WORLD, "space": WORLD, "cell": [at, 0, 0], "centre": [at, 0], "size": [1.0, 1.0]}
    return types.SimpleNamespace(catalogue=Catalogue(made), layout=Layout(pieces))


def along(world, a, b):
    lists = [[], [], [b], []] if int(b) > int(a) else [[b], [], [], []]
    return float(geometry.way_crossing(world, a, b, lists)[1])


def shifted(world):
    return [at for at in range(1, 8) if abs(along(world, str(at), str(at + 1))) > 0.001]


def row(kind, a, b):
    return {"frame": {"kind": kind}, "faces": {"a": {"room": a, "dir": "east"}, "b": {"room": b, "dir": "west"}}}


class AFramedWayStandsOnItsPath(unittest.TestCase):
    def test_a_way_with_a_frame_on_either_face_crosses_at_the_middle_from_both_rooms(self):
        world = street()
        moved = shifted(world)
        self.assertTrue(moved)
        a, b = str(moved[0]), str(moved[0] + 1)
        for framed in ({a: 1 << EAST}, {b: 1 << WEST}):
            world.layout.framed_sides = framed
            self.assertEqual((along(world, a, b), along(world, b, a)), (0.0, 0.0), framed)

    def test_a_frame_on_another_side_of_the_room_leaves_the_way_its_shift(self):
        world = street()
        before = shifted(world)
        world.layout.framed_sides = {str(rid): 1 << NORTH | 1 << SOUTH for rid in range(1, 9)}
        self.assertEqual(shifted(world), before)

    def test_only_a_row_with_a_frame_marks_the_sides_of_its_faces(self):
        rows = [row("none", "1", "2"), row("arch", "2", "3"), row("kit_gate", "4", "5")]
        self.assertEqual(edge_pieces.framed_sides(rows), {"2": 1 << EAST, "3": 1 << WEST, "4": 1 << EAST, "5": 1 << WEST})
        self.assertEqual(edge_pieces.framed_sides(rows), edge_pieces.framed_sides(rows[::-1]))

    def test_the_key_of_a_row_names_its_rooms_after_the_row_is_gone(self):
        self.assertEqual(edge_pieces.rooms_of_key("mm:1:east|mm:2:west"), ["mm:1", "mm:2"])
        self.assertEqual(edge_pieces.rooms_of_key("mm:1:east|"), ["mm:1"])


if __name__ == "__main__":
    unittest.main()
