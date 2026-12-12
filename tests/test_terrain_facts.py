"""Checks bake/facts/terrain_facts.py (the bake's knowledge layer, not the TerrainFacts class) on its made-up map and match:
no fact of the Pandora map (it seeds positions only), slope cues, peak and river words, the validation, MapElevation's records, determinism. Needs no map file; the real run is
`bake/facts/terrain_facts.py --area=noc --report`. Also: the tool never writes the hand file.

    python3 -m unittest discover -s tests -p 'test_*.py'
"""
# reads: world
import contextlib
import io
import json
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
from bake.facts import terrain_facts  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


class TerrainFacts(unittest.TestCase):
    def test_selftest(self):
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            failures = terrain_facts.selftest()
        self.assertEqual(failures, [], out.getvalue())
        self.assertIn("selftest: passed", out.getvalue())

    def test_kinds_and_sources_are_the_plans(self):
        self.assertEqual(terrain_facts.KINDS, ("rise", "peak", "valley", "river", "storey"))
        self.assertNotIn("hand", terrain_facts.SOURCES)
        self.assertNotIn("pandora", terrain_facts.SOURCES)

    def test_hand_file_is_never_a_tool_output(self):
        with open(os.path.join(ROOT, "data/world/terrain_facts_hand.json"), encoding="utf-8") as handle:
            hand = json.load(handle)
        self.assertEqual(hand["schema"], 1)
        self.assertEqual(sorted(k for k in hand if k != "about"), ["facts", "height", "height_evidence", "schema", "veto"])  # height_evidence: the L1 pins (MAPEDIT.53) record their evidence beside the heights
        source = open(os.path.join(ROOT, "bake/facts/terrain_facts.py"), encoding="utf-8").read()
        # the only write in the tool goes to args.out; the hand path is opened for reading only
        self.assertNotIn("open(a.hand, 'w'", source)
        self.assertNotIn('open(a.hand, "w"', source)

    def test_the_elevation_run_reads_the_map_alone_wherever_it_is_run(self):
        from unittest import mock
        seen = {}

        def run(command, **kwargs):
            seen["command"] = list(command)
            seen["empty"] = [os.listdir(word.partition("=")[2]) for word in command if word.startswith("MUME_WORLD_FINE=")]
            return mock.Mock(returncode=1, stdout="", stderr="")
        with mock.patch.object(terrain_facts.subprocess, "run", run), contextlib.redirect_stderr(io.StringIO()):
            terrain_facts.run_elevation("/m.xml", [1], "a")
        self.assertIn("INDEMMA_HEIGHTS=off", seen["command"])
        self.assertEqual(seen["empty"], [[]])
        with open(os.path.join(terrain_facts.ROOT, "tools", "terrain_facts.gd"), encoding="utf-8") as handle:
            script = handle.read()
        self.assertIn("BakeLoad.load(map_path, false, false, \"\", true)", script)
        self.assertIn("BakeFolder.story_on() or FileAccess.file_exists(BakeFolder.world_path()) or BakeFolder.trial().is_empty()", script)


if __name__ == "__main__":
    unittest.main()
