"""The trial passes' floor shifts, kept by what the passes read and the code they run (BAKE.10 step 3).

Step 5h (bake/land/heights_step.py) first runs two trial passes, read..land and the rooms' floors stamped, whose only output is what the land did
to the floors; then the real pass, allowing for it. This module keeps that as JSON bytes under store_paths.cache("bake-story") and hands them
back when the key matches: a hit skips both passes. MUME_BAKE_CALL_CACHE=off keeps nothing and reads nothing back.

The key (surface_resume.key_parts(), so a miss names the parts that changed, as the stamp's):
- `value passes`: how many trial passes made the shifts;
- `value inputs`: the sums (bake/bake_inputs.py input_sums()) of the handed files a pass reads (the arguments naming one: the map, Arda);
  the checkout's own data files count through the recorded reads kept beside the entry (below);
- `value objects`: the sums of the compiled landform objects, which step 5h makes in its scratch folder before the passes: the recorded reads leave
  that folder out, and the code that makes them runs before the record opens;
- `value area_masks`, `value pieces`: the pieces of the steps before that a pass reads, the settle input among them;
- `value knobs`: manifest.knobs() (the environment that can change what a bake makes), and the Python and numpy versions;
- `code <file>`: each file under tools/ the passes really ran, recorded (bake/shared/code_ran.py: a file whose function started during a pass, the kernels native.library() loaded), closed by the
  import rule (the record's Run.hand_up()); a cache a pass hits hands over the code of its making (code_ran.saw()). The list is kept with each entry
  (its parts' names) and a lookup hashes those files as they are now: an edit that makes a pass run a new file is itself an edit of a recorded one.
  Not the runner (bake/folders.json `runner`: manifest.py and the rest of the machinery, which shape no shift; no record holds it, ADR 0324).
Beside the key, the entry keeps the data files the passes and the process before them read (bake/shared/reads.py data_fingerprint(): the
process's own recording, and the passes' with the files that came from an import or from memory, surface_resume.making()); lookup() reads it back only while every one reads the same: the one rule for the data a pass reads,
its forked workers' reads included (bake/shared/reads.py Recording's spool). A pass's forked workers are recorded too (code_ran: their files through the record's spool), and a height window read back from the store
(bake/land/solve_regions.py) hands the record the files its solve ran (code_ran.saw()); a window read back from a piece that holds no such list is solved again."""
from __future__ import annotations

import glob
import json
import math
import os
import pickle

from bake.shared import code_ran, common

ROOTS = code_ran.ROOTS
LABEL = "story shifts"
KEEP = 4


PASS_STAGES = ("read", "fit", "solve", "land", "fine_field")

OWN = ("bake/shared/story_cache.py",)


def cache_dir():
    """The cache folder, or None with MUME_BAKE_CALL_CACHE=off."""
    if common.env("MUME_BAKE_CALL_CACHE") == "off":
        return None
    from bake.shared import paths as store_paths
    return store_paths.cache("bake-story")


def code_of(closed, root=ROOTS):
    """The key's code files (paths under `root`, sorted): `closed` (a record's files closed by the import rule, Run.hand_up()) and this module,
    without the runner."""
    root = tuple(os.path.realpath(base) for base in code_ran.roots(root))
    under = tuple(base + os.sep for base in root)
    files = set(closed)
    files.update(code_ran.path_of(p, root) for p in OWN)
    return sorted(p for p in files if p.startswith(under) and p not in code_ran.runner_files())


def input_sums(arguments, project=None):
    """{input: sum} of the files the bake was handed (the ARGUMENT_INPUTS named in `arguments` that a pass reads, by their bytes,
    wherever the release put them). The checkout's own data files count through the passes' recorded reads
    (store()'s `made_reads`), not here."""
    from bake.shared import manifest
    from bake import bake_inputs
    project = project or manifest.PROJECT
    early = {k: v for k, v in (arguments or {}).items() if bake_inputs.ARGUMENT_INPUTS.get(k) in PASS_STAGES}
    return bake_inputs.input_sums(early, project, names=())


def _area_mask_hashes():
    from bake.shared.store import NoStore, Store, store_path
    try:
        store = Store(store_path(), create=False)
    except NoStore:
        return []
    try:
        return [(key, bytes(h).hex()) for _kind, key, h in store.reader().hashes(("area_mask",))]
    finally:
        store.close()


def base_parts(passes, arguments, settle, objects, environ=None, project=None):
    """The key's parts but its code: the label, the versions, the passes, the inputs and the knobs."""
    from bake.shared import step_pieces
    from bake.shared import manifest, surface_resume
    pieces = step_pieces.kinds_digest((step_pieces.TERRAIN_FACT, step_pieces.TERRAIN_FACT_AREA, step_pieces.RELIEF, step_pieces.FACT))
    pieces["settle_input"] = step_pieces.digest(settle)
    values = {"passes": passes,
              "inputs": input_sums(arguments, project),
              "objects": objects,
              "area_masks": _area_mask_hashes(),
              "pieces": pieces,
              "knobs": manifest.knobs(environ)}
    return surface_resume.key_parts(LABEL, values)


def code_parts(files, root=ROOTS):
    """{"code <file>": sum} of `files` (paths under `root`) as code_ran.sums() reads them; a missing file counts as such."""
    return {"code " + name: held for name, held in code_ran.sums(files, root).items()}


def _entries(folder):
    """[(key, parts)] of the kept entries, newest first."""
    out = []
    for path in sorted(glob.glob(os.path.join(folder, "*.parts.json")), key=os.path.getmtime, reverse=True):
        key = os.path.basename(path)[:-len(".parts.json")]
        if not all(os.path.exists(os.path.join(folder, key + end)) for end in (".pkl", ".reads.json")):
            continue
        try:
            with open(path) as handle:
                parts = json.load(handle)
            if isinstance(parts, dict) and all(isinstance(v, str) for v in parts.values()):
                out.append((key, parts))
        except (OSError, ValueError):
            continue
    return out


def _read(folder, key):
    """The recorded reads and shift bytes, or None for a damaged or stale entry."""
    from bake.shared import reads
    try:
        with open(os.path.join(folder, key + ".reads.json")) as handle:
            made = json.load(handle)
        if not isinstance(made, list) or not all(
                isinstance(row, list) and len(row) == 3 and row[0] in ("f", "s", "l", "v")
                and all(isinstance(value, str) for value in row) for row in made):
            return None
        if not reads.unchanged(made):
            return None
        with open(os.path.join(folder, key + ".pkl"), "rb") as handle:
            entry = pickle.load(handle)
        if not isinstance(entry, dict) or not isinstance(entry.get("shifts"), bytes):
            return None
        shifts = json.loads(entry["shifts"])
        if not isinstance(shifts, dict) or not all(type(v) in (int, float) and math.isfinite(v) for v in shifts.values()):
            return None
    except (OSError, ValueError, TypeError, EOFError, pickle.UnpicklingError, AttributeError, ImportError, IndexError, OverflowError):
        return None
    return made, entry["shifts"]


def lookup(folder, base, root=ROOTS):
    """(key, shifts bytes) of the entry whose key the tree has now (each entry's code files hashed as they are now; on a hit they and the files the
    passes read join the records running, code_ran.saw() and reads.hand_on()), or (None, parts)
    with the parts as the newest entry's code list makes them (for the miss's log)."""
    from bake.shared import reads, surface_resume
    newest = None
    for key, kept in _entries(folder):
        files = [code_ran.path_of(name[len("code "):], root) for name in kept if name.startswith("code ")]
        parts = dict(base, **code_parts(files, root))
        newest = newest or parts
        if kept == parts and surface_resume.key_of_parts(parts) == key and (cached := _read(folder, key)):
            made, shifts = cached
            code_ran.saw([os.path.realpath(path) for path in files])
            reads.hand_on(made)
            return key, shifts
    return None, newest if newest is not None else dict(base)


def store(folder, base, closed, shifts, made_reads, root=ROOTS):
    """Keep `shifts` (bytes) under the key of `base` and the code of `closed` (code_of()), with the files the passes read
    (`made_reads`: bake/shared/reads.py data_fingerprint()), which lookup() checks; returns (key, number of code files)."""
    from bake.shared import surface_resume
    files = code_of(closed, root)
    parts = dict(base, **code_parts(files, root))
    key = surface_resume.key_of_parts(parts)
    surface_resume.save(folder, key, {"shifts": shifts}, parts, made_reads, keep=KEEP)
    return key, len(files)


def kept_shifts(arguments, settle, objects, passes, run, log):
    """The floor shifts the last of the trial passes `passes` leaves, {room: shift}: each pass run by `run(name, the shifts of the pass before)`
    (None for the first), or, where the key matches, read back with none of them run. `arguments`: the arguments naming an input as step 5h
    resolved them; `settle`: the settle input the passes read; `objects`: the sums of the compiled landform objects they read
    (bake/land/landform_field.py sums())."""
    from bake.shared import reads, surface_resume
    folder = cache_dir()
    base = base_parts(len(passes), arguments, settle, objects) if folder else None
    if folder:
        key, found = lookup(folder, base)
        if key is not None:
            log("the trial passes: their shifts read back from the story cache (%s, the same inputs and code; %d passes skipped)" % (key[:12], len(passes)))
            return json.loads(found)
        log("  story cache: no shifts kept under this key; %s" % surface_resume.changed(folder, found))
    shifts = None
    with surface_resume.making("story") as (passes_read, record):
        for name in passes:
            log("%s (keeps nothing but what the land did to the floors)" % name)
            shifts = run(name, shifts)
    if folder:
        key, count = store(folder, base, record.hand_up(), json.dumps(shifts, separators=(",", ":")).encode("utf-8"), reads.data_fingerprint(passes_read))
        log("  story cache: the shifts kept (%s, %d code files run by the passes)" % (key[:12], count))
    return shifts
