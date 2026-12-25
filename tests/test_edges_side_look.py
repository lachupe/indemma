import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.edges import step as edges  # noqa: E402
from bake.edges import records  # noqa: E402
from bake.room_rules.room_facts import overlay as overlay_mod  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402
from bake.room_rules.room_facts.layout import WORLD, Layout  # noqa: E402
from bake.room_rules.room_facts.people import People  # noqa: E402
from bake.room_rules.side_records import boundary  # noqa: E402

SIDE = {"west": 0, "north": 1, "east": 2, "south": 3}
PAIR = [("1", "east", "2")]
KEY = "1:east|2:west"


def door(to, name, door_flags=()):
    return {"outgoing": list(to), "flags": ["EXIT", "DOOR"], "door_flags": list(door_flags), "door_name": name}


def world(rooms, terrain, hand=None):
    made, pieces = {}, {}
    for at, (rid, ways) in enumerate(sorted(rooms.items(), key=lambda kv: int(kv[0]))):
        made[rid] = {"room_id": rid, "server_id": "", "name": "", "fields": {"terrain": [terrain[rid]]}, "exits": ways, "coord": (at * 5, 0, 0),
                     "key": "mm:" + rid}
        pieces[rid] = {"frame": WORLD, "space": WORLD, "cell": [at * 5, 0, 0], "beside": [[], [], [], []]}
    for rid, direction, other in PAIR:
        pieces[rid]["beside"][SIDE[direction]].append(other)
        pieces[other]["beside"][(SIDE[direction] + 2) % 4].append(rid)
    data = overlay_mod.empty()
    data["rooms"].update(hand or {})
    step = edges.Step(Catalogue(made), overlay_mod.Overlay(data, {}), People({}), Layout(pieces))
    step.prepare()
    return step


def decided(step):
    held = records.Records(step)
    return held, {edge["key"]: edge for edge in held.sides()}


class TheLookOfADoorOnASide(unittest.TestCase):
    def one_look(self, step):
        held, found = decided(step)
        look = held.doors.door("1", "east")["look"]
        self.assertEqual(held.doors.door("2", "west")["look"], look)
        self.assertEqual((step.look_on("1", SIDE["east"]), step.look_on("2", SIDE["west"])), (look, look))
        return look, found[KEY]

    def faces(self, step):
        return boundary.local_boundary(step, "1", SIDE["east"])["kind"], boundary.local_boundary(step, "2", SIDE["west"])["kind"]

    def test_both_faces_of_a_door_whose_names_differ_read_the_doors_one_look(self):
        rooms = {"1": {"east": door(["2"], "dirtwall", ["HIDDEN"])}, "2": {"west": door(["1"], "torch", ["HIDDEN"])}}
        step = world(rooms, {"1": "TUNNEL", "2": "TUNNEL"})
        look, edge = self.one_look(step)
        self.assertNotEqual(boundary.door_look(step, "1", SIDE["east"]), boundary.door_look(step, "2", SIDE["west"]))
        kind = "rock" if look == "rock" else "stone"
        self.assertEqual(self.faces(step), (kind, kind))
        self.assertEqual((edge["closure_a"]["kind"], edge["closure_b"]["kind"]), (kind, kind))

    def test_a_look_a_hand_states_on_one_face_is_read_on_both_faces_as_the_doors(self):
        rooms = {"1": {"east": door(["2"], "boulder")}, "2": {"west": door(["1"], "boulder")}}
        for room, direction in (("1", "east"), ("2", "west")):
            step = world(rooms, {"1": "HILLS", "2": "CAVERN"}, hand={room: {"door_looks": {direction: "inlay"}}})
            look, _ = self.one_look(step)
            kind = "rock" if look == "rock" else "stone"
            self.assertEqual(self.faces(step), (kind, kind), room)

    def test_a_rock_look_a_hand_states_puts_the_front_on_the_room_that_states_it(self):
        rooms = {"1": {"east": door(["2"], "bushes", ["HIDDEN"])}, "2": {"west": door(["1"], "bushes", ["HIDDEN"])}}
        for room, direction, face in (("1", "east", "a"), ("2", "west", "b")):
            step = world(rooms, {"1": "HILLS", "2": "HILLS"}, hand={room: {"door_looks": {direction: "rockdoor"}}})
            held, _ = decided(step)
            self.assertEqual(held.doors.door("1", "east")["face"], face, room)
            self.assertEqual(held.doors.door("2", "west")["face"], face, room)

    def test_a_growth_word_does_not_take_a_hands_rock_look_from_the_door(self):
        rooms = {"1": {"east": door(["2"], "bushes", ["HIDDEN"])}, "2": {"west": door(["1"], "bushes", ["HIDDEN"])}}
        step = world(rooms, {"1": "HILLS", "2": "HILLS"}, hand={"2": {"door_looks": {"west": "rockdoor"}}})
        held, _ = decided(step)
        self.assertEqual(held.doors.door("1", "east")["look"], "rockdoor")


if __name__ == "__main__":
    unittest.main()
