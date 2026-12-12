"""A Godot step's hand-over home (bake/shared/paths.py handover(), ADR 0328): made at the step's start, gone at its end, and a file under it
is neither a read nor a rewrite of the run (bake/shared/reads.py)."""
import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.shared import paths, reads  # noqa: E402


class HandoverHome(unittest.TestCase):
    def setUp(self):
        self.folder = os.path.realpath(tempfile.mkdtemp())
        patch = mock.patch.object(paths, "scratch", lambda create=True: self.folder)
        patch.start()
        self.addCleanup(patch.stop)

    def test_the_home_is_the_step_s_and_the_process_s_and_goes_at_the_end(self):
        with paths.handover("8s") as home:
            self.assertEqual(home, os.path.join(self.folder, "handover", "8s", str(os.getpid())))
            self.assertTrue(os.path.isdir(home))
            with open(os.path.join(home, "records.json"), "w") as handle:
                handle.write("{}")
        self.assertFalse(os.path.exists(home))

    def test_a_file_under_the_home_is_no_read_and_no_rewrite(self):
        home = os.path.join(self.folder, "handover", "8s", "1")
        os.makedirs(home)
        handed = os.path.join(home, "records.json")
        with open(handed, "w") as handle:
            handle.write("{}")
        with reads.recording() as rec:
            with open(handed) as handle:
                handle.read()
            with open(handed + ".tmp", "w") as handle:
                handle.write("{\"a\": 1}")
            os.replace(handed + ".tmp", handed)
            with open(handed) as handle:
                handle.read()
        printed = rec.fingerprint({self.folder: "s"})
        self.assertEqual([row for row in printed if "handover" in row[1]], [])


if __name__ == "__main__":
    unittest.main()
