#!/usr/bin/env python3
"""Run a command and write the most memory any process of it held (PERF.51 slot rule B).

    python3 -I tools/lib/peak_rss.py OUT -- COMMAND...

OUT gets one number: the largest resident set, in KB, that the command or any process it waited for reached (the
kernel's ru_maxrss of the child, which takes in its waited-for descendants: tools/godot_slot.sh's timeout, run.sh and
the Godot under them). tools/godot_slot.sh writes it as `peak=` (MB) on the command's line in godot-slots/runs.log, so
what a kind of Godot really takes can be read from the log (tools/slot_peaks.py), and godot_slot.sh charges each command
its own measured peak (bake/shared/slot_charge.py). A signal this process gets is passed to the command; the exit code is the command's (128 + N
when a signal ended it). Nothing is written when the command could not be started.
"""
from __future__ import annotations

import os
import signal
import sys


def main(argv: list[str]) -> int:
    if len(argv) < 4 or argv[2] != "--":
        sys.stderr.write("usage: peak_rss.py OUT -- COMMAND...\n")
        return 2
    out, command = argv[1], argv[3:]
    child = os.fork()
    if child == 0:
        try:
            os.execvp(command[0], command)
        except OSError as error:
            sys.stderr.write(f"peak_rss.py: cannot run {command[0]}: {error}\n")
        os._exit(127)

    def forward(number: int, _frame: object) -> None:
        try:
            os.kill(child, number)
        except ProcessLookupError:
            pass

    for number in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
        signal.signal(number, forward)
    _pid, status, usage = os.wait4(child, 0)
    code = os.waitstatus_to_exitcode(status)
    if code == 127 and usage.ru_maxrss == 0:
        return code
    try:
        with open(out, "w", encoding="ascii") as handle:
            handle.write(f"{usage.ru_maxrss}\n")
    except OSError:
        pass
    return 128 - code if code < 0 else code


if __name__ == "__main__":
    sys.exit(main(sys.argv))
