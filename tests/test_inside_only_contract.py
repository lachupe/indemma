"""Contract: what decides whether a leaf of the inside shows is told through InsideOnly.

FORBIDS setting one of its marks on a node by hand: InsideOnly.follow() keeps each leaf's answer while the body stands
still, and only InsideOnly.note() drops it, so a mark set by hand would leave a door shown or hidden wrongly.
"""
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OWNER = "src/runtime/rooms/inside_only.gd"
BY_HAND = re.compile(r"(set_meta|remove_meta)\(\s*(InsideOnly\.[A-Z]+|&?\"inside_only)")


class InsideOnlyMarks(unittest.TestCase):
    def test_no_mark_is_set_by_hand(self) -> None:
        found = [f"{path.relative_to(ROOT)}:{number}"
                 for path in sorted((ROOT / "src").rglob("*.gd")) if str(path.relative_to(ROOT)) != OWNER
                 for number, line in enumerate(path.read_text(encoding="utf-8").split("\n"), 1) if BY_HAND.search(line)]
        self.assertEqual(found, [], "use InsideOnly.note(), tag(), untag() or blind()")


if __name__ == "__main__":
    unittest.main()
