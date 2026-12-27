"""A built room of a local frame is built where its sides are laid (FIX.1917): the set comes from the bake's room facts, not from the rooms of the world's
land, and reaches the frame through side_frames.lay_all(), the call the side step makes. Made-up rooms.

    python3 -m unittest tests.test_built_frames
"""
import tempfile
import unittest
from unittest import mock

from bake.coarse_plan import plan_world as pw
from bake.edges import edge_pieces
from bake.inputs import earthworks_spec, hillside_spec
from bake.land import landform_field
from bake.side_pieces import frame_land
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_frames as sf
from bake.side_plan import side_hand
from bake.side_pieces import side_kits as sk
from bake.side_pieces import side_open
from tests.test_side_kits import closed


def row(storey, floor, sky):
    return [-0.5, -0.5, 1.0, 1.0, storey, floor, 1.0, "kkkk", sky, "HILLS", "", ""]


def room(floor, name):
    return {"x": 0, "y": 0, "z": 0, "terrain": "HILLS", "region": "r", "area": "a", "floor": floor, "text": "", "name": name, "sky": "open"}


def laid(built):
    rows = {"low": row(0, 0.0, "roofed"), "top": row(0, 4.0, "open")}
    edges = [closed("top", side, outdoors_a=True) for side in ("north", "east", "south", "west")]
    table = {"frames": {"space:house": {"rooms": rows}}, "edges": edges, "world": {}, "schema": edge_pieces.SCHEMA}
    world = {"rooms": {}, "built_rooms": frozenset(built), "town_edge": {}}
    side_open.mark_built(world["rooms"], world["built_rooms"])
    frame = pw.make_world({"low": room(0.0, "A Dark Cellar"), "top": room(4.0, "A Flat Top")})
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

    def test_a_built_room_over_another_takes_no_course_of_the_land(self):
        by_land = [kind for kind in laid(()).values() if kind not in (None, sk.KIT) + tuple(sc.BUILT)]
        self.assertTrue(by_land, "the made-up room takes no course of the land, so the next check would say nothing")
        for key, kind in laid({"top"}).items():
            self.assertIn(kind, (None, sk.KIT) + tuple(sc.BUILT), key)


if __name__ == "__main__":
    unittest.main()
