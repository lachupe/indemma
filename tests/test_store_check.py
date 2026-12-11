"""tools/store_check.py (tools/store.sh) on made-up stores: a file a record names that is missing, one that differs (size,
and same size with other bytes), one only here, and the exit status; the sentence a tool prints for a missing file;
and, on a temp "GitHub" (a bare repository) with two machines' checkouts, push, pull, a conflict, a differing old
copy, the size limit; the world branch (one commit, overwritten by each release), the keeper of what a pull replaces and
its restore, a push that records only the packs it sent, and a pull taking away the files a pack's new version
dropped (FIX.769).
"""
# reads: world
# guards: tools/store_paths.py
import contextlib
import hashlib
import io
import json
import os
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(os.path.dirname(HERE), 'tools'))
sys.path.insert(0, os.path.dirname(HERE))  # the project, for the package bake
import store_check  # noqa: E402
from bake.shared import map_seed, paths as store_paths  # noqa: E402
from tests.git_store_support import disable_git_store_maintenance  # noqa: E402


def md5(b): return hashlib.md5(b).hexdigest()


class StoreCheck(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.where = {'meshy': os.path.join(self.tmp.name, 'meshy'), 'images': os.path.join(self.tmp.name, 'images')}
        for d in self.where.values(): os.makedirs(d)
        self.put('meshy', 'a/ok.glb', b'same'); self.put('meshy', 'a/other.glb', b'1234')
        self.put('meshy', 'a/size.glb', b'longer than recorded'); self.put('meshy', 'only/here.glb', b'x')
        self.put('images', 'p.png', b'pic'); self.put('images', 'q.png', b'bad')
        self.put('images', 'p.json', b'{}')  # a sidecar: not a picture
        self.entries = [
            store_check.entry('meshy', 'a/ok.glb', md5=md5(b'same'), bytes=4),
            store_check.entry('meshy', 'a/gone.glb', md5=md5(b'gone'), bytes=4),
            store_check.entry('meshy', 'a/other.glb', md5=md5(b'abcd'), bytes=4),      # same size, other bytes
            store_check.entry('meshy', 'a/size.glb', md5=md5(b'x'), bytes=3),           # other size
            store_check.entry('meshy', 'a/unstamped.glb'),                              # no stamp, not here
            store_check.entry('images', 'p.png', sha256=hashlib.sha256(b'pic').hexdigest()),
            store_check.entry('images', 'q.png', sha256=hashlib.sha256(b'good').hexdigest()),
        ]

    def put(self, store, rel, data):
        f = os.path.join(self.where[store], rel)
        os.makedirs(os.path.dirname(f), exist_ok=True)
        open(f, 'wb').write(data)

    def test_missing_differing_extra(self):
        missing, differing, present = store_check.compare(self.entries, self.where)
        self.assertEqual([e['path'] for e in missing], ['a/gone.glb', 'a/unstamped.glb'])
        self.assertEqual(sorted(e['path'] for e in differing), ['a/other.glb', 'a/size.glb', 'q.png'])
        self.assertEqual(sorted(e['path'] for e in present), ['a/ok.glb', 'p.png'])

    def test_report_and_exit(self):
        with mock.patch.object(store_check, 'records', return_value=self.entries), \
                mock.patch.object(store_paths, 'has_store_repo', return_value=False), \
                mock.patch.object(store_check, 'load_record', return_value=None):
            rep = store_check.report(where=self.where)
            self.assertFalse(rep['ok'])
            self.assertEqual({k: v for k, v in rep['counts']['meshy'].items() if k != 'folder'},
                             {'named': 5, 'present': 1, 'missing': 2, 'differing': 2, 'extra': 0})
            self.assertIn('NOT OK', store_check.show(rep))
            self.assertIn('git clone', store_check.show(rep), 'no store checkout: says how to get one')
            self.assertTrue(any('not in keep/' in n for n in rep['notes']), 'a missing source is a note')
            self.assertNotIn('a/gone.glb', json.dumps(rep['missing']), 'and not a failure of its own')
        with mock.patch.object(store_check, 'records', return_value=self.entries[:1]), \
                mock.patch.object(store_paths, 'has_store_repo', return_value=False), \
                mock.patch.object(store_check, 'load_record', return_value=None):
            rep = store_check.report(where=self.where)
            self.assertEqual((rep['missing'], rep['differing']), ([], []))
            self.assertEqual(json.loads(json.dumps(rep))['counts']['meshy']['named'], 1)

    def test_records_of_the_repository_are_read(self):
        entries = store_check.records()
        self.assertTrue({'meshy', 'images'} <= {e['store'] for e in entries})
        self.assertTrue(all(not store_paths.is_machine_path(e['path']) for e in entries))

    def test_missing_message_names_file_sum_and_keep(self):
        text = store_paths.missing_message('/k/meshy/a/gone.glb', {'path': 'a/gone.glb', 'md5': 'abc'}, 'meshy')
        self.assertIn('/k/meshy/a/gone.glb', text); self.assertIn('md5 abc', text); self.assertIn("keep/", text)
        self.assertNotIn('store.sh', text)


def sha(b): return hashlib.sha256(b).hexdigest()


def run(*args, cwd=None):
    subprocess.run(args, cwd=cwd, check=True, capture_output=True)


class Machine:
    """One machine: a folder beside the checkout with the checkout (data/), the store checkout cloned from the temp
    GitHub, the map, the Arda inputs and the old storage/ folder."""
    store_set = 'library'

    def __init__(self, base, name, remote):
        self.beside = os.path.join(base, name)
        self.root = os.path.join(self.beside, 'indemma')
        self.repo = os.path.join(self.beside, 'indemma-store')
        os.makedirs(os.path.join(self.root, 'data', 'world'))
        run('git', 'clone', '-q', remote, self.repo)
        run('git', '-C', self.repo, 'config', 'user.email', 'test@example.com')
        run('git', '-C', self.repo, 'config', 'user.name', 'test')
        run('git', '-C', self.repo, 'config', 'commit.gpgsign', 'false')
        disable_git_store_maintenance(self.repo)
        self.write('indemma/data/world/bake.json', json.dumps({'sources': {'default_root': '../../../arda-in'}}).encode())

    def write(self, rel, data):
        f = os.path.join(self.beside, rel)
        os.makedirs(os.path.dirname(f), exist_ok=True)
        with open(f, 'wb') as out: out.write(data)
        return f

    def read(self, rel):
        with open(os.path.join(self.beside, rel), 'rb') as f: return f.read()

    def baked(self, map_bytes, grid_bytes):
        self.write('indemma/data/world/world.json', json.dumps(
            {'map': {'file': 'adra.xml', 'sha256': sha(map_bytes)}, 'height_fine': {'sha256': sha(grid_bytes)}}).encode())

    @contextlib.contextmanager
    def here(self):
        clean = {k: v for k, v in os.environ.items() if k not in
                 ('MESHY_STORE', 'IMAGES_STORE', 'TRIPO_STORE', 'MUME_STORAGE', 'MUME_STORE_REPO', 'MUME_MAP')}
        clean['MUME_STORE_SET'] = self.store_set   # these machines hold whole packs; tests/test_release_set.py the release kind
        with mock.patch.dict(os.environ, clean, clear=True), \
                mock.patch.object(store_paths, 'beside_checkout', return_value=self.beside), \
                contextlib.redirect_stdout(io.StringIO()) as out:
            yield out

    def call(self, fn, *args, **kw):
        with self.here() as out:
            try:
                result = fn(self.root, *args, **kw)
            except store_check.Stop as stop:
                return 'stop', str(stop), out.getvalue()
        return result, '', out.getvalue()


class StoreRepo(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.remote = os.path.join(self.tmp.name, 'github.git')
        run('git', 'init', '-q', '--bare', '-b', 'main', self.remote)
        disable_git_store_maintenance(self.remote)
        self.a = Machine(self.tmp.name, 'desktop', self.remote)
        self.map, self.grid = b'<map>rooms</map>', b'GRID-ONE'
        self.a.write('adra.xml', self.map)
        self.a.write('arda-in/arda-dem/dem.jpg', b'dem'); self.a.write('arda-in/me-gis/Coast.shp', b'coast')
        self.a.write('indemma/data/world/height_fine.bin', self.grid)
        self.a.write('keep/meshy/kit/model.glb', b'glb'); self.a.write('keep/images/elven/p.png', b'png')
        self.a.write('keep/images/.thumbs/p.jpg', b'thumb')
        self.a.write('keep/images/elven/p.json', b'{}')
        self.a.baked(self.map, self.grid)
        self.catalogues(self.a)

    def catalogues(self, m):
        """The catalogues in git that name files of keep/ (a kit's source, a picture)."""
        m.write('indemma/data/props/meshy_kits/kit.json', json.dumps(
            {'items': [{'source_file': {'path': 'kit/model.glb', 'name': 'model.glb', 'md5': md5(b'glb'), 'bytes': 3}}]}).encode())
        m.write('indemma/data/images/library.json', json.dumps(
            {'images': [{'id': 'elven/p', 'file': 'p.png', 'sha256': sha(b'png')}]}).encode())

    def record(self, m):
        return json.loads(m.read('indemma/data/store.json'))

    def test_push_then_pull_on_the_other_machine(self):
        code, stop, out = self.a.call(store_check.push)
        self.assertEqual((code, stop), (0, ''), out)
        files = self.record(self.a)['files']
        self.assertEqual(sorted(files), ['arda/arda-dem/dem.jpg', 'arda/me-gis/Coast.shp',
                                         f'maps/adra-{store_check.file_date(os.path.join(self.a.beside, "adra.xml"))}-{sha(self.map)[:8]}.xml',
                                         'maps/current.txt'], 'the sources of keep/ are not in the store')
        self.assertEqual(self.record(self.a)['packs']['world']['branch'], 'world', 'the grid goes in the world pack, on its branch')
        with self.a.here():
            rep = store_check.report(self.a.root)
            self.assertTrue(rep['ok'], store_check.show(rep))
            self.assertEqual(store_paths.store('meshy'), os.path.join(self.a.beside, 'keep', 'meshy'))
        # The other machine: a fresh clone, its checkout at the same Indemma commit (the record and world.json).
        b = Machine(self.tmp.name, 'laptop', self.remote)
        b.write('indemma/data/store.json', self.a.read('indemma/data/store.json'))
        b.write('indemma/data/world/world.json', self.a.read('indemma/data/world/world.json'))
        self.catalogues(b)
        with b.here():
            self.assertFalse(store_check.report(b.root)['ok'])
        code, stop, out = b.call(store_check.pull)
        self.assertEqual((code, stop), (0, ''), out)
        self.assertFalse(os.path.exists(os.path.join(b.beside, 'adra.xml')))
        with b.here():
            with open(os.path.join(b.repo, 'maps', 'current.txt')) as handle:
                current = handle.read().strip()
            self.assertEqual(open(os.path.join(b.repo, 'maps', current), 'rb').read(), self.map)
            self.assertEqual(store_paths.pandora(), os.path.join(b.repo, 'maps', store_paths.PANDORA_FILE))
        self.assertEqual(b.read('indemma/data/world/height_fine.bin'), self.grid)
        self.assertEqual(b.read('arda-in/me-gis/Coast.shp'), b'coast')
        with b.here():
            rep = store_check.report(b.root)
            self.assertTrue(rep['ok'], 'no keep/ here: the catalogues\' sources are a note, not a failure')
            self.assertTrue(any('not in keep/' in n for n in rep['notes']))
        # A copy that differs is replaced, the old one kept in one dated set beside the others, restored whole.
        b.write('indemma/data/world/height_fine.bin', b'GRID-OLDER')
        code, _, _ = b.call(store_check.pull)
        self.assertEqual(code, 0)
        self.assertEqual(b.read('indemma/data/world/height_fine.bin'), self.grid)
        with b.here():
            kept = store_check.kept_sets()
        self.assertEqual(len(kept), 1)
        self.assertIn('data/world/height_fine.bin', kept[0]['files'], 'the world pack as it was, whole')
        self.assertFalse(os.path.exists(os.path.join(b.root, 'data/world/height_fine.bin.before-pull')))
        with b.here():
            self.assertIn(kept[0]['name'], ' '.join(store_check.report(b.root)['notes']))
            store_check.restore(kept[0]['name'][:15])
        self.assertEqual(b.read('indemma/data/world/height_fine.bin'), b'GRID-OLDER')

    def test_add_map_keeps_a_map_without_making_it_current(self):
        self.a.write('archive/pandora.xml', b'<map>pandora</map>'); self.a.write('nazgum-latest.mm2', b'MM2')
        code, stop, out = self.a.call(store_check.push, add_maps=[os.path.join(self.a.beside, 'archive/pandora.xml') + ':pandora-mume-x.xml',
                                                                   os.path.join(self.a.beside, 'nazgum-latest.mm2')])
        self.assertEqual((code, stop), (0, ''), out)
        files = self.record(self.a)['files']
        self.assertIn('maps/pandora-mume-x.xml', files)
        mm2 = f'maps/nazgum-latest-{store_check.file_date(os.path.join(self.a.beside, "nazgum-latest.mm2"))}-{sha(b"MM2")[:8]}.mm2'
        self.assertIn(mm2, files)
        self.assertTrue(self.a.read('indemma-store/maps/current.txt').decode().startswith('adra-'), 'the current map stays')

    def test_sources_in_keep_are_never_sent(self):
        self.a.write('keep/meshy/laptop-only/model.glb', b'only here')
        for kw in ({'everything': True}, {'only': ['meshy']}, {'only': ['readings-runs']}, {'only': ['world', 'tripo']}):
            code, stop, _ = self.a.call(store_check.push, **kw)
            self.assertEqual(code, 'stop', kw); self.assertIn('keep/', stop)
        self.assertFalse(os.path.exists(os.path.join(self.a.repo, 'meshy')))
        self.assertEqual(self.a.call(store_check.push)[0], 0)
        self.assertFalse(os.path.exists(os.path.join(self.a.repo, 'meshy')))
        self.assertFalse(os.path.exists(os.path.join(self.a.repo, 'images')))

    def test_record_skips_the_source_folders_a_store_still_has(self):
        self.a.call(store_check.push)
        self.a.write('indemma-store/meshy/old/model.glb', b'x'); self.a.write('indemma-store/height-field/a.bin', b'y')
        run('git', '-C', self.a.repo, 'add', '-A'); run('git', '-C', self.a.repo, 'commit', '-q', '-m', 'old sources')
        self.assertEqual(self.a.call(store_check.write_record)[1], '')
        self.assertEqual(sorted(self.record(self.a)['files']), sorted(p for p in self.record(self.a)['files']
                                                                     if not p.startswith(('meshy/', 'height-field/'))))
        self.assertNotIn('meshy/old/model.glb', self.record(self.a)['files'])

    def test_the_cli_refuses_all(self):
        with mock.patch.object(store_check, 'push', return_value=0) as p:
            store_check.main(['push', '--all', '--force-all'])
        self.assertTrue(p.call_args.kwargs['everything'])

    def test_a_conflict_names_the_file_and_stops(self):
        self.a.call(store_check.push)
        b = Machine(self.tmp.name, 'laptop', self.remote)
        b.write('indemma/data/world/world.json', self.a.read('indemma/data/world/world.json'))
        self.a.write('indemma-store/arda/me-gis/New.shp', b'desktop version')
        b.write('indemma-store/arda/me-gis/New.shp', b'laptop version')
        self.assertEqual(self.a.call(store_check.push)[0], 0)
        code, stop, _ = b.call(store_check.push)
        self.assertEqual(code, 'stop')
        self.assertIn('arda/me-gis/New.shp', stop)
        heads = subprocess.run(['git', '-C', self.remote, 'rev-parse', 'main'], capture_output=True, text=True).stdout
        self.assertEqual(heads.strip(), self.record(self.a)['commit'], 'the desktop\'s commit stays on GitHub')

    def test_a_copy_that_differs_stops_until_told(self):
        self.a.call(store_check.push)
        self.a.write('arda-in/me-gis/Coast.shp', b'another coast')
        code, stop, _ = self.a.call(store_check.push)
        self.assertEqual(code, 'stop'); self.assertIn('arda/me-gis/Coast.shp', stop)
        self.assertEqual(self.a.call(store_check.push, keep_store=True)[0], 0)
        self.assertEqual(self.a.read('indemma-store/arda/me-gis/Coast.shp'), b'coast')
        self.assertEqual(self.a.call(store_check.push, take_mine=True)[0], 0)
        self.assertEqual(self.a.read('indemma-store/arda/me-gis/Coast.shp'), b'another coast')

    def test_a_file_over_the_limit_is_not_committed(self):
        self.a.write('indemma-store/arda/me-gis/huge.shp', b'x' * 200)
        with mock.patch.object(store_check, 'MAX_BYTES', 100):
            code, stop, _ = self.a.call(store_check.push)
        self.assertEqual(code, 'stop'); self.assertIn('arda/me-gis/huge.shp', stop)
        log = subprocess.run(['git', '-C', self.a.repo, 'log', '--oneline'], capture_output=True, text=True)
        self.assertNotEqual(log.returncode, 0, 'nothing committed')

    def swallowed_push(self, branch):
        """FIX.788: git as the store tool calls it, but a `git push` naming `branch` says it worked and sends nothing (a
        full disk, a push that died after printing nothing)."""
        real = store_check.git
        def fake(repo, *args, check=True, text=True, **kw):
            if args and args[0] == 'push' and any(branch in a for a in args[1:]):
                return subprocess.CompletedProcess(['git', *args], 0, '' if text else b'', '' if text else b'')
            return real(repo, *args, check=check, text=text, **kw)
        return mock.patch.object(store_check, 'git', fake)

    def test_a_world_push_that_never_reached_github_stops_before_the_record(self):
        before = self.a.read('indemma/data/store.json') if os.path.exists(os.path.join(self.a.beside, 'indemma/data/store.json')) else None
        with self.swallowed_push(f'refs/heads/{store_check.WORLD_BRANCH}'):
            code, stop, out = self.a.call(store_check.push)
        self.assertEqual(code, 'stop', out)
        self.assertIn('did not reach GitHub whole', stop)
        self.assertIn(f'branch {store_check.WORLD_BRANCH} on GitHub', stop)
        after = self.a.read('indemma/data/store.json') if os.path.exists(os.path.join(self.a.beside, 'indemma/data/store.json')) else None
        self.assertEqual(after, before, 'no record names a world commit GitHub lacks')
        code, stop, out = self.a.call(store_check.push)
        self.assertEqual((code, stop), (0, ''), 'pushed again with git working, it goes and is recorded: ' + out)

    def test_a_store_branch_push_that_never_reached_github_stops_before_the_record(self):
        with self.swallowed_push(f'HEAD:{store_check.BRANCH}'):
            code, stop, out = self.a.call(store_check.push)
        self.assertEqual(code, 'stop', out)
        self.assertIn(f'branch {store_check.BRANCH} on GitHub', stop)

    def test_a_release_replaces_the_world_branch(self):
        self.a.call(store_check.push)
        old_record = self.a.read('indemma/data/store.json')
        first = self.record(self.a)['packs']['world']
        newer = b'GRID-TWO'
        self.a.write('indemma/data/world/height_fine.bin', newer); self.a.baked(self.map, newer)
        code, stop, out = self.a.call(store_check.push)
        self.assertEqual((code, stop), (0, ''), out)
        second = self.record(self.a)['packs']['world']
        # GitHub keeps no unreachable commit for a fresh clone: the bare remote is pruned as GitHub's would be.
        for args in (('reflog', 'expire', '--expire=now', '--all'), ('gc', '-q', '--prune=now')):
            run('git', '-C', self.remote, *args)
        self.assertNotEqual(first['store'], second['store'])
        log = subprocess.run(['git', '-C', self.remote, 'log', '--format=%H %P', 'world'], capture_output=True, text=True).stdout.split('\n')
        self.assertEqual([l for l in log if l], [second['commit'] + ' '], 'one commit, no parent: the old land left the branch')
        tree = subprocess.run(['git', '-C', self.remote, 'ls-tree', '-r', '--name-only', 'world'], capture_output=True, text=True).stdout.split()
        self.assertEqual(sorted(tree), sorted([f'{second["store"]}.json'] + [f'{second["store"]}/{p}' for p in
                                              store_check.pack_files(self.a.root, 'world')]))
        self.assertIn(f'{second["store"]}/height_fine.bin', tree)
        main = subprocess.run(['git', '-C', self.remote, 'ls-tree', '-r', '--name-only', 'main'], capture_output=True, text=True).stdout.split()
        self.assertFalse([p for p in main if p.startswith(('packs/world-', 'world/'))], 'the main tree holds no world')
        prev = subprocess.run(['git', '-C', self.remote, 'rev-parse', 'world-prev'], capture_output=True, text=True).stdout.strip()
        self.assertEqual(prev, first['commit'], 'the release it replaced is kept on world-prev one round')
        # A checkout still on the first release pulls it from world-prev.
        b = Machine(self.tmp.name, 'laptop', self.remote)
        b.write('indemma/data/store.json', old_record); b.baked(self.map, self.grid)
        code, stop, out = b.call(store_check.pull)
        self.assertEqual((code, stop), (0, ''), out)
        self.assertEqual(b.read('indemma/data/world/height_fine.bin'), self.grid)
        # A third release: the first is gone from the store; pull says so, push stops.
        third = b'GRID-THREE'
        self.a.write('indemma/data/world/height_fine.bin', third); self.a.baked(self.map, third)
        self.assertEqual(self.a.call(store_check.push)[0], 0)
        self.assertEqual(subprocess.run(['git', '-C', self.remote, 'rev-parse', 'world-prev'], capture_output=True,
                                        text=True).stdout.strip(), second['commit'])
        for args in (('reflog', 'expire', '--expire=now', '--all'), ('gc', '-q', '--prune=now')):
            run('git', '-C', self.remote, *args)
        c = Machine(self.tmp.name, 'other', self.remote)
        c.write('indemma/data/store.json', old_record); c.baked(self.map, self.grid)
        code, stop, out = c.call(store_check.pull)
        self.assertEqual(code, 1, out)
        self.assertIn('a later release replaced it', out)
        c.write('indemma/data/world/height_fine.bin', b'GRID-FOUR'); c.baked(self.map, b'GRID-FOUR')
        code, stop, _ = c.call(store_check.push)
        self.assertEqual(code, 'stop'); self.assertIn('another release was pushed', stop)

    def test_world_ready_holds_the_files_to_the_pack_not_the_count(self):
        """BAKE.17: worktree_setup.sh --check asks store_check world-ready: a data/world whose grid is another than the pack's
        fails, whatever the count; the files back, it passes."""
        self.assertEqual(self.a.call(store_check.push)[0], 0)
        self.assertEqual(self.a.call(store_check.world_ready)[0], '')
        self.a.write('indemma/data/world/height_fine.bin', b'GRID-NOT')
        line = self.a.call(store_check.world_ready)[0]
        self.assertIn('height_fine.bin', line)
        self.assertIn('tools/store.sh pull', line)
        self.a.write('indemma/data/world/height_fine.bin', self.grid)
        self.assertEqual(self.a.call(store_check.world_ready)[0], '')

    def manifested(self, m, grid):
        """A release's data/world after step 9: the grid, world.json naming it and manifest.json recording it (the world pack's
        outputs), verify not yet passed."""
        m.write('indemma/data/world/height_fine.bin', grid); m.baked(self.map, grid)
        m.write('indemma/data/world/manifest.json', json.dumps({'key': sha(grid), 'outputs': {'height_fine.bin': {'sha256': sha(grid)}}}).encode())

    def verified(self, m, grid):
        """A release's data/world whose step 10 verify passed: the manifest and the stamp naming it (FIX.686)."""
        self.manifested(m, grid)
        store_check.mark_verified(os.path.join(m.root, 'data/world'), m.root)

    def pushed_then(self, grid):
        """main's world published, then this release's world at GRID written up to step 9 (the manifest, no stamp yet)."""
        self.verified(self.a, self.grid)
        self.assertEqual(self.a.call(store_check.push)[0], 0)
        self.manifested(self.a, grid)

    def test_a_verify_that_failed_after_the_manifest_is_refused(self):
        """FIX.686: release step 9 writes the manifest before step 10 verifies; a run that failed or stopped in verify left a
        coherent, input-fresh world with no stamp of its manifest: world-pending refuses it and says to bake it again."""
        self.pushed_then(b'GRID-TWO')
        os.remove(os.path.join(self.a.root, 'data/world', store_check.VERIFIED))
        code, line = self.a.call(store_check.world_pending)[0]
        self.assertEqual(code, 4, line)
        self.assertIn('not verified', line)
        self.assertIn('land.sh --bake', line)

    def test_a_stamp_of_this_manifest_is_accepted(self):
        """FIX.686: verify passed on this manifest (its stamp): the world is pending publication."""
        self.pushed_then(b'GRID-TWO')
        store_check.mark_verified(os.path.join(self.a.root, 'data/world'), self.a.root)
        code, line = self.a.call(store_check.world_pending)[0]
        self.assertEqual(code, 0, line)

    def test_a_stale_stamp_is_refused(self):
        """FIX.686: the stamp names the last release's manifest, not the one step 9 wrote now: refused."""
        self.pushed_then(b'GRID-TWO')                                       # the stamp of main's world stays beside it
        code, line = self.a.call(store_check.world_pending)[0]
        self.assertEqual(code, 4, line)
        self.assertIn('another manifest', line)

    def test_a_change_to_a_verifier_module_refuses_the_stamp(self):
        """FIX.686: the stamp names this manifest, but a module the verifier imports (not bake/tools/verify.py itself)
        changed since (a fix merged on --resume): refused."""
        self.a.write('indemma/bake/tools/verify.py', b'from bake.edges.door_sites import faults\n')
        self.a.write('indemma/bake/edges/door_sites.py', b'def faults():\n    return 1\n')
        self.pushed_then(b'GRID-TWO')
        store_check.mark_verified(os.path.join(self.a.root, 'data/world'), self.a.root)
        self.assertEqual(self.a.call(store_check.world_pending)[0][0], 0)
        self.a.write('indemma/bake/edges/door_sites.py', b'def faults():\n    return 1 + 1\n')
        code, line = self.a.call(store_check.world_pending)[0]
        self.assertEqual(code, 4, line)
        self.assertIn('another verifier', line)

    def test_a_changed_world_json_field_refuses_the_stamp(self):
        """FIX.686: world.json is git-kept, not a manifest output: a field other than the grid's changed since verify: refused."""
        self.pushed_then(b'GRID-TWO')
        store_check.mark_verified(os.path.join(self.a.root, 'data/world'), self.a.root)
        world = json.loads(self.a.read('indemma/data/world/world.json'))
        self.a.write('indemma/data/world/world.json', json.dumps(dict(world, sea_level=3)).encode())
        code, line = self.a.call(store_check.world_pending)[0]
        self.assertEqual(code, 4, line)
        self.assertIn('another world.json', line)

    def test_a_published_world_needs_no_stamp(self):
        """FIX.686: a world data/store.json records went out by release step 11, after its verify (or one baked before the
        stamp): nothing to send, never a stop."""
        self.pushed_then(self.grid)
        os.remove(os.path.join(self.a.root, 'data/world', store_check.VERIFIED))
        self.assertEqual(self.a.call(store_check.world_pending)[0][0], 1)

    def test_a_failed_push_is_published_again_or_only_recorded(self):
        """FIX.671: after a release verified, its push timed out. Before GitHub took it: world-pending says so and a push sends it.
        After GitHub took it: a push sends nothing and records the pack the world branch holds."""
        self.verified(self.a, self.grid)
        self.assertEqual(self.a.call(store_check.push)[0], 0)
        self.assertEqual(self.a.call(store_check.world_pending)[0][0], 1)
        main_record = self.a.read('indemma/data/store.json')
        self.verified(self.a, b'GRID-TWO')                                  # the push timed out before GitHub took it
        code, line = self.a.call(store_check.world_pending)[0]
        self.assertEqual(code, 0, line)
        self.assertEqual(self.a.call(store_check.push, take_mine=True, only=['world'])[0], 0)
        self.assertEqual(self.a.call(store_check.world_pending)[0][0], 1)
        sent = self.record(self.a)['packs']['world']
        self.verified(self.a, b'GRID-THREE')                                # this push reached GitHub, the answer timed out
        self.assertEqual(self.a.call(store_check.push, take_mine=True, only=['world'])[0], 0)
        took = self.record(self.a)['packs']['world']
        self.a.write('indemma/data/store.json', json.dumps(dict(self.record(self.a), packs=dict(self.record(self.a)['packs'], world=sent))).encode())
        self.assertEqual(self.a.call(store_check.world_pending)[0][0], 0)
        code, stop, out = self.a.call(store_check.push, take_mine=True, only=['world'])
        self.assertEqual((code, stop), (0, ''), out)
        self.assertIn('recorded, not sent again', out)
        self.assertEqual(self.record(self.a)['packs']['world'], took)
        self.assertEqual(self.a.call(store_check.world_pending)[0][0], 1)
        self.assertNotEqual(main_record, self.a.read('indemma/data/store.json'))

    def test_a_mixed_world_is_never_published(self):
        """FIX.671 (s1127b): the store's older grid under the new world.json is not one world: world-pending says 3, push sends
        nothing and records nothing."""
        self.verified(self.a, self.grid)
        self.assertEqual(self.a.call(store_check.push)[0], 0)
        before = self.a.read('indemma/data/store.json')
        self.verified(self.a, b'GRID-TWO')
        self.a.write('indemma/data/world/height_fine.bin', self.grid)        # the sync put main's grid back
        code, line = self.a.call(store_check.world_pending)[0]
        self.assertEqual(code, 3)
        self.assertIn('height_fine.bin', line)
        code, stop, out = self.a.call(store_check.push, take_mine=True, only=['world'])
        self.assertIn('not sent', out)
        self.assertEqual(self.a.read('indemma/data/store.json'), before)

    def test_a_release_that_never_lands_leaves_main_its_land(self):
        """release.sh pushes before landing: a branch's release that is dropped must not take main's land with it."""
        self.a.call(store_check.push)
        main_record = self.a.read('indemma/data/store.json')
        main_world = self.record(self.a)['packs']['world']
        # A branch bakes and pushes its release, then is dropped (its store.json never reaches main).
        branch = Machine(self.tmp.name, 'branch', self.remote)
        branch.write('indemma/data/store.json', main_record)
        branch.write('indemma/data/world/height_fine.bin', b'GRID-BRANCH'); branch.baked(self.map, b'GRID-BRANCH')
        code, stop, out = branch.call(store_check.push)
        self.assertEqual((code, stop), (0, ''), out)
        for args in (('reflog', 'expire', '--expire=now', '--all'), ('gc', '-q', '--prune=now')):
            run('git', '-C', self.remote, *args)
        # A fresh machine on main: its land comes back from world-prev.
        fresh = Machine(self.tmp.name, 'fresh', self.remote)
        fresh.write('indemma/data/store.json', main_record); fresh.baked(self.map, self.grid)
        code, stop, out = fresh.call(store_check.pull)
        self.assertEqual((code, stop), (0, ''), out)
        self.assertEqual(fresh.read('indemma/data/world/height_fine.bin'), self.grid)
        # Main's next release: stopped (another release is on the branch) until told; then the dropped one is world-prev.
        fresh.write('indemma/data/world/height_fine.bin', b'GRID-MAIN-2'); fresh.baked(self.map, b'GRID-MAIN-2')
        code, stop, _ = fresh.call(store_check.push)
        self.assertEqual(code, 'stop'); self.assertIn('--take-mine', stop)
        code, stop, out = fresh.call(store_check.push, take_mine=True)
        self.assertEqual((code, stop), (0, ''), out)
        self.assertNotEqual(self.record(fresh)['packs']['world']['store'], main_world['store'])

    def test_two_dropped_releases_in_turn_leave_main_its_land(self):
        """FIX.791 9a (2026-12-02 06:12): two packages pushed their worlds before failing their gates; the second rotated
        main's world off world-prev. world-prev now keeps the world the pushing checkout's record names (main's)."""
        self.a.call(store_check.push)
        main_record = self.a.read('indemma/data/store.json')
        main_world = self.record(self.a)['packs']['world']
        for name, grid in (('first', b'GRID-FIRST'), ('second', b'GRID-SECOND')):
            package = Machine(self.tmp.name, name, self.remote)
            package.write('indemma/data/store.json', main_record)       # a package's merge carries main's record
            package.write('indemma/data/world/height_fine.bin', grid); package.baked(self.map, grid)
            code, stop, out = package.call(store_check.push, take_mine=True)   # land.sh --bake pushes with --take-mine
            self.assertEqual((code, stop), (0, ''), out)
            prev = subprocess.run(['git', '-C', self.remote, 'rev-parse', 'world-prev'], capture_output=True,
                                  text=True).stdout.strip()
            self.assertEqual(prev, main_world['commit'], f'after the {name} dropped release, world-prev is main\'s world')
        for args in (('reflog', 'expire', '--expire=now', '--all'), ('gc', '-q', '--prune=now')):
            run('git', '-C', self.remote, *args)
        fresh = Machine(self.tmp.name, 'fresh', self.remote)
        fresh.write('indemma/data/store.json', main_record); fresh.baked(self.map, self.grid)
        code, stop, out = fresh.call(store_check.pull)
        self.assertEqual((code, stop), (0, ''), out)
        self.assertEqual(fresh.read('indemma/data/world/height_fine.bin'), self.grid)

    def test_a_package_that_pushes_twice_leaves_main_its_land(self):
        """FIX.853 (doors, 2026-12-03): a package published its world, failed its gate, was resumed and published again. By
        then its own record named its first world, so world-prev took that one and main's world left the store: every
        branch's store check refused for hours. world-prev keeps the world origin/main's record names."""
        self.a.call(store_check.push)
        main_record = self.a.read('indemma/data/store.json')
        main_world = self.record(self.a)['packs']['world']
        package = Machine(self.tmp.name, 'package', self.remote)
        package.write('indemma/data/store.json', main_record)
        # the landing worktree is a git checkout whose origin/main names main's world
        for args in (('init', '-q'), ('add', 'data/store.json'),
                     ('-c', 'user.email=t@e', '-c', 'user.name=t', '-c', 'commit.gpgsign=false', 'commit', '-qm', 'main')):
            run('git', '-C', package.root, *args)
        run('git', '-C', package.root, 'update-ref', 'refs/remotes/origin/main', 'HEAD')
        for grid in (b'GRID-ATTEMPT-1', b'GRID-ATTEMPT-2'):
            package.write('indemma/data/world/height_fine.bin', grid); package.baked(self.map, grid)
            code, stop, out = package.call(store_check.push, take_mine=True, only=['world'])
            self.assertEqual((code, stop), (0, ''), out)
            prev = subprocess.run(['git', '-C', self.remote, 'rev-parse', 'world-prev'], capture_output=True,
                                  text=True).stdout.strip()
            self.assertEqual(prev, main_world['commit'], 'world-prev is main\'s world after each attempt')
        self.assertNotEqual(self.record(package)['packs']['world']['store'], main_world['store'])
        for args in (('reflog', 'expire', '--expire=now', '--all'), ('gc', '-q', '--prune=now')):
            run('git', '-C', self.remote, *args)
        fresh = Machine(self.tmp.name, 'fresh', self.remote)
        fresh.write('indemma/data/store.json', main_record); fresh.baked(self.map, self.grid)
        code, stop, out = fresh.call(store_check.pull)
        self.assertEqual((code, stop), (0, ''), out)
        self.assertEqual(fresh.read('indemma/data/world/height_fine.bin'), self.grid)

    def test_map_warning_names_both(self):
        with self.a.here():
            self.assertEqual(store_check.map_warning(os.path.join(self.a.beside, 'adra.xml'), self.a.root), '')
            other = self.a.write('elsewhere/adra.xml', b'<map>another export</map>')
            text = store_check.map_warning(other, self.a.root)
            self.assertIn(sha(b'<map>another export</map>'), text); self.assertIn(sha(self.map), text)
            fixture = self.a.write('elsewhere/tiny_fixture.xml', b'<map/>')
            self.assertEqual(store_check.map_warning(fixture, self.a.root), '', 'a test\'s own map is not warned about')


class Packs(StoreRepo):
    """The packs (S1, 2026-10-21): a folder of the checkout moved to the store whole, its manifest's sha256 in
    data/store.json; the world pack one a bake."""

    def setUp(self):
        super().setUp()
        self.a.write('indemma/assets/props/kit/rock.glb', b'G' * 300)
        self.a.write('indemma/assets/props/kit/rock.glb.import', b'[remap]\nuid="uid://abc"\n')
        self.a.write('indemma/assets/props/kit/rock_Image_0.png', b'P' * 200)
        self.a.write('indemma/assets/props/.gdignore', b'')
        self.a.write('indemma/assets/props/README.md', b'# props\n')
        self.a.write('indemma/assets/creatures/lowworld/bear.glb', b'not ours')   # installed pack: never in one
        self.a.write('indemma/assets/creatures/wolf.glb', b'W' * 100)
        self.a.write('indemma/data/world/height.bin', b'H1'); self.a.write('indemma/data/world/heights.json', b'{}')
        self.a.write('indemma/data/world/bake.json', json.dumps({'sources': {'default_root': '../../../arda-in'}}).encode())

    def pushed(self, m=None, **kw):
        code, stop, out = (m or self.a).call(store_check.push, **kw)
        self.assertEqual((code, stop), (0, ''), out)
        return out

    def other(self, name='laptop', record=None):
        b = Machine(self.tmp.name, name, self.remote)
        b.write('indemma/data/store.json', record or self.a.read('indemma/data/store.json'))
        b.write('indemma/data/world/world.json', self.a.read('indemma/data/world/world.json'))
        b.write('indemma/data/world/bake.json', self.a.read('indemma/data/world/bake.json'))
        self.catalogues(b)
        return b

    def test_a_pack_goes_whole_and_comes_back_whole(self):
        self.pushed()
        rec = self.record(self.a)
        self.assertEqual(sorted(rec['packs']), ['creatures', 'props', 'world'])
        props = rec['packs']['props']
        self.assertEqual({k: props[k] for k in ('folder', 'store', 'files', 'bytes')},
                         {'folder': 'assets/props', 'store': 'packs/props', 'files': 5, 'bytes': 300 + 24 + 200 + 0 + 8})
        self.assertEqual(props['sha256'], sha(self.a.read('indemma-store/packs/props.json')))
        self.assertTrue(rec['packs']['world']['store'].startswith('packs/world-'))
        self.assertFalse(any(p.startswith('packs/') for p in rec['files']), 'the manifests list the packs\' files')
        self.assertNotIn('lowworld', self.a.read('indemma-store/packs/creatures.json').decode())
        b = self.other()
        with b.here():
            self.assertFalse(store_check.report(b.root)['ok'])
        code, stop, out = b.call(store_check.pull)
        self.assertEqual((code, stop), (0, ''), out)
        for f in ('assets/props/kit/rock.glb', 'assets/props/kit/rock.glb.import', 'assets/props/.gdignore',
                  'assets/props/README.md', 'assets/creatures/wolf.glb', 'data/world/height.bin', 'data/world/heights.json'):
            self.assertEqual(b.read('indemma/' + f), self.a.read('indemma/' + f), f)
        with b.here():
            rep = store_check.report(b.root)
        self.assertTrue(rep['ok'], store_check.show(rep))
        # A file of the folder the manifest lacks is new here; one changed differs.
        b.write('indemma/assets/props/kit/new.glb', b'new')
        b.write('indemma/assets/props/README.md', b'# changed\n')
        with b.here():
            rep = store_check.report(b.root)
        self.assertEqual(rep['extra']['pack props'], ['assets/props/kit/new.glb'])
        self.assertEqual([e['path'] for e in rep['differing']], ['assets/props/README.md'])

    def test_an_older_version_comes_back_from_the_history(self):
        self.pushed()
        v1 = self.a.read('indemma/data/store.json')
        self.a.write('indemma/assets/props/kit/rock.glb', b'G2' * 100)
        os.remove(os.path.join(self.a.root, 'assets/props/README.md'))
        self.pushed(prune=True)
        self.assertFalse(os.path.exists(os.path.join(self.a.repo, 'packs/props/README.md')), 'the store\'s tree is the new version')
        self.assertFalse(os.path.exists(os.path.join(self.a.repo, 'packs')) and
                         [f for f in os.listdir(os.path.join(self.a.repo, 'packs')) if f.startswith('world-')], 'no world in the main tree')
        b = self.other(record=v1)
        code, stop, out = b.call(store_check.pull)
        self.assertEqual((code, stop), (0, ''), out)
        self.assertEqual(b.read('indemma/assets/props/kit/rock.glb'), b'G' * 300)
        self.assertEqual(b.read('indemma/assets/props/README.md'), b'# props\n')
        self.assertEqual(b.read('indemma/data/world/height.bin'), b'H1')

    def test_a_release_checkout_pulls_only_the_release_set_and_its_push_keeps_the_library(self):
        """FEAT.440, ADR 0196: a release checkout holds the listed files (with their sidecar and the licences above them);
        what it sends back is the library's version with its files over it, never fewer files."""
        self.pushed()
        b = self.other()
        b.store_set = 'release'
        b.write('indemma/data/release/props.txt', b'# the set\nkit/rock.glb\n')
        b.write('indemma/assets/props/kit/rock_Image_0.png', b'P' * 200)    # the library's copy: taken away
        code, stop, out = b.call(store_check.pull)
        self.assertEqual((code, stop), (0, ''), out)
        here = lambda rel: os.path.exists(os.path.join(b.root, rel))  # noqa: E731
        self.assertTrue(here('assets/props/kit/rock.glb') and here('assets/props/kit/rock.glb.import'))
        self.assertTrue(here('assets/props/README.md') and here('assets/props/.gdignore'))
        self.assertFalse(here('assets/props/kit/rock_Image_0.png'), out)
        self.assertTrue(here('assets/creatures/wolf.glb'), 'a pack with no list is held whole')
        b.write('indemma/assets/props/kit/rock.glb', b'G3' * 100)
        self.pushed(b, only=['props'])
        self.assertTrue(os.path.exists(os.path.join(b.repo, 'packs/props/kit/rock_Image_0.png')), 'the library keeps it')
        self.assertEqual(b.read('indemma-store/packs/props/kit/rock.glb'), b'G3' * 100)

    def test_a_pull_writes_no_twin(self):
        self.pushed()
        b = self.other()
        code, stop, out = b.call(store_check.pull)
        self.assertEqual((code, stop), (0, ''), out)
        self.assertFalse(os.path.exists(os.path.join(b.root, 'data/world/world.var')), 'the bake is the twins\' one writer')

    def test_a_push_records_only_the_packs_it_sent(self):
        self.pushed()
        release = self.record(self.a)['packs']['world']
        # A checkout with an older data/world (another bake) sends only the nature of its own: the world entry stays.
        b = self.other()
        b.call(store_check.pull)
        b.write('indemma/data/world/height.bin', b'an older bake')
        b.write('indemma/assets/nature/tree.glb', b'T' * 50)
        self.pushed(b, only=['nature'])
        rec = self.record(b)
        self.assertEqual(rec['packs']['world'], release, 'the world entry is the release\'s, not this checkout\'s')
        self.assertIn('nature', rec['packs'])
        with b.here():
            store_check.write_record(b.root)
        self.assertEqual(self.record(b)['packs']['world'], release, '`record` names only what the branch holds')

    def test_another_branchs_version_stops_the_push(self):
        self.pushed()
        v1 = self.a.read('indemma/data/store.json')
        self.a.write('indemma/assets/props/kit/rock.glb', b'branch A')
        self.pushed()
        b = self.other(record=v1)
        b.call(store_check.pull)
        b.write('indemma/assets/props/kit/rock.glb', b'branch B')
        code, stop, _ = b.call(store_check.push)
        self.assertEqual(code, 'stop'); self.assertIn('packs/props', stop)
        self.pushed(b, keep_store=True)
        self.assertEqual(self.record(b)['packs']['props'], json.loads(v1)['packs']['props'], 'not sent: recorded as before')
        self.pushed(b, take_mine=True)
        self.assertEqual(b.read('indemma-store/packs/props/kit/rock.glb'), b'branch B')

    def test_a_worktree_links_big_files_and_never_writes_through(self):
        self.pushed()
        wt = self.other('worktree')
        main_glb = os.path.join(self.a.root, 'assets/props/kit/rock.glb')
        wt.write('indemma/assets/props/kit/rock.glb', b'stale copy')
        with mock.patch.object(store_check, 'LINK_BYTES', 250):
            code, stop, out = wt.call(store_check.pull, link_from=self.a.root)
        self.assertEqual((code, stop), (0, ''), out)
        glb, png = (os.path.join(wt.root, f'assets/props/kit/{n}') for n in ('rock.glb', 'rock_Image_0.png'))
        self.assertTrue(os.path.samefile(glb, main_glb), 'a big file is a link to the main checkout\'s')
        self.assertFalse(os.path.samefile(png, os.path.join(self.a.root, 'assets/props/kit/rock_Image_0.png')), 'small: a copy')
        self.assertFalse(os.path.samefile(os.path.join(wt.root, 'assets/props/kit/rock.glb.import'),
                                          os.path.join(self.a.root, 'assets/props/kit/rock.glb.import')), '.import: a copy')
        self.assertFalse(os.path.samefile(os.path.join(wt.root, 'data/world/height.bin'),
                                          os.path.join(self.a.root, 'data/world/height.bin')), 'the bake\'s: a copy')
        with wt.here():
            kept = store_check.kept_sets()
        self.assertEqual([k['files'] for k in kept], [['assets/props/kit/rock.glb']], 'unknown old copy kept')
        self.assertEqual(open(os.path.join(store_check.KEPT_DIR and os.path.join(wt.beside, 'storage', store_check.KEPT_DIR),
                                           kept[0]['name'], 'assets/props/kit/rock.glb'), 'rb').read(), b'stale copy')
        # Pulling again over the link replaces nothing; a changed record replaces the link, never the main's file.
        self.assertEqual(wt.call(store_check.pull, link_from=self.a.root)[0], 0)
        self.assertTrue(os.path.samefile(glb, main_glb))
        store_check.put(glb, data=b'new version')
        self.assertEqual(self.a.read('indemma/assets/props/kit/rock.glb'), b'G' * 300)

    # --- FIX.769: a pull takes away the files a pack's new version dropped (kept first) ---------------------------------

    def dropping(self, git_root=True, store_set='library'):
        """Version 1 of the props pushed and pulled on a second machine (its checkout a git repository when `git_root`,
        so the record of what pull placed is kept), then version 2 without kit/rock_Image_0.png pushed. Returns the
        second machine, whose data/store.json names version 2 (not pulled yet)."""
        self.pushed()
        b = self.other()
        b.store_set = store_set
        if store_set == 'release': b.write('indemma/data/release/props.txt', b'kit/rock.glb\n')
        if git_root: run('git', 'init', '-q', b.root)
        code, stop, out = b.call(store_check.pull)
        self.assertEqual((code, stop), (0, ''), out)
        os.remove(os.path.join(self.a.root, 'assets/props/kit/rock_Image_0.png'))
        self.pushed(prune=True)
        b.write('indemma/data/store.json', self.a.read('indemma/data/store.json'))
        return b

    def kept(self, m):
        with m.here():
            return store_check.kept_sets()

    PNG = 'assets/props/kit/rock_Image_0.png'

    def test_a_pull_takes_away_what_the_new_version_dropped_and_restore_puts_it_back(self):
        b = self.dropping()
        run('git', '-C', b.repo, 'pull', '-q')   # check reads the store checkout as it is
        with b.here():
            self.assertIn('props', store_check.load_placed(b.root), 'the first pull recorded what it placed')
            rep = store_check.report(b.root)
        self.assertTrue(any(self.PNG in d for d in rep['dropped']), rep['dropped'])
        self.assertFalse(rep['ok'], 'a file the current packs dropped makes the checkout stale: sync_checkout pulls')
        self.assertNotIn(self.PNG, rep['extra'].get('pack props', []), 'not "new here": push would send it back')
        code, stop, out = b.call(store_check.pull)
        self.assertEqual((code, stop), (0, ''), out)
        self.assertIn('took away 1 files the packs\' new versions dropped', out)
        with b.here():
            after = store_check.report(b.root)
        self.assertEqual((after['dropped'], after['ok']), ([], True), after['notes'])
        self.assertFalse(os.path.exists(os.path.join(b.root, self.PNG)))
        self.assertTrue(os.path.exists(os.path.join(b.root, 'assets/props/kit/rock.glb')))
        kept = self.kept(b)
        self.assertEqual([k['files'] for k in kept], [[self.PNG]])
        self.assertNotIn(self.PNG, store_check.load_placed(b.root)['props']['files'])
        with b.here():
            store_check.restore(kept[0]['name'])
        self.assertEqual(b.read('indemma/' + self.PNG), b'P' * 200)

    def test_pull_keeps_only_the_file_the_pack_dropped(self):
        b = self.dropping()
        retained = 'assets/props/kit/rock.glb'
        local = 'assets/props/kit/own.png'
        b.write('indemma/' + local, b'P' * 200)
        paths = {path: os.path.join(b.root, path) for path in (retained, local)}
        before = {path: os.stat(file) for path, file in paths.items()}
        read_sum = store_check.Sums.of

        def sum_store_file(sums, file):
            self.assertNotEqual(file, paths[local])
            return read_sum(sums, file)

        with mock.patch.object(store_check.Sums, 'of', sum_store_file):
            code, stop, out = b.call(store_check.pull)

        self.assertEqual((code, stop), (0, ''), out)
        self.assertFalse(os.path.lexists(os.path.join(b.root, self.PNG)))
        kept, = self.kept(b)
        self.assertEqual(kept['label'], 'before-pull')
        self.assertEqual(kept['files'], [self.PNG])
        self.assertEqual(b.read(f'storage/{store_check.KEPT_DIR}/{kept["name"]}/{self.PNG}'), b'P' * 200)
        self.assertEqual(b.read('indemma/' + retained), b'G' * 300)
        self.assertEqual(b.read('indemma/' + local), b'P' * 200)
        for path, file in paths.items():
            after = os.stat(file)
            self.assertEqual((after.st_ino, after.st_mtime_ns), (before[path].st_ino, before[path].st_mtime_ns), path)

    def test_a_dropped_file_changed_here_is_left_and_named(self):
        b = self.dropping()
        b.write('indemma/' + self.PNG, b'my own work')
        code, stop, out = b.call(store_check.pull)
        self.assertEqual((code, stop), (0, ''), out)
        self.assertEqual(b.read('indemma/' + self.PNG), b'my own work')
        self.assertIn(f'left     {self.PNG}', out)
        self.assertEqual(self.kept(b), [])

    def test_a_dropped_file_git_tracks_is_untouched(self):
        b = self.dropping()
        run('git', '-C', b.root, 'add', '-f', self.PNG)
        code, stop, out = b.call(store_check.pull)
        self.assertEqual((code, stop), (0, ''), out)
        self.assertEqual(b.read('indemma/' + self.PNG), b'P' * 200)
        self.assertEqual(self.kept(b), [])

    def test_without_a_record_the_store_history_decides(self):
        b = self.dropping(git_root=False)
        with b.here():
            self.assertEqual(store_check.load_placed(b.root), {}, 'outside git: no record')
        b.write('indemma/assets/props/kit/mine.glb', b'never in the store')
        code, stop, out = b.call(store_check.pull)
        self.assertEqual((code, stop), (0, ''), out)
        self.assertFalse(os.path.exists(os.path.join(b.root, self.PNG)), out)
        self.assertEqual([k['files'] for k in self.kept(b)], [[self.PNG]])
        self.assertEqual(b.read('indemma/assets/props/kit/mine.glb'), b'never in the store', 'new here: stays')

    def test_a_release_checkout_takes_a_dropped_file_away_once(self):
        b = self.dropping(store_set='release')
        self.assertFalse(os.path.exists(os.path.join(b.root, self.PNG)), 'outside the release set: never pulled')
        b.write('indemma/' + self.PNG, b'P' * 200)   # the library's old copy, there anyway (an older checkout)
        code, stop, out = b.call(store_check.pull)
        self.assertEqual((code, stop), (0, ''), out)
        self.assertFalse(os.path.exists(os.path.join(b.root, self.PNG)))
        self.assertIn('took away 1 files the packs\' new versions dropped', out)
        self.assertNotIn('not in the release set (a release checkout', out, 'not counted twice')
        self.assertEqual([k['files'] for k in self.kept(b)], [[self.PNG]])

    def test_the_world_pack_is_never_touched_by_the_rule(self):
        self.pushed()
        b = self.other()
        run('git', 'init', '-q', b.root)
        self.assertEqual(b.call(store_check.pull)[0], 0)
        os.remove(os.path.join(self.a.root, 'data/world/heights.json'))
        self.pushed()
        b.write('indemma/data/store.json', self.a.read('indemma/data/store.json'))
        b.call(store_check.pull)
        self.assertEqual(b.read('indemma/data/world/heights.json'), b'{}')

    def test_gitignore_block_names_the_folders(self):
        block = store_check.gitignore_block()
        self.assertIn('/assets/props/\n', block); self.assertIn('/data/world/height.bin\n', block)
        self.assertNotIn('/data/world/world.json', block)
        self.assertIn('/assets/items/\n', block)
        self.assertNotIn('mumedb', block, 'stays in git until it is trimmed')


class StoreLock(unittest.TestCase):
    """AGT.2: one store command at a time on a store checkout (an flock in its .git), and a pid-unique .part name."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        os.makedirs(os.path.join(self.tmp.name, 'store', '.git'))

    def test_second_caller_waits_and_says_who_holds_it(self):
        import threading, time
        events = []
        inside, release = threading.Event(), threading.Event()
        err = io.StringIO()

        def first():
            with store_check.store_lock('pull'):
                inside.set(); release.wait(10); events.append('first-done')

        def second():
            with store_check.store_lock('push'):
                events.append('second')

        with mock.patch.object(store_paths, 'store_repo', return_value=os.path.join(self.tmp.name, 'store')), \
                contextlib.redirect_stderr(err):
            t1 = threading.Thread(target=first); t1.start(); inside.wait(10)
            t2 = threading.Thread(target=second); t2.start()
            time.sleep(0.5)
            self.assertEqual(events, [])            # the second is still waiting
            release.set(); t1.join(10); t2.join(10)
        self.assertEqual(events, ['first-done', 'second'])
        self.assertIn('busy: pid', err.getvalue())
        self.assertIn('store.sh pull', err.getvalue())

    def test_no_store_checkout_means_no_lock(self):
        with mock.patch.object(store_paths, 'store_repo', return_value=os.path.join(self.tmp.name, 'none')):
            with store_check.store_lock('pull'):
                pass

    def test_part_names_differ_per_process_and_put_leaves_none(self):
        self.assertIn(f'.{os.getpid()}.part', store_check.part_name('x/file.glb'))
        self.assertTrue(store_check.part_name('x/file.glb').endswith('.part'))
        target = os.path.join(self.tmp.name, 'a', 'file.bin')
        store_check.put(target, data=b'abc')
        self.assertEqual(os.listdir(os.path.dirname(target)), ['file.bin'])


class TheRepositorysRecord(unittest.TestCase):
    def test_gitignore_holds_the_packs_and_git_tracks_none_of_their_files(self):
        root = os.path.dirname(HERE)
        with open(os.path.join(root, '.gitignore')) as f: ignore = f.read()
        self.assertIn(store_check.gitignore_block(), ignore,
                      '.gitignore holds `tools/store.sh gitignore`')
        tracked = subprocess.run(['git', '-C', root, 'ls-files', '-z', '--', *(f for _, f, _ in store_check.PACKS)],
                                 capture_output=True, text=True, check=True).stdout.split('\0')
        self.assertEqual([p for p in tracked if p and store_check.pack_of(p)], [], 'a pack\'s file tracked by git')
        record = store_check.load_record() or {}
        self.assertEqual(sorted(record.get('packs', {})), sorted(store_check.PACK_NAMES), 'data/store.json names every pack')

    def test_world_json_names_files_the_record_has(self):
        record = store_check.load_record()
        if record is None: self.skipTest('no data/store.json')
        made, files = store_check.world_made(), record['files']
        self.assertTrue(all(not store_paths.is_machine_path(p) for p in files))
        world = (record.get('packs') or {}).get('world') or {}
        if made['grid_sha256'] and not world.get('branch'):
            self.assertTrue(store_check.by_sha(files, 'world/', made['grid_sha256']), 'world.json\'s grid is in the store')
        if made['map_sha256']:
            self.assertEqual(made['map_sha256'], map_seed.file_digest(os.path.join(os.path.dirname(HERE), 'data', 'map'), 'sha256'),
                             'world.json\'s map is the repository\'s map seed, data/map')

    def test_the_world_entry_and_the_grid_agree(self):
        """data/store.json's world entry against the world branch and world.json's grid: one line naming both where they
        differ (BAKE.18). Needs the store checkout with its world branch fetched; skipped without."""
        record = store_check.load_record() or {}
        world = (record.get('packs') or {}).get('world') or {}
        repo = store_paths.store_repo()
        if not world.get('branch') or not store_paths.has_store_repo() or store_check.world_rev(repo, world) is None:
            self.skipTest('no world branch entry, or its commit is not in this store checkout (tools/store.sh pull)')
        lines = [n for n in store_check.world_notes(store_check.ROOT, repo, world and record) if 'grid' in n]
        self.assertEqual(lines, [])


class PackFolderLinks(unittest.TestCase):
    """FIX.723: a pack folder that is a link (an old worktree's assets/emaceart -> the main checkout's) is taken away
    before a pull writes, the link only: the folder it points at keeps its files."""

    def test_the_link_goes_and_its_target_stays(self):
        with tempfile.TemporaryDirectory() as tmp:
            main, root = os.path.join(tmp, 'main'), os.path.join(tmp, 'worktree')
            os.makedirs(os.path.join(main, 'assets', 'town'))
            with open(os.path.join(main, 'assets', 'town', 'a.glb'), 'wb') as f:
                f.write(b'glb')
            os.makedirs(os.path.join(root, 'assets'))
            os.symlink(os.path.join(main, 'assets', 'town'), os.path.join(root, 'assets', 'town'))
            os.makedirs(os.path.join(root, 'assets', 'props'))
            with contextlib.redirect_stdout(io.StringIO()):
                gone = store_check.unlink_pack_links(root, ['assets/town', 'assets/props/'])
            self.assertEqual(gone, ['assets/town'])
            self.assertFalse(os.path.lexists(os.path.join(root, 'assets', 'town')))
            self.assertTrue(os.path.isdir(os.path.join(root, 'assets', 'props')), 'a real folder is left alone')
            self.assertTrue(os.path.isfile(os.path.join(main, 'assets', 'town', 'a.glb')), 'the target keeps its files')


if __name__ == '__main__':
    unittest.main()


class SeedMapPlaced(unittest.TestCase):
    def root(self, folder, map_sha256):
        os.makedirs(os.path.join(folder, 'data', 'map', 'rooms'))
        os.makedirs(os.path.join(folder, 'data', 'world'))
        with open(os.path.join(folder, 'data', 'map', 'map.txt'), 'w') as f: f.write('type mmapper2xml\nversion 1.0.0\n')
        with open(os.path.join(folder, 'data', 'map', 'rooms', '000.txt'), 'w') as f: f.write('room mm:1\nid 1\nname A\n')
        with open(os.path.join(folder, 'data', 'world', 'world.json'), 'w') as f:
            json.dump({'map': {'file': 'map', 'sha256': map_sha256 or store_check.seed_digest(folder)}}, f)
        return folder

    def test_a_world_baked_from_the_repositorys_seed_places_no_map_from_the_store(self):
        with tempfile.TemporaryDirectory() as folder:
            root = self.root(folder, None)
            self.assertEqual([e for e in store_check.placed(root, {'files': {}}) if e.get('why')], [])

    def test_a_world_of_another_map_is_named(self):
        with tempfile.TemporaryDirectory() as folder:
            root = self.root(folder, 'f' * 64)
            why = [e['why'] for e in store_check.placed(root, {'files': {}}) if e.get('why')]
            self.assertEqual(len(why), 1)
            self.assertIn('neither data/map', why[0])
