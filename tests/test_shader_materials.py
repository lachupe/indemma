# tier: fast
"""FIX.1418: every shader file under src/ has its saved ShaderMaterial in data/render/shader_materials, written by
tools/shader_materials.py, so the release export's shader baker bakes it; none is missing, stale or left over. Its shader
file rule is ShaderCatalogue.files' (every .gdshader under src/, .remap stripped), the one Python copy (render.shader_files).

    python3 -m unittest tests.test_shader_materials
"""
# guards: tools/shader_materials.py
import os
import re
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import shader_materials  # noqa: E402


def plant(root, path, text):
    full = os.path.join(root, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    with open(full, "w", encoding="utf-8") as handle:
        handle.write(text)


class TheTree(unittest.TestCase):
    def test_every_shader_file_has_its_current_saved_material(self):
        stale = shader_materials.differences()
        self.assertEqual(stale, [], "run python3 tools/shader_materials.py:\n" + "\n".join(stale))

    def test_every_saved_material_the_code_loads_is_written_by_the_tool(self):
        named = re.compile(r'res://(%s/[^"]+\.tres)' % re.escape(shader_materials.FOLDER))
        wanted = shader_materials.wanted()
        found = []
        for folder, _dirs, files in os.walk(os.path.join(ROOT, "src")):
            for name in files:
                if name.endswith(".gd"):
                    with open(os.path.join(folder, name), encoding="utf-8") as handle:
                        found += [path for path in named.findall(handle.read()) if path not in wanted]
        self.assertEqual(found, [])


class TheShaderFileRule(unittest.TestCase):
    def test_it_is_shader_catalogues_every_gdshader_under_src_with_remap_stripped(self):
        names = ["src/b/ring.gdshader.remap", "src/b/ring.gdshader", "src/a/floor.gdshader", "src/a/floor.gdshaderinc",
                 "src/a/floor.gdshader.uid", "tools/lib/house.gdshader", "data/src/x.gdshader", "src.gdshader"]
        self.assertEqual(shader_materials.shader_files(names), ["src/a/floor.gdshader", "src/b/ring.gdshader"])


class AFixtureTree(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = self.tmp.name
        plant(self.root, "src/runtime/world/shaders/floor.gdshader", "shader_type spatial;\n")
        plant(self.root, "src/runtime/world/shaders/floor_body.gdshaderinc", "float f() { return 1.0; }\n")
        plant(self.root, "src/runtime/hud/ring.gdshader", "shader_type canvas_item;\n")

    def tearDown(self):
        self.tmp.cleanup()

    def test_written_it_is_current_with_one_material_per_shader_file(self):
        self.assertEqual(shader_materials.write(self.root), 2)
        self.assertEqual(shader_materials.differences(self.root), [])
        material = os.path.join(self.root, shader_materials.FOLDER, "runtime/world/shaders/floor.tres")
        with open(material, encoding="utf-8") as handle:
            self.assertIn('path="res://src/runtime/world/shaders/floor.gdshader"', handle.read())
        self.assertEqual(shader_materials.write(self.root), 0)

    def test_a_new_shader_file_without_its_material_is_named(self):
        shader_materials.write(self.root)
        plant(self.root, "src/runtime/houses/shaders/wall.gdshader", "shader_type spatial;\n")
        self.assertEqual(shader_materials.differences(self.root),
                         [shader_materials.FOLDER + "/runtime/houses/shaders/wall.tres is missing"])

    def test_a_stale_or_left_over_material_is_named_and_rewritten(self):
        shader_materials.write(self.root)
        floor = shader_materials.FOLDER + "/runtime/world/shaders/floor.tres"
        plant(self.root, floor, "[gd_resource]\n")
        os.remove(os.path.join(self.root, "src/runtime/hud/ring.gdshader"))
        self.assertEqual(shader_materials.differences(self.root),
                         [shader_materials.FOLDER + "/runtime/hud/ring.tres is no shader file's", floor + " differs"])
        shader_materials.write(self.root)
        self.assertEqual(shader_materials.differences(self.root), [])
        self.assertFalse(os.path.exists(os.path.join(self.root, shader_materials.FOLDER, "runtime/hud")))


if __name__ == "__main__":
    unittest.main()
