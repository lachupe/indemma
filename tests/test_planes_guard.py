"""FIX.291: a planes tile that fails fails the bake, and --verify reports the tiles (the 2026-10-25 combined trial: 13 tiles raised a
KeyError, kept the land they had, and the verify passed over them).

    python3 -m unittest tests.test_planes_guard
"""
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.join(os.path.dirname(__file__), "..")
sys.path.insert(0, ROOT)
from bake.planes import planes_guard  # noqa: E402
from bake.tools.verify import verify_planes_tiles  # noqa: E402

TRIAL = {"failed": ["T000", "T009"], "tiles": [
    {"key": "T000", "cells": [194, 228, -35, -1], "failed": "KeyError('b116934')", "trace": "..."},
    {"key": "T001", "cells": [229, 263, -35, -1], "seconds": 3.1},
    {"key": "T009", "cells": [229, 263, -70, -36], "failed": "KeyError('b3474')", "trace": "..."}]}


class Guard(unittest.TestCase):
    def test_failed_tiles_stop_the_bake(self):
        message = planes_guard.failures(TRIAL)
        self.assertIsNotNone(message)
        for word in ("T000", "T009", "KeyError('b116934')", "[229, 263, -70, -36]", "2 tiles failed"):
            self.assertIn(word, message)

    def test_a_clean_stage_goes_on(self):
        self.assertIsNone(planes_guard.failures({"failed": [], "tiles": [{"key": "T000", "cells": [0, 1, 0, 1]}]}))
        self.assertIsNone(planes_guard.failures({}))

    def test_status(self):
        self.assertEqual(planes_guard.tiles_status(TRIAL), (1, ["T000", "T009"]))
        self.assertIsNone(planes_guard.tiles_status({"tiles": []}), "no record, no status")

    def test_verify_reads_the_record(self):
        with tempfile.TemporaryDirectory() as folder:
            seen = []
            verify_planes_tiles(folder, lambda ok, message, check=None, count=None: seen.append((ok, message)))
            self.assertEqual(seen, [], "no planes_faces.json: nothing reported")
            with open(os.path.join(folder, "planes_faces.json"), "w") as handle:
                json.dump(TRIAL, handle)
            verify_planes_tiles(folder, lambda ok, message, check=None, count=None: seen.append((ok, message)))
            self.assertEqual(len(seen), 1)
            self.assertFalse(seen[0][0])
            self.assertIn("1 solved, 2 failed", seen[0][1])


if __name__ == "__main__":
    unittest.main()
