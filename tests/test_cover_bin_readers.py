# tier: fast
import os
import re
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC = os.path.join(ROOT, "src")

COVER_BIN_READERS = {
    "src/shared/map/cover_cells.gd",
}
TEXEL_LAYOUT = {
    "src/shared/map/cover_cells.gd",
    "src/shared/map/cover_codecs.gd",
    "src/runtime/world/shaders/cover_codecs.gdshaderinc",
}
SOURCES = (".gd", ".gdshader", ".gdshaderinc")


def sources():
    for folder, _dirs, files in os.walk(SRC):
        for name in files:
            if name.endswith(SOURCES):
                path = os.path.join(folder, name)
                yield os.path.relpath(path, ROOT).replace(os.sep, "/"), open(path, encoding="utf-8").read()


class CoverBinReaders(unittest.TestCase):
    def test_no_shader_reads_cover_bin(self):
        found = [path for path, text in sources() if re.search(r"\bworld_cover\b", text)]
        self.assertEqual(found, [])

    def test_no_cover_image_is_kept(self):
        found = [path for path, text in sources() if re.search(r"\bcover_image\b", text)]
        self.assertEqual(found, [])

    def test_only_cover_cells_reads_cover_bins_texels(self):
        found = [path for path, text in sources()
                 if re.search(r"\b(TEXELS_PER_CELL|REGION_TEXEL|ACCENT_TEXEL)\b", text) and path not in TEXEL_LAYOUT]
        self.assertEqual(found, [])

    def test_no_near_piece_ports_the_ground_shader(self):
        ported = r"\b(kind_weight|is_grass|edge_noise_of|texel)\s*\("
        found = [path for path, text in sources()
                 if path.startswith("src/runtime/world/") and path.endswith(".gd") and re.search(ported, text)]
        self.assertEqual(found, [])

    def test_no_gdscript_wanders_or_grains_the_edge_as_the_shader_does(self):
        shaders = r"\b(WARP_TABLE|EDGE_GRAIN_AMP|EDGE_GRAIN_SCALE)\b"
        found = [path for path, text in sources()
                 if path.endswith(".gd") and path not in TEXEL_LAYOUT and re.search(shaders, text)]
        self.assertEqual(found, [])

    def test_the_named_readers_exist(self):
        for path in COVER_BIN_READERS | TEXEL_LAYOUT:
            self.assertTrue(os.path.exists(os.path.join(ROOT, path)), path)


if __name__ == "__main__":
    unittest.main()
