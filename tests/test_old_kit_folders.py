import json
import os
import posixpath
import re
import unittest

from bake.room_rules import wall_kits

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OLD = re.compile(r"^(wallkits/(?!low_walls/|eaves/)|cavekit/|dungeonkit/)")
ALLOWED = {"dwarven", "dwarven_ruined", "dwarven_defiled", "dwarven_cut", "numenorean", "mannish", "mannish_ruined", "numenorean_ruined", "orcish",
           "orcish_hewn", "elven", "elven_ruined", "elven_house", "elven_house_ruined"}
UNMADE = {"pillar", "rubble", "shelf", "stairs"}


def files_of(value):
    if isinstance(value, str):
        yield value
    elif isinstance(value, dict):
        for name, held in value.items():
            if name not in ("size", "pair", "single"):
                yield from files_of(held)
    elif isinstance(value, list):
        for held in value:
            yield from files_of(held)


def old_rows():
    return {kit for kit, row in wall_kits.kits().items()
            if any(OLD.match(posixpath.normpath("wallkits/" + file))
                   for part in ("files", "pillar_parts", "variants", "own_leaf") for file in files_of(row.get(part, {})) if "/" in file)}


class OldKitFolders(unittest.TestCase):
    def test_only_the_listed_rows_name_an_old_folder_and_the_list_only_shrinks(self):
        self.assertEqual(set(), old_rows() - ALLOWED)

    def test_every_dwarven_old_row_is_renewed(self):
        with open(os.path.join(HERE, "data", "props", "wall_kits.json"), encoding="utf-8") as handle:
            renewed = json.load(handle)["dwarven_default"]
        self.assertEqual(set(), {kit for kit in old_rows() if kit.startswith("dwarven")} - set(renewed))
        self.assertEqual(set(), set(renewed.values()) & old_rows())

    def test_no_retired_rule_answers_an_old_row(self):
        old = old_rows()
        for people in ("dwarven", "elven", "mannish", "orcish", "numenorean", ""):
            for walls in ("living_rock", "dressed_stone", "hewn_rock", "earth", ""):
                for family in ("worked", "natural"):
                    for kit in (*sorted(old), ""):
                        new = wall_kits.renewed(family, kit, "", {"walls": walls}, people)[0]
                        self.assertNotIn(new, old, (family, kit, walls, people))

    def test_every_fallback_piece_stands_outside_the_old_folders(self):
        for people in ("", "orcish", "dwarven"):
            for words in ("", "a cave", "hewn"):
                files = wall_kits.row(wall_kits.natural_face(people, words))["files"]
                for piece, file in files.items():
                    self.assertIsNone(OLD.match(wall_kits.kit_file(file)), (people, words, piece))
        for file in (*wall_kits.natural_gates(), *(wall_kits.natural_way(piece, words) for piece in ("gate", "gate_rock", "gate_open") for words in ("", "cave"))):
            self.assertIsNone(OLD.match(file), file)

    def test_the_client_falls_back_on_new_parts_but_for_the_unmade_pieces(self):
        with open(os.path.join(HERE, "src", "runtime", "rooms", "cave_kit.gd"), encoding="utf-8") as handle:
            pieces = re.findall(r'"(\w+)":', handle.read().split("const PIECES: Dictionary = {", 1)[1].split("}", 1)[0])
        with open(os.path.join(HERE, "data", "props", "wall_kits.json"), encoding="utf-8") as handle:
            table = json.load(handle)
        self.assertEqual(set(table["packs"]), set(table["pack_stand_ins"]))
        for family, kit in table["pack_stand_ins"].items():
            files = wall_kits.row(kit)["files"]
            self.assertEqual(family, wall_kits.row(kit)["base"])
            self.assertEqual(UNMADE, {piece for piece in pieces if piece not in files and not (piece.startswith("gate") and "gate" in files)}, kit)
            for file in files.values():
                self.assertIsNone(OLD.match(wall_kits.kit_file(file)), (kit, file))


if __name__ == "__main__":
    unittest.main()
