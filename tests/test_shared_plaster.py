#!/usr/bin/env python3
"""tools/meshy/shared_plaster.py: a plain wall panel wears the plaster of its kit's windowed panel (FIX.1575)."""
# guards: tools/meshy/shared_plaster.py
import io
import json
import os
import pathlib
import struct
import subprocess
import sys
import tempfile
import unittest

import numpy as np
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[1]
TOOL = ROOT / "tools/meshy/shared_plaster.py"
KIT = ROOT / "assets/wallkits/elven_house"
sys.path.insert(0, str(TOOL.parent))
import shared_plaster as sp  # noqa: E402


def box_panel(path, picture):
    """A panel 4 by 4.15 by 0.6 of two faces: the picture's left half in front, its right half behind."""
    points, uvs, faces = [], [], []
    for number, z in enumerate((0.0, -0.6)):
        base = len(points)
        points += [(-2, 0, z), (2, 0, z), (2, 4.15, z), (-2, 4.15, z)]
        uvs += [(number / 2 + u / 2, v) for u, v in ((0, 1), (1, 1), (1, 0), (0, 0))]
        turn = [(0, 1, 2), (0, 2, 3)] if number == 0 else [(0, 2, 1), (0, 3, 2)]
        faces += [tuple(base + corner for corner in face) for face in turn]
    data = io.BytesIO()
    Image.fromarray(picture).save(data, format="PNG")
    parts = [np.array(points, "<f4").tobytes(), np.array(uvs, "<f4").tobytes(), np.array(faces, "<u2").tobytes(), data.getvalue()]
    views, binary = [], b""
    for part in parts:
        views.append({"buffer": 0, "byteOffset": len(binary), "byteLength": len(part)})
        binary += part + b"\0" * (-len(part) % 4)
    doc = {"asset": {"version": "2.0"}, "buffers": [{"byteLength": len(binary)}], "bufferViews": views,
           "accessors": [{"bufferView": 0, "componentType": 5126, "count": 8, "type": "VEC3"},
                         {"bufferView": 1, "componentType": 5126, "count": 8, "type": "VEC2"},
                         {"bufferView": 2, "componentType": 5123, "count": 12, "type": "SCALAR"}],
           "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "TEXCOORD_0": 1}, "indices": 2}]}],
           "images": [{"bufferView": 3, "mimeType": "image/png", "name": "Image_0"}]}
    text = json.dumps(doc).encode()
    text += b" " * (-len(text) % 4)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(binary)) + struct.pack("<II", len(text), 0x4E4F534A) + text +
                     struct.pack("<II", len(binary), 0x004E4942) + binary)


def tones(panel, side, x):
    return np.nanmean(sp.seen(panel, side, x, np.linspace(1.0, 3.6, 60)), axis=(0, 1))


class SharedPlaster(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.addCleanup(self.folder.cleanup)
        here = pathlib.Path(self.folder.name)
        self.plain, self.donor, self.out, self.low = (here / name for name in ("plain.glb", "donor.glb", "out/wall.glb", "low/wall.glb"))
        box_panel(self.plain, np.full((256, 512, 3), 220, np.uint8))
        across = np.tile(np.linspace(100, 180, 256), 2)
        picture = np.repeat(np.repeat(across[None, :, None], 256, axis=0), 3, axis=2)
        for middle in (128, 384):
            picture[:, middle - 30:middle + 30] = (0, 0, 255)
        box_panel(self.donor, picture.astype(np.uint8))

    def run_tool(self, *extra):
        return subprocess.run([sys.executable, str(TOOL), "--input", str(self.plain), "--donor", str(self.donor), "--output", str(self.out),
                               "--low", str(self.low), *extra], capture_output=True, text=True)

    def test_the_ends_carry_the_tone_of_the_end_they_meet_and_no_window(self):
        self.assertEqual(self.run_tool().returncode, 0)
        made, donor = sp.Panel(self.out), sp.Panel(self.donor)
        for side in (1, -1):
            for end in (-1, 1):
                x = end * np.linspace(1.7, 1.9, 9)
                np.testing.assert_allclose(tones(made, side, x), tones(donor, side, -x), atol=3)
            red, _green, blue = tones(made, side, np.linspace(-0.6, 0.6, 40))
            self.assertLess(abs(blue - red), 4)

    def test_only_the_uvs_and_the_picture_change(self):
        self.assertEqual(self.run_tool().returncode, 0)
        old, made, low = sp.Panel(self.plain), sp.Panel(self.out), sp.Panel(self.low)
        np.testing.assert_array_equal(old.points, made.points)
        np.testing.assert_array_equal(old.faces, made.faces)
        np.testing.assert_array_equal(made.uvs, low.uvs)
        self.assertEqual((made.picture.size, low.picture.size), ((1024, 1024), (256, 256)))
        self.assertTrue((self.out.parent / "wall_Image_0.jpg").exists())

    def test_a_linked_copy_is_not_written_through(self):
        self.out.parent.mkdir()
        other = self.out.parent / "other-checkout.glb"
        other.write_bytes(b"as it was")
        os.link(other, self.out)
        self.assertEqual(self.run_tool().returncode, 0)
        self.assertEqual(other.read_bytes(), b"as it was")

    def test_the_input_is_never_the_output(self):
        before = self.plain.read_bytes()
        done = subprocess.run([sys.executable, str(TOOL), "--input", str(self.plain), "--donor", str(self.donor), "--output", str(self.plain)],
                              capture_output=True, text=True)
        self.assertNotEqual(done.returncode, 0)
        self.assertEqual(self.plain.read_bytes(), before)


@unittest.skipUnless((KIT / "wall-plain.glb").exists() and (KIT / "wall.glb").exists(), "the wallkits pack is not installed")
class InstalledElvenHouse(unittest.TestCase):
    def test_the_plain_bay_has_the_windowed_bays_plaster(self):
        plain, windowed = sp.Panel(KIT / "wall-plain.glb"), sp.Panel(KIT / "wall.glb")
        xs, ys = np.linspace(0.8, 1.9, 90), np.linspace(1.0, 3.6, 200)
        for side in (1, -1):
            for end in (-1, 1):
                mine, theirs = sp.seen(plain, side, end * xs, ys), sp.seen(windowed, side, -end * xs, ys)
                np.testing.assert_allclose(np.nanmean(mine, axis=(0, 1)), np.nanmean(theirs, axis=(0, 1)), atol=3)
                self.assertGreater(np.nanstd(mine[..., 0]), 0.5 * np.nanstd(theirs[..., 0]))


if __name__ == "__main__":
    unittest.main()
