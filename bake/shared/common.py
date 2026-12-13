"""The bake's shared core (docs/tasks/optimize/PLAN.md B1): the log, the project's paths, the terrain sets, JSON, digests and the FLOW order.

Moved verbatim from tools/world_bake.py, which re-exports every name (world_bake.log ...)."""
from __future__ import annotations

import collections
import hashlib
import os
import time
import zlib

import numpy as np

from bake.shared import vocab  # data/vocab/*.json (ARCH.6)

PROJECT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TOOLS = os.path.join(PROJECT, "tools")

OUTDOOR = {"FIELD", "FOREST", "HILLS", "MOUNTAINS", "ROAD", "BRUSH", "SHALLOW", "WATER", "RAPIDS"}
ENCLOSED = set(vocab.terrain("enclosed"))
ENCLOSED_TERRAIN = set(vocab.terrain("enclosed_terrain"))
WATER_TERRAINS = vocab.terrain("water")    # the bake's terrains of water (terrain_kinds.json; the client's adds UNDERWATER)
WATERY = set(WATER_TERRAINS)
COMPASS = {"north", "south", "east", "west"}


def log(message):
    print(message, flush=True)


PR_SET_PDEATHSIG = 1


def die_with_parent(signum, parent):
    """This process gets `signum` the moment its parent `parent` (a pid) ends, however it ends (Linux prctl PR_SET_PDEATHSIG), and ends at
    once when that parent is gone already: a bake step and its pool's workers never outlive the process that started them."""
    import ctypes
    libc = ctypes.CDLL(None, use_errno=True)
    if libc.prctl(PR_SET_PDEATHSIG, signum, 0, 0, 0) != 0:
        raise OSError(ctypes.get_errno(), "prctl(PR_SET_PDEATHSIG) failed")
    if os.getppid() != parent:
        os._exit(1)


def cpu_seconds():
    """CPU seconds (user + system) of this process, of the children it reaped and of every descendant still alive (the surface's and the planes
    tiles' forked workers, which a pool reaps only when it closes): from /proc on Linux, else os.times() (this process and reaped children only).
    A part's CPU over its wall seconds is the number of cores it kept busy (the clock lines' "x3.1"; FEAT.223 measure)."""
    try:
        return _tree_ticks(os.getpid(), True) / _TICKS
    except (OSError, ValueError, IndexError):
        t = os.times()
        return t.user + t.system + t.children_user + t.children_system


_TICKS = os.sysconf("SC_CLK_TCK") if hasattr(os, "sysconf") else 100


def _tree_ticks(pid, top=False):
    """utime + stime + cutime + cstime of `pid` and of its live descendants, in clock ticks (a child that ended counts in its parent's cutime once
    reaped; a live child's own reaped children in its cutime). A child that ends while it is read counts 0 this time."""
    with open("/proc/%d/stat" % pid) as handle:
        fields = handle.read().rsplit(")", 1)[1].split()
    total = int(fields[11]) + int(fields[12]) + int(fields[13]) + int(fields[14])
    for task in os.listdir("/proc/%d/task" % pid):
        try:
            with open("/proc/%d/task/%s/children" % (pid, task)) as handle:
                children = handle.read().split()
        except OSError:
            if top:
                raise
            continue
        for child in children:
            try:
                total += _tree_ticks(int(child))
            except (OSError, ValueError, IndexError):
                pass
    return total


class Clock:
    """A stage's parts timed as DURATIONS (seconds a part took, not the time since the stage began): lap(name) closes the part that began at the
    last lap (or at the clock's making); a name lapped twice adds up. line(title) is the one log line of the stage's parts, the format of every
    timing line the bake prints: "  clock <title>: a 1.2s, b 31.5s x3.4, total 32.7s x3.3" (FEAT.207 job 0); "x3.4" is the cores the part kept
    busy (cpu_seconds() over wall seconds), shown for a part of a second or more."""

    def __init__(self):
        self.parts = {}
        self.cpu = {}
        self._at = self._began = time.monotonic()
        self._cpu_at = self._cpu_began = cpu_seconds()

    def lap(self, name):
        now, cpu = time.monotonic(), cpu_seconds()
        self.parts[name] = round(self.parts.get(name, 0.0) + now - self._at, 1)
        self.cpu[name] = self.cpu.get(name, 0.0) + cpu - self._cpu_at
        self._at, self._cpu_at = now, cpu

    def line(self, title):
        return durations_line(title, self.parts, round(time.monotonic() - self._began, 1), self.cpu, cpu_seconds() - self._cpu_began)


class CpuLaps:
    """The CPU seconds of contiguous parts a stage times on its own (a dict of seconds, as the surface's `timing`): lap(name) gives `name` the CPU
    used since the last lap (or the making); `cpu` is the {name: CPU seconds} durations_line() reads."""

    def __init__(self, cpu=None):
        self.cpu = dict(cpu or {})
        self._at = cpu_seconds()

    def lap(self, name):
        now = cpu_seconds()
        self.cpu[name] = self.cpu.get(name, 0.0) + now - self._at
        self._at = now


def cores(seconds, cpu):
    """" x3.1": the cores a part of `seconds` wall kept busy with `cpu` CPU seconds; "" under a second of wall or with no CPU known."""
    if cpu is None or not isinstance(seconds, (int, float)) or seconds < 1.0:
        return ""
    return " x%.1f" % (max(cpu, 0.0) / seconds)


def durations_line(title, parts, total=None, cpu=None, total_cpu=None):
    """"  clock <title>: a 1.2s, b 31.5s x3.0[, total 32.7s x2.9]" from {part: seconds} (and {part: CPU seconds}, the cores shown); a part that is
    not a number of seconds is left out."""
    cpu = cpu or {}
    shown = ["%s %.1fs%s" % (name, seconds, cores(seconds, cpu.get(name))) for name, seconds in parts.items()
             if isinstance(seconds, (int, float)) and not isinstance(seconds, bool)]
    if total is not None:
        shown.append("total %.1fs%s" % (total, cores(total, total_cpu)))
    return "  clock %s: %s" % (title, ", ".join(shown) or "no parts")


# =============================================================================================================================
# The environment (BAKE.9): the one reader
# =============================================================================================================================
KNOB_PREFIXES = ("PF_", "BAKE_", "MUME_BAKE_")     # the names a bake reads from the shell: debug paths, off switches, stage plumbing


def env(name, default=None):
    """The value of the environment's `name` (a PF_, BAKE_ or MUME_BAKE_ name), else `default`. The only reader of these names in the
    bake's code (tests/test_bake_knobs.py parses every module for another), so manifest.knobs() records every one a bake can see."""
    if not name.startswith(KNOB_PREFIXES):
        raise ValueError("%s is no bake knob (prefixes %s)" % (name, ", ".join(KNOB_PREFIXES)))
    return os.environ.get(name, default)


def knobs(names, environ=None):
    """{name: value} of the `names` set in the environment (`environ`, else the process's), for the manifest and run.json."""
    environ = os.environ if environ is None else environ
    return {name: environ[name] for name in names if name in environ}


def f16_at_least(value):
    """The smallest float16 not under `value` (a floor is float16: rounding to the nearest could leave a statement 0.03 short)."""
    f = np.float16(value)
    if float(f) < value:
        f = np.nextafter(f, np.float16(np.inf))
    return float(f)


def f16_at_most(value):
    f = np.float16(value)
    if float(f) > value:
        f = np.nextafter(f, np.float16(-np.inf))
    return float(f)


def f16(x):
    """`x` (array) rounded to float16 and back to float32."""
    return np.asarray(x, np.float32).astype(np.float16).astype(np.float32)


def is_deck(plate):
    """Whether a surface.json plate is a dock's deck (a deck over water, no land plate): kind "deck", its `f` the deck's top. Until the planes stage
    ends (water_verdict.decks()) the surface stage's plate carries the dock's top in `deck`, its `f` the room's land."""
    return plate.get("kind") == "deck" or "deck" in plate


def f16_down(x):
    """The float16 value at or under x (array)."""
    x = np.asarray(x, np.float32)
    y = f16(x)
    over = y > x
    if np.any(over):
        y = np.where(over, np.nextafter(y.astype(np.float16), np.float16(-np.inf)).astype(np.float32), y)
    return y


def f16_up(x):
    """The float16 value at or over x (array)."""
    x = np.asarray(x, np.float32)
    y = f16(x)
    under = y < x
    if np.any(under):
        y = np.where(under, np.nextafter(y.astype(np.float16), np.float16(np.inf)).astype(np.float32), y)
    return y


class UnionFind:
    """Disjoint sets of hashable ids; the root of a set is its least id (by `key`, for ids that sort as strings but mean numbers)."""

    def __init__(self, key=None):
        self.parent = {}
        self.key = key

    def find(self, a):
        self.parent.setdefault(a, a)
        while self.parent[a] != a:
            self.parent[a] = self.parent[self.parent[a]]
            a = self.parent[a]
        return a

    def join(self, a, b):
        ra, rb = self.find(a), self.find(b)
        if ra != rb:
            self.parent[max(ra, rb, key=self.key)] = min(ra, rb, key=self.key)


def write_deflated(path, data):
    with open(path, "wb") as handle:
        handle.write(zlib.compress(data, 9))


def sha256_of(path):
    from bake.shared import map_seed
    return map_seed.file_digest(path, "sha256")


def sha1_of(path):
    from bake.shared import map_seed
    return map_seed.file_digest(path, "sha1")


def flow_order(flows):
    """The rooms of the FLOW exits from the springs down: each after every room upstream of it. Returns (the order,
    the rooms left out of it because the exits run in a ring)."""
    downstream = collections.defaultdict(list)
    waiting = collections.Counter()
    rooms_of = set()
    for up, down in flows:
        downstream[up].append(down)
        waiting[down] += 1
        rooms_of.update((up, down))
    order = sorted((i for i in rooms_of if not waiting[i]), key=int)
    at = 0
    while at < len(order):
        for down in downstream[order[at]]:
            waiting[down] -= 1
            if not waiting[down]:
                order.append(down)
        at += 1
    return order, sorted((i for i in rooms_of if waiting[i] > 0), key=int)
