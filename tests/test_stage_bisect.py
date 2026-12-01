"""stage_bisect reads verify_fine()'s records, not its English (BAKE.22): every check stage_bisect asks for is one verify_fine() returns, on a
small world folder where it applies; a reworded message cannot turn a check into "not measured"."""
import ast
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

import numpy as np

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, ROOT)

from bake import stage_bisect  # noqa: E402
from bake import verify  # noqa: E402


def small_world(folder):
    """A one-room world folder: the fine grid flat at the room's floor, a door at the room's floor, no surface, no statements."""
    from bake.world_io import WorldFolder
    fine = np.full((verify.FINE, verify.FINE), 2.0, np.float16)
    world = {"box": {"west": 0, "east": 0, "south": 0, "north": 0},
             "height": {"file": "height.bin", "texels_per_room": 1, "width": 1, "height": 1},
             "height_fine": {"file": "height_fine.bin", "codec": "zstd", "width": verify.FINE, "height": verify.FINE},
             "doors": {"list": []}}
    WorldFolder(folder).put_fine(fine, world)
    with open(os.path.join(folder, "world.json"), "w") as handle:
        json.dump(world, handle)
    core = [0, verify.FINE, 0, verify.FINE]
    with open(os.path.join(folder, "heights.json"), "w") as handle:
        json.dump({"rooms": {"1": {"floor": 2.0, "core": core}}, "overlaps": []}, handle)


def named_in_verify():
    """The check names verify.py hands expect() / expect.note(): the literal third argument, or note's first."""
    with open(os.path.join(ROOT, "bake", "verify.py")) as handle:
        tree = ast.parse(handle.read())
    names = set()
    for node in ast.walk(tree):
        if not isinstance(node, ast.Call):
            continue
        func = node.func
        if isinstance(func, ast.Name) and func.id == "expect" and len(node.args) >= 3 and isinstance(node.args[2], ast.Constant):
            names.add(node.args[2].value)
        if isinstance(func, ast.Attribute) and func.attr == "note" and node.args and isinstance(node.args[0], ast.Constant):
            names.add(node.args[0].value)
    return names


NO_LANDMARKS = {"landmarks": [], "counts": {"accepted": 0}}      # the registry measures against a surface the small world has none of


@mock.patch("bake.landmarks.world_verdicts", lambda folder: NO_LANDMARKS)
@mock.patch("bake.verify.read_hand_summits", lambda: [])       # the repo's own summits stand in a world the small one is not
class Records(unittest.TestCase):
    def test_every_check_is_produced(self):
        self.assertTrue(set(stage_bisect.CHECKS) <= named_in_verify(), set(stage_bisect.CHECKS) - named_in_verify())

    def test_the_small_fixture_gives_records(self):
        with tempfile.TemporaryDirectory() as folder:
            small_world(folder)
            records = verify.verify_fine(folder, quiet=True)
            for record in records:
                self.assertLessEqual({"check", "count", "line", "ok"}, set(record), record)     # (a counting check adds its band)
            by = {r["check"]: r for r in records if r["check"]}
            for check in ("doors", "floors", "statements"):
                self.assertIn(check, by)
                self.assertTrue(by[check]["ok"], by[check])
                self.assertEqual(by[check]["count"], 0)
            found = stage_bisect.checks_of(folder)
            self.assertTrue({"doors", "floors", "statements"} <= set(found))
            self.assertTrue(all(found[c]["ok"] for c in found))

    def test_a_fault_is_a_record(self):
        with tempfile.TemporaryDirectory() as folder:
            small_world(folder)
            with open(os.path.join(folder, "heights.json")) as handle:
                doc = json.load(handle)
            doc["rooms"]["1"]["floor"] = 5.0           # the grid stands at 2.0: the core differs from its floor
            with open(os.path.join(folder, "heights.json"), "w") as handle:
                json.dump(doc, handle)
            found = stage_bisect.checks_of(folder)
            self.assertFalse(found["floors"]["ok"])
            self.assertEqual(found["floors"]["count"], 1)

    def test_banks_share_decides_with_the_limit(self):
        records = [{"check": "banks", "ok": True, "count": 13, "line": "x", "share": 13.0}]
        original = verify.verify_fine
        verify_module = sys.modules["bake.verify"]
        verify_module.verify_fine = lambda folder, ledges_file=None, quiet=False: records
        try:
            self.assertFalse(stage_bisect.checks_of("unused", banks_max=10.0)["banks"]["ok"])
            self.assertTrue(stage_bisect.checks_of("unused", banks_max=20.0)["banks"]["ok"])
            self.assertTrue(stage_bisect.checks_of("unused")["banks"]["ok"])
        finally:
            verify_module.verify_fine = original


if __name__ == "__main__":
    unittest.main()
