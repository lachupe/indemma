from __future__ import annotations

import os
import shutil

import store_world_files

GUARD = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'store_guard.py')
HOOKS = ('pre-commit', 'pre-push')
MARK = b'indemma store guard'
FORMER = 'https://github.com/lachupe/indemma-store'
ARCHIVE = 'refs/archive/main'


def slug(url):
    found = store_world_files.GITHUB.search(url or '')
    return found[1] if found else None


def origin(sc, repo):
    return sc.git(repo, 'remote', 'get-url', 'origin', check=False).stdout.strip()


def address(record, sc=None, repo=None):
    here = slug(origin(sc, repo)) if repo else None
    return f'https://github.com/{here}' if here else (record or {}).get('store') or 'the store repository'


def within(sc, repo, commit, history):
    return sc.git(repo, 'merge-base', '--is-ancestor', commit, history, check=False).returncode == 0


def unfinished(sc, repo, wanted=None):
    here = slug(origin(sc, repo))
    there = wanted if here == slug(FORMER) else here
    if there in (None, slug(FORMER)) or not within(sc, repo, 'HEAD', ARCHIVE):
        return ''
    return (f'the change over of the store checkout {repo} to {there} was interrupted: '
            f'python3 tools/store_switch.py clone https://github.com/{there}.git finishes it')


def other_store(sc, root, repo):
    here = slug(origin(sc, repo))
    wanted = slug((sc.main_record(root) or sc.load_record(root) or {}).get('store'))
    if not here or not wanted:
        return ''
    half = unfinished(sc, repo, wanted)
    if half or here == wanted:
        return half
    if sc.has_commit(repo, ARCHIVE):
        return (f'the store checkout {repo} has changed over to {here}, and Indemma\'s main still names {wanted}: land the new '
                f'data/store.json (tools/store_switch.py record), then git fetch here')
    return (f'the store checkout {repo} belongs to {here}, and Indemma\'s main names {wanted}: '
            f'python3 tools/store_switch.py clone https://github.com/{wanted}.git')


def refuse_other_store(sc, root, repo):
    why = other_store(sc, root, repo)
    if why:
        raise sc.Stop(f'{why}; nothing was copied, pushed or recorded')


def refuse_unfinished(sc, repo):
    why = unfinished(sc, repo)
    if why:
        raise sc.Stop(why)


def older_history(sc, repo):
    if not repo or sc.has_commit(repo, ARCHIVE) or slug(origin(sc, repo)) in (None, slug(FORMER)):
        return ''
    return (f'; a version from before the store moved is only in the old repository: git -C {repo} fetch {FORMER}.git '
            f'main:{ARCHIVE} (6.4 GB), then pull again')


def guard(sc, repo):
    folder = os.path.join(repo, sc.git(repo, 'rev-parse', '--git-path', 'hooks').stdout.strip())
    os.makedirs(folder, exist_ok=True)
    with open(GUARD, 'rb') as handle:
        text = handle.read()
    left = []
    for name in HOOKS:
        file, old = os.path.join(folder, name), None
        if os.path.exists(file):
            with open(file, 'rb') as handle:
                old = handle.read()
        if old == text:
            continue
        if old is not None and MARK not in old:
            left.append(file)
            continue
        part = f'{file}.{os.getpid()}.part'
        shutil.copyfile(GUARD, part)
        os.chmod(part, 0o755)
        os.replace(part, file)
    return left


def pulled(sc, root, repo):
    said = [f'note: {file} is another hook: the store guard is not installed' for file in guard(sc, repo)]
    why = other_store(sc, root, repo)
    return said + ([f'note: {why}'] if why else [])
