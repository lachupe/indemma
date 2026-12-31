import os
import re
import sys
import unittest

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths as store_paths  # noqa: E402
from tools import palette_detail_atlas as atlas  # noqa: E402

ROOT = store_paths.ROOT
SHADER = os.path.join(ROOT, "src", "runtime", "world", "shaders", "palette.gdshaderinc")
ATLAS_PNG = os.path.join(ROOT, "assets", "render", "palette_detail.png")
ATLAS_IMPORT = ATLAS_PNG + ".import"
PROJECT_GODOT = os.path.join(ROOT, "project.godot")
VARIANCE_SMOKE = os.path.join(ROOT, "tests", "variance_smoke.gd")
NO_DETAIL_SHADERS = (
    "src/runtime/world/shaders/palette_canopy.gdshader",
    "src/runtime/world/shaders/palette_leaf_cards.gdshader",
    "src/runtime/world/shaders/palette_bush_cards.gdshader",
    "src/runtime/world/shaders/palette_cutout.gdshader",
    "src/runtime/world/shaders/tuft.gdshader",
)


def extract_function(text, name):
    match = re.search(rf"^\w+\s+{re.escape(name)}\s*\([^)]*\)\s*\{{", text, re.M)
    if not match:
        return ""
    i = match.end()
    depth = 1
    while depth and i < len(text):
        depth += (text[i] == "{") - (text[i] == "}")
        i += 1
    return text[match.start():i]


class PaletteDetailAtlasTest(unittest.TestCase):
    def test_surface_detail_has_no_procedural_noise_calls(self):
        with open(SHADER, encoding="utf-8") as handle:
            text = handle.read()
        body = extract_function(text, "surface_detail")
        self.assertTrue(body)
        self.assertNotIn("detail_noise(", body)
        self.assertNotIn("detail_hash(", body)
        gloss = extract_function(text, "gloss_grain")
        self.assertTrue(gloss)
        self.assertNotIn("detail_noise(", gloss)

    def test_atlas_dimensions_import_and_project_global_stay_in_sync(self):
        with Image.open(ATLAS_PNG) as im:
            self.assertEqual(im.size, (atlas.TILE, atlas.TILE * atlas.LAYERS))
        with open(ATLAS_IMPORT, encoding="utf-8") as handle:
            imp = handle.read()
        self.assertIn('importer="2d_array_texture"', imp)
        self.assertIn(f"slices/vertical={atlas.LAYERS}", imp)
        self.assertIn("compress/mode=0", imp)
        self.assertIn("mipmaps/generate=true", imp)
        with open(PROJECT_GODOT, encoding="utf-8") as handle:
            proj = handle.read()
        self.assertRegex(
            proj,
            r'palette_detail=\{\s*"type": "sampler2DArray",\s*"value": "res://assets/render/palette_detail\.png"\s*\}',
        )
        with open(VARIANCE_SMOKE, encoding="utf-8") as handle:
            smoke = handle.read()
        self.assertIn(f"DETAIL_ATLAS.get_layers() == {atlas.LAYERS}", smoke)

    def test_foliage_and_tuft_shaders_define_palette_no_detail(self):
        for rel in NO_DETAIL_SHADERS:
            with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
                self.assertIn("#define PALETTE_NO_DETAIL", handle.read(), rel)


if __name__ == "__main__":
    unittest.main()
