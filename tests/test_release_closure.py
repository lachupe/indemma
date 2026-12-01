"""The release set holds every file a code path of the game or the bake may need (FEAT.440 step 2, ADR 0196): the real
census over this checkout and the library it pulled, `tools/asset_census.py check`. A rule over the whole tree, not a
count: it fails naming each used file the release set (data/release/) lacks, each listed file the library lacks, and
library files a release checkout still holds. Skipped where there is no store checkout (a fresh clone, CI).

    python3 -m unittest tests.test_release_closure
"""
# guards: src/* scenes/* bake/* data/* assets/* project.godot tools/asset_census.py tools/release_set.py tools/store_check.py
import contextlib
import io
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

import asset_census as ac  # noqa: E402
import release_set as rs  # noqa: E402


class ReleaseClosure(unittest.TestCase):
    def test_every_used_file_is_in_the_release_set(self):
        if not rs.has_lists(ROOT) or not ac.library_files(ROOT)[0]:
            self.skipTest("no release set or no store checkout here")
        out = io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(io.StringIO()):
            code = ac.main(["check"])
        if code == 75:  # no asset list: neither a pass nor a failure (the census says why on stderr)
            self.skipTest("no asset list here: the check gave no verdict")
        self.assertEqual(code, 0, out.getvalue()[-6000:])


if __name__ == "__main__":
    unittest.main()
