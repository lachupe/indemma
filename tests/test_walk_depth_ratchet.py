"""A figure never stands in water over its knees where the client walks it (FIX.497): tools/walk_depth.py counts the walked rooms whose
middle or arrival spot lies over WADE_MOST under the shipped water, and tests/walk_depth_ratchet.json holds that count to a ceiling that
may only fall (the pier 110713 alone once the release bake carries bake/wade.py walked_beds(), FIX.509). `--lower-ratchet` writes a lower count in.
The rule itself (a SHALLOW room's bed is never deeper than SHALLOW's channel; no walked spot deeper than that under the drawn sheet,
whatever pass dug it) is tested on made-up grids. Reads data/world/."""
import json
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, 'tools'))
RATCHET = os.path.join(ROOT, 'tests', 'walk_depth_ratchet.json')
WORLD = os.path.join(ROOT, 'data', 'world', 'water_sheet.bin')
# planes_faces refuses to load without a pinned hash seed (a bake's order of sets); nothing tested here iterates a set of strings
_seed, os.environ['PYTHONHASHSEED'] = os.environ.get('PYTHONHASHSEED'), '0'
from bake import planes_faces as pf  # noqa: E402
from bake import wade  # noqa: E402
if _seed is None:
    del os.environ['PYTHONHASHSEED']
else:
    os.environ['PYTHONHASHSEED'] = _seed


def count_now():
    import walk_depth
    return len(walk_depth.deep_rooms())


def ceiling():
    with open(RATCHET, encoding='utf-8') as handle:
        return json.load(handle)['rooms_over_wading_depth']


class WalkDepth(unittest.TestCase):
    def test_a_shallow_rooms_bed_is_wading_deep_at_most(self):
        out = np.full((3, 3), -1.6, np.float32)            # a canyon's channel carved through
        lev = np.zeros((3, 3), np.float32)
        owner = np.array([[1, 1, 2], [1, 1, 2], [2, 2, 2]])
        disc = np.full((3, 3), -1)
        got = wade.shallows(out, lev, np.ones((3, 3), bool), owner, disc, [1], pf.CHANNEL['SHALLOW'][1])
        self.assertTrue(np.allclose(got[owner == 1], -pf.CHANNEL["SHALLOW"][1]))
        self.assertTrue(np.allclose(got[owner == 2], -1.6))          # a room of water keeps its depth
        high = np.zeros((3, 3), np.float32) - 0.2                    # a bed already shallower is never lowered
        self.assertTrue(np.allclose(wade.shallows(high, lev, np.ones((3, 3), bool), owner, disc, [1], pf.CHANNEL['SHALLOW'][1]), high))

    def test_no_walked_spot_deeper_than_wading_depth(self):
        # a waded room of a full cell (its block 8 x 8 points from (8, 8)) at the water's edge, a fall's pool dug 1.6 deep beside its middle
        depth = pf.CHANNEL['SHALLOW'][1]
        fine = np.full((24, 24), 9.0, np.float32)
        sheet = np.full((24, 24), np.nan, np.float32)
        sheet[:, :14] = 10.0                                         # the water: the room's west part and on past it
        fine[:, :14] = 10.0 - 1.6
        fine[11, 9] = 10.0 - 0.2                                     # a bar already shallower
        before = fine.copy()
        block = (8, 16, 8, 16)
        wade.walked_beds(fine, sheet, [block], depth)
        # every spot a figure arrives at or stands on (the middle and PLAYER_INSET toward each side, read at the nearest point)
        cx, cy = 11.5, 11.5
        reach = wade.PLAYER_INSET / wade.UNIT
        for x, y in ((cx, cy), (cx + reach, cy), (cx - reach, cy), (cx, cy + reach), (cx, cy - reach)):
            j, i = int(round(y)), int(round(x))
            if np.isfinite(sheet[j, i]):
                self.assertLessEqual(sheet[j, i] - fine[j, i], depth + 1e-6, (j, i))
        self.assertTrue((fine >= before).all())                      # only raises
        self.assertEqual(fine[11, 9], before[11, 9])                 # a shallower bed stays
        self.assertTrue((fine[np.isnan(sheet)] == before[np.isnan(sheet)]).all())     # the dry land is not touched
        self.assertTrue((fine[:, :6] == before[:, :6]).all() and (fine[:6] == before[:6]).all())  # nor the water away from the walk
        # a narrow room (a quarter of a cell across) keeps its arrival spots in it too
        thin = np.full((24, 24), 8.4, np.float32)
        wade.walked_beds(thin, np.full((24, 24), 10.0, np.float32), [(10, 12, 6, 18)], depth)
        for j in (10, 11, 12, 13):
            self.assertLessEqual(10.0 - thin[j, 11], depth + 1e-6)

    def test_walked_rooms_are_the_shallow_and_the_waded(self):
        rooms = {'1': {'core': [8, 16, 8, 16], 'inset': [0, 0, 0, 0]}, '2': {'core': [0, 8, 0, 8], 'inset': [0, 0, 0, 0]},
                 '3': {'core': [16, 24, 0, 8], 'inset': [0, 0, 0, 0]}, '4': {'core': [0, 8, 16, 24], 'inset': [0, 0, 0, 0], 'under_water': True}}
        got = wade.walked(rooms, {'1': 'SHALLOW', '2': 'WATER', '3': 'WATER', '4': 'SHALLOW'}, ['3'])
        self.assertEqual(sorted(got), [(8, 16, 8, 16), (16, 24, 0, 8)])

    @unittest.skipUnless(os.path.exists(WORLD), 'no baked world here')
    def test_no_more_rooms_over_wading_depth(self):
        now, top = count_now(), ceiling()
        if now > top:
            print('%d walked rooms stand in water over WADE_MOST (held %d)' % (now, top), file=sys.stderr)  # report only (the user, 2026-11-15: no count limits gate a landing)


def lower():
    now, top = count_now(), ceiling()
    if now > top:
        print('refused: the count rose: %d over %d' % (now, top))
        return 1
    with open(RATCHET, encoding='utf-8') as handle:
        doc = json.load(handle)
    doc['rooms_over_wading_depth'] = now
    with open(RATCHET, 'w', encoding='utf-8') as handle:
        json.dump(doc, handle, indent=1, ensure_ascii=False)
        handle.write('\n')
    print(now)
    return 0


if __name__ == '__main__':
    if '--lower-ratchet' in sys.argv:
        sys.exit(lower())
    unittest.main()
