"""tools/side_kinds.py (FEAT.91 package 17): candidates, evidence and a coherent seeded pick for every closed outdoor side.

Rules, not map state: the candidate table's pairs (symmetric, every kind a known one), each evidence function on its
own, the order (hand > words > reading > the weighing evidence), a deterministic pick that never takes a removed kind,
runs (one kind along a border, split only where a kind is ruled out, a hand line one run), the hand layer's shape (the
fixture tests/fixtures/sides_hand_example.json on a small map), and on the map: every closed outdoor side exactly one
kind, both copies of an edge the same, and the table a stage of the bake (BAKE.12): made on the land of the folder it is given,
written there, never read from a committed file.
"""
# reads: world
import collections
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, ROOT)  # the project, for the package bake
from bake.planes import barrier_words as bw  # noqa: E402
from bake.inputs import readings_sides as rs  # noqa: E402
from bake.inputs import room_reading as rr  # noqa: E402
from bake.planes import side_kinds as sk  # noqa: E402

FIXTURE = os.path.join(ROOT, 'tests', 'fixtures', 'sides_hand_example.json')


class Candidates(unittest.TestCase):
    # (terrain, across, kinds that must be candidates, the leading one)
    CASES = [
        ('WATER', 'FIELD', {'bank', 'reeds', 'cliff', 'rock', 'shore'}, 'bank'),
        ('WATER', '', {'bank', 'reeds'}, 'bank'),
        ('CITY', 'WATER', {'wall'}, 'wall'),
        ('FIELD', 'ROAD', {'hedge', 'fence', 'wall', 'bank'}, 'hedge'),
        ('FOREST', 'FIELD', {'growth', 'thorns', 'bank'}, 'growth'),
        ('BRUSH', 'FIELD', {'thorns', 'growth', 'hedge'}, 'thorns'),
        ('HILLS', 'FIELD', {'bank', 'rock', 'cliff'}, 'bank'),
        ('MOUNTAINS', 'HILLS', {'mountain', 'cliff', 'rock'}, 'mountain'),
        ('MOUNTAINS', 'WATER', {'cliff', 'rock'}, 'cliff'),
        ('SHALLOW', 'FIELD', {'marsh', 'reeds'}, 'marsh'),
        ('SHALLOW', 'WATER', {'reeds', 'marsh'}, 'reeds'),
        ('FIELD', 'CAVERN', {'rock'}, 'rock'),
        ('FIELD', 'INDOORS', {'wall', 'fence'}, 'wall'),
    ]

    def test_pairs(self):
        for terrain, across, have, lead in self.CASES:
            got = sk.candidates(terrain, across)
            self.assertTrue(have <= set(got), (terrain, across, got))
            self.assertEqual(max(sorted(got), key=got.get), lead, (terrain, across))

    def test_symmetric_and_known_kinds(self):
        for a in sk.OUTDOOR:
            for b in list(sk.CLASS) + ['']:
                got = sk.candidates(a, b)
                self.assertTrue(set(got) <= set(sk.KINDS), (a, b))
                self.assertTrue(all(w > 0 for w in got.values()), (a, b))
                if b:
                    self.assertEqual(got, sk.candidates(b, a), (a, b))


class Evidence(unittest.TestCase):
    WATERSIDE = {'bank': 4, 'reeds': 2, 'shore': 1, 'rock': 1, 'cliff': 1}
    FIELD = {'hedge': 4, 'fence': 2, 'wall': 1, 'bank': 1}

    def test_hand_words_reading_decide(self):
        self.assertEqual(sk.ev_hand({'hand': ('line', 'fence')}, self.FIELD), ({'fence': 1}, 'hand line'))
        self.assertEqual(sk.ev_words({'words': [('fp:a', 'thorns')]}, self.FIELD), ({'thorns': 1}, 'words fp:a'))
        self.assertEqual(sk.ev_reading({'readings': [('fp:a', 'wood_edge')]}, self.FIELD)[0], {'growth': 1})
        self.assertIsNone(sk.ev_reading({'readings': [('fp:a', 'something coarse')]}, self.FIELD))

    def test_water(self):
        sea = sk.ev_water({'water': 'sea'}, self.WATERSIDE)[0]
        self.assertNotIn('reeds', sea)
        self.assertGreater(sea['shore'], self.WATERSIDE['shore'])
        rapids = sk.ev_water({'water': 'rapids'}, self.WATERSIDE)[0]
        self.assertGreater(rapids['rock'], rapids['reeds'] if 'reeds' in rapids else 0)
        self.assertNotIn('reeds', rapids)
        lake = sk.ev_water({'water': 'lake'}, self.WATERSIDE)[0]
        self.assertGreater(lake['shore'], self.WATERSIDE['shore'])
        self.assertIsNone(sk.ev_water({}, self.WATERSIDE))

    def test_drop(self):
        high = sk.ev_drop({'drop': 9.0}, self.WATERSIDE)[0]
        self.assertNotIn('reeds', high)
        self.assertEqual(max(high, key=high.get), 'cliff')
        low = sk.ev_drop({'drop': 0.2}, self.WATERSIDE)[0]
        self.assertNotIn('cliff', low)
        self.assertIsNone(sk.ev_drop({'drop': 1.5}, self.WATERSIDE))
        field = sk.ev_drop({'drop': 9.0}, self.FIELD)[0]
        self.assertNotIn('hedge', field)

    def test_settled_wild(self):
        near = sk.ev_settled({'civil': 5}, self.FIELD)[0]
        self.assertEqual(near['fence'], near['hedge'])
        self.assertGreater(near['wall'], self.FIELD['wall'])
        self.assertIsNone(sk.ev_settled({'civil': 1}, self.FIELD))
        self.assertIsNone(sk.ev_settled({'civil': 5, 'water': 'river'}, self.WATERSIDE))
        wild = sk.ev_wild({'wild': 4, 'civil': 0}, self.FIELD)[0]
        self.assertEqual(set(wild), {'bank'})
        self.assertIsNone(sk.ev_wild({'wild': 4, 'civil': 1}, self.FIELD))
        self.assertIsNone(sk.ev_wild({'wild': 4}, {'hedge': 1}), 'nothing would be left: not applied')

    def test_marsh_high(self):
        self.assertGreater(sk.ev_marsh({'marsh': 3}, self.WATERSIDE)[0]['reeds'], self.WATERSIDE['bank'])
        self.assertIsNone(sk.ev_marsh({'marsh': 1}, self.WATERSIDE))
        self.assertGreater(sk.ev_high({'high': 0.8}, self.WATERSIDE)[0]['rock'], 1)
        self.assertIsNone(sk.ev_high({'high': 0.8}, sk.candidates('MOUNTAINS', 'HILLS')))

    def test_order_and_chain(self):
        facts = {'terrain': 'FIELD', 'across': 'FIELD', 'hand': ('l', 'wall'), 'words': [('fp:a', 'thorns')],
                 'readings': [('fp:a', 'wood_edge')], 'civil': 9}
        self.assertEqual(sk.edge_candidates(facts)[:3], ({'wall': 1}, ['table open/open', 'hand l'], 'hand'))
        del facts['hand']
        self.assertEqual(sk.edge_candidates(facts)[0], {'thorns': 1})
        del facts['words']
        self.assertEqual(sk.edge_candidates(facts)[0], {'growth': 1})
        del facts['readings']
        cands, chain, _, applied = sk.edge_candidates(facts)
        self.assertEqual(chain, ['table open/open', 'settled 9'])
        self.assertEqual(applied, ['settled'])


class Pick(unittest.TestCase):
    def test_deterministic_and_weighted(self):
        cands = {'hedge': 4, 'fence': 2, 'wall': 1}
        self.assertEqual(sk.pick(cands, 'side_kind:fp:x:north'), sk.pick(cands, 'side_kind:fp:x:north'))
        got = collections.Counter(sk.pick(cands, 's%d' % n) for n in range(3000))
        self.assertEqual(set(got), set(cands))
        self.assertGreater(got['hedge'], got['fence'])
        self.assertGreater(got['fence'], got['wall'])

    def test_runs_keep_one_kind_and_split_where_ruled_out(self):
        line = [(x, 0, 0, 'n') for x in range(6)]
        cands = {e: {'bank': 1, 'cliff': 1} for e in line}
        for e in line[2:4]:
            cands[e] = {'bank': 1}                     # flat there: the cliff is ruled out
        (run,) = sk.runs(line, {e: 'same' for e in line})
        self.assertEqual(sorted(run), line)
        for n in range(40):
            got = sk.run_kinds(run, cands, lambda r, n=n: 'seed%d:%s' % (n, min(r)))
            self.assertTrue(all(got[e] in cands[e] for e in line))
            self.assertEqual(len({got[e] for e in line[:2]}), 1)
            self.assertEqual(len({got[e] for e in line[4:]}), 1)

    def test_runs_break_at_a_context_and_join_a_hand_line(self):
        line = [(x, 0, 0, 'n') for x in range(4)]
        sig = {e: x < 2 for x, e in enumerate(line)}
        self.assertEqual(len(sk.runs(line, sig)), 2)
        self.assertEqual(len(sk.runs(line, sig, [line])), 1)

    def test_a_t_junction_continues_straight_only(self):
        a, b, c = (0, 0, 0, 'n'), (1, 0, 0, 'n'), (0, 1, 0, 'e')      # c meets the corner (1, 1) of a and b
        pairs = {frozenset(p) for p in sk.border_pairs([a, b, c])}
        self.assertEqual(pairs, {frozenset((a, b))})


def small_map():
    """Three fields in a row, joined east-west, nothing round them."""
    mm = {}
    for n in (1, 2, 3):
        mm[n] = {'name': 'Field %d' % n, 'desc': '', 'terrain': 'FIELD', 'at': [n - 1, 0, 0], 'exs': {}, 'xf': {}}
    for a, b in ((1, 2), (2, 3)):
        mm[a]['exs']['e'], mm[b]['exs']['w'] = [b], [a]
    return mm, {n: 'fp:%d' % n for n in mm}


class HandLayer(unittest.TestCase):
    def test_fixture_line_decides_and_is_one_run(self):
        mm, keys = small_map()
        with open(FIXTURE, encoding='utf-8') as f:
            hand = json.load(f)['lines']
        rooms, report = sk.plan(mm, keys, {}, {}, hand=hand)
        for n in (1, 2, 3):
            entry = rooms['fp:%d' % n]['north']
            self.assertEqual(entry['kind'], 'wall')
            self.assertEqual(entry['reason'][-1], 'hand test-field-wall')
            self.assertEqual(entry['run'], 3)
        self.assertEqual(report['hand sides that are no closed outdoor side'], [])

    def test_a_hand_side_with_a_way_is_reported(self):
        mm, keys = small_map()
        _, report = sk.plan(mm, keys, {}, {}, hand={'x': {'kind': 'fence', 'sides': ['1 east']}})
        self.assertEqual(report['hand sides that are no closed outdoor side'], ['x: 1 east'])

    def test_add_line_and_line_between(self):
        mm, keys = small_map()
        sides = sk.line_between(sk.closed_edges(mm, keys), mm, '1 south', '3 south')
        self.assertEqual(sides, ['1 south', '2 south', '3 south'])
        with tempfile.TemporaryDirectory() as d:
            path = os.path.join(d, 'sides_hand.json')
            sk.add_line(path, 'south', 'hedge', sides, 'a test')
            self.assertEqual(sk.load_hand(path)['south']['sides'], sides)
            with self.assertRaises(ValueError):
                sk.add_line(path, 'bad', 'no such kind', sides, 'a test')

    def test_shipped_layer_shape(self):
        for name, line in sk.load_hand().items():
            self.assertIn(line['kind'], sk.KINDS, name)
            self.assertTrue(line['sides'] and line['evidence'] and line['origin'] == 'hand', name)


def _default_map():
    from bake import world_bake  # noqa: E402
    return world_bake.default_map()


MAP = _default_map()


@unittest.skipUnless(os.path.exists(MAP) and os.path.exists(os.path.join(sk.WORLD, 'height.bin')),
                     'no map or no pulled world')
class OnTheMap(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.mm, cls.keys, cls.built, cls.report = sk.build(MAP)

    def test_every_closed_outdoor_side_has_one_kind_and_a_reason(self):
        ways = rs.closed_ways(self.mm)
        for i, room in self.mm.items():
            if room.get('terrain') not in sk.OUTDOOR or not self.keys.get(i):
                continue
            sides = self.built.get(self.keys[i], {})
            closed = {rs.SIDE_NAME[d] for d in bw.LETTERS if (i, d) not in ways}
            self.assertEqual(set(sides), closed, i)
            for side, entry in sides.items():
                self.assertIn(entry['kind'], sk.KINDS, (i, side))
                self.assertIn(entry['kind'], entry['candidates'], (i, side))
                self.assertTrue(entry['reason'], (i, side))

    def test_both_copies_of_an_edge_agree(self):
        kind = collections.defaultdict(set)
        for i, room in self.mm.items():
            for side, entry in self.built.get(self.keys.get(i), {}).items():
                kind[sk.edge_of(*room['at'], rs.SIDES[side])].add(entry['kind'])
        self.assertEqual([e for e, k in kind.items() if len(k) > 1], [])


class TheBakesOwnStage(unittest.TestCase):
    """BAKE.12: the table is a stage of the bake on the land of the folder it is given; no committed table, no shipped land."""

    def test_no_tool_reads_a_committed_table(self):
        import re
        pattern = re.compile(r"""["']sides["'],\s*["']side_kinds\.json["']""")
        for base, _dirs, names in (w for top in ('tools', 'bake') for w in os.walk(os.path.join(ROOT, top))):
            for name in names:
                if name.endswith('.py'):
                    with open(os.path.join(base, name), encoding='utf-8') as f:
                        self.assertIsNone(pattern.search(f.read()), name + ' names data/sides/side_kinds.json')
        self.assertFalse(os.path.exists(os.path.join(ROOT, 'data', 'sides', 'side_kinds.json')))

    @unittest.skipUnless(os.path.exists(MAP) and os.path.exists(os.path.join(sk.WORLD, 'height.bin')), 'no map or no pulled world')
    def test_the_stage_writes_the_folders_table_of_the_folders_land(self):
        import shutil
        with tempfile.TemporaryDirectory() as world:
            for name in sk.LAND_FILES + ('height_fine.bin',):
                if os.path.exists(os.path.join(sk.WORLD, name)):
                    shutil.copy(os.path.join(sk.WORLD, name), os.path.join(world, name))
            sk.stage(world, MAP, say=lambda text: None)
            with open(os.path.join(world, sk.TABLE_NAME), encoding='utf-8') as f:
                table = json.load(f)
            self.assertEqual(table['land'], sk.land_key(world))
            _mm, _keys, rooms, _report = sk.build(MAP, world_dir=world)
            self.assertEqual(table['rooms'], json.loads(json.dumps(rooms)))
            before = open(os.path.join(world, sk.TABLE_NAME), 'rb').read()
            sk.stage(world, MAP, say=lambda text: None)
            self.assertEqual(open(os.path.join(world, sk.TABLE_NAME), 'rb').read(), before, 'the stage is deterministic')

    def test_the_table_records_the_land_it_measured(self):
        with tempfile.TemporaryDirectory() as world:
            self.assertIsNone(sk.land_key(world), 'no height.bin: no land measured')
            for name in sk.LAND_FILES:
                with open(os.path.join(world, name), 'wb') as f:
                    f.write(b'a')
            first = sk.land_key(world)
            with open(os.path.join(world, 'height.bin'), 'wb') as f:
                f.write(b'b')
            self.assertNotEqual(first, sk.land_key(world), 'a new land is a new key')
            data = json.loads(sk.dumps(sk.table({}, {'by kind': {}}, first)))
            self.assertEqual(data['land'], first)
            self.assertEqual(data['rooms'], {})


if __name__ == '__main__':
    unittest.main()
