"""A release's files go out as zstd chunks (compress.py); a delta holds only what changed, one manifest per platform."""
import hashlib
import json
import os
import random
import shutil
import subprocess
import sys
import tempfile
import unittest

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, os.path.join(ROOT, "tools/release"))

import compress  # noqa: E402
import delta  # noqa: E402
import packer  # noqa: E402
import patch  # noqa: E402
import sign  # noqa: E402

CHUNK = 1000


def write(folder, file, data):
    path = os.path.join(folder, file)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as handle:
        handle.write(data)
    return {"file": file, "bytes": len(data), "sha256": hashlib.sha256(data).hexdigest()}


def release(folder, name, serial, files, engine_platform="linux.x86_64", godot="4.7.2.stable"):
    """A small fake release: `files` maps pack name to (version, bytes); writes the files and the manifest, compresses."""
    packs = []
    for pack, (version, data) in files.items():
        if packer.is_engine(pack):
            parts = [write(folder, f, d) for f, d in data]
            packs.append(dict(parts[0], name=pack, version=version, parts=parts, godot=godot))
        else:
            packs.append(dict(write(folder, f"packs/{pack}.pck", data), name=pack, version=version))
            if pack == packer.LAUNCHER:
                packs[-1]["godot"] = godot
    manifest = {"schema": 1, "release": name, "kind": "base", "serial": serial, "platform": "", "packs": packs}
    os.makedirs(os.path.join(folder, "packs"), exist_ok=True)
    path = os.path.join(folder, "packs", "manifest.json")
    with open(path, "w") as handle:
        json.dump(manifest, handle)
    compress.compress(folder, chunk=CHUNK, level=3, jobs=2, say=lambda _line: None)
    return path


def load(path):
    with open(path) as handle:
        return json.load(handle)


def unzstd(path):
    return subprocess.run(["zstd", "-d", "-c", "--long=27", path], check=True, capture_output=True).stdout


def pack_bytes(files):
    """The bytes of a real pack of `files` (path to bytes)."""
    with tempfile.TemporaryDirectory() as folder:
        path = os.path.join(folder, "a.pck")
        packer.write_pck(path, (4, 7, 2), [packer.Entry(p, files[p]) for p in sorted(files)])
        with open(path, "rb") as handle:
            return handle.read()


def engine(platform, mark):
    program = "indemma.exe" if platform.startswith("windows") else "indemma." + platform.split(".")[1]
    return (f"engine-{mark}", [(f"{platform}/{program}", mark.encode() * 300), (f"{platform}/override.cfg", b"[x]\n")])


PLATFORMS = ("linux.x86_64", "macos.universal", "windows.x86_64")


class FakeReleases:
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="release-delta-")
        self.addCleanup(shutil.rmtree, self.tmp)
        self.key = os.path.join(self.tmp, "key.pem")
        subprocess.run(["openssl", "genpkey", "-algorithm", "RSA", "-pkeyopt", "rsa_keygen_bits:2048", "-out", self.key],
                       check=True, capture_output=True)
        self.pem = subprocess.run(["openssl", "pkey", "-in", self.key, "-pubout"], check=True, capture_output=True,
                                  text=True).stdout
        engine = [("indemma.x86_64", b"E" * 2500), ("override.cfg", b"[x]\n")]
        self.base_files = {"engine-linux.x86_64": ("engine-1", engine), "code": ("code-1", os.urandom(2100)),
                           "world": ("world-1", b"w" * 3000), "props": ("props-1", b"p" * 500)}
        self.base = release(os.path.join(self.tmp, "r1"), "r1", 100, self.base_files)

    def new(self, changes, serial=200, name="r2"):
        files = dict(self.base_files, **changes)
        folder = os.path.join(self.tmp, name)
        return folder, release(folder, name, serial, files)

    def make(self, folder, manifest, **kw):
        return delta.make(self.base, manifest, os.path.join(folder, compress.FOLDER), os.path.join(self.tmp, "delta"),
                          key=self.key, pem=self.pem, say=lambda _line: None, **kw)


class ThreePlatforms(FakeReleases):
    def setUp(self):
        super().setUp()
        self.base_files = {"code": ("code-1", b"c" * 2100), "world": ("world-1", b"w" * 3000),
                           "props": ("props-1", b"p" * 500), "launcher": ("launcher-1", b"l" * 700)}
        for platform in PLATFORMS:
            self.base_files[f"engine-{platform}"] = engine(platform, platform[:3] + "1")
        self.base = release(os.path.join(self.tmp, "r1"), "r1", 100, self.base_files)

    def build(self, name, serial, changes, platforms=PLATFORMS, godot="4.7.2.stable"):
        files = {k: v for k, v in self.base_files.items() if not k.startswith("engine-") or k[7:] in platforms}
        files.update(changes)
        folder = os.path.join(self.tmp, name)
        return folder, release(folder, name, serial, files, godot=godot)

    def make_in(self, out, folder, manifest, **kw):
        return delta.make(self.base, manifest, os.path.join(folder, compress.FOLDER), os.path.join(self.tmp, out),
                          key=self.key, pem=self.pem, say=lambda _line: None, **kw)

    def read(self, out, name):
        path = os.path.join(self.tmp, out, name)
        self.assertTrue(sign.verify(path, self.pem), f"{name} is signed")
        with open(path, "rb") as handle:
            return handle.read()

    def listed(self, out):
        with open(os.path.join(self.tmp, out, delta.MANIFEST_LIST)) as handle:
            return handle.read().split()


@unittest.skipUnless(shutil.which("zstd") and shutil.which("openssl"), "no zstd or openssl")
class PlatformDeltaTest(ThreePlatforms, unittest.TestCase):
    def test_a_full_release_writes_every_platform_alike_and_no_shared_manifest(self):
        folder, manifest = self.build("r2", 200, {"world": ("world-2", b"W" * 3000)})
        made = self.make_in("d", folder, manifest)
        names = [delta.platform_manifest(p) for p in PLATFORMS]
        self.assertEqual(sorted(self.listed("d")), sorted(names))
        self.assertEqual(len({self.read("d", n) for n in names}), 1, "one manifest, the same bytes under every name")
        self.assertFalse(os.path.exists(os.path.join(self.tmp, "d", "manifest.json")))
        self.assertEqual((made["platforms"], made["base_platforms"]), (list(PLATFORMS), list(PLATFORMS)))

    def test_a_partial_release_writes_only_its_platforms(self):
        changes = {"world": ("world-2", b"W" * 3000), "engine-linux.x86_64": engine("linux.x86_64", "lin2"),
                   "engine-windows.x86_64": engine("windows.x86_64", "win2"), "launcher": ("launcher-2", b"L" * 700)}
        folder, manifest = self.build("r2", 200, changes, ("linux.x86_64", "windows.x86_64"))
        made = self.make_in("d", folder, manifest, platforms=["linux", "windows.x86_64"])
        self.assertEqual(self.listed("d"), ["manifest-linux.x86_64.json", "manifest-windows.x86_64.json"])
        self.assertEqual(self.read("d", "manifest-linux.x86_64.json"), self.read("d", "manifest-windows.x86_64.json"))
        self.assertEqual(made["platforms"], ["linux.x86_64", "windows.x86_64"])
        self.assertEqual(made["base_platforms"], list(PLATFORMS))
        self.assertEqual(sorted(e["name"] for e in made["packs"]),
                         ["engine-linux.x86_64", "engine-windows.x86_64", "launcher", "world"])

    def test_a_named_platform_without_its_engine_or_unknown_and_a_dropped_pack_are_refused(self):
        folder, manifest = self.build("r2", 200, {}, ("linux.x86_64", "windows.x86_64"))
        with self.assertRaisesRegex(delta.Refused, "no engine for macos.universal"):
            self.make_in("d1", folder, manifest)
        with self.assertRaisesRegex(delta.Refused, "not one of the base"):
            self.make_in("d2", folder, manifest, platforms=["linux", "android"])
        folder, manifest = self.build("r3", 300, {}, ("linux.x86_64",))
        os.remove(manifest)
        files = {k: v for k, v in self.base_files.items() if k not in ("props", "engine-macos.universal",
                                                                         "engine-windows.x86_64")}
        manifest = release(folder, "r3", 300, files)
        with self.assertRaisesRegex(delta.Refused, "props: the base has it"):
            self.make_in("d3", folder, manifest, platforms=["linux"])


@unittest.skipUnless(shutil.which("zstd") and shutil.which("openssl"), "no zstd or openssl")
class DeltaTest(FakeReleases, unittest.TestCase):
    def test_chunks_are_standalone_frames_that_rebuild_the_file(self):
        manifest = load(self.base)
        world = next(e for e in manifest["packs"] if e["name"] == "world")
        self.assertEqual(len(world["chunks"]), 3)
        self.assertEqual([c["raw_bytes"] for c in world["chunks"]], [1000, 1000, 1000])
        rebuilt = b"".join(unzstd(os.path.join(self.tmp, "r1", compress.FOLDER, c["file"])) for c in world["chunks"])
        self.assertEqual(hashlib.sha256(rebuilt).hexdigest(), world["sha256"])
        engine = manifest["packs"][0]
        self.assertTrue(all(part["chunks"] for part in engine["parts"]))
        self.assertTrue(world["chunks"][0]["file"].startswith("world.pck." + world["sha256"][:12] + ".1000b.zst."))
        props = next(e for e in manifest["packs"] if e["name"] == "props")
        self.assertEqual([c["file"].rsplit(".", 2)[1:] for c in props["chunks"]], [["zst", "0"]],
                         "a file that fits in one chunk is one chunk, .zst.0")

    def test_files_of_the_same_bytes_share_their_chunks_and_a_size_has_its_own_names(self):
        folder = os.path.join(self.tmp, "twins")
        engine = [("indemma.exe", b"X" * 2500), ("launcher.exe", b"X" * 2500)]
        path = release(folder, "t", 300, {"engine-windows.x86_64": ("engine-1", engine)})
        parts = load(path)["packs"][0]["parts"]
        self.assertEqual(parts[0]["chunks"], parts[1]["chunks"], "the twin names the first file's chunks")
        self.assertTrue(all(c["bytes"] > 0 and c["sha256"] for c in parts[1]["chunks"]))
        made = sorted(os.listdir(os.path.join(folder, compress.FOLDER)))
        self.assertEqual(len(made), len(parts[0]["chunks"]), "each chunk made once")
        self.assertNotEqual(compress.chunk_name("a.pck", "f" * 64, 0, 1 << 27),
                            compress.chunk_name("a.pck", "f" * 64, 0, 1 << 26), "another size, other names")
        self.assertEqual(compress.CHUNK, 128 << 20)

    def test_the_delta_holds_only_what_changed_and_is_signed(self):
        folder, manifest = self.new({"world": ("world-2", b"W" * 3000)})
        made = self.make(folder, manifest)
        self.assertEqual([e["name"] for e in made["packs"]], ["world"])
        self.assertEqual((made["kind"], made["base"], made["release"], made["serial"]), ("delta", "r1", "r2", 200))
        out = os.path.join(self.tmp, "delta")
        self.assertTrue(sign.verify(os.path.join(out, "manifest-linux.x86_64.json"), self.pem))
        with open(os.path.join(out, delta.UPLOAD_LIST)) as handle:
            listed = handle.read().split()
        self.assertEqual(listed, sorted(c["file"] for c in made["packs"][0]["chunks"]))
        self.assertTrue(all(os.path.isfile(os.path.join(out, name)) for name in listed))

    def test_a_base_mismatch_is_refused(self):
        folder, manifest = self.new({"world": ("world-1", b"X" * 3000)})  # the base's version, other bytes
        with self.assertRaises(delta.Refused):
            self.make(folder, manifest)
        folder, manifest = self.new({}, serial=50, name="r0")
        with self.assertRaises(delta.Refused):
            self.make(folder, manifest)
        folder, manifest = self.new({"world": ("world-2", b"W" * 3000)}, name="r3")
        with self.assertRaises(delta.Refused):
            self.make(folder, manifest, expect_base="r9")
        self.assertFalse(os.path.exists(os.path.join(self.tmp, "delta")))

    def test_an_engine_for_a_platform_the_base_lacks_is_refused(self):
        folder, manifest = self.new({"engine-windows.x86_64": ("engine-w", [("indemma.exe", b"W" * 10)])})
        with self.assertRaisesRegex(delta.Refused, "platform the base"):
            self.make(folder, manifest)

    def test_a_dropped_pack_is_refused(self):
        folder = os.path.join(self.tmp, "r2")
        files = {k: v for k, v in self.base_files.items() if k != "props"}
        manifest = release(folder, "r2", 200, files)
        with self.assertRaisesRegex(delta.Refused, "drops"):
            self.make(folder, manifest)

    def test_a_missing_chunk_is_refused_and_a_big_delta_said(self):
        folder, manifest = self.new({"world": ("world-2", b"W" * 3000)})
        chunk = load(manifest)["packs"][2]["chunks"][0]["file"]
        os.rename(os.path.join(folder, compress.FOLDER, chunk), os.path.join(self.tmp, "aside"))
        with self.assertRaisesRegex(delta.Refused, "missing"):
            self.make(folder, manifest)
        os.rename(os.path.join(self.tmp, "aside"), os.path.join(folder, compress.FOLDER, chunk))
        said = []
        delta.make(self.base, manifest, os.path.join(folder, compress.FOLDER), os.path.join(self.tmp, "delta"),
                   key=self.key, pem=self.pem, share=0.01, say=said.append)
        self.assertTrue(any("a new base may be due" in line for line in said))

    def test_the_packer_sees_chunk_name_clashes(self):
        entry = {"name": "a", "file": "a.pck", "sha256": "1", "chunks": [{"file": "x.zst.0", "sha256": "s1"}]}
        other = {"name": "b", "file": "b.pck", "sha256": "2", "chunks": [{"file": "x.zst.0", "sha256": "s2"}]}
        self.assertEqual(packer.flat_clashes([entry, other]), ["x.zst.0"])


@unittest.skipUnless(shutil.which("zstd") and shutil.which("openssl"), "no zstd or openssl")
class PatchedDeltaTest(FakeReleases, unittest.TestCase):
    def setUp(self):
        super().setUp()
        self.old = {f"m/{n}.scn": os.urandom(900) for n in range(8)}
        self.base_files["world"] = ("world-1", pack_bytes(self.old))
        self.base = release(os.path.join(self.tmp, "r1"), "r1", 100, self.base_files)
        self.now = dict(self.old, **{"m/3.scn": os.urandom(950)})
        self.folder, self.manifest = self.new({"world": ("world-2", pack_bytes(self.now))})
        self.out = os.path.join(self.tmp, "delta")

    def said(self, **kw):
        lines = []
        made = delta.make(self.base, self.manifest, os.path.join(self.folder, compress.FOLDER), self.out, key=self.key,
                          pem=self.pem, say=lines.append, chunk=CHUNK, level=3, jobs=2, **kw)
        return made, lines

    def test_a_changed_pack_names_instructions_that_rebuild_it_beside_its_whole_chunks(self):
        made, _ = self.said()
        entry = made["packs"][0]
        whole = {e["name"]: e for e in load(self.manifest)["packs"]}["world"]
        self.assertEqual({k: v for k, v in entry.items() if k != delta.PATCH}, whole,
                         "a launcher that does not know the field reads the entry as before")
        found = entry[delta.PATCH]
        raw = b"".join(unzstd(os.path.join(self.out, c["file"])) for c in found["chunks"])
        self.assertEqual((len(raw), hashlib.sha256(raw).hexdigest()), (found["bytes"], found["sha256"]))
        self.assertEqual(sum(c["raw_bytes"] for c in found["chunks"]), found["bytes"])
        instructions, rebuilt = os.path.join(self.tmp, "in.patch"), os.path.join(self.tmp, "world.pck")
        with open(instructions, "wb") as handle:
            handle.write(raw)
        patch.apply(os.path.join(self.tmp, "r1", "packs/world.pck"), instructions, rebuilt, entry["sha256"])
        self.assertLess(delta.download_bytes(made["packs"], "linux.x86_64"),
                        delta.download_bytes(made["packs"], "linux.x86_64", rebuilds=False))

    def test_the_upload_list_holds_every_named_chunk_and_the_folder_nothing_else(self):
        made, _ = self.said()
        names = {c["file"] for c in delta.chunks_of(made["packs"])}
        self.assertTrue({c["file"] for c in made["packs"][0][delta.PATCH]["chunks"]} <= names)
        with open(os.path.join(self.out, delta.UPLOAD_LIST)) as handle:
            self.assertEqual(set(handle.read().split()), names)
        manifest = delta.platform_manifest("linux.x86_64")
        self.assertEqual(set(os.listdir(self.out)),
                         names | {manifest, manifest + sign.SUFFIX, delta.UPLOAD_LIST, delta.MANIFEST_LIST})
        self.assertTrue(sign.verify(os.path.join(self.out, manifest), self.pem))

    def test_the_share_counts_what_a_rebuilding_launcher_downloads_and_says_both_sums(self):
        made, _ = self.said()
        whole = delta.download_bytes(load(self.base)["packs"], "linux.x86_64")
        less, more = (delta.download_bytes(made["packs"], "linux.x86_64", rebuilds) for rebuilds in (True, False))
        between = (less + more) / 2 / whole
        for share, warned in ((between, False), (less / whole / 2, True)):
            shutil.rmtree(self.out)
            _, lines = self.said(share=share)
            self.assertEqual(any("a new base may be due" in line for line in lines), warned)
            self.assertTrue(any(f"{less / 1e6:.1f} MB" in line and f"{more / 1e6:.1f} MB" in line for line in lines))

    def test_instructions_that_save_nothing_are_left_out(self):
        self.folder, self.manifest = self.new(
            {"world": ("world-3", pack_bytes({f"n/{n}.scn": random.Random(n).randbytes(896) for n in range(8)}))}, name="r3")
        made, _ = self.said()
        self.assertNotIn(delta.PATCH, made["packs"][0])
        self.assertFalse([n for n in os.listdir(self.out) if patch.SUFFIX in n])

    def test_a_pack_the_base_lacks_travels_whole(self):
        self.folder, self.manifest = self.new({"extra": ("extra-1", pack_bytes(self.old))}, name="r3")
        made, _ = self.said()
        self.assertEqual([(e["name"], delta.PATCH in e) for e in made["packs"]], [("extra", False)])

    def test_a_base_pack_that_is_not_the_manifests_is_refused(self):
        with open(os.path.join(self.tmp, "r1", "packs/world.pck"), "ab") as handle:
            handle.write(b"!")
        with self.assertRaisesRegex(delta.Refused, "packs/world.pck"):
            self.said()
        self.assertFalse(os.path.exists(self.out))


if __name__ == "__main__":
    unittest.main()
