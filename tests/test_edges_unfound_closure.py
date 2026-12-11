import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tests")]
from bake.edges import step as edges  # noqa: E402
from bake.edges import records, runs  # noqa: E402
from bake.room_rules.room_facts.secrets_hidden import SecretsHidden  # noqa: E402
from bake.room_rules.side_records import boundary  # noqa: E402
from test_edges_side_look import KEY, SIDE, decided, door, world  # noqa: E402

TERRAINS = ("TUNNEL", "INDOORS", "FIELD", "FOREST", "CITY")


def record(rooms, terrain):
    step = world(rooms, {"1": terrain, "2": terrain})
    held, found = decided(step)
    return step, edges.emitted(held, found[KEY])


def secret_pair():
    return {"1": {"east": door(["2"], "stone", ["HIDDEN"])}, "2": {"west": door(["1"], "stone", ["HIDDEN"])}}


def closed(step, rid, side, rooms, own_way):
    return boundary.boundary(step, rid, side, step.land, across=rooms, own_way=own_way)


class TheUnfoundClosure(unittest.TestCase):
    def test_a_side_whose_secret_door_is_not_found_is_closed_as_a_side_with_no_exit(self):
        for terrain in TERRAINS:
            _step, made = record(secret_pair(), terrain)
            exitless, _ = record({"1": {}, "2": {}}, terrain)
            for face, rid, side, other in (("a", "1", SIDE["east"], "2"), ("b", "2", SIDE["west"], "1")):
                whole = made["runs_" + face][runs.WHOLE_SIDE]
                self.assertEqual(whole["hidden"], closed(exitless, rid, side, [other], True), (terrain, face))
                self.assertFalse(whole["hidden"]["opening"] or whole["hidden"]["door"], (terrain, face))
                run = made["runs_" + face][other]
                self.assertEqual(run.get("hidden", run["way"]), closed(exitless, rid, side, [other], True), (terrain, face))
                self.assertEqual(run.get("hidden_still", run.get("still", run["way"])), closed(exitless, rid, side, [other], False), (terrain, face))

    def test_the_found_closure_of_a_secret_door_opens_the_side_with_its_door_and_the_unfound_one_does_not(self):
        for terrain in TERRAINS:
            _step, made = record(secret_pair(), terrain)
            self.assertTrue(made["closure_a"]["opening"] and made["closure_a"]["door"], terrain)
            self.assertTrue(made["runs_a"]["2"]["way"]["opening"] and made["runs_a"]["2"]["way"]["door"], terrain)
            self.assertNotEqual(made["runs_a"][runs.WHOLE_SIDE]["hidden"], made["runs_a"]["2"]["way"], terrain)

    def test_a_secret_from_one_room_only_is_unfound_as_that_rooms_exit_taken_away_and_the_other_kept(self):
        rooms = {"1": {"east": door(["2"], "stone")}, "2": {"west": door(["1"], "stone", ["HIDDEN"])}}
        _step, made = record(rooms, "TUNNEL")
        kept, _ = record({"1": {"east": door(["2"], "stone")}, "2": {}}, "TUNNEL")
        for face, rid, side, other in (("a", "1", SIDE["east"], "2"), ("b", "2", SIDE["west"], "1")):
            self.assertEqual(made["runs_" + face][runs.WHOLE_SIDE]["hidden"], closed(kept, rid, side, [other], True), face)
            run = made["runs_" + face][other]
            self.assertEqual(run.get("hidden_still", run.get("still", run["way"])), closed(kept, rid, side, [other], False), face)
        self.assertTrue(made["runs_a"][runs.WHOLE_SIDE]["hidden"]["opening"])

    def test_a_side_with_no_secret_door_has_no_unfound_closure(self):
        rooms = {"1": {"east": door(["2"], "stone")}, "2": {"west": door(["1"], "stone")}}
        for terrain in TERRAINS:
            _step, made = record(rooms, terrain)
            for face, other in (("a", "2"), ("b", "1")):
                self.assertNotIn("hidden", made["runs_" + face][runs.WHOLE_SIDE], (terrain, face))
                self.assertFalse({"hidden", "hidden_still"} & set(made["runs_" + face][other]), (terrain, face))

    def test_asking_the_unfound_closure_leaves_the_found_one_as_it_was(self):
        step, made = record(secret_pair(), "TUNNEL")
        self.assertIsNone(step.catalogue.discovery)
        self.assertEqual(closed(step, "1", SIDE["east"], ["2"], True), made["runs_a"]["2"]["way"])
        self.assertIn("east", step.catalogue.exits_of("1"))


class TheUnfoundClosureAndTheMemos(unittest.TestCase):
    PAIRS = (([], ["HIDDEN"]), (["HIDDEN"], []), (["HIDDEN"], ["HIDDEN"]))

    def rooms(self, mine, theirs):
        return {"1": {"east": door(["2"], "dirtwall", mine)}, "2": {"west": door(["1"], "torch", theirs)}}

    def test_a_door_first_asked_inside_the_unfound_closure_is_the_found_door(self):
        for terrain in ("TUNNEL", "INDOORS", "FIELD"):
            for mine, theirs in self.PAIRS:
                made = []
                for inside in (True, False):
                    step = world(self.rooms(mine, theirs), {"1": terrain, "2": terrain})
                    held = records.Records(step)
                    ask = lambda: (step.look_on("1", SIDE["east"]), step.look_on("2", SIDE["west"]))
                    looks = SecretsHidden.asking(step.catalogue, ask) if inside else ask()
                    made.append((looks, held.doors.door("1", "east"), held.doors.door("2", "west")))
                self.assertEqual(made[0], made[1], (terrain, mine, theirs))

    def test_a_sides_unfound_closures_do_not_depend_on_what_was_asked_before(self):
        for terrain in ("TUNNEL", "INDOORS", "FIELD"):
            for mine, theirs in self.PAIRS:
                said = []
                for before in (False, True):
                    step = world(self.rooms(mine, theirs), {"1": terrain, "2": terrain})
                    held = records.Records(step)
                    if before:
                        for edge in held.sides():
                            edges.emitted(held, edge)
                    said.append((runs.segments(step, held.doors, "1", "east"), runs.segments(step, held.doors, "2", "west")))
                self.assertEqual(said[0], said[1], (terrain, mine, theirs))


class TheFaceIndexAndTheDiscovery(unittest.TestCase):
    def test_a_face_held_by_a_far_secret_door_is_found_outside_and_unfound_inside_whatever_was_asked_first(self):
        rooms = {"1": {}, "2": {}, "3": {"east": door(["2"], "stone", ["HIDDEN"])}}
        for inside_first in (True, False):
            step = world(rooms, {"1": "TUNNEL", "2": "TUNNEL", "3": "TUNNEL"})
            held = records.Records(step)
            said = {}
            for inside in (inside_first, not inside_first):
                ask = lambda: held.faces("2", "west")
                said[inside] = SecretsHidden.asking(step.catalogue, ask) if inside else ask()
            self.assertEqual(said[False], ("2", "west", "3", "east"), inside_first)
            self.assertEqual(said[True], (), inside_first)


if __name__ == "__main__":
    unittest.main()
