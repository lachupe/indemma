import contextlib
import io
import json
import os
from pathlib import Path
import struct
import sys
import tempfile
import unittest
from unittest import mock
import zlib

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import item_artwork as art
import item_defaults as defaults


class ArtworkTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name) / 'indemma'
        self.originals = Path(self.tmp.name) / 'full-size-pictures'
        patcher = mock.patch.dict(os.environ, {'MUME_FULL_SIZE_PICTURES': str(self.originals)})
        patcher.start()
        self.addCleanup(patcher.stop)
        art.write(self.root, 'data/items/items.json', {'items': {
            'ring': {'description': 'A plain iron ring.', 'names': ['an iron ring']},
            'sword': {'description': 'No examine text available.'}}})
        art.write(self.root, 'data/items/item_stats.json', {'items': {'dagger': {'name': 'Dagger'}}})
        for filename, _ in art.import_item_stats.FAINE_FILES:
            p = self.root / 'data/items/faine' / filename
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text('')
        def chunk(kind, data):
            return struct.pack('>I', len(data)) + kind + data + struct.pack('>I', zlib.crc32(kind + data) & 0xffffffff)
        self.source = self.root / 'source.png'
        self.source.write_bytes(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', 512, 512, 8, 6, 0, 0, 0)) + chunk(b'IDAT', zlib.compress((b'\0' + b'\0' * 2048) * 512)) + chunk(b'IEND', b''))

    def quietly(self, fn, *args):
        with contextlib.redirect_stdout(io.StringIO()):
            return fn(self.root, *args)

    def test_missing_and_placeholder_descriptions_block_generation(self):
        rows = self.quietly(art.audit)
        self.assertEqual(set(rows), {'ring', 'sword', 'dagger'})
        for name in ('sword', 'dagger'):
            self.assertEqual(rows[name]['description_status'], 'missing')
            with self.assertRaises(ValueError):
                self.quietly(art.prepare, name)

    def test_overlong_description_placeholder_requires_real_examine_text(self):
        data = art.read(self.root, 'data/items/items.json')
        data['items']['map'] = {'description': 'Description too long.'}
        data['items']['leaf'] = {'description': '  DESCRIPTION  TOO LONG.\n'}
        data['items']['real map'] = {'description': 'A creased parchment map drawn in dark ink.'}
        art.write(self.root, 'data/items/items.json', data)
        rows = self.quietly(art.audit)
        for name in ('map', 'leaf'):
            self.assertEqual(rows[name]['description_status'], 'missing')
            with self.assertRaises(ValueError):
                self.quietly(art.prepare, name)
            self.assertFalse((self.root / rows[name]['record']).exists())
        self.assertEqual(rows['real map']['description_status'], 'ready')
        record = self.quietly(art.prepare, 'real map')
        self.assertIn(data['items']['real map']['description'], record['image_prompt'])

    def test_versions_and_aliases_survive_resuming(self):
        rec = self.quietly(art.prepare, 'ring')
        self.quietly(art.adopt, 'ring', self.source)
        first = self.root / 'assets/items/generated' / rec['id'] / 'v001.png'
        original = first.read_bytes()
        self.quietly(art.prepare, 'ring')
        self.quietly(art.adopt, 'ring', self.source)
        self.assertEqual(first.read_bytes(), original)
        index = art.read(self.root, art.INDEX)['items']
        self.assertEqual(index['ring'], index['iron ring'])
        self.assertTrue(index['ring']['path'].endswith('v002.png'))
        self.assertEqual(len(art.read(self.root, rec['record'])['versions']), 2)

    def test_books_use_generic_art_except_three_named_books(self):
        names = ['ancient book', 'cracked leather journal', 'herbal',
                 'book of kormanole', 'black journal', 'libram', 'bookshelf']
        art.write(self.root, 'data/items/items.json', {'items': {
            name: {'description': 'Plain leather cover.'} for name in names}})
        art.write(self.root, 'data/items/item_stats.json', {'items': {
            'herbal': {'type': 'Book'}, 'bookshelf': {'type': 'Container'}}})
        rows = self.quietly(art.audit)
        for name in names[:3]:
            self.assertEqual(rows[name]['image_policy'], 'generic_book')
            with self.assertRaisesRegex(ValueError, 'generic book'):
                self.quietly(art.prepare, name)
            with self.assertRaisesRegex(ValueError, 'generic book'):
                self.quietly(art.adopt, name, self.source)
            self.assertFalse((self.root / rows[name]['record']).exists())
        for name in names[3:]:
            self.assertNotIn('image_policy', rows[name])
            self.quietly(art.prepare, name)

    def test_description_changes_require_review(self):
        self.quietly(art.prepare, 'ring')
        data = art.read(self.root, 'data/items/items.json')
        data['items']['ring']['description'] = 'A gold ring.'
        art.write(self.root, 'data/items/items.json', data)
        with self.assertRaises(ValueError):
            self.quietly(art.adopt, 'ring', self.source)
        self.assertFalse((self.root / art.INDEX).exists())

    def test_pending_revision_resumes_without_losing_old_version(self):
        rec = self.quietly(art.prepare, 'ring')
        self.quietly(art.adopt, 'ring', self.source)
        saved = art.read(self.root, rec['record'])
        original = (self.root / saved['selected_image']).read_bytes()
        saved['selected_image'] = ''
        saved['revision_request'] = 'New presentation requested by user.'
        saved['image_prompt'] += '\nNew presentation.'
        art.write(self.root, rec['record'], saved)
        art.write(self.root, art.INDEX, {'schema': 1, 'items': {}})
        self.assertEqual(self.quietly(art.audit)['ring']['image_status'], 'revision_pending')
        self.assertEqual(self.quietly(art.prepare, 'ring')['image_prompt'], saved['image_prompt'])
        self.quietly(art.adopt, 'ring', self.source)
        revised = art.read(self.root, rec['record'])
        self.assertNotIn('revision_request', revised)
        self.assertEqual(len(revised['versions']), 2)
        self.assertEqual((self.root / saved['versions'][0]['image']).read_bytes(), original)
        self.assertEqual(self.quietly(art.audit)['ring']['image_status'], 'generated')

    def test_alias_collision_does_not_write_image_or_history(self):
        rec = self.quietly(art.prepare, 'ring')
        art.write(self.root, art.INDEX, {'items': {'iron ring': {'id': 'other'}}})
        with self.assertRaises(ValueError):
            self.quietly(art.adopt, 'ring', self.source)
        self.assertEqual(art.read(self.root, rec['record'])['versions'], [])
        self.assertFalse((self.root / 'assets/items/generated' / rec['id']).exists())

    def test_faine_ranks_follow_source_rows_across_repeated_weapon_types(self):
        path = art.ROOT / 'data/items/faine/weapons.txt'
        text = path.read_text()
        rows, unused = art.import_item_stats.parse_faine_text(text, 'weapon')
        self.assertFalse(unused)
        positions = art.faine_positions(text, rows, 'weapon')
        self.assertEqual(positions['black sword'][0]['rank'], 1)
        self.assertEqual(positions['broad elven blade'][0]['rank'], 3)
        self.assertEqual(positions['axe of durin'][0]['rank'], 2)
        self.assertEqual(positions['axe of durin'][1]['rank'], 1)


    def test_generic_defaults_preserve_prompt_pixels_and_prior_versions(self):
        entries = []
        for identity, category, kind in [('jewel-ring', 'jewel', 'ring'), ('misc-misc', 'misc', 'misc')]:
            record = f'assets/items/default-records/{identity}.json'
            entries.append({'id': identity, 'record': record})
            art.write(self.root, record, {'id': identity, 'category': category, 'kind': kind,
                      'generic': True, 'image_prompt': 'Plain object, no ornaments.', 'versions': []})
        art.write(self.root, defaults.MANIFEST, {'entries': entries,
                  'representatives': {'jewel': 'ring', 'misc': 'misc'}})
        self.quietly(defaults.adopt, 'jewel-ring', self.source)
        first = self.root / 'assets/items/defaults/jewel-ring/v001.png'
        original = first.read_bytes()
        self.quietly(defaults.adopt, 'misc-misc', self.source)
        self.quietly(defaults.adopt, 'jewel-ring', self.source)
        self.assertEqual(first.read_bytes(), original)
        index = art.read(self.root, defaults.INDEX)
        self.assertTrue(index['kinds']['jewel/ring']['path'].endswith('v002.png'))
        self.assertEqual(index['fallback'], index['categories']['misc'])
        sidecar = art.read(self.root, 'assets/items/defaults/jewel-ring/v002.json')
        self.assertTrue(sidecar['generic'])
        self.assertEqual(sidecar['image_prompt'], 'Plain object, no ornaments.')
        self.assertIn(b'mume.item', first.read_bytes())
        def image_chunks(data):
            result = []
            pos = 8
            while pos < len(data):
                size = struct.unpack('>I', data[pos:pos + 4])[0]
                if data[pos + 4:pos + 8] in (b'IHDR', b'IDAT'):
                    result.append(data[pos:pos + size + 12])
                pos += size + 12
            return result
        kept = (self.originals / 'assets/items/defaults/jewel-ring/v001.png').read_bytes()
        self.assertEqual(image_chunks(kept), image_chunks(self.source.read_bytes()))
        self.assertIn(b'mume.item', kept)
        self.assertEqual(struct.unpack('>II', original[16:24]), (256, 256))
        self.assertIn(b'mume.original_sha256', original)
        self.assertIn('jewel/ring', (self.root / 'assets/items/defaults-gallery.html').read_text())
