"""tools/place_envelopes.py (TODO FEAT.29, phase 2): the envelopes of the vast places as the shipped layer
data/overlays/places_envelopes.json. The prototype writes Mithnaur's Vast Cavern alone: its four rooms, one place,
the cavern preset, the ceiling out of sight, the glow in the south-east room only, every room's provenance in its
note; the validation refuses what OverlaySchema refuses; and the shipped layer is what the tool writes today.

    python3 -m unittest tests/test_place_envelopes.py
"""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import place_envelopes as pe  # noqa: E402

CAVERN = 'mume:13206174'
KEYS = {8147: 'mume:13206174', 8148: 'mume:16402488', 8149: 'mume:12554521', 8150: 'mume:6341363'}
# Gabil Felak, the Blue Mountains cavern (FEAT.285, 2026-12-01): the second chosen place.
GABIL = {60: 'mume:6928159', 61: 'mume:3549726', 62: 'mume:2889573', 63: 'mume:15268459', 64: 'mume:1066984',
         66: 'mume:5313378', 67: 'mume:5562478', 68: 'mume:11424510', 73: 'mume:14906072'}


def made_up_rooms():
    """The cavern's rooms as the map has them: their keys and enough of their words for the quotes."""
    cells = {8147: (446, -69, 0), 8148: (446, -70, 0), 8149: (447, -70, 0), 8150: (447, -69, 0)}
    exits = {8147: {'north': (8144, False), 'south': (8148, False), 'east': (8150, False)},
             8148: {'north': (8147, False), 'east': (8149, False)},
             8149: {'north': (8150, False), 'east': (8152, False), 'west': (8148, False)},
             8150: {'south': (8149, False), 'east': (8151, True), 'west': (8147, False)}}
    texts = {
        8147: 'You are at the entrance to an enormous cavern, carved deep into the living rock. This must once have '
              'been an important junction, as many passages open up along the walls. All are blocked now; the long '
              'toll of history has effortlessly undone what mortal hands struggled so hard to build. The cavern '
              'extends beyond the limits of your sight, but in a far off corner you can spy a faint red glow.',
        8148: 'The western wall of this cavern slowly curves around to the east, where there is definitely a '
              'flickering hot red light. And yet, the eastern air, through veils of mist, glows red.',
        8149: 'This seems to be the source of the heat, and the fog, and the muck which fouls these caves.',
        8150: 'The northern wall of the cavern gently bends to the south. Various corridors branch off, but none '
              'progresses more than a few feet; all are collapsed, rubble-filled. A huge boulder to the east seems to be '
              'blocking some kind of entrance.',
    }
    return {id: {'key': KEYS[id], 'text': pe.fold(texts[id]), 'cell': cells[id], 'exits': exits[id]} for id in texts}


class Plan(unittest.TestCase):
    def setUp(self):
        self.briefs = pe.load_briefs()

    def test_the_cavern(self):
        rooms, counts, refused = pe.plan(self.briefs, made_up_rooms(), [CAVERN])
        self.assertEqual(refused, [])
        self.assertEqual(sorted(rooms), sorted(KEYS.values()))                # the four rooms of the group
        self.assertEqual(counts['written: cavern'], 4)
        for key, entry in rooms.items():
            envelope = entry['envelope']
            self.assertEqual(pe.valid_envelope(envelope), '', key)
            self.assertEqual(envelope['place'], CAVERN, key)                  # one place for the whole group
            self.assertEqual(envelope['preset'], 'cavern', key)
            self.assertEqual(envelope['edge'], 'dark', key)
            self.assertEqual(envelope['reach'], 40.0, key)                    # two and a half rooms
            self.assertEqual(envelope['origin'], 'hand', key)
            self.assertIs(entry['ceiling_unseen'], True, key)                 # "extends beyond the limits of your sight"
            self.assertTrue(entry['note'].startswith(pe.NOTE), key)
            self.assertIn(CAVERN, entry['note'], key)
            self.assertIn('its words: "%s"' % envelope['evidence'], entry['note'], key)
            if key != KEYS[8149]:                                              # only past the lair's rim (the user)
                self.assertNotIn('stalagmite', envelope['dressing'], key)
        # The only light is the red glow from the south-east: the dragon's room, 8149.
        glows = [key for key, entry in rooms.items() if 'glow' in entry['envelope']]
        self.assertEqual(glows, [KEYS[8149]])
        # Past the rim, the lair's broken ground: rubble and stalagmites.
        self.assertEqual(sorted(key for key, entry in rooms.items() if 'rubble' in entry['envelope']['dressing']),
                         [KEYS[8149]])
        # The sides: near walls where the words give them, the lair's rim where the space goes on, the boulder door.
        sides = {id: rooms[KEYS[id]]['envelope']['sides'] for id in KEYS}
        edges = {id: {side: entry['edge'] for side, entry in sides[id].items()} for id in KEYS}
        self.assertEqual(edges[8147], {'west': 'wall', 'north': 'wall'})
        self.assertEqual(edges[8148], {'west': 'wall', 'south': 'wall'})
        self.assertEqual(edges[8149], {'south': 'rim', 'east': 'rim'})
        self.assertEqual(edges[8150], {'north': 'wall', 'east': 'wall'})
        self.assertEqual(sides[8148]['west']['origin'], 'reading')          # "The western wall ..." by the rule
        self.assertEqual(sides[8147]['west']['recesses'], 2)
        self.assertEqual(sides[8150]['north']['recesses'], 3)
        self.assertEqual(sides[8150]['east']['door'], 'boulder')
        self.assertEqual(rooms[KEYS[8150]]['door_leaves'], {'east': 'boulder'})
        self.assertNotIn('door_leaves', rooms[KEYS[8147]])
        for key, entry in rooms.items():
            self.assertIs(entry['envelope']['mist'], True, key)               # "through veils of mist"
            self.assertIn('sides: ', entry['note'], key)
            self.assertIn('mist veils', entry['note'], key)
        self.assertIn('the user, 2026-10-15', rooms[KEYS[8149]]['note'])

    def test_rule_sides(self):
        # Without a hand: the rule names a wall from the room's words, the preset's own elsewhere, nothing toward a room
        # of the place or by a way out.
        room = made_up_rooms()[8148]
        sides, refused = pe.sides_of('cavern', 8148, room, list(KEYS), made_up_rooms(), {}, room['text'])
        self.assertEqual(refused, [])
        self.assertEqual({side: entry['edge'] for side, entry in sides.items()}, {'west': 'wall', 'south': 'open'})
        self.assertIn('western wall', sides['west']['evidence'])
        sides, _ = pe.sides_of('chasm', 8148, room, list(KEYS), made_up_rooms(), {}, room['text'])
        self.assertEqual(sides['south']['edge'], 'drop')

    def test_refusals(self):
        rooms = made_up_rooms()
        rooms[8149]['text'] = 'Nothing of heat here.'
        out, _counts, refused = pe.plan(self.briefs, rooms, [CAVERN])
        self.assertNotIn(KEYS[8149], out)                                     # a hand's quote must be the room's words
        self.assertEqual(len(refused), 1)
        rooms = made_up_rooms()
        rooms[8149]['key'] = ''
        out, _counts, refused = pe.plan(self.briefs, rooms, [CAVERN])
        self.assertNotIn(KEYS[8149], out)
        self.assertIn('no server id', refused[0])
        _out, _counts, refused = pe.plan(self.briefs, made_up_rooms(), ['mume:0'])
        self.assertEqual(refused, ['mume:0: no brief'])

    def test_places_treated_elsewhere_are_left_out(self):
        # Durin's Chimney (MAPEDIT.22) and the chasm of Unqalome (FEAT.16) keep their hand tickets.
        for key in ('mume:8697912', 'mume:9129782'):
            out, counts, refused = pe.plan(self.briefs, {}, [key])
            self.assertEqual(out, {})
            self.assertEqual(refused, [])
            self.assertTrue(any(k.startswith('left out, treated elsewhere') for k in counts), counts)

    def test_validation(self):
        good = {'place': 'p', 'preset': 'hall', 'reach': 32.0, 'edge': 'dark', 'dressing': ['pillar_row'], 'pitch': 8.0,
                'glow': {'color': 'ff8040', 'strength': 0.5, 'at': 'south'}, 'origin': 'reading', 'evidence': 'a quote'}
        self.assertEqual(pe.valid_envelope(good), '')
        for part, value in [('place', ''), ('preset', 'custom'), ('reach', 200.0), ('reach', True), ('edge', 'sky'),
                            ('dressing', ['dragon']), ('dressing', 'rubble'), ('pitch', 1.0), ('origin', 'seeded'),
                            ('evidence', ''), ('glow', {'color': 'red'}), ('glow', {'color': 'ff8040', 'strength': 0.0}),
                            ('glow', {'color': 'ff8040', 'at': 'above'}), ('far', 1)]:
            bad = dict(good)
            bad[part] = value
            self.assertNotEqual(pe.valid_envelope(bad), '', (part, value))
        for side in [{'edge': 'cliff'}, {'edge': 'wall', 'recesses': 9}, {'edge': 'wall', 'recesses': True},
                     {'edge': 'wall', 'door': 'gate'}, {'edge': 'rim', 'far': 1}, {'edge': 'rim', 'origin': 'seeded'}]:
            bad = dict(good, sides={'north': side})
            self.assertNotEqual(pe.valid_envelope(bad), '', side)
        self.assertNotEqual(pe.valid_envelope(dict(good, sides={'up': {'edge': 'wall'}})), '')
        self.assertNotEqual(pe.valid_envelope(dict(good, mist='yes')), '')
        self.assertEqual(pe.valid_envelope(dict(good, mist=True, sides={'north': {'edge': 'wall', 'recesses': 2,
                                                                                 'door': 'boulder', 'origin': 'hand',
                                                                                 'evidence': 'q'}})), '')
        bad = dict(good)
        del bad['place']
        self.assertNotEqual(pe.valid_envelope(bad), '')

    def test_presets(self):
        # Every preset's defaults are valid envelopes: the tool can write any later place.
        for preset, defaults in pe.DEFAULTS.items():
            envelope = dict(defaults, place='p', preset=preset, origin='reading', evidence='q')
            self.assertEqual(pe.valid_envelope(envelope), '', preset)

    def test_shipped_layer(self):
        with open(pe.LAYER, encoding='utf-8') as handle:
            layer = json.load(handle)
        self.assertEqual(sorted(layer['rooms']), sorted(list(KEYS.values()) + list(GABIL.values())))    # the chosen places only
        if os.path.exists(pe.MAP):
            wanted = set(KEYS) | set(GABIL)
            rooms, counts, refused = pe.plan(self.briefs, pe.load_map(pe.MAP, wanted), list(pe.CHOSEN))
            self.assertEqual(refused, [])
            self.assertEqual(layer, json.loads(json.dumps(pe.layer_of(rooms, counts))))     # run the tool again otherwise
        for key, entry in layer['rooms'].items():
            self.assertEqual(pe.valid_envelope(entry['envelope']), '', key)


if __name__ == '__main__':
    unittest.main()
