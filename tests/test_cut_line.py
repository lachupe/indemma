"""bake/surface_cuts.side_line(): a cliff cut between two rooms never stands straight on their cell line, however narrow the gap the plates
leave (the user's rule: nothing natural on a cell line; 119072/119109 on the combined trial of 2026-10-25, where a 12-unit step between
two stand areas left no room and the cut ran the whole side on the line, bake/straight_faces.py).

    python3 -m unittest tests.test_cut_line
"""
import math
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from bake.surface import surface_cuts  # noqa: E402

FINE_STEP = 2.0          # units between two fine points (bake.shared.grid.FINE 8 a cell of 16)
RUN_FAIL = 8             # fine points: a cell's whole side on its line fails (bake/straight_faces.py)


def plate(ci, cj, half):
    """A stand area `half` units round the room's middle each way, a square: no clear gap to its neighbour where half is 8."""
    return {"kind": "floor", "ci": ci, "cj": cj, "w": half * 2.0, "h": half * 2.0, "radii": [half * math.sqrt(2.0)] * 8,
            "phase": (0.0, 0.0), "least": half, "cap": half * math.sqrt(2.0), "rects": [], "clip": (99.0, 99.0, 99.0, 99.0)}


class CutOffTheLine(unittest.TestCase):
    def longest_on_line(self, off, samples):
        """The longest run, in fine points along the side, of the line within one fine step of the cell line (the same two points)."""
        along = np.arange(samples.min(), samples.max(), FINE_STEP)
        on = np.abs(np.interp(along, samples, off)) < FINE_STEP * 0.75     # its step falls between the line's two points
        best = run = 0
        for v in on:
            run = run + 1 if v else 0
            best = max(best, run)
        return best

    def test_no_room_still_wanders(self):
        # two rooms side by side (east-west), their plates meeting at the cell line: the clear gap is nothing
        for rid in (119072, 7, 123, 4567, 88001):
            r = {"id": str(rid), "w": 16.0, "h": 16.0}
            plates = {str(rid): plate(0.0, 0.0, 8.0), "o": plate(8.0, 0.0, 8.0)}
            poly, _ = surface_cuts.side_line(r, plates, "e", 1, False, plates["o"])
            off = (poly[:, 0] - 0.0) * surface_cuts.UNIT - 8.0          # units east of the cell line (the line x = 8 units)
            samples = np.linspace(-8.0 + 3.0, 8.0 - 3.0, len(off))
            self.assertLess(self.longest_on_line(np.abs(off), samples), RUN_FAIL - 2, "room %d: the cut keeps to its cell line" % rid)
            # and it leaves the line's two points for most of its length (a cut is drawn over its middle; its ends taper)
            self.assertLess(float(np.mean(np.abs(off) < FINE_STEP * 0.75)), 0.5, "room %d: the cut mostly on its cell line" % rid)
            # a meander about the line's own offset, CUT_NARROW_WANDER either way, no further
            self.assertLessEqual(float(off.max() - off.min()), 2.0 * surface_cuts.CUT_NARROW_WANDER + 0.01)
            self.assertGreater(float(off.max() - off.min()), surface_cuts.CUT_NARROW_WANDER)


class FacesOffTheLine(unittest.TestCase):
    """bake/straight_faces.py wander_off(): whatever stage laid it, a natural face straight on a cell line between two rooms (a 12-unit
    step along a whole side: the combined trial's four faces of 2026-10-25) leaves the line; the rooms' middles keep their floors."""

    def grid(self):
        fine = np.zeros((8, 16), np.float32)
        fine[:, 8:] = 12.0                                   # the east cell 12 over the west one, the step on the line between them
        fine += np.linspace(0.0, 0.3, 16)[None, :]           # a little slope, as land has
        return fine

    def test_a_held_platform_only_wanders_outward(self):
        from bake import straight_faces as sf
        box = {"west": 0, "east": 1, "south": 0, "north": 0}
        fine = self.grid()
        before = fine.copy()
        plates = {"1": {"c": [0, 0], "kind": "blob"}, "2": {"c": [1, 0], "kind": "blob"}}
        owned = np.ones((1, 2), bool)
        hold = np.zeros(fine.shape, bool)
        hold[:, 8:] = True                                   # the high cell is a platform: none of its points may be written
        self.assertEqual(sf.wander_off(fine, box, plates, owned, hold=hold)["runs"], 1)
        self.assertTrue((fine[hold] == before[hold]).all())
        self.assertEqual(sf.summary(sf.faces(fine, box, plates, owned))["failing"], [])

    def test_two_held_rims_on_the_line_wander_and_are_held_there(self):
        from bake import straight_faces as sf
        from bake.planes import abrupt_face as af
        box = {"west": 0, "east": 1, "south": 0, "north": 0}
        plates = {"1": {"c": [0, 0], "kind": "blob"}, "2": {"c": [1, 0], "kind": "blob"}}
        owned = np.ones((1, 2), bool)
        fine = self.grid()
        parts = np.full(fine.shape, af.LIP, np.int8)
        parts[:, 9:] = af.BED
        faces = af.Guard(fine.shape, np.arange(fine.size), fine.ravel(), parts.ravel())
        bed = fine[:, 9:].copy()
        self.assertEqual(sf.wander_held(fine, box, plates, owned, faces)["runs"], 1)
        self.assertEqual(faces.hold(fine, "later"), 0, "the guard keeps the face where it now stands")
        self.assertEqual(sf.summary(sf.faces(fine, box, plates, owned))["failing"], [])
        self.assertTrue(np.array_equal(fine[:, 9:], bed), "a held bed is never written")

    def test_the_held_faces_wander_asks_for_a_needle_only_against_the_joined_neighbours(self):
        from bake import straight_faces as sf
        from bake.planes import abrupt_face as af
        from bake.shared.land_codecs import CUT_EAST
        box = {"west": 0, "east": 1, "south": 0, "north": 0}
        plates = {"1": {"c": [0, 0], "kind": "blob"}, "2": {"c": [1, 0], "kind": "blob"}}
        owned = np.ones((1, 2), bool)
        fine = self.grid()
        fine[2, 8] = 30.0
        parts = np.full(fine.shape, af.LIP, np.int8)
        parts[:, 9:] = af.BED
        faces = af.Guard(fine.shape, np.arange(fine.size), fine.ravel(), parts.ravel())
        cuts = np.zeros(fine.shape, np.uint8)
        cuts[:, 7] = CUT_EAST
        self.assertEqual(sf.wander_held(fine, box, plates, owned, faces, cuts=cuts)["runs"], 1)
        self.assertLess(float(fine[2, 7]), 14.0, "the point over the cut is no neighbour: its height is not copied unsettled")
        self.assertEqual(faces.hold(fine, "later"), 0)

    def test_step_on_the_line_wanders_off(self):
        from bake import straight_faces as sf
        box = {"west": 0, "east": 1, "south": 0, "north": 0}
        fine = self.grid()
        plates = {"1": {"c": [0, 0], "kind": "blob"}, "2": {"c": [1, 0], "kind": "blob"}}
        owned = np.ones((1, 2), bool)
        self.assertEqual(len(sf.summary(sf.faces(fine, box, plates, owned))["failing"]), 1)
        middles = (fine[3:5, 3:5].copy(), fine[3:5, 11:13].copy())
        self.assertEqual(sf.wander_off(fine, box, plates, owned)["runs"], 1)
        self.assertEqual(sf.summary(sf.faces(fine, box, plates, owned))["failing"], [])
        self.assertTrue(np.array_equal(fine[3:5, 3:5], middles[0]) and np.array_equal(fine[3:5, 11:13], middles[1]))

    def test_a_canyons_face_its_words_state_passes(self):
        # the check's "unless the words say so" (2550 By a Small Stream's ravine lip, the map of 2026-11-25): a face on the line between
        # rooms passes only where one room is a canyon's (its lip held as laid) and a room states a wall or a drop on that side
        from bake import straight_faces as sf
        box = {"west": 0, "east": 1, "south": 0, "north": 0}
        plates = {"1": {"c": [0, 0], "kind": "blob"}, "2": {"c": [1, 0], "kind": "blob"}}
        owned = np.ones((1, 2), bool)
        up_east = [{"room": "1", "side": "e", "way": "up"}]
        for facts, canyon, fails in ((up_east, ["1"], 0), ([], ["1"], 1), (up_east, [], 1),
                                     ([{"room": "1", "side": "n", "way": "up"}], ["1"], 1), ([{"room": "2", "side": "w", "way": "down"}], ["2"], 0)):
            found = sf.said(sf.faces(self.grid(), box, plates, owned), plates, facts, canyon)
            self.assertEqual(len(sf.summary(found)["failing"]), fails, (facts, canyon))

    def test_built_left_alone(self):
        from bake import straight_faces as sf
        box = {"west": 0, "east": 1, "south": 0, "north": 0}
        plates = {"1": {"c": [0, 0], "kind": "built"}, "2": {"c": [1, 0], "kind": "blob"}}
        self.assertEqual(sf.wander_off(self.grid(), box, plates, np.ones((1, 2), bool))["runs"], 0)


if __name__ == "__main__":
    unittest.main()
