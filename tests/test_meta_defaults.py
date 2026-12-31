"""Contract: a missing meta value is asked for with has_meta().

FORBIDS get_meta(KEY, null): Godot takes a null default for none and logs an error with a backtrace each time the key is
missing.
"""
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
NULL_DEFAULT = re.compile(r"get_meta\([^()]*,\s*null\s*\)")


class MetaDefaults(unittest.TestCase):
    def test_no_null_default(self) -> None:
        found = [f"{path.relative_to(ROOT)}:{number}"
                 for folder in ("src", "bake", "tools", "tests") for path in sorted((ROOT / folder).rglob("*.gd"))
                 for number, line in enumerate(path.read_text(encoding="utf-8").split("\n"), 1) if NULL_DEFAULT.search(line)]
        self.assertEqual(found, [], "ask has_meta() first")


if __name__ == "__main__":
    unittest.main()
