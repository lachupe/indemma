"""The story passes' floor shifts, kept by what the passes read and the code they run (BAKE.10 step 3).

`world_bake.py --story-passes N` (a release's stage 1: N = 3) first runs N-1 story passes, read..fine_field with the surface off, whose
only output is the rooms' floor shifts (a JSON file, --story-shifts-out), then the bake proper allowing for them. A pass stops at the
rooms' floors (bake/fine_stage.py fine_stamp() "floors_only": no mountains, no fine grid; about 55 s, the solve most of it). An edit of
the surface, the water, the planes, the paint, the manifest or verify cannot change the shifts. This module keeps the shifts file's bytes under store_paths.cache("bake-story") and hands them back when the key
matches: a hit skips both passes; `world_bake.py --story-check` runs them anyway and compares the bytes.

The key (parts(), surface_resume.key_parts(), so a miss names the parts that changed, as the stamp's):
- `value arguments`: the bake's arguments but those naming an input file (hashed by content below) and those that only say where
  output, scratch, keeps or snapshots go, or how many workers run (NOT_SHAPING);
- `value inputs`: the sums (bake/manifest.py input_sums()) of every input tagged read..fine_field (manifest.INPUTS and the arguments
  naming one: the map, Arda, the recipe, found, the hand's layers, the readings' facts, the settle file, ...), and the shifts file a
  first pass starts from (--story-shifts);
- `value knobs`: manifest.knobs() (the environment that can change what a bake makes), and the Python and numpy versions;
- `code <file>`: each file under tools/ the passes really ran, recorded (Recorder, sys.monitoring PY_START: a file whose function or
  module body started during a pass), closed by the import rule (imported_owners(): a module a recorded module reads a value of, a
  constant or anything referenced at import time, counts too), with the C kernels beside bake/native.py and the code graphs of the
  caches a pass may hit (IN_PASS_CACHES: a hit runs less code than the miss it replays). The list is kept with each entry (its parts'
  names) and a lookup hashes those files as they are now: an edit that makes a pass run a new file is itself an edit of a recorded one.
  Not the key's own machinery (KEY_MACHINERY: manifest.py, needs.py, which shape no shift).
Code a pass's result comes from without starting in this process reaches the record by name: a forked worker of the bake's pool
(bake/piece_runner.py) goes on recording in its own process and hands the files it started back with each result (worker_began(),
worker_code(), Owed); a height window read back from the store (bake/solve_regions.py) names the files its solve ran, kept with it
(ran()). A record made while a pass ran code that reaches it neither way is not kept (unseen()): any other fork, a pool whose
results were not all taken, a window kept without its code."""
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
import types

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(HERE)
TOOLS = os.path.join(PROJECT, "tools")
ROOTS = (TOOLS, PROJECT)    # manifest.ROOTS: the bake's commands (tools/) and its package (the project's bake/)
LABEL = "story shifts"
KEEP = 4
# arguments that shape no shift: where outputs, scratch, keeps and snapshots go, the worker count, the passes' own plumbing, and the
# tiled steps' pieces (a story pass solves no surface and its first solve is cold: bake/tile_keep.py, world_bake.py). The arguments naming an input are
# hashed by their content (manifest.ARGUMENT_INPUTS) instead of their path.
NOT_SHAPING = ("out", "preview", "table", "census", "surface_dump", "surface_cache", "surface_resume", "surface_workers", "snapshots",
               "snapshot_label", "snapshot_run", "from_stage", "force", "status", "manifest_only", "story_shifts",
               "story_shifts_out", "story_shifts_only", "story_cache", "story_check", "tile_pieces")
# the stages a story pass runs (snapshots.ORDER up to fine_field)
PASS_STAGES = ("read", "fit", "solve", "land", "fine_field")
# entry modules of the caches a pass may hit (a hit replays what their code made): their import graphs join the recorded code
IN_PASS_CACHES = ("bake.arda", "bake.arda_cache", "bake.native_cache")
# the keys' machinery: run during a pass (the stamp's and the field's keys) but shapes no shift (PLAN slice C: not in any code key)
KEY_MACHINERY = ("bake/manifest.py", "bake/needs.py")
# this module is the cache's code
OWN = ("bake/story_cache.py",)


def cache_dir(value=None):
    """The cache folder: `value` (world_bake.py --story-cache) when given, None for "off", else store_paths.cache("bake-story")."""
    if value == "off":
        return None
    if value:
        return value
    from bake import paths as store_paths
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
_RUNNING = []
_INHERITED = []
_HANDING = 0


def unseen(what):
    """A pass did `what` (said after "a pass"): code shaped its result that no Recorder sees, so a record running now is not kept."""
    for record in _RUNNING:
        if what not in record.unseen:
            record.unseen.append(what)


def ran(names):
    """A pass took a result made by the code files `names` (Recorder.names() of the run that made it) without running them: they
    join every record running now, hashed as they are now like the files it saw start."""
    for record in _RUNNING:
        record.files.update(_path(name, record.bases) for name in names)


def _note_fork():
    if not _HANDING:
        unseen("forked a worker that hands no code back")


if hasattr(os, "register_at_fork"):
    os.register_at_fork(before=_note_fork)


class Owed:
    """The code a pool's forked workers run, owed to the records running when the pool forks. The forks made inside `with owed:` do
    not mark those records unseen; take() merges what a worker handed back with a result (worker_code()); settle() says every
    result was taken. A record that ends while a pool still owes it is unseen."""

    def __init__(self):
        self.records = list(_RUNNING)
        for record in self.records:
            record.owed += 1

    def __enter__(self):
        global _HANDING
        _HANDING += 1
        return self

    def __exit__(self, *exc):
        global _HANDING
        _HANDING -= 1
        return False

    def take(self, handed):
        for record, (files, what) in zip(self.records, handed):
            record.files.update(files)
            record.unseen.extend(w for w in what if w not in record.unseen)

    def settle(self):
        for record in self.records:
            record.owed -= 1
        self.records = []


def worker_began():
    """In a pool's worker, as it starts: the records running at the fork go on recording here (the fork copied the hook), from
    nothing, and their files go back with each result (worker_code())."""
    global _HANDING
    _HANDING = 0
    _INHERITED[:] = _RUNNING
    for record in _INHERITED:
        record.files.clear()
        record.unseen.clear()
        record.owed = 0


def worker_code():
    """What a pool's worker hands back with a result, per record running at its fork: [(the files started here since the last
    hand-back, closed by the import rule in this process, where their modules are loaded; what it could not see)]."""
    handed = []
    for record in _INHERITED:
        handed.append((sorted(closed(record.files, record.bases)), list(record.unseen)))
        record.files.clear()
        record.unseen.clear()
    return handed


class Recorder:
    """The files under `root` whose code (a function, a method, a module body, a lambda, a comprehension) starts while recording:
    sys.monitoring PY_START, each code object once (DISABLE after its first start, so a pass runs at full speed), with the files
    handed to it by name (Owed.take(), ran()). Records nest (a tool id each). `unseen` lists what happened meanwhile that it could
    not see (unseen())."""

    def __init__(self, root=ROOTS):
        self.bases = tuple(os.path.realpath(base) for base in _roots(root))
        self.root = tuple(base + os.sep for base in self.bases)
        self.files = set()
        self.unseen = []
        self.owed = 0
        self.tool = None

    def __enter__(self):
        monitoring = sys.monitoring
        for tool in range(5, 0, -1):
            if monitoring.get_tool(tool) is None:
                self.tool = tool
                break
        if self.tool is None:
            raise RuntimeError("story cache: no free sys.monitoring tool id")
        monitoring.use_tool_id(self.tool, "mume story cache")
        root, files, disable = self.root, self.files, monitoring.DISABLE

        def started(code, offset):
            path = code.co_filename
            if path.startswith(root):
                files.add(path)
            elif not os.path.isabs(path):
                full = os.path.realpath(path)
                if full.startswith(root):
                    files.add(full)
            return disable

        monitoring.register_callback(self.tool, monitoring.events.PY_START, started)
        monitoring.restart_events()
        monitoring.set_events(self.tool, monitoring.events.PY_START)
        _RUNNING.append(self)
        return self

    def __exit__(self, *exc):
        monitoring = sys.monitoring
        monitoring.set_events(self.tool, 0)
        monitoring.register_callback(self.tool, monitoring.events.PY_START, None)
        monitoring.free_tool_id(self.tool)
        _RUNNING.remove(self)
        if self.owed:
            self.unseen.append("forked workers whose code was not all taken")
        return False

    def names(self):
        """The recorded files closed by the import rule in this process, as names under the record's root (ran() takes them)."""
        return sorted(_rel(path, self.bases) for path in closed(self.files, self.bases))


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


_OWNERS = {}


def closed(recorded, root=ROOTS):
    """`recorded` (files) with the files under `root` the import rule adds (imported_owners()), as far as this process has their
    modules loaded: a module loaded while a record runs is itself recorded, by its body's start. A file's owners are read once for
    each set of loaded modules (a worker closes a record a window)."""
    root = tuple(os.path.realpath(base) for base in _roots(root))
    under = tuple(base + os.sep for base in root)
    loaded = tuple(sys.modules)
    if _OWNERS.get("loaded") != loaded:
        _OWNERS.clear()
        _OWNERS.update(loaded=loaded, modules=_modules_by_file())
    modules = _OWNERS["modules"]
    files = {os.path.realpath(p) for p in recorded}
    queue = sorted(files)
    while queue:
        path = queue.pop()
        module = modules.get(path)
        if module is None or not path.endswith(".py"):
            continue
        if path not in _OWNERS:
            _OWNERS[path] = imported_owners(path, module, modules)
        for owner in _OWNERS[path]:
            if owner.startswith(under) and owner not in files:
                files.add(owner)
                queue.append(owner)
    return files


def code_of(recorded, root=ROOTS):
    """The key's code files (paths under `root`, sorted): `recorded` closed by the import rule (closed()), the C kernels beside
    bake/native.py, the import graphs of IN_PASS_CACHES and this module, without KEY_MACHINERY."""
    from bake import manifest
    root = tuple(os.path.realpath(base) for base in _roots(root))
    under = tuple(base + os.sep for base in root)
    files = closed(recorded, root)
    files.update(os.path.realpath(p) for p in manifest.code_files(*IN_PASS_CACHES, root=root))
    files.update(_path(p, root) for p in OWN)
    files.update(manifest._kernels(sorted(files)))
    machinery = {_path(p, root) for p in KEY_MACHINERY}
    return sorted(p for p in files if p.startswith(under) and p not in machinery)


# =============================================================================================================================
# The key
# =============================================================================================================================
def arguments_of(args):
    """The arguments of the key's `value arguments` part: the bake's but NOT_SHAPING and those naming an input (hashed by content)."""
    from bake import manifest
    return {k: v for k, v in sorted(vars(args).items()) if k not in NOT_SHAPING and k not in manifest.ARGUMENT_INPUTS}


def input_sums(arguments, shifts_file=None, project=None):
    """{input: sum} of every input tagged read..fine_field (manifest.INPUTS and the ARGUMENT_INPUTS named in `arguments`), and
    --story-shifts' file."""
    from bake import manifest
    project = project or manifest.PROJECT
    early = {k: v for k, v in (arguments or {}).items() if manifest.ARGUMENT_INPUTS.get(k) in PASS_STAGES}
    sums = {k: v for k, v in manifest.input_sums(early, project).items()
            if k.startswith("arg:") or manifest.INPUTS.get(k) in PASS_STAGES}
    if shifts_file:
        sums["story_shifts"] = manifest._file_sha(shifts_file) if os.path.exists(shifts_file) else "missing"
    return sums


def base_parts(args, arguments, environ=None, project=None):
    """The key's parts but its code: the label, the versions, the arguments, the inputs and the knobs."""
    from bake import manifest, surface_resume
    values = {"passes": args.story_passes - 1, "arguments": arguments_of(args),
              "inputs": input_sums(arguments, getattr(args, "story_shifts", None), project),
              "knobs": manifest.knobs(environ)}
    return surface_resume.key_parts(LABEL, values, code=())


def code_parts(files, root=ROOTS):
    """{"code <file>": sha256} of `files` (paths under `root`) as a code key reads them (manifest.source_bytes(): a module's syntax tree
    without docstrings, another file's bytes); a missing file counts as such."""
    from bake import manifest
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


def lookup(folder, base, root=ROOTS):
    """(key, shifts bytes) of the entry whose key the tree has now (each entry's code files hashed as they are now), or (None, parts)
    with the parts as the newest entry's code list makes them (for the miss's log)."""
    from bake import surface_resume
    newest = None
    for key, kept in _entries(folder):
        files = [_path(name[len("code "):], root) for name in kept if name.startswith("code ")]
        parts = dict(base, **code_parts(files, root))
        newest = newest or parts
        if surface_resume.key_of_parts(parts) == key:
            with open(os.path.join(folder, key + ".pkl"), "rb") as handle:
                return key, pickle.load(handle)["shifts"]
    return None, newest if newest is not None else dict(base)


def store(folder, base, recorded, shifts, root=ROOTS):
    """Keep `shifts` (bytes) under the key of `base` and the code of `recorded` (code_of()); returns (key, number of code files)."""
    from bake import surface_resume
    files = code_of(recorded, root)
    parts = dict(base, **code_parts(files, root))
    key = surface_resume.key_of_parts(parts)
    surface_resume.save(folder, key, {"shifts": shifts}, parts, keep=KEEP)
    return key, len(files)


# =============================================================================================================================
# The passes
# =============================================================================================================================
def run_passes(args, kept, made, main, arguments, log, root=ROOTS):
    """The N-1 story passes of world_bake.py --story-passes N (each `main` (world_bake.main()) in this process, `kept` its argv), or
    their shifts read back from the cache when the key matches (a hit skips them; --story-check runs them and compares the bytes).
    `arguments`: the input-naming arguments as the bake resolved them (world_bake.manifest_arguments()); `made`: the bake's scratch
    folders, removed when it ends; `root`: where the passes' code lives. Returns (the last pass's shifts file, an exit code or 0)."""
    from bake import paths as store_paths
    from bake import surface_resume
    folder = cache_dir(args.story_cache)
    base = base_parts(args, arguments) if folder else None
    kept_key, found = lookup(folder, base, root) if folder else (None, None)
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
    shifts_file = args.story_shifts
    with Recorder(root) as record:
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
        key, count = store(folder, base, record.files, shifts, root)
        log("  story cache: the shifts kept (%s, %d code files run by the passes)" % (key[:12], count))
    return shifts_file, 0
