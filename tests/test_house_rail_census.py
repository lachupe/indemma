import gzip
import json
import os
import tempfile
import unittest
from unittest import mock

from tools import house_census
from tools.house_census import wall_meshes


class BuildingEnvelope(unittest.TestCase):
    def test_platform_rails_leave_the_outlook_open_but_a_wall_still_counts(self):
        rail = "kit:house_parts/woodsman/rail"
        wall = "kit:house_parts/woodsman/wall"
        self.assertEqual(wall_meshes([rail, rail + ":m", wall, wall + ":m"]).tolist(), [False, False, True, True])


class CensusExtras(unittest.TestCase):
    def test_a_world_with_no_room_drawn_small_and_no_stood_front_still_reports(self):
        with tempfile.TemporaryDirectory() as world:
            for name, doc in (("heights", {"rooms": {}}), ("sites", {"sites": {}}), ("mouth_seats", {"buildings": {}}), ("surface", {"sockets": {"list": []}})):
                with open(os.path.join(world, name + ".json"), "w", encoding="utf-8") as handle:
                    json.dump(doc, handle)
            with gzip.open(os.path.join(world, "edges.json.gz"), "wt", encoding="utf-8") as handle:
                json.dump({"world": {}}, handle)
            with mock.patch.object(house_census.mapxml, "rooms_of", return_value=[]), mock.patch.object(house_census.found_layer, "load", return_value={"bake": {"spaces": {}}}):
                lines = house_census.extras([], world, "", "")
        self.assertIn("in its room: no rooms drawn", lines)
        self.assertIn("stood building fronts: 0", lines)
