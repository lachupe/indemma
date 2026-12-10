# tier: fast
import os
import re
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC = os.path.join(ROOT, "src")

COVER_BIN_READERS = {
    "src/shared/map/world_surface.gd",
    "src/runtime/world/ground_textures.gd",
    "src/runtime/world/cover_cells.gd",
}
NEAR_PIECES_UNTIL_THEIR_SLICE = {
    "src/runtime/world/cover_clutter.gd",
    "src/runtime/world/cover_plan.gd",
    "src/runtime/world/side_falloff.gd",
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

    def test_only_the_cells_loader_and_the_near_pieces_read_cover_bins_texels(self):
        allowed = COVER_BIN_READERS | NEAR_PIECES_UNTIL_THEIR_SLICE
        found = [path for path, text in sources() if re.search(r"\bcover_image\b", text) and path not in allowed]
        self.assertEqual(found, [])

    def test_the_named_readers_exist(self):
        for path in COVER_BIN_READERS | NEAR_PIECES_UNTIL_THEIR_SLICE:
            self.assertTrue(os.path.exists(os.path.join(ROOT, path)), path)


if __name__ == "__main__":
    unittest.main()
