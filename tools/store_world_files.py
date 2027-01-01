from __future__ import annotations

import contextlib
import fcntl
import glob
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
UNSENT = 'refs/indemma/unsent-worlds/'
STAGED = 'refs/indemma/staged-world/'
KEEP_LAST = 5
KEEP_LOCAL = 3
SENT_DAYS = 14
ASK_SECONDS = 120
MOVE_SECONDS = 2400
TAKE_SECONDS = 300
SEND_AT_ONCE = 2
FAIL_AT_ONCE = 3
STALE_PART = 86400
DONE = 'world-files: done'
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

    def gh(self, *args, seconds=ASK_SECONDS):
        try:
            done = subprocess.run(['gh', 'api', *args], capture_output=True, check=False, timeout=seconds)
        except OSError as error:
            raise Unreachable(f'gh cannot run: {error}') from error
        except subprocess.TimeoutExpired as error:
            raise Unreachable(f'gh gave no end within {seconds} s') from error
        if done.returncode != 0:
            raise Unreachable(f'gh api: {done.stderr.decode(errors="replace").strip()[:300]}')
        return done.stdout

    def pages(self, path):
        found = json.loads(self.gh('--paginate', '--slurp', f'repos/{self.slug}/{path}?per_page=100') or b'[]')
        return [row for page in found for row in page]

    def files(self):
        if self.release is None:
            drafts = sorted(r['id'] for r in self.pages('releases') if r['draft'] and r['tag_name'] == TAG)
            if len(drafts) > 1:
                raise Unreachable(f'{len(drafts)} draft releases are named {TAG}; keep one by hand')
            self.release = str(drafts[0]) if drafts else None
        rows = self.pages(f'releases/{self.release}/assets') if self.release else []
        return {r['name']: {'id': r['id'], 'bytes': r['size'], 'made': r['created_at'], 'whole': r['state'] == 'uploaded',
                            'sha256': (r.get('digest') or '').removeprefix('sha256:')} for r in rows}

    def send(self, file, name):
        if self.release is None:
            made = self.gh('-X', 'POST', f'repos/{self.slug}/releases', '-f', f'tag_name={TAG}', '-f', f'name={TITLE}',
                           '-F', 'draft=true', '-f', f'body={BODY}')
            self.release = str(json.loads(made)['id'])
        self.gh('-X', 'POST', f'https://uploads.github.com/repos/{self.slug}/releases/{self.release}/assets?name={name}',
                '-H', 'Content-Type: application/octet-stream', '--input', file, seconds=MOVE_SECONDS)

    def get(self, name, row, file):
        with open(file, 'wb') as out:
            try:
                done = subprocess.run(['gh', 'api', '-H', 'Accept: application/octet-stream',
                                       f'repos/{self.slug}/releases/assets/{row["id"]}'], stdout=out, stderr=subprocess.PIPE,
                                      check=False, timeout=TAKE_SECONDS)
            except OSError as error:
                raise Unreachable(f'gh cannot run: {error}') from error
            except subprocess.TimeoutExpired as error:
                raise Unreachable(f'{name}: the download gave no end within {TAKE_SECONDS} s') from error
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
    return place_at(sc.git(repo, 'remote', 'get-url', 'origin', check=False).stdout.strip())


def place_at(url):
    slug = GITHUB.search(url)
    if slug:
        return GitHub(slug[1])
    if os.path.isdir(url):
        return Folder(url.rstrip('/') + '.files')
    raise Unreachable(f'the store checkout has no origin that keeps release files ({url or "none"})')


@contextlib.contextmanager
def scratch(sc, repo, name):
    gitdir = sc.git(repo, 'rev-parse', '--absolute-git-dir').stdout.strip()
    for old in glob.glob(os.path.join(glob.escape(gitdir), 'world-*.bundle.*.part')):
        with contextlib.suppress(OSError):
            if time.time() - os.path.getmtime(old) > STALE_PART:
                os.remove(old)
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
        if now:
            where.drop(name, now)
        raise sc.Stop(f'the release file {name} did not arrive whole ({now["bytes"] if now else 0} of {size} bytes); run '
                      f'tools/store.sh world-files --send again')
    return f'sent, {size / 1e6:.0f} MB'


def there(sc, repo, world):
    row = place(sc, repo).files().get(file_name(world['store'], world['commit']))
    return bool(row and row['whole'])


def keep(sc, repo, commit, main=None):
    sc.git(repo, 'update-ref', REFS + commit, commit)
    sc.git(repo, 'update-ref', '-d', STAGED + commit, check=False)
    sc.git(repo, 'update-ref', '-d', UNSENT + commit, check=False)
    trim_local(sc, repo, commit, main)


def trim_local(sc, repo, commit, main=None):
    listed = sc.git(repo, 'for-each-ref', '--sort=-committerdate', '--format=%(refname)', REFS).stdout.split()
    others = [ref for ref in listed if ref not in (REFS + commit, REFS + (main or ''))]
    for ref in others[KEEP_LOCAL - 1:]:
        sc.git(repo, 'update-ref', '-d', ref, check=False)


def take(sc, repo, store, commit, main=None):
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
    trim_local(sc, repo, commit, main)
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
        if world.get('commit') and world.get('store'):
            worlds.setdefault(world['commit'], {'store': world['store'], 'why': []})['why'].append(why)
    return worlds


def lasting(ref):
    return ref == 'main' or ref.startswith('release ')


def label(ref):
    if ref.startswith('refs/tags/'):
        return 'release ' + ref.removeprefix('refs/tags/').removesuffix('^{}')
    return ref.removeprefix('refs/heads/')


def listed(sc, root, *patterns):
    if sc.git(root, 'fetch', '-q', 'origin', check=False).returncode != 0:
        raise sc.Stop('the game repository could not be fetched; which bakes are in use is not known')
    said = sc.git(root, 'ls-remote', 'origin', *patterns, check=False)
    if said.returncode != 0 or not said.stdout.strip():
        raise sc.Stop('the game repository\'s branches could not be listed; which bakes are in use is not known')
    return [(sha, label(ref)) for sha, ref in (line.split('\t', 1) for line in said.stdout.splitlines() if line)]


def by_revision(rows):
    revisions = {}
    for sha, ref in rows:
        if sha not in revisions or ref == 'main' or (lasting(ref) and not lasting(revisions[sha])):
            revisions[sha] = ref
    return revisions


def named(sc, root):
    rows = listed(sc, root, 'refs/heads/*', 'refs/tags/v*')
    here = sc.git(root, 'for-each-ref', '--format=%(objectname)\there: %(refname:short)', 'refs/heads').stdout
    return recorded(sc, root, by_revision(rows + [tuple(line.split('\t', 1)) for line in here.splitlines()]))


def to_send(sc, root):
    rows = listed(sc, root, 'refs/heads/main', 'refs/tags/v*')
    tip = next((sha for sha, ref in rows if ref == 'main'), None)
    if tip is None:
        raise sc.Stop('the game repository has no main; which bakes landed is not known')
    recent = sc.git(root, 'log', '--full-history', '-m', f'--since={SENT_DAYS} days ago', '--format=%H', tip, '--', 'data/store.json')
    return recorded(sc, root, by_revision(rows + [(sha, 'landed') for sha in recent.stdout.split()]))


def state(sc, root, repo):
    worlds, where = named(sc, root), place(sc, repo)
    files = where.files()
    newest = sorted(files, key=lambda n: files[n]['made'], reverse=True)[:KEEP_LAST]
    why = {name: [f'one of the last {KEEP_LAST}'] for name in newest}
    for commit, world in worlds.items():
        why.setdefault(file_name(world['store'], commit), [])[:0] = sorted(set(world['why']), key=lambda r: (not lasting(r), r))
    return where, files, why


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


def hold(sc, repo, commits):
    for commit in commits:
        sc.git(repo, 'update-ref', UNSENT + commit, commit)


def send_missing(sc, repo, worlds, where):
    for commit in sc.git(repo, 'for-each-ref', '--format=%(objectname)', UNSENT).stdout.split():
        store = None if commit in worlds else sc.world_store(repo, commit)
        if store:
            worlds = {**worlds, commit: {'store': store, 'why': ['held here']}}
    here = [commit for commit in worlds if sc.has_commit(repo, commit)]
    hold(sc, repo, here)
    files, faults, waiting = where.files(), [], []
    for commit, world in worlds.items():
        name, refs = file_name(world['store'], commit), sorted(set(world['why']), key=lambda r: (r != 'main', not lasting(r), r))
        if files.get(name, {}).get('whole'):
            sc.git(repo, 'update-ref', '-d', UNSENT + commit, check=False)
            continue
        if commit in here:
            waiting.append((refs, name, commit, world['store']))
        elif refs[0] == 'main':
            faults.append(name)
            print(f'NOT sent {name} (main): this store checkout lacks it, and it has no release file')
        elif lasting(refs[0]):
            print(f'gone     {name} ({", ".join(refs)}): this store checkout lacks it, and it has no release file')
    waiting.sort(key=lambda row: (row[0][0] != 'main', lasting(row[0][0]), row))
    sent = failed = 0
    for refs, name, commit, store in waiting:
        if sent == SEND_AT_ONCE or failed == FAIL_AT_ONCE:
            print(f'later    {name} ({", ".join(refs)}): held here, a next run sends it')
            continue
        started = time.monotonic()
        try:
            said = f'file     {name} ({", ".join(refs)}): {send(sc, repo, store, commit, where)}'
            sc.git(repo, 'update-ref', '-d', UNSENT + commit, check=False)
            sent += 1
        except (Unreachable, sc.Stop, OSError, subprocess.SubprocessError) as error:
            faults.append(name)
            failed += 1
            said = f'NOT sent {name} ({", ".join(refs)}): {error}'
        print(f'{said} ({time.monotonic() - started:.0f} s)', flush=True)
    print(f'world-files: {len(faults)} bakes not sent' if faults else DONE)
    return 1 if faults else 0


def command(sc, root, repo, do_send=False, prune=False, yes=False):
    try:
        with only_one(sc, repo) if do_send or prune else contextlib.nullcontext():
            if do_send:
                now = sc.main_world(repo, root)
                if now:
                    sc.git(repo, 'update-ref', UNSENT + now, now)
                return send_missing(sc, repo, to_send(sc, root), place(sc, repo))
            where, files, why = state(sc, root, repo)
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
    except (Unreachable, OSError, subprocess.SubprocessError) as error:
        raise sc.Stop(f'the bakes\' release files: {error}') from error
