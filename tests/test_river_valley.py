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
from bake.planes import room_planes  # noqa: E402
from bake.surface import surface_bake  # noqa: E402

BOX = {"west": 0, "east": 12, "south": 0, "north": 12}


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


def planes(rooms, water, hold=(), sea=()):
    inputs = surface_bake.synthetic(BOX, rooms, land=30.0)
    inputs["banks"] = water_rules.bank_rooms([r["id"] for r in rooms], inputs["map"])
    inputs["sea_water"] = list(sea)
    got = room_planes.solve(inputs, {}, set(hold), {}, say=lambda m: None, water_levels=water)
    return {i: plane[0] for i, plane in got.items()}


class Planes(unittest.TestCase):
    def rooms(self):
        return [room("1", 6, 6, 36.0), land("2", 6, 5, 33.0, exits=[("west", ["3"], [])]), land("3", 5, 5, 33.0, exits=[("east", ["2"], [])])]

    def test_a_dry_room_under_a_river_is_not_raised_for_it(self):
        floor = planes(self.rooms(), {"1": 36.0})
        self.assertLess(floor["2"], 33.3, floor)
        self.assertLess(floor["3"], 33.3, floor)

    def test_a_walk_down_does_not_take_a_bank_room_to_the_waters_level(self):
        rooms = [room("1", 6, 6, 36.0), land("2", 5, 5, 37.0, exits=[("west", ["3"], [])]), land("3", 4, 5, 29.0)]
        floor = planes(rooms, {"1": 36.0}, hold={"3"})
        self.assertGreaterEqual(floor["2"], 36.0 + water_rules.BANK_UNDER - 0.04, floor)

    def test_a_dry_room_under_the_sea_rises_as_before(self):
        floor = planes(self.rooms(), {"1": 36.0}, sea=["1"])
        self.assertGreaterEqual(floor["2"], 36.0, floor)

    def test_a_path_beside_a_lowered_river_comes_down_only_as_far_as_its_limit_needs(self):
        rooms = [room("1", 6, 6, 20.0, exits=[("south", ["2"], [])]), land("2", 6, 5, 30.0, exits=[("north", ["1"], [])])]
        floor = planes(rooms, {"1": 20.0})
        self.assertLessEqual(floor["2"], 20.0 + room_planes.WALK_CAP + 0.05, floor)
        self.assertLessEqual(floor["2"], 30.0, floor)
        near = planes([room("1", 6, 6, 29.8, exits=[("south", ["2"], [])]), land("2", 6, 5, 30.0, exits=[("north", ["1"], [])])], {"1": 29.8})
        self.assertAlmostEqual(near["2"], 30.0, delta=0.1, msg=str(near))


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
