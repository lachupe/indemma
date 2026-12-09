"""FEAT.303: one owner of where people stand. The room's active area (src/runtime/rooms/active_area.gd, ActiveArea; the
runtime's RoomArea) is the only notion of a clear middle and its ways: no code keeps the old walkable cross, the old
thin-middle weighting or a clearing of its own (the names below, ratchet 0 across the tree).
The land cover's pieces read it too (FEAT.298: PiecePlacer's clear places), so no file is exempt.

    python3 -m unittest tests.test_active_area_names
"""
# guards: src/*.gd bake/*.py tools/*.py tools/*.gd tests/*.gd tests/*.py
import re
import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FORBIDDEN = re.compile(r"TerrainFacts\.CLEARANCE|\bborder_point\b|\bborder_weight\b|\bBORDER_BAND\b|\bBORDER_GAP\b"
                       r"|RoomMobs\.LANE|\bCLEAR_MIDDLE\b")


class OneActiveArea(unittest.TestCase):
    def test_no_old_clearance_names(self):
        files = subprocess.run(["git", "ls-files", "src", "bake", "tools", "tests"], cwd=ROOT, capture_output=True,
                               text=True, check=True).stdout.split()
        found = []
        for path in files:
            if not path.endswith((".gd", ".py", ".gdshader", ".gdshaderinc")) or path == "tests/test_active_area_names.py":
                continue
            text = (ROOT / path).read_text(encoding="utf-8", errors="replace")
            for number, line in enumerate(text.splitlines(), 1):
                if FORBIDDEN.search(line):
                    found.append(f"{path}:{number}: {line.strip()[:100]}")
        self.assertEqual(found, [], "the old clearances are gone; ask ActiveArea / RoomArea instead")


if __name__ == "__main__":
    unittest.main()
