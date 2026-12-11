#!/usr/bin/env python3
"""Run a test's command with its output to LOG, and stop it at once when it runs away.

    python3 tools/lib/log_guard.py LOG -- COMMAND...

The output (stdout and stderr together) goes to LOG as it comes. The command is stopped, every process under it but
godot_slot.sh killed so that the slot is given back and recorded, and the exit code is 141 (RUNAWAY) when:
  - a line says "Stack overflow" (an endless recursion: GDScript logs it and goes on recursing, 2026-12-09 hunt);
  - more than LOG_GUARD_RATE_MB (32) were written within LOG_GUARD_WINDOW_S (10) seconds;
  - the log passed TEST_LOG_CAP_MB (512) in all.
The reason is the log's last line. Otherwise the exit code is the command's.
"""
import collections
import os
import signal
import subprocess
import sys
import time

OVERFLOW = b"Stack overflow"
RUNAWAY = 141


def descendants(root):
    children = collections.defaultdict(list)
    for entry in os.listdir("/proc"):
        if not entry.isdigit():
            continue
        try:
            with open(f"/proc/{entry}/stat", "rb") as f:
                stat = f.read()
        except OSError:
            continue
        ppid = int(stat[stat.rindex(b")") + 2:].split()[1])
        children[ppid].append(int(entry))
    found, todo = [], [root]
    while todo:
        pid = todo.pop()
        found.append(pid)
        todo.extend(children.get(pid, []))
    return found


def is_slot(pid):
    try:
        with open(f"/proc/{pid}/cmdline", "rb") as f:
            return b"godot_slot.sh" in f.read()
    except OSError:
        return True


def stop(root):
    frozen = set()
    while True:
        found = [pid for pid in descendants(root) if pid not in frozen and not is_slot(pid)]
        if not found:
            break
        for pid in found:
            try:
                os.kill(pid, signal.SIGSTOP)
            except OSError:
                pass
            frozen.add(pid)
    for pid in frozen:
        try:
            os.kill(pid, signal.SIGKILL)
        except OSError:
            pass


def main(argv):
    if len(argv) < 3 or argv[1] != "--":
        print(__doc__, file=sys.stderr)
        return 2
    log_path, command = argv[0], argv[2:]
    rate = float(os.environ.get("LOG_GUARD_RATE_MB", "32")) * 1024 * 1024
    window = float(os.environ.get("LOG_GUARD_WINDOW_S", "10"))
    cap = float(os.environ.get("TEST_LOG_CAP_MB", "512")) * 1024 * 1024
    child = subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    written = 0
    recent = collections.deque()
    recent_bytes = 0
    reason = ""
    with open(log_path, "wb") as log:
        for line in child.stdout:
            log.write(line)
            now = time.monotonic()
            written += len(line)
            recent.append((now, len(line)))
            recent_bytes += len(line)
            while recent and now - recent[0][0] > window:
                recent_bytes -= recent.popleft()[1]
            if OVERFLOW in line:
                reason = "a stack overflow (endless recursion)"
            elif recent_bytes > rate:
                reason = "over %d MB of output within %d s" % (rate // 1048576, window)
            elif written > cap:
                reason = "over %d MB of output" % (cap // 1048576)
            if reason:
                log.flush()
                stop(child.pid)
                break
        if reason:
            for _ in child.stdout:
                pass
            log.write(("\nrun_all.sh: RUNAWAY: stopped at %s\n" % reason).encode())
    child.stdout.close()
    code = child.wait()
    return RUNAWAY if reason else code


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
