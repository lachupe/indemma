# tier: fast
import subprocess
from pathlib import Path


def test_layout_editor_moves():
    subprocess.run(
        ["node", "tests/layout_editor_moves.test.mjs"],
        cwd=Path(__file__).resolve().parents[1],
        check=True,
    )
