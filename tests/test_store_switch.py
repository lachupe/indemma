import json
import os
import shutil
import subprocess
import sys
import unittest
from unittest import mock

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(os.path.dirname(HERE), 'tools'))
import store_check  # noqa: E402
import store_clone  # noqa: E402
import store_inside  # noqa: E402
import store_switch  # noqa: E402
import store_world_files  # noqa: E402
import test_store_check  # noqa: E402
from git_store_support import disable_git_store_maintenance  # noqa: E402
from test_store_check import run  # noqa: E402
from test_store_inside import INDEX, PICTURE, PROPS, STORE, model, settings  # noqa: E402

AS = ('-c', 'user.email=t@example.com', '-c', 'user.name=t', '-c', 'commit.gpgsign=false')


class Store(test_store_check.StoreProject, unittest.TestCase):
    def setUp(self):
        super().setUp()
        self.one, self.two = b'\xff\xd8first picture' * 9, b'\xff\xd8second picture' * 7
        self.a.write(PROPS + 'kit/barrel.glb', model(self.one))
        self.a.write(PROPS + 'kit/barrel.glb.import', b'[remap]\nuid="uid://abc"\n')
        self.a.write(PROPS + PICTURE, self.one)
        self.a.write(PROPS + PICTURE + '.import', settings(PICTURE))
        self.a.write(PROPS + '.gdignore', b'')
        run('git', 'init', '-q', '-b', 'main', self.a.root)
        disable_git_store_maintenance(self.a.root)

    def pushed(self, machine=None, **options):
        code, stop, out = (machine or self.a).call(store_check.push, **options)
        self.assertEqual((code, stop), (0, ''), out)
        return out

    def named_by_main(self):
        run('git', '-C', self.a.root, 'add', 'data/store.json')
        run('git', '-C', self.a.root, *AS, 'commit', '-qm', 'record')
        run('git', '-C', self.a.root, 'update-ref', 'refs/remotes/origin/main', 'HEAD')

    def other(self, name, remote, record=None):
        machine = test_store_check.Machine(self.tmp.name, name, remote)
        machine.write('indemma/data/store.json', record or self.a.read('indemma/data/store.json'))
        machine.write('indemma/data/world/world.json', self.a.read('indemma/data/world/world.json'))
        self.catalogues(machine)
        return machine

    def out(self, *args, repo=None):
        return subprocess.run(['git', '-C', repo or self.a.repo, *args], capture_output=True, text=True, check=True).stdout.strip()


class Guard(Store):
    def old_push(self):
        with mock.patch.object(store_inside, 'find', return_value={}), mock.patch.object(store_inside, 'write_index'):
            return self.a.call(store_check.push, only=['props', 'murals'])

    def test_a_picture_kept_inside_its_model_is_not_stored_again_by_an_older_tool(self):
        self.pushed()
        before = self.out('rev-parse', 'HEAD')
        self.a.write(PROPS + 'kit/barrel.glb', model(self.one, body=b'another mesh'))
        self.a.write('indemma/assets/murals/wall.bin', b'a second pack of the same push')
        with self.assertRaises(subprocess.CalledProcessError) as caught:
            self.old_push()
        self.assertIn('Merge indemma\'s main', caught.exception.stderr)
        self.assertNotIn('Still there', caught.exception.stderr)
        self.assertEqual(self.out('rev-parse', 'HEAD'), before)
        self.assertEqual(self.out('status', '--porcelain'), '', 'nothing is left for the next push to take along')
        self.pushed(only=['props'])
        self.assertNotIn('packs/murals', self.out('ls-tree', '-r', '--name-only', 'HEAD'))
        self.assertFalse(os.path.exists(os.path.join(self.a.beside, STORE + PICTURE)))
        self.assertTrue(os.path.exists(os.path.join(self.a.beside, INDEX)))

    def test_a_pack_moved_by_a_refused_commit_comes_back_and_the_rest_is_named(self):
        self.a.write('indemma/assets/murals/wall.bin', b'a wall ' * 90)
        self.pushed()
        os.makedirs(os.path.join(self.a.repo, 'packs/other'))
        run('git', '-C', self.a.repo, 'mv', 'packs/murals/wall.bin', 'packs/other/wall.bin')
        self.a.write(STORE + PICTURE, self.one)
        mine = self.a.write('indemma-store/maps/mine.xml', b'mine')
        run('git', '-C', self.a.repo, 'add', '-A')
        done = subprocess.run(['git', '-C', self.a.repo, *AS, 'commit', '-qm', 'x'], capture_output=True, text=True)
        self.assertNotEqual(done.returncode, 0)
        self.assertIn('takes them: maps/mine.xml', done.stderr)
        self.assertEqual(self.out('diff', '--cached', '--name-only', '--no-renames'), 'maps/mine.xml')
        self.assertTrue(os.path.exists(os.path.join(self.a.repo, 'packs/murals/wall.bin')))
        self.assertTrue(os.path.exists(mine))

    def test_a_baked_world_is_not_pushed_as_a_branch(self):
        self.pushed()
        for branch in ('world', 'world-prev'):
            done = subprocess.run(['git', '-C', self.a.repo, 'push', '-q', 'origin', f'HEAD:refs/heads/{branch}'], capture_output=True, text=True)
            self.assertNotEqual(done.returncode, 0)
            self.assertIn('no longer used', done.stderr)
        self.assertEqual(self.out('for-each-ref', '--format=%(refname)', repo=self.remote), 'refs/heads/main')

    def test_a_hook_of_someone_else_stays_and_is_named(self):
        hook = os.path.join(self.a.repo, '.git/hooks/pre-commit')
        os.makedirs(os.path.dirname(hook), exist_ok=True)
        with open(hook, 'w', encoding='utf-8') as out:
            out.write('#!/bin/sh\nexit 0\n')
        os.chmod(hook, 0o755)
        self.assertEqual([os.path.realpath(f) for f in store_clone.guard(store_check, self.a.repo)], [os.path.realpath(hook)])
        with open(hook, encoding='utf-8') as handle:
            self.assertIn('exit 0', handle.read())
        self.assertTrue(os.access(os.path.join(self.a.repo, '.git/hooks/pre-push'), os.X_OK))


class Address(Store):
    def test_a_checkout_of_another_store_pushes_and_records_nothing(self):
        self.pushed()
        record = store_check.load_record(self.a.root)
        here, there = 'https://github.com/someone/old-store', 'https://github.com/someone/new-store'
        cases = ((here, here, ''), (here, there, 'new-store'), (here + '.git', here, ''), ('git@github.com:someone/new-store.git', there, ''))
        for origin, wanted, said in cases:
            with self.subTest(origin=origin, wanted=wanted), mock.patch.object(store_clone, 'origin', return_value=origin), \
                    mock.patch.object(store_check, 'main_record', return_value={**record, 'store': wanted}):
                why = store_clone.other_store(store_check, self.a.root, self.a.repo)
                self.assertEqual(bool(why), bool(said))
                self.assertIn(said, why)
                if said:
                    code, stop, _ = self.a.call(store_check.push)
                    self.assertEqual(code, 'stop')
                    self.assertIn('store_switch.py clone', stop)

    def test_a_version_only_the_old_store_has_is_named_with_its_way_back(self):
        self.pushed()
        record = store_check.load_record(self.a.root)
        record['packs']['props']['sha256'] = '0' * 64
        self.a.write('indemma/data/store.json', json.dumps(record).encode())
        with mock.patch.object(store_clone, 'origin', return_value='https://github.com/someone/new-store.git'), self.a.here():
            said = store_check.show(store_check.report(self.a.root))
        self.assertIn(f'fetch {store_clone.FORMER}.git main:{store_clone.ARCHIVE}', said)
        for origin in (store_clone.FORMER, self.remote):
            with mock.patch.object(store_clone, 'origin', return_value=origin):
                self.assertEqual(store_clone.older_history(store_check, self.a.repo), '')

    def test_a_change_over_that_stopped_halfway_is_to_be_finished(self):
        self.pushed()
        old, new = store_clone.FORMER, 'https://github.com/someone/new-store'
        cases = ((old, old, False), (old, new, True), (new, old, True), (new, new, True))
        for archive in (False, True):
            if archive:
                run('git', '-C', self.a.repo, 'update-ref', store_clone.ARCHIVE, 'HEAD')
            for origin, wanted, half in cases:
                with self.subTest(archive=archive, origin=origin, wanted=wanted), mock.patch.object(store_clone, 'origin', return_value=origin), \
                        mock.patch.object(store_check, 'main_record', return_value={'store': wanted}):
                    why = store_clone.other_store(store_check, self.a.root, self.a.repo)
                    self.assertEqual(f'clone {new}.git finishes it' in why, archive and half)
                    if archive:
                        self.assertEqual(bool(why), half)
                        code, stop, _ = self.a.call(store_check.pull)
                        self.assertEqual('finishes it' in stop, origin == new, (code, stop))

    def test_after_the_change_over_the_advice_is_to_land_the_record(self):
        self.pushed()
        old = self.out('commit-tree', 'HEAD^{tree}', '-m', 'the old history')
        run('git', '-C', self.a.repo, 'update-ref', store_clone.ARCHIVE, old)
        with mock.patch.object(store_clone, 'origin', return_value='https://github.com/someone/new-store'), \
                mock.patch.object(store_check, 'main_record', return_value={'store': 'https://github.com/someone/old-store'}):
            why = store_clone.other_store(store_check, self.a.root, self.a.repo)
        self.assertIn('land the new data/store.json', why)
        self.assertNotIn('store_switch.py clone', why)

    def test_the_record_names_the_store_the_checkout_belongs_to(self):
        with mock.patch.object(store_clone, 'origin', return_value='git@github.com:someone/new-store.git'):
            self.assertEqual(store_clone.address({'store': 'x'}, store_check, self.a.repo), 'https://github.com/someone/new-store')
        self.assertEqual(store_clone.address({'store': 'x'}, store_check, self.a.repo), 'x', 'a checkout of no GitHub store keeps the record\'s')


class Switch(Store):
    def setUp(self):
        super().setUp()
        self.old = b'\xff\xd8oldest picture' * 8
        self.a.write(PROPS + 'kit/barrel.glb', model(self.old))
        self.a.write(PROPS + PICTURE, self.old)
        self.pushed()
        self.named_by_main()
        run('git', '-C', self.a.root, 'tag', 'v0.1.0')
        self.of_release = self.a.read('indemma/data/store.json')
        self.a.write(PROPS + 'kit/barrel.glb', model(self.one))
        self.a.write(PROPS + PICTURE, self.one)
        self.pushed()
        self.named_by_main()
        self.mains = self.a.read('indemma/data/store.json')
        self.a.write(PROPS + 'kit/barrel.glb', model(self.two))
        self.a.write(PROPS + PICTURE, self.two)
        self.a.write(PROPS + 'kit/big.bin', os.urandom(3000))
        self.a.write(PROPS + 'kit/big_two.bin', os.urandom(3000))
        self.pushed()
        self.newest = self.a.read('indemma/data/store.json')
        self.new = os.path.join(self.tmp.name, 'new.git')
        run('git', 'init', '-q', '--bare', '-b', 'main', self.new)
        disable_git_store_maintenance(self.new)
        self.built = os.path.join(self.tmp.name, 'built')

    def build(self, limit=4000):
        with self.a.here():
            store_switch.build(self.a.root, self.a.repo, self.built, limit)

    def moved(self):
        self.build()
        with self.a.here():
            store_switch.push(self.built, self.new)
            store_switch.copy_files(self.a.repo, self.new)

    def test_the_new_store_gives_the_packs_of_main_a_release_and_the_newest(self):
        before = self.out('rev-parse', 'refs/heads/main', repo=self.remote)
        self.moved()
        self.assertGreater(int(self.out('rev-list', '--count', 'main', repo=self.new)), 2, 'sent in parts')
        self.assertEqual(self.out('rev-parse', 'main^{tree}', repo=self.new), self.out('rev-parse', 'main^{tree}', repo=self.remote))
        self.assertEqual(self.out('rev-parse', 'refs/heads/main', repo=self.remote), before)
        self.assertEqual(sorted(os.listdir(self.new + '.files')), sorted(os.listdir(self.remote + '.files')))
        for name, record, picture in (('of-release', self.of_release, self.old), ('of-main', self.mains, self.one), ('of-newest', self.newest, self.two)):
            machine = self.other(name, self.new, record)
            code, stop, out = machine.call(store_check.pull)
            self.assertEqual((code, stop), (0, ''), out)
            self.assertEqual(machine.read(PROPS + PICTURE), picture)
            self.assertEqual(machine.read('indemma/data/world/height_fine.bin'), self.grid)

    def test_a_picture_stored_twice_before_is_stored_once_in_the_new_store(self):
        with mock.patch.object(store_inside, 'find', return_value={}), mock.patch.object(store_inside, 'write_index'), \
                mock.patch.object(store_clone, 'HOOKS', ()):
            os.remove(os.path.join(self.a.repo, '.git/hooks/pre-commit'))
            self.a.write(PROPS + 'kit/barrel.glb', model(self.two, body=b'mesh two'))
            self.pushed()
        self.assertIn('packs/props/' + PICTURE, self.out('ls-tree', '-r', '--name-only', 'main', repo=self.remote))
        self.moved()
        self.assertNotIn('packs/props/' + PICTURE + '\n', self.out('ls-tree', '-r', '--name-only', 'main', repo=self.new))
        machine = self.other('fresh', self.new)
        code, stop, out = machine.call(store_check.pull)
        self.assertEqual((code, stop), (0, ''), out)
        self.assertEqual(machine.read(PROPS + PICTURE), self.two)

    def test_a_broken_push_goes_on_where_it_stopped_and_a_foreign_store_is_refused(self):
        self.build()
        first = self.out('rev-list', '--reverse', 'main', repo=self.built).split()[0]
        run('git', '-C', self.built, 'push', '-q', self.new, f'{first}:refs/heads/main')
        with self.a.here() as out:
            store_switch.push(self.built, self.new)
        self.assertNotIn('sent     1 of', out.getvalue())
        self.assertEqual(self.out('rev-parse', 'main', repo=self.new), self.out('rev-parse', 'main', repo=self.built))
        with self.a.here(), self.assertRaises(store_check.Stop):
            store_switch.push(self.built, self.remote)

    def test_a_checkout_changes_over_and_keeps_the_old_history(self):
        self.moved()
        old = self.out('rev-parse', 'HEAD')
        run('git', '-C', self.a.repo, 'update-ref', store_switch.OLD_WORLDS[0], 'HEAD')
        with self.a.here():
            store_switch.clone(self.a.repo, self.new)
            store_check.write_record(self.a.root, self.a.repo, {})
        self.assertEqual(self.out('rev-parse', store_switch.ARCHIVE), old)
        self.assertEqual(self.out('rev-parse', 'HEAD'), self.out('rev-parse', 'main', repo=self.new))
        self.assertEqual(self.out('status', '--porcelain'), '')
        self.assertNotIn('origin/world', self.out('for-each-ref'))
        self.assertEqual(self.record(self.a)['commit'], self.out('rev-parse', 'HEAD'))
        code, stop, out = self.a.call(store_check.pull)
        self.assertEqual((code, stop), (0, ''), out)
        self.a.write(PROPS + 'kit/new.bin', b'after the switch')
        before = self.out('rev-parse', 'main', repo=self.remote)
        self.pushed()
        self.assertIn('kit/new.bin', self.out('ls-tree', '-r', '--name-only', 'main', repo=self.new))
        self.assertEqual(self.out('rev-parse', 'main', repo=self.remote), before, 'the old store takes nothing more')

    def test_a_push_after_the_build_is_not_lost(self):
        self.moved()
        self.a.write(PROPS + 'kit/late.bin', b'pushed after the build')
        self.pushed()
        origin = self.out('remote', 'get-url', 'origin')
        with self.a.here(), self.assertRaisesRegex(store_check.Stop, 'build again'):
            store_switch.clone(self.a.repo, self.new)
        self.assertEqual(self.out('remote', 'get-url', 'origin'), origin)
        self.assertEqual(self.out('for-each-ref', store_switch.ARCHIVE), '')
        run('git', '-C', self.a.repo, 'update-ref', store_switch.ARCHIVE, 'HEAD~1')
        shutil.rmtree(self.built)
        shutil.rmtree(self.new)
        run('git', 'init', '-q', '--bare', '-b', 'main', self.new)
        disable_git_store_maintenance(self.new)
        late = self.out('rev-parse', 'HEAD')
        self.moved()
        with self.a.here():
            store_switch.clone(self.a.repo, self.new)
        self.assertEqual(self.out('rev-parse', store_switch.ARCHIVE), late, 'a change over that stopped before the late push goes on')

    def test_a_second_change_over_by_another_spelling_keeps_the_old_history(self):
        self.moved()
        old = self.out('rev-parse', 'HEAD')
        with self.a.here() as out:
            store_switch.clone(self.a.repo, self.new)
            self.pushed()
            with mock.patch.object(store_clone, 'slug', return_value='someone/new-store'):
                store_switch.clone(self.a.repo, self.new + '/')
        self.assertIn('already', out.getvalue())
        self.assertEqual(self.out('rev-parse', store_switch.ARCHIVE), old)

    def test_an_interrupted_change_over_is_finished_by_the_next(self):
        self.moved()
        old, true_git = self.out('rev-parse', 'HEAD'), store_check.git
        for stop in ('set-url', 'reset'):
            def git(repo, *args, stop=stop, **how):
                if stop in args:
                    raise KeyboardInterrupt
                return true_git(repo, *args, **how)
            with self.a.here(), mock.patch.object(store_check, 'git', git), self.assertRaises(KeyboardInterrupt):
                store_switch.clone(self.a.repo, self.new)
            self.assertEqual(self.out('rev-parse', 'HEAD'), old)
        os.remove(os.path.join(self.a.repo, '.git/hooks/pre-commit'))
        with self.a.here():
            store_switch.clone(self.a.repo, self.new)
        self.assertEqual(self.out('rev-parse', 'HEAD'), self.out('rev-parse', 'main', repo=self.new))
        self.assertEqual(self.out('rev-parse', store_switch.ARCHIVE), old)
        self.assertTrue(os.path.exists(os.path.join(self.a.repo, '.git/hooks/pre-commit')))
        with self.a.here(), self.assertRaisesRegex(store_check.Stop, 'before its clone changes over'):
            store_switch.copy_files(self.a.repo, self.new)

    def test_a_checkout_with_work_of_its_own_does_not_change_over(self):
        self.moved()
        origin = self.out('remote', 'get-url', 'origin')
        file = self.a.write('indemma-store/maps/mine.xml', b'mine')
        with self.a.here(), self.assertRaises(store_check.Stop):
            store_switch.clone(self.a.repo, self.new)
        run('git', '-C', self.a.repo, 'add', file)
        run('git', '-C', self.a.repo, 'commit', '-qm', 'mine')
        with self.a.here(), self.assertRaises(store_check.Stop):
            store_switch.clone(self.a.repo, self.new)
        self.assertEqual(self.out('remote', 'get-url', 'origin'), origin)

    def test_work_done_after_the_change_over_is_not_advised_away(self):
        self.moved()
        old = self.out('rev-parse', 'HEAD')
        with self.a.here():
            store_switch.clone(self.a.repo, self.new)
        known = os.path.join(self.a.repo, self.out('ls-files').splitlines()[0])
        mine = self.a.write('indemma-store/maps/mine.xml', b'mine')
        run('git', '-C', self.a.repo, 'add', mine)
        run('git', '-C', self.a.repo, *AS, 'commit', '-qm', 'never pushed')
        loose = self.a.write('indemma-store/maps/loose.xml', b'loose')
        with self.a.here(), self.assertRaises(store_check.Stop) as own:
            store_switch.clone(self.a.repo, self.new)
        self.assertNotIn('reset --hard', str(own.exception))
        run('git', '-C', self.a.repo, 'reset', '-q', '--hard', old)
        with self.a.here(), self.assertRaises(store_check.Stop) as half:
            store_switch.clone(self.a.repo, self.new)
        self.assertIn('maps/loose.xml', str(half.exception))
        self.assertNotIn('reset --hard', str(half.exception))
        with open(known, 'ab') as out:
            out.write(b'half written')
        with self.a.here(), self.assertRaisesRegex(store_check.Stop, 'reset --hard.*maps/loose.xml'):
            store_switch.clone(self.a.repo, self.new)
        os.remove(loose)
        run('git', '-C', self.a.repo, 'reset', '-q', '--hard', store_switch.ARCHIVE)
        with self.a.here():
            store_switch.clone(self.a.repo, self.new)
        self.assertEqual(self.out('rev-parse', 'HEAD'), self.out('rev-parse', 'main', repo=self.new))

    def test_a_release_file_that_does_not_arrive_is_named(self):
        with self.a.here(), mock.patch.object(store_world_files.Folder, 'send'), self.assertRaises(store_check.Stop):
            store_switch.copy_files(self.a.repo, self.new)
        name = os.listdir(self.remote + '.files')[0]
        shutil.copyfile(os.path.join(self.remote + '.files', name), os.path.join(self.tmp.name, 'kept'))
        with self.a.here():
            store_switch.copy_files(self.a.repo, self.new)
            store_switch.copy_files(self.a.repo, self.new)
        with open(os.path.join(self.new + '.files', name), 'rb') as got, open(os.path.join(self.tmp.name, 'kept'), 'rb') as want:
            self.assertEqual(got.read(), want.read())


if __name__ == '__main__':
    unittest.main()
