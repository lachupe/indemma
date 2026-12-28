"""A built room of a local frame is built where its sides are laid (FIX.1917): the set comes from the bake's room facts, not from the rooms of the world's
land, and reaches the frame through side_frames.lay_all(), the call the side step makes. A built open room over another room is closed by an edge of the
building, never by a bank of the land (battlements.roof_edge()). Made-up rooms.

    python3 -m unittest tests.test_built_frames
"""
import tempfile
import unittest
from unittest import mock

from bake.coarse_plan import plan_world as pw
from bake.edges import edge_pieces
from bake.inputs import earthworks_spec, hillside_spec
from bake.land import landform_field
from bake.side_pieces import battlements as bl
from bake.side_pieces import frame_land, side_open, side_pieces, side_rise
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_frames as sf
from bake.side_pieces import side_kits as sk
from bake.side_plan import side_hand
from tests.test_side_kits import closed


def row(storey, floor, sky):
    return [-0.5, -0.5, 1.0, 1.0, storey, floor, 1.0, "kkkk", sky, "HILLS", "", ""]


def room(floor, name, text=""):
    return {"x": 0, "y": 0, "z": 0, "terrain": "HILLS", "region": "r", "area": "a", "floor": floor, "text": text, "name": name, "sky": "open"}


def laid(built, text="", ground=False, whole=False):
    rows = {"low": row(0, 0.0, "roofed"), "top": row(0 if ground else 1, 4.0, "open")}
    edges = [closed("top", side, outdoors_a=True) for side in ("north", "east", "south", "west")]
    table = {"frames": {"space:house": {"rooms": rows}}, "edges": edges, "world": {}, "schema": edge_pieces.SCHEMA}
    marks = {rid: built[rid] if isinstance(built[rid], dict) else dict({"built": True}, stands_on=built[rid]) for rid in built}
    world = {"rooms": {}, "room_marks": marks, "town_edge": {}}
    side_open.mark_rooms(world["rooms"], world["room_marks"])
    frame = pw.make_world({"low": room(0.0, "A Dark Cellar"), "top": room(4.0, "A Flat Top", text)})
    result = {"interface": [], "pieces": {}, "ways": {}}
    with tempfile.TemporaryDirectory() as empty, \
            mock.patch.object(pw, "load_world", return_value=frame), \
            mock.patch.object(landform_field, "hill_and_dry", return_value=(set(), set())), \
            mock.patch.object(side_hand, "hand_sides", return_value={}), \
            mock.patch.object(side_hand, "sea_cliffs", return_value=set()), \
            mock.patch.object(earthworks_spec, "on_map", return_value={}), \
            mock.patch.object(hillside_spec, "on_map", return_value={}), \
            mock.patch.object(frame_land, "run", return_value={}), \
            mock.patch.object(frame_land, "dike_faults", return_value=[]):
        frames = sf.lay_all("map.xml", table, empty, result, world, {}, edges, (empty, empty), None)
    records = {}
    for f in frames:
        for held in ("composed", "sides"):
            records.update(f["result"].get(held) or {})
    return {e["key"]: records.get(e["key"], {}) if whole else records.get(e["key"], {}).get("blocker") for e in edges}


class BuiltRoomOfAFrame(unittest.TestCase):

    def test_a_built_room_over_another_takes_an_edge_of_the_building(self):
        by_land = [kind for kind in laid({}).values() if kind not in (None, sk.KIT) + tuple(sc.BUILT)]
        self.assertTrue(by_land, "the made-up room takes no course of the land, so the next check would say nothing")
        for key, kind in laid({"top": ""}).items():
            self.assertEqual(kind, sk.KIT, key)

    def test_a_room_inside_a_hollow_tree_is_not_a_roof(self):
        kinds = laid({"top": ""}, "You are inside the hollow of a great tree, under the sky.")
        self.assertNotIn(sk.KIT, kinds.values())


    def test_a_room_recorded_as_standing_on_something_built_needs_no_room_below(self):
        for mark in ("tree", {"stands_on": "tree"}):
            for key, record in laid({"top": mark}, ground=True, whole=True).items():
                self.assertEqual((record.get("blocker"), record["faces"]["a"].get("crest")), (sk.KIT, "wood_rail"), key)


class EdgeOfAPlaceWithItsOwnCrest(unittest.TestCase):

    def edge(self, facts, text="", **room):
        what, sentence = bl.edge_named(text, "north")
        return bl.edge_facts(dict(bl.PLAIN_FACTS, **facts), what, sentence, dict({"name": "Northern Wall", "text": text, "stands_on": "building"}, **room))

    def test_an_earth_wall_top_keeps_its_turf_crest_on_every_upper_edge(self):
        mark = side_pieces.room_mark({"built": True, "earth_wall_top": True})
        for key, record in laid({"top": mark}, ground=True, whole=True).items():
            self.assertEqual((record.get("blocker"), record["faces"]["a"].get("crest")), (sk.KIT, bl.EARTH_CREST), key)

    def test_a_wall_the_words_only_speak_of_keeps_the_crest(self):
        edge = self.edge({}, "Broad and high, the impressive wall surrounding the city allows a few elves to walk abreast.", earth_wall_top=True)
        self.assertEqual((edge.get("crest"), edge.get("low")), (bl.EARTH_CREST, sk.CRESTS[bl.EARTH_CREST][1]))

    def test_a_face_keeps_the_crest_it_came_with(self):
        self.assertEqual(self.edge({"crest": "rivendell_rail", "low": 1.0}).get("crest"), "rivendell_rail")

    def test_an_edge_the_words_name_wins_over_the_place(self):
        self.assertIsNone(self.edge({}, "Battlements line the north side.", earth_wall_top=True).get("crest"))
        self.assertIsNone(self.edge({}, "A low stone wall runs along the walk.", earth_wall_top=True).get("crest"))

    def test_a_place_that_gives_no_crest_takes_the_plain_edge(self):
        edge = self.edge({})
        self.assertEqual((edge.get("crest"), edge.get("low")), (None, bl.PARAPET_LOW))

    def test_another_sides_crest_does_not_travel_with_the_rooms_material(self):
        world = {"storey_edges": [{"key": "k", "a": "top", "kit_a": dict(bl.PLAIN_FACTS, crest="wood_rail", low=1.0)}]}
        self.assertNotIn("crest", bl.material(world, "top"))


class TimberEdge(unittest.TestCase):

    def edge(self, stands_on, text=""):
        what, sentence = bl.edge_named(text, "north")
        return bl.edge_facts(dict(bl.PLAIN_FACTS), what, sentence, {"name": "A Deck", "text": text, "stands_on": stands_on})

    def test_a_tree_platform_and_a_ship_deck_take_a_wooden_rail_and_a_tower_does_not(self):
        rail = bl.CRESTS_OF["wood_rail"]
        self.assertEqual(self.edge("tree").get("crest"), rail)
        self.assertEqual(self.edge("ship").get("crest"), rail)
        self.assertIsNone(self.edge("building").get("crest"))

    def test_words_that_say_there_is_no_rail_give_no_rail(self):
        for text in ("A small platform without any railing sits in the branches.", "This white platform is not encircled by any rail."):
            edge = self.edge("tree", text)
            self.assertEqual((edge.get("crest"), edge.get("low")), (None, bl.KERB_LOW), text)

    def test_an_edge_the_words_name_wins_over_the_timber(self):
        self.assertIsNone(self.edge("ship", "A low stone wall runs round the deck.").get("crest"))


def named(text):
    return {side: bl.edge_named(text, side)[0] for side in ("north", "east", "south", "west")}


class RoofWords(unittest.TestCase):

    def test_handrails_guardrails_and_rails_are_rails_and_an_excepted_side_has_none(self):
        text = "The tower consists of a flat wooden top, with waist-high handrails on all sides but the west, where a rope ladder dangles down."
        self.assertEqual(named(text), {"north": "wood_rail", "east": "wood_rail", "south": "wood_rail", "west": "low"})
        for text in ("A semi-circular stone platform is lined with a cast iron guardrail.", "Two doors open out to a balcony with guardrails of cast iron."):
            self.assertEqual(set(named(text).values()), {"iron"}, text)
        for text in ("Along the platform and the bridges are rails of soft wood.", "The wooden rail along the platform disappears."):
            self.assertEqual(set(named(text).values()), {"wood_rail"}, text)

    def test_words_that_deny_a_wall_or_a_rail_give_the_kerb(self):
        for text in ("This light platform was built on a junction of two branches and has no walls or railing.",
                     "No wall protects the unwary as this is a working platform."):
            self.assertEqual(set(named(text).values()), {"low"}, text)

    def test_a_side_whose_wall_is_gone_takes_no_parapet(self):
        self.assertEqual(named("The southern wall is gone entirely giving a view. The eastern wall stands entirely intact."),
                         {"north": None, "east": None, "south": "low", "west": None})
        self.assertEqual(named("Two of this chamber's walls are completely gone as well. The remaining walls, south and west, are piles of granite."),
                         {"north": "low", "east": "low", "south": None, "west": None})

    def test_a_far_view_drops_its_clause_not_the_rail_beside_it(self):
        text = "A railing of polished steel surrounds the patio, and below you can see the courtyard."
        self.assertEqual(set(named(text).values()), {"iron"})

    def test_a_wall_that_protects_or_surrounds_the_floor_takes_the_parapet(self):
        room = {"name": "The Coastal Path", "text": "", "stands_on": "building"}
        for text in ("The path follows the cliff, its edge protected from a white wall.", "A white wall provides some protection from the wind.",
                     "Towering walls surround you on all sides."):
            what, sentence = bl.edge_named(text, "south")
            self.assertEqual(bl.edge_facts(dict(bl.PLAIN_FACTS), what, sentence, room).get("low"), bl.PARAPET_LOW, text)

    def test_windows_that_view_the_surrounding_land_are_no_wall_at_the_edge(self):
        self.assertEqual(set(named("Large windows in the east and west walls give a view of the surrounding willows.").values()), {None})

    def test_no_wall_and_not_even_a_rail_is_a_denial_on_the_side_it_names(self):
        self.assertEqual(named("The flet has no wall on the western side, not even a rail.")["west"], "low")
        self.assertEqual(set(named("The platform has no walls or ceiling, only leaves.").values()), {"low"})

    def test_only_a_fortification_takes_the_parapet_where_the_words_name_no_edge(self):
        for name, quote, low in (("The Top of the Cairn", "flat top of the structure", bl.KERB_LOW),
                                 ("Top of Kiln", "on top of the tower-like structure", bl.KERB_LOW),
                                 ("Top of a Tower", "", bl.PARAPET_LOW),
                                 ("An Abandoned Watchtower", "", bl.PARAPET_LOW),
                                 ("Vaulted Belfry", "this vaulted tower once held a bell", bl.PARAPET_LOW),
                                 ("Northern Battlements", "", bl.PARAPET_LOW),
                                 ("Ornate Balcony", "", bl.PARAPET_LOW),
                                 ("Western Wall", "", bl.PARAPET_LOW),
                                 ("Wall above the Gates", "", bl.PARAPET_LOW),
                                 ("On the Castle Walls", "", bl.PARAPET_LOW),
                                 ("Above the Gate", "", bl.PARAPET_LOW),
                                 ("Before the Watchtower", "", bl.KERB_LOW),
                                 ("Landing on the Western Wall of a Column Hall", "", bl.KERB_LOW)):
            room = {"name": name, "text": "", "stands_on": "building", "stands_on_quote": quote}
            self.assertEqual(bl.edge_facts(dict(bl.PLAIN_FACTS), None, "", room).get("low"), low, name)


class RoofRoom(unittest.TestCase):

    def world(self, sky="open", deck=1, **more):
        return {"rooms": {"top": dict({"built": True, "sky": sky, "deck": deck, "text": ""}, **more)}}

    def test_built_open_and_drawn_over_a_room(self):
        self.assertTrue(bl.roof_room(self.world(), "top"))
        self.assertFalse(bl.roof_room(self.world(deck=0), "top"))
        self.assertFalse(bl.roof_room(self.world(sky="underground"), "top"))
        self.assertFalse(bl.roof_room(self.world(built=False), "top"))
        self.assertFalse(bl.roof_room(self.world(undrawn=True), "top"))

    def test_a_room_recorded_as_standing_on_something_built_is_a_roof_with_nothing_under_it(self):
        self.assertTrue(bl.roof_room(self.world(deck=0, stands_on="tree"), "top"))
        self.assertFalse(bl.roof_room(self.world(deck=0, stands_on=""), "top"))
        self.assertTrue(bl.roof_room(self.world(deck=0, built=False, stands_on="tree"), "top"))
        self.assertFalse(bl.roof_room(self.world(built=False, stands_on=""), "top"))

    def test_a_roof_is_not_open_land(self):
        edge, record = {"a": "top", "kind": "closed"}, {"blocker": "drystone_wall"}
        roof = side_rise.look_of(self.world(), edge, record, None, None, ("FIELD",))
        land = side_rise.look_of(self.world(deck=0), edge, record, None, None, ("FIELD",))
        self.assertFalse(roof["open"])
        self.assertTrue(land["open"])


class EdgeWords(unittest.TestCase):

    def test_an_edge_named_without_a_direction_runs_round_every_side(self):
        for side in ("north", "east", "south", "west"):
            self.assertEqual(bl.edge_named("A stone railing runs round the floor.", side)[0], "stone_rail")

    def test_a_named_direction_keeps_its_piece_to_that_side(self):
        text = "Battlements line the north side. A fence has been built at the edges."
        self.assertEqual(bl.edge_named(text, "north")[0], "run")
        self.assertEqual(bl.edge_named(text, "south")[0], "wood_rail")

    def test_a_platforms_name_says_what_it_is_made_of(self):
        facts = bl.edge_facts(bl.PLAIN_FACTS, None, "", {"name": "Wooden Platform", "text": ""})
        self.assertEqual(facts.get("crest"), "wood_rail")

    def test_an_edge_seen_in_the_distance_names_no_side(self):
        self.assertIsNone(bl.edge_named("Battlements can be seen in the distance.", "north")[0])

    def test_a_view_to_the_wilderness_names_no_side(self):
        text = "There is an iron fence, with a view of the eastern wilderness."
        self.assertEqual(bl.edge_named(text, "west")[0], "iron")


if __name__ == "__main__":
    unittest.main()
