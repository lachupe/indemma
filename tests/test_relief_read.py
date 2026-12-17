"""Checks tools/relief_read.py (docs/current/map-knowledge.md, "The relief reading") without a map file or a heightmap file: the lexicon on made-up
descriptions (the word read in its frame, not counted), the directional cues, an exit's own description, the
exclusions and the maze rule, the envelope math, the solver's way of gathering excess on a cheap exit, and the whole
reading on a small made-up valley - pass - valley map whose heightmap has its crest in the wrong place: the trail must
still go up, up, then down, down. Round 2: the lexicon's fixes, a river's drainage and the other way's own crest on
a map with two ways over the range, the pass level without today's land, plain exits walked, the summit beside a
peak, the hand's readings, the calibration, the ring at the seam.

    python3 -m unittest tests.test_relief_read
"""
# reads: world
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
import relief_read as rr  # noqa: E402

BACK = {"n": "s", "s": "n", "e": "w", "w": "e", "u": "d", "d": "u"}


def room(name, x, y, terrain="MOUNTAINS", desc="", z=0):
    return dict(name=name, desc=desc, area="made up", server="", terrain=terrain, x=x, y=y, z=z, ex={}, exs={}, xf={},
                light="", sundeath="")


def join(rooms, a, letter, b, flags=(), back_flags=None):
    rooms[a]["exs"][letter] = [b]
    rooms[a]["xf"][letter] = set(flags)
    rooms[b]["exs"][BACK[letter]] = [a]
    rooms[b]["xf"][BACK[letter]] = set(flags if back_flags is None else back_flags)


def made_up():
    """A trail of 21 rooms from a west foot (id 100) over a pass (110) to an east foot (120), a room outside at each
    end (1, 2), a river beside the western half that flows west, a peak two ways up off the trail, a valley room, a
    cave, a room on another level. The heightmap puts its crest over the WESTERN trail, not over the pass."""
    rooms = {1: room("Plain Outside", 9, 0, "FIELD"), 2: room("Vale Outside", 31, 0, "FIELD")}
    for k in range(21):
        name = "High Pass" if k == 10 else "Trail"
        rooms[100 + k] = room(name, 10 + k, 0, desc="The trail leads east and west.")
    for k in range(20):
        join(rooms, 100 + k, "e", 101 + k, ["ROAD"])
    join(rooms, 1, "e", 100)
    join(rooms, 120, "e", 2)
    for k in range(1, 8):                               # the river, a row south of the trail, flowing west
        rooms[200 + k] = room("Mountain Stream", 10 + k, -1, "WATER", "The stream runs fast and cold.")
        join(rooms, 100 + k, "s", 200 + k)
    for k in range(2, 8):
        join(rooms, 200 + k, "w", 199 + k, ["FLOW"], [])
    rooms[300] = room("On the Mountainside", 18, 1, desc="You are climbing a steep mountainside.")
    rooms[301] = room("Mountain Peak", 18, 2, desc="You are standing on top of the mountain. Far below you see the trail.")
    join(rooms, 108, "n", 300)
    join(rooms, 300, "u", 301)
    rooms[310] = room("Deep Valley", 24, -1, "FOREST", "You have reached the bottom of the valley. The mountain tops are far above you.")
    join(rooms, 114, "s", 310)
    rooms[400] = room("Dark Cave", 24, -2, "CAVERN", "A dark cave.")
    join(rooms, 310, "s", 400)
    rooms[410] = room("A Loft", 25, 3, "FIELD", z=1)
    mask = set(rooms) - {1, 2}
    key_of = {i: "t:%d" % i for i in rooms}
    cells = np.full((11, 31), 10.0)
    for x in range(31):                                  # x 5..35; the heightmap's crest at x 14, flat east of x 20
        cells[:, x] = 10.0 + max(0.0, 60.0 - 10.0 * abs((x + 5) - 14))
    heightmap = rr.Heightmap(cells, 5, 5)
    return rooms, mask, key_of, heightmap


class Lexicon(unittest.TestCase):
    def read(self, name, desc, terrain="MOUNTAINS"):
        return rr.read_room(name, desc, terrain)

    def test_a_word_is_read_in_its_frame(self):
        ledge = self.read("Narrow Ledge", "You stand on a narrow ledge high above the valley. The valley hundreds of feet below is quiet.")
        self.assertGreater(ledge["p"], 0.6, ledge)
        floor = self.read("Trail", "You have now reached the bottom of the valley. The mountain tops are far above you.")
        self.assertLess(floor["p"], 0.2, floor)
        self.assertEqual(floor["class"], "valley")

    def test_names_grade_from_valley_to_peak(self):
        order = [self.read(name, "")["p"] for name in ("Valley Floor", "Base of a Cliff", "On the Mountainside", "Broad Plateau",
                                                       "Narrow Ridge", "Near the Top", "Mountain Peak")]
        self.assertEqual(order, sorted(order), order)
        self.assertEqual(self.read("Mountain Peak", "")["class"], "peak")
        self.assertEqual(self.read("A Narrow Pass", "")["class"], "pass")

    def test_nothing_said_is_nothing_read(self):
        got = self.read("Trail", "The trail leads east and west. A squirrel darts away.")
        self.assertIsNone(got["p"])
        self.assertEqual(got["conf"], 0.0)

    def test_water_is_the_floor(self):
        got = self.read("On a River", "The water flows rapidly.", "WATER")
        self.assertEqual(got["p"], 0.0)
        self.assertEqual(got["class"], "river")

    def test_a_far_sight_says_nothing_of_the_room(self):
        got = self.read("Trail", "Far in the distance the mountains tower above the plain.")
        self.assertIsNone(got["p"])
        self.assertTrue(all(d["far"] for d in got["dirs"]))

    def test_a_direction_puts_the_cue_beside_the_room(self):
        got = self.read("In a Valley", "A rock wall towers up on the east. In the west you can start to climb up the side of "
                                       "one of the tallest peaks.")
        cues = {(d["dir"], d["kind"]) for d in got["dirs"]}
        self.assertIn(("e", "high"), cues)
        self.assertIn(("w", "rise"), cues)
        self.assertLess(got["p"], 0.3, got)              # the room itself is still in the valley
        got = self.read("A Ledge", "Far below to the south lies the river.")
        self.assertIn(("s", "low"), {(d["dir"], d["kind"]) for d in got["dirs"]})
        self.assertGreater(got["p"], 0.6, got)           # and what lies far below makes the room high

    def test_a_list_of_directions_stays_one_clause(self):
        got = self.read("Trail", "A valley opens to the south, while the tall mountains continue to stretch west, north, and east.")
        cues = {(d["dir"], d["kind"]) for d in got["dirs"]}
        self.assertEqual(cues, {("s", "low"), ("w", "high"), ("n", "high"), ("e", "high")})

    def test_an_exit_description_fills_the_same_slot(self):
        cues = rr.read_exit_text("The path climbs steeply up towards a ridge.", "n")
        self.assertTrue(any(c["kind"] == "rise" and c["dir"] == "n" and c["by"] == "exit_desc" and c["steep"] for c in cues), cues)
        cues = rr.read_exit_text("You see the river far below.", "e")
        self.assertTrue(any(c["kind"] == "low" and c["dir"] == "e" for c in cues), cues)

    def test_readings_are_checked_before_they_are_kept(self):
        rooms, mask, key_of, _ = made_up()
        by_key = {k: i for i, k in key_of.items()}
        kept, refused = rr.take_readings({
            "t:310": {"p": 0.05, "class": "valley", "conf": 0.9, "evidence": "You have reached the bottom of the valley.",
                      "dirs": [{"dir": "n", "kind": "high", "far": False, "evidence": "not in the text"}]},
            "t:301": {"p": 1.0, "class": "peak", "conf": 0.9, "evidence": "A sentence the room does not have."},
            "t:999": {"p": 0.5, "class": "slope", "conf": 0.5, "evidence": "x"}}, rooms, by_key)
        self.assertEqual(sorted(kept), ["t:310"])
        self.assertEqual(kept["t:310"]["dirs"], [])     # the cue's evidence was not the room's text
        self.assertEqual(sorted(refused), ["t:301", "t:999"])
        self.assertEqual(kept["t:310"]["sha1"], rr.sha1_text(rooms[310]["name"] + "\n" + rooms[310]["desc"]))


class Exclusions(unittest.TestCase):
    def test_reasons(self):
        rooms, mask, key_of, _ = made_up()
        main, excluded, mazes = rr.classify(rooms, mask, in_space={300})
        self.assertEqual(excluded[400], "enclosed")
        self.assertEqual(excluded[410], "level")
        self.assertEqual(excluded[300], "space")
        self.assertIn(301, main)
        self.assertEqual(mazes, [])
        main, excluded, _ = rr.classify(rooms, mask, in_space=None, body=set(rooms) - {301})
        self.assertEqual(excluded[301], "detached")

    def test_a_maze_is_one_place(self):
        rooms = {i: room("Pine Forest", i % 2, i // 2, "FOREST") for i in range(4)}
        rooms[9] = room("Trail", 5, 0)
        for i in range(4):                               # every exit leads somewhere the grid does not say
            rooms[i]["exs"] = {"n": [(i + 1) % 4], "e": [i], "s": [(i + 2) % 4]}
            rooms[i]["xf"] = {"n": set(), "e": set(), "s": set()}
        mazes = rr.find_mazes(rooms, set(rooms))
        self.assertEqual(mazes, [[0, 1, 2, 3]])
        graph = rr.Graph(rooms, set(rooms), mazes)
        self.assertEqual(len(graph.nodes), 2)

    def test_a_room_behind_a_cave_hangs_from_the_way_out(self):
        rooms = {1: room("Trail", 0, 0), 2: room("Cave", 1, 0, "CAVERN"), 3: room("Hidden Dell", 2, 0)}
        join(rooms, 1, "e", 2)
        join(rooms, 2, "e", 3)
        main, excluded, mazes = rr.classify(rooms, set(rooms))
        graph = rr.Graph(rooms, main, mazes, set(rooms))
        self.assertTrue(graph.edges[(1, 3)]["via"])


class Envelopes(unittest.TestCase):
    def test_disc_percentiles(self):
        grid = np.zeros((9, 9))
        grid[4, 4] = 100.0
        high = rr.disc_percentile(grid, 2, 100)
        low = rr.disc_percentile(grid, 2, 0)
        self.assertEqual(high[4, 4], 100.0)
        self.assertEqual(high[4, 6], 100.0)              # two cells away: inside the disc
        self.assertEqual(high[4, 7], 0.0)
        self.assertEqual(high[6, 6], 0.0)                # the corner of the square is outside the disc
        self.assertEqual(low[4, 4], 0.0)
        self.assertTrue(np.array_equal(rr.disc_percentile(grid, 0, 50), grid))

    def test_envelopes_bracket_the_heightmap_and_the_hint_ranks_a_cell(self):
        rooms, mask, key_of, heightmap = made_up()
        low, high = heightmap.env(3, 10), heightmap.env(3, 90)
        self.assertTrue(np.all(low <= heightmap.cells + 1e-9))
        self.assertTrue(np.all(high >= heightmap.cells - 1e-9))
        rank, bottom, top = heightmap.hint(14, 0, 4, 10.0)
        self.assertEqual(rank, 1.0)                       # the crest cell is the top of its own neighbourhood
        self.assertEqual(heightmap.hint(30, 0, 4, 10.0)[0], None)      # flat land: no opinion
        self.assertEqual(heightmap.aspect(16, 0), "e")    # east of the crest the land falls east

    def test_target_between_floor_and_summit(self):
        zone = {"pass_level": 100.0, "summit_max": 170.0}
        params = dict(rr.PARAMS)
        low = rr.summit_dome(10.0, 10.0, zone, params)
        high = rr.summit_dome(100.0, 10.0, zone, params)
        self.assertAlmostEqual(low, 10.0 + params["summit_foot"])
        self.assertAlmostEqual(high, 170.0)
        self.assertLess(low, rr.summit_dome(50.0, 10.0, zone, params))


class Solve(unittest.TestCase):
    def test_excess_gathers_on_the_cheap_exit(self):
        # a - b - c - d in a row, a held at 0, d wants 20, every exit may step 2: the 14 too many go to the one
        # cheap exit (b - c), not a third to each.
        edges = [{"a": "a", "b": "b", "limit": 2.0, "most": 50.0, "price": 30.0, "rises": []},
                 {"a": "b", "b": "c", "limit": 2.0, "most": 50.0, "price": 1.0, "rises": []},
                 {"a": "c", "b": "d", "limit": 2.0, "most": 50.0, "price": 30.0, "rises": []}]
        target = {"b": 0.0, "c": 20.0, "d": 20.0}
        weight = {"b": 1.0, "c": 1.0, "d": 1.0}
        height, _ = rr.solve(["a", "b", "c", "d"], {"a": 0.0}, target, weight, edges, [], dict(rr.PARAMS))
        steps = [height["b"] - height["a"], height["c"] - height["b"], height["d"] - height["c"]]
        self.assertGreater(steps[1], 12.0, steps)
        self.assertLess(abs(steps[0]), 2.6, steps)
        self.assertLess(abs(steps[2]), 2.6, steps)

    def test_a_bound_holds(self):
        edges = [{"a": "up", "b": "down", "limit": 5.0, "most": 50.0, "price": 1.0, "rises": []}]
        height, _ = rr.solve(["up", "down"], {}, {"up": 0.0, "down": 10.0}, {"up": 1.0, "down": 1.0}, edges,
                             [("up", "down", 0.3, 5000.0)], dict(rr.PARAMS))
        self.assertGreaterEqual(height["up"] - height["down"], 0.29)


class WholeReading(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        rooms, mask, key_of, heightmap = made_up()
        cls.rooms, cls.key_of, cls.heightmap = rooms, key_of, heightmap
        cls.params = dict(rr.PARAMS, pass_level=40.0)    # the heightmap is flat at the pass: its level is said
        cls.area = {"spine_via": "t:110", "spine_from": "t:100", "spine_to": "t:120"}
        cls.result = rr.read_area(rooms, mask, key_of, heightmap, cls.params, cls.area)
        cls.height = cls.result["height"]
        cls.data = rr.build_output(cls.result, rooms, mask, key_of, heightmap, None, cls.params, "made-up", {},
                                   {(r["x"], r["y"]) for r in rooms.values()})

    def test_the_cave_and_the_loft_are_excluded(self):
        self.assertEqual(self.result["excluded"], {400: "enclosed", 410: "level"})
        self.assertEqual(self.data["report"]["rooms"]["main"], 21 + 7 + 3)

    def test_the_feet_are_pinned_to_the_heightmap(self):
        zone = self.result["zone"]
        self.assertEqual(zone["sides"], {"west": [100], "east": [120]})
        low = self.heightmap.env(self.params["foot_radius"], self.params["foot_pct"])
        self.assertAlmostEqual(self.height[100], self.heightmap.at(10, 0, low))     # the valley-floor level there
        self.assertLess(self.height[100], self.heightmap.at(10, 0))
        self.assertAlmostEqual(self.height[120], 10.0)

    def test_up_up_then_down_down(self):
        zone = self.result["zone"]
        self.assertEqual(zone["spine"], list(range(100, 121)))
        self.assertEqual(zone["crest"], 110)
        trail = [self.height[i] for i in zone["spine"]]
        top = trail.index(max(trail))
        self.assertEqual(top, 10, trail)                  # the pass, not the heightmap's crest at x 14 (step 4)
        self.assertTrue(all(b > a for a, b in zip(trail[:10], trail[1:11])), trail)
        self.assertTrue(all(b < a for a, b in zip(trail[10:], trail[11:])), trail)
        self.assertAlmostEqual(trail[10], zone["pass_level"], delta=1.0)
        # ... while the heightmap under the trail peaks at step 4 and is flat east of step 10
        under = [self.heightmap.at(self.rooms[i]["x"], 0) for i in zone["spine"]]
        self.assertEqual(under.index(max(under)), 4)

    def test_the_river_flows_down_and_lies_under_the_trail(self):
        self.assertEqual(len(self.result["flows"]), 6)
        for upper, lower in self.result["flows"]:
            self.assertGreater(self.height[upper], self.height[lower])
        for k in range(1, 8):
            self.assertGreater(self.height[100 + k], self.height[200 + k])
        self.assertEqual(self.data["report"]["text_agreement"]["flow_uphill"], 0)

    def test_the_peak_is_a_peak_and_the_valley_a_valley(self):
        self.assertGreater(self.height[301], self.height[300] + 5.0)
        self.assertGreater(self.height[300], self.height[108])
        self.assertLess(self.height[310], self.height[114])
        rooms = self.data["rooms"]
        self.assertEqual(rooms["t:301"]["class"], "peak")
        self.assertEqual(rooms["t:310"]["class"], "valley")
        self.assertEqual(rooms["t:104"]["by"], "inferred")

    def test_what_cannot_be_walked_is_a_climb_not_flattened(self):
        climbs = self.data["climbs"]
        self.assertTrue(any(c["upper"] == "t:301" for c in climbs), climbs)
        for climb in climbs:
            self.assertGreater(climb["drop"], climb["limit"])
        # and no exit of the trail itself is one
        self.assertFalse(any(c["road"] for c in climbs), climbs)

    def test_every_room_carries_the_three_contexts(self):
        for key, entry in self.data["rooms"].items():
            for part in ("text", "zone", "dem", "p", "class", "confidence", "by", "flags", "target", "height", "src"):
                self.assertIn(part, entry, key)
            self.assertLessEqual(entry["zone"]["floor"], entry["zone"]["summit"])
        self.assertTrue(self.data["draft"])

    def test_the_same_inputs_give_the_same_heights(self):
        rooms, mask, key_of, heightmap = made_up()
        again = rr.read_area(rooms, mask, key_of, heightmap, dict(self.params), self.area)
        self.assertEqual(again["height"], self.height)


class Round2Lexicon(unittest.TestCase):
    """The systematic errors the sense check of the readings found (docs/current/map-knowledge.md, "The relief reading")."""

    def cues(self, name, desc, terrain="MOUNTAINS"):
        return {(d["dir"], d["kind"]) for d in rr.read_room(name, desc, terrain)["dirs"]}

    def test_a_landform_that_rises_is_high_not_the_way_climbing(self):
        self.assertEqual(self.cues("Old Road", "Green hills rise to the west of the road."), {("w", "high")})
        self.assertEqual(self.cues("Old Road", "The trail climbs steeply to the west."), {("w", "rise")})

    def test_a_part_of_the_rooms_own_landform_is_no_look_that_way(self):
        self.assertEqual(self.cues("Cliff", "The western side of the mountain has eroded away."), set())
        self.assertEqual(self.cues("Edge of the Cliff", "Here flows the northern branch of the river."), set())

    def test_the_rooms_own_landform_going_on_is_nothing_standing_there(self):
        self.assertEqual(self.cues("Narrow Ridge", "You can explore the ridge further to the east or south."), set())
        self.assertEqual(self.cues("In a Valley", "The valley continues north and south."), set())
        self.assertEqual(self.cues("Bend in the Trail", "In the east the trail continues further into the range of mountains."), set())
        # ... but mountains that go on round a trail still stand there
        self.assertEqual(self.cues("Trail", "The tall mountains continue to stretch west."), {("w", "high")})

    def test_a_direction_that_belongs_to_something_else(self):
        self.assertEqual(self.cues("North Side of a Mountain", "You find yourself north of a huge mountain."), set())
        self.assertEqual(self.cues("Cliff", "You can see a trail bending from the east to the west below the cliff."), set())

    def test_on_top_of_a_cliff_the_land_that_way_is_low(self):
        self.assertEqual(self.cues("Entrance to a Cave", "To the east the road ends abruptly at a sheer cliff."), {("e", "low")})
        self.assertEqual(self.cues("In a Valley", "To the east a tall cliff blocks your way."), {("e", "high")})

    def test_false_hits_of_the_lexicon(self):
        self.assertEqual(self.cues("Overlook", "You can peak out at the lands to the east."), set())
        self.assertEqual(self.cues("Gentle Path", "The path leads gently around a forest to the north."), set())
        self.assertIsNone(rr.read_room("Pine-Forest", "A canopy of trees overhead keeps the light out.", "FOREST")["p"])

    def test_a_dry_room_named_after_a_river_is_its_bank(self):
        got = rr.read_room("A Trail along a River", "The trail follows the water.", "FIELD")
        self.assertEqual(got["class"], "valley")
        self.assertLess(got["p"], 0.15)
        self.assertEqual(rr.read_room("On a River", "Water.", "WATER")["class"], "river")


def two_crests():
    """The made-up trail with two ways over the range: the upper one north over the named pass (150..154), the lower
    one on along a river that springs EAST of the pass and flows west, then up over a mountain top (111) and down.
    The rooms 109..111 are the other branch."""
    rooms = {1: room("Plain Outside", 9, 0, "FIELD"), 2: room("Vale Outside", 31, 0, "FIELD")}
    for k in range(21):
        rooms[100 + k] = room("Trail", 10 + k, 0, desc="The trail leads east and west.")
    for k in range(20):
        if k not in (8, 9, 10, 11):
            join(rooms, 100 + k, "e", 101 + k, ["ROAD"])
    # the upper way: a detour north over the named pass
    for k, x in enumerate((18, 19, 20, 21, 22)):
        rooms[150 + k] = room("High Pass" if x == 20 else "Trail", x, 1, desc="The trail leads on.")
    join(rooms, 108, "n", 150, ["ROAD"])
    for k in range(4):
        join(rooms, 150 + k, "e", 151 + k, ["ROAD"])
    join(rooms, 154, "s", 112, ["ROAD"])
    # the lower way: along the river upstream, then up over a mountain top, and down
    rooms[109]["name"], rooms[110]["name"] = "Trail along a River", "Trail along a River"
    rooms[111]["name"], rooms[111]["desc"] = "Trail over a Mountain Top", "You are standing atop one of the lower peaks of the mountains."
    join(rooms, 108, "e", 109, ["ROAD"])
    join(rooms, 109, "e", 110, ["ROAD"])
    join(rooms, 110, "u", 111, ["ROAD"])
    join(rooms, 111, "d", 112, ["ROAD"])
    for k in range(2, 12):                              # the river, south of the trail, springing east of the pass
        rooms[200 + k] = room("Mountain Stream", 10 + k, -1, "WATER", "The stream runs fast and cold.")
    for k in range(3, 12):
        join(rooms, 200 + k, "w", 199 + k, ["FLOW"], [])
    for k in range(2, 11):
        join(rooms, 100 + k, "s", 200 + k)
    mask = set(rooms) - {1, 2}
    join(rooms, 1, "e", 100)
    join(rooms, 120, "e", 2)
    key_of = {i: "t:%d" % i for i in rooms}
    cells = np.full((11, 31), 10.0)
    for x in range(31):
        cells[:, x] = 10.0 + max(0.0, 60.0 - 10.0 * abs((x + 5) - 14))
    return rooms, mask, key_of, rr.Heightmap(cells, 5, 5)


class Round2Zone(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rooms, cls.mask, cls.key_of, cls.heightmap = two_crests()
        cls.params = dict(rr.PARAMS, pass_level=40.0)
        cls.area = {"spine_via": "t:152", "spine_from": "t:100", "spine_to": "t:120"}
        cls.result = rr.read_area(cls.rooms, cls.mask, cls.key_of, cls.heightmap, cls.params, cls.area)
        cls.height, cls.zone = cls.result["height"], cls.result["zone"]

    def test_the_two_ways(self):
        self.assertEqual(self.zone["spine"][8:15], [108, 150, 151, 152, 153, 154, 112])
        self.assertEqual(self.zone["branch"], [109, 110, 111])

    def test_a_river_belongs_to_the_side_its_water_leaves_by(self):
        self.assertEqual(set(self.zone["drains"].values()), {"west"})
        for upper, lower in self.result["flows"]:
            self.assertGreater(self.height[upper], self.height[lower])
        # so the river, and the trail on its bank, keep rising eastwards past the pass's place
        self.assertGreater(self.height[211], self.height[208])
        self.assertGreater(self.height[110], self.height[109])
        # (round 3: the main trail's floor is its own walk, so the fork may stand a walked step over the river's trail)
        self.assertGreater(self.height[109], self.height[108] - self.params["step_max"])
        self.assertGreater(self.height[109], self.height[209])               # and the trail does not lie under its river

    def test_the_other_way_has_a_crest_of_its_own_over_the_pass(self):
        crests = {c["room"]: c for c in self.zone["crests"]}
        self.assertEqual(set(crests), {152, 111})
        self.assertEqual(crests[111]["path"], "branch")
        self.assertGreater(self.height[111], self.height[110])                 # the mountain top stands over the trail before it
        # as high as the rooms before it let it be climbed to: one way up, a ledge on the trunk at most
        self.assertLessEqual(self.height[111] - self.height[110], self.params["trunk_ledge_max"] + 1e-6)
        self.assertLessEqual(crests[111]["level"], self.height[110] + self.params["trunk_ledge_max"] + 0.1)
        # round 3: and no higher than its way down can be walked (here one way down, a ledge of two storeys at most)
        self.assertLessEqual(self.height[111] - self.height[112], self.params["trunk_ledge_max"] + 1e-6)

    def test_as_round_2_shared_the_climb_the_top_stands_over_the_pass(self):
        result = rr.read_area(*two_crests(), dict(self.params, grade_by_limit=0, tent_power=1.5, river_rise=1.0), self.area)
        self.assertGreater(result["height"][111], result["height"][152])

    def test_the_pass_level_is_the_heightmaps_not_todays(self):
        rooms, mask, key_of, heightmap = two_crests()
        today = rr.Heightmap(heightmap.cells + 500.0, 5, 5)
        params = dict(rr.PARAMS)
        with_today = rr.read_area(rooms, mask, key_of, heightmap, params, self.area, today=today)
        without = rr.read_area(*two_crests(), params, self.area)
        self.assertEqual(with_today["zone"]["pass_level"], without["zone"]["pass_level"])
        under = [heightmap.at(rooms[n]["x"], rooms[n]["y"]) for n in with_today["zone"]["spine"]]
        self.assertAlmostEqual(with_today["zone"]["pass_level"], float(np.percentile(under, params["pass_pct"])))

    def test_a_sight_along_an_exit_is_not_the_way(self):
        rooms, mask, key_of, heightmap = two_crests()
        rooms[109]["desc"] = "The cold peaks rear up to the east."
        result = rr.read_area(rooms, mask, key_of, heightmap, self.params, self.area)
        self.assertIn(("e", "high"), {(d["dir"], d["kind"]) for d in result["readings"][109]["dirs"]})
        row = next(r for r in result["edges"] if {r["a"], r["b"]} == {109, 110})
        self.assertEqual(row["votes"], [])               # the exit east is the riverside trail going on


class Round2Solve(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rooms, cls.mask, cls.key_of, cls.heightmap = made_up()
        cls.params = dict(rr.PARAMS, pass_level=40.0)
        cls.area = {"spine_via": "t:110", "spine_from": "t:100", "spine_to": "t:120"}
        cls.result = rr.read_area(cls.rooms, cls.mask, cls.key_of, cls.heightmap, cls.params, cls.area)
        cls.data = rr.build_output(cls.result, cls.rooms, cls.mask, cls.key_of, cls.heightmap, None, cls.params, "made-up", {},
                                   {(r["x"], r["y"]) for r in cls.rooms.values()})

    def test_a_plain_exit_is_walked_and_a_climb_has_a_reason(self):
        height = self.result["height"]
        self.assertLessEqual(height[300] - height[108], self.params["rough_step_max"] + 0.5)    # 108 -n-> 300, no word of a cliff
        self.assertGreater(height[301] - height[300], self.params["rough_step_max"])            # 300 -u-> 301
        whys = {c["upper"]: c["why"] for c in self.data["climbs"]}
        self.assertEqual(whys["t:301"], "way up or down")
        self.assertEqual(self.data["report"]["climbs"]["forced"], 0)

    def test_a_peak_that_cannot_be_walked_up_to_has_its_summit_beside_it(self):
        rooms, mask, key_of, heightmap = made_up()
        params = dict(self.params, ledge_max=5.0, summit_max=120.0)      # a high summit level, and no ledge to it
        result = rr.read_area(rooms, mask, key_of, heightmap, params, self.area)
        data = rr.build_output(result, rooms, mask, key_of, heightmap, None, params, "made-up", {},
                               {(r["x"], r["y"]) for r in rooms.values()})
        self.assertGreater(result["cut"][301], params["cue_min"])
        summits = [c for c in data["cues"] if c["kind"] == "summit"]
        self.assertEqual([c["room"] for c in summits], ["t:301"])
        self.assertGreater(summits[0]["height"], result["height"][301])
        self.assertNotIn(tuple(summits[0]["at"]), {(r["x"], r["y"]) for r in rooms.values()})
        self.assertNotIn("zone-wrong", data["rooms"]["t:301"]["flags"])

    def test_a_way_out_on_the_heightmaps_crest_is_not_pinned(self):
        rooms, mask, key_of, heightmap = made_up()
        rooms[3] = room("Hills Outside", 14, 1, "HILLS")
        join(rooms, 104, "n", 3)
        key_of[3] = "t:3"
        result = rr.read_area(rooms, mask, key_of, heightmap, dict(self.params, foot_range=15.0), self.area)
        self.assertEqual(result["zone"]["unpinned"], [104])
        self.assertEqual(sorted(result["held"]), [100, 120])
        # the two ends of the main trail are feet whatever the heightmap does there
        self.assertIn(100, result["zone"]["foot_height"])

    def test_the_hands_reading_stands_over_the_rules(self):
        rooms, mask, key_of, heightmap = made_up()
        hand = {"t:300": {"p": None}, "t:310": {"p": 0.9, "class": "ridge", "evidence": "by hand"}}
        result = rr.read_area(rooms, mask, key_of, heightmap, self.params, self.area, hand=hand)
        self.assertEqual(result["by"][300], "inferred")
        self.assertEqual(result["by"][310], "hand")
        self.assertAlmostEqual(result["p"][310], 0.9)
        self.assertGreater(result["height"][310], self.result["height"][310])

    def test_calibrate_lifts_the_pass_until_the_top_is_no_flatter(self):
        rooms, mask, key_of, heightmap = made_up()
        params = dict(rr.PARAMS)

        def read(with_params):
            return rr.read_area(rooms, mask, key_of, heightmap, with_params, self.area)

        plain, rounds = rr.calibrate(read, params, None)
        self.assertEqual(len(rounds), 1)
        wanted = rounds[0]["p95"] + 4.0
        lifted, rounds = rr.calibrate(read, params, {"p95": wanted})
        self.assertGreater(len(rounds), 1)
        self.assertGreater(lifted["zone"]["pass_level"], plain["zone"]["pass_level"])
        self.assertLessEqual(lifted["zone"]["pass_level"], lifted["zone"]["spine_top"] + 1e-6)
        self.assertTrue(rounds[-1]["p95"] >= wanted - 0.05 or rounds[-1]["pass_level"] >= lifted["zone"]["spine_top"] - 1e-6, rounds)
        # a pass level said by hand is not lifted
        said, rounds = rr.calibrate(read, dict(params, pass_level=40.0), {"p95": 500.0})
        self.assertEqual(len(rounds), 1)

    def test_the_ring_fades_the_seams_move_into_the_rooms_outside(self):
        rooms, mask, key_of, heightmap = made_up()
        for k, x in enumerate((8, 7, 6)):                 # a row of rooms going on west of the room outside
            rooms[10 + k] = room("Plain Outside", x, 0, "FIELD")
            key_of[10 + k] = "t:%d" % (10 + k)
        join(rooms, 10, "e", 1)
        join(rooms, 11, "e", 10)
        join(rooms, 12, "e", 11)
        result = rr.read_area(rooms, mask, key_of, heightmap, self.params, self.area)
        today = rr.Heightmap(np.full(heightmap.cells.shape, 30.0), 5, 5)       # today's land stands 20 over the west foot
        ring, report = rr.blend_ring(rooms, mask, result, today, self.params)
        west = [ring[j] for j in (1, 10, 11, 12)]
        self.assertTrue(all(row["today"] == 30.0 for row in west))
        moves = [row["move"] for row in west]
        self.assertTrue(all(a < b < 0 for a, b in zip(moves, moves[1:])), moves)        # fading, never past today
        self.assertLess(report["added_at_the_seam"], self.params["ring_grade"] + 0.01)
        self.assertLess(max(b - a for a, b in zip(moves, moves[1:])), self.params["ring_grade"] + 0.01)
        self.assertAlmostEqual(west[0]["height"], 30.0 + moves[0])
        self.assertEqual(report["step_at_the_seam_before"]["max"], round(30.0 - result["height"][100], 1))
        self.assertLess(report["step_at_the_seam_after"]["max"], 2.5)
        # nothing moved at a seam: no ring there
        same = rr.Heightmap(np.full(heightmap.cells.shape, result["height"][100]), 5, 5)
        again, _ = rr.blend_ring(rooms, mask, result, same, self.params)
        self.assertFalse(any(j in again for j in (1, 10, 11, 12)))


def with_a_bridge():
    """made_up(), with the trail's room 105 a natural bridge over the stream that runs beside the trail (its text
    speaks of the river below), a way down from it to a ledge and on to the water, and off the trail, on the
    mountainside, a wooden bridge whose text speaks of the valley's bottom."""
    rooms, mask, key_of, heightmap = made_up()
    rooms[105]["name"], rooms[105]["desc"] = "A Sloping Bridge", "This massive rock slab has formed a bridge across the river's gorge. Below runs the river."
    del rooms[105]["exs"]["s"], rooms[205]["exs"]["n"]
    rooms[320] = room("A Creaking Bridge", 19, 1, desc="At the bottom of the valley the swift river runs. The old bridge spans it.")
    rooms[321] = room("On the Mountainside", 20, 1, desc="You are climbing a steep mountainside.")
    join(rooms, 300, "e", 320)
    join(rooms, 320, "e", 321)
    mask |= {320, 321}
    key_of.update({320: "t:320", 321: "t:321"})
    return rooms, mask, key_of, heightmap


class Round3Bridges(unittest.TestCase):
    """Round 3 (docs/current/map-knowledge.md, "The relief reading"): a bridge stands at its banks' level, over the water under it."""

    @classmethod
    def setUpClass(cls):
        cls.rooms, cls.mask, cls.key_of, cls.heightmap = with_a_bridge()
        cls.params = dict(rr.PARAMS, pass_level=40.0)
        cls.area = {"spine_via": "t:110", "spine_from": "t:100", "spine_to": "t:120"}
        cls.result = rr.read_area(cls.rooms, cls.mask, cls.key_of, cls.heightmap, cls.params, cls.area)
        cls.height = cls.result["height"]
        cls.data = rr.build_output(cls.result, cls.rooms, cls.mask, cls.key_of, cls.heightmap, None, cls.params, "made-up", {},
                                   {(r["x"], r["y"]) for r in cls.rooms.values()})

    def test_which_room_is_a_bridge(self):
        for name in ("A Sloping Bridge", "On a Creaking Bridge", "Bridge over the Bruinen", "The Old Stone Bridge", "A Drawbridge"):
            self.assertTrue(rr.is_bridge(name, "FIELD"), name)
        for name in ("North of the Bridge", "Under the Bridge", "A Path to the Bridge", "View of the Old Bridge", "Bridgefields", "Trail"):
            self.assertFalse(rr.is_bridge(name, "FIELD"), name)
        self.assertFalse(rr.is_bridge("Hastily Built Bridge over a River", "SHALLOW"))     # the river's own room: the client's deck
        self.assertFalse(rr.is_bridge("A Stone Bridge", "CAVERN"))

    def test_the_banks_and_the_water_under_it_are_found(self):
        decks = self.result["graph"].decks
        self.assertEqual(sorted(decks), [105, 320])
        self.assertEqual(decks[105]["banks"], [104, 106])
        self.assertEqual(decks[105]["under"], [204, 205, 206])          # the water in the cells round its own
        self.assertEqual(decks[320]["banks"], [300, 321])
        self.assertEqual(decks[320]["under"], [])

    def test_a_bridge_on_the_trail_stands_at_its_banks_level_over_the_water(self):
        step = self.params["bridge_step"]
        self.assertLessEqual(abs(self.height[105] - self.height[104]), step + 0.3)
        self.assertLessEqual(abs(self.height[105] - self.height[106]), step + 0.3)
        for wet in (204, 205, 206):
            self.assertGreaterEqual(self.height[105] - self.height[wet], self.params["bridge_clear"] - 0.5, wet)
        # the river still falls, and the trail's other rooms still stand over their water
        for upper, lower in self.result["flows"]:
            self.assertGreater(self.height[upper], self.height[lower])
        # no end of the deck is a climb
        ends = [c for c in self.data["climbs"] if "t:105" in (c["upper"], c["lower"]) or "t:320" in (c["upper"], c["lower"])]
        self.assertEqual(ends, [])

    def test_its_text_below_speaks_of_the_water_not_of_the_room(self):
        # read by itself the wooden bridge is a valley's bottom; as a bridge it has no position of its own and
        # stands with the mountainside it joins
        alone = rr.read_room(self.rooms[320]["name"], self.rooms[320]["desc"], "MOUNTAINS")
        self.assertLess(alone["p"], 0.3)
        self.assertIsNone(self.result["readings"][320]["p"])
        self.assertEqual(self.result["readings"][320]["bridge"]["p"], alone["p"])
        self.assertLessEqual(abs(self.height[320] - self.height[300]), self.params["bridge_step"] + 0.3)
        self.assertLessEqual(abs(self.height[320] - self.height[321]), self.params["bridge_step"] + 0.3)
        entry = self.data["rooms"]["t:320"]
        self.assertEqual(entry["bridge"]["banks"], ["t:300", "t:321"])
        self.assertEqual(entry["bridge"]["text_said"]["class"], alone["class"])
        self.assertEqual([row["name"] for row in self.data["report"]["bridges"]], ["A Sloping Bridge", "A Creaking Bridge"])

    def test_the_hands_reading_of_a_bridge_stands(self):
        rooms, mask, key_of, heightmap = with_a_bridge()
        result = rr.read_area(rooms, mask, key_of, heightmap, self.params, self.area,
                              hand={"t:320": {"p": 0.5, "class": "slope", "evidence": "by hand"}})
        self.assertEqual(result["readings"][320]["p"], 0.5)
        self.assertEqual(result["readings"][320]["by"], "hand")

    def test_without_the_name_it_is_a_room_as_any(self):
        rooms, mask, key_of, heightmap = with_a_bridge()
        rooms[320]["name"] = "A Hollow"
        result = rr.read_area(rooms, mask, key_of, heightmap, self.params, self.area)
        self.assertNotIn(320, result["graph"].decks)
        self.assertIsNotNone(result["readings"][320]["p"])


class Round3Trail(unittest.TestCase):
    """Round 3: the main trail is walked end to end; a road through mountains climbs as they do."""

    def test_a_road_through_mountains_is_rough_ground(self):
        rooms, mask, key_of, heightmap = made_up()
        for i in (112, 113):
            rooms[i]["terrain"] = "ROAD"
        rooms[103]["terrain"] = "ROAD"          # beside the stream only: water is neither
        rooms[117]["terrain"] = "ROAD"
        rooms[500] = room("Meadow", 27, 1, "FIELD")
        join(rooms, 117, "n", 500)
        mask.add(500)
        key_of[500] = "t:500"
        main, _, mazes = rr.classify(rooms, mask)
        graph = rr.Graph(rooms, main, mazes, mask)
        self.assertTrue(graph.rough(112) and graph.rough(113))       # a road between roads between mountains
        self.assertTrue(graph.rough(103))
        self.assertFalse(graph.rough(117))                            # a meadow beside it
        edge = graph.edges[(112, 113)]
        self.assertEqual(graph.limit(edge, rr.PARAMS), rr.PARAMS["rough_step_max"])
        self.assertEqual(graph.limit(graph.edges[(116, 117)], rr.PARAMS), rr.PARAMS["step_max"])

    def test_the_main_trail_goes_up_then_down_within_its_walked_steps(self):
        rooms, mask, key_of, heightmap = made_up()
        for k in range(21):
            if k % 2:
                rooms[100 + k]["terrain"] = "FIELD"                    # a walked step of 2.4 on half of it
        rooms[104]["name"], rooms[104]["desc"] = "A Trail above the Rapids", "You stand on a narrow ledge high above the valley."
        params = dict(rr.PARAMS, pass_level=26.0)       # 16 to climb in ten exits of 2.4: it can be walked
        area = {"spine_via": "t:110", "spine_from": "t:100", "spine_to": "t:120"}
        result = rr.read_area(rooms, mask, key_of, heightmap, params, area)
        graph, height = result["graph"], result["height"]
        spine = result["zone"]["spine"]
        self.assertEqual(spine, list(range(100, 121)))
        for a, b in zip(spine, spine[1:]):
            limit = graph.limit(graph.edges[(a, b)], params)
            self.assertLessEqual(abs(height[b] - height[a]), limit + 0.5, (a, b))
        # up, up, then down, down, and the pass stands at its level
        self.assertTrue(all(height[b] > height[a] - 0.5 for a, b in zip(spine[:10], spine[1:11])))
        self.assertTrue(all(height[b] < height[a] + 0.5 for a, b in zip(spine[10:], spine[11:])))
        self.assertAlmostEqual(height[110], 26.0, delta=1.5)
        # a room's own text moves it by no more than the trail can be walked there: the ledge above the rapids is a
        # rise in the trail, not a ledge in it
        self.assertLessEqual(result["trunk_target"][104] - result["zone"]["tent"][104], params["step_max"] + 1e-6)
        data = rr.build_output(result, rooms, mask, key_of, heightmap, None, params, "made-up", {}, {(r["x"], r["y"]) for r in rooms.values()})
        self.assertEqual([c for c in data["climbs"] if c["why"].startswith("forced: on the trunk")], [])


class Round3Together(unittest.TestCase):
    """Round 3: a neighbouring area read and solved with the area; the climbs as a draft layer of ledges."""

    @classmethod
    def setUpClass(cls):
        cls.rooms, cls.mask, cls.key_of, cls.heightmap = made_up()
        # a neighbour south of the western trail: three hill rooms hanging from the trail's room 102 past its stream
        for k, name in enumerate(("Large Hill", "Flat Hill", "Flats")):
            cls.rooms[600 + k] = room(name, 12, -2 - k, "HILLS", "Low hills roll away.")
        join(cls.rooms, 202, "s", 600)
        join(cls.rooms, 600, "s", 601)
        join(cls.rooms, 601, "s", 602)
        cls.rooms[610] = room("Hill Top", 13, -2, "HILLS", "You are standing on top of the hill.")   # under the stream's 203: no exit
        join(cls.rooms, 600, "e", 610)
        cls.key_of.update({i: "t:%d" % i for i in (600, 601, 602, 610)})
        cls.own = set(cls.mask)
        cls.mask |= {600, 601, 602, 610}
        cls.params = dict(rr.PARAMS, pass_level=40.0)
        cls.area = {"spine_via": "t:110", "spine_from": "t:100", "spine_to": "t:120"}
        cls.result = rr.read_area(cls.rooms, cls.mask, cls.key_of, cls.heightmap, cls.params, cls.area)
        cls.today = rr.Heightmap(cls.heightmap.cells + 5.0, 5, 5)
        cls.data = rr.build_output(cls.result, cls.rooms, cls.mask, cls.key_of, cls.heightmap, cls.today, cls.params, "made-up", {},
                                   {(r["x"], r["y"]) for r in cls.rooms.values()}, area_of={600: "hills", 601: "hills", 602: "hills", 610: "hills"})

    def test_the_neighbours_rooms_are_read_and_named(self):
        self.assertEqual(self.data["with"], ["hills"])
        self.assertEqual(self.data["rooms"]["t:601"]["area"], "hills")
        self.assertNotIn("area", self.data["rooms"]["t:110"])
        areas = self.data["report"]["areas"]
        self.assertEqual(areas["hills"]["rooms_read"], 4)
        self.assertEqual(areas["made-up"]["rooms_read"], len(self.result["main"]) - 4)
        self.assertEqual(areas["seam_between_them"]["exits"], 1)              # the stream's room to the Large Hill
        self.assertEqual(areas["seam_between_them"]["over_a_walked_step"], 0)
        self.assertLessEqual(abs(self.result["height"][600] - self.result["height"][202]), self.params["rough_step_max"] + 0.5)

    def test_the_reference_is_the_areas_own(self):
        seen = []

        def read(params):
            seen.append(params["pass_level"])
            return self.result

        # the 95% level of the area's own rooms, not of the two together: no lift where its own rooms reach it
        own_level = float(np.percentile([self.result["height"][i] for i in self.result["main"] if i in self.own], 95))
        _, rounds = rr.calibrate(read, dict(rr.PARAMS), {"p95": own_level - 0.1}, None, self.own)
        self.assertEqual(len(rounds), 1)
        self.assertAlmostEqual(rounds[0]["p95"], own_level, places=2)

    def test_faces_between_rooms_no_exit_joins_are_counted(self):
        faces = self.data["report"]["faces"]
        self.assertGreater(faces["pairs_side_by_side_no_exit_joins"], 0)      # the stream's rooms beside the valley, and others
        self.assertIn("over_16", faces)
        self.assertIn("over_16", faces["today"])

    def test_the_climbs_the_ledge_can_draw_become_a_draft_layer(self):
        by_key = {k: i for i, k in self.key_of.items()}
        data = dict(self.data)
        way_up = next(c for c in data["climbs"] if c["upper"] == "t:301")       # 300 -u-> 301, one cell north
        made = lambda lower, upper, drop=6.0: {"lower": "t:%d" % lower, "upper": "t:%d" % upper, "lower_name": self.rooms[lower]["name"],
                                               "upper_name": self.rooms[upper]["name"], "drop": drop, "why": "the text says steep"}
        data["climbs"] = [way_up, made(108, 300), made(114, 310), made(310, 301, 20.0), made(107, 301)]
        layer, report = rr.climb_layer(data, self.rooms, by_key, {301: "special:t:301"})
        self.assertEqual(sorted(layer["rooms"]), ["t:300"])
        climb = layer["rooms"]["t:300"]["climb"]
        self.assertEqual(sorted(climb), ["evidence", "origin", "rise"])       # no kind: the client derives it
        self.assertAlmostEqual(climb["rise"], way_up["drop"], places=2)
        self.assertLessEqual(climb["rise"], rr.CLIMB_RISE[1])
        self.assertEqual(climb["origin"], "relief")                            # one of OverlaySchema.LINE_ORIGINS
        self.assertEqual(layer["spaces"], {"special:t:301": {"state": "rejected"}})   # a dead-end peak stacked as a space
        self.assertEqual((layer["schema"], layer["world"]), (3, "mume"))
        self.assertEqual(report["placed"], 1)
        self.assertEqual(report["spaces_turned_down"], 1)
        left = {why.split(":")[0]: count for why, count in report["not_drawable_yet"].items()}
        self.assertEqual(left["joined along the ground only"], 2)              # 108 -n-> 300 and 114 -s-> 310
        self.assertEqual(sum(report["not_drawable_yet"].values()), 4)
        self.assertEqual(report["climbs"], 5)
        # round 4: what the client draws for each. A step along an exit of the ground is a slope of the ground
        # (the two rooms are joined: no face, no ledge), steep up to 6.9 and very steep over it.
        becomes = report["what_each_becomes"]
        self.assertEqual(becomes["a ledge"], 1)
        self.assertEqual(sum(count for what, count in becomes.items() if what.startswith("a slope of the ground, up to")), 2)
        self.assertEqual(sum(becomes.values()), 5)
        self.assertAlmostEqual(report["slopes_along_the_ground_degrees"]["max"], 20.6, places=1)   # 6.0 over a room's 16

    def test_a_steep_room_is_drawn_milder(self):
        """Round 4: the draft layer of `relief_scale` (scale_layer())."""
        rooms = {1: {"exs": {"e": [2]}}, 2: {"exs": {"w": [1], "e": [3]}}, 3: {"exs": {"w": [2], "u": [4]}}, 4: {"exs": {"d": [3], "e": [5]}},
                 5: {"exs": {"w": [4]}}, 6: {"exs": {"n": [7]}}, 7: {"exs": {"s": [6]}}, 8: {"exs": {}}}
        by_key = {"t:%d" % i: i for i in rooms}
        room = lambda name, height, klass, terrain="MOUNTAINS", **more: dict({"name": name, "height": height, "class": klass, "terrain": terrain}, **more)
        data = {"area": "made-up", "params": {"rough_step_max": 4.6, "ledge_max": 13.8},
                "rooms": {"t:1": room("A Trail", 10.0, "slope"), "t:2": room("A Trail", 14.0, "slope"),            # steps 4.0: walked
                          "t:3": room("Steep Trail", 23.2, "slope"),                                               # 9.2 from t:2: halfway
                          "t:4": room("Mountain Top", 37.0, "peak"),                                               # 13.8 up from t:3
                          "t:5": room("A Ford", 30.0, "slope"),                                                    # a ford keeps full size
                          "t:6": room("Valley Floor", 5.0, "valley"), "t:7": room("Cliff Edge", 19.0, "shoulder"),
                          "t:8": room("Large Hill", 20.0, "peak", "HILLS", area="hills")},                         # another area's: no line
                "climbs": [{"upper": "t:4", "lower": "t:3", "dir": "u", "why": "way up or down", "drop": 13.8}]}
        layer, counts = rr.scale_layer(data, rooms, by_key)
        scale = {key: line["relief_scale"] for key, line in layer["rooms"].items()}
        self.assertEqual(scale["t:1"], 1.0)                                    # every joined step walked
        self.assertEqual(scale["t:2"], 0.85)                                   # 9.2 to t:3: halfway between 4.6 and 13.8
        self.assertEqual(scale["t:3"], 0.7)                                    # 13.8: the steepest
        self.assertEqual(scale["t:4"], 0.7)                                    # a peak at the head of a climb
        self.assertEqual(scale["t:5"], 1.0)                                    # a ford, whatever its steps
        self.assertEqual(scale["t:6"], 1.0)                                    # a valley's floor, though 14 under the edge
        self.assertEqual(scale["t:7"], 0.7)
        self.assertNotIn("t:8", scale)                                         # the area's own rooms only
        self.assertTrue(all(abs(value * 20 - round(value * 20)) < 1e-9 and 0.7 <= value <= 1.0 for value in scale.values()))
        self.assertEqual(sum(counts.values()), 7)
        self.assertEqual((layer["schema"], layer["world"], layer["spaces"]), (3, "mume", {}))
        # a peak with walked steps is 0.80 at the most
        data["rooms"]["t:4"]["height"] = 26.0
        data["climbs"] = []
        layer, _ = rr.scale_layer(data, rooms, by_key)
        self.assertEqual(layer["rooms"]["t:4"]["relief_scale"], 0.8)

    def test_a_way_up_two_cells_off_or_joined_along_the_ground_is_not_placed(self):
        rooms, mask, key_of, heightmap = made_up()
        rooms[301]["x"] = 20                                                    # drawn two cells off
        by_key = {k: i for i, k in key_of.items()}
        climbs = [{"lower": "t:300", "upper": "t:301", "lower_name": "a", "upper_name": "b", "drop": 6.0, "why": "way up or down"}]
        layer, report = rr.climb_layer({"area": "made-up", "climbs": climbs}, rooms, by_key)
        self.assertEqual(layer["rooms"], {})
        self.assertEqual(list(report["not_drawable_yet"]), ["a way up, but the two do not lie side by side on the grid"])
        rooms[301]["x"] = 18
        join(rooms, 300, "n", 301)
        layer, report = rr.climb_layer({"area": "made-up", "climbs": climbs}, rooms, by_key)
        self.assertEqual(list(report["not_drawable_yet"]), ["a way up, and an exit along the ground joins the two as well"])


class HandSides(unittest.TestCase):
    """The hand's sides (relief_hand.json, `areas.<name>.sides`; 2026-10-02): what a person read of the side
    between two rooms, as bounds of the solve. Off unless the file has them."""

    @classmethod
    def setUpClass(cls):
        cls.params = dict(rr.PARAMS, pass_level=40.0)
        cls.area = {"spine_via": "t:110", "spine_from": "t:100", "spine_to": "t:120"}
        cls.plain = cls.read()

    @classmethod
    def read(cls, sides=None):
        rooms, mask, key_of, heightmap = made_up()
        cls.rooms, cls.key_of = rooms, key_of
        return rr.read_area(rooms, mask, key_of, heightmap, dict(cls.params), cls.area, hand_sides=sides)

    def rise(self, found, upper, lower):
        return found["height"][upper] - found["height"][lower]

    def test_off_it_is_the_reading_as_it_was(self):
        self.assertIsNone(self.plain["hand_sides"])
        self.assertEqual(self.read([])["height"], self.plain["height"])
        self.assertIsNone(rr.hand_sides_report(self.plain, [], self.rooms, self.key_of))

    def test_a_sheer_face_between_two_rooms_no_exit_joins(self):
        """The trail's room 113 stands beside Deep Valley (310, an exit joins it to 114 only): "a cliff", 10."""
        self.assertLess(self.rise(self.plain, 113, 310), 10.0)
        sides = [{"upper": 113, "lower": 310, "least": 10.0}]
        found = self.read(sides)
        self.assertGreaterEqual(self.rise(found, 113, 310), 10.0)
        self.assertLess(self.rise(found, 113, 310), 10.5, "the least, and no more than it needs")
        told = rr.hand_sides_report(found, sides, self.rooms, self.key_of)
        self.assertEqual((told["sides"], told["met"], told["not_met"], told["left_out"]), (1, 1, [], []))
        self.assertEqual((told["rows"][0]["upper"], told["rows"][0]["lower"], told["rows"][0]["met"]), ("t:113", "t:310", True))
        for upper, lower in found["flows"]:
            self.assertGreater(found["height"][upper], found["height"][lower])

    def test_at_most_holds_a_gentle_climb(self):
        """The peak (301) stands a ledge over the mountainside (300); "rises slightly": 2.4 at the most."""
        self.assertGreater(self.rise(self.plain, 301, 300), 2.4)
        found = self.read([{"upper": 301, "lower": 300, "least": 1.0, "most": 2.4}])
        self.assertLessEqual(self.rise(found, 301, 300), 2.4)
        self.assertGreaterEqual(self.rise(found, 301, 300), 1.0)

    def test_the_kept_room_stays_and_the_other_moves(self):
        free = self.read([{"upper": 300, "lower": 310, "least": 30.0}])
        kept = self.read([{"upper": 300, "lower": 310, "least": 30.0, "keep": "upper"}])
        self.assertGreaterEqual(self.rise(free, 300, 310), 30.0)
        self.assertGreaterEqual(self.rise(kept, 300, 310), 30.0)
        self.assertAlmostEqual(kept["height"][300], self.plain["height"][300], places=6)
        self.assertNotAlmostEqual(free["height"][300], self.plain["height"][300], places=1, msg="free, the two share the move")

    def test_two_rooms_of_the_trunk_are_solved_together_and_the_main_trail_stays(self):
        """The trail's room 104 at least 8 over the stream beside it (204): the water is let down, and the rooms
        of the main trail that no side names stay where they stood; the stream still flows down."""
        self.assertLess(self.rise(self.plain, 104, 204), 8.0)
        found = self.read([{"upper": 104, "lower": 204, "least": 8.0}])
        self.assertGreaterEqual(self.rise(found, 104, 204), 8.0)
        for n in range(100, 121):
            if n != 104:
                self.assertAlmostEqual(found["height"][n], self.plain["height"][n], places=6, msg="trail room %d" % n)
        for upper, lower in found["flows"]:
            self.assertGreater(found["height"][upper], found["height"][lower])
        self.assertLess(found["height"][203], self.plain["height"][203], "the water downstream of it goes down with it")

    def test_an_exit_stood_further_apart_than_it_is_walked_is_a_listed_climb(self):
        found = self.read([{"upper": 114, "lower": 310, "least": 10.0}])
        self.assertGreaterEqual(self.rise(found, 114, 310), 10.0)
        row = next(r for r in found["edges"] if {r["a"], r["b"]} == {114, 310})
        self.assertEqual(row["why"], "the hand's file says so")
        walked = self.read([{"upper": 114, "lower": 310, "least": 1.0}])
        row = next(r for r in walked["edges"] if {r["a"], r["b"]} == {114, 310})
        self.assertNotEqual(row["why"], "the hand's file says so")

    def test_two_bounds_on_one_room_are_both_met(self):
        """The looser of two bounds on one room is let go at once: both are met, not their mean."""
        sides = [{"upper": 300, "lower": 108, "least": 12.0, "keep": "lower"}, {"upper": 300, "lower": 107, "least": 14.0, "keep": "lower"}]
        found = self.read(sides)
        told = rr.hand_sides_report(found, sides, self.rooms, self.key_of)
        self.assertEqual(told["met"], 2, told["not_met"])

    def test_an_exit_the_sides_tore_is_found_and_made_dear(self):
        """The trail's room 113 ten over Deep Valley tears the walked exit from 114 down into the valley. It is
        found, and read again it is dear: it gives no further, and the side comes out short and says so (here the
        trail is held, so the exit cannot be mended: on a map it is the rooms that move)."""
        sides = [{"upper": 113, "lower": 310, "least": 10.0}]
        found = rr.read_area(*made_up(), dict(self.params), self.area, hand_sides=sides)
        torn = rr.torn_exits(self.plain, found, self.params)
        self.assertEqual(torn, {(114, 310)})
        again = rr.read_area(*made_up(), dict(self.params), self.area, hand_sides=sides, hand_walked=torn)
        row = next(r for r in again["edges"] if {r["a"], r["b"]} == {114, 310})
        self.assertEqual(row["price"], rr.HAND_WALKED_PRICE)
        self.assertLess(self.rise(again, 114, 310), self.rise(found, 114, 310))
        told = rr.hand_sides_report(again, sides, self.rooms, self.key_of)
        self.assertEqual(told["met"], 0, "short of its bound, and reported")
        self.assertGreater(told["rows"][0]["rise"], 9.9)

    def test_an_exit_a_side_itself_stands_apart_is_not_a_torn_one(self):
        found = self.read([{"upper": 114, "lower": 310, "least": 10.0}])
        self.assertEqual(rr.torn_exits(self.plain, found, self.params), set())

    def test_a_room_the_reading_does_not_read_is_left_out_and_said(self):
        sides = [{"upper": 310, "lower": 400, "least": 5.0}]
        found = self.read(sides)
        self.assertEqual(found["hand_sides"]["rows"], [])
        told = rr.hand_sides_report(found, sides, self.rooms, self.key_of)
        self.assertEqual([(item["upper"], item["lower"], item["why"]) for item in told["left_out"]],
                         [("t:310", "t:400", "a room the reading does not read")])
        self.assertEqual(found["height"], self.plain["height"])


if __name__ == "__main__":
    unittest.main()


MASKS = {"a": {"mask": []}}


def cell(key):
    return int(key.split(":")[1]), 0


class Restamp(unittest.TestCase):
    def reading(self, folder, rooms, ring, with_=()):
        import json
        path = os.path.join(folder, "relief.json")
        with open(path, "w", encoding="utf-8") as handle:
            json.dump({"area": "a", "with": list(with_), "inputs": {"map": {"file": "old", "sha1": "0" * 40}},
                       "rooms": {key: dict(at=list(cell(key)), name=key, terrain="HILLS", height=1.0) for key in rooms},
                       "ring": [{"room": key, "height": 2.0, "at": list(cell(key)), "name": key} for key in ring]}, handle)
        return path

    def known(self, *keys):
        return {key: {"x": cell(key)[0], "y": cell(key)[1], "name": key, "terrain": "HILLS"} for key in keys}

    def test_a_reading_of_this_maps_rooms_is_put_into_the_store_with_no_map_digest(self):
        import tempfile
        from bake.shared import step_pieces
        with tempfile.TemporaryDirectory() as folder:
            path = self.reading(folder, ["mm:1", "mume:2"], ["mm:3"])
            store_file = os.path.join(folder, "pieces.sqlite")
            with open(path, encoding="utf-8") as handle:
                before = handle.read()
            self.assertIsNone(rr.put_reading(path, {}, self.known("mm:1", "mume:2", "mm:3"), MASKS, store_file))
            data = step_pieces.relief("a", store_file)
            self.assertEqual(data["inputs"]["map"], {"file": "old"})
            self.assertEqual(sorted(data["rooms"]), ["mm:1", "mume:2"])
            self.assertEqual(data["ring"], [{"room": "mm:3", "height": 2.0, "at": [3, 0], "name": "mm:3"}])
            with open(path, encoding="utf-8") as handle:
                self.assertEqual(handle.read(), before)

    def test_a_reading_read_where_the_client_stands_its_rooms_passes_1r_preflight_and_the_bake_alike(self):
        import copy
        import json
        import tempfile
        from bake.inputs import spaces
        from bake.land import knowledge
        mmapper = {1: {"x": 1, "y": 0, "z": 0, "name": "mm:1", "terrain": "HILLS"},
                   3: {"x": 3, "y": 0, "z": 0, "name": "mm:3", "terrain": "HILLS"}}
        id_of = {"mm:1": 1, "mm:3": 3}
        answer = {"positions": {"1": [5.2, 7.0, 0.0], "3": [3.0, -2.0, 0.0]}}
        read = copy.deepcopy(mmapper)
        rr.stand_as_the_client(read, answer)
        data = {"area": "a", "with": [], "inputs": {"map": {"file": "m"}}, "climbs": [], "cues": [],
                "rooms": {"mm:1": dict(at=[read[1]["x"], read[1]["y"]], **knowledge.map_cell_of(read[1]), name="mm:1", terrain="HILLS", height=1.0)},
                "ring": [dict(room="mm:3", height=2.0, at=[read[3]["x"], read[3]["y"]], **knowledge.map_cell_of(read[3]), name="mm:3")]}
        self.assertEqual((data["rooms"]["mm:1"]["at"], data["rooms"]["mm:1"]["mmapper"]), ([5, 7], [1, 0]))
        baked = copy.deepcopy(mmapper)
        spaces.apply_positions(baked, {1: (5, 7, 0), 3: (3, -2, 0)})
        by_key = {key: mmapper[i] for key, i in id_of.items()}
        for moved in (None, (1, 1)):
            reading = copy.deepcopy(data)
            if moved:
                reading["rooms"]["mm:1"]["mmapper"] = list(moved)
            with tempfile.TemporaryDirectory() as folder:
                path = os.path.join(folder, "relief.json")
                with open(path, "w", encoding="utf-8") as handle:
                    json.dump(reading, handle)
                put = rr.put_reading(path, {}, by_key, MASKS, os.path.join(folder, "pieces.sqlite"))
            preflight = knowledge.relief_problem(reading, "r", "a", by_key)
            if not moved:
                self.assertEqual((put, preflight), (None, ""))
                self.assertEqual(knowledge.load_relief("a", id_of, baked, data=reading)["heights"], {1: 1.0})
                continue
            self.assertIn("where this map has them not", put)
            self.assertIn("where this map has them not", preflight)
            with self.assertRaises(SystemExit) as refused:
                knowledge.load_relief("a", id_of, baked, data=reading)
            self.assertIn("where this map has them not", str(refused.exception.code))

    def test_a_reading_naming_a_room_this_map_has_not_or_read_with_other_areas_is_not_put(self):
        import tempfile
        with tempfile.TemporaryDirectory() as folder:
            path = self.reading(folder, ["mm:1"], ["mm:9"])
            store_file = os.path.join(folder, "pieces.sqlite")
            self.assertIn("names rooms this map has not", rr.put_reading(path, {}, self.known("mm:1"), MASKS, store_file))
            moved = dict(self.known("mm:1", "mm:9"), **{"mm:9": {"x": 8, "y": 0, "name": "mm:9", "terrain": "HILLS"}})
            self.assertIn("where this map has them not", rr.put_reading(path, {}, moved, MASKS, store_file))
            recipe = {"facts": {"areas": {"a": {"relief_with": ["b"]}}}}
            self.assertIn("relief_with", rr.put_reading(path, recipe, self.known("mm:1", "mm:9"), MASKS, store_file))
            self.assertFalse(os.path.exists(store_file))

    def test_a_restamp_with_out_is_refused_before_anything_is_read(self):
        import contextlib
        import io
        with self.assertRaises(SystemExit) as caught, contextlib.redirect_stderr(io.StringIO()) as err:
            rr.main(["--restamp", "--out=/x/relief.json"])
        self.assertEqual(caught.exception.code, 2)
        self.assertIn("never --out", err.getvalue())

    def test_a_reading_of_an_area_with_no_mask_or_of_none_is_not_put(self):
        import json
        import tempfile
        with tempfile.TemporaryDirectory() as folder:
            path = self.reading(folder, ["mm:1"], [])
            store_file = os.path.join(folder, "pieces.sqlite")
            for area in ("b", None):
                with open(path, encoding="utf-8") as handle:
                    data = json.load(handle)
                data["area"] = area
                with open(path, "w", encoding="utf-8") as handle:
                    json.dump(data, handle)
                self.assertIn("no area of the area masks", rr.put_reading(path, {}, self.known("mm:1"), MASKS, store_file) or "", area)
            self.assertFalse(os.path.exists(store_file))
