import os
import sys
import unittest
from types import SimpleNamespace

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.edge_land import answers  # noqa: E402
from bake.layout_py import layout_facts  # noqa: E402
from bake.layout_py.godot_values import GodotObject, Vector2i, Vector3i  # noqa: E402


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
