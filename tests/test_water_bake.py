"""Checks bake/water/water_bake.py, the solved surface's water (render step R4, docs/tasks/archive/height-field/r4.md; render.md section 4.6):

  - on a made-up map (three rooms of a river, two at one floor and one 2.5 lower, a lake of four rooms, land round them, a hand
    course out of the river's last room): the two rooms at one floor are one reach, the lower one another; the step between them
    is a chain of cascades along the walk between them (one fall where a room's name says so); the lake is one reach of kind lake; every water point lies under its level, most of them by the bed's least depth (the shore
    rises to the level), and no dry point beside the water lies under the level (no water running out under an edge);
    the water rooms' plates are marked with their level in surface.json and the land under their middles is the bed;
  - the shipped bake (data/world water.json, water.bin, height_fine.bin, when the grid is there): the same checks over the map, as
    the bake wrote them, and the levels of rooms joined by a FLOW exit never rise downstream.

    python3 -m unittest tests.test_water_bake
"""
# reads: world
import copy
import json
import math
import os
import sys
import unittest
import zlib

import numpy as np

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
from bake.land import sea_rules
from bake.shared import world_io
from bake.surface import surface_bake as sb  # noqa: E402
from bake.water import water_bake as wb
from bake.water import water_ends as we  # noqa: E402
from bake.water import water_verdict as wv  # noqa: E402

WORLD = os.path.join(ROOT, "data", "world")


def room(i, x, y, terrain, f, exits=(), name="room"):
    return {"id": i, "x": x, "y": y, "terrain": terrain, "f": f, "exits": list(exits), "sides": "FFFF", "name": name}


def steps_between(doc, upper, lower):
    """The chain of steps from reach `upper` down to reach `lower` (each step's upper the last one's lower, the smallest step first): [step]
    or []."""
    by_upper = {}
    for s in doc["steps"]:
        by_upper.setdefault(s["upper"], []).append(s)
    chain, at, seen = [], upper, set()
    while at != lower and at not in seen:
        seen.add(at)
        nxt = sorted(by_upper.get(at, []), key=lambda s: s["drop"])
        if not nxt:
            return []
        chain.append(nxt[0])
        at = nxt[0]["lower"]
    return chain if at == lower else []


class MadeUp(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        box = {"west": 0, "east": 23, "south": 0, "north": 11}
        rooms = [room("1", 4, 5, "WATER", 30.0, [("east", ["2"], ["FLOW"])]),
                 room("2", 5, 5, "WATER", 30.0, [("east", ["3"], ["FLOW"]), ("west", ["1"], [])]),
                 room("3", 6, 5, "WATER", 27.5, [("west", ["2"], [])]),
                 room("4", 4, 6, "FIELD", 33.0), room("5", 5, 6, "FIELD", 33.0), room("6", 6, 6, "FIELD", 31.0),
                 room("7", 4, 4, "FIELD", 33.0), room("8", 5, 4, "FIELD", 33.0), room("9", 6, 4, "FIELD", 31.0),
                 room("10", 15, 5, "WATER", 20.0), room("11", 16, 5, "WATER", 20.0), room("12", 15, 6, "WATER", 20.0),
                 room("13", 16, 6, "WATER", 20.0), room("14", 14, 5, "FIELD", 23.0), room("15", 17, 6, "FIELD", 23.0)]
        course = {"id": "T.1", "points": [(6.4, 5.0), (7.5, 5.0), (9.0, 5.0)], "width": 0.5}
        cls.box = box
        cls.result = sb.build(sb.synthetic(box, rooms, land=32.0, rivers=[course]), "quick", 2, lambda m: None)
        # the same river with its lower room named for a fall: one fall there (water_bake.FALL_NAMES)
        named = [dict(r, name="Foot of the Waterfall") if r["id"] == "3" else r for r in rooms]
        cls.named = sb.build(sb.synthetic(box, named, land=32.0, rivers=[course]), "quick", 2, lambda m: None)["water"]["document"]
        cls.doc = cls.result["water"]["document"]
        cls.fine = cls.result["fine"].astype(np.float32)
        rows, columns = cls.fine.shape
        label = np.zeros((rows, columns), np.int32)
        for j, i, n, k in cls.result["water"]["runs"]:
            label[j, i:i + n] = k
        cls.label = label

    def level_of(self, rid):
        return self.doc["reaches"][self.doc["rooms"][rid] - 1]["level"]

    def test_reaches(self):
        rooms = self.doc["rooms"]
        self.assertEqual(rooms["1"], rooms["2"], "two rooms side by side at one floor are one reach")
        self.assertNotEqual(rooms["2"], rooms["3"], "a room 2.5 lower is a reach of its own")
        self.assertEqual(len({rooms[i] for i in ("10", "11", "12", "13")}), 1, "the lake's four rooms are one reach")
        self.assertEqual(self.doc["reaches"][rooms["10"] - 1]["kind"], "lake")
        self.assertAlmostEqual(self.level_of("1"), 30.0, places=3)
        self.assertAlmostEqual(self.level_of("3"), 27.5, places=3)

    def test_cascades_along_the_walk(self):
        """bake5: between two rooms of a river at different floors the water follows the walked corridor's profile in steps of at most
        WALK_STEP (cascades), not one fall in the middle: the swimmer's way has no cliff."""
        chain = steps_between(self.doc, self.doc["rooms"]["2"], self.doc["rooms"]["3"])
        self.assertTrue(chain, "a chain of steps from 2 down to 3: %s" % [(s["upper"], s["lower"], s["drop"]) for s in self.doc["steps"]])
        self.assertGreater(len(chain), 1, "more than one step")
        self.assertAlmostEqual(sum(s["drop"] for s in chain), 2.5, places=1)
        # (a thin reach between two may be crossed at a corner: two of its steps at once, never more)
        self.assertLessEqual(max(s["drop"] for s in chain), 2 * wb.WALK_STEP + wb.F16_STEP)
        self.assertTrue(all(s["lip"] and s["foot"] for s in chain))

    def test_named_fall(self):
        """Where a room's name says fall, the drop is one fall (a lip and a foot)."""
        doc = self.named
        falls = [s for s in doc["steps"] if s["upper"] == doc["rooms"]["2"] and s["lower"] == doc["rooms"]["3"]]
        self.assertTrue(falls, "the step from 2 down to 3 is there: %s" % [(s["upper"], s["lower"]) for s in doc["steps"]])
        self.assertEqual(falls[0]["kind"], "fall")
        self.assertAlmostEqual(falls[0]["drop"], 2.5, places=2)
        self.assertTrue(falls[0]["lip"] and falls[0]["foot"])

    def test_bed_and_banks(self):
        levels = np.zeros(len(self.doc["reaches"]) + 1, np.float32)
        for r in self.doc["reaches"]:
            levels[r["id"]] = r["level"]
        wet = self.label > 0
        self.assertGreater(int(wet.sum()), 100)
        under = levels[self.label[wet]] - self.fine[wet]
        self.assertGreaterEqual(float(under.min()), 0.02, "every water point lies under its level")
        self.assertGreaterEqual(float((under >= wb.BED_LEAST - wb.F16_STEP).mean()), 0.6,
                                "most water points are the bed's least depth under it (the shore's own points rise to the level)")
        self.assertEqual(self.doc["checks"]["dry_points_beside_water_under_its_level"], 0)
        self.assertEqual(self.doc["checks"]["water_points_not_under_level"], 0)

    def test_plates(self):
        plates = self.result["document"]["plates"]
        for rid in ("1", "2", "3", "10"):
            self.assertIn("water", plates[rid], "the water room %s's plate carries its level" % rid)
            x, y = plates[rid]["c"]
            i = int(round((x - self.box["west"] + 0.5) * sb.FINE - 0.5))
            j = int(round((self.box["north"] + 0.5 - y) * sb.FINE - 0.5))
            self.assertLess(float(self.fine[j, i]), plates[rid]["water"] - 0.2, "the land under %s's middle is its bed" % rid)
        self.assertNotIn("water", plates["4"])


class OpenSides(unittest.TestCase):
    """D3 (sea_sides_hand.json open_sea): a room of water's side that opens on the sea has no bank and no shore of its own; the user,
    2026-10-24, of the Gulf of Lhun: "Their blocked exit west should be open. Currently there is some small piece of land between the
    sea the this locked in water where the player can move." A made-up gulf: a lake of six rooms (two wide, three long) with land east
    and nothing west, baked once with its west column's west sides open and once without."""

    @classmethod
    def setUpClass(cls):
        cls.box = {"west": 0, "east": 13, "south": 0, "north": 9}
        rooms = []
        for y in (3, 4, 5):
            ways = [("east", [str(20 + y)], [])] + [("north", [str(10 + y + 1)], [])] * (y < 5) + [("south", [str(10 + y - 1)], [])] * (y > 3)
            rooms.append(room(str(10 + y), 5, y, "WATER", 20.0, ways, name="The Gulf of Lhun"))
            rooms.append(room(str(20 + y), 6, y, "WATER", 20.0, [("west", [str(10 + y)], [])], name="The Gulf of Lhun"))
            rooms.append(room(str(30 + y), 7, y, "FIELD", 23.0))
        inputs = sb.synthetic(cls.box, rooms, land=19.5)
        cls.west = [str(10 + y) for y in (3, 4, 5)]
        opened = dict(inputs, open_sides={rid: ["west"] for rid in cls.west})
        cls.open = sb.build(opened, "quick", 2, lambda m: None)
        cls.shut = sb.build(sb.synthetic(cls.box, rooms, land=19.5), "quick", 2, lambda m: None)

    def faults(self, result):
        from bake.side_plan import open_sides as OS
        plates = result["document"]["plates"]
        sides = [{"room": rid, "side": "west"} for rid in self.west]
        return OS.open_side_faults(result["fine"].astype(np.float32), self.box, plates, sides, sb.FINE)

    def test_no_land_over_the_water_on_an_open_side(self):
        self.assertEqual(self.faults(self.open), [], "the open west sides hold no land over the water")
        self.assertEqual(self.open["water"]["document"]["checks"]["open_sides_over_water"], [])
        self.assertEqual(self.open["water"]["document"]["checks"]["open_sides"], 3)

    def test_the_water_runs_over_the_side(self):
        rows, columns = self.open["fine"].shape
        label = np.zeros((rows, columns), np.int32)
        for j, i, n, k in self.open["water"]["runs"]:
            label[j, i:i + n] = k
        reach = self.open["water"]["document"]["rooms"]["14"]
        j = int(round((self.box["north"] + 0.5 - 4.0) * sb.FINE - 0.5))
        edge = (4.5 + 0.5) * sb.FINE - 0.5           # the west side of 14 (x 4.5) as a fractional column
        self.assertTrue((label[j, int(edge) - 1:int(edge) + 3] == reach).all(), "the lake's water on both sides of 14's west side")

    def test_a_shut_side_keeps_its_bank(self):
        """Without the open side the lake keeps its shore inside the room and a bank over it (the check sees the strip of land)."""
        self.assertTrue(self.faults(self.shut), "the strip of land the open side takes away")


class ClosedSideBanks(unittest.TestCase):
    """MAPEDIT.111/113/117, the coordinator, 2026-10-26: some river rooms' water stood over the land beside them (7515: 2 over the land,
    its edge a staircase on the lattice; 7013: filling its cell to the line over two lower plates) or met it on a bank too low to close
    the side (6982). The rule (water_bake.closed_side_banks(), over the final grid after the planes' tiles): along a CLOSED side (no exit,
    nothing across that is water, a bridge or a dock, no open side, not the sea's) the water is held off the side by a wandering inset
    (never the line's middle) and the land rises to a storey over the level; no bank on a side with an exit or with a room of water across.
    A made-up river of three rooms held by the hand at 30 over land at 28, its water to the cells' lines as the tiles leave it: room 2's north side has an
    exit (to a land room), its south side a lower plate across (a dry room's rect: nothing raised there), 1 and 3 have free land north."""

    LEVEL = 30.0

    @classmethod
    def setUpClass(cls):
        cls.box = {"west": 0, "east": 23, "south": 0, "north": 11}
        rooms = [room("1", 4, 5, "WATER", cls.LEVEL, [("east", ["2"], ["FLOW"])], name="The River"),
                 room("2", 5, 5, "WATER", cls.LEVEL, [("east", ["3"], ["FLOW"]), ("west", ["1"], []), ("north", ["4"], [])], name="The River"),
                 room("3", 6, 5, "WATER", cls.LEVEL, [("west", ["2"], [])], name="The River"),
                 room("4", 5, 6, "FIELD", 28.0), room("5", 5, 4, "FIELD", 26.0)]
        cls.inputs = sb.synthetic(cls.box, rooms, land=28.0)
        cls.inputs["water_held"] = ["1", "2", "3"]
        cls.result = sb.build(cls.inputs, "quick", 2, lambda m: None)
        cls.doc = cls.result["water"]["document"]
        cls.fine = cls.result["fine"].astype(np.float32)
        rows, columns = cls.fine.shape
        cls.label = np.zeros((rows, columns), np.int32)
        for j, i, n, k in cls.result["water"]["runs"]:
            cls.label[j, i:i + n] = k
        # the tiles' water fills each room's whole cell: make it so (the line of rooms at their cells' lines), the land there at the bed
        for x in (4, 5, 6):
            i0, i1 = int(round((x - 0.5 - cls.box["west"] + 0.5) * sb.FINE - 0.5)) + 1, int(round((x + 0.5 - cls.box["west"] + 0.5) * sb.FINE - 0.5)) + 1
            j0, j1 = int(round((cls.box["north"] + 0.5 - 5.5) * sb.FINE - 0.5)) + 1, int(round((cls.box["north"] + 0.5 - 4.5) * sb.FINE - 0.5)) + 1
            cls.label[j0:j1, i0:i1] = cls.doc["rooms"][str(x - 3)]
            cls.fine[j0:j1, i0:i1] = np.minimum(cls.fine[j0:j1, i0:i1], cls.LEVEL - 0.5)
        cls.before_fine = cls.fine.copy()
        cls.before_label = cls.label.copy()
        cls.banks = wb.closed_side_banks(cls.fine, cls.label, cls.doc, cls.inputs, cls.box, cls.result["document"]["plates"], [], say=lambda m: None)

    def strip(self, room_id, side, out_from, out_to, lateral=-6.0):
        """The points of one room's side from out_from to out_to units past it, away from its ends: (their heights, their water labels)."""
        from bake.side_plan import open_sides as OS
        rect = {"1": (3.5, 4.5, 1.0, 1.0), "2": (4.5, 4.5, 1.0, 1.0), "3": (5.5, 4.5, 1.0, 1.0)}[room_id]
        rows, columns = self.fine.shape
        J, I = np.meshgrid(np.arange(rows), np.arange(columns), indexing="ij")
        out, lat, _ = OS.side_distances(I, J, rect, side, self.box, sb.FINE)
        m = (out >= out_from) & (out <= out_to) & (lat <= lateral)
        return self.fine[m], self.label[m]

    def test_a_held_channel_through_a_closed_side_is_neither_taken_nor_banked(self):
        held = np.zeros(self.before_label.shape, bool)
        held[:, 42:46] = True
        channel = held & (self.before_label > 0)
        self.assertTrue((self.label[channel] == 0).any())
        fine, label = self.before_fine.copy(), self.before_label.copy()
        wb.closed_side_banks(fine, label, self.doc, self.inputs, self.box, self.result["document"]["plates"], [], say=lambda m: None, held=held)
        self.assertTrue(np.array_equal(label[held], self.before_label[held]))
        self.assertTrue(np.array_equal(fine[held], self.before_fine[held]))
        self.assertTrue((label[~held] != self.before_label[~held]).any())

    def test_the_closed_sides_are_found(self):
        """Room 1 and 3: north, south and the river's end (west, east); room 2: south only (its north has an exit): seven sides, all banked."""
        self.assertEqual(self.banks["sides"], 7)
        self.assertEqual(len(self.banks["banked"]), 7)
        self.assertNotIn(("2", "north"), self.banks["banked"])

    def test_a_storey_over_the_water_on_a_closed_side(self):
        for rid, side in (("1", "north"), ("1", "south"), ("3", "north"), ("3", "south"), ("2", "south")):
            heights, _ = self.strip(rid, side, -1.0, 4.0)
            self.assertGreaterEqual(float(heights.max()), self.LEVEL + 0.9 * wb.water_verdict.CLOSED_BANK,
                                    "%s's %s side holds the water with a bank about a storey over it" % (rid, side))

    def test_the_water_is_off_the_line_and_the_bank_wanders(self):
        from bake.side_plan import open_sides as OS
        for rid, side in (("1", "north"), ("3", "south"), ("2", "south")):
            _, label = self.strip(rid, side, -1.0, 8.0)
            self.assertFalse((label > 0).any(), "no water on %s's %s side line, nor past it" % (rid, side))
        rows, columns = self.fine.shape
        J, I = np.meshgrid(np.arange(rows), np.arange(columns), indexing="ij")
        out, lat, _ = OS.side_distances(I, J, (3.5, 4.5, 1.0, 1.0), "north", self.box, sb.FINE)
        edges = set()
        for i in range(columns):
            col = (lat[:, i] <= -2.0) & (out[:, i] < 0.0) & (self.label[:, i] > 0)
            if col.any():
                edges.add(round(float(out[col, i].max()), 1))
        self.assertGreaterEqual(len(edges), 2, "the shore off the side wanders: %s" % sorted(edges))
        self.assertLess(max(edges), -wb.CLOSED_INSET_LEAST + 0.5, "the water edge stands off the side line: %s" % sorted(edges))

    def test_the_cut_fades_out_at_an_end_the_water_runs_on_through(self):
        """Room 3's north side ends west at room 2, whose north is open (not joined): the water there runs on to the line, so the cut fades to
        nothing toward that end, never a square step on the cell's corner (S7b, Nan Duin 297: a river crossing rooms aslant cut into steps)."""
        from bake.side_plan import open_sides as OS
        rows, columns = self.fine.shape
        J, I = np.meshgrid(np.arange(rows), np.arange(columns), indexing="ij")
        rect = (5.5, 4.5, 1.0, 1.0)
        out, _lat, _ = OS.side_distances(I, J, rect, "north", self.box, sb.FINE)
        low, _high = wb._along(I, J, rect, "north", self.box)
        end = (out < 0.0) & (out > -wb.CLOSED_INSET_LEAST - 1.5) & (low >= 0.0) & (low < 1.5) & (self.before_label > 0)
        self.assertTrue(end.any())
        self.assertTrue((self.label[end] > 0).all(), "the water at the open end is left as the tiles laid it")

    def test_the_crest_wanders_over_the_least_bank(self):
        """The bank's crest is no flat table at CLOSED_BANK (S7b, 297: a flat bench met the plates on the cell lines): at least CLOSED_BANK,
        wandering over it along the side."""
        heights, _ = self.strip("1", "north", 0.5, 2.5, lateral=-2.0)
        self.assertGreaterEqual(float(heights.min()), self.LEVEL + wb.water_verdict.CLOSED_BANK - 0.05)
        self.assertGreater(float(heights.max() - heights.min()), 0.2)

    def test_the_rivers_course_stays(self):
        """The line's middle through the rooms is water still (no canal cut, no dry core)."""
        for cx in (3.9, 5.0, 6.1):
            j = int(round((self.box["north"] + 0.5 - 5.0) * sb.FINE - 0.5))
            i = int(round((cx - self.box["west"] + 0.5) * sb.FINE - 0.5))
            self.assertGreater(int(self.label[j, i]), 0, "the water on the river's line at x %.1f" % cx)

    def across(self, exits=(), to="4", flags=(), hidden=(), seen=None):
        """The pass again with room 5 (across room 2's south side) standing: (the land, room 5's middle in points)."""
        i0, j0 = [math.ceil(v * sb.FINE - 0.5) for v in (4.5 - self.box["west"] + 0.5, self.box["north"] + 0.5 - 4.5)]
        core = [i0 + 2, i0 + sb.FINE - 3, j0 + 2, j0 + sb.FINE - 3]
        inputs = copy.deepcopy(self.inputs)
        inputs["map"]["5"]["exits"] = [(side, [to], list(flags)) for side in exits]
        inputs["map"]["5"]["hidden"] = list(hidden)
        fine, label = self.before_fine.copy(), self.before_label.copy()
        banks = wb.closed_side_banks(fine, label, self.doc, inputs, self.box, self.result["document"]["plates"], [core], say=lambda m: None)
        if seen is not None:
            seen.update(banks)
        return fine, ((core[0] + core[1]) / 2.0, (core[2] + core[3]) / 2.0)

    def test_a_bank_has_a_back_where_a_dry_room_stands_behind_it(self):
        """FIX.1773: the stand box of the room across began one point behind the crest, which stood as a row of straight-edged shards."""
        fine, (ci, cj) = self.across()
        crest = math.ceil((self.box["north"] + 0.5 - 4.5) * sb.FINE - 0.5)
        fall = wb.water_verdict.CLOSED_BANK * wb.UNIT / wb.CLOSED_FALL
        columns = range(int(ci) - 1, int(ci) + 3)
        drops = [float(fine[crest, i] - fine[crest + 1, i]) for i in columns]
        self.assertGreater(min(float(fine[crest, i]) for i in columns), self.LEVEL + 0.9 * wb.water_verdict.CLOSED_BANK)
        self.assertLessEqual(max(drops), fall + 0.125, "no crest point over the point behind it by more than the bank's own fall")

    def test_a_bank_s_back_leaves_the_middle_and_an_exit_s_line(self):
        fine, (ci, cj) = self.across(exits=("east",))
        for j, i in ((int(cj), int(ci)), (int(cj) + 1, int(ci) + 1), (int(cj), int(ci) + 3)):
            self.assertEqual(float(fine[j, i]), float(self.before_fine[j, i]))

    def way_in(self, **kwargs):
        """Room 5 with a way north into room 2's water, which has none back: (the land, the pass's result, the crest's row south of room 2,
        its columns on the way's line, its columns of full bank beside it)."""
        banks = {}
        fine, _ = self.across(exits=("north",), to="2", seen=banks, **kwargs)
        crest = math.ceil((self.box["north"] + 0.5 - 4.5) * sb.FINE - 0.5)
        mid = int((5.0 - self.box["west"] + 0.5) * sb.FINE - 0.5)
        return fine, banks, crest, (mid, mid + 1), (mid - 2, mid + 3)

    def full(self):
        return self.LEVEL + 0.9 * wb.water_verdict.CLOSED_BANK

    def test_a_one_way_way_into_the_water_stays_open(self):
        """FIX.1773: the exits decide passage: the water's room has no way south, the room there has one in; the bank left that line open."""
        fine, banks, crest, way, beside = self.way_in()
        for i in way:
            self.assertLessEqual(float(fine[crest:crest + 6, i].max()), self.LEVEL + wb.CLOSED_LIP + 0.05, "no bank on the way's line")
        self.assertEqual(banks["open_ways"], [["2", "south", 5.0, 4.5]])
        for i in beside:
            self.assertGreaterEqual(float(fine[crest, i]), self.full(), "the bank stands beside the way")
        fall = wb.water_verdict.CLOSED_BANK * wb.UNIT / wb.CLOSED_FALL
        lip = self.LEVEL + wb.CLOSED_LIP
        for i in range(way[0] - 4, way[1] + 5):
            over = max(float(fine[crest, i]), lip) - max(float(fine[crest + 1, i]), lip)
            self.assertLessEqual(over, fall + 0.125, "no blade over the water's lip beside the way at column %d" % i)
        from bake.side_pieces import side_land
        doc = dict(self.doc, closed_sides=banks["closed"], open_corners=banks["open_corners"], open_ways=banks["open_ways"])
        plates = self.result["document"]["plates"]
        strips = side_land.bank_strips(fine.shape, self.box, plates, doc)
        self.assertTrue(np.isnan(strips[crest, way[0]:way[1] + 1]).all(), "the side land holds no floor on the way")
        self.assertFalse(np.isnan(strips[crest, list(beside)]).any())
        faults = wv.closed_faults(fine, self.box, plates, {"rooms": {}}, doc, wv.reach_levels(doc))
        self.assertNotIn(("2", "south"), [f[:2] for f in faults["bank"] + faults["back"]], "R6 reads the same way through")

    def test_a_hidden_way_keeps_the_full_bank(self):
        fine, banks, crest, way, _ = self.way_in(hidden=("north",))
        self.assertEqual(banks.get("open_ways", []), [])
        for i in way:
            self.assertGreaterEqual(float(fine[crest, i]), self.full(), "a gap would give the hidden way away")

    def test_every_room_with_a_way_over_the_side_counts_in_the_order_of_the_ids(self):
        from bake.water import bank_ways
        way = [("north", ["1"], ["EXIT"])]
        rooms = {"10": {"rect": (2, 0, 1, 1), "exits": way}, "9": {"rect": (0, 0, 1, 1), "exits": way + way},
                 "4": {"rect": (1, 0, 1, 1), "exits": [("north", ["7"], ["EXIT"])]}}
        zones = [{"room": "1", "side": "south", "rect": (0, 1, 3, 1)}]
        self.assertEqual(bank_ways.open_ways(zones, rooms), [["1", "south", 0.5, 1.0], ["1", "south", 2.5, 1.0]])

    def test_a_climb_or_a_fall_keeps_its_cliff(self):
        for flag in ("CLIMB", "FALL"):
            fine, banks, crest, way, _ = self.way_in(flags=(flag,))
            self.assertEqual(banks.get("open_ways", []), [], flag)
            self.assertGreaterEqual(float(fine[crest, way[0]]), self.full(), flag)

    def test_a_back_cut_short_by_a_middle_comes_down_evenly(self):
        """FIX.1773: a room's middle keeps its height and lies too near for the bank's own fall: the back is steeper over the whole way to it,
        never the bank's fall and then a wall at the middle."""
        from bake.water import bank_backs
        box = {"west": 0, "east": 3, "south": 0, "north": 3}
        plates = {"1": {"c": [1, 2]}, "3": {"c": [1, 1]}}
        doc = {"reaches": [{"id": 1, "level": 30.0}], "rooms": {"1": 1}, "closed_sides": [["1", "south"]]}
        land = np.full((4 * sb.FINE, 4 * sb.FINE), 28.0, np.float32)
        crest = 2 * sb.FINE
        land[crest, 8:16] = 30.0 + wb.water_verdict.CLOSED_BANK + 0.1
        core = [[9, 14, crest + 1, 3 * sb.FINE - 2]]
        done = bank_backs.raise_backs(land, box, plates, doc, wv.reach_levels(doc), core)
        first, second = float(land[crest, 11] - land[crest + 1, 11]), float(land[crest + 1, 11] - land[crest + 2, 11])
        self.assertEqual(float(land[crest + 2, 11]), 28.0, "the middle keeps its height")
        self.assertAlmostEqual(first, second, delta=0.1)
        self.assertEqual([s[:2] for s in done["steeper"]], [["1", "south"]])

    def test_no_step_over_the_bank_s_height_where_the_middle_is_at_hand(self):
        from bake.water import bank_backs
        box = {"west": 0, "east": 3, "south": 0, "north": 3}
        plates = {"1": {"c": [1, 2]}, "3": {"c": [1, 1]}}
        doc = {"reaches": [{"id": 1, "level": 30.0}], "rooms": {"1": 1}, "closed_sides": [["1", "south"]]}
        bank, levels, crest = wb.water_verdict.CLOSED_BANK, wv.reach_levels(doc), 2 * sb.FINE
        for wide, behind in ((2, 30.4), (2, 29.0), (1, 27.8)):
            land = np.full((4 * sb.FINE, 4 * sb.FINE), behind, np.float32)
            land[crest:crest + wide, 8:16] = 30.0 + bank + 0.9
            core = [[9, 14, crest + wide + 1, 3 * sb.FINE - 2]]
            bank_backs.raise_backs(land, box, plates, doc, levels, core)
            column = land[crest:crest + 4, 11].astype(float)
            self.assertLessEqual(float(np.max(column[:-1] - column[1:])), bank + 0.01, (wide, behind, column))
            self.assertGreaterEqual(float(column[0]), 30.0 + bank - 0.05, "the bank still closes the side")
            self.assertEqual(float(column[-1]), float(np.float32(behind)), "the middle keeps its height")
            self.assertEqual(bank_backs.owed(land, box, plates, doc, levels, core)[0], {})

    def test_a_back_that_makes_a_crest_of_another_side_gets_that_back_too(self):
        """FIX.1773: one side's back can raise points of another side's strip to its bank's height: that bank owes its back then."""
        from bake.water import bank_backs
        box = {"west": 0, "east": 3, "south": 0, "north": 3}
        plates = {"1": {"c": [1, 2]}, "2": {"c": [2, 1]}}
        doc = {"reaches": [{"id": 1, "level": 30.0}, {"id": 2, "level": 28.5}], "rooms": {"1": 1, "2": 2},
               "closed_sides": [["1", "south"], ["2", "west"]]}
        land = np.full((4 * sb.FINE, 4 * sb.FINE), 28.0, np.float32)
        land[2 * sb.FINE, 14:16] = 30.0 + wb.water_verdict.CLOSED_BANK + 0.1
        core = [[9, 14, 2 * sb.FINE + 1, 3 * sb.FINE - 2]]
        levels = wv.reach_levels(doc)
        bank_backs.raise_backs(land, box, plates, doc, levels, core)
        self.assertEqual(bank_backs.owed(land, box, plates, doc, levels, core)[0], {})
        self.assertGreater(float(land[2 * sb.FINE + 3, 13]), 28.0, "the west side's bank got its back where the south side's made it")

    def test_a_back_leaves_a_cut_face_as_it_is(self):
        """FIX.1773: a point on a cut edge (cuts.bin) belongs to a cliff face: a back that raised it would shorten or lengthen the face."""
        from bake.shared.land_codecs import CUT_EAST
        from bake.water import bank_backs
        box = {"west": 0, "east": 3, "south": 0, "north": 3}
        plates = {"1": {"c": [1, 2]}}
        doc = {"reaches": [{"id": 1, "level": 30.0}], "rooms": {"1": 1}, "closed_sides": [["1", "south"]]}
        land = np.full((4 * sb.FINE, 4 * sb.FINE), 28.0, np.float32)
        crest = 2 * sb.FINE
        land[crest, 8:16] = 30.0 + wb.water_verdict.CLOSED_BANK + 0.1
        land[crest + 2, 12] = 27.0
        cuts = np.zeros(land.shape, np.uint8)
        cuts[crest + 2, 11] = CUT_EAST
        core = [[9, 14, crest + 1, 3 * sb.FINE - 2]]
        levels = wv.reach_levels(doc)
        bank_backs.raise_backs(land, box, plates, doc, levels, core, cuts=cuts)
        self.assertEqual((float(land[crest + 2, 11]), float(land[crest + 2, 12])), (28.0, 27.0), "both ends of the cut edge keep their height")
        self.assertGreater(float(land[crest + 2, 9]), 28.0, "the back stands beside the face")
        self.assertEqual(bank_backs.owed(land, box, plates, doc, levels, core, cuts=cuts)[0], {})

    def test_no_bank_on_a_side_with_an_exit(self):
        """Room 2's north side has an exit: nothing raised over its land there."""
        heights, _ = self.strip("2", "north", 2.0, 10.0)
        self.assertLess(float(heights.max()), self.LEVEL + 1.0, "an open way north holds no bank")

    def test_the_bank_stands_in_the_room_across(self):
        """Across room 2's south side lies room 5's rect (a dry room, floor 26): the bank may stand in it (S6: the plane solve holds that room
        CLOSED_BANK over the water, so the bank eases into its plate instead of stopping at a lip on the rect line)."""
        rows, columns = self.fine.shape
        from bake.side_plan import open_sides as OS
        J, I = np.meshgrid(np.arange(rows), np.arange(columns), indexing="ij")
        out, lat, _ = OS.side_distances(I, J, (4.5, 4.5, 1.0, 1.0), "south", self.box, sb.FINE)
        m = (out > 0.5) & (out < 1.5) & (lat < -4.0)
        self.assertTrue(m.any())
        self.assertGreaterEqual(float(self.fine[m].max()), self.LEVEL + 0.9 * wb.water_verdict.CLOSED_BANK)


class ClosedSideOverADrop(unittest.TestCase):
    """The coordinator, 2026-10-26 (release 6): 8197's reach (120.5) stood on a one-point lip with a 15-unit hollow behind its closed south
    side (a cliff down, the side fact "down 16"), its bed cut deep to the side; 119089 and 119090 the same. Past the side the drop is the land's
    (DROP_MOST): no bank is raised over it. Inside the side, in the room's own cell, the bank stands however deep the bed lay: no dry
    point of the cell under the water. A river of three rooms at 30, the land past their south sides 12 under, their beds 8 under at the side."""

    LEVEL = 30.0

    @classmethod
    def setUpClass(cls):
        cls.box = {"west": 0, "east": 23, "south": 0, "north": 11}
        rooms = [room("1", 4, 5, "WATER", cls.LEVEL, [("east", ["2"], ["FLOW"])], name="The River"),
                 room("2", 5, 5, "WATER", cls.LEVEL, [("east", ["3"], ["FLOW"]), ("west", ["1"], [])], name="The River"),
                 room("3", 6, 5, "WATER", cls.LEVEL, [("west", ["2"], [])], name="The River")]
        cls.inputs = sb.synthetic(cls.box, rooms, land=cls.LEVEL + 0.5)
        result = sb.build(cls.inputs, "quick", 2, lambda m: None)
        cls.doc = result["water"]["document"]
        cls.fine = result["fine"].astype(np.float32)
        rows, columns = cls.fine.shape
        cls.label = np.zeros((rows, columns), np.int32)
        for j, i, n, k in result["water"]["runs"]:
            cls.label[j, i:i + n] = k
        from bake.side_plan import open_sides as OS
        J, I = np.meshgrid(np.arange(rows), np.arange(columns), indexing="ij")
        i0, i1 = int(round((3.5 - cls.box["west"] + 0.5) * sb.FINE - 0.5)) + 1, int(round((6.5 - cls.box["west"] + 0.5) * sb.FINE - 0.5)) + 1
        j0, j1 = int(round((cls.box["north"] + 0.5 - 5.5) * sb.FINE - 0.5)) + 1, int(round((cls.box["north"] + 0.5 - 4.5) * sb.FINE - 0.5)) + 1
        cls.label[j0:j1, i0:i1] = cls.doc["rooms"]["2"]
        cls.out, cls.lat, _ = OS.side_distances(I, J, (4.5, 4.5, 1.0, 1.0), "south", cls.box, sb.FINE)
        # the water a little past the side (8197: two rows), the bed deep to it, a one-point lip past that, the drop past it
        past = (cls.out >= 0.0) & (cls.out < 3.0) & (I >= i0) & (I < i1)
        cls.label = np.where(past, cls.doc["rooms"]["2"], cls.label).astype(np.int32)
        cls.fine = np.where((cls.label > 0) & (cls.out > -8.0), cls.LEVEL - 8.0, cls.fine).astype(np.float32)
        cls.fine = np.where((cls.out >= 3.0) & (cls.out < 5.0) & (J >= j1), cls.LEVEL + 0.1, cls.fine).astype(np.float32)
        cls.fine = np.where((cls.out >= 5.0) & (J >= j1), cls.LEVEL - 12.0, cls.fine).astype(np.float32)
        cls.banks = wb.closed_side_banks(cls.fine, cls.label, cls.doc, cls.inputs, cls.box, result["document"]["plates"], [], say=lambda m: None)

    def test_the_bank_stands_inside_the_side(self):
        m = (self.out > -2.0) & (self.out < 0.0) & (self.lat < -4.0)
        self.assertTrue(m.any())
        self.assertFalse((self.label[m] > 0).any(), "the water is off room 2's south side")
        self.assertGreaterEqual(float(self.fine[m].min()), self.LEVEL + wb.CLOSED_LIP,
                                "the bank inside the side stands over the water, however deep the bed lay")
        self.assertGreaterEqual(float(self.fine[m].max()), self.LEVEL + 0.9 * wb.water_verdict.CLOSED_BANK, "about a storey")

    def test_no_dry_point_of_the_cell_under_the_water(self):
        m = (self.out < 0.0) & (self.out > -8.0) & (self.lat < -4.0) & (self.label == 0)
        self.assertTrue(m.any())
        self.assertGreaterEqual(float(self.fine[m].min()), self.LEVEL + wb.CLOSED_LIP - wb.F16_STEP)

    def test_no_trench_where_the_water_was_past_the_side(self):
        m = (self.out >= 0.0) & (self.out < 3.0) & (self.lat < -4.0)
        self.assertTrue(m.any())
        self.assertFalse((self.label[m] > 0).any(), "the water past the side is taken back")
        self.assertGreaterEqual(float(self.fine[m].min()), self.LEVEL + wb.CLOSED_LIP, "its bed is the bank, not a trench under the water")

    def test_the_drop_past_the_side_is_the_lands(self):
        m = (self.out > 6.0) & (self.out < 16.0) & (self.lat < -4.0)
        self.assertTrue(m.any())
        self.assertLessEqual(float(self.fine[m].max()), self.LEVEL - 12.0 + wb.F16_STEP, "nothing raised over the drop")


class ClosedSideBesideAnUnbankedRoomOfWater(unittest.TestCase):
    """FIX.312: 7 rooms of water read off their floor at their middle (height_invariants), red since 26d: marsh rooms (1174 In a Swamp,
    12190 Marshy Ground, 11903, 101598) and rooms under the water (14674 In the Shadowy Lake, 18161 and 12036 Deep in the Murky Waters,
    UNDERWATER). closed_side_banks() banks only the rooms of a river or lake (no marsh, nothing under the water), and held only their
    middles; a river room's closed side beside such a room took its water back four points past the side and stood a lip over the
    level there, over the half of that room's middle. The rule: every room of water's middle disc is held (never dried, never raised),
    the rooms the pass banks or not. A river of three rooms at 30, a marsh room north of its east room and a room under the water south of
    its west room, no exit to either, both wet over their whole cells at the river's level as the tiles leave them."""

    LEVEL = 30.0
    HELD = {"4": (6, 6), "5": (4, 4)}

    @classmethod
    def setUpClass(cls):
        cls.box = {"west": 0, "east": 23, "south": 0, "north": 11}
        rooms = [room("1", 4, 5, "WATER", cls.LEVEL, [("east", ["2"], ["FLOW"])], name="The River"),
                 room("2", 5, 5, "WATER", cls.LEVEL, [("east", ["3"], ["FLOW"]), ("west", ["1"], [])], name="The River"),
                 room("3", 6, 5, "WATER", cls.LEVEL, [("west", ["2"], [])], name="The River"),
                 room("4", 6, 6, "SHALLOW", cls.LEVEL, name="Marshy Ground"),
                 room("5", 4, 4, "UNDERWATER", cls.LEVEL, name="Deep in the Murky Waters")]
        cls.inputs = sb.synthetic(cls.box, rooms, land=cls.LEVEL + 0.5)
        cls.inputs["map"]["4"]["marsh"] = 1.0           # the one marsh rule (marsh.marshiness(), surface_io), not the name
        result = sb.build(cls.inputs, "quick", 2, lambda m: None)
        cls.doc = result["water"]["document"]
        cls.fine = result["fine"].astype(np.float32)
        rows, columns = cls.fine.shape
        cls.label = np.zeros((rows, columns), np.int32)
        for j, i, n, k in result["water"]["runs"]:
            cls.label[j, i:i + n] = k
        # the planes' water as the release bake has it: the river's cells and the two rooms' cells wet at the river's level, the two
        # rooms rooms of water.json at the river's reach (as 14674 is of 14640's lake), their plates marked with the level
        reach = cls.doc["rooms"]["2"]
        cls.plates = dict(result["document"]["plates"])
        for x, y, rid in ((4, 5, None), (5, 5, None), (6, 5, None), (6, 6, "4"), (4, 4, "5")):
            i0, i1 = int(round((x - 0.5 - cls.box["west"] + 0.5) * sb.FINE - 0.5)) + 1, int(round((x + 0.5 - cls.box["west"] + 0.5) * sb.FINE - 0.5)) + 1
            j0, j1 = int(round((cls.box["north"] + 0.5 - (y + 0.5)) * sb.FINE - 0.5)) + 1, int(round((cls.box["north"] + 0.5 - (y - 0.5)) * sb.FINE - 0.5)) + 1
            cls.label[j0:j1, i0:i1] = reach
            cls.fine[j0:j1, i0:i1] = np.minimum(cls.fine[j0:j1, i0:i1], cls.LEVEL - 0.5)
            if rid:
                cls.doc["rooms"][rid] = reach
                cls.plates[rid] = {"c": [float(x), float(y)], "f": cls.LEVEL, "water": cls.LEVEL, "class": "water"}
        cls.banks = wb.closed_side_banks(cls.fine, cls.label, cls.doc, cls.inputs, cls.box, cls.plates, [], say=lambda m: None)

    def test_the_sides_beside_them_are_banked(self):
        """The pass still banks the river's sides toward the two rooms (no exit, neither a room it banks)."""
        self.assertIn(("3", "north"), self.banks["banked"])
        self.assertIn(("1", "south"), self.banks["banked"])

    def test_their_middles_read_the_water_floor(self):
        from bake.shared import land_samples
        level = np.zeros(int(self.label.max()) + 1, np.float32)
        for r in self.doc["reaches"]:
            level[r["id"]] = r["level"]
        walked = np.where(self.label > 0, np.maximum(self.fine, level[self.label]), self.fine)
        for rid, (x, y) in self.HELD.items():
            fx = (x - self.box["west"] + 0.5) * sb.FINE - 0.5
            fy = (self.box["north"] + 0.5 - y) * sb.FINE - 0.5
            i, j = int(np.floor(fx)), int(np.floor(fy))
            self.assertTrue((self.label[j:j + 2, i:i + 2] > 0).all(), "room %s's middle is its water" % rid)
            v = land_samples.sample(walked, self.box, x, y)
            self.assertLessEqual(abs(v - self.LEVEL), 0.06, "room %s reads its floor at its middle: %.3f" % (rid, v))


class TheSea(unittest.TestCase):
    """FIX.271, the user at River Lhun 104394, 2026-10-25: "It does not look like water. It still has this 'there is a western bank of
    earthwall' on the west." The gulf's rooms were one lake at their lowest floor, under the sea beside them, held off it by a slope of land.
    The rule (water_bake.sea_reaches()): a reach holding a room of the sea (sea_sides_hand.json open_sea) stands at the sea's level, and so
    does the water joined to it under that level (a tidal river); its open sides' water runs out over the room's ground's blend (SEA_REACH),
    the land across them lies under the sea, and the land beside it stands over the sea (sea_shore_floors())."""

    SEA = 21.0

    @classmethod
    def setUpClass(cls):
        cls.box = {"west": 0, "east": 13, "south": 0, "north": 10}
        rooms = []
        for y in (3, 4, 5):
            ways = [("east", [str(20 + y)], [])] + [("north", [str(10 + y + 1)], [])] * (y < 5) + [("south", [str(10 + y - 1)], [])] * (y > 3)
            rooms.append(room(str(10 + y), 5, y, "WATER", 20.0, ways, name="The Gulf of Lhun"))
            rooms.append(room(str(20 + y), 6, y, "WATER", 20.0, [("west", [str(10 + y)], [])], name="The Gulf of Lhun"))
            rooms.append(room(str(30 + y), 7, y, "FIELD", 23.0))
        # the river into the gulf: 16 under the sea's level (tidal), 17 over it (it runs down to the sea)
        rooms[-3]["exits"].append(("north", ["16"], []))
        rooms.append(room("16", 5, 6, "WATER", 20.5, [("south", ["15"], []), ("north", ["17"], [])], name="River Lhun"))
        rooms.append(room("17", 5, 7, "WATER", 23.5, [("south", ["16"], [])], name="River Lhun"))
        rooms.append(room("36", 6, 6, "FIELD", 23.5))
        rooms.append(room("37", 6, 7, "FIELD", 25.0))
        cls.west = [str(10 + y) for y in (3, 4, 5)]
        inputs = dict(sb.synthetic(cls.box, rooms, land=19.5), open_sides={rid: ["west"] for rid in cls.west}, sea_rooms=cls.west,
                      sea_level=cls.SEA)
        cls.result = sb.build(inputs, "quick", 2, lambda m: None)
        cls.doc = cls.result["water"]["document"]

    def reach(self, rid):
        return self.doc["reaches"][self.doc["rooms"][rid] - 1]

    def test_the_gulf_stands_at_the_sea(self):
        for rid in self.west + ["23", "24", "25"]:
            self.assertAlmostEqual(self.reach(rid)["level"], self.SEA, places=3, msg="%s at the sea's level, not its floor (20)" % rid)
            self.assertTrue(self.reach(rid).get("sea"), "%s's water is the sea's" % rid)
            self.assertAlmostEqual(self.result["document"]["plates"][rid]["water"], self.SEA, places=3)
        self.assertEqual(self.doc["checks"]["sea_rooms_not_at_sea"], [])
        self.assertGreaterEqual(self.doc["checks"]["sea_reaches"], 1)

    def test_a_tidal_river(self):
        self.assertAlmostEqual(self.reach("16")["level"], self.SEA, places=3, msg="the river under the sea's level, joined to it, is tidal")
        self.assertTrue(self.reach("16").get("sea"))
        self.assertGreater(self.reach("17")["level"], self.SEA + 1.0, "the river over the sea keeps its level")
        self.assertFalse(self.reach("17").get("sea"))

    def test_no_strip_of_land_to_the_sea(self):
        from bake.side_plan import open_sides as OS
        fine = self.result["fine"].astype(np.float32)
        sides = [{"room": rid, "side": "west"} for rid in self.west]
        self.assertEqual(OS.open_side_faults(fine, self.box, self.result["document"]["plates"], sides, sb.FINE), [])
        self.assertEqual(self.doc["checks"]["open_sides_over_water"], [])
        rows, columns = fine.shape
        label = np.zeros((rows, columns), np.int32)
        for j, i, n, k in self.result["water"]["runs"]:
            label[j, i:i + n] = k
        j = int(round((self.box["north"] + 0.5 - 4.0) * sb.FINE - 0.5))
        edge = (4.5 + 0.5) * sb.FINE - 0.5           # the west side of 14 (x 4.5) as a fractional column
        past = int(edge - OS.SEA_REACH / (16.0 / sb.FINE))
        self.assertTrue((label[j, past:int(edge) + 3] == self.doc["rooms"]["14"]).all(),
                        "the sea's water SEA_REACH past 14's west side, over the room's ground's blend")
        # beyond the water the land lies under the sea (its floor there), no bank over it
        self.assertLess(float(fine[j, past - 4:past].max()), self.SEA, "the land past the water under the sea's level")

    def test_the_sea_edge_wanders(self):
        """The combined trial 00424d2de: the gulf's water met the deep sea on one column along 11 cells (no straight lines in nature)."""
        from bake.side_plan import open_sides as OS
        rows = np.arange(0, 11 * sb.FINE)
        reach = OS.sea_reach_units(np.full(rows.shape, 480.0), rows)
        self.assertGreaterEqual(float(reach.min()), OS.SEA_REACH, "never short of the room's ground's blend")
        self.assertLessEqual(float(reach.max()), OS.SEA_REACH + OS.SEA_REACH_NOISE)
        edge = np.floor(reach / (16.0 / sb.FINE))      # the last point of water past the side, per row
        self.assertGreaterEqual(int(edge.max() - edge.min()), 3, "the edge wanders three points at least along the side")
        self.assertGreaterEqual(len(set(edge.tolist())), 4)

    def test_a_tile_keeps_the_sea_mark(self):
        """The tiles re-solve the water into reaches of their own; one holding a room of the sea's water at its level is the sea's
        (900, 901 by the Iron Bridge: reach 2364 at 0.0, murky beside the sea's water on the cell's line)."""
        from bake.planes import tile_documents
        sea_was = {"900": 0.0, "901": 0.0}
        self.assertEqual(tile_documents.sea_mark({"rooms": ["900", "904"], "level": 0.0}, sea_was), {"sea": True})
        self.assertEqual(tile_documents.sea_mark({"rooms": ["900"], "level": 0.6}, sea_was), {}, "over the sea's level: a river")
        self.assertEqual(tile_documents.sea_mark({"rooms": ["17"], "level": 0.0}, sea_was), {})

    def test_sea_reaches_unit(self):
        reaches = [{"level": 20.0, "rooms": ["1"]}, {"level": 20.5, "rooms": ["2"]}, {"level": 23.0, "rooms": ["3"]},
                   {"level": 20.0, "rooms": ["4"]}, {"level": 19.0, "rooms": ["5"]}]
        reach_of = {"1": 0, "2": 1, "3": 2, "4": 3, "5": 4}
        links = {("1", "2"), ("2", "3"), ("3", "4"), ("5", "9")}
        self.assertEqual(sea_rules.sea_reaches(reaches, reach_of, links, {"1"}, 21.0), [0, 1])
        self.assertEqual([r["level"] for r in reaches], [21.0, 21.0, 23.0, 20.0, 19.0], "on up the river while under the sea, never past land over it")
        self.assertEqual([bool(r.get("sea")) for r in reaches], [True, True, False, False, False])

    def test_the_shore_stands_over_the_sea(self):
        water = {"1": {"rect": (0.5, 0.5, 1.0, 1.0), "cx": 1.0, "cy": 1.0}}
        land = {"101": {"rect": (1.625, 0.5, 1.0, 1.0), "cx": 2.125, "cy": 1.0, "f": 20.4},     # 2 units off: the shore, under the sea
                "102": {"rect": (-0.5, 0.5, 1.0, 1.0), "cx": 0.0, "cy": 1.0, "f": 22.0},        # over the sea already
                "103": {"rect": (0.5, 2.0, 1.0, 1.0), "cx": 1.0, "cy": 2.5, "f": 20.0},         # half a cell off: not the shore
                "104": {"rect": (0.5, -0.5, 1.0, 1.0), "cx": 1.0, "cy": 0.0, "f": 20.0}}        # the hand's floor
        raised = sea_rules.sea_shore_floors(water, land, {"1"}, 21.0, held={"104"})
        self.assertEqual(sorted(raised), ["101"])
        self.assertGreaterEqual(raised["101"], 21.0 + wb.BANK_UNDER)

    def test_the_sea_level_is_the_recipes(self):
        """OS.SEA_LEVEL, the sea's level where the bake passes none, is the recipe's: lift_of(0), bake.json's height curve's first point."""
        from bake.side_plan import open_sides as OS
        with open(os.path.join(WORLD, "bake.json")) as handle:
            curve = json.load(handle)["heights"]["height_curve"]
        self.assertEqual(curve[0][0], 0)
        self.assertEqual(float(curve[0][1]), OS.SEA_LEVEL)


class TheSeaAtItsLevel(unittest.TestCase):
    """FIX.298, the user, 2026-10-26: "There are some rocky formations in the sea north of Harlond." The open sea past the Gulf of Lhun's
    west sides lies at the sea's own level (-0.2 to 0), within LEVEE_MOST of the water, so the first dry point past the sea's water (which
    runs up to SEA_REACH + SEA_REACH_NOISE, as far as OPEN_APRON) took a bank raised along the river line's signed distance: spikes 2.7
    to 3.3 over the sea, one point wide. TheSea's land lies 1.5 under the sea, out of a bank's reach, and never showed it. The rule: a
    side of the sea's water keeps its apron SEA_APRON past it, where no bank rises; the check reads that far (OS.sea_faults())."""

    SEA = 21.0

    @classmethod
    def setUpClass(cls):
        cls.box = {"west": 0, "east": 13, "south": 0, "north": 10}
        rooms = []
        for y in (3, 4, 5, 6):
            ways = [("east", [str(20 + y)], [])] + [("north", [str(10 + y + 1)], [])] * (y < 6) + [("south", [str(10 + y - 1)], [])] * (y > 3)
            rooms.append(room(str(10 + y), 5, y, "WATER", 20.0, ways, name="The Gulf of Lhun"))
            rooms.append(room(str(20 + y), 6, y, "WATER", 20.0, [("west", [str(10 + y)], [])], name="The Gulf of Lhun"))
            rooms.append(room(str(30 + y), 7, y, "FIELD", 23.0))
        cls.west = [str(10 + y) for y in (3, 4, 5, 6)]
        inputs = dict(sb.synthetic(cls.box, rooms, land=cls.SEA - 0.2), open_sides={rid: ["west"] for rid in cls.west}, sea_rooms=cls.west,
                      sea_level=cls.SEA)
        # the sea's water at its furthest along the whole side (SEA_REACH + SEA_REACH_NOISE, no wander), where the spikes stood
        from bake.side_plan import open_sides as OS
        reach, noise = OS.SEA_REACH, OS.SEA_REACH_NOISE
        OS.SEA_REACH, OS.SEA_REACH_NOISE = reach + noise, 0.0
        try:
            cls.result = sb.build(inputs, "quick", 2, lambda m: None)
        finally:
            OS.SEA_REACH, OS.SEA_REACH_NOISE = reach, noise
        cls.doc = cls.result["water"]["document"]

    def test_no_land_over_the_sea_past_its_open_sides(self):
        from bake.side_plan import open_sides as OS
        fine = self.result["fine"].astype(np.float32)
        sides = [{"room": rid, "side": "west"} for rid in self.west]
        self.assertEqual(OS.open_side_faults(fine, self.box, self.result["document"]["plates"], sides, sb.FINE, sea_level=self.SEA), [])
        self.assertEqual(self.doc["checks"]["open_sides_over_water"], [])
        # every row of the gulf's west column, from its west side (x 4.5) out past the apron's end, away from the column's ends
        edge = (4.5 + 0.5) * sb.FINE - 0.5
        far = int(edge - (OS.SEA_APRON + 4.0) / (16.0 / sb.FINE))
        for y in (3.25, 4.0, 4.75, 5.5, 6.25):
            j = int(round((self.box["north"] + 0.5 - y) * sb.FINE - 0.5))
            self.assertLessEqual(float(fine[j, far:int(edge)].max()), self.SEA + OS.SEA_CHECK_OVER,
                                 "no land over the sea west of the gulf at y %.2f (a bank at the water's end)" % y)
        # nor in the first rows past the column's ends, west of the side (the bank 104383's south end raised by Harlond)
        for y in (2.4375, 2.3125, 6.5625, 6.6875):
            j = int(round((self.box["north"] + 0.5 - y) * sb.FINE - 0.5))
            self.assertLessEqual(float(fine[j, far:int(edge) - 1].max()), self.SEA + OS.SEA_CHECK_OVER,
                                 "no land over the sea past the column's end at y %.4f" % y)

    def test_sea_faults_unit(self):
        """The check reads the apron past a side of the sea's water, out to SEA_APRON; another room's own ground there is not the sea."""
        from bake.side_plan import open_sides as OS
        box = {"west": 0, "east": 13, "south": 0, "north": 10}
        fine = np.zeros((11 * sb.FINE, 14 * sb.FINE), np.float32)
        side = [("1", "west", (4.5, 3.5, 1.0, 1.0), 0.0)]
        j = int(round((box["north"] + 0.5 - 4.0) * sb.FINE - 0.5))
        i = int(round((4.5 - 15.0 / 16.0 - box["west"] + 0.5) * sb.FINE - 0.5))    # 15 units west of the side, as the gulf's spikes
        fine[j, i] = 3.0
        self.assertEqual(OS.sea_faults(fine, box, side, sb.FINE), [["1", "west apron", 1, 3.0]])
        self.assertEqual(OS.strip_faults(fine, box, side, sb.FINE), [], "the strip of CHECK_OUT never saw it")
        self.assertEqual(OS.sea_faults(fine, box, side, sb.FINE, [(3.0, 3.5, 1.0, 1.0)]), [], "in another room's rect: its ground")

    def test_the_apron_runs_past_the_seas_water(self):
        from bake.side_plan import open_sides as OS
        self.assertGreaterEqual(OS.SEA_APRON, OS.SEA_REACH + OS.SEA_REACH_NOISE + 16.0 / sb.FINE + 1.0,
                                "the first dry point past the sea's water, and a bank's band past it, are in the apron")
        self.assertEqual(OS.apron_reach(True), OS.SEA_APRON)
        self.assertEqual(OS.apron_reach(False), OS.OPEN_APRON)


class PlungePool(unittest.TestCase):
    """The pool let down under a real fall (the waterfall rework, MAPEDIT.108, accepted: "the pool let down under the fall"): a step
    across its way 4 high, unnamed (WaterSheet.FALL_CURTAIN), lowers the lower reach's bed round its foot to PLUNGE_PER_DROP of the
    drop under the level, easing out to the bed at PLUNGE_REACH; the upper reach and the land are not touched; a 2-high unnamed step
    (no curtain) lets down nothing."""

    def grid(self, drop, named=False):
        final = np.zeros((20, 30), np.int32)
        final[:, :10] = 1           # the upper reach, west
        final[:, 10:25] = 2         # the lower reach, east; land from column 25
        h = np.full(final.shape, 5.0, np.float32)
        h[final == 1] = drop - 0.3
        h[final == 2] = -0.3
        doc = {"reaches": [{"id": 1, "level": drop}, {"id": 2, "level": 0.0}],
               "steps": [{"upper": 1, "lower": 2, "drop": drop, "named": named, "across": True, "way": [1.0, 0.0],
                          "lip": [[9, j] for j in range(8, 12)], "foot": [[10, j] for j in range(8, 12)]}]}
        return final, h, doc

    def test_a_curtain_lets_its_pool_down(self):
        final, h, doc = self.grid(4.0)
        before = h.copy()
        lowered = wv.plunge_pools(h, final, doc, {1 * 3 + 2}, 3)
        self.assertGreater(lowered, 0)
        depth = min(wv.PLUNGE_PER_DROP * 4.0, wv.PLUNGE_MOST)
        self.assertAlmostEqual(float(h[10, 10]), -depth, delta=0.01)
        self.assertTrue(np.array_equal(h[final != 2], before[final != 2]), "only the lower reach's bed")
        self.assertAlmostEqual(float(h[10, 10 + wv.PLUNGE_REACH + 1]), -0.3, delta=0.001)

    def test_no_curtain_no_pool(self):
        final, h, doc = self.grid(2.0)
        parted = set()
        for st in doc["steps"]:
            if (st["named"] and st["drop"] >= wb.FALL_LEAST) or (st["drop"] >= wb.FALL_CURTAIN and st["across"]):    # the bake's own fall rule
                parted.add(1 * 3 + 2)
        self.assertEqual(wv.plunge_pools(h, final, doc, parted, 3), 0)

    def test_the_lip_holds_its_sheet(self):
        """8196's fall from 8197 (the trial landing of 2026-10-26): the upper reach's bed ramped down to the lip, 6.5 under its flat sheet,
        which hung over it as a slab. Within LIP_REACH of the lip its bed stands at most LIP_UNDER under its level; farther, and the
        lower reach, untouched."""
        final, h, doc = self.grid(8.0)
        h[:, :10] = np.linspace(6.8, 1.5, 10, dtype=np.float32)[None, :]      # deep at the lip (column 9), up to 6.8 at column 0
        before = h.copy()
        raised = wv.lip_beds(h, final, doc, {1 * 3 + 2}, 3)
        self.assertGreater(raised, 0)
        self.assertAlmostEqual(float(h[10, 9]), 8.0 - wv.LIP_UNDER, delta=0.01)
        self.assertTrue(np.array_equal(h[:, :9 - wv.LIP_REACH], before[:, :9 - wv.LIP_REACH]), "farther than LIP_REACH: untouched")
        self.assertTrue(np.array_equal(h[final != 1], before[final != 1]), "only the upper reach's bed")
        self.assertEqual(wv.lip_beds(h, final, doc, set(), 3), 0, "no curtain, no lip")


class OpenSideInALaterWindow(unittest.TestCase):
    """FIX.316 WB-2: an open side's water never runs into another room's rect, whichever window the side is in. The marsh code used to
    rebind the window loop's `other_rects` to its own point tuples, so from the second window on the open side's water ignored the
    rooms beside it. A made-up gulf in the second window (x 25..26, WIN points a window) with a field room west of its open west
    sides, and a pool in the first window."""

    def test_no_water_in_the_room_beside_the_open_side(self):
        box = {"west": 0, "east": 33, "south": 0, "north": 9}
        rooms = [room("1", 5, 4, "WATER", 20.0, name="A Pool")]
        for y in (3, 4, 5):
            ways = [("east", [str(20 + y)], [])] + [("north", [str(10 + y + 1)], [])] * (y < 5) + [("south", [str(10 + y - 1)], [])] * (y > 3)
            rooms.append(room(str(10 + y), 25, y, "WATER", 20.0, ways, name="The Gulf"))
            rooms.append(room(str(20 + y), 26, y, "WATER", 20.0, [("west", [str(10 + y)], [])], name="The Gulf"))
            rooms.append(room(str(40 + y), 24, y, "FIELD", 20.5))
        inputs = dict(sb.synthetic(box, rooms, land=19.5), open_sides={str(10 + y): ["west"] for y in (3, 4, 5)})
        self.assertGreater(25 * sb.FINE, wb.WIN, "the gulf lies in a later window than the pool")
        result = sb.build(inputs, "quick", 2, lambda m: None)
        rows, columns = result["fine"].shape
        label = np.zeros((rows, columns), np.int32)
        for j, i, n, k in result["water"]["runs"]:
            label[j, i:i + n] = k
        for rid in ("43", "44", "45"):
            i0, i1, j0, j1 = inputs["info"][rid]["core"]
            self.assertEqual(int((label[j0:j1, i0:i1] > 0).sum()), 0, "no open-side water in the field room %s" % rid)


class BanksNeverRaiseTheWaterDownstream(unittest.TestCase):
    """FIX.316 WB-3: the bank rule (BANK_UNDER) lets a reach down under a low land room beside it; the reaches downstream of it (lower
    before the banks) go down with it, so no reach downstream stands over one upstream. Three reaches of a river at 5.0, 4.6 and 4.25,
    a land room at 4.3 beside the first."""

    def test_downstream_follows(self):
        rooms = {str(k): {"terrain": "RIVER", "name": "A River", "rect": (k, 0, 1, 1), "cx": k + 0.5, "cy": 0.5} for k in (1, 2, 3)}
        floor = {"1": 5.0, "2": 4.6, "3": 4.25}
        links = [("1", "2"), ("2", "3")]
        reaches, reach_of = wb.room_reaches(rooms, floor, links, set(), [], banks={"1": 4.3})
        level = {i: reaches[k]["level"] for i, k in reach_of.items()}
        self.assertLessEqual(level["1"], 4.3 - wb.BANK_UNDER)
        for a, b in links:
            # (b was lower than a before the banks: downstream)
            self.assertLessEqual(level[b], level[a], "%s downstream of %s stands no higher" % (b, a))

    def test_upstream_stays(self):
        rooms = {str(k): {"terrain": "RIVER", "name": "A River", "rect": (k, 0, 1, 1), "cx": k + 0.5, "cy": 0.5} for k in (1, 2)}
        reaches, reach_of = wb.room_reaches(rooms, {"1": 6.0, "2": 5.0}, [("1", "2")], set(), [], banks={"2": 4.5})
        self.assertAlmostEqual(reaches[reach_of["1"]]["level"], 6.0, places=2, msg="the reach upstream keeps its level")


class HeldFloorsStayUp(unittest.TestCase):
    """FIX.308 HS.75/76: a reach never takes a floor the hand holds down. The Bruinen's South Fork, the Rapids (6969) and 6945 held at 10.5,
    joined the Meeting of the Forks at 10.27 below it (within SAME_LEVEL) and stood at 10.27; the water steps between them instead."""

    def test_held_rooms_keep_their_floor(self):
        rooms = {str(k): {"terrain": "RIVER", "name": "A River", "rect": (k, 0, 1, 1), "cx": k + 0.5, "cy": 0.5} for k in (1, 2, 3, 4)}
        floor = {"1": 10.27, "2": 10.28, "3": 10.5, "4": 10.5}
        links = [("1", "2"), ("2", "3"), ("3", "4")]
        reaches, reach_of = wb.room_reaches(rooms, dict(floor), links, set(), [])
        self.assertEqual(len({reach_of[i] for i in floor}), 1, "without the hand: one reach")
        reaches, reach_of = wb.room_reaches(rooms, dict(floor), links, set(), [], held={"3", "4"})
        level = {i: reaches[k]["level"] for i, k in reach_of.items()}
        self.assertAlmostEqual(level["3"], 10.5, places=2)
        self.assertAlmostEqual(level["4"], 10.5, places=2)
        self.assertAlmostEqual(level["1"], 10.27, places=2)


    def test_a_block_of_water_is_no_lake_under_a_held_floor(self):
        """MAPEDIT.903: a 2x2 block of river rooms held at 2.8 beside water at -0.37 (a spread under LAKE_SPREAD) was one lake at its lowest
        floor; the hand's floors stay, as the river's rule keeps them. A lake the hand names stays a lake."""
        cells = {"1": (0, 0), "2": (1, 0), "3": (0, 1), "4": (1, 1), "5": (2, 0), "6": (2, 1)}
        rooms = {i: {"terrain": "WATER", "name": "Entrenched Meander", "rect": (x, y, 1, 1), "cx": x + 0.5, "cy": y + 0.5} for i, (x, y) in cells.items()}
        floor = {"1": 2.8, "2": 2.8, "3": 2.8, "4": 2.8, "5": -0.37, "6": -0.37}
        links = [("1", "2"), ("1", "3"), ("2", "4"), ("3", "4"), ("2", "5"), ("4", "6"), ("5", "6")]
        reaches, reach_of = wb.room_reaches(rooms, dict(floor), links, set(), [])
        self.assertAlmostEqual(reaches[reach_of["1"]]["level"], -0.37, places=1, msg="without the hand: one lake at its lowest floor")
        reaches, reach_of = wb.room_reaches(rooms, dict(floor), links, set(), [], held={"1", "2", "3", "4"})
        level = {i: reaches[k]["level"] for i, k in reach_of.items()}
        for i in ("1", "2", "3", "4"):
            self.assertAlmostEqual(level[i], 2.8, places=1, msg="%s keeps the hand's floor" % i)
        reaches, reach_of = wb.room_reaches(rooms, dict(floor), links, set(cells), [], held={"1", "2", "3", "4"})
        self.assertEqual(reaches[reach_of["1"]]["kind"], "lake", "a lake the hand names stays one")


class CourseDropsWhereItWouldOverflow(unittest.TestCase):
    """A hand course's water (water_bake.course_stretches()) stands no more than DROP_MOST over the lowest ground across it: where the ground
    falls away under a stretch the water drops (the user, 2026-11-03: "Rivers must be dropped, where they overflow", not banks raised
    round it). Made-up rows: a course along a ridge whose side falls 20 into a valley, then down a steep slope, then flat."""

    def setUp(self):
        n = 120
        self.bed = np.concatenate([np.full(40, 50.0), np.linspace(50.0, 30.0, 20), np.full(n - 60, 30.0)])
        self.ground = self.bed.copy()
        self.ground[15:30] -= 20.0          # the valley beside the ridge, within the course's width

    def test_no_stretch_over_the_ground(self):
        W, spans, rose = wb.course_stretches(self.bed, self.ground, np.inf)
        self.assertEqual(spans[0][0], 0)
        self.assertEqual(spans[-1][1], len(self.bed))
        for (a, b, level), nxt in zip(spans, spans[1:]):
            self.assertEqual(b, nxt[0], "the stretches follow on")
            self.assertLess(nxt[2], level, "the water steps down, never up")
        for a, b, level in spans:
            self.assertLessEqual(level - float(self.ground[a:b].min()), wv.DROP_MOST + 0.05,
                                 "the stretch %d-%d at %.2f over ground %.2f" % (a, b, level, float(self.ground[a:b].min())))

    def test_gentle_ground_keeps_the_flat_stretches(self):
        W, spans, rose = wb.course_stretches(self.bed, self.bed, np.inf)
        W0, spans0, _ = wb.course_stretches(self.bed, self.bed + 1e6, np.inf)
        self.assertEqual(spans[:1], spans0[:1], "a stretch on its own ground stands at its bed plus the depth")
        for a, b, level in spans:
            self.assertLessEqual(level, float(W[a]) + 0.05)

    def test_the_cap_holds(self):
        W, spans, rose = wb.course_stretches(self.bed, self.bed, 45.0)
        self.assertLessEqual(max(level for _, _, level in spans), 45.0)

    def test_across_ground_is_the_lowest(self):
        h = np.tile(np.arange(20, dtype=np.float32), (20, 1))           # the ground rises east (x = column)
        path = np.array([[10.0, 2.0 + k] for k in range(15)])            # a course running south down the middle
        g = wb.across_ground(h, path, half=4.0)
        self.assertTrue(np.allclose(g, 10.0 - 4.0 / wb.UNIT, atol=1e-3), g[:3])

    def test_a_hand_courses_treads_are_one_fall(self):
        """A flight of one-point flat treads down a cliff is one fall: the short middle stretches go to the stretch below."""
        steps = [(0, 30, 70.0), (30, 33, 60.0), (33, 36, 50.0), (36, 39, 40.0), (39, 90, 30.0)]
        self.assertEqual(wb.absorb_treads(steps, wb.TREAD_MIN), [(0, 30, 70.0), (30, 90, 30.0)])
        self.assertEqual(wb.absorb_treads(steps, 1), steps, "no stretch is shorter than a sample")

    def test_a_course_reads_the_ground_beside_it_to_the_bank_reach(self):
        h = np.full((40, 40), 50.0, np.float32)
        h[:, 14:] = 10.0                                                   # a cliff 4 points east of a course running south
        path = np.array([[10.0, 2.0 + k] for k in range(15)])
        near = wb.across_ground(h, path, 2.6)
        wide = wb.across_ground(h, path, 2.6 + wv.BANK_REACH)
        self.assertTrue((near >= 50.0 - 1e-3).all() and (wide <= 10.0 + 1e-3).all())


class StepBetweenTwoWaters(unittest.TestCase):
    """Two bodies of water side by side more than DROP_MOST apart get a course between them (water_bake.step_rivers()), by their levels alone."""

    class Ctx:
        plate_by_id = {"1": {"ci": 10.0, "cj": 10.0}, "2": {"ci": 14.0, "cj": 10.0}, "3": {"ci": 18.0, "cj": 10.0}}

    def course(self, levels, **kw):
        reaches = [{"level": v} for v in levels]
        reach_of = {"1": 0, "2": 1, "3": 2}
        args = dict(links=[("1", "2"), ("2", "3")], river_set=set(), bridge_links={}, falls=[])
        args.update(kw)
        return wb.step_rivers(self.Ctx, {}, args["links"], reach_of, reaches, args["river_set"], args["bridge_links"], args["falls"], wb.COURSE_HALF)

    def test_a_step_over_drop_most_makes_a_course_from_the_higher_to_the_lower(self):
        out = self.course([15.6, 8.8, 8.7])
        self.assertEqual([c["id"] for c in out], ["ST.1-2"])
        self.assertAlmostEqual(float(out[0]["dense"][0][0]), 10.0)
        self.assertAlmostEqual(float(out[0]["dense"][-1][0]), 14.0)

    def test_a_small_step_a_river_a_bridge_or_a_hand_fall_makes_none(self):
        self.assertEqual(self.course([9.0, 8.8, 8.7]), [])
        self.assertEqual(self.course([15.6, 8.8, 8.7], river_set={"1"}), [])
        self.assertEqual(self.course([15.6, 8.8, 8.7], bridge_links={("1", "2"): "9"}), [])
        self.assertEqual(self.course([15.6, 8.8, 8.7], falls=[("1", "2")]), [])


class ClosedCut(unittest.TestCase):
    """water_ends.closed_cut() (FIX.474): a closed side never takes a marsh's water but its own; a marsh by the one marsh rule has no zone."""

    def test_a_marshs_water_near_the_side_is_not_cut(self):
        lab = np.array([[1, 2, 3, 0]])               # reach 0's point, a marsh reach's point, another river's point, dry
        near = np.full((1, 4), 2.0, np.float32)
        one = np.ones((1, 4))
        cut = we.closed_cut(lab, 0, near, 1.0, one, one, np.zeros((1, 4), bool), wb.CLOSED_CUT_OUT, [2])
        self.assertEqual(cut.tolist(), [[True, False, True, False]])

    def test_marsh_labels_are_the_reaches_holding_a_marshy_room(self):
        rooms = {"1": {"marsh": 1.0}, "2": {"marsh": 0.0}}
        self.assertEqual(we.marsh_labels([{"rooms": ["2"]}, {"rooms": ["2", "1"]}, {"rooms": ["9"]}], rooms)[0].tolist(), [2])

    def test_nothing_inside_a_marshy_rooms_rect_is_cut_even_of_the_sides_own_reach(self):
        lab = np.array([[1, 1, 1]])
        near = np.full((1, 3), 2.0, np.float32)
        one = np.ones((1, 3))
        cut = we.closed_cut(lab, 0, near, 1.0, one, one, np.zeros((1, 3), bool), wb.CLOSED_CUT_OUT, [], np.array([[False, True, False]]))
        self.assertEqual(cut.tolist(), [[True, False, True]])

    def test_far_or_held_points_are_not_cut(self):
        lab = np.ones((1, 3), np.int64)
        out_u = np.array([[2.0, wb.CLOSED_CUT_OUT + 1.0, 2.0]], np.float32)
        hold = np.array([[False, False, True]])
        cut = we.closed_cut(lab, 0, out_u, 1.0, np.ones((1, 3)), np.ones((1, 3)), hold, wb.CLOSED_CUT_OUT)
        self.assertEqual(cut.tolist(), [[True, False, False]])

    def test_a_marshy_room_is_no_room_of_water_for_the_banks(self):
        from bake.water import marsh
        self.assertTrue(marsh.is_marshy({"marsh": marsh.MARSH_FROM}))
        self.assertFalse(marsh.is_marshy({"marsh": 0.0}))
        marshy = {"name": "Muddy Hole", "terrain": "SHALLOW", "marsh": 1.0, "realised": False}
        self.assertEqual(wb.land_beside({1: dict(marshy, rect=(0, 0, 1, 1), cx=0.5, cy=0.5, f=0.0)}, {}), {})


class DoorHold(unittest.TestCase):
    def test_the_bank_rule_holds_a_doors_threshold_and_not_the_window_round_it(self):
        from bake.edges import door_sites
        from bake.water import banks
        box = {"west": 0, "east": 9, "south": 0, "north": 9}
        rooms = {"1": {"floor": 0.5, "core": [34, 39, 34, 39], "inset": [1, 1, 1, 1]}}
        door = {"room": "1", "side": "west", "x": 4.5, "y": 5.0, "cx": 5, "cy": 5}
        shape = (80, 80)
        mask = banks.door_mask(shape, box, [door], rooms)
        threshold = np.zeros(shape, bool)
        for _d, _floor, (j0, j1, i0, i1), weight in door_sites.thresholds(shape, box, [door], rooms):
            threshold[j0:j1, i0:i1] |= weight > 0
        self.assertTrue(threshold.any())
        np.testing.assert_array_equal(mask, threshold)

    def test_the_bank_rule_raises_the_window_points_a_door_does_not_weigh_on(self):
        from bake.edges import door_sites
        from bake.water import banks
        box = {"west": 0, "east": 9, "south": 0, "north": 9}
        rooms = {"1": {"floor": 0.5, "core": [34, 39, 34, 39], "inset": [1, 1, 1, 1]}}
        door = {"room": "1", "side": "west", "x": 4.5, "y": 5.0, "cx": 5, "cy": 5}
        shape = (80, 80)
        [(_door, _floor, (j0, j1, i0, i1), weight)] = door_sites.thresholds(shape, box, [door], rooms)
        window = np.zeros(shape, bool)
        window[j0:j1, i0:i1] = True
        weighted = np.zeros(shape, bool)
        weighted[j0:j1, i0:i1] = weight > 0
        final = np.zeros(shape, np.int32)
        final[j0 - 2:j0] = 1
        sheet = np.where(final > 0, 0.0, np.nan).astype(np.float32)
        land = np.where(final > 0, -0.5, -1.0).astype(np.float16)
        banks.settle(land, final, sheet, banks.door_mask(shape, box, [door], rooms))
        rose = land > -1.0
        self.assertTrue((rose & window & ~weighted).any())
        self.assertFalse((rose & weighted & (final == 0)).any())


class ShippedOutline(unittest.TestCase):
    """FIX.295, the shipped bake's water: its shore runs straight along the grid for over one cell on less than one edge in eight."""

    @unittest.skipUnless(os.path.exists(os.path.join(WORLD, "water.bin")), "no baked water here")
    def test_the_shore_seldom_runs_straight_for_over_a_cell(self):
        with open(os.path.join(WORLD, "manifest.json")) as f:
            ran = f.read()
        if "bake/planes/planes_faces.py" in ran and "bake/planes/channel_meander.py" not in ran:
            self.skipTest("needs bake: the water was laid before bake/planes/channel_meander.py")
        with open(os.path.join(WORLD, "world.json")) as f:
            meta = json.load(f)
        wet = world_io.runs_labels(world_io.read_runs(WORLD), world_io.read_fine_grid(WORLD, meta).shape) > 0
        edges = straight = 0
        for grid in (wet, wet.T):
            rows = np.pad(grid, ((1, 1), (0, 0)))
            for edge in (rows[1:] & ~rows[:-1], rows[:-1] & ~rows[1:]):
                step = np.diff(np.pad(edge, ((0, 0), (1, 1))).astype(np.int8), axis=1)
                runs = np.nonzero(step == -1)[1] - np.nonzero(step == 1)[1]
                edges += int(runs.sum())
                straight += int(runs[runs > 8].sum())
        self.assertLess(straight, 0.125 * edges, "%d of %d edges of the shore lie on straight runs" % (straight, edges))


if __name__ == "__main__":
    unittest.main()
