"""The preflight's side probe (tools/preflight.py sides, Fable's exits3 review R4 (b)): the world it runs the side stage on is the
release's, completed from the probe's own copy of the bake-only files (by bake key) by the manifest's recorded sums, never by a file of
other bytes; a world it cannot complete is said (NOT RUN, never a pass), and a rule failure or a crash of the stage is a red. Its line
names the world it ran on (F4).

    python3 -m unittest tests.test_preflight_sides
"""
import hashlib
import json
import os
import shutil
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

import preflight  # noqa: E402


def sha(data):
    return hashlib.sha256(data).hexdigest()


class KeptWorld(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="preflight-sides-")
        self.world = os.path.join(self.tmp, "world")
        self.store = os.path.join(self.tmp, "preflight-sides")
        os.makedirs(self.world)
        self.plan, self.check = b'{"plan": 1}', b"rock"
        outputs = {"heights.json": {"sha256": sha(b"{}")}, "sides.json": {"sha256": sha(self.plan)}, "rock.bin": {"sha256": sha(self.check)}}
        self.put(self.world, "heights.json", b"{}")
        self.put(self.world, "manifest.json", json.dumps({"key": "K1", "outputs": outputs}).encode())

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def put(self, folder, name, data):
        os.makedirs(folder, exist_ok=True)
        with open(os.path.join(folder, name), "wb") as handle:
            handle.write(data)

    def test_a_missing_bake_file_comes_from_the_store_with_the_recorded_bytes(self):
        self.put(os.path.join(self.store, "K1"), "sides.json", self.plan)
        left = preflight.kept_world(self.world, os.path.join(self.tmp, "out"), self.store)
        self.assertEqual(left, ["rock.bin"])
        with open(os.path.join(self.tmp, "out", "sides.json"), "rb") as handle:
            self.assertEqual(handle.read(), self.plan)

    def test_a_stored_file_of_other_bytes_is_never_taken(self):
        self.put(os.path.join(self.store, "K1"), "sides.json", b'{"plan": "an earlier stage"}')
        left = preflight.kept_world(self.world, os.path.join(self.tmp, "out"), self.store)
        self.assertIn("sides.json", left)
        self.assertFalse(os.path.exists(os.path.join(self.tmp, "out", "sides.json")))

    def test_a_verified_release_saves_its_bake_only_files_and_two_keys_stay(self):
        from bake.shared import manifest
        self.assertEqual(manifest.OUTPUTS["sides.json"][0], "bake")
        self.put(self.world, "sides.json", self.plan)
        self.put(self.world, "rock.bin", self.check)
        with mock.patch.object(preflight, "sides_store", return_value=self.store):
            self.assertEqual(preflight.save_sides(self.world), 1, "sides.json; rock.bin is check-only")
            for key, when in (("K2", 1.1e9), ("K3", 1e9)):      # two older bakes' folders
                os.makedirs(os.path.join(self.store, key))
                os.utime(os.path.join(self.store, key), (when, when))
            preflight.save_sides(self.world)
        self.assertEqual(sorted(os.listdir(self.store)), ["K1", "K2"])

    def test_the_line_names_the_world(self):
        record = json.load(open(os.path.join(self.world, "manifest.json")))
        self.put(self.world, "sides.json", self.plan)
        self.assertEqual(preflight.world_named(self.world, record), "the release K1")
        self.put(self.world, "heights.json", b'{"a failed bake": 1}')
        self.assertIn("as the failed bake left it (1 files", preflight.world_named(self.world, record))

    def test_no_copy_of_the_bake_files_is_not_run_never_a_pass(self):
        with mock.patch.object(preflight, "kept_world", return_value=["sides.json"]), mock.patch("builtins.print") as said:
            self.assertEqual(preflight.sides_probe("map.xml", self.world, self.tmp), preflight.NOT_RUN)
        self.assertIn("sides: NOT RUN", " ".join(str(c) for c in said.call_args_list))

    def test_a_rule_failure_or_a_crash_is_red(self):
        from bake.edges import edge_pieces
        with mock.patch.object(preflight, "kept_world", return_value=[]), mock.patch("builtins.print"), \
                mock.patch.object(preflight, "edge_schema", return_value=edge_pieces.SCHEMA), \
                mock.patch.object(preflight, "world_named", return_value="the release K1"):
            with mock.patch.object(preflight, "side_rules", return_value=({"T10": 90}, 0, "  T10 failures: 90\n")):
                self.assertEqual(preflight.sides_probe("map.xml", self.world, self.tmp), 1)
            with mock.patch.object(preflight, "side_rules", side_effect=KeyError("dress:x:top")):
                self.assertEqual(preflight.sides_probe("map.xml", self.world, self.tmp), 1)
            with mock.patch.object(preflight, "side_rules", return_value=({}, 0, "")):
                self.assertEqual(preflight.sides_probe("map.xml", self.world, self.tmp), 0)

    def test_an_edge_table_of_another_schema_is_not_run_and_the_side_stage_never_runs(self):
        import gzip
        from bake.edges import edge_pieces
        copy = os.path.join(self.tmp, "world")
        with gzip.open(os.path.join(copy, "edges.json.gz"), "wt", encoding="utf-8") as handle:
            json.dump({"schema": edge_pieces.SCHEMA - 1, "edges": []}, handle)
        with mock.patch.object(preflight, "kept_world", return_value=[]), mock.patch("builtins.print") as said, \
                mock.patch.object(preflight, "side_rules") as rules:
            self.assertEqual(preflight.sides_probe("map.xml", self.world, self.tmp), preflight.NOT_RUN)
        rules.assert_not_called()
        self.assertIn("sides: NOT RUN: the kept release's edge table is schema", " ".join(str(c) for c in said.call_args_list))


if __name__ == "__main__":
    unittest.main()
