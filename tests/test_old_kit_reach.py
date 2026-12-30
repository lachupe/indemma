"""FIX.2246: the old wall kits' folder, assets/wallkits, is being emptied. Only the files listed here still name it, and no
row, leaf or window of data/props/wall_kits.json names a model in it. The list only shrinks.

    python3 -m unittest tests.test_old_kit_reach
"""
# reads: world
import json
import os
import subprocess
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NAME = b"wallkits"
TABLE = "data/props/wall_kits.json"
PATH_CODE = {"bake/edges/portals.py", "bake/room_rules/wall_kits.py", "bake/side_pieces/side_kits.py",
             "src/runtime/render/texture_stream.gd", "src/runtime/rooms/cave_kit.gd", "src/shared/map/wall_kits.gd"}
CATALOGUES = {"data/asset-provenance.json", "data/doorway_openings.json", "data/images/library.json", "data/leaf_skins.json",
              "data/meshy_texture_variants.json", "data/release/texture_variants.txt", "data/release/wallkits.txt",
              "data/render/model_stand_ins.json", "data/store.json", "data/world/manifest.json"}
TOOLS = {"tools/blender/dwarven_gates.py", "tools/blender/elven_gates.py", "tools/blender/elven_stairs.py",
         "tools/blender/pillar_parts.py", "tools/doorway_openings.py", "tools/house_lab/missing_parts_view.py",
         "tools/lib/house_lab_looks.gd", "tools/meshy/family.json", "tools/meshy/shared_plaster.py", "tools/model_stand_ins.gd",
         "tools/release/packs.json", "tools/store_check.py", "tools/wall_surfaces.py"}
WORDS_AND_RECORDS = {TABLE, "data/overlays/layout_hand.json"}
FOLDERS = ("data/things/", "data/world/readings/", "tools/place_by_hand/")
MEASURED_TILL_THE_MODELS_GO = {"wallkits/dwarven/gate", "wallkits/dwarven/gate-ruined", "wallkits/dwarven_defiled/gate"}
PARTS = ("files", "variants", "pillar_parts", "pillar_parts_of", "course", "kept", "own_leaf", "named_leaves", "gate_leaves")


def strings(value):
    if isinstance(value, str):
        yield value
    elif isinstance(value, dict):
        for name, held in value.items():
            yield name
            yield from strings(held)
    elif isinstance(value, list):
        for held in value:
            yield from strings(held)


def table():
    with open(os.path.join(ROOT, TABLE), encoding="utf-8") as handle:
        return json.load(handle)


class OldKitReach(unittest.TestCase):
    def test_no_file_outside_the_list_names_the_old_folder(self):
        listed = PATH_CODE | CATALOGUES | TOOLS | WORDS_AND_RECORDS
        out = subprocess.run(["git", "-C", ROOT, "ls-files", "-z", "--", "src", "bake", "tools", "data", "scenes", "project.godot"],
                             capture_output=True, text=True, check=True).stdout
        named = set()
        for path in filter(None, out.split("\0")):
            full = os.path.join(ROOT, path)
            if path.startswith(FOLDERS) or not os.path.isfile(full):
                continue
            with open(full, "rb") as handle:
                if NAME in handle.read():
                    named.add(path)
        self.assertEqual(set(), named - listed)

    def test_no_row_leaf_or_window_of_the_kit_table_names_a_model_there(self):
        doc = table()
        held = [row.get(part) for row in doc["kits"].values() for part in PARTS]
        held += [doc.get(part) for part in ("leaves", "plain_leaves", "look_leaves", "windows")]
        old = {text for text in strings(held) if "/" in text and not text.startswith("../")}
        self.assertEqual(set(), old)

    def test_only_the_measured_doorways_are_still_of_the_old_folder(self):
        old = {name for name in table()["stepped_heads"]["files"] if "wallkits" in name}
        self.assertEqual(set(), old - MEASURED_TILL_THE_MODELS_GO)

    def test_every_painted_house_has_an_arch_and_a_leaf_of_house_parts(self):
        with open(os.path.join(ROOT, "data", "house_kit", "elven_roofs.json"), encoding="utf-8") as handle:
            painted = {house["family"] for house in json.load(handle)["houses"].values() if house.get("painted")}
        self.assertTrue(painted)
        kits = table()["kits"]
        for family in painted:
            for held in (kits[family]["files"]["gate_open"], kits[family]["own_leaf"]["file"]):
                self.assertTrue(held.startswith("../house_parts/"), (family, held))


if __name__ == "__main__":
    unittest.main()
