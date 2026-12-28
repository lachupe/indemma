import json
import os
import sys
import unittest
from types import SimpleNamespace
from typing import ClassVar
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.room_rules import model_doors, model_pool  # noqa: E402
from bake.inputs import reading_rows
from bake.layout_py import layout_facts, layout_placement
from bake.room_rules.side_records import door_models
from bake.edges import portal_look, portals, way_sides  # noqa: E402
from bake.room_rules.room_facts import presentation  # noqa: E402
from bake.ways import way_records  # noqa: E402
from bake.verification import world_rules  # noqa: E402
from tests.test_edges_doors import PAIR, door, emitted, piece, table, way, world  # noqa: E402

SPACE = "space:made-up"
OPEN_WAY = {"1": {"east": way(["2"])}, "2": {"west": way(["1"])}}
UP_WAY = {"1": {"up": way(["2"])}, "2": {"down": way(["1"])}}


def entered(**said):
    made = {"icon": "", "icon_by": "", "kind": "", "display": "", "has_model": False, "dark": False, "name": "", "storeys": 0,
            "inside": False, "footprint_by": "", "seed": SPACE, "members": ["2"], "front": {"room": "1", "to": "2", "dir": "east"}}
    made.update(said)
    return made


def row(direction="east", look="model", space=SPACE, icon="", by="front", **said):
    return {"dir": direction, "space": space, "look": look, "icon": icon, "model": "", "by": by, "into": entered(**said)}


def entered_world(rooms=None, rows=None, **more):
    step = world(rooms or OPEN_WAY, PAIR, **more)
    for rid, found in (rows or {"1": [row()]}).items():
        piece(step, rid)["portals"] = found
    return step


class TheWayIntoASpace(unittest.TestCase):
    def test_a_way_with_no_portal_in_the_layout_has_none(self):
        _, found = table(world(OPEN_WAY, PAIR))
        self.assertEqual(found["1:east|2:west"]["portal"], {})

    def test_the_portal_is_read_from_the_face_whose_direction_it_leaves_by(self):
        _, found = table(entered_world(rows={"2": [row("west"), row("north", space="space:other")]}))
        portal = found["1:east|2:west"]["portal"]
        self.assertEqual((portal["face"], portal["space"], portal["spaces"]), ("b", SPACE, []))

    def test_a_second_portal_on_the_way_is_listed_only_where_it_enters_another_space(self):
        same = entered_world(rows={"1": [row()], "2": [row("west")]})
        other = entered_world(rows={"1": [row()], "2": [row("west", space="space:other")]})
        self.assertEqual(table(same)[1]["1:east|2:west"]["portal"]["spaces"], [])
        self.assertEqual([entry["space"] for entry in table(other)[1]["1:east|2:west"]["portal"]["spaces"]], ["space:other"])

    def test_each_listed_space_has_its_own_look(self):
        step = entered_world(rows={"1": [row(look="window")], "2": [row("west", look="door", space="space:other")]})
        portal = emitted(step)["1:east|2:west"]["portal"]
        self.assertEqual((portal["piece"], portal["by_space"]["space:other"]["piece"]), ("window", "door"))

    def test_a_way_in_says_whether_a_hobbits_hole_stands_at_its_front(self):
        def hole(icon, smial):
            way_in = row(icon=icon)
            way_in["into"].update(icon=icon)
            with mock.patch.object(presentation, "is_smial", return_value=smial), mock.patch.object(presentation, "is_home", return_value=False):
                return emitted(entered_world(rows={"1": [way_in]}))["1:east|2:west"]["portal"]["hole"]

        for icon, smial, said in (("house", True, True), ("house", False, False), ("village", True, False), ("legend_home", True, False)):
            self.assertEqual(hole(icon, smial), said, (icon, smial))

    def test_a_way_in_drawn_as_a_model_is_a_drawn_way(self):
        _, found = table(entered_world())
        self.assertEqual(found["1:east|2:west"]["kind"], "drawn")

    def test_a_way_in_whose_model_is_off_is_an_ordinary_level_way(self):
        _, found = table(entered_world(rows={"1": [row(look="none")]}))
        edge = found["1:east|2:west"]
        self.assertEqual((edge["passage"], edge["kind"], edge["way_kind"]), ("level", "open", "open"))
        self.assertTrue(edge["class_pair"].endswith("/level"))
        self.assertTrue(portals.unmodelled(edge))

    def test_a_caves_way_that_has_no_model_and_nothing_else_drawing_it_is_still_a_way_in(self):
        _, found = table(entered_world(rows={"1": [row(look="none", icon="cave")]}))
        edge = found["1:east|2:west"]
        self.assertEqual((edge["passage"], edge["kind"], edge["way_kind"]), ("into-space", "drawn", "portal"))
        self.assertFalse(portals.unmodelled(edge))
        self.assertEqual(world_rules.off_model_faults([edge]), [])

    def test_a_door_or_a_closure_of_its_own_draws_a_caves_way_that_has_no_model(self):
        way_in = {"face": "a", "look": "none", "icon": "cave"}
        for drawn_by in ({"door": {"cover": "leaf"}}, {"doorway_prop": {"file": "made-up"}}, {"closure_a": {"accent": "rocks"}},
                         {"closure_b": {"accent": "wall"}}):
            edge = dict({"portal": way_in, "passage": "level"}, **drawn_by)
            self.assertTrue(portals.unmodelled(edge), drawn_by)
        self.assertFalse(portals.unmodelled({"portal": way_in, "passage": "level", "door": {}, "closure_a": {"accent": ""}}))

    def test_a_way_up_keeps_its_passage_whatever_its_portal_looks_like(self):
        _, found = table(entered_world(UP_WAY, {"1": [row("up", look="none")]}))
        edge = found["1:up|2:down"]
        self.assertEqual(edge["passage"], "vertical")
        self.assertFalse(portals.unmodelled(edge))

    def test_a_portal_up_or_down_has_a_piece_and_an_in_piece_and_no_side_look(self):
        portal = emitted(entered_world(UP_WAY, {"1": [row("up")]}))["1:up|2:down"]["portal"]
        self.assertEqual((portal["piece"], portal["in_piece"]), ("stairwell", ""))
        self.assertNotIn("mouth", portal)

    def test_a_models_side_portal_into_the_same_space_is_the_in_piece_of_its_way_up(self):
        step = entered_world({"1": {"up": way(["2"])}, "2": {"down": way(["1"])}}, {"1": [row("up", icon="tower"), row("north")]})
        self.assertEqual(emitted(step)["1:up|2:down"]["portal"]["in_piece"], "1 north")

    def test_a_field_gates_place_is_a_course_and_no_gate_model(self):
        gate = {"piece": "gate", "by": "front", "entrance_model": ""}
        self.assertTrue(portal_look.course_gate(gate, "", "field_gate"))
        self.assertTrue(portal_look.course_gate(gate, "", "palisade_gate"))
        for kept in ((gate, "keep", "field_gate"), (gate, "", "plank"), (dict(gate, by="hand"), "", "field_gate"),
                     (dict(gate, entrance_model="fort_gate"), "", "field_gate"), (dict(gate, piece="hut"), "", "field_gate")):
            self.assertFalse(portal_look.course_gate(*kept), kept)


class TheFenceGateOfAHouse(unittest.TestCase):
    def baked(self, look="fence", model="house.glb", hand=True):
        way_in = row(icon="house", by="hand")
        way_in["model"] = model
        said = {"1": {"door_looks": {"east": look}, "boundaries": {"east": "fence"}}} if hand else None
        step = entered_world({"1": {"east": door(["2"])}, "2": {"west": door(["1"])}}, {"1": [way_in]}, hand=said)
        made = emitted(step)["1:east|2:west"]
        piece(step, "2").update(frame=SPACE, space=SPACE)
        return made, way_sides.row(step, made)

    def test_a_stated_fence_look_on_a_house_way_hangs_the_gate_outside_and_keeps_the_house(self):
        made, side = self.baked()
        self.assertEqual(made["door"]["leaf"], "field_gate")
        self.assertTrue(made["portal"]["gated"])
        self.assertEqual((made["portal"]["model"], made["portal"]["piece"]), ("house.glb", "house"))
        self.assertEqual(side["drawer"], "way_object")

    def test_no_other_look_and_no_unstated_look_draws_that_gate(self):
        for look, hand in (("stone", True), ("inlay", True), ("growth", True), ("fence", False)):
            made, side = self.baked(look, hand=hand)
            self.assertNotIn("gated", made["portal"], (look, hand))
            self.assertNotIn("fenced", made["portal"], (look, hand))
            self.assertEqual(side["drawer"], "model:" + SPACE, (look, hand))

    def test_a_fence_look_keeps_its_gate_to_the_leaves_of_a_field_gate(self):
        gate = {"fenced": True, "piece": "house"}
        self.assertTrue(portal_look.fence_gate(gate, "", "field_gate"))
        self.assertTrue(portal_look.fence_gate(gate, "", "palisade_gate"))
        for kept in (({}, "", "field_gate"), (gate, "keep", "field_gate"), (gate, "", "plank")):
            self.assertFalse(portal_look.fence_gate(*kept), kept)


class ThePieceOfAPortal(unittest.TestCase):
    def test_a_look_that_is_no_model_is_its_own_piece(self):
        for look, piece_named in (("window", "window"), ("door", "door"), ("", "none"), ("none", "none")):
            self.assertEqual(portal_look.piece_of({"look": look, "icon": "tower", "front_way": True}), piece_named)

    def test_the_hand_names_the_piece_and_a_hands_cave_is_cut(self):
        self.assertEqual(portal_look.piece_of({"by": "hand", "way_icon": "gate", "icon": "tower"}), "gate")
        self.assertEqual(portal_look.piece_of({"by": "hand", "icon": "tower"}), "tower")
        self.assertEqual(portal_look.piece_of({"by": "hand"}), "hut")
        self.assertEqual(portal_look.piece_of({"by": "hand", "way_icon": "cave"}), "cut")

    def test_the_front_of_a_cave_is_cut_into_the_ground(self):
        self.assertEqual(portal_look.piece_of({"front_way": True, "icon": "cave"}), "cut")

    def test_a_front_way_takes_its_spaces_icon(self):
        self.assertEqual(portal_look.piece_of({"front_way": True, "icon": "tower"}), "tower")
        self.assertEqual(portal_look.piece_of({"front_way": True}), "hut")

    def test_a_way_into_dug_rooms_is_cut_and_into_other_underground_rooms_inset(self):
        self.assertEqual(portal_look.piece_of({"dug": True}), "cut")
        self.assertEqual(portal_look.piece_of({"underground": True, "kind": "mine"}), "cut")
        self.assertEqual(portal_look.piece_of({"underground": True, "kind": "house"}), "inset")

    def test_a_hand_mouth_seats_the_way_unless_it_is_cut(self):
        self.assertEqual(portal_look.piece_of({"hand": "outcrop", "front_way": True, "icon": "house"}), "inset")
        self.assertEqual(portal_look.piece_of({"hand": "outcrop", "dug": True}), "cut")
        self.assertEqual(portal_look.piece_of({"hand": "hole", "front_way": True, "icon": "house"}), "house")

    def test_a_side_way_is_a_waymark_a_forts_gate_or_a_hut(self):
        self.assertEqual(portal_look.piece_of({"way_icon": "waymark"}), "waymark")
        self.assertEqual(portal_look.piece_of({"entrance_model": "fort_gate"}), "gate")
        self.assertEqual(portal_look.piece_of({}), "hut")

    def test_a_way_up_into_a_space_with_no_icon_is_a_stairwell(self):
        self.assertEqual(portal_look.vertical_piece({"look": "model"}), "stairwell")
        self.assertEqual(portal_look.vertical_piece({"look": "model", "by": "hand"}), "stairwell")
        self.assertEqual(portal_look.vertical_piece({"look": "model", "by": "hand", "way_icon": "tower"}), "tower")
        self.assertEqual(portal_look.vertical_piece({"look": "model", "icon": "cave"}), "cut")
        self.assertEqual(portal_look.vertical_piece({"look": "window", "icon": "cave"}), "window")

    def test_a_hand_prop_that_is_a_building_is_the_in_piece_before_any_side_model(self):
        self.assertEqual(portal_look.in_piece_of(["lamp", "hut:old"], ["7 north"]), "hand:hut:old")
        self.assertEqual(portal_look.in_piece_of(["lamp"], ["7 north", "7 east"]), "7 north")
        self.assertEqual(portal_look.in_piece_of([], []), "")


class TheMouthOfACave(unittest.TestCase):
    CAVE = {"cave": True, "front_way": True, "outside_terrain": "FOREST"}

    def test_only_a_caves_front_a_side_cut_or_an_inset_way_has_a_mouth(self):
        self.assertEqual(portal_look.mouth_of({"outside_terrain": "FOREST"}), "")
        self.assertEqual(portal_look.mouth_of({"cave": True, "outside_terrain": "FOREST"}), "")
        for seated in ({"cave": True, "front_way": True}, {"side_cut": True}, {"inset": True}):
            self.assertEqual(portal_look.mouth_of(dict(seated, outside_terrain="FOREST")), "hump", seated)

    def test_no_mouth_stands_under_a_roof_or_in_a_built_or_dug_room(self):
        self.assertEqual(portal_look.mouth_of(dict(self.CAVE, under=True)), "")
        for terrain in ("INDOORS", "CITY", "CAVERN", "TUNNEL"):
            self.assertEqual(portal_look.mouth_of(dict(self.CAVE, outside_terrain=terrain)), "", terrain)

    def test_the_hand_picks_the_mouth(self):
        for picked in portal_look.MOUTH_HAND_VALUES:
            self.assertEqual(portal_look.mouth_of(dict(self.CAVE, hand=picked)), picked)
        self.assertEqual(portal_look.mouth_of(dict(self.CAVE, hand="no such mouth")), "hump")

    def test_an_inset_way_is_a_hump_or_a_bank_by_water(self):
        self.assertEqual(portal_look.mouth_of({"inset": True, "outside_terrain": "WATER", "down": True}), "bank")
        self.assertEqual(portal_look.mouth_of({"inset": True, "outside_terrain": "HILLS", "down": True}), "hump")

    def test_a_way_down_is_a_hole_and_a_way_up_has_no_mouth(self):
        self.assertEqual(portal_look.mouth_of(dict(self.CAVE, down=True, up_down=True)), "hole")
        self.assertEqual(portal_look.mouth_of(dict(self.CAVE, down=True, up_down=True, outside_terrain="SHALLOW")), "")
        self.assertEqual(portal_look.mouth_of(dict(self.CAVE, up_down=True)), "")

    def test_a_confident_reading_sets_the_mouth_before_the_words(self):
        said = dict(self.CAVE, words_out="a cliff", reading={"setting": "hillside", "conf": 0.9})
        self.assertEqual(portal_look.mouth_of(said), "hump")
        self.assertEqual(portal_look.mouth_of(dict(said, reading={"setting": "hillside", "conf": 0.2})), "rock_face")

    def test_by_water_the_mouth_is_a_bank_or_a_rock_face_where_rock_is_named(self):
        self.assertEqual(portal_look.mouth_of(dict(self.CAVE, outside_terrain="RAPIDS", words="reeds")), "bank")
        self.assertEqual(portal_look.mouth_of(dict(self.CAVE, outside_terrain="RAPIDS", words="A waterfall")), "rock_face")

    def test_the_words_name_a_fissure_or_a_cliff_unless_the_reading_says_built(self):
        self.assertEqual(portal_look.mouth_of(dict(self.CAVE, mouth_words="a crack")), "fissure")
        self.assertEqual(portal_look.mouth_of(dict(self.CAVE, words_out="under a cliff")), "rock_face")
        self.assertEqual(portal_look.mouth_of(dict(self.CAVE, words_out="under a cliff", reading={"setting": "built", "conf": 0.9})), "hump")

    def test_rock_in_the_words_the_land_or_a_side_makes_an_outcrop(self):
        for rocky in ({"words_out": "boulders lie here"}, {"outside_terrain": "MOUNTAINS"}, {"beside_terrains": ["FIELD", "MOUNTAINS"]},
                      {"rock_side": True}):
            self.assertEqual(portal_look.mouth_of(dict(self.CAVE, **rocky)), "outcrop", rocky)

    def test_a_natural_mouth_is_a_cave_in_the_open_that_no_word_calls_worked(self):
        self.assertTrue(portal_look.natural_mouth(True, False, "A Dark Cave"))
        self.assertFalse(portal_look.natural_mouth(True, False, "The Old Mine"))
        self.assertFalse(portal_look.natural_mouth(True, True, "A Dark Cave"))
        self.assertFalse(portal_look.natural_mouth(False, False, "A Dark Cave"))

    def test_a_side_of_rock_beside_the_way_out_makes_the_mouths_room_rocky(self):
        step = entered_world(rows={"1": [row(icon="cave", kind="cave")]})
        held = portals.Portals(step)
        with mock.patch.object(portals.accents, "closure", lambda _step, _rid, side: {"kind": "cliff" if side == 1 else "none"}):
            self.assertTrue(held.mouth_facts("1", "east", "2")["rock_side"])
        with mock.patch.object(portals.accents, "closure", lambda _step, _rid, side: {"kind": "cliff" if side == 2 else "none"}):
            self.assertFalse(held.mouth_facts("1", "east", "2")["rock_side"])


class SettlementEvidence(unittest.TestCase):
    def test_generic_layout_icons_reach_the_front_as_settlements(self):
        for site, found, icon, kind in (("village", {"icon": "house", "kind": "inn"}, "village", "village"),
                                        ("fort", {}, "gate", "keep"), ("town", {"icon": "hut"}, "town", "town"),
                                        ("city", {}, "town", "town")):
            with self.subTest(site=site):
                hand = {"display": "instance", "family": "space"}
                record = {"entry": {**found, **hand}, "hand": hand, "found": found, "name": "The Road", "icon_guess": "house"}
                for display in ("", "instance"):
                    layout_placement.take_kind(record, display, site)
                    self.assertEqual((record["icon"], record["kind"], record["icon_rung"]), (icon, kind, "reading"))
                way_in = row()
                way_in["into"].update({key: record[key] for key in ("icon", "icon_by", "kind")})
                step = entered_world(rows={"1": [way_in]})
                with mock.patch.object(portal_look, "installed", return_value=[]):
                    portal = emitted(step)["1:east|2:west"]["portal"]
                self.assertEqual(portal["piece"], portal_look.PIECE_SIDE if icon == "gate" else icon)

    def test_forest_does_not_replace_a_fort_gate(self):
        record = {"entry": {}, "name": "The Ford", "forest_way": True}
        self.assertEqual(layout_placement.take_kind(record, "portal", "fort")["icon"], "gate")

    def test_specific_forms_and_authored_choices_win(self):
        for hand, found, expected in (({"icon": "hut"}, {}, "hut"), ({"family": "village"}, {}, "village"),
                                      ({"model": "chosen"}, {}, "house"), ({"kind": "path"}, {}, "path"),
                                      ({}, {"icon": "tower"}, "tower"), ({}, {"icon": "cave"}, "cave"),
                                      ({}, {"icon": "village"}, "village")):
            with self.subTest(hand=hand, found=found):
                record = {"entry": {**found, **hand}, "hand": hand, "found": found, "name": "The Ford"}
                self.assertEqual(layout_placement.take_kind(record, "", "fort")["icon"], expected)

    def test_only_agreeing_sites_classify_a_whole_space(self):
        rows = {"one": {"type": "village", "sites": [{"type": "village"}, {"type": "inn"}]},
                "two": {"type": "fort", "sites": [{"type": "fort"}]},
                "three": {"type": "town"}, "four": {"type": "village", "sites": [{"type": "house"}]}}
        rows["five"] = {"type": "fort", "sites": [{"type": "fort"}, {}]}
        self.assertEqual(reading_rows.space_types(rows), {"two": "fort", "three": "town"})


class BuildingEvidence(unittest.TestCase):
    def test_house_evidence_matches_the_shared_cases(self):
        with open(os.path.join(ROOT, "tests/fixtures/house_evidence.json"), encoding="utf-8") as handle:
            for row_ in json.load(handle)["rows"]:
                facts = dict(row_, front_way=True, icon="house", kind="house")
                self.assertEqual(portal_look.entrance_model_of(facts), row_["want"], row_)

    def test_read_only_the_site_entered(self):
        reading = {"type": "house", "sites": [{"type": "tent", "ways": ["a"]}, {"type": "mill", "ways": ["b"]}]}
        self.assertEqual(portals.site_type(reading, "a"), "tent")
        self.assertEqual(portals.site_type(reading, "b"), "mill")
        self.assertEqual(portals.site_type(reading, "other"), "")
        del reading["sites"][0]["type"]
        self.assertEqual(portals.site_type(reading, "a"), "")

    def test_hand_and_doubt_exclude_the_instance_guess(self):
        rows = {"one": {"type": "tent", "conf": 0.9}, "two": {"type": "tent", "conf": 0.9, "doubt_on": ["type"]},
                "three": {"type": "mill", "conf": 0.9}, "four": {"type": "mill", "conf": 0.1}}
        with mock.patch.object(reading_rows.paths, "read_json", return_value={"rows": rows}), \
                mock.patch.object(reading_rows.hand_layers, "read", return_value={"spaces": {"one": {}}}):
            self.assertEqual(reading_rows.instance_readings(ROOT), {"three": rows["three"]})

    def test_entrance_reads_the_inside_before_the_site(self):
        for description, want in (("You enter a large smial.", "smial"), ("The table is laid.", "tent")):
            way_in = row()
            way_in["into"].update(icon="house", name="Main Hall")
            step = entered_world(rows={"1": [way_in]}, said={"1": "You enter the old mill.", "2": description})
            step.instance_readings = {SPACE: {"type": "tent"}}
            with mock.patch.object(portal_look, "installed", return_value=[]):
                portal = emitted(step)["1:east|2:west"]["portal"]
            self.assertEqual(portal["entrance_model"], want)

    def test_in_place_reads_description_before_defaulting(self):
        with mock.patch.object(door_models, "pieces_of", return_value=[]) as pool:
            door_models.in_place_model("house", "bree", "A House", "You enter the old mill.", "seed")
        pool.assert_called_once_with("mill")


class TheEntranceModel(unittest.TestCase):
    def of(self, icon, kind="", dark=False, evil=False, region="", name="", told="", own=""):
        return portal_look.entrance_model(icon, kind, dark, evil, region, name, told, own)

    def test_a_cave_a_mine_and_a_barrow_keep_their_own_shape(self):
        for kind in portal_look.OWN_SHAPE_KINDS:
            self.assertEqual(self.of("door", kind, evil=True), "")

    def test_a_chapel_is_a_chapel_whoever_holds_it(self):
        self.assertEqual(self.of("chapel", evil=True), "chapel")

    def test_an_evil_place_has_the_evil_way_in_only_at_a_door_or_a_gate(self):
        self.assertEqual(self.of("gate", evil=True), "evil")
        self.assertEqual(self.of("door", region="mordor"), "evil")
        self.assertEqual(self.of("gate", kind="dark tower"), "evil")
        self.assertEqual(self.of("tower", evil=True), "")
        self.assertEqual(self.of("house", region="angmar"), "")

    def test_the_shire_has_cottages_where_other_lands_have_towers(self):
        self.assertEqual(self.of("tower", region="shire"), "cottage")
        self.assertEqual(self.of("tower"), "tower")
        self.assertEqual(self.of("tower", region="lindon"), "white_tower")
        self.assertEqual(self.of("tower", dark=True), "")

    def test_a_house_is_its_lands_house(self):
        self.assertEqual(self.of("house", region="bree"), "cottage")
        self.assertEqual(self.of("hut", region="dunland"), "dunland_house")
        self.assertEqual(self.of("house", region="rivendell"), "elven_house")
        self.assertEqual(self.of("house", region="shire"), "hobbit_house")
        self.assertEqual(self.of("house"), "cabin")
        self.assertEqual(self.of("house", kind="temple"), "temple")

    def test_an_icon_that_is_no_building_has_no_model(self):
        self.assertEqual(self.of("path"), "")
        self.assertEqual(self.of(""), "")

    def test_only_a_front_way_takes_the_places_own_model(self):
        house = {"icon": "house", "region": "bree"}
        self.assertEqual(portal_look.entrance_model_of(dict(house, front_way=True)), "cottage")
        self.assertEqual(portal_look.entrance_model_of(house), "")

    def test_a_city_draws_no_cottage_of_its_own_shape(self):
        self.assertEqual(portal_look.entrance_model_of({"icon": "house", "region": "bree", "front_way": True, "city": True}), "")

    def test_a_hobbits_house_has_no_entrance_model(self):
        self.assertEqual(portal_look.entrance_model_of({"icon": "house", "region": "bree", "front_way": True, "hobbit_house": True}), "")

    def test_a_dark_keep_and_a_caves_door_come_before_the_words(self):
        self.assertEqual(portal_look.entrance_model_of({"front_way": True, "dark_keep": True, "cave_door": True}), "dark_keep")
        self.assertEqual(portal_look.entrance_model_of({"front_way": True, "cave_door": True}), "cave_door")
        self.assertEqual(portal_look.entrance_model_of({"dark_keep": True, "cave_door": True}), "")

    def test_a_side_way_into_a_keep_by_its_named_door_is_a_forts_gate(self):
        keep = {"icon": "tower", "kind": "keep", "inside_name": "The Fortress Gate"}
        self.assertEqual(portal_look.entrance_model_of(keep), "fort_gate")
        self.assertEqual(portal_look.entrance_model_of(dict(keep, evil=True)), "evil")
        self.assertEqual(portal_look.entrance_model_of(dict(keep, icon="")), "")
        self.assertEqual(portal_look.entrance_model_of(dict(keep, kind="cave")), "")

    def test_a_dark_keep_is_a_dark_tower_with_a_footprint_wide_enough(self):
        tower = {"icon": "dark_tower", "fit": [48.0, 40.0]}
        self.assertTrue(portal_look.dark_keep(tower))
        for lacking in ({"fit": [48.0, 39.0]}, {"icon": "tower"}, {"inside": True}, {"footprint_by": "none"}, {"footprint_by": "inside"}):
            self.assertFalse(portal_look.dark_keep(dict(tower, **lacking)), lacking)
        self.assertFalse(portal_look.dark_keep({"icon": "dark_tower"}))

    def test_a_cave_has_a_door_only_where_an_exit_between_has_one_and_none_is_hidden(self):
        cave = {"kind": "cave", "icon": "cave"}
        shut = world({"1": {"east": door(["2"])}, "2": {"west": way(["1"])}}, PAIR)
        hidden = world({"1": {"east": door(["2"], door_flags=("HIDDEN",))}, "2": {"west": door(["1"])}}, PAIR)
        self.assertTrue(portal_look.cave_door(shut.catalogue, cave, "1", "2"))
        self.assertFalse(portal_look.cave_door(hidden.catalogue, cave, "1", "2"))
        self.assertFalse(portal_look.cave_door(world(OPEN_WAY, PAIR).catalogue, cave, "1", "2"))
        self.assertFalse(portal_look.cave_door(shut.catalogue, {"kind": "mine", "icon": "cave"}, "1", "2"))

    def test_a_seated_mouth_takes_the_caves_door_model_away_unless_the_hand_set_the_icon(self):
        cave = {"front_way": True, "cave_door": True, "cave": True, "icon": "cave", "outside_terrain": "FOREST", "look": "model"}
        with mock.patch.object(portal_look, "installed", lambda look: []):
            self.assertEqual(portal_look.portal_of(cave)["entrance_model"], "")
            self.assertEqual(portal_look.portal_of(dict(cave, hand_icon=True))["entrance_model"], "cave_door")
            self.assertEqual(portal_look.portal_of(dict(cave, outside_terrain="CITY"))["entrance_model"], "cave_door")

    def test_a_way_the_hand_draws_nothing_at_names_no_entrance_model(self):
        cave = {"front_way": True, "cave_door": True, "cave": True, "icon": "cave", "outside_terrain": "FOREST", "hand_icon": True, "look": "none"}
        with mock.patch.object(portal_look, "installed", lambda look: ["piece"] if look else []):
            look = portal_look.portal_of(cave)
        self.assertEqual((look["piece"], look["entrance_model"], look["entrance_piece"]), ("none", "", ""))

    def test_a_place_lower_than_every_piece_takes_the_lowest_and_says_so(self):
        heights = {"low": {"entrance": {"storeys": 2}}, "high": {"entrance": {"storeys": 4}}}
        with mock.patch.object(portal_look, "installed", lambda look: ["high", "low"] if look else []), \
                mock.patch.object(model_pool, "records", lambda: heights):
            said = {"front_way": True, "icon": "tower", "look": "model", "seed": "7"}
            short = portal_look.portal_of(dict(said, storeys=1))
            self.assertEqual((short["entrance_piece"], short["entrance_fallback"]), ("low", "no piece of tower stands 1 storey; the lowest taken"))
            self.assertEqual(portal_look.portal_of(dict(said, storeys=2))["entrance_fallback"], "")
            self.assertEqual(portal_look.portal_of(dict(said, storeys=0))["entrance_fallback"], "")
            self.assertIn(portal_look.portal_of(dict(said, storeys=4))["entrance_piece"], ("low", "high"))


class TheFrontAndTheLeaf(unittest.TestCase):
    def test_place_words_choose_a_front(self):
        cases = (
            ("at the base of a large tree . you see a hollow in the tree, dark and deep.", True, "hollow"),
            ("under the oak . a small hole going down between the roots of the tree.", True, "hollow"),
            ("fox hollow . a green valley with a stream.", True, ""),
            ("a field . a gap in the hedge leads on.", True, "gap"),
            ("a field . you can push through the bushes to the north.", True, "gap"),
            ("the road . a path into the wood goes north, beside a small hut.", True, ""),
            ("a track . a small hut stands here.", True, "hut"),
            ("a track . a small hut stands here.", False, ""),
            ("a track . an old stone tower rises.", True, "tower"),
            ("a track . a quiet cottage by the road.", True, "house"),
            ("a quiet place . the grass is long and green.", True, ""),
        )
        for told, open_inside, expected in cases:
            with self.subTest(told=told, open_inside=open_inside):
                self.assertEqual(portal_look.front_of(told, open_inside), expected)

    def test_a_hollow_tree_or_a_gap_in_a_hedge_is_the_front_whatever_stands_inside(self):
        self.assertEqual(portal_look.front_of("a hollow in the old tree", False), "hollow")
        self.assertEqual(portal_look.front_of("roots and a small hole", False), "hollow")
        self.assertEqual(portal_look.front_of("a gap in the thick hedge", True), "gap")

    def test_a_track_into_the_woods_is_no_front(self):
        self.assertEqual(portal_look.front_of("a path into the dark forest by a tower", True), "")

    def test_a_building_is_the_front_only_of_a_space_that_is_open_inside(self):
        self.assertEqual(portal_look.front_of("a tall tower by the gate", True), "tower")
        self.assertEqual(portal_look.front_of("a tall tower by the gate", False), "")

    def test_only_a_miniature_spaces_own_front_way_looks_for_a_front(self):
        told = {"1": "A tall tower stands here."}
        wanted = entered_world(rows={"1": [row(look="window", display="miniature")]}, said=told)
        self.assertEqual(emitted(wanted)["1:east|2:west"]["portal"]["front"], "tower")
        for lacking in ({"display": ""}, {"icon_by": "hand"}, {"icon_by": "rule"}, {"kind": "path"}, {"has_model": True},
                        {"front": {"room": "2", "to": "1", "dir": "west"}}):
            step = entered_world(rows={"1": [row(look="window", **dict({"display": "miniature"}, **lacking))]}, said=told)
            self.assertEqual(emitted(step)["1:east|2:west"]["portal"]["front"], "", lacking)

    def test_a_way_with_no_door_has_no_leaf(self):
        self.assertEqual(portal_look.portal_leaf(False, "irongate", ""), "")

    def test_a_doors_leaf_is_stone_unless_its_name_or_family_says_other(self):
        self.assertEqual(portal_look.portal_leaf(True, "", ""), "stone")
        self.assertEqual(portal_look.portal_leaf(True, "", "growth"), "roots")
        self.assertEqual(portal_look.portal_leaf(True, "oakdoor", ""), "timber")
        self.assertEqual(portal_look.portal_leaf(True, "irondoor", ""), "iron")
        self.assertEqual(portal_look.portal_leaf(True, "grate", ""), "iron")

    def test_a_door_on_either_face_gives_the_portal_its_leaf(self):
        step = entered_world({"1": {"east": way(["2"])}, "2": {"west": door(["1"], "grate")}})
        self.assertEqual(emitted(step)["1:east|2:west"]["portal"]["leaf"], "iron")
        self.assertEqual(emitted(entered_world())["1:east|2:west"]["portal"]["leaf"], "")

    def test_crawling_down_into_a_place_is_a_ramp(self):
        step = entered_world(said={"1": "You can squeeze down into a dark hole here."})
        self.assertTrue(emitted(step)["1:east|2:west"]["portal"]["ramp"])
        self.assertFalse(emitted(entered_world())["1:east|2:west"]["portal"]["ramp"])


class TheDoorOfAHobbitsHouse(unittest.TestCase):
    COURSE: ClassVar = {"of": "course", "kind": "forest_edge", "mesh": "thicket", "piece": 1.0, "colour": "3f6232", "stones": []}
    KIT: ClassVar = {"of": "kit", "family": "worked", "kit": "", "reach": [0.35, 0.35]}

    def side_row(self, leaf="plank", hidden="", **said):
        way_in = row(**said)
        way_in["into"].update(icon="house")
        step = entered_world({"1": {"east": door(["2"])}, "2": {"west": door(["1"])}}, {"1": [way_in]})
        step.catalogue.rooms["2"]["name"] = "A Snug Hobbit Hole"
        made = emitted(step)["1:east|2:west"]
        made["door"] = dict(made["door"], leaf=leaf)
        if hidden:
            made["discovery"] = {"secret": True, "secret_a": "a" in hidden, "secret_b": "b" in hidden}
        piece(step, "2").update(frame=SPACE, space=SPACE)
        return way_sides.row(step, made)

    def drawer(self, leaf="plank", **said):
        return self.side_row(leaf, **said)["drawer"]

    def test_the_house_at_its_front_carries_the_ways_door(self):
        self.assertEqual(self.drawer(), "model:" + SPACE)

    def test_a_thicket_or_a_field_gate_before_the_house_stays(self):
        for leaf in ("thicket", "field_gate"):
            self.assertEqual(self.drawer(leaf), "way_object", leaf)

    def test_a_way_that_is_not_the_front_keeps_its_leaf(self):
        self.assertEqual(self.drawer(front={"room": "9", "to": "2", "dir": "north"}), "way_object")

    def test_a_hidden_way_into_the_house_is_the_houses_and_keeps_each_faces_cover(self):
        for hidden, wall, cover in (("a", "course:forest_edge", self.COURSE), ("ab", "none", {"of": "leaf", "word": ""}), ("ab", "course:forest_edge", self.COURSE)):
            made = self.side_row(hidden=hidden)
            inner = self.KIT if "b" in hidden else None
            self.assertEqual([made["faces"][f]["covered"] for f in "ab"], ["a" in hidden, "b" in hidden])
            way_records.set_walls({"sides": {"schema": 1, "rows": {made["key"]: made}}}, {made["key"]: {"faces": {
                "a": {"wall": wall, "depth": 1.2, "cover": cover}, "b": {"wall": "kit", "depth": 0.6, "cover": inner}}, "hinge": None}})
            self.assertEqual((made["drawer"], made["faces"]["a"]["cover"], made["faces"]["b"]["cover"]), ("model:" + SPACE, cover, inner), (hidden, wall))

    def test_the_bake_and_the_game_call_the_same_places_a_hobbits_house(self):
        found = []
        for name in ("A Snug Hobbit Hole", "A Stone Hall", "A Small Smial"):
            for region in ("shire", "bree"):
                way_in = row(icon="house")
                way_in["into"].update(icon="house")
                step = entered_world({"1": {"east": door(["2"])}, "2": {"west": door(["1"])}}, {"1": [way_in]})
                step.catalogue.rooms["2"]["name"] = name
                with mock.patch.object(presentation, "region_around", return_value=region), \
                        mock.patch.object(layout_facts.space_nesting, "space_ids", return_value=[SPACE]), \
                        mock.patch.object(layout_facts.space_nesting, "members_of", return_value=["2"]), \
                        mock.patch.object(layout_facts.ml, "space", return_value={}), \
                        mock.patch.object(layout_facts.boundary, "palisaded_space", return_value=False), \
                        mock.patch.object(layout_facts.space_schema, "legend_house", return_value=False):
                    baked = layout_facts.space_facts(SimpleNamespace(w=step, layout=None)).get(SPACE, {})
                    ours = portals.told_of_entered(step, "1", 0)["hobbit_house"]
                self.assertEqual(ours, bool(baked.get("sm") or baked.get("hm")), (name, region))
                found.append(ours)
        self.assertEqual(set(found), {True, False})

    def test_every_house_the_game_may_stand_there_has_a_door_of_its_own(self):
        with open(os.path.join(ROOT, "data/props/hobbit_holes.json"), encoding="utf-8") as handle:
            models = json.load(handle)["models"]
        for name, model in models.items():
            if "retired" not in model:
                self.assertTrue(model_doors.own_leaf(model["path"], "front"), name)


if __name__ == "__main__":
    unittest.main()
