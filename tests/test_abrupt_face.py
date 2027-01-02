"""The abrupt face (bake/planes/abrupt_face.py, FEAT.226 round 6; the user's rule 1, 2026-11-12: a closed side between different land is an
abrupt face that reads as impassable by itself, exits stay walkable):

  - its angle is at least its owner's least (a hill the earth cliff, a canyon or fall sheer), never lowered;
  - its material is rock: the local rock the words name (limestone/chalk, sandstone), else the area's rock; never clay, a cut bank or grass;
  - face_kinds.edge_kind() gives an abrupt side that material over every soft rule, while a side that is no abrupt face (an exit, a
    gentle side) keeps the soft rules;
  - point_kinds() marks an abrupt face's points ABRUPT_POINT and faces_map() its texels FACE_ABRUPT, never spread past them, the family
    and variant reading as before;
  - the band and profile: the land across a face falls from its top to its foot, bounded by both;
  - one owner: the old copies (bake/face_zone.py, landform_field.face_angle(), side_angle's hill census) are gone.

    python3 -m unittest tests.test_abrupt_face
"""
import os
import sys
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
import numpy as np  # noqa: E402
from bake.planes import abrupt_face as af  # noqa: E402
from bake.planes import face_kinds as fk  # noqa: E402
from bake.shared import land_codecs  # noqa: E402
from bake.planes import planes_faces as pf  # noqa: E402

SOFT = (fk.CLAY, fk.BANK)


class Angle(unittest.TestCase):
    def test_at_least_the_owners_least_never_lowered(self):
        for owner in af.OWNERS:
            for a in (None, 40.0, 60.0, 78.0, 84.0, 88.0):
                ang, _ = af.angle(owner, a, "x")
                self.assertGreaterEqual(ang, af.LEAST_ANGLE[owner], (owner, a))
                self.assertGreaterEqual(ang, a or 0.0, (owner, a))

    def test_a_hill_face_is_a_cut_and_a_canyon_wall_sheer(self):
        self.assertEqual(pf.ANGLE_EARTH, af.LEAST_ANGLE["hill"])
        self.assertGreaterEqual(af.LEAST_ANGLE["hill"], 75.0)       # letter C
        self.assertGreaterEqual(af.LEAST_ANGLE["canyon"], 84.0)


class Material(unittest.TestCase):
    def test_the_read_rock_else_the_area_rock_never_soft(self):
        for owner in af.OWNERS:
            unread = af.material(owner, [None, None])[0]
            self.assertEqual(unread, "clay" if owner == "bank" else af.ROCK)     # (a brook's earth bank: the user's CU2)
            self.assertEqual(af.material(owner, [None, "limestone"])[0], "chalk")      # the first READ family, either room
            self.assertEqual(af.material(owner, ["sandstone", "granite"])[0], "sandstone")
            for family, face in af.ROCK_FACE.items():
                self.assertEqual(af.material(owner, [family])[0], face)
                self.assertIn(face, fk.KINDS)

    def test_every_read_family_has_a_face(self):
        sys.path.insert(0, os.path.join(ROOT, "tools"))
        from bake.surface import land_fields
        self.assertEqual(set(af.ROCK_FACE), set(land_fields.ROCK_FAMILY) - {"unknown"})


def room(i, terrain="HILLS", desc="Soft grassy hills.", region="", rock=None):
    return fk.Room(i, terrain, desc, region=region, rock=rock)


class EdgeKind(unittest.TestCase):
    def test_an_abrupt_side_is_rock_where_the_same_side_otherwise_is_soft(self):
        for a, b, water, drop in ((room("1"), room("2", "FIELD"), fk.NO_WATER, 6.0), (room("1"), room("2", "FIELD"), fk.RUNNING, 3.0),
                                  (room("1", region="rohan"), room("2", "FIELD"), fk.NO_WATER, 6.0)):
            soft, _ = fk.edge_kind(a, b, "e", drop, water)
            self.assertNotEqual(soft, fk.ROCK)                     # (clay, a cut bank, dry sandstone: the rules for a side that is no face)
            hard, why = fk.edge_kind(a, b, "e", drop, water, abrupt="hill")
            self.assertEqual(hard, fk.ROCK, why)

    def test_the_read_rock_names_the_face(self):
        k, _ = fk.edge_kind(room("1", rock="limestone"), room("2", "FIELD"), "e", 6.0, abrupt="hill")
        self.assertEqual(k, fk.CHALK)
        k, _ = fk.edge_kind(room("1", desc="White limestone hills."), room("2", "FIELD"), "e", 6.0, abrupt="hill")
        self.assertEqual(k, fk.ROCK)      # the words are the land reading's to read (land_world.rock_row()), not the face's

    def test_ice_and_the_mountains_rule_first(self):
        self.assertEqual(fk.edge_kind(room("1", desc="A glacier."), room("2"), "e", 6.0, abrupt="hill")[0], fk.ICE)
        self.assertEqual(fk.edge_kind(room("1", "MOUNTAINS"), room("2"), "e", 6.0, abrupt="hill")[0], fk.ROCK)


def two_rooms_land(drop):
    """Two cells side by side (room 1 west, high; room 2 east, low), PER points each, a face at their shared side."""
    per = fk.PER
    fine = np.zeros((per, 2 * per), np.float32)
    fine[:, :per] = drop
    bits = np.zeros(fine.shape, np.uint8)
    rooms = {"1": room("1"), "2": room("2", "FIELD")}
    cells = {(0, 0): "1", (1, 0): "2"}
    return fine, bits, rooms, cells


class Marks(unittest.TestCase):
    def kinds(self, abrupt):
        fine, bits, rooms, cells = two_rooms_land(6.0)
        return fk.point_kinds(fine, bits, rooms, cells, say=lambda *_: None, abrupt=abrupt)

    def test_an_abrupt_faces_points_and_texels_are_marked_and_rock(self):
        faces, room_faces, census = self.kinds({frozenset(("1", "2")): "hill"})
        tagged = (faces & fk.TAGGED) != 0
        self.assertTrue(tagged.any())
        self.assertTrue(((faces[tagged] & fk.ABRUPT_POINT) != 0).all())
        self.assertTrue(((faces[tagged] & fk.KIND_MASK) == fk.ROCK).all())
        self.assertEqual(room_faces["1"]["e"][0], "rock")
        self.assertEqual(census["abrupt_edges"], {"rock": 1})
        texels = fk.faces_map(faces)
        g = texels[:, :, 1].astype(int)
        marked = (g & land_codecs.FACE_ABRUPT) != 0
        self.assertTrue(marked.any())
        # never spread: only texels holding a point of the face are marked
        per = fk.PER // fk.TEXELS_PER_CELL
        holds = tagged[:texels.shape[0] * per, :texels.shape[1] * per].reshape(texels.shape[0], per, texels.shape[1], per).any(axis=(1, 3))
        self.assertTrue((marked <= holds).all())

    def test_a_side_that_is_no_abrupt_face_is_unmarked_and_keeps_its_family(self):
        faces, room_faces, census = self.kinds({})
        self.assertFalse((faces & fk.ABRUPT_POINT).any())
        self.assertNotEqual(room_faces["1"]["e"][0], "rock")
        self.assertEqual(census["abrupt_edges"], {})
        texels = fk.faces_map(faces)
        self.assertFalse(((texels[:, :, 1].astype(int) & land_codecs.FACE_ABRUPT) != 0).any())

    def test_the_mark_leaves_family_and_variant_readable(self):
        for family in range(len(land_codecs.SOFT_ORDER_NAMES)):
            for variant in range(fk.VARIANTS):
                g = int(land_codecs.face_byte(family, variant, True))
                self.assertLess(g, 256)
                self.assertEqual(g // land_codecs.FAMILY_STEP, family)
                self.assertEqual((g % land_codecs.FAMILY_STEP) // land_codecs.VARIANT_STEP, variant)
                self.assertEqual(g & land_codecs.FACE_ABRUPT, land_codecs.FACE_ABRUPT)
                self.assertEqual(int(land_codecs.face_byte(family, variant)) & land_codecs.FACE_ABRUPT, 0)


class BandAndProfile(unittest.TestCase):
    def test_the_profile_falls_from_top_to_foot_bounded_by_both(self):
        drop, foot = np.full(9, 6.0), np.full(9, 2.0)
        width, top, room_w, want = af.band(drop, np.full(9, 20.0), 78.0)
        o = np.linspace(-3.0, float(width[0]) + 3.0, 9)
        v = af.profile(o, drop, width, foot)
        self.assertTrue((np.diff(v) <= 1e-9).all())
        self.assertTrue(((v >= foot - 1e-9) & (v <= foot + drop + 1e-9)).all())
        self.assertAlmostEqual(float(v[0]), 8.0)
        self.assertAlmostEqual(float(v[-1]), 2.0)

    def test_the_band_fits_its_gap_and_its_top_never_crosses_into_the_high_stand(self):
        for gap in (2.0 * pf.UNIT, 8.0, 30.0):          # (a gap of two points or more: under it the membrane makes the land)
            width, top, room_w, want = af.band(np.array([6.0]), np.array([gap]), 78.0)
            self.assertLessEqual(float(width[0]), max(float(room_w[0]), 0.25 * pf.UNIT) + 1e-9)
            self.assertLessEqual(float(top[0]), 0.0)
            self.assertGreaterEqual(float(top[0]), -max(gap / 2.0 - pf.UNIT, 0.0) - 1e-9)

    def test_the_placed_band_is_continuous_and_preserves_original_and_built_geometry(self):
        from bake.land import face_line
        ang = af.LEAST_ANGLE["hill"]
        floor = 0.25 * pf.UNIT
        drop, gap = np.array([30.0]), np.array([10.0])
        base = af.band(drop, gap, ang)
        built = af.placed_band(drop, gap, ang)
        zero = af.placed_band(drop, gap, ang, 0.0, True)
        for a, b in zip(built, zero):
            np.testing.assert_allclose(a, b)
        for a, b in zip(base, built):
            np.testing.assert_allclose(a, b)
        for eps in (-1e-4, 1e-4):
            width, top, _, _ = af.placed_band(drop, gap, ang, np.array([eps]), True)
            self.assertAlmostEqual(float(width[0]), float(base[0][0]), places=3)
            self.assertAlmostEqual(float(top[0]), float(base[1][0]), places=3)
        self.assertGreater(float(base[3][0]), float(base[2][0]))
        lines = np.array([-20.0, -5.5, -1.582, -0.616, 0.0, 0.073, 0.5, 20.0])
        for gap_value in (7.0, 10.0, 20.0):
            for drop_value in (6.0, 30.0):
                gap_arr = np.full(lines.shape, gap_value)
                drop_arr = np.full(lines.shape, drop_value)
                width, top, _, _ = af.placed_band(drop_arr, gap_arr, ang, lines, True)
                half = gap_arr / 2.0
                self.assertTrue((width >= floor - 1e-9).all())
                self.assertTrue((top >= -(half - pf.UNIT) - 1e-9).all())
                self.assertTrue((top + width <= half - pf.UNIT + 1e-9).all())
        gap_arr, drop_arr = np.full(lines.shape, 10.0), np.full(lines.shape, 30.0)
        width, top, room_w, want = af.band(drop_arr, gap_arr, ang)
        least, most = -(gap_arr / 2.0 - pf.UNIT) - top, (gap_arr / 2.0 - pf.UNIT) - top - width
        got_w, got_t, _, _ = af.placed_band(drop_arr, gap_arr, ang, lines, False)
        np.testing.assert_allclose(got_w, width)
        np.testing.assert_allclose(got_t, top + face_line.bounded(lines, least, most))
        inside = np.array([-7.5, -2.0, 0.0, 1.0, 1.5])
        gap_arr = np.full(inside.shape, 20.0)
        drop_arr = np.full(inside.shape, 30.0)
        width, top, _, _ = af.band(drop_arr, gap_arr, ang)
        got_w, got_t, _, _ = af.placed_band(drop_arr, gap_arr, ang, inside, True)
        np.testing.assert_allclose(got_w, width)
        np.testing.assert_allclose(got_t, top + inside)
        narrow = np.full(2, 4.0)
        width, top, _, _ = af.band(np.full(2, 30.0), narrow, ang)
        got_w, got_t, _, _ = af.placed_band(np.full(2, 30.0), narrow, ang, np.array([-10.0, 10.0]), True)
        np.testing.assert_allclose(got_w, width)
        np.testing.assert_allclose(got_t, top)

    def test_a_warped_natural_hill_profile_creases_off_the_cell_line(self):
        from bake.land import face_line
        from bake.shared.grid import FINE
        from bake.straight_faces import creases
        xs = (np.arange(25) - 7.5) * pf.UNIT
        zs = (np.arange(96) - 48) * pf.UNIT
        X, Z = np.meshgrid(xs, zs)
        drop, gap = np.full_like(X, 7.6), np.full_like(X, 7.0)
        line = face_line.toward(X, Z, "e")

        def sampled(offset, hill):
            width, top, _, _ = af.placed_band(drop, gap, af.LEAST_ANGLE["hill"], offset, hill)
            return af.profile(X - top, drop, width, np.zeros_like(X)).astype(np.float32)

        warped = creases(sampled(line, True))["v"]
        lines = np.unique(np.nonzero(warped)[1])
        self.assertGreater(len(lines), 1)
        self.assertTrue(any((int(l) + 1) % FINE for l in lines))
        cell = [int(l) for l in lines if (int(l) + 1) % FINE == 0]
        self.assertEqual(len(cell), 1)
        run = 0
        for step in warped[:, cell[0]]:
            run = run + 1 if step else 0
            self.assertLess(run, FINE)
        for offset, hill in ((None, False), (line, False)):
            straight = creases(sampled(offset, hill))["v"]
            self.assertEqual(np.unique(np.nonzero(straight)[1]).tolist(), [7])


class Census(unittest.TestCase):
    def test_every_face_side_by_owner(self):
        sides = [{"a": "1", "b": "2", "kind": "face", "angle": 78.0, "drop": 5.0, "why": "a hill face's earth cliff"},
                 {"a": "2", "b": "3", "kind": "walk", "drop": 1.0}]
        into = {}
        af.census(sides, ["1", "2", "3"], af.faces_of([("1", "2")], "hill"), into)
        self.assertEqual(list(into), ["1-2"])
        self.assertEqual(af.summary(into)["kinds"], {"hill": {"C": 1}})


class OneOwner(unittest.TestCase):
    """The abrupt face's old copies stay gone (a check that forbids the old way across the tree)."""

    def test_no_old_copy(self):
        self.assertFalse(os.path.exists(os.path.join(ROOT, "bake", "face_zone.py")))
        old = ("face_zone", "def face_angle(", "def hill_census(", "hill_face_sides")
        for top in ("bake", "tools"):
            for folder, _dirs, names in os.walk(os.path.join(ROOT, top)):
                for name in names:
                    if name.endswith(".py"):
                        with open(os.path.join(folder, name), encoding="utf-8") as handle:
                            text = handle.read()
                        for word in old:
                            self.assertNotIn(word, text, os.path.join(folder, name))


class HillHolds(unittest.TestCase):
    def test_join_keeps_walls_but_only_canyons_own_hollows(self):
        from types import SimpleNamespace
        from bake.planes import canyon_planes
        ctx = SimpleNamespace(canyon_held=np.array([[True, False, False]]), hill_held=np.array([[False, True, True]]),
                              rim_held=np.zeros((1, 3), bool), region=np.array([[True, True, False]]), canyon_part=np.array([[af.WALL, af.FREE, af.FREE]]),
                              h_style=np.array([[4., 7., 8.]]), j0=0, i0=0, report={}, canyon_report={})
        held, _ = canyon_planes.result(ctx)
        guard = af.Guard(ctx.region.shape, held['columns'], held['values'], held['parts'], held['soft'])
        np.testing.assert_array_equal(guard.walls(), ctx.region)
        np.testing.assert_array_equal(guard.pit_keep(), ctx.canyon_held)
        fine = np.zeros_like(ctx.h_style)
        self.assertEqual(guard.hold(fine, 'smooth'), 2)
        np.testing.assert_array_equal(fine, [[4., 7., 0.]])
        fine[0, 1] = 9.
        guard.settle(fine)
        fine.fill(0.)
        guard.hold(fine, 'join')
        np.testing.assert_array_equal(fine, [[4., 9., 0.]])

    def test_a_wall_a_later_cliff_covered_is_held_as_the_cliff_stands(self):
        rows, columns = np.array([2, 2, 2, 2, 2, 3]), np.array([1, 2, 3, 4, 5, 3])
        held = {"rows": rows, "columns": columns, "values": np.array([10.0, 11.0, 4.0, 12.0, 13.0, 50.0], np.float32),
                "parts": np.array([af.WALL, af.LIP, af.BED, af.LAID, af.WALL, af.BED], np.int8), "crest": np.arange(6) == 5}
        fine = np.full((6, 8), 5.0, np.float32)
        fine[rows, columns] = held["values"]
        fine[2, 5] = 12.5
        before = af.heights_at(fine, [held])
        fine[1:5, 1:5] = 30.0
        (now,), changed = af.laid_over([held], before, fine)
        self.assertEqual(changed, 3, "the wall, the lip and the crest's top strip")
        self.assertEqual(now["values"].tolist(), [30.0, 30.0, 4.0, 12.0, 13.0, 30.0])
        self.assertEqual(held["values"].tolist(), [10.0, 11.0, 4.0, 12.0, 13.0, 50.0], "the tile's own record is left as it was")
        guard = af.Guard(fine.shape, np.ravel_multi_index((rows, columns), fine.shape), now["values"], now["parts"])
        guard.hold(fine, "the first step")
        self.assertEqual(fine[2, 1:6].tolist(), [30.0, 30.0, 4.0, 12.0, 13.0])

    def test_a_rim_the_hand_placed_stays_level_under_a_later_cliff(self):
        """FIX.1455 under FEAT.643's join: 111518 south, 118729 east and north, 5278 south and 8343 east were cut 3 to 14 units into the room."""
        rows, columns = np.array([2, 2, 2]), np.array([1, 2, 3])
        held = {"rows": rows, "columns": columns, "values": np.array([10.0, 10.0, 10.0], np.float32),
                "parts": np.full(3, af.WALL, np.int8), "soft": np.array([True, True, False]), "crest": np.zeros(3, bool)}
        fine = np.full((6, 8), 10.0, np.float32)
        before = af.heights_at(fine, [held])
        fine[2, 1:4] = 3.0
        (now,), changed = af.laid_over([held], before, fine, {"1 s": [[2, 1, 10.0]], "1 e": [[2, 2, 10.0]]})
        self.assertEqual(changed, 1, "only the wall the rim rule does not hold")
        self.assertEqual(now["values"].tolist(), [10.0, 10.0, 3.0])

    def test_a_canyon_wall_a_later_cliff_covered_yields_to_the_pits_rule(self):
        rows, columns = np.array([2, 2]), np.array([1, 2])
        held = {"rows": rows, "columns": columns, "values": np.array([10.0, 10.0], np.float32),
                "parts": np.full(2, af.LIP, np.int8), "soft": np.zeros(2, bool), "crest": np.zeros(2, bool)}
        fine = np.full((6, 8), 10.0, np.float32)
        before = af.heights_at(fine, [held])
        fine[2, 1] = 3.0
        (now,), _changed = af.laid_over([held], before, fine)
        self.assertEqual(now["soft"].tolist(), [True, False], "the covered lip yields, the standing one is the canyon's own")
        self.assertEqual(held["soft"].tolist(), [False, False], "the tile's own record is left as it was")

    def test_only_live_closed_band_wins(self):
        from types import SimpleNamespace
        flags = "fixed canyon_deck is_bridge walk_tube road_mask door_any side_wet vacated ledge_mask".split()
        shape = (1, len(flags) + 8)
        ctx = SimpleNamespace(pc=SimpleNamespace(abrupt_faces=af.faces_of([("a", "b")], "hill")),
                              fp_list=[(("b", "a"), {}), (("b", "c"), {})],
                              band_pair=np.zeros(shape, int), band_w=np.ones(shape),
                              side_w=np.zeros(shape), ledge_w=np.zeros(shape),
                              canyon_part=np.full(shape, af.FREE))
        for i, name in enumerate(flags):
            mask = np.zeros(shape, bool)
            mask[0, i] = True
            setattr(ctx, name, mask)
        ctx.band_w[0, -8] = 0.5
        ctx.band_pair[0, -7:-5] = [-1, 1]
        ctx.band_w[0, -5] = 0
        ctx.side_w[0, -4] = 1
        ctx.ledge_w[0, -3] = 1
        ctx.canyon_part[0, -2] = af.BED
        take = af.hill_points(ctx, 1.0)
        self.assertEqual(np.flatnonzero(take).tolist(), [shape[1] - 1])
        residual = np.zeros(shape)
        base = np.full(shape, 2.0)
        self.assertEqual(af.hold(ctx.fixed, residual, base, take, np.full(shape, 11.0)), 1)
        self.assertTrue(ctx.fixed[0, -1])
        self.assertEqual((base + residual)[0, -1], 11.0)
        np.testing.assert_array_equal(residual[:, :-1], 0)
        ctx.fp_list.clear()
        self.assertFalse(af.hill_points(ctx, 1.0).any())


if __name__ == "__main__":
    unittest.main()
