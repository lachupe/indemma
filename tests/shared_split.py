#!/usr/bin/env python3
"""Splits one run of tests/shared_runner.gd into the tests' own logs and results lines (tests/run_all.sh, TODO T.13).

    shared_split.py LOG LIST EXIT_CODE OUT

LOG is the runner's whole output, LIST the tests it was given (one name a line), EXIT_CODE the process's. Every test
between "@@shared begin NAME" and "@@shared end NAME CODE SECONDS OBJECTS [ERRORS LATE [RSS]]" gets OUT/NAME.log and a line
"NAME CODE Ns [TIMEOUT|SKIPPED] [errors=ERRORS] [late=LATE]" in OUT/results.txt (ERRORS: the engine's plain ERROR lines while
it ran, which fail nothing; LATE: the SCRIPT ERRORs logged after its verdict, which the runner failed it for) (what came between two tests, the runner's drain, goes to OUT/shared-between.log), and "NAME OBJECTS 0 0" in OUT/leaks.txt, "NAME RSS_MB" in OUT/rss.txt (PERF.57) (the objects it left alive, which is not
the engine's count at exit that a test of its own reports). A test begun and never ended ended the process: it gets
the process's exit code (1 where that was 0), TIMEOUT where the process was killed for time. A process that ended
badly with no test in flight (after an end line, after it asked for a restart, or after the last test) died while
closing: the last test ended is failed and says so, CRASH-AT-CLOSE (TIMEOUT, RUNAWAY or KILLED-AT-CLOSE where it was
stopped from outside). The tests not reached are written back to LIST, for run_all.sh to start the runner again; a
process that ended before its first test began fails that test, so that the loop always moves on. A process cut off for time before the engine printed its
banner never ran: its tests are "NAME 75 0s NOSLOT STARVED" (not run, not failed, as with no slot).
"""
import sys
from pathlib import Path


# The most of a test's own log kept (FIX.894): past it the rest is skipped and one line says so. The log is read line by
# line, never whole: a spewing test once wrote 24.8 GB and a whole read took 20.8 GB of memory.
KEEP_BYTES = 64 * 1024 * 1024


CLOSING_MARKS = {124: "TIMEOUT", 137: "TIMEOUT", 141: "RUNAWAY", 129: "KILLED-AT-CLOSE", 130: "KILLED-AT-CLOSE",
                 143: "KILLED-AT-CLOSE"}


def closed_badly(out: Path, results: list[str], exit_code: int) -> None:
    name, code, seconds, *flags = results[-1].split()
    kept = [flag for flag in flags if flag.startswith(("errors=", "late="))]
    mark = CLOSING_MARKS.get(exit_code, "CRASH-AT-CLOSE")
    results[-1] = " ".join([name, code if code != "0" else str(exit_code), seconds, mark, *kept]) + "\n"
    with open(out / f"{name}.log", "a") as log:
        log.write(f"\nFAILED: shared_split: the runner's process ended while closing, after {name} had ended (exit {exit_code})\n")


def main() -> int:
    log_path, list_path, exit_code, out = sys.argv[1], Path(sys.argv[2]), int(sys.argv[3]), Path(sys.argv[4])
    names = [line.strip() for line in list_path.read_text().splitlines() if line.strip()]
    head: list[str] = []  # what came before the first test: the engine's banner, a parse error of the runner
    head_bytes = 0
    between = None  # what came between two tests (the runner's drain, TODO T.15): no test's; appended as it comes
    current = None
    sink = None  # the current test's own log, written as its lines come
    kept = 0
    cut = False
    done: list[str] = []
    results = []
    leaks = []
    resident = []
    engine = False
    skipped = False
    restarted = False

    def keep(line: str) -> None:
        nonlocal kept, cut
        if kept + len(line) > KEEP_BYTES:
            if not cut:
                sink.write(f"\nshared_split: this test's log passed {KEEP_BYTES // (1024 * 1024)} MB; the rest is not kept\n")
                cut = True
            return
        sink.write(line)
        kept += len(line)

    with open(log_path, errors="replace") as source:
        for line in source:
            engine = engine or line.startswith("Godot Engine v")
            if line.startswith("@@shared begin "):
                current = line.split()[2]
                if sink is not None:
                    sink.close()
                sink = open(out / f"{current}.log", "w")
                kept, cut, skipped = 0, False, False
                for early in head:
                    keep(early)
                continue
            if line.startswith("@@shared end ") and current is not None:
                words = line.split()
                _, _, name, code, seconds, objects = words[:6]
                errors, late = (int(w) if w.lstrip("-").isdigit() else 0 for w in (words[6:8] + ["0", "0"])[:2])
                if len(words) > 8 and words[8].isdigit():
                    resident.append(f"{name} {words[8]}\n")
                sink.close()
                sink = None
                mark = " TIMEOUT" if code == "124" else ""
                if code == "0" and skipped:
                    mark = " SKIPPED"
                mark += f" errors={errors}" if errors > 0 else ""
                mark += f" late={late}" if late > 0 else ""
                results.append(f"{name} {code} {round(float(seconds))}s{mark}\n")
                leaks.append(f"{name} {objects} 0 0\n")
                done.append(name)
                current = None
                continue
            if current is not None:
                skipped = skipped or line.startswith("test_support: SKIPPED ")
                keep(line)
            elif done:
                restarted = restarted or line.startswith("@@shared restart ")
                if between is None:
                    between = open(out / "shared-between.log", "a")
                between.write(line)
            elif head_bytes + len(line) <= KEEP_BYTES:
                head.append(line)
                head_bytes += len(line)
    if between is not None:
        between.close()
    stopped = current
    if not engine and exit_code in (124, 137):
        left = [n for n in names if n not in done]
        results.extend(f"{n} 75 0s NOSLOT STARVED\n" for n in left)
        done.extend(left)
        stopped = None
    elif stopped is None and not done:
        if names:
            stopped = names[0]
            sink = open(out / f"{stopped}.log", "w")
            sink.writelines(head)
    elif stopped is None:
        failed = any(line.split()[1] != "0" for line in results)
        reported = exit_code == 1 and failed and not restarted and all(n in done for n in names)
        if exit_code != 0 and not reported:
            closed_badly(out, results, exit_code)
    if stopped is not None:
        code = exit_code if exit_code != 0 else 1
        mark = " TIMEOUT" if exit_code in (124, 137) else ""
        mark += " RUNAWAY" if exit_code == 141 else ""
        sink.write(f"\nshared_split: the runner's process ended in this test (exit {exit_code})\n")
        sink.close()
        results.append(f"{stopped} {code} 0s{mark}\n")
        done.append(stopped)
    with open(out / "results.txt", "a") as f:
        f.writelines(results)
    with open(out / "leaks.txt", "a") as f:
        f.writelines(leaks)
    if resident:
        with open(out / "rss.txt", "a") as f:
            f.writelines(resident)
    left = [n for n in names if n not in done]
    list_path.write_text("".join(n + "\n" for n in left))
    return 0


if __name__ == "__main__":
    sys.exit(main())
