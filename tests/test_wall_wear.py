import json
import os
import sys
import types
import unittest
from typing import ClassVar
from unittest import mock

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.room_rules import wall_kits  # noqa: E402
from bake.room_rules.room_facts import look, reads, wear  # noqa: E402
from bake.room_rules.room_facts.layout import WORLD  # noqa: E402


class Catalogue:
    def __init__(self, terrains, words):
        self.said = {"terrain": terrains, "description": words}
        self.rooms = dict.fromkeys(terrains)

    def name(self, rid):
        return ""

    def exits_of(self, rid):
        return ()

    def field(self, rid, name, fallback):
        return self.said.get(name, {}).get(rid, fallback)

    def targets(self, rid, direction):
        return []


class Sky:
    def __init__(self, skies):
        self.skies = skies

    def look_sky(self, rid):
        return self.skies.get(rid, "open")


class People:
    def __init__(self, culture=""):
        self.culture = culture

    def kit_culture(self, rid):
        return self.culture


class Layout:
    def __init__(self, houses, spaces):
        self.houses, self.spaces, self.around = houses, spaces, {}

    def house(self, rid):
        for rooms in self.houses:
            if rid in rooms:
                return list(rooms)
        return []

    def space_of(self, rid):
        for space, rooms in self.spaces.items():
            if rid in rooms:
                return space
        return WORLD

    def space_rooms(self, space):
        return list(self.spaces.get(space, ()))

    def frame_of(self, rid):
        return self.space_of(rid)

    def spaces_round(self, rid):
        return [self.space_of(rid)] + list(self.around.get(self.space_of(rid), ()))

    def space_walls(self, rid):
        return ""


class World:
    def __init__(self, patches, houses=(), spaces=None, terrains=None, skies=None, hand=None, words=None):
        self.patches = patches
        self.overlay = types.SimpleNamespace(data={"rooms": hand or {}})
        self.catalogue = Catalogue(terrains or {r: "INDOORS" for r in patches}, words or {})
        self.sky = Sky(skies or {r: "roofed" for r in patches})
        self.people = People()
        self.layout = Layout(houses, spaces or {})
        self.facts = reads.Poured()

    def resolve(self, rid):
        return self.patches[rid]

    def up_a_tree(self, rid):
        return bool(self.patches[rid].get("up_a_tree", False))


def timber():
    return {"materials": {"walls": "timber"}}


def stone(tone=""):
    return {"wall_kit": "mannish", "materials": {"walls": "stone", **({"tone": tone} if tone else {})}}


def worn(w):
    return {rid: (got["kit"], got["look"], got["from"]) for rid, got in
            ((rid, wear.of(w, rid, w.resolve(rid), wear.family_of(w, rid, w.resolve(rid)))) for rid in w.patches)}


class OneBuildingOneWear(unittest.TestCase):
    def test_a_hand_side_kit_wears_only_its_face_without_voting_for_other_rooms(self):
        hand = {"1": {"wall_kit": "finish_yellow_board", "wall_kits_by_side": {"north": "bree_stone_blind"}}}
        w = World({**hand, "2": {}}, houses=[("1", "2")], hand=hand)
        north = wear.of(w, "1", w.resolve("1"), "worked", side="north")
        east = wear.of(w, "1", w.resolve("1"), "worked", side="east")
        self.assertEqual((north["kit"], north["hand"], north["from"]), ("bree_stone_blind", True, "1"))
        self.assertEqual(east["kit"], "finish_yellow_board")
        self.assertEqual(wear.of(w, "2", w.resolve("2"), "worked", side="north")["kit"], "finish_yellow_board")

    def test_a_finish_that_keeps_to_its_room_is_never_the_buildings_wear(self):
        finishes = [kit for kit, row in wall_kits.kits().items() if row.get("keeps_to_room")]
        self.assertTrue(finishes)
        for finish in finishes:
            hand = {"1": {"wall_kit": finish}}
            alone = World({**hand, "2": {}, "3": timber()}, houses=[("1", "2", "3")], hand=hand)
            got = worn(alone)
            self.assertEqual(got["1"][0], finish)
            self.assertEqual({got[rid][:2] for rid in ("2", "3")}, {("", "timber")})
            hand["2"] = {"wall_kit": "dwarven"}
            pinned = World({**hand, "3": {}}, houses=[("1", "2", "3")], hand=hand)
            self.assertEqual({rid: kit for rid, (kit, _, _) in worn(pinned).items()}, {"1": finish, "2": "dwarven", "3": "dwarven"})

    def test_every_room_of_a_building_wears_one_kit_and_one_look(self):
        w = World({"1": timber(), "2": {}, "3": stone(), "4": timber()}, houses=[("1", "2", "3", "4")])
        got = worn(w)
        self.assertEqual(len({(kit, look) for kit, look, _ in got.values()}), 1)
        self.assertEqual(len({source for _, _, source in got.values()}), 1)

    def test_a_room_with_no_reading_takes_the_buildings_reading_never_the_default(self):
        w = World({"1": {}, "2": timber()}, houses=[("1", "2")])
        self.assertEqual(worn(w)["1"][:2], ("", "timber"))

    def test_a_building_with_no_reading_keeps_the_default(self):
        w = World({"1": {}, "2": {}}, houses=[("1", "2")])
        got = worn(w)
        self.assertEqual({kit for kit, _, _ in got.values()}, {look.INDOOR_KIT})

    def test_the_tint_comes_from_one_room(self):
        w = World({"1": stone("dark"), "2": stone("dark"), "3": stone("pale")}, houses=[("1", "2", "3")])
        self.assertEqual({source for _, _, source in worn(w).values()}, {"1"})

    def test_roofed_cavern_and_tunnel_in_a_building_share_its_worked_wear(self):
        w = World({"1": timber(), "2": {}, "3": {}}, houses=[("1", "2", "3")],
                  terrains={"1": "INDOORS", "2": "CAVERN", "3": "TUNNEL"},
                  skies={"1": "roofed", "2": "roofed", "3": "roofed"})
        got = worn(w)
        self.assertEqual({(kit, wall_look) for kit, wall_look, _ in got.values()}, {("", "timber")})

    def test_a_tunnel_up_a_tree_wears_no_building(self):
        w = World({"1": timber(), "2": {"up_a_tree": True}}, houses=[("1", "2")],
                  terrains={"1": "INDOORS", "2": "TUNNEL"}, skies={"1": "roofed", "2": "roofed"})
        self.assertEqual(wear.family_of(w, "2", w.resolve("2")), "natural")
        self.assertEqual(worn(w)["2"], ("", "", "2"))


def orcs(patches, skies=None, spaces=None):
    w = World(patches, skies=skies, spaces=spaces)
    w.people = People("orcish")
    return worn(w)


class OrcsBuildNoMensWalls(unittest.TestCase):
    def test_an_orc_room_that_names_no_stuff_is_timber_above_the_ground_and_cut_rock_under_it(self):
        got = orcs({"1": {}, "2": {}, "3": {}}, skies={"1": "open", "2": "roofed", "3": "underground"})
        self.assertEqual((got["1"][:2], got["2"][:2]), (("", "timber"), ("", "timber")))
        self.assertEqual(got["3"][:2], (look.under_roof("orcish_hewn"), ""))

    def test_walls_the_words_call_stone_stay_stone(self):
        said = {"materials": {"walls": "marble", "how": {"walls": "stated"}}}
        got = orcs({"1": said, "2": said}, skies={"1": "roofed", "2": "underground"})
        self.assertEqual({got["1"][0], got["2"][0]}, {look.under_roof(look.INDOOR_KIT)})

    def test_a_place_mostly_roofed_in_stone_keeps_stone_walls_above_the_ground(self):
        rooms = {"1": {"materials": {"roof": "stone"}}, "2": {"materials": {"roof": "stone"}}, "3": {"materials": {"roof": "timber"}}}
        got = orcs(rooms, spaces={"space:keep": ("1", "2", "3")})
        self.assertEqual({kit for kit, _, _ in got.values()}, {look.under_roof(look.INDOOR_KIT)})


class TheVoteCutsNoTimberFromRock(unittest.TestCase):
    def test_a_wooden_wall_keeps_its_boards_beside_neighbours_cut_in_rock(self):
        w = World({"1": {}})
        for mine, drawn in (("bree_board_blind", "bree_board_blind"), ("bree_stone_blind", "cut_rock")):
            with mock.patch.object(wear, "renewed_alone", lambda *_said, kit=mine: (kit, "", "")), \
                    mock.patch.object(wear, "joins_building", return_value=True), \
                    mock.patch.object(wear, "building_wear", return_value=("cut_rock", "stone")), \
                    mock.patch.object(wear, "state_of", return_value=""):
                self.assertEqual(wear.renewal(w, "1", "1", "worked", "", "", "mannish")[0], drawn)

    def test_dwarven_work_neither_takes_nor_gives_a_wall_by_vote(self):
        w = World({"1": {}})
        for mine, theirs in (("dwarven_cavern", "dwarven_hall"), ("dwarven_hewn", "dwarven_hall"), ("dwarven_hewn", "dwarven_cavern"), ("bree_stone_blind", "dwarven_hall")):
            with mock.patch.object(wear, "renewed_alone", return_value=(mine, "", "")), mock.patch.object(wear, "joins_building", return_value=True), \
                    mock.patch.object(wear, "building_wear", return_value=(theirs, "stone")), mock.patch.object(wear, "state_of", return_value=""):
                self.assertEqual(wear.renewal(w, "1", "1", "worked", "", "", "mannish")[0], mine)


class RockIsNeverLent(unittest.TestCase):
    def test_a_rock_kit_casts_no_ballot_in_its_building(self):
        w = World({"1": {}, "2": {}})
        for rock in ("cut_rock", "dwarven_hewn", "dwarven_cut"):
            kits = {"1": rock, "2": "bree_stone_blind"}
            with mock.patch.object(wear, "renewed_alone", lambda _w, rid, *_said, held=kits: (held[rid], "", "")), \
                    mock.patch.object(wear, "state_of", return_value=""):
                self.assertEqual(wear.building_vote(w, ["1", "2"])[0], "bree_stone_blind", rock)

    def test_boards_stay_boards_in_a_building_that_holds_a_room_of_rock(self):
        w = World({"1": {}, "2": {}})
        kits = {"1": "bree_board_blind", "2": "cut_rock"}
        with mock.patch.object(wear, "renewed_alone", lambda _w, rid, *_said, held=kits: (held[rid], "", "")), \
                mock.patch.object(wear, "joins_building", return_value=True), \
                mock.patch.object(wear, "building_wear", return_value=("bree_stone_blind", "stone")), \
                mock.patch.object(wear, "building_first", return_value="1"), \
                mock.patch.object(wear, "building_rooms", return_value=["1", "2"]), \
                mock.patch.object(wear, "state_of", return_value=""):
            self.assertEqual(wear.renewal(w, "1", "1", "worked", "", "", "mannish")[0], "bree_board_blind")

    def drawn(self, mine, words=""):
        lender = {"wall_kit": "numenorean", "materials": {"walls": "hewn_rock", "how": {"walls": "stated"}}}
        w = World({"1": mine, "2": lender}, words={"1": words, "2": "This cellar was cut into the rock."})
        return wear.renewed_alone(w, "1", "2", "worked", "numenorean", "", "numenorean")[0]

    def test_rock_walls_and_words_lent_by_another_room_leave_a_built_wall(self):
        borrowed = {"walls": "hewn_rock", "how": {"walls": "building"}}
        got = self.drawn({"masonry": "worked", "materials": borrowed})
        self.assertNotIn(wall_kits.row(got).get("stone"), ("hewn", "rock"), got)
        self.assertTrue(got)

    def test_a_room_with_no_masonry_that_loses_lent_rock_stays_a_cave(self):
        got = self.drawn({"materials": {"walls": "hewn_rock", "how": {"walls": "building"}}})
        self.assertEqual(got, wall_kits.natural_face("", "cave"))

    def test_a_room_whose_own_words_say_rock_keeps_it(self):
        got = self.drawn({"masonry": "worked", "materials": {"walls": "hewn_rock", "how": {"walls": "stated"}}}, "A cellar cut into the rock.")
        self.assertEqual(got, "cut_rock")


class SaidStoneStays(unittest.TestCase):
    def test_dressed_stone_in_a_rooms_own_words_is_not_outvoted_by_timber_neighbours(self):
        stone = {"materials": {"walls": "dressed_stone", "how": {"walls": "stated"}}}
        got = orcs({"1": timber(), "2": timber(), "3": stone, "4": {}}, spaces={"space:camp": ("1", "2", "3", "4")},
                   skies=dict.fromkeys("1234", "roofed"))
        self.assertEqual(got["3"], (look.under_roof(look.INDOOR_KIT), "", "3"))
        self.assertEqual(got["4"][1:], ("timber", "1"))


def said(walls, how="stated"):
    return {"materials": {"walls": walls, "how": {"walls": how}}}


class OwnWordsNameTheWalls(unittest.TestCase):
    def test_wood_a_rooms_words_call_its_walls_is_not_outvoted_by_a_stone_building(self):
        w = World({"1": stone(), "2": stone(), "3": said("timber", "desc")}, houses=[("1", "2", "3")],
                  words={"3": "Floor, walls and ceiling are all made of well polished, creaking,\nwooden boards."})
        got = worn(w)
        self.assertEqual(got["3"], ("", "timber", "3"))
        self.assertEqual(got["1"][:2], ("mannish", ""))

    def test_earth_a_rooms_words_call_its_walls_is_not_outvoted_by_timber_neighbours(self):
        w = World({"1": timber(), "2": timber(), "3": said("earth")}, houses=[("1", "2", "3")],
                  words={"3": "The earthen walls are rubbed completely smooth."})
        self.assertEqual(worn(w)["3"][1:], ("earth", "3"))

    def test_rough_stone_a_rooms_words_call_its_walls_is_not_outvoted_by_timber_neighbours(self):
        w = World({"1": timber(), "2": timber(), "3": said("rough_stone")}, houses=[("1", "2", "3")],
                  words={"3": "Thick slabs of stone make up the walls of this chamber."})
        self.assertEqual(worn(w)["3"][1:], ("rough", "3"))

    def test_a_reading_the_words_do_not_bear_out_still_follows_its_building(self):
        w = World({"1": stone(), "2": stone(), "3": said("timber")}, houses=[("1", "2", "3")],
                  words={"3": "Thick wooden beams hold the ceiling."})
        self.assertEqual(worn(w)["3"][:2], ("mannish", ""))

    def test_a_peoples_kit_stays_whatever_wood_the_words_name(self):
        elven = {"wall_kit": "elven", "materials": {"walls": "stone"}}
        w = World({"1": elven, "2": elven, "3": said("timber")}, houses=[("1", "2", "3")],
                  words={"3": "The walls are made of wood."})
        self.assertEqual(wear.open_kit(worn(w)["3"][0]), "elven")

    def test_a_peoples_timber_is_not_drawn_where_the_words_say_stone(self):
        for culture, walls in (("silvan", "dressed_stone"), ("hobbit", "marble")):
            w = World({"1": said(walls), "2": {}})
            w.people = People(culture)
            got = worn(w)
            self.assertEqual((got["1"][:2], got["2"][1]), ((look.under_roof(look.INDOOR_KIT), ""), "timber"), culture)


class OneSpaceOneWear(unittest.TestCase):
    def test_the_rooms_of_a_space_outside_its_buildings_wear_one_kit(self):
        w = World({"1": timber(), "2": {}, "3": stone(), "4": stone(), "5": timber()},
                  houses=[("5",)], spaces={"space:s": ("1", "2", "3", "4", "5")})
        got = worn(w)
        self.assertEqual({got[r][:2] for r in "1234"}, {("mannish", "")})
        self.assertEqual(got["5"][:2], ("", "timber"))

    def test_another_masonry_family_is_never_pulled_in(self):
        w = World({"1": {"masonry": "natural"}, "2": stone(), "3": stone()}, spaces={"space:s": ("1", "2", "3")},
                  terrains={"1": "CAVERN", "2": "INDOORS", "3": "INDOORS"})
        self.assertEqual(worn(w)["1"][2], "1")

    def test_a_room_of_the_world_in_no_building_keeps_its_own(self):
        w = World({"1": timber(), "2": stone()})
        got = worn(w)
        self.assertEqual((got["1"][2], got["2"][2]), ("1", "2"))


class TheHandWins(unittest.TestCase):
    def test_a_hands_kit_wins_over_any_count_of_readings(self):
        hand = {"4": {"wall_kit": "dwarven"}}
        w = World({"1": stone(), "2": stone(), "3": stone(), "4": dict(stone(), wall_kit="dwarven")}, houses=[("1", "2", "3", "4")], hand=hand)
        got = worn(w)
        self.assertEqual({kit for kit, _, _ in got.values()}, {"dwarven"})
        self.assertEqual({source for _, _, source in got.values()}, {"4"})

    def test_a_hands_room_keeps_its_kit_whatever_its_group_says(self):
        hand = {"1": {"wall_kit": "elven"}, "2": {"wall_kit": "dwarven"}}
        w = World({"1": {"wall_kit": "elven"}, "2": {"wall_kit": "dwarven"}, "3": timber()}, houses=[("1", "2", "3")], hand=hand)
        got = worn(w)
        self.assertEqual((wear.open_kit(got["1"][0]), wear.open_kit(got["2"][0])), ("elven", "dwarven"))


PLACES = {"schema": 1, "roofed": {"elven": "elven_house"}, "places": {"space:town": {"elven_house": "white"}, "space:grove": {}}, "streets": {},
          "kits": {"elven": {"base": "worked"}, "elven_house": {"base": "worked"}, "white": {"base": "worked"}, "mannish": {"base": "worked"}}}


def says(walls, tone="", how="desc"):
    return {"wall_kit": "elven", "materials": {"walls": walls, "how": {"walls": how}, **({"tone": tone} if tone else {})}}


def wooden(walls="timber", how="stated"):
    return dict(says(walls, how=how), wall_kit="")


class APlaceWearsItsOwnKit(unittest.TestCase):
    def kits(self, patches, space="space:town", round_it=(), inside="", **more):
        table = dict(PLACES, kits=dict(PLACES["kits"], white={"base": "worked", **({"inside": inside} if inside else {})}))
        w = World(patches, spaces={space: tuple(patches)}, **more)
        w.layout.around = {space: round_it}
        w.people = People("elven")
        with mock.patch.object(wall_kits, "table", return_value=table):
            return {rid: got[:2] for rid, got in worn(w).items()}

    def test_the_peoples_kit_gives_way_to_the_places(self):
        self.assertEqual(self.kits({"1": {"wall_kit": "elven"}})["1"], ("white", ""))

    def test_a_space_inside_the_place_wears_it_too_and_another_place_does_not(self):
        self.assertEqual(self.kits({"1": {"wall_kit": "elven"}}, "space:home", ("space:town",))["1"][0], "white")
        self.assertEqual(self.kits({"1": {"wall_kit": "elven"}}, "space:home", ("space:elsewhere",))["1"][0], "elven_house")

    def test_the_nearest_space_with_a_row_decides(self):
        self.assertEqual(self.kits({"1": {"wall_kit": "elven"}}, "space:home", ("space:grove", "space:town"))["1"][0], "elven_house")

    def test_another_peoples_kit_stays(self):
        self.assertEqual(self.kits({"1": {"wall_kit": "mannish"}})["1"][0], "mannish")

    def test_a_room_whose_own_words_name_another_material_keeps_it(self):
        for walls, tone in (("rough_stone", ""), ("brick", ""), ("marble", "green"), ("timber", "")):
            got = self.kits({"1": dict(says(walls, tone), **({"wall_kit": ""} if walls == "timber" else {}))})["1"]
            self.assertNotEqual(got[0], "white", walls)

    def test_pale_stone_and_derived_materials_are_the_places(self):
        for walls, tone, how in (("dressed_stone", "pale", "desc"), ("marble", "", "stated"), ("rough_stone", "", "culture")):
            self.assertEqual(self.kits({"1": says(walls, tone, how)})["1"][0], "white", walls)

    def test_wood_inside_is_the_lining_of_a_kit_that_has_one(self):
        self.assertEqual(self.kits({"1": wooden()}, inside="panel")["1"], ("white", ""))

    def test_a_home_its_own_words_say_is_built_of_wood_wears_wood_outside(self):
        for walls, words in (("timber", "The cottage itself is made of wooden beams, laid one on\nthe other."),
                             ("timber", "Light coloured planks of pinewood form a small home."), ("timber", "This chamber is made\nout of wood."),
                             ("timber", "This room has walls crafted of oak."), ("timber", "A huge hall which is built of dark oak."),
                             ("living_wood", "All walls and the roof here seem to be one single, thick bush.")):
            self.assertEqual(self.kits({"1": wooden(walls)}, inside="panel", words={"1": words})["1"], ("", "timber"), words)

    def test_panels_growth_a_colour_and_furniture_are_no_wooden_house(self):
        for words in ("The walls are plain wooden panels.", "Oak panelling lines the walls.", "The walls are made of polished oak panels.",
                      "Fragrant woods panel the walls.", "The walls have been overtaken by plants and vines.",
                      "The walls still show the colour of the wood that was used to build the house.",
                      "A room with a table made of oak.", "The house was built of stone, with thick oaken doors."):
            self.assertEqual(self.kits({"1": wooden()}, inside="panel", words={"1": words})["1"], ("white", ""), words)

    def test_the_words_alone_build_no_wooden_house_where_the_wood_is_derived_or_another_material_stands(self):
        words = {"1": "The house is made of wood."}
        self.assertEqual(self.kits({"1": wooden(how="building")}, inside="panel", words=words)["1"], ("white", ""))
        self.assertEqual(self.kits({"1": says("marble")}, inside="panel", words=words)["1"], ("white", ""))

    def test_more_than_half_of_a_house_says_so_or_none_of_it_turns(self):
        said = "This room is made of wood."
        rooms = {"1": wooden(), "2": wooden(), "3": wooden(how="building")}
        for speakers, worn_by_all in ((("1",), ("white", "")), (("2",), ("white", "")), (("1", "2"), ("", "timber"))):
            for houses in ([("1", "2", "3")], []):
                got = self.kits(rooms, inside="panel", houses=houses, words=dict.fromkeys(speakers, said))
                self.assertEqual(set(got.values()), {worn_by_all}, (speakers, houses))

    def test_a_room_of_a_larger_building_is_no_home_whatever_its_words(self):
        said = {"1": "This room is made of wood."}
        self.assertEqual(self.kits({"1": wooden()}, inside="panel", words=said, terrains={"1": "CITY"})["1"], ("white", ""))

    def test_one_wooden_room_does_not_turn_a_white_house(self):
        got = self.kits({"1": wooden(), "2": says("marble"), "3": says("marble")}, inside="panel", houses=[("1", "2", "3")],
                        words={"1": "This room is made of wood."})
        self.assertEqual(set(got.values()), {("white", "")})

    def test_a_hands_kit_an_open_room_and_hewn_rock_stay(self):
        self.assertEqual(self.kits({"1": {"wall_kit": "elven"}}, hand={"1": {"wall_kit": "elven"}})["1"][0], "elven_house")
        self.assertEqual(self.kits({"1": {"wall_kit": "elven"}}, skies={"1": "open"}, terrains={"1": "CITY"})["1"][0], "elven")
        self.assertEqual(self.kits({"1": {"wall_kit": "elven", "hewn": True}})["1"][0], "elven_house")


class AStandInSetServesManyPlaces(unittest.TestCase):
    def kits(self, patches, opened, **more):
        table = dict(PLACES, places={"space:fort": "stones"}, stand_ins={"stones": {"open": opened, "kits": {"elven": "white", "elven_house": "white"}}},
                     kits=dict(PLACES["kits"], white={"base": "worked", "rough": True}))
        w = World(patches, spaces={"space:fort": tuple(patches)}, **more)
        w.people = People("elven")
        with mock.patch.object(wall_kits, "table", return_value=table):
            return {rid: got[:2] for rid, got in worn(w).items()}

    def test_a_named_set_stands_in_as_a_row_of_its_own_does(self):
        self.assertEqual(self.kits({"1": {"wall_kit": "elven"}}, False)["1"], ("white", ""))

    def test_fitted_panels_replace_a_look_only_on_matching_hand_faces_in_the_place(self):
        table = dict(PLACES, places={"space:town": "fitted"}, stand_ins={"fitted": {"kits": {}, "hand_panels": True}},
                     kits=dict(PLACES["kits"], panel={"base": "worked"}))
        hand = {"1": {"wall_kits_by_side": {"east": "panel"}}}
        patch = dict(timber(), **hand["1"])
        w = World({"1": patch}, spaces={"space:home": ("1",)}, hand=hand)
        with mock.patch.object(wall_kits, "table", return_value=table):
            self.assertEqual(wear.own(w, "1", patch, "worked", "east")["look"], "timber")
            w.layout.around = {"space:home": ("space:town",)}
            self.assertEqual(wear.own(w, "1", patch, "worked", "west")["look"], "timber")
            self.assertEqual(wear.own(w, "1", patch, "natural", "east")["look"], "timber")
            self.assertEqual(wear.own(w, "1", patch, "worked", "east")["look"], "")

    def test_only_an_open_set_stands_under_the_open_sky(self):
        under = {"skies": {"1": "open"}, "terrains": {"1": "CITY"}}
        self.assertEqual(self.kits({"1": {"wall_kit": "elven"}}, True, **under)["1"][0], "white")
        self.assertEqual(self.kits({"1": {"wall_kit": "elven"}}, False, **under)["1"][0], "elven")

    def test_a_rough_kit_takes_a_room_of_rough_stone_but_no_other_material(self):
        self.assertEqual(self.kits({"1": says("rough_stone")}, True)["1"][0], "white")
        self.assertNotEqual(self.kits({"1": says("brick")}, True)["1"][0], "white")

    def test_every_named_set_is_written_and_every_kit_of_it_is_one(self):
        held = wall_kits.table()
        named = {row for row in held["places"].values() if isinstance(row, str)}
        self.assertEqual(named, set(held["stand_ins"]))
        for row in held["stand_ins"].values():
            self.assertLessEqual(set(row["kits"].values()), set(held["kits"]))


class AStreetsWallWearsTheTownsKit(unittest.TestCase):
    TABLE: ClassVar[dict] = dict(PLACES, streets={"space:town": {"kits": {"elven": {"house": "street_white", "wall": "plain_street"}}, "houses": ["7"]}})

    def worn(self, patches, space="space:town", round_it=(), street="house", **more):
        w = World(patches, spaces={space: tuple(patches)}, **more)
        w.layout.around = {space: round_it}
        w.people = People("elven")
        with mock.patch.object(wall_kits, "table", return_value=self.TABLE):
            return {rid: wear.of(w, rid, w.resolve(rid), "worked", street=street)["kit"] for rid in patches}

    def open_room(self, **more):
        return dict(terrains={"1": "CITY"}, skies={"1": "open"}, **more)

    def test_an_open_room_takes_the_row_of_its_town_by_what_stands_behind_the_wall(self):
        patches = {"1": {"wall_kit": "elven"}}
        self.assertEqual(self.worn(patches, street="house", **self.open_room())["1"], "street_white")
        self.assertEqual(self.worn(patches, street="wall", **self.open_room())["1"], "plain_street")
        self.assertEqual(self.worn(patches, street="", **self.open_room())["1"], "elven")

    def test_a_town_without_a_row_and_a_space_inside_one_with_a_row_keep_the_peoples_kit(self):
        patches = {"1": {"wall_kit": "elven"}}
        self.assertEqual(self.worn(patches, "space:elsewhere", **self.open_room())["1"], "elven")
        self.assertEqual(self.worn(patches, "space:home", ("space:town",), **self.open_room())["1"], "elven")

    def test_another_peoples_kit_a_hand_and_hewn_rock_stay(self):
        for street in ("house", "wall"):
            self.assertEqual(self.worn({"1": {"wall_kit": "mannish"}}, street=street, **self.open_room())["1"], "mannish")
            self.assertEqual(self.worn({"1": {"wall_kit": "elven"}}, street=street, hand={"1": {"wall_kit": "elven"}}, **self.open_room())["1"], "elven")
            self.assertEqual(self.worn({"1": {"wall_kit": "elven", "hewn": True}}, street=street, **self.open_room())["1"], "elven")

    def test_the_rows_name_the_rooms_whose_houses_may_have_windows(self):
        with mock.patch.object(wall_kits, "table", return_value=self.TABLE):
            self.assertEqual(wall_kits.street_houses(["space:home", "space:town"]), {"7"})
            self.assertEqual(wall_kits.street_houses(["space:home"]), frozenset())
            self.assertEqual(wall_kits.street_kits(["space:town"], "wall"), {"elven": "plain_street"})
            self.assertEqual(wall_kits.street_kits(["space:town"], "other"), {})
            self.assertEqual(wall_kits.people_kit("plain_street"), "elven")
            self.assertEqual(wall_kits.people_kit("street_white"), "elven")

    def test_every_shipped_row_names_kits_whose_pieces_exist_and_only_its_house_kit_has_windows(self):
        table = wall_kits.table()
        root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        for space, row in table["streets"].items():
            self.assertTrue(row["houses"], space)
            for people, kits in row["kits"].items():
                self.assertIn(people, table["kits"])
                self.assertEqual(sorted(kits), ["house", "wall"])
                for street, instead in kits.items():
                    files = table["kits"][instead]["files"]
                    for piece in ("wall", "wall_half", "wall_detail", "corner"):
                        path = wall_kits.kit_path(files[piece]).replace("res://", "")
                        self.assertTrue(os.path.exists(os.path.join(root, path)), path)
                    self.assertEqual(wall_kits.windowed(instead), street == "house", (space, instead))
                    self.assertEqual(float(table["kits"][instead].get("detail_share", 0)) > 0, street == "house", (space, instead))
                    self.assertEqual(wall_kits.people_kit(instead), people)


class TheTownKits(unittest.TestCase):
    ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

    def test_every_gate_of_the_towns_kits_is_the_square_stone_street_gate(self):
        kits = wall_kits.kits()
        with open(os.path.join(self.ROOT, "data", "doorway_openings.json"), encoding="utf-8") as handle:
            opening = json.load(handle)["openings"]["house_parts/tharbad/street-gate"]
        self.assertEqual((opening["shape"], opening["width"], opening["height"]), ("square", 2.0, 3.0))
        for kit in ("tharbad_town", "tharbad_house"):
            gate = kits[kit]["files"]["gate"]
            self.assertEqual(gate, "../house_parts/tharbad/street-gate", kit)
            self.assertTrue(os.path.exists(os.path.join(self.ROOT, wall_kits.kit_path(gate).replace("res://", ""))), kit)

    def test_the_bree_kits_hang_their_own_pair_of_leaves_in_their_own_doorway(self):
        with open(os.path.join(self.ROOT, "data", "doorway_openings.json"), encoding="utf-8") as handle:
            measured = json.load(handle)
        for kit in [kit for kit in wall_kits.kits() if kit.startswith(("bree_", "finish_")) and not kit.startswith("finish_black_stone")]:
            row = wall_kits.kits()[kit]
            opening = measured["openings"][wall_kits.kit_file(row["files"]["gate"])]
            leaf = measured["leaves"][wall_kits.kit_file(row["own_leaf"]["file"])]
            self.assertEqual((opening["shape"], leaf["shape"], row["own_leaf"]["pair"]), ("square", "square", True), kit)
            self.assertLess(0.0, opening["width"] - 2 * leaf["width"], kit)
            self.assertLess(opening["width"] - 2 * leaf["width"], 0.1, kit)
            self.assertLess(0.0, opening["height"] - leaf["height"], kit)
            self.assertLess(opening["height"] - leaf["height"], 0.1, kit)

    def test_only_the_fornost_kit_of_houses_with_windows_shows_a_window(self):
        self.assertEqual([kit for kit in wall_kits.kits() if kit.startswith("fornost_") and wall_kits.windowed(kit)], ["fornost_house"])

    def test_a_smooth_fornost_wall_is_never_patched_and_a_ruin_is_never_whole(self):
        kits = wall_kits.kits()
        smooth, ruined = kits["fornost_blind"], kits["fornost_ruined"]
        self.assertEqual((smooth["files"]["wall"], smooth["detail_share"], smooth.get("variants")), (smooth["files"]["wall_detail"], 0, None))
        for piece in ("wall", "wall_detail"):
            self.assertNotIn(ruined["files"][piece], smooth["files"].values(), piece)
        self.assertGreater(ruined["detail_share"], 0)
        self.assertGreater(kits["fornost_mended"]["detail_share"], 0)

    def test_a_finish_of_the_inside_stands_behind_an_outside_of_its_own(self):
        kits = wall_kits.kits()
        for kit in [kit for kit in kits if kit.startswith("finish_") and kit.endswith("_inside")]:
            outer = kit.removesuffix("_inside")
            self.assertEqual(wall_kits.inside_kit(outer), kit)
            self.assertNotEqual(kits[outer]["files"]["wall"], kits[kit]["files"]["wall"])

    def test_only_the_bree_kit_with_windows_shows_a_window(self):
        self.assertEqual([kit for kit in wall_kits.kits() if kit.startswith("bree_") and wall_kits.windowed(kit)], ["bree_house", "bree_board", "bree_stone", "bree_brick"])

    def test_a_hand_kit_names_a_kit_the_table_has(self):
        with open(os.path.join(self.ROOT, "data", "overlays", "layout_hand.json"), encoding="utf-8") as handle:
            rooms = json.load(handle)["rooms"]
        for key, row in rooms.items():
            if "wall_kit" in row:
                self.assertIn(row["wall_kit"], wall_kits.kits(), key)
            for kit in (row.get("wall_kits_by_side") or {}).values():
                self.assertIn(kit, wall_kits.kits(), key)

    def test_a_hand_kit_on_a_house_room_is_worn_by_every_room_of_its_house_and_no_room_outside_it(self):
        w = World({"1": {"wall_kit": "tharbad_town"}, "2": {}, "3": {}}, houses=[("1", "2")], terrains={"1": "CITY", "2": "CITY", "3": "CITY"})
        got = worn(w)
        self.assertEqual((got["1"][0], got["2"][0]), ("tharbad_town", "tharbad_town"))
        self.assertNotEqual(got["3"][0], "tharbad_town")

    def test_a_hand_kit_on_a_room_without_a_house_is_worn_by_every_such_room_of_its_space(self):
        hand = {"1": {"wall_kit": "tharbad_town"}}
        rooms = {**hand, "2": {}, "3": {}, "4": {}}
        w = World(rooms, houses=[("3",)], spaces={"space:town": ("1", "2", "3")}, hand=hand,
                  terrains=dict.fromkeys(rooms, "CITY"), skies=dict.fromkeys(rooms, "open"))
        got = worn(w)
        self.assertEqual((got["1"][0], got["2"][0]), ("tharbad_town", "tharbad_town"))
        self.assertNotEqual(got["3"][0], "tharbad_town")
        self.assertNotEqual(got["4"][0], "tharbad_town")


class EachRoomKeepsItsRoof(unittest.TestCase):
    def test_the_chosen_kit_stands_under_each_rooms_own_roof(self):
        w = World({"1": {"wall_kit": "elven"}, "2": {"wall_kit": "elven"}, "3": {}}, houses=[("1", "2", "3")],
                  skies={"1": "open", "2": "open", "3": "roofed"}, terrains={"1": "CITY", "2": "CITY", "3": "INDOORS"})
        got = worn(w)
        self.assertEqual((got["1"][0], got["3"][0]), ("elven", "elven_house"))


class UndergroundWaterIsAHollow(unittest.TestCase):
    def world(self, words, sky="underground", hand=None, terrain="WATER"):
        w = World({"1": {}}, terrains={"1": terrain}, skies={"1": sky}, words={"1": words}, hand=hand)
        w.catalogue.name = lambda rid: "A Dark Pool"
        return w

    def test_water_under_the_ground_that_no_words_call_built_is_natural_rock(self):
        for terrain in look.WATER_AND_UNDER:
            w = self.world("Black water fills the darkness.", terrain=terrain)
            self.assertTrue(look.hollow_room(w, "1"), terrain)
            self.assertEqual(wear.family_of(w, "1", w.resolve("1")), "natural", terrain)

    def test_water_its_words_call_built_is_not_a_hollow(self):
        for words in ("An old cistern of the city.", "The water laps at a flight of stairs.", "The hull of a sunken ship lies here.", "Bones lie against the marble walls."):
            self.assertFalse(look.hollow_room(self.world(words), "1"), words)
        self.assertTrue(look.hollow_room(self.world("The river runs under a rough marble cliff."), "1"))

    def test_water_a_hand_calls_worked_is_not_a_hollow(self):
        self.assertFalse(look.hollow_room(self.world("Black water.", hand={"1": {"masonry": "worked"}}), "1"))

    def test_water_under_the_sky_is_not_a_hollow(self):
        self.assertFalse(look.hollow_room(self.world("Black water.", sky="open"), "1"))


if __name__ == "__main__":
    unittest.main()
