#!/usr/bin/env python3
"""Move the store to a new repository with a fresh history (FIX.2397, FEAT.915; docs/manual/store-and-machine.md).

    python3 tools/store_switch.py build FOLDER        a new history in FOLDER: the newest content and, under it, the pack
                                                      versions named by Indemma's main and by each release that still has
                                                      its baked world; no picture twice, commits of at most 1.5 GB
    python3 tools/store_switch.py push FOLDER URL     send that history to URL's main, one commit at a time (run again after
                                                      a broken connection: it goes on where URL stands)
    python3 tools/store_switch.py files URL           copy the baked worlds' release files from this machine's store
                                                      repository to URL's, each checked by its sha256
    python3 tools/store_switch.py clone URL           turn this machine's store checkout to URL; the old history stays in it
                                                      as refs/archive/main. Refused when the old store took a push after
                                                      the build. Run again after an interruption
    python3 tools/store_switch.py record              write this checkout's data/store.json for the store checkout as it is now

In this order, and no push, package or landing between build and the landed record. push cannot go on after another build, and
build wants a new folder. Nothing here creates, archives or deletes a repository. build, push and files change nothing in the store in use.
"""
import argparse
import json
import os
import shutil
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import store_check as sc  # noqa: E402
import store_clone  # noqa: E402
import store_inside  # noqa: E402
import store_world_files as world_files  # noqa: E402

PART_BYTES = 1_500_000_000
ARCHIVE = store_clone.ARCHIVE
BUILT_FROM = 'Built-from: '
NEWEST = 'refs/heads/main'
SWITCH = 'refs/indemma/switch'
MAIN = f'refs/remotes/origin/{sc.BRANCH}'
OLD_WORLDS = ('refs/remotes/origin/world', 'refs/remotes/origin/world-prev')


def slim(repo, store):
    base = os.path.join(repo, store)
    files = {p: (v['sha256'], v['bytes']) for p, v in sc.store_paths.read_json(base + '.json')['files'].items()}
    inside = store_inside.find(base, files)
    left = 0
    for path in inside:
        file = os.path.join(base, path)
        if os.path.exists(file):
            left += os.path.getsize(file)
            os.remove(file)
    store_inside.write_index(repo, store, inside)
    return len(inside), left


def packs_in(repo):
    folder = os.path.join(repo, sc.PACKS_DIR)
    return sorted(sc.PACKS_DIR + n[:-5] for n in os.listdir(folder) if n.endswith('.json') and not n.endswith(store_inside.SUFFIX))


def put_version(repo, store, commit):
    own = [store, store + '.json', store + store_inside.SUFFIX]
    there = [p for p in own if sc.git(repo, 'cat-file', '-e', f'{commit}:{p}', check=False).returncode == 0]
    sc.git(repo, 'rm', '-r', '-f', '-q', '--ignore-unmatch', '--', *own)
    shutil.rmtree(os.path.join(repo, store), ignore_errors=True)
    sc.git(repo, 'checkout', '-q', commit, '--', *there)


def parts(rows, limit):
    out, size = [[]], 0
    for row in sorted(rows, key=lambda r: (r[0].startswith(sc.PACKS_DIR) and r[0].count('/') == 1, r[0])):
        if out[-1] and size + row[2] > limit:
            out.append([])
            size = 0
        out[-1].append(row)
        size += row[2]
    return out


def chain(repo, tree, parent, title, limit):
    def rows_of(name):
        listed = sc.git(repo, 'ls-tree', '-r', '-l', '-z', name).stdout.split('\0')
        return {(line.split('\t', 1)[1], *line.split()[1:4:1]) for line in listed if line}

    env = {**os.environ, 'GIT_INDEX_FILE': os.path.join(sc.git(repo, 'rev-parse', '--absolute-git-dir').stdout.strip(), 'switch-index')}
    new = rows_of(tree) - (rows_of(parent) if parent else set())
    groups = parts([(path, blob, int(size)) for path, _, blob, size in new], limit)
    for at, group in enumerate(groups[:-1], 1):
        subprocess.run(['git', '-C', repo, 'read-tree', parent or '--empty'], env=env, check=True)
        listing = ''.join(f'100644 {blob}\t{path}\0' for path, blob, _ in group)
        subprocess.run(['git', '-C', repo, 'update-index', '-z', '--add', '--index-info'], input=listing, text=True, env=env, check=True)
        half = subprocess.run(['git', '-C', repo, 'write-tree'], env=env, check=True, capture_output=True, text=True).stdout.strip()
        parent = commit(repo, half, parent, f'{title.splitlines()[0]} (part {at})')
    return commit(repo, tree, parent, title)


def commit(repo, tree, parent, message):
    return sc.git(repo, 'commit-tree', tree, *(['-p', parent] if parent else []), '-m', message).stdout.strip()


def staged_tree(repo):
    sc.git(repo, 'add', '-A')
    return sc.git(repo, 'write-tree').stdout.strip()


def named_versions(root, source):
    files, out = world_files.place(sc, source).files(), []
    for tag in sc.git(root, 'tag', '--list', 'v*', '--sort=creatordate').stdout.split():
        shown = sc.git(root, 'show', f'{tag}:data/store.json', check=False)
        packs = json.loads(shown.stdout).get('packs') or {} if shown.returncode == 0 else {}
        world = packs.get('world') or {}
        if world.get('commit') and files.get(world_files.file_name(world['store'], world['commit']), {}).get('whole'):
            out.append((f'the release {tag}', packs))
    return [*out, ('Indemma\'s main', sc.main_record(root).get('packs') or {})]


def build(root, source, out, limit=PART_BYTES):
    if os.path.exists(out):
        raise sc.Stop(f'{out} is there already; name a new folder')
    sc.git(source, 'fetch', '-q', 'origin', sc.BRANCH)
    tip = sc.git(source, 'rev-parse', MAIN).stdout.strip()
    subprocess.run(['git', 'clone', '-q', '--shared', '--no-checkout', source, out], check=True)
    for key in ('user.name', 'user.email'):
        value = sc.git(source, 'config', key, check=False).stdout.strip()
        if value:
            sc.git(out, 'config', key, value)
    sc.git(out, 'checkout', '-q', '-B', 'work', tip)
    newest = {store: sc.tree_sha(out, store + '.json') for store in packs_in(out)}
    for store in newest:
        count, left = slim(out, store)
        print(f'pack     {store}: {count} pictures inside a .glb, {left / 1e6:.0f} MB of them taken out now')
    top = staged_tree(out)
    parent, seen = None, set(newest.items())
    for who, packs in named_versions(root, source):
        wanted = {(e['store'], e['sha256']) for name, e in packs.items() if name != 'world'} - seen
        for store, sha in sorted(wanted):
            held = sc.history_commit(source, store + '.json', sha)
            if held is None:
                raise sc.Stop(f'{who} names {store} {sha[:12]}, which the store\'s history does not hold')
            put_version(out, store, held)
            slim(out, store)
            print(f'pack     {store}: {who} names an older version, {sha[:12]}; kept below the newest')
        if wanted:
            parent = chain(out, staged_tree(out), parent, f'The pack versions {who} names', limit)
        seen |= wanted
    last = chain(out, top, parent, f'The store\'s newest content\n\n{BUILT_FROM}{tip}', limit)
    sc.git(out, 'checkout', '-q', '--detach')
    sc.git(out, 'read-tree', '--reset', '-u', last)
    sc.git(out, 'update-ref', NEWEST, last)
    count = sc.git(out, 'rev-list', '--count', last).stdout.strip()
    print(f'built    {count} commits, newest {last[:12]}, from the store\'s {tip[:12]}')
    return last


def push(out, url):
    commits = sc.git(out, 'rev-list', '--reverse', NEWEST).stdout.split()
    there = sc.git(out, 'ls-remote', url, NEWEST).stdout.split()
    if there and there[0] not in commits:
        raise sc.Stop(f'{url} has a main of its own at {there[0][:12]}; nothing was sent')
    for at, sha in enumerate(commits, 1):
        if there and at <= commits.index(there[0]) + 1:
            continue
        sc.git(out, 'push', '-q', url, f'{sha}:{NEWEST}')
        print(f'sent     {at} of {len(commits)}: {sha[:12]}', flush=True)
    now = sc.git(out, 'ls-remote', url, NEWEST).stdout.split()
    if not now or now[0] != commits[-1]:
        raise sc.Stop(f'{url} is not at {commits[-1][:12]} after the push')
    print(f'done     {url} holds {commits[-1][:12]}')


def copy_files(repo, url):
    if same_store(store_clone.origin(sc, repo), url):
        raise sc.Stop(f'{repo} belongs to {url} already: copy the files before its clone changes over')
    old, new = world_files.place(sc, repo), world_files.place_at(url)
    there, faults = new.files(), 0
    for name, row in sorted(old.files().items()):
        if not row['whole']:
            print(f'skipped  {name}: not whole in the old repository')
            continue
        if there.get(name, {}).get('whole') and there[name]['bytes'] == row['bytes']:
            print(f'there    {name}')
            continue
        with world_files.scratch(sc, repo, name) as file:
            old.get(name, row, file)
            size, sha = os.path.getsize(file), world_files.sha256(file)
            if size != row['bytes'] or row['sha256'] not in ('', sha):
                raise sc.Stop(f'{name} did not come whole from the old repository ({size} of {row["bytes"]} bytes)')
            if name in there:
                new.drop(name, there[name])
            new.send(file, name)
        now = new.files().get(name) or {}
        good = now.get('whole') and now['bytes'] == size and now['sha256'] in ('', sha)
        faults += not good
        print(f'{"copied  " if good else "NOT WHOLE"} {name}, {size / 1e6:.0f} MB', flush=True)
    if faults:
        raise sc.Stop(f'{faults} files did not arrive whole; run this again')


def same_store(one, other):
    return one == other or (store_clone.slug(one) is not None and store_clone.slug(one) == store_clone.slug(other))


def built_from(repo, new):
    said = sc.git(repo, 'log', '--format=%B', f'--grep=^{BUILT_FROM}', new).stdout.splitlines()
    return next((line.removeprefix(BUILT_FROM) for line in said if line.startswith(BUILT_FROM)), None)


def within(repo, commit, history):
    return store_clone.within(sc, repo, commit, history)


def own_work(repo, same, lines):
    if not (same and within(repo, 'HEAD', ARCHIVE)):
        return f'{repo} holds changes that are not pushed: tools/store.sh push or look at them first'
    loose = [line[3:] for line in lines if line.startswith('??')]
    ways = [f'git -C {repo} reset --hard {ARCHIVE}'] if len(loose) < len(lines) else []
    if loose:
        ways.append(f'move the files git does not know out of it ({", ".join(loose[:3])}{" ..." if len(loose) > 3 else ""})')
    return f'{repo} holds changes, of an interrupted change over or your own (git -C {repo} status): look at them, then {", ".join(ways)}, then this again'


def old_tip(repo, same, new):
    archived = sc.git(repo, 'rev-parse', '-q', '--verify', ARCHIVE, check=False).stdout.strip()
    if same:
        last = archived
    else:
        sc.git(repo, 'fetch', '-q', 'origin', sc.BRANCH)
        last = sc.git(repo, 'rev-parse', MAIN).stdout.strip()
    if not last or (archived and not within(repo, archived, last)):
        raise sc.Stop(f'{ARCHIVE} in {repo} is not the history this change over starts from; look at it first')
    if not within(repo, 'HEAD', last):
        raise sc.Stop(f'{repo} has commits that were never pushed')
    made = built_from(repo, new)
    if made != last:
        raise sc.Stop(f'the new store was built from {(made or "nothing it names")[:12]}, and the old one is at {last[:12]}: what was pushed '
                      f'since would be missing; build again')
    return last


def clone(repo, url):
    was = store_clone.origin(sc, repo)
    same = same_store(was, url)
    sc.git(repo, 'fetch', '-q', url, f'+{NEWEST}:{SWITCH}')
    new = sc.git(repo, 'rev-parse', SWITCH).stdout.strip()
    if same and within(repo, 'HEAD', new):
        finish(repo)
        print(f'{repo} belongs to {url} already')
        return
    changed = sc.git(repo, 'status', '--porcelain').stdout.splitlines()
    if changed:
        raise sc.Stop(own_work(repo, same, changed))
    if sc.git(repo, 'worktree', 'list', '--porcelain').stdout.count('worktree ') != 1:
        raise sc.Stop(f'{repo} has other worktrees; remove them first')
    if sc.git(repo, 'symbolic-ref', '-q', 'HEAD', check=False).stdout.strip() != NEWEST:
        raise sc.Stop(f'{repo} is not on its branch {sc.BRANCH}')
    last = old_tip(repo, same, new)
    sc.git(repo, 'update-ref', ARCHIVE, last)
    sc.git(repo, 'remote', 'set-url', 'origin', url)
    sc.git(repo, 'update-ref', MAIN, new)
    sc.git(repo, 'reset', '-q', '--keep', new)
    finish(repo)
    print(f'{repo} belongs to {url} now, at {new[:12]}; the old history is {ARCHIVE} ({last[:12]})')


def finish(repo):
    for ref in (SWITCH, *OLD_WORLDS):
        sc.git(repo, 'update-ref', '-d', ref, check=False)
    store_clone.guard(sc, repo)


def main(argv=None):
    ap = argparse.ArgumentParser(prog='store_switch.py', description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    does = ap.add_subparsers(dest='command', required=True)
    for name, names in (('build', ['folder']), ('push', ['folder', 'url']), ('files', ['url']), ('clone', ['url']), ('record', [])):
        sub = does.add_parser(name)
        for arg in names:
            sub.add_argument(arg)
    a = ap.parse_args(argv)
    try:
        repo = sc.need_repo()
        if a.command == 'build':
            build(sc.ROOT, repo, os.path.abspath(a.folder))
        elif a.command == 'push':
            push(os.path.abspath(a.folder), a.url)
        elif a.command == 'files':
            copy_files(repo, a.url)
        else:
            with sc.store_lock(f'switch {a.command}'):
                clone(repo, a.url) if a.command == 'clone' else sc.write_record(sc.ROOT, repo, {})
    except (sc.Stop, world_files.Unreachable) as stop:
        print(f'store_switch.py {a.command}: {stop}', file=sys.stderr)
        return 1
    except subprocess.CalledProcessError as error:
        print(f'store_switch.py {a.command}: {" ".join(map(str, error.cmd[:6]))}: {error.stderr}', file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
