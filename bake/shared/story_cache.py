"""The story passes' floor shifts, kept by what the passes read and the code they run (BAKE.10 step 3).

`world_bake.py --story-passes N` (a release's stage 1: N = 3) first runs N-1 story passes, read..fine_field with the surface off, whose
only output is the rooms' floor shifts (a JSON file, --story-shifts-out), then the bake proper allowing for them. A pass stops at the
rooms' floors (bake/land/fine_stage.py fine_stamp() "floors_only": no mountains, no fine grid; about 55 s, the solve most of it). An edit of
the surface, the water, the planes, the paint, the manifest or verify cannot change the shifts. This module keeps the shifts file's bytes under store_paths.cache("bake-story") and hands them back when the key
matches: a hit skips both passes; `world_bake.py --story-check` runs them anyway and compares the bytes.

The key (parts(), surface_resume.key_parts(), so a miss names the parts that changed, as the stamp's):
- `value arguments`: the bake's arguments but those naming an input file (hashed by content below) and those that only say where
  output, scratch, keeps or snapshots go, or how many workers run (NOT_SHAPING);
- `value inputs`: the sums (bake/bake_inputs.py input_sums()) of the handed files a pass reads (the arguments naming one: the map, Arda,
  the readings' facts, the settle file, ...), and the shifts file a first pass starts from (--story-shifts); the checkout's own data
  files count through the recorded reads kept beside the entry (below);
- `value knobs`: manifest.knobs() (the environment that can change what a bake makes), and the Python and numpy versions;
- `code <file>`: each file under tools/ the passes really ran, recorded (bake/shared/code_ran.py: a file whose function started during a pass, the kernels native.library() loaded), closed by the
  import rule (the record's Run.hand_up()); a cache a pass hits hands over the code of its making (code_ran.saw()). The list is kept with each entry
  (its parts' names) and a lookup hashes those files as they are now: an edit that makes a pass run a new file is itself an edit of a recorded one.
  Not the runner (bake/folders.json `runner`: manifest.py and the rest of the machinery, which shape no shift; no record holds it, ADR 0324).
Beside the key, the entry keeps the data files the passes and the process before them read (bake/shared/reads.py data_fingerprint(): the
process's own recording from its imports on, and the passes'); lookup() reads it back only while every one reads the same: the one rule for the data a pass reads,
its forked workers' reads included (bake/shared/reads.py Recording's spool). A pass's forked workers are recorded too (code_ran: their files through the record's spool), and a height window read back from the store
(bake/land/solve_regions.py) hands the record the files its solve ran (code_ran.saw()); a window read back from a piece that holds no such list is solved again."""
from __future__ import annotations

import glob
import json
import os
import pickle

from bake.shared import code_ran

ROOTS = code_ran.ROOTS
LABEL = "story shifts"
KEEP = 4


NOT_SHAPING = ("out", "preview", "table", "surface_dump", "surface_cache", "surface_workers", "snapshots",
               "snapshot_label", "snapshot_run", "from_stage", "force", "status", "manifest_only", "story_shifts",
               "story_shifts_out", "story_shifts_only", "story_cache", "story_check", "tile_pieces")

PASS_STAGES = ("read", "fit", "solve", "land", "fine_field")

OWN = ("bake/shared/story_cache.py",)


def cache_dir(value=None):
    """The cache folder: `value` (world_bake.py --story-cache) when given, None for "off", else store_paths.cache("bake-story")."""
    if value == "off":
        return None
    if value:
        return value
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


def arguments_of(args):
    """The arguments of the key's `value arguments` part: the bake's but NOT_SHAPING and those naming an input (hashed by content)."""
    from bake import bake_inputs
    return {k: v for k, v in sorted(vars(args).items()) if k not in NOT_SHAPING and k not in bake_inputs.ARGUMENT_INPUTS}


def input_sums(arguments, shifts_file=None, project=None):
    """{input: sum} of the files the bake was handed (the ARGUMENT_INPUTS named in `arguments` that a pass reads, by their bytes,
    wherever the release put them), and --story-shifts' file. The checkout's own data files count through the passes' recorded reads
    (store()'s `made_reads`), not here."""
    from bake.shared import manifest
    from bake import bake_inputs
    project = project or manifest.PROJECT
    early = {k: v for k, v in (arguments or {}).items() if bake_inputs.ARGUMENT_INPUTS.get(k) in PASS_STAGES}
    sums = {k: v for k, v in bake_inputs.input_sums(early, project).items() if k.startswith("arg:")}
    if shifts_file:
        sums["story_shifts"] = manifest.file_sha(shifts_file) if os.path.exists(shifts_file) else "missing"
    return sums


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


def base_parts(args, arguments, environ=None, project=None, settle=None):
    """The key's parts but its code: the label, the versions, the arguments, the inputs and the knobs."""
    from bake.shared import step_pieces
    from bake.shared import manifest, surface_resume
    pieces = step_pieces.kinds_digest((step_pieces.TERRAIN_FACT, step_pieces.TERRAIN_FACT_AREA, step_pieces.RELIEF, step_pieces.FACT))
    pieces["settle_input"] = None if settle is None else step_pieces.digest(settle)
    values = {"passes": args.story_passes - 1, "arguments": arguments_of(args),
              "inputs": input_sums(arguments, getattr(args, "story_shifts", None), project),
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
        if not os.path.exists(os.path.join(folder, key + ".pkl")):
            continue
        try:
            with open(path) as handle:
                out.append((key, json.load(handle)))
        except (OSError, ValueError):
            continue
    return out


def _reads_hold(folder, key):
    """Whether every file the passes of entry `key` read (save()'s reads) reads the same now."""
    from bake.shared import reads
    path = os.path.join(folder, key + ".reads.json")
    if not os.path.exists(path):
        return True
    with open(path) as handle:
        return reads.unchanged(json.load(handle))


def lookup(folder, base, root=ROOTS):
    """(key, shifts bytes) of the entry whose key the tree has now (each entry's code files hashed as they are now; on a hit they join the records
    running, code_ran.saw()), or (None, parts)
    with the parts as the newest entry's code list makes them (for the miss's log)."""
    from bake.shared import surface_resume
    newest = None
    for key, kept in _entries(folder):
        files = [code_ran.path_of(name[len("code "):], root) for name in kept if name.startswith("code ")]
        parts = dict(base, **code_parts(files, root))
        newest = newest or parts
        if surface_resume.key_of_parts(parts) == key and _reads_hold(folder, key):
            with open(os.path.join(folder, key + ".pkl"), "rb") as handle:
                shifts = pickle.load(handle)["shifts"]
            code_ran.saw([os.path.realpath(path) for path in files])
            return key, shifts
    return None, newest if newest is not None else dict(base)


def store(folder, base, closed, shifts, root=ROOTS, made_reads=None):
    """Keep `shifts` (bytes) under the key of `base` and the code of `closed` (code_of()), with the files the passes read
    (`made_reads`: bake/shared/reads.py data_fingerprint()), which lookup() checks; returns (key, number of code files)."""
    from bake.shared import surface_resume
    files = code_of(closed, root)
    parts = dict(base, **code_parts(files, root))
    key = surface_resume.key_of_parts(parts)
    surface_resume.save(folder, key, {"shifts": shifts}, parts, keep=KEEP, reads=made_reads)
    return key, len(files)


def run_passes(args, kept, made, main, arguments, log, settle=None):
    """The N-1 story passes of world_bake.py --story-passes N (each `main` (world_bake.main()) in this process, `kept` its argv), or
    their shifts read back from the cache when the key matches (a hit skips them; --story-check runs them and compares the bytes).
    `arguments`: the input-naming arguments as the bake resolved them (world_bake.manifest_arguments()); `made`: the bake's scratch
    folders, removed when it ends; `settle`: the settle input the passes read (bake/room_rules/settle_input.py; None without one). Returns (the last pass's shifts file, an exit code or 0)."""
    from bake.shared import paths as store_paths
    from bake.shared import surface_resume
    folder = cache_dir(args.story_cache)
    base = base_parts(args, arguments, settle=settle) if folder else None
    kept_key, found = lookup(folder, base) if folder else (None, None)
    if kept_key is not None and not args.story_check:
        made.append(store_paths.scratch_dir("bake-shifts-"))
        shifts_file = os.path.join(made[-1], "shifts.json")
        with open(shifts_file, "wb") as handle:
            handle.write(found)
        log("story passes: the shifts read back from the story cache (%s, the same inputs, arguments and code; %d passes skipped)"
            % (kept_key[:12], args.story_passes - 1))
        return shifts_file, 0
    if folder and kept_key is None:
        log("  story cache: no shifts kept under this key; %s" % surface_resume.changed(folder, found))
    from bake.shared import reads
    shifts_file = args.story_shifts
    with code_ran.span("story") as record, reads.recording() as passes_read:
        for number in range(args.story_passes - 1):
            made.append(store_paths.scratch_dir("bake-shifts-"))
            trial = os.path.join(made[-1], "shifts.json")
            log("story pass %d of %d (writes nothing but the floor shifts)" % (number + 1, args.story_passes))
            code = main(kept + ["--story-shifts-out", trial, "--story-shifts-only"] + (["--story-shifts", shifts_file] if shifts_file else []))
            if code:
                return shifts_file, code
            shifts_file = trial
    with open(shifts_file, "rb") as handle:
        shifts = handle.read()
    if kept_key is not None:
        same = shifts == found
        log("story cache check: the passes' shifts %s the kept ones (%s)" % ("are byte-identical to" if same else "DIFFER from", kept_key[:12]))
        return shifts_file, 0 if same else 1
    if folder:
        key, count = store(folder, base, record.hand_up(), shifts, made_reads=reads.data_fingerprint(passes_read))
        log("  story cache: the shifts kept (%s, %d code files run by the passes)" % (key[:12], count))
    return shifts_file, 0
