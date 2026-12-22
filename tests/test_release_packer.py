"""FEAT.418: tools/release/packer.py splits one export into packs. A written pack reads back byte for byte, an imported
file's .godot targets go with its source, the .godot caches stay in code, never-shipped files are left out, and a pack
whose bytes did not change keeps its version. A second export under another renderer adds only its baked shaders; every shader file the export carries has its saved
material in it, both renderers are baked and neither export's log holds a shader the baker failed (FIX.1418). Only the release set's store files ship (FEAT.440); closed files are
counted and never loose.

    python3 -m unittest tests.test_release_packer        (or tests/run_all.sh python_unittests)
"""
# reads: world
# guards: tools/release/packer.py
import os
import struct
import subprocess
import sys
import tempfile
import unittest

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, os.path.join(ROOT, "tools/release"))

import packer  # noqa: E402
import packs  # noqa: E402

RULES = packs.Packs({
    "never": ["tools/**"],
    "code_keeps": [],
    "packs": [
        {"name": "code", "format": 1, "accepts": {"world": [1], "playdata": [1]}},
        {"name": "playdata", "format": 1, "owns": ["data/world/exits.json"]},
        {"name": "world", "format": 1, "owns": ["data/world/**"], "except": ["data/world/exits.json"]},
        {"name": "props", "format": 1, "store": ["props"]},
    ],
}, {"props": {"folder": "assets/props"}})

IMPORT = b'[remap]\nimporter="texture"\npath="res://.godot/imported/rock.png-abc.ctex"\n\n[deps]\n' \
         b'source_file="res://assets/props/rock.png"\ndest_files=["res://.godot/imported/rock.png-abc.ctex"]\n'


def export():
    E = packer.Entry
    return [
        E(".godot/project.binary", b"settings"),
        E(".godot/uid_cache.bin", b"uids"),
        E(".godot/imported/rock.png-abc.ctex", b"texture"),
        E("assets/props/rock.png.import", IMPORT),
        E("src/a.gdc", b"code"),
        E("src/a.gd.remap", b'[remap]\npath="res://src/a.gdc"\n'),
        E("data/world/height.bin", b"\x01\x02\x03"),
        E("data/world/exits.json", b'{"exits": []}'),
        E("tools/probe.gdc", b"tool"),
    ]


def scene(ids, tail=b"conn_count", compressed=False):
    """A binary scene as Godot imports one: a bundle whose `node_ids` are the given (random) ids; compressed as RSCC
    (zstd, one block) when asked."""
    data = b"RSRC" + bytes(12) + b"PackedScene\0" + packer.NODE_IDS + struct.pack(f"<I{len(ids)}i", len(ids), *ids) \
        + struct.pack("<2I", 5, len(tail) + 1) + tail + b"\0"
    if not compressed:
        return data
    try:
        from compression import zstd
        frame = zstd.compress(data)
    except ImportError:
        frame = subprocess.run(["zstd", "-cq"], input=data, capture_output=True, check=True).stdout
    return packer.RSCC + struct.pack("<4I", packer.ZSTD_MODE, 4096, len(data), len(frame)) + frame  # one block: < 4096


def zstd_frame(data):
    try:
        from compression import zstd
        return zstd.compress(data)
    except ImportError:
        return subprocess.run(["zstd", "-cq"], input=data, capture_output=True, check=True).stdout


class Packer(unittest.TestCase):
    def test_baked_shaders_lose_their_uninitialized_padding(self):
        def container(padding, name=b"SceneShader"):
            reflection = bytearray(64)
            reflection[60:64] = padding
            body = b"GRSC" + struct.pack("<4I", 2, 1, 1, 0) + bytes(reflection) + name + bytes(1)
            return struct.pack("<I", len(body)) + body

        def cache(*paddings):
            return b"GDSC" + struct.pack("<2I", 4, len(paddings) + 1) + struct.pack("<I", 0) + b"".join(container(p) for p in paddings)

        linux = cache(b"\x0e\x7f\x00\x00", b"\x01\x02\x03\x04")
        windows = cache(b"xInd", b"\x09\x09\x09\x09")
        path = ".godot/shader_cache/SceneShader/a/b.vulkan.cache"
        self.assertNotEqual(linux, windows)
        self.assertEqual(packer.baked_shader_bytes(path, linux), packer.baked_shader_bytes(path, windows))
        self.assertEqual(packer.baked_shader_bytes(path, linux), cache(bytes(4), bytes(4)))
        with self.assertRaises(SystemExit):
            packer.baked_shader_bytes(path, b"GDSC" + struct.pack("<2I", 5, 0))
        with self.assertRaises(SystemExit):
            packer.baked_shader_bytes(path, linux + b"\x00")

    def test_another_renderers_baked_shaders_join_the_export(self):
        E = packer.Entry
        cache = b"GDSC" + struct.pack("<2I", 4, 1) + struct.pack("<I", 0)
        forward = packer.BAKED_SHADERS + "a/a.vulkan.cache"
        mobile = packer.BAKED_MOBILE + "b/b.vulkan.cache"
        shared = packer.SHADER_CACHE + "CanvasShaderRD/c/c.vulkan.cache"
        files = export() + [E(forward, cache), E(shared, cache)]
        joined = packer.with_baked(files, [E(mobile, cache), E(shared, cache), E("src/a.gdc", b"other code")])
        paths = [entry.path for entry in joined]
        self.assertIn(forward, paths)
        self.assertIn(mobile, paths)
        self.assertEqual(paths.count(shared), 1)
        self.assertEqual(paths.count("src/a.gdc"), 1)
        self.assertEqual(next(e for e in joined if e.path == "src/a.gdc").data, b"code")
        with self.assertRaises(SystemExit):
            packer.with_baked(files, [E(shared, b"GDSC" + struct.pack("<2I", 4, 2) + struct.pack("<2I", 0, 0))])

    def test_a_drawn_shader_missing_from_the_bake_is_named(self):
        E = packer.Entry
        cache = b"GDSC" + struct.pack("<2I", 4, 1) + struct.pack("<I", 0)
        remap = b'[remap]\npath="res://.godot/exported/133200997/export-abc-floor.res"\n'
        baked = [E(packer.BAKED_SHADERS + "a/a.vulkan.cache", cache), E(packer.BAKED_MOBILE + "b/b.vulkan.cache", cache)]
        shaders = [E("src/runtime/world/shaders/floor.gdshader", b"shader_type spatial;"),
                   E("src/runtime/hud/ring.gdshader", b"shader_type canvas_item;")]
        materials = [E("data/render/shader_materials/runtime/world/shaders/floor.tres.remap", remap),
                     E(".godot/exported/133200997/export-abc-floor.res", b"RSRC"),
                     E("data/render/shader_materials/runtime/hud/ring.tres", b"[gd_resource]")]
        self.assertEqual(packer.unbaked(export() + shaders + materials + baked), [])
        planted = packer.unbaked(export() + shaders + materials[:2] + baked)
        self.assertEqual(len(planted), 1)
        self.assertIn("src/runtime/hud/ring.gdshader", planted[0])
        no_mobile = packer.unbaked(export() + shaders + materials + baked[:1])
        self.assertEqual(len(no_mobile), 1)
        self.assertIn("Mobile", no_mobile[0])
        self.assertEqual(packer.unbaked(export() + shaders + materials, ()), [])

    def test_a_shader_the_baker_failed_in_an_export_log_is_named(self):
        with tempfile.TemporaryDirectory() as folder:
            good, bad = os.path.join(folder, "export.log"), os.path.join(folder, "export-mobile.log")
            with open(good, "w") as handle:
                handle.write("savepack: begin\nERROR: Unable to retrieve SPIR-V data.\nSPIR-V ok\n")
            with open(bad, "w") as handle:
                handle.write("savepack: begin\nERROR: Unable to retrieve SPIR-V data for shader.\n"
                             "   at: _process_work_item\nERROR: Failed to compile code to native for SPIR-V.\n")
            self.assertEqual(packer.baker_failures([good]), [])
            found = packer.baker_failures([good, bad])
            self.assertEqual(len(found), 2)
            self.assertTrue(found[0].startswith("export-mobile.log:2: "))
            self.assertIn("Failed to compile code to native for SPIR-V.", found[1])

    def test_a_written_pack_reads_back(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "a.pck")
            files = export()
            size = packer.write_pck(path, (4, 7, 2), files)
            self.assertEqual(size, os.path.getsize(path))
            godot, back = packer.read_pck(path)
            self.assertEqual(godot, (4, 7, 2))
            self.assertEqual([(e.path, e.data) for e in back], [(e.path, e.data) for e in files])

    def test_files_go_to_the_pack_of_their_source(self):
        grouped, left_out, outside = packer.assign(export(), RULES)
        self.assertEqual(outside, [])
        names = {pack: sorted(e.path for e in entries) for pack, entries in grouped.items()}
        self.assertEqual(names["props"], [".godot/imported/rock.png-abc.ctex", "assets/props/rock.png.import"])
        self.assertEqual(names["code"], [".godot/project.binary", ".godot/uid_cache.bin", "src/a.gd.remap",
                                         "src/a.gdc"])
        self.assertEqual(names["world"], ["data/world/height.bin"])
        self.assertEqual(names["playdata"], ["data/world/exits.json"])
        self.assertEqual(left_out, ["tools/probe.gdc"])

    def test_extras_take_a_folder(self):
        files = export() + [packer.Entry("assets/emaceart/house.fbx", b"m")]
        grouped, _, _ = packer.assign(files, RULES, {"assets/emaceart/": "emaceart"})
        self.assertEqual([e.path for e in grouped["emaceart"]], ["assets/emaceart/house.fbx"])

    def test_only_the_release_set_ships(self):
        files = export() + [
            packer.Entry("assets/props/crate.png.import", IMPORT.replace(b"rock", b"crate")),
            packer.Entry(".godot/imported/crate.png-abc.ctex", b"texture"),
            packer.Entry("assets/props/kit.tres", b"tracked"),
        ]
        release = packer.ReleaseSet({"assets/props/rock.png", "assets/props/rock.png.import"}, ["assets/props/"],
                                    {"assets/props/kit.tres"})
        grouped, _, outside = packer.assign(files, RULES, release_set=release)
        self.assertEqual(sorted(e.path for e in grouped["props"]),
                         [".godot/imported/rock.png-abc.ctex", "assets/props/kit.tres", "assets/props/rock.png.import"])
        self.assertEqual(sorted(outside), [".godot/imported/crate.png-abc.ctex", "assets/props/crate.png.import"])
        self.assertIn("data/world/height.bin", [e.path for e in grouped["world"]])

    def test_a_release_set_file_missing_from_the_export_is_named(self):
        release = packer.ReleaseSet({"assets/props/rock.png", "assets/props/gone.png", "assets/props/License.txt",
                                     "assets/props/kit.gltf", "assets/props/kit.bin"}, ["assets/props/"], set())
        files = export()
        self.assertEqual(release.missing(files, packer.sources(files)), ["assets/props/gone.png", "assets/props/kit.gltf"])

    def test_a_store_file_no_release_ships_is_not_asked_of_the_export(self):
        held = {"data/world/height.bin", "tools/world_fixture.json"}
        self.assertEqual(packer.shipped(held, RULES), {"data/world/height.bin"})

    def test_flat_names_with_other_bytes_are_named(self):
        entries = [{"file": "packs/x.pck", "sha256": "1"}, {"file": "x.pck", "sha256": "2"},
                   {"file": "y.pck", "sha256": "3"}, {"file": "packs/y.pck", "sha256": "3"}]
        self.assertEqual(packer.flat_clashes(entries), ["x.pck"])

    def test_engines_are_given_per_platform_in_order(self):
        engines = packer.engines_by_platform(["linux.x86_64=indemma.x86_64", "windows.x86_64=indemma.exe",
                                              "linux.x86_64=libband_body.so", "windows.x86_64=band_body.dll"])
        self.assertEqual(engines, {"linux.x86_64": ["indemma.x86_64", "libband_body.so"],
                                   "windows.x86_64": ["indemma.exe", "band_body.dll"]})
        self.assertEqual(packer.engine_name("linux.x86_64"), "engine-linux.x86_64")
        with self.assertRaises(SystemExit):
            packer.engines_by_platform(["indemma.x86_64"])

    def test_closed_sources_are_counted_per_pack(self):
        files = export()
        grouped, _, _ = packer.assign(files, RULES)
        counts = packer.closed_count(grouped, ["assets/props/rock.png"], packer.sources(files))
        self.assertEqual(counts, {"props": 2})

    def test_loose_files_are_named(self):
        with tempfile.TemporaryDirectory() as tmp:
            for name in ("indemma.x86_64", "indemma.pck", "override.cfg", "rock.png"):
                open(os.path.join(tmp, name), "w").close()
            os.mkdir(os.path.join(tmp, "packs"))
            self.assertEqual(packer.loose_files(tmp, ["indemma.x86_64"], ("override.cfg",)), ["rock.png"])

    def test_versions_change_only_with_the_bytes(self):
        files = export()[:3]
        content = packer.content_sum(files)
        first = packer.next_version("world", "2026.11.30", content, {})
        self.assertEqual(first, "world-2026.11.30-1")
        previous = {"world": {"version": first, "content": content}}
        self.assertEqual(packer.next_version("world", "2026.12.01", content, previous), first)
        changed = packer.content_sum(files[:2])
        self.assertEqual(packer.next_version("world", "2026.11.30", changed, previous), "world-2026.11.30-2")
        self.assertEqual(packer.next_version("world", "2026.12.01", changed, previous), "world-2026.12.01-1")

    def test_the_engine_lists_every_file_with_its_sum(self):
        with tempfile.TemporaryDirectory() as tmp:
            for name, data in (("indemma.x86_64", b"exe"), ("libmumecore_godot.so", b"library")):
                with open(os.path.join(tmp, name), "wb") as handle:
                    handle.write(data)
            entry = packer.engine_entry(tmp, ["indemma.x86_64", "libmumecore_godot.so"], "2026.12.01", {}, 1, "4.7.2",
                                         "linux.x86_64")
            self.assertEqual([p["file"] for p in entry["parts"]], ["indemma.x86_64", "libmumecore_godot.so"])
            self.assertEqual(entry["parts"][1]["bytes"], 7)
            self.assertEqual(entry["parts"][1]["sha256"], packer.sha256_of(os.path.join(tmp, "libmumecore_godot.so")))
            self.assertEqual((entry["file"], entry["sha256"]), ("indemma.x86_64", entry["parts"][0]["sha256"]))
            self.assertEqual(entry["name"], "engine-linux.x86_64")

    def test_the_launcher_keeps_its_version_while_its_files_are_the_same(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "launcher.pck")
            packer.write_pck(path, (4, 7, 2), export()[:2])
            entry = packer.launcher_entry(tmp, "launcher.pck", "2026.12.01", {}, 1, "4.7.2")
            self.assertEqual((entry["name"], entry["file"], entry["version"]), ("launcher", "launcher.pck",
                                                                                "launcher-2026.12.01-1"))
            self.assertEqual((entry["bytes"], entry["sha256"]), (os.path.getsize(path), packer.sha256_of(path)))
            previous = {"launcher": entry}
            again = packer.launcher_entry(tmp, "launcher.pck", "2026.12.02", previous, 1, "4.7.2")
            self.assertEqual(again["version"], entry["version"])
            packer.write_pck(path, (4, 7, 2), export()[:3])
            changed = packer.launcher_entry(tmp, "launcher.pck", "2026.12.02", previous, 1, "4.7.2")
            self.assertEqual(changed["version"], "launcher-2026.12.02-1")

    def test_a_scene_imported_again_has_the_same_content(self):
        # FIX.802: every import draws new node ids; nothing else changes, so the pack's content stays.
        for compressed in (False, True):
            first = [packer.Entry(".godot/imported/rock.glb-abc.scn", scene([11, -7, 3], compressed=compressed))]
            again = [packer.Entry(".godot/imported/rock.glb-abc.scn", scene([905, 42, -1], compressed=compressed))]
            other = [packer.Entry(".godot/imported/rock.glb-abc.scn", scene([11, -7, 3], b"conns", compressed))]
            self.assertNotEqual(first[0].data, again[0].data)
            self.assertEqual(packer.content_sum(first), packer.content_sum(again))
            self.assertNotEqual(packer.content_sum(first), packer.content_sum(other))

    def test_a_scene_of_whole_blocks_reads_its_empty_last_block(self):
        # Fable's review of FIX.802: Godot's FileAccessCompressed writes total // block + 1 blocks, so a scene whose size
        # is an exact multiple of the block size ends with an empty block; its ids are still zeroed.
        def blocks(data, size):
            frames = [zstd_frame(data[at:at + size]) for at in range(0, len(data) + 1, size)]
            return packer.RSCC + struct.pack("<3I", packer.ZSTD_MODE, size, len(data)) \
                + struct.pack(f"<{len(frames)}I", *[len(f) for f in frames]) + b"".join(frames)
        first, again = scene([11, -7, 3]), scene([905, 42, -1])
        size = 16
        pad = (-len(first)) % size
        first, again = first + bytes(pad), again + bytes(pad)
        self.assertEqual(len(first) % size, 0)
        self.assertGreater(len(first) // size, 1)
        a = packer.canonical(".godot/imported/rock.glb-abc.scn", blocks(first, size))
        b = packer.canonical(".godot/imported/rock.glb-abc.scn", blocks(again, size))
        self.assertEqual(len(a), len(first))
        self.assertEqual(a, b)

    def test_the_same_content_keeps_the_previous_bytes(self):
        # One version is one set of bytes: a launcher.pck imported again ships the previous build's file.
        with tempfile.TemporaryDirectory() as tmp:
            old_dir, new_dir = os.path.join(tmp, "old"), os.path.join(tmp, "new")
            os.makedirs(os.path.join(old_dir, "packs"))
            os.makedirs(new_dir)
            packer.write_pck(os.path.join(old_dir, "launcher.pck"), (4, 7, 2),
                             [packer.Entry(".godot/imported/a.glb-1.scn", scene([1, 2]))])
            old = packer.launcher_entry(old_dir, "launcher.pck", "2026.12.01", {}, 1, "4.7.2")
            path = os.path.join(new_dir, "launcher.pck")
            packer.write_pck(path, (4, 7, 2), [packer.Entry(".godot/imported/a.glb-1.scn", scene([8, 9]))])
            missing = packer.launcher_entry(new_dir, "launcher.pck", "2026.12.04", {"launcher": old}, 1, "4.7.2")
            self.assertEqual(missing["version"], "launcher-2026.12.04-1")  # no previous file: a new version
            kept = packer.launcher_entry(new_dir, "launcher.pck", "2026.12.04", {"launcher": old}, 1, "4.7.2", old_dir)
            self.assertEqual((kept["version"], kept["sha256"]), (old["version"], old["sha256"]))
            self.assertEqual(packer.sha256_of(path), old["sha256"])

    def test_playdata_gets_its_version(self):
        entry = packer.Entry("data/world/exits.json", b'{"exits": []}')
        packer.stamp(entry, "playdata-2026.11.30-1")
        self.assertIn(b'"version": "playdata-2026.11.30-1"', entry.data)


if __name__ == "__main__":
    unittest.main()
