from __future__ import annotations

import hashlib
import json
import os
import subprocess
import time

import store_world_files

STAGED_PREFIX = store_world_files.STAGED
HELD = 'refs/indemma/'
STAGED_MAX_AGE = 2 * 86400


def staged_ref(commit):
    return STAGED_PREFIX + commit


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


def expire_staged_refs(sc, repo, max_age=STAGED_MAX_AGE, now=None):
    cutoff = (time.time() if now is None else now) - max_age
    r = sc.git(repo, 'for-each-ref', '--format=%(refname) %(objectname) %(committerdate:unix)', STAGED_PREFIX, check=False)
    if r.returncode != 0:
        return 0
    dropped = 0
    for line in r.stdout.splitlines():
        parts = line.split()
        if len(parts) != 3:
            continue
        ref, _, ts = parts
        try:
            age_ts = int(ts)
        except ValueError:
            continue
        if age_ts < cutoff:
            sc.git(repo, 'update-ref', '-d', ref, check=False)
            dropped += 1
    return dropped


def world_commit(sc, repo, root, pk, message):
    recorded = ((sc.load_record(root) or {}).get('packs') or {}).get('world') or {}
    held = sc.git(repo, 'for-each-ref', '--format=%(objectname)', HELD).stdout.split()
    for commit in [recorded.get('commit'), *held]:
        text = sc.git_bytes(repo, commit, pk.store + '.json')
        if text is not None and hashlib.sha256(text).hexdigest() == pk.sha256:
            break
    else:
        commit = build_world_commit(sc, repo, root, pk, message)
    sc.git(repo, 'update-ref', staged_ref(commit), commit)
    return commit


def stage_world(sc, repo, root, pk, message):
    expire_staged_refs(sc, repo)
    return world_commit(sc, repo, root, pk, message)


def _prune_store(sc, repo):
    sc.git(repo, 'reflog', 'expire', '--expire-unreachable=now', '--all', check=False)
    sc.git(repo, 'prune', '--expire=1.hour.ago', check=False)


def committed_record(sc, root):
    r = sc.git(root, 'rev-parse', '--is-inside-work-tree', check=False)
    if r.returncode == 0 and r.stdout.strip() == 'true':
        shown = sc.git(root, 'show', f'HEAD:{sc.RECORD}', check=False)
        if shown.returncode == 0:
            return json.loads(shown.stdout)
        return None
    return sc.load_record(root)


def _main_on_origin(sc, repo, want_main, remote_main):
    if not want_main or want_main == 'HEAD':
        return True
    if remote_main == want_main:
        return True
    if not remote_main:
        return False
    if sc.git(repo, 'fetch', '-q', 'origin', sc.BRANCH, check=False).returncode != 0:
        return False
    return sc.git(repo, 'merge-base', '--is-ancestor', want_main, f'refs/remotes/origin/{sc.BRANCH}', check=False).returncode == 0


def verify_record(sc, root=None, repo=None, quiet=False):
    root = sc.ROOT if root is None else root
    record = committed_record(sc, root)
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
    if world.get('commit'):
        try:
            if not store_world_files.there(sc, repo, world):
                missing.append(f'the baked world {world["commit"][:12]} has no release file '
                               f'{store_world_files.file_name(world["store"], world["commit"])}')
        except store_world_files.Unreachable as error:
            missing.append(f'the release file of the baked world {world["commit"][:12]} could not be asked for: {error}')
    if missing:
        if not quiet:
            for line in missing:
                print(f'verify-record: {line}')
        return 1
    return 0


def send_alone(sc, repo, store, commit):
    with store_world_files.only_one(sc, repo):
        return store_world_files.send(sc, repo, store, commit)


def upload_world(sc, root=None):
    root = sc.ROOT if root is None else root
    repo = sc.store_paths.store_repo()
    record = committed_record(sc, root)
    if not record:
        raise sc.Stop(f'no {sc.RECORD} to upload from')
    world = (record.get('packs') or {}).get('world') or {}
    want_world = world.get('commit') or ''
    if not want_world:
        return 0
    try:
        there = store_world_files.there(sc, repo, world)
        if not there and not sc.has_commit(repo, want_world):
            raise sc.Stop(
                f'staged world commit {want_world[:12]} is missing from {repo}; '
                'run tools/store.sh push --only=world --take-mine, commit data/store.json, then run land.sh again'
            )
        said = f'already on origin: world {want_world[:12]}' if there else send_alone(sc, repo, world['store'], want_world)
    except (store_world_files.Unreachable, subprocess.CalledProcessError) as error:
        raise sc.Stop(f'the baked world {want_world[:12]} was not sent: {error}') from error
    print(f'world    {store_world_files.file_name(world["store"], want_world)}: {said}')
    if sc.has_commit(repo, want_world):
        store_world_files.keep(sc, repo, want_world, sc.main_world(repo, root))
    _prune_store(sc, repo)
    return 0
