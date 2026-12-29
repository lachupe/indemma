import os
import sys
import unittest
from types import SimpleNamespace
from typing import ClassVar
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.edge_land import answers  # noqa: E402
from bake.layout_py import layout_facts  # noqa: E402
from bake.layout_py.godot_values import GodotObject, Vector2i, Vector3i  # noqa: E402
from bake.room_rules import wall_kits  # noqa: E402
from bake.room_rules.room_facts import reads  # noqa: E402


class Sky:
    def __init__(self, indoor):
        self.inside = indoor

    def indoor(self, rid):
        return rid in self.inside


class Overlay:
    def __init__(self, regions, region):
        self.data = {"regions": regions}
        self.region = region

    def region_of(self, catalogue, rid):
        return self.region.get(rid, "")


class Fields:
    def __init__(self, terrain):
        self.terrain = terrain

    def field(self, rid, key, fallback=""):
        return self.terrain[rid]


class Reads:
    def __init__(self, terrain):
        self.catalogue = Fields(terrain)


class World:
    def __init__(self, regions, region, indoor=()):
        self.overlay = Overlay(regions, region)
        self.catalogue = None
        self.sky = Sky(set(indoor))


def facts(rooms, regions, region, indoor=()):
    entries = {rid: {"map_position_enu": [x, y, z]} for rid, (_, x, y, z) in rooms.items()}
    layout = GodotObject("MapLayout", {"rooms": entries, "frames": GodotObject("LayoutFrames", {"frame_of": {}}),
                                       "places": GodotObject("RoomPlaces", {"local": {}})})
    catalogue = GodotObject("MapCatalogue", {"rooms": entries})
    terrain = {rid: room[0] for rid, room in rooms.items()}
    return layout_facts.Facts(Reads(terrain), World(regions, region, indoor), catalogue, None, layout)


class ALegendsHomeInAPlace(unittest.TestCase):
    TABLE: ClassVar[dict] = {"schema": 1, "retired": {"families": [], "kept_people": [], "natural": {}, "kits": {}, "looks": {}, "rules": [], "aged": []}, "roofed": {"elven": "elven_house"}, "places": {"space:town": {"elven_house": "white"}}, "streets": {},
             "kits": {"elven": {"base": "worked"}, "elven_house": {"base": "worked"}, "white": {"base": "worked"}}}

    def kit(self, patch, around, hand=None):
        return self.house(patch, around, hand)["kit"]

    def house(self, patch, around, hand=None, words=""):
        world = SimpleNamespace(resolve=lambda rid: patch, people=SimpleNamespace(kit_culture=lambda rid: "elven"),
                                overlay=SimpleNamespace(data={"rooms": hand or {}}), facts=reads.Poured(),
                                sky=SimpleNamespace(look_sky=lambda rid: "roofed"), up_a_tree=lambda rid: False,
                                catalogue=SimpleNamespace(rooms={}, name=lambda rid: "", field=lambda rid, name, fallback="": {"terrain": "INDOORS", "description": words}.get(name, fallback)),
                                layout=SimpleNamespace(spaces_round=lambda rid: ["space:home", *around], house=lambda rid: [rid],
                                                       space_of=lambda rid: "space:home", frame_of=lambda rid: "space:home", space_walls=lambda rid: ""))
        f = SimpleNamespace(w=world, layout=SimpleNamespace(rooms={}), catalogue=SimpleNamespace(rooms={"in": {}, "street": {}}))
        with mock.patch.object(wall_kits, "table", return_value=self.TABLE), \
                mock.patch.object(layout_facts.space_schema, "front_into", return_value="in"), \
                mock.patch.object(layout_facts.space_schema, "front_room", return_value="street"), \
                mock.patch.object(layout_facts.ml, "terrain_of", return_value="INDOORS"), \
                mock.patch.object(layout_facts.map_buildings, "roof_facts", return_value={}):
            return layout_facts.legend_house(f, {"front": {"dir": "north"}})

    def test_its_house_wears_the_kit_of_the_place_as_its_rooms_do(self):
        self.assertEqual(self.kit({"wall_kit": "elven"}, ["space:town"]), "white")
        self.assertEqual(self.kit({"wall_kit": "elven"}, ["space:elsewhere"]), "elven_house")

    def test_a_home_built_of_wood_is_wooden_from_the_street_too(self):
        table = dict(self.TABLE, kits=dict(self.TABLE["kits"], white={"base": "worked", "inside": "panel"}))
        wood = {"materials": {"walls": "timber", "how": {"walls": "stated"}}}
        with mock.patch.object(self.__class__, "TABLE", table):
            self.assertEqual(self.house(wood, ["space:town"], words="The cottage is made of wooden beams.")["look"], "timber")
            self.assertEqual(self.house(wood, ["space:town"], words="Oak panels line the walls.")["look"], "")

    def test_its_own_words_and_the_hand_keep_theirs(self):
        brick = {"wall_kit": "elven", "materials": {"walls": "brick", "how": {"walls": "desc"}}}
        self.assertEqual(self.kit(brick, ["space:town"]), "elven_house")
        self.assertEqual(self.kit({"wall_kit": "elven"}, ["space:town"], {"in": {"wall_kit": "elven"}}), "elven_house")


class TownStoreys(unittest.TestCase):
    def setUp(self):
        points = {"top": Vector3i(-1, 0, 1), "foot": Vector3i(0, 0, 0), "street": Vector3i(2, 0, 0)}
        rooms = {rid: {"fields": {"terrain": ["ROAD" if rid == "street" else "FIELD"]}, "exits": {}} for rid in points}
        rooms["top"]["exits"]["down"] = {"outgoing": ["foot"], "flags": ["EXIT"]}
        rooms["foot"]["exits"]["up"] = {"outgoing": ["top"], "flags": ["EXIT"]}
        frame = SimpleNamespace(frame_of=dict.fromkeys(points, "town"), cells={"town": {point: [rid] for rid, point in points.items()}},
                                spaces={"town": {}})
        self.layout = SimpleNamespace(rooms=rooms, frames=frame, places=SimpleNamespace(local=points),
                                      rects=SimpleNamespace(realised={}, centres={}, sizes={}))
        self.f = SimpleNamespace(layout=self.layout, catalogue=SimpleNamespace(rooms=rooms), sky=lambda rid: "open")

    def test_an_offset_upper_room_stays_with_its_town_stair(self):
        self.assertEqual(layout_facts.town_base(self.f, "town", 1), 0)

    def test_no_bridge_to_a_different_frame_one_way_drop_or_underground_room(self):
        self.layout.frames.frame_of["foot"] = "elsewhere"
        self.assertEqual(layout_facts.town_base(self.f, "town", 1), 1)
        self.layout.frames.frame_of["foot"] = "town"
        self.f.sky = lambda rid: "underground" if rid == "foot" else "open"
        self.assertEqual(layout_facts.town_base(self.f, "town", 1), 1)
        self.f.sky = lambda rid: "open"
        self.layout.rooms["foot"]["exits"].clear()
        self.assertEqual(layout_facts.town_base(self.f, "town", 1), 1)


class ForestSeeds(unittest.TestCase):
    def test_seeds_gather_by_cell_and_voters_leave_seeded_cells(self):
        f = facts({"1": ("FOREST", 0, 0, 0), "2": ("FOREST", 0, 0, 0), "3": ("FIELD", 1, 0, 0), "4": ("FIELD", 0, 0, 0)},
                  {"wood": {"filler": {"seeds": ["FOREST"]}}}, {"1": "wood", "2": "wood", "3": "wood", "4": "wood"})
        found = layout_facts.forest(f)
        self.assertEqual(found["seeds"], {Vector2i(0, 0): ["wood", 0, ["1", "2"]]})
        self.assertEqual(found["voters"], [Vector2i(1, 0)])
        self.assertEqual(found["hills"], [])

    def test_a_region_without_a_filler_seeds_nothing_and_an_indoor_city_does_not_vote(self):
        f = facts({"1": ("FOREST", 0, 0, 0), "2": ("CITY", 2, 0, 0), "3": ("HILLS", 5, 5, 0)}, {"plain": {}}, {"1": "plain"}, indoor=("2",))
        found = layout_facts.forest(f)
        self.assertEqual(found["seeds"], {})
        self.assertEqual(found["voters"], [Vector2i(5, 5)])
        self.assertEqual(found["hills"], [])

    def test_hills_in_a_filled_region_mark_their_ring(self):
        f = facts({"1": ("HILLS", 4, 4, 0)}, {"wood": {"filler": {"seeds": ["FOREST"]}}}, {"1": "wood"})
        self.assertEqual(len(layout_facts.forest(f)["hills"]), 9)


class FaceQuestions(unittest.TestCase):
    def test_a_face_question_names_a_room_and_a_side(self):
        self.assertEqual(answers.parse_face("face|123|2|0"), ("123", 2))
        for wrong in ("face|123|x|0", "bank|1|2", "face|1|2"):
            with self.assertRaises(answers.NotAQuestion):
                answers.parse_face(wrong)


if __name__ == "__main__":
    unittest.main()
