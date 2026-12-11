"""The bake's one declaration (BAKE.2): what a bake reads, which code it runs, the knobs it obeys and the files it writes.

What the bake as a whole reads (INPUTS, their sums, the record written beside a bake, the gate's kind of a path): bake/bake_inputs.py.

CODE     the modules each step runs: the import graph of its entry module (code_files()), and the Godot steps' scripts with what
         they reach (gd_files(): class names, preload and load at every level). The world bake's graph stops at the planes stage's entry (CODE_STOP: world_bake.py imports it in
         planes_stage() alone), so a module only the planes stage runs is the planes step's code and not the earlier stages'. A module's key is its syntax tree without docstrings (code_key()), so a comment or a docstring
         edit keeps every key and every cache.
KNOBS    the environment names the bake's code reads (knobs() records the set ones).
OUTPUTS  every file a bake writes into its out folder, with where it is kept (`world`: the store's world pack; `git`: committed
         beside it) and whether the client loads it.

A bake writes OUT/manifest.json (write()): every input's sha256, the code's key and each code file's sum, the knobs seen, every
output's sha256 and bytes. bake/needs.py holds it against the tree (the one NEEDS BAKE answer). Consumers: the quick tile cache (surface_tile), the surface and stamp resume
(surface_resume), the Arda cache (arda_cache), gate_auto.kind_of, store_check's world pack, height_quick_world.sh's stamp,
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
# Where the bake's modules are found, as on sys.path: its commands in tools/ (world_bake.py ...) and the package
# `bake` in the project. A module's name in a code key is its path under the root it was found in (world_bake.py, bake/land/story.py).
ROOTS = (TOOLS, PROJECT)
VERSION = b"bake-manifest 2"
SCHEMA = 1




from bake.shared import common, step_rows  # noqa: E402

NO_BYTES = ("bake.shared.manifest", "bake.bake_inputs")
_DECLARED = step_rows.read(PROJECT)
_CODES = step_rows.codes(_DECLARED)
CODE = {name: tuple(record["python"]) for name, record in _CODES.items()}
CODE_STOP = {name: tuple(record.get("stop", ())) + ("bake.needs",) + NO_BYTES for name, record in _CODES.items()}
GODOT_CODE = {
    "layout_rooms": ("bake/steps/layout_rooms.gd", "bake/layout_rooms/transform_layout_rooms.py"),
    "settle": ("bake/steps/found_tool.gd", "bake/steps/bake_facts.gd"),
    "census": ("bake/steps/found_tool.gd", "bake/steps/bake_facts.gd"),
    "ledges": ("bake/steps/ledge_input.gd", "bake/steps/bake_ways.gd", "bake/ground/ground_ledges.gd", "bake/ground/ground_ways.gd"),
    "edge_land": ("bake/steps/edge_land.gd", "bake/edge_land/transform_edge_land.py", "bake/edges/edge_pieces.py", "bake/shared/store.py", "bake/shared/dirty.py",
                  "bake/edge_land/answers.py", "bake/edge_land/land_cells.py", "bake/edge_land/land_cells_step.py", "bake/edge_land/side_banks.py", "bake/shape_checks.py", "bake/shared/land_codecs.py", "bake/shared/world_io.py",
                  "bake/shared/fineio.py"),
    # the way bake (FIX.795): every way up or down placed by the rules on stage 1's land; stage 2 fits and seats them (--ways); FIX.794:
    # every way through a side (WaySides) of the edge table
    "ways": ("bake/steps/bake_ways.gd", "bake/ways/way_rules.gd", "src/shared/map/way_records.gd"),
    "far_tiles": ("bake/steps/far_tiles.gd",),
}

STOP = ("bake.needs",) + NO_BYTES
BAKE_TOOLS = "bake/tools/"


class StepCode(NamedTuple):
    """One step's code: `python` entry modules (their import graph, `stop` not entered), `godot` scripts (godot_sums()), `data` files
    by their bytes."""
    python: tuple = ()
    stop: tuple = STOP
    godot: tuple = ()
    data: tuple = ()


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
    STEP_CODE[_name] = StepCode(_python, tuple(_extra) + STOP, _godot, tuple(_record.get("data", ())))
FAR_HARNESS = STEP_CODE["far_levels"].godot[0]
FAR_PRODUCER = step_rows.rows(_DECLARED)["far_levels"]["shader_reach"][0]


TOOL_CODE = {
    "verify": StepCode(("bake.tools.verify",), ("bake.needs", "bake.shared.manifest")),
}


PIECE_KINDS = {
    "ingest": ("room", "exit", "cell", "room.rr", "room.pm", "reading", "entry"),
    "facts": ("fact",),
    "people": ("people",),
    "rooms": ("room_fact", "room_fact_reads"),
    "edges": (
        "edge", "door", "exit_door", "side_row", "frame", "world_moved", "model", "edge_land", "edge_table",
        "edge_room", "edge_reads", "edge_kept", "edge_fact",
    ),
    "layout_rooms": ("layout_room", "layout_space", "layout_stair"),
    "mountain": ("mountain_block",),
    "surface": (
        "surface_tile", "surface_border", "surface_crag_band", "surface_blade_band", "surface_river", "surface_drain",
        "surface_plate", "surface_room_cuts", "surface_corridor", "surface_lip_line", "surface_fill_hole",
        "land_block", "land_block_stamp", "water_reach", "water_window", "water_lines", "water_sheet",
    ),
    "side_view": ("side_view:key", "side_view:land", "side_view:world", "side_view:global"),
    "side_first": ("side_first:cand",),
    "side_plan": ("side_plan:given",),
    "side_laid": ("side_laid:cand",),
    "side_models": ("side_models:size",),
    "far_levels": ("far_levels.drawn_by",),
    "edge_land": ("land_asked", "land_answer"),
    "land_cells": ("land_cells",),
    "side_bank": ("side_bank",),
    "layout": ("baked_layout", "baked_ground", "baked_room", "baked_space", "baked_export"),
    "verify": ("verify_verdict",),
}

_TILE_RECORDS = r"(?:room|ledge|ctx|tile|tile_in|order|code)"
_LAND_PASS = r"[^.]+\.(?:real|trial-a|trial-b)"
RELEASE_RECEIPT_TAGS = ("2", "2p", "3l", "3", "3r", "4", "5", "6e", "6c", "6w", "7", "8s", "8r", "8", "8o", "8i", "8x", "8f")
PIECE_PATTERNS = tuple(map(re.compile, (
    rf"(?P<step>land\.{_LAND_PASS})\.(?:area|code)",
    rf"(?P<step>solve_regions\.{_LAND_PASS})\.(?:window|code)",
    rf"(?P<step>(?:paint|cover_field)\.[^.]+|far_levels|far_packed|land_inputs)\.{_TILE_RECORDS}",
    rf"(?P<step>planes\.[^.]+)\.(?:{_TILE_RECORDS}|plane)",
    r"(?P<step>planes\.[^.]+\.(?:join\.(?:banks|ways|mouths|decks_banks)|room_planes\.solve))(?:\.code)?",
    r"(?P<step>planes\.[^.]+\.join_sheet)\.(?:sheet|code)",
    r"(?P<step>planes\.[^.]+\.join_window)\.(?:window|code)",
    r"(?P<step>(?:frame_land|frame_storeys|side_census)_view):(?:in|common)",
    r"(?P<step>frame_land|frame_storeys|side_census):out",
    rf"(?P<step>release_(?:{'|'.join(RELEASE_RECEIPT_TAGS)}))\.run",
)))


def _piece_owners(rows):
    owners = {}
    for step, kinds in rows.items():
        for kind in kinds:
            if kind in owners:
                raise ValueError(f"piece kind {kind!r} is declared by {owners[kind]} and {step}")
            owners[kind] = step
    return owners


_PIECE_OWNERS = _piece_owners(PIECE_KINDS)


def piece_owner(kind):
    owner = _PIECE_OWNERS.get(kind)
    if owner is not None:
        return owner
    if kind.endswith(".code"):
        step = kind.removesuffix(".code")
        if step in STEP_CODE or step in TOOL_CODE:
            return step
    for pattern in PIECE_PATTERNS:
        match = pattern.fullmatch(kind)
        if match:
            return match["step"]
    return None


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


def tool_files(name, root=ROOTS):
    """The Python files a check's key holds (its TOOL_CODE row's import graph): bake tools and the bake modules they read."""
    row = tool_row(name)
    return code_files(*row.python, root=root, stop=row.stop) if row.python else []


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
    """The key of what a step reads that no run records: its Godot reach and data files (a mixed step's Godot half, ADR 0314), "" for none.
    The one static code rule outside NEEDS BAKE; the Python half is bake/shared/code_ran.py's record."""
    _table, row = code_row(step)
    if not row.godot and not row.data:
        return ""
    parts = godot_sums(row.godot, project=project) if row.godot else {}
    for rel in row.data:
        parts[rel] = _code_sha(os.path.join(project, rel))
    return key(parts)


def _row_code(row, root, project):
    python = code_key(*row.python, root=root, stop=row.stop) if row.python else ""
    if not row.godot and not row.data:
        return python
    parts = godot_sums(row.godot, project=project) if row.godot else {}
    for rel in row.data:
        parts[rel] = _code_sha(os.path.join(project, rel))
    parts["python"] = python
    return key(parts)


# The environment the bake's code reads (grep of os.environ in its graph, 2026-10-29). BAKE.9 restricts them to one reader.
KNOBS = (
    "BAKE_STOP_AFTER", "BAKE_WORKERS", "BAKE_JOBS", "MUME_BAKE_NATIVE", "MUME_PLANES_IN_PROCESS",
    "PF_LAND_FEATURES", "PF_MASSIFS", "PF_MASSIF_DEBUG", "PF_OUT",
    "PF_SIDE_FACTS", "PF_SIDE_STRIPS", "PF_STEPS", "PF_STEP_DEBUG", "PF_TERRAIN_MASS",
    "PF_WORD_CLIFFS",
    "PLACE_BY_HAND_LAYER", "SHAPE_LAND_ONLY", "PYTHONHASHSEED", "MUME_BAKE_ARDA_CACHE", "MUME_BAKE_CALL_CACHE",
    "MUME_BAKE_TRACE", "MUME_BAKE_RUNS", "MUME_BAKE_SNAPSHOT_RUN", "MUME_BAKE_JOIN_CASE",
)
# The knobs that change how a bake runs, not what it makes (workers, traces, caches keyed by their own inputs, where snapshots go, the C
# kernels with their Python twins), not recorded: two bakes of the same inputs differ by none of them (BAKE.17: a release's run folder
# made the same bake's manifest.json differ). PYTHONHASHSEED stays: every entry pins it to 0.
RUN_KNOBS = ("BAKE_WORKERS", "BAKE_JOBS", "MUME_BAKE_TRACE", "MUME_BAKE_RUNS", "MUME_BAKE_SNAPSHOT_RUN", "MUME_BAKE_ARDA_CACHE",
             "MUME_BAKE_CALL_CACHE", "MUME_BAKE_NATIVE", "MUME_PLANES_IN_PROCESS", "MUME_BAKE_JOIN_CASE")

# name -> (kept: "world" the store's world pack, "git" committed, "bake" only in the bake's folder; whether the client loads it)
OUTPUTS = {
    "classes.bin": ("world", True),
    "cuts.bin": ("world", True),
    "faces.bin": ("world", True),
    "cover.bin": ("world", True),               # the land cover map (bake/surface/cover_stage.py, FEAT.290): the land shader's ground kinds a cell
    "cover.json": ("world", False),             # each open room's cover record and why, the census (the room dossier, checks)
    "cover.bin": ("world", True),               # the land cover map (bake/surface/cover_stage.py, FEAT.290): the land shader's ground kinds a cell
    "cover.json": ("world", False),             # each open room's cover record and why, the census (the room dossier, checks)
    "ground_field.bin": ("world", True),
    "far_levels.0.bin": ("world", True),
    "land_inputs.bin": ("world", True),
    "far_levels.1.bin": ("world", True),
    "far_levels.2.bin": ("world", True),
    "far_levels.3.bin": ("world", True),
    "found_land.json": ("world", True),         # the placement answers on this bake's land (BAKE.16 step 1): written after the bake by the
                                                # found tool's `land` verb (release.sh), then the manifest again; read by MapOverlay.found_land
    "layout.var": ("world", True),
    "room_rows.bin": ("world", True),
    "overlay.var": ("world", True),
    "ground.bin": ("world", True),
    "height.bin": ("world", True),
    "height_fine.bin": ("world", True),         # a file of the world pack since the world branch (store_check.py, FIX.327)
    "heights.json": ("world", True),
    "ledges.json": ("world", True),
    "front_stairs.json": ("git", True),
    "rooms.json.gz": ("world", True),
    "ways.json.gz": ("world", True),             # the way records (FIX.795): bake_ways.gd's, fitted and seated (bake/ways/way_records.py); WayRecords
    "paint.bin": ("world", True),
    "paint_classes.bin": ("world", False),      # the planes stage's and the crags' own (rock footprints, gravel bars); the game reads the cover
                                                # map instead (FEAT.290: no reader in src/, tests/test_cover_forbid.py); its removal: FEAT.290's follow-up
    "paint_ways.bin": ("world", True),
    "planes_faces.json": ("world", False),
    "sea_mask.bin": ("world", True),
    "land_cells.bin": ("world", True),
    "side_banks.json": ("world", True),
    "far_rivers.bin": ("bake", False),           # the far rivers' own blue for the planes tiles (bake/arda_rivers.far_blue(), FIX.372)
    "sea_mask.json": ("world", True),
    "side_probes.json": ("world", False),
    "surface.json": ("world", True),
    "surface_mask.bin": ("world", True),
    "unstacked_ups.json": ("world", False),
    "shell_rooms.json": ("bake", False),         # the rooms and frames the cave shell bakes (bake/cave_shell/shell_members.py, release step 6c): the frames' land reads them (bake/side_pieces/frame_land.py)
    "hand_receipts.json": ("bake", False),      # every hand row's answer (bake/inputs/hand_receipts.py, FIX.832): checked after the bake, not in the store's pack
    "water.bin": ("world", True),
    "water.json": ("world", True),
    "water_sheet.bin": ("world", True),         # the water's sheet and falls (water S2+S3): the client's WorldSurface.load_water_sheet()
    "side_kinds.json": ("bake", False),         # the planes stage's side-kinds table on this bake's land (BAKE.12): its sha is the record; not in
                                                # the store's pack, not committed (tools/side_kinds.py regenerates it for a census)
    "corridors.bin": ("bake", False),           # check-only (BAKE.20 item 2): shape_checks / word_cliffs / planes read it in the bake's folder; no client or
    "rock.bin": ("bake", False),                # shipped reader. Written by the one flush as before, kept in the bake's folder, not in the store's pack
    "world.json": ("git", True),
    "massifs.json": ("git", True),
    "sites.json": ("git", False),               # the site per space (bake/planes/sites.py, FEAT.224 package 5): hand > reading > rule pass, written at the
                                                # start of the planes stage from the edge table the bake read; the land and side steps will read it
    "people.json": ("git", True),               # which people built each room (O1 place.people, ADR 0231; bake/people/transform_people.py's export, ADR 0256): by the
                                                # release's people step before any Godot step (--people), held and copied here by the world bake;
                                                # read by bake/inputs/folk.py people_of() and the game's PlacePeople
    "play_zones.json": ("git", True),           # the play scale and zone per room (bake/play_zones.py, FEAT.268): read by PlayZone
    "room_floors.json": ("git", True),          # the floor each room's words state, on every terrain (bake/rooms/room_floors.py, B9 FIX.444): read by RoomFloors
    "mouth_seats.json": ("git", True),          # the cave mouths' seats on the land the planes stage raised for them (bake/planes/mouth_land.py, FEAT.224):
                                                # its own file, not the edge table's (one writer a file); read by CaveMouth.seat_of()
    "landform_groups.json": ("world", True),    # land_compile's objects (FEAT.226), compiled at the bake's start (world_bake.py land_objects()):
    "room_land.json.gz": ("world", True),       # bake/land/landform_field.py reads them (the solve's hills, the sides' hill land); in the world pack, read by the room record and card
    "masses.json": ("bake", False),             # the coarse bodies' forest and marsh cells (bake/coarse_plan/coarse_bodies.py); P1.6 moves it to the world pack when the client draws it
    "sides.json": ("bake", False),              # the fine pass's plan per edge key (bake/side_pieces/side_compose.py): blockers, courses, enclosures, entrances; P1.5 places the pieces
    "side_land.json": ("bake", False),          # the high banks' flights down to the water (bake/side_pieces/side_land.py, P1.8): their treads' stones go into side_pieces.bin
    "cave_shell.bin": ("world", True),          # the cave shell of the waves' caves (bake/cave_shell/step.py in_bake(), FEAT.212): its tiles, rooms' fields
    "play_zones_cave.json": ("bake", False),    # the cave shell's floors for the play zones (bake/cave_shell/zones.py, FEAT.212): read by bake/play_zones.py
    "side_pieces.bin": ("world", True),         # the pieces of every composed side on the final land (bake/side_pieces/side_pieces.py, P1.5): by tile, 21 bytes a piece; the client's SideDraw reads it (P1.6)
    "side_ways.json.gz": ("world", False),      # the corridors the side stage held (T3), beside side_pieces.bin (bake/side_pieces/side_frames.py ways_doc(), FIX.833): the
                                                # census of the drawn file reads it (bake/tools/place_walls_census.py, tests/test_exit_windows.py); no client reader
    "ground_owners.json.gz": ("world", False),  # who draws the ground at every point (bake/ground_owners/ground_owners.py, fact ground.owner): by frame, storey and cell, rects with one owner a state
    "frame_land.bin": ("world", True),          # each local frame's own land and water (bake/side_pieces/frame_land.py, FEAT.231): heights, faces, bodies; the client draws it (step C)
    "edges.json.gz": ("git", True),             # the edge table with the coarse marks (P1.1 writes it by Godot, the land stage adds `coarse`)
    "steps.json": ("git", True),
    "manifest.json": ("git", False),
}
from bake.shared import godot_variant  # noqa: E402

for _name in godot_variant.TWINNED:
    OUTPUTS[godot_variant.twin_name(_name)] = ("world", True)
    OUTPUTS[_name] = (OUTPUTS[_name][0], False)
# The outputs only the bake's own checks read, never the client: kept "bake", so never in the store's world pack (tests/test_bake_manifest.py).
CHECK_ONLY = frozenset({"corridors.bin", "rock.bin", "far_rivers.bin"})
RELEASE_COMMITS = ("data/store.json", "data/overlays/found.json", "data/overlays/readings_sides.json")
# Files of the world pack that another tool writes into data/world (not the bake): tools/reading_targets.py.
PACK_EXTRAS = {"world": ("reading_targets.json",)}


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


# =============================================================================================================================
# The code
# =============================================================================================================================
_PARSED_SOURCE: dict = {}   # (package, source bytes) -> ([module names], normalised source): the same source in a copied tree (FIX.814)
_PARSED: dict = {}          # (root, path) -> ((mtime_ns, size), [module names], normalised source)
_KEYS: dict = {}            # (root, entries) -> (signature, key)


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
    sum code_file_sums() records and the record of a bake."""
    return ast.dump(_strip_docstrings(tree), annotate_fields=False).encode()


def _parse(path, root):
    root = root_of(path, root)
    stat = os.stat(path)
    signature = (stat.st_mtime_ns, stat.st_size)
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
            stack.append(parent)                   # a package's __init__ runs before its module
        stack += _parse(path, root)[0]
    return sorted(seen)


_GD_LOAD = re.compile(r'(?:preload|load)\(\s*"res://([^"]+\.(?:gd|c|tscn|tres))"')
_GD_EXTENDS = re.compile(r'^\s*extends\s+"res://([^"]+\.gd)"', re.M)
_GD_RES = re.compile(r'\bpath="res://([^"]+\.(?:gd|tscn|tres))"')
_GD_DATA = re.compile(r'"res://(data/[^"]+)"')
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


_GD_STRIPPED: dict = {}     # (text, strings) -> stripped text: gd_files() reads the same scripts for every Godot step (FIX.814)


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
    ResourceFormatLoader or ResourceFormatSaver (the engine registers every such global class), project.godot's boot splash and theme,
    and the extensions the engine's extension list names."""
    scripts = []
    for rel in sorted(set(classes.values())):
        with open(os.path.join(root, rel), encoding="utf-8", errors="replace") as handle:
            if _GD_ENGINE_LOADER.search(_gd_strip(handle.read(), True)):
                scripts.append(rel)
    files = []
    try:
        with open(os.path.join(root, GODOT_PROJECT), encoding="utf-8") as handle:
            files += _GD_BOOT_SETTING.findall(handle.read())
    except OSError:
        pass
    try:
        with open(os.path.join(root, GODOT_EXTENSION_LIST), encoding="utf-8") as handle:
            files += [line.strip()[len("res://"):] for line in handle if line.strip().startswith("res://")]
    except OSError:
        pass
    return scripts + [rel for rel in files if rel.endswith(".tres")], [rel for rel in files if not rel.endswith(".tres")]


def gd_files(*scripts, root=PROJECT):
    """The Godot steps' reach (BAKE.10 C3, G1): the scripts, and every script any of them names, at every level and without a depth
    limit, sorted (paths under `root`): a class by its class_name (outside comments and strings), an autoload by its name, `extends`
    and preload/load by a res:// literal (a scene or resource by the scripts its `path=` lines name). The autoloads project.godot names
    are entries too (the engine starts them with any script run). This is what the steps run, so a change in it is a change the Godot
    outputs (settle, census, ledges) may show, so it needs a bake (bake/needs.py). A load by a computed path cannot be followed: tests/test_godot_reach.py forbids it in the reach. The data files a
    script names by a res://data/ literal are in it too (_GD_DATA), but a bake output (bake_output()): a word table's edit needs a bake."""
    classes = dict(_gd_classes(root))
    autoloads = _gd_autoloads(root)
    for name, rel in autoloads.items():
        classes.setdefault(name, rel)
    boot_scripts, boot_files = _gd_boot(root, classes)
    seen = {rel: True for rel in boot_files if os.path.isfile(os.path.join(root, rel))}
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
        stack += _GD_LOAD.findall(_gd_strip(text, True))
        stack += _GD_EXTENDS.findall(_gd_strip(text, True))
        for data in _GD_DATA.findall(_gd_strip(text, True)):
            data = data.rstrip("/")
            if bake_output(data):
                continue
            full = os.path.join(root, data)
            if os.path.isdir(full):
                seen.update({os.path.relpath(os.path.join(base, name), root).replace(os.sep, "/"): True
                             for base, _dirs, names in os.walk(full) for name in names})
            elif os.path.isfile(full):
                seen[data] = True
        code = _gd_strip(text, False)
        stack += [classes[word] for word in sorted(set(re.findall(r"\b[A-Za-z_]\w+\b", code))) if word in classes]
    return sorted(seen)


def godot_reach():
    """Every path under the project whose change can change what the Godot steps write: _godot_step() of GODOT_CODE's scripts."""
    return set(_godot_step(sorted({rel for scripts in GODOT_CODE.values() for rel in scripts})))


def _versions():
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


KERNEL_SOURCES = (".c", ".cpp", ".h")  # what native.py compiles, in every code key that holds native.py


def kernels(files):
    """The C and C++ kernels bake/shared/native.py compiles (story_sweeps.c, mountain_kernels.cpp), when it is among `files`."""
    return sorted(os.path.join(os.path.dirname(f), k) for f in files if os.path.basename(f) == "native.py"
                  for k in os.listdir(os.path.dirname(f)) if k.endswith(KERNEL_SOURCES))


def code_and_kernels(*entries, root=ROOTS, stop=()):
    """Every file a code key holds of `entries`: the modules of their import graph (code_files()) and the C and C++ kernels native.py
    compiles when it is among them (kernels()). code_key() and every kept state's key (bake/shared/surface_resume.py) take their code here."""
    files = code_files(*entries, root=root, stop=stop)
    return files + kernels(files)


def code_key(*entries, root=ROOTS, stop=()):
    """The sha256 of the code `entries` run: each file of code_and_kernels() by its path under `root`, a module by its syntax tree
    without docstrings (a comment or docstring edit keeps the key), a C kernel by its bytes, and the Python and numpy versions.
    Cached per process by the files' (mtime, size), so a cache asking once a tile reads no file twice."""
    files = code_and_kernels(*entries, root=root, stop=stop)
    signature = []
    for path in files:
        stat = os.stat(path)
        signature.append((path, stat.st_mtime_ns, stat.st_size))
    signature = tuple(signature)
    held = _KEYS.get((root, entries, stop))
    if held and held[0] == signature:
        return held[1]
    digest = hashlib.sha256(VERSION)
    digest.update(_versions().encode() + b"\0")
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
    """{file under the project: _code_sha()} of a Godot step's files (_godot_step()) but `skip`."""
    return {rel: _code_sha(os.path.join(project, rel)) for rel in _godot_step(scripts, project) if rel not in skip}


NATIVE_PLATFORM = {"linux": "linux.x86_64", "win32": "windows.x86_64", "darwin": "macos"}


def native_builds(rels, project=PROJECT):
    """{library under the project: sha256} of the built native library each `.gdextension` of `rels` loads on this platform ("missing" where it
    is not built): the descriptor names a library, the library is the code."""
    platform = NATIVE_PLATFORM.get(sys.platform, sys.platform)
    out = {}
    for rel in rels:
        if not rel.endswith(".gdextension") or not os.path.isfile(os.path.join(project, rel)):
            continue
        with open(os.path.join(project, rel), encoding="utf-8") as handle:
            for line in handle:
                name, _, value = line.partition("=")
                if name.strip() == platform:
                    library = value.strip().strip('"').replace("res://", "", 1)
                    path = os.path.join(project, library)
                    out[library] = "missing"
                    if os.path.isfile(path):
                        with open(path, "rb") as built:
                            out[library] = hashlib.sha256(built.read()).hexdigest()
    return out


def godot_sums(scripts, skip=(), project=PROJECT):
    """godot_file_sums(), the native libraries their extensions load (native_builds()) and the engine (GODOT_ENGINE): what every Godot step's key
    and code sums hold."""
    sums = godot_file_sums(scripts, skip, project)
    sums.update(native_builds(sorted(sums), project))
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


def code_keys():
    """{step: key} of every step of CODE and GODOT_CODE."""
    keys = {step: code_key(*entries, stop=CODE_STOP.get(step, ())) for step, entries in CODE.items()}
    for step, scripts in GODOT_CODE.items():
        keys[step] = key(godot_sums(scripts))
    return keys


def stamp_code(project=PROJECT):
    """What the quick world's stamp (height_quick_world.sh) holds of the code: the Python steps' code keys, and for each Godot step not its
    script keys but the output it made, as the release's manifest records it (the `arg:settle|census|ledges` input sums of
    data/world/manifest.json, `missing` where it has none). Freshness follows the outputs (FIX.358: a Godot change that
    leaves the outputs unchanged stales nothing). The outputs themselves cannot be read without running Godot, which the stamp must
    not do (it is asked before every test run); so the recorded sums stand for them, and a release bake that changes a Godot output
    changes its sum and the stamp."""
    keys = {step: code_key(*entries, stop=CODE_STOP.get(step, ())) for step, entries in CODE.items()}
    try:
        with open(os.path.join(project, "data", "world", "manifest.json")) as handle:
            held = json.load(handle).get("inputs", {})
    except (OSError, ValueError):
        held = {}
    for name in ("settle", "census", "ledges"):
        keys["godot " + name] = held.get("arg:" + name, "missing")
    return keys


def python_file_sums(*entries, stop=()):
    """{path under the project: sha256 of what a code key holds of it} of every file of code_and_kernels(entries)."""
    return {os.path.relpath(f, PROJECT).replace(os.sep, "/"): hashlib.sha256(source_bytes(f)).hexdigest()
            for f in code_and_kernels(*entries, stop=stop)}


def code_file_sums():
    """{step: {path under the project: sha256 of what its key holds of it}} of every step: bake/needs.py names the code files
    that changed since a bake by these."""
    out = {step: python_file_sums(*entries, stop=CODE_STOP.get(step, ())) for step, entries in CODE.items()}
    for step, scripts in GODOT_CODE.items():
        out[step] = godot_sums(scripts)
    return out


# =============================================================================================================================
# Keys, inputs, knobs
# =============================================================================================================================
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


def _code_sha(path):
    """The sum of one file of a Godot step: project.godot by project_bytes(), a script by gd_code(), a Python module by source_bytes()
    (its syntax tree without docstrings, as code_key() holds it), any other file by its bytes; "missing" where it is not there."""
    if not os.path.isfile(path):
        return "missing"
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


def file_sha(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(1 << 20), b""):
            digest.update(chunk)
    return digest.hexdigest()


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


# =============================================================================================================================
# The record, the freshness, the gate's kind
# =============================================================================================================================













