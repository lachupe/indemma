from __future__ import annotations

import copy
import json
import re
import sys
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from bake.edges import kit_face  # noqa: E402
from bake.room_rules import wall_kits  # noqa: E402
from tests.test_edges_kits import OPEN_PAIR, PAIR, face, side, world  # noqa: E402

GREAT_GATE = "dwarven_great_gate"
GATE_ROW = {"dir": "dwarven", "base": "worked", "own_colour": True, "leaf": "stone",
            "files": {"wall": "../house_parts/dwarven/wall", "gate": "../house_parts/dwarven/gate-wide"},
            "own_leaf": {"leaf": GREAT_GATE}}
GABIL_FELAK = ("60", "61", "62", "63", "64", "67", "68", "73")


def map_rooms():
    found = {}
    for path in (ROOT / "data" / "map" / "rooms").iterdir():
        for block in re.split(r"^room ", path.read_text(encoding="utf-8"), flags=re.MULTILINE):
            number = re.search(r"^id (\d+)$", block, re.MULTILINE)
            if number and number.group(1) in GABIL_FELAK:
                name = re.search(r"^name (.*)$", block, re.MULTILINE)
                words = " ".join(re.findall(r"^\|(.*)$", block, re.MULTILINE))
                found[number.group(1)] = {"name": name.group(1), "area": "the Blue Mountains", "description": words}
    return found


class DwarvenKeeps(unittest.TestCase):
    def test_a_stated_great_gate_wins_over_the_retirement_of_dwarven_walls(self):
        table = copy.deepcopy(wall_kits.table())
        table["kits"].setdefault(GREAT_GATE, GATE_ROW)
        faces = {"1": face(kit="dwarven_hall"), "2": face(kit="dwarven_hall")}
        hand = {"1": {"doorway_kits": {"east": GREAT_GATE}}}
        record = side("open")
        with mock.patch.object(wall_kits, "table", return_value=table), \
                mock.patch.object(kit_face, "stated", lambda held, rid, at, narrowed=False, walled_arch=False: dict(faces[rid])):
            kit_face.annotate(world(OPEN_PAIR, PAIR, hand=hand), record)
            self.assertEqual(GREAT_GATE, record["doorway"]["kit"])
            self.assertEqual(wall_kits.kit_file(wall_kits.row(GREAT_GATE)["files"]["gate"]), record["doorway"]["file"].removesuffix(".glb"))
            for people in ("", "dwarven"):
                self.assertEqual(GREAT_GATE, wall_kits.renewed("worked", GREAT_GATE, "", {}, people, {"area": "the Blue Mountains"})[0])

    def test_the_natural_walls_of_gabil_felak_stay_natural_and_rough(self):
        rooms = map_rooms()
        self.assertEqual(set(GABIL_FELAK), set(rooms))
        for rid, said in rooms.items():
            drawn = wall_kits.renewed("natural", "dwarven_cavern", "", {"walls": "living_rock"}, "dwarven", said)[0]
            self.assertEqual("dwarven_cavern", drawn, rid)
        self.assertEqual("natural", wall_kits.base("dwarven_cavern"))
        self.assertFalse(wall_kits.built("dwarven_cavern"))

    def test_the_old_mine_of_the_blue_mountains_has_no_rule_of_its_own(self):
        table = wall_kits.table()
        for part in ("places", "retired", "dwarven_default"):
            self.assertNotRegex(json.dumps(table[part]), r"(?i)old[- _]mine")
        rooms = json.loads((ROOT / "data" / "overlays" / "layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        own = [key for key, row in rooms.items() if isinstance(row, dict) and "old-mine" in json.dumps(row)
               and ("wall_kit" in row or "wall_kits_by_side" in row or "doorway_kits" in row)]
        self.assertEqual([], own)


if __name__ == "__main__":
    unittest.main()
