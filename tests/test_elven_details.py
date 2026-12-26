import json
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


class RivendellDetailsTest(unittest.TestCase):
    def test_rivendell_distant_and_stray_prop_suppressions(self):
        readings = json.loads((ROOT / "data" / "overlays" / "readings.json").read_text(encoding="utf-8"))["rooms"]
        self.assertIn("fountain", readings["mume:16630917"]["suppress"])
        self.assertIn("fountain", readings["mume:14627220"]["suppress"])
        self.assertIn("crops", readings["mume:8979223"]["suppress"])
        self.assertIn("crops", readings["mume:11214676"]["suppress"])
        self.assertIn("flowers", readings["mume:7743079"]["suppress"])
        self.assertIn("anvil", readings["mume:10640846"]["suppress"])
        self.assertIn("shield", readings["mume:10640846"]["suppress"])
        self.assertIn("ale_barrels", readings["mume:8861838"]["suppress"])


if __name__ == "__main__":
    unittest.main()
