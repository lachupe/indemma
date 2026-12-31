"""FIX.668: a house model's pad is the land levelled under the model, in the land's own surface (bake/surface/house_pads.py). Rules on made-up rooms:
  - the pad is the model's drawn footprint (MapRoof's fit: the rooms grown by a wall, the model scaled alike to cover them, no taller than a
    house) and a margin, never the room's square: a small model on a whole cell levels a model-sized pad;
  - a house is the edge table's house record (fact house.front): its rooms on the land, its model, its front; with no front the pad holds
    both turns; its floor's terrain is the land's round it (a town's street, else the land), never INDOORS;
  - on a made-up surface (surface_bake.synthetic(), quick): a house on a small hilltop is flat at its floor under the model, the land eases
    from the pad's rim without a step, and past the pad the hill keeps its slope (no square plate held over it, nothing hangs off the hill).

    python3 -m unittest tests.test_house_pads
"""
import math
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
import numpy as np  # noqa: E402

from bake.planes import building_size, house_footprint
from bake.surface import house_pads  # noqa: E402
from bake.shared.grid import FINE  # noqa: E402

CABIN = "res://assets/props/meshy-houses/Small_Cabin.glb"
SIZE = (7.2, 5.52, 5.64)            # a small cabin (x, y, z), about Small_Cabin's
HOUSE = [{"rooms": ["1", "2"], "model": CABIN, "front": {"room": "1", "dir": "north", "to": "2", "door": True}}]
WALK_STEP = 0.75


def exits(*pairs):
    return [(d, [t], list(flags)) for d, t, *flags in pairs]


class Footprint(unittest.TestCase):
    def test_small_model_on_a_big_cell(self):
        (cx, cy), (hx, hy) = house_footprint.footprint([(3.5, 3.5, 4.5, 4.5)], SIZE, ("north",))
        self.assertAlmostEqual(cx, 4.0)
        self.assertAlmostEqual(cy, 4.0)
        scale = building_size.HOUSE_TALLEST / SIZE[1]          # held to a house's height: smaller than the cell
        self.assertAlmostEqual(hx, SIZE[0] * scale / 2.0, places=3)
        self.assertAlmostEqual(hy, SIZE[2] * scale / 2.0, places=3)
        self.assertLess(hx + house_footprint.MARGIN, 8.0, "the pad is the model's size, not the cell's")

    def test_front_turns_the_footprint(self):
        _c, north = house_footprint.footprint([(3.5, 3.5, 4.5, 4.5)], SIZE, ("north",))
        _c, east = house_footprint.footprint([(3.5, 3.5, 4.5, 4.5)], SIZE, ("east",))
        self.assertAlmostEqual(north[0], east[1], places=3)
        self.assertAlmostEqual(north[1], east[0], places=3)
        _c, both = house_footprint.footprint([(3.5, 3.5, 4.5, 4.5)], SIZE, ())
        self.assertAlmostEqual(both[0], max(north[0], east[0]), places=3, msg="an unknown front: the box holds both turns")
        self.assertAlmostEqual(both[1], max(north[1], east[1]), places=3)


    def test_a_named_house_model_fits_inside_its_box_at_one_scale(self):
        for rects, size in (([(0.0, 0.0, 1.0, 0.5)], (10.0, 3.0, 15.7)), ([(0.0, 0.0, 2.0, 1.0)], (4.0, 3.0, 9.0)),
                            ([(0.0, 0.0, 1.0, 1.0)], (12.0, 2.0, 3.0))):
            for side in ("north", "east"):
                (cx, cy), (hx, hy) = house_footprint.footprint(rects, size, (side,))
                drawn = [v * house_footprint.CELL for v in rects[0]]
                self.assertLessEqual(2 * hx, drawn[2] - drawn[0] + 1e-6, (rects, size, side))
                self.assertLessEqual(2 * hy, drawn[3] - drawn[1] + 1e-6, (rects, size, side))
                along, deep = (size[0], size[2]) if side == "north" else (size[2], size[0])
                self.assertAlmostEqual(hx / along, hy / deep, places=6, msg="one scale every way")

class Rooms(unittest.TestCase):
    def test_a_house_is_its_record(self):
        rooms = {str(k): {"rect": (k - 0.5, 3.5, 1.0, 1.0), "cx": float(k), "cy": 4.0, "exits": exits(("east", str(k + 1)))} for k in (1, 2, 3, 4)}
        plates = {i: {"kind": "blob", "f": 5.0, "tilt": (0.0, 0.0), "reach": 20.0} for i in rooms}
        houses = [{"rooms": ["1", "9"], "model": CABIN, "front": {"room": "1", "dir": "north", "to": "5", "door": True}},
                  {"rooms": ["2"], "model": CABIN}]
        rows = house_pads.lay(rooms, plates, houses, {"1", "2", "3"}, size_of=lambda _path: SIZE)
        self.assertEqual([r["rooms"] for r in rows], [["1"], ["2"]], "one pad a record, its rooms on the land; 3 stands under no model")
        self.assertEqual(plates["3"]["kind"], "blob")
        _c, north = house_footprint.footprint([(0.5, 3.5, 1.5, 4.5)], SIZE, ("north",))
        self.assertEqual(rows[0]["half"], [round(north[0] + house_footprint.MARGIN, 3), round(north[1] + house_footprint.MARGIN, 3)],
                         "the record's front turns the pad")
        _c, both = house_footprint.footprint([(1.5, 3.5, 2.5, 4.5)], SIZE, ())
        self.assertEqual(rows[1]["half"], [round(both[0] + house_footprint.MARGIN, 3), round(both[1] + house_footprint.MARGIN, 3)],
                         "no front: both turns")

    def test_land_terrain(self):
        def rooms(*neighbours):
            out = {"1": {"terrain": "INDOORS", "exits": exits(*[(d, str(k + 2)) for k, (d, _t) in enumerate(neighbours)])}}
            for k, (_d, t) in enumerate(neighbours):
                out[str(k + 2)] = {"terrain": t, "exits": []}
            return out
        self.assertEqual(house_pads.land_terrain("1", rooms(("north", "FIELD"), ("west", "CITY"))), "FIELD", "a tie is the land's")
        self.assertEqual(house_pads.land_terrain("1", rooms(("north", "CITY"), ("west", "CITY"), ("east", "FIELD"))), "CITY")
        self.assertEqual(house_pads.land_terrain("1", rooms(("west", "ROAD"))), "FIELD", "a road is its way, the house's ground the land")
        self.assertEqual(house_pads.land_terrain("1", rooms(("north", "FOREST"), ("south", "FOREST"), ("west", "HILLS"))), "FOREST")


class Miniature(unittest.TestCase):

    def test_a_miniatures_terrace_is_kept(self):
        rooms = {"1": {"rect": (3.5, 3.5, 1.0, 1.0), "cx": 4.0, "cy": 4.0, "exits": exits(("north", "2", "DOOR"))},
                 "2": {"rect": (3.5, 4.5, 1.0, 1.0), "cx": 4.0, "cy": 5.0, "exits": exits(("south", "1"))}}
        plates = {"1": {"kind": "built", "f": 5.0, "tilt": (0.0, 0.0), "reach": 20.0}, "2": {"kind": "built", "f": 5.0, "tilt": (0.0, 0.0), "reach": 20.0}}
        rows = house_pads.lay(rooms, plates, HOUSE, {"1"}, size_of=lambda _path: SIZE)
        self.assertFalse(rows[0]["laid"])
        self.assertEqual(plates["1"]["kind"], "built", "the terrace stays the miniature's plate")
        self.assertNotIn("socket", plates["1"])

    def test_a_world_house_is_laid(self):
        rooms = {"1": {"rect": (3.5, 3.5, 1.0, 1.0), "cx": 4.0, "cy": 4.0, "exits": exits(("north", "2", "DOOR"))}, "2": {"exits": []}}
        plates = {"1": {"kind": "blob", "f": 5.0, "tilt": (0.1, 0.0), "reach": 20.0}}
        rows = house_pads.lay(rooms, plates, HOUSE, {"1"}, size_of=lambda _path: SIZE)
        self.assertTrue(rows[0]["laid"])
        self.assertEqual(plates["1"]["kind"], "socket")


class StoodOnOneRoom(unittest.TestCase):
    def test_the_land_is_levelled_under_the_room_the_model_stands_on_alone(self):
        rooms = {"1": {"rect": (3.5, 3.5, 1.0, 1.0), "cx": 4.0, "cy": 4.0, "exits": exits(("north", "3", "DOOR"))},
                 "2": {"rect": (4.5, 3.5, 1.0, 1.0), "cx": 5.0, "cy": 4.0, "exits": []}, "3": {"exits": []}}
        plates = {i: {"kind": "blob", "f": 5.0, "tilt": (0.0, 0.0), "reach": 20.0} for i in ("1", "2")}
        rows = house_pads.lay(rooms, plates, [dict(HOUSE[0], house_stands=["1"])], {"1", "2"}, size_of=lambda _path: SIZE)
        self.assertEqual((rows[0]["rooms"], rows[0]["centre"]), (["1"], [4.0, 4.0]))
        self.assertEqual(plates["2"]["kind"], "blob")


class Hilltop(unittest.TestCase):

    @classmethod
    def setUpClass(cls):
        from bake.surface import surface_bake as sb
        cls.box = {"west": 0, "east": 8, "south": 0, "north": 8}

        def room(i, x, y, f, ex, terrain="HILLS"):
            return {"id": i, "x": x, "y": y, "terrain": terrain, "f": f, "exits": exits(*ex)}
        rooms = [room("1", 4, 4, 17.0, (("north", "2", "DOOR"), ("south", "3"), ("west", "4"), ("east", "5")), "HILLS"),
                 room("2", 4, 5, 14.5, (("south", "1"),)), room("3", 4, 3, 14.5, (("north", "1"),)),
                 room("4", 3, 4, 14.5, (("east", "1"),)), room("5", 5, 4, 14.5, (("west", "1"),))]
        inputs = sb.synthetic(cls.box, rooms, land=12.0)
        inputs["map"]["1"]["house_floor"] = True
        inputs["houses"] = [{"rooms": ["1"], "model": CABIN, "front": {"room": "1", "dir": "north", "to": "2", "door": True}}]
        inputs["house_sizes"] = {CABIN: building_size.model_size(CABIN)}
        cls.result = sb.build(inputs, "quick", 2, lambda m: None)
        cls.doc = cls.result["document"]
        cls.row = cls.doc["house_pads"]["list"][0]

    def at(self, x, y):
        i = (x - self.box["west"] + 0.5) * FINE - 0.5
        j = (self.box["north"] + 0.5 - y) * FINE - 0.5
        b = self.result["fine"][int(j):int(j) + 2, int(i):int(i) + 2].astype(np.float64)
        tx, ty = i - int(i), j - int(j)
        return float((b[0, 0] * (1 - tx) + b[0, 1] * tx) * (1 - ty) + (b[1, 0] * (1 - tx) + b[1, 1] * tx) * ty)

    def test_laid_model_sized(self):
        self.assertTrue(self.row["laid"], self.row.get("why"))
        self.assertLess(max(self.row["half"]), 7.0, "the pad is the model and a margin, not the room's square")

    def test_flat_under_the_model(self):
        hx, hy = self.row["half"]
        for fx in (-1.0, -0.5, 0.0, 0.5, 1.0):
            for fy in (-1.0, 0.0, 1.0):
                x = 4.0 + fx * (hx - house_footprint.MARGIN - 0.5) / 16.0
                y = 4.0 + fy * (hy - house_footprint.MARGIN - 0.5) / 16.0
                self.assertAlmostEqual(self.at(x, y), 17.0, delta=0.05, msg="the land under the model is level at the floor")

    def test_rim_eases(self):
        hx, hy = self.row["half"]
        for k in range(16):
            a = 2.0 * math.pi * k / 16
            x, y = 4.0 + (hx + 0.25) * math.cos(a) / 16.0, 4.0 + (hy + 0.25) * math.sin(a) / 16.0
            self.assertLess(abs(self.at(x, y) - 17.0), WALK_STEP, "no step at the pad's rim (bearing %d)" % k)

    def test_hill_keeps_its_slope_past_the_pad(self):
        for dx, dy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            self.assertLess(self.at(4.0 + dx * 0.4, 4.0 + dy * 0.4), 17.0 - 0.3)

    def test_surface_is_the_lands(self):
        self.assertEqual(self.doc["plates"]["1"]["class"], "hills")


if __name__ == "__main__":
    unittest.main()
