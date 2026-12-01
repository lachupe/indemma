"""A gem model checked against its specification (tools/gem_spec.py; the user, 2026-11-22: "specify a model so that what comes back fits"):
  - the spec of a row puts each exit on the wall its side falls on when the front faces the main way, the other walls solid, and its prompt
    says every solid wall strongly;
  - the mesh's open gaps are found at walking height on each wall, at their offset and width (made-up stakes, no model file);
  - a model like the spec passes; an opening the spec has not (the orc camp's second side gap) FAILs with a plug as its remedy, a missing
    one with a regeneration; a model that fits after a quarter turn passes at that turn; a footprint off by more than a tenth FAILs; a shut
    way whose leaf is painted into the mesh (no `leaf_<dir>_<room>` node) FAILs with the cut (S7) as its remedy.

    python3 -m unittest tests.test_gem_spec
"""
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))

import gem_spec  # noqa: E402


def row(**more):
    r = {"id": "gem.camp", "size": [12.0, 12.0], "exits": [
        {"key": "1 east", "side": "W", "way": "gate", "size": "large", "leaf": "double", "main": True},
        {"key": "2 west", "side": "E", "way": "gate", "size": "large", "leaf": "double"},
        {"key": "3 north", "side": "S", "way": "opening", "size": "large", "leaf": "none"}]}
    r.update(more)
    return r


def stakes(gaps):
    """A 12 m square ring of stakes 0.3 m apart, 3 m tall, its walls on the footprint's edge, with open gaps: {wall: [(at, width)]} (`at` in
    the gem's own frame, as gem_spec reads it)."""
    tris = []

    def stake(x, z):
        tris.append([[x - 0.1, 0.0, z], [x + 0.1, 0.0, z], [x, 3.0, z]])

    for k in np.arange(-6.0, 6.01, 0.3):
        for wall, (x, z) in (("front", (k, 6.0)), ("back", (k, -6.0)), ("right", (6.0, k)), ("left", (-6.0, k))):
            at = -x if wall in ("front", "back") else z
            if any(abs(at - a) < w / 2.0 for a, w in gaps.get(wall, ())):
                continue
            stake(x, z)
    return np.array(tris, float)


class Spec(unittest.TestCase):
    def test_each_exit_on_its_wall_the_rest_solid(self):
        spec = gem_spec.spec_of(row())
        self.assertEqual([o["exit"] for o in spec["walls"]["front"]], ["1 east"], "the main way's wall is the front")
        self.assertEqual([o["exit"] for o in spec["walls"]["back"]], ["2 west"])
        self.assertEqual([o["exit"] for o in spec["walls"]["right"]], ["3 north"], "south of a front facing west is its right")
        self.assertEqual(spec["walls"]["left"], [])
        self.assertTrue(spec["walls"]["front"][0]["shut"] and spec["walls"]["right"][0]["kind"] == "gap")
        lines = gem_spec.prompt_lines(spec)
        self.assertTrue(any("left wall is one unbroken wall with no gate, door, gap or opening" in line for line in lines))
        self.assertTrue(any("12 m by 12 m" in line for line in lines))


class Measure(unittest.TestCase):
    def test_gaps_found_at_their_offset_and_width(self):
        tris = stakes({"right": [(0.5, 2.0)], "front": [(-2.0, 1.5)]})
        right = gem_spec.wall_gaps(tris, "right")
        self.assertEqual(len(right), 1)
        self.assertAlmostEqual(right[0]["at"], 0.5, delta=0.3)
        self.assertAlmostEqual(right[0]["width"], 2.0, delta=0.4)
        front = gem_spec.wall_gaps(tris, "front")
        self.assertEqual(len(front), 1)
        self.assertAlmostEqual(front[0]["at"], -2.0, delta=0.3)
        self.assertEqual(gem_spec.wall_gaps(tris, "left"), [], "a solid wall has none")


LEAVES = ["leaf_east_1", "leaf_west_2"]       # the shut ways' leaf nodes (tools/blender/door_leaves.py): the row's two gates open


def got(walls, size=(12.0, 12.0), leaves=LEAVES):
    full = {w: [] for w in gem_spec.WALLS}
    full.update(walls)
    return {"size": list(size), "height": 5.0, "walls": full, "leaves": list(leaves)}


GATE = {"kind": "gate", "shut": True, "width": 2.2, "at": 0.0, "from": "gem block"}
GAP = {"kind": "gap", "shut": False, "width": 1.7, "at": 0.1, "from": "mesh"}


class Check(unittest.TestCase):
    spec = gem_spec.spec_of(row())

    def test_a_model_like_its_spec_passes(self):
        q, rows, fails = gem_spec.check(self.spec, got({"front": [GATE], "back": [GATE], "right": [dict(GAP, width=2.4)]}))
        self.assertEqual((q, fails), (0, 0), gem_spec.table(rows))

    def test_an_opening_the_spec_has_not_fails_with_a_plug(self):
        q, rows, fails = gem_spec.check(self.spec, got({"front": [GATE], "back": [GATE], "right": [dict(GAP, width=2.4)],
                                                        "left": [dict(GAP, width=2.4)]}))
        self.assertEqual(fails, 1)
        bad = [r for r in rows if r[3] == "FAIL"]
        self.assertEqual(bad[0][1], "solid")
        self.assertIn("plug", bad[0][4])

    def test_a_missing_opening_fails_with_a_regeneration(self):
        q, rows, fails = gem_spec.check(self.spec, got({"front": [GATE], "back": [GATE], "left": [], "right": []}))
        self.assertGreaterEqual(fails, 1)
        self.assertTrue(any(r[3] == "FAIL" and "regenerate" in r[4] for r in rows))

    def test_a_shut_gate_the_mesh_cannot_see_is_measured_not_failed(self):
        _q, rows, fails = gem_spec.check(self.spec, got({"right": [dict(GAP, width=2.4)]}))
        self.assertEqual(fails, 0)
        self.assertEqual(sum(1 for r in rows if r[3] == "measure"), 2, "the two shut gates: read from the elevations")

    def test_a_turned_model_passes_at_its_turn(self):
        q, rows, fails = gem_spec.check(self.spec, got({"left": [GATE], "right": [GATE], "front": [dict(GAP, width=2.4)]}))
        self.assertEqual(fails, 0, gem_spec.table(rows))
        self.assertNotEqual(q, 0)

    def test_the_footprint_is_checked(self):
        _q, rows, fails = gem_spec.check(self.spec, got({"front": [GATE], "back": [GATE], "right": [dict(GAP, width=2.4)]}, size=(9.0, 12.0)))
        self.assertEqual(fails, 1)
        self.assertTrue(next(r for r in rows if r[0] == "footprint x")[3] == "FAIL")

    def test_a_model_that_fills_too_little_of_its_bed_fails(self):
        spec = dict(self.spec, bed=[32.0, 16.0], scale=1.0)        # gem.fornost: 20.33 m of a 32 m bed
        _q, rows, fails = gem_spec.check(spec, got({"front": [GATE], "back": [GATE], "right": [dict(GAP, width=2.4)]}, size=(20.33, 15.0)))
        bad = [r for r in rows if r[3] == "FAIL"]
        self.assertTrue(any(r[0] == "fills its bed x" for r in bad), gem_spec.table(rows))
        self.assertFalse(any(r[0] == "fills its bed z" for r in bad))

    def test_a_gate_too_narrow_at_the_rows_scale_fails(self):
        spec = dict(self.spec, scale=0.5)
        _q, rows, fails = gem_spec.check(spec, got({"front": [GATE], "back": [GATE], "right": [dict(GAP, width=2.4)]}))
        self.assertTrue(any(r[3] == "FAIL" and "too narrow" in r[4] for r in rows), gem_spec.table(rows))

    def test_a_shut_way_with_its_leaf_painted_into_the_mesh_fails(self):
        # (the Blackened Outpost's west gate, MAPEDIT.1089: shut leaves baked into the model, no node the game can swing)
        _q, rows, fails = gem_spec.check(self.spec, got({"front": [GATE], "back": [GATE], "right": [dict(GAP, width=2.4)]}, leaves=["leaf_west_2"]))
        self.assertEqual(fails, 1, gem_spec.table(rows))
        bad = next(r for r in rows if r[3] == "FAIL")
        self.assertIn("1 east", bad[0])
        self.assertEqual(bad[2], "none: the leaf is painted into the mesh")
        self.assertIn("leaf_east_1", bad[4])
        self.assertIn("S7", bad[4])

    def test_an_accepted_fail_counts_only_for_its_exact_measure(self):
        spec = dict(self.spec, bed=[20.0, 8.0], scale=1.0)
        model = got({"front": [GATE], "back": [GATE], "right": [dict(GAP, width=2.4)]})
        _q, rows, fails = gem_spec.check(spec, model)
        row = next(r for r in rows if r[0] == "fills its bed x" and r[3] == "FAIL")
        entry = {"check": row[0], "has": row[2], "by": "the user", "date": "2026-11-22", "words": "accept for now"}
        _q, kept, left = gem_spec.check(dict(spec, accepted=[entry]), model)
        self.assertEqual(left, fails - 1)
        self.assertEqual(next(r for r in kept if r[0] == row[0])[3], "accepted")
        _q, _rows, again = gem_spec.check(dict(spec, accepted=[dict(entry, has="another size")]), model)
        self.assertEqual(again, fails)
        _q, _rows, unsigned = gem_spec.check(dict(spec, accepted=[dict(entry, by="")]), model)
        self.assertEqual(unsigned, fails)

    def test_a_floor_row_is_a_prop_not_a_building(self):
        row = {"id": "gem.altar", "socket": "floor", "size": [2.0, 1.0], "exits": []}
        self.assertEqual(gem_spec.spec_of(row)["height_class"], "prop")
        self.assertEqual(gem_spec.spec_of(dict(row, socket="land"))["height_class"], "building")
        _q, rows, _f = gem_spec.check(dict(self.spec, height_class="prop", scale=1.0), dict(got({"front": [GATE], "back": [GATE], "right": [dict(GAP, width=2.4)]}), height=0.77))
        self.assertEqual(next(r for r in rows if r[0] == "height")[3], "pass")

    def test_a_model_too_low_for_its_class_fails(self):
        _q, rows, fails = gem_spec.check(dict(self.spec, height_class="tower"), got({"front": [GATE], "back": [GATE], "right": [dict(GAP, width=2.4)]}))
        self.assertEqual(next(r for r in rows if r[0] == "height")[3], "FAIL")


class Curtained(unittest.TestCase):
    def test_a_curtain_row_takes_its_walls_from_the_kit(self):
        got = {"walls": {"front": [{"kind": "gap", "at": 0.0, "width": 30.0, "from": "mesh"},
                                   {"kind": "gap", "at": -0.5, "width": 6.0, "from": "gem block"}], "back": [], "left": [], "right": []}}
        self.assertIs(gem_spec.curtained(got, {"id": "gem.t"}), got, "a row without a curtain keeps the mesh's gaps")
        walls = gem_spec.curtained(got, {"id": "gem.t", "curtain": {"kit": "grey-castle"}})["walls"]
        self.assertEqual([o["from"] for o in walls["front"]], ["gem block"])

if __name__ == "__main__":
    unittest.main()
