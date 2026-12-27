"""tools/gate_auto.py (the diff's plan) and tools/gate_results.py (main's result per SHA, the record) without Godot.

    python3 -m unittest tests.test_gate_auto
"""
# preflight: change-only
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import gate_auto  # noqa: E402
import gate_results  # noqa: E402


def fake_picker(files, budget):
    return ["alpha_smoke"] if files else []


class Plan(unittest.TestCase):
    def test_kinds(self):
        self.assertEqual(gate_auto.plan(["x.md", "assets/a.png"], picker=fake_picker)["kind"], "docs")
        self.assertEqual(gate_auto.plan(["tools/thing.py", "tests/test_x.py"], picker=fake_picker)["kind"], "tools")
        self.assertEqual(gate_auto.plan([], picker=fake_picker)["kind"], "none")
        for path in ("tools/world_bake.py", "tools/planes_faces_stage.py"):
            self.assertFalse(gate_auto.plan([path], picker=fake_picker)["bake"], path)
        for path in ("bake/land/pits.py", "bake/world_bake.py", "bake/planes/planes_faces_stage.py", "bake/planes/planes_faces.py",
                     "bake/water/water_bake.py", "data/overlays/heights_hand.json", "data/overlays/land_hand.json",
                     "data/overlays/found.json",
                     "data/overlays/landmarks_hand.json"):
            chosen = gate_auto.plan([path], picker=fake_picker)
            self.assertEqual((chosen["kind"], chosen["bake"], chosen["tests"]), ("bake", True, []), path)

    def test_a_godot_script_is_its_own_kind_and_needs_a_bake(self):
        chosen = gate_auto.plan(["src/shared/map/map_overlay.gd"], picker=fake_picker)
        self.assertEqual((chosen["kind"], chosen["bake"]), ("code", False))
        for path in ("bake/room_tiles/room_emit.gd", "bake/steps/bake_step.gd"):
            self.assertEqual(gate_auto.kind_of(path), "godot", path)
            chosen = gate_auto.plan([path], picker=fake_picker)
            self.assertEqual((chosen["kind"], chosen["bake"]), ("bake", True), path)
            self.assertTrue(any("needs a bake (the package bakes)" in line for line in chosen["why"]))

    def test_no_plan_holds_a_trial_bake(self):
        with tempfile.TemporaryDirectory() as tmp:
            changed = Path(tmp, "changed.txt")
            changed.write_text("bake/land/pits.py\nsrc/shared/map/map_overlay.gd\n")
            done = subprocess.run([sys.executable, str(ROOT / "tools/gate_auto.py"), f"--files-from={changed}",
                                   f"--write={tmp}/auto"], capture_output=True, text=True, cwd=ROOT)
            self.assertEqual(done.returncode, 0, done.stderr)
            self.assertIn("needs a bake (the package bakes)", done.stdout)
            self.assertNotIn("trial", done.stdout)
            self.assertEqual(sorted(p.name for p in Path(tmp, "auto").iterdir()), ["plan.json", "plan.txt", "tests.txt"])

    def test_an_output_or_a_play_written_file_is_not_a_trigger(self):
        for path in ("data/world/world.json", "data/world/height.bin", "data/world/exits.json", "bake/needs.py"):
            self.assertNotEqual(gate_auto.kind_of(path), "bake", path)

    def test_code_picks_tests_and_a_mixed_change_takes_both(self):
        chosen = gate_auto.plan(["src/a.gd", "x.md"], picker=fake_picker)
        self.assertEqual((chosen["kind"], chosen["bake"], chosen["tests"]), ("code", False, ["alpha_smoke"]))
        mixed = gate_auto.plan(["src/a.gd", "bake/land/pits.py"], picker=fake_picker)
        self.assertEqual((mixed["kind"], mixed["bake"], mixed["tests"]), ("bake", True, ["alpha_smoke"]))
        self.assertTrue(all(isinstance(line, str) and line for line in mixed["why"]))


class Results(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        patcher = mock.patch.dict(os.environ, {"MUME_GATE_STORAGE": self.tmp.name})
        patcher.start()
        self.addCleanup(patcher.stop)
        self.addCleanup(self.tmp.cleanup)

    def test_parse_and_reds(self):
        verdicts = gate_results.parse("a_smoke 0 3s\nb_smoke 1 2s\nc_smoke 75 NOSLOT\nnoise\nd_smoke 124 TIMEOUT\n")
        self.assertEqual(gate_results.reds_of(verdicts), ["b_smoke", "d_smoke"])

    def test_compare_splits_new_and_shared_reds(self):
        sha = "a" * 40
        known, new, shared, _changed = gate_results.compare(sha, "x_smoke 1 1s\n")
        self.assertEqual((known, new, shared), (False, ["x_smoke"], []))
        gate_results.put_main(sha, "x_smoke 1 1s\ny_smoke 0 1s\nz_smoke 1 1s\n")
        known, new, shared, _changed = gate_results.compare(sha, "x_smoke 1 1s\ny_smoke 1 1s\nz_smoke 0 1s\n")
        self.assertEqual((known, new, shared), (True, ["y_smoke"], ["x_smoke"]))
        stored = json.loads(gate_results.main_file(sha).read_text())
        self.assertEqual((stored["sha"], stored["reds"], stored["tests"]), (sha, ["x_smoke", "z_smoke"], 3))


if __name__ == "__main__":
    unittest.main()
