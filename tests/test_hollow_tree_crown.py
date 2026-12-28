import json
import pathlib
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
FULL = "res://assets/props/meshy-trees-1119/Tree_Ancient_Giant.glb"


class HollowTreeCrownTest(unittest.TestCase):
    def test_the_hollow_tree_has_a_row_and_a_leaf_crown(self):
        rows = (ROOT / "data/props/imported_pieces.json").read_text()
        self.assertIn(f'"{FULL}"', rows)
        self.assertIn('"Tree_Ancient_Giant"', (ROOT / "src/runtime/rooms/tree_foliage.gd").read_text())
        provenance = json.dumps(json.loads((ROOT / "data/asset-provenance.json").read_text()))
        self.assertIn('"assets/props/leaf-crowns/Tree_Ancient_Giant.res"', provenance)


if __name__ == "__main__":
    unittest.main()
