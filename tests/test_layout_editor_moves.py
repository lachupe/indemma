# tier: fast
import subprocess
import unittest
from pathlib import Path


class LayoutEditorMoves(unittest.TestCase):
    def test_layout_editor_moves(self):
        subprocess.run(
            ["node", "tests/layout_editor_moves.test.mjs"],
            cwd=Path(__file__).resolve().parents[1],
            check=True,
        )
