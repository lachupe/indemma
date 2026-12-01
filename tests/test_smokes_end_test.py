"""A smoke ends through test_support's end_test(), never quit() (FEAT.181): the fast tier runs many tests in one
Godot (tests/shared_runner.gd), where end_test() ends the test and quit() the whole process, which run_all.sh then
starts again for the tests after it. frontage, hut_frontage, orcish_set and offline_avatar called quit() until
2026-11-05."""
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
QUIT = re.compile(r"(?<!\w)quit\(")


class SmokesEndTheirTest(unittest.TestCase):
    def test_no_smoke_calls_quit(self):
        found = []
        for path in sorted((ROOT / "tests").glob("*_smoke.gd")):
            for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
                code = line.split("#", 1)[0]
                if QUIT.search(code):
                    found.append(f"{path.name}:{number}: {line.strip()}")
        self.assertEqual(found, [], "call end_test(code) instead of quit(code)")


if __name__ == "__main__":
    unittest.main()
