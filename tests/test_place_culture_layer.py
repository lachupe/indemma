"""data/overlays/place_culture.json is kept by hand: no tool writes it, so a run cannot undo a corrected row."""
import json
import os
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LAYER = os.path.join(ROOT, "data", "overlays", "place_culture.json")
REL = "data/overlays/place_culture.json"


class PlaceCultureLayer(unittest.TestCase):
    def test_header_does_not_claim_a_generator(self):
        with open(LAYER, encoding="utf-8") as handle:
            header = " ".join(json.load(handle)["_comment"])
        self.assertNotIn("GENERATED", header)
        self.assertIn("Kept by hand", header)

    def test_no_tool_writes_the_layer(self):
        writers = []
        for folder in ("tools", "bake"):
            for base, _dirs, files in os.walk(os.path.join(ROOT, folder)):
                for name in files:
                    if not name.endswith(".py"):
                        continue
                    path = os.path.join(base, name)
                    with open(path, encoding="utf-8") as handle:
                        text = handle.read()
                    if REL in text and ("write_layer" in text or "open(" in text and "'w'" in text):
                        writers.append(os.path.relpath(path, ROOT))
        self.assertEqual(writers, [], "a layer the hand keeps has no writer")


if __name__ == "__main__":
    unittest.main()
