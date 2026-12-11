"""The readings' light layer is fresh (FIX.755): the digest of its inputs in data/overlays/readings_light.json's header (`inputs`: the
readings, the map, tools/readings_light.py, bake/inputs/room_reading.py and the regions, whose palettes its tints nudge) matches the tree. On
2026-12-01 126 rooms' tints were darker than their region, made against older region colours. The fix is `python3 tools/readings_light.py`
(and review its diff: never edit the file by hand). The same guard as tests/test_readings_materials_fresh.py (FIX.738)."""
# reads: world
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, ROOT)
import readings_light as rm  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402

STALE = 'readings light stale: run python3 tools/readings_light.py and review the diff'


class ReadingsLightFresh(unittest.TestCase):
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
