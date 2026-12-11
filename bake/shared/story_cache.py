"""The story passes' floor shifts, kept by the inputs they read and the code they run.

A hit skips the trial passes of world_bake.py. The key includes the normalized landforms handed
to the solve, the bake arguments and inputs, and the code observed during the passes. Each
entry contains its key parts, data fingerprint, and shifts. Lookup checks all three together.
"""
from __future__ import annotations

import glob
import json
import os
import pickle
import tempfile

from bake.shared import code_ran, solve_runtime

ROOTS = code_ran.ROOTS
LABEL = "story shifts"
KEEP = 4


NOT_SHAPING = ("out", "preview", "table", "census", "surface_dump", "surface_cache", "surface_workers", "snapshots",
               "snapshot_label", "snapshot_run", "from_stage", "force", "status", "manifest_only", "story_shifts",
               "story_shifts_out", "story_shifts_only", "story_cache", "story_check", "tile_pieces")

PASS_STAGES = ("read", "fit", "solve", "land", "fine_field")

def cache_dir(value=None):
    """The cache folder: `value` (world_bake.py --story-cache) when given, None for "off", else store_paths.cache("bake-story")."""
    if value == "off":
        return None
    if value:
        return value
    from bake.shared import paths as store_paths
    return store_paths.cache("bake-story")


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


def base_parts(args, arguments, environ=None, project=None, *, landforms, runtime=None):
    """The key's parts but its code: the label, the versions, the arguments, the inputs and the knobs."""
    from bake.shared import manifest, surface_resume
    values = {"passes": args.story_passes - 1, "arguments": arguments_of(args),
              "inputs": input_sums(arguments, getattr(args, "story_shifts", None), project),
              "landforms": landforms, "knobs": manifest.knobs(environ)}
    runtime = solve_runtime.capture() if runtime is None else runtime
    values["runtime"] = runtime.key
    return surface_resume.key_parts(LABEL, values)


ENTRY_SUFFIX = ".story.pkl"


def _entry_paths(folder):
    def modified(path):
        try:
            return os.path.getmtime(path)
        except OSError:
            return 0
    return sorted(glob.glob(os.path.join(folder, "*" + ENTRY_SUFFIX)), key=modified, reverse=True)


def _entries(folder):
    from bake.shared import reads, surface_resume
    for path in _entry_paths(folder):
        try:
            with open(path, "rb") as handle:
                entry = pickle.load(handle)
        except (OSError, EOFError, pickle.UnpicklingError):
            continue
        if not isinstance(entry, tuple) or len(entry) != 3:
            continue
        parts, fingerprint, shifts = entry
        if not isinstance(parts, dict) or not all(isinstance(k, str) and isinstance(v, str) for k, v in parts.items()):
            continue
        if not isinstance(shifts, bytes) or not reads.valid_fingerprint(fingerprint):
            continue
        key = surface_resume.key_of_parts(parts)
        if os.path.basename(path) == key + ENTRY_SUFFIX:
            yield key, parts, fingerprint, shifts


def lookup(folder, base, root=ROOTS, *, paths=None):
    from bake.shared import reads, surface_resume
    newest = None
    for key, kept, fingerprint, shifts in _entries(folder):
        recorded = {name[len("code "):]: value for name, value in kept.items() if name.startswith("code ")}
        files = [code_ran.path_of(name, root) for name in recorded]
        parts = dict(base, **{"code " + name: value for name, value in code_ran.sums(files, root).items()})
        if newest is None:
            newest = key, kept, parts
        if recorded and surface_resume.key_of_parts(parts) == key and reads.unchanged(fingerprint, paths) and code_ran.hit(recorded, root):
            return key, shifts
    return None, newest


def store(folder, base, recorded, shifts, *, made_reads):
    from bake.shared import reads, surface_resume
    if not reads.valid_fingerprint(made_reads):
        raise ValueError("story entries require a read fingerprint")
    if not recorded or any(row[2] == reads.REWRITTEN for row in made_reads):
        return None
    parts = dict(base, **{"code " + name: value for name, value in recorded.items()})
    key = surface_resume.key_of_parts(parts)
    os.makedirs(folder, exist_ok=True)
    surface_resume.sweep_parts(folder)
    fd, partial = tempfile.mkstemp(suffix=".%d.part" % os.getpid(), dir=folder)
    try:
        with os.fdopen(fd, "wb") as handle:
            pickle.dump((parts, made_reads, shifts), handle, protocol=pickle.HIGHEST_PROTOCOL)
        os.replace(partial, os.path.join(folder, key + ENTRY_SUFFIX))
    finally:
        if os.path.exists(partial):
            os.remove(partial)
    for old in _entry_paths(folder)[KEEP:]:
        try:
            os.remove(old)
        except FileNotFoundError:
            pass
    return key, len(recorded)


def _miss_reason(newest):
    if newest is None:
        return "nothing kept before"
    key, kept, parts = newest
    changed = sorted(name for name in set(kept) | set(parts) if kept.get(name) != parts.get(name))
    return "changed since %s: %s" % (key[:12], ", ".join(changed) or "recorded reads")


def run_passes(args, kept, made, main, arguments, log, *, landforms, keyed_paths=(), root=ROOTS):
    """The N-1 story passes of world_bake.py --story-passes N (each `main` (world_bake.main()) in this process, `kept` its argv), or
    their shifts read back from the cache when the key matches (a hit skips them; --story-check runs them and compares the bytes).
    `arguments`: the input-naming arguments as the bake resolved them (world_bake.manifest_arguments()); `made`: the bake's scratch
    folders, removed when it ends. Returns (the last pass's shifts file, an exit code or 0)."""
    from bake.shared import paths as store_paths, reads

    def shifts_destination():
        folder = store_paths.scratch_dir("bake-shifts-")
        made.append(folder)
        reads.output(folder)
        return os.path.join(folder, "shifts.json")

    folder = cache_dir(args.story_cache)
    runtime = solve_runtime.capture() if folder else None
    base = base_parts(args, arguments, landforms=landforms, runtime=runtime) if folder else None
    paths = {"arg:" + name: os.path.abspath(path) for name, path in (arguments or {}).items() if path}
    paths["out"] = os.path.abspath(args.out)
    if args.story_shifts:
        paths["story_shifts"] = os.path.abspath(args.story_shifts)
    kept_key, found = lookup(folder, base, root, paths=paths) if runtime is not None and runtime.complete else (None, None)
    if kept_key is not None and not args.story_check:
        shifts_file = shifts_destination()
        with open(shifts_file, "wb") as handle:
            handle.write(found)
        log("story passes: the shifts read back from the story cache (%s, the same inputs, arguments and code; %d passes skipped)"
            % (kept_key[:12], args.story_passes - 1))
        return shifts_file, 0
    if folder and kept_key is None:
        log("  story cache: no shifts kept under this key; %s" % _miss_reason(found))
    shifts_file = args.story_shifts
    with code_ran.span("story", root, runtime=runtime) as record, reads.recording(strict=bool(folder)) as passes_read:
        for number in range(args.story_passes - 1):
            trial = shifts_destination()
            log("story pass %d of %d (writes nothing but the floor shifts)" % (number + 1, args.story_passes))
            code = main(kept + ["--story-shifts-out", trial, "--story-shifts-only"] + (["--story-shifts", shifts_file] if shifts_file else []),
                        landforms=landforms)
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
        if runtime != solve_runtime.capture():
            record.reject("solve runtime changed")
        recorded = record.code()
        fingerprint = reads.data_fingerprint(passes_read, leave=[folder, *keyed_paths], names={path: name for name, path in paths.items()})
        entry = store(folder, base, recorded, shifts, made_reads=fingerprint)
        if entry is None:
            names = ", ".join(sorted({os.path.basename(path) for path in record.unseen})) or "unverified reads or code"
            log("  story cache: incomplete dependency evidence (%s): nothing kept" % names)
        else:
            key, count = entry
            log("  story cache: the shifts kept (%s, %d code files run by the passes)" % (key[:12], count))
    return shifts_file, 0
