"""FIX.1199: an unfound secret way's cover is the face's own wall, as the side stage's stretch owner lays it (fact face.cover, owner
bake/side_pieces/side_pieces.py cover_of()): a course's own pieces, the kit's own wall, the cave shell's rock, else the leaf drawn as a
secret's; never a look from the kit's wear record. Rules on made faces and records, no map state.

    python3 -m unittest tests.test_face_cover
"""
import json
import os
import random
import sys
import unittest
from types import MappingProxyType

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.edges import step  # noqa: E402
from bake.room_rules import wall_kits  # noqa: E402
from bake.side_pieces import side_kits, side_pieces, side_variants  # noqa: E402
from bake.ways import way_records  # noqa: E402

KIT_REC = {"blocker": "kit", "family": "worked", "faces": {"a": {"kit": "bree_stone_blind"}, "b": {"kit": "dwarven_hall"}}}


WIDTH = 2.95


def face(room="1", covered=True):
    return {"room": room, "dir": "north", "covered": covered, "window": {"width": WIDTH, "height": 1.4}}


class TheCoverIsTheFacesOwnWall(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        side_kits.use({"edges": [], "kit_table": step.kit_table()})

    def test_a_drystone_course_is_continued_by_its_own_stones_to_its_height(self):
        got = side_pieces.cover_of(face(), "a", "course:drystone_wall", "worked", {"blocker": "drystone_wall"}, set(), "1:north|2:south", 1.79)
        spec = side_pieces.SPEC["drystone_wall"]
        self.assertEqual({k: got[k] for k in ("of", "kind", "mesh", "piece", "colour")},
                         {"of": "course", "kind": "drystone_wall", "mesh": spec[0], "piece": float(spec[1]), "colour": "%06x" % spec[6]})
        stones = got["stones"]
        self.assertTrue(stones and all(s[0] in ("field_wall", "field_wall_short") for s in stones), stones)
        base = sorted((s[2] - s[5] / 2.0, s[2] + s[5] / 2.0) for s in stones if s[3] == 0.0)
        self.assertLessEqual(base[0][0], -WIDTH / 2.0 + 0.01)
        self.assertGreaterEqual(base[-1][1], WIDTH / 2.0 - 0.01)
        self.assertTrue(all(b[0] <= a[1] + 0.01 for a, b in zip(base, base[1:])), "the base course leaves no gap across the window: %s" % base)
        self.assertAlmostEqual(max(s[3] + s[6] for s in stones), 1.79, delta=0.03)
        self.assertTrue(all(s[3] == 0.0 and s[6] <= 1.79 + 1e-6 for s in stones), "the cover stands on the ground and no higher than the wall beside it: %s" % stones)

    def test_a_cover_is_laid_by_the_courses_own_laying(self):
        got = side_pieces.cover_of(face(), "a", "course:drystone_wall", "worked", {}, set(), "1:north|2:south", 1.79)
        again = side_pieces.cover_of(face(), "a", "course:drystone_wall", "worked", {}, set(), "1:north|2:south", 1.79)
        self.assertEqual(got["stones"], again["stones"], "the same stones every bake")
        tints = {int(s[8], 16) for s in got["stones"]}
        self.assertGreater(len(tints), 1, "each stone its own tint, as the course's")

    def test_a_hedge_is_continued_by_its_own_thicket(self):
        got = side_pieces.cover_of(face(), "b", "course:hedgerow", "natural", {}, set(), "1:north|2:south")
        self.assertEqual((got["of"], got["kind"], got["mesh"]), ("course", "hedgerow", side_pieces.SPEC["hedgerow"][0]))
        self.assertTrue(got["stones"] and all(s[0] == side_pieces.SPEC["hedgerow"][0] for s in got["stones"]), got["stones"])

    def test_a_cave_shell_room_is_closed_by_the_shells_own_rock(self):
        self.assertEqual(side_pieces.cover_of(face("6859"), "b", "kit", "natural", KIT_REC, {"6859"}), {"of": "shell"})

    def test_a_kit_wall_is_continued_by_the_stretch_owners_own_kit(self):
        self.assertEqual(side_pieces.cover_of(face(), "b", "kit", "worked", KIT_REC, set(), reach=[0.15, 0.5]),
                         {"of": "kit", "family": "worked", "kit": "dwarven_hall", "reach": [0.15, 0.5]})

    def test_a_kit_cover_carries_the_look_of_the_wall_it_continues(self):
        look = ["", -1.0, "", [1.06, 1.06, 1.04]]
        rec = {"faces": {k: dict(v, look=look) for k, v in KIT_REC["faces"].items()}}
        got = side_pieces.cover_of(face(), "b", "kit", "worked", rec, set(), reach=[0.15, 0.5])
        self.assertEqual(got["look"], look)

    def test_no_cover_differs_from_the_wall_it_stands_in(self):
        look = ["khazad", 0.8, "", [0.5, 0.5, 0.5]]
        differs = []
        for kit, row in wall_kits.table()["kits"].items():
            for family in ("worked", "natural"):
                for field in ("kit", "rock_kit"):
                    if field == "kit" and not (row.get("files") or {}).get("wall"):
                        continue
                    own = {"kit": "", field: kit, "family": family, "look": look, "pack": wall_kits.packs()[family]}
                    cover = side_pieces.cover_of(face(), "b", "kit", family, {"blocker": "kit", "faces": {"b": own}}, set())
                    cut = wall_kits.row(cover["kit"])
                    wall = side_kits.file_of(side_kits.WALL, own, "1:east|2:west", "b", 0, blind=False)
                    drawn = wall_kits.kit_file(cut["files"]["wall"]) if cut["base"] in (cover["family"], "natural") else None
                    if drawn != wall or cover["look"] != look:
                        differs.append((kit, family, field, drawn, wall))
        self.assertEqual(differs, [])

    def test_a_face_with_no_wall_of_its_own_is_covered_by_the_leaf(self):
        for wall in ("land", "none", "model:space:inn", "course:canopy"):
            self.assertEqual(side_pieces.cover_of(face(), "a", wall, "", {}, set()), {"of": "leaf", "word": ""}, wall)

    def test_a_made_leaf_on_bare_land_is_screened_by_rocks(self):
        for kind in ("kit", "pair", "slab", "plank", "timber_gate", "iron_gate", "portcullis", "palisade_gate", "field_gate", "furniture"):
            with self.subTest(kind=kind):
                self.assertEqual(side_pieces.cover_of(face(), "a", "land", "natural", {}, set(), leaf={"kind": kind}), {"of": "leaf", "word": "rocks"})
                self.assertEqual(side_pieces.cover_of(face(), "a", "none", "", {}, set(), leaf={"kind": kind}), {"of": "leaf", "word": ""})

    def test_a_leaf_that_covers_itself_on_bare_land_gets_no_rocks_of_its_own(self):
        for kind in ("boulder", "heap", "thicket", "branches", "curtain", "cloth", "inlay", "rockdoor"):
            with self.subTest(kind=kind):
                self.assertEqual(side_pieces.cover_of(face(), "a", "land", "natural", {}, set(), leaf={"kind": kind}), {"of": "leaf", "word": ""})

    def test_the_leafs_own_word_stands_on_every_wall(self):
        for wall in ("land", "none"):
            self.assertEqual(side_pieces.cover_of(face(), "a", wall, "", {}, set(), leaf={"kind": "kit", "cover": "curtain"}), {"of": "leaf", "word": "curtain"}, wall)

    def test_a_face_not_covered_has_no_cover(self):
        self.assertIsNone(side_pieces.cover_of(face(covered=False), "a", "kit", "worked", KIT_REC, set()))


KEY = "1:north|2:south"
AWAY = {"north": "south", "south": "north", "east": "west", "west": "east"}


class TheCoverWithoutASpanIsOnlyTheCoursesLaying(unittest.TestCase):
    """FIX.1519: a cover with no widened span keeps the course's own laying, with no slits filled."""

    def laid(self, kind, width, top=None):
        g = side_pieces.Geo("%s#cover:a" % KEY, (-width / 2.0, 0.0), (width / 2.0, 0.0), (0.0, 1.0), -side_pieces.ENCLOSURE_BAND / 2.0,
                            side_pieces.ENCLOSURE_BAND / 2.0, side_pieces.sc.run_course(KEY, 1, side_pieces.ENCLOSURE_BAND))
        rng = random.Random(side_pieces.seed_of(g.key))
        tall = top if top and top > 0.0 else None
        ps = side_pieces.lay_stone_wall(g, rng, kind, 0.0, width, tall=tall) \
            if kind in side_pieces.WALL_BOX_KINDS else side_pieces.lay_course(g, rng, kind, 0.0, width)
        ps = [p for p in ps if p.role in side_pieces.COVER_ROLES and p.h > 0.0]
        return [[p.mesh, int(side_variants.choose(p.mesh, p.kind, KEY, p.x, p.y, False)[0]), round(p.x, 3), round(p.z, 3),
                 round(p.y, 3), round(2.0 * p.wr, 3), round(p.h, 3), round(p.yaw - g.dir, 4), "%06x" % int(p.tint)] for p in ps]

    def test_every_course_without_a_span_gives_only_its_own_laying(self):
        for kind in side_pieces.SPEC:
            with self.subTest(kind=kind):
                got = side_pieces.cover_of(face(), "a", "course:" + kind, "", {}, set(), KEY)
                self.assertEqual(got["stones"], self.laid(kind, WIDTH))


class TheCoverStandsAsHighAsTheCourseBeside(unittest.TestCase):
    """FIX.1517: a hedge's or a rock face's cover was laid as wide as the window, so about 1 high in a course of 2 to 6: a notch, and the leaf over it."""

    def side(self, direction):
        out = side_pieces.pw.SIDES[direction]
        mid, along = (out[0] * 8.0, out[1] * 8.0), (abs(out[1]), abs(out[0]))
        ends = [(mid[0] + s * along[0], mid[1] + s * along[1]) for s in (-8.0, 8.0)]
        return side_pieces.Geo(KEY, ends[0], ends[1], out, -1.6, 1.6, side_pieces.sc.run_course(KEY, 1, 3.2))

    def piece(self, g, u, wide, kind="hedgerow", role="enclosure", tall=None, mesh=None):
        p = side_pieces.make(g, side_pieces.random.Random(1), kind, role, u, wide, 0.0)
        p.h, p.mesh = tall or p.h, mesh or p.mesh
        return p

    def cover(self, pieces, direction="north", kind="hedgerow", face_of="a"):
        g = self.side(direction)
        ps = [self.piece(g, *row[:2], **(row[2] if len(row) > 2 else {})) for row in pieces]
        window = {"at": [0.0, 0.0], "width": 1.2, "height": 2.2, "depth": 1.2}
        far = "b" if face_of == "a" else "a"
        looks = {face_of: direction, far: AWAY[direction]}
        row = {"key": KEY, "drawer": "way_object", "kind": "door", "leaf": {"kind": "thicket", "hinge": "a", "size": [1.2, 2.2]},
               "faces": {f: {"room": "1" if f == "a" else "2", "dir": looks[f], "frame": "world", "covered": f == face_of, "secret": f == face_of, "window": dict(window)}
                         for f in "ab"}}
        middle = g.xy(8.0, 0.0)
        rec = {"enclosure": {"kind": kind, "family": "natural"}, "family": "natural",
               "entrance": {"at": [middle[0] + side_pieces.PLAN_SHIFT, middle[1] + side_pieces.PLAN_SHIFT], "width": 1.2}}
        answers, _, _ = side_pieces.face_walls({"pieces": {KEY: ps}, "geos": {KEY: g}, "sides": {KEY: rec}}, [], {KEY: row}, {})
        got = answers[KEY]["faces"][face_of]
        self.assertEqual(got["wall"], "course:" + kind)
        return got["cover"]["stones"], ps, g

    def top(self, stones):
        return max(s[3] + s[6] for s in stones)

    def seen(self, p):
        return p.h * (1.0 - p.blo)

    def test_a_cover_is_as_high_as_the_lower_of_the_two_beside_it(self):
        for kind in ("hedgerow", "forest_edge", "cliff_face", "shore", "bank"):
            for wide in ((4.4, 5.6), (5.6, 4.4), (5.0, 5.0)):
                with self.subTest(kind=kind, wide=wide):
                    stones, ps, _ = self.cover([(4.0, wide[0], {"kind": kind}), (12.0, wide[1], {"kind": kind})], kind=kind)
                    low = min(ps, key=self.seen)
                    self.assertAlmostEqual(self.top(stones), self.seen(low), places=2)
                    self.assertLessEqual(self.top(stones), min(self.seen(p) for p in ps) + 0.01, "it stands out from neither neighbour")

    def test_the_height_comes_from_a_piece_of_the_courses_own_size(self):
        stones, ps, _ = self.cover([(4.0, 4.4), (12.0, 5.6)])
        tall = max(stones, key=lambda s: s[3] + s[6])
        self.assertEqual((tall[0], tall[5], tall[6]), (ps[0].mesh, round(2.0 * ps[0].wr, 3), round(ps[0].h, 3)))
        self.assertAlmostEqual(tall[3], -ps[0].blo * ps[0].h, places=2, msg="as deep in the ground as the piece beside it")

    def test_a_tree_behind_the_hedge_is_not_the_hedges_height(self):
        plain, _, _ = self.cover([(4.0, 4.4), (12.0, 4.4)], kind="forest_edge")
        wooded, _, _ = self.cover([(4.0, 4.4), (12.0, 4.4)] + [(u, 0.8, {"tall": 6.5, "mesh": "tree", "role": "small"}) for u in (6.6, 9.4)], kind="forest_edge")
        self.assertEqual(wooded, plain)

    def test_a_rock_grown_tall_on_a_slope_is_not_copied_stretched(self):
        rock = {"kind": "cliff_face", "tall": 4.7}
        stones, ps, _ = self.cover([(6.0, 1.9, rock), (10.0, 1.9, rock)], kind="cliff_face")
        self.assertTrue(all(s[6] <= side_pieces.piece_height("cliff_face", s[5]) + 0.01 for s in stones), stones)
        self.assertLess(self.top(stones), self.seen(ps[0]))

    def test_beside_a_missing_neighbour_the_cover_leans_on_the_one_that_stands(self):
        for direction in AWAY:
            for face_of in "ab":
                for u in (4.0, 12.0):
                    with self.subTest(direction=direction, face=face_of, u=u):
                        stones, ps, g = self.cover([(u, 4.4)], direction, face_of=face_of)
                        tall = max(stones, key=lambda s: s[3] + s[6])
                        self.assertAlmostEqual(self.top(stones), self.seen(ps[0]), places=2)
                        out = side_pieces.pw.SIDES[direction]
                        middle = g.xy(8.0, 0.0)
                        toward = (ps[0].x - middle[0]) * -out[1] + (ps[0].y - middle[1]) * out[0]
                        self.assertGreater(tall[2] * toward, 0.0, "it runs into the course, not past the end of it")
                        self.assertLessEqual(abs(tall[2]) - ps[0].ar, -0.6 + 0.01, "and still closes the window from edge to edge")

    def test_with_no_course_beside_it_the_cover_stays_as_laid(self):
        far, _, _ = self.cover([(1.0, 1.2), (15.0, 1.2)])
        self.assertEqual(far, side_pieces.course_stones("hedgerow", 1.2, None, KEY, "a"))

    def test_the_same_way_gets_the_same_cover_every_bake(self):
        beside = [(4.0, 4.4), (12.0, 5.6)]
        self.assertEqual(self.cover(beside)[0], self.cover(beside)[0])

    def test_built_courses_take_no_extra_piece_from_beside(self):
        for kind in ("fence", "palisade", "building_back"):
            with self.subTest(kind=kind):
                got, _, _ = self.cover([(4.0, 4.4), (12.0, 4.4)], kind=kind)
                laid = side_pieces.course_stones(kind, 1.2, None, KEY, "a")
                self.assertEqual([s[:3] + [s[4], s[5]] for s in got], [s[:3] + [s[4], s[5]] for s in laid])

    def footed(self, kind, lows, highs):
        g = self.side("north")
        ps = []
        for u, h, sink in zip((6.6, 9.4), lows, highs, strict=True):
            p = self.piece(g, u, 1.0, kind=kind, tall=h)
            p.under, p.z = 3.0, 3.0 - sink
            ps.append(p)
        window = {"at": [0.0, 0.0], "width": 1.2, "height": 2.2, "depth": 1.2}
        row = {"key": KEY, "drawer": "way_object", "kind": "door", "leaf": {"kind": "thicket", "hinge": "a", "size": [1.2, 2.2]},
               "faces": {f: {"room": "1" if f == "a" else "2", "dir": "north" if f == "a" else "south", "frame": "world", "covered": f == "a",
                             "secret": f == "a", "window": dict(window)} for f in "ab"}}
        middle = g.xy(8.0, 0.0)
        rec = {"enclosure": {"kind": kind, "family": "natural"}, "family": "natural",
               "entrance": {"at": [middle[0] + side_pieces.PLAN_SHIFT, middle[1] + side_pieces.PLAN_SHIFT], "width": 1.2}}
        answers, _, _ = side_pieces.face_walls({"pieces": {KEY: ps}, "geos": {KEY: g}, "sides": {KEY: rec}}, [], {KEY: row}, {})
        face_got = answers[KEY]["faces"]["a"]
        return face_got["cover"]["stones"], face_got["flanks"]

    def test_a_straight_cover_has_the_sink_and_top_of_the_lower_piece_beside(self):
        for kind in ("drystone_wall", "ruined_wall", "fence", "field_fence"):
            for heights, sinks in (((1.9, 2.4), (0.2, 0.3)), ((2.4, 1.9), (0.3, 0.2))):
                with self.subTest(kind=kind, heights=heights):
                    stones, _ = self.footed(kind, heights, sinks)
                    self.assertEqual({(s[3], s[6]) for s in stones}, {(-0.2, 1.9)})

    def test_the_height_beside_is_counted_from_the_ground_not_from_the_pieces_foot(self):
        _, flanks = self.footed("drystone_wall", (1.9, 2.4), (0.17, 0.4))
        self.assertEqual(flanks, [1.73, 2.0])


class TheConcealedFramesTag(unittest.TestCase):
    """FIX.1519: the side tile's frame pieces of a way hidden from one face are tagged to the rooms that may see the way."""

    KEY = "1:north|2:south"

    def tagged(self, covered=True, framed=True):
        g = side_pieces.Geo(self.KEY, (0.0, 0.0), (16.0, 0.0), (0.0, 1.0), -1.6, 1.6, side_pieces.sc.run_course(self.KEY, 1, 3.2))
        ps = [side_pieces.make(g, side_pieces.random.Random(1), "fence", "enclosure", u, 3.0, 0.0) for u in (4.0, 12.0)]
        if framed:
            ps += [side_pieces.make(g, side_pieces.random.Random(1), "fence", "frame", u, 0.4, 0.0) for u in (7.15, 8.85)]
        row = {"key": self.KEY, "drawer": "way_object", "kind": "door", "leaf": {"kind": "field_gate", "hinge": "a", "size": [1.2, 1.4]},
               "faces": {f: {"room": "1" if f == "a" else "2", "dir": "north" if f == "a" else "south", "frame": "world", "exit": True,
                             "covered": f == "a" and covered, "secret": f == "a" and covered,
                             "window": {"at": [0.0, 8.0] if f == "a" else [0.0, -8.0], "width": 1.2, "height": 1.4, "depth": 0.6}}
                         for f in "ab"}}
        rec = {"enclosure": {"kind": "fence", "family": "fence"}, "family": "fence",
               "entrance": {"at": [8.0 + side_pieces.PLAN_SHIFT, side_pieces.PLAN_SHIFT], "width": 1.2, "type": "gap", "state": "closed"}}
        result = {"pieces": {self.KEY: ps}, "geos": {self.KEY: g}, "sides": {self.KEY: rec}}
        side_pieces.face_walls(result, [], {self.KEY: row}, {})
        return result["concealed_frames"]

    def test_a_hidden_face_tags_its_frame_to_the_room_that_may_see_it(self):
        self.assertEqual(self.tagged(), {self.KEY: ["2"]})

    def test_a_way_with_no_frame_pieces_is_not_tagged(self):
        self.assertEqual(self.tagged(framed=False), {})

    def test_a_secret_face_without_a_cover_is_not_tagged(self):
        self.assertEqual(self.tagged(covered=False), {})

    def test_the_cover_spans_the_gap_where_the_hidden_frame_stands(self):
        g = side_pieces.Geo(self.KEY, (0.0, 0.0), (16.0, 0.0), (0.0, 1.0), -1.6, 1.6, side_pieces.sc.run_course(self.KEY, 1, 3.2))
        ps = [side_pieces.make(g, side_pieces.random.Random(1), "fence", "enclosure", u, 2.0, 0.0) for u in (6.0, 10.4)]
        ps += [side_pieces.make(g, side_pieces.random.Random(1), "fence", "frame", u, 0.4, 0.0) for u in (7.15, 8.85)]
        row = {"key": self.KEY, "drawer": "way_object", "kind": "door", "leaf": {"kind": "field_gate", "hinge": "a", "size": [1.2, 1.4]},
               "faces": {f: {"room": "1" if f == "a" else "2", "dir": "north" if f == "a" else "south", "frame": "world", "exit": True,
                             "covered": f == "a", "secret": f == "a",
                             "window": {"at": [0.0, 8.0] if f == "a" else [0.0, -8.0], "width": 1.2, "height": 1.4, "depth": 0.6}}
                         for f in "ab"}}
        rec = {"enclosure": {"kind": "fence", "family": "fence"}, "family": "fence",
               "entrance": {"at": [8.0 + side_pieces.PLAN_SHIFT, side_pieces.PLAN_SHIFT], "width": 1.2, "type": "gap", "state": "closed"}}
        result = {"pieces": {self.KEY: ps}, "geos": {self.KEY: g}, "sides": {self.KEY: rec}}
        answers, _, _ = side_pieces.face_walls(result, [], {self.KEY: row}, {})
        stones = answers[self.KEY]["faces"]["a"]["cover"]["stones"]
        self.assertLessEqual(min(s[2] - s[5] / 2.0 for s in stones), -1.4 + 0.01)
        self.assertGreaterEqual(max(s[2] + s[5] / 2.0 for s in stones), 1.0 - 0.01)


class TheWallAcrossTheWay(unittest.TestCase):
    """FIX.1195: how deep a way's window, its cover and its leaf stand is read from the one wall laid beside the way, on the side the face looks from."""

    KEY = "1:north|2:south"

    def rec(self, owner, **more):
        wear = {"look": ["", -1.0, "", [1.0, 1.0, 1.0]], "kit": "", "family": "worked", "pack": wall_kits.packs()["worked"]}
        return dict({"blocker": "kit", "faces": {k: dict(wear, cause="building" if k == owner else "stone") for k in "ab"}}, **more)

    def side(self):
        return side_pieces.Geo(self.KEY, (0.0, 0.0), (16.0, 0.0), (0.0, 1.0), -2.0, 2.0, None)

    def test_each_face_reads_the_wall_from_its_own_side(self):
        for owner, deep, thin in (("a", "north", "south"), ("b", "south", "north")):
            for way in ({}, {"doorway": {"file": "dungeonkit/gate", "opening": {"width": 2.7, "height": 3.4, "depth": 1.1}}}):
                rec = self.rec(owner, **way)
                span = side_kits.wall_span(rec, self.KEY)
                own, other = (side_pieces.kit_across(rec, self.KEY, self.side(), d, 0.0) for d in (deep, thin))
                self.assertGreater(span[owner], side_kits.LINING_DEPTH)
                self.assertEqual((own["depth"], other["depth"]), (side_kits.LINING_DEPTH, span[owner]))
                self.assertEqual(own["reach"], other["reach"][::-1])
                self.assertEqual(own["through"], other["through"])
                for got, into in ((own, span[owner]), (other, side_kits.LINING_DEPTH)):
                    self.assertAlmostEqual(got["reach"][0], into, places=2)
                    self.assertLessEqual(got["near"], got["reach"][0] + 0.001, "the leaf does not stand out of the wall")

RING = {"of": "ring", "path": "wall.glb", "scale": 2.0, "width": 5.0, "height": 6.0, "foot": -0.25, "shade": 2, "turned": True, "span": [-3.0, 0.0]}


class TheGapInTheTownRing(unittest.TestCase):
    """FIX.1983: the town ring's gap at a hidden way with no gate stood open; the run that closes it is the cover of the face in the
    ring's frame, and of no other."""

    KEY = "1:north|2:south"
    RUN = MappingProxyType({"path": "wall.glb", "scale": 1.0, "stretch": 1.36, "width": 5.45, "height": 2.4, "foot": -0.15, "shade": 2,
                            "span": (2.0, 2.44)})

    COURSE = MappingProxyType({"of": "course", "kind": "fence", "mesh": "fence", "piece": "", "colour": "", "stones": []})

    def geo(self, ends=((0.0, 0.0), (16.0, 0.0))):
        return side_pieces.Geo(self.KEY, *ends, side_pieces.pw.SIDES["south"], -1.6, 1.6, side_pieces.sc.run_course(self.KEY, 1, 3.2))

    def beside_a_course(self, off_middle=0.0):
        faces = {"b": {"room": "2", "dir": "south", "covered": True, "secret": True, "window": {"at": [0.0, -8.0]}}}
        answers = {"b": {"wall": "course:fence", "cover": dict(self.COURSE)}}
        info = {"row": {"cover_wall": dict(self.RUN)}, "off_middle": off_middle, "geo": self.geo()}
        side_pieces.gap_covers(faces, answers, {"2:south|": info})
        return answers["b"]["cover"]

    def covers(self, secret=True, off_middle=0.0, run=None, ends=((0.0, 0.0), (16.0, 0.0))):
        g = self.geo(ends)
        row = {"key": self.KEY, "drawer": "way_object", "kind": "door", "leaf": {"kind": "field_gate", "hinge": "a", "size": [2.9, 1.4]},
               "faces": {f: {"room": "1" if f == "a" else "2", "dir": "north" if f == "a" else "south", "frame": "world", "exit": True,
                             "covered": f == "b" and secret, "secret": f == "b" and secret,
                             "window": {"at": [0.0, 8.0] if f == "a" else [0.0, -8.0], "width": 2.9, "height": 1.4, "depth": 0.6}}
                         for f in "ab"}}
        ring = {"apart": {"2:south|": "ring:town/2#0"}, "laid": [],
                "plan": {"2:south|": {"gate": True, "kind": "palisade", "gate_cover": {"cover": dict(run or self.RUN), "off_middle": off_middle}}}}
        result = {"pieces": {}, "geos": {"ring:town/2#0": g}, "sides": {}, "ring": ring}
        answers, _, _ = side_pieces.face_walls(result, [], {self.KEY: row}, {})
        return {f: answers[self.KEY]["faces"][f]["cover"] for f in "ab"}

    def test_the_face_in_the_rings_frame_is_closed_by_the_run(self):
        got = self.covers()
        self.assertIsNone(got["a"])
        self.assertEqual(got["b"], dict(self.RUN, of="ring", turned=False, span=[2.0, 2.44]))

    def test_an_open_way_leaves_the_gap_open(self):
        self.assertEqual(self.covers(secret=False), {"a": None, "b": None})

    def test_a_face_with_a_course_of_its_own_keeps_it_in_front_and_the_run_behind(self):
        cover = self.beside_a_course()
        self.assertEqual(cover, dict(self.COURSE, behind=dict(self.RUN, of="ring", turned=False, span=[2.0, 2.44])))
        self.assertTrue(way_records.cover_ok(cover, "course:fence"))

    def test_only_a_run_of_the_ring_stands_behind_a_course(self):
        cover = self.beside_a_course()
        for bad in (dict(cover, behind=dict(self.COURSE)), dict(cover, behind=dict(cover["behind"], scale=0.0)),
                    dict(cover["behind"], behind=dict(cover["behind"]))):
            self.assertFalse(way_records.cover_ok(bad, "course:fence"), bad)

    def test_a_hidden_face_in_the_rings_gap_gets_the_run_unless_drawn_rocks_fill_it(self):
        words = way_records.MADE_LEAVES + way_records.OWN_STANDING + ("rocks", "growth", "cloth", "curtain", "none", "")
        worn = [None, {"of": "kit", "family": "stone", "kit": "city", "reach": [0.0, 0.0]}] + [{"of": "leaf", "word": word} for word in words]
        walls = ("none", "kit", "course:city", "model:inn", "land")
        cases = [(wall, own) for wall in walls for own in worn] + [("course:fence", dict(self.COURSE))]
        faces = {"b": {"room": "2", "dir": "south", "covered": True, "secret": True, "window": {"at": [0.0, -8.0], "width": 2.9, "height": 2.4}}}
        open_to_sight = []
        for wall, own in cases:
            answers = {"b": {"wall": wall, "cover": own and dict(own)}}
            side_pieces.gap_covers(faces, answers, {"2:south|": {"row": {"cover_wall": dict(self.RUN)}, "off_middle": 0.0, "geo": self.geo()}})
            cover = answers["b"]["cover"] or {}
            if wall != "none" and own == {"of": "leaf", "word": "rocks"}:
                if cover != own:
                    open_to_sight.append((wall, own))
                continue
            closing = cover.get("behind") if cover.get("of") == "course" else cover
            if not (closing and closing.get("of") == "ring" and way_records.cover_ok(cover, wall)):
                open_to_sight.append((wall, own))
        self.assertEqual(open_to_sight, [])

    def test_a_face_with_a_kit_wall_of_its_own_keeps_it_before_the_run(self):
        own = {"of": "kit", "family": "stone", "kit": "city", "reach": [0.3, 0.15]}
        faces = {"b": {"room": "2", "dir": "south", "covered": True, "secret": True, "window": {"at": [0.0, -8.0], "width": 2.9, "height": 2.4}}}
        for span, kept in (((2.0, 2.44), True), ((-0.2, 0.2), True), ((-1.0, 1.0), False)):
            answers = {"b": {"wall": "kit", "cover": dict(own)}}
            side_pieces.gap_covers(faces, answers, {"2:south|": {"row": {"cover_wall": dict(self.RUN, span=span)}, "off_middle": 0.0, "geo": self.geo()}})
            cover = answers["b"]["cover"]
            self.assertEqual(cover["of"], "ring", span)
            self.assertEqual(cover.get("bay"), dict(own, width=2.9, height=2.4) if kept else None, span)
            self.assertTrue(way_records.cover_ok(cover, "kit"), span)

    def test_a_run_that_does_not_fit_the_window_is_listed_and_not_laid(self):
        faces = {"b": {"room": "2", "dir": "south", "covered": True, "secret": True, "window": {"at": [0.0, -8.0]}}}
        answers = {"b": {"wall": "course:fence", "cover": dict(self.COURSE)}}
        info = {"row": {"cover_wall": dict(self.RUN)}, "off_middle": 1.0, "geo": self.geo()}
        self.assertEqual(side_pieces.gap_covers(faces, answers, {"2:south|": info}), ["2:south: the ring's gap is 1.00 off the way's window"])
        self.assertEqual(answers["b"]["cover"], self.COURSE)

    def test_a_leaning_runs_rise_is_turned_to_the_faces_own_hand(self):
        run = dict(self.RUN, rise=0.3)
        self.assertEqual(self.covers(run=run)["b"]["rise"], 0.3)
        self.assertEqual(self.covers(run=run, ends=((16.0, 0.0), (0.0, 0.0)))["b"]["rise"], -0.3)


class SetWallsWritesTheCover(unittest.TestCase):
    def doc(self):
        row = {"key": "1:north|2:south", "drawer": "way_object", "kind": "door", "leaf": {"kind": "field_gate", "hinge": "a", "size": [2.9, 1.4]},
               "faces": {"a": {"room": "1", "covered": True, "window": {"at": [0.0, 8.0], "width": 2.9, "height": 1.4}},
                         "b": {"room": "2", "covered": False, "window": {"at": [0.0, -8.0], "width": 2.9, "height": 1.4}}}}
        return {"sides": {"schema": 1, "rows": {row["key"]: json.loads(json.dumps(row))}}}, row["key"]

    def test_the_cover_is_written_with_the_wall(self):
        doc, key = self.doc()
        cover = side_pieces.cover_of(face(), "a", "course:drystone_wall", "worked", {}, set())
        way_records.set_walls(doc, {key: {"faces": {"a": {"wall": "course:drystone_wall", "depth": 0.6, "cover": cover},
                                                    "b": {"wall": "course:drystone_wall", "depth": 0.6, "cover": None}}, "hinge": "a"}})
        faces = doc["sides"]["rows"][key]["faces"]
        self.assertEqual((faces["a"]["cover"], faces["b"]["cover"]), (cover, None))

    def test_the_jamb_a_leaf_stands_at_is_written_and_taken_back(self):
        doc, key = self.doc()
        window = doc["sides"]["rows"][key]["faces"]["b"]["window"]
        way_records.set_walls(doc, {key: {"faces": {"b": {"wall": "kit", "depth": 0.5, "near": -0.0214}}, "hinge": "b"}})
        self.assertEqual((window["depth"], window["near"]), (0.5, -0.021))
        way_records.set_walls(doc, {key: {"faces": {"b": {"wall": "course:fence", "depth": 0.6}}, "hinge": "b"}})
        self.assertNotIn("near", window)

    def test_a_cover_that_is_not_the_faces_wall_is_refused(self):
        kit = {"of": "kit", "family": "worked", "kit": "", "reach": [0.7, 0.7]}
        course = side_pieces.cover_of(face(), "a", "course:hedgerow", "natural", {}, set())
        for wall, cover in (("course:drystone_wall", kit), ("kit", course), ("course:drystone_wall", course), ("kit", {"of": "slab"}), ("kit", None),
                            ("kit", dict(kit, reach=0.7)), ("kit", dict(kit, reach=[0.7, -0.1]))):
            doc, key = self.doc()
            with self.assertRaises(ValueError, msg="%s %s" % (wall, cover)):
                way_records.set_walls(doc, {key: {"faces": {"a": {"wall": wall, "depth": 0.6, "cover": cover}}, "hinge": "a"}})

    def test_a_face_not_covered_takes_no_cover(self):
        doc, key = self.doc()
        with self.assertRaises(ValueError):
            way_records.set_walls(doc, {key: {"faces": {"b": {"wall": "kit", "depth": 0.6, "cover": {"of": "kit", "family": "worked", "kit": "", "reach": [0.7, 0.7]}}},
                                              "hinge": "a"}})


    def closed_by(self, cover, secret):
        doc, key = self.doc()
        doc["sides"]["rows"][key]["faces"]["a"]["secret"] = secret
        way_records.set_walls(doc, {key: {"faces": {f: {"wall": "kit", "depth": 0.6, "cover": cover} for f in "ab"}, "hinge": "a"}})
        return [doc["sides"]["rows"][key]["faces"][f]["cover"] for f in "ab"]

    def test_a_ring_wall_closes_a_secret_way_for_both_its_faces(self):
        self.assertEqual(self.closed_by(RING, True), [RING, RING])
        with self.assertRaises(ValueError):
            self.closed_by(RING, False)

    def test_a_ring_cover_without_size_or_depth_is_refused(self):
        self.assertTrue(way_records.cover_ok(dict(RING, stretch=1.36), "none"))
        for wrong in ({"stretch": 0.0}, {"scale": 0.0}, {"width": 0.0}, {"height": -1.0}, {"span": [0.0, -3.0]}):
            with self.assertRaises(ValueError, msg=wrong):
                self.closed_by(dict(RING, **wrong), True)

    def test_a_ring_cover_with_a_bay_that_is_no_kit_wall_is_refused(self):
        bay = {"of": "kit", "family": "worked", "kit": "", "reach": [0.5, 0.15], "width": 4.0, "height": 4.15}
        self.assertTrue(way_records.cover_ok(dict(RING, bay=bay), "kit"))
        for wrong in (dict(bay, of="leaf"), dict(bay, reach=[0.5]), dict(bay, width=0.0), {"of": "kit"}, 3):
            self.assertFalse(way_records.cover_ok(dict(RING, bay=wrong), "kit"), wrong)


if __name__ == "__main__":
    unittest.main()
