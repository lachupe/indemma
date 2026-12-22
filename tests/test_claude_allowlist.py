"""tools/claude_allowlist.py: the Bash allowlist is read off the manuals, never typed (AGT.7)."""
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import claude_allowlist  # noqa: E402


class Allowlist(unittest.TestCase):
    def setUp(self):
        self.root = Path(tempfile.mkdtemp(prefix="allowlist-test-"))
        self.addCleanup(__import__("shutil").rmtree, self.root, True)
        for name in ("tools/quick_gate.sh", "tools/machine.sh", "tools/land.sh", "tools/audit.py", "run.sh", "tests/run_all.sh"):
            (self.root / name).parent.mkdir(parents=True, exist_ok=True)
            (self.root / name).write_text("#!/bin/sh\n")
        (self.root / "docs/manual").mkdir(parents=True)
        (self.root / ".claude/agents").mkdir(parents=True)
        (self.root / "AGENTS.md").write_text("Run `tools/quick_gate.sh --auto` and `./run.sh --headless`; not `tools/missing.sh`.\n")
        (self.root / "docs" / "manual" / "a.md").write_text("`GODOT_SLOTS=2 tools/machine.sh --show`, `python3 tools/audit.py x`, `tools/land.sh --gate`, `nice -n 19 tests/run_all.sh`\n")
        (self.root / ".claude/agents/w.md").write_text("`tools/quick_gate.sh`, `tests/run_all.sh --jobs=2`\n")

    def test_commands_come_from_code_spans_of_existing_scripts(self):
        self.assertEqual(claude_allowlist.commands(self.root),
                         ["python3 tools/audit.py", "run.sh", "tests/run_all.sh", "tools/machine.sh", "tools/quick_gate.sh"])

    def test_the_list_has_no_nice_wrapper_and_never_a_landing_script(self):
        allow = claude_allowlist.allowlist(self.root)
        self.assertIn("Bash(tools/quick_gate.sh *)", allow)
        self.assertIn("Bash(run.sh *)", allow)
        self.assertFalse([a for a in allow if "nice -n" in a or "land.sh" in a])
        self.assertEqual(claude_allowlist.settings(self.root)["permissions"]["allow"], allow)

    def test_the_real_manuals_name_the_gate_and_the_slot_helper(self):
        allow = claude_allowlist.allowlist()
        for command in ("tools/quick_gate.sh", "tools/machine.sh", "tools/godot_slot.sh"):
            self.assertIn(f"Bash({command} *)", allow)
        self.assertFalse([a for a in allow if "nice -n" in a])


if __name__ == "__main__":
    unittest.main()
