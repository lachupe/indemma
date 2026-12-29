import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


class FountainWaterTests(unittest.TestCase):
    def test_water_is_drawn_for_words_that_say_it_runs(self):
        runs = re.compile(json.loads((ROOT / "data/vocab/room_words.json").read_text())["fountain.RUNS"])
        for said in (
            "a large fountain, made from grey stone, pours water from its centre",
            "a fountain sprays a fine mist into the air",
            "a tiny fountain trickles softly near the eastern wall",
            "the fountain in the centre of the chamber is still functioning",
            "a white fountain that sparkles and splashes",
        ):
            self.assertIsNotNone(runs.search(said), said)
        for said in (
            "an empty, dry fountain is here",
            "a crumbling fountain is in the middle of the place",
            "a small white fountain is here",
            "many dead leaves fester in the still water that is left in the bottom of it",
            "which once spouted laughing streams of water",
            "the little hole which seems to have been the source of water for the fountain",
        ):
            self.assertIsNone(runs.search(said), said)

    def test_statue_fountain_has_one_flow_even_without_a_running_water_phrase(self):
        looks = json.loads((ROOT / "data/props/rules.json").read_text())["kinds"]["fountain"]["appearances"]
        pieces = looks["ulmo"]["pieces"]
        self.assertCountEqual([p["piece"] for p in pieces if "piece" in p], ["fountain_basin", "memorial_ulmo"])
        self.assertEqual([p for p in pieces if "procedural" in p], [{"procedural": "fountain_water"}])

    def test_every_town_fountain_carries_the_water(self):
        rule = json.loads((ROOT / "data/props/rules.json").read_text())["kinds"]["fountain"]
        lists = [rule["pieces"]] + [look["pieces"] for look in rule["appearances"].values() if "pieces" in look]
        for pieces in lists:
            if any(str(piece.get("piece", "")).startswith("ks2_fountain_") for piece in pieces):
                self.assertIn({"procedural": "fountain_water", "runs": True}, pieces)


if __name__ == "__main__":
    unittest.main()
