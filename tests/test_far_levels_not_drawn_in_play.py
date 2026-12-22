# tier: fast
import os
import re
import sys
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
import shader_inputs  # noqa: E402
SOURCES = (".gd", ".gdshader", ".gdshaderinc")
FOLDERS = ("src", "tools", "tests")
PLACERS = ("src/runtime/world/shaders/world_terrain_sampled.gdshader", "src/runtime/world/shaders/world_terrain_sampled_lit.gdshader")
PRODUCER_MATERIAL_USERS = {"src/runtime/world/land_bake.gd"}


def sources():
    for top in FOLDERS:
        for folder, _dirs, files in os.walk(os.path.join(ROOT, top)):
            for name in files:
                if name.endswith(SOURCES):
                    path = os.path.join(folder, name)
                    yield os.path.relpath(path, ROOT).replace(os.sep, "/"), open(path, encoding="utf-8").read()


class FarLevelsNotDrawnInPlay(unittest.TestCase):
    def test_no_far_level_drawn_in_play(self):
        old = re.compile(r"\b(bake_far_levels|FAR_TEXELS|land_stand_in|draw_from_levels|held_live)\b")
        self.assertEqual([path for path, text in sources() if old.search(text)], [])

    def test_the_full_land_shader_is_not_a_drawn_program(self):
        gone = re.compile(r"res://(src|data/render/shader_materials)/runtime/world/(shaders|land_materials)/world_terrain(_lit)?\.(gdshader|tres)\b")
        self.assertEqual([path for path, text in sources() if gone.search(text)], [])
        for name in ("world_terrain.gdshader", "world_terrain_lit.gdshader"):
            self.assertFalse(os.path.exists(os.path.join(ROOT, "src/runtime/world/shaders", name)), name)

    def test_the_producer_is_drawn_by_land_bake_only(self):
        producer = re.compile(r"world_terrain_bake\.(gdshader|tres)|\"LAND_BAKE\"")
        found = {path for path, text in sources() if producer.search(text) and path.startswith("src/")}
        self.assertEqual(found - PRODUCER_MATERIAL_USERS, set())

    def test_the_placer_reads_classes_and_country_on_mobile_only(self):
        for name in PLACERS:
            for family, reads in (("rd", False), ("compatibility", False), ("mobile", True)):
                functions = shader_inputs.functions_of(shader_inputs.preprocess(os.path.join(ROOT, name), {}, family))
                words = set()
                for reached in shader_inputs.reachable(functions):
                    words.update(re.findall(r"[A-Za-z_]\w*", functions[reached]))
                self.assertEqual(sorted(words & {"world_classes", "land_country"}), ["land_country", "world_classes"] if reads else [],
                                 (name, family))

if __name__ == "__main__":
    unittest.main()
