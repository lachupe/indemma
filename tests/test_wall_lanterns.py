import json
import unittest
from pathlib import Path

READINGS = Path(__file__).resolve().parents[1] / "data" / "overlays" / "readings.json"


class WallLanterns(unittest.TestCase):
    def test_a_lantern_made_for_a_wall_hangs_over_the_floor(self):
        rooms = json.loads(READINGS.read_text(encoding="utf-8"))["rooms"]
        lanterns = [(key, item) for key, room in rooms.items() for item in room.get("hand", ()) if item.get("prop") == "wall_lantern" and item.get("anchor") == "wall"]
        self.assertTrue(lanterns)
        self.assertEqual([(key, item["side"], item["along"]) for key, item in lanterns if item["up"] <= 1.0], [])


if __name__ == "__main__":
    unittest.main()
