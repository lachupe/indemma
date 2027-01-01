"""The rules that place a room's ways in it (ways port W6 b2: bake/ways/way_columns.py, bake/shared/ground_reach.py, room_clear.py, inside_stand.py,
way_lean.py, shell_ways.py, spiral_ways.py, placed_ways.py) on made-up rooms laid by a made-up land layout.

    python3 -m unittest tests.test_way_placement
"""
import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.layout import land_layout  # noqa: E402
from bake.shared import way_shape as ws  # noqa: E402
from bake.shared import ground_reach, relief_height  # noqa: E402
from bake.ways import (inside_stand, placed_ways, room_clear, room_slots as rs, shell_ways, spiral_ways,  # noqa: E402
                       way_columns, way_encode, way_lean, well_ways)
from bake.ways.way_records import RoomFrame  # noqa: E402
from tests.test_ground_ways import cave_ways
from tests import test_way_kinds as way_fixture
from bake.edges import land_ask
from bake.ways import ground_placed

OPEN = [0.3, 0.3, 0.3, 0.3]
SHUT = [False, False, False, False]


class FlatLand:
    plates, fixed, water_rooms = {}, {}, {}

    def at(self, x, z):
        return 0.0

    def at_many(self, xs, zs):
        return [0.0 for _ in xs]


def laid_out(rooms, frames=None, held=(), floors=None, fixed=(), realised=None, spaces=None, claimed=None):
    positions, cells, by_frame = {}, {}, {}
    pieces = {}
    for rid, spec in rooms.items():
        x, y, z = spec["cell"]
        positions[rid] = (x, y, z)
        piece = {}
        frame = (frames or {}).get(rid, "")
        if frame:
            piece["layout/frames/frame_of"] = frame
            piece["layout/places/local"] = [x, y, z]
        if realised and rid in realised:
            piece["layout/rects/realised"] = realised[rid]
            frame = realised[rid]
        if "centre" in spec:
            piece["layout/rects/centres"] = list(spec["centre"])
        if "size" in spec:
            piece["layout/rects/sizes"] = list(spec["size"])
        pieces[rid] = piece
        by_frame.setdefault(frame, {}).setdefault((x, y, z), []).append(rid)
    grounds = {rid: {"h": rid in held, "f": (floors or {}).get(rid, 0.0)} for rid in rooms}
    fields = {"land": {}, "_world_cells": by_frame.get("", {}),
              "frames": {"cells": {frame: index for frame, index in by_frame.items() if frame}, "spaces": spaces or {}},
              "claimed": {"cells": claimed or {}}}
    land = FlatLand()
    land.fixed = {rid: True for rid in fixed}
    return land_layout.LandLayout(pieces, grounds, fields, land, positions)


def spot(kind, direction, at, facing, size=None):
    out = {"way": kind, "at": list(at), "facing": facing}
    out["size"] = list(size or ws.size(kind))
    return out


class Columns(unittest.TestCase):
    def test_a_room_straight_above_is_stacked_one_beside_is_not(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (0, 0, 1)}, "3": {"cell": (1, 0, 1)}})
        self.assertTrue(way_columns.stacked(laid, "1", "2", "up", "stairs"))
        self.assertFalse(way_columns.stacked(laid, "1", "2", "down", "stairs"))
        self.assertFalse(way_columns.stacked(laid, "1", "3", "up", "stairs"))

    def test_only_a_clear_aligned_two_storey_ladder_links_both_ends(self):
        pair = {"1": {"cell": (0, 0, 3)}, "2": {"cell": (0, 0, 1)}}
        for rooms, clear in [(pair, True), (dict(pair, mid={"cell": (0, 0, 2)}), False),
                             (dict(pair, mid={"cell": (1, 0, 2)}), True),
                             ({**pair, "1": {"cell": (0, 0, 3), "size": (2, 1)}}, False)]:
            ways = cave_ways(shell=(), said="A ladder leads down.")
            ways.laid = laid_out(rooms)
            for room in ways.w.catalogue.rooms.values():
                room["fields"]["terrain"] = ["CITY"]
            self.assertEqual(ways.told("1", "down").over, clear)
            self.assertEqual(ways.told("2", "up").over, clear)
            with mock.patch.object(way_lean, "face_sides", return_value=[True] * 4):
                down = ways.records("1")["down"]
                up = ways.records("2")["up"]
            if clear:
                self.assertEqual((down["column"], down["at"]), ("2", up["at"]))
                self.assertIn("opening_off", down)
            else:
                self.assertNotIn("column", down)
        self.assertFalse(way_columns.stacked(laid_out(pair), "2", "1", "up", "stairs"))

    def test_an_overlapping_room_a_half_storey_up_on_one_storey_is_stacked(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (0, 0, 0)}}, floors={"2": 3.0})
        self.assertTrue(way_columns.stacked(laid, "1", "2", "up", "stairs"))
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (0, 0, 0)}}, floors={"2": 1.0})
        self.assertFalse(way_columns.stacked(laid, "1", "2", "up", "stairs"))

    def test_one_shared_miniature_scales_the_half_storey_cutoff_but_enlargement_keeps_normal_flights(self):
        for low, high, dx, gap, expected in ((0.5, 0.5, 0, 1.2, True), (0.5, 0.5, 0, 1.0, False),
                                             (0.5, 0.25, 0, 1.2, False), (0.5, 0.5, 0.1, 1.2, False),
                                             (1.5, 1.5, 0, 2.4, True)):
            with self.subTest(scales=(low, high), dx=dx, gap=gap):
                rooms = {"1": {"cell": (0, 0, 0)}, "2": {"cell": (0, 0, 0), "centre": (dx, 0)}}
                laid = laid_out(rooms, floors={"2": gap})
                laid.rooms["1"]["layout/rects/scales"] = low
                laid.rooms["2"]["layout/rects/scales"] = high
                self.assertEqual(way_columns.stacked(laid, "1", "2", "up", "stairs"), expected)
                self.assertEqual(way_columns.stacked(laid, "2", "1", "down", "stairs"), expected)
                self.assertFalse(way_columns.stacked(laid, "1", "2", "down", "stairs"))

    def test_the_far_room_lies_toward_the_side_of_its_longer_offset_within_three_cells(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "e": {"cell": (2, 1, 1)}, "n": {"cell": (0, 3, 0)}, "far": {"cell": (4, 0, 0)},
                         "diag": {"cell": (1, 1, 0)}})
        self.assertEqual(way_columns.toward_side(laid, "1", "e"), 2)
        self.assertEqual(way_columns.toward_side(laid, "1", "n"), 1)
        self.assertEqual(way_columns.toward_side(laid, "1", "far"), -1)
        self.assertEqual(way_columns.toward_side(laid, "1", "diag"), -1)

    def test_a_linked_way_carries_its_partners_spot_into_the_lower_rooms_frame(self):
        laid = laid_out({"1": {"cell": (0, 0, 0), "centre": (0.0, 0.0)}, "2": {"cell": (0, 0, 1), "centre": (0.25, 0.0)}})
        joined = way_columns.column_under(laid, "1", "2", {"at": [1.0, 2.0]})
        self.assertEqual(joined["at"], [5.0, 2.0])
        self.assertEqual(joined["column"], "2")
        depths = way_columns.under(laid, "1", "2", [1.0, 2.0, 3.0, 4.0])
        self.assertEqual([round(d, 3) for d in depths], [5.0, 2.0, -1.0, 4.0])

    def test_front_side_ignores_the_rooms_own_realised_space(self):
        laid = laid_out(
            {"1": {"cell": (0, 0, 0)}, "north": {"cell": (0, 1, 0)}, "cellar": {"cell": (0, 0, -1)},
             "shed": {"cell": (1, 0, 0)}},
            frames={"1": "space:town", "north": "space:town", "cellar": "space:cellar", "shed": "space:shed"},
            realised={"1": "", "north": ""},
            spaces={"space:town": {"parent": ""}, "space:cellar": {"parent": "space:town"},
                    "space:shed": {"parent": "space:town"}},
            claimed={"": {(0, 0, 0): "space:town", (0, 1, 0): "space:town", (1, 0, 0): "space:shed"}},
        )
        self.assertEqual(way_columns.front_side(laid, "1", "cellar"), -1)
        self.assertEqual(way_columns.front_side(laid, "1", "shed"), 2)
        nested = laid_out(
            {"outside": {"cell": (0, 0, 0)}, "inner": {"cell": (0, 1, 0)}},
            frames={"inner": "space:inner"},
            spaces={"space:outer": {"parent": ""}, "space:inner": {"parent": "space:outer"}},
            claimed={"": {(0, 1, 0): "space:outer"}},
        )
        self.assertEqual(way_columns.front_side(nested, "outside", "inner"), 1)


class Reach(unittest.TestCase):
    def test_a_ground_way_reaches_a_near_room_of_its_frame_and_not_across_a_third(self):
        rooms = {"1": {"cell": (0, 0, 0)}, "2": {"cell": (2, 0, 0)}, "3": {"cell": (4, 0, 0)}}
        laid = laid_out(rooms)
        self.assertTrue(ground_reach.applies(laid, "1", "2"))
        self.assertFalse(ground_reach.applies(laid, "1", "3"))
        laid = laid_out(dict(rooms, north={"cell": (0, 3, 0)}))
        self.assertFalse(ground_reach.applies(laid, "1", "north"))
        laid = laid_out(dict(rooms, mid={"cell": (1, 0, 0)}))
        self.assertFalse(ground_reach.applies(laid, "1", "2"))

    def test_rooms_that_meet_on_a_hillside_take_the_ground_however_long_they_are(self):
        rooms = {"foot": {"cell": (0, 0, 0)}, "path": {"cell": (0, 3, 0), "size": (1.0, 5.0)}}
        frames = {"foot": "space:town", "path": "space:town"}
        laid = laid_out(rooms, frames=frames)
        self.assertFalse(ground_reach.applies(laid, "foot", "path"))
        slope = [0.0, 0.0, 0.0] + [-float(row - relief_height.GRID_REACH) for row in range(relief_height.GRID_COUNT)
                                   for _column in range(relief_height.GRID_COUNT)]
        laid.grounds["path"] = dict(laid.grounds.get("path") or {}, f=8.0, ed=slope, hb=[[], [], [], ["foot"]])
        laid.grounds["foot"] = dict(laid.grounds.get("foot") or {}, hb=[[], ["path"], [], []])
        self.assertTrue(ground_reach.applies(laid, "foot", "path"))
        self.assertTrue(ground_reach.applies(laid, "path", "foot"))
        self.assertEqual((ground_reach.side_toward(laid, "foot", "path"), ground_reach.side_toward(laid, "path", "foot")), (1, 3))
        self.assertAlmostEqual(laid.floor_at("path", 0.0, 0.5), 0.0, places=3)
        self.assertAlmostEqual(laid.floor_at("path", 0.0, 3.0), 8.0, places=3)

    def test_overlapping_rooms_take_a_ground_way_only_when_one_is_fixed(self):
        rooms = {"1": {"cell": (0, 0, 0)}, "2": {"cell": (0, 0, 1)}}
        self.assertFalse(ground_reach.applies(laid_out(rooms), "1", "2"))
        self.assertTrue(ground_reach.applies(laid_out(rooms, fixed=("2",)), "1", "2"))


class Clear(unittest.TestCase):
    def test_a_piece_reaching_into_a_neighbour_moves_to_a_free_slot(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (1, 0, 0)},
                         "3": {"cell": (0, 0, 0), "centre": (-0.3, 0.3), "size": (0.5, 0.5)}})
        way = spot("stairs", "up", (7.0, 0.0), 90.0)
        self.assertEqual(room_clear.crossed_rooms(laid, "1", "up", way), ["2"])
        ways = {"up": dict(way, placed_by="default")}
        room_clear.clear_of_rooms(laid, "1", ways, {"up": OPEN}, SHUT, {})
        self.assertEqual(ways["up"]["clear_of"], ["2"])
        self.assertEqual(room_clear.crossed_rooms(laid, "1", "up", ways["up"]), [])

    def test_a_slope_too_long_for_a_half_deep_rooms_slots_stands_inside_its_own_room(self):
        laid = laid_out({"1": {"cell": (0, 0, 0), "centre": (0.0, -0.25), "size": (1.0, 0.5)},
                         "2": {"cell": (0, 0, 0), "centre": (0.0, 0.25), "size": (1.0, 0.5)},
                         "3": {"cell": (0, -1, 0), "centre": (0.0, -0.75), "size": (1.0, 0.5)}},
                        frames={"1": "space:halves", "2": "space:halves", "3": "space:halves"})
        self.assertEqual(laid.scale_of("1"), 1.0)
        for at in ((6.5, 4.2), (-6.5, 4.2)):
            ways = {"up": dict(spot("slope", "up", at, 180.0), placed_by="default")}
            self.assertEqual(room_clear.crossed_rooms(laid, "1", "up", ways["up"]), ["2"])
            room_clear.clear_of_rooms(laid, "1", ways, {"up": OPEN}, SHUT, {})
            self.assertNotIn("into_rooms", ways["up"])
            self.assertEqual(room_clear.crossed_rooms(laid, "1", "up", ways["up"]), [])
            piece = room_clear.piece_rect(laid, "1", "up", ways["up"])
            self.assertTrue(room_clear.encloses(room_clear.grow(laid.rect_of("1"), room_clear.PIECE_CROSS / room_clear.CELL), piece))

    def test_a_hand_way_keeps_its_spot_over_a_neighbour(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (1, 0, 0)}})
        ways = {"up": dict(spot("stairs", "up", (7.0, 0.0), 90.0), placed_by="hand")}
        room_clear.clear_of_rooms(laid, "1", ways, {"up": OPEN}, SHUT, {})
        self.assertEqual(ways["up"]["at"], [7.0, 0.0])
        self.assertNotIn("into_rooms", ways["up"])


class Stand(unittest.TestCase):
    def test_a_way_on_the_land_comes_near_the_middle_but_never_onto_a_persons_spot(self):
        ctx = type("Ctx", (), {})()
        ctx.laid = laid_out({"1": {"cell": (0, 0, 0)}}, held=("1",))
        ctx.frame = lambda rid: RoomFrame.of(ctx.laid, rid)
        ctx.w = type("W", (), {"catalogue": type("C", (), {"rooms": {}})()})()
        way = spot("ladder", "up", (5.0, 5.0), 0.0)
        self.assertIs(inside_stand.inside_stand(ctx, "1", "up", way, 2), way)
        near = inside_stand.inside_stand(ctx, "1", "up", way, -1)["at"]
        self.assertAlmostEqual((near[0] ** 2 + near[1] ** 2) ** 0.5, 2.0, places=1)
        ctx.laid = laid_out({"1": {"cell": (0, 0, 0)}})
        self.assertIs(inside_stand.inside_stand(ctx, "1", "up", way, -1), way)

    def test_the_shorter_walk_wins(self):
        near, far = {"at": [1.0, 0.0]}, {"at": [-6.0, 0.0]}
        self.assertIs(inside_stand.shorter_walk([far, near], [(8.0, 0.0)]), near)


class Lean(unittest.TestCase):
    def test_a_climb_with_its_back_on_a_face_leans_on_it(self):
        depths = [0.3, 2.9, 0.3, 0.3]
        placed = rs.place_against("ladder", "up", 1, rs.corner_of("up", 1), False, depths)
        way = dict(placed, way="ladder", placed_by="described")
        self.assertTrue(way_lean.against(way, "up", 1, depths[1]))
        held = way_lean.behind(way, "up", depths, [False, True, False, False])
        self.assertEqual((held["kind"], held["side"], held["normal"]), ("face", "north", [-0.0, -1.0]))
        self.assertEqual(way_lean.behind(way, "up", depths, [False, False, False, False]), {})

    def test_the_default_way_never_leans_on_the_south(self):
        depths = [0.3, 0.3, 0.3, 2.9]
        placed = rs.place_against("ladder", "up", 3, rs.corner_of("up", 3), False, depths)
        faces = [False, False, False, True]
        self.assertTrue(way_lean.behind(dict(placed, way="ladder", placed_by="described"), "up", depths, faces))
        self.assertEqual(way_lean.behind(dict(placed, way="ladder", placed_by="default"), "up", depths, faces), {})

    def test_a_way_moved_against_a_side_keeps_clear_of_the_other_way(self):
        way = spot("ladder", "up", (0.0, 0.0), 0.0)
        moved = way_lean.moved_against(dict(way, well=True), "up", 1, SHUT, OPEN, {})
        self.assertTrue(moved)
        self.assertNotIn("well", moved)
        other = dict(spot("ladder", "down", moved["at"], 0.0))
        self.assertEqual(way_lean.moved_against(way, "up", 1, SHUT, OPEN, other), {})


class LeanCtx:
    def __init__(self, modelled=False, column=None):
        self.laid = None
        self.w = type("W", (), {"catalogue": type("C", (), {"rooms": {"1": {}, "2": {}}})()})()
        self._modelled = modelled
        self._column = column or {}

    def frame(self, rid):
        return rs.UNIT

    def far(self, rid, direction):
        return "2"

    def way_up_of(self, rid, far):
        return self._column

    def depths(self, rid):
        return list(OPEN)

    def modelled(self, rid, direction):
        return self._modelled

    def hand_stairwell(self, rid, direction):
        return False

    def plate_fitted(self, rid, placed):
        return placed

    def in_passage(self, rid, direction, placed):
        return ""

    def on_doorway(self, rid, direction, placed):
        return ""


def leaned(way, direction="up", faces=(False, False, False, False), front=-1, aloft=False, ctx=None):
    result = {direction: dict(way)}
    with mock.patch.object(way_lean, "face_sides", return_value=list(faces)), \
            mock.patch.object(way_lean.columns, "front_side", return_value=front), \
            mock.patch.object(way_lean.presentation, "stands_aloft", return_value=aloft):
        way_lean.lean(ctx or LeanCtx(), "1", result, {}, SHUT)
    return result[direction]


class Well(unittest.TestCase):
    def arranged(self, free):
        ways = {"up": dict(spot("ladder", "up", (0.0, 5.0), 0.0), placed_by="default"), "down": dict(spot("ladder", "down", (5.0, 0.0), 0.0), placed_by="shell")}
        well_ways.arrange(ways, {"up": list(OPEN), "down": list(OPEN)}, SHUT, free)
        return ways

    def test_two_ways_join_in_one_well_only_at_a_spot_no_side_passage_climbs_through(self):
        joined = self.arranged(lambda direction, placed: True)
        self.assertEqual((joined["up"]["joined"], joined["up"]["at"]), ("post", joined["down"]["at"]))
        asked = []

        def west_only(direction, placed):
            asked.append(direction)
            return placed["at"][0] < 0.0
        apart = self.arranged(west_only)
        self.assertEqual(set(asked), {"up"})
        self.assertEqual(apart["up"]["at"], [0.0, 5.0])
        self.assertNotIn("joined", apart["up"])

    def test_a_way_that_steps_aside_for_the_other_steps_only_to_a_free_slot(self):
        def stepped(free, kind, at):
            ways = {"up": dict(spot(kind, "up", at, 0.0), placed_by="default", beneath=True), "down": dict(spot("winding", "down", at, 0.0), placed_by="shell")}
            well_ways.arrange(ways, {"up": list(OPEN), "down": list(OPEN)}, SHUT, free)
            return ways["up"]
        for kind, at in (("ladder", (4.0, 4.0)), ("stairs", (0.0, 5.0))):
            asked = []
            stayed = stepped(lambda direction, placed, asked=asked: asked.append(list(placed["at"])), kind, at)
            self.assertEqual((stayed["at"], "stepped" in stayed), (list(at), False), kind)
            self.assertGreater(len(asked), 2, kind)
            for one in asked:
                self.assertEqual(stepped(lambda direction, placed, one=one: list(placed["at"]) == one, kind, at)["at"], one, kind)


    def slopes_on_one_spot(self, side, facing, rise, shell=True):
        ways = {direction: dict(spot("stairs", direction, (0.0, 0.0), facing), placed_by="shell", shell_rule=shell)
                for direction in ("up", "down")}
        well_ways.arrange(ways, {"up": list(OPEN), "down": list(OPEN)}, SHUT, lambda *asked: True, rise=rise)
        self.assertEqual(ways["up"]["stepped"], "nw", side)
        return ways["up"]

    def test_a_slope_moved_to_another_slot_still_rises_toward_its_far_room(self):
        for side, wrong in ((1, 90.0), (-1, 270.0)):
            laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (side, 0, 1)}, "3": {"cell": (-side, 0, -1)}})
            rise = placed_ways.rising(laid, "1", {"up": "2", "down": "3"})
            for facing in (wrong, wrong + 180.0):
                moved = self.slopes_on_one_spot(side, facing % 360.0, rise)
                self.assertGreater(rise("up", moved), 0.0, (side, facing))
            if side > 0:
                self.assertLess(rise("up", self.slopes_on_one_spot(side, wrong, rise, shell=False)), 0.0, side)

class StandFree(unittest.TestCase):
    def test_a_climbed_way_with_nothing_to_lean_on_keeps_its_kind_and_spot(self):
        for kind in ("ladder", "climb"):
            for direction in ("up", "down"):
                way = dict(spot(kind, direction, (1.0, -2.0), 90.0), placed_by="default", fit_plate=direction == "down")
                free = leaned(way, direction)
                self.assertEqual((free["way"], free["branch"], free["support"]["kind"]), (kind, "free", "none"), (kind, direction))
                self.assertEqual((free["at"], free["facing"], free["size"]), (way["at"], way["facing"], way["size"]))
                self.assertNotIn("climbed", free)

    def test_a_face_behind_the_way_holds_it(self):
        depths = [0.3, 2.9, 0.3, 0.3]
        placed = rs.place_against("ladder", "up", 1, rs.corner_of("up", 1), False, depths)
        way = dict(placed, way="ladder", placed_by="described")
        ctx = LeanCtx()
        ctx.depths = lambda rid: list(depths)
        held = leaned(way, faces=(False, True, False, False), ctx=ctx)
        self.assertEqual((held["way"], held["support"]["kind"], held["support"]["side"]), ("ladder", "face", "north"))

    def test_a_face_beside_the_way_draws_it_against_the_face(self):
        held = leaned(dict(spot("ladder", "up", (0.0, 0.0), 0.0), placed_by="default"), faces=(False, True, False, False))
        self.assertEqual((held["way"], held["support"]["kind"]), ("ladder", "face"))
        self.assertTrue(held["leaned"])

    def test_a_lean_takes_no_face_a_side_passage_climbs_along(self):
        ctx, way = LeanCtx(), dict(spot("ladder", "up", (0.0, 0.0), 0.0), placed_by="default")
        ctx.in_passage = lambda rid, direction, placed: "1" if placed["at"][1] > 2.0 else ""
        self.assertEqual(leaned(way, faces=(False, True, True, False))["support"]["side"], "north")
        held = leaned(way, faces=(True, True, False, False), ctx=ctx)
        self.assertEqual((held["support"]["side"], ctx.in_passage("1", "up", held)), ("west", ""))
        self.assertEqual(leaned(way, faces=(False, True, False, False), ctx=ctx)["at"], way["at"])
        self.assertEqual(leaned(way, front=1, ctx=ctx)["at"], way["at"])

    def test_the_ways_model_holds_it(self):
        held = leaned(dict(spot("ladder", "up", (0.0, 0.0), 0.0), placed_by="default"), ctx=LeanCtx(modelled=True))
        self.assertEqual((held["way"], held["support"]["kind"]), ("ladder", "model"))

    def test_the_far_rooms_frame_front_holds_it(self):
        held = leaned(dict(spot("ladder", "up", (0.0, 0.0), 0.0), placed_by="default"), front=1)
        self.assertEqual((held["way"], held["support"]["kind"], held["support"]["of"]), ("ladder", "model", "the far room's frame front"))

    def test_the_tree_holds_a_climb_up_into_it(self):
        held = leaned(dict(spot("climb", "up", (0.0, 0.0), 0.0), placed_by="default"), aloft=True)
        self.assertEqual((held["way"], held["support"]["kind"]), ("climb", "tree"))

    def test_a_rope_hangs_from_its_opening(self):
        held = leaned(dict(spot("rope_ladder", "down", (0.0, 0.0), 0.0), placed_by="default"), "down")
        self.assertEqual((held["way"], held["support"]["kind"]), ("rope_ladder", "hang"))

    def test_a_hands_place_holds_it(self):
        held = leaned(dict(spot("ladder", "up", (0.0, 0.0), 0.0), placed_by="hand"))
        self.assertEqual((held["way"], held["support"]["kind"]), ("ladder", "hand"))

    def test_a_way_down_onto_a_free_ladder_below_stays_a_ladder(self):
        below = dict(spot("ladder", "up", (0.0, 0.0), 0.0), branch="free", support={"kind": "none"})
        held = leaned(dict(spot("ladder", "down", (0.0, 0.0), 0.0), placed_by="linked"), "down", ctx=LeanCtx(column=below))
        self.assertEqual((held["way"], held["support"]["kind"]), ("ladder", "none"))
        self.assertTrue(held["support"]["column"])
        self.assertNotIn("climbed", held)


class Shell(unittest.TestCase):
    def test_a_shell_way_backs_onto_the_side_of_its_far_room(self):
        ctx = type("Ctx", (), {})()
        ctx.laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (2, 0, 1)}})
        ctx.shell = {"1", "2"}
        ctx.in_passage = lambda *asked: ""
        ctx.on_doorway = lambda *asked: ""
        ctx.frame = lambda rid: rs.UNIT
        placed = shell_ways.shell_placed(ctx, "1", "up", "2", "stairs", False, SHUT)
        self.assertTrue(placed["shell_rule"])
        self.assertGreater(placed["at"][0], 0.0)
        ctx.shell = {"2"}
        self.assertEqual(shell_ways.shell_placed(ctx, "1", "up", "2", "stairs", False, SHUT), {})

    def test_a_slope_under_a_far_room_off_its_middle_rises_that_way_and_a_ladder_keeps_its_facing(self):
        for kind in ("stairs", "slope", "ladder"):
            turned = []
            for offset in (0.25, -0.25):
                ctx = type("Ctx", (), {})()
                ctx.laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (0, 0, 1), "centre": (offset, 0.0)}})
                ctx.shell = {"1", "2"}
                ctx.in_passage = lambda *asked: ""
                ctx.on_doorway = lambda *asked: ""
                ctx.frame = lambda rid: rs.UNIT
                ctx.w = None
                with mock.patch.object(shell_ways, "doorways_of", return_value=list(SHUT)):
                    placed = shell_ways.shell_placed(ctx, "1", "up", "2", kind, False, SHUT)
                turned.append(placed["facing"])
                if kind in rs.RUNS:
                    self.assertGreater(placed_ways.run_toward(dict(placed, way=kind), "up", ctx.laid, "1", "2"), 0.0, (kind, offset))
            self.assertEqual(turned[0] == turned[1], kind not in rs.RUNS, kind)

    def test_a_room_centred_on_another_cell_stacks_under_it(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (0, 0, 1), "centre": (0.5, 0.0), "size": (2.0, 1.0)}})
        self.assertTrue(shell_ways.shell_stacked(laid, "1", "2", "up"))
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (2, 0, 1)}})
        self.assertFalse(shell_ways.shell_stacked(laid, "1", "2", "up"))


class Spiral(unittest.TestCase):
    def test_the_spiral_turns_a_quarter_a_storey_and_its_ends_lie_on_its_walk(self):
        for storey in range(4):
            share = spiral_ways.share_at(storey)
            self.assertAlmostEqual(share["begin"], storey * spiral_ways.SWEEP)
            low, high = spiral_ways.on_steps(share, 0.1), spiral_ways.on_steps(share, 0.9)
            for point in (low, high):
                self.assertAlmostEqual(((point[0] - share["pivot"][0]) ** 2 + (point[1] - share["pivot"][1]) ** 2) ** 0.5, spiral_ways.WALK)
            self.assertLess(low[2], high[2])


class PairedPlacement(unittest.TestCase):
    def ways(self, low="", high="", scale=1.0, offset=0):
        rooms = way_fixture.pair("Room", "Loft", "INDOORS", "INDOORS", low, high)
        rooms["1"]["exits"]["west"] = way_fixture.way("3", ("DOOR", "EXIT"))
        rooms["3"] = way_fixture.room("Outside", "FIELD", {"east": way_fixture.way("1", ("DOOR", "EXIT"))})
        laid = laid_out({"1": {"cell": (0, 0, 0), "size": (scale, scale)},
                         "2": {"cell": (offset, 0, 0), "size": (scale, scale)}}, floors={"2": 4.6 * scale})
        return placed_ways.Ways(way_fixture.world(rooms), land_ask.Asked(), laid, {}, ground_placed.Ground())

    def test_a_named_corner_uses_the_solid_side_and_carries_the_opening_and_support(self):
        ways = self.ways(low="In the far northwestern corner of the room, you can just make out a ladder leading up.")
        down = ways.records("2")["down"]
        up = ways.records("1")["up"]
        self.assertEqual((up["branch"], down["branch"], down["column"]), ("described", "linked", "1"))
        self.assertEqual(up["at"], down["at"])
        self.assertLess(up["at"][0], 0)
        self.assertGreater(up["at"][1], 0)
        for rid, direction, end in (("1", "up", up), ("2", "down", down)):
            self.assertEqual(end["support"]["side"], "north")
            self.assertIn("opening_off", end)
            self.assertFalse(ways.on_doorway(rid, direction, way_encode.decode(end, direction)))

    def test_a_shared_stair_follows_the_named_corner_of_either_room(self):
        for low, high, east in (("In the north-western corner there is a staircase leading up.", "", False),
                                ("", "Wooden stairs in the northwest corner descend below.", False),
                                ("Stairs lead up in the north-eastern corner and a door leads west.", "", True)):
            with self.subTest(low=low, high=high):
                ways = self.ways(low, high)
                up = ways.records("1")["up"]
                down = ways.records("2")["down"]
                self.assertEqual(up["branch"], "described")
                self.assertEqual(up["at"][0] > 0, east)
                self.assertGreater(up["at"][1], 0)
                self.assertEqual(up["at"], down["at"])

    def test_scaled_stairs_link_the_single_drawn_flight_to_its_floor_cut(self):
        ways = self.ways(low="A flight of stairs leads up.", scale=0.25)
        up = ways.records("1")["up"]
        down = ways.records("2")["down"]
        self.assertEqual((up["arrow"], down["arrow"], down["column"]), (False, True, "1"))
        self.assertEqual((up["at"], up["facing"]), (down["at"], down["facing"]))
        self.assertIn("opening_off", down)
        self.assertIn("footprint_off", up)

    def test_other_room_corner_does_not_override_an_offset_route(self):
        ways = self.ways(high="Wooden stairs in the northwest corner descend below.", offset=1)
        self.assertFalse(ways.told("1", "up").over)
        self.assertNotEqual(ways.records("1")["up"]["branch"], "described")

    def test_a_corner_is_not_a_slot_without_a_clear_approach_and_support(self):
        ways = self.ways(low="In the northwest corner is a ladder leading up.")
        for check in ("on_doorway", "in_passage"):
            with mock.patch.object(ways, check, return_value="1"):
                self.assertFalse(ways.described_corner("1", "up", "ladder", "nw", OPEN, SHUT))
        with mock.patch.object(way_lean, "face_sides", return_value=SHUT):
            self.assertFalse(ways.described_corner("1", "up", "ladder", "nw", OPEN, SHUT))

    def test_named_corners_attach_before_after_or_within_the_matched_way(self):
        for text, slot in (("Also, in the far northwestern corner of the barn, you can barely make out the ladder.", "nw"),
                           ("In the north-west corner there is a flight of stairs leading up.", "nw"),
                           ("In the south-western corner of the room a stair leads upwards.", "sw"),
                           ("A rickety ladder lies off in the northwest corner.", "nw"),
                           ("A set of stairs occupies the northeast corner, spiralling upward.", "ne")):
            with self.subTest(text=text):
                self.assertEqual(self.ways(low=text).way_of("1", "up").get("corner"), slot)

    def test_an_unrelated_object_does_not_assign_a_corner_to_the_way(self):
        for text in ("In the southeast corner of the bank lies a fire pit made of large stones.",
                     "In the northwest corner is a gate and stairs lead up.", "Stairs lead up beside a window in the northeast corner.",
                     "A chest stands in the northwest corner, opposite a ladder leading up.",
                     "A ladder leads up opposite a chest in the northwest corner.",
                     "In the southeast corner a chest stands beside a ladder leading up.",
                     "A ladder in the northeast corner or the southwest corner would reach the loft."):
            with self.subTest(text=text):
                self.assertNotIn("corner", self.ways(low=text).way_of("1", "up"))


class Placed(unittest.TestCase):
    def test_wide_spiral_keeps_one_opening_at_both_ends(self):
        hand = {"at": [-3.75, 0.0], "facing": 90.0, "scale": 3.75}
        up = placed_ways.by_hand("exit:up", {"way": "winding"}, hand)
        down = dict(rs.linked(up, "winding"), way="winding")
        for direction, end in (("up", up), ("down", down)):
            self.assertEqual(ws.size_of(end), (12.0, 12.0))
            frame = RoomFrame((0, 0), (2, 1))
            self.assertAlmostEqual(ws.in_room(direction, end, ws.mouth(end), frame=frame)[0], -1.25)
            self.assertEqual(tuple(round(float(x), 4) for x in ws.stairwell_rect(direction, end, frame=frame)), (-13.5, -6.0, 12.0, 12.0))
            self.assertIsNotNone(way_encode.encode(direction, end).get("arrive_off"))
        self.assertNotIn("size", placed_ways.by_hand("exit:up", {"way": "ladder"}, hand))

    def test_broad_stairs_keep_the_centre_aisle_open(self):
        for direction in ("up", "down"):
            hand = {"at": [0.0, 4.0], "facing": 270.0, "scale": 1.8}
            stair = placed_ways.by_hand("exit:" + direction, {"way": "stairs"}, hand)
            row = way_encode.encode(direction, stair)
            self.assertEqual(row["size"], [3.24, 9.0])
            self.assertIsNotNone(row.get("arrive_off"))
            self.assertLess(ws.rect_end(ws.stairwell_rect(direction, stair))[1], -2.0)

    def test_a_hand_spot_is_bare_only_with_at_alone(self):
        self.assertEqual(placed_ways.bare_point({"exit:up": {"at": [1.5, 2.0], "by_hand": True}}, "up"), (1.5, 2.0))
        self.assertIsNone(placed_ways.bare_point({"exit:up": {"at": [1.5, 2.0], "facing": 90.0}}, "up"))

    def test_a_hand_way_down_faces_a_quarter_turn(self):
        out = placed_ways.by_hand("exit:down", {"facing": 0.0, "way": "ladder"}, {"facing": 100.0})
        self.assertEqual((out["facing"], out["by_hand"], out["way"]), (90.0, True, "ladder"))
        self.assertEqual(placed_ways.by_hand("exit:up", {}, {"facing": 100.0})["facing"], 100.0)

    def test_a_way_runs_toward_its_far_room(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (1, 0, 0)}, "3": {"cell": (0, 1, 0)}})
        for far, facing in (("2", 90.0), ("3", 0.0)):
            way = spot("stairs", "up", (0.0, 0.0), facing)
            turned = dict(way, facing=facing + 180.0)
            self.assertLess(placed_ways.run_toward(way, "up", laid, "1", far) * placed_ways.run_toward(turned, "up", laid, "1", far), 0.0)

    def test_the_well_is_told_which_way_each_way_of_a_room_rises(self):
        laid = laid_out({"1": {"cell": (0, 0, 0)}, "2": {"cell": (1, 0, 1)}, "3": {"cell": (-1, 0, -1)}})
        exits = {"up": {"to": ["2"], "flags": ["EXIT"]}, "down": {"to": ["3"], "flags": ["EXIT"]}}
        cat = type("C", (), {"rooms": {"1": {"exits": exits}, "2": {"exits": {}}, "3": {"exits": {}}},
                             "exits_of": staticmethod(lambda rid: exits if rid == "1" else {}),
                             "targets": staticmethod(lambda rid, direction: exits[direction]["to"] if rid == "1" else []),
                             "deathtrap": staticmethod(lambda rid: False), "undrawn": staticmethod(lambda rid: False), "name": staticmethod(lambda rid: rid)})()
        world = type("W", (), {"catalogue": cat, "sky": type("S", (), {"indoor": staticmethod(lambda rid: True)})(),
                               "resolve": staticmethod(lambda rid: {})})()
        ways = placed_ways.Ways(world, FlatLand(), laid, dict.fromkeys(("1", "2", "3"), 2.6), None)
        ways.depths = lambda rid: list(OPEN)
        ways.way_of = lambda rid, direction: {"kind": "stairs", "origin": "", "evidence": "", "material": "stone", "door": False,
                                              "said": "", "side": "", "side_room": ""}
        ways.aloft_climb = lambda rid, direction, far, way: way
        ways.far = lambda rid, direction: exits[direction]["to"][0] if rid == "1" else ""
        ways.ground_plan = lambda rid, direction: ()
        shell = lambda ctx, rid, direction, *asked: dict(spot("stairs", direction, (0.0, 0.0), 90.0), shell_rule=True)
        with mock.patch.object(placed_ways.deck_ends, "deck_of", return_value=""), \
                mock.patch.object(placed_ways.shell_ways, "shell_placed", side_effect=shell), \
                mock.patch.object(placed_ways.well_ways, "arrange") as arrange, \
                mock.patch.object(placed_ways.way_lean, "lean"):
            ways.placed_ways("1")
        rise = arrange.call_args.args[-1]
        west = spot("stairs", "up", (0.0, 0.0), 90.0)
        self.assertLess(rise("up", west), 0.0)
        self.assertGreater(rise("up", dict(west, facing=270.0)), 0.0)

    def test_way_records_for_another_map_raise_wrong_records(self):
        cat = type("C", (), {"rooms": {"1": {"exits": {}}}, "exits": staticmethod(lambda rid: {})})()
        w = type("W", (), {"catalogue": cat})()
        with self.assertRaises(placed_ways.WrongRecords):
            placed_ways.Ways(w, None, None, {}, None, ends={"999": {"up": {"at": [0.0, 0.0]}}})


class DeathtrapWays(unittest.TestCase):
    def _ways(self, rooms, exits, deathtraps, indoor_rooms, held=(), plate_result="kept"):
        class Cat:
            def __init__(self):
                self.rooms = {rid: {"exits": exits.get(rid, {})} for rid in rooms}

            def exits_of(self, rid):
                return exits.get(rid, {})

            def targets(self, rid, direction):
                return list((exits.get(rid, {}).get(direction) or {}).get("to") or ())

            def deathtrap(self, rid):
                return rid in deathtraps

            def undrawn(self, rid):
                return rid in deathtraps

            def name(self, rid):
                return "Room " + rid

        class Sky:
            def indoor(self, rid):
                return rid in indoor_rooms

        class World:
            def __init__(self):
                self.catalogue = Cat()
                self.sky = Sky()

            def resolve(self, rid):
                return {}

        class GroundStub:
            def __init__(self):
                self.calls = []

            def planned(self, *asked):
                return {}, -1, False, float("nan")

            def placed(self, ways_obj, rid, direction, far, way, deck, plan, doorways):
                self.calls.append((rid, direction, far))
                return {"way": way["kind"], "at": [0.0, 0.0], "facing": 0.0, "size": [1.6, 2.0], "ground_way": {"piece": "ladder"}}

        laid = laid_out(rooms, held=held)
        ground = GroundStub()
        ways_obj = placed_ways.Ways(World(), FlatLand(), laid, {}, ground)
        ways_obj.depths = lambda rid: list(OPEN)
        ways_obj.way_of = lambda rid, direction: {
            "kind": "slope", "origin": "words", "evidence": "", "material": "stone", "door": False, "said": "slope", "side": "", "side_room": ""
        }
        ways_obj.aloft_climb = lambda rid, direction, far, way: way
        ways_obj.far = lambda rid, direction: (ways_obj.w.catalogue.targets(rid, direction) or [""])[0]
        ways_obj.plate_fitted = lambda rid, placed: dict(placed, fit_plate=True, plate_fit=plate_result)
        return ways_obj, ground

    def test_open_land_vertical_exit_to_deathtrap_draws_no_solid_piece_or_ground_way(self):
        rooms = {
            "1": {"cell": (0, 0, 0), "size": (1.0, 0.25)},
            "2": {"cell": (-1, 0, -1)},
            "3": {"cell": (1, 0, 1)},
            "4": {"cell": (0, 0, -1)},
        }
        exits = {
            "1": {"down": {"to": ["2"], "flags": ["EXIT"]}, "up": {"to": ["3"], "flags": ["EXIT"]}},
            "2": {},
            "3": {},
            "4": {},
        }
        ways_obj, ground = self._ways(rooms, exits, deathtraps={"2", "3"}, indoor_rooms=set(), held=("1",), plate_result="nowhere")
        with mock.patch.object(placed_ways.deck_ends, "deck_of", return_value=""), \
                mock.patch.object(placed_ways.stand, "inside_stand", side_effect=lambda w, who, d, p, s: p), \
                mock.patch.object(placed_ways.stand, "feature_way", return_value=False), \
                mock.patch.object(placed_ways.way_lean, "lean"):
            placed = ways_obj.placed_ways("1")
        for direction in ("down", "up"):
            anchor = placed[direction]
            self.assertTrue(ws.arrow_only(anchor), direction)
            self.assertFalse(ws.drawn_room_end(anchor), direction)
            self.assertNotIn("ground_way", anchor, direction)
            self.assertNotIn("plate_fit", anchor, direction)
            self.assertNotIn("fit_plate", anchor, direction)
            row = way_encode.encode(direction, anchor)
            self.assertTrue(row["arrow"], direction)
            self.assertFalse(row["ground"], direction)
            self.assertNotIn("footprint_off", row, direction)
            self.assertNotIn("opening_off", row, direction)
            self.assertNotIn("plate_fit", row, direction)
        self.assertEqual(ground.calls, [])

        exits_safe = {"1": {"down": {"to": ["4"], "flags": ["EXIT"]}}, "4": {}}
        safe_ways, _ = self._ways(rooms, exits_safe, deathtraps=set(), indoor_rooms=set(), held=("1",), plate_result="kept")
        with mock.patch.object(placed_ways.deck_ends, "deck_of", return_value=""), \
                mock.patch.object(placed_ways.stand, "inside_stand", side_effect=lambda w, who, d, p, s: p), \
                mock.patch.object(placed_ways.stand, "feature_way", return_value=False), \
                mock.patch.object(placed_ways.way_lean, "lean"):
            safe = safe_ways.placed_ways("1")["down"]
        self.assertTrue(ws.drawn_room_end(safe))
        self.assertFalse(ws.arrow_only(safe))

    def test_indoor_deathtrap_exit_off_plate_draws_no_solid_piece(self):
        rooms = {"1": {"cell": (0, 0, 0)}, "2": {"cell": (0, 0, -1)}}
        exits = {"1": {"down": {"to": ["2"], "flags": ["EXIT"]}}, "2": {}}
        off_ways, _ = self._ways(rooms, exits, deathtraps={"2"}, indoor_rooms={"1"}, held=("1",), plate_result="nowhere")
        with mock.patch.object(placed_ways.deck_ends, "deck_of", return_value=""), \
                mock.patch.object(placed_ways.stand, "inside_stand", side_effect=lambda w, who, d, p, s: p), \
                mock.patch.object(placed_ways.stand, "feature_way", return_value=False), \
                mock.patch.object(placed_ways.way_lean, "lean"):
            off = off_ways.placed_ways("1")["down"]
        self.assertTrue(ws.arrow_only(off))
        self.assertFalse(ws.drawn_room_end(off))
        self.assertNotIn("plate_fit", off)
        self.assertNotIn("fit_plate", off)

        on_ways, _ = self._ways(rooms, exits, deathtraps={"2"}, indoor_rooms={"1"}, held=("1",), plate_result="kept")
        with mock.patch.object(placed_ways.deck_ends, "deck_of", return_value=""), \
                mock.patch.object(placed_ways.stand, "inside_stand", side_effect=lambda w, who, d, p, s: p), \
                mock.patch.object(placed_ways.stand, "feature_way", return_value=False), \
                mock.patch.object(placed_ways.way_lean, "lean"):
            on = on_ways.placed_ways("1")["down"]
        self.assertTrue(ws.drawn_room_end(on))
        self.assertFalse(ws.arrow_only(on))


class Numbers(unittest.TestCase):
    def test_a_float_is_written_as_godot_writes_it(self):
        self.assertEqual(way_encode.number_text(0.0984932752388987), "0.0984932752389")
        self.assertEqual(way_encode.number_text(-6.74852427967815), "-6.74852427967815")
        self.assertEqual(way_encode.number_text(472.5), "472.5")
        self.assertEqual(way_encode.number_text(123.456789012345678), "123.456789012346")
        self.assertEqual(way_encode.number_text(3), "3.0")


if __name__ == "__main__":
    unittest.main()
