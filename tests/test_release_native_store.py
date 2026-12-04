"""The store of release native libraries (tools/release/native_store.py, FEAT.425): a key changes with each input that
decides the bytes and refuses uncommitted sources; a packed folder comes back whole, its tarball byte-identical; a
tarball whose bytes or key do not match is refused; the checks refuse a DLL with a COFF build time (FIX.802).

    python3 -m unittest tests.test_release_native_store
"""
# guards: tools/release/native_store.py tools/release/native.sh
import os
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools", "release")]

import native_store as ns  # noqa: E402


def git(root, *args):
    subprocess.run(["git", "-C", root, *args], check=True, capture_output=True)


def make_repo(root, files):
    git(root, "init", "-q")
    git(root, "config", "user.email", "t@example.org")
    git(root, "config", "user.name", "t")
    for path, data in files.items():
        os.makedirs(os.path.dirname(os.path.join(root, path)), exist_ok=True)
        with open(os.path.join(root, path), "w") as f:
            f.write(data)
    git(root, "add", "-A")
    git(root, "commit", "-qm", "x")


def pe_dll(stamp):
    """A minimal PE header: e_lfanew at 0x3c, then PE\\0\\0, machine x86_64, the stamp."""
    data = bytearray(512)
    data[0:2] = b"MZ"
    data[0x3C:0x40] = (0x80).to_bytes(4, "little")
    data[0x80:0x84] = b"PE\0\0"
    data[0x84:0x86] = (0x8664).to_bytes(2, "little")
    data[0x88:0x8C] = stamp.to_bytes(4, "little")
    return bytes(data)


class Key(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = os.path.join(self.tmp.name, "game")
        self.libs = os.path.join(self.tmp.name, "libs")
        os.makedirs(self.root)
        os.makedirs(self.libs)
        make_repo(self.root, {"native/band_body/a.cpp": "int a;", "tools/release/native.sh": "echo"})
        make_repo(self.libs, {"mumecore/src/core/MumeCore.h": "//", "CMakeLists.txt": "#"})
        env = mock.patch.dict(os.environ, {"INDEMMA_BUILDER_DIGEST": "sha256:aa"})
        env.start()
        self.addCleanup(env.stop)
        self.addCleanup(self.tmp.cleanup)

    def key(self, platform="linux"):
        return ns.key_of(ns.key_parts(platform, self.libs, self.root))

    def test_each_input_changes_the_key(self):
        base = self.key()
        self.assertNotEqual(base, self.key("windows"))
        with mock.patch.dict(os.environ, {"INDEMMA_BUILDER_DIGEST": "sha256:bb"}):
            self.assertNotEqual(base, self.key())
        with open(os.path.join(self.root, "native/band_body/a.cpp"), "w") as f:
            f.write("int b;")
        git(self.root, "commit", "-qam", "y")
        changed = self.key()
        self.assertNotEqual(base, changed)
        with open(os.path.join(self.libs, "CMakeLists.txt"), "w") as f:
            f.write("##")
        git(self.libs, "commit", "-qam", "y")
        self.assertNotEqual(changed, self.key())

    def test_uncommitted_sources_are_not_keyable(self):
        with open(os.path.join(self.root, "native/band_body/new.cpp"), "w") as f:
            f.write("int c;")
        with self.assertRaises(ns.NotKeyable):
            self.key()

    def test_uncommitted_libs_are_not_keyable(self):
        with open(os.path.join(self.libs, "mumecore/src/core/MumeCore.h"), "w") as f:
            f.write("// changed")
        with self.assertRaises(ns.NotKeyable):
            self.key()


class PackAndCheck(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.dir = os.path.join(self.tmp.name, "out")
        os.makedirs(self.dir)
        for name in ns.shipped("windows"):
            with open(os.path.join(self.dir, name), "wb") as f:
                f.write(pe_dll(0) + name.encode())
        self.parts = {"platform": "windows", "builder": "sha256:aa", "libs_commit": "c" * 40, "sources": "s",
                      "flags": "-O2"}

    def test_round_trip_and_same_bytes(self):
        a, b = (os.path.join(self.tmp.name, n) for n in ("a.tar.gz", "b.tar.gz"))
        ns.pack("windows", self.dir, a, self.parts)
        ns.pack("windows", self.dir, b, self.parts)
        self.assertEqual(ns.sha256_file(a), ns.sha256_file(b))
        out = os.path.join(self.tmp.name, "fetched")
        ns.unpack(a, out, "windows", ns.key_of(self.parts))
        for name in ns.shipped("windows"):
            self.assertEqual(ns.sha256_file(os.path.join(out, name)), ns.sha256_file(os.path.join(self.dir, name)))

    def test_changed_tarball_or_other_key_is_refused(self):
        tarball = os.path.join(self.tmp.name, "a.tar.gz")
        ns.pack("windows", self.dir, tarball, self.parts)
        with self.assertRaises(ValueError):
            ns.unpack(tarball, os.path.join(self.tmp.name, "x"), "windows", "0" * 64)
        with open(tarball, "ab") as f:
            f.write(b"junk")
        with self.assertRaises(ValueError):
            ns.unpack(tarball, os.path.join(self.tmp.name, "y"), "windows", ns.key_of(self.parts))

    def test_coff_stamp(self):
        path = os.path.join(self.tmp.name, "t.dll")
        with open(path, "wb") as f:
            f.write(pe_dll(1733000000))
        self.assertEqual(ns.coff_stamp(path), 1733000000)
        with open(os.path.join(self.dir, "band_body.dll"), "wb") as f:
            f.write(pe_dll(5))
        with mock.patch.object(ns, "run", return_value=mock.Mock(stdout="")):
            problems = ns.check("windows", self.dir)
        self.assertTrue(any("band_body.dll: COFF TimeDateStamp 5" in p for p in problems), problems)

    def test_options_before_the_folder(self):
        """`check --platform=P DIR`, as native.sh calls it: Python 3.12's parse_args refused the folder (CI, 2026-12-04)."""
        with mock.patch.object(ns, "check", return_value=[]) as checked:
            self.assertEqual(ns.main(["check", "--platform=windows", "--libs-dir", self.tmp.name, self.dir]), 0)
        checked.assert_called_once_with("windows", self.dir)

    def test_asset_name_names_platform_and_key(self):
        self.assertEqual(ns.asset_name("linux", "ab" * 32), "native-linux-abababababababab.tar.gz")


if __name__ == "__main__":
    unittest.main()
