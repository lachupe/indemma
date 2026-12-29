from __future__ import annotations

import gzip
import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from bake.room_rules import wall_kits  # noqa: E402

OLD_FOLDERS = ("wallkits/", "cavekit/", "dungeonkit/")
KEPT_FOLDERS = ("wallkits/low_walls/", "wallkits/eaves/")
DWARVEN_WAITING = {"dwarven", "dwarven_ruined", "dwarven_defiled", "dwarven_cut"}
CAVE_ROCK = {"cut_rock"}
OLD_KIT_ROWS = DWARVEN_WAITING | CAVE_ROCK | {
    "elven", "elven_edhil_blind_ruined", "elven_edhil_hall_ruined", "elven_edhil_ruined", "elven_house", "elven_house_ruined",
    "elven_ruined", "mannish", "mannish_ruined", "numenorean", "numenorean_ruined", "orcish", "orcish_hewn"}
HAND_ROWS_LEFT_TO_THEIR_PLACE = {"mm:3777", "mume:2496138", "mume:3814097", "mume:8944781"}
NUMENOREAN_PILLAR_TO_MODEL = {
    "finish_black_rock", "finish_mossy_brick", "finish_mould", "finish_old_brick", "finish_rust_tube", "finish_smooth_rock",
    "fornost_blind", "fornost_house", "fornost_mended", "fornost_ruined", "old_stone", "old_stone_blind", "old_stone_ruined",
    "tharbad_house", "tharbad_town"}
TIMBER_POST_TO_MODEL = {
    "bree_blind", "bree_board", "bree_board_blind", "bree_brick", "bree_footed", "bree_house", "bree_stone", "bree_stone_blind",
    "finish_blue_board", "finish_blue_plaster", "finish_blue_plaster_inside", "finish_drape", "finish_drape_inside",
    "finish_gapped_board", "finish_green_board", "finish_green_plaster", "finish_green_plaster_inside", "finish_grimy_board",
    "finish_hedge_board", "finish_log_post", "finish_mahogany", "finish_mahogany_inside", "finish_oak_panel", "finish_ochre_board",
    "finish_pale_wood", "finish_pale_wood_blind", "finish_red_plaster", "finish_silver_stone", "finish_sooty_brick",
    "finish_stall", "finish_wool", "finish_yellow_board", "finish_yellow_plaster", "tall_board_opening"}
ELVEN_PILLAR_TO_MODEL = {"lorien_guard"}
BORROWED_WHILE_UNMODELLED = {
    **{"numenorean/pillar-%s" % part: NUMENOREAN_PILLAR_TO_MODEL for part in ("foot", "shaft", "head")},
    **{"timber/post-%s" % part: TIMBER_POST_TO_MODEL for part in ("foot", "shaft", "head")},
    **{"elven/pillar-%s" % part: ELVEN_PILLAR_TO_MODEL for part in ("foot", "shaft", "head")}}
DWARF_BUILT_ROOMS_STILL_OLD = {"5128"}


def is_old(own):
    path = wall_kits.kit_file(str(own))
    return path.startswith(OLD_FOLDERS) and not path.startswith(KEPT_FOLDERS)


def wall_files(row):
    return [*row.get("files", {}).values(), *[own for own_list in row.get("variants", {}).values() for own in own_list]]


def old_kits():
    return {name for name, row in wall_kits.kits().items() if any(map(is_old, wall_files(row)))}


def borrowed(node):
    found = set()
    if isinstance(node, dict):
        if isinstance(node.get("leaf"), str) and node["leaf"] in wall_kits.table()["leaves"]:
            found |= borrowed(wall_kits.table()["leaves"][node["leaf"]])
        for key, value in node.items():
            if key != "dir":
                found |= borrowed(value)
    elif isinstance(node, list):
        for value in node:
            found |= borrowed(value)
    elif isinstance(node, str) and "/" in node and is_old(node):
        found.add(node)
    return found


def names_in(node, wanted):
    if isinstance(node, dict):
        return set().union(*(names_in(value, wanted) for value in node.values())) if node else set()
    if isinstance(node, list):
        return set().union(*(names_in(value, wanted) for value in node)) if node else set()
    return {node} if node in wanted else set()


class RetiredKits(unittest.TestCase):
    def test_no_kit_row_gains_old_walls(self):
        self.assertEqual(set(), old_kits() - OLD_KIT_ROWS)

    def test_no_place_street_or_stand_in_names_an_old_kit(self):
        for part in ("places", "streets", "stand_ins"):
            self.assertEqual(set(), names_in(wall_kits.table()[part], old_kits()), part)

    def test_the_choosing_rule_never_gives_an_old_wall_but_dwarven_work_and_cave_rock(self):
        old = old_kits()
        for kit in sorted(old - DWARVEN_WAITING - CAVE_ROCK):
            for state in ("", "worn", "ruined"):
                for walls in ("", "timber", "dressed_stone", "brick", "logs", "hide"):
                    for people in ("", "mannish", "elven", "orcish", "dunedain"):
                        new = wall_kits.renewed("worked", kit, "", {"state": state, "walls": walls}, people)[0]
                        self.assertNotIn(new, old, (kit, state, walls, people))

    def test_the_dwarven_default_is_the_only_row_that_waits(self):
        self.assertLessEqual(set(wall_kits.table()["dwarven_default"]), DWARVEN_WAITING)

    def test_no_new_look_borrows_an_old_part_beyond_the_ones_to_model(self):
        found, old = {}, old_kits()
        for name, row in wall_kits.kits().items():
            if name not in old:
                for own in borrowed(row):
                    found.setdefault(own, set()).add(name)
        self.assertEqual(BORROWED_WHILE_UNMODELLED, found)

    def test_no_hand_row_names_an_old_kit(self):
        rooms = json.loads((ROOT / "data" / "overlays" / "layout_hand.json").read_text(encoding="utf-8"))["rooms"]
        wanted = old_kits() - DWARVEN_WAITING - CAVE_ROCK
        named = {room for room, fields in rooms.items()
                 if any(names_in(fields.get(key), wanted) for key in ("wall_kit", "wall_kits_by_side", "doorway_kits"))}
        self.assertEqual(HAND_ROWS_LEFT_TO_THEIR_PLACE, named)

    def test_rooms_resolving_to_an_old_kit_only_fall(self):
        baked = ROOT / "data" / "world" / "rooms.json.gz"
        if not baked.is_file():
            self.skipTest("no baked world")
        with gzip.open(baked) as stream:
            rooms = json.load(stream)["rooms"]
        old = old_kits() - DWARVEN_WAITING - CAVE_ROCK
        still = []
        for rid, room in rooms.items():
            materials = room.get("look", {}).get("materials") or {}
            kit = str(room.get("kit", ""))
            if wall_kits.renewed(str(materials.get("family", "worked")), kit, "", materials, str(room.get("culture", "")))[0] in old:
                still.append(rid)
        self.assertLessEqual(set(still), DWARF_BUILT_ROOMS_STILL_OLD, still[:20])


if __name__ == "__main__":
    unittest.main()
