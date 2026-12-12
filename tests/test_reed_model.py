"""The reed is drawn as a Meshy reed clump, never as the kit's 0.28 m plant_flatTall blown up to chest height (FIX.1117)."""
from __future__ import annotations

import json
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CHEST_HIGH = 1.6
MOST_SCALE = 2.5


def read(*parts):
    with open(os.path.join(ROOT, *parts), encoding="utf-8") as handle:
        return handle.read()


def replaced():
    block = re.search(r"const REPLACED: Dictionary = \{(.*?)\n\}", read("src", "shared", "rooms", "model_set.gd"), re.S).group(1)
    return dict(re.findall(r'"(\w+)": "(\w+)"', block))


def kit_entry(piece):
    block = re.search(r'"%s": \{([^}]*)\}' % piece, read("src", "shared", "rooms", "nature_kit.gd"))
    height = re.search(r'"height": ([\d.]+)', block.group(1))
    return float(height.group(1))


class ReedModelTest(unittest.TestCase):
    def test_reed_is_replaced_by_an_installed_model(self):
        name = replaced().get("reed")
        self.assertIsNotNone(name, "reed answers with the kit's plant_flatTall")
        pieces = json.loads(read("data", "props", "imported_pieces.json"))
        found = pieces.get("pieces", pieces).get(name)
        self.assertIsNotNone(found, name + " is not an imported piece")
        self.assertIn(found["path"].replace("res://assets/props/", ""),
                      [line.split("  #")[0] for line in read("data", "release", "props.txt").split("\n")])
        self.assertGreaterEqual(found["height"] * MOST_SCALE, CHEST_HIGH,
                                "a bed's reeds stand %.1f m: %s would be stretched past x%.1f" % (CHEST_HIGH, name, MOST_SCALE))

    def test_the_kit_reed_is_only_the_fallback(self):
        self.assertLess(kit_entry("reed") * MOST_SCALE, CHEST_HIGH, "the kit reed is the tiny piece the replacement stands in for")


if __name__ == "__main__":
    unittest.main()
