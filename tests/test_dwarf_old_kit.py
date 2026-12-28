from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]

import place_by_hand as hand  # noqa: E402

from bake.room_rules import wall_kits  # noqa: E402
from bake.room_rules.room_facts import look  # noqa: E402

SPEC = ROOT / "tools" / "place_by_hand" / "dwarf-old-kit-1228.json"
CAVE = {"masonry": "natural"}
ROUGH_CUT = {"masonry": "hewn"}
PANEL = {"wall_kit": "finish_oak_panel"}
BOARD = {"wall_kit": "finish_gapped_board"}
CABIN = {"wall_kit": "finish_pale_wood_blind"}
KEPT = {"wall_kit": "dwarven"}
CHOSEN = [
    (CAVE, (119141, 119142, 119191, 116116, 751, 109552, 11142, 119834)),
    (ROUGH_CUT, (118957, 119183, 119254, 119256, 116121, 17683, 17682, 767, 771, 772, 747, 748, 102622)),
    (PANEL, (120175, 120176, 119726, 119729, 95151, 108504)),
    (BOARD, (769, 770, 13756)),
    (CABIN, (878, 973)),
    ({"wall_kit": "finish_drape"}, (119730,)),
    ({"wall_kit": "dwarven", "masonry": "worked"}, (119386,)),
    (KEPT, (119135, 95150, 13752, 120172, 119725, 119727, 119728)),
    ({"wall_kit": "dwarven_ruined"}, (766,)),
]
FITTED = {"space:end-of-a-corridor-halls": "mm:807", "space:corridor-by-massive-metal-doors": "mume:4397749",
          "space:arched-tunnel": "mm:119386"}
SHAPE = ("wall_kit", "masonry")


def read(path):
    return json.loads(path.read_text(encoding="utf-8"))


class DwarfOldKit(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.lines = {row["room"].removeprefix("map:"): row["fields"] for row in read(SPEC)["rooms"]}
        cls.keys = hand.stable_keys(set(cls.lines))
        cls.layer = read(ROOT / "data" / "overlays" / "layout_hand.json")["rooms"]

    def test_the_spec_states_the_chosen_finishes_and_no_other_room(self):
        chosen = {str(room): fields for fields, rooms in CHOSEN for room in rooms}
        self.assertEqual(chosen, {room: {key: value for key, value in fields.items() if key in SHAPE}
                                  for room, fields in self.lines.items()})

    def test_every_kit_named_exists(self):
        for room, fields in self.lines.items():
            if "wall_kit" in fields:
                self.assertTrue(wall_kits.row(fields["wall_kit"])["files"]["wall"], room)

    def test_stated_walls_agree_with_the_finish(self):
        self.assertEqual("", look.LOOK_OF_WALLS.get(self.lines["119386"]["materials"]["walls"], ""))
        self.assertEqual("marble", self.lines["119386"]["materials"]["walls"])
        self.assertEqual("living_rock", self.lines["109552"]["materials"]["walls"])

    def test_the_fitted_halls_name_their_new_rooms(self):
        fitted = wall_kits.row("dwarven")["fitted_rooms"]
        for space, key in FITTED.items():
            self.assertIn(key, fitted[space])

    def test_the_hand_layer_holds_every_line(self):
        for room, fields in self.lines.items():
            held = self.layer.get(self.keys[room], {})
            for key, value in fields.items():
                self.assertEqual(value, held.get(key), "%s %s" % (room, key))


if __name__ == "__main__":
    unittest.main()
