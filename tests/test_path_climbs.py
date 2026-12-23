import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.layout import land_layout  # noqa: E402
from bake.ways import ground_asks, ground_between  # noqa: E402


class Laid:
    def __init__(self, paths=None, drawn=True):
        self.fields = {"paths": paths or {}}
        self.paths_drawn = drawn

    def paths_touching(self, rid):
        return land_layout.LandLayout({}, {}, self.fields, None, {}).paths_touching(rid)

    def edge_point(self, rid, side):
        return (16.0, 2.0, -8.0)

    def rect_of(self, rid):
        return (0.0, 0.0, 1.0, 1.0)

    def land_holds(self, rid):
        return False


def climb(room, side, rise, steep=True, a="1", b="2"):
    return {"from": a, "to": b, "pivot": "", "steep": steep, "climb": {"room": room, "side": side, "rise": rise}}


class Climbs(unittest.TestCase):
    def between(self):
        calls = []

        def made(laid, a, b, land, *rest):
            calls.append((a, b, land))
            return {"piece": "ledge", "course": []}
        return calls, mock.patch.object(ground_between, "between", made)

    def test_a_steep_climb_out_of_its_room_runs_past_the_side_onto_the_rise(self):
        laid = Laid({"1|east": climb("1", 2, 3.0)})
        calls, patch = self.between()
        with patch:
            found = ground_asks.climbs(laid, "1")
        self.assertEqual(len(found), 1)
        a, b, land = calls[0]
        self.assertEqual(a, (16.0, 2.0, -8.0))
        self.assertEqual(b, (16.0 + ground_asks.ACROSS, 5.0, -8.0))
        self.assertFalse(land)

    def test_a_climb_of_another_room_a_gentle_path_or_undrawn_paths_give_none(self):
        calls, patch = self.between()
        with patch:
            for laid in (Laid({"1|east": climb("2", 2, 3.0)}), Laid({"1|east": climb("1", 2, 3.0, steep=False)}),
                         Laid({"1|east": climb("1", 2, 3.0)}, drawn=False)):
                self.assertEqual(ground_asks.climbs(laid, "1"), [])
        self.assertEqual(calls, [])

    def test_one_climb_a_side(self):
        laid = Laid({"1|east": climb("1", 2, 3.0), "1|up": climb("1", 2, 2.0, a="1", b="5"), "1|north": climb("1", 1, 2.0, a="1", b="6")})
        calls, patch = self.between()
        with patch:
            found = ground_asks.climbs(laid, "1")
        self.assertEqual([record["climb"]["side"] for record, _way in found], [2, 1])


if __name__ == "__main__":
    unittest.main()
