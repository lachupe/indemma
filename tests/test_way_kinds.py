import unittest

from bake.room_rules.room_facts import overlay as overlay_mod, words
from bake.room_rules.room_facts.layout import Layout
from bake.room_rules.room_facts.people import People
from bake.room_rules.room_facts.world import World
from bake.tools.room_facts_fixture import catalogue_of
from bake.ways import kinds


def room(name, terrain, exits, description=""):
    return {"name": name, "fields": {"terrain": [terrain], "description": [description]}, "exits": exits}


def way(to, flags=("EXIT",), door_name=""):
    return {"outgoing": [to], "flags": list(flags), "door_name": door_name}


def world(rooms, overlay=None, layout=None):
    data = overlay_mod.empty()
    overlay_mod.layer(data, overlay or {})
    w = World(catalogue_of({"rooms": rooms}), overlay_mod.Overlay(data, {}), People({}), Layout(layout or {}))
    w.prepare()
    return w


def pair(low, high, low_terrain="FIELD", high_terrain="FIELD", low_text="", high_text="", up=None, down=None):
    return {"1": room(low, low_terrain, {"up": up or way("2")}, low_text),
            "2": room(high, high_terrain, {"down": down or way("1")}, high_text)}


class WayKinds(unittest.TestCase):
    def test_words_name_the_kind_and_the_side(self):
        w = world(pair("A Cellar", "A Kitchen", "INDOORS", "INDOORS", "A wooden ladder leans against the north wall, leading up."))
        got = kinds.way_of(w, "1", "up")
        self.assertEqual((got["kind"], got["origin"], got["material"], got["side"], got["side_room"]), ("ladder", "words", "wood", "north", "1"))

    def test_rich_carved_timber_spiral(self):
        for prefix, expected in (("Spiral rich-carved", "winding"), ("Rich-carved", "stairs")):
            text = f"{prefix} wooden stairs lead above."
            w = world(pair("A Small House", "A Bedroom", "INDOORS", "CITY", low_text=text))
            for room_id, direction in (("1", "up"), ("2", "down")):
                got = kinds.way_of(w, room_id, direction)
                self.assertEqual((got["kind"], got["material"]), (expected, "wood"))

    def test_a_vine_climbed_by_the_player_is_the_material_at_both_ends(self):
        for text in ("You could climb the thick green vine to the roof.", "A vine grows up the stone wall and it may be possible to climb it."):
            w = world(pair("A Street", "A Roof", "CITY", "CITY", low_text=text))
            for rid, direction in (("1", "up"), ("2", "down")):
                got = kinds.way_of(w, rid, direction)
                self.assertEqual((got["kind"], got["material"]), ("climb", "vine"))

    def test_vines_climbing_a_wall_do_not_replace_the_climb(self):
        for text in ("Vines climb the stone wall.", "Climbing vines cover the stone wall."):
            w = world(pair("A Street", "A Roof", "CITY", "CITY", low_text=text))
            self.assertEqual(kinds.way_of(w, "1", "up")["material"], "stone")

    def test_the_far_room_speaks_for_the_way(self):
        w = world(pair("A Yard", "A Loft", "CITY", "INDOORS", high_text="Narrow stone stairs lead down to the yard."))
        got = kinds.way_of(w, "1", "up")
        self.assertEqual((got["kind"], got["side_room"], got["material"]), ("stairs", "2", "stone"))
        self.assertIn("the room above", got["evidence"])

    def test_what_is_seen_far_away_never_names_the_way(self):
        text = "In the distance to the west, the White Downs rise up to meet the horizon."
        got = kinds.way_of(world(pair("A Tunnel", "A Village", "TUNNEL", "CITY", high_text=text, up=way("2", ("EXIT", "DOOR")),
                                      down=way("1", ("EXIT", "DOOR")))), "2", "down")
        self.assertEqual((got["kind"], got["origin"]), ("trapdoor", "door"))

    def test_words_of_the_way_count_beside_a_view(self):
        text = "A path leads down to the ford, while hills rise up in the distance."
        got = kinds.way_of(world(pair("A Ford", "A Bank", "FIELD", "FIELD", high_text=text)), "2", "down")
        self.assertEqual((got["kind"], got["origin"]), ("slope", "words"))

    def test_a_sentence_of_the_other_way_loses(self):
        text = "A rope ladder leads down into darkness. Stone stairs lead up."
        w = world(pair("A Hall", "A Gallery", "INDOORS", "INDOORS", low_text=text))
        self.assertEqual(kinds.way_of(w, "1", "up")["kind"], "stairs")

    def test_a_sentence_only_of_the_other_exit_is_left_to_it(self):
        rooms = pair("A Landing", "A Loft", "INDOORS", "INDOORS", "A ladder leads down to the cellar.")
        rooms["1"]["exits"]["down"] = way("3")
        rooms["3"] = room("A Cellar", "INDOORS", {"up": way("1")})
        got = kinds.way_of(world(rooms), "1", "up")
        self.assertEqual((got["kind"], got["origin"]), ("stairs", "terrain"))

    def test_holes_in_the_ground_are_never_a_hole_up(self):
        text = "There are lots of small holes burrowed in the ground here."
        up = kinds.way_of(world(pair("A Rock", "A Ledge", "HILLS", "HILLS", low_text=text)), "1", "up")
        self.assertFalse(up["kind"] == "hole" and up["origin"] == "words", up)
        down = kinds.way_of(world(pair("A Hollow", "A Rock", "HILLS", "HILLS", high_text=text)), "2", "down")
        self.assertEqual((down["kind"], down["origin"]), ("hole", "words"))

    def test_a_hole_said_without_a_side_is_still_a_hole_up(self):
        w = world(pair("A Pit", "A Ledge", "HILLS", "HILLS", "A narrow hole in the rock is the only way on."))
        self.assertEqual(kinds.way_of(w, "1", "up")["kind"], "hole")

    def test_a_hole_that_ends_a_compound_is_no_hole(self):
        rutted = "The road is rutted and full of pot-holes."
        rooms = pair("A Road", "A Bank", low_text=rutted, high_text=rutted)
        for rid, direction in (("1", "up"), ("2", "down")):
            self.assertEqual(kinds.way_of(world(rooms), rid, direction)["kind"], "slope")
        w = world(pair("A Cellar", "A Road", high_text=rutted + " A hole leads down."))
        self.assertEqual(kinds.way_of(w, "2", "down")["kind"], "hole")

    def test_a_kinds_word_that_begins_a_compound_names_no_way(self):
        for text in ("A well-worn floor.", "The ladder-maker works here.", "The rope lies by a crack-ridden wall."):
            got = kinds.way_of(world(pair("A Road", "A Bank", low_text=text)), "1", "up")
            self.assertEqual((got["kind"], got["origin"]), ("slope", "terrain"), text)

    def test_a_compound_that_is_the_thing_still_names_the_way(self):
        for text, kind in (("A round stone-trapdoor.", "trapdoor"), ("A mine-shaft.", "hole"), ("A dry well.", "hole"),
                           ("The road becomes a sheer drop-off.", "climb"), ("The cliff-side is bare.", "climb"),
                           ("A ladder-like web.", "ladder"), ("The cliff-like walls echo.", "climb")):
            got = kinds.way_of(world(pair("A Road", "A Bank", high_text=text)), "2", "down")
            self.assertEqual((got["kind"], got["origin"]), (kind, "words"), text)

    def test_several_cracks_are_a_surface_and_one_is_a_way(self):
        for text, want in (("Water seeps in through cracks in the walls.", "slope"), ("Countless crevices run through the rock.", "slope"),
                           ("There is a narrow crack in the rock.", "hole"), ("One of the cracks broadens into a tunnel above.", "hole")):
            self.assertEqual(kinds.way_of(world(pair("A Cave", "A Shelf", low_text=text)), "1", "up")["kind"], want, text)

    def test_a_door_or_flag_goes_before_words_that_only_speak_of_a_level_side(self):
        steep = "The western side is a sheer cliff."
        def got(text, flags=("EXIT",), door_name="", west=True):
            rooms = pair("A Bowl", "A Rim", low_text=text, up=way("2", flags, door_name), down=way("1", flags, door_name))
            if west:
                rooms["1"]["exits"]["west"] = way("3")
                rooms["3"] = room("A Bank", "FIELD", {"east": way("1")})
            found = kinds.way_of(world(rooms), "1", "up")
            return found["kind"], found["origin"]
        self.assertEqual(got(steep, ("EXIT", "DOOR"), "bushes"), ("hole", "door"))
        self.assertEqual(got(steep, ("EXIT", "CLIMB"))[1], "flag")
        self.assertEqual(got(steep + " A hole in the rock.", ("EXIT", "DOOR"), "bushes"), ("climb", "words"))
        self.assertEqual(got(steep), ("climb", "words"))
        self.assertEqual(got(steep, ("EXIT", "DOOR"), "bushes", west=False), ("climb", "words"))
        self.assertEqual(got("The western side is a sheer cliff going up.", ("EXIT", "DOOR"), "bushes"), ("climb", "words"))
        self.assertEqual(got("A ladder stands by the western wall.", ("EXIT", "DOOR"), "bushes"), ("ladder", "words"))

    def test_a_named_door_decides_without_words(self):
        w = world(pair("A Room", "An Attic", "INDOORS", "INDOORS", up=way("2", ("EXIT", "DOOR"), "trapdoor")))
        got = kinds.way_of(w, "1", "up")
        self.assertEqual((got["kind"], got["origin"]), ("trapdoor", "door"))

    def test_an_unnamed_door_is_a_trapdoor_indoors_and_a_hole_outside(self):
        inside = world(pair("A Room", "An Attic", "INDOORS", "INDOORS", up=way("2", ("EXIT", "DOOR"))))
        outside = world(pair("A Field", "A Ridge", "FIELD", "HILLS", up=way("2", ("EXIT", "DOOR"))))
        self.assertEqual(kinds.way_of(inside, "1", "up")["kind"], "trapdoor")
        self.assertEqual(kinds.way_of(outside, "1", "up")["kind"], "hole")

    def test_the_back_exit_lends_its_door(self):
        w = world(pair("A Room", "An Attic", "INDOORS", "INDOORS", down=way("1", ("EXIT", "DOOR"), "ladder")))
        got = kinds.way_of(w, "1", "up")
        self.assertEqual((got["kind"], got["door"]), ("ladder", True))

    def both(self, rooms, overlay=None):
        w = world(rooms, overlay)
        return kinds.way_of(w, "1", "up"), kinds.way_of(w, "2", "down")

    def test_two_names_of_one_door_are_one_kind_at_both_ends(self):
        for low, high, kind in (("ceiling", "pegs", "trapdoor"), ("pegs", "ceiling", "trapdoor"), ("ladder", "board", "ladder"),
                                ("board", "ladder", "ladder"), ("moss", "pegs", "hole"), ("trunk", "roots", "tree")):
            up, down = self.both(pair("A Cellar", "A Hut", "INDOORS", "INDOORS", up=way("2", ("EXIT", "DOOR"), low),
                                      down=way("1", ("EXIT", "DOOR"), high)))
            self.assertEqual((up["kind"], up["origin"]), (kind, "door"), (low, high))
            self.assertEqual({k: up[k] for k in ("kind", "said", "material", "origin", "evidence", "door")},
                             {k: down[k] for k in ("kind", "said", "material", "origin", "evidence", "door")}, (low, high))

    def test_the_words_of_either_end_stand_over_both_door_names(self):
        up, down = self.both(pair("A Cellar", "A Hut", "INDOORS", "INDOORS", high_text="Stone stairs lead down.",
                                  up=way("2", ("EXIT", "DOOR"), "ceiling"), down=way("1", ("EXIT", "DOOR"), "pegs")))
        self.assertEqual((up["kind"], down["kind"], up["origin"], down["origin"]), ("stairs", "stairs", "words", "words"))

    def test_a_flag_at_one_end_holds_for_both(self):
        for flag, field, value in (("CLIMB", "kind", "climb"), ("ROAD", "material", "stone")):
            for ends in ({"up": way("2", ("EXIT", flag))}, {"down": way("1", ("EXIT", flag))}):
                up, down = self.both(pair("A Ditch", "A Bank", **ends))
                self.assertEqual((up[field], down[field]), (value, value), (flag, ends))

    def test_two_hand_lines_for_one_way_give_one_kind(self):
        overlay = {"rooms": {"1": {"ways": {"up": "ladder"}}, "2": {"ways": {"down": "winding"}}}}
        up, down = self.both(pair("A Cellar", "A Hut", "INDOORS", "INDOORS"), overlay)
        self.assertEqual((up["kind"], down["kind"]), ("ladder", "ladder"))

    def test_a_drop_into_another_rooms_way_keeps_its_own_kind(self):
        rooms = pair("A Cellar", "A Hut", "INDOORS", "INDOORS", up=way("2", ("EXIT", "DOOR"), "ladder"), down=way("1", ("EXIT", "DOOR"), "board"))
        rooms["3"] = room("A Ledge", "INDOORS", {"down": way("1", ("EXIT", "DOOR"), "moss")})
        w = world(rooms, {"rooms": {"1": {"ways": {"up": "winding"}}}})
        drop, up, down = kinds.way_of(w, "3", "down"), kinds.way_of(w, "1", "up"), kinds.way_of(w, "2", "down")
        self.assertEqual((drop["kind"], drop["origin"]), ("hole", "door"))
        self.assertEqual((up["kind"], down["kind"], up["said"], down["said"]), ("winding", "winding", "ladder", "ladder"))

    def test_climb_flag_in_a_forest_is_a_tree(self):
        w = world(pair("A Glade", "A Bough", "FOREST", "FOREST", up=way("2", ("EXIT", "CLIMB"))))
        self.assertEqual(kinds.way_of(w, "1", "up")["kind"], "tree")
        tunnel = world(pair("A Glade", "A Tunnel", "FOREST", "TUNNEL", up=way("2", ("EXIT", "CLIMB"))))
        self.assertEqual(kinds.way_of(tunnel, "1", "up")["kind"], "climb")

    def test_terrain_default_when_nothing_is_said(self):
        self.assertEqual(kinds.way_of(world(pair("A", "B", "INDOORS", "INDOORS")), "1", "up")["kind"], "stairs")
        self.assertEqual(kinds.way_of(world(pair("A", "B", "TUNNEL", "TUNNEL")), "1", "up")["kind"], "slope")
        self.assertEqual(kinds.way_of(world(pair("A", "B", "FIELD", "HILLS")), "1", "up")["kind"], "slope")

    def test_both_ends_water_one_the_bottom(self):
        got = kinds.way_of(world(pair("The Bottom", "A Lake", "UNDERWATER", "WATER")), "1", "up")
        self.assertEqual((got["kind"], got["material"]), ("water", "earth"))

    def test_hand_kind_wins_and_keeps_what_was_said(self):
        w = world(pair("A Cellar", "A Kitchen", "INDOORS", "INDOORS", "A ladder leads up."), {"rooms": {"2": {"ways": {"down": "winding"}}}})
        got = kinds.way_of(w, "1", "up")
        self.assertEqual((got["kind"], got["said"], got["origin"]), ("winding", "ladder", "hand"))

    def test_a_hand_ledge_is_a_slope(self):
        w = world(pair("A Shelf", "A Ridge", "HILLS", "HILLS"), {"rooms": {"1": {"ways": {"up": "ledge"}}}})
        self.assertEqual(kinds.way_of(w, "1", "up")["kind"], "slope")

    def test_a_worked_slope_is_stone(self):
        plain = kinds.way_of(world(pair("A Slope", "A Ridge", "FIELD", "HILLS")), "1", "up")
        carved = kinds.way_of(world(pair("A Slope", "A Ridge", "FIELD", "HILLS", "The path rises up the hill, cut into the rock.")), "1", "up")
        built = kinds.way_of(world(pair("A Slope", "A Ridge", "FIELD", "HILLS"), layout={"1": {"space": "s", "family": "keep"}}), "1", "up")
        self.assertEqual(plain["material"], "rock")
        self.assertEqual((carved["kind"], carved["material"]), ("slope", "stone"))
        self.assertEqual(built["material"], "stone")

    def test_long_sentences_are_cut_in_the_evidence(self):
        text = "A ladder leads up " + "and on " * 40 + "to the loft."
        got = kinds.way_of(world(pair("A Barn", "A Loft", "INDOORS", "INDOORS", text)), "1", "up")
        self.assertIn("...”", got["evidence"])
        self.assertEqual(got["sentence"], text)

    def test_sentences_split_on_their_ends(self):
        self.assertEqual(words.way_sentences("One. Two!Three? Four; five\nsix"), ["One.", "Two!Three?", "Four;", "five six"])


class WayMaterials(unittest.TestCase):
    def material(self, rooms, overlay=None):
        return kinds.way_of(world(rooms, overlay), "1", "up")["material"]

    def test_the_said_material_nearest_the_ways_word_wins(self):
        self.assertEqual(self.material(pair("A Hall", "A Gallery", "INDOORS", "INDOORS", "Iron stairs rise beside the stone wall.")), "iron")
        self.assertEqual(self.material(pair("A Hall", "A Gallery", "INDOORS", "INDOORS", "Past the wooden door, stone stairs lead up.")), "stone")

    def test_a_ladder_is_wood_whatever_is_said_beside_it(self):
        self.assertEqual(self.material(pair("A Cellar", "A Kitchen", "INDOORS", "INDOORS", "An iron ladder leads up by the stone wall.")), "wood")

    def test_unsaid_stairs_are_what_the_walls_are_built_of(self):
        street = pair("A Street", "A Gallery", "CITY", "CITY")
        self.assertEqual(self.material(street), "stone")
        self.assertEqual(self.material(street, {"rooms": {"1": {"materials": {"walls": "timber"}}}}), "wood")
        self.assertEqual(self.material(street, {"rooms": {"2": {"materials": {"walls": "timber"}}}}), "wood")

    def test_masonry_without_walls_is_stone(self):
        house = pair("A Room", "A Loft", "INDOORS", "INDOORS")
        self.assertEqual(self.material(house), "wood")
        self.assertEqual(self.material(house, {"rooms": {"1": {"masonry": "worked"}}}), "stone")

    def test_stone_walls_at_either_end_beat_timber(self):
        rooms = pair("A Room", "A Loft", "INDOORS", "INDOORS")
        overlay = {"rooms": {"1": {"materials": {"walls": "timber"}}, "2": {"materials": {"walls": "dressed_stone"}}}}
        self.assertEqual(self.material(rooms, overlay), "stone")

    def test_an_unsaid_way_out_of_a_cave_is_the_caves_rock_unless_built_walls_are_read(self):
        cave = pair("A Cave", "A Higher Cave", "CAVERN", "CAVERN", "A narrow hole is the only way up.")
        self.assertEqual(self.material(cave, {"rooms": {"1": {"masonry": "worked"}}}), "rock")
        self.assertEqual(self.material(cave, {"rooms": {"1": {"materials": {"walls": "hewn_rock"}}}}), "rock")
        self.assertEqual(self.material(cave, {"rooms": {"1": {"materials": {"walls": "dressed_stone"}}}}), "stone")

    def test_stairs_the_words_name_in_a_cave_stay_stone(self):
        cave = pair("A Cave", "A Higher Cave", "CAVERN", "CAVERN", "Stairs lead up.")
        self.assertEqual(self.material(cave), "stone")

    def test_what_is_said_stands_over_the_walls(self):
        rooms = pair("A Street", "A Gallery", "CITY", "CITY", "Wooden stairs lead up.")
        self.assertEqual(self.material(rooms, {"rooms": {"1": {"materials": {"walls": "dressed_stone"}}}}), "wood")

    def test_stone_well_and_dressed_walls_yield_stone_while_natural_rock_keeps_rock(self):
        well = pair("Down in the Well", "A Water Well", "FIELD", "FIELD", "The walls of the well are made of white stone.")
        self.assertEqual(self.material(well), "stone")
        dressed = pair("A Pit", "A Yard", "FIELD", "FIELD", "A shaft opens above.")
        self.assertEqual(self.material(dressed, {"rooms": {"1": {"materials": {"walls": "dressed_stone"}}}}), "stone")
        cave = pair("A Cave", "A Ledge", "CAVERN", "CAVERN", "A narrow hole in the rock is the only way on.")
        self.assertEqual(self.material(cave, {"rooms": {"1": {"materials": {"walls": "living_rock"}, "masonry": "natural"}}}), "rock")
        cliff = pair("A Ledge", "A Peak", "HILLS", "HILLS", "A steep rock face rises above.")
        self.assertEqual(self.material(cliff), "rock")
        timber = pair("A Shaft", "A Clearing", "FIELD", "FIELD", "A timber shaft leads up.")
        self.assertEqual(self.material(timber), "wood")
        rocky_slope = pair("A Bank", "A Ridge", "FIELD", "FIELD", "A rocky slope leads up.")
        self.assertEqual(self.material(rocky_slope), "rock")


if __name__ == "__main__":
    unittest.main()
