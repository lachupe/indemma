import os
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")
OWNER = "src/runtime/hud/passing_text.gd"
WALKS_THE_WHOLE_TEXT = "get_total_character_count"


class WrittenLabelContract(unittest.TestCase):
    def test_only_is_written_counts_a_labels_text(self):
        found = []
        for folder, _dirs, files in os.walk(os.path.join(ROOT, "src")):
            for name in files:
                if not name.endswith(".gd"):
                    continue
                path = os.path.join(folder, name)
                with open(path, encoding="utf-8") as handle:
                    count = handle.read().count(WALKS_THE_WHOLE_TEXT)
                if count:
                    found.append((os.path.relpath(path, ROOT).replace(os.sep, "/"), count))
        self.assertEqual(found, [(OWNER, 1)], "ask PassingText.is_written(): the count walks the whole log")


if __name__ == "__main__":
    unittest.main()
