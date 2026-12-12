import math
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import plate_rim  # noqa: E402
from bake.shared import way_shape as ws  # noqa: E402
from bake.ways import plate_fit  # noqa: E402


class Plates:
    def __init__(self, radius, centre=(0.0, 0.0)):
        self.entry = {"rim": [radius] * plate_rim.BEARINGS, "c": [centre[0], centre[1]], "middle": [0.0, 0.0]}

    def plate(self, rid):
        return self.entry

    def centre_of(self, rid):
        return (0.0, 0.0)


def way(kind, at, facing=180.0):
    return {"at": list(at), "facing": facing, "way": kind, "size": list(ws.size(kind)), "placed_by": "default"}


def opening_fits(layout, placed):
    plate = plate_rim.plate_from(layout.plate("1"), layout.centre_of("1"))
    return plate_rim.opening_on(plate, plate_fit.opening_outline(placed, (ws.F(placed["at"][0]), ws.F(placed["at"][1]))))


class PlateFit(unittest.TestCase):
    def test_a_way_on_its_plate_stays(self):
        fitted = plate_fit.fit_on_plate(Plates(7.0), "1", way("ladder", (0.5, 0.5)), ws.FINISHED)
        self.assertEqual(fitted["plate_fit"], "kept")
        self.assertEqual(fitted["at"], [0.5, 0.5])

    def test_a_way_off_its_plate_moves_onto_it(self):
        start = way("ladder", (5.5, 5.5))
        fitted = plate_fit.fit_on_plate(Plates(5.0), "1", start, ws.FINISHED)
        self.assertEqual(fitted["plate_fit"], "moved")
        self.assertTrue(opening_fits(Plates(5.0), fitted))
        self.assertLess(math.hypot(*fitted["at"]), math.hypot(*start["at"]))

    def test_a_plate_off_the_room_middle_draws_the_way_toward_it(self):
        fitted = plate_fit.fit_on_plate(Plates(3.0, (0.3, 0.0)), "1", way("ladder", (0.0, 0.0)), ws.FINISHED)
        self.assertEqual(fitted["plate_fit"], "moved")
        self.assertGreater(fitted["at"][0], 1.0)

    def test_a_small_plate_takes_the_small_kind_by_the_finish(self):
        for finish, door, small in ((ws.FINISHED, False, "trapdoor"), (ws.FINISH_NATURAL, False, "hole"), (ws.FINISH_NATURAL, True, "trapdoor")):
            start = way("stairs", (0.0, 0.0))
            start["way_door"] = door
            fitted = plate_fit.fit_on_plate(Plates(2.6), "1", start, finish)
            self.assertEqual(fitted.get("small_kind"), "stairs", finish)
            self.assertEqual(fitted["way"], small, (finish, door))
            self.assertTrue(opening_fits(Plates(2.6), fitted))

    def test_no_plate_holds_it_says_nowhere(self):
        fitted = plate_fit.fit_on_plate(Plates(0.8), "1", way("stairs", (0.0, 0.0)), ws.FINISHED)
        self.assertEqual(fitted["plate_fit"], plate_fit.NOWHERE)
        self.assertNotIn("small_kind", fitted)

    def test_a_room_without_a_rim_is_left_alone(self):
        class Bare(Plates):
            def plate(self, rid):
                return None
        start = way("ladder", (5.5, 5.5))
        self.assertIs(plate_fit.fit_on_plate(Bare(5.0), "1", start, ws.FINISHED), start)

    def test_a_way_within_the_margin_of_the_rim_moves_in(self):
        start = way("ladder", (0.0, 0.0))
        outline = plate_fit.opening_outline(start, (ws.F(0.0), ws.F(0.0)))
        reach = max(math.hypot(float(x), float(y)) for x in (outline[0], outline[0] + outline[2]) for y in (outline[1], outline[1] + outline[3]))
        fitted = plate_fit.fit_on_plate(Plates(reach + plate_rim.HOLE_MARGIN / 2.0), "1", start, ws.FINISHED)
        self.assertNotEqual(fitted["plate_fit"], "kept")

    def test_a_moved_way_keeps_off_the_people_when_it_can(self):
        fitted = plate_fit.fit_on_plate(Plates(4.0), "1", way("ladder", (-6.0, -3.0)), ws.FINISHED)
        self.assertEqual(fitted["plate_fit"], "moved")
        self.assertTrue(plate_fit.clear_at(fitted, fitted["at"]))


if __name__ == "__main__":
    unittest.main()
