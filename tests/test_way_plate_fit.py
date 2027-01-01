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

    def dims_of(self, rid):
        return (1.0, 1.0)

    def scale_of(self, rid):
        return 1.0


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

    def test_a_slope_said_by_the_words_stays_a_slope_on_a_small_plate(self):
        for finish in (ws.FINISHED, ws.FINISH_NATURAL):
            start = dict(way("slope", (0.0, 0.0)), way_door=False, way_origin="words")
            fitted = plate_fit.fit_on_plate(Plates(2.0), "1", start, finish)
            self.assertEqual((fitted["way"], fitted.get("small_kind")), ("slope", "slope"), finish)
            self.assertTrue(opening_fits(Plates(2.0), fitted))

    def test_the_small_slope_runs_as_long_as_its_plate_holds(self):
        start = dict(way("slope", (0.0, 0.0)), way_origin="words")
        runs = [float(plate_fit.fit_on_plate(Plates(radius), "1", start, ws.FINISHED)["size"][1]) for radius in (2.0, 3.0)]
        small = plate_fit.small_kind(ws.FINISH_NATURAL)["size"]
        self.assertGreater(runs[0], float(small[1]))
        self.assertGreater(runs[1], runs[0] + 1.0)
        longer = dict(start, **plate_fit.small_slope(plate_fit.slope_runs()[0]))
        self.assertEqual(plate_fit.fit_once(plate_rim.plate_from(Plates(2.0).entry, (0.0, 0.0)), longer)["plate_fit"], plate_fit.NOWHERE)

    def test_a_longer_small_slope_never_takes_where_people_stand(self):
        start = dict(way("slope", (0.2, 1.3)), way_origin="words")
        plate = Plates(3.0)
        fitted = plate_fit.fit_on_plate(plate, "1", start, ws.FINISHED)
        self.assertEqual(fitted["way"], "slope")
        self.assertTrue(plate_fit.clear_at(fitted, (ws.F(fitted["at"][0]), ws.F(fitted["at"][1]))))
        longer = [run for run in plate_fit.slope_runs() if run > float(fitted["size"][1])]
        covering = plate_fit.fit_on(plate_rim.plate_from(plate.entry, (0.0, 0.0)), start, plate_fit.small_slope(longer[-1]),
                                    dict(start, plate_fit=plate_fit.NOWHERE))
        self.assertNotEqual(covering["plate_fit"], plate_fit.NOWHERE)

    def test_a_slope_behind_a_door_keeps_the_trapdoor(self):
        start = dict(way("slope", (0.0, 0.0)), way_door=True, way_origin="words")
        fitted = plate_fit.fit_on_plate(Plates(2.0), "1", start, ws.FINISH_NATURAL)
        self.assertEqual((fitted["way"], fitted.get("small_kind")), ("trapdoor", "slope"))

    def test_a_slope_the_words_do_not_say_takes_the_small_kind(self):
        for origin in ("terrain", ""):
            fitted = plate_fit.fit_on_plate(Plates(2.0), "1", dict(way("slope", (0.0, 0.0)), way_origin=origin), ws.FINISH_NATURAL)
            self.assertEqual((fitted["way"], fitted.get("small_kind")), ("hole", "slope"), origin)

    def test_a_plate_too_small_for_a_small_slope_still_takes_the_hole(self):
        start = dict(way("slope", (0.0, 0.0)), way_origin="words")
        fitted = plate_fit.fit_on_plate(Plates(1.7), "1", start, ws.FINISH_NATURAL)
        self.assertEqual((fitted["way"], fitted.get("small_kind")), ("hole", "slope"))
        self.assertTrue(opening_fits(Plates(1.7), fitted))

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


class OverARiver(unittest.TestCase):
    WALLS = [1.25] * 4

    class House(Plates):
        def __init__(self, dims, path, width=5.0, radius=6.5):
            super().__init__(radius)
            self.dims = dims
            self.entry["channel"] = {"centre": [0.0, 0.0], "path": path, "width": width}

        def dims_of(self, rid):
            return self.dims

        def scale_of(self, rid):
            return min(1.0, math.sqrt(self.dims[0] * self.dims[1]))

    def test_a_hatch_moves_off_the_river_onto_the_houses_own_dry_floor(self):
        for walls in (None, self.WALLS):
            for dims in ((1.0, 1.0), (0.625, 0.5)):
                east = 8.0 * dims[0]
                house = self.House(dims, [[east * 0.4, -20.0], [east * 0.4, 20.0]], width=east * 0.9)
                for at in ((3.0, 0.0), (0.0, 3.0), (4.0, -4.0)):
                    start = way("trapdoor", at)
                    self.assertTrue(plate_fit.over_channel(house, "1", start))
                    fitted = plate_fit.fit_on_plate(house, "1", start, ws.FINISHED, walls)
                    self.assertEqual(fitted["plate_fit"], "moved")
                    self.assertFalse(plate_fit.over_channel(house, "1", fitted))
                    self.assertLess(max(abs(v) for v in fitted["at"]), 8.0 - (1.25 if walls else 0.0))

    def test_a_dry_hatch_stays_and_a_house_with_no_dry_floor_has_nowhere(self):
        house = self.House((0.625, 0.5), [[3.0, -20.0], [3.0, 20.0]], width=3.0)
        start = way("trapdoor", (-4.0, 3.0))
        kept = plate_fit.fit_on_plate(house, "1", start, ws.FINISHED, self.WALLS)
        self.assertEqual((kept["plate_fit"], kept["at"]), ("kept", start["at"]))
        flooded = self.House((0.625, 0.5), [[0.0, -20.0], [0.0, 20.0]], width=30.0)
        self.assertEqual(plate_fit.fit_on_plate(flooded, "1", start, ws.FINISHED, self.WALLS)["plate_fit"], plate_fit.NOWHERE)


class PlateKernel(unittest.TestCase):
    def cases(self):
        import random
        chance = random.Random(7)
        for _ in range(120):
            rim = [float(ws.F(chance.uniform(1.5, 9.0))) for _ in range(plate_rim.BEARINGS)]
            plate = {"r": rim, "c": (ws.F(chance.uniform(-2.0, 2.0)), ws.F(chance.uniform(-2.0, 2.0)))}
            placed = way(chance.choice(("ladder", "trapdoor", "stair")), (chance.uniform(-7.0, 7.0), chance.uniform(-7.0, 7.0)),
                         chance.choice((0.0, 90.0, 180.0, 270.0)))
            spot = (ws.F(placed["at"][0]), ws.F(placed["at"][1]))
            outline = plate_fit.opening_outline(placed, spot)
            yield plate, outline, spot, chance.uniform(0.0, 6.0), chance.choice((1.0, -1.0, 0.0)), placed

    def test_the_kernel_finds_the_python_loops_spot(self):
        from bake.shared import native
        self.assertIsNotNone(native.plate_fit())
        found = 0
        for plate, outline, spot, room, half, placed in self.cases():
            for takes in (lambda p, placed=placed: plate_fit.clear_at(placed, p), lambda p: True):
                want = plate_fit.nearest_opening_loop(plate, outline, spot, room, half, takes)
                got = plate_fit.nearest_opening(plate, outline, spot, room, half, takes)
                self.assertEqual(want is None, got is None)
                if want is not None:
                    found += 1
                    self.assertEqual((type(got[0]), float(got[0]), float(got[1])), (type(want[0]), float(want[0]), float(want[1])))
        self.assertGreater(found, 20)

    def test_the_kernel_goes_on_past_a_refused_spot(self):
        searched = 0
        for plate, outline, spot, room, half, _placed in self.cases():
            seen = []

            def refuse_three(p):
                seen.append((float(p[0]), float(p[1])))
                return len(seen) % 4 == 0
            want = plate_fit.nearest_opening_loop(plate, outline, spot, room, half, refuse_three)
            asked = list(seen)
            seen.clear()
            got = plate_fit.nearest_opening(plate, outline, spot, room, half, refuse_three)
            self.assertEqual(seen, asked)
            self.assertEqual(want is None, got is None)
            if want is not None:
                searched += 1
                self.assertEqual((float(got[0]), float(got[1])), (float(want[0]), float(want[1])))
        self.assertGreater(searched, 10)


if __name__ == "__main__":
    unittest.main()
