import gzip
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import readings_group as rg  # noqa: E402


def part(gid, members, bed):
    return {'id': gid, 'kind': 'instance', 'members': members, 'rims': ['mume:9'], 'text_hash': gid, 'summary': gid,
            'profile': {'bed': [{'kind': 'sound', 'what': bed, 'where': 'throughout', 'rooms': members}]}}


class RollUp(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.addCleanup(self.folder.cleanup)
        self.groups = os.path.join(self.folder.name, 'groups.jsonl.gz')
        self.prompt = os.path.join(self.folder.name, 'prompt.md')
        with open(self.prompt, 'w', encoding='utf-8') as f:
            f.write('About.\n---\nWrite one profile.\n')
        rows = [part('space:caves#2', ['mume:3', 'mume:4'], 'wind'), part('space:caves#1', ['mume:1', 'mume:3'], 'dripping'),
                part('space:hut', ['mume:7'], 'fire'), part('space:caves#10', ['mume:5', 'mume:9'], 'echo')]
        with gzip.open(self.groups, 'wt', encoding='utf-8') as f:
            for row in rows:
                f.write(json.dumps(row) + '\n')

    def roll(self):
        run = os.path.join(self.folder.name, 'run')
        rg.main(['rollup', run, '--groups', self.groups, '--prompt', self.prompt])
        with open(os.path.join(run, 'manifest.json'), encoding='utf-8') as f:
            return run, json.load(f)

    def test_only_places_read_in_parts_are_rolled_up_in_part_order(self):
        run, manifest = self.roll()
        self.assertEqual(manifest['prompt'], rg.ROLLUP_NAME)
        self.assertEqual(list(manifest['groups']), ['space:caves'])
        place = manifest['groups']['space:caves']
        self.assertEqual(place['parts'], ['space:caves#1', 'space:caves#2', 'space:caves#10'])
        self.assertEqual(place['members'], ['mume:1', 'mume:3', 'mume:4', 'mume:5', 'mume:9'])
        self.assertEqual(place['rims'], [])
        with open(os.path.join(run, 'in', place['file'] + '.txt'), encoding='utf-8') as f:
            body = json.load(f)['place']
        self.assertEqual([p['id'] for p in body['parts']], place['parts'])
        self.assertEqual(body['parts'][0]['profile']['bed'][0]['what'], 'dripping')

    def test_a_rolled_up_profile_is_stored_under_the_space_id_for_every_room(self):
        run, manifest = self.roll()
        os.makedirs(os.path.join(run, 'checked'))
        profile = {'bed': [{'kind': 'sound', 'what': 'echo', 'where': 'throughout', 'rooms': []}]}
        with open(os.path.join(run, 'checked', manifest['groups']['space:caves']['file'] + '.json'), 'w', encoding='utf-8') as f:
            json.dump({'group': 'space:caves', 'summary': 'caves', 'profile': profile, 'effects': []}, f)
        out = os.path.join(self.folder.name, 'out')
        rg.merge([run], out, '2026-12-09', rg.MODEL)
        with gzip.open(os.path.join(out, 'groups.jsonl.gz'), 'rt', encoding='utf-8') as f:
            line = json.loads(f.read())
        self.assertEqual((line['id'], line['parts'], line['reader']['prompt']),
                         ('space:caves', manifest['groups']['space:caves']['parts'], rg.ROLLUP_NAME))
        with open(os.path.join(out, 'index.json'), encoding='utf-8') as f:
            index = json.load(f)
        self.assertEqual(set(index), set(line['members']))
        self.assertTrue(all(rows == [['space:caves', 'member']] for rows in index.values()))


if __name__ == '__main__':
    unittest.main()
