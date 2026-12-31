"""The bake's closed sides (BAKE.5 part 6, S3 step 2, bake/side_plan/closed_sides.py): its numbers are CliffSide's, and its rule on a made-up
land closes a side exactly where the land steps, the words hold or a reading says, and never where a fact is not held.

    python3 -m unittest tests.test_closed_sides
"""
import os
import re
import sys
import unittest

import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, ROOT)
from bake.side_plan import closed_sides as cs  # noqa: E402

BOX = {"west": 0, "east": 3, "south": 0, "north": 3}


def room(cell_x, cell_y, floor=0.0, sides="SSSS"):
    i0, j0 = cell_x * 8, (BOX["north"] - cell_y) * 8
    return {"floor": floor, "sides": sides, "core": [i0 + 2, i0 + 6, j0 + 2, j0 + 6], "inset": [2, 2, 2, 2]}


def land(step):
    """4 x 4 cells of fine points; the east half (cells 2 and 3) `step` units higher."""
    fine = np.zeros((32, 32), np.float32)
    fine[:, 16:] = step
    return fine


def partial_land(step, rows=(0, 11)):
    """Like land(), the east half `step` higher, but only in the fine rows `rows` (first, last): the face runs along part of the side."""
    fine = np.zeros((32, 32), np.float32)
    fine[rows[0]:rows[1] + 1, 16:] = step
    return fine


class Numbers(unittest.TestCase):
    def test_constants_are_the_clients(self):
        with open(os.path.join(ROOT, "src", "runtime", "ground", "cliff_side.gd"), encoding="utf-8") as handle:
            text = handle.read()

        def const(name):
            return float(re.search(r"const %s: \w+ = ([-0-9.]+)" % name, text).group(1))
        self.assertEqual(const("LAND_STEP"), cs.LAND_STEP)
        self.assertEqual(const("CLIFF_POINTS"), cs.CLIFF_POINTS)
        self.assertEqual(const("READ_INSIDE"), cs.READ_INSIDE)
        self.assertEqual(const("READ_ACROSS"), cs.READ_ACROSS)
        self.assertEqual(const("STEEP_DX"), cs.STEEP_DX)
        self.assertEqual(const("STEEP_SLOPE"), cs.STEEP_SLOPE)
        along = re.search(r"CLIFF_ALONG: Array\[float\] = \[([^\]]*)\]", text).group(1)
        self.assertEqual(tuple(float(v) for v in along.split(",")), cs.CLIFF_ALONG)


class Rule(unittest.TestCase):
    def rooms(self):
        return {"1": room(1, 2), "2": room(2, 2)}      # side by side, the line between them at the step

    def run_rule(self, step, rooms=None, kinds=None):
        rooms = rooms or self.rooms()
        listing = []
        cs.apply(rooms, land(step), None, BOX, kinds or {}, set(), None, None, listing)
        return rooms, listing

    def test_a_face_closes_both_rooms_of_the_edge(self):
        rooms, _ = self.run_rule(8.0)
        self.assertEqual(rooms["1"]["sides"][1], "C")
        self.assertEqual(rooms["2"]["sides"][3], "C")

    def test_flat_land_opens_a_stale_letter(self):
        rooms = self.rooms()
        rooms["1"]["sides"] = "SCSS"
        rooms, _ = self.run_rule(0.0, rooms)
        self.assertNotEqual(rooms["1"]["sides"][1], "C")

    def test_a_fact_the_land_does_not_hold_opens(self):
        rooms = self.rooms()
        rooms["1"]["side_facts"] = {"e": ["up", 10.0, 2.0]}
        rooms, _ = self.run_rule(8.0, rooms)
        self.assertNotEqual(rooms["1"]["sides"][1], "C")

    def test_a_walked_exit_leaves_the_letter_to_the_exits_rule(self):
        rooms = self.rooms()
        listing = []
        exits = {"1": [("east", ["2"], ["EXIT"], [])]}
        cs.apply(rooms, land(8.0), None, BOX, {}, set(), exits, {}, listing)
        self.assertEqual(rooms["1"]["sides"][1], "S")


class Review(unittest.TestCase):
    """Mapedit's review of S3 step 2 (31 sides): the patterns, not the rooms."""

    def pair(self):
        return {"1": room(1, 2), "2": room(2, 2)}

    def run_rule(self, fine, rooms, kinds=None, levels=None, exits=None):
        listing = []
        cs.apply(rooms, fine, None, BOX, kinds or {}, set(), exits, {}, listing, levels=levels)
        return rooms

    def test_the_partial_land_steps_some_points_only(self):
        rooms = self.pair()
        blocks = cs.blocks_of(rooms, BOX)
        points = cs.face(partial_land(8.0), None, BOX, blocks, {("1", "e")})[("1", "e")][0]
        self.assertTrue(0 < points < cs.CLIFF_POINTS, points)

    def test_a_terrain_fact_does_not_close_a_partial_face(self):
        rooms = self.pair()
        rooms["1"]["side_facts"] = {"e": ["up", 6.0, 6.0]}           # held, from the terrain's rock mass: no `fact_words`
        self.assertNotEqual(self.run_rule(partial_land(8.0), rooms)["1"]["sides"][1], "C")

    def test_a_fact_of_the_words_closes_a_partial_face(self):
        rooms = self.pair()
        rooms["1"]["side_facts"] = {"e": ["up", 6.0, 6.0]}
        rooms["1"]["fact_words"] = {"e": "cliff"}
        self.assertEqual(self.run_rule(partial_land(8.0), rooms)["1"]["sides"][1], "C")

    def test_cliff_words_keep_a_closed_side_without_a_face(self):
        rooms = self.pair()
        rooms["1"]["sides"] = "SCSS"
        rooms["1"]["fact_words"] = {"e": "precipice"}
        self.assertEqual(self.run_rule(land(0.0), rooms)["1"]["sides"][1], "C")

    def test_cliff_words_do_not_close_an_open_side_without_a_face(self):
        rooms = self.pair()
        rooms["1"]["fact_words"] = {"e": "cliff"}
        self.assertNotEqual(self.run_rule(land(0.0), rooms)["1"]["sides"][1], "C")

    def test_a_cleft_or_a_slope_is_no_cliff_word(self):
        for kind in ("cleft", "steep", "rock", "mountains"):
            self.assertNotIn(kind, cs.WALL_KINDS)
        self.assertFalse(cs.wall_fact({"kind": "cliff", "source": "terrain"}))
        self.assertFalse(cs.wall_fact({"kind": "cliff", "source": "catalogue exit"}))
        self.assertTrue(cs.wall_fact({"kind": "chasm", "source": "reading"}))

    def test_a_water_rooms_closed_side_is_c_but_the_bank_across_is_the_lands(self):
        rooms = self.pair()
        rooms["2"]["closed"] = "w"
        rooms["2"]["sides"] = "SSSC"
        rooms["1"]["sides"] = "SCSS"
        rooms = self.run_rule(land(0.0), rooms)
        self.assertEqual(rooms["2"]["sides"][3], "C")
        self.assertNotEqual(rooms["1"]["sides"][1], "C")

    def test_a_room_of_another_level_is_not_across(self):
        rooms = self.pair()
        rooms["1"]["sides"] = "SCSS"
        exits = {"2": [("west", ["99"], ["EXIT"], [])]}              # the room "across" is a storey below: its exit is not this edge's
        levels = {"1": 1, "2": 0}
        self.assertEqual(self.run_rule(land(8.0), rooms, exits=exits, levels=levels)["1"]["sides"][1], "C")
        rooms = self.pair()
        rooms["1"]["sides"] = "SCSS"
        self.assertNotEqual(self.run_rule(land(8.0), rooms, exits=exits, levels={"1": 0, "2": 0})["1"]["sides"][1], "C")

    def test_an_implied_scree_opens_nothing_a_stated_one_does(self):
        implied = {"2": {"w": {"kind": "scree", "evidence": 'scree (implied) "the western ones"'}}}
        stated = {"2": {"w": {"kind": "scree", "evidence": 'scree (stated) "loose scree to the west"'}}}
        self.assertEqual(self.run_rule(land(8.0), self.pair(), implied)["1"]["sides"][1], "C")
        self.assertNotEqual(self.run_rule(land(8.0), self.pair(), stated)["1"]["sides"][1], "C")

    def test_a_side_the_land_steps_over_a_storey_is_never_s(self):
        row = {"floor": 1.0}
        self.assertEqual(cs.demoted(row, [], 6.0), "T")
        self.assertEqual(cs.demoted(row, [], 1.0), "S")
        self.assertEqual(cs.demoted(row, [{"floor": 2.0}], 6.0), "T")
        self.assertEqual(cs.demoted(row, [{"floor": 1.0}], 0.0), "F")


class Barrier(unittest.TestCase):
    """Mapedit's second review (12 sides): a barrier word and the side's direction in one sentence keep a closed side C against a fact
    the land does not hold; INDOORS rooms never open through one. Made-up rows from the rooms' words."""

    def sides_of(self, desc):
        return cs.barrier_sides(desc)

    def test_the_named_cases_keep_c(self):
        cases = {
            "113163 s": ("Walls of steep rock surround this ravine. The ravine ends in a rocky wall to the south.", "s"),
            "115302 s": ("A small pond lies close to the sheer cliff that marks the beginning of the mountainous land to the south.", "s"),
            "118398 s": ("This hill rises toward the southeast, ending in a sudden cliff.", "s"),
            "120616 s": ("The hills narrow here between fields to the north and a cliff edge to the south.", "s"),
            "15681 e": ("Southwards rises a cliff, and to the east a large stone outcrop makes travel impossible that way.", "e"),
            "113891 s": ("The grass turns darker to the south, ending in an impassable wall of thorny, dead brush.", "s"),
        }
        for name, (desc, letter) in cases.items():
            self.assertIn(letter, self.sides_of(desc), name)
        self.assertEqual(self.sides_of("This hill rises toward the southeast, ending in a sudden cliff."), {"s", "e"})

    def test_the_named_cases_stay_open(self):
        self.assertEqual(self.sides_of("The plain ends along the edge of the cliff to the west. The cracks become fewer towards the north."), {"w"})     # 15680 n
        self.assertNotIn("n", self.sides_of("Near to the east, a wide ravine opens between the mountain top. Cliffs loom to the east."))             # 119156 n
        self.assertEqual(self.sides_of("These hidden drops and clefts require care. A line of narrow crevices blocks travel to the east and south."), set())   # 117438 s
        self.assertEqual(self.sides_of("Ruins of a small structure lie here, the sunken walls are hard to distinguish. The hills lie to the east."), set())   # 115359 e
        self.assertEqual(self.sides_of("The stone walls of the ruin stand to the east."), set())
        self.assertEqual(self.sides_of("Several bedrolls line the walls of the tent to the west."), set())

    def run_rule(self, desc_by_room, rooms=None, indoors=()):
        rooms = rooms or {"1": room(1, 2, sides="SCSS"), "2": room(2, 2, sides="SSSC")}
        for rid in rooms:
            rooms[rid]["side_facts"] = {}
        rooms["1"]["side_facts"] = {"e": ["up", 10.0, 2.0]}                 # not held on the land
        barriers = {rid: cs.barrier_sides(desc) for rid, desc in desc_by_room.items()}
        cs.apply(rooms, land(0.0), None, BOX, {}, set(), None, None, [], barriers=barriers, indoors=indoors)
        return rooms

    def test_a_barrier_sentence_keeps_the_side_against_a_fact_not_held(self):
        rooms = self.run_rule({"1": "To the east a cliff drops away."})
        self.assertEqual(rooms["1"]["sides"][1], "C")

    def test_a_side_is_shared_the_room_across_closes_it_for_both(self):
        rooms = self.run_rule({"1": "Fields lie about.", "2": "Towards the west a large stone outcrop makes travel impossible."})
        self.assertEqual(rooms["1"]["sides"][1], "C")
        self.assertEqual(rooms["2"]["sides"][3], "C")

    def test_other_words_open_it(self):
        rooms = self.run_rule({"1": "To the west a cliff drops away. The cracks fade towards the east."})
        self.assertNotEqual(rooms["1"]["sides"][1], "C")

    def test_an_indoors_room_never_opens_through_a_fact_not_held(self):
        rooms = self.run_rule({"1": "A tent."}, indoors={"1"})
        self.assertEqual(rooms["1"]["sides"][1], "C")
        rooms = self.run_rule({"1": "A tent."})
        self.assertNotEqual(rooms["1"]["sides"][1], "C")

    def test_a_barrier_does_not_close_a_side_that_was_open(self):
        rooms = {"1": room(1, 2), "2": room(2, 2)}
        rooms = self.run_rule({"1": "To the east a cliff drops away."}, rooms)
        self.assertNotEqual(rooms["1"]["sides"][1], "C")


class ThirdReview(unittest.TestCase):
    """Mapedit's third review (BAKE.5 S3 step 2d): the patterns, made-up rows."""

    def pair(self, sides1="SCSS", sides2="SSSC"):
        rooms = {"1": room(1, 2, sides=sides1), "2": room(2, 2, sides=sides2)}
        for r in rooms.values():
            r["side_facts"] = {}
        return rooms

    def run_rule(self, rooms, fine=None, **kw):
        cs.apply(rooms, land(0.0) if fine is None else fine, None, BOX, {}, set(), None, None, [], **kw)
        return rooms

    def test_a_cliff_fact_counts_only_where_its_sentence_ties_the_side(self):
        rooms = self.pair()
        rooms["1"]["fact_words"] = {"e": "cliff"}
        desc = "These hills fall to blend into grassy fields to the west and east. To the south are steep, vertical rock faces."
        cliffs = {"1": cs.barrier_sides(desc, cliff=True)}
        self.assertEqual(cliffs["1"], {"s"})
        self.assertNotEqual(self.run_rule(rooms, cliffs=cliffs)["1"]["sides"][1], "C")
        rooms = self.pair()
        rooms["1"]["fact_words"] = {"e": "cliff"}
        cliffs = {"1": cs.barrier_sides("Steep vertical rock faces rise to the east.", cliff=True)}
        self.assertEqual(self.run_rule(rooms, cliffs=cliffs)["1"]["sides"][1], "C")

    def test_a_cliff_of_the_room_across_loses_to_the_rooms_own_words(self):
        desc = "These hills fall to blend into grassy fields to the west and east. To the south are steep, vertical rock faces."
        talk = {"1": cs.barrier_sides(desc, spoken=True)}
        self.assertEqual(talk["1"], {"w", "e", "s"})
        for words_say, want in ((talk, False), ({"1": set()}, True)):
            rooms = self.pair()
            rooms["2"]["fact_words"] = {"w": "cliff"}
            cliffs = {"1": cs.barrier_sides(desc, cliff=True), "2": {"w"}}
            result = self.run_rule(rooms, cliffs=cliffs, talk=words_say)["1"]["sides"][1] == "C"
            self.assertEqual(result, want)

    def test_a_cliff_reading_of_the_room_across_loses_too(self):
        desc = "These hills fall to blend into grassy fields to the west and east."
        kinds = {"2": {"w": {"kind": "cliff", "evidence": 'cliff (stated) "cliffs"'}}}
        for talk, want in (({"1": cs.barrier_sides(desc, spoken=True)}, False), ({}, True)):
            rooms = self.pair()
            cs.apply(rooms, land(0.0), None, BOX, kinds, set(), None, None, [], cliffs={"1": set()}, talk=talk)
            self.assertEqual(rooms["1"]["sides"][1] == "C", want)

    def test_a_mire_is_no_land_barrier(self):
        self.assertEqual(cs.barrier_sides("To the north and west, the soggy ground becomes an impassable mire."), set())
        self.assertEqual(cs.barrier_sides("To the north the way is impassable."), {"n"})

    def test_a_room_stacked_on_the_cell_is_not_beside_for_the_words(self):
        rooms = self.pair()
        rooms["1"]["side_facts"] = {"e": ["up", 10.0, 2.0]}
        barriers = {"2": {"w"}}
        self.assertEqual(self.run_rule(rooms, barriers=barriers)["1"]["sides"][1], "C")
        rooms = self.pair()
        rooms["1"]["side_facts"] = {"e": ["up", 10.0, 2.0]}
        touching = {"1": {"e": set()}, "2": {"w": set()}}
        self.assertNotEqual(self.run_rule(rooms, barriers=barriers, touching=touching)["1"]["sides"][1], "C")

    def test_no_land_under_a_room_keeps_every_closed_side(self):
        for fine in (land(0.0), land(8.0)):
            rooms = self.pair("SSSS")             # (a crown's sides were never C: they are now)
            rooms["2"]["floor"] = 0.0
            rooms["1"]["side_facts"] = {"e": ["up", 10.0, 2.0]}
            self.assertEqual(self.run_rule(rooms, fine, no_land={"1"})["1"]["sides"][1], "C")
            rooms = self.pair()
            rooms["1"]["side_facts"] = {"e": ["up", 10.0, 2.0]}
            self.assertEqual(self.run_rule(rooms, fine, no_land={"1"})["1"]["sides"][1], "C")
        rooms = self.pair()
        self.assertNotEqual(self.run_rule(rooms)["1"]["sides"][1], "C")

    def test_a_cavern_beside_with_no_exit_keeps_c(self):
        rooms = self.pair()
        self.assertEqual(self.run_rule(rooms, terrains={"2": "CAVERN"})["1"]["sides"][1], "C")
        rooms = self.pair()
        self.assertNotEqual(self.run_rule(rooms, terrains={"2": "FIELD"})["1"]["sides"][1], "C")
        rooms = self.pair()
        exits = {"1": [], "2": [("west", ["1"], ["EXIT"], [])]}
        cs.apply(rooms, land(0.0), None, BOX, {}, set(), exits, {}, [], terrains={"2": "TUNNEL"})
        self.assertNotEqual(rooms["1"]["sides"][1], "C")

    def test_steep_words_give_t_never_s(self):
        row = {"floor": 1.0}
        self.assertEqual(cs.demoted(row, [{"floor": 1.5}], 0.0), "S")
        self.assertEqual(cs.demoted(row, [{"floor": 1.5}], 0.0, True), "T")
        self.assertEqual(cs.demoted(row, [{"floor": 1.0}], 0.0, True), "F")
        rooms = self.pair()
        rooms["2"]["floor"] = 1.5
        self.assertEqual(self.run_rule(rooms, steep={"1"})["1"]["sides"][1], "T")
        rooms = self.pair()
        rooms["2"]["floor"] = 1.5
        self.assertEqual(self.run_rule(rooms)["1"]["sides"][1], "S")
        rooms = self.pair("SSSS")                  # an open side that was S already, in a steep room: T
        rooms["2"]["floor"] = 1.5
        self.assertEqual(self.run_rule(rooms, steep={"1"})["1"]["sides"][1], "T")
        for text in ("A Steep Slope", "they end abruptly bounded by a river", "Rocky hills rear high to all sides"):
            self.assertTrue(cs.words.STEEP_WORDS.search(text), text)


class CanyonWall(unittest.TestCase):
    """FEAT.227: a canyon's wall stands inside its member's cell (bake/planes/canyon_planes.py), its lip at the rim's level out to the cell's edge;
    the edge's profile reads only the lip, a word fact's probe the lip against the lip. The canyon's own walls close the side."""

    def member(self, walls, depth=6.0):
        return {"1": (0, {"walls": walls, "depth": depth})}

    def test_a_walled_side_over_a_step_is_a_wall(self):
        rooms = {"1": room(1, 2, floor=0.0), "2": room(2, 2, floor=6.0)}
        self.assertEqual(cs.canyon_wall_sides(rooms, self.member({"e": "wall", "n": "along", "w": "exit"}), {"1": {"e": {"2"}}}), {"1": {"e"}})
        self.assertEqual(cs.canyon_wall_sides(rooms, self.member({"w": "wall"}), {}), {"1": {"w"}})      # no room across: its depth

    def test_a_low_wall_or_lower_land_across_is_none(self):
        rooms = {"1": room(1, 2, floor=0.0), "2": room(2, 2, floor=-1.0)}
        self.assertEqual(cs.canyon_wall_sides(rooms, self.member({"e": "wall"}), {"1": {"e": {"2"}}}), {})
        self.assertEqual(cs.canyon_wall_sides(rooms, self.member({"w": "wall"}, depth=cs.LAND_STEP), {}), {})
        self.assertEqual(cs.canyon_wall_sides(rooms, self.member({"w": "none", "s": "water"}), {}), {})

    def test_a_crossings_bank_closes_its_side_over_lower_land(self):
        rooms = {"1": room(1, 2, floor=0.0), "2": room(2, 2, floor=0.4)}
        canyons = self.member({"e": "wall"})
        canyons["1"][1]["crossing"] = [8, 9]
        self.assertEqual(cs.canyon_wall_sides(rooms, canyons, {"1": {"e": {"2"}}}), {"1": {"e"}})

    def test_the_wall_closes_both_rooms_on_land_that_reads_flat_at_the_edge(self):
        rooms = {"1": room(1, 2, sides="STSS"), "2": room(2, 2, floor=6.0, sides="SSST")}
        rooms["1"]["side_facts"] = {"e": ["up", 10.0, -0.7]}        # the probe on the lip against the lip: not held
        listing = []
        cs.apply(rooms, land(0.0), None, BOX, {}, set(), None, None, listing, canyon_walls={"1": {"e"}})
        self.assertEqual((rooms["1"]["sides"][1], rooms["2"]["sides"][3]), ("C", "C"))
        self.assertEqual({why for *_rest, why in listing}, {"canyon_wall"})

    def test_the_walled_sides_are_kept_for_the_pieces(self):
        rooms = {"1": room(1, 2, sides="STSS"), "2": room(2, 2, floor=6.0, sides="SSST")}
        cs.apply(rooms, land(0.0), None, BOX, {}, set(), None, None, [], canyon_walls={"1": {"e"}})
        self.assertEqual((rooms["1"].get("canyon_walls"), rooms["2"].get("canyon_walls")), ("e", "w"))

    def test_a_walked_exit_through_it_wins(self):
        rooms = {"1": room(1, 2, sides="STSS"), "2": room(2, 2, floor=6.0, sides="SSST")}
        cs.apply(rooms, land(0.0), None, BOX, {}, set(), {"2": [("west", ["1"], ["EXIT"], [])]}, {}, [], canyon_walls={"1": {"e"}})
        self.assertNotEqual(rooms["1"]["sides"][1], "C")


class BuiltWall(unittest.TestCase):
    """A side whose words name a built wall is no land wall: it never takes a cliff letter from the words (the wall course draws it)."""

    def test_the_words_tell_built_from_natural(self):
        for desc in ("A dry stone wall protects it to the east.", "It is flanked on the north by a high wall.", "A black stone wall rises to the west."):
            self.assertTrue(cs.words.built_wall(desc), desc)
        for desc in ("Walls of steep rock surround this ravine.", "The ravine ends in a rocky wall to the south.", "An impassable wall of thorny brush."):
            self.assertFalse(cs.words.built_wall(desc), desc)
        self.assertEqual(cs.built_sides("A dry stone wall protects the field to the east."), {"e"})
        self.assertNotIn("e", cs.barrier_sides("A dry stone wall protects the field to the east."))

    def test_a_built_wall_side_on_flat_land_is_open_not_a_land_wall(self):
        rooms = {"1": room(1, 2, sides="SCSS"), "2": room(2, 2, sides="SSSC")}
        for rid in rooms:
            rooms[rid]["side_facts"] = {}
        desc = "A dry stone wall protects the field to the east."
        listing = []
        cs.apply(rooms, land(0.0), None, BOX, {}, set(), None, None, listing, built={"1": cs.built_sides(desc)})
        self.assertNotEqual(rooms["1"]["sides"][1], "C")
        self.assertIn("built_wall", {why for *_rest, why in listing})

    def test_a_built_wall_over_a_real_step_is_still_a_face(self):
        rooms = {"1": room(1, 2, sides="SCSS"), "2": room(2, 2, sides="SSSC")}
        cs.apply(rooms, land(10.0), None, BOX, {}, set(), None, None, [], built={"1": {"e"}})
        self.assertEqual(rooms["1"]["sides"][1], "C")


if __name__ == "__main__":
    unittest.main()
