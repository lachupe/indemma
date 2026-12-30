import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from bake.room_rules import wall_kits


class WallKitRowsTest(unittest.TestCase):
    def test_no_row_of_the_table_is_listed_twice(self):
        twice = []

        def seen(pairs):
            keys = [k for k, _ in pairs]
            twice.extend(k for k in set(keys) if keys.count(k) > 1)
            return dict(pairs)

        json.loads((ROOT / "data/props/wall_kits.json").read_text(), object_pairs_hook=seen)
        self.assertEqual(twice, [])

    def test_a_ruined_dwarven_hall_is_ruined(self):
        self.assertEqual(wall_kits.table()["forms"]["dwarven_hall"]["ruined"], "dwarven_hall_ruined")


if __name__ == "__main__":
    unittest.main()
