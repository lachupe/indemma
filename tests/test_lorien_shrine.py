from __future__ import annotations

import json
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT)]

from tools.house_lab import lorien_parts, lorien_shrine  # noqa: E402

FOLDER = ROOT / "assets/house_parts/lorien"


class LorienShrineTest(unittest.TestCase):
    def test_every_part_a_room_stands_is_modelled_and_shipped(self):
        aloft = json.loads((ROOT / "data/props/aloft_tree.json").read_text(encoding="utf-8"))
        named = set(aloft["tree_rings"].values())
        for row in aloft["ground_stands"].values():
            named |= set(row["stands"])
        for stands in aloft["kept_stands"].values():
            named |= set(stands)
        for name in sorted(named):
            self.assertIn(name, {**lorien_parts.PARTS, **lorien_shrine.PARTS})
            self.assertTrue((FOLDER / (name + ".glb")).is_file(), name)

    def test_the_shipped_parts_are_what_the_script_models(self):
        with tempfile.TemporaryDirectory() as out, mock.patch.object(sys, "argv", ["lorien_shrine", "--out", out]), mock.patch("builtins.print"):
            lorien_shrine.main()
            for name in lorien_shrine.PARTS:
                made = (Path(out) / (name + ".glb")).read_bytes()
                self.assertEqual(made, (FOLDER / (name + ".glb")).read_bytes(), name)


if __name__ == "__main__":
    unittest.main()
