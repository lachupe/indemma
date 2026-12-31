"""tools/land_features.py: the feature catalogue's land features for the planes-and-faces stage.

Synthetic catalogues pin build()'s rules (docs/tasks/archive/height-field/features.md "How the bake would use it", the coordinator's
answer of 2026-10-20): sure entries, candidates only for unread rooms, never doubted; side_facts.py owns every side it has a fact
on (nothing drawn twice); the walk wins on a walked side but for a stated drop toward the room below (at most a storey); cliffs,
drops, a cleft's and a pass's rims are walls (hook A), trenches, ledges and diagonal corners shapes (hook B). A synthetic 3 x 3
cell tile pins tile_targets()'s strip rules: never on a stand area or a walk, the clearance cone, a groove on a shared side, a
ledge's shelf at the floor against the higher side, measure(). The real catalogue is checked on the rooms the brief named (120625
South Downs, 8285 the hand cliff, 503 Deep Crevice) when the map is on this machine.

    python3 -m unittest tests/test_land_features.py
"""
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, ROOT)  # the project, for the package bake
from bake.planes import land_features as lf  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402  (the default map, S1)

MAP = store_paths.map_path()
FEATURES = os.path.join(ROOT, 'data', 'world', 'features.json.gz')


def room(exs, desc='A room.'):
    return {'name': 'Room', 'terrain': 'HILLS', 'exs': exs, 'xf': {k: set() for k in exs}, 'desc': desc}


def entry(kind, side, trust='sure', source='reading', **kw):
    e = {'kind': kind, 'layer': 'land', 'side': side, 'trust': trust, 'source': source, 'basis': 'stated', 'confidence': 0.8,
         'quote': kw.pop('quote', 'a quote'), 'seed': 1, 'size_why': 'test'}
    e.update(kw)
    return e


class Synthetic(unittest.TestCase):
    def build(self, rooms, read=(), use_candidates=True, side_facts=None, slopes=None):
        """rooms: {id: (exits, [entries], desc)}"""
        cat = {'schema': 1, 'counts': {}, 'rooms': {'k%d' % i: {'id': i, 'name': 'R%d' % i, 'features': es}
                                                    for i, (_x, es, _d) in rooms.items()}}
        with tempfile.NamedTemporaryFile('wt', suffix='.json', delete=False) as fh:
            json.dump(cat, fh)
        try:
            mm = {i: room(x, d) for i, (x, _e, d) in rooms.items()}
            return lf.build('unused.xml', fh.name, side_facts, mm=mm, read=set(read), use_candidates=use_candidates, canyons=set(), slopes=slopes)
        finally:
            os.unlink(fh.name)

    def test_trust(self):
        out = self.build({1: ({'n': [2]}, [entry('cliff', 'east', way='up', size={'h': 9.6})], ''),
                          2: ({'s': [1]}, [entry('cliff', 'east', trust='candidate', way='up')], ''),
                          3: ({'s': [1]}, [entry('cliff', 'east', trust='candidate', way='up')], ''),
                          4: ({'s': [1]}, [entry('cliff', 'east', trust='doubted', way='up')], '')}, read={3})
        w = out['walls']
        self.assertEqual(w['1']['e']['height'], 9.6)
        self.assertIn('2', w)                                  # a candidate of an unread room is used, and listed
        self.assertNotIn('3', w)                               # ... of a read room not
        self.assertNotIn('4', w)                               # doubted never
        self.assertEqual([c['room'] for c in out['report']['candidates']], [2])
        out = self.build({2: ({'s': [1]}, [entry('cliff', 'east', trust='candidate', way='up')], '')}, use_candidates=False)
        self.assertEqual(out['walls'], {})

    def test_side_facts_own_their_sides(self):
        es = [entry('cliff', 'east', way='up'), entry('drop', 'west'), entry('cleft', 'north', size={'d': 6.0, 'w': 4.0})]
        out = self.build({1: ({'s': [2]}, es, '')}, side_facts={'1': {'e': {'way': 'up'}, 'n': {'way': 'down'}}})
        self.assertEqual(sorted(out['walls']['1']), ['w'])      # side_facts.py has e and n: not drawn twice
        # the west side is beside the walked south: its order in SIDE_FACTS (marked walked, no stage strip), its strip a shape here
        self.assertTrue(out['walls']['1']['w']['order_only'] and out['walls']['1']['w']['walked'])
        self.assertEqual([(x['shape'], x['side']) for x in out['shapes']['1']], [('wall', 'w')])
        out = self.build({1: ({'d': [2]}, [entry('cliff', 'east', way='up')], '')})
        self.assertNotIn('order_only', out['walls']['1']['e'])  # no walk beside it: the stage's own fact and strip
        self.assertNotIn('1', out['shapes'])
        sides = {'1': {'e': {'way': 'up', 'height': 6.0}}}
        self.assertEqual(lf.merge_walls(sides, {'1': {'e': {'way': 'down'}, 'w': {'way': 'up'}}}), 1)
        self.assertEqual(sides['1']['e']['way'], 'up')

    def test_a_hand_slope_owns_its_side(self):
        features = [entry('cliff', 'east', way='up', size={'h': 9.6}), entry('cliff', 'north', way='up', size={'h': 9.6})]
        out = self.build({1: ({'d': [2]}, features, '')}, slopes={'1': {'e': 'made'}})
        self.assertEqual(sorted(out['walls']['1']), ['n'])

    def test_walk_wins(self):
        out = self.build({1: ({'w': [2]}, [entry('cliff', 'west', way='up', quote='a peak looms')], 'A peak looms west.'),
                          3: ({'s': [4]}, [entry('drop', 'south', size={'d': 9.6}, quote='drops to the stream below')],
                              'The land drops to the stream below.'),
                          5: ({'e': [6]}, [entry('cleft', 'east'), entry('ledge', 'east')], '')})
        w, sh = out['walls'], out['shapes']
        self.assertNotIn('1', w)                               # a wall up on a walked side: never across the walk (K7) ...
        self.assertEqual([(x['shape'], x['side'], x['bridge']) for x in sh['1']], [('flank', 'w', True)])   # ... its two flanks
        self.assertTrue(w['3']['s']['walked'])                 # a stated drop toward the room below: an order, at most a storey
        self.assertLessEqual(w['3']['s']['height'], 4.6)
        # a cleft on a walked side: a trench either side of the walk, the path on a natural bridge (FEAT.91 package 9); no ledge
        self.assertEqual([(x['shape'], x['side'], x['bridge']) for x in sh['5']], [('trench', 'e', True)])

    def test_a_climb_down_into_a_cleft_leaves_the_trench(self):
        es = [entry('cleft', 'west', source='sides', size={'d': 9.6}), entry('cliff', 'west', source='exit', way='down', size={'h': 4.0},
                                                                               quote='a gully to the west')]
        out = self.build({1: ({'w': [2]}, es, 'The ground drops to a gully to the west, below.')})
        self.assertEqual([(x['shape'], x['height']) for x in out['shapes']['1']], [('trench', 9.6)])
        self.assertNotIn('1', out['walls'])

    def test_no_way_and_here(self):
        out = self.build({1: ({'n': [2]}, [entry('cliff', 'east'), entry('cliff', 'here', way='down', source='exit')], '')})
        self.assertEqual((out['walls'], out['shapes']), ({}, {}))
        self.assertEqual(out['report']['counts']['cliff with no way said (not used)'], 1)

    def test_kinds_to_walls_and_shapes(self):
        out = self.build({1: ({'n': [9], 's': [9]}, [entry('cleft', 'here', size={'d': 30.0, 'w': 4.8})], ''),
                          2: ({'e': [9]}, [entry('cleft', 'here', rims=['north', 'east'], size={'d': 6.0})], ''),
                          3: ({'n': [9], 'e': [9]}, [entry('cleft', 'here')], ''),
                          4: ({'n': [9]}, [entry('cleft', 'east', size={'d': 9.6, 'w': 40.0}, way='down')], ''),
                          5: ({'n': [9]}, [entry('cliff', 'northeast', way='up', size={'h': 9.0})], ''),
                          6: ({'e': [9], 'w': [9]}, [entry('pass', 'here', trust='candidate', source='zone', rims=['north', 'south'],
                                                           axis=['east'], size={'h': 16.0})], ''),
                          7: ({'n': [9]}, [entry('ledge', 'here', size={'h': 4.8})], '')})
        w, sh = out['walls'], out['shapes']
        self.assertEqual(sorted(w['1']), ['e', 'w'])            # the rims across the walked axis, walls up
        self.assertEqual(w['1']['e']['height'], lf.CLEFT_MOST)
        self.assertEqual(sorted(w['2']), ['n'])                 # a rim a walk crosses is no wall across it ...
        self.assertEqual([(x['shape'], x['side']) for x in sh['2']], [('flank', 'e'), ('wall', 'n')])   # ... but its flanks
        self.assertEqual(sorted(w['3']), ['s', 'w'])            # no rims named and no single walked axis: its closed sides
        self.assertTrue(w['1']['e']['cut_rim'] and w['3']['s']['cut_rim'])   # rims beside a walk, high enough: cut as faces
        self.assertNotIn('cut_rim', w['6']['n'])                # a candidate's (or a low) rim stays a strip
        self.assertEqual((sh['4'][0]['shape'], sh['4'][0]['width']), ('trench', lf.TRENCH_W[1]))
        self.assertEqual((sh['5'][0]['shape'], sh['5'][0]['corner']), ('corner', (1, 1)))
        self.assertEqual(w['6']['n']['height'], lf.PASS_MOST)
        self.assertEqual((sh['7'][0]['shape'], sh['7'][0]['side'], sh['7'][0]['walked']), ('ledge', None, ['n']))


class FitToBake(unittest.TestCase):
    def test_bridges_and_sides_against_a_walk(self):
        # room 1 a bridge deck; room 2 west of room 3, whose west side is walked: 2's east wall meets that walk; room 6, a
        # miniature a third of a cell against 3's west side, too; room 5 east of the deck, its west a climb (not walked)
        rooms = {'1': {'rect': (0.5, 0.5, 1.0, 1.0), 'exits': [('north', ['9'], [])]},
                 '2': {'rect': (0.5, 1.5, 1.0, 1.0), 'exits': []},
                 '3': {'rect': (1.5, 1.5, 1.0, 1.0), 'exits': [('west', ['4'], [])]},
                 '5': {'rect': (1.5, 0.5, 1.0, 1.0), 'exits': [('west', ['1'], ['CLIMB'])]},
                 '6': {'rect': (1.1, 2.1, 0.4, 0.3), 'exits': []}}
        out = {'walls': {'1': {'e': {'way': 'up'}}, '2': {'e': {'way': 'up'}, 'n': {'way': 'up'}}, '5': {'w': {'way': 'up'}},
                         '6': {'e': {'way': 'up'}}},
               'shapes': {'1': [{'shape': 'ledge', 'side': None}], '2': [{'shape': 'trench', 'side': 'e'}]}, 'report': {}}
        rooms['2']['rect'] = (0.9, 1.5, 0.6, 0.6)               # 2 and 6 share 3's west edge, below and above
        counts = lf.fit_to_bake(out, rooms=rooms, bridges={'1'})
        self.assertNotIn('1', out['walls'])                    # a bridge deck: nothing
        self.assertNotIn('1', out['shapes'])
        self.assertEqual(sorted(out['walls']['2']), ['n'])      # its east side meets 3's walked west side
        self.assertNotIn('2', out['shapes'])
        self.assertNotIn('6', out['walls'])                    # the miniature's east side meets it too
        self.assertEqual(sorted(out['walls']['5']), ['w'])      # the deck's east side toward 5 is no walk (a climb is not walked)
        self.assertEqual(counts['walls meeting another room\'s walked side (dropped)'], 2)


def tile(rooms_at, shared=None, walk=None, land=None):
    """A window of 3 x 3 cells (8 points each; cells x 0..2, y 0..2) with rooms {id: (cell x, cell y, floor)}, each a 4 x 4 point
    stand area in its cell's middle, and the ctx tile_targets() takes."""
    import numpy as np
    n = 24
    jj, ii = np.mgrid[0:n, 0:n]
    ex = -0.5 + (ii + 0.5) / 8.0
    ny = 2.5 - (jj + 0.5) / 8.0
    owner = np.full((n, n), -1)
    plates, rooms, planes, oid, pidx = [], {}, {}, {}, {}
    for k, (rid, (cx, cy, f)) in enumerate(sorted(rooms_at.items())):
        ci, cj = cx * 8 + 3.5, (2 - cy) * 8 + 3.5
        owner[int(cj - 1.5):int(cj + 2.5), int(ci - 1.5):int(ci + 2.5)] = k
        plates.append({'kind': 'floor', 'ci': ci, 'cj': cj, 'reach': 8.0, 'f': f, 'tilt': (0.0, 0.0), 'w': 8.0, 'h': 8.0})
        rooms[rid] = {'rect': (cx - 0.5, cy - 0.5, 1.0, 1.0), 'cx': float(cx), 'cy': float(cy)}
        planes[rid] = (f, 0.0, 0.0)
        oid[k], pidx[rid] = rid, k
    return {'reg_ids': sorted(rooms_at), 'rooms': rooms, 'planes': planes, 'ex': ex, 'ny': ny, 'owner': owner, 'oid': oid,
            'plates': plates, 'plate_index': pidx, 'kidx': list(range(len(plates))), 'win': (0, n, 0, n),
            'land': land if land is not None else np.full((n, n), 10.0), 'walk': walk if walk is not None else np.zeros((n, n), bool),
            'wet': np.zeros((n, n), bool), 'shared': shared or {}}


def shape(kind, **kw):
    s = {'land_feature': kind, 'trust': 'sure', 'quote': 'q', 'angle': 80.0}
    s.update(kw)
    return s


class Tile(unittest.TestCase):
    def test_corner(self):
        ctx = tile({'1': (1, 1, 10.0)})
        w, t, recs = lf.tile_targets({'1': [shape('cliff', shape='corner', corner=(1, 1), way='up', height=6.0)]}, ctx)
        self.assertGreater(w[3:6, 18:21].min(), 0)             # the land beyond the north-east corner is held
        self.assertGreater(t[4, 19], 14.0)                     # ... up by the cliff, about 6 units past the corner
        self.assertEqual(w[16:24, 0:8].max(), 0)               # nothing at the south-west corner
        self.assertEqual(w[ctx['owner'] >= 0].max(), 0)        # never on a stand area
        self.assertEqual(recs[0]['side'], 'corner +1+1')

    def test_wall_beside_a_walk_stops_at_its_corner(self):
        # a wall up on the north side, the room walked east: no target east of the cell's east edge (x = 1.5, points >= 16) near
        # the north side, while the free west end eases out past its corner
        sh = {'1': [shape('cleft', shape='wall', side='n', way='up', height=9.6, walked=['e'])]}
        w, t, recs = lf.tile_targets(sh, tile({'1': (1, 1, 10.0)}))
        self.assertNotIn('skipped', recs[0])
        self.assertEqual(w[0:8, 16:24].max(), 0)
        self.assertGreater(w[0:8, 5:8].max(), 0)
        self.assertGreater(t[3, 11], 15.0)                     # the wall stands over the north side's middle
        w2, _t, recs2 = lf.tile_targets(sh, tile({'1': (1, 1, 10.0), '2': (1, 2, 10.0)}, shared={'1': {'n'}}))
        self.assertTrue(recs2[0]['skipped'].startswith('a room shares the side'))
        sh = {'1': [shape('cliff', shape='corner', corner=(1, 1), way='up', height=6.0, walked=['e'])]}
        _w, _t, recs = lf.tile_targets(sh, tile({'1': (1, 1, 10.0)}))
        self.assertEqual(recs[0]['skipped'], 'beside a walked side')

    def test_bridged_trench_and_flanks(self):
        # a walk across the east side (rows 10..13, the tube): a bridged trench digs either side of it and keeps it and its shoulders;
        # a flank stands up either side of it, at full height
        import numpy as np
        walk = np.zeros((24, 24), bool)
        walk[10:14, 12:24] = True
        ctx = tile({'1': (1, 1, 10.0)}, walk=walk)
        sh = {'1': [shape('cleft', shape='trench', side='e', way='down', height=8.0, width=6.0, bridge=True, walked=['e'])]}
        w, t, recs = lf.tile_targets(sh, ctx)
        self.assertTrue(recs[0]['bridge'])
        self.assertEqual(w[10:14, 16:24].max(), 0)             # the tube kept: the natural bridge ...
        self.assertLess(w[9, 16:24].max(), lf.W_SHAPE)         # ... its shoulders coming in over a point and a half
        self.assertGreater(w[2:7, 16:24].max(), 0)             # the trench north of the bridge ...
        self.assertGreater(w[17:22, 16:24].max(), 0)           # ... and south of it
        beside = w[6:9, 16:24] > 0
        self.assertTrue(beside.any())
        self.assertLess(t[6:9, 16:24][beside].min(), 4.0)      # deep, just beside the bridge
        sh = {'1': [shape('cliff', shape='flank', side='e', way='up', height=9.6, bridge=True, walked=['e'])]}
        w, t, recs = lf.tile_targets(sh, ctx)
        self.assertEqual(w[10:14, :].max(), 0)
        flank = w[6:9, 13:19] > 0
        self.assertTrue(flank.any() and (w[15:18, 13:19] > 0).any())   # either side of the walk
        self.assertGreater(t[6:9, 13:19][flank].max(), 18.0)   # the flank at about full height over the floor (10)

    def test_trench_free_side_and_walk(self):
        import numpy as np
        sh = {'1': [shape('cleft', shape='trench', side='e', way='down', height=6.0, width=6.0)]}
        w, t, _r = lf.tile_targets(sh, tile({'1': (1, 1, 10.0)}))
        row = 11                                               # through the room's middle, eastward
        held = w[row, 16:24] > 0
        self.assertTrue(held.any())
        self.assertLess(t[row, 16:24][held].min(), 6.0)        # deep in the trench
        walk = np.zeros((24, 24), bool)
        walk[:, 16:24] = True
        w2, _t, _r = lf.tile_targets(sh, tile({'1': (1, 1, 10.0)}, walk=walk))
        self.assertEqual(w2[:, 16:24].max(), 0)                # never on a walk

    def test_groove_on_a_shared_side_and_cone(self):
        ctx = tile({'1': (1, 1, 10.0), '2': (2, 1, 10.0)}, shared={'1': {'e'}, '2': {'w'}})
        w, t, recs = lf.tile_targets({'1': [shape('cleft', shape='trench', side='e', way='down', height=9.6, width=4.8)]}, ctx)
        self.assertTrue(recs[0]['groove'])
        held = w > 0
        self.assertTrue(held[:, 14:18].any())                  # about the shared cell edge (x = 1.5, between points 15 and 16)
        self.assertEqual(w[ctx['owner'] >= 0].max(), 0)
        # the cone: a point from room 2's stand area (x points 18..21) the groove is at most 1.5 a unit under its floor
        if held[11, 17]:
            self.assertGreaterEqual(t[11, 17], 10.0 - lf.CONE * 2.0 * 1.5 - 1e-6)

    def test_ledge_higher_side_and_measure(self):
        import numpy as np
        land = np.full((24, 24), 10.0)
        land[0:8, :] = 18.0                                    # the land north stands higher
        ctx = tile({'1': (1, 1, 10.0)}, land=land)
        w, t, recs = lf.tile_targets({'1': [shape('ledge', shape='ledge', side=None, walked=['s'], way='up', height=6.0,
                                                   shelf=3.0)]}, ctx)
        self.assertEqual(recs[0]['side'], 'n')
        shelf = (w > 0) & (t == 10.0)
        self.assertTrue(shelf[6:9, 9:15].any())                # the shelf at the floor about the north cell edge
        surface = np.where(w > 0, t, land)
        self.assertEqual(lf.measure(recs, surface, lambda rec: 10.0), {'ledge': {'met': 1}})


@unittest.skipUnless(os.path.exists(MAP) and os.path.exists(FEATURES), 'no map or catalogue here')
class RealRooms(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from bake.side_plan import side_facts
        cls.have, _c = side_facts.facts_for_map(MAP)
        import land_features as cli
        cls.out = cli.catalogue(MAP, cls.have, FEATURES, canyons=set())   # the catalogue's own reading: no canyon body takes a cleft

    def test_120625_south_downs(self):
        # the cliff west and the chasm east are side_facts.py's sides: the catalogue leaves them alone (not drawn twice)
        self.assertEqual(sorted(self.have['120625']), ['e', 'w'])
        self.assertNotIn('120625', self.out['walls'])
        self.assertNotIn('120625', self.out['shapes'])

    def test_8285_hand_cliff_on_a_walk(self):
        # the hand's cliff west of the trail: the trail goes west (a walked exit), so the walk wins
        self.assertNotIn('8285', self.out['walls'])

    def test_503_deep_crevice(self):
        # the sides reading (A2) reads the crevice as a cleft: its wall up on the north rim; the south is walked (to 478), so no rim
        w = self.out['walls']['503']
        self.assertEqual(sorted(w), ['n'])
        self.assertEqual((w['n']['land_feature'], w['n']['way'], w['n']['trust']), ('cleft', 'up', 'sure'))

    def test_no_side_drawn_twice_and_counts(self):
        for rid, by in self.out['walls'].items():
            self.assertFalse(set(by) & set(self.have.get(rid, {})), rid)
        rep = self.out['report']
        self.assertGreater(rep['walls'], 500)
        self.assertEqual(rep['candidates_used'], len(rep['candidates']))
        self.assertEqual(set(rep['shapes']), {'corner', 'trench', 'ledge', 'wall', 'flank'})
        for rid, shapes in self.out['shapes'].items():           # every wall shape has its order-only fact in SIDE_FACTS
            for x in shapes:
                if x['shape'] == 'wall':
                    self.assertTrue(self.out['walls'][rid][x['side']]['order_only'], rid)


if __name__ == '__main__':
    unittest.main()
