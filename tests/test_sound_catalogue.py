import collections
import json
import os
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CATALOGUE = os.path.join(ROOT, 'data', 'audio', 'sound_catalogue.json')


def playable(sounds, sid):
    seen = set()
    while sid in sounds and sid not in seen:
        if sounds[sid].get('files'):
            return sid
        seen.add(sid)
        sid = sounds[sid].get('fallback', '')
    return ''


def kind(entry):
    return bool(entry.get('loop')), entry.get('emitter', '')


def disagreements(sounds):
    found = []
    for sid, entry in sounds.items():
        heard = playable(sounds, sid)
        if heard and kind(sounds[heard]) != kind(entry):
            found.append('%s plays %s: loop and emitter %s, its file\'s %s' % (sid, heard, kind(entry), kind(sounds[heard])))
    looped = collections.defaultdict(dict)
    for sid, entry in sounds.items():
        for name in entry.get('files', []):
            looped[name][sid] = bool(entry.get('loop'))
    for name, ids in sorted(looped.items()):
        if len(set(ids.values())) > 1:
            found.append('%s is listed looped by some ids and not by others: %s' % (name, ids))
    return found


def unheard(sounds):
    found = []
    named = collections.defaultdict(list)
    for sid, entry in sounds.items():
        for event in entry.get('on', []):
            named[event].append(sid)
        if entry.get('on') and not playable(sounds, sid):
            found.append('%s plays on %s and has no file' % (sid, entry['on']))
    for event, ids in sorted(named.items()):
        if len(ids) > 1:
            found.append('the event %s is named by %s: one sound each' % (event, ids))
    return found


class SoundCatalogue(unittest.TestCase):
    def test_shipped_ids_agree_with_their_files(self):
        with open(CATALOGUE, encoding='utf-8') as fh:
            sounds = json.load(fh)['sounds']
        self.assertEqual(disagreements(sounds), [])

    def test_an_event_has_one_sound_with_a_file(self):
        with open(CATALOGUE, encoding='utf-8') as fh:
            sounds = json.load(fh)['sounds']
        self.assertEqual(unheard(sounds), [])
        made = {'a': {'on': ['blow.hit'], 'files': ['a.ogg']}, 'b': {'on': ['blow.hit'], 'files': []}}
        self.assertEqual(len(unheard(made)), 2, unheard(made))

    def test_the_rule_finds_a_disagreement(self):
        made = {
            'pt.loop': {'files': ['a.ogg'], 'loop': True, 'emitter': 'nearest'},
            'pt.call': {'files': [], 'loop': False, 'emitter': 'calls', 'fallback': 'pt.loop'},
            'pt.same': {'files': [], 'loop': True, 'emitter': 'nearest', 'fallback': 'pt.loop'},
            'pt.shot': {'files': ['a.ogg'], 'loop': False, 'emitter': 'calls'},
        }
        found = disagreements(made)
        self.assertEqual(len(found), 2, found)
        self.assertTrue(found[0].startswith('pt.call plays pt.loop'), found)
        self.assertTrue(found[1].startswith('a.ogg is listed looped'), found)


if __name__ == '__main__':
    unittest.main()
