"""The wall kits' scanned surfaces (FEAT.743): the table, its pictures and the rule that parts a model into stones."""
# guards: data/props/wall_surfaces.json, assets/wall_surfaces/*, tools/wall_surfaces.py
import importlib.util
import json
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TABLE = os.path.join(ROOT, "data", "props", "wall_surfaces.json")
NUMPY = importlib.util.find_spec("numpy") is not None and importlib.util.find_spec("PIL") is not None


class WallSurfaces(unittest.TestCase):
    def setUp(self):
        with open(TABLE, encoding="utf-8") as handle:
            self.table = json.load(handle)
        self.folder = os.path.join(ROOT, self.table["pack"]["folder"])

    def test_every_name_leads_somewhere(self):
        layers = [layer["id"] for layer in self.table["layers"]]
        for name, material in self.table["materials"].items():
            self.assertIn(material["layer"], layers, name)
        for name, worn in self.table["wears"].items():
            for kind in ("stone", "dressed", "field"):
                self.assertIn(worn[kind], self.table["materials"], name)
        for name, entry in self.table["maps"].items():
            self.assertIn(entry["wears"], self.table["wears"], name)

    def test_a_model_has_one_map(self):
        models = [model for entry in self.table["maps"].values() for model in entry["models"]]
        self.assertEqual(len(models), len(set(models)))

    def test_every_picture_is_there(self):
        pack = self.table["pack"]
        for name in [pack["albedo"], pack["normals"]] + [name + ".webp" for name in self.table["maps"]]:
            for tail in ("", ".import"):
                self.assertTrue(os.path.isfile(os.path.join(self.folder, name + tail)), name + tail)
                if tail:
                    with open(os.path.join(self.folder, name + tail), encoding="utf-8") as handle:
                        self.assertRegex(handle.read(), r'(?m)^path\.bptc="res://\.godot/imported/', name + ": a checkout without it reads no picture")
        for name in (pack["albedo"], pack["normals"]):
            with open(os.path.join(self.folder, name + ".import"), encoding="utf-8") as handle:
                cut = dict(re.findall(r"^slices/(\w+)=(\d+)$", handle.read(), re.M))
            self.assertEqual(cut, {"horizontal": str(pack["columns"]), "vertical": str(-(-len(self.table["layers"]) // pack["columns"]))})

    def test_every_scan_has_source_date_and_licence(self):
        for layer in self.table["layers"]:
            self.assertTrue(layer["url"].startswith("https://"), layer["id"])
            self.assertRegex(layer["fetched"], r"^\d{4}-\d\d-\d\d$")
            self.assertIn("CC0", self.table["licences"][layer["from"]]["name"])


@unittest.skipUnless(NUMPY, "numpy and Pillow make the maps")
class Stones(unittest.TestCase):
    def setUp(self):
        spec = importlib.util.spec_from_file_location("wall_surfaces", os.path.join(ROOT, "tools", "wall_surfaces.py"))
        self.tool = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(self.tool)

    def test_a_map_lies_on_the_models_it_was_made_from(self):
        if not os.path.isdir(os.path.join(self.tool.KITS, "dwarven")):
            self.skipTest("the wall kits' package is not in this checkout")
        for name, entry in self.tool.table()["maps"].items():
            self.assertEqual(entry["from"], self.tool.made_from(entry), name + ": its model changed; run tools/wall_surfaces.py maps and note what it prints")

    def faces(self, *panels):
        import numpy as np
        points, corners = [], []
        for x, z, wide in panels:
            first = len(points)
            points += [(x, 0, z), (x + wide, 0, z), (x + wide, 1, z), (x, 1, z)]
            corners += [(first, first + 1, first + 2), (first, first + 2, first + 3)]
        return self.tool.Faces(np.array(points, float), np.array(corners), False)

    def test_a_flat_panel_is_one_surface_with_its_outline_as_edges(self):
        faces = self.faces((0, 0, 1))
        self.assertEqual(len(faces.groups()), 1)
        self.assertEqual(sum(len(edges) for edges in faces.hard.values()), 4)

    def test_a_seam_in_a_face_is_no_edge(self):
        faces = self.faces((0, 0, 1), (1.0015, 0, 1))
        self.assertEqual(sum(len(edges) for edges in faces.hard.values()), 6)

    def test_neighbouring_stones_differ(self):
        steps = self.tool.materials(self.faces((0, 0, 1), (1.03, 0, 1)), False)
        self.assertEqual(len(steps), 2)
        self.assertEqual(len(set(steps.values())), 2)


if __name__ == "__main__":
    unittest.main()
