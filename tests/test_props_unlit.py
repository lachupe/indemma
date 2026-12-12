import json
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FIRE_WORDS = re.compile(r'fire|flame|blaze|ember')


def parts(node, found):
    if isinstance(node, dict):
        if 'procedural' in node:
            found.append(node)
        for value in node.values():
            parts(value, found)
    elif isinstance(node, list):
        for value in node:
            parts(value, found)
    return found


class UnlitTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        with open(os.path.join(ROOT, 'data', 'props', 'rules.json')) as handle:
            cls.rules = json.load(handle)

    def test_a_fire_part_stays_out_of_a_broken_or_cold_prop(self):
        fires = [p for p in parts(self.rules['kinds'], []) if FIRE_WORDS.search(p['procedural'])]
        self.assertTrue(fires)
        for part in fires:
            states = part.get('unless_state', [])
            for state in ('broken', 'ruined'):
                self.assertIn(state, states, part['procedural'])

    def test_unless_state_names_only_states_of_the_bake(self):
        known = {'whole', 'worn', 'ruined', 'broken'}
        for part in parts(self.rules['kinds'], []):
            self.assertTrue(set(part.get('unless_state', [])) <= known, part)


if __name__ == '__main__':
    unittest.main()
