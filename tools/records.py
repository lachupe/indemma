#!/usr/bin/env python3
"""The records branch (FEAT.648, ADR 0400): tickets, ADRs, plans and decisions live on the branch `ledger`, apart from main.

    python3 tools/records.py ensure                    # this checkout's records copy (.records) and its links
    python3 tools/records.py sync                      # fetch the records branch and bring the copy along
    python3 tools/records.py status                    # what this copy holds that is not on the records branch yet
    python3 tools/records.py commit -m MESSAGE PATH... # publish hand edits of records (paths as in the checkout)
    python3 tools/records.py seed --from=REF           # make the records branch from REF's records, or catch it up
    python3 tools/records.py absorb --from=REF         # a merge brought REF's records back: seed, drop them, relink
    python3 tools/records.py carry --onto=MAIN         # a branch made before the cutover: its records to ledger, then off it

Each checkout holds a private copy of the records branch in `.records` (a detached worktree of the same repository) and
links the record paths (RECORD_PATHS, TODO.md) to it, so readers keep their paths. A write is a commit on top of
origin/ledger and a push, at once: no gate, no landing queue, never the landing lock. A push that loses the race
fetches and builds the commit again on the new tip; a ticket changed on both sides merges field by field (merge_ticket:
a field both changed is settled by its rule and told), other records by lines. A conflict that cannot be settled keeps
this side's text in .records.kept and publishes nothing; the copy is never left dirty or half-merged.
"""
from __future__ import annotations

import argparse
import contextlib
import fcntl
import hashlib
import os
import re
import shutil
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
KEPT = ".records.kept"
NESTED = "INDEMMA_RECORDS_WRITE"
IGNORED = "TODO.md\ndocs/tasks/pipeline.md\ndocs/tasks/backlog/*/README.md\n"
ATTEMPTS = 20
SEEDED = "Seeded-from"
ADR_INDEX = "docs/adr/INDEX.md"
MARKS = 41


class RecordsError(RuntimeError):
    pass


class MachinePath(RecordsError, ValueError):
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
    return git(cwd, "fetch", "-q", "--no-write-fetch-head", REMOTE, f"+refs/heads/{BRANCH}:refs/remotes/{REF}",
               check=False).returncode == 0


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


def keep_aside(root: Path, path: str, data: bytes | None, folder: Path | None = None) -> Path:
    """Put this side's text of a record where nothing reads it, and return where: under .records.kept (or `folder`), named
    by the path and the moment, so an earlier kept text is never overwritten; a deletion is kept as an empty `.deleted`."""
    moment = time.strftime("%Y%m%d-%H%M%S") + f"-{time.time_ns() % 1_000_000_000:09d}"
    kept = (folder or Path(root) / KEPT) / f"{path}.{moment}{'.deleted' if data is None else ''}"
    kept.parent.mkdir(parents=True, exist_ok=True)
    kept.write_bytes(data or b"")
    return kept


def reset_paths(copy: Path, paths) -> None:
    """Put `paths` back to the copy's HEAD (removed when HEAD lacks them)."""
    for path in paths:
        if blob(copy, "HEAD", path) is None:
            (copy / path).unlink(missing_ok=True)
        else:
            git(copy, "checkout", "-q", "HEAD", "--", path)


def fast_forward(root: Path) -> None:
    """Move the copy to origin/ledger as it is now (resolved once: other checkouts share the ref and may move it). This
    checkout's unpublished edits are merged onto the new tip like a write (merge3); one that cannot merge goes to
    .records.kept and is said. While the copy moves, every edit also waits in .records.kept/in-sync-*, removed once the
    edits are back, so a killed sync loses none. The copy is never left half-merged: no stash, no conflict markers."""
    copy = copy_of(root)
    before = out(copy, "rev-parse", "HEAD")
    target = out(copy, "rev-parse", REF)
    if before == target:
        return
    edits = {p: ((copy / p).read_bytes() if (copy / p).is_file() else None) for p in dirty(copy)}
    notes: list[str] = []
    merged = {}
    for path, data in edits.items():
        try:
            merged[path] = merge3(path, blob(copy, before, path), data, blob(copy, target, path), notes)
        except Conflict as error:
            print(f"records: {error}; your text is kept in {keep_aside(root, path, data)}", file=sys.stderr)
    safe = Path(root) / KEPT / f"in-sync-{os.getpid()}-{time.time_ns()}"
    for path, data in edits.items():
        keep_aside(root, path, data, safe)
    reset_paths(copy, edits)
    done = git(copy, "merge", "-q", "--ff-only", target, check=False)
    if done.returncode != 0:
        merged = edits
    for path, data in merged.items():
        file = copy / path
        if data is None:
            file.unlink(missing_ok=True)
        else:
            file.parent.mkdir(parents=True, exist_ok=True)
            file.write_bytes(data)
    shutil.rmtree(safe, ignore_errors=True)
    for note in notes:
        print(f"records: unpublished edit {note}", file=sys.stderr)
    if done.returncode != 0:
        raise RecordsError(f"the records copy {copy} could not follow {REF}: {done.stderr.decode(errors='replace').strip()}")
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
    """A reader's sync: at most every READ_AGE seconds; offline or refused, the copy as it is, said once. Every reader
    also says each folder an interrupted sync left (leftovers())."""
    try:
        sync(root, max_age=READ_AGE)
    except RecordsError as error:
        print(f"records: reading the copy as it is ({error})", file=sys.stderr)
    for folder in leftovers(root):
        print(f"records: {leftover_words(folder)}", file=sys.stderr)


def leftovers(root: Path = ROOT) -> list[Path]:
    """The .records.kept/in-sync-* folders no sync is using: a sync makes and removes its folder while it holds the
    lock, so a folder seen while the lock is free was left by a sync that was killed. While a sync holds the lock,
    none is named."""
    kept = Path(root) / KEPT
    if not any(kept.glob("in-sync-*")):
        return []
    with open(Path(root) / LOCK, "w") as handle:
        try:
            fcntl.flock(handle, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            return []
        return sorted(folder for folder in kept.glob("in-sync-*") if folder.is_dir())


def leftover_words(folder: Path) -> str:
    files = sum(1 for file in folder.rglob("*") if file.is_file())
    return (f"an interrupted sync left {files} unpublished edit(s) in {folder}; compare them with the copy, publish "
            "what is missing with tools/records.py commit, then remove the folder")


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


STAGE_KEYS = ("stage", "branch", "stage_note", "assignment")
FINAL = {"done", "superseded"}
KEY_LINE = re.compile(r"^([A-Za-z_][\w-]*):(.*)$")


def rank(status: str) -> int:
    if status in FINAL:
        return 3
    return {"needs-verification": 2, "needs-review": 1}.get(status, 0)


def split_ticket(text: str) -> tuple[dict[str, str], str] | None:
    """(front-matter key -> its line, the body) of a ticket record; None when the front matter is not one key per line."""
    lines = text.split("\n")
    if not lines or lines[0] != "---":
        return None
    close = next((i for i, line in enumerate(lines[1:], 1) if line == "---"), None)
    if close is None:
        return None
    front = {}
    for line in lines[1:close]:
        match = KEY_LINE.match(line)
        if not match or match.group(1) in front:
            return None
        front[match.group(1)] = line
    return front, "\n".join(lines[close + 1:])


def status_value(line: str | None) -> str:
    return KEY_LINE.match(line).group(2).strip().strip('"') if line else ""


def merge_body(base: str, mine: str, theirs: str) -> str:
    """Line merge of two bodies; a hunk both changed keeps the records branch's lines, then this write's."""
    with tempfile.TemporaryDirectory() as scratch:
        files = []
        for name, data in (("theirs", theirs), ("base", base), ("mine", mine)):
            Path(scratch, name).write_text(data)
            files.append(str(Path(scratch, name)))
        done = subprocess.run(["git", "merge-file", "-p", "--diff3", f"--marker-size={MARKS}", "-L", "records", "-L", "base", "-L", "this write",
                               *files], capture_output=True, text=True)
    if done.returncode == 0:
        return done.stdout
    lines, result, i = done.stdout.split("\n"), [], 0
    while i < len(lines):
        if not lines[i].startswith("<" * MARKS + " records"):
            result.append(lines[i])
            i += 1
            continue
        parent = next(j for j in range(i + 1, len(lines)) if lines[j].startswith("|" * MARKS + " base"))
        middle = next(j for j in range(parent, len(lines)) if lines[j] == "=" * MARKS)
        close = next(j for j in range(middle, len(lines)) if lines[j].startswith(">" * MARKS + " this write"))
        side_a, side_b = lines[i + 1:parent], lines[middle + 1:close]
        result += side_a if side_a == side_b else side_a + side_b
        i = close + 1
    return "\n".join(result)


def merge_ticket(base: str, mine: str, theirs: str, notes: list[str]) -> str | None:
    """A ticket changed here and on the records branch, merged field by field: a field one side changed takes that side's
    value; a field both changed to different values is a true conflict, settled by one rule and told in `notes`: this
    checkout's edit wins (the write being published, or an unpublished edit carried onto a newer tip, which may be the
    older of the two), except `status`, which never moves back (the further status wins). A done or superseded ticket
    keeps no stage fields. The bodies merge by lines, both sides' lines kept. None when a front matter is not plain."""
    sides = [split_ticket(text) for text in (base, mine, theirs)]
    if any(side is None for side in sides):
        return None
    (front_b, body_b), (front_m, body_m), (front_t, body_t) = sides
    front = {}
    for key in [*front_t, *(k for k in front_m if k not in front_t)]:
        b, m, t = front_b.get(key), front_m.get(key), front_t.get(key)
        if m == t or m == b:
            value = t
        elif t == b:
            value = m
        else:
            value = t if key == "status" and rank(status_value(t)) > rank(status_value(m)) else m
            kept = "the records branch's" if value is t else "this write's"
            notes.append(f"{key}: both changed it ({t!r} on the records branch, {m!r} here); {kept} kept")
        if value is not None:
            front[key] = value
    if status_value(front.get("status")) in FINAL:
        front = {k: v for k, v in front.items() if k not in STAGE_KEYS}
    return "---\n" + "".join(line + "\n" for line in front.values()) + "---\n" + merge_body(body_b, body_m, body_t)


def is_ticket(path: str) -> bool:
    return bool(re.fullmatch(r"docs/tasks/backlog/[^/]+/[A-Z]+\.[^/]+\.md", path))


def merge3(path: str, base: bytes | None, mine: bytes | None, theirs: bytes | None,
           notes: list[str] | None = None) -> bytes | None:
    """The content `path` gets when this write (`mine`) meets the records branch (`theirs`), both from `base`. A ticket
    merges field by field (merge_ticket; true conflicts land in `notes`); other files by lines, or Conflict."""
    notes = [] if notes is None else notes
    if theirs == base or mine == theirs:
        return mine
    if mine == base:
        return theirs
    if mine is not None and theirs is not None and is_ticket(path):
        told: list[str] = []
        merged = merge_ticket((base or b"").decode(), mine.decode(), theirs.decode(), told)
        if merged is not None:
            notes += [f"{path} {note}" for note in told]
            return merged.encode()
    if mine is None or theirs is None or base is None:
        raise Conflict(f"{path}: changed on the records branch and here (one side deleted or added it)")
    if path == ADR_INDEX:
        sys.path.insert(0, str(Path(__file__).resolve().parent))
        import adr_index  # noqa: PLC0415
        try:
            return adr_index.merge_texts(base.decode(), theirs.decode(), mine.decode()).encode()
        except ValueError as error:
            raise Conflict(f"{path}: {error}") from error
    with tempfile.TemporaryDirectory() as scratch:
        files = []
        for name, data in (("theirs", theirs), ("base", base), ("mine", mine)):
            file = Path(scratch, name)
            file.write_bytes(data)
            files.append(str(file))
        done = subprocess.run(["git", "merge-file", "-p", "-L", "records", "-L", "base", "-L", "this write", *files],
                              capture_output=True)
    if done.returncode != 0:
        raise Conflict(f"{path}: this write and the records branch changed the same lines")
    return done.stdout


def author_env(copy: Path) -> dict:
    return {} if out(copy, "config", "user.email", check=False) else {
        "GIT_AUTHOR_NAME": "records", "GIT_AUTHOR_EMAIL": "records@localhost",
        "GIT_COMMITTER_NAME": "records", "GIT_COMMITTER_EMAIL": "records@localhost"}


def publish(root: Path, paths: list[str], message: str, *, carried: dict | None = None,
            keep: Path | None = None, whole: bool = False) -> str | None:
    """Commit what the copy holds at `paths` on top of origin/ledger and push it; on a lost race fetch and build again on
    the new tip. A field both sides changed is settled by merge_ticket's rule and said (and named in the commit). A path
    that cannot merge is kept in .records.kept, put back to the records branch's text in the copy, and raised as Conflict
    after the rest is published. Returns the pushed commit (None when nothing differs). `carried` (path -> (base, text))
    publishes texts from elsewhere (a branch's records, carry()) instead of the copy's, merged from their own base and kept
    aside under `keep` when they cannot merge; the copy's own edits stay as they are. `whole` publishes all of them or
    none: a path that cannot merge puts the copy back to the records branch and raises Conflict."""
    root = Path(root)
    copy = copy_of(root)
    head = out(copy, "rev-parse", "HEAD")
    if carried is None:
        wanted = {p: ((copy / p).read_bytes() if (copy / p).is_file() else None) for p in paths}
        bases = {p: blob(copy, head, p) for p in paths}
    else:
        wanted = {p: text for p, (_, text) in carried.items()}
        bases = {p: base for p, (base, _) in carried.items()}
    refused: dict[str, str] = {}
    left = "nothing written, " + ("the copy is put back" if whole else "the edits stay in the copy")
    for _ in range(ATTEMPTS):
        tip = out(copy, "rev-parse", REF)
        notes: list[str] = []
        results = {}
        for path, data in wanted.items():
            if path in refused:
                continue
            try:
                results[path] = merge3(path, bases[path], data, blob(copy, tip, path), notes)
            except Conflict as error:
                if whole:
                    reset_paths(copy, wanted)
                    fast_forward(root)
                    raise Conflict(f"{error}; nothing written, run it again") from error
                refused[path] = f"{error}; your text is kept in {keep_aside(root, path, data, keep)}"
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
            body = message + ("\n\nSettled on merge:\n" + "\n".join(f"- {n}" for n in notes) if notes else "")
            commit = out(copy, "commit-tree", tree, "-p", tip, "-m", body, env=author_env(copy))
            if git(copy, "push", "-q", REMOTE, f"{commit}:refs/heads/{BRANCH}", check=False).returncode != 0:
                if not fetch(copy):
                    raise RecordsError(f"the push to {REMOTE} {BRANCH} was refused and the fetch failed; {left}")
                continue
            git(copy, "update-ref", f"refs/remotes/{REF}", commit)
        if carried is None:
            reset_paths(copy, wanted)
        fast_forward(root)
        for note in notes:
            print(f"records: {note}", file=sys.stderr)
        if refused:
            raise Conflict("; ".join(refused.values()))
        return commit
    raise RecordsError(f"{ATTEMPTS} pushes to {REMOTE} {BRANCH} lost the race; {left}")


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
def write(message: str, root: Path = ROOT, whole: bool = False):
    """Every record change a tool makes inside this block, published as one commit on the records branch when it ends.
    The copy is synced first and held against other writers of this checkout; an exception publishes nothing and puts
    the changed records back. Nested blocks (a tool calling another) publish once, at the outer block. `whole`: all of it or
    nothing, and the copy as it was after any failure (publish())."""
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
            try:
                after = dirty(copy)
                changed = sorted(p for p in set(before) | set(after) if before.get(p, "-") != after.get(p, "-"))
                if changed:
                    publish(root, changed, message, whole=whole)
            except BaseException:
                if whole:
                    restore(copy, before, dirty(copy))
                raise
            if changed:
                views(root)
        finally:
            os.environ.pop(NESTED, None)


MACHINE_PATH = re.compile(r"(?<![\w./~<>-])(?:/home/|/Users/|/root/|/tmp/|~/)[^\s\"'`<>)\]|,;]*")


def localized(text: str, before: str, root: Path) -> str:
    """`text` with the machine paths in its new lines (those `before` lacks) written as ADR 0400 wants them: a path under
    this machine's storage folder as `<storage>/...`, one in the checkout `root` as a repo path. Any other path under a
    home folder or /tmp raises MachinePath saying what to write. Text already in `before` is never judged or changed."""
    old = set(before.split("\n"))
    lines = text.split("\n")
    for number, line in enumerate(lines):
        if line in old or not MACHINE_PATH.search(line):
            continue
        lines[number] = MACHINE_PATH.sub(lambda hit: localized_path(hit.group(0), Path(root)), line)
    return "\n".join(lines)


def localized_path(found: str, root: Path) -> str:
    path = found.rstrip(".:")
    tail = found[len(path):]
    from bake.shared import paths
    full = os.path.abspath(os.path.expanduser(path))
    for base, prefix in ((paths.storage(), "<storage>"), (str(root.resolve()), "")):
        base = os.path.abspath(base)
        if full == base or full.startswith(base + os.sep):
            inside = os.path.relpath(full, base).replace(os.sep, "/")
            if inside == ".":
                return (prefix or ".") + tail
            return (f"{prefix}/{inside}" if prefix else inside) + tail
    raise MachinePath(f"{found}: a path of one machine; write a file of this machine's storage folder as <storage>/NAME, "
                      "a file of the repository by its repo path, and anything else as words (what it is, not where it lies)")


def write_ticket(path: Path, text: str, root: Path) -> None:
    """The one write of ticket text: new lines pass `localized`, then the file is written."""
    path = Path(path)
    path.write_text(localized(text, path.read_text() if path.is_file() else "", root))


def commit(root: Path, paths: list[str], message: str) -> str | None:
    """Publish hand edits: `paths` as the checkout names them (docs/tasks/..., docs/adr/...). The lines a hand edit added
    to a record are judged by `localized` (refused when they name a machine path of no known folder); nothing is
    rewritten."""
    root = Path(root)
    copy = ensure(root)
    names = []
    for path in paths:
        name = Path(path).as_posix()
        if not name.startswith(tuple(p + "/" for p in RECORD_PATHS)):
            raise RecordsError(f"{path} is not a record (one of {', '.join(RECORD_PATHS)})")
        names.append(name)
    for name in names:
        file = copy / name
        if file.is_file():
            was = blob(copy, "HEAD", name)
            now = file.read_text()
            if localized(now, was.decode() if was else "", root) != now:
                raise MachinePath(f"{name}: an added line names a machine path; write <storage>/NAME or a repo path "
                                  "(python3 tools/store_paths.py storage names the folder)")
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


def tracked_records(root: Path, ref: str) -> list[str]:
    """The record paths `ref` holds (RECORD_PATHS and TODO.md)."""
    listed = git(root, "ls-tree", "-r", "-z", "--name-only", ref, "--", *LINKS).stdout.decode()
    return [p for p in listed.split("\0") if p]


def is_view(path: str) -> bool:
    return path in VIEWS or bool(re.fullmatch(r"docs/tasks/backlog/[^/]+/README\.md", path))


def carry(root: Path, base: str, head: str = "HEAD") -> list[str]:
    """A branch made before the records left main, landing on a main that holds none: its record changes since `base` (the
    merge base), merged onto the records branch like any write (merge3, field by field for tickets), pushed without force.
    The generated views are left out. A record that cannot merge is kept under the repository's records-kept folder (it
    outlives the landing's worktree), said, and the rest published. Returns the paths carried."""
    root = Path(root)
    ensure(root)
    raw = git(root, "diff", "-z", "--no-renames", "--raw", base, head, "--", *LINKS).stdout.decode().split("\0")
    changed = [path for info, path in zip(raw[0::2], raw[1::2])
               if path and not is_view(path) and "120000" not in info.split()[:2]]
    if not changed:
        return []
    carried = {p: (blob(root, base, p), blob(root, head, p)) for p in changed}
    keep = Path(out(root, "rev-parse", "--path-format=absolute", "--git-common-dir")) / "records-kept"
    subject = out(root, "log", "-1", "--format=%s", head)
    with locked(root):
        fetch(root)
        try:
            publish(root, changed, f"Records carried from a branch made before the records left main: {subject}",
                    carried=carried, keep=keep)
        except Conflict as error:
            print(f"records: RED: {error}", file=sys.stderr)
    return changed


def drop_records(root: Path) -> list[str]:
    """Take the record paths out of this checkout's index and tree, and put the links back. A file there that git does not
    track (an unsaved record) is kept in .records.kept first and said."""
    root = Path(root)
    listed = [p for p in git(root, "ls-files", "-z", "--", *LINKS).stdout.decode().split("\0") if p]
    loose = [p for p in git(root, "ls-files", "-z", "--others", "--", *LINKS).stdout.decode().split("\0")
             if p and not is_view(p)]
    for path in loose:
        if not (root / path).is_symlink() and (root / path).is_file():
            print(f"records: {path} was not committed; kept in {keep_aside(root, path, (root / path).read_bytes())}",
                  file=sys.stderr)
    git(root, "rm", "-r", "-q", "--cached", "--ignore-unmatch", "--", *LINKS)
    for name in LINKS:
        path = root / name
        if path.is_symlink():
            continue
        if path.is_dir():
            shutil.rmtree(path)
        elif path.exists():
            path.unlink()
    ensure(root)
    sync(root)
    return sorted(set(listed))


def carry_branch(root: Path, onto: str) -> list[str]:
    """land.sh's step for a branch that still holds records while `onto` (main) holds none: its record changes since the
    merge base go to the records branch (carry), and one commit on the branch takes the records off it, so the merge with
    main meets no record. Nothing when the branch holds no record or main still does."""
    root = Path(root)
    if not tracked_records(root, "HEAD") or tracked_records(root, onto):
        return []
    base = out(root, "merge-base", "HEAD", onto)
    carried = carry(root, base)
    drop_records(root)
    git(root, "commit", "-q", "-m", "Records carried to the records branch (tools/records.py carry, FEAT.648)",
        env=author_env(root))
    return carried


def absorb(root: Path, source: str) -> list[str]:
    """A merge that brought records back into this checkout's index (a branch made before the records left main, meeting a
    main that still held them): the records branch takes `source`'s records (seed), the index drops them, the links come
    back. Returns the paths dropped."""
    root = Path(root)
    listed = [p for p in git(root, "ls-files", "-z", "--", *LINKS).stdout.decode().split("\0") if p]
    if not listed:
        return []
    seed(root, source)
    return drop_records(root)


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
    take = sub.add_parser("absorb")
    take.add_argument("--from", dest="source", required=True)
    move = sub.add_parser("carry")
    move.add_argument("--onto", required=True)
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
            for folder in leftovers(root):
                print(leftover_words(folder))
        elif args.command == "commit":
            pushed = commit(root, args.paths, args.message)
            print(f"records: {pushed[:12]} pushed" if pushed else "records: nothing to publish")
        elif args.command == "seed":
            print(f"records: {seed(root, args.source)[:12]} on {REF}")
        elif args.command == "carry":
            print(f"records: {len(carry_branch(root, args.onto))} record paths carried to {REF}")
        elif args.command == "absorb":
            dropped = absorb(root, args.source)
            print(f"records: {len(dropped)} record paths of {args.source} moved to {REF} and out of the index")
    except RecordsError as error:
        print(f"records: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
