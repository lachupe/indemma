"""T0, T1, T3, T7, T8 of the borders design (§10) on the pieces, over synthetic land and synthetic sides: rules any correct map satisfies.

    python3 -m unittest tests.test_side_pieces
"""
import colorsys
import itertools
import math
import random
import statistics
import types
import unittest
from itertools import pairwise
from unittest import mock

import numpy as np

from bake.coarse_plan import plan_world as pw
from bake.shared.grid import CELL_UNITS as CELL
from bake.side_pieces import mouth_opening
from bake.side_pieces import piece_footing
from bake.side_pieces import gap_rule
from bake.side_pieces import way_clear
from bake.side_pieces import crown_cells
from bake.side_pieces import side_canopy as cn
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_frame as sf
from bake.side_pieces import side_pieces as sp
from bake.side_pieces import side_water as sw
from bake.side_pieces import side_small as sm
from bake.side_pieces import side_kits as sk
from bake.ways import way_records
from tests import way_windows  # noqa: E402,F401  (FIX.793 S3: the fixtures state their windows)


def land(fn, west=-2, north=4, wide=8, deep=8, per=8):
    """A Ground over fn(east_units, north_units) on the grid's points."""
    xs = (west - 0.5) * 16 + (np.arange(wide * per) + 0.5) * (16.0 / per)
    ys = (north + 0.5) * 16 - (np.arange(deep * per) + 0.5) * (16.0 / per)
    X, Y = np.meshgrid(xs, ys)
    return sp.Ground(fn(X, Y).astype(np.float32), west, north, wide, deep, per)


def flat_ground(h=10.0):
    return land(lambda X, Y: np.full(X.shape, h))


def sloped(slope=0.3):
    return land(lambda X, Y: 10.0 + slope * X)


def banked():
    """The fields closed by their stone and ruined walls alone (the table before FIX.546 picked them for these rooms; dropping its bank
    moved the seeded pick): the tests of an opening framed in a low wall and of a bridge end keep their walls."""
    from unittest import mock
    return mock.patch.dict(sc.TERRAIN_KINDS, {"FIELD": {"drystone_wall": 4.0, "ruined_wall": 3.0}})


def ditched():
    """The fields closed by a ditch alone: a course whose pieces lie across the band, past the line (the table before FIX.546 gave these
    rooms a ditch stretch; dropping the fields' bank and ditch moved it): the tests of a vacated cell and of a bridge end keep it."""
    from unittest import mock
    return mock.patch.dict(sc.TERRAIN_KINDS, {"FIELD": {"ditch": 1.0}})


def room(x, y, terrain="FIELD", text=""):
    return {"x": x, "y": y, "z": 0, "terrain": terrain, "region": "r", "floor": 10.0, "text": text}


def closed(a, side, b="", dir_b=""):
    return {"a": a, "b": b, "dir_a": side, "dir_b": dir_b, "kind": "closed", "key": "%s:%s|%s" % (a, side, ("%s:%s" % (b, dir_b)) if b else ""),
            "closure_a": {"kind": "none"}}


def opening(a, side, b, dir_b, way="gap"):
    return {"a": a, "b": b, "dir_a": side, "dir_b": dir_b, "kind": "opening", "key": "%s:%s|%s:%s" % (a, side, b, dir_b), "way_kind": way,
            "passage": "level", "exit_a": True, "exit_b": True, "closure_a": {"kind": "none"}, "closure_b": {"kind": "none"}}


def pieces_of(rooms, edges, ground, bridges=()):
    world = pw.make_world(rooms)
    world["plates"] = {}
    composed = sc.compose(world, edges)
    doc = {"sides": composed["sides"], "runs": composed["runs"]}
    result = sp.run(world, edges, doc, ground, (), bridges)
    return world, doc, sp.verify(result, world, edges, doc, ground)


def border(terrain="FIELD", text="", n=6):
    rooms = {"g%d" % x: room(x, 0, terrain, text) for x in range(n)}
    edges = [closed(r, "north") for r in rooms] + [closed(r, "south") for r in rooms]
    return rooms, edges


class Candidates(unittest.TestCase):
    """FIX.793 S4b, option (A) (ADR 0234): a key's candidate stones are a pure function seeded by its key: the same inputs, the same stones,
    and the pass's state untouched (the coordinator's condition 1)."""

    def test_a_keys_candidates_twice_are_the_same_and_write_nothing(self):
        rooms, edges = border("FIELD", "", 4)
        world = pw.make_world(rooms)
        world["plates"] = {}
        composed = sc.compose(world, edges)
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        c = sp.prepare(world, edges, doc, flat_ground())
        self.assertTrue(c.geos)
        before = (dict(c.sides), dict(c.geos), dict(c.counts), dict(c.held), dict(c.why), dict(c.pieces), dict(c.wall_extra))
        for key in sorted(c.geos):
            a, b = sp.candidates(c, key), sp.candidates(c, key)
            self.assertEqual([(p.mesh, p.role, round(p.x, 6), round(p.y, 6), round(p.z, 6), round(p.h, 6)) for p in a["stones"]],
                             [(p.mesh, p.role, round(p.x, 6), round(p.y, 6), round(p.z, 6), round(p.h, 6)) for p in b["stones"]], key)
            self.assertEqual(a["counts"], b["counts"], key)
        self.assertEqual(before, (dict(c.sides), dict(c.geos), dict(c.counts), dict(c.held), dict(c.why), dict(c.pieces), dict(c.wall_extra)))


class MouthTrim(unittest.TestCase):
    """FIX.1173: a cave mouth trims only a side that lays a course (side_pieces.coursed()): every trimmed key reaches candidates() with the
    blocker, enclosure or body it lays by, whatever record lies under a mouth that covers part of its line (bake1216k: an open side did not)."""

    @staticmethod
    def part_footprint(world, e, ground, t0=0.15, t1=0.85):
        from bake.shared.grid import FINE
        (x0, y0), (x1, y1) = sm.mouth_ends(world, e)
        points = set()
        for t in np.linspace(t0, t1, 400):
            x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            for dy in np.linspace(-2.0, 2.0, 9):
                points.add((int(math.floor((ground.north + 0.5 - (y + dy) / CELL) * FINE)), int(math.floor((x / CELL - ground.west + 0.5) * FINE))))
        return points

    def test_every_trimmed_side_lays_a_course_and_candidates_read_it(self):
        rooms, edges = border("FIELD", "", 4)
        world = pw.make_world(rooms)
        world["plates"] = {}
        composed = sc.compose(world, edges)
        doc = {"sides": dict(composed["sides"]), "runs": composed["runs"]}
        ground = flat_ground()
        by_key = {e["key"]: e for e in edges}
        under = [k for k in sorted(doc["sides"]) if k in by_key and k.endswith(":north|")]
        self.assertGreaterEqual(len(under), 2)
        doc["sides"][under[0]] = {"reason": "local_space"}
        world["mouth_laid"] = {("cave%d" % i, "n"): self.part_footprint(world, by_key[k], ground) for i, k in enumerate(under)}
        c = sp.prepare(world, edges, doc, ground)
        self.assertTrue(c.trimmed)
        for key in c.trimmed:
            self.assertTrue(sp.coursed(c.sides[key]), (key, c.sides[key]))
        for key in sorted(c.geos):
            sp.candidates(c, key)


class MouthOpening(unittest.TestCase):

    HALF = 2.0

    def lay(self, secret=False, openings=True):
        world = pw.make_world({"a": room(0, 0), "b": room(1, 0)})
        world["plates"] = {}
        back = closed("a", "east")
        edges = [dict(back, beside="b")]
        if secret:
            edges.append(dict(closed("b", "west"), discovery={"secret": True}))
        composed = sc.compose(world, edges)
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        ground = flat_ground()
        world["mouth_laid"] = {("b", "w"): MouthTrim.part_footprint(world, back, ground, 9.0 / 16.0, 1.0)}
        if openings:
            world["mouth_openings"] = {("b", "w"): {"at": 0.0, "half": self.HALF, "floor": 10.0, "top": 3.0}}
        result = sp.verify(sp.run(world, edges, doc, ground), world, edges, doc, ground)
        return result, [p for p in result["pieces"].get(back["key"], ()) if p.role not in sp.NONBLOCK_ROLES and p.lift <= 0]

    def test_the_opening_is_clear_and_the_barrier_stands_either_side_of_it(self):
        result, ps = self.lay()
        self.assertEqual([(round(p.y, 2), round(p.ar, 2)) for p in ps if p.y + p.ar > -self.HALF + 0.01 and p.y - p.ar < self.HALF - 0.01], [])
        below, above = [p for p in ps if p.y < -self.HALF], [p for p in ps if p.y > self.HALF]
        self.assertTrue(below and above, [round(p.y, 2) for p in ps])
        self.assertGreaterEqual(max(p.y + p.ar for p in below), -self.HALF - gap_rule.GAP_MOST)
        self.assertLessEqual(min(p.y - p.ar for p in above), self.HALF + gap_rule.GAP_MOST)
        self.assertEqual(result["failures"]["T0"], [])

    def test_an_unfound_mouths_side_stays_as_it_is(self):
        def row(ps):
            return [(p.mesh, round(p.x, 3), round(p.y, 3), round(p.h, 3)) for p in ps]
        as_today = row(self.lay(secret=True, openings=False)[1])
        self.assertTrue(as_today)
        self.assertEqual(row(self.lay(secret=True)[1]), as_today)


class MouthShiftWater(unittest.TestCase):
    def test_a_piece_moved_off_an_opening_does_not_move_into_water(self):
        g = types.SimpleNamespace(dx=0.0, dy=1.0)
        for kept, x_y_u in ((1, (2.0, 7.0, 6.0)), (0, (2.0, 3.0, 2.0))):
            p = types.SimpleNamespace(u=2.0, x=2.0, y=3.0, z=0.0, r=0.4, h=1.0)
            water = types.SimpleNamespace(out_of_water=lambda ps, _ground, kept=kept: (ps[:kept], len(ps) - kept))
            laid = types.SimpleNamespace(stand=lambda _ground, ps, side: (ps, 0), sw=water)
            self.assertEqual(mouth_opening.shift(laid, g, p, 6.0, None), bool(kept))
            self.assertEqual((p.x, p.y, p.u), x_y_u)


class Lip(unittest.TestCase):
    """The crags on a ridge's lip (bake/surface/ridge_lips.py, side_bodies.lay_lip): behind the step, bulk reaching over it, T1/T3/T9 as everywhere."""
    LIP = {"id": "coarse:ridge:t:0/a#0", "room": "a", "ridge": "coarse:ridge:t:0", "a": [0.0, 0.0], "b": [30.0, 0.0], "n": [0.0, 1.0], "crest": 13.0, "step": 3.0}

    def lay(self, ground, lips=None):
        world = pw.make_world({"a": room(0, 0)})
        world["plates"] = {}
        doc = {"sides": {}, "runs": {}}
        return sp.verify(sp.run(world, [], doc, ground, (), (), lips or [self.LIP]), world, [], doc, ground)

    def test_crags_stand_behind_the_step_and_reach_over_it(self):
        result = self.lay(flat_ground(13.0))
        ps = [p for k, v in result["pieces"].items() if k.startswith("lip:") for p in v]
        self.assertGreater(len(ps), 3)
        self.assertEqual(result["failures"]["T1"], [])
        for p in ps:
            self.assertGreater(p.y, 0.0)                    # on the crest side
            self.assertGreater(p.wr * 2.0, p.h)             # low and wide, a rock lip, not upright blocks (trial 7)
        self.assertTrue(any(p.wr > p.y for p in ps), "some crag's bulk reaches past the lip line")
        self.assertGreater(len({round(p.h, 1) for p in ps}), 1, "the crags differ in height")

    def test_crags_touch_or_overlap_into_one_broken_lip_unevenly(self):
        result = self.lay(flat_ground(13.0))
        ps = sorted((p for k, v in result["pieces"].items() if k.startswith("lip:") for p in v), key=lambda p: p.x)
        free = gap_rule.gaps([(p.x - p.wr, p.x + p.wr) for p in ps], ps[0].x, ps[-1].x)
        self.assertLess(sum(b - a for a, b in free), 0.25 * (ps[-1].x - ps[0].x), "the crags cover most of the lip")
        steps = [round(b.x - a.x, 1) for a, b in zip(ps, ps[1:])]
        self.assertGreater(len(set(steps)), len(steps) // 2, "no even spacing")

    def test_no_lip_crag_in_water(self):
        g = flat_ground(13.0)
        g.sheet = np.full(g.fine.shape, 20.0, np.float32)
        result = self.lay(g)
        self.assertFalse(any(k.startswith("lip:") for k in result["pieces"]))
        self.assertEqual(result["failures"]["T9"], [])


class CanyonDress(unittest.TestCase):
    """The growth and scree a canyon-walled side's words name stand at its top (the rim) and its foot (the floor beside the wall), besides the wall."""

    def canyon(self):
        """The north line at Y = 8: the rim land above it at 10, the member's cell falling from the line to a bed of 4 within 4 units."""
        return land(lambda X, Y: np.where(Y >= 8.0, 10.0, 10.0 - 6.0 * np.clip((8.0 - Y - 1.0) / 4.0, 0.0, 1.0)))

    def lay(self, text, walls="n", ground=None):
        rooms = {"g%d" % x: room(x, 0, "FIELD", text) for x in range(3)}
        edges = [closed(r, "north") for r in rooms]
        world = pw.make_world(rooms)
        world["plates"] = {}
        world["canyon_walls"] = {r: walls for r in rooms} if walls else {}
        ground = ground or self.canyon()
        doc = {"sides": sc.compose(world, edges)["sides"], "runs": {}}
        return sp.run(world, edges, doc, ground, (), ())

    def dressed(self, result):
        return {k: v for k, v in result["pieces"].items() if k.startswith("dress:")}

    def test_named_thorns_stand_at_the_rim_and_the_foot(self):
        result = self.lay("Thorns grow thick along the north edge.")
        dressed = self.dressed(result)
        tops = [p for k, v in dressed.items() if k.endswith(":top") for p in v]
        foots = [p for k, v in dressed.items() if k.endswith(":foot") for p in v]
        self.assertTrue(tops and foots)
        self.assertTrue(all(p.y >= 7.0 for p in tops), "the rim growth stands on the high side of the line")
        self.assertTrue(all(p.y < 7.0 for p in foots), "the foot growth stands in the canyon")
        self.assertTrue(all(p.kind == "bramble" for p in tops + foots))
        self.assertEqual(result["failures"]["T1"], [])

    def test_scree_and_trees_name_their_own_pieces(self):
        kinds = {p.kind for v in self.dressed(self.lay("Loose scree and a few trees lie to the north.")).values() for p in v}
        self.assertIn("scree", kinds)
        self.assertIn("forest_edge", kinds)

    def test_nothing_named_or_no_wall_lays_nothing(self):
        self.assertEqual(self.dressed(self.lay("A bare cliff edge lies to the north.")), {})
        self.assertEqual(self.dressed(self.lay("Thorns grow thick along the north edge.", walls="")), {})
        self.assertEqual(self.dressed(self.lay("Thorns grow thick along the north edge.", ground=flat_ground(10.0))), {})


class Gaps(unittest.TestCase):
    def test_a_gap_is_what_no_piece_covers(self):
        free = gap_rule.gaps([(0.0, 3.0), (3.5, 8.0)], 0.0, 10.0)
        self.assertEqual([(round(a, 2), round(b, 2)) for a, b in free], [(3.0, 3.5), (8.0, 10.0)])

    def test_the_land_and_an_exit_close_or_exempt_a_span(self):
        self.assertEqual(gap_rule.gaps([], 0.0, 4.0, closed_by_land=[(0.0, 4.0)]), [])
        self.assertEqual(gap_rule.gaps([(0.0, 1.0)], 0.0, 4.0, exempt=[(1.0, 4.0)]), [])

    def test_a_band_too_steep_along_the_side_is_closed_by_the_land(self):
        us, vs = np.arange(0.25, 10.0, 0.5), np.arange(-1.5, 1.51, 0.5)
        steep = land(lambda X, Y: np.maximum(0.0, 4.0 - X) * 5.0)            # a cliff's end running into the side, flat from u 4 on
        (a, b), = gap_rule.land_closed(steep, lambda U, V: (U, V), us, vs)
        self.assertTrue(a <= 0.0 and 4.0 <= b <= 6.0, (a, b))
        gentle = land(lambda X, Y: X * 0.8)                                  # a slope one may walk (0.4 per 0.5): the land does not close it
        self.assertEqual(gap_rule.land_closed(gentle, lambda U, V: (U, V), us, vs), [])


class FillerInsideItsGap(unittest.TestCase):
    def test_a_filler_stays_within_its_gap_where_the_gap_holds_it(self):
        # FIX.792: past a gap's end lies a closing piece or an exempt way; a filler reaching into the way fell to clear_ways() (21902|21915)
        g = sp.Geo("k", (0.0, 0.0), (16.0, 0.0), (0.0, 1.0), -2.0, 2.0, {"amp": 0.0, "wave": 10.0, "swell": 40.0, "phase": 1.0}, 0.0, 16.0, True)
        p = sp.make(g, random.Random(1), "fence", "filler", 1.9, 1.0, 0.0)
        reach = max(p.ar, p.wr)
        sp.inside_gap(g, p, 0.0, 2.0)
        self.assertAlmostEqual(p.u, 2.0 - reach)
        self.assertAlmostEqual(p.x, p.u)
        wide = sp.make(g, random.Random(1), "fence", "filler", 1.0, 3.0, 0.0)
        sp.inside_gap(g, wide, 0.0, 2.0)
        self.assertEqual(wide.u, 1.0, "a gap narrower than the piece: left where it was laid")


class OneSeat(unittest.TestCase):
    """FIX.792: nothing laid hangs: a kit piece over the support under its own length is drawn down to it (side_kits.seat())."""

    def geo(self):
        return sp.Geo("k", (0.0, 0.0), (16.0, 0.0), (0.0, 1.0), -2.0, 2.0, {"amp": 0.0, "wave": 10.0, "swell": 40.0, "phase": 1.0}, 0.0, 16.0, True)

    def test_a_kit_piece_is_drawn_down_to_the_support_under_its_length(self):
        g = self.geo()
        slope = land(lambda X, Y: np.where(X > 8.0, 2.0, 1.0))         # a step under the module's far end
        p = sk.piece(sp, g, "kit:x", "kit_wall", 8.0, 0.0, 2.0, 3.0, g.dir, 0, 0, 2.0, False, 0.5)
        sk.seat({"k": [p]}, slope)
        self.assertAlmostEqual(p.z, 1.0)
        self.assertAlmostEqual(p.h, 4.0, msg="as much taller: its top stays")


class Closed(unittest.TestCase):
    def test_t0_a_closed_side_reads_closed(self):
        for terrain in ("FIELD", "FOREST", "HILLS", "MOUNTAINS", "SHALLOW"):
            rooms, edges = border(terrain)
            world, doc, result = pieces_of(rooms, edges, flat_ground())
            self.assertEqual(result["failures"]["T0"], [], terrain)
            for key, g in result["geos"].items():
                ps = result["pieces"][key]
                self.assertLess(gap_rule.widest(gap_rule.gaps(sp.blocking_spans(ps), 0.0, g.L)), gap_rule.GAP_MOST, (terrain, key))

    def test_a_scree_side_is_closed_by_boulders_with_the_scree_at_their_foot(self):
        rooms, edges = border("HILLS", "", 4)
        world = pw.make_world(rooms)
        world["plates"] = {}
        composed = sc.compose(world, edges)
        doc = {"sides": {k: dict(r, blocker="scree") for k, r in composed["sides"].items()}, "runs": composed["runs"]}
        result = sp.verify(sp.run(world, edges, doc, flat_ground()), world, edges, doc, flat_ground())
        self.assertEqual(result["failures"]["T0"], [])
        for key, g in result["geos"].items():
            closers = [p for p in result["pieces"][key] if sp.closes(p)]
            self.assertLess(gap_rule.widest(gap_rule.gaps(sp.blocking_spans(closers), 0.0, g.L)), gap_rule.GAP_MOST, key)
            self.assertFalse([p for p in closers if p.mesh == "scree"], key)
            self.assertTrue([p for p in result["pieces"][key] if p.kind == "scree"], key)

    def test_t0_a_gap_in_the_course_gets_a_filler_cluster(self):
        rooms, edges = border()
        world = pw.make_world(rooms)
        world["plates"] = {}
        composed = sc.compose(world, edges)
        key = edges[0]["key"]
        rec = composed["sides"][key]
        g = sp.geo_of(world, edges[0], rec, composed["runs"])
        rng = random.Random(1)
        ground = flat_ground()
        ps = [sp.make(g, rng, "bramble", "core", 2.0, 3.0, 0.0), sp.make(g, rng, "bramble", "core", 12.0, 3.0, 0.0)]
        ps, _ = sp.stand(ground, ps)
        counts = __import__("collections").Counter()
        out, left = sp.close_side(g, rng, "bramble", ps, ground, [], counts)
        self.assertGreater(counts["filler_clusters"], 0)
        self.assertLess(left, gap_rule.GAP_MOST)

    def test_t0_closes_sub_gap_most_slots_in_a_drystone_wall(self):
        g = sp.Geo("k", (0.0, 0.0), (16.0, 0.0), (0.0, 1.0), -2.0, 2.0, {"amp": 0.0, "wave": 10.0, "swell": 40.0, "phase": 1.0}, 0.0, 16.0, True)
        g.seen({"open": False, "shut": True, "named": ["drystone_wall"]})
        ground = flat_ground()
        rng = random.Random(2)
        ps = [sp.Piece(g, "field_wall", "core", 3.36, 0.0, 3.2, 3.2, 1.9, g.dir, 0x9a9486, 0.1, 0.6, "drystone_wall", wr=3.2),
              sp.Piece(g, "field_wall", "core", 11.36, 0.0, 4.0, 4.0, 1.9, g.dir, 0x9a9486, 0.1, 0.6, "drystone_wall", wr=4.0),
              sp.Piece(g, "field_wall_short", "core", 15.68, 0.0, 0.32, 0.32, 1.9, g.dir, 0x9a9486, 0.1, 0.6, "drystone_wall", wr=0.32)]
        ps, _ = sp.stand(ground, ps)
        out, left = sp.close_side(g, rng, "drystone_wall", ps, ground, [], __import__("collections").Counter())
        self.assertLess(gap_rule.widest(gap_rule.gaps(sp.blocking_spans(out), 0.0, g.L)), 0.1)
        self.assertLess(left, gap_rule.GAP_MOST)
        self.assertTrue(all(p.mesh in ("field_wall", "field_wall_short") for p in out))

    def test_t0_a_drystone_filler_on_a_slope_leaves_no_slot(self):
        g = sp.Geo("k", (0.0, 0.0), (16.0, 0.0), (0.0, 1.0), -2.0, 2.0, {"amp": 0.0, "wave": 10.0, "swell": 40.0, "phase": 1.0}, 0.0, 16.0, True)
        g.seen({"open": False, "shut": True, "named": ["drystone_wall"]})
        ground = sloped(0.9)
        for seed in range(6):
            ps = [sp.Piece(g, "field_wall_short", "core", 0.8, 0.0, 0.8, 0.8, 2.2, g.dir, 0x9a9486, 0.1, 0.6, "drystone_wall", wr=0.8),
                  sp.Piece(g, "field_wall_short", "core", 3.13, 0.0, 0.8, 0.8, 2.2, g.dir, 0x9a9486, 0.1, 0.6, "drystone_wall", wr=0.8),
                  sp.Piece(g, "field_wall_short", "core", 9.965, 0.0, 6.035, 6.035, 2.2, g.dir, 0x9a9486, 0.1, 0.6, "drystone_wall", wr=6.035)]
            ps, _ = sp.stand_across(g, ground, ps, steep=True)
            out, _ = sp.close_side(g, random.Random(seed), "drystone_wall", ps, ground, [], __import__("collections").Counter())
            self.assertLess(gap_rule.widest(gap_rule.gaps(sp.blocking_spans(out), 0.0, g.L)), 0.1, seed)
            self.assertTrue(all(p.mesh in ("field_wall", "field_wall_short") for p in out), seed)

    def test_t0_keeps_gap_most_for_ruined_wall_and_never_rubbles_a_narrow_slot(self):
        g = sp.Geo("k", (0.0, 0.0), (16.0, 0.0), (0.0, 1.0), -2.0, 2.0, {"amp": 0.0, "wave": 10.0, "swell": 40.0, "phase": 1.0}, 0.0, 16.0, True)
        g.seen({"open": False, "shut": True, "named": ["drystone_wall"]})
        ground = flat_ground()
        ruined = [sp.Piece(g, "wall_broken", "core", 4.0, 0.0, 4.0, 4.0, 2.0, g.dir, 0x8c8679, 0.1, 0.3, "ruined_wall", wr=4.0),
                  sp.Piece(g, "wall_broken", "core", 12.35, 0.0, 3.65, 3.65, 2.0, g.dir, 0x8c8679, 0.1, 0.3, "ruined_wall", wr=3.65)]
        ruined, _ = sp.stand(ground, ruined)
        out_ruined, _ = sp.close_side(g, random.Random(1), "ruined_wall", ruined, ground, [], __import__("collections").Counter())
        self.assertEqual(len(out_ruined), len(ruined))
        heaps = [sp.Piece(g, "rubble", "core", 3.0, 0.0, 3.0, 3.0, 2.0, g.dir, 0x8c8679, 0.1, 0.5, "drystone_wall", wr=3.0),
                 sp.Piece(g, "rubble", "core", 11.15, 0.0, 4.85, 4.85, 2.0, g.dir, 0x8c8679, 0.1, 0.5, "drystone_wall", wr=4.85)]
        heaps, _ = sp.stand(ground, heaps)
        out_heaps, _ = sp.close_side(g, random.Random(1), "drystone_wall", heaps, ground, [], __import__("collections").Counter())
        self.assertEqual(len(out_heaps), len(heaps))
        fence = [sp.Piece(g, "fence", "core", 4.0, 0.0, 4.0, 4.0, 2.0, g.dir, 0x8b6b45, 0.2, 0.4, "field_fence", wr=4.0)]
        fence, _ = sp.stand(ground, fence)
        out_fence, _ = sp.close_side(g, random.Random(1), "drystone_wall", fence, ground, [], __import__("collections").Counter(), extra=[(8.2, 16.0)])
        self.assertEqual(len(out_fence), len(fence))
        wall = [sp.Piece(g, "field_wall", "core", 4.0, 0.0, 4.0, 4.0, 1.9, g.dir, 0x9a9486, 0.1, 0.6, "drystone_wall", wr=4.0),
                sp.Piece(g, "field_wall", "core", 12.1, 0.0, 3.9, 3.9, 1.9, g.dir, 0x9a9486, 0.1, 0.6, "drystone_wall", wr=3.9)]
        wall, _ = sp.stand(ground, wall)
        with mock.patch.object(sp, "stand_across", return_value=([], 0)):
            out_wall, _ = sp.close_side(g, random.Random(1), "drystone_wall", wall, ground, [], __import__("collections").Counter())
        self.assertEqual(len(out_wall), len(wall))

    def test_t0_leaves_the_gap_of_a_plates_entrance_and_of_a_secrets_shown_leaf(self):
        # batch D4 (FIX.597): a plate's entrance the bake lays and a secret whose leaf shows (FIX.512, `whole` false) are ways like any
        # (corridor_of()): with none, T0 filled the gap (a fence's filler across its own field gate, a hedge's thicket before Beorn's gate) and a
        # frame's ring ran across the door (FIX.793 S3: every secret is a way; no wall runs whole over one)
        g = side_geo()
        rec = {"enclosure": {"family": "fence", "kind": "fence", "run": {"left": 30.0, "right": 30.0, "to_corner": True}},
               "entrance": {"at": list(g.xy(32.0, 0.0)), "width": 2.4, "type": "gap", "state": "closed"}, "frame": "plate"}
        rec["entrance"]["at"] = [rec["entrance"]["at"][0] + sp.PLAN_SHIFT, rec["entrance"]["at"][1] + sp.PLAN_SHIFT]
        secret = dict(rec, secret=True, whole=False, entrance=dict(rec["entrance"], state="secret", leaf="timber_gate"))
        self.assertIsNotNone(sp.corridor_of(g, rec))
        self.assertIsNotNone(sp.corridor_of(g, secret))
        uc, w = sp.entrance_gap(g, rec)
        rng = random.Random(3)
        ground = flat_ground()
        ps, _ = sp.stand(ground, sf.lay_enclosure(sp, g, rng, rec))
        counts = __import__("collections").Counter()
        kept, _ = sp.close_side(g, rng, "fence", ps, ground, [sp.corridor_of(g, rec)], counts)
        self.assertFalse([p for p in kept if p.role == "filler" and abs(p.u - uc) < w / 2.0], "no filler stands in the gate's gap")
        unkept, _ = sp.close_side(g, rng, "fence", ps, ground, [], counts)
        self.assertTrue([p for p in unkept if p.role == "filler" and abs(p.u - uc) < w / 2.0])      # what T0 did with no corridor


    def test_an_open_side_is_not_filled_where_the_land_closes_it(self):
        rooms, edges = border()
        world = pw.make_world(rooms)
        world["plates"] = {}
        composed = sc.compose(world, edges)
        g = sp.geo_of(world, edges[0], composed["sides"][edges[0]["key"]], composed["runs"])
        wall = land(lambda X, Y: np.where(np.abs(Y - 8.0) < 2.0, 10.0 + 6.0 * (np.abs(Y - 8.0) < 1.0), 10.0))
        free = sp.side_gaps(g, [], wall, [])
        flat = sp.side_gaps(g, [], flat_ground(), [])
        self.assertLessEqual(gap_rule.widest(free), gap_rule.widest(flat))

    def test_two_closed_sides_meeting_at_a_corner_are_one_course_round_it(self):
        # FIX.549: the corner check terrain_smoke ran on the game's own bands (gone since the bake draws every side): a room's two stated
        # closed sides that meet at a corner are one run, and their bodies reach the corner and run into each other there, no gap
        def ends(g):
            return [g.xy(0.0, 0.0), g.xy(g.L, 0.0)]
        for terrain in ("FIELD", "HILLS"):
            for text in ("A hedge surrounds the field.", "A low stone wall surrounds the field.", "Thick brambles surround the field."):
                rooms = {"a": room(0, 0, terrain, text)}
                edges = [closed("a", "south"), closed("a", "east")]
                world, doc, result = pieces_of(rooms, edges, flat_ground())
                south, east = (doc["sides"][e["key"]] for e in edges)
                self.assertEqual(south["run"], east["run"], (terrain, text))
                gs, ge = (result["geos"][e["key"]] for e in edges)
                corner = [p for p in ends(gs) if any(math.hypot(p[0] - q[0], p[1] - q[1]) < 1e-6 for q in ends(ge))]
                self.assertEqual(len(corner), 1)
                cx, cy = corner[0]
                bodies = [[p for p in result["pieces"][e["key"]] if p.role in ("core", "hero")] for e in edges]
                for key, ps in zip((e["key"] for e in edges), bodies):
                    self.assertLess(min(math.hypot(p.x - cx, p.y - cy) - p.wr for p in ps), 0.5, (terrain, text, key))
                apart = min(math.hypot(p.x - q.x, p.y - q.y) - p.wr - q.wr for p in bodies[0] for q in bodies[1])
                self.assertLess(apart, 0.0, (terrain, text))

    def test_void_edges_get_pieces(self):
        rooms = {"a": room(0, 0)}
        edges = [{"a": "a", "b": "", "dir_a": "south", "kind": "void", "key": "a:south|"}]
        world, doc, result = pieces_of(rooms, edges, flat_ground())
        self.assertTrue(result["pieces"]["a:south|"])


class Opened(unittest.TestCase):
    def test_a_side_closed_sides_opened_is_laid_with_a_kind_the_flat_closes(self):
        """S4 B1: a composed side the final land shows no face under (closed_sides opened it, no exit crosses it) is never dropped: it is
        re-composed with no face kind and laid, closed (T0), like any other."""
        rooms, edges = border(text="A sheer cliff rises to the north.")
        world = pw.make_world(rooms)
        world["plates"] = {}
        composed = sc.compose(world, edges)
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        key = edges[0]["key"]
        self.assertIn(doc["sides"][key]["blocker"], sc.FACE_KINDS, "the words compose a cliff here")
        letters = {r: "FCFF" for r in rooms}           # north is "n" first: every room's north is C ...
        letters[edges[0]["a"]] = "FFFF"                  # ... but this one's, which closed_sides opened
        flat = sp.opened_keys(edges, {"%s:n" % edges[0]["a"]}, letters)
        self.assertEqual(flat, {key})
        out = sp.verify(sp.run(world, edges, doc, flat_ground(), flat), world, edges, doc, flat_ground())
        self.assertTrue(out["pieces"][key], "laid, not dropped")
        self.assertNotIn(out["sides"][key]["blocker"], sc.FACE_KINDS)
        self.assertFalse({st["kind"] for st in out["sides"][key].get("secondary") or ()} & set(sc.FACE_KINDS))
        self.assertEqual(out["counts"]["flat_recomposed"], 1)
        self.assertEqual(sp.failed(out), 0)
        self.assertNotIn("opened_dropped", out["counts"])

    def test_opened_since_names_the_sides_that_stopped_being_c(self):
        from bake.side_plan import side_record as sr
        was = {"1": "CCFC", "2": "FFFF"}
        now = {"1": {"sides": "CFFC"}, "2": {"sides": "CCCC"}}
        self.assertEqual(sr.opened_since(was, now), ["1:e"])

    def test_a_side_still_closed_keeps_its_pieces(self):
        rooms, edges = border()
        letters = {r: "CCCC" for r in rooms}
        self.assertEqual(sp.opened_keys(edges, {"%s:n" % edges[0]["a"]}, letters), set())
        self.assertEqual(sp.opened_keys(edges, set(), {r: "FFFF" for r in rooms}), set())


class GreatHedge(unittest.TestCase):
    def laid(self, inset=0.0):
        rooms = {"s%d" % x: dict(room(x, 0, "FIELD", "The great hedge blocks the way to the north."), floor=10.0) for x in range(3)}
        rooms.update({"n%d" % x: dict(room(x, 1, "ROAD", "The great hedge screens the south."), floor=5.0) for x in range(3)})
        edges = [closed("s%d" % x, "north", "n%d" % x, "south") for x in range(3)]
        ground = land(lambda X, Y: np.where(CELL / 2 - np.clip((X - CELL / 2) / 4.0, 0.0, 3.0) > Y, 10.0, 5.0))
        world = pw.make_world(rooms)
        world["plates"] = {}
        composed = sc.compose(world, edges)
        candidates = sp.candidates

        def set_back(c, key, given=()):
            out = candidates(c, key, given)
            if key == edges[0]["key"]:
                g = out["g"]
                for p in out["stones"]:
                    top, p.y = p.z + p.h, p.y - inset
                    p.u, p.v = (float(t) for t in g.uv(p.x, p.y))
                    p.z = float(np.min(ground.at(p.x + p.r * piece_footing.RING_X, p.y + p.r * piece_footing.RING_Y)))
                    p.h = top - p.z
            return out

        with mock.patch.object(sp, "candidates", set_back):
            result = sp.run(world, edges, {"sides": composed["sides"], "runs": composed["runs"]}, ground, (), ())
        return [[p for p in result["pieces"][edge["key"]] if p.mesh == sp.SPEC["hedgerow"][0] and p.lift <= 0] for edge in edges]

    def test_a_great_hedge_stands_over_the_higher_side_where_the_land_under_its_line_falls(self):
        for hedge in self.laid():
            self.assertTrue(hedge)
            self.assertGreaterEqual(min(p.z + p.h for p in hedge), 10.0 + 2.4)

    def test_no_piece_of_a_great_hedge_is_a_thin_strip(self):
        worst = max(p.h / (2.0 * p.wr) for hedge in self.laid() for p in hedge)
        self.assertLessEqual(worst, 2.3)

    def test_a_great_hedge_broadens_away_from_the_higher_land(self):
        hedge = self.laid()[1]
        line = float(np.median([p.y for p in hedge if p.wr < 0.95]))
        broad = [p for p in hedge if p.wr > 1.2]
        self.assertGreater(len(broad), 3)
        self.assertGreater(min(p.y for p in broad), line)

    def test_two_lengths_of_a_great_hedge_at_different_depths_meet(self):
        run = sorted((p for hedge in self.laid(inset=3.0) for p in hedge if abs(p.x - CELL / 2) <= 1.6), key=lambda p: (p.x, p.y))
        slots = [float(np.hypot(b.x - a.x, b.y - a.y)) - a.wr - b.wr for a, b in zip(run, run[1:], strict=False)]
        self.assertLessEqual(max(slots), 0.0)


class HedgeRoundACorner(unittest.TestCase):
    def laid(self, text):
        rooms = {"in": room(0, 0, "FIELD", text), "up": room(0, 1, "ROAD"), "out": room(1, 0, "ROAD")}
        edges = [closed("in", "north", "up", "south"), closed("in", "east", "out", "west")]
        return pieces_of(rooms, edges, flat_ground())[2]["pieces"], [e["key"] for e in edges]

    def test_a_great_hedge_that_bends_stands_as_tall_on_both_sides_of_its_corner(self):
        pieces, keys = self.laid("The Great Hedge bends from west to south here, and the trail is forced to bend with it.")
        lowest = []
        for key in keys:
            hedge = [p for p in pieces[key] if p.kind == "hedgerow" and p.role == "core"]
            self.assertTrue(hedge, key)
            lowest.append(min(p.z + p.h for p in hedge))
        self.assertGreaterEqual(min(lowest), 2.4)
        self.assertLess(max(lowest) - min(lowest), 0.5)

    def test_the_bend_names_the_two_sides_outside_it(self):
        for text, sides in (("The hedge bends from west to south here.", {"north", "east"}), ("A fence turning from the north to the east.", {"south", "west"}),
                            ("The trail bends from west to south beside the hedge.", set()), ("The hedge runs from west to east.", set()),
                            ("A hedge curves from north to south.", set()), ("No hedge bends from west to south here.", set())):
            self.assertEqual({s for s in pw.SIDES if sc.round_the_corner(text, s)}, sides, text)


class Footing(unittest.TestCase):
    def test_t1_footing_on_flat_and_sloped_land(self):
        for ground in (flat_ground(), sloped(0.2), sloped(0.6)):
            rooms, edges = border("MOUNTAINS")
            world, doc, result = pieces_of(rooms, edges, ground)
            self.assertEqual(result["failures"]["T1"], [])
            keys, ps, c = sp.flat(result)
            self.assertGreater(len(ps), 0)

    def test_t1_hero_rocks_are_buried_and_nothing_floats(self):
        rooms, edges = border("MOUNTAINS", "Crags and boulders.")
        ground = sloped(0.3)
        world, doc, result = pieces_of(rooms, edges, ground)
        keys, ps, c = sp.flat(result)
        px = c["x"][:, None] + c["r"][:, None] * piece_footing.RING_X[None, :]
        py = c["y"][:, None] + c["r"][:, None] * piece_footing.RING_Y[None, :]
        d = c["z"][:, None] - ground.at(px, py)
        plain = c["lift"] <= 0
        self.assertLessEqual(float(d[plain].max()), piece_footing.FLOAT + 1e-6)
        heroes = c["hero"] & plain
        if heroes.any():
            self.assertTrue(((ground.at(c["x"], c["y"]) - c["z"])[heroes] >= piece_footing.HERO_BURY * c["h"][heroes] - 1e-6).all())

    def test_t1_a_piece_the_ground_cannot_carry_is_shrunk_or_dropped(self):
        cliff = land(lambda X, Y: np.where(X > 20.0, 40.0, 10.0))
        z, r, h, ok = piece_footing.footing(cliff, np.array([20.0, 40.0]), np.array([0.0, 0.0]), np.array([2.0, 2.0]), np.array([1.0, 1.0]), np.array([0.2, 0.2]),
                                  np.array([0.3, 0.3]), np.zeros(2))
        self.assertFalse(ok[0])
        self.assertTrue(ok[1])

    def loose_on(self, ground, mesh="rock", kind="boulder_field"):
        g = side_geo(16.0)
        ps = [sp.Piece(g, mesh, kind, 2.0 + 1.5 * i, -1.0 + 0.3 * i, 0.5 * wr, 0.5 * wr, h, 0.0, 0x857f74, 0.2, 0.5, "x", wr=wr)
              for i, (wr, h) in enumerate(((0.4, 0.6), (0.7, 1.0), (1.0, 1.3), (1.4, 2.0), (1.1, 0.8), (0.8, 2.2), (0.5, 0.5)))]
        return ps, sp.stand(ground, ps)[0]

    def test_a_loose_rock_on_steep_ground_sits_in_it_with_all_it_shows_or_is_not_there(self):
        a = 2 * math.pi * np.arange(48) / 48
        for slope in (0.3, 0.8, 1.5, 3.0):
            ground = land(lambda X, Y, slope=slope: 10.0 + slope * X)
            for mesh in sp.ROCK_MESHES:
                with self.subTest(slope=slope, mesh=mesh):
                    for p in self.loose_on(ground, mesh)[1]:
                        under = ground.at(p.x + p.wr * np.cos(a), p.y + p.wr * np.sin(a))
                        self.assertLessEqual(p.z - float(under.min()), piece_footing.FLOAT + 0.1 * slope * p.wr)
                        self.assertLessEqual(p.h, max(2.0 * piece_footing.SLENDER * p.wr, 2.2) + 1e-6)

    def test_a_loose_rock_laid_at_the_edge_of_a_drop_does_not_reach_out_over_it(self):
        ground = land(lambda X, Y: np.where(X > 20.0, 40.0, 10.0))
        x, one = np.array([20.9 + 16.0 / 8]), np.ones(1)
        z, r, h, ok = piece_footing.footing(ground, x, 0 * one, 2.0 * one, 2.0 * one, 0.2 * one, 0.5 * one, 0 * one, 3.0 * one, SEEN=2.0 * one)
        self.assertTrue(ok[0], "a smaller rock fits on the edge: it is laid, not dropped")
        self.assertEqual(len(piece_footing.loose_hanging(ground, x, 0 * one, z, 2.0 * r)), 0)

    def test_a_loose_rock_on_flat_ground_stands_as_it_was_laid(self):
        laid, _ = self.loose_on(flat_ground())
        was = [(p.r, p.h) for p in laid]
        _, stood = self.loose_on(flat_ground())
        self.assertEqual([(p.r, p.h) for p in stood], was)

    def test_the_check_counts_a_loose_rock_hanging_past_its_footing_disc(self):
        ground, one = land(lambda X, Y: 10.0 + 2.0 * X), np.ones(1)
        at = float(ground.at(np.zeros(1), np.zeros(1))[0])
        self.assertEqual(list(piece_footing.loose_hanging(ground, 0 * one, 0 * one, (at - 1.0) * one, 1.0 * one)), [0])
        self.assertEqual(list(piece_footing.loose_hanging(ground, 0 * one, 0 * one, (at - 2.1) * one, 1.0 * one)), [])

    def test_t1_the_check_catches_a_floating_piece(self):
        g = flat_ground()
        off, hero, hang = piece_footing.check_footing(g, np.array([0.0]), np.array([0.0]), np.array([11.0]), np.array([1.0]), np.array([1.0]), np.array([0.5]),
                                            np.array([False]), np.zeros(1))
        self.assertEqual(list(off), [0])


    def test_t1_reads_the_support_surface_a_piece_at_a_floor_number_over_the_land_hangs(self):
        # FIX.792: T1 reads the support surface (bake/side_pieces/support.py: the drawn land), never a level the laying chose: a piece on the land stands; the
        # same piece at a floor's number 3 over the land hangs, and the check says so.
        g = flat_ground(1.0)
        args = (np.array([1.0]), np.array([0.5]), np.array([False]), np.zeros(1))
        self.assertEqual(list(piece_footing.check_footing(g, np.array([0.0]), np.array([0.0]), np.array([1.0]), np.array([1.0]), *args)[0]), [], "on the land it stands")
        self.assertEqual(list(piece_footing.check_footing(g, np.array([0.0]), np.array([0.0]), np.array([4.0]), np.array([1.0]), *args)[0]), [0], "at a floor's number over the land it hangs 3 up")


class Canopy(unittest.TestCase):
    def setUp(self):
        from bake.room_rules import aloft_tree
        held = mock.patch.object(aloft_tree, "model_now", return_value="")
        held.start()
        self.addCleanup(held.stop)

    def test_s31_a_canopy_is_leaves_and_a_limb_lifted_to_the_platform(self):
        rooms = {"t": dict(room(0, 0), floor=14.0), "g": room(1, 0)}
        edges = [closed("t", "north"), closed("t", "east", "g", "west")]
        world = pw.make_world(rooms)
        world["plates"], world["aloft"] = {}, {"t"}
        composed = sc.compose(world, edges)
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        result = sp.verify(sp.run(world, edges, doc, flat_ground(10.0)), world, edges, doc, flat_ground(10.0))
        for key in ("t:north|", "t:east|g:west"):
            ps = result["pieces"][key]
            self.assertEqual({p.mesh for p in ps}, {"crown", "limb"}, key)
            self.assertTrue(all(p.z + p.lift >= 14.0 + 0.5 for p in ps), key)        # at the platform, not on the ground under it
        self.assertEqual(result["failures"]["T0"], [])                                 # the drop closes the side


    def test_c4_a_canopy_hangs_at_the_platform_over_a_slope_or_water_and_has_a_gap_at_a_way(self):
        rooms = {"t": dict(room(0, 0), floor=14.0), "g": room(1, 0)}
        for ground in (sloped(0.9), flat_ground(30.0)):                  # steep land, and ground above the platform: the leaves hang, nothing stands on it
            for edges in ([closed("t", "north")], [opening("t", "east", "g", "west")]):
                world = pw.make_world(rooms)
                world["plates"], world["aloft"] = {}, {"t"}
                composed = sc.compose(world, edges)
                doc = {"sides": composed["sides"], "runs": composed["runs"]}
                result = sp.verify(sp.run(world, edges, doc, ground), world, edges, doc, ground)
                ps = result["pieces"][edges[0]["key"]]
                self.assertTrue(ps, edges[0]["key"])
                if "entrance" in doc["sides"][edges[0]["key"]]:
                    mid = [p for p in ps if p.role == "cover" and abs(p.u - 8.0) < 1.5]
                    self.assertEqual(mid, [])                              # the way out is clear of leaves
                self.assertEqual(result["failures"]["T1"], [])


class MallornCanopy(unittest.TestCase):
    def test_a_mallorn_flets_crown_is_gold_and_leaves_the_deck_five_metres_clear(self):
        rooms = {"t": dict(room(0, 0), floor=14.0, area="Lorien"), "g": room(1, 0)}
        edges = [closed("t", "north"), closed("t", "east", "g", "west")]
        world = pw.make_world(rooms)
        world["plates"], world["aloft"] = {}, {"t"}
        composed = sc.compose(world, edges)
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        result = sp.verify(sp.run(world, edges, doc, flat_ground(10.0)), world, edges, doc, flat_ground(10.0))
        for key in ("t:north|", "t:east|g:west"):
            ps = result["pieces"][key]
            self.assertEqual({p.mesh for p in ps}, {"crown", "limb"}, key)
            self.assertGreaterEqual(min(p.z + p.lift for p in ps), 14.0 + 5.0, key)
            for p in ps:
                if p.mesh == "crown":
                    h, s, v = colorsys.rgb_to_hsv(*(((p.tint >> sh) & 255) / 255.0 for sh in (16, 8, 0)))
                    self.assertTrue(0.09 <= h <= 0.16 and s >= 0.5 and v >= 0.5, (key, h, s, v))


class UnderDecks(unittest.TestCase):
    def test_no_side_tree_reaches_through_a_deck(self):
        deck, ground, stood = 12.0, types.SimpleNamespace(at=lambda x, y: 0.0), []
        ground.of = lambda key: ground
        side = types.SimpleNamespace(CELL=sp.CELL, pw=sp.pw, sm=sp.sm, plan_to_world=sp.plan_to_world,
                                     stand=lambda ground, ps: (stood.extend(ps) or ps, 0))
        world = {"rooms": {"up": {"x": 0, "y": 0, "floor": deck}}, "aloft": {"up"}}

        def tree(x, h):
            return types.SimpleNamespace(mesh="tree", x=x, y=0.0, wr=0.5, h=h, lift=0.0)

        inside, leaning, apart, short = tree(0.0, 16.0), tree(sp.CELL / 2.0 + 2.0, 16.0), tree(3.0 * sp.CELL, 16.0), tree(0.0, 6.0)
        cn.under_decks(side, world, {"k": [inside, leaning, apart, short]}, ground)
        self.assertEqual(stood, [inside, leaning])
        self.assertLess(inside.h, deck)
        self.assertLess(leaning.h, deck)
        self.assertEqual((apart.h, short.h), (16.0, 6.0))

    def test_no_stub_is_left_under_a_low_deck(self):
        world = {"rooms": {"up": {"x": 0, "y": 0, "floor": 2.0}}, "aloft": {"up"}}
        ground = types.SimpleNamespace(at=lambda x, y: 0.0)
        ground.of = lambda key: ground
        unmoved = lambda *args, **kwargs: (args[0] if isinstance(args[0], list) else args[1], 0)
        side = types.SimpleNamespace(CELL=sp.CELL, pw=sp.pw, sm=sp.sm, gap_rule=sp.gap_rule, plan_to_world=sp.plan_to_world,
                                     blocking_spans=lambda ps: [(p.u - 1.0, p.u + 1.0) for p in ps], stand=unmoved, clear_ways=unmoved)
        g = types.SimpleNamespace(L=sp.CELL, xy=lambda u, v: (sp.CELL / 2.0 + 2.0 + v, u - sp.CELL / 2.0))

        def piece(mesh, h):
            x, y = g.xy(8.0, 0.0)
            return types.SimpleNamespace(mesh=mesh, u=8.0, v=0.0, x=x, y=y, wr=0.5, h=h, lift=0.0)

        alone, at_exit, backed, rock = piece("tree", 6.0), piece("tree", 6.0), piece("tree", 6.0), piece("rock", 2.0)
        pieces = {"shut": [alone], "exit": [at_exit], "backed": [backed, rock]}
        cn.under_decks(side, world, pieces, ground, {key: g for key in pieces}, {"shut", "backed"})
        self.assertEqual((pieces["shut"], alone.h, pieces["exit"], pieces["backed"]), ([alone], 6.0, [], [rock]))
        self.assertEqual(cn.headroom(side, [(-8.0, -8.0, 8.0, 8.0, 2.0)], ground, alone), float("inf"))


class WalledRing(unittest.TestCase):
    def test_a_side_without_an_exit_closes_outside_the_paved_ring(self):
        from bake.room_rules import aloft_tree
        rid, ring = next(iter(aloft_tree.walled_rings().items()))
        rooms = {rid: room(0, 0, "FOREST"), "n": room(0, 1, "FOREST"), "w": room(-1, 0, "FOREST"), "e": room(1, 0, "FOREST")}
        edges = [closed(rid, "north", "n", "south"), closed("w", "east", rid, "west"), opening(rid, "east", "e", "west")]
        edges[2].update(exit_a=True, exit_b=True)
        world = pw.make_world(rooms)
        world["plates"], world["hand_sides"] = {}, {key: {"kind": "hedge"} for key in (edges[0]["key"], edges[1]["key"])}
        composed = sc.compose(world, edges)
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        result = sp.verify(sp.run(world, edges, doc, flat_ground(10.0)), world, edges, doc, flat_ground(10.0))
        for edge, (axis, sign) in zip(edges[:2], (("y", 1.0), ("x", -1.0))):
            laid = result["pieces"][edge["key"]]
            self.assertTrue(laid, edge["key"])
            for p in laid:
                self.assertGreaterEqual(math.hypot(p.x, p.y) - p.wr, ring - 1e-6, edge["key"])
                self.assertGreaterEqual(sign * getattr(p, axis), sp.CELL / 2.0 - 1e-6, edge["key"])
        self.assertFalse(result["pieces"].get(edges[2]["key"]))
        self.assertFalse({k: v for k, v in result["failures"].items() if v})


class CanopyTones(unittest.TestCase):
    def setUp(self):
        from bake.room_rules import aloft_tree
        held = mock.patch.object(aloft_tree, "model_now", return_value="")
        held.start()
        self.addCleanup(held.stop)

    def test_fix395_clumps_vary_in_tone_but_stay_muted(self):
        from bake.side_pieces import side_canopy as canopy
        rooms = {"t": dict(room(0, 0), floor=14.0), "g": room(1, 0)}
        edges = [closed("t", "north"), closed("t", "east", "g", "west")]
        world = pw.make_world(rooms)
        world["plates"], world["aloft"] = {}, {"t"}
        composed = sc.compose(world, edges)
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        result = sp.verify(sp.run(world, edges, doc, flat_ground(10.0)), world, edges, doc, flat_ground(10.0))
        for key in ("t:north|", "t:east|g:west"):
            crowns = [p for p in result["pieces"][key] if p.mesh == "crown"]
            self.assertGreater(len(crowns), 6, key)
            tones = {p.tint for p in crowns}
            self.assertGreater(len(tones), len(crowns) // 2, key)                      # not one flat colour
            for p in crowns:
                h, s, v = colorsys.rgb_to_hsv(*(((p.tint >> sh) & 255) / 255.0 for sh in (16, 8, 0)))
                self.assertTrue(canopy.TONE_SAT[0] - 0.02 <= s <= canopy.TONE_SAT[1] + 0.02, (key, s))
                self.assertTrue(canopy.TONE_VAL[0] * canopy.LOWER_DARKER - 0.02 <= v <= canopy.TONE_VAL[1] + 0.02, (key, v))
                self.assertTrue(0.15 <= h <= 0.35, (key, h))                           # green, olive to cool, never a bright other colour
            limbs = [p for p in result["pieces"][key] if p.mesh == "limb"]
            self.assertTrue(all(p.tint != canopy.LEAF and abs(((p.tint >> 16) & 255) - ((p.tint) & 255)) < 40 for p in limbs))   # bark stays bark
        self.assertEqual(canopy.leaf_tone(3.0, 4.0, 1), canopy.leaf_tone(3.0, 4.0, 1))   # seeded by place
        self.assertNotEqual(canopy.leaf_tone(3.0, 4.0, 1), canopy.leaf_tone(3.5, 4.0, 1))


class Exits(unittest.TestCase):
    def setup(self, way="gap", ground=None):
        rooms = {"a": room(0, 0), "b": room(1, 0)}
        edges = [opening("a", "east", "b", "west", way), closed("a", "north"), closed("b", "north"), closed("a", "south"), closed("b", "south")]
        with banked():
            return pieces_of(rooms, edges, ground or flat_ground())

    def test_t3_t7_t8_an_opening_has_one_clear_entrance_in_its_enclosure(self):
        for way in ("gap", "gate", "door", "arch", "stile", "ford", "cleft"):
            world, doc, result = self.setup(way)
            for rule in ("T3", "T7", "T8", "T0", "T1"):
                self.assertEqual(result["failures"][rule], [], (way, rule))
            key = "a:east|b:west"
            self.assertIn(key, result["pieces"])
            self.assertEqual(result["counts"]["entrances"], 1, way)

    def test_a_natural_width_below_walk_clearance_is_refused(self):
        with mock.patch.dict(way_windows.WIDTHS, {"cleft": 2.2}):
            with self.assertRaisesRegex(ValueError, "below walk clearance 2.6"):
                self.setup("cleft")

    def test_t3_the_way_is_clear_of_tall_pieces(self):
        world, doc, result = self.setup("gate")
        way = result["ways"]["a:east|b:west"]
        keys, ps, c = sp.flat(result)
        hits = way_clear.corridor_hits(c["x"], c["y"], c["r"], c["h"], c["z"], flat_ground().at, way["cx"], way["cy"], way["ax"], way["ay"], way["hw"], way["hl"])
        self.assertEqual([ps[i].role for i in hits if ps[i].lift <= 0 and ps[i].role not in sp.NONBLOCK_ROLES], [])

    def test_t3_the_check_sees_a_piece_in_the_way(self):
        hit = way_clear.corridor_hits(np.array([0.5]), np.array([0.0]), np.array([0.6]), np.array([1.0]), np.array([10.0]), flat_ground().at, 0.0, 0.0, 0.0, 1.0,
                                1.3, 4.0)
        self.assertEqual(list(hit), [0])
        lintel = way_clear.corridor_hits(np.array([0.0]), np.array([0.0]), np.array([0.6]), np.array([0.3]), np.array([12.4]), flat_ground().at, 0.0, 0.0, 0.0, 1.0,
                                   1.3, 4.0)
        self.assertEqual(list(lintel), [])

    def test_fix381_a_way_in_model_is_the_frame_the_course_runs_either_side(self):
        from unittest import mock
        from bake.side_pieces import side_bodies as sb
        with mock.patch.object(sb, "model_sides", return_value={"a:east"}):
            world, doc, result = self.setup("arch")
        roles = {p.role for p in result["pieces"]["a:east|b:west"]}
        self.assertFalse(roles & {"frame", "lintel", "mouth"}, roles)          # no mouth, posts or lintel under the openings' model
        self.assertIn("enclosure", roles)
        self.assertEqual(result["counts"]["entrance_model"], 1)
        for rule in ("T3", "T7", "T8"):
            self.assertEqual(result["failures"][rule], [], rule)

    def test_s2_the_header_places_each_framed_entrance_for_the_leaf(self):
        """FEAT.67 P2.2 S2: SideDraw draws an opening's frame and the client hangs only the leaf, where the header's `entrances` puts it: the gap's
        middle from the side's middle (the posts stand either side of it) and its width; type "model" under a way-in model (the model's own leaf)."""
        import json
        import struct
        import zlib
        from unittest import mock
        from bake.side_pieces import side_bodies as sb

        def header(result):
            data = sp.encode(result)
            raw = __import__("compression.zstd").zstd.decompress(data[1:]) if data[:1] == b"Z" else zlib.decompress(data[1:])
            n = struct.unpack("<I", raw[4:8])[0]
            return json.loads(raw[8:8 + n])
        key = "a:east|b:west"
        for way in ("gap", "gate", "door", "stile"):
            world, doc, result = self.setup(way)
            along, width, kind, mesh, _look = header(result)["entrances"][key]
            self.assertEqual(mesh, "", way)         # a land frame: no kit piece in the way (S3.3 C)
            self.assertEqual(width, doc["sides"][key]["entrance"]["width"], way)
            posts = sorted(p.y for p in result["pieces"][key] if p.role == "frame" and p.mesh in ("post", "rock"))     # a low stone wall's posts are stones
            self.assertAlmostEqual((posts[0] + posts[-1]) / 2.0, along, places=2, msg=way)        # an east side: along runs north (+y), the world's y
        with mock.patch.object(sb, "model_sides", return_value={"a:east"}):
            world, doc, result = self.setup("arch")
        self.assertEqual(header(result)["entrances"][key][2], "model")        # the model holds its own leaf: the client hangs none

    def test_fix381_the_model_list_is_found_jsons_model_portals(self):
        import json
        import os
        import tempfile
        from bake.side_pieces import side_bodies as sb
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "found.json")
            with open(path, "w", encoding="utf-8") as handle:
                json.dump({"bake": {"spaces": {"space:c": {"portals": [{"room": "9020", "dir": "west", "look": "model"},
                                                                       {"room": "9021", "dir": "east", "look": "window"}]}}}}, handle)
            self.assertEqual(sb.model_sides(path), {"9020:west"})

    def test_t7_the_entrance_stands_at_one_world_point_on_the_side(self):
        world, doc, result = self.setup("door")
        g = result["geos"]["a:east|b:west"]
        uc, w = sp.entrance_gap(g, doc["sides"]["a:east|b:west"])
        self.assertGreaterEqual(uc - w / 2, 0.0)
        self.assertLessEqual(uc + w / 2, g.L)
        # the plan point in the world frame is half a cell off the plan's
        ent = doc["sides"]["a:east|b:west"]["entrance"]
        x, y = g.xy(uc, 0)
        self.assertAlmostEqual(x, ent["at"][0] - sp.PLAN_SHIFT, 2)
        self.assertAlmostEqual(y, ent["at"][1] - sp.PLAN_SHIFT, 2)
        self.assertEqual(len([p for p in result["pieces"]["a:east|b:west"] if p.role == "frame"]), 2)

    def test_t8_the_enclosure_runs_three_units_each_side_of_the_entrance(self):
        world, doc, result = self.setup("gate")
        g = result["geos"]["a:east|b:west"]
        uc, w = sp.entrance_gap(g, doc["sides"]["a:east|b:west"])
        spans = sp.blocking_spans([p for p in result["pieces"]["a:east|b:west"] if p.role != "frame"])
        self.assertLess(gap_rule.widest(gap_rule.gaps(spans, max(0.0, uc - w / 2 - 3.0), uc - w / 2)), gap_rule.GAP_MOST)
        self.assertLess(gap_rule.widest(gap_rule.gaps(spans, uc + w / 2, min(g.L, uc + w / 2 + 3.0))), gap_rule.GAP_MOST)

    def test_a_secret_keeps_its_way(self):
        rooms = {"a": room(0, 0), "b": room(1, 0)}
        e = opening("a", "east", "b", "west", "door")
        e["discovery"] = {"secret": True, "hidden": True}
        world, doc, result = pieces_of(rooms, [e], flat_ground())
        self.assertTrue(result["ways"], "FIX.793 S3: the bake lays no wall over a secret; the game draws its cover")
        self.assertEqual(result["failures"]["T8"], [])

    def test_t7_catches_an_opening_without_an_entrance(self):
        rooms = {"a": room(0, 0), "b": room(1, 0)}
        edges = [opening("a", "east", "b", "west")]
        world = pw.make_world(rooms)
        world["plates"] = {}
        doc = {"sides": {}, "runs": {}}
        result = sp.verify(sp.run(world, edges, doc, flat_ground()), world, edges, doc, flat_ground())
        self.assertTrue(result["failures"]["T7"])


class VillageExits(unittest.TestCase):
    KEY = "a:east|b:west"

    def lay(self, kind="fence", way="gate", width=None, inside=True, symbol=True, home="a"):
        key = home + ":east|b:west"
        rooms = {home: room(0, 0), "b": room(1, 0)}
        edge = opening(home, "east", "b", "west", way)
        edges = [edge, closed(home, "north"), closed("b", "north"), closed(home, "south"), closed("b", "south")]
        world = pw.make_world(rooms)
        world["plates"] = {}
        with banked():
            composed = sc.compose(world, edges)
            doc = {"sides": composed["sides"], "runs": composed["runs"]}
            rec = doc["sides"][key]
            if width:
                rec["entrance"]["width"] = width
            if not inside:
                rec["enclosure"]["kind"] = "fence"
                edges[0] = {**{k: v for k, v in edge.items() if k not in ("b", "dir_b")}, "across": "green",
                            "portal": {"space": "space:green", "icon": "village", "look": "model"}}
            village = home if inside else "green"
            world["ring"] = {"kind": {village: kind}, "town": {village: "space:green"}, "frame": {village: "space:green"}}
            world["camp_symbols"] = {"space:green": "village"} if symbol else {}
            result = sp.run(world, edges, doc, flat_ground(), (), ())
            return world, edges, doc, sp.verify(result, world, edges, doc, flat_ground())

    def test_the_villages_course_runs_up_to_the_way_on_both_sides(self):
        for kind in ("fence", "hedge"):
            for home, width in itertools.product(("a", "c", "d", "e", "f"), (1.2, 2.0, 2.4, 4.0)):
                key = home + ":east|b:west"
                _world, _edges, _doc, result = self.lay(kind, width=width, home=home)
                for rule in ("T0", "T1", "T3", "T7", "T8"):
                    self.assertEqual(result["failures"][rule], [], (kind, home, width, rule))
                g, way = result["geos"][key], result["ways"][key]
                u, _v = g.uv(way["cx"], way["cy"])
                spans = sp.blocking_spans(result["pieces"][key])
                half = max(way["hw"], width / 2.0)
                for lo, hi in ((u - half - 3.0, u - half), (u + half, u + half + 3.0)):
                    self.assertLess(gap_rule.widest(gap_rule.gaps(spans, max(0.0, lo), min(g.L, hi))), gap_rule.GAP_MOST, (kind, home, width))
                closing = [(p.u - max(p.ar, p.wr), p.u + max(p.ar, p.wr)) for p in result["pieces"][key] if sp.closes(p)]
                self.assertLessEqual(sum(abs(hi - (u - way["hw"])) < 0.01 for _lo, hi in closing), 1, (kind, home, width))
                self.assertLessEqual(sum(abs(lo - (u + way["hw"])) < 0.01 for lo, _hi in closing), 1, (kind, home, width))

    def test_a_course_moved_to_a_wide_gate_stands_clear_of_its_whole_width(self):
        for home in ("a", "c", "d", "e", "f"):
            key = home + ":east|b:west"
            for width in (4.0, 6.0):
                _world, _edges, _doc, result = self.lay("fence", width=width, home=home)
                g, way = result["geos"][key], result["ways"][key]
                u, _v = g.uv(way["cx"], way["cy"])
                self.assertLess(way["hw"], width / 2.0)
                at_walk = [p for p in result["pieces"][key] if sp.closes(p)
                           and min(abs(abs(p.u - u) - max(p.ar, p.wr) - way["hw"]), 1.0) < 0.01]
                self.assertEqual(at_walk, [], (home, width))

    def test_a_side_left_to_the_villages_symbol_is_no_bare_side(self):
        _world, _edges, _doc, result = self.lay(inside=False)
        self.assertEqual(result["pieces"].get(self.KEY, []), [])
        self.assertEqual(result["failures"]["T8"], [])

    def test_a_side_with_no_symbol_keeps_its_own_course(self):
        _world, _edges, _doc, result = self.lay(inside=False, symbol=False)
        self.assertTrue(result["pieces"][self.KEY])
        self.assertEqual(result["failures"]["T8"], [])

    def test_a_bare_side_no_symbol_explains_still_fails(self):
        world, edges, doc, result = self.lay(inside=False, symbol=False)
        result["pieces"][self.KEY] = []
        result["failures"]["T8"].clear()
        with banked():
            sp.verify(result, world, edges, doc, flat_ground())
        self.assertEqual([key for key, _why in result["failures"]["T8"]], [self.KEY] * 2)


class EntranceRules(unittest.TestCase):
    """The user's entrance rules (2026-11-08): R1 a way through a hedge is a plain break (a real door gets field-gate posts), a field gate only where the words name one; R2
    a named arch gets a wall run either side; R7 a named gate with no hedge or fence course gets one running to it."""
    KEY = "a:east|b:west"

    def lay(self, terrain="FIELD", text="", way="door", door=None, neighbours=True):
        rooms = {"a": room(0, 0, terrain, text), "b": room(1, 0, terrain)}
        e = opening("a", "east", "b", "west", way)
        if door is not None:
            e["door"], e["discovery"] = door, {"secret": door.get("secret", False)}
        edges = [e] + ([closed("a", "north"), closed("b", "north"), closed("a", "south"), closed("b", "south")] if neighbours else [])
        world, doc, result = pieces_of(rooms, edges, flat_ground())
        for rule in ("T3", "T7", "T8"):
            self.assertEqual(result["failures"][rule], [], rule)
        return doc["sides"][self.KEY], result["pieces"][self.KEY], result["geos"][self.KEY]

    def test_r1_a_hedge_way_with_no_door_and_no_gate_words_is_a_plain_gap(self):
        for way in ("gate", "gap", "open"):
            rec, ps, g = self.lay(text="A thick hedge runs along the east.", way=way)
            self.assertEqual(rec["enclosure"]["family"], "hedge", way)
            self.assertEqual(rec["entrance"]["type"], "gap", way)
            self.assertEqual(rec["entrance"]["state"], "none", way)
            roles = [p.role for p in ps]
            self.assertNotIn("frame", roles, way)
            self.assertNotIn("lintel", roles, way)
            self.assertNotIn("path", roles, way)
            self.assertIn("enclosure", roles, way)

    def test_r1_a_hedge_way_with_a_real_door_has_field_gate_posts_to_hang_the_leaf_on(self):
        for terrain, text in (("FIELD", "A thick hedge runs along the east."), ("FOREST", "")):
            rec, ps, g = self.lay(terrain=terrain, text=text, way="door", door={"names": ["", ""], "flags": []}, neighbours=terrain == "FIELD")
            self.assertEqual(rec["entrance"]["type"], "gap", terrain)
            self.assertEqual(rec["entrance"]["state"], "closed", terrain)
            posts = [p for p in ps if p.role == "frame" and p.mesh == "post"]
            self.assertEqual(len(posts), 2, terrain)
            course = sf.top_beside([p for p in ps if sf.stands_in_course(p)], *sp.entrance_gap(g, rec))
            self.assertEqual(course is not None, terrain == "FIELD", terrain)
            self.assertEqual([round(p.z + p.h - p.under, 6) for p in posts] if course else [p.h for p in posts], [round(course, 6) if course else sf.FIELD_GATE_H] * 2, terrain)
            self.assertFalse([p for p in ps if p.role == "lintel"], terrain)

    def gated(self, scales, declared=True):
        rooms = {"a": room(0, 0, "FIELD", "A thick hedge runs along the east."), "b": room(1, 0, "FIELD")}
        rects = {"a": (0.5, -0.25), "b": (0.5, -0.25)}
        for rid, scale in scales.items():
            pw.drawn_at(rooms[rid], [rects[rid][0] - (scale if rid == "a" else 0.0), -scale / 2.0, scale, scale, 0, scale])
        e = opening("a", "east", "b", "west", "door")
        e["door"], e["discovery"] = {"names": ["", ""], "flags": []}, {"secret": False}
        world = pw.make_world(rooms)
        world["plates"], world["scales"] = {}, dict(scales)
        composed = sc.compose(world, [e])
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        result = sp.run(world, [e], doc, flat_ground())
        window = {"at": [0.0, 0.0], "width": 1.2, "height": 2.2, "depth": 0.6}
        row = {"key": self.KEY, "drawer": "way_object", "kind": "door", "leaf": {"kind": "timber_gate", "hinge": "a", "size": [1.2, 3.5]},
               "faces": {f: {"room": f, "dir": side, "frame": "world", "wall": "kit", "window": dict(window)} for f, side in (("a", "east"), ("b", "west"))}}
        if not declared:
            result["sides"][self.KEY] = {k: v for k, v in result["sides"][self.KEY].items() if k != "entrance"}
        answers = sp.face_walls(result, [], {self.KEY: row}, {self.KEY: e})[0]
        way_records.set_walls({"sides": {"schema": 1, "rows": {self.KEY: row}}}, answers)
        return result, row

    def test_a_gate_is_drawn_as_tall_as_the_laid_course_beside_it_at_any_scale_of_its_rooms(self):
        for scales in ({}, {"a": 0.5, "b": 0.5}, {"b": 0.5}, {"a": 0.707}):
            result, row = self.gated(scales)
            g, rec = result["geos"][self.KEY], result["sides"][self.KEY]
            uc, w = sp.entrance_gap(g, rec)
            k = min(scales.values(), default=1.0)
            half = w * k / 2.0
            course = [p for p in result["pieces"][self.KEY] if sf.stands_in_course(p)]
            sides = [[p.z + p.h - 10.0 for p in course if (p.u < uc - half if left else p.u > uc + half) and abs(p.u - uc) - p.ar <= half + max(w * k, 2.5 * k)] for left in (True, False)]
            want = min(max(side) for side in sides)
            self.assertGreater(want, 0.3, scales)
            for f, face in row["faces"].items():
                seat = (row["leaf"].get("per_face") or {}).get(f, row["leaf"])
                self.assertEqual(seat.get("kind", row["leaf"]["kind"]), "field_gate", scales)
                self.assertAlmostEqual(seat["size"][1] * scales.get(f, 1.0), want, delta=0.02, msg=(scales, f))
                self.assertAlmostEqual(face["window"]["height"], seat["size"][1], msg=(scales, f))
            for post in (p for p in result["pieces"][self.KEY] if p.role == "frame"):
                self.assertAlmostEqual(post.z + post.h - 10.0, want, delta=0.03, msg=scales)

    def test_a_gate_whose_side_names_no_entrance_is_as_tall_as_the_lower_side_of_its_middle(self):
        result, row = self.gated({}, declared=False)
        g = result["geos"][self.KEY]
        course = [p for p in result["pieces"][self.KEY] if sf.stands_in_course(p)]
        near = [[p.z + p.h - 10.0 for p in course if (p.u <= g.L / 2 if left else p.u >= g.L / 2) and abs(p.u - g.L / 2) - p.ar <= sf.GATE_REACH] for left in (True, False)]
        self.assertAlmostEqual(row["leaf"]["size"][1], min(max(side) for side in near if side), delta=0.02)

    def test_r1_a_secret_door_in_a_hedge_is_never_framed(self):
        rec, ps, g = self.lay(text="A thick hedge runs along the east.", way="door", door={"names": ["", ""], "flags": [], "secret": True})
        self.assertTrue(rec["secret"])
        self.assertFalse([p for p in ps if p.role in ("frame", "lintel")])

    def test_r1_a_hedge_way_whose_words_name_a_gate_has_posts_and_no_lintel(self):
        for text, door in (("A gate in the hedge leads east.", None), ("A thick hedge runs along the east.", {"names": ["gate", ""], "flags": []})):
            rec, ps, g = self.lay(text=text, door=door)
            self.assertEqual(rec["enclosure"]["family"], "hedge", text)
            self.assertEqual(rec["entrance"]["type"], "gate", text)
            posts = [p for p in ps if p.role == "frame" and p.mesh == "post"]
            self.assertEqual(len(posts), 2, text)
            self.assertFalse([p for p in ps if p.role == "lintel"], text)

    def test_r1_a_way_into_a_wood_is_a_plain_gap_and_nothing_built(self):
        rec, ps, g = self.lay(terrain="FOREST", way="gap", neighbours=False)          # the family from the terrain
        self.assertEqual(rec["enclosure"]["family"], "wood")
        self.assertFalse([p for p in ps if p.role in ("frame", "lintel")])

    def test_r2_a_named_arch_has_a_wall_run_on_both_sides(self):
        rec, ps, g = self.lay(terrain="FOREST", way="arch", text="An old arch leads east.")
        flank = rec["enclosure"].get("flank")
        self.assertTrue(flank)
        self.assertAlmostEqual(rec["entrance"]["along"], 0.0)          # at the side's middle, where the arch piece stands
        uc, w = sp.entrance_gap(g, rec)
        walls = [p for p in ps if p.role == "enclosure" and p.kind == flank["kind"]]
        left = [p for p in walls if p.u < uc]
        right = [p for p in walls if p.u > uc]
        self.assertTrue(left and right)
        self.assertLess(uc - w / 2 - max(p.u + p.ar for p in left), 0.5)       # the walls meet the arch's gap
        self.assertLess(min(p.u - p.ar for p in right) - (uc + w / 2), 0.5)
        self.assertFalse([p for p in ps if p.role in ("frame", "lintel")])  # the arch is the client's piece (FEAT.144 T10)

    def test_r2_an_arch_the_words_call_free_standing_stands_alone(self):
        rec, ps, g = self.lay(terrain="FOREST", way="arch", text="A free-standing arch rises to the east.")
        self.assertNotIn("flank", rec["enclosure"])

    def test_r2_an_arch_in_a_wall_needs_no_flank(self):
        rec, ps, g = self.lay(way="arch", text="A stone wall runs along the east.")
        self.assertEqual(rec["enclosure"]["family"], "wall")
        self.assertNotIn("flank", rec["enclosure"])

    def test_r2_an_arch_in_a_named_hedge_stands_in_it_but_a_terrains_guessed_fence_gets_walls(self):
        rec, ps, g = self.lay(way="arch", text="A thick hedge runs along the east.")
        self.assertEqual(rec["enclosure"]["family"], "hedge")
        self.assertNotIn("flank", rec["enclosure"])
        rec, ps, g = self.lay(way="arch", neighbours=False, text="An old arch leads east.")
        self.assertEqual((rec["enclosure"]["family"], rec["enclosure"]["by"]), ("fence", "terrain"))
        self.assertIn("flank", rec["enclosure"])
        rec, ps, g = self.lay(way="arch", neighbours=False)
        self.assertNotIn("flank", rec["enclosure"], "an arch no words name gets no wall stubs (MAPEDIT.1384)")

    def test_r7_a_lone_gate_gets_the_course_running_to_it(self):
        for text, kind in (("A wooden gate stands to the east.", "hedgerow"), ("A gate in a fence stands to the east.", "fence")):
            rec, ps, g = self.lay(terrain="HILLS", way="gate", text=text)
            self.assertEqual(rec["enclosure"]["kind"], kind, text)
            uc, w = sp.entrance_gap(g, rec)
            course = [p for p in ps if p.role == "enclosure" and p.kind == kind]
            self.assertTrue([p for p in course if p.u < uc] and [p for p in course if p.u > uc], text)
            self.assertLess(uc - w / 2 - max(p.u + p.ar for p in course if p.u < uc), 1.0, text)
            self.assertLess(min(p.u - p.ar for p in course if p.u > uc) - (uc + w / 2), 1.0, text)


def side_geo(length=64.0):
    """A straight side of `length` along east with a strongly wandering centreline (what a natural course would follow)."""
    return sp.Geo("k", (0.0, 0.0), (length, 0.0), (0.0, 1.0), -3.0, 3.0, {"amp": 1.05, "wave": 10.0, "swell": 40.0, "phase": 1.0}, 0.0, length, True)


class FillerBesideAWay(unittest.TestCase):
    """FIX.411: a filler whose place on the course reaches into a way the side keeps clear beside it (a bridge's approach along the side, which
    the gap rule does not exempt) stands across the band where no way holds it, so the side still closes."""

    def test_a_filler_moves_out_of_a_bridges_approach(self):
        g = side_geo(16.0)
        ground = flat_ground()
        way = {"key": "bridge:x", "cx": 8.0, "cy": 9.2, "ax": 1.0, "ay": 0.0, "hw": way_clear.BRIDGE_HALF_W, "hl": way_clear.BRIDGE_HALF_LEN, "h": way_clear.BRIDGE_CLEAR_H,
               "bridge": True}
        p = sp.make(g, random.Random(1), "bramble", "filler", 8.0, 3.0, 2.0)
        self.assertTrue(sp.clear_ways([p], [way], ground)[1])          # on its course it stands in the approach
        moved = sp.off_ways(g, ground, [way], p)
        self.assertFalse(sp.clear_ways([moved], [way], ground)[1])
        self.assertTrue(g.lo <= moved.v <= g.hi)
        self.assertEqual(sp.exempt_spans(g, [way]), [])                # the approach does not cross the side: the gap rule holds there


class UserRemarks(unittest.TestCase):
    """The user's look at P1.6, 2026-11-05: rules, not places."""

    def test_a_join_of_the_sides_own_kind_is_its_course(self):
        # a gate's wall run on into a closed side of the same wall is that side's course (drawn); of another kind it stays the opening's
        g = side_geo()
        for main, kind, role in (("drystone_wall", "drystone_wall", "core"), ("bramble", "drystone_wall", "join")):
            rec = {"blocker": main, "joins": [{"corner": [0.5, 0.5], "kind": kind, "units": 6.0}]}
            roles = {p.role for p in sp.lay_side(g, random.Random(2), rec)}
            self.assertIn(role, roles, main)
            self.assertEqual("join" in roles, role == "join", main)

    def test_a_side_touching_an_unframed_room_has_no_join_role(self):
        # S4b B10: the client leaves out a whole edge carrying a join unless the bake framed it; a side beside a room drawn smaller than its cell keeps its course whole
        g = side_geo()
        rec = {"blocker": "bramble", "joins": [{"corner": [0.5, 0.5], "kind": "drystone_wall", "units": 6.0}]}
        self.assertIn("join", {p.role for p in sp.lay_side(g, random.Random(2), rec)})
        self.assertNotIn("join", {p.role for p in sp.lay_side(g, random.Random(2), rec, plain_joins=True)})

    def test_built_lines_run_straight_natural_ones_wander(self):
        for kind in [k for k in sp.STRAIGHT_KINDS if sp.SPEC[k][0] in ("fence", "wall", "post", "field_wall", "wall_broken", "ruin_run", "ruin_breach") and k != "palisade"]:
            g = side_geo()
            ps = [p for p in sp.lay_course(g, random.Random(4), kind, 0.0, 64.0) if p.mesh in ("fence", "wall", "post", "field_wall", "wall_broken", "ruin_run", "ruin_breach") and p.role not in ("cover", "small")]
            self.assertTrue(ps, kind)
            for p in ps:
                self.assertLessEqual(abs(g.uv(p.x, p.y)[1]), 0.1, kind)             # one line, no wander (a stone's face a hair off it)
                self.assertGreater(abs(math.cos(p.yaw - g.dir)), 0.999999, kind)       # no zigzag of turned posts
        g = side_geo()
        vs = [g.uv(p.x, p.y)[1] for p in sp.lay_course(g, random.Random(4), "bramble", 0.0, 64.0)]
        self.assertGreater(max(vs) - min(vs), 1.0)

    def test_every_natural_course_wanders_off_the_cell_line(self):
        # FIX.404 (was tests/band_line_smoke.gd; the user, 2026-10-18: "nothing natural on a cell line"): every natural kind laid on a
        # course's own centreline (sc.run_course(), both band depths) stays in and out of the side's straight line, not on one ruler line
        natural = [k for k in sp.SPEC if k not in sp.STRAIGHT_KINDS and k not in ("lone_tree", "lip_crag", "canopy")]
        self.assertIn("hedgerow", natural)
        for kind in natural:
            sds, ranges = [], []
            for depth in sc.DEPTH:
                for seed in range(8):
                    key = "w%d" % seed
                    g = sp.Geo(key, (0.0, 0.0), (sc.CELL, 0.0), (0.0, 1.0), -depth / 2.0, depth / 2.0, sc.run_course(key, 1, depth))
                    vs = [g.uv(p.x, p.y)[1] for p in sp.lay_course(g, random.Random(seed), kind, 0.0, sc.CELL) if p.role != "cover"]
                    if len(vs) < 6:
                        continue
                    sds.append(statistics.pstdev(vs))
                    ranges.append(max(vs) - min(vs))
                    self.assertGreaterEqual(max(vs) - min(vs), 0.2, (kind, depth, seed))        # no side on one ruler line
            self.assertTrue(sds, kind)
            self.assertGreaterEqual(statistics.median(sds), 0.3, kind)                         # the courses wander in and out
            self.assertGreaterEqual(statistics.median(ranges), 0.8, kind)                      # and reach off their line

    def test_no_string_of_beads(self):
        for kind in ("boulder_field", "scree", "crag"):
            for seed in range(8):
                g = side_geo()
                ps = sorted([p for p in sp.lay_course(g, random.Random(seed), kind, 0.0, 64.0) if p.role != "cover" and p.mesh in ("rock", "stone", "scree")], key=lambda p: p.u)
                self.assertGreater(len(ps), 8)
                gaps = [b.u - a.u for a, b in zip(ps, ps[1:])]
                self.assertGreater(statistics.pstdev(gaps) / statistics.mean(gaps), 0.5, (kind, seed))      # spacing varies
                overlap = sum(1 for a, b in zip(ps, ps[1:]) if math.hypot(a.u - b.u, a.v - b.v) < a.wr + b.wr) / (len(ps) - 1)
                self.assertGreater(overlap, 0.2, (kind, seed))                                               # groups touch and overlap
                self.assertGreater(statistics.pstdev([p.v for p in ps]), 0.5, (kind, seed))                  # not on one line

    def test_tints_are_earth_and_stone(self):
        tints = [spec[6] for spec in sp.SPEC.values()] + [spec[6] for spec in sp.SPEC.values()]
        rng = random.Random(5)
        tints = [sp.tint(c, rng, spread) for c in tints for spread in (14, 20) for _ in range(20)] + list(tints)
        for rgb in tints:
            h, sat, val = colorsys.rgb_to_hsv(*(((rgb >> s) & 255) / 255.0 for s in (16, 8, 0)))
            self.assertTrue(sat < 0.16 or 0.03 <= h <= 0.45, "%06x is no earth, stone, wood or leaf colour (hue %.2f, sat %.2f)" % (rgb, h, sat))

    def test_ruin_wall_gaps_get_rubble_and_t0_holds(self):
        rooms, edges = border("FIELD", "A ruined wall stands to the north. Its stones lie to the south, crumbled.", 6)
        world, doc, result = pieces_of(rooms, edges, flat_ground())
        self.assertEqual(result["failures"]["T0"], [])
        kinds = {r["blocker"] for r in doc["sides"].values() if "blocker" in r}
        self.assertIn("ruined_wall", kinds)
        meshes = {p.mesh for k, ps in result["pieces"].items() if doc["sides"][k].get("blocker") == "ruined_wall" for p in ps}
        self.assertIn("rubble", meshes)

    def test_nothing_stands_beside_a_town_wall(self):
        rooms, edges = border("FIELD", "", 6)
        wall = closed("g5", "east")
        wall["coarse"] = "town_wall:1.1.0"
        world, doc, plain = pieces_of(rooms, edges, flat_ground())
        world, doc, result = pieces_of(rooms, edges + [wall], flat_ground())
        self.assertGreater(result["counts"]["beside_walls"], 0)
        segs = sp.wall_lines(world, edges + [wall], doc["sides"])
        self.assertEqual(len(segs), 1)
        for key, ps in result["pieces"].items():
            for p in ps:
                if p.role not in ("frame", "lintel", "mouth", "ford"):
                    self.assertGreaterEqual(float(sp.seg_dist(np.array([p.x]), np.array([p.y]), segs[0])[0]), sp.WALL_BESIDE + p.wr - 1e-9, key)
        self.assertEqual(plain["counts"]["beside_walls"], 0)

    def test_a_framed_rooms_plate_stands_no_wall_on_the_land(self):
        rooms, edges = border("FIELD", "", 6)
        wall = closed("t", "west")
        wall["coarse"] = "town_wall:1.1.0"
        world, doc, _ = pieces_of(rooms, edges, flat_ground())
        world["plates"] = {"t": dict(rooms["g5"], x=rooms["g5"]["x"] + 1)}
        self.assertEqual(len(sp.wall_lines(world, edges + [wall], doc["sides"])), 1)     # a plate on the land: its wall stands there
        world["frame_of"] = {"t": "space:town"}
        self.assertEqual(sp.wall_lines(world, edges + [wall], doc["sides"]), [])          # a room of a frame: drawn in the frame, not here

    def test_t9_a_way_off_the_deck_across_its_axis_is_an_approach(self):
        # a north-south bridge with a way west (257 Bridge before the Grey Havens, west to 1122): the west half of the across box is kept clear too
        rooms = {"g%d" % y: room(0, y) for y in range(5)}
        rooms["w"] = room(-1, 2)
        edges = [{"a": "g%d" % y, "b": "g%d" % (y + 1), "dir_a": "north", "dir_b": "south", "kind": "open", "key": "g%d:north|g%d:south" % (y, y + 1)}
                 for y in range(4)]
        edges.append({"a": "w", "b": "g2", "dir_a": "east", "dir_b": "west", "kind": "open", "key": "w:east|g2:west"})
        world = pw.make_world(rooms)
        world["plates"] = {}
        ways = sp.bridges_of(world, edges, {"g2": {"kind": "bridge"}})
        self.assertEqual(len(ways), 2)
        deck, west = ways
        self.assertEqual((deck["ax"], deck["ay"]), (0.0, 1.0))
        self.assertEqual((west["ax"], west["ay"], west["approach"]), (1.0, 0.0, "west"))
        self.assertLess(west["cx"], deck["cx"], "the approach lies toward the way, west")
        self.assertLessEqual(west["cx"] - west["hl"], deck["cx"] - CELL / 2.0, "it reaches the deck room's west line")
        self.assertEqual(sm.deck_sides(ways, edges), sm.deck_sides([deck], edges), "an approach has no deck sides of its own")

    def test_a_span_in_a_frame_draws_its_own_sides(self):
        rooms = {"g%d" % x: room(x, 0) for x in range(3)}
        stated = {"kind": "none", "open_by": "bridge"}
        across = [dict(closed("g1", side), closure_a=stated) for side in ("north", "south")]
        banks = [closed(r, side) for r in ("g0", "g2") for side in ("north", "south")]
        ways = [{"a": "g%d" % x, "b": "g%d" % (x + 1), "dir_a": "east", "dir_b": "west", "kind": "open", "key": "g%d:east|g%d:west" % (x, x + 1)}
                for x in range(2)]
        edges = across + banks + ways
        spans = sm.span_sides(edges, {"g1"})
        self.assertEqual(set(spans), {e["key"] for e in across})
        self.assertEqual(sm.span_sides(edges, set()), {}, "a platform's rails are side pieces: only a span draws its own")
        self.assertEqual(sm.span_sides([closed("g1", "north"), *ways], {"g1"}), {}, "a side not stated open by the bridge keeps its closer")
        walled = dict(across[0], b="h", dir_b="south", closure_b={"kind": "wall"})
        self.assertEqual(sm.span_sides([walled, *ways], {"g1"}), {}, "a neighbour's own wall on the side stays")
        turned = [dict(closed("g1", side), closure_a=stated) for side in ("south", "west")] + [
            {"a": "g1", "b": "g2", "dir_a": "east", "dir_b": "west", "kind": "open", "key": "g1:east|g2:west"},
            {"a": "g1", "b": "n", "dir_a": "north", "dir_b": "south", "kind": "open", "key": "g1:north|n:south"}]
        self.assertEqual(sm.span_sides(turned, {"g1"}), {}, "a bridge that turns has no two sides across its way")
        world = pw.make_world(rooms)
        world.update(plates={}, framed=True, span_sides=spans)
        doc = sc.compose(world, edges)
        laid = sp.run(world, edges, {"sides": doc["sides"], "runs": doc["runs"]}, flat_ground())
        for e in across:
            self.assertFalse(laid["pieces"].get(e["key"]), e["key"])
        self.assertTrue(any(laid["pieces"].get(e["key"]) for e in banks), "the banks keep their growth")

    def test_t9_a_bridge_end_is_never_blocked(self):
        rooms = {"g%d" % x: room(x, 0) for x in range(6)}
        edges = [closed(r, "north") for r in rooms] + [closed(r, "south") for r in rooms]
        edges += [{"a": "g%d" % x, "b": "g%d" % (x + 1), "dir_a": "east", "dir_b": "west", "kind": "open", "key": "g%d:east|g%d:west" % (x, x + 1)}
                  for x in range(5)]
        world = pw.make_world(rooms)
        world["plates"] = {}
        ways = sp.bridges_of(world, edges, {"g2": {"kind": "bridge"}})
        self.assertEqual(len(ways), 1)
        self.assertEqual((ways[0]["ax"], ways[0]["ay"]), (1.0, 0.0))
        with ditched():
            _, _, free = pieces_of(rooms, edges, flat_ground(), ways)
        self.assertEqual(free["failures"]["T9"], [])
        self.assertEqual(free["failures"]["T0"], [])
        self.assertGreater(free["counts"]["bridge_pieces_cleared"], 0)
        for ps in free["pieces"].values():
            for p in ps:
                dx, dy = p.x - ways[0]["cx"], p.y - ways[0]["cy"]
                if abs(dx) < ways[0]["hl"] + p.wr and abs(dy) < ways[0]["hw"] + p.wr - 0.05 and p.role not in sp.NONBLOCK_ROLES:
                    self.assertLessEqual(p.h, way_clear.BRIDGE_CLEAR_H + 1e-9)
        # the check sees a piece the way should not hold
        with ditched():
            world, doc, blocked = pieces_of(rooms, edges, flat_ground())
        blocked["bridges"] = ways
        sp.verify(blocked, world, edges, doc, flat_ground())
        self.assertTrue(blocked["failures"]["T9"])

    def test_t9_a_bridge_in_half_a_cell_keeps_its_way_in_its_own_rectangle(self):
        """FEAT.210: a bridge room drawn smaller than its cell (a deck in the south half of a cell, its neighbour in the north half): its way stands
        on its own rectangle, as wide across the deck in proportion as a full room's, so the side it shares with the room beside it stays out."""
        full = sm.bridge_box({"x": 3, "y": 2, "rect": (3.0, 2.0, 4.0, 3.0)}, True)
        self.assertEqual(full, sm.bridge_box({"x": 3, "y": 2}, True))          # a room on its whole cell: the cell's way
        cx, cy, hw, hl = sm.bridge_box({"x": 3, "y": 2, "rect": (3.0, 2.0, 4.0, 2.5), "scale": 0.707}, True)
        line = 2.5 * sp.CELL - sp.PLAN_SHIFT                                  # the side between the two half rooms
        self.assertAlmostEqual(cx, full[0])
        self.assertLess(cy + hw + 0.4 - 0.05, line)                           # a piece of the shared side (reach 0.4) stands outside the way
        self.assertGreater(hw, 7.0 / 2.0 * 0.707)                             # the deck's half width at the room's scale stays in it
        self.assertEqual(hl, full[3])


def wet_land(wet_from_east=32.0, sheet_height=10.6):
    """Flat land (10) with the water's sheet over it from `wet_from_east` units east on."""
    ground = flat_ground()
    sheet = np.full(ground.fine.shape, np.nan, np.float16)
    cols = (ground.west - 0.5) * 16 + (np.arange(ground.fine.shape[1]) + 0.5) * (16.0 / ground.per)
    sheet[:, cols >= wet_from_east] = sheet_height
    ground.sheet = sheet
    return ground


def wet_rows(wet_from_y, sheet_height=10.6):
    """Flat land (10) with the water's sheet over it beyond `wet_from_y` (y at or over it when positive, at or under it when negative)."""
    ground = flat_ground()
    sheet = np.full(ground.fine.shape, np.nan, np.float16)
    rows = ((ground.north + 0.5) - (np.arange(ground.fine.shape[0]) + 0.5) / ground.per) * 16.0     # each row's y (north is up)
    sheet[(rows >= wet_from_y) if wet_from_y > 0 else (rows <= wet_from_y), :] = sheet_height
    ground.sheet = sheet
    return ground


class HandPalisade(unittest.TestCase):
    def test_a_hand_palisade_is_a_row_of_logs_on_its_sides_and_round_its_gate(self):
        """MAPEDIT.1399 (Bree's west gate: "make this wall one wooden palisade and gate ... override the bushes here"): a hand line of kind
        palisade lays its closed sides as upright logs and is the course either side of a way's gate on its line, over every word."""
        rooms = {"o": room(0, 0, "ROAD", "A tall hedge runs north and south."), "i": room(1, 0, "CITY")}
        gate = dict(opening("o", "east", "i", "west", "gate"), closure_a={"kind": "hedge", "door": True}, closure_b={"kind": "hedge", "door": True})
        edges = [closed("o", "north"), closed("o", "south"), gate]
        world = pw.make_world(rooms)
        world["plates"] = {}
        world["hand_sides"] = {("o", d): ("palisade", "test-palisade") for d in ("north", "south", "east")}
        composed = sc.compose(world, edges)
        self.assertEqual(composed["sides"]["o:north|"]["blocker"], "palisade")
        self.assertEqual((composed["sides"][gate["key"]]["enclosure"]["kind"], composed["sides"][gate["key"]]["enclosure"]["by"]), ("palisade", "hand"))
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        result = sp.verify(sp.run(world, edges, doc, flat_ground()), world, edges, doc, flat_ground())
        for rule in ("T0", "T1", "T3", "T7", "T8", "T9"):
            self.assertEqual(result["failures"][rule], [], rule)
        for key in ("o:north|", "o:south|"):
            core = [p for p in result["pieces"][key] if p.role == "core"]
            self.assertTrue(core and all(p.kind == "palisade" for p in core), key)
        uc, w = sp.entrance_gap(result["geos"][gate["key"]], composed["sides"][gate["key"]])
        logs = [p for p in result["pieces"][gate["key"]] if p.kind == "palisade"]
        self.assertTrue([p for p in logs if p.u < uc] and [p for p in logs if p.u > uc], "the palisade runs either side of the gate")


class HandRapids(unittest.TestCase):
    def test_only_a_hand_lines_rapids_stand_in_water(self):
        """MAPEDIT.745, 750, 1104: a barrier between two water rooms where the user asked for one: a hand line's river rocks stand in the
        water and over its sheet; nothing the bake chooses itself does (T9)."""
        rooms, edges = border("FIELD", "", 4)
        ground = wet_land(wet_from_east=-200.0)
        world = pw.make_world(rooms)
        world["plates"] = {}
        world["hand_sides"] = {("g1", "north"): ("rapids", "test-rapids")}
        composed = sc.compose(world, edges)
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        result = sp.verify(sp.run(world, edges, doc, ground), world, edges, doc, ground)
        for rule in ("T0", "T1", "T3", "T7", "T8", "T9"):       # T1: the rocks got their height before they stood (s1122g: a hero raised after)
            self.assertEqual(result["failures"][rule], [], rule)
        rocks = result["pieces"]["g1:north|"]
        self.assertTrue(rocks)
        self.assertTrue(all(p.kind == "rapids" for p in rocks if p.mesh == "rock"))
        for p in rocks:
            if p.kind == "rapids":
                self.assertGreaterEqual(p.z + p.h, 10.6 + sw.RAPIDS_OVER - 1e-3)
        for key, ps in result["pieces"].items():
            if key != "g1:north|":
                self.assertTrue(all(p.mesh in sw.WATER_OK_MESHES or p.role == "ford" for p in ps), key)
        g = result["geos"]["g1:north|"]       # the whole side, the water too (it closes nothing to the eye): no gap a body could swim through
        self.assertLess(gap_rule.widest(gap_rule.gaps(sp.blocking_spans(rocks), 0.0, g.L)), gap_rule.GAP_MOST)
        self.assertTrue(all(p.h >= sw.RAPIDS_LEAST for p in rocks if p.kind == "rapids"))
        self.assertTrue(all(p.wr >= sw.RAPIDS_WIDE / 2.0 - 1e-9 for p in rocks if p.kind == "rapids"))      # no thin spire (5443, 4b17's pictures)

    def test_a_hand_lines_rapids_on_a_sloping_bed_keep_t1(self):
        """The s1122g release verify (99326 east, hero_bury): a river rock grown over the water after it stood was buried too little for its
        height; it gets its height first (side_water.over_water() in nudge_dry()), then stands."""
        rooms, edges = border("FIELD", "", 4)
        ground = land(lambda X, Y: 10.0 + 0.25 * X + 0.15 * Y)
        ground.sheet = np.full(ground.fine.shape, 14.0, np.float16)     # deep water over a bed that slopes both ways
        world = pw.make_world(rooms)
        world["plates"] = {}
        world["hand_sides"] = {(r, "north"): ("rapids", "test-rapids") for r in rooms}
        composed = sc.compose(world, edges)
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        result = sp.verify(sp.run(world, edges, doc, ground), world, edges, doc, ground)
        self.assertEqual(result["failures"]["T1"], [])
        self.assertTrue(any(p.kind == "rapids" and p.role == "hero" for ps in result["pieces"].values() for p in ps))

    def test_a_thicket_lies_long_along_its_side(self):
        """MAPEDIT.407: a thicket's model is long; laid across the side it left see-through gaps its footprint said were closed."""
        rooms, edges = border("FIELD", "", 1)
        world = pw.make_world(rooms)
        world["plates"] = {}
        composed = sc.compose(world, edges)
        g = sp.geo_of(world, edges[0], composed["sides"][edges[0]["key"]], composed["runs"])
        rng = random.Random(3)
        for _ in range(20):
            p = sp.make(g, rng, "bramble", "core", 8.0, 1.8, 0.0)
            turn = (p.yaw - g.dir) % math.pi
            self.assertLessEqual(min(turn, math.pi - turn), 0.3 + 1e-9)


class SecondLook(unittest.TestCase):
    """The user's second look at the sides (2026-11-05): a city's surroundings, bridges and water, stone walls, marsh colours. Rules, not places."""

    def test_no_side_piece_near_a_city(self):
        # FIX.437: the interface is the sides running ALONG the city's outline (parallel to a footprint square's side, within MARGIN); a side that
        # meets the city only at a corner (11214's west side at Tharbad) or runs away from it is the bake's own course
        from bake.side_pieces import side_city
        rooms = {"c": room(0, 0, "CITY"), "n": room(0, 1)}
        rooms.update({"f%d" % x: room(x, 0) for x in range(1, 7)})
        edges = [closed(r, side) for r in rooms for side in ("north", "south", "east", "west")]
        world, doc, result = pieces_of(rooms, edges, flat_ground())
        near = side_city.near_keys(world, edges)
        along = {"n:south|", "n:north|", "f1:west|", "f1:east|", "f2:west|"}       # on the outline, or a cell out (16 units, within MARGIN 17)
        corner = {"n:east|", "n:west|", "f1:north|", "f1:south|"}                   # meet the city's square at a corner only
        self.assertTrue(along <= near, along - near)
        self.assertFalse(corner & near, corner & near)
        self.assertFalse({k for k in near if k.startswith(("f3", "f4", "f5", "f6"))})
        touching = side_city.city_keys(world, edges)
        self.assertTrue({k for k in near if k.startswith("c:")} <= touching)    # the city's own edges are not the interface
        # the interface: nothing at all, the client's old builders stand down; since LAND_HELD went False (2026-11-15) a side with no exit is no
        # part of it on the land either (every edge here is closed), so these sides get their own pieces
        self.assertEqual(set(result["interface"]), near - touching - {e["key"] for e in edges if e["kind"] in side_city.NO_EXIT})
        for key in result["interface"]:
            self.assertFalse(result["pieces"].get(key), key)
        # FIX.532: inside a place (a frame's storey) the interface is only a WAY's side: a side with no exit there is closed as anywhere else.
        # The world's land closes its sides with no exit too (side_city.LAND_HELD False; the user raised d_soft_closed to 5471, 2026-11-15).
        self.assertFalse(side_city.LAND_HELD)
        inside = dict(world, framed=True)
        self.assertEqual(side_city.interface_keys(inside, edges), set())
        way = dict(closed("f1", "east", "f2", "west"), kind="open", exit_a=True, exit_b=True)
        self.assertEqual(side_city.interface_keys(inside, [e for e in edges if e["key"] != "f1:east|"] + [way]), {"f1:east|f2:west"})
        far = [k for k in result["pieces"] if k not in near]
        self.assertTrue(any(result["pieces"][k] for k in far))          # further out the sides get their pieces as ever
        for rule in ("T0", "T1", "T3", "T7", "T8", "T9"):
            self.assertEqual(result["failures"][rule], [], rule)

    def test_a_way_a_hand_line_names_beside_a_city_is_no_interface_side(self):
        from bake.side_pieces import side_city
        rooms = {"c": room(0, 0, "CITY"), "o": room(0, 1), "n": room(0, 2)}
        way = opening("o", "north", "n", "south")
        world = pw.make_world(rooms)
        world["plates"] = {}
        self.assertEqual(side_city.interface_keys(world, [way]), {way["key"]})
        for face in (("o", "north"), ("n", "south")):
            world["hand_sides"] = {face: ("ruined_wall", "test-wall")}
            self.assertEqual(side_city.interface_keys(world, [way]), set(), face)
        composed = sc.compose(world, [way])
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        result = sp.verify(sp.run(world, [way], doc, flat_ground()), world, [way], doc, flat_ground())
        for rule in ("T0", "T1", "T3", "T7", "T8", "T9"):
            self.assertEqual(result["failures"][rule], [], rule)
        uc, w = sp.entrance_gap(result["geos"][way["key"]], composed["sides"][way["key"]])
        walls = [p for p in result["pieces"][way["key"]] if p.kind == "ruined_wall"]
        self.assertTrue([p for p in walls if p.u < uc - w / 2.0] and [p for p in walls if p.u > uc + w / 2.0], "the wall runs either side of the way")

    def test_a_citys_walls_gates_and_entrances_are_the_bakes_as_any_side(self):
        # the hunt of 2026-12-09: the game drew a city's own walls, gates and entrances itself from a port of boundary() (two deciders of one
        # side); every side of a city is composed and laid here, a town wall chain, a gate or door in its edge and a way out to a room the
        # table lacks among them, and the file names no side as the city's
        rooms = {"s": room(0, 0, "CITY"), "t": room(1, 0, "CITY"), "h": room(0, 1, "INDOORS"), "f": room(-1, 0), "g": room(0, -1)}
        gate, door = opening("s", "south", "g", "north", "gate"), dict(opening("t", "south", "g", "east", "gap"), closure_a={"kind": "fence", "door": True})
        void = dict(closed("t", "north"), kind="void", exit_a=True)
        wall = dict(closed("f", "north"), coarse="town_wall:1.0.0")
        edges = [closed("s", "east", "t", "west"), closed("s", "north", "h", "south"), closed("s", "west", "f", "east"), closed("t", "east"),
                 gate, door, void, wall]
        world = pw.make_world(rooms)
        world["plates"] = {}
        composed = sc.compose(world, edges)
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        result = sp.verify(sp.run(world, edges, doc, flat_ground()), world, edges, doc, flat_ground())
        self.assertNotIn("city", result)
        for e in (gate, door, void, wall):
            self.assertTrue(result["pieces"].get(e["key"]) or result["held"].get(e["key"]), e["key"])
        self.assertTrue(result["pieces"].get(wall["key"]), "a town wall chain is laid as a course")
        for rule in ("T0", "T1", "T3", "T7", "T8", "T9"):
            self.assertEqual(result["failures"][rule], [], rule)

    def test_a_towns_stated_hedge_and_low_wall_are_the_bakes_course(self):
        # S4c C5: an open CITY room's side on its town's stated edge (regions.json town_edge) is laid as that course (no plate kit wall); a
        # roofed room's side there stays its kit wall; an open street's side the edge bake closes with a hedge is a hedgerow
        sky = {"roofed": False, "cause": "stone", "kit": "elven", "family": "worked", "built": True}
        for stated, closing, kind in (("hedge", "hedge", "hedgerow"), ("low_wall", "stone", "drystone_wall"), ("fence", "hedge", "fence")):
            rooms = {"c%d" % x: room(x, 0, "CITY") for x in range(4)}
            edges = [dict(closed("c%d" % x, "north"), kit_a=sky, closure_a={"kind": closing}) for x in range(4)]
            edges += [closed("c%d" % x, "east", "c%d" % (x + 1), "west") for x in range(3)]
            world = pw.make_world(rooms)
            world.update(plates={}, town_edge=({r: "Town" for r in rooms}, {"Town": stated}))
            composed = sc.compose(world, edges)
            doc = {"sides": composed["sides"], "runs": composed["runs"]}
            result = sp.verify(sp.run(world, edges, doc, flat_ground()), world, edges, doc, flat_ground())
            for x in range(4):
                key = "c%d:north|" % x
                self.assertEqual(composed["sides"][key]["blocker"], kind, (stated, key))
                self.assertFalse(composed["sides"][key]["plate"])
                self.assertNotIn(key, result["interface"])
                self.assertTrue(result["pieces"].get(key), (stated, key))
            for rule in ("T0", "T1", "T3", "T7", "T8", "T9"):
                self.assertEqual(result["failures"][rule], [], (stated, rule))
        roofed = [dict(e, kit_a=dict(sky, roofed=True, cause="building")) if e["key"].endswith("|") else e for e in edges]
        composed = sc.compose(world, roofed)
        self.assertFalse({k for k, rec in composed["sides"].items() if rec.get("by") == "town_edge" and k.endswith("|")})     # a hall on the edge keeps its wall
        stone = [dict(e, closure_a={"kind": "stone"}) if e["key"].endswith("|") else e for e in edges]
        composed = sc.compose(world, stone)
        self.assertFalse({k for k, rec in composed["sides"].items() if rec.get("by") == "town_edge" and k.endswith("|")})     # a stone wall a fenced town keeps
        world.update(town_edge=({}, {"Town": "hedge"}))           # no stated edge for its area: the edge bake's hedge closure on an open street
        edges = [dict(e, kit_a=None, closure_a={"kind": "hedge"}) if e["key"].endswith("|") else e for e in edges]
        composed = sc.compose(world, edges)
        self.assertEqual({composed["sides"]["c%d:north|" % x]["blocker"] for x in range(4)}, {"hedgerow"})

    def test_a_balustrade_on_a_low_wall_towns_edge_is_the_kits_not_the_towns_course_nor_its_ring(self):
        sky = {"roofed": False, "cause": "stone", "kit": "elven", "family": "worked", "built": True}
        rooms = {"c%d" % x: room(x, 0, "CITY") for x in range(4)}
        faces = {0: dict(sky, low=1.0, crest="rivendell_rail"), 1: dict(sky, low=1.0, crest="havens_rail"), 2: dict(sky, low=1.0, crest="earth"), 3: dict(sky, low=1.6)}
        edges = [dict(closed("c%d" % x, "north"), kit_a=face, closure_a={"kind": "stone"}) for x, face in faces.items()]
        edges += [closed("c%d" % x, "east", "c%d" % (x + 1), "west") for x in range(3)]
        world = pw.make_world(rooms)
        world.update(plates={}, town_edge=({r: "Town" for r in rooms}, {"Town": "low_wall"}),
                     ring={"kind": {r: "low_wall" for r in rooms}, "town": {r: "Town" for r in rooms}, "frame": {}})
        self.assertEqual(set(sc.town_courses(world, edges)), {"c2:north|", "c3:north|"})
        composed = sc.compose(world, edges)
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        result = sp.verify(sp.run(world, edges, doc, flat_ground()), world, edges, doc, flat_ground())
        for x, kit in ((0, "rivendell"), (1, "grey_havens")):
            key = "c%d:north|" % x
            self.assertNotEqual(composed["sides"][key].get("by"), "town_edge")
            self.assertEqual({p.mesh for p in result["pieces"][key]}, {"kit:house_parts/%s/balustrade-run" % kit})
        for x in (2, 3):
            self.assertEqual(composed["sides"]["c%d:north|" % x]["blocker"], "drystone_wall")
        self.assertEqual([k for k, ps in result["pieces"].items() if k.startswith("ring:") and ps], [])
        for rule in ("T0", "T1", "T3", "T7", "T8", "T9"):
            self.assertEqual(result["failures"][rule], [], rule)

    def low_town(self, face, across=None):
        """(world, edges) of a street of four rooms in a town that states a low wall: `face` on each room's north side, `across` between them."""
        rooms = {"c%d" % x: room(x, 0, "CITY") for x in range(4)}
        edges = [dict(closed("c%d" % x, "north"), kit_a=face, closure_a={"kind": "stone"}) for x in range(4)]
        edges += [dict(closed("c%d" % x, "east", "c%d" % (x + 1), "west"), **({"kit_a": across, "kit_b": across} if across else {})) for x in range(3)]
        world = pw.make_world(rooms)
        world.update(plates={}, town_edge=({r: "Town" for r in rooms}, {"Town": "low_wall"}),
                     ring={"kind": {r: "low_wall" for r in rooms}, "town": {r: "Town" for r in rooms}, "frame": {}})
        return world, edges

    def low_laid(self, face, ground=None):
        world, edges = self.low_town(face)
        edges = sc.low_town_walls(world, edges)
        composed = sc.compose(world, edges)
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        ground = ground or flat_ground()
        result = sp.verify(sp.run(world, edges, doc, ground), world, edges, doc, ground)
        for rule in ("T0", "T1", "T3", "T7", "T8", "T9"):
            self.assertEqual(result["failures"][rule], [], rule)
        return composed, result

    def test_an_elven_towns_low_edge_is_its_own_low_wall_any_other_peoples_the_course(self):
        sky = {"roofed": False, "cause": "stone", "kit": "elven", "family": "worked", "built": True}
        wall = "kit:" + sk.wall_kits.kit_file(sk.CRESTS[sk.ELVEN_LOW][0])
        for culture in ("elven", "mannish"):
            composed, result = self.low_laid(dict(sky, culture=culture))
            for x in range(4):
                key = "c%d:north|" % x
                meshes = {p.mesh for p in result["pieces"][key]}
                if culture == "elven":
                    self.assertEqual(meshes, {wall}, key)
                else:
                    self.assertEqual(composed["sides"][key]["blocker"], "drystone_wall")
                    self.assertNotIn(wall, meshes)
            self.assertEqual([k for k, ps in result["pieces"].items() if k.startswith("ring:") and ps], [], "no ring beside the town's own wall")

    def test_an_elven_low_wall_on_a_slope_stands_unbroken_and_seated(self):
        ground = sloped(0.1)
        _, result = self.low_laid({"roofed": False, "cause": "stone", "kit": "elven", "family": "worked", "built": True, "culture": "elven"}, ground)
        for x in range(4):
            key = "c%d:north|" % x
            ps = sorted(result["pieces"][key], key=lambda p: p.u)
            self.assertAlmostEqual(ps[0].u - ps[0].wr, 0.0, delta=0.05)
            self.assertAlmostEqual(ps[-1].u + ps[-1].wr, result["geos"][key].L, delta=0.05)
            for a, b in pairwise(ps):
                self.assertAlmostEqual(a.u + a.wr, b.u - b.wr, delta=0.05)
            for p in ps:
                xs, ys = zip(*(result["geos"][key].xy(p.u + s * p.wr, 0.0) for s in (-1.0, 0.0, 1.0)), strict=True)
                level = ground.at(np.array(xs), np.array(ys))
                self.assertLessEqual(p.z, float(level.min()) + 0.05, "it hangs over the ground")

    def test_only_the_town_edge_a_field_wall_would_close_takes_the_low_wall(self):
        roof = {"roofed": True, "cause": "building", "kit": "", "family": "", "built": True, "culture": "elven"}
        rail = dict(roof, roofed=False, kit="elven", low=1.0, crest="rivendell_rail")
        for face, decided, wanted in ((roof, "field", sk.ELVEN_LOW), (roof, "kit", None), (rail, "field", "rivendell_rail")):
            world, edges = self.low_town(face, face)
            with mock.patch.object(sk, "decide", return_value=decided):
                got = {e["key"]: e for e in sc.low_town_walls(world, edges)}
            self.assertEqual({got["c%d:north|" % x]["kit_a"].get("crest") for x in range(4)}, {wanted}, (decided, wanted))
            self.assertEqual({e["kit_b"].get("crest") for e in got.values() if e.get("kit_b")}, {face.get("crest")}, "a side between two rooms of the town")
        world, edges = self.low_town(dict(roof, roofed=False, kit="elven"))
        world["town_edge"] = (world["town_edge"][0], {"Town": "hedge"})
        self.assertEqual(sc.low_town_walls(world, edges), edges)

    def test_a_bare_side_of_a_low_walled_town_wears_that_towns_own_low_wall(self):
        world, edges = self.low_town(None)
        key = edges[0]["key"]
        sides = {key: {"blocker": "drystone_wall", "by": "town_edge"}}
        [side] = [e for e in sc.own_low_walls(world, edges, sides) if e not in edges]
        self.assertEqual((side["key"], side["kit_a"]["crest"]), (key, sk.ELVEN_LOW))
        for other in ({key: {"blocker": "drystone_wall", "by": "words"}}, {key: {"blocker": "building_back", "by": "terrain"}}, {}):
            self.assertEqual(sc.own_low_walls(world, edges, other), edges)
        mannish = [dict(e, culture_a="mannish") for e in edges]
        self.assertEqual(sc.own_low_walls(world, mannish, sides), mannish)
        world["town_edge"] = (world["town_edge"][0], {"Town": "hedge"})
        self.assertEqual(sc.own_low_walls(world, edges, sides), edges)

    def test_a_towns_hedge_stands_mounds_only_where_its_land_has_no_dike(self):
        rooms = {"c%d" % x: room(x, 0) for x in range(4)}
        edges = [dict(closed(r, "north"), closure_a={"kind": "hedge"}) for r in rooms]
        kinds = {}
        for diked in (False, True):
            world = pw.make_world(rooms, landmarks=[{"id": "town", "kind": "settlement", "rooms": list(rooms)}])
            world.update(plates={}, town_edge=({}, {"Town": "hedge"}), diked=diked)
            composed = sc.compose(world, edges)
            self.assertEqual({rec.get("by") for rec in composed["sides"].values()}, {"town_edge"})
            result = sp.run(world, edges, {"sides": composed["sides"], "runs": composed["runs"]}, flat_ground())
            kinds[diked] = {p.kind for ps in result["pieces"].values() for p in ps}
        self.assertEqual(kinds, {False: {"hedgerow", "bank", "ditch"}, True: {"hedgerow"}})

    def test_a_hedge_the_words_call_great_or_tall_stands_solid_as_a_towns(self):
        from bake.side_pieces import side_bodies as sb
        def laid(text, **facts):
            rooms = {"c%d" % x: dict(room(x, 0, text=text), **facts) for x in range(4)}
            edges = [dict(closed(r, "north"), closure_a={"kind": "hedge"}) for r in rooms]
            world = pw.make_world(rooms)
            world["plates"] = {}
            composed = sc.compose(world, edges)
            self.assertEqual({rec["blocker"] for rec in composed["sides"].values()}, {"hedgerow"}, text)
            result = sp.run(world, edges, {"sides": composed["sides"], "runs": composed["runs"]}, flat_ground())
            return [p for ps in result["pieces"].values() for p in ps]
        for text in ("The great hedge to the north blocks the road.", "A hedge to the north looms as much as nine feet."):
            solid = laid(text)
            self.assertEqual({(p.kind, p.role) for p in solid}, {("hedgerow", "core")}, text)
            self.assertGreaterEqual(min(p.h for p in solid), sb.HEDGE_H - 1e-6, text)
        self.assertEqual({(p.kind, p.role) for p in laid("A thick hedge to the north blocks the way.")}, {("hedgerow", "core")})
        said = "A thick hedge to the north blocks the way. Bushes grow to the north."
        self.assertEqual({(p.kind, p.role) for p in laid(said)}, {("hedgerow", "core")})
        for text in ("A hedge runs along the north.", "A thick hedge of bushes stops travel to the north.", "Scattered privet grows thick by the north hedge."):
            self.assertLess(min(p.h for p in laid(text)), sb.HEDGE_H, text)
        said = "The great hedge to the north blocks the road."
        self.assertLess(min(p.h for p in laid(said, town_edge="hedge")), sb.HEDGE_H)
        self.assertGreaterEqual(min(p.h for p in laid(said, town_edge="fence")), sb.HEDGE_H - 1e-6)

    @mock.patch.object(sp, "PLACES", sp.PLACES)
    def test_a_people_that_keeps_its_hedges_has_them_clipped(self):
        from bake.side_pieces import side_bodies as sb
        from bake.side_pieces import side_variants
        said = "A thick hedge to the north blocks the way."

        def laid(people, text=said, town=False):
            rooms = {"c%d" % x: room(x, 0, text=text) for x in range(4)}
            edges = [dict(closed(r, "north"), closure_a={"kind": "hedge"}) for r in rooms]
            world = pw.make_world(rooms, landmarks=[{"id": "town", "kind": "settlement", "rooms": list(rooms)}] if town else [])
            world.update(plates={}, places={**side_variants.NOWHERE, "people": dict.fromkeys(rooms, people)}, diked=True)
            if town:
                world["town_edge"] = ({}, {"Town": "hedge"})
            composed = sc.compose(world, edges)
            return sp.run(world, edges, {"sides": composed["sides"], "runs": composed["runs"]}, flat_ground())["pieces"]

        for people in side_variants.table()["kept_hedges"]:
            for key, row in laid(people).items():
                self.assertEqual({p.kind for p in row}, {sb.GARDEN_HEDGE}, people)
                self.assertGreaterEqual(min(p.h for p in row), sb.HEDGE_H - 1e-6)
                self.assertEqual(len({round(p.yaw % math.pi, 6) for p in row}), 1, key)
                line = sorted(p.x for p in row)
                self.assertLess(max(b - a for a, b in pairwise(line)), 2.2, key)
        hidden = "A small valley lies hidden here within dense hedges, yet open to the skies above. Mosses lead down to the basin."
        self.assertEqual({p.kind for row in laid("elven", hidden).values() for p in row}, {sb.GARDEN_HEDGE})
        bank = {**closed("22531", "east"), "beside": "21967"}
        beside = {"22531": room(0, 0, "WATER", "The stream flows quietly under the bridge."), "21967": room(1, 0, text=hidden)}
        world = pw.make_world(beside)
        world.update(plates={}, places={**side_variants.NOWHERE, "people": dict.fromkeys(beside, "elven")})
        composed = sc.compose(world, [bank, closed("21967", "east")])
        pieces = sp.run(world, [bank, closed("21967", "east")], composed, flat_ground())["pieces"]
        self.assertFalse({"hedgerow", sb.GARDEN_HEDGE} & {p.kind for p in pieces.get(bank["key"], ())})
        self.assertEqual({p.kind for p in pieces["21967:east|"]}, {sb.GARDEN_HEDGE})
        for text in ("The fields lie open here, and dense hedges grow far away.", "A path is hidden here within hedges of thorny bushes."):
            self.assertNotIn(sb.GARDEN_HEDGE, {p.kind for row in laid("elven", text).values() for p in row}, text)
        for other in (laid("mannish"), laid(None), laid("mannish", hidden), laid("elven", "A hedge runs along the north."), laid("elven", town=True)):
            self.assertEqual({p.kind for row in other.values() for p in row}, {"hedgerow"})

    def test_a_hedge_between_two_rooms_of_a_settlement_is_laid_as_the_lands(self):
        # S4b B6: a hedge or a row of rocks between two of a town's rooms (Bree's lanes) is the bake's course, as on the open land
        rooms = {"c%d" % x: room(x, 0) for x in range(4)}
        edges = [closed("c%d" % x, "east", "c%d" % (x + 1), "west") for x in range(3)]
        world = pw.make_world(rooms, landmarks=[{"id": "town", "kind": "settlement", "rooms": list(rooms)}])
        world["plates"] = {}
        composed = sc.compose(world, edges)
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        result = sp.verify(sp.run(world, edges, doc, flat_ground()), world, edges, doc, flat_ground())
        for e in edges:
            self.assertNotIn(e["key"], result["interface"])
            self.assertTrue(result["pieces"].get(e["key"]), e["key"])
        for rule in ("T0", "T1", "T3", "T7", "T8", "T9"):
            self.assertEqual(result["failures"][rule], [], rule)

    def test_a_town_miniature_on_the_land_is_a_footprint_too(self):
        from bake.side_pieces import side_city
        rooms = {"f%d" % x: room(x, 0) for x in range(8)}
        edges = [closed(r, side) for r in rooms for side in ("north", "south")]
        world = pw.make_world(rooms)
        world["plates"] = {}
        self.assertEqual(side_city.near_keys(world, edges), set())
        world["town_cells"] = {(0, 0)}
        near = side_city.near_keys(world, edges)
        self.assertEqual({k.split(":")[0] for k in near}, {"f0"})      # f1's north and south sides meet the miniature's cell at a corner only (FIX.437)

    def test_a_bridge_approach_is_wide_and_long(self):
        self.assertGreaterEqual(way_clear.BRIDGE_HALF_LEN, 16.0)         # the whole bridge room and the near half of each bank room
        self.assertGreaterEqual(way_clear.BRIDGE_HALF_W, 6.0)
        self.assertLessEqual(way_clear.BRIDGE_CLEAR_H, 0.1)              # no block or boulder, however low, on the way

    def test_t9_no_piece_stands_in_water(self):
        rooms, edges = border("FIELD", "", 6)
        ground = wet_land()
        world, doc, result = pieces_of(rooms, edges, ground)
        self.assertEqual(result["failures"]["T9"], [])
        self.assertGreater(result["counts"]["moved_out_of_water"] + result["counts"]["dropped_in_water"], 0)
        for ps in result["pieces"].values():
            for p in ps:
                if p.role != "ford" and p.mesh != "reed":
                    self.assertLessEqual(float(ground.water_at([p.x], [p.y])[0] - ground.at([p.x], [p.y])[0]) if p.x >= 32.0 else 0.0, sw.WATER_DEEP)
        # the check sees a piece in the water, and spares a ford's stones and a reed
        keys = sorted(result["pieces"])
        victim = sp.Piece(result["geos"][keys[0]], "rock", "core", 1.0, 0.0, 0.5, 0.5, 1.0, 0.0, 0x888888, 0.1, 0.3, "boulder_field")
        victim.x, victim.y, victim.z = 40.0, 0.0, 10.0
        reed = sp.Piece(result["geos"][keys[0]], "reed", "core", 1.0, 0.0, 0.5, 0.5, 1.0, 0.0, 0x6f9450, 0.1, 0.3, "reed_bed")
        reed.x, reed.y, reed.z = 40.0, 2.0, 10.0
        result["pieces"][keys[0]] = result["pieces"][keys[0]] + [victim, reed]
        result["failures"]["T9"] = []
        sp.verify(result, world, edges, doc, ground)
        self.assertEqual([f for f in result["failures"]["T9"] if f[1].startswith("in water")], [(keys[0], "in water:rock")])

    def test_fix396_no_stacked_or_fallen_stone_stands_in_water(self):
        # water along the wall's line (north of it, at several distances), where a stone leaning or fallen off the run lands in it
        for words in ("A dry stone wall runs along the field.", "The ruins of a stone wall crumble here."):
            for wet_north in (-9.2, -8.6, -8.3, -7.9, 7.6, 8.0, 8.4, 8.9):
                rooms, edges = border("FIELD", words, 6)
                ground = wet_rows(wet_north)
                world, doc, result = pieces_of(rooms, edges, ground)
                self.assertEqual(result["failures"]["T9"], [], (words, wet_north))

    def test_a_stone_wall_is_a_continuous_low_straight_wall(self):
        g = side_geo()
        for seed in range(6):
            ps = [p for p in sp.lay_course(g, random.Random(seed), "drystone_wall", 0.0, 64.0)]
            self.assertTrue({p.mesh for p in ps} <= {"field_wall", "rubble"})
            self.assertEqual(gap_rule.widest(gap_rule.gaps([(p.u - p.ar, p.u + p.ar) for p in ps], 0.0, 64.0)), 0.0)
            for p in ps:
                self.assertLessEqual(abs(g.uv(p.x, p.y)[1]), 0.1)
        for seed in range(6):
            ps = sp.lay_course(g, random.Random(seed), "ruined_wall", 0.0, 64.0)
            meshes = {p.mesh for p in ps}
            self.assertEqual(meshes - {"field_wall", "wall_broken", "stone", "rubble", "ruin_run", "ruin_breach"}, set())
            self.assertIn("rubble", meshes)

    def stacked(self, kind, seed, length=64.0):
        g = side_geo()
        return g, sp.lay_course(g, random.Random(seed), kind, 0.0, length)

    def test_fix396_a_ruined_run_has_gaps_and_fallen_stones(self):
        for seed in range(6):
            g, ps = self.stacked("ruined_wall", seed, 96.0)
            fallen = [p for p in ps if p.mesh == "stone" and p.role == "small"]
            self.assertTrue(fallen, seed)
            for p in fallen:
                self.assertGreaterEqual(abs(g.uv(p.x, p.y)[1]), 0.4)
                self.assertLess(p.h, 0.3)
            gaps = gap_rule.gaps([(p.u - p.ar, p.u + p.ar) for p in ps if p.mesh in ("field_wall", "wall_broken", "ruin_run", "ruin_breach") and p.h >= way_clear.WALL_H], 0.0, 96.0)
            self.assertTrue(gaps, seed)

    def test_fix396_the_wall_is_seeded_and_stable(self):
        for kind in sp.WALL_BOX_KINDS:
            row = lambda seed, kind=kind: [(p.mesh, round(p.x, 4), round(p.y, 4), round(p.z, 4), round(p.h, 4), round(p.yaw, 4), p.tint) for p in self.stacked(kind, seed)[1]]
            self.assertEqual(row(3), row(3))
            self.assertNotEqual(row(3), row(4))

    def test_mapedit505_no_green_growth_is_a_stand_in_mound(self):
        # Circle of Trees 5323: steep_hillside drew its green growth as the stand-in mound, pale lime blobs (the client has no model for
        # "mound"); a green kind's growth is the thicket model or a tuft, the mound is the earth's (banks, gullies, dunes)
        for kind, spec in sp.SPEC.items():
            if spec[0] == "mound":
                h, s_, v = colorsys.rgb_to_hsv(*(((spec[6] >> b) & 255) / 255.0 for b in (16, 8, 0)))
                self.assertFalse(0.17 <= h <= 0.45 and s_ > 0.25, (kind, round(h, 2), round(s_, 2)))

    def test_marsh_tussocks_and_reeds_are_not_boulder_coloured(self):
        def hsv(rgb):
            return colorsys.rgb_to_hsv(*(((rgb >> s) & 255) / 255.0 for s in (16, 8, 0)))
        tussock, reed, boulder = hsv(sp.SPEC["tussock"][6]), hsv(sp.SPEC["reed_bed"][6]), hsv(sp.SPEC["boulder_field"][6])
        self.assertTrue(0.12 <= tussock[0] <= 0.22 and tussock[1] > 0.3)          # dry yellow-green sedge
        self.assertTrue(0.2 <= reed[0] <= 0.4 and reed[1] > 0.3)                  # fresh green
        self.assertGreater(abs(tussock[0] - reed[0]), 0.04)
        self.assertLess(boulder[1], 0.16)
        g = side_geo()
        rng = random.Random(3)
        for p in sp.lay_course(g, rng, "ditch", 0.0, 64.0):
            if p.mesh == "reed":
                self.assertTrue(0.2 <= hsv(p.tint)[0] <= 0.4)                      # a reed is a reed whatever kind stands it
        (world, doc, result), edges = CoarseBodies().chain("marsh")
        tussocks = [p for ps in result["pieces"].values() for p in ps if p.kind == "tussock"]
        self.assertTrue(tussocks)
        self.assertTrue(all(0.12 <= hsv(p.tint)[0] <= 0.24 for p in tussocks))


class CoarseBodies(unittest.TestCase):
    """The coarse bodies no land change draws (bake/side_pieces/side_bodies.py): a town wall, a ruin, a forest and a marsh along a chain of closed sides."""

    def chain(self, body, gate=False, ground=None, n=6, text="", terrain="FIELD"):
        rooms = {"g%d" % x: room(x, 0, terrain, text) for x in range(n)}
        edges = []
        for x in range(n):
            e = closed("g%d" % x, "north")
            e["coarse"] = "%s:1" % body
            edges.append(e)
        if gate:
            rooms["up"] = room(2, 1)
            edges[2] = opening("g2", "north", "up", "south", "gate")
        edges += [closed("g%d" % x, "south") for x in range(n)]
        return pieces_of(rooms, edges, ground or flat_ground()), edges

    def drawn(self, result, body):
        return [k for k, b in result["bodies"].items() if b.split(":")[0] == body]

    def test_a_ridge_side_the_land_does_not_close_is_a_fine_blocker(self):
        """FEAT.67 r2, the user's third look (room 5345: a loose boulder line on flat grass, the ridge 22 units back): a ridge or escarpment side
        whose land is walkable across the band is no land side: dense blocking pieces close it (T0), and it is not listed as `land`."""
        for body in ("ridge", "escarpment"):
            (world, doc, result), edges = self.chain(body)
            keys = self.drawn(result, body)
            self.assertTrue(keys)
            for rule in ("T0", "T1", "T3", "T7", "T8", "T9"):
                self.assertEqual(result["failures"][rule], [], (body, rule))
            self.assertEqual(result["land"], [])
            for key in keys:
                self.assertTrue(result["pieces"][key])

    def test_a_slope_the_land_closes_with_no_cut_face_gets_rocks_at_its_foot(self):
        """P1.8 (FEAT.210 step 3): the raised land closes a ridge or escarpment side by its steepness alone, with no cut face to show it (MAPEDIT.523:
        the user saw such sides as missing). The bake lays accent rocks and scree along the slope's foot line, so the side is the bake's (in the
        header's edges, no `faceless` list) and the land still closes it (no T0 filler)."""
        import json
        import struct
        import zlib
        from bake.side_pieces import side_bodies as sb
        ground = land(lambda X, Y: 10.0 + 2.0 * np.clip(Y - 8.0, 0.0, None))
        for body in ("ridge", "escarpment"):
            (world, doc, result), edges = self.chain(body, ground=ground)
            keys = self.drawn(result, body)
            self.assertEqual(sorted(keys), sorted(e["key"] for e in edges if e.get("coarse")))
            for rule in ("T0", "T1", "T3", "T7", "T8", "T9"):
                self.assertEqual(result["failures"][rule], [], (body, rule))
            for key in keys:
                ps = result["pieces"][key]
                self.assertTrue(ps, key)
                self.assertLessEqual({p.kind for p in ps}, set(sb.FOOT_ROCK[body]) | {"scree"})
                us, feet = sb.foot_line(sp, result["geos"][key], ground)
                for p in ps:                                                   # each stands at the foot, where the slope begins
                    self.assertLessEqual(abs(p.v - float(np.interp(p.u, us, feet))), max(abs(x) for x in sb.FOOT_IN) + 1e-6)
            raw = sp.encode(result)
            raw = __import__("compression.zstd", fromlist=["x"]).decompress(raw[1:]) if raw[:1] == b"Z" else zlib.decompress(raw[1:])
            head = json.loads(raw[8:8 + struct.unpack("<I", raw[4:8])[0]])
            self.assertNotIn("faceless", head)
            self.assertLessEqual(set(keys), set(head["edges"]))                # the bake's: no old builder there

    def test_the_rocks_at_a_slopes_foot_lie_before_it_and_not_up_it(self):
        from bake.side_pieces import side_bodies as sb
        g, ground = side_geo(16.0), land(lambda X, Y: 10.0 + 2.0 * np.clip(Y, 0.0, None))
        us, feet = sb.foot_line(sp, g, ground)
        for body in ("ridge", "escarpment"):
            for seed in range(8):
                laid = sb.lay_foot(sp, g, random.Random(seed), body, ground)
                self.assertGreater(len(laid), 5)
                for p in laid:
                    self.assertLessEqual(p.v, float(np.interp(p.u, us, feet)) + 1e-6, (body, seed))

    def test_fix496_a_ridge_side_the_land_closes_in_part_is_closed_along_the_rest(self):
        """FIX.496 (the user, 2026-11-13: "north is fully open, though there is no exit at all", MAPEDIT.624 and twelve more): a ridge or escarpment
        side whose raised land is unwalkable over most of its length but walkable over the rest is closed there by pieces (T0 on the spans the
        land leaves walkable); it was the land's whole, the rest a way through where no exit is."""
        steep = lambda X, Y: 10.0 + 2.0 * np.clip(Y - 8.0, 0.0, None) * (np.mod((X + 8.0) / 16.0, 1.0) < 0.65)
        for body in ("ridge", "escarpment"):
            (world, doc, result), edges = self.chain(body, ground=land(steep))
            for rule in ("T0", "T1", "T3", "T7", "T8", "T9"):
                self.assertEqual(result["failures"][rule], [], (body, rule))
            norths = [e["key"] for e in edges if e.get("coarse")]
            self.assertTrue(norths)
            for key in norths:
                self.assertLess(result["open_gaps"][key], gap_rule.GAP_MOST, (body, key))
                g = result["geos"][key]
                self.assertTrue(any(p.u > 0.65 * g.L and p.h >= gap_rule.CLOSE_H for p in result["pieces"][key]), (body, key))   # on the flat part

    def test_fix496_no_closed_side_is_closed_by_knee_high_pieces_alone(self):
        """FIX.496: a closed side is closed by what stands at least gap_rule.CLOSE_H tall (a wall's stone with its courses), or by the land; a
        line of scree, a bank's or a ditch's low mounds and a ruin's low rubble alone read as a way through (MAPEDIT.630, 636, 656). Every closed
        side with no exit, whatever its words, ends with no gap of GAP_MOST where nothing CLOSE_H tall stands (open_gaps())."""
        for text in ("Loose scree lies along the north.", "A low grassy bank runs along the north.", "A muddy ditch runs to the north.",
                     "The tumbled ruins of a wall lie to the north."):
            rooms = {"r%d" % x: room(x, 0, "FIELD", text) for x in range(4)}
            edges = [closed("r%d" % x, "north") for x in range(4)] + [closed("r%d" % x, "south") for x in range(4)]
            world, doc, result = pieces_of(rooms, edges, flat_ground())
            self.assertEqual(result["failures"]["T0"], [], text)
            self.assertTrue(result["open_gaps"], text)
            for key, gap in result["open_gaps"].items():
                self.assertLess(gap, gap_rule.GAP_MOST, (text, key))

    def test_a_wall_run_is_straight_continuous_and_keeps_its_gate_open(self):
        (world, doc, result), edges = self.chain("town_wall", gate=True, text="A solid stone wall runs along the north side. Masonry battlements.")
        keys = self.drawn(result, "town_wall")
        self.assertEqual(sorted(keys), sorted(e["key"] for e in edges if e.get("coarse")))
        for rule in ("T0", "T1", "T3", "T7", "T8", "T9"):
            self.assertEqual(result["failures"][rule], [], rule)
        for key in keys:
            g = result["geos"][key]
            ps = result["pieces"][key]
            walls = [p for p in ps if p.mesh == "wall" and p.role == "core"]
            self.assertTrue(walls, key)
            self.assertEqual(result["bodies"][key], "town_wall:stone")
            for p in walls:
                self.assertAlmostEqual(g.uv(p.x, p.y)[1], 0.0, 6)                    # straight, on the side's line
                self.assertGreater(p.h, 2.0)                                        # a wall, not a hedge
            self.assertEqual({p.role for p in ps} - set(("core", "hero", "filler")), set())    # roles the client draws as a closed course
        gate = result["ways"]["g2:north|up:south"]
        keys_, ps, c = sp.flat(result)
        near = [p for p in ps if abs(p.x - gate["cx"]) < 1.0 and abs(p.y - gate["cy"]) < gate["hl"] and p.h > way_clear.CLEAR_H and p.role not in sp.NONBLOCK_ROLES]
        self.assertEqual(near, [])
        self.assertNotIn("g2:north|up:south", result["bodies"])                     # the gate's side keeps its own gate composition

    def test_the_town_wall_material_is_read_from_the_words(self):
        from bake.side_pieces import side_bodies as sb
        cases = [
            ([("sides", ""), ("rooms", ""), ("zone", "")], "palisade", "default"),
            ([("sides", "a tall palisade of sharpened logs."), ("rooms", "masonry"), ("zone", "")], "palisade", "sides"),
            ([("sides", ""), ("rooms", "a stockade; the stone road"), ("zone", "")], "palisade", "rooms"),
            ([("sides", "a thorn hedge above a dike."), ("rooms", ""), ("zone", "")], "hedge", "sides"),
            ([("sides", "the battlements of a stone wall."), ("rooms", "hedges"), ("zone", "")], "stone", "sides"),
            ([("sides", "a road."), ("rooms", "grey masonry towers"), ("zone", "")], "stone", "rooms"),
            ([("sides", "a road"), ("rooms", "houses"), ("zone", "bree dyke")], "hedge", "zone"),
            ([("sides", "a hedge, a ditch and a stockade"), ("rooms", ""), ("zone", "")], "hedge", "sides"),
            ([("sides", ""), ("rooms", "A low stone wall, crumbling, wraps around lawns in front of the houses. Hedges by the cottage."), ("zone", "")], "palisade", "default"),
            ([("sides", "a hedge and a stockade"), ("rooms", ""), ("zone", "")], "palisade", "sides"),         # a tie goes to wood
        ]
        for tiers, material, tier in cases:
            got = sb.wall_material(tiers)
            self.assertEqual((got[0], got[2]), (material, tier), tiers)
            self.assertEqual(bool(got[1]), tier != "default")

    def test_t0_holds_for_each_town_wall_material(self):
        words = {"stone": "A stone wall with battlements.", "palisade": "A wooden palisade.", "hedge": "A thick hedge and a ditch."}
        for material, text in words.items():
            for ground in (flat_ground(), sloped(0.3)):
                (world, doc, result), edges = self.chain("town_wall", ground=ground, text=text)
                self.assertEqual(set(result["bodies"].values()), {"town_wall:" + material}, material)
                for rule in ("T0", "T1", "T3", "T7", "T8", "T9"):
                    self.assertEqual(result["failures"][rule], [], (material, rule))
                for key in self.drawn(result, "town_wall"):
                    g = result["geos"][key]
                    ps = result["pieces"][key]
                    self.assertLess(gap_rule.widest(gap_rule.gaps(sp.blocking_spans(ps), 0.0, g.L, gap_rule.land_closed(
                        ground, g.xy, np.arange(0.25, g.L, 0.5), np.arange(g.lo, g.hi + 0.01, 0.5)))), gap_rule.GAP_MOST, (material, key))
                    top = max(p.h for p in ps)
                    self.assertGreater(top, {"stone": 2.5, "palisade": 2.0, "hedge": 1.8}[material])

    def test_a_town_wall_chain_with_one_city_edge_is_wholly_the_city(self):
        rooms, edges = {"c": room(0, 0, "CITY"), "f": room(1, 0), "g": room(2, 0)}, []
        for r in rooms:
            e = closed(r, "north")
            e["coarse"] = "town_wall:1.1.0"
            edges.append(e)
        world = pw.make_world(rooms)
        from bake.side_pieces import side_city
        self.assertEqual(side_city.city_keys(world, edges), {e["key"] for e in edges})

    def test_a_forest_is_a_band_several_units_deep_on_the_closed_side(self):
        (world, doc, result), edges = self.chain("forest")
        for key in self.drawn(result, "forest"):
            g = result["geos"][key]
            ps = result["pieces"][key]
            vs = [g.uv(p.x, p.y)[1] for p in ps]
            self.assertGreater(min(vs), -1.2, key)                                  # nothing in the room
            self.assertGreater(max(vs), 4.0, key)                                   # several units deep
            self.assertGreaterEqual(sum(1 for p in ps if p.mesh == "tree"), 3, key)
            self.assertTrue(any(p.mesh in ("mound", "thicket") for p in ps), key)                # undergrowth
        self.assertEqual(result["failures"]["T0"], [])
        self.assertEqual(result["failures"]["T1"], [])

    def test_a_ruin_run_is_broken_stone_that_still_closes(self):
        (world, doc, result), edges = self.chain("ruin")
        keys = self.drawn(result, "ruin")
        self.assertEqual(len(keys), 6)
        meshes = {p.mesh for k in keys for p in result["pieces"][k]}
        self.assertIn("rubble", meshes)
        self.assertEqual(result["failures"]["T0"], [])
        for k in keys:
            g = result["geos"][k]
            self.assertLess(gap_rule.widest(gap_rule.gaps(sp.blocking_spans(result["pieces"][k]), 0.0, g.L)), gap_rule.GAP_MOST, k)

    def test_a_marsh_is_reeds_and_low_tussocks(self):
        (world, doc, result), edges = self.chain("marsh")
        meshes = {p.mesh for k in self.drawn(result, "marsh") for p in result["pieces"][k]}
        self.assertIn("reed", meshes)
        self.assertEqual(result["failures"]["T0"], [])

    def test_t0_holds_over_coarse_sides_on_a_slope(self):
        for body in ("town_wall", "ruin", "forest", "marsh"):
            (world, doc, result), edges = self.chain(body, ground=sloped(0.3))
            self.assertEqual(result["failures"]["T0"], [], body)
            self.assertEqual(result["failures"]["T1"], [], body)
            for key in self.drawn(result, body):
                g = result["geos"][key]
                self.assertLess(gap_rule.widest(gap_rule.gaps(sp.blocking_spans(result["pieces"][key]), 0.0, g.L, gap_rule.land_closed(
                    sloped(0.3), g.xy, np.arange(0.25, g.L, 0.5), np.arange(g.lo, g.hi + 0.01, 0.5)))), gap_rule.GAP_MOST, (body, key))

    def test_the_file_marks_the_drawn_coarse_bodies(self):
        import json
        import struct
        import zlib
        (world, doc, result), edges = self.chain("forest")
        data = sp.encode(result)
        raw = __import__("compression.zstd", fromlist=["x"]).decompress(data[1:]) if data[:1] == b"Z" else zlib.decompress(data[1:])
        head = json.loads(raw[8:8 + struct.unpack("<I", raw[4:8])[0]])
        for key, body in result["bodies"].items():
            self.assertEqual(body, "forest")
            self.assertIn(key, head["edges"])
            self.assertEqual(head["bodies"][key], "forest")
        (world, doc, result), edges = self.chain("town_wall")
        self.assertEqual(set(result["bodies"].values()), {"town_wall:palisade"})          # no words: wood

    def test_a_bridge_way_over_a_coarse_side_stays_clear(self):
        bridge = {"key": "bridge:x", "cx": 40.0, "cy": 8.0, "ax": 0.0, "ay": 1.0, "hw": way_clear.BRIDGE_HALF_W, "hl": way_clear.BRIDGE_HALF_LEN, "h": way_clear.BRIDGE_CLEAR_H,
                  "bridge": True, "u": 0.0, "w": 2 * way_clear.BRIDGE_HALF_W}
        rooms = {"g%d" % x: room(x, 0) for x in range(6)}
        edges = [dict(closed("g%d" % x, "north"), coarse="forest:1") for x in range(6)]
        world, doc, result = pieces_of(rooms, edges, flat_ground(), [bridge])
        self.assertEqual(result["failures"]["T9"], [])
        self.assertGreater(result["counts"]["bridge_pieces_cleared"], 0)


class File(unittest.TestCase):
    def test_the_file_round_trips_its_header_and_counts(self):
        import json
        import struct
        import zlib
        rooms, edges = border("FOREST")
        world, doc, result = pieces_of(rooms, edges, flat_ground())
        data = sp.encode(result)
        if data[:1] == b"Z":
            from compression import zstd
            raw = zstd.decompress(data[1:])
        else:
            raw = zlib.decompress(data[1:])
        self.assertEqual(raw[:4], b"SIDP")
        n = struct.unpack("<I", raw[4:8])[0]
        head = json.loads(raw[8:8 + n])
        self.assertEqual(len(raw) - 8 - n, head["count"] * sp.RECORD.itemsize)
        self.assertEqual(sum(t[3] for t in head["tiles"]), head["count"])

    def test_a_side_the_land_closes_with_no_piece_is_the_lands(self):
        # (MAPEDIT.523: 203 ridge and escarpment sides with an empty list of pieces were in neither the drawn edges nor the land list)
        import json
        import struct
        import zlib
        rooms, edges = border("FOREST")
        world, doc, result = pieces_of(rooms, edges, flat_ground())
        key = sorted(result["pieces"])[0]
        result["pieces"][key], result["land"] = [], [key]
        data = sp.encode(result)
        raw = __import__("compression.zstd").zstd.decompress(data[1:]) if data[:1] == b"Z" else zlib.decompress(data[1:])
        head = json.loads(raw[8:8 + struct.unpack("<I", raw[4:8])[0]])
        self.assertEqual(head["land"], [key])
        self.assertNotIn(key, sp.flat(result)[0])

    def test_the_pass_is_deterministic(self):
        rooms, edges = border("HILLS")
        a = sp.encode(pieces_of(rooms, edges, flat_ground())[2])
        b = sp.encode(pieces_of(rooms, edges, flat_ground())[2])
        self.assertEqual(a, b)



class ClientDrawsEveryMesh(unittest.TestCase):
    """Every mesh name the file can carry has a drawing in the client (SideDraw.KIND_OF: a stand-in or the box; its family's models, data/props/side_families.json, on top): a name it does
    not know got a MultiMesh with no mesh, and every side tree of bake 8 vanished that way (the kit's trees, side_draw.gd)."""
    def test_every_mesh_name_is_drawn(self):
        import os
        import re
        here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        with open(os.path.join(here, "src", "runtime", "world", "side_draw.gd"), encoding="utf-8") as handle:
            text = handle.read()
        block = text[text.index("const KIND_OF"):]
        block = block[:block.index("}")]
        drawn = set(re.findall(r'"(\w+)":', block))
        self.assertEqual([m for m in sp.MESHES if m not in drawn], [])
        for kind, spec in sp.SPEC.items():
            self.assertIn(spec[0], sp.MESHES, kind)
            self.assertIn(spec[7], sp.MESHES, kind)

class Listed(unittest.TestCase):
    """FEAT.67 S4 K2: a composed side whose pieces all fall is listed by what shows it (the land, a twin's pieces, a town wall) or named
    (`why`), never dropped silently (side_listing.listing())."""

    def test_k2_a_twin_side_shows_its_twins_pieces_but_not_a_tree_rooms(self):
        rooms = {"a": room(0, 0), "t": room(0, 0)}               # two rooms on one cell: one line, one composition
        edges = [closed("a", "north"), closed("t", "north")]
        world, doc, result = pieces_of(rooms, edges, flat_ground())
        self.assertEqual(doc["sides"]["t:north|"].get("same_as"), "a:north|")
        self.assertTrue(result["pieces"]["a:north|"])
        self.assertEqual(result["held"], {"t:north|": "twin"})
        world["aloft"] = {"t"}
        up = sp.run(world, edges, doc, flat_ground())
        self.assertEqual(up["held"], {})
        self.assertEqual(up["why"].get("t:north|"), "aloft_unlaid")

    def test_k2_a_side_steep_land_closes_is_the_lands_where_a_face_shows_it_else_named(self):
        rooms, edges = border("FIELD", "", 2)
        steep = land(lambda X, Y: 10.0 + 10.0 * Y)                # a slope no piece stands on and no walker climbs
        world, doc, result = pieces_of(rooms, edges, steep)
        empty = sorted(k for k in result["geos"] if not result["pieces"][k])
        self.assertTrue(empty)
        self.assertEqual({result["why"].get(k) for k in empty}, {"foot_unlaid"})      # no cut face, and no foot rock stood (P1.8): named, not the land's
        self.assertFalse(set(empty) & set(result["land"]))
        with mock.patch.object(sp.sb, "face_shown", lambda g, ground: True):
            world, doc, result = pieces_of(rooms, edges, steep)
        self.assertTrue(set(empty) <= set(result["land"]))

    def test_k2_a_side_a_town_wall_empties_is_held_by_the_wall(self):
        rooms, edges = border("FIELD", "", 2)
        with mock.patch.object(sp, "walls_near", lambda walls, g: [((0.0, 0.0), (1.0, 0.0))]), \
                mock.patch.object(sp, "beside_walls", lambda ps, segs: ([], len(ps))), mock.patch.object(sp, "wall_spans", lambda g, segs: [(0.0, g.L)]):
            world, doc, result = pieces_of(rooms, edges, flat_ground())
        self.assertEqual(set(result["held"].values()), {"wall"})
        self.assertEqual(set(result["held"]), {k for k in result["geos"] if not result["pieces"][k]})

    def test_k2_a_closed_kit_wall_that_cannot_stand_clear_of_a_way_is_its_course(self):
        """FIX.799 E4 (the coordinator, 2026-12-03, 11314 N / 11315 S): a closed side with no exit gets a wall; no hold the room keeps."""
        rooms, edges = border("FIELD", "", 1)
        world = pw.make_world(rooms)
        world["plates"] = {}
        composed = sc.compose(world, edges)
        doc = {"sides": {k: dict(r, blocker=sp.sk.KIT, family="worked") for k, r in composed["sides"].items() if "entrance" not in r}, "runs": composed["runs"]}
        with mock.patch.object(sp.sk, "lay", lambda P, g, rec, ground, index=None, left=None, over=None, shared=None, apart=None, yielded=(): []):
            result = sp.run(world, edges, doc, flat_ground())
        self.assertNotIn("kit_in_way", set(result["why"].values()))
        laid = [k for k in doc["sides"] if k in result["geos"]]
        self.assertTrue(laid)
        for key in laid:
            self.assertEqual(result["sides"][key]["blocker"], sp.KIT_COURSE["worked"])
            self.assertTrue(result["pieces"][key], key)

    def test_k2_a_hand_side_is_the_lands_where_it_closes_else_named(self):
        rooms = {"h": room(0, 0)}
        edges = [dict(closed("h", "north"), coarse="hand:0.0.0")]
        world, doc, result = pieces_of(rooms, edges, flat_ground())      # S4b B7: a hand ridge that stands back is a fine side, laid with its own course
        self.assertEqual(result["why"], {})
        self.assertTrue(result["pieces"]["h:north|"])
        self.assertNotIn("h:north|", result["land"])
        world, doc, result = pieces_of(rooms, edges, land(lambda X, Y: 10.0 + 10.0 * Y))     # P1.8: a slope with no face: a ridge's foot rocks, or named
        self.assertNotIn("h:north|", result["land"])
        self.assertTrue(result["pieces"].get("h:north|") or result["why"].get("h:north|") == "foot_unlaid")
        world, doc, result = pieces_of(rooms, edges, land(lambda X, Y: 10.0 + 2.0 * np.clip(Y - 8.0, 0.0, None)))
        self.assertTrue(result["pieces"]["h:north|"])                        # the slope begins inside the band: rocks at its foot

    def test_b7_a_body_band_every_piece_of_which_fell_gets_its_own_course(self):
        rooms = {"f": room(0, 0)}
        edges = [dict(closed("f", "north"), coarse="forest:1")]
        with mock.patch.object(sp.sb, "lay", lambda *a, **k: []), mock.patch.object(sp, "close_side", lambda g, rng, main, ps, *a: (ps, 0.0)):      # the band's trees, thicket and bramble all dropped (the water over a river room's band)
            world, doc, result = pieces_of(rooms, edges, flat_ground())
        self.assertEqual(result["why"], {})
        self.assertTrue(result["pieces"]["f:north|"])
        self.assertEqual(result["counts"]["emptied_made_fine"], 1)


class StandsBack(unittest.TestCase):
    def test_b9_a_ridge_that_stands_back_lays_its_course_along_the_line_in_a_fine_band(self):
        """S4b B9: a body's side laid with its own fine course (the ridge stands back) lies in a fine course's band along its line, never strewn
        across the body's mass (the banks' fingers round the courtyard miniature 105509)."""
        rooms = {"r%d" % x: room(x, 0) for x in range(3)}
        edges = [dict(closed(r, "north"), coarse="ridge:1.1.0") for r in rooms]
        world, doc, result = pieces_of(rooms, edges, flat_ground())
        for e in edges:
            key, g = e["key"], result["geos"][e["key"]]
            self.assertTrue(result["pieces"][key], key)
            self.assertLessEqual(g.span(), sc.DEPTH[1] + 1e-6, key)
            for p in result["pieces"][key]:
                u, v = g.uv(p.x, p.y)
                self.assertTrue(g.lo - 1e-6 <= v <= g.hi + 1e-6 and -1e-6 <= u <= g.L + 1e-6, (key, p.kind, round(u, 2), round(v, 2), g.lo, g.hi))


if __name__ == "__main__":
    unittest.main()

class PortalFrames(unittest.TestCase):
    """The user (D5 answer 6, 2026-11-08): no bare door frame; a way into a space takes its place's front from its words."""

    def test_a_portal_lays_no_frame(self):
        self.assertNotIn("portal", sf.FRAMED)



class LowTops(unittest.TestCase):
    """FIX.441 (the user's FIX.71): a wall top's closed sides are a waist-high parapet, the green earth wall's a low crest, never a room-high kit
    wall. Faces as KitFace.of() writes them: `low` is the height."""

    def laid_tops(self, low):
        from tests import test_side_kits as tk
        rooms = [room(0, 0, "CITY", "Atop the city wall"), room(1, 0, "CITY", "Atop the city wall")]
        face = dict(tk.stone("stone", "dwarven"), low=low)
        edge = closed("r0", "north")
        edge["kit_a"] = face
        world = pw.make_world({"r%d" % i: r for i, r in enumerate(rooms)})
        world["plates"] = {}
        composed = sc.compose(world, [edge])
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        from bake.side_pieces import side_kits as sk
        sk.use({"edges": [], "kit_table": tk.KIT_TABLE})
        self.addCleanup(sk.use, {"edges": []})
        result = sp.verify(sp.run(world, [edge], doc, flat_ground()), world, [edge], doc, flat_ground())
        return [p for ps in result["pieces"].values() for p in ps]

    def test_a_wall_tops_sides_stand_under_two_and_no_room_high_wall(self):
        out = self.laid_tops(1.6)
        self.assertTrue(out)
        self.assertNotIn("kit_wall", {p.role for p in out})
        self.assertLess(max(p.h for p in out), 2.0)

    def test_an_earth_crest_stands_under_one_and_a_half(self):
        out = self.laid_tops(1.2)
        self.assertTrue(out)
        self.assertNotIn("kit_wall", {p.role for p in out})
        self.assertLess(max(p.h for p in out), 1.5)


class FallenFences(unittest.TestCase):
    """FEAT.318: a fence of a desolated room has panels down, yet its side stays closed."""

    def course(self, state, seed=3):
        g = sp.Geo("7:north|", (0.0, 0.0), (64.0, 0.0), (0.0, 1.0), -3.0, 3.0, {"amp": 0.0, "wave": 10.0, "swell": 40.0, "phase": 1.0}, 0.0, 64.0, True)
        with mock.patch.dict(sp.DESOLATION, {"7": (state, ())}, clear=True):
            return sp.lay_course(g, random.Random(seed), "fence", 0.0, 64.0)

    def test_a_ruined_rooms_fence_has_fallen_panels_and_stays_closed(self):
        for seed in range(5):
            ps = self.course("ruined", seed)
            self.assertIn("fence_fallen", {p.mesh for p in ps})
            widest = lambda made: gap_rule.widest(gap_rule.gaps(sp.blocking_spans(made), 0.0, 64.0))
            self.assertLessEqual(widest(ps), widest(self.course("kept", seed)) + 1e-9)      # no wider a gap than the standing fence left

    def test_a_kept_rooms_fence_has_none_fallen(self):
        self.assertNotIn("fence_fallen", {p.mesh for p in self.course("kept")})


class CrownCells(unittest.TestCase):
    """A cell an outer crown fills walls itself: the closed borders of the rooms round it that face it are held, laid with no stone."""

    @staticmethod
    def world():
        rooms = {"way": room(1, 0, "CITY"), "west": room(0, 1, "CITY"), "east": room(2, 1, "CITY"), "far": room(5, 5, "CITY"),
                 "in": room(10, 10, "CITY")}
        way = {"a": "way", "b": "in", "dir_a": "north", "dir_b": "south", "kind": "drawn", "key": "way:north|in:south", "passage": "into-space",
               "portal": {"space": "space:crowned", "face": "a"}, "closure_a": {"kind": "none"}, "closure_b": {"kind": "none"}}
        edges = [way, closed("west", "east"), closed("east", "west"), closed("far", "east"), closed("west", "north")]
        return rooms, edges

    def test_the_borders_facing_the_cell_are_held_and_the_others_laid(self):
        rooms, edges = self.world()
        world = pw.make_world(rooms)
        world["plates"] = {}
        with mock.patch("bake.side_pieces.crown_cells.crowned", return_value={"space:crowned": {}}):
            self.assertEqual(crown_cells.cells(world, edges), [(1.0, 1.0, 2.0, 2.0)])
            self.assertEqual(crown_cells.faced(world, edges), {"west:east|", "east:west|"})
            composed = sc.compose(world, edges)
            doc = {"sides": composed["sides"], "runs": composed["runs"]}
            result = sp.run(world, edges, doc, flat_ground())
        self.assertEqual({k: result["held"].get(k) for k in ("west:east|", "east:west|")}, {"west:east|": "crown", "east:west|": "crown"})
        self.assertFalse(result["pieces"].get("west:east|") or result["pieces"].get("east:west|"))
        self.assertTrue(result["pieces"].get("far:east|") or result["pieces"].get("west:north|"))

    def test_no_crown_holds_nothing(self):
        rooms, edges = self.world()
        world = pw.make_world(rooms)
        with mock.patch("bake.side_pieces.crown_cells.crowned", return_value={}):
            self.assertEqual(crown_cells.faced(world, edges), set())


class SidePlanCacheAndWords(unittest.TestCase):
    def test_sky_stamp_does_not_mutate_loaded_rooms(self):
        from bake.inputs import sky as room_sky
        mm = {1: {"name": "Field", "desc": "Grass.", "terrain": "FIELD", "server": "1", "exs": {}, "xf": {}}}
        stamped = room_sky.stamp(mm)
        self.assertNotIn("sky", mm[1])
        self.assertEqual(stamped[1]["sky"], room_sky.OPEN)

    def test_room_reading_load_isolates_copies_and_reloads_changed_map(self):
        import os
        import tempfile

        from bake.inputs import room_reading as rr
        from tests import test_ingest
        from tools import map_import
        with tempfile.TemporaryDirectory() as tmp:
            xml_path = os.path.join(tmp, "m.xml")
            with open(xml_path, "w", encoding="utf-8") as handle:
                handle.write(test_ingest.xml([(1, "9001", "First Name", (0, 0, 0), [("terrain", "FIELD")], [])]))
            seed = map_import.fresh_seed(xml_path)
            mm1 = rr.load(seed)
            mm1[1]["sky"] = "mutated"
            mm2 = rr.load(seed)
            self.assertNotIn("sky", mm2[1])
            self.assertEqual(mm2[1]["name"], "First Name")
            with open(xml_path, "w", encoding="utf-8") as handle:
                handle.write(test_ingest.xml([(1, "9001", "Second Longer Name", (0, 0, 0), [("terrain", "FIELD")], [])]))
            seed2 = map_import.fresh_seed(xml_path)
            mm3 = rr.load(seed2)
            self.assertEqual(mm3[1]["name"], "Second Longer Name")

    def test_skies_for_map_keys_on_seed_found_path_and_found_stamp(self):
        import json
        import os
        import tempfile

        from bake.inputs import sky as room_sky
        from tests import test_ingest
        from tools import map_import
        with tempfile.TemporaryDirectory() as tmp:
            m1_xml = os.path.join(tmp, "m1.xml")
            m2_xml = os.path.join(tmp, "m2.xml")
            f1 = os.path.join(tmp, "f1.json")
            f2 = os.path.join(tmp, "f2.json")
            with open(m1_xml, "w", encoding="utf-8") as handle:
                handle.write(test_ingest.xml([(1, "9001", "Field", (0, 0, 0), [("terrain", "FIELD")], [])]))
            with open(m2_xml, "w", encoding="utf-8") as handle:
                handle.write(test_ingest.xml([(1, "9001", "Hall", (0, 0, 0), [("terrain", "INDOORS")], [])]))
            m1 = map_import.fresh_seed(m1_xml)
            m2 = map_import.fresh_seed(m2_xml)
            with open(f1, "w", encoding="utf-8") as handle:
                json.dump({"spaces": {}, "facts": {"sky": {"mume:9001": room_sky.UNDERGROUND}}}, handle)
            with open(f2, "w", encoding="utf-8") as handle:
                json.dump({"spaces": {}, "facts": {"sky": {}}}, handle)
            self.assertEqual(room_sky.skies_for_map(m1, f1).of(1), room_sky.UNDERGROUND)
            self.assertEqual(room_sky.skies_for_map(m1, f2).of(1), room_sky.OPEN)
            self.assertEqual(room_sky.skies_for_map(m2, f2).of(1), room_sky.ROOFED)
            with open(f1, "w", encoding="utf-8") as handle:
                json.dump({"spaces": {}, "facts": {"sky": {"mume:9001": room_sky.ROOFED}}, "pad": "changed"}, handle)
            self.assertEqual(room_sky.skies_for_map(m1, f1).of(1), room_sky.ROOFED)

    def test_words_of_matches_cached_unpunctuated_and_comma_boundary_texts(self):
        rooms = {
            "a": room(0, 0, "FIELD", "A sheer cliff rises to the north. Boulders lie scattered."),
            "b": room(0, 1, "FIELD", "Thick brambles crowd the ground."),
            "c": room(1, 0, "FIELD", "Loose fallen"),
            "d": room(1, 1, "FIELD", "trees block the path."),
            "e": room(2, 0, "FIELD", "In the dale lies a hollow,"),
            "f": room(2, 1, "FIELD", "where cold winds blow."),
        }
        world = pw.make_world(rooms)
        world["plates"] = {}
        e1 = closed("a", "north", "b", "south")
        w1, s1 = sc.words_of(world, e1)
        self.assertIn("cliff_face", w1)
        self.assertIn("boulder_field", w1)
        self.assertIn("bramble", w1)
        self.assertEqual(sc.words_of(world, e1), (w1, s1))
        e2 = closed("c", "north", "d", "south")
        w2, _ = sc.words_of(world, e2)
        self.assertIn("deadfall", w2)
        e3 = closed("e", "north", "f", "south")
        w3, _ = sc.words_of(world, e3)
        self.assertIn("gully", w3)
