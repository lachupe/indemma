"""New/uncovered changed tools receive syntax checks without launching Godot."""
from tests.quick_gate_support import Scratch


class Syntax(Scratch):
    def gate(self):
        return self.run_in("tools/quick_gate.sh", "--base=HEAD")

    def test_new_invalid_shell_and_python_fail_without_engine(self):
        for name, text in (("uncovered.sh", "if then\n"), ("uncovered.py", "def broken(\n")):
            with self.subTest(name=name):
                path = self.repo / "tools" / name
                path.write_text(text)
                done = self.gate()
                self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
                self.assertIn(f"FAILED: syntax: tools/{name}", done.stdout)
                self.assertEqual(self.engine_ran(), [])
                path.unlink()

    def test_valid_scripts_and_deleted_tools_are_cheap(self):
        (self.repo / "tools/new.sh").write_text("#!/bin/bash\nprintf '%s' ok\n")
        (self.repo / "tools/new.py").write_text("raise RuntimeError('must not be imported')\n")
        (self.repo / "tools/thermal_log.sh").write_text("#!/bin/bash\ntrue\n")
        self.commit("tool to delete")
        (self.repo / "tools/thermal_log.sh").unlink()
        # New files remain untracked and therefore need syntax validation.
        (self.repo / "tools/another.py").write_text("VALUE = 1\n")
        done = self.gate()
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("0 broken", done.stdout)
        self.assertEqual(self.engine_ran(), [])
        self.assertFalse(list(self.repo.glob("tools/__pycache__/*")))
