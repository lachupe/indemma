"""tools/lib/gate_phase.sh: which tests run after the bake. A Python module only by its own `# reads: world` line, never by the
paths its text names; a smoke by its tier (fast before, the rest after)."""
import os
import subprocess
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LIB = os.path.join(ROOT, "tools", "lib", "gate_phase.sh")


def phase_of(tests_dir, name, phase):
    script = f'source "{LIB}"; phase={phase}; in_phase "{name}"'
    done = subprocess.run(["bash", "-c", script], env=dict(os.environ, GATE_PHASE_TESTS=tests_dir))
    return done.returncode == 0


class GatePhase(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.dir = self.tmp.name
        files = {
            "test_declared.py": '"""Reads the bake."""\n# reads: world\nimport os\n',
            "test_names_world.py": '"""Names data/world/people.json and readings_x.json in its text only."""\nimport os\n',
            "tiers.txt": "a_smoke fast\nb_smoke map\nc_smoke nightly\n",
        }
        for name, text in files.items():
            with open(os.path.join(self.dir, name), "w", encoding="utf-8") as handle:
                handle.write(text)

    def tearDown(self):
        self.tmp.cleanup()

    def test_a_declared_module_runs_after_the_bake_only(self):
        self.assertTrue(phase_of(self.dir, "tests.test_declared", "after"))
        self.assertFalse(phase_of(self.dir, "tests.test_declared", "before"))

    def test_a_module_that_only_names_world_paths_runs_before(self):
        self.assertTrue(phase_of(self.dir, "tests.test_names_world", "before"))
        self.assertFalse(phase_of(self.dir, "tests.test_names_world", "after"))

    def test_smokes_by_tier(self):
        self.assertTrue(phase_of(self.dir, "a_smoke", "before"))
        self.assertTrue(phase_of(self.dir, "b_smoke", "after"))
        self.assertTrue(phase_of(self.dir, "scripts_compile_smoke", "before"))

    def test_the_edge_producer_contract_runs_before_the_bake(self):
        self.assertTrue(phase_of(os.path.join(ROOT, "tests"), "tests.test_edges_no_land", "before"))


if __name__ == "__main__":
    unittest.main()
