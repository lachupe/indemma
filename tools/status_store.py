"""The state store (FEAT.583): events and machine snapshots in the checkout of indemma-status beside this one.

events/<machine>/<day>.jsonl   one line per event, appended by the tools on that machine only
machines/<machine>.json        that machine's last snapshot, rewritten by `tools/status.py beat`

Several checkouts may write one machine's files. An event file only grows, so its lines merge as a union (UNION, in
each checkout's .git/info/attributes and in the store's committed .gitattributes, so every clone and every hand-run git
merges it so); a pull that still conflicts is aborted and reported, and nothing is committed while a rebase or merge is
in progress. An event line is written with one append and read only once its newline is there.
"""
import contextlib
import datetime
import fcntl
import functools
import html
import json
import os
import re
import socket
import subprocess
import sys
from collections.abc import Callable
from contextvars import ContextVar
from pathlib import Path

import status_harnesses

ROOT = Path(__file__).resolve().parent.parent
PROJECT = ("indemma", "mume3d")
STORE = "status"
STAMP = "%Y-%m-%dT%H:%M:%SZ"
SESSION_FOLDERS = re.compile(r"^(?:mume|mume3d.*|indemma.*)$", re.I)
UNION = "events/**/*.jsonl merge=union"
BOARD_ENV = ("INDEMMA_STATUS_REPO", "INDEMMA_SESSION_ID", "INDEMMA_SESSION_NAME", "INDEMMA_COORDINATOR_RUN", "INDEMMA_HARNESS",
             "INDEMMA_WAKE", "INDEMMA_MACHINE", "INDEMMA_SESSIONS_DIR", "CODEX_THREAD_ID", "CODEX_SESSION_ID",
             "CLAUDE_CODE_SESSION_ID", "CLAUDE_PID")
IN_PROGRESS = {"rebase-merge": "rebase", "rebase-apply": "rebase", "MERGE_HEAD": "merge", "CHERRY_PICK_HEAD": "cherry-pick"}


HELD: ContextVar[frozenset[Path]] = ContextVar("status_locks", default=frozenset())


class Unsettled(RuntimeError):
    pass


class BadEvent(ValueError):
    pass


def beside() -> Path:
    common = subprocess.run(["git", "-C", str(ROOT), "rev-parse", "--path-format=absolute", "--git-common-dir"],
                            capture_output=True, text=True).stdout.strip()
    return Path(common).parent.parent if common else ROOT.parent


def storage() -> Path:
    done = subprocess.run([sys.executable, str(ROOT / "tools/store_paths.py"), "storage"], capture_output=True, text=True)
    return Path(done.stdout.strip().splitlines()[0])


def scratch_env(env, folder=None) -> dict:
    """A scratch run's environment without the caller's board and session (FIX.1170): `env` less BOARD_ENV, so a scratch
    repository is not live and writes to no board; with `folder`, its own empty sessions folder."""
    clean = {key: value for key, value in env.items() if key not in BOARD_ENV}
    if folder is not None:
        clean["INDEMMA_SESSIONS_DIR"] = str(Path(folder) / "sessions")
    return clean


def store_root() -> Path:
    if os.environ.get("INDEMMA_STATUS_REPO"):
        return Path(os.environ["INDEMMA_STATUS_REPO"])
    found = [beside() / f"{name}-{STORE}" for name in PROJECT]
    return next((folder for folder in found if folder.exists()), found[0])


def git(root, *args: str, timeout: int = 60) -> subprocess.CompletedProcess:
    try:
        return subprocess.run(["git", "-C", str(root), *args], capture_output=True, text=True, timeout=timeout)
    except subprocess.TimeoutExpired:
        return subprocess.CompletedProcess(args, 124, "", "timed out")


def origin(root) -> str:
    return git(root, "remote", "get-url", "origin").stdout.strip()


def project_of(url: str) -> str:
    return url.rstrip("/").removesuffix(".git").rsplit("/", 1)[-1]


def live(root) -> bool:
    if os.environ.get("INDEMMA_STATUS_REPO"):
        return True
    url = origin(root)
    return bool(url) and project_of(url) in PROJECT


def store_url(root=ROOT) -> str:
    url = origin(root)
    return url[: len(url) - len(project_of(url) + (".git" if url.endswith(".git") else ""))] + f"{PROJECT[0]}-{STORE}.git"


def ours(folder: Path) -> bool:
    return any(SESSION_FOLDERS.match(part) for part in Path(folder).parts)


def machine() -> str:
    return os.environ.get("INDEMMA_MACHINE") or socket.gethostname()


def now() -> datetime.datetime:
    return datetime.datetime.now(datetime.timezone.utc)


def stamp(moment: datetime.datetime | None = None) -> str:
    return (moment or now()).strftime(STAMP)


@functools.lru_cache(maxsize=1 << 16)
def moment(text: str) -> datetime.datetime:
    return datetime.datetime.strptime(text, STAMP).replace(tzinfo=datetime.timezone.utc)


def sessions_dir() -> Path:
    return Path(os.environ.get("INDEMMA_SESSIONS_DIR") or Path.home() / ".claude" / "sessions")


def session() -> dict:
    return status_harnesses.identity(sessions_dir())


def clean_name(raw: object, fallback: str = "") -> str:
    for source in (raw, fallback):
        for line in html.unescape(str(source or "")).splitlines():
            cleaned = " ".join(line.split())
            if cleaned:
                return cleaned[:80]
    return ""


def place(cwd=None) -> dict:
    cwd = cwd or os.getcwd()
    branch = git(cwd, "rev-parse", "--abbrev-ref", "HEAD").stdout.strip()
    sha = git(cwd, "rev-parse", "HEAD").stdout.strip()
    top = git(cwd, "rev-parse", "--show-toplevel").stdout.strip()
    worktree = Path(top).name if top else Path(cwd).resolve().name
    result = {"worktree": worktree} if worktree else {}
    if branch and sha:
        result.update(branch=branch, sha=sha)
    return result


@contextlib.contextmanager
def locked(store: Path, name: str = "status.lock"):
    path = (store / ".git" / name).resolve()
    if path in HELD.get():
        yield
        return
    with open(path, "a") as handle:
        fcntl.flock(handle, fcntl.LOCK_EX)
        token = HELD.set(HELD.get() | {path})
        try:
            yield
        finally:
            HELD.reset(token)


def ready(store: Path) -> bool:
    return (store / ".git").exists()


def in_progress(store: Path) -> str:
    for state, operation in IN_PROGRESS.items():
        if Path(git(store, "rev-parse", "--path-format=absolute", "--git-path", state).stdout.strip()).exists():
            return operation
    return ""


def unsettled(store: Path) -> str:
    operation = in_progress(store)
    if operation:
        return f"a {operation} is in progress"
    unmerged = git(store, "diff", "--name-only", "--diff-filter=U").stdout.split()
    return f"unmerged paths: {', '.join(unmerged)}" if unmerged else ""


def require_settled(store: Path) -> None:
    said = unsettled(store)
    if said:
        raise Unsettled(f"status: the state store {store} is not settled ({said}); tools/status.py sync settles it")


def with_union(attributes: Path) -> bool:
    lines = attributes.read_text().splitlines() if attributes.exists() else []
    if UNION in lines:
        return False
    attributes.parent.mkdir(parents=True, exist_ok=True)
    attributes.write_text("".join(line + "\n" for line in [*lines, UNION]))
    return True


def union_merge(store: Path) -> None:
    with_union(Path(git(store, "rev-parse", "--path-format=absolute", "--git-path", "info/attributes").stdout.strip()))


def checked(store: Path, *args: str) -> str:
    done = git(store, *args)
    if done.returncode:
        reason = (done.stderr.strip() or done.stdout.strip() or f"exit {done.returncode}")[-300:]
        raise OSError(f"status: git {args[0]} failed: {reason}")
    return done.stdout.strip()


def commit(store: Path, relative: str, message: str) -> None:
    require_settled(store)
    checked(store, "diff", "--cached", "--quiet", "--", relative)
    checked(store, "add", "--", relative)
    try:
        checked(store, "commit", "-q", "-m", message, "--", relative)
    except OSError:
        checked(store, "reset", "-q", "--", relative)
        raise


@contextlib.contextmanager
def change(store: Path, relative: str, message: str, append_only: bool = False):
    target = store / relative
    size = target.stat().st_size if target.exists() else None
    before = target.read_bytes() if size is not None and not append_only else None
    target.parent.mkdir(parents=True, exist_ok=True)
    try:
        yield target
        if before is None or target.read_bytes() != before:
            commit(store, relative, message)
    except BaseException:
        if size is None:
            target.unlink(missing_ok=True)
        elif before is None:
            os.truncate(target, size)
        else:
            target.write_bytes(before)
        raise


def union_tracked(store: Path) -> None:
    with change(store, ".gitattributes", f"{machine()}: event logs merge as a union") as target:
        with_union(target)


def pull(store: Path) -> tuple[str, str]:
    try:
        with locked(store, "status-pull.lock"):
            with locked(store):
                if not git(store, "rev-parse", "--verify", "-q", "HEAD").stdout.strip():
                    return "", "the state store has no commit yet: run tools/status.py setup"
                operation = in_progress(store)
                if operation:
                    checked(store, operation, "--abort")
            fetched = git(store, "fetch", "-q", "--no-write-fetch-head", "origin", "refs/heads/main:refs/remotes/origin/main", timeout=90)
            if fetched.returncode:
                return "", f"pull from origin failed: {fetched.stderr.strip()[-200:]}"
            with locked(store):
                require_settled(store)
                union_merge(store)
                rebased = git(store, "rebase", "-q", "refs/remotes/origin/main", timeout=90)
                said = unsettled(store)
                if said:
                    checked(store, in_progress(store) or "rebase", "--abort")
                    return "", f"the pull from origin was undone ({said}): {rebased.stderr.strip()[-200:]}"
                if rebased.returncode:
                    return "", f"rebase failed: {rebased.stderr.strip()[-200:]}"
                union_tracked(store)
                return checked(store, "rev-parse", "--verify", "HEAD"), ""
    except (Unsettled, OSError) as error:
        return "", str(error)


def push_later(store: Path) -> None:
    if not origin(store):
        return
    subprocess.Popen([sys.executable, str(ROOT / "tools/status.py"), "sync", "--quiet"], stdin=subprocess.DEVNULL,
                     stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True,
                     env={**os.environ, "INDEMMA_STATUS_REPO": str(store)})


def append(kind: str, fields: dict | Callable[[list[dict]], dict] | None = None, root=ROOT, store: Path | None = None, push: bool = True,
           at: datetime.datetime | None = None) -> dict | None:
    if not live(root):
        return None
    store = store or store_root()
    if not ready(store):
        print(f"status: no state store at {store}: run tools/status.py setup (the event {kind} was not written)", file=sys.stderr)
        return None
    with locked(store):
        require_settled(store)
        if callable(fields):
            fields = fields(read_events(store))
        at = at or now()
        event = {"at": stamp(at), "machine": machine(), **session(), "kind": kind, **(fields or {})}
        event = {key: value for key, value in event.items() if value not in ("", None, [], {})}
        relative = f"events/{event['machine']}/{at.strftime('%Y-%m-%d')}.jsonl"
        line = (json.dumps(event, sort_keys=True, ensure_ascii=False) + "\n").encode()
        with change(store, relative, f"{machine()}: {kind}", append_only=True) as target, target.open("ab", buffering=0) as handle:
            if handle.write(line) != len(line):
                raise OSError(f"status: the event line to {target} was written short")
    if push:
        push_later(store)
    return event


def here(root=ROOT) -> dict:
    try:
        return {"worktree": place(root).get("worktree", "")}
    except Exception:
        return {}


def emit(kind: str, fields: dict | None = None, root=ROOT, **named) -> dict | None:
    try:
        return append(kind, fields, root=root, **named)
    except Exception as error:
        print(f"status: could not record {kind}: {error}", file=sys.stderr)
        return None


def put_machine(snapshot: dict, store: Path | None = None, push: bool = True) -> None:
    store = store or store_root()
    relative = f"machines/{machine()}.json"
    with locked(store):
        require_settled(store)
        with change(store, relative, f"{machine()}: snapshot") as target:
            temporary = target.with_suffix(".tmp")
            temporary.write_text(json.dumps(snapshot, indent=1, sort_keys=True, ensure_ascii=False) + "\n")
            temporary.replace(target)
    if push:
        push_later(store)


def sync(store: Path | None = None) -> tuple[bool, str]:
    store = store or store_root()
    if not ready(store):
        return False, f"no state store at {store}: run tools/status.py setup"
    for _ in range(2):
        revision, error = pull(store)
        if error:
            return False, error
        pushed = git(store, "push", "-q", "origin", f"{revision}:refs/heads/main", timeout=90)
        if not pushed.returncode:
            return True, "in step with origin"
    said = pushed.stderr.strip().splitlines()
    return False, said[-1] if said else "the push failed"


def read_events(store: Path | None = None, since: datetime.datetime | None = None) -> list[dict]:
    store = store or store_root()
    with locked(store) if ready(store) else contextlib.nullcontext():
        return events_in(store, since)


def events_in(store: Path, since: datetime.datetime | None) -> list[dict]:
    first = since.strftime("%Y-%m-%d") if since else ""
    events = []
    for file in sorted((store / "events").glob("*/*.jsonl")):
        if file.stem < first:
            continue
        text = file.read_text()
        for number, line in enumerate(text[: text.rfind("\n") + 1].splitlines(), 1):
            if not line.strip():
                continue
            try:
                event = json.loads(line)
            except json.JSONDecodeError as error:
                raise BadEvent(f"{file}:{number}: not an event line ({error.msg}): {line[:80]}") from error
            if not since or moment(event["at"]) >= since:
                events.append(event)
    return sorted(events, key=lambda e: e["at"])


def read_machines(store: Path | None = None) -> list[dict]:
    store = store or store_root()
    with locked(store) if ready(store) else contextlib.nullcontext():
        return [json.loads(file.read_text()) for file in sorted((store / "machines").glob("*.json"))]


if __name__ == "__main__" and sys.argv[1:] == ["board-env"]:
    print(" ".join(BOARD_ENV))
