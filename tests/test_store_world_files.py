from __future__ import annotations

import json
import os
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, ROOT)
import store_check  # noqa: E402
import store_world_files as world_files  # noqa: E402

from tests.git_store_support import disable_git_store_maintenance  # noqa: E402
from tests.test_store_check import Machine, StoreProject, run  # noqa: E402

GH = '''#!/usr/bin/env python3
import hashlib, json, os, re, sys
state = os.environ['FAKE_GH']
args = sys.argv[2:]
db = json.load(open(state)) if os.path.exists(state) else {'releases': [], 'assets': {}, 'calls': []}
flags = {'-X', '-f', '-F', '-H', '--input'}
values, path, at = {}, '', 0
while at < len(args):
    if args[at] in flags:
        values.setdefault(args[at], []).append(args[at + 1]); at += 2
    elif args[at].startswith('-'):
        at += 1
    else:
        path = args[at]; at += 1
method = values.get('-X', ['GET'])[0]
db['calls'].append(method + ' ' + path)
if os.environ.get('FAKE_GH_DOWN'):
    sys.exit('HTTP 503')
if method == 'POST' and path.endswith('/releases'):
    given = dict(v.split('=', 1) for v in values['-f'] + values['-F'])
    db['releases'].append({'id': 7, 'tag_name': given['tag_name'], 'draft': given['draft'] == 'true'})
    print(json.dumps(db['releases'][-1]))
elif method == 'POST':
    name = path.split('?name=')[1]
    data = open(values['--input'][0], 'rb').read()
    if name in db['assets']: sys.exit('HTTP 422 already_exists')
    number = len(db['calls'])
    keep = data[:len(data) // 2] if os.environ.get('FAKE_GH_CUT') else data
    open(state + str(number), 'wb').write(keep)
    db['assets'][name] = {'id': number, 'name': name, 'size': len(keep), 'state': 'starter' if len(keep) < len(data) else 'uploaded',
                          'created_at': '2026-12-30T00:00:%02dZ' % number, 'digest': 'sha256:' + hashlib.sha256(keep).hexdigest()}
elif method == 'DELETE':
    number = int(path.rsplit('/', 1)[1])
    db['assets'] = {n: a for n, a in db['assets'].items() if a['id'] != number}
elif path.endswith('/assets?per_page=100'):
    rows = list(db['assets'].values())
    print(json.dumps([rows[:1], rows[1:]]))
elif path.endswith('/releases?per_page=100'):
    print(json.dumps([db['releases']]))
else:
    sys.stdout.buffer.write(open(state + path.rsplit('/', 1)[1], 'rb').read())
json.dump(db, open(state, 'w'))
'''


class WorldFiles(StoreProject, unittest.TestCase):
    def setUp(self):
        super().setUp()
        self.folder = self.remote + '.files'
        self.game = os.path.join(self.tmp.name, 'game.git')
        run('git', 'init', '-q', '--bare', '-b', 'main', self.game)
        disable_git_store_maintenance(self.game)
        run('git', 'init', '-q', '-b', 'main', self.a.root)
        disable_git_store_maintenance(self.a.root)
        run('git', '-C', self.a.root, 'remote', 'add', 'origin', self.game)

    def bake(self, grid, branch='main', tag=None, sent=False):
        self.a.write('indemma/data/world/height_fine.bin', grid)
        self.a.baked(self.map, grid)
        code, stop, out = self.a.call(store_check.push, take_mine=True)
        self.assertEqual((code, stop), (0, ''), out)
        run('git', '-C', self.a.root, 'add', 'data/store.json')
        run('git', '-C', self.a.root, '-c', 'user.email=t@example.com', '-c', 'user.name=t', '-c', 'commit.gpgsign=false',
            'commit', '-qm', grid.decode())
        run('git', '-C', self.a.root, 'push', '-q', '--force', 'origin', f'HEAD:refs/heads/{branch}')
        if tag:
            run('git', '-C', self.a.root, 'tag', tag)
            run('git', '-C', self.a.root, 'push', '-q', 'origin', tag)
        world = self.record(self.a)['packs']['world']
        if not sent:
            os.remove(os.path.join(self.folder, self.name(world)))
        return world, self.a.read('indemma/data/store.json')

    def files(self, **how):
        code, stop, out = self.a.call(lambda root: world_files.command(store_check, root, self.a.repo, **how))
        return code, stop, out

    def name(self, world):
        return world_files.file_name(world['store'], world['commit'])

    def forget_old_worlds(self):
        for args in (('reflog', 'expire', '--expire=now', '--all'), ('gc', '-q', '--prune=now')):
            run('git', '-C', self.remote, *args)

    def fresh(self, record, name='fresh'):
        machine = Machine(self.tmp.name, name, self.remote)
        machine.write('indemma/data/store.json', record)
        machine.baked(self.map, b'GRID-1')
        code, stop, out = machine.call(store_check.pull)
        return machine, code, stop + out

    def replaced(self):
        first, record = self.bake(b'GRID-1')
        self.assertEqual(self.files(do_send=True)[0], 0)
        self.bake(b'GRID-2')
        self.bake(b'GRID-3')
        self.forget_old_worlds()
        return first, record

    def test_a_replaced_bake_comes_back_from_its_own_file(self):
        first, record = self.replaced()
        machine, code, said = self.fresh(record)
        self.assertEqual(code, 0, said)
        self.assertIn('taken from its release file', said)
        self.assertEqual(machine.read('indemma/data/world/height_fine.bin'), b'GRID-1')
        self.assertTrue(store_check.has_commit(machine.repo, first['commit']))
        self.assertFalse([f for f in os.listdir(os.path.join(machine.repo, '.git')) if f.endswith('.part')])

    def test_a_new_bake_leaves_the_earlier_file_as_it_was(self):
        first, _ = self.bake(b'GRID-1')
        self.files(do_send=True)
        file = os.path.join(self.folder, self.name(first))
        before = world_files.sha256(file)
        second, _ = self.bake(b'GRID-2')
        code, _, out = self.files(do_send=True)
        self.assertEqual(code, 0, out)
        self.assertEqual(sorted(os.listdir(self.folder)), sorted([self.name(first), self.name(second)]))
        self.assertEqual(world_files.sha256(file), before)
        self.assertEqual(self.files(do_send=True)[2], world_files.DONE + '\n')

    def test_a_missing_cut_changed_or_wrong_file_is_named_and_the_pull_fails(self):
        first, record = self.replaced()
        file = os.path.join(self.folder, self.name(first))
        with open(file, 'rb') as handle:
            good = handle.read()
        other = os.path.join(self.tmp.name, 'other.bundle')
        world_files.make(store_check, self.a.repo, self.record(self.a)['packs']['world']['commit'], other)
        with open(other, 'rb') as handle:
            wrong = handle.read()
        middle = len(good) - 60
        cases = {'cut': good[:-40], 'changed': good[:middle] + bytes(b ^ 255 for b in good[middle:middle + 8]) + good[middle + 8:],
                 'wrong': wrong, 'missing': None}
        for case, data in cases.items():
            with self.subTest(case):
                if data is None:
                    os.remove(file)
                else:
                    with open(file, 'wb') as handle:
                        handle.write(data)
                machine, code, said = self.fresh(record, case)
                self.assertNotEqual(code, 0)
                self.assertIn(self.name(first), said)
                self.assertEqual(store_check.git(machine.repo, 'for-each-ref', world_files.REFS).stdout, '')

    def test_a_pull_that_has_its_bake_asks_for_no_file(self):
        self.bake(b'GRID-1')
        with mock.patch.object(world_files, 'place', side_effect=AssertionError('asked')):
            code, stop, out = self.a.call(store_check.pull)
        self.assertEqual((code, stop), (0, ''), out)

    def test_prune_keeps_what_main_a_release_or_a_branch_names_and_the_newest(self):
        kept = [self.bake(b'GRID-TAG', tag='v0.1.0')[0], self.bake(b'GRID-BRANCH', branch='feat/x')[0]]
        world_files.send(store_check, self.a.repo, kept[0]['store'], kept[0]['commit'])
        world_files.send(store_check, self.a.repo, kept[1]['store'], kept[1]['commit'])
        spare = self.bake(b'GRID-SPARE')[0]
        self.files(do_send=True)
        kept.append(self.bake(b'GRID-MAIN')[0])
        self.files(do_send=True)
        for at, world in enumerate([*kept[:2], spare, kept[2]]):
            os.utime(os.path.join(self.folder, self.name(world)), (1000 + at, 1000 + at))
        with mock.patch.object(world_files, 'KEEP_LAST', 1):
            code, _, out = self.files(prune=True)
            self.assertEqual(code, 0)
            self.assertIn(f'would remove  {self.name(spare)}', out)
            self.assertEqual(len(os.listdir(self.folder)), 4)
            self.files(prune=True, yes=True)
        self.assertEqual(sorted(os.listdir(self.folder)), sorted(self.name(w) for w in kept))
        self.assertIn('v0.1.0', self.files()[2])

    def test_the_newest_files_stay_though_nothing_names_them(self):
        spare = self.bake(b'GRID-1')[0]
        self.files(do_send=True)
        self.bake(b'GRID-2')
        self.files(prune=True, yes=True)
        self.assertEqual(os.listdir(self.folder), [self.name(spare)])

    def test_prune_removes_nothing_when_a_branch_or_its_record_cannot_be_read(self):
        self.bake(b'GRID-1')
        self.files(do_send=True)
        self.a.write('indemma/data/store.json', b'{"packs": ')
        run('git', '-C', self.a.root, 'add', 'data/store.json')
        run('git', '-C', self.a.root, '-c', 'user.email=t@example.com', '-c', 'user.name=t', '-c', 'commit.gpgsign=false', 'commit', '-qm', 'bad')
        run('git', '-C', self.a.root, 'push', '-q', 'origin', 'HEAD:refs/heads/broken')
        with mock.patch.object(world_files, 'KEEP_LAST', 0):
            code, stop, _ = self.files(prune=True, yes=True)
            self.assertEqual(code, 'stop')
            self.assertIn('broken', stop)
            run('git', '-C', self.a.root, 'remote', 'set-url', 'origin', self.game + '-gone')
            code, stop, _ = self.files(prune=True, yes=True)
            self.assertEqual(code, 'stop')
        self.assertEqual(len(os.listdir(self.folder)), 1)

    def test_a_file_that_does_not_arrive_whole_is_said(self):
        self.bake(b'GRID-1')

        def cut(place, file, name):
            os.makedirs(place.folder, exist_ok=True)
            with open(file, 'rb') as source, open(os.path.join(place.folder, name), 'wb') as out:
                out.write(source.read()[:-9])

        with mock.patch.object(world_files.Folder, 'send', cut):
            code, _, out = self.files(do_send=True)
        self.assertEqual(code, 1)
        self.assertIn('did not arrive whole', out)

    def test_a_bake_whose_upload_failed_is_sent_after_later_bakes_landed(self):
        first = self.bake(b'GRID-1')[0]
        for grid in (b'GRID-2', b'GRID-3', b'GRID-4'):
            with mock.patch.object(world_files.Folder, 'send', side_effect=world_files.Unreachable('HTTP 503')):
                code, _, out = self.files(do_send=True)
            self.assertEqual(code, 1)
            self.assertIn('NOT sent', out)
            self.assertNotIn(world_files.DONE, out)
            self.bake(grid)
            for args in (('reflog', 'expire', '--expire=now', '--all'), ('prune', '--expire=now')):
                run('git', '-C', self.a.repo, *args)
        for sent in (2, 4):
            code, _, out = self.files(do_send=True)
            self.assertEqual(code, 0, out)
            self.assertEqual(len(os.listdir(self.folder)), sent)
        self.assertIn(self.name(first), os.listdir(self.folder))
        self.assertEqual(store_check.git(self.a.repo, 'for-each-ref', world_files.UNSENT).stdout, '')

    def test_a_failed_bake_is_sent_after_a_branch_with_its_own_bake_lands_by_merge(self):
        self.bake(b'GRID-0')
        run('git', '-C', self.a.root, 'branch', 'side')
        first = self.bake(b'GRID-1')[0]
        with mock.patch.object(world_files.Folder, 'send', side_effect=world_files.Unreachable('HTTP 503')):
            self.files(do_send=True)
        run('git', '-C', self.a.root, 'checkout', '-q', '--force', 'side')
        second = self.bake(b'GRID-2', branch='side')[0]
        run('git', '-C', self.a.root, '-c', 'user.email=t@example.com', '-c', 'user.name=t', '-c', 'commit.gpgsign=false',
            'merge', '-q', '-X', 'ours', '-m', 'main into side', 'main')
        run('git', '-C', self.a.root, 'push', '-q', 'origin', 'HEAD:refs/heads/main')
        self.assertEqual(self.record(self.a)['packs']['world']['commit'], second['commit'])
        for _ in range(2):
            code, _, out = self.files(do_send=True)
            self.assertEqual(code, 0, out)
        self.assertIn(self.name(first), os.listdir(self.folder))
        self.assertIn(self.name(second), os.listdir(self.folder))

    def test_main_s_bake_is_held_though_the_game_repository_cannot_be_reached(self):
        world = self.bake(b'GRID-1')[0]
        run('git', '-C', self.a.root, 'remote', 'set-url', 'origin', self.game + '-gone')
        self.assertEqual(self.files(do_send=True)[0], 'stop')
        held = store_check.git(self.a.repo, 'for-each-ref', '--format=%(refname)', world_files.UNSENT).stdout.split()
        self.assertEqual(held, [world_files.UNSENT + world['commit']])

    def test_one_bake_that_cannot_be_packed_holds_back_no_other(self):
        broken = self.bake(b'GRID-1')[0]
        good = self.bake(b'GRID-2')[0]
        true_make = world_files.make

        def make(sc, repo, commit, file):
            if commit == broken['commit']:
                raise subprocess.CalledProcessError(128, 'git bundle')
            true_make(sc, repo, commit, file)

        with mock.patch.object(world_files, 'make', make):
            code, _, out = self.files(do_send=True)
        self.assertEqual(code, 1)
        self.assertIn(f'NOT sent {self.name(broken)}', out)
        self.assertEqual(os.listdir(self.folder), [self.name(good)])

    def test_bakes_that_can_never_be_sent_do_not_take_the_places_of_the_others(self):
        broken = [self.bake(f'GRID-{n}'.encode())[0] for n in range(2)]
        good = self.bake(b'GRID-GOOD')[0]
        for world in broken:
            store_check.git(self.a.repo, 'update-ref', world_files.UNSENT + world['commit'], world['commit'])
        worlds = {w['commit']: {'store': w['store'], 'why': ['landed']} for w in [*broken, good]}
        true_make = world_files.make

        def make(sc, repo, commit, file):
            if commit != good['commit']:
                raise subprocess.CalledProcessError(128, 'git bundle')
            true_make(sc, repo, commit, file)

        with mock.patch.object(world_files, 'to_send', return_value=worlds), mock.patch.object(world_files, 'make', make):
            self.assertEqual(self.files(do_send=True)[0], 1)
        self.assertEqual(os.listdir(self.folder), [self.name(good)])

    def test_a_held_bake_nothing_recent_names_is_still_sent(self):
        old, newest = self.bake(b'GRID-OLD')[0], self.bake(b'GRID-NEW')[0]
        store_check.git(self.a.repo, 'update-ref', world_files.UNSENT + old['commit'], old['commit'])
        worlds = {newest['commit']: {'store': newest['store'], 'why': ['main']}}
        with mock.patch.object(world_files, 'to_send', return_value=worlds):
            code, _, out = self.files(do_send=True)
        self.assertEqual(code, 0, out)
        self.assertIn('held here', out)
        self.assertEqual(sorted(os.listdir(self.folder)), sorted([self.name(old), self.name(newest)]))

    def test_an_unreadable_branch_stops_no_send_and_a_branch_is_no_release_by_its_name(self):
        world = self.bake(b'GRID-1')[0]
        unlanded = self.bake(b'GRID-2', branch='v2-try')[0]
        self.a.write('indemma/data/store.json', b'<<<<<<< ours')
        run('git', '-C', self.a.root, 'add', 'data/store.json')
        run('git', '-C', self.a.root, '-c', 'user.email=t@example.com', '-c', 'user.name=t', '-c', 'commit.gpgsign=false', 'commit', '-qm', 'bad')
        run('git', '-C', self.a.root, 'push', '-q', 'origin', 'HEAD:refs/heads/broken')
        code, stop, out = self.files(do_send=True)
        self.assertEqual((code, stop), (0, ''), out)
        self.assertEqual(os.listdir(self.folder), [self.name(world)])
        self.assertNotIn(self.name(unlanded), out)

    def test_main_s_own_bake_gone_from_the_checkout_is_a_fault(self):
        self.bake(b'GRID-1')
        with mock.patch.object(store_check, 'has_commit', return_value=False):
            code, _, out = self.files(do_send=True)
        self.assertEqual(code, 1)
        self.assertIn('NOT sent', out)

    def test_two_bakes_are_sent_a_run_and_main_s_is_first(self):
        worlds = [self.bake(f'GRID-{n}'.encode(), tag=f'v0.{n}.0')[0] for n in range(3)]
        kinds = ['release v0.0.0', 'release v0.1.0', 'main']
        wanted = {w['commit']: {'store': w['store'], 'why': [kind]} for w, kind in zip(worlds, kinds, strict=True)}
        for world in worlds:
            store_check.git(self.a.repo, 'update-ref', 'refs/keep/' + world['commit'], world['commit'])
        with mock.patch.object(world_files, 'to_send', return_value=wanted):
            _, _, out = self.files(do_send=True)
            self.assertEqual(sorted(os.listdir(self.folder)), sorted([self.name(worlds[2]), self.name(worlds[0])]))
            self.assertIn('later', out)
            self.files(do_send=True)
        self.assertEqual(len(os.listdir(self.folder)), 3)

    def test_only_the_newest_taken_bakes_stay_in_the_checkout(self):
        worlds = [self.bake(f'GRID-{n}'.encode())[0] for n in range(5)]
        for world in worlds:
            store_check.git(self.a.repo, 'update-ref', world_files.REFS + world['commit'], world['commit'])
        world_files.trim_local(store_check, self.a.repo, worlds[0]['commit'])
        held = store_check.git(self.a.repo, 'for-each-ref', '--format=%(refname)', world_files.REFS).stdout.split()
        self.assertEqual(len(held), world_files.KEEP_LOCAL)
        self.assertIn(world_files.REFS + worlds[0]['commit'], held)
        world_files.trim_local(store_check, self.a.repo, worlds[4]['commit'], worlds[0]['commit'])
        self.assertIn(worlds[0]['commit'], store_check.git(self.a.repo, 'for-each-ref', world_files.REFS).stdout, 'main\'s bake stays')


class OnGitHub(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.state = os.path.join(self.tmp.name, 'state.json')
        tool = os.path.join(self.tmp.name, 'bin', 'gh')
        os.makedirs(os.path.dirname(tool))
        with open(tool, 'w', encoding='utf-8') as out:
            out.write(GH)
        os.chmod(tool, 0o755)
        env = {'PATH': os.path.dirname(tool) + os.pathsep + os.environ['PATH'], 'FAKE_GH': self.state}
        patch = mock.patch.dict(os.environ, env)
        patch.start()
        self.addCleanup(patch.stop)
        self.repo = os.path.join(self.tmp.name, 'store')
        run('git', 'init', '-q', '-b', 'main', self.repo)
        run('git', '-C', self.repo, 'remote', 'add', 'origin', 'https://github.com/someone/some-store.git')
        self.commit = self.world(self.repo, 'one')

    def world(self, repo, text):
        with open(os.path.join(repo, 'f'), 'w', encoding='utf-8') as out:
            out.write(text * 500)
        run('git', '-C', repo, 'add', 'f')
        run('git', '-C', repo, '-c', 'user.email=t@example.com', '-c', 'user.name=t', '-c', 'commit.gpgsign=false', 'commit', '-qm', text)
        return store_check.git(repo, 'rev-parse', 'HEAD').stdout.strip()

    def calls(self):
        with open(self.state, encoding='utf-8') as handle:
            return json.load(handle)['calls']

    def test_a_bake_goes_to_a_draft_release_and_comes_back(self):
        store = 'packs/world-11111111'
        self.assertIn('sent', world_files.send(store_check, self.repo, store, self.commit))
        with open(self.state, encoding='utf-8') as handle:
            self.assertEqual(json.load(handle)['releases'], [{'id': 7, 'tag_name': world_files.TAG, 'draft': True}])
        self.assertEqual(world_files.send(store_check, self.repo, store, self.commit), 'there already')
        self.assertEqual(sum(c.startswith('POST https://uploads.github.com/repos/someone/some-store/releases/7/') for c in self.calls()), 1)
        clone = os.path.join(self.tmp.name, 'clone')
        run('git', 'init', '-q', clone)
        run('git', '-C', clone, 'remote', 'add', 'origin', 'git@github.com:someone/some-store.git')
        self.assertIn('taken from', world_files.take(store_check, clone, store, self.commit))
        self.assertTrue(store_check.has_commit(clone, self.commit))

    def test_an_upload_cut_short_is_told_and_sent_again(self):
        store = 'packs/world-11111111'
        with mock.patch.dict(os.environ, {'FAKE_GH_CUT': '1'}), self.assertRaises(store_check.Stop):
            world_files.send(store_check, self.repo, store, self.commit)
        self.assertIn('either', world_files.take(store_check, self.repo, store, self.commit))
        self.assertIn('sent', world_files.send(store_check, self.repo, store, self.commit))
        self.assertTrue(any(c.startswith('DELETE') for c in self.calls()))

    def test_a_transfer_that_hangs_ends_and_is_named(self):
        with open(os.path.join(self.tmp.name, 'bin', 'gh'), 'w', encoding='utf-8') as out:
            out.write('#!/usr/bin/env bash\nexec sleep 20\n')
        with mock.patch.dict(world_files.GitHub.gh.__kwdefaults__, {'seconds': 0.3}):
            self.assertIn('no end', world_files.take(store_check, self.repo, 'packs/world-1', self.commit))
        with mock.patch.object(world_files, 'TAKE_SECONDS', 0.3), self.assertRaises(world_files.Unreachable):
            world_files.GitHub('someone/some-store').get('n', {'id': 1}, os.path.join(self.tmp.name, 'n'))

    def test_two_drafts_are_refused_and_an_old_part_file_goes(self):
        two = [{'id': n, 'tag_name': world_files.TAG, 'draft': True} for n in (7, 8)]
        with open(self.state, 'w', encoding='utf-8') as out:
            json.dump({'releases': two, 'assets': {}, 'calls': []}, out)
        with self.assertRaises(world_files.Unreachable):
            world_files.send(store_check, self.repo, 'packs/world-1', self.commit)
        old, new = (os.path.join(self.repo, '.git', f'world-1-abc.bundle.{n}.part') for n in (1, 2))
        for file in (old, new):
            with open(file, 'wb') as out:
                out.write(b'x')
        os.utime(old, (1, 1))
        with world_files.scratch(store_check, self.repo, 'world-2.bundle'):
            pass
        self.assertEqual([os.path.exists(old), os.path.exists(new)], [False, True])

    def test_github_down_is_named_and_stops_nothing_else(self):
        with mock.patch.dict(os.environ, {'FAKE_GH_DOWN': '1'}):
            self.assertIn('503', world_files.take(store_check, self.repo, 'packs/world-1', self.commit))
            with self.assertRaises(world_files.Unreachable):
                world_files.send(store_check, self.repo, 'packs/world-1', self.commit)
            worlds = {self.commit: {'store': 'packs/world-1', 'why': ['main']}}
            with self.assertRaises(world_files.Unreachable):
                world_files.send_missing(store_check, self.repo, worlds, world_files.place(store_check, self.repo))
        held = store_check.git(self.repo, 'for-each-ref', '--format=%(refname)', world_files.UNSENT).stdout.split()
        self.assertEqual(held, [world_files.UNSENT + self.commit])
        self.assertEqual(subprocess.run(['git', '-C', self.repo, 'for-each-ref', world_files.REFS], capture_output=True, text=True).stdout, '')


if __name__ == '__main__':
    unittest.main()
