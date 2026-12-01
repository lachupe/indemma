"""tools/meshy/character_tiers.py (FEAT.102): the tiers differ from the master only in their images, a tier larger than
the master is not written, and a master of another mesh is refused.

    python3 -m unittest tests.test_character_tiers
"""
import argparse
import importlib.util
import io
import json
import os
import pathlib
import struct
import sys
import tempfile
import unittest

from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tools", "meshy"))
spec = importlib.util.spec_from_file_location("character_tiers", os.path.join(ROOT, "tools", "meshy", "character_tiers.py"))
tiers = importlib.util.module_from_spec(spec)
spec.loader.exec_module(tiers)


def glb(path, side, mesh=b"MESHDATA", colour=(90, 80, 60)):
    """A GLB of one buffer view of mesh bytes and one JPEG image of side x side."""
    picture = io.BytesIO()
    Image.new("RGB", (side, side), colour).save(picture, format="JPEG")
    pixels = picture.getvalue()
    binary = mesh + b"\0" * (-len(mesh) % 4) + pixels
    doc = {"asset": {"version": "2.0"}, "buffers": [{"byteLength": len(binary)}],
           "bufferViews": [{"buffer": 0, "byteOffset": 0, "byteLength": len(mesh)},
                           {"buffer": 0, "byteOffset": len(mesh) + (-len(mesh) % 4), "byteLength": len(pixels)}],
           "images": [{"name": "Image_0", "mimeType": "image/jpeg", "bufferView": 1}], "meshes": [{"name": "body"}]}
    binary += b"\0" * (-len(binary) % 4)
    encoded = json.dumps(doc).encode()
    encoded += b" " * (-len(encoded) % 4)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(encoded) + len(binary))
                     + struct.pack("<II", len(encoded), 0x4E4F534A) + encoded
                     + struct.pack("<II", len(binary), 0x004E4942) + binary)


def sides(path):
    _, images = tiers.read(path)
    return [Image.open(io.BytesIO(data)).size[0] for data in images]


class Tiers(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = pathlib.Path(self.tmp.name)
        self.saved = tiers.ROOT, tiers.INDEX
        tiers.ROOT, tiers.INDEX = self.root, self.root / "data/character_texture_tiers.json"
        (self.root / "data").mkdir()

    def tearDown(self):
        tiers.ROOT, tiers.INDEX = self.saved
        self.tmp.cleanup()

    def run_install(self, master, cls="player", canonical=False):
        tiers.install(argparse.Namespace(master=str(master), model="assets/creatures/tripo/Orc.glb", cls=cls,
                                         canonical=canonical, allow_look_change=False, source="tripo/orc/master.glb", finish="--smooth"))
        return json.loads(tiers.INDEX.read_text())["bodies"]["res://assets/creatures/tripo/Orc.glb"]

    def test_tiers_from_a_4k_master(self):
        master = self.root / "master.glb"
        glb(master, 4096)
        entry = self.run_install(master, canonical=True)
        self.assertEqual(sides(self.root / "assets/creatures/tripo/Orc.glb"), [1024])
        self.assertEqual(sides(self.root / "assets/texture_variants/characters/medium/creatures/tripo/Orc.glb"), [2048])
        self.assertEqual(sides(self.root / "assets/texture_variants/characters/high/creatures/tripo/Orc.glb"), [4096])
        self.assertEqual(entry["high"], "res://assets/texture_variants/characters/high/creatures/tripo/Orc.glb")
        self.assertEqual(tiers.same_body(master, self.root / "assets/creatures/tripo/Orc.glb"), [])
        settings = self.root / "assets/texture_variants/characters/high/creatures/tripo/Orc_Image_0.jpg.import"
        self.assertIn("compress/mode=2", settings.read_text())
        settings.write_text('[remap]\nuid="uid://keep"\n[params]\ncompress/mode=0\nmipmaps/generate=false\n')
        tiers.compress_pictures(self.root / "assets/texture_variants/characters/high/creatures/tripo/Orc.glb")
        text = settings.read_text()  # the settings changed, the uid kept, the remap as Godot writes it (texture_imports)
        self.assertTrue(text.startswith('[remap]\nuid="uid://keep"\n'), text)
        self.assertTrue(text.endswith('[params]\ncompress/mode=2\nmipmaps/generate=true\n'), text)
        self.assertIn("path.s3tc=", text)

    def test_a_linked_body_is_replaced_not_written_through(self):
        master = self.root / "master.glb"
        glb(master, 4096)
        main = self.root / "main.glb"
        glb(main, 1024, mesh=b"OTHERMSH")
        before = main.read_bytes()
        body = self.root / "assets/creatures/tripo/Orc.glb"
        body.parent.mkdir(parents=True)
        os.link(main, body)
        self.run_install(master, canonical=True)
        self.assertEqual(main.read_bytes(), before, "the main checkout's file is unchanged")
        self.assertEqual(sides(body), [1024])

    def test_big_mob_and_small_master(self):
        master = self.root / "master.glb"
        glb(master, 2048)
        entry = self.run_install(master, canonical=True)
        self.assertIn("medium", entry)
        self.assertNotIn("high", entry, "no upscaling to 4096")
        glb(master, 4096)
        self.assertNotIn("high", self.run_install(master, cls="big"))

    def test_another_mesh_is_refused(self):
        master = self.root / "master.glb"
        glb(self.root / "assets/creatures/tripo/Orc.glb", 1024, mesh=b"OTHERMSH")
        glb(master, 4096)
        with self.assertRaises(SystemExit):
            self.run_install(master)


    def test_a_retouched_picture_is_refused(self):
        master = self.root / "master.glb"
        glb(self.root / "assets/creatures/tripo/Orc.glb", 1024, colour=(200, 40, 40))
        glb(master, 4096)
        with self.assertRaises(SystemExit):
            self.run_install(master)
        glb(self.root / "assets/creatures/tripo/Orc.glb", 1024)
        self.assertIn("high", self.run_install(master))


if __name__ == "__main__":
    unittest.main()
