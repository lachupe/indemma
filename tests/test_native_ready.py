"""tools/native_libs.py ready (FIX.384): a library native/bin holds built from other sources than this tree's is named, so that
tools/worktree_setup.sh --check (and with it quick_gate.sh, run_all.sh and land.sh) says NOT READY instead of the native tests
running another build's code; one absent or without a .key is left to the presence check and restore().

    python3 -m unittest tests.test_native_ready
"""
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "tools"))
import native_libs  # noqa: E402


class Ready(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.bin = Path(self.tmp.name)
        self.addCleanup(self.tmp.cleanup)
        patches = [mock.patch.object(native_libs, "LIBS", (("a", "a"), ("b", "b"), ("c", "c"), ("core", "core"))),
                   mock.patch.object(native_libs, "target", lambda name: str(self.bin / f"lib{name}.so")),
                   mock.patch.object(native_libs, "key", lambda src: None if src == "core" else "key-" + src)]
        for p in patches:
            p.start()
            self.addCleanup(p.stop)

    def put(self, name, key=None):
        (self.bin / f"lib{name}.so").write_text("so")
        if key is not None:
            (self.bin / f"lib{name}.so.key").write_text(key + "\n")

    def test_only_a_build_of_other_sources_is_named(self):
        self.put("a", "key-a")          # these sources
        self.put("b", "key-old")        # other sources
        self.put("core", "anything")    # no key to compare (no indemma-libs checkout)
        # c absent: the presence check's (tools/worktree_setup.sh), not this one's
        self.assertEqual(native_libs.not_ready(), ["native/bin/libb.so (built from other sources)"])
        self.assertEqual(native_libs.main(["ready"]), 1)
        self.put("b", "key-b")
        self.assertEqual(native_libs.not_ready(), [])
        self.assertEqual(native_libs.main(["ready"]), 0)

    def test_a_library_without_a_key_is_left_alone(self):
        self.put("a")
        self.assertEqual(native_libs.not_ready(), [])


if __name__ == "__main__":
    unittest.main()
