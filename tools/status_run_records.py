"""The machine's own list of runs (FEAT.741): who asked for a slot, a gate token or a place, what started, what ended.

    tools/status_run_records.py asked   --pid=PID --for=TEXT [--kind= --name= --branch=... --folder= --limit=]   it waits for TEXT
    tools/status_run_records.py started --pid=PID [--kind= --name= --branch=... --key= --slots="0 1" --folder= --limit=]
    tools/status_run_records.py ended   --pid=PID

One JSON file per process in `run-records` beside machine.conf, named by its pid and the kernel's start time of it: a run
whose process is gone (SIGKILL too) is no run, and the next reader removes its file. Runs nest by process parentage: a gate,
the run_all.sh it starts and that one's Godots are one run with its slots. The shell scripts write through run_record
(tools/lib/machine.sh). Writing never fails a run: every error is swallowed and the exit code is 0. It loads the standard
library only, so that a write costs milliseconds; the start of an outermost gate, test, picture, bake, landing or import run
leaves one small file in `run-events` beside `run-records`, and `drain` (the board's beat) turns each into a `run` event through status_store.emit, which
never raises: the shell's two seconds never cover a git commit.
"""
import contextlib
import datetime
import json
import os
import re
import sys
import time
from pathlib import Path

SESSION_KEYS = ("INDEMMA_SESSION_ID", "CODEX_THREAD_ID", "CODEX_SESSION_ID", "CLAUDE_CODE_SESSION_ID")
LOOKS, LOOK_SECONDS = 4, 0.15
DAY_SECONDS = 86400
OWN_LINE = ("package", "bake", "trial bake")
COMMAND_KINDS = (("landing", ("land_package", "land.sh")),
                 ("gate", ("quick_gate", "rented.sh gate")),
                 ("tests", ("rented.sh tests", "run_all")),
                 ("bake", ("release.sh", "release_bake", "preview_bake", "props_bake", "bake.sh")),
                 ("screenshots", ("capture", "verify_tickets", "shot")),
                 ("tests", ("unittest", "pytest", "test")),
                 ("import", ("--import",)))
LABELS = {"landing": "Landing", "package": "Landing", "bake": "Bake", "trial bake": "Trial bake", "preview": "Preview", "gate": "Gate",
          "tests": "Test", "screenshots": "Screenshots", "import": "Import", "tool": "Tool", "game": "Game", "service": "Service"}
SCRIPT = re.compile(r"^[\w.@/-]+[.](?:gd|py|sh)$")


def git_dir(folder: Path) -> tuple[Path, Path] | None:
    for top in (folder, *folder.parents):
        mark = top / ".git"
        if mark.is_dir() and (mark / "HEAD").is_file():
            return top, mark
        if mark.is_file():
            return top, (top / mark.read_text().split(":", 1)[1].strip()).resolve()
    return None


def records_dir() -> Path:
    if os.environ.get("MUME_RUN_RECORDS_DIR"):
        return Path(os.environ["MUME_RUN_RECORDS_DIR"]).resolve()
    if os.environ.get("MUME_MACHINE_CONF"):
        return Path(os.environ["MUME_MACHINE_CONF"]).resolve().parent / "run-records"
    _, folder = git_dir(Path(__file__).resolve().parent)
    common = folder / "commondir"
    return ((folder / common.read_text().strip()).resolve() if common.is_file() else folder) / "run-records"


def place(folder: Path) -> dict:
    found = git_dir(folder)
    if not found:
        return {}
    head = (found[1] / "HEAD").read_text().strip()
    branch = head.removeprefix("ref: refs/heads/")
    return {"tree": found[0].name, **({"branches": [branch]} if branch != head else {})}


def namespace() -> str:
    try:
        return os.readlink("/proc/self/ns/pid")
    except OSError:
        return ""


def stat(pid) -> tuple[str, str, int] | None:
    try:
        words = Path(f"/proc/{pid}/stat").read_text().rsplit(")", 1)[1].split()
    except (OSError, IndexError):
        return None
    return None if words[0] in "ZX" else (words[1], words[19], int(words[21]))


def processes() -> dict[str, tuple[str, str, int]]:
    return {name: found for name in os.listdir("/proc") if name.isdigit() and (found := stat(name))}


def command_kind(command: str) -> str:
    command = command.replace("\\", "")
    return next((kind for kind, words in COMMAND_KINDS if any(word in command for word in words)), "other")


def label(kind: str) -> str:
    return LABELS.get(kind, "Other")


def run_kind(run: dict) -> str:
    kind = run.get("kind", "")
    return command_kind(run.get("command") or run.get("name", "")) if kind == "job" else kind


def kind_of(key: str) -> tuple[str, str]:
    name = key.rsplit("/", 1)[-1] if SCRIPT.match(key) else ""
    if key == "import":
        return "import", ""
    if "capture" in name or "shots" in name:
        return "screenshots", name
    if "bake" in name and not key.startswith("tests/"):
        return "bake", name
    return "tests" if key.startswith("tests/") else "tool", name


def parent_of(pid: str) -> str:
    info = stat(pid)
    return info[0] if info else ""


def inherited_branches(pid: str, folder: Path) -> tuple[list[str], bool]:
    seen, current, fallback = set(), pid, []
    while current and current not in seen:
        seen.add(current)
        parent = parent_of(current)
        if not parent or parent in ("0", "1", *seen):
            break
        current = parent
        info = stat(parent)
        if not info:
            continue
        try:
            record = json.loads((folder / f"{parent}-{info[1]}.json").read_text())
        except (OSError, ValueError):
            continue
        branches = record.get("branches")
        if not branches:
            continue
        if record.get("branch_given"):
            return branches, True
        if not fallback:
            fallback = branches
    return fallback, False


RUN_EVENT_KINDS = ("tests", "screenshots", "gate", "bake", "landing", "import")


def has_outer_record(pid: str, folder: Path) -> bool:
    seen, current = set(), pid
    while current and current not in seen:
        seen.add(current)
        current = parent_of(current)
        if not current or current in ("0", "1"):
            return False
        info = stat(current)
        if info and (folder / f"{current}-{info[1]}.json").exists():
            return True
    return False


def pending_dir(folder: Path) -> Path:
    return folder.with_name("run-events")


def spool_run(pid: str, record: dict, folder: Path) -> None:
    kind = record.get("kind", "job")
    if kind not in RUN_EVENT_KINDS or "started" not in record or has_outer_record(pid, folder):
        return
    target = pending_dir(folder) / f"{pid}-{record.get('start', '0')}.json"
    if target.exists():
        return
    fields = {"run": kind, "what": record.get("what") or record.get("name"), "branches": record.get("branches"),
              "worktree": record.get("tree"), "asked": record.get("asked", record["started"]), "started": record["started"],
              "run_session": record.get("session")}
    target.parent.mkdir(parents=True, exist_ok=True)
    temporary = target.with_name(f".{target.name}.{os.getpid()}")
    temporary.write_text(json.dumps({key: value for key, value in fields.items() if value}))
    temporary.replace(target)


def drain(root: Path, folder: Path | None = None) -> int:
    import status_store
    waiting = pending_dir(folder or records_dir())
    written = 0
    try:
        files = sorted(waiting.glob("*.json"))
    except OSError:
        return 0
    for file in files:
        try:
            fields = json.loads(file.read_text())
            for key in ("asked", "started"):
                fields[key] = status_store.stamp(datetime.datetime.fromtimestamp(fields[key], datetime.UTC))
        except (OSError, ValueError, KeyError, TypeError):
            file.unlink(missing_ok=True)
            continue
        if status_store.emit("run", fields, root=root):
            file.unlink(missing_ok=True)
            written += 1
        elif time.time() - file.stat().st_mtime > DAY_SECONDS:
            file.unlink(missing_ok=True)
    return written


def write(state: str, pid: str, fields: dict) -> None:
    known = stat(pid)
    if not known:
        return
    folder = records_dir()
    file = folder / f"{pid}-{known[1]}.json"
    if state == "ended":
        file.unlink(missing_ok=True)
        return
    now = time.time()
    try:
        record = json.loads(file.read_text())
    except (OSError, ValueError):
        located = place(Path.cwd())
        inherited, given = inherited_branches(pid, folder)
        if inherited and (given or not located.get("branches")):
            located["branches"] = inherited
            if given:
                located["branch_given"] = True
        record = {"pid": pid, "start": known[1], "namespace": namespace(), "asked": now, **located}
        session = next((os.environ[key] for key in SESSION_KEYS if os.environ.get(key)), "")
        if session:
            record["session"] = session
    kind = fields.pop("kind", "")
    given_branches = fields.pop("branches", None)
    if given_branches:
        record["branches"] = given_branches
        record["branch_given"] = True
    if "key" in fields:
        slot_kind, what = kind_of(fields.pop("key"))
        kind = kind or slot_kind
        if what:
            record["what"] = what
    if kind and record.get("kind", "job") == "job":
        record["kind"] = kind
    record.update(fields)
    if state == "asked":
        record.setdefault("since", now)
    else:
        if record.pop("since", None) or "started" not in record:
            record["started"] = now
        record.pop("for", None)
    folder.mkdir(exist_ok=True)
    temporary = folder / f".{file.name}.{os.getpid()}"
    temporary.write_text(json.dumps(record))
    temporary.replace(file)
    if state == "started":
        with contextlib.suppress(Exception):
            spool_run(pid, record, folder)


def read(table: dict) -> dict[str, dict]:
    found, mine = {}, namespace()
    try:
        files = sorted(records_dir().iterdir())
    except OSError:
        return found
    now = time.time()
    for file in files:
        if file.name.startswith("."):
            if ".json." in file.name:
                try:
                    if now - file.stat().st_mtime > DAY_SECONDS:
                        file.unlink(missing_ok=True)
                except OSError:
                    pass
            continue
        if not file.name.endswith(".json"):
            continue
        pid, _, start = file.stem.partition("-")
        try:
            record = json.loads(file.read_text())
        except (OSError, ValueError):
            continue
        if not isinstance(record, dict) or record.get("namespace") != mine:
            try:
                if now - file.stat().st_mtime > DAY_SECONDS:
                    file.unlink(missing_ok=True)
            except OSError:
                pass
            continue
        if pid in table and table[pid][1] == start:
            found[pid] = record
            continue
        live = stat(pid)
        if live and live[1] == start:
            continue
        with contextlib.suppress(OSError):
            file.unlink(missing_ok=True)
    return found


def chain(pid: str, table: dict, records: dict) -> list[str]:
    found, seen = [], set()
    while pid in table and pid not in seen:
        seen.add(pid)
        if pid in records:
            found.append(pid)
        pid = table[pid][0]
    return found


def outermost(pid: str, table: dict, records: dict) -> str:
    found = chain(pid, table, records)
    return next((one for one in reversed(found) if records[one].get("kind", "job") != "job"), found[-1] if found else "")


def tree_gb(pid: str, table: dict, children: dict) -> float:
    pages, left = 0, [pid]
    while left:
        one = left.pop()
        pages += table[one][2] if one in table else 0
        left += children.get(one, [])
    return round(pages * os.sysconf("SC_PAGE_SIZE") / 2**30, 1)


def locked_slots(folder: Path, locks: str) -> list[int]:
    slots = {}
    for path in folder.glob("slot.*"):
        if not path.suffix[1:].isdigit():
            continue
        try:
            file = path.stat()
        except OSError:
            continue
        slots[(os.major(file.st_dev), os.minor(file.st_dev), file.st_ino)] = int(path.suffix[1:])
    held = set()
    for line in locks.splitlines():
        words = line.split()
        if len(words) < 6 or words[1] != "FLOCK":
            continue
        try:
            major, minor, inode = words[5].split(":")
            held.add((int(major, 16), int(minor, 16), int(inode)))
        except ValueError:
            continue
    return sorted(slots[key] for key in slots.keys() & held)


def live_note(file: Path, table: dict) -> tuple[str, float, float] | None:
    try:
        words, at = file.read_text().split(), file.stat().st_mtime
        if len(words) >= 2 and words[0] in table and table[words[0]][1] == words[1]:
            return words[0], at, float(words[2]) if len(words) > 2 else 0.0
    except (OSError, ValueError):
        pass
    return None


def unrecorded(folder: Path, taken: dict, table: dict) -> dict[int, tuple[str, float, float] | None]:
    """The held slots no record names, with their live charge. A waiter's look holds every free slot for a moment, so a slot
    without a charge counts only when it stays held over LOOKS looks."""
    found: dict[int, tuple[str, float, float] | None] = {}
    for look in range(LOOKS):
        try:
            locks = Path("/proc/locks").read_text()
        except OSError:
            return {}
        now = {slot: live_note(folder / f"charge.{slot}", table) for slot in locked_slots(folder, locks) if slot not in taken}
        found = {slot: charge for slot, charge in now.items() if charge or not look or slot in found}
        if all(found.values()):
            break
        time.sleep(LOOK_SECONDS)
    return found


def title(run: dict, with_kind: bool = True) -> str:
    kind, branches = run.get("kind", ""), run.get("branches", [])
    if not kind:
        return "started by an older script, no record"
    more = f" and {len(branches) - 2} more" if len(branches) > 2 else ""
    where = ", ".join(branches[:2]) + more or run.get("tree", "")
    said = f"{kind} {run.get('name', '')}".strip() if with_kind else run.get("name", "")
    return " · ".join(filter(None, [said, where]))


def merged(root: str, members: list[str], records: dict, now: float) -> dict:
    own = records[root]
    run = {"kind": own.get("kind", "job"), "seconds": int(now - own.get("started", own["asked"])), "slots": []}
    for key in ("name", "tree", "branches"):
        if own.get(key):
            run[key] = own[key]
    session = next((records[one]["session"] for one in [root, *members] if records[one].get("session")), "")
    if session:
        run["session"] = session
    for key in ("what", "command"):
        if own.get(key):
            run[key] = own[key]
    parts = [records[one] for one in members if one != root and records[one].get("for") is None
             and records[one].get("kind", "job") != "job" and "slots" not in records[one]]
    if parts:
        latest = max(parts, key=lambda one: one["started"])
        run["part"] = {"kind": latest["kind"], "seconds": int(now - latest["started"])}
    return run


def listed(folder: Path, limit: int | None, table: dict | None = None, now: float | None = None) -> dict:
    """The machine's runs, each once, and its slot folders: `folder` first, then every other a live run names."""
    now = time.time() if now is None else now
    table = processes() if table is None else table
    records = read(table)
    children: dict[str, list[str]] = {}
    for pid, (parent, _, _) in table.items():
        children.setdefault(parent, []).append(pid)
    groups: dict[str, list[str]] = {}
    for pid in records:
        groups.setdefault(outermost(pid, table, records), []).append(pid)
    wrappers = {one for root in groups if records[root].get("kind", "job") != "job" for one in chain(root, table, records)[1:]}
    runs = {root: merged(root, members, records, now) for root, members in groups.items() if root not in wrappers}
    owners = {}
    for root in runs:
        if records[root].get("kind", "job") != "job":
            for one in chain(root, table, records)[1:]:
                if one in wrappers:
                    owners.setdefault(one, root)

    def run_root(pid: str) -> str:
        root = outermost(pid, table, records)
        return root if root in runs else owners.get(root, "")

    limits = {str(folder.resolve()): limit}
    for record in records.values():
        if record.get("folder"):
            one = str(Path(record["folder"]).resolve())
            if one != str(folder.resolve()):
                limits[one] = max(limits.get(one) or 0, int(record.get("limit") or 0)) or None
    unknown, folders, waiters = [], [], []
    for number, (path, most) in enumerate(limits.items()):
        name = Path(path).name if number else ""
        taken = {}
        for pid, record in sorted(records.items(), key=lambda pair: pair[1].get("started", 0)):
            if "slots" in record and "for" not in record and record.get("folder") and str(Path(record["folder"]).resolve()) == path:
                for slot in record["slots"]:
                    if most is None or slot < most or len(record["slots"]) == 1:
                        taken[slot] = pid
        entries = {slot: {"folder": name, "slot": slot, "what": records[pid].get("what", ""), "gb": tree_gb(pid, table, children),
                          "seconds": int(now - records[pid]["started"])} for slot, pid in taken.items()}
        for slot, pid in taken.items():
            root = run_root(pid)
            if root:
                runs[root]["slots"].append(entries[slot])
            else:
                unknown.append({"kind": "", "slots": [entries[slot]]})
        for slot, charge in unrecorded(Path(path), taken, table).items():
            if not charge and most is not None and slot >= most:
                continue
            entry = {"folder": name, "slot": slot, "what": ""}
            if charge:
                entry.update(seconds=int(now - charge[1]), charged_gb=charge[2])
            entries[slot] = entry
            root = run_root(charge[0]) if charge else ""
            if root:
                runs[root]["slots"].append(entry)
            else:
                unknown.append({"kind": "", "slots": [entry]})
        folders.append({"name": name, "limit": most, "held": sorted(entries)})
        queue = Path(path) / "queue"
        for ticket in sorted(queue.iterdir()) if queue.is_dir() else []:
            note = None if ticket.name.startswith(".") else live_note(ticket, table)
            root = run_root(note[0]) if note else ""
            if note and not number:
                waiters.append({"seconds": int(now - note[1]), "what": title(runs[root] if root else {})})
            if note and not root:
                unknown.append({"kind": "", "slots": [], "for": "a slot", "wait_seconds": int(now - note[1])})
    for root, run in runs.items():
        run["slots"].sort(key=lambda one: (one["folder"], one["slot"]))
        waits = [records[one] for one in groups[root] if "for" in records[one]]
        own = [records[root]] if "for" in records[root] else []
        if own or (waits and not run["slots"]):
            first = min(own or waits, key=lambda one: one["since"])
            waiting = {"for": first["for"], "wait_seconds": int(now - first["since"])}
            if own or "started" not in records[root] or run["kind"] not in OWN_LINE:
                run.update(waiting)
            else:
                run["child_wait"] = waiting
    return {"runs": sorted(runs.values(), key=lambda run: -run["seconds"]) + unknown, "folders": folders,
            "waiters": sorted(waiters, key=lambda one: -one["seconds"])}


def main(argv: list[str]) -> None:
    fields: dict = {}
    for word in argv[1:]:
        key, _, value = word.removeprefix("--").partition("=")
        if key == "branch":
            fields.setdefault("branches", []).append(value)
        elif key == "slots":
            fields[key] = [int(one) for one in value.split()]
        elif value:
            fields[key] = int(value) if key == "limit" else value
    write(argv[0], fields.pop("pid"), fields)


if __name__ == "__main__":
    if len(sys.argv) < 3 or sys.argv[1] not in ("asked", "started", "ended"):
        print(__doc__, file=sys.stderr)
        sys.exit(2)
    with contextlib.suppress(Exception):
        main(sys.argv[1:])
