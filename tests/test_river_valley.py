# tier: fast
import os
import sys
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
from bake.land import water_rules, window_solve  # noqa: E402
from bake.land.bank_levels import bank_floors  # noqa: E402
from bake.land.room_reaches import room_reaches  # noqa: E402
from bake.land.water_links import water_links  # noqa: E402

def room(i, x, y, f, terrain="WATER", exits=(), size=1.0):
    return {"id": i, "x": x, "y": y, "terrain": terrain, "f": f, "name": "Room " + i, "exits": list(exits), "desc": "",
            "rect": (x - size / 2.0, y - size / 2.0, size, size), "cx": x, "cy": y}


def land(i, x, y, f, **kw):
    return room(i, x, y, f, terrain="FIELD", **kw)


def levels(rooms, **kw):
    water = {r["id"]: r for r in rooms if r["terrain"] == "WATER"}
    dry = {r["id"]: r for r in rooms if r["terrain"] != "WATER"}
    reaches, reach_of = room_reaches(water, {i: r["f"] for i, r in water.items()}, water_links(water, {})[0], set(), kw.pop("falls", []),
                                     bank_floors(water, dry), land=dry, **kw)
    return {i: reaches[k]["level"] for i, k in reach_of.items()}


class Level(unittest.TestCase):
    def test_a_diagonal_room_with_no_ground_between_holds_the_water_down(self):
        water = {i: r for i, r in (("1", room("1", 5, 5, 30.0)), ("2", room("2", 6, 5, 30.0)))}
        self.assertEqual(bank_floors(water, {"9": land("9", 6, 6, 29.5, size=0.5)})["1"], 29.5)
        corner = levels([room("1", 5, 5, 30.0), room("2", 5, 4, 30.0), land("9", 6, 4, 27.0, size=0.5), land("8", 4, 6, 40.0)])
        self.assertLessEqual(corner["1"], 26.9 + 0.05, corner)

    def test_ground_between_holds_the_water_off_a_diagonal_room(self):
        level = levels([room("1", 5, 5, 30.0), land("9", 6, 6, 27.0)])
        self.assertEqual(level["1"], 30.0, level)

    def test_a_bank_room_a_cell_away_holds_the_water_down_though_their_rects_do_not_meet(self):
        level = levels([room("1", 5, 5, 30.0, size=0.5), land("9", 6, 5, 28.0, size=0.5)])
        self.assertLessEqual(level["1"], 27.9 + 0.05, level)

    def test_a_deep_valley_takes_the_river_down_however_far_and_downstream_with_it(self):
        rooms = [room("1", 5, 5, 30.0, exits=[("east", ["2"], ["FLOW"])]), room("2", 6, 5, 29.0, exits=[("west", ["1"], [])]),
                 land("9", 5, 6, 22.0)]
        level = levels(rooms, course={("1", "2")})
        self.assertLessEqual(level["1"], 21.9 + 0.05, level)
        self.assertLessEqual(level["2"], level["1"], level)

    def test_a_hand_floor_stays_where_the_hand_set_it(self):
        level = levels([room("1", 5, 5, 30.0), land("9", 5, 6, 22.0)], held={"1"})
        self.assertEqual(level["1"], 30.0, level)

    def test_the_sea_keeps_its_level_under_its_shore(self):
        level = levels([room("1", 5, 5, 0.0), land("9", 5, 6, -3.0)], sea=({"1"}, 0.0))
        self.assertEqual(level["1"], 0.0, level)

    def test_a_fall_keeps_its_drop_when_the_bank_takes_the_top_down(self):
        rooms = [room("1", 5, 5, 30.0), room("2", 6, 5, 22.0), land("9", 5, 6, 26.0)]
        level = levels(rooms, falls=[("1", "2")], drops={("1", "2"): 6.0})
        self.assertLessEqual(level["1"], 25.9 + 0.05, level)
        self.assertLessEqual(level["2"], level["1"] - 6.0 + 0.2, level)


class Last(unittest.TestCase):
    def test_the_last_channel_cut_keeps_the_storys_fall(self):
        height = {"1": 20.0, "2": 26.0, "3": 22.0}
        solved = {"flows": [("1", "2"), ("2", "3")]}
        story = {"guarantees": [("fall", "2", "3", 4.0)]}
        window_solve.let_water_down_last(height, solved, story, {}, 0.6, 8.0, {}, set())
        self.assertGreaterEqual(height["2"] - height["3"], 4.0 - 0.01, height)
        self.assertLessEqual(height["3"], 22.0, height)


if __name__ == "__main__":
    unittest.main()
