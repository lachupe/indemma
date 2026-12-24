"""FIX.1634: a stored room reading is used only while its text_hash matches the room (docs/current/map-knowledge.md,
"Contracts" 1). A map edit that changes a room's text, doors, exits or neighbours' names makes this test red, one line
a room: the key, the name and what to do next. The quick gate wakes it for data/map/ and data/world/readings/
(tools/gate_lists.py scope `readings`). It never restamps: a hash is set only by `room_reading.py store` after a reading.
"""
import argparse
import contextlib
import gzip
import io
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.inputs import room_reading as rr  # noqa: E402

MAP = os.path.join(ROOT, 'data', 'map')
READINGS = os.path.join(ROOT, 'data', 'world', 'readings')


class Shipped(unittest.TestCase):
    def test_every_stored_reading_fits_its_room(self):
        mm = rr.load(MAP)
        keys, index = rr.by_key(mm)
        lines = rr.stale_lines(mm, index, [READINGS])
        self.assertEqual(lines, [], '\n%d rooms to read again (or doubles to drop):\n%s' % (len(lines), '\n'.join(lines)))


class Sides(unittest.TestCase):
    """The sides readings (sd-2) carry a hash of their own: a row made for another text of its room is named."""
    def test_a_sides_row_that_no_longer_fits_is_named(self):
        saved = rr.text_hash
        rr.text_hash = lambda mm, i: 'new'
        try:
            d = tempfile.mkdtemp()
            os.makedirs(os.path.join(d, 'sides'))
            with gzip.open(os.path.join(d, 'sides', 'a.jsonl.gz'), 'wt', encoding='utf-8') as handle:
                handle.write(json.dumps({'key': 'k:1', 'text_hash': 'old', 'reader': {'date': '2026-10-20'}}) + '\n')
                handle.write(json.dumps({'key': 'k:2', 'text_hash': 'new', 'reader': {'date': '2026-10-20'}}) + '\n')
            mm, index = {1: {'name': 'Glade'}, 2: {'name': 'Ford'}}, {'k:1': 1, 'k:2': 2}
            self.assertEqual(rr.stale_sides(mm, index, [d]), [('k:1', 'Glade')])
            self.assertEqual(len(rr.stale_lines(mm, index, [d])), 1)
        finally:
            rr.text_hash = saved


class Doubles(unittest.TestCase):
    """A room that changed area leaves its old reading in the old area's file: the newest copy counts, and the old
    one is named when it no longer fits (a copy that still fits is harmless)."""
    def setUp(self):
        self.saved = rr.text_hash
        rr.text_hash = lambda mm, i: 'new'
        self.mm = {1: {'name': 'Glade'}, 2: {'name': 'Ford'}}
        self.index = {'k:1': 1, 'k:2': 2}
        self.dir = tempfile.mkdtemp()

    def tearDown(self):
        rr.text_hash = self.saved

    def put(self, area, *rows):
        with gzip.open(os.path.join(self.dir, area + '.jsonl.gz'), 'wt', encoding='utf-8') as handle:
            handle.writelines(json.dumps({'key': key, 'text_hash': h, 'reader': {'date': date}}) + '\n' for key, h, date in rows)

    def test_the_newest_line_counts(self):
        self.put('old-area', ('k:1', 'old', '2026-10-03'), ('k:2', 'old', '2026-10-03'))
        self.put('new-area', ('k:1', 'new', '2026-11-25'))
        stale, doubles = rr.stale_rooms(self.mm, self.index, [self.dir])
        self.assertEqual(stale, [('k:2', 'Ford')])
        self.assertEqual([(key, name) for key, name, _ in doubles], [('k:1', 'Glade')])
        lines = rr.stale_lines(self.mm, self.index, [self.dir])
        self.assertEqual(len(lines), 2)
        self.assertTrue(lines[0].startswith('stale k:2 Ford: read this room again'))

    def test_a_double_that_still_fits_is_no_fault(self):
        self.put('a', ('k:1', 'new', '2026-10-03'))
        self.put('b', ('k:1', 'new', '2026-11-25'))
        self.assertEqual(rr.stale_rooms(self.mm, self.index, [self.dir]), ([], []))

    def test_dropping_leaves_the_newer_copy(self):
        self.put('old-area', ('k:1', 'old', '2026-10-03'), ('k:2', 'new', '2026-10-03'))
        self.put('new-area', ('k:1', 'new', '2026-11-25'))
        self.assertEqual(rr.drop_older_copies(self.mm, self.index, [self.dir])[0], 1)
        with gzip.open(os.path.join(self.dir, 'old-area.jsonl.gz'), 'rt', encoding='utf-8') as handle:
            self.assertEqual([json.loads(line)['key'] for line in handle], ['k:2'])
        self.assertEqual(rr.stale_rooms(self.mm, self.index, [self.dir]), ([], []))


class Store(unittest.TestCase):
    """cmd_store rewrites an area's file over what it holds: a copy of the same text read on a later date stays,
    wherever it stands in the file (FIX.1634: mm:3278 lost its newer November row to the October line after it)."""
    def setUp(self):
        self.saved = {name: getattr(rr, name) for name in ('load', 'by_key', 'gathered', 'normalised', 'must_reread',
                                                          'area_of', 'write_index', 'is_sides')}
        self.dir = tempfile.mkdtemp()
        reading = {'key': 'k:2', 'text_hash': 'h', 'reader': {'date': '2026-12-24'}, 'verdicts': {}}
        rr.load = lambda path: {1: {'name': 'Glade'}, 2: {'name': 'Ford'}}
        rr.by_key = lambda mm: ({1: 'k:1', 2: 'k:2'}, {'k:1': 1, 'k:2': 2})
        rr.gathered = lambda paths: ({'k:2': reading}, 0, [])
        rr.normalised = lambda mm, index, r, facts, older=False: r
        rr.must_reread = lambda mm, index, r, prompt=None, since=None: ''
        rr.area_of = lambda mm, i: 'area'
        rr.write_index = lambda *args: None
        rr.is_sides = lambda r: False

    def tearDown(self):
        for name, value in self.saved.items():
            setattr(rr, name, value)

    def stored(self):
        with gzip.open(os.path.join(self.dir, 'area.jsonl.gz'), 'rt', encoding='utf-8') as handle:
            return [(r['key'], r['reader']['date'], r.get('note')) for r in map(json.loads, handle)]

    def test_the_newer_copy_of_the_same_text_stays_whatever_its_place(self):
        with gzip.open(os.path.join(self.dir, 'area.jsonl.gz'), 'wt', encoding='utf-8') as handle:
            for date in ('2026-11-25', '2026-10-03'):       # the newer line first, as old-forest.jsonl.gz held mm:3278
                handle.write(json.dumps({'key': 'k:1', 'text_hash': 'h', 'reader': {'date': date}, 'note': date}) + '\n')
        args = argparse.Namespace(map='m', paths=['p'], prompt=None, out_dir=self.dir, failed=None, since=None)
        with contextlib.redirect_stdout(io.StringIO()):
            rr.cmd_store(args)
        self.assertEqual(self.stored(), [('k:1', '2026-11-25', '2026-11-25'), ('k:2', '2026-12-24', None)])

    def test_a_copy_of_another_text_is_replaced_by_the_later_line(self):
        self.assertFalse(rr.newer_copy({'text_hash': 'a', 'reader': {'date': '2026-11-25'}}, {'text_hash': 'b', 'reader': {'date': '2026-10-03'}}))
        self.assertTrue(rr.newer_copy({'text_hash': 'a', 'reader': {'date': '2026-11-25'}}, {'text_hash': 'a', 'reader': {'date': '2026-10-03'}}))
        self.assertFalse(rr.newer_copy(None, {'text_hash': 'a'}))


class DropDoubles(unittest.TestCase):
    """drop_doubles: the keys just stored in one area's file leave every other area file of the folder, and nothing else."""
    def test_older_copies_leave_the_other_files(self):
        d = tempfile.mkdtemp()
        for area, keys in (('a', ['k:1', 'k:2']), ('b', ['k:1', 'k:3']), ('c', ['k:2'])):
            rr.write_gz(os.path.join(d, area + '.jsonl.gz'), [json.dumps({'key': k}) for k in keys])
        with contextlib.redirect_stdout(io.StringIO()):
            rr.drop_doubles(d, {'a': {'k:1': {}}, 'c': {'k:2': {}}})
        left = {}
        for area in 'abc':
            with gzip.open(os.path.join(d, area + '.jsonl.gz'), 'rt', encoding='utf-8') as handle:
                left[area] = [json.loads(line)['key'] for line in handle]
        self.assertEqual(left, {'a': ['k:1'], 'b': ['k:3'], 'c': ['k:2']})


if __name__ == '__main__':
    unittest.main()
