from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]

import place_by_hand as hand  # noqa: E402

from bake.room_rules import wall_kits  # noqa: E402

SPEC = ROOT / "tools" / "place_by_hand" / "elven-old-kit-1228.json"
WHITE = "havens_wall"
WINDOWS = "havens_house"
CARVED_RUIN = "elven_edhil_blind_ruined"
CHOSEN = {
    WHITE: (1494, 114535, 1365),
    "havens_guard": (114531,),
    CARVED_RUIN: (13398, 13399, 13400, 13401, 13402, 13403, 13405, 13410, 13411, 13412),
    "rivendell_wall": (13404, 13408),
    "elven_edhil_ruined": (108323,),
    "elven_house_ruined": (13413,),
}
SIDED = {114532: "west", 114534: "south", 114536: "west", 1357: "west"}
SHAPE = ("wall_kit", "wall_kits_by_side")


def read(path):
    return json.loads(path.read_text(encoding="utf-8"))


class ElvenOldKit(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.lines = {row["room"].removeprefix("map:"): row["fields"] for row in read(SPEC)["rooms"]}
        cls.keys = hand.stable_keys(set(cls.lines))
        cls.layer = read(ROOT / "data" / "overlays" / "layout_hand.json")["rooms"]

    def test_the_spec_states_the_chosen_walls_and_no_other_room(self):
        chosen = {str(room): {"wall_kit": kit} for kit, rooms in CHOSEN.items() for room in rooms}
        for room, side in SIDED.items():
            chosen[str(room)] = {"wall_kit": WHITE, "wall_kits_by_side": {side: WINDOWS}}
        self.assertEqual(chosen, {room: {key: value for key, value in fields.items() if key in SHAPE}
                                  for room, fields in self.lines.items()})

    def test_every_kit_named_exists(self):
        for room, fields in self.lines.items():
            for kit in [fields["wall_kit"], *fields.get("wall_kits_by_side", {}).values()]:
                self.assertTrue(wall_kits.row(kit)["files"]["wall"], room)

    def test_the_hand_layer_holds_every_line(self):
        for room, fields in self.lines.items():
            held = self.layer.get(self.keys[room], {})
            for key, value in fields.items():
                self.assertEqual(value, held.get(key), "%s %s" % (room, key))


if __name__ == "__main__":
    unittest.main()
