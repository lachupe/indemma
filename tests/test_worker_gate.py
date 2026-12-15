import json
import sys
import unittest

from tests.quick_gate_support import Scratch, pick_tests
import gate_results


class WorkerGate(Scratch):
    def write(self, name, text):
        path = self.repo / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)

    def test_worker_selects_direct_checks_and_landing_reaches_the_rest(self):
        self.write("tools/direct.py", "path = 'data/thing.json'\n")
        self.write("tools/transitive.py", "import direct\n")
        self.write("tests/test_client.py", "import direct\n")
        self.write("tests/test_deeper.py", "import transitive\n")
        self.write("tests/test_input.py", "path = 'data/thing.json'\n")
        self.write("tests/test_guard.py", "# guards: data/thing.json\n")
        self.write("tests/test_scan.py", "# guards: data/*.json\n")
        self.write("tests/test_slow.py", "import direct\n")
        self.write("tests/test_world.py", "# reads: world\nimport direct\n")
        self.write("tests/test_slot.py", "# runs: godot\nimport direct\n")
        self.write("tests/landing_python.txt", "test_slow.py\n")
        changed = ["data/thing.json", "tools/direct.py", "tests/test_fine.py", "tests/test_slow.py"]
        quick, _ = pick_tests.python_reach(changed, self.repo, worker=True)
        self.assertEqual(set(quick), {"test_fine", "test_client", "test_guard", "test_input"})
        full, _ = pick_tests.python_reach(changed, self.repo)
        self.assertEqual(set(full) - set(quick), {"test_deeper", "test_scan", "test_slow", "test_world", "test_slot"})

    def test_a_prop_transform_keeps_near_readers_guards_and_other_edits(self):
        path = pick_tests.PROP_RULES
        self.write("tools/reader.py", f"FILE = {path!r}\n")
        self.write("tools/logic.py", "import reader\n")
        self.write("tests/test_near.py", "import reader\n")
        self.write("tests/test_far.py", "import logic\n")
        self.write("tests/test_excluded.py", "import logic\n")
        self.write("tests/python_on_demand.txt", "test_excluded.py\n")
        self.write("tests/test_guard.py", "# guards: data/props/*\n")
        self.write("tests/test_other.py", "import logic\n")
        cases = [([path], True), ([path], False), ([path, "tools/reader.py"], True)]
        for changed, visual in cases:
            with self.subTest(changed=changed, visual=visual):
                found, _ = pick_tests.python_reach(changed, self.repo, prop_transforms=visual)
                self.assertTrue({"test_near", "test_guard", "test_excluded"} <= set(found))
                self.assertEqual("test_far" in found, not visual or len(changed) > 1)

    def test_cart_change_selects_local_geometry_then_world_checks(self):
        path = pick_tests.PROP_RULES
        piece = {"piece": "kit"}
        rules = {"kinds": {"cart": {"pieces": [piece]}}}
        self.write(path, json.dumps(rules))
        self.write("tests/prop_footprint_smoke.gd", "")
        self.write("tests/props_smoke.gd", "")
        with (self.repo / "tests/tiers.txt").open("a") as out:
            out.write("prop_footprint_smoke fast\nprops_smoke map\n")
        self.write("tools/reader.py", f"FILE = {path!r}\n")
        self.write("tools/logic.py", "import reader\n")
        self.write("tests/test_far.py", "import logic\n")
        base = self.commit("prop definition")
        self.git("update-ref", "refs/remotes/origin/main", base)
        piece["yaw"] = 1.57
        self.write(path, json.dumps(rules))
        head = self.commit("rotate")
        for flags in ([], ["--landing"]):
            result = self.run_in("tools/quick_gate.sh", "--no-fetch", "--no-cache", *flags)
            self.assertEqual(result.returncode, 0, result.stdout)
            self.assertEqual(self.engine_ran(), ["prop_footprint_smoke", "props_smoke"] if flags else ["prop_footprint_smoke"])
        piece["piece"] = "replacement"
        self.write(path, json.dumps(rules))
        command = ["tools/pick_tests.py", "--python-modules", "--landing", f"--base={base}", f"--files={path}"]
        for flags in ([], [f"--head={head}"]):
            result = self.run_in(*command, *flags)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual("tests.test_far" in result.stdout.split(), not flags)

    def test_unknown_or_structural_prop_edits_keep_full_reach(self):
        before = {"kinds": {"barrow": {"pieces": [{"piece": "kit"}]}}}
        changed = {"pieces": [{"piece": "kit", "yaw": 1.57}]}
        self.assertTrue(pick_tests.prop_transforms_only(before, {"kinds": {"barrow": changed}}))
        for spec in (changed | {"place": "edge"}, {"pieces": [{"piece": "other"}]},
                     {"pieces": [{"piece": "kit", "yaw": "bad"}]}, {"pieces": []}, None):
            self.assertFalse(pick_tests.prop_transforms_only(before, {"kinds": {"barrow": spec}}))

    def test_lint_failure_blocks_the_worker_even_with_a_passing_extra(self):
        self.write("tools/gdlint_check.py", "import sys\nsys.exit(int(sys.argv[1] == 'check'))\n")
        self.write("tests/alpha_smoke.gd", "# changed\n")
        done = self.run_in("tools/quick_gate.sh", "--no-fetch", "--add-test=gamma_smoke")
        self.assertEqual(done.returncode, 1, done.stdout)
        self.assertIn("gamma_smoke", self.engine_ran())
        record = json.loads((self.repo / ".git/gate-results" / f"{self.git('rev-parse', 'HEAD')}.json").read_text())
        self.assertIn("gdlint", record["bad_checks"])
        self.assertFalse(gate_results.accepted(record, handover=True)[0])

    def test_worker_record_cannot_authorize_landing_and_phases_keep_map_checks(self):
        self.write("tests/architecture_smoke.gd", "# architecture\n")
        with (self.repo / "tests/tiers.txt").open("a") as out:
            out.write("architecture_smoke fast\n")
        base = self.commit("landing checks")
        self.git("update-ref", "refs/remotes/origin/main", base)
        self.write("tests/gamma_smoke.gd", "# changed\n")
        self.write("tests/test_slow.py", "# reads: world\nimport unittest\nclass Test(unittest.TestCase):\n    def test_fail(self): self.fail('after only')\n")
        head = self.commit("edit map tests")
        result = self.run_in("tools/quick_gate.sh", "--no-fetch")
        self.assertEqual(result.returncode, 0, result.stdout)
        self.assertEqual(self.engine_ran(), ["scripts_compile_smoke"])
        record = json.loads((self.repo / ".git/gate-results" / f"{head}.json").read_text())
        self.assertTrue(gate_results.accepted(record, handover=True)[0])
        self.assertFalse(record["full_gate"])
        self.assertNotEqual(self.run_in(sys.executable, "tools/gate_results.py", "accept").returncode, 0)
        for phase in ("before", "after", ""):
            with self.subTest(phase=phase):
                done = self.run_in("tools/quick_gate.sh", f"--base={base}", "--no-cache", GATE_MAIN_REF=base, GATE_PHASE=phase)
                self.assertEqual(done.returncode, 0 if phase == "before" else 1, done.stdout)
                ran = self.engine_ran()
                self.assertEqual("architecture_smoke" in ran, phase != "after")
                self.assertEqual("gamma_smoke" in ran, phase != "before")
                self.assertEqual("after only" in done.stdout, phase != "before")


if __name__ == "__main__":
    unittest.main()
