from __future__ import annotations

import json
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
KITS = json.loads((ROOT / "data/props/wall_kits.json").read_text(encoding="utf-8"))
STAIRS = json.loads((ROOT / "data/house_kit/dwarven_stairs.json").read_text(encoding="utf-8"))
ROCK = ("dwarven_cavern", "dwarven_hewn")


class MoriaPillarsAndStairs(unittest.TestCase):
    def test_hewn_and_cave_rock_stand_the_new_pillar_parts(self):
        for name in ROCK:
            parts = KITS["kits"][name]["pillar_parts"]
            self.assertEqual({"foot", "shaft", "head"}, set(parts), name)
            for part in parts.values():
                self.assertIn("house_parts/dwarven/pillar-", part)
                self.assertTrue((ROOT / "assets" / part.removeprefix("../")).with_suffix(".glb").is_file(), part)

    def test_a_rock_wall_does_not_drop_its_pillar_parts(self):
        for name in ("map_props.gd", "terrain_dressing.gd"):
            text = (ROOT / "src/runtime/rooms" / name).read_text(encoding="utf-8")
            for line in text.splitlines():
                if "CaveKit.pillar_parts(room.wall_kit" in line:
                    before = text[:text.index(line)].splitlines()[-1]
                    self.assertNotIn("WallKits.base", before + line, name)

    def test_every_dwarven_wall_keeps_the_dwarven_stair(self):
        for name in ROCK + ("dwarven_hall", "dwarven_hall_ruined"):
            self.assertIn(name, STAIRS["kits"], name)


if __name__ == "__main__":
    unittest.main()
