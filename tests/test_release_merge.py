"""FEAT.424 slice 3: tools/release/merge.py makes the base release's one manifest from the platforms' manifests: each
engine as engine-<platform>, every other pack once and the same in every input, no flat file name shared by files with
different bytes. packer.py names its engine engine-<platform> and refuses flat clashes too.

    python3 -m unittest tests.test_release_merge        (or tests/run_all.sh python_unittests)
"""
# guards: tools/release/merge.py, tools/release/packer.py
import os
import sys
import unittest

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, os.path.join(ROOT, "tools/release"))

import merge  # noqa: E402
import packer  # noqa: E402


def part(file, sha):
    return {"file": file, "bytes": 3, "sha256": sha}


def build(platform, exe, sha, engine_name=None, code_sha="c", serial=100):
    engine = {"name": engine_name or packer.engine_name(platform), "version": "engine-1", "file": exe, "bytes": 3,
              "sha256": sha, "parts": [part(exe, sha), part("override.cfg", "o")]}
    code = {"name": "code", "version": "code-1", "file": "indemma.pck", "bytes": 3, "sha256": code_sha}
    return {"schema": 1, "release": "2026.12.01-1", "kind": "base", "serial": serial, "platform": platform,
            "packs": [engine, code]}


class MergeTest(unittest.TestCase):
    def test_engines_per_platform_and_packs_once(self):
        merged = merge.merge([build("linux.x86_64", "indemma.x86_64", "l"),
                              build("windows.x86_64", "indemma.exe", "w", engine_name="engine")])
        self.assertEqual([p["name"] for p in merged["packs"]], ["engine-linux.x86_64", "engine-windows.x86_64", "code"])
        self.assertEqual(merged["platform"], "")

    def test_a_pack_that_differs_between_platforms_is_refused(self):
        with self.assertRaises(SystemExit):
            merge.merge([build("linux.x86_64", "indemma.x86_64", "l"),
                         build("windows.x86_64", "indemma.exe", "w", code_sha="other")])

    def test_one_flat_name_with_different_bytes_is_refused(self):
        windows = build("windows.x86_64", "indemma.exe", "w")
        windows["packs"][0]["parts"][1]["sha256"] = "another override"
        with self.assertRaises(SystemExit):
            merge.merge([build("linux.x86_64", "indemma.x86_64", "l"), windows])

    def test_the_serial_is_the_highest_input_and_signed_in(self):
        merged = merge.merge([build("linux.x86_64", "indemma.x86_64", "l", serial=100),
                              build("windows.x86_64", "indemma.exe", "w", serial=130)])
        self.assertEqual((merged["serial"], merged["kind"]), (130, "base"))
        self.assertEqual(merge.merge([build("linux.x86_64", "indemma.x86_64", "l")], serial=7)["serial"], 7)

    def test_manifests_without_a_serial_need_one_given(self):
        old = build("linux.x86_64", "indemma.x86_64", "l")
        del old["serial"]
        with self.assertRaises(SystemExit):
            merge.merge([old])
        self.assertEqual(merge.merge([old], serial=5)["serial"], 5)

    def test_the_packer_names_clashes(self):
        entries = [{"file": "packs/x.pck", "sha256": "1"}, {"file": "x.pck", "sha256": "2"},
                   {"file": "y.pck", "sha256": "3"}, {"file": "packs/y.pck", "sha256": "3"}]
        self.assertEqual(packer.flat_clashes(entries), ["x.pck"])
        self.assertEqual(packer.engine_name("linux.x86_64"), "engine-linux.x86_64")
        self.assertTrue(packer.is_engine("engine-linux.x86_64") and packer.is_engine("engine"))


if __name__ == "__main__":
    unittest.main()
