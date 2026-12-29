import json
import unittest
from types import SimpleNamespace

from bake.layout_py import overlay_check, water_flow

ROOM = "mume:15222853"


class RiverPassagePaceTest(unittest.TestCase):
    def test_hand_pace_beats_the_reading(self):
        with open("data/overlays/layout_hand.json") as handle:
            hand = json.load(handle)
        entry = hand["rooms"][ROOM]
        self.assertTrue(overlay_check.valid_water_pace(entry["water_pace"]))
        catalogue = SimpleNamespace(rooms={ROOM: object()})
        overlay = SimpleNamespace(data={"rooms": {ROOM: entry}})
        self.assertEqual(water_flow.paces(catalogue, overlay), {ROOM: 1.8})

    def test_hand_pace_is_for_this_room_only(self):
        with open("data/overlays/layout_hand.json") as handle:
            hand = json.load(handle)
        held = [k for k, v in hand["rooms"].items() if "water_pace" in v]
        self.assertEqual(held, [ROOM])


if __name__ == "__main__":
    unittest.main()
