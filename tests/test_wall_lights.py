import json
import unittest
from pathlib import Path

READINGS = Path(__file__).resolve().parents[1] / "data" / "overlays" / "readings.json"
MADE_FOR_A_WALL = ("torch", "wall_lantern")


class WallLights(unittest.TestCase):
    def test_a_light_made_for_a_wall_hangs_over_the_floor(self):
        rooms = json.loads(READINGS.read_text(encoding="utf-8"))["rooms"]
        lights = [(key, item) for key, room in rooms.items() for item in room.get("hand", ())
                  if item.get("prop") in MADE_FOR_A_WALL and item.get("anchor") == "wall"]
        self.assertEqual({item["prop"] for _key, item in lights}, set(MADE_FOR_A_WALL))
        self.assertEqual([(key, item["prop"], item["side"], item["along"]) for key, item in lights if item["up"] <= 1.0], [])


if __name__ == "__main__":
    unittest.main()
