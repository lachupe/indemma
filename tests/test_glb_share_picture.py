import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools", "blender"))
import glb_share_picture  # noqa: E402

PARTS = os.path.join(ROOT, "assets", "house_parts", "tharbad")


def document(name):
    with open(os.path.join(PARTS, name), "rb") as handle:
        return glb_share_picture.read(handle.read())[0]


class TheCornerShowsTheWallsPicture(unittest.TestCase):
    def test_the_corner_names_the_walls_extracted_picture_and_carries_none_of_its_own(self):
        corner = document("street-corner.glb")
        self.assertEqual(corner["images"][0]["uri"], "street-wall_stone.jpg")
        self.assertNotIn("bufferView", corner["images"][0])
        self.assertTrue(os.path.exists(os.path.join(PARTS, "street-wall_stone.jpg")))
        self.assertFalse(os.path.exists(os.path.join(PARTS, "street-corner_stone.jpg")))

    def test_every_other_part_carries_its_own_picture(self):
        for name in ("street-wall", "street-wall-half", "street-wall-window", "street-gate"):
            self.assertIn("bufferView", document(name + ".glb")["images"][0], name)

    def test_linking_keeps_the_geometry_chunk_whole(self):
        with open(os.path.join(PARTS, "street-wall.glb"), "rb") as handle:
            data = handle.read()
        before, binary = glb_share_picture.read(data)
        after, kept = glb_share_picture.read(glb_share_picture.linked(data, "x.jpg"))
        self.assertEqual(kept, binary[:before["bufferViews"][4]["byteOffset"]])
        self.assertEqual(len(after["bufferViews"]), len(before["bufferViews"]) - 1)


if __name__ == "__main__":
    unittest.main()
