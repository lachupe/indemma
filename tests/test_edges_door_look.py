import gzip
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.room_rules import wall_kits  # noqa: E402
from bake.edges import door_look  # noqa: E402
from tools import readings_exits  # noqa: E402

KIT = {"cause": "building", "family": "worked", "kit": "mannish"}
CAVE = {"cause": "cave", "family": "natural", "kit": ""}


def facts(door=None, **more):
    held = {"flags": [], "names": ["", ""], "called": "", "named": "", "family": "", "look": "", "secret": False, "cover": ""}
    held.update(door or {})
    return dict({"door": held, "side_kind": "none", "kit": {}, "faces": 3}, **more)


def leaf(given):
    return door_look.of(given)["leaf"]


class TheFoundDoorOfATimberFramedStoneWall(unittest.TestCase):
    TIMBERED = ("old_stone", "old_stone_blind", "old_stone_ruined", "tharbad_house", "tharbad_town",
                "fornost_house", "fornost_blind", "fornost_mended", "fornost_ruined")

    def of(self, kit, secret=True, **door):
        return door_look.of(facts(dict({"secret": secret}, **door), side_kind="stone", kit=dict(KIT, kit=kit), built_kit=dict(KIT, kit=kit)))

    def test_once_found_it_wears_the_kits_own_leaf_in_timber(self):
        for kit in self.TIMBERED:
            look = self.of(kit)
            self.assertEqual((look["found_leaf"], look["found_material"]), ("kit", "timber"), kit)

    def test_unfound_it_is_the_same_door_as_the_stone_one_beside_it(self):
        for kit in self.TIMBERED:
            found, look = self.of(kit), self.of(kit, secret=False)
            self.assertEqual((found["leaf"], found["material"], found["cover"], found["walled"]), (look["leaf"], "stone", "", True), kit)
            self.assertEqual((look["found_leaf"], look["found_material"]), ("", ""), kit)

    def test_a_door_named_stone_stays_stone_once_found(self):
        for kit in self.TIMBERED:
            self.assertEqual(self.of(kit, named="stonedoor", called="stonedoor")["found_leaf"], "", kit)

    def test_a_kit_of_stone_leaves_is_left_alone(self):
        for kit in ("dwarven", "dwarven_hewn", "numenorean"):
            self.assertEqual(self.of(kit)["found_leaf"], "", kit)


class TheLidOfAWayUpOrDown(unittest.TestCase):
    def test_a_way_the_door_calls_a_path_has_no_lid_over_it(self):
        for name in ("path", "Path", "hiddenpath", "goat trail", "footpath"):
            for direction in ("up", "down"):
                self.assertEqual(leaf(facts({"called": name, "secret": True}, vertical=direction)), "none", (name, direction))

    def test_a_secret_way_with_no_lid_shows_no_leaf_once_found(self):
        for direction in ("up", "down"):
            look = door_look.of(facts({"called": "path", "secret": True}, vertical=direction))
            self.assertEqual((look["found_leaf"], look["found_material"]), ("", ""), direction)

    def test_any_other_name_keeps_the_plank_lid(self):
        self.assertEqual(leaf(facts({"called": "hatch"}, vertical="up")), "hatch")
        self.assertEqual(leaf(facts({"called": ""}, vertical="down")), "trapdoor")


class TheLeafOfASideDoor(unittest.TestCase):
    def test_with_no_wall_and_nothing_natural_it_is_a_plank_door(self):
        self.assertEqual(leaf(facts()), "plank")

    def test_in_a_kit_wall_the_kit_hangs_its_own_leaf(self):
        look = door_look.of(facts(side_kind="stone", kit=KIT))
        self.assertEqual((look["leaf"], look["kit"], look["walled"]), ("kit", "mannish", True))

    def test_a_kit_whose_leaf_is_a_pair_hangs_a_pair(self):
        pairs = [kit for kit in wall_kits.kits() if (wall_kits.leaf_of(kit) or {}).get("pair")]
        self.assertTrue(pairs)
        for kit in pairs:
            if wall_kits.hangs_leaf(kit):
                self.assertEqual(leaf(facts(side_kind="stone", kit=dict(KIT, kit=kit))), "pair", kit)

    def test_a_kit_that_carries_its_doors_in_its_doorway_hangs_none(self):
        none = [kit for kit in wall_kits.kits() if not wall_kits.hangs_leaf(kit)]
        for kit in none:
            self.assertEqual(leaf(facts(side_kind="stone", kit=dict(KIT, kit=kit))), "none", kit)

    def test_a_hedge_or_fence_side_is_no_kit_wall(self):
        self.assertFalse(door_look.of(facts(side_kind="hedge", kit=KIT))["walled"])

    def test_a_door_of_the_wall_in_a_kit_wall_is_a_slab(self):
        look = door_look.of(facts({"family": "wall", "named": "wall", "called": "wall"}, side_kind="stone", kit=KIT))
        self.assertEqual((look["leaf"], look["material"]), ("slab", "stone"))

    def test_furniture_in_a_kit_wall_is_the_piece_its_name_says(self):
        look = door_look.of(facts({"family": "furniture", "named": "bookcase", "called": "bookcase"}, side_kind="stone", kit=KIT))
        self.assertEqual((look["leaf"], look["piece"]), ("furniture", "shelf"))

    def test_a_hanging_carries_its_doors_model_in_a_kit_wall_and_out_of_one(self):
        door = {"family": "cloth", "look": "cloth", "named": "curtain", "called": "curtain"}
        for where in ({"side_kind": "stone", "kit": KIT}, {}):
            look = door_look.of(facts(door, model="res://assets/x.glb", **where))
            self.assertEqual((look["leaf"], look["model"]), ("cloth", "res://assets/x.glb"), where)

    def test_furniture_with_no_known_word_is_a_crate(self):
        self.assertEqual(door_look.furniture_of("thing")["piece"], "crate")

    def test_a_name_of_loose_or_piled_rock_is_a_heap(self):
        for named in ("looserocks", "looserock", "loosestone", "rockpile", "stonepile", "pebbles", "crumbledrock", "rockfall", "scree", "rubble"):
            self.assertEqual(leaf(facts({"look": "rock", "family": "rock", "named": named, "names": [named, ""]}, side_kind="rock")), "heap", named)
        for named in ("rock", "boulder", "crack", "rockface", "hugeboulder"):
            self.assertEqual(leaf(facts({"look": "rock", "family": "rock", "named": named, "names": [named, ""]}, side_kind="rock")), "boulder", named)

    def test_rock_out_of_doors_is_a_boulder_and_a_heap_by_its_name(self):
        self.assertEqual(leaf(facts({"look": "rock", "family": "rock", "named": "boulder"}, side_kind="rock")), "boulder")
        self.assertEqual(leaf(facts({"look": "rock", "family": "rock", "named": "rocks", "names": ["rocks", ""]}, side_kind="rock")), "heap")

    def test_growth_is_a_thicket_unless_named_for_branches(self):
        self.assertEqual(leaf(facts({"look": "growth", "growth": {"style": "thicket"}})), "thicket")
        self.assertEqual(leaf(facts({"look": "growth", "growth": {"style": "branches"}})), "branches")

    def test_a_fence_door_in_a_fence_side_is_a_field_gate_and_a_palisade_gate_at_a_town(self):
        self.assertEqual(leaf(facts({"look": "fence"}, side_kind="fence")), "field_gate")
        self.assertEqual(leaf(facts({"look": "fence"}, side_kind="fence", palisade=1)), "palisade_gate")

    def test_a_gems_palisade_turns_the_gate_of_the_inner_fence_alone(self):
        door = {"named": "", "called": ""}
        self.assertEqual(leaf(facts(door, side_kind="fence", inside_fence=True, gem_palisade=True)), "palisade_gate")
        self.assertEqual(leaf(facts(door, side_kind="fence", inside_fence=True)), "field_gate")
        stone = facts({"named": "gate", "called": "gate"}, side_kind="stone")
        self.assertEqual(leaf(dict(stone, gem_palisade=True)), leaf(stone))

    def test_a_way_through_a_palisade_is_the_palisade_gate_whatever_its_face_draws_of_the_side(self):
        named = [({"named": "gate"}, kind) for kind in ("none", "fence", "hedge", "stone")]
        for door, kind in named + [({"look": "fence"}, kind) for kind in ("none", "fence")]:
            with self.subTest(kind=kind, door=door):
                look = door_look.of(facts(door, side_kind=kind, palisade=1))
                self.assertEqual((look["leaf"], look["material"]), ("palisade_gate", "timber"))
        self.assertEqual(leaf(facts({"named": "irongate", "called": "irongate"}, palisade=1)), "iron_gate")
        self.assertEqual(leaf(facts({"named": "gate"}, side_kind="stone", kit=KIT, palisade=0)), "kit")

    def test_a_hidden_gate_of_a_fence_or_a_palisade_stays_itself_once_found(self):
        for palisade, shut in ((0, "field_gate"), (1, "palisade_gate"), (3, "palisade_gate")):
            with self.subTest(palisade=palisade):
                look = door_look.of(facts({"look": "fence", "secret": True}, side_kind="fence", palisade=palisade))
                self.assertEqual((look["leaf"], look["found_leaf"], look["found_material"], look["secret"]), (shut, "", "", True))

    def test_a_name_of_bars_is_an_iron_gate_of_iron_wherever_it_stands(self):
        for kind, kit in (("none", {}), ("stone", KIT), ("hedge", {})):
            look = door_look.of(facts({"named": "irongate", "called": "irongate"}, side_kind=kind, kit=kit))
            self.assertEqual((look["leaf"], look["material"], look["read"]), ("iron_gate", "iron", "iron_gate"))

    def test_a_portcullis_is_a_portcullis(self):
        self.assertEqual(leaf(facts({"named": "portcullis"})), "portcullis")

    def test_a_gate_is_a_field_gate_in_the_country_and_a_timber_gate_in_stone(self):
        self.assertEqual(leaf(facts({"named": "gate"}, side_kind="hedge")), "field_gate")
        self.assertEqual(leaf(facts({"named": "gate"}, side_kind="stone")), "timber_gate")

    def test_a_reading_of_the_exit_gives_the_family_where_the_name_says_nothing(self):
        look = door_look.of(facts(reading={"kind": "curtain", "look": "", "material": ""}))
        self.assertEqual((look["read"], look["leaf"]), ("curtain", "cloth"))

    def test_a_name_that_says_what_the_door_is_made_of_beats_the_reading(self):
        self.assertEqual(door_look.read_of(facts({"named": "oakdoor"}, reading={"kind": "curtain"})), {})

    def test_a_gate_read_with_bars_is_an_iron_gate(self):
        self.assertEqual(door_look.read_of(facts(reading={"kind": "gate", "look": "barred", "material": ""}))["family"], "iron_gate")

    def test_a_hedge_gate_into_a_village_hangs_on_its_inner_side(self):
        from bake.room_rules.side_records.city_way import fenced_inside, into_city
        edge = {"a": "inside", "b": "outside", "portal": {"piece": "village", "face": "b"},
                "closure_a": {"kind": "hedge"}, "closure_b": {"kind": "none"}}
        self.assertTrue(into_city(edge))
        self.assertEqual(fenced_inside(edge), "a")
        look = door_look.of(facts({"secret": True, "flags": ["HIDDEN"]}, side_kind="hedge",
                                  inside_fence=True, hedge_gate=True, seen_gate=True))
        self.assertEqual((look["leaf"], look["material"]), ("field_gate", "timber"))
        self.assertTrue(look["described"])
        self.assertTrue(look["hidden"])
        self.assertEqual(leaf(facts({"secret": True}, city_gate=True)), "none")
        for kind in ("rock", "stone", "none"):
            self.assertEqual(fenced_inside(dict(edge, closure_a={"kind": kind})), "")
        self.assertEqual(fenced_inside(dict(edge, closure_a={"kind": "fence"})), "a")

    def test_a_way_into_a_town_drawn_as_its_model_hangs_no_leaf_and_no_cover(self):
        look = door_look.of(facts({"named": "gate", "cover": "rocks", "secret": True}, side_kind="stone", kit=KIT, city_gate=True))
        self.assertEqual((look["leaf"], look["material"], look["cover"], look["found_leaf"]), ("none", "", "", ""))

    def test_a_gate_of_the_towns_own_ring_hangs_its_leaves_whatever_the_wall_and_stays_itself_once_found(self):
        for side in ({"side_kind": "stone", "kit": KIT}, {"side_kind": "fence"}, {"side_kind": "rock"}):
            look = door_look.of(facts({"named": "gate", "secret": True}, own_gate=True, **side))
            self.assertEqual((look["leaf"], look["material"], look["found_leaf"]), ("timber_gate", "timber", ""))
        self.assertEqual(leaf(facts({"named": "gate"}, own_gate=True, hand_open=True)), "none")

    def test_a_hand_stated_plank_wins_over_the_kit(self):
        self.assertEqual(leaf(facts({"leaf_said": "plank"}, side_kind="stone", kit=KIT)), "plank")

    def test_a_hidden_door_whose_side_a_hand_opens_hangs_nothing(self):
        self.assertEqual(leaf(facts({"secret": True}, side_kind="rock", kit=CAVE, stated_open=True)), "none")

    def test_a_vast_places_boulder_door_is_a_plug_in_its_rock(self):
        door = {"look": "rock", "family": "rock", "named": "boulder"}
        self.assertEqual(leaf(facts(door, side_kind="rock", kit=CAVE, plug=True)), "plug")
        self.assertEqual(leaf(facts(door, side_kind="rock", kit=CAVE)), "boulder")

    def test_a_rock_door_named_for_the_wall_is_a_slab_of_it(self):
        door = {"look": "rock", "family": "rock", "named": "wall"}
        self.assertEqual(leaf(facts(door, side_kind="rock", kit=dict(CAVE, kit="orcish"), plug=True)), "slab")

    def test_a_hands_rock_look_goes_before_the_growth_a_word_names_and_stays_itself_once_found(self):
        door = {"family": "growth", "named": "bushes", "called": "bushes", "secret": True}
        held = door_look.of(facts(dict(door, look="rockdoor"), side_kind="stone", kit=KIT))
        self.assertEqual(held["leaf"], "rockdoor")
        self.assertNotEqual(held["found_leaf"], "branches")
        drawn = door_look.of(facts(dict(door, look="inlay"), side_kind="stone", kit=KIT))
        self.assertEqual((drawn["leaf"], drawn["found_leaf"]), ("inlay", "branches"))


class TheMaterial(unittest.TestCase):
    def test_a_name_of_stone_says_which_stone(self):
        for name, stone in (("marbledoor", "marble"), ("granitedoor", "granite"), ("stonedoor", "stone")):
            made = door_look.of(facts({"named": name, "called": name}, side_kind="stone", kit=KIT))["material"]
            self.assertEqual(made, stone, name)

    def test_a_leaf_of_growth_rock_or_cloth_is_made_of_it(self):
        self.assertEqual(door_look.of(facts({"look": "growth"}))["material"], "growth")
        self.assertEqual(door_look.of(facts({"look": "rock"}))["material"], "rock")
        self.assertEqual(door_look.of(facts({"look": "cloth"}))["material"], "cloth")

    def test_a_plain_built_leaf_is_timber(self):
        self.assertEqual(door_look.of(facts())["material"], "timber")

    def test_a_kit_leaf_in_natural_rock_is_rock(self):
        self.assertEqual(door_look.of(facts(side_kind="rock", kit=dict(CAVE, kit="orcish")))["material"], "rock")


class WhatASecretShows(unittest.TestCase):
    def test_a_door_that_is_no_secret_has_nothing_to_find(self):
        look = door_look.of(facts())
        self.assertEqual((look["found_leaf"], look["found_material"], look["described"]), ("", "", False))

    def test_a_secret_in_growth_is_found_as_cut_branches(self):
        look = door_look.of(facts({"secret": True, "family": "growth", "look": "growth", "growth": {"style": "thicket"}}))
        self.assertEqual((look["found_leaf"], look["found_material"]), ("branches", "growth"))

    def test_a_secret_behind_a_rock_cover_is_found_as_a_boulder(self):
        look = door_look.of(facts({"secret": True, "cover": "rocks"}, side_kind="rock"))
        self.assertEqual((look["leaf"], look["found_leaf"], look["cover"]), ("plank", "boulder", "rocks"))

    def test_a_secret_whose_leaf_is_the_banks_rock_stays_itself_once_found(self):
        for named, shut in (("", "boulder"), ("looserocks", "heap"), ("rockslide", "heap")):
            look = door_look.of(facts({"secret": True, "family": "rock", "look": "rock", "cover": "rocks", "named": named,
                                       "names": [named, ""]}, side_kind="rock"))
            self.assertEqual((look["leaf"], look["found_leaf"], look["cover"]), (shut, "", "rocks"), named)

    def test_a_secret_in_a_built_wall_shows_its_own_leaf(self):
        self.assertEqual(door_look.of(facts({"secret": True}, side_kind="stone", kit=KIT, built_kit=KIT))["found_leaf"], "")

    def test_a_wall_slab_named_for_wood_is_a_board_once_found(self):
        for named, found in (("board", ("board", "timber")), ("looseplank", ("board", "timber")), ("panel", ("", ""))):
            look = door_look.of(facts({"secret": True, "family": "wall", "named": named, "names": [named, ""]},
                                      side_kind="stone", kit=KIT, built_kit=KIT))
            self.assertEqual((look["leaf"], look["found_leaf"], look["found_material"]), ("slab",) + found, named)

    def shown_from_one_side(self, kit="fornost_blind", flags=(), words=(), culture="numenorean", **door):
        wall = dict(KIT, kit=kit)
        return door_look.of(facts(dict({"secret": True}, **door), side_kind="stone", kit=wall, built_kit=wall,
                                  culture=culture, words=list(words), entry={"shown_face": 2, "flags_both": list(flags)}))

    def test_a_door_one_room_knows_is_a_plank_door_once_found(self):
        for named in ("", "door", "barndoor"):
            look = self.shown_from_one_side(named=named)
            self.assertEqual((look["leaf"], look["found_leaf"], look["found_material"]), ("slab", "board", "timber"), named)

    def test_before_it_is_found_it_is_the_walls_own_stone(self):
        look = self.shown_from_one_side()
        self.assertEqual((look["leaf"], look["material"], look["cover"], look["described"]), ("slab", "stone", "", False))

    def test_a_piece_of_the_wall_stays_one_once_found(self):
        for door in ({"named": "panel", "family": "wall"}, {"named": "stonewall", "family": "rock", "look": "rock"}, {"named": "stonedoor"}):
            self.assertEqual(self.shown_from_one_side(**door)["found_leaf"], "", door)
        self.assertEqual(self.shown_from_one_side(flags=("NO_BLOCK", "NO_BREAK", "NO_PICK"))["found_leaf"], "")

    def said(self, look, material):
        return {"kind": "door", "look": look, "material": material, "said": "stated"}

    def test_a_wooden_door_a_room_calls_carved_hangs_the_carved_leaf(self):
        carved = door_look.door_rules.carved_model("wood", "mannish")
        self.assertTrue(carved)
        for told in (self.said("large, with detailed Carvings", "oak"), self.said("a carved door", "wood")):
            hidden = self.shown_from_one_side(words=[self.said("", ""), told])
            self.assertEqual((hidden["leaf"], hidden["found_leaf"], hidden["carving"]), ("slab", "board", carved), told)
            shown = door_look.of(facts({"named": "door"}, culture="mannish", words=[told, self.said("", "")]))
            self.assertEqual((shown["leaf"], shown["carving"]), ("plank", carved), told)

    def test_no_other_door_hangs_the_carved_leaf(self):
        for told in (self.said("large", "oak"), self.said("a carved door", "stone"), self.said("a carved door", ""), self.said("carved into the wall", "wood")):
            self.assertNotIn("carving", self.shown_from_one_side(words=[told]), told)
        carvings = self.said("with carvings", "oak")
        self.assertNotIn("carving", self.shown_from_one_side(named="stonedoor", words=[carvings]))
        self.assertNotIn("carving", self.shown_from_one_side(words=[carvings, self.said("covered in runes", "")]))

    def test_only_men_hang_the_carved_leaf_of_men(self):
        told = [self.said("carved wood", "wood")]
        for culture, hung in (("mannish", True), ("numenorean", True), ("elven", False), ("silvan", False), ("dwarven", False), ("", False)):
            shown = door_look.of(facts({"named": "door"}, culture=culture, words=told))
            self.assertEqual((shown["leaf"], shown["material"], "carving" in shown), ("plank", "timber", hung), culture)

    def test_a_door_read_as_metal_or_stone_never_turns_to_timber_nor_one_of_wood_to_either(self):
        disguise = self.said("stone, matching the wall", "stone")
        hall = dict(KIT, kit="fornost_blind")
        for rows, timber in (([{}, self.said("crypt door", "stone")], False),
                             ([self.said("crypt door", "stone"), {}], False),
                             ([disguise, self.said("thick wooden front door", "wood")], True),
                             ([self.said("thick wooden front door", "wood"), disguise], True),
                             ([self.said("", ""), self.said("stone wall of the tower", "stone")], True),
                             ([self.said("iron-bound", "wood and iron"), {}], True),
                             ([], True)):
            both = door_look.of(facts({"secret": True}, side_kind="stone", kit=hall, built_kit=hall, words=rows))
            self.assertEqual((both["found_leaf"], both["found_material"]), ("kit", "timber") if timber else ("", ""), rows)
            one = self.shown_from_one_side(words=rows)
            self.assertEqual((one["found_leaf"], one["found_material"]), ("board", "timber") if timber else ("", ""), rows)

    METALS = (("tarnished", "bronze", "bronze"), ("", "brass", "bronze"), ("tall silver", "silver", "silver"), ("silvery metal", "metal", "silver"),
              ("", "mithril", "silver"), ("rusty", "iron", "iron"), ("cell door", "steel", "iron"), ("massive", "metal", "iron"))

    def in_a_wall(self, kit, rows, **door):
        wall = dict(KIT, kit=kit)
        return door_look.of(facts(dict({"secret": True}, **door), side_kind="stone", kit=wall, built_kit=wall, words=rows))

    def test_a_door_read_as_metal_is_a_plated_leaf_of_that_metal_once_found(self):
        plated = door_look.door_rules.carved_model("metal", "")
        self.assertTrue(plated)
        self.assertEqual(plated, door_look.door_rules.carved_model("metal", "dwarven"))
        disguise = self.said("stone, matching the wall", "stone")
        for told, stuff, metal in self.METALS:
            row = self.said(told, stuff)
            for rows in ([row, {}], [{}, row], [row, disguise], [disguise, row]):
                for kit in ("old_stone_blind", "fornost_blind", "dwarven_hewn"):
                    look = self.in_a_wall(kit, rows)
                    self.assertEqual((look["found_leaf"], look["found_material"], look["carving"]), ("board", metal, plated), (kit, rows))
                one = self.shown_from_one_side(words=rows)
                self.assertEqual((one["leaf"], one["found_leaf"], one["found_material"], one["carving"]), ("slab", "board", metal, plated), rows)

    def test_a_plank_door_read_as_metal_is_plated_once_found(self):
        look = door_look.of(facts({"secret": True, "named": "door"}, words=[self.said("silvery metal", "metal")]))
        self.assertEqual((look["leaf"], look["material"], look["found_leaf"], look["found_material"]), ("plank", "timber", "board", "silver"))

    def test_a_metal_door_is_the_same_as_any_other_before_it_is_found(self):
        iron, unsaid = [self.said("heavy", "iron")], [self.said("heavy", "")]
        for kit in ("old_stone_blind", "fornost_blind", "dwarven_hewn", "bree_stone_blind"):
            for metal, plain in ((self.in_a_wall(kit, iron), self.in_a_wall(kit, unsaid)),
                                 (self.shown_from_one_side(kit=kit, words=iron), self.shown_from_one_side(kit=kit, words=unsaid))):
                for key in ("leaf", "material", "cover", "described", "walled"):
                    self.assertEqual(metal[key], plain[key], (kit, key))

    def test_metal_in_the_words_plates_no_door_of_stone_or_wood(self):
        for rows, named in (([self.said("bronze inlay", "metal inlay on stone")], ""), ([self.said("iron-bound", "wood and iron")], ""),
                            ([self.said("", "iron"), self.said("", "oak")], ""), ([self.said("bronze runes", "bronze")], ""),
                            ([self.said("heavy", "iron")], "stonedoor"), ([self.said("silver letters", "stone")], "")):
            look = self.in_a_wall("old_stone_blind", rows, named=named)
            self.assertNotIn(look["found_material"], door_look.METAL_LEAVES, (rows, named))

    def test_a_door_read_as_bars_or_a_cage_is_no_closed_plate(self):
        for look_read in ("cage bars", "iron grate", "a grille"):
            for rows in ([self.said(look_read, "metal"), self.said("sturdy lock", "metal")], [self.said("sturdy lock", "metal"), self.said(look_read, "metal")]):
                look = self.in_a_wall("old_stone_blind", rows)
                self.assertEqual((look["found_leaf"], look.get("carving", "")), ("", ""), rows)
        self.assertEqual(self.in_a_wall("old_stone_blind", [self.said("barred in war", "iron")])["found_material"], "iron")

    def test_a_piece_of_the_wall_read_as_metal_stays_a_piece_of_the_wall(self):
        look = self.in_a_wall("old_stone_blind", [self.said("panel", "steel")], family="wall", named="panel", names=["panel", ""])
        self.assertEqual((look["leaf"], look["found_leaf"]), ("slab", ""))

    def test_a_door_whose_kit_hangs_a_metal_leaf_of_its_own_keeps_it(self):
        iron = [self.said("heavy", "iron")]
        self.assertTrue((door_look.wall_kits.leaf_of("dwarven_hewn", "gorydoor") or {}).get("metal"))
        self.assertEqual(self.in_a_wall("dwarven_hewn", iron, named="gorydoor")["found_leaf"], "")
        self.assertFalse((door_look.wall_kits.leaf_of("dwarven_hewn", "") or {}).get("metal"))
        self.assertFalse((door_look.wall_kits.leaf_of("dwarven_hewn", "stonedoor") or {}).get("metal"))

    def test_carvings_change_nothing_before_the_door_is_found(self):
        plain = self.shown_from_one_side(words=[self.said("large", "oak")])
        carved = self.shown_from_one_side(words=[self.said("large, with carvings", "oak")])
        for key in ("leaf", "material", "cover", "described"):
            self.assertEqual(carved[key], plain[key], key)

    def test_a_door_of_runes_stays_the_stone_they_are_cut_in(self):
        runes = {"kind": "door", "look": "A remarkable portal covered in unusual Runes and glyphs", "material": "", "said": "stated"}
        plain = dict(runes, look="A remarkable portal")
        timbered = dict(KIT, kit="tharbad_house")
        for kit in (dict(KIT, kit="fornost_blind"), timbered):
            for named, rows, timber in (("runedoor", [], False), ("door", [{}, runes], False), ("door", [runes, {}], False), ("door", [plain, {}], True)):
                look = door_look.of(facts({"secret": True, "named": named}, side_kind="stone", kit=kit, built_kit=kit, words=rows,
                                          entry={"shown_face": 2}))
                self.assertEqual(look["found_material"] == "timber", timber, (kit["kit"], named, rows))

    def test_a_kit_of_stone_leaves_gets_no_plank_door_from_one_side(self):
        self.assertEqual(self.shown_from_one_side(kit="dwarven")["found_leaf"], "")

    def test_a_secret_hung_on_the_open_face_of_a_built_wall_shows_its_own_leaf(self):
        self.assertEqual(door_look.of(facts({"secret": True}, side_kind="none", built_kit=KIT))["found_leaf"], "")

    def test_a_secret_with_nothing_said_is_the_rocks_own_face(self):
        self.assertEqual(door_look.of(facts({"secret": True}, side_kind="rock"))["found_leaf"], "rock")

    def test_a_hidden_lid_is_rock_only_in_a_floor_of_rock(self):
        for way, lid in (("up", "hatch"), ("down", "trapdoor")):
            look = door_look.of(facts({"secret": True}, vertical=way))
            self.assertEqual((look["leaf"], look["material"], look["found_leaf"]), (lid, "timber", ""))
            self.assertEqual(door_look.of(facts({"secret": True}, vertical=way, in_rock=True))["found_leaf"], "rock")

    def test_a_secret_the_words_state_as_a_door_is_described_openly(self):
        look = door_look.of(facts({"secret": True}, words=[{"kind": "door", "said": "stated", "look": ""}, {}]))
        self.assertTrue(look["described"])
        self.assertFalse(door_look.of(facts({"secret": True}, words=[{"kind": "door", "said": "context"}, {}]))["described"])

    def test_a_hand_can_say_a_gate_is_in_plain_sight(self):
        self.assertTrue(door_look.of(facts({"secret": True}, seen_gate=True))["described"])

    def test_the_hidden_flag_is_read_from_the_doors_flags(self):
        self.assertTrue(door_look.of(facts({"flags": ["HIDDEN"]}))["hidden"])
        self.assertFalse(door_look.of(facts())["hidden"])


def told(kind, look="", said="stated", far=None, **door):
    own = {"kind": kind, "look": look, "material": "", "said": said}
    return door_look.of(facts(dict({"secret": True}, **door), words=[own, far or {}]))


class AnOpeningTheRoomsOwnWordsName(unittest.TestCase):
    def shown(self, look):
        return look["described"], look["leaf"], look["found_leaf"], look["secret"]

    def test_a_doorway_shows_open_with_no_leaf(self):
        self.assertEqual(self.shown(told("doorway")), (True, "none", "", True))

    def test_a_curtain_shows_as_a_hanging(self):
        self.assertEqual(self.shown(told("curtain")), (True, "cloth", "", True))

    def test_a_flap_shows_as_a_hanging(self):
        self.assertEqual(self.shown(told("doorway", "large hide flap")), (True, "cloth", "", True))

    def test_a_drapery_shows_as_a_hanging(self):
        self.assertEqual(self.shown(told("doorway", "rough drapery of hides")), (True, "cloth", "", True))

    def test_a_doorway_barely_made_out_stays_covered_where_a_stated_one_shows(self):
        self.assertEqual([told("doorway", said=said)["described"] for said in ("stated", "context")], [True, False])
        self.assertEqual(told("doorway", said="context")["leaf"], "plank")

    def test_a_door_stated_from_the_other_room_keeps_its_leaf(self):
        far = {"kind": "door", "said": "stated"}
        self.assertEqual(self.shown(told("doorway", far=far))[:2], (True, "plank"))

    def test_a_plain_door_on_the_far_face_keeps_its_leaf_and_the_hidden_face_shows_it(self):
        for kind in door_look.NAMED_OPENINGS:
            words_ = [{"kind": kind, "look": "", "material": "", "said": "stated"}, {}]
            self.assertEqual(self.shown(door_look.of(facts({"secret": True}, words=words_, far_door=True)))[:2], (True, "plank"), kind)

    def test_a_named_door_is_not_opened_by_a_doorway(self):
        look = told("doorway", named="panel", called="panel")
        self.assertEqual((look["described"], look["leaf"]), (False, "plank"))

    def test_a_way_that_is_no_secret_keeps_its_leaf(self):
        self.assertEqual(leaf(facts(words=[{"kind": "doorway", "said": "stated"}, {}])), "plank")


class TheTableOfRead(unittest.TestCase):
    def test_a_doorway_the_reading_states_reaches_the_table(self):
        with tempfile.TemporaryDirectory() as folder:
            with gzip.open(os.path.join(folder, "made.jsonl.gz"), "wt", encoding="utf-8") as handle:
                handle.write(json.dumps({"key": "k", "exits": {"south": {"kind": ["doorway", "stated", "an open doorway"]}}}) + "\n")
            self.assertEqual(readings_exits.rows(folder, set())[0], {"k": {"south": ["doorway", "", "", "stated"]}})

    def test_an_exit_without_a_door_flag_is_a_door_only_when_the_words_name_one(self):
        cases = (("an oaken door", "door"), ("Two double doors allow", "door"), ("in to the brokendoor", "door"), ("coarse gate", "door"),
                 ("near:Small Pub", "door"), ("an open doorway", "door"), ("you step outdoors", "door"), ("the black gap", "gate"),
                 ("exit:north", "trapdoor"))
        with tempfile.TemporaryDirectory() as folder:
            with gzip.open(os.path.join(folder, "made.jsonl.gz"), "wt", encoding="utf-8") as handle:
                for number, (quote, kind) in enumerate(cases):
                    handle.write(json.dumps({"key": str(number), "exits": {"south": {"kind": [kind, "context", quote]}}}) + "\n")
            bare = readings_exits.rows(folder, set())[0]
            self.assertEqual(sorted(bare), ["0", "1", "2", "7", "8"])
            every = {(str(number), "south") for number in range(len(cases))}
            self.assertEqual(len(readings_exits.rows(folder, every)[0]), len(cases))


class Lids(unittest.TestCase):
    def lid(self, direction, **door):
        return door_look.of(facts(door, vertical=direction))

    def test_a_plain_lid_is_a_hatch_overhead_and_a_trapdoor_underfoot(self):
        self.assertEqual((self.lid("up")["leaf"], self.lid("down")["leaf"]), ("hatch", "trapdoor"))

    def test_growth_rock_and_cloth_close_the_hole_with_themselves(self):
        self.assertEqual(self.lid("down", family="growth")["leaf"], "growth")
        self.assertEqual(self.lid("down", family="rock")["leaf"], "boulder")
        self.assertEqual(self.lid("down", family="cloth", called="rug")["leaf"], "carpet")

    def test_a_way_under_a_coffin_or_an_altar_is_that(self):
        self.assertEqual(self.lid("down", family="furniture", called="coffin")["leaf"], "coffin")
        self.assertEqual(self.lid("down", family="furniture", called="altar")["leaf"], "altar")

    def test_a_grate_over_a_way_is_iron(self):
        self.assertEqual(self.lid("down", called="grate")["material"], "iron")

    def test_a_way_named_only_a_passage_is_not_a_lid_of_rock(self):
        self.assertEqual(door_look.vertical_family("passage", ["passage", ""]), "")

    def test_a_rock_name_gives_way_to_a_trapdoor_named_from_the_other_end(self):
        self.assertEqual(door_look.vertical_family("boulder", ["boulder", "trapdoor"]), "")
        self.assertEqual(door_look.vertical_family("boulder", ["boulder", ""]), "rock")


class TheDoorWordNamesItsLeaf(unittest.TestCase):
    """MAPEDIT.1391/1410: a door whose word names a thing of nature is that thing, never a built board or slab, whatever wall it stands in."""

    def named(self, name, secret=False, **more):
        from bake.room_rules.side_records import boundary
        return door_look.of(facts({"named": name, "called": name, "family": boundary.door_family(name), "secret": secret}, **more))

    def test_natural_words_never_end_on_a_built_leaf_in_any_wall(self):
        for wall in ({"side_kind": "stone", "kit": KIT}, {"side_kind": "rock", "kit": CAVE}, {"side_kind": "rock", "kit": dict(CAVE, kit="cut_rock")},
                     {"side_kind": "none", "kit": {}}):
            for name in ("rootdoor", "roots", "bushes", "brush", "stickywebs", "tapestry", "boulder", "crack", "rubble"):
                for secret in (False, True):
                    got = self.named(name, secret, **wall)["leaf"]
                    self.assertNotIn(got, door_look.BUILT_LEAVES, "%s in %s secret=%s: %s" % (name, wall, secret, got))

    def test_each_natural_class_has_its_own_leaf(self):
        dressed = {"side_kind": "stone", "kit": KIT}
        self.assertEqual(self.named("rootdoor", **dressed)["leaf"], "thicket")
        self.assertEqual(self.named("stickywebs", **dressed)["leaf"], "cloth")
        self.assertEqual(self.named("stickywebs", **dressed)["cloth"], "web")
        self.assertEqual(self.named("boulder", **dressed)["leaf"], "boulder")
        self.assertEqual(self.named("rubble", **dressed)["leaf"], "heap")
        self.assertEqual(self.named("mossyrocks", **dressed)["leaf"], "heap", "the growth over a thing: the thing")

    def test_a_stair_of_stone_is_closed_by_a_stone_leaf_and_no_boulder(self):
        cut_rock = dict(CAVE, kit="cut_rock")
        for secret in (False, True):
            beside = self.named("stonestair", secret, side_kind="rock", kit=cut_rock, built_kit=cut_rock)
            self.assertEqual((beside["leaf"], beside["material"], beside["found_leaf"]), ("kit", "stone", ""), secret)

    def test_a_wall_word_or_a_growth_over_a_built_thing_keeps_the_wall_s_door(self):
        dressed = {"side_kind": "stone", "kit": KIT}
        for name in ("stonewall", "mossydoor", "panel"):
            self.assertIn(self.named(name, **dressed)["leaf"], door_look.BUILT_LEAVES, name)

    def test_a_bare_rack_is_no_shelf_and_a_stores_rack_is(self):
        from bake.room_rules.side_records import boundary
        self.assertEqual(boundary.door_family("rack"), "")
        for wall in ({"side_kind": "rock", "kit": CAVE}, {"side_kind": "stone", "kit": KIT}):
            got = self.named("rack", True, **wall)
            self.assertNotEqual(got["leaf"], "furniture", wall)
            self.assertNotIn("piece", got, wall)
        for name in ("weaponrack", "winerack"):
            self.assertEqual(self.named(name, True, side_kind="stone", kit=KIT)["piece"], "shelf", name)

    def test_a_found_web_or_bookcase_stays_itself(self):
        self.assertEqual(self.named("stickywebs", True, side_kind="rock", kit=CAVE)["found_leaf"], "")
        self.assertEqual(self.named("bookcase", True, side_kind="stone", kit=KIT)["found_leaf"], "")


if __name__ == "__main__":
    unittest.main()
