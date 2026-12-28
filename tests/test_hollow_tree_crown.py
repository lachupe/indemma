import json
import pathlib
import re
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
FULL = "res://assets/props/meshy-trees-1119/Tree_Ancient_Giant.glb"


def body(path, name):
    text = (ROOT / path).read_text()
    return re.search(rf"^static func {name}\(.*?(?=^(?:static )?func |\Z)", text, re.M | re.S).group()


class HollowTreeCrownTest(unittest.TestCase):
    def test_shell_finds_the_full_model_on_any_setting(self):
        shell = body("src/runtime/rooms/room_trees.gd", "crown_shell")
        self.assertIn("NatureMeshes.path_of(piece, false) != path", shell)
        self.assertIn('NatureMeshes.crown_of(piece, GraphicsSettings.room_build()["trees"] == "light")', shell)
        self.assertIn("crown_shell(path, scene, found)", body("src/runtime/rooms/room_trees.gd", "platform_shell"))

    def test_the_light_crown_starts_one_level_down(self):
        sparing = body("src/runtime/rooms/tree_foliage.gd", "sparing")
        self.assertIn("arrays[Mesh.ARRAY_INDEX] = levels[keys[0]]", sparing)
        self.assertIn("levels.erase(keys[0])", sparing)

    def test_the_hollow_tree_has_a_row_and_a_leaf_crown(self):
        rows = (ROOT / "data/props/imported_pieces.json").read_text()
        self.assertIn(f'"{FULL}"', rows)
        self.assertIn('"Tree_Ancient_Giant"', (ROOT / "src/runtime/rooms/tree_foliage.gd").read_text())
        provenance = json.dumps(json.loads((ROOT / "data/asset-provenance.json").read_text()))
        self.assertIn('"assets/props/leaf-crowns/Tree_Ancient_Giant.res"', provenance)


if __name__ == "__main__":
    unittest.main()
