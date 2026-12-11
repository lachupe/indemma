"""The props layer is fresh (FEAT.126 stage 3): the digest of its inputs in data/overlays/props.json.gz's header matches the
tree (the readings, the registry, the word rules' inputs, the regions, the hand layers and, where there is one, the map).
Fails the way found.json's stale refusal does: a change to an input without the bake run again is caught here, not
by a room that lost a prop. The fix is `tools/props_bake.sh`."""
# reads: world
import gzip
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, ROOT)  # the project, for the package bake
import props_bake as pb  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402

STALE = 'props layer stale: run tools/props_bake.sh'


class PropsLayerFresh(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with gzip.open(pb.LAYER, 'rt', encoding='utf-8') as handle:
            cls.header = json.load(handle)['inputs']

    def test_every_input_file_matches(self):
        # The map is not in the fast tier's inputs (no store): its entry is compared below, where the store has it.
        now = pb.inputs_digest(None)['files']
        held = {name: sha for name, sha in self.header['files'].items() if not name.startswith('map:')}
        changed = sorted(name for name in held if now.get(name) != held[name])
        added = sorted(name for name in now if name not in held)
        self.assertEqual((changed, added), ([], []), '%s (changed %s, new %s)' % (STALE, changed, added))

    def test_digest_with_the_map(self):
        try:
            path = store_paths.map_path()
        except Exception:  # no store on this machine
            self.skipTest('no map here')
        if not path or not os.path.exists(path):
            self.skipTest('no map here')
        self.assertEqual(pb.inputs_digest(path)['digest'], self.header['digest'], STALE + ' (the map or an input changed)')


if __name__ == '__main__':
    unittest.main()
