"""The falls' rule in the bake (FEAT.91 packages 5 and 20; bake/water/falls.py): which rooms are falls is the client's rule
(SpaceRulesMap.death_kind(), tests/fall_rule_smoke.gd), shipped as settle_input.py's `fall_cells`; from them, on a made-up map:
  - walk_kind(): a step into a deathtrap is a death step, never a walk, whatever its flags; side_facts.walked_sides() leaves it out
    and death_sides() names it; death_facts() makes the side a sheer drop as deep as the deathtrap's words' class (FIX.493);
  - fall_groups(): fall cells touching at a side or a corner are one chasm; `above` the rooms stepping into it, `below` the rooms
    beside it, not stepping in, whose names share a word with it and do not place them above it; its depth by its words;
  - fall_edges() and story_begin(fall_cells=...): every room stepping in stands the depth over the floor below, an inequality;
  (a fall in a canyon is its body's cell, bake/planes/canyon_planes.py; a fall in none is no body: tests/test_canyon_body.py).

    python3 -m unittest tests.test_falls
"""
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from bake.side_plan import side_facts  # noqa: E402
from bake.water import falls
from bake.land import story  # noqa: E402
from bake.shared import exit_rule  # noqa: E402
from bake.room_rules.room_facts import death_kind  # noqa: E402

FALL = "En route to the ground far below, your mind leaves your body."


def room(x, y, name, exits=(), desc=""):
    return {"x": x, "y": y, "z": 0, "name": name, "desc": desc, "terrain": "FIELD", "exits": list(exits)}


def canyon():
    """A trail along a canyon: trail rooms 1 and 2 (y 0) step north into the fall cells 10 and 11 (11 touches 10 at a corner),
    the canyon floor 20 beside 11, a rocky valley 21 beside it with no shared word."""
    return {
        "1": room(0, 0, "Canyon Trail", [("north", ["11"], []), ("east", ["2"], [])]),
        "2": room(1, 0, "Canyon Trail", [("north", ["11"], []), ("west", ["1"], [])]),
        "10": room(0, 1, "Canyon", desc=FALL),
        "11": room(1, 2, "Canyon", desc=FALL),
        "20": room(1, 3, "Canyon Floor", [("east", ["21"], [])]),
        "21": room(2, 2, "A Rocky Valley", [("west", ["20"], [])]),
    }


class Falls(unittest.TestCase):
    def test_words_that_say_you_fall_are_a_fall_whatever_waits_below(self):
        self.assertTrue(death_kind.is_fall("Roaring Waterfall", "Swept out by the waterfall, you plunge downwards."))
        self.assertTrue(death_kind.is_fall("Fiery Pit", "You fall into the pit and burn to death in the lava."))
        self.assertFalse(death_kind.is_fall("Deadly Mud", "The mud has a deadly drag downwards."))

    def test_a_deathtrap_is_undrawn_when_it_is_a_fall_or_has_no_words(self):
        self.assertTrue(death_kind.undrawn(True, "Canyon", FALL))
        self.assertTrue(death_kind.undrawn(True, "", ""))
        self.assertFalse(death_kind.undrawn(True, "Deadly Mud", "The mud has a deadly drag downwards."))
        self.assertFalse(death_kind.undrawn(True, "A Lair", ""))
        self.assertFalse(death_kind.undrawn(False, "", ""))

    def test_the_rows_the_game_answers_alike(self):
        with open(os.path.join(os.path.dirname(__file__), "data", "undrawn_rooms.json"), encoding="utf-8") as handle:
            rows = json.load(handle)["rows"]
        for name, description, fall, undrawn in rows:
            self.assertEqual((death_kind.is_fall(name, description), death_kind.undrawn(True, name, description)), (fall, undrawn), name)

    def test_a_drawn_deathtrap_is_no_drop_and_its_side_is_open(self):
        mm = {1: {"exs": {"n": [9]}, "xf": {"n": set()}, "load": [], "name": "A Path", "desc": ""},
              9: {"exs": {}, "xf": {}, "load": ["DEATHTRAP"], "name": "Deadly Mud", "desc": "The mud drags you downwards."}}
        self.assertEqual(side_facts.death_facts(mm[1], mm), {})
        self.assertEqual(side_facts.death_sides(mm[1], mm), set())
        self.assertEqual(side_facts.walked_sides(mm[1], mm), {"n"})

    def test_walk_kind(self):
        trap = lambda t: t == "9"
        self.assertEqual(exit_rule.walk_kind([], ["9"], trap), "death")
        self.assertEqual(exit_rule.walk_kind(["CLIMB"], ["9"], trap), "death", "a climb into a deathtrap is a death step too")
        self.assertEqual(exit_rule.walk_kind(["CLIMB"], ["3"], trap), "climb")
        self.assertEqual(exit_rule.walk_kind([None], ["3"], trap), "walk")
        self.assertIsNone(exit_rule.walk_kind(["NO_EXIT"], ["3"], trap))
        self.assertIsNone(exit_rule.walk_kind([], [], trap))

    def test_side_facts_leave_the_death_step_out(self):
        mm = {1: {"exs": {"n": [9], "e": [3], "s": [4]}, "xf": {"n": set(), "e": set(), "s": {"CLIMB"}}, "load": []},
              9: {"exs": {}, "xf": {}, "load": ["DEATHTRAP"]}, 3: {"exs": {}, "xf": {}, "load": []}, 4: {"exs": {}, "xf": {}, "load": []}}
        self.assertEqual(side_facts.walked_sides(mm[1], mm), {"e"})
        self.assertEqual(side_facts.death_sides(mm[1], mm), {"n"})

    def test_a_death_step_is_a_drop_at_the_rooms_edge(self):
        mm = {1: {"exs": {"n": [9], "e": [3]}, "xf": {"n": set(), "e": set()}, "load": [], "name": "Upon the Peak", "desc": ""},
              9: {"exs": {}, "xf": {}, "load": ["DEATHTRAP"], "name": "Above the Clouds", "desc": "You plummet towards the distant earth."},
              3: {"exs": {}, "xf": {}, "load": [], "name": "A Ledge", "desc": ""}}
        facts = side_facts.death_facts(mm[1], mm)
        self.assertEqual(sorted(facts), ["n"])
        f = facts["n"]
        self.assertEqual((f["way"], f["source"], f["kind"]), ("down", "death", "drop"))
        self.assertEqual(f["height"], falls.DROP_DEPTH["drop"])
        self.assertGreater(side_facts.SOURCE_RANK["death"], max(v for k, v in side_facts.SOURCE_RANK.items() if k != "death"))
        mm[9]["desc"] = "You fall down a sheer cliff."
        self.assertEqual(side_facts.death_facts(mm[1], mm)["n"]["height"], falls.DROP_DEPTH["cliff"])

    def test_one_chasm_with_its_floor_below(self):
        groups = falls.fall_groups(canyon(), ["10", "11"])
        self.assertEqual(len(groups), 1, "cells touching at a corner are one chasm")
        g = groups[0]
        self.assertEqual(g["cells"], ["10", "11"])
        self.assertEqual(g["above"], ["1", "2"])
        self.assertEqual(g["below"], ["20"], "the floor shares the chasm's name; the rocky valley does not")
        self.assertEqual((g["kind"], g["depth"]), ("drop", falls.DROP_DEPTH["drop"]))
        cliff = dict(canyon(), **{"10": room(0, 1, "At the Bottom of the Cliff", desc="you fall")})
        self.assertEqual(falls.fall_groups(cliff, ["10"])[0]["kind"], "cliff")

    def test_a_room_named_above_the_chasm_is_not_its_floor(self):
        rooms = canyon()
        rooms["12"] = room(2, 1, "Spur above the Canyon")
        self.assertEqual(falls.fall_groups(rooms, ["10", "11"])[0]["below"], ["20"])

    def test_a_room_the_hand_holds_above_the_lip_is_no_floor(self):
        rooms = canyon()
        for height, below in ((26.0, []), (10.0, []), (5.0, ["20"])):
            with tempfile.TemporaryDirectory() as folder:
                hand = os.path.join(folder, "heights_hand.json")
                with open(hand, "w") as handle:
                    json.dump({"schema": 1, "statements": [
                        {"id": "HS.%d" % n, "kind": "at", "rooms": [rid], "height": h, "reason": "a test", "author": "a test", "made": "2026-12-27"}
                        for n, (rid, h) in enumerate((("2", 10.0), ("1", 12.0), ("20", height)), 1)]}, handle)
                with mock.patch.object(falls, "fall_edges", wraps=falls.fall_edges) as seen:
                    story.story_begin(rooms, set(rooms), set(), hand_path=hand, fall_cells=["10", "11"])
                self.assertEqual([g["below"] for g in seen.call_args[0][0]], [below], "the floor held at %s" % height)

    def test_the_story_stands_the_trail_over_the_floor(self):
        rooms = canyon()
        edges = falls.fall_edges(falls.fall_groups(rooms, ["10", "11"]), set(rooms))
        self.assertEqual(sorted(edges), [("1", "20", 12.0, "fall:10"), ("2", "20", 12.0, "fall:10")])
        self.assertEqual(falls.fall_edges(falls.fall_groups(rooms, ["10", "11"]), {"1", "2"}), [], "both ends on the land")
        begun = story.story_begin(rooms, set(rooms), set(), hand_path=os.devnull, fall_cells=["10", "11"])
        self.assertEqual(begun["fall_edges"], 2)
        self.assertIn(("1", "20", 12.0, "fall:10"), begun["statement_edges"])
        self.assertEqual(story.story_begin(canyon(), set(rooms), set(), hand_path=os.devnull)["fall_edges"], 0, "no falls, no edges")


class RaiseStopsAtFall(unittest.TestCase):
    """area_solve.raise_land(): a hand raise (a wall beside a room) never covers a fall's cell, `through` or not: the fall's chasm and
    lip own it, the wall stops at its edge (the user, 2026-10-25, at 15251: "Redhorn death trap - isn't it a fall?"); a `through`
    naming a fall is refused and reported. And no raise in data/world/bake.json names a room `through` (the rule leaves no use)."""

    def test_wall_stops_at_the_fall(self):
        from bake.land.area_solve import raise_land
        from bake.shared.grid import cell_texels
        box = {"west": 0, "east": 3, "south": 0, "north": 0}
        texels = 4
        width, rows = 4 * texels, texels
        rooms = {"1": {"x": 0, "y": 0, "name": "Trail"}, "2": {"x": 1, "y": 0, "name": "Bottom of a Crevice"}}
        height = {"1": 10.0}
        room1 = {j * width + i for i, j in cell_texels(0, 0, box, texels)}
        rooms_height = {k: 10.0 for k in room1}
        raises = [{"room": "1", "side": "east", "height": 8, "reach": 2.0, "through": ["2"]}]
        fall = {j * width + i for i, j in cell_texels(1, 0, box, texels)}
        flat = [0.0] * (width * rows)
        covered, _ = raise_land(flat, raises, rooms, height, rooms_height, box, texels, width, rows)
        self.assertTrue(any(covered[k] > 0.0 for k in fall))
        kept, report = raise_land(flat, raises, rooms, height, rooms_height, box, texels, width, rows, falls=["2"])
        self.assertTrue(all(kept[k] == 0.0 for k in fall))
        self.assertEqual(report[0]["through_a_fall_refused"], ["2"])
        self.assertTrue(any(kept[k] > 0.0 for k in range(width * rows) if k not in fall and k not in room1))

    def test_no_raise_through_a_room(self):
        import json
        doc = json.load(open(os.path.join(os.path.dirname(__file__), "..", "data", "world", "bake.json")))
        for name, area in (doc.get("facts", {}).get("areas") or {}).items():
            for row in area.get("raises") or []:
                self.assertFalse(row.get("through"), "%s: raise beside %s runs through %s" % (name, row.get("room"), row.get("through")))


if __name__ == "__main__":
    unittest.main()
