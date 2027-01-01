"""A way's height (ways port W6 part e, the fact way.height): its foot on its own room's drawn floor at its spot, its reach the far
end's foot when both rooms share a frame line, else the storey's reach or a hand's; and the refusals that stop the way records.
Made-up rooms on a made-up relief.

    python3 -m unittest tests.test_way_heights
"""
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.layout import land_layout  # noqa: E402
from bake.shared import grid, relief_height as rh  # noqa: E402
from bake.ways import way_encode, way_heights as wh, way_refusals  # noqa: E402

LH = grid.LEVEL_HEIGHT


def lifted(centre, east=None, pieces=0):
    row = [0.0] * (21 + 1 + 6 * pieces)
    row[rh.LIFT_AT:rh.LIFT_AT + 9] = [centre] * 9
    if east is not None:
        row[rh.LIFT_AT + 3] = east
        row[rh.LIFT_AT + 6] = east
        row[rh.LIFT_AT + 7] = east
    for k in range(pieces):
        row[22 + 6 * k:28 + 6 * k] = [1.0, -8.0, 8.0, centre, centre, centre]
    return row


def laid(rooms, frames=None, spaces=None):
    positions, pieces, grounds = {}, {}, {}
    for rid, spec in rooms.items():
        positions[rid] = tuple(spec["cell"])
        piece = {}
        if (frames or {}).get(rid):
            piece["layout/frames/frame_of"] = frames[rid]
            piece["layout/places/local"] = list(spec["cell"])
        pieces[rid] = piece
        grounds[rid] = {"f": spec.get("floor", 0.0)}
        if "relief" in spec:
            grounds[rid]["rl"] = spec["relief"]
    fields = {"frames": {"spaces": spaces or {}}}
    return land_layout.LandLayout(pieces, grounds, fields, None, positions)


def record(direction, at, way="hole", **more):
    place = {"at": list(at), "facing": 0.0, "way": way, "placed_by": more.pop("placed_by", "default")}
    place.update(more)
    return way_encode.encode(direction, place)


def heights(layout, ends, pairs):
    far = lambda rid, direction: pairs.get((rid, direction), "")
    return wh.of_records(layout, set(layout.rooms), far, ends)


class Relief(unittest.TestCase):
    def test_an_even_lift_is_the_floor_everywhere(self):
        for at in ((0.0, 0.0), (5.3, -2.1), (-7.5, 7.5)):
            self.assertAlmostEqual(rh.drawn_height(lifted(1.5), [], at), 1.5, places=5)

    def test_a_side_lifted_higher_rises_toward_it(self):
        for pieces in (0, 1):
            row = lifted(0.0, east=2.0, pieces=pieces)
            west, middle, east = (rh.drawn_height(row, [], (x, 0.0)) for x in (-6.0, 0.0, 6.0))
            self.assertAlmostEqual(middle, 0.0, places=5)
            self.assertLess(west, east)
            self.assertGreater(east, 1.0)

    def test_an_even_lift_with_side_pieces_is_the_floor_everywhere(self):
        for at in ((0.0, 0.0), (5.3, -2.1), (-7.5, 7.5)):
            self.assertAlmostEqual(rh.drawn_height(lifted(1.5, pieces=2), [], at), 1.5, places=5)

    def test_a_grid_edge_is_read_at_its_nodes(self):
        edge = [0.0] * rh.GRID_SIZE
        edge[rh.GRID_AT + (rh.GRID_REACH + 2) * rh.GRID_COUNT + rh.GRID_REACH + 3] = 4.0
        self.assertAlmostEqual(rh.drawn_height(lifted(9.0), edge, (3.0, 2.0)), 4.0, places=5)
        self.assertAlmostEqual(rh.drawn_height(lifted(9.0), edge, (-3.0, -2.0)), 0.0, places=5)


class Foot(unittest.TestCase):
    def test_a_way_down_stands_on_its_rooms_lowest_drawn_floor(self):
        layout = laid({"1": {"cell": (0, 0, 1), "relief": lifted(0.8)}, "2": {"cell": (0, 0, 0)}})
        rows = heights(layout, {"1": {"down": record("down", (0.0, 0.0))}}, {})
        self.assertEqual(rows["1"]["down"][wh.ws.FOOT_BY], wh.BY_LAND)
        self.assertEqual(rows["1"]["down"][wh.ws.FLOOR_RISE], 0.8)

    def test_a_way_up_stands_on_its_rooms_lowest_drawn_floor(self):
        layout = laid({"1": {"cell": (0, 0, 0), "relief": lifted(-1.8)}})
        for way in ("stairs", "winding", "slope", "climb", "tree", "ladder"):
            rows = heights(layout, {"1": {"up": record("up", (0.0, 0.0), way=way)}}, {})
            self.assertEqual(rows["1"]["up"][wh.ws.FOOT_BY], wh.BY_LAND, way)
            self.assertEqual(rows["1"]["up"][wh.ws.FLOOR_RISE], -1.8, way)

    def test_a_room_without_relief_keeps_its_plane(self):
        layout = laid({"1": {"cell": (0, 0, 1)}})
        rows = heights(layout, {"1": {"down": record("down", (0.0, 0.0))}}, {})
        self.assertEqual(rows["1"]["down"][wh.ws.FOOT_BY], wh.BY_PLANE)
        self.assertEqual(rows["1"]["down"][wh.ws.FLOOR_RISE], 0.0)

    def test_a_slope_fitted_small_stands_on_the_floor_like_the_hole_it_stands_in_for(self):
        layout = laid({"1": {"cell": (0, 0, 1), "relief": lifted(0.8)}})
        rows = heights(layout, {"1": {"down": record("down", (0.0, 0.0), way="slope", small_kind="slope")}}, {})
        self.assertEqual(rows["1"]["down"][wh.ws.FOOT_BY], wh.BY_LAND)
        self.assertEqual(rows["1"]["down"][wh.ws.FLOOR_RISE], 0.8)

    def test_a_kind_off_the_land_keeps_its_plane(self):
        layout = laid({"1": {"cell": (0, 0, 1), "relief": lifted(0.8)}})
        rows = heights(layout, {"1": {"down": record("down", (0.0, 0.0), way="slope")}}, {})
        self.assertEqual(rows["1"]["down"][wh.ws.FOOT_BY], wh.BY_PLANE)

    def test_a_spot_with_a_height_is_its_own_foot(self):
        layout = laid({"1": {"cell": (0, 0, 1), "relief": lifted(0.8)}})
        rows = heights(layout, {"1": {"down": record("down", (0.0, 0.0, 1.25))}}, {})
        self.assertEqual(rows["1"]["down"][wh.ws.FOOT_BY], wh.BY_SPOT)
        self.assertNotIn(wh.ws.FLOOR_RISE, rows["1"]["down"])

    def test_an_arrow_or_a_ground_way_has_no_height(self):
        layout = laid({"1": {"cell": (0, 0, 1)}})
        ends = {"1": {"down": record("down", (0.0, 0.0), facing_way="arrow"),
                      "up": record("up", (0.0, 0.0), ground_way={"lo": "1"})}}
        self.assertEqual(heights(layout, ends, {}), {})


class Reach(unittest.TestCase):
    def test_a_pair_reaches_the_far_ends_foot(self):
        layout = laid({"1": {"cell": (0, 0, 0), "floor": 0.5}, "2": {"cell": (0, 0, 1), "floor": 0.0}})
        ends = {"1": {"up": record("up", (0.0, 0.0))}, "2": {"down": record("down", (0.0, 0.0), way="stairs")}}
        rows = heights(layout, ends, {("1", "up"): "2", ("2", "down"): "1"})
        self.assertEqual(rows["1"]["up"][wh.REACH_BY], wh.BY_PAIR)
        self.assertAlmostEqual(rows["1"]["up"][wh.ws.REACH], LH - 0.5, places=2)
        self.assertAlmostEqual(rows["2"]["down"][wh.ws.REACH], LH - 0.5, places=2)

    def test_a_linked_ladder_reaches_both_floors_at_the_two_storey_limit(self):
        ends = {"1": {"up": record("up", (0.0, 6.1), way="ladder")},
                "2": {"down": record("down", (0.0, 6.1), way="ladder", column="1", placed_by="linked")}}
        for rise, by in [(0.0, wh.BY_PAIR), (0.01, wh.BY_STOREY)]:
            layout = laid({"1": {"cell": (0, 0, 1)}, "2": {"cell": (0, 0, 3), "floor": rise}})
            rows = heights(layout, ends, {("1", "up"): "2", ("2", "down"): "1"})
            for rid, direction in (("1", "up"), ("2", "down")):
                row = rows[rid][direction]
                self.assertEqual(row[wh.REACH_BY], by)
                if by == wh.BY_PAIR:
                    self.assertEqual(row[wh.ws.REACH], 2 * LH)

    def test_a_pair_three_storeys_apart_takes_the_storeys_reach(self):
        layout = laid({"1": {"cell": (0, 0, 0)}, "2": {"cell": (0, 0, 3)}})
        ends = {"1": {"up": record("up", (0.0, 0.0))}}
        rows = heights(layout, ends, {("1", "up"): "2"})
        self.assertEqual(rows["1"]["up"][wh.REACH_BY], wh.BY_STOREY)
        self.assertEqual(rows["1"]["up"][wh.ws.REACH], round(wh.reach("up"), 2))

    def test_a_far_room_in_an_unrelated_frame_takes_the_storeys_reach(self):
        layout = laid({"1": {"cell": (0, 0, 0)}, "2": {"cell": (0, 0, 1)}}, frames={"2": "space:a"},
                      spaces={"space:a": {"parent": "space:b", "transform": [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0]}})
        rows = heights(layout, {"1": {"up": record("up", (0.0, 0.0))}}, {("1", "up"): "2"})
        self.assertEqual(rows["1"]["up"][wh.REACH_BY], wh.BY_STOREY)

    def test_a_far_room_in_a_seated_frame_is_measured_through_its_transform(self):
        spaces = {"space:a": {"parent": "", "transform": [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 1.0, 0]}}
        layout = laid({"1": {"cell": (0, 0, 0)}, "2": {"cell": (0, 0, 1)}}, frames={"2": "space:a"}, spaces=spaces)
        rows = heights(layout, {"1": {"up": record("up", (0.0, 0.0))}}, {("1", "up"): "2"})
        self.assertEqual(rows["1"]["up"][wh.REACH_BY], wh.BY_PAIR)
        self.assertAlmostEqual(rows["1"]["up"][wh.ws.REACH], LH + 1.0, places=2)

    def test_a_hands_reach_is_kept(self):
        layout = laid({"1": {"cell": (0, 0, 0)}, "2": {"cell": (0, 0, 1)}})
        end = record("up", (0.0, 0.0), placed_by="hand")
        end[wh.ws.REACH] = 2.2
        rows = heights(layout, {"1": {"up": end}}, {("1", "up"): "2"})
        self.assertEqual((rows["1"]["up"][wh.ws.REACH], rows["1"]["up"][wh.REACH_BY]), (2.2, wh.BY_HAND))

    def test_put_replaces_the_old_heights(self):
        ends = {"1": {"up": {"reach": 9.0, "reach_by": "storey", "floor_rise": 3.0, "way": "hole"}}}
        wh.put(ends, {"1": {"up": {"reach": 4.6, "reach_by": "pair", "foot_by": "plane"}}})
        self.assertEqual(ends["1"]["up"], {"way": "hole", "reach": 4.6, "reach_by": "pair", "foot_by": "plane"})


OPEN = {"flags": ["EXIT"]}


class Refusals(unittest.TestCase):
    def test_each_broken_end_is_named(self):
        exits = {rid: {direction: OPEN} for rid, direction in (("1", "up"), ("2", "down"), ("3", "up"), ("4", "down"))}
        ends = {"1": {"down": {"at": [0, 0], "way": "hole"}}, "2": {"down": {"at": [0], "way": "hole"}},
                "3": {"up": {"at": [0, 0], "way": ""}}, "4": {"down": {"at": [0, 0], "way": "hole", "column": "9", "far": "8"}}}
        lines = way_refusals.refused(ends, lambda rid: exits[rid], set(exits))
        self.assertEqual(len(lines), 4)
        self.assertEqual([line.split(":")[0] for line in lines], ["room 1", "room 2", "room 3", "room 4"])

    def test_a_good_end_and_an_arrow_pass(self):
        ends = {"1": {"up": {"at": [0, 0], "way": "hole", "column": "2", "far": "2"}, "down": {"at": [0, 0], "way": "", "arrow": True}}}
        self.assertEqual(way_refusals.refused(ends, lambda rid: {"up": OPEN, "down": OPEN}, {"1"}), [])

    def test_an_end_where_the_room_marks_no_exit_is_refused(self):
        exits = {"1": {"down": {"flags": ["NO_EXIT", "FALL"]}, "up": OPEN}}
        ends = {"1": {"down": {"at": [0, 0], "way": "hole"}, "up": {"at": [0, 0], "way": "hole"}}}
        lines = way_refusals.refused(ends, lambda rid: exits[rid], set(exits))
        self.assertEqual(len(lines), 1)
        self.assertIn("1: an end down", lines[0])

    def test_ways_down_on_no_spot_of_their_plate_are_counted(self):
        ends = {"1": {"down": {"plate_fit": "nowhere", "way": "hole"}}, "2": {"down": {"plate_fit": "kept"}}, "3": {"up": {"plate_fit": "nowhere"}}}
        self.assertEqual([line.split(" ")[0] for line in way_refusals.unfitted(ends)], ["1"])

    def test_the_ceiling_is_the_ratchets(self):
        with tempfile.TemporaryDirectory() as project:
            os.makedirs(os.path.join(project, "tests"))
            with open(os.path.join(project, way_refusals.RATCHET), "w", encoding="utf-8") as handle:
                json.dump({"most": {"plate_nowhere": 7}}, handle)
            self.assertEqual(way_refusals.unfit_ceiling(project), 7)
            self.assertEqual(way_refusals.unfit_ceiling(os.path.join(project, "none")), 0)


if __name__ == "__main__":
    unittest.main()
