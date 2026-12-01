#!/usr/bin/env python3
"""Splits one run of tests/shared_runner.gd into the tests' own logs and results lines (tests/run_all.sh, TODO T.13).

    shared_split.py LOG LIST EXIT_CODE OUT

LOG is the runner's whole output, LIST the tests it was given (one name a line), EXIT_CODE the process's. Every test
between "@@shared begin NAME" and "@@shared end NAME CODE SECONDS OBJECTS [ERRORS LATE]" gets OUT/NAME.log and a line
"NAME CODE Ns [TIMEOUT] [errors=ERRORS] [late=LATE]" in OUT/results.txt (ERRORS: the engine's plain ERROR lines while
it ran, which fail nothing; LATE: the SCRIPT ERRORs logged after its verdict, which the runner failed it for) (what came between two tests, the runner's drain, goes to OUT/shared-between.log), and "NAME OBJECTS 0 0" in OUT/leaks.txt (the objects it left alive, which is not
the engine's count at exit that a test of its own reports). A test begun and never ended ended the process: it gets
the process's exit code (1 where that was 0), TIMEOUT where the process was killed for time. The tests not reached
are written back to LIST, for run_all.sh to start the runner again; a process that ended before its first test
began fails that test, so that the loop always moves on.
"""
import sys
from pathlib import Path


def main() -> int:
    log_path, list_path, exit_code, out = sys.argv[1], Path(sys.argv[2]), int(sys.argv[3]), Path(sys.argv[4])
    names = [line.strip() for line in list_path.read_text().splitlines() if line.strip()]
    lines = Path(log_path).read_text(errors="replace").splitlines(keepends=True)
    head: list[str] = []  # what came before the first test: the engine's banner, a parse error of the runner
    between: list[str] = []  # what came between two tests (the runner's drain, TODO T.15): no test's
    current = None
    body: list[str] = []
    done: list[str] = []
    results = []
    leaks = []
    for line in lines:
        if line.startswith("@@shared begin "):
            current = line.split()[2]
            body = []
            continue
        if line.startswith("@@shared end ") and current is not None:
            words = line.split()
            _, _, name, code, seconds, objects = words[:6]
            errors, late = (int(w) if w.lstrip("-").isdigit() else 0 for w in (words[6:8] + ["0", "0"])[:2])
            (out / f"{name}.log").write_text("".join(head + body))
            mark = " TIMEOUT" if code == "124" else ""
            mark += f" errors={errors}" if errors > 0 else ""
            mark += f" late={late}" if late > 0 else ""
            results.append(f"{name} {code} {round(float(seconds))}s{mark}\n")
            leaks.append(f"{name} {objects} 0 0\n")
            done.append(name)
            current = None
            continue
        if current is not None:
            body.append(line)
        elif done:
            between.append(line)
        else:
            head.append(line)
    stopped = current
    if stopped is None:
        # Ended between tests, or before the first: the first not done is failed, with the whole log, if the
        # process did not end cleanly after the last.
        left = [n for n in names if n not in done]
        if left and (exit_code != 0 or not done):
            stopped = left[0]
            body = head
    if stopped is not None:
        code = exit_code if exit_code != 0 else 1
        mark = " TIMEOUT" if exit_code in (124, 137) else ""
        (out / f"{stopped}.log").write_text("".join(body if body is not head else head)
                                              + f"\nshared_split: the runner's process ended in this test (exit {exit_code})\n")
        results.append(f"{stopped} {code} 0s{mark}\n")
        done.append(stopped)
    if between:
        with open(out / "shared-between.log", "a") as f:
            f.writelines(between)
    with open(out / "results.txt", "a") as f:
        f.writelines(results)
    with open(out / "leaks.txt", "a") as f:
        f.writelines(leaks)
    left = [n for n in names if n not in done]
    list_path.write_text("".join(n + "\n" for n in left))
    return 0


if __name__ == "__main__":
    sys.exit(main())
