"""tools/discover.py: normalising, counting, batching, the cost stop, merging a fake answer. No model call is made."""
import argparse
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import discover as d  # noqa: E402


def row(key, name, props=(), features=()):
    return {'key': key, 'name': name, 'props': [{'kind': k, 'what': w} for k, w in props], 'features': list(features)}


def fake_readings(folder):
    import gzip
    areas = {
        'bree': [row('a1', 'Gate', [('tree', 'The tall oaks'), ('barrel', 'A barrel.')],
                     [['vegetation', 'trees', 'oak trees', 'stated'], ['senses', 'mood', 'quiet', 'guess']]),
                 row('a2', 'Lane', [('tree', 'tall oak')], [['life', 'animals', ['crows', 'a crow'], 'stated']])],
        'shire': [row('b1', 'Hill', [('barrel', 'barrels')])],
    }
    for area, rows in areas.items():
        with gzip.open(os.path.join(folder, area + '.jsonl.gz'), 'wt', encoding='utf-8') as handle:
            for r in rows:
                handle.write(json.dumps(r) + '\n')


class DiscoverTest(unittest.TestCase):
    def test_normalise(self):
        self.assertEqual(d.normalise('The Red Brick Houses.'), 'red brick house')
        self.assertEqual(d.normalise('long-handled boxes'), 'long handled box')
        self.assertEqual(d.normalise('berries, grass'), 'berry gras'.replace('gras', 'grass'))
        self.assertEqual(d.normalise('stairs'), 'stair')
        self.assertEqual(d.kind_name('Stone Circles'), 'stone_circle')

    def test_counting_and_determinism(self):
        with tempfile.TemporaryDirectory() as tmp, mock.patch.object(d, 'ENUM_MAX', 0):
            fake_readings(tmp)
            c1 = d.collect(tmp)
            c2 = d.collect(tmp)
            self.assertEqual(json.dumps(c1), json.dumps(c2))
            s = c1['strings']
            self.assertEqual(s['barrel']['count'], 2)
            self.assertEqual(s['barrel']['areas'], {'bree': 1, 'shire': 1})
            self.assertEqual(s['tall oak']['count'], 2)
            self.assertEqual(s['crow']['count'], 2)
            self.assertEqual(s['oak tree']['rooms'], ['a1'])
            self.assertEqual(c1['prop_kinds'], {'barrel': 2, 'tree': 2})
            self.assertEqual(list(s)[0:3], sorted(s, key=lambda k: (-s[k]['count'], k))[0:3])
            # mood is an adjective field, skipped even when free
            self.assertNotIn('quiet', s)

    def test_batching_to_200(self):
        collected = {'strings': {'s%04d' % i: {'count': 1} for i in range(450)}}
        sizes = [len(b) for b in d.batches_of(collected)]
        self.assertEqual(sizes, [200, 200, 50])

    def test_cost_stop(self):
        import claude_batch
        with tempfile.TemporaryDirectory() as tmp:
            collected = {'strings': {'s%04d' % i: {'count': 1, 'areas': {}, 'rooms': [], 'area_rooms': {}} for i in range(400)},
                         'prop_kinds': {'tree': 5}, 'names': {}}
            prompt = os.path.join(tmp, 'p.md')
            open(prompt, 'w').write('Sort.\nKNOWN KINDS:\n')
            run = os.path.join(tmp, 'run')
            d.build_run(run, collected, prompt)
            n, tin, tout, dollars = d.estimate_run(run)
            self.assertEqual(n, 2)
            self.assertLess(dollars, d.MAX_DOLLARS)
            old = d.MAX_DOLLARS
            sent = []
            claude_batch.cmd_submit, saved = (lambda a: sent.append(a) or 0), claude_batch.cmd_submit
            try:
                d.MAX_DOLLARS = 0.0
                self.assertEqual(d.cmd_submit(argparse.Namespace(run=run, yes=True)), 2)
                self.assertEqual(sent, [])
            finally:
                d.MAX_DOLLARS = old
                claude_batch.cmd_submit = saved

    def test_merge_fake_result(self):
        collected = {'strings': {
            'oak': {'count': 5, 'areas': {'bree': 5}, 'rooms': ['a1'], 'area_rooms': {'bree': ['a1']}},
            'barrel': {'count': 2, 'areas': {'bree': 1, 'shire': 1}, 'rooms': ['a1', 'b1'],
                       'area_rooms': {'bree': ['a1'], 'shire': ['b1']}},
            'cocoon': {'count': 1, 'areas': {'shire': 1}, 'rooms': ['b1'], 'area_rooms': {'shire': ['b1']}},
            'lost': {'count': 1, 'areas': {'shire': 1}, 'rooms': ['b1'], 'area_rooms': {'shire': ['b1']}}},
            'names': {'a1': 'Gate', 'b1': 'Hill'}}
        mapping = {'d001': ['oak', 'barrel', 'cocoon', 'lost']}
        answers = {'d001': '1\ttree\n2\tbarrel\n3: Cocoon\nnoise\n'}
        kinds = d.merge(collected, mapping, answers, ['tree', 'barrel'])
        self.assertEqual(list(kinds), ['tree', 'barrel', '_unassigned', 'cocoon'])   # by count, then name; tail kept
        self.assertEqual(kinds['cocoon']['count'], 1)
        self.assertFalse(kinds['cocoon']['in_client_or_seed'])
        self.assertEqual(kinds['barrel']['areas'], {'bree': 1, 'shire': 1})
        again = d.merge(collected, mapping, answers, ['tree', 'barrel'])
        self.assertEqual(json.dumps(d.public(kinds)), json.dumps(d.public(again)))
        texts = d.reports(kinds, collected['names'])
        self.assertEqual(sorted(texts), ['bree', 'shire'])
        self.assertIn('Gate', texts['bree'])


if __name__ == '__main__':
    unittest.main()
