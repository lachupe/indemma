import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]

import place_by_hand as hand  # noqa: E402

from bake.room_rules import wall_kits  # noqa: E402


class TownWallSpecs(unittest.TestCase):
    def test_every_applied_town_wall_reaches_its_stable_room(self):
        folder = ROOT / "tools" / "place_by_hand"
        specs = [json.loads((folder / f"{name}_walls.json").read_text(encoding="utf-8"))
                 for name in ("havens_open", "havens_child", "rivendell_open", "rivendell_child", "lorien_guard")]
        layout = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        keys = hand.stable_keys({row["room"].removeprefix("map:") for spec in specs for row in spec["rooms"]})
        for spec in specs:
            with self.subTest(spec=spec["name"]):
                applied = json.loads((folder / "applied" / (spec["name"] + ".json")).read_text(encoding="utf-8"))
                self.assertCountEqual(applied, [f"rooms {row['room']} wall_kit" for row in spec["rooms"]])
                for row in spec["rooms"]:
                    kit = row["fields"]["wall_kit"]
                    self.assertIn(kit, wall_kits.kits())
                    room = hand.keyed(row["room"], keys)
                    self.assertEqual(layout[room]["wall_kit"], kit, row["room"])
