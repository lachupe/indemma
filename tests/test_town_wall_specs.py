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
        names = (
            "havens_open_walls", "havens_child_walls", "rivendell_open_walls", "rivendell_child_walls",
            "lorien_guard_walls", "bree_house_walls", "fornost_gate_towers", "fornost_house_walls",
            "tharbad_tower_kit",
        )
        specs = [json.loads((folder / f"{name}.json").read_text(encoding="utf-8")) for name in names]
        layout = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        texts = [json.loads(path.read_text(encoding="utf-8")) for path in folder.glob("*.json")]
        dropped = {(row["room"], field) for spec in texts if isinstance(spec.get("rooms"), list)
                   for row in spec["rooms"] if isinstance(row, dict) for field in row.get("drop", {})}
        keys = hand.stable_keys({row["room"].removeprefix("map:") for spec in specs for row in spec["rooms"]})
        for spec in specs:
            with self.subTest(spec=spec["name"]):
                applied = json.loads((folder / "applied" / (spec["name"] + ".json")).read_text(encoding="utf-8"))
                self.assertCountEqual(applied, hand.stated(spec))
                for row in spec["rooms"]:
                    kit = row["fields"]["wall_kit"]
                    self.assertIn(kit, wall_kits.kits())
                    room = hand.keyed(row["room"], keys)
                    for field, value in row["fields"].items():
                        if (row["room"], field) in dropped and field not in layout.get(room, {}):
                            continue
                        self.assertEqual(layout[room][field], value, row["room"])
