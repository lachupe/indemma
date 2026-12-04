"""FIX.802: tools/release/same_build.py says whether two builds of one commit gave the same bytes. Two builds whose
files match are the same whatever their release names and serials; a pack whose inner file changed is named with that
file; an engine file (a DLL) that changed is named.

    python3 -m unittest tests.test_release_same_build        (or tests/run_all.sh python_unittests)
"""
# guards: tools/release/same_build.py
import json
import os
import sys
import tempfile
import unittest

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, os.path.join(ROOT, "tools/release"))

import packer  # noqa: E402
import same_build  # noqa: E402


def build(folder, release, murals=b"mural", dll=b"MZ dll"):
    """A minimal build folder: an engine (exe + one DLL), the murals pack, a manifest."""
    os.makedirs(os.path.join(folder, "packs"))
    for name, data in (("indemma.exe", b"MZ exe"), ("band_body.dll", dll)):
        with open(os.path.join(folder, name), "wb") as handle:
            handle.write(data)
    files = [packer.Entry("assets/murals/a.jpg.import", b"[remap]"), packer.Entry(".godot/imported/a.ctex", murals)]
    packer.write_pck(os.path.join(folder, "packs/murals.pck"), (4, 7, 2), files)
    engine = packer.engine_entry(folder, ["indemma.exe", "band_body.dll"], "2026.12.04", {}, 1, "4.7.2", "windows")
    pack = {"name": "murals", "version": "murals-2026.12.04-1", "file": "packs/murals.pck",
            "sha256": packer.sha256_of(os.path.join(folder, "packs/murals.pck")), "content": packer.content_sum(files)}
    with open(os.path.join(folder, "packs/manifest.json"), "w") as handle:
        json.dump({"release": release, "serial": len(release), "packs": [engine, pack]}, handle)


class SameBuild(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.a, self.b = os.path.join(self.tmp.name, "a"), os.path.join(self.tmp.name, "b")

    def tearDown(self):
        self.tmp.cleanup()

    def test_same_files_are_the_same_build(self):
        build(self.a, "2026.12.04-1")
        build(self.b, "2026.12.04-22")
        self.assertEqual(same_build.compare(self.a, self.b), [])
        self.assertEqual(same_build.main([self.a, self.b]), 0)

    def test_a_changed_file_inside_a_pack_is_named(self):
        build(self.a, "r1")
        build(self.b, "r1", murals=b"mural, other bytes")
        lines = same_build.compare(self.a, self.b)
        self.assertIn("murals: packs/murals.pck differ", lines)
        self.assertIn("  .godot/imported/a.ctex", lines)
        self.assertEqual(same_build.main([self.a, self.b]), 1)

    def test_a_changed_library_is_named(self):
        build(self.a, "r1")
        build(self.b, "r1", dll=b"MZ dll, stamped")
        self.assertEqual(same_build.compare(self.a, self.b), ["engine-windows: band_body.dll differ"])


if __name__ == "__main__":
    unittest.main()
