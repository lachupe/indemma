import json
import os
import re
import unittest

from bake.props.fields import STATES, item_fields

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

FIRE_WORDS = re.compile(r'fire|flame|blaze|ember')


def procedural_parts(node, found):
    if isinstance(node, dict):
        if 'procedural' in node:
            found.append(node)
        for value in node.values():
            procedural_parts(value, found)
    elif isinstance(node, list):
        for value in node:
            procedural_parts(value, found)
    return found


class UnlitTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with open(os.path.join(ROOT, 'data', 'props', 'rules.json')) as handle:
            cls.rules = json.load(handle)

    def test_every_fire_part_is_flagged_fire(self):
        fires = [p for p in procedural_parts(self.rules['kinds'], []) if FIRE_WORDS.search(p['procedural'])]
        self.assertTrue(fires)
        for part in fires:
            self.assertTrue(part.get('fire'), part['procedural'])

    def test_only_fire_parts_carry_the_flag(self):
        for part in procedural_parts(self.rules['kinds'], []):
            if part.get('fire'):
                self.assertRegex(part['procedural'], FIRE_WORDS)

    def test_unlit_states_are_states_of_the_bake(self):
        states = self.rules['unlit_states']
        self.assertTrue(states)
        self.assertTrue(set(states) <= set(STATES), states)

    def test_what_the_words_call_out_burns_nothing(self):
        said = (('torch', 'burnt-out torches in brackets', 'worn'), ('torch', 'unlit torch bracket', 'whole'),
                ('torch', 'a single burnt out torch', 'worn'), ('lamp', 'dark lanterns', 'whole'),
                ('hearth', 'cold dark fireplace', 'worn'), ('hearth', 'pile of black coals and ashes', 'whole'),
                ('campfire', 'extinguished campfire', 'whole'), ('campfire', 'a long-cold campfire', 'worn'),
                ('campfire', 'burnt-out fire, still warm', 'worn'))
        for kind, what, reread in said:
            state = item_fields({'what': what, '_fields': {'state': reread}}, kind).get('state')
            self.assertIn(state, self.rules['unlit_states'], what)

    def test_the_room_words_a_row_quotes_put_a_fire_out(self):
        for kind, what, quote in (('hearth', 'centre of the clearing', 'remnants of a fire in the'),
                                  ('campfire', 'old fireplaces', 'a few old fireplaces along the path'),
                                  ('campfire', 'an old fireplace with a recent fire', 'an old fireplace')):
            self.assertEqual(item_fields({'what': what, 'e': quote}, kind).get('state'), 'out', what)

    def test_what_was_thrown_away_or_left_to_moss_burns_nothing(self):
        said = (('lamp', 'discarded lanterns', 'and discarded lanterns, which'),
                ('lamp', 'completely rusted lantern', 'a completely rusted lantern'),
                ('torch', 'ancient torches, oils evaporated', 'ancient torches hang useless'),
                ('campfire', 'a small circle of mossy rocks', 'collection of rocks covered by moss'),
                ('campfire', 'blackened fire circles', 'a dozen blackened fire'))
        for kind, what, quote in said:
            state = item_fields({'what': what, 'e': quote}, kind).get('state')
            self.assertIn(state, self.rules['unlit_states'], what)

    def test_what_still_burns_is_not_put_out(self):
        said = (('lamp', 'finely crafted lamp with cold white-blue light'), ('torch', 'dying torches'),
                ('torch', 'guttering torches'), ('campfire', 'smouldering pile of charred wood and ashes'),
                ('campfire', 'huge smoking campfire'), ('hearth', 'a makeshift stone hearth with glowing embers'),
                ('torch', 'iron-shod torch brackets, unlit or neglected'), ('hearth', 'old fireplace with iron bars'),
                ('barrel', 'cold empty barrels'), ('hearth', 'blackened fire pit'),
                ('torch', 'rusted iron torch holders'), ('campfire', 'scorched stones'))
        for kind, what in said:
            state = item_fields({'what': what}, kind).get('state')
            self.assertNotIn(state, self.rules['unlit_states'], what)

    def test_an_empty_holder_stays_and_burns_nothing(self):
        self.assertIn('empty', self.rules['unlit_states'])
        for what in ('brass sconces with carved statues, empty', 'empty torch holders', 'old empty torch brackets',
                     'rusty torch supports, empty', 'a twisted empty sconce', 'empty lampholders',
                     'chopped-off torch mount, too decrepit to use'):
            kind = 'lamp' if 'lamp' in what else 'torch'
            for reread in ('whole', 'worn', 'broken'):
                self.assertEqual(item_fields({'what': what, '_fields': {'state': reread}}, kind).get('state'), 'empty', what)
        for kind, what in (('torch', 'torch brackets'), ('torch', 'broken torch-brackets'), ('barrel', 'empty barrel holder')):
            self.assertNotEqual(item_fields({'what': what}, kind).get('state'), 'empty', what)


if __name__ == '__main__':
    unittest.main()
