"""The bake's checks (bake/verification/checks.py) on a shipped world, before the bake that would run them (tools/preflight.py checks).
A check of LEFT_OUT is not asked, nor is one that asks for a file the world lacks. A red is excused, and named, only where the check read
a bake input that changed since the world's bake. LIMITS, the vocabulary (SHARED_FOLDERS) and what loading the world alone reads are
everyone's: they excuse nothing."""
from __future__ import annotations

import os

from bake import bake_inputs, needs
from bake.shared import paths as store_paths
from bake.shared import surface_resume
from bake.shared.common import PROJECT
from bake.shared.data_sums import parted
from bake.side_pieces import frame_land, frame_land_file, side_pieces_file
from bake.verification import checks
from bake.ways import way_records

LIMITS = ("data/count_bands.json", "data/verify_bands.json")
SHARED_FOLDERS = ("data/vocab",)
STORE = "judged against the bake's piece store, which a shipped world has not"
LEFT_OUT = {"door_secrets": STORE, "far_levels": STORE, "land_place": STORE, "layout_pieces": STORE,
            "manifest": "judges the bake's own record of its files, which this copy is not"}


def moved_inputs(record, map_path, project=PROJECT):
    """{path: its name} of every input the tree holds otherwise than bake `record` read it (bake/needs.py differences(), and the keyed
    tables it leaves to the steps' own records, bake_inputs.VIEWED), LIMITS apart."""
    now = needs.now(map_path, project)
    held = record.get("inputs") or {}
    names = {why[len("input "):] for _step, why in needs.differences(record, now) if why.startswith("input ")}
    names |= {name for name in bake_inputs.VIEWED if name in held and held[name] != now["inputs"].get(name)}
    moved = {os.path.abspath(os.path.join(project, name)): name for name in names - set(LIMITS) if not name.startswith("arg:")}
    if "arg:map" in names:
        moved[os.path.abspath(map_path)] = "the map"
    return moved


def layout_changes(world):
    """What tools/preflight.py layout_changes() says, of the files the checks read and the side stage does not."""
    changes = []
    pieces = os.path.join(world, "side_pieces.bin")
    if os.path.exists(pieces):
        schema = side_pieces_file.read_header(pieces).get("schema")
        if schema != side_pieces_file.SCHEMA:
            changes.append("side_pieces.bin of schema %r (this code's side stage writes %d)" % (schema, side_pieces_file.SCHEMA))
    ways = way_records.path_in(world)
    if os.path.exists(ways):
        schema = store_paths.read_json(ways).get("schema")
        if schema != way_records.SCHEMA:
            changes.append("%s of schema %r (this code's way steps write %d)" % (way_records.NAME, schema, way_records.SCHEMA))
    land = os.path.join(world, "frame_land.bin")
    if os.path.exists(land):
        with open(land, "rb") as handle:
            head = frame_land_file.split(handle.read())[0]
        for key, now in (("schema", frame_land.SCHEMA), ("water_rules", frame_land.WATER_RULES)):
            if head.get(key) != now:
                changes.append("frame_land.bin of %s %r (this code's side stage writes %d)" % (key, head.get(key), now))
    return changes


def _files(made):
    """The files a recording names, opened or held in memory, a part of a table by its table."""
    return {(parted(path) or (path,))[0] for _kind, path in [*made.reads, *made.rows()]}


def shared_inputs(folder):
    with surface_resume.making("shipped world", callers=False) as (made, _record):
        checks._World(folder).world()
    return _files(made)


def _own(moved, shared):
    folders = tuple(os.path.join(PROJECT, folder) + os.sep for folder in SHARED_FOLDERS)
    return {path: name for path, name in moved.items() if path not in shared and not path.startswith(folders)}


class Shipped(checks.Present):
    """Present for one stage, keeping by name what held, what is red (its failing lines), what was not judged (why) and what is red but
    excused (why, its first failing line)."""

    def __init__(self, absent, moved, stage):
        super().__init__(absent, (), stage=stage)
        self.moved, self.held, self.red, self.left, self.excused = moved, [], {}, {}, {}

    def run(self, name, fn, records, code=""):
        if name in LEFT_OUT:
            self.left[name] = LEFT_OUT[name]
            return
        asked, raised = set(), []

        def watched():
            with surface_resume.making("shipped %s" % name, callers=False) as (made, _record):
                try:
                    fn()
                except Exception as error:
                    raised.append(error)
            asked.update(_files(made))
            if raised:
                raise raised[0]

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
        changed = sorted({n for path, n in self.moved.items() for read in asked if read == path or read.startswith(path + os.sep)})
        if changed:
            del records[first:]
            self.excused[name] = ("%s changed since the world's bake" % ", ".join(changed), red[0])
        else:
            self.red[name] = red


def judge(folder, absent, moved):
    """(names that held, {red check: its lines}, {check not judged: why}, {check red but excused: (why, its line)}) of every stage's
    checks on `folder`."""
    held, red, left, excused = [], {}, {}, {}
    moved = _own(moved, shared_inputs(folder))
    for stage in checks.STAGES:
        pieces = Shipped(absent, moved, stage)
        checks.verify_fine(folder, pieces=pieces)
        pieces.done()
        held += pieces.held
        red.update(pieces.red)
        left.update(pieces.left)
        excused.update(pieces.excused)
    return held, red, left, excused
