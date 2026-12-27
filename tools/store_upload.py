from __future__ import annotations

import json
import os
import subprocess
import time

STAGED_PREFIX = 'refs/indemma/staged-world/'
STAGED_MAX_AGE = 2 * 86400


def staged_ref(commit):
    return STAGED_PREFIX + commit


def _git_dir(sc, repo):
    return sc.git(repo, 'rev-parse', '--absolute-git-dir').stdout.strip()


def _staged_file(sc, repo, commit):
    return os.path.join(_git_dir(sc, repo), f'staged-upload-{commit}.json')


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
        ref, commit, ts = parts
        try:
            age_ts = int(ts)
        except ValueError:
            continue
        if age_ts < cutoff:
            sc.git(repo, 'update-ref', '-d', ref, check=False)
            meta = _staged_file(sc, repo, commit)
            if os.path.exists(meta):
                os.remove(meta)
            dropped += 1
    return dropped


def stage_world(sc, repo, root, pk, message):
    expire_staged_refs(sc, repo)
    commit = build_world_commit(sc, repo, root, pk, message)
    sc.git(repo, 'update-ref', staged_ref(commit), commit)
    replaced = sc.main_world(repo, root) or sc.kept_world(repo, root) or sc.world_head(repo)
    return commit, replaced


def save_staged(sc, repo, world_commit, replaced):
    path = _staged_file(sc, repo, world_commit)
    with open(path, 'w', encoding='utf-8') as f:
        json.dump({'world': world_commit, 'replaced': replaced}, f, indent=1)


def _load_staged(sc, repo, world_commit):
    path = _staged_file(sc, repo, world_commit)
    if not os.path.isfile(path):
        return {}
    try:
        with open(path, encoding='utf-8') as f:
            return json.load(f)
    except (OSError, ValueError):
        return {}


def _clear_staged(sc, repo, world_commit):
    if world_commit:
        sc.git(repo, 'update-ref', '-d', staged_ref(world_commit), check=False)
        path = _staged_file(sc, repo, world_commit)
        if os.path.exists(path):
            os.remove(path)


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


def verify_record(sc, root=None, repo=None, strict_world=False, quiet=False):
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
    record = committed_record(sc, root)
    if not record:
        raise sc.Stop(f'no {sc.RECORD} to upload from')
    world = (record.get('packs') or {}).get('world') or {}
    want_world = world.get('commit') or ''
    if not want_world:
        return 0
    remote_world = sc.origin_head(repo, sc.WORLD_BRANCH)
    if remote_world == want_world:
        _clear_staged(sc, repo, want_world)
        print(f'already on origin: world {want_world[:12]}')
        return 0
    if not sc.has_commit(repo, want_world):
        raise sc.Stop(
            f'staged world commit {want_world[:12]} is missing from {repo}; '
            'run tools/store.sh push --only=world --take-mine, commit data/store.json, then run land.sh again'
        )
    sc.git(root, 'fetch', '-q', 'origin', 'main', check=False)
    staged = _load_staged(sc, repo, want_world)
    saved = staged.get('replaced') if staged.get('world') == want_world else None
    replaced = sc.main_world(repo, root)
    if not replaced and saved and sc.has_commit(repo, saved):
        replaced = saved
    if not replaced:
        replaced = sc.kept_world(repo, root) or sc.world_head(repo)
    refs = [f'+{want_world}:refs/heads/{sc.WORLD_BRANCH}']
    if replaced and replaced != want_world:
        refs.append(f'+{replaced}:refs/heads/{sc.WORLD_PREV_BRANCH}')
    r = sc.git(repo, 'push', '-q', '--atomic', 'origin', *refs, check=False)
    if r.returncode != 0:
        raise sc.Stop(f'git push of the world branch failed:\n{(r.stdout + r.stderr).strip()}')
    sc.git(repo, 'update-ref', sc.WORLD_REF, want_world)
    if replaced and replaced != want_world:
        sc.git(repo, 'update-ref', sc.WORLD_PREV_REF, replaced)
        print(f'world    the release it replaces, {sc.world_store(repo, replaced)} at {replaced[:12]}, kept on {sc.WORLD_PREV_BRANCH}')
    print(f'world    {world.get("store", "world")} -> branch {sc.WORLD_BRANCH} at {want_world[:12]}')
    if verify_record(sc, root=root, repo=repo, strict_world=True) != 0:
        raise sc.Stop('upload finished but origin verification failed')
    _clear_staged(sc, repo, want_world)
    _prune_store(sc, repo)
    return 0
