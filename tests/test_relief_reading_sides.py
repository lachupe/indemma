"""Checks tools/relief_reading_sides.py (the room readings' stated rises as sides of a relief reading, TODO MAPEDIT.19)
and what tools/relief_read.py does with such a file: on a made-up map, a quoted rise is a side with its sentence, a
context row is none, a way up `++` between two rooms of open country is a side and one into a tree is not, a room
outside the area and a pair the hand has give none; relief_read takes a generated file less the hand's pairs; and it
refuses a land that was baked with the area (the ring's trap). And the work-up of 2026-10-08 (the readings' feed into
the block's land): a sentence that compares the room's height with a named way is a derived row of the basis
`compared` ("descended a bit ... from when you were east of here": a bit, with an upper bound), added to a copy and
only where the reader quoted nothing on that way; a way up or down in open country has its grade's amount; a quote
that says the way is blocked gives no side; a generated side is an order in the solve (let go once the rooms stand
past it) where the hand's is a measure, and two water rooms are left to the channel.

    python3 -m unittest tests.test_relief_reading_sides
"""
# reads: world
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import relief_read as rr  # noqa: E402
import relief_reading_sides as rs  # noqa: E402


def room(name, terrain, x, y, exs, server, desc=""):
    return dict(name=name, desc=desc, area="A", server=server, terrain=terrain, x=x, y=y, z=0,
                ex={d: t[0] for d, t in exs.items()}, exs=exs, xf={d: set() for d in exs})


def reading(rises=(), stance=None):
    verdicts = {"stance": [stance, "stated", "x"]} if stance else {}
    return {"verdicts": verdicts, "rises": [list(r) for r in rises], "features": []}


def made_up():
    mm = {
        1: room("The Ford", "SHALLOW", 0, 0, {"n": [2]}, "1"),
        2: room("Foothills", "HILLS", 0, 1, {"s": [1], "w": [3]}, "2"),
        3: room("Climbing", "HILLS", -1, 1, {"e": [2], "u": [4]}, "3"),
        4: room("Halfway", "MOUNTAINS", -2, 1, {"d": [3], "u": [5], "w": [6]}, "4"),
        5: room("Up an Oak", "FOREST", -2, 1, {"d": [4]}, "5"),
        6: room("The Saddle", "MOUNTAINS", -3, 1, {"e": [4], "w": [7]}, "6"),
        7: room("Outside", "FIELD", -4, 1, {"e": [6]}, "7"),
    }
    keys = {i: "mume:%d" % i for i in mm}
    readings = {
        1: reading([("north", "+", "stated", "boulders have fallen from the")]),
        2: reading([("west", "+", "stated", "rise up sharply to the west"), ("south", "-", "context", "near:The Ford")]),
        3: reading([("up", "++", "stated", "you must climb up the steep"), ("east", "-", "context", "near:Foothills")]),
        4: reading([("up", "++", "stated", "climb the oak"), ("west", "-", "context", "near:The Saddle")]),
        5: reading([], stance="aloft_tree"),
        6: reading([("east", "+", "context", "near:Halfway"), ("west", "-", "stated", "the land falls away west")]),
        7: reading([]),
    }
    return mm, keys, readings


class Sides(unittest.TestCase):
    def setUp(self):
        self.mm, self.keys, self.readings = made_up()
        self.mask = ["mume:%d" % i for i in range(1, 7)]

    def by_pair(self, **more):
        sides, counts = rs.sides_of(self.mask, self.mm, self.keys, self.readings, "tiny", **more)
        return {(row["upper"], row["lower"]): row for row in sides}, counts

    def test_a_quoted_rise_is_a_side_with_its_sentence(self):
        sides, _ = self.by_pair()
        self.assertEqual(sides[("mume:2", "mume:1")]["least"], 0.5)
        self.assertIn("boulders have fallen from the", sides[("mume:2", "mume:1")]["why"])
        self.assertEqual(sides[("mume:3", "mume:2")]["least"], 0.5)
        self.assertEqual(sides[("mume:3", "mume:2")]["basis"], "stated")

    def test_a_way_up_in_open_country_is_a_side_and_one_into_a_tree_is_not(self):
        sides, counts = self.by_pair()
        self.assertEqual(sides[("mume:4", "mume:3")]["least"], 4.6)      # a climb of the land: the grade's amount
        self.assertEqual(sides[("mume:4", "mume:3")]["why"].split(":")[0], "room reading (a way up or down in open country)")
        self.assertNotIn(("mume:5", "mume:4"), sides)
        self.assertEqual(counts["a storey of something built, dug or aloft (not the land's)"], 1)

    def test_a_context_row_and_a_room_outside_the_area_give_none(self):
        sides, counts = self.by_pair()
        self.assertNotIn(("mume:4", "mume:6"), sides)      # 6 says east + by its neighbour's name only
        self.assertNotIn(("mume:6", "mume:7"), sides)      # 7 is outside the mask
        self.assertEqual(counts["a room outside the area"], 1)
        self.assertEqual(len(sides), 3)

    def test_the_grade_is_asked_for_only_by_name_and_the_hands_pair_is_left(self):
        sides, _ = self.by_pair(least="grade")
        self.assertEqual((sides[("mume:2", "mume:1")]["least"], sides[("mume:4", "mume:3")]["least"]), (1.5, 4.6))
        sides, counts = self.by_pair(hand_pairs={frozenset(("mume:2", "mume:1"))})
        self.assertNotIn(("mume:2", "mume:1"), sides)
        self.assertEqual(counts["the hand has a side for the pair"], 1)


class Intake(unittest.TestCase):
    def test_a_generated_file_is_taken_less_the_hands_pairs_and_the_bad_rows(self):
        by_key = {"mume:%d" % i: i for i in range(1, 5)}
        hand = [{"upper": 2, "lower": 1, "least": 2.3, "why": "the hand"}]
        generated = {"tiny": {"sides": [
            {"upper": "mume:2", "lower": "mume:1", "least": 0.5, "why": "room reading: x"},
            {"upper": "mume:3", "lower": "mume:2", "least": 0.5, "why": "room reading: y"},
            {"upper": "mume:4", "lower": "mume:9", "least": 0.5, "why": "room reading: z"},
            {"upper": "mume:4", "lower": "mume:3", "why": "room reading: no bound"}]},
            "other": {"sides": [{"upper": "mume:4", "lower": "mume:3", "least": 1.0, "why": "another area's"}]}}
        taken, left = rr.generated_sides(generated, ["tiny"], by_key, hand)
        self.assertEqual([(row["upper"], row["lower"], row["least"]) for row in taken], [(3, 2, 0.5)])
        self.assertEqual(left, {"the hand's side, or an earlier one, has the pair": 1, "a room that is not in the map": 1,
                                "no bound or no evidence": 1})

    def test_a_land_baked_with_the_area_is_refused(self):
        with tempfile.TemporaryDirectory() as folder:
            with open(os.path.join(folder, "world.json"), "w") as handle:
                json.dump({"heights": {"layer": {"applied": ["noc", "tiny", "redhorn"]}}}, handle)
            refusal = rr.world_refusal(folder, ["tiny", "beside"])
            self.assertIn("baked WITH tiny", refusal)
            self.assertIn("with tiny marked `draft`", refusal)
            self.assertEqual(rr.world_refusal(folder, ["beside"]), "")
        self.assertEqual(rr.world_refusal("/nonexistent", ["tiny"]), "")

    def test_the_shipped_land_is_refused_for_the_block_it_holds(self):
        world = os.path.join(ROOT, "data", "world")
        self.assertIn("misty-block", rr.world_refusal(world, ["misty-block", "eoghha-hills"]))


from bake.facts import terrain_facts as tf  # noqa: E402

GREY = ("Strange tracks on the ground lead to the north. You have descended a bit in\nelevation from when you were "
        "east of here, and you are now surrounded completely\nby mountains.")


class Compared(unittest.TestCase):
    """terrain_facts.compared_rows() and with_compared(): the derived rows."""

    def rows(self, desc, exits="nsew"):
        exs = {d: [10 + k] for k, d in enumerate(exits)}
        return [(way, mark) for way, mark, _, _ in tf.compared_rows(room("Here", "MOUNTAINS", 0, 0, exs, "1", desc))]

    def test_the_travellers_own_way_is_a_rise_on_the_way_named(self):
        self.assertEqual(self.rows(GREY), [("east", "+~")])
        self.assertEqual(self.rows(GREY, "nw"), [])                    # the way named is no exit of the room
        self.assertEqual(self.rows("You have climbed up from the west and stand on a ledge."), [("west", "-")])

    def test_the_grounds_run_gives_both_ends(self):
        self.assertEqual(self.rows("Ground slopes down from west to east."), [("east", "-"), ("west", "+")])
        self.assertEqual(self.rows("The trail descends at a sharp angle from the west to the east, leading down."),
                         [("east", "--"), ("west", "++")])
        self.assertEqual(self.rows("The trail descends from the foothills to the west and plunges into a forest."), [("west", "+")])
        self.assertEqual(self.rows("The ground here is a bit lower than the grassy plains and meadows to the west and north."),
                         [("north", "+~"), ("west", "+~")])

    def test_what_is_no_comparison_gives_nothing(self):
        for text in ("There appears to be a ridge rising from the fields to the east.",          # a sight
                     "The broad staircase climbs away from you to the north.",                   # away from: the other sense
                     "You can descend from this place to the east and the west.",
                     "A gloomy silence descends upon the roadway from the south.",
                     "The ceiling is lower here than to the north.",
                     "A staircase winds along the cavern descending from southwest to the north.",
                     "Climbing up from the lower slopes of the hill to the north-west, it winds on."):
            self.assertEqual(self.rows(text), [], text)

    def test_the_stored_reading_is_copied_and_the_readers_quote_stands(self):
        mm = {1: room("Grey Mountains", "MOUNTAINS", 0, 0, {"e": [2], "n": [3]}, "1", GREY),
              2: room("The Top", "MOUNTAINS", 3, 0, {"w": [1]}, "2"),
              3: room("Cavern", "CAVERN", 0, 1, {"s": [1]}, "3", "The ground slopes down from the cliff to the south.")}
        stored = {1: reading([("east", "+", "context", "near:The Top"), ("north", "=", "context", "near:Cavern")]),
                  2: reading([("west", "-", "context", "near:Grey Mountains")]),
                  3: reading([("south", "-", "stated", "slopes down")])}
        before = json.dumps(stored, sort_keys=True)
        out, info = tf.with_compared(mm, stored)
        self.assertEqual(json.dumps(stored, sort_keys=True), before)             # nothing stored is edited
        self.assertEqual(out[1]["rises"], [["north", "=", "context", "near:Cavern"], ["east", "+~", "compared", GREY.replace("\n", " ").split(". ")[1]]])
        self.assertIs(out[2], stored[2])
        self.assertEqual([(row["room"], row["way"], row["mark"], row["had"]) for row in info["added"]], [(1, "east", "+~", ["+ context"])])
        self.assertEqual([(row["room"], row["way"]) for row in info["against"]], [(3, "south")])    # the reader's quote says down
        self.assertIs(out[3], stored[3])

    def test_a_bit_is_a_side_with_an_upper_bound_by_the_ways_length(self):
        mm = {1: room("Grey Mountains", "MOUNTAINS", 0, 0, {"e": [2]}, "1", GREY), 2: room("The Top", "MOUNTAINS", 3, 0, {"w": [1]}, "2")}
        keys = {1: "mume:1", 2: "mume:2"}
        out, _ = tf.with_compared(mm, {1: reading([("east", "+", "context", "near:The Top")]), 2: reading([("west", "-", "context", "near:Grey Mountains")])})
        sides, counts = rs.sides_of(["mume:1", "mume:2"], mm, keys, out, "tiny")
        self.assertEqual([(row["upper"], row["lower"], row["least"], row["most"], row["basis"]) for row in sides],
                         [("mume:2", "mume:1", 0.25, 7.2, "compared")])
        self.assertIn("You have descended a bit in elevation from when you were east of here", sides[0]["why"])
        plain, _ = rs.sides_of(["mume:1", "mume:2"], mm, keys, {1: reading([("east", "+", "context", "near:The Top")]), 2: reading([])}, "tiny")
        self.assertEqual(plain, [])                                              # without the derived row: context, no side


class TheSolvesUse(unittest.TestCase):
    def test_a_way_up_marked_plus_has_a_step_and_a_half(self):
        mm, keys, readings = made_up()
        readings[3] = reading([("up", "+", "stated", "Up and up you go.")])
        sides, _ = rs.sides_of(["mume:%d" % i for i in range(1, 7)], mm, keys, readings, "tiny")
        self.assertEqual({(row["upper"], row["lower"]): row["least"] for row in sides}[("mume:4", "mume:3")], 1.5)

    def test_a_quote_that_says_the_way_is_blocked_is_no_side(self):
        mm, keys, readings = made_up()
        readings[2] = reading([("west", "++", "stated", "a tall cliff blocks your way")])
        sides, counts = rs.sides_of(["mume:%d" % i for i in range(1, 7)], mm, keys, readings, "tiny")
        self.assertNotIn(("mume:3", "mume:2"), {(row["upper"], row["lower"]) for row in sides})
        self.assertEqual(counts["the quote says the way is blocked: a sight, not the way's rise"], 1)

    def test_an_implied_row_that_names_no_rise_is_a_sight(self):
        mm, keys, readings = made_up()
        mask = ["mume:%d" % i for i in range(1, 7)]
        readings[1] = reading([("north", "+", "implied", "a mountain chain in the north")])
        sides, counts = rs.sides_of(mask, mm, keys, readings, "tiny")
        self.assertNotIn(("mume:2", "mume:1"), {(row["upper"], row["lower"]) for row in sides})
        self.assertEqual(counts["an implied row whose words name no rise or fall: a sight or a destination"], 1)
        readings[1] = reading([("north", "+", "implied", "the trail climbs ever upward")])
        sides, _ = rs.sides_of(mask, mm, keys, readings, "tiny")
        self.assertIn(("mume:2", "mume:1"), {(row["upper"], row["lower"]) for row in sides})
        readings[1] = reading([("north", "+", "stated", "a mountain chain in the north")])      # a stated row is not asked
        sides, _ = rs.sides_of(mask, mm, keys, readings, "tiny")
        self.assertIn(("mume:2", "mume:1"), {(row["upper"], row["lower"]) for row in sides})

    def test_an_order_is_let_go_where_a_measure_is_an_equality(self):
        # Two rooms whose own targets stand 10 apart, started the wrong way round: the bound is broken at first.
        nodes, target, weight, start = ["a", "b"], {"a": 0.0, "b": 10.0}, {"a": 1.0, "b": 1.0}, {"a": 5.0, "b": 0.0}
        params = dict(rr.PARAMS)
        measure, _ = rr.solve(nodes, {}, target, weight, [], [("b", "a", 0.6, rr.HAND_SIDE_WEIGHT, 0.01)], params, start)
        order, _ = rr.solve(nodes, {}, target, weight, [], [("b", "a", 0.55, rr.READING_SIDE_WEIGHT, rr.READING_SIDE_RELEASE)], params, start)
        self.assertAlmostEqual(measure["b"] - measure["a"], 0.6, places=2)       # the hand's cliff: exactly as measured
        self.assertAlmostEqual(order["b"] - order["a"], 10.0, places=2)          # the reading's order: at least, and free above

    def test_a_generated_side_between_two_water_rooms_is_left_to_the_channel(self):
        class Graph:
            node_of = {1: 1, 2: 2, 3: 3}

            @staticmethod
            def water(node):
                return node in (1, 2)
        sides = [{"upper": 1, "lower": 2, "least": 0.5, "generated": True}, {"upper": 3, "lower": 2, "least": 0.5, "generated": True},
                 {"upper": 2, "lower": 1, "most": 2.3}]
        rows, left = rr.hand_side_rows(Graph, sides)
        self.assertEqual([(row["upper"], row["lower"], row["generated"]) for row in rows], [(3, 2, True), (2, 1, False)])
        self.assertEqual(left, [{"entry": 0, "why": "both rooms are water: the channel and the lakes have its levels"}])


if __name__ == "__main__":
    unittest.main()
