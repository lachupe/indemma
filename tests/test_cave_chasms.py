import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import chasms, mesh, packing, pits, rooms, space, step, surface, zones  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from tests.cave_whole import WHOLE, broken  # noqa: E402
from tests.test_cave_pits import bed_over_the_floor, holes_under_the_rock, lowest_open_edge, open_edges, turned_faces  # noqa: E402
from tests.test_cave_shell import heights_over, place, room  # noqa: E402

DEPTH = 14.0
TOLD = [{"sides": {"1": ["north"], "2": ["north"]}, "wide": 2, "depth": DEPTH}]
WAYS = [("1", "2"), ("2", "3"), ("3", "4")]


def beside(told=TOLD, more=(), ways=WAYS):
    p = place([room(1, 10, 10), room(2, 11, 10), room(3, 12, 10), room(4, 13, 10), *more], ways)
    p.pits = chasms.chasms_of(p.rooms, rooms.lines_by_room(p), told)
    return p


def ground(f, x, y):
    return mesh.floor_field(f, x, y, f(x, y), mesh.SEED)


class Chasms(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.place = beside()
        cls.field, cls.chasm = StoreyField(cls.place, 0), cls.place.pits[0]
        cls.parts = step.storey_parts(cls.field, cls.place, 0)
        cls.lip = cls.place.rooms["1"].centre[1] + cls.place.rooms["1"].half[1]

    def test_the_floor_falls_away_at_the_rooms_edge(self):
        x = np.linspace(self.place.rooms["1"].centre[0] - 3.0, self.place.rooms["2"].centre[0] + 3.0, 60)
        for y in (self.lip - 0.05, self.lip - 1.0):
            self.assertTrue((self.field(x, np.full(60, y)) < 0.0).all())
            self.assertGreater(float(ground(self.field, x, np.full(60, y)).min()), -0.4)
        deep = ground(self.field, x, np.full(60, self.lip + 8.0))
        self.assertLess(float(np.abs(deep + DEPTH).max()), self.chasm.rough)

    def test_nobody_stands_at_the_lip(self):
        r = self.place.rooms["1"]
        rows, stand = zones.floor_mask(self.field, r)
        north = [r.centre[1] + r.half[1] - j - 0.5 for j, row in enumerate(rows) if "1" in row]
        self.assertLessEqual(max(north), self.lip - zones.CLEAR)
        self.assertLessEqual(r.centre[1] - stand[1], self.lip - zones.CLEAR)

    def test_the_lip_is_broken(self):
        x = np.linspace(self.place.rooms["1"].centre[0] - 3.0, self.place.rooms["2"].centre[0] + 3.0, 60)
        self.assertGreater(float(np.ptp(ground(self.field, x, np.full(60, self.lip + 1.5)))), DEPTH * 0.1)

    def test_its_rock_walls_drop_sheer_with_no_ledge(self):
        x = np.linspace(self.place.rooms["1"].centre[0] - 4.0, self.place.rooms["2"].centre[0] + 4.0, 60)
        for off in (0.5, 1.5):
            self.assertLess(float(ground(self.field, x, np.full(60, self.lip + 32.0 - off)).max()), -1.0)

    def test_no_hump_hides_the_drop(self):
        x = np.linspace(self.place.rooms["1"].centre[0] - 6.0, self.place.rooms["2"].centre[0] + 6.0, 60)
        self.assertLess(float(ground(self.field, x, np.full(60, self.lip)).max()), 0.05)

    def test_the_walk_keeps_its_ground(self):
        before = StoreyField(beside([]), 0)
        for line in self.field.lines:
            x, y = np.linspace(line[0], line[2], 40), np.linspace(line[1], line[3], 40)
            self.assertGreater(float(self.chasm.off(x, y).min()), space.WALK_CLEAR)
            np.testing.assert_allclose(ground(self.field, x, y), ground(before, x, y), atol=0.1)

    def test_the_rock_stays_whole_and_the_bed_is_black(self):
        self.assertEqual(broken(self.field, self.place), WHOLE)
        deepest = {name: float(v[np.unique(tri)][:, 1].min()) for name, (v, _n, tri) in self.parts.items() if len(tri)}
        self.assertLess(deepest["end"], self.chasm.rough - DEPTH)
        v, _n, tri = self.parts["floor"]
        self.assertGreater(float(v[tri][:, :, 1].max(axis=1).min()), self.chasm.rough - DEPTH - 0.01)
        self.assertEqual(bed_over_the_floor(self.parts), [])

    def test_the_map_camera_sees_black_down_there_and_no_bed_of_rock(self):
        seen = [name for name in self.parts if packing.BATCHES[name] not in packing.INSIDE_ONLY]
        black = looks = 0
        for x0, y0, x1, y1 in self.chasm.cells:
            for x in np.arange(x0 + 0.37, x1, 1.1):
                for y in np.arange(y0 + 0.41, y1, 1.1):
                    top = max(((h, name) for name in seen for h in heights_over(self.parts[name], x, y)), default=None)
                    self.assertIsNotNone(top, (x, y))
                    self.assertNotEqual(top[1], "bed", (x, y))
                    black, looks = black + (top[1] == "end"), looks + 1
        self.assertGreater(black, 0.4 * looks)

    def test_the_sides_run_into_the_black_with_no_gap_and_no_edge(self):
        parts = step.plain_parts(self.field, self.place, 0)          # the carved rock and the ground under it share no points with them
        black = parts["end"]
        rim = black[0][np.unique(open_edges(black))]
        held = {tuple(p) for name in ("floor", "walls") for p in np.round(parts[name][0][np.unique(parts[name][-1])], 3)}
        self.assertEqual([tuple(p) for p in np.round(rim, 3) if tuple(p) not in held], [])
        self.assertEqual(float(surface.at(self.field, rim).max()), 0.0)
        x = np.linspace(self.place.rooms["1"].centre[0] - 3.0, self.place.rooms["2"].centre[0] + 3.0, 60)
        y = np.full(60, self.lip)
        self.assertGreater(float(pits.lit(self.field, x, y, ground(self.field, x, y)).min()), 0.9)

    def test_a_storey_without_a_chasm_has_no_black_and_keeps_its_colours(self):
        plain = StoreyField(beside([]), 0)
        parts = mesh.build(plain)
        self.assertNotIn("end", parts)
        v = parts["floor"][0]
        self.assertTrue((pits.lit(plain, v[:, 0], -v[:, 2], v[:, 1]) == 1.0).all())

    def test_the_rock_cut_away_beside_a_chasm_shows_its_bed_and_never_a_hole(self):
        self.assertEqual(holes_under_the_rock(self.field, self.parts), [])
        plain = step.plain_parts(self.field, self.place, 0)          # carved rock draws it down under the ground that runs on beneath it
        self.assertGreater(lowest_open_edge(plain["bed"]), -DEPTH / 2.0)

    def test_the_bed_stays_under_the_rock_it_opens(self):
        plain = beside([])
        before = StoreyField(plain, 0)
        bed = step.storey_parts(before, plain, 0)["bed"]
        gone = []
        for x0, y0, x1, y1 in chasms.joins(self.field):
            for x in np.arange(x0 + 0.137, x1, 0.45):
                for y in np.arange(y0 + 0.091, y1, 0.45):
                    at = np.array([x]), np.array([y])
                    opened = float(before(*at)[0]) > 0.0 and float(self.field(*at)[0]) <= 0.0
                    if opened and heights_over(bed, x, y) and not heights_over(self.parts["bed"], x, y):
                        gone.append((round(float(x), 1), round(float(y), 1)))
        self.assertEqual(gone, [])

    def test_no_face_of_the_floor_is_turned_at_its_lip(self):
        p = beside()
        self.assertEqual(turned_faces(step.storey_parts(StoreyField(p, 0), p, 0)["floor"]), 0)

    def test_a_room_away_from_it_is_drawn_as_it_was(self):
        far = self.place.rooms["4"].centre
        x, y = np.meshgrid(np.arange(far[0], far[0] + 9.0, 0.5), np.arange(far[1] - 9.0, far[1] + 9.0, 0.5))
        before = StoreyField(beside([]), 0)
        np.testing.assert_array_equal(self.field(x, y), before(x, y))
        np.testing.assert_array_equal(ground(self.field, x, y), ground(before, x, y))

    def test_a_chasm_that_breaks_a_room_or_a_way_is_refused(self):
        for changed in ({"wide": 0}, {"depth": 0.0}, {"depth": 40.0}, {"sides": {"1": ["north"], "77": ["north"]}},
                        {"sides": {"1": ["east"]}}):
            self.assertRaises(ValueError, beside, [{**TOLD[0], **changed}])
        self.assertRaises(ValueError, beside, TOLD, [room(5, 10, 11)])
        named = [{**TOLD[0], "sides": {**TOLD[0]["sides"], "5": ["east"]}}]
        self.assertRaisesRegex(ValueError, "a way crosses its edge", beside, named, [room(5, 9, 11)], [*WAYS, ("5", "1")])
        self.assertRaisesRegex(ValueError, "borders 5 too", beside, TOLD, [room(5, 12, 11)])
        self.assertEqual(beside([{**TOLD[0], "sides": {"77": ["north"]}}]).pits, [])


if __name__ == "__main__":
    unittest.main()
