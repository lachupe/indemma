"""A horn laid on the land (FEAT.227 Ridges B, bake/land/horns.py lay_horns(), bake/planes/abrupt_face.py horn(); Fable R2, R3, R7, R8): on any land
round it, made-up noise with knobs, a horn stands one summit at its height, its aretes read sharp where they stand over the land, the
field's knobs never stand as a top of their own in its reach, a room's cell and a plate's points are never moved, a held canyon point
lower than the horn keeps its own."""
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.planes import abrupt_face
from bake.land import horn_rule
from bake.land import horns  # noqa: E402
from bake.shared.surface_math import box_blur  # noqa: E402

PROV = {'reason': 'test', 'author': 'test', 'made': '2026-11-12'}
PER = 8
BOX = {'west': -10, 'north': 10}
SIZE = 21 * PER


def arete(name, toward, end, top=120.0, knee=None):
    pts = [[0.0, 0.0, top], [end[0] / 2, end[1] / 2, top - 30.0], [end[0], end[1], None]]
    row = {'name': name, 'toward': toward, 'points': pts, 'ends_on': 7, 'why': 'test'}
    if knee:
        row['points'] = [[0.0, 0.0, top], [end[0] / 3, end[1] / 3, top - 20.0], [end[0] / 2, end[1] / 2, top - 22.0],
                         [end[0], end[1], None]]
        row['knees'] = [{'at_point': 2, 'why': 'test'}]
    return row


def horn(seat=False, knee=False):
    row = dict(PROV, id='LH.H9', at=[0.0, 0.0], height=120.0, reach=5.0, face_angle=66.0, faces={'south': 74.0},
               aretes=[arete('E', 0.0, (4.0, 0.0)), arete('N', 90.0, (0.0, 4.0), knee=knee), arete('SW', 225.0, (-3.0, -3.0))],
               checks=[{'kind': 'one_summit', 'prominence': 5.0}])
    if seat:
        row['seat'] = {'at': [0.0, 0.0], 'radius': 0.8, 'height': 120.0, 'rooms': [1], 'why': 'test'}
    return row


def noisy(seed, base=40.0, knobs=True):
    rng = np.random.default_rng(seed)
    land = base + 400.0 * box_blur(rng.standard_normal((SIZE, SIZE)), 5) + 2.0 * rng.standard_normal((SIZE, SIZE))
    if knobs:                       # (a spire of the field's beside the summit and one on a face: what made Caradhras' second top)
        for x, y, h in ((1.4, -1.3, 150.0), (-2.0, 1.5, 110.0)):
            j, i = int((BOX['north'] + 0.5 - y) * PER), int((x - BOX['west'] + 0.5) * PER)
            land[j - 3:j + 3, i - 3:i + 3] = h
    return land.astype(np.float32)


FLOORS = {'7': 50.0}


class HornShape(unittest.TestCase):
    def test_one_top_at_its_height_on_any_land(self):
        for seed in range(4):
            for seat in (False, True):
                row = horn(seat=seat, knee=True)
                land = noisy(seed)
                horns.lay_horns(land, BOX, PER, [row], FLOORS)
                got = horns.land_census(land, BOX, PER, row, FLOORS)
                self.assertEqual(got['extra_tops'], 0, (seed, seat, got['extra_at']))
                self.assertGreaterEqual(got['summit'], row['height'] - 0.05, (seed, seat))

    def test_aretes_read_sharp_where_they_stand_over_the_land(self):
        row = horn()
        land = np.full((SIZE, SIZE), 20.0, np.float32)
        horns.lay_horns(land, BOX, PER, [row], FLOORS)
        got = horns.land_census(land, BOX, PER, row, FLOORS)
        self.assertGreater(got['samples'], 10)
        self.assertEqual(got['sharp'], got['samples'])

    def test_the_field_cuts_gullies_but_raises_nothing_over_the_envelope(self):
        row = horn()
        land = noisy(5)
        laid = land.copy()
        _f, _v, _p, _r = horns.lay_horns(laid, BOX, PER, [row], FLOORS)
        east = BOX['west'] - 0.5 + (np.arange(SIZE) + 0.5) / PER
        north = BOX['north'] + 0.5 - (np.arange(SIZE) + 0.5) / PER
        px, py = np.meshgrid(east, north)
        cap = horn_rule.horn(px, py, dict(row, face_angle=horns.CAP_ANGLE, faces={}), FLOORS)[0]
        inside = np.hypot(px, py) <= row['reach']
        self.assertTrue((laid[inside] <= cap[inside] + 1e-3).all())

    def test_rooms_and_plates_are_never_moved(self):
        row = horn()
        land = noisy(2)
        keep = np.zeros(land.shape, bool)
        keep[80:84, 80:84] = True
        rooms = {(2, -1)}
        laid = land.copy()
        horns.lay_horns(laid, BOX, PER, [row], FLOORS, rooms, keep)
        self.assertTrue((laid[keep] == land[keep]).all())
        j0, i0 = int((BOX['north'] + 0.5 - (-1 + 0.5)) * PER), int((2 - 0.5 - BOX['west'] + 0.5) * PER)
        cell = (slice(j0, j0 + PER), slice(i0, i0 + PER))
        self.assertTrue((laid[cell] == land[cell]).all())

    def test_far_land_is_untouched(self):
        row = horn()
        land = noisy(3)
        laid = land.copy()
        horns.lay_horns(laid, BOX, PER, [row], FLOORS)
        east = BOX['west'] - 0.5 + (np.arange(SIZE) + 0.5) / PER
        px, py = np.meshgrid(east, east[::-1])
        far = np.hypot(px, py) > row['reach'] + horns.CAP_EXTRA
        self.assertTrue((laid[far] == land[far]).all())


class Owners(unittest.TestCase):
    def test_a_lower_canyon_point_keeps_its_own(self):
        guard = abrupt_face.Guard((4, 4), [0, 1], [10.0, 50.0], [abrupt_face.BED, abrupt_face.WALL])
        mask = np.zeros((4, 4), bool)
        mask.ravel()[[0, 1, 2]] = True
        values = np.full((4, 4), 30.0, np.float32)
        guard.add(mask, values, np.full((4, 4), abrupt_face.WALL, np.int8))
        self.assertEqual(list(guard.values.ravel()[:3]), [10.0, 30.0, 30.0])

    def test_a_hollow_on_a_crest_flank_or_a_horn_is_filled_a_canyons_kept(self):
        """The pits' rule (bake/land/pits.py fill(), the planes join) fills a closed hollow among the rooms on held land that yields to it
        (Guard soft: a crest's flank, a horn's land), and the guard holds the filled land from then on; a canyon's held bed stays."""
        from bake.land import pits
        per, box = 8, {"west": 0, "east": 6, "south": 0, "north": 6}
        n = 7 * per
        xs = (np.arange(n) + 0.5) / per - 0.5
        X, Y = np.meshgrid(xs, 6.5 - (np.arange(n) + 0.5) / per)
        plates = {k: {"c": list(c), "f": 10.0, "tilt": [0.0, 0.0], "rim": [3.0] * 32} for k, c in
                  {"s": (3, 2), "n": (3, 4), "e": (4, 3), "w": (2, 3)}.items()}
        cells = {(3, 2), (3, 4), (3, 3), (4, 3), (2, 3)}
        dip = (np.abs(X - 3.0) < 0.2) & (np.abs(Y - 3.0) < 0.2)               # a lip held 5 under the land round it, in the gap among four rooms
        for soft in (True, False):
            land = np.full((n, n), 10.0, np.float32)
            land[dip] -= 5.0
            guard = abrupt_face.Guard(land.shape, np.flatnonzero(dip), land[dip], np.full(int(dip.sum()), abrupt_face.LIP), np.full(int(dip.sum()), soft))
            pits.fill(land, box, plates, (), None, (), per, keep=guard.pit_keep())
            guard.settle(land)
            guard.hold(land, "after")
            held = pits.held_mask(land.shape, box, plates, ())
            if soft:
                self.assertEqual(pits.hollows(land, box, cells, held), [])
                self.assertGreater(float(land[dip].min()), 10.0 - pits.PIT_DEPTH)
            else:
                self.assertTrue((land[dip] == 5.0).all(), "a canyon's held bed is the hollow its words ask for")

    def test_a_seat_stands_its_room_at_its_height(self):
        self.assertEqual(horns.seat_summits([horn(seat=True)])[0]['height'], 120.0)
        self.assertEqual(horns.seat_summits([horn()]), [])


SADDLE = [{'top': '1', 'members': [1, 2, 3]}, {'top': '9', 'members': [4]}]


class ShapeChecks(unittest.TestCase):
    """horns.shape_checks(): the row's rules of shape on land with a hill and a road floor."""

    def land(self, rise=40.0):
        east = BOX['west'] - 0.5 + (np.arange(SIZE) + 0.5) / PER
        north = BOX['north'] + 0.5 - (np.arange(SIZE) + 0.5) / PER
        x, y = np.meshgrid(east, north)
        return 10.0 + rise * np.clip((y - x) / 4.0, 0.0, 1.0) + 0.0 * x

    def run_checks(self, checks, land, floors=None, places=None, saddles=()):
        row = dict(horn(), checks=checks)
        return horns.shape_checks(row, land, BOX, PER, floors or {}, places or {}, 6.9, saddles)

    def test_land_at_least_over_a_cell(self):
        land = self.land()
        self.assertTrue(self.run_checks([{'kind': 'land_at_least', 'cell': [-4.0, 4.0], 'height': 40.0}], land)[0][0])
        self.assertFalse(self.run_checks([{'kind': 'land_at_least', 'cell': [4.0, -4.0], 'height': 40.0}], land)[0][0])

    def test_a_shoulder_by_a_room_rises_at_most_its_limit(self):
        check = (lambda cells: [{'kind': 'rise_at_most', 'room': 1, 'cells': cells, 'rise': 5.0}])
        self.assertTrue(all(ok for ok, _ in self.run_checks(check([[4.0, -4.0], [0.0, 0.0]]), self.land(), {'1': 10.0})))
        self.assertFalse(self.run_checks(check([[-4.0, 4.0]]), self.land(), {'1': 10.0})[0][0])

    def test_the_pass_top_is_the_highest_road_floor(self):
        check = [{'kind': 'highest_road', 'room': 1}]
        self.assertTrue(self.run_checks(check, self.land(), {'1': 50.0, '2': 40.0, '3': 49.8}, saddles=SADDLE)[0][0])
        self.assertFalse(self.run_checks(check, self.land(), {'1': 50.0, '2': 52.0, '3': 40.0}, saddles=SADDLE)[0][0])

    def test_the_slope_rises_over_the_walk(self):
        check = [{'kind': 'slope_over_walk', 'room': 1, 'side': 'nw'}]
        places, floors = {'1': (0.0, 0.0)}, {'1': 10.0}
        self.assertTrue(self.run_checks(check, self.land(40.0), floors, places)[0][0])
        self.assertFalse(self.run_checks(check, self.land(2.0), floors, places)[0][0])


class RoomsBesideAHorn(unittest.TestCase):
    """At the join (walks given) the land past a room's cell is the tiles' only on its walks: a closed side between two rooms a cell apart
    stands the horn's face, a walk between them keeps the tiles' land, the ring the tiles laid is never dug under, and a room's checked
    slope rises as its spur stands (15279's rock face, 15264's north-west)."""
    ROW_Y = -2.0

    def rooms(self):
        # two road rooms on the horn's south face a cell apart, one cell between them (a cave door's cell, off the land)
        return {'1': (-1.0, self.ROW_Y), '2': (1.0, self.ROW_Y)}

    def lay(self, walks, checks=(), floor=20.0):
        land = np.full((SIZE, SIZE), floor, np.float32)
        row = dict(horn(), checks=list(checks))
        places = self.rooms()
        cells = {(int(x), int(y)) for x, y in places.values()}
        horns.lay_horns(land, BOX, PER, [row], {'1': floor, '2': floor, '7': floor}, cells, walks=walks, places=places)
        return land

    def at(self, land, x, y):
        return float(horns._sample(land, BOX, PER, x, y))

    def test_the_cell_between_two_rooms_with_no_walk_is_the_horns(self):
        check = {'kind': 'land_at_least', 'cell': [0.0, self.ROW_Y], 'height': 60.0}
        closed = self.lay(walks=[], checks=[check])
        self.assertGreaterEqual(self.at(closed, 0.0, self.ROW_Y), 59.5)
        walked = self.lay(walks=horns.walks_of(self.rooms(), {'1': [('east', ['2'], [])]}), checks=[check])
        self.assertLess(abs(self.at(walked, 0.0, self.ROW_Y) - 20.0), 0.5)      # (a walk is never walled in)

    def test_a_door_into_a_room_off_the_land_is_no_walk(self):
        self.assertEqual(horns.walks_of(self.rooms(), {'1': [('east', ['9'], ['DOOR'])], '2': [('up', ['1'], [])]}), [])
        walk = horns.walks_of(self.rooms(), {'1': [('east', ['2'], [])], '2': [('west', '1', [])]})
        self.assertEqual(walk, [(-0.5, self.ROW_Y, 0.5, self.ROW_Y)])            # (the part off the two cells, once)

    def test_the_ring_round_a_room_is_never_dug_under(self):
        land = self.lay(walks=[], floor=200.0)                                  # (the horn's faces stand under the land here)
        for x, y in self.rooms().values():
            for dx, dy in ((0.0, 0.8), (0.0, -0.8), (0.8, 0.0), (-0.8, 0.0)):
                self.assertGreaterEqual(self.at(land, x + dx, y + dy), 199.9)

    def test_a_checked_slope_beside_a_room_rises_over_the_walk(self):
        check = {'kind': 'slope_over_walk', 'room': 2, 'side': 'nw'}
        land = self.lay(walks=[], checks=[check])
        row = dict(horn(), checks=[check])
        ok = horns.shape_checks(row, land, BOX, PER, {'2': 20.0}, self.rooms(), 6.9)
        self.assertTrue(ok and all(o for o, _ in ok), ok)


if __name__ == '__main__':
    unittest.main()
