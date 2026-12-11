"""A gem bed's rim (FIX.688, R15: bake/sockets/socket_fit.py rim_sides(), the one rule the stage and the release verify read):

  - each side of a drawn bed that meets held land at another level (another bed, a room's plate) either fits the grade (its drop at most
    surface_recipe.CUT_GRADE x the free gap) or is a rim WARNING with its side, drop and gap; the gem stays drawn (ADR 0151);
  - a drop under a storey's step is no other level; the bed's own ways in are R6's, not the rim's; the side is named in the gem's own frame;
  - the faces' kinds draw a warned side as an owned abrupt face (ABRUPT_POINT) of a stone family, room or none (face_kinds.rim_points());
  - the census lists it with owner "cliff", and the release verify (verify.gem_rim_faults()) finds 0 on a world where every warned side is
    an owned stone cliff, and each side that is not.

The map-wide count needs a baked world: the package bake's release verify runs verify_gem_rims() (data/count_bands.json `gem_rims`, a rule
at 0). These fixtures test the rule itself, never today's numbers.

    python3 -m unittest tests.test_bed_rim
"""
import os
import sys
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
import numpy as np  # noqa: E402

from bake.planes import abrupt_face as af  # noqa: E402
from bake.planes import face_kinds as fk  # noqa: E402
from bake.sockets import socket_fit as sf  # noqa: E402
from bake.tools import verify  # noqa: E402
from bake.shared.surface_recipe import CUT_GRADE, STEEP_CUT  # noqa: E402

CELL = 16.0


def bed(gid, cx, cy, level, half=(7.5, 7.5), turn=0.0, ways=()):
    return {"id": gid, "laid": True, "drawn": True, "centre": [cx, cy], "half": list(half), "turn": turn, "level": level,
            "rooms": {}, "bed": "b" + gid, "ways_in": [list(w) for w in ways], "floors": {}}


def plate(cx, cy, f, radius=4.0):
    return {"f": f, "c": [cx, cy], "class": "field", "rim": [radius] * 32, "tilt": [0.0, 0.0]}


def east_of(row, gap, half):
    """The cell x of a bed of `half` whose west outline is `gap` units east of `row`'s east outline (no turn)."""
    return (row["centre"][0] * CELL + row["half"][0] + gap + half) / CELL


class Rule(unittest.TestCase):
    def test_a_side_whose_drop_the_gap_cannot_ease_is_warned_both_ways(self):
        a = bed("a", 10.0, 0.0, 20.0)
        b = bed("b", east_of(a, 0.5, 8.0), 0.0, 11.0, half=(8.0, 8.0))
        got = sf.rim_sides(a, [a, b], {})
        self.assertEqual([w["side"] for w in got], ["east"])
        w = got[0]
        self.assertEqual(w["rule"], sf.RIM_RULE)
        self.assertEqual(w["across"], "bb")
        self.assertAlmostEqual(w["drop"], 9.0, places=2)
        self.assertGreater(w["drop"], CUT_GRADE * w["gap"])
        self.assertEqual([x["side"] for x in sf.rim_sides(b, [a, b], {})], ["west"])

    def test_a_gap_wide_enough_for_the_grade_fits(self):
        a = bed("a", 10.0, 0.0, 20.0)
        gap = 9.0 / CUT_GRADE + 1.0
        b = bed("b", east_of(a, gap, 6.0), 0.0, 11.0, half=(6.0, 6.0))
        self.assertEqual(sf.rim_sides(a, [a, b], {}), [])

    def test_a_drop_under_a_step_is_no_other_level(self):
        a = bed("a", 10.0, 0.0, 20.0)
        b = bed("b", east_of(a, 0.5, 8.0), 0.0, 20.0 - 0.9 * STEEP_CUT, half=(8.0, 8.0))
        self.assertEqual(sf.rim_sides(a, [a, b], {}), [])

    def test_the_side_is_named_in_the_gems_own_frame(self):
        a = bed("a", 10.0, 0.0, 20.0, turn=90.0)
        b = bed("b", 10.0, (a["half"][1] + 0.5 + 8.0) / CELL, 11.0, half=(8.0, 8.0))     # north of it on the map: its own east
        self.assertEqual([w["side"] for w in sf.rim_sides(a, [a, b], {})], ["east"])

    def test_a_rooms_plate_counts_at_its_final_floor_and_a_way_in_is_r6s(self):
        a = bed("a", 10.0, 0.0, 20.0)
        plates = {"5": plate(east_of(a, 1.0, 4.0), 0.0, 10.0)}
        self.assertEqual([w["across"] for w in sf.rim_sides(a, [a], plates)], ["5"])
        self.assertEqual(sf.rim_sides(a, [a], plates, floors={"5": 19.0}), [])
        a["ways_in"] = [["5", "ba"]]
        self.assertEqual(sf.rim_sides(a, [a], plates), [])

    def test_a_warning_never_undraws_the_gem(self):
        a = bed("a", 10.0, 0.0, 20.0)
        b = bed("b", east_of(a, 0.5, 8.0), 0.0, 11.0, half=(8.0, 8.0))
        got = sf.mark_rims([a, b], {})
        self.assertEqual(sorted(got), ["a", "b"])
        self.assertTrue(a["drawn"] and b["drawn"])
        self.assertFalse(a.get("fails"))
        self.assertIn("R15", sf.line(a))


class Owned(unittest.TestCase):
    """Two beds, east one low, on a fine grid with no room: the step between them is open land unless the rim owns it."""
    WEST, NORTH = 9, 1

    def world(self):
        a = bed("a", 10.0, 0.0, 20.0)
        b = bed("b", east_of(a, 0.5, 8.0), 0.0, 11.0, half=(8.0, 8.0))
        sf.mark_rims([a, b], {})
        per = fk.PER
        fine = np.zeros((3 * per, 4 * per), np.float32)
        x = (self.WEST - 0.5) * CELL + (np.arange(fine.shape[1]) + 0.5) * CELL / per
        fine[:, :] = np.where(x < a["centre"][0] * CELL + a["half"][0] + 0.25, 20.0, 11.0)[None, :]
        return [a, b], fine, np.zeros(fine.shape, np.uint8)

    def test_the_step_is_an_owned_stone_face_room_or_none(self):
        rows, fine, bits = self.world()
        rims = fk.rim_points(rows, fine.shape, (self.WEST, self.NORTH), {})
        faces, _room_faces, census = fk.point_kinds(fine, bits, {}, {}, say=lambda *_: None, box=(self.WEST, self.NORTH), rims=rims)
        on = rims[0] & ((faces & fk.TAGGED) != 0)
        self.assertTrue(on.any())
        self.assertGreater(census["rim_points"], 0)
        self.assertTrue(((faces[on] & fk.ABRUPT_POINT) != 0).all())
        self.assertTrue(np.isin(faces[on] & fk.KIND_MASK, [fk.KINDS.index(k) for k in af.STONE]).all())

    def test_without_the_rim_the_step_is_unowned(self):
        rows, fine, bits = self.world()
        faces, _room_faces, census = fk.point_kinds(fine, bits, {}, {}, say=lambda *_: None, box=(self.WEST, self.NORTH))
        self.assertFalse((faces & fk.ABRUPT_POINT).any())
        self.assertEqual(census["rim_points"], 0)

    def test_the_material_is_stone_whatever_earth_is_read(self):
        for rocks, want in (([None], "rock"), (["clay"], "rock"), (["peat", "earth_bank"], "rock"), (["limestone"], "chalk"),
                            (["sandstone"], "sandstone")):
            self.assertEqual(af.rim_material(rocks)[0], want, rocks)
            self.assertIn(af.rim_material(rocks)[0], af.STONE)


class Verify(unittest.TestCase):
    def rows(self):
        a = bed("a", 10.0, 0.0, 20.0)
        b = bed("b", east_of(a, 0.5, 8.0), 0.0, 11.0, half=(8.0, 8.0))
        sf.mark_rims([a, b], {})
        return [a, b]

    def test_every_warned_side_in_the_census_is_owned_and_verify_finds_none(self):
        rows = self.rows()
        rims = {}
        af.rim_census(rows, lambda _i: None, rims)
        self.assertEqual(sorted(rims), ["a:east", "b:west"])
        self.assertTrue(all(r[4] == af.RIM_OWNER and r[5] in af.STONE for r in rims.values()))
        summary = af.summary({}, rims)
        self.assertEqual(summary["kinds"], {af.RIM_OWNER: {"C": 2}})
        self.assertEqual(verify.gem_rim_faults(rows, {}, {}, summary["rims"]), [])

    def test_a_side_missing_or_not_stone_is_a_fault(self):
        rows = self.rows()
        self.assertEqual(sorted(f[:2] for f in verify.gem_rim_faults(rows, {}, {}, {})), [("a", "east"), ("b", "west")])
        rims = {}
        af.rim_census(rows, lambda _i: None, rims)
        rims["a:east"] = rims["a:east"][:5] + ["clay"]
        self.assertEqual([f[:2] for f in verify.gem_rim_faults(rows, {}, {}, rims)], [("a", "east")])


if __name__ == "__main__":
    unittest.main()
