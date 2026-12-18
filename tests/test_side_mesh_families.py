import json
import os
import re
import unittest

from bake.side_pieces import mesh_families

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OLD_LISTS = [
    ("src/runtime/world/side_draw.gd", r"const (MODEL_OF|LINEAR)\b"),
    ("bake/side_pieces/side_pieces.py", r"^(GROW|LONG_MESHES)\s*=\s*[\(\{]"),
    ("bake/side_pieces/side_census.py", r"^LINEAR\s*=\s*[\(\{]"),
    ("tools/side_closers_census.py", r"^LINEAR\s*=\s*[\{\(]"),
]


class SideMeshFamilies(unittest.TestCase):
    def test_no_mesh_list_outside_the_one_table(self):
        for rel, pattern in OLD_LISTS:
            with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
                self.assertIsNone(re.search(pattern, handle.read(), re.M), rel)

    def test_table_rows_are_well_formed(self):
        for name, row in mesh_families.load().items():
            self.assertTrue(set(row) <= {"models", "linear", "long", "grow", "bake_linear"}, name)
            self.assertTrue(all(isinstance(m, str) and m for m in row.get("models", [])), name)

    def test_every_modelled_mesh_has_a_drawing_kind(self):
        with open(os.path.join(ROOT, "src/runtime/world/side_draw.gd"), encoding="utf-8") as handle:
            kinds = handle.read()
        for name in mesh_families.models():
            self.assertIn('"%s":' % name, kinds[: kinds.index("const FAMILIES_PATH")], name)


if __name__ == "__main__":
    unittest.main()
