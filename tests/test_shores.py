"""FIX.294 and FIX.295, the user, 2026-10-25.

  - room_planes.shore_cap() (the walked shore's cap in the plane solve): at Mirrormere 16465 and 16466, "the river coastlive looks totally unapproachable, but exit west is there and
    works very well in both rooms": the land a compass exit walks into the water from stands over it as a ramp, not a stair;
  - bake/water_shape.water_core_mask(): at 110836 Curve in the River, "And then there are some squares": a room of water's stand is a
    rounded, wandering shape inside its core box, no box with cell corners;
  - bake/planes/channel_meander.py: the channel from room of water to room of water bends, so its shores are no ruled lines, and two channels
    that are not joined keep the land between them.

    python3 -m unittest tests.test_shores
"""
import os
import sys
import types
import unittest

import numpy as np

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)  # the project, for the package bake
from bake.shared.surface_recipe import G_WALK  # noqa: E402
from bake.water.water_shape import water_core_mask  # noqa: E402


def cell(x, y):
    return (x - 0.5, y - 0.5, 1.0, 1.0)


class WalkedShores(unittest.TestCase):
    """Mirrormere: 16465 (391,-154) and 16466 (391,-153) at 56.44, the Rocky Path 16291 and 16290 west of them at 65.7 and 69.2 (hills)."""

    def setUp(self):
        from bake.planes import room_planes
        self.rp = room_planes

    def test_the_rocky_path_comes_down_to_the_lake(self):
        cap = self.rp.shore_cap("hills")
        self.assertLess(cap, 65.7368 - 56.4375, "16291 stands too high today")
        self.assertLess(cap, 69.158 - 56.4375, "16290 too")
        self.assertAlmostEqual(cap, self.rp.SHORE_CAP_SHARE * 8.0 * G_WALK["hills"])

    def test_by_the_land_class(self):
        self.assertAlmostEqual(self.rp.shore_cap("field"), self.rp.SHORE_CAP_SHARE * 8.0 * G_WALK["field"])
        self.assertAlmostEqual(self.rp.shore_cap("city"), self.rp.SHORE_CAP_SHARE * 8.0 * G_WALK["water"], msg="never under the water's own")
        self.assertGreater(self.rp.shore_cap("mountains"), self.rp.shore_cap("hills"))

    def test_a_bank_between_the_water_and_the_cap(self):
        """FIX.295: the land beside a room of water stands BANK_OVER over it at least (no pit under the river: 110760 beside 110839), and a
        walked shore at most shore_cap() over it: the window is never empty."""
        for cls in ("city", "field", "forest", "hills", "mountains", "rock"):
            self.assertGreater(self.rp.shore_cap(cls), self.rp.BANK_OVER + 1.0, cls)


class RiversStep(unittest.TestCase):
    """110836 Curve in the River (37.38) feeds 110839-110841 (one reach at 33.53), then 110842 at 26.5; the plane solve left 110760 and
    110781 south of them at 29.67 and 30.30, 110833 at 31.3: the river steps down to lie between its banks (the user's choice)."""

    def setUp(self):
        from bake.planes import room_planes
        self.rp = room_planes
        self.level = {"110836": 37.375, "110839": 33.53125, "110840": 33.53125, "110841": 33.53125, "110842": 26.5}
        self.joined = [("110836", "110839"), ("110839", "110840"), ("110840", "110841"), ("110841", "110842")]

    def test_the_silverlode_steps_under_its_south_bank(self):
        beside = {"110839": [29.67, 36.88], "110840": [30.30, 36.9], "110841": [31.3, 36.5], "110836": [38.4], "110842": [27.0]}
        out = self.rp.step_rivers(self.level, beside, self.joined)
        self.assertEqual(set(out), {"110839", "110840", "110841"}, "the curve over its banks and the reach below stay")
        for r in ("110839", "110840", "110841"):
            self.assertLessEqual(out[r], 29.67 - self.rp.RIVER_BANK_UNDER)
        self.assertEqual(len({out[r] for r in ("110839", "110840", "110841")}), 1, "never rising downstream: one level")

    def test_a_drop_the_water_stays_off(self):
        out = self.rp.step_rivers(self.level, {"110839": [33.53 - self.rp.RIVER_STEP_MOST - 1.0]}, self.joined)
        self.assertEqual(out, {}, "a gorge's floor under a river on its top")

    def test_upstream_stays_and_the_hand_keeps(self):
        course = {("110836", "110839"), ("110839", "110840"), ("110840", "110841"), ("110841", "110842")}
        out = self.rp.step_rivers(self.level, {"110841": [31.0]}, self.joined, course=course)
        self.assertEqual(set(out), {"110841"}, "only it and what it feeds (110842 is lower already): a cascade from 110840")
        self.assertEqual(set(self.rp.step_rivers(self.level, {"110841": [31.0]}, self.joined)), {"110839", "110840", "110841"},
                         "no way either way: one flat reach")
        self.assertEqual(self.rp.step_rivers(self.level, {"110841": [31.0]}, self.joined, keep={"110841"}), {})


class BankUnderAWalkedWay(unittest.TestCase):
    """A land room of a miniature that a walked way in places has no story floor to measure a bank by (the floor of its seat is nobody's): no
    bank lifts it, the river steps under it (ADR 0033). The same land with no way in keeps its bank. FIX.1559: 17534 beside river 266."""

    def solve(self, way_in):
        from bake.planes import room_planes
        from bake.surface import surface_bake
        rooms = [{"id": "1", "x": 5, "y": 5, "terrain": "WATER", "f": 36.0, "name": "The River", "exits": []},
                 {"id": "2", "x": 6.0, "y": 5, "w": 1 / 3, "h": 1 / 3, "terrain": "FOREST", "f": 34.0, "name": "Forest", "exits": []},
                 {"id": "3", "x": 7, "y": 5, "terrain": "FIELD", "f": 32.0, "name": "Trail", "exits": [("west", ["2"], [])] if way_in else []}]
        inputs = surface_bake.synthetic({"west": 0, "east": 12, "south": 0, "north": 12}, rooms, land=30.0)
        inputs["realised"] = ["2"]
        inputs["land_rooms"] = {"2": {"space": "s", "lift": 0.0}}
        planes = room_planes.solve(inputs, {}, set(), {}, say=lambda m: None, water_levels={"1": 36.0})
        return room_planes, {room: plane[0] for room, plane in planes.items()}

    def test_the_land_a_way_in_places_keeps_its_height_and_the_river_steps_under_it(self):
        rp, floor = self.solve(True)
        self.assertAlmostEqual(floor["2"], floor["3"], delta=0.05, msg="the land stands where its way in solves: %s" % floor)
        self.assertLess(floor["2"], 36.0 + rp.BANK_OVER, "no bank lifted it: %s" % floor)
        self.assertLessEqual(floor["1"], floor["2"] - rp.RIVER_BANK_UNDER + 1e-3, "the river stepped under the land: %s" % floor)

    def test_the_same_land_with_no_way_in_keeps_its_bank(self):
        rp, floor = self.solve(False)
        self.assertGreaterEqual(floor["2"], floor["1"] + rp.BANK_OVER - 0.05, "its bank: %s" % floor)
        self.assertAlmostEqual(floor["1"], 36.0, msg="the river stays: %s" % floor)


class WaterRound(unittest.TestCase):
    def test_no_corner_of_the_box(self):
        for box in ((100, 108, 40, 48), (2001, 2007, 513, 516), (6009, 6016, 2680, 2687)):
            m = water_core_mask(*box)
            self.assertEqual(m.shape, (box[3] - box[2], box[1] - box[0]))
            for corner in (m[0, 0], m[0, -1], m[-1, 0], m[-1, -1]):
                self.assertFalse(corner, "no cell corner: %s" % (box,))
            h, w = m.shape
            self.assertTrue(m[h // 2, w // 2] and m[(h - 1) // 2, (w - 1) // 2], "its middle is water")

    def test_it_wanders(self):
        """The outline of one room's water is not its neighbour's copy: the shapes of eight boxes in a row differ."""
        shapes = {water_core_mask(100 + 8 * k, 108 + 8 * k, 40, 48).tobytes() for k in range(8)}
        self.assertGreaterEqual(len(shapes), 6)
        m = water_core_mask(100, 108, 40, 48)
        rows = [int(r.sum()) for r in m]
        self.assertGreater(len(set(rows)), 2, "a rounded outline: its rows of different widths")


    def test_a_river_room_is_narrower(self):
        """A river reach's room stands smaller in its box than a lake's (the user at the River Bruinen: "disconnected lakes"), still
        rounded, with no corner of the box and its middle water."""
        for box in ((100, 108, 40, 48), (6009, 6016, 2680, 2687)):
            lake, river = water_core_mask(*box), water_core_mask(*box, river=True)
            self.assertLess(int(river.sum()), int(lake.sum()) * 0.6, "a river room's water is well under a lake room's: %s" % (box,))
            self.assertTrue(not (river & ~lake).any(), "and inside it")
            h, w = river.shape
            self.assertTrue(river[h // 2, w // 2], "its middle is water")
            self.assertFalse(river[0, 0] or river[0, -1] or river[-1, 0] or river[-1, -1])


class ChannelWander(unittest.TestCase):
    def test_a_river_in_a_row_is_no_band_of_one_width(self):
        from bake.planes import planes_faces as pf
        half = np.full((8, 64), 4.0)
        bank = np.full((8, 64), 0.6)
        out = pf.channel_half(half, bank, 1260, 3160)
        self.assertGreaterEqual(float(out.min()), 4.0 * pf.CHANNEL_WANDER_LEAST - 1e-6)
        self.assertLessEqual(float(out.max()), 4.0 * (pf.CHANNEL_WANDER_LEAST + pf.CHANNEL_WANDER) + 1e-6)
        edge = np.floor(out[4] / pf.UNIT)              # the bank's point off the line, along it
        self.assertGreaterEqual(len(set(edge.tolist())), 3, "the bank wanders along the river")
        canyon = pf.channel_half(half, np.full((8, 64), 3.0), 1260, 3160)
        self.assertTrue((canyon == 4.0).all(), "a canyon's walls keep their line")
        least = pf.channel_half(half, bank, 1260, 3160, 3.5)
        self.assertTrue((least == np.maximum(out, 3.5)).all(), "no wander takes a channel under its least")


def _river(wide, beside=0, deck=None, foot=5.0, cores=()):
    """Two rooms of water 64 points apart, along a row or (not `wide`) down a column, on land well over their level:
    carve_and_fill()'s wet points with the channel along the rows. `beside`: a second pair, that many points south, in no way joined. `deck`: columns of the window a bridge's deck lies over.
    `foot`: the second room's level, the first one's being 5. `cores`: (rows, columns) of dry rooms' cores in the window."""
    from bake.planes import planes_faces as pf
    H, W = (64, 96) if wide else (96, 64)
    ends = [(16, 32), (80, 32)] if wide else [(32, 16), (32, 80)]
    ways = ("east", "west") if wide else ("south", "north")
    rects = [(0.0, 0.0, 1.0, 1.0), (1.0, 0.0, 1.0, 1.0) if wide else (0.0, -1.0, 1.0, 1.0)]
    rooms = {r: {"rect": rects[k], "exits": [(ways[k], [o], "")], "terrain": "WATER", "name": "The River"}
             for k, (r, o) in enumerate((("1", "2"), ("2", "1")))}
    plates = {r: {"ci": 2000 + ends[k][0], "cj": 1000 + ends[k][1], "radii": [8.0]} for k, r in enumerate(("1", "2"))}
    if beside:
        for r, o, way, twin in (("1", "2", ways[0], "3"), ("2", "1", ways[1], "4")):
            rooms[twin] = {**rooms[r], "rect": (rooms[r]["rect"][0], -2.0, 1.0, 1.0), "exits": [(way, [str(int(o) + 2)], "")]}
            plates[twin] = {**plates[r], "cj": plates[r]["cj"] + beside}
    ids = sorted(rooms)
    C = types.SimpleNamespace(plate_index={r: k for k, r in enumerate(ids)}, rivers=[], falls=[], canyon_members=frozenset(),
                              canyon_halves={})
    decks = np.zeros((H, W), bool)
    if deck:
        decks[:, deck[0]:deck[1]] = True
    levels = {r: (foot if r in ("2", "4") else 5.0,) for r in ids}
    held = np.zeros((H, W), bool)
    for rows, cols in cores:
        held[slice(*rows), slice(*cols)] = True
    _out, wet, _lev, _info = pf.carve_and_fill(np.full((H, W), 10.0), (1000, 1000 + H, 2000, 2000 + W), rooms, ids, plates,
                                               levels, {r: "water" for r in ids},
                                               np.full((H, W), -1, np.int64), decks, C, {}, None, None, None, None,
                                               {"west": 0.0, "north": 6.0}, (held if cores else None, None))
    return wet if wide else wet.T


class ChannelMeander(unittest.TestCase):
    def test_a_straight_reach_draws_no_long_straight_shore(self):
        for wide in (True, False):
            wet = _river(wide)[:, 24:72]
            edges = straight = 0
            for side in (1, -1):
                rows = np.pad(wet, ((1, 1), (0, 0)))
                edge = rows & ~np.roll(rows, side, axis=0)
                for row in np.pad(edge, ((0, 0), (1, 1))).astype(np.int8):
                    step = np.diff(row)
                    runs = np.nonzero(step == -1)[0] - np.nonzero(step == 1)[0]
                    edges += int(runs.sum())
                    straight += int(runs[runs > 8].sum())
            self.assertLess(straight, 0.2 * edges, "shore straight for over one cell, of all the shore")
            self.assertTrue((wet.sum(0) >= 3).all(), "three wet points across")
            self.assertTrue(wet[32].all(), "the way from room to room stays wet")

    def test_two_bent_channels_side_by_side_keep_the_land_between(self):
        between = _river(True, 12)[32:45, 24:72]
        self.assertGreater((~between).sum(), 0.2 * between.size, "land between two channels that are not joined")

    def test_the_bend_dies_out_under_a_bridge_and_at_a_fall_s_lip(self):
        for what, made in (("under the deck", _river(True, deck=(44, 53))), ("at the lip", _river(True, foot=2.0))):
            self.assertTrue((made[:, 45:52] == made[:, 45:46]).all(), what + " the shore runs straight")
            self.assertFalse((made[:, 24:36] == made[:, 24:25]).all(), what + " only: further off it still bends")

    def test_the_bend_dies_out_between_dry_rooms_at_the_water(self):
        made = _river(True, cores=(((24, 29), (44, 53)), ((36, 41), (44, 53))))
        self.assertTrue((made[:, 45:52] == made[:, 45:46]).all(), "between the dry rooms the shore runs straight")
        self.assertFalse((made[:, 24:36] == made[:, 24:25]).all(), "further off it still bends")

    def test_two_bent_channels_side_by_side_leave_no_dry_speck(self):
        wet = _river(True, 9)
        dry = [p for p in _shut_in(wet) if len(p) <= 6]
        self.assertEqual(dry, [], "shut-in dry pieces of a few points")


def _shut_in(wet):
    """The dry pieces (4 ways) that water closes all round."""
    seen, out = wet.copy(), []
    H, W = wet.shape
    for start in zip(*np.nonzero(~wet), strict=True):
        if seen[start]:
            continue
        seen[start] = True
        stack, piece, open_ = [tuple(int(v) for v in start)], [], False
        while stack:
            j, i = stack.pop()
            piece.append((j, i))
            open_ |= j in (0, H - 1) or i in (0, W - 1)
            for y, x in ((j + 1, i), (j - 1, i), (j, i + 1), (j, i - 1)):
                if 0 <= y < H and 0 <= x < W and not seen[y, x]:
                    seen[y, x] = True
                    stack.append((y, x))
        if not open_:
            out.append(piece)
    return out


if __name__ == "__main__":
    unittest.main()
