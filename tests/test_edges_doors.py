import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.edges import step as edges
from bake.room_rules import wall_kits  # noqa: E402
from bake.edges import door_look, doors, plots, records, way_sides  # noqa: E402
from bake.room_rules.room_facts import overlay as overlay_mod  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402
from bake.room_rules.room_facts.layout import WORLD, Layout  # noqa: E402
from bake.room_rules.room_facts.people import People  # noqa: E402
from tests import way_kinds  # noqa: E402

SIDE = {"west": 0, "north": 1, "east": 2, "south": 3}


def way(to, flags=("EXIT",), door_flags=(), name=""):
    return {"outgoing": list(to), "flags": list(flags), "door_flags": list(door_flags), "door_name": name}


def door(to, name="", door_flags=(), flags=("EXIT", "DOOR")):
    return way(to, flags, door_flags, name)


def world(rooms, beside=(), said=None, hand=None, terrain="FIELD", kinds=None):
    made, pieces = {}, {}
    for at, (rid, ways) in enumerate(sorted(rooms.items(), key=lambda kv: int(kv[0]))):
        fields = {"terrain": [terrain.get(rid, "FIELD") if isinstance(terrain, dict) else terrain]}
        if said and rid in said:
            fields["description"] = [said[rid]]
        made[rid] = {"room_id": rid, "server_id": "", "name": "", "fields": fields, "exits": ways, "coord": (at * 5, 0, 0), "key": "mm:" + rid}
        pieces[rid] = {"frame": WORLD, "space": WORLD, "cell": [at * 5, 0, 0], "beside": [[], [], [], []],
                       "ways": way_kinds.of_exits(ways, (kinds or {}).get(rid))}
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


def emitted(step):
    made = records.Records(step)
    return {edge["key"]: edges.emitted(made, edge) for edge in made.sides()}


def piece(step, rid):
    return dict.__getitem__(step.layout.rooms, rid)


PAIR = [("1", "east", "2")]
OPEN_PAIR = {"1": {"east": way(["2"])}, "2": {"west": way(["1"])}}
ARCH = {"word": "arch"}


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

    def test_opening_words_cannot_erase_a_working_door(self):
        for kind in ("archway", "gap_in_hedge"):
            for near, far in ((way, door), (door, way), (door, door)):
                with self.subTest(kind=kind, near=near, far=far), mock.patch.object(doors, "door_read", return_value={"kind": kind}):
                    step = world({"1": {"east": near(["2"])}, "2": {"west": far(["1"])}}, PAIR, terrain="CITY")
                    made, _ = table(step)
                    for room, direction in (("1", "east"), ("2", "west")):
                        look = made.doors.look_of_face(room, direction)
                        self.assertEqual(look["read"], kind)
                        self.assertNotIn(look["leaf"], ("", "none"))
                    for neighbours in (PAIR, ()):
                        city = world({"1": {"east": near(["2"])}, "2": {"west": far(["1"])}}, neighbours, terrain="CITY")
                        row = way_sides.row(city, emitted(city)["1:east|2:west"])
                        self.assertIn("closed", row["states"])
                        self.assertNotIn(row["leaf"]["kind"], ("", "none"))
            self.assertEqual(door_look.of({"reading": {"kind": kind}})["leaf"], "none")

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


class TheLeafOfAWayThroughATownWall(unittest.TestCase):
    def kind(self, course_gate):
        step = world({"1": {"east": door(["2"], "irongate")}, "2": {"west": door(["1"], "irongate")}}, PAIR)
        edge = emitted(step)["1:east|2:west"]
        edge["doorway"] = {"opening": {"width": 2.0, "height": 2.7, "depth": 1.29, "shape": "square"}}
        with mock.patch.object(doors, "course_gate", side_effect=lambda _step, rid, _direction: course_gate if rid == "2" else ""):
            return way_sides.row(step, edge)["leaf"]["kind"]

    def test_the_doorway_the_town_wall_replaces_never_decides_what_the_door_is_made_of(self):
        self.assertEqual(self.kind("town-gate"), "iron_gate")

    def test_bars_in_a_square_doorway_that_stands_are_still_a_plank(self):
        self.assertEqual(self.kind(""), "plank")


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
        for look, name, cover in (("rock", "looserocks", "rocks"), ("rock", "rubble", "rocks"), ("growth", "lichen", "curtain"),
                                  ("rock", "crevice", "rocks"), ("growth", "branches", ""), ("ground", "burrow", "")):
            self.assertEqual(doors.cover_of(look, name), cover, name)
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


UNFOUND = {"found_leaf": "", "found_material": "", "carving": ""}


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

    def told(self, named, hidden="12", frames=None):
        rooms = {"1": {"east": door(["2"], "", ["HIDDEN"] if "1" in hidden else [])}, "2": {"west": door(["1"], "", ["HIDDEN"] if "2" in hidden else [])}}
        words = {room: {"kind": "gate", "look": "tall " + room, "material": "", "said": "stated"} for room in named}
        with mock.patch.object(doors, "door_read", side_effect=lambda _step, rid, _direction: words.get(rid, {})):
            step = world(rooms, PAIR)
            for room, frame in (frames or {}).items():
                piece(step, room).update(frame=frame, space=frame)
            edge = emitted(step)["1:east|2:west"]
            return edge, way_sides.row(step, edge)["faces"]

    def test_each_face_of_a_door_hidden_from_both_asks_its_own_rooms_words(self):
        for named, covered in (("1", (False, True)), ("2", (True, False)), ("12", (False, False)), ("", (True, True))):
            for frames in (None, {"2": "space:den"}):
                with self.subTest(named=named, frames=frames):
                    edge, faces = self.told(named, frames=frames)
                    self.assertEqual((faces["a"]["covered"], faces["b"]["covered"]), covered)
                    self.assertEqual((edge["discovery"]["covered_a"], edge["discovery"]["covered_b"]), covered)
                    self.assertTrue(faces["a"]["secret"] and faces["b"]["secret"], "it stays a secret until found")

    def test_a_door_hidden_from_one_face_is_covered_there_unless_that_room_names_it(self):
        for hidden, named, covered in (("1", "", (True, False)), ("1", "2", (True, False)), ("1", "1", (False, False)),
                                       ("2", "", (False, True)), ("2", "1", (False, True)), ("2", "2", (False, False))):
            with self.subTest(hidden=hidden, named=named):
                _edge, faces = self.told(named, hidden)
                self.assertEqual((faces["a"]["covered"], faces["b"]["covered"]), covered)

    def test_the_leaf_of_a_door_hidden_from_both_has_the_look_of_the_one_room_that_names_it(self):
        self.assertEqual([self.told(named)[0]["door"]["face"] for named in ("1", "2", "12", "")], ["a", "b", "a", "a"])

    def test_an_opening_a_hidden_face_names_never_takes_the_leaf_of_a_plain_door_on_the_other(self):
        hidden, plain = (lambda to: door([to], "", ["HIDDEN"])), (lambda to: door([to]))
        for named, ways in (("1", lambda far: {"1": {"east": hidden("2")}, "2": {"west": far("1")}}), ("2", lambda far: {"1": {"east": far("2")}, "2": {"west": hidden("1")}})):
            words = {named: {"kind": "doorway", "look": "", "material": "", "said": "stated"}}
            for far, leafless in ((plain, False), (hidden, True)):
                with self.subTest(named=named, leafless=leafless), mock.patch.object(doors, "door_read", side_effect=lambda _step, rid, _direction, words=words: words.get(rid, {})):
                    step = world(ways(far), PAIR)
                    row = way_sides.row(step, emitted(step)["1:east|2:west"])
                    self.assertEqual(row["leaf"]["kind"] in ("", "none"), leafless)
                    self.assertFalse(next(face for face in row["faces"].values() if face["room"] == named)["covered"])

    def test_a_house_takes_a_door_one_room_alone_names_for_a_hidden_way(self):
        for named, hidden in (("1", True), ("2", True), ("12", False), ("", True)):
            with self.subTest(named=named):
                _edge, faces = self.told(named)
                self.assertEqual(plots.shut([{"faces": faces}], ["1"]), hidden)

    def leaf_hidden_from(self, hidden, looks):
        rooms = {"1": {"east": door(["2"], "", ["HIDDEN"] if "1" in hidden else [])}, "2": {"west": door(["1"], "", ["HIDDEN"] if "2" in hidden else [])}}
        step = world(rooms, PAIR)
        with mock.patch.object(doors.Doors, "look_of_face", lambda _self, rid, _direction: dict({"leaf": "kit", "look": "", "family": "", "cover": ""}, **looks[rid])):
            edge = emitted(step)["1:east|2:west"]
            return edge["door"]["face"], way_sides.row(step, edge)["leaf"]

    def test_a_way_hidden_from_one_face_carries_the_found_door_that_face_knows(self):
        plated = {"found_leaf": "board", "found_material": "iron", "carving": "plate.glb"}
        for found in (plated, dict(UNFOUND, found_leaf="kit", found_material="timber")):
            looks = {"1": dict(UNFOUND, material="stone"), "2": dict(found, material="rock")}
            face, leaf = self.leaf_hidden_from("2", looks)
            _face, before = self.leaf_hidden_from("2", dict(looks, **{"2": dict(UNFOUND, material="rock")}))
            self.assertEqual((face, leaf["found_leaf"], leaf["found_material"], leaf.get("carving", "")), ("a",) + tuple(found[key] for key in UNFOUND))
            told = tuple(UNFOUND)
            self.assertEqual({k: v for k, v in leaf.items() if k not in told}, {k: v for k, v in before.items() if k not in told}, "unfound it says what it said")

    def test_a_found_look_that_is_no_hung_door_or_the_same_stuff_or_of_a_plain_way_is_not_carried(self):
        open_face = dict(UNFOUND, material="timber")
        for hidden, found in (("2", ("rock", "rock")), ("2", ("branches", "growth")), ("2", ("kit", "timber")), ("", ("board", "iron")), ("12", ("board", "iron"))):
            _face, leaf = self.leaf_hidden_from(hidden, {"1": open_face, "2": dict(UNFOUND, material="stone", found_leaf=found[0], found_material=found[1])})
            self.assertEqual((leaf["found_leaf"], leaf["found_material"]), ("", ""), (hidden, found))

    def test_a_plain_door_has_no_cover_fields(self):
        edge, faces = self.told("1", hidden="")
        self.assertNotIn("covered_a", edge["discovery"])
        self.assertFalse(faces["a"]["covered"] or faces["b"]["covered"])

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
        from bake.edges import step as edges
        rooms = {"1": {"east": way(["2"])}, "2": {"west": door(["1"], "hatchway")}}
        made, found = table(world(rooms, PAIR))
        emitted = edges.emitted(made, found["1:east|2:west"])["door"]
        face = "1:east" if emitted["face"] == "a" else "2:west"
        self.assertEqual(emitted["leaf"], made.doors.section()[face]["leaf"])
        self.assertEqual(emitted["by"], made.doors.section()[face]["by"])


class TheKindOfAnArch(unittest.TestCase):
    def test_a_way_no_word_calls_an_arch_has_none(self):
        self.assertEqual(door_look.arch_of({}, "elven", "elven", True), {})

    def test_a_ruin_is_a_ruin_whoever_built_it_and_whatever_grows_there(self):
        self.assertEqual(door_look.arch_of(dict(ARCH, ruin=True, wood=True), "elven", "elven", True)["kind"], "ruin")

    def test_a_wooden_arch_is_the_timber_kits(self):
        found = door_look.arch_of(dict(ARCH, wood=True), "elven", "", True)
        self.assertEqual((found["kind"], found["kit"]), ("timber", "timber"))

    def test_an_arch_in_a_barrier_of_growth_is_grown_of_it_unless_it_is_barred(self):
        self.assertEqual(door_look.arch_of(ARCH, "", "", True)["kind"], "growth")
        barred = door_look.arch_of(dict(ARCH, bars=True), "", "", True)
        self.assertNotEqual(barred["kind"], "growth")
        self.assertTrue(barred["bars"])

    def test_the_elves_arch_stands_in_an_elven_room_or_an_elven_wall(self):
        self.assertEqual(door_look.arch_of(ARCH, "elven", "", False)["kind"], "elven_open")
        for kit in wall_kits.kits():
            if wall_kits.people_of(kit).startswith("elven"):
                self.assertEqual(door_look.arch_of(ARCH, "", kit, False)["kind"], "elven_open", kit)

    def test_a_kit_that_stands_in_for_the_elves_house_in_a_place_has_their_arch(self):
        stands = {placed for row in wall_kits.table()["places"].values() for people, placed in wall_kits.stands_for(row).items() if people.startswith("elven")}
        self.assertTrue(stands)
        for kit in stands | {wall_kits.inside_kit(placed) for placed in stands} - {""}:
            self.assertEqual(door_look.arch_of(ARCH, "", kit, False)["kind"], "elven_open", kit)

    def test_an_arch_takes_the_walls_kit_only_where_that_kit_is_worked_or_hewn_and_has_a_gate(self):
        lent = 0
        for kit in list(wall_kits.kits()) + ["", "no_such"]:
            found = door_look.arch_of(ARCH, "", kit, False)
            self.assertIn(found["kit"], ("", kit, "elven"), kit)
            if found["kind"] == "kit" and found["kit"]:
                lent += 1
                self.assertTrue(wall_kits.has_piece(kit, "gate"), kit)
                self.assertTrue(wall_kits.base(kit) == "worked" or wall_kits.row(kit)["stone"] == "hewn", kit)
        self.assertTrue(lent)


class TheArchOfARecord(unittest.TestCase):
    def test_words_naming_an_arch_on_the_side_lay_one_on_the_way(self):
        arch = emitted(world(OPEN_PAIR, PAIR, said={"2": "A stone archway leads west."}))["1:east|2:west"]["arch"]
        self.assertEqual((arch["kind"], arch["bars"]), ("kit", False))
        self.assertIn(arch["face"], ("a", "b"))

    def test_a_way_nobody_calls_an_arch_holds_none(self):
        self.assertNotIn("arch", emitted(world(OPEN_PAIR, PAIR))["1:east|2:west"])

    def test_a_door_in_the_way_leaves_no_arch(self):
        rooms = {"1": {"east": door(["2"])}, "2": {"west": door(["1"])}}
        self.assertNotIn("arch", emitted(world(rooms, PAIR, said={"1": "A stone archway leads east."}))["1:east|2:west"])

    def test_a_house_standing_on_either_room_leaves_no_arch(self):
        for housed in ("1", "2"):
            step = world(OPEN_PAIR, PAIR, said={"1": "A stone archway leads east."})
            piece(step, housed).update(stands=True, house=[housed])
            with mock.patch.object(doors.house_models, "standing_model", lambda w, rid: "a model"):
                self.assertNotIn("arch", emitted(step)["1:east|2:west"], housed)

    def test_a_room_the_layout_stands_no_house_on_keeps_its_arch(self):
        step = world(OPEN_PAIR, PAIR, said={"1": "A stone archway leads east."})
        with mock.patch.object(doors.house_models, "standing_model", lambda w, rid: "a model"):
            self.assertIn("arch", emitted(step)["1:east|2:west"])

    def test_a_hobbits_hill_is_a_house_with_no_model_of_its_own(self):
        step = world(OPEN_PAIR, PAIR, said={"1": "A stone archway leads east."})
        piece(step, "2").update(stands=True, house=["2"])
        with mock.patch.object(doors.p, "is_smial", lambda w, rooms: True):
            self.assertNotIn("arch", emitted(step)["1:east|2:west"])
            unstood = world(OPEN_PAIR, PAIR, said={"1": "A stone archway leads east."})
            self.assertIn("arch", emitted(unstood)["1:east|2:west"])

    def test_a_house_the_layout_stands_with_no_model_keeps_the_arch(self):
        step = world(OPEN_PAIR, PAIR, said={"1": "A stone archway leads east."})
        piece(step, "1").update(stands=True, house=["1"])
        self.assertIn("arch", emitted(step)["1:east|2:west"])

    def test_an_exit_that_leads_off_the_map_still_holds_its_arch(self):
        found = emitted(world({"1": {"east": way(["9"])}}, said={"1": "A stone archway leads east."}))
        self.assertEqual(found["1:east|"]["arch"]["face"], "a")

    def test_an_archway_prop_makes_the_arch_where_no_words_do(self):
        arch = emitted(world(OPEN_PAIR, PAIR, hand={"2": {"hand": ["archway:stone@west"]}}))["1:east|2:west"]["arch"]
        self.assertEqual((arch["kind"], arch["bars"]), ("kit", False))

    def test_a_ruined_prop_makes_a_ruined_arch_and_a_timber_one_a_timber_arch(self):
        for stated, kind in (({"state": "ruined"}, "ruin"), ({"state": "broken"}, "ruin"), ({"material": "timber"}, "timber")):
            hand = {"2": {"hand": [dict(stated, prop="archway:stone@west")]}}
            self.assertEqual(emitted(world(OPEN_PAIR, PAIR, hand=hand))["1:east|2:west"]["arch"]["kind"], kind, stated)

    def test_a_portcullis_on_either_face_bars_the_arch(self):
        for room, side in (("1", "east"), ("2", "west")):
            arch = emitted(world(OPEN_PAIR, PAIR, hand={room: {"hand": ["portcullis@" + side]}}))["1:east|2:west"]["arch"]
            self.assertTrue(arch["bars"], room)

    def test_the_arch_says_which_word_it_was_read_from(self):
        arch = emitted(world(OPEN_PAIR, PAIR, said={"1": "The road passes under a gateway to the east."}))["1:east|2:west"]["arch"]
        self.assertIn("gateway", arch["by"])


class TheElvesOpenArch(unittest.TestCase):
    def facts(self, kit, **changed):
        said = {"kit": kit, "family": wall_kits.base(kit), "door": False, "mouth": False, "climbs": False, "wide": False, "city": True,
                "exit_here": True, "rooms": [{"wet": False, "text": "A quiet lawn.", "side": "east"}, {"wet": False, "text": "", "side": "west"}]}
        said.update(changed)
        return said

    def open_kits(self):
        found = [kit for kit in wall_kits.kits() if wall_kits.has_piece(kit, "gate_open")]
        self.assertTrue(found)
        return found

    def test_a_kit_with_an_open_gate_stands_it_on_an_open_way(self):
        for kit in self.open_kits():
            found = door_look.elven_open(self.facts(kit))
            self.assertEqual((found["kind"], found["kit"], found["bars"]), ("elven_open", kit, False), kit)

    def test_a_kit_with_no_open_gate_stands_none(self):
        for kit in wall_kits.kits():
            if not wall_kits.has_piece(kit, "gate_open"):
                self.assertEqual(door_look.elven_open(self.facts(kit)), {}, kit)
        self.assertEqual(door_look.elven_open(self.facts("")), {})

    def test_a_door_a_mouth_a_climb_or_a_wide_open_side_takes_no_arch(self):
        for kit in self.open_kits():
            for fact in ("door", "mouth", "climbs", "wide"):
                self.assertEqual(door_look.elven_open(self.facts(kit, **{fact: True})), {}, fact)

    def test_a_side_of_another_family_than_the_kits_takes_no_arch(self):
        for kit in self.open_kits():
            self.assertEqual(door_look.elven_open(self.facts(kit, family="other")), {})

    def test_water_on_either_side_takes_no_arch(self):
        for kit in self.open_kits():
            for wet in (0, 1):
                rooms = [{"wet": at == wet, "text": "", "side": side} for at, side in enumerate(("east", "west"))]
                self.assertEqual(door_look.elven_open(self.facts(kit, rooms=rooms)), {})

    def test_words_that_leave_the_side_open_take_no_arch_and_words_of_another_side_do_not_matter(self):
        for kit in self.open_kits():
            railed = [{"wet": False, "text": "A railing runs along the east.", "side": "east"}]
            other = [{"wet": False, "text": "A railing runs along the north.", "side": "east"}]
            self.assertEqual(door_look.elven_open(self.facts(kit, rooms=railed)), {})
            self.assertTrue(door_look.elven_open(self.facts(kit, rooms=other)))

    def test_outside_a_city_only_an_exits_way_takes_the_arch(self):
        for kit in self.open_kits():
            self.assertEqual(door_look.elven_open(self.facts(kit, city=False, exit_here=False)), {})
            self.assertTrue(door_look.elven_open(self.facts(kit, city=False, exit_here=True)))


class TheWayOfALegendHome(unittest.TestCase):
    def home(self, said=None, **layout):
        step = world(OPEN_PAIR, PAIR, said=said)
        piece(step, "2").update(space="space:home", frame="space:home", space_door_only=True, front_way={"room": "1", "to": "2", "dir": "east"},
                                own_space={"space": "space:home"})
        piece(step, "2").update(layout)
        return step

    def test_the_way_out_of_a_legend_home_is_marked_on_the_homes_face(self):
        home = emitted(self.home())["1:east|2:west"]["home"]
        self.assertEqual((home["face"], home["doorway"]), ("b", False))
        self.assertNotIn("house", home)

    def test_a_way_between_rooms_of_no_legend_home_has_no_home(self):
        self.assertNotIn("home", emitted(world(OPEN_PAIR, PAIR))["1:east|2:west"])
        step = self.home(space_door_only=False)
        self.assertNotIn("home", emitted(step)["1:east|2:west"])

    def test_words_that_name_an_opening_on_the_homes_side_make_its_way_a_doorway(self):
        self.assertTrue(emitted(self.home(said={"2": "An open doorway leads west."}))["1:east|2:west"]["home"]["doorway"])

    def test_words_that_name_an_opening_on_another_side_do_not(self):
        self.assertFalse(emitted(self.home(said={"2": "An open doorway leads north."}))["1:east|2:west"]["home"]["doorway"])

    def test_the_homes_house_is_a_model_only_where_the_layout_stands_a_legend_house_with_one(self):
        with mock.patch.object(doors.house_models, "standing_model", lambda w, rid: "a model"):
            stood = self.home(stands=True, house=["2"], own_space={"space": "space:home", "legend_house": True})
            self.assertEqual(emitted(stood)["1:east|2:west"]["home"]["house"], "model")
            for lacking in ({"stands": False, "house": []}, {"own_space": {"space": "space:home", "legend_house": False}}):
                step = self.home(stands=True, house=["2"], own_space={"space": "space:home", "legend_house": True})
                piece(step, "2").update(lacking)
                self.assertNotIn("house", emitted(step)["1:east|2:west"]["home"], lacking)
        modelless = self.home(stands=True, house=["2"], own_space={"space": "space:home", "legend_house": True})
        self.assertNotIn("house", emitted(modelless)["1:east|2:west"]["home"])


class TheLeafAWallLookHangs(unittest.TestCase):
    def test_a_look_with_a_leaf_of_its_own_hangs_it_on_a_plain_or_wooden_door_and_on_the_names_it_lists(self):
        for look, row in wall_kits.table()["look_leaves"].items():
            for word in row.get("has", ()):
                self.assertTrue(door_look.look_leaf(look, "iron" + word), look)
            if row.get("plain", False):
                self.assertTrue(door_look.look_leaf(look, ""), look)
                self.assertTrue(door_look.look_leaf(look, "wooden door"), look)

    def test_a_look_no_row_names_hangs_no_leaf(self):
        self.assertFalse(door_look.look_leaf("no_such", "gate"))
        self.assertFalse(door_look.look_leaf("", ""))


if __name__ == "__main__":
    unittest.main()
