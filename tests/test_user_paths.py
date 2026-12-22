"""No test writes a fixed path under user://.

Every test run shares one user:// (run.sh: ~/.local/share/indemma-tests), and several sessions run the suite at the
same time. A test that keeps its files under a fixed name there shares them with another copy of itself: one wipes
or overwrites what the other reads, and the test fails for no reason of its own (key_layers_smoke, 2026-10-01: "There
is already a profile called Gjurza"). So a "user://..." literal in a test must be one of:

  - made with test_support's test_path("name.ext"), which adds the process id and removes the path at the end;
  - on a line that names OS.get_process_id() itself;
  - a path that is never written: its name says so (no-such, no_such, never, nowhere, missing), or the line ends
    with a comment saying "not written";
  - the bare prefix "user://", or a path in a file listed in SHARED below, with the reason.
"""
import glob
import os
import re
import unittest

TESTS = os.path.dirname(os.path.abspath(__file__))
LITERAL = re.compile(r'"(user://[^"]*)"')
NEVER = re.compile(r"no[-_]such|never|nowhere|missing")
# Files whose user:// strings are not paths a test writes.
SHARED = {
    "test_support.gd": "the helper itself",
    "capture_dir.gd": "where captures go, shared on purpose and outside the suite's pass or fail",
    "overlay_source_smoke.gd": "a lint of its own about overlay paths: the strings are examples",
    "props_seeding_smoke.gd": "the --dump written for the developer to read",
    "small_world.gd": "a cache named by its inputs' hash; it is made under the process id and renamed into place whole",
    "map_report_smoke.gd": "argument parsing over made-up names; its written files carry the process id",
}


def fixed_paths():
    found = []
    for path in sorted(glob.glob(os.path.join(TESTS, "*.gd"))):
        name = os.path.basename(path)
        with open(path, encoding="utf-8") as source:
            for number, line in enumerate(source, 1):
                code = line.strip()
                if code.startswith("#"):
                    continue
                for literal in LITERAL.findall(line):
                    if literal == "user://" or NEVER.search(literal):
                        continue
                    if "get_process_id" in line or "not written" in line.split("#", 1)[-1] and "#" in line:
                        continue
                    if name in SHARED and "get_process_id" not in line:
                        # Allowed, but a file that also writes must still use the process id where it does.
                        continue
                    found.append("%s:%d: %s" % (name, number, literal))
    return found


class UserPaths(unittest.TestCase):
    def test_no_fixed_path_under_user(self):
        found = fixed_paths()
        self.assertEqual(found, [], "a test names a fixed path under user://; use test_path(\"name.ext\") "
                                    "(tests/test_support.gd) or put OS.get_process_id() in the name:\n  " + "\n  ".join(found))

    def test_the_rule_itself(self):
        self.assertTrue(NEVER.search("user://no-such-overlay.json"))
        self.assertFalse(NEVER.search("user://key_layers_smoke"))
        self.assertEqual(LITERAL.findall('var a := "user://x.json" + "y"'), ["user://x.json"])
        self.assertEqual(LITERAL.findall('var b := test_path("x.json")'), [])


if __name__ == "__main__":
    unittest.main()
