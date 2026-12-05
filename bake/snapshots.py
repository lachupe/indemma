"""The bake's stage snapshots (agent-efficiency plan C, FEAT.94): what each stage of world_bake.py leaves, kept in a run folder so that
a fix loop reruns only the stages after the one it changes, and a land fault is placed at the stage that made it.

`world_bake.py --snapshots` writes, into <storage>/bake-runs/<when>-<label>/ (MUME_BAKE_RUNS moves it):
- run.json: the command line, the commit, the inputs' sums (bake/manifest.py), the snapshots in order;
- NN-<stage>/ after each stage: summary.json (stage, seconds, the fields it set and their sizes, the height field's shape and range),
  height.npz (the stage's height field: Arda's level after fit, the prior after solve, the coarse land after land, the fine grid
  after fine_field, write and planes) and ctx.pkl (the BakeContext without its args and fine grid; not after planes). The write
  snapshot also keeps world/, the written folder as the planes stage found it; the fine_field one the surface's inputs
  (surface_inputs.pkl), which the planes stage reads;
- NN-<stage>.<point>/: a probe inside a stage (probe() below: summary.json and height.npz only, not resumable).

`world_bake.py --from-stage=NAME [--snapshot-run=DIR]` loads the snapshot of the stage before NAME (from DIR, else the newest run that
has it) and runs NAME and the stages after it; with --snapshots the new run links the snapshots it starts from. The new command line
should be the old one: the restored context holds what the old flags made; summary differences are logged, not refused.
bake/stage_bisect.py runs the land checks on each snapshot. Runs beyond BAKE_SNAPSHOT_KEEP (machine.conf, default 3) are
pruned, oldest first, never one a kept run links to (through any number of runs in between) nor one the keep folder's state.json or
state.json.running names (FIX.680; bake/snapshot_retention.py, outside the code keys). This module is in them: Pixels feeds the
terrain reading and the restart loads its contexts.

Nothing here changes what the bake makes: snapshots only read the context (a bake with them is byte-identical to one without,
docs/current/bake-pipeline.md "Stage snapshots").
"""
from __future__ import annotations

import datetime
import json
import os
import pickle
import shutil
import subprocess
import sys
import time
import types

import numpy as np

from bake import paths as store_paths
from bake.common import env
# the runs' folder and their retention (NO_BYTES: an edit of retention starts no stage); kept here by name for the callers
from bake.snapshot_retention import (STATE_FILES, keep_count, named_runs, needed_runs, parents, prune,  # noqa: F401
                                     resumable, runs, runs_root)

# the stages world_bake.py runs, in order (STAGES); --from-stage takes any but the first
ORDER = ("read", "fit", "solve", "land", "fine_field", "write", "planes")
SKIP_FIELDS = ("args", "fine")      # the new run's own flags; the fine grid goes to height.npz
ACTIVE = None                       # the run of this process (probe() writes into it)


def stage_name(function):
    return function.__name__[:-len("_stage")] if function.__name__.endswith("_stage") else function.__name__


# --- the context's pickle: the solve's closures (laid(), blended()) kept by their code's place and their cells' values

def _local_code(module, qualname):
    """The code object of the local function `qualname` (outer.<locals>.inner...) of `module`."""
    parts = qualname.split(".<locals>.")
    code = getattr(sys.modules[module], parts[0]).__code__
    for name in parts[1:]:
        code = next(c for c in code.co_consts if isinstance(c, types.CodeType) and c.co_name == name)
    return code


def _rebuild_local(module, qualname, cells, defaults, kwdefaults):
    code = _local_code(module, qualname)
    function = types.FunctionType(code, sys.modules[module].__dict__, code.co_name, defaults,
                                  tuple(types.CellType(value) for value in cells))
    function.__kwdefaults__ = kwdefaults
    function.__qualname__ = qualname
    return function


class _Pickler(pickle.Pickler):
    def reducer_override(self, obj):
        if isinstance(obj, types.FunctionType) and "<locals>" in obj.__qualname__:
            if obj.__name__ == "<lambda>":
                raise pickle.PicklingError("a lambda in the bake's context (%s) cannot be kept; name it" % obj.__qualname__)
            return _rebuild_local, (obj.__module__, obj.__qualname__, tuple(c.cell_contents for c in obj.__closure__ or ()),
                                    obj.__defaults__, obj.__kwdefaults__)
        return NotImplemented


def save_ctx(ctx, path):
    fields = {name: getattr(ctx, name) for name in ctx.__dataclass_fields__ if name not in SKIP_FIELDS}
    base = fields["stage_marks"][0][1]
    fields["stage_marks"] = [(name, at - base) for name, at in fields["stage_marks"]]
    fields["started"] = time.time() - fields["started"]           # seconds since the bake began
    with open(path + ".part", "wb") as handle:
        _Pickler(handle, protocol=5).dump(fields)
    os.replace(path + ".part", path)


def load_ctx(cls, args, folder):
    """The BakeContext of a snapshot folder with this run's `args`; the clock moved on so world.json's timings stay the stages' own."""
    with open(os.path.join(folder, "ctx.pkl"), "rb") as handle:
        fields = pickle.load(handle)
    elapsed = fields["stage_marks"][-1][1]
    now = time.monotonic()
    fields["stage_marks"] = [(name, now - elapsed + at) for name, at in fields["stage_marks"]]
    fields["started"] = time.time() - fields["started"]
    ctx = cls(args)
    for name, value in fields.items():
        setattr(ctx, name, value)
    field = os.path.join(folder, "height.npz")
    if "fine" in ctx.__dataclass_fields__ and os.path.exists(field):
        with np.load(field) as data:
            if "fine" in data:
                ctx.fine = data["fine"]
    return ctx


def stored_first_solve(run_path):
    """The first solve's heights ({room: height}, on the grid) an earlier bake's solve snapshot in the run folder `run_path` holds, for the
    incremental first solve (world_bake --heights-incremental, solver.local_solve()); None when it has none."""
    folder = Run.open(run_path).folder("solve")
    if folder is None:
        return None
    with open(os.path.join(folder, "ctx.pkl"), "rb") as handle:
        fields = pickle.load(handle)
    return (fields.get("solve") or {}).get("first_solve")


class Pixels:
    """An image's pixel access (image.load()) that a snapshot can keep: it pickles as the image and reads the same values."""

    def __init__(self, image):
        self.image = image
        self.access = image.load()

    def __getitem__(self, key):
        return self.access[key]

    def __getstate__(self):
        return {"image": self.image}

    def __setstate__(self, state):
        self.__init__(state["image"])


# --- the height field of a stage

def _array(value, rows=None, width=None):
    if value is None:
        return None
    if hasattr(value, "mode") and hasattr(value, "size"):             # a PIL image
        return np.asarray(value)
    array = np.asarray(value)
    if array.ndim == 1 and rows and width and array.size == rows * width:
        array = array.reshape(rows, width)
    return array


def field_of(ctx, stage):
    """(key, array) of the height field `stage` left: the fine grid where there is one, else the coarse land, the prior, Arda's level."""
    if stage == "planes":
        from bake.world_io import WorldFolder
        return "fine", WorldFolder(ctx.args.out).fine
    if getattr(ctx, "fine", None) is not None:
        return "fine", np.asarray(ctx.fine)
    if getattr(ctx, "surface", None) is not None:
        return "land", _array(ctx.surface, ctx.rows, ctx.width).astype(np.float32)
    if getattr(ctx, "prior", None) is not None:
        return "prior", _array(ctx.prior, ctx.rows, ctx.width).astype(np.float32)
    if getattr(ctx, "arda", None) is not None and isinstance(ctx.arda, dict) and ctx.arda.get("level") is not None:
        return "arda_level", _array(ctx.arda["level"])
    return None, None


def _field_summary(key, array):
    if array is None:
        return None
    values = array.astype(np.float32)
    return {"key": key, "shape": list(array.shape), "dtype": str(array.dtype), "min": round(float(values.min()), 3),
            "max": round(float(values.max()), 3), "mean": round(float(values.mean()), 4)}


def _size(value):
    try:
        return len(value)
    except TypeError:
        return None


class Run:
    """One bake's run folder."""

    def __init__(self, path, record):
        self.path, self.record = path, record
        self.seen = {}
        self.clock = (time.monotonic(), _cpu())

    def _cores(self):
        """Wall and CPU seconds (this process and its reaped workers) since the last snapshot, and their ratio: the cores used."""
        wall, cpu = time.monotonic() - self.clock[0], _cpu() - self.clock[1]
        return {"wall": round(wall, 1), "cpu": round(cpu, 1), "cores": round(cpu / wall, 2) if wall > 0 else None}

    @classmethod
    def new(cls, argv, label=None, parent=None, upto=None, inputs=None):
        root = runs_root()
        os.makedirs(root, exist_ok=True)
        when = datetime.datetime.now().strftime("%Y%m%d-%H%M%S")
        name = "%s-%s" % (when, label or "bake")
        path = os.path.join(root, name)
        suffix = 1
        while os.path.exists(path):
            suffix += 1
            path = os.path.join(root, "%s-%d" % (name, suffix))
        os.makedirs(path)
        record = {"schema": 1, "argv": list(argv), "commit": _commit(), "made": when, "from": None, "snapshots": []}
        if inputs is not None:
            record["inputs"] = inputs          # the inputs' sums (bake/manifest.py input_sums()): --from-stage holds them (BAKE.2)
        run = cls(path, record)
        if parent is not None:
            # the snapshots this run starts from: links into the parent's folder
            record["from"] = {"run": parent.path, "stage": upto}
            for entry in parent.record["snapshots"]:
                os.symlink(os.path.join(parent.path, entry["folder"]), os.path.join(path, entry["folder"]))
                record["snapshots"].append(dict(entry, linked=True))
                if entry["name"] == upto:
                    break
        run.save()
        return run

    @classmethod
    def open(cls, path):
        with open(os.path.join(path, "run.json")) as handle:
            return cls(path, json.load(handle))

    def save(self):
        with open(os.path.join(self.path, "run.json.part"), "w") as handle:
            json.dump(self.record, handle, indent=1)
            handle.write("\n")
        os.replace(os.path.join(self.path, "run.json.part"), os.path.join(self.path, "run.json"))

    def folder(self, name):
        for entry in self.record["snapshots"]:
            if entry["name"] == name:
                return os.path.join(self.path, entry["folder"])
        return None

    def _new_folder(self, name):
        folder = "%02d-%s" % (len(self.record["snapshots"]), name)
        os.makedirs(os.path.join(self.path, folder))
        return folder

    def stage(self, ctx, name, seconds):
        """The snapshot after stage `name` (it took `seconds`)."""
        cores = self._cores()
        began = time.monotonic()
        folder = self._new_folder(name)
        where = os.path.join(self.path, folder)
        key, array = field_of(ctx, name)
        if array is not None:
            np.savez(os.path.join(where, "height.npz"), **{"fine" if key == "fine" else key: array})
        fields = {}
        for field in ctx.__dataclass_fields__:
            value = getattr(ctx, field)
            if field not in SKIP_FIELDS and value is not None and field not in self.seen:
                self.seen[field] = True
                fields[field] = _size(value)
        resumable = name != "planes"
        if resumable:
            save_ctx(ctx, os.path.join(where, "ctx.pkl"))
        if name == "fine_field" and ctx.planes_dump and os.path.exists(ctx.planes_dump):
            shutil.copy2(ctx.planes_dump, os.path.join(where, "surface_inputs.pkl"))
        if name == "write":
            shutil.copytree(ctx.args.out, os.path.join(where, "world"), symlinks=True)
        summary = {"stage": name, "seconds": round(seconds, 1), "elapsed": round(time.time() - ctx.started, 1),
                   "fields_set": fields, "field": _field_summary(key, array), "resumable": resumable,
                   "since_last_snapshot": cores, "snapshot_seconds": round(time.monotonic() - began, 1)}
        self.clock = (time.monotonic(), _cpu())
        with open(os.path.join(where, "summary.json"), "w") as handle:
            json.dump(summary, handle, indent=1)
            handle.write("\n")
        self.record["snapshots"].append({"name": name, "folder": folder, "kind": "stage", "seconds": summary["seconds"]})
        self.save()
        return summary

    def probe(self, name, fine, note=None, extra=None):
        cores = self._cores()
        began = time.monotonic()
        folder = self._new_folder(name)
        array = np.asarray(fine).astype(np.float16)
        np.savez(os.path.join(self.path, folder, "height.npz"), fine=array, **(extra or {}))
        summary = {"stage": name.split(".")[0], "probe": name, "note": note, "field": _field_summary("fine", array),
                   "extra": sorted(extra or ()),
                   "resumable": False, "since_last_snapshot": cores, "snapshot_seconds": round(time.monotonic() - began, 1)}
        self.clock = (time.monotonic(), _cpu())
        with open(os.path.join(self.path, folder, "summary.json"), "w") as handle:
            json.dump(summary, handle, indent=1)
            handle.write("\n")
        self.record["snapshots"].append({"name": name, "folder": folder, "kind": "probe"})
        self.save()


def probe(name, fine, note=None, extra=None):
    """A height field inside a stage, kept when this process bakes with --snapshots (a no-op else): `name` is "<stage>.<point>".
    `extra`: {name: array} saved beside it in height.npz (a pass's other inputs, for a replay: the mouths' canyon parts and water)."""
    if ACTIVE is not None:
        ACTIVE.probe(name, fine, note, extra)


def _cpu():
    t = os.times()
    return t.user + t.system + t.children_user + t.children_system


def _commit():
    try:
        return subprocess.run(["git", "rev-parse", "HEAD"], cwd=os.path.dirname(os.path.abspath(__file__)), capture_output=True,
                              text=True, check=True).stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        return None


def find(stage, run_path=None):
    """The run that has a resumable snapshot of `stage`: `run_path`, else the newest run that has one."""
    for path in ([run_path] if run_path else reversed(runs())):
        if resumable(path, stage):
            return Run.open(path)
    return None


def probe_world(name, world, note=None):
    """probe() of the fine grid a world folder holds now (the planes stage's passes write it between them)."""
    if ACTIVE is None:
        return
    from bake.world_io import as_folder
    ACTIVE.probe(name, as_folder(world).fine, note)


RUN_FLAGS = ("--snapshots", "--snapshot-label", "--out", "--from-stage", "--snapshot-run", "--surface-dump", "--surface-resume", "--preview")


def same_flags(argv):
    """A command line without the flags that may differ between a snapshot's run and one from it."""
    kept, skip = [], False
    for token in argv:
        if skip:
            skip = False
        elif token in RUN_FLAGS:
            skip = token != "--snapshots"
        elif not token.startswith(tuple(flag + "=" for flag in RUN_FLAGS)):
            kept.append(token)
    return kept
