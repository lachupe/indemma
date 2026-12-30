"""The bake's checks (bake/verification/checks.py) on a shipped world, before the bake that would run them (tools/preflight.py checks).
A check of LEFT_OUT is not asked. A red is excused, and named, where the shipped world cannot answer: the check asked for a file the
world lacks, for a field its files do not hold, or read a bake input that changed since the world's bake. LIMITS are the checks' own
limits, never an excuse."""
from __future__ import annotations

import os

from bake import needs
from bake.shared import reads
from bake.shared.common import PROJECT
from bake.verification import checks

LIMITS = ("data/count_bands.json", "data/verify_bands.json")
STORE = "judged against the bake's piece store, which a shipped world has not"
LEFT_OUT = {"door_secrets": STORE, "far_levels": STORE, "land_place": STORE, "layout_pieces": STORE,
            "manifest": "judges the bake's own record of its files, which this copy is not"}


def moved_inputs(record, map_path, project=PROJECT):
    """{path: its name} of every input the tree holds otherwise than bake `record` read it (bake/needs.py differences()), LIMITS apart."""
    names = {why[len("input "):] for _step, why in needs.differences(record, needs.now(map_path, project)) if why.startswith("input ")}
    moved = {os.path.abspath(os.path.join(project, name)): name for name in names - set(LIMITS) if not name.startswith("arg:")}
    if "arg:map" in names:
        moved[os.path.abspath(map_path)] = "the map"
    return moved


class Shipped(checks.Present):
    """Present for one stage, keeping by name what held, what is red (its failing lines) and what was not judged (why)."""

    def __init__(self, absent, moved, stage):
        super().__init__(absent, (), stage=stage)
        self.moved, self.held, self.red, self.left = moved, [], {}, {}

    def run(self, name, fn, records, code=""):
        if name in LEFT_OUT:
            self.left[name] = LEFT_OUT[name]
            return
        asked, raised = set(), []

        def watched():
            with reads.recording() as made:
                try:
                    fn()
                except Exception as error:
                    raised.append(error)
                    raise
                finally:
                    asked.update(os.path.abspath(path) for _kind, path in made.reads)

        first = len(records)
        super().run(name, watched, records, code)
        if name not in self.ran:
            lost = sorted(n for n in self.absent if os.path.join(self.folder, n) in asked)
            self.left[name] = "the world lacks %s" % ", ".join(lost)
            return
        red = [row["line"] for row in records[first:] if not row["ok"]]
        if not red:
            self.held.append(name)
            return
        why = self.excuse(asked, raised)
        if why:
            del records[first:]
            self.left[name] = why
        else:
            self.red[name] = red

    def excuse(self, asked, raised):
        changed = sorted({name for path, name in self.moved.items() for read in asked if read == path or read.startswith(path + os.sep)})
        if changed:
            return "%s changed since the world's bake" % ", ".join(changed)
        if raised and isinstance(raised[0], KeyError):
            return "the world's files hold no %s" % raised[0]
        return ""


def judge(folder, absent, moved):
    """(names that held, {red check: its lines}, {check not judged: why}) of every stage's checks on `folder`."""
    held, red, left = [], {}, {}
    for stage in checks.STAGES:
        pieces = Shipped(absent, moved, stage)
        checks.verify_fine(folder, pieces=pieces)
        pieces.done()
        held += pieces.held
        red.update(pieces.red)
        left.update(pieces.left)
    return held, red, left
