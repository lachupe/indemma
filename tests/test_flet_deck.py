# tier: python
# guards: tools/house_lab/lorien_parts.py assets/house_parts/lorien
from __future__ import annotations

import collections
import sys
import unittest
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from tools.house_lab import part_mesh  # noqa: E402

LORIEN = ROOT / "assets" / "house_parts" / "lorien"
CELL = 16.0
GROOVE = -0.02
WELD = 4


def board_edges(surfaces: list[dict]) -> dict[frozenset, int]:
    used = collections.Counter()
    for each in surfaces:
        spots = each["vertices"].astype(float)
        for triangle in each["triangles"]:
            corners = spots[triangle]
            facing = np.cross(corners[1] - corners[0], corners[2] - corners[0])[1]
            if facing <= 0.0 or corners[:, 1].min() < GROOVE or corners[:, 1].max() > 0.001:
                continue
            named = [tuple(np.round(corner, WELD)) for corner in corners]
            used.update(frozenset((named[i], named[(i + 1) % 3])) for i in range(3))
    return used


class FletDeck(unittest.TestCase):
    def test_the_boards_join_corner_to_corner_so_that_no_slit_opens_between_them_from_afar(self) -> None:
        used = board_edges(part_mesh.read(LORIEN / "flet-deck.glb"))
        self.assertTrue(used)
        reach = max(abs(corner[2]) for edge in used for corner in edge)
        for edge, times in used.items():
            if times == 1:
                a, b = (np.array(corner) for corner in edge)
                rim = all(abs(abs(p[2]) - reach) < 0.001 for p in (a, b)) or abs(a[2] - b[2]) > 0.001
                self.assertTrue(rim, (a.tolist(), b.tolist()))

    def test_decks_side_by_side_do_not_lie_over_each_other(self) -> None:
        for name in ("flet-deck", "deck-far"):
            low, high = part_mesh.bounds(part_mesh.read(LORIEN / f"{name}.glb"))
            for axis in (0, 2):
                self.assertLessEqual(float(high[axis]), CELL / 2, name)
                self.assertGreaterEqual(float(low[axis]), -CELL / 2, name)


if __name__ == "__main__":
    unittest.main()
