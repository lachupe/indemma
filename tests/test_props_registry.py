"""The prop-kind registry (FEAT.126 stages 0-1, data/props/registry.json): every kind the readings can name has a decision.

Rules, not today's numbers: every kind a stored reading names (a prop's kind, a prop-naming feature row, an exit kind) has a
row; no row is `undecided`; every `draw` names client kinds of rules.json and a builder; every `alias` ends in a draw; every
reason-bearing decision gives its reason. UNDECIDED_ALLOWED was 498 at stage 0 and is gone: it is 0 by rule.
"""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, ROOT)
from bake.props import registry as pr  # noqa: E402
sys.path.insert(0, ROOT)
from bake.tools import count_bands  # noqa: E402


class RegistryTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.reg = pr.load()
        cls.client = pr.client_kinds()
        cls.wanted = pr.reading_kinds(pr.stored())

    def test_registry_rules(self):
        self.assertEqual(pr.problems(self.reg, self.client), [])

    def test_every_reading_kind_has_a_row(self):
        # a counting check (FEAT.358, data/count_bands.json registry_kinds): a new map's few new kinds warn, past the band it fails
        missing = sorted(k for k in self.wanted if k not in self.reg)
        verdict, line = count_bands.check('registry_kinds', len(missing), 'reading kinds with no registry row (add a decision to '
                                          'data/props/registry.json): %d %s' % (len(missing), missing[:12]))
        if verdict == 'warn':
            print('WARNING test_props_registry: ' + line, file=sys.stderr)
        self.assertNotEqual(verdict, 'fail', line)

    def test_no_kind_is_undecided(self):
        undecided = sorted(k for k, r in self.reg.items() if r['decision'] == 'undecided')
        self.assertEqual(undecided, [])

    def test_every_client_kind_is_drawn(self):
        for k in self.client:
            self.assertEqual(self.reg.get(k, {}).get('decision'), 'draw', k)

    def test_every_client_kind_says_whether_words_fill(self):
        for k in self.client:
            self.assertIsInstance(self.reg[k].get('words_fill'), bool, k)

    def test_keys_are_normalised(self):
        for k in self.reg:
            self.assertEqual(k, k if ':' in k else pr.norm(k))

    def test_the_bakes_outcome_set_is_closed(self):
        # Every registry decision maps to a declared outcome of bake/props/decide.py, and a reading kind outside the registry
        # ends as `decided:unregistered`, counted; past data/count_bands.json's band it stops the bake: no reading prop can end
        # anywhere undeclared.
        from bake.props import decide as pb
        for d in pr.DECISIONS:
            if d not in ('draw', 'alias', 'undecided'):
                self.assertIn('decided:' + d, pb.OUTCOMES, d)
        for b in pr.BUILDERS:
            self.assertIn('drawn:' + b, pb.OUTCOMES, b)
        reading = {'props': [{'kind': 'a-kind-no-row-has', 'what': 'x', 'where': 'here', 'e': 'x'}], 'features': [], 'exits': {}}
        room = {1: {'name': 'R', 'desc': 'x', 'contents': '', 'terrain': 'FIELD'}}
        _rooms, report, _baked = pb.plan(room, {1: 'mume:1'}, {'mume:1': reading}, {1: {'words': []}}, self.reg,
                                         {'kinds': {}, 'limits': {'max_props': 6}})
        self.assertEqual(report['outcomes, reading props'], {'decided:unregistered': 1})
        with self.assertRaises(pb.BakeError):     # past the fail band
            pb.unregistered({'kind-%d' % n: 1 for n in range(1000)})


if __name__ == '__main__':
    unittest.main()
