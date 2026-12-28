"""The prop-kind registry (FEAT.126 stages 0-1, data/props/registry.json): every kind the readings can name has a decision.

Rules, not today's numbers: every kind a stored reading names (a prop's kind, a prop-naming feature row, an exit kind) has a
row; no row is `undecided`; every `draw` names client kinds of rules.json and a builder; every `alias` ends in a draw; every
reason-bearing decision gives its reason. UNDECIDED_ALLOWED was 498 at stage 0 and is gone: it is 0 by rule.
"""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, ROOT)
from bake.props import registry as pr  # noqa: E402
from bake.shared import count_bands  # noqa: E402


SHARED_SEATS = {
    'm3_elven_chair': ('stand-in elven throne until an elven throne model exists (House kit lead, 2026-12-24)',
                       (120181, 13355, 13403, 17894, 22021)),
    'night_troll_seat': ('crude orcish and trollish seat, drawn for both kinds',
                         (14175, 109770, 37617, 101293, 37819, 37989, 8119, 105775, 103778)),
}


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

    def throne_rules(self):
        with open(os.path.join(ROOT, 'data', 'props', 'rules.json'), encoding='utf-8') as f:
            kinds = json.load(f)['kinds']

        def models(part):
            if isinstance(part, list):
                return set().union(*[models(p) for p in part]) if part else set()
            if not isinstance(part, dict):
                return set()
            own = {part['piece']} if 'piece' in part else set()
            return own.union(part.get('any', []), *[models(v) for k, v in part.items() if k != 'any'])

        return kinds, models

    def test_a_throne_draws_no_chair_in_any_culture(self):
        kinds, models = self.throne_rules()
        self.assertEqual(models(kinds['throne']) & models(kinds['chair']), set(SHARED_SEATS))
        for piece in SHARED_SEATS:
            users = {k for k, row in kinds.items() if piece in json.dumps(row)}
            self.assertEqual(users, {'throne', 'chair'}, piece)

    def test_every_culture_that_has_a_chair_look_has_a_throne_look(self):
        kinds, _models = self.throne_rules()
        for culture in ('orcish', 'trollish', 'elven', 'mannish', 'dunlending', 'hobbit', 'silvan'):
            self.assertIn(culture, kinds['throne']['appearances'], culture)

    def test_only_a_dwarven_hall_gets_the_dwarven_default_by_chance(self):
        kinds, models = self.throne_rules()
        looks = kinds['throne']['appearances']
        for culture in ('orcish', 'elven', 'silvan', 'mannish', 'dunlending', 'hobbit'):
            self.assertNotIn('bmh_obsidian_throne', models(looks[culture]), culture)

    def test_an_elven_throne_is_the_elven_seat_drawn_larger_than_the_chair(self):
        kinds, _models = self.throne_rules()
        chair = kinds['chair']['appearances']['elven']['of']['img_chair_plain_oak']['height']
        for culture in ('elven', 'silvan'):
            piece = kinds['throne']['appearances'][culture]['pieces'][0]
            self.assertEqual(piece['piece'], 'm3_elven_chair')
            self.assertGreater(piece['height'], chair)

    def hand_rows_of(self, piece):
        with open(os.path.join(ROOT, 'data', 'overlays', 'readings.json'), encoding='utf-8') as f:
            rooms = json.load(f)['rooms']
        return {room: [h for h in row.get('hand', []) if piece in h.get('pieces', [])] for room, row in rooms.items()
                if any(piece in h.get('pieces', []) for h in row.get('hand', []))}

    def test_the_iron_throne_is_drawn_only_by_hand_rows_never_by_a_default(self):
        kinds, models = self.throne_rules()
        by_default = set(models(kinds['throne']['pieces'])).union(
            *[models(v) for k, v in kinds['throne']['appearances'].items() if k != 'iron'])
        self.assertNotIn('way_iron_throne', by_default)
        for kind, row in kinds.items():
            if kind != 'throne':
                self.assertNotIn('way_iron_throne', json.dumps(row), kind)
        self.assertEqual(set(self.hand_rows_of('way_iron_throne')), {'mume:507391', 'mume:13203107', 'mume:9940890'})

    def test_the_pale_marble_throne_is_drawn_only_by_hand_rows_never_by_a_default(self):
        kinds, models = self.throne_rules()
        by_default = set(models(kinds['throne']['pieces'])).union(
            *[models(v) for k, v in kinds['throne']['appearances'].items() if k != 'marble'])
        self.assertNotIn('bmh_marble_throne', by_default)
        self.assertEqual(set(self.hand_rows_of('bmh_marble_throne')), {'mm:119367', 'mume:13169807'})

    def test_a_hand_throne_names_an_appearance_that_holds_its_piece(self):
        kinds, models = self.throne_rules()
        looks = kinds['throne']['appearances']
        for piece in ('way_iron_throne', 'bmh_marble_throne'):
            for room, hands in self.hand_rows_of(piece).items():
                for h in hands:
                    self.assertEqual(h['prop'].split(':')[0], 'throne', room)
                    self.assertIn(piece, models(looks[h['prop'].split(':')[1]]), room)

    def test_the_two_new_thrones_are_registered_pieces_of_their_files(self):
        with open(os.path.join(ROOT, 'data', 'props', 'imported_pieces.json'), encoding='utf-8') as f:
            pieces = json.load(f)['pieces']
        self.assertTrue(pieces['way_iron_throne']['path'].endswith('Way_Iron_Throne_Raised_Dais.glb'))
        self.assertTrue(pieces['bmh_marble_throne']['path'].endswith('Dwarven_Marble_Throne.glb'))

    def test_keys_are_normalised(self):
        for k in self.reg:
            self.assertEqual(k, k if ':' in k else pr.norm(k))

    def test_the_bakes_outcome_set_is_closed(self):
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
