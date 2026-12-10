"""FIX.330: a miniature is one terrace. The client stands a miniature at one level (LayoutLand.settle_on_land()); the bake
made one terrace per group of touching rooms, so the ruins of Fornost fell into two terraces (12.36 and 14.20) under the
client's one level 12.95, and the catacomb in 3965 stood over its ground.

- bake/surface_plates.miniature_terraces(): the realised rooms of one miniature are one terrace, touching or not; rooms
  of two miniatures that do not touch stay two; a room with no miniature named keeps the touching rule.
- ADR 0180 (a miniature on a slope steps): with the land's rooms round it spread over SLOPE_LEAST, each room stands at the land's
  height under it, within the spread, two touching rooms at most STEP_MOST apart, a stated (held) room at its own floor; on level land
  one level as before.

    python3 -m unittest tests.test_miniature_terraces
"""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from bake.shared.grid import FINE, UNIT  # noqa: E402
from bake.surface.surface_plates import STEP_MOST, centre_held, miniature_terraces, refloor_unheld_steps  # noqa: E402


def room(i, west, south, floor, miniature=None):
    return {"id": i, "rect": (west, south, 0.4, 0.4), "f": floor, "cx": west + 0.2, "cy": south + 0.2, "miniature": miniature}


def terraces(*made):
    rooms = {r["id"]: r for r in made}
    plates = {r["id"]: {"kind": "built", "f": r["f"], "tilt": (0.0, 0.0)} for r in made}
    return {tuple(t["rooms"]): t["level"] for t in miniature_terraces(rooms, plates)}, plates


def land(i, west, south, floor):
    return {"id": i, "rect": (west, south, 1.0, 1.0), "f": floor, "cx": west + 0.5, "cy": south + 0.5}


def on_a_slope(held=(), houses=4, lifted=()):
    """A village of `houses` touching rooms in a row across one cell (0..1), the land west at 12 and east at 4: a slope down to the east."""
    made = [room(str(k + 1), 0.05 + 0.22 * k, 0.3, 8.0, "space:v") for k in range(houses)]
    rooms = {r["id"]: dict(r, rect=(r["rect"][0], r["rect"][1], 0.22, 0.4)) for r in made}
    rooms.update({"90": land("90", -1.0, 0.0, 12.0), "91": land("91", 1.0, 0.0, 4.0)})
    plates = {i: {"kind": "built", "f": r["f"], "tilt": (0.0, 0.0)} for i, r in rooms.items() if i not in ("90", "91")}
    plates.update({"90": {"kind": "blob", "cls": "field", "f": 12.0}, "91": {"kind": "blob", "cls": "field", "f": 4.0}})
    out = miniature_terraces(rooms, plates, held, lifted)
    return out, {i: plates[i]["f"] for i in plates if i not in ("90", "91")}


class MiniatureTerraces(unittest.TestCase):
    def test_one_miniature_apart_is_one_terrace(self):
        out, plates = terraces(room("1", 0.0, 0.0, 12.0, "space:a"), room("2", 0.0, 0.4, 12.0, "space:a"),
                               room("3", 2.0, 0.0, 14.0, "space:a"))
        self.assertEqual(list(out), [("1", "2", "3")])
        self.assertEqual({p["f"] for p in plates.values()}, {12.0})

    def test_two_miniatures_apart_stay_two(self):
        out, _ = terraces(room("1", 0.0, 0.0, 12.0, "space:a"), room("2", 2.0, 0.0, 14.0, "space:b"))
        self.assertEqual(out, {("1",): 12.0, ("2",): 14.0})

    def test_no_miniature_named_keeps_the_touching_rule(self):
        out, _ = terraces(room("1", 0.0, 0.0, 12.0), room("2", 0.0, 0.4, 13.0), room("3", 2.0, 0.0, 14.0))
        self.assertEqual(sorted(out), [("1", "2"), ("3",)])

    def test_a_village_on_a_slope_steps_down_with_the_land(self):
        out, floors = on_a_slope()
        levels = [floors[str(k + 1)] for k in range(4)]
        self.assertEqual(levels, sorted(levels, reverse=True), "each house lower toward the low side: %s" % levels)
        self.assertGreater(levels[0] - levels[-1], 1.5, "the village climbs: %s" % levels)
        self.assertTrue(all(4.0 <= v <= 12.0 for v in levels), "within the land's spread")
        self.assertTrue(all(abs(a - b) <= STEP_MOST + 1.0 / 64 for a, b in zip(levels, levels[1:])), "every step walkable: %s" % levels)
        self.assertIn("steps", out[0])
        self.assertAlmostEqual(sorted(levels)[1] + sorted(levels)[2], 16.0, delta=0.05, msg="the village stays at its own level: %s" % levels)

    def test_one_room_or_a_dug_room_does_not_step(self):
        _, floors = on_a_slope(houses=1)
        self.assertEqual(floors["1"], 8.0, "a single room is no village")
        made = [room(str(k + 1), 0.05 + 0.22 * k, 0.3, 8.0, "space:v") for k in range(3)]
        rooms = {r["id"]: dict(r, rect=(r["rect"][0], r["rect"][1], 0.22, 0.4), terrain="FIELD") for r in made}
        rooms["2"]["terrain"] = "CAVERN"
        rooms.update({"90": land("90", -1.0, 0.0, 12.0), "91": land("91", 1.0, 0.0, 4.0)})
        plates = {i: {"kind": "built", "f": 8.0, "tilt": (0.0, 0.0)} for i in ("1", "2", "3")}
        plates.update({"90": {"kind": "blob", "cls": "field", "f": 12.0}, "91": {"kind": "blob", "cls": "field", "f": 4.0}})
        miniature_terraces(rooms, plates)
        self.assertEqual({plates[i]["f"] for i in ("1", "2", "3")}, {8.0}, "a place with a dug room keeps one level")

    def test_a_stated_room_keeps_its_floor(self):
        out, floors = on_a_slope(held={"2"})
        self.assertEqual(floors["2"], 8.0)
        self.assertEqual(out[0]["held"], ["2"])

    def test_a_lifted_room_keeps_its_plane_and_has_no_step(self):
        out, floors = on_a_slope(lifted={"2"})
        self.assertEqual(floors["2"], 8.0)
        self.assertIn("steps", out[0])
        self.assertNotIn("2", out[0]["steps"])
        levels = [floors[str(k + 1)] for k in range(4)]
        self.assertTrue(all(abs(a - b) <= STEP_MOST + 1.0 / 64 for a, b in zip(levels, levels[1:])), "every step walkable: %s" % levels)
        self.assertEqual(refloor_unheld_steps({"2": {"kind": "built", "c": [0.0, 0.0], "rim": [0.1] * 32, "f": 8.0}}, out, {},
                                              lambda c: 3.0, {"west": 0, "north": 0}), [])

    def test_on_level_land_one_level(self):
        rooms = {r["id"]: r for r in (room("1", 0.0, 0.3, 8.0, "space:v"), room("2", 0.4, 0.3, 8.0, "space:v"))}
        rooms.update({"90": land("90", -1.0, 0.0, 8.5), "91": land("91", 1.0, 0.0, 7.5)})
        plates = {"1": {"kind": "built", "f": 8.0, "tilt": (0.0, 0.0)}, "2": {"kind": "built", "f": 8.0, "tilt": (0.0, 0.0)},
                  "90": {"kind": "blob", "cls": "field", "f": 8.5}, "91": {"kind": "blob", "cls": "field", "f": 7.5}}
        out = miniature_terraces(rooms, plates)
        self.assertEqual({plates["1"]["f"], plates["2"]["f"]}, {8.0})
        self.assertNotIn("steps", out[0])
        self.assertNotIn("step", plates["1"])


class CentreHeld(unittest.TestCase):
    """A stepped room's floor is what the land reads at its centre only where the four fine points read there lie inside its plate
    (centre_held()); the stage contract re-floors one that holds none (planes_faces_stage.contract(), FIX.968 old reds: Combe's rooms)."""

    BOX = {"west": 0, "north": 10}

    def plate(self, x, y, rim):
        return {"c": [x, y], "rim": [rim] * 32}

    def test_a_plate_narrower_than_the_grid_holds_no_centre(self):
        self.assertFalse(centre_held(self.plate(5.0625, 5.0625, 0.98), self.BOX))

    def test_a_plate_wider_than_a_grid_square_holds_its_centre(self):
        self.assertTrue(centre_held(self.plate(5.0625, 5.0625, UNIT * 1.5), self.BOX))

    def test_on_a_point_the_four_read_are_that_point_and_its_neighbours(self):
        on_point = 0.5 / FINE
        self.assertFalse(centre_held(self.plate(on_point, 10.0 - on_point, UNIT * 0.9), self.BOX))
        self.assertTrue(centre_held(self.plate(on_point, 10.0 - on_point, UNIT * 1.5), self.BOX))



class Refloor(unittest.TestCase):
    """refloor_unheld_steps(): once the land is final, a stepped room whose centre the land cannot hold takes the floor the land reads
    there, plate, step and room's floor alike; a held centre, a level built room, a bridge and a room the hand states are untouched."""

    BOX = {"west": 0, "north": 10}

    def land(self):
        import numpy as np
        rows = cols = 10 * FINE
        east = np.arange(cols, dtype=float)[None, :] / FINE
        return np.repeat(5.0 + 0.25 * east, rows, axis=0)

    def read(self, fine):
        import math

        def at(c):
            x = (c[0] - self.BOX["west"] + 0.5) * FINE - 0.5
            y = (self.BOX["north"] + 0.5 - c[1]) * FINE - 0.5
            i, j = math.floor(x), math.floor(y)
            tx, ty = x - i, y - j
            return float((fine[j, i] * (1 - tx) + fine[j, i + 1] * tx) * (1 - ty) + (fine[j + 1, i] * (1 - tx) + fine[j + 1, i + 1] * tx) * ty)
        return at

    def world(self):
        plates = {"1": {"kind": "built", "c": [3.0625, 5.0625], "rim": [0.98] * 32, "f": 6.5},
                  "2": {"kind": "built", "c": [3.3125, 5.0625], "rim": [0.98] * 32, "f": 5.7},
                  "3": {"kind": "built", "c": [3.0625, 5.0625], "rim": [UNIT * 1.5] * 32, "f": 6.5},
                  "4": {"kind": "built", "c": [3.0625, 5.0625], "rim": [0.98] * 32, "f": 6.5},
                  "5": {"kind": "bridge", "c": [3.0625, 5.0625], "f": 6.5},
                  "6": {"kind": "built", "c": [3.0625, 5.0625], "rim": [0.98] * 32, "f": 6.5}}
        terraces = [{"rooms": ["1", "2", "3", "6"], "level": 6.0, "steps": {"1": 0.5, "2": -0.3, "3": 0.5, "6": 0.5}, "held": ["6"]},
                    {"rooms": ["4"], "level": 6.5}]
        floors = {k: {"floor": p["f"]} for k, p in plates.items()}
        floors["2"]["stand"] = floors["2"]["floor"] + 1.5
        return plates, terraces, floors

    def test_an_unheld_stepped_room_takes_the_lands_floor_in_all_three_records(self):
        fine = self.land()
        plates, terraces, floors = self.world()
        moved = refloor_unheld_steps(plates, terraces, floors, self.read(fine), self.BOX)
        self.assertEqual(moved, ["1", "2"])
        for rid in moved:
            land = self.read(fine)(plates[rid]["c"])
            self.assertAlmostEqual(plates[rid]["f"], land, places=3)
            self.assertAlmostEqual(floors[rid]["floor"], plates[rid]["f"], places=6)
            self.assertAlmostEqual(terraces[0]["level"] + terraces[0]["steps"][rid], plates[rid]["f"], places=3)
        self.assertAlmostEqual(floors["2"]["stand"] - floors["2"]["floor"], 1.5, places=3)

    def test_a_held_centre_a_level_room_a_bridge_and_a_stated_room_are_untouched(self):
        fine = self.land()
        plates, terraces, floors = self.world()
        before = {k: dict(p) for k, p in plates.items()}
        refloor_unheld_steps(plates, terraces, floors, self.read(fine), self.BOX)
        for rid in ("3", "4", "5", "6"):
            self.assertEqual(plates[rid], before[rid])
            self.assertEqual(floors[rid]["floor"], before[rid]["f"])
        self.assertEqual(terraces[0]["steps"]["6"], 0.5)

    def test_after_the_refloor_the_steps_keep_their_bounds(self):
        fine = self.land()
        plates, terraces, floors = self.world()
        refloor_unheld_steps(plates, terraces, floors, self.read(fine), self.BOX)
        self.assertLessEqual(abs(plates["1"]["f"] - plates["2"]["f"]), STEP_MOST)
        low, high = float(fine.min()), float(fine.max())
        for rid in ("1", "2"):
            self.assertTrue(low <= plates[rid]["f"] <= high)


if __name__ == "__main__":
    unittest.main()
