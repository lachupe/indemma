import json
import unittest
from pathlib import Path

from bake.room_rules.room_facts.catalogue import Catalogue

ROOT = Path(__file__).resolve().parents[1]
STAIR = r"\b(stair|staircase|stairway|step)s?\b"
HARM = r"\b(broken|cracked|crumbl\w*|collaps\w*)\b"


class BrokenStepRows(unittest.TestCase):
    def setUp(self):
        self.table = json.loads((ROOT / "data/house_kit/dwarven_stairs.json").read_text(encoding="utf-8"))
        self.catalogue = Catalogue.read(str(ROOT / "data/map"))

    def test_every_broken_stair_is_called_broken_by_its_room_words(self):
        rows = self.table["broken"]["rows"]
        self.assertTrue(rows)
        for key, row in rows.items():
            with self.subTest(key):
                said = " ".join(self.catalogue.field(row["words"], "description").split())
                self.assertIn(row["quote"], said)
                self.assertRegex(row["quote"].lower(), STAIR)
                self.assertRegex(row["quote"].lower(), HARM)

    def test_the_words_of_a_row_belong_to_an_end_of_that_stair(self):
        for key, row in self.table["broken"]["rows"].items():
            room, direction = key.split()
            with self.subTest(key):
                self.assertIn(direction, ("up", "down"))
                if row["words"] != room:
                    self.assertIn(row["words"], [str(target) for target in self.catalogue.targets(room, direction)])

    def test_the_broken_part_is_in_the_repository(self):
        name = self.table["parts"]["broken"]
        self.assertTrue((ROOT / "assets/house_parts/dwarven" / (name + ".glb")).is_file())


if __name__ == "__main__":
    unittest.main()
