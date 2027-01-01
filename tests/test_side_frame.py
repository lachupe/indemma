"""FEAT.67 P2.2 S2: an entrance's frame takes timber (or stone), never the enclosure's foliage green."""
import random
import types
import unittest

import numpy as np

from bake.side_pieces import piece_footing
from bake.side_pieces import side_frame as fr
from bake.side_pieces import side_pieces as sp
from bake.side_pieces import side_small


class Geo:
    dir = 0.0
    lo, hi, L = -1.0, 1.0, 10.0

    def uv(self, x, y):
        return (x, y)

    def xy(self, u, v):
        return (u, v)


def pieces(kind, etype):
    rec = {"entrance": {"type": etype, "at": [sp.PLAN_SHIFT + 5.0, sp.PLAN_SHIFT], "width": 2.0}, "enclosure": {"family": "plant"}}
    return fr.frame_pieces(sp, Geo(), random.Random(1), rec, kind)[0]


def families(etype):
    out = []
    for family in ("plant", "wall", "ruin", "front", "rock", "fence", "wood", "water", ""):
        rec = {"entrance": {"type": etype, "at": [sp.PLAN_SHIFT + 5.0, sp.PLAN_SHIFT], "width": 2.0}, "enclosure": {"family": family}}
        out.append((family, fr.frame_pieces(sp, Geo(), random.Random(1), rec, "hedgerow")[0]))
    return out


def green(col):
    return fr.is_green(col)


class NoBareFrame(unittest.TestCase):
    """FEAT.144 T14 (the user, D5 answer 6: no bare door frame): a way into a space lays no post, lintel or any piece, in any course."""

    def test_a_portal_lays_nothing_in_any_family(self):
        for family, found in families("portal"):
            self.assertEqual(found, [], family)

    def test_every_type_the_bake_gives_a_way_is_a_rule_or_lays_nothing(self):
        # a way kind's entrance type that no branch of frame_pieces names lays no guessed posts: only the types with a frame rule do
        for kind, (etype, _state) in sp.sc.ENTRANCES.items():
            for family, found in families(etype):
                for piece in found:
                    self.assertIn(etype, ("doorway", "gate", "gateway", "portcullis", "breach", "postern", "gap", "stile", "cleft", "ford",
                                          "archway"), (kind, etype, family, piece.role))


def laid(family, etype, leaf="none", kind="hedgerow", secret=False, hung=""):
    rec = {"entrance": {"type": etype, "at": [sp.PLAN_SHIFT + 5.0, sp.PLAN_SHIFT], "width": 2.0, "state": leaf, "leaf": hung}, "enclosure": {"family": family},
           "secret": secret}
    return fr.frame_pieces(sp, Geo(), random.Random(1), rec, kind)[0]


class FieldGates(unittest.TestCase):
    """FEAT.67 S4c C3 (FEAT.144's answer; the user's D5 answers 1, 5, 6): a door in a hedge, a fence, a wood or a low stone wall hangs on two field-gate
    posts, never under a lintel; a full door frame stands only in a built wall; a secret is never framed (D4)."""
    KINDS = {"hedge": "hedgerow", "fence": "fence", "wood": "forest_edge", "wall": "drystone_wall", "ruin": "ruined_wall"}

    def test_a_door_in_a_field_course_hangs_on_field_gate_posts(self):
        for family in fr.FIELD_GATE:
            for etype, leaf in (("gap", "closed"), ("gap", "locked"), ("gate", "closed"), ("doorway", "closed"), ("gateway", "none")):
                ps = laid(family, etype, leaf, self.KINDS[family])
                self.assertEqual([p.role for p in ps], ["frame", "frame"], (family, etype))
                self.assertTrue(all(p.h == fr.FIELD_GATE_H for p in ps), (family, etype))

    def test_a_low_stone_walls_gate_posts_are_its_own_stone(self):
        for family in fr.STONE_GATE:
            kind = self.KINDS[family]
            for p in laid(family, "gap", "closed", kind):
                self.assertEqual(p.mesh, "rock")
                self.assertFalse(fr.is_green(p.tint))
                self.assertLessEqual(max((p.tint >> 16) & 255, (p.tint >> 8) & 255, p.tint & 255), fr.WALL_MAX, hex(p.tint))

    def test_a_green_courses_gate_posts_are_timber(self):
        for kind in ("hedgerow", "bramble", "reed_bed"):
            for etype, leaf in (("gap", "closed"), ("gate", "closed"), ("stile", "none")):
                ps = laid("hedge", etype, leaf, kind)
                self.assertTrue(ps, (kind, etype))
                self.assertFalse([p for p in ps if fr.is_green(p.tint)], (kind, etype))

    def test_a_palisades_gate_posts_stand_above_its_stakes(self):
        ps = laid("", "gap", "closed", fr.PALISADE)
        self.assertEqual(len(ps), 2)
        self.assertTrue(all(p.h > sp.SPEC["palisade"][2] for p in ps))

    def test_no_lintel_but_in_a_built_wall(self):
        for family in ("hedge", "fence", "wood", "wall", "ruin", "rock", "bank", "water", "plant", ""):
            for etype in fr.FRAMED:
                self.assertFalse([p for p in laid(family, etype, "closed") if p.role == "lintel"], (family, etype))
        for etype in fr.FRAMED:
            self.assertTrue([p for p in laid("front", etype, "closed", "building_back") if p.role == "lintel"], etype)

    def test_a_door_in_a_rock_face_is_its_mouth_not_a_frame(self):
        self.assertEqual(laid("rock", "doorway", "closed", "cliff_face"), [])

    def test_a_plain_break_has_no_posts(self):
        for family in ("hedge", "fence", "wood"):
            self.assertEqual(laid(family, "gap", "none", self.KINDS[family]), [], family)

    def test_a_secret_is_never_framed(self):
        for family in fr.FIELD_GATE + fr.BUILT_WALLS + ("rock",):
            for etype in ("gap", "gate", "doorway", "secret"):
                self.assertEqual(laid(family, etype, "closed", secret=True), [], (family, etype))
                self.assertEqual(laid(family, etype, "secret"), [], (family, etype))


def look(family, etype, state="closed", leaf="plank", kind="", flank=None, secret=False, width=2.0, door=True):
    """side_frame.entrance_look() of a synthetic entrance with a door whose baked look (DoorLook) is `leaf`."""
    found = {"found_leaf": "branches", "found_material": "growth"} if secret else {}
    d = dict({"leaf": leaf, "material": "timber", "secret": secret}, **found) if door else None
    return fr.entrance_look(d, {"type": etype, "width": width, "state": state}, family, flank, kind, secret)


def post_tops(family, etype, state, kind):
    return [p.h for p in laid(family, etype, state, kind) if p.role == "frame"]


class Look(unittest.TestCase):
    """FEAT.217: the bake decides each entrance's frame, leaf and the leaf's size; a leaf is never taller than its posts or wider than its gap."""
    KINDS = FieldGates.KINDS

    def test_a_field_gate_in_a_hedge_or_low_wall_stands_under_its_posts(self):
        for family in ("hedge", "fence", "wall", "ruin"):
            for etype in ("gap", "gate", "doorway"):
                for leaf in ("plank", "slab", "pair", "kit"):
                    got = look(family, etype, leaf=leaf)
                    self.assertEqual((got["frame"], got["leaf"]), ("posts", leaf), (family, etype, leaf))
                    tops = post_tops(family, etype, "closed", self.KINDS[family])
                    self.assertEqual(len(tops), 2, (family, etype))
                    # FIX.922: the cut between the posts is the way's opening, the leaf fills it (no margin of the bake's own)
                    self.assertLessEqual(got["opening"][1], min(tops) + 1e-9, (family, etype))
                    self.assertLessEqual(got["opening"][1], fr.FIELD_GATE_H + 1e-9)
                    self.assertAlmostEqual(got["opening"][0], 2.0)
                    self.assertNotIn("leaf_size", got)

    def test_a_palisades_gate_is_under_its_posts(self):
        got = look("", "gap", kind=fr.PALISADE, leaf="palisade_gate")
        self.assertEqual(got["frame"], "posts")
        self.assertLessEqual(got["opening"][1], min(post_tops("", "gap", "closed", fr.PALISADE)) + 1e-9)

    def test_a_gate_keeps_its_look_on_field_gate_posts(self):
        for leaf in ("iron_gate", "field_gate"):
            got = look("hedge", "gap", leaf=leaf)
            self.assertEqual((got["frame"], got["leaf"]), ("posts", leaf))

    def test_a_natural_leaf_in_a_hedge_lays_no_posts_a_plank_still_does(self):
        for family in ("hedge", "fence", "wood"):
            for leaf in ("thicket", "branches", "boulder", "heap", "log", "burrow", "plug", "rockdoor"):
                got = look(family, "gap", leaf=leaf)
                self.assertEqual((got["frame"], got["leaf"], got.get("opening")), ("none", leaf, None), (family, leaf))
                ps = [p for p in laid(family, "gap", "closed", self.KINDS[family], hung=leaf) if p.role == "frame"]
                self.assertEqual(ps, [], (family, leaf))
            got = look(family, "gap", leaf="plank")
            self.assertEqual((got["frame"], got["leaf"]), ("posts", "plank"), family)
            self.assertEqual(len([p for p in laid(family, "gap", "closed", self.KINDS[family], hung="plank") if p.role == "frame"]), 2, family)

    def test_a_secret_lays_no_frame_of_its_own(self):
        # FIX.793 S3: no course runs whole over a secret; the game's WayObject draws its cover and, once found, its leaf (the side row's)
        for family in fr.FIELD_GATE + fr.BUILT_WALLS + ("rock",):
            for etype in ("gap", "gate", "doorway", "secret"):
                got = look(family, etype, "secret", secret=True)
                self.assertEqual((got["frame"], got.get("opening")), ("none", None), (family, etype))
            self.assertNotIn("found_leaf", look(family, "doorway", "secret", secret=True, door=False), "no door, no found leaf of the bake's")

    def test_a_portal_has_no_frame(self):
        for family in ("hedge", "fence", "wood", "wall", "ruin", "front", "rock", "water", ""):
            for state in ("closed", "locked", "none"):
                self.assertEqual(look(family, "portal", state)["frame"], "none", (family, state))

    def test_an_arch_with_a_flank_is_framed_arch(self):
        flank = {"kind": "town_wall", "units": 2.5}
        for family in ("hedge", "fence", "wood", "bank", ""):
            for etype in ("archway", "gateway"):
                self.assertEqual(fr.frame_of(etype, family, "none", flank), "arch", (family, etype))
        self.assertEqual(fr.frame_of("archway", "hedge", "none", None), "arch_open")
        self.assertEqual(fr.frame_of("archway", "wall", "none", None), "arch")

    def test_every_hung_leaf_fits_its_gap_and_its_frame(self):
        flank = {"kind": "town_wall", "units": 2.5}
        for etype in {t for t, _s in sp.sc.ENTRANCES.values()}:
            for family in ("hedge", "fence", "wood", "wall", "ruin", "front", "rock", "water", "bank", ""):
                for kind in ("", fr.PALISADE):
                    for state in ("closed", "locked", "none"):
                        for f in (None, flank):
                            for width in (0.8, 1.4, 3.2):
                                got = look(family, etype, state, kind=kind, flank=f, width=width)
                                self.assertIn(got["frame"], fr.FRAMES)
                                if got.get("opening"):
                                    w, h = got["opening"]
                                    self.assertLessEqual(w, width, (etype, family, state))
                                    if got["frame"] == "posts_lintel":
                                        self.assertLessEqual(h, fr.LINTEL_LIFT + 1e-9)

    def test_the_header_carries_the_frame_and_names_no_leaf(self):
        got = look("hedge", "gap")
        self.assertEqual(fr.header_look(got), {"frame": "posts", "opening": got["opening"]})

    def test_the_entrance_frames_the_edge_steps_leaf_and_chooses_none(self):
        for leaf in ("plank", "kit", "timber_gate", "thicket", "none"):
            for family in ("hedge", "fence", "wall", "front", "rock"):
                for state in ("closed", "none", "secret"):
                    self.assertEqual(look(family, "gate", state, leaf=leaf, secret=state == "secret")["leaf"], leaf, (leaf, family, state))


class FrameColour(unittest.TestCase):
    def test_a_built_walls_lintel_is_darker_than_its_posts(self):
        lum = lambda c: ((c >> 16) & 255) + ((c >> 8) & 255) + (c & 255)
        for kind in ("building_back", "town_wall", "hedgerow"):
            ps = laid("front", "doorway", "closed", kind)
            post = [lum(p.tint) for p in ps if p.mesh == "post"]
            lint = [lum(p.tint) for p in ps if p.role == "lintel"]
            self.assertLess(max(lint), min(post), kind)

    def test_a_stone_enclosure_keeps_stone_posts(self):
        self.assertEqual(fr.frame_colours(0x9a9486)[0], 0x9a9486)
        self.assertFalse(green(fr.frame_colours(0x9a9486)[1]))

class WallStone(unittest.TestCase):
    """FIX.394: a stone wall run is weathered, varied, and no brighter than the land."""

    def test_wall_posts_vary_and_stay_under_the_land(self):
        land = 0x6b          # brightest channel of the regions' ground colours (0x666b5a, 0x686b5c ...): a sunlit top must not exceed it
        for kind in sp.WALL_BOX_KINDS:
            rng = random.Random(7)
            g = Geo()
            cols = [sp.make(g, rng, kind, "core", 1.0 + i, 1.0, 0.0).tint for i in range(40)]
            self.assertGreater(len(set(cols)), 10, kind)
            lean = {((c >> 16) & 255) - (c & 255) for c in cols}
            self.assertGreater(len(lean), 3, kind)           # warm and cool, not one grey
            for c in cols:
                self.assertLessEqual(max((c >> 16) & 255, (c >> 8) & 255, c & 255), land + 3, (kind, hex(c)))



class NothingUnheld(unittest.TestCase):
    """MAPEDIT.1346 (the user: "The door is a flying black square piece of unknown material"): a way's frame is only pieces that stand on the
    ground by themselves (a post, a stone, a rock, a step) or rest on what the frame stood (a lintel on its posts). A course is loose pieces
    with no face to cut into, so nothing that reads only as an opening cut into a face (a dark recess) stands in it, in any course."""

    STANDING = ("post", "field_wall", "rock", "step", "cobble")

    def every_frame(self):
        for family in fr.FIELD_GATE + fr.BUILT_WALLS + fr.GROWN_FAMILIES + ("rock", "water", "ruin", "front", ""):
            for etype in fr.FRAMED + ("gap", "gate", "stile", "cleft", "ford", "archway", "gateway"):
                for state in ("closed", "open", "none"):
                    for leaf in ("", "plank", "boulder", "thicket"):
                        for kind in ("hedgerow", "cliff_face", "drystone_wall", "building_back", fr.PALISADE):
                            yield (family, etype, state, leaf, kind), laid(family, etype, state, kind, hung=leaf)

    def test_every_piece_stands_on_the_ground_or_on_its_posts(self):
        for case, ps in self.every_frame():
            posts = [p for p in ps if p.role == "frame" and p.mesh in ("post", "block")]
            for p in ps:
                if p.mesh in self.STANDING:
                    self.assertEqual(p.lift, 0.0, (case, p.mesh))
                    continue
                self.assertEqual(p.mesh, "lintel", (case, p.mesh, p.role))
                under = [q for q in posts if abs(q.u - p.u) <= p.ar and abs(q.v - p.v) <= p.r + q.r and q.lift <= p.lift and q.lift + q.h >= p.lift - 0.01]
                self.assertEqual(len(under), 2, (case, "a lintel over no posts"))

    def test_buried_posts_meet_the_seated_lintel_even_after_miniature_rounding(self):
        for slope, scale in ((0.0, 1.0), (0.1, 1.0), (0.0, 0.5)):
            with self.subTest(slope=slope, scale=scale):
                ground = types.SimpleNamespace(cuts=None, closed=None, at=lambda x, y, rise=slope: (x - 5.0) * rise)
                held = fr.stand_frame(sp, ground, laid("front", "doorway", "closed"))
                side_small.shrink(Geo(), held, scale, 0.0)
                beam, = [p for p in held if p.role == "lintel"]
                posts = [p for p in held if p.mesh == "post"]
                self.assertEqual(len(posts), 2)
                self.assertAlmostEqual(beam.z, (fr.LINTEL_LIFT + 1.5 * slope) * scale)
                for post in posts:
                    self.assertLess(post.z, 0.0)
                    top = round(post.z * 100) + round(post.h * 100)
                    self.assertGreater(top, round(beam.z * 100))
                    self.assertLess(top, round((beam.z + beam.h) * 100))

    def test_a_field_gate_keeps_its_unextended_posts(self):
        ground = types.SimpleNamespace(cuts=None, closed=None, at=lambda x, y: x * 0.0)
        posts = fr.stand_frame(sp, ground, laid("hedge", "gate", "closed"))
        self.assertEqual([p.h for p in posts], [fr.FIELD_GATE_H, fr.FIELD_GATE_H])

    def test_a_field_gates_posts_stand_as_tall_as_the_course_beside_them(self):
        ground = types.SimpleNamespace(cuts=None, closed=None, at=lambda x, y: x * 0.0 + 3.0)
        for course in (0.9, 1.75, 2.0):
            for post in fr.stand_frame(sp, ground, laid("hedge", "gate", "closed"), course):
                self.assertLess(post.z, 3.0)
                self.assertAlmostEqual(post.z + post.h, 3.0 + course)

    def test_a_low_gate_post_on_a_slope_keeps_its_foot_in_the_ground_band(self):
        for slope in (0.0, 0.3, 0.6, 0.9, 1.1):
            for course in (0.9, 1.4, 2.0):
                ground = types.SimpleNamespace(cuts=None, closed=None, at=lambda x, y, rise=slope: x * rise)
                posts = fr.stand_frame(sp, ground, laid("hedge", "gate", "closed"), course)
                cols = [np.array([float(getattr(p, name)) for p in posts]) for name in ("x", "y", "z", "r", "h", "bhi")]
                with self.subTest(slope=slope, course=course):
                    self.assertTrue(posts)
                    self.assertEqual(piece_footing.check_footing(ground, *cols, np.zeros(len(posts), bool), np.zeros(len(posts)))[0].tolist(), [])
                    for post in posts:
                        self.assertGreaterEqual(post.z + post.h, post.under + course - 1e-6)

    def test_a_course_is_measured_over_the_ground_and_not_from_its_sunk_foot(self):
        ground = types.SimpleNamespace(cuts=None, closed=None, at=lambda x, y: x * 0.0 + 3.0)
        wall = [sp.Piece(Geo(), "field_wall", "enclosure", u, 0.0, 0.3, 1.0, h, 0.0, (0, 0, 0), 0.1, 0.6, "drystone_wall") for u, h in ((2.0, 2.0), (8.0, 1.5))]
        tree = sp.Piece(Geo(), "tree", "enclosure", 2.5, 0.0, 0.3, 1.0, 6.0, 0.0, (0, 0, 0), 0.1, 0.6, "drystone_wall")
        held, _ = sp.stand(ground, wall + [tree])
        self.assertEqual(len(held), 3)
        self.assertAlmostEqual(fr.gate_course(held, 5.0, 2.0, ["field_gate"]), 1.35, places=2)
        self.assertIsNone(fr.gate_course(held, 5.0, 2.0, ["stile"]))
        self.assertIsNone(fr.gate_course([], 5.0, 2.0, ["field_gate"]))

    def test_no_recess_mesh_can_be_written_or_drawn(self):
        import os
        import re
        self.assertNotIn("recess", sp.MESHES)
        here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        with open(os.path.join(here, "src", "runtime", "world", "side_draw.gd"), encoding="utf-8") as handle:
            text = handle.read()
        self.assertEqual(re.findall(r'"recess"', text), [])

    def test_a_rock_faces_doorway_is_its_gap_and_leaf(self):
        for leaf in ("", "plank", "boulder", "thicket"):
            ps = laid("rock", "doorway", "closed", "cliff_face", hung=leaf)
            self.assertEqual(ps, [], leaf)
            self.assertEqual(fr.frame_of("doorway", "rock", "closed", leaf=leaf), "recess")
            self.assertEqual(fr.opening_of("recess", "doorway", "rock", "closed", 1.2), [1.2, fr.MOUTH_H])


class StandsOnlyWhereItsSideCloses(unittest.TestCase):
    """FIX.833 (Cities, 2026-12-04): a way's frame stands only where its side closes; a side with no course of its own beside the way lays no
    frame and its entrance row names none (side_frame.frame_stands(), unframed(): the one rule side_pieces and side_small ask)."""

    class P:
        def __init__(self, role, u=0.0):
            self.role, self.u = role, u

    def rec(self, etype="gate", free=False, frame="posts"):
        return {"entrance": {"type": etype, "frame": frame, "opening": [2.0, 1.4], "leaf": "field_gate"},
                "enclosure": {"family": "hedge", "run": {"to_corner": not free}}}

    def test_no_course_beside_the_way_no_frame(self):
        self.assertFalse(fr.frame_stands(self.rec(), [], 0.0))
        self.assertFalse(fr.frame_stands(self.rec(), laid("wall", "gate"), 0.0))
        self.assertTrue(laid("wall", "gate"))

    def test_a_course_piece_the_land_or_a_ford_keeps_it(self):
        self.assertTrue(fr.frame_stands(self.rec(), [self.P("core")], 0.0))
        self.assertTrue(fr.frame_stands(self.rec(), [], 0.0, land_closed=True))
        self.assertTrue(fr.frame_stands(self.rec("ford", frame="none"), [], 0.0))

    def test_a_free_arch_with_no_course_never_stands(self):
        self.assertFalse(fr.frame_stands(self.rec("archway", free=True, frame="arch_open"), [], 0.0))
        self.assertFalse(fr.frame_stands(self.rec("archway", free=True, frame="arch"), laid("wall", "archway"), 0.0))

    def test_an_arch_stands_only_with_course_on_both_sides_of_its_gap(self):
        for etype, frame in (("archway", "arch"), ("archway", "arch_open"), ("gateway", "arch"), ("doorway", "posts_lintel")):
            rec = self.rec(etype, frame=frame)
            with self.subTest(etype=etype, frame=frame):
                self.assertFalse(fr.frame_stands(rec, [self.P("core", -3.0)], 0.0))
                self.assertFalse(fr.frame_stands(rec, [self.P("core", 2.0), self.P("enclosure", 5.0)], 0.0))
                self.assertFalse(fr.frame_stands(rec, [self.P("core", -3.0), self.P("frame", 1.2)], 0.0))
                self.assertTrue(fr.frame_stands(rec, [self.P("core", -3.0), self.P("enclosure", 3.0)], 0.0))
        self.assertTrue(fr.frame_stands(self.rec(), [self.P("core", -3.0)], 0.0))

    def test_the_edge_arch_stands_only_in_a_built_wall_on_both_sides(self):
        edge = {"arch": {"kind": "kit", "kit": "", "bars": False}}

        def side(*pieces):
            return [types.SimpleNamespace(role=role, mesh=mesh, u=u) for role, mesh, u in pieces]
        kit = "kit:wallkits/mannish/wall"
        for wall in (kit, "wall", "field_wall", "ruin_run", "ruin_breach"):
            with self.subTest(wall=wall):
                self.assertTrue(fr.arch_stands(edge, side(("kit_wall", kit, 1.0), ("core", wall, 4.0)), 2.5))
        for bare in ("thicket", "reed", "rock", "stone", "tree", "fence", "post", "rubble"):
            with self.subTest(bare=bare):
                self.assertFalse(fr.arch_stands(edge, side(("core", bare, 1.0), ("core", bare, 4.0)), 2.5))
                self.assertFalse(fr.arch_stands(edge, side(("core", "wall", 1.0), ("core", bare, 4.0)), 2.5))
        self.assertFalse(fr.arch_stands(edge, side(("kit_wall", kit, 1.0)), 2.5))
        self.assertFalse(fr.arch_stands(edge, [], 2.5))
        self.assertFalse(fr.arch_stands(edge, side(("kit_wall", kit, 1.0), ("kit_door", kit, 4.0)), 2.5))
        self.assertFalse(fr.arch_stands(edge, side(("frame", "field_wall", 1.0), ("lintel", "field_wall", 4.0)), 2.5))
        self.assertFalse(fr.arch_stands({}, side(("core", "wall", 1.0), ("core", "wall", 4.0)), 2.5))

    def test_unframed_names_no_frame_and_leaves_the_record(self):
        rec = self.rec("archway", frame="arch")
        out = fr.unframed(rec)
        self.assertEqual((out["entrance"]["frame"], "opening" in out["entrance"], out["entrance"]["leaf"]), ("none", False, "field_gate"))
        self.assertEqual(rec["entrance"]["frame"], "arch")


if __name__ == "__main__":
    unittest.main()
