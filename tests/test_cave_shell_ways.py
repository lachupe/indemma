"""B10b: a way down's footprint in a cave shell room is cut through the shell's ground and lid, at the spot one rule gives (bake/cave_shell/ways.py).
Rules on made-up rooms, not the map's numbers.

    python3 -m pytest tests/test_cave_shell_ways.py
"""
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
from bake.cave_shell import mesh, rooms as R, step, ways  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402


def cave(direction="down", kind="hole", hidden=False):
    r = R.Room("1", "Cavern", "CAVERN", 9.5, 9.5, 1.0, 1.0, 0, 0.0, "", "natural", True)
    far = R.Room("2", "Cavern", "CAVERN", 9.5, 10.5, 1.0, 1.0, -1 if direction == "down" else 1, 0.0, "", "natural", True)
    p = R.Place("test", {"1": r, "2": far})
    p.vertical.append(("1", direction, "2", kind))
    p.way_spots[("1", direction)] = dict(ways.shell_anchor(direction, kind, R.cell_of(r), R.cell_of(far), ()), hidden=hidden)
    return p


def ceiling_over(parts, x, z):
    """The lowest face of the ceiling, its dark sheet or the lid over plan point (x east, z south), None where none covers it."""
    best = None
    for name in ways.CEILING_PARTS:
        if name not in parts:
            continue
        v, _n, tri = parts[name]
        for t in tri:
            a, b, c = v[t][:, [0, 2]]
            d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
            if abs(d) < 1e-9:
                continue
            u = ((b[1] - c[1]) * (x - c[0]) + (c[0] - b[0]) * (z - c[1])) / d
            w = ((c[1] - a[1]) * (x - c[0]) + (a[0] - c[0]) * (z - c[1])) / d
            if u >= 0 and w >= 0 and u + w <= 1:
                h = u * v[t][0][1] + w * v[t][1][1] + (1 - u - w) * v[t][2][1]
                best = h if best is None else min(best, h)
    return best


def ground_over(parts, x, z):
    """The highest face of the ground, the rock's rim or its top over plan point (x east, z south), None where none covers it."""
    best = None
    for name in ways.CUT_PARTS:
        if name not in parts or name == "bed":
            continue
        v, _n, tri = parts[name]
        for t in tri:
            a, b, c = v[t][:, [0, 2]]
            d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
            if abs(d) < 1e-9:
                continue
            u = ((b[1] - c[1]) * (x - c[0]) + (c[0] - b[0]) * (z - c[1])) / d
            w = ((c[1] - a[1]) * (x - c[0]) + (a[0] - c[0]) * (z - c[1])) / d
            if u >= 0 and w >= 0 and u + w <= 1:
                h = u * v[t][0][1] + w * v[t][1][1] + (1 - u - w) * v[t][2][1]
                best = h if best is None else max(best, h)
    return best


class Spot(unittest.TestCase):
    def test_the_way_stands_in_a_corner_off_its_wall_and_inside_the_room(self):
        for kind in ("hole", "ladder", "stairs", "winding"):
            a = ways.shell_anchor("down", kind, (10, 10), (10, 11), ())
            box = ways.hole_box(a)
            self.assertLessEqual(max(abs(box[0]), abs(box[1]), abs(box[2]), abs(box[3])), ways.GRID / 2.0, kind)

    def test_a_way_to_a_room_beside_runs_toward_it(self):
        # FIX.292 and FIX.764: the game keeps a baked way as the bake placed it, so the bake's own rules turn it toward the room it leads to
        for kind in ways.SIZES:
            for direction in ("up", "down"):
                for far in ((11, 10), (9, 10), (10, 11), (10, 9), (12, 11), (8, 9), (11, 11), (9, 11), (11, 9), (9, 9)):
                    for sides in ((), (0, 1, 2, 3)):
                        a = ways.shell_anchor(direction, kind, (10, 10), far, sides)
                        toward = (far[0] - 10, far[1] - 10)
                        self.assertGreaterEqual(ways.run_toward(direction, a, toward), 0.0, (kind, direction, far, sides, a))

    def test_the_census_the_planes_and_the_cut_hold_one_copy_of_the_rules(self):
        import vertical_ways_census as V
        from bake import vertical_ways as R
        for name in ("shell_anchor", "to_room", "place_against", "place_in_corner", "place_in_slot", "toward_side", "hole_of", "opening_local",
                     "piece_box", "open_sides", "shell_depths", "turn_of", "shorter_walk", "inside_stand", "snap"):
            self.assertIs(getattr(ways, name), getattr(R, name), name)    # the shell stage's module re-exports the one home, bake/vertical_ways.py
            self.assertIs(getattr(V, name), getattr(R, name), name)       # the old way: a second copy of the rules (ratchet 0)

    def test_open_sides_come_from_open_level_exits_only(self):
        rows = [{"a": "1", "b": "2", "dir_a": "east", "dir_b": "west", "exit_a": True, "exit_b": True},
                {"a": "1", "b": "3", "dir_a": "north", "exit_a": True, "kind": "closed"},
                {"a": "1", "b": "4", "dir_a": "down", "exit_a": True, "passage": "vertical"}]
        self.assertEqual(ways.open_sides(rows), {"1": {2}, "2": {0}})


class Cut(unittest.TestCase):
    def test_a_rolling_floor_over_the_arrow_is_cut_clear(self):
        p = cave()
        f = StoreyField(p, 0)
        parts = mesh.build(f)
        a = p.way_spots[("1", "down")]
        cx, cy = p.rooms["1"].centre
        e, n = ways.opening_spot("down", a)
        x, z = cx + e, -(cy + n)
        # lift the floor over the arrow as a rolling shell does, so the test holds whatever the noise gives there
        v, nn, tri = parts["floor"]
        v = v.copy()
        near = np.hypot(v[:, 0] - x, v[:, 2] - z) < 1.5
        v[near, 1] += 0.9
        parts["floor"] = (v, nn, tri)
        self.assertGreater(ground_over(parts, x, z), 0.35)
        cut = ways.cut_shafts(parts, [box for _k, box in ways.shaft_boxes(p, 0)])
        self.assertIsNone(ground_over(cut, x, z))

    def test_the_stage_cuts_the_shaft_whole_run_path(self):
        p = cave()
        f = StoreyField(p, 0)
        a = p.way_spots[("1", "down")]
        cx, cy = p.rooms["1"].centre
        e, n = ways.opening_spot("down", a)
        parts = step.storey_parts(f, p, 0)
        self.assertIsNone(ground_over(parts, cx + e, -(cy + n)))
        p.way_spots[("1", "down")]["hidden"] = True
        self.assertIsNotNone(ground_over(step.storey_parts(StoreyField(p, 0), p, 0), cx + e, -(cy + n)))

    def test_a_way_on_another_storey_or_a_way_up_cuts_no_shaft_down(self):
        p = cave("up", "ladder")
        self.assertEqual(ways.shaft_boxes(p, 0), [])
        self.assertEqual(ways.shaft_boxes(cave(), 1), [])
        self.assertEqual(ways.up_boxes(cave(), 0), [])       # a way down opens no ceiling
        self.assertEqual(ways.up_boxes(p, 1), [])            # nor does a way up on another storey

    def test_a_way_up_opens_the_rock_over_its_footprint(self):
        """ADR 0185: the ceiling, its dark sheet and the lid are cut over the way up; the ground under it is not."""
        for kind in ("ladder", "stairs"):
            p = cave("up", kind)
            f = StoreyField(p, 0)
            cx, cy = p.rooms["1"].centre
            parts = step.storey_parts(f, p, 0)
            e, n = p.way_spots[("1", "up")]["at"]
            self.assertIsNone(ceiling_over(parts, cx + e, -(cy + n)), kind)
            self.assertIsNotNone(ground_over(parts, cx + e, -(cy + n)), kind)       # the floor stays
            whole = mesh.build(StoreyField(cave("up", kind), 0))
            self.assertIsNotNone(ceiling_over(whole, cx + e, -(cy + n)), kind)       # and without the cut the rock is over it

    def test_an_opening_is_round_and_lined_so_no_void_shows(self):
        """FIX.779/780: an opening's corners are rounded and its edge wanders; a lining of rock faces in round it and a lid at its far end
        faces back toward the room, for a way down and a way up."""
        box = (10.0, 20.0, 12.0, 23.0)
        self.assertGreater(float(ways.opening_field(np.array([10.0]), np.array([20.0]), box)[0]), 0.0, "a corner of the box lies outside")
        self.assertLess(float(ways.opening_field(np.array([11.0]), np.array([21.5]), box)[0]), 0.0, "its middle inside")
        edge = np.linspace(10.6, 11.4, 9)
        self.assertGreater(np.ptp(ways.opening_field(edge, np.full(9, 20.0), box)), 0.05, "the edge is no ruler line")
        for direction in ("down", "up"):
            p = cave(direction, "ladder")
            parts = step.storey_parts(StoreyField(p, 0), p, 0)
            self.assertIn("lid", parts, direction)
            v, n, _tri = parts["lid"]
            self.assertGreater(float(n[:, 1].mean()) * (1 if direction == "down" else -1), 0.9, direction + ": the lid faces the room")
            cx, cy = p.rooms["1"].centre
            box = (ways.shaft_boxes if direction == "down" else ways.up_boxes)(p, 0)[0][1]
            mx, my = (box[0] + box[2]) / 2, (box[1] + box[3]) / 2
            lv, lt = ways.lining(StoreyField(p, 0), box, direction)["walls"]
            ln = mesh.normals(lv, lt)
            toward = np.stack([mx - lv[:, 0], np.zeros(len(lv)), -my - lv[:, 2]], axis=1)
            self.assertTrue(((ln * toward).sum(axis=1) > 0).all(), direction + ": the lining faces in")

    def test_a_hidden_way_up_leaves_the_ceiling_whole(self):
        p = cave("up", "ladder", hidden=True)
        cx, cy = p.rooms["1"].centre
        e, n = p.way_spots[("1", "up")]["at"]
        self.assertIsNotNone(ceiling_over(step.storey_parts(StoreyField(p, 0), p, 0), cx + e, -(cy + n)))

    def test_a_way_down_is_cut_as_before_and_leaves_the_ceiling_whole(self):
        p = cave()
        cx, cy = p.rooms["1"].centre
        e, n = ways.opening_spot("down", p.way_spots[("1", "down")])
        parts = step.storey_parts(StoreyField(p, 0), p, 0)
        self.assertIsNone(ground_over(parts, cx + e, -(cy + n)))
        self.assertIsNotNone(ceiling_over(parts, cx + e, -(cy + n)))

    def test_a_way_up_stood_in_off_the_wall_is_written_where_it_was_cut(self):
        p = cave("up", "stairs")
        step.storey_parts(StoreyField(p, 0), p, 0)
        a = p.way_spots[("1", "up")]
        self.assertTrue(a["seated"])
        self.assertEqual(ways.written(p)["1"]["up"]["at"], [round(a["at"][0], 2), round(a["at"][1], 2)])
        again = tuple(a["at"])
        step.storey_parts(StoreyField(p, 0), p, 0)
        self.assertEqual(tuple(a["at"]), again)       # seated once

    def test_a_way_down_right_under_a_way_up_is_that_way_seen_from_the_top(self):
        up = ways.shell_anchor("up", "stairs", (10, 10), (10, 10), (0, 2), ways.stacked_depths(ways.shell_depths((0, 2)), ways.shell_depths(())))
        down = ways.linked(up, "stairs")
        self.assertEqual((down["at"], down["size"], down["facing"]), (tuple(up["at"]), tuple(up["size"]), up["facing"] % 360.0))
        ladder = ways.linked(dict(up, facing=0.0), "ladder")
        self.assertEqual(ladder["facing"], 180.0)

    def test_a_way_down_over_a_shell_room_is_linked_to_its_way_up(self):
        upper = R.Room("1", "Cavern", "CAVERN", 9.5, 9.5, 1.0, 1.0, 0, 0.0, "", "natural", True)
        lower = R.Room("2", "Cavern", "CAVERN", 9.5, 9.5, 1.0, 1.0, -1, 0.0, "", "natural", True)
        p = R.Place("test", {"1": upper, "2": lower})
        p.vertical += [("1", "down", "2", "stairs"), ("2", "up", "1", "stairs")]
        R.spot_ways(p, {}, {("1", "down"): "stairs", ("2", "up"): "stairs"}, set())
        self.assertTrue(p.way_spots[("1", "down")]["linked"])
        self.assertEqual(p.way_spots[("1", "down")]["at"], p.way_spots[("2", "up")]["at"])

    def test_a_way_down_over_a_built_room_is_left_to_the_game(self):
        # s1130k: 102618's way down over the built 102625 stood apart from 102625's way up (way_placement_smoke): the game links them
        upper = R.Room("1", "Cavern", "CAVERN", 9.5, 9.5, 1.0, 1.0, 0, 0.0, "", "natural", True)
        lower = R.Room("2", "Cellar", "CAVERN", 9.5, 9.5, 1.0, 1.0, -1, 0.0, "dwarven", "built", True)
        p = R.Place("test", {"1": upper, "2": lower})
        p.vertical.append(("1", "down", "2", "stairs"))
        R.spot_ways(p, {}, {("1", "down"): "stairs"}, set())
        self.assertNotIn(("1", "down"), p.way_spots)
        self.assertEqual(ways.shaft_boxes(p, 0), [])

    def test_of_two_ways_down_the_one_over_the_room_under_decides(self):
        # s1130k: 11713 has ways down to 11613 and to the built 11681 right under it; the game links the second
        upper = R.Room("1", "Cavern", "CAVERN", 9.5, 9.5, 1.0, 1.0, 0, 0.0, "", "natural", True)
        lower = R.Room("2", "Cellar", "CAVERN", 9.5, 9.5, 1.0, 1.0, -1, 0.0, "dwarven", "built", True)
        aside = R.Room("3", "Cavern", "CAVERN", 10.5, 9.5, 1.0, 1.0, -1, 0.0, "", "natural", True)
        for vertical in ([("1", "down", "2", "stairs"), ("1", "down", "3", "door")], [("1", "down", "3", "door"), ("1", "down", "2", "stairs")]):
            p = R.Place("test", {"1": upper, "2": lower, "3": aside})
            p.vertical += vertical
            R.spot_ways(p, {}, {("1", "down"): "stairs"}, set())
            self.assertNotIn(("1", "down"), p.way_spots)

    def test_a_room_a_hand_centred_between_cells_is_stacked_where_it_holds_the_cell(self):
        # s1130k: 118904 Long Slope (cell 378,-125) over 118902 Lofty Cavern, 2 by 2 centred at 378.5,-124.5
        upper = R.Room("1", "Long Slope", "CAVERN", 377.5, -125.5, 1.0, 1.0, -2, 0.0, "", "natural", True)
        lower = R.Room("2", "Lofty Cavern", "CAVERN", 377.5, -125.5, 2.0, 2.0, -3, 0.0, "orcish", "rough", True)
        self.assertTrue(R.stacked_over(upper, lower, "down"))
        self.assertTrue(R.stacked_over(lower, upper, "up"))
        apart = R.Room("3", "Cavern", "CAVERN", 379.5, -125.5, 1.0, 1.0, -3, 0.0, "", "natural", True)
        self.assertFalse(R.stacked_over(upper, apart, "down"))
        p = R.Place("test", {"1": upper, "2": lower})
        p.vertical += [("1", "down", "2", "stairs"), ("2", "up", "1", "stairs")]
        R.spot_ways(p, {}, {("1", "down"): "stairs", ("2", "up"): "stairs"}, set())
        self.assertEqual(p.way_spots[("1", "down")]["at"], p.way_spots[("2", "up")]["at"])

    def test_the_header_carries_the_spot_for_the_game(self):
        w = ways.written(cave())
        self.assertEqual(set(w["1"]["down"]), {"at", "facing", "way", "size", "opening", "hidden"})


if __name__ == "__main__":
    unittest.main()


class WaysStandLevel(unittest.TestCase):
    def test_the_ground_lies_level_under_every_way_hidden_or_shown(self):
        """FIX.725: a way stands on the room's floor and reaches its storey from it; the cave's ground rose to meet the wall where a way
        stood against it, and the way stood 0.4 to 0.7 over its storey. Level over its footprint, up or down, hidden or shown."""
        for direction, kind, hidden in (("up", "climb", False), ("up", "tree", True), ("down", "hole", False)):
            p = cave(direction, kind, hidden)
            r = p.rooms["1"]
            f = StoreyField(p, 0)
            a = p.way_spots[("1", direction)]
            b = ways.hole_box(a) if direction == "down" else ways.piece_box("up", a)
            grow = 1.0      # a stair's foot lands just past its footprint (109529): level a unit round it too
            X, Y = np.meshgrid(np.linspace(r.centre[0] + b[0] - grow, r.centre[0] + b[2] + grow, 9),
                               np.linspace(r.centre[1] + b[1] - grow, r.centre[1] + b[3] + grow, 9))
            x0, y0, x1, y1 = r.centre[0] + b[0], r.centre[1] + b[1], r.centre[0] + b[2], r.centre[1] + b[3]
            past = np.hypot(np.maximum(np.maximum(x0 - X, X - x1), 0.0), np.maximum(np.maximum(y0 - Y, Y - y1), 0.0))
            inside = (f(X, Y) < 0.0) & (past <= grow)
            ground = (mesh.floor_field(f, X, Y, f(X, Y), mesh.SEED) - r.floor)[inside]
            self.assertLess(float(np.ptp(ground)), 0.02, (direction, kind, hidden))
            self.assertLess(float(ground.max()), mesh.FLOOR_OVER + 0.02, (direction, kind, hidden))

    def test_the_ground_lies_level_at_every_door_threshold_hidden_too(self):
        """FIX.764 (ceilings_smoke): a door's leaf stands at its threshold; at a hidden door, no walking line, the ground rose to the
        wall's foot (1.4 to 2.3 at 34286, 34302, 750). Level from the side in to where the hollow opens and a step past it."""
        a = R.Room("1", "Cavern", "CAVERN", 9.5, 9.5, 1.0, 1.0, 0, 0.0, "", "natural", True)
        b = R.Room("2", "Cavern", "CAVERN", 10.5, 9.5, 1.0, 1.0, 0, 0.0, "", "natural", True)
        p = R.Place("test", {"1": a, "2": b})
        p.secrets.append(("1", R.STEP["east"], "east", "2"))
        f = StoreyField(p, 0)
        (cx, cy), (hx, _hy) = a.centre, a.half
        box = mesh.thresholds(f)
        self.assertTrue(box, "a hidden door has a threshold")
        x0, y0, x1, y1 = box[0]
        X, Y = np.meshgrid(np.linspace(x0, x1, 9), np.linspace(y0, y1, 5))
        ground = mesh.floor_field(f, X, Y, f(X, Y), mesh.SEED) - a.floor
        self.assertLess(float(np.ptp(ground)), 0.02)
        self.assertLess(float(ground.max()), mesh.FLOOR_OVER + 0.02)
        self.assertLess(x0, cx + hx - 2.5, "the threshold reaches in past the side to where the hollow opens")
