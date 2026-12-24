"""FIX.1157: compiling land from an alternate map reads the sky from the found layer it is given, and only from that one."""
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.inputs import sky  # noqa: E402
from bake.surface import land_compile, land_world  # noqa: E402


def mmapper():
    return {1: {"server": "7", "terrain": "CITY", "name": "a", "area": "x", "z": 0, "exs": {}, "xf": {}, "x": 0, "y": 0, "desc": ""}}


def write_layer(folder, name, skies):
    path = os.path.join(folder, name)
    with open(path, "w", encoding="utf-8") as handle:
        json.dump({"facts": {"sky": skies}}, handle)
    return path


class FoundLayerSky(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.addCleanup(self.folder.cleanup)
        self.under = write_layer(self.folder.name, "under.json", {"mume:7": "underground"})
        self.roofed = write_layer(self.folder.name, "roofed.json", {"mume:7": "roofed"})
        patches = (mock.patch("bake.inputs.pandora_survey.load_mmapper", return_value=mmapper()),
                   mock.patch.object(land_world, "load_land", return_value={}))
        for patch in patches:
            patch.start()
            self.addCleanup(patch.stop)

    def sky_with(self, found_path, reads):
        real = sky.recorded
        def spy(path=sky.FOUND):
            reads.append(path)
            return real(path)
        with mock.patch.object(sky, "recorded", spy):
            return land_world.load("map.xml", readings_dir=self.folder.name, found_path=found_path)[1].sky

    def test_each_layer_gives_its_own_sky_and_reads_only_itself(self):
        for path, expected, other in ((self.under, "underground", self.roofed), (self.roofed, "roofed", self.under)):
            reads = []
            self.assertEqual(self.sky_with(path, reads), expected)
            self.assertEqual(reads, [path])
            self.assertNotIn(other, reads)

    def test_compile_into_passes_its_found_layer_to_the_load(self):
        seen = {}
        def load(map_path, found_path=None):
            seen["found"] = found_path
            raise StopIteration
        with mock.patch.object(land_world, "load", load), self.assertRaises(StopIteration):
            land_compile.compile_into("map.xml", self.folder.name, {}, self.roofed)
        self.assertEqual(seen["found"], self.roofed)

    def test_no_alternate_layer_reads_the_default(self):
        reads = []
        with mock.patch.object(sky, "recorded", lambda path=sky.FOUND: reads.append(path) or {}):
            land_world.load("map.xml", readings_dir=self.folder.name)
        self.assertEqual(reads, [sky.FOUND])


if __name__ == "__main__":
    unittest.main()
