"""The canyons' walls (FEAT.227 round R2; the user: "an actual crevice, not a smooth hill-like function"): the shared hold of the
abrupt face (bake/planes/abrupt_face.py sweep(), hold(), Guard, crossings()) and the planes' canyon step (bake/planes/canyon_planes.py), on made-up
windows. Rules only: the wall is sharp (no slope wider than its angle asks), the bed is as wide as asked, the lip stands at the rim, a
room across is the rim, nothing of another room's stand is taken, held points stay held, an exit is a notch (no held wall on its tube),
a brook-like gully's banks follow its surroundings (CU2)."""
import math
import os
import sys
import types
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
from bake.planes import abrupt_face as af  # noqa: E402
from bake.planes import canyon_planes as cp  # noqa: E402
from bake.shared.grid import FINE, UNIT  # noqa: E402

BOX = {"west": 0, "north": 9}


def point(x, y):
    """A cell place's (column, row) in the window (the window is the box's: cells x 0..4, y 9..4)."""
    return int(round((x - BOX["west"] + 0.5) * FINE - 0.5)), int(round((BOX["north"] + 0.5 - y) * FINE - 0.5))


def window(members, others, body_rows, axis, corridors=(), bridges=()):
    """A RegionContext stand-in: `members` / `others` {id: (x, y, floor)}; the members' plates 3 x 3 points at their centres."""
    H, W = 6 * FINE, 5 * FINE
    JJ, II = np.mgrid[0:H, 0:W]
    plate_index, owner = {}, np.full((H, W), -1, np.int64)
    rooms, planes = {}, {}
    for k, (i, (x, y, f)) in enumerate(sorted({**members, **others}.items())):
        plate_index[i] = k
        rooms[i] = {"cx": float(x), "cy": float(y), "rect": [x - 0.5, y - 0.5, 1.0, 1.0]}
        planes[i] = (float(f), 0.0, 0.0)
        c, r = point(x, y)
        owner[r - 1:r + 2, c - 1:c + 2] = k
    is_bridge = np.zeros((H, W), bool)
    for i in bridges:
        is_bridge |= owner == plate_index[i]
    recs = []
    for a, b in corridors:
        (ca, ra), (cb, rb) = point(rooms[a]["cx"], rooms[a]["cy"]), point(rooms[b]["cx"], rooms[b]["cy"])
        n = max(abs(cb - ca), abs(rb - ra)) + 1
        recs.append({"a": a, "b": b, "seg": np.stack([np.linspace(ca, cb, n), np.linspace(ra, rb, n)], 1)})
    body = {"members": sorted(members), "floors": [], "axis": axis, "rooms": body_rows}
    ctx = types.SimpleNamespace(
        H=H, W=W, i0=0, i1=W, j0=0, j1=H, box=BOX, cellx=BOX["west"] + II // FINE, celly=BOX["north"] - JJ // FINE,
        C=types.SimpleNamespace(plate_index=plate_index, traps={}, corridor_records=recs), pc=types.SimpleNamespace(canyons=[body]),
        rooms=rooms, planes=planes, owner=owner, is_bridge=is_bridge, core_all=np.zeros((H, W), bool), core_room={},
        band_w=np.ones((H, W)), top_w=np.ones((H, W)), abut=np.zeros((H, W), bool), region=np.ones((H, W), bool))
    return ctx


def row(depth, half, walls, bank=None):
    return {"depth": depth, "bed_half": half, "walls": walls, "bank": bank, "fall": False}


def crevice(east_room=False, corridors=(), bank=None, hand=None):
    """A crevice of three rooms running north-south at x = 2 (floors 10, depth 5, bed half 2); the east side of the middle one faces
    room 10 (floor 20) where `east_room`; the south end leaves by an exit to 12."""
    members = {"1": (2, 8, 10.0), "2": (2, 7, 10.0), "3": (2, 6, 10.0)}
    others = {"12": (2, 5, 10.5)}
    if east_room:
        others["10"] = (3, 7, 20.0)
    rows = {"1": row(5.0, 2.0, {"n": "wall", "e": "wall", "w": "wall", "s": "along"}, bank),
            "2": row(5.0, 2.0, {"n": "along", "e": "wall", "w": "wall", "s": "along"}, bank),
            "3": row(5.0, 2.0, {"n": "along", "e": "wall", "w": "wall", "s": "exit"}, bank)}
    ctx = window(members, others, rows, [["1", "2"], ["2", "3"]], corridors)
    if hand:
        ctx.pc.bed_half = hand
    cp.canyon_step(ctx)
    return ctx


def across(ctx, y):
    """The values and parts along the row through cell row y, west to east."""
    _c, r = point(2, y)
    return ctx.canyon_v[r], ctx.canyon_part[r]


class Sweep(unittest.TestCase):
    def test_wall_is_as_steep_as_its_angle_and_the_lip_stands_at_the_rim(self):
        o = np.linspace(0.0, 12.0, 241)
        v, p = af.sweep(o, 10.0, 25.0, 3.0, af.ANGLE_SHEER)
        wall = p == af.WALL
        self.assertTrue(wall.any())
        rise = np.diff(v) / np.diff(o)
        self.assertGreaterEqual(math.degrees(math.atan(rise[wall[1:] & wall[:-1]].min())), af.ANGLE_SHEER - 0.5)
        self.assertTrue(np.all(v[p == af.BED] == 10.0))
        self.assertTrue(np.all(v[p == af.LIP] >= 25.0 - 0.3))
        lip = o[p == af.LIP]
        self.assertAlmostEqual(lip.max() - lip.min(), af.RIM_HOLD, delta=0.1)

    def test_a_crest_is_the_same_sweep_falling(self):
        v, p = af.sweep(np.array([0.0, 1.0, 8.0]), 30.0, 20.0, 1.0, 74.0)
        self.assertEqual(list(p[:2]), [af.BED, af.BED])
        self.assertAlmostEqual(v[2], 20.0)

    def test_hold_and_guard(self):
        fixed, rfix, base = np.zeros((4, 4), bool), np.zeros((4, 4)), np.full((4, 4), 1.0)
        mask = np.zeros((4, 4), bool)
        mask[1, 1:3] = True
        values = np.full((4, 4), 7.0)
        self.assertEqual(af.hold(fixed, rfix, base, mask, values), 2)
        self.assertTrue(fixed[1, 1] and rfix[1, 1] == 6.0 and not fixed[0, 0])
        g = af.Guard((4, 4), np.flatnonzero(mask), values[mask])
        land = np.zeros((4, 4), np.float32)
        self.assertEqual(g.hold(land, "pits"), 2)
        self.assertEqual(float(land[1, 1]), 7.0)
        self.assertEqual(g.restored, {"pits": 2})
        g.release(np.ones((4, 4), bool))
        land[:] = 0.0
        self.assertEqual(g.hold(land, "doors"), 0)

    def test_a_crests_top_strip_is_told_from_a_canyons_bed(self):
        part = np.array([[af.BED, af.BED, af.WALL, af.LIP, af.FREE]], np.int8)
        height = np.array([[9.0, 3.0, 8.0, 7.0, 0.0]], np.float32)
        none = np.zeros(part.shape, bool)
        ctx = types.SimpleNamespace(canyon_held=part != af.FREE, hill_held=none, rim_held=none, region=~none, canyon_part=part, canyon_v=height, h_style=height,
                                    crest_part=np.array([[af.BED, af.FREE, af.WALL, af.FREE, af.FREE]], np.int8),
                                    crest_v=np.array([[9.0, 0.0, 8.0, 0.0, 0.0]], np.float32), j0=5, i0=7, canyon_report={})
        rows, _ = cp.result(ctx)
        self.assertEqual(rows["crest"].tolist(), [True, False, True, False])
        self.assertEqual(rows["soft"].tolist(), [False, False, True, False])
        ctx.crest_part = None
        self.assertFalse(cp.result(ctx)[0]["crest"].any())

    def test_a_brook_bank_is_earth_and_gentle(self):
        self.assertEqual(af.material("bank", [None])[0], "clay")
        self.assertEqual(af.angle("bank", None, "")[0], af.ANGLE_BANK)
        self.assertLess(af.ANGLE_BANK, af.ANGLE_SHEER)
        faces = af.canyon_faces([{"rooms": {"1": row(2.0, 2.0, {"e": "wall"}, "earth"), "2": row(5.0, 2.0, {"e": "wall"})}}],
                                [("9", "1", 2.0), ("8", "2", 5.0)])
        self.assertEqual(faces[frozenset(("1",))], "bank")
        self.assertEqual(faces[frozenset(("8", "2"))], "canyon")


class CanyonStep(unittest.TestCase):
    def test_bed_width_and_a_sharp_wall_to_the_rim(self):
        ctx = crevice()
        v, p = across(ctx, 7)
        bed = np.flatnonzero(p == af.BED)
        self.assertLessEqual(abs(len(bed) * UNIT - 2 * 2.0), UNIT)               # the bed within a point of its width
        self.assertTrue(np.allclose(v[bed], 10.0))
        for side in (np.arange(bed.min() - 1, -1, -1), np.arange(bed.max() + 1, len(p))):
            lip = [k for k in side if p[k] == af.LIP]
            self.assertTrue(lip, "a lip on each side")
            between = [k for k in side if p[k] == af.WALL]
            self.assertLessEqual(len(between), math.ceil(5.0 / math.tan(math.radians(af.ANGLE_SHEER)) / UNIT))   # sharp: no slope
            self.assertTrue(all(v[k] >= 15.0 - 0.3 for k in lip))

    def test_the_hands_bed_width_is_where_the_walls_stand(self):
        v, p = across(crevice(hand={"1": 5.0, "2": 5.0, "3": 5.0}), 7)
        bed = np.flatnonzero(p == af.BED)
        self.assertLessEqual(abs(len(bed) * UNIT - 2 * 5.0), UNIT)

    def test_the_room_across_is_the_rim_and_its_stand_is_never_taken(self):
        ctx = crevice(east_room=True)
        v, p = across(ctx, 7)
        c, _r = point(2, 7)
        east_lip = [k for k in range(c, len(p)) if p[k] == af.LIP]
        self.assertTrue(east_lip)
        self.assertTrue(all(abs(v[k] - 20.0) < 1e-6 for k in east_lip))
        k10 = ctx.C.plate_index["10"]
        self.assertEqual(int((ctx.owner == k10).sum()), 9)
        self.assertFalse(((ctx.owner == k10) & (ctx.canyon_part > af.FREE)).any())

    def test_the_wall_cuts_down_from_the_land_and_nothing_stands_beside_it(self):
        # P1 (104649): the field across tilts up toward the crevice; the lip is its land at its edge, never its plane carried on over the
        # slot, and the member's cell past the lip is that land to the edge (no sag, no ridge)
        members = {"1": (2, 8, 10.0), "2": (2, 7, 10.0), "3": (2, 6, 10.0)}
        rows = {"1": row(5.0, 2.0, {"n": "wall", "e": "wall", "w": "wall", "s": "along"}),
                "2": row(5.0, 2.0, {"n": "along", "e": "wall", "w": "wall", "s": "along"}),
                "3": row(5.0, 2.0, {"n": "along", "e": "wall", "w": "wall", "s": "exit"})}
        ctx = window(members, {"12": (2, 5, 10.5), "10": (3, 7, 16.0)}, rows, [["1", "2"], ["2", "3"]])
        ctx.planes["10"] = (16.0, -0.1, 0.0)                                       # rising westward, toward the crevice
        edge = 16.0 - 0.1 * (-0.5) * 16.0                                          # its floor at its west edge
        cp.canyon_step(ctx)
        v, p = across(ctx, 7)
        c, _r = point(2, 7)
        east = [k for k in range(c, len(p)) if ctx.cellx[0, k] == 2]
        self.assertTrue(all(p[k] > af.FREE for k in east), "the member's cell is held to its east edge")
        self.assertLessEqual(max(v[k] for k in east), edge + 1e-6)                 # never over the land across
        self.assertAlmostEqual(v[east[-1]], edge)

    def test_stand_narrowed_to_the_bed_on_walled_sides(self):
        ctx = crevice()
        k2 = ctx.C.plate_index["2"]
        own = ctx.owner == k2
        self.assertTrue(own.any())
        self.assertTrue(np.all(ctx.canyon_part[own] == af.BED))
        held = ctx.canyon_part > af.FREE
        self.assertTrue(np.all(ctx.band_w[held] == 0.0) and np.all(ctx.top_w[held] == 0.0))

    def test_outside_the_body_nothing_is_held(self):
        ctx = crevice()
        c, r = point(0, 7)
        self.assertEqual(int(ctx.canyon_part[r - 3:r + 4, c - 3:c + 4].max()), af.FREE)

    def test_an_exit_through_a_wall_is_a_notch_and_a_walk_along_is_bed(self):
        ctx = crevice(east_room=True)
        ctx.C.corridor_records[:] = []
        for a, b in (("2", "10"), ("1", "2")):
            (ca, ra), (cb, rb) = point(ctx.rooms[a]["cx"], ctx.rooms[a]["cy"]), point(ctx.rooms[b]["cx"], ctx.rooms[b]["cy"])
            n = max(abs(cb - ca), abs(rb - ra)) + 1
            ctx.C.corridor_records.append({"a": a, "b": b, "seg": np.stack([np.linspace(ca, cb, n), np.linspace(ra, rb, n)], 1)})
        held = cp.settle(ctx)
        self.assertGreaterEqual(ctx.canyon_report["notches"], 1)
        self.assertEqual(ctx.canyon_report["crossing"], 0)
        tube = cp._tube(ctx.C.corridor_records[0]["seg"], 0, 0, ctx.H, ctx.W)
        self.assertFalse((held & tube & (ctx.canyon_part == af.WALL)).any())
        along = cp._tube(ctx.C.corridor_records[1]["seg"], 0, 0, ctx.H, ctx.W)
        self.assertTrue(np.all(np.isin(ctx.canyon_part[along & held], (af.BED,))))

    def crossed(self, across_floor, depth=6.0, crossing=("8", "9")):
        rows = {"1": dict(row(depth, 2.0, {"n": "exit", "e": "wall", "w": "wall", "s": "exit"}), **({"crossing": list(crossing)} if crossing else {}))}
        ctx = window({"1": (2, 7, 10.0)}, {"8": (2, 8, 11.0), "9": (2, 6, 11.0), "10": (3, 7, across_floor)}, rows, [])
        c, r = point(2, 7)
        half = FINE // 2 - 2
        k = ctx.C.plate_index["1"]
        ctx.owner[r - half:r + half + 1, c - half:c + half + 1] = k
        ctx.core_all = ctx.owner == k
        ctx.core_room = {"1": ctx.owner == k}
        ctx.core_box = {"1": (c - half, c + half + 1, r - half, r + half + 1)}
        cp.canyon_step(ctx)
        v, p = across(ctx, 7)
        return ctx, [v[k] for k in range(c, len(p)) if p[k] == af.LIP and ctx.cellx[0, k] == 2]

    def test_a_crossing_has_a_storey_of_bank_over_lower_land_across(self):
        from bake.shared.grid import STEEP_MIN
        self.assertTrue(np.allclose(self.crossed(11.0)[1], 10.0 + STEEP_MIN))
        self.assertTrue(np.allclose(self.crossed(20.0)[1], 20.0))
        self.assertTrue(np.allclose(self.crossed(11.0, depth=3.0)[1], 13.0))
        self.assertTrue(np.allclose(self.crossed(11.0, crossing=())[1], 11.0))

    def test_no_stand_or_core_of_a_crossing_lies_in_its_bank(self):
        ctx, _lips = self.crossed(11.0)
        c0, c1, r0, r1 = ctx.core_box["1"]
        self.assertGreaterEqual(min(c1 - c0, r1 - r0), 2)
        self.assertTrue(np.all(ctx.canyon_part[r0:r1, c0:c1] <= af.BED))
        for held in (ctx.owner == ctx.C.plate_index["1"], ctx.core_all, ctx.core_room["1"]):
            self.assertTrue(held.any())
            self.assertFalse((held & (ctx.canyon_part > af.BED)).any())

    def test_a_gorge_under_a_deck_has_a_bed_walls_to_the_land_and_free_ends(self):
        # a body with no members (bake/surface/canyon_gorge.py): the deck 9 at (2, 7) between its banks 10 and 11, the gorge's axis across the
        # span from (2, 8.5) to (2, 5.5), its bed at 10, the land at 20
        ctx = window({}, {"9": (2, 7, 20.0), "10": (1, 7, 20.0), "11": (3, 7, 20.0)}, {}, [], bridges=("9",))
        ctx.pc.canyons[:] = [{"members": [], "floors": [], "rooms": {}, "gorge": {"deck": "9"}}]
        ctx.C.gorges = {"9": {"deck": "9", "c0": (2.0, 8.5), "c1": (2.0, 5.5), "half": 2.0, "level": 10.0, "depth": 10.0}}
        ctx.B = np.full((ctx.H, ctx.W), 20.0)
        cp.canyon_step(ctx)
        self.assertEqual(ctx.canyon_report["gorges"], 1)
        v, p = across(ctx, 6)
        bed = np.flatnonzero(p == af.BED)
        self.assertLessEqual(abs(len(bed) * UNIT - 2 * 2.0), UNIT)
        self.assertTrue(np.allclose(v[bed], 10.0))
        self.assertTrue(np.all(v[p == af.LIP] >= 20.0 - 0.3))                    # the lip at the land
        wall = np.flatnonzero(p == af.WALL)
        self.assertTrue(len(wall) and len(wall) * UNIT <= 2 * (10.0 / math.tan(math.radians(af.ANGLE_SHEER)) + 2 * UNIT))
        c, r = point(2, 7)
        self.assertTrue(ctx.canyon_deck[r, c] and ctx.canyon_part[r, c] == af.BED)   # the deck's plate no dam over the bed
        c, r = point(2, 4)
        self.assertEqual(int(ctx.canyon_part[r, c - 6:c + 7].max()), af.FREE)     # past the axis's end the gorge rises out

    def test_a_gorge_rim_lies_no_higher_than_its_deck_where_the_deck_crosses(self):
        # FIX.495 (118738): the land round the gorge stands at 24, over the deck's 20; where the deck crosses (its line, row 7) the lips
        # lie at the deck so its ends meet the land at its walk; a cell along the gorge (row 6) they stay at the land
        ctx = window({}, {"9": (2, 7, 20.0), "10": (1, 7, 20.0), "11": (3, 7, 20.0)}, {}, [], bridges=("9",))
        ctx.pc.canyons[:] = [{"members": [], "floors": [], "rooms": {}, "gorge": {"deck": "9"}}]
        ctx.C.gorges = {"9": {"deck": "9", "c0": (2.0, 8.5), "c1": (2.0, 5.5), "half": 2.0, "level": 10.0, "depth": 10.0}}
        ctx.B = np.full((ctx.H, ctx.W), 24.0)
        cp.canyon_step(ctx)
        v, p = across(ctx, 7)
        held = (p == af.LIP) | (p == af.WALL)
        self.assertTrue(held.any() and np.all(v[held] <= 20.0 + 1e-6))
        self.assertTrue(np.all(v[p == af.LIP] >= 20.0 - 0.3))
        v, p = across(ctx, 6)
        self.assertTrue(np.all(v[p == af.LIP] >= 24.0 - 0.3))

    def test_a_lone_fall_beds_at_its_floor_below_else_its_depth_under_the_lip(self):
        ctx = window({}, {"6": (1, 7, 30.0), "7": (3, 7, 2.0)}, {}, [])
        ctx.C.traps = {"5": {"cx": 2.0, "cy": 7.0}}
        body = {"members": ["5"], "floors": ["5"], "rooms": {"5": row(13.8, 6.0, {"w": "wall", "e": "along"})}, "below": ["7"]}
        self.assertEqual(cp.fall_bed(ctx, body, "5"), 2.0)
        body["below"] = []
        self.assertAlmostEqual(cp.fall_bed(ctx, body, "5"), 30.0 - 13.8)

    def test_an_earth_bank_is_gentler_than_a_rock_wall(self):
        rock, earth = crevice(), crevice(bank="earth")
        self.assertGreaterEqual(int((earth.canyon_part == af.WALL).sum()), int((rock.canyon_part == af.WALL).sum()))


class BrookBanks(unittest.TestCase):
    """The user's CU2: a brook-like gully is walled low, rock in rocky, hill or mountain surroundings, earth in the fields."""

    def compile(self, terrain_beside):
        from bake.surface import land_compile
        sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
        from test_canyon_body import world
        rooms = world({1: ('A Gully', 'gully', 0, 0), 2: ('A Gully', 'gully', 0, 1), 3: ('Fields', 'plain', 1, 0)},
                      [(1, 'n', 2), (1, 'e', 3)], {1: {'terrain': 'WATER', 'summary': 'a brook runs here'}, 2: {'terrain': 'WATER'},
                                                   3: {'terrain': terrain_beside}})
        return land_compile.compile_world(rooms)['trench']

    def test_fields_give_earth_banks_hills_give_rock(self):
        from bake.surface import land_trench
        for terrain, want in (('FIELD', 'earth'), ('HILLS', 'rock')):
            bodies = self.compile(terrain)
            rows = [r for t in bodies for r in t['rooms'].values()]
            self.assertTrue(rows, terrain)
            self.assertTrue(all(r['bank'] == want for r in rows), (terrain, rows))
            self.assertTrue(all(r['depth'] <= land_trench.BROOK_DEPTH for r in rows))
            self.assertTrue(any(k == 'wall' for r in rows for k in r['walls'].values()))


if __name__ == "__main__":
    unittest.main()
