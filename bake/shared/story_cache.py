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
- `code <file>`: each file under tools/ the passes really ran, recorded (Recorder, sys.monitoring PY_START: a file whose function or
  module body started during a pass), closed by the import rule (imported_owners(): a module a recorded module reads a value of, a
  constant or anything referenced at import time, counts too), with the C kernels beside bake/shared/native.py and the code graphs of the
  caches a pass may hit (IN_PASS_CACHES: a hit runs less code than the miss it replays). The list is kept with each entry (its parts'
  names) and a lookup hashes those files as they are now: an edit that makes a pass run a new file is itself an edit of a recorded one.
  Not the key's own machinery (KEY_MACHINERY: manifest.py, needs.py, which shape no shift).
Beside the key, the entry keeps the data files the passes and the process before them read (bake/shared/reads.py data_fingerprint(): the
process's own recording from its imports on, and the passes'); lookup() reads it back only while every one reads the same: the one rule for the data a pass reads,
its forked workers' reads included (bake/shared/reads.py Recording's spool). A pass's forked workers are recorded too (Recorder: their files through the record's spool), and a height window read back from the store
(bake/land/solve_regions.py) hands the record the files its solve ran (saw()). A record made while a pass ran code the record does not see is
not kept (unseen()): a window read back from a piece that holds no such list."""
from __future__ import annotations

import ast
import glob
import hashlib
import importlib.util
import inspect
import json
import os
import pickle
import sys
import tempfile
import types

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(os.path.dirname(HERE))
TOOLS = os.path.join(PROJECT, "tools")
ROOTS = (TOOLS, PROJECT)    # manifest.ROOTS: the bake's commands (tools/) and its package (the project's bake/)
LABEL = "story shifts"
KEEP = 4
# arguments that shape no shift: where outputs, scratch, keeps and snapshots go, the worker count, the passes' own plumbing, and the
# tiled steps' pieces (a story pass solves no surface and its first solve is cold: bake/shared/tile_keep.py, world_bake.py). The arguments naming an input are
# hashed by their content (bake_inputs.ARGUMENT_INPUTS) instead of their path.
NOT_SHAPING = ("out", "preview", "table", "census", "surface_dump", "surface_cache", "surface_workers", "snapshots",
               "snapshot_label", "snapshot_run", "from_stage", "force", "status", "manifest_only", "story_shifts",
               "story_shifts_out", "story_shifts_only", "story_cache", "story_check", "tile_pieces")
# the stages a story pass runs (snapshots.ORDER up to fine_field)
PASS_STAGES = ("read", "fit", "solve", "land", "fine_field")
# entry modules of the caches a pass may hit (a hit replays what their code made): their import graphs join the recorded code
IN_PASS_CACHES = ("bake.land.arda", "bake.land.arda_cache", "bake.shared.native_cache")
# the keys' machinery: run during a pass (the stamp's and the field's keys) but shapes no shift (PLAN slice C: not in any code key)
KEY_MACHINERY = ("bake/shared/manifest.py", "bake/needs.py")
# this module is the cache's code
OWN = ("bake/shared/story_cache.py",)


def cache_dir(value=None):
    """The cache folder: `value` (world_bake.py --story-cache) when given, None for "off", else store_paths.cache("bake-story")."""
    if value == "off":
        return None
    if value:
        return value
    from bake.shared import paths as store_paths
    return store_paths.cache("bake-story")


def _roots(root):
    return (root,) if isinstance(root, str) else tuple(root)


def _rel(path, root=ROOTS):
    """A code file's name: its path under the longest of `root` that holds it (as a code key names it)."""
    full = os.path.abspath(path)
    held = [os.path.abspath(base) for base in _roots(root) if full.startswith(os.path.abspath(base) + os.sep)]
    return os.path.relpath(full, max(held, key=len) if held else _roots(root)[0]).replace(os.sep, "/")


def _path(name, root=ROOTS):
    """The file of a code file's name (_rel()): under the first of `root` where it is."""
    for base in _roots(root):
        if os.path.exists(os.path.join(base, name)):
            return os.path.join(base, name)
    return os.path.join(_roots(root)[0], name)


# =============================================================================================================================
# The record: which files the passes run
# =============================================================================================================================
_UNSEEN = []
_RECORDING = []


def unseen(what):
    """A pass did `what` (said after "a pass"): code shaped its result that no Recorder sees, so a record running now is not kept."""
    if what not in _UNSEEN:
        _UNSEEN.append(what)


def files_now():
    """The code files the Recorder running in this process has seen so far (in a forked worker: its parent's at the fork and its own
    since), sorted; None when none runs."""
    return sorted(_RECORDING[-1].files) if _RECORDING else None


def saw(files):
    """Code that shaped a result without running here (a window read back from the store, bake/land/solve_regions.py): `files`, the code
    files its making ran, join the running record."""
    if _RECORDING:
        _RECORDING[-1].files.update(files)


def _spool(path, line):
    handle = os.open(path, os.O_WRONLY | os.O_APPEND)
    try:
        os.write(handle, (line + "\n").encode())
    finally:
        os.close(handle)


class Recorder:
    """The files under `root` whose code (a function, a method, a module body, a lambda, a comprehension) starts while recording:
    sys.monitoring PY_START, each code object once (DISABLE after its first start, so a pass runs at full speed). A worker forked while
    recording inherits the monitoring: the files its own code starts are appended to the record's spool (one write each) and joined at
    the exit, so a pass's forked workers are seen. `unseen` lists what happened meanwhile that it could not see (unseen())."""

    def __init__(self, root=ROOTS):
        self.root = tuple(os.path.realpath(base) + os.sep for base in _roots(root))
        self.files = set()
        self.unseen = []
        self.tool = None
        self.spool = None

    def __enter__(self):
        from bake.shared import paths as store_paths
        monitoring = sys.monitoring
        for tool in range(5, 0, -1):
            if monitoring.get_tool(tool) is None:
                self.tool = tool
                break
        if self.tool is None:
            raise RuntimeError("story cache: no free sys.monitoring tool id")
        handle, self.spool = tempfile.mkstemp(prefix="story-record-", suffix=".txt", dir=store_paths.scratch())
        os.close(handle)
        monitoring.use_tool_id(self.tool, "mume story cache")
        root, files, disable, owner, spool = self.root, self.files, monitoring.DISABLE, os.getpid(), self.spool

        def started(code, offset):
            path = code.co_filename
            if not path.startswith(root):
                if os.path.isabs(path):
                    return disable
                path = os.path.realpath(path)
                if not path.startswith(root):
                    return disable
            if path not in files:
                files.add(path)
                if os.getpid() != owner:
                    _spool(spool, path)
            return disable

        monitoring.register_callback(self.tool, monitoring.events.PY_START, started)
        monitoring.restart_events()
        monitoring.set_events(self.tool, monitoring.events.PY_START)
        _UNSEEN.clear()
        _RECORDING.append(self)
        return self

    def __exit__(self, *exc):
        monitoring = sys.monitoring
        monitoring.set_events(self.tool, 0)
        monitoring.register_callback(self.tool, monitoring.events.PY_START, None)
        monitoring.free_tool_id(self.tool)
        if self in _RECORDING:
            _RECORDING.remove(self)
        with open(self.spool) as handle:
            self.files.update(line for line in handle.read().splitlines() if line)
        os.remove(self.spool)
        self.unseen = list(_UNSEEN)
        return False


def _modules_by_file():
    out = {}
    for module in list(sys.modules.values()):
        path = getattr(module, "__file__", None)
        if isinstance(module, types.ModuleType) and path:
            out.setdefault(os.path.realpath(path), module)
    return out


def _bindings(tree, package):
    """{local name: ("from", module, name) | ("module", module)} of every import in `tree` (a late one inside a function too)."""
    out = {}
    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            for alias in node.names:
                if alias.asname:
                    out[alias.asname] = ("module", alias.name)
                else:
                    head = alias.name.split(".")[0]
                    out[head] = ("module", head)
        elif isinstance(node, ast.ImportFrom):
            base = node.module or ""
            if node.level:
                try:
                    base = importlib.util.resolve_name("." * node.level + base, package or "")
                except (ImportError, ValueError):
                    continue
            for alias in node.names:
                if alias.name != "*":
                    out[alias.asname or alias.name] = ("from", base, alias.name)
    return out


def _references(tree):
    """[(root name, attribute chain, at import time)] of every name loaded in `tree`: at import time when it is outside a function's
    body (a module's or a class's body, a decorator, a default value)."""
    out = []

    def chain(node):
        attrs = []
        while isinstance(node, ast.Attribute):
            attrs.append(node.attr)
            node = node.value
        return (node.id, list(reversed(attrs))) if isinstance(node, ast.Name) else (None, None)

    def visit(node, at_import):
        if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.Lambda)):
            for d in getattr(node, "decorator_list", []):
                visit(d, at_import)
            visit(node.args, at_import)
            if getattr(node, "returns", None) is not None:
                visit(node.returns, at_import)
            body = node.body if isinstance(node.body, list) else [node.body]
            for child in body:
                visit(child, False)
            return
        if isinstance(node, ast.Attribute) and isinstance(node.ctx, ast.Load):
            name, attrs = chain(node)
            if name is not None:
                out.append((name, attrs, at_import))
                return
        if isinstance(node, ast.Name) and isinstance(node.ctx, ast.Load):
            out.append((node.id, [], at_import))
            return
        for child in ast.iter_child_nodes(node):
            visit(child, at_import)

    visit(tree, True)
    return out


def _is_code(value):
    return inspect.isroutine(value) or inspect.isclass(value)


def imported_owners(path, module, modules=None):
    """The modules (their files) whose values `path` (the file of `module`, loaded) reads besides calling their code: the import rule. A
    name `path` imports from module X, or an attribute of an imported module X, counts X when it is a value (a constant, a table, an
    object; not a function, a class or a module) wherever `path` reads it, and when it is a function or a class read at import time
    (it ran before the record started: its module, by its __module__). The rest is code, recorded when it runs."""
    modules = _modules_by_file() if modules is None else modules
    with open(path, "rb") as handle:
        tree = ast.parse(handle.read(), path)
    bindings = _bindings(tree, getattr(module, "__package__", None))
    owners = set()
    for name, attrs, at_import in _references(tree):
        bound = bindings.get(name)
        if bound is None:
            continue
        if bound[0] == "module":
            owner, value = sys.modules.get(bound[1]), sys.modules.get(bound[1])
        else:
            owner = sys.modules.get(bound[1])
            value = sys.modules.get(bound[1] + "." + bound[2]) or getattr(owner, bound[2], None)
        for attr in attrs:
            if not isinstance(value, types.ModuleType):
                break
            owner, value = value, getattr(value, attr, None)
        if isinstance(value, types.ModuleType) or value is None and owner is None:
            continue
        if _is_code(value):
            if not at_import:
                continue
            owner = sys.modules.get(getattr(value, "__module__", None) or "", owner)
        target = getattr(owner, "__file__", None)
        if target:
            owners.add(os.path.realpath(target))
    return owners


def code_of(recorded, root=ROOTS):
    """The key's code files (paths under `root`, sorted): `recorded` closed by the import rule, the C kernels beside bake/shared/native.py,
    the import graphs of IN_PASS_CACHES and this module, without KEY_MACHINERY."""
    from bake.shared import manifest
    root = tuple(os.path.realpath(base) for base in _roots(root))
    under = tuple(base + os.sep for base in root)
    modules = _modules_by_file()
    files = {os.path.realpath(p) for p in recorded}
    queue = sorted(files)
    while queue:
        path = queue.pop()
        module = modules.get(path)
        if module is None or not path.endswith(".py"):
            continue
        for owner in imported_owners(path, module, modules):
            if owner.startswith(under) and owner not in files:
                files.add(owner)
                queue.append(owner)
    files.update(os.path.realpath(p) for p in manifest.code_files(*IN_PASS_CACHES, root=root))
    files.update(_path(p, root) for p in OWN)
    files.update(manifest.kernels(sorted(files)))      # the C and C++ kernels native.py compiles, the code keys' one rule
    machinery = {_path(p, root) for p in KEY_MACHINERY}
    return sorted(p for p in files if p.startswith(under) and p not in machinery)


# =============================================================================================================================
# The key
# =============================================================================================================================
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


def base_parts(args, arguments, environ=None, project=None):
    """The key's parts but its code: the label, the versions, the arguments, the inputs and the knobs."""
    from bake.shared import manifest, surface_resume
    values = {"passes": args.story_passes - 1, "arguments": arguments_of(args),
              "inputs": input_sums(arguments, getattr(args, "story_shifts", None), project),
              "knobs": manifest.knobs(environ)}
    return surface_resume.key_parts(LABEL, values, code=())


def code_parts(files, root=ROOTS):
    """{"code <file>": sha256} of `files` (paths under `root`) as a code key reads them (manifest.source_bytes(): a module's syntax tree
    without docstrings, another file's bytes); a missing file counts as such."""
    from bake.shared import manifest
    out = {}
    for path in files:
        name = "code " + _rel(path, root)
        out[name] = hashlib.sha256(manifest.source_bytes(path, root)).hexdigest() if os.path.isfile(path) else "missing"
    return out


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
    """(key, shifts bytes) of the entry whose key the tree has now (each entry's code files hashed as they are now), or (None, parts)
    with the parts as the newest entry's code list makes them (for the miss's log)."""
    from bake.shared import surface_resume
    newest = None
    for key, kept in _entries(folder):
        files = [_path(name[len("code "):], root) for name in kept if name.startswith("code ")]
        parts = dict(base, **code_parts(files, root))
        newest = newest or parts
        if surface_resume.key_of_parts(parts) == key and _reads_hold(folder, key):
            with open(os.path.join(folder, key + ".pkl"), "rb") as handle:
                return key, pickle.load(handle)["shifts"]
    return None, newest if newest is not None else dict(base)


def store(folder, base, recorded, shifts, root=ROOTS, made_reads=None):
    """Keep `shifts` (bytes) under the key of `base` and the code of `recorded` (code_of()), with the files the passes read
    (`made_reads`: bake/shared/reads.py data_fingerprint()), which lookup() checks; returns (key, number of code files)."""
    from bake.shared import surface_resume
    files = code_of(recorded, root)
    parts = dict(base, **code_parts(files, root))
    key = surface_resume.key_of_parts(parts)
    surface_resume.save(folder, key, {"shifts": shifts}, parts, keep=KEEP, reads=made_reads)
    return key, len(files)


# =============================================================================================================================
# The passes
# =============================================================================================================================
def run_passes(args, kept, made, main, arguments, log):
    """The N-1 story passes of world_bake.py --story-passes N (each `main` (world_bake.main()) in this process, `kept` its argv), or
    their shifts read back from the cache when the key matches (a hit skips them; --story-check runs them and compares the bytes).
    `arguments`: the input-naming arguments as the bake resolved them (world_bake.manifest_arguments()); `made`: the bake's scratch
    folders, removed when it ends. Returns (the last pass's shifts file, an exit code or 0)."""
    from bake.shared import paths as store_paths
    from bake.shared import surface_resume
    folder = cache_dir(args.story_cache)
    base = base_parts(args, arguments) if folder else None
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
    with Recorder() as record, reads.recording() as passes_read:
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
    if folder and record.unseen:
        log("  story cache: a pass %s, whose code the record does not see: nothing kept" % " and ".join(record.unseen))
    elif folder:
        key, count = store(folder, base, record.files, shifts, made_reads=reads.data_fingerprint(passes_read))
        log("  story cache: the shifts kept (%s, %d code files run by the passes)" % (key[:12], count))
    return shifts_file, 0
