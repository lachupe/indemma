"""FEAT.424 slice 4: a release's files go out as standalone zstd chunks (tools/release/compress.py) and a delta is made
from the base and the new release's manifests (tools/release/delta.py): only the changed entries, signed, with the
chunks to upload; its refusals (a base mismatch, an engine for a platform the base lacks, a dropped pack, missing
chunks, over the budget).

    python3 -m unittest tests.test_release_delta        (or tests/run_all.sh python_unittests)
"""
# guards: tools/release/compress.py, tools/release/delta.py, tools/release/packer.py, tools/release/merge.py
import hashlib
import json
import os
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
import merge  # noqa: E402
import packer  # noqa: E402
import sign  # noqa: E402

CHUNK = 1000  # bytes: small files still give several chunks


def write(folder, file, data):
    path = os.path.join(folder, file)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as handle:
        handle.write(data)
    return {"file": file, "bytes": len(data), "sha256": hashlib.sha256(data).hexdigest()}


def release(folder, name, serial, files, engine_platform="linux.x86_64"):
    """A small fake release: `files` maps pack name to (version, bytes); writes the files and the manifest, compresses."""
    packs = []
    for pack, (version, data) in files.items():
        if packer.is_engine(pack):
            parts = [write(folder, f, d) for f, d in data]
            packs.append(dict(parts[0], name=pack, version=version, parts=parts))
        else:
            packs.append(dict(write(folder, f"packs/{pack}.pck", data), name=pack, version=version))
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


class FakeReleases:
    """A base release r1 of small files and a signing key (also tests/test_release_publish.py's)."""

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
        self.assertTrue(sign.verify(os.path.join(out, "manifest.json"), self.pem))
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

    def test_a_missing_chunk_and_the_budget_are_refused_and_a_big_delta_said(self):
        folder, manifest = self.new({"world": ("world-2", b"W" * 3000)})
        chunk = load(manifest)["packs"][2]["chunks"][0]["file"]
        os.rename(os.path.join(folder, compress.FOLDER, chunk), os.path.join(self.tmp, "aside"))
        with self.assertRaisesRegex(delta.Refused, "missing"):
            self.make(folder, manifest)
        os.rename(os.path.join(self.tmp, "aside"), os.path.join(folder, compress.FOLDER, chunk))
        with self.assertRaisesRegex(delta.Refused, "budget"):
            self.make(folder, manifest, budget_gb=1e-9)
        said = []
        delta.make(self.base, manifest, os.path.join(folder, compress.FOLDER), os.path.join(self.tmp, "delta"),
                   key=self.key, pem=self.pem, share=0.01, say=said.append)
        self.assertTrue(any("worst case" in line for line in said))

    def test_merge_and_packer_see_chunk_name_clashes(self):
        entry = {"name": "a", "file": "a.pck", "sha256": "1", "chunks": [{"file": "x.zst.0", "sha256": "s1"}]}
        other = {"name": "b", "file": "b.pck", "sha256": "2", "chunks": [{"file": "x.zst.0", "sha256": "s2"}]}
        self.assertEqual(packer.flat_clashes([entry, other]), ["x.zst.0"])
        self.assertIn("chunks", merge.SAME)


if __name__ == "__main__":
    unittest.main()
