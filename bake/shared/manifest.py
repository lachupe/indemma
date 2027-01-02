"""The bake's one declaration (BAKE.2): what a bake reads, which code it runs, the knobs it obeys and the files it writes.

What the bake as a whole reads (INPUTS, their sums, the record written beside a bake, the gate's kind of a path): bake/bake_inputs.py.

CODE     the modules each step runs: the import graph of its entry module (code_files()), and the Godot steps' scripts with what
         they reach (gd_files(): class names, preload and load at every level). The world bake's graph stops at the planes stage's entry (CODE_STOP: world_bake.py imports it in
         planes_stage() alone), so a module only the planes stage runs is the planes step's code and not the earlier stages'. A module's key is its syntax tree without docstrings (code_key()), so a comment or a docstring
         edit keeps every key and every cache.
KNOBS    the environment names the bake's code reads (knobs() records the set ones).
OUTPUTS  every file a bake writes into its out folder, with where it is kept (`world`: the store's world pack; `git`: committed
         beside it) and whether the client loads it.

A bake writes OUT/manifest.json (write()): every input's sha256, the knobs seen, every output's sha256 and bytes; the release's (step 9)
also each release step's record of the code it ran (ADR 0355). bake/needs.py holds it against the tree (the one NEEDS BAKE answer). Consumers: the quick tile cache (surface_tile), the surface and stamp resume
(surface_resume), the Arda cache (arda_cache), gate_auto.kind_of, store_check's world pack, bake_inputs.py stamp,
and bake/needs.py, the one NEEDS BAKE answer."""
from __future__ import annotations

import ast
import hashlib
import json
import os
import re
import sys
from typing import NamedTuple

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(os.path.dirname(HERE))
TOOLS = os.path.join(PROJECT, "tools")
ROOTS = (TOOLS, PROJECT)
VERSION = b"bake-manifest 2"
SCHEMA = 1




from bake.shared import code_ran, common, found_layer, keyed_table, overlay_defaults, reads, step_rows  # noqa: E402

_DECLARED = step_rows.read(PROJECT)
NO_BYTES = step_rows.runner(_DECLARED)
_CODES = step_rows.codes(_DECLARED)
CODE = {name: tuple(record["python"]) for name, record in _CODES.items()}
CODE_STOP = {name: tuple(record.get("stop", ())) + ("bake.needs",) + NO_BYTES for name, record in _CODES.items()}
STOP = ("bake.needs",) + NO_BYTES
BAKE_TOOLS = "bake/tools/"


class StepCode(NamedTuple):
    """One step's code: `python` entry modules (their import graph, `stop` not entered), `godot` scripts (godot_sums()), `data` files
    by their bytes, `callers` the entries that run the step in their own process (their functions on the stack decide what it is handed)."""
    python: tuple = ()
    stop: tuple = STOP
    godot: tuple = ()
    data: tuple = ()
    callers: tuple = ()


_INCLUDE = re.compile(r'^\s*#include\s+"res://([^"]+)"', re.M)


def shader_reach(path, project=PROJECT):
    found, todo = [path], [path]
    while todo:
        with open(os.path.join(project, todo.pop()), encoding="utf-8") as handle:
            for rel in _INCLUDE.findall(handle.read()):
                if rel not in found:
                    found.append(rel)
                    todo.append(rel)
    return tuple(sorted(found))


STEP_CODE = {}
for _name, _record in step_rows.rows(_DECLARED).items():
    _python, _extra = step_rows.row_of(_record, _CODES)
    _godot = tuple(_record.get("godot", ()))
    for _shader in _record.get("shader_reach", ()):
        _godot += shader_reach(_shader)
    STEP_CODE[_name] = StepCode(_python, tuple(_extra) + STOP, _godot, tuple(_record.get("data", ())), tuple(_record.get("callers", ())))
FAR_HARNESS = STEP_CODE["far_levels"].godot[0]
FAR_PRODUCER = step_rows.rows(_DECLARED)["far_levels"]["shader_reach"][0]


TOOL_CODE = {
    "verify": StepCode(("bake.tools.verify",)),
}


class UnknownStep(KeyError):
    pass


def code_row(name):
    """(table, row) of a store name: its own row, else the row of the longest dotted prefix (planes.land.join.banks: planes), in
    STEP_CODE (a step: it shapes bytes) or TOOL_CODE (a check: its verdict cache). A name with a row in both, or in neither, raises."""
    prefix = name
    while prefix:
        held = [table for table in (STEP_CODE, TOOL_CODE) if prefix in table]
        if len(held) > 1:
            raise UnknownStep("%r has a row in manifest.STEP_CODE and in manifest.TOOL_CODE: a name is a step or a check, not both" % prefix)
        if held:
            return held[0], held[0][prefix]
        prefix = prefix.rpartition(".")[0]
    raise UnknownStep("the step %r has no row in manifest.STEP_CODE or manifest.TOOL_CODE (name the code it runs)" % name)


def step_row(step):
    """STEP_CODE's row of a step (code_row()); a check's name raises."""
    table, row = code_row(step)
    if table is not STEP_CODE:
        raise UnknownStep("%r is a check (manifest.TOOL_CODE), not a step" % step)
    return row


def tool_row(name):
    """TOOL_CODE's row of a check (code_row()); a step's name raises."""
    table, row = code_row(name)
    if table is not TOOL_CODE:
        raise UnknownStep("%r is a step (manifest.STEP_CODE), not a check" % name)
    return row




def step_files(step, root=ROOTS):
    """The Python files a step's key holds (its row's import graph). Which folders a step may import: bake/folders.json (ADR 0314)."""
    row = step_row(step)
    return code_files(*row.python, root=root, stop=row.stop) if row.python else []


def declared_files(name, root=ROOTS):
    """The files a run of store name `name` (a step or a check, code_row()) may record (ADR 0324), its declared code: the import graph of its row's
    entries and callers, the entry file of each step its row stops at (the call that begins that step's record runs in this one), and the
    kernels native.py compiles."""
    return _declared(code_row(name)[1], root)


def tool_files(name, root=ROOTS):
    """The Python files a check's key holds (its TOOL_CODE row's import graph): bake tools and the bake modules they read."""
    row = tool_row(name)
    return code_files(*row.python, root=root, stop=row.stop) if row.python else []


def _declared(row, root):
    entries = tuple(row.python) + tuple(row.callers)
    if not entries:
        return []
    files = code_files(*entries, root=root, stop=row.stop)
    handed = [module_file(name, root) for name in row.stop if name not in STOP]
    files = sorted(set(files) | {path for path in handed if path})
    return files + kernels(files)


def tool_code(name, root=ROOTS, project=PROJECT):
    """The code key of a check's verdict cache: its TOOL_CODE row's Python graph, Godot reach and data files."""
    return _row_code(tool_row(name), root, project)


def step_code(step, root=ROOTS, project=PROJECT):
    """The code key of a store name (bake/shared/dirty.py Dirty): a step's by its STEP_CODE row, a check's by tool_code()."""
    table, row = code_row(step)
    if table is TOOL_CODE:
        return tool_code(step, root, project)
    return _row_code(row, root, project)


def static_code(step, project=PROJECT):
    """The key of the code a step runs that no run records: its Godot reach with the engine (a mixed step's Godot half, ADR 0314), "" for none.
    The one static code rule outside NEEDS BAKE; the Python half is bake/shared/code_ran.py's record. Data is never code: step_data()."""
    _table, row = code_row(step)
    return key(godot_sums(row.godot, project=project)) if row.godot else ""


def step_tables(step, project=PROJECT):
    """The tables a step reads, sorted: its row's data files (bake/folders.json) and those its Godot reach names (gd_data()), but the overlay
    layers (overlay_defaults.DEFAULTS): those are per-room data, read into each room's input pieces (bake/inputs/ingest.py), never a step's key."""
    _table, row = code_row(step)
    named = set(row.data) | (set(gd_data(*row.godot, root=project)) if row.godot else set())
    return sorted(rel for rel in named if not per_room_data(rel, project))


def step_data(step, project=PROJECT):
    """{table: sha} of step_tables(): the step's data key beside its code key (code_ran.Kept): a change runs the step, its code stays current."""
    return table_sums(step_tables(step, project), project)


def per_room_data(path, project=None, selected_map=None):
    """Overlay layers and map sources reach steps through per-room ingest pieces, never step keys."""
    from bake.shared import paths
    project = PROJECT if project is None else project
    full = os.path.realpath(os.path.join(project, path))
    layers = {os.path.realpath(os.path.join(project, rel)) for rel in overlay_defaults.DEFAULTS}
    maps = (os.path.join(project, "data", "map"), selected_map or paths.map_path(), paths.seed_dir())
    return full in layers or any(full == os.path.realpath(seed) or full.startswith(os.path.realpath(seed) + os.sep) for seed in maps)


def table_sums(names, project=None):
    """{table: sum} of declared tables, named under the project, with per-room inputs removed by the one data policy."""
    from bake.shared import call_cache
    project = PROJECT if project is None else project
    parts = {}
    for rel in sorted(set(names)):
        full = os.path.join(project, rel)
        if not per_room_data(full, project):
            reads.touch(full, "v" if found_layer.is_found(full) else "f")
            parts[rel] = call_cache.read_sha(full)
    return parts


def _row_code(row, root, project):
    python = code_key(*row.python, root=root, stop=row.stop) if row.python else ""
    if not row.godot:
        return python
    parts = godot_sums(row.godot, project=project)
    parts["python"] = python
    return key(parts)


KNOBS = (
    "BAKE_WORKERS", "BAKE_JOBS", "BAKE_STEPS", "MUME_BAKE_NATIVE", "MUME_PLANES_IN_PROCESS",
    "PF_LAND_FEATURES", "PF_MASSIFS", "PF_MASSIF_DEBUG",
    "PF_SIDE_FACTS", "PF_SIDE_STRIPS", "PF_STEPS", "PF_STEP_DEBUG", "PF_TERRAIN_MASS",
    "PF_WORD_CLIFFS",
    "PLACE_BY_HAND_LAYER", "SHAPE_LAND_ONLY", "PYTHONHASHSEED", "MUME_BAKE_ARDA_CACHE", "MUME_BAKE_CALL_CACHE",
    "MUME_BAKE_TRACE", "MUME_BAKE_RUNS", "MUME_BAKE_SNAPSHOT_RUN", "MUME_BAKE_JOIN_CASE",
    "MUME_CUTS", "BAKE_LOCK", "BAKE_LOCK_HELD", "BAKE_STEP_SCRATCH", "BAKE_LOOK_AHEAD",
)
RUN_KNOBS = ("BAKE_WORKERS", "BAKE_JOBS", "BAKE_STEPS", "MUME_BAKE_TRACE", "MUME_BAKE_RUNS", "MUME_BAKE_SNAPSHOT_RUN", "MUME_BAKE_ARDA_CACHE",
             "MUME_BAKE_CALL_CACHE", "MUME_BAKE_NATIVE", "MUME_PLANES_IN_PROCESS", "MUME_BAKE_JOIN_CASE", "BAKE_LOCK", "BAKE_LOCK_HELD",
             "BAKE_STEP_SCRATCH", "BAKE_LOOK_AHEAD")

WAYS_RECORDS = "ways.json.gz"
OUTPUTS = {
    "classes.bin": ("world", True),
    "cuts.bin": ("world", True),
    "faces.bin": ("world", True),
    "cover.bin": ("world", True),
    "cover.json": ("world", False),
    "cover.bin": ("world", True),
    "cover.json": ("world", False),
    "ground_field.bin": ("world", True),
    "far_levels.0.bin": ("world", True),
    "land_inputs.bin": ("world", True),
    "far_levels.1.bin": ("world", True),
    "far_levels.2.bin": ("world", True),
    "far_levels.3.bin": ("world", True),
    "layout.var": ("world", True),
    "room_rows.bin": ("world", True),
    "wall_facts.bin": ("world", True),
    "overlay.var": ("world", True),
    "ground.bin": ("world", True),
    "height.bin": ("world", True),
    "height_fine.bin": ("world", True),
    "heights.json": ("world", True),
    "front_stairs.json": ("git", True),
    "rooms.json.gz": ("world", True),
    "ways.json.gz": ("world", True),
    "paint.bin": ("world", True),
    "paint_classes.bin": ("world", False),
    "paint_ways.bin": ("world", True),
    "planes_faces.json": ("world", False),
    "sea_mask.bin": ("world", True),
    "land_cells.bin": ("world", True),
    "side_banks.json": ("world", True),
    "far_rivers.bin": ("bake", False),
    "sea_mask.json": ("world", True),
    "side_probes.json": ("world", False),
    "surface.json": ("world", True),
    "surface_mask.bin": ("world", True),
    "unstacked_ups.json": ("world", False),
    "hand_receipts.json": ("bake", False),
    "water.bin": ("world", True),
    "water.json": ("world", True),
    "water_sheet.bin": ("world", True),
    "side_kinds.json": ("bake", False),
    "corridors.bin": ("bake", False),
    "rock.bin": ("bake", False),
    "world.json": ("git", True),
    "massifs.json": ("git", True),
    "sites.json": ("git", False),
    "people.json": ("git", True),
    "play_zones.json": ("git", True),
    "people_floors.json": ("git", True),
    "room_floors.json": ("git", True),
    "mouth_seats.json": ("git", True),
    "landform_groups.json": ("world", True),
    "room_land.json.gz": ("world", True),
    "masses.json": ("bake", False),
    "sides.json": ("bake", False),
    "side_land.json": ("bake", False),
    "room_tiles.bin": ("world", True),
    "floor_pictures.bin": ("world", True),
    "land_place.0.bin": ("world", True),
    "land_place.1.bin": ("world", True),
    "land_place.2.bin": ("world", True),
    "land_place.3.bin": ("world", True),
    "cave_shell.bin": ("world", True),
    "play_zones_cave.json": ("bake", False),
    "side_pieces.bin": ("world", True),
    "side_chunks.bin": ("world", True),
    "map.var": ("world", True),
    "side_ways.json.gz": ("world", False),
    "ground_owners.json.gz": ("world", False),
    "frame_land.bin": ("world", True),
    "edges.json.gz": ("git", True),
    "steps.json": ("git", True),
    "manifest.json": ("git", False),
}
from bake.shared import godot_variant  # noqa: E402

for _name in godot_variant.TWINNED:
    OUTPUTS[godot_variant.twin_name(_name)] = ("world", True)
    OUTPUTS[_name] = (OUTPUTS[_name][0], False)
CHECK_ONLY = frozenset({"corridors.bin", "rock.bin", "far_rivers.bin"})
RELEASE_COMMITS = ("data/store.json", found_layer.REL, "data/overlays/readings_sides.json")
PACK_EXTRAS = {"world": ("reading_targets.json",)}


@code_ran.for_caller
def outputs_off(folder, outputs):
    """The outputs of manifest.json (name: {sha256}) that a folder does not hold as recorded: "name missing" or "name" for a wrong sum.
    An output kept "bake" (side_kinds.json: not in the store, not committed) is skipped when absent, its sum still checked when present."""
    off = []
    for name, entry in sorted(outputs.items()):
        target = os.path.join(folder, name)
        if not os.path.exists(target):
            if OUTPUTS.get(name, ("", False))[0] != "bake":
                off.append(name + " missing")
            continue
        with open(target, "rb") as handle:
            if hashlib.sha256(handle.read()).hexdigest() != entry["sha256"]:
                off.append(name)
    return off


def release_commits():
    """The files a release commits, by name: the git-kept OUTPUTS under data/world and RELEASE_COMMITS."""
    return tuple(RELEASE_COMMITS[:1]) + tuple("data/world/" + n for n, (kept, _r) in sorted(OUTPUTS.items()) if kept == "git") + RELEASE_COMMITS[1:]


def pack_files(pack):
    """The files of a store pack the bake fills (store_check.PACKS' list for `world`), sorted."""
    names = [name for name, (kept, _runtime) in OUTPUTS.items() if kept == pack] + list(PACK_EXTRAS.get(pack, ()))
    return tuple(sorted(names))


_PARSED_SOURCE: dict = {}
_PARSED: dict = {}
_KEYS: dict = {}


def _roots(root):
    return (root,) if isinstance(root, str) else tuple(root)


def root_of(path, root=ROOTS):
    """The root of `root` (one folder or several) that a module file is under, the longest when several hold it."""
    held = [base for base in _roots(root) if os.path.commonpath([os.path.abspath(path), os.path.abspath(base)]) == os.path.abspath(base)]
    return max(held, key=len) if held else _roots(root)[0]


def module_name(path, root=ROOTS):
    """A module file's name in a code key: its path under its root (root_of())."""
    return os.path.relpath(path, root_of(path, root)).replace(os.sep, "/")


def module_file(name, root=ROOTS):
    """The file of module `name` under `root` (one folder or several, searched in order; a package's __init__.py), or None when it is
    not there (the standard library, numpy)."""
    for base in _roots(root):
        path = os.path.join(base, *name.split("."))
        for candidate in (path + ".py", os.path.join(path, "__init__.py")):
            if os.path.isfile(candidate):
                return candidate
    return None


def _strip_docstrings(tree):
    for node in ast.walk(tree):
        if isinstance(node, (ast.Module, ast.ClassDef, ast.FunctionDef, ast.AsyncFunctionDef)):
            body = node.body
            if body and isinstance(body[0], ast.Expr) and isinstance(body[0].value, ast.Constant) and isinstance(body[0].value.value, str):
                node.body = body[1:] or [ast.Pass()]
    return tree


def normal_tree(tree):
    """What a code key holds of a parsed Python module (source_bytes()): its syntax tree without docstrings, dumped. One owner for the
    sum a code record holds of a module (bake/shared/code_ran.py sums())."""
    return ast.dump(_strip_docstrings(tree), annotate_fields=False).encode()


def _parse(path, root):
    root = root_of(path, root)
    signature = code_ran.source_stamp(path)
    held = _PARSED.get((root, path))
    if held and held[0] == signature:
        return held[1], held[2]
    with open(path, "rb") as handle:
        source = handle.read()
    package = os.path.relpath(os.path.dirname(path), root).replace(os.sep, ".")
    same = _PARSED_SOURCE.get((package, source))
    if same is not None:
        _PARSED[(root, path)] = (signature,) + same
        return same
    tree = ast.parse(source, path)
    names = []
    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            names += [alias.name for alias in node.names]
        elif isinstance(node, ast.ImportFrom):
            base = node.module or ""
            if node.level:
                parts = package.split(".") if package != "." else []
                parts = parts[:len(parts) - (node.level - 1)] if node.level > 1 else parts
                base = ".".join(parts + ([base] if base else []))
            if base:
                names.append(base)
            names += [(base + "." if base else "") + alias.name for alias in node.names]
    normal = normal_tree(tree)
    _PARSED[(root, path)] = (signature, names, normal)
    _PARSED_SOURCE[(package, source)] = (names, normal)
    return names, normal


def code_files(*entries, root=ROOTS, stop=()):
    """Every file under `root` that the modules `entries` import, recursively (a function's late import and a relative one count;
    the standard library and numpy are not under `root`; the modules `stop` names are not entered), sorted."""
    seen = {}
    stack = list(entries)
    while stack:
        name = stack.pop()
        if name in stop:
            continue
        path = module_file(name, root)
        if path is None or path in seen:
            continue
        seen[path] = True
        parent = name.rpartition(".")[0]
        if parent:
            stack.append(parent)
        stack += _parse(path, root)[0]
    return sorted(seen)


_GD_LOAD = re.compile(r'(?:preload|load)\(\s*"res://([^"]+\.(?:gd|c|tscn|tres))"')
_GD_EXTENDS = re.compile(r'^\s*extends\s+"res://([^"]+\.gd)"', re.M)
_GD_RES = re.compile(r'\bpath="res://([^"]+\.(?:gd|tscn|tres))"')
_GD_DATA = re.compile(r'"res://(data/[^"]+)"')
DATA_FOLDER = "data/"
WORLD_DATA = "data/world"


def bake_output(data):
    if data == WORLD_DATA or not data.startswith(WORLD_DATA + "/"):
        return data == WORLD_DATA
    return "%" in data or os.path.basename(data) in OUTPUTS
_GD_AUTOLOAD = re.compile(r'^(\w+)="\*?res://([^"]+\.(?:gd|tscn))"', re.M)
_GD_BOOT_SETTING = re.compile(r'^(?:boot_splash/image|theme/custom\w*)="res://([^"]+)"', re.M)
_GD_ENGINE_LOADER = re.compile(r'^\s*extends\s+(?:ResourceFormatLoader|ResourceFormatSaver)\b', re.M)
GODOT_EXTENSION_LIST = ".godot/extension_list.cfg"
_GD_TOKENS = re.compile(r'"""[\s\S]*?"""|"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\'|#.*')
GODOT_PROJECT = "project.godot"
_GD_CLASS = re.compile(r"^\s*class_name\s+(\w+)", re.M)


_GD_STRIPPED: dict = {}


def _gd_strip(text, strings):
    held = _GD_STRIPPED.get((text, strings))
    if held is None:
        held = _GD_STRIPPED[(text, strings)] = _gd_strip_once(text, strings)
    return held


def _gd_strip_once(text, strings):
    """`text` without its comments (GDScript `#`), and with its string literals blanked when `strings` is false: a name in a comment or a
    string is no reference. A `#` inside a string is not a comment."""
    def drop(found):
        token = found.group(0)
        return "" if token.startswith("#") else token if strings else '""'
    return _GD_TOKENS.sub(drop, text)


_GD_CLASS_NAMES: dict = {}


def _gd_class_names(text):
    held = _GD_CLASS_NAMES.get(text)
    if held is None:
        held = _GD_CLASS_NAMES[text] = _GD_CLASS.findall(text)
    return held


def _gd_classes(root):
    """{class_name: script} over the project's src/, bake/, tests/ and tools/ scripts."""
    out = {}
    for folder in ("src", "bake", "tests", "tools"):
        for base, dirs, files in os.walk(os.path.join(root, folder)):
            dirs.sort()
            for name in sorted(files):
                if name.endswith(".gd"):
                    full = os.path.join(base, name)
                    with open(full, encoding="utf-8", errors="replace") as handle:
                        for found in _gd_class_names(handle.read()):
                            out.setdefault(found, os.path.relpath(full, root).replace(os.sep, "/"))
    return out


def _gd_autoloads(root):
    """{autoload name: script or scene} that project.godot names ([autoload] lines `Name="*res://path"`)."""
    try:
        with open(os.path.join(root, GODOT_PROJECT), encoding="utf-8") as handle:
            text = handle.read()
    except OSError:
        return {}
    section = re.search(r"^\[autoload\]\s*$(.*?)(?=^\[|\Z)", text, re.M | re.S)
    return dict(_GD_AUTOLOAD.findall(section.group(1))) if section else {}


def _gd_boot(root, classes):
    """What the engine reads at the start of any script run besides the autoloads: (scripts, files). The class_name scripts that extend
    ResourceFormatLoader or ResourceFormatSaver (the engine registers every such global class), the scripts project.godot's boot
    resources (its splash, its theme) carry, and the extensions the engine's extension list names. A boot resource itself is no code
    of a step: a headless step draws no splash and no control, so a picture, a font or a theme's colours never change what it writes."""
    scripts = []
    for rel in sorted(set(classes.values())):
        with open(os.path.join(root, rel), encoding="utf-8", errors="replace") as handle:
            if _GD_ENGINE_LOADER.search(_gd_strip(handle.read(), True)):
                scripts.append(rel)
    files = []
    try:
        with open(os.path.join(root, GODOT_PROJECT), encoding="utf-8") as handle:
            boot = _GD_BOOT_SETTING.findall(handle.read())
    except OSError:
        boot = []
    for rel in boot:
        if rel.endswith((".tres", ".tscn")) and os.path.isfile(os.path.join(root, rel)):
            with open(os.path.join(root, rel), encoding="utf-8", errors="replace") as handle:
                scripts += [named for named in _GD_RES.findall(handle.read()) if named.endswith(".gd")]
    try:
        with open(os.path.join(root, GODOT_EXTENSION_LIST), encoding="utf-8") as handle:
            files += [line.strip()[len("res://"):] for line in handle if line.strip().startswith("res://")]
    except OSError:
        pass
    return scripts, files


def gd_files(*scripts, root=PROJECT):
    """The Godot steps' code reach (BAKE.10 C3, G1): the scripts, and every script any of them names, at every level and without a depth
    limit, sorted (paths under `root`): a class by its class_name (outside comments and strings), an autoload by its name, `extends`
    and preload/load by a res:// literal (a scene or resource by the scripts its `path=` lines name). The autoloads project.godot names
    are entries too (the engine starts them with any script run). This is what the steps run, so a change in it is a change the Godot
    outputs may show, so it needs a bake (bake/needs.py). A load by a computed path cannot be followed: tests/test_godot_reach.py
    forbids it in the reach. A data file is never code: the files the reach names under data/ are gd_data()'s."""
    return _gd_reach(scripts, root)[0]


def gd_data(*scripts, root=PROJECT):
    """The data files the Godot reach of `scripts` names by a res://data/ literal (_GD_DATA), sorted, but a bake output (bake_output()) and a
    keyed table named by its recorder (keyed_table.RECORDERS: a step's record keys the parts its run read, keyed_table.godot_parts()): an
    edit of one needs a bake (godot_reach()), and a step keys it as data (step_data()), never as code."""
    return _gd_reach(scripts, root)[1]


def _gd_reach(scripts, root):
    classes = dict(_gd_classes(root))
    autoloads = _gd_autoloads(root)
    for name, rel in autoloads.items():
        classes.setdefault(name, rel)
    boot_scripts, boot_files = _gd_boot(root, classes)
    seen = {rel: True for rel in boot_files if os.path.isfile(os.path.join(root, rel))}
    data = set()
    stack = list(scripts) + sorted(autoloads.values()) + boot_scripts
    while stack:
        rel = stack.pop()
        path = os.path.join(root, rel)
        if rel in seen or not os.path.isfile(path):
            continue
        seen[rel] = True
        with open(path, encoding="utf-8", errors="replace") as handle:
            text = handle.read()
        if rel.endswith((".tscn", ".tres")):
            stack += _GD_RES.findall(text)
            continue
        if not rel.endswith(".gd"):
            continue
        stack += _GD_LOAD.findall(_gd_strip(text, True))
        stack += _GD_EXTENDS.findall(_gd_strip(text, True))
        for named in _GD_DATA.findall(_gd_strip(text, True)):
            named = named.rstrip("/")
            if bake_output(named) or keyed_table.RECORDERS.get(named) == rel:
                continue
            full = os.path.join(root, named)
            if os.path.isdir(full):
                data.update(os.path.relpath(os.path.join(base, name), root).replace(os.sep, "/")
                            for base, _dirs, names in os.walk(full) for name in names)
            elif os.path.isfile(full):
                data.add(named)
        code = _gd_strip(text, False)
        stack += [classes[word] for word in sorted(set(re.findall(r"\b[A-Za-z_]\w+\b", code))) if word in classes]
    data.update(rel for rel in seen if rel.startswith(DATA_FOLDER))
    return sorted(rel for rel in seen if rel not in data), sorted(data)


def godot_scripts():
    """{row: the scripts a Godot step runs, its shaders with their includes} of the rows of STEP_CODE that start Godot."""
    return {name: row.godot for name, row in STEP_CODE.items() if row.godot}


def godot_reach():
    """Every path under the project whose change can change what the Godot steps write: _godot_step() of godot_scripts() and the data files
    they read (gd_data())."""
    scripts = sorted({rel for named in godot_scripts().values() for rel in named})
    return set(_godot_step(scripts)) | set(gd_data(*scripts))


def versions():
    try:
        import numpy
        return "%s %s" % (sys.version, numpy.__version__)
    except ImportError:
        return sys.version


def source_bytes(path, root=ROOTS):
    """What a code key holds of one file: a Python module's syntax tree without docstrings (comments and docstrings do not count),
    another file's bytes."""
    if path.endswith(".py"):
        return _parse(path, root)[1]
    with open(path, "rb") as handle:
        return handle.read()


_KERNEL_NAMES = {}


def _library_call(node):
    if not isinstance(node, ast.Call) or not node.args or not isinstance(node.args[0], ast.Constant) or not isinstance(node.args[0].value, str):
        return None
    func = node.func
    named = func.id if isinstance(func, ast.Name) else func.attr if isinstance(func, ast.Attribute) else None
    if named != "library":
        return None
    kind = node.args[1].value if len(node.args) > 1 and isinstance(node.args[1], ast.Constant) else "c"
    return node.args[0].value + (".cpp" if kind == "c++" else ".c")


def _kernel_names(path):
    """What `path` asks of native.py: ("library", source) for each library("NAME") it calls, ("accessor", name) for each native.NAME it
    reads or imports by name."""
    stat = os.stat(path)
    signature = (stat.st_mtime_ns, stat.st_size)
    held = _KERNEL_NAMES.get(path)
    if held and held[0] == signature:
        return held[1]
    with open(path, "rb") as handle:
        raw = handle.read()
    names = set()
    if b"native" in raw or b"library" in raw:
        tree = ast.parse(raw, path)
        for node in ast.walk(tree):
            source = _library_call(node)
            if source:
                names.add(("library", source))
            elif isinstance(node, ast.Attribute) and isinstance(node.value, ast.Name) and node.value.id == "native":
                names.add(("accessor", node.attr))
            elif isinstance(node, ast.ImportFrom) and (node.module or "").endswith("native"):
                names.update(("accessor", alias.name) for alias in node.names)
    _KERNEL_NAMES[path] = (signature, names)
    return names


def _accessors(native_path):
    """{function of native.py: the kernel source its library() call compiles}."""
    with open(native_path, "rb") as handle:
        tree = ast.parse(handle.read(), native_path)
    found = {}
    for node in tree.body:
        if isinstance(node, ast.FunctionDef):
            sources = {s for s in map(_library_call, ast.walk(node)) if s}
            if len(sources) == 1 and node.name != "library":
                found[node.name] = sources.pop()
    return found


def kernels(files):
    """The C and C++ kernels of bake/shared/native.py that the modules of `files` load: a native.NAME() accessor's source (story_sweeps.c for
    native.story_sweeps()) or a library("NAME") call's, when native.py is among `files`. A kernel no module of `files` loads stays out of
    their key."""
    natives = [f for f in files if os.path.basename(f) == "native.py"]
    if not natives:
        return []
    folder = os.path.dirname(natives[0])
    accessors = _accessors(natives[0])
    sources = set()
    for path in files:
        if path in natives:
            continue
        for how, name in _kernel_names(path):
            if how == "library":
                sources.add(name)
            elif name in accessors:
                sources.add(accessors[name])
    return sorted(os.path.join(folder, s) for s in sources if os.path.exists(os.path.join(folder, s)))


def code_and_kernels(*entries, root=ROOTS, stop=()):
    """Every file a code key holds of `entries`: the modules of their import graph (code_files()) and the C and C++ kernels native.py
    compiles when it is among them (kernels()). code_key() and every kept state's key (bake/shared/surface_resume.py) take their code here."""
    files = code_files(*entries, root=root, stop=stop)
    return files + kernels(files)


def code_key(*entries, root=ROOTS, stop=()):
    """The sha256 of the code `entries` run: each file of code_and_kernels() by its path under `root`, a module by its syntax tree
    without docstrings (a comment or docstring edit keeps the key), a C kernel by its bytes, and the Python and numpy versions.
    Cached per process by the files' identity and timestamps, so a cache asking once a tile reads no file twice."""
    files = code_and_kernels(*entries, root=root, stop=stop)
    signature = []
    for path in files:
        signature.append((path, code_ran.source_stamp(path)))
    signature = tuple(signature)
    held = _KEYS.get((root, entries, stop))
    if held and held[0] == signature:
        return held[1]
    digest = hashlib.sha256(VERSION)
    digest.update(versions().encode() + b"\0")
    for path in files:
        data = source_bytes(path, root)
        name = module_name(path, root).encode()
        digest.update(b"%d\0%s\0%d\0" % (len(name), name, len(data)))
        digest.update(data)
    key = digest.hexdigest()
    _KEYS[(root, entries, stop)] = (signature, key)
    return key


def _godot_step(scripts, project=PROJECT):
    """A Godot step's files under `project`: its reach and project.godot."""
    return sorted(set(gd_files(*scripts, root=project)) | {GODOT_PROJECT})


GODOT_ENGINE = "godot engine"
_ENGINE = {}


def godot_engine():
    """The `--version` text of the Godot run.sh starts (GODOT_BIN, else godot or godot4 on the PATH), "missing" where none runs."""
    from bake.shared import paths
    import shutil
    import subprocess
    given = paths.machine_settings().get("GODOT_BIN") or ""
    engine = given if os.access(given, os.X_OK) else shutil.which("godot") or shutil.which("godot4") or ""
    if engine not in _ENGINE:
        try:
            _ENGINE[engine] = subprocess.run([engine, "--version"], capture_output=True, text=True, timeout=60).stdout.strip() or "missing"
        except (OSError, subprocess.SubprocessError):
            _ENGINE[engine] = "missing"
    return _ENGINE[engine]


def godot_file_sums(scripts, skip=(), project=PROJECT):
    """{file under the project: code_sha()} of a Godot step's files (_godot_step()) but `skip`."""
    return {rel: code_sha(os.path.join(project, rel)) for rel in _godot_step(scripts, project) if rel not in skip}


def godot_sums(scripts, skip=(), project=PROJECT):
    """godot_file_sums() and the engine (GODOT_ENGINE): what every Godot step's key and code sums hold. A built C++ library is no bake code (the
    user, 2026-12-12: \"All c++ libs are not bake code\"): its descriptor stays a file of the reach, the binary never enters a key."""
    sums = godot_file_sums(scripts, skip, project)
    sums[GODOT_ENGINE] = godot_engine()
    return sums


def code_trigger_paths():
    """Every path under the project, relative, in the code of a step (its import graph and the kernels it compiles): a change of one is a change a
    NEEDS BAKE answer reads."""
    paths = set()
    for step, entries in CODE.items():
        files = code_files(*entries, stop=tuple(n for n in CODE_STOP.get(step, ()) if n not in NO_BYTES))
        paths.update(os.path.relpath(f, PROJECT).replace(os.sep, "/") for f in files + kernels(files))
    return paths


def module_trigger_paths(*entries):
    """Every path under the project, relative, that the modules `entries` import (code_files()): a change of one is a change a tool's
    freshness answer outside the bake reads (the found tool's authoring triggers)."""
    return {os.path.relpath(f, PROJECT).replace(os.sep, "/") for f in code_files(*entries)}


@code_ran.for_caller
def stamp_code(manifest_path):
    """What bake_inputs.py stamp holds of the code: the Python steps' code keys, and for each Godot step not its
    script keys but the output it made, as the release's manifest records it (the `arg:settle|census` input sums of
    data/world/manifest.json, `missing` where it has none). Freshness follows the outputs (FIX.358: a Godot change that
    leaves the outputs unchanged stales nothing). The outputs themselves cannot be read without running Godot, which the stamp must
    not do (it is asked before every test run); so the recorded sums stand for them, and a release bake that changes a Godot output
    changes its sum and the stamp."""
    keys = {step: code_key(*entries, stop=CODE_STOP.get(step, ())) for step, entries in CODE.items()}
    try:
        with open(manifest_path) as handle:
            held = json.load(handle).get("inputs", {})
    except (OSError, ValueError):
        held = {}
    for name in ("settle", "census"):
        keys["godot " + name] = held.get("arg:" + name, "missing")
    return keys


def key(parts):
    """The sha256 of a named slice: {name: str | bytes | json-able}, by name."""
    digest = hashlib.sha256(VERSION)
    for name in sorted(parts):
        value = parts[name]
        if not isinstance(value, bytes):
            value = (value if isinstance(value, str) else json.dumps(value, sort_keys=True)).encode()
        digest.update(b"%d\0%s\0%d\0" % (len(name), name.encode(), len(value)))
        digest.update(value)
    return digest.hexdigest()


WARNING_KEYS = "gdscript/warnings/"


def project_bytes(text):
    """project.godot as a bake input: without its GDScript warning settings ([debug] `gdscript/warnings/...`, directory_rules'
    several lines included), and without a section those leave empty. The warnings decide only which scripts an editor or debug
    run refuses (FEAT.379, ADR 0173), never what a bake step computes; any other setting still counts. A file holding none of
    them gives its own bytes, so the sums bakes recorded before stay valid."""
    out, section, held, skipping, depth = [], None, [], False, 0
    def close():
        if section is not None and (section[0].strip() != "[debug]" or any(line.strip() for line in held)):
            out.extend(section + held)
    for line in text.splitlines(keepends=True):
        if skipping:
            depth += line.count("{") - line.count("}")
            skipping = depth > 0
            continue
        if line.startswith("[") and line.rstrip().endswith("]"):
            close()
            section, held = [line], []
            continue
        if line.startswith(WARNING_KEYS):
            depth = line.count("{") - line.count("}")
            skipping = depth > 0
            continue
        (held if section is not None else out).append(line)
    close()
    return "".join(out)


def _project_sha(path):
    """The sum of project.godot as a Godot step's code file: project_bytes()."""
    with open(path, encoding="utf-8") as handle:
        return hashlib.sha256(project_bytes(handle.read()).encode("utf-8")).hexdigest()


def code_sha(path):
    """The sum of one file of a Godot step: project.godot by project_bytes(), a script by gd_code(), a Python module by source_bytes()
    (its syntax tree without docstrings, as code_key() holds it), the found layer by found_layer.sum_of(), any other file by its bytes;
    "missing" where it is not there."""
    if not os.path.isfile(path):
        return "missing"
    if found_layer.is_found(path):
        return found_layer.sum_of(path)
    if os.path.basename(path) == GODOT_PROJECT:
        return _project_sha(path)
    if path.endswith(".py"):
        return hashlib.sha256(source_bytes(path)).hexdigest()
    if path.endswith(".gd"):
        with open(path, encoding="utf-8", errors="replace") as handle:
            return hashlib.sha256(gd_code(handle.read()).encode("utf-8")).hexdigest()
    return file_sha(path)


def gd_code(text):
    """A script's text as its key holds it: without its comments, its lines' trailing blanks and its empty lines, so a comment-only
    edit keeps the key."""
    kept = _GD_TOKENS.sub(lambda found: "" if found.group(0).startswith("#") else found.group(0).replace("\n", "\0"), text)
    return "\n".join(line for line in (line.rstrip() for line in kept.splitlines()) if line)


@code_ran.for_caller
def file_sha(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(1 << 20), b""):
            digest.update(chunk)
    return digest.hexdigest()


@code_ran.for_caller
def tree_sums(path):
    """{relative name: sha256} of every file under a folder (or the file itself under "")."""
    if os.path.isfile(path):
        return {"": file_sha(path)}
    out = {}
    for base, dirs, files in os.walk(path):
        dirs[:] = sorted(d for d in dirs if d != "__pycache__")
        for name in sorted(files):
            full = os.path.join(base, name)
            out[os.path.relpath(full, path).replace(os.sep, "/")] = file_sha(full)
    return out















def knobs(environ=None):
    """{name: value} of the KNOBS set in the environment that can change what a bake makes (not RUN_KNOBS)."""
    return {k: v for k, v in common.knobs(KNOBS, environ).items() if k not in RUN_KNOBS}
