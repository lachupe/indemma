import signal
import subprocess
import unittest


class NoSlot(unittest.SkipTest):
    def __init__(self, reason):
        super().__init__("NO SLOT: " + reason)


def run_godot(command, **kwargs):
    remaining, _ = signal.setitimer(signal.ITIMER_REAL, 0)
    try:
        return subprocess.run(command, **kwargs)
    finally:
        signal.setitimer(signal.ITIMER_REAL, remaining)
