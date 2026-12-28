import json
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared.paths import ROOT  # noqa: E402
from tools.guide_canvas import load_shipped_keys  # noqa: E402


class TestGuideKeys(unittest.TestCase):
    def test_pages_reference_existing_pictures_and_valid_chapters(self):
        pages_path = os.path.join(ROOT, "data", "guide", "pages.json")
        with open(pages_path, encoding="utf-8") as handle:
            doc = json.load(handle)
        chapters = {c["id"] for c in doc["chapters"]}
        self.assertEqual(len(doc["chapters"]), 6)
        self.assertEqual(doc["pages"][-1]["id"], "help_the_map_grow")
        seen = set()
        for page in doc["pages"]:
            pid = page["id"]
            self.assertNotIn(pid, seen)
            seen.add(pid)
            self.assertIn(page["chapter"], chapters)
            pic = page.get("picture")
            if pic:
                rel = pic.removeprefix("res://")
                self.assertTrue(os.path.isfile(os.path.join(ROOT, rel)), f"missing picture {rel}")
                self.assertTrue(os.path.isfile(os.path.join(ROOT, rel + ".import")), f"missing import {rel}.import")

    def test_shipped_keys_cover_every_guide_binding(self):
        by_key, by_cmd = load_shipped_keys()
        required_keys = [
            "W", "A", "S", "D", "E", "Q",
            "V", "M", "I", "F", "C", "Z", "H", "J",
            "G", "R", "T", "Y", "X",
            "Tab", "Enter", "Escape", "Keypad Enter", "Physical QuoteLeft",
            "Ctrl+L", "Ctrl+W", "Ctrl+Keypad 6", "Alt+Keypad 6",
            "Alt+1", "Alt+2", "Alt+3", "Alt+4", "Alt+5", "Alt+6",
            "F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8", "F9", "F10", "F11", "F12",
            "Shift+F", "Space",
        ]
        for key in required_keys:
            self.assertIn(key, by_key, f"guide names {key} but keys.txt does not bind it")
        self.assertIn("flee", by_cmd)
        self.assertEqual(by_key["F"], "look")
        self.assertNotIn("L", by_key)
        self.assertEqual(by_key["Space"], "#aim flee")
        self.assertIn("#cycle view", by_cmd)
        self.assertIn("#peek stat", by_cmd)


if __name__ == "__main__":
    unittest.main()
