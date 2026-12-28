import json
import os
import re
import unittest

from bake.layout_py import overlay_check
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

    def test_a_hand_row_says_a_cold_fire_as_a_read_row_does(self):
        self.assertEqual(overlay_check.EXACT_HAND_STATES, STATES)
        with open(os.path.join(ROOT, 'src', 'shared', 'map', 'overlay_schema.gd')) as handle:
            twin = re.search(r'const EXACT_HAND_STATES: Array\[String\] = (\[.*\])', handle.read())
        self.assertEqual(tuple(json.loads(twin.group(1))), STATES)
        with open(os.path.join(ROOT, 'data', 'overlays', 'readings.json')) as handle:
            rooms = json.load(handle)['rooms']
        for room, prop in (('mume:14415534', 'hearth'), ('mume:1594003', 'campfire')):
            row, = [line for line in rooms[room]['hand'] if line['prop'] == prop]
            self.assertIn(row.get('state'), self.rules['unlit_states'], room)
            self.assertEqual(overlay_check.exact_hand_error(row), '', room)
        self.assertNotEqual(overlay_check.exact_hand_error(dict(row, state='cold')), '')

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
                ('torch', 'ancient torches, oils evaporated', 'ancient torches hang useless'))
        for kind, what, quote in said:
            state = item_fields({'what': what, 'e': quote}, kind).get('state')
            self.assertIn(state, self.rules['unlit_states'], what)

    def test_what_still_burns_is_not_put_out(self):
        said = (('lamp', 'finely crafted lamp with cold white-blue light'), ('torch', 'dying torches'),
                ('torch', 'guttering torches'), ('campfire', 'smouldering pile of charred wood and ashes'),
                ('campfire', 'huge smoking campfire'), ('hearth', 'a makeshift stone hearth with glowing embers'),
                ('torch', 'iron-shod torch brackets, unlit or neglected'), ('hearth', 'old fireplace with iron bars'),
                ('barrel', 'cold empty barrels'), ('torch', 'rusted iron torch holders'))
        for kind, what in said:
            state = item_fields({'what': what}, kind).get('state')
            self.assertNotIn(state, self.rules['unlit_states'], what)

    def state_of(self, kind, what, room=()):
        return item_fields({'what': what}, kind, room).get('state')

    def test_a_camp_fire_no_words_call_burning_is_cold(self):
        for kind, what in (('campfire', 'a ring of flat pebbles'), ('campfire', 'a heap of grey twigs'),
                           ('campfire', 'the usual place for a fire'), ('campfire', 'a pit where one could cook a meal'),
                           ('hearth', 'a fire pit beside the plinth'), ('hearth', 'a circle of pale bricks')):
            self.assertEqual(self.state_of(kind, what), 'out', what)

    def test_hearths_and_lights_no_words_speak_of_stay_lit(self):
        for kind, what in (('hearth', 'a wide brick fireplace'), ('brazier', 'a three-legged brazier'),
                           ('lamp', 'a green glass lamp'), ('torch', 'a torch beside the plinth')):
            self.assertNotIn(self.state_of(kind, what), self.rules['unlit_states'], what)

    def test_a_camp_fire_its_own_words_call_burning_is_lit(self):
        for what in ('a crackling pile of twigs', 'a mound of glowing turf', 'a fire with a kettle hanging over it',
                     'a warm little fire', 'a fire that newts are cooking on', 'smoke curling from a pit'):
            self.assertNotIn(self.state_of('campfire', what), self.rules['unlit_states'], what)

    def test_the_room_text_lights_a_camp_fire_named_only_as_a_place(self):
        for text in ('Flames leap from the pit by the plinth.', 'Three newts sit around the fire.',
                     'The firelight paints the plinth orange.'):
            for kind, what in (('campfire', 'a ring of flat pebbles'), ('hearth', 'a fire pit')):
                self.assertNotIn(self.state_of(kind, what, ['A plinth stands here. ' + text]), self.rules['unlit_states'], text)

    def test_room_text_that_says_no_fire_now_leaves_the_place_cold(self):
        for text in ('A torch burns beside the fire pit.', 'Travellers could build a fire here to keep warm.',
                     'This is a good place to cook over a fire.', 'Only the remains of a blazing fire are left.',
                     'The fire has died out, though the newts remember how it crackled.', 'The plinth is warm and glows.'):
            self.assertEqual(self.state_of('campfire', 'a ring of flat pebbles', [text]), 'out', text)

    def test_a_camp_fire_named_as_the_thing_standing_there_is_lit(self):
        for what in ('a campfire', 'campfires', 'a mustering fire', 'a campfire in the middle of the yard',
                     'a little fire on a mound of pebbles'):
            self.assertNotIn(self.state_of('campfire', what), self.rules['unlit_states'], what)

    def test_a_camp_fire_named_only_as_a_place_or_a_past_fire_is_cold(self):
        for what in ('a ring for a campfire', 'pebbles ringing a campfire', 'a campfire site', 'a sooty spot for fires',
                     'a scorched campfire', 'campfire ashes', 'a campfire, ashes', 'an old campfire', 'a cooking fire circle'):
            self.assertEqual(self.state_of('campfire', what), 'out', what)

    def test_a_fire_only_laid_or_put_out_is_cold(self):
        for what in ('a small laid campfire', 'a campfire ready to be lit', 'an extinguished campfire'):
            self.assertEqual(self.state_of('campfire', what, ['Newts sit around the fire.']), 'out', what)
        self.assertEqual(self.state_of('campfire', 'a campfire', ['The fire by the plinth has died out.']), 'out')

    def test_a_fire_assembled_or_gathered_at_in_the_past_is_cold(self):
        for text in ('A campfire has been assembled in the corner, among newt shells.',
                     'Newts used to gather around fires by the plinth.'):
            self.assertEqual(self.state_of('campfire', 'a campfire', [text]), 'out', text)
        for text in ('Newts have assembled by the plinth to sit at the fire.', 'A stick is used to poke the fire.'):
            self.assertNotIn(self.state_of('campfire', 'a campfire', [text]), self.rules['unlit_states'], text)

    def test_smoke_lights_a_place_only_when_it_rises_now(self):
        for text in ('A newt keeps this ring as a place to build a cooking fire.', 'A hole draws the smoke of any fire up.',
                     'The stones by the plinth channel the smoke of a fire.'):
            self.assertEqual(self.state_of('campfire', 'a cooking fire circle', [text]), 'out', text)
        for text in ('Smoke rises from the fire pit.', 'The air is thick with the smoke of the fire.',
                     'A plume of grey smoke leaves the fire.'):
            self.assertNotIn(self.state_of('campfire', 'a ring of flat pebbles', [text]), self.rules['unlit_states'], text)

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
