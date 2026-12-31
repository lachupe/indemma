"""bake/side_pieces/side_small.py (FEAT.210): a room of the world drawn smaller than its cell has its sides on its own rectangle, laid at its scale."""
# reads: world
import random
import types
import unittest
from unittest import mock

import numpy as np

from bake.coarse_plan import plan_world as pw
from bake.edges import edge_pieces
from bake.side_pieces import side_pieces as sp
from bake.side_pieces import hold_proofs
from bake.side_pieces import gap_rule
from bake.layout_py import overlay_check
from bake.shared import walk_opening
from bake.side_pieces import way_clear
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_kits as sk
from bake.side_pieces import side_small as sm
from bake.planes import building_size
from bake.side_pieces import side_water as sw
from tests import way_windows  # noqa: E402,F401  (FIX.793 S3: the fixtures state their windows)
from tests import test_side_kits as tk
from tests.old_bake_support import needs_bake  # noqa: E402


class Flat:
    """Land at height `z` everywhere, a slope `k` along x; no water, no cuts."""

    def __init__(self, z=10.0, k=0.0):
        self.z, self.k, self.cuts, self.closed, self.sheet = z, k, None, None, None

    def at(self, X, Y):
        return self.z + self.k * np.asarray(X, float) + 0.0 * np.asarray(Y, float)

    def water_at(self, X, Y):
        return np.full(np.shape(np.asarray(X, float)), np.nan)

    def cut_span(self, X, Y):
        none = np.full(np.shape(np.asarray(X, float)), np.nan)
        return none, none

    def cut_at(self, X, Y):
        return np.zeros(np.shape(np.asarray(X, float)), bool)


def side(length=8.0):
    course = sp.sc.run_course("a:north|", 1, 3.2)
    return sp.Geo("a:north|", (0.0, 0.0), (length, 0.0), (0.0, 1.0), -1.6, 1.6, course)



class Below(unittest.TestCase):
    def test_a_twin_half_a_storey_lower_does_not_hold_the_side(self):
        """MAPEDIT.985 (Moria 38203 north): a rest along a lower room's lone wall is its own, the twin's wall tops out under its floor."""
        rooms = {"hi": {"floor": 2.3}, "lo": {"floor": -1.7}, "near": {"floor": 1.3}, "same": {"floor": 2.1}}
        self.assertTrue(sm.below(rooms, {"a": "hi"}, {"a": "lo"}))
        self.assertTrue(sm.below(rooms, {"a": "hi"}, {"a": "near"}))      # B5 step 5: a floor 1.0 under is another floor (side_stand.FLOOR_AGREE), the twin's wall is not this room's
        self.assertFalse(sm.below(rooms, {"a": "hi"}, {"a": "same"}))     # within FLOOR_AGREE: one floor, the twin's wall serves
        self.assertFalse(sm.below(rooms, {"a": "lo"}, {"a": "hi"}))

class Rect(unittest.TestCase):
    def test_a_small_room_stands_on_its_own_rectangle_and_the_room_across_on_the_cell_line_gives_way(self):
        hut = pw.drawn_at({"x": 0, "y": 0, "z": 0}, [-0.25, -0.25, 0.5, 0.5, 0, 0.5])      # a hut in the middle of its cell
        field = {"x": 0, "y": 1, "z": 0}
        self.assertEqual(hut["rect"], (0.25, 0.25, 0.75, 0.75))
        e = {"a": "field", "b": "hut", "dir_a": "south", "dir_b": "north"}
        p, q = pw.stretch_of({"field": field, "hut": hut}, e)
        self.assertEqual((p, q), ((0.25, 0.75), (0.75, 0.75)))       # the hut's own side, not the cell's edge: the strip between is open ground

    def test_a_land_body_facing_a_small_room_stays_on_the_cell_line_at_full_size_and_a_built_course_does_not(self):
        hut = pw.drawn_at({"x": 0, "y": 0, "z": 0}, [-0.25, -0.25, 0.5, 0.5, 0, 0.5])
        rooms = {"wood": {"x": 0, "y": 1, "z": 0}, "hut": hut}
        for body in pw.LINE_BODIES:          # the user, 2026-11-11: a forest, a ridge... is the land's, on the cell's line
            e = {"a": "wood", "b": "hut", "dir_a": "south", "dir_b": "north", "coarse": body + ":0.1.0"}
            self.assertEqual(pw.stretch_of(rooms, e), ((0, 1), (1, 1)), body)
            self.assertEqual(sm.scale_of({"scales": {"hut": 0.5}}, e), 1.0, body)
        built = {"a": "wood", "b": "hut", "dir_a": "south", "dir_b": "north", "coarse": "ruin:0.1.0"}
        self.assertEqual(pw.stretch_of(rooms, built), ((0.25, 0.75), (0.75, 0.75)))     # a built run stands on the hut's own side
        self.assertEqual(sm.scale_of({"scales": {"hut": 0.5}}, built), 0.5)

    def test_a_table_without_the_scale_column_takes_the_square_root_of_the_area(self):
        self.assertAlmostEqual(sm.scales_of({"world": {"r": [0, 0, 1.0, 0.25, 0]}})["r"], 0.5)
        self.assertEqual(sm.scales_of({"world": {"r": [0, 0, 1.0, 1.0, 0]}}), {})


class Scaled(unittest.TestCase):
    def test_pieces_laid_in_room_units_shrink_onto_the_side_and_its_land(self):
        g, s = side(), 0.25
        ground = Flat(z=10.0, k=0.05)
        gv = sm.virtual(sp, g, s)
        self.assertAlmostEqual(gv.L, g.L / s)
        self.assertAlmostEqual(gv.lo, g.lo / s)
        land = sm.Scaled(ground, g, gv, s)
        ps = sp.lay_course(gv, random.Random(1), "hedgerow", 0.0, gv.L)
        ps, _ = sp.stand(land, ps)
        widest = max(p.h for p in ps)
        ps = sm.shrink(g, ps, s, land.z0)
        for p in ps:
            self.assertTrue(-0.5 <= p.u <= g.L + 0.5 and g.lo - 0.5 <= p.v <= g.hi + 0.5, "every piece on the real side's band")
            self.assertLessEqual(abs(p.z - float(ground.at(p.x, p.y))), p.h + 1e-6, "every piece stands on the real land")
        self.assertAlmostEqual(max(p.h for p in ps), widest * s)

    def test_a_kit_module_shrinks_alike_along_up_and_across(self):
        g, s = side(), 0.167
        gv = sm.virtual(sp, g, s)
        whole = [sk.piece(sp, gv, "kit:cavekit/template-wall", role, u, 0.0, 4.0, 4.1, gv.dir, 0, 1, 10.0, False, deep)
                 for role, u, deep in (("kit_wall", 2.0, sk.FACE_DEPTH), ("kit_lining", 6.0, 1.0), ("kit_door", 8.0, 0.7))]
        before = [(p.wr, p.h, p.deep) for p in whole]
        for p, was in zip(sm.shrink(g, whole, s, 10.0), before, strict=True):
            for now, full in zip((p.wr, p.h, p.deep), was, strict=True):
                self.assertAlmostEqual(now, full * s, msg=p.role)

    def test_a_gates_offset_across_shrinks_with_it(self):
        g, s = side(), 0.25
        gate = sk.piece(sp, sm.virtual(sp, g, s), "kit:dungeonkit/gate", "kit_door", 8.0, -1.25, 4.4, 4.4, 0.0, 0, 1, 10.0, True, 0.7)
        gate.moved = -1.0
        sm.shrink(g, [gate], s, 10.0)
        self.assertAlmostEqual(gate.moved, -s)
        self.assertAlmostEqual(gate.v, -1.25 * s)

    def test_a_side_over_a_drawn_floor_stands_on_the_land_that_holds_it(self):
        # B5, FIX.792: a small room's walls stand on the floor its plate is drawn at (117951's walls stood at the lower neighbour's 0, under its
        # 3.45): the planes hold the land at that floor, and the support surface (bake/side_pieces/support.py) is the land
        g, s = side(), 0.25
        ground = Flat(z=6.0, k=0.05)
        gv = sm.virtual(sp, g, s)
        land = sm.Scaled(ground, g, gv, s)
        ps = sp.lay_course(gv, random.Random(1), "hedgerow", 0.0, gv.L)
        ps, _ = sp.stand(land, ps)
        ps = sm.shrink(g, ps, s, land.z0)
        self.assertTrue(ps)
        for p in ps:
            self.assertLessEqual(abs(p.z - float(ground.at(p.x, p.y))), 0.3 * p.h + 0.1, "every piece stands on the land that holds the floor")

    def test_a_side_with_no_floor_stands_on_the_land_as_before(self):
        g, s = side(), 0.25
        ground = Flat(z=10.0, k=0.05)
        land = sm.Scaled(ground, g, sm.virtual(sp, g, s), s)
        self.assertAlmostEqual(land.z0, float(ground.at(*g.xy(g.L / 2.0, 0.0))))
        X, Y = np.array([1.0, 3.0]), np.array([0.0, 0.0])
        self.assertAlmostEqual(float(land.at(X, Y)[0]), land.z0 + (float(ground.at(*land.real(X, Y))[0]) - land.mid) / s)

    def test_lay_lays_one_course_on_the_support(self):
        # FIX.792: one course, on the support surface; no course per floor number (B5's two courses at a step stood over fallen land)
        world = {"rooms": {"a": {"floor": 2.0}, "b": {"floor": 3.5}}}
        got, real = [], sm.lay_at
        sm.lay_at = lambda P, w, e, g, rec, ground, near, counts, failures, models, left, gaps, over, yielded: (got.append(ground), ([types.SimpleNamespace()], "kind"))[1]
        try:
            out = sm.lay(sp, world, {"a": "a", "b": "b", "key": "a:east|b:west"}, None, {}, "support", [], {}, {})
            self.assertEqual((got, len(out[0]), out[1]), (["support"], 1, "kind"))
        finally:
            sm.lay_at = real

    def test_the_water_over_a_side_at_its_floor_is_as_deep_as_over_the_land_under_it(self):
        # B5, T9: the laying (out_of_water) and the check (in_water on the real land) read one depth: the floor does not turn dry land into water
        class Pond(Flat):
            def water_at(self, X, Y):
                return np.full(np.shape(np.asarray(X, float)), 10.5)       # a sheet at 10.5 over land at 10.0 (+ slope): wet where the land is under it

        g, s = side(), 0.25
        ground = Pond(z=10.0, k=0.1)
        gv = sm.virtual(sp, g, s)
        X, Y = np.array([0.0, 4.0, 7.0]), np.array([0.0, 0.0, 0.0])
        land = sm.Scaled(ground, g, gv, s)
        RX, RY = land.real(X, Y)
        depth_real = (ground.water_at(RX, RY) - ground.at(RX, RY)) / s
        np.testing.assert_allclose(land.water_at(X, Y) - land.at(X, Y), depth_real)
        np.testing.assert_array_equal(sw.in_water(land, X, Y), depth_real > sw.WATER_DEEP)

    def test_a_frames_water_room_and_pit_are_read_on_the_real_ground(self):
        # FEAT.210 step 2: a small room's side in a frame is laid on scaled land; the frame's water rooms and pits (Ground.closed) stay where they are
        g, s = side(), 0.25
        ground = Flat()
        ground.west, ground.north, ground.per = -1, 1, 4
        ground.closed = np.zeros((12, 12), np.uint8)
        ground.closed[:, 6:] = sp.sw.WATER                    # the east half of the box: a water room
        land = sm.Scaled(ground, g, sm.virtual(sp, g, s), s)
        X, Y = np.array([-12.0, 2.0, 6.0, 30.0]), np.array([0.5, 0.5, 0.5, 0.5])
        np.testing.assert_array_equal(sp.sw.closed_at(land, X, Y), sp.sw.closed_at(ground, *land.real(X, Y)))
        self.assertTrue(sp.sw.in_water(land, X, Y).any())

    def test_a_way_grows_with_the_side_and_keeps_its_place(self):
        g, s = side(), 0.5
        gv = sm.virtual(sp, g, s)
        w = sm.grown(g, gv, {"key": "x", "cx": 4.0, "cy": 0.0, "ax": 0.0, "ay": 1.0, "hw": 0.6, "hl": 2.0}, s)
        self.assertAlmostEqual(gv.uv(w["cx"], w["cy"])[0], gv.L / 2.0)
        self.assertAlmostEqual(w["hw"], 1.2)

    def test_an_entrance_row_is_in_the_small_rooms_own_units(self):
        world = {"rooms": {"hut": {"rect": (0.25, 0.25, 0.75, 0.75)}, "field": {"x": 0, "y": 1}}, "scales": {"hut": 0.5}}
        rows = sm.room_units(world, {"hut:north|field:south": [2.0, 1.2, "gate", "", {}]})
        self.assertEqual(rows["hut:north|field:south"][0], 4.0)         # 2 world units on a side half a cell wide: 4 of the hut's own
        self.assertEqual(rows["hut:north|field:south"][5], 2.0)         # the field's stays its own


class OwnStretch(unittest.TestCase):
    """FIX.666: a side's pieces stay on its own stretch. A composed record's lengths along its side (secondary stretches, joins) are a cell
    side's units, which the room-unit side of a small room is in (Fornost 3983 south's field fence ran 8 units past its 1.5-unit side)."""

    def laid(self, rec, s=0.091):
        g = side(sp.CELL * s)
        gv = sm.virtual(sp, g, s)
        ps = sp.lay_side(gv, random.Random(3), sm.in_units(sp, g, gv, rec, s))
        return g, sm.shrink(g, ps, s, 10.0)

    def test_a_small_rooms_secondary_stretch_is_laid_on_its_own_side(self):
        rec = {"blocker": "bramble", "secondary": [{"kind": "field_fence", "from": 2.66, "to": 8.07}], "joins": [{"corner": [0.0, 0.0], "kind": "field_fence", "units": 6.0}]}
        g, ps = self.laid(rec)
        self.assertTrue(ps)
        self.assertEqual(sm.in_units(sp, g, sm.virtual(sp, g, 0.091), rec, 0.091)["secondary"], rec["secondary"], "the record's lengths stay as composed")
        self.assertEqual(sp.past_stretch({g.key: ps}, {g.key: g}, {g.key: 0.091}), {})
        fence = [p.u for p in ps if p.kind == "field_fence"]
        self.assertTrue(fence and max(fence) < 8.07 / sp.CELL * g.L + 0.2, "the fence over its own part of the side, at the room's scale")

    def test_a_secondary_past_the_sides_end_is_cut_at_its_end(self):
        g = side(6.0)
        ps = sp.lay_side(g, random.Random(5), {"blocker": "hedgerow", "secondary": [{"kind": "field_fence", "from": 4.0, "to": 14.0}, {"kind": "bramble", "from": 9.0, "to": 13.0}]})
        self.assertTrue(ps)
        self.assertEqual(sp.past_stretch({g.key: ps}, {g.key: g}, {}), {})
        self.assertFalse([p for p in ps if p.kind == "bramble"], "a stretch wholly past the side lays nothing")

    def test_a_piece_past_its_stretch_is_named(self):
        g = side(4.0)
        far = sp.make(g, random.Random(1), "bramble", "core", 9.0, 1.0, 0.0)
        near = sp.make(g, random.Random(1), "bramble", "core", 3.9, 1.0, 0.0)
        self.assertEqual(list(sp.past_stretch({g.key: [near, far]}, {g.key: g}, {})), [g.key])
        self.assertEqual(sp.past_stretch({g.key: [near]}, {g.key: g}, {}), {})

    @needs_bake
    def test_the_shipped_sides_have_no_piece_past_their_stretch(self):
        import os
        from bake.tools import place_walls_census as census
        root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        path = os.path.join(os.environ.get("MUME_WORLD_FINE") or os.path.join(root, "data", "world"), "side_pieces.bin")
        if not os.path.exists(path):
            self.skipTest("no side_pieces.bin")
        head, _ = census.read_pieces(path)
        if "past_stretch" not in head:
            self.skipTest("a side_pieces.bin from before FIX.666 (no past_stretch in its header)")
        past = head["past_stretch"]
        self.assertEqual(past, {}, "%d sides with pieces past their own stretch (only falls, held at none): %s" % (len(past), sorted(past.items(), key=lambda kv: -kv[1])[:8]))


def twin_map(terrain, kit):
    """A field (f) under a field (n); two rooms drawn on one rectangle in f's cell, its north half (a map edit's miniature, two rooms stacked in one
    drawing): `a` with a way north into n, its twin `b` closed there (a house's kit wall, or the land's course)."""
    rooms = {"f": tk.room(0, 0), "n": tk.room(0, 1), "a": tk.room(0, 0, terrain), "b": tk.room(0, 0, terrain)}
    for r in ("a", "b"):
        pw.drawn_at(rooms[r], [-0.25, 0.0, 0.5, 0.5, 0, 0.5])
    way = {"a": "a", "b": "n", "dir_a": "north", "dir_b": "south", "kind": "drawn", "key": "a:north|n:south", "exit_a": True, "exit_b": True,
           "closure_a": {"kind": "none"}, "discovery": {"secret": False}}
    edges = [tk.closed("f", "north", "n", "south")]
    if kit:
        house = dict(tk.stone("building", "dwarven"), roofed=True)
        way.update(kit_a=house, kit_b=tk.stone(), side_kit="dwarven", way_kind="open", doorway={"piece": "gate", "file": "dungeonkit/gate", "family": "worked"})
        edges.append(tk.closed("b", "north", kit_a=house, side_kit="dwarven", outside_kit="dwarven"))
    else:
        edges.append(tk.closed("b", "north", closure_a={"kind": "none"}))
    world = pw.make_world(rooms)
    world["plates"], world["scales"] = {}, {"a": 0.5, "b": 0.5}
    return world, [way] + edges


class Ways(unittest.TestCase):
    """The rule: no piece of any side stands in a small room's way that is not a secret (T3), whoever's side it is: a room drawn on the same
    rectangle or line with its side closed there (a twin) leaves the way clear as the way's own room does."""

    def setUp(self):
        sk.use({"edges": [], "kit_table": tk.KIT_TABLE})

    def tearDown(self):
        sk.use({"edges": []})

    def test_no_piece_stands_in_a_small_rooms_way(self):
        ground = tk.ground_of(lambda X, Y: np.full(X.shape, 10.0))
        for terrain, kit in (("INDOORS", True), ("FIELD", False)):
            world, edges = twin_map(terrain, kit)
            composed = sc.compose(world, edges)
            doc = {"sides": composed["sides"], "runs": composed["runs"]}
            result = sp.verify(sp.run(world, edges, doc, ground), world, edges, doc, ground)
            self.assertTrue(result["pieces"].get("b:north|") or result["held"].get("b:north|") == "stretch", terrain)   # the twin's side is laid, or its line is the way's side's course (FIX.793 S4a: one course a stretch) ...
            by_key = {e["key"]: e for e in edges}
            small = {k: w for k, w in result["ways"].items() if sm.scale_of(world, by_key[k]) < sm.FULL}
            self.assertTrue(small, terrain)
            ps = [p for v in result["pieces"].values() for p in v if p.role not in sp.NONBLOCK_ROLES and p.lift <= 0]
            for key, w in small.items():
                hits = way_clear.corridor_hits(*[np.array([getattr(p, f) for p in ps]) for f in ("x", "y", "wr", "h", "z")], ground.at, w["cx"], w["cy"],
                                         w["ax"], w["ay"], w["hw"], w["hl"], way_clear.CLEAR_H * sm.scale_of(world, by_key[key]))     # as clear as a full room's, at its scale
                self.assertEqual(len(hits), 0, (terrain, key, sorted({ps[i].kind for i in hits})))     # ... and nothing of it in the way
            self.assertEqual(result["failures"]["T3"], [], terrain)

    def test_a_small_rooms_kit_wall_runs_corner_to_corner(self):
        # The rule (the 1638 bakery north of 1629, 2026-11-12): a kit side laid at a room's scale spans its whole side, a doorway's walls too;
        # the modules are laid on the room-unit side and shrunk, so they must tile that side end to end whatever its length.
        ground = tk.ground_of(lambda X, Y: np.full(X.shape, 10.0))
        for scale in (0.5, 0.6, 0.707, 0.9):
            world, edges = twin_map("INDOORS", True)
            world["scales"] = {"a": scale, "b": scale}
            composed = sc.compose(world, edges)
            doc = {"sides": composed["sides"], "runs": composed["runs"]}
            result = sp.run(world, edges, doc, ground)
            g = result["geos"]["a:north|n:south"]           # the twins' one line, laid once (FIX.793 S4a): by whichever key owns each stretch
            walls = [p for key in ("a:north|n:south", "b:north|") for p in result["pieces"].get(key, ()) if p.role == "kit_wall"]
            self.assertTrue(walls, scale)
            us = [g.uv(p.x, p.y)[0] for p in walls]
            reach = max(p.ar for p in walls) * 1.05
            self.assertLess(min(us) - reach, 0.05 * scale + 1e-6, scale)                    # from one corner ...
            self.assertGreater(max(us) + reach, g.L - 0.05 * scale - 1e-6, scale)            # ... to the other

    def test_a_way_crosses_a_side_only_on_its_line_and_stretch(self):
        g = side()
        across = {"cx": 4.0, "cy": 0.1, "ax": 0.0, "ay": 1.0, "hw": 0.6}
        self.assertTrue(sm.crosses(g, across))
        self.assertFalse(sm.crosses(g, dict(across, cy=2.0)))          # a way up to the side from beyond its band: another room's
        self.assertFalse(sm.crosses(g, dict(across, cx=12.0)))         # past its stretch
        self.assertFalse(sm.crosses(g, dict(across, ax=1.0, ay=0.0)))  # along it

    def test_a_lower_way_through_the_sides_own_doorway_clears_the_own_way_as_low(self):
        g = side()
        mine = [{"cx": 4.0, "cy": 0.0, "ax": 0.0, "ay": 1.0, "hw": 1.0, "u": 4.0}]
        twin = {"cx": 4.0, "cy": 0.1, "ax": 0.0, "ay": 1.0, "hw": 0.6}
        beside = dict(twin, cx=12.0, h=way_clear.LEAF_CLEAR_H)
        self.assertTrue(sm.on_own(g, twin, mine))
        self.assertTrue(sm.on_own(g, dict(twin, h=way_clear.LEAF_CLEAR_H), mine))
        self.assertEqual(sm.doorway_clear(g, mine, [twin, beside])[0]["h"], way_clear.CLEAR_H)
        self.assertEqual(sm.doorway_clear(g, mine, [dict(twin, h=way_clear.LEAF_CLEAR_H), beside])[0]["h"], way_clear.LEAF_CLEAR_H)

    def test_a_wider_way_through_the_sides_own_doorway_clears_the_own_way_as_wide(self):
        g = side()
        mine = [{"cx": 4.0, "cy": 0.0, "ax": 0.0, "ay": 1.0, "hw": 1.0, "u": 4.0}]
        road = {"cx": 4.5, "cy": 0.1, "ax": 0.0, "ay": 1.0, "hw": 3.0}
        beside = dict(road, cx=12.0)
        self.assertAlmostEqual(sm.doorway_clear(g, mine, [road, beside])[0]["hw"], 3.5)
        self.assertEqual(sm.doorway_clear(g, mine, [dict(road, cx=4.0, hw=0.5), beside])[0]["hw"], 1.0)



class LegendHouse(unittest.TestCase):
    """Decision 7 (batch D4b, MAPEDIT.907, decided by Fable 2026-11-26): a legend home's house that is a hobbit's hill or a model (the edge bake's
    `home.house` "model") is its own front with its door: the street room's face before it lays no wall and no doorway; the home's own face
    inside its frame keeps its wall, and a home with the town's kit house keeps the street's doorway."""

    EDGE = {"key": "street:south|home:north", "a": "street", "b": "home", "dir_a": "south", "kind": "drawn",
            "home": {"face": "b", "doorway": False, "house": "model"}}

    def face(self, k, home=None):
        from bake.side_pieces import side_portals as spo
        e = dict(self.EDGE, home=home if home is not None else self.EDGE["home"])
        return spo.one_face(e, k)

    def test_the_street_face_before_a_hill_house_is_the_houses(self):
        self.assertTrue(sm.legend_house_face(self.face("a")))
        self.assertTrue(sm.under_model(self.face("a"), {"blocker": sk.KIT, "entrance": {}}, {}))

    def test_the_homes_own_face_and_a_kit_house_keep_their_walls(self):
        self.assertFalse(sm.legend_house_face(self.face("b")))
        self.assertFalse(sm.under_model(self.face("a", {"face": "b", "doorway": False}), {"blocker": sk.KIT, "entrance": {}}, {}))
        self.assertFalse(sm.legend_house_face(self.EDGE))         # a way laid by its pair's key: both faces, never held whole

    def plot(self, row=(3.5, 5.5, 1, 1), k="a", plots=("home",), door="n200x270", floor=0.0, **more):
        from bake.side_pieces import side_portals as spo
        e = spo.one_face({**self.EDGE, "home": {"face": "b", "doorway": True}, **more}, k)
        return sm.plot_faces([e], self.table(row, plots, door, floor))[0]

    def table(self, row=(3.5, 5.5, 1, 1), plots=("home",), door="n200x270", floor=0.0):
        ground = [floor, floor, 0, 0, "open"]
        return {"plots": [{"rooms": list(plots), "design": "house-stone-kept-dunedain-3.2.2.1.0-s1-100x100-0.0.%s" % door}],
                "frames": {"space:town": {"rooms": {"street": [*row, *ground]}},
                           "space:home": {"kind": "legendhome", "entrance": "home", "front": {"room": "street", "dir": "south"},
                                          "rooms": {"home": [0, 0, 1, 1, 0.0, 0.0, 0, 0, "roofed"]}}}}

    def test_the_street_face_before_a_plot_home_is_the_houses(self):
        made = self.plot()
        self.assertEqual(made["home"]["house"], "plot")
        self.assertTrue(sm.legend_house_face(made))
        self.assertTrue(sm.under_model(made, {"blocker": sk.KIT, "entrance": {}}, {}))

    def test_a_home_on_no_plot_and_the_homes_own_face_keep_their_walls(self):
        self.assertFalse(sm.legend_house_face(self.plot(plots=("other",))))
        self.assertFalse(sm.legend_house_face(self.plot(k="b")))

    def test_a_covered_way_to_a_plot_home_keeps_its_wall(self):
        self.assertFalse(sm.legend_house_face(self.plot(discovery={"covered_a": True})))

    def test_a_plot_home_that_does_not_close_the_face_whole_leaves_its_wall(self):
        self.assertFalse(sm.legend_house_face(self.plot(row=(3, 5.5, 2, 1))))       # wider than the home
        self.assertFalse(sm.legend_house_face(self.plot(row=(3.25, 5.5, 1, 1), door="n200x270m400")))
        self.assertTrue(sm.legend_house_face(self.plot(row=(3.5, 5.5, 1, 0.5))))      # the depth away from the home does not count

    def test_a_half_face_is_the_homes_only_with_the_homes_door_at_its_way(self):
        self.assertFalse(sm.legend_house_face(self.plot(row=(3.5, 5.5, 0.5, 1))))
        self.assertTrue(sm.legend_house_face(self.plot(row=(3.5, 5.5, 0.5, 1), door="n200x270m400")))
        self.assertFalse(sm.legend_house_face(self.plot(row=(3.5, 5.5, 0.5, 1), door="n200x270p400")))
        self.assertFalse(sm.legend_house_face(self.plot(door="n200x270m400")))

    def test_a_plot_home_on_another_floor_or_with_its_door_elsewhere_leaves_the_wall(self):
        self.assertTrue(sm.legend_house_face(self.plot(floor=0.0)))
        self.assertFalse(sm.legend_house_face(self.plot(floor=1.0)))
        self.assertFalse(sm.legend_house_face(self.plot(door="e200x270")))

    def test_the_side_stage_marks_the_faces_of_plot_homes(self):
        import json
        import os
        import tempfile

        from bake.shared import world_io
        from bake.side_pieces import side_portals as spo
        from bake.sockets import gem_fronts

        class Reached(Exception):
            pass

        face = spo.one_face({**self.EDGE, "home": {"face": "b", "doorway": True}}, "a")
        stubs = {name: mock.MagicMock() for name in ("drawn_floors", "sk", "pw", "landform_field", "side_open", "way_records", "side_miniature",
                                                     "sc_city", "plan_of", "portals", "support", "rim")}
        stubs["pw"].load_world.return_value = {"rooms": {}}
        stubs["plan_of"].return_value = {"off": [], "sides": {}}
        stubs["side_miniature"].unbodied.return_value = [face]
        stubs["rim"].open_sides.side_effect = Reached
        with tempfile.TemporaryDirectory() as out_dir, mock.patch.multiple(sp, **stubs), mock.patch.object(world_io, "WorldFolder"), \
                mock.patch.object(world_io, "surface_of"), mock.patch.object(gem_fronts, "after_fit"), \
                mock.patch.object(sp.sc, "load_plates", return_value={}), \
                mock.patch.object(world_io, "parse_edges", return_value={**self.table(), "edges": []}):
            with open(os.path.join(out_dir, "heights.json"), "w", encoding="utf-8") as handle:
                json.dump({"rooms": {}}, handle)
            with self.assertRaises(Reached):
                sp.stage("map", out_dir, "overlays", None)
        self.assertEqual([e["home"].get("house") for e in stubs["rim"].open_sides.call_args.args[2]], ["plot"])


class ModelReach(unittest.TestCase):
    """Decision 9 (batch D4b, MAPEDIT.1144/1145, decided by Fable 2026-11-26), by spans (Fable's houses review, 2026-12-02): a building model's
    room's side is the model's (held "model") only where the model's DRAWN footprint, after its fit scale, closes the line (its spans within
    ACROSS, hold_proofs.holds_cover()); else the side is laid from its words, nothing over the model's spans."""

    SIZE = (7.9, 4.5, 7.39)      # a round house: held to a kit house's height, smaller than three rooms

    def world(self, rooms, paths):
        return {"rooms": {r: {"rect": rect} for r, rect in rooms.items()}, "model_paths": paths}

    def line(self, rect, side):
        from bake.side_pieces.side_pieces import Geo
        w, s, e, n = (v * 16.0 - 8.0 for v in rect)
        course = {"wave": 10.0, "swell": 20.0, "phase": 0.0, "amp": 0.0}
        ends = {"north": ((w, n), (e, n), (0.0, 1.0)), "south": ((w, s), (e, s), (0.0, -1.0)), "east": ((e, s), (e, n), (1.0, 0.0)),
                "west": ((w, s), (w, n), (-1.0, 0.0))}[side]
        return Geo("x", ends[0], ends[1], ends[2], -1.0, 1.0, course)

    def covered(self, boxes, rooms, room, side):
        from bake.side_pieces import hold_proofs
        g = self.line(rooms[room], side)
        return hold_proofs.holds_cover(sm.model_spans(boxes, {"a": room, "dir_a": side, "key": room + ":" + side + "|"}, g), g.L)

    def test_a_round_house_in_the_middle_of_its_rooms_leaves_the_far_side_to_its_words(self):
        rooms = {"hall": (0.0, 0.0, 1.0, 1.0), "store": (0.5, 1.0, 1.0, 2.0), "corral": (0.0, 1.0, 0.5, 2.0)}
        edges = [{"key": "hall:north|store:south", "a": "hall", "b": "store", "dir_a": "north", "dir_b": "south", "kind": "opening", "exit_a": True},
                 {"key": "corral:east|store:west", "a": "corral", "b": "store", "dir_a": "east", "dir_b": "west", "kind": "opening", "exit_a": True}]
        over = {r: "building" for r in rooms}
        with mock.patch.object(sm, "model_size", return_value=self.SIZE):
            boxes = sm.model_boxes(self.world(rooms, {r: "res://round.glb" for r in rooms}), over, edges)
        self.assertFalse(self.covered(boxes, rooms, "corral", "north"))
        east = self.line(rooms["corral"], "east")
        spans = sm.model_spans(boxes, {"a": "corral", "dir_a": "east", "key": "corral:east|"}, east)
        self.assertEqual(len(spans), 1)
        self.assertAlmostEqual(spans[0][0], 0.0)
        self.assertAlmostEqual(spans[0][1], 7.33, places=2)
        self.assertFalse(self.covered(boxes, rooms, "corral", "east"))
        north = {"a": "corral", "dir_a": "north", "key": "corral:north|"}
        unreached = set()
        self.assertFalse(sm.under_model(north, {"blocker": "palisade", "by": "place"}, over, reach={("corral", "north"): False}, unreached=unreached))
        self.assertEqual(unreached, {"corral:north|"})
        self.assertTrue(sm.under_model(north, {"blocker": "palisade", "by": "place"}, over))

    def test_rooms_no_way_joins_are_two_buildings_each_under_its_own_model(self):
        rooms = {"a": (0.0, 0.0, 1.0, 1.0), "b": (0.0, 1.0, 1.0, 2.0)}
        edges = [{"key": "a:north|b:south", "a": "a", "b": "b", "dir_a": "north", "dir_b": "south", "kind": "closed"}]
        with mock.patch.object(sm, "model_size", return_value=(8.0, 4.0, 8.0)):
            boxes = sm.model_boxes(self.world(rooms, {"a": "res://hut.glb", "b": "res://hut.glb"}), {"a": "building", "b": "building"}, edges)
        self.assertTrue(all(self.covered(boxes, rooms, r, s) for r in rooms for s in ("west", "north", "east", "south")))

    def test_a_model_a_hand_stands_on_one_room_is_drawn_over_that_room_alone(self):
        rooms = {"a": (0.0, 0.0, 1.0, 1.0), "b": (1.0, 0.0, 2.0, 1.0)}
        edges = [{"key": "a:east|b:west", "a": "a", "b": "b", "dir_a": "east", "dir_b": "west", "exit_a": True, "exit_b": True}]
        world = self.world(rooms, {"a": "res://hut.glb", "b": "res://hut.glb"})
        world["model_off"] = sm.model_off({"houses": [{"rooms": ["a", "b"], "house_stands": ["a"]}]})
        with mock.patch.object(sm, "model_size", return_value=(8.0, 4.0, 8.0)):
            boxes = sm.model_boxes(world, {"a": "building", "b": "building"}, edges)
        self.assertEqual(world["model_off"], frozenset({"b"}))
        self.assertEqual(boxes["a"], boxes["b"])
        self.assertAlmostEqual((boxes["a"][0] + boxes["a"][2]) / 2.0, 0.0)

    def test_the_footprint_is_held_to_a_kit_houses_height(self):
        w, s, e, n = sm.drawn_footprint([(0.0, 0.0, 1.0, 1.0)], (8.0, 8.35, 8.0))     # scale 1: 8 units in the middle of 16
        self.assertAlmostEqual(e - w, 8.0)

    def test_no_reach_constant_is_left(self):
        # the old decision 9 held a whole line where the footprint came within REACH of it; the span rule replaced it (one rule for every holder)
        self.assertFalse(hasattr(sm, "REACH") or hasattr(sm, "side_reached") or hasattr(sm, "model_reach"))


if __name__ == "__main__":
    unittest.main()


class UnderModel(unittest.TestCase):
    """A way-in model stands over the room drawn small at its place (side_small.model_rooms()): the model is the room's outside, so the room has no
    kit wall and no course of its own (the user, 2026-11-11: 4957's culvert into Under the Dike 4962, a model AND a walled miniature)."""

    EDGES = [{"key": "d:east|u:west", "a": "d", "b": "u", "dir_a": "east", "kind": "drawn",
              "portal": {"face": "a", "model": "res://m.glb", "entrance_model": "cottage", "space": "space:s"}},
             {"key": "f:east|h:west", "a": "f", "b": "h", "dir_a": "east", "kind": "drawn", "portal": {"face": "a", "space": "space:t"}},
             {"key": "c:east|w:west", "a": "c", "b": "w", "dir_a": "east", "kind": "drawn", "portal": {"face": "a", "model": "res://m.glb"}}]

    def test_the_small_room_behind_a_model_is_the_models(self):
        world = {"scales": {"u": 0.44, "h": 0.5}, "building_models": {"hut": "res://round_house.glb"}}   # w: a full room, an instance's
        self.assertEqual(sm.model_rooms(world, self.EDGES), {"u": "portal", "hut": "building"})

    def test_a_read_entrance_look_alone_holds_no_wall(self):
        """MAPEDIT.953 (the user, 2026-11-17, Outpost 97493: "walls are totally missing ... From the outside this is a flying roof"): only a
        hand's model file stands over a small room; a way's read `entrance_model` (a guardpost, a cottage's front) or the icon's own shape
        (MODEL_BUILT) holds nothing, so every side of the room without an exit keeps its kit wall."""
        edges = [{"key": "r:south|o:north", "a": "r", "b": "o", "dir_a": "south", "kind": "drawn",
                  "portal": {"face": "a", "entrance_model": "guardpost", "space": "space:outpost"}},
                 {"key": "s:south|p:north", "a": "s", "b": "p", "dir_a": "south", "kind": "drawn",
                  "portal": {"face": "a", "model": overlay_check.MODEL_BUILT, "entrance_model": "cottage"}}]
        over = sm.model_rooms({"scales": {"o": 0.4375, "p": 0.5}}, edges)
        self.assertEqual(over, {})
        for side in ("east", "south", "west"):
            self.assertFalse(sm.under_model({"a": "o", "dir_a": side}, {"blocker": sk.KIT}, over), side)

    def test_the_room_a_way_leads_into_is_never_across_that_way(self):
        """T3 after MAPEDIT.953 (package m1118a, 105508 north into the cottage 105510 drawn at scale 0.073): the sides of the small room a way
        leads into are walked into, not across; a neighbour's side across the way still counts, and the way's own rooms always do."""
        class Side:
            nx, ny, L = 0.0, 1.0, 1.2

            def uv(self, x, y):
                return x, y

        world = {"scales": {"cot": 0.073, "next": 0.073}}
        way = {"key": "yard:north|", "cx": 0.6, "cy": 0.0, "ax": 0.0, "ay": 1.0, "hw": 1.3, "to": "cot"}
        self.assertFalse(sm.in_way(world, {"key": "cot:north|", "a": "cot"}, way, Side()))
        self.assertTrue(sm.in_way(world, {"key": "next:north|", "a": "next"}, way, Side()))
        self.assertTrue(sm.in_way(world, {"key": "yard:west|", "a": "yard", "b": "cot"}, way, Side()))
        self.assertTrue(sm.in_way({}, {"key": "cot:north|", "a": "cot"}, way, Side()))       # a full room keeps out of every way

    def test_a_house_door_is_no_way_through_its_cellars_side(self):
        """B5 gaps (6169 under 6168, 9175 under 9174): a way of a room on another storey of the side's miniature (a house's door to the next
        room or out to the land) is none of the cellar's: not kept clear, no T3 against it, no twin gap; a way on the cellar's own storey,
        or the land's, still is."""
        storeys = {"cel": ("space:h", -1), "house": ("space:h", 0), "hall": ("space:h", 0), "cel2": ("space:h", -1)}
        world = {"mini_storeys": storeys, "rooms": {}}
        cellar = {"key": "cel:north|", "a": "cel"}
        out = {"key": "house:north|land:south", "cx": 0.0, "cy": 0.0, "ax": 0.0, "ay": 1.0, "hw": 1.3}
        inner = {"key": "house:north|hall:south", "cx": 0.0, "cy": 0.0, "ax": 0.0, "ay": 1.0, "hw": 1.3}
        own = {"key": "cel2:north|land:south", "cx": 0.0, "cy": 0.0, "ax": 0.0, "ay": 1.0, "hw": 1.3}
        for way in (out, inner):
            self.assertTrue(sm.way_unseen(world, cellar, way), way["key"])
            self.assertFalse(sm.in_way(world, cellar, way), way["key"])
            self.assertFalse(sm.same_place(world, cellar, way), way["key"])
        self.assertFalse(sm.way_unseen(world, cellar, own))
        self.assertTrue(sm.in_way(world, cellar, own))                                         # a full room keeps out of it
        self.assertFalse(sm.way_unseen(world, {"key": "house:east|", "a": "house"}, inner))     # the house's own storey sees it
        self.assertFalse(sm.way_unseen({}, cellar, out))                                       # no miniature storeys: every way counts

    def test_its_own_walls_and_courses_are_held_and_the_ways_face_and_the_room_across_stay(self):
        over = {"u": "portal"}
        self.assertTrue(sm.under_model({"a": "u", "dir_a": "north"}, {"blocker": sk.KIT}, over))
        self.assertTrue(sm.under_model({"a": "u", "dir_a": "west"}, {"blocker": sk.KIT, "entrance": {}}, over))    # its own face of the way
        self.assertTrue(sm.under_model({"a": "n", "b": "u", "kit_b": {"built": True}}, {"reason": "kit_client"}, over))
        self.assertFalse(sm.under_model({"a": "d", "b": "u", "kit_b": {"built": True}}, {"blocker": sk.KIT, "entrance": {}}, over))  # the model frames it
        self.assertFalse(sm.under_model({"a": "n", "b": "u"}, {"blocker": "hedgerow"}, over))
        self.assertFalse(sm.under_model({"a": "u"}, {"blocker": sk.KIT}, {}))

    def test_a_building_models_room_has_no_course_of_its_own_but_the_fence_its_words_name(self):
        over = {"hut": "building"}
        self.assertTrue(sm.under_model({"a": "hut", "b": "yard"}, {"blocker": "drystone_wall", "by": "place"}, over))
        self.assertTrue(sm.under_model({"a": "yard", "b": "hut"}, {"enclosure": {"kind": "fence"}, "entrance": {}}, over))   # its door is the model's
        self.assertFalse(sm.under_model({"a": "hut", "b": "yard"}, {"blocker": "fence", "by": "words"}, over))
        self.assertFalse(sm.under_model({"a": "yard", "b": "field"}, {"blocker": "drystone_wall", "by": "place"}, over))

    def test_a_building_models_kit_walls_are_laid_and_seen_from_inside_only(self):
        # MAPEDIT.971-975 (the user, 2026-11-17: "no walls in this room" inside a Dunland hut): the model is taken off inside, so its kit walls
        # and their doorways are laid, listed with the building's rooms; a fence is no kit wall and lists nothing
        over, inside = {"hut": "building", "hall": "building"}, {}
        for key, e, rec in (("hut:north|", {"a": "hut"}, {"blocker": sk.KIT}),
                            ("hut:west|yard:east", {"a": "hut", "b": "yard"}, {"blocker": sk.KIT, "entrance": {}}),
                            ("hall:east|hut:west", {"a": "hall", "b": "hut"}, {"reason": "kit_client"})):
            self.assertFalse(sm.under_model(dict(e, key=key), rec, over, inside, key), key)
        self.assertEqual(inside, {"hut:north|": ["hut"], "hut:west|yard:east": ["hut"], "hall:east|hut:west": ["hall", "hut"]})
        self.assertFalse(sm.under_model({"a": "hut", "b": "yard", "key": "k"}, {"blocker": "fence", "by": "words"}, over, inside, "k"))
        self.assertNotIn("k", inside)
        self.assertFalse(sm.under_model({"a": "u", "key": "u:north|"}, {"blocker": sk.KIT}, {}, inside))
        self.assertNotIn("u:north|", inside)

    def test_a_model_that_is_its_rooms_inside_takes_every_side_kit_walls_too(self):
        # ADR 0093 (house_inside, Durin's Tower 38004): the model is the room's inside, so no kit wall is laid to be seen from inside
        over = sm.model_rooms({"building_models": {"tower": "t.glb", "hut": "h.glb"}, "models_inside": ["tower", "ghost"]}, ())
        self.assertEqual(over, {"tower": "inside", "hut": "building"})      # a room with no model is no inside one
        inside = {}
        for e, rec in (({"a": "tower"}, {"blocker": sk.KIT}), ({"a": "tower", "b": "peak"}, {"blocker": sk.KIT, "entrance": {}}),
                       ({"a": "tower", "b": "peak"}, {"blocker": "fence", "by": "words"})):
            self.assertTrue(sm.under_model(dict(e, key="k"), rec, over, inside, "k"))
        self.assertEqual(inside, {})


class ShellRooms(unittest.TestCase):
    """FIX.1174 (the user, 2026-12-15: "the WALLS around the pony inn are the walls of the INNER ROOMS"; "the walls should not be drawn until
    you enter the miniature"): every room of a miniature drawn under its own model (the edge table's `shells`) is a building model's room, so its
    kit walls are laid and listed with every room of the miniature, seen only from inside it."""

    TABLE = {"schema": edge_pieces.SCHEMA, "edges": [], "houses": [{"rooms": ["hut"], "model": "h.glb"}],
             "shells": {"space:inn": {"model": "res://inn.glb", "rooms": ["door", "hall", "loft"]}}}

    def test_every_room_of_a_shelled_miniature_is_under_its_model(self):
        self.assertEqual(sm.table_over(self.TABLE), {"door": sm.SHELL, "hall": sm.SHELL, "loft": sm.SHELL})

    def test_its_kit_walls_are_laid_and_shown_from_all_its_rooms_alone(self):
        over, inside = sm.table_over(self.TABLE), {}
        for key, e, rec in (("door:north|hall:south", {"a": "door", "b": "hall"}, {"blocker": sk.KIT}),
                            ("street:north|door:south", {"a": "street", "b": "door"}, {"blocker": sk.KIT, "entrance": {}}),
                            ("hall:east|", {"a": "hall"}, {"blocker": sk.KIT}),
                            ("hall:west|yard:east", {"a": "hall", "b": "yard"}, {"blocker": "drystone_wall", "by": "place"}),
                            ("loft:north|", {"a": "loft"}, {"blocker": "thicket", "by": "land"})):
            self.assertFalse(sm.under_model(dict(e, key=key), rec, over, inside, key), key)
        whole = sm.whole_buildings(inside, sm.table_buildings(self.TABLE))
        self.assertEqual(set(whole), {"door:north|hall:south", "street:north|door:south", "hall:east|", "hall:west|yard:east", "loft:north|"})
        self.assertTrue(all(rooms == ["door", "hall", "loft"] for rooms in whole.values()), whole)

    def test_no_side_of_a_shelled_room_is_held_for_a_model_its_inside_never_shows(self):
        over = sm.table_over(self.TABLE)
        for e in ({"a": "hall"}, {"a": "loft", "b": "yard"}, {"a": "door", "b": "street"}):
            for rec in ({"blocker": "drystone_wall", "by": "words"}, {"blocker": "thicket", "by": "land"}, {"blocker": sk.KIT}):
                self.assertFalse(sm.under_model(e, rec, over), (e, rec))

    def test_an_exterior_wall_not_covered_by_the_shell_model_stays_visible_outside(self):
        shell = {"model": "res://tower.glb", "rooms": ["door", "hall", "loft"], "at": [0.5, 0.5], "fit": [32.0, 32.0],
                 "facing": 180.0, "model_height": 24.0, "model_shift": [4.0, 0.0]}
        box = sm.shell_footprint(shell, (1.0, 2.0, 1.0))
        for got, want in zip(box, (6.0, -8.0, 18.0, 4.0), strict=True):
            self.assertAlmostEqual(got, want, places=6)
        over = sm.model_rooms({"shells": {"space:tower": shell}},
                              [{"a": "door", "dir_a": "up", "b": "loft", "dir_b": "down"}])
        self.assertEqual(over, {"door": sm.SHELL, "hall": sm.SHELL, "loft": sm.SHELL_STOREY})
        inside, unreached = {}, set()
        rec = {"blocker": sk.KIT}
        uncovered = {"key": "street:north|hall:south", "a": "street", "dir_a": "north", "b": "hall", "dir_b": "south"}
        lone_ext = {"key": "hall:south|", "a": "hall", "dir_a": "south", "edge": "street:north|hall:south"}
        upper = {"key": "loft:north|", "a": "loft", "dir_a": "north"}
        covered = {"key": "gate:north|door:south", "a": "gate", "dir_a": "north", "b": "door", "dir_b": "south"}
        portal = {"key": "gate:north|door:south", "a": "gate", "dir_a": "north", "b": "door", "dir_b": "south", "portal": {"by": "front"}}
        interior = {"key": "door:west|hall:east", "a": "door", "dir_a": "west", "b": "hall", "dir_b": "east"}
        self.assertFalse(sm.under_model(uncovered, rec, over, inside, uncovered["key"], {("hall", "south"): False}, unreached))
        self.assertNotIn(uncovered["key"], inside)
        self.assertFalse(sm.under_model(lone_ext, rec, over, inside, lone_ext["key"], {("hall", "south"): False}, unreached))
        self.assertNotIn(lone_ext["key"], inside)
        self.assertIn(lone_ext["key"], unreached)
        self.assertFalse(sm.under_model(upper, rec, over, inside, upper["key"], {("loft", "north"): False}, unreached))
        self.assertIn(upper["key"], inside)
        self.assertFalse(sm.under_model(covered, rec, over, inside, covered["key"], {("door", "south"): True}, unreached))
        self.assertIn(covered["key"], inside)
        inside.clear()
        self.assertFalse(sm.under_model(portal, rec, over, inside, portal["key"], {("door", "south"): False}, unreached))
        self.assertIn(portal["key"], inside)
        self.assertFalse(sm.under_model(interior, rec, over, inside, interior["key"], {("door", "west"): False, ("hall", "east"): False}, unreached))
        self.assertIn(interior["key"], inside)

    def test_open_world_shell_kit_wall_stays_inside_only(self):
        over, inside = {"door": sm.SHELL, "hall": sm.SHELL}, {}
        uncovered = {"key": "road:north|hall:south", "a": "road", "dir_a": "north", "b": "hall", "dir_b": "south"}
        self.assertFalse(sm.under_model(uncovered, {"blocker": sk.KIT}, over, inside, uncovered["key"], {("hall", "south"): False}, open_world=True))
        self.assertIn(uncovered["key"], inside)
        inside.clear()
        self.assertFalse(sm.under_model(uncovered, {"blocker": "drystone_wall", "by": "words"}, over, inside, uncovered["key"], {("hall", "south"): False}, open_world=True))
        self.assertNotIn(uncovered["key"], inside)


class Shipped(unittest.TestCase):
    @needs_bake
    def test_no_piece_is_laid_for_a_room_a_model_stands_over(self):
        import gzip
        import json
        import os
        from bake.side_pieces import side_pieces_file
        root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        folder = os.environ.get("MUME_WORLD_FINE") or os.path.join(root, "data", "world")
        path, table = os.path.join(folder, "side_pieces.bin"), os.path.join(folder, "edges.json.gz")
        if not os.path.exists(path) or not os.path.exists(table):
            self.skipTest("no side_pieces.bin or edges.json.gz in " + folder)
        with gzip.open(table, "rt", encoding="utf-8") as handle:
            doc = json.load(handle)
        over = sm.table_over(doc)
        header, rec = side_pieces_file.read(path)
        drawn = {header["edges"][e] for e in set(rec["edge"].tolist())}
        drawn -= set(header.get("inside_only") or ())
        drawn -= set(header.get("model_unreached") or ())
        walled = sorted(k for k in drawn if (rooms := [h.split(":")[0] for h in k.split("|") if h]) and all(r in over for r in rooms))
        self.assertEqual(walled, [], "%d sides of rooms a way-in model stands over carry pieces: %s" % (len(walled), walled[:12]))


class InsideOnly(unittest.TestCase):

    def setUp(self):
        sk.use({"edges": [], "kit_table": tk.KIT_TABLE})

    def tearDown(self):
        sk.use({"edges": []})

    def test_a_building_rooms_closed_kit_side_is_laid_and_listed_inside_only(self):
        import json
        import struct
        ground = tk.ground_of(lambda X, Y: np.full(X.shape, 10.0))
        world, edges = twin_map("INDOORS", True)
        edges = [e for e in edges if e["key"] != "a:north|n:south"]
        world["over"] = {"b": "building"}
        composed = sc.compose(world, edges)
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        result = sp.run(world, edges, doc, ground)
        self.assertTrue(result["pieces"].get("b:north|"))
        self.assertNotEqual(result["held"].get("b:north|"), "model")
        self.assertEqual(result["inside"].get("b:north|"), ["b"])
        data = sp.encode(dict(result, model_unreached=["b:north|", "gone:north|"]))
        raw = __import__("compression.zstd").zstd.decompress(data[1:]) if data[:1] == b"Z" else __import__("zlib").decompress(data[1:])
        head = json.loads(raw[8:8 + struct.unpack("<I", raw[4:8])[0]])
        self.assertEqual(head["inside_only"].get("b:north|"), ["b"])
        self.assertEqual(head["model_unreached"], ["b:north|"])

    def test_the_header_names_the_ways_that_own_a_line_and_the_held_sides_that_offered_no_wall(self):
        import json
        import struct
        ground = tk.ground_of(lambda X, Y: np.full(X.shape, 10.0))
        world, edges = twin_map("INDOORS", True)
        composed = sc.compose(world, edges)
        result = sp.run(world, edges, {"sides": composed["sides"], "runs": composed["runs"]}, ground)
        drawn = next(key for key, ps in result["pieces"].items() if ps)
        data = sp.encode(dict(result, line_owners=[drawn, "gone:north|"], offered=["x:north|"], held={"x:north|": "stretch", "y:north|": "stretch", "z:north|": "gem"}))
        raw = __import__("compression.zstd").zstd.decompress(data[1:]) if data[:1] == b"Z" else __import__("zlib").decompress(data[1:])
        head = json.loads(raw[8:8 + struct.unpack("<I", raw[4:8])[0]])
        self.assertEqual((head["line_owners"], head["unoffered"]), ([drawn], ["y:north|"]))

    def test_inside_only_lists_only_sides_with_pieces(self):
        from bake.side_pieces import side_frames as sf
        parts = [("", 0, {"inside": {"k:north|": ["k"], "gone:north|": ["gone"]}, "pieces": {"k:north|": [1]}})]
        self.assertEqual(sf.inside_only(parts), {"k:north|": ["k"]})

    def test_a_kit_wall_is_listed_with_its_whole_buildings_rooms(self):
        inside = {"w:west|": ["w"], "e:east|": ["e"], "up:north|": ["up"], "hut:north|": ["hut"], "w:east|e:west": ["e", "w"]}
        houses = [{"rooms": ["e", "up", "w"], "model": "h.glb"}, {"rooms": ["hut"], "model": "t.glb"}]
        whole = sm.whole_buildings(inside, sm.building_of(houses))
        for key in ("w:west|", "e:east|", "up:north|", "w:east|e:west"):
            self.assertEqual(whole[key], ["e", "up", "w"], key)
        self.assertEqual(whole["hut:north|"], ["hut"])


class MouthFace(unittest.TestCase):
    """E21 rule 2: a mouth's own way's face is held over the mouth's footprint only; its line past the footprint keeps its stones."""

    def test_only_the_mouths_own_face_is_found(self):
        laid = {("5", "n"): {(1, 1)}}
        self.assertEqual(sm.mouth_face({"key": "5:north|"}, laid), {(1, 1)})
        self.assertIsNone(sm.mouth_face({"key": "5:north|6:south"}, laid), "a way between two rooms on the land is not a mouth's face")
        self.assertIsNone(sm.mouth_face({"key": "5:east|"}, laid))
        self.assertIsNone(sm.mouth_face({"key": "5:north|"}, {}))

    def test_the_spans_in_the_footprint_are_the_middle_only(self):
        from bake.shared.grid import CELL_UNITS, FINE
        g = side(16.0)              # x 0..16 at y 0
        west, north = 0, 0
        # the footprint: fine points of the line from x = 5 to x = 11 (the mouth 6 units wide on a 16 unit side)
        points = set()
        for x in np.arange(5.0, 11.0, 0.05):
            points.add((int(np.floor((north + 0.5 - 0.0 / CELL_UNITS) * FINE)), int(np.floor((x / CELL_UNITS - west + 0.5) * FINE))))
        spans = sm.mouth_spans(g, points, west, north)
        self.assertEqual(len(spans), 1)
        a, b = spans[0]
        self.assertTrue(3.5 <= a <= 6.5 and 9.5 <= b <= 12.5, spans)
        self.assertGreaterEqual(g.L - (b - a), gap_rule.GAP_MOST, "past the footprint the side keeps its line")
        self.assertEqual(sm.mouth_spans(g, set(), west, north), [])


class KnobMouth(unittest.TestCase):
    def test_the_rock_takes_its_own_width_and_the_rest_of_the_line_is_coursed(self):
        ground = types.SimpleNamespace(west=0, north=0)
        g, knobs = side(16.0), {("7", "n"): sm.KNOB}
        e, rec = {"key": "7:north|", "kind": "drawn"}, {"enclosure": {"kind": "rock"}, "entrance": {}}
        spans = sm.face_spans(e, rec, {}, ground, lambda: g, gap_rule.GAP_MOST, knobs)
        (a, b), = spans
        self.assertAlmostEqual(b - a, sm.knob_width())
        self.assertAlmostEqual((a + b) / 2.0, g.L / 2.0)
        self.assertGreater(a, gap_rule.GAP_MOST)
        self.assertGreater(g.L - b, gap_rule.GAP_MOST)
        self.assertGreater(b - a, walk_opening.CLEAR_WAY)

    def test_a_side_no_wider_than_the_rock_and_other_rocks_stay_held(self):
        ground = types.SimpleNamespace(west=0, north=0)
        rec = {"enclosure": {"kind": "rock"}}
        for length, word in ((sm.knob_width() + 1.0, sm.KNOB), (16.0, "water_rock")):
            self.assertIsNone(sm.face_spans({"key": "7:north|"}, rec, {}, ground, lambda n=length: side(n), gap_rule.GAP_MOST, {("7", "n"): word}))

    def test_a_side_whose_line_another_course_keeps_stays_held(self):
        ground = types.SimpleNamespace(west=0, north=0)
        rec = {"enclosure": {"kind": "rock"}}
        e, knobs = {"key": "7:north|"}, {("7", "n"): sm.KNOB}
        self.assertIsNone(sm.face_spans(e, rec, {}, ground, lambda: side(16.0), gap_rule.GAP_MOST, knobs, lambda other: True))

    def test_a_course_keeps_the_line_where_the_two_cannot_give_way(self):
        def edge(key, x0, x1):
            return {"key": key, "a": key.split(":")[0], "dir_a": "north", "stretch": [[x0, 1], [x1, 1]]}
        rooms = {"7": {"z": 0}, "8": {"z": 0}, "9": {"z": -1}}
        mine, level, below = edge("7:north|", 0, 1), edge("8:south|", 0, 1), edge("9:south|", 0, 1)
        for other, together, kept in ((level, True, False), (level, False, True), (below, True, True), (edge("7:south|", 0, 1), False, False),
                                      (edge("8:south|", 1, 2), False, False)):
            self.assertEqual(sm.line_kept(rooms, sm.course_lines(rooms, [other]), mine, lambda a, b, t=together: t), kept, other["key"])


class MouthHold(unittest.TestCase):
    """FIX.799: a side held "mouth" is proven by the spans the mouth's land stands on (side_small.mouth_hold(), T4 holds_cover()), never on
    three marks alone; a way's own face drawn as the knob is held "knob" (the rock is the way); the rest of a half-covered line is coursed."""

    @staticmethod
    def footprint(x0, x1):
        from bake.shared.grid import CELL_UNITS, FINE
        return {(int(np.floor(0.5 * FINE)), int(np.floor((x / CELL_UNITS + 0.5) * FINE))) for x in np.arange(x0, x1, 0.05)}

    def test_a_knob_face_names_the_rock(self):
        ground = type("G", (), {"west": 0, "north": 0})()
        self.assertIsNone(sm.mouth_hold({"key": "7:north|"}, {}, {("7", "n")}, None, ground, lambda: side(16.0)))

    def test_a_closed_side_is_held_by_the_spans_its_mouth_covers(self):
        ground = type("G", (), {"west": 0, "north": 0})()
        g = side(16.0)
        whole = {("8", "e"): self.footprint(-1.0, 17.0)}
        spans, length = sm.mouth_hold({"key": "9:north|", "kind": "closed"}, whole, set(), ((0.0, 0.0), (16.0, 0.0)), ground, lambda: g)
        self.assertEqual(length, g.L)
        self.assertTrue(hold_proofs.holds_cover(spans, length))                   # the land covers the line: held
        part = {("8", "e"): self.footprint(2.0, 13.0)}      # the three marks (4, 8, 12) in it, 2 and 3 units of the line past it
        spans, length = sm.mouth_hold({"key": "9:north|", "kind": "closed"}, part, set(), ((0.0, 0.0), (16.0, 0.0)), ground, lambda: g)
        self.assertFalse(hold_proofs.holds_cover(spans, length))                  # 4 units open past it: the side's course is laid there
        self.assertTrue(spans and spans[0][0] > 1.0 and spans[-1][1] <= 14.0, spans)      # on the land's fine grid (2 units)

    def test_a_mouth_hold_is_a_span_hold(self):
        self.assertIn("mouth", hold_proofs.SPAN_HOLDERS)
        self.assertNotIn(sm.KNOB, hold_proofs.SPAN_HOLDERS)


class Front(unittest.TestCase):
    """FIX.663 (the coordinator's pick, 2026-11-27): a miniature's front (its Portal looks "window") opens at the full room's door width, not at
    the miniature's scale; its own wall still stands either side (FRONT_MOST); any other way into a room drawn smaller keeps its scale."""

    def setUp(self):
        sk.use({"edges": [], "kit_table": tk.KIT_TABLE})

    def tearDown(self):
        sk.use({"edges": []})

    @staticmethod
    def edge(look):
        e = {"a": "m", "b": "n", "dir_a": "north", "dir_b": "south", "kind": "drawn", "key": "m:north|n:south", "exit_a": True, "exit_b": True,
             "closure_a": {"kind": "none"}, "closure_b": {"kind": "none"}, "discovery": {"secret": False}, "way_kind": "portal", "passage": "into-space"}
        return dict(e, portal={"look": look}) if look else e

    def test_the_fronts_width_is_the_full_rooms_at_most_part_of_the_side(self):
        world = {"scales": {"m": 1 / 3}}
        self.assertAlmostEqual(sm.front_width(world, self.edge("window"), 2.4, 8.0) / 3, 2.4, places=1)     # as wide in the world as the street's door
        self.assertEqual(sm.front_width(world, self.edge("door"), 2.4, 8.0), 2.4)                          # a miniature's other way: its own scale
        self.assertEqual(sm.front_width(world, self.edge(None), 2.4, 8.0), 2.4)
        self.assertEqual(sm.front_width(world, dict(self.edge("window"), door={"leaf": "kit"}), 2.4, 8.0), 2.4)   # a door keeps its leaf's width
        self.assertEqual(sm.front_width({"scales": {}}, self.edge("window"), 2.4, 8.0), 2.4)               # two full rooms
        short = sm.front_width(world, self.edge("window"), 2.4, 2.0)                                       # a short side keeps wall either side
        self.assertLessEqual(short / 3, sm.FRONT_MOST * 2.0 + 1e-6)
        self.assertEqual(sm.front_width({"scales": {"m": 1 / 3, "n": 0.5}}, self.edge("window"), 2.4, 8.0), round(2.4 * 0.5 * 3, 2))  # the larger face's

    def way_out(self, minis, look="door", **more):
        rooms = {"f": tk.room(0, 0, "CITY"), "n": tk.room(0, 1, "CITY"), "m": tk.room(0, 0, "CITY")}
        pw.drawn_at(rooms["m"], [-0.5, -0.5, 1.0, 1.0, 0, 1 / 3])
        rooms["m"]["text"], rooms["n"]["text"] = more.pop("text", ""), ""
        way = dict(self.edge(look), **more)
        edges = [way, tk.closed("f", "north", "n", "south"), tk.closed("m", "east")]
        world = pw.make_world(rooms)
        world["plates"], world["scales"], world["mini_rooms"] = {}, {"m": 1 / 3}, minis
        composed = sc.compose(world, edges)
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        result = sp.verify(sp.run(world, edges, doc, tk.ground_of(lambda X, Y: np.full(X.shape, 10.0))), world, edges, doc, tk.ground_of(lambda X, Y: np.full(X.shape, 10.0)))
        return composed["sides"], result

    def test_an_open_way_out_of_a_miniature_has_nothing_built_or_planted_beside_it(self):
        key = "m:north|n:south"
        for look in ("door", "window"):
            sides, result = self.way_out({"m": "space:m"}, look)
            self.assertFalse(sc.is_land(sides[key]["enclosure"]["kind"]))
            self.assertFalse(result["pieces"].get(key), look)
            self.assertFalse([f for f in result["failures"]["T8"] if f[0] == key])
            self.assertTrue(result["pieces"].get("m:east|"), "the miniature's closed side keeps its course")
            self.assertFalse(sides["m:east|"].get("joins"), "no end of a course that is not there")

    def test_every_other_way_keeps_its_course(self):
        key = "m:north|n:south"
        door = {"door": {"leaf": "plank", "material": "timber"}, "way_kind": "door"}
        for why, minis, more in (("within one miniature", {"m": "space:m", "n": "space:m"}, {}), ("no miniature", {}, {}), ("a door", {"m": "space:m"}, door),
                                 ("a secret", {"m": "space:m"}, {"discovery": {"secret": True}})):
            _, result = self.way_out(minis, **more)
            self.assertTrue(result["pieces"].get(key), why)

    def test_the_lands_own_shape_stays_beside_the_way(self):
        self.assertTrue(all(sc.is_land(k) for k in ("cliff_face", "steep_hillside", "bank", "shore", "boulder_field")))
        self.assertFalse(any(sc.is_land(k) for k in sc.BUILT + ("building_back", "forest_edge", "bramble", "palisade", "field_fence", "broken_wall")))

    def test_nothing_closes_the_fronts_opening(self):
        def laid(look):
            rooms = {"f": tk.room(0, 0, "CITY"), "n": tk.room(0, 1, "CITY"), "m": tk.room(0, 0, "CITY")}
            pw.drawn_at(rooms["m"], [-0.5, -0.5, 1.0, 1.0, 0, 1 / 3])
            edges = [self.edge(look), tk.closed("f", "north", "n", "south")]
            world = pw.make_world(rooms)
            world["plates"], world["scales"] = {}, {"m": 1 / 3}
            composed = sc.compose(world, edges)
            doc = {"sides": composed["sides"], "runs": composed["runs"]}
            result = sp.run(world, edges, doc, tk.ground_of(lambda X, Y: np.full(X.shape, 10.0)))
            ps = [p for p in result["pieces"].get("m:north|n:south") or () if p.role not in sp.NONBLOCK_ROLES]
            self.assertTrue(ps, look)                                       # the miniature's wall stands either side
            return min(abs(p.x) - p.wr for p in ps)                         # the opening's half width about the side's middle
        self.assertGreaterEqual(laid("window"), 1.1)                        # a street door's 2.4 units, give or take a piece's edge
        self.assertLess(laid(None), 0.8)                                    # another way into it: the miniature's own
