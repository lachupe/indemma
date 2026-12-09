import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.room_facts import ways  # noqa: E402
from tests.test_edges_doors import PAIR, door, emitted, table, way, world  # noqa: E402

KEY = "1:up|2:down"
SAID = {
    "rope_ladder": "A rope ladder hangs up to a platform.",
    "ladder": "A ladder leads up.",
    "rope": "A knotted rope leads up.",
    "winding": "A spiral staircase leads up.",
    "stairs": "A flight of steps leads up.",
    "trapdoor": "A trapdoor is set in the ceiling above.",
    "tree": "You could climb up the tree.",
    "climb": "Handholds lead up the cliff.",
    "slope": "The passage rises steeply up.",
    "hole": "A shaft opens above.",
}
MATERIAL = {"rope_ladder": "wood", "ladder": "wood", "rope": "rope", "trapdoor": "wood", "tree": "bark"}


def up_way(said=None, terrain="FIELD", hand=None, lower=None, upper=None):
    return world({"1": {"up": lower or way(["2"])}, "2": {"down": upper or way(["1"])}}, said=said, hand=hand, terrain=terrain)


def record(step, key=KEY):
    return table(step)[1][key]


class TheWayOfAVerticalRecord(unittest.TestCase):
    def test_a_way_up_or_down_holds_a_way_and_a_level_way_holds_none(self):
        self.assertEqual(sorted(record(up_way())["way"]), ["kind", "material", "mine", "origin"])
        level = table(world({"1": {"east": way(["2"])}, "2": {"west": way(["1"])}}, PAIR))[1]["1:east|2:west"]
        self.assertEqual(level["way"], {})

    def test_the_record_holds_what_the_map_says_of_its_leading_face(self):
        step = up_way({"1": SAID["ladder"]})
        said = ways.way_of(step, "1", "up")
        found = record(step)["way"]
        self.assertEqual((found["kind"], found["material"], found["origin"]), (said["kind"], said["material"], said["origin"]))

    def test_both_faces_of_a_pair_are_one_record_with_one_way(self):
        step = up_way({"2": "A ladder leads down."})
        _, found = table(step)
        self.assertEqual([key for key in found if found[key]["way"]], [KEY])
        self.assertEqual(found[KEY]["way"]["kind"], "ladder")

    def test_a_one_way_record_reads_the_face_that_leads(self):
        step = world({"1": {}, "2": {"down": way(["1"])}}, said={"2": "A rope ladder hangs down."})
        found = [edge for edge in table(step)[1].values() if edge["way"]]
        self.assertEqual([(edge["one_way"], edge["way"]["kind"]) for edge in found], [(True, "rope_ladder")])

    def test_every_kind_of_the_rules_reaches_the_record(self):
        for kind, sentence in SAID.items():
            with self.subTest(kind=kind):
                edge = record(up_way({"1": sentence}))
                self.assertEqual((edge["way"]["kind"], edge["way"]["origin"], edge["way_kind"]), (kind, "words", kind))

    def test_a_kind_of_one_material_has_it_whatever_the_words_or_the_ground(self):
        for kind, material in MATERIAL.items():
            for terrain in ("FIELD", "CAVERN", "INDOORS"):
                with self.subTest(kind=kind, terrain=terrain):
                    self.assertEqual(record(up_way({"1": SAID[kind] + " It is of stone."}, terrain))["way"]["material"], material)

    def test_a_record_s_way_is_always_a_kind_of_the_table(self):
        for terrain in ("FIELD", "FOREST", "INDOORS", "CITY", "TUNNEL", "CAVERN", "MOUNTAINS", "WATER"):
            for flags in (("EXIT",), ("EXIT", "CLIMB"), ("EXIT", "DOOR")):
                with self.subTest(terrain=terrain, flags=flags):
                    edge = record(up_way(terrain=terrain, lower=way(["2"], flags), upper=way(["1"], flags)))
                    self.assertIn(edge["way"]["kind"], ways.KINDS)
                    self.assertIn(edge["way"]["material"], ("wood", "stone", "rock", "earth", "rope", "bark"))

    def test_water_over_its_bottom_is_a_water_way_whatever_the_words(self):
        edge = record(up_way({"1": SAID["ladder"]}, {"1": "UNDERWATER", "2": "WATER"}))
        self.assertEqual((edge["way"]["kind"], edge["way"]["origin"], edge["way_kind"]), ("water", "terrain", "water"))

    def test_water_over_land_is_no_water_way(self):
        edge = record(up_way(terrain={"1": "UNDERWATER", "2": "FIELD"}))
        self.assertNotEqual(edge["way"]["kind"], "water")

    def test_a_climb_flag_is_a_tree_in_a_forest_and_a_climb_elsewhere(self):
        flagged = way(["2"], ("EXIT", "CLIMB"))
        for terrain, kind in (("FOREST", "tree"), ("HILLS", "climb"), ("CAVERN", "climb")):
            with self.subTest(terrain=terrain):
                edge = record(up_way(terrain=terrain, lower=flagged))
                self.assertEqual((edge["way"]["kind"], edge["way"]["origin"]), (kind, "flag"))

    def test_the_words_come_before_the_flag_and_the_ground(self):
        edge = record(up_way({"1": SAID["rope"]}, "FOREST", lower=way(["2"], ("EXIT", "CLIMB"))))
        self.assertEqual((edge["way"]["kind"], edge["way"]["origin"]), ("rope", "words"))

    def test_a_hand_s_way_stands_over_the_words_from_either_end(self):
        for rid, direction in (("1", "up"), ("2", "down")):
            with self.subTest(room=rid):
                edge = record(up_way({"1": SAID["stairs"]}, hand={rid: {"ways": {direction: "winding"}}}))
                self.assertEqual((edge["way"]["kind"], edge["way"]["origin"], edge["way_kind"]), ("winding", "hand", "winding"))

    def test_a_hand_s_ledge_is_a_slope(self):
        edge = record(up_way(hand={"1": {"ways": {"up": "ledge"}}}))
        self.assertEqual((edge["way"]["kind"], edge["way"]["origin"]), ("slope", "hand"))

    def test_a_hand_s_word_that_is_no_kind_changes_nothing(self):
        plain = record(up_way({"1": SAID["ladder"]}))["way"]
        self.assertEqual(record(up_way({"1": SAID["ladder"]}, hand={"1": {"ways": {"up": "escalator"}}}))["way"], plain)

    def test_a_slope_between_built_rooms_is_stone(self):
        self.assertEqual(record(up_way({"1": SAID["slope"]}, "CITY"))["way"]["material"], "stone")
        self.assertNotEqual(record(up_way({"1": SAID["slope"]}, "FIELD"))["way"]["material"], "stone")

    def test_a_slope_on_a_road_is_stone(self):
        edge = record(up_way({"1": SAID["slope"]}, lower=way(["2"], ("EXIT", "ROAD"))))
        self.assertEqual(edge["way"]["material"], "stone")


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
        edge = record(up_way({"1": SAID["ladder"]}, lower=door(["2"], "trapdoor"), upper=door(["1"], "trapdoor")))
        self.assertEqual((edge["way_kind"], edge["way"]["kind"]), ("door", "ladder"))

    def test_a_door_with_no_words_is_named_by_its_name(self):
        for name, kind in (("ladder", "ladder"), ("stairway", "stairs"), ("hatch", "trapdoor"), ("trunk", "tree"), ("cliff", "climb"), ("xyzzy", "hole")):
            with self.subTest(name=name):
                edge = record(up_way(lower=door(["2"], name), upper=door(["1"], name)))
                self.assertEqual((edge["way"]["kind"], edge["way"]["origin"], edge["way_kind"]), (kind, "door", "door"))

    def test_a_door_with_no_name_is_a_trapdoor_in_a_built_room_and_a_hole_elsewhere(self):
        for terrain, kind in (("INDOORS", "trapdoor"), ("CITY", "trapdoor"), ("FIELD", "hole"), ("CAVERN", "hole")):
            with self.subTest(terrain=terrain):
                edge = record(up_way(terrain=terrain, lower=door(["2"]), upper=door(["1"])))
                self.assertEqual((edge["way"]["kind"], edge["way_kind"]), (kind, "door"))

    def test_a_vertical_record_is_a_vertical_passage_of_kind_vertical(self):
        for sentence in SAID.values():
            edge = record(up_way({"1": sentence}))
            self.assertEqual((edge["passage"], edge["kind"]), ("vertical", "vertical"))

    def test_the_emitted_record_holds_the_way_with_its_four_parts(self):
        edge = emitted(up_way({"1": SAID["rope"]}))[KEY]
        self.assertEqual(edge["way"], {"kind": "rope", "material": "rope", "origin": "words", "mine": False})
        self.assertEqual(edge["way_kind"], "rope")


class AWayBetweenADeckAndTheWaterUnderIt(unittest.TestCase):
    SHORE = "The land rises up out of the waters in a very gentle slope."
    PIER = {"2": {"waterfront": {"kind": "pier"}}}

    def pier(self, said=None, hand=None):
        return world({"1": {"up": way(["2"])}, "2": {"down": way(["1"])}}, said=said, hand=hand, terrain={"1": "WATER", "2": "CITY"})

    def test_the_waters_own_words_are_not_the_decks_way(self):
        step = self.pier(said={"1": self.SHORE}, hand=self.PIER)
        for room, direction in (("2", "down"), ("1", "up")):
            found = ways.way_of(step, room, direction)
            self.assertEqual((found["kind"], found["origin"], found["material"]), ("ladder", "deck", "wood"), (room, direction))

    def test_the_decks_own_words_name_its_way(self):
        step = self.pier(said={"1": self.SHORE, "2": "A flight of steps leads down."}, hand=self.PIER)
        self.assertEqual([ways.way_of(step, room, direction)["kind"] for room, direction in (("2", "down"), ("1", "up"))], ["stairs", "stairs"])

    def test_a_bank_over_the_water_keeps_what_the_words_say(self):
        self.assertEqual(ways.way_of(self.pier(said={"1": self.SHORE}), "2", "down")["kind"], "slope")


if __name__ == "__main__":
    unittest.main()
