#!/usr/bin/env python3
"""The records branch (FEAT.648, ADR 0400): tickets, ADRs, plans and decisions live on the branch `ledger`, apart from main.

    python3 tools/records.py ensure                    # this checkout's records copy (.records) and its links
    python3 tools/records.py sync                      # fetch the records branch and bring the copy along
    python3 tools/records.py status                    # what this copy holds that is not on the records branch yet
    python3 tools/records.py commit -m MESSAGE PATH... # publish hand edits of records (paths as in the checkout)
    python3 tools/records.py seed --from=REF           # make the records branch from REF's records, or catch it up

Each checkout holds a private copy of the records branch in `.records` (a detached worktree of the same repository) and
links the record paths (RECORD_PATHS, TODO.md) to it, so readers keep their paths. A write is a commit on top of
origin/ledger and a push, at once: no gate, no landing queue, never the landing lock. A push that loses the race
fetches and builds the commit again on the new tip; a record changed on both sides merges line by line (git merge-file),
then by ticket blocks (merge_record); only a conflict that rule cannot settle is refused, never lost.
"""
from __future__ import annotations

import argparse
import contextlib
import fcntl
import hashlib
import os
import re
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REMOTE = "origin"
BRANCH = "ledger"
REF = f"{REMOTE}/{BRANCH}"
RECORD_PATHS = ("docs/tasks", "docs/adr", "docs/plan", "docs/decisions")
VIEWS = ("TODO.md", "docs/tasks/pipeline.md")
LINKS = (*RECORD_PATHS, "TODO.md")
COPY = ".records"
LOCK = ".records.lock"
STAMP = ".records.fetched"
NESTED = "INDEMMA_RECORDS_WRITE"
IGNORED = "TODO.md\ndocs/tasks/pipeline.md\ndocs/tasks/backlog/*/README.md\n"
ATTEMPTS = 20
SEEDED = "Seeded-from"
ADR_INDEX = "docs/adr/INDEX.md"


class RecordsError(RuntimeError):
    pass


class Conflict(RecordsError):
    pass


def git(cwd: Path, *args: str, env: dict | None = None, data: bytes | None = None,
        check: bool = True) -> subprocess.CompletedProcess:
    done = subprocess.run(["git", *args], cwd=cwd, capture_output=True, input=data, timeout=300,
                          env={**os.environ, **(env or {})})
    if check and done.returncode != 0:
        raise RecordsError(f"git {' '.join(args)}: {done.stderr.decode(errors='replace').strip()}")
    return done


def out(cwd: Path, *args: str, **kw) -> str:
    return git(cwd, *args, **kw).stdout.decode().strip()


def copy_of(root: Path = ROOT) -> Path:
    return Path(root) / COPY


def has_ref(cwd: Path, ref: str) -> bool:
    return git(cwd, "rev-parse", "--verify", "-q", f"{ref}^{{commit}}", check=False).returncode == 0


def fetch(cwd: Path) -> bool:
    return git(cwd, "fetch", "-q", REMOTE, f"+refs/heads/{BRANCH}:refs/remotes/{REF}", check=False).returncode == 0


def link_target(root: Path, name: str) -> str:
    return os.path.relpath(copy_of(root) / name, (Path(root) / name).parent)


def tracked(root: Path, name: str) -> bool:
    return bool(out(root, "ls-files", "--", name, check=False))


def ensure(root: Path = ROOT) -> Path:
    """The records copy of the checkout at `root`, made on first use, with the record paths linked to it."""
    root = Path(root)
    copy = copy_of(root)
    if not (copy / ".git").exists():
        if not has_ref(root, REF) and not fetch(root):
            raise RecordsError(f"no {REF}: the records branch is not on {REMOTE} (tools/records.py seed makes it)")
        git(root, "worktree", "prune")
        git(root, "worktree", "add", "-q", "--detach", str(copy), REF)
        made = True
    else:
        made = False
    for name in RECORD_PATHS:
        (copy / name).mkdir(parents=True, exist_ok=True)
    for name in LINKS:
        path = root / name
        target = link_target(root, name)
        if path.is_symlink():
            if os.readlink(path) == target:
                continue
            path.unlink()
        elif path.exists():
            if tracked(root, name):
                continue
            path.rename(path.with_name(path.name + ".pre-records"))
        path.parent.mkdir(parents=True, exist_ok=True)
        path.symlink_to(target)
    if made:
        views(root)
    return copy


@contextlib.contextmanager
def locked(root: Path):
    with open(Path(root) / LOCK, "w") as handle:
        fcntl.flock(handle, fcntl.LOCK_EX)
        yield


def views(root: Path) -> None:
    """Write the generated views (the VIEWS and the category READMEs) into the copy; they are never committed."""
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    import task_index  # noqa: PLC0415
    try:
        task_index.write_indexes(task_index.load(Path(root)), Path(root))
    except (ValueError, OSError) as error:
        print(f"records: views not rebuilt ({error})", file=sys.stderr)


def fast_forward(root: Path) -> None:
    copy = copy_of(root)
    before = out(copy, "rev-parse", "HEAD")
    done = git(copy, "merge", "-q", "--ff-only", "--autostash", REF, check=False)
    if done.returncode != 0:
        raise RecordsError(f"the records copy {copy} could not follow {REF}: {done.stderr.decode(errors='replace').strip()}")
    if out(copy, "rev-parse", "HEAD") != before:
        views(root)


def sync(root: Path = ROOT, max_age: float = 0.0) -> Path:
    """Fetch the records branch (at most every `max_age` seconds) and bring the copy along."""
    root = Path(root)
    copy = ensure(root)
    stamp = root / STAMP
    if max_age and stamp.exists() and time.time() - stamp.stat().st_mtime < max_age:
        return copy
    with locked(root):
        fetch(root)
        fast_forward(root)
        stamp.touch()
    return copy


READ_AGE = 60


def fresh(root: Path = ROOT) -> None:
    """A reader's sync: at most every READ_AGE seconds; offline or refused, the copy as it is, said once."""
    try:
        sync(root, max_age=READ_AGE)
    except RecordsError as error:
        print(f"records: reading the copy as it is ({error})", file=sys.stderr)


def dirty(copy: Path) -> dict[str, str | None]:
    """path -> content hash (None when deleted) of every file the copy changed against its HEAD, untracked ones included."""
    raw = git(copy, "status", "--porcelain=v1", "-z", "--untracked-files=all", "--no-renames").stdout.decode()
    found: dict[str, str | None] = {}
    for entry in filter(None, raw.split("\0")):
        path = entry[3:]
        file = copy / path
        found[path] = hashlib.sha1(file.read_bytes()).hexdigest() if file.is_file() else None
    return found


def blob(copy: Path, ref: str, path: str) -> bytes | None:
    done = git(copy, "cat-file", "blob", f"{ref}:{path}", check=False)
    return done.stdout if done.returncode == 0 else None


MARK = re.compile(r"^(<<<<<<<|>>>>>>>) ")
STAGE_KEYS = ("stage", "branch", "stage_note", "assignment")
KEYS = ("status", *STAGE_KEYS)
FINAL = {"done", "superseded"}
KEY_LINE = re.compile(r"^([A-Za-z_][\w-]*):")


def rank(status: str) -> int:
    if status in FINAL:
        return 3
    return {"needs-verification": 2, "needs-review": 1}.get(status, 0)


def status_of(text: str) -> str:
    m = re.search(r'^status:\s*"?([a-z-]+)"?\s*$', text.split("\n---", 1)[0], re.M)
    return m.group(1) if m else ""


def merged_front(side_a: list[str], side_b: list[str], pick_b: bool) -> list[str] | None:
    keyed_a, keyed_b = {}, {}
    for side, keyed in ((side_a, keyed_a), (side_b, keyed_b)):
        for line in side:
            match = KEY_LINE.match(line)
            if not match:
                return None
            keyed[match.group(1)] = line
    lines = []
    for key in list(keyed_a) + [k for k in keyed_b if k not in keyed_a]:
        line = (keyed_b if pick_b else keyed_a).get(key) if key in KEYS else keyed_a.get(key, keyed_b.get(key))
        if line is not None:
            lines.append(line)
    return lines


def merge_record(text: str, mine: str, theirs: str) -> str | None:
    """A ticket record's conflicted merge (`text`, git merge-file's markers; first side the records branch's, second this
    write's) with every hunk settled: in the front matter both sides' keys, status and the stage fields from the side
    further along, the rest from the first; in the body both sides' lines, the first's then the second's. None when a hunk
    cannot be settled so (then the write is refused)."""
    lines = text.split("\n")
    if lines[0] != "---":
        return None
    close = next((i for i, line in enumerate(lines[1:], 1) if line == "---"), None)
    if close is None:
        return None
    pick_b = rank(status_of(mine)) > rank(status_of(theirs))
    result, i = [], 0
    while i < len(lines):
        if not lines[i].startswith("<<<<<<< "):
            result.append(lines[i])
            i += 1
            continue
        mid = next((j for j in range(i + 1, len(lines)) if lines[j] == "=======" or lines[j].startswith("======= ")), None)
        end = next((j for j in range(mid or i, len(lines)) if lines[j].startswith(">>>>>>> ")), None)
        if mid is None or end is None:
            return None
        side_a, side_b = lines[i + 1:mid], lines[mid + 1:end]
        base = next((k for k, line in enumerate(side_a) if line.startswith("|||||||")), None)
        if base is not None:
            side_a = side_a[:base]
        if i < close:
            if end > close:
                return None
            front = merged_front(side_a, side_b, pick_b)
            if front is None:
                return None
            result += front
        else:
            result += side_a if side_a == side_b else side_a + side_b
        i = end + 1
    if any(MARK.match(line) or line == "=======" for line in result):
        return None
    head_end = next(k for k, line in enumerate(result[1:], 1) if line == "---")
    if status_of("\n".join(result)) in FINAL:
        stale = re.compile(rf"({'|'.join(STAGE_KEYS)}):")
        result = [line for k, line in enumerate(result) if k > head_end or not stale.match(line)]
    return "\n".join(result)


def is_ticket(path: str) -> bool:
    return bool(re.fullmatch(r"docs/tasks/backlog/[^/]+/[A-Z]+\.[^/]+\.md", path))


def merge3(path: str, base: bytes | None, mine: bytes | None, theirs: bytes | None) -> bytes | None:
    """The content `path` gets when this write (`mine`) meets the records branch (`theirs`), both from `base`."""
    if theirs == base or mine == theirs:
        return mine
    if mine == base:
        return theirs
    if mine is None or theirs is None or base is None and not is_ticket(path):
        raise Conflict(f"{path}: changed on the records branch and here (one side deleted or added it); nothing written")
    if path == ADR_INDEX:
        sys.path.insert(0, str(Path(__file__).resolve().parent))
        import adr_index  # noqa: PLC0415
        try:
            return adr_index.merge_texts(base.decode(), theirs.decode(), mine.decode()).encode()
        except ValueError as error:
            raise Conflict(f"{path}: {error}; nothing written. Sync (tools/records.py sync) and write again") from error
    with tempfile.TemporaryDirectory() as scratch:
        files = []
        for name, data in (("theirs", theirs), ("base", base or b""), ("mine", mine)):
            file = Path(scratch, name)
            file.write_bytes(data)
            files.append(str(file))
        done = subprocess.run(["git", "merge-file", "-p", "--diff3", "-L", "records", "-L", "base", "-L", "this write", *files],
                              capture_output=True)
    if done.returncode == 0:
        return done.stdout
    settled = merge_record(done.stdout.decode(), mine.decode(), theirs.decode()) if is_ticket(path) else None
    if settled is None:
        raise Conflict(f"{path}: this write and the records branch changed the same lines; nothing written. "
                       f"Sync (tools/records.py sync) and write again")
    return settled.encode()


def author_env(copy: Path) -> dict:
    return {} if out(copy, "config", "user.email", check=False) else {
        "GIT_AUTHOR_NAME": "records", "GIT_AUTHOR_EMAIL": "records@localhost",
        "GIT_COMMITTER_NAME": "records", "GIT_COMMITTER_EMAIL": "records@localhost"}


def publish(root: Path, paths: list[str], message: str) -> str | None:
    """Commit what the copy holds at `paths` on top of origin/ledger and push it; on a lost race fetch and build again.
    Returns the pushed commit (None when nothing differs)."""
    root = Path(root)
    copy = copy_of(root)
    head = out(copy, "rev-parse", "HEAD")
    wanted = {p: ((copy / p).read_bytes() if (copy / p).is_file() else None) for p in paths}
    for _ in range(ATTEMPTS):
        tip = out(copy, "rev-parse", REF)
        results = {p: merge3(p, blob(copy, head, p), data, blob(copy, tip, p)) for p, data in wanted.items()}
        with tempfile.TemporaryDirectory() as scratch:
            env = {"GIT_INDEX_FILE": str(Path(scratch, "index"))}
            git(copy, "read-tree", tip, env=env)
            for path, data in results.items():
                if data is None:
                    git(copy, "update-index", "--force-remove", "--", path, env=env)
                else:
                    sha = out(copy, "hash-object", "-w", "--stdin", data=data)
                    git(copy, "update-index", "--add", "--cacheinfo", f"100644,{sha},{path}", env=env)
            tree = out(copy, "write-tree", env=env)
        if tree == out(copy, "rev-parse", f"{tip}^{{tree}}"):
            commit = None
        else:
            commit = out(copy, "commit-tree", tree, "-p", tip, "-m", message, env=author_env(copy))
            if git(copy, "push", "-q", REMOTE, f"{commit}:refs/heads/{BRANCH}", check=False).returncode != 0:
                if not fetch(copy):
                    raise RecordsError(f"the push to {REMOTE} {BRANCH} was refused and the fetch failed")
                continue
            git(copy, "update-ref", f"refs/remotes/{REF}", commit)
        for path, data in results.items():
            file = copy / path
            if data is None or blob(copy, "HEAD", path) is None:
                file.unlink(missing_ok=True)
            else:
                file.parent.mkdir(parents=True, exist_ok=True)
                file.write_bytes(data)
        fast_forward(root)
        return commit
    raise RecordsError(f"{ATTEMPTS} pushes to {REMOTE} {BRANCH} lost the race; nothing written")


def restore(copy: Path, before: dict[str, str | None], after: dict[str, str | None]) -> None:
    for path, digest in after.items():
        if before.get(path, "-") == digest:
            continue
        if path in before:
            continue
        if blob(copy, "HEAD", path) is None:
            (copy / path).unlink(missing_ok=True)
        else:
            git(copy, "checkout", "-q", "HEAD", "--", path)


@contextlib.contextmanager
def write(message: str, root: Path = ROOT):
    """Every record change a tool makes inside this block, published as one commit on the records branch when it ends.
    The copy is synced first and held against other writers of this checkout; an exception publishes nothing and puts
    the changed records back. Nested blocks (a tool calling another) publish once, at the outer block."""
    root = Path(root)
    copy = ensure(root)
    if os.environ.get(NESTED) == str(copy):
        yield copy
        return
    with locked(root):
        os.environ[NESTED] = str(copy)
        try:
            fetch(root)
            fast_forward(root)
            before = dirty(copy)
            try:
                yield copy
            except BaseException:
                restore(copy, before, dirty(copy))
                raise
            after = dirty(copy)
            changed = sorted(p for p in set(before) | set(after) if before.get(p, "-") != after.get(p, "-"))
            if changed:
                publish(root, changed, message)
                views(root)
        finally:
            os.environ.pop(NESTED, None)


def commit(root: Path, paths: list[str], message: str) -> str | None:
    """Publish hand edits: `paths` as the checkout names them (docs/tasks/..., docs/adr/...)."""
    root = Path(root)
    copy = ensure(root)
    names = []
    for path in paths:
        name = Path(path).as_posix()
        if not name.startswith(tuple(p + "/" for p in RECORD_PATHS)):
            raise RecordsError(f"{path} is not a record (one of {', '.join(RECORD_PATHS)})")
        names.append(name)
    with locked(root):
        fetch(root)
        return publish(root, names, message)


def tree_of(cwd: Path, ref: str) -> str:
    """A tree holding only `ref`'s records (RECORD_PATHS, the views left out) and the copy's ignore file."""
    listing = git(cwd, "ls-tree", "-r", "-z", "--full-tree", ref, "--", *RECORD_PATHS).stdout.decode()
    entries = [e for e in listing.split("\0") if e and not re.fullmatch(
        r"docs/tasks/pipeline\.md|docs/tasks/backlog/[^/]+/README\.md", e.split("\t", 1)[1])]
    if not any(e.split("\t", 1)[1].startswith("docs/tasks/backlog/") for e in entries):
        raise RecordsError(f"{ref} holds no ticket records under docs/tasks/backlog: give the last main commit that did")
    ignore = out(cwd, "hash-object", "-w", "--stdin", data=IGNORED.encode())
    with tempfile.TemporaryDirectory() as scratch:
        env = {"GIT_INDEX_FILE": str(Path(scratch, "index"))}
        git(cwd, "read-tree", "--empty", env=env)
        git(cwd, "update-index", "-z", "--index-info", env=env, data=("\0".join(entries) + "\0").encode())
        git(cwd, "update-index", "--add", "--cacheinfo", f"100644,{ignore},.gitignore", env=env)
        return out(cwd, "write-tree", env=env)


def seed(root: Path, source: str) -> str:
    """Make the records branch from `source`'s records, or catch it up: main's record changes since the last seed are
    merged into the branch's own (git merge-tree; a conflict refuses and names the files)."""
    root = Path(root)
    sha = out(root, "rev-parse", "--verify", f"{source}^{{commit}}")
    tree = tree_of(root, sha)
    fetch(root)
    message = f"Records from main {sha[:12]} (FEAT.648)\n\n{SEEDED}: {sha}"
    env = author_env(root)
    if not has_ref(root, REF):
        commit_sha = out(root, "commit-tree", tree, "-m", message, env=env)
    else:
        tip = out(root, "rev-parse", REF)
        last = out(root, "log", "-1", "--format=%(trailers:key=Seeded-from,valueonly)", f"--grep=^{SEEDED}: ", REF)
        if not last:
            raise RecordsError(f"{REF} has no {SEEDED} commit to catch up from")
        base = out(root, "commit-tree", tree_of(root, last.strip()), "-m", "base", env=env)
        theirs = out(root, "commit-tree", tree, "-m", "main", env=env)
        merged = git(root, "merge-tree", "--write-tree", "--name-only", "--no-messages", f"--merge-base={base}", tip, theirs,
                     check=False)
        lines = merged.stdout.decode().splitlines()
        if merged.returncode != 0:
            raise RecordsError("main's records and the records branch changed the same lines: " + ", ".join(lines[1:9]))
        if lines[0] == out(root, "rev-parse", f"{tip}^{{tree}}"):
            return tip
        commit_sha = out(root, "commit-tree", lines[0], "-p", tip, "-m", message, env=env)
    done = git(root, "push", "-q", REMOTE, f"{commit_sha}:refs/heads/{BRANCH}", check=False)
    if done.returncode != 0:
        raise RecordsError(f"push to {REMOTE} {BRANCH} refused: {done.stderr.decode(errors='replace').strip()}")
    git(root, "update-ref", f"refs/remotes/{REF}", commit_sha)
    return commit_sha


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--root", default=str(ROOT), help=argparse.SUPPRESS)
    sub = parser.add_subparsers(dest="command", required=True)
    sub.add_parser("ensure")
    sub.add_parser("sync")
    sub.add_parser("status")
    one = sub.add_parser("commit")
    one.add_argument("-m", "--message", required=True)
    one.add_argument("paths", nargs="+")
    grow = sub.add_parser("seed")
    grow.add_argument("--from", dest="source", required=True)
    args = parser.parse_args(argv)
    root = Path(args.root)
    try:
        if args.command == "ensure":
            print(ensure(root))
        elif args.command == "sync":
            sync(root)
            print(f"records at {out(copy_of(root), 'rev-parse', '--short', 'HEAD')}")
        elif args.command == "status":
            for path, digest in sorted(dirty(sync(root)).items()):
                print(("deleted " if digest is None else "changed ") + path)
        elif args.command == "commit":
            pushed = commit(root, args.paths, args.message)
            print(f"records: {pushed[:12]} pushed" if pushed else "records: nothing to publish")
        elif args.command == "seed":
            print(f"records: {seed(root, args.source)[:12]} on {REF}")
    except RecordsError as error:
        print(f"records: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
