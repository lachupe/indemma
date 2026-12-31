from __future__ import annotations

import json
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]

import place_by_hand as hand  # noqa: E402

from bake.room_rules import wall_kits  # noqa: E402
from bake.room_rules.room_facts import look  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402
from bake.shared import map_seed  # noqa: E402

SPEC = ROOT / "tools" / "place_by_hand" / "dwarf-old-kit-1228.json"
SHAPE = ("wall_kit", "masonry")
FITTED_KITS = ("dwarven", "dwarven_ruined")


def read(path):
    return json.loads(path.read_text(encoding="utf-8"))


class DwarfOldKit(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rows = {row["room"].removeprefix("map:"): row for row in read(SPEC)["rooms"]}
        cls.layer = read(ROOT / "data" / "overlays" / "layout_hand.json")["rooms"]

    def test_every_line_states_a_finish_of_a_kit_that_exists(self):
        for room, row in self.rows.items():
            self.assertTrue(set(SHAPE) & set(row["fields"]), room)
            if "wall_kit" in row["fields"]:
                kit = row["fields"]["wall_kit"]
                self.assertTrue(wall_kits.has_piece(wall_kits.table()["dwarven_default"].get(kit, kit), "wall"), room)

    def test_every_quote_is_from_its_own_rooms_words(self):
        catalogue = Catalogue.read(str(ROOT / "data/map"))
        for room, row in self.rows.items():
            words = " ".join(catalogue.field(room, "description").split()).lower()
            for quote in re.findall(r'"([^"]+)"', row["evidence"]):
                self.assertIn(quote.lower(), words, room)

    def test_stated_walls_bring_no_look_of_their_own_over_the_finish(self):
        for room, row in self.rows.items():
            walls = row["fields"].get("materials", {}).get("walls", "")
            self.assertEqual("", look.LOOK_OF_WALLS.get(walls, ""), room)

    def test_a_room_of_a_fitted_hall_is_left_fit_for_its_stone(self):
        keys = {}
        for room in map_seed.read_cached(hand.MAP).rooms:
            keys.update({"mm:%s" % room.id: room.key, "mume:%s" % room.id: room.key, room.key: room.key})
        for halls in wall_kits.row("dwarven")["fitted_rooms"].values():
            for name in halls:
                with self.subTest(name):
                    self.assertIn(name, keys)
                    held = self.layer.get(keys[name], {})
                    self.assertIn(held.get("wall_kit", "dwarven"), FITTED_KITS)
                    self.assertEqual("worked", held.get("masonry", "worked"))

    def test_the_hand_layer_holds_every_line(self):
        held_as = hand.stable_keys(set(self.rows))
        for room, row in self.rows.items():
            held = self.layer.get(held_as[room], {})
            for key, value in row["fields"].items():
                self.assertEqual(value, held.get(key), "%s %s" % (room, key))


if __name__ == "__main__":
    unittest.main()
