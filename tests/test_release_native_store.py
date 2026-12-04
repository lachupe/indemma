"""The store of release native libraries (tools/release/native_store.py, FEAT.425): a key changes with each input that
decides the bytes and refuses uncommitted sources; a packed folder comes back whole, its tarball byte-identical; a
tarball whose bytes or key do not match is refused; the checks refuse a DLL with a COFF build time (FIX.802). macOS
(FEAT.426): the builder folder's key and tarball (links kept, nothing outside the folder), and the Mach-O checks read in
Python (both halves, system libraries only, the entry symbol alone exported, signed, no build folder in the bytes).

    python3 -m unittest tests.test_release_native_store
"""
# guards: tools/release/native_store.py tools/release/native.sh tools/release/macos/builder.sh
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

    def test_scratch_is_made_when_missing(self):
        missing = os.path.join(self.tmp.name, "not", "yet")
        with mock.patch.dict(os.environ, {"SCRATCH": missing}):
            self.assertTrue(os.path.isdir(ns.scratch_dir()))

    def test_asset_name_names_platform_and_key(self):
        self.assertEqual(ns.asset_name("linux", "ab" * 32), "native-linux-abababababababab.tar.gz")


def uleb2(value):
    """A ULEB128 always two bytes long (a continuation byte is allowed by the format), so offsets are known up front."""
    return bytes([0x80 | (value & 0x7F), value >> 7])


def export_trie(names):
    """A root with one terminal child per name (the shape dyld's parser reads)."""
    edges = [n.encode() + b"\0" for n in names]
    root_size = 1 + 1 + sum(len(e) + 2 for e in edges)
    child = bytes([2, 0, 0, 0])  # terminal size 2 (flags 0, address 0), then no children
    root = bytes([0, len(names)]) + b"".join(e + uleb2(root_size + i * len(child)) for i, e in enumerate(edges))
    return root + child * len(names)


def macho_slice(cpu, dylibs=("/usr/lib/libc++.1.dylib", "/usr/lib/libSystem.B.dylib"), exports=("_band_body_init",),
                signed=True, rpaths=(), tail=b""):
    """A thin 64-bit Mach-O dylib: load commands for the dylibs, rpaths, an exports trie and a code signature."""
    commands = []
    for path in dylibs:
        name = path.encode() + b"\0"
        name += b"\0" * (-len(name) % 8)
        commands.append((ns.LC_LOAD_DYLIB, (24).to_bytes(4, "little") + bytes(12) + name))
    for path in rpaths:
        name = path.encode() + b"\0"
        name += b"\0" * (-len(name) % 8)
        commands.append((ns.LC_RPATH, (12).to_bytes(4, "little") + name))
    header_size = 32
    trie = export_trie(exports)
    sizes = sum(8 + len(body) for _, body in commands) + 16 + (16 if signed else 0)
    trie_at = header_size + sizes
    commands.append((ns.LC_DYLD_EXPORTS_TRIE, trie_at.to_bytes(4, "little") + len(trie).to_bytes(4, "little")))
    if signed:
        commands.append((ns.LC_CODE_SIGNATURE, (trie_at + len(trie)).to_bytes(4, "little") + (16).to_bytes(4, "little")))
    body = b"".join(cmd.to_bytes(4, "little") + (8 + len(b)).to_bytes(4, "little") + b for cmd, b in commands)
    header = (0xFEEDFACF).to_bytes(4, "little") + cpu.to_bytes(4, "little") + bytes(4) + (6).to_bytes(4, "little") \
        + len(commands).to_bytes(4, "little") + len(body).to_bytes(4, "little") + bytes(8)
    return header + body + trie + bytes(16 if signed else 0) + tail


def fat(*slices):
    data = bytearray((0xCAFEBABE).to_bytes(4, "big") + len(slices).to_bytes(4, "big"))
    offset = 4096
    table, blobs = b"", b""
    for cpu, blob in slices:
        table += cpu.to_bytes(4, "big") + bytes(4) + offset.to_bytes(4, "big") + len(blob).to_bytes(4, "big") \
            + (12).to_bytes(4, "big")
        blobs += blob + bytes(-len(blob) % 4096)
        offset += len(blob) + (-len(blob) % 4096)
    data += table
    data += bytes(4096 - len(data))
    return bytes(data) + blobs


ARM64, X86_64 = 0x0100000C, 0x01000007


class MacOS(unittest.TestCase):
    def test_a_good_universal_library_passes(self):
        data = fat((ARM64, macho_slice(ARM64)), (X86_64, macho_slice(X86_64)))
        self.assertEqual(ns.check_macos("libband_body.dylib", "band_body_init", data), [])
        self.assertEqual(sorted(ns.macho_slices(data)), ["arm64", "x86_64"])

    def test_each_fault_is_named(self):
        cases = {
            "architectures": fat((ARM64, macho_slice(ARM64))),
            "loads": fat((ARM64, macho_slice(ARM64, dylibs=("/opt/homebrew/lib/QtCore.framework/QtCore",))),
                         (X86_64, macho_slice(X86_64))),
            "exports 2 names": fat((ARM64, macho_slice(ARM64, exports=("_band_body_init", "__ZN7QString4dataEv"))),
                                   (X86_64, macho_slice(X86_64))),
            "not signed": fat((ARM64, macho_slice(ARM64)), (X86_64, macho_slice(X86_64, signed=False))),
            "rpath": fat((ARM64, macho_slice(ARM64, rpaths=("@loader_path",))), (X86_64, macho_slice(X86_64))),
            "build folder": fat((ARM64, macho_slice(ARM64, tail=b"/" + b"Users/runner/work/x.cpp")),
                                (X86_64, macho_slice(X86_64))),
        }
        for fault, data in cases.items():
            problems = ns.check_macos("libband_body.dylib", "band_body_init", data)
            self.assertTrue(any(fault in p for p in problems), (fault, problems))
        self.assertTrue(ns.check_macos("x.dylib", "e", b"\x7fELF" + bytes(60)))

    def test_builder_key(self):
        """The macOS key needs no docker and no Mac (the test machine fetches on Linux); builder.sh's bytes change it."""
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        root, libs = os.path.join(tmp.name, "game"), os.path.join(tmp.name, "libs")
        os.makedirs(root)
        os.makedirs(libs)
        make_repo(root, {"native/band_body/a.cpp": "int a;", ns.MACOS_BUILDER: "echo 1"})
        make_repo(libs, {"mumecore/src/core/MumeCore.h": "//"})
        with mock.patch.object(ns, "ROOT", root):
            parts = ns.key_parts("macos", libs, root)
            self.assertTrue(parts["builder"].startswith("qt-macos:"))
            with open(os.path.join(root, ns.MACOS_BUILDER), "w") as f:
                f.write("echo 2")
            self.assertNotEqual(parts["builder"], ns.builder_digest("macos"))
        self.assertEqual(ns.qt_asset_name("cd" * 32), "qt-macos-cdcdcdcdcdcdcdcd.tar.gz")

    def test_builder_tree_round_trip(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        tree = os.path.join(tmp.name, "builder")
        os.makedirs(os.path.join(tree, "qt", "lib"))
        with open(os.path.join(tree, "qt", "lib", "libQt6Core.a"), "wb") as f:
            f.write(b"archive")
        with open(os.path.join(tree, "qt", "moc"), "w") as f:
            f.write("#!")
        os.chmod(os.path.join(tree, "qt", "moc"), 0o755)
        os.symlink("lib/libQt6Core.a", os.path.join(tree, "qt", "core.a"))
        parts = {"kind": "qt-macos", "qt": "q", "xcode": "x", "min": "m", "builder": "b"}
        a, b = (os.path.join(tmp.name, n) for n in ("a.tar.gz", "b.tar.gz"))
        ns.pack_tree(tree, a, parts)
        ns.pack_tree(tree, b, parts)
        self.assertEqual(ns.sha256_file(a), ns.sha256_file(b))
        out = os.path.join(tmp.name, "fetched")
        ns.unpack_tree(a, out, ns.key_of(parts))
        self.assertEqual(os.readlink(os.path.join(out, "qt", "core.a")), "lib/libQt6Core.a")
        self.assertTrue(os.access(os.path.join(out, "qt", "moc"), os.X_OK))
        self.assertEqual(ns.builder_key_in(out), ns.key_of(parts))
        with self.assertRaises(ValueError):
            ns.unpack_tree(a, os.path.join(tmp.name, "other"), "0" * 64)

    def test_builder_link_out_of_the_folder_is_refused(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        tree = os.path.join(tmp.name, "builder")
        os.makedirs(tree)
        os.symlink("../../etc/passwd", os.path.join(tree, "bad"))
        tarball = os.path.join(tmp.name, "a.tar.gz")
        parts = {"kind": "qt-macos"}
        ns.pack_tree(tree, tarball, parts)
        with self.assertRaises(ValueError):
            ns.unpack_tree(tarball, os.path.join(tmp.name, "out"), ns.key_of(parts))


if __name__ == "__main__":
    unittest.main()
