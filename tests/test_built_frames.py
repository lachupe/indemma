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
from bake.side_pieces import frame_land, side_open, side_rise
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_frames as sf
from bake.side_pieces import side_kits as sk
from bake.side_plan import side_hand
from tests.test_side_kits import closed


def row(storey, floor, sky):
    return [-0.5, -0.5, 1.0, 1.0, storey, floor, 1.0, "kkkk", sky, "HILLS", "", ""]


def room(floor, name, text=""):
    return {"x": 0, "y": 0, "z": 0, "terrain": "HILLS", "region": "r", "area": "a", "floor": floor, "text": text, "name": name, "sky": "open"}


def laid(built, text=""):
    rows = {"low": row(0, 0.0, "roofed"), "top": row(1, 4.0, "open")}
    edges = [closed("top", side, outdoors_a=True) for side in ("north", "east", "south", "west")]
    table = {"frames": {"space:house": {"rooms": rows}}, "edges": edges, "world": {}, "schema": edge_pieces.SCHEMA}
    world = {"rooms": {}, "built_rooms": frozenset(built), "town_edge": {}}
    side_open.mark_built(world["rooms"], world["built_rooms"])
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
    return {e["key"]: records.get(e["key"], {}).get("blocker") for e in edges}


class BuiltRoomOfAFrame(unittest.TestCase):

    def test_a_built_room_over_another_takes_an_edge_of_the_building(self):
        by_land = [kind for kind in laid(()).values() if kind not in (None, sk.KIT) + tuple(sc.BUILT)]
        self.assertTrue(by_land, "the made-up room takes no course of the land, so the next check would say nothing")
        for key, kind in laid({"top"}).items():
            self.assertEqual(kind, sk.KIT, key)

    def test_a_room_inside_a_hollow_tree_is_not_a_roof(self):
        kinds = laid({"top"}, "You are inside the hollow of a great tree, under the sky.")
        self.assertNotIn(sk.KIT, kinds.values())


class RoofRoom(unittest.TestCase):

    def world(self, sky="open", deck=1, **more):
        return {"rooms": {"top": dict({"built": True, "sky": sky, "deck": deck, "text": ""}, **more)}}

    def test_built_open_and_drawn_over_a_room(self):
        self.assertTrue(bl.roof_room(self.world(), "top"))
        self.assertFalse(bl.roof_room(self.world(deck=0), "top"))
        self.assertFalse(bl.roof_room(self.world(sky="underground"), "top"))
        self.assertFalse(bl.roof_room(self.world(built=False), "top"))
        self.assertFalse(bl.roof_room(self.world(undrawn=True), "top"))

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

    def test_only_the_clause_about_elsewhere_is_dropped(self):
        text = "A railing of polished steel surrounds the patio, and below you can see the courtyard."
        for side in ("north", "east", "south", "west"):
            self.assertIsNotNone(bl.edge_named(text, side)[0], side)
        self.assertIsNotNone(bl.edge_named("A stone railing runs round the roof, while far below the river flows.", "north")[0])

    def test_a_view_to_the_wilderness_names_no_side(self):
        text = "There is an iron fence, with a view of the eastern wilderness."
        self.assertEqual(bl.edge_named(text, "west")[0], "iron")


if __name__ == "__main__":
    unittest.main()
