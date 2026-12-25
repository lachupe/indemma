"""The roads that run into a site drawn beside its rooms (FIX.1591, the user, on Bree's miniature: "it goes INTO the city. There will be the most
used track of it"): bake/paint/site_roads.py, painted by surface_paint.py, worn by road_surfaces.used_most().
  - Made-up town: the road of the room at the gate runs unbroken and at its whole width to the opening in the town's outer line, or to the outer
    lip of a ditch that runs whole before it, painted there over the bridge's whole width, and follows the site's row when its line, its gate or its scale moves;
  - two roads into one town stay two; an unmarked walk, a secret way and a way whose opening nothing proves are painted as before;
  - the road into a town is worn deeper than an earth road of the country, stone and gravel stay what they are, and no land beside it takes
    another way for that;
  - Shipped: the same over every site of data/overlays/gems_hand.json on the last baked world and the map (skipped without them).

    python3 -m unittest tests.test_town_roads
"""
from __future__ import annotations

import copy
import json
import math
import os
import sys
import types
import typing
import unittest
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))

import gem_fit  # noqa: E402

from bake.inputs import hand_layers  # noqa: E402
from bake.paint import site_roads  # noqa: E402
from bake.paint import surface_paint as sp  # noqa: E402
from bake.shared import cover_codecs as cc  # noqa: E402
from bake.shared import ctx  # noqa: E402
from bake.shared.ctx import pt_of  # noqa: E402
from bake.sockets import socket_bed as sbed  # noqa: E402
from bake.sockets import socket_fit  # noqa: E402
from bake.surface import road_surfaces as rs  # noqa: E402
from bake.surface.surface_plates import RectIndex  # noqa: E402

CELL = 16.0
UNIT = 2.0
ROAD = ("EXIT", "ROAD")
BRIDGE_HALF = 0.92
EDGE = 255.0 / sp.PATH_RANGE


def room(i, x, exits, terrain="ROAD"):
    return {"id": i, "name": "Road", "terrain": terrain, "desc": "", "cls": "road" if terrain == "ROAD" else "field", "kind": "blob", "f": 10.0,
            "rect": (x - 0.5, -0.5, 1.0, 1.0), "cx": float(x), "cy": 0.0, "realised": False, "exits": exits}


def country(flags=ROAD, terrain="ROAD"):
    """A road from the west (1, 2) and one from the east (4, 3) to a town in the cell between 2 and 3, whose rooms 8 and 9 are its own."""
    return {"1": room("1", 3, [("east", ["2"], ROAD)]), "2": room("2", 4, [("west", ["1"], ROAD), ("east", ["9"], flags)], terrain),
            "3": room("3", 6, [("west", ["8"], ROAD), ("east", ["4"], ROAD)]), "4": room("4", 7, [("west", ["3"], ROAD)])}


def town(**more):
    row = {"id": "gem.town", "socket": "land", "gem": "instance_front", "space": "space:town", "rooms": {"mume:2": "away", "mume:3": "away"},
           "cells": [[5, 0]], "size": [15.0, 15.0], "turn": 0, "base": "pad", "level": "way", "share": "auto", "settlement": True,
           "enclosure": {"kind": "hedge", "inset": 1.5, "gate_width": 2.4, "open": []},
           "exits": [{"key": "2 east", "side": "W", "way": "gate", "size": "large", "leaf": "none", "main": True},
                     {"key": "3 west", "side": "E", "way": "gate", "size": "large", "leaf": "none"}]}
    row.update(more)
    return row


def laid(rooms, rows, id_of):
    """(sockets, laid rows) of gems_hand.json `rows` on `rooms`, as the surface step lays them."""
    sockets, _refused = sbed.resolve(rows, id_of, sbed.gem_pieces())
    rooms = copy.deepcopy(rooms)
    return sockets, sbed.lay(rooms, {i: {"reach": 0.0, "kind": "blob", "f": r["f"], "tilt": (0, 0), "rects": [], "clip": (7.0,) * 4} for i, r in rooms.items()}, sockets)


def context(rooms, sockets, rows):
    """The paint's context: every pair of `rooms` side by side and every room before a laid site walked in a straight line."""
    beds, plates, walks = {}, {}, []
    for i, r in rooms.items():
        plates[i] = dict(zip(("ci", "cj"), pt_of(r["cx"], r["cy"]), strict=True))
        walks += [{"a": i, "b": t, "touching": True} for _d, targets, _f in r["exits"] for t in targets if t in rooms and int(i) < int(t)]
    for row in rows:
        if row.get("laid") and row.get("bed"):
            beds[row["bed"]] = {"id": row["bed"], "name": "bed", "terrain": "ROAD", "cls": "road", "kind": "bed", "by_way": bool(row.get("by_way")),
                                "exits": [(a["direction"], [a["room"]], ["EXIT"]) for a in row["approaches"]]}
            plates[row["bed"]] = dict(zip(("ci", "cj"), pt_of(*row["centre"]), strict=True))
            walks += [{"a": row["bed"], "b": a["room"], "touching": True} for a in row["approaches"] if a["room"] in rooms]
    return types.SimpleNamespace(rooms=rooms, bridges={}, beds=beds, corridor_records=walks, plate_by_id=plates, index=RectIndex(rooms),
                                 site_roads=site_roads.roads_into(sockets, rows, rooms, sp.PATH_HALF))


def at_gate(paths, road):
    """The painted path that ends at `road`'s entrance, that end last: (its line in units from the entrance, its half widths)."""
    end = np.array(pt_of(*road["at"]))
    for path in paths:
        line, half = path["line"], path["half"]
        for turned in (False, True):
            tip = line[::-1] if turned else line
            if math.hypot(*(tip[-1] - end)) * UNIT < 0.05:
                return (tip - end) * UNIT, half[::-1] if turned else half
    return None


def painted(C, road, reach=8):
    """paint.bin's path distance at the points round `road`'s entrance, as surface_paint.paint_tile() writes it: [(units on from the entrance towards
    the site, units across, the byte: under EDGE is road)]."""
    i, j = pt_of(*road["at"])
    window = (int(j) - reach, int(j) + reach + 2, int(i) - reach, int(i) + reach + 2)
    C.plates, C.rivers, C.paint_paths, C.paint_area = [], None, sp.paint_paths(C), window
    C.paint_class_fine = np.zeros((window[1] - window[0], window[3] - window[2]), np.float32)
    C.paint_land = np.broadcast_to(np.float32(0.0), (window[1] + 1, window[3] + 1))
    with mock.patch.object(sp.ctx, "fork_context", return_value=C):
        _window, points, _ways = sp.paint_tile((window, [], range(len(C.paint_paths))))
    rows, columns = np.mgrid[window[0]:window[1], window[2]:window[3]]
    east, north = (columns - i) * UNIT, (j - rows) * UNIT
    x, y = road["out"]
    return list(zip((-east * x - north * y).ravel(), (east * -y + north * x).ravel(), points[..., 1].ravel().tolist(), strict=True))


class OnTheBox(unittest.TestCase):
    BOX: typing.ClassVar = {"west": -500, "east": 500, "north": 500, "south": -500}

    def setUp(self):
        state = ctx.fork_context()
        self.addCleanup(state.install, state.snapshot())
        state.box = self.BOX


class Town(OnTheBox):
    def build(self, rooms=None, edit=None, **more):
        rooms = rooms or country()
        sockets, rows = laid(rooms, [town(**more)], {"mume:2": "2", "mume:3": "3"})
        self.assertTrue(rows[0]["laid"], rows[0]["reason"])
        if edit:
            edit(sockets[0], rows[0])
        C = context(rooms, sockets, rows)
        return C, rows[0], {road["room"]: road for road in C.site_roads.values()}

    def reaches(self, C, road):
        found = at_gate(sp.paint_paths(C), road)
        self.assertIsNotNone(found, "no painted way ends at the entrance of %s" % road)
        line, half = found
        self.assertLess(float(np.hypot(*np.diff(line, axis=0).T).max()), UNIT, "a gap in the road")
        last = np.hypot(line[:, 0], line[:, 1]) <= CELL
        self.assertGreaterEqual(float(half[last].min()), sp.PATH_HALF["road"] * sp.PATH_WIDTH_FLOOR - 1e-6, "the road draws together before the gate")

    def test_the_road_runs_on_to_the_opening_on_both_sides(self):
        C, row, roads = self.build()
        self.assertEqual(sorted(roads), ["2", "3"])
        for rid, sign in (("2", -1.0), ("3", 1.0)):
            self.reaches(C, roads[rid])
            line = row["enclosure"]["lines"][{"2": "west", "3": "east"}[rid]] * row["scale"]
            self.assertAlmostEqual((roads[rid]["at"][0] - row["centre"][0]) * CELL, sign * line, places=2)

    def test_the_paint_is_road_over_the_gates_width_up_to_the_opening_and_over_the_bridge_at_a_ditch(self):
        C, row, roads = self.build(ditch={"side": ["south", "east"], "width": 1.2, "depth": 2.2})
        points = np.arange(UNIT / 2.0, row["half"][0], UNIT)
        lip = float(points[socket_fit.ditch_part(row, points, np.zeros_like(points)) > 0].max()) + UNIT
        lines = {"2": 0.0, "3": (roads["3"]["at"][0] - row["centre"][0]) * CELL - lip}
        for rid, wide in (("2", row["enclosure"]["gate_width"] * row["scale"] / 2.0), ("3", BRIDGE_HALF)):
            with self.subTest(rid):
                wide = max(wide, UNIT / 2.0)
                here = [p for p in painted(C, roads[rid]) if abs(p[1]) <= wide and -CELL / 2.0 <= p[0] <= lines[rid] + 1e-6]
                self.assertGreaterEqual(max(p[0] for p in here), lines[rid] - UNIT)
                self.assertEqual([p for p in here if p[2] >= EDGE], [], "grass on the way in")

    def test_two_roads_into_one_town_stay_two(self):
        C, row, _roads = self.build()
        for path in sp.paint_paths(C):
            self.assertLessEqual(len({"2", "3"} & {node for node, _i in path["nodes"]}), 1)

    def test_a_changed_row_moves_the_end_of_the_road(self):
        _C, row, before = self.build()
        x = before["2"]["at"][0]

        def nearer(_socket, laid_row):
            laid_row["enclosure"]["lines"]["west"] -= 1.5
        C, _row, after = self.build(edit=nearer)
        self.assertAlmostEqual((after["2"]["at"][0] - x) * CELL, 1.5 * row["scale"], places=2)
        self.reaches(C, after["2"])

        def beside(_socket, laid_row):
            next(a for a in laid_row["approaches"] if a["room"] == "2")["at"] = [4.5, 0.125]
        C, _row, after = self.build(edit=beside)
        self.assertAlmostEqual(after["2"]["at"][1], 0.125, places=4)
        self.reaches(C, after["2"])

    def test_a_way_the_hand_marks_a_road_runs_in_as_a_marked_one_and_no_other_unmarked_way_does(self):
        def marked(socket, _row):
            next(e for e in socket["exits"] if e["room"] == "2")["road"] = True
        rooms = country(flags=("EXIT",), terrain="CITY")
        C, _row, roads = self.build(rooms=rooms)
        self.assertNotIn("2", roads)
        C, _row, roads = self.build(rooms=country(flags=("EXIT",), terrain="CITY"), edit=marked)
        self.assertIn("2", roads)
        self.assertEqual(roads["2"]["way"], "road")
        self.reaches(C, roads["2"])

    def test_the_hands_road_mark_on_an_exit_is_true_or_false(self):
        from bake.inputs import hand_layers
        entry = {"key": "2 east", "side": "W", "way": "gate", "size": "large", "leaf": "none"}
        self.assertEqual(hand_layers.exits_fault([dict(entry, road=True)]), "")
        self.assertIn("road is not true or false", hand_layers.exits_fault([dict(entry, road="yes")]))

    def test_a_ditch_with_no_gap_ends_the_road_at_its_outer_lip(self):
        C, row, roads = self.build(ditch={"side": ["west", "south", "east"], "width": 1.2, "depth": 2.2, "gaps": [["west", -3.0, 3.0]]})
        self.reaches(C, roads["2"])
        self.reaches(C, roads["3"])
        self.assertAlmostEqual((row["centre"][0] - roads["2"]["at"][0]) * CELL, row["enclosure"]["lines"]["west"] * row["scale"], places=2)
        tip = (roads["3"]["at"][0] - row["centre"][0]) * CELL - sp.PATH_HALF["road"]
        points = np.arange(UNIT / 2.0, row["half"][0], UNIT)
        dug = points[socket_fit.ditch_part(row, points, np.zeros_like(points)) > 0]
        self.assertGreater(len(dug), 0)
        self.assertGreaterEqual(tip, float(dug.max()))
        self.assertLessEqual(tip, float(dug.max()) + UNIT + 1e-6)

    def test_ways_that_are_no_known_road_are_painted_as_before(self):
        def hide(socket, _row):
            socket["hidden"] = [["2", "east"]]

        def unproven(_socket, row):
            row["enclosure"]["gates"] = []
        cases = {"secret": {"edit": hide}, "unmarked": {"rooms": country(flags=("EXIT",))}, "unproven": {"edit": unproven}}
        for name, case in cases.items():
            with self.subTest(name):
                C, _row, roads = self.build(**case)
                self.assertNotIn("2", roads)
                pads = set(C.beds)
                self.assertFalse([w for w in sp.painted_walks(C) if {w["a"], w["b"]} & pads and "2" in (w["a"], w["b"])])


class MostUsed(unittest.TestCase):
    def site(self, rid, is_town=True):
        return {"room": rid, "town": is_town, "cell": [5, 0]}

    def test_the_road_into_a_town_is_worn_deeper_than_the_country_roads(self):
        for road in (("dirt", "worn", "reading"), ("dirt", "kept", "road"), ("grassy", "overgrown", "words")):
            roads = {"1": road, "2": road}
            towns = rs.used_most(roads, [self.site("2")])
            self.assertEqual(roads["1"], road)
            self.assertEqual(roads["2"][:2], ("rutted", "worn"))
            self.assertEqual(towns, {(5, 0): roads["2"]})
            self.assertGreater(cc.ROAD_ROWS["rutted"][7], cc.ROAD_ROWS[road[0]][7])

    def test_the_wear_changes_the_cells_of_the_road_and_the_town_and_none_beside_them(self):
        box, shape = {"west": 0, "north": 5}, (11, 11)
        placed = [("1", (3, 5), 0), ("2", (4, 5), 0), ("3", (6, 7), 0), ("4", (9, 9), 0)]
        roads = {"1": ("dirt", "worn", "road"), "2": ("dirt", "worn", "road"), "3": ("cobbles", "worn", "words"), "4": ("grassy", "kept", "words")}
        before = rs.cells(placed, roads, shape)
        after = rs.way_cells(placed, dict(roads), json.loads(json.dumps([self.site("2")])), box, shape)
        self.assertEqual(set(after), set(before) | {(5, 5)})
        self.assertEqual({cell for cell in after if after[cell] != before.get(cell)}, {(4, 5), (5, 5)})
        self.assertEqual(after[(4, 5)], (cc.ROAD_SURFACES.index("rutted"), cc.ROAD_CONDITIONS.index("worn")))
        self.assertEqual(rs.way_cells(placed, dict(roads), [], box, shape), before)

    def test_stone_gravel_and_ruin_stay_and_a_site_that_is_no_town_wears_nothing(self):
        for road in (("flagstones", "worn", "floor"), ("gravel", "worn", "terrain"), ("broken", "ruined", "reading")):
            roads = {"2": road}
            rs.used_most(roads, [self.site("2")])
            self.assertEqual(roads["2"], road)
        roads = {"2": ("dirt", "kept", "road")}
        self.assertEqual(rs.used_most(roads, [self.site("2", False)]), {})
        self.assertEqual(roads["2"], ("dirt", "kept", "road"))


@unittest.skipUnless(gem_fit.world_ready(), "no baked world in data/world (tools/store.sh pull): no sites to lead a road to")
class Shipped(OnTheBox):
    def test_every_marked_road_into_a_site_reaches_its_entrance(self):
        rooms, id_of = gem_fit.load_rooms()
        sockets, rows = laid(rooms, hand_layers.gems(), id_of)
        whole = gem_fit.map_rooms()
        socket_fit.give_hidden(sockets, whole)
        by_id = {s["id"]: s for s in sockets}
        wanted, secret = set(), set()
        for row in rows:
            for way in row.get("approaches") or () if row.get("laid") and row.get("bed") else ():
                socket = by_id[row["id"]]
                for entry in (e for e in socket.get("exits") or () if str(e["room"]) == way["room"] and not way["climb"]):
                    flags = next((f for d, _t, f in whole[way["room"]]["exits"] if d == entry["direction"]), ())
                    if "ROAD" not in flags or way["room"] not in rooms:
                        continue
                    gate = any(str(g["room"]) == way["room"] for g in (row.get("enclosure") or {}).get("gates") or ())
                    if [way["room"], entry["direction"]] in [list(h) for h in socket.get("hidden") or ()] or "HIDDEN" in flags:
                        secret.add((row["bed"], way["room"]))
                    elif gate:
                        wanted.add((row["bed"], way["room"]))
        near = {i for _bed, i in wanted}
        near |= {t for i in near for _d, targets, _f in rooms[i]["exits"] for t in targets if t in rooms}
        C = context({i: rooms[i] for i in near}, sockets, [r for r in rows if r.get("bed") in {bed for bed, _i in wanted}])
        roads = {(road["bed"], road["room"]): road for road in C.site_roads.values()}
        self.assertEqual(sorted(wanted - set(roads)), [], "a marked road to a site's gate that ends before it")
        everywhere = site_roads.roads_into(sockets, rows, rooms, sp.PATH_HALF)
        self.assertEqual(sorted(secret & {(road["bed"], road["room"]) for road in everywhere.values()}), [], "a road drawn to a secret way")
        paths = sp.paint_paths(C)
        for key in sorted(wanted):
            found = at_gate(paths, roads[key])
            self.assertIsNotNone(found, "no painted way reaches %s" % (roads[key],))
            line, half = found
            self.assertLess(float(np.hypot(*np.diff(line, axis=0).T).max()), UNIT)
            last = np.hypot(line[:, 0], line[:, 1]) <= CELL / 2.0
            self.assertGreaterEqual(float(half[last].min()), sp.PATH_HALF[roads[key]["way"]] * sp.PATH_WIDTH_FLOOR - 1e-6, roads[key])
            here = [p for p in painted(C, roads[key]) if abs(p[1]) <= 0.5 * sp.PATH_HALF[roads[key]["way"]] and -CELL / 2.0 <= p[0] <= 0.0]
            self.assertTrue(here)
            self.assertEqual([p for p in here if p[2] >= EDGE], [], "grass on the road into %s" % (roads[key],))


if __name__ == "__main__":
    unittest.main()
