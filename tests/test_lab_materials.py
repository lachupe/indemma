# tier: fast
import re
import unittest
from pathlib import Path

from tools.house_lab import materials as M

ROOT = Path(__file__).resolve().parents[1]


class LabMaterials(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.doc = M.load()

    def test_every_kit_material_has_an_entry(self):
        self.assertEqual(M.kit_keys() - set(self.doc["materials"]), set())

    def test_every_plan_names_materials_the_kit_has(self):
        unknown = set()
        for path in (ROOT / "data/house_kit").rglob("*.json"):
            for found in re.findall(r'"material":\s*"([^"]+)"', path.read_text(encoding="utf-8")):
                if found != "turf" and found not in self.doc["materials"]:
                    unknown.add((path.name, found))
        self.assertEqual(set(), unknown)

    def test_every_layer_records_where_it_came_from(self):
        for layer in self.doc["layers"]:
            self.assertTrue(layer["url"].startswith("https://"), layer)
            self.assertRegex(layer["fetched"], r"^\d{4}-\d{2}-\d{2}$")

    def test_every_material_names_a_layer_or_a_colour(self):
        ids = set(M.layer_ids(self.doc))
        for kind, entry in self.doc["materials"].items():
            if "layer" in entry:
                self.assertIn(entry["layer"], ids, kind)
                self.assertGreater(entry["metres"], 0.0, kind)
            else:
                self.assertTrue(re.fullmatch(r"[0-9a-f]{6}", entry["colour"]), kind)

    def test_a_wall_piece_wears_scans_the_houses_have(self):
        for name, scans in self.doc["pieces"].items():
            size = scans.get("blocks", [1.0, 1.0])
            self.assertTrue(len(size) == 2 and min(size) > 0.0, name)
            surfaces = {part: row for part, row in scans.items() if part != "blocks"}
            self.assertLessEqual(set(surfaces), {"base", "outer", "frame"}, name)
            for kind in (row["material"] for row in surfaces.values()):
                self.assertIn("layer", self.doc["materials"][kind], name)

    def test_every_mark_rule_has_a_kind_colour_and_strength(self):
        kinds = {"streak", "band", "soot", "moss", "wear", "shade", "eave", "crack", "patch"}
        for rule, entry in self.doc["marks"].items():
            self.assertIn(entry["kind"], kinds, rule)
            self.assertTrue(0.0 < entry["strength"] <= 1.0, rule)


if __name__ == "__main__":
    unittest.main()
