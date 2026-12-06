import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake import edges  # noqa: E402
from bake.edges import doors, records  # noqa: E402
from bake.room_facts import overlay as overlay_mod  # noqa: E402
from bake.room_facts.catalogue import Catalogue  # noqa: E402
from bake.room_facts.layout import WORLD, Layout  # noqa: E402
from bake.room_facts.people import People  # noqa: E402

SIDE = {"west": 0, "north": 1, "east": 2, "south": 3}


def way(to, flags=("EXIT",), door_flags=(), name=""):
    return {"outgoing": list(to), "flags": list(flags), "door_flags": list(door_flags), "door_name": name}


def door(to, name="", door_flags=(), flags=("EXIT", "DOOR")):
    return way(to, flags, door_flags, name)


def world(rooms, beside=(), said=None, hand=None, terrain="FIELD"):
    made, pieces = {}, {}
    for at, (rid, ways) in enumerate(sorted(rooms.items(), key=lambda kv: int(kv[0]))):
        fields = {"terrain": [terrain]}
        if said and rid in said:
            fields["description"] = [said[rid]]
        made[rid] = {"room_id": rid, "server_id": "", "name": "", "fields": fields, "exits": ways, "coord": (at * 5, 0, 0), "key": "mm:" + rid}
        pieces[rid] = {"frame": WORLD, "space": WORLD, "cell": [at * 5, 0, 0], "beside": [[], [], [], []]}
    for rid, direction, other in beside:
        pieces[rid]["beside"][SIDE[direction]].append(other)
        pieces[other]["beside"][(SIDE[direction] + 2) % 4].append(rid)
    data = overlay_mod.empty()
    data["rooms"].update(hand or {})
    step = edges.Step(Catalogue(made), overlay_mod.Overlay(data, {}), People({}), Layout(pieces))
    step.prepare()
    return step


def table(step):
    made = records.Records(step)
    return made, {edge["key"]: edge for edge in made.sides()}


PAIR = [("1", "east", "2")]


class TheDoorOfARecord(unittest.TestCase):
    def test_both_faces_of_a_door_answer_the_one_door(self):
        step = world({"1": {"east": door(["2"], "oakdoor")}, "2": {"west": door(["1"], "oakdoor")}}, PAIR)
        made, _ = table(step)
        self.assertEqual(made.doors.door("1", "east"), made.doors.door("2", "west"))
        self.assertEqual(made.doors.door("1", "east")["face"], "a")

    def test_a_door_flagged_on_the_far_face_alone_is_read_from_that_face(self):
        step = world({"1": {"east": way(["2"])}, "2": {"west": door(["1"], "hatchway")}}, PAIR)
        made, _ = table(step)
        self.assertEqual(made.doors.door("1", "east")["called"], "hatchway")

    def test_a_side_with_no_door_flag_has_no_door(self):
        step = world({"1": {"east": way(["2"])}, "2": {"west": way(["1"])}}, PAIR)
        made, found = table(step)
        self.assertEqual(made.doors.door("1", "east"), {})
        self.assertNotIn("door", records.compact(found["1:east|2:west"]))

    def test_the_names_of_both_faces_are_kept_in_face_order(self):
        step = world({"1": {"east": door(["2"], "gate")}, "2": {"west": door(["1"], "irongate")}}, PAIR)
        made, _ = table(step)
        self.assertEqual(made.doors.door("2", "west")["names"], ["gate", "irongate"])

    def test_two_names_for_one_door_call_it_by_the_lower_rooms(self):
        step = world({"1": {"east": door(["2"], "panel")}, "2": {"west": door(["1"], "wall")}}, PAIR)
        made, _ = table(step)
        self.assertEqual(made.doors.door("2", "west")["called"], "panel")

    def test_a_hand_named_leaf_is_what_the_door_is_called(self):
        step = world({"1": {"east": door(["2"], "gate")}, "2": {"west": door(["1"], "gate")}}, PAIR,
                     hand={"2": {"door_leaves": {"west": "plank"}}})
        made, _ = table(step)
        held = made.doors.door("1", "east")
        self.assertEqual((held["called"], held["named"], held["leaf_said"]), ("plank", "plank", "plank"))

    def test_a_door_that_leads_nowhere_is_still_a_door_of_its_face(self):
        step = world({"1": {"east": door([], "trapdoor")}})
        made, _ = table(step)
        self.assertEqual(made.doors.door("1", "east")["called"], "trapdoor")

    def test_a_hand_sized_door_keeps_the_size_from_either_room(self):
        step = world({"1": {"east": door(["2"])}, "2": {"west": door(["1"])}}, PAIR, hand={"2": {"door_sizes": {"west": 2.0}}})
        made, _ = table(step)
        self.assertEqual(made.doors.door("1", "east")["size"], 2.0)


class TheNameTheLookIsReadFrom(unittest.TestCase):
    def test_a_name_of_a_material_wins_over_the_name_the_door_is_called(self):
        self.assertEqual(doors.door_named("rocks", ["rocks", "oakdoor"], False), "oakdoor")

    def test_a_stated_leaf_is_never_replaced(self):
        self.assertEqual(doors.door_named("plank", ["rocks", "oakdoor"], True), "plank")

    def test_a_name_that_says_nothing_gives_way_to_one_that_says_what_it_is_made_of(self):
        self.assertEqual(doors.door_named("exit", ["exit", "bushes"], False), "bushes")

    def test_a_name_that_only_says_wall_does_not_replace_the_called_name(self):
        self.assertEqual(doors.door_named("exit", ["exit", "wall"], False), "exit")


class Covers(unittest.TestCase):
    def test_hidden_rock_is_covered_by_rocks_and_a_hanging_by_a_curtain(self):
        self.assertEqual(doors.cover_of("rock", "boulder"), "rocks")
        self.assertEqual(doors.cover_of("growth", "ivy"), "curtain")
        self.assertEqual(doors.cover_of("rock", "moss"), "curtain")

    def test_other_growth_and_built_doors_have_no_cover(self):
        self.assertEqual(doors.cover_of("growth", "bushes"), "")
        self.assertEqual(doors.cover_of("", "door"), "")

    def test_only_a_hidden_door_has_a_cover(self):
        rooms = {"1": {"east": door(["2"], "boulder")}, "2": {"west": door(["1"], "boulder")}}
        made, _ = table(world(rooms, PAIR, terrain="MOUNTAINS"))
        self.assertEqual(made.doors.door("1", "east")["cover"], "")
        rooms = {"1": {"east": door(["2"], "boulder", ["HIDDEN"])}, "2": {"west": door(["1"], "boulder")}}
        made, _ = table(world(rooms, PAIR, terrain="MOUNTAINS"))
        self.assertEqual(made.doors.door("1", "east")["cover"], "rocks")


class SecretFaces(unittest.TestCase):
    def test_a_door_hidden_from_one_face_is_secret_on_that_face_alone(self):
        rooms = {"1": {"east": door(["2"], "panel", ["HIDDEN"])}, "2": {"west": door(["1"], "panel")}}
        made, found = table(world(rooms, PAIR))
        said = found["1:east|2:west"]["discovery"]
        self.assertEqual((said["secret"], said["secret_a"], said["secret_b"]), (True, True, False))
        self.assertTrue(made.doors.own_door("1", "east")["secret"])
        self.assertFalse(made.doors.own_door("2", "west")["secret"])

    def test_the_face_that_sees_the_door_plainly_loses_its_cover_and_its_hidden_flag(self):
        rooms = {"1": {"east": door(["2"], "boulder", ["HIDDEN"])}, "2": {"west": door(["1"], "boulder")}}
        made, _ = table(world(rooms, PAIR, terrain="MOUNTAINS"))
        plain = made.doors.own_door("2", "west")
        self.assertEqual((plain["cover"], plain["flags"]), ("", []))

    def test_a_hand_can_say_which_face_the_secret_is_on(self):
        rooms = {"1": {"east": door(["2"], "panel", ["HIDDEN"])}, "2": {"west": door(["1"], "panel", ["HIDDEN"])}}
        made, found = table(world(rooms, PAIR, hand={"1": {"one_sided_doors": {"east": True}}}))
        said = found["1:east|2:west"]["discovery"]
        self.assertEqual((said["secret_a"], said["secret_b"]), (True, False))

    def test_a_face_with_no_exit_of_its_own_takes_the_doors_secret(self):
        rooms = {"1": {"east": door(["2"], "panel", ["HIDDEN"])}, "2": {}}
        made, _ = table(world(rooms, PAIR))
        self.assertTrue(made.doors.face_secret("2", "west"))

    def test_an_unlisted_hidden_exit_across_a_plain_one_shows_one_face(self):
        rooms = {"1": {"east": door(["2"], "panel", ["HIDDEN"], ("EXIT", "DOOR", "NO_MATCH"))}, "2": {"west": way(["1"])}}
        step = world(rooms, PAIR)
        self.assertEqual(doors.one_sided_face(step, "1", SIDE["east"]), 2)
        self.assertEqual(doors.one_sided_face(step, "2", SIDE["west"]), 1)


class WhatADoorMakesOfTheWay(unittest.TestCase):
    def test_a_door_makes_the_way_an_opening_of_kind_door(self):
        rooms = {"1": {"east": door(["2"])}, "2": {"west": door(["1"])}}
        _, found = table(world(rooms, PAIR))
        self.assertEqual((found["1:east|2:west"]["way_kind"], found["1:east|2:west"]["kind"]), ("door", "opening"))

    def test_a_covered_hidden_door_makes_the_way_hidden(self):
        rooms = {"1": {"east": door(["2"], "boulder", ["HIDDEN"])}, "2": {"west": door(["1"], "boulder", ["HIDDEN"])}}
        _, found = table(world(rooms, PAIR, terrain="MOUNTAINS"))
        self.assertEqual(found["1:east|2:west"]["way_kind"], "hidden")

    def test_words_naming_an_arch_on_the_side_make_an_open_way_an_arch(self):
        rooms = {"1": {"east": way(["2"])}, "2": {"west": way(["1"])}}
        _, found = table(world(rooms, PAIR, said={"1": "A stone archway leads east."}))
        self.assertEqual((found["1:east|2:west"]["way_kind"], found["1:east|2:west"]["kind"]), ("arch", "opening"))

    def test_an_arch_named_on_another_side_leaves_the_way_open(self):
        rooms = {"1": {"east": way(["2"])}, "2": {"west": way(["1"])}}
        _, found = table(world(rooms, PAIR, said={"1": "A stone archway leads north."}))
        self.assertEqual(found["1:east|2:west"]["way_kind"], "open")

    def test_an_arch_only_seen_in_the_distance_is_no_arch_of_the_side(self):
        step = world({"1": {"east": way(["2"])}, "2": {"west": way(["1"])}}, PAIR, said={"1": "You can see a gateway far to the east."})
        self.assertEqual(doors.arch_word(step, "1", SIDE["east"]), "")

    def test_a_gateway_is_told_from_an_arch(self):
        step = world({"1": {"east": way(["2"])}, "2": {"west": way(["1"])}}, PAIR, said={"2": "The road passes under a gateway to the west."})
        self.assertEqual(doors.arch_word(step, "1", SIDE["east"]), "gateway")

    def test_an_archway_prop_on_the_side_is_the_ways_doorway(self):
        rooms = {"1": {"east": way(["2"])}, "2": {"west": way(["1"])}}
        _, found = table(world(rooms, PAIR, hand={"2": {"hand": ["archway:stone@west"]}}))
        prop = found["1:east|2:west"]["doorway_prop"]
        self.assertEqual((prop["kind"], prop["look"], prop["room"], prop["with_door"]), ("archway", "stone", "2", False))
        self.assertEqual(found["1:east|2:west"]["way_kind"], "arch")


class GrowthDoors(unittest.TestCase):
    def test_a_door_named_for_branches_is_cut_branches(self):
        step = world({"1": {"east": door(["2"], "branches")}, "2": {}}, PAIR)
        self.assertEqual(doors.growth_look(step, "1", SIDE["east"], "branches")["style"], "branches")

    def test_a_door_with_no_name_is_read_from_the_words_of_the_rooms_about_it(self):
        step = world({"1": {"east": door(["2"])}, "2": {}}, PAIR, said={"2": "The hedges here are tall and dark."})
        said = doors.growth_look(step, "1", SIDE["east"], "")
        self.assertEqual((said["origin"], said["tall"] > 1.0), ("words", True))

    def test_with_nothing_said_the_growth_is_the_lands_own(self):
        step = world({"1": {"east": door(["2"])}, "2": {}}, PAIR)
        said = doors.growth_look(step, "1", SIDE["east"], "")
        self.assertEqual((said["origin"], said["style"], said["tall"]), ("land", "thicket", 1.0))


class TheDoorsSection(unittest.TestCase):
    def test_a_door_is_written_under_both_of_its_faces(self):
        made, _ = table(world({"1": {"east": door(["2"], "oakdoor")}, "2": {"west": door(["1"], "oakdoor")}}, PAIR))
        self.assertEqual(sorted(made.doors.section()), ["1:east", "2:west"])

    def test_each_face_holds_its_own_secret(self):
        rooms = {"1": {"east": door(["2"], "panel", ["HIDDEN"])}, "2": {"west": door(["1"], "panel")}}
        made, _ = table(world(rooms, PAIR))
        held = made.doors.section()
        self.assertEqual((held["1:east"]["secret"], held["2:west"]["secret"]), (True, False))

    def test_a_face_holds_the_exit_its_door_is_read_from_with_its_label(self):
        rooms = {"1": {"east": door(["2"], "panel", ["HIDDEN"])}, "2": {"west": way(["1"])}}
        made, _ = table(world(rooms, PAIR))
        entry = made.doors.section()["2:west"]["entry"]
        self.assertEqual((entry["door_name"], entry["secret"], entry["label"][-5:]), ("panel", True, "panel"))
        self.assertNotEqual(entry["label"], "panel")

    def test_a_door_over_a_way_down_is_a_lid_under_the_faces_up_and_down(self):
        rooms = {"1": {"down": door(["2"], "trapdoor")}, "2": {"up": door(["1"], "trapdoor")}}
        made, found = table(world(rooms))
        edge = found["1:down|2:up"]
        self.assertEqual((edge["way_kind"], edge["door"]["leaf"], "named" in edge["door"]), ("door", "trapdoor", False))
        self.assertEqual(sorted(made.doors.section()), ["1:down", "2:up"])

    def test_the_records_door_carries_the_look_of_the_face_it_is_read_from(self):
        from bake import edges
        rooms = {"1": {"east": way(["2"])}, "2": {"west": door(["1"], "hatchway")}}
        made, found = table(world(rooms, PAIR))
        emitted = edges.emitted(made, found["1:east|2:west"])["door"]
        face = "1:east" if emitted["face"] == "a" else "2:west"
        self.assertEqual(emitted["leaf"], made.doors.section()[face]["leaf"])
        self.assertEqual(emitted["by"], made.doors.section()[face]["by"])


if __name__ == "__main__":
    unittest.main()
