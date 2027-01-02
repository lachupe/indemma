#!/usr/bin/env python3
"""What tools/godot_slot.sh charges a command against the machine's memory budget: its own measured peak.

    python3 -I bake/shared/slot_charge.py charge RECORD KEY DEFAULT_GB    prints the GB to charge KEY
    python3 -I bake/shared/slot_charge.py note RECORD KEY PEAK_MB CODE DEFAULT_GB
                                                                         keeps the peak of a run that ended with CODE
    python3 -I bake/shared/slot_charge.py gave_up RECORD KEY DEFAULT_GB   counts a try the memory rule never let start, and
                                                                         prints the peak its charge came from
    python3 -I bake/shared/slot_charge.py seed RECORD RUNS_LOG            fills RECORD from godot-slots/runs.log's passed runs
    python3 -I bake/shared/slot_charge.py admit DIR OWN_GB BUDGET_GB RESERVE_GB DEFAULT_GB MEMINFO SLOT...
                                                                         exit 0 when a command of OWN_GB may start beside the
                                                                         holders of SLOT...; else the reason on stdout and
                                                                         1 (not now), 3 (more than all of this machine's memory) or
                                                                         4 (not even once the holders have ended)

RECORD (godot-slots/peaks.json beside the git common dir) holds, per command KEY (the script a Godot ran, else the command's
first words, as runs.log's cmd= column), the peaks in MB of its last KEPT passed runs. The charge is the largest of them times
MARGIN, in GB rounded up to a tenth; a command with none is charged DEFAULT_GB (the machine's GODOT_SLOT_GB). A run that failed
may have stopped early, so its peak never lowers a charge. One above the charge of the passed runs is kept apart, in
peaks-failed.json beside RECORD as [MB, TRIES], and raises the charge for the command's next KEPT tries: a run that ended, or a
start given up for memory. So a leaked run's charge falls again even where it is too large for any run to start.
godot_slot.sh is the one writer (note, after each run; gave_up); seed is the same writer over runs.log's passed runs.

ADMIT is the memory rule of a start beside running holders. Each holder of slot N wrote DIR/charge.N (`pid starttime GB`); a
charge without a live owner is removed. A locked slot without a live charge counts DEFAULT_GB with nothing grown yet.
Beside holders the charges together with OWN_GB stay within BUDGET_GB. Always, alone too, OWN_GB fits in what is really left: MemAvailable now (which
holds every other program's use) less RESERVE_GB (tools/lib/machine.sh player_reserve: 0 while no game runs), less the growth the holders
still owe (each one's charge less
the resident set of the largest process of its command now) and less the growth the bake's live pools still owe: owed().

The ledger is the one record of memory promises for both sides. A bake pool, once sized, writes DIR/pool.PID.1 (`pid starttime GB`: the
workers of all pools its process runs now times their charge) through promise(), and the last of them removes it (withdraw()); what it holds
is the private memory of the process's descendants now. bake/shared/pool_size.py sizes a pool by MemAvailable less owed(live(DIR)): the Godots' and the other pools' growth still owed.
Every charge and promise is written through a temporary file and a rename; one that cannot be read is left alone while younger than
YOUNG_S (it may be being written), else removed, as is one whose owner is gone.
"""
from __future__ import annotations

import fcntl
import json
import math
import os
import re
import sys
import tempfile
import time
from pathlib import Path

KEPT = 5
YOUNG_S = 60
MARGIN = 1.05
RUN = re.compile(r"^\S+ .*\bcode=0 peak=(?P<peak>\d+)\b.* cmd=(?P<cmd>.*)$")


def load(record: str) -> dict[str, list[int]]:
    try:
        with open(record, encoding="utf-8") as handle:
            data = json.load(handle)
    except (OSError, ValueError):
        return {}
    return {k: [int(v) for v in vs] for k, vs in data.items() if isinstance(vs, list)} if isinstance(data, dict) else {}


def charge(peaks: dict[str, list[int]], key: str, default_gb: float) -> float:
    kept = peaks.get(key)
    if not kept:
        return default_gb
    return math.ceil(max(kept) * MARGIN / 1024 * 10) / 10


def kept_after(peaks: dict[str, list[int]], key: str, peak_mb: int) -> dict[str, list[int]]:
    out = dict(peaks)
    out[key] = (out.get(key, []) + [peak_mb])[-KEPT:]
    return out


def update(record: str, change) -> None:
    folder = os.path.dirname(os.path.abspath(record))
    os.makedirs(folder, exist_ok=True)
    with open(record + ".lock", "a", encoding="utf-8") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        peaks = change(load(record))
        handle, temporary = tempfile.mkstemp(dir=folder, prefix=".peaks.")
        with os.fdopen(handle, "w", encoding="utf-8") as out:
            json.dump(peaks, out, indent=0, sort_keys=True)
        os.replace(temporary, record)


def failed_record(record: str) -> str:
    return str(Path(record).with_name("peaks-failed.json"))


def one_try_less(failed: dict[str, list[int]], key: str) -> dict[str, list[int]]:
    out = dict(failed)
    peak_mb, tries = out.pop(key, [0, 0])
    if tries > 1:
        out[key] = [peak_mb, tries - 1]
    return out


def with_failed(peaks: dict[str, list[int]], failed: dict[str, list[int]], key: str) -> dict[str, list[int]]:
    return {**peaks, key: peaks.get(key, []) + failed.get(key, [])[:1]}


def note(record: str, key: str, peak_mb: int, passed: bool, default_gb: float) -> None:
    raises = not passed and peak_mb > charge(load(record), key, default_gb) * 1024
    if passed:
        update(record, lambda peaks: kept_after(peaks, key, peak_mb))
    if raises:
        update(failed_record(record), lambda failed: {**failed, key: [peak_mb, KEPT]})
    elif key in load(failed_record(record)):
        update(failed_record(record), lambda failed: one_try_less(failed, key))


def gave_up(record: str, key: str, default_gb: float) -> str:
    peaks, failed = load(record), load(failed_record(record))
    kept = with_failed(peaks, failed, key)[key]
    if not kept:
        return f"never measured, so charged GODOT_SLOT_GB ({default_gb:g} GB)"
    if key not in failed or max(kept) > failed[key][0]:
        why = f"charged for its peak of {max(kept)} MB in a passed run"
    else:
        why = (f"charged for its peak of {failed[key][0]} MB in a failed run, "
               f"which counts for {failed[key][1] - 1} more tries")
    if key in failed:
        update(failed_record(record), lambda now: one_try_less(now, key))
    return why


def from_runs(lines: list[str]) -> dict[str, list[int]]:
    peaks: dict[str, list[int]] = {}
    for line in lines:
        match = RUN.match(line)
        if match:
            peaks = kept_after(peaks, match["cmd"].strip(), int(match["peak"]))
    return peaks


def admit(holders: list[tuple[float, float]], own_gb: float, budget_gb: float, reserve_gb: float,
          available_gb: float, promised: list[tuple[float, float]] = ()) -> str:
    charged = sum(charge for charge, _ in holders)
    if holders and charged + own_gb > budget_gb:
        return f"{charged:.1f} GB charged to {len(holders)} running, no room for {own_gb} GB in the {budget_gb:g} GB budget"
    owed_gb = owed(holders) + owed(promised)
    left = room(available_gb, reserve_gb, owed_gb)
    if own_gb > left:
        kept = f"{reserve_gb:g} kept for the player's running game and " if reserve_gb else ""
        return (f"{available_gb:.1f} GB available less {kept}{owed_gb:.1f} still owed to "
                f"{len(holders)} running and {len(promised)} bake pools leaves {max(left, 0.0):.1f} GB, under this {own_gb} GB")
    return ""


def room(memory_gb: float, reserve_gb: float, owed_gb: float = 0.0) -> float:
    return memory_gb - reserve_gb - owed_gb


def held_elsewhere(holders: list[tuple[float, float]], own_gb: float, reserve_gb: float, available_gb: float,
                   promised: list[tuple[float, float]] = ()) -> bool:
    """Whether OWN_GB would not fit even with every holder ended: other programs or bake pools hold the memory."""
    return own_gb > room(available_gb + sum(grown for _, grown in holders), reserve_gb, owed(promised))


def never(own_gb: float, total_gb: float) -> str:
    """Why OWN_GB fits at no time. The player's reserve is no reason: it ends with the game, so such a start waits."""
    if own_gb <= room(total_gb, 0.0):
        return ""
    return f"this machine can never offer {own_gb} GB: it has {total_gb:.1f} GB of memory"


def owed(holders: list[tuple[float, float]]) -> float:
    """The GB the holders may still grow: each one's charge less what it holds now."""
    return sum(max(0.0, charge - grown) for charge, grown in holders)


def start_time(pid: int) -> str:
    try:
        with open(f"/proc/{pid}/stat", encoding="ascii", errors="replace") as handle:
            fields = handle.read().rsplit(") ", 1)[1].split()
        return "" if fields[0] in ("Z", "X") else fields[19]
    except (OSError, IndexError):
        return ""


def largest_rss_gb(root: int) -> float:
    children: dict[int, list[int]] = {}
    rss: dict[int, int] = {}
    for entry in os.listdir("/proc"):
        if not entry.isdigit():
            continue
        try:
            with open(f"/proc/{entry}/stat", encoding="ascii", errors="replace") as handle:
                fields = handle.read().rsplit(") ", 1)[1].split()
        except (OSError, IndexError):
            continue
        children.setdefault(int(fields[1]), []).append(int(entry))
        rss[int(entry)] = int(fields[21]) * os.sysconf("SC_PAGE_SIZE")
    largest, todo = 0, [root]
    while todo:
        pid = todo.pop()
        largest = max(largest, rss.get(pid, 0))
        todo.extend(children.get(pid, []))
    return largest / 1024 ** 3


def read_charge(path: Path) -> tuple[int, float] | None:
    try:
        pid_text, started, gb = path.read_text(encoding="ascii").split()
        pid, amount = int(pid_text), float(gb)
    except OSError:
        return None
    except ValueError:
        if young(path):
            return None
    else:
        if start_time(pid) == started:
            return pid, amount
    path.unlink(missing_ok=True)
    return None


def young(path: Path) -> bool:
    """Whether `path` was written less than YOUNG_S ago (a charge being written is left alone)."""
    try:
        return time.time() - path.stat().st_mtime < YOUNG_S
    except OSError:
        return True


def private_gb_below(root: int) -> float:
    """The private memory of `root`'s descendants (a pool's workers), GB."""
    children: dict[int, list[int]] = {}
    for entry in os.listdir("/proc"):
        if not entry.isdigit():
            continue
        try:
            with open(f"/proc/{entry}/stat", encoding="ascii", errors="replace") as handle:
                children.setdefault(int(handle.read().rsplit(") ", 1)[1].split()[1]), []).append(int(entry))
        except (OSError, IndexError):
            continue
    total, todo = 0, list(children.get(root, []))
    while todo:
        pid = todo.pop()
        try:
            with open(f"/proc/{pid}/smaps_rollup", encoding="ascii", errors="replace") as handle:
                total += sum(int(line.split()[1]) for line in handle if line.startswith(("Private_Clean:", "Private_Dirty:")))
        except (OSError, IndexError, ValueError):
            pass
        todo.extend(children.get(pid, []))
    return total / 1024 ** 2


def pools(folder: str) -> list[tuple[float, float]]:
    """(promise, held) of every live bake pool's promise in `folder`."""
    out = []
    for path in Path(folder).glob("pool.*"):
        promised = read_charge(path)
        if promised is not None:
            pid, amount = promised
            out.append((amount, private_gb_below(pid)))
    return out


def _write(folder: str, name: str, text: str) -> None:
    temporary = Path(folder, f".{name}.{os.getpid()}")
    temporary.write_text(text, encoding="ascii")
    os.replace(temporary, Path(folder, name))


def promise(folder: str, name: str, pid: int, gb: float) -> None:
    """Writes the pool `name`'s promise of `gb` (pid's workers will grow into it)."""
    os.makedirs(folder, exist_ok=True)
    _write(folder, name, f"{pid} {start_time(pid)} {gb:.3f}\n")


def withdraw(folder: str, name: str) -> None:
    Path(folder, name).unlink(missing_ok=True)


def holders(folder: str, slots: list[str], default_gb: float) -> list[tuple[float, float]]:
    charges = {path.name: read_charge(path) for path in Path(folder).glob("charge.*")}
    live = []
    for slot in slots:
        charge = charges.get(f"charge.{slot}")
        if charge is None:
            live.append((default_gb, 0.0))
        else:
            pid, amount = charge
            live.append((amount, largest_rss_gb(pid)))
    return live


def live(folder: str) -> list[tuple[float, float]]:
    """(charge, grown) of every running Godot with a live charge in `folder` and of every live pool's promise."""
    return holders(folder, [path.name.split(".", 1)[1] for path in Path(folder).glob("charge.*")], 0.0) + pools(folder)


def meminfo_gb(meminfo: str, field: str) -> float:
    with open(meminfo, encoding="ascii") as handle:
        for line in handle:
            if line.startswith(f"{field}:"):
                return int(line.split()[1]) / 1024 ** 2
    return 0.0


def main(argv: list[str]) -> int:
    if len(argv) >= 8 and argv[1] == "admit":
        folder, own, budget, reserve, default, meminfo = argv[2], *map(float, argv[3:7]), argv[7]
        slots = argv[8:]
        impossible = never(own, meminfo_gb(meminfo, "MemTotal"))
        if impossible:
            print(impossible)
            return 3
        running = holders(folder, slots, default)
        available, promised = meminfo_gb(meminfo, "MemAvailable"), pools(folder)
        why = admit(running, own, budget, reserve, available, promised)
        print(why)
        if not why:
            return 0
        return 4 if held_elsewhere(running, own, reserve, available, promised) else 1
    if len(argv) == 3 and argv[1] == "sweep":
        holders(argv[2], [], 0.0)
        return 0
    if len(argv) == 5 and argv[1] == "charge":
        kept = with_failed(load(argv[2]), load(failed_record(argv[2])), argv[3])
        print(charge(kept, argv[3], float(argv[4])))
        return 0
    if len(argv) == 7 and argv[1] == "note" and argv[4].isdigit():
        note(argv[2], argv[3], int(argv[4]), argv[5] == "0", float(argv[6]))
        return 0
    if len(argv) == 5 and argv[1] == "gave_up":
        print(gave_up(argv[2], argv[3], float(argv[4])))
        return 0
    if len(argv) == 4 and argv[1] == "seed":
        with open(argv[3], encoding="utf-8", errors="replace") as handle:
            history = from_runs(handle.read().splitlines())
        update(argv[2], lambda peaks: {**history, **peaks})
        print(f"slot_charge.py: {len(history)} commands with a passed run's peak from {argv[3]}")
        return 0
    sys.stderr.write(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
