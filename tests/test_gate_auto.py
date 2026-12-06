"""tools/gate_auto.py (the diff's plan) and tools/gate_results.py (main's result per SHA, the record) without Godot.

    python3 -m unittest tests.test_gate_auto
"""
# reads: world
import json
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "tools"))
import gate_auto  # noqa: E402
import gate_results  # noqa: E402


def fake_picker(files, budget):
    return ["alpha_smoke"] if files else []


class Plan(unittest.TestCase):
    def test_kinds(self):
        self.assertEqual(gate_auto.plan(["x.md", "assets/a.png"], picker=fake_picker)["kind"], "docs")
        self.assertEqual(gate_auto.plan(["tools/thing.py", "tests/test_x.py"], picker=fake_picker)["kind"], "tools")
        self.assertEqual(gate_auto.plan([], picker=fake_picker)["kind"], "none")
        for path in ("bake/pits.py", "tools/world_bake.py", "tools/planes_faces_stage.py", "bake/planes_faces.py",
                     "bake/water_bake.py", "data/overlays/heights_hand.json", "data/overlays/land_hand.json",
                     "data/overlays/found.json",
                     "data/overlays/landmarks_hand.json"):      # FEAT.137 P3: its fall facts change the land
            chosen = gate_auto.plan([path], picker=fake_picker)
            self.assertEqual((chosen["kind"], chosen["bake"], chosen["tests"]), ("bake", True, []), path)

    def test_a_godot_script_is_its_own_kind_and_plans_the_trial_when_the_probe_was_not_run(self):
        for path in ("src/shared/map/height/ground_ways.gd", "bake/steps/bake_load.gd", "src/shared/map/map_overlay.gd"):
            self.assertEqual(gate_auto.kind_of(path), "godot", path)
            chosen = gate_auto.plan([path], picker=fake_picker)
            self.assertEqual((chosen["kind"], chosen["bake"]), ("bake", True), path)
            self.assertTrue(any(line.startswith("godot:") for line in chosen["why"]))

    def test_a_godot_only_change_plans_the_trial_only_when_the_probe_exits_3(self):
        path = "src/shared/map/height/ground_ways.gd"
        unchanged = gate_auto.plan([path], picker=fake_picker, prober=lambda: 0)
        self.assertEqual((unchanged["bake"], unchanged["failed"]), (False, False))
        self.assertTrue(any("probe unchanged" in line for line in unchanged["why"]))
        changed = gate_auto.plan([path], picker=fake_picker, prober=lambda: 3)
        self.assertEqual((changed["kind"], changed["bake"], changed["failed"]), ("bake", True, False))
        for code in (1, 75):
            failed = gate_auto.plan([path], picker=fake_picker, prober=lambda code=code: code)
            self.assertEqual((failed["bake"], failed["failed"]), (False, True))
            self.assertTrue(any("FAILED" in line for line in failed["why"]))

    def test_the_probe_runs_only_for_a_godot_only_change(self):
        calls = []
        def prober():
            calls.append(1)
            return 0
        gate_auto.plan(["bake/pits.py", "src/shared/map/height/ground_ways.gd"], picker=fake_picker, prober=prober)
        gate_auto.plan(["x.md"], picker=fake_picker, prober=prober)
        self.assertEqual(calls, [])
        gate_auto.plan(["src/shared/map/height/ground_ways.gd"], picker=fake_picker, prober=prober)
        self.assertEqual(calls, [1])

    def test_an_output_or_a_play_written_file_is_not_a_trigger(self):
        # BAKE.2: the manifest's inputs and code decide; data/world/world.json is the bake's own output and data/world/exits.json
        # is written by play (src/runtime/session/exit_database.gd)
        for path in ("data/world/world.json", "data/world/height.bin", "data/world/exits.json", "bake/stale.py"):
            self.assertNotEqual(gate_auto.kind_of(path), "bake", path)

    def test_code_picks_tests_and_a_mixed_change_takes_both(self):
        chosen = gate_auto.plan(["src/a.gd", "x.md"], picker=fake_picker)
        self.assertEqual((chosen["kind"], chosen["bake"], chosen["tests"]), ("code", False, ["alpha_smoke"]))
        mixed = gate_auto.plan(["src/a.gd", "bake/pits.py"], picker=fake_picker)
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
        known, new, shared, _how = gate_results.compare(sha, "x_smoke 1 1s\n")
        self.assertEqual((known, new, shared), (False, ["x_smoke"], []))
        gate_results.put_main(sha, "x_smoke 1 1s\ny_smoke 0 1s\nz_smoke 1 1s\n")
        known, new, shared, _how = gate_results.compare(sha, "x_smoke 1 1s\ny_smoke 1 1s\nz_smoke 0 1s\n")
        self.assertEqual((known, new, shared), (True, ["y_smoke"], ["x_smoke"]))
        stored = json.loads(gate_results.main_file(sha).read_text())
        self.assertEqual((stored["sha"], stored["reds"], stored["tests"]), (sha, ["x_smoke", "z_smoke"], 3))


if __name__ == "__main__":
    unittest.main()
