import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tests")]

from bake.edges import portal_look, portals
from test_edges_portals import SPACE, emitted, entered_world, row

TOWN = "bree"
ROUGH = ({"type": "hut", "culture": "mannish"},
         {"type": "hut", "culture": "mannish", "words": "a ramshackle shanty of spare wood scraps"},
         {"type": "house", "words": "walls of branches packed with dried mud"},
         {"type": "house", "words": "a primitive dwelling"},
         {"type": "village", "sites": [{"type": "hut"}]})
TOWN_BUILT = ({"type": "house", "culture": "mannish", "words": "a timbered dwelling on a muddy street"},
              {"type": "village", "words": "a village with a hut behind its houses", "sites": [{"type": "house"}, {"type": "hut"}]},
              {})


def way_in_model(reading, region=TOWN, icon="house", icon_by=""):
    way_in = row()
    way_in["into"].update(icon=icon, name="Inside", icon_by=icon_by)
    step = entered_world(rows={"1": [way_in]})
    step.instance_readings = {SPACE: reading}
    with mock.patch.object(portal_look, "installed", return_value=[]), \
            mock.patch.object(portals.p, "region_around", return_value=region):
        return emitted(step)["1:east|2:west"]["portal"]["entrance_model"]


class AHutIsNoTownHouse(unittest.TestCase):
    def test_a_building_read_as_rough_never_takes_the_towns_house(self):
        for reading in ROUGH:
            for icon in ("house", "hut"):
                for icon_by in ("", "hand"):
                    self.assertEqual(way_in_model(reading, icon=icon, icon_by=icon_by), "cabin", (reading, icon, icon_by))

    def test_a_house_of_the_town_keeps_its_cottage(self):
        for reading in TOWN_BUILT:
            self.assertEqual(way_in_model(reading), "cottage", reading)

    def test_a_land_with_its_own_house_keeps_it(self):
        self.assertEqual(way_in_model({"type": "hut"}, region="dunland"), "dunland_house")


if __name__ == "__main__":
    unittest.main()
