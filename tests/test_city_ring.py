"""The city ring (FIX.535; the user, 2026-11-15: "Each building must have walls. City walls are additional, around the whole city.
Higher, different. Not in every room - piers, sea, may be ruined walls ..."): bake/side_pieces/city_ring.py's rules on made towns, and the contract
that the ring has ONE owner: no other file of the bake or the game lays a town's wall, and the old ways stay deleted.

    python3 -m unittest tests.test_city_ring
"""
import json
import math
import os
import re
import struct
import tempfile
import unittest
from collections import Counter
from itertools import pairwise
from types import MappingProxyType, SimpleNamespace
from typing import ClassVar
from unittest import mock

import numpy as np

from bake.edges.step import kit_table
from bake.inputs import gate_assembly, town_ring
from bake.shared import paths, surface_rank
from bake.side_pieces import city_ring as ring

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BACK = {"north": "south", "south": "north", "east": "west", "west": "east"}
STEP = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}


def text(path):
    with open(path, encoding="utf-8") as handle:
        return handle.read()


def town(cells, kind=ring.STONE, names=None, texts=None, others=None):
    """(world, edges) of a town whose rooms stand on `cells` {id: (x, y)}: a closed edge on every side, one edge per pair of neighbours;
    `others` {id: (x, y)}: rooms of the same world that are no town's (a field beside it)."""
    rooms = {rid: {"x": x, "y": y, "z": 0, "terrain": "CITY", "name": (names or {}).get(rid, "A Street"), "text": (texts or {}).get(rid, "")}
             for rid, (x, y) in cells.items()}
    rooms.update({rid: {"x": x, "y": y, "z": 0, "terrain": "FIELD", "name": "A Field", "text": ""} for rid, (x, y) in (others or {}).items()})
    at = {(r["x"], r["y"]): rid for rid, r in rooms.items()}
    edges = []
    for rid, r in sorted(rooms.items()):
        for side, (dx, dy) in STEP.items():
            other = at.get((r["x"] + dx, r["y"] + dy))
            if other and other < rid:
                continue
            key = "%s:%s|%s" % (rid, side, "%s:%s" % (other, BACK[side]) if other else "")
            edges.append(dict({"a": rid, "dir_a": side, "kind": "closed", "key": key}, **({"b": other, "dir_b": BACK[side]} if other else {})))
    world = {"rooms": rooms, "ring": {"kind": {rid: kind for rid in cells}, "town": {rid: "space:town" for rid in cells},
                                      "frame": {rid: "space:town" for rid in rooms}}}
    return world, edges


class VillageWays(unittest.TestCase):
    """A way into a village seen from outside (the user: the village takes care of its exits)."""

    def way(self, kind="fence", **with_it):
        world, edges = town({"green": (0, 0)}, kind=kind, others={"field": (1, 0)})
        edge = next(e for e in edges if {e["a"], e.get("b")} == {"green", "field"})
        edge.update(kind="opening", **with_it)
        return world, edge

    def ways(self, world, edges, closure="building_back"):
        return ring.village_ways(world, edges, {edge["key"]: {"enclosure": {"kind": closure}} for edge in edges})

    def outside_pass(self, edge, **portal):
        return {"key": "field:west|", "a": "field", "across": "green", "dir_a": "west", "kind": edge["kind"],
                "portal": {"space": "space:town", "icon": "village", "look": "model", **portal}}

    def symbol(self, world, **symbols):
        return dict(world, camp_symbols=symbols or {"space:town": "village"})

    def test_the_face_inside_takes_the_villages_course_and_the_face_outside_its_drawn_symbols(self):
        for kind in ("fence", "hedge"):
            world, edge = self.way(kind)
            self.assertEqual(self.ways(world, [edge]), {edge["key"]: kind})
            self.assertEqual(self.ways(self.symbol(world), [self.outside_pass(edge)]), {"field:west|": ""})

    def test_a_face_outside_keeps_its_side_where_no_symbol_draws_the_villages_edge(self):
        world, edge = self.way()
        drawn = self.symbol(world)
        self.assertEqual(self.ways(world, [self.outside_pass(edge)]), {})
        for portal in ({"icon": "path"}, {"icon": "waymark"}, {"icon": ""}, {"space": "space:other"}, {"look": "none"}):
            self.assertEqual(self.ways(drawn, [self.outside_pass(edge, **portal)]), {}, portal)
        self.assertEqual(self.ways(drawn, [{k: v for k, v in self.outside_pass(edge).items() if k != "portal"}]), {})

    def test_the_symbols_that_draw_an_edge_are_the_composed_outsides_with_sides(self):
        rows = {"space:%s" % sides: {"icon": "village", "sides": sides} for sides in ("pieces", "model", "none")}
        rows["what"] = "words"
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "outsides.json")
            with open(path, "w", encoding="utf-8") as handle:
                json.dump(rows, handle)
            self.assertEqual(ring.camp_symbols(path), {"space:pieces": "village", "space:model": "village"})
        self.assertIn("space:village-square-of-dwaling", ring.camp_symbols())

    def test_the_land_outside_a_way_stays(self):
        world, edge = self.way()
        self.assertEqual(self.ways(self.symbol(world), [self.outside_pass(edge)], "cliff_face"), {})

    def test_a_palisade_inside_stays_the_rings(self):
        world, edge = self.way(ring.PALISADE)
        self.assertEqual(self.ways(world, [edge]), {})
        self.assertEqual(self.ways(self.symbol(world), [self.outside_pass(edge)]), {"field:west|": ""})

    def test_a_secret_way_a_door_indoors_a_buildings_wall_a_stone_town_and_a_closed_side_stay(self):
        world, edge = self.way(discovery={"secret": True})
        self.assertEqual(self.ways(self.symbol(world), [edge, self.outside_pass(edge) | {"discovery": {"secret": True}}]), {})
        world, edge = self.way()
        world["ring"]["indoors"] = {"field"}
        self.assertEqual(self.ways(world, [edge]), {})
        world, edge = self.way(kit_a={"built": True})
        self.assertEqual(self.ways(world, [edge]), {})
        world, edge = self.way(ring.STONE)
        self.assertEqual(self.ways(world, [edge]), {})
        world, edge = self.way()
        self.assertEqual(self.ways(world, [dict(edge, kind="closed")]), {})


class RingHouses(unittest.TestCase):
    HOME: ClassVar = {"street": (0, 0), "north_home": (1, 1), "south_home": (1, -1)}

    def outline(self, cells, others=None, roofed=("north_home", "south_home")):
        from bake.side_pieces import side_pieces as sp
        world, edges = town(cells, others=others)
        rows = ring.plan(world, edges)
        for row in rows.values():
            row["roofed"] = row["room"] in roofed
        by_key = {e["key"]: e for e in edges}
        lines = {}
        for key, row in rows.items():
            n = ring.pw.SIDES[by_key[key]["dir_a"]]
            lines[key] = (*ring.segment(sp, world, by_key[key]), (n[0] * row["out"], n[1] * row["out"]))
        return world, rows, lines

    def assert_unchanged(self, world, rows, lines, plots):
        before = dict(lines)
        ring.fit_ring_houses(world, rows, lines, plots)
        self.assertEqual(lines, before)
        self.assertFalse(any(row["why"] == "party wall" or row.get("moved") for row in rows.values()))

    def assert_no_loose_end(self, before, lines):
        def loose(sides):
            ends = Counter(end for side in sides.values() for end in side[:2])
            return {end for end, n in ends.items() if n % 2}
        self.assertEqual(loose(lines), loose(before))

    def test_a_house_between_two_homes_lets_the_wall_run_straight(self):
        world, rows, lines = self.outline(self.HOME)
        before = dict(lines)
        ring.fit_ring_houses(world, rows, lines, [("street", "east")])
        self.assertEqual(lines["street:east|"], ((24.0, -8.0), (24.0, 8.0), (1, 0)))
        self.assertEqual({key for key, row in rows.items() if row["why"] == "party wall"}, {"north_home:south|", "south_home:north|"})
        self.assertFalse({"north_home:south|", "south_home:north|"} & set(lines))
        self.assertEqual(ring.ends_of({key: lines[key] for key in ("south_home:east|", "street:east|", "north_home:east|")})[1], {})
        self.assert_no_loose_end(before, lines)

    def test_a_house_in_a_corner_of_the_town_turns_the_wall_to_its_free_side(self):
        cells = {"street": (0, 0), "south_home": (-1, -1), "west_home": (-2, 0), "alley": (0, -1), "yard": (-2, -1)}
        world, rows, lines = self.outline(cells, roofed=("west_home",))
        before = dict(lines)
        ring.fit_ring_houses(world, rows, lines, [("street", "west")])
        self.assertEqual(lines["street:west|"], ((-24.0, 8.0), (-8.0, 8.0), (0, 1)))
        self.assertEqual({key for key, row in rows.items() if row["why"] == "party wall"}, {"south_home:north|", "west_home:east|"})
        self.assert_no_loose_end(before, lines)

    def test_a_town_room_one_storey_down_bounds_the_lot(self):
        world, rows, lines = self.outline({k: v for k, v in self.HOME.items() if k != "south_home"})
        self.assert_unchanged(world, rows, lines, [("street", "east")])
        world["ring"]["town"]["quay"] = "space:town"
        table = {"street": (0, 0), "north_home": (1, 1), "quay": (1, -1)}
        world["frame_rows"] = {rid: [x - 0.5, y - 0.5, 1.0, 1.0, -1 if rid == "quay" else 0, 0.0] for rid, (x, y) in table.items()}
        ring.fit_ring_houses(world, rows, lines, [("street", "east")])
        self.assertEqual(lines["street:east|"], ((24.0, -8.0), (24.0, 8.0), (1, 0)))

    def test_no_house_over_a_way_or_a_mapped_room(self):
        world, rows, lines = self.outline(self.HOME)
        rows["north_home:south|"]["gate"] = True
        self.assert_unchanged(world, rows, lines, [("street", "east")])
        rows["north_home:south|"]["gate"] = False
        world["rooms"]["water"] = {"x": 1, "y": 0}
        self.assert_unchanged(world, rows, lines, [("street", "east")])

    def test_a_lot_the_town_does_not_close_leaves_the_wall_on_the_street(self):
        for cells in ({"street": (0, 0)}, {**self.HOME, "south_home": (3, -1)}, {**self.HOME, "east_home": (2, 0)}):
            with self.subTest(cells=cells):
                world, rows, lines = self.outline(cells)
                self.assert_unchanged(world, rows, lines, [("street", "east")])

    def test_the_wall_moves_out_one_cell_once_with_or_without_its_own_side(self):
        from bake.side_pieces import side_pieces as sp
        world, edges = town(self.HOME)
        by_key = {e["key"]: e for e in edges}
        course = {"amp": 0.0, "wave": 10.0, "swell": 40.0, "phase": 0.0}
        geos = {e["key"]: sp.Geo(e["key"], *seg, ring.pw.SIDES[e["dir_a"]], -3.0, 3.0, course) for e in edges if (seg := ring.segment(sp, world, e))}
        ground = sp.Ground(np.full((64, 64), 10.0, np.float32), -2, 4, 8, 8, 8)
        for given in (geos, {key: geo for key, geo in geos.items() if key != "street:east|"}):
            with self.subTest(own_side="street:east|" in given), mock.patch.object(ring, "planned_houses", return_value=[("street", "east")]):
                R = ring.plan_ring(sp, world, edges, by_key, given, ground, {}, {}, Counter())
                stones = R["stones"]["street:east|"][0]
                self.assertTrue(stones)
                self.assertEqual({round(p.x, 2) for p in stones}, {round(24.0 + ring.OUT, 2)})

    def test_the_planned_houses_of_a_town_come_from_the_plots(self):
        with open(os.path.join(ROOT, ring.STREET_PLOTS), encoding="utf-8") as handle:
            plots = json.load(handle)
        table = ring.street_plots(paths.map_path())
        shallow = [(plot["side"], plot["frame"]) for plot in plots.values() if plot.get("depth_m", ring.CELL) == ring.CELL]
        self.assertEqual(sorted((side, frame) for _, side, frame in table), sorted(shallow))
        world = {"street_plots": table, "ring": {"town": {"any": "space:tharbad"}}}
        self.assertEqual(ring.planned_houses(world), [(room, side) for room, side, frame in table if frame == "space:tharbad"])
        self.assertTrue(ring.planned_houses(world))
        self.assertEqual(ring.planned_houses({**world, "ring": {"town": {"any": "space:nowhere"}}}), [])

    def test_how_a_planned_house_looks_changes_nothing_the_sides_are_laid_from(self):
        with open(os.path.join(ROOT, ring.STREET_PLOTS), encoding="utf-8") as handle:
            plots = json.load(handle)
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "plots.json")

            def table(change):
                with open(path, "w", encoding="utf-8") as handle:
                    json.dump({key: {**plot, **change} for key, plot in plots.items()}, handle)
                return ring.street_plots(paths.map_path(), path)
            self.assertEqual(table({}), ring.street_plots(paths.map_path()))
            self.assertEqual(table({"design": "another", "fill": True, "request": "X.1"}), table({}))
            self.assertNotEqual(table({"side": "up"}), table({}))


class Outline(unittest.TestCase):
    def test_the_ring_is_the_towns_outline_never_a_side_between_its_rooms(self):
        world, edges = town({"t1": (0, 0), "t2": (1, 0)})
        rows = ring.plan(world, edges)
        self.assertEqual(sorted(rows), ["t1:north|", "t1:south|", "t1:west|", "t2:east|", "t2:north|", "t2:south|"])
        self.assertTrue(all(r["kind"] == ring.STONE and not r["why"] and not r["gate"] for r in rows.values()))

    def test_a_yard_the_town_encloses_is_not_outside(self):
        cells = {"r%d%d" % (x, y): (x, y) for x in range(3) for y in range(3) if (x, y) != (1, 1)}
        world, edges = town(cells)
        rows = ring.plan(world, edges)
        self.assertEqual(len(rows), 12)                      # the square's twelve outer sides; none of the four that look into the yard
        self.assertNotIn("r01:east|", rows)
        self.assertNotIn("r10:north|", rows)

    def test_a_field_of_the_same_space_is_outside_and_its_way_is_a_gate(self):
        world, edges = town({"t1": (0, 0)}, others={"f1": (1, 0)})
        for e in edges:
            if e["key"] == "f1:west|t1:east":
                e["kind"] = "opening"
        rows = ring.plan(world, edges)
        self.assertEqual(rows["f1:west|t1:east"]["room"], "t1")
        self.assertTrue(rows["f1:west|t1:east"]["gate"])
        self.assertEqual(rows["f1:west|t1:east"]["out"], -1)  # the town's room is face b: the ring stands on the other side of the edge's normal

    def test_a_way_into_a_place_of_the_town_is_a_gap_with_no_gatehouse(self):
        world, edges = town({"t1": (0, 0)})
        world["ring"]["frame"]["h1"] = "space:a-house"
        edges = [dict(e, kind="drawn", across="h1") if e["key"] == "t1:north|" else e for e in edges]
        row = ring.plan(world, edges)["t1:north|"]
        self.assertEqual((row["why"], row["gate"], row["into"]), ("", True, True))     # the ring stands there with the way's gap, no gatehouse (2026-11-16: Fornost's north stood open)
        world["ring"]["frame"]["h1"] = ""                    # a room of the world's land across: the town's way out
        row = ring.plan(world, edges)["t1:north|"]
        self.assertEqual((row["why"], row["gate"]), ("", True))


class Gates(unittest.TestCase):
    """FIX.540 (the user, 2026-11-14, at Outside the North Gate of Tharbad: "The gate is the whole room to the south"; 2026-11-15: "new
    fornost south gate"): the gate room is the gate."""

    def test_a_way_out_under_a_room_of_another_storey_is_still_the_gate(self):
        world, edges = town({"t1": (0, 0), "t2": (1, 0)}, others={"f1": (0, -1)})
        for e in edges:
            if e["key"] == "f1:north|t1:south":
                e["kind"] = "opening"
        world["ring"]["stacked"] = {"t1:%s" % s for s in ("north", "south", "east", "west")}     # Above the Gate over the gate room
        rows = ring.plan(world, edges)
        self.assertTrue(rows["f1:north|t1:south"]["gate"])
        self.assertNotIn("t1:west|", rows)                  # a side with no way under the room above keeps side_city's rule


class GateGap(unittest.TestCase):
    WAY = 3.2

    def gap(self, kind):
        import numpy as np

        from bake.side_pieces import side_pieces as sp
        ground = sp.Ground(np.full((64, 64), 10.0, np.float32), -2, 4, 8, 8, 8)
        line = sp.Geo("a:north|", (0.0, 0.0), (16.0, 0.0), (0.0, 1.0), -1.6, 1.6, sp.sc.run_course("a:north|", 1, 3.2))
        row = {"kind": kind, "out": 1, "gate": True, "ruined": False, "side": "north"}
        edge = {"key": "a:north|", "a": "a", "dir_a": "north"}
        way = {"key": "a:north|", "u": 8.0, "w": self.WAY, "cx": 8.0, "cy": 0.0, "ax": 1.0, "ay": 0.0, "hl": 1.6, "hw": self.WAY / 2.0, "h": 2.5}
        pieces = ring.lay_side(sp, {"rooms": {}}, edge, row, line, (0.0, 0.0), ground, [way])
        self.assertTrue(pieces)
        spans = sorted((p.x - p.wr, p.x + p.wr) for p in pieces)
        open_between = max(b[0] - a[1] for a, b in pairwise(spans))
        return row["cut"]["width"], open_between

    def test_a_stone_gate_is_cut_as_wide_as_its_way_and_the_edges_only(self):
        cut, between = self.gap(ring.STONE)
        self.assertAlmostEqual(cut, self.WAY + 2.0 * ring.GATE_EDGE, places=2)
        self.assertAlmostEqual(between, cut, delta=0.05)

    def test_a_low_wall_gate_is_cut_as_wide_as_its_way_and_the_edges_only(self):
        cut, between = self.gap(ring.LOW_WALL)
        self.assertAlmostEqual(cut, self.WAY + 2.0 * ring.GATE_EDGE, places=2)
        self.assertAlmostEqual(between, cut, delta=0.05)

    def test_a_module_laid_overlapped_still_widens_its_gap(self):
        self.assertEqual(ring.module_overlap("props/meshy-p1/Wall_Ashlar_Straight"), ring.MODULE_OVERLAP)


class TheRunAcrossAHiddenGapMeetsItsNeighbours(unittest.TestCase):
    """FIX.1983 (review 62): the run that closes a hidden gap in the palisade stands on its two neighbours' feet, joined, and is stepped after both."""

    def lay(self, ceded=(), **more):
        import numpy as np

        from bake.side_pieces import side_pieces as sp
        slope = np.tile(np.arange(64, dtype=np.float32) * 0.1, (64, 1)) + 10.0
        ground = sp.Ground(slope, -2, 4, 8, 8, 8)
        line = sp.Geo("a:north|", (0.0, 0.0), (16.0, 0.0), (0.0, 1.0), -1.6, 1.6, sp.sc.run_course("a:north|", 1, 3.2))
        row = {"kind": ring.PALISADE, "out": 1, "gate": True, "ruined": False, "side": "north", **more}
        way = {"key": "a:north|", "u": 8.0, "w": 3.2, "cx": 8.0, "cy": 0.0, "ax": 1.0, "ay": 0.0, "hl": 1.6, "hw": 1.6, "h": 2.5}
        with mock.patch.object(sp, "leaf_way", return_value=False):
            pieces = ring.lay_side(sp, {"rooms": {}}, {"key": "a:north|", "a": "a", "dir_a": "north"}, row, line, (0.0, 0.0), ground, [way], ceded=ceded)
        return row["gate_cover"]["cover"], pieces, float(ground.at([8.0], [0.0])[0])

    def bottom(self, p):
        lo, hi = ring.sk.box(ring.MODULE[ring.PALISADE][0])
        return p.z + lo[1] * p.h / (hi[1] - lo[1])

    def test_its_foot_joins_the_two_neighbours_feet_on_a_slope(self):
        cover, pieces, at_the_way = self.lay()
        left = max((p for p in pieces if p.x < 8.0), key=lambda p: p.x)
        right = min((p for p in pieces if p.x > 8.0), key=lambda p: p.x)
        self.assertGreater(self.bottom(right) - self.bottom(left), 0.2)
        self.assertAlmostEqual(at_the_way + cover["foot"] - cover["rise"] / 2.0, self.bottom(left), delta=0.01)
        self.assertAlmostEqual(at_the_way + cover["foot"] + cover["rise"] / 2.0, self.bottom(right), delta=0.01)

    def test_its_step_is_that_of_both_neighbouring_runs(self):
        cover, pieces, _ = self.lay(ceded=[(0.0, 3.5)])
        lo, hi = ring.sk.box(ring.MODULE[ring.PALISADE][0])
        gap = (8.0 - cover["width"] / 2.0, 8.0 + cover["width"] / 2.0)
        runs = (gap[0] - 3.5, 16.0 + ring.OUT - gap[1])
        step = sum(ring.module_step(run, 1.0) for run in runs) / 2.0
        tiles = cover["width"] / (cover["stretch"] * (hi[0] - lo[0]) * cover["scale"])
        self.assertEqual(round(tiles), max(1, round(cover["width"] / (step * ring.MODULE_OVERLAP))))


    def test_a_hidden_way_into_a_place_of_the_town_is_cut_and_covered_like_any(self):
        cover, _, _ = self.lay(into=True, concealed=True)
        self.assertEqual(cover["path"], self.lay()[0]["path"])


class AHiddenGateStandsNoModel(unittest.TestCase):
    """FIX.1983: a standing gate at a covered face gives the hidden way away, whether the ring's own rules or a
    declared settlement gate put it there."""

    KEY = "f1:west|t1:east"
    DECLARED = MappingProxyType({"path": "gate"})

    def row(self, covered):
        world, edges = town({"t1": (0, 0)}, kind=ring.PALISADE, others={"f1": (1, 0)})
        for e in edges:
            if e["key"] == self.KEY:
                e["kind"] = "opening"
        world["way_sides"] = {self.KEY: {"faces": {"a": {"room": "f1", "dir": "west", "covered": False},
                                                   "b": {"room": "t1", "dir": "east", "covered": covered}}}}
        return ring.plan(world, edges)[self.KEY]

    def test_no_gate_stands_at_a_covered_face(self):
        row = dict(self.row(True), pal_gate=True)
        self.assertIsNone(ring.gate_model_of(row, (row["side"], self.DECLARED)))

    def test_an_uncovered_face_keeps_its_declared_gate(self):
        row = self.row(False)
        self.assertEqual(ring.gate_model_of(row, (row["side"], self.DECLARED)), self.DECLARED)


class ASideRunningBehindABuildingCutsNoGate(unittest.TestCase):
    """FIX.2300: where the ring goes round the building a way enters, its doorway line carries no ring, so no gate is cut, stood or covered."""

    def lay(self, kind, concealed, gate_model=None):
        import numpy as np

        from bake.side_pieces import side_pieces as sp
        ground = sp.Ground(np.full((64, 64), 10.0, np.float32), -2, 4, 8, 8, 8)
        line = sp.Geo("a:north|", (0.0, 0.0), (16.0, 0.0), (0.0, 1.0), -1.6, 1.6, sp.sc.run_course("a:north|", 1, 3.2))
        row = {"kind": kind, "out": 1, "gate": True, "into": True, "concealed": concealed, "ruined": False, "side": "north", "front": (0.0, 7.0, 6.0)}
        way = {"key": "a:north|", "u": 8.0, "w": 3.2, "cx": 8.0, "cy": 0.0, "ax": 1.0, "ay": 0.0, "hl": 1.6, "hw": 1.6, "h": 2.5}
        with mock.patch.object(sp, "leaf_way", return_value=False):
            pieces = ring.lay_side(sp, {"rooms": {}}, {"key": "a:north|", "a": "a", "dir_a": "north"}, row, line, (0.0, 0.0), ground, [way], gate_model)
        return row, pieces

    def test_no_gate_is_claimed_at_the_doorway_line(self):
        for kind in (ring.PALISADE, ring.STONE, ring.LOW_WALL):
            for concealed in (False, True):
                with self.subTest(kind=kind, concealed=concealed):
                    row, pieces = self.lay(kind, concealed)
                    self.assertTrue(pieces)
                    self.assertIsNone(row.get("cut"))
                    self.assertNotIn("gate_cover", row)

    def test_no_gate_model_stands_across_the_doorway(self):
        _, pieces = self.lay(ring.PALISADE, False, ring.palisade_gate_model())
        self.assertFalse([p for p in pieces if p.role == "kit_door"])


class Exceptions(unittest.TestCase):
    def test_no_ring_on_a_pier_a_stated_open_side_or_where_the_words_state_a_way_out(self):
        world, edges = town({"t1": (0, 0), "t2": (1, 0), "t3": (2, 0), "t4": (3, 0)}, names={"t1": "On the Long Pier"},
                            texts={"t2": "A street. To the north the grey sea stretches away.", "t4": "A lane. To the north there is an opening in the wall."})
        edges = [dict(e, closure_a={"kind": "none", "open_by": "bridge"}) if e["key"] == "t4:east|" else e for e in edges]
        rows = ring.plan(world, edges)
        self.assertEqual({rows[k]["why"] for k in ("t1:north|", "t1:south|", "t1:west|")}, {"waterfront"})
        self.assertEqual((rows["t2:north|"]["why"], rows["t2:south|"]["why"]), ("", ""))      # the sea beside a town is no exception: the wall stands on the shore
        self.assertEqual((rows["t4:north|"]["why"], rows["t4:south|"]["why"]), ("opening", ""))  # the words literally state a way out there
        self.assertEqual(rows["t4:east|"]["why"], "bridge")

    def test_a_hand_lines_natural_kind_is_an_exception_its_built_kind_keeps_the_ring(self):
        world, edges = town({"t1": (0, 0), "t2": (1, 0)})
        world["hand_sides"] = {("t1", "north"): ("boulder_field", "crag"), ("t2", "north"): ("drystone_wall", "garden")}
        rows = ring.plan(world, edges)
        self.assertEqual(rows["t1:north|"]["why"], "hand")       # the hand chose rock: no town wall there (MAPEDIT.914)
        self.assertEqual(rows["t2:north|"]["why"], "")           # a hand's wall: the ring still stands behind it
        self.assertEqual(rows["t1:south|"]["why"], "")

    def test_a_balustrade_of_the_kit_is_an_exception_in_a_town_with_a_course_never_in_a_walled_one(self):
        rail = {"low": 1.0, "crest": "rivendell_rail"}
        for kind, why in (("low_wall", "rail"), ("hedge", "rail"), ("fence", "rail"), (ring.STONE, "")):
            world, edges = town({"t1": (0, 0), "t2": (1, 0)}, kind=kind)
            faces = {"t1:north|": rail, "t1:south|": {"low": 1.0, "crest": "earth"}, "t2:north|": {"low": 1.6}}
            edges = [dict(e, kit_a=faces.get(e["key"]), kind="open" if e["key"] == "t2:east|" else e["kind"]) for e in edges]
            edges = [dict(e, kit_a=rail) if e["key"] == "t2:east|" else e for e in edges]
            rows = ring.plan(world, edges)
            self.assertEqual(rows["t1:north|"]["why"], why, kind)
            for key in ("t1:south|", "t2:north|", "t2:east|"):
                self.assertEqual(rows[key]["why"], "", (kind, key))

    def test_a_harbour_towns_side_on_the_water_stands_open_unless_its_words_name_the_wall(self):
        # FIX.545 (the user, 2026-11-16, on Harlond and Forlond: "Both have very open harbours"): the ring ends at the shore.
        import types  # noqa: I001
        import numpy as np

        class Ground:
            def water_at(self, xs, ys):                           # the water lies north of y = 1 (world units)
                return np.where(np.asarray(ys, float) > 1.0, 0.0, np.nan)
        P = types.SimpleNamespace(sm=types.SimpleNamespace(scale_of=lambda world, e: 1.0))
        seg, north = ((0.0, 0.0), (8.0, 0.0)), (0.0, 1.0)

        def shore(names=None, texts=None, gate=False, out=north):
            world, edges = town({"t1": (0, 0), "t2": (1, 0)}, names=names, texts=texts)
            row = {"room": "t2", "side": "north", "gate": gate}
            return ring.open_shore(P, world, edges[0], row, seg, out, Ground())
        pier = {"t1": "On the Long Pier"}
        self.assertTrue(shore(pier))                              # a harbour town: open on the water
        self.assertFalse(shore())                                 # any other town keeps its wall on the shore (FIX.536)
        self.assertFalse(shore(pier, {"t2": "A street. The city wall rises to the north."}))     # the words name the wall there
        self.assertTrue(shore(pier, {"t2": "To the east the north-east corner of the city wall can be seen."}))     # a corner names no side
        self.assertFalse(shore(pier, gate=True))                  # a way out is the gate's
        self.assertFalse(shore(pier, out=(0.0, -1.0)))            # land beyond the line: the ring stands

    def test_a_ruined_wall_in_the_words_ruins_the_ring_there(self):
        world, edges = town({"t1": (0, 0), "t2": (1, 0)}, texts={"t1": "The city wall has crumbled here."})
        rows = ring.plan(world, edges)
        self.assertTrue(rows["t1:north|"]["ruined"])
        self.assertFalse(rows["t2:north|"]["ruined"])

    def test_a_wall_falling_to_pieces_is_a_ruin(self):
        for words in ("The city walls are quite old here and are promptly falling to pieces.", "The city wall is falling apart."):
            world, edges = town({"t1": (0, 0)}, texts={"t1": words})
            self.assertTrue(ring.plan(world, edges)["t1:north|"]["ruined"], words)
        world, edges = town({"t1": (0, 0)}, texts={"t1": "The city wall is high. The houses are falling to pieces."})
        self.assertFalse(ring.plan(world, edges)["t1:north|"]["ruined"])


class BelowTheMainStorey(unittest.TestCase):
    SAID = "The massive city wall just a few steps to the east, prevents further movement. A path leads west."

    def towns(self, said=SAID, sky="open", kind="town_wall", level=-1):
        streets = {"s%d" % i: [float(i), 0.0, 1.0, 1.0, 0, 0.0, 1.0, "----", "open", "CITY", "", ""] for i in range(4)}
        rows = dict(streets, low=[3.0, 1.0, 1.0, 1.0, level, 0.0, 1.0, "----", sky, "CITY", "", ""])
        facts = {rid: {"terrain": "CITY", "name": "A Street", "text": "", "x": row[0], "y": row[1], "z": row[4]} for rid, row in rows.items()}
        facts["low"]["text"] = said
        return town_ring.towns({"frames": {"space:town": {"rooms": rows}}}, facts, ({rid: "Town" for rid in rows}, {"Town": kind})), facts

    def planned(self, found, facts, kind="closed", rooms=("low",)):
        edges = [{"a": "low", "dir_a": side, "kind": kind, "key": "low:%s|" % side} for side in STEP]
        world = {"rooms": {rid: facts[rid] for rid in rooms}, "ring": found}
        return {key for key, row in ring.plan(world, edges).items() if not row["why"]}

    def test_only_the_side_the_words_name_carries_the_wall(self):
        self.assertEqual(self.planned(*self.towns()), {"low:east|"})

    def test_a_way_is_no_wall(self):
        self.assertEqual(self.planned(*self.towns(), kind="open"), set())

    def test_a_room_drawn_off_its_land_gets_no_ring_from_the_land_pass(self):
        found, facts = self.towns()
        edges = [{"a": "low", "dir_a": "east", "kind": "closed", "key": "low:east|"}]
        world = {"rooms": {"low": facts["low"]}, "ring": found}
        self.assertEqual(set(ring.plan(world, edges)), {"low:east|"})
        self.assertEqual(ring.plan(dict(world, off={"low"}), edges), {})

    def test_no_wall_without_the_words_the_sky_or_a_stone_town(self):
        for case in ({"said": "A stone wall stands to the east."}, {"said": "The city wall rises to the north-east."}, {"sky": "roofed"}, {"kind": "hedge"}):
            self.assertNotIn("low", self.towns(**case)[0]["kind"], case)

    def test_a_room_above_the_streets_is_left_alone(self):
        self.assertNotIn("low", self.towns(level=2)[0]["kind"])

    def test_a_street_that_names_the_wall_keeps_every_outer_side(self):
        found, _ = self.towns(level=0)
        self.assertEqual(found["named"], {})
        self.assertEqual(set(found["kind"]), {"s0", "s1", "s2", "s3", "low"})


class Kinds(unittest.TestCase):
    def test_an_approach_that_sees_the_wall_in_the_distance_is_outside(self):
        facts = {"road": {"terrain": "CITY", "name": "The North-South Road", "x": 3, "y": 2,
                          "text": "The causeway bends where a city wall can be seen in the distance."}}
        edges = ({"road": "Town"}, {"Town": "town_wall"})
        self.assertNotIn("road", town_ring.towns({}, facts, edges)["kind"])
        facts["road"]["text"] = "The city wall rises beside the street."
        self.assertEqual(town_ring.towns({}, facts, edges)["kind"]["road"], ring.STONE)

    def kind(self, texts, stated=None, rings=None, place="space:town", n=6, name="A Street"):
        rows = {"r%d" % i: [float(i), 0.0, 1.0, 1.0, 0, 0.0, 1.0, "----", "open", "CITY", "", ""] for i in range(n)}
        facts = {rid: {"terrain": "CITY", "name": name, "text": texts.get(rid, "")} for rid in rows}
        table = {"frames": {place: dict({"rooms": rows}, **({"rings": rings} if rings else {}))}, "world": {}}
        got = town_ring.towns(table, facts, ({rid: "Town" for rid in rows}, stated or {}))
        return got["places"][place]["kind"]

    def test_there_is_always_a_ring_its_kind_stated_or_named_in_the_words_else_the_places_default(self):
        self.assertEqual(self.kind({}), ring.PALISADE)                      # a village or camp whose words name nothing
        self.assertEqual(self.kind({}, n=24), ring.STONE)                   # a city
        self.assertEqual(self.kind({}, name="The Farm Yard"), "fence")      # a farm
        self.assertEqual(self.kind({"r0": "Elven lamps hang here.", "r1": "The elves sing."}), "low_wall")
        self.assertEqual(self.kind({"r0": "A tall hedge runs along the lane."}), "hedge")
        self.assertEqual(self.kind({}, {"Town": "town_wall"}), ring.STONE)
        self.assertEqual(self.kind({}, {"Town": "hedge"}), "hedge")
        walls = {"r%d" % i: "The city wall rises to the north." for i in range(3)}
        self.assertEqual(self.kind(walls), ring.STONE)
        self.assertEqual(self.kind({"r0": "A palisade of logs.", "r1": "The stockade stands here."}), ring.PALISADE)

    def test_a_city_in_a_wood_has_no_ring(self):
        rows = {"c%d" % i: [float(i), 0.0, 1.0, 1.0, 0, 0.0, 1.0, "----", "open", "CITY", "", ""] for i in range(5)}
        rows.update({"w%d" % i: [float(i), 1.0, 1.0, 1.0, 0, 0.0, 1.0, "----", "open", "FOREST", "", ""] for i in range(6)})
        facts = {rid: {"terrain": row[9], "name": "The Green", "text": ""} for rid, row in rows.items()}
        self.assertEqual(town_ring.towns({"frames": {"space:city": {"rooms": rows}}, "world": {}}, facts, ({}, {}))["places"], {})
        rows.pop("w5"), rows.pop("w4")
        self.assertIn("space:city", town_ring.towns({"frames": {"space:city": {"rooms": rows}}, "world": {}}, facts, ({}, {}))["places"])

    def test_a_camp_on_open_ground_is_a_settlement_by_its_names_and_a_single_yard_with_huts_too(self):
        rows = {"c%d" % i: [float(i), 0.0, 1.0, 1.0, 0, 0.0, 1.0, "----", "open" if i < 3 else "roofed", "FIELD", "", ""] for i in range(4)}
        facts = {rid: {"terrain": "FIELD" if rows[rid][8] == "open" else "INDOORS", "name": "Middle of a Camp" if rid < "c2" else "A Tent", "text": ""} for rid in rows}
        got = town_ring.towns({"frames": {"space:camp": {"rooms": rows}}, "world": {}}, facts, ({}, {}))
        self.assertEqual((got["places"]["space:camp"]["kind"], sorted(got["kind"])), (ring.PALISADE, ["c0", "c1", "c2", "c3"]))
        rows = {"y0": [0.0, 0.0, 1.0, 1.0, 0, 0.0, 1.0, "----", "open", "CITY", "", ""], "y1": [1.0, 0.0, 1.0, 1.0, 0, 0.0, 1.0, "----", "roofed", "INDOORS", "", ""],
                "y2": [0.0, 1.0, 1.0, 1.0, 0, 0.0, 1.0, "----", "roofed", "INDOORS", "", ""]}
        facts = {"y0": {"terrain": "CITY", "name": "A Small Encampment", "text": ""}, "y1": {"terrain": "INDOORS", "name": "A Hut", "text": ""}, "y2": {"terrain": "INDOORS", "name": "A Shelter", "text": ""}}
        got = town_ring.towns({"frames": {"space:yard": {"rooms": rows}}, "world": {}}, facts, ({}, {}))
        self.assertEqual(got["places"]["space:yard"]["kind"], ring.PALISADE)

    def test_a_place_with_too_few_rooms_under_the_sky_is_no_town(self):
        rows = {"r%d" % i: [float(i), 0.0, 1.0, 1.0, 0, 0.0, 1.0, "----", "roofed", "CITY", "", ""] for i in range(6)}
        facts = {rid: {"terrain": "CITY", "name": "A Hall", "text": "The city wall."} for rid in rows}
        self.assertEqual(town_ring.towns({"frames": {"space:hall": {"rooms": rows}}, "world": {}}, facts, ({}, {}))["places"], {})


class Corners(unittest.TestCase):
    def test_runs_meet_where_the_ring_turns_outwards_and_stop_short_where_it_turns_inwards(self):
        # an L of three rooms: (0,0), (1,0), (0,1). (1,0)'s north side and (0,1)'s east side meet at the inner corner (16, 16).
        segs = {"a:south": ((0, 0), (16, 0), (0, -1)), "a:west": ((0, 0), (0, 16), (-1, 0)),
                "b:north": ((16, 16), (32, 16), (0, 1)), "c:east": ((16, 16), (16, 32), (1, 0))}
        ends, corners = ring.ends_of(segs)
        self.assertEqual(ends["a:south"][0], 1.0)             # the town's own corner at (0, 0): outwards
        self.assertEqual(ends["a:west"][0], 1.0)
        self.assertEqual(ends["b:north"][0], -1.0)            # the corner the L turns in at
        self.assertEqual(ends["c:east"][0], -1.0)
        self.assertEqual(sorted(corners[(0, 0)]), ["a:south", "a:west"])
        self.assertNotIn((16, 16), corners)


class OneOwner(unittest.TestCase):
    """The contract: the ring's models and its rules live in bake/side_pieces/city_ring.py (bake/tools/ only reads a bake); the ways FIX.535 deleted stay deleted."""
    MODELS = re.compile(r"Town_Wall_Stone_Module|Town_Wall_Corner_Tower|Tharbad_Gate_Tower|tharbad/(?:city-wall|corner-tower|gate-tower)|Palisade_Run_(?:Village|Orc)|Palisade_Ring_Corner")
    OLD = re.compile(r"\bring_pieces\(|\bWALL_EDGES\b|\bbuild_wall_tower\(|\bRING_INSET\b")

    def files(self, folder, ends):
        for base, _dirs, names in os.walk(os.path.join(ROOT, folder)):
            for name in names:
                if name.endswith(ends):
                    yield os.path.join(base, name)

    def test_only_the_ring_lays_a_towns_wall_in_the_bake(self):
        named = [os.path.relpath(p, ROOT) for p in self.files("bake", ".py")
                 if not os.path.relpath(p, ROOT).startswith("bake/tools/") and self.MODELS.search(text(p))]
        self.assertEqual(named, ["bake/side_pieces/city_ring.py"])

    def test_the_old_ways_stay_deleted(self):
        hits = [os.path.relpath(p, ROOT) for folder, ends in (("bake", ".py"), ("src", ".gd")) for p in self.files(folder, ends)
                if self.OLD.search(text(p))]
        self.assertEqual(hits, [])

    def test_the_game_stands_no_town_wall_of_its_own(self):
        hits = [os.path.relpath(p, ROOT) for p in self.files("src", ".gd")
                if re.search(r"Town_Wall_Stone_Module|Town_Wall_Corner_Tower|tharbad/(?:city-wall|corner-tower)", text(p))]
        self.assertEqual(hits, [])


class Keys(unittest.TestCase):
    def test_building_keys_apart(self):
        # the Dunland camp (2026-11-16): the ring behind each building numbers its own, so two frames never share a key
        self.assertEqual(ring.ring_key("12855"), "ring:town/12855#0")
        self.assertEqual(ring.ring_key("12855", 1, "12854"), "ring:town/12855#12854.1")
        self.assertNotEqual(ring.ring_key("12855", 0, "12858"), ring.ring_key("12855", 0, "12854"))

class Fronts(unittest.TestCase):
    def edge(self, **hand):
        portal = {"look": "model", "piece": "hut", "by": "front", "face": "a", "model": "res://x.glb"}
        if hand:
            portal["hand_front"] = hand
        return {"key": "a:east|b:west", "a": "a", "b": "b", "dir_a": "east", "way_kind": "portal", "kind": "drawn", "portal": portal}

    def test_model_beyond_the_side(self):
        # the Dunland camp's hide hut (the user, 2026-11-16): the ring goes round a building drawn as a model, the side is the model's
        self.assertEqual(ring.front_of(self.edge(), "a"), (0.0, 7.0, 6.0))
        self.assertEqual(ring.front_of(self.edge(along=1.0, width=11.2, depth=11.2, inside=False), "a"), (1.0, 11.2, 11.2))
        from bake.planes import front_rules
        self.assertTrue(front_rules.beyond(self.edge(), "a"))

    def test_not_beyond(self):
        self.assertIsNone(ring.front_of(self.edge(), "b"))                                         # the other face's way
        e = self.edge(); e["portal"]["look"] = "icon"
        self.assertIsNone(ring.front_of(e, "a"))


class Gap(unittest.TestCase):
    def test_every_town_stands_its_ring_at_one_line_out_of_its_outline(self):
        """The user, 2026-11-22 (MAPEDIT.602, 611): "I guess bring the wall back closer, likely everywhere": no town has a line of its own."""
        world, edges = town({"t1": (0, 0), "t2": (1, 0)})
        world["ring"]["town"] = {rid: "space:fornost-erain" for rid in world["ring"]["town"]}
        rows = ring.plan(world, edges)
        self.assertTrue(rows)
        self.assertTrue(all("gap" not in r for r in rows.values()))
        self.assertFalse(hasattr(ring, "GAP"))


class GateTower(unittest.TestCase):
    CELLS: ClassVar[dict] = {"in": (1, 1), "out": (1, 2), "back": (1, 0), "west": (0, 0), "east": (2, 0)}
    BODY = ([-15.415, 0.0, -11.97], [15.415, 17.5, 11.97])
    GATE = "in:north|out:south"

    def setUp(self):
        from bake.shared import gate_tower
        from bake.side_pieces import side_kits
        self.tower = gate_tower
        for held in (mock.patch.object(side_kits, "box", lambda file: self.BODY if file == ring.GATEHOUSE else ([-2.0, 0.0, -0.7], [2.0, 6.0, 0.7])),
                     mock.patch.dict(side_kits.PROPS)):
            held.start()
            self.addCleanup(held.stop)

    def lay(self, kind="drawn", names=None):
        from collections import Counter

        import numpy as np

        from bake.side_pieces import side_pieces as sp
        names = names or {"in": "Inside the North Gate of Town", "out": "Outside the North Gate of Town"}
        rows = {r: [x, y, 1, 1, 0, 0.0, 1.0, "cccc", "open"] for r, (x, y) in self.CELLS.items()}
        world, edges = town(self.CELLS, names=names, texts={r: "The alley runs beside the city walls." for r in self.CELLS})
        world["ring"] = town_ring.towns({"frames": {"space:town": {"rooms": rows}}, "edges": []}, world["rooms"], None)
        for e in edges:
            if e["key"] == self.GATE:
                e.update(kind=kind, doorway={"piece": self.tower.KIND, "holds": "in"})
        by_key = {e["key"]: e for e in edges}
        ground = sp.Ground(np.full((64, 64), 10.0, np.float32), -2, 4, 8, 8, 8)
        course = {"amp": 0.0, "wave": 10.0, "swell": 40.0, "phase": 0.0}
        geos = {}
        for e in edges:
            seg = ring.segment(sp, world, e)
            if seg:
                geos[e["key"]] = sp.Geo(e["key"], seg[0], seg[1], ring.pw.SIDES[e["dir_a"]], -3.0, 3.0, course)
        R = ring.plan_ring(sp, world, edges, by_key, geos, ground, {}, {}, Counter())
        laid = ring.place_rings(sp, R, lambda key: (), world, frozenset(), {}, {}, Counter(), {})
        self.edges = edges
        return world, R, laid, geos

    def test_the_walls_lengths_meet_end_to_end(self):
        _, _, laid, _ = self.lay()
        joints = 0
        for pieces in laid["pieces"].values():
            runs = [p for p in pieces if "tharbad/city-wall" in p.mesh]
            for a, b in pairwise(runs):
                self.assertNotEqual(a.mesh, b.mesh)
                self.assertAlmostEqual(math.hypot(a.x - b.x, a.y - b.y), a.wr + b.wr, places=3)
                joints += 1
        self.assertGreater(joints, 4)

    def test_a_room_called_outside_the_gate_still_has_its_tower(self):
        world, R, laid, _ = self.lay()
        self.assertNotIn("out", world["ring"]["kind"])
        towers = [p for ps in laid["pieces"].values() for p in ps if ring.GATEHOUSE in p.mesh]
        self.assertEqual(len(towers), 1)
        self.assertEqual([key for _, key in R["towers"]], [self.GATE])
        self.assertEqual(ring.towerless([R["rows"]], self.edges), [])

    def test_the_tower_stands_at_its_own_size_its_middle_behind_the_gates_line(self):
        _, R, laid, geos = self.lay()
        tower = next(p for ps in laid["pieces"].values() for p in ps if ring.GATEHOUSE in p.mesh)
        lo, hi = self.BODY
        self.assertAlmostEqual(2.0 * tower.wr, hi[0] - lo[0], places=3)
        self.assertAlmostEqual(tower.h, hi[1] - lo[1], places=3)
        from bake.side_pieces import side_kits
        self.assertEqual(side_kits.PROPS[ring.GATEHOUSE], 1.0)
        x, y = geos[self.GATE].xy(8.0, 0.0)
        self.assertAlmostEqual(tower.x, x, places=3)
        self.assertAlmostEqual(tower.y, y - self.tower.SEAT, places=3)
        self.assertLess(self.tower.SEAT, hi[2], "the gate's line lies inside the passage")

    def test_the_towers_own_floor_lies_under_every_layer_of_the_rooms_floor(self):
        from bake.shared import surface_rank
        from bake.side_pieces import model_floor
        _, _, laid, _ = self.lay()
        tower = next(p for ps in laid["pieces"].values() for p in ps if ring.GATEHOUSE in p.mesh)
        top = tower.z + model_floor.own_floor(ring.GATEHOUSE)[1] - 10.0
        self.assertAlmostEqual(top, surface_rank.offset(model_floor.LAYER), places=3)

    def test_the_towns_wall_meets_the_stubs_and_ends_in_the_body(self):
        _, R, laid, _ = self.lay()
        (X, Y, *_), _ = R["towers"][0]
        modules = [p for ps in laid["pieces"].values() for p in ps if p.role == "kit_wall"]
        for p in modules:
            self.assertFalse(abs(p.x - X) < 8.0 and abs(p.y - Y) < 12.0, "a module stands in the passage: %.1f, %.1f" % (p.x - X, p.y - Y))
        half = self.tower.FOOT[0][0]
        for hand in (-1, 1):
            beside = [p for p in modules if half - 1.0 < hand * (p.x - X) < 15.0 and abs(p.y - Y) < 12.0]
            self.assertTrue(beside, "the wall joins the tower on each side")
            for p in beside:
                off = Y - p.y
                self.assertLessEqual(off - self.tower.WALL_FACE, self.tower.STUB + 1e-6, "no gap between the stub and the wall's face")
                self.assertGreater(off + self.tower.WALL_HALF, self.tower.FOOT[1][2], "the wall's other face stands clear of the stub's")
            self.assertLessEqual(min(hand * (p.x - X) - p.wr for p in beside), half + 0.01, "no gap between the wall's end and the body")

    def test_no_wall_leads_from_the_town_to_the_gate_beside_the_tower(self):
        _, R, laid, geos = self.lay()
        for key in (self.GATE, "in:east|", "in:west|"):
            self.assertFalse(any(p.role == "kit_wall" for p in laid["pieces"].get(key, ())), key)
        spans = ring.tower_spans(R, geos)
        for key in ("in:east|", "in:west|"):
            self.assertAlmostEqual(sum(b - a for a, b in spans[key]), ring.CELL, places=3)

    def test_the_room_outside_the_gate_keeps_no_wall_of_its_own(self):
        _, R, _, _ = self.lay()
        self.assertEqual(R["gate_side"], {self.GATE, "out:east|", "out:west|", "out:north|"})
        self.assertEqual(R["result"]["tower_gate"], [self.GATE])

    def test_every_side_the_footprint_crosses_lays_round_it(self):
        _, R, _, geos = self.lay()
        spans = ring.tower_spans(R, geos)
        into = self.tower.SEAT - self.tower.FOOT[0][1] - ring.CELL
        for key in ("back:east|east:west", "back:west|west:east"):
            self.assertAlmostEqual(sum(b - a for a, b in spans[key]), into, places=3)
        self.assertAlmostEqual(sum(b - a for a, b in spans["back:north|in:south"]), ring.CELL, places=3)
        self.assertNotIn("back:south|", spans)

    def test_a_tower_that_finds_no_gate_is_told(self):
        _, R, _, _ = self.lay(kind="closed")
        self.assertEqual(R["towers"], [])
        self.assertEqual([key for key, _ in ring.towerless([R["rows"]], self.edges)], [self.GATE])

    def test_the_footprint_along_a_line(self):
        tower = (0.0, 0.0, 1.0, 0.0, 0.0, 1.0)
        (half, inner, outer), (stub, back, front) = self.tower.FOOT
        self.assertEqual(self.tower.covered(tower, 0.0, 0.0, 1.0, 0.0), [(-stub, stub)])
        self.assertEqual(self.tower.covered(tower, half - 1.0, 0.0, 0.0, 1.0), [(inner, outer)])
        self.assertEqual(self.tower.covered(tower, half + 1.0, 0.0, 0.0, 1.0), [(back, front)])
        self.assertEqual(self.tower.covered(tower, stub + 1.0, 0.0, 0.0, 1.0), [])


class SharedRectangle(unittest.TestCase):
    """Decision 10 (batch D4b, decided by Fable 2026-11-26): a ring yields to every door of every room on a shared rectangle, whoever draws it
    (Tharbad: the tower 11491 and its cellar 11492 on one rectangle; the ring of 11491's east stood over 11492's door east)."""

    def test_the_doors_of_the_other_rooms_on_the_rectangle_on_the_rings_side(self):
        rooms = {"tower": {"x": 5, "y": 5}, "cellar": {"x": 5, "y": 5}, "next": {"x": 6, "y": 5}}
        world = {"rooms": rooms, "storey_edges": [
            {"key": "cellar:east|dungeon:west", "a": "cellar", "b": "dungeon", "dir_a": "east", "dir_b": "west", "kind": "drawn"},
            {"key": "cellar:west|", "a": "cellar", "dir_a": "west", "kind": "drawn"},
            {"key": "next:east|far:west", "a": "next", "b": "far", "dir_a": "east", "kind": "opening"},
            {"key": "cellar:north|", "a": "cellar", "dir_a": "north", "kind": "closed"}]}
        row = {"room": "tower", "side": "east"}
        self.assertEqual(ring.shared_ways(world, row, []), ["cellar:east|dungeon:west"])
        self.assertEqual(ring.shared_ways(world, {"room": "next", "side": "east"}, []), [])


if __name__ == "__main__":
    unittest.main()


CURTAIN = {"kit": "numenorean-ashlar", "height": 4.5, "tower_height": 6.5, "gate": True, "gate_scale": 1.0}


class OuterFace(unittest.TestCase):
    def setUp(self):
        from bake.side_pieces import side_kits
        box = mock.patch.object(side_kits, "box", return_value=([-1.0, 0.0, -1.0], [1.0, 1.0, 1.0]))
        props = mock.patch.dict(side_kits.PROPS)
        box.start()
        props.start()
        self.addCleanup(box.stop)
        self.addCleanup(props.stop)

    def planned(self):
        world, edges = town({"t1": (0, 0)})
        world["gem_walls"] = {"space:town": dict(CURTAIN)}
        for e in edges:
            if e["key"] == "t1:north|":
                e.update(kind="drawn", portal={"piece": "gate", "look": "model"})
            if e["key"] == "t1:south|":
                e.update(kind="drawn", door={"leaf": "palisade_gate"})
            if e["key"] == "t1:east|":
                e.update(kind="drawn", portal={"piece": "door", "look": "door"}, door={"leaf": "pair"})
        return world, edges, ring.plan(world, edges)

    def test_the_ring_wears_the_gems_curtain_wall_and_tower(self):
        _, _, rows = self.planned()
        row = rows["t1:west|"]
        self.assertEqual(row["kind"], ring.STONE)
        self.assertEqual(row["ring_wall"][0], "props/meshy-p1/Wall_Ashlar_Straight")
        self.assertAlmostEqual(row["ring_wall"][2], 4.5, places=3)
        self.assertAlmostEqual(row["ring_wall"][3], 1.2841, places=3)
        self.assertEqual(row["tower_piece"], ("props/meshy-p1/Tower_Intact", 6.5))

    def test_a_gems_same_stone_module_leaves_the_old_ring_module(self):
        world, edges = town({"t1": (0, 0)})
        world["gem_walls"] = {"space:town": {"kit": "grey-castle", "height": 4.0, "tower_height": 6.0, "gate": False}}
        row = ring.plan(world, edges)["t1:west|"]
        self.assertIsNone(row["ring_wall"])
        self.assertIsNone(row["tower_piece"])
        self.assertIsNone(ring.curtain_wall(world["gem_walls"]["space:town"]))

    def test_gem_walls_reads_only_drawn_sockets_that_name_a_curtain(self):
        from bake.side_pieces import side_city
        rows = [{"laid": True, "drawn": True, "space": "space:town", "curtain": dict(CURTAIN)},
                {"laid": True, "drawn": False, "space": "space:hidden", "curtain": dict(CURTAIN)},
                {"laid": True, "drawn": True, "space": "space:none"}]
        self.assertEqual(side_city.gem_walls(rows), {"space:town": CURTAIN})

    def test_the_palisade_gate_side_and_the_arch_gate_take_existing_kit_models(self):
        _, _, rows = self.planned()
        pal = rows["t1:south|"]
        pal_model = ring.gate_model_of(pal)
        self.assertEqual(pal["kind"], ring.PALISADE)
        self.assertEqual(pal_model["path"], "props/meshy-openings/Palisade_Gate_Tower")
        self.assertEqual((pal_model["width"], pal_model["height"], pal_model["depth"]), (5.6, 4.2, 2.8))
        arch = rows["t1:north|"]
        arch_model = ring.gate_model_of(arch)
        self.assertEqual(arch["kind"], ring.STONE)
        self.assertEqual(arch_model["path"], "props/meshy-p1/Gate_Arch")
        self.assertEqual((arch_model["width"], arch_model["height"], arch_model["depth"]), (7.3824, 6.5, 2.1103))
        self.assertIsNone(ring.gate_model_of(rows["t1:east|"]))

    def palisade_side(self, kind=ring.PALISADE, **edge):
        world, edges = town({"t1": (0, 0)}, kind=kind)
        for e in edges:
            if e["key"] == "t1:south|":
                e.update(kind="drawn", door={"leaf": "palisade_gate"}, **edge)
        return ring.plan(world, edges)["t1:south|"]

    def test_a_hidden_way_stands_no_gatehouse_and_keeps_the_rings_gap(self):
        for kind in (ring.PALISADE, ring.STONE):
            with self.subTest(kind=kind):
                row = self.palisade_side(kind=kind, discovery={"secret": True})
                self.assertEqual((row["kind"], row["gate"], "pal_gate" in row, ring.gate_model_of(row)), (ring.PALISADE, True, False, None))

    def test_the_run_laid_across_a_hidden_gap_is_a_neighbouring_run(self):
        row = self.palisade_side(discovery={"secret": True})
        pieces = self.lay("t1:south|", row=row)
        got = row.get("gate_cover") or {}
        cover = got.get("cover") or {}
        self.assertEqual(cover.get("path"), ring.sk.ROOT % ring.MODULE[ring.PALISADE][0])
        lo, hi = ring.sk.box(ring.MODULE[ring.PALISADE][0])
        left = max(p.x + p.wr for p in pieces if p.x < 8.0)
        right = min(p.x - p.wr for p in pieces if p.x > 8.0)
        self.assertGreaterEqual(cover["width"], right - left - 0.01)
        self.assertLessEqual(cover["width"], right - left + (ring.MODULE_OVERLAP - 1.0) * 2.0 * pieces[0].wr)
        mesh = (hi[0] - lo[0]) * cover["scale"]
        tiles = cover["width"] / (cover["stretch"] * mesh)
        self.assertAlmostEqual(tiles, round(tiles), delta=0.002)
        self.assertLessEqual(tiles, round(tiles))
        self.assertAlmostEqual(cover["stretch"] / (2.0 * pieces[0].wr / mesh), 1.0, delta=0.15)
        self.assertAlmostEqual(cover["height"], pieces[0].h, delta=0.01)
        self.assertEqual((got["off_middle"], cover["span"][1] - cover["span"][0] > 0.0), (0.0, True))

    def test_a_stone_gap_takes_no_palisade_run(self):
        row = self.palisade_side(kind=ring.STONE)
        row["kind"] = ring.STONE
        self.lay("t1:south|", row=row)
        self.assertNotIn("gate_cover", row)

    def split_side(self, inner):
        from bake.side_pieces import side_portals
        outer = "b" if inner == "a" else "a"
        other = "z" if inner == "a" else "a0"
        world, edges = town({"t1": (0, 0)}, kind=ring.PALISADE, others={other: (0, -1)})
        whole = next(e for e in edges if {e["a"], e.get("b")} == {"t1", other})
        self.assertEqual(whole[inner], "t1")
        whole.update({"kind": "drawn", "door": {"leaf": "palisade_gate"}, "portal": {"piece": "", "gem_old_piece": "village", "face": outer},
                      "closure_" + inner: {"kind": "fence"}, "closure_" + outer: {"kind": "none"}})
        split = side_portals.one_face(whole, inner)
        self.assertEqual(split["portal"]["face"], side_portals.ACROSS)
        edges[edges.index(whole)] = split
        return split, ring.plan(world, edges)[split["key"]]

    def test_a_way_whose_inner_fence_hangs_the_gate_stands_no_gatehouse(self):
        for inner in ("a", "b"):
            with self.subTest(inner=inner):
                _, row = self.split_side(inner)
                self.assertEqual((row["kind"], row["gate"], "pal_gate" in row), (ring.PALISADE, True, False))

    def test_the_rings_gap_is_no_opening_of_a_way_whose_inner_fence_hangs_the_gate(self):
        row = self.palisade_side(discovery={"secret": True})
        self.assertTrue(self.lay("t1:south|", row=row))
        self.assertEqual(row["cut"], {"width": 5.9, "height": 2.4, "shape": "open"})
        for inner in ("a", "b"):
            with self.subTest(inner=inner):
                split, row = self.split_side(inner)
                self.assertTrue(self.lay("t1:south|", row=row, **{k: v for k, v in split.items() if k != "key"}))
                self.assertIsNone(row["cut"])

    def test_a_palisade_gate_with_no_gatehouse_fits_its_leaf_and_an_open_one_stays_wide(self):
        from bake.side_pieces import side_pieces as sp
        way = {"key": "t1:south|", "u": 8.0, "w": 2.75, "cx": 8.0, "cy": 0.0}
        cut = {}
        for leaf in (True, False):
            row = self.palisade_side(discovery={"secret": True})
            with mock.patch.object(ring, "clear", side_effect=lambda pieces, ways, ground: pieces), \
                    mock.patch.object(sp, "leaf_way", return_value=leaf):
                self.assertTrue(self.lay("t1:south|", row=row, ways=[way]))
            cut[leaf] = row["cut"]["width"]
        self.assertGreaterEqual(cut[True], 2.75)
        self.assertLess(cut[True], 2.75 + 1.0)
        self.assertEqual(cut[False], ring.GATE[ring.PALISADE])

    def test_an_open_town_gate_of_a_palisade_town_keeps_its_gatehouse(self):
        row = self.palisade_side(closure_a={"kind": "fence"})
        self.assertEqual(ring.gate_model_of(row)["path"], "props/meshy-openings/Palisade_Gate_Tower")

    def lay(self, key, gate_model=None, row=None, ways=(), **said):
        from bake.side_pieces import side_pieces as sp
        world, _, rows = self.planned()
        row = rows[key] if row is None else row
        g = sp.Geo(key, (0.0, 0.0), (16.0, 0.0), (0.0, 1.0), -1.6, 1.6, sp.sc.run_course(key, 1, 3.2))
        edge = {"key": key, "a": "t1", "dir_a": row["side"], **said}
        ground = sp.Ground(np.full((64, 64), 10.0, np.float32), -2, 4, 8, 8, 8)
        return ring.lay_side(sp, world, edge, row, g, (0.0, 0.0), ground, list(ways), gate_model=gate_model)

    def test_the_wall_side_lays_the_pale_ashlar_at_its_outer_height(self):
        pieces = self.lay("t1:west|")
        self.assertTrue(pieces)
        self.assertEqual({p.mesh for p in pieces}, {"kit:props/meshy-p1/Wall_Ashlar_Straight"})
        self.assertTrue(all(abs(p.h - 4.5) < 0.01 for p in pieces))

    def test_the_palisade_gate_side_lays_the_log_run_and_its_gate_tower(self):
        _, _, rows = self.planned()
        actual = self.lay("t1:south|", ring.gate_model_of(rows["t1:south|"]))
        meshes = [p.mesh for p in actual]
        self.assertIn("kit:props/meshy-openings/Palisade_Gate_Tower", meshes)
        self.assertIn("kit:props/meshy-urgent/Palisade_Run_Village", meshes)
        self.assertFalse(any("city-wall-a" in m for m in meshes))

    def test_the_arch_gate_side_lays_the_gate_arch_in_the_pale_wall(self):
        _, _, rows = self.planned()
        actual = self.lay("t1:north|", ring.gate_model_of(rows["t1:north|"]))
        self.assertIn("kit:props/meshy-p1/Gate_Arch", [p.mesh for p in actual])
        self.assertTrue(any(p.mesh == "kit:props/meshy-p1/Wall_Ashlar_Straight" for p in actual))
        self.assertFalse(any("city-wall-a" in p.mesh for p in actual))


class PalisadeOfAPeople(unittest.TestCase):
    """The user, 2026-12-27, on the orc camps' log palisade: "keep it, may be make a copy and tweak the texture a bit"."""
    COMMON = ring.MODULE[ring.PALISADE][0]
    ORC = "props/meshy-orcish/Palisade_Run_Orc"

    def runs(self, people, ring_kind=ring.PALISADE, **edge):
        from bake.side_pieces import side_pieces as sp
        world, edges = town({"t1": (0, 0), "t2": (1, 0), "t3": (2, 0)}, kind=ring_kind)
        world["places"] = {"people": people}
        for e in edges:
            if e["key"] == "t1:south|":
                e.update(**edge)
        rows = ring.plan(world, edges)
        ground = sp.Ground(np.full((64, 64), 10.0, np.float32), -2, 4, 8, 8, 8)
        out = {}
        for e in edges:
            if e["key"] in rows and not rows[e["key"]]["why"]:
                g = sp.Geo(e["key"], (0.0, 0.0), (16.0, 0.0), (0.0, 1.0), -1.6, 1.6, sp.sc.run_course(e["key"], 1, 3.2))
                out[e["key"]] = {p.mesh[len("kit:"):] for p in ring.lay_side(sp, world, e, rows[e["key"]], g, (0.0, 0.0), ground, [])}
        self.assertTrue(out)
        return out

    def test_an_orc_camps_ring_is_laid_of_its_own_run(self):
        for meshes in self.runs({"t1": "orc", "t2": "orc", "t3": "orc"}).values():
            self.assertEqual(meshes, {self.ORC})

    def test_any_other_place_keeps_the_common_run(self):
        for people in ({}, {"t1": "mannish", "t2": "mannish"}, {"t1": "dunland", "t2": "dunland", "t3": "dunland"}):
            with self.subTest(people=people):
                self.assertEqual(set().union(*self.runs(people).values()), {self.COMMON})

    def test_one_ring_is_of_one_run_the_most_of_its_rooms_choose(self):
        self.assertEqual(set().union(*self.runs({"t1": "orc", "t2": "mannish", "t3": "mannish"}).values()), {self.COMMON})
        self.assertEqual(set().union(*self.runs({"t1": "mannish", "t2": "orc", "t3": "orc"}).values()), {self.ORC})

    def test_rooms_of_no_stated_people_do_not_vote_and_a_draw_goes_to_the_first_by_name(self):
        self.assertEqual(set().union(*self.runs({"t2": "orc"}).values()), {self.ORC})
        self.assertEqual(set().union(*self.runs({"t1": "orc", "t2": "mannish"}).values()), {self.COMMON})

    def test_a_stone_ring_of_orcs_is_no_palisade_but_its_palisade_gates_side_is(self):
        orcs = {"t1": "orc", "t2": "orc", "t3": "orc"}
        self.assertFalse(any(self.ORC in m for m in self.runs(orcs, ring_kind=ring.STONE).values()))
        gated = self.runs(orcs, ring_kind=ring.STONE, **{"kind": "drawn", "door": {"leaf": "palisade_gate"}})
        self.assertEqual(gated["t1:south|"], {self.ORC})

    def test_every_peoples_run_is_the_common_runs_size_and_a_ring_piece(self):
        for who, (file, *size) in ring.palisade_runs().items():
            with self.subTest(people=who):
                self.assertEqual(tuple(size), ring.MODULE[ring.PALISADE][1:])
                self.assertEqual(ring.sk.bounds(file), ring.sk.bounds(self.COMMON))
                self.assertTrue(ring.is_ring_piece(SimpleNamespace(mesh="kit:" + file)))


class Holes(unittest.TestCase):
    def test_a_building_of_the_town_laid_apart_with_no_street_gets_no_ring(self):
        rects = {"s1": (0, 0, 1, 1), "b1": (1, 0, 2, 1), "x1": (5, 5, 6, 6), "x2": (6, 5, 7, 6)}
        self.assertEqual(town_ring.islands(rects, {"s1"}), ["x1", "x2"])
        self.assertEqual(town_ring.islands(rects, {"s1", "x1"}), [])


class Ruin(unittest.TestCase):
    def test_a_wall_said_sound_overall_is_not_a_ruin(self):
        """MAPEDIT.485 shots: 11541 \"Some bricks at the top of the wall crumble, but overall it is in good condition\" stands whole."""
        sound = "Some bricks at the top of the wall crumble, but overall it is in good condition."
        self.assertTrue(ring.RUIN_SAID.search(sound) and ring.RUIN_DENIED.search(sound))
        self.assertFalse(ring.RUIN_DENIED.search("The city wall has crumbled into heaps of stone."))


class Between(unittest.TestCase):
    def test_an_open_field_between_two_streets_is_the_towns(self):
        """FIX.532 shots: Bree 117619, an open field met by two of the town's rooms, is inside the ring; one met by one is not."""
        rows = {"s1": [0, 0, 1, 1, 0], "s2": [2, 0, 1, 1, 0], "f": [1, 0, 1, 1, 0], "g": [5, 5, 1, 1, 0], "s3": [4, 5, 1, 1, 0]}
        facts = {r: {"terrain": "FIELD" if r in ("f", "g") else "CITY"} for r in rows}
        got = town_ring.fill_between(rows, facts, ["s1", "s2", "s3"], lambda r: "open")
        self.assertIn("f", got)
        self.assertNotIn("g", got)


class PlateDoorKeepsTheRingOff(unittest.TestCase):
    """Batch D4 (FIX.597, decision 2): a plate's entrance the bake lays (a frame's room, a way out of a frame on its face alone) is a way like
    any: its corridor is in the index the ring clears by, so a frame's ring never runs across its door (Fornost 3893 north, Tharbad 11492 east)."""

    def test_the_rings_module_in_a_plate_doors_way_goes(self):
        import numpy as np  # noqa: I001
        from bake.side_pieces import side_pieces as sp
        ring_clear = ring.clear
        g = sp.Geo("3893:north|", (0.0, 0.0), (16.0, 0.0), (0.0, 1.0), -3.0, 3.0, {"amp": 0.0, "wave": 10.0, "swell": 40.0, "phase": 0.0}, 0.0, 16.0, True)
        rec = {"frame": "plate", "entrance": {"at": [8.0 + sp.PLAN_SHIFT, 0.0 + sp.PLAN_SHIFT], "width": 4.0, "type": "portal", "state": "closed"}}
        way = sp.corridor_of(g, rec)
        self.assertIsNotNone(way)
        ground = sp.Ground(np.full((64, 64), 10.0, np.float32), -2, 4, 8, 8, 8)
        mods = [sp.Piece(g, "city-wall-a", "kit_wall", u, 2.2, 1.9, 1.9, 6.0, 0.0, 0x808080, 0.0, 0.0, "town_wall") for u in (3.3, 8.0, 12.7)]
        for p in mods:
            p.z = 10.0
        kept = ring_clear(mods, [way], ground)
        self.assertEqual([round(p.u, 1) for p in kept], [3.3, 12.7])
        apart = ring.way_apart(sp, g, "11492:east|11696:west", False)
        self.assertEqual([round(p.u, 1) for p in ring_clear(mods, [apart], ground)], [3.3, 12.7])


class RingKeepsOffABridge(unittest.TestCase):
    """T9 (FIX.922 slice 5 trial, bridge:2434): the ring's clear() reads each way at its own clear height: a bridge's way (BRIDGE_CLEAR_H) keeps
    a course's low tuft off it, as every other pass's clear_ways() does; an exit's way (CLEAR_H) still lets a piece under that height stand."""

    def test_a_low_course_piece_on_a_bridges_way_goes_and_on_an_exits_way_stays(self):
        import numpy as np  # noqa: I001
        from bake.side_pieces import way_clear
        from bake.side_pieces import side_pieces as sp
        g = sp.Geo("1:north|", (0.0, 0.0), (16.0, 0.0), (0.0, 1.0), -3.0, 3.0, {"amp": 0.0, "wave": 10.0, "swell": 40.0, "phase": 0.0}, 0.0, 16.0, True)
        ground = sp.Ground(np.full((64, 64), 10.0, np.float32), -2, 4, 8, 8, 8)
        tuft = sp.Piece(g, "tuft", "course", 8.0, 0.3, 0.6, 0.6, 0.3, 0.0, 0x808080, 0.0, 0.0, "hedge")
        tuft.z = 10.0
        self.assertLess(tuft.h, way_clear.CLEAR_H)
        x, y = tuft.x, tuft.y
        way = {"key": "1:north|2:south", "cx": x, "cy": y, "ax": 0.0, "ay": 1.0, "hw": 1.5, "hl": 3.0}
        bridge = dict(way, key="bridge:2", h=way_clear.BRIDGE_CLEAR_H, bridge=True)
        self.assertEqual(ring.clear([tuft], [way], ground), [tuft])
        self.assertEqual(ring.clear([tuft], [bridge], ground), [])


class OwnSideBehindTheRing(unittest.TestCase):
    """MAPEDIT.1143: on a palisaded settlement's outline a building's wall or an enclosure's fence is the room's own side (its closure states a
    kind) and the ring stands behind it; open ground's side (closure "none", open by the palisade) is the ring's own."""

    def test_a_stated_closure_keeps_the_side(self):
        self.assertTrue(ring.own_closure({"closure_a": {"kind": "fence"}}))
        self.assertTrue(ring.own_closure({"closure_a": {"kind": "none"}, "closure_b": {"kind": "stone"}}))
        self.assertFalse(ring.own_closure({"closure_a": {"kind": "none", "open_by": "palisade"}}))
        self.assertFalse(ring.own_closure({}))

    def test_only_a_palisaded_settlement(self):
        world = {"ring": {"town": {"a": "v", "b": "t"}, "ringed": ["v"]}}
        self.assertTrue(ring.ringed(world, "a"))
        self.assertFalse(ring.ringed(world, "b"))      # a town's street keeps the ring as its closure (FIX.530's wall replaced)


class GateInAWholeWall(unittest.TestCase):
    """FIX.765 (decided by Fable 2026-12-02 at Fornost's 3902 west: "a DOOR way through a town ring is the ring's gate, never a ruin_breach"):
    in a town whose words name its walls ruined, the ring's sides are ruined, but the side a way goes out through is the gate in a whole wall."""

    def test_the_gate_side_of_a_ruined_ring_is_whole(self):
        world, edges = town({"t1": (0, 0)}, others={"f1": (1, 0)}, texts={"t1": "The crumbling city walls lie in ruins all around."})
        for e in edges:
            if e["key"] == "f1:west|t1:east":
                e["kind"] = "opening"
        rows = ring.plan(world, edges)
        self.assertTrue(rows["f1:west|t1:east"]["gate"])
        self.assertFalse(rows["f1:west|t1:east"]["ruined"], "the gate's side stands whole")
        self.assertTrue(rows["t1:north|"]["ruined"], "the ring's other sides keep the ruin the words name")

class GemRing(unittest.TestCase):
    """FIX.773 (the user, 2026-12-01, of Bree's icon: "Why doesn't east gate of bree have the dike or this brush wall?"): a drawn gem whose
    enclosure is a course (Bree's hedge) has its ring laid by the town's ring, the side pass's hedge body, along the gem's rectangle with a
    gap at each gate and each `open` span; a palisade gem is not this ring's."""

    ROW = {"id": "gem.t", "laid": True, "drawn": True, "carrier": "7", "centre": [1.0, 1.0], "turn": 0.0, "scale": 1.0, "size": [15.0, 15.0],  # noqa: RUF012
           "enclosure": {"kind": "hedge", "inset": 1.5, "gate_width": 6.0, "open": [["north", 1.5, 7.5]], "gates": [{"side": "east", "offset": 0.0, "room": "7"}]}}

    def test_spans_leave_the_gates_and_open_stretches(self):
        self.assertEqual(ring.gem_spans(self.ROW, "east"), [(-6.0, -3.0), (3.0, 6.0)])
        self.assertEqual(ring.gem_spans(self.ROW, "north"), [(-6.0, 1.5)])
        self.assertEqual(ring.gem_spans(self.ROW, "west"), [(-6.0, 6.0)])

    def test_only_drawn_course_gems_are_rung(self):
        palisade = dict(self.ROW, enclosure={"kind": "palisade"})
        self.assertEqual([r["id"] for r in ring.gem_rings([self.ROW, palisade, dict(self.ROW, id="gem.u", drawn=False)])], ["gem.t"])

    def lay(self, row):
        import numpy as np  # noqa: I001
        from collections import Counter
        from bake.side_pieces import side_pieces as sp
        ground = sp.Ground(np.full((64, 64), 10.0, np.float32), -2, 4, 8, 8, 8)
        pieces, geos = {}, {}
        keys = ring.lay_gems(sp, {"gem_rings": [row]}, pieces, geos, ground, {}, Counter())[row["id"]]
        return keys, pieces, geos

    def test_the_hedge_stands_round_the_gem_shown_with_its_carrier_and_open_at_the_gate(self):
        keys, pieces, geos = self.lay(self.ROW)
        self.assertTrue(keys)
        self.assertTrue(all(k.startswith("ring:town/7#gem.t.") for k in keys))
        hedge = [p for k in keys for p in pieces[k] if p.kind == "hedgerow"]
        self.assertTrue(hedge)
        cx, cy = 16.0, 16.0
        for p in hedge:                                   # each on the ring's line, 6 units out of the middle on some side
            self.assertAlmostEqual(max(abs(p.x - cx), abs(p.y - cy)), 6.0, delta=1.0)
        east_gap = [p for p in hedge if p.x - cx > 5.0 and abs(p.y - cy) < 2.0]
        self.assertEqual(east_gap, [], "the east gate's way stands clear")
        self.assertFalse([p for p in hedge if p.y - cy > 5.0 and 2.5 < p.x - cx < 5.0], "the open span north-east stands no hedge on the north side")

    def test_a_gem_with_a_ditch_in_its_land_stands_no_mounds(self):
        kinds = {}
        for dug in (False, True):
            keys, pieces, _ = self.lay(dict(self.ROW, half=[8.0, 8.0], ditch={"side": ["west", "south"], "width": 1.2, "depth": 2.0}) if dug else self.ROW)
            kinds[dug] = [{p.kind for p in pieces[k]} for k in keys]
        self.assertTrue(all(side == {"hedgerow", "bank", "ditch"} for side in kinds[False]))
        self.assertTrue(all(side == {"hedgerow"} for side in kinds[True]))
        self.assertEqual(len(kinds[False]), len(kinds[True]))

    def test_a_towns_ring_stands_no_mounds_where_its_dike_is_stated(self):
        import numpy as np

        from bake.side_pieces import side_pieces as sp
        ground = sp.Ground(np.full((64, 64), 10.0, np.float32), -2, 4, 8, 8, 8)
        line = sp.Geo("a:north|", (0.0, 0.0), (16.0, 0.0), (0.0, 1.0), -1.6, 1.6, sp.sc.run_course("a:north|", 1, 3.2))
        edge, side = {"key": "a:north|", "a": "a", "dir_a": "north"}, {"kind": "hedge", "out": 1, "gate": False}
        kinds = [{p.kind for p in ring.lay_side(sp, {"diked": diked, "rooms": {}}, edge, dict(side), line, (0, 0), ground, [])} for diked in (False, True)]
        self.assertEqual(kinds, [{"hedgerow", "bank", "ditch"}, {"hedgerow"}])

    def test_a_hedge_stands_on_the_inner_lip_of_its_ditch(self):
        import numpy as np

        from bake.side_pieces import side_pieces as sp
        from bake.sockets import socket_fit
        for turn, scale, width in ((0.0, 1.0, 1.2), (0.0, 1.0, 3.5), (90.0, 1.0, 1.2), (30.0, 1.0, 1.2), (0.0, 0.8, 1.2)):
            row = dict(self.ROW, half=[8.0 * scale, 8.0 * scale], rooms={"7": "away"}, level=10.0, turn=turn, scale=scale, ditch={"side": ["west", "south"], "width": width, "depth": 2.0})
            fine = np.full((64, 64), 10.0)
            socket_fit.hold_beds([row], fine, -2, 4, 8)
            ground = sp.Ground(fine.astype(np.float32), -2, 4, 8, 8, 8)
            lines, plain = ring.gem_lines(row), ring.gem_lines(self.ROW)
            self.assertEqual([lines[s] for s in ("north", "east")], [plain[s] for s in ("north", "east")])
            to_world, _ = ring.gem_frame(row)
            for side in ("west", "south"):
                self.assertLess(lines[side], plain[side])
                out = ring.GEM_SIDES[side]

                def level(distance, along, out=out, to_world=to_world, ground=ground):
                    x, y = to_world(out[0] * distance - out[1] * along, out[1] * distance + out[0] * along)
                    return float(ground.at(np.array([x]), np.array([y]))[0])
                for along in (-2.0, 0.0, 3.0):
                    self.assertAlmostEqual(level(lines[side], along), 10.0, places=3, msg="the hedge stands on the bed")
                self.assertLess(min(level(lines[side] + 2.0 / scale, along) for along in np.arange(-3.0, 3.5, 0.5)), 9.5, "and the ditch begins at its foot")

    def test_a_turned_gem_turns_its_ring(self):
        keys, pieces, _ = self.lay(dict(self.ROW, turn=90.0))
        hedge = [p for k in keys for p in pieces[k] if p.kind == "hedgerow"]
        self.assertFalse([p for p in hedge if p.y - 16.0 > 5.0 and abs(p.x - 16.0) < 2.0], "the east gate turned to the north")


class LowWallRing(unittest.TestCase):
    """A low-wall ring is the elven low wall's own modules, end to end, cut at a way's own width, its corners closed (lay_side(), reach_of())."""

    def lay(self, ends=(0, 0), ways=(), slope=0.0):
        import numpy as np

        from bake.side_pieces import side_pieces as sp
        ys, xs = np.mgrid[0:64, 0:64]
        ground = sp.Ground((10.0 + slope * xs).astype(np.float32), -2, 4, 8, 8, 8)
        line = sp.Geo("a:north|", (0.0, 0.0), (16.0, 0.0), (0.0, 1.0), -1.6, 1.6, sp.sc.run_course("a:north|", 1, 3.2))
        side = {"kind": ring.LOW_WALL, "out": 1, "gate": False, "ruined": False}
        ps = ring.lay_side(sp, {"rooms": {}}, {"key": "a:north|", "a": "a", "dir_a": "north"}, side, line, ends, ground, list(ways))
        return sorted((p.x - p.wr, p.x + p.wr, p) for p in ps), ground

    def test_its_modules_stand_end_to_end(self):
        for slope in (0.0, 0.2):
            spans, ground = self.lay(slope=slope)
            self.assertTrue(spans)
            self.assertEqual({p.mesh for _, _, p in spans}, {"kit:" + ring.MODULE[ring.LOW_WALL][0]})
            for (_, b, _), (a, _, _) in pairwise(spans):
                self.assertAlmostEqual(a, b, delta=0.02)
            import numpy as np
            for a, b, p in spans:
                level = ground.at(np.array([a, (a + b) / 2.0, b]), np.full(3, p.y))
                self.assertGreaterEqual(p.z + p.h + ring.sk.PARAPET_SINK, float(level.max()) + ring.MODULE[ring.LOW_WALL][2] - 0.05)

    def test_a_way_cuts_its_own_width_only(self):
        way = {"key": "b", "cx": 7.0, "cy": 0.0, "ax": 0.0, "ay": 1.0, "hl": 6.0, "hw": 1.2, "h": 0.5}
        spans, _ = self.lay(ways=[way])
        gaps = [(b, a) for (_, b, _), (a, _, _) in pairwise(spans) if a - b > 0.05]
        self.assertEqual(len(gaps), 1)
        self.assertAlmostEqual(gaps[0][0], 5.8, delta=0.05)
        self.assertAlmostEqual(gaps[0][1], 8.2, delta=0.05)

    def test_two_runs_fill_a_corner_once(self):
        thick = ring.MODULE[ring.LOW_WALL][3]
        for turn in (1, -1):
            along, across = (ring.reach_of({}, ring.LOW_WALL, turn, x) for x in (True, False))
            self.assertAlmostEqual(along - across, thick)
            self.assertAlmostEqual((along + across) / 2.0, ring.OUT * turn)


class InterfaceLeafWay(unittest.TestCase):
    """face_walls() on a city's interface (side_city.interface_keys()): a leaf way there is seated only where the town's ring laid something
    (`course:city`), never on nothing (T8)."""

    def test_a_city_leaf_way_with_nothing_laid_has_no_seat(self):
        # face_walls(): `course:city` for a leaf only where the city laid something; nothing laid is no seat (T8), never a seat in nothing
        from bake.side_pieces import side_pieces as sp
        from tests import test_leaf_seat as ls
        res = dict(ls.passes(sides={ls.KEY: {"enclosure": {"kind": "fence"}, "entrance": {}}}), interface=[ls.KEY])
        answers, unseated, unlaid = sp.face_walls(res, [], {ls.KEY: ls.leaf_row()}, {ls.KEY: ls.door_way()})
        self.assertEqual(answers[ls.KEY]["faces"]["a"]["wall"], "none")
        self.assertEqual(unseated, [(ls.KEY, "a")])
        self.assertEqual(unlaid, [(ls.KEY, "seat unlaid")])
        res["ring"] = {"apart": {ls.KEY: "ring:town/a#way.0"}}
        answers, unseated, _ = sp.face_walls(res, [], {ls.KEY: ls.leaf_row()}, {ls.KEY: ls.door_way()})
        self.assertEqual(answers[ls.KEY]["faces"]["a"]["wall"], "course:city")
        self.assertEqual(unseated, [])
        rows = {ls.KEY: dict(ls.leaf_row(), leaf={"kind": "none"})}
        answers, _, _ = sp.face_walls(dict(res, ring={}), [], rows, {ls.KEY: ls.door_way()})
        self.assertEqual(answers[ls.KEY]["faces"]["a"]["wall"], "course:city", "a city's way with no leaf: the city draws its walls")


def upward_faces(path):
    with open(path, "rb") as handle:
        data = handle.read()
    size = struct.unpack("<I", data[12:16])[0]
    doc, blob = json.loads(data[20:20 + size]), data[28 + size:]
    kinds = {5126: "<f4", 5123: "<u2", 5125: "<u4"}

    def accessor(index):
        row = doc["accessors"][index]
        view = doc["bufferViews"][row["bufferView"]]
        kind = np.dtype(kinds[row["componentType"]])
        wide = {"SCALAR": 1, "VEC3": 3}[row["type"]]
        return np.ndarray((row["count"], wide), kind, blob, view.get("byteOffset", 0) + row.get("byteOffset", 0),
                          (view.get("byteStride") or kind.itemsize * wide, kind.itemsize))

    corners = np.concatenate([accessor(p["attributes"]["POSITION"]).astype(float)[accessor(p["indices"]).ravel()].reshape(-1, 3, 3)
                              for mesh in doc["meshes"] for p in mesh["primitives"]])
    normal = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
    length = np.linalg.norm(normal, axis=1)
    up = normal[:, 1] > 0.9 * np.maximum(length, 1e-12)
    return corners[up, :, 1].mean(1), length[up] / 2.0


class TownCourse(unittest.TestCase):
    """The user's plan of 23 Dec 2026: a town's space may state its ring's course (data/overlays/layout_hand.json `ring_course`):
    city_ring lays that course in straight runs with towers at its corners and at its stated towers, keeps every way through it open,
    scales the ashlar wall and tower inside to about 9 m, and stops the bake when the course crosses a room, a home or a way."""

    CURTAIN = {"kit": "numenorean-ashlar", "height": 4.5, "tower_height": 6.5, "gate": True, "gate_scale": 1.0}  # noqa: RUF012
    DIMS = {"Wall_Ashlar_Straight": (4.2349, 4.5, 1.2841), "Tower_Intact": (5.4261, 14.0, 5.232),  # noqa: RUF012
            "Log_Run": (4.0, 5.0, 1.0), "Log_Tower": (1.6, 9.0, 2.0), "Log_Frame": (3.6, 4.6, 0.4), "Log_Bridge": (3.4, 1.2, 1.4), "Log_Leaf": (1.7, 4.2, 0.3),
            "Log_Arch": (9.0, 6.0, 1.4), "Log_Post": (2.0, 9.0, 2.0), "Log_Buttress": (1.0, 6.0, 1.0),
            "Gate_Arch": (7.3824, 6.5, 2.1103), "city-wall-a": (4.0, 6.0, 1.4), "city-wall-b": (4.0, 6.0, 1.4),
            "corner-tower": (5.0, 14.0, 5.0), "Ruin_Wall_Run_Mannish": (4.0, 2.03, 0.49)}

    def setUp(self):
        from bake.side_pieces import side_kits
        box = mock.patch.object(side_kits, "box", side_effect=self.box)
        props = mock.patch.dict(side_kits.PROPS)
        box.start()
        props.start()
        self.addCleanup(box.stop)
        self.addCleanup(props.stop)

    def box(self, file):
        w, h, d = self.DIMS.get(file.rsplit("/", 1)[-1], (4.0, 4.0, 1.0))
        return ([-w / 2.0, 0.0, -d / 2.0], [w / 2.0, h, d / 2.0])

    def course(self, points, towers=(), kind="stone"):
        return {"parts": [{"kind": kind, "points": [list(p) for p in points], "reason": "quoted from the rooms"}],
                "towers": [{"at": list(p), "reason": "the user's plan"} for p in towers]}

    ASSEMBLY = {"opening": {"width": 3.4, "height": 4.2}, "wall": {"piece": "run", "length": 4.0, "handed": "plain"},  # noqa: RUF012
                "parts": {"frame": {"piece": "frame", "position": [0.0, 0.0, 0.2]}, "left": {"piece": "tower", "position": [-2.5, 0.0, 0.0]},
                          "right": {"piece": "tower", "position": [2.5, 0.0, 0.0]}, "bridge": {"piece": "bridge", "position": [0.0, 4.7, 0.0]}},
                "leaves": {"piece": "leaf", "offset": [0.85, 0.0, 0.0],
                           "left": {"hinge": [-1.7, 0.0, 0.2], "axis": [0.0, 1.0, 0.0], "stretch": [1.0, 1.0, 1.0]},
                           "right": {"hinge": [1.7, 0.0, 0.2], "axis": [0.0, -1.0, 0.0], "stretch": [-1.0, 1.0, 1.0]}}}
    PIECES = {"run": "Log_Run", "tower": "Log_Tower", "frame": "Log_Frame", "bridge": "Log_Bridge", "leaf": "Log_Leaf", "arch": "Log_Arch", "post": "Log_Post", "buttress": "Log_Buttress"}  # noqa: RUF012
    LAND = 10.0 + surface_rank.offset("frame_land")

    def assembly(self, **changed):
        from bake.side_pieces import side_kits
        return gate_assembly.row_of(changed.pop("name", "log-gate"), dict(self.ASSEMBLY, **changed), {name: {"path": "res://assets/props/logs/%s.glb" % file} for name, file in self.PIECES.items()}, side_kits.box)

    def palisade(self, points, **said):
        return dict({"kind": "palisade", "points": [list(p) for p in points], "assembly": "log-gate", "reason": "quoted"}, **said)

    def logged(self, world, *parts):
        world["ring_courses"] = {"space:town": [{"parts": [
            {"kind": "stone", "points": [[9.5, 10.5], [10.5, 10.5], [10.5, 9.5], [9.5, 9.5]], "reason": "quoted"}, *parts], "towers": []}]}
        world["gate_assemblies"] = {"log-gate": self.assembly()}

    def log_gate(self, covered=("a", "b"), secret=True, **said):
        world, edges = town({"r": (10, 10)}, others={"other": (9, 10)})
        world["ring"]["frame"]["other"] = "space:other"
        world["gem_walls"] = {"space:town": dict(self.CURTAIN)}
        self.logged(world, self.palisade([(9.5, 9.5), (9.5, 10.5)], beyond="space:other", **said))
        pair = next(e for e in edges if {e["a"], e.get("b")} == {"r", "other"})
        edges.remove(pair)
        key = "r:west|other:east"
        faces = {f: {"room": room, "dir": side, "frame": frame, "exit": True, "secret": secret, "covered": f in covered,
                     "window": {"at": [at, 0.0], "width": 2.4, "height": 3.2}}
                 for f, room, side, frame, at in (("a", "r", "west", "space:town", -8.0), ("b", "other", "east", "space:other", 8.0))}
        world["way_sides"] = {key: {"key": key, "drawer": "way_object", "kind": "door", "states": ["open", "closed"],
                                    "frame": {"kind": "gate_towers", "file": "", "piece": "outpost_watchtower_low"},
                                    "leaf": {"kind": "palisade_gate", "material": "timber", "size": [2.4, 3.2], "hinge": "a"}, "faces": faces}}
        door = {"kind": "drawn", "edge": key, "door": {"leaf": "palisade_gate", "face": "a"}, "discovery": {"secret": secret, "secret_a": secret, "secret_b": secret}}
        views = {}
        for room, side in (("r", "west"), ("other", "east")):
            own = [e for e in edges if e["a"] == room] + [dict(door, key="%s:%s|" % (room, side), a=room, dir_a=side, across="far")]
            views[room] = (dict(world, rooms={room: world["rooms"][room]}), own)
        return key, views, dict(door, key=key, a="r", dir_a="west", b="other", dir_b="east")

    def both_sides(self, **how):
        from bake.side_pieces import side_pieces as sp
        key, views, pair = self.log_gate(**how)
        laid = {room: self.lay(world, edges) for room, (world, edges) in views.items()}
        framed = []
        for R, pieces, _, _ in laid.values():
            plan = R["result"]["plan"]
            framed.append({"result": {"pieces": pieces, "sides": {}, "composed": {}, "geos": R["course"]["geos"],
                                      "ring": {k: R["result"].get(k) or {} for k in ("plan", "apart", "gate_ways")},
                                      "gate_cuts": {k: row["cut"] for k, row in plan.items() if row.get("cut")}}})
        self.answered = {}
        answers, unseated, unlaid = sp.face_walls(self.answered, framed, views["r"][0]["way_sides"], {key: pair}, {}, None, None, set())
        self.assertEqual((unseated, unlaid), ([], []))
        return key, views, {room: got[1] for room, got in laid.items()}, answers[key]

    def test_a_hidden_way_through_an_assemblys_course_keeps_its_gate(self):
        _, _, laid, answer = self.both_sides(secret=True)
        for room, pieces in laid.items():
            self.assertTrue(self.wall(pieces, "Log_Frame"), room)
        self.assertIn("hung", answer)

    def test_only_a_course_gate_cuts_a_way_that_has_a_kit_doorway(self):
        from bake.side_pieces import side_pieces as sp
        cut = {"width": 5.9, "height": 2.4, "shape": "open"}
        window = {"at": [0.0, 8.0], "width": 2.95, "height": 3.5}
        rows = {"r:north|o:south": {"key": "r:north|o:south", "leaf": {"kind": "none"}, "faces": {
            "a": {"room": "r", "dir": "north", "frame": "world", "window": dict(window)}, "b": {"room": "o", "dir": "south", "frame": "world", "window": dict(window)}}}}
        edge = {"key": "r:north|o:south", "a": "r", "dir_a": "north", "b": "o", "dir_b": "south", "kind": "drawn", "doorway": {"opening": [2.95, 3.5]}}
        for course in (False, True):
            plan = {"r:north|": {"gate": True, "kind": ring.PALISADE, "cut": cut, "course": course, "ring_wall": ("palisade-a", 8.0, 5.0, 0.9), "ring_kit": ""}}
            geo = SimpleNamespace(nx=0.0, ny=1.0, dx=1.0, dy=0.0)
            result = {"pieces": {}, "sides": {}, "composed": {}, "geos": {"ring:1": geo}, "gate_cuts": {"r:north|": cut},
                      "ring": {"plan": plan, "apart": {"r:north|": "ring:1"}}}
            answer = sp.face_walls(result, [], rows, {edge["key"]: edge}, {}, None, None, set())[0][edge["key"]]
            self.assertEqual(((answer.get("opening") or {}).get("width"), answer.get("ring_gate", False)), (5.9 if course else None, course))

    def square(self, x0, y0, x1, y1):
        return [(x0 - 0.5, y0 - 0.5), (x0 - 0.5, y1 - 0.5), (x1 - 0.5, y1 - 0.5), (x1 - 0.5, y0 - 0.5), (x0 - 0.5, y0 - 0.5)]

    def world(self, cells=None, course=None, curtain=True):
        world, edges = town(cells or {"r": (10, 10)})
        if course is not None:
            world["ring_courses"] = {"space:town": [course]}
        if curtain:
            world["gem_walls"] = {"space:town": dict(self.CURTAIN)}
        return world, edges

    def lay(self, world, edges, ground=None, index=None):
        from collections import Counter
        from bake.side_pieces import side_pieces as sp
        ground = ground or sp.Ground(np.full((64, 64), 10.0, np.float32), 8, 14, 8, 8, 8)
        counts = Counter()
        R = ring.plan_ring(sp, world, edges, {e["key"]: e for e in edges}, {}, ground, {}, index or {}, counts)
        pieces = {}
        if R.get("course"):
            pieces = {k: list(ps) for k, ps in R["course"]["pieces"].items()}
        placed = ring.place_rings(sp, R, lambda key: (), world, frozenset(), {}, {}, counts, {})
        for key, ps in placed["pieces"].items():
            pieces.setdefault(key, ps)
        return R, pieces, counts, ground

    def wall(self, pieces, mesh="Wall_Ashlar_Straight"):
        return [p for ps in pieces.values() for p in ps if p.mesh.split(":")[:2][-1].endswith("/" + mesh)]

    def wall_scale(self):
        from bake.shared.grid import CITY_WALL_HEIGHT, RING_SINK
        return (CITY_WALL_HEIGHT + RING_SINK) / ring.WALL_WALK["props/meshy-p1/Wall_Ashlar_Straight"]

    def wall_tall(self):
        return self.DIMS["Wall_Ashlar_Straight"][1] * self.wall_scale()

    def wall_half(self):
        return self.DIMS["Wall_Ashlar_Straight"][2] * self.wall_scale() / 2.0

    def south_wall_center(self):
        return 152.0 - self.wall_half()

    def towers_on_room(self, towers):
        rect = (152.0, 152.0, 168.0, 168.0)
        for p in towers:
            w, h, d = self.DIMS["Tower_Intact"]
            scale = p.deep
            half_x, half_y = (w * scale / 2.0, d * scale / 2.0) if abs(abs(p.yaw) % 3.141592653589793) < 0.01 else (d * scale / 2.0, w * scale / 2.0)
            left, right, bottom, top = p.x - half_x, p.x + half_x, p.y - half_y, p.y + half_y
            overlaps = max(left, rect[0]) < min(right, rect[2]) - 1e-3 and max(bottom, rect[1]) < min(top, rect[3]) - 1e-3
            self.assertFalse(overlaps, "a tower stands in the room: %r" % p)
            self.assertTrue(p.x < rect[0] - 0.1 or p.x > rect[2] + 0.1)
            self.assertTrue(p.y < rect[1] - 0.1 or p.y > rect[3] + 0.1)

    def test_a_stated_course_replaces_the_outline_with_straight_runs_and_corner_towers(self):
        world, edges = self.world(course=self.course(self.square(10, 10, 11, 11)))
        self.assertEqual(ring.plan(world, edges), {})
        R, pieces, _, _ = self.lay(world, edges)
        walls, towers = self.wall(pieces), self.wall(pieces, "Tower_Intact")
        self.assertTrue(walls and towers)
        self.assertEqual(len(towers), 4, "one tower at each corner of the square course")
        self.assertFalse(self.wall(pieces, "city-wall-a"))
        self.assertFalse(self.wall(pieces, "corner-tower"))
        half = self.wall_half()
        rect = (152.0, 152.0, 168.0, 168.0)
        for p in walls:
            self.assertAlmostEqual(p.v, half, places=3, msg="the wall's inner face is on the course line")
            horizontal = abs(abs(p.yaw) % 3.141592653589793) < 0.01
            half_x, half_y = (p.wr, half) if horizontal else (half, p.wr)
            left, right, bottom, top = p.x - half_x, p.x + half_x, p.y - half_y, p.y + half_y
            overlaps = max(left, rect[0]) < min(right, rect[2]) - 1e-3 and max(bottom, rect[1]) < min(top, rect[3]) - 1e-3
            self.assertFalse(overlaps, "a wall enters the room: %r" % p)
            if horizontal:
                self.assertTrue(abs(bottom - rect[1]) < 1e-3 or abs(top - rect[3]) < 1e-3 or abs(top - rect[1]) < 1e-3 or abs(bottom - rect[3]) < 1e-3)
            else:
                self.assertTrue(abs(left - rect[0]) < 1e-3 or abs(right - rect[2]) < 1e-3 or abs(right - rect[0]) < 1e-3 or abs(left - rect[2]) < 1e-3)
        self.towers_on_room(towers)

    def test_the_inside_wall_puts_its_walk_at_the_city_wall_height_evenly_scaled(self):
        from bake.shared.grid import CITY_WALL_HEIGHT, RING_SINK
        world, edges = self.world(course=self.course(self.square(10, 10, 11, 11)))
        _, pieces, _, _ = self.lay(world, edges)
        walls, towers = self.wall(pieces), self.wall(pieces, "Tower_Intact")
        self.assertTrue(walls)
        self.assertTrue(towers)
        scale = self.wall_scale()
        self.assertTrue(all(abs(p.h - 4.5 * scale) < 1e-3 for p in walls))
        self.assertTrue(all(abs(p.deep - scale) < 1e-3 for p in walls))
        self.assertTrue(all(abs(2.0 * p.wr - 4.2349 * scale) < 1e-3 for p in walls))
        self.assertTrue(all(abs(p.h - 6.5 * scale) < 1e-3 for p in towers))
        for p in walls:
            walk = p.z + p.h * ring.WALL_WALK["props/meshy-p1/Wall_Ashlar_Straight"] / 4.5
            self.assertAlmostEqual(walk, 10.0 + CITY_WALL_HEIGHT, places=2)
            self.assertAlmostEqual(p.z, 10.0 - RING_SINK, places=2)

    def test_every_way_through_the_wall_keeps_its_gap_and_gate(self):
        world, edges = self.world(course=self.course(self.square(10, 10, 11, 11)))
        for e in edges:
            if e["key"] == "r:south|":
                e.update(kind="drawn", portal={"piece": "gate", "look": "model"})
            if e["key"] == "r:west|":
                e.update(kind="drawn", door={"leaf": "palisade_gate"})
        self.logged(world, self.palisade([(9.5, 9.5), (9.5, 10.5)]))
        world["way_sides"] = {"r:south|": {"faces": {"a": {"room": "r", "dir": "south", "secret": False, "covered": False,
                                                           "window": {"height": 2.6, "width": 1.1}}}}}
        R, pieces, _, _ = self.lay(world, edges)
        self.assertIn("r:south|", R["result"]["plan"])
        self.assertIn("r:west|", R["result"]["plan"])
        self.assertTrue(all(row["gate"] for row in R["result"]["plan"].values()))
        wall_key = R["result"]["apart"]["r:south|"]
        self.assertNotIn(wall_key, R["result"]["gate_ways"])
        self.assertTrue(self.wall({wall_key: pieces[wall_key]}))
        arches = self.wall(pieces, "Gate_Arch")
        self.assertEqual(len(arches), 1)
        self.assertAlmostEqual(arches[0].h, 6.5, places=3)
        self.assertAlmostEqual(arches[0].y, 152.0 - 2.1103 / 2.0, places=2, msg="the arch's inner face stands on the course line")
        self.assertEqual(len(self.wall(pieces, "Log_Tower")), 2)
        self.assertFalse([p for p in self.wall(pieces, "Log_Run") if abs(p.y - 160.0) + p.wr < 2.0 - 1e-6], "a run of the palisade stands in its gate")
        south = [p for p in self.wall(pieces) if abs(p.y - self.south_wall_center()) < 1e-3]
        self.assertFalse([p for p in south if p.lift <= 0 and abs(p.x - 160.0) < 3.0], "the south way's gap stands clear")
        closure = [p for p in south if p.lift > 0 and abs(p.x - 160.0) < 0.1]
        self.assertEqual(len(closure), 1, "the wall closes to its full height over the 6.5 m arch")
        self.assertAlmostEqual(closure[0].z, arches[0].z + 6.5, places=2)
        self.assertAlmostEqual(closure[0].z + closure[0].h, arches[0].z + self.wall_tall(), places=2)
        self.towers_on_room(self.wall(pieces, "Tower_Intact"))
        self.assertTrue(ring.course_open_ground(world, {"key": "r:west|", "a": "r", "dir_a": "west", "kind": "closed",
                                                        "kit_a": {"roofed": False}}))
        self.assertFalse(ring.course_open_ground(world, {"key": "r:west|", "a": "r", "dir_a": "west", "kind": "closed",
                                                         "kit_a": {"roofed": True}}))

    def test_a_hand_gatehouse_gets_its_gap_with_no_kit_piece_and_no_lintel(self):
        from bake.inputs import hand_gatehouse
        world, edges = self.world(course=self.course(self.square(10, 10, 11, 11)))
        for e in edges:
            if e["key"] == "r:south|":
                e.update(kind="drawn", portal={"piece": "gate", "look": "model"})
        world["way_sides"] = {"r:south|": {"faces": {"a": {"room": "r", "dir": "south", "secret": False, "covered": False,
                                                           "window": {"height": 2.6, "width": 1.1}}}}}
        hand = {"r:south|": {"passage_half": 2.0, "gap": 4.2}}
        with mock.patch.object(hand_gatehouse, "read", return_value=hand):
            R, pieces, _, _ = self.lay(world, edges)
        south = [p for p in self.wall(pieces) if abs(p.y - self.south_wall_center()) < 1e-3]
        self.assertEqual(self.wall(pieces, "Gate_Arch"), [], "no kit gate piece")
        self.assertFalse([p for p in south if p.lift > 0 and abs(p.x - 160.0) < 2.0], "no lintel wall over the gap")
        ends = min(abs(p.x - 160.0) - p.wr for p in south if p.lift <= 0 and abs(p.x - 160.0) > 1.0)
        self.assertAlmostEqual(ends, 2.1, places=2, msg="the wall ends 0.1 m inside each tower's passage face")
        cut = R["result"]["plan"]["r:south|"]["cut"]
        self.assertEqual((cut["width"], cut["shape"]), (4.2, "open"))
        self.assertAlmostEqual(cut["height"], self.wall_tall(), places=1)

    def way_world(self, covered_r, covered_outside=True, towers=(), portal=True):
        world, edges = self.world(course=self.course(self.square(10, 10, 11, 11), towers=towers))
        for e in edges:
            if e["key"] == "r:south|":
                e.update(kind="drawn", edge="outside:north|r:south", across="outside",
                         **({"portal": {"piece": "gate", "look": "model"}} if portal else {}),
                         discovery={"secret": True, "secret_a": True, "secret_b": True})
        world["way_sides"] = {"outside:north|r:south": {"faces": {
            "a": {"room": "outside", "dir": "north", "secret": True, "covered": covered_outside, "window": {"height": 2.6, "width": 1.1}},
            "b": {"room": "r", "dir": "south", "secret": True, "covered": covered_r, "window": {"height": 2.6, "width": 1.1}}}}}
        return world, edges

    def test_a_gate_stands_alone_when_the_course_wall_is_cleared(self):
        world, edges = self.way_world(False)
        with mock.patch.object(ring, "clear", return_value=[]):
            R, pieces, _, _ = self.lay(world, edges)
        result = R["result"]
        edge = "r:south|"
        key = result["apart"][edge]
        self.assertTrue(result["plan"][edge]["arch_gate"])
        self.assertEqual(result["gate_ways"], {key: edge})
        self.assertEqual(set(R["course"]["geos"]), {key})
        self.assertEqual(set(pieces), {key})
        self.assertEqual(len(self.wall(pieces, "Gate_Arch")), 1)

    def test_a_cut_keeps_its_plan_without_a_wall_or_gate_model(self):
        world, edges = self.way_world(True, portal=False)
        with mock.patch.object(ring, "clear", return_value=[]):
            R, pieces, _, _ = self.lay(world, edges)
        result = R["result"]
        self.assertTrue(result["plan"]["r:south|"]["cut"])
        self.assertNotIn("r:south|", result["apart"])
        self.assertEqual(result["gate_ways"], {})
        self.assertEqual(pieces, {})

    def wall_answers(self, R, pieces, world, edges, framed=()):
        from bake.side_pieces import side_pieces as sp
        rows = world.get("way_sides") or {}
        rows = {k: dict(v, key=k) for k, v in rows.items()}
        plan = R["result"]["plan"]
        result = {"pieces": pieces, "ring": {"plan": plan, "apart": R["result"].get("apart") or {},
                                             "tower_gate": R["result"].get("tower_gate") or [],
                                             "gate_ways": R["result"].get("gate_ways") or {}},
                  "gate_cuts": {k: r["cut"] for k, r in plan.items() if r.get("gate") and r.get("cut")},
                  "sides": {}, "composed": {}, "geos": dict((R.get("course") or {}).get("geos") or {})}
        self.answered = result
        answers, unseated, unlaid = sp.face_walls(result, list(framed), rows, {e["key"]: e for e in edges}, {}, None, None, set())
        return answers, unseated, unlaid

    def corridor_index(self, cx, cy, ax, ay, width=4.0, key="way"):
        from bake.side_pieces import side_pieces as sp
        w = {"key": key, "cx": cx, "cy": cy, "ax": ax, "ay": ay, "hw": min(width, 2.0) / 2.0, "hl": 8.0, "u": 0.0, "w": width}
        return {(int(cx // sp.CELL), int(cy // sp.CELL)): [w]}

    def test_a_covered_secret_way_has_a_way_cover_and_its_found_wall_runs_full_height(self):
        world, edges = self.way_world(covered_r=True, covered_outside=False, towers=[(10.0, 9.5)])
        R, pieces, _, _ = self.lay(world, edges)
        self.assertIn("r:south|", R["result"]["plan"])
        arches = self.wall(pieces, "Gate_Arch")
        self.assertEqual(len(arches), 1)
        self.assertEqual(len(self.wall(pieces, "Tower_Intact")), 4, "the stated tower on the covered way is not laid")
        closures = [p for p in self.wall(pieces) if p.lift > 0]
        self.assertEqual(len(closures), 1)
        self.assertAlmostEqual(closures[0].h, self.wall_tall() - 6.5, places=2)
        answers, _, _ = self.wall_answers(R, pieces, world, edges)
        covered = answers["outside:north|r:south"]["faces"]["b"]["cover"]
        self.assertEqual(covered["of"], "ring")

    def test_a_covered_gate_keeps_its_closure_with_the_way_corridor_and_hides_only_the_covered_face(self):
        world, edges = self.way_world(covered_r=False, covered_outside=True, towers=[(10.0, 9.5)], portal=False)
        world["way_sides"]["outside:north|r:south"]["faces"]["b"]["window"] = {"height": 2.6, "width": 4.0}
        R, pieces, _, _ = self.lay(world, edges, index=self.corridor_index(160.0, 152.0, 0.0, 1.0, width=4.0, key="r:south|"))
        self.assertIn("r:south|", R["result"]["plan"])
        self.assertEqual(R["result"]["plan"]["r:south|"]["cut"]["height"], 2.6)
        closures = [p for p in self.wall(pieces) if p.lift > 0]
        self.assertEqual(len(closures), 1, "the module in the way's corridor is not dropped into a hole")
        self.assertTrue(closures[0].held_up)
        self.assertAlmostEqual(closures[0].h, self.wall_tall() - 2.6 - ring.SINK, places=2)
        self.assertEqual(len(self.wall(pieces, "Tower_Intact")), 4)
        answers, _, _ = self.wall_answers(R, pieces, world, edges)
        faces = answers["outside:north|r:south"]["faces"]
        self.assertEqual([faces[f]["cover"]["of"] for f in "ab"], ["ring", "ring"])
        world_off = dict(world, way_sides={"outside:north|r:south": {"faces": {
            f: dict(face, covered=False) for f, face in world["way_sides"]["outside:north|r:south"]["faces"].items()}}})
        answers_off, _, _ = self.wall_answers(R, pieces, world_off, edges)
        self.assertEqual([answers_off["outside:north|r:south"]["faces"][f]["cover"] for f in "ab"], [None, None])

    def test_a_secret_way_described_openly_by_its_own_face_may_show_its_gate(self):
        world, edges = self.way_world(covered_r=False, covered_outside=True)
        R, pieces, _, _ = self.lay(world, edges)
        self.assertIn("r:south|", R["result"]["plan"])
        self.assertTrue(self.wall(pieces, "Gate_Arch"), "the other face's covered answer does not hide the town room's gate")
        closure = [p for p in self.wall(pieces) if p.lift > 0 and abs(p.x - 160.0) < 0.1]
        self.assertEqual(len(closure), 1)
        self.assertAlmostEqual(closure[0].z + closure[0].h, self.wall(pieces, "Gate_Arch")[0].z + self.wall_tall(), places=2)
        answers, _, _ = self.wall_answers(R, pieces, world, edges)
        self.assertEqual([answers["outside:north|r:south"]["faces"][f]["cover"]["of"] for f in "ab"], ["ring", "ring"])

    def test_the_wall_closes_over_an_openly_described_ways_opening(self):
        world, edges = self.way_world(covered_r=False, covered_outside=True)
        for e in edges:
            if e["key"] == "r:south|":
                e.pop("portal", None)
        R, pieces, _, _ = self.lay(world, edges)
        self.assertIn("r:south|", R["result"]["plan"])
        self.assertEqual(R["result"]["plan"]["r:south|"]["cut"]["height"], 2.6)
        closure = [p for p in self.wall(pieces) if p.lift > 0 and abs(p.x - 160.0) < 0.1]
        self.assertEqual(len(closure), 1)
        self.assertAlmostEqual(closure[0].h, self.wall_tall() - 2.6 - ring.SINK, places=2)
        self.assertAlmostEqual(closure[0].z + closure[0].h, 10.0 - ring.SINK + self.wall_tall(), places=2)

    def test_course_pieces_anchor_to_a_visible_street_not_a_hidden_room(self):
        world, edges = town({"hidden": (10, 10), "street": (11, 10)})
        world["frame_rows"] = {"hidden": [9.5, 9.5, 1.0, 1.0, 0, 0.0, 1.0, "kkkk", "roofed"],
                               "street": [10.5, 9.5, 1.0, 1.0, 0, 0.0, 1.0, "----", "open"]}
        world["ring"]["open"] = {"street"}
        world["ring_courses"] = {"space:town": [self.course(self.square(10, 10, 12, 11))]}
        world["gem_walls"] = {"space:town": dict(self.CURTAIN)}
        R, pieces, _, _ = self.lay(world, edges)
        self.assertTrue(pieces)
        course_keys = sorted(k for k in pieces if k.startswith("ring:"))
        self.assertTrue(course_keys)
        self.assertTrue(all("/street#" in k for k in course_keys), course_keys)

    def test_course_pieces_never_anchor_to_an_open_room_behind_secret_ways_only(self):
        world, edges = town({"main": (10, 10), "street": (11, 10), "hidden": (12, 10)})
        world["frame_rows"] = {rid: [x - 0.5, y - 0.5, 1.0, 1.0, 0, 0.0, 1.0, "----", "open"] for rid, (x, y) in
                               {"main": (10, 10), "street": (11, 10), "hidden": (12, 10)}.items()}
        world["ring"]["open"] = {"main", "street", "hidden"}
        for e in edges:
            if e["key"] == "main:east|street:west":
                e["kind"] = "open"
            if e["key"] == "street:east|hidden:west":
                e.update(kind="drawn", discovery={"secret": True, "secret_a": True, "secret_b": True},
                         door={"secret": True, "face": "a"})
        world["ring_courses"] = {"space:town": [self.course(self.square(10, 10, 13, 11))]}
        world["gem_walls"] = {"space:town": dict(self.CURTAIN)}
        R, pieces, _, _ = self.lay(world, edges)
        keys = sorted(k for k in pieces if k.startswith("ring:"))
        self.assertTrue(keys)
        self.assertFalse([k for k in keys if "/hidden#" in k], "anchored to a room behind a secret way")
        self.assertTrue(all("/main#" in k or "/street#" in k for k in keys), keys)

    def test_the_palisade_is_the_assemblys_wall_at_its_own_scale_cut_only_at_its_ends(self):
        _, _, laid, _ = self.both_sides()
        for room, pieces in laid.items():
            self.assertFalse(self.wall(pieces, "Palisade_Run_Village"), "%s: the old palisade stands beside the new one" % room)
            runs = sorted((p for ps in pieces.values() for p in ps if "Log_Run" in p.mesh), key=lambda p: p.y)
            self.assertEqual([(round(p.y - p.wr, 3), round(p.y + p.wr, 3)) for p in runs], [(152.0, 154.0), (154.0, 158.0), (162.0, 166.0), (166.0, 168.0)], room)
            for p in runs:
                wide, high, deep, low = self.scales(p) if ":cut:" in p.mesh else (2.0 * p.wr / 4.0, p.h / 5.0, p.deep, 0.0)
                self.assertEqual([round(v, 3) for v in (wide, high, deep, low)], [1.0, 1.0, 1.0, 0.0], "%s: %r is stretched" % (room, p.mesh))
                self.assertAlmostEqual(p.x, 151.5, places=3)
                self.assertAlmostEqual(p.z, self.LAND, places=3)

    def test_the_gate_stands_as_its_file_says_in_the_frame_of_either_room(self):
        _, _, laid, _ = self.both_sides()
        for room, pieces in laid.items():
            stood = {name: [(round(p.x, 2), round(p.y, 2), round(p.z - self.LAND, 2)) for p in sorted(self.wall(pieces, "Log_" + name), key=lambda p: -p.y)]
                     for name in ("Frame", "Tower", "Bridge")}
            self.assertEqual(stood, {"Frame": [(151.3, 160.0, 0.0)], "Tower": [(151.5, 162.5, 0.0), (151.5, 157.5, 0.0)], "Bridge": [(151.5, 160.0, 4.7)]}, room)
            self.assertFalse([p.mesh for p in self.wall(pieces, "Log_Leaf")], "a leaf is hung by the way, never laid")

    def floors(self, **floors):
        from bake.edges import doorway_openings
        return mock.patch.object(doorway_openings, "document", return_value={"floors": floors})

    def test_an_assembly_with_its_own_floor_goes_down_whole_and_its_wall_stays(self):
        from bake.side_pieces import model_floor
        stood = {}
        for name, floors in (("none", {}), ("own", {"props/logs/Log_Frame": [0.0, 0.05]}), ("bridge", {"props/logs/Log_Bridge": [0.0, 0.05]})):
            with self.floors(**floors):
                _, _, laid, answer = self.both_sides()
            stood[name] = ({(room, part): [round(p.z, 3) for p in self.wall(pieces, "Log_" + part)] for room, pieces in laid.items() for part in ("Frame", "Tower", "Bridge", "Run")},
                           [answer["hung"]["stands"][f]["foot"] for f in "ab"], [answer["faces"][f]["cover"]["foot"] for f in "ab"])
        self.assertEqual(stood["none"], stood["bridge"], "a floor high over the ground moves nothing")
        (parts, leaves, covers), (low_parts, low_leaves, low_covers) = stood["none"], stood["own"]
        down = 10.0 + surface_rank.offset(model_floor.LAYER) - 0.05 - self.LAND
        self.assertLess(down, 0.0)
        for (room, part), heights in parts.items():
            self.assertTrue(heights, (room, part))
            for before, after in zip(heights, low_parts[room, part], strict=True):
                self.assertAlmostEqual(after - before, 0.0 if part == "Run" else down, delta=0.002, msg=(room, part))
        for before, after in zip(leaves, low_leaves, strict=True):
            self.assertAlmostEqual(after - before, down, delta=0.002)
        self.assertEqual(low_covers, covers)

    def test_an_arch_with_its_own_floor_goes_under_the_street_and_the_wall_closes_over_it(self):
        from bake.shared.grid import RING_SINK
        from bake.side_pieces import model_floor
        laid = {}
        for name, floors in (("none", {}), ("own", {"props/meshy-p1/Gate_Arch": [0.2, 0.3]})):
            world, edges = self.world(course=self.course(self.square(10, 10, 11, 11)))
            next(e for e in edges if e["key"] == "r:south|").update(kind="drawn", portal={"piece": "gate", "look": "model"})
            with self.floors(**floors):
                _, pieces, _, _ = self.lay(world, edges)
            arch, = self.wall(pieces, "Gate_Arch")
            over, = [p for p in self.wall(pieces) if p.lift > 0 and abs(p.x - 160.0) < 0.1 and abs(p.y - self.south_wall_center()) < 1e-3]
            self.assertAlmostEqual(over.z, arch.z + arch.h, places=2)
            laid[name] = (arch.z, over.z + over.h)
        self.assertAlmostEqual(laid["none"][0], 10.0 - RING_SINK, places=3)
        self.assertAlmostEqual(laid["own"][0] + 0.3, 10.0 + surface_rank.offset(model_floor.LAYER), places=3)
        self.assertAlmostEqual(laid["own"][1], laid["none"][1], places=2, msg="the top of the wall stays")

    def test_the_way_hangs_the_assemblys_leaves_in_its_opening_from_both_rooms(self):
        from bake.ways import way_records
        key, views, laid, answer = self.both_sides(secret=False, covered=())
        self.assertEqual((answer["opening"]["width"], answer["opening"]["height"]), (3.4, 4.2))
        self.assertEqual([answer["faces"][f]["cover"] for f in "ab"], [None, None])
        doc = {"sides": {"schema": 1, "rows": {key: json.loads(json.dumps(views["r"][0]["way_sides"][key]))}}}
        way_records.set_walls(doc, {key: answer})
        row = json.loads(json.dumps(doc["sides"]["rows"][key]))
        self.assertEqual([row["faces"][f]["frame"] for f in "ab"], ["space:town", "space:other"], "each room is shown the gate of its own frame")
        self.assertEqual([row["faces"][f]["window"]["width"] for f in "ab"], [3.4, 3.4])
        hung, said = row["leaf"]["hung"], self.ASSEMBLY["leaves"]
        self.assertEqual(row["leaf"]["size"], [3.4, 4.2])
        self.assertEqual((hung["path"], hung["size"], hung["offset"], hung["shade"]), ("res://assets/props/logs/Log_Leaf.glb", [3.4, 4.2, 0.3], said["offset"], ring.SHADE))
        self.assertEqual(hung["leaves"], [said["left"], said["right"]])
        foot = round(surface_rank.offset("frame_land"), 3)
        self.assertEqual(hung["stands"], {"a": {"out": 0.5, "foot": foot, "turned": False}, "b": {"out": -0.5, "foot": foot, "turned": True}})
        for f, bad in (("a", None), ("b", None)):
            with self.assertRaises(ValueError):
                way_records.set_walls(doc, {key: dict(answer, hung=dict(answer["hung"], stands={f: bad}))})
        way_records.set_walls(doc, {key: {k: v for k, v in answer.items() if k != "hung"}})
        self.assertNotIn("hung", doc["sides"]["rows"][key]["leaf"])
        self.assertEqual({len(ps) for ps in laid.values()}, {len(laid["r"]), len(laid["other"])})

    def test_the_unknown_gate_is_one_run_of_the_wall_from_both_rooms(self):
        for covered in (("a", "b"), ("a",), ("b",)):
            key, _, laid, answer = self.both_sides(covered=covered)
            for f, room in (("a", "r"), ("b", "other")):
                cover = answer["faces"][f]["cover"]
                run = next(p for p in self.wall(laid[room], "Log_Run") if ":cut:" not in p.mesh)
                self.assertEqual((cover["of"], cover["turned"], cover["shade"]), ("ring", f == "b", ring.SHADE))
                self.assertTrue(cover["path"].endswith("/Log_Run.glb"), cover["path"])
                self.assertEqual((cover["scale"], cover["width"], cover["height"]), (1.0, 2.0 * run.wr, run.h), "the cover is no run of the wall")
                self.assertAlmostEqual(cover["foot"] + 10.0, run.z, places=3)
                self.assertEqual([abs(v) for v in cover["span"]], [0.0, 1.0] if f == "a" else [1.0, 0.0], "the cover stands out of the wall's own depth")
                ends = sorted(p.y + side * p.wr for p in self.wall(laid[room], "Log_Run") for side in (-1, 1) if abs(p.y + side * p.wr - 160.0) < 2.5)
                self.assertEqual([round(v, 3) for v in ends], [158.0, 162.0], "the cover meets the runs beside it")
                towers = [(p.y - p.wr, p.y + p.wr) for p in self.wall(laid[room], "Log_Tower")]
                self.assertTrue(all(any(lo < end < hi for lo, hi in towers) for end in ends), "a run's end stands free beside the found gate")
            held = {k for pieces in laid.values() for k, ps in pieces.items() if any(p.role == "kit_door" and "Log_" in p.mesh for p in ps)}
            self.assertEqual(self.answered["frame_ways"], dict.fromkeys(held, key))
            self.assertEqual(len(held), 2)
            self.assertFalse([p.mesh for pieces in laid.values() for k in held & set(pieces) for p in pieces[k] if p.role != "kit_door"])
            self.assertEqual(self.answered["concealed_frames"], {key: []})

    def test_the_line_of_the_palisade_belongs_to_it_beyond_the_town_too(self):
        _, views, _ = self.log_gate()
        world, edges = views["other"]
        self.assertEqual(ring.course_way_edges(world, edges), {"other:east|"})
        closed = {"key": "other:east|", "a": "other", "dir_a": "east", "kind": "closed", "kit_a": {"roofed": False}}
        self.assertTrue(ring.course_open_ground(world, closed))
        self.assertFalse(ring.course_open_ground(world, dict(closed, dir_a="west", key="other:west|")))
        self.assertFalse(ring.course_open_ground(world, dict(closed, kit_a={"roofed": True})))
        world["ring"]["frame"]["other"] = "space:third"
        self.assertEqual(ring.course_views(world), [])

    def test_an_assembly_that_does_not_fit_its_course_is_refused(self):
        _, views, _ = self.log_gate()
        world, edges = views["r"]
        self.assertAlmostEqual(ring.gate_half(world["gate_assemblies"]["log-gate"]), 2.0)
        with self.assertRaisesRegex(ValueError, "other-gate.*inside none of its towers"):
            self.assembly(name="other-gate", parts=dict(self.ASSEMBLY["parts"], left={"piece": "tower", "position": [-4.0, 0.0, 0.0]}))
        for bad in ({}, {"other-gate": world["gate_assemblies"]["log-gate"]}):
            with self.assertRaisesRegex(ValueError, "log-gate"):
                self.lay(dict(world, gate_assemblies=bad), edges)
        beside = dict(world["rooms"], next=dict(world["rooms"]["r"], y=9))
        broad = self.assembly(parts=dict(self.ASSEMBLY["parts"], left={"piece": "tower", "position": [-2.5, 0.0, -1.0]}, right={"piece": "tower", "position": [2.5, 0.0, -1.0]},
                                         house={"piece": "tower", "position": [8.0, 0.0, 0.0]}))
        with self.assertRaisesRegex(ValueError, "Log_Tower of the gate log-gate stands in room next"):
            self.lay(dict(world, gate_assemblies={"log-gate": broad}, rooms=beside, ring=dict(world["ring"], town={"r": "space:town"})), edges)
        away = dict(views["other"][0], rooms={"other": dict(world["rooms"].get("other") or {"y": 10, "z": 0, "terrain": "FIELD", "name": "", "text": ""}, x=5)})
        with self.assertRaisesRegex(ValueError, "no room beyond"):
            self.lay(away, [])

    def test_no_wall_piece_stands_on_the_open_side_and_the_palisade_reaches_its_end(self):
        world, edges = self.world(course=None)
        self.logged(world, {"kind": "open", "points": [[9.5, 9.5], [9.5, 10.0]], "reason": "quoted"}, self.palisade([(9.5, 10.0), (9.5, 10.5)]))
        _, pieces, _, _ = self.lay(world, edges)
        palisade = self.wall(pieces, "Log_Run")
        self.assertAlmostEqual(min(p.y - p.wr for p in palisade), 160.0, places=2)
        half = self.wall_half()
        standing = [p for ps in pieces.values() for p in ps if abs(p.x - 152.0) < 2.0 * half and 152.0 + 2.0 * half < p.y < 159.9]
        self.assertEqual(standing, [])

    def scales(self, p):
        name = p.mesh.split(":")
        w, h, d = self.DIMS[name[1].rsplit("/", 1)[-1]]
        y0 = 0.0
        if len(name) > 2:
            w, y0 = float(name[3]), float(name[4])
        return 2.0 * p.wr / w, p.h / (h - y0), p.deep, y0

    def opening_world(self, width, portal):
        world, edges = self.way_world(covered_r=True, portal=portal)
        for face in world["way_sides"]["outside:north|r:south"]["faces"].values():
            face["window"] = {"height": 2.6, "width": width}
        return world, edges

    def test_the_wall_over_a_gate_is_the_walls_own_model_at_its_own_scale_with_its_walk_going_on(self):
        native = ring.WALL_WALK["props/meshy-p1/Wall_Ashlar_Straight"]
        for width in (1.1, 4.0):
            for portal in (True, False):
                with self.subTest(width=width, portal=portal):
                    world, edges = self.opening_world(width, portal)
                    _, pieces, _, _ = self.lay(world, edges)
                    over = [p for p in self.wall(pieces) if p.lift > 0]
                    beside = next(p for p in self.wall(pieces) if p.lift <= 0)
                    self.assertEqual(len(over), 1)
                    sx, sy, sz, y0 = self.scales(over[0])
                    for value in (sx, sy, sz):
                        self.assertAlmostEqual(value, beside.deep, places=2)
                    self.assertAlmostEqual(over[0].z + (native - y0) * sz, beside.z + native * beside.deep, places=2)
                    self.assertAlmostEqual(over[0].z + over[0].h, beside.z + beside.h, places=2)

    def test_an_unknown_stone_gate_is_closed_by_the_ring_wall_through_its_whole_depth(self):
        world, edges = self.opening_world(4.0, True)
        R, pieces, _, _ = self.lay(world, edges)
        answers, _, _ = self.wall_answers(R, pieces, world, edges)
        beside = next(p for p in self.wall(pieces) if p.lift <= 0)
        arch = self.wall(pieces, "Gate_Arch")[0]
        over = next(p for p in self.wall(pieces) if p.lift > 0)
        depth = 2.0 * self.wall_half()
        spans = {"a": [-depth, 0.0], "b": [0.0, depth]}
        for f in "ab":
            cover = answers["outside:north|r:south"]["faces"][f]["cover"]
            self.assertEqual(cover["of"], "ring")
            self.assertTrue(cover["path"].endswith("/Wall_Ashlar_Straight.glb"), cover["path"])
            self.assertAlmostEqual(cover["scale"], beside.deep, places=3)
            self.assertEqual((cover["turned"], cover["shade"]), (f == "a", ring.SHADE))
            self.assertAlmostEqual(cover["width"], 2.0 * arch.wr, places=2)
            self.assertAlmostEqual(cover["foot"] + 10.0, beside.z, places=2)
            self.assertAlmostEqual(cover["foot"] + 10.0 + cover["height"], over.z, places=2)
            for got, want in zip(cover["span"], spans[f], strict=True):
                self.assertAlmostEqual(got, want, places=2)

    def own_kit_wall(self, gap):
        from bake.side_pieces import side_pieces as sp
        from bake.room_rules import wall_kits
        key = "r:south|"
        g = sp.Geo(key, (152.0, 152.0), (168.0, 152.0), (0.0, -1.0), -1.6, 1.6, None)
        wear = {"look": ["", -1.0, "", [1.0, 1.0, 1.0]], "kit": "old_stone", "family": "worked", "pack": wall_kits.packs()["worked"]}
        rec = {"blocker": sp.sk.KIT, "family": "worked", "faces": {"a": dict(wear, cause="building"), "b": dict(wear, cause="stone")}}
        middles = [2.0, 14.0] if gap else [2.0, 6.0, 10.0, 14.0]
        ps = [sp.sk.piece(sp, g, "house_parts/old_stone/wall", "kit_wall", u, 0.0, 4.0, 4.15, 0.0, 0, 0, 0.0, False, 0.6) for u in middles]
        return {"result": {"pieces": {key: ps}, "sides": {key: rec}, "geos": {key: g},
                           "entrances": {key: [0.0, 4.0 + 4.0, "portal", "", {"frame": "none"}]} if gap else {}}}, rec, g

    def test_a_room_with_its_own_gapped_kit_wall_gets_its_own_bay_behind_the_ring_cover(self):
        from bake.side_pieces import side_pieces as sp
        from bake.ways import way_records
        world, edges = self.opening_world(4.0, True)
        R, pieces, _, _ = self.lay(world, edges)
        own, rec, g = self.own_kit_wall(gap=True)
        with mock.patch.dict(sp.sk.TABLE, kit_table(), clear=True):
            answers, _, _ = self.wall_answers(R, pieces, world, edges, framed=[own])
        faces = answers["outside:north|r:south"]["faces"]
        self.assertEqual([faces[f]["cover"]["of"] for f in "ab"], ["ring", "ring"])
        bay = faces["b"]["cover"]["bay"]
        self.assertEqual((bay["of"], bay["family"], bay["kit"], bay["width"], bay["height"]), ("kit", "worked", "old_stone", 8.0, 4.15))
        self.assertEqual(bay["reach"], sp.kit_across(rec, "r:south|", g, "south", 0.0)["reach"])
        self.assertEqual(faces["b"]["cover"]["span"][0], 0.0, "the ring's wall stands outside the bay")
        self.assertNotIn("bay", faces["a"]["cover"], "the ring's own depth fills the outer face's half")
        rows = json.loads(json.dumps(dict(world["way_sides"]["outside:north|r:south"], leaf={"kind": "none"})))
        doc = {"sides": {"schema": 1, "rows": {"outside:north|r:south": rows}}}
        way_records.set_walls(doc, answers)
        self.assertEqual(doc["sides"]["rows"]["outside:north|r:south"]["faces"]["b"]["cover"]["bay"], bay)

    def test_a_whole_kit_wall_or_none_needs_no_bay(self):
        world, edges = self.opening_world(4.0, True)
        R, pieces, _, _ = self.lay(world, edges)
        for framed in ([], [self.own_kit_wall(gap=False)[0]]):
            answers, _, _ = self.wall_answers(R, pieces, world, edges, framed=framed)
            self.assertFalse([f for f in "ab" if "bay" in answers["outside:north|r:south"]["faces"][f]["cover"]])

    def test_a_stone_gate_holds_its_arch_apart_so_it_shows_only_once_known(self):
        world, edges = self.opening_world(4.0, True)
        R, pieces, _, _ = self.lay(world, edges)
        answers, _, _ = self.wall_answers(R, pieces, world, edges)
        self.assertTrue(answers)
        arch_keys = [k for k, ps in pieces.items() if any(p.mesh.endswith("/Gate_Arch") for p in ps)]
        self.assertEqual(len(arch_keys), 1)
        self.assertEqual([p.mesh.rsplit("/", 1)[-1] for p in pieces[arch_keys[0]]], ["Gate_Arch"])
        self.assertEqual(self.answered["frame_ways"], {arch_keys[0]: "outside:north|r:south"})
        self.assertEqual(self.answered["concealed_frames"], {"outside:north|r:south": []})

    def test_a_gate_that_is_no_secret_shows_its_arch_and_wears_no_cover(self):
        world, edges = self.opening_world(4.0, True)
        for face in world["way_sides"]["outside:north|r:south"]["faces"].values():
            face.update(secret=False, covered=False)
        R, pieces, _, _ = self.lay(world, edges)
        answers, _, _ = self.wall_answers(R, pieces, world, edges)
        self.assertEqual(len(self.wall(pieces, "Gate_Arch")), 1)
        self.assertEqual([answers["outside:north|r:south"]["faces"][f]["cover"] for f in "ab"], [None, None])
        self.assertEqual(self.answered["concealed_frames"], {})

    def test_every_wall_model_names_the_walk_its_mesh_has(self):
        root = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets")
        for name, stated in ring.WALL_WALK.items():
            path = os.path.join(root, name + ".glb")
            if not os.path.exists(path):
                self.skipTest("no assets/ here to measure")
            with self.subTest(model=name):
                heights, areas = upward_faces(path)
                near = [float(areas[np.abs(heights - at) <= 0.02].sum()) for at in heights]
                walk = heights[int(np.argmax(near))]
                self.assertAlmostEqual(stated, float(walk), delta=0.02)

    def test_a_course_crossing_a_room_stops_the_plan(self):
        world, edges = self.world(course=self.course([(10.0, 9.5), (10.0, 10.5), (11.5, 10.5), (11.5, 9.5), (10.0, 9.5)]))
        with self.assertRaisesRegex(ValueError, "crosses room r"):
            ring.plan(world, edges)

    def test_a_course_crossing_a_home_stops_the_plan(self):
        world, edges = self.world(course=self.course([(9.5, 9.5), (9.5, 11.5), (11.0, 11.5), (11.0, 9.5), (9.5, 9.5)]))
        world["legend_homes"] = {"r": [(11, 10)]}
        with self.assertRaisesRegex(ValueError, "crosses a home"):
            ring.plan(world, edges)

    def test_a_course_crossing_a_way_stops_the_plan(self):
        world, edges = self.world(course=self.course(self.square(10, 10, 11, 11)))
        edges.append({"key": "r:south|", "a": "r", "dir_a": "south", "kind": "drawn", "stretch": [[10.5, 9.5], [10.5, 10.5]],
                      "door": {"secret": True, "hidden": True}})
        with self.assertRaisesRegex(ValueError, "crosses way"):
            ring.plan(world, edges)

    HOOK = ((9.5, 9.5), (9.5, 11.5), (10.5, 11.5), (10.5, 10.5), (12.5, 10.5))

    def whole(self, handed="alternate", every=2, **changed):
        return self.assembly(**{"wall": {"piece": "run", "length": 4.0, "handed": handed}, "parts": {"arch": {"piece": "arch", "position": [0.0, 0.0, 0.0]}},
                                "tower": {"piece": "post"}, "joint": {"piece": "buttress", "every": every, "forward": 0.5}, **changed})

    def hooked(self, assembly, points=HOOK, gate="b:north|", covered=False, cells=None, towers=()):
        """An open course round two sides of a town of four rooms, a way through it, laid: (pieces, plan rows, counts)."""
        world, edges = self.world(cells or {"a": (10, 10), "b": (11, 10), "c": (12, 10), "d": (10, 11)})
        world["ring_courses"] = {"space:town": [dict(self.course(points, towers=towers), open=True)]}
        world["ring_courses"]["space:town"][0]["parts"][0]["assembly"] = "log-gate"
        world["gate_assemblies"] = {"log-gate": assembly}
        for e in edges:
            if e["key"] == gate:
                e.update(kind="drawn", door={"leaf": "gate"})
        world["way_sides"] = {gate: {"faces": {"a": {"room": gate.split(":")[0], "dir": "north", "secret": covered, "covered": covered, "window": {"height": 2.6, "width": 1.1}}}}}
        R, pieces, counts, _ = self.lay(world, edges)
        return pieces, R["result"]["plan"], counts, (world, edges)

    def along(self, pieces, mesh):
        return sorted((round(p.x, 2), round(p.y, 2)) for ps in pieces.values() for p in ps if p.mesh.startswith("kit:props/logs/%s" % mesh))

    def test_whole_runs_fill_every_side_of_an_open_course_and_leave_the_gates_gap(self):
        for handed in gate_assembly.HANDED:
            with self.subTest(handed=handed):
                pieces, plan, _, _ = self.hooked(self.whole(handed))
                runs = self.along(pieces, "Log_Run")
                west = [(151.5, 152.0 + 4.0 * i + 2.0) for i in range(8)]
                north = [(152.0 + 4.0 * i + 2.0, 184.5) for i in range(4)]
                notch = [(168.5, 168.0 + 4.0 * i + 2.0) for i in range(4)]
                gated = [(168.0 + 4.0 * i + 2.0, 168.5) for i in range(8) if i not in (1, 2)]
                self.assertEqual(runs, sorted(west + north + notch + gated))
                self.assertFalse([p for ps in pieces.values() for p in ps if ":cut:" in p.mesh])
                self.assertEqual((sorted(plan), len(self.along(pieces, "Log_Arch"))), (["b:north|"], 1))
                self.assertFalse(self.wall(pieces, "city-wall-a"))

    def test_runs_are_turned_as_the_assembly_says_and_reach_the_game_mirrored(self):
        from bake.side_pieces import side_kits
        turned = {}
        for handed in gate_assembly.HANDED:
            pieces, _, _, _ = self.hooked(self.whole(handed))
            turned[handed] = {(round(p.x, 1), round(p.y, 1)): p.mesh.endswith(":m") for ps in pieces.values() for p in ps if "Log_Run" in p.mesh}
        self.assertFalse(any(turned["plain"].values()))
        for at, mirrored in turned["alternate"].items():
            for x, y in ((4.0, 0.0), (0.0, 4.0)):
                beside = turned["alternate"].get((round(at[0] + x, 1), round(at[1] + y, 1)))
                self.assertNotEqual(beside, mirrored, "a joint does not meet its own mirror image")
        self.assertEqual({x: m for (x, y), m in turned["from_gate"].items() if y == 168.5}, {170.0: True, 182.0: False, 186.0: False, 190.0: False, 194.0: False, 198.0: False})
        mesh = side_kits.mesh_name("props/logs/Log_Run", True)
        side_kits.PROPS["props/logs/Log_Run"] = 0.0
        rows = side_kits.table([mesh, side_kits.mesh_name("props/logs/Log_Run")])["meshes"]
        self.assertEqual([rows[name]["mirror"] for name in sorted(rows)], [False, True])

    def test_joint_pieces_stand_clear_of_towers_and_gates(self):
        for every in (1, 2):
            pieces, _, _, _ = self.hooked(self.whole(every=every))
            joints, posts, arch = self.along(pieces, "Log_Buttress"), self.along(pieces, "Log_Post"), self.along(pieces, "Log_Arch")[0]
            self.assertTrue(joints)
            for x, y in joints:
                self.assertGreaterEqual(min(math.dist((x, y), post) for post in posts), ring.JOINT_CLEAR)
                self.assertGreater(abs(x - arch[0]) + abs(y - arch[1]), 4.0 + ring.JOINT_CLEAR)
        self.assertEqual({p.role for ps in pieces.values() for p in ps if "Log_Buttress" in p.mesh}, {"kit_seam"}, "a joint's piece takes no run's place")

    def test_towers_stand_at_corners_as_the_assembly_says_and_at_an_open_courses_free_ends(self):
        outer, inner = [(151.5, 184.5), (168.5, 184.5)], [(168.5, 168.5)]
        ends = [(151.5, 153.0), (199.0, 168.5)]
        self.assertEqual(self.along(self.hooked(self.whole())[0], "Log_Post"), sorted(outer + ends))
        self.assertEqual(self.along(self.hooked(self.whole(corners="all"))[0], "Log_Post"), sorted(outer + inner + ends))
        housed = {"a": (10, 10), "b": (11, 10), "c": (12, 10), "d": (10, 11), "house": (9, 9)}
        self.assertEqual(self.along(self.hooked(self.whole(), cells=housed)[0], "Log_Post"), sorted([*outer, ends[1]]), "a tower stands in the house the wall ends at")
        self.assertIn((151.5, 168.0), self.along(self.hooked(self.whole(), towers=[(9.5, 10.5)])[0], "Log_Post"))
        with self.assertRaisesRegex(ValueError, "stands on none of its walls"):
            self.hooked(self.whole(), towers=[(11.5, 9.5)])

    def test_a_side_or_a_gate_that_whole_runs_do_not_fit_is_refused(self):
        with self.assertRaisesRegex(ValueError, "runs of its wall"):
            self.hooked(self.whole(), points=(*self.HOOK[:-1], (12.4, 10.5)))
        self.hooked(self.assembly(), points=(*self.HOOK[:-1], (12.4, 10.5)))
        with self.assertRaisesRegex(ValueError, "no joint of its"):
            self.hooked(self.whole(), points=((9.5, 9.5), (9.5, 11.5), (10.625, 11.5), (10.625, 10.5), (12.625, 10.5)), cells={"a": (10, 10), "b": (11, 10), "c": (12, 10)})

    def test_a_covered_gate_whose_gap_one_run_does_not_close_is_refused(self):
        _, plan, _, _ = self.hooked(self.whole())
        self.assertIsNone(plan["b:north|"]["cover_wall"])
        with self.assertRaisesRegex(ValueError, "closes no gap of 8.00"):
            self.hooked(self.whole(), covered=True)
        _, plan, _, _ = self.hooked(self.assembly(), covered=True)
        self.assertTrue(plan["b:north|"]["cover_wall"])

    def test_a_room_of_the_town_outside_its_wall_stops_the_plan(self):
        world, edges = self.world({"r": (10, 10), "lost": (10, 11)}, course=dict(self.course([(9.5, 9.5), (9.5, 10.5), (10.5, 10.5)]), open=True))
        with self.assertRaisesRegex(ValueError, "room lost of the town on the outer side"):
            ring.plan(world, edges)

    def test_an_open_course_opens_only_the_sides_on_its_wall(self):
        _, _, _, (world, _) = self.hooked(self.whole())
        closed = {"b": "", "kind": "closed", "kit_a": {"roofed": False}}
        self.assertTrue(ring.course_open_ground(world, dict(closed, key="a:west|", a="a", dir_a="west")))
        self.assertFalse(ring.course_open_ground(world, dict(closed, key="a:south|", a="a", dir_a="south")))

    def test_the_ring_is_laid_on_the_lowest_deck_only(self):
        _, _, _, (world, edges) = self.hooked(self.whole())
        self.assertFalse(self.lay(dict(world, deck=1), edges)[0].get("course"))
        world["frame_rows"] = {"a": [9.5, 9.5, 1.0, 1.0, 0, 0.0], "b": [10.5, 9.5, 1.0, 1.0, 0, 4.6], "c": [11.5, 9.5, 1.0, 1.0, 1, 0.0]}
        self.assertEqual([rid for rid in "abcd" if ring.course_storey(world, rid)], ["a", "d"])

    def test_ring_gate_faces_match_between_step_5_and_step_7s(self):
        from bake.inputs import ring_course
        key = "r:west|out:east"

        def run_case(beyond="", assembly=True, leafless_b=False):
            world, edges = town({"r": (10, 10)}, others={"out": (9, 10)})
            world["ring"]["frame"]["out"] = beyond or "world"
            world["gem_walls"] = {"space:town": dict(self.CURTAIN)}
            world["frame_rows"] = {"r": [9.5, 9.5, 1.0, 1.0, 0], "out": [8.5, 9.5, 1.0, 1.0, 0]}
            edges = [e for e in edges if {e["a"], e.get("b")} != {"r", "out"}]
            edges.append({"key": key, "a": "r", "b": "out", "dir_a": "west", "dir_b": "east", "kind": "drawn",
                          "door": {"leaf": "palisade_gate"}})
            if assembly:
                self.logged(world, self.palisade([(9.5, 9.5), (9.5, 10.5)], **({"beyond": beyond} if beyond else {})))
            else:
                world["ring_courses"] = {"space:town": [self.course(self.square(10, 10, 11, 11))]}
            row = {"key": key, "leaf": {"kind": "palisade_gate"},
                   "faces": {"a": {"room": "r", "dir": "west", "secret": False, "covered": False, "window": {"height": 2.6, "width": 1.1}},
                             "b": {"room": "out", "dir": "east", "secret": False, "covered": False,
                                   "leafless": leafless_b, "window": {"height": 2.6, "width": 1.1}}}}
            world["way_sides"] = {key: row}
            R, pieces, _, _ = self.lay(world, edges)
            answers, _, _ = self.wall_answers(R, pieces, world, edges)
            step7s = tuple(sorted(((answers.get(key) or {}).get("hung") or {}).get("stands") or ()))
            frames = {"space:town": {"rooms": {"r": [9.5, 9.5, 1.0, 1.0, 0]}}}
            if beyond:
                frames[beyond] = {"rooms": {"out": [8.5, 9.5, 1.0, 1.0, 0]}}
                self.assertTrue(ring_course.walls_on_face(world["ring_courses"], beyond, [8.5, 9.5, 1.0, 1.0, 0], "east"))
            step5 = ring_course.gate_faces(row, ring_course.frame_rooms(frames), world["ring_courses"])
            return step5, step7s

        for name, kw, expected in (
            ("both_faces", {"assembly": True}, ("a", "b")),
            ("one_leafless", {"assembly": True, "leafless_b": True}, ("a",)),
            ("no_assembly", {"assembly": False}, ()),
            ("neighbouring_town", {"beyond": "space:west", "assembly": True}, ("a", "b")),
        ):
            with self.subTest(case=name):
                step5, step7s = run_case(**kw)
                self.assertEqual(step5, expected)
                self.assertEqual(step7s, expected)
                self.assertEqual(step5, step7s)


class FrameCourseSidePass(unittest.TestCase):
    FRAME = "space:test-town"
    DIMS = TownCourse.DIMS

    def setUp(self):
        from bake.side_pieces import side_kits
        box = mock.patch.object(side_kits, "box", side_effect=self.box)
        props = mock.patch.dict(side_kits.PROPS)
        table = mock.patch.dict(side_kits.TABLE, {}, clear=True)
        box.start()
        props.start()
        table.start()
        self.addCleanup(box.stop)
        self.addCleanup(props.stop)
        self.addCleanup(table.stop)

    def box(self, file):
        w, h, d = self.DIMS.get(file.rsplit("/", 1)[-1], (4.0, 4.0, 1.0))
        return ([-w / 2.0, 0.0, -d / 2.0], [w / 2.0, h, d / 2.0])

    def test_a_frame_with_a_stone_course_runs_the_side_pass_with_no_failures(self):
        from collections import defaultdict
        from bake.coarse_plan import plan_world as pw
        from bake.side_pieces import hold_proofs, side_frames as sf
        rooms, edges, facts = {}, [], {}
        for i in range(2):
            for j in range(2):
                rid = "r%d%d" % (i, j)
                rooms[rid] = [99.5 + i, 49.5 + j, 1.0, 1.0, 0, 0.0, 1.0, "----"]
                facts[rid] = {"x": 100 + i, "y": 50 + j, "z": 0, "terrain": "CITY", "region": "r", "name": "A Street", "text": "", "sky": "open"}
                for side in ("north", "south", "east", "west"):
                    edges.append({"a": rid, "b": "", "dir_a": side, "dir_b": "", "kind": "closed", "key": "%s:%s|" % (rid, side),
                                  "closure_a": {"kind": "none"}})
        table = {"frames": {self.FRAME: {"kind": "portal", "rooms": rooms}}, "edges": edges}
        world = pw.make_world(facts)
        world["ring_courses"] = {self.FRAME: [{"parts": [{"kind": "stone", "points": [[99.5, 49.5], [99.5, 51.5], [101.5, 51.5], [101.5, 49.5], [99.5, 49.5]],
                                                            "reason": "quoted"}], "towers": []}]}
        world["gem_walls"] = {self.FRAME: dict(TownCourse.CURTAIN)}
        world["way_sides"] = {}
        world["ring"] = town_ring.towns(table, world["rooms"], None)
        edges_of = defaultdict(list)
        for e in edges:
            edges_of[e["a"]].append(e)
        result = sf.lay_storey(world, rooms, sorted(rooms), edges_of, frozenset(), 0, ())
        self.assertIsNotNone(result)
        self.assertTrue([k for k, ps in result["pieces"].items() if k.startswith("ring:") and ps])
        self.assertTrue(any(v == hold_proofs.TOWN_OPEN for v in result["held"].values()))
        self.assertEqual(result["failures"]["T0"], [])
        self.assertEqual(result["failures"]["T1"], [])
        self.assertEqual(result["failures"]["T9"], [])

    def test_every_course_piece_stands_on_levelled_town_ground(self):
        from collections import defaultdict
        from bake.coarse_plan import plan_world as pw
        from bake.shared.grid import RING_SINK
        from bake.side_pieces import frame_land as fl, side_frames as sf
        rooms, edges, facts = {}, [], {}
        for i in range(2):
            for j in range(2):
                rid = "r%d%d" % (i, j)
                rooms[rid] = [99.5 + i, 49.5 + j, 1.0, 1.0, 0, 0.0, 1.0, "----"]
                facts[rid] = {"x": 100 + i, "y": 50 + j, "z": 0, "terrain": "CITY", "region": "r", "name": "A Street", "text": "", "sky": "open"}
                for side in ("north", "south", "east", "west"):
                    edges.append({"a": rid, "b": "", "dir_a": side, "dir_b": "", "kind": "closed", "key": "%s:%s|" % (rid, side),
                                  "closure_a": {"kind": "none"}})
        rows = dict(rooms)
        rows["low"] = [99.5, 49.5, 1.0, 1.0, -1, 0.0, 1.0, "----"]
        facts["low"] = {"x": 100, "y": 50, "z": -1, "terrain": "CITY", "region": "r", "name": "A Cellar", "text": "", "sky": "roofed"}
        course = {"parts": [{"kind": "stone", "points": [[94.5, 44.5], [94.5, 54.5], [104.5, 54.5], [104.5, 44.5], [94.5, 44.5]],
                             "reason": "quoted"}], "towers": []}
        table = {"frames": {self.FRAME: {"kind": "portal", "rooms": rooms}}, "edges": edges}
        world = pw.make_world(facts)
        world["ring_courses"] = {self.FRAME: [course]}
        world["gem_walls"] = {self.FRAME: dict(TownCourse.CURTAIN)}
        world["way_sides"] = {}
        world["ring"] = town_ring.towns(table, world["rooms"], None)
        edges_of = defaultdict(list)
        for e in edges:
            edges_of[e["a"]].append(e)
        land = fl.make(rows, facts=facts, town_courses=[course])
        result = sf.lay_storey(world, rooms, sorted(rooms), edges_of, frozenset(), 0, (), land=land)
        self.assertIsNotNone(result)
        ring_ps = [p for k, ps in result["pieces"].items() if k.startswith("ring:") for p in ps]
        self.assertTrue(ring_ps)
        floor = 0.0
        for p in ring_ps:
            self.assertGreaterEqual(p.z + p.h, floor + p.h - RING_SINK - 1e-6, (p.mesh, p.z, p.h))
