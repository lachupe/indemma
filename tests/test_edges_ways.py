import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.room_rules.room_facts import layout  # noqa: E402
from tests.test_edges_doors import PAIR, door, emitted, table, way, world  # noqa: E402

KEY = "1:up|2:down"
ROPE = {"kind": "rope", "material": "rope", "origin": "words", "said": "rope"}
LADDER = {"kind": "ladder", "material": "wood", "origin": "words", "said": "ladder"}


def up_way(said=None, terrain="FIELD", kinds=None, lower=None, upper=None):
    return world({"1": {"up": lower or way(["2"])}, "2": {"down": upper or way(["1"])}}, said=said, terrain=terrain, kinds=kinds)


def record(step, key=KEY):
    return table(step)[1][key]


class TheWayOfAVerticalRecord(unittest.TestCase):
    def test_a_way_up_or_down_holds_a_way_and_a_level_way_holds_none(self):
        self.assertEqual(sorted(record(up_way())["way"]), ["kind", "material", "mine", "origin"])
        level = table(world({"1": {"east": way(["2"])}, "2": {"west": way(["1"])}}, PAIR))[1]["1:east|2:west"]
        self.assertEqual(level["way"], {})

    def test_the_record_holds_the_layout_s_way_of_its_leading_face(self):
        found = record(up_way(kinds={"1": {"up": LADDER}, "2": {"down": ROPE}}))["way"]
        self.assertEqual((found["kind"], found["material"], found["origin"]), ("ladder", "wood", "words"))

    def test_a_one_way_record_reads_the_face_that_leads(self):
        step = world({"1": {}, "2": {"down": way(["1"])}}, kinds={"2": {"down": ROPE}})
        found = [edge for edge in table(step)[1].values() if edge["way"]]
        self.assertEqual([(edge["one_way"], edge["way"]["kind"]) for edge in found], [(True, "rope")])

    def test_a_vertical_exit_with_no_kind_in_the_layout_fails_with_its_room_named(self):
        step = up_way()
        for rid in ("1", "2"):
            dict.__getitem__(step.layout.rooms, rid).pop("ways")
        with self.assertRaisesRegex(layout.NoWayKind, "room [12]: its way (up|down)"):
            table(step)


class TheMineOfAWay(unittest.TestCase):
    def test_the_higher_room_s_words_say_a_mine_whichever_face_is_a(self):
        mine = "The entrance of an old mine shaft."
        self.assertTrue(record(up_way({"2": mine}))["way"]["mine"])
        self.assertFalse(record(up_way({"1": mine}))["way"]["mine"])
        turned = world({"1": {"down": way(["2"])}, "2": {"up": way(["1"])}}, said={"1": mine})
        self.assertTrue(record(turned, "1:down|2:up")["way"]["mine"])

    def test_a_way_up_to_no_room_of_the_map_is_no_mine(self):
        step = world({"1": {"up": way(["9"])}}, said={"1": "The entrance of an old mine shaft."})
        for edge in table(step)[1].values():
            self.assertFalse(edge["way"].get("mine", False))


class TheKindOfAVerticalWay(unittest.TestCase):
    def test_a_lid_makes_the_way_a_door_and_the_way_keeps_its_own_kind(self):
        edge = record(up_way(kinds={"1": {"up": LADDER}, "2": {"down": LADDER}}, lower=door(["2"], "trapdoor"), upper=door(["1"], "trapdoor")))
        self.assertEqual((edge["way_kind"], edge["way"]["kind"]), ("door", "ladder"))

    def test_a_vertical_record_is_a_vertical_passage_of_kind_vertical(self):
        for said in (ROPE, LADDER, {}):
            edge = record(up_way(kinds={"1": {"up": said}, "2": {"down": said}}))
            self.assertEqual((edge["passage"], edge["kind"]), ("vertical", "vertical"))

    def test_the_emitted_record_holds_the_way_with_its_four_parts(self):
        edge = emitted(up_way(kinds={"1": {"up": ROPE}, "2": {"down": ROPE}}))[KEY]
        self.assertEqual(edge["way"], {"kind": "rope", "material": "rope", "origin": "words", "mine": False})
        self.assertEqual(edge["way_kind"], "rope")


if __name__ == "__main__":
    unittest.main()
