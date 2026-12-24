import math
import os
import sys
import types
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.shared import exit_rule, plate_rim  # noqa: E402
from bake.shared import way_shape as ws  # noqa: E402
from bake.ways import placed_ways, plate_fit, way_encode  # noqa: E402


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


class FrontStairsOnThePlate(unittest.TestCase):
    def ways(self, radius, front, held=True):
        class Laid(Plates):
            def land_holds(self, rid):
                return held

            def frame_of(self, rid):
                return "world"

        laid = Laid(radius)
        told = types.SimpleNamespace(far="2", handed=False, modelled=False, death_open=False)
        stub = types.SimpleNamespace(laid=laid, w=types.SimpleNamespace(catalogue=types.SimpleNamespace(deathtrap=lambda far: False)),
                                     told=lambda rid, direction: told, hand_stairwell=lambda rid, direction: False,
                                     rooms=lambda: {"1": {}, "2": {}}, exits_of=lambda rid: {"down": {"flags": [exit_rule.EXIT]}},
                                     front_of=lambda rid: front, placed_ways=lambda rid, asked=(): {}, far=lambda rid, direction: "2")
        stub.plate_fitted = lambda rid, placed: plate_fit.fit_on_plate(laid, rid, placed, ws.FINISHED)
        for name in ("fitted_down", "front_down_fitted", "records"):
            setattr(stub, name, types.MethodType(getattr(placed_ways.Ways, name), stub))
        return stub

    def row(self, at, by="default"):
        place = way("hole", at)
        place["placed_by"] = by
        place["way_door"] = False
        row = way_encode.encode("down", place)
        row.update(room_name="Room", far="2", keep_spot=True)
        return row

    def test_a_front_way_down_off_its_plate_is_fitted_like_any_other(self):
        row = self.row((5.5, 6.5))
        rows = self.ways(3.0, {"down": row}).records("1")
        fitted = rows["down"]
        self.assertEqual(fitted["plate_fit"], "moved")
        plate = plate_rim.plate_from(Plates(3.0).plate("1"), (0.0, 0.0))
        place = way_encode.decode(fitted, "down")
        self.assertTrue(plate_rim.opening_on(plate, plate_fit.opening_outline(place, (ws.F(place["at"][0]), ws.F(place["at"][1])))))
        self.assertEqual((fitted["room_name"], fitted["far"], fitted["keep_spot"]), ("Room", "2", True))

    def test_a_front_way_already_on_its_plate_keeps_its_spot(self):
        row = self.row((0.0, 0.0))
        fitted = self.ways(6.0, {"down": row}).records("1")["down"]
        self.assertEqual(fitted["at"], row["at"])

    def test_a_room_the_land_does_not_hold_keeps_its_front_row(self):
        row = self.row((5.5, 6.5))
        kept = self.ways(3.0, {"down": row}, held=False).records("1")["down"]
        self.assertNotIn("plate_fit", kept)

    def test_a_front_way_put_by_hand_is_not_moved(self):
        row = self.row((5.5, 6.5), by="hand")
        self.assertNotIn("plate_fit", self.ways(3.0, {"down": row}).records("1")["down"])


if __name__ == "__main__":
    unittest.main()
