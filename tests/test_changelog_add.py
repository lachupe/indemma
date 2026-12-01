"""tools/changelog_add.py writes no entry for a `Changelog: none (...)` trailer (741bd785b wrote four
`## 2026-11-08 — none (...)` entries to main's CHANGELOG), and still writes a real one beside it."""
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TOOL = ROOT / "tools" / "changelog_add.py"


class NoneTrailers(unittest.TestCase):
    def run_tool(self, *texts: str) -> str:
        with tempfile.TemporaryDirectory() as scratch:
            changelog = Path(scratch) / "CHANGELOG.md"
            changelog.write_text("# Changelog\n\n## 2026-01-01 — An old entry\n\nIts body.\n")
            command = [sys.executable, str(TOOL), "--changelog", str(changelog), "--archive",
                       str(Path(scratch) / "archive.md"), "--today", "2026-11-08"]
            for text in texts:
                command += ["--text", text]
            subprocess.run(command, check=True, capture_output=True, text=True, cwd=ROOT)
            return changelog.read_text()

    def test_none_trailers_write_nothing(self):
        written = self.run_tool("none", "None (ceiling only)", "none: tests only", "  NONE  ")
        self.assertNotIn("none", written.lower().replace("# changelog", ""))
        self.assertIn("## 2026-01-01 — An old entry", written)

    def test_real_entry_beside_none(self):
        written = self.run_tool("none (ceiling only)", "Caves have their walls drawn once")
        self.assertIn("## 2026-11-08 — Caves have their walls drawn once", written)
        self.assertNotIn("— none", written)

    def test_a_title_starting_with_none_word_stays(self):
        written = self.run_tool("Nonexistent rooms no longer draw sides")
        self.assertIn("## 2026-11-08 — Nonexistent rooms no longer draw sides", written)


if __name__ == "__main__":
    unittest.main()
