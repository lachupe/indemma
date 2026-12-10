"""The shipped props layer (data/overlays/props.json.gz) stands a landmark the words see through a way in the room beyond only
(FIX.465, tools/props_bake.py Baker.seen_beyond(); the registry row prop.room's check of what is drawn): no room's landmark of a kind
(LANDMARK_PLACES, one a room) placed on a side whose way leads to a room that stands the same kind of its own, not placed back
towards it. The layer is what MapProps draws, item by item."""
# reads: world
import os
import sys
import unittest

from bake import paths as store_paths

sys.path.insert(0, store_paths.HERE)
import props_bake as pb  # noqa: E402
from props_where import where_of  # noqa: E402

BACK = {'north': 'south', 'south': 'north', 'east': 'west', 'west': 'east'}


class SeenBeyondLayer(unittest.TestCase):
    def test_no_landmark_seen_through_a_way_stands_twice(self):
        try:
            path = store_paths.map_path()
        except Exception:  # no store on this machine
            self.skipTest('no map here')
        if not path or not os.path.exists(path):
            self.skipTest('no map here')
        layer = store_paths.read_json(pb.LAYER)
        kinds = store_paths.read_json(pb.RULES)['kinds']
        mm = pb.rr.load(path)
        keys, _ = pb.rr.by_key(mm)

        def landmarks(key):
            out = {}
            for item in (layer['rooms'].get(key) or {}).get('baked_props', []):
                kind = pb.kind_of(item['prop'])
                spec = kinds.get(kind, {})
                if spec.get('place') in pb.LANDMARK_PLACES and int(spec.get('max', 0)) == 1:
                    out.setdefault(kind, []).append(where_of(item.get('where', ''), False)[0])
            return out
        twice = []
        for i, key in keys.items():
            for kind, sides in landmarks(key).items():
                for side in sides:
                    if side not in BACK:
                        continue
                    for t in (mm[i].get('exs') or {}).get(pb.SIDE_EXIT[side], ()):
                        there = landmarks(keys.get(t, '')).get(kind, [])
                        if t != i and any(s != BACK[side] for s in there):
                            twice.append('%s %s: a %s %s, and %s stands its own' % (key, mm[i].get('name', ''), kind, side, keys.get(t)))
        self.assertEqual(twice, [], 'landmarks seen through a way stand in both rooms (%d): %s' % (len(twice), twice[:12]))


if __name__ == '__main__':
    unittest.main()
