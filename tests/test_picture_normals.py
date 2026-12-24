# tier: fast
"""A model without a normal map gets one from its picture (tools/meshy_kit/picture_normals.py)."""
import io
import pathlib
import tempfile
import unittest

import numpy as np
from PIL import Image

from tools.meshy_kit import picture_normals


def model(path):
    grey = np.full((64, 64), 150, np.uint8)
    grey[:, 30:34] = 40
    packed = io.BytesIO()
    Image.fromarray(grey, "L").convert("RGB").save(packed, "PNG")
    body = packed.getvalue()
    picture_normals.write(path, {"asset": {"version": "2.0"}, "buffers": [{"byteLength": len(body)}], "bufferViews": [{"buffer": 0, "byteLength": len(body)}],
                                 "images": [{"bufferView": 0, "mimeType": "image/png"}], "textures": [{"source": 0}],
                                 "materials": [{"pbrMetallicRoughness": {"baseColorTexture": {"index": 0}}}]}, body)


class PictureNormals(unittest.TestCase):
    def test_a_dark_crack_leans_in_from_both_sides_and_a_second_run_changes_nothing(self):
        with tempfile.TemporaryDirectory() as folder:
            path = pathlib.Path(folder, "a.glb")
            model(path)
            self.assertTrue(picture_normals.give(path, 64))
            first = path.read_bytes()
            self.assertFalse(picture_normals.give(path, 64))
            self.assertEqual(path.read_bytes(), first)
            doc, body = picture_normals.read(path)
            view = doc["bufferViews"][doc["images"][doc["textures"][doc["materials"][0]["normalTexture"]["index"]]["source"]]["bufferView"]]
            way = np.asarray(Image.open(io.BytesIO(body[view["byteOffset"]:view["byteOffset"] + view["byteLength"]])), int) - 128
        self.assertGreater(way[32, 29, 0], 20)
        self.assertLess(way[32, 34, 0], -20)
        self.assertLess(abs(way[32, 5, 0]), 3)


if __name__ == "__main__":
    unittest.main()
