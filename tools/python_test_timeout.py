import multiprocessing
import os
import signal
import subprocess
import sys
import unittest
from contextlib import suppress


class NoSlot(unittest.SkipTest):
    def __init__(self, reason):
        super().__init__("NO SLOT: " + reason)


def run_godot(command, **kwargs):
    remaining, _ = signal.setitimer(signal.ITIMER_REAL, 0)
    try:
        return subprocess.run(command, **kwargs)
    finally:
        signal.setitimer(signal.ITIMER_REAL, remaining)


def run_module(module, limit):
    os.setsid()
    signal.signal(signal.SIGALRM, signal.SIG_DFL)
    signal.setitimer(signal.ITIMER_REAL, limit)
    result = unittest.main(module=None, argv=["unittest", "discover", "-s", "tests", "-p", module], exit=False).result
    if not result.wasSuccessful():
        sys.exit(1)
    if any(reason.startswith("NO SLOT: ") for _, reason in result.skipped):
        sys.exit(75)
    sys.exit(0 if result.testsRun or result.skipped else 5)


def main(module, limit):
    process = multiprocessing.get_context("fork").Process(target=run_module, args=(module, int(limit)))
    process.start()
    process.join()
    code = process.exitcode
    if code == -signal.SIGALRM:
        with suppress(ProcessLookupError):
            os.killpg(process.pid, signal.SIGKILL)
        return 124
    return 128 - code if code < 0 else code


if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:]))
