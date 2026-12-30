from __future__ import annotations

import contextlib
import fcntl
import hashlib
import json
import os
import re
import shutil
import subprocess
import time

TAG = 'baked-worlds'
TITLE = 'Baked worlds (a store, never a release)'
BODY = 'One file for each baked world (tools/store.sh world-files). Drafted on purpose; never publish it.'
REFS = 'refs/indemma/worlds/'
KEEP_LAST = 5
KEEP_LOCAL = 3
GITHUB = re.compile(r'github\.com[:/]([^/]+/[^/]+?)(?:\.git)?/?$')


class Unreachable(Exception):
    pass


def file_name(store, commit):
    return f'{store.rsplit("/", 1)[-1]}-{commit[:12]}.bundle'


def sha256(file):
    with open(file, 'rb') as handle:
        return hashlib.file_digest(handle, 'sha256').hexdigest()


class GitHub:
    def __init__(self, slug):
        self.slug, self.release = slug, None

    def gh(self, *args, **how):
        try:
            done = subprocess.run(['gh', 'api', *args], capture_output=True, check=False, **how)
        except OSError as error:
            raise Unreachable(f'gh cannot run: {error}') from error
        if done.returncode != 0:
            raise Unreachable(f'gh api: {done.stderr.decode(errors="replace").strip()[:300]}')
        return done.stdout

    def pages(self, path):
        found = json.loads(self.gh('--paginate', '--slurp', f'repos/{self.slug}/{path}?per_page=100') or b'[]')
        return [row for page in found for row in page]

    def files(self):
        if self.release is None:
            self.release = next((str(r['id']) for r in self.pages('releases') if r['draft'] and r['tag_name'] == TAG), None)
        rows = self.pages(f'releases/{self.release}/assets') if self.release else []
        return {r['name']: {'id': r['id'], 'bytes': r['size'], 'made': r['created_at'], 'whole': r['state'] == 'uploaded',
                            'sha256': (r.get('digest') or '').removeprefix('sha256:')} for r in rows}

    def send(self, file, name):
        if self.release is None:
            made = self.gh('-X', 'POST', f'repos/{self.slug}/releases', '-f', f'tag_name={TAG}', '-f', f'name={TITLE}',
                           '-F', 'draft=true', '-f', f'body={BODY}')
            self.release = str(json.loads(made)['id'])
        self.gh('-X', 'POST', f'https://uploads.github.com/repos/{self.slug}/releases/{self.release}/assets?name={name}',
                '-H', 'Content-Type: application/octet-stream', '--input', file)

    def get(self, name, row, file):
        with open(file, 'wb') as out:
            try:
                done = subprocess.run(['gh', 'api', '-H', 'Accept: application/octet-stream',
                                       f'repos/{self.slug}/releases/assets/{row["id"]}'], stdout=out, stderr=subprocess.PIPE, check=False)
            except OSError as error:
                raise Unreachable(f'gh cannot run: {error}') from error
        if done.returncode != 0:
            raise Unreachable(f'{name}: {done.stderr.decode(errors="replace").strip()[:300]}')

    def drop(self, name, row):
        self.gh('-X', 'DELETE', f'repos/{self.slug}/releases/assets/{row["id"]}')


class Folder:
    def __init__(self, folder):
        self.folder = folder

    def files(self):
        names = sorted(os.listdir(self.folder)) if os.path.isdir(self.folder) else []
        return {n: {'bytes': os.path.getsize(os.path.join(self.folder, n)), 'made': f'{os.path.getmtime(os.path.join(self.folder, n)):020.6f}',
                    'whole': True, 'sha256': ''} for n in names}

    def send(self, file, name):
        os.makedirs(self.folder, exist_ok=True)
        shutil.copyfile(file, os.path.join(self.folder, name))

    def get(self, name, row, file):
        shutil.copyfile(os.path.join(self.folder, name), file)

    def drop(self, name, row):
        os.remove(os.path.join(self.folder, name))


def place(sc, repo):
    url = sc.git(repo, 'remote', 'get-url', 'origin', check=False).stdout.strip()
    slug = GITHUB.search(url)
    if slug:
        return GitHub(slug[1])
    if os.path.isdir(url):
        return Folder(url.rstrip('/') + '.files')
    raise Unreachable(f'the store checkout has no origin that keeps release files ({url or "none"})')


@contextlib.contextmanager
def scratch(sc, repo, name):
    gitdir = sc.git(repo, 'rev-parse', '--absolute-git-dir').stdout.strip()
    file = os.path.join(gitdir, f'{name}.{os.getpid()}.part')
    try:
        yield file
    finally:
        if os.path.exists(file):
            os.remove(file)


def make(sc, repo, commit, file):
    ref = REFS + commit
    held = sc.git(repo, 'rev-parse', '-q', '--verify', ref, check=False).returncode == 0
    sc.git(repo, 'update-ref', ref, commit)
    try:
        sc.git(repo, '-c', 'pack.window=0', 'bundle', 'create', '-q', file, ref)
    finally:
        if not held:
            sc.git(repo, 'update-ref', '-d', ref, check=False)


def send(sc, repo, store, commit, where=None):
    where = where or place(sc, repo)
    name = file_name(store, commit)
    there = where.files().get(name)
    if there and there['whole']:
        return 'there already'
    with scratch(sc, repo, name) as file:
        make(sc, repo, commit, file)
        size, sha = os.path.getsize(file), sha256(file)
        if there:
            where.drop(name, there)
        where.send(file, name)
    now = where.files().get(name)
    if not now or not now['whole'] or now['bytes'] != size or now['sha256'] not in ('', sha):
        raise sc.Stop(f'the release file {name} did not arrive whole ({now["bytes"] if now else 0} of {size} bytes); run '
                      f'tools/store.sh world-files --send again')
    return f'sent, {size / 1e6:.0f} MB'


def trim_local(sc, repo, commit):
    listed = sc.git(repo, 'for-each-ref', '--sort=-committerdate', '--format=%(refname)', REFS).stdout.split()
    others = [ref for ref in listed if ref != REFS + commit]
    for ref in others[KEEP_LOCAL - 1:]:
        sc.git(repo, 'update-ref', '-d', ref, check=False)


def take(sc, repo, store, commit):
    name, ref = file_name(store, commit), REFS + commit
    try:
        where = place(sc, repo)
        row = where.files().get(name)
        if not row or not row['whole']:
            return f'the release files hold no {name} either'
        with scratch(sc, repo, name) as file:
            where.get(name, row, file)
            got = sc.git(repo, 'fetch', '-q', '--no-tags', file, f'+{ref}:{ref}', check=False)
    except (Unreachable, OSError) as error:
        return f'the release file {name} could not be read: {error}'
    if got.returncode != 0:
        return f'the release file {name} is damaged: {got.stderr.strip()[:300]}'
    if sc.git(repo, 'rev-parse', ref).stdout.strip() != commit:
        sc.git(repo, 'update-ref', '-d', ref, check=False)
        return f'the release file {name} holds another commit than {commit[:12]}'
    trim_local(sc, repo, commit)
    return f'{store} taken from its release file {name}'


def recorded(sc, root, revisions):
    asked = ''.join(f'{sha}\n{sha}:data/store.json\n' for sha in revisions)
    out = subprocess.run(['git', '-C', root, 'cat-file', '--batch'], input=asked.encode(), capture_output=True, check=True).stdout
    worlds, at, answers = {}, 0, []
    while at < len(out):
        end = out.index(b'\n', at)
        head = out[at:end].decode().split(' ')
        if head[-1] == 'missing':
            answers.append(None)
            at = end + 1
        else:
            answers.append(out[end + 1:end + 1 + int(head[-1])])
            at = end + 2 + int(head[-1])
    for (sha, why), commit, text in zip(revisions.items(), answers[::2], answers[1::2], strict=True):
        if commit is None:
            raise sc.Stop(f'{why} at {sha[:12]} cannot be read here; run git fetch, then this again')
        if text is None:
            continue
        try:
            world = (json.loads(text).get('packs') or {}).get('world') or {}
        except (ValueError, AttributeError) as error:
            raise sc.Stop(f'{why} at {sha[:12]}: its data/store.json cannot be read ({error})') from error
        if world.get('branch') and world.get('commit'):
            worlds.setdefault(world['commit'], {'store': world['store'], 'why': []})['why'].append(why)
    return worlds


def lasting(ref):
    return ref == 'main' or re.fullmatch(r'v\d.*', ref) is not None


def named(sc, root):
    if sc.git(root, 'fetch', '-q', 'origin', check=False).returncode != 0:
        raise sc.Stop('the game repository could not be fetched; which bakes are in use is not known')
    listed = sc.git(root, 'ls-remote', 'origin', 'refs/heads/*', 'refs/tags/v*', check=False)
    if listed.returncode != 0 or not listed.stdout.strip():
        raise sc.Stop('the game repository\'s branches could not be listed; which bakes are in use is not known')
    rows = [line.split('\t', 1) for line in listed.stdout.splitlines() if line]
    rows += [line.split('\t', 1) for line in
             sc.git(root, 'for-each-ref', '--format=%(objectname)\there: %(refname:short)', 'refs/heads').stdout.splitlines()]
    revisions = {}
    for sha, ref in rows:
        short = ref.removeprefix('refs/heads/').removeprefix('refs/tags/').removesuffix('^{}')
        if sha not in revisions or lasting(short):
            revisions[sha] = short
    return recorded(sc, root, revisions)


def state(sc, root, repo):
    worlds, where = named(sc, root), place(sc, repo)
    files = where.files()
    newest = sorted(files, key=lambda n: files[n]['made'], reverse=True)[:KEEP_LAST]
    why = {name: [f'one of the last {KEEP_LAST}'] for name in newest}
    for commit, world in worlds.items():
        why.setdefault(file_name(world['store'], commit), [])[:0] = sorted(set(world['why']), key=lambda r: (not lasting(r), r))
    return worlds, where, files, why


@contextlib.contextmanager
def only_one(sc, repo):
    gitdir = sc.git(repo, 'rev-parse', '--absolute-git-dir').stdout.strip()
    with open(os.path.join(gitdir, 'indemma-world-files.lock'), 'w', encoding='utf-8') as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            print('world-files: another run is at work; waiting', flush=True)
            fcntl.flock(lock, fcntl.LOCK_EX)
        yield


def send_missing(sc, repo, worlds, where):
    failed = 0
    for commit, world in sorted(worlds.items()):
        refs = sorted({ref for ref in world['why'] if lasting(ref)})
        if not refs:
            continue
        name = file_name(world['store'], commit)
        if not sc.has_commit(repo, commit):
            there = where.files().get(name)
            if not there or not there['whole']:
                print(f'gone     {name} ({", ".join(refs)}): no release file, and this store checkout lacks it')
            continue
        started = time.monotonic()
        try:
            said = send(sc, repo, world['store'], commit, where)
        except (Unreachable, sc.Stop) as error:
            failed += 1
            said = f'NOT sent: {error}'
        print(f'file     {name} ({", ".join(refs)}): {said} ({time.monotonic() - started:.0f} s)', flush=True)
    return 1 if failed else 0


def command(sc, root, repo, do_send=False, prune=False, yes=False):
    try:
        with only_one(sc, repo) if do_send or prune else contextlib.nullcontext():
            worlds, where, files, why = state(sc, root, repo)
            if do_send:
                return send_missing(sc, repo, worlds, where)
            spare = [name for name in files if name not in why]
            if prune:
                for name in spare:
                    if yes:
                        where.drop(name, files[name])
                    print(f'{"removed" if yes else "would remove"}  {name}  {files[name]["bytes"] / 1e6:.0f} MB')
                if not yes:
                    print(f'{len(spare)} files; nothing removed: add --yes to remove them')
                return 0
            for name, row in sorted(files.items(), key=lambda item: item[1]['made']):
                reasons = why.get(name, ['nothing names it'])
                more = f' and {len(reasons) - 3} more' if len(reasons) > 3 else ''
                print(f'{name}  {row["bytes"] / 1e6:.0f} MB{"" if row["whole"] else "  NOT WHOLE"}  {", ".join(reasons[:3])}{more}')
            print(f'{len(files)} files, {sum(r["bytes"] for r in files.values()) / 1e6:.0f} MB, {len(spare)} named by nothing')
            return 0
    except Unreachable as error:
        raise sc.Stop(f'the release files cannot be reached: {error}') from error
