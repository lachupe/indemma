"""bake/planes/mouth_land.py (FEAT.224 step C): the land at a cave mouth, on made-up land.

A flat room (floor 15) with a raising mouth on each side in turn: the land beyond the side reaches the rule's height (RISE over the floor
in the middle of the cell beyond, the front at the room's edge at the floor), water and walks kept, another room's stand area held, the foot
line wanders, rock cuts and a hump does not; the mouths' rule (bake/planes/mouth_faults.py) agrees. On a slope already over the floor at the side,
the terrace cuts a notch to the floor before the face (irregular, only inside it, never under a way or another room's floor). A bank mouth
(a water room's shore rising before it) gets the same terrace at the water's level, its seat at the shore. Where the cell beyond holds
another room (E12) the mouth is a lip on the side line, never on that room's land, and its footprint holds that closed side in the side bake.

    python3 -m unittest tests/test_mouth_land.py
"""
import os
import sys
import unittest
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.planes import abrupt_face as af  # noqa: E402
from bake.planes import mouth_body  # noqa: E402
from bake.planes import mouth_frames  # noqa: E402
from bake.planes import mouth_land as ml  # noqa: E402
from bake.shared import needles  # noqa: E402
from bake.shared import vocab  # noqa: E402
from bake.shared.grid import FINE, east_cells, north_cells  # noqa: E402
from bake.planes.mouth_choice import HAND_DEEPEST  # noqa: E402
from bake.planes.mouth_faults import mouth_faults  # noqa: E402

BOX = {"west": 0, "north": 10}
PLATE = {"c": [5.0, 5.0], "f": 15.0, "tilt": [0.0, 0.0], "part": [16.0, 16.0]}
SHAPE = (100, 100)


def last_row(out, along, seat, at=0.0):
    """The pocket's last row of points before its back line (POCKET_DEPTH behind the seat, just behind the plate): its own row, or the
    threshold's last where none lies in the pocket (MAPEDIT.887: nothing is cut behind the plate); at the floor either way."""
    return (np.abs(along - at) < ml.POCKET_HALF) & (out >= seat + ml.POCKET_DEPTH - 2.0) & (out < seat + ml.POCKET_DEPTH)


def grid():
    jj, ii = np.mgrid[0:SHAPE[0], 0:SHAPE[1]]
    return east_cells(BOX, ii), north_cells(BOX, jj)


def flanked(fine, over=4.0):
    """`fine` with relief beside PLATE's north side (a bank `over` high from 7.5 units either side of its middle, past the side): no flat
    land, so lay_all() lays the mouth (FIX.548: on flat land it is `unlaid`, the small closed rock; mouth_relief.py)."""
    ex, ny = grid()
    return np.where((np.abs(ex - 5.0) * ml.CELL > 7.5) & (ny > 5.5), fine + over, fine).astype(np.float32)


def lay(value, letter, keep_at=None, stand_at=None, land_at=None, stand_floor=15.0):
    """The mouth laid on a flat land of 15 (or `land_at(ex, ny)`): (the whole land, the cut bits of its window or None, the row, its window,
    the keep mask)."""
    m = {"key": "1:%s|2:x" % letter, "room": "100", "side": letter, "value": value}
    win = ml.window_of(PLATE, letter, BOX)
    j0, j1, i0, i1 = win
    ex, ny = grid()
    land = np.full(SHAPE, 15.0, np.float32) if land_at is None else land_at(ex, ny).astype(np.float32)
    keep = np.zeros((j1 - j0, i1 - i0), bool)
    stands = [(np.hypot(ex[j0:j1, i0:i1] - 5.0, ny[j0:j1, i0:i1] - 5.0) < 0.3, 15.0)]
    if keep_at is not None:
        keep = keep_at(ex[j0:j1, i0:i1], ny[j0:j1, i0:i1])
    if stand_at is not None:
        stands.append((stand_at(ex[j0:j1, i0:i1], ny[j0:j1, i0:i1]), stand_floor))
    new, bits, row, _footprint = ml.lay(m, PLATE, land[j0:j1, i0:i1], win, BOX, keep, stands)
    out = land.copy()
    if new is not None:
        out[j0:j1, i0:i1] = new
    return out, bits, row, win, keep, m


def seats_of(row):
    """mouth_seats.json's `seats` for one laid row."""
    return {"%s:%s" % (row["room"], vocab.names(4)[row["side"]]): row["seat"]} if "seat" in row else {}


class Stamp(unittest.TestCase):
    def test_every_value_on_every_side_rises_behind_and_leaves_the_front(self):
        for value in ml.RAISING:
            for letter in "nsew":
                land, _bits, row, _win, _keep, m = lay(value, letter)
                self.assertNotIn("skipped", row, (value, letter, row))
                self.assertIn("seat", row, (value, letter))
                checked, faults = mouth_faults([m], {"100": PLATE}, land, BOX, seats_of(row))
                self.assertEqual((checked, faults), (1, []), (value, letter))

    def test_flat_land_at_the_floor_is_not_lowered_and_the_rest_stays(self):
        for value in ml.RAISING:
            land, _bits, _row, win, _keep, _m = lay(value, "n")
            self.assertTrue((land >= 15.0).all(), value)
            outside = np.ones(SHAPE, bool)
            j0, j1, i0, i1 = win
            outside[j0:j1, i0:i1] = False
            self.assertTrue((land[outside] == 15.0).all(), value)

    def test_water_and_walks_are_kept_and_another_rooms_stand_is_held(self):
        spot = lambda ex, ny: (np.abs(ex - 5.0) < 0.2) & (ny > 6.0) & (ny < 6.6)          # a walk across the cell beyond
        land, _b, row, win, keep, _m = lay("rock_face", "n", keep_at=spot)
        self.assertTrue(keep.any())
        j0, j1, i0, i1 = win
        if "skipped" not in row:
            self.assertTrue((land[j0:j1, i0:i1][keep] == 15.0).all() or float(land[j0:j1, i0:i1][keep].max()) < 15.5)
        other = lambda ex, ny: (np.abs(ex - 5.0) < 0.25) & (np.abs(ny - 6.4) < 0.25)       # another room's stand beyond
        land, _b, row, win, _k, _m = lay("outcrop", "n", stand_at=other)
        ex, ny = grid()
        held = (np.abs(ex - 5.0) < 0.25) & (np.abs(ny - 6.4) < 0.25)
        self.assertTrue((land[held] == 15.0).all())

    def test_a_walk_through_the_body_leaves_the_mouth_unlaid(self):
        wide = lambda ex, ny: (ny > 5.6) & (ny < 7.0)
        _land, _b, row, _w, _k, _m = lay("rock_face", "n", keep_at=wide)
        self.assertEqual(row.get("unlaid"), ml.UNLAID["walk"])

    def test_the_rock_cuts_and_the_hump_only_its_pocket(self):
        _l, bits, row, *_ = lay("rock_face", "w")
        self.assertGreater(row["cut_edges"], 0)
        self.assertTrue(bits.any())
        for value in ("outcrop", "fissure"):
            self.assertGreater(lay(value, "e")[2]["cut_edges"], 0, value)
        _l, bits, row, win, _k, _m = lay("hump", "e")
        self.assertTrue(bits.any(), "the knoll's pocket is cut (E13: its walls vertical, earth or rock alike)")
        j0, j1, i0, i1 = win
        ex, ny = grid()
        out, along, _run = ml.frame(PLATE, "e", ex[j0:j1, i0:i1], ny[j0:j1, i0:i1])
        cut = bits > 0
        self.assertLessEqual(float(np.abs(along[cut]).max()), ml.POCKET_HALF + ml.POCKET_RIM + 2.0, "a knoll has no cut but its pocket's")
        self.assertLessEqual(float(out[cut].max()), row["seat"][0] + ml.POCKET_DEPTH + 2.0)

    def test_the_foot_line_is_not_straight(self):
        land, _b, _r, win, _k, _m = lay("rock_face", "n")
        j0, j1, i0, i1 = win
        sub = land[j0:j1, i0:i1] - 15.0
        # the rows north of the room: the first row from the room whose land stands over 1.5 in each column across the side
        cols = [c for c in range(i1 - i0) if abs(east_cells(BOX, i0 + c) - 5.0) < 0.45]
        feet = {int(np.max(np.nonzero(sub[:, c] > 1.5)[0])) for c in cols if (sub[:, c] > 1.5).any()}
        self.assertGreaterEqual(len(feet), 2)
        # a face laid on a straight line would stand on one row; the wandering line leaves it on two or more
        runs = max(sum(1 for c in cols if (sub[:, c] > 1.5).any() and int(np.max(np.nonzero(sub[:, c] > 1.5)[0])) == f) for f in feet)
        self.assertLess(runs, len(cols))

    def test_the_same_edge_gives_the_same_land(self):
        a = lay("outcrop", "s")[0]
        b = lay("outcrop", "s")[0]
        self.assertTrue(np.array_equal(a, b))


def slope(ex, ny):
    """Land rising north from 2 over the floor at the room's north side (y 5.5), a unit every 2 units: a natural slope, no foot at the side."""
    return 17.0 + np.maximum(ny - 5.5, 0.0) * ml.CELL * 0.5


class Drop(unittest.TestCase):
    EDGES = ({"a": "200", "far": "100", "exit_a": True, "one_way_kind": "drop-or-ledge"},
             {"a": "300", "b": "400", "exit_a": False, "exit_b": True, "one_way_kind": "drop-or-ledge"},
             {"a": "400", "b": "300", "exit_a": False, "exit_b": False, "kind": "closed"},
             {"a": "500", "b": "100", "exit_a": True, "one_way_kind": "silent"})

    def row(self, bank, drops):
        mouth = {"key": "100:n|2:x", "room": "100", "side": "n", "value": "rock_face"}
        plates = {"100": PLATE, "200": {"c": [5.0, 8.5], "f": PLATE["f"] + bank, "tilt": [0.0, 0.0], "part": [16.0, 16.0]}}
        way = ["100", "200", 6.0, 0.4, PLATE["f"], PLATE["f"] + bank, False, True, [5.0, 5.0, PLATE["f"], 5.0, 8.5, PLATE["f"] + bank]]
        j = int(round((BOX["north"] + 0.5 - PLATE["c"][1]) * FINE))
        i = int(round((PLATE["c"][0] - BOX["west"] + 0.5) * FINE))
        ex, ny = grid()
        fine = slope(ex, ny).astype(np.float32)
        rows, _laid = ml.lay_all([mouth], plates, fine, BOX, np.zeros(SHAPE, bool), [("100", (i - 2, i + 2, j - 2, j + 2))], [way], drops=drops)
        return rows[0]

    def test_a_drop_is_read_from_its_source_to_its_far_end(self):
        self.assertEqual(ml.drops_of(self.EDGES), {("200", "100"), ("400", "300")})

    def test_a_second_way_between_the_two_rooms_keeps_the_pair_a_walk(self):
        second = {"a": "100", "b": "200", "exit_a": True, "exit_b": True, "dir_a": "south"}
        self.assertEqual(ml.drops_of((*self.EDGES, second)), {("400", "300")})

    def test_a_mouth_under_a_one_way_drop_from_a_bank_is_laid(self):
        row = self.row(4.5, ml.drops_of(self.EDGES))
        self.assertNotIn("unlaid", row)
        self.assertIn("seat", row)

    def test_a_way_both_ways_a_low_step_and_a_drop_out_of_the_room_stay_walks(self):
        for bank, drops in ((4.5, frozenset()), (0.5, frozenset({("200", "100")})), (4.5, frozenset({("100", "200")}))):
            self.assertEqual(self.row(bank, drops).get("unlaid"), ml.UNLAID["walk"], (bank, drops))


class Terrace(unittest.TestCase):
    def test_a_slope_over_the_floor_gets_a_notch_to_the_floor_and_holds_the_rule(self):
        for value in ml.RAISING:
            land, _bits, row, _win, _keep, m = lay(value, "n", land_at=slope)
            self.assertIn("seat", row, value)
            self.assertGreater(row["lowered_most"], 1.5, value)
            self.assertEqual(mouth_faults([m], {"100": PLATE}, land, BOX, seats_of(row)), (1, []), value)
            # the notch's floor before the seat, across the side's middle, at the room's floor
            ex, ny = grid()
            spot = (np.abs(ex - 5.0) < 0.07) & (ny > 5.5) & (ny < 5.5 + row["seat"][0] / ml.CELL)
            if spot.any():
                self.assertLess(float(np.abs(land[spot] - 15.0).max()), 0.05, value)

    def test_land_is_lowered_only_inside_the_terrace(self):
        land, _bits, row, win, _keep, _m = lay("outcrop", "n", land_at=slope)
        ex, ny = grid()
        lowered = land < slope(ex, ny) - 0.05
        out, along = (ny - 5.5) * ml.CELL, (ex - 5.0) * ml.CELL
        foot = ml.foot_of("outcrop", "1:n|2:x", PLATE, "n", 16.0)
        self.assertTrue(lowered.any())
        self.assertLessEqual(float(np.abs(along[lowered]).max()), ml.MOUTH_HALF + ml.TERRACE_WARP + 0.5)
        self.assertLessEqual(float(out[lowered].max()), foot + ml.POCKET_DEPTH + 0.5)
        self.assertGreaterEqual(float(out[lowered].min()), -(ml.MOUTH_IN * 1.15 + ml.APRON_LEN + 2.1))
        # the face behind the pocket's back stands BAND_HEIGHT over the floor across the opening
        behind = (np.abs(along) < ml.POCKET_HALF) & (out > foot + ml.POCKET_DEPTH) & (out < foot + ml.POCKET_DEPTH + ml.FACE_DEPTH - 0.5)
        self.assertTrue(behind.any())
        self.assertGreaterEqual(float(land[behind].min()) - 15.0, ml.BAND_HEIGHT - ml.TOLERANCE)

    def test_the_terrace_outline_is_irregular(self):
        """Never a box: each flank and the back wander off any straight line (no straight cell line), otherwise for another key."""
        jj, ii = np.mgrid[0:160, 0:160]
        ex, ny = ii / 64.0, -jj / 64.0                          # a quarter unit a point
        flat = np.full(ex.shape, 20.0)
        _new, psi = ml.terrace(flat, ex, ny, (1.25, -0.5), (0.0, -1.0), 15.0, 8.0, 10.0, "a")
        inside = psi > 0.0
        for edge in (lambda c: c.min(), lambda c: c.max()):
            rows = [j for j in range(160) if inside[j].any()]
            cols = np.array([edge(np.nonzero(inside[j])[0]) for j in rows], float)
            fit = np.polyval(np.polyfit(rows, cols, 1), rows)
            self.assertGreater(float(np.abs(cols - fit).max()) / 4.0, 0.3)       # units off the best straight line
        backs = [int(np.nonzero(inside[:, i])[0].min()) for i in range(160) if inside[:, i].any()]
        self.assertGreater(len(set(backs)), 2)
        _new, psi_b = ml.terrace(flat, ex, ny, (1.25, -0.5), (0.0, -1.0), 15.0, 8.0, 10.0, "b")
        self.assertFalse(np.array_equal(inside, psi_b > 0.0))

    def test_never_cut_under_a_way_or_another_rooms_floor(self):
        way = lambda ex, ny: (np.abs(ex - 5.25) < 0.07) & (ny > 5.45) & (ny < 5.65)          # a walk's corridor in the notch
        land, _b, row, win, keep, _m = lay("outcrop", "n", land_at=slope, keep_at=way)
        ex, ny = grid()
        j0, j1, i0, i1 = win
        self.assertTrue(keep.any())
        self.assertTrue(np.array_equal(land[j0:j1, i0:i1][keep], slope(ex, ny)[j0:j1, i0:i1][keep].astype(np.float32)))
        # another room's stand area beside the notch, its floor 6 over ours: never cut under it, nor steeper than CONE beside it
        other = lambda ex, ny: (np.abs(ex - 5.45) < 0.08) & (np.abs(ny - 5.62) < 0.08)
        land, _b, row, win, _k, _m = lay("outcrop", "n", land_at=slope, stand_at=other, stand_floor=21.0)
        held = other(ex, ny)
        self.assertTrue(np.array_equal(land[held], slope(ex, ny)[held].astype(np.float32)))
        cone = ml.dist_points(held, ml.CONE_REACH + 1) * ml.UNIT
        near = (cone < ml.CONE_REACH * ml.UNIT) & (land < slope(ex, ny) - 0.05)
        self.assertTrue((land[near] >= 21.0 - ml.CONE * cone[near] - ml.TOLERANCE).all())

    def test_a_terrace_cuts_fills_faces_and_aprons_on_its_own(self):
        """terrace() alone, nothing of a cave: a seat, a floor, a facing (here south-east) and a width on a slope with a hollow in it."""
        jj, ii = np.mgrid[0:64, 0:64]
        ex, ny = ii / 8.0, -jj / 8.0
        seat, facing = (4.0, -4.0), (1.0, -1.0)
        u = ((ex - seat[0]) * facing[0] + (ny - seat[1]) * facing[1]) / np.sqrt(2.0) * ml.CELL
        land = 10.0 - 0.4 * u                                   # rising behind the seat (u < 0), falling before it
        land = np.where((np.abs(u - 3.0) < 1.0), land - 6.0, land)   # a hollow in the terrace
        new, psi = ml.terrace(land, ex, ny, seat, facing, 10.0, 8.0, 6.0, "k")
        inside = psi > 0.5
        self.assertTrue(inside.any())
        self.assertLess(float(np.abs(new[inside] - 10.0).max()), 1e-6)            # cut and filled to the floor
        v = ((ex - seat[0]) * facing[1] - (ny - seat[1]) * facing[0]) / np.sqrt(2.0) * ml.CELL
        behind = (u < -0.6) & (u > -ml.FACE_DEPTH + 0.6) & (np.abs(v) <= ml.TERRACE_LEAST)
        self.assertTrue(behind.any())
        self.assertGreaterEqual(float(new[behind].min()), 10.0 + ml.FACE_LEAST - 1e-6)
        before = (u > 6.0 * 1.15 + 0.3) & (u < 6.0 * 0.85 + ml.APRON_LEN - 0.3) & (psi > -0.6)
        if before.any():
            self.assertTrue(((new[before] >= np.minimum(land[before], 10.0) - 1e-6) & (new[before] <= np.maximum(land[before], 10.0) + 1e-6)).all())
        far = np.abs(u) > 16.0
        self.assertTrue(np.array_equal(new[far], land[far]))

    def test_a_terrace_laid_first_is_kept_from_the_next_mouth(self):
        """Two rooms a cell apart, each with a mouth into the cell between: the second's rock never fills the first's notch."""
        plates = {"100": PLATE, "101": {"c": [5.0, 7.0], "f": 15.0, "tilt": [0.0, 0.0], "part": [16.0, 16.0]}}
        mouths = [{"key": "a", "room": "100", "side": "n", "value": "outcrop"}, {"key": "b", "room": "101", "side": "s", "value": "outcrop"}]
        ex, ny = grid()
        fine = flanked(np.full(SHAPE, 15.0, np.float32), 2.0)
        cores = []
        for room, plate in plates.items():
            j = int(round((BOX["north"] + 0.5 - plate["c"][1]) * FINE))
            i = int(round((plate["c"][0] - BOX["west"] + 0.5) * FINE))
            cores.append((room, (i - 2, i + 2, j - 2, j + 2)))
        ways = np.zeros(SHAPE, bool)
        ways[:, 44:48] = True                   # another portal's door's threshold across the cell between: held at its floor before
        rows, laid = ml.lay_all(mouths, plates, fine, BOX, np.zeros(SHAPE, bool), cores, [], ways=ways)
        self.assertTrue((fine[ways] == 15.0).all(), "another door's threshold is kept")
        fine = flanked(np.full(SHAPE, 15.0, np.float32), 2.0)
        rows, laid = ml.lay_all(mouths, plates, fine, BOX, np.zeros(SHAPE, bool), cores, [])
        self.assertEqual(laid, 2)
        seats = {"%s:%s" % (r["room"], vocab.names(4)[r["side"]]): r["seat"] for r in rows if "seat" in r}
        self.assertEqual(mouth_faults(mouths[:1], plates, fine, BOX, seats), (1, []))


def many_mouths(seed=11, rooms=5):
    """A rough land of rooms*rooms plates three cells apart, a mouth on two sides of each: windows that meet their neighbours'."""
    rng = np.random.default_rng(seed)
    side = rooms * 3 + 4
    box = {"west": 0, "north": side - 1}
    shape = (side * FINE, side * FINE)
    plates, cores, mouths = {}, [], []
    for a in range(rooms):
        for b in range(rooms):
            room = str(100 + a * rooms + b)
            c = [2.0 + 3 * a, 2.0 + 3 * b]
            plates[room] = {"c": c, "f": 15.0, "tilt": [0.0, 0.0], "part": [16.0, 16.0]}
            j = int(round((box["north"] + 0.5 - c[1]) * FINE))
            i = int(round((c[0] - box["west"] + 0.5) * FINE))
            cores.append((room, (i - 2, i + 2, j - 2, j + 2)))
            for letter, value in zip("nesw"[(a + b) % 2::2], ("outcrop", "rock_face")):
                mouths.append({"key": "%s:%s" % (room, letter), "room": room, "side": letter, "value": value})
    fine = (15.0 + rng.random(shape) * 4.0).astype(np.float32)
    return mouths, plates, fine, box, cores


class InOrderPass(unittest.TestCase):
    """The mouths laid on the pool (piece_runner.in_order()): the bytes of the one-by-one pass, and no mouth reads land past its boxes."""

    def lay(self, workers, check="0"):
        mouths, plates, fine, box, cores = many_mouths()
        cuts = np.zeros(fine.shape, np.uint8)
        with mock.patch.dict(os.environ, {"BAKE_PIECE_WORKERS": str(workers), "BAKE_PIECE_CHECK": check}):
            rows, laid = ml.lay_all(mouths, plates, fine, box, np.zeros(fine.shape, bool), cores, [], cuts=cuts)
        return fine.tobytes(), cuts.tobytes(), repr(rows), laid, repr(mouths)

    def test_split_equals_whole(self):
        whole = self.lay(1)
        self.assertGreater(whole[3], 8)
        self.assertEqual(self.lay(4), whole)
        self.assertEqual(self.lay(4, check="1"), whole)


class FrameFlanks(unittest.TestCase):
    """2783 W, 116709 S (MAPEDIT.850): the terrace before a mouth is level over its frame's whole width and a margin, never narrowing or
    wandering inside it, so no flank of the hill rises before the frame's edges; the check holds a seat to it."""

    def window(self, win):
        j0, j1, i0, i1 = win
        ex, ny = grid()
        return ml.frame(PLATE, "n", ex[j0:j1, i0:i1], ny[j0:j1, i0:i1])[:2]

    def test_the_flanks_before_the_frames_edges_are_level_with_the_threshold(self):
        edged = 0
        for value in ml.RAISING:
            land, _bits, row, win, _keep, m = lay(value, "n", land_at=slope)
            self.assertIn("seat", row, value)
            frames, _none = mouth_frames.frames_of([row], {})
            half = mouth_frames.half_of(next(iter(frames.values()), None)) or mouth_frames.planned_half(m)
            self.assertLessEqual(half, row["framed"] + mouth_frames.LEVELLED_SLACK, value)     # the frame is no wider than the land levelled for
            if "bare" not in next(iter(frames.values()), {}):      # a bare opening (every model proud of its face) spans the opening only
                self.assertGreater(half, ml.POCKET_HALF, value)
            out, along = self.window(win)
            j0, j1, i0, i1 = win
            over = land[j0:j1, i0:i1].astype(np.float64) - 15.0
            before = ml.flank_front(out, along, row["seat"][:2], half)
            edged += int((before & (np.abs(along - row["seat"][1]) >= ml.POCKET_HALF)).sum())
            self.assertLessEqual(float(np.abs(over[before]).max()), ml.LIP + ml.TOLERANCE, value)
            self.assertEqual(mouth_faults([m], {"100": PLATE}, land, BOX, seats_of(row), frames=frames), (1, []), value)
        self.assertGreater(edged, 0, "the frames' edges stand beside the opening")

    def test_the_fault_check_refuses_a_flank_rising_before_the_frame(self):
        land, _bits, row, win, _keep, _m = lay("outcrop", "n", land_at=slope)
        out, along = self.window(win)
        j0, j1, i0, i1 = win
        seat = row["seat"][:2]
        over = land[j0:j1, i0:i1].astype(np.float64) - 15.0
        self.assertIsNone(ml.pocket_fault(out, along, over, seat, half=3.6))
        risen = over.copy()
        spot = (np.abs(along - seat[1]) > ml.POCKET_HALF) & (np.abs(along - seat[1]) < 3.5) & (out > -1.0) & (out < seat[0])
        self.assertTrue(spot.any())
        risen[spot] = 2.0                                  # the hill's flank before the frame's edge, beside the opening
        self.assertIsNone(ml.pocket_fault(out, along, risen, seat), "the opening's own width alone does not see it")
        self.assertIn("before the frame", ml.pocket_fault(out, along, risen, seat, half=3.6))

    def test_the_pockets_body_never_stands_before_the_frame(self):
        """2783 W: the body's skirt rose 2.5 a few units inside the room across the opening; before the frame's width nothing is raised."""
        ex, ny = grid()
        flat = np.full(SHAPE, 15.0)
        new, _wall, _area = ml.pocket(flat, ex, ny, (5.0, 5.5), (0.0, -1.0), 15.0, 2.0, half=3.1, key="k")
        u, v = (5.5 - ny) * ml.CELL, (ex - 5.0) * ml.CELL
        before = (np.abs(v) < 3.1) & (u > 0.0)
        self.assertTrue(before.any())
        self.assertLessEqual(float(new[before].max()), 15.0 + 1e-6)
        self.assertGreater(float(new[(np.abs(v) >= 3.5) & (u > 0.0) & (u < 3.0)].max()), 15.5, "the body still stands beside it")

    def test_no_wander_cuts_inside_the_narrowest_half_width(self):
        ex, ny = grid()
        flat = np.full(SHAPE, 15.0)
        for key in "abcdef":
            _new, psi = ml.terrace(flat, ex, ny, (5.0, 6.0), (0.0, -1.0), 15.0, 8.0, 6.0, key, narrowest=3.4)
            u, v = (6.0 - ny) * ml.CELL, (ex - 5.0) * ml.CELL
            inside = (np.abs(v) < 3.3) & (u > 0.05) & (u < 5.95)
            self.assertTrue(inside.any())
            self.assertGreater(float(psi[inside].min()), 0.0, key)


class Rule(unittest.TestCase):
    def test_flat_land_fails_the_rule(self):
        m = {"key": "k", "room": "100", "side": "n", "value": "hump"}
        checked, faults = mouth_faults([m], {"100": PLATE}, np.full(SHAPE, 15.0, np.float32), BOX)
        self.assertEqual(checked, 1)
        self.assertEqual(len(faults), 1)

    def test_a_mouth_without_a_seat_fails_the_rule_but_by_the_hand(self):
        land, _bits, row, _win, _keep, m = lay("rock_face", "n")
        checked, faults = mouth_faults([m], {"100": PLATE}, land, BOX, {})
        self.assertEqual(len(faults), 1)
        self.assertIn("no seat", faults[0][1])
        self.assertEqual(mouth_faults([m], {"100": PLATE}, land, BOX, {}, {"100:north": "a hand pick"}), (0, []))

    def test_a_front_in_the_land_fails_the_rule(self):
        land, _bits, row, win, _keep, m = lay("outcrop", "n")
        ex, ny = grid()
        # a bump of land on the seat's line, between the side and the seat
        land[(np.abs(ex - 5.0) < 0.1) & (ny > 5.5) & (ny < 5.5 + row["seat"][0] / ml.CELL)] = 18.0
        checked, faults = mouth_faults([m], {"100": PLATE}, land, BOX, seats_of(row))
        self.assertEqual(len(faults), 1)
        self.assertIn("threshold", faults[0][1])

    def test_a_seat_short_of_the_foot_fails_the_rule(self):
        land, _bits, row, _win, _keep, m = lay("rock_face", "e")
        checked, faults = mouth_faults([m], {"100": PLATE}, land, BOX, {"100:east": [row["seat"][0] - 4.0, 0.0]})
        self.assertEqual(len(faults), 1)
        self.assertIn("wall", faults[0][1])

    def test_the_seat_is_the_pockets_front(self):
        """E13: the seat is the front of the pocket the inset fills, nothing searched: the pocket's floor at the door's floor, its walls and
        the face behind it BAND_HEIGHT over it, the threshold before it clear over the opening's whole width (8320's mound off the middle
        line is a fault)."""
        for value in ml.RAISING:
            land, _bits, row, win, _keep, m = lay(value, "n", land_at=slope)
            seat = row["seat"][0]
            foot = ml.foot_of(value, m["key"], PLATE, "n", 16.0)
            if value in ml.ROCK:        # E21: where rock already stands within FOOT_MID behind the foot, the pocket is cut into it
                self.assertTrue(foot - 0.01 <= seat <= foot + ml.FOOT_MID + 0.01, (value, seat, foot))
            else:
                self.assertAlmostEqual(seat, foot, 2, value)
            j0, j1, i0, i1 = win
            ex, ny = grid()
            out, along, _run = ml.frame(PLATE, "n", ex[j0:j1, i0:i1], ny[j0:j1, i0:i1])
            over = land[j0:j1, i0:i1].astype(np.float64) - 15.0
            self.assertIsNone(ml.pocket_fault(out, along, over, seat), value)
            inside = last_row(out, along, seat)
            self.assertTrue(inside.any() and float(np.abs(over[inside]).max()) <= ml.TOLERANCE, value)
            mound = over.copy()
            off = (np.abs(along - 1.0) < 0.6) & (out > 0.0) & (out < seat)
            if off.any():
                mound[off] = 2.5                           # a mound off the middle line, before the front
                self.assertIn("threshold", ml.pocket_fault(out, along, mound, seat), value)
            low = over.copy()
            low[(np.abs(along) < ml.POCKET_HALF) & (out >= seat + ml.POCKET_DEPTH)] = 2.0
            self.assertIn("back wall", ml.pocket_fault(out, along, low, seat), value)

    def test_pocket_alone_cuts_its_floor_and_raises_its_walls(self):
        """pocket() on flat land: the floor inside and over the threshold, BAND_HEIGHT round its three walls, cut where they meet."""
        jj, ii = np.mgrid[0:64, 0:64]
        ex, ny = ii / 8.0 + 0.0625, -jj / 8.0 - 0.0625
        flat = np.full(ex.shape, 12.0)
        new, wall, area = ml.pocket(flat, ex, ny, (4.0, -4.0), (0.0, -1.0), 10.0, 3.0)
        u, v = -(ny + 4.0) * ml.CELL, (ex - 4.0) * ml.CELL
        inside = (np.abs(v) < ml.POCKET_HALF) & (u <= 2.0 - ml.POCKET_DEPTH) & (u > -ml.POCKET_DEPTH)     # its last row (last_row())
        self.assertTrue(inside.any() and (new[inside] == 10.0).all())
        self.assertTrue((new[(np.abs(v) < ml.POCKET_HALF) & (u > 0.0) & (u <= 3.0)] == 10.0).all())
        back = (np.abs(v) < ml.POCKET_HALF) & (u <= -ml.POCKET_DEPTH) & (u > -ml.POCKET_DEPTH - ml.FACE_DEPTH)
        self.assertTrue(back.any() and (new[back] >= 10.0 + ml.BAND_HEIGHT).all())
        walls = (wall > 0.0) & (np.abs(v) <= ml.POCKET_HALF + ml.POCKET_RIM) & (u > -ml.POCKET_DEPTH - ml.FACE_DEPTH)
        self.assertTrue((new[walls] >= 10.0 + ml.BAND_HEIGHT - 0.01).all(), "the walls stand the opening's height")
        # E21 rule 3: the walls are cut into a body raised round them, never a box standing alone: the land a unit and more beyond the
        # walls' box (either side and behind it) is raised too, and the body eases out with no straight edge (no ledge at its rim)
        beyond = ((np.abs(v) > ml.POCKET_HALF + ml.POCKET_RIM) & (np.abs(v) < ml.POCKET_HALF + ml.POCKET_RIM + 1.5) & (u < 0.0)
                  & (u > -ml.POCKET_DEPTH)) | ((np.abs(v) < ml.POCKET_HALF) & (u < -ml.POCKET_DEPTH - ml.FACE_DEPTH)
                                                & (u > -ml.POCKET_DEPTH - ml.FACE_DEPTH - 1.5))
        self.assertTrue(beyond.any() and (new[beyond] > 12.0 + 1.0).all(), "a body round the walls")
        self.assertTrue(area[walls].all() and area[beyond].all())
        up, down = ml.rim_steps(new, area)
        self.assertLessEqual(up, ml.rim_most("outcrop")[0], "the body eases into the land round it")
        bits, edges = ml.cut_bits((wall,), new, np.zeros(new.shape, bool))
        self.assertGreater(edges, 0)

    def test_no_point_the_pockets_body_raises_stands_over_all_but_one_neighbour(self):
        jj, ii = np.mgrid[0:64, 0:64]
        ex, ny = ii / 8.0 + 0.0625, -jj / 8.0 - 0.0625
        u, v = -(ny + 4.0) * ml.CELL, (ex - 4.0) * ml.CELL
        cut = ((np.abs(v) < ml.POCKET_HALF) & (u <= 3.0) & (u > -ml.POCKET_DEPTH))
        for drop in (1.0, 3.0, 5.0):
            for key in ("k", "5706:w", "b"):
                land = np.full(ex.shape, 10.0 - drop)
                new, _wall, area = ml.pocket(land, ex, ny, (4.0, -4.0), (0.0, -1.0), 10.0, 3.0, key=key)
                pad = np.pad(new, 1, mode="edge")
                second = np.sort(np.stack([pad[:-2, 1:-1], pad[2:, 1:-1], pad[1:-1, :-2], pad[1:-1, 2:]]), axis=0)[2]
                raised = area & (new > land + 0.05) & ~cut
                self.assertTrue(raised.any())
                self.assertLessEqual(float((new - second)[raised].max()), needles.NEEDLE + 1e-6, f"drop {drop}, key {key}")

    def test_a_room_off_the_land_is_not_checked(self):
        m = {"key": "k", "room": "7", "side": "n", "value": "hump"}
        self.assertEqual(mouth_faults([m], {"100": PLATE}, np.full(SHAPE, 15.0, np.float32), BOX), (0, []))


class Hand(unittest.TestCase):
    def test_the_hand_file_only_falls_and_says_why(self):
        from bake.tools.verify import MOUTHS_HAND_MOST, PROJECT, mouths_excepted
        rows = mouths_excepted(PROJECT)
        self.assertLessEqual(len(rows), MOUTHS_HAND_MOST)
        for named, why in rows.items():
            self.assertRegex(named, r"^\d+:(north|south|east|west)$")
            self.assertTrue(str(why).strip(), named)


class Bank(unittest.TestCase):
    """A water room (floor 15 = the water's level) whose pool ends 4 units inside its side, the shore rising steeply before the mouth."""

    @staticmethod
    def shore(letter):
        def land_at(ex, ny):
            out = {"e": (ex - 5.0) * 16.0 - 8.0, "w": -(ex - 5.0) * 16.0 - 8.0, "n": (ny - 5.0) * 16.0 - 8.0, "s": -(ny - 5.0) * 16.0 - 8.0}[letter]
            return np.where(out < -4.0, 14.0, 15.0 + np.clip(out + 4.0, 0.0, 6.0) * 1.2)
        return land_at

    def lay_bank(self, letter):
        m = {"key": "1:%s|2:x" % letter, "room": "100", "side": letter, "value": ml.BANK}
        win = ml.window_of(PLATE, letter, BOX, ml.BANK_IN / ml.CELL)
        j0, j1, i0, i1 = win
        ex, ny = grid()
        land = self.shore(letter)(ex, ny).astype(np.float32)
        h = land[j0:j1, i0:i1]
        wet = h < 15.0 - 0.05
        new, _bits, row, footprint = ml.lay_bank(m, PLATE, h, win, BOX, wet.copy(), [], wet)
        out, along, _run = ml.frame(PLATE, letter, ex[j0:j1, i0:i1], ny[j0:j1, i0:i1])
        return h, new, row, footprint, wet, out, along

    def test_a_bank_mouth_is_seated_at_the_shore_on_a_terrace_at_the_waters_level(self):
        for letter in "nesw":
            h, new, row, footprint, wet, out, along = self.lay_bank(letter)
            self.assertIn("seat", row, (letter, row))
            seat = row["seat"][0]
            self.assertAlmostEqual(seat, row["shore"] + ml.BANK_BACK, 2, (letter, row))
            self.assertLess(seat, 0.0, "the shore lies inside the room: so does the seat (%s, %s)" % (letter, row))
            band = np.abs(along) < ml.POCKET_HALF
            before = band & (out >= row["shore"]) & (out <= seat + ml.POCKET_DEPTH - 0.01)
            self.assertTrue((np.abs(new[before] - 15.0) < 0.05).all(), "the terrace and pocket at the water's level (%s)" % letter)
            self.assertIsNone(ml.pocket_fault(out, along, np.where(wet, 0.0, new - 15.0), seat), letter)
            self.assertTrue((new[wet] == h[wet]).all(), "the water is never touched (%s)" % letter)
            self.assertTrue(footprint.any())

    def test_a_crawl_ways_bank_is_framed_and_levelled_as_a_bank(self):
        """11152 S (a culvert's way, so `crawl`): its frame is a bank's (its row carries no `crawl`, frames_of()), so the land before that
        frame's whole width is level: planned at the crawl's width, the pocket's body rose 4.6 beside it and --verify refused it."""
        letter = "n"
        m = {"key": "1:%s|2:x" % letter, "room": "100", "side": letter, "value": ml.BANK, "crawl": True}
        win = ml.window_of(PLATE, letter, BOX, ml.BANK_IN / ml.CELL)
        j0, j1, i0, i1 = win
        ex, ny = grid()
        land = self.shore(letter)(ex, ny).astype(np.float32)
        h = land[j0:j1, i0:i1]
        wet = h < 15.0 - 0.05
        new, _bits, row, _footprint = ml.lay_bank(m, PLATE, h, win, BOX, wet.copy(), [], wet)
        self.assertIn("seat", row, row)
        frames, _none = mouth_frames.frames_of([row], {})
        half = mouth_frames.half_of(next(iter(frames.values()), None))
        self.assertGreater(half, mouth_frames.planned_half(m), "the bank's frame is wider than a crawl's")
        whole = land.copy()
        whole[j0:j1, i0:i1] = new
        self.assertEqual(mouth_faults([m], {"100": PLATE}, whole, BOX, seats_of(row), frames=frames), (1, []))

    def test_a_bank_whose_pocket_does_not_hold_lays_nothing(self):
        """11152 S (bake0101b): its back wall stood on kept ground, lower than an opening: a body 4.6 high was left on the flat bank
        with no seat in it."""
        m = {"key": "1:e|2:x", "room": "100", "side": "e", "value": ml.BANK}
        win = ml.window_of(PLATE, "e", BOX, ml.BANK_IN / ml.CELL)
        j0, j1, i0, i1 = win
        ex, ny = grid()
        h = self.shore("e")(ex, ny).astype(np.float32)[j0:j1, i0:i1]
        wet = h < 15.0 - 0.05
        out, along, _run = ml.frame(PLATE, "e", ex[j0:j1, i0:i1], ny[j0:j1, i0:i1])
        _h, _new, seated, _footprint, _wet, _out, _along = self.lay_bank("e")
        behind = ml.regions(out, along, seated["seat"])[2] | ml.regions(out, along, seated["seat"])[3]
        new, bits, row, footprint = ml.lay_bank(m, PLATE, h, win, BOX, wet | behind, [], wet)
        self.assertEqual(row.get("unlaid"), ml.UNLAID["loose"], row)
        self.assertTrue(new is None and bits is None and footprint is None)
        self.assertFalse({"seat", "unseated"} & set(row), row)

    def test_no_water_before_it_no_seat(self):
        win = ml.window_of(PLATE, "e", BOX, ml.BANK_IN / ml.CELL)
        j0, j1, i0, i1 = win
        flat = np.full((j1 - j0, i1 - i0), 15.0, np.float32)
        dry = np.zeros(flat.shape, bool)
        new, _bits, row, _footprint = ml.lay_bank({"key": "k", "room": "100", "side": "e", "value": ml.BANK}, PLATE, flat, win, BOX, dry, [], dry)
        self.assertIsNone(new)
        self.assertNotIn("seat", row)


class UpBank(unittest.TestCase):
    """FIX.645: a way up out of a river into a cave (mouth_water.up_banks(): its bank side and sill) is a bank mouth of the land stage: its
    pocket cut into the bank at the sill where the bank stands a face over it, else nothing laid (the game's rock at the water)."""
    SILL = 1.5
    WATER = dict(PLATE, water=15.0)

    @staticmethod
    def land(letter, high):
        """A pool ending 4 units inside the side, then a bank rising to `high` over the water within 4 units."""
        def land_at(ex, ny):
            out = {"e": (ex - 5.0) * 16.0 - 8.0, "w": -(ex - 5.0) * 16.0 - 8.0, "n": (ny - 5.0) * 16.0 - 8.0, "s": -(ny - 5.0) * 16.0 - 8.0}[letter]
            return np.where(out < -4.0, 14.0, 15.0 + np.clip((out + 4.0) / 4.0, 0.0, 1.0) * high)
        return land_at

    def lay_up(self, letter, high):
        sites = {"sites": {"space:x": [{"entrances": [{"side": "u", "room": "100", "bank": letter, "sill": self.SILL}]}]}}
        mouths = ml.up_bank_mouths(sites)
        ex, ny = grid()
        fine = self.land(letter, high)(ex, ny).astype(np.float32)
        before = fine.copy()
        wet = fine < 15.0 - 0.05
        rows, laid = ml.lay_all(mouths, {"100": self.WATER}, fine, BOX, wet, [], [])
        return mouths, rows, laid, fine, before, wet

    def test_the_ways_up_out_of_a_river_are_bank_mouths_at_their_sill(self):
        mouths = ml.up_bank_mouths({"sites": {"s": [{"entrances": [{"side": "u", "room": "7", "bank": "e", "sill": 1.53}, {"side": "n", "room": "8"}]}]}})
        self.assertEqual([(m["key"], m["room"], m["side"], m["value"], m["sill"]) for m in mouths], [("7:up", "7", "e", ml.BANK, 1.53)])
        self.assertEqual(ml.mouth_floor(mouths[0], PLATE), 15.0 + 1.53)
        self.assertEqual(ml.up_bank_mouths(None), [])

    def test_a_cliff_bank_holds_the_mouth_cut_at_the_sill(self):
        for letter in "nesw":
            mouths, rows, laid, fine, before, wet = self.lay_up(letter, 9.0)
            self.assertEqual(laid, 1, (letter, rows))
            row = rows[0]
            self.assertIn("seat", row, (letter, row))
            self.assertTrue((fine[wet] == before[wet]).all(), "the water is never touched (%s)" % letter)
            seats = seats_of(row)
            self.assertEqual(mouth_faults(mouths, {"100": self.WATER}, fine, BOX, seats), (1, []), "its pocket holds at the sill's floor")
            win = ml.window_of(PLATE, letter, BOX, ml.BANK_IN / ml.CELL)
            j0, j1, i0, i1 = win
            ex, ny = grid()
            out, along, _run = ml.frame(PLATE, letter, ex[j0:j1, i0:i1], ny[j0:j1, i0:i1])
            seat = row["seat"][0]
            inside = (np.abs(along) < ml.POCKET_HALF) & (out >= seat - ml.MOUTH_IN) & (out < seat + ml.POCKET_DEPTH) & ~wet[j0:j1, i0:i1]
            self.assertTrue(inside.any())
            self.assertLess(float(np.abs(fine[j0:j1, i0:i1][inside] - (15.0 + self.SILL)).max()), ml.LIP + ml.TOLERANCE,
                            "the threshold and the pocket at the sill over the water, not at the waterline (%s)" % letter)
            self.assertEqual(ml.checked_mouths(mouths, {"seats": seats}), mouths)

    def test_a_low_bank_lays_nothing_and_is_no_mouth_of_the_check(self):
        mouths, rows, laid, fine, before, _wet = self.lay_up("e", 2.0)
        self.assertEqual(laid, 0)
        self.assertEqual(rows[0].get("skipped"), ml.UP_LOW, rows[0])
        self.assertNotIn("unlaid", rows[0], "never in the census of mouths with nothing laid: the rock at the water is its drawing")
        self.assertTrue((fine == before).all(), "nothing laid")
        self.assertEqual(ml.checked_mouths(mouths, {"seats": {}}), [], "an unseated way up is no mouth of the land's check")

    def test_a_torn_bank_pocket_lays_nothing_and_is_no_unlaid_way(self):
        # FIX.871: lay_bank()'s tear exit (its rim steps past rim_most()) returns no land and an `unlaid` row; a way up out of a river is all
        # or nothing: the rock at the water (`skipped`), never a way in the census of unlaid mouths
        from unittest import mock
        with mock.patch.object(ml, "rim_most", lambda *a, **k: (-1.0, -1.0)):
            mouths, rows, laid, fine, before, _wet = self.lay_up("e", 9.0)
        self.assertEqual(laid, 0)
        self.assertEqual(rows[0].get("skipped"), ml.UP_LOOSE, rows[0])
        self.assertNotIn("unlaid", rows[0])
        self.assertNotIn("seat", rows[0])
        self.assertTrue((fine == before).all(), "nothing laid")


class Band(unittest.TestCase):
    def test_pocket_rear_beside_a_kept_path(self):
        out, along = np.meshgrid([1.0, 3.0, 5.0, 7.0], [-4.0, -2.0, 0.0, 2.0, 4.0])
        heights = np.tile([0.0, 4.6, 4.5, 0.0], (5, 1))
        heights[2, 2] = -0.9
        held = out >= 5.0
        for direction in range(4):
            o, a, h, k = [np.rot90(arr, direction) for arr in (out, along, heights, held)]
            bits = np.full(o.shape, 2 if direction % 2 == 0 else 1, np.uint8)
            old = bits.copy()
            ml.band_back(bits, h, k, k, o, a, (2.0, 0.0))
            bit = 1 if direction % 2 == 0 else 2
            changed = (bits & bit) != 0
            self.assertEqual(int(changed.sum()), 3)
            self.assertTrue(np.all(np.abs(a[changed]) <= 2.0))
            self.assertTrue(np.all((bits & old) == old))
            raster = old * (65 if bit == 1 else 21)
            original = raster.copy()
            ml.merge_cuts(raster, bits & ~old)
            np.testing.assert_array_equal(raster & original, original)
            shift = ml.land_codecs.q_shift(bit)
            for row, col in zip(*np.nonzero(changed)):
                frac = ml.land_codecs.cut_crossing(int(raster[row, col]), shift)
                start = o[row, col]
                end = o[row + int(bit == 2), col + int(bit == 1)]
                self.assertAlmostEqual(start + (end - start) * frac, 4.125)
            if direction == 0:
                x = np.array([0.425, 0.75, 1.0])
                y = np.zeros_like(x)
                heights_at = ml.land_codecs.split_heights(
                    4.6 - 5.5 * x, [np.full_like(x, v) for v in (4.6, -0.9, 4.6, 4.5)],
                    *[np.full(3, value, dtype=np.uint8) for value in (bits[2, 1], bits[2, 2], bits[3, 1])], x, y)
                np.testing.assert_allclose(heights_at, [4.6, -0.9, -0.9])
            self.assertEqual(float(heights[2, 2]), -0.9)
            isolated = k & (a == 0)
            bits = old.copy()
            ml.band_back(bits, h, k, isolated, o, a, (2.0, 0.0))
            np.testing.assert_array_equal(bits, old)
            for mask in (np.ones_like(k), np.zeros_like(k)):
                bits = old.copy()
                ml.band_back(bits, h, mask, mask, o, a, (2.0, 0.0))
                np.testing.assert_array_equal(bits, old)


    def test_band_cuts_stop_at_the_taper_on_a_slope(self):
        step = 16.0 / FINE
        out, along = np.meshgrid(np.arange(0.0, 8.0, step), np.arange(-16.0, 17.0, step))
        lift, phi = ml.shape("rock_face", "20712:e", out, along, 16.0, band=True)
        bits, edges = ml.cut_bits((phi,), out + lift, np.zeros(out.shape, bool))
        self.assertGreater(edges, 0)
        self.assertFalse(np.any(bits[np.abs(along) >= 8.0 + ml.BAND_END]))
        self.assertEqual(list(np.flatnonzero(bits[along[:, 0] == 0.0] & 1)), [0, 2])

    def test_band_cuts_at_front_and_back(self):
        out = np.array([ml.BAND_FOOT - 0.1, ml.BAND_FOOT + 0.1, ml.BAND_DEPTH - 0.1, ml.BAND_DEPTH + 0.1])
        lift, phi = ml.shape("rock_face", "20712:e", out, np.zeros_like(out), 16.0, band=True)
        np.testing.assert_array_equal(np.sign(phi), [-1, 1, 1, -1])
        np.testing.assert_array_equal(lift > 0, [False, True, True, False])

    """E12: the cell beyond the mouth holds another room (101, its plate in it): a lip on the side line, never the neighbour's land."""
    NEIGHBOUR = {"c": [5.0, 6.0], "f": 16.5, "tilt": [0.0, 0.0], "part": [16.0, 16.0]}

    def lay_all(self, value, over=1.5):
        plates = {"100": PLATE, "101": dict(self.NEIGHBOUR, f=15.0 + over)}
        ex, ny = grid()
        fine = np.where(ny > 5.5, 15.0 + over, 15.0).astype(np.float32)
        cores = []
        for room, plate in plates.items():
            j = int(round((BOX["north"] + 0.5 - plate["c"][1]) * FINE))
            i = int(round((plate["c"][0] - BOX["west"] + 0.5) * FINE))
            cores.append((room, (i - 2, i + 2, j - 2, j + 2)))
        before = fine.copy()
        m = {"key": "1:n|2:x", "room": "100", "side": "n", "value": value}
        rows, laid = ml.lay_all([m], plates, fine, BOX, np.zeros(SHAPE, bool), cores, [])
        return before, fine, rows[0], m, plates, cores

    def test_the_lip_lies_on_the_side_line_and_holds_the_rule(self):
        ex, ny = grid()
        out, along = (ny - 5.5) * ml.CELL, (ex - 5.0) * ml.CELL
        for value in ml.RAISING + (ml.BANK,):
            before, land, row, m, plates, cores = self.lay_all(value)
            self.assertTrue(row.get("band"), (value, row))
            self.assertIn("seat", row, (value, row))
            if value in ml.RAISING:
                self.assertEqual(mouth_faults([m], plates, land, BOX, seats_of(row)), (1, []), value)
            raised = land > before + 0.05
            self.assertTrue(raised.any(), value)
            # the lip in the side's band, and behind it only the body its pocket is cut into (E21 rule 3)
            self.assertLessEqual(float(out[raised].max()), ml.POCKET_DEPTH + ml.FACE_DEPTH + 6.0, "the lip stays by the side's band (%s)" % value)
            skirt = ml.BODY_SKIRT_EARTH if value in ("hump", ml.BANK) else ml.BODY_SKIRT
            body = (ml.POCKET_HALF + ml.POCKET_RIM) * ml.BODY_SPREAD * (1.0 + skirt) / (1.0 - ml.BODY_WARP)
            self.assertLessEqual(float(np.abs(along[raised]).max()), max(8.0 + ml.BAND_END, body) + 0.5, value)
            self.assertEqual(row["moved_others"], 0, value)
            c0, c1, d0, d1 = cores[1][1]
            self.assertTrue(np.array_equal(land[d0:d1, c0:c1], before[d0:d1, c0:c1]), "the neighbour's stand is never moved (%s)" % value)
            self.assertTrue(row["footprint"], value)

    def test_a_neighbour_standing_high_is_left_as_it_is(self):
        """The neighbour's land already stands RISE over the floor (the step between the rooms): nothing is raised on it; the terrace
        before it seats the mouth."""
        ex, ny = grid()
        before, land, row, m, plates, _cores = self.lay_all("rock_face", over=6.0)
        self.assertTrue(row.get("band"))
        self.assertFalse(((land > before + 0.05) & (ny > 5.5) & (before - 15.0 >= ml.RISE)).any())
        self.assertEqual(mouth_faults([m], plates, land, BOX, seats_of(row)), (1, []))

    def test_a_walk_across_the_band_is_kept(self):
        win = ml.window_of(PLATE, "n", BOX)
        j0, j1, i0, i1 = win
        ex, ny = grid()
        h = np.where(ny > 5.5, 16.5, 15.0).astype(np.float32)[j0:j1, i0:i1]
        walk = (np.abs(ex[j0:j1, i0:i1] - 5.3) < 0.07) & (ny[j0:j1, i0:i1] > 5.4) & (ny[j0:j1, i0:i1] < 6.0)
        new, _bits, row, _fp = ml.lay({"key": "k", "room": "100", "side": "n", "value": "outcrop"}, PLATE, h, win, BOX, walk, [], walk, band=True)
        self.assertNotIn("skipped", row)
        self.assertTrue(np.array_equal(new[walk], h[walk]))

    def test_the_footprint_holds_the_closed_side_between_the_rooms(self):
        """mouth_seats.json `laid` (write_seats) read back (laid_of), and the side bake's hold (side_small.under_mouth())."""
        import json
        import tempfile
        from bake.side_pieces import side_small
        _b, _land, row, _m, _plates, _cores = self.lay_all("rock_face")
        with tempfile.TemporaryDirectory() as tmp:
            class World:
                def dump(self, name, doc, end="", **options):
                    with open(os.path.join(tmp, name), "w") as handle:
                        handle.write(json.dumps(doc, **options) + end)
            ml.write_seats(World(), [row])
            with open(os.path.join(tmp, ml.SEATS)) as handle:
                doc = json.load(handle)
            self.assertEqual((doc["band"], doc["moved_others"]), (["100:north"], 0))
            laid = ml.laid_of(os.path.join(tmp, ml.SEATS))
        self.assertIn(("100", "n"), laid)
        line = ((4.5 * ml.CELL, 5.5 * ml.CELL), (5.5 * ml.CELL, 5.5 * ml.CELL))
        closed = {"kind": "closed", "a": "100", "b": "101"}
        self.assertTrue(side_small.under_mouth(closed, laid, line, BOX["west"], BOX["north"]))
        self.assertFalse(side_small.under_mouth(dict(closed, kind="opening"), laid, line, BOX["west"], BOX["north"]), "a way is never held")
        self.assertTrue(side_small.under_mouth({"kind": "closed", "a": "101", "b": ""}, laid, line, BOX["west"], BOX["north"]),
                        "the neighbour's own one-sided closed side on the mouth's line is held too")
        self.assertTrue(side_small.under_mouth({"kind": "drawn", "key": "100:north|"}, laid, None, BOX["west"], BOX["north"]),
                        "the mouth's own way's face is the mouth's (no rocks, no heap across the opening)")
        self.assertFalse(side_small.under_mouth({"kind": "drawn", "key": "100:east|"}, laid, None, BOX["west"], BOX["north"]))
        west = ((4.5 * ml.CELL, 4.5 * ml.CELL), (4.5 * ml.CELL, 5.5 * ml.CELL))
        self.assertFalse(side_small.under_mouth(dict(closed, b="99"), laid, west, BOX["west"], BOX["north"]), "another side of the room")

    def test_a_neighbour_higher_gives_way_in_the_band(self):
        """E14: a neighbour standing 10 over the cave's floor, its stand area a few units past the side: its cone would refuse the cut
        before the pocket and cap the lip; inside the sides' band it does not apply, outside it nothing of its land moves."""
        for value in ml.RAISING:
            before, land, row, m, plates, cores = self.lay_all(value, over=10.0)
            if row.get("unlaid") == ml.UNLAID["tear"]:      # E21: a step over the value's face height is the mouth's own cliff
                self.assertGreater(row["rim"][1], ml.rim_most(value, True)[1], (value, row))
                continue
            self.assertIn("seat", row, (value, row))
            self.assertEqual(mouth_faults([m], plates, land, BOX, seats_of(row)), (1, []), value)
            self.assertEqual(row["moved_others"], 0, value)

    def test_the_band_zone_replaces_the_neighbours_cone_only(self):
        ex, ny = grid()
        out, along = (ny - 5.5) * ml.CELL, (ex - 5.0) * ml.CELL
        neighbour = (np.abs(along) < 4.0) & (out > 6.0) & (out < 12.0)
        own = (np.abs(along) < 4.0) & (out < -4.0) & (out > -12.0)
        zone = ml.band_zone(out, along, 16.0)
        _any, least, most = ml.cones(SHAPE, [(neighbour, 21.0), (own, 15.0, True)], zone, 15.0)
        _any, least0, most0 = ml.cones(SHAPE, [(neighbour, 21.0), (own, 15.0, True)])
        inside = (zone >= 1.0) & (np.abs(along) < 4.0)
        self.assertTrue(inside.any())
        self.assertTrue((least[inside] <= 15.0 + 1e-6).all(), "never refused a cut to the cave's floor in the band")
        self.assertTrue((most[inside] <= 15.0 + ml.BAND_HEIGHT + 1e-6).all())
        outside = zone == 0.0
        self.assertTrue(np.array_equal(least[outside], least0[outside]) and np.array_equal(most[outside], most0[outside]))
        alone = ml.cones(SHAPE, [(own, 15.0, True)], zone, 15.0)[2]
        self.assertTrue((alone >= ml.cones(SHAPE, [(own, 15.0, True)])[2]).all(), "the own room's cone only ever widens")

    def test_an_empty_cell_beyond_is_no_band(self):
        self.assertFalse(ml.taken_beyond({"room": "100", "side": "n"}, PLATE, {"100": PLATE}))
        self.assertTrue(ml.taken_beyond({"room": "100", "side": "n"}, PLATE, {"100": PLATE, "101": self.NEIGHBOUR}))
        bridge = dict(self.NEIGHBOUR, kind="bridge")
        self.assertFalse(ml.taken_beyond({"room": "100", "side": "n"}, PLATE, {"100": PLATE, "101": bridge}), "a bridge's deck is no room")

    def test_the_cell_beyond_is_found_by_the_rooms_rectangles_not_their_moved_points(self):
        # two rooms clipped at their shared side: each plate's point moved 5/16 cell away from the other (120965 N and 120962, FIX.531)
        own = dict(PLATE, c=[5.0, 4.6875], middle=[5.0, 5.0])
        north = dict(PLATE, c=[5.0, 6.3125], middle=[5.0, 6.0])
        self.assertEqual("101", ml.beyond_of({"room": "100", "side": "n"}, own, {"100": own, "101": north}))
        self.assertEqual("100", ml.beyond_of({"room": "101", "side": "s"}, north, {"100": own, "101": north}))
        self.assertIsNone(ml.beyond_of({"room": "100", "side": "s"}, own, {"100": own, "101": north}))


class Floor(unittest.TestCase):
    """E15: a mouth's level patch is cut to the door's floor (the plate's `f`), never the plate's tilted floor at the side."""

    def test_a_slight_tilt_cuts_to_the_doors_floor(self):
        plate = dict(PLATE, tilt=[0.0, 0.05])                  # the side 0.4 over the floor: under LIP
        self.assertFalse(ml.tilted(plate, "n"))
        m = {"key": "1:n|2:x", "room": "100", "side": "n", "value": "outcrop"}
        win = ml.window_of(plate, "n", BOX)
        j0, j1, i0, i1 = win
        ex, ny = grid()
        h = slope(ex, ny).astype(np.float32)[j0:j1, i0:i1]
        new, _bits, row, _fp = ml.lay(m, plate, h, win, BOX, np.zeros(h.shape, bool), [])
        out, along, _run = ml.frame(plate, "n", ex[j0:j1, i0:i1], ny[j0:j1, i0:i1])
        inside = last_row(out, along, row["seat"][0])
        self.assertTrue(inside.any() and float(np.abs(new[inside] - 15.0).max()) < 0.05, "the pocket at f, not at the tilted side's 15.4")

    def test_a_steep_tilt_gets_no_pit_and_is_counted(self):
        """The plate's side 3.2 under the door's floor (8762 E): the patch is a fill at the door's floor, never a pit cut to the side's
        level; the mouth is seated and counted (`tilted`)."""
        plate = dict(PLATE, tilt=[0.0, -0.4])
        self.assertTrue(ml.tilted(plate, "n"))
        m = {"key": "1:n|2:x", "room": "100", "side": "n", "value": "rock_face"}
        ex, ny = grid()
        fine = flanked(np.where(ny > 5.5, 11.8, 15.0), 7.2)
        rows, _laid = ml.lay_all([m], {"100": plate}, fine, BOX, np.zeros(SHAPE, bool), [], [])
        self.assertTrue(rows[0].get("tilted"))
        self.assertIn("seat", rows[0])
        out, along = (ny - 5.5) * ml.CELL, (ex - 5.0) * ml.CELL
        before_door = (np.abs(along) < ml.POCKET_HALF) & (out > -ml.MOUTH_IN) & (out < rows[0]["seat"][0] + ml.POCKET_DEPTH)
        self.assertTrue((np.abs(fine[before_door] - 15.0) < 0.05).all(), "the threshold and pocket at the door's floor, no hollow")
        docs = {}

        class World:
            def dump(self, name, doc, **_options):
                docs[name] = doc
        ml.write_seats(World(), rows)
        self.assertEqual(docs[ml.SEATS]["tilted"], ["100:north"])
        self.assertEqual(mouth_faults([m], {"100": plate}, fine, BOX, {"100:north": rows[0]["seat"]}), (1, []))


def core_rows(plate, out_from, out_to):
    """A stand area (c0, c1, d0, d1) of four points across the middle of a north side, from `out_from` to `out_to` units past it."""
    ex, ny = grid()
    out = (ny - plate["c"][1]) * ml.CELL - plate["part"][1] / 2.0
    along = (ex - plate["c"][0]) * ml.CELL
    jj, ii = np.nonzero((out >= out_from) & (out <= out_to) & (np.abs(along) < 4.0))
    return (int(ii.min()), int(ii.max()) + 1, int(jj.min()), int(jj.max()) + 1)


class Clashes(unittest.TestCase):
    """E20: a pocket on land that is another's (water, a walk, a stand area, an earlier mouth): one rule a class; what cannot be cut is
    counted with its reason (UNLAID), never failed and never hidden."""
    NEIGHBOUR = {"c": [5.0, 6.0], "f": 16.5, "tilt": [0.0, 0.0], "part": [16.0, 16.0]}

    def frame(self):
        ex, ny = grid()
        return ex, ny, (ny - 5.5) * ml.CELL, (ex - 5.0) * ml.CELL

    def test_a_water_rooms_mouth_is_where_its_water_meets_the_face(self):
        """A water room (its plate's `water`) whose water runs on past its side up a channel: the threshold is the water, nothing under
        it moves, the pocket seats up the channel where its walls stand dry (18518 N, 116953 W)."""
        ex, ny, out, along = self.frame()
        plate = dict(PLATE, water=15.0)
        channel = (np.abs(along) < 2.5) & (out < 8.0)
        wet = (out < 0.0) | channel
        fine = np.where(wet, 14.0, 15.0).astype(np.float32)
        before = fine.copy()
        m = {"key": "100:north|7:south", "room": "100", "side": "n", "value": "rock_face"}
        rows, _laid = ml.lay_all([m], {"100": plate}, fine, BOX, wet, [], [])
        self.assertIn("seat", rows[0], rows[0])
        self.assertGreater(rows[0]["seat"][0], 4.0, "up the water, not in it")
        self.assertTrue(np.array_equal(fine[wet], before[wet]), "nothing cut or raised under water")
        self.assertEqual(mouth_faults([m], {"100": plate}, fine, BOX, seats_of(rows[0])), (1, []))

    def test_a_dry_rooms_pocket_is_never_cut_across_water(self):
        ex, ny, out, along = self.frame()
        wet = (out > 0.0) & (out < 4.0)
        fine = np.where(wet, 14.0, 15.0).astype(np.float32)
        before = fine.copy()
        m = {"key": "100:north|7:south", "room": "100", "side": "n", "value": "outcrop"}
        rows, laid = ml.lay_all([m], {"100": PLATE}, fine, BOX, wet, [], [])
        self.assertEqual((rows[0].get("unlaid"), laid), (ml.UNLAID["water"], 0))
        self.assertTrue(np.array_equal(fine, before), "nothing laid")

    def test_a_way_under_the_land_is_unlaid_and_stands_no_model(self):
        """A mouth whose room has no plate on the land (11091 under Watery Cave's lake, a cave's room under the land): nothing is laid and it
        is `unlaid` (the game stands no model over it on the land: a plain way of its side), never skipped unnamed."""
        ex, ny, out, along = self.frame()
        fine = np.full(ex.shape, 15.0, np.float32)
        before = fine.copy()
        m = {"key": "100:north|7:south", "room": "100", "side": "n", "value": "rock_face"}
        rows, laid = ml.lay_all([m], {}, fine, BOX, np.zeros(fine.shape, bool), [], [])
        self.assertEqual((rows[0].get("unlaid"), laid, "skipped" in rows[0]), (ml.UNLAID["land"], 0, False))
        self.assertTrue(np.array_equal(fine, before), "nothing laid")

    def walk(self, a, b):
        """A corridor row (corridors.bin) from the room's middle north through its side and on 12 units."""
        return [a, b, 2.0, 0.0, 15.0, 15.0, False, False, [5.0, 5.0, 15.0, 5.0, 6.25, 15.0]]

    def test_the_own_ways_walk_is_the_approach_another_walk_a_clash(self):
        ex, ny, out, along = self.frame()
        m = {"key": "100:north|7:south", "room": "100", "side": "n", "value": "outcrop"}
        fine = flanked(np.full(SHAPE, 15.0, np.float32))
        rows, _laid = ml.lay_all([m], {"100": PLATE}, fine, BOX, np.zeros(SHAPE, bool), [], [self.walk("7", "100")])
        self.assertIn("seat", rows[0], "the mouth's own walk never holds its pocket")
        self.assertEqual(mouth_faults([m], {"100": PLATE}, fine, BOX, seats_of(rows[0])), (1, []))
        fine = np.full(SHAPE, 15.0, np.float32)
        rows, laid = ml.lay_all([m], {"100": PLATE}, fine, BOX, np.zeros(SHAPE, bool), [], [self.walk("100", "8")])
        self.assertEqual((rows[0].get("unlaid"), laid), (ml.UNLAID["walk"], 0), "another walk across the whole band")

    def test_an_earlier_mouths_ground_makes_the_pocket_slide_along_the_side(self):
        win = ml.window_of(PLATE, "n", BOX)
        j0, j1, i0, i1 = win
        ex, ny, out, along = (a[j0:j1, i0:i1] for a in self.frame())
        h = np.full(out.shape, 15.0, np.float32)
        m = {"key": "100:north|7:south", "room": "100", "side": "n", "value": "rock_face"}
        notch = (along > 0.0) & (along < 2.0) & (out > -2.0) & (out < 8.0)     # one line of points beside the middle
        new, _bits, row, _fp = ml.lay(m, PLATE, h, win, BOX, notch, [], np.zeros(h.shape, bool), parts={"mouth": notch})
        self.assertIn("seat", row, row)
        self.assertNotEqual(row["seat"][1], 0.0)
        self.assertLessEqual(abs(row["seat"][1]), 8.0 - ml.POCKET_HALF - ml.POCKET_RIM)
        self.assertTrue(np.array_equal(new[notch], h[notch]), "the earlier notch is kept")
        self.assertIsNone(ml.pocket_fault(out, along, new - 15.0, row["seat"]))
        whole = (out > -2.0) & (out < 8.0)
        _new, _bits, row, _fp = ml.lay(m, PLATE, h, win, BOX, whole, [], np.zeros(h.shape, bool), parts={"mouth": whole})
        self.assertEqual(row.get("unlaid"), ml.UNLAID["mouth"])

    def band(self, over, out_from, crawl=False):
        plates = {"100": PLATE, "101": dict(self.NEIGHBOUR, f=15.0 + over)}
        ex, ny, out, along = self.frame()
        fine = np.where(out > 0.0, 15.0 + over, 15.0).astype(np.float32)
        before = fine.copy()
        cores = [("101", core_rows(PLATE, out_from, 12.0))]
        m = {"key": "100:north|7:south", "room": "100", "side": "n", "value": "rock_face", "crawl": crawl}
        rows, _laid = ml.lay_all([m], plates, fine, BOX, np.zeros(SHAPE, bool), cores, [])
        return rows[0], m, plates, fine, before, cores

    def test_a_neighbours_high_step_is_the_pockets_back_wall(self):
        """The neighbour's stand area begins at the first point past the line and stands 6 over: the pocket's front slides back into the own cell,
        its back wall the step as it stands (`step` in the seat), nothing of the neighbour moved (4957 E)."""
        row, m, plates, fine, before, cores = self.band(6.0, 0.0)
        self.assertIn("seat", row, row)
        self.assertLess(row["seat"][0], 0.0)
        self.assertGreaterEqual(row["seat"][0], -ml.SLIDE_BACK)
        self.assertEqual(len(row["seat"]), 3)
        self.assertGreaterEqual(row["seat"][2], ml.INSET_HEIGHT)
        self.assertEqual(row["moved_others"], 0)
        c0, c1, d0, d1 = cores[0][1]
        self.assertTrue(np.array_equal(fine[d0:d1, c0:c1], before[d0:d1, c0:c1]))
        self.assertEqual(mouth_faults([m], plates, fine, BOX, seats_of(row)), (1, []))

    def test_two_stand_areas_meeting_at_the_line_leave_the_mouth_unlaid(self):
        row, _m, _plates, fine, before, _cores = self.band(1.0, -2.0)
        self.assertEqual(row.get("unlaid"), ml.UNLAID["stand"])
        self.assertTrue(np.array_equal(fine, before))

    def test_a_crawl_opening_seats_under_a_low_step(self):
        """A culvert or burrow (the site's entrance kind, CRAWL_KINDS; the user, 2026-11-12: Under the Dike 4957 E): its pocket's walls only
        CRAWL_TOP high, so a neighbour's step of 2.3 at the line is its back wall where a door-sized mouth stays unlaid; verify asks the same."""
        row, m, plates, fine, before, cores = self.band(2.3, 0.0, crawl=True)
        self.assertIn("seat", row, row)
        self.assertTrue(row.get("crawl"))
        self.assertEqual(row["moved_others"], 0)
        c0, c1, d0, d1 = cores[0][1]
        self.assertTrue(np.array_equal(fine[d0:d1, c0:c1], before[d0:d1, c0:c1]))
        self.assertEqual(mouth_faults([m], plates, fine, BOX, seats_of(row), crawl={m["key"]}), (1, []))
        self.assertEqual(len(mouth_faults([m], plates, fine, BOX, seats_of(row))[1]), 1, "a door-sized check fails it")
        door = self.band(2.3, 0.0)[0]      # a door-sized one: its pocket, ending at its plate, fits before the line in its own cell (E20)
        self.assertLessEqual(door["seat"][0] + ml.POCKET_DEPTH, 0.0, door)

    def test_crawl_ways_are_the_sites_culverts_and_burrows(self):
        sites = {"sites": {"space:a": [{"entrances": [{"way": "1:east|2:west", "kind": "culvert"}, {"way": "3:north|4:south", "kind": "burrow"},
                                                    {"way": "5:north|6:south", "kind": "cave_mouth", "size": "narrow"}]}]}}
        self.assertEqual(ml.crawl_ways(sites), {"1:east|2:west", "3:north|4:south"})
        self.assertEqual(ml.crawl_ways(None), set())

    def test_the_own_stand_area_never_holds_its_own_threshold(self):
        """The room's own stand area reaches its side 1.3 over its floor (8490 N): the threshold is cut to the door's floor, counted
        `tilted`, and the own room is no other room (moved_others 0)."""
        ex, ny, out, along = self.frame()
        fine = flanked(np.where((out > -4.0) & (out <= 0.0), 16.3, 15.0))
        cores = [("100", core_rows(PLATE, -8.0, 0.0))]
        m = {"key": "100:north|7:south", "room": "100", "side": "n", "value": "rock_face"}
        rows, _laid = ml.lay_all([m], {"100": PLATE}, fine, BOX, np.zeros(SHAPE, bool), cores, [])
        self.assertIn("seat", rows[0], rows[0])
        self.assertTrue(rows[0].get("tilted"))
        self.assertEqual(rows[0]["moved_others"], 0)
        self.assertEqual(mouth_faults([m], {"100": PLATE}, fine, BOX, seats_of(rows[0])), (1, []))

    def test_no_bar_is_left_between_the_opening_and_where_the_room_stands(self):
        """The room's own cliff face stands across the way in, past the threshold and before the stand area (111644 N): it is cut over the
        opening's width, the land beside it stays, and a bar on ground the mouth may not touch is counted."""
        _ex, _ny, out, along = self.frame()
        bar = (out > -6.0) & (out < -4.0)
        fine = flanked(np.where(bar, 20.0, 15.0))
        cores = [("100", core_rows(PLATE, -11.0, -7.0))]
        way = bar & (np.abs(along) < ml.POCKET_HALF)
        m = {"key": "100:north|7:south", "room": "100", "side": "n", "value": "rock_face"}
        for ways, left in ((None, False), (way, True)):
            land = fine.copy()
            rows, _laid = ml.lay_all([dict(m)], {"100": PLATE}, land, BOX, np.zeros(SHAPE, bool), cores, [], ways=ways)
            self.assertIn("seat", rows[0], rows[0])
            self.assertEqual(float(land[way].max()) > 15.0 + ml.LIP, left)
            self.assertEqual("barred" in rows[0], left)
            aside = bar & (np.abs(along) > ml.MOUTH_HALF + ml.TERRACE_WARP + 1.0)
            self.assertTrue(np.array_equal(land[aside], fine[aside]))

    def test_a_bar_deep_in_the_room_is_cut_and_never_costs_the_opening(self):
        """However deep the room stands and however high the bar, the window holds the whole way in: the bar goes and the opening stays;
        where half of it may not be touched the opening is laid as without the rule and the bar counted; a water room's way in is its water."""
        _ex, _ny, out, along = self.frame()
        dry = dict(PLATE, c=[5.0, 4.75])
        for value, depth, high in (("rock_face", 9.0, 7.0), ("outcrop", 9.0, 7.0), ("hump", 9.0, 5.0), ("rock_face", 11.0, 7.0)):
            bar = (out > 1.0 - depth) & (out < 3.0 - depth)
            fine = flanked(np.where(bar, 15.0 + high, 15.0))
            cores = [("100", core_rows(PLATE, -depth - 4.0, -depth))]
            m = {"key": "100:north|7:south", "room": "100", "side": "n", "value": value}
            way = bar & (np.abs(along) < ml.POCKET_HALF)
            for ways, plate in ((None, dry), (bar & (along > 0.0), dry), (None, dict(dry, water=15.0))):
                land = fine.copy()
                rows, _laid = ml.lay_all([dict(m)], {"100": plate}, land, BOX, np.zeros(SHAPE, bool), cores, [], ways=ways)
                said = (value, depth, ways is None, plate.get("water"), rows[0])
                if plate is dry:
                    self.assertIn("seat", rows[0], said)
                    self.assertEqual("barred" in rows[0], ways is not None, said)
                if ways is None:
                    self.assertEqual(float(land[way].max()) > 15.0 + ml.LIP, plate is not dry, said)

    def test_the_room_across_the_own_way_is_no_stand_area_here(self):
        """A room across the mouth's own way with a stand area in the own cell at the side (an instance once plated there: 4962 in 4957):
        it never holds the pocket; another room's there does."""
        cores = [("7", core_rows(PLATE, -4.0, 0.0))]           # the last points before the side
        for key, held in (("100:north|7:south", False), ("100:north|9:south", True)):
            m = {"key": key, "room": "100", "side": "n", "value": "rock_face"}
            fine = flanked(np.full(SHAPE, 15.0, np.float32))
            rows, _laid = ml.lay_all([m], {"100": PLATE}, fine, BOX, np.zeros(SHAPE, bool), cores, [])
            self.assertEqual("seat" not in rows[0], held, (key, rows[0]))

    def test_a_step_as_the_back_wall_asks_the_openings_height(self):
        ex, ny, out, along = self.frame()
        flat = np.full(SHAPE, 15.0)
        new, _wall, _area = ml.pocket(flat, ex, ny, (5.0, 5.5), (0.0, -1.0), 15.0, 2.0, top=ml.INSET_HEIGHT + 0.2)
        self.assertIn("back wall", ml.pocket_fault(out, along, new - 15.0, 0.0))
        self.assertIsNone(ml.pocket_fault(out, along, new - 15.0, [0.0, 0.0], ml.INSET_HEIGHT + 0.2))

    def test_the_seats_tried_nearest_first(self):
        seats = ml.seats_to_try(3.0, 16.0)
        self.assertEqual(seats[0], [3.0, 0.0])
        self.assertTrue(all(o >= -ml.SLIDE_BACK and abs(a) <= 8.0 - ml.POCKET_HALF - ml.POCKET_RIM for o, a in seats))
        self.assertEqual([abs(a) for _o, a in seats], sorted(abs(a) for _o, a in seats))
        self.assertGreater(max(o for o, _a in ml.seats_to_try(3.0, 16.0, water=True)), 3.0, "a water room's goes up its water")
        self.assertEqual(max(o for o, _a in seats), 3.0)

    def test_the_census_says_why(self):
        docs = {}

        class World:
            def dump(self, name, doc, **_options):
                docs[name] = doc
        ml.write_seats(World(), [{"room": "100", "side": "n", "unlaid": ml.UNLAID["walk"]}, {"room": "101", "side": "e", "seat": [0.0, 2.0, 4.3]}])
        self.assertEqual(docs[ml.SEATS]["unlaid"], {"100:north": ml.UNLAID["walk"]})
        self.assertEqual(docs[ml.SEATS]["seats"], {"101:east": [0.0, 2.0, 4.3]})

    def test_verify_counts_the_unlaid_by_reason(self):
        """bake/tools/verify.py verify_mouth_land(): an unlaid mouth is no fault; each reason its own ratchet; a reason not in UNLAID is red."""
        import gzip
        import json
        import tempfile
        from bake.tools import verify
        edge = {"key": "100:north|7:south", "a": "100", "b": "7", "dir_a": "north", "dir_b": "south", "way_kind": "portal",
                "portal": {"face": "a", "mouth": "rock_face"}}
        for why, red in ((ml.UNLAID["walk"], set()), ("the moon", {"mouth_unlaid_unnamed"})):
            with tempfile.TemporaryDirectory() as tmp:
                with gzip.open(os.path.join(tmp, "edges.json.gz"), "wt") as handle:
                    json.dump({"edges": [edge]}, handle)
                for name, doc in (("surface.json", {"plates": {"100": PLATE}}), (ml.SEATS, {"seats": {}, "unlaid": {"100:north": why},
                                                                                            "moved_others": 0, "tilted": []})):
                    with open(os.path.join(tmp, name), "w") as handle:
                        json.dump(doc, handle)
                failed = set()

                def expect(ok, _message, check=None, count=None):
                    if not ok:
                        failed.add(check)
                expect.count = lambda check, value, message: (verify.count_bands.check(check, value, message)[0] == "fail"
                                                              and failed.add(check))
                verify.verify_mouth_land(tmp, np.full(SHAPE, 15.0, np.float32), {"surface": {"document": "surface.json"}, "box": BOX}, expect)
            self.assertEqual(failed, red, why)

    def test_no_room_of_an_instance_stands_on_the_land(self):
        """E8/E20: a space shown as an instance (display `portal`) has no realised room (found.json's bake: no plate and no stand area on the
        land; 4962 Under the Dike once had both inside 4957's cell)."""
        import json
        with open(os.path.join(ROOT, "data", "overlays", "found.json")) as handle:
            bake = json.load(handle)["bake"]
        realised = bake.get("realised") or {}
        drawn = sorted(r for k, s in (bake.get("spaces") or {}).items() if s.get("display") == "portal" for r in s.get("rooms", [])
                       if r in realised)
        self.assertEqual(drawn, [])


class WaterMouths(unittest.TestCase):
    """bake/water/mouth_water.py (the user, 2026-11-16: "Make sure we draw them still, even if the water is 'dangerously close'"): a water room's
    mouth is seated however close the water while land stands behind its side, the highest bank first, never under the water; open water
    all round, a way behind a waterfall or out of a room under the water stays unlaid."""
    PLATE = dict(PLATE, water=15.0)

    def land(self, open_only=False):
        """A strip of water 3 units past the north side and a channel 2 units each side of its middle on to 20: the seats nearest the
        middle all have water in a wall; the bank stands 6 over the water east of the channel, 2 over it west of it."""
        ex, ny = grid()
        out, along = (ny - 5.5) * ml.CELL, (ex - 5.0) * ml.CELL
        wet = (out < 3.0) | ((np.abs(along) < 2.0) & (out < 20.0)) | open_only
        fine = np.where(wet, 14.0, np.where(along > 0.0, 21.0, 17.0)).astype(np.float32)
        return fine, wet, out

    def lay(self, open_only=False, **extra):
        fine, wet, out = self.land(open_only)
        before = fine.copy()
        m = dict({"key": "100:north|7:south", "room": "100", "side": "n", "value": "outcrop", "ground": "water"}, **extra)
        rows, laid = ml.lay_all([m], {"100": self.PLATE}, fine, BOX, wet, [], [])
        return rows[0], laid, fine, before, wet, m

    def test_water_before_the_side_with_a_bank_behind_is_laid_into_the_highest_bank(self):
        row, laid, fine, before, wet, m = self.lay()
        self.assertEqual(laid, 1, row)
        o, a = row["seat"][:2]
        self.assertGreater(a, 2.0 + ml.POCKET_HALF, "beside the channel, in the higher bank east of it: %s" % row["seat"])
        w = self.win()
        over, parts = before.astype(np.float64)[w] - 15.0, {"water": wet[w]}
        clear = [s for s in ml.seats_to_try(3.4, 16.0, True) if not ml.blocked(*self.frame(), s, over, parts, True)[0]]
        self.assertEqual(clear, [], "every seat tried before the rule has water in a wall")
        self.assertTrue(np.array_equal(fine[wet], before[wet]), "nothing cut or raised under water")
        self.assertEqual(mouth_faults([m], {"100": self.PLATE}, fine, BOX, seats_of(row)), (1, []))
        ex, ny = grid()
        out, along = (ny - 5.5) * ml.CELL, (ex - 5.0) * ml.CELL
        pocket = last_row(out, along, o, a)        # its last row dry at the floor, or the water up to its face (the sill at the surface)
        self.assertGreaterEqual(float(np.where(wet, 15.0, fine)[pocket].min()), 15.0 - ml.TOLERANCE, "the sill never under the water")

    def win(self):
        j0, j1, i0, i1 = ml.window_of(self.PLATE, "n", BOX)
        return slice(j0, j1), slice(i0, i1)

    def frame(self):
        ex, ny = grid()
        w = self.win()
        return (ny[w] - 5.5) * ml.CELL, (ex[w] - 5.0) * ml.CELL

    def test_no_bank_seat_under_a_bridges_deck(self):
        from bake.water import mouth_water
        fine, wet, _out = self.land()
        out, along = self.frame()
        w = self.win()
        over = fine.astype(np.float64)[w] - 15.0
        free = mouth_water.bank_seats(out, along, over, 16.0, [], ml.regions, ml.POCKET_HALF, ml.WATER_REACH)
        self.assertTrue(free)
        decked = mouth_water.bank_seats(out, along, over, 16.0, [], ml.regions, ml.POCKET_HALF, ml.WATER_REACH, out > -1.0)
        self.assertEqual(decked, [], "a deck over the side's cell: no bank seat (the waterline rock as before)")

    def test_open_water_all_round_stays_unlaid(self):
        row, laid, fine, before, _wet, _m = self.lay(open_only=True)
        self.assertEqual((row.get("unlaid"), laid), (ml.UNLAID["water"], 0))
        self.assertTrue(np.array_equal(fine, before), "nothing laid")

    def test_a_waterfall_side_or_a_room_under_the_water_stays_unlaid(self):
        for extra, why in (({"falls": True}, "falls"), ({"ground": "underwater"}, "under")):
            row, laid, fine, before, _wet, _m = self.lay(**extra)
            self.assertEqual((row.get("unlaid"), laid), (ml.UNLAID[why], 0), extra)
            self.assertTrue(np.array_equal(fine, before), "nothing laid (%s)" % extra)

    def test_a_dry_rooms_seats_are_as_before(self):
        self.assertEqual(ml.seats_to_try(3.0, 16.0)[0], [3.0, 0.0])
        fine, wet, _out = self.land()
        m = {"key": "100:north|7:south", "room": "100", "side": "n", "value": "outcrop", "ground": "land"}
        rows, laid = ml.lay_all([m], {"100": PLATE}, fine, BOX, wet, [], [])
        self.assertEqual((rows[0].get("unlaid"), laid), (ml.UNLAID["water"], 0), "a dry room's pocket is never cut across water")

    def test_a_dry_rooms_water_far_under_its_floor_is_a_dip_not_the_rock_at_the_water(self):
        ex, ny = grid()
        out = (ny - 5.5) * ml.CELL
        wet = out < 3.0
        fine = np.where(wet, 5.0, np.where(out < 8.0, 6.0, 17.0)).astype(np.float32)
        m = {"key": "100:north|7:south", "room": "100", "side": "n", "value": "outcrop", "ground": "land"}
        rows, laid = ml.lay_all([m], {"100": PLATE}, fine, BOX, wet, [], [], level=np.where(wet, 5.0, np.nan))
        self.assertEqual(laid, 0)
        self.assertEqual(rows[0].get("unlaid"), ml.UNLAID["dip"], "a valley's water 9 under the path is no bank at its floor (8466 N)")

    def test_a_dry_rooms_water_far_under_its_floor_beside_a_steep_bank_is_a_dip(self):
        ex, ny = grid()
        out = (ny - 5.5) * ml.CELL
        wet = out < 3.0
        fine = np.where(wet, 5.0, np.where(out < 4.6, 15.0, 17.0)).astype(np.float32)
        m = {"key": "100:north|7:south", "room": "100", "side": "n", "value": "outcrop", "ground": "land"}
        rows, laid = ml.lay_all([m], {"100": PLATE}, fine, BOX, wet, [], [], level=np.where(wet, 5.0, np.nan))
        self.assertEqual(laid, 0)
        self.assertEqual(rows[0].get("unlaid"), ml.UNLAID["dip"], "a valley's water under the path, its steep bank at the floor (8466 N)")

    def test_a_dry_rooms_water_at_its_floor_stays_the_rock_at_the_water(self):
        ex, ny = grid()
        out = (ny - 5.5) * ml.CELL
        wet = out < 3.0
        fine = np.where(wet, 14.8, 15.0).astype(np.float32)
        m = {"key": "100:north|7:south", "room": "100", "side": "n", "value": "outcrop", "ground": "land"}
        rows, _laid = ml.lay_all([m], {"100": PLATE}, fine, BOX, wet, [], [], level=np.where(wet, 14.8, np.nan))
        self.assertNotEqual(rows[0].get("unlaid"), ml.UNLAID["dip"], "water at the floor is the rock at the water's bank")

    def test_a_dry_hollow_under_the_waters_level_does_not_make_a_dip(self):
        ex, ny = grid()
        out = (ny - 5.5) * ml.CELL
        wet = out < 3.0
        fine = np.where(wet, 10.0, np.where(out < 4.0, 6.0, 15.0)).astype(np.float32)
        m = {"key": "100:north|7:south", "room": "100", "side": "n", "value": "outcrop", "ground": "land"}
        rows, _laid = ml.lay_all([m], {"100": PLATE}, fine, BOX, wet, [], [], level=np.where(wet, 14.8, np.nan))
        self.assertNotEqual(rows[0].get("unlaid"), ml.UNLAID["dip"], "the reach's level at the floor, a hollow beside it lower")

    def test_the_falls_sides_are_read_from_the_overlays_by_server_id(self):
        import json
        import tempfile
        from bake.water import mouth_water
        with tempfile.TemporaryDirectory() as root:
            os.makedirs(os.path.join(root, "data", "overlays"))
            with open(os.path.join(root, mouth_water.OVERLAYS[1]), "w") as handle:
                json.dump({"rooms": {"mume:77": {"waterfall": {"side": "west"}}, "mume:78": {"waterfall": {"side": "up"}}}}, handle)
            self.assertEqual(mouth_water.falls_sides(root, {"16444": "77", "5": "78", "6": "79"}), {"16444": "w"})


class HillBehindThePlate(unittest.TestCase):
    """MAPEDIT.887 (2718 W: "behind the entrance plate, there is still like a huge dip in the cliff"), MAPEDIT.892 (11011 S: "a cul-de-sack
    behind it"), FIX.531 (120965: "by making the wall flat"): nothing is cut behind what closes the opening. The plate stands PLATE
    behind the seat (PortalIcon.INSET_DARK 0.6 behind the inset's front, CaveMouth.SEAT_FRONT 0.2 before the seat); the pocket ends
    POCKET_DEPTH behind the seat, one crossing step of the cuts (0.25) behind the plate. The assertion, for a bare opening, a sunk one,
    a crawl and a framed rock face on made-up land: every point of the land at or past the pocket's back line within the opening's
    half width stands at least the plate's top over the floor (less TOLERANCE), or as high as it stood before where it stood lower
    (the hill's own land); and the cut between the last floor row and the back row crosses within half a crossing step of that line
    (the drawn face stands at the plate: only a sliver under CUT_SLACK open behind it)."""

    PLATE_AT = 0.6 - 0.2
    CUT_SLACK = 2.0 / 8.0

    def kinds(self):
        hill = lambda ex, ny: 15.0 + np.clip((ny - 5.5) * ml.CELL - 1.0, 0.0, 12.0) * 0.6      # a hillside from a unit past the side
        flat_then = lambda ex, ny: np.where(ny > 5.5 + 12.0 / ml.CELL, 15.0 + (ny - 5.5 - 12.0 / ml.CELL) * 4.0, 15.0)
        # (name, mouth, land, the plate's top over the floor, the opening's half width)
        return [("bare", {"value": "outcrop"}, hill, 3.3, ml.POCKET_HALF),
                ("framed", {"value": "rock_face"}, hill, 3.3, ml.POCKET_HALF),
                ("crawl", {"value": "hump", "crawl": True}, hill, 1.8, ml.POCKET_HALF),     # (its 0.9 holds no row: the pocket's)
                ("open", {"value": "hump", "look": {}}, flat_then, 2.4, 2.5)]

    def test_the_hill_behind_the_plate_is_whole(self):
        from bake.shared import land_codecs as lc
        from bake.planes import mouth_sunk as ms
        for name, extra, land_at, top, half in self.kinds():
            m = dict({"key": "1:n|2:x", "room": "100", "side": "n"}, **extra)
            win = ml.window_of(PLATE, "n", BOX)
            j0, j1, i0, i1 = win
            ex, ny = grid()
            h = land_at(ex, ny).astype(np.float32)[j0:j1, i0:i1]
            stands = [(np.hypot(ex[j0:j1, i0:i1] - 5.0, ny[j0:j1, i0:i1] - 5.0) < 0.3, 15.0)]
            new, bits, row, _fp = ml.lay(m, PLATE, h, win, BOX, np.zeros(h.shape, bool), stands)
            self.assertIn("seat", row, (name, row))
            self.assertEqual(bool(row.get("bare")), name == "open", (name, row))
            if name == "open":
                half = ms.HALF
            out, along, _run = ml.frame(PLATE, "n", ex[j0:j1, i0:i1], ny[j0:j1, i0:i1])
            seat, at = row["seat"][0], row["seat"][1]
            across = np.abs(along - at) < half
            line = seat + self.PLATE_AT + self.CUT_SLACK         # the plate and a crossing step of the cuts: the pocket's back line
            behind = across & (out >= line)
            need = np.minimum(15.0 + top - ml.TOLERANCE, h.astype(np.float64))
            self.assertTrue(behind.any() and (new[behind] >= need[behind] - 1e-4).all(),
                            (name, [(float(o), float(z)) for o, z in zip(out[behind & (new < need)], new[behind & (new < need)], strict=True)]))
            back_row = across & (out >= line) & (out < line + 2.0)
            for j, i in zip(*np.nonzero(back_row), strict=True):
                b = int(bits[j, i])
                self.assertTrue(b & lc.CUT_SOUTH, (name, float(out[j, i]), float(along[j, i])))
                drawn = float(out[j, i]) - (((b >> lc.SOUTH_Q_SHIFT) & 7) + 0.5) / lc.Q_STEPS * 2.0
                self.assertLessEqual(abs(drawn - line), self.CUT_SLACK / 2.0 + 1e-6, (name, drawn, seat))


class Graded(unittest.TestCase):
    """bake/planes/mouth_choice.py (the user, 2026-11-16: "Keep the rules, add the graded choice for E21"): among the seats that keep E21, the
    first well inside rim_most() is laid at once, a near-limit one only where none is, then a hand's shallower seats, then unlaid. The
    rim steps each seat would make are set here by seat (mouth_rim() stood in for), the rest is lay() on flat land."""

    def run_with(self, steps, hand=None):
        """lay() on flat land at 15, mouth_rim() giving `steps(seat)` (up, down) for the seat being tried: (row, the seats tried)."""
        from unittest import mock
        seen = []
        real = ml.blocked

        def spy(out, along, seat, *rest):
            seen.append([float(seat[0]), float(seat[1])])
            return real(out, along, seat, *rest)
        win = ml.window_of(PLATE, "n", BOX)
        j0, j1, i0, i1 = win
        ex, ny = grid()
        flat = np.full((j1 - j0, i1 - i0), 15.0, np.float32)
        stands = [(np.hypot(ex[j0:j1, i0:i1] - 5.0, ny[j0:j1, i0:i1] - 5.0) < 0.3, 15.0)]
        m = dict({"key": "1:n|2:x", "room": "100", "side": "n", "value": "fissure"}, **({"hand": hand} if hand else {}))
        with mock.patch.object(ml, "blocked", spy), mock.patch.object(ml, "mouth_rim", lambda *a, **k: steps(seen[-1])):
            _new, _bits, row, _fp = ml.lay(m, PLATE, flat, win, BOX, np.zeros(flat.shape, bool), stands)
        return row, seen

    def test_a_seat_well_inside_the_range_wins_over_a_near_limit_one(self):
        up_most, down_most = ml.rim_most("fissure")
        _row, seen = self.run_with(lambda seat: (1.0, 1.0))
        near = seen[0]
        row, _seen = self.run_with(lambda seat: (up_most - 0.05, 1.0) if seat == near else (2.0, 2.0))
        self.assertNotEqual(row["seat"][:2], near, "the near-limit first seat waits for one well inside")
        alone, _seen = self.run_with(lambda seat: (up_most - 0.05, 1.0) if seat == near else (99.0, 0.0))
        self.assertEqual(alone["seat"][:2], near, "a near-limit seat is laid where no seat is well inside")
        first, _seen = self.run_with(lambda seat: (1.0, 1.0))
        self.assertEqual(first["seat"][:2], near, "a first seat well inside keeps its place")

    def test_then_a_hands_shallower_seat_then_unlaid(self):
        hand = {"along": 0.0, "depth": 4.0, "inside": True, "width": 3.6}
        deepest = [-HAND_DEEPEST, 0.0]
        shallower = [h for h in ml.hand_seats(hand) if h[0] > deepest[0]]
        row, _seen = self.run_with(lambda seat: (1.0, 1.0) if seat in shallower else (99.0, 99.0), hand)
        self.assertTrue(row.get("hand"), row)
        self.assertGreater(row["seat"][0], deepest[0], "a shallower pocket than the hand's depth: %s" % row)
        none, _seen = self.run_with(lambda seat: (99.0, 99.0), hand)
        self.assertEqual(none.get("unlaid"), ml.UNLAID["tear"], none)

    def test_rim_margin_reads_the_share_left(self):
        from bake.planes import mouth_choice
        self.assertAlmostEqual(mouth_choice.rim_margin(0.0, 0.0, 5.0, 10.0), 1.0)
        self.assertAlmostEqual(mouth_choice.rim_margin(4.0, 1.0, 5.0, 10.0), 0.2)
        self.assertLess(mouth_choice.rim_margin(5.0, 9.9, 5.0, 10.0), ml.RIM_EASE)


class Choice(unittest.TestCase):
    def test_mouths_of_takes_raising_portal_ways_once_per_side(self):
        def edge(face, value, kind="portal", d="west"):
            return {"key": face + value, "a": "1", "b": "2", "dir_a": "east", "dir_b": d, "way_kind": kind,
                    "portal": {"face": face, "mouth": value}}
        got = ml.mouths_of([edge("b", "rock_face"), edge("b", "hump"), edge("a", "hole"), edge("a", "bank"), edge("a", ""),
                            edge("b", "outcrop", kind="open"), edge("a", "fissure")])
        self.assertEqual([(m["room"], m["side"], m["value"]) for m in got], [("2", "w", "rock_face"), ("1", "e", "fissure")])
        seated = ml.mouths_of([edge("b", "rock_face"), edge("a", "bank"), edge("a", "hole")], ml.SEATED)
        self.assertEqual([m["value"] for m in seated], ["rock_face", "bank"], "the land stage also seats the bank mouths")


class Held(unittest.TestCase):
    """The passes after the mouths' land (the join's: banks, pits, side land, decks) leave its footprint as laid (mouth_land.Held), and
    --verify holds the final land's check to the check as laid (`faults_laid`)."""

    def folder(self, tmp, laid, faults_laid=None):
        import json
        doc = {"seats": {}, "unlaid": {}, "moved_others": 0, "tilted": [], "laid": laid}
        if faults_laid is not None:
            doc["faults_laid"] = faults_laid
        with open(os.path.join(tmp, ml.SEATS), "w") as handle:
            json.dump(doc, handle)

    def test_a_later_pass_is_put_back_on_the_footprint_only(self):
        import tempfile
        with tempfile.TemporaryDirectory() as tmp:
            self.folder(tmp, {"100:north": "10:20-30 11:20-30"})
            fine = np.full(SHAPE, 15.0, np.float32)
            guard = ml.Held(tmp, fine)
            fine[5:15, 15:35] += 3.0                 # a bank pass raises the land over the pocket and round it
            # the footprint (20 points) and the points at its rim (E21: 2 x 10 along it, 2 x 2 at its ends) are put back
            self.assertEqual(guard.hold(fine, "banks"), 44)
            self.assertTrue((fine[9:13, 20:30] == 15.0).all() and (fine[10:12, 19] == 15.0).all())
            self.assertTrue((fine[5:9, 15:35] == 18.0).all())   # off the footprint and its rim the pass stands
            self.assertEqual(guard.hold(fine, "pits"), 0)
            self.assertEqual(guard.restored, {"banks": 44})
            roof = np.full(SHAPE, np.inf)
            roof[10, 20:25] = 14.5                   # a deck over part of it: the footprint held at its clearance
            guard.roof(roof)
            fine[10:12, 20:30] = 0.0
            guard.hold(fine, "decks")
            self.assertTrue((fine[10, 20:25] == 14.5).all() and (fine[10, 25:30] == 15.0).all())

    def test_a_mouth_under_a_bridge_is_roofed_by_the_deck(self):
        """116953 W: the pocket's walls under a bridge's deck stand to its underside (the decks' clearance never undoes them)."""
        from bake.water import bridges_under as bu
        deck = {"kind": "bridge", "c": [5.0, 6.0], "f": 19.5, "along": "x"}
        roof = ml.deck_roof({"7": deck}, BOX, SHAPE)
        low = float(bu._under_top(19.5))
        self.assertTrue(np.isfinite(roof).any() and np.nanmin(roof) == low)
        self.assertTrue(np.isinf(roof[90, 90]))
        land = np.full(SHAPE, 19.4)                  # a wall the deck's clearance would let down
        laid = ml.under_roof(land, roof)
        self.assertTrue((laid[np.isfinite(roof)] == low).all())
        self.assertTrue((laid[np.isinf(roof)] == 19.4).all())
        self.assertTrue((ml.under_roof(land, roof, np.zeros(SHAPE, bool)) == land).all(), "another's land is never let down")
        self.assertTrue(ml.roofed(laid, roof, 15.0)[np.isfinite(roof)].all())
        self.assertFalse(ml.roofed(laid, roof, low - 1.0).any(), "a deck lower than the opening roofs nothing")
        # a wall at the deck's underside, under the needed height, holds; the same wall off a deck does not
        land, _bits, row, _win, _keep, _m = lay("rock_face", "n")
        seat = row["seat"]
        j0, j1, i0, i1 = ml.window_of(PLATE, "n", BOX, ml.BANK_IN / ml.CELL)
        jj, ii = np.mgrid[j0:j1, i0:i1]
        out, along, _run = ml.frame(PLATE, "n", east_cells(BOX, ii), north_cells(BOX, jj))
        over = land[j0:j1, i0:i1].astype(np.float64) - 15.0
        low_wall = np.where(over > 2.0, 3.0, over)
        self.assertIsNotNone(ml.pocket_fault(out, along, low_wall, seat))
        self.assertIsNone(ml.pocket_fault(out, along, low_wall, seat, roof=low_wall > 2.0))

    def test_verify_holds_the_final_check_to_the_check_as_laid(self):
        import gzip
        import json
        import tempfile
        from bake.tools import verify
        edge = {"key": "100:north|7:south", "a": "100", "b": "7", "dir_a": "north", "dir_b": "south", "way_kind": "portal",
                "portal": {"face": "a", "mouth": "rock_face"}}
        land, _bits, row, _win, _keep, _m = lay("rock_face", "n")
        for broken, red in ((False, set()), (True, {"mouth_land", "mouth_land_after"})):
            with tempfile.TemporaryDirectory() as tmp:
                with gzip.open(os.path.join(tmp, "edges.json.gz"), "wt") as handle:
                    json.dump({"edges": [edge]}, handle)
                with open(os.path.join(tmp, "surface.json"), "w") as handle:
                    json.dump({"plates": {"100": PLATE}}, handle)
                with open(os.path.join(tmp, ml.SEATS), "w") as handle:
                    json.dump({"seats": {"100:north": row["seat"]}, "unlaid": {}, "moved_others": 0, "tilted": [], "faults_laid": {}}, handle)
                final = land.copy()
                if broken:                           # a later pass fills the pocket
                    final[final > 15.5] = 15.0
                failed = set()

                def expect(ok, _message, check=None, count=None):
                    if not ok:
                        failed.add(check)
                expect.count = lambda check, value, message: (verify.count_bands.check(check, value, message)[0] == "fail"
                                                              and failed.add(check))
                verify.verify_mouth_land(tmp, final, {"surface": {"document": "surface.json"}, "box": BOX}, expect)
            self.assertEqual(failed, red, broken)

    def test_a_moved_plate_is_framed_on_its_rooms_middle(self):
        """The planes stage moves a plate's `c` to its core's middle, up to 5/16 cell off the room's rectangle where a portal's face clips one
        side, and records the rectangle's `middle`: the mouth's side line is the room's (the game's rect_of()), never the half cell a snap of
        `c` would take (120965 N stood its pocket 8 units south of the game's mouth, under the land, FIX.511)."""
        plate = dict(PLATE, c=[5.0, 4.6875], middle=[5.0, 5.0])
        self.assertEqual(ml.middle(dict(PLATE, c=[5.0, 4.6875])), (5.0, 4.5), "the snap alone takes the wrong half cell")
        self.assertEqual(ml.middle(plate), (5.0, 5.0))
        out, along, half = ml.frame(plate, "n", np.array([5.0]), np.array([5.5]))
        self.assertEqual((float(out[0]), float(along[0])), (0.0, 0.0), "the north side line is the rectangle's")

    def test_the_side_is_framed_on_the_cells_line_not_the_plates_point(self):
        """A plate's `c` sits on a fine point, a sixteenth of a cell off its cell's middle (8859 at 474.0625): the mouth's side line is the
        cell's (the game's rect), between two rows of points, and the pocket holds two columns, not one a unit off the game's inset."""
        plate = dict(PLATE, c=[5.0625, 4.9375])
        self.assertEqual(ml.middle(plate), (5.0, 5.0))
        self.assertEqual(ml.middle(dict(PLATE, c=[545.0625, -76.6875], part=[16.0, 24.0])), (545.0, -76.75))   # a cell and a half long
        self.assertEqual(ml.middle(dict(PLATE, c=[376.0, -143.8125])), (376.0, -144.0))       # three sixteenths off (119157)
        self.assertEqual(ml.middle(dict(PLATE, c=[449.9375, -50.75], part=[16.0, 8.0])), (450.0, -50.75))   # half a cell deep (8490)
        j0, j1, i0, i1 = ml.window_of(plate, "n", BOX)
        jj, ii = np.mgrid[j0:j1, i0:i1]
        out, along, _run = ml.frame(plate, "n", east_cells(BOX, ii), north_cells(BOX, jj))
        self.assertTrue(np.allclose(np.abs(out) % 2.0, 1.0))        # the points at odd units off the side line
        thr, inside, back, flank = ml.regions(out, along, [3.0, 0.0])
        self.assertEqual(sorted(set(np.round(along[inside], 3))), [-1.0, 1.0])
        tilted = dict(PLATE, c=[376.0, -143.8125], f=121.17, tilt=[0.0, 0.3])
        self.assertAlmostEqual(ml.door_floor(tilted), 121.17 - 0.3 * 3.0)     # the plane at the cell's middle, 3 units south of `c`
        self.assertEqual(ml.door_floor(PLATE), 15.0)


if __name__ == "__main__":
    unittest.main()


class Rim(unittest.TestCase):
    """E21 rule 1: a mouth never makes a cliff of its own; rule 3: the pocket is cut into a body."""

    def test_rim_steps_reads_both_ways(self):
        land = np.zeros((6, 6))
        land[2:4, 2:4] = 5.0
        fp = np.zeros((6, 6), bool)
        fp[2:4, 2:4] = True
        self.assertEqual(ml.rim_steps(land, fp), (5.0, 0.0))
        self.assertEqual(ml.rim_steps(-land, fp), (0.0, 5.0))
        self.assertEqual(ml.rim_steps(land, np.zeros((6, 6), bool)), (0.0, 0.0))

    def test_a_canyons_cliff_is_no_step_of_the_mouth(self):
        # FEAT.227 (Fable E7/E12): beside a canyon's held wall or lip no step counts, and its bed reads at the door's floor: the drop
        # into the canyon is the canyon's wall; the mouth's own face over the floor still counts
        land = np.zeros((6, 6))
        land[2:4, 2:4] = 5.0
        fp = np.zeros((6, 6), bool)
        fp[2:4, 2:4] = True
        part = np.zeros((6, 6), np.int8)
        part[:, 4:] = af.WALL
        land[:, 4:] = 20.0
        self.assertEqual(ml.rim_steps(land, fp, **ml.canyon_rim(part, 0.0)), (5.0, 0.0))    # the wall over it skipped
        part[:, 4:] = af.BED
        land[:, 4:] = -8.0
        self.assertEqual(ml.rim_steps(land, fp, **ml.canyon_rim(part, 0.0)), (5.0, 0.0))    # the bed under the floor reads at the floor
        self.assertEqual(ml.rim_steps(land, fp), (13.0, 0.0))                              # (without the canyon: a cliff of 13)

    def test_a_canyons_sunk_slope_reads_as_its_bed(self):
        # 111644 N: the canyon's bed held two points off the side, the free slope between them down to it the canyon's own land: read
        # as its bed (at the floor), never the mouth's drop; land over the floor, or past CANYON_REACH of every held point, stays
        land = np.zeros((6, 8))
        land[:, 0:2] = -6.0
        land[:, 2:4] = -4.0
        land[:, 4:6] = 5.0                               # the mouth's lip
        fp = np.zeros((6, 8), bool)
        fp[:, 4:6] = True
        part = np.zeros((6, 8), np.int8)
        part[:, 0:2] = af.BED
        sunk = ml.canyon_sunk(part, land, 0.0)
        self.assertTrue((sunk[:, 2:4] == af.BED).all())
        self.assertTrue((sunk[:, 4:] == 0).all())
        self.assertEqual(ml.rim_steps(land, fp, **ml.canyon_rim(part, 0.0)), (9.0, 0.0))     # the free slope alone: torn
        self.assertEqual(ml.rim_steps(land, fp, **ml.canyon_rim(sunk, 0.0)), (5.0, 0.0))     # the canyon's land: the lip's own 5
        far = np.zeros((6, 12), np.int8)
        far[:, 0] = af.BED
        self.assertTrue((ml.canyon_sunk(far, np.full((6, 12), -3.0), 0.0)[:, mouth_body.CANYON_REACH + 1:] == 0).all())

    def test_a_canyons_head_is_its_wall(self):
        # 118750 E beside a gorge whose axis ends (nothing held past it): its bed 7 meets the land 19 at its end; the step from the bed the
        # mouth took into its footprint up to that land is the canyon's head, not the mouth's drop; land past CANYON_REACH stays free
        land = np.full((6, 10), 7.0)
        land[:, 4:] = 19.0
        part = np.zeros((6, 10), np.int8)
        part[:, 0:4] = af.BED
        fp = np.zeros((6, 10), bool)
        fp[:, 2:4] = True
        head = ml.canyon_sunk(part, land, 0.0)
        self.assertTrue((head[:, 4:4 + mouth_body.CANYON_REACH] == af.WALL).all())
        self.assertTrue((head[:, 4 + mouth_body.CANYON_REACH:] == 0).all())
        self.assertEqual(ml.rim_steps(land, fp, **ml.canyon_rim(part, 0.0)), (0.0, 12.0))    # read as the mouth's: torn
        self.assertEqual(ml.rim_steps(land, fp, **ml.canyon_rim(head, 0.0)), (0.0, 0.0))     # the canyon's own head
        low = np.full((6, 10), 7.0)
        low[:, 4:] = 7.5                                  # land barely over the bed: no head
        self.assertTrue((ml.canyon_sunk(part, low, 0.0)[:, 4:] == 0).all())

    def test_the_land_that_stood_is_no_step_of_the_mouth(self):
        # 115228 S: the rise beyond the side stood 13 over the floor before the mouth; the footprint's points the mouth left as they stood
        # are the land's face: their steps to the land beside them are not the mouth's; a point it raised still counts
        before = np.zeros((6, 6))
        before[:, 3:] = 13.0
        before[0, 3] = 6.0                              # the land beside the face, lower
        land = before.copy()
        land[2:4, 2] = 4.6                              # the lip it raised
        fp = np.zeros((6, 6), bool)
        fp[1:4, 2:5] = True
        stood = ml.stood_of(fp, land, before, 0.0)
        self.assertTrue(stood[1:4, 3:5].all() and not stood[2:4, 2].any())
        self.assertGreater(ml.rim_steps(land, fp)[0], 5.9)                                    # the face as it stood, read as the mouth's
        up, _down = ml.mouth_rim(land, fp, stood)
        self.assertAlmostEqual(up, 4.6)                                                       # only the lip it raised
        land[2, 2] = 12.0
        self.assertAlmostEqual(ml.mouth_rim(land, fp, ml.stood_of(fp, land, before, 0.0))[0], 12.0)

    def test_rim_most_is_the_face_height(self):
        up, down = ml.rim_most("outcrop")
        self.assertAlmostEqual(up, ml.BAND_HEIGHT + ml.CRAG["outcrop"] + ml.TOLERANCE)
        self.assertAlmostEqual(down, ml.HEIGHTS["outcrop"] + ml.CRAG["outcrop"] + ml.TOLERANCE)
        self.assertLess(ml.rim_most("outcrop", crawl=True)[0], up)

    def test_a_mouth_over_a_drop_never_stands_a_cliff(self):
        """The land beyond the side falls 40 (8464 E on its ridge): no seat whose footprint stands over the land beside it more than the
        face's height is laid; the mouth slides or is `unlaid` with its reason, and a laid one's rim holds."""
        def drop(ex, ny):
            return np.where(ny > 5.5 + 2.0 / ml.CELL, -25.0, 15.0)
        win = ml.window_of(PLATE, "n", BOX)
        j0, j1, i0, i1 = win
        ex, ny = grid()
        h = drop(ex, ny).astype(np.float32)[j0:j1, i0:i1]
        stands = [(np.hypot(ex[j0:j1, i0:i1] - 5.0, ny[j0:j1, i0:i1] - 5.0) < 0.3, 15.0)]
        for value in ml.RAISING:
            m = {"key": "1:n|2:x", "room": "100", "side": "n", "value": value}
            new, _bits, row, fp = ml.lay(m, PLATE, h, win, BOX, np.zeros(h.shape, bool), stands)
            if "unlaid" in row:
                self.assertEqual(row["unlaid"], ml.UNLAID["tear"], (value, row))
                continue
            up, down = ml.rim_steps(new, fp)
            self.assertLessEqual(up, ml.rim_most(value)[0], (value, row))
            self.assertLessEqual(down, ml.rim_most(value)[1], (value, row))

    def test_a_hand_site_never_excuses_a_tear(self):
        """MAPEDIT.606 (116709 S, "would tear the land"): a mouth whose portal carries a hand's front `inside` tries its last seats inside
        its room (hand_seats()) where every other seat tore, but they keep E21 like any seat (the release verify of 2026-11-16: 116709 S
        stepped 6.6, 8211 E 16.1): on land that tears at every seat it stays unlaid; and a hand's site whose seats do not tear keeps the
        rules' seat (the hand's are only the last). The land tears at every seat (mouth_rim() past rim_most(), as the trench and cliff
        of 116709 S did before the pocket ended at its plate: a shallow pocket inside the room then fitted)."""
        from unittest import mock
        win = ml.window_of(PLATE, "n", BOX)
        j0, j1, i0, i1 = win
        ex, ny = grid()
        h = np.full((j1 - j0, i1 - i0), 15.0, np.float32)
        stands = [(np.hypot(ex[j0:j1, i0:i1] - 5.0, ny[j0:j1, i0:i1] - 5.0) < 0.3, 15.0)]
        hand = {"along": 0.0, "depth": 4.0, "inside": True, "width": 6.0}
        m = {"key": "1:n|2:x", "room": "100", "side": "n", "value": "fissure"}
        with mock.patch.object(ml, "mouth_rim", lambda *a, **k: (99.0, 99.0)):
            _new, _bits, row, _fp = ml.lay(dict(m, hand=hand), PLATE, h, win, BOX, np.zeros(h.shape, bool), stands)
        self.assertEqual(row.get("unlaid"), ml.UNLAID["tear"], row)
        flat = np.full(h.shape, 15.0, np.float32)
        _n, _b, kept, _f = ml.lay(dict(m, hand=hand), PLATE, flat, win, BOX, np.zeros(h.shape, bool), stands)
        _n, _b, rules, _f = ml.lay(m, PLATE, flat, win, BOX, np.zeros(h.shape, bool), stands)
        self.assertEqual(kept.get("seat"), rules.get("seat"))
        self.assertNotIn("hand", kept)

    def test_the_hand_seats_go_shallower_and_along_its_width(self):
        seats = ml.hand_seats({"along": 1.0, "depth": 4.0, "inside": True, "width": 8.0})
        self.assertEqual(seats[0], [-HAND_DEEPEST, 1.0], "the hand's depth (at most HAND_DEEPEST) and along first")
        self.assertTrue(all(-HAND_DEEPEST <= o <= 0.0 for o, _a in seats))
        self.assertTrue(all(abs(a - 1.0) <= (8.0 - ml.POCKET_WIDTH) / 2.0 + 1e-6 for _o, a in seats))
        self.assertEqual(sorted({o for o, _a in seats}, reverse=True)[0], round(-HAND_DEEPEST + 2 * ml.SLIDE_STEP, 3))

    def test_no_seat_moves_another_rooms_stand_area(self):
        """E12 (a ratchet at 0): the room across the mouth's own way is no stand area of the land here (an instance), but a seat whose
        pocket would move its points is never laid (8211 E moved 6 in the release verify of 2026-11-16)."""
        fine = np.full(SHAPE, 15.0, np.float32)
        m = {"key": "100:north|2:south", "room": "100", "side": "n", "value": "outcrop"}
        rows, _laid = ml.lay_all([m], {"100": PLATE}, fine, BOX, np.zeros(SHAPE, bool), [("2", core_rows(PLATE, 0.0, 10.0))], [])
        self.assertEqual(int(rows[0].get("moved_others", 0)), 0, rows[0])

    def test_mouths_of_carries_a_hands_inside_front(self):
        e = {"key": "116709:south|116711:north", "a": "116709", "b": "116711", "dir_a": "south", "dir_b": "north", "way_kind": "portal",
             "portal": {"face": "a", "mouth": "fissure", "hand_front": {"along": 0.0, "depth": 4.0, "inside": True, "width": 6.0}}}
        self.assertEqual(ml.mouths_of([e], ml.SEATED)[0]["hand"]["depth"], 4.0)
        e["portal"]["hand_front"]["inside"] = False
        self.assertNotIn("hand", ml.mouths_of([e], ml.SEATED)[0])

    def test_a_hands_place_along_the_side_is_tried_first(self):
        """FIX.555 (5706 W): a hand's place of the way along its side (the portal's hand_front `along`, from a room place "exit:<side>"
        with `at`) is where the pocket goes, kept in the side; then the side's steps nearest it. Without one, the side's middle first."""
        e = {"key": "5706:west|5707:east", "a": "5706", "b": "5707", "dir_a": "west", "dir_b": "east", "way_kind": "portal",
             "portal": {"face": "a", "mouth": "fissure", "hand_front": {"along": 5.25}}}
        m = ml.mouths_of([e], ml.SEATED)[0]
        self.assertEqual((m["along"], "hand" in m), (5.25, False), m)
        most = 8.0 - ml.POCKET_HALF - ml.POCKET_RIM
        seats = ml.seats_to_try(3.0, 16.0, hand=m["along"])
        self.assertEqual(seats[0], [3.0, round(most, 3)], "the hand's place, kept in the side")
        self.assertEqual([abs(a - most) for _o, a in seats], sorted(abs(a - most) for _o, a in seats), "then nearest it")
        self.assertEqual(ml.seats_to_try(3.0, 16.0, hand=-1.0)[0], [3.0, -1.0])
        win = ml.window_of(PLATE, "n", BOX)
        j0, j1, i0, i1 = win
        ex, ny = grid()
        stands = [(np.hypot(ex[j0:j1, i0:i1] - 5.0, ny[j0:j1, i0:i1] - 5.0) < 0.3, 15.0)]
        laid = {"key": "1:n|2:x", "room": "100", "side": "n", "value": "rock_face", "along": 2.0}
        _new, _bits, row, _foot = ml.lay(laid, PLATE, np.full(SHAPE, 15.0, np.float32)[j0:j1, i0:i1], win, BOX,
                                         np.zeros((j1 - j0, i1 - i0), bool), stands)
        self.assertEqual(row.get("seat", [None, None])[1], 2.0, "laid at the hand's place on open land: %s" % row)

    def test_rock_already_standing_takes_the_pocket(self):
        """7645 N: a cliff a few units behind the face's foot: the pocket's front moves back to the rock's foot (cut into it)."""
        jj, ii = np.mgrid[0:40, 0:20]
        out = jj * 0.5 - 2.0
        along = ii * 0.5 - 5.0
        over = np.where(out >= 5.0, 20.0, 0.0)
        self.assertEqual(ml.rock_foot(out, along, over, 3.0, ml.BAND_HEIGHT), 5.0)
        self.assertEqual(ml.rock_foot(out, along, np.zeros_like(over), 3.0, ml.BAND_HEIGHT), 3.0)
        self.assertEqual(ml.rock_foot(out, along, np.where(out >= 9.0, 20.0, 0.0), 3.0, ml.BAND_HEIGHT), 3.0, "beyond FOOT_MID: no")


class Body(unittest.TestCase):
    """E22: the body leaves no closed hollow, never moves the room's floor point, and no pocket is seated on a threshold let below the floor."""

    def test_a_hollow_the_body_closes_is_filled(self):
        before = np.zeros((9, 9))
        before[:, :3] = 10.0                     # a cliff on the west, a notch at row 4 open to the north before the body
        after = before.copy()
        after[:4, 3:] = 4.6                      # the body's wall across the notch's mouth: (4..8, 3..8) now drains only over the edge ...
        after[8, :] = 10.0
        after[4:8, 8] = 10.0
        drain = np.zeros(before.shape, bool)
        land, filled, left = ml.close_hollows(before, after, np.ones(before.shape, bool), drain)
        self.assertTrue(filled.any())
        self.assertEqual(left, 0.0)
        from bake.planes.mouth_body import HOLLOW_KEEP, spill
        self.assertLessEqual(float((spill(land, drain) - land).max()), HOLLOW_KEEP + 1e-9)
        _land, filled, left = ml.close_hollows(before, after, np.zeros(before.shape, bool), drain)
        self.assertFalse(filled.any())
        self.assertGreater(left, ml.HOLLOW_LEFT)
        same, filled, _left = ml.close_hollows(after, after, np.ones(before.shape, bool), drain)
        self.assertFalse(filled.any(), "a hollow that was there before is the land's own")

    def test_no_mouth_moves_the_rooms_floor_point(self):
        """111644 N, 114356 N: the plate's point near the side (a quarter cell off its middle): the land contract() reads its floor from
        stays, so the floor the pocket is cut to is the floor the room ships at."""
        global PLATE
        saved = PLATE
        try:
            for letter, c in (("n", [5.0, 5.2]), ("s", [5.0, 4.8]), ("e", [5.2, 5.0]), ("w", [4.8, 5.0])):
                PLATE = dict(saved, c=c)
                win = ml.window_of(PLATE, letter, BOX, ml.WINDOW_IN)      # (the bake's window: half a cell into the room)
                j0, j1, i0, i1 = win
                ex, ny = grid()
                stands = [(np.hypot(ex[j0:j1, i0:i1] - c[0], ny[j0:j1, i0:i1] - c[1]) < 0.3, 15.0, True)]
                at = ml.floor_points(PLATE, BOX, win)
                self.assertEqual(int(at.sum()), 4)
                for value in ml.RAISING:
                    m = {"key": "1:%s|2:x" % letter, "room": "100", "side": letter, "value": value}
                    new, _bits, row, _fp = ml.lay(m, PLATE, np.full(SHAPE, 15.0, np.float32)[j0:j1, i0:i1], win, BOX,
                                                  np.zeros((j1 - j0, i1 - i0), bool), stands)
                    if new is not None:
                        self.assertTrue(np.allclose(new[at], 15.0), (value, letter, row))
        finally:
            PLATE = saved

    def test_a_threshold_below_the_floor_is_no_seat(self):
        """112509 S: a deck at the floor let the threshold 0.6 under it: pocket_fault() says so, and lay() seats no pocket there."""
        jj, ii = np.mgrid[0:40, 0:20]
        out, along = jj * 0.5 - 6.0, ii * 0.5 - 5.0
        over = np.where(out >= 0.0, 10.0, 0.0)
        over[(out >= 0.0) & (out < ml.POCKET_DEPTH) & (np.abs(along) < ml.POCKET_HALF)] = 0.0
        self.assertIsNone(ml.pocket_fault(out, along, over, 0.0))
        dipped = np.where((out < 0.0) & (out > -1.0), -0.6, over)
        self.assertTrue(ml.pocket_fault(out, along, dipped, 0.0).startswith(ml.DIPS))
        self.assertIsNone(ml.pocket_fault(out, along, dipped, 0.0, water=True), "a water room's threshold is its water")
        win = ml.window_of(PLATE, "n", BOX, ml.WINDOW_IN)
        j0, j1, i0, i1 = win
        ex, ny = grid()
        h = np.full(SHAPE, 15.0, np.float32)[j0:j1, i0:i1]
        stands = [(np.hypot(ex[j0:j1, i0:i1] - 5.0, ny[j0:j1, i0:i1] - 5.0) < 0.3, 15.0)]
        out_w = ml.frame(PLATE, "n", ex[j0:j1, i0:i1], ny[j0:j1, i0:i1])[0]
        roof = np.where(out_w < 0.0, 14.4, np.inf)        # a deck over the room's edge at its floor: every seat's threshold under it
        m = {"key": "1:n|2:x", "room": "100", "side": "n", "value": "outcrop"}
        _new, _bits, row, _fp = ml.lay(m, PLATE, h, win, BOX, np.zeros(h.shape, bool), stands, roof=roof)
        self.assertNotIn("seat", row, row)
        self.assertEqual(row.get("unlaid"), ml.UNLAID["dip"], row)
        # ... but a bridge room's own mouth at its deck's end steps off the deck: the deck is its threshold (112509 S, the gorge deck whose
        # bank is the cave), the land under it the gorge's
        deck = dict(PLATE, kind="bridge")
        self.assertIsNone(ml.own_deck(PLATE, roof, 15.0))
        self.assertTrue(ml.own_deck(deck, roof, 15.0)[out_w < 0.0].all())
        _new, _bits, row, _fp = ml.lay(m, deck, h, win, BOX, np.zeros(h.shape, bool), stands, roof=roof)
        self.assertIn("seat", row, row)
