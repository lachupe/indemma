from __future__ import annotations

import json
import unittest
from pathlib import Path

from bake.layout_py import overlay_check

ROOT = Path(__file__).resolve().parents[1]


class TharbadLorienOldWallsTest(unittest.TestCase):
    def test_tharbad_warehouse_wall_kits(self):
        rooms = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        for rk in ("mume:13315265", "mm:11605"):
            entry = rooms[rk]
            self.assertEqual(overlay_check.patch_error(entry), "", rk)
            self.assertEqual(entry.get("wall_kit"), "tharbad_town", rk)


if __name__ == "__main__":
    unittest.main()
