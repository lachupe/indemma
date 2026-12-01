"""The retention of the bake's stage snapshot runs (FIX.680): where the runs live, which of them are kept, and the pruning of the rest.

Split from bake/snapshots.py (the Codex organisation review, 2026-11-28): this module only lists and deletes run folders beside a
bake and shapes no baked byte, so it is in manifest.NO_BYTES and an edit of it starts no stage. bake/snapshots.py itself (Pixels,
the context's pickle, the restart's loading) feeds the bake and stays in the code keys.
"""
from __future__ import annotations

import json
import os
import shutil

from bake import paths as store_paths
from bake.common import env


def runs_root():
    return env("MUME_BAKE_RUNS") or os.path.join(store_paths.storage(), "bake-runs")


def runs(root=None):
    """The run folders under `root`, oldest first."""
    root = root or runs_root()
    if not os.path.isdir(root):
        return []
    found = [os.path.join(root, name) for name in os.listdir(root) if os.path.exists(os.path.join(root, name, "run.json"))]
    return sorted(found, key=lambda path: (os.path.getmtime(os.path.join(path, "run.json")), path))


# the keep folder's files (bake/release.sh, bake/stale.py save_state) that name the runs of its verified release (state.json) and,
# while a release into it runs, of the release that run started from (state.json.running)
STATE_FILES = ("state.json", "state.json.running")


def named_runs(root):
    """The runs the keep folder holding `root` (its runs/ folder) names in its state files, as real paths."""
    named = set()
    for name in STATE_FILES:
        try:
            with open(os.path.join(os.path.dirname(os.path.abspath(root)), name)) as handle:
                state = json.load(handle)
        except (OSError, ValueError):
            continue
        for key in ("stage1", "stage2"):
            if isinstance(state, dict) and isinstance(state.get(key), str):
                named.add(os.path.realpath(state[key]))
    return named


def parents(path):
    """The runs `path` links into, one hop: a link to a snapshot that is itself a link names the run in between, not the last one
    (FIX.680: following the whole chain at once left that run unprotected; it was pruned and both kept runs' links dangled)."""
    found = set()
    try:
        names = os.listdir(path)
    except OSError:
        return found
    for name in names:
        link = os.path.join(path, name)
        if os.path.islink(link):
            target = os.path.normpath(os.path.join(path, os.readlink(link)))
            found.add(os.path.realpath(os.path.dirname(target)))
    return found


def needed_runs(starts):
    """`starts` and every run their links reach, hop by hop, as real paths."""
    needed, todo = set(), [os.path.realpath(p) for p in starts]
    while todo:
        path = todo.pop()
        if path not in needed:
            needed.add(path)
            todo.extend(parents(path) - needed)
    return needed


def prune(keep, root=None, say=print):
    """Removes the oldest runs beyond `keep`, never one a kept run or the keep folder's state files name, nor any run those link
    into, however many generations back (FIX.680)."""
    root = root or runs_root()
    found = runs(root)
    kept = found[-keep:] if keep > 0 else []
    needed = needed_runs(list(kept) + sorted(named_runs(root)))
    for path in found[:-keep] if keep > 0 else found:
        if os.path.realpath(path) in needed:
            continue
        shutil.rmtree(path, ignore_errors=True)
        say("snapshots: pruned %s" % os.path.basename(path))


def keep_count():
    value = store_paths.machine("BAKE_SNAPSHOT_KEEP", "")
    return int(value) if str(value).isdigit() else 3


def resumable(run_path, stage):
    """True when the run at `run_path` holds a snapshot of `stage` that --from-stage can start after: its folder is there and holds
    ctx.pkl. One check for snapshots.find() and the planner (bake/stale.py): the planner had accepted a run whose write/ctx.pkl was
    gone, which find() then refused (the Codex review, 2026-11-28)."""
    try:
        with open(os.path.join(run_path, "run.json")) as handle:
            record = json.load(handle)
    except (OSError, ValueError, TypeError):
        return False
    for entry in record.get("snapshots", []):
        if entry.get("name") == stage:
            return os.path.exists(os.path.join(run_path, entry["folder"], "ctx.pkl"))
    return False
