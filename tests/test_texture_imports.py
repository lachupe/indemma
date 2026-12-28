"""tools/texture_imports.py (FEAT.148): the one rule for a model's pictures. Its own tree first, then the shipped assets.

    python3 -m unittest tests.test_texture_imports
"""
import contextlib
import hashlib
import io
import json
import os
import pathlib
import re
import struct
import sys
import tempfile
import unittest
import unittest.mock

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(ROOT / "tools" / "meshy"))
from compression import zstd  # noqa: E402

import stale_imports  # noqa: E402
import texture_imports as rule  # noqa: E402
import texture_variants  # noqa: E402

FLOOR_CODE = 'const F := "res://assets/murals/floor.jpg"\n'
ROOMS_CODE = ('const A := "res://assets/floors/stone.jpg"\nconst B := "res://assets/murals/%s.jpg"\n'
              'const C := "res://assets/ui/button.png"\nconst D := "res://assets/rock/rock_normals.png"\n')
HUD_CODE = 'const L := "res://assets/brand/logo.png"\n'
GROUND_CODE = 'const G := "res://assets/ground/ground_albedo_height.webp"\n'
LOSSLESS = ('[remap]\n\nimporter="texture"\nuid="uid://%s"\n\n[params]\n\ncompress/mode=0\ncompress/normal_map=0\n'
            'mipmaps/generate=false\nprocess/size_limit=0\ndetect_3d/compress_to=%d\n')


def glb(path, doc):
    encoded = json.dumps(doc).encode()
    encoded += b" " * (-len(encoded) % 4)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(struct.pack("<III", 0x46546C67, 2, 20 + len(encoded)) + struct.pack("<II", len(encoded), 0x4E4F534A) + encoded)


class Rule(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = pathlib.Path(self.tmp.name) / "assets"
        # Image_2 is the normal map (texture 0 -> image 0 named Image_2), Image_0 the colour (texture 1 -> image 1).
        glb(self.root / "props/Crate.glb", {
            "images": [{"name": "Image_2", "bufferView": 0}, {"name": "Image_0", "bufferView": 1}],
            "textures": [{"source": 0}, {"source": 1}],
            "materials": [{"normalTexture": {"index": 0}, "pbrMetallicRoughness": {"baseColorTexture": {"index": 1}}}]})
        self.make("props/Crate_Image_0.jpg", 1, 1)
        self.make("props/Crate_Image_2.jpg", 2, 1)
        self.make("ui/Button_Image_0.png", 3, 1)       # beside no .glb under ui/
        glb(self.root / "ui/Button.glb", {"images": [{"name": "Image_0"}]})  # even beside one: 2D pictures stay lossless
        glb(self.root / "props/Chosen.glb", {"images": [{"name": "Image_0"}]})
        self.make("props/Chosen_Image_0.jpg", 4, 0)    # compress_to=0: someone chose that
        self.make("props/Crate_Image_1.jpg", 8, 1)     # the .glb names no Image_1: an orphan of an earlier export, still a model picture
        self.make("props/Lonely_Image_0.jpg", 5, 1)    # no .glb
        self.make("props/Crate_Other_Image_0.jpg", 6, 1)  # another model's picture, the glob finds it

    def make(self, name, uid, compress_to):
        path = self.root / (name + ".import")
        path.parent.mkdir(parents=True, exist_ok=True)
        (self.root / name).write_bytes(b"x")
        path.write_text(LOSSLESS % (uid, compress_to))

    def text(self, name):
        return (self.root / (name + ".import")).read_text()

    def test_check_lists_exactly_the_model_pictures(self):
        findings, strays, _ = rule.scan(self.root)
        self.assertEqual(sorted(p.name for p, _, _ in findings), ["Crate_Image_0.jpg", "Crate_Image_1.jpg", "Crate_Image_2.jpg"])
        self.assertEqual(sorted(p.name for p in strays), ["Crate_Image_1.jpg", "Crate_Other_Image_0.jpg"])
        self.assertEqual({p.name: n for p, _, n in findings},
                         {"Crate_Image_0.jpg": False, "Crate_Image_1.jpg": False, "Crate_Image_2.jpg": True})

    @staticmethod
    def without_remap(text):
        """The lines of an .import less the remap Godot writes (path.s3tc, metadata, [deps]) and blank lines."""
        text = rule.STALE.sub("", text)
        return [line for line in text.splitlines() if line and line != "[deps]" and not line.startswith("source_file=")]

    def test_fix_changes_three_settings_writes_the_remap_and_nothing_else(self):
        before = {n: self.text(n) for n in ("props/Crate_Image_0.jpg", "props/Crate_Image_2.jpg", "ui/Button_Image_0.png",
                                           "props/Chosen_Image_0.jpg", "props/Lonely_Image_0.jpg", "props/Crate_Other_Image_0.jpg")}
        findings, _, _ = rule.scan(self.root)
        for picture, _, is_normal in findings:
            settings = picture.with_name(picture.name + ".import")
            settings.write_text(rule.rewrite(settings.read_text(), is_normal, rule.res_path(picture)))
        colour, normal = self.text("props/Crate_Image_0.jpg"), self.text("props/Crate_Image_2.jpg")
        self.assertEqual(self.without_remap(colour), self.without_remap(before["props/Crate_Image_0.jpg"].replace(
            "compress/mode=0", "compress/mode=2").replace("mipmaps/generate=false", "mipmaps/generate=true")))
        self.assertEqual(self.without_remap(normal), self.without_remap(colour.replace(
            "compress/normal_map=0", "compress/normal_map=1").replace("uid://1", "uid://2")))
        self.assertTrue(rule.remap_complete(colour, "res://assets/props/Crate_Image_0.jpg"))
        for name in ("ui/Button_Image_0.png", "props/Chosen_Image_0.jpg", "props/Lonely_Image_0.jpg", "props/Crate_Other_Image_0.jpg"):
            self.assertEqual(self.text(name), before[name], name)
        self.assertEqual(rule.scan(self.root)[0], [])

    def test_banners_and_foliage_cards_import_bc7_and_the_rest_do_not(self):
        """PERF.47: BC7 (compress/high_quality, a .bptc.ctex) for a banner model's colour picture and for the foliage
        cards of HQ_FILES; a banner's normal map, bark and every other model picture stay S3TC."""
        glb(self.root / "props/Banner_Red.glb", {
            "images": [{"name": "Image_2", "bufferView": 0}, {"name": "Image_0", "bufferView": 1}],
            "textures": [{"source": 0}, {"source": 1}],
            "materials": [{"normalTexture": {"index": 0}, "pbrMetallicRoughness": {"baseColorTexture": {"index": 1}}}]})
        self.make("props/Banner_Red_Image_0.jpg", 11, 1)
        self.make("props/Banner_Red_Image_2.jpg", 12, 1)
        self.make("nature/megakit-bushes/Flowers.png", 13, 1)
        self.make("nature/megakit-bushes/Bark_Normal.png", 14, 1)
        findings, _, _ = rule.scan(self.root)
        for picture, _, is_normal in findings:
            settings = picture.with_name(picture.name + ".import")
            settings.write_text(rule.rewrite(settings.read_text(), is_normal, rule.res_path(picture), rule.wants_hq(picture)))
        colour, normal = self.text("props/Banner_Red_Image_0.jpg"), self.text("props/Banner_Red_Image_2.jpg")
        card = self.text("nature/megakit-bushes/Flowers.png")
        for text in (colour, card):
            self.assertIn("compress/high_quality=true", text)
            self.assertIn("path.bptc=", text)
            self.assertIn(".bptc.ctex", text)
            self.assertNotIn("path.s3tc", text)
        self.assertNotIn("high_quality=true", normal)
        self.assertIn("path.s3tc=", normal)
        self.assertNotIn("high_quality=true", self.text("props/Crate_Image_0.jpg"))
        self.assertEqual(self.text("nature/megakit-bushes/Bark_Normal.png"), LOSSLESS % (14, 1))
        self.assertEqual(rule.scan(self.root)[0], [])
        # the rule is reversible: a picture the rule no longer names goes back to S3TC
        back = rule.rewrite(colour, False, rule.res_path(self.root / "props/Banner_Red_Image_0.jpg"), False)
        self.assertIn("path.s3tc=", back)
        self.assertNotIn("high_quality=true", back)

    def test_a_stale_lossless_remap_is_dropped_so_godot_imports_again(self):
        stale = (LOSSLESS % (7, 1)).replace("compress/mode=0", "compress/mode=2").replace("mipmaps/generate=false", "mipmaps/generate=true")
        old = 'path="res://.godot/imported/Crate_Image_0.jpg-x.ctex"'
        stale = stale.replace('importer="texture"\n', 'importer="texture"\n%s\nmetadata={\n"vram_texture": false\n}\n'
                              'generator_parameters={\n"md5": "a"\n}\n\n[deps]\ndest_files=["%s"]\n' % (old, old[6:-1]))
        (self.root / "props/Crate_Image_0.jpg.import").write_text(stale)
        findings, _, _ = rule.scan(self.root)
        self.assertIn("stale remap", {p.name: b for p, b, _ in findings}["Crate_Image_0.jpg"])
        fixed = rule.rewrite(stale, False, "res://assets/props/Crate_Image_0.jpg")
        for gone in (old, "Crate_Image_0.jpg-x.ctex", '"vram_texture": false', "generator_parameters"):
            self.assertNotIn(gone, fixed)
        self.assertIn('uid="uid://7"', fixed)
        self.assertFalse(rule.stale_remap(fixed))
        self.assertTrue(rule.remap_complete(fixed, "res://assets/props/Crate_Image_0.jpg"))

    def test_the_cli_fix_is_idempotent(self):
        argv = sys.argv
        self.addCleanup(setattr, sys, "argv", argv)
        sys.argv = ["texture_imports.py", "fix", "--root=%s" % self.root]
        self.assertEqual(rule.main(), 0)
        once = {p: p.read_text() for p in self.root.rglob("*.import")}
        self.assertEqual(rule.main(), 0)
        self.assertEqual(once, {p: p.read_text() for p in self.root.rglob("*.import")})
        sys.argv = ["texture_imports.py", "check", "--root=%s" % self.root]
        self.assertEqual(rule.main(), 0)

    def test_a_wall_painting_imports_lossy_and_keeps_every_other_line(self):
        self.make("murals/oak.jpg", 9, 1)
        self.make("murals/oak_rock.png", 10, 1)
        before = self.text("murals/oak.jpg")
        self.assertEqual({p.name for p, _, _ in rule.scan(self.root)[0]} & {"oak.jpg", "oak_rock.png"}, {"oak.jpg", "oak_rock.png"})
        with unittest.mock.patch.object(sys, "argv", ["texture_imports.py", "fix", "--root=%s" % self.root]):
            rule.main()
        after = self.text("murals/oak.jpg")
        self.assertEqual({key: rule.setting(after, key) for key, _ in rule.LOSSY}, dict(rule.LOSSY))
        self.assertEqual(set(before.splitlines()) - set(after.splitlines()), {"compress/mode=0", "mipmaps/generate=false"})
        self.assertFalse([p for p, _, _ in rule.scan(self.root)[0] if p.parent.name == "murals"])

    def test_a_wall_painting_at_lossy_without_mipmaps_is_reported(self):
        self.make("murals/oak.jpg", 9, 1)
        settings = self.root / "murals/oak.jpg.import"
        settings.write_text(rule.lossy(settings.read_text()).replace("mipmaps/generate=true", "mipmaps/generate=false"))
        self.assertEqual(rule.setting(settings.read_text(), "compress/lossy_quality"), "0.9")
        found = {p.name: broken for p, broken, _ in rule.scan(self.root)[0]}
        self.assertEqual(found["oak.jpg"], ["mipmaps/generate"])

    def test_fix_writes_a_new_import_file_and_leaves_a_hard_link_alone(self):
        self.make("murals/oak.jpg", 9, 1)
        settings = self.root / "murals/oak.jpg.import"
        link = self.root / "murals/oak_link.import"
        os.link(settings, link)
        old = link.read_text()
        with unittest.mock.patch.object(sys, "argv", ["texture_imports.py", "fix", "--root=%s" % self.root]):
            rule.main()
        self.assertEqual(link.read_text(), old)
        self.assertEqual(os.stat(link).st_nlink, 1)
        self.assertEqual(rule.setting(settings.read_text(), "mipmaps/generate"), "true")

    def test_a_floor_the_code_names_in_the_paintings_folder_keeps_the_rule_of_the_3d_code(self):
        self.make("murals/floor.jpg", 11, 1)
        code = self.root.parent / "src/runtime/rooms/floors.gd"
        code.parent.mkdir(parents=True)
        code.write_text(FLOOR_CODE)
        with unittest.mock.patch.object(sys, "argv", ["texture_imports.py", "fix", "--root=%s" % self.root]):
            rule.main()
        self.assertEqual(rule.setting(self.text("murals/floor.jpg"), "compress/mode"), "2")
        self.assertEqual(rule.scan(self.root)[0], [])

    def test_compress_pictures_writes_a_missing_import(self):
        (self.root / "props/Crate_Image_2.jpg.import").unlink()
        rule.compress_pictures(self.root / "props/Crate.glb")
        self.assertIn("compress/normal_map=1", self.text("props/Crate_Image_2.jpg"))
        self.assertIn("compress/mode=2", self.text("props/Crate_Image_0.jpg"))


class Reach(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.project = pathlib.Path(self.tmp.name)
        (self.project / "project.godot").write_text("")
        self.root = self.project / "assets"

    def make(self, name, compress_to=1, importer="texture"):
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(b"x")
        text = LOSSLESS % (7, compress_to)
        (self.root / (name + ".import")).write_text(text.replace('importer="texture"', 'importer="%s"' % importer))

    def found(self):
        return {p.relative_to(self.root).as_posix(): normal for p, _, normal in rule.scan(self.root)[0]}

    def test_a_gltf_picture_named_by_its_uri_follows_the_rule(self):
        (self.root / "kit").mkdir(parents=True)
        (self.root / "kit/Rock.gltf").write_text(json.dumps({
            "images": [{"uri": "Rock_Diffuse.png"}, {"uri": "Rock_Normal.png"}],
            "textures": [{"source": 0}, {"source": 1}],
            "materials": [{"normalTexture": {"index": 1}}]}))
        self.make("kit/Rock_Diffuse.png")
        self.make("kit/Rock_Normal.png")
        self.assertEqual(self.found(), {"kit/Rock_Diffuse.png": False, "kit/Rock_Normal.png": True})

    def test_a_picture_3d_code_names_follows_the_rule_even_with_compress_to_zero(self):
        code = self.project / "src/runtime/rooms/floor.gd"
        code.parent.mkdir(parents=True)
        code.write_text(ROOMS_CODE)
        hud = self.project / "src/runtime/hud/logo.gd"
        hud.parent.mkdir(parents=True)
        hud.write_text(HUD_CODE)
        for name in ("floors/stone.jpg", "ui/button.png", "brand/logo.png", "rock/rock_normals.png"):
            self.make(name, compress_to=0)
        self.assertEqual(self.found(), {"floors/stone.jpg": False, "rock/rock_normals.png": False})
        data = rule.code_pictures(self.root)
        self.assertTrue(data[self.root / "rock/rock_normals.png"])
        self.assertFalse(data[self.root / "floors/stone.jpg"])

    def test_a_texture_array_is_left_to_its_own_importer(self):
        code = self.project / "src/runtime/world/ground.gd"
        code.parent.mkdir(parents=True)
        code.write_text(GROUND_CODE)
        self.make("ground/ground_albedo_height.webp", importer="2d_array_texture")
        self.assertEqual(self.found(), {})

    def test_every_lossless_exception_has_its_reason(self):
        self.assertTrue(rule.KEPT_LOSSLESS)
        for pattern, reason in rule.KEPT_LOSSLESS.items():
            self.assertGreater(len(reason.split()), 4, pattern)


class Remap(unittest.TestCase):
    """The remap is the one Godot's texture importer writes for a VRAM picture (FIX, 2026-11-28: a rule-form .import
    with no remap does not load, and the store carried six such)."""
    # What Godot 4 wrote for a VRAM picture with compress/mode=2 (the [remap] and [deps] halves; [params] after).
    GODOT = ('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\nuid="uid://9"\npath.s3tc="%(d)s"\nmetadata={\n'
             '"imported_formats": ["s3tc_bptc"],\n"vram_texture": true\n}\n\n[deps]\n\nsource_file="%(r)s"\n'
             'dest_files=["%(d)s"]\n\n[params]\n\ncompress/mode=2\ncompress/normal_map=0\nmipmaps/generate=true\n'
             'detect_3d/compress_to=1\n')

    def test_the_imported_name_is_the_file_and_the_md5_of_its_res_path(self):
        res = "res://assets/props/meshy-icons/Some Model_Image_0.jpg"
        self.assertEqual(rule.imported(res), "res://.godot/imported/Some Model_Image_0.jpg-%s.s3tc.ctex"
                         % hashlib.md5(res.encode()).hexdigest())

    def test_res_path_is_relative_to_the_project(self):
        with tempfile.TemporaryDirectory() as tmp:
            (pathlib.Path(tmp) / "project.godot").write_text("")
            picture = pathlib.Path(tmp) / "assets/props/A_Image_0.jpg"
            self.assertEqual(rule.res_path(picture), "res://assets/props/A_Image_0.jpg")

    def test_a_rule_form_import_without_remap_breaks_and_is_written_as_godot_writes_it(self):
        res = "res://assets/props/A_Image_0.jpg"
        godot = self.GODOT % {"d": rule.imported(res), "r": res}
        rule_form = ('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\nuid="uid://9"\n\n[deps]\n\n'
                     'source_file="%s"\n\n[params]\n\ncompress/mode=2\ncompress/normal_map=0\nmipmaps/generate=true\n'
                     'detect_3d/compress_to=1\n' % res)
        self.assertFalse(rule.remap_complete(rule_form, res))
        self.assertEqual(rule.rewrite(rule_form, False, res), godot)
        self.assertEqual(rule.rewrite(godot, False, res), godot)  # a complete one is left as Godot wrote it
        with tempfile.TemporaryDirectory() as tmp:
            root = pathlib.Path(tmp) / "assets"
            glb(root / "props/A.glb", {"images": [{"name": "Image_0"}]})
            (root / "props/A_Image_0.jpg").write_bytes(b"x")
            (root / "props/A_Image_0.jpg.import").write_text(rule_form)
            self.assertEqual([b for _, b, _ in rule.scan(root)[0]], [["no remap"]])
            (root / "props/A_Image_0.jpg.import").write_text(godot)
            self.assertEqual(rule.scan(root)[0], [])

    def test_a_new_import_comes_with_its_remap(self):
        res = "res://assets/props/A_Image_0.jpg"
        self.assertTrue(rule.remap_complete(rule.rewrite(rule.IMPORT, True, res), res))


class Shipped(unittest.TestCase):
    def test_every_shipped_model_picture_follows_the_rule(self):
        assets = ROOT / "assets"
        if not any(assets.rglob("*.glb")):
            self.skipTest("the store is not pulled: no models under assets/")
        findings, _, _ = rule.scan(assets)
        self.assertEqual([], [str(p.relative_to(ROOT)) for p, _, _ in findings][:20],
                         "model pictures break the rule: run tools/texture_imports.py fix, then import")

    def test_every_texture_variant_picture_carries_a_valid_image_uid(self):
        variants = ROOT / "assets" / "texture_variants"
        if not variants.is_dir() or not any(variants.rglob("*.glb")):
            self.skipTest("the store is not pulled: no texture variants under assets/")
        bad = []
        for model in sorted(variants.rglob("*.glb")):
            pictures, _ = rule.model_pictures(model)
            for picture in pictures:
                settings = picture.with_name(picture.name + ".import")
                if not settings.exists() or not re.search(r'(?m)^uid="uid://[a-y0-8]+"$', settings.read_text()):
                    bad.append(str(picture.relative_to(ROOT)))
        self.assertEqual([], bad[:20])


class TextureVariants(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.project = pathlib.Path(self.tmp.name)
        (self.project / "project.godot").write_text("")
        self.assets = self.project / "assets"
        self.source = self.assets / "props" / "Crate.glb"
        self.output = self.assets / "texture_variants" / "low" / "props" / "Crate.glb"
        self.textured_glb(self.source)

    @staticmethod
    def textured_glb(path, pixels=(b"normal", b"colour")):
        binary = b"".join(pixels)
        doc = {
            "asset": {"version": "2.0"},
            "buffers": [{"byteLength": len(binary)}],
            "bufferViews": [{"buffer": 0, "byteOffset": 0, "byteLength": len(pixels[0])},
                            {"buffer": 0, "byteOffset": len(pixels[0]), "byteLength": len(pixels[1])}],
            "images": [{"name": "Image_2", "mimeType": "image/jpeg", "bufferView": 0},
                       {"name": "Image_0", "mimeType": "image/jpeg", "bufferView": 1}],
            "textures": [{"source": 0}, {"source": 1}],
            "materials": [{"normalTexture": {"index": 0}, "pbrMetallicRoughness": {"baseColorTexture": {"index": 1}}}],
        }
        encoded = json.dumps(doc).encode()
        encoded += b" " * (-len(encoded) % 4)
        padded = binary + b"\0" * (-len(binary) % 4)
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(encoded) + len(padded))
                         + struct.pack("<II", len(encoded), 0x4E4F534A) + encoded
                         + struct.pack("<II", len(padded), 0x004E4942) + padded)

    def test_write_model_writes_a_valid_image_uid_for_each_sidecar(self):
        texture_variants.write_model(self.source, self.output, [(b"normal", "image/jpeg"), (b"colour", "image/jpeg")])
        for name, normal in (("Image_2", True), ("Image_0", False)):
            picture = self.output.with_name("Crate_%s.jpg" % name)
            self.assertTrue(picture.is_file())
            settings = picture.with_name(picture.name + ".import")
            self.assertTrue(settings.is_file(), picture)
            text = settings.read_text()
            self.assertRegex(text, r'(?m)^uid="uid://[a-y0-8]+"$')
            if normal:
                self.assertIn("compress/normal_map=1", text)
            else:
                self.assertNotIn("compress/normal_map=1", text)
            self.assertIn('source_file="%s"' % rule.res_path(picture), text)
        before = {p.name: p.read_text() for p in self.output.parent.glob("Crate_*.jpg.import")}
        texture_variants.write_model(self.source, self.output, [(b"other-normal", "image/jpeg"), (b"other-colour", "image/jpeg")])
        self.assertEqual(before, {p.name: p.read_text() for p in self.output.parent.glob("Crate_*.jpg.import")})

    def test_existing_uid_is_kept_and_a_missing_uid_is_written(self):
        self.output.parent.mkdir(parents=True, exist_ok=True)
        kept = self.output.with_name("Crate_Image_2.jpg.import")
        kept.write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\nuid="uid://keep"\n')
        texture_variants.write_model(self.source, self.output, [(b"normal", "image/jpeg"), (b"colour", "image/jpeg")])
        self.assertIn('uid="uid://keep"', kept.read_text())
        other = self.output.with_name("Crate_Image_0.jpg.import").read_text()
        self.assertRegex(other, r'(?m)^uid="uid://[a-y0-8]+"$')

    def test_a_variants_image_uid_is_the_same_on_another_checkout(self):
        first = texture_variants.image_uid(self.output.with_name("Crate_Image_2.jpg"))
        other_project = pathlib.Path(tempfile.mkdtemp(dir=self.project))
        (other_project / "project.godot").write_text("")
        other = other_project / "assets" / "texture_variants" / "low" / "props" / "Crate_Image_2.jpg"
        self.assertEqual(first, texture_variants.image_uid(other))
        self.assertRegex(first, r'^uid://[a-y0-8]+$')


def scene_body(pictures):
    def text(value):
        raw = value.encode() + b"\0"
        return struct.pack("<I", len(raw)) + raw

    body = struct.pack("<IIIII", 0, 1, 4, 7, 6) + text("PackedScene") + struct.pack("<QIQ", 0, 3, 2 ** 64 - 1)
    body += b"\0" * 44 + struct.pack("<I", 0) + struct.pack("<I", len(pictures))
    for path, number in pictures:
        body += text("Texture2D") + text("res://" + path) + struct.pack("<Q", number)
    return body


def scene_file(pictures):
    body = scene_body(pictures)
    half = len(body) // 2 + 1
    blocks = [zstd.compress(body[:half]), zstd.compress(body[half:])]
    head = b"RSCC" + struct.pack("<IIII", 2, half, len(body), len(blocks[0]))
    return head + struct.pack("<I", len(blocks[1])) + b"".join(blocks)


class StaleScenes(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.root = self.dir.name
        os.makedirs(os.path.join(self.root, ".godot", "imported"))
        os.makedirs(os.path.join(self.root, "assets", "kit"))
        self.number = 0x261dd043d2ee8931

    def tearDown(self):
        self.dir.cleanup()

    def model(self, name, named):
        pictures = os.path.join("assets", "kit", name + ".png")
        with open(os.path.join(self.root, pictures + ".import"), "w") as handle:
            handle.write('[remap]\n\nimporter="texture"\nuid="%s"\n' % stale_imports.uid_text(self.number))
        scene = name + ".glb-0123456789abcdef0123456789abcdef.scn"
        with open(os.path.join(self.root, ".godot", "imported", scene), "wb") as handle:
            handle.write(scene_file([(pictures, named)]))
        with open(os.path.join(self.root, ".godot", "imported", scene[:-4] + ".md5"), "w") as handle:
            handle.write("source_md5=\"1\"\n")
        with open(os.path.join(self.root, "assets", "kit", name + ".glb.import"), "w") as handle:
            handle.write('[remap]\n\nimporter="scene"\npath="res://.godot/imported/%s"\n' % scene)
        return scene

    def test_the_uid_text_is_the_one_godot_wrote(self):
        self.assertEqual(stale_imports.uid_text(self.number), "uid://bfep1ocoayyvh")

    def test_a_scene_naming_the_pictures_uid_is_current(self):
        self.model("fresh", self.number)
        self.assertEqual(stale_imports.stale_scenes(self.root), ([], []))
        self.assertEqual(stale_imports.main(["--root=" + self.root, "--scenes"]), 0)

    def test_a_scene_naming_another_uid_is_stale_and_the_files_to_delete_are_named(self):
        scene = self.model("old", self.number + 1)
        self.model("fresh", self.number)
        self.assertEqual(stale_imports.stale_scenes(self.root),
                         ([("assets/kit/old.glb", "assets/kit/old.png", scene)], []))
        self.assertEqual(stale_imports.deletions(self.root, scene),
                         [os.path.join(".godot", "imported", scene),
                          os.path.join(".godot", "imported", scene[:-4] + ".md5")])
        self.assertEqual(stale_imports.main(["--root=" + self.root, "--scenes"]), 1)
        self.assertEqual(stale_imports.main(["--root=" + self.root, "--quiet"]), 0)
        self.assertTrue(os.path.exists(os.path.join(self.root, ".godot", "imported", scene)))

    def test_a_scene_that_is_missing_is_not_judged(self):
        scene = self.model("gone", self.number + 1)
        os.remove(os.path.join(self.root, ".godot", "imported", scene))
        self.assertEqual(stale_imports.stale_scenes(self.root), ([], []))
        self.assertEqual(stale_imports.main(["--root=" + self.root, "--scenes"]), 0)

    def test_a_corrupt_scene_is_named_and_the_others_are_still_judged(self):
        broken = self.model("broken", self.number)
        cut = self.model("cut", self.number)
        old = self.model("old", self.number + 1)
        imported = os.path.join(self.root, ".godot", "imported")
        with open(os.path.join(imported, broken), "r+b") as handle:
            handle.seek(40)
            handle.write(b"\xff" * 30)
        with open(os.path.join(imported, cut), "r+b") as handle:
            handle.truncate(30)
        found, unreadable = stale_imports.stale_scenes(self.root)
        self.assertEqual((found, unreadable), ([("assets/kit/old.glb", "assets/kit/old.png", old)], sorted([broken, cut])))
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            self.assertEqual(stale_imports.main(["--root=" + self.root, "--scenes"]), 1)
        self.assertIn(os.path.join(".godot", "imported", broken), out.getvalue())
        self.assertIn("old.glb", out.getvalue())

    def test_a_scene_whose_size_is_an_exact_multiple_of_the_block_size_has_one_more_empty_block(self):
        body = scene_body([("assets/kit/exact.png", self.number)])
        body += b"\0" * (-len(body) % 64)
        block = len(body) // 2
        blocks = [zstd.compress(body[:block]), zstd.compress(body[block:]), zstd.compress(b"")]
        head = b"RSCC" + struct.pack("<IIII", 2, block, len(body), len(blocks[0])) + struct.pack("<II", len(blocks[1]), len(blocks[2]))
        self.assertEqual(len(body) // block, 2)
        self.assertEqual(stale_imports.scene_pictures(head + b"".join(blocks)), {"assets/kit/exact.png": stale_imports.uid_text(self.number)})


if __name__ == "__main__":
    unittest.main()
