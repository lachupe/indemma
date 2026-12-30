import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from tools import reactions  # noqa: E402

CATALOGUE = os.path.join(ROOT, 'data', 'audio', 'sound_catalogue.json')
SPELLS = os.path.join(ROOT, 'data', 'spells', 'spells.json')
VOICE = 'plain'


def word(text):
    return text.strip().lower().replace(' ', '_').replace('-', '_')


def heard_on(table, event):
    parts = event.split('.')
    for size in range(len(parts), 0, -1):
        row = table.get('.'.join(parts[:size]))
        if row is not None and row.get('sound', 'off') != 'off':
            return row['sound']
    return ''


def landing(table, spell, group):
    named = 'spell.named.' + word(spell)
    event = named if named in table else 'spell.group.%s.%s' % (group, VOICE)
    own = heard_on(table, event)
    return own or heard_on(table, 'spell.land')


def playable(sounds, sid):
    seen = set()
    while sid in sounds and sid not in seen:
        if sounds[sid].get('files'):
            return sid
        seen.add(sid)
        sid = sounds[sid].get('fallback', '')
    return ''


class SpellSoundsTable(unittest.TestCase):
    def setUp(self):
        self.table = reactions.shipped()
        with open(CATALOGUE, encoding='utf-8') as handle:
            self.sounds = json.load(handle)['sounds']
        with open(SPELLS, encoding='utf-8') as handle:
            self.spells = json.load(handle)['spells']

    def test_every_spell_lands_with_exactly_one_playable_sound(self):
        for name, row in self.spells.items():
            heard = landing(self.table, name, row['group'])
            self.assertTrue(heard, name)
            self.assertTrue(playable(self.sounds, heard), '%s lands with %s, which has no file' % (name, heard))

    def test_own_sound_beats_the_group(self):
        for name, row in self.spells.items():
            named = 'spell.named.' + word(name)
            if named in self.table:
                self.assertEqual(landing(self.table, name, row['group']), self.table[named]['sound'], name)
        self.assertEqual(landing(self.table, 'fireball', 'fire'), 'spell.fireball')
        self.assertEqual(landing(self.table, 'silence', 'mind'), 'spell.silence')
        self.assertNotEqual(landing(self.table, 'fireball', 'fire'), landing(self.table, 'burning hands', 'fire'))

    def test_a_spell_with_no_row_has_its_group(self):
        self.assertEqual(landing(self.table, 'no such spell', 'fire'), 'spell.fire')

    def test_a_spell_with_no_sound_of_its_own_gets_spell_land(self):
        self.assertEqual(landing(self.table, 'no such spell', 'no such group'), heard_on(self.table, 'spell.land'))
        self.assertEqual(heard_on(self.table, 'spell.land'), 'spell.land.struck')
        self.assertEqual(heard_on(self.table, 'spell.group.other.plain'), '')

    def test_lost_protections_sound(self):
        for effect in ('armour', 'shield', 'sanctuary'):
            heard = heard_on(self.table, 'effect.spell.lost.' + effect)
            self.assertEqual(heard, 'spell.lost.' + effect)
            self.assertTrue(playable(self.sounds, heard))

    def test_the_other_running_ward_spells_sound_when_they_end(self):
        for effect, sound in (('strength', 'spell.lost.armour'), ('shroud', 'spell.lost.shield')):
            self.assertEqual(heard_on(self.table, 'effect.spell.lost.' + effect), sound)

    def test_the_cure_spells_have_two_takes_each(self):
        for spell in ('cure_light', 'cure_serious', 'cure_critic', 'heal'):
            self.assertEqual(len(self.sounds['spell.' + spell]['files']), 2, spell)


if __name__ == '__main__':
    unittest.main()
