#!/usr/bin/env python3
"""The landing queue, batched (the user, 2026-11-14: "collect a few changes and land them at once"; 2026-11-15: "always try to
bake batches of packages"; five one- to three-branch packages had each paid a 30-60 min bake that night).

    tools/landing_queue.py add NAME [--alone] [--changelog-file=F] [--spec-order=F] BRANCH...
    tools/landing_queue.py show
    tools/landing_queue.py absorb [--have=BRANCH]...        (tools/land_package.sh calls it as a package starts)
    tools/landing_queue.py start [--now]                   start the first line when no package runs (--now: also while held)
    tools/landing_queue.py resume NAME                     first in the queue: `--resume NAME` (tools/land_package.sh, FIX.791 9c)

`add` starts the queue too (FIX.789: a line added after a package had ended sat idle until started by hand): when no package
runs (tools/godot_slot.sh --package-status), the first line leaves the queue and tools/land_package.sh starts with it,
detached. `--no-start` only queues. LANDING_QUEUE_STATUS and LANDING_QUEUE_START (commands) stand in for the two (the tests).

The queue is <storage>/landing-queue.txt (--queue=FILE names another), one waiting package a line, the arguments of
tools/land_package.sh. Legacy lines are literal whitespace-separated words. Lines prefixed with --argv use shlex quoting
to preserve spaces. The package launcher reads the timestamp and arguments from pop-argv as NUL-separated fields.
Batching is the default, in both places a line could stay small:
- `add` puts the branches into the line that already waits (its name stays), unless that line or the new one is `--alone`;
- `absorb` takes every waiting line that is not `--alone` out of the queue and prints its branches (`branch X`), changelog
  files (`changelog F`) and spec orders (`order F`), which the starting package merges with its own: so a package started by
  hand, and the queue's first line when its turn comes, carry everything that waits, with one bake.
`--alone` is for a package that must not share a bake (a risky branch one wants to be able to drop by itself).
`resume NAME` puts the line `--resume NAME` FIRST: a failed package that dropped its red branches goes on before anything
else, alone (absorb never takes it, add never batches into it); land_package.sh calls it with --no-start, as it ends.

THE HOLD (FIX.1345). A package that got no slot, or whose wait for the bake lock ran out, calls

    tools/landing_queue.py hold --reason=TEXT [--key=KEY | --lock=FILE] [--after=PID] [--queued-at=NS] -- LINE...

LINE goes back FIRST, <queue>.hold (here: landing-queue.hold) records why, and nothing starts from the queue: `pop` gives nothing, `add`,
`resume` and `start` queue and say so. The recorded job `landing-hold` asks once a minute (LANDING_HOLD_POLL) whether there is room
(`tools/godot_slot.sh --room=KEY`, or whether FILE is unlocked); two yes in a row lift the hold and start the first line. It stops
asking, with one notice and the queue still held, after LANDING_HOLD_MAX seconds (21600), at the package's third refusal running,
when the job can never fit, or when the question fails five times. A later `add` or `start` asks afresh; `start --now` goes on at once.
While held, LINE lies in the record and not in the queue file, so an older copy of this tool in another worktree cannot start it stripped of
its options; `show` and the board print it first. A hold whose job is gone (killed, a reboot) is told once by whoever looks next, the
machine's beat (tools/status.py) included; a job of another pid namespace counts as there while the record shows it still asks.
`began -- LINE...` (land_package.sh, as it starts, with its own arguments) ends NAME's hold and takes out NAME's waiting line only when the
start names every branch and option of it; a line without --alone is left to `absorb`, any other stays queued and is said.
Exit 0; 2 for usage."""
from __future__ import annotations

import fcntl
import io
import json
import os
import shlex
import subprocess
import sys
import tempfile
import time
from contextlib import contextmanager, redirect_stdout
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import machine_lease  # noqa: E402
import status_store  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
OPTIONS = ("--changelog-file=", "--spec-order=")
ARGV = "--argv "
COMMANDS = ("add", "show", "absorb", "start", "resume", "pop", "pop-argv", "hold", "began", "watch")
WATCH_JOB = "landing-hold"
TRIES = 3
FAILED_ASKS = 5
LOST_AFTER = 120
UNSEEN_FOR = 600
OF_THE_CALLER = ("GODOT_SLOT_PACKAGE", "GODOT_SLOT_HELD", "GODOT_SLOT_COMMAND", "BAKE_LOCK_HELD", "LANDING_QUEUE_HELD", "LAND_QUEUE_HELD",
                 "LAND_TURN_TICKET", "LAND_PACKAGE_QUEUED_AT", "LAND_PACKAGE_STALE_TOOLS")
DETACH = 'source "$1/tools/lib/detach.sh"; shift; detach "$@"'
RECORDED = ('source "$1/tools/lib/job.sh"; job_record "$0" "$2" "landing_queue.py watch" || exit 1; shift 2; "$@" & child=$!; '
            'trap "kill $child 2>/dev/null; while kill -0 $child 2>/dev/null; do wait $child; done; job_end 143; exit 143" TERM INT HUP; '
            'wait "$child"')


def default_queue() -> Path:
    done = subprocess.run([sys.executable, str(ROOT / "tools/store_paths.py"), "storage"], capture_output=True, text=True)
    return Path(done.stdout.strip().splitlines()[0]) / "landing-queue.txt"


def parse(line: str) -> dict:
    return from_words(shlex.split(line[len(ARGV):]) if line.startswith(ARGV) else line.split())


def from_words(words: list[str]) -> dict:
    if words[0] == "--resume" and len(words) > 1:
        return {"name": words[1], "resume": True, "alone": True,
                "options": [w for w in words[2:] if w.startswith("-")],
                "branches": [w for w in dict.fromkeys(words[2:]) if not w.startswith("-")]}
    entry = {"name": words[0], "alone": False, "options": [], "branches": []}
    for word in words[1:]:
        if word == "--alone":
            entry["alone"] = True
        elif word.startswith("-"):
            entry["options"].append(word)
        elif word not in entry["branches"]:
            entry["branches"].append(word)
    return entry


def arguments(entry: dict) -> list[str]:
    head = ["--resume", entry["name"]] if entry.get("resume") else [entry["name"], *(["--alone"] if entry["alone"] else [])]
    return [*head, *entry["options"], *entry["branches"]]


def text(entry: dict) -> str:
    words = arguments(entry)
    line = " ".join(words)
    return line if line.split() == words and not line.startswith(ARGV) else ARGV + shlex.join(words)


def merge(into: dict, other: dict) -> None:
    for key in ("options", "branches"):
        into[key] += [word for word in other[key] if word not in into[key]]


def entry_key(entry: dict) -> str:
    return f"resume:{entry['name']}" if entry.get("resume") else entry["name"]


def left_over(started: dict, entry: dict) -> list[str]:
    named = {branch.removeprefix("refs/remotes/").removeprefix("origin/") for branch in started["branches"]}
    return [*(word for word in entry["options"] if word not in started["options"]),
            *(branch for branch in entry["branches"] if branch.removeprefix("refs/remotes/").removeprefix("origin/") not in named)]


def covers(started: dict, entry: dict) -> bool:
    return entry_key(started) == entry_key(entry) and not left_over(started, entry)


def times_path(queue: Path) -> Path:
    return queue.with_name(queue.name + ".times.json")


def load_times(queue: Path) -> dict[str, int]:
    path = times_path(queue)
    try:
        data = json.loads(path.read_text())
    except (OSError, ValueError):
        return {}
    return {k: int(v) for k, v in data.items() if isinstance(k, str) and isinstance(v, int)}


def save_times(queue: Path, entries: list[dict], times: dict[str, int]) -> None:
    keep = {entry_key(entry) for entry in entries}
    pruned = {k: v for k, v in times.items() if k in keep}
    path = times_path(queue)
    if pruned:
        write_atomic(path, json.dumps(pruned, sort_keys=True) + "\n")
    elif path.exists():
        path.unlink()


def package_running() -> bool:
    """Whether a landing package runs now (tools/godot_slot.sh --package-status exits 0 when one does)."""
    command = shlex.split(os.environ.get("LANDING_QUEUE_STATUS", "")) or [str(ROOT / "tools/godot_slot.sh"), "--package-status"]
    env = {**os.environ, "MACHINE_LEASE": machine_lease.live().get("package", "")}
    return subprocess.run(command, capture_output=True, env=env).returncode == 0


def one_waits_for_the_machine(entries: list[dict]) -> bool:
    """While another package has the machine (tools/machine_lease.py) one started package waits for it, and takes the rest of the queue
    into itself when it goes on; a second would be a bake of its own."""
    holder = machine_lease.live().get("package")
    if not holder or entries[0]["name"] == holder:
        return False
    turns = Path(os.environ.get("LAND_TURN_DIR") or f"{git_common()}/landing-turns")
    return any(locked(ticket) for ticket in turns.glob("*-pkg-*"))


def git_common() -> str:
    return subprocess.run(["git", "rev-parse", "--path-format=absolute", "--git-common-dir"], cwd=ROOT, capture_output=True, text=True).stdout.strip()


def locked(path: Path) -> bool:
    try:
        with open(path) as handle:
            fcntl.flock(handle, fcntl.LOCK_SH | fcntl.LOCK_NB)
    except BlockingIOError:
        return True
    except OSError:
        return False
    return False


def start(entry: dict, queued_at: int | None = None) -> None:
    """tools/land_package.sh with the line's arguments, detached: it outlives this call and the shell that made it."""
    command = shlex.split(os.environ.get("LANDING_QUEUE_START", "")) or [str(ROOT / "tools/land_package.sh")]
    env = {**os.environ, "LAND_PACKAGE_QUEUED_AT": str(queued_at)} if queued_at is not None else None
    subprocess.Popen([*command, *arguments(entry)], cwd=ROOT, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                     stderr=subprocess.DEVNULL, start_new_session=True, env=env)
    print(f"landing_queue: no package ran: started {entry['name']} (tools/land_package.sh {text(entry)})")


def take_first(entries: list[dict], times: dict[str, int]) -> tuple[dict, int]:
    first = entries.pop(0)
    return first, times.pop(entry_key(first), time.time_ns())


def write_atomic(path: Path, data: str) -> None:
    fd, name = tempfile.mkstemp(dir=path.parent)
    try:
        with os.fdopen(fd, "w") as fresh:
            fresh.write(data)
            fresh.flush()
            os.fsync(fresh.fileno())
        os.replace(name, path)
    finally:
        Path(name).unlink(missing_ok=True)


@contextmanager
def queue_lock(queue: Path):
    with open(queue.with_name(queue.name + ".lock"), "a") as handle:
        fcntl.flock(handle, fcntl.LOCK_EX)
        yield


def lines(queue: Path) -> list[str]:
    kept = load_hold(queue).get("line") or ""
    rest = queue.read_text().splitlines() if queue.is_file() else []
    return [line for line in [kept, *rest] if line.split()]


@contextmanager
def opened(queue: Path):
    output = io.StringIO()
    with queue_lock(queue), redirect_stdout(output):
        entries = [parse(line) for line in lines(queue)]
        times = load_times(queue)
        before = load_hold(queue)
        old_times = times.copy()
        old_entries = entries.copy()
        try:
            yield entries, times
            hold = load_hold(queue)
            kept = text(entries[0]) if holds(hold) and entries else ""
            if hold and hold.get("line", "") != kept:
                save_hold(queue, {**hold, "line": kept})
            save_times(queue, entries, times)
            write_atomic(queue, "".join(text(entry) + "\n" for entry in entries[1 if kept else 0:]))
        except BaseException:
            if load_hold(queue) != before:
                save_hold(queue, before)
            if load_times(queue) != old_times:
                save_times(queue, old_entries, old_times)
            raise
    print(output.getvalue(), end="")


def hold_path(queue: Path) -> Path:
    return queue.with_suffix(".hold")


def load_hold(queue: Path) -> dict:
    try:
        return json.loads(hold_path(queue).read_text())
    except (OSError, ValueError):
        return {}


def save_hold(queue: Path, hold: dict) -> None:
    path = hold_path(queue)
    if not hold:
        path.unlink(missing_ok=True)
        return
    write_atomic(path, json.dumps(hold, indent=1) + "\n")


def holds(hold: dict) -> bool:
    return hold.get("state") in ("asking", "stopped")


def jobs_dir(queue: Path) -> Path:
    return Path(os.environ.get("JOBS_DIR") or queue.parent / "jobs")


def asked_at(queue: Path) -> float:
    try:
        return hold_path(queue).stat().st_mtime
    except OSError:
        return 0.0


def watcher(queue: Path) -> str:
    import package_status
    state = package_status.job_state(WATCH_JOB, str(jobs_dir(queue))).split()[0]
    if state == "UNKNOWN" and time.time() - asked_at(queue) < UNSEEN_FOR:
        return "unseen"
    return "live" if state == "RUNNING" else "gone"


def clock(seconds: float) -> str:
    return time.strftime("%H:%M", time.localtime(seconds))


def hold_text(queue: Path, package: str = "") -> str:
    hold = load_hold(queue)
    if not holds(hold) or package not in ("", hold["package"]):
        return ""
    head = f"HELD since {clock(hold['since'])} for {hold['package']}: {hold['reason']}; "
    if hold["state"] == "stopped":
        return head + f"no longer asking ({hold['stopped']}): `tools/landing_queue.py start` asks afresh, `start --now` goes on at once"
    seen = watcher(queue)
    if seen == "unseen":
        return head + (f"its job landing-hold cannot be seen from here, it last asked at {clock(asked_at(queue))}; "
                       "`tools/landing_queue.py start --now` goes on at once")
    if seen == "gone":
        return head + "its job landing-hold is gone: `tools/landing_queue.py start` renews it, `start --now` goes on at once"
    return head + f"starts again by itself once there is room, asking until {clock(hold['until'])}; `tools/landing_queue.py start --now` goes on at once"


def notify(queue: Path, line: str, to=None) -> None:
    print(f"landing_queue: {line}", file=to or sys.stdout)
    if queue == default_queue():
        subprocess.run([sys.executable, "-B", str(ROOT / "tools/status.py"), "notify", "package", line], cwd=ROOT, capture_output=True)


def asking(hold: dict) -> dict:
    now = int(time.time())
    return {**hold, "id": str(time.time_ns()), "state": "asking", "told": False, "until": now + int(os.environ.get("LANDING_HOLD_MAX") or 21600)}


def start_watcher(queue: Path, hold: dict) -> None:
    deadline = time.monotonic() + 10
    while watcher(queue) == "live" and time.monotonic() < deadline:
        time.sleep(0.2)
    jobs = jobs_dir(queue)
    jobs.mkdir(parents=True, exist_ok=True)
    env = {k: v for k, v in os.environ.items() if k not in OF_THE_CALLER}
    log = jobs / f"{WATCH_JOB}.log"
    with open(log, "w") as out:
        subprocess.run(["bash", "-c", DETACH, "detach", str(ROOT), "bash", "-c", RECORDED, WATCH_JOB, str(ROOT), str(log),
                        sys.executable, "-B", str(ROOT / "tools/landing_queue.py"), f"--queue={queue}", "watch", hold["id"]],
                       cwd=ROOT, stdin=subprocess.DEVNULL, stdout=out, stderr=subprocess.STDOUT, env={**env, "JOBS_DIR": str(jobs)})
    deadline = time.monotonic() + 20
    while watcher(queue) != "live" and time.monotonic() < deadline:
        time.sleep(0.1)


def hold_queue(queue: Path, args: list[str]) -> int:
    if "--" not in args or args[-1] == "--":
        print("landing_queue: hold --reason=TEXT [--key=KEY | --lock=FILE] [--after=PID] [--queued-at=NS] -- LINE...", file=sys.stderr)
        return 2
    at = args.index("--")
    named = dict(word[2:].split("=", 1) for word in args[:at] if word.startswith("--") and "=" in word)
    entry = from_words(args[at + 1:])
    after = named.get("after", "")
    import package_status
    with opened(queue) as (entries, times):
        entries[:] = [entry, *(e for e in entries if not covers(entry, e))]
        times[entry_key(entry)] = int(named.get("queued-at") or time.time_ns())
        before = load_hold(queue)
        tries = before["tries"] + 1 if before.get("state") == "lifted" and before["package"] == entry["name"] else 1
        hold = asking({"package": entry["name"], "line": text(entry), "reason": named.get("reason", ""), "key": named.get("key", ""), "lock": named.get("lock", ""),
                       "after": [after, package_status.proc_start(after) if after else ""], "since": int(time.time()), "tries": tries})
        if tries >= TRIES:
            hold.update(state="stopped", stopped=f"the same package was refused {tries} times running")
        save_hold(queue, hold)
    if hold["state"] == "asking":
        start_watcher(queue, hold)
    said = (f"{entry['name']} did NOT START: {hold['reason']}" if hold["lock"] else f"{entry['name']} ENDED, NO SLOT at {hold['reason']}")
    notify(queue, f"coordinator: package {said} ({clock(time.time())}); neither pass nor failure, nothing is dropped, it is first in the queue. "
                  f"The queue is {hold_text(queue)}.")
    return 0


def renew(queue: Path) -> None:
    with opened(queue):
        hold = load_hold(queue)
        fresh = hold.get("state") == "stopped" or (holds(hold) and watcher(queue) == "gone")
        if fresh:
            hold = asking({**hold, "tries": 1})
            hold.pop("stopped", None)
            save_hold(queue, hold)
    if fresh:
        start_watcher(queue, hold)
    if holds(hold):
        print(f"landing_queue: {hold_text(queue)}")


def ask(hold: dict) -> tuple[int, str]:
    if hold["lock"]:
        try:
            with open(hold["lock"], "a") as handle:
                fcntl.flock(handle, fcntl.LOCK_SH | fcntl.LOCK_NB)
        except BlockingIOError:
            return 1, f"{hold['lock']} is locked"
        except OSError as error:
            return 2, str(error)
        return 0, ""
    try:
        done = subprocess.run([str(ROOT / "tools/godot_slot.sh"), f"--room={hold['key']}"], cwd=ROOT, capture_output=True, text=True, timeout=120)
    except (OSError, subprocess.SubprocessError) as error:
        return 2, str(error)
    return done.returncode, (done.stdout.strip() or done.stderr.strip()).split("\n")[-1]


def still_asking(queue: Path, ident: str) -> bool:
    hold = load_hold(queue)
    return hold.get("id") == ident and hold["state"] == "asking"


def lift(queue: Path, ident: str) -> int:
    starting = None
    with opened(queue) as (entries, times):
        if not still_asking(queue, ident):
            return 0
        save_hold(queue, {**load_hold(queue), "state": "lifted"})
        if not entries:
            print("landing_queue: there is room, the queue is empty")
        elif package_running():
            print("landing_queue: there is room; a package runs and starts the next line when it ends")
        else:
            starting = take_first(entries, times)
    if starting:
        begin(queue, *starting)
    return 0


def stop_asking(queue: Path, ident: str, why: str) -> int:
    with opened(queue):
        if not still_asking(queue, ident):
            return 0
        save_hold(queue, {**load_hold(queue), "state": "stopped", "stopped": why})
    notify(queue, f"coordinator: the landing queue is {hold_text(queue)}.")
    return 1


def tell_if_lost(queue: Path) -> None:
    def lost() -> bool:
        hold = load_hold(queue)
        return hold.get("state") == "asking" and not hold.get("told") and time.time() - asked_at(queue) > LOST_AFTER and watcher(queue) == "gone"

    if not lost():
        return
    with opened(queue):
        if not lost():
            return
        last = asked_at(queue)
        save_hold(queue, {**load_hold(queue), "told": True})
        os.utime(hold_path(queue), (last, last))
    notify(queue, f"coordinator: the landing queue is {hold_text(queue)}.", sys.stderr)


def waiting(queue: Path) -> list[str]:
    tell_if_lost(queue)
    if not queue.parent.is_dir():
        return []
    with queue_lock(queue):
        return lines(queue)


def watch(queue: Path, ident: str) -> int:
    import package_status
    poll = float(os.environ.get("LANDING_HOLD_POLL") or 60)
    room = failed = 0
    while True:
        look = time.monotonic() + poll
        while time.monotonic() < look:
            time.sleep(min(2.0, max(0.01, look - time.monotonic())))
            if not still_asking(queue, ident):
                return 0
        hold = load_hold(queue)
        pid, started = hold["after"]
        if pid and started and package_status.proc_start(pid) == started:
            code, said = 1, f"process {pid} of the refused package has not ended"
        else:
            code, said = ask(hold)
        if still_asking(queue, ident):
            os.utime(hold_path(queue))
        room = room + 1 if code == 0 else 0
        failed = failed + 1 if code not in (0, 1, 3) else 0
        if room == 2:
            return lift(queue, ident)
        if code == 3:
            return stop_asking(queue, ident, f"it can never fit: {said}")
        if failed == FAILED_ASKS:
            return stop_asking(queue, ident, f"the question whether there is room failed {failed} times: {said}")
        if time.time() >= hold["until"]:
            return stop_asking(queue, ident, f"no room by {clock(hold['until'])}{f', at last: {said}' if said else ''}")


def begin(queue: Path, entry: dict, queued_at: int) -> None:
    if queue == default_queue():
        status_store.emit("queue", {"package": entry["name"], "line": text(entry), "branches": entry["branches"], "started": "yes"}, root=ROOT)
    start(entry, queued_at)


def show(queue: Path, entries: list[dict]) -> None:
    held = hold_text(queue)
    if held:
        print(f"landing_queue: {held}")
    for entry in entries:
        print(text(entry))
    waiting = [e for e in entries if not e["alone"]]
    if len(waiting) > 1:
        print(f"landing_queue: {len(waiting)} lines wait; the next package takes all of them as one "
              f"({sum(len(e['branches']) for e in waiting)} branches, one bake)")


def add(entries: list[dict], times: dict[str, int], new: dict) -> dict:
    target = None if new["alone"] else next((e for e in entries if not e["alone"]), None)
    if target is None:
        entries.append(new)
        times[entry_key(new)] = time.time_ns()
        print(f"landing_queue: queued {text(new)}")
        return new
    merge(target, new)
    times.setdefault(entry_key(target), time.time_ns())
    print(f"landing_queue: batched into the waiting package: {text(target)}")
    return target


def absorb(entries: list[dict], rest: list[str]) -> None:
    have = [word.split("=", 1)[1] for word in rest if word.startswith("--have=")]
    for entry in [e for e in entries if not e["alone"]]:
        entries.remove(entry)
        print(f"from {entry['name']}")
        for option in entry["options"]:
            if not option.startswith(OPTIONS):
                print(f"option {option}")
            for prefix, kind in zip(OPTIONS, ("changelog", "order"), strict=True):
                if option.startswith(prefix):
                    print(f"{kind} {option[len(prefix):]}")
        for branch in entry["branches"]:
            if branch not in have:
                have.append(branch)
                print(f"branch {branch}")


def resume(entries: list[dict], times: dict[str, int], name: str, held: bool) -> None:
    resumed = from_words(["--resume", name])
    first = entries[:1] if held else []
    entries[:] = [*first, resumed, *(e for e in entries[len(first):] if not covers(resumed, e))]
    times[entry_key(resumed)] = time.time_ns()
    print(f"landing_queue: {'next after the held package' if first else 'first in the queue'}: --resume {name}")


def began(queue: Path, entries: list[dict], started: dict) -> None:
    hold = load_hold(queue)
    if holds(hold) and hold["package"] == started["name"]:
        save_hold(queue, {**hold, "state": "lifted"})
    for entry in [e for e in entries if e["name"] == started["name"] and (e["alone"] or started["alone"])]:
        if covers(started, entry):
            entries.remove(entry)
        else:
            why = " ".join(left_over(started, entry)) or ("a resume" if entry.get("resume") else "a plain start")
            print(f"stays queued: {text(entry)} (not in this start: {why})")


def main() -> int:
    args = sys.argv[1:]
    words = args[:args.index("--")] if "--" in args else args
    queue = next((Path(word.split("=", 1)[1]) for word in words if word.startswith("--queue=")), None)
    no_start, now = "--no-start" in words, "--now" in words
    args = [word for word in words if word not in ("--no-start", "--now") and not word.startswith("--queue=")] + args[len(words):]
    if not args or args[0] not in COMMANDS:
        print(__doc__, file=sys.stderr)
        return 2
    command, rest = args[0], args[1:]
    if (command in ("resume", "watch") and (len(rest) != 1 or rest[0].startswith("-"))) or (command in ("add", "began") and len(rest) < 2):
        print(f"landing_queue: {command} NAME{' BRANCH...' if command == 'add' else ''}" if command != "began" else "landing_queue: began -- LINE...", file=sys.stderr)
        return 2
    if any(word.splitlines() != [word] for word in rest):
        print("landing_queue: expected nonempty, single-line arguments", file=sys.stderr)
        return 2
    new = from_words(rest) if command == "add" else None
    if new is not None and not new["branches"]:
        print("landing_queue: name at least one branch", file=sys.stderr)
        return 2
    queue = queue or default_queue()
    queue.parent.mkdir(parents=True, exist_ok=True)
    if command == "hold":
        return hold_queue(queue, rest)
    if command == "watch":
        return watch(queue, rest[0])
    starting = target = None
    with opened(queue) as (entries, times):
        if command == "start" and now:
            save_hold(queue, {})
        held = holds(load_hold(queue))
        if command == "show":
            show(queue, entries)
        elif command in ("pop", "pop-argv") and not held:
            save_hold(queue, {})
            if entries and not one_waits_for_the_machine(entries):
                popped, queued_at = take_first(entries, times)
                if command == "pop-argv":
                    print(queued_at, *arguments(popped), sep="\0", end="\0")
                else:
                    print(f"{queued_at} {text(popped)}")
        elif command == "absorb":
            absorb(entries, rest)
            hold = load_hold(queue)
            if held and hold.get("line") not in map(text, entries):
                save_hold(queue, {**hold, "state": "lifted"})
        elif command == "began":
            began(queue, entries, from_words(rest[1:]))
        elif command == "resume":
            resume(entries, times, rest[0], held)
        elif command == "add":
            target = add(entries, times, new)
        if command == "start" and not entries:
            print("landing_queue: the queue is empty")
        elif command in ("start", "add", "resume") and not held and not no_start:
            if one_waits_for_the_machine(entries):
                print("landing_queue: another package has the machine and one waits for it already; that one takes this line along")
            elif not package_running():
                starting = take_first(entries, times)
            elif command == "start":
                print("landing_queue: a package runs; it starts the next line when it ends")
    if new is not None and queue == default_queue():
        status_store.emit("queue", {"package": new["name"], "line": text(target), "branches": new["branches"]}, root=ROOT)
    if held and command in ("start", "add", "resume") and not no_start:
        renew(queue)
    if starting is not None:
        begin(queue, *starting)
    tell_if_lost(queue)
    return 0


if __name__ == "__main__":
    sys.exit(main())
