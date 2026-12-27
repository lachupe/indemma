"""An answer of the props reread is applied only to the item it was asked about, by its words (FIX.2052), on made-up rooms.

    python3 -m unittest tests.test_reread_match
"""
import gzip
import json
import os
import tempfile
import unittest

from tests.test_props_bake import bake, names, prop, rr7

DESC = 'Two solid oak desks stand here beside five wooden crates and a long shelf.'
DESKS = prop('table', 'two solid oak desks')
CRATES = prop('crate', 'five wooden crates')


def answer(kind, asked, n=0, **more):
    return dict({'kind': kind, 'asked': asked, 'n': n, 'place': 'unknown', 'verdict': 'right'}, **more)


def counts(entry):
    return {item['prop'].split('@')[0]: item.get('n', 1) for item in entry['baked_props']}


class MatchedByWords(unittest.TestCase):
    def test_an_answer_follows_its_words_to_a_new_place_in_the_list(self):
        entry, _, _ = bake(props=[CRATES, DESKS], desc=DESC, rr7_items={
            'p0': answer('table', ['table', 'two solid oak desks'], 2),
            'p1': answer('crate', ['crate', 'five wooden crates'], 5)})
        self.assertEqual(counts(entry), {'table': 2, 'crate': 5})

    def test_an_answer_about_something_else_is_refused_at_its_own_place(self):
        entry, report, _ = bake(props=[DESKS], desc=DESC, rr7_items={'p0': answer('crate', ['crate', 'five wooden crates'], 5)})
        self.assertEqual(counts(entry), {'table': 1})
        self.assertEqual(report['reread: items it decided, by category'], {})

    def test_another_thing_of_the_same_kind_is_refused(self):
        entry, _, _ = bake(props=[DESKS], desc=DESC, rr7_items={'p0': answer('table', ['table', 'a long dining board'], 4)})
        self.assertEqual(counts(entry), {'table': 1})

    def test_a_reworded_quote_of_the_same_thing_keeps_its_answer(self):
        entry, _, _ = bake(props=[DESKS], desc=DESC, rr7_items={'p0': answer('table', ['table', 'solid oak desks stand'], 2)})
        self.assertEqual(counts(entry), {'table': 2})

    def test_the_same_words_under_another_label_keep_their_answer(self):
        entry, report, _ = bake(props=[DESKS], desc=DESC, rr7_items={'p0': answer('table', ['counter', 'two solid oak desks'], 2)})
        self.assertEqual(counts(entry), {'table': 2})

    def test_an_answer_goes_to_the_row_that_draws_not_to_one_before_it(self):
        rows = [['provenance', 'built_by', 'none', 'guess', 'stand of thorny bushes which tear'],
                ['vegetation', 'trees', 'thornbushes', 'stated', 'stand of thorny bushes which tear']]
        entry, _, _ = bake(features=rows, desc='A stand of thorny bushes which tear at you.', rr7_items={
            'f9': answer('bush', ['vegetation.undergrowth', 'a stand of thorny bushes'])})
        self.assertEqual(names(entry), ['bush'])

    def test_an_answer_that_fits_two_rows_takes_the_closer(self):
        rows = [['vegetation', 'density', 'impenetrable', 'stated', 'the tall thorny bushes'],
                ['vegetation', 'trees', 'thornbushes', 'stated', 'tall thorny bushes']]
        entry, _, _ = bake(features=rows, desc='The tall thorny bushes close in.', rr7_items={
            'f0': answer('bush', ['vegetation.undergrowth', 'tall thorny bushes'])})
        self.assertEqual(entry['baked_props'][0]['evidence'].count('vegetation.trees'), 1)

    def test_an_answer_that_does_not_say_what_it_was_asked_about_decides_nothing(self):
        entry, report, _ = bake(props=[DESKS], desc=DESC, rr7_items={'p0': answer('table', None, 2)})
        self.assertEqual(report['reread: items it decided, by category'], {})
        self.assertEqual(names(entry), ['table'])


class Unstamped(unittest.TestCase):
    def test_an_answer_for_an_item_the_reading_lacks_is_left_out_and_a_mute_one_is_reported(self):
        good = ['table', 'timber', 'built', 'normal', 'whole', 2, 'unknown', 'fixed', 'right', '']
        self.assertEqual(rr7.items_of('mume:1', {'p7': good}, {'mume:1': {'props': [DESKS]}}), {})
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, 'layer.jsonl.gz')
            with gzip.open(path, 'wt', encoding='utf-8') as handle:
                handle.write(json.dumps({'key': 'mume:1', 'items': {'p0': rr7.item_dict(good)}}) + '\n')
            self.assertEqual(rr7.check(path), [('mume:1', 'p0', 'no asked')])


class Written(unittest.TestCase):
    def test_the_merge_writes_what_each_answer_was_asked_about(self):
        good = ['table', 'timber', 'built', 'normal', 'whole', 2, 'unknown', 'fixed', 'right', '']
        scope = {'room_items': {'mume:1': [{'id': 'p0'}]}}
        with tempfile.TemporaryDirectory() as folder:
            os.makedirs(os.path.join(folder, 'run', 'out'))
            with open(os.path.join(folder, 'run', 'out', 'b00.txt'), 'w', encoding='utf-8') as handle:
                handle.write(json.dumps({'k': 'mume:1', 'i': {'p0': good}}) + '\n')
            out = os.path.join(folder, 'layer.jsonl.gz')
            rr7.merge([os.path.join(folder, 'run')], scope, 'm', 'd', out, readings={'mume:1': {'props': [DESKS]}})
            with gzip.open(out, 'rt', encoding='utf-8') as handle:
                item = json.loads(handle.readline())['items']['p0']
        self.assertEqual(item['asked'], ['table', 'two solid oak desks'])

    def test_every_shipped_answer_says_what_it_was_asked_about(self):
        with gzip.open(rr7.OUT, 'rt', encoding='utf-8') as handle:
            mute = [(line['key'], i) for line in map(json.loads, handle) for i, item in line['items'].items() if not item.get('asked')]
        self.assertEqual(mute, [])


if __name__ == '__main__':
    unittest.main()
