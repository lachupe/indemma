import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if ROOT not in sys.path:
    sys.path.insert(0, ROOT)

from bake.planes import planes_join as pj
from bake.water import bank_backs
from bake.water import water_bake as wbk
from bake.water import water_verdict as V


def room(core, floor, land=True, storey=None):
    row = {"core": core, "floor": floor, "land": land}
    if storey is not None:
        row["storey"] = storey
    return row


SPACE = {"family": "patch", "display": "miniature", "footprint": [[0, 0, 0]], "rooms": ["1", "2"]}
ROOMS = {"1": room([20, 22, 20, 22], 32.0), "2": room([22, 24, 20, 22], 32.0)}


class PatchSpaces(unittest.TestCase):
    def test_selects_single_cell_level_land_patch(self):
        self.assertEqual([p[0] for p in pj.patch_spaces({"a": SPACE}, ROOMS)], ["a"])

    def test_skips_other_spaces_and_uneven_floors(self):
        others = {
            "b": dict(SPACE, family="ruin"),
            "c": dict(SPACE, display="portal"),
            "d": dict(SPACE, footprint=[[0, 0, 0], [1, 0, 0]]),
            "e": dict(SPACE, rooms=["1", "3"]),
            "f": dict(SPACE, rooms=["1", "4"]),
        }
        rooms = dict(
            ROOMS,
            **{"3": room([30, 32, 20, 22], 32.0, land=False), "4": room([24, 26, 20, 22], 32.0, storey=1)},
        )
        self.assertEqual(pj.patch_spaces(others, rooms), [])
        self.assertEqual(pj.patch_spaces({"a": SPACE}, dict(ROOMS, **{"2": room([22, 24, 20, 22], 34.0)})), [])


class EasePatchLand(unittest.TestCase):
    def test_eases_corner_mounds_and_preserves_rooms_and_wet(self):
        rooms = {"1": room([20, 22, 20, 22], 32.0), "9": room([8, 10, 20, 22], 36.0, land=False)}
        found = [("a", [[20, 22, 20, 22]], 32.0)]
        fine = np.full((48, 48), 30.0, np.float32)
        fine[20:22, 20:22] = 32.0
        fine[22:24, 22:24] = 38.0
        fine[18, 20] = 39.4
        fine[20, 9] = 36.0
        fine[20, 40] = 45.0
        blocked = np.zeros((48, 48), bool)
        blocked[18, 20] = True
        before = fine.copy()
        got, keep = pj.ease_patch_land(fine, rooms, found, blocked)
        self.assertEqual(got, {"a": 4})
        self.assertTrue((fine[22:24, 22:24] <= 33.01).all())
        self.assertTrue((fine <= before).all())
        self.assertEqual(float(fine[18, 20]), float(before[18, 20]))
        self.assertEqual(float(fine[20, 9]), float(before[20, 9]))
        self.assertEqual(float(fine[20, 40]), float(before[20, 40]))
        self.assertTrue(bool(keep[23, 23]))
        self.assertFalse(bool(keep[18, 20]))
        self.assertFalse(bool(keep[20, 20]))

    def test_does_not_leak_diagonally_across_blocked_corner(self):
        rooms = {"1": room([20, 22, 20, 22], 32.0)}
        found = [("a", [[20, 22, 20, 22]], 32.0)]
        fine = np.full((48, 48), 32.0, np.float32)
        fine[22:25, 22:25] = 38.0
        fine[20:22, 22:24] = 38.0
        blocked = np.zeros((48, 48), bool)
        blocked[22, 23] = True
        blocked[23, 22] = True
        blocked[24, 23] = True
        blocked[23, 24] = True
        got, keep = pj.ease_patch_land(fine, rooms, found, blocked)
        self.assertEqual(float(fine[23, 23]), 38.0)
        self.assertFalse(bool(keep[23, 23]))
        self.assertTrue((fine[20:22, 22:24] <= 33.01).all())
        self.assertIn("a", got)

    def test_sw_corner_eases_without_tunneling_behind_higher_room(self):
        rooms = {
            "17534": room([23, 25, 20, 23], 31.85),
            "17535": room([23, 25, 23, 25], 31.85),
            "17536": room([23, 25, 25, 28], 31.85),
            "17537": room([25, 28, 23, 25], 31.85),
            "17538": room([20, 23, 23, 25], 31.86),
            "757": room([14, 18, 23, 26], 36.33, land=False),
        }
        found = [("space:dense-forest", [rooms[r]["core"] for r in ("17534", "17535", "17536", "17537", "17538")], 31.86)]
        fine = np.full((48, 48), 32.0, np.float32)
        fine[23:26, 14:18] = 36.33
        fine[23:26, 13] = 37.5
        fine[26:28, 20:22] = 36.3
        fine[25:27, 27:29] = 38.0
        fine[18:20, 20:22] = 39.4
        before = fine.copy()
        got, keep = pj.ease_patch_land(fine, rooms, found)
        self.assertIn("space:dense-forest", got)
        np.testing.assert_array_equal(fine[23:26, 14:18], before[23:26, 14:18])
        np.testing.assert_array_equal(fine[24:26, 13], before[24:26, 13])
        self.assertGreater(float(fine[23, 13]), float(before[23, 13]) - 0.05)
        self.assertTrue((fine[26:28, 20:22] <= 31.86 + 4.0).all())
        self.assertTrue((fine[25:27, 27:29] <= 32.87).all())
        self.assertTrue((fine[18:20, 20:22] <= 32.87).all())
        self.assertFalse(bool(keep[24, 13]))
        self.assertTrue(bool(keep[19, 21]))

    def test_apron_holds_flat_land_without_mound_from_closed_banks(self):
        rooms = {"1": room([20, 22, 20, 22], 32.0)}
        found = [("a", [[20, 22, 20, 22]], 32.0)]
        fine = np.full((48, 48), 33.0, np.float32)
        before = fine.copy()
        got, keep = pj.ease_patch_land(fine, rooms, found)
        self.assertEqual(got, {})
        np.testing.assert_array_equal(fine, before)
        self.assertTrue(bool(keep[20, 23]))
        self.assertFalse(bool(keep[20, 20]))


class ClosedBanksKeep(unittest.TestCase):
    def _case(self):
        box = {"west": 0, "east": 3, "south": 0, "north": 3}
        final = np.zeros((32, 32), np.int32)
        final[8:16, 8:16] = 1
        fine = np.zeros((32, 32), np.float32)
        doc = {"rooms": {"1": 1}, "reaches": [{"id": 1, "level": 0.0, "rooms": ["1"]}], "checks": {}}
        inputs = {"map": {"1": {"name": "River", "terrain": "WATER", "exits": []}},
                  "specs": [{"id": "1", "rect": [0.5, 1.5, 1.0, 1.0], "f": 0.0}],
                  "info": {}, "deathtraps": [], "bridges": [], "open_sides": []}
        plates = {"1": {"c": [1.0, 2.0], "f": 0.0, "water": 0.0}}
        return box, final, fine, doc, inputs, plates

    def test_dry_keep_does_not_act_as_water_for_adjacent_bank(self):
        box, final, fine_keep, doc_keep, inputs, plates = self._case()
        patch_keep = np.zeros((32, 32), bool)
        patch_keep[16:19, 8:12] = True
        fine_held = fine_keep.copy()
        doc_held = {"rooms": {"1": 1}, "reaches": [{"id": 1, "level": 0.0, "rooms": ["1"]}], "checks": {}}
        fine_none = fine_keep.copy()
        doc_none = {"rooms": {"1": 1}, "reaches": [{"id": 1, "level": 0.0, "rooms": ["1"]}], "checks": {}}
        wbk.closed_side_banks(fine_none, final.copy(), doc_none, inputs, box, plates, [], say=lambda _: None)
        wbk.closed_side_banks(fine_held, final.copy(), doc_held, inputs, box, plates, [], say=lambda _: None, held=patch_keep)
        wbk.closed_side_banks(fine_keep, final.copy(), doc_keep, inputs, box, plates, [], say=lambda _: None, keep=patch_keep)
        self.assertEqual(float(fine_keep[16, 9]), 0.0)
        self.assertGreater(float(fine_keep[16, 12]), float(fine_held[16, 12]) + 0.5)
        self.assertAlmostEqual(float(fine_keep[16, 12]), float(fine_none[16, 12]), places=3)
        self.assertGreater(float(fine_keep[16, 13]), V.CLOSED_BANK - 0.5)

    def test_bank_backs_respects_keep_mask(self):
        box = {"west": 0, "east": 3, "south": 0, "north": 3}
        land = np.zeros((32, 32), np.float32)
        land[16, 10:14] = V.CLOSED_BANK
        plates = {"1": {"c": [1.0, 2.0], "f": 0.0, "water": 0.0, "part": [16, 16]}}
        doc = {"rooms": {"1": 1}, "reaches": [{"id": 1, "level": 0.0, "rooms": ["1"]}],
               "closed_sides": [["1", "south"]], "open_corners": [], "open_ways": []}
        keep = np.zeros((32, 32), bool)
        keep[17:20, 10:14] = True
        cores = [[8, 16, 16, 24]]
        bank_backs.raise_backs(land, box, plates, doc, np.array([np.nan, 0.0], np.float32), cores, keep=keep)
        self.assertTrue((land[17:20, 10:14] == 0.0).all())


if __name__ == "__main__":
    unittest.main()
