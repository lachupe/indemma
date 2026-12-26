"""Checks tools/world_bake.py without the Arda data (the rules' suites on made-up land are tests/test_bake_rules.py), and that bake.json's `facts` section names only settings the bake reads. Needs no map file; the real
bake is `tools/world_bake.py` (docs/current/bake-pipeline.md, docs/current/map-knowledge.md, "Terrain facts").

    python3 -m unittest discover -s tests -p 'test_*.py'
"""
# reads: world
import contextlib
import io
import json
import math
import os
import sys
import unittest
import tempfile
from unittest import mock

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))  # the project, for the package bake
from bake import world_bake  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


class WorldBake(unittest.TestCase):
    def test_coarse_extrema_match_stable_sort_for_metadata_and_log(self):
        import numpy as np
        for heights in ([2.625, -1.375, 2.625, -1.375], [0.0, -0.0], [-0.0, 0.0],
                        [3, -0.0, 0.0, 2], [-2, 0.0, -0.0, -3], [-0.0], [1.01, 2.99]):
            with self.subTest(heights=heights):
                flat = np.array(heights, dtype=np.float16).astype(np.float32)
                ordered = sorted(flat.tolist())
                expected = ordered[0], ordered[-1]
                actual = world_bake.coarse_extrema(flat)
                self.assertEqual([x.hex() for x in actual], [x.hex() for x in expected])
                self.assertEqual(json.dumps([round(x, 2) for x in actual]), json.dumps([round(x, 2) for x in expected]))
                self.assertEqual("%.1f..%.1f" % actual, "%.1f..%.1f" % expected)

    def test_coarse_extrema_reject_nonfinite_heights(self):
        import numpy as np
        for value in (math.nan, math.inf, -math.inf):
            with self.subTest(value=value), self.assertRaisesRegex(ValueError, "height.bin"):
                world_bake.coarse_extrema(np.array([-1, value, 1], dtype=np.float32))

    def test_footprints_are_cleared_of_forest_and_water_not_their_own(self):
        try:
            from PIL import Image
        except ImportError:
            self.skipTest("no PIL")
        box = {"west": 0, "east": 3, "south": 0, "north": 3}
        masks = [Image.new("L", (8, 8), 255) for _ in range(4)]
        rooms = {"1": {"terrain": "FIELD"}, "2": {"terrain": "FOREST"}}
        spaces = {"village": {"rooms": {"1"}, "footprint": [(1, 2)]},
                  "wood": {"rooms": {"2"}, "footprint": [(3, 0)]}}
        cleared = world_bake.clear_footprint_classes(masks, spaces, rooms, box, 2)
        self.assertEqual(cleared, {"forest": 4, "water": 8})
        forest, water, roads = masks[0].load(), masks[2].load(), masks[3].load()
        for i, j in world_bake.cell_texels(1, 2, box, 2):
            self.assertEqual((forest[i, j], water[i, j], roads[i, j]), (0, 0, 255))
        for i, j in world_bake.cell_texels(3, 0, box, 2):
            self.assertEqual((forest[i, j], water[i, j]), (255, 0))
        self.assertEqual(forest[0, 0], 255)

    def test_recipe_names_the_layers_settings(self):
        with open(os.path.join(ROOT, "data/world/bake.json"), encoding="utf-8") as handle:
            recipe = json.load(handle)
        section = recipe["facts"]
        known = set(world_bake.LAYER_DEFAULTS) | {"_comment", "areas"}
        self.assertEqual(sorted(set(section) - known), [])
        for name, settings in section["areas"].items():
            self.assertEqual(sorted(set(settings) - set(world_bake.LAYER_DEFAULTS)), [], name)
        merged = world_bake.layer_settings(recipe, "no-such-area")
        self.assertEqual(sorted(merged), sorted(world_bake.LAYER_DEFAULTS))

    def test_ranks_are_the_plans(self):
        rank = world_bake.SOURCE_RANK
        self.assertLess(rank["hand"], rank["exits"])
        self.assertLess(rank["exits"], rank["exit_desc"])
        self.assertLess(rank["exit_desc"], rank["reading"])
        self.assertLess(rank["reading"], rank["room_desc"])
        self.assertNotIn("pandora", rank)       # Pandora seeds positions only: it ranks no fact (2026-11-01)


def river_map(ridge, flags_missing_at=(), fall=None):
    """A made-up strip of land, 12 cells long and 3 deep: a river of WATER rooms along the middle row, flowing east
    by FLOW exits (none on the exit leaving a room at an x in `flags_missing_at`), FIELD banks north and south, and a
    heightmap that is `ridge(x)` everywhere -- the river crosses whatever ridge it has. `fall`: an x whose eastward
    exit on the north bank carries FALL. Returns (rooms, prior_of, the river's ids west to east)."""
    rooms = {}

    def at(x, y):
        return str(100 * (y + 1) + x + 1)

    for y in range(3):
        for x in range(12):
            exits = []
            for direction, (dx, dy) in (("east", (1, 0)), ("west", (-1, 0)), ("north", (0, 1)), ("south", (0, -1))):
                if 0 <= x + dx < 12 and 0 <= y + dy < 3:
                    flags = ["EXIT"]
                    if y == 1 and direction == "east" and x not in flags_missing_at:
                        flags.append("FLOW")
                    if y == 2 and direction == "east" and x == fall:
                        flags.append("FALL")
                    exits.append((direction, [at(x + dx, y + dy)], flags))
            rooms[at(x, y)] = {"name": "River" if y == 1 else "Bank", "server": "", "terrain": "WATER" if y == 1 else "FIELD",
                               "x": x, "y": y, "z": 0, "area": "", "exits": exits, "desc": ""}
    return rooms, (lambda x, y: float(ridge(x))), [at(x, 1) for x in range(12)]


class HandRaisesAndDrops(unittest.TestCase):
    """The Redhorn's hand raises and drops (MAPEDIT.8) on a made-up row of cells: the strip starts at the side's own
    line, in the texels rect_texels() gives the cell beside the room, and `through` lets a raise cover a listed room."""

    def layout(self):
        box = {"west": 0, "east": 5, "south": 0, "north": 0}
        texels, width, rows = 2, 12, 2
        rooms = {"1": {"x": 3, "y": 0, "name": "Trail"}, "2": {"x": 2, "y": 0, "name": "Fall"}}
        height = {"1": 10.0, "2": 10.0}
        rooms_height = {j * width + i: 10.0 for room in rooms.values()
                        for i, j in world_bake.cell_texels(room["x"], room["y"], box, texels)}
        surface = [10.0] * (width * rows)
        return box, texels, width, rows, rooms, height, rooms_height, surface

    def test_a_raise_covers_the_cell_beside_its_side_and_a_room_only_through(self):
        box, texels, width, rows, rooms, height, rooms_height, surface = self.layout()
        cell_of = {room: {j * width + i for i, j in world_bake.cell_texels(r["x"], r["y"], box, texels)} for room, r in rooms.items()}
        raised, _ = world_bake.raise_land(surface, [{"room": "1", "side": "west", "height": 12, "reach": 2.0}], rooms, height,
                                          rooms_height, box, texels, width, rows)
        self.assertTrue(all(raised[i] == 10.0 for i in cell_of["2"] | cell_of["1"]), "a room's texels are never moved")
        through, _ = world_bake.raise_land(surface, [{"room": "1", "side": "west", "height": 12, "reach": 2.0, "through": ["2"]}],
                                           rooms, height, rooms_height, box, texels, width, rows)
        near = [through[j * width + 5] for j in range(rows)]          # the fall's texels beside the trail
        far = [through[j * width + 4] for j in range(rows)]
        self.assertTrue(all(10.0 < v < 22.0 for v in near), near)
        self.assertTrue(all(v > max(near) for v in far), "the wall rises away from the trail: %s %s" % (near, far))
        self.assertTrue(all(through[i] == 10.0 for i in cell_of["1"]))

    def test_a_drop_starts_at_the_side(self):
        box, texels, width, rows, rooms, height, rooms_height, surface = self.layout()
        dropped, report = world_bake.drop_land(surface, [{"room": "1", "side": "east", "depth": 10, "reach": 1.5}], rooms, height,
                                               rooms_height, box, texels, width, rows)
        self.assertLess(min(dropped[j * width + 8] for j in range(rows)), 10.0, "the texel right beside the side is let down")
        self.assertEqual(dropped[7], 10.0)


def field_strip(prior_at):
    rooms = {}

    def at(x, y):
        return str(100 * (y + 1) + x + 1)

    for y in range(3):
        for x in range(12):
            exits = [(direction, [at(x + dx, y + dy)], ["EXIT"])
                     for direction, (dx, dy) in (("east", (1, 0)), ("west", (-1, 0)), ("north", (0, 1)), ("south", (0, -1)))
                     if 0 <= x + dx < 12 and 0 <= y + dy < 3]
            rooms[at(x, y)] = {"name": "Field", "server": "", "terrain": "FIELD", "x": x, "y": y, "z": 0, "area": "",
                               "exits": exits, "desc": ""}
    return rooms, (lambda x, y: float(prior_at(x))), at


class HandLifts(unittest.TestCase):
    def settings(self):
        with open(os.path.join(ROOT, "tests/fixtures/bake_recipe.json"), encoding="utf-8") as handle:
            return json.load(handle)["heights"]

    def test_a_lifted_room_ends_its_lift_over_where_it_would_end_and_its_neighbours_move_by_the_step_rule(self):
        rooms, prior_of, at = field_strip(lambda x: 60.0 if x == 6 else 10.0)
        settings = self.settings()
        plain, _, _, _ = world_bake.room_heights(rooms, dict(settings), prior_of, set(rooms))
        lift = 1.0
        room = at(6, 1)
        lifted_settings = dict(settings, lifts=[{"room": room, "lift": lift, "evidence": "a test"}])
        lifted, _, _, _ = world_bake.room_heights(rooms, lifted_settings, prior_of, set(rooms))
        self.assertAlmostEqual(lifted[room] - plain[room], lift, delta=1e-3)
        limit = settings["step_max"]
        for other, r in rooms.items():
            moved = lifted[other] - plain[other]
            if other == room or abs(moved) < 1e-6:
                continue
            self.assertGreater(moved, 0.0, "%s went down" % other)
            self.assertLessEqual(moved, lift + 1e-3, "%s moved more than the lift" % other)
            pushed = [door for door in (d for _, (d,), _ in r["exits"])
                      if abs(lifted[door] - lifted[other] - limit) < 1e-2]
            self.assertTrue(pushed, "%s moved %.3f with no neighbour a step's limit over it" % (other, moved))


class Rivers(unittest.TestCase):
    """The rivers fall the way they flow (docs/current/bake-pipeline.md, "The stages"), on made-up strips of land."""

    def settings(self):
        with open(os.path.join(ROOT, "tests/fixtures/bake_recipe.json"), encoding="utf-8") as handle:
            return json.load(handle)["heights"]

    def solve(self, rooms, prior_of):
        return world_bake.room_heights(rooms, self.settings(), prior_of, set(rooms))

    def test_no_step_after_the_cut_leaves_a_river_rising(self):
        from bake.land import landform_field
        rooms, prior_of, river = river_map(lambda x: 20 + 3 * (6 - abs(x - 6)))
        canyons = landform_field.room_canyons

        def raising(height, *args, **kwargs):
            out = canyons(height, *args, **kwargs)
            for up, down in zip(river, river[1:]):
                height[down] = height[up] + 5.0
            return out
        with mock.patch.object(landform_field, "room_canyons", raising):
            height, _, report, _ = self.solve(rooms, prior_of)
        for up, down in zip(river, river[1:]):
            self.assertLessEqual(height[down], height[up] + 1e-9, "the river rises from %s to %s" % (up, down))
        self.assertEqual(report["rivers"]["rising_in_the_solve"], 0)
        self.assertGreater(report["rivers"]["cut_down_last"]["rooms"], 0)

    def test_the_cut_takes_a_marsh_the_river_flows_into(self):
        from bake.land import landform_field
        rooms, prior_of, river = river_map(lambda x: 20 + 3 * (6 - abs(x - 6)))
        rooms[river[3]].update(terrain="SHALLOW", name="Marsh")
        canyons = landform_field.room_canyons

        def raising(height, *args, **kwargs):
            out = canyons(height, *args, **kwargs)
            height[river[3]] = height[river[2]] + 5.0
            return out
        with mock.patch.object(landform_field, "room_canyons", raising):
            height, _, _, solve = self.solve(rooms, prior_of)
        self.assertIn((river[2], river[3]), solve["flows"])
        self.assertLessEqual(height[river[3]], height[river[2]] + 1e-9)

    def test_the_flow_guarantee_covers_the_channel_only(self):
        from bake.land import story, water_rules
        from bake.land.room_heights import rising_flows
        rooms, prior_of, river = river_map(lambda x: 30 - 1.5 * x)
        bank, deck, marsh = "312", river[6], "212"
        rooms[river[-1]]["exits"] = [(d, t, f + ["FLOW"] if d == "north" else f) for d, t, f in rooms[river[-1]]["exits"]]
        rooms[deck].update(terrain="SHALLOW", name="Hastily Built Bridge over a River")
        height, neighbours, report, solve = self.solve(rooms, prior_of)
        self.assertNotIn((river[-1], bank), solve["flows"])
        self.assertNotIn((river[-1], bank), world_bake.channel_flows(rooms, list(rooms), self.settings()))
        self.assertEqual(report["rivers"]["flow_exits"], 12)
        self.assertEqual(len(solve["flows"]), 11)
        channel = [(up, down) for up, down in water_rules.channel_pairs(solve["flows"], rooms) if deck not in (up, down)]
        self.assertEqual({i for pair in channel for i in pair} & {deck, bank}, set())
        self.assertEqual(len(channel), 9)
        level = dict(height, **{bank: height[river[-1]] + 5.0})
        self.assertEqual(rising_flows(solve["flows"], rooms, level.get), [])
        self.assertEqual(len(rising_flows(solve["flows"] + [(river[-1], bank)], rooms, level.get)), 1)
        for up, down in channel:
            self.assertLessEqual(height[down], height[up] + 1e-9, "the channel rises from %s to %s" % (up, down))
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "heights_hand.json")
            with open(path, "w") as handle:
                json.dump({"statements": []}, handle)
            tale = story.story_begin(rooms, set(rooms), set(), path)
        tale["settle_floors"] = {deck}
        story.story_enforce(tale, rooms, height, neighbours, dict(solve, flows=solve["flows"] + [(river[-1], bank)]), {}, set(rooms), set())
        rows = {(u, l) for kind, u, l, _ in tale["guarantees"] if kind == "flow"}
        self.assertEqual(rows, set(channel))
        rooms[marsh].update(terrain="SHALLOW", name="Marsh")
        self.assertFalse(water_rules.water_room(rooms[marsh]))
        self.assertEqual(water_rules.channel_pairs([(river[0], marsh)], rooms), [(river[0], marsh)])
        self.assertEqual(water_rules.channel_pairs([(river[0], bank)], rooms), [])
        rooms[marsh]["terrain"] = "FIELD"
        self.assertEqual(water_rules.channel_pairs([(river[0], marsh)], rooms), [])

    def test_a_river_across_a_ridge_does_not_climb_it(self):
        # The heightmap rises 3 a cell to a ridge at x 6 and falls beyond: the river flows up it for six rooms.
        rooms, prior_of, river = river_map(lambda x: 20 + 3 * (6 - abs(x - 6)))
        height, _, report, _ = self.solve(rooms, prior_of)
        for up, down in zip(river, river[1:]):
            self.assertLessEqual(height[down], height[up] + 1e-9, "the river rises from %s to %s" % (up, down))
        self.assertEqual(report["rivers"]["rising_in_the_solve"], 0)
        self.assertEqual(report["rivers"]["flow_exits"], 11)
        self.assertGreater(report["rivers"]["rooms_made_level"], 3)
        # No fall of the river is steeper than a step a player walks.
        limit = self.settings()["step_max"]
        self.assertEqual(report["rivers"]["falls_over_their_limit"], 0, [height[i] for i in river])
        for up, down in zip(river, river[1:]):
            self.assertLessEqual(height[up] - height[down], limit + 0.01)
        # The banks went with the river: the water lies under every one of them, and none is left a cliff over it
        # (the heightmap's ridge stood 18 over the river's head).
        drop = self.settings()["water_drop"]
        for x, i in enumerate(river):
            for bank in (str(int(i) - 100), str(int(i) + 100)):
                self.assertGreater(height[bank], height[i], "the river stands over its bank at x %d" % x)
                self.assertLess(height[bank] - height[i], drop + limit, "the bank at x %d stands %.2f over its river" % (x, height[bank] - height[i]))

    def test_a_hand_lift_raises_its_room_and_the_walked_neighbours_follow(self):
        # heights.lifts (MAPEDIT.23): a listed bank room stands its lift over the solve, held in the clamps, so the
        # bank rooms walked to it take the step's excess (here they are held by the river beside them as well).
        rooms, prior_of, river = river_map(lambda x: 30 - 1.5 * x)
        plain, _, _, _ = self.solve(rooms, prior_of)
        settings = self.settings()
        settings["lifts"] = [{"room": "306", "lift": 5.0, "evidence": "a test"}]
        height, _, report, _ = world_bake.room_heights(rooms, settings, prior_of, set(rooms))
        self.assertAlmostEqual(height["306"] - plain["306"], 5.0, delta=0.05)
        self.assertEqual(report["hand_lifts"], [{"room": "306", "name": "Bank", "lift": 5.0, "height": round(height["306"], 2)}])
        for other in ("305", "307"):
            self.assertGreater(height[other], plain[other] + 0.5, "%s follows the lifted room" % other)
        # Nothing is lifted for a room the map has not.
        settings["lifts"] = [{"room": "999", "lift": 5.0}]
        _, _, report, _ = world_bake.room_heights(rooms, settings, prior_of, set(rooms))
        self.assertEqual(report["hand_lifts"][0]["skipped"], "not a room of the main body on level 0")

    def test_a_river_down_a_slope_is_left_falling(self):
        rooms, prior_of, river = river_map(lambda x: 30 - 1.5 * x)
        height, _, report, _ = self.solve(rooms, prior_of)
        self.assertEqual(report["rivers"]["rooms_made_level"], 0)
        self.assertEqual(report["rivers"]["moved_by_the_profile"]["over_0.05"], 0)
        for up, down in zip(river, river[1:]):
            self.assertLess(height[down], height[up])

    def test_the_runs_of_flow_exits_are_joined_across_an_unflagged_exit(self):
        # Nobody flagged the exits out of x 5 and x 6: two runs with one unflagged room between them. West of the gap
        # the heightmap is low, east of it high: without the join each run falls by itself and the river steps up.
        rooms, prior_of, river = river_map(lambda x: 10 if x < 6 else 22, flags_missing_at=(5, 6))
        height, _, report, _ = self.solve(rooms, prior_of)
        self.assertEqual([(join["kind"], join["rooms"]) for join in report["rivers"]["joined"]], [("gap", river[5:8])])
        self.assertEqual(report["rivers"]["exits"], report["rivers"]["flow_exits"] + 2)
        for up, down in zip(river, river[1:]):
            self.assertLessEqual(height[down], height[up] + 1e-9)

    def test_a_run_is_carried_on_along_a_single_line_of_water(self):
        # Only the three exits in the middle are flagged: the water above the run flows into it, the water below
        # it flows on, and the whole river falls although the heightmap rises all the way.
        rooms, prior_of, river = river_map(lambda x: 10 + 2 * x, flags_missing_at=(0, 1, 2, 3, 7, 8, 9, 10))
        height, _, report, _ = self.solve(rooms, prior_of)
        self.assertEqual(sorted((join["kind"], join["rooms"]) for join in report["rivers"]["joined"]),
                         [("above", river[:5]), ("below", river[7:])])
        self.assertEqual(report["rivers"]["flow_exits"], 3)
        self.assertEqual(report["rivers"]["rooms"], 12)
        for up, down in zip(river, river[1:]):
            self.assertLessEqual(height[down], height[up] + 1e-9)

    def test_a_ring_of_flow_exits_is_named_not_followed(self):
        order, ring = world_bake.flow_order([("1", "2"), ("2", "3"), ("3", "2"), ("3", "4")])
        self.assertEqual(order, ["1"])
        self.assertEqual(ring, ["2", "3", "4"])

    def test_fall_leads_down(self):
        # FALL on the north bank's exit east out of x 4, on level land: the room it leads to stands lower.
        rooms, prior_of, _ = river_map(lambda x: 20, fall=4)
        height, _, _, _ = self.solve(rooms, prior_of)
        self.assertLess(height["306"], height["305"] - 1.0)

    def test_the_pooled_profile_is_the_nearest_that_falls(self):
        # Pool adjacent violators on a chain: 5 3 6 4 1 -> the rise 3 to 6 pools its two rooms at 4.5.
        flows = [("1", "2"), ("2", "3"), ("3", "4"), ("4", "5")]
        profile, reaches = world_bake.river_profile(flows, {"1": 5.0, "2": 3.0, "3": 6.0, "4": 4.0, "5": 1.0})
        self.assertEqual([round(profile[i], 6) for i in "12345"], [5.0, 4.5, 4.5, 4.0, 1.0])
        self.assertEqual(sorted(len(reach) for reach in reaches), [1, 1, 1, 2])
        # and a rise that spoils more: 5 3 6 6 1 -> 5 5 5 5 1.
        profile, reaches = world_bake.river_profile(flows, {"1": 5.0, "2": 3.0, "3": 6.0, "4": 6.0, "5": 1.0})
        self.assertEqual([round(profile[i], 6) for i in "12345"], [5.0, 5.0, 5.0, 5.0, 1.0])


class RangeLook(unittest.TestCase):
    """A surface area's look "prior": "range" (bake.json, facts.areas.<name>): the heightmap's large shape for the
    rooms no fact names, its highest point near a top and its lowest near a valley, the heights stretched to its
    range, and the steps that cannot hold that given a climb's limit and listed."""

    def area_case(self, **look):
        size = 12
        rooms = {}
        at = lambda x, y: str(1000 + y * size + x)
        for y in range(size):
            for x in range(size):
                exits = [(direction, [at(x + dx, y + dy)], ["EXIT"])
                         for direction, (dx, dy) in world_bake.COMPASS_STEP.items() if 0 <= x + dx < size and 0 <= y + dy < size]
                name = "Mountain Summit" if (x, y) == (6, 6) else "Deep Valley" if (x, y) == (3, 6) else "Slope"
                rooms[at(x, y)] = {"name": name, "server": "", "terrain": "FIELD", "x": x, "y": y, "z": 0, "area": "",
                                   "exits": exits, "desc": ""}
        settings = {"prior_weight": 0.12, "step_max": 2.4, "rough_step_max": 4.6, "climb_max": 6.9, "terrain_lift": {},
                    "water_below": 0.6, "water_drop": 8.0}
        # A heightmap of fins: a spike of 70 one cell east of the summit's room, a pit of 0 one cell west of the
        # valley's, and a plain at 20 with a ripple from cell to cell.
        spikes = {(7, 6): 70.0, (2, 6): 0.0}
        prior_of = lambda x, y: spikes.get((x, y), 20.0 + (3.0 if (x + y) % 2 else -3.0))
        mask = {at(x, y) for x in range(1, size - 1) for y in range(1, size - 1)}
        fact = lambda fact_id, kind, a: {"id": fact_id, "kind": kind, "a": a, "b": None, "value": 0.5, "sigma": 1.5,
                                         "source": "room_desc", "rank": world_bake.SOURCE_RANK["room_desc"]}
        area = {"name": "made-up", "kind": "surface", "draft": True, "title": "", "mask": mask, "border": set(),
                "facts": [fact("rd:peak:1", "peak", at(6, 6)), fact("rd:valley:1", "valley", at(3, 6))], "pins": {}, "veto": set(),
                "settings": dict(world_bake.LAYER_DEFAULTS, **look)}
        layer = {"areas": [area], "surface": [area], "absent": set(), "key_of": {i: "mume:" + i for i in rooms}, "report": {}}
        height, _, _, solve = world_bake.room_heights(rooms, settings, prior_of, set(rooms), frozenset(), layer)
        return height, solve["areas"]["made-up"], at, mask, rooms

    def test_the_range_look_reaches_for_the_heightmaps_highs_and_lows(self):
        plain, plain_report, at, mask, rooms = self.area_case()
        height, report, _, _, _ = self.area_case(prior="range")
        summit, valley = at(6, 6), at(3, 6)
        # As everywhere, the summit stands on the ripple under its own cell; with the range it goes for the spike
        # beside it, and the valley for the pit.
        self.assertLess(plain[summit], 30.0)
        self.assertGreater(height[summit], plain[summit] + 8.0)
        self.assertLess(height[valley], plain[valley] - 2.0)
        self.assertEqual(report["range"]["tied_to_the_heightmaps_highest_near"], 1)
        self.assertEqual(report["range"]["tied_to_its_lowest_near"], 1)
        self.assertEqual(plain_report["range"]["tied_to_the_heightmaps_highest_near"], 0)
        # The steps that could not hold it are climbs, listed, and none is over a climb's limit.
        self.assertGreater(report["climbs"]["given"], 0)
        self.assertEqual(report["climbs"]["ended_over_the_walk_limit"], len(report["climbs"]["exits"]))
        self.assertTrue(all(2.4 < row["step"] <= 6.9 + 1e-6 for row in report["climbs"]["exits"]), report["climbs"]["exits"][:3])
        self.assertEqual(plain_report["climbs"]["given"], 0)
        self.assertEqual([o for o in report["steps"]["over_limit"] if not any(o["held"])], [])
        worst = 0.0
        for i in mask:
            for _, targets, _ in rooms[i]["exits"]:
                worst = max(worst, abs(height[targets[0]] - height[i]))
        self.assertLessEqual(worst, 6.9 + 1e-6)
        # Nothing outside the area moves, in either look.
        self.assertTrue(all(repr(height[i]) == repr(plain[i]) for i in rooms if i not in mask))

    def test_the_default_look_is_the_heightmap_under_the_room(self):
        self.assertIsNone(world_bake.LAYER_DEFAULTS["prior"])
        with open(os.path.join(ROOT, "tests/fixtures/bake_recipe.json"), encoding="utf-8") as handle:
            section = json.load(handle)["facts"]
        self.assertIsNone(section["prior"])
        # An area names its own look; the merge keeps every default it leaves out.
        merged = world_bake.layer_settings({"facts": section}, "relief-area")
        self.assertEqual((merged["prior"], merged["scarp_least"]), ("relief", 16.0))
        self.assertIsNone(world_bake.layer_settings({"facts": section}, "no-such-area")["prior"])
        self.assertIsNone(world_bake.layer_settings({"facts": section}, "no-such-area")["prior"])
        self.assertEqual(world_bake.layer_settings({"facts": section}, "no-such-area")["scarp_least"], 0.0)
        self.assertEqual(world_bake.layer_settings({"facts": section}, "relief-area")["prior"], "relief")


class ReliefLook(unittest.TestCase):
    """A surface area's look "prior": "relief" (docs/current/map-knowledge.md, "The relief reading"): the relief reading's heights held
    for its rooms and its ring, its climbs standing, the rooms it left out solved between them, the channel's order
    kept, its summits raised on the land in the heightmap's own shape; and nothing of it without the option."""

    SIZE = 12

    def at(self, x, y):
        return str(1000 + y * self.SIZE + x)

    def case(self, prior="relief", heights=None, ring=None, climbs=(), flow_row=None):
        size = self.SIZE
        rooms = {}
        for y in range(size):
            for x in range(size):
                exits = []
                for direction, (dx, dy) in world_bake.COMPASS_STEP.items():
                    if 0 <= x + dx < size and 0 <= y + dy < size:
                        flags = ["EXIT"] + (["FLOW"] if flow_row is not None and y == flow_row and direction == "east" and 2 <= x < 9 else [])
                        exits.append((direction, [self.at(x + dx, y + dy)], flags))
                water = flow_row is not None and y == flow_row and 2 <= x <= 9
                rooms[self.at(x, y)] = {"name": "River" if water else "Slope", "server": "", "terrain": "WATER" if water else "FIELD",
                                        "x": x, "y": y, "z": 0, "area": "", "exits": exits, "desc": ""}
        settings = {"prior_weight": 0.12, "step_max": 2.4, "rough_step_max": 4.6, "climb_max": 6.9, "terrain_lift": {},
                    "water_below": 0.6, "water_drop": 8.0}
        prior_of = lambda x, y: 20.0
        mask = {self.at(x, y) for x in range(2, size - 2) for y in range(2, size - 2)}
        if heights is None:
            # The reading stood every room of the mask but one (a cave on the land), a terrace 13 over the rest
            # across one exit it lists as a climb.
            heights = {i: (43.0 if rooms[i]["x"] >= 6 else 30.0) for i in mask if i != self.at(3, 3)}
            climbs = {frozenset((self.at(5, y), self.at(6, y))) for y in range(2, size - 2)}
        relief = {"heights": dict(heights), "ring": dict(ring or {}), "climbs": set(climbs), "cues": [], "file": "made-up.json",
                  "sha1": "0", "schema": 2}
        area = {"name": "made-up", "kind": "surface", "draft": True, "title": "", "mask": mask, "border": set(), "facts": [],
                "pins": {}, "veto": set(), "settings": dict(world_bake.LAYER_DEFAULTS, prior=prior), "relief": relief}
        layer = {"areas": [area], "surface": [area], "absent": set(), "key_of": {i: "mume:" + i for i in rooms}, "report": {}}
        height, _, _, solve = world_bake.room_heights(rooms, settings, prior_of, set(rooms), frozenset(), layer)
        return height, solve["areas"]["made-up"], mask, rooms, relief

    def test_the_readings_rooms_stand_where_it_stood_them(self):
        height, report, mask, rooms, relief = self.case()
        for i, value in relief["heights"].items():
            self.assertEqual(height[i], value)
        # its climb stands: 13 over a walked step's limit, and listed by the reading, so it is no drift
        self.assertEqual(height[self.at(6, 5)] - height[self.at(5, 5)], 13.0)
        self.assertEqual(report["relief"]["steps_over_the_limit_not_listed_as_climbs"]["count"], 0)
        self.assertEqual(report["relief"]["rooms_held"], len(relief["heights"]))
        self.assertEqual(report["height_src_counts"]["relief"], len(relief["heights"]))
        # the room it left out is the bake's to solve, between its neighbours, within a walked step of them
        left = self.at(3, 3)
        self.assertEqual(report["relief"]["rooms_left_to_this_solve"], 1)
        self.assertLessEqual(abs(height[left] - 30.0), 2.4 + 1e-6)
        self.assertNotEqual(report["height_src"]["mume:" + left][1], "relief")
        # nothing outside the mask moves
        plain, _, _, _, _ = self.case(prior=None)
        self.assertTrue(all(repr(height[i]) == repr(plain[i]) for i in rooms if i not in mask))

    def test_a_step_the_reading_does_not_list_is_counted_as_drift(self):
        _, report, _, _, _ = self.case()
        height, again, mask, rooms, _ = self.case(heights={self.at(x, y): (43.0 if x >= 6 else 30.0)
                                                           for x in range(2, 10) for y in range(2, 10)})
        self.assertEqual(report["relief"]["steps_over_the_limit_not_listed_as_climbs"]["count"], 0)
        self.assertEqual(again["relief"]["steps_over_the_limit_not_listed_as_climbs"]["count"], 8)
        self.assertEqual(height[self.at(6, 5)] - height[self.at(5, 5)], 13.0)             # still held: the reading owns it
        # round 4: the drift says what the steps are, by the two rooms' terrain (water, road, other)
        by_what = again["relief"]["steps_over_the_limit_not_listed_as_climbs"]["by_what"]
        self.assertEqual(sum(by_what.values()), 8)
        self.assertTrue(set(by_what) <= {"water", "road", "other"})
        self.assertTrue(all("what" in row for row in again["relief"]["steps_over_the_limit_not_listed_as_climbs"]["exits"]))

    def test_the_ring_outside_the_mask_is_the_areas_too(self):
        ring = {self.at(1, 5): 26.0, self.at(0, 5): 23.0}
        height, report, mask, rooms, _ = self.case(ring=ring)
        self.assertEqual(height[self.at(1, 5)], 26.0)
        self.assertEqual(height[self.at(0, 5)], 23.0)
        self.assertEqual(report["relief"]["ring_rooms_held"], 2)
        plain, _, _, _, _ = self.case(prior=None, ring=ring)
        moved = [i for i in rooms if i not in mask and repr(height[i]) != repr(plain[i])]
        self.assertEqual(sorted(moved), sorted(ring))

    def test_without_the_option_the_reading_is_not_read(self):
        with_reading, report, _, rooms, _ = self.case(prior=None)
        self.assertNotIn("relief", report)
        heights = {self.at(4, 4): 99.0}
        other, _, _, _, _ = self.case(prior=None, heights=heights)
        self.assertTrue(all(repr(with_reading[i]) == repr(other[i]) for i in rooms))

    def test_the_channel_keeps_its_order(self):
        # A river along y 5, flowing east. The reading stood it falling, but for one room it stood 3 over the room
        # upstream of it: the bake lets that room down and names it.
        river = {self.at(x, 5): 30.0 - 0.5 * x for x in range(2, 10)}
        heights = {self.at(x, y): 34.0 for x in range(2, 10) for y in range(2, 10)}
        heights.update(river)
        heights[self.at(6, 5)] += 3.5
        height, report, _, _, _ = self.case(heights=heights, flow_row=5)
        for x in range(2, 9):
            self.assertLessEqual(height[self.at(x + 1, 5)], height[self.at(x, 5)] + 1e-9, x)
        channel = report["relief"]["channel"]
        self.assertEqual(channel["let_down_to_the_room_upstream"], 1)
        self.assertEqual(channel["rooms"][0]["room"], "mume:" + self.at(6, 5))
        self.assertEqual(channel["rooms"][0]["stood_by"], "the reading")
        # a reading that falls the way the bake's channel does has nothing let down
        _, clean, _, _, _ = self.case(heights=dict(heights, **{self.at(6, 5): river[self.at(6, 5)]}), flow_row=5)
        self.assertEqual(clean["relief"]["channel"]["let_down_to_the_room_upstream"], 0)

    def test_the_channel_is_the_solves_own(self):
        rooms, prior_of, river = river_map(lambda x: 30.0 - x, flags_missing_at=(4, 5))
        with open(os.path.join(ROOT, "tests/fixtures/bake_recipe.json"), encoding="utf-8") as handle:
            settings = json.load(handle)["heights"]
        _, _, _, solve = world_bake.room_heights(rooms, settings, prior_of, set(rooms))
        self.assertEqual(world_bake.channel_flows(rooms, [i for i in rooms], settings), solve["flows"])
        self.assertIn((river[4], river[5]), solve["flows"])               # the unflagged gap is joined

    def test_a_stale_reading_is_refused(self):
        data = {"area": "made-up", "rooms": {"mume:1": {"height": 5.0, "at": [3, 3], "name": "Hills", "terrain": "HILLS"}},
                "ring": [{"room": "mume:2", "height": 4.0, "at": [5, 3], "name": "Field"}], "climbs": [{"upper": "mume:1", "lower": "mume:2"}],
                "cues": [{"at": [3, 4], "height": 9.0, "kind": "high", "room": "mume:1"}]}
        ids = {"mume:1": "1", "mume:2": "2"}
        rooms = {"1": {"x": 3, "y": 3, "name": "Hills", "terrain": "HILLS"}, "2": {"x": 5, "y": 3, "name": "Field", "terrain": "FIELD"}}
        got = world_bake.load_relief("made-up", ids, rooms, data=data)
        self.assertEqual(got["heights"], {"1": 5.0})
        self.assertEqual(got["ring"], {"2": 4.0})
        self.assertEqual(got["climbs"], {frozenset(("1", "2"))})
        self.assertEqual(got["cues"][0]["at"], (3, 4))
        for name, known in (("another", ids), ("made-up", {"mume:1": "1"})):
            with self.assertRaises(SystemExit):
                world_bake.load_relief(name, known, rooms, data=data)
        with self.assertRaises(SystemExit):
            world_bake.load_relief("made-up", ids, rooms, data={})

    def test_a_reading_of_a_room_this_map_stands_elsewhere_or_names_otherwise_is_refused(self):
        from bake.land import knowledge
        data = {"area": "made-up", "rooms": {"mume:1": {"height": 5.0, "at": [3, 3], "name": "Hills", "terrain": "HILLS"}},
                "ring": [{"room": "mume:2", "height": 4.0, "at": [5, 3], "name": "Field"}], "climbs": [], "cues": []}
        here = {"mume:1": {"x": 3, "y": 3, "name": "Hills", "terrain": "HILLS"}, "mume:2": {"x": 5, "y": 3, "name": "Field"}}
        self.assertEqual(knowledge.relief_problem(data, "r", "made-up", here), "")
        placed = dict(here, **{"mume:1": dict(here["mume:1"], x=9, mmapper=(3, 3, 0))})
        self.assertEqual(knowledge.relief_problem(data, "r", "made-up", placed), "")
        for key, change in (("mume:1", {"x": 4}), ("mume:1", {"y": 2}), ("mume:1", {"name": "Dales"}),
                            ("mume:1", {"terrain": "MOUNTAINS"}), ("mume:2", {"x": 6}), ("mume:2", {"name": "Moor"})):
            moved = dict(here, **{key: dict(here[key], **change)})
            self.assertIn("where this map has them not", knowledge.relief_problem(data, "r", "made-up", moved), (key, change))
        self.assertIn("where this map has them not", knowledge.relief_problem(
            dict(data, rooms={"mume:1": dict(data["rooms"]["mume:1"], at=None)}), "r", "made-up", here))

    def summit_case(self, cue, hard=(), soft=None, region=None):
        # 40 x 40 cells at 2 texels: a flat land at 10; the heightmap has a ridge running north-south 3 cells east
        # of the cue's cell, 30 over a plain of 10.
        texels, cells = 2, 40
        width = rows = cells * texels
        box = {"west": 0, "north": cells - 1}
        prior = [10.0 + 30.0 * max(0.0, 1.0 - abs((index % width) - 46.5) / 3.0) for index in range(width * rows)]
        surface = [10.0] * (width * rows)
        region = set(range(width * rows)) if region is None else region
        options = dict(world_bake.LAYER_DEFAULTS)
        report = world_bake.raise_summits(surface, prior, set(hard), soft or {}, region, [cue], box, width, rows, texels, options)
        return surface, report, width

    def test_a_summit_is_raised_in_the_heightmaps_own_shape(self):
        cue = {"at": (20, 20), "height": 40.0, "kind": "summit", "room": None}
        surface, report, width = self.summit_case(cue)
        self.assertEqual(report["points"], 1)
        self.assertEqual(report["by_the_heightmaps_shape"], 1)
        own = [(19 * 2 + dj) * width + 20 * 2 + di for dj in (0, 1) for di in (0, 1)]         # the cue's cell: row 39 - 20
        self.assertAlmostEqual(max(surface[i] for i in own), 40.0, delta=1.5)
        self.assertAlmostEqual(report["largest_rise"], 30.0, delta=0.01)
        # the heightmap's ridge runs north-south, so the summit is a ridge too: two cells north it still stands
        # high, two cells east it has fallen away -- no round bell
        north = surface[(19 - 2) * 2 * width + 40]
        east = surface[19 * 2 * width + 40 + 4]
        self.assertGreater(north, east + 5.0)
        # nothing beyond the reach, and nothing under 10
        self.assertEqual(surface[19 * 2 * width + 40 + 9], 10.0)
        self.assertEqual(min(surface), 10.0)

    def test_a_summit_never_moves_a_room_and_stays_in_the_region(self):
        cue = {"at": (20, 20), "height": 40.0, "kind": "summit", "room": None}
        width = 80
        room = {19 * 2 * width + 42 + di + dj * width for di in (0, 1) for dj in (0, 1)}          # the cell east of the cue's
        beside = {19 * 2 * width + 44: 0.5}
        region = {index for index in range(80 * 80) if index % width < 46}
        surface, report, _ = self.summit_case(cue, hard=room, soft=beside, region=region)
        self.assertTrue(all(surface[index] == 10.0 for index in room))
        self.assertTrue(all(surface[index] == 10.0 for index in range(80 * 80) if index not in region))
        free, _, _ = self.summit_case(cue)
        self.assertAlmostEqual(surface[19 * 2 * width + 44] - 10.0, 0.5 * (free[19 * 2 * width + 44] - 10.0), delta=1e-6)

    def test_a_rise_and_a_cut_have_their_most(self):
        high, report, _ = self.summit_case({"at": (20, 20), "height": 500.0, "kind": "high", "room": None})
        self.assertLessEqual(max(high), 10.0 + world_bake.LAYER_DEFAULTS["summit_most"] + 1e-6)
        low, report, _ = self.summit_case({"at": (20, 20), "height": -500.0, "kind": "low", "room": None})
        self.assertGreaterEqual(min(low), 10.0 - world_bake.LAYER_DEFAULTS["hollow_most"] - 1e-6)
        self.assertLess(min(low), 10.0)
        same, report, _ = self.summit_case({"at": (20, 20), "height": 10.2, "kind": "high", "room": None})
        self.assertEqual(report["nothing_to_add"], 1)
        self.assertEqual(max(same), 10.0)


class ReliefLand(unittest.TestCase):
    """Round 3 (docs/current/map-knowledge.md, "The relief reading"): the land of a relief area is the heightmap's shape in the reading's frame,
    with the summits sited where there is room for a mountain and joined into ridges."""

    TEXELS, CELLS = 2, 60

    def case(self, cues=(), rooms=None, frame=(30.0, 90.0), options=None, water=()):
        texels, cells = self.TEXELS, self.CELLS
        width = rows = cells * texels
        box = {"west": 0, "north": cells - 1}
        # The old land: a plain at 20. The heightmap: the plain with fins running north-south every 6 cells, 40 high.
        old = [20.0] * (width * rows)
        prior = [20.0 + 40.0 * max(0.0, 1.0 - abs(((index % width) / texels) % 6.0 - 3.0) / 2.0) for index in range(width * rows)]
        # The rooms: a trail along y 30, x 20..40, standing at 30 (the reading lifted it 10 over the old land).
        rooms = rooms if rooms is not None else {(x, 30): 30.0 for x in range(20, 41)}
        fixed = {}
        for (x, y), level in rooms.items():
            for index in world_bake.cell_texels_of(x, y, box, texels, width):
                fixed[index] = level
        made = dict(world_bake.LAYER_DEFAULTS)
        made.update(options or {})
        rows_of_frame = [(x, y, frame[0], frame[1]) for (x, y) in rooms]
        surface, region, change, report = world_bake.relief_land(old, prior, fixed, set(fixed), width, rows, texels, made, rows_of_frame,
                                                                 list(cues), box, set(water))
        return {"surface": surface, "old": old, "prior": prior, "fixed": fixed, "region": set(region), "report": report, "width": width,
                "rows": rows, "box": box}

    def at(self, got, x, y):
        return [got["surface"][index] for index in world_bake.cell_texels_of(x, y, got["box"], self.TEXELS, got["width"])]

    def test_the_helpers(self):
        grid = [0.0] * 25
        grid[12] = 5.0
        self.assertEqual(world_bake.window_extreme(grid, 5, 5, 1, max)[6], 5.0)
        self.assertEqual(world_bake.window_extreme(grid, 5, 5, 1, max)[0], 0.0)
        self.assertEqual(world_bake.window_extreme([3.0] * 25, 5, 5, 2, min), [3.0] * 25)
        # numpy's window_extreme gives window_extreme_py()'s values exactly (B7), at every radius and shape
        import random
        from bake.shared.grid import window_extreme_py
        chance = random.Random(5)
        for wide, deep, radius in ((1, 1, 0), (7, 3, 1), (3, 9, 4), (13, 11, 2), (20, 6, 25)):
            values = [chance.uniform(-50, 300) for _ in range(wide * deep)]
            for pick in (min, max):
                self.assertEqual(world_bake.window_extreme(values, wide, deep, radius, pick),
                                 window_extreme_py(values, wide, deep, radius, pick))
        blurred = world_bake.gauss_blur(grid, 5, 5, 1.0)
        self.assertTrue(4.5 < sum(blurred) <= 5.0 + 1e-9)          # the edges are held, so a little runs off them
        self.assertGreater(blurred[12], blurred[11])
        self.assertTrue(all(abs(value - 2.0) < 1e-9 for value in world_bake.gauss_blur([2.0] * 25, 5, 5, 1.0)))
        far = world_bake.chamfer({0}, 5, 5)
        self.assertEqual(far[0], 0.0)
        self.assertAlmostEqual(far[4], 4.0)
        self.assertAlmostEqual(far[24], 4 * 4 / 3.0)               # the diagonal, 4 steps of 4 thirds
        self.assertEqual(world_bake.smooth_step(-1.0), 0.0)
        self.assertEqual(world_bake.smooth_step(2.0), 1.0)

    def test_rooms_never_move_and_nothing_moves_beyond_the_region(self):
        got = self.case()
        for index, level in got["fixed"].items():
            self.assertEqual(got["surface"][index], level)
        outside = [index for index in range(len(got["old"])) if index not in got["region"]]
        self.assertTrue(outside)
        self.assertTrue(all(got["surface"][index] == got["old"][index] for index in outside))
        # and the land meets the old land at the region's rim without a wall: no texel of the outermost ring stands
        # more than a little off the old land
        width = got["width"]
        rim = [index for index in got["region"] if any(n not in got["region"] for n in (index - 1, index + 1, index - width, index + width))]
        self.assertLess(max(abs(got["surface"][index] - got["old"][index]) for index in rim), 2.5)

    def test_the_heightmaps_fins_stand_in_the_readings_frame(self):
        got = self.case()
        # four cells north of the trail: a fin's crest (x 27, the heightmap's high) stands near the reading's summit
        # level, the trough between two fins (x 30) near its floor -- the heightmap's own heights there are 60 and 20
        crest, trough = max(self.at(got, 27, 34)), min(self.at(got, 30, 34))
        self.assertGreater(crest, 75.0)
        self.assertLess(trough, 45.0)
        self.assertGreater(crest - trough, 35.0)
        # beside the rooms the land is the rooms' own: one texel off the trail it stands within a face of it
        beside = got["surface"][(got["box"]["north"] - 30) * self.TEXELS * got["width"] - got["width"] + 30 * self.TEXELS]
        self.assertLess(abs(beside - 30.0), 12.0)
        self.assertEqual(got["report"]["tops_over_16_above_the_ring_a_cell_out"], 0)

    def test_a_summit_is_sited_where_there_is_room_and_reaches_its_height(self):
        cue = {"at": (30, 31), "height": 70.0, "kind": "high", "room": (30, 30, 30.0)}       # "a peak towers to the north"
        got = self.case([cue], frame=(30.0, 60.0))
        cues = got["report"]["cues"]
        self.assertEqual((cues["sited"], cues["crag_only"]), (1, 0))
        site = got["report"]["summits"][0]
        self.assertGreaterEqual(site["at"][1] - 30, 2)                 # no longer one cell from the room
        self.assertLessEqual(abs(site["at"][0] - 30), 6)
        top = max(self.at(got, *site["at"]))
        self.assertAlmostEqual(top, site["height"], delta=4.0)
        self.assertGreater(site["height"], 30.0 + made_defaults("summit_rise_least") - 1e-6)
        self.assertEqual(got["report"]["tops_over_16_above_the_ring_a_cell_out"], 0)        # no spire
        self.assertEqual(got["report"]["high_cues_towering"]["under_0.25"], 0)              # and it towers
        plain = self.case(frame=(30.0, 60.0))
        self.assertGreater(top, max(self.at(plain, *site["at"])) + 5.0)

    def test_two_summits_near_each_other_are_one_ridge(self):
        cues = [{"at": (26, 31), "height": 70.0, "kind": "high", "room": (26, 30, 30.0)},
                {"at": (34, 31), "height": 70.0, "kind": "high", "room": (34, 30, 30.0)}]
        got = self.case(cues, frame=(30.0, 60.0), options={"ridge_join": 12.0})
        self.assertEqual(got["report"]["cues"]["sited"], 2)
        self.assertEqual(got["report"]["cues"]["ridges"], 1)
        a, b = (site["at"] for site in got["report"]["summits"])
        middle = (round((a[0] + b[0]) / 2), round((a[1] + b[1]) / 2))
        apart = self.case(cues, frame=(30.0, 60.0), options={"ridge_join": 0.0})
        self.assertEqual(apart["report"]["cues"]["ridges"], 0)
        self.assertGreater(max(self.at(got, *middle)), max(self.at(apart, *middle)) + 3.0)   # the crest between them
        # no crest over water
        wet = self.case(cues, frame=(30.0, 60.0), options={"ridge_join": 12.0}, water={middle})
        self.assertEqual((wet["report"]["cues"]["ridges"], wet["report"]["cues"]["ridges_dropped"]), (0, 1))

    def test_a_summit_with_no_room_for_a_mountain_lays_nothing(self):
        # a field of rooms, every second row and column free: only one-cell gaps
        rooms = {(x, y): 30.0 for x in range(20, 41) for y in range(22, 39) if x % 2 == 0 or y % 2 == 0}
        cue = {"at": (31, 31), "height": 70.0, "kind": "high", "room": (30, 30, 30.0)}
        got = self.case([cue], rooms=rooms)
        self.assertEqual(got["report"]["cues"]["sited"], 0)
        self.assertEqual(got["report"]["cues"]["crag_only"], 1)
        rooms[(32, 32)] = 45.0                                         # a room that way stands 15 higher: the rooms say it
        got = self.case([cue], rooms=rooms)
        self.assertEqual(got["report"]["cues"]["said_by_the_rooms"], 1)

    def test_a_low_point_cuts_a_hollow(self):
        cue = {"at": (30, 29), "height": 12.0, "kind": "low", "room": (30, 30, 30.0)}
        got = self.case([cue], frame=(30.0, 60.0))
        self.assertEqual(got["report"]["cues"]["hollows"], 1)
        plain = self.case(frame=(30.0, 60.0))
        lower = [a - b for a, b in zip(plain["surface"], got["surface"])]
        self.assertGreater(max(lower), 5.0)
        self.assertLessEqual(max(lower), world_bake.LAYER_DEFAULTS["hollow_most"] + 1e-6)
        self.assertGreaterEqual(min(lower), -1e-9)

    def test_a_scarp_stands_in_the_empty_cell_at_the_end_of_a_row(self):
        # Round 8: a lower row along y 30 at 30, an upper row along y 31 at 80 that ends at x 27. The cell past its end,
        # (28, 31), has the upper row west of it and the lower row south of it.
        rooms = {(x, 30): 30.0 for x in range(20, 31)}
        rooms.update({(x, 31): 80.0 for x in range(20, 28)})
        plain = self.case(rooms=rooms)
        unset = self.case(rooms=rooms, options={"scarp_least": 0.0})
        self.assertEqual(plain["surface"], unset["surface"])            # 0 is the default, and the same land
        self.assertNotIn("scarps", plain["report"])                     # and the same report: no new key unasked
        got = self.case(rooms=rooms, options={"scarp_least": 16.0})
        for index, level in got["fixed"].items():                       # no room moves
            self.assertEqual(got["surface"][index], level)
        end = self.at(got, 28, 31)
        # the upper level runs on beside the upper row, the lower beside the lower row: the land's own drape between
        self.assertGreater(max(end), 75.0)
        self.assertLess(min(end), 35.0)
        before = self.at(plain, 28, 31)
        self.assertLess(max(before), 70.0)                              # it was the membrane: mid-height all over
        self.assertGreater(min(before), 40.0)
        scarps = got["report"]["scarps"]
        self.assertEqual((scarps["least"], scarps["power"], scarps["tallest"]), (16.0, 4.0, 50.0))
        self.assertGreaterEqual(scarps["cells"], 1)
        self.assertEqual(scarps["texels"], scarps["cells"] * self.TEXELS * self.TEXELS)
        # nothing changes further than one cell from a room
        width, texels = got["width"], self.TEXELS
        room_cells = set(rooms)
        for index, (a, b) in enumerate(zip(plain["surface"], got["surface"])):
            if a != b:
                x, y = (index % width) // texels, got["box"]["north"] - (index // width) // texels
                self.assertTrue(any((x + dx, y + dy) in room_cells for dx in (-1, 0, 1) for dy in (-1, 0, 1)), (x, y))
        # rooms within a slope of each other get none
        flat = self.case(rooms={(x, y): 30.0 + 5.0 * (y - 30) for x in range(20, 31) for y in (30, 32)}, options={"scarp_least": 16.0})
        self.assertEqual(flat["report"]["scarps"]["texels"], 0)

    def test_the_reading_carries_its_frame_and_the_rooms_read_with_it(self):
        import tempfile
        data = {"area": "made-up", "with": ["hills"],
                "rooms": {"mume:1": {"height": 5.0, "zone": {"floor": 4.0, "summit": 30.0}, "at": [1, 0], "name": "a", "terrain": "HILLS"},
                          "mume:3": {"height": 7.0, "area": "hills", "zone": {"floor": 6.0, "summit": 20.0}, "at": [3, 0], "name": "c",
                                     "terrain": "HILLS"}},
                "ring": [{"room": "mume:2", "height": 4.0, "at": [2, 0], "name": "b"}], "climbs": [],
                "cues": [{"at": [3, 4], "height": 9.0, "kind": "high", "room": "mume:1"}]}
        ids = {"mume:1": "1", "mume:2": "2", "mume:3": "3"}
        rooms = {str(i): {"x": i, "y": 0, "name": "abc"[i - 1], "terrain": "HILLS"} for i in (1, 2, 3)}
        got = world_bake.load_relief("made-up", ids, rooms, ["hills"], data=data)
        for also in ((), ["hills", "dales"]):
            with self.assertRaises(SystemExit):
                world_bake.load_relief("made-up", ids, rooms, also, data=data)
        self.assertEqual(got["heights"], {"1": 5.0})                    # the area's own rooms
        self.assertEqual(got["ring"], {"2": 4.0, "3": 7.0})             # held outside its mask: the ring, and the hills' room
        self.assertEqual(got["with"], {"3": "hills"})
        self.assertEqual(got["frame"], {"1": (4.0, 30.0), "3": (6.0, 20.0)})
        self.assertEqual(got["cues"][0]["room_id"], "1")

    # --- Round 4: "as steep as the range" (the fins, the weight beside rooms, no needles).

    def gentle(self, **more):
        """The case with a heightmap that is a smooth saddle: a broad swell 30 high every 16 cells, and on it the
        same fins 6 high instead of 40."""
        texels, cells = self.TEXELS, self.CELLS
        width = rows = cells * texels
        box = {"west": 0, "north": cells - 1}
        old = [20.0] * (width * rows)
        prior = more.pop("prior", None) or [
            20.0 + 15.0 * (1.0 + math.sin(2.0 * math.pi * (index % width) / texels / 16.0))
            + 6.0 * max(0.0, 1.0 - abs(((index % width) / texels) % 6.0 - 3.0) / 2.0) for index in range(width * rows)]
        rooms = {(x, 30): 30.0 for x in range(20, 41)}
        fixed = {}
        for (x, y), level in rooms.items():
            for index in world_bake.cell_texels_of(x, y, box, texels, width):
                fixed[index] = level
        made = dict(world_bake.LAYER_DEFAULTS)
        made.update(more.pop("options", {}))
        frame = more.pop("frame", (30.0, 90.0))
        surface, region, _, report = world_bake.relief_land(old, prior, fixed, set(fixed), width, rows, texels, made,
                                                            [(x, y, frame[0], frame[1]) for (x, y) in rooms], [], box, set(more.pop("water", ())))
        return {"surface": surface, "fixed": fixed, "region": set(region), "report": report, "width": width, "box": box, "prior": prior}

    def test_a_smooth_saddle_gets_fins_where_the_reading_says_mountains(self):
        plain = self.gentle(options={"fin_gain": 0.0})
        finned = self.gentle(options={"fin_gain": 8.0})                       # the swell's small fins need more than the default's 3.5
        before = plain["report"]["slope_per_cell_in_the_mountains"]["two_cells_from_rooms"]
        after = finned["report"]["slope_per_cell_in_the_mountains"]["two_cells_from_rooms"]
        self.assertGreater(before["texels"], 100)
        self.assertGreater(after["p50"], before["p50"] * 1.3)                 # steeper between and beyond the rooms
        self.assertGreater(finned["report"]["fins"]["texels"], 100)
        self.assertEqual(plain["report"]["fins"]["texels"], 0)
        for index, level in finned["fixed"].items():                           # and no room moved
            self.assertEqual(finned["surface"][index], level)
        self.assertEqual(finned["report"]["tops_over_16_above_the_ring_a_cell_out"], 0)
        # no fin lifts the land over the zone's top (the reading's highest summit level, 90 here, or what the
        # frame's own land reaches)
        self.assertLessEqual(max(finned["surface"][i] for i in finned["region"]), max(90.0, max(plain["surface"][i] for i in plain["region"])) + 1e-6)

    def test_no_fins_where_the_reading_says_hills_or_the_heightmap_is_rough_already(self):
        # a band of 15 between floor and summit is no mountain: the land is the same with and without the fins
        low = self.gentle(frame=(30.0, 45.0))
        low_plain = self.gentle(frame=(30.0, 45.0), options={"fin_gain": 0.0})
        # (within two cells of the rooms: further out, where no room is near, the frame is the heightmap's own)
        beside = [index for x in range(22, 39) for y in range(28, 33) for index in world_bake.cell_texels_of(x, y, low["box"], self.TEXELS, low["width"])]
        self.assertTrue(all(abs(low["surface"][i] - low_plain["surface"][i]) < 1e-9 for i in beside))
        high = self.gentle(options={"fin_gain": 8.0})
        high_plain = self.gentle(options={"fin_gain": 0.0})
        self.assertTrue(any(abs(high["surface"][i] - high_plain["surface"][i]) > 1.0 for i in beside))
        # the heightmap as rough as the range already (a spread of fin_std or more), the reading's band carrying
        # its fins in full: nothing is added
        rough = self.case(options={"fin_std": 1.0})
        rough_plain = self.case(options={"fin_gain": 0.0})
        self.assertEqual(rough["report"]["fins"]["texels"], 0)
        self.assertEqual(rough["surface"], rough_plain["surface"])

    def test_no_fin_stands_on_water(self):
        wet = {(x, y) for x in range(24, 37) for y in range(36, 40)}
        finned = self.gentle(water=wet, options={"fin_gain": 8.0})
        plain = self.gentle(water=wet, options={"fin_gain": 0.0})
        dry = self.gentle(options={"fin_gain": 8.0})
        inner = [index for x in range(26, 35) for y in (37, 38) for index in world_bake.cell_texels_of(x, y, finned["box"], self.TEXELS, finned["width"])]
        self.assertTrue(all(abs(finned["surface"][i] - plain["surface"][i]) < 1e-9 for i in inner))
        self.assertTrue(any(abs(dry["surface"][i] - plain["surface"][i]) > 1.0 for i in inner))

    def test_a_needle_is_cut_down_to_a_ridge(self):
        # one cell of the heightmap standing far over everything round it, six cells north of the trail
        texels, width = self.TEXELS, self.CELLS * self.TEXELS
        prior = [20.0] * (width * width)
        box = {"west": 0, "north": self.CELLS - 1}
        for index in world_bake.cell_texels_of(30, 36, box, texels, width):
            prior[index] = 200.0
        left = self.gentle(prior=list(prior), options={"spire_most": 0.0, "fin_gain": 0.0})
        cut = self.gentle(prior=list(prior), options={"fin_gain": 0.0})
        self.assertGreaterEqual(left["report"]["tops_over_16_above_the_ring_a_cell_out"], 1)
        self.assertEqual(cut["report"]["tops_over_16_above_the_ring_a_cell_out"], 0)
        self.assertGreaterEqual(cut["report"]["fins"]["needles_cut"], 1)
        self.assertLessEqual(cut["report"]["steepest_top"], made_defaults("spire_most") + 1e-6)

    def test_the_land_turns_into_the_frames_from_half_a_cell_off_a_room(self):
        # round 3 turned from a quarter of a cell over three; round 4 from half a cell over 1.75: two cells off a
        # room the land is the frame's own, a texel off it still the rooms'
        near = self.case(options={"fin_gain": 0.0})
        far = self.case(options={"fin_gain": 0.0, "near_from": 0.25, "near_cells": 3.0})
        crest_near, crest_far = max(self.at(near, 27, 32)), max(self.at(far, 27, 32))
        self.assertGreater(crest_near, crest_far + 5.0)
        beside = (near["box"]["north"] - 30) * self.TEXELS * near["width"] - near["width"] + 30 * self.TEXELS
        self.assertLess(abs(near["surface"][beside] - 30.0), 12.0)


def made_defaults(name):
    return world_bake.LAYER_DEFAULTS[name]


class TrodPaths(unittest.TestCase):
    """The client's trodden paths in the bake (docs/current/ground-and-ways.md, "Trodden paths" P5): corridor_cells() ramps the land along a bent
    course between the rooms' floors and paints a river's cells, and bake_paths() reads `found bake-input`'s list."""

    @staticmethod
    def rooms(terrain="FIELD", z_b=0):
        # A at (0, 0), B at (2, 2): no straight gap joins them, only the bent course (1, 0), (2, 0), (2, 1).
        return {"A": {"x": 0, "y": 0, "z": 0, "terrain": terrain, "exits": []},
                "B": {"x": 2, "y": 2, "z": z_b, "terrain": terrain, "exits": []}}

    COURSE = [(1, 0), (2, 0), (2, 1)]

    def path(self, river=False):
        return {"kind": "W", "from": "A", "to": "B", "cells": list(self.COURSE), "river": river, "steep": False}

    def test_a_bent_path_ramps_between_the_floors(self):
        rooms = self.rooms()
        cells, water = world_bake.corridor_cells(rooms, {"A": 0.0, "B": 4.0}, {"A", "B"}, {}, set(), [self.path()])
        self.assertEqual({cell: values for cell, values in cells.items()}, {(1, 0): [1.0], (2, 0): [2.0], (2, 1): [3.0]})
        self.assertEqual(water, set())

    def test_a_flat_cluster_ramps_from_its_level(self):
        cells, _ = world_bake.corridor_cells(self.rooms(), {"A": 0.0, "B": 4.0}, {"A", "B"}, {"A": 8.0}, set(), [self.path()])
        self.assertEqual([cells[c][0] for c in self.COURSE], [7.0, 6.0, 5.0])

    def test_a_bent_river_paints_its_cells(self):
        cells, water = world_bake.corridor_cells(self.rooms("WATER"), {"A": 0.0, "B": 4.0}, {"A", "B"}, {}, set(), [self.path(True)])
        self.assertEqual(water, set(self.COURSE))
        self.assertEqual(sorted(cells), sorted(self.COURSE))

    def test_without_paths_nothing_changes(self):
        cells, water = world_bake.corridor_cells(self.rooms("WATER"), {"A": 0.0, "B": 4.0}, {"A", "B"}, {}, set())
        self.assertEqual((dict(cells), water), ({}, set()))

    def test_a_path_off_the_ground_storey_or_into_a_taken_cell_is_left(self):
        cells, _ = world_bake.corridor_cells(self.rooms(z_b=1), {"A": 0.0, "B": 4.0}, {"A", "B"}, {}, set(), [self.path()])
        self.assertEqual(dict(cells), {})
        rooms = self.rooms()
        rooms["C"] = {"x": 2, "y": 0, "z": 0, "terrain": "FIELD", "exits": []}
        cells, _ = world_bake.corridor_cells(rooms, {"A": 0.0, "B": 4.0}, {"A", "B"}, {}, set(), [self.path()])
        self.assertEqual(sorted(cells), [(1, 0), (2, 1)])

    def test_bake_paths_reads_the_section_and_the_out_file(self):
        import tempfile
        entry = {"cells": [[1, 0], [2, 0], [2, 1]], "from": "A", "kind": "W", "river": True, "steep": False, "to": "B"}
        with tempfile.TemporaryDirectory() as folder:
            found = os.path.join(folder, "found.json")
            with open(found, "w") as handle:
                json.dump({"bake": {"paths": {"A|north": entry}}}, handle)
            listed = os.path.join(folder, "rooms.json")
            with open(listed, "w") as handle:
                json.dump({"paths": {"A|north": entry}}, handle)
            old = os.path.join(folder, "old.json")
            with open(old, "w") as handle:
                json.dump({"bake": {"spaces": {}}}, handle)
            want = [{"kind": "W", "from": "A", "to": "B", "cells": self.COURSE, "river": True, "steep": False}]
            self.assertEqual(world_bake.bake_paths(None, found), want)
            self.assertEqual(world_bake.bake_paths(listed, found), want)
            self.assertEqual(world_bake.bake_paths(None, old), [])


class ChangedTexelsByArea(unittest.TestCase):
    """The first surface area's seeds (REPORT heights-everywhere, "What the bake needs" 1): every texel the layer
    changed went to the first area, which then built its land (the Misty block's relief fins) round rooms another
    area moved. changed_by_area() gives each to the area whose rooms moved it."""

    def test_each_changed_texel_goes_to_the_area_that_owns_it_or_is_nearest(self):
        width, rows = 20, 3
        owned = {2: "first", 15: "second"}
        changed = {1, 2, 3, 14, 15, 16, 40}          # 40: row 2, column 0
        got = world_bake.changed_by_area(changed, owned, ["first", "second"], width, rows)
        self.assertEqual(got["first"], {1, 2, 3, 40})
        self.assertEqual(got["second"], {14, 15, 16})

    def test_a_tie_goes_to_the_area_listed_first_and_nothing_owned_keeps_the_old_way(self):
        got = world_bake.changed_by_area({5}, {3: "b", 7: "a"}, ["a", "b"], 10, 1)
        self.assertEqual(got, {"a": {5}, "b": set()})
        got = world_bake.changed_by_area({5, 6}, {}, ["a", "b"], 10, 1)
        self.assertEqual(got, {"a": {5, 6}, "b": set()})


class AreaRiversUnderTheirBanks(unittest.TestCase):
    """An area's solve and the rivers (REPORT heights-everywhere, "What the bake needs" 2): the area's exact pass
    keeps every step's limit, so a river held up by the water upstream of it stood over a bank lower than the
    steps allowed, where the first solve lets it down under the bank. The area now runs the first solve's last
    water steps too."""

    def test_a_river_in_an_area_stands_no_higher_than_its_banks(self):
        width, rows = 10, 5
        at = lambda x, y: str(100 + y * width + x)
        rooms = {}
        for y in range(rows):
            for x in range(width):
                exits = [(d, [at(x + dx, y + dy)], ["FLOW"] if y == 2 and d == "east" else [])
                         for d, (dx, dy) in world_bake.COMPASS_STEP.items() if 0 <= x + dx < width and 0 <= y + dy < rows]
                rooms[at(x, y)] = {"name": "River" if y == 2 else "Field", "server": "", "terrain": "WATER" if y == 2 else "FIELD",
                                   "x": x, "y": y, "z": 0, "area": "", "exits": exits, "desc": ""}
        settings = {"prior_weight": 0.12, "step_max": 2.4, "rough_step_max": 4.6, "climb_max": 6.9, "terrain_lift": {},
                    "water_below": 0.6, "water_drop": 8.0}
        # A river along the middle row with its south bank falling away from it.
        prior_of = lambda x, y: {0: 10.0, 1: 18.0, 2: 30.0 - 0.2 * x, 3: 34.0, 4: 38.0}[y]
        mask = {at(x, y) for x in range(1, width - 1) for y in range(1, rows - 1)}
        area = {"name": "made-up", "kind": "surface", "draft": False, "title": "", "mask": mask, "border": set(),
                "facts": [], "pins": {}, "veto": set(), "settings": dict(world_bake.LAYER_DEFAULTS)}
        layer = {"areas": [area], "surface": [area], "absent": set(), "key_of": {i: "mume:" + i for i in rooms}, "report": {}}
        with contextlib.redirect_stdout(io.StringIO()):
            height, _, _, _ = world_bake.room_heights(rooms, settings, prior_of, set(rooms), frozenset(), layer)
        over = [x for x in range(1, width - 1) if height[at(x, 2)] > min(height[at(x, 1)], height[at(x, 3)]) + 1e-6]
        self.assertEqual(over, [], [round(height[at(x, 2)] - height[at(x, 1)], 2) for x in range(width)])
        self.assertTrue(all(height[at(x + 1, 2)] <= height[at(x, 2)] + 1e-6 for x in range(width - 1)), "no river rises downstream")


def field_map(width=8, rows=5, terrain=None, flags=None, ups=()):
    """A made-up grid of FIELD rooms joined by compass exits, ids 100 + y * width + x, all of the map area "A".
    `terrain`: {(x, y): kind}; `flags`: {((x, y), direction): [flags]} on the exit leaving (x, y); `ups`: pairs
    ((x, y), (x2, y2)) of rooms beside each other joined by a way up from the first to the second."""
    at = lambda x, y: str(100 + y * width + x)  # noqa: E731
    rooms = {}
    for y in range(rows):
        for x in range(width):
            exits = [(d, [at(x + dx, y + dy)], ["EXIT"] + list((flags or {}).get(((x, y), d), [])))
                     for d, (dx, dy) in world_bake.COMPASS_STEP.items() if 0 <= x + dx < width and 0 <= y + dy < rows]
            rooms[at(x, y)] = {"name": "Field", "server": "", "terrain": (terrain or {}).get((x, y), "FIELD"), "x": x,
                               "y": y, "z": 0, "area": "A", "exits": exits, "desc": ""}
    for low, high in ups:
        rooms[at(*low)]["exits"].append(("up", [at(*high)], ["EXIT"]))
        rooms[at(*high)]["exits"].append(("down", [at(*low)], ["EXIT"]))
    return rooms, at


def reading_fact(fid, kind, a, b, value, basis="stated", rise=None):
    return {"id": fid, "kind": kind, "a": a, "b": b, "value": value, "sigma": 0.8 if basis == "stated" else 1.2,
            "basis": basis, "rise": rise}


def rise_and_order(a, b, value, basis="stated"):
    """A reading's rise from a to b and the order beside it, as terrain_facts.reading_facts() pairs them."""
    lower, upper = (a, b) if value > 0 else (b, a)
    rid = "rr:%s>%s" % (a, b)
    return [reading_fact(rid, "rise", a, b, value, basis),
            reading_fact("ro:%s>%s" % (lower, upper), "order", lower, upper, 0.5, basis, rise=rid)]


class ReadingsInTheFirstSolve(unittest.TestCase):
    """TODO Y.1 option A (storage/scratch-bake/2026-10-10-y1-first-solve/DESIGN.md): the readings' rises and orders in
    the first map-wide solve (reading_pass()), on made-up grids."""

    settings = {"prior_weight": 0.12, "step_max": 2.4, "rough_step_max": 4.6, "climb_max": 6.9, "terrain_lift": {},
                "water_below": 0.6, "water_drop": 8.0}

    def solve(self, rooms, facts, prior_of=None, layer=None, veto=(), **options):
        readings = None
        if facts is not None:
            readings = {"settings": world_bake.readings_settings({}, dict({"mode": "soft"}, **options)), "facts": facts,
                        "veto": set(veto)}
        prior_of = prior_of or (lambda x, y: 10.0 + 0.3 * x)
        with contextlib.redirect_stdout(io.StringIO()):
            return world_bake.room_heights(rooms, self.settings, prior_of, set(rooms), frozenset(), layer, readings)

    def test_off_is_the_bake_as_it_was(self):
        rooms, at = field_map()
        plain = self.solve(rooms, None)
        off = self.solve(rooms, rise_and_order(at(2, 2), at(3, 2), 1.5), mode="off")
        self.assertEqual([repr(plain[0][i]) for i in sorted(rooms)], [repr(off[0][i]) for i in sorted(rooms)])
        self.assertNotIn("readings", off[2])
        self.assertEqual(world_bake.readings_settings({})["mode"], "off")
        with open(os.path.join(ROOT, "tests/fixtures/bake_recipe.json"), encoding="utf-8") as handle:
            heights = json.load(handle)["heights"]
        # The fixture recipe's readings section parses to a known mode with its numbers present.
        parsed = world_bake.readings_settings(heights)
        self.assertIn(parsed["mode"], ("off", "stated", "soft"))
        self.assertTrue(all(k in parsed for k in ("weight", "anchor", "cap")))

    def test_a_room_no_reading_reaches_stands_exactly_where_it_stood(self):
        rooms, at = field_map(width=30, rows=3)
        plain = self.solve(rooms, None)[0]
        height = self.solve(rooms, rise_and_order(at(1, 1), at(2, 1), 1.5))[0]
        self.assertGreater(height[at(2, 1)] - height[at(1, 1)], plain[at(2, 1)] - plain[at(1, 1)] + 0.3)
        self.assertEqual(height[at(29, 1)], plain[at(29, 1)], "the solve is of the change: no drift far away")

    def test_the_order_is_kept_over_a_cue(self):
        rooms, at = field_map()
        a, b = at(3, 2), at(4, 2)
        rooms[a]["desc"] = "The ground descends to the east."       # the old word cue: b lower
        cued = self.solve(rooms, None)[0]
        self.assertLess(cued[b], cued[a])
        height, _, report, _ = self.solve(rooms, rise_and_order(a, b, 1.5))
        self.assertGreater(height[b] - height[a], 0.5 - 1e-6, "the reading outranks the cue and its order holds")
        self.assertEqual(report["readings"]["orders"]["at_the_end"]["broken"], 0)

    def test_fall_and_flow_win(self):
        rooms, at = field_map(flags={((2, 2), "east"): ["FALL"]})
        a, b = at(2, 2), at(3, 2)                                # FALL: b, the room it leads to, is the lower
        height, _, report, _ = self.solve(rooms, rise_and_order(a, b, 1.5))
        self.assertLess(height[b], height[a])
        dropped = report["readings"]["facts"]["dropped"]
        self.assertEqual(dropped.get("sign rule: outranked"), 1)
        self.assertEqual(dropped.get("an order whose rise lost the sign rule"), 1)

    def test_water_never_over_a_bank_it_joins(self):
        rooms, at = field_map(terrain={(3, 2): "WATER"})
        lake, bank = at(3, 2), at(4, 2)
        height, _, report, _ = self.solve(rooms, rise_and_order(bank, lake, 1.5))
        dropped = report["readings"]["facts"]["dropped"]
        self.assertEqual(dropped.get("rise: water over a dry room it joins"), 1)
        self.assertEqual(dropped.get("order: water over a dry room it joins"), 1)
        self.assertLess(height[lake], height[bank])

    def test_the_channel_is_held(self):
        rooms, prior_of, river = river_map(lambda x: 30 - 1.5 * x)
        plain = self.solve(rooms, None, prior_of)[0]
        facts = rise_and_order(river[4], river[5], 2.0) + rise_and_order(river[3], str(int(river[3]) + 100), 1.5)
        height, _, report, _ = self.solve(rooms, facts, prior_of)
        held = "rise: a held room (the river channel)"
        self.assertEqual(report["readings"]["facts"]["dropped"].get(held), 2)
        self.assertEqual([height[i] for i in river], [plain[i] for i in river])

    def test_a_way_up_or_down_is_left_to_the_client(self):
        rooms, at = field_map(ups=[((2, 2), (3, 2))])
        plain = self.solve(rooms, None)[0]
        height, _, report, _ = self.solve(rooms, rise_and_order(at(2, 2), at(3, 2), 1.5))
        self.assertEqual(report["readings"]["facts"]["dropped"].get("rise: a way up or down (the client raises it)"), 1)
        self.assertEqual(height, plain)

    def test_the_cap_holds(self):
        rooms, at = field_map(width=12)
        facts = []
        for x in range(11):
            facts += rise_and_order(at(x, 2), at(x + 1, 2), 4.6)
        plain = self.solve(rooms, None)[0]
        height, _, report, _ = self.solve(rooms, facts, cap=1.0)
        self.assertLessEqual(report["readings"]["moved"]["max"], 1.0 + 1e-9)
        self.assertLessEqual(max(abs(height[i] - plain[i]) for i in rooms), 1.0 + 1e-9)
        self.assertGreater(report["readings"]["moved"]["at_the_cap"], 0)

    def test_an_areas_hand_pin_holds_and_its_readings_are_taken(self):
        # No area of the knowledge layer is held from the readings (Pandora seeds positions only, 2026-11-01): a
        # reading inside an area is taken as one outside it, and the hand's pin still holds exactly.
        rooms, at = field_map()
        mask = {at(x, y) for x in range(2, 5) for y in range(1, 4)}
        area = {"name": "made-up", "kind": "surface", "draft": False, "title": "", "mask": mask, "border": set(),
                "facts": [], "pins": {at(3, 2): 15.0}, "veto": set(), "settings": dict(world_bake.LAYER_DEFAULTS)}
        layer = {"areas": [area], "surface": [area], "absent": set(), "key_of": {i: "mume:" + i for i in rooms}, "report": {}}
        facts = rise_and_order(at(2, 2), at(3, 2), 1.5) + rise_and_order(at(5, 2), at(6, 2), 1.5)
        plain = self.solve(rooms, None, layer=layer)[0]
        height, _, report, solve = self.solve(rooms, facts, layer=layer)
        self.assertEqual(height[at(3, 2)], 15.0)
        applied = solve["areas"]["made-up"]["facts"]["applied"]
        self.assertEqual((applied.get("reading"), applied.get("reading order (exit)")), (1, 1), "the area's solve takes them: %s" % applied)
        self.assertGreaterEqual(height[at(3, 2)] - height[at(2, 2)], 1.5 - 1e-6, "and the reading's order holds in the area")
        self.assertFalse([k for k in report["readings"]["facts"]["dropped"] if "held room" in k])
        self.assertEqual(report["readings"]["held_rooms"], 0, "no room of the area is held from the readings")
        self.assertNotEqual(height[at(6, 2)], plain[at(6, 2)], "a reading outside the area is taken")

    def test_the_hands_veto_an_area_set_off_and_the_stated_mode(self):
        rooms, at = field_map()
        a, b = at(2, 2), at(3, 2)
        facts = rise_and_order(a, b, 1.5)
        plain = self.solve(rooms, None)[0]
        self.assertEqual(self.solve(rooms, facts, veto={"rr:%s>%s" % (a, b), "ro:%s>%s" % (a, b)})[0], plain)
        self.assertEqual(self.solve(rooms, facts, areas={"A": "off"})[0], plain)
        implied = rise_and_order(a, b, 1.5, basis="implied")
        self.assertEqual(self.solve(rooms, implied, mode="stated")[0], plain)
        self.assertNotEqual(self.solve(rooms, implied)[0], plain)

    def test_the_order_of_the_facts_moves_nothing(self):
        rooms, at = field_map(width=10)
        facts = []
        for x in range(9):
            facts += rise_and_order(at(x, 1 + x % 3), at(x + 1, 1 + x % 3), (-1.5, 0.75, 4.6)[x % 3])
        one = self.solve(rooms, sorted(facts, key=lambda f: f["id"]))[0]
        two = self.solve(rooms, list(reversed(sorted(facts, key=lambda f: f["id"]))))[0]
        self.assertEqual([repr(one[i]) for i in sorted(rooms)], [repr(two[i]) for i in sorted(rooms)])

class BakeConstantsOnce(unittest.TestCase):
    """BAKE.6: a number or a word list the bake needs lives in one module; the copies were the drift."""

    def test_shift_direction_is_pinned(self):
        import numpy as np
        from bake.shared.grid import shift
        a = np.arange(9, dtype=np.float32).reshape(3, 3)
        down_right = shift(a, 1, 1, -1.0)       # out[j, i] = a[j - 1, i - 1]: the picture moves south and east
        self.assertEqual(down_right.tolist(), [[-1, -1, -1], [-1, 0, 1], [-1, 3, 4]])
        up = shift(a, -1, 0, np.nan)            # out[j, i] = a[j + 1, i]: the south neighbour is read at (0, 0)
        self.assertEqual(up[0].tolist(), a[1].tolist())
        self.assertTrue(np.isnan(up[2]).all())

    def test_limits_come_from_the_recipe(self):
        from bake.shared import grid
        recipe = json.load(open(os.path.join(ROOT, "data", "world", "bake.json"), encoding="utf-8"))
        heights = recipe["heights"]
        self.assertEqual((grid.STEP_MAX, grid.CLIMB_MAX, grid.STEEP_MIN), (heights["step_max"], heights["climb_max"], heights["rough_step_max"]))
        self.assertEqual(grid.limits({"heights": {"step_max": 1, "climb_max": 2, "rough_step_max": 3}}), {"step_max": 1.0, "climb_max": 2.0, "rough_step_max": 3.0})
        self.assertEqual(grid.CELL_UNITS, grid.FINE * grid.UNIT)

    def test_limits_equal_the_clients(self):
        from bake.shared import grid, meet
        import re

        def constant(path, name):
            with open(os.path.join(ROOT, path), encoding="utf-8") as handle:
                return float(re.search(r"^const %s: float = ([0-9.]+)" % name, handle.read(), re.M).group(1))
        self.assertEqual(constant("tools/found_gd/ground/map_elevation.gd", "GRID_WALK"), grid.STEP_MAX)
        self.assertEqual(constant("tools/found_gd/ground/map_elevation.gd", "GRID_STEEP"), grid.CLIMB_MAX)
        self.assertEqual(constant("src/shared/core/grid.gd", "LEVEL_HEIGHT"), grid.STEEP_MIN)
        # FIX.800 step 4: the bake's one home of a storey and a cell, every Python copy imports them
        self.assertEqual(constant("src/shared/core/grid.gd", "LEVEL_HEIGHT"), grid.LEVEL_HEIGHT)
        self.assertEqual(constant("src/runtime/rooms/wall_pieces.gd", "HEIGHT"), grid.WALL_HEIGHT)
        self.assertEqual(constant("src/shared/core/grid.gd", "SIZE"), grid.CELL_UNITS)
        # FIX.800 step 7a: the ring's roof clearance and sink are the game's numbers, imported by bake/side_pieces/city_ring.py
        self.assertEqual(constant("src/runtime/rooms/map_roof.gd", "EAVE"), grid.ROOF_EAVE)
        self.assertEqual(constant("src/runtime/rooms/palisade_ring.gd", "SINK"), grid.RING_SINK)
        self.assertEqual(constant("src/shared/map/map_layout.gd", "RECT_EPSILON"), meet.RECT_EPSILON)
        # FIX.366: how far a miniature's room may stand off its ground and still be on it, the game's and the bake's one number
        self.assertEqual(constant("src/shared/map/height/ground_height.gd", "LIFT_OFF_LAND"), grid.LIFT_OFF_LAND)

    def test_no_copies_of_the_constants(self):
        """The bake's Python holds none of the numbers bake/shared/grid.py owns, nor a second `shift`, union-find `root` or water-terrain table."""
        import re
        owners = {"bake/shared/grid.py", "bake/shared/common.py"}
        banned = [(re.compile(r"^\s*(?:FINE|PER|UNIT|CELL_UNITS)\s*=\s*(?:8|2\.0|16\.0)\b", re.M), "a copy of FINE / UNIT / CELL_UNITS"),
                  (re.compile(r"^\s*UNIT\s*,\s*FINE\s*=", re.M), "a copy of UNIT, FINE"),
                  (re.compile(r"^\s*(?:SHEER|STEEP_CUT|FACE_DROP|STEP_MAX|CLIMB_MAX|STEEP_MIN|ACCENT_DROP)\s*=\s*(?:2\.4|6\.9|4\.6)\b", re.M), "a copy of a step limit"),
                  (re.compile(r"^\s*def _?shift\(", re.M), "a second shift()"),
                  (re.compile(r"^\s*def root\(", re.M), "a union-find root()"),
                  (re.compile(r"^\s*WATER_TERRAINS\s*=", re.M), "a copy of WATER_TERRAINS"),
                  (re.compile(r"^\s*(?:def _side_touch|def sides_touch|def rects_touch|def rects_meet|def rects_overlap|class Upsampler|class FineLand\(\)|def _extreme)\b", re.M), "a copy of a grid helper"),
                  (re.compile(r'\["west"\] - 0\.5 \+ \([^\n]*\+ 0\.5\) /|\["north"\] \+ 0\.5 - \([^\n]*\+ 0\.5\) /'), "the inline box-to-point formula (grid.east_cells / north_cells)")]
        files = []
        for folder in ("tools", "bake", "bake/tools"):
            for name in sorted(os.listdir(os.path.join(ROOT, folder))):
                if name.endswith(".py"):
                    files.append("%s/%s" % (folder, name))
        # tools/ files unrelated to the bake that name their own UNIT or SHEER (a reading regex, a study) are out of scope
        scope = [f for f in files if f.startswith("bake/") or os.path.basename(f) in (
            "massifs.py", "word_cliffs.py", "land_features.py", "room_planes.py",
            "side_facts.py", "side_kinds.py")]
        found = []
        for rel in scope:
            if rel.replace("tools/", "", 1) in owners | {"bake/shared/words.py"}:
                continue
            with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
                text = handle.read()
            for pattern, what in banned:
                if pattern.search(text):
                    found.append("%s: %s" % (rel, what))
        self.maxDiff = None
        self.assertEqual(found, [])

    def test_word_lists_live_in_the_word_module(self):
        """A `re.compile` that holds a marsh word, or sheer with cliff, is bake/shared/words.py's (BAKE.6): the stages import the vocabulary or build theirs from its
        alternations (words.pattern), so that a word added to one is added to all."""
        import ast
        import re
        scope = []
        for folder in ("tools", "bake", "bake/tools"):
            for name in sorted(os.listdir(os.path.join(ROOT, folder))):
                if name.endswith(".py") and (folder != "tools" or name in (
                        "massifs.py", "word_cliffs.py", "land_features.py",
                        "room_planes.py", "side_facts.py", "side_kinds.py")):
                    scope.append("%s/%s" % (folder, name))
        found = []
        for rel in scope:
            if rel == "bake/shared/words.py":
                continue
            with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
                text = handle.read()
            for node in ast.walk(ast.parse(text)):
                if isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute) and node.func.attr == "compile":
                    source = ast.get_source_segment(text, node) or ""
                    if re.search(r"marsh\\w\*|swamp\\w\*|boggy", source) or (re.search(r"sheer", source, re.I) and re.search(r"cliff|precipice|escarpment", source, re.I)):
                        found.append("%s:%d" % (rel, node.lineno))
        self.maxDiff = None
        self.assertEqual(found, [])

    def test_the_rect_predicates_keep_their_tolerances(self):
        """The four rect questions of the bake (grid.py), each on one overlap arithmetic: what each says of an overlap, a shared side, a
        corner and a gap."""
        from bake.shared.grid import rects_meet, rects_overlap, rects_touch, side_touch, sides_touch
        a = (0.0, 0.0, 1.0, 1.0)
        over, side, corner, gap, near = (0.5, 0.5, 1.0, 1.0), (1.0, 0.0, 1.0, 1.0), (1.0, 1.0, 1.0, 1.0), (1.5, 0.0, 1.0, 1.0), (1.3, 0.0, 1.0, 1.0)
        self.assertEqual([rects_overlap(a, b) for b in (over, side, corner, gap)], [True, False, False, False])
        self.assertEqual([rects_meet(a, b) for b in (over, side, corner, gap)], [True, True, True, False])
        self.assertEqual([rects_touch(a, b) for b in (over, side, corner, gap)], [False, True, True, False])
        self.assertEqual([sides_touch(a, b) for b in (over, side, corner, gap)], [False, True, False, False])
        self.assertEqual([side_touch(a, b) for b in (over, side, corner, gap)], [True, True, False, False])
        self.assertEqual([side_touch(a, b, 0.4) for b in (side, near, gap)], [True, True, False])

    def test_rooms_a_hair_apart_meet_and_rooms_apart_do_not(self):
        from bake.shared.grid import line_of_each, rects_meet, rects_overlap, shared_side, sides_touch
        a = (0.0, 0.0, 1.0, 1.0)
        for off in (0.0002, 0.001, 0.0, -0.0002, -0.001):
            for letter, b in (("e", (1.0 + off, 0.25, 1.0, 0.5)), ("w", (-1.0 - off, 0.25, 1.0, 0.5)), ("n", (0.25, 1.0 + off, 0.5, 1.0)), ("s", (0.25, -1.0 - off, 0.5, 1.0))):
                self.assertEqual((shared_side(a, b), sides_touch(a, b), rects_meet(a, b), rects_overlap(a, b)), (letter, True, True, False), (letter, off))
        for off in (0.0011, 0.01, 0.1):
            b = (1.0 + off, 0.25, 1.0, 0.5)
            self.assertEqual((shared_side(a, b), sides_touch(a, b), rects_meet(a, b)), (None, False, False), off)
            self.assertTrue(rects_overlap(a, (1.0 - off, 0.25, 1.0, 0.5)), off)
        self.assertIsNone(shared_side(a, (1.0002, 1.0, 1.0, 1.0)))
        self.assertEqual(line_of_each([2.0, 1.0002, 1.0, 1.0009, 1.0012]), {1.0: 1.0, 1.0002: 1.0, 1.0009: 1.0, 1.0012: 1.0012, 2.0: 2.0})

    def test_the_layouts_own_limits_are_the_same(self):
        from bake.layout import land_layout
        from bake.layout_py import map_layout
        from bake.shared import ground_reach, meet
        self.assertEqual({meet.RECT_EPSILON}, {land_layout.RECT_EPSILON, map_layout.RECT_EPSILON, ground_reach.TOUCH})

    def test_the_point_formula_and_the_upsampler(self):
        import numpy as np
        from bake.shared.grid import FINE, Upsampler, east_cells, east_units, fine_points, north_cells, north_units
        box = {"west": -3, "east": 4, "south": -2, "north": 5}
        i, j = np.arange(0, 6), np.arange(0, 6)
        self.assertEqual(east_cells(box, i).tolist(), [-3 - 0.5 + (k + 0.5) / FINE for k in range(6)])
        self.assertEqual(north_cells(box, j).tolist(), [5 + 0.5 - (k + 0.5) / FINE for k in range(6)])
        self.assertEqual(east_units(box, i).tolist(), (east_cells(box, i) * 16.0).tolist())
        self.assertEqual(north_units(box, j).tolist(), (north_cells(box, j) * 16.0).tolist())
        # the point formula is fine_points()'s inverse: the points a one-cell rect holds are the ones whose centres lie in it
        i0, i1, j0, j1 = fine_points((0.0 - 0.5, 0.0 - 0.5, 1.0, 1.0), box)
        east, north = east_cells(box, np.arange(i0, i1)), north_cells(box, np.arange(j0, j1))
        self.assertTrue(((east >= -0.5) & (east < 0.5)).all() and ((north >= -0.5) & (north < 0.5)).all())
        coarse = np.arange(16 * 24, dtype=np.float32).reshape(16, 24)
        land, plates = Upsampler(box, coarse, 2, np.float32), Upsampler(box, coarse, 2)
        self.assertEqual((land.block(0, 8, 0, 8).dtype, plates.block(0, 8, 0, 8).dtype), (np.float32, np.float64))
        self.assertTrue(np.allclose(land.block(0, 8, 0, 8), plates.block(0, 8, 0, 8), atol=1e-3))
        self.assertEqual(land.at(np.array([3]), np.array([5])).tolist(), land.block(3, 4, 5, 6).ravel().tolist())

    def test_the_sheer_and_marsh_words(self):
        from bake.shared import words
        for text in ("a sheer cliff", "the escarpment", "a vertical wall", "a flume of water", "walls of stone", "rock wall"):
            self.assertTrue(words.SHEER.search(text), text)
        for text in ("a steep slope", "a hillside", "overhanging branches"):
            self.assertFalse(words.SHEER.search(text), text)
        self.assertTrue(words.CLIFF_WORDS.search("an overhanging ledge"))
        for text in ("a morass", "wetlands", "the Swamp", "reedy"):
            self.assertEqual(bool(words.MARSH.search(text)), text != "reedy", text)
        self.assertTrue(words.MARSH_WITH_REEDS.search("reeds") and not words.MARSH.search("reeds"))
        self.assertTrue(words.WET_NAMES.search("a brook") and not words.MARSH.search("a brook"))
        self.assertTrue(words.MARSH_ROOM.search("the peat bog") and words.MARSH_ROOM.search("Muddy Banks") and not words.MARSH_ROOM.search("a stream"))


if __name__ == "__main__":
    unittest.main()
