"""A height window kept from one bake to the next: a window always prepares its problem (bake/land/solve_prepare.py) and is solved again only where
a value of the problem moved or the code or the files of the solve did.

A kept window holds `sums` (window_sums(): one sum per field of the problem, and those of what decides bits beside it), `solved` (what
window_solve.solve() gave, before completed() put the rest of the map in), `code_set` (the files that ran inside solve() alone) and `reads` (the
files its making used: word lists and the recipe, read when their modules were imported; a file solve() itself opens joins them by itself). A
piece without all four is none. Whatever is read back goes through completed() with this bake's map beside it, as a solve does."""
from __future__ import annotations

import dataclasses
import hashlib
import os
import pickle
import struct
import time
from typing import NamedTuple

import numpy as np

from bake.land import window_solve
from bake.land.held import Asked, Held
from bake.shared import code_ran, manifest, native, reads, store, surface_resume
from bake.shared.common import PROJECT

CHECKOUT = "checkout"
PATHS = {CHECKOUT: PROJECT}
BY_PART = ("heights", "layer", "readings", "land", "story")
HELD = ("sums", "solved", "reads", "code_set")


def value_bytes(value):
    """`value` in the one form a sum is taken of; no two values share one. Every part says its kind and its length: a whole number, a float (its
    eight bytes, so -0.0 is not 0.0) and a numpy number are three kinds, a tuple is no list. Members of a set are sorted by their bytes, and so
    are the entries of an Asked, which nothing can walk. A dict that can be walked keeps its order, for the solve's sums follow it. A Held also
    says which keys it knows to be absent. Any other kind of value is refused."""
    kind = type(value)
    if kind is str:
        data = value.encode("utf-8", "surrogatepass")
        return b"s%d:" % len(data) + data
    if kind is float:
        return b"f" + struct.pack(">d", value)
    if value is None or kind is bool:
        return {None: b"n", True: b"t", False: b"z"}[value]
    if kind is int:
        return b"i%d;" % value
    if kind is list or kind is tuple:
        return b"%s%d:" % (b"l" if kind is list else b"p", len(value)) + b"".join(map(value_bytes, value))
    if isinstance(value, (set, frozenset)):
        return b"u%d:" % len(value) + b"".join(sorted(map(value_bytes, value)))
    if isinstance(value, Held):
        entries = [value_bytes(key) + value_bytes(held) for key, held in value.entries()]
        asked = isinstance(value, Asked)
        return b"%s%d:" % (b"a" if asked else b"h", len(entries)) + b"".join(sorted(entries) if asked else entries) + value_bytes(value.absent)
    if isinstance(value, dict):
        return b"d%d:" % len(value) + b"".join(value_bytes(key) + value_bytes(held) for key, held in value.items())
    if isinstance(value, (np.ndarray, np.generic)) and not value.dtype.hasobject:
        return (b"g" if isinstance(value, np.generic) else b"y") + value_bytes(repr(value.dtype)) + value_bytes(value.shape) + value.tobytes()
    raise TypeError("a height window's problem holds a %s, which has no form of its own" % kind.__name__)


def _sum(value):
    return hashlib.sha256(value_bytes(value)).hexdigest()


def problem_sums(problem):
    """{field: its sum} of every field of a window's Problem; of a field of BY_PART one sum per entry (`story.needs`) and one of the entries' names."""
    sums = {}
    for field in dataclasses.fields(problem):
        value = getattr(problem, field.name)
        if field.name not in BY_PART or value is None:
            sums[field.name] = _sum(value)
            continue
        parts = value._asdict() if isinstance(value, tuple) else dict(value.items())
        sums[field.name] = _sum(list(parts))
        sums.update(("%s.%s" % (field.name, name), _sum(part)) for name, part in parts.items())
    return sums


def kernel_running():
    """What sweeps the story in this process now: the C kernel by the file name of the library that is loaded, which native_cache makes of its
    source, its flags and the compiler's version, or the Python loop and why."""
    library = native.library("story_sweeps")
    return dict(native.kernel_status("story_sweeps"), library=os.path.basename(library._name) if library is not None else None)


def window_sums(problem):
    """All a window's solve hangs on but its code and its files: problem_sums(), and beside them the versions of Python and numpy, the switches
    that change what a bake makes, and what sweeps the story (kernel_running())."""
    return dict(problem_sums(problem), **{"python and numpy": _sum(code_ran.interpreter()), "switches": _sum(manifest.knobs()),
                                          "kernel": _sum(kernel_running())})


class Initial(NamedTuple):
    sums: dict
    code: dict
    files: list
    state: bytes


class Solved(NamedTuple):
    result: bytes
    code: dict
    files: list
    initial: Initial | None
    initial_reused: bool


def recorded_solve(problem, sums, initial=None, capture=False):
    names = dict(reads.step_names(), **{PROJECT: CHECKOUT})
    fresh = first = None
    if initial is not None or capture:
        key = {name: value for name, value in sums.items() if name != "shifts"}
        if initial is not None and not (initial.sums == key and initial.code and initial.files is not None
                                        and code_ran.unchanged(initial.code) and reads.unchanged(initial.files, PATHS)):
            initial = None
    with store.recording() as asked:
        if initial is not None:
            first = pickle.loads(initial.state)
        elif capture:
            with surface_resume.making("initial heights", callers=False) as (made, record):
                first = window_solve.initial(problem)
                code = record.code()
            fresh = Initial(key, code, made.fingerprint(names), pickle.dumps(first, protocol=pickle.HIGHEST_PROTOCOL))
        with surface_resume.making("height window", callers=False) as (made, record):
            used = initial or fresh
            if used is not None:
                code_ran.saw_set(used.code)
                reads.hand_on(used.files, PATHS)
                solved = window_solve.solve(problem, first)
            else:
                solved = window_solve.solve(problem)
            code = record.code()
        if used is not None:
            for name, digest in used.code.items():
                if code.get(name) != digest:
                    code[name] = code_ran.CHANGED
    kinds = sorted(asked.read | asked.written | asked.steps)
    if kinds:
        raise RuntimeError("a height window's solve asked the store for %s: what it takes stands in its problem" % ", ".join(kinds))
    return Solved(surface_resume.unshared(solved), code, made.fingerprint(names), fresh, initial is not None)


class Kept(NamedTuple):
    """A window as the store holds it. `why`: why it is not read back whatever its problem says ("" where only the problem decides)."""
    why: str
    sums: dict
    solved: bytes | None
    code_set: str | None
    hand_on: object


def kept(data, code_of):
    """The Kept of a piece's bytes `data` (None: no piece). `code_of(name)`: the code set the store holds under that name, None for none."""
    piece = pickle.loads(data) if data is not None else {}
    if any(piece.get(name) is None for name in HELD):
        return Kept("nothing kept", {}, None, None, None)
    recorded = code_of(piece["code_set"])
    changed = code_ran.changed_files(recorded) if recorded else []
    moved = [name for kind, name, seen in piece["reads"] if not reads.unchanged([[kind, name, seen]], PATHS)]

    def hand_on():
        reads.hand_on(piece["reads"], PATHS)
        code_ran.saw_set(recorded)

    why = "no code recorded" if not recorded else "code " + ", ".join(changed) if changed else "file " + ", ".join(moved) if moved else ""
    return Kept(why, piece["sums"], piece["solved"], piece["code_set"], hand_on)


class Window(NamedTuple):
    """One window of this pass: its payload; `piece` and `code` where it was solved, None where it was read back; `why` it was solved; `seconds`."""
    payload: dict
    piece: dict | None
    code: dict | None
    why: str
    seconds: dict
    initial: Initial | None
    initial_reused: bool


def window(prepare, completed, ctx, block, was, initial=None, capture=False):
    """The Window of `block`: prepared, compared with the Kept `was`, solved where they differ, and completed with the map beside it."""
    marks = [time.monotonic()]
    problem, beside = prepare(ctx, block)
    marks.append(time.monotonic())
    sums = window_sums(problem)
    marks.append(time.monotonic())
    moved = sorted(name for name in sums.keys() | was.sums.keys() if sums.get(name) != was.sums.get(name))
    piece = code = fresh = None
    reused = False
    solved, why = was.solved, ""
    if was.why or moved:
        solved, code, seen, fresh, reused = recorded_solve(problem, sums, initial, capture)
        piece = {"sums": sums, "solved": solved, "reads": seen}
        why = ", ".join(([was.why] if was.why else []) + (moved if was.sums else []))
    marks.append(time.monotonic())
    payload = completed(pickle.loads(solved), beside)
    seconds = {"prepared": marks[1] - marks[0], "compared": marks[2] - marks[1], "solved": marks[3] - marks[2]}
    return Window(payload, piece, code, why, seconds, fresh, reused)


def piece_bytes(piece, code_set):
    return surface_resume.unshared(dict(piece, code_set=code_set))
