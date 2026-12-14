"""A test or tool reads a made-up bake folder only inside BakedFixture.within() (tools/lib/baked_fixture.gd), which puts MUME_WORLD_FINE
back whatever the body did; a hand-set MUME_WORLD_FINE outlives a failing test and the next test in a shared Godot reads its folder."""
from __future__ import annotations

import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SETS = re.compile(r"(set|unset)_environment\(\s*(BakeFolder\.WORLD_FINE_ENV|\"MUME_WORLD_FINE\")")
ALLOWED = {
    "tools/lib/baked_fixture.gd",
    "tests/test_support.gd",
    "tests/bake_folder_smoke.gd",
    "tools/found_gd/steps/found_tool.gd",
}


def offenders(root: str = ROOT) -> list:
    found = []
    for top in ("tests", "tools", "src", "bake", "scenes"):
        for folder, dirs, files in os.walk(os.path.join(root, top)):
            dirs[:] = [d for d in dirs if not d.startswith(".")]
            for name in files:
                if not name.endswith(".gd"):
                    continue
                path = os.path.join(folder, name)
                rel = os.path.relpath(path, root).replace(os.sep, "/")
                if rel in ALLOWED:
                    continue
                with open(path, encoding="utf-8") as handle:
                    for number, line in enumerate(handle, 1):
                        if SETS.search(line):
                            found.append("%s:%d" % (rel, number))
    return found


class BakeFolderScope(unittest.TestCase):
    def test_world_fine_is_set_only_by_the_scoped_call(self):
        self.assertEqual(offenders(), [])


if __name__ == "__main__":
    unittest.main()
