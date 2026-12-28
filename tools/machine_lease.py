#!/usr/bin/env python3
"""The test machine is one package's from the start of its bake until it has landed (BAKE.189).

    tools/machine_lease.py take NAME [--why=TEXT] [--wait=S]   NAME has the machine; then waits, S seconds at most (1800), for the runs already there
    tools/machine_lease.py renew NAME      somebody works on it: NAME's own lease runs 30 minutes from now, also when it had run out
    tools/machine_lease.py release NAME    the machine is free
    tools/machine_lease.py show            who has it, since when, the last sign of work
    tools/machine_lease.py check           exit 75 and one line when the caller may not start here now, else 0
    tools/machine_lease.py holds NAME      exit 0 while NAME has it, else 1
    tools/machine_lease.py beat NAME PID   a sign of work each minute while NAME has it, until PID, the shell that started this, ends

The caller is the holder when MACHINE_LEASE=NAME is in its environment; land_package.sh sets it for all it starts, and a session that
fixes the held package sets it before a single test. The lease ends 30 minutes after its last sign of work (the record's file time) unless its package runs
(the lock godot-slots/package.live), and with the boot it was taken in. A running package, slot command, Python run or preview of the holder is a sign of
work for as long as it runs (`lease_beat` in tools/lib/machine.sh). A record that cannot be read is moved aside, said once, and holds nobody.
"""
from __future__ import annotations

import argparse
import ctypes
import fcntl
import json
import os
import signal
import sys
import time
from contextlib import contextmanager
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths  # noqa: E402

IDLE_SECONDS = 1800
BEAT_SECONDS = 60
REFUSED = 75
PR_SET_PDEATHSIG = 1
FIELDS = ("package", "who", "why", "since", "boot")


def record_path() -> Path:
    if os.environ.get("GODOT_SLOT_DIR"):
        return Path(os.environ["GODOT_SLOT_DIR"]) / "machine-lease.json"
    return Path(paths.storage()) / "machine-lease.json"


def boot() -> str:
    return Path(os.environ.get("MACHINE_LEASE_BOOT") or "/proc/sys/kernel/random/boot_id").read_text().strip()


@contextmanager
def alone():
    path = record_path().with_name("machine-lease.lock")
    try:
        lock = os.open(path, os.O_RDWR | os.O_CREAT, 0o644)
    except OSError:
        yield
        return
    try:
        fcntl.flock(lock, fcntl.LOCK_EX)
        yield
    finally:
        os.close(lock)


def read() -> dict:
    path = record_path()
    try:
        record = json.loads(path.read_text())
        found = {key: str(record[key]) for key in FIELDS}
        return {**found, "since": float(record["since"]), "worked": path.stat().st_mtime}
    except FileNotFoundError:
        return {}
    except (OSError, ValueError, KeyError, TypeError) as error:
        aside = path.with_name(path.name + ".unreadable")
        try:
            path.replace(aside)
        except OSError:
            aside = path
        print(f"machine_lease: the record cannot be read ({type(error).__name__}), so nobody has the machine: {aside}", file=sys.stderr)
        return {}


def write(record: dict) -> None:
    path = record_path()
    fresh = path.with_name(f"{path.name}.{os.getpid()}")
    fresh.write_text(json.dumps({key: record[key] for key in FIELDS}, indent=1) + "\n")
    fresh.replace(path)


def package_runs(name: str) -> bool:
    import package_status
    folder = package_status.slots_dir()
    if not folder:
        return False
    try:
        with open(Path(folder) / "package.live") as handle:
            fcntl.flock(handle, fcntl.LOCK_SH | fcntl.LOCK_NB)
        return False
    except BlockingIOError:
        return (package_status.read(Path(folder) / "package") or "").split()[2:3] == [name]
    except OSError:
        return False


def live() -> dict:
    record = read()
    if not record or record["boot"] != boot():
        return {}
    return record if abs(time.time() - record["worked"]) < IDLE_SECONDS or package_runs(record["package"]) else {}


def clock(seconds: float) -> str:
    return time.strftime("%H:%M", time.localtime(seconds))


def text(record: dict) -> str:
    return (f"the machine is held for package {record['package']} ({record['who']}, {record['why']}) since {clock(record['since'])}, "
            f"last sign of work {clock(record['worked'])}")


def way_round(record: dict) -> str:
    return (f"{text(record)}: use the rented machine ({paths.storage()}/rented/rented.sh), or run it again after the landing; "
            f"a fix of that package runs with MACHINE_LEASE={record['package']}")


def who() -> str:
    import status_store
    session = status_store.session()
    return session["name"] or session["session"] or "no session named"


def runs_already_here() -> list[str]:
    import package_status
    import status_run_records
    slots = os.path.realpath(package_status.slots_dir() or "")
    table = status_run_records.processes()
    records = status_run_records.read(table)
    package = os.environ.get("GODOT_SLOT_PACKAGE", "")
    found = []
    for pid, record in records.items():
        in_slot = bool(record.get("slots")) and os.path.realpath(record.get("folder") or slots) == slots
        if "started" not in record or "since" in record or not (in_slot or record.get("kind") == "tests"):
            continue
        above, one = set(), pid
        while one in table and one not in above:
            above.add(one)
            one = table[one][0]
        if package not in above and str(os.getpid()) not in above:
            found.append(f"{record.get('what') or record.get('name') or record.get('kind', 'a run')} (pid {pid}, {record.get('tree', 'no checkout')})")
    return sorted(found)


def take(name: str, why: str, wait: float) -> int:
    me = who()
    record_path().parent.mkdir(parents=True, exist_ok=True)
    with alone():
        held = live()
        if held and held["package"] != name:
            print(f"machine_lease: not taken for {name}: {text(held)}", file=sys.stderr)
            return 1
        write({"package": name, "who": me, "why": why, "since": held.get("since", time.time()), "boot": boot()})
        print(f"machine_lease: {text(live())}")
    said, until = [], time.monotonic() + wait
    while runs := runs_already_here():
        if time.monotonic() >= until:
            print(f"machine_lease: goes on beside what still runs after {wait:.0f} s: {'; '.join(runs)}", flush=True)
            break
        if runs != said:
            print(f"machine_lease: waits for what ran already: {'; '.join(runs)}", flush=True)
            said = runs
        time.sleep(float(os.environ.get("MACHINE_LEASE_POLL") or 5))
    return 0


def renew(name: str) -> int:
    record = read()
    if record.get("package") != name:
        print(f"machine_lease: {name} has no lease to renew")
        return 1
    if record["boot"] == boot():
        os.utime(record_path())
    else:
        write({**record, "boot": boot()})
    return 0


def release(name: str) -> int:
    if read().get("package") == name:
        record_path().unlink(missing_ok=True)
        print(f"machine_lease: the machine is free, {name} has let it go")
    return 0


def check() -> int:
    held = live()
    if not held:
        return 0
    if os.environ.get("MACHINE_LEASE") == held["package"]:
        try:
            os.utime(record_path())
        except OSError as error:
            print(f"machine_lease: the sign of work was not written: {error}", file=sys.stderr)
        return 0
    print(way_round(held))
    return REFUSED


def beat(name: str, shell: int) -> int:
    ctypes.CDLL(None).prctl(PR_SET_PDEATHSIG, signal.SIGKILL)
    seen = False
    while os.getppid() == shell:
        with alone():
            record = read()
            seen = record.get("package") == name and record["boot"] == boot() and (seen or bool(live()))
            if seen:
                os.utime(record_path())
        time.sleep(float(os.environ.get("MACHINE_LEASE_BEAT") or BEAT_SECONDS))
    return 0


def at_once(command: str, name: str) -> int:
    if command == "show":
        held = live()
        print(f"machine_lease: {text(held) if held else 'nobody has the machine'}")
        aside = record_path().with_name(record_path().name + ".unreadable")
        if aside.exists():
            print(f"machine_lease: an earlier record could not be read and lies aside: {aside}")
        return 0
    if command == "check":
        return check()
    if command == "holds":
        return 0 if live().get("package") == name else 1
    return {"renew": renew, "release": release}[command](name)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("command", choices=("take", "renew", "release", "show", "check", "holds", "beat"))
    parser.add_argument("name", nargs="?", default="")
    parser.add_argument("shell", nargs="?", type=int, default=0)
    parser.add_argument("--why", default="from its bake to its landing")
    parser.add_argument("--wait", type=float, default=1800)
    args = parser.parse_args()
    if bool(args.name) == (args.command in ("show", "check")):
        parser.error(f"{args.command} takes {'no name' if args.name else 'the name of the package'}")
    if args.command == "take":
        return take(args.name, args.why, args.wait)
    if args.command == "beat":
        return beat(args.name, args.shell)
    with alone():
        return at_once(args.command, args.name)


if __name__ == "__main__":
    sys.exit(main())
