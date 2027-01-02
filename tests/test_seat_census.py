"""bake/tools/seat_census.py on small synthetic land: the measures of one way-in model (sill, size, footing, door, reuse)."""
import unittest

import numpy as np

from bake.tools import seat_census as sc


def grid(fn, n=24):
    """out, along (units, two to a point, as the fine grid) and the land over the floor fn(out, along)."""
    out, along = np.meshgrid(np.arange(-6.0, 30.0, 2.0), np.arange(-n, n, 2.0))
    return fn(out, along), out, along


class Mouth(unittest.TestCase):
    dims = (2.5, 2.4, 0.0, 1.0)

    def test_level_pocket_in_a_tall_face_is_clean(self):
        over, out, along = grid(lambda o, a: np.where(o > 3.0, 8.0, 0.0))
        m = sc.measure_mouth(over, out, along, [2.6, 0.0], self.dims, None, 8.0)
        rows = {r["class"]: r for r in sc.mouth_rows("1:east", "arch", m)}
        self.assertFalse(any(r["flag"] for r in rows.values()))

    def test_the_front_is_read_before_the_face_never_behind_it(self):
        # the face's rock (8 over the floor) begins just behind the seat, which falls between two rows of points (110394 E, s1130):
        # the threshold before it is the floor, so the sill is clean; a row behind the seat is never read as its front
        over, out, along = grid(lambda o, a: np.where(o > 5.2, 8.0, 0.0))
        m = sc.measure_mouth(over, out, along, [5.2, 0.0], self.dims, None, 8.0)
        self.assertFalse({r["class"]: r for r in sc.mouth_rows("1:east", "bare", m)}["sill"]["flag"])

    def test_a_sunk_border_is_a_sill_fault(self):
        over, out, along = grid(lambda o, a: np.where(o > 3.0, 8.0, 0.0))
        m = sc.measure_mouth(over, out, along, [2.6, 0.0], (2.5, 2.4, 1.2, 1.0), None, 8.0)
        self.assertTrue({r["class"]: r for r in sc.mouth_rows("1:east", "bare", m)}["sill"]["flag"])

    def test_land_off_the_border_at_the_front_is_a_sill_fault(self):
        over, out, along = grid(lambda o, a: np.where(o > 3.0, 8.0, 1.0))
        m = sc.measure_mouth(over, out, along, [2.6, 0.0], self.dims, None, 8.0)
        self.assertTrue({r["class"]: r for r in sc.mouth_rows("1:east", "arch", m)}["sill"]["flag"])

    def test_an_opening_over_a_low_face_or_wider_than_its_side_is_a_size_fault(self):
        over, out, along = grid(lambda o, a: np.where(o > 3.0, 0.8, 0.0))
        m = sc.measure_mouth(over, out, along, [2.6, 0.0], self.dims, None, 8.0)
        self.assertTrue({r["class"]: r for r in sc.mouth_rows("1:east", "arch", m)}["size"]["flag"])
        over, out, along = grid(lambda o, a: np.where(o > 3.0, 8.0, 0.0))
        m = sc.measure_mouth(over, out, along, [2.6, 0.0], (6.0, 2.4, 0.0, 1.0), None, 4.0)
        self.assertTrue({r["class"]: r for r in sc.mouth_rows("1:east", "arch", m)}["size"]["flag"])

    def test_water_at_the_front_is_an_under_fault(self):
        over, out, along = grid(lambda o, a: np.where(o > 3.0, 8.0, 0.0))
        wet = np.abs(out - 2.5) < 1.0
        m = sc.measure_mouth(over, out, along, [2.6, 0.0], self.dims, wet, 8.0)
        self.assertTrue({r["class"]: r for r in sc.mouth_rows("1:east", "arch", m)}["under"]["flag"])

    def test_a_mouth_entered_from_water_has_its_room_at_the_front_but_a_drop_is_still_a_fault(self):
        over, out, along = grid(lambda o, a: np.where(o > 3.0, 8.0, 0.0))
        wet = np.abs(out - 2.5) < 1.0
        m = sc.measure_mouth(over, out, along, [2.6, 0.0], self.dims, wet, 8.0)
        self.assertFalse({r["class"]: r for r in sc.mouth_rows("1:east", "arch", m, water_room=True)}["under"]["flag"])
        dropped = dict(m, drop=-(sc.DROP + 0.5))      # the land falls away under the front strip: a fault whatever the room
        self.assertTrue({r["class"]: r for r in sc.mouth_rows("1:east", "arch", dropped, water_room=True)}["under"]["flag"])


class Building(unittest.TestCase):
    def rows(self, fn, row, wet=None):
        over, out, along = grid(fn)
        b = sc.measure_building(over, out, along, row, wet)
        return {r["class"]: r for r in sc.building_rows("1:north", row["piece"], b, row)}

    def test_the_note_says_the_air_and_the_water_the_game_reads(self):
        # FIX.708: the numbers rules_build_smoke holds a front to, in the note: the air under the box and classes.bin's water points
        over, out, along = grid(lambda o, a: np.zeros_like(o))
        row = {"piece": "house", "width": 8.0, "depth": 6.0, "back": 0.25, "inside": True}
        b = sc.measure_building(over, out, along, row, None, 0.6, np.abs(out + 2.0) < 1.0)
        self.assertEqual(b["air"], 0.6)
        self.assertGreater(b["class_wet"], 0)
        note = sc.building_rows("1:north", "house", b, row)[1]["note"]
        self.assertIn("air 0.60", note)
        self.assertIn("classes", note)

    def test_a_flat_front_on_the_line_is_clean(self):
        got = self.rows(lambda o, a: np.zeros_like(o), {"piece": "house", "width": 8.0, "depth": 6.0, "back": 0.25, "inside": True})
        self.assertFalse(any(r["flag"] for r in got.values()))

    def test_a_door_set_off_the_side_is_a_door_fault(self):
        got = self.rows(lambda o, a: np.zeros_like(o), {"piece": "hut", "width": 6.0, "depth": 6.0, "back": 2.0, "inside": True})
        self.assertTrue(got["door"]["flag"])

    def test_a_door_where_the_seat_rule_puts_it_is_no_fault(self):
        # FIX.785: one rule for the seat and the census (seat_rule_door()): an inside front a fine point short of the line (BACKS, 110813 S at
        # 2.25), a door off a bridge (GAPS) or a course gate's hut behind its gate (COURSE_GAP) stands where the seat rule puts it
        from bake.planes import building_fronts as bf
        flat = lambda o, a: np.zeros_like(o)
        self.assertFalse(self.rows(flat, {"piece": "hut", "width": 6.0, "depth": 6.0, "back": bf.BACKS[-1], "inside": True})["door"]["flag"])
        self.assertFalse(self.rows(flat, {"piece": "house", "width": 6.0, "depth": 3.5, "gap": bf.GAPS[1]})["door"]["flag"])
        self.assertFalse(self.rows(flat, {"piece": "hut", "width": 7.0, "depth": 6.0, "gap": bf.COURSE_GAP})["door"]["flag"])

    def test_a_house_on_a_surveyed_plot_has_its_door_where_the_plot_puts_it_and_nowhere_else(self):
        from bake.planes import mouth_land as ml
        from bake.shared import outer_crowns
        over, out, along = grid(lambda o, a: np.zeros_like(o))

        def flagged(key, **change):
            row = {"piece": "hut", "width": 6.0, "depth": 5.0, "along": 0.0, "back": 2.0, "inside": True, **change}
            return sc.building_rows(key, "hut", sc.measure_building(over, out, along, row), row)[0]["flag"]

        sites = outer_crowns.land_plots().values()
        self.assertTrue(sites)
        for site in sites:
            key, deep = "%s:%s" % (site["front"], site["way"]), outer_crowns.plot_deep(site) * ml.CELL
            with self.subTest(key=key):
                self.assertFalse(flagged(key, back=deep - 5.0))
                self.assertTrue(flagged(key, back=deep - 5.0 + 0.1), "a step further in")
                self.assertTrue(flagged(key, back=deep - 5.0 - 0.1), "a step further out")
                self.assertTrue(flagged(key, back=deep - 5.0, along=0.5), "off the middle of its side")
                self.assertTrue(flagged(site["front"] + ":up", back=deep - 5.0), "another way of the same room")
        self.assertTrue(flagged("1:north"), "a house with no plot of its own")

    def test_land_over_the_door_buries_it(self):
        got = self.rows(lambda o, a: np.full_like(o, 1.7), {"piece": "hut", "width": 6.0, "depth": 6.0, "back": 0.25, "inside": True})
        self.assertTrue(got["under"]["flag"])

    def test_water_or_no_ground_under_the_footprint_is_flagged(self):
        row = {"piece": "house", "width": 8.0, "depth": 6.0, "back": 0.25, "inside": True}
        over, out, along = grid(lambda o, a: np.zeros_like(o))
        wet = np.ones(over.shape, bool)
        self.assertTrue(self.rows(lambda o, a: np.zeros_like(o), row, wet)["under"]["flag"])
        self.assertTrue(self.rows(lambda o, a: np.zeros_like(o), dict(row, no_ground="water under the model"))["under"]["flag"])


class Reuse(unittest.TestCase):
    def test_one_id_on_many_unrelated_ways_is_flagged_but_one_space_is_not(self):
        keys = ["%d:east" % n for n in range(8)]
        rows = sc.reuse_rows({"stone": keys, "arch": keys}, dict({k: "space:%d" % i for i, k in enumerate(keys)}))
        self.assertTrue(rows[0]["flag"] and rows[1]["flag"])
        rows = sc.reuse_rows({"stone": keys}, {k: "space:one" for k in keys})
        self.assertFalse(rows[0]["flag"])


if __name__ == "__main__":
    unittest.main()
