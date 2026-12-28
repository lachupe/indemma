"""tools/room_reading.py on a made-up map: the area walk, the batches, --skip-done, the check of rr-3's rows, and
the per-area store. The readers themselves are not run here."""
import gzip
import io
import json
import os
import sys
import tempfile
import unittest
from contextlib import redirect_stdout

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
from bake.inputs import room_reading as rr  # noqa: E402
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'tools'))
import map_import  # noqa: E402


DEATHTRAP = '<loadflag>DEATHTRAP</loadflag>'


def room(i, name, desc, area, terrain, exits, x=0, flags=''):
    """`exits`: {direction: (target id, exit flags)}."""
    body = ''.join('<exit dir="%s"><to>%d</to>%s</exit>' % (d, t, ''.join('<exitflag>%s</exitflag>' % f for f in fl))
                   for d, (t, fl) in exits.items())
    return ('<room id="%d" server_id="%d" name="%s"><area>%s</area><terrain>%s</terrain><coord x="%d" y="0" z="0"/>'
            '<description>%s</description>%s%s</room>' % (i, 1000 + i, name, area, terrain, x, desc, flags, body))


def made_up_map(path):
    """A lane of six rooms of the Vale (four in the open, the hilltop a marked deathtrap, a hut and its cellar), a
    wood of two with RANDOM exits, and one room nobody mapped."""
    rooms = [
        room(1, 'A Lane', 'A dusty lane runs east between two hedges.', 'the Vale', 'ROAD',
             {'east': (2, ['EXIT', 'ROAD'])}, 0, '<sundeath>SUNDEATH</sundeath><light>LIT</light>'),
        room(2, 'A Lane by a Hut', 'The lane passes a small hut of grey stone to the north.', 'the Vale', 'ROAD',
             {'west': (1, ['EXIT']), 'east': (3, ['EXIT']), 'north': (5, ['EXIT', 'DOOR'])}, 1),
        room(3, 'A Ford', 'The lane wades through a shallow brook here.', 'the Vale', 'SHALLOW',
             {'west': (2, ['EXIT']), 'east': (4, ['EXIT'])}, 2),
        room(4, 'A Hilltop', 'You stand on the top of a bare hill. The fall to the east would kill you.', 'the Vale',
             'HILLS', {'west': (3, ['EXIT']), 'east': (7, ['EXIT'])}, 3, DEATHTRAP),
        room(5, 'Inside the Hut', 'A single room with a cold hearth. A trapdoor leads down.', 'the Vale', 'INDOORS',
             {'south': (2, ['EXIT', 'DOOR']), 'down': (6, ['EXIT'])}, 1),
        room(6, 'A Cellar', 'Barrels stand in the dark.', 'the Vale', 'INDOORS', {'up': (5, ['EXIT'])}, 1),
        room(7, 'In the Wood', 'Trees crowd close. You are lost.', 'the Wood', 'FOREST',
             {'west': (4, ['EXIT']), 'east': (8, ['EXIT', 'RANDOM'])}, 4),
        room(8, 'In the Wood', 'Trees crowd close, and every way looks the same.', 'the Wood', 'FOREST',
             {'west': (7, ['EXIT', 'RANDOM'])}, 5),
        room(9, '', '', 'the Wood', 'FOREST', {'west': (8, ['EXIT'])}, 6),
    ]
    with open(path, 'w', encoding='utf-8') as f:
        f.write('<map>%s</map>' % ''.join(rooms))
    return map_import.fresh_seed(path)


def feature_rows(*rows):
    return [list(r) for r in rows]


def a_reading(mm, keys, i, prompt='rr-4', **over):
    """A line a careful reader would write for room `i`, in rr-3's shape."""
    r = mm[i]
    quote = ' '.join(r['desc'].split()[:4])
    verdicts = {v: ['x', 'context'] for v in rr.VERDICTS}
    verdicts.update({'sky': ['open', 'implied', quote], 'up_a_tree': [False, 'context'], 'storey': [0, 'context'],
                     'maze': [False, 'context'], 'deathtrap': [rr.deathtrap(r), 'context'],
                     'indoors': [False, 'context']})
    out = {'key': keys[i], 'text_hash': rr.text_hash(mm, i),
           'reader': {'model': 'test-reader', 'prompt': prompt, 'date': '2026-10-02'}, 'name': r['name'],
           'summary': 'A place.', 'verdicts': verdicts,
           'features': feature_rows(['provenance', 'built_by', 'mannish', 'guess'],
                                    ['provenance', 'used_by', ['travellers'], 'guess'],
                                    ['provenance', 'state', 'worn', 'guess'],
                                    ['provenance', 'age', 'old', 'guess'],
                                    ['place', 'kind', 'road', 'stated', quote],
                                    ['lore', 'fact', 'Lanes are old.', 'lore', 'src:LotR I.3']),
           'exits': {rr.WORD[d]: {'kind': ['path', 'context'], 'vertical': ['level', 'context'],
                                  'mentioned': [False, 'stated']} for d in rr.exit_dirs(r)},
           'props': [], 'other': [], 'schema_wish': []}
    out.update(over)
    return out


def as_version(out_dir, prompt):
    """A run folder as an older prompt version wrote it (the readings it stamps carry that version)."""
    path = os.path.join(out_dir, 'batches.json')
    with open(path, encoding='utf-8') as f:
        manifest = json.load(f)
    manifest['prompt'] = prompt
    with open(path, 'w', encoding='utf-8') as f:
        json.dump(manifest, f)
    rr.manifest_of.__defaults__[0].clear()


def run(argv):
    buf = io.StringIO()
    with redirect_stdout(buf):
        code = rr.main(argv)
    return code, buf.getvalue()


class RoomReading(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        cls.map = os.path.join(cls.tmp.name, 'map.xml')
        cls.map = made_up_map(cls.map)
        cls.mm = rr.load(cls.map)
        cls.keys, cls.index = rr.by_key(cls.mm)

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def test_the_prompt_names_its_version_and_the_new_fields(self):
        self.assertRegex(rr.prompt_version(), r'^rr-\d+$')
        self.assertEqual(rr.prompt_version(), 'rr-6')
        text = rr.prompt_text()
        self.assertNotIn("the reader's prompt (", text)        # the maintainers' heading is not handed out
        for word in ('the four `provenance` rows', 'MUME has no fixed year', '["<group>", "<name>", <value>, "<basis>"', 'bearing', 'blocked', 'dead_end', 'landmark',
                     '"text": "<the words>"', 'cliff_height', 'severity', 'never "the lore card"', 'Hard facts: what you do NOT judge', 'OVERLOOKS', '3 to 6 words',
                     'the reading\'s main product', '`rises`', '`pos`', 'ambience', 'forage', 'drop_below', 'over_water'):
            self.assertIn(word, text, word)
        self.assertNotIn('<!-- elevation -->', text)
        example = json.loads([line for line in text.split('\n') if line.startswith('{"key":"fp:d2751eec3cb2"')][0])
        self.assertTrue(all(rr.is_row(row) for row in example['features']))
        self.assertTrue(rr.is_pos(example['verdicts']['pos']) and all(map(rr.is_rise, example['rises'])))
        # the supplement prompt says the same of the height and the scene, word for word
        short = rr.prompt_text(rr.SUPPLEMENT_PROMPT)
        for start, end in (('### Elevation', '### features'), ('### Scene rows', '### exits')):
            self.assertIn(text[text.index(start):text.index(end)].strip(), short)
        self.assertNotIn('{{', short)

    def test_an_exit_of_unknown_direction_is_left_out_of_the_pairing(self):
        mm = {1: dict(exs={'e': [2], '?': [3]}, xf={'e': set(), '?': set()}),
              2: dict(exs={'w': [1], '?': [1]}, xf={'w': set(), '?': set()}),
              3: dict(exs={'?': [1]}, xf={'?': set()})}
        self.assertEqual(rr.far_of(mm, 1, 'e', [2]), 2)
        self.assertEqual(rr.far_of(mm, 1, 'e', []), None)

    def test_cut_joins_a_small_tail(self):
        self.assertEqual([len(p) for p in rr.cut(list(range(44)), 20)], [20, 24])
        self.assertEqual([len(p) for p in rr.cut(list(range(50)), 20)], [20, 20, 10])
        self.assertEqual(rr.cut([], 20), [])

    def test_an_area_is_walked_from_its_best_connected_room(self):
        near = rr.neighbours(self.mm)
        order = rr.area_order(self.mm, rr.areas(self.mm)['the Vale'], near)
        self.assertEqual(order[0], 2)                           # the lane by the hut has three ways
        self.assertEqual(sorted(order), [1, 2, 3, 4, 5, 6])

    def test_plan_counts_outdoor_first_and_leaves_blank_rooms_out(self):
        rows = {row['area']: row for row in rr.plan_rows(self.mm, self.keys, self.index, 4, set())}
        vale, wood = rows['the Vale'], rows['the Wood']
        self.assertEqual((len(vale['outdoor']), len(vale['indoor']), vale['blank']), (4, 2, 0))
        self.assertEqual((vale['batches_outdoor'], vale['batches_indoor']), (1, 1))     # four rooms a batch
        self.assertEqual((len(wood['outdoor']), wood['blank']), (2, 1))
        code, out = run(['plan', '--map', self.map, '--batch', '4', '--lore', self.tmp.name])
        self.assertEqual(code, 0)
        self.assertIn('TOTAL (2 areas)', out)

    def test_prepare_all_writes_one_file_a_batch_and_skips_what_is_read(self):
        out_dir = os.path.join(self.tmp.name, 'run1')
        lore = os.path.join(self.tmp.name, 'lore')
        os.makedirs(lore, exist_ok=True)
        with open(os.path.join(lore, 'vale.md'), 'w', encoding='utf-8') as f:
            f.write('The Vale is a made-up place (src: nothing).')
        code, out = run(['prepare', '--map', self.map, '--area', 'all', '--all', '--out-dir', out_dir, '--batch', '4',
                         '--lore', lore])
        self.assertEqual(code, 0)
        with open(os.path.join(out_dir, 'batches.json'), encoding='utf-8') as f:
            manifest = json.load(f)
        names = [b['name'] for b in manifest['batches']]
        self.assertEqual(names, ['vale.o.001', 'wood.o.001', 'vale.i.001'])     # every area's outdoor rooms first
        self.assertEqual(sum(b['rooms'] for b in manifest['batches']), 8)        # the blank room is not read
        first = manifest['batches'][0]
        self.assertTrue(os.path.isabs(first['in']) and os.path.isabs(first['out']))
        with open(first['in'], encoding='utf-8') as f:
            text = f.read()
        self.assertIn('The Vale is a made-up place', text)
        self.assertIn('## Batch vale.o.001: 4 rooms', text)
        rooms = [json.loads(line) for line in text.split('\n') if line.startswith('{"key":"mume:')]
        self.assertEqual(len(rooms), 4)
        self.assertNotIn('to', rooms[0]['exits'][next(iter(rooms[0]['exits']))])  # a reader needs no target keys
        # A reader copies no hash (the pilot's readers miscopied two in five): the run folder keeps it and stamps it.
        self.assertNotIn('text_hash', rooms[0])
        self.assertEqual(manifest['text_hash'][rooms[0]['key']], rr.text_hash(self.mm, self.index[rooms[0]['key']]))
        answer = a_reading(self.mm, self.keys, self.index[rooms[0]['key']])
        answer['text_hash'] = 'miscopied'
        answer['features'].append(['life', 'mobs_seen', [{'who': 'a guard', 'role': 'guard'}], 'context'])
        line = json.dumps(answer, separators=(',', ':')).replace('{"who":"a guard","role":"guard"}',
                                                                 '{\\"who\\":\\"a guard\\",\\"role\\":\\"guard\\"}')
        self.assertRaises(ValueError, json.loads, line)                 # the slip a reader makes inside a list
        with open(first['out'], 'w', encoding='utf-8') as f:
            f.write(line + '\n')
        code, out = run(['check', '--map', self.map, '--prompt', 'rr-4', os.path.dirname(first['out'])])
        self.assertEqual(code, 0, out)
        self.assertIn("'lines mended': 1", out)
        code, out = run(['runner-args', out_dir, '--kinds', 'o', '--date', '2026-10-02'])
        self.assertEqual(json.loads(out.split('\n')[0])['batches'], [['wood.o.001', 2]])   # the written one is left out
        # Two rooms of the Vale are read already: they are left out of the next preparation.
        done = os.path.join(self.tmp.name, 'done')
        os.makedirs(done, exist_ok=True)
        with open(os.path.join(done, 'some.jsonl'), 'w', encoding='utf-8') as f:
            f.write(json.dumps(a_reading(self.mm, self.keys, 1)) + '\n')
            f.write(json.dumps(a_reading(self.mm, self.keys, 3)) + '\n')
            f.write(json.dumps(a_reading(self.mm, self.keys, 4, prompt='rr-2')) + '\n')   # an older prompt: not done
        out2 = os.path.join(self.tmp.name, 'run2')
        run(['prepare', '--map', self.map, '--area', 'the Vale', '--all', '--out-dir', out2, '--batch', '4',
             '--skip-done', done, '--lore', lore])
        with open(os.path.join(out2, 'batches.json'), encoding='utf-8') as f:
            second = json.load(f)
        self.assertEqual([(b['name'], b['rooms']) for b in second['batches']], [('vale.o.001', 2), ('vale.i.001', 2)])
        # A hand-picked set: only the listed rooms, cut by area.
        picked = os.path.join(self.tmp.name, 'picked.txt')
        with open(picked, 'w', encoding='utf-8') as f:
            f.write('\n'.join(self.keys[i] for i in (2, 6, 7)) + '\n')
        out3 = os.path.join(self.tmp.name, 'run3')
        run(['prepare', '--map', self.map, '--area', 'all', '--all', '--out-dir', out3, '--keys-file', picked,
             '--lore', lore])
        with open(os.path.join(out3, 'batches.json'), encoding='utf-8') as f:
            third = json.load(f)
        self.assertEqual([(b['name'], b['rooms']) for b in third['batches']],
                         [('wood.o.001', 2), ('vale.i.001', 1)])     # the Vale's one room rides with the Wood's
        self.assertEqual(third['batches'][0]['areas'], ['the Vale', 'the Wood'])
        with open(third['batches'][0]['in'], encoding='utf-8') as f:
            text = f.read()
        self.assertIn('## Lore card: the Vale', text)
        self.assertIn('## Lore card: the Wood', text)

    def test_check_reads_rows_and_is_strict_about_deathtraps_mazes_and_sources(self):
        lines = [
            a_reading(self.mm, self.keys, 1),
            # the deathtrap MMapper marks, copied: kept
            a_reading(self.mm, self.keys, 4),
            # the marked deathtrap denied: to read again
            a_reading(self.mm, self.keys, 4, verdicts=dict(a_reading(self.mm, self.keys, 4)['verdicts'],
                      deathtrap=[False, 'context'])),
            # a maze by its RANDOM exit
            a_reading(self.mm, self.keys, 8, verdicts=dict(a_reading(self.mm, self.keys, 8)['verdicts'],
                      maze=[True, 'context', 'exit:west'])),
            # a deathtrap MMapper does not mark, claimed with a quote: to read again (a reader never judges one)
            a_reading(self.mm, self.keys, 2, verdicts=dict(a_reading(self.mm, self.keys, 2)['verdicts'],
                      deathtrap=[True, 'stated', 'a small hut of grey stone'])),
            # a maze where nothing says so: to read again
            a_reading(self.mm, self.keys, 6, verdicts=dict(a_reading(self.mm, self.keys, 6)['verdicts'],
                      maze=[True, 'guess'])),
            # a source that is the card, a quote that is not in the text
            a_reading(self.mm, self.keys, 3, features=feature_rows(
                ['lore', 'fact', 'Brooks are wet.', 'lore', 'src:lore card'],
                ['water', 'kind', 'brook', 'stated', 'a roaring torrent of foam'])),
            # no provenance rows under rr-4, and one of the four missing: read again
            a_reading(self.mm, self.keys, 7, features=feature_rows(['place', 'kind', 'wood', 'guess'])),
            # nested features under rr-3 and later: the room is read again
            a_reading(self.mm, self.keys, 5, features={'place': {'kind': ['hut', 'stated', 'A single room']}}),
        ]
        path = os.path.join(self.tmp.name, 'lines.jsonl')
        with open(path, 'w', encoding='utf-8') as f:
            f.write(''.join(json.dumps(line) + '\n' for line in lines))
            f.write('{"key": "mume:1001", broken\n')
        failed = os.path.join(self.tmp.name, 'again.txt')
        code, out = run(['check', '--map', self.map, '--prompt', 'rr-4', '--failed', failed, path])
        self.assertEqual(code, 1)
        self.assertIn("'deathtrap true': 2", out)
        self.assertIn("'maze true': 2", out)
        self.assertIn("'maze true without a RANDOM exit or the words': 1", out)     # rr-4's own rules
        self.assertIn("restamp would, in the rr-4 lines: {'deathtrap set by the flag': 2, 'maze set by the RANDOM flag': 2}", out)
        self.assertIn("'a source that is the card or the prompt': 1", out)
        self.assertIn("'quotes not found': 1", out)
        self.assertIn("'lines that do not parse': 1", out)
        with open(failed, encoding='utf-8') as f:
            again = f.read()
        self.assertIn('%s\tfeatures are not rows' % self.keys[5], again)
        self.assertIn('%s\tprovenance missing: age, built_by, state, used_by' % self.keys[7], again)
        self.assertIn("%s\tdeathtrap differs from MMapper's flag" % self.keys[2], again)
        self.assertEqual(again.count(self.keys[4] + '\t'), 1)       # the denial, not the copy
        self.assertIn('%s\tmaze true without a RANDOM exit or the words' % self.keys[6], again)
        # the batch record carries the mark, and the exit into the deathtrap says so
        self.assertTrue(rr.record(self.mm, self.keys, 4, lean=True)['deathtrap'])
        self.assertNotIn('deathtrap', rr.record(self.mm, self.keys, 3, lean=True))
        self.assertTrue(rr.record(self.mm, self.keys, 3, lean=True)['exits']['east']['to_deathtrap'])

    def test_store_keeps_good_lines_per_area_gzipped_and_the_same_bytes_twice(self):
        src = os.path.join(self.tmp.name, 'outs')
        os.makedirs(src, exist_ok=True)
        with open(os.path.join(src, 'vale.o.001.jsonl'), 'w', encoding='utf-8') as f:
            for i in (3, 1):
                f.write(json.dumps(a_reading(self.mm, self.keys, i)) + '\n')
            stale = a_reading(self.mm, self.keys, 2)
            stale['text_hash'] = '000000000000'
            f.write(json.dumps(stale) + '\n')
        with open(os.path.join(src, 'wood.o.001.jsonl'), 'w', encoding='utf-8') as f:
            f.write(json.dumps(a_reading(self.mm, self.keys, 7)) + json.dumps(a_reading(self.mm, self.keys, 8)) + '\n')
        store = os.path.join(self.tmp.name, 'readings')
        failed = os.path.join(self.tmp.name, 'refused.txt')
        code, out = run(['store', '--map', self.map, '--out-dir', store, '--prompt', 'rr-4', '--failed', failed, src])
        self.assertEqual(code, 0)
        self.assertIn('4 readings kept in 2 areas', out)
        self.assertIn('1 lines mended', out)
        with gzip.open(os.path.join(store, 'vale.jsonl.gz'), 'rt', encoding='utf-8') as f:
            kept = [json.loads(line)['key'] for line in f]
        self.assertEqual(kept, sorted([self.keys[1], self.keys[3]]))
        with open(failed, encoding='utf-8') as f:
            self.assertIn('%s\tstale text hash' % self.keys[2], f.read())
        with open(os.path.join(store, 'vale.jsonl.gz'), 'rb') as f:
            first = f.read()
        run(['store', '--map', self.map, '--out-dir', store, '--prompt', 'rr-4', src])
        with open(os.path.join(store, 'vale.jsonl.gz'), 'rb') as f:
            self.assertEqual(f.read(), first)
        with open(os.path.join(store, 'index.json'), encoding='utf-8') as f:
            index = json.load(f)
        self.assertEqual(index['rooms'], 4)
        self.assertEqual(index['areas']['wood']['prompts'], {'rr-4': 2})
        # what is stored counts as read
        done = rr.done_keys(self.mm, self.index, [store], 'rr-4')
        self.assertEqual(done, {self.keys[i] for i in (1, 3, 7, 8)})
        code, out = run(['stale', '--map', self.map, store])
        self.assertIn('0 stale', out)

    def test_rr5_takes_the_hard_facts_from_the_flags(self):
        """The reader of rr-5 writes no maze, deathtrap, name, hash or reader, and only the exits the text speaks
        of; the tool stamps the facts and drops what contradicts the flags."""
        def lean(i, **over):
            full = a_reading(self.mm, self.keys, i)
            verdicts = {k: v for k, v in full['verdicts'].items() if k not in ('maze', 'deathtrap')}
            out = {'key': full['key'], 'summary': 'A place.', 'verdicts': verdicts, 'features': full['features'],
                   'exits': {}}
            out.update(over)
            return out
        out_dir = os.path.join(self.tmp.name, 'run5')
        run(['prepare', '--map', self.map, '--area', 'all', '--all', '--out-dir', out_dir, '--batch', '4',
             '--lore', self.tmp.name])
        as_version(out_dir, 'rr-5')
        lane = lean(1, exits={'east': {'kind': ['lane', 'stated', 'A dusty lane runs'], 'hidden': [True, 'guess'],
                                       'door': [{'look': 'oak'}, 'guess']},
                              'up': {'kind': ['climb', 'guess']}})
        lane['verdicts']['sky'] = ['canopy', 'guess']               # the sun reaches it: the flag says open
        lane['verdicts']['light'] = ['dark', 'guess']               # the flag says lit
        lane['features'] = lane['features'] + feature_rows(['services', 'stable', True, 'stated', 'A dusty lane runs'],
                                                           ['hazard', 'deathtrap_hint', 'east', 'guess'])
        lane['props'] = [{'kind': 'hedge', 'what': 'two hedges', 'where': 'both sides', 'e': 'between two hedges'}]
        hilltop, wood = lean(4), lean(8)
        with open(os.path.join(out_dir, 'out', 'vale.o.001.jsonl'), 'w', encoding='utf-8') as f:
            f.write(''.join(json.dumps(r) + '\n' for r in (lane, hilltop, wood)))
        code, out = run(['check', '--map', self.map, os.path.join(out_dir, 'out')])
        self.assertEqual(code, 0, out)
        for counted in ('sky set open by the sun flag', 'light set lit by the flag',
                        'a service without its mob flag dropped', 'a door without the DOOR flag dropped',
                        'an exit the map does not have dropped', 'a deathtrap hint dropped'):
            self.assertIn("'%s': 1" % counted, out)
        self.assertNotIn('quotes not found', out)                   # a prop's `e` is one string
        store = os.path.join(self.tmp.name, 'readings5')
        code, out = run(['store', '--map', self.map, '--out-dir', store, os.path.join(out_dir, 'out')])
        self.assertIn('3 readings kept in 2 areas', out)
        kept = {}
        for name in ('vale', 'wood'):
            with gzip.open(os.path.join(store, name + '.jsonl.gz'), 'rt', encoding='utf-8') as f:
                kept.update((r['key'], r) for r in map(json.loads, f))
        lane, hilltop, wood = (kept[self.keys[i]] for i in (1, 4, 8))
        self.assertEqual(list(lane)[:4], ['key', 'text_hash', 'reader', 'name'])
        self.assertEqual(lane['reader']['prompt'], 'rr-5')
        self.assertEqual(lane['name'], 'A Lane')
        self.assertEqual(lane['verdicts']['sky'], ['open', 'context', 'flag:SUNDEATH'])
        self.assertEqual(lane['verdicts']['light'][0], 'lit')
        self.assertEqual(lane['verdicts']['maze'], [False, 'context'])
        self.assertEqual(list(lane['exits']), ['east'])
        self.assertEqual(list(lane['exits']['east']), ['kind'])
        self.assertFalse([row for row in lane['features'] if row[0] in ('services', 'hazard')])
        self.assertEqual(hilltop['verdicts']['deathtrap'], [True, 'context', 'flag:DEATHTRAP'])
        self.assertEqual(wood['verdicts']['maze'], [True, 'context', 'exit:west'])
        # rr-4's readings still count as read; a reading older than --since does not
        self.assertEqual(len(rr.done_keys(self.mm, self.index, [store], 'rr-4')), 3)
        self.assertEqual(len(rr.done_keys(self.mm, self.index, [store], 'rr-6')), 0)

    def rr6_line(self, i, **over):
        """What an rr-6 reader writes for room `i`: the ten verdicts (with `pos`), `rises`, the rows."""
        full = a_reading(self.mm, self.keys, i)
        verdicts = {k: v for k, v in full['verdicts'].items() if k not in ('maze', 'deathtrap')}
        verdicts['pos'] = [[0.1, 'valley'], 'context', 'near:all ROAD']
        out = {'key': full['key'], 'summary': 'A place.', 'verdicts': verdicts, 'rises': [['*', '=', 'context', 'near:all ROAD']],
               'features': full['features'], 'exits': {}}
        out.update(over)
        return out

    def test_rr6_keeps_the_cover_as_a_look_grades_the_ways_and_keeps_the_scene_rows_sparse(self):
        out_dir = os.path.join(self.tmp.name, 'run6')
        run(['prepare', '--map', self.map, '--area', 'all', '--all', '--out-dir', out_dir, '--batch', '4',
             '--lore', self.tmp.name])
        with open(os.path.join(out_dir, 'batches.json'), encoding='utf-8') as f:
            first = json.load(f)['batches'][0]
        with open(first['in'], encoding='utf-8') as f:
            rooms = {r['key']: r for r in (json.loads(x) for x in f.read().split('\n') if x.startswith('{"key":"mume:'))}
        hut_lane = rooms[self.keys[2]]['exits']
        self.assertEqual(hut_lane['west']['to_head'], 'A dusty lane runs east between two hedges.')
        self.assertEqual(hut_lane['north']['to_climbs'], 'd')          # the hut has a way down
        lane = self.rr6_line(1, rises=[['east', '+', 'stated', 'A dusty lane runs'], ['down', '-', 'guess'],
                                       ['*', '=', 'context', 'near:all ROAD'], ['east', 'up', 'guess']])
        lane['verdicts']['sky'] = ['canopy', 'implied', 'between two hedges']     # under SUNDEATH: a look
        lane['features'] = lane['features'] + feature_rows(
            ['ambience', 'fog', {'kind': 'mist', 'density': 'thick', 'where': 'ground'}, 'stated', 'A dusty lane runs'],
            ['ambience', 'sound', {'source': 'birds'}, 'guess'],                  # not from the text: dropped
            ['ambience', 'particles', 'glitter', 'implied', 'A dusty lane runs'],  # off the list: counted, kept
            ['services', 'herbs', 'blackberries to pick', 'stated', 'between two hedges'],
            ['blocked', 'north', 'hedge', 'stated', 'between two hedges'],
            ['water', 'kind', 'waterfall', 'stated', 'A dusty lane runs'])      # a feature, not a kind: moved
        hut = self.rr6_line(2, rises=[['north', '=', 'context', 'exit:north'], ['east', '-', 'context', 'near:A Ford']])
        ford = self.rr6_line(3, rises=[['west', '+', 'context', 'near:A Lane by a Hut'], ['east', '+', 'context', 'near:A Hilltop']])
        ford['verdicts']['pos'] = [[0.0, 'river'], 'context', 'near:A Hilltop']
        hilltop = self.rr6_line(4, rises=[['west', '-', 'context', 'near:A Ford']])
        hilltop['verdicts']['pos'] = [[1.0, 'peak'], 'stated', 'the top of a bare']
        nopos = self.rr6_line(8)
        del nopos['verdicts']['pos']
        with open(first['out'], 'w', encoding='utf-8') as f:
            f.write(''.join(json.dumps(r) + '\n' for r in (lane, hut, ford, hilltop)))
        with open(first['out'].replace('.jsonl', '.part2.jsonl'), 'w', encoding='utf-8') as f:
            f.write(json.dumps(nopos) + '\n')
        code, out = run(['check', '--map', self.map, os.path.dirname(first['out'])])
        self.assertEqual(code, 1)
        self.assertIn('%s: pos missing or malformed' % self.keys[8], out)
        for counted in ("'sky set open by the sun flag': 1", '"the reader\'s cover kept as a look": 1',
                        "'a sparse row not from the text dropped': 1", "'a service without its mob flag kept as forage': 1",
                        "'a waterfall written as a water kind moved to water.feature': 1",
                        "'a rise that is malformed or names no exit dropped': 2", "'exit pairs that agree': 2",
                        "'elevation context': 5", "'pos stated': 1", "'ambience.fog': 1", "'blocked': 1",
                        "'forage': 1", "'light.look': 1", "'ambience.particles glitter': 1"):
            self.assertIn(counted, out)
        self.assertNotIn('both climb', out)
        store = os.path.join(self.tmp.name, 'readings6')
        run(['store', '--map', self.map, '--out-dir', store, os.path.join(out_dir, 'out')])
        with gzip.open(os.path.join(store, 'vale.jsonl.gz'), 'rt', encoding='utf-8') as f:
            kept = {r['key']: r for r in map(json.loads, f)}
        lane = kept[self.keys[1]]
        self.assertEqual(lane['verdicts']['sky'], ['open', 'context', 'flag:SUNDEATH'])
        self.assertIn(['light', 'look', {'cover': 'canopy'}, 'implied', 'between two hedges'], lane['features'])
        self.assertIn(['forage', 'herbs', 'blackberries to pick', 'stated', 'between two hedges'], lane['features'])
        self.assertEqual([row[0] for row in lane['rises']], ['east', '*'])
        self.assertFalse([row for row in lane['features'] if row[:2] == ['ambience', 'sound']])

    def test_restamp_writes_the_facts_into_rr4_readings(self):
        store = os.path.join(self.tmp.name, 'restamp')
        os.makedirs(store, exist_ok=True)
        lane = a_reading(self.mm, self.keys, 1)
        lane['verdicts']['sky'] = ['canopy', 'implied', 'between two hedges']
        lane['features'].append(['services', 'herb', 'heather', 'stated', 'between two hedges'])
        lane['features'].append(['services', 'stable', 'mounts for hire', 'guess'])
        cellar = a_reading(self.mm, self.keys, 6, verdicts=dict(a_reading(self.mm, self.keys, 6)['verdicts'],
                           maze=[True, 'stated', 'Barrels stand in the dark.']))     # no RANDOM exit
        five = dict(a_reading(self.mm, self.keys, 3, prompt='rr-5'))
        five['verdicts']['sky'] = ['canopy', 'implied', 'The lane wades through']   # rr-5 is left as it is
        rr.write_gz(os.path.join(store, 'vale.jsonl.gz'), [rr.dumped(r) for r in (lane, five, cellar)])
        code, out = run(['restamp', '--map', self.map, '--dir', store])
        self.assertEqual(code, 0, out)
        before = out.split('contradictions before: ')[1].split('\n')[0]
        for counted in ("'readings with a contradiction': 2", "'sky not open with SUNDEATH': 1",
                        "'services without a mob flag': 1", "'maze without RANDOM': 1"):
            self.assertIn(counted, before)
        self.assertIn("contradictions after: {}", out)
        with gzip.open(os.path.join(store, 'vale.jsonl.gz'), 'rt', encoding='utf-8') as f:
            got = {r['key']: r for r in map(json.loads, f)}
        lane = got[self.keys[1]]
        self.assertEqual(lane['verdicts']['sky'], ['open', 'context', 'flag:SUNDEATH'])
        self.assertIn(['light', 'look', {'cover': 'canopy'}, 'implied', 'between two hedges'], lane['features'])
        self.assertIn(['forage', 'herb', 'heather', 'stated', 'between two hedges'], lane['features'])
        self.assertFalse([row for row in lane['features'] if row[0] == 'services'])
        self.assertEqual(lane['reader']['stamped'], rr.prompt_version())
        self.assertEqual(set(lane['exits']), {'east'})              # rr-4's exits stay complete
        self.assertEqual(got[self.keys[3]]['verdicts']['sky'][0], 'canopy')
        self.assertEqual(rr.must_reread(self.mm, self.index, lane), '')
        code, out = run(['restamp', '--map', self.map, '--dir', store])
        self.assertIn("'readings changed': 0", out)                  # a second run changes nothing

    def test_the_supplement_takes_its_height_and_scene_into_the_stored_reading(self):
        store = os.path.join(self.tmp.name, 'elevstore')
        os.makedirs(store, exist_ok=True)
        lines = []
        for i in (1, 2, 3, 4):
            r = a_reading(self.mm, self.keys, i, prompt='rr-5')
            r['verdicts']['elevation'] = ['level', 'guess'] if i != 4 else ['peak', 'stated', 'the top of a bare']
            r['verdicts']['landform'] = ['summit', 'stated', 'the top of a bare']
            lines.append(r)
        rr.write_gz(os.path.join(store, 'vale.jsonl.gz'), [rr.dumped(r) for r in lines])
        out_dir = os.path.join(self.tmp.name, 'elev')
        code, out = run(['prepare', '--map', self.map, '--supplement', '--from', store, '--out-dir', out_dir,
                         '--lore', self.tmp.name])
        self.assertIn('1 supplement batches, 4 rooms', out)
        with open(os.path.join(out_dir, 'batches.json'), encoding='utf-8') as f:
            manifest = json.load(f)
        b = manifest['batches'][0]
        self.assertEqual((manifest['mode'], b['name'], b['kind']), ('supplement', 'supp.vale.001', 'supplement'))
        with open(b['in'], encoding='utf-8') as f:
            text = f.read()
        self.assertIn('### Elevation: the room', text)
        self.assertIn('### Scene rows', text)
        rooms = {r['key']: r for r in (json.loads(x) for x in text.split('\n') if x.startswith('{"key":"mume:'))}
        ford = rooms[self.keys[3]]
        self.assertEqual(ford['exits']['east']['to_elev'], ['peak', 'summit'])
        self.assertNotIn('flags', ford)
        code, out = run(['runner-args', out_dir, '--date', '2026-10-02'])
        self.assertEqual(json.loads(out.split('\n')[0])['partsOver'], 400)
        self.assertEqual(json.loads(out.split('\n')[0])['batches'], [['supp.vale.001', 4]])
        answers = [{'key': self.keys[3], 'elevation': ['low', 'context', 'near:A Hilltop'],
                    'pos': [[0.0, 'river'], 'implied', 'wades through a shallow brook'],
                    'rises': [['east', '+', 'context', 'near:A Hilltop'], ['up', '+', 'guess'], ['northeast', '-', 'stated', 'wades through a shallow brook']],
                    'features': [['water', 'current', 'slow', 'implied', 'wades through a shallow brook'],
                                 ['ambience', 'sound', {'source': 'water'}, 'guess'],
                                 ['place', 'kind', 'ford', 'stated', 'wades through a shallow brook']]},
                   {'key': self.keys[1], 'elevation': ['level', 'context', 'near:all ROAD']}]     # no pos
        with open(b['out'], 'w', encoding='utf-8') as f:
            f.write(''.join(json.dumps(r) + '\n' for r in answers))
        code, out = run(['check', '--map', self.map, os.path.dirname(b['out'])])
        self.assertIn('%s: elevation or pos missing or malformed' % self.keys[1], out)
        self.assertIn("'a rise that is malformed or names no exit dropped': 1", out)
        self.assertIn("'a supplement row that is not a scene row dropped': 1", out)
        self.assertIn("'a sparse row not from the text dropped': 1", out)
        self.assertIn("'elevation context': 2", out)
        code, out = run(['store', '--map', self.map, '--out-dir', store, os.path.dirname(b['out'])])
        self.assertIn('1 supplements taken into their stored readings', out)
        with gzip.open(os.path.join(store, 'vale.jsonl.gz'), 'rt', encoding='utf-8') as f:
            got = {r['key']: r for r in map(json.loads, f)}
        ford = got[self.keys[3]]
        self.assertEqual(ford['verdicts']['elevation'], ['low', 'context', 'near:A Hilltop'])
        self.assertEqual(ford['rises'], [['east', '+', 'context', 'near:A Hilltop'],
                                         ['northeast', '-', 'stated', 'wades through a shallow brook']])
        self.assertEqual((ford['reader']['prompt'], ford['reader']['supplement']['prompt']), ('rr-5', rr.prompt_version()))
        self.assertIn(['water', 'current', 'slow', 'implied', 'wades through a shallow brook'], ford['features'])
        self.assertEqual(sum(1 for row in ford['features'] if row[:2] == ['place', 'kind']), 1)   # the old row kept
        self.assertEqual(rr.must_reread(self.mm, self.index, ford), '')
        self.assertEqual(got[self.keys[1]]['verdicts']['elevation'], ['level', 'guess'])     # refused: kept as it was
        # once re-read, a room is not prepared again
        code, out = run(['prepare', '--map', self.map, '--supplement', '--from', store, '--out-dir', out_dir + '2',
                         '--lore', self.tmp.name])
        self.assertIn('3 rooms', out)

    def test_the_zone_pass_solves_heights_and_flags_a_room_against_its_neighbours(self):
        lines = {i: self.rr6_line(i) for i in (1, 2, 3, 4)}
        lines[1]['rises'] = [['east', '=', 'stated', 'A dusty lane runs']]
        lines[2]['rises'] = [['west', '=', 'context', 'near:A Lane'], ['east', '-', 'context', 'near:A Ford']]
        lines[3]['rises'] = [['west', '+', 'context', 'near:A Lane by a Hut'], ['east', '++', 'stated', 'wades through a shallow brook']]
        lines[4]['rises'] = [['west', '--', 'stated', 'the top of a bare']]
        lines[4]['verdicts']['elevation'] = ['peak', 'stated', 'the top of a bare']
        lines[3]['verdicts']['elevation'] = ['high', 'guess']        # the land puts it lowest of all: flagged
        heights, census = rr.zone_heights(self.mm, self.keys, self.index, {self.keys[i]: r for i, r in lines.items()})
        h = {i: heights[self.keys[i]]['h'] for i in lines}
        self.assertLess(h[3], h[2])
        self.assertGreater(h[4], h[2] + 3)
        self.assertEqual(census['rooms'], 4)
        self.assertEqual(heights[self.keys[4]]['flags'], [])
        self.assertEqual(heights[self.keys[3]]['flags'], ['read high, lower than every neighbour'])
        path = os.path.join(self.tmp.name, 'zone.jsonl')
        with open(path, 'w', encoding='utf-8') as f:
            f.write(''.join(json.dumps(dict(r, reader={'prompt': 'rr-6'})) + '\n' for r in lines.values()))
        code, out = run(['zone', '--map', self.map, '--out', os.path.join(self.tmp.name, 'zone.json'), path])
        self.assertEqual(code, 0)
        self.assertIn('vale: 4 rooms, 1 flagged', out)

    def test_the_sides_prompt_names_its_version_and_its_example_keeps_the_rules(self):
        self.assertEqual(rr.prompt_version(rr.SIDES_PROMPT), 'sd-2')
        self.assertEqual(rr.prompt_version(), 'rr-6')                   # the room reading's prompt is not touched
        text = rr.prompt_text(rr.SIDES_PROMPT)
        self.assertNotIn('the sides prompt (', text)                    # the maintainers' heading is not handed out
        for word in ('MUST CONTAIN THE WORD', 'OVERLOOKS', 'do not write the row', '`self.around`', 'never guess it'):
            self.assertIn(word, text, word)
        for word in rr.SIDE_KINDS + rr.SIDE_WHERE + rr.SIDE_WAYS + rr.SELF_ON:
            self.assertIn('`%s`' % word, text, word)                    # the prompt and the tool share the words
        example = json.loads([line for line in text.split('\n') if line.startswith('{"key":"fp:000000000000"')][0])
        self.assertTrue(rr.is_sides(example))
        census = rr.collections.Counter()
        rows = [rr.side_shape(row, census) for row in example['sides']]
        self.assertEqual([why for _, why in rows], [''] * 5)
        self.assertFalse(census)                                        # nothing mended
        for row, _ in rows:
            self.assertTrue(rr.says_side(rr.fold(row['quote']), row['side']), row)
            self.assertLessEqual(len(row['quote'].split()), 12)
        self.assertEqual(rows[4][0]['word'], 'peaks')
        self.assertIn(example['self']['on'], rr.SELF_ON)
        for word in rr.FEATURE_KINDS:                                    # sd-2: the land's features
            self.assertIn('`%s`' % word, text, word)
        self.assertTrue(example['features'])
        self.assertTrue(all(f['kind'] in rr.FEATURE_KINDS and f['where'] in rr.SIDE_WHERE for f in example['features']))

    def test_a_side_is_named_by_its_word_and_a_way_by_its_door_or_its_far_room(self):
        self.assertEqual([rr.side_name(w) for w in ('North', 'ne', 'south-west', 'U', 'left', None)],
                         ['north', 'northeast', 'southwest', 'up', None, None])
        self.assertTrue(rr.says_side('the eastern cliff', 'east'))
        self.assertFalse(rr.says_side('at least a beast', 'east'))
        self.assertTrue(rr.says_side('to the south-west', 'southwest'))
        self.assertTrue(rr.says_side('to the northeast', 'east'))
        self.assertFalse(rr.says_side('to the north', 'northeast'))
        self.assertTrue(rr.says_side('a rope hangs from above', 'up'))
        self.assertTrue(rr.says_side('the path descends steeply', 'down'))
        words = rr.way_words(self.mm, self.mm[2])                       # the lane by the hut: the rooms it reaches
        self.assertEqual(words, {'lane', 'ford', 'inside the hut'})
        self.assertTrue(rr.says_a_direction('wades on to a ford', words))
        self.assertFalse(rr.says_a_direction('a small hut of grey stone', words))

    def test_the_sides_supplement_is_prepared_checked_and_stored_apart(self):
        picked = os.path.join(self.tmp.name, 'sides.keys')
        with open(picked, 'w', encoding='utf-8') as f:
            f.write('\n'.join(self.keys[i] for i in (1, 2, 4, 7)) + '\n')
        out_dir = os.path.join(self.tmp.name, 'sides-run')
        code, out = run(['prepare', '--map', self.map, '--sides', '--area', 'all', '--all', '--keys-file', picked,
                         '--out-dir', out_dir])
        self.assertEqual(code, 0)
        self.assertIn('1 sides batches, 4 rooms (0 read already', out)
        with open(os.path.join(out_dir, 'batches.json'), encoding='utf-8') as f:
            manifest = json.load(f)
        b = manifest['batches'][0]
        self.assertEqual((manifest['mode'], manifest['prompt'], manifest['batch']), ('sides', 'sd-2', 80))
        self.assertEqual((b['name'], b['kind'], b['rooms'], b['areas']), ('sides.001', 'sides', 4, ['the Vale', 'the Wood']))
        with open(b['in'], encoding='utf-8') as f:
            text = f.read()
        self.assertIn('what the room\nITSELF stands on', text)              # the sides prompt, not the room reading's
        self.assertNotIn('Lore card', text)
        self.assertNotIn('provenance', text)
        self.assertIn('## Batch sides.001: 4 rooms', text)
        rooms = [json.loads(line) for line in text.split('\n') if line.startswith('{"key":"mume:')]
        self.assertEqual([r['key'] for r in rooms], [self.keys[i] for i in (2, 1, 4, 7)])   # each area's walk
        self.assertNotIn('text_hash', rooms[0])
        self.assertEqual(rooms[0]['exits']['west']['to_head'], 'A dusty lane runs east between two hedges.')
        code, out = run(['runner-args', out_dir, '--date', '2026-10-02'])
        args = json.loads(out.split('\n')[0])
        self.assertEqual(args['batches'], [['sides.001', 4]])
        self.assertNotIn('partsOver', args)                                 # the runner's own rule: parts over 45 rooms

        def side(name, quote, **over):
            row = {'side': name, 'kind': 'open', 'sense': None, 'where': 'here', 'way': 'toward', 'basis': 'stated',
                   'quote': quote}
            row.update(over)
            return row
        hut = {'key': self.keys[2], 'sides': [
            side('North', 'hut of grey stone to the north', kind='built', where='next', rock='grey stone'),
            side('east', 'a small hut of grey stone'),                      # no direction in the quote: dropped
            side('west', 'a towering cliff to the west'),                   # not in the text: dropped
            side('sideways', 'The lane passes a small hut'),                # no side: dropped
            side('south', 'to the north', way='around')],                   # a way off the list: dropped
            'self': {'on': 'level', 'slopes': None, 'around': None, 'basis': 'context', 'quote': None}}
        hilltop = {'key': self.keys[4], 'sides': [
            side('east', 'The fall to the east would kill', kind='precipice', sense='down', way='climbs',
                 height='would kill you'),
            side('west', 'The fall to the east would kill', kind='slope', sense='down', basis='implied')],
            'self': {'on': 'summit', 'slopes': 'e', 'around': 'a bare hill', 'basis': 'stated',
                     'quote': 'the top of a bare hill'},
            'features': [{'kind': 'outcrop', 'side': None, 'where': 'here', 'count': 'one', 'size': 'bare',
                          'basis': 'stated', 'quote': 'the top of a bare hill'},
                         {'kind': 'menhir', 'side': 'E', 'where': 'next', 'count': 'few', 'basis': 'implied',
                          'quote': 'The fall to the east would kill'},          # off the list: kept as other
                         {'kind': 'spire', 'side': None, 'where': 'here', 'count': 'one', 'basis': 'stated',
                          'quote': 'a tall spire of rock'},                     # not in the text: dropped
                         {'kind': 'arch', 'side': None, 'where': 'beyond', 'count': 'one', 'basis': 'stated',
                          'quote': 'the top of a bare hill'}]}                  # where off the list: dropped
        wood = {'key': self.keys[7], 'self': {'on': 'hollow', 'basis': 'stated', 'quote': 'a deep dark hollow'}}
        lane = {'key': self.keys[1], 'sides': []}                           # no self: to read again
        with open(b['out'], 'w', encoding='utf-8') as f:
            f.write(''.join(json.dumps(r) + '\n' for r in (hut, hilltop)))
        with open(b['out'].replace('.jsonl', '.part2.jsonl'), 'w', encoding='utf-8') as f:
            f.write(json.dumps(wood) + json.dumps(lane) + '\n')             # two lines run together
        failed = os.path.join(self.tmp.name, 'sides-again.txt')
        code, out = run(['check', '--map', self.map, '--prompt', 'sd-2', '--failed', failed, os.path.join(out_dir, 'out')])
        self.assertEqual(code, 1)
        self.assertIn('sides: 4 lines, 3 rooms kept, 1 to read again; 3 side rows kept of 7 written, 1.00 a room', out)
        for counted in ("'quote not found in the text': 1", "'quote without a direction': 1",
                        "'the side is no direction': 1", "'way off the list': 1",
                        "'a kind off the list kept as other': 1", "'an `on` off the list kept as other': 1",
                        "'a self row whose quote is not in the text set to a guess': 1",
                        "\"the quote names another direction than the row's side\": 1",
                        "'without a side row': 1", "'built': 1", "'summit': 1",
                        "'that lost a row to the rules': 1", "'with a height': 1", "'lines mended': 1"):
            self.assertIn(counted, out, counted)
        self.assertNotIn('height across exits', out)                        # no room reading's census for a sides run
        self.assertIn('sides, not kept: %s west: "a towering cliff to the west"' % self.keys[2], out)
        with open(failed, encoding='utf-8') as f:
            self.assertEqual(f.read(), '%s\tself missing or malformed\n' % self.keys[1])
        store = os.path.join(self.tmp.name, 'sides-store')
        code, out = run(['store', '--map', self.map, '--out-dir', store, os.path.join(out_dir, 'out')])
        self.assertEqual(code, 0)
        self.assertIn('3 sides readings kept in 2 areas', out)
        self.assertIn('0 readings kept in 0 areas', out)
        self.assertEqual(sorted(os.listdir(store)), ['sides'])              # nothing among the room readings
        self.assertEqual(sorted(os.listdir(os.path.join(store, 'sides'))), ['index.json', 'vale.jsonl.gz', 'wood.jsonl.gz'])
        with gzip.open(os.path.join(store, 'sides', 'vale.jsonl.gz'), 'rt', encoding='utf-8') as f:
            kept = {r['key']: r for r in map(json.loads, f)}
        hut, hilltop = kept[self.keys[2]], kept[self.keys[4]]
        self.assertEqual(list(hut), ['key', 'text_hash', 'reader', 'name', 'sides', 'self'])
        self.assertEqual((hut['text_hash'], hut['reader']['prompt'], hut['name']),
                         (rr.text_hash(self.mm, 2), 'sd-2', 'A Lane by a Hut'))
        self.assertEqual(hut['sides'], [{'side': 'north', 'kind': 'built', 'sense': None, 'where': 'next', 'way': 'toward',
                                         'height': None, 'rock': 'grey stone', 'basis': 'stated',
                                         'quote': 'hut of grey stone to the north'}])
        self.assertEqual([(r['side'], r['kind'], r.get('word')) for r in hilltop['sides']],
                         [('east', 'other', 'precipice'), ('west', 'slope', None)])
        self.assertEqual(hilltop['features'], [
            {'kind': 'outcrop', 'side': None, 'where': 'here', 'count': 'one', 'size': 'bare', 'look': None,
             'basis': 'stated', 'quote': 'the top of a bare hill'},
            {'kind': 'other', 'word': 'menhir', 'side': 'east', 'where': 'next', 'count': 'few', 'size': None, 'look': None,
             'basis': 'implied', 'quote': 'The fall to the east would kill'}])
        self.assertEqual(hilltop['self'], {'on': 'summit', 'slopes': 'east', 'around': 'a bare hill', 'basis': 'stated',
                                           'quote': 'the top of a bare hill'})
        with gzip.open(os.path.join(store, 'sides', 'wood.jsonl.gz'), 'rt', encoding='utf-8') as f:
            wood = json.loads(f.read())
        self.assertEqual(wood['self'], {'on': 'other', 'word': 'hollow', 'slopes': None, 'around': None,
                                        'basis': 'guess', 'quote': None})
        with open(os.path.join(store, 'sides', 'index.json'), encoding='utf-8') as f:
            index = json.load(f)
        self.assertEqual((index['prompt'], index['rooms'], index['areas']['vale']['prompts']), ('sd-2', 3, {'sd-2': 2}))
        with open(os.path.join(store, 'sides', 'vale.jsonl.gz'), 'rb') as f:
            first = f.read()
        run(['store', '--map', self.map, '--out-dir', store, os.path.join(out_dir, 'out')])
        with open(os.path.join(store, 'sides', 'vale.jsonl.gz'), 'rb') as f:
            self.assertEqual(f.read(), first)                               # the same bytes twice
        # a stored sides reading is no room reading, and the other way round
        self.assertEqual(rr.done_keys(self.mm, self.index, [store, os.path.join(store, 'sides')], 'rr-4'), set())
        self.assertEqual(rr.sides_done(self.mm, self.index, [store]), {self.keys[i] for i in (2, 4, 7)})
        self.assertEqual(rr.sides_done(self.mm, self.index, [os.path.join(store, 'not-there-yet')]), set())
        code, out = run(['stale', '--map', self.map, os.path.join(store, 'sides')])
        self.assertIn('0 stale', out)
        for done in (store, os.path.join(store, 'sides')):                  # --skip-done takes either folder
            code, out = run(['prepare', '--map', self.map, '--sides', '--only', 'outdoor', '--skip-done', done,
                             '--out-dir', out_dir + '2'])
            self.assertIn('1 sides batches, 3 rooms (3 read already', out)   # the lane, the ford, the far wood

    def test_keys_writes_a_blocks_rooms_and_those_not_read(self):
        match = os.path.join(self.tmp.name, 'match.json')
        with open(match, 'w', encoding='utf-8') as f:
            json.dump({'areas': {'hill-block': {'mask': [self.keys[i] for i in (1, 3, 4, 5, 9)] + ['mume:gone']},
                                 'draft': {'mask': []}}}, f)
        out = os.path.join(self.tmp.name, 'block.keys')
        code, said = run(['keys', '--map', self.map, '--match', match, '--block', 'hill-block', '--only', 'outdoor',
                          '--out', out])
        self.assertEqual(code, 0)
        self.assertIn('3 keys of hill-block (outdoor)', said)               # the hut is indoors, room 9 is blank
        with open(out, encoding='utf-8') as f:
            self.assertEqual(f.read().split(), sorted(self.keys[i] for i in (1, 3, 4)))
        done = os.path.join(self.tmp.name, 'keys-done')
        os.makedirs(done, exist_ok=True)
        with open(os.path.join(done, 'some.jsonl'), 'w', encoding='utf-8') as f:
            f.write(json.dumps(a_reading(self.mm, self.keys, 3)) + '\n')
        code, said = run(['keys', '--map', self.map, '--match', match, '--block', 'hill-block', '--only', 'outdoor',
                          '--skip-done', done, '--out', out])
        self.assertIn('2 keys of hill-block (outdoor, not read yet)', said)
        with open(out, encoding='utf-8') as f:
            self.assertEqual(f.read().split(), sorted(self.keys[i] for i in (1, 4)))
        self.assertRaises(SystemExit, run, ['keys', '--map', self.map, '--match', match, '--block', 'draft', '--out', out])

    def test_the_pilot_still_checks_and_merges(self):
        pilot = os.path.join(rr.READINGS, 'pilot.jsonl')
        rooms, repaired, broken = rr.gathered([pilot])
        self.assertGreater(len(rooms), 100)
        self.assertEqual(broken, [])
        one = next(r for r in rooms.values() if isinstance(r.get('features'), dict))
        self.assertTrue(any(path.startswith('features.') for path, _, _, _ in rr.features_of(one)))


if __name__ == '__main__':
    unittest.main()
