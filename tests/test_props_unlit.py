import json
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import props_fields  # noqa: E402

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
        self.assertTrue(set(states) <= set(props_fields.STATES), states)


if __name__ == '__main__':
    unittest.main()
