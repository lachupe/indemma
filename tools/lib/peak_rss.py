#!/usr/bin/env python3
"""Run a command under supervision and optionally record its children's largest resident set in KB.

    python3 -I tools/lib/peak_rss.py OUT -- COMMAND...

An empty OUT skips the memory record. Interruptions stop the command's entire process tree, including descendants
which start a separate process group or session. The supervisor reaps adopted descendants before returning.
"""
from __future__ import annotations

import ctypes
import os
import resource
import signal
import sys
import time
from contextlib import suppress

PR_SET_CHILD_SUBREAPER = 36
STOP_GRACE_S = 30
STOP_SIGNALS = {signal.SIGTERM, signal.SIGINT, signal.SIGHUP}
WAIT_SIGNALS = STOP_SIGNALS | {signal.SIGCHLD}


def identity(pid: int) -> tuple[int, int] | None:
    try:
        with open(f"/proc/{pid}/stat", "rb") as handle:
            fields = handle.read().rsplit(b") ", 1)[1].split()
        return int(fields[1]), int(fields[19])
    except (OSError, IndexError, ValueError):
        return None


def children(pid: int) -> set[int]:
    found = set()
    with suppress(OSError):
        for task in os.listdir(f"/proc/{pid}/task"):
            with suppress(OSError), open(f"/proc/{pid}/task/{task}/children", encoding="ascii") as handle:
                found.update(map(int, handle.read().split()))
    return found


def descendants() -> dict[int, int]:
    root = os.getpid()
    pending = [root]
    found = {}
    while pending:
        parent = pending.pop()
        for pid in children(parent):
            if pid != root and pid not in found and (info := identity(pid)) and info[0] == parent:
                found[pid] = info[1]
                pending.append(pid)
    return found


def still_descendant(pid: int, started: int) -> bool:
    info = identity(pid)
    if not info or info[1] != started:
        return False
    while info[0] > 1:
        if info[0] == os.getpid():
            return True
        parent = identity(info[0])
        if not parent or parent[1] > info[1]:
            return False
        info = parent
    return False


def stop_descendants() -> None:
    deadline = time.monotonic() + STOP_GRACE_S
    signalled = set()
    while True:
        try:
            while os.waitpid(-1, os.WNOHANG)[0]:
                pass
        except ChildProcessError:
            return
        number = signal.SIGTERM if time.monotonic() < deadline else signal.SIGKILL
        for pid, started in descendants().items():
            key = (pid, started, number)
            if key in signalled:
                continue
            try:
                fd = os.pidfd_open(pid)
            except ProcessLookupError:
                continue
            try:
                if still_descendant(pid, started):
                    signal.pidfd_send_signal(fd, number)
                    signalled.add(key)
            except ProcessLookupError:
                pass
            finally:
                os.close(fd)
        signal.sigtimedwait(WAIT_SIGNALS, 0.05)


def wait_command(child: int) -> int:
    while True:
        received = signal.sigwaitinfo(WAIT_SIGNALS).si_signo
        if received in STOP_SIGNALS:
            stop_descendants()
            return 128 + received
        while True:
            pid, status = os.waitpid(-1, os.WNOHANG)
            if not pid:
                break
            if pid == child:
                stopping = signal.sigpending() & STOP_SIGNALS
                if stopping:
                    stop_descendants()
                    return 128 + min(stopping)
                return os.waitstatus_to_exitcode(status)


def main(argv: list[str]) -> int:
    if len(argv) < 4 or argv[2] != "--":
        sys.stderr.write("usage: peak_rss.py OUT -- COMMAND...\n")
        return 2
    out, command = argv[1], argv[3:]
    mask = signal.pthread_sigmask(signal.SIG_BLOCK, WAIT_SIGNALS)
    for number in WAIT_SIGNALS:
        signal.signal(number, signal.SIG_DFL)
    libc = ctypes.CDLL(None, use_errno=True)
    if libc.prctl(PR_SET_CHILD_SUBREAPER, 1, 0, 0, 0):
        raise OSError(ctypes.get_errno(), "could not become a child subreaper")
    child = os.fork()
    if child == 0:
        signal.pthread_sigmask(signal.SIG_SETMASK, mask - WAIT_SIGNALS)
        try:
            os.execvp(command[0], command)
        except OSError as error:
            sys.stderr.write(f"peak_rss.py: cannot run {command[0]}: {error}\n")
        os._exit(127)

    code = wait_command(child)
    peak = resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss
    if out and (code != 127 or peak):
        with suppress(OSError), open(out, "w", encoding="ascii") as handle:
            handle.write(f"{peak}\n")
    return 128 - code if code < 0 else code


if __name__ == "__main__":
    sys.exit(main(sys.argv))
