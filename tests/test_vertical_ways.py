"""A plated room's way down: the bake decides where its opening stands and sizes the plate to hold it (bake/vertical_ways.py, block B10 step a,
FIX.606), on made-up rooms and plates: rules of the placement, the growth and the record, not the map's numbers.

    PYTHONHASHSEED=0 python3 -m pytest tests/test_vertical_ways.py
"""
import json
import math
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
os.environ.setdefault("PYTHONHASHSEED", "0")
from bake import vertical_ways as V  # noqa: E402


def plate(radius, centre=(0.0, 0.0)):
    return {"r": [radius] * V.BEARINGS, "c": centre}


def stacked_table():
    """Room 1 over room 2, one cell, a ladder between them."""
    row = [-0.5, -0.5, 1.0, 1.0]
    return ({"world": {"1": row + [1, 8.0], "2": row + [0, 0.0]}, "frames": {},
             "edges": [{"passage": "vertical", "a": "1", "b": "2", "dir_a": "down", "dir_b": "up", "way_kind": "ladder"}]},
            {"1": {"name": "A Field", "x": 0, "y": 0, "z": 1}, "2": {"name": "A Cave", "x": 0, "y": 0, "z": 0}})


class OpeningOnPlate(unittest.TestCase):
    def test_opening_needs_reach_and_margin(self):
        self.assertTrue(V.opening_on(plate(V.OPENING_R + 0.05), (0.0, 0.0)))
        self.assertFalse(V.opening_on(plate(V.OPENING_R - 0.05), (0.0, 0.0)))

    def test_fit_keeps_moves_or_gives_up_at_the_middle(self):
        self.assertEqual(V.fit_on_plate(plate(6.0), (0.5, 0.5))[1], "kept")
        spot, how = V.fit_on_plate(plate(5.5), (3.5, 1.0))
        self.assertEqual(how, "moved")
        self.assertTrue(V.opening_on(plate(5.5), spot))
        self.assertEqual(V.fit_on_plate(plate(2.0), (1.0, 1.0)), ((0.0, 0.0), "nowhere"))

    def test_fit_stays_in_the_rules_half_of_the_room(self):
        spot, how = V.fit_on_plate(plate(7.0, (0.0, -1.0)), (-3.0, 3.0))
        self.assertGreaterEqual(spot[1], 0.0)

    def test_record_is_east_north_and_the_disc_radius(self):
        self.assertEqual(V.record((1.234, -2.0)), [1.23, -2.0, V.OPENING_R])


class Rules(unittest.TestCase):
    def test_a_way_down_with_no_side_stands_in_the_north_west_near_the_middle(self):
        table, names = stacked_table()
        spots = V.down_spots(V.Table(table, names), {"1": "field"})
        self.assertEqual(list(spots), ["1"])
        east, north = spots["1"]
        self.assertLess(east, 0.0)
        self.assertGreater(north, 0.0)
        self.assertLessEqual(math.hypot(east, north), V.STAND_NEAR + 0.02)

    def test_only_plated_rooms_with_a_way_down_have_a_spot(self):
        table, names = stacked_table()
        self.assertEqual(V.down_spots(V.Table(table, names), {"2": "field"}), {})

    def test_a_well_stands_at_the_middle(self):
        table, names = stacked_table()
        names["1"]["name"] = "Beside the Old Well"
        self.assertEqual(V.down_spots(V.Table(table, names), {"1": "field"})["1"], (0.0, 0.0))


class Records(unittest.TestCase):
    def test_record_is_the_rules_spot_where_the_plate_holds_it_else_the_fit(self):
        table, names = stacked_table()
        tab = V.Table(table, names)
        rules = V.down_spots(tab, {"1": "field"})["1"]
        big = {"1": {"class": "field", "rim": [6.0] * V.BEARINGS, "c": [0.0, 0.0], "middle": [0.0, 0.0]}}
        made, how = V.records(tab, big)
        self.assertEqual(how["1"], "kept")
        self.assertEqual(made["1"]["down"][:2], [round(rules[0], 2), round(rules[1], 2)])
        small = {"1": {"class": "field", "rim": [2.0] * V.BEARINGS, "c": [0.0, 0.0], "middle": [0.0, 0.0]}}
        made, how = V.records(tab, small)
        self.assertEqual((how["1"], made["1"]["down"][:2]), ("nowhere", [0.0, 0.0]))

    def test_write_puts_the_record_beside_the_plate_and_drops_an_old_one(self):
        import gzip
        table, names = stacked_table()
        with tempfile.TemporaryDirectory() as folder:
            with gzip.open(os.path.join(folder, "edges.json.gz"), "wt") as handle:
                json.dump(table, handle)
            plates = {"1": {"class": "field", "rim": [6.0] * V.BEARINGS, "c": [0.0, 0.0]},
                      "9": {"class": "field", "rim": [6.0] * V.BEARINGS, "c": [3.0, 3.0], "openings": {"down": [1, 1, 2.65]}}}
            with open(os.path.join(folder, "surface.json"), "w") as handle:
                json.dump({"plates": plates}, handle)
            counts = V.write(folder, names, say=lambda *_: None)
            doc = json.load(open(os.path.join(folder, "surface.json")))
        self.assertEqual(counts["kept"], 1)
        self.assertIn("down", doc["plates"]["1"]["openings"])
        self.assertNotIn("openings", doc["plates"]["9"])
        self.assertEqual(doc["openings"]["rooms"], 1)


if __name__ == "__main__":
    unittest.main()
