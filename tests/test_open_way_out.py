import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tests")]
from bake.edges import step as edges  # noqa: E402
from bake.edges import records  # noqa: E402
from bake.room_rules.room_facts import overlay as overlay_mod  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402
from bake.room_rules.room_facts.layout import WORLD, Layout  # noqa: E402
from bake.room_rules.room_facts.people import People  # noqa: E402
from bake.room_rules.side_records import boundary  # noqa: E402

EAST, WEST = 2, 0


def way(to):
    return {"outgoing": [to], "flags": ["EXIT"], "door_flags": []}


def step_of(words, space, terrain="FIELD"):
    rooms = {"1": {"east": way("2")}, "2": {"west": way("1")}}
    made, pieces = {}, {}
    for at, rid in enumerate(("1", "2")):
        made[rid] = {"room_id": rid, "server_id": "", "name": "A Yard" if rid == "1" else "A Field",
                     "fields": {"terrain": [terrain], "description": [words if rid == "1" else "Grass grows here."]},
                     "exits": rooms[rid], "coord": (at, 0, 0), "key": "mm:" + rid}
        pieces[rid] = {"frame": WORLD, "space": space if rid == "1" else WORLD, "cell": [at, 0, 0], "beside": [[], [], [], []]}
    pieces["1"]["beside"][EAST].append("2")
    pieces["2"]["beside"][WEST].append("1")
    step = edges.Step(Catalogue(made), overlay_mod.Overlay(overlay_mod.empty(), {}), People({}), Layout(pieces))
    step.prepare()
    records.Records(step)
    return step


def kinds(step):
    return (boundary.boundary(step, "1", EAST, step.land)["kind"], boundary.boundary(step, "2", WEST, step.land)["kind"])


BREACH = "The house lies in ruins. A large breach in the wall to the east leads out."
GATE = "A wooden gate stands to the east."


class AnOpenWayOutOfAPlace(unittest.TestCase):
    def test_an_open_way_out_of_an_open_place_into_the_world_has_no_wall_across_it(self):
        self.assertEqual(kinds(step_of(BREACH, "space:ruins")), ("none", "none"))

    def test_the_same_words_between_two_rooms_of_the_world_keep_their_wall_with_its_opening(self):
        self.assertNotEqual(kinds(step_of(BREACH, WORLD))[0], "none")

    def test_a_gate_its_words_put_on_the_side_keeps_its_wall(self):
        step = step_of(GATE, "space:yard")
        result = {"opening": True, "door": False, "mouth": False, "kind": "stone"}
        self.assertFalse(boundary.open_way_out(step, "1", EAST, ["2"], result))

    def test_a_way_with_a_door_is_not_this_rule(self):
        step = step_of(BREACH, "space:ruins")
        result = {"opening": True, "door": True, "mouth": False, "kind": "stone"}
        self.assertFalse(boundary.open_way_out(step, "1", EAST, ["2"], result))


if __name__ == "__main__":
    unittest.main()
