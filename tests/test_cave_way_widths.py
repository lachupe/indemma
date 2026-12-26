import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import field as fields, mesh, rooms as R, step, tight_ways  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from bake.shared.cave_way_size import WAY_NARROW, WAY_TIGHT  # noqa: E402
from tests.test_cave_shell import place  # noqa: E402

CAMERA = 4.0
WANDER = 1.6
SIZES = (0.5, 0.75, 1.0, 1.5, 2.0)


def sized(k, west, size, owner="natural", chamber=False, south=None, **more):
    return R.Room(str(k), "Tunnel", "CAVERN" if chamber else "TUNNEL", west, 10.0 - size / 2 if south is None else south, size, size, 0, 0.0,
                  "", owner, chamber, **more)


def width(f, x, y, along_x=True):
    off = np.arange(0.0, 14.0, 0.05)
    total = 0.0
    for sign in (1, -1):
        px, py = (np.full(off.shape, x), y + sign * off) if along_x else (x + sign * off, np.full(off.shape, y))
        solid = np.nonzero(f(px, py) >= 0)[0]
        total += off[solid[0]] if len(solid) else off[-1]
    return total


def reading(field, value, basis="stated"):
    return {"features": [["place", field, value, basis, "a quote"]]}


class Words(unittest.TestCase):
    def test_a_reading_a_name_or_the_first_sentence_calls_the_way_itself_narrow(self):
        for name, desc, said in (("Cave", "", reading("width", "narrow")), ("Cave", "", reading("scale", "cramped")),
                                 ("A Narrow Tunnel", "", None), ("Cramped Lair", "", None),
                                 ("Lit Passageway", "The narrow stone passageway bends between the east and north.", None),
                                 ("Crossing", "Here the narrow, stone tunnel splits in two directions.", None),
                                 ("Accessway", "Mushrooms cover the walls of this narrow, steep tunnel.", None)):
            self.assertTrue(tight_ways.is_tight(name, desc, said), (name, desc))

    def test_a_neighbour_a_thing_or_a_ledge_calls_no_way_narrow(self):
        for name, desc, said in (("Damp Cave", "A narrow passage leads west and the cave goes on.", None),
                                 ("Kitchen", "The narrow table fills this room.", None), ("Store", "This narrow table stands in the room.", None),
                                 ("Hollow", "You see no exit but the cramped tunnel through which you came.", None),
                                 ("Den", "This cave is wide. The narrow tunnel is behind you.", None), ("Cave", "", reading("width", "wide")),
                                 ("Cave", "", reading("width", "narrow", "guess")),
                                 ("Narrow Ledge", "", reading("kind", "ledge")), ("Bridge", "", {"features": reading("width", "narrow")["features"]
                                                                                              + reading("kind", "bridge")["features"]})):
            self.assertFalse(tight_ways.is_tight(name, desc, said), (name, desc))


class Widths(unittest.TestCase):
    def test_a_narrow_passage_is_a_tube_of_its_width_whatever_its_box_and_finish(self):
        for owner in ("natural", "rough", "finished"):
            for size in SIZES:
                a, b = sized(1, 10.0, size, owner, tight=True), sized(2, 10.0 + size, size, owner, tight=True)
                f = StoreyField(place([a, b], [("1", "2")]), 0)
                for x in np.linspace(a.centre[0], b.centre[0], 9):
                    self.assertGreaterEqual(width(f, x, a.centre[1]), CAMERA, (owner, size, x))
                    self.assertLessEqual(width(f, x, a.centre[1]), 5.2 + (WANDER if owner == "natural" else 0.0), (owner, size, x))

    def test_a_narrow_passage_no_level_way_meets_still_holds_the_camera(self):
        for owner in ("natural", "rough", "finished"):
            for size in SIZES:
                r = sized(1, 10.0, size, owner, tight=True)
                self.assertGreaterEqual(width(StoreyField(place([r]), 0), *r.centre), CAMERA, (owner, size))

    def test_between_a_narrow_and_a_wide_room_the_way_is_narrow_at_both_ends_whichever_comes_first(self):
        for chamber in (False, True):
            for size in SIZES:
                for first in (True, False):
                    a = sized(1, 10.0, size, chamber=chamber, tight=first)
                    b = sized(2, 10.0 + size, size, chamber=chamber, tight=not first)
                    self.assertEqual(fields.link_radius(a, b)[0], WAY_TIGHT, (chamber, size, first))
                    planned = fields.level_ways(place([a, b], [("1", "2")]), 0)
                    self.assertEqual([row[3] for row in planned], [WAY_TIGHT, WAY_TIGHT])
        plain = [sized(k, 9.0 + k, 1.0, chamber=True) for k in (1, 2)]
        self.assertEqual(fields.link_radius(*plain)[0], fields.WAY_CHAMBERS)

    def test_a_way_out_and_a_troll_holds_way_take_the_rooms_own_width(self):
        room = sized(1, 10.0, 1.0, tight=True)
        self.assertEqual(fields.stub(room, (1, 0))[1], WAY_TIGHT)
        self.assertEqual(room.way, WAY_TIGHT)
        self.assertEqual(sized(1, 10.0, 1.0).way, WAY_NARROW)
        self.assertGreater(sized(1, 10.0, 1.0, tight=True, folk="troll").way, WAY_TIGHT)

    def test_a_narrow_way_is_closed_rock_all_round(self):
        for size in (0.5, 1.0, 1.5):
            rooms = [sized(1, 10.0 - 1.0, 1.0, chamber=True), sized(2, 10.0, size, tight=True), sized(3, 10.0 + size, 1.0, chamber=True)]
            p = place(rooms, [("1", "2"), ("2", "3")])
            f = StoreyField(p, 0)
            self.assertEqual([len(edges) for edges in mesh.loose_edges(f, step.storey_parts(f, p, 0))], [0, 0], size)


if __name__ == "__main__":
    unittest.main()
