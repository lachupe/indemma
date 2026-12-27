"""MAPEDIT.1449: a way into the Elven Hunting Camp shows a fenced camp of tents, its one gap towards the room it is entered from."""
import json
import os
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CAMP = "res://assets/props/meshy-icons/Tent_Camp_Eregion.glb"
GAP_OFF_FRONT = 270.0
BEARINGS = {"north": 0.0, "east": 90.0, "south": 180.0, "west": 270.0}
CAMP_ENTRANCE = "mume:1496424 north"


def hand_portals():
    with open(os.path.join(ROOT, "data", "overlays", "layout_hand.json"), encoding="utf-8") as handle:
        spaces = json.load(handle)["spaces"]
    for space in spaces.values():
        for key, portal in (space.get("portals") or {}).items():
            yield key, {"model": space["model"], **portal} if "model" in space else portal


class CampWayTest(unittest.TestCase):
    def test_the_camp_entrance_draws_a_fenced_camp(self):
        self.assertEqual(CAMP, dict(hand_portals())[CAMP_ENTRANCE].get("model"))

    def test_a_camp_turns_its_gap_to_the_room_it_is_entered_from(self):
        for key, portal in hand_portals():
            if portal.get("model") == CAMP and "facing" in portal:
                back = (BEARINGS[key.split()[1]] + 180.0) % 360.0
                self.assertEqual(back, (portal["facing"] + GAP_OFF_FRONT) % 360.0, key)


if __name__ == "__main__":
    unittest.main()
