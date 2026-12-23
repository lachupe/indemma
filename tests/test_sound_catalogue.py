import collections
import configparser
import json
import os
from pathlib import Path
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from tools import reactions, sound_coverage  # noqa: E402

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


def unheard(sounds, heard):
    found = []
    for event, sid in heard.items():
        if sid not in sounds:
            found.append('%s plays %s, which is no sound' % (event, sid))
        elif not playable(sounds, sid) or sounds[sid].get('loop'):
            found.append('%s plays %s, which has no file or is a loop' % (event, sid))
    return found


class SoundCatalogue(unittest.TestCase):
    def test_metadata_and_recipes(self):
        sounds = json.loads(Path(CATALOGUE).read_text())['sounds']
        self.assertEqual(sound_coverage.metadata(sounds, reactions.sounds(reactions.shipped())), [])
        made = dict(files=['test.ogg'], status='chosen', variants=2, spatial='3d', priority=2, loop=False,
                    unit_size=3, max_distance=2, gain_db=0)
        self.assertCountEqual(sound_coverage.metadata({'test': made}), [
            'test variant mismatch', 'test invalid distance', 'test missing source or licence',
            'test no build source for test.ogg'])

    def test_installed_takes_require_source_import_and_release_membership(self):
        with tempfile.TemporaryDirectory() as work:
            root = Path(work)
            folder = root / 'assets/sounds'
            folder.mkdir(parents=True)
            (folder / 'LICENSE.md').write_text('recorded here')
            (root / 'data/release').mkdir(parents=True)
            (root / 'data/release/sounds.txt').write_text('ok.ogg')
            (folder / 'ok.ogg').touch()
            (folder / 'old.ogg').touch()
            self.assertEqual(sound_coverage.unreferenced(folder, '.ogg', {'ok.ogg', 'lost.ogg'}), ['old.ogg'])
            imported = root / '.godot/imported'
            imported.mkdir(parents=True)
            (imported / 'ok.oggvorbisstr').touch()
            empty = 'd41d8cd98f00b204e9800998ecf8427e'
            (imported / 'ok.md5').write_text(f'source_md5="{empty}"\ndest_md5="{empty}"')
            descriptor = folder / 'ok.ogg.import'

            def write_import(source):
                config = configparser.ConfigParser()
                config['deps'] = {'source_file': f'"res://assets/sounds/{source}"'}
                config['remap'] = {'path': '"res://.godot/imported/ok.oggvorbisstr"', 'type': '"AudioStreamOggVorbis"'}
                config['params'] = {'loop': 'false'}
                with descriptor.open('w') as stream:
                    config.write(stream)

            write_import('ok.ogg')
            self.assertCountEqual(sound_coverage.imports(root, 'sounds', {'ok.ogg', 'lost.ogg'}), [
                'assets/sounds/lost.ogg absent from release set', 'assets/sounds/lost.ogg missing file',
                'assets/sounds/lost.ogg missing or invalid import descriptor'])
            (folder / 'ok.ogg').write_bytes(b'changed source')
            self.assertEqual(sound_coverage.imports(root, 'sounds', {'ok.ogg'}),
                             ['assets/sounds/ok.ogg stale import (source_md5)'])
            (folder / 'ok.ogg').write_bytes(b'')
            write_import('other.ogg')
            self.assertEqual(len(sound_coverage.imports(root, 'sounds', {'ok.ogg'})), 1)

    def test_reference_counts_keep_gaps_and_fallbacks_separate(self):
        probe = {'ids': {kind: dict(kind=kind, plays='direct' if kind in ('direct', 'fallback') else '')
                         for kind in sound_coverage.KINDS}, 'issues': ['broken take'], 'zones': {'area': 'track'},
                 'marks': ['silent']}
        table = {'rooms': {'a': 'planned', 'b': 'missing'}, 'places': {'a': 'fallback'},
                 'points': {'b': [['planned'], ['silent']], 'c': [['direct']]}}
        report = sound_coverage.coverage(dict.fromkeys(probe['ids'], {}), table, probe, {'blow.hit': 'direct'})
        self.assertEqual(report['layers']['events']['counts'], {'direct': 1})
        self.assertEqual(report['issues'], ['broken take'])
        self.assertEqual(report['rooms_without_playable_assignment'], 1)
        self.assertEqual(report['layers']['points']['gaps'], {'planned': 1, 'silent': 1})
        self.assertEqual(report['layers']['places']['counts'], {'fallback': 1})
        self.assertTrue(all(n == 1 for n in report['counts'].values()))

    def test_shipped_ids_agree_with_their_files(self):
        with open(CATALOGUE, encoding='utf-8') as fh:
            sounds = json.load(fh)['sounds']
        self.assertEqual(disagreements(sounds), [])

    def test_an_event_has_one_sound_with_a_file(self):
        with open(CATALOGUE, encoding='utf-8') as fh:
            sounds = json.load(fh)['sounds']
        heard = reactions.sounds(reactions.shipped())
        self.assertGreater(len(heard), 100)
        self.assertEqual(unheard(sounds, heard), [])
        self.assertFalse([sid for sid, entry in sounds.items() if 'on' in entry], 'the reactions name the events')
        made = {'a': {'files': ['a.ogg']}, 'b': {'files': []}, 'c': {'files': ['c.ogg'], 'loop': True}}
        events = {'blow.hit': 'a', 'blow.hard': 'b', 'blow.dodge': 'c', 'blow.parry': 'd'}
        self.assertEqual(len(unheard(made, events)), 3, unheard(made, events))
        with self.assertRaises(ValueError):
            reactions.parse('#reaction blow.hit sound=a\n#reaction blow.hit sound=b')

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
