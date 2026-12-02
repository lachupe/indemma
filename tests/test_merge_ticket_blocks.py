"""Ticket records' merge conflicts resolved as appended blocks (tools/merge_ticket_blocks.py; FIX.789 follow-up).

    python3 -m unittest tests.test_merge_ticket_blocks
"""
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import merge_ticket_blocks  # noqa: E402

CONFLICTED = """---
id: "FIX.1"
<<<<<<< HEAD
status: "open"
=======
status: "needs-verification"
>>>>>>> origin/main
---

# FIX.1 — a ticket

## Handoff / resume

Updated: 2026-12-01
<<<<<<< HEAD
Slice 5, the branch's block.
=======
Slice 4, main's block.
>>>>>>> origin/main
"""


class MergeTicketBlocks(unittest.TestCase):
    def test_body_keeps_both_blocks_and_front_matter_takes_main(self):
        text = merge_ticket_blocks.resolve(CONFLICTED)
        self.assertIn('status: "needs-verification"', text)
        self.assertNotIn('status: "open"', text)
        self.assertLess(text.index("Slice 5, the branch's block."), text.index("Slice 4, main's block."))
        self.assertNotRegex(text, r"(?m)^(<<<<<<<|=======|>>>>>>>)")

    def test_a_diff3_base_section_is_dropped(self):
        text = merge_ticket_blocks.resolve("---\nid: x\n---\n<<<<<<< HEAD\nours\n||||||| base\nold\n=======\ntheirs\n>>>>>>> m\n")
        self.assertEqual(text.split("\n")[3:5], ["ours", "theirs"])
        self.assertNotIn("old", text)

    def test_the_tool_rewrites_files_and_says_when_markers_stay(self):
        with tempfile.TemporaryDirectory() as tmp:
            good, bad = Path(tmp, "good.md"), Path(tmp, "bad.md")
            good.write_text(CONFLICTED)
            bad.write_text("<<<<<<< HEAD\nnever closed\n")
            done = subprocess.run([sys.executable, str(ROOT / "tools/merge_ticket_blocks.py"), str(good)], capture_output=True, text=True)
            self.assertEqual(done.returncode, 0, done.stderr)
            self.assertNotIn("<<<<<<<", good.read_text())
            done = subprocess.run([sys.executable, str(ROOT / "tools/merge_ticket_blocks.py"), str(bad)], capture_output=True, text=True)
            self.assertEqual(done.returncode, 1)


if __name__ == "__main__":
    unittest.main()
