"""The state store (FEAT.583): events and machine snapshots in the checkout of indemma-status beside this one.

events/<machine>/<day>.jsonl   one line per event, appended by the tools on that machine only
machines/<machine>.json        that machine's last snapshot, rewritten by `tools/status.py beat`

Each machine writes only its own files, so a rebase of one machine's commits on another's never conflicts.
"""
import contextlib
import datetime
import fcntl
import json
import os
import re
import socket
import subprocess
import sys
from collections.abc import Callable
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PROJECT = ("indemma", "mume3d")
STORE = "status"
HOST = "github.com"
STAMP = "%Y-%m-%dT%H:%M:%SZ"
SESSION_FOLDERS = re.compile(r"^(?:mume|mume3d.*|indemma.*)$", re.I)


def beside() -> Path:
    common = subprocess.run(["git", "-C", str(ROOT), "rev-parse", "--path-format=absolute", "--git-common-dir"],
                            capture_output=True, text=True).stdout.strip()
    return Path(common).parent.parent if common else ROOT.parent


def storage() -> Path:
    done = subprocess.run([sys.executable, str(ROOT / "tools/store_paths.py"), "storage"], capture_output=True, text=True)
    return Path(done.stdout.strip().splitlines()[0])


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
    return HOST in url and project_of(url) in PROJECT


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


def moment(text: str) -> datetime.datetime:
    return datetime.datetime.strptime(text, STAMP).replace(tzinfo=datetime.timezone.utc)


def sessions_dir() -> Path:
    return Path(os.environ.get("INDEMMA_SESSIONS_DIR") or Path.home() / ".claude" / "sessions")


def session() -> dict:
    if ident := os.environ.get("CODEX_THREAD_ID") or os.environ.get("CODEX_SESSION_ID"):
        return {"session": ident, "name": ""}
    ident = os.environ.get("CLAUDE_CODE_SESSION_ID", "")
    record = sessions_dir() / f"{os.environ.get('CLAUDE_PID', '')}.json"
    records = [record] if record.is_file() else sorted(sessions_dir().glob("*.json")) if ident else []
    for file in records:
        with contextlib.suppress(ValueError, OSError):
            data = json.loads(file.read_text())
            if data.get("sessionId", ident) == ident:
                return {"session": ident, "name": data.get("name") or ""}
    return {"session": ident, "name": ""}


def place(cwd=None) -> dict:
    cwd = cwd or os.getcwd()
    branch = git(cwd, "rev-parse", "--abbrev-ref", "HEAD").stdout.strip()
    sha = git(cwd, "rev-parse", "HEAD").stdout.strip()
    return {"branch": branch, "sha": sha} if branch and sha else {}


@contextlib.contextmanager
def locked(store: Path):
    with open(store / ".git" / "status.lock", "w") as handle:
        fcntl.flock(handle, fcntl.LOCK_EX)
        yield


def ready(store: Path) -> bool:
    return (store / ".git").exists()


def commit(store: Path, relative: str, message: str) -> None:
    git(store, "add", "--", relative)
    git(store, "commit", "-q", "-m", message, "--", relative)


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
        if callable(fields):
            fields = fields(read_events(store))
        at = at or now()
        event = {"at": stamp(at), "machine": machine(), **session(), "kind": kind, **(fields or {})}
        event = {key: value for key, value in event.items() if value not in ("", None, [], {})}
        relative = f"events/{event['machine']}/{at.strftime('%Y-%m-%d')}.jsonl"
        target = store / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        with open(target, "a") as handle:
            handle.write(json.dumps(event, sort_keys=True, ensure_ascii=False) + "\n")
        commit(store, relative, f"{machine()}: {kind}")
    if push:
        push_later(store)
    return event


def put_machine(snapshot: dict, store: Path | None = None, push: bool = True) -> None:
    store = store or store_root()
    relative = f"machines/{machine()}.json"
    with locked(store):
        target = store / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(json.dumps(snapshot, indent=1, sort_keys=True, ensure_ascii=False) + "\n")
        commit(store, relative, f"{machine()}: snapshot")
    if push:
        push_later(store)


def sync(store: Path | None = None) -> tuple[bool, str]:
    store = store or store_root()
    if not ready(store):
        return False, f"no state store at {store}: run tools/status.py setup"
    if not git(store, "rev-parse", "--verify", "-q", "HEAD").stdout.strip():
        return False, "the state store has no commit yet: run tools/status.py setup"
    with locked(store):
        pulled = git(store, "pull", "-q", "--rebase", "origin", "main", timeout=90)
    pushed = git(store, "push", "-q", "origin", "HEAD:main", timeout=90)
    if pushed.returncode != 0:
        with locked(store):
            pulled = git(store, "pull", "-q", "--rebase", "origin", "main", timeout=90)
        pushed = git(store, "push", "-q", "origin", "HEAD:main", timeout=90)
    if pushed.returncode != 0:
        said = (pushed.stderr or pulled.stderr).strip().splitlines()
        return False, said[-1] if said else "the push failed"
    return True, "in step with origin"


def read_events(store: Path | None = None, since: datetime.datetime | None = None) -> list[dict]:
    store = store or store_root()
    first = since.strftime("%Y-%m-%d") if since else ""
    events = []
    for file in sorted((store / "events").glob("*/*.jsonl")):
        if file.stem < first:
            continue
        for line in file.read_text().splitlines():
            if not line.strip():
                continue
            event = json.loads(line)
            if not since or moment(event["at"]) >= since:
                events.append(event)
    return sorted(events, key=lambda e: e["at"])


def read_machines(store: Path | None = None) -> list[dict]:
    store = store or store_root()
    return [json.loads(file.read_text()) for file in sorted((store / "machines").glob("*.json"))]
