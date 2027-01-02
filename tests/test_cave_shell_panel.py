import functools
import os
import pickle
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.cave_shell import field, mesh, panel, secrets, step, ways  # noqa: E402
from bake.cave_shell import rooms as R  # noqa: E402
from bake.shared import grid  # noqa: E402
from bake.ways import way_records  # noqa: E402

OVER, UNDER, BESIDE = "1", "2", "3"
DOWN, UP = (OVER, "down"), (UNDER, "up")
FLOORS = {OVER: 4.0, UNDER: 0.0}
STOREYS = {OVER: 0, UNDER: -1}
SPOT = (162.0, 162.0)
HALF = panel.seat_half()
EDGE = {"a": OVER, "b": UNDER, "dir_a": "down", "dir_b": "up", "passage": "vertical", "key": "1:down|2:up", "door": {"leaf": panel.LEAF, "secret": True}}


def end(far, facing):
    return {"at": [1.0, 1.0], "facing": facing, "size": [2.2, 2.2], "way": "water", "far": far, "placed_by": "shell", "shell_rule": True, "ground": False,
            "arrow": False, "reach": 8.6, "footprint_off": [-1.1, -1.1, 1.1, 1.1], "opening_off": [-0.3, -0.3, 0.3, 0.3], "arrow_off": [-1.35, 0.0]}


def records():
    return {"schema": 1, "ends": {OVER: {"down": end(UNDER, 90.0)}, UNDER: {"up": end(OVER, 270.0)}}}


def place(leaf=panel.LEAF, floors=None):
    """A rapid of storey 0 over a room under water of storey -1, a hidden way between them; a cave of storey 1 lies level beside the rapid."""
    at = floors or FLOORS
    made = {OVER: R.Room(OVER, "Aqueduct", "RAPIDS", 9.0, 9.0, 2.0, 2.0, 0, at[OVER], "", "natural", True),
            UNDER: R.Room(UNDER, "Chamber", "UNDERWATER", 9.0, 9.0, 2.0, 2.0, -1, at[UNDER], "", "natural", True),
            BESIDE: R.Room(BESIDE, "Cavern", "CAVERN", 11.0, 9.5, 1.0, 1.0, 1, at[OVER] - grid.LEVEL_HEIGHT, "", "natural", False)}
    held = R.Place("test", made)
    held.stubs.append((BESIDE, (-1, 0), "open", OVER))
    R.spot_ways(held, records(), {DOWN, UP})
    ways.seat({storey: field.StoreyField(held, storey) for storey in held.storeys()}, held)
    ways.floor_rises(held)
    panel.fit(held, [dict(EDGE, door=dict(EDGE["door"], leaf=leaf))])
    return held


@functools.cache
def patch(way):
    """(its field, its parts before the cut, its parts) of the patch of the hidden way `way`."""
    held = R.seen_from(place(), STOREYS[way[0]])
    main = field.StoreyField(held, STOREYS[way[0]])
    f, box, far, _sharp = secrets.field_with(held, (way,), main)
    whole = mesh.open_voids(mesh.build(f), f)
    whole["floor"] = secrets.meet_floor(whole["floor"], f, main, box, far)
    return f, whole, panel.opened(ways.opened(whole, panel.withheld(f.place), STOREYS[way[0]]), f.place, STOREYS[way[0]])


def crossings(part, x, y):
    """The heights at which the upright line through plan point (x, y) meets the triangles of `part`."""
    v, _n, tri = part
    tri = np.asarray(tri).reshape(-1, 3)
    plan = np.stack([v[:, 0], -v[:, 2]], axis=1)[tri]
    a, b, c = plan[:, 0], plan[:, 1], plan[:, 2]
    whole = panel.cross(b - a, c - a)
    flat = np.abs(whole) < 1e-9
    safe = np.where(flat, 1.0, whole)
    p = np.array([x, y])
    weights = np.stack([panel.cross(b - p, c - p), panel.cross(c - p, a - p), panel.cross(a - p, b - p)], axis=1) / safe[:, None]
    hit = ~flat & (weights >= 0.0).all(axis=1)
    return sorted((weights[hit] * v[tri[hit], 1]).sum(axis=1).round(3).tolist())


def scan(half, count=23):
    """Plan points over the square `half` about the spot, off the lines of any grid."""
    line = np.linspace(-half, half, count) + 0.0037
    return [(SPOT[0] + x, SPOT[1] + y) for x in line for y in line + 0.0021]


def inside(x, y, half):
    return max(abs(x - SPOT[0]), abs(y - SPOT[1])) < half


class TheNumbers(unittest.TestCase):
    def test_the_leaf_closes_the_shaft_and_leaves_it_whole(self):
        self.assertEqual((panel.SIDE, panel.BEVEL), (2.2, 0.033))
        self.assertLessEqual(panel.BEVEL, 0.035)
        self.assertGreater(panel.SIDE / 2.0 - panel.shaft_half(), 2.0 * panel.BEVEL)
        self.assertGreater(panel.seat_half(), panel.SIDE / 2.0)
        self.assertGreater(panel.travel() - panel.SIDE / 2.0, panel.seat_half())


class OneShaft(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.place = place()
        cls.held = {way: cls.place.way_spots[way]["panel"] for way in (DOWN, UP)}

    def test_both_ends_hold_the_one_leaf_at_one_height(self):
        rise = (STOREYS[OVER] - STOREYS[UNDER]) * grid.LEVEL_HEIGHT + FLOORS[OVER] - FLOORS[UNDER]
        down, up = self.held[DOWN], self.held[UP]
        self.assertAlmostEqual(down["top"] + rise, up["top"], places=2)
        self.assertEqual([down[name] for name in ("side", "bevel", "thick", "travel")], [up[name] for name in ("side", "bevel", "thick", "travel")])

    def test_it_lies_under_the_whole_bed_it_slides_below(self):
        f = patch(DOWN)[0]
        top = FLOORS[OVER] + self.held[DOWN]["top"]
        x, y = np.array([(SPOT[0] + dx, SPOT[1] + dy) for dx in np.linspace(-1.1, 1.1 + panel.travel(), 41) for dy in np.linspace(-1.1, 1.1, 23)]).T
        bed = panel.bed_at(f, x, y)
        self.assertGreater(float(bed.min()), top)
        self.assertLess(float(bed.max()) - top, 0.35)

    def test_both_ends_stand_where_their_records_put_them(self):
        for way in (DOWN, UP):
            self.assertEqual(self.place.rooms[way[0]].way_frame.in_plan(self.place.way_spots[way]["at"]), SPOT)

    def test_each_dark_end_lies_out_of_the_other_rooms_view(self):
        rise = grid.LEVEL_HEIGHT + FLOORS[OVER] - FLOORS[UNDER]
        down, up = self.held[DOWN], self.held[UP]
        self.assertLess(up["far"], down["top"] + rise)
        self.assertGreater(up["far"], down["under"] + rise)
        f = patch(UP)[0]
        ceiling = panel.roof_at(f, np.array([SPOT[0]]), np.array([SPOT[1]]))[0]
        self.assertGreaterEqual(down["far"] + rise + 0.01, ceiling - FLOORS[UNDER])

    def test_rock_lies_between_the_leaf_and_the_chamber(self):
        self.assertGreater(self.held[DOWN]["under"] - self.held[DOWN]["far"], panel.CLEAR)

    def test_ends_that_leave_no_rock_are_refused(self):
        with self.assertRaisesRegex(ValueError, "of rock under its leaf"):
            place(floors={OVER: 1.2, UNDER: 0.0})

    def test_a_way_with_any_other_leaf_has_no_panel(self):
        for anchor in place(leaf="trapdoor").way_spots.values():
            self.assertNotIn("panel", anchor)


class TheBed(unittest.TestCase):
    """The upper room's patch: bed round the rebate, the ledge in it, the shaft inside that."""

    @classmethod
    def setUpClass(cls):
        cls.f, cls.whole, cls.parts = patch(DOWN)
        held = cls.f.place.way_spots[DOWN]["panel"]
        cls.ledge, cls.end = (round(FLOORS[OVER] + held[name], 3) for name in ("under", "far"))

    def below(self, x, y):
        return [h for name in ("floor", "walls", "lid") if name in self.parts for h in crossings(self.parts[name], x, y) if h < FLOORS[OVER] + 1.0]

    def test_a_straight_look_down_meets_one_surface_everywhere(self):
        for x, y in scan(2.0):
            met = self.below(x, y)
            self.assertEqual(len(met), 1, (x, y, met))
            if inside(x, y, panel.shaft_half() - 0.01):
                self.assertAlmostEqual(met[0], self.end, places=2)
            elif inside(x, y, HALF - 0.01) and not inside(x, y, panel.shaft_half() + 0.01):
                self.assertAlmostEqual(met[0], self.ledge, places=2)

    def test_the_bed_outside_the_rebate_is_what_it_was(self):
        for x, y in scan(3.0, 31):
            if not inside(x, y, HALF + 0.01):
                before, after = crossings(self.whole["floor"], x, y), crossings(self.parts["floor"], x, y)
                self.assertEqual(len(before), len(after), (x, y))
                self.assertLess(max(abs(a - b) for a, b in zip(before, after, strict=True)), 0.03, (x, y))

    def test_the_rebate_is_as_deep_as_the_bed_and_the_leaf_ask(self):
        rim = [h for x, y in scan(HALF + 0.2, 41) if not inside(x, y, HALF + 0.02) for h in crossings(self.parts["floor"], x, y)]
        self.assertGreater(min(rim) - self.ledge, panel.THICK)
        self.assertLess(max(rim) - self.ledge, panel.THICK + 0.35)

    def test_no_edge_of_the_cut_is_loose(self):
        for found, before in zip(mesh.loose_edges(self.f, self.parts), mesh.loose_edges(self.f, self.whole), strict=True):
            self.assertEqual(len(found), len(before))


class TheChambersCeiling(unittest.TestCase):
    """The lower room's patch: its ceiling whole but for the shaft."""

    @classmethod
    def setUpClass(cls):
        cls.f, cls.whole, cls.parts = patch(UP)
        cls.end = round(FLOORS[UNDER] + cls.f.place.way_spots[UP]["panel"]["far"], 3)

    def test_a_straight_look_up_meets_the_ceiling_or_the_shafts_end(self):
        for x, y in scan(1.6):
            met = [h for name in ("ceiling", "walls_high", "lid") if name in self.parts for h in crossings(self.parts[name], x, y)]
            self.assertTrue(met, (x, y))
            if inside(x, y, panel.shaft_half() - 0.01):
                self.assertAlmostEqual(min(met), self.end, places=2)
            elif not inside(x, y, panel.shaft_half() + 0.01):
                self.assertLess(min(met), self.end - panel.CLEAR)

    def test_no_edge_of_the_cut_is_loose(self):
        for found, before in zip(mesh.loose_edges(self.f, self.parts), mesh.loose_edges(self.f, self.whole), strict=True):
            self.assertEqual(len(found), len(before))


class WhatTheRestOfTheBakeSees(unittest.TestCase):
    def test_the_tiles_are_the_same_with_and_without_the_panel(self):
        made = []
        for leaf in (panel.LEAF, "trapdoor"):
            held = place(leaf=leaf)
            loaded, spots = pickle.dumps(held), held.way_spots
            made.append([step.tiles_task(loaded, spots, storey, step.brows_task(loaded, spots, storey), ()) for storey in (-1, 0)])
        self.assertEqual(pickle.dumps(made[0]), pickle.dumps(made[1]))

    def test_the_way_records_of_both_ends_hold_the_leaf_and_nothing_of_the_rock(self):
        doc = records()
        way_records.set_shell(doc, ways.seated(place()))
        for room, direction in (DOWN, UP):
            self.assertEqual(set(doc["ends"][room][direction]["panel"]), set(panel.RECORD))

    def test_a_way_is_the_patch_of_its_own_storey_alone(self):
        held = place()
        self.assertIn(OVER, R.seen_from(held, 1).banks)
        found = {storey: secrets.hidden_ways(R.seen_from(held, storey), storey) for storey in (-1, 0, 1)}
        self.assertEqual(found, {-1: [UP], 0: [DOWN], 1: []})


if __name__ == "__main__":
    unittest.main()
