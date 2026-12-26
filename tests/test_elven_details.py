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


class GreyHavensDetailsTest(unittest.TestCase):
    def test_grey_havens_distant_and_stray_prop_suppressions(self):
        readings = json.loads((ROOT / "data" / "overlays" / "readings.json").read_text(encoding="utf-8"))["rooms"]
        self.assertIn("boat", readings["mume:11697272"]["suppress"])
        self.assertIn("boat", readings["mume:8517471"]["suppress"])
        self.assertIn("statue", readings["mume:15686679"]["suppress"])
        self.assertIn("anvil", readings["mume:11387321"]["suppress"])
        self.assertIn("anvil", readings["mume:12322771"]["suppress"])
        self.assertIn("ale_barrels", readings["mume:2510496"]["suppress"])
        self.assertIn("ale_barrels", readings["mume:6457160"]["suppress"])


class LorienDetailsTest(unittest.TestCase):
    def test_lorien_distant_and_stray_prop_suppressions(self):
        readings = json.loads((ROOT / "data" / "overlays" / "readings.json").read_text(encoding="utf-8"))["rooms"]
        self.assertIn("ale_barrels", readings["mume:1133092"]["suppress"])
        self.assertIn("trough", readings["mume:13325595"]["suppress"])
        self.assertIn("fountain", readings["mume:4637073"]["suppress"])


if __name__ == "__main__":
    unittest.main()
