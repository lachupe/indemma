#!/usr/bin/env python3
"""The status board (FEAT.583, docs/manual/status-board.md): who works on what, what waits and what got lost.

    tools/status.py board [--since=HOURS] [--no-fetch] [--rows=N]
                                      the board: what waits on the user, ticket counts, slices in flight, machines and
                                      sessions, the last landings, the lost items and what happened since the last look
    tools/status.py lost [--no-fetch] the lost items alone
    tools/status.py event KIND [KEY=VALUE ...]
                                      one event of this machine (the tools call it; the branch and commit of the folder
                                      it runs in are added)
    tools/status.py hello [--role=ROLE] [--topics=A,B]
                                      what this session is: its role and the topics it leads
    tools/status.py beat [--force]    this machine's snapshot: sessions, memory, disk, jobs, the package, the queue and
                                      the worktrees (the session hooks call it; at most once in two minutes)
    tools/status.py sync [--quiet]    bring the state store in step with origin
    tools/status.py setup [--hooks]   clone the state store beside this checkout; --hooks adds the session hooks to the
                                      settings of the folder the sessions start in

The state store is the checkout of indemma-status beside this one (INDEMMA_STATUS_REPO names another). A tool that
runs in a repository whose origin is not the project's writes nothing.
"""
import datetime
import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(ROOT), str(ROOT / "tools")]
import status_store as store  # noqa: E402
from bake import paths  # noqa: E402

BEAT_SECONDS = 120
WORKTREES_SECONDS = 1800
HOOKS = ("SessionStart", "Stop")
LISTS = ("branches", "topics")
README = "# Indemma status\n\nEvents and machine snapshots written by the tools of the game's repository (tools/status.py there).\n"


def options(words: list[str]) -> tuple[dict, list[str]]:
    named, rest = {}, []
    for word in words:
        if word.startswith("--"):
            key, _, value = word[2:].partition("=")
            named[key] = value or True
        else:
            rest.append(word)
    return named, rest


def setup(named: dict) -> int:
    target = store.store_root()
    if not store.ready(target):
        done = subprocess.run(["git", "clone", "-q", store.store_url(), str(target)])
        if done.returncode != 0:
            return 1
    if not store.git(target, "rev-parse", "--verify", "-q", "HEAD").stdout.strip():
        (target / "README.md").write_text(README)
        store.git(target, "checkout", "-q", "-B", "main")
        store.commit(target, "README.md", "the state store")
        pushed = store.git(target, "push", "-q", "-u", "origin", "main", timeout=90)
        if pushed.returncode != 0:
            print(f"status: the first push failed: {pushed.stderr.strip()}", file=sys.stderr)
            return 1
    print(f"status: the state store is at {target}")
    if named.get("hooks"):
        settings = Path(paths.beside_checkout()) / ".claude" / "settings.json"
        data = json.loads(settings.read_text()) if settings.is_file() else {}
        command = f"python3 {ROOT / 'tools/status.py'} beat"
        for name in HOOKS:
            entries = data.setdefault("hooks", {}).setdefault(name, [])
            if not any(command == h.get("command") for e in entries for h in e.get("hooks", [])):
                entries.append({"hooks": [{"type": "command", "command": command, "timeout": 20}]})
        settings.parent.mkdir(parents=True, exist_ok=True)
        settings.write_text(json.dumps(data, indent=2) + "\n")
        print(f"status: the session hooks {' and '.join(HOOKS)} are in {settings}")
    return 0


def event(words: list[str]) -> int:
    if not words or "=" in words[0]:
        print(__doc__, file=sys.stderr)
        return 2
    fields = dict(store.place())
    for word in words[1:]:
        key, _, value = word.partition("=")
        if value != "":
            fields[key] = [part for part in value.split(",") if part] if key in LISTS else value
    written = store.append(words[0], fields, root=os.getcwd())
    if written:
        print(f"status: {words[0]} noted")
    return 0


def alive(pid) -> bool:
    return str(pid).isdigit() and Path(f"/proc/{pid}").exists()


def sessions_here() -> list[dict]:
    found = []
    for file in sorted(store.sessions_dir().glob("*.json")):
        try:
            data = json.loads(file.read_text())
        except (ValueError, OSError):
            continue
        if not alive(data.get("pid")):
            continue
        folder = Path(str(data.get("cwd", "")))
        found.append({"id": data.get("sessionId", ""), "name": data.get("name", ""), "status": data.get("status", ""),
                      "folder": folder.name, "updated": int(data.get("updatedAt") or 0) // 1000})
    return found


def memory_free_gb() -> float | None:
    for line in Path("/proc/meminfo").read_text().splitlines():
        if line.startswith("MemAvailable:"):
            return round(int(line.split()[1]) / 1048576, 1)
    return None


def boot() -> str:
    seconds = float(Path("/proc/uptime").read_text().split()[0])
    return store.stamp(store.now() - datetime.timedelta(seconds=seconds))


def started(pid: str) -> str:
    try:
        return Path(f"/proc/{pid}/stat").read_text().rsplit(")", 1)[1].split()[19]
    except (OSError, IndexError):
        return ""


def jobs_here() -> list[dict]:
    running = []
    for record in sorted((Path(paths.storage()) / "jobs").glob("*.job")):
        if record.with_suffix(".status").exists():
            continue
        words = record.read_text().split(None, 4)
        if len(words) < 3 or not words[0].isdigit() or started(words[0]) != words[1]:
            continue
        running.append({"name": record.stem, "minutes": int((store.now().timestamp() - int(words[2])) // 60),
                        "what": (words[4].strip() if len(words) > 4 else "").replace(str(Path.home()), "~")[:90]})
    return sorted(running, key=lambda j: j["minutes"])


def worktrees_here() -> list[dict]:
    listed = store.git(ROOT, "worktree", "list", "--porcelain").stdout.split("\n\n")
    found = []
    for block in listed:
        fields = dict(line.split(" ", 1) for line in block.splitlines() if " " in line)
        if "worktree" not in fields or not Path(fields["worktree"]).is_dir():
            continue
        folder = fields["worktree"]
        dirty = len(store.git(folder, "status", "--porcelain", "--untracked-files=no").stdout.splitlines())
        committed = store.git(folder, "log", "-1", "--format=%ct").stdout.strip()
        found.append({"name": Path(folder).name, "branch": fields.get("branch", "").removeprefix("refs/heads/") or "detached",
                      "sha": fields.get("HEAD", "")[:10], "dirty": dirty, "committed": int(committed or 0)})
    return found


def beat(named: dict) -> int:
    target = store.store_root()
    if not store.live(ROOT) or not store.ready(target):
        return 0
    mine = target / "machines" / f"{store.machine()}.json"
    last = json.loads(mine.read_text()) if mine.is_file() else {}
    since = (store.now() - store.moment(last["at"])).total_seconds() if last.get("at") else None
    if since is not None and since < BEAT_SECONDS and not named.get("force"):
        return 0
    storage = Path(paths.storage())
    package = subprocess.run([str(ROOT / "tools/godot_slot.sh"), "--package-status"], capture_output=True, text=True)
    queue = storage / "landing-queue.txt"
    snapshot = {"at": store.stamp(), "machine": store.machine(), "boot": boot(), "memory_free_gb": memory_free_gb(),
                "disk_free_gb": round(shutil.disk_usage(storage).free / 2**30), "sessions": sessions_here(), "jobs": jobs_here(),
                "package": package.stdout.strip().splitlines()[0] if package.returncode == 0 and package.stdout.strip() else "",
                "queue": [line for line in queue.read_text().splitlines() if line.split()] if queue.is_file() else []}
    stale = not last.get("worktrees_at") or (store.now() - store.moment(last["worktrees_at"])).total_seconds() > WORKTREES_SECONDS
    if stale or named.get("force"):
        snapshot["worktrees"], snapshot["worktrees_at"] = worktrees_here(), snapshot["at"]
    else:
        snapshot["worktrees"], snapshot["worktrees_at"] = last.get("worktrees", []), last["worktrees_at"]
    store.put_machine(snapshot, target)
    return 0


def seen_file() -> Path:
    return Path(paths.storage()) / "status-board.seen"


def board(named: dict, only_lost: bool = False) -> int:
    import status_board
    data = status_board.collect(fetch=not named.get("no-fetch"))
    now = store.now()
    if only_lost:
        text = status_board.render(data, now, rows=int(named.get("rows", 30)))
        print("== lost?" + text.split("== lost?", 1)[1])
        return 0
    marker = seen_file()
    if named.get("since"):
        since = now - datetime.timedelta(hours=float(named["since"]))
    elif marker.is_file():
        since = store.moment(marker.read_text().strip())
    else:
        since = now - datetime.timedelta(hours=24)
    print(status_board.render(data, now, since, rows=int(named.get("rows", 8))))
    marker.write_text(store.stamp(now) + "\n")
    return 0


def main(argv: list[str]) -> int:
    if not argv:
        print(__doc__, file=sys.stderr)
        return 2
    command, words = argv[0], argv[1:]
    named, rest = options(words)
    if command == "event":
        return event(words)
    if command == "hello":
        fields = {"role": named.get("role", ""), "topics": [t for t in str(named.get("topics", "")).split(",") if t and t != "True"]}
        store.append("hello", fields, root=ROOT)
        return 0
    if command == "beat":
        return beat(named)
    if command == "sync":
        ok, said = store.sync()
        if not named.get("quiet") or not ok:
            print(f"status: {said}", file=sys.stderr if not ok else sys.stdout)
        return 0 if ok else 1
    if command == "setup":
        return setup(named)
    if command in ("board", "lost"):
        return board(named, only_lost=command == "lost")
    print(__doc__, file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
