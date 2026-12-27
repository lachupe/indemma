from __future__ import annotations

import json
import os
import socket
import subprocess

STAGED_REF = 'refs/indemma/staged-world'
STAGED_FILE = 'staged-upload.json'


def _git_dir(sc, repo):
    return sc.git(repo, 'rev-parse', '--absolute-git-dir').stdout.strip()


def build_world_commit(sc, repo, root, pk, message):
    gitdir = _git_dir(sc, repo)
    index = os.path.join(gitdir, 'world-index')
    if os.path.exists(index):
        os.remove(index)
    env = {**os.environ, 'GIT_INDEX_FILE': index}
    manifest_file = os.path.join(gitdir, 'world-manifest.json')
    with open(manifest_file, 'w') as f:
        f.write(pk.text)
    entries = [(sc.git(repo, 'hash-object', '-w', manifest_file).stdout.strip(), pk.store + '.json')]
    entries += [(sc.git(repo, 'hash-object', '-w', os.path.join(root, pk.folder, p)).stdout.strip(), f'{pk.store}/{p}')
                for p in sorted(pk.files)]
    os.remove(manifest_file)
    listing = ''.join(f'100644 {blob}\t{path}\n' for blob, path in entries)
    subprocess.run(['git', '-C', repo, 'update-index', '--add', '--index-info'], input=listing, text=True, env=env,
                   check=True, capture_output=True)
    tree = subprocess.run(['git', '-C', repo, 'write-tree'], env=env, capture_output=True, text=True, check=True).stdout.strip()
    os.remove(index)
    return sc.git(repo, 'commit-tree', tree, '-m', message).stdout.strip()


def stage_world(sc, repo, root, pk, message):
    commit = build_world_commit(sc, repo, root, pk, message)
    sc.git(repo, 'update-ref', STAGED_REF, commit)
    replaced = sc.main_world(repo, root) or sc.kept_world(repo, root) or sc.world_head(repo)
    return commit, replaced


def save_staged(sc, repo, world_commit, replaced, main_commit):
    path = os.path.join(_git_dir(sc, repo), STAGED_FILE)
    with open(path, 'w', encoding='utf-8') as f:
        json.dump({'world': world_commit, 'replaced': replaced, 'main': main_commit}, f, indent=1)


def _load_staged(sc, repo):
    path = os.path.join(_git_dir(sc, repo), STAGED_FILE)
    if not os.path.isfile(path):
        return {}
    try:
        with open(path, encoding='utf-8') as f:
            return json.load(f)
    except (OSError, ValueError):
        return {}


def _clear_staged(sc, repo):
    sc.git(repo, 'update-ref', '-d', STAGED_REF, check=False)
    path = os.path.join(_git_dir(sc, repo), STAGED_FILE)
    if os.path.exists(path):
        os.remove(path)


def _prune_store(sc, repo):
    sc.git(repo, 'reflog', 'expire', '--expire-unreachable=now', '--all', check=False)
    sc.git(repo, 'prune', '--expire=1.hour.ago', check=False)


def _main_on_origin(sc, repo, want_main, remote_main):
    if not want_main:
        return True
    if remote_main == want_main:
        return True
    if not remote_main:
        return False
    if sc.git(repo, 'fetch', '-q', 'origin', sc.BRANCH, check=False).returncode != 0:
        return False
    return sc.git(repo, 'merge-base', '--is-ancestor', want_main, f'refs/remotes/origin/{sc.BRANCH}', check=False).returncode == 0


def verify_record(sc, root=None, repo=None, strict_world=False, quiet=False):
    root = sc.ROOT if root is None else root
    record = sc.load_record(root)
    if not record:
        return 0
    if repo is None:
        if not sc.store_paths.has_store_repo():
            return 0
        repo = sc.store_paths.store_repo()
    if not os.path.isdir(os.path.join(repo, '.git')):
        return 0
    missing = []
    want_main = record.get('commit') or ''
    if want_main and want_main != 'HEAD':
        at_main = sc.origin_head(repo, sc.BRANCH)
        if not _main_on_origin(sc, repo, want_main, at_main):
            missing.append(f'branch {sc.BRANCH} on origin is at {(at_main or "nothing")[:12]}, lacking recorded commit {want_main[:12]}')
    world = (record.get('packs') or {}).get('world') or {}
    want_world = world.get('commit') or ''
    if want_world and world.get('branch') == sc.WORLD_BRANCH:
        at_world = sc.origin_head(repo, sc.WORLD_BRANCH)
        at_prev = None if strict_world else sc.origin_head(repo, sc.WORLD_PREV_BRANCH)
        ok_world = (at_world == want_world) if strict_world else (want_world in (at_world, at_prev))
        if not ok_world:
            missing.append(f'branch {sc.WORLD_BRANCH} on origin is at {(at_world or "nothing")[:12]}, not recorded world {want_world[:12]}')
    if missing:
        if not quiet:
            for line in missing:
                print(f'verify-record: {line}')
        return 1
    return 0


def upload_world(sc, root=None):
    root = sc.ROOT if root is None else root
    repo = sc.store_paths.store_repo()
    record = sc.load_record(root)
    if not record:
        raise sc.Stop(f'no {sc.RECORD} to upload from')
    staged = _load_staged(sc, repo)
    world = (record.get('packs') or {}).get('world') or {}
    want_world = world.get('commit') or ''
    want_main = record.get('commit') or ''
    if want_main == 'HEAD':
        want_main = ''
    remote_world = sc.origin_head(repo, sc.WORLD_BRANCH) if want_world else None
    remote_main = sc.origin_head(repo, sc.BRANCH) if want_main else None
    need_world = bool(want_world and remote_world != want_world)
    need_main = bool(want_main and not _main_on_origin(sc, repo, want_main, remote_main))
    if not need_world and not need_main:
        _clear_staged(sc, repo)
        print(f'already on origin: world {want_world[:12]}, {sc.BRANCH} {want_main[:12]}')
        return 0
    if need_world:
        commit = want_world
        if not sc.has_commit(repo, commit):
            pk = sc.Pack(root, 'world', sc.Sums(root), repo)
            if pk.sha256 != world.get('sha256'):
                raise sc.Stop(f'world commit {commit[:12]} is missing locally and data/world sha256 differs from {sc.RECORD}')
            msg = f'world: {pk.store_name} from {socket.gethostname()} ({len(pk.files)} files, {sum(b for _, b in pk.files.values()) / 1e6:.1f} MB)'
            rebuilt = build_world_commit(sc, repo, root, pk, msg)
            if rebuilt != commit:
                sc.git(repo, 'update-ref', STAGED_REF, rebuilt)
                commit = rebuilt
                world['commit'] = commit
                sc.store_paths.write_json(os.path.join(root, sc.RECORD), record)
        replaced = staged.get('replaced') if staged.get('world') == want_world else None
        if not replaced or not sc.has_commit(repo, replaced):
            replaced = sc.main_world(repo, root) or sc.kept_world(repo, root) or sc.world_head(repo)
        refs = [f'+{commit}:refs/heads/{sc.WORLD_BRANCH}']
        if replaced and replaced != commit:
            refs.append(f'+{replaced}:refs/heads/{sc.WORLD_PREV_BRANCH}')
        r = sc.git(repo, 'push', '-q', '--atomic', 'origin', *refs, check=False)
        if r.returncode != 0:
            raise sc.Stop(f'git push of the world branch failed:\n{(r.stdout + r.stderr).strip()}')
        sc.git(repo, 'update-ref', sc.WORLD_REF, commit)
        if replaced and replaced != commit:
            sc.git(repo, 'update-ref', sc.WORLD_PREV_REF, replaced)
            print(f'world    the release it replaces, {sc.world_store(repo, replaced)} at {replaced[:12]}, kept on {sc.WORLD_PREV_BRANCH}')
        print(f'world    {world.get("store", "world")} -> branch {sc.WORLD_BRANCH} at {commit[:12]}')
    if need_main:
        head = sc.git(repo, 'rev-parse', '-q', '--verify', 'HEAD', check=False).stdout.strip()
        if head == want_main:
            sc.send(repo)
        else:
            r = sc.git(repo, 'push', '-q', 'origin', f'{want_main}:refs/heads/{sc.BRANCH}', check=False)
            if r.returncode != 0:
                raise sc.Stop(f'git push of store {sc.BRANCH} failed:\n{(r.stdout + r.stderr).strip()}')
            print(f'pushed   {want_main[:12]} to indemma-store')
    if verify_record(sc, root=root, repo=repo, strict_world=bool(want_world)) != 0:
        raise sc.Stop('upload finished but origin verification failed')
    _clear_staged(sc, repo)
    _prune_store(sc, repo)
    return 0
