"""A realised room of water on its space's ground is the water's (110683 Shallow Gulf, the Log Jam in the Anduin): the surface plates it as a
blob, not a miniature's terrace; the water bake takes it into its reaches; the floor stage levels it with its water. A room of water lifted
off its ground or sunk under it (a grotto up a cliff face, the river of a valley hidden in a ridge) stays its miniature's built floor.

    python3 -m unittest tests.test_water_of_the_land
"""
import types
import unittest

import numpy as np

from bake.surface import surface_plates
from bake.surface import surface_io
from bake.water import water_bake
from bake.land import hand
from bake.land import fine


def room(name, terrain, x, exits=()):
    return {"name": name, "terrain": terrain, "x": x, "y": 0, "z": 0, "exits": list(exits), "desc": "", "area": ""}


def cell(x, storey=0):
    return (x - 0.5, -0.5, 1, 1, storey)


class WaterOfTheLand(unittest.TestCase):
    rooms = {"1": room("A Gulf", "WATER", 0), "2": room("A Grotto", "SHALLOW", 3), "3": room("A House", "INDOORS", 6),
             "4": room("A Hidden River", "WATER", 9), "5": room("A Loft Pool", "WATER", 12)}
    realised = {"1": cell(0), "2": cell(3), "3": cell(6), "4": cell(9), "5": cell(12, storey=1)}
    offsets = {"1": {"space": "a", "lift": 0}, "2": {"space": "b", "lift": 1.238}, "3": {"space": "c", "lift": 0},
               "4": {"space": "d", "lift": -7.667}, "5": {"space": "e", "lift": 0}}

    def test_only_water_on_its_ground_of_storey_zero_is_the_waters(self):
        self.assertEqual(fine.water_of_the_land(self.rooms, self.realised, self.offsets), {"1"})

    def test_the_surface_plates_it_as_water_and_no_terrace(self):
        specs = [{"id": i, "rect": tuple(self.realised[i][:4]), "f": 0.0, "words": False, "exits": {}} for i in self.rooms]
        inputs = surface_io.surface_inputs(self.rooms, specs, {}, {}, set(), self.realised, np.zeros((4, 4)), None, {"west": -1, "north": 1}, 1,
                                           None, 0.0, {"levels": {"rooms": self.offsets, "spaces": {}}, "miniatures": {i: "m" + i for i in self.rooms}})
        self.assertNotIn("1", inputs["realised"])
        rooms, _, _ = surface_plates.make_rooms(inputs)
        kinds = {i: surface_plates.plate_kind(r) for i, r in rooms.items()}
        self.assertEqual(kinds["1"], "blob")
        self.assertEqual((kinds["2"], kinds["3"], kinds["4"]), ("built", "built", "built"))
        plates = {i: {"kind": k, "f": 0.0, "tilt": (0.0, 0.0)} for i, k in kinds.items()}
        self.assertIn("1", water_bake.water_rooms(types.SimpleNamespace(rooms=rooms, plate_by_id=plates)))
        self.assertNotIn("2", water_bake.water_rooms(types.SimpleNamespace(rooms=rooms, plate_by_id=plates)))

    def test_the_floor_stage_levels_it_with_its_water(self):
        rooms = {"1": room("A Gulf", "WATER", 0, [("east", ["2"], [])]), "2": room("The Sea", "WATER", 1, [("west", ["1"], [])])}
        for offset, moved in ((0, 1), (1.238, 0)):
            specs = [{"id": "1", "rect": (-0.5, -0.5, 1, 1), "f": 0.7, "words": False, "exits": {}},
                     {"id": "2", "rect": (0.5, -0.5, 1, 1), "f": 0.5, "words": False, "exits": {}}]
            got = hand.water_floors(specs, rooms, {"1": cell(0)}, {}, set(), {"lakes": []}, [], offsets={"1": {"space": "a", "lift": offset}})
            self.assertEqual(got, moved)
            self.assertEqual(specs[0]["f"] == specs[1]["f"], bool(moved))


if __name__ == "__main__":
    unittest.main()
