"""C1-C5 of the borders design (§10) on synthetic chains: rules any correct map satisfies; no room, id or count of the real map.

    python3 -m unittest tests.test_coarse_bodies
"""
import itertools
import os
import tempfile
import time
import types
import unittest
import unittest.mock

import numpy as np

from bake import world_bake
from bake.coarse_plan import coarse_bodies as cb
from bake.coarse_plan import plan_world as pw
from bake.inputs import side_words
from bake.shared import beside as beside_step
from bake.shared import pool_size
from bake.surface import ridge_lips as rl
from bake.surface import surface_window as sw
from bake.surface.surface_cuts import make_area


def room(x, y, terrain="HILLS", floor=10.0, z=0, **more):
    return dict({"x": x, "y": y, "z": z, "terrain": terrain, "region": "r", "floor": floor, "text": ""}, **more)


def row(n, y=0, x0=0, **kw):
    return {"r%d_%d" % (x0 + i, y): room(x0 + i, y, **kw) for i in range(n)}


def closed(rooms, side, b=None):
    out = []
    for rid, r in rooms.items():
        e = {"a": rid, "dir_a": side, "kind": "closed", "key": "%s:%s|" % (rid, side)}
        out.append(e)
    return out


def run(rooms, edges, **world_kw):
    world = pw.make_world(rooms, **world_kw)
    return world, cb.plan(world, edges)


def all_closed_edges(result, edges):
    return {e["key"] for e in edges if e["kind"] == "closed"}


class BesideTheStamp(unittest.TestCase):
    """world_bake.fine_field_stage() plans the coarse bodies beside the stamp: the surface is handed the hand's ridges and then the plan's, as in order."""

    def ridges(self, plan):
        beside = beside_step.Beside(lambda line: None)
        self.addCleanup(beside.stop)
        ctx = types.SimpleNamespace(args=types.SimpleNamespace(map="map", out="out"), beside=beside, _edges_table={"edges": [1]})
        land_extras, floors = {"ridges": [{"id": "hand"}], "lakes": ["mere"]}, {"1": 2.0}
        with unittest.mock.patch.object(world_bake.coarse_bodies, "coarse_plan", plan), \
                unittest.mock.patch.object(world_bake.step_pieces, "kinds_digest", return_value="kinds"), unittest.mock.patch.object(world_bake, "log"):
            world_bake.coarse_beside(ctx, floors)
            floors["1"], land_extras["lakes"] = 9.0, []
            return land_extras, world_bake.coarse_ridges(ctx, land_extras)

    def test_the_surface_gets_the_hands_ridges_then_the_plans(self):
        def plan(map_path, table, floors, overlays, out, digest):
            return [{"id": "front", "of": [map_path, table(), floors, out, digest]}], "the report"
        given, got = self.ridges(plan)
        self.assertEqual(got, {"ridges": [{"id": "hand"}, {"id": "front", "of": ["map", {"edges": [1]}, {"1": 2.0}, "out", "kinds"]}], "lakes": []})
        self.assertEqual(given["ridges"], [{"id": "hand"}])

    def test_a_plan_that_fails_stops_the_step_by_its_name(self):
        def plan(*_words):
            raise ValueError("no row of the edge table")
        with self.assertRaisesRegex(RuntimeError, "coarse_bodies, beside the step, failed: (.|\n)*no row of the edge table"):
            self.ridges(plan)

    def test_the_stamp_and_the_plan_run_at_once_and_the_surface_gets_both(self):
        with tempfile.TemporaryDirectory() as folder:
            stamping, planned = (os.path.join(folder, name) for name in ("stamping", "planned"))

            def waits_for(path):
                until = time.monotonic() + 20
                while not os.path.exists(path):
                    self.assertLess(time.monotonic(), until, "the stamp and the plan ran one after the other")
                    time.sleep(0.01)

            def plan(*_words):
                waits_for(stamping)
                open(planned, "w").close()
                return [{"id": "front"}], "the report"

            def stamp(*words, **_more):
                open(stamping, "w").close()
                waits_for(planned)
                self.assertEqual(words[-1]["land_extras"]["ridges"], [{"id": "hand"}])
                return "fine", {}, [], {"rooms": 0}, {"fixed": {}}, {"specs": [], "deathtraps": set(), "coarse": None}

            def surface(solved, *_words, **_more):
                handed.append(solved["land_extras"]["ridges"])
                return {"fine": "the surface"}
            handed, name = [], unittest.mock.patch.object
            step = beside_step.Beside(lambda line: None)
            self.addCleanup(step.stop)
            ctx = unittest.mock.MagicMock(beside=step, in_spaces=set(), height={"1": 2.0}, height_report={"story": {}}, _edges_table={"edges": [], "houses": {}},
                                          solve={"house_rooms": set(), "beds": {}, "flows": []}, heights={"height_curve": [[0.0, 1.0]]}, spaces_source={},
                                          story={"statement_edges": [], "unions": [], "needs": {}}, rooms={}, spaces={}, started=0.0)
            ctx.args.out, ctx.args.map = folder, "map"
            stubs = {"read_land_extras": lambda: {"ridges": [{"id": "hand"}], "lakes": []}, "hand_open_sides": lambda _map: ([], []), "fine_stage": stamp, "surface_stage": surface,
                     "surface_entrances": lambda _spaces: [], "land_cells": lambda _spaces: [], "land_kept": lambda _source: {}, "overlay_ids": lambda *_words: {},
                     "story_finish": lambda *_words: {"summary": {}}, "log": lambda _line: None}
            with unittest.mock.patch.multiple(world_bake, **stubs), name(world_bake.coarse_bodies, "coarse_plan", plan), name(world_bake.step_pieces, "kinds_digest", return_value="kinds"), \
                    name(world_bake.side_hand, "sea_cliffs", return_value=[]), name(world_bake.landform_field, "load", return_value={}), \
                    name(world_bake.landform_field, "canyon_inputs", return_value={}), name(world_bake.arda_cache, "room_cells", return_value=[]), \
                    name(world_bake.water_falls, "bake_water_falls", return_value=[]), name(world_bake.aloft_tree, "found_aloft", return_value=[]), \
                    name(world_bake.aloft_deck, "settle", return_value={}), name(pool_size, "fits", return_value=True):
                world_bake.fine_field_stage(ctx)
            self.assertEqual(handed, [[{"id": "hand"}, {"id": "front"}]])
            self.assertEqual(ctx.fine, "the surface")


class Coarse(unittest.TestCase):
    def test_c1_covered(self):
        """Every closed edge of a chain is marked: closed by a body, or handed on with a reason (never left bare)."""
        shapes = {}
        shapes["front"] = (row(12), closed(row(12), "north"))
        stair = {}
        for i in range(6):
            stair["s%d" % i] = room(i, i // 2)
        stair_edges = closed(stair, "north") + closed(stair, "east")
        shapes["stair"] = (stair, stair_edges)
        for name, (rooms, edges) in shapes.items():
            world, result = run(rooms, edges)
            for e in edges:
                self.assertTrue(e["key"] in result["coarse"] or e["key"] in result["handed"], name + " " + e["key"])
            cb.apply_marks(edges, result)
            for e in edges:
                self.assertIn("coarse", e)

    def test_front_gets_one_body(self):
        rooms = row(12)
        world, result = run(rooms, closed(rooms, "north"))
        self.assertEqual(len({v for v in result["coarse"].values()}), 1)
        self.assertIn(result["bodies"][0]["kind"], ("ridge", "escarpment"))

    def test_forest_by_terrain(self):
        rooms = row(8, terrain="FOREST")
        world, result = run(rooms, closed(rooms, "north"))
        self.assertEqual(result["bodies"][0]["kind"], "forest")
        self.assertTrue(result["masses"])
        for x, y, z, kind, d, keep, region, body in result["masses"]:
            self.assertTrue(cb.is_free(world, (x, y)))
            self.assertLessEqual(d, cb.REACH_MOST)

    def test_short_chain_left_to_fine(self):
        rooms = row(2)
        world, result = run(rooms, closed(rooms, "north"))
        self.assertFalse(result["coarse"])
        self.assertEqual(set(result["handed"].values()), {"short chain"})

    def test_a_short_chain_in_hill_country_is_the_fine_pass(self):
        rooms = row(2)
        world = pw.make_world(rooms)
        world["hill"] = set(rooms)
        result = cb.plan(world, closed(rooms, "north"))
        self.assertFalse(result["coarse"])          # a coarse hill there lifted the land, the mountain relief grew crags on it, rooms stood ringed (pkg9)

    def test_t_junction_splits(self):
        rooms = row(6)
        edges = closed(rooms, "north") + [{"a": "r3_0", "dir_a": "east", "kind": "closed", "key": "r3_0:east|r4_0:west", "b": "r4_0"}]
        world = pw.make_world(rooms)
        chains = pw.chains_of(pw.segments(world, edges))
        self.assertGreaterEqual(len(chains), 2)

    def test_c2_off_the_ways(self):
        """A body's land records start only from rooms whose closed side it serves, and masses stop at a room, road or water (never on a cell with a room)."""
        rooms = row(8, terrain="FOREST")
        rooms["road"] = room(3, 2, terrain="ROAD")
        world, result = run(rooms, closed({k: v for k, v in rooms.items() if k != "road"}, "north"))
        for m in result["masses"]:
            self.assertNotEqual((m[0], m[1]), (3, 2))
        # the reach beyond a room stops at it
        self.assertTrue(all(m[4] <= 1 for m in result["masses"] if m[0] == 3))

    def test_c3_floors_kept(self):
        """The records never change a room's floor: a ridge's crest is above its rooms, a ravine's trench is a depth, neither moves a plate."""
        rooms = row(8, floor=7.0)
        world, result = run(rooms, closed(rooms, "north"))
        for rec in result["ridges"]:
            if "crest" in rec:
                self.assertGreater(rec["crest"], 7.0)
            self.assertTrue(all(r in rooms for r in rec["rooms"]))
        self.assertEqual({r["floor"] for r in rooms.values()}, {7.0})

    def test_c4_fits_every_room(self):
        """A body serves a room only with land behind it; a room with a mapped room right across is handed on, never bare."""
        rooms = row(8)
        rooms["wall"] = room(3, 1)
        world, result = run(rooms, closed({k: v for k, v in rooms.items() if k != "wall"}, "north"))
        self.assertIn("r3_0:north|", result["handed"])
        self.assertNotIn("r3_0:north|", result["coarse"])
        self.assertTrue(all(k in result["coarse"] or k in result["handed"] for k in ("r%d_0:north|" % i for i in range(8))))

    def test_c5_landmarks_win(self):
        rooms = row(10)
        lm = [{"id": "L", "rooms": ["r5_0"], "kind": "settlement", "agrees": ()}]
        world, result = run(rooms, closed(rooms, "north"), landmarks=lm)
        for i in (4, 5, 6):
            self.assertNotIn("r%d_0:north|" % i, result["coarse"])
            self.assertEqual(result["handed"]["r%d_0:north|" % i], "landmark")
        world, result = run(rooms, closed(rooms, "north"), landmarks=[dict(lm[0], agrees=("ridge", "escarpment"))])
        self.assertIn("r5_0:north|", result["coarse"])

    def test_d15_three_d_gap(self):
        """Between two mapped rooms at very different heights the drop closes the side: no body, whatever the gap; level rooms with a gap get one."""
        for drop, expect_body in ((0.0, True), (pw.DROP_CLOSES + 4, False)):
            rooms = {}
            edges = []
            for i in range(6):
                rooms["lo%d" % i] = room(i, 0, floor=10.0)
                rooms["up%d" % i] = room(i, 1, floor=10.0 + drop)
                edges.append({"a": "lo%d" % i, "b": "up%d" % i, "dir_a": "north", "kind": "closed", "key": "lo%d:north|up%d:south" % (i, i)})
            world, result = run(rooms, edges)
            self.assertEqual(bool(result["coarse"]), expect_body, drop)
            if not expect_body:
                self.assertEqual(set(result["handed"].values()), {"drop"})
                self.assertFalse(result["ridges"])

    def test_d15_gap_least(self):
        """Wide plates (city rooms) leave under GAP_LEAST between them: handed on."""
        rooms = {}
        edges = []
        for i in range(6):
            rooms["a%d" % i] = room(i, 0, terrain="HILLS", floor=1.0, **{})
            rooms["b%d" % i] = room(i, 1, terrain="HILLS", floor=1.0)
            edges.append({"a": "a%d" % i, "b": "b%d" % i, "dir_a": "north", "kind": "closed", "key": "a%d:north|b%d:south" % (i, i)})
        saved = dict(pw.PLATE_HALF)
        pw.PLATE_HALF["HILLS"] = 7.0
        try:
            world, result = run(rooms, edges)
        finally:
            pw.PLATE_HALF.clear()
            pw.PLATE_HALF.update(saved)
        self.assertFalse(result["coarse"])

    def test_band_vote(self):
        """ForestBand's rule: no band cell on a room, none past the block's reach, none with a voting room nearer than its seed."""
        rooms = {"f": room(0, 0, terrain="FOREST", region="w"), "fld": room(3, 0, terrain="FIELD", region="w")}
        world = pw.make_world(rooms, filler={"w": {"band": 5, "seeds": ["FOREST", "BRUSH"]}})
        cells = cb.band_cells(world)
        self.assertNotIn((0, 0), cells)
        self.assertTrue(all(c["d"] <= 5 for c in cells.values()))
        self.assertNotIn((4, 0), cells)     # a field room 3 away is nearer than the seed's 4
        self.assertIn((-4, 0), cells)

    def test_report_names_kinds(self):
        rooms = row(9, terrain="FOREST")
        world, result = run(rooms, closed(rooms, "north"))
        self.assertIn("forest", cb.report_text(result))


class Faults(unittest.TestCase):
    """The first full bake's faults as rules: a crest follows its run, no land body on a water bank, a ravine never under the water."""

    def climbing(self, n=12):
        rooms = {}
        for i in range(n):
            rooms["c%d" % i] = room(i, 0, floor=10.0 + 5.0 * i)
        return rooms

    def test_crest_follows_the_run(self):
        rooms = self.climbing()
        world, result = run(rooms, closed(rooms, "north"))
        recs = [r for r in result["ridges"] if "crests" in r]
        self.assertTrue(recs)
        for rec in recs:
            for rid, crest in rec["crests"].items():
                rise = crest - rooms[rid]["floor"]
                self.assertGreaterEqual(rise, cb.RAISE[0] - 0.11)
                self.assertLessEqual(rise, cb.RAISE[1] + 0.11)
            self.assertGreater(len(set(rec["crests"].values())), 1)

    def test_crest_rise_wanders(self):
        rooms = row(30, floor=20.0)
        world, result = run(rooms, closed(rooms, "north"))
        for rec in result["ridges"]:
            rises = [c - 20.0 for c in rec["crests"].values()]
            if len(rises) >= 6:
                self.assertGreater(max(rises) - min(rises), 0.5)

    def test_no_land_body_by_water(self):
        rooms = row(10, floor=10.0)
        rooms["w"] = room(4, 1, terrain="WATER", floor=0.0)
        world, result = run(rooms, closed({k: v for k, v in rooms.items() if k != "w"}, "north"))
        for rec in result["ridges"]:
            self.assertNotIn("r4_0", rec["rooms"])
        self.assertTrue(any(v == "water bank" for v in result["handed"].values()))
        for e in closed({k: v for k, v in rooms.items() if k != "w"}, "north"):
            self.assertTrue(e["key"] in result["coarse"] or e["key"] in result["handed"])

    def test_no_body_over_water_across_a_mapped_side(self):
        rooms = {"a": room(0, 0, floor=30.0), "w": room(0, 1, terrain="WATER", floor=0.0)}
        rooms.update({"a%d" % i: room(i, 0, floor=30.0) for i in range(1, 6)})
        edges = closed(rooms.copy() if False else {k: v for k, v in rooms.items() if k != "w"}, "north")
        for e in edges:
            if e["a"] == "a":
                e["b"] = "w"
        world, result = run(rooms, edges)
        self.assertNotIn(edges[0]["key"], result["coarse"])

    def test_chooser_never_yields_ravine(self):
        """A ravine-worded chain in rock is no coarse body: it is the canyon body's (FEAT.227)."""
        rooms = row(8, terrain="MOUNTAINS", floor=30.0, text="A deep ravine lies to the north.")
        edges = closed(rooms, "north")
        world = pw.make_world(rooms)
        result = cb.plan(world, edges)
        self.assertNotIn("ravine", {r["kind"] for r in result["chains"]})
        self.assertFalse([b for b in result["bodies"] if b["kind"] == "ravine"])
        self.assertIn(cb.RAVINE_PARKED, result["handed"].values())
        for ch in result["chains"]:
            if ch["kind"] == "none" and ch["why"] == cb.RAVINE_PARKED:
                return
        self.fail("no chain was parked as a ravine")


class BothHedge(unittest.TestCase):
    """The user, 2026-11-11 (Tharbad 11214 west): where both faces of a side say hedge, it is a hedge, even in a chain a town's rooms give a wall."""

    def side(self, text_a, text_b, closures=("", "")):
        rooms = {"a": room(0, 0, terrain="ROAD", text=text_a), "b": room(-1, 0, terrain="FOREST", text=text_b)}
        edge = {"a": "a", "b": "b", "dir_a": "west", "dir_b": "east", "kind": "closed", "key": "a:west|b:east",
                "closure_a": {"kind": closures[0]}, "closure_b": {"kind": closures[1]}}
        world = pw.make_world(rooms)
        seg = pw.segments(world, [edge])[0]
        return world, seg, cb.read_behind(world, [seg])

    def fit(self, *args, **kw):
        world, seg, behind = self.side(*args, **kw)
        return cb.fit_edge(world, seg, "town_wall", behind, {})

    def test_both_say_hedge_beats_town_wall(self):
        self.assertEqual(self.fit("A thick hedge grows to the west.", "A hedgerow stands to the east.")[0], False)
        self.assertEqual(self.fit("Walls climb high.", "A hedgerow to the east.", closures=("hedge", "")), (False, "both rooms name a hedge"))
        self.assertEqual(self.fit("Walls climb high.", "A hedgerow stands to the east.", closures=("hedge", "hedge")), (False, "both rooms name a hedge"))

    def test_one_says_hedge_is_unchanged(self):
        self.assertEqual(self.fit("Walls climb high.", "A hedgerow stands to the east."), (True, ""))
        self.assertEqual(self.fit("Plain.", "Plain.", closures=("hedge", "stone")), (True, ""))
        self.assertEqual(self.fit("Plain.", "Plain.", closures=("hedge", "hedge")), (True, ""))      # a closure kind alone is the terrain's default look


class LongFronts(unittest.TestCase):
    """FEAT.67 r2 (the user, 2026-11-05): a long closed front on open land is a big body, never a line of boulders: a forest line where forest is near,
    a cliff line at the edge of the mapped area, otherwise a ridge. A ridge stands clearly over the ground near it."""

    def front(self, n=12, terrain="FIELD", extra=None):
        rooms = row(n, terrain=terrain, floor=10.0)
        rooms.update(extra or {})
        edges = closed({k: v for k, v in rooms.items() if k.startswith("r") and v["y"] == 0}, "north")
        return run(rooms, edges)[1]

    def kinds(self, result):
        return {c["kind"] for c in result["chains"]}

    def test_a_long_open_front_gets_a_body(self):
        res = self.front()
        self.assertEqual(self.kinds(res), {"escarpment"})                  # nothing behind it for many cells: the edge of the map, a cliff line
        self.assertTrue(res["bodies"])

    def test_a_short_front_stays_fine(self):
        self.assertEqual(self.kinds(self.front(n=cb.LONG_FRONT - 2)), {"none"})

    def test_an_interior_front_is_a_ridge(self):
        far = {k: v for k, v in row(12, y=4, x0=0, terrain="FIELD").items()}      # mapped rooms beyond the front, inside the void test's reach
        res = self.front(extra={"f" + k: v for k, v in far.items()})
        self.assertEqual(self.kinds(res), {"ridge"})

    def test_a_wood_near_makes_a_forest_line(self):
        res = self.front(extra={"wood": room(5, 3, terrain="FOREST")})
        self.assertEqual(self.kinds(res), {"forest"})

    def test_an_edge_cliff_has_a_real_face(self):
        res = self.front()
        recs = [r for r in res["ridges"] if r.get("edge")]
        self.assertTrue(recs)
        for r in recs:
            for rid, crest in r["crests"].items():
                self.assertGreaterEqual(crest - 10.0, cb.EDGE_RISE[0] - 0.1)
                self.assertLessEqual(crest - 10.0, cb.RAISE[1] + 0.1)

    def test_a_hill_at_the_edge_is_the_border_rising_from_the_side(self):
        """The user, 2026-11-07 (5345): the hills are the zone's border, raised and close, not a backdrop behind a flat strip of grass."""
        res = self.front(terrain="HILLS")
        recs = [r for r in res["ridges"] if r.get("border")]
        self.assertTrue(recs)
        for r in recs:
            self.assertEqual(r["crest_at"], cb.EDGE_HILL_CREST_AT)
            for rid, crest in r["crests"].items():
                self.assertGreaterEqual(crest - 10.0, cb.EDGE_HILL_RISE - 0.1)
                x0, _, x1, _ = r["avoid"][rid][0]
                self.assertAlmostEqual(x1 - x0, 1.0 + 2 * cb.TOE_SKIRT)     # its own cell only: the rise starts at the side

    def test_neighbouring_border_strips_share_their_crest(self):
        res = self.front(terrain="HILLS")
        recs = [r for r in res["ridges"] if r.get("border")]
        self.assertTrue(recs)
        for r in recs:
            rooms = [rid for rid in sorted(r["rooms"], key=lambda k: int(k[1:].split("_")[0]))]
            for a, b in itertools.pairwise(rooms):
                self.assertEqual(r["across"][a][0], r["crests"][b])
                self.assertEqual(r["across"][b][1], r["crests"][a])
            self.assertEqual(r["across"][rooms[0]][1], r["crests"][rooms[0]])
            self.assertEqual(r["across"][rooms[-1]][0], r["crests"][rooms[-1]])

    def test_a_land_body_is_the_border_its_toe_on_the_sides_line(self):
        """The user, 2026-11-11 (5343): the land body that owns a closed side IS its border: its toe stands on the side's line (the front room's own
        cell, no skirt of grass), so no course stands before it; the rooms around keep their full skirt."""
        for terrain in ("HILLS", "FIELD"):
            res = self.front(terrain=terrain, extra={"other": room(3, 3, terrain="FIELD")})
            recs = [r for r in res["ridges"] if r["coarse"] in ("ridge", "escarpment")]
            self.assertTrue(recs)
            for r in recs:
                for rid in r["rooms"]:
                    own = r["avoid"][rid][0]
                    self.assertAlmostEqual(own[2] - own[0], 1.0 + 2 * cb.TOE_SKIRT)
                    self.assertEqual(cb.TOE_SKIRT, 0.0)
                    widths = {round(a[2] - a[0], 3) for a in r["avoid"][rid]}
                    self.assertIn(round(1.0 + 2 * cb.SKIRT, 3), widths)       # the room that is not the body's keeps its skirt

    def test_exit_into_a_mapped_room_does_not_push_the_border_back(self):
        from bake.surface.surface_features import ridge_areas
        rooms = row(10, y=0, terrain="HILLS", floor=10.0)
        south = {"s%d" % i: room(i, -1, terrain="FIELD", floor=10.0) for i in range(10)}
        rooms.update(south)
        edges = closed({k: v for k, v in rooms.items() if k.startswith("r")}, "north")
        edges += [{"a": "s%d" % i, "b": "r%d_0" % i, "dir_a": "north", "dir_b": "south", "kind": "open", "exit_a": True, "exit_b": True,
                   "key": "s%d:north|r%d_0:south" % (i, i)} for i in range(10)]
        world, res = run(rooms, edges)
        recs = [r for r in res["ridges"] if r.get("border")]
        self.assertTrue(recs)
        plates = {rid: {"ci": 16.0 + r["x"] * 8.0, "cj": 96.0 - r["y"] * 8.0, "f": 10.0} for rid, r in rooms.items()}
        areas = ridge_areas(recs, plates)
        B = np.full((128, 128), 10.0)
        w, t = sw.raster_areas(types.SimpleNamespace(areas=areas), (0, 128, 0, 128), list(range(len(areas))), B)
        field = np.where(w > 0, t, B)
        col = int(plates["r5_0"]["ci"])
        self.assertLessEqual(float(field[96 - 4, col]), 10.5)
        self.assertGreater(float(field[96 - 8, col]), 12.0)
        for dy in (1, 2, 3, 4):
            line = field[96 - dy * 8, 24:88]
            self.assertLessEqual(float(np.abs(np.diff(line)).max()), 1.0)

    def _has_flat_plate_beside_riser(self, band, riser=1.0, min_pts=5):
        for line in band:
            n = len(line)
            i = 0
            while i < n:
                j = i + 1
                while j < n and abs(line[j] - line[i]) < 1e-6:
                    j += 1
                if j - i >= min_pts and ((i > 0 and abs(line[i] - line[i - 1]) > riser) or (j < n and abs(line[j] - line[j - 1]) > riser)):
                    return True
                i = j
        return False

    def test_unmapped_edge_and_plain_ridges_share_crests_without_flat_plates(self):
        from bake.surface.surface_features import ridge_areas
        far = {"f%d" % i: room(i, 6, terrain="FIELD", floor=10.0) for i in range(12)}
        cases = (
            ("FIELD", {}, "", "edge"),
            ("HILLS", far, "", "plain_ridge"),
            ("FIELD", far, "Sheer cliff walls rise north.", "plain_escarpment"),
        )
        for terrain, extra, text, label in cases:
            rooms = row(12, y=0, terrain=terrain, floor=10.0, text=text)
            edges = closed(rooms, "north")
            rooms.update(extra)
            _world, res = run(rooms, edges)
            recs = [r for r in res["ridges"] if "lengths" in r]
            self.assertTrue(recs, label)
            plates = {rid: {"ci": 16.0 + r["x"] * 8.0, "cj": 96.0 - r["y"] * 8.0, "f": 10.0} for rid, r in rooms.items()}
            areas = ridge_areas(recs, plates)
            B = np.full((128, 128), 10.0)
            w, t = sw.raster_areas(types.SimpleNamespace(areas=areas), (0, 128, 0, 128), list(range(len(areas))), B)
            field = np.where(w > 0, t, B)
            band = field[96 - 40:96 - 4, 24:104]
            self.assertFalse(self._has_flat_plate_beside_riser(band), label)
            for dy in (1, 2, 3, 4):
                line = field[96 - dy * 8, 24:104]
                self.assertLessEqual(float(np.abs(np.diff(line)).max()), 1.0, label)
            for rec in recs:
                self.assertIn("across", rec, label)

    def test_exit_clearance_stays_when_next_cell_is_empty_or_another_storey(self):
        rooms = {
            "me": room(0, 0, z=0),
            "south": room(0, -1, z=0),
            "upper_east": room(1, -1, z=1),
        }
        world = pw.make_world(rooms)
        world["exits"] = {("south", "north"), ("south", "west"), ("south", "east")}
        avoid, _ = cb.clear_of(world, "me", 5.0)
        self.assertIn((-3.0, -2.0, 0, 0.0), avoid)
        self.assertIn((0, -2.0, 3.0, 0.0), avoid)
        self.assertNotIn((-1.0, -1, 1.0, 2.0), avoid)


class Words(unittest.TestCase):
    """A side's words: the sentences that name its direction, and those about every side at once; cliff words choose the cliff over the trees."""

    def test_a_sentence_about_every_side_reaches_each_side(self):
        text = "The river meanders. You see huge cliff walls on either side of you. The river leaves east."
        for side in ("north", "south", "west"):
            self.assertIn("cliff walls", side_words.side_sentences(text, side))
            self.assertNotIn("leaves", side_words.side_sentences(text, side))
        self.assertIn("hills", side_words.side_sentences("Low hills rise all around.", "north"))
        self.assertEqual(side_words.side_sentences("A path runs on.", "north"), "")

    def test_a_fronted_clause_gives_each_side_only_its_own_words(self):
        text = "To the north a cobbled road leads on and to the south tall hazel hedges bar the way."
        self.assertIn("cobbled road", side_words.side_sentences(text, "north"))
        self.assertNotIn("hazel", side_words.side_sentences(text, "north"))
        self.assertIn("hazel hedges", side_words.side_sentences(text, "south"))
        self.assertNotIn("cobbled", side_words.side_sentences(text, "south"))

    def test_words_about_two_sides_at_once_stay_whole_for_both(self):
        text = "A thick hedge runs to the east and west."
        for side in ("east", "west"):
            self.assertIn("thick hedge", side_words.side_sentences(text, side))
        text = "The path turns to the west and to the north here."
        for side in ("west", "north"):
            self.assertEqual(side_words.side_sentences(text, side), "the path turns to the west and to the north here.")

    def test_a_piece_about_the_same_thing_is_not_split_off(self):
        text = "Just west of the pillar the hedge runs above the gap and to the east it slopes downward."
        for side in ("west", "east"):
            self.assertIn("hedge runs above the gap", side_words.side_sentences(text, side))
        text = "To the north a road passes by and to the south the plains continue."
        self.assertNotIn("plains", side_words.side_sentences(text, "north"))

    def test_cliff_words_choose_an_escarpment_over_the_trees(self):
        rooms = row(4, terrain="FOREST", text="Huge cliff walls on either side of you lead up to the mass of trees above.")
        res = run(rooms, closed(rooms, "north"))[1]
        self.assertEqual({c["kind"] for c in res["chains"]}, {"escarpment"})

    def test_a_heading_raises_no_land(self):
        said = "As the river continues %s, the sandy banks turn into rocky cliffs."
        kinds = {}
        for word in ("to the north", "northward", "northwards"):
            rooms = row(4, terrain="FOREST", text=said % word)
            kinds[word] = {c["kind"] for c in run(rooms, closed(rooms, "north"))[1]["chains"]}
        rooms = row(4, terrain="FOREST")
        plain = {c["kind"] for c in run(rooms, closed(rooms, "north"))[1]["chains"]}
        self.assertEqual(kinds["to the north"], {"escarpment"})
        self.assertEqual((kinds["northward"], kinds["northwards"]), (plain, plain))
        self.assertIn("rocky cliffs", side_words.side_sentences(said % "northward", "north"))

    def test_what_stands_to_a_heading_raises_land(self):
        for said in ("The mountain walls rise in sheer cliffs %s.", "The mountains rise in rocky cliffs %s."):
            rooms = row(4, terrain="FOREST", text=said % "northwards")
            self.assertEqual({c["kind"] for c in run(rooms, closed(rooms, "north"))[1]["chains"]}, {"escarpment"}, said)

    def test_ravine_words_with_a_cliff_stay_the_ravines(self):
        rooms = row(4, terrain="HILLS", text="Sheer cliffs on either side of the gorge.")
        res = run(rooms, closed(rooms, "north"))[1]
        self.assertNotIn("escarpment", {c["kind"] for c in res["chains"]})

    def test_the_cap_is_relaxed_but_still_a_cap(self):
        """Ridges and edge cliffs may stand well over 12 above their room (the guard after bake 1 was too tight) and never over RAISE[1]."""
        self.assertGreaterEqual(cb.RAISE[1], 18.0)
        self.assertLessEqual(cb.RAISE[1], 20.0)
        rises = [cb.rise_at(i, 7, t) for i in range(12) for t in range(0, 30, 3)]
        self.assertGreater(max(rises), 12.0)
        self.assertLessEqual(max(rises), cb.RAISE[1])
        self.assertGreaterEqual(cb.EDGE_RISE[0], 12.0)
        self.assertLessEqual(cb.EDGE_RISE[1], cb.RAISE[1])


class Lip(unittest.TestCase):
    """The step under a ridge's crest (bake/surface/ridge_lips.py): a cut face of 2-4 units, only where it may be."""
    def cuts(self, base=0.0, wet=0.0, plates_near=(), crest=16.0, avoid=(), why=None):
        import types
        from unittest import mock
        from bake.surface import ridge_lips as rl
        C = types.SimpleNamespace(plate_by_id={k: v for k, v in plates_near}, index=types.SimpleNamespace(near=lambda *a, **k: [k_ for k_, _ in plates_near]))
        rec = {"id": "coarse:ridge:x:0", "rooms": ["a"], "toward": 90.0, "cells": 5.0, "coarse": "ridge", "crests": {"a": crest}, "lengths": {"a": 5.0},
               "avoid": {"a": list(avoid)}}
        plates = {"a": {"ci": 64.0, "cj": 64.0, "f": 0.0}}
        with mock.patch.object(rl, "point_cell", lambda i, j: ((i - 64.0) / 8.0, (64.0 - j) / 8.0)), mock.patch.object(rl, "bases_at", lambda C_, x, y: np.full(np.shape(x), base, float)), \
                mock.patch.object(rl, "wet_at", lambda C_, x, y: wet):
            return rl.lip_cuts(C, [rec], plates, why)

    def test_a_lip_is_a_short_drop_toward_the_room(self):
        from bake.surface import ridge_lips as rl
        cuts, recs = self.cuts()
        self.assertTrue(cuts and len(cuts) == len(recs))
        for c in cuts:
            self.assertEqual(c["why"], "lip")
            self.assertAlmostEqual(c["f_hi"] - c["f_lo"], rl.LIP_STEP)
            self.assertTrue(2.0 <= rl.LIP_STEP <= 4.0)
            self.assertAlmostEqual(c["nlow"][1], 1.0); self.assertAlmostEqual(c["nlow"][0], 0.0)      # the low side is the room's (south of a north strip; in points j grows south)
        for r in recs:
            self.assertEqual(r["n"][1], 1.0)             # pieces stand behind it, onto the crest side

    def test_a_lip_follows_the_crest_easing_to_the_next_strip(self):
        rec = {"id": "coarse:ridge:x:0", "rooms": ["a"], "toward": 90.0, "cells": 5.0, "coarse": "ridge", "crests": {"a": 10.0}, "lengths": {"a": 5.0},
               "across": {"a": [16.0, 10.0]}}
        line = rl.lip_lines([rec], {"a": {"ci": 64.0, "cj": 64.0, "f": 0.0}})[0]
        east = line["off"][:, 0]
        self.assertTrue(np.all(np.diff(line["crest"][np.argsort(east)]) >= 0))
        self.assertGreater(line["crest"][np.argmax(east)], 10.0)
        self.assertAlmostEqual(float(line["crest"][np.argmin(east)]), 10.0)

    def test_no_lip_by_water_or_where_nothing_lifts(self):
        self.assertEqual(self.cuts(wet=1.0)[0], [])
        self.assertEqual(self.cuts(base=14.0)[0], [])        # the land is already at the crest: no step to cut
        self.assertEqual(self.cuts(crest=2.0)[0], [])

    def test_no_lip_in_a_clear_rect(self):
        self.assertEqual(self.cuts(avoid=[(-3.0, 0.0, 3.0, 8.0)])[0], [])

    def test_a_lip_cuts_beyond_a_rooms_clear_ground_at_the_held_land(self):
        # a clear rect (a room's plate and skirt, here 2.3 cells round the middle) holds the land down by the slope: the lip still stands past it, its top
        # where the land reaches (under the crest), never over it (bake 8: 8,349 samples were dropped by this rect)
        from bake.surface import ridge_lips as rl
        from bake.surface.surface_window import SLOPE
        cuts, recs = self.cuts(avoid=[(-2.3, -2.3, 2.3, 2.3)])
        self.assertTrue(cuts and len(cuts) == len(recs))
        for c, r in zip(cuts, recs):
            self.assertLess(r["crest"], 16.0)
            self.assertGreaterEqual(r["crest"], rl.LIP_STEP + rl.LIP_LIFT)
            self.assertAlmostEqual(c["f_hi"] - c["f_lo"], rl.LIP_STEP)
            near = max(abs(r["a"][1]), abs(r["b"][1])) - 2.3 * 16.0      # units from the rect's edge along the strip (y north)
            self.assertLessEqual(r["crest"], SLOPE * (near + 2.0))

    def test_a_lip_moves_out_past_clear_ground_to_where_the_land_rises(self):
        # a rect over the lip's own place (2.9 cells round the middle: the lip at about 45 units) holds the land there to nothing: the lip is cut
        # further out along the strip, past the rect, at the height the land reaches there (trial 4: 7,983 samples dropped by clear rects)
        from bake.surface import ridge_lips as rl
        cuts, recs = self.cuts(avoid=[(-2.9, -2.9, 2.9, 2.9)])
        self.assertTrue(cuts and len(cuts) == len(recs))
        for r in recs:
            self.assertGreater(min(r["a"][1], r["b"][1]), 2.9 * 16.0)
            self.assertGreaterEqual(r["crest"], rl.LIP_STEP + rl.LIP_LIFT)

    def test_the_log_says_which_guard_dropped_a_lip(self):
        from bake.surface import ridge_lips as rl
        for kwargs, guard in (({"wet": 1.0}, "water"), ({"base": 14.0}, "lift"), ({"avoid": [(-3.0, 0.0, 3.0, 8.0)]}, "clear rect")):
            why = {}
            self.cuts(why=why, **kwargs)
            self.assertEqual((why.get("strips"), why.get("no stretch long enough")), (1, 1))
            self.assertGreater(why.get(guard, 0), 0, kwargs)
            self.assertIn(guard, rl.why_text(why))
        why = {}
        self.cuts(why=why)
        self.assertEqual(why.get("cut"), 1)


    def test_a_ridge_stands_over_the_local_ground(self):
        import types
        import numpy as np
        from bake.surface import surface_window as sw
        from bake.surface.surface_cuts import make_area
        # the crest asked for (floor + 3) is under the ground behind the room (a rise): the ridge still stands PROMINENCE over that ground
        B = np.full((40, 40), 20.0)
        area = make_area("strip", (4.0, 20.0, 36.0, 20.0, 9.0), 10.0, mode="max", weight=6.0, fade=3.0, grade=0.5, length=64.0, crest=13.0, lifts=True,
                         prom=cb.PROMINENCE, toe=cb.RAISE[1])
        w, t, raises = sw.raster_areas(types.SimpleNamespace(areas=[area]), (0, 40, 0, 40), [0], B, modes=True)
        top = float(np.where(w > 0, t, B).max())
        self.assertGreaterEqual(top - 20.0, cb.PROMINENCE - 0.1)


class Wander(unittest.TestCase):
    def recs(self, n=30):
        rooms = row(n, floor=20.0)
        world, result = run(rooms, closed(rooms, "north"))
        return [r for r in result["ridges"] if "wander" in r and len(r["rooms"]) >= 6]

    def test_line_is_not_straight_on_an_even_run(self):
        recs = self.recs()
        self.assertTrue(recs)
        for rec in recs:
            v = list(rec["wander"].values())
            self.assertGreater(max(v) - min(v), 0.3 * cb.WANDER_ACROSS)

    def test_within_limits(self):
        least = max(cb.CLEAR_HALF, cb.ROOM_HALF - cb.REACH_IN)
        for rec in self.recs():
            for off in rec["wander"].values():
                self.assertLessEqual(abs(off), cb.WANDER_ACROSS + 0.01)
                self.assertGreaterEqual(rec["cells"] * 16.0 + off, least)
        for length in (5.0, 6.0, 12.0, 80.0):                      # a short body is held out of the clear middle
            for off in (-9.0, -1.5, 0.0, 1.5, 9.0):
                got = cb.clamp_wander(off, length)
                self.assertLessEqual(abs(got), cb.WANDER_ACROSS)
                self.assertGreaterEqual(length + got, least - 1e-9)

    def test_zero_at_run_ends_and_gentle(self):
        for rec in self.recs():
            ordered = [rec["wander"][r] for r in sorted(rec["rooms"], key=lambda r: int(r.split("_")[0][1:]))]
            self.assertEqual(ordered[0], 0.0)
            self.assertEqual(ordered[-1], 0.0)
            for a, b in zip(ordered, ordered[1:]):                # no zigzag: neighbouring rooms differ by a fraction of the amplitude
                self.assertLess(abs(a - b), 0.6 * cb.WANDER_ACROSS)

    def test_deterministic(self):
        self.assertEqual([r["wander"] for r in self.recs()], [r["wander"] for r in self.recs()])


class NoRing(unittest.TestCase):
    """A body never closes in a room it does not serve: no strip runs on over a mapped room, and a body under the land lifts nothing."""

    def test_strip_stops_at_the_room_across(self):
        rooms = row(12, floor=20.0)
        rooms["blocker"] = room(5, 2, floor=5.0)                    # a valley room two cells north of r5_0: its strip has one free cell
        world, result = run(rooms, closed({k: v for k, v in rooms.items() if k != "blocker"}, "north"))
        recs = [r for r in result["ridges"] if "lengths" in r]
        self.assertTrue(recs)
        for rec in recs:
            for rid, cells in rec["lengths"].items():
                free, _ = cb.depth_free(world, world["rooms"][rid], "north")
                self.assertLessEqual(cells, max(1, free))
                self.assertLessEqual(cells, rec["cells"])
        self.assertTrue(any(rec["lengths"].get("r5_0") == 1.0 for rec in recs))

    def test_strip_length_reaches_the_area(self):
        from bake.surface.surface_features import ridge_areas
        plate = {"ci": 10.0, "cj": 10.0, "f": 5.0}
        rec = {"id": "coarse:ridge:x:0", "rooms": ["a", "b"], "toward": 90.0, "cells": 5.0, "lengths": {"a": 5.0, "b": 1.0}, "coarse": "ridge",
               "crests": {"a": 9.0, "b": 9.0}}
        areas = ridge_areas([rec], {"a": dict(plate), "b": dict(plate, ci=12.0)})
        self.assertEqual(sorted(a["length"] for a in areas), [16.0, 80.0])

    def test_the_samples_a_lip_seeks_further_out_keep_their_own_crest(self):
        rec = {"id": "coarse:ridge:x:0", "rooms": ["a"], "toward": 90.0, "cells": 5.0, "coarse": "ridge", "crests": {"a": 10.0}, "lengths": {"a": 5.0},
               "across": {"a": [16.0, 13.0]}}
        line = rl.lip_lines([rec], {"a": {"ci": 64.0, "cj": 64.0, "f": 0.0}})[0]
        asked = []

        def bases(_context, x, _y):
            asked.append(len(x))
            return np.where(np.arange(len(x)) % 3 == 0, 0.0, 50.0) if len(asked) == 1 else np.zeros(len(x))

        with unittest.mock.patch.object(rl, "bases_at", bases), unittest.mock.patch.object(rl, "point_cell", lambda i, j: (i, j)):
            _pts, _base, top, held, _d = rl.place_line(None, line)
        self.assertLess(asked[1], asked[0])
        self.assertFalse(held.any())
        np.testing.assert_allclose(top, line["crest"])

    def test_a_crest_runs_on_between_two_strips_without_a_plate_and_riser(self):
        crests = (14.0, 20.0)
        field = {}
        for shared in (False, True):
            areas = []
            for k, crest in enumerate(crests):
                across = ((crests[1], crest) if k == 0 else (crest, crests[0])) if shared else None
                areas.append(make_area("strip", (8.0 + 8.0 * k, 40.0, 8.0 + 8.0 * k, 8.0, 9.0), 5.0, mode="max", weight=6.0, fade=3.0, grade=1.0, length=64.0,
                                       crest=crest, lifts=True, toe=19.0, across=across, crest_at=0.4))
            B = np.zeros((48, 32))
            w, t = sw.raster_areas(types.SimpleNamespace(areas=areas), (0, 48, 0, 32), [0, 1], B)
            field[shared] = np.where(w > 0, t, B)[10, 4:21]
        self.assertGreater(np.abs(np.diff(field[False])).max(), 1.0)
        self.assertLessEqual(np.abs(np.diff(field[True])).max(), 1.0)

    def test_coarse_strip_under_the_land_lifts_nothing(self):
        import types
        import numpy as np
        from bake.surface import surface_window as sw
        from bake.surface.surface_cuts import make_area
        for crest, lifted in ((8.0, False), (40.0, True)):
            area = make_area("strip", (2.0, 8.0, 14.0, 8.0, 9.0), 5.0, mode="max", weight=6.0, fade=3.0, grade=1.0, length=60.0, crest=crest, lifts=True)
            B = np.full((16, 16), 20.0)
            w, t, raises = sw.raster_areas(types.SimpleNamespace(areas=[area]), (0, 16, 0, 16), [0], B, modes=True)
            self.assertEqual(bool((w > 0).any()), lifted)
            self.assertEqual(bool(raises.any()), lifted)


class ValleyRing(unittest.TestCase):
    """A valley room ringed by the neighbours' chains (FEAT.67, A Valley 15239): its plate and skirt stay at its floor, its exit side keeps a gap,
    crests near a room stand at most RAISE[1] over that room's floor, and the walls lean back (no steeper than SLOPE)."""
    FLOOR, HIGH = 20.0, 26.0
    ORIGIN = 64            # a cell's middle in points: cell (x, y) -> (ORIGIN + 8x, ORIGIN - 8y)

    def land(self):
        import types
        import numpy as np
        from bake.surface import surface_window as sw
        from bake.surface.surface_features import ridge_areas
        rooms = {"v": room(0, 0, terrain="FIELD", floor=self.FLOOR)}
        edges = [{"a": "v", "dir_a": "west", "kind": "open", "exit_a": True, "key": "v:west|"}]
        for i in range(-5, 6):
            rooms["n%d" % i] = room(i, 4, floor=self.HIGH)
            rooms["s%d" % i] = room(i, -4, floor=self.HIGH)
            edges.append({"a": "n%d" % i, "dir_a": "south", "kind": "closed", "key": "n%d:south|" % i})
            edges.append({"a": "s%d" % i, "dir_a": "north", "kind": "closed", "key": "s%d:north|" % i})
        for j in range(-2, 3):
            rooms["e%d" % j] = room(4, j, floor=self.HIGH)
            edges.append({"a": "e%d" % j, "dir_a": "west", "kind": "closed", "key": "e%d:west|" % j})
        # the exit's own neighbour west of the valley and the chains' ends
        world = pw.make_world(rooms)
        result = cb.plan(world, edges)
        self.assertTrue(result["ridges"], "the ring has bodies")
        plates = {rid: {"ci": self.ORIGIN + 8.0 * r["x"], "cj": self.ORIGIN - 8.0 * r["y"], "f": r["floor"]} for rid, r in rooms.items()}
        areas = ridge_areas(result["ridges"], plates)
        B = np.full((128, 128), self.FLOOR)
        w, t = sw.raster_areas(types.SimpleNamespace(areas=areas), (0, 128, 0, 128), list(range(len(areas))), B)
        return np.where(w > 0, t, B), B, rooms

    def cells(self, field, x0, y0, x1, y1):
        """The field over the cells' rectangle (cell offsets, y north)."""
        o = self.ORIGIN
        return field[int(o - y1 * 8):int(o - y0 * 8) + 1, int(o + x0 * 8):int(o + x1 * 8) + 1]

    def test_plate_and_skirt_are_never_lifted(self):
        field, B, _ = self.land()
        self.assertLessEqual(float((self.cells(field, -1.5, -1.5, 1.5, 1.5) - self.FLOOR).max()), 0.5)

    def test_exit_gap_stays_open(self):
        field, B, _ = self.land()
        self.assertLessEqual(float((self.cells(field, -3.0, -1.0, 0.0, 1.0) - self.FLOOR).max()), 0.5)

    def test_crest_near_a_room_is_capped(self):
        field, B, rooms = self.land()
        top = float((field - B).max())
        self.assertGreater(top, 1.0, "the ring does lift somewhere")
        for r in rooms.values():
            near = self.cells(field, r["x"] - 2.0, r["y"] - 2.0, r["x"] + 2.0, r["y"] + 2.0)
            self.assertLessEqual(float(near.max()), max(r["floor"], self.FLOOR) + cb.RAISE[1] + 0.5 + 0.0)

    def test_walls_lean_back(self):
        from bake.surface.surface_window import LIFT_LEAST, SLOPE
        from bake.shared.surface_recipe import UNIT
        field, _, _ = self.land()
        step = max(float(abs(field[:, 1:] - field[:, :-1]).max()), float(abs(field[1:, :] - field[:-1, :]).max()))
        self.assertLessEqual(step, SLOPE * UNIT + LIFT_LEAST + 1e-6)


class WallsNeedACity(unittest.TestCase):
    """A town wall stands on the land only where a room it closes on the land is a city's: an instance's rooms at their MMapper cells choose a
    chain's body but draw no wall on the land side beside them."""

    def test_a_chain_left_without_a_city_room_has_no_wall(self):
        rooms = {"road": {"terrain": "ROAD"}, "hills": {"terrain": "HILLS"}, "street": {"terrain": "CITY"}, "field": {"terrain": "FIELD"}}
        edges = [{"key": "1", "a": "road", "b": "hills", "coarse": "town_wall:1"}, {"key": "2", "a": "street", "b": "field", "coarse": "town_wall:2"},
                 {"key": "3", "a": "road", "b": "hills", "coarse": "ridge:3"}]
        self.assertEqual(cb.unmark_walls_without_city(edges, rooms), 1)
        self.assertEqual([e.get("coarse") for e in edges], [None, "town_wall:2", "ridge:3"])


if __name__ == "__main__":
    unittest.main()


class RuinBody(unittest.TestCase):
    """FEAT.318: a wall named along a chain is a ruin course when half or more of its fronts are overgrown or worse and one of them is ruined."""

    def kinds(self, states, text="A crumbling stone wall runs along the north side."):
        rooms = row(6, terrain="FIELD", floor=10.0, text=text)
        edges = closed(rooms, "north")
        world = pw.make_world(rooms)
        world["desolation"] = {rid: (st, ()) for rid, st in zip(rooms, states)}
        return {c["kind"] for c in cb.plan(world, edges)["chains"]}

    def test_wall_words_with_the_fronts_mostly_overgrown_and_one_ruined_make_a_ruin(self):
        self.assertEqual(self.kinds(["ruined", "overgrown", "overgrown", "kept", "kept", "kept"]), {"ruin"})

    def test_otherwise_not(self):
        self.assertNotIn("ruin", self.kinds(["ruined", "kept", "kept", "kept", "kept", "kept"]))
        self.assertNotIn("ruin", self.kinds(["overgrown"] * 6))
        self.assertNotIn("ruin", self.kinds(["ruined"] * 6, text="A path runs along the north side."))


class DrawnPositions(unittest.TestCase):
    def test_extras_plans_on_drawn_room_positions(self):
        import json
        import os
        import tempfile
        from unittest import mock
        from bake.sockets import gem_fronts

        raw_rooms = row(5, y=0, x0=0, terrain="FOREST")
        raw_rooms["pen"] = room(3, 3, terrain="INDOORS")
        edges = closed({k: v for k, v in raw_rooms.items() if k != "pen"}, "north")
        drawn = {"pen": [2.5, 0.5, 1.0, 0.5, 0, 0.707]}
        table = {"edges": edges, "world": drawn, "frames": {}}

        seen_drawn = []

        def fake_load(map_path, floors, overlays_dir, drawn_arg, hill, dry):
            seen_drawn.append(drawn_arg)
            rooms = {rid: dict(r) for rid, r in raw_rooms.items()}
            for rid, spec in (drawn_arg or {}).items():
                if rid in rooms:
                    pw.drawn_at(rooms[rid], spec)
            return pw.make_world(rooms)

        written = {}
        with tempfile.TemporaryDirectory() as tmp:
            with mock.patch.object(cb, "load_world", fake_load), \
                    mock.patch.object(cb.landform_field, "hill_and_dry", return_value=(set(), {})), \
                    mock.patch.object(gem_fronts, "hand_fronts", lambda _p: {}), \
                    mock.patch.object(cb, "write_marked", lambda tbl, path: written.update(tbl)):
                cb.extras("map", table, {rid: 10.0 for rid in raw_rooms}, "overlays", tmp)
            with open(os.path.join(tmp, "masses.json"), encoding="utf-8") as handle:
                masses = json.load(handle)["cells"]

        self.assertEqual(seen_drawn, [drawn])
        by_key = {e["key"]: e for e in written["edges"]}
        self.assertEqual(by_key["r3_0:north|"].get("coarse"), "")
        self.assertEqual(by_key["r3_0:north|"].get("coarse_why"), "no land behind")
        self.assertRegex(str(by_key["r0_0:north|"].get("coarse", "")), r"^forest:")
        self.assertNotIn((3, 1), {(m[0], m[1]) for m in masses})
