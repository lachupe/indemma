"""The rules of a way laid over the ground between two rooms (ways port W6 d: bake/ways/ground_faces.py, ground_piece.py, ground_look.py,
ledge_course.py, ground_between.py, ground_ends.py, deck_ends.py, ground_plan.py, ground_passage.py, ground_anchor.py,
ground_placed.py) on made-up rooms laid on a made-up land.

    python3 -m unittest tests.test_ground_ways
"""
import itertools
import math
import os
import sys
import unittest
from types import SimpleNamespace
from types import MappingProxyType
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.layout import land_layout  # noqa: E402
from bake.room_rules.room_facts import reads  # noqa: E402
from bake.shared import grid, ground_reach, plate_rim, relief_height  # noqa: E402
from bake.shared.cave_way_size import WAY_NARROW, WAY_TIGHT  # noqa: E402
from bake.shared import way_shape as ws
from bake.ways import (  # noqa: E402
    deck_ends,
    ground_anchor,
    ground_between,
    ground_ends,
    ground_faces,
    ground_look,
    ground_passage,
    ground_piece,
    ground_placed,
    ground_plan,
    ledge_course,
    ledge_shelf,
    placed_ways,
    room_clear,
    way_lean,
    way_records,
    way_refusals,
)
from bake.room_rules.side_records import boundary  # noqa: E402


class MadeLand:
    plates, fixed, water_rooms = {}, {}, {}
    water_levels = [float("nan")]

    def __init__(self, height=None):
        self.height = height or (lambda x, z: 0.0)

    def at(self, x, z):
        return self.height(x, z)

    def at_many(self, xs, zs):
        return [self.height(x, z) for x, z in zip(xs, zs)]


def cliff(edge, low, high):
    return lambda x, z: high if x >= edge else low


def on_grid(height, step=2.0):
    def at(x, z):
        i, j = math.floor(x / step), math.floor(z / step)
        u, w = x / step - i, z / step - j
        near = height(i * step, j * step) * (1.0 - u) + height((i + 1) * step, j * step) * u
        far = height(i * step, (j + 1) * step) * (1.0 - u) + height((i + 1) * step, (j + 1) * step) * u
        return near * (1.0 - w) + far * w
    return at


PAIR = {"1": {"cell": (0, 0, 0)}, "2": {"cell": (1, 0, 0)}}


def laid_out(rooms, height=None, held=(), floors=None, fixed=(), water=None, levels=None):
    positions, by_frame, pieces = {}, {}, {}
    for rid, spec in rooms.items():
        x, y, z = spec["cell"]
        positions[rid] = (x, y, z)
        piece = {}
        if "centre" in spec:
            piece["layout/rects/centres"] = list(spec["centre"])
        if "size" in spec:
            piece["layout/rects/sizes"] = list(spec["size"])
        if "under" in spec:
            piece["layout/land/under"] = list(spec["under"])
        pieces[rid] = piece
        by_frame.setdefault((x, y, z), []).append(rid)
    grounds = {rid: {"h": rid in held, "f": (floors or {}).get(rid, 0.0)} for rid in rooms}
    fields = {"land": {}, "_world_cells": by_frame, "frames": {"cells": {}, "spaces": {}}}
    land = MadeLand(height)
    land.fixed = {rid: True for rid in fixed}
    land.water_rooms = dict(water or {})
    land.water_levels = list(levels or [float("nan")])
    return land_layout.LandLayout(pieces, grounds, fields, land, positions)


class Catalogue:
    def __init__(self, exits, names=None):
        self.rooms = {rid: {"exits": {d: {"flags": ["EXIT"], "outgoing": list(to)} for d, to in out.items()}, "name": (names or {}).get(rid, rid),
                            "fields": {"description": [""]}} for rid, out in exits.items()}

    def targets(self, rid, direction):
        entry = self.rooms[rid]["exits"].get(direction, {})
        return [t for t in entry.get("outgoing", ()) if t in self.rooms] if "EXIT" in entry.get("flags", ()) else []

    def name(self, rid):
        return self.rooms[rid]["name"]

    def field(self, rid, key, fallback=""):
        return str(self.rooms[rid]["fields"].get(key, [fallback])[0])


class Overlay:
    def __init__(self, rooms=None):
        self._rooms = rooms or {}

    def rooms(self):
        return self._rooms


def ways_of(laid, exits, overlay=None):
    w = type("W", (), {})()
    w.catalogue, w.overlay = Catalogue(exits), overlay or Overlay()
    w.resolve = lambda rid: w.overlay.rooms().get(rid, {})
    ways = type("Ways", (), {})()
    ways.w, ways.laid, ways.shell = w, laid, set()
    return ways


def profile(heights):
    return [(i * ground_faces.SAMPLE, h, 0.0) for i, h in enumerate(heights)]


class Faces(unittest.TestCase):
    def test_a_cliff_in_the_profile_is_one_face_and_a_gentle_slope_none(self):
        section = profile([0.0, 0.0, 0.0, 3.0, 3.0, 3.0])
        self.assertEqual(ground_faces.faces_of(section), [[2, 3]])
        self.assertEqual(ground_faces.face_of(section, False), [2, 3])
        gentle = profile([0.0, 0.2, 0.4, 0.6, 0.8])
        self.assertEqual(ground_faces.faces_of(gentle), [])
        self.assertEqual(ground_faces.face_of(gentle, False), [])
        self.assertEqual(ground_faces.face_of(gentle, True), [0, 4])

    def test_a_short_ledge_between_two_steep_runs_joins_them_into_one_face(self):
        section = profile([0.0, 2.0, 2.0, 4.0, 4.0, 4.0, 4.0, 4.0])
        self.assertEqual(ground_faces.faces_of(section), [[0, 3]])
        self.assertEqual(ground_faces.climb_measure({"profile": section, "faces": [[0, 3]]}), (4.0, 4.0 / 1.5))


class Piece(unittest.TestCase):
    def way(self, heights, land=True):
        section = profile(heights)
        return {"profile": section, "rise": section[-1][1] - section[0][1], "run": section[-1][0], "face": [], "land": land}

    def test_the_profile_chooses_path_steps_ledge_or_ladder(self):
        self.assertEqual(ground_piece.choose(self.way([0.0] * 9), ""), "path")
        self.assertEqual(ground_piece.choose(self.way([0.4 * i for i in range(9)]), ""), "steps")
        ledge = [0.0, 0.0, 1.0, 2.0, 3.0, 3.0]
        self.assertEqual(ground_piece.choose(self.way(ledge), ""), "ledge")
        self.assertEqual(ground_piece.choose(self.way(ledge), "", wide=False), "ladder")
        self.assertEqual(ground_piece.choose(self.way([0.0, 0.0, 4.0, 4.0]), ""), "ladder")

    def test_words_and_the_hand_override_the_profile(self):
        way = self.way([0.0, 0.0, 1.0, 2.0, 3.0, 3.0])
        self.assertEqual(ground_piece.choose(way, "", "a ladder leans on the rock"), "ladder")
        self.assertEqual(way["chosen_by"], "words")
        way = self.way([0.0] * 9)
        self.assertEqual(ground_piece.choose(way, "climb"), "ladder")
        self.assertEqual((way["chosen_by"], way["face"]), ("hand", [0, 8]))

    def test_a_way_its_door_calls_a_path_is_the_cut_path_up_a_face_whatever_the_rooms_say(self):
        way = self.way([0.0, 0.0, 4.0, 4.0])
        self.assertEqual(ground_piece.choose(way, "", "the sheer drop", wide=False, path=True), "ledge")
        self.assertEqual((way["chosen_by"], way["faces"]), ("words", [way["face"]]))
        self.assertEqual(ground_piece.choose(self.way([0.0] * 9), "", path=True), "path")
        self.assertEqual(ground_piece.choose(self.way([0.0, 0.0, 4.0, 4.0]), "climb", path=True), "ladder")

    def test_the_doors_name_on_either_end_of_the_pair_says_the_way_is_a_path(self):
        rooms = {"1": {"exits": {"up": {"outgoing": ["2"], "door_name": "path", "flags": ["DOOR"]}}},
                 "2": {"exits": {"down": {"outgoing": ["1"], "flags": ["DOOR"]}}}}
        world = SimpleNamespace(catalogue=SimpleNamespace(rooms=rooms))
        self.assertTrue(ground_plan.mapped_path(world, "2", "1"))
        rooms["1"]["exits"]["up"]["door_name"] = "hatch"
        self.assertFalse(ground_plan.mapped_path(world, "1", "2"))

    def test_off_the_land_a_short_rise_is_steps_a_tall_one_an_arrow(self):
        self.assertEqual(ground_piece.choose(self.way([0.0, 0.0, 2.0, 2.0], land=False), ""), "steps")
        self.assertEqual(ground_piece.choose(self.way([0.0, 0.0, 9.0, 9.0], land=False), ""), "arrow")
        self.assertEqual(ground_piece.choose(self.way([0.0, 1.0], land=False) | {"run": 0.2}, ""), "arrow")


class Look(unittest.TestCase):
    def test_a_ladders_look_follows_the_hand_then_the_words_then_the_seed(self):
        way = {"piece": "ladder", "profile": profile([0.0, 5.0]), "faces": [[0, 1]], "rise": 5.0}
        self.assertEqual(ground_look.look_of(dict(way), "climb", "", "1|2"), "holds")
        self.assertEqual(ground_look.look_of(dict(way), "", "iron pegs in the rock", "1|2"), "iron")
        seeded = dict(way)
        ground_look.look_of(seeded, "", "", "1|2")
        self.assertIn(seeded["look_by"], ("seed", "wild"))
        self.assertEqual(seeded["look"], ground_look.look_of(dict(way), "", "", "1|2"))

    def test_the_seed_is_a_share_of_the_pair_key(self):
        values = [ground_look.seeded("%d|%d" % (i, i + 1), 1) for i in range(50)]
        self.assertTrue(all(0.0 <= value < 1.0 for value in values))
        self.assertGreater(len(set(values)), 40)
        self.assertEqual(ground_look.seeded("10|20", 3), ground_look.seeded("10|20", 3))


class Ledges(unittest.TestCase):
    def test_a_ledge_zigzags_up_a_slope_in_lanes_from_foot_to_top(self):
        ramp = lambda x, z: max(0.0, min(6.0, x - 4.0))
        foot, top = (2.0, 0.0, 0.0), (12.0, 6.0, 0.0)
        course = ledge_course.zigzag(ramp, foot, top, (1.0, 0.0), (0.0, 1.0))
        self.assertEqual((course[0], course[-1]), (foot, top))
        heights = [p[1] for p in course]
        self.assertEqual(heights, sorted(heights))
        self.assertGreater(len(set(round(p[2], 3) for p in course)), 2)
        self.assertTrue(ledge_course.ledge_whole(course))

    def test_stacked_lanes_on_a_sheer_face_of_the_height_grid_keep_their_planned_heights(self):
        laid = laid_out(PAIR, on_grid(cliff(9.0, 0.0, 14.0)))
        way = ground_between.between(laid, (0.0, 0.0, 0.0), (16.0, 14.0, 0.0), True)
        self.assertEqual(way["piece"], "ledge")
        course = way["course"]
        self.assertTrue(ledge_course.ledge_whole(course))
        self.assertTrue(ledge_course.against_face(laid.at, course))
        lanes = course[1:-1]
        self.assertAlmostEqual(lanes[-1][1], 14.0, 4)
        self.assertGreater(max(abs(p[1] - laid.at(p[0], p[2])) for p in lanes), 3.0)
        self.assertTrue(any(math.hypot(a[0] - b[0], a[2] - b[2]) < 1.0 and abs(a[1] - b[1]) > 2.0 for a in lanes for b in lanes))

    def test_every_tread_stands_out_from_where_the_face_reaches_its_height(self):
        ramp = lambda x, z: max(0.0, min(6.0, x - 4.0))
        course = ledge_course.zigzag(ramp, (2.0, 0.0, 0.0), (12.0, 6.0, 0.0), (1.0, 0.0), (0.0, 1.0))
        for p, out in zip(course[1:-1], ledge_shelf.outs(course)):
            reached = 4.0 + min(max(p[1], ledge_course.END_IN), 6.0 - ledge_course.END_IN)
            self.assertAlmostEqual(p[0], reached - ledge_course.LEDGE_OFF - out, 4)

    def test_a_ledge_is_walked_from_door_to_door_by_its_legs_and_treads(self):
        laid = laid_out(PAIR, on_grid(cliff(9.0, 0.0, 14.0)))
        for a, b in (((0.0, 0.0, 0.0), (16.0, 14.0, 0.0)), ((16.0, 14.0, 0.0), (0.0, 0.0, 0.0))):
            way = ground_between.between(laid, a, b, True)
            route = ground_anchor.walked(way)
            self.assertEqual((route[0], route[-1]), (a, b))
            treads = way["course"][1:-1]
            self.assertTrue(all(p in route for p in treads))
            for p, q in itertools.pairwise(route):
                level = math.hypot(q[0] - p[0], q[2] - p[2])
                self.assertLess(level, 1.3)
                self.assertLessEqual(abs(q[1] - p[1]), 0.81 * max(level, 0.05))
            for p in route:
                if p not in treads:
                    self.assertAlmostEqual(laid.at(p[0], p[2]), p[1], 2)

    def test_a_shelf_buried_or_off_its_face_is_refused(self):
        course = [(0.0, 0.0, 0.0), (4.0, 1.0, -1.0), (4.0, 1.4, 0.0), (4.0, 1.8, 1.0), (8.0, 2.0, 0.0)]
        self.assertTrue(ledge_course.against_face(cliff(4.5, 0.0, 2.0), course))
        self.assertFalse(ledge_course.against_face(cliff(3.5, 0.0, 2.0), course))
        self.assertFalse(ledge_course.against_face(cliff(6.5, 0.0, 2.0), course))

    def test_a_face_with_no_whole_course_is_a_ladder_in_stages(self):
        spur = lambda x, z: 0.0 if x < 8.0 else 12.0 if abs(z) < 0.8 else 0.0
        way = ground_between.between(laid_out(PAIR, spur), (0.0, 0.0, 0.0), (16.0, 12.0, 0.0), True)
        self.assertEqual((way["piece"], way["chosen_by"]), ("ladder", ground_between.NO_COURSE))
        self.assertGreater(len(way["stages"]), 1)
        self.assertNotIn("course", way)

    def test_the_land_round_the_face_is_in_the_rooms_reads(self):
        face = cliff(8.0, 0.0, 14.0)
        laid, raised = (laid_out(PAIR, lambda x, z, beside=beside: face(x, z) + (beside if z > 2.0 else 0.0)) for beside in (0.0, 1.0))
        reads.begin()
        try:
            way = ground_between.between(laid, (0.0, 0.0, 0.0), (16.0, 14.0, 0.0), True)
        finally:
            found = reads.end()
        self.assertEqual(way["piece"], "ledge")
        kept = reads.Checked(laid.sources()).digests(found)
        self.assertEqual(reads.Checked(laid.sources()).moved(kept), set())
        moved = reads.Checked(raised.sources()).moved(kept)
        self.assertTrue(moved)
        self.assertTrue(all(token.startswith("land_at:") for token in moved))

    def test_a_vector_is_hashed_as_godot_prints_it(self):
        self.assertEqual(ledge_course.vector_text((801.0, 4.0, -0.5)), "(801.0, 4.0, -0.5)")
        self.assertEqual(ledge_course.vector_text((798.473388671875, 11.2254066467285, 0.1)), "(798.4734, 11.22541, 0.1)")


class Between(unittest.TestCase):
    def test_on_the_land_the_profile_follows_it_between_the_ends(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}}, height=lambda x, z: x * 0.1)
        way = ground_between.between(laid, (0.0, 5.0, 0.0), (4.0, 5.0, 0.0), True)
        self.assertEqual(len(way["profile"]), 9)
        self.assertEqual(way["profile"][0][1], 5.0)
        self.assertAlmostEqual(way["profile"][4][1], 0.2, 6)
        self.assertEqual(way["profile"][-1][1], 5.0)

    def test_off_the_land_each_half_keeps_its_rooms_floor(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}}, height=lambda x, z: 99.0)
        way = ground_between.between(laid, (0.0, 1.0, 0.0), (4.0, 3.0, 0.0), False)
        self.assertEqual([p[1] for p in way["profile"]], [1.0] * 4 + [3.0] * 5)
        way = ground_between.between(laid, (0.0, 1.0, 0.0), (4.0, 3.0, 0.0), False, land_a=True)
        self.assertEqual([p[1] for p in way["profile"]][1:4], [99.0] * 3)

    def test_a_ladder_on_the_land_climbs_its_face_in_stages(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}}, height=cliff(2.0, 0.0, 9.0))
        way = ground_between.between(laid, (0.0, 0.0, 0.0), (4.0, 9.0, 0.0), True, "ladder")
        self.assertEqual(way["piece"], "ladder")
        stages = way["stages"]
        self.assertEqual(len(stages), 2)
        self.assertEqual(stages[0][1], stages[1][0])
        self.assertLess(stages[0][0][0], 2.0)


class Ends(unittest.TestCase):
    def test_an_end_stands_inside_its_room_toward_the_other(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (2, 0, 0)}})
        end = ground_ends.end_of(laid, "1", "2")
        self.assertGreater(end[0], 0.0)
        self.assertEqual(end[2], 0.0)

    def test_an_end_on_a_wide_plate_is_kept_off_the_rooms_edge(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (2, 0, 0)}}, held=("1",))
        laid.land.plates = {"1": {"c": [0.0, 0.0], "rim": [8.0] * plate_rim.BEARINGS}}
        self.assertAlmostEqual(ground_ends.way_end(laid, "1", "2")[0], 7.7, 5)
        self.assertAlmostEqual(ground_ends.end_of(laid, "1", "2")[0], ground_ends.CELL * 0.5 - ground_ends.EDGE_KEEP, 5)

    def test_an_end_leaves_its_rooms_middle_toward_the_other_wherever_its_plate_stands(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (2, 0, 0)}}, held=("1",))
        laid.land.plates = {"1": {"c": [0.0, 0.25], "rim": [8.0] * plate_rim.BEARINGS}}
        end = ground_ends.way_end(laid, "1", "2")
        self.assertAlmostEqual(end[2], 0.0, 5)
        self.assertAlmostEqual(end[0], (7.7 ** 2 - 4.0 ** 2) ** 0.5, 3)
        self.assertAlmostEqual(ground_ends.end_of(laid, "1", "2")[2], 0.0, 5)

    def test_an_end_on_the_land_walks_in_to_where_the_land_meets_the_floor(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}}, height=lambda x, z: 0.0 if x < 2.0 else 5.0, held=("1",))
        met = ground_ends.meet_floor(laid, "1", (6.0, 5.0, 0.0))
        self.assertEqual((met[0], met[1]), (1.5, 0.0))

    def test_a_way_between_two_waters_runs_from_the_waterline_to_the_lip(self):
        def fall(x, z):
            return min(max(x - 8.0, -1.0), 3.0)
        laid = laid_out(PAIR, height=fall, held=("1", "2"), floors={"2": 3.0}, water={"1": 1, "2": 2})
        a, b = ground_ends.over_the_water(laid, "1", "2", (0.0, -1.0, 0.0), (16.0, 3.0, 0.0))
        self.assertEqual(a, (8.0, 0.0, 0.0))
        self.assertEqual(b, (11.0, 3.0, 0.0))
        ends = (0.0, -1.0, 0.0), (16.0, 3.0, 0.0)
        dry = laid_out(PAIR, height=fall, held=("1", "2"), floors={"2": 3.0}, water={"1": 1})
        step = laid_out(PAIR, height=fall, held=("1", "2"), floors={"2": 0.5}, water={"1": 1, "2": 2})
        for other in (dry, step):
            self.assertEqual(ground_ends.over_the_water(other, "1", "2", *ends), ends)

    def test_each_end_of_a_way_between_two_waters_stays_in_its_own_room(self):
        def pool(x, z):
            return -1.0 if x < 9.0 else 3.0
        def basin(x, z):
            return -1.0 if x < 6.0 else 3.0
        for fall, ends in ((pool, (8.0, 9.0)), (basin, (5.5, 8.0))):
            laid = laid_out(PAIR, height=fall, held=("1", "2"), floors={"2": 3.0}, water={"1": 1, "2": 2})
            a, b = ground_ends.over_the_water(laid, "1", "2", (0.0, -1.0, 0.0), (16.0, 3.0, 0.0))
            self.assertEqual((a, b), ((ends[0], 0.0, 0.0), (ends[1], 3.0, 0.0)), fall.__name__)

    def test_a_fall_moves_both_ends_a_cell_aside_across_the_way(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (0, 1, 0)}})
        self.assertEqual(ground_ends.aside_of(laid, "1", "2", 1.0), (ground_ends.CELL, 0.0, 0.0))
        self.assertEqual(ground_ends.aside_of(laid, "1", "2", 0.0), (0.0, 0.0, 0.0))

    def test_a_ledge_needs_a_room_wide_enough_across_the_way(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (1, 0, 0), "size": (1.0, 0.5)}})
        self.assertFalse(ground_ends.wide_enough(laid, "1", "2"))
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (1, 0, 0)}})
        self.assertTrue(ground_ends.wide_enough(laid, "1", "2"))


class Decks(unittest.TestCase):
    def test_a_ladder_over_a_decks_side_stands_on_the_water_where_no_bank_rises(self):
        laid = laid_out({"deck": {"cell": (0, 0, 0)}, "river": {"cell": (0, 0, 0)}}, height=lambda x, z: -5.0, held=("river",),
                        floors={"deck": 3.0}, water={"river": 1}, levels=[float("nan"), -1.0])
        w = type("W", (), {"catalogue": Catalogue({"deck": {}, "river": {}})})()
        w.catalogue.rooms["river"]["fields"]["terrain"] = ["WATER"]
        ladder = deck_ends.deck_ladder(laid, w, "deck", "river", 1)
        self.assertTrue(ladder["pier"])
        self.assertEqual(ladder["foot"][1], -1.0)
        self.assertEqual(ladder["head"][1], 3.0)

    def test_a_bridge_ladder_skips_a_high_cliff_abutment_and_lands_on_the_low_bank_clear_of_rock(self):
        def gorge(x, z):
            if z < -1.0:
                return 10.8 + max(0.0, x - 3.8) * 1.5
            if z < 2.0:
                return 10.8 - (z + 1.0) * 3.5
            return 0.2

        laid = laid_out({"deck": {"cell": (0, 0, 0)}, "river": {"cell": (0, 0, 0), "under": ["deck", "n", "s"]}}, height=gorge, held=("river",),
                        floors={"deck": 12.0, "river": 0.0}, water={"river": 1}, levels=[float("nan"), 0.0])
        w = type("W", (), {"catalogue": Catalogue({"deck": {}, "river": {}})})()
        w.catalogue.rooms["river"]["fields"]["terrain"] = ["WATER"]
        ladder = deck_ends.deck_ladder(laid, w, "deck", "river", 1)
        self.assertFalse(ladder["pier"])
        self.assertLessEqual(ladder["foot"][1], deck_ends.BANK_ABOVE)
        head, out = ladder["head"], ladder["out"]
        across = (-out[2], 0.0, out[0])
        for reach_out in (-deck_ends.LADDER_FOOT_IN, 0.0, deck_ends.LADDER_FOOT_OUT):
            for shift in (-deck_ends.LADDER_HALF, 0.0, deck_ends.LADDER_HALF):
                px = head[0] + out[0] * reach_out + across[0] * shift
                pz = head[2] + out[2] * reach_out + across[2] * shift
                self.assertLessEqual(gorge(px, pz), ladder["foot"][1] + 0.01)

    def test_a_bridge_ladder_over_sheer_cliffs_falls_back_to_a_pier_on_the_water(self):
        laid = laid_out({"deck": {"cell": (0, 0, 0)}, "river": {"cell": (0, 0, 0), "under": ["deck", "n", "s"]}},
                        height=lambda x, z: 10.8 if z < 0.0 else -2.0, held=("river",),
                        floors={"deck": 12.0, "river": 0.0}, water={"river": 1}, levels=[float("nan"), 0.0])
        w = type("W", (), {"catalogue": Catalogue({"deck": {}, "river": {}})})()
        w.catalogue.rooms["river"]["fields"]["terrain"] = ["WATER"]
        ladder = deck_ends.deck_ladder(laid, w, "deck", "river", 1)
        self.assertTrue(ladder["pier"])
        self.assertEqual(ladder["foot"][1], 0.0)

    def test_a_ladder_beside_a_bridge_model_hangs_at_the_outer_face_of_its_drawn_deck(self):
        for deck, edge in (("deck", 3.5), ("116166", 0.72), ("11216", 1.285)):
            laid = laid_out({deck: {"cell": (0, 0, 0)}, "river": {"cell": (0, 0, 0), "under": [deck, "n", "s"]}}, height=lambda x, z: -5.0,
                            held=("river",), floors={deck: 3.0}, water={"river": 1}, levels=[float("nan"), -1.0])
            w = type("W", (), {"catalogue": Catalogue({deck: {}, "river": {}})})()
            w.catalogue.rooms["river"]["fields"]["terrain"] = ["WATER"]
            ladder = deck_ends.deck_ladder(laid, w, deck, "river", 1)
            self.assertAlmostEqual(abs(ladder["head"][0]), edge + deck_ends.LADDER_OUT, msg=deck)
            flight = deck_ends.beside_ends(laid, deck, "river", 1)
            self.assertAlmostEqual(abs(flight[0][0]), edge + 0.5 * ws.number("width"), places=5, msg=deck)

    def test_the_outer_edge_of_a_turned_bridge_model_follows_its_turn(self):
        along, out = (-1.0, 0.0, 0.0), (0.0, 0.0, -1.0)
        near, middle, far = (deck_ends.outer_edge("5549", along, out, u) for u in (6.4, 0.0, -6.4))
        self.assertAlmostEqual(middle, 1.76, places=2)
        self.assertAlmostEqual(near, 1.20, places=2)
        self.assertAlmostEqual(far, 2.32, places=2)

    def test_the_bakes_check_measures_a_bridge_ladder_from_the_edge_its_maker_hung_it_on(self):
        from bake.verification import way_rules
        from bake.ways import ground_anchor

        def faults(room, direction, far, support, inward=0.0):
            (ox, oy), line = support["normal"], support["line"]
            moved = [[x - ox * inward, y - oy * inward, z] for x, y, z in line]
            return way_rules.ladder_faults({room: {direction: {"far": far, "support": {**support, "line": moved}}}}, lambda points: [-5.0] * len(points))

        for deck, side, aside in itertools.product(("deck", "116166", "11216", "5549"), range(4), (1.0, -1.0)):
            with self.subTest(deck=deck, side=side, aside=aside):
                laid = laid_out({deck: {"cell": (0, 0, 0)}, "river": {"cell": (0, 0, 0), "under": [deck, "n", "s"]}}, height=lambda x, z: -5.0,
                                held=("river",), floors={deck: 3.0}, water={"river": 1}, levels=[float("nan"), -1.0])
                w = type("W", (), {"catalogue": Catalogue({deck: {}, "river": {}})})()
                w.catalogue.rooms["river"]["fields"]["terrain"] = ["WATER"]
                ladder = deck_ends.deck_ladder(laid, w, deck, "river", side, aside)
                support = ground_anchor.ground_support(laid, deck, {"deck_ladder": ladder, "a": ladder["head"], "b": ladder["foot"]})
                for room, direction, far in ((deck, "down", "river"), ("river", "up", deck)):
                    self.assertEqual(faults(room, direction, far, support), [])
                    on = ["%s %s: its ladder stands on the deck" % (room, direction)]
                    self.assertEqual(faults(room, direction, far, support, deck_ends.LADDER_OUT + 0.05), on)

    def test_a_deck_ladders_down_record_arrives_on_the_deck_never_in_the_air_outside_it(self):
        from bake.shared import way_shape as ws
        from bake.ways import way_encode

        anchor = {"at": [3.8, -3.5, 0.0], "facing": 270.0, "size": [1.6, 2.0], "way": "rope_ladder",
                  "placed_by": "ground", "beside_deck": True, "facing_way": "arrow", "drawn_here": False,
                  "ground_way": {"piece": "rope"}, "support": {"kind": "deck", "normal": [1.0, 0.0]}}
        row = way_encode.encode("down", anchor)
        self.assertIn(way_encode.ARRIVE_OFF, row)
        self.assertIn("arrow_off", row)
        decoded = way_encode.decode(row, "down")
        at = decoded[ws.ARRIVE_AT]
        arrived = ws.in_room("down", decoded, (float(at[0]), 0.0, float(at[1])))
        self.assertLess(abs(float(arrived[0])), ws.number("deck_width") * 0.5)
        self.assertAlmostEqual(float(arrived[2]), 3.5, places=2)

        pier = {"at": [-8.3, 0.0, 0.0], "facing": 90.0, "size": [1.6, 2.0], "way": "rope_ladder",
                "placed_by": "ground", "beside_deck": True, "facing_way": "arrow", "drawn_here": False,
                "ground_way": {"piece": "rope"}, "support": {"kind": "deck", "normal": [-1.0, 0.0]}}
        pier_row = way_encode.encode("down", pier)
        pier_decoded = way_encode.decode(pier_row, "down")
        pier_at = pier_decoded[ws.ARRIVE_AT]
        pier_arrived = ws.in_room("down", pier_decoded, (float(pier_at[0]), 0.0, float(pier_at[1])))
        self.assertGreater(float(pier_arrived[0]), -ground_ends.CELL * 0.5)
        self.assertLess(float(pier_arrived[0]), ground_ends.CELL * 0.5)

    def test_the_hands_point_picks_the_bank_and_the_side_of_the_deck(self):
        self.assertEqual(deck_ends.deck_choice(1, (0.0, 2.0)), (1, 1))
        self.assertEqual(deck_ends.deck_choice(1, (-1.0, -2.0)), (3, 1))
        self.assertEqual(deck_ends.deck_choice(1, (-1.0, 2.0)), (1, -1))

    def test_a_drop_is_only_between_a_fixed_room_and_a_lower_floor(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (0, 0, 0)}}, fixed=("1",))
        laid.grounds["1"]["bf"], laid.grounds["2"]["bf"] = 4.0, 1.0
        self.assertEqual(deck_ends.deck_drop(laid, "1", "2", "down"), 3.0)
        self.assertTrue(math.isnan(deck_ends.deck_drop(laid, "1", "2", "up")))


class Pier:
    def __init__(self, water_sides=("north", "south", "west"), deck=2.0 * grid.LEVEL_HEIGHT, bed=-3.0):
        self.laid = laid_out({"pier": {"cell": (0, 0, 1)}, "sea": {"cell": (0, 0, 0)}}, held=("sea",), floors={"pier": deck - grid.LEVEL_HEIGHT},
                             water={"sea": 1}, levels=[float("nan"), 0.5], height=lambda x, z: bed)
        self.w = type("W", (), {})()
        self.w.catalogue = Catalogue({"pier": {"down": ["sea"]}, "sea": {}}, {"pier": "Narrow Pier", "sea": "Shallow Shoreline"})
        self.w.catalogue.rooms["pier"]["fields"]["terrain"] = ["CITY"]
        self.w.catalogue.rooms["sea"]["fields"]["terrain"] = ["WATER"]
        self.w.catalogue.exits_of = lambda rid: self.w.catalogue.rooms[rid]["exits"]
        self.w.catalogue.entry_targets = lambda entry: list(entry.get("outgoing", ()))
        self.w.overlay = Overlay({"pier": {"waterfront": {"kind": "pier", "deck": "planks", "water_sides": list(water_sides)}}})
        self.w.resolve = lambda rid: self.w.overlay.rooms().get(rid, {})
        self.w.sky = type("Sky", (), {"indoor": staticmethod(lambda rid: False)})()
        self.w.layout = None
        self.ways = type("Ways", (), {})()
        self.ways.w, self.ways.laid, self.ways.shell = self.w, self.laid, set()
        self.deck = self.laid, self.w, "pier", "sea"

    def placed(self, way):
        ground = ground_placed.Ground()
        plan = ground.planned(self.ways, "pier", "down", "sea", way, "", "pier", None)
        return ground.placed(self.ways, "pier", "down", "sea", way, "pier", plan, [False] * 4)


class PierWays(unittest.TestCase):
    def test_a_decks_way_down_to_its_water_is_a_ground_way_not_a_column(self):
        pier = Pier()
        self.assertEqual(deck_ends.deck_of(pier.w, pier.laid, "pier", "sea", "down"), "pier")
        self.assertTrue(ground_reach.applies(pier.laid, "pier", "sea", False, "pier"))

    def test_the_ladder_hangs_past_the_end_the_pier_runs_out_to_with_its_foot_on_the_water(self):
        pier = Pier()
        self.assertEqual(deck_ends.run_out(pier.w, "pier"), 0)
        ladder = deck_ends.deck_ladder(pier.laid, pier.w, "pier", "sea", 0)
        half = ground_ends.CELL * 0.5
        self.assertLess(ladder["head"][0], -half)
        self.assertAlmostEqual(ladder["head"][1], pier.laid.stand_height("pier"), places=4)
        self.assertEqual(ladder["foot"][1], 0.5)
        self.assertTrue(ladder["pier"])

    def test_a_low_decks_ladder_ends_on_the_water_and_its_base_goes_on_under_it_to_a_ladders_least_length(self):
        for over, bed in ((0.5, -3.0), (0.05, -3.0), (0.5, 0.2)):
            with self.subTest(over=over, bed=bed):
                pier = Pier(deck=0.5 + over, bed=bed)
                ladder = deck_ends.deck_ladder(pier.laid, pier.w, "pier", "sea", 0)
                self.assertTrue(ladder["pier"])
                self.assertEqual(ladder["foot"][1], 0.5)
                self.assertAlmostEqual(ladder["base"][1], max(bed, 0.5 + over - deck_ends.LADDER_LEAST), places=4)
                self.assertEqual((ladder["base"][0], ladder["base"][2]), (ladder["head"][0], ladder["head"][2]))

    def test_a_low_decks_way_down_is_the_decks_ladder_and_both_its_ends_stay_out_of_the_deep(self):
        pier = Pier(deck=1.0)
        way = {"kind": "ladder", "origin": "deck", "evidence": "a way between a deck and the water under it", "material": "wood",
               "door": False, "said": "ladder"}
        anchor = pier.placed(way)
        self.assertEqual((anchor["branch"], anchor["way"], anchor["drawn_here"]), ("deck ladder", "rope_ladder", True))
        self.assertEqual(min(point[1] for point in anchor["ground_way"]["profile"]), 0.5)
        self.assertEqual([end[2] for end in anchor["support"]["line"]], [1.0, 0.0])

    def test_a_deck_as_high_over_its_water_as_a_ladder_is_long_has_no_base_and_one_nearer_its_bank_no_ladder(self):
        pier = Pier(deck=1.5)
        self.assertNotIn("base", deck_ends.deck_ladder(pier.laid, pier.w, "pier", "sea", 0))
        self.assertEqual(deck_ends.deck_ladder(*Pier(deck=1.0, bed=0.6).deck, 0), {})
        self.assertEqual(deck_ends.deck_ladder(*Pier(deck=0.4).deck, 0), {})

    def test_the_water_rooms_words_choose_no_way_it_has_no_exit_for(self):
        pier = Pier()
        pier.w.catalogue.rooms["sea"]["fields"]["description"] = ["The land rises up out of the waters in a very gentle slope."]
        self.assertEqual(deck_ends.deck_mode(pier.w, "sea", "pier"), "ladder")

    def test_a_named_or_defaulted_ladder_from_a_deck_is_the_decks_ladder_never_stairs_or_a_well(self):
        pier = Pier()
        way = {"kind": "ladder", "origin": "deck", "evidence": "a way between a deck and the water under it", "material": "wood",
               "door": False, "said": "ladder"}
        anchor = pier.placed(way)
        self.assertIn("ground_way", anchor)
        self.assertNotIn(anchor["way"], ("stairs", "slope", "hole", "trapdoor"))
        self.assertEqual(anchor["branch"], "deck ladder")
        self.assertEqual(anchor["support"]["kind"], "deck")
        self.assertTrue(anchor["beside_deck"])
        self.assertIn("deck_ladder", anchor["ground_way"])


class Plan(unittest.TestCase):
    def test_the_way_runs_from_the_lower_id_and_the_room_whose_exit_leads_draws_it(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (2, 0, 0)}}, held=("1", "2"),
                        height=lambda x, z: max(0.0, min(2.0, (x - 4.0) * 0.1)), floors={"2": 2.0})
        ways = ways_of(laid, {"1": {}, "2": {"down": ["1"]}})
        way = ground_plan.plan(ways, "2", "1")
        self.assertEqual((way["lo"], way["hi"]), ("1", "2"))
        self.assertEqual(way["builder"], "2")
        self.assertIn(way["piece"], ("steps", "path"))

    def test_a_pair_joined_by_a_side_exit_or_one_reach_of_water_shows_an_arrow(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (2, 0, 0)}}, held=("1", "2"))
        ways = ways_of(laid, {"1": {"east": ["2"], "up": ["2"]}, "2": {}})
        self.assertEqual((ground_plan.plan(ways, "1", "2")["piece"], ground_plan.plan(ways, "1", "2")["chosen_by"]), ("arrow", "side"))
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (2, 0, 0)}}, held=("1", "2"), water={"1": 3, "2": 3})
        way = ground_plan.plan(ways_of(laid, {"1": {"up": ["2"]}, "2": {}}), "1", "2")
        self.assertEqual((way["piece"], way["chosen_by"]), ("arrow", "water"))

    def test_a_ledge_that_becomes_an_arrow_keeps_no_course_and_is_walked_over_the_land(self):
        cells = {"1": {"cell": (0, 0, 0)}, "2": {"cell": (2, 0, 0)}}
        cases = (({"up": ["2"]}, None, "ledge"), ({"east": ["2"], "up": ["2"]}, None, "side"), ({"up": ["2"]}, {"1": 3, "2": 3}, "water"))
        for exits, water, by in cases:
            laid = laid_out(cells, on_grid(cliff(16.0, 0.0, 14.0)), held=("1", "2"), floors={"2": 14.0}, water=water)
            way = ground_plan.plan(ways_of(laid, {"1": exits, "2": {}}), "1", "2")
            if by == "ledge":
                self.assertEqual(way["piece"], "ledge")
                self.assertGreater(len(ground_anchor.walked(way)), len(way["profile"]))
                continue
            self.assertEqual((way["piece"], way["chosen_by"]), ("arrow", by))
            self.assertNotIn("course", way)
            self.assertNotIn("legs", way)
            self.assertEqual(ground_anchor.walked(way), list(way["profile"]))


class BehindTheSide(unittest.TestCase):
    CELLS = MappingProxyType({0: (-1, 0, 0), 1: (0, 1, 0), 2: (1, 0, 0), 3: (0, -1, 0)})

    def placed(self, side, flags=("DOOR",), rise=3.0, found=None):
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": self.CELLS[side]}}, floors={"2": rise})
        ways = ways_of(laid, {"1": {"up": ["2"]}, "2": {"down": ["1"]}})
        for room in ways.w.catalogue.rooms.values():
            for entry in room["exits"].values():
                entry["flags"] += flags
        way = ground_plan.plan(ways, "1", "2")
        before = dict(way)
        with mock.patch.object(boundary, "flight_side", return_value=side if found is None else found):
            ground_plan.behind_side(ways, way, "Stairs lead up.  ")
        return laid, before, way

    def test_the_flight_climbs_from_the_shared_side_into_the_upper_room(self):
        turns = ((0, 0, -1.0), (2, 2, -1.0), (0, 1, 1.0), (2, 3, 1.0))
        for (side, (along, index, sign)), flags in itertools.product(enumerate(turns), ((), ("DOOR",))):
            laid, _before, way = self.placed(side, flags)
            foot, head = way["a"], way["b"]
            plane = ground_ends.bounds(laid, "1", 0.0)[index]
            inside = ground_ends.bounds(laid, "2", ground_ends.EDGE_KEEP)
            self.assertEqual(way["piece"], "steps", side)
            self.assertAlmostEqual(foot[along], plane, places=4, msg=side)
            self.assertGreater((head[along] - plane) * sign, 0.0, side)
            for axis, low, high in ((0, inside[0], inside[1]), (2, inside[2], inside[3])):
                self.assertTrue(low - 0.001 <= head[axis] <= high + 0.001, (side, axis))
            self.assertEqual((foot[1], head[1]), (0.0, 3.0), side)
            self.assertLessEqual(3.0 / abs(head[along] - foot[along]), ground_ends.MODEL_GRADE + 0.001, side)
            self.assertEqual((way["profile"][0][along], way["profile"][-1][along]), (foot[along], head[along]), side)

    def test_the_flight_is_walked_up_one_even_slope(self):
        for side, along in enumerate((0, 2, 0, 2)):
            _laid, _before, way = self.placed(side)
            foot, head = way["a"], way["b"]
            points = ground_anchor.walked(way)
            self.assertGreater(len(points), 2, side)
            for point in points:
                share = (point[along] - foot[along]) / (head[along] - foot[along])
                self.assertAlmostEqual(point[1], foot[1] + (head[1] - foot[1]) * share, places=3, msg=side)

    def test_an_open_flight_keeps_its_place_where_the_lower_floor_already_rises_to_the_upper_one(self):
        relief = [0.0] * relief_height.LIFT_AT + [0.0, 0.0, 0.0, 3.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
        with mock.patch.object(land_layout.LandLayout, "relief", lambda _laid, rid: relief if rid == "1" else []):
            _laid, before, way = self.placed(2, ())
            self.assertEqual(way, before)
            _laid, before, way = self.placed(2, ("DOOR",))
            self.assertNotEqual(way, before)

    def test_the_flight_keeps_its_place_without_a_step_or_an_opening_in_the_side(self):
        for given in ({"rise": 0.0}, {"found": -1}):
            _laid, before, way = self.placed(2, **given)
            self.assertEqual(way, before, given)


class Passage(unittest.TestCase):
    def test_a_passage_line_is_open_until_it_meets_another_room_of_the_storey(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (4, 0, 0)}, "3": {"cell": (2, 0, 0)}})
        share = ground_passage.passage_open(laid, "1", "2", (0.0, 0.0, 0.0), (64.0, 0.0, 0.0))
        self.assertGreater(share, 0.2)
        self.assertLess(share, 0.5)
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (4, 0, 0)}})
        self.assertEqual(ground_passage.passage_open(laid, "1", "2", (0.0, 0.0, 0.0), (64.0, 0.0, 0.0)), 1.0)


class Anchor(unittest.TestCase):
    def test_the_end_faces_the_other_end_and_the_builder_draws_it(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (1, 0, 0)}})
        way = {"a": (4.0, 0.0, 0.0), "b": (12.0, 2.0, 0.0), "lo": "1", "hi": "2", "piece": "steps", "builder": "1", "rise": 2.0,
               "profile": [(4.0, 0.0, 0.0), (12.0, 2.0, 0.0)]}
        anchor = ground_anchor.anchor_for(laid, "1", way)
        self.assertEqual((anchor["at"], anchor["facing"], anchor["way"]), ([4.0, 0.0, 0.0], 90.0, "stairs"))
        self.assertTrue(anchor["drawn_here"])
        other = ground_anchor.anchor_for(laid, "2", way)
        self.assertEqual((other["facing"], other["drawn_here"], other["facing_way"]), (270.0, False, "arrow"))
        self.assertEqual(list(other["ground_route"][0]), [-12.0, 0.0, 0.0])
        self.assertEqual(list(anchor["ground_route"][0]), [12.0, 2.0, 0.0])

    def test_a_stretched_rooms_end_and_route_are_written_in_the_rooms_own_frame(self):
        laid = laid_out({"1": {"cell": (0, 0, 0), "size": (2.0, 4.0)}, "2": {"cell": (3, 0, 0)}})
        way = {"a": (4.0, 0.0, -8.0), "b": (40.0, 2.0, -8.0), "lo": "1", "hi": "2", "piece": "steps", "builder": "1", "rise": 2.0,
               "profile": [(4.0, 0.0, -8.0), (40.0, 2.0, -8.0)]}
        anchor = ground_anchor.anchor_for(laid, "1", way)
        frame = way_records.RoomFrame.of(laid, "1")
        foot = anchor["ground_route"][-1]
        for name, spot in (("spot", frame.in_plan(anchor["at"])), ("route", frame.in_plan((foot[0], -foot[2])))):
            self.assertAlmostEqual(spot[0], 4.0, delta=0.05, msg=name)
            self.assertAlmostEqual(spot[1], 8.0, delta=0.05, msg=name)

    def test_a_ladder_up_the_land_is_held_by_its_face_turned_away_from_it(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}})
        way = {"a": (0.0, 0.0, 0.0), "b": (4.0, 6.0, 0.0), "piece": "ladder", "stages": []}
        support = ground_anchor.ground_support(laid, "1", way)
        self.assertEqual((support["kind"], support["normal"], support["of"]), ("face", [-1.0, 0.0], "land"))


class Placed(unittest.TestCase):
    def test_a_waterfall_on_the_side_toward_the_pair_moves_the_way_against_its_flow(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (0, 1, 0)}})
        w = type("W", (), {"overlay": Overlay({"1": {"waterfall": {"side": "north", "along": 0.5}}})})()
        self.assertEqual(ground_placed.fall_aside(w, laid, "1", "2"), -1.0)
        w.overlay = Overlay({"1": {"waterfall": {"side": "south", "along": 0.5}}})
        self.assertEqual(ground_placed.fall_aside(w, laid, "1", "2"), 0.0)

    def test_a_climb_stands_close_beside_a_stream_out_of_a_hole_and_clear_of_it(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (0, 1, 0)}})
        fall = {"side": "north", "partner": "wall", "width": 1.6}
        w = type("W", (), {"overlay": Overlay({"1": {"waterfall": fall}})})()
        whole = ground_ends.aside_of(laid, "1", "2", ground_placed.fall_aside(w, laid, "1", "2"))[0]
        fall["hole"] = 4.6
        close = ground_ends.aside_of(laid, "1", "2", ground_placed.fall_aside(w, laid, "1", "2"))[0]
        self.assertEqual(whole, ground_ends.CELL)
        self.assertGreater(close, fall["width"])
        self.assertLess(close, 2 * fall["width"])

    def test_the_pairs_text_reads_the_lower_id_first(self):
        w = type("W", (), {"catalogue": Catalogue({"1": {}, "2": {}}, {"1": "Foot", "2": "Top"})})()
        self.assertEqual(ground_placed.pair_text(w, "2", "1"), "Foot  Top ")


class CaveCatalogue(Catalogue):
    def exits_of(self, rid):
        return self.rooms[rid]["exits"]

    def entry_targets(self, entry):
        return list(entry.get("outgoing", ()))

    def deathtrap(self, rid):
        return False

    def undrawn(self, rid):
        return False


def cave_ways(step=2.0, storeys=(0, 0), flags=(), back=True, said="", more=None, shell=("1", "2"), hand=""):
    """Cave room "1", its way down to "2" beside it on the east, `step` lower within its storey, on `storeys`; `flags` on both exits; `more` rooms' cells."""
    cells = dict({"1": (0, 0, storeys[0]), "2": (1, 0, storeys[1])}, **(more or {}))
    laid = laid_out({rid: {"cell": cell} for rid, cell in cells.items()}, floors={"1": 0.0, "2": -step})
    w = type("W", (), {})()
    w.catalogue = CaveCatalogue(dict({rid: {} for rid in cells}, **{"1": {"down": ["2"]}, "2": {"up": ["1"]} if back else {}}))
    for rid, room in w.catalogue.rooms.items():
        room["fields"].update(terrain=["CAVERN"], description=[said if rid == "1" else ""])
        for entry in room["exits"].values():
            entry["flags"] += flags
    w.overlay = Overlay()
    w.resolve = lambda rid: {"ways": {"down": hand}} if hand and rid == "1" else {}
    w.room_props = lambda rid: ()
    w.up_a_tree = lambda rid: False
    w.sky = type("Sky", (), {"indoor": staticmethod(lambda rid: True), "look_sky": staticmethod(lambda rid: "roofed")})()
    w.layout = type("Layout", (), {"beside": staticmethod(lambda rid, side: []), "space_of": staticmethod(lambda rid: ""),
                                   "family_of": staticmethod(lambda space: "")})()
    ways = placed_ways.Ways(w, laid.land, laid, dict.fromkeys((*shell, *(more or ())), WAY_NARROW), ground_placed.Ground())
    ways.depths = lambda rid: [0.3, 0.3, 0.3, 0.3]
    return ways


class NoExitRecords(unittest.TestCase):
    def test_a_way_the_map_marks_no_exit_gets_no_record(self):
        ways = cave_ways()
        self.assertEqual(list(ways.records("1")), ["down"])
        flags = ways.w.catalogue.rooms["1"]["exits"]["down"]["flags"]
        flags[:] = [flag for flag in flags if flag != "EXIT"] + ["NO_EXIT"]
        self.assertEqual(ways.records("1"), {})

    def test_a_front_stair_record_of_a_no_exit_way_is_not_kept(self):
        ways = cave_ways()
        record = ways.records("1")["down"]
        ways.front = {"1": {"down": record}}
        self.assertEqual(list(ways.records("1")), ["down"])
        flags = ways.w.catalogue.rooms["1"]["exits"]["down"]["flags"]
        flags[:] = ["NO_EXIT"]
        self.assertEqual(ways.records("1"), {})


class DooredStepInTheRock(unittest.TestCase):
    def ends(self, said):
        ways = cave_ways(flags=("DOOR",), said=said)
        made = []
        for rid, direction in (("1", "down"), ("2", "up")):
            told = ways.told(rid, direction)
            made.append(ways.ground.placed(ways, rid, direction, told.far, told.way, told.deck, ways.ground_plan(rid, direction),
                                           [False] * 4))
        return made

    def test_stairs_the_words_tell_of_keep_their_steps_behind_a_door(self):
        for end in self.ends("A stone staircase leads down."):
            self.assertEqual((end["way"], end["branch"]), ("stairs", "side passage"))

    def test_a_ladder_the_words_tell_of_stays_a_ladder_behind_a_door(self):
        for end in self.ends("A wooden ladder leads down."):
            self.assertEqual((end["way"], end["branch"]), ("ladder", "climb at side"))


class FloorStep(unittest.TestCase):
    def ends(self, **scene):
        ways = cave_ways(**scene)
        return ways.placed_ways("1", ("down",))["down"], ways.placed_ways("2", ("up",))["up"]

    def test_two_cave_rooms_on_one_storey_with_a_step_between_take_a_side_passage_one_room_draws(self):
        for step in (1.0, 2.0, 4.6):
            upper, lower = self.ends(step=step)
            self.assertEqual((upper["branch"], lower["branch"]), ("side passage", "side passage"))
            self.assertEqual(upper["ground_way"], lower["ground_way"])
            self.assertEqual((upper["drawn_here"], upper["facing_way"], lower["drawn_here"]), (False, "arrow", True))
            self.assertNotIn("passage", upper)
            self.assertNotIn("landing", upper)
            self.assertNotIn("landing", lower)
            foot, head = lower["passage"][:3], lower["passage"][3:]
            self.assertEqual((foot[2], round(head[2], 2)), (0.0, step))
            self.assertLess(foot[0], 0.0)
            self.assertLess(head[0], -8.0)

    def test_the_passage_is_one_walked_ramp_from_floor_to_floor(self):
        way = self.ends()[1]["ground_way"]
        self.assertIn(way["piece"], ("steps", "path"))
        (ax, ay, _az), (bx, by, _bz) = way["a"], way["b"]
        self.assertLessEqual(abs(by - ay) / abs(bx - ax), ground_ends.MODEL_GRADE + 0.01)
        for x, y, _z in way["profile"]:
            self.assertAlmostEqual(y, ay + (by - ay) * (x - ax) / (bx - ax), places=3)

    def closed(self, **scene):
        for end in self.ends(**scene):
            self.assertNotEqual(end.get("branch"), "side passage", scene)
            self.assertNotEqual(end.get("branch"), "climb at side", scene)
            self.assertNotIn("passage", end, scene)
            self.assertIn("ground_way", end, scene)

    def climbing(self, **scene):
        with mock.patch.object(way_lean, "lean"):
            ends = self.ends(**scene)
        for end in ends:
            self.assertEqual((end.get("branch"), end.get("placed_by")), ("climb at side", "shell"), scene)
            self.assertNotIn("ground_way", end, scene)
            self.assertNotIn("passage", end, scene)
        return ends

    def test_no_passage_without_a_step_or_between_a_cave_room_and_another_kind(self):
        self.closed(step=0.0)
        self.closed(step=0.3)
        self.closed(shell=("1",))

    def test_a_closed_pair_on_one_storey_climbs_at_its_side_never_steps_into_the_rock(self):
        self.climbing(flags=["CLIMB"])
        self.climbing(said="A ladder leads down.", step=4.6)
        with mock.patch.object(way_lean, "lean"):
            down = self.ends(back=False)[0]
        self.assertEqual((down["branch"], down["placed_by"]), ("climb at side", "shell"))
        self.assertNotIn("ground_way", down)

    def test_a_closed_pair_climbs_in_the_kind_its_words_name_with_the_arrow_in_the_upper_room(self):
        upper, lower = self.climbing(flags=["CLIMB"], said="A ladder leads down.")
        self.assertEqual((upper["way"], lower["way"]), ("ladder", "ladder"))
        self.assertEqual((upper["facing_way"], upper["drawn_here"], lower.get("drawn_here", True)), ("arrow", False, True))

    def test_a_closed_pair_flagged_as_a_climb_climbs_when_its_words_name_no_climbing_kind(self):
        for said in ("A narrow crevice opens in the wall.", ""):
            upper, lower = self.climbing(flags=["CLIMB"], said=said)
            self.assertEqual((upper["way"], lower["way"]), ("climb", "climb"), said)
        upper, lower = self.climbing(said="A ladder leads down.", step=4.6)
        self.assertEqual((upper["way"], lower["way"]), ("ladder", "ladder"))

    def test_a_hand_naming_a_kind_that_is_no_climb_keeps_its_plain_way_in_a_closed_pair(self):
        for kind in ("stairs", "hole"):
            self.closed(flags=["CLIMB"], hand=kind)
        self.climbing(flags=["CLIMB"], hand="ladder")

    def test_a_closed_pair_behind_a_door_climbs_at_its_side(self):
        self.climbing(flags=["DOOR"])

    def test_a_pair_behind_a_door_whose_words_name_a_slope_takes_a_side_passage(self):
        upper, lower = self.ends(flags=["DOOR"], said="A slope leads down.")
        self.assertEqual((upper["branch"], lower["branch"]), ("side passage", "side passage"))
        self.assertEqual((lower["ground_way"]["piece"], len(lower["passage"])), ("path", 6))
        with mock.patch.object(ground_passage, "passage_open", return_value=0.5):
            self.climbing(flags=["DOOR"], said="A slope leads down.")

    def test_a_step_whose_line_is_not_clear_keeps_its_plain_ground_way_never_a_climb_at_the_side(self):
        with mock.patch.object(ground_passage, "passage_open", return_value=0.5):
            self.closed()

    def test_a_swim_keeps_the_open_passage_and_both_routes_without_drawing_a_flight(self):
        for top, storeys in (("WATER", (0, -1)), ("UNDERWATER", (0, -1)), ("UNDERWATER", (0, 0))):
            with self.subTest(top=top, storeys=storeys):
                ways = cave_ways(storeys=storeys)
                for rid, terrain in (("1", top), ("2", "UNDERWATER")):
                    ways.w.catalogue.rooms[rid]["fields"]["terrain"] = [terrain]
                ends = {rid: ways.records(rid) for rid in ("1", "2")}
                doc = {"ends": ends}
                passages = way_records.shell_passages(doc, ends, set())
                self.assertEqual(len(passages), 1 if storeys[0] == storeys[1] else 2)
                self.assertEqual(way_records.shell_passages(doc, ends, {("1", "down"), ("2", "up")}), [])
                for rid, direction, far in (("1", "down", "2"), ("2", "up", "1")):
                    end = ends[rid][direction]
                    self.assertEqual(end["far"], far)
                    anchor = way_records.native(end["place"])
                    self.assertEqual((end["way"], anchor["way_kind"]), ("water", "water"))
                    self.assertEqual((anchor["ground_way"]["piece"], anchor["drawn_here"]), ("arrow", False))
                    self.assertNotIn("landing", anchor)
                    self.assertNotIn("landing_from", anchor)
                    route = anchor["ground_route"]
                    self.assertGreater(len(route), 1)
                    self.assertAlmostEqual(route[-1][1], 0.0)
                    self.assertAlmostEqual(route[0][1], ways.laid.stand_height(far) - ways.laid.stand_height(rid), places=4)

    def test_a_one_way_swim_uses_its_own_kind_when_the_upper_room_has_no_way_back(self):
        ways = cave_ways(storeys=(0, -1))
        upper, lower = (ways.w.catalogue.rooms[rid] for rid in ("1", "2"))
        upper["exits"].clear()
        upper["fields"]["terrain"] = ["WATER"]
        lower["fields"]["terrain"] = ["UNDERWATER"]
        self.assertEqual(ways.records("1"), {})
        end = ways.records("2")["up"]
        self.assertEqual((end["way"], end["far"], len(end["passage"])), ("water", "1", 6))
        self.assertFalse(way_records.native(end["place"])["drawn_here"])

    def test_a_hand_stair_or_slope_keeps_its_piece_even_between_water_rooms(self):
        for kind, piece in (("stairs", "steps"), ("slope", "path")):
            ways = cave_ways(storeys=(0, -1), hand=kind)
            for room in ways.w.catalogue.rooms.values():
                room["fields"]["terrain"] = ["UNDERWATER"]
            for rid, direction in (("1", "down"), ("2", "up")):
                anchor = ways.placed_ways(rid)[direction]
                self.assertEqual((anchor["way"], anchor["ground_way"]["piece"]), (kind, piece))
                self.assertTrue(anchor["drawn_here"])

    def test_two_storeys_keep_their_passage_with_the_upper_rooms_landing(self):
        upper, lower = self.ends(step=0.0, storeys=(0, -1), back=False)
        self.assertEqual((upper["branch"], upper["drawn_here"]), ("side passage", True))
        self.assertEqual(len(upper["passage"]), 6)
        upper, lower = self.ends(step=0.0, storeys=(0, -1), flags=["CLIMB"])
        self.assertEqual((upper["landing"], lower["drawn_here"]), (True, True))
        self.assertEqual((len(upper["passage"]), len(lower["passage"])), (6, 6))


class StairsBesideAPassage(unittest.TestCase):
    """Cave room "1" with a side passage up to "2" on `side` and stairs down to "3", a storey lower and three cells east, whose first corner is the north one."""

    CELLS = MappingProxyType({"north": (0, 1, 0), "south": (0, -1, 0)})

    def ways(self, side="north", step=6.0, storey=0, shell=("1", "2"), room=None, radius=WAY_NARROW):
        x, y, _z = self.CELLS[side]
        laid = laid_out({"1": dict({"cell": (0, 0, 0)}, **(room or {})), "2": {"cell": (x, y, storey)}, "3": {"cell": (3, 0, -1)}},
                        floors={"1": 0.0, "2": step if not storey else 0.0, "3": 0.0})
        w = cave_ways().w
        w.catalogue = CaveCatalogue({"1": {"up": ["2"], "down": ["3"]}, "2": {"down": ["1"]}, "3": {}})
        for rid, room in w.catalogue.rooms.items():
            room["fields"].update(terrain=["CAVERN"], description=["Stairs lead down." if rid == "1" else ""])
        ways = placed_ways.Ways(w, laid.land, laid, dict.fromkeys((*shell, "3"), radius), ground_placed.Ground())
        ways.depths = lambda rid: [0.3, 0.3, 0.3, 0.3]
        return ways

    def climbing(self, ways, down):
        """The heights over the room's floor of the passage's line where it runs beside the stairs' piece."""
        up = ways.placed_own("1")["up"]
        box = room_clear.piece_rect(ways.laid, "1", "down", down)
        near = ground_passage.lift_reach(WAY_NARROW) / grid.CELL_UNITS
        out = []
        for x, y, z in up["ground_way"]["profile"]:
            px, py = x / grid.CELL_UNITS, -z / grid.CELL_UNITS
            if box[0] - near <= px <= box[0] + box[2] + near and box[1] - near <= py <= box[1] + box[3] + near:
                out.append(y)
        return max(out, default=0.0)

    def test_the_stairs_stand_in_the_corner_the_passage_leaves_free(self):
        for storey in (0, 1):
            ways = self.ways(storey=storey)
            own = ways.placed_own("1")
            self.assertEqual(own["up"]["branch"], "side passage", storey)
            down = own["down"]
            self.assertEqual((down["placed_by"], down["way"]), ("shell", "stairs"), storey)
            self.assertLess(self.climbing(ways, down), ground_faces.FLAT + ground_faces.SAMPLE, storey)
            self.assertLess(down["at"][1], 0.0, storey)
            self.assertGreater(down["at"][0], 0.0, storey)

    def test_the_stairs_keep_their_first_corner_where_no_passage_climbs_through_it(self):
        first = self.ways(shell=("1",)).placed_own("1")
        self.assertNotEqual(first["up"].get("branch"), "side passage")
        self.assertGreater(first["down"]["at"][1], 0.0)
        beside = self.ways(side="south").placed_own("1")
        self.assertEqual(beside["up"]["branch"], "side passage")
        self.assertEqual(beside["down"]["at"], first["down"]["at"])

    def test_the_stairs_and_the_passage_are_the_same_whichever_is_asked_first(self):
        one, other = self.ways(), self.ways()
        other.placed_own("2")
        self.assertEqual(one.records("1"), other.records("1"))

    def test_a_way_just_past_the_lifted_ground_and_its_arrow_is_left_where_it_is(self):
        way = {"a": (0.0, 0.0, 0.0), "b": (0.0, 6.0, -8.0)}
        for radius in (WAY_TIGHT, WAY_NARROW):
            reach = ground_passage.lift_reach(radius)
            self.assertTrue(ground_passage.climbs_through(way, (reach - 0.05, 0.0, 2.0, 8.0), 0.0, radius))
            self.assertFalse(ground_passage.climbs_through(way, (reach + 0.05, 0.0, 2.0, 8.0), 0.0, radius))

    def test_a_side_passage_keeps_the_ways_off_it_by_the_width_of_its_own_rooms_ways(self):
        for radius in (WAY_TIGHT, WAY_NARROW):
            asked = []
            with mock.patch.object(ground_passage, "climbs_through", side_effect=lambda way, box, floor, wide, asked=asked: asked.append(wide)):
                self.ways(radius=radius).placed_own("1")
            self.assertEqual(set(asked), {radius})

    def shaft(self, passage):
        """Cave room "1" with a way up to "2" right over it, whose own way up is a side passage north to "3" (`passage`) or none."""
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (0, 0, 1)}, "3": {"cell": (0, 1, 1)}}, floors={"1": 0.0, "2": 0.0, "3": 6.0})
        w = cave_ways().w
        w.catalogue = CaveCatalogue({"1": {"up": ["2"]}, "2": dict({"down": ["1"]}, **({"up": ["3"]} if passage else {})), "3": {"down": ["2"]} if passage else {}})
        for rid, room in w.catalogue.rooms.items():
            room["fields"].update(terrain=["CAVERN"], description=["Stairs lead up." if rid == "1" else ""])
        ways = placed_ways.Ways(w, laid.land, laid, dict.fromkeys(("1", "2", "3"), WAY_NARROW), ground_placed.Ground())
        ways.depths = lambda rid: [0.3, 0.3, 0.3, 0.3]
        return ways

    def test_a_way_up_keeps_off_the_passage_of_the_room_right_over_it_and_the_way_down_follows(self):
        plain, ways = self.shaft(False), self.shaft(True)
        first, up = plain.placed_own("1")["up"], ways.placed_own("1")["up"]
        self.assertEqual(ways.placed_own("2")["up"]["branch"], "side passage")
        self.assertEqual(ways.in_passage("1", "up", first), "2")
        self.assertEqual(ways.in_passage("1", "up", up), "")
        self.assertNotEqual(up["at"], first["at"])
        self.assertEqual(ways.placed_own("2")["down"]["at"], up["at"])

    def test_a_way_with_no_free_corner_is_refused_by_its_room_and_the_passages(self):
        ways = self.ways()
        exits = ways.w.catalogue.exits_of
        self.assertEqual(way_refusals.refused({"1": ways.records("1")}, exits, {"1"}), [])
        ways = self.ways()
        with mock.patch.object(ground_passage, "climbs_through", return_value=True):
            ends = {"1": ways.records("1")}
        self.assertEqual(ends["1"]["down"]["in_passage"], "1")
        self.assertNotIn("in_passage", ends["1"]["up"])
        lines = way_refusals.refused(ends, exits, {"1"})
        self.assertEqual(len(lines), 1)
        self.assertRegex(lines[0], "^room 1: its way down .* room 1 climbs")


class Builder(unittest.TestCase):
    def test_a_hillside_way_is_built_from_its_lower_end_whichever_room_that_is(self):
        exits = {"1": {"down": ["2"]}, "2": {"up": ["1"]}}
        for floors, lower in (({"1": 1.0, "2": 0.0}, "2"), ({"1": 0.0, "2": 1.0}, "1")):
            laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (0, 1, 0)}})
            with mock.patch.object(laid, "side_on_slope", return_value=1), \
                    mock.patch.object(laid, "floor_at", side_effect=lambda rid, x, y, floors=floors: floors[rid]):
                way = ground_plan.plan(ways_of(laid, exits), "1", "2")
            self.assertEqual((way["chosen_by"], way["builder"]), ("hillside", lower))


if __name__ == "__main__":
    unittest.main()
