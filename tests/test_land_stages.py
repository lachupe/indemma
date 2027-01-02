"""Each build stage that writes the land, on its own small made-up land (FEAT.643; bake/shared/land_mask.py is the one writer): the stage run
with the writer's settling switched off (the raw write the stage did before) leaves a lone needle or pit on craggy land; run as it is it
leaves none, and what the stage is there for stays: the floor, the threshold, the bed, the channel, the sheer face.

The land of each case is rough, with crags and hollows of two points across the edge of what the stage writes (astride()): none is a needle
or a pit before it.

    PYTHONPATH=tests python3 -m unittest test_land_stages
"""
import functools
import json
import os
import sys
import tempfile
import types
import typing
import unittest
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake import straight_faces  # noqa: E402
from bake.edges import door_sites  # noqa: E402
from bake.land import hand, horns, valleys  # noqa: E402
from bake.planes import abrupt_face, massifs, mouth_held, mouth_land, planes_join  # noqa: E402
from bake.shared import land_mask  # noqa: E402
from bake.shared.land_codecs import CUT_EAST  # noqa: E402
from bake.shared.needles import spikes_at  # noqa: E402
from bake.side_pieces import side_land  # noqa: E402
from bake.sockets import socket_fit, waterway  # noqa: E402
from bake.water import banks, bridges_under, dock_root, fall_cliff, water_bake, water_verdict  # noqa: E402

SEEDS = (1, 2, 3)
ROUGH = 0.95
CRAG = 4.0


def craggy(shape, base=0.0, seed=1, kind=np.float32):
    return (base + np.random.default_rng(seed).random(shape) * ROUGH).astype(kind)


def crags_across(land, moved, within=False, bare=None, high=CRAG):
    """`land` with crags and hollows of two points each, one of the two on a point the stage moves (`moved`: by how much) and one beside it that
    it does not move (`within`: that it moves less), the greatest difference first. None is a spike before the stage; after the raw write one
    of the two stands alone. `bare`: points that take none (water, a room's floor)."""
    out, free = land.copy(), np.zeros(land.shape, bool)
    free[2:-2, 2:-2] = True
    if bare is not None:
        free &= ~bare
    far, pairs = np.abs(moved), []
    for j, i in np.argwhere((far > 0) & free).tolist():
        beside = [(j + dj, i + di) for dj, di in ((0, 1), (1, 0), (0, -1), (-1, 0))]
        beside = [q for q in beside if free[q] and (far[q] > 0) == within and far[q] < far[j, i]]
        if beside:
            other = min(beside, key=lambda q: far[q])
            pairs.append((float(far[other] - far[j, i]), j, i, other))
    for _, j, i, other in sorted(pairs):
        if free[j, i] and free[other]:
            crag = high if moved[j, i] < 0 else -high
            out[j, i] += crag
            out[other] += crag
            free[max(j - 3, 0):j + 4, max(i - 3, 0):i + 4] = False
    return out


def crags_about(land, seed, bare=None, high=CRAG):
    """`land` with a crag or a hollow of two points in each 6 x 6 points, off `bare`."""
    out, rng = land.copy(), np.random.default_rng(seed + 100)
    for j in range(3, land.shape[0] - 4, 6):
        for i in range(3, land.shape[1] - 4, 6):
            dj, di = ((0, 1), (1, 0))[rng.integers(2)]
            if bare is None or not (bare[j, i] or bare[j + dj, i + di]):
                crag = high * rng.choice((-1, 1))
                out[j, i] += crag
                out[j + dj, i + di] += crag
    return out


def raw(stage, fine, seed):
    with mock.patch.object(land_mask, "_settle", return_value=None):
        return stage(fine, seed)


def new_spikes(before, after, cuts=None):
    """(needles, pits) of `after` that `before` has not at the same point."""
    j, i = np.mgrid[1:before.shape[0] - 1, 1:before.shape[1] - 1].reshape(2, -1)
    was, now = spikes_at(before, j, i), spikes_at(after, j, i, cuts=cuts)
    return tuple(int((n & ~b).sum()) for b, n in zip(was, now, strict=False))


class Stage(unittest.TestCase):
    """One stage, run with and without the settling."""

    def no_spike(self, stage, land, crags="beside", cuts=None, bare=None, high=CRAG):
        """`stage(fine, seed)` writes `fine` in place, `land(seed)` is the land before it; `crags`: laid across the edge of what the stage writes
        ("beside"), between points it writes ("within") or all over the land ("about"),
        or none (None: the land has its own), `high` units, never on `bare`. Returns [(before, after, what the stage gave)]."""
        alone, runs = 0, []
        for seed in SEEDS:
            before = land(seed)
            if crags == "about":
                before = crags_about(before, seed, bare, high)
            elif crags:
                first = before.copy()
                raw(stage, first, seed)
                before = crags_across(before, first.astype(np.float64) - before, crags == "within", bare, high)
            unsettled, after = before.copy(), before.copy()
            raw(stage, unsettled, seed)
            alone += sum(new_spikes(before, unsettled, cuts))
            given = stage(after, seed)
            self.assertEqual(new_spikes(before, after, cuts), (0, 0), "seed %d" % seed)
            runs.append((before, after, given))
        self.assertGreater(alone, 0, "the raw write makes a needle or a pit: the case")
        return runs


class Doors(Stage):
    def test_a_threshold_is_held_flat(self):
        box = {"west": 0, "east": 9, "south": 0, "north": 9}
        rooms = {"r": {"floor": 12.45, "core": [20, 22, 36, 38], "inset": [0, 0, 0, 0]}}
        door = door_sites.doors_of([{"space": "s", "room": "r", "side": "east", "display": "portal", "icon": "waymark", "cells": []}],
                                   {"r": (2.0, 4.5, 1.0, 1.0)})
        shape = (10 * door_sites.FINE,) * 2
        wet = np.zeros(shape, bool)
        for _, after, _ in self.no_spike(lambda fine, seed: door_sites.hold(fine, box, door, rooms, wet), lambda seed: craggy(shape, 14.27, seed), "within"):
            self.assertEqual(door_sites.faults(after, box, door, rooms, wet), [])


class Hills(Stage):
    def test_a_summit_keeps_its_top_and_the_held_land(self):
        box = {"west": 0, "east": 9, "south": -9, "north": 0}
        summit = [{"id": "LH.t", "at": (4.0, -4.0), "height": 12.0, "radius": 1.0, "steep": None}]
        keep = np.zeros((80, 80), bool)
        keep[36:42, 28:36] = True
        for before, after, _ in self.no_spike(lambda fine, seed: hand.hold_summits(fine, box, summit, 8, keep=keep), lambda seed: craggy((80, 80), 9.0, seed)):
            self.assertTrue((after[keep] == before[keep]).all())
            self.assertAlmostEqual(float(after.max()), 12.0, places=1)

    def test_a_horn_keeps_its_summit_and_the_held_land(self):
        box = {"west": -10, "north": 10}
        ends = (("E", 0.0, (4.0, 0.0)), ("N", 90.0, (0.0, 4.0)), ("SW", 225.0, (-3.0, -3.0)))
        row = {"id": "LH.H9", "at": [0.0, 0.0], "height": 60.0, "reach": 4.0, "face_angle": 66.0,
               "aretes": [{"name": name, "toward": toward, "points": [[0.0, 0.0, 60.0], [x, y, 32.0]], "ends_on": 7} for name, toward, (x, y) in ends]}
        keep = np.zeros((168, 168), bool)
        keep[60:66, 90:96] = True

        for before, after, (flat, values, _, _) in self.no_spike(
                lambda fine, seed: horns.lay_horns(fine, box, 8, [row], keep=keep), lambda seed: craggy((168, 168), 30.0, seed), "about", bare=keep):
            self.assertTrue((after[keep] == before[keep]).all())
            self.assertGreater(float(after.max()), 58.0)
            self.assertTrue((after.ravel()[flat] == values).all(), "the horn is held as it lies")

    def test_coarse_land_keeps_its_steps(self):
        rows, width, texels = 70, 90, 2
        blue = np.zeros((rows, width), np.uint8)
        blue[30:33, :] = 200
        box = {"west": 0, "north": rows // texels}
        row = {"id": "LH.H9", "at": [20.0, 10.0], "height": 60.0, "reach": 4.0, "face_angle": 66.0,
               "aretes": [{"name": "E", "toward": 0.0, "points": [[20.0, 10.0, 60.0], [24.0, 10.0, 32.0]], "ends_on": 7}]}

        def coarse(stage, flat, _):
            return stage(flat)
        for seed in SEEDS:
            land = crags_about(craggy((rows, width), 0.0, seed, np.float64) + 12.0 * (np.arange(rows) < 25)[:, None], seed)
            for stage in (lambda flat: valleys.carve_sides(flat, width, rows, blue, [(10, rows // texels - 5)], texels, box),
                          lambda flat: horns.lay_flat(flat, rows, width, box, texels, [row], {}, set())):
                got, unsettled = land.ravel().tolist(), land.ravel().tolist()
                self.assertTrue(stage(got))
                raw(functools.partial(coarse, stage), unsettled, seed)
                self.assertNotEqual(got, land.ravel().tolist())
                self.assertEqual(got, unsettled)

    def test_a_face_wanders_off_the_line_and_the_platform_stays(self):
        box = {"west": 0, "east": 1, "south": 0, "north": 0}
        plates = {"1": {"c": [0, 0], "kind": "blob"}, "2": {"c": [1, 0], "kind": "blob"}}
        owned = np.ones((1, 2), bool)
        hold = np.zeros((8, 16), bool)
        hold[:, 8:] = True
        for before, after, got in self.no_spike(lambda fine, seed: straight_faces.wander_off(fine, box, plates, owned, hold=hold),
                                                lambda seed: craggy((8, 16), 0.0, seed) + np.float32(12.0) * hold, bare=hold):
            self.assertEqual(got["runs"], 1)
            self.assertTrue((after[hold] == before[hold]).all())

    def test_a_face_that_wanders_takes_no_height_from_across_a_cut(self):
        box = {"west": 0, "east": 1, "south": 0, "north": 0}
        plates = {"1": {"c": [0, 0], "kind": "blob"}, "2": {"c": [1, 0], "kind": "blob"}}
        cuts = np.zeros((8, 16), np.uint8)
        cuts[:, 7] = CUT_EAST
        hold = np.zeros((8, 16), bool)
        hold[::2] = True
        for _before, _after, got in self.no_spike(lambda fine, seed: straight_faces.wander_off(fine, box, plates, np.ones((1, 2), bool), hold=hold, cuts=cuts),
                                                lambda seed: craggy((8, 16), 0.0, seed) + np.float32(12.0) * (np.arange(16) >= 8), None, cuts=cuts):
            self.assertEqual(got["runs"], 1)


class Water(Stage):
    def test_a_bed_under_a_deck_is_let_down_and_wet(self):
        box = {"west": 0, "north": 0}
        plates = {"7": {"kind": "bridge", "f": 0.1191, "c": [5.0, -5.0], "part": [16.0, 16.0], "along": "x"}}
        levels = np.array([np.nan, 0.0], np.float32)
        j0, j1, i0, i1 = bridges_under._cell_points(plates["7"], box, 8, (90, 90))

        def land(seed):
            fine = craggy((90, 90), 0.1191, seed, np.float16)
            fine[j0:j1, i0:i0 + 3] = -1.0
            return fine

        def stage(fine, seed):
            final = np.zeros(fine.shape, np.int32)
            final[j0:j1, i0:i0 + 3] = 1
            bridges_under.clear_under_decks(fine, final > 0, box, plates)
            bridges_under.wet_under_decks(fine, final, box, plates, levels)
            return final

        for _, after, final in self.no_spike(stage, land, "about"):
            cell = (slice(j0, j1), slice(i0, i1))
            self.assertFalse(((final[cell] == 0) & (after[cell] < -0.001)).any())
            self.assertTrue((after[cell][final[cell] == 1] <= -0.3).all())

    def test_the_ends_of_a_deck_rest_on_their_banks(self):
        box = {"west": -2, "north": 2}
        plates = {"115363": {"c": [0.0, 0.0], "f": 10.0, "kind": "bridge", "along": "x"}}

        def land(seed):
            fine = np.full((40, 40), 10.0, np.float16)
            fine[:, 16:24] = np.linspace(9.0, 2.0, 4).tolist() + np.linspace(2.0, 9.0, 4).tolist()
            return fine

        for _before, after, done in self.no_spike(lambda fine, seed: bridges_under.clear_under_decks(fine, None, box, plates, still=np.zeros(fine.shape, bool)), land, "about", high=1.6):
            self.assertGreater(done["115363"], 0)
            self.assertEqual(bridges_under.deck_ground_faults(after, None, box, plates)[0], {})

    def test_the_way_under_a_deck_opens(self):
        box = {"west": -2, "north": 2}
        plates = {"12139": {"c": [0.0, 0.0], "f": 3.0, "kind": "bridge"}, "12138": {"c": [1.0, 0.0], "f": 3.0, "kind": "bridge"},
                  "95762": {"c": [0.06, 0.0], "f": -2.0, "class": "mountains"}, "95761": {"c": [0.94, 0.0], "f": -2.0, "class": "mountains"}}
        floors = {"95762": -2.0, "95761": -2.0, "12140": 2.7}
        exits = {"95762": [("east", ["95761"])], "95761": [("west", ["95762"])],
                 "12139": [("east", ["12138"]), ("west", ["12140"])], "12138": [("west", ["12139"])]}

        def land(seed):
            fine = craggy((40, 40), 2.9, seed, np.float16)
            fine[18:22, 18:22] = fine[18:22, 26:30] = -2.0
            fine[17, 21:23] = 3.9, 4.5
            return fine

        for _before, after, _done in self.no_spike(lambda fine, seed: bridges_under.open_under_decks(fine, None, box, plates, floors, exits), land, None):
            self.assertTrue((after[18:22, 18:30] == -2.0).all(), "the floors and the way between them")

    def test_a_drop_under_a_fall_is_cut_and_the_room_stays(self):
        box, rows, held = {"west": 0, "north": 10}, {"1": {"floor": 100.0}, "2": {"floor": 100.0}}, np.zeros((128, 128), bool)
        held[40:44, 52:56] = True
        inputs = {"deathtraps": ["2"], "map": {"1": {"name": "A Peak", "desc": "", "exits": [("north", ["2"], [])]},
                                               "2": {"name": "Falling down a Cliff", "desc": "You fall.", "exits": []}},
                  "specs": [{"id": "1", "rect": (4.5, 4.5, 1.0, 1.0)}, {"id": "2", "rect": (4.5, 5.5, 1.0, 1.0)}]}

        def stage(fine, seed):
            fall_cliff.cut_again(fine, box, inputs, rows, {"1"}, held)
            planes_join.no_lone_tops(fine, box, inputs, rows, {"1"}, held)

        for before, after, _ in self.no_spike(stage, lambda seed: craggy((128, 128), 99.0, seed)):
            self.assertTrue((after[held] == before[held]).all())
            self.assertLessEqual(after[36, 44], 100.0 - fall_cliff.DROP)

    def test_a_closed_side_has_its_bank(self):
        box = {"west": 0, "east": 3, "south": 0, "north": 3}
        final = np.zeros((32, 32), np.int32)
        final[8:16, 8:16] = 1
        inputs = {"map": {"1": {"name": "River", "terrain": "WATER", "exits": []}}, "specs": [{"id": "1", "rect": [0.5, 1.5, 1.0, 1.0], "f": 0.0}],
                  "info": {}, "deathtraps": [], "bridges": [], "open_sides": []}
        plates = {"1": {"c": [1.0, 2.0], "f": 0.0, "water": 0.0}}

        def stage(fine, seed):
            doc = {"rooms": {"1": 1}, "reaches": [{"id": 1, "level": 0.0, "rooms": ["1"]}], "checks": {}}
            left = final.copy()
            water_bake.closed_side_banks(fine, left, doc, inputs, box, plates, [], say=lambda _: None)
            return left > 0

        for _before, after, wet in self.no_spike(stage, lambda seed: np.where(final > 0, np.float32(-1.0), craggy((32, 32), 0.0, seed)), "within", bare=final > 0):
            self.assertGreater(int(wet.sum()), 10)
            self.assertTrue((after[wet] == -1.0).all())
            self.assertGreater(float(after[17, 9:15].min()), water_verdict.CLOSED_BANK - 0.5)

    def test_a_bank_beside_water_keeps_over_the_sheet(self):
        final = np.zeros((48, 48), np.int32)
        final[20:28, :] = 1
        sheet = np.where(final > 0, np.float32(5.0), np.float32(np.nan))
        held = np.zeros((48, 48), bool)

        def land(seed):
            return np.where(final > 0, np.float16(4.0), craggy((48, 48), 4.0, seed, np.float16))

        for _before, after, _ in self.no_spike(lambda fine, seed: banks._pass(fine, final, sheet, held, fine.copy(), np.zeros(2, bool)), land, bare=final > 0):
            self.assertTrue((after[final > 0] == 4.0).all())
            self.assertGreaterEqual(float(after[[19, 28]].min()), 5.0)

    def test_a_shore_point_alone_over_a_deep_bed_keeps_over_the_sheet(self):
        final = np.ones((48, 48), np.int32)
        final[24, 24] = final[10, 10:30] = 0
        final[:, :8] = 0
        sheet = np.where(final > 0, np.float32(9.0), np.float32(np.nan))
        land = np.where(final > 0, np.float16(7.5), np.float16(8.3))
        self.assertGreater(banks.settle(land, final, sheet, np.zeros(final.shape, bool))["raised"], 0)
        self.assertGreaterEqual(float(land[(final == 0) & banks.near_water(final > 0)].min()), 9.0)


class Docks(Stage):
    BOX: typing.ClassVar = {"west": 0, "east": 6, "south": -1, "north": 5}

    def test_the_land_at_a_docks_root_lets_down_over_its_bank(self):
        wet, keep = np.zeros((48, 48), bool), np.zeros((48, 48), bool)
        wet[:, 24:] = True
        bank = np.full((48, 48), np.nan, np.float32)
        bank[:, 22:24] = 4.5

        def stage(fine, seed):
            return dock_root.wander(fine, wet, self.BOX, 16, 24, 24, 32, 4.25, keep, water_verdict._land_sides, bank=bank)

        for _before, after, n in self.no_spike(stage, lambda seed: np.where(wet, np.float32(3.0), craggy((48, 48), 5.0, seed)), bare=wet):
            self.assertGreater(n, 0)
            self.assertTrue((after[wet] == 3.0).all())
            self.assertGreaterEqual(float(after[:, 22:24].min()), 4.5)

    def test_a_docks_land_becomes_its_water(self):
        plates = {"7": {"c": [2.0, 2.0], "part": [16.0, 16.0], "f": 1.0, "kind": "dock"}, "8": {"c": [3.0, 2.0], "part": [16.0, 16.0], "f": 0.0}}
        doc = {"docks": [{"room": "7", "water_room": "8", "reach": 1, "floor": 1.0, "level": 0.0}], "rooms": {"8": 1},
               "reaches": [{"id": 1, "level": 0.0}], "steps": []}

        def stage(fine, seed):
            final = np.zeros((56, 56), np.int32)
            final[:, 32:] = 1
            made = water_verdict.dock_decks(fine, final, self.BOX, plates, doc)
            return final, made

        def land(seed):
            fine = craggy((56, 56), 0.6, seed)
            fine[:, 32:] = -1.0
            return fine

        for _before, after, (final, made) in self.no_spike(stage, land):
            self.assertGreater(made["7"], 0)
            self.assertTrue((after[final > 0] <= -water_verdict.SHEET_BED + 1e-3).all())


class Held(Stage):
    def guard(self):
        held = np.zeros((40, 40), bool)
        held[10:30, 18:22] = True
        flat = np.flatnonzero(held)
        guard = abrupt_face.Guard(held.shape, flat, np.full(flat.size, 30.0), np.full(flat.size, abrupt_face.LIP), np.zeros(flat.size, bool))
        guard.still = np.zeros(held.shape, bool)
        return held, guard

    def test_a_sheer_face_is_put_back_and_the_land_beside_gives_way(self):
        held, _ = self.guard()
        for _before, after, n in self.no_spike(lambda fine, seed: self.guard()[1].hold(fine, "a pass"), lambda seed: craggy((40, 40), 20.0, seed)):
            self.assertEqual(n, int(held.sum()))
            self.assertTrue((after[held] == 30.0).all())

    def test_the_floors_and_shores_beside_a_held_face_never_move(self):
        held, guard = self.guard()
        guard.still = np.ones(held.shape, bool)
        fine = crags_across(craggy((40, 40), 20.0), np.where(held, 10.0, 0.0))
        before = fine.copy()
        guard.hold(fine, "a pass")
        self.assertTrue((fine[~held] == before[~held]).all())
        self.assertTrue((fine[held] == 30.0).all())

    def test_a_held_face_beside_a_mouths_land_keeps_its_height(self):
        faces, mouth, channels = (types.SimpleNamespace(mask=np.zeros((40, 48), bool), still=None) for _ in range(3))
        mouth.mask[12:16, 20:26] = True
        faces.mask[13, 26] = True
        still = np.zeros((40, 48), bool)
        still[0] = True
        planes_join.hold_apart(still, faces, mouth, channels)

        def put_back(fine, held, height):
            land_mask.hold_points(fine, *np.nonzero(held.mask), np.full(int(held.mask.sum()), height), held.mask, held.still)
        fine = np.full((40, 48), 17.0, np.float32)
        fine[mouth.mask] = 19.5
        put_back(fine, faces, 20.0)
        put_back(fine, mouth, 12.0)
        self.assertEqual(float(fine[13, 26]), 20.0)
        self.assertTrue((fine[mouth.mask] == 12.0).all())
        self.assertTrue(channels.still[mouth.mask].all() and channels.still[faces.mask].all() and faces.still[0].all() and mouth.still[0].all())

    def test_a_mouths_land_is_put_back(self):
        with tempfile.TemporaryDirectory() as tmp:
            with open(os.path.join(tmp, mouth_land.SEATS), "w") as handle:
                json.dump({"seats": {}, "unlaid": {}, "moved_others": 0, "tilted": [], "laid": {"100:north": "10:20-30 11:20-30 12:20-30"}}, handle)
            laid = np.full((40, 48), 15.0, np.float32)
            mouth = mouth_held.Held(tmp, laid)
            mouth.still, mask = np.zeros(laid.shape, bool), mouth.mask
            for _before, after, _ in self.no_spike(lambda fine, seed: mouth.hold(fine, "banks"), lambda seed: craggy(laid.shape, 18.0, seed)):
                self.assertTrue((after[mask] == 15.0).all())

    def test_a_gems_bed_is_held_at_its_level(self):
        row = {"id": "gem.t", "laid": True, "drawn": True, "rooms": {"5": "away"}, "centre": [1.5, -1.5], "half": [6.0, 4.0], "turn": 0.0, "level": 12.0}
        bed = socket_fit.bed_mask([row], (32, 32), 0, 0, 8)
        still = np.zeros(bed.shape, bool)
        for _before, after, _ in self.no_spike(lambda fine, seed: socket_fit.hold_beds([row], fine, 0, 0, 8, still=still), lambda seed: craggy((32, 32), 10.0, seed)):
            self.assertTrue((after[bed] == 12.0).all())

    def test_a_gems_channel_keeps_its_bed(self):
        row = dict(id="river-town", laid=True, centre=[2.5, -2.5], level=5.0, half=[20.0, 20.0], rooms={"7": "away"}, drawn=True,
                   waterway=dict(path=[[-32, 0], [-16, 0], [0, 0], [16, 0], [32, 0]], width=5.2, inlet="1", outlet="2",
                                 openings=[dict(vertex=1, side="west", crown=3.0), dict(vertex=3, side="east", crown=3.0)]))
        waterway.settle([dict(id="river-town", waterway=row["waterway"])], [row], {"1": 3.0, "2": 2.0})
        channels = waterway.Held([row], (48, 48), 0, 0, 8)
        channels.still = np.zeros((48, 48), bool)
        for before, after, _ in self.no_spike(lambda fine, seed: channels.hold(fine), lambda seed: craggy((48, 48), 9.0, seed, np.float64)):
            raw_bed = before.copy()
            raw(lambda fine, seed: channels.hold(fine), raw_bed, 0)
            self.assertTrue((after[channels.mask] <= raw_bed[channels.mask] + 1e-9).all())

    def test_a_way_through_a_side_keeps_the_held_points(self):
        held = np.zeros((48, 48), bool)
        held[20:24, 30:34] = True
        way = {"cx": 40.0, "cy": -40.0, "ax": 1.0, "ay": 0.0}

        def stage(fine, seed):
            land = side_land.Fine(fine, 0, 0, per=8, held=held)
            orig = {}
            side_land.lay(land, way, 12.0, np.full(len(side_land.ts(12.0)), 8.0), orig)
            return land, orig

        for before, after, (land, orig) in self.no_spike(stage, lambda seed: craggy((48, 48), 10.0, seed)):
            self.assertTrue((after[held] == before[held]).all())
            land.fine = after.copy()
            side_land.restore(land, orig)
            self.assertTrue(np.array_equal(land.fine, before), "a way taken back gives the land back")


class CutFaces(Stage):
    def test_a_cut_step_keeps_its_sheer_face(self):
        shape, win = (40, 40), (10, 30, 10, 30)
        bits = np.zeros((20, 20), np.uint8)
        bits[:, 9] = CUT_EAST
        cuts = np.zeros(shape, np.uint8)
        cuts[10:30, 10:30] = bits
        owner = np.full((20, 20), "")
        report = {"edges": 20, "height_mean": 10.0, "moved_points": 200}

        def step(st, sub):
            new = sub.copy()
            new[:, :10] += np.float32(5.0)
            new[:, 10:] -= np.float32(5.0)
            return new, bits, report

        def stage(fine, seed):
            st = types.SimpleNamespace(win=win, keep=np.zeros((20, 20), bool), owner=owner, sides=[], info={}, hi="1", lo="2", step=10.0)
            with mock.patch.object(massifs, "lay_step", step), mock.patch.object(massifs, "rock_texels", return_value=None):
                massifs.apply_steps([st], fine, np.zeros(shape, np.uint8), None, {"rooms": {}}, say=lambda _: None)

        for _before, after, _ in self.no_spike(stage, lambda seed: craggy(shape, 20.0, seed), cuts=cuts):
            self.assertGreater(float((after[12:28, 19] - after[12:28, 20]).min()), 5.0)


if __name__ == "__main__":
    unittest.main()
