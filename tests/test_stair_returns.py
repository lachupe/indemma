import json
import unittest
from pathlib import Path

from bake.room_rules.room_facts.catalogue import Catalogue

ROOT = Path(__file__).resolve().parents[1]
STAIR = r"\b(stair|staircase|stairway)s?\b"


class StairReturnRows(unittest.TestCase):
    def setUp(self):
        table = json.loads((ROOT / "data/house_kit/dwarven_stairs.json").read_text(encoding="utf-8"))
        self.rows = table["returns"]["rows"]
        self.catalogue = Catalogue.read(str(ROOT / "data/map"))

    def test_every_return_is_a_flight_up_that_its_room_describes(self):
        self.assertTrue(self.rows)
        for key, row in self.rows.items():
            with self.subTest(key):
                room, direction = key.split()
                self.assertEqual("up", direction)
                self.assertEqual(room, row["words"])
                self.assertTrue(list(self.catalogue.targets(room, direction)))
                said = " ".join(self.catalogue.field(room, "description").split())
                self.assertIn(row["quote"], said)
                self.assertRegex(row["quote"].lower(), STAIR)


if __name__ == "__main__":
    unittest.main()
