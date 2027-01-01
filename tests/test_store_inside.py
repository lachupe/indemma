# preflight: change-only
import json
import os
import shutil
import struct
import subprocess
import sys
import unittest
import unittest.mock

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(os.path.dirname(HERE), 'tools'))
import store_check  # noqa: E402
import store_clone  # noqa: E402
import store_inside  # noqa: E402
import test_store_check  # noqa: E402
import texture_imports  # noqa: E402
from test_store_check import run  # noqa: E402

PROPS = 'indemma/assets/props/'
STORE = 'indemma-store/packs/props/'
INDEX = 'indemma-store/packs/props' + store_inside.SUFFIX
PICTURE = 'kit/barrel_Image_0.jpg'


def settings(path):
    return texture_imports.rewrite(texture_imports.IMPORT, False, 'res://assets/props/' + path).encode()


def model(*pictures, names=None, body=b'mesh'):
    views, binary = [{'buffer': 0, 'byteOffset': 0, 'byteLength': len(body)}], body
    for picture in pictures:
        binary += b'\0' * (-len(binary) % 4)
        views.append({'buffer': 0, 'byteOffset': len(binary), 'byteLength': len(picture)})
        binary += picture
    binary += b'\0' * (-len(binary) % 4)
    images = [{'name': (names or [f'Image_{i}' for i in range(len(pictures))])[i], 'bufferView': i + 1} for i in range(len(pictures))]
    doc = json.dumps({'asset': {'version': '2.0'}, 'buffers': [{'byteLength': len(binary)}], 'bufferViews': views,
                      'images': images}).encode()
    doc += b' ' * (-len(doc) % 4)
    chunks = struct.pack('<I', len(doc)) + b'JSON' + doc + struct.pack('<I', len(binary)) + b'BIN\0' + binary
    return b'glTF' + struct.pack('<II', 2, 12 + len(chunks)) + chunks


class Inside(test_store_check.StoreProject, unittest.TestCase):
    def setUp(self):
        super().setUp()
        self.one, self.two = b'\xff\xd8first picture' * 9, b'\xff\xd8second picture' * 7
        self.put('kit/barrel.glb', model(self.one, self.two))
        self.put('kit/barrel.glb.import', b'[remap]\nuid="uid://abc"\n')
        self.put(PICTURE, self.one)
        self.put(PICTURE + '.import', settings(PICTURE))
        self.put('kit/barrel_Image_1.jpg', self.two[:-1] + b'?')
        self.put('kit/barrel_Image_1.jpg.import', settings('kit/barrel_Image_1.jpg'))
        self.put('.gdignore', b'')

    def put(self, path, data, machine=None):
        (machine or self.a).write(PROPS + path, data)

    def pushed(self, machine=None, **options):
        code, stop, out = (machine or self.a).call(store_check.push, **options)
        self.assertEqual((code, stop), (0, ''), out)
        return out

    def other(self, name='laptop', record=None, release=None, remote=None):
        machine = test_store_check.Machine(self.tmp.name, name, remote or self.remote)
        machine.write('indemma/data/store.json', record or self.a.read('indemma/data/store.json'))
        machine.write('indemma/data/world/world.json', self.a.read('indemma/data/world/world.json'))
        self.catalogues(machine)
        if release is not None:
            machine.store_set = 'release'
            machine.write('indemma/data/release/props.txt', release)
        return machine

    def pulled(self, machine):
        code, stop, out = machine.call(store_check.pull)
        self.assertEqual((code, stop), (0, ''), out)
        return out

    def stored(self, path, machine=None):
        return os.path.exists(os.path.join((machine or self.a).beside, STORE + path))

    def same_files(self, machine, paths=None):
        for path in paths or store_check.pack_files(self.a.root, 'props'):
            self.assertEqual(machine.read(PROPS + path), self.a.read(PROPS + path), path)

    def test_only_the_identical_picture_is_left_out_and_every_file_comes_back(self):
        out = self.pushed()
        self.assertIn('1 left out', out)
        self.assertFalse(self.stored(PICTURE))
        self.assertTrue(self.stored(PICTURE + '.import'))
        self.assertTrue(self.stored('kit/barrel_Image_1.jpg'), 'one byte differs: stored as it is')
        self.assertEqual(list(json.loads(self.a.read(INDEX))), [PICTURE])
        files = json.loads(self.a.read('indemma-store/packs/props.json'))['files']
        self.assertEqual(files[PICTURE], {'sha256': test_store_check.sha(self.one), 'bytes': len(self.one)})
        machine = self.other()
        self.assertIn('wrote    1 files of the packs (taken out of the .glb', self.pulled(machine))
        self.same_files(machine)

    def test_the_manifest_is_the_one_a_push_without_the_rule_writes(self):
        with unittest.mock.patch.object(store_inside, 'find', return_value={}):
            self.pushed()
        before = self.record(self.a)['packs']['props']
        self.assertTrue(self.stored(PICTURE))
        self.assertFalse(os.path.exists(os.path.join(self.a.beside, INDEX)))
        self.put('README.md', b'x')
        self.pushed()
        self.assertFalse(self.stored(PICTURE), 'the next push takes the picture stored before out of the tree')
        os.remove(os.path.join(self.a.root, 'assets/props/README.md'))
        self.pushed(prune=True)
        self.assertEqual(self.record(self.a)['packs']['props'], before)

    def test_a_release_checkout_without_the_model_gets_the_picture(self):
        self.pushed()
        machine = self.other(release=PICTURE.encode() + b'\n')
        self.pulled(machine)
        self.assertEqual(machine.read(PROPS + PICTURE), self.one)
        self.assertFalse(os.path.exists(os.path.join(machine.root, 'assets/props/kit/barrel.glb')))

    def test_an_older_version_is_rebuilt_from_the_model_of_that_version(self):
        self.pushed()
        record = self.a.read('indemma/data/store.json')
        newer = b'\xff\xd8newer picture' * 11
        self.put('kit/barrel.glb', model(self.two, newer, body=b'another mesh'))
        self.put(PICTURE, newer)
        self.pushed()
        machine = self.other(record=record)
        self.pulled(machine)
        self.assertEqual(machine.read(PROPS + PICTURE), self.one)
        self.assertEqual(machine.read(PROPS + 'kit/barrel.glb'), model(self.one, self.two))
        newest = self.other('newest')
        self.pulled(newest)
        self.same_files(newest)

    def test_a_picture_whose_model_changed_is_stored_from_a_checkout_that_lacks_it(self):
        self.pushed()
        machine = self.other(release=b'kit/barrel.glb\n')
        self.pulled(machine)
        self.assertFalse(os.path.exists(os.path.join(machine.root, 'assets/props', PICTURE)))
        self.put('kit/barrel.glb', model(b'\xff\xd8other' * 5), machine)
        self.pushed(machine, only=['props'])
        self.assertTrue(self.stored(PICTURE, machine), 'no model holds it now: the library keeps it as a file')
        with open(os.path.join(machine.beside, STORE + PICTURE), 'rb') as handle:
            self.assertEqual(handle.read(), self.one)
        self.assertFalse(os.path.exists(os.path.join(machine.beside, INDEX)))

    def test_a_picture_that_cannot_be_rebuilt_is_named_and_fails_the_pull(self):
        self.pushed()
        index = json.loads(self.a.read(INDEX))
        index[PICTURE]['at'] += 1
        self.a.write(INDEX, store_inside.index_text(index).encode())
        run('git', '-C', self.a.repo, 'commit', '-qam', 'damage')
        run('git', '-C', self.a.repo, 'push', '-q')
        machine = self.other()
        code, _, out = machine.call(store_check.pull)
        self.assertEqual(code, 1, out)
        self.assertIn(f'cannot rebuild assets/props/{PICTURE}', out)
        self.assertIn('kit/barrel.glb', out)
        self.assertFalse(os.path.exists(os.path.join(machine.root, 'assets/props', PICTURE)))

    def test_pictures_an_older_tool_pushed_again_win_over_a_stale_index(self):
        self.pushed()
        self.put('kit/barrel.glb', model(self.two))
        stale = self.a.read(INDEX)
        with unittest.mock.patch.object(store_inside, 'find', return_value={}), \
                unittest.mock.patch.object(store_inside, 'write_index'), unittest.mock.patch.object(store_clone, 'HOOKS', ()):
            os.remove(os.path.join(self.a.repo, '.git/hooks/pre-commit'))
            self.pushed()
        self.assertEqual(self.a.read(INDEX), stale)
        machine = self.other()
        self.pulled(machine)
        self.same_files(machine)

    def test_an_older_version_comes_from_an_archived_history(self):
        self.pushed()
        record = self.a.read('indemma/data/store.json')
        self.put('kit/barrel.glb', model(self.two))
        self.put(PICTURE, self.two)
        self.pushed()
        fresh = os.path.join(self.tmp.name, 'fresh.git')
        run('git', 'init', '-q', '--bare', '-b', 'main', fresh)
        tree = subprocess.run(['git', '-C', self.a.repo, 'rev-parse', 'HEAD^{tree}'], capture_output=True, text=True, check=True).stdout.strip()
        root = subprocess.run(['git', '-C', self.a.repo, 'commit-tree', tree, '-m', 'fresh'], capture_output=True, text=True, check=True).stdout.strip()
        run('git', '-C', self.a.repo, 'push', '-q', fresh, f'{root}:refs/heads/main')
        shutil.copytree(self.remote + '.files', fresh + '.files')
        machine = self.other(record=record, remote=fresh)
        code, _, out = machine.call(store_check.pull)
        self.assertEqual(code, 1, out)
        self.assertIn('is not in the store', out)
        run('git', '-C', machine.repo, 'fetch', '-q', self.remote, 'refs/heads/main:refs/archive/main')
        self.pulled(machine)
        self.assertEqual(machine.read(PROPS + PICTURE), self.one)

    def test_a_checkout_that_lost_a_left_out_picture_cannot_drop_it_without_prune(self):
        self.pushed()
        machine = self.other()
        self.pulled(machine)
        os.remove(os.path.join(machine.root, 'assets/props', PICTURE))
        code, stop, out = machine.call(store_check.push, only=['props'])
        self.assertEqual(code, 'stop', out)
        self.assertIn(PICTURE, stop)
        self.assertIn('--prune', stop)
        self.assertIn('0 left out', self.pushed(machine, only=['props'], prune=True))

    def test_take_mine_cannot_drop_a_picture_another_branch_added(self):
        self.pushed()
        machine = self.other()
        self.pulled(machine)
        added = b'\xff\xd8added' * 8
        self.put('kit/chest.glb', model(added))
        self.put('kit/chest_Image_0.jpg', added)
        self.put('kit/chest_Image_0.jpg.import', settings('kit/chest_Image_0.jpg'))
        self.pushed()
        self.put('kit/chest.glb', model(added), machine)
        self.put('kit/chest_Image_0.jpg.import', settings('kit/chest_Image_0.jpg'), machine)
        code, stop, out = machine.call(store_check.push, only=['props'], take_mine=True)
        self.assertEqual(code, 'stop', out)
        self.assertIn('kit/chest_Image_0.jpg', stop)

    def test_a_push_stopped_at_the_index_is_mended_by_the_next_push(self):
        with unittest.mock.patch.object(store_inside, 'write_index', side_effect=OSError('disk full')), self.assertRaises(OSError):
            self.a.call(store_check.push)
        self.assertFalse(os.path.exists(os.path.join(self.a.repo, 'packs/props.json')))
        self.pushed()
        machine = self.other()
        self.pulled(machine)
        self.same_files(machine)

    def test_a_picture_changed_during_the_push_stops_it(self):
        find = store_inside.find

        def find_then_edit(base, files):
            self.put(PICTURE, b'edited meanwhile')
            return find(base, files)

        with unittest.mock.patch.object(store_inside, 'find', find_then_edit):
            code, stop, out = self.a.call(store_check.push)
        self.assertEqual(code, 'stop', out)
        self.assertIn(PICTURE, stop)

    def replaced(self, own=None):
        self.pushed()
        machine = self.other()
        self.pulled(machine)
        if own:
            self.put(PICTURE, own, machine)
            os.utime(os.path.join(machine.root, 'assets/props', PICTURE), (1, 1))
        self.put('kit/barrel.glb', model(self.one, self.two, body=b'another mesh'))
        if not own:
            newer = b'\xff\xd8newer' * 12
            self.put('kit/barrel.glb', model(newer, self.two))
            self.put(PICTURE, newer)
        self.pushed()
        machine.write('indemma/data/store.json', self.a.read('indemma/data/store.json'))
        os.utime(os.path.join(machine.root, 'assets/props/kit/barrel.glb'), (1, 1))
        self.pulled(machine)
        self.same_files(machine)
        with machine.here():
            return [kept['files'] for kept in store_check.kept_sets()]

    def test_a_picture_the_store_gave_is_replaced_without_a_kept_set(self):
        self.assertEqual(self.replaced(), [])

    def test_a_picture_edited_here_is_kept_however_old_its_model_is(self):
        self.assertEqual(self.replaced(own=b'own work'), [['assets/props/' + PICTURE]])

    def test_a_lost_index_does_not_let_a_push_drop_the_picture(self):
        self.pushed()
        machine = self.other()
        self.pulled(machine)
        os.remove(os.path.join(machine.root, 'assets/props', PICTURE))
        os.remove(os.path.join(machine.beside, INDEX))
        code, stop, out = machine.call(store_check.push, only=['props'])
        self.assertEqual(code, 'stop', out)
        self.assertIn(PICTURE, stop)

    def test_odd_but_readable_model_json_stops_nothing(self):
        for doc in ({'images': None}, {'images': [{'bufferView': 0}]}, {'images': [{'bufferView': 0}], 'bufferViews': [{}]}, [],
                    {'images': [{'bufferView': 0}], 'bufferViews': [{'byteOffset': -9, 'byteLength': 4}]},
                    {'images': [{'bufferView': -1}, None], 'bufferViews': [{'byteLength': 4}]}):
            text = json.dumps(doc).encode()
            self.put('kit/odd.glb', b'glTF' + struct.pack('<III', 2, 20 + len(text), len(text)) + b'JSON' + text)
            self.assertEqual(store_inside.spans(os.path.join(self.a.root, 'assets/props/kit/odd.glb')), [], doc)

    def test_a_broken_model_holds_nothing(self):
        for data in (b'', b'glTF', b'G' * 300, b'glTF' + struct.pack('<III', 2, 40, 9) + b'JSON' + b'{not json'):
            self.put('kit/broken.glb', data)
            self.assertEqual(store_inside.spans(os.path.join(self.a.root, 'assets/props/kit/broken.glb')), [])


if __name__ == '__main__':
    unittest.main()
