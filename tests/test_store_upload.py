from __future__ import annotations

import json
import os
import signal
import stat
import subprocess
import sys
import tempfile
import time
import unittest
from pathlib import Path

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, os.path.join(ROOT, 'tests'))
sys.path.insert(0, ROOT)
import store_check  # noqa: E402
import store_upload  # noqa: E402
import store_world_files  # noqa: E402
import test_store_check  # noqa: E402


def _write_hook(bare_repo, script):
    hook = Path(bare_repo) / 'hooks' / 'pre-receive'
    hook.write_text('#!/usr/bin/env bash\n' + script + '\n', encoding='utf-8')
    hook.chmod(hook.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)


def _clear_hook(bare_repo):
    hook = Path(bare_repo) / 'hooks' / 'pre-receive'
    if hook.exists():
        hook.unlink()


class StoreStageAndUpload(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix='bake232-store-')
        self.remote = os.path.join(self.tmp, 'remote.git')
        test_store_check.run('git', 'init', '--bare', '-q', self.remote)
        self.a = test_store_check.Machine(self.tmp, 'a', self.remote)

    def tearDown(self):
        import shutil
        shutil.rmtree(self.tmp, ignore_errors=True)
    def _write_world(self, machine, tag):
        wdir = Path(machine.root) / 'data' / 'world'
        wdir.mkdir(parents=True, exist_ok=True)
        grid = f'grid-{tag}'.encode()
        (wdir / 'height_fine.bin').write_bytes(grid)
        (wdir / 'manifest.json').write_text(json.dumps({'tag': tag}), encoding='utf-8')
        (wdir / 'world.json').write_text(
            json.dumps({'height_fine': {'sha256': test_store_check.sha(grid)}}), encoding='utf-8')

    def test_stage_and_upload_matches_sync_push_and_protects_from_prune(self):
        self._write_world(self.a, 'v1')
        code, stop, _ = self.a.call(store_check.push, only=['world'])
        self.assertEqual(code, 0, stop)
        v1_commit = store_check.load_record(self.a.root)['packs']['world']['commit']

        self._write_world(self.a, 'v2')
        extra = Path(self.a.repo) / 'maps' / 'extra.txt'
        extra.parent.mkdir(parents=True, exist_ok=True)
        extra.write_text('m', encoding='utf-8')
        store_check.git(self.a.repo, 'add', 'maps/extra.txt')
        store_check.git(self.a.repo, 'commit', '-q', '-m', 'main change')
        staged_main = store_check.git(self.a.repo, 'rev-parse', 'HEAD').stdout.strip()

        code, stop, _ = self.a.call(store_check.push, only=['world'], stage_only=True)
        self.assertEqual(code, 0, stop)
        rec = store_check.load_record(self.a.root)
        staged_world = rec['packs']['world']['commit']
        self.assertEqual(rec['commit'], staged_main)
        self.assertEqual(store_check.git(self.a.repo, 'rev-parse', store_upload.staged_ref(staged_world)).stdout.strip(), staged_world)
        self.assertEqual(store_upload.verify_record(store_check, root=self.a.root, repo=self.a.repo, strict_world=True, quiet=True), 1)

        store_check.git(self.a.repo, 'prune', '--expire=now')
        self.assertTrue(store_check.has_commit(self.a.repo, staged_world))

        code, stop, out = self.a.call(lambda r: store_upload.upload_world(store_check, root=r))
        self.assertEqual(code, 0, stop)
        self.assertEqual(store_upload.verify_record(store_check, root=self.a.root, repo=self.a.repo, strict_world=True), 0)
        self.assertEqual(store_check.origin_head(self.a.repo, store_check.WORLD_BRANCH), staged_world)
        self.assertEqual(store_check.origin_head(self.a.repo, store_check.WORLD_PREV_BRANCH), v1_commit)
        self.assertEqual(store_check.origin_head(self.a.repo, store_check.BRANCH), staged_main)
        self.assertNotEqual(store_check.git(self.a.repo, 'rev-parse', '-q', '--verify', store_upload.staged_ref(staged_world), check=False).returncode, 0)

        code2, stop2, out2 = self.a.call(lambda r: store_upload.upload_world(store_check, root=r))
        self.assertEqual(code2, 0, stop2)
        self.assertIn('already on origin', out2)

    def test_missing_staged_commit_stops_and_expired_refs_are_dropped(self):
        self._write_world(self.a, 'missing')
        code, stop, _ = self.a.call(store_check.push, only=['world'], stage_only=True)
        self.assertEqual(code, 0, stop)
        old_commit = store_check.load_record(self.a.root)['packs']['world']['commit']
        self.assertEqual(store_upload.expire_staged_refs(store_check, self.a.repo, max_age=0, now=time.time() + 10), 1)
        self.assertNotEqual(store_check.git(self.a.repo, 'rev-parse', '-q', '--verify', store_upload.staged_ref(old_commit), check=False).returncode, 0)
        store_check.git(self.a.repo, 'prune', '--expire=now')
        self.assertFalse(store_check.has_commit(self.a.repo, old_commit))

        code, stop, _ = self.a.call(lambda r: store_upload.upload_world(store_check, root=r))
        self.assertEqual(code, 'stop')
        self.assertIn('missing', stop)

    def test_concurrent_upload_waits_for_lock_then_finds_commits_on_origin(self):
        self._write_world(self.a, 'locktest')
        code, stop, _ = self.a.call(store_check.push, only=['world'], stage_only=True)
        self.assertEqual(code, 0, stop)
        _write_hook(self.remote, 'sleep 1.2')
        try:
            env = {**os.environ, 'MUME_STORE_REPO': self.a.repo, 'MUME_STORAGE': self.a.beside}
            cmd = [sys.executable, '-c',
                   f'import sys; sys.path.insert(0, {os.path.join(ROOT, "tools")!r}); '
                   f'sys.path.insert(0, {ROOT!r}); import store_check; '
                   f'store_check.ROOT = {self.a.root!r}; '
                   f'sys.exit(store_check.main(["upload-world"]))']
            p1 = subprocess.Popen(cmd, env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
            time.sleep(0.3)
            p2 = subprocess.Popen(cmd, env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
            out1, err1 = p1.communicate(timeout=30)
            out2, err2 = p2.communicate(timeout=30)
            self.assertEqual(p1.returncode, 0, out1 + err1)
            self.assertEqual(p2.returncode, 0, out2 + err2)
            self.assertIn('busy:', out2 + err2)
            self.assertIn('already on origin', out2)
        finally:
            _clear_hook(self.remote)


class LandParallelUpload(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix='bake232-land-')
        self.bare_code = os.path.join(self.tmp, 'code.git')
        self.bare_store = os.path.join(self.tmp, 'store.git')
        self.main_wt = os.path.join(self.tmp, 'main')
        self.branch_wt = os.path.join(self.tmp, 'wt')
        self.store_wt = os.path.join(self.tmp, 'store')
        self.storage = os.path.join(self.tmp, 'storage')
        os.makedirs(self.storage)

        self._git(self.tmp, 'init', '--bare', '-q', self.bare_code)
        self._git(self.tmp, 'init', '--bare', '-q', self.bare_store)
        self._git(self.tmp, 'clone', '-q', self.bare_store, self.store_wt)
        self._git(self.store_wt, 'config', 'user.email', 'lachupe@gmail.com')
        self._git(self.store_wt, 'config', 'user.name', 'Test')
        (Path(self.store_wt) / 'README.md').write_text('store\n', encoding='utf-8')
        self._git(self.store_wt, 'add', 'README.md')
        self._git(self.store_wt, 'commit', '-q', '-m', 'init store')
        self._git(self.store_wt, 'branch', '-M', 'main')
        self._git(self.store_wt, 'push', '-q', '-u', 'origin', 'main')

        self._git(self.tmp, 'clone', '-q', self.bare_code, self.main_wt)
        self._git(self.main_wt, 'config', 'user.email', 'lachupe@gmail.com')
        self._git(self.main_wt, 'config', 'user.name', 'Test')
        for rel in ('tools/land.sh', 'tools/store.sh', 'tools/store_check.py', 'tools/store_upload.py', 'tools/store_inside.py',
                    'tools/store_world_files.py',
                    'tools/store_paths.py', 'tools/release_set.py', 'tools/house_pack.py', 'tools/texture_imports.py',
                    'tools/lib/land_turns.sh', 'tools/lib/conflict_resolvers.sh', 'tools/lib/path_lists.sh',
                    'tools/lib/disk_floor.sh', 'tools/lib/stale_tools.sh', 'tools/machine.sh', 'tools/lib/machine.sh'):
            src = Path(ROOT) / rel
            if src.exists():
                dst = Path(self.main_wt) / rel
                dst.parent.mkdir(parents=True, exist_ok=True)
                dst.write_bytes(src.read_bytes())
                dst.chmod(src.stat().st_mode)
        for src in [Path(ROOT) / 'bake' / '__init__.py', Path(ROOT) / 'bake' / 'folders.json',
                    *sorted((Path(ROOT) / 'bake' / 'shared').glob('*.py')),
                    *sorted((Path(ROOT) / 'bake' / 'shared').glob('*.json')),
                    *sorted((Path(ROOT) / 'data' / 'vocab').glob('*.json'))]:
            if src.exists():
                rel = src.relative_to(ROOT)
                dst = Path(self.main_wt) / rel
                dst.parent.mkdir(parents=True, exist_ok=True)
                dst.write_bytes(src.read_bytes())
        self._write_stub('bake/shared/manifest.py',
                         'def pack_files(_name):\n    return ("height_fine.bin", "manifest.json", "world.json")\n')

        self._write_stub('tools/worktree_setup.sh', '#!/usr/bin/env bash\nexit 0\n')
        self._write_stub('tools/sync_checkout.sh', '#!/usr/bin/env bash\nexit 0\n')
        self._write_stub('tools/godot_slot.sh', '#!/usr/bin/env bash\nexit 1\n')
        self._write_stub('tools/records.py', 'import sys\nprint("0 record paths")\n')
        self._write_stub('tools/land_stages.py', 'import sys\nsys.exit(0)\n')
        self._write_stub('tools/facts.py', 'import sys\nsys.exit(0)\n')
        self._write_stub('tools/preflight.py', 'import sys\nsys.exit(0)\n')
        self._write_stub('tools/gate_results.py', 'import sys\nsys.exit(0)\n')
        self._write_stub('tools/changelog_add.py', 'import sys\nsys.exit(0)\n')
        self._write_stub('tools/claim.sh', '#!/usr/bin/env bash\nexit 0\n')
        self._write_stub('tools/quick_gate.sh',
                         '#!/usr/bin/env bash\n'
                         'if [[ "${GATE_PHASE:-}" != before ]]; then\n'
                         '  [[ -n "${GATE_MARKER:-}" ]] && echo "gate_start" >> "$GATE_MARKER"\n'
                         '  sleep "${GATE_SLEEP:-0}"\n'
                         '  exit "${GATE_EXIT:-0}"\n'
                         'fi\n'
                         'exit 0\n')
        self._write_stub('bake/needs.py',
                         'import os, sys\n'
                         'if os.path.exists("data/world/.baked"):\n'
                         '    sys.exit(0)\n'
                         'print("stale")\n'
                         'sys.exit(1)\n')
        self._write_stub('bake/bake_inputs.py', 'print("data/world/world.json")\n')
        self._write_stub('bake/release.sh',
                         '#!/usr/bin/env bash\nset -e\n'
                         'mkdir -p data/world\n'
                         'echo "${WORLD_TAG:-world-v2}" > data/world/height_fine.bin\n'
                         'python3 -c \'import hashlib, json; h=hashlib.sha256(open("data/world/height_fine.bin","rb").read()).hexdigest(); '
                         'open("data/world/world.json","w").write(json.dumps({"height_fine":{"sha256":h}})); '
                         'open("data/world/manifest.json","w").write(json.dumps({"tag":"v2"}))\'\n'
                         'touch data/world/.baked\n'
                         'tools/store.sh push ${RELEASE_PUSH_ARGS:-}\n')

        wdir = Path(self.main_wt) / 'data' / 'world'
        wdir.mkdir(parents=True, exist_ok=True)
        (wdir / 'height_fine.bin').write_bytes(b'world-v1')
        h1 = test_store_check.sha(b'world-v1')
        (wdir / 'world.json').write_text(json.dumps({'height_fine': {'sha256': h1}}), encoding='utf-8')
        (wdir / 'manifest.json').write_text(json.dumps({'tag': 'v1'}), encoding='utf-8')
        (Path(self.main_wt) / 'data' / 'release').mkdir(parents=True, exist_ok=True)
        (Path(self.main_wt) / 'data' / 'release' / 'release_set.json').write_text(json.dumps({'files': []}), encoding='utf-8')
        (Path(self.main_wt) / '.gitignore').write_text('data/world/height_fine.bin\ndata/world/manifest.json\ndata/world/.baked\n__pycache__/\n*.pyc\n', encoding='utf-8')

        env = self._env()
        r = subprocess.run(['tools/store.sh', 'push', '--only=world'], cwd=self.main_wt, env=env, capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)

        (Path(self.main_wt) / '.git' / 'machine.conf').write_text('ROLE=integrator\nDISK_FLOOR_GB=0\n', encoding='utf-8')
        self._git(self.main_wt, 'add', '-A')
        self._git(self.main_wt, 'commit', '-q', '-m', 'init main')
        self._git(self.main_wt, 'branch', '-M', 'main')
        self._git(self.main_wt, 'push', '-q', '-u', 'origin', 'main')
        self._git(self.main_wt, 'worktree', 'add', '-q', '-b', 'feat/test', self.branch_wt, 'main')
        (Path(self.branch_wt) / 'change.txt').write_text('hello\n', encoding='utf-8')
        self._git(self.branch_wt, 'add', 'change.txt')
        self._git(self.branch_wt, 'commit', '-q', '-m', 'test change\n\nChangelog: none')

    def tearDown(self):
        import shutil
        shutil.rmtree(self.tmp, ignore_errors=True)

    def _git(self, cwd, *args):
        subprocess.run(['git', '-C', cwd, *args], check=True, capture_output=True, text=True)

    def _write_stub(self, rel, body):
        p = Path(self.main_wt) / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(body, encoding='utf-8')
        p.chmod(p.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)

    def _env(self, **extra):
        env = {**os.environ, 'MUME_STORE_REPO': self.store_wt, 'MUME_STORAGE': self.storage, 'LAND_REMOTE': 'origin',
               'INDEMMA_WORLD_FILES': 'off'}
        env.update(extra)
        return env

    def _main_head(self):
        return subprocess.run(['git', '-C', self.bare_code, 'rev-parse', 'refs/heads/main'],
                              capture_output=True, text=True, check=True).stdout.strip()

    def test_upload_ends_before_gate_and_after_gate(self):
        before_main = self._main_head()
        r = subprocess.run(['bash', 'tools/land.sh', '--session=Test', '--gate', '--bake'],
                           cwd=self.branch_wt, env=self._env(GATE_SLEEP='0.5'), capture_output=True, text=True, timeout=60)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertIn('store upload started in background', r.stdout)
        self.assertIn('store upload finished in', r.stdout)
        self.assertNotEqual(self._main_head(), before_main)
        rec = json.loads((Path(self.branch_wt) / 'data' / 'store.json').read_text())
        self.assertEqual(store_check.origin_head(self.store_wt, store_check.WORLD_BRANCH), rec['packs']['world']['commit'])

    def test_the_landed_bake_gets_its_release_file_after_the_landing(self):
        r = subprocess.run(['bash', 'tools/land.sh', '--session=Test', '--gate', '--bake'], cwd=self.branch_wt,
                           env=self._env(GATE_SLEEP='0', INDEMMA_WORLD_FILES='on'), capture_output=True, text=True, timeout=60)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertIn('release file is sent in the background', r.stdout)
        world = json.loads((Path(self.branch_wt) / 'data' / 'store.json').read_text())['packs']['world']
        file = Path(self.bare_store + '.files') / store_world_files.file_name(world['store'], world['commit'])
        until, said = time.time() + 20, ''
        while time.time() < until and store_world_files.DONE not in said:
            time.sleep(0.1)
            said = ''.join(log.read_text() for log in (Path(self.main_wt) / '.git').glob('world-files-*.log'))
        self.assertTrue(said.endswith(store_world_files.DONE + '\n'), said)
        self.assertTrue(file.is_file(), said)

    def test_upload_ends_after_gate(self):
        _write_hook(self.bare_store, 'sleep 1.2')
        try:
            r = subprocess.run(['bash', 'tools/land.sh', '--session=Test', '--gate', '--bake'],
                               cwd=self.branch_wt, env=self._env(GATE_SLEEP='0'), capture_output=True, text=True, timeout=60)
            self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
            self.assertIn('store upload finished in', r.stdout)
            rec = json.loads((Path(self.branch_wt) / 'data' / 'store.json').read_text())
            self.assertEqual(store_check.origin_head(self.store_wt, store_check.WORLD_BRANCH), rec['packs']['world']['commit'])
        finally:
            _clear_hook(self.bare_store)

    def test_upload_failure_stops_landing_without_pushing_main(self):
        before_main = self._main_head()
        _write_hook(self.bare_store, 'echo "reject hook" >&2; exit 1')
        try:
            r = subprocess.run(['bash', 'tools/land.sh', '--session=Test', '--gate', '--bake'],
                               cwd=self.branch_wt, env=self._env(), capture_output=True, text=True, timeout=60)
            self.assertNotEqual(r.returncode, 0)
            self.assertIn('store upload FAILED', r.stdout + r.stderr)
            self.assertEqual(self._main_head(), before_main)
        finally:
            _clear_hook(self.bare_store)

    def test_sigterm_stops_upload_and_resume_uploads_missing_world(self):
        before_main = self._main_head()
        marker = os.path.join(self.tmp, 'gate.mark')
        _write_hook(self.bare_store, 'sleep 10')
        p = subprocess.Popen(['bash', 'tools/land.sh', '--session=Test', '--gate', '--bake'],
                             cwd=self.branch_wt, env=self._env(GATE_SLEEP='10', GATE_MARKER=marker),
                             stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        deadline = time.time() + 15
        while time.time() < deadline and not os.path.exists(marker):
            time.sleep(0.1)
        self.assertTrue(os.path.exists(marker), 'gate never started')
        time.sleep(0.3)
        p.send_signal(signal.SIGTERM)
        p.communicate(timeout=15)
        self.assertEqual(self._main_head(), before_main)
        _clear_hook(self.bare_store)
        r2 = subprocess.run(['bash', 'tools/land.sh', '--session=Test', '--gate', '--bake'],
                            cwd=self.branch_wt, env=self._env(GATE_SLEEP='0'), capture_output=True, text=True, timeout=60)
        self.assertEqual(r2.returncode, 0, r2.stdout + r2.stderr)
        self.assertNotEqual(self._main_head(), before_main)
        rec = json.loads((Path(self.branch_wt) / 'data' / 'store.json').read_text())
        self.assertEqual(store_check.origin_head(self.store_wt, store_check.WORLD_BRANCH), rec['packs']['world']['commit'])

    def test_sigkill_leaves_upload_to_finish_and_second_landing_waits_and_reuses(self):
        before_main = self._main_head()
        marker = os.path.join(self.tmp, 'gate_kill.mark')
        _write_hook(self.bare_store, 'sleep 1.5')
        try:
            p = subprocess.Popen(['bash', 'tools/land.sh', '--session=Test', '--gate', '--bake'],
                                 cwd=self.branch_wt, env=self._env(GATE_SLEEP='5', GATE_MARKER=marker),
                                 stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
            deadline = time.time() + 15
            while time.time() < deadline and not os.path.exists(marker):
                time.sleep(0.1)
            self.assertTrue(os.path.exists(marker), 'gate never started')
            time.sleep(0.2)
            p.send_signal(signal.SIGKILL)
            p.communicate(timeout=15)
            self.assertEqual(self._main_head(), before_main)
            r2 = subprocess.run(['bash', 'tools/land.sh', '--session=Test', '--gate', '--bake'],
                                cwd=self.branch_wt, env=self._env(GATE_SLEEP='0'), capture_output=True, text=True, timeout=60)
            self.assertEqual(r2.returncode, 0, r2.stdout + r2.stderr)
            self.assertNotEqual(self._main_head(), before_main)
        finally:
            _clear_hook(self.bare_store)

    def test_no_tests_refuses_when_store_json_names_unpushed_world(self):
        before_main = self._main_head()
        rec_path = Path(self.branch_wt) / 'data' / 'store.json'
        rec = json.loads(rec_path.read_text())
        rec['packs']['world']['commit'] = '0' * 40
        rec_path.write_text(json.dumps(rec, indent=1) + '\n', encoding='utf-8')
        self._git(self.branch_wt, 'add', 'data/store.json')
        self._git(self.branch_wt, 'commit', '-q', '-m', 'bogus world commit')
        (Path(self.branch_wt) / 'data' / 'world' / '.baked').write_text('', encoding='utf-8')
        for name in ('height_fine.bin', 'manifest.json'):
            src = Path(self.main_wt) / 'data' / 'world' / name
            (Path(self.branch_wt) / 'data' / 'world' / name).write_bytes(src.read_bytes())
        _write_hook(self.bare_store, 'exit 1')
        try:
            r = subprocess.run(['bash', 'tools/land.sh', '--session=Test', '--no-tests'],
                               cwd=self.branch_wt, env=self._env(), capture_output=True, text=True, timeout=60)
            self.assertNotEqual(r.returncode, 0)
            self.assertIn('FAILED', r.stdout + r.stderr)
            self.assertIn('000000000000', r.stdout + r.stderr)
            self.assertEqual(self._main_head(), before_main)
        finally:
            _clear_hook(self.bare_store)

    def _run_chain_A(self, resume_args):
        before_main = self._main_head()
        branch_b = os.path.join(self.tmp, 'wt_b')
        self._git(self.main_wt, 'worktree', 'add', '-q', '-b', 'feat/other', branch_b, 'main')
        (Path(branch_b) / 'other.txt').write_text('b\n', encoding='utf-8')
        self._git(branch_b, 'add', 'other.txt')
        self._git(branch_b, 'commit', '-q', '-m', 'other change\n\nChangelog: none')

        _write_hook(self.bare_store, 'exit 1')
        try:
            r_a1 = subprocess.run(['bash', 'tools/land.sh', '--session=Test', '--gate', '--bake'],
                                  cwd=self.branch_wt, env=self._env(), capture_output=True, text=True, timeout=60)
            self.assertNotEqual(r_a1.returncode, 0)
        finally:
            _clear_hook(self.bare_store)

        old_ts = time.time() - 7200
        for root_d, _dirs, files in os.walk(os.path.join(self.store_wt, '.git', 'objects')):
            for fn in files:
                os.utime(os.path.join(root_d, fn), (old_ts, old_ts))

        (Path(branch_b) / 'bake' / 'release.sh').write_text(
            '#!/usr/bin/env bash\nset -e\n'
            'mkdir -p data/world\n'
            'echo "world-vB" > data/world/height_fine.bin\n'
            'python3 -c \'import hashlib, json; h=hashlib.sha256(open("data/world/height_fine.bin","rb").read()).hexdigest(); '
            'open("data/world/world.json","w").write(json.dumps({"height_fine":{"sha256":h}})); '
            'open("data/world/manifest.json","w").write(json.dumps({"tag":"vB"}))\'\n'
            'touch data/world/.baked\n'
            'tools/store.sh push ${RELEASE_PUSH_ARGS:-}\n', encoding='utf-8')
        (Path(branch_b) / 'bake' / 'release.sh').chmod(0o755)
        self._git(branch_b, 'add', 'bake/release.sh')
        self._git(branch_b, 'commit', '-q', '-m', 'world B\n\nChangelog: none')

        r_b = subprocess.run(['bash', 'tools/land.sh', '--session=Test', '--gate', '--bake'],
                             cwd=branch_b, env=self._env(GATE_EXIT='1', GATE_SLEEP='0.5'), capture_output=True, text=True, timeout=60)
        self.assertNotEqual(r_b.returncode, 0)
        time.sleep(1.1)

        r_a2 = subprocess.run(['bash', 'tools/land.sh', '--session=Test', *resume_args],
                              cwd=self.branch_wt, env=self._env(), capture_output=True, text=True, timeout=60)
        main_head = self._main_head()
        self.assertEqual(r_a2.returncode, 0, r_a2.stdout + r_a2.stderr)
        self.assertNotEqual(main_head, before_main)
        committed = json.loads(subprocess.run(
            ['git', '-C', self.bare_code, 'show', f'{main_head}:data/store.json'],
            capture_output=True, text=True, check=True).stdout)
        want_world = committed['packs']['world']['commit']
        self.assertEqual(store_check.origin_head(self.store_wt, store_check.WORLD_BRANCH), want_world,
                         'main names a world commit that origin does not hold')
        status = subprocess.run(['git', '-C', self.branch_wt, 'status', '--porcelain'],
                                capture_output=True, text=True, check=True).stdout
        self.assertEqual(status.strip(), '')

    def test_fault_A_chain_with_gate(self):
        self._run_chain_A(['--gate', '--bake'])

    def test_fault_A_chain_with_no_tests(self):
        self._run_chain_A(['--no-tests'])

    def test_fault_B_diverged_store_main_lands(self):
        other_store = os.path.join(self.tmp, 'other_store')
        self._git(self.tmp, 'clone', '-q', self.bare_store, other_store)
        self._git(other_store, 'checkout', '-q', '-B', 'main', 'origin/main')
        self._git(other_store, 'config', 'user.email', 'lachupe@gmail.com')
        self._git(other_store, 'config', 'user.name', 'Other')
        (Path(other_store) / 'other_machine.txt').write_text('from other\n', encoding='utf-8')
        self._git(other_store, 'add', 'other_machine.txt')
        self._git(other_store, 'commit', '-q', '-m', 'other machine commit')
        self._git(other_store, 'push', '-q', 'origin', 'main')

        (Path(self.store_wt) / 'local_store.txt').write_text('from local\n', encoding='utf-8')
        self._git(self.store_wt, 'add', 'local_store.txt')
        self._git(self.store_wt, 'commit', '-q', '-m', 'local store commit')

        before_main = self._main_head()
        r = subprocess.run(['bash', 'tools/land.sh', '--session=Test', '--gate', '--bake'],
                           cwd=self.branch_wt, env=self._env(), capture_output=True, text=True, timeout=60)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        main_head = self._main_head()
        self.assertNotEqual(main_head, before_main)
        committed = json.loads(subprocess.run(
            ['git', '-C', self.bare_code, 'show', f'{main_head}:data/store.json'],
            capture_output=True, text=True, check=True).stdout)
        self.assertEqual(store_check.origin_head(self.store_wt, store_check.BRANCH), committed['commit'])
        self.assertEqual(store_check.origin_head(self.store_wt, store_check.WORLD_BRANCH), committed['packs']['world']['commit'])

    def test_missing_staged_commit_stops_with_clear_line(self):
        before_main = self._main_head()
        _write_hook(self.bare_store, 'exit 1')
        try:
            r1 = subprocess.run(['bash', 'tools/land.sh', '--session=Test', '--gate', '--bake'],
                                cwd=self.branch_wt, env=self._env(), capture_output=True, text=True, timeout=60)
            self.assertNotEqual(r1.returncode, 0)
        finally:
            _clear_hook(self.bare_store)
        refs = subprocess.run(['git', '-C', self.store_wt, 'for-each-ref', '--format=%(refname)', 'refs/indemma/'],
                              capture_output=True, text=True, check=True).stdout.splitlines()
        for ref in refs:
            self._git(self.store_wt, 'update-ref', '-d', ref)
        self._git(self.store_wt, 'prune', '--expire=now')
        r2 = subprocess.run(['bash', 'tools/land.sh', '--session=Test', '--gate', '--bake'],
                            cwd=self.branch_wt, env=self._env(), capture_output=True, text=True, timeout=60)
        self.assertNotEqual(r2.returncode, 0)
        self.assertEqual(self._main_head(), before_main)
        out2 = r2.stdout + r2.stderr
        self.assertIn('tools/store.sh push --only=world --take-mine', out2)
        self.assertIn('commit data/store.json', out2)
        self.assertIn('land.sh again', out2)

        time.sleep(1.1)
        r_push = subprocess.run(['tools/store.sh', 'push', '--only=world', '--take-mine'],
                                cwd=self.branch_wt, env=self._env(), capture_output=True, text=True, timeout=60)
        self.assertEqual(r_push.returncode, 0, r_push.stdout + r_push.stderr)
        self._git(self.branch_wt, 'add', 'data/store.json')
        self._git(self.branch_wt, 'commit', '-q', '-m', 're-push world record')
        r3 = subprocess.run(['bash', 'tools/land.sh', '--session=Test', '--gate', '--bake'],
                            cwd=self.branch_wt, env=self._env(), capture_output=True, text=True, timeout=60)
        self.assertEqual(r3.returncode, 0, r3.stdout + r3.stderr)
        main_head = self._main_head()
        self.assertNotEqual(main_head, before_main)
        committed = json.loads(subprocess.run(
            ['git', '-C', self.bare_code, 'show', f'{main_head}:data/store.json'],
            capture_output=True, text=True, check=True).stdout)
        self.assertEqual(store_check.origin_head(self.store_wt, store_check.WORLD_BRANCH),
                         committed['packs']['world']['commit'])

    def test_other_landing_world_kept_on_world_prev_when_resumed_upload_fails_gate(self):
        _write_hook(self.bare_store, 'exit 1')
        try:
            r_a1 = subprocess.run(['bash', 'tools/land.sh', '--session=Test', '--gate', '--bake'],
                                  cwd=self.branch_wt, env=self._env(), capture_output=True, text=True, timeout=60)
            self.assertNotEqual(r_a1.returncode, 0)
        finally:
            _clear_hook(self.bare_store)
        world_a = json.loads((Path(self.branch_wt) / 'data' / 'store.json').read_text())['packs']['world']['commit']

        branch_b = os.path.join(self.tmp, 'wt_b')
        self._git(self.main_wt, 'worktree', 'add', '-q', '-b', 'feat/other', branch_b, 'main')
        (Path(branch_b) / 'other.txt').write_text('b\n', encoding='utf-8')
        self._git(branch_b, 'add', 'other.txt')
        self._git(branch_b, 'commit', '-q', '-m', 'other change\n\nChangelog: none')
        r_b = subprocess.run(['bash', 'tools/land.sh', '--session=Test', '--gate', '--bake'],
                             cwd=branch_b, env=self._env(WORLD_TAG='world-v3'),
                             capture_output=True, text=True, timeout=60)
        self.assertEqual(r_b.returncode, 0, r_b.stdout + r_b.stderr)
        main_after_b = self._main_head()
        world_b = json.loads(subprocess.run(
            ['git', '-C', self.bare_code, 'show', f'{main_after_b}:data/store.json'],
            capture_output=True, text=True, check=True).stdout)['packs']['world']['commit']
        self.assertNotEqual(world_b, world_a)

        r_conf = subprocess.run(['bash', 'tools/land.sh', '--session=Test', '--gate', '--bake'],
                                cwd=self.branch_wt, env=self._env(), capture_output=True, text=True, timeout=60)
        self.assertEqual(r_conf.returncode, 3, r_conf.stdout + r_conf.stderr)
        self._git(self.branch_wt, 'checkout', '--ours', '.')
        self._git(self.branch_wt, 'add', '-A')
        self._git(self.branch_wt, 'commit', '-q', '-m', 'keep ours')

        r_a2 = subprocess.run(['bash', 'tools/land.sh', '--session=Test', '--gate', '--bake'],
                              cwd=self.branch_wt, env=self._env(GATE_EXIT='1', GATE_SLEEP='2'),
                              capture_output=True, text=True, timeout=60)
        self.assertNotEqual(r_a2.returncode, 0)
        self.assertEqual(self._main_head(), main_after_b)
        self.assertEqual(store_check.origin_head(self.store_wt, store_check.WORLD_BRANCH), world_a)
        self.assertEqual(store_check.origin_head(self.store_wt, store_check.WORLD_PREV_BRANCH), world_b,
                         'main world from B must be kept on world-prev, not overwritten with stale v1')

    def test_upload_timeout_stops_landing(self):
        before_main = self._main_head()
        _write_hook(self.bare_store, 'sleep 10')
        try:
            r = subprocess.run(['bash', 'tools/land.sh', '--session=Test', '--gate', '--bake'],
                               cwd=self.branch_wt, env=self._env(STORE_UPLOAD_TIMEOUT='1', GATE_SLEEP='0'),
                               capture_output=True, text=True, timeout=30)
            self.assertNotEqual(r.returncode, 0)
            out = r.stdout + r.stderr
            self.assertIn('TIMED OUT', out)
            self.assertIn('run land.sh again', out)
            self.assertEqual(self._main_head(), before_main)
            time.sleep(0.2)
            left = subprocess.run(['pgrep', '-f', self.tmp], capture_output=True, text=True).stdout.strip()
            self.assertEqual(left, '', f'upload process left behind after timeout: {left}')
            lock_path = os.path.join(self.store_wt, '.git', 'indemma-store.lock')
            self.assertEqual(subprocess.run(['flock', '-n', lock_path, 'true']).returncode, 0,
                             'store lock still held after upload timeout')
        finally:
            _clear_hook(self.bare_store)
        r2 = subprocess.run(['bash', 'tools/land.sh', '--session=Test', '--gate', '--bake'],
                            cwd=self.branch_wt, env=self._env(GATE_SLEEP='0'),
                            capture_output=True, text=True, timeout=60)
        self.assertEqual(r2.returncode, 0, r2.stdout + r2.stderr)
        self.assertNotEqual(self._main_head(), before_main)

    def test_main_moved_during_gate_merges_and_lands(self):
        marker = os.path.join(self.tmp, 'gate_moved.marker')
        p = subprocess.Popen(['bash', 'tools/land.sh', '--session=Test', '--gate', '--bake'],
                             cwd=self.branch_wt, env=self._env(GATE_SLEEP='3', GATE_MARKER=marker),
                             stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        deadline = time.time() + 20
        while time.time() < deadline and not os.path.exists(marker):
            time.sleep(0.05)
        self.assertTrue(os.path.exists(marker), 'gate never started')

        other = os.path.join(self.tmp, 'other_code')
        self._git(self.tmp, 'clone', '-q', '-b', 'main', self.bare_code, other)
        self._git(other, 'config', 'user.email', 'lachupe@gmail.com')
        self._git(other, 'config', 'user.name', 'Other')
        (Path(other) / 'moved.py').write_text('x = 1\n', encoding='utf-8')
        self._git(other, 'add', 'moved.py')
        self._git(other, 'commit', '-q', '-m', 'main moved during gate')
        self._git(other, 'push', '-q', 'origin', 'main')

        out, _ = p.communicate(timeout=60)
        self.assertEqual(p.returncode, 0, out)
        main_head = self._main_head()
        self.assertEqual(subprocess.run(
            ['git', '-C', self.bare_code, 'cat-file', '-t', f'{main_head}:moved.py'],
            capture_output=True, text=True, check=True).stdout.strip(), 'blob')
        committed = json.loads(subprocess.run(
            ['git', '-C', self.bare_code, 'show', f'{main_head}:data/store.json'],
            capture_output=True, text=True, check=True).stdout)
        self.assertEqual(store_check.origin_head(self.store_wt, store_check.WORLD_BRANCH),
                         committed['packs']['world']['commit'])

    def test_other_world_pushed_over_ours_refused_then_rerun_lands(self):
        before_main = self._main_head()
        marker = os.path.join(self.tmp, 'gate_replaced.marker')
        p = subprocess.Popen(['bash', 'tools/land.sh', '--session=Test', '--gate', '--bake'],
                             cwd=self.branch_wt, env=self._env(GATE_SLEEP='4', GATE_MARKER=marker),
                             stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        deadline = time.time() + 20
        while time.time() < deadline and not os.path.exists(marker):
            time.sleep(0.05)
        self.assertTrue(os.path.exists(marker), 'gate never started')
        mine = json.loads((Path(self.branch_wt) / 'data' / 'store.json').read_text())['packs']['world']['commit']
        deadline = time.time() + 20
        while time.time() < deadline and store_check.origin_head(self.store_wt, store_check.WORLD_BRANCH) != mine:
            time.sleep(0.05)
        self.assertEqual(store_check.origin_head(self.store_wt, store_check.WORLD_BRANCH), mine)

        other_store = os.path.join(self.tmp, 'other_world_store')
        self._git(self.tmp, 'clone', '-q', '-b', store_check.WORLD_BRANCH, self.bare_store, other_store)
        self._git(other_store, 'config', 'user.email', 'lachupe@gmail.com')
        self._git(other_store, 'config', 'user.name', 'Other')
        self._git(other_store, 'commit', '-q', '--amend', '--allow-empty', '-m', 'third world')
        self._git(other_store, 'push', '-q', '-f', 'origin', store_check.WORLD_BRANCH)

        out, _ = p.communicate(timeout=60)
        self.assertNotEqual(p.returncode, 0, out)
        self.assertEqual(self._main_head(), before_main)

        r2 = subprocess.run(['bash', 'tools/land.sh', '--session=Test', '--gate', '--bake'],
                            cwd=self.branch_wt, env=self._env(GATE_SLEEP='0'),
                            capture_output=True, text=True, timeout=60)
        self.assertEqual(r2.returncode, 0, r2.stdout + r2.stderr)
        main_head = self._main_head()
        self.assertNotEqual(main_head, before_main)
        self.assertEqual(store_check.origin_head(self.store_wt, store_check.WORLD_BRANCH), mine)


if __name__ == '__main__':
    unittest.main()
