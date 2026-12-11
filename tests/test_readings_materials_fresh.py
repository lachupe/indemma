"""The readings' materials layer is fresh (FIX.738): the digest of its inputs in data/overlays/readings_materials.json's header
(`inputs`: the readings, the map, tools/readings_materials.py and its words, the regions and the places) matches the tree. A change
to an input without the tool run again is caught here; on 2026-11-30 848 rooms had drifted unseen. The fix is
`python3 tools/readings_materials.py` (and review its diff: never edit the file by hand)."""
# reads: world
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, ROOT)
import readings_materials as rm  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402

STALE = 'readings materials stale: run python3 tools/readings_materials.py and review the diff'


class ReadingsMaterialsFresh(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with open(rm.LAYER, encoding='utf-8') as handle:
            cls.header = json.load(handle).get('inputs') or {}

    def test_every_input_file_matches(self):
        # The map is compared below, where the store has it; the readings are a world pack's, absent without the store.
        if not os.path.isdir(os.path.join(ROOT, 'data', 'world', 'readings')):
            self.skipTest('no world pack here')
        now = rm.inputs_digest(None)['files']
        held = {name: sha for name, sha in self.header.get('files', {}).items() if not name.startswith('map:')}
        changed = sorted(name for name in held if now.get(name) != held[name])
        added = sorted(name for name in now if name not in held)
        self.assertEqual((changed, added), ([], []), '%s (changed %s, new %s)' % (STALE, changed, added))

    def test_digest_with_the_map(self):
        try:
            path = store_paths.map_path()
        except Exception:  # no store on this machine
            self.skipTest('no map here')
        if not path or not os.path.exists(path) or not os.path.isdir(os.path.join(ROOT, 'data', 'world', 'readings')):
            self.skipTest('no map here')
        self.assertEqual(rm.inputs_digest(path)['digest'], self.header.get('digest'), STALE + ' (the map or an input changed)')


if __name__ == '__main__':
    unittest.main()
