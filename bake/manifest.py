"""The bake's one declaration (BAKE.2): what a bake reads, which code it runs, the knobs it obeys and the files it writes.

    python3 bake/manifest.py kind PATH...      bake / godot / not: is PATH a bake input or code, or in the Godot reach (tools/gate_auto.py)
    python3 bake/manifest.py stamp [--map M] [FILE...]   one key over every input and the code (height_quick_world.sh)
    python3 bake/manifest.py files            the inputs, the code and the outputs, one a line
    python3 bake/manifest.py commits          the files a release commits (bake/release.sh)

INPUTS   the files of the checkout the bake reads (paths under the project, a trailing `/` a folder, a `*` a pattern), each with the
         stage that first opens it; the map, the Arda folder and the release's scratch files (settle, census, readings' facts, ledges)
         are named by the bake's arguments (ARGUMENT_INPUTS). Checked against audited release trials (sys.addaudithook on `open` in
         every Python step, the stage read off the stack: 2026-10-29, and 2026-10-30 for BAKE.17 / FEAT.163, which found the planes
         stage's side kinds reading every overlay's hand sides and the vocabulary tables read at import). Only data/world/world.json
         (store_check's map warning in run.sh) is read under data/ and is no input. A tag says where a file is first opened; where a
         change counts is the story passes' (the story passes run read..fine_field before the bake, so a file read there counts
         from `read`).
CODE     the modules each step runs: the import graph of its entry module (code_files()), and the Godot steps' scripts with what
         they reach (gd_files(): class names, preload and load at every level). The world bake's graph stops at the planes stage's entry (CODE_STOP: world_bake.py imports it in
         planes_stage() alone), so a module only the planes stage runs is the planes step's code and not the earlier stages'. A module's key is its syntax tree without docstrings (code_key()), so a comment or a docstring
         edit keeps every key and every cache.
KNOBS    the environment names the bake's code reads (knobs() records the set ones).
OUTPUTS  every file a bake writes into its out folder, with where it is kept (`world`: the store's world pack; `git`: committed
         beside it) and whether the client loads it.

A bake writes OUT/manifest.json (write()): every input's sha256, the code's key and each code file's sum, the knobs seen, every
output's sha256 and bytes (and, since BAKE.10 C3 P1, the first stage that runs each module: bake/code_stages.py). bake/needs.py holds it against the tree (the one NEEDS BAKE answer). Consumers: the quick tile cache (surface_tile), the surface and stamp resume
(surface_resume), the Arda cache (arda_cache), gate_auto.kind_of, store_check's world pack, height_quick_world.sh's stamp,
and bake/needs.py, the one NEEDS BAKE answer."""
from __future__ import annotations

import argparse
import ast
import fnmatch
import hashlib
import json
import os
import re
import sys
from typing import NamedTuple

HERE = os.path.dirname(os.path.abspath(__file__))
PROJECT = os.path.dirname(HERE)
TOOLS = os.path.join(PROJECT, "tools")
# Where the bake's modules are found, as on sys.path: its commands in tools/ (world_bake.py, terrain_facts.py ...) and the package
# `bake` in the project. A module's name in a code key is its path under the root it was found in (world_bake.py, bake/story.py).
ROOTS = (TOOLS, PROJECT)
VERSION = b"bake-manifest 2"
SCHEMA = 1
if PROJECT not in sys.path:    # run as a script: the project on the path for `from bake import ...`
    sys.path.insert(0, PROJECT)


def _hand_layers():
    from bake import hand_layers
    return hand_layers.LAYERS, hand_layers.path_of


_HAND_LAYERS, _hand_path = _hand_layers()
from bake import common  # noqa: E402

# =============================================================================================================================
# The declaration
# =============================================================================================================================
# path under the project -> the stage of world_bake.py that first reads it (snapshots.ORDER), or "facts" (terrain_facts.py, step
# 2 of a release, which world_bake.py reads through --readings), or "godot" (bake_facts.gd, ledge_input.gd).
INPUTS = {
    "data/world/bake.json": "read",                       # the recipe
    "data/overlays/found.json": "read",                   # the spaces' `bake` section and header, summed by what the bake reads
                                                           # (PART_SUMS: bake/spaces.py found_read())
    "data/vocab/step_words.json": "read",                  # bake/vocab.py, read when bake/story.py and planes_faces.py are imported
    "data/vocab/terrain_kinds.json": "read",               # bake/vocab.py (bake/common.py WATER_TERRAINS, at import)
    "data/vocab/directions.json": "read",                  # bake/vocab.py, at import: the compass of most bake modules and the reading facts'
                                                           # rules (tools/terrain_facts.py; tests/test_transform_rules.py's open() audit)
    "data/vocab/landform_words.json": "read",              # bake/lexicon.py, the one landform lexicon (FEAT.226): land_compile at the bake's
                                                           # start (world_bake.py land_objects()), the sides' hill words
    "data/overlays/readings_ceilings.json": "read",        # land_compile's inputs (land_world.load(): ceilings, places, the readings),
                                                           # compiled at the bake's start into OUT/landform_groups.json, room_land.json
    "data/overlays/readings_places.json": "read",          # bake/fine.py (planes) and land_compile (the bake's start)
    "data/overlays/readings_land.json.gz": "read",         # land_compile (the bake's start): the land reading's form, rock and sides
    "data/overlays/readings_places_over.json": "planes",
    "data/overlays/house_census.json": "read",            # FIX.797 H1: the census's models, through the Godot steps' settle house_floors
    "data/overlays/readings_skies.json": "planes",
    "data/overlays/readings_instances.json": "read",       # bake/sites.py (the planes stage); bake/folk.py's people step (a site reading's people), before Godot
    "data/folk_sizes.json": "read",                        # bake/folk.py: the people rows (the people step, before Godot) and their sizes
    "data/overlays/regions.json": "read",                  # bake/regions.py; bake/folk.py's people step (a room's area's and region's people), before Godot
    "data/world/pandora_areas.json": "solve",
    "data/world/pandora_match.json": "solve",
    "data/world/terrain_facts.json": "solve",
    "data/world/relief.json": "solve",                     # bake/knowledge.py (an area's relief reading)
    "data/world/readings/": "read",                        # land_compile (the bake's start), the side kinds' readings, and the reading facts
                                                           # step (tools/transform_facts.py) before the bake -> reading_facts.json (arg:readings)
    "data/overlays/*.json": "planes",                      # the side kinds' hand sides: every overlay's rooms' `boundaries` but
                                                           # readings_sides.json (PART_SUMS: readings_sides.hand_sides())
    "data/overlays/massifs.json": "planes",                # the planes stage (planes_faces_stage.py, massifs.py)
    "data/sides/barrier_words.json": "planes",             # the planes stage's side-kinds stage (tools/side_kinds.py stage(), BAKE.12):
    "data/overlays/sides_hand.json": "solve",              # FIX.798 call C: a face line's height statement is a story bound (bake/side_hand.py
                                                           # faces_across(), room_heights()); the planes' side kinds read it again. The side
                                                           # kinds' table is made on the bake's own land, not read from a file; these are
    "data/overlays/place_culture.json": "read",            # tools/place_culture.py's spread: bake/folk.py's people step (a room's people), before Godot
    "data/overlays/readings_place.json": "planes",         # its words, the hand's lines and the waterfronts (the layers' hand sides are
                                                           # readings.json, layout_hand.json, sea_sides_hand.json, listed here)
    "data/props/imported_pieces.json": "solve",            # FEAT.287: a gem piece's `gem` block (size, floor, sink, spots) for its socket's bed
                                                           # (the solve: a gem it refuses adds no bed node, bake/gem_nodes.py)
    "data/vocab/road_words.json": "planes",                # bake/road_surfaces.py (the cover stage): a way's words to its road surface
    "data/props/mouth_frames.json": "planes",              # bake/mouth_frames.py: the cave mouths' frame models (mouth_land.py)
    "data/props/wall_kits.json": "fine_field",
    "data/cave_shell_waves.json": "planes",                # FEAT.212: the caves the shell draws (bake/cave_shell/step.py in_bake(), after the planes)
    "data/cave_shell_pilot.json": "planes",                # FEAT.212: the shell's hand table (a room's finish, shape, tone, a place's rock)
    "data/props/murals.json": "planes",                    # FEAT.212: the sides wall art is on, where the shell dresses a flat face
    "data/world/features.json.gz": "planes",               # land_features.py
    "data/floor_kinds.json": "planes",                     # bake/room_floors.py: the table of the floors the game has a texture for
    "data/world_overlay.json": "planes",
    "data/overlays/readings_water.json": "planes",
    "data/overlays/rock_hand.json": "planes",
    "data/vocab/cover_areas.json": "planes",
    "data/vocab/desolation_words.json": "planes",
    "data/props/hobbit_holes.json": "planes",
    "data/model_doors.json": "planes",
    "data/vocab/room_words.json": "fine_field",
    "data/course_heights.json": "read",
    "data/overlays/readings_materials.json": "read",       # bake/folk.py's people step (a room's own reading of its people), before Godot; bake/room_floors.py
    "data/overlays/pandora_seed.json": "read",
    "data/overlays/relief_climbs.json": "read",
    "data/overlays/relief_scale.json": "read",
    "data/overlays/props.json.gz": "read",
    "data/overlays/readings_light.json": "read",
    "data/overlays/readings_mist.json": "read",
    "data/overlays/readings_ground.json": "read",
    "data/overlays/places_envelopes.json": "read",
    "data/overlays/readings_climbs.json": "read",
}
# the hand's layers, named once in bake/hand_layers.py (BAKE.8: its LAYERS; the only module that names their files)
# (FEAT.137 P3: the landmarks layer is an input since its `fall` facts compile into the story's solve and the water stage, world_bake.py
# bake_water_falls(); a layer read only by verify's verdicts would wait here)
NOT_YET_INPUTS = ()
# each layer with the stage that first opens it (the 2026-10-30 audit; `read` for a layer not seen; land and sea_sides `read`: land_compile
# at the bake's start keeps a canyon wall off their open-water sides, FEAT.289)
HAND_STAGES = {"heights": "solve", "land": "read", "rivers": "land", "sea_sides": "read", "facts": "solve", "layout": "read",
               "readings": "solve", "landmarks": "solve",
               "instances": "read",       # bake/folk.py's people step, before the Godot steps (O1); bake/sites.py at the planes stage
               "gems": "solve",
               "play_zones": "planes"}    # FEAT.268: bake/play_zones.py, at the start of the planes stage (beside the sites)           # FEAT.287: an AWAY gem's bed is a node of the height solve (bake/gem_nodes.py), the beds plates of the surface
INPUTS.update({os.path.relpath(_hand_path(layer), PROJECT).replace(os.sep, "/"): HAND_STAGES.get(layer, "read") for layer in _HAND_LAYERS
               if layer not in NOT_YET_INPUTS})
INPUTS["data/overlays/readings_sides.json"] = "read"
NOT_READ = tuple(os.path.relpath(_hand_path(layer), PROJECT).replace(os.sep, "/") for layer in NOT_YET_INPUTS)
# world_bake.py's arguments that name an input (a file or a folder), and the stage that first reads it: the map, the Arda folder,
# the release's scratch files (the readings' facts, the Godot steps' settle and census, the ledges' plan, which stage 2 changes:
# it counts from fine_field on), and the arguments that may move an INPUTS file elsewhere (their defaults are INPUTS' files).
ARGUMENT_INPUTS = {"map": "read", "arda": "fit", "readings": "solve", "settle": "read", "census": "write", "edges": "fine_field", "edge_land": "fine_field", "ledges": "fine_field", "ways": "planes",
                   "front_stairs": "planes", "rooms": "planes",
                   "people": "read",       # O1: the people step's record (bake/folk.py), held before any stage and read by the land's fronts
                   "recipe": "read", "found": "read", "spaces": "read", "statements": "solve", "facts": "solve", "facts_hand": "solve",
                   "pandora_areas": "solve", "pandora_match": "solve", "relief": "solve",
}

# step -> entry modules (Python) or scripts (Godot, res:// paths under the project)
CODE = {
    "facts": ("transform_facts",),           # the reading facts on the piece store (ADR 0256); its rules tools/terrain_facts.py reading_facts()
    "people": ("bake.transform_people",),    # O1: the release's people step on the piece store (ADR 0256), before the Godot steps; rules bake/folk.py
    "world": ("world_bake",),
    "planes": ("planes_faces_stage",),
    "rooms": ("bake.transform_rooms", "bake.room_facts", "bake.sides"),
    "edges": ("bake.transform_edges",),
    "ground_owners": ("bake.ground_owners",),
    "layout": ("bake.transform_layout",),
}
NO_BYTES = ("bake.manifest",)
CODE_STOP = {"world": ("planes_faces_stage", "bake.needs") + NO_BYTES, "facts": ("bake.needs",) + NO_BYTES,
             "planes": ("bake.needs",) + NO_BYTES, "people": ("bake.needs",) + NO_BYTES, "edges": ("bake.needs",) + NO_BYTES,
             "rooms": ("bake.needs",) + NO_BYTES, "ground_owners": ("bake.needs",) + NO_BYTES, "layout": ("bake.needs",) + NO_BYTES}
GODOT_CODE = {
    "layout_rooms": ("bake/steps/layout_rooms.gd", "bake/transform_layout_rooms.py"),
    "settle": ("bake/steps/found_tool.gd", "bake/steps/bake_facts.gd"),
    "census": ("bake/steps/found_tool.gd", "bake/steps/bake_facts.gd"),
    "ledges": ("bake/steps/ledge_input.gd", "bake/steps/bake_ways.gd", "bake/ground/ground_ledges.gd", "bake/ground/ground_ways.gd"),
    "edge_land": ("bake/steps/edge_land.gd", "bake/transform_edge_land.py", "bake/edge_pieces.py", "bake/store.py", "bake/dirty.py"),
    # the way bake (FIX.795): every way up or down placed by the rules on stage 1's land; stage 2 fits and seats them (--ways); FIX.794:
    # every way through a side (WaySides) of the edge table
    "ways": ("bake/steps/bake_ways.gd", "bake/ways/way_rules.gd", "src/shared/map/way_records.gd"),
}

STOP = ("bake.needs",) + NO_BYTES
BAKE_TOOLS = "bake/tools/"


class StepCode(NamedTuple):
    """One step's code: `python` entry modules (their import graph, `stop` not entered), `godot` scripts (godot_sums()), `data` files
    by their bytes, `skip_ingested`: the Godot reach less the files the ingest holds as pieces (an input of the step, not its code).
    `pieces` names its output kinds. A `piece_families` pattern captures the concrete owner of a parameterized kind."""
    python: tuple = ()
    stop: tuple = STOP
    godot: tuple = ()
    data: tuple = ()
    skip_ingested: bool = False
    pieces: tuple = ()
    piece_families: tuple = ()


_SIDES = ("bake.side_pieces",)
STEP_CODE = {
    "facts": StepCode(CODE["facts"], CODE_STOP["facts"],
                      data=("data/vocab/directions.json", "data/vocab/terrain_kinds.json", "data/world/bake.json"), pieces=("fact",)),
    "people": StepCode(CODE["people"], CODE_STOP["people"], pieces=("people",)),
    "edges": StepCode(CODE["edges"], CODE_STOP["edges"], data=(
        "data/props/wall_kits.json", "data/door_models.json", "data/door_reads.json", "data/doorway_openings.json", "data/props/ways.json",
        "data/props/rules.json", "data/props/imported_pieces.json", "data/vocab/room_words.json", "data/world/rule_settings.json", "data/folk_sizes.json",
        "data/model_doors.json"), pieces=("edge", "door", "exit_door", "side_row", "frame", "world_moved", "model",
                                         "edge_land", "edge_table", "edge_room", "edge_reads", "edge_kept", "edge_fact")),
    "edge_land": StepCode(("bake.transform_edge_land",), godot=("bake/steps/edge_land.gd",), pieces=("land_asked", "land_answer")),
    "layout_rooms": StepCode(("bake.transform_layout_rooms",), CODE_STOP["rooms"], godot=GODOT_CODE["layout_rooms"],
                             pieces=("layout_room", "layout_space", "layout_stair")),
    "layout": StepCode(CODE["layout"], CODE_STOP["layout"], godot=("tools/found.gd", "bake/steps/found_tool.gd"),
                       pieces=("baked_layout", "baked_room", "baked_space", "baked_ground", "baked_export")),
    "rooms": StepCode(CODE["rooms"], CODE_STOP["rooms"], data=(
        "data/vocab/room_words.json", "data/world/rule_settings.json", "data/props/rules.json", "data/world/map_lineage.json",
        "data/props/ways.json", "data/props/imported_pieces.json", "data/props/wall_kits.json", "data/model_doors.json"),
                      pieces=("room_fact",)),
    "planes": StepCode(CODE["planes"], CODE_STOP["planes"], piece_families=(
        r"(planes\..+)\.(?:room|ledge|ctx|tile|tile_in|order|plane)",
        r"(planes\..+\.(?:room_planes\.solve|join\.(?:banks|ways|mouths|decks_banks)))",
        r"(planes\..+\.join_sheet)\.sheet",
        r"(planes\..+\.join_window)\.window",
    )),
    "paint": StepCode(("bake.paint_stage",), piece_families=(r"(paint\..+)\.(?:ctx|tile|tile_in)",)),
    "land": StepCode(CODE["world"], CODE_STOP["world"], piece_families=(r"(land\..+\.(?:real|trial-a|trial-b))\.area",)),
    "surface": StepCode(CODE["world"], CODE_STOP["world"], pieces=(
        "surface_tile", "surface_border", "surface_crag_band", "surface_blade_band", "surface_river", "surface_drain",
        "land_block", "land_block_stamp", "surface_plate", "surface_room_cuts", "surface_corridor", "surface_lip_line",
        "surface_fill_hole", "water_reach", "water_window", "water_lines", "water_sheet",
    )),
    "mountain": StepCode(("bake.mountain",), pieces=("mountain_block",)),
    "side_view": StepCode(_SIDES, pieces=("side_view:key", "side_view:land", "side_view:world", "side_view:global")),
    "side_first": StepCode(_SIDES, pieces=("side_first:cand",)),
    "side_plan": StepCode(_SIDES, pieces=("side_plan:given",)),
    "side_laid": StepCode(_SIDES, pieces=("side_laid:cand",)),
    "side_models": StepCode(_SIDES, pieces=("side_models:size",)),
    "frame_land": StepCode(_SIDES, pieces=("frame_land:out",)),
    "frame_land_view": StepCode(_SIDES, pieces=("frame_land_view:in", "frame_land_view:common")),
    "frame_storeys": StepCode(_SIDES, pieces=("frame_storeys:out",)),
    "frame_storeys_view": StepCode(_SIDES, pieces=("frame_storeys_view:in", "frame_storeys_view:common")),
    "side_census": StepCode(_SIDES, pieces=("side_census:out",)),
    "side_census_view": StepCode(_SIDES, pieces=("side_census_view:in", "side_census_view:common")),
    "ground_owners": StepCode(CODE["ground_owners"], CODE_STOP["ground_owners"]),
}


TOOL_CODE = {
    "verify": StepCode(("bake.tools.verify",), ("bake.needs", "bake.manifest"), pieces=("verify_verdict",),
                       piece_families=(r"(verify\.sheet)\.window",)),
}


_STORE_WRITERS = {
    "ingest": StepCode(pieces=("room", "exit", "cell", "room.rr", "room.pm", "reading", "entry")),
    "solve_regions": StepCode(piece_families=(r"(solve_regions\..+\.(?:real|trial-a|trial-b))\.window",)),
}

_PIECE_OWNERS = {kind: step for table in (STEP_CODE, TOOL_CODE, _STORE_WRITERS)
                 for step, row in table.items() for kind in row.pieces}
_PIECE_FAMILIES = tuple(re.compile(pattern) for table in (STEP_CODE, TOOL_CODE, _STORE_WRITERS)
                        for row in table.values() for pattern in row.piece_families)


def piece_owner(kind):
    if kind in _PIECE_OWNERS:
        return _PIECE_OWNERS[kind]
    for family in _PIECE_FAMILIES:
        match = family.fullmatch(kind)
        if match:
            return match[1]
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


def ingested_files():
    """The files the ingest holds entry by entry (bake/ingest.py LAYERS, every section): pieces, not code."""
    from bake import ingest
    return {rel for rel, sections in ingest.LAYERS.items() if sections is None}


def step_files(step, root=ROOTS):
    """The Python files a step's key holds (its row's import graph); a file under bake/tools/ raises: no step runs a bake tool."""
    row = step_row(step)
    files = code_files(*row.python, root=root, stop=row.stop) if row.python else []
    tools = [module_name(f, root) for f in files if module_name(f, root).startswith(BAKE_TOOLS)]
    if tools:
        raise UnknownStep("the step %r imports bake tools (%s): a bake tool shapes no byte" % (step, ", ".join(sorted(tools)[:4])))
    return files


def tool_files(name, root=ROOTS):
    """The Python files a check's key holds (its TOOL_CODE row's import graph): bake tools and the bake modules they read."""
    row = tool_row(name)
    return code_files(*row.python, root=root, stop=row.stop) if row.python else []


def tool_code(name, root=ROOTS, project=PROJECT):
    """The code key of a check's verdict cache: its TOOL_CODE row's Python graph, Godot reach and data files."""
    return _row_code(tool_row(name), root, project)


def step_code(step, root=ROOTS, project=PROJECT):
    """The code key of a store name (bake/dirty.py Dirty): a step's by its STEP_CODE row (no bake tool in its graph: step_files()),
    a check's by tool_code()."""
    table, row = code_row(step)
    if table is TOOL_CODE:
        return tool_code(step, root, project)
    step_files(step, root)
    return _row_code(row, root, project)


def _row_code(row, root, project):
    python = code_key(*row.python, root=root, stop=row.stop) if row.python else ""
    if not row.godot and not row.data:
        return python
    parts = godot_sums(row.godot, skip=ingested_files() if row.skip_ingested else (), project=project) if row.godot else {}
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
    "cover.bin": ("world", True),               # the land cover map (bake/cover_stage.py, FEAT.290): the land shader's ground kinds a cell
    "cover.json": ("world", False),             # each open room's cover record and why, the census (the room dossier, checks)
    "cover.bin": ("world", True),               # the land cover map (bake/cover_stage.py, FEAT.290): the land shader's ground kinds a cell
    "cover.json": ("world", False),             # each open room's cover record and why, the census (the room dossier, checks)
    "found_land.json": ("world", True),         # the placement answers on this bake's land (BAKE.16 step 1): written after the bake by the
                                                # found tool's `land` verb (release.sh), then the manifest again; read by MapOverlay.found_land
    "layout.var": ("world", True),
    "overlay.var": ("world", True),
    "ground.bin": ("world", True),
    "height.bin": ("world", True),
    "height_fine.bin": ("world", True),         # a file of the world pack since the world branch (store_check.py, FIX.327)
    "heights.json": ("world", True),
    "ledges.json": ("world", True),
    "front_stairs.json": ("git", True),
    "rooms.json.gz": ("world", True),
    "ways.json.gz": ("world", True),             # the way records (FIX.795): bake_ways.gd's, fitted and seated (bake/way_records.py); WayRecords
    "paint.bin": ("world", True),
    "paint_classes.bin": ("world", False),      # the planes stage's and the crags' own (rock footprints, gravel bars); the game reads the cover
                                                # map instead (FEAT.290: no reader in src/, tests/test_cover_forbid.py); its removal: FEAT.290's follow-up
    "paint_ways.bin": ("world", True),
    "planes_faces.json": ("world", False),
    "sea_mask.bin": ("world", True),
    "far_rivers.bin": ("bake", False),           # the far rivers' own blue for the planes tiles (bake/arda_rivers.far_blue(), FIX.372)
    "sea_mask.json": ("world", True),
    "side_probes.json": ("world", False),
    "surface.json": ("world", True),
    "surface_mask.bin": ("world", True),
    "unstacked_ups.json": ("world", False),
    "hand_receipts.json": ("bake", False),      # every hand row's answer (bake/hand_receipts.py, FIX.832): checked after the bake, not in the store's pack
    "water.bin": ("world", True),
    "water.json": ("world", True),
    "water_sheet.bin": ("world", True),         # the water's sheet and falls (water S2+S3): the client's WorldSurface.load_water_sheet()
    "side_kinds.json": ("bake", False),         # the planes stage's side-kinds table on this bake's land (BAKE.12): its sha is the record; not in
                                                # the store's pack, not committed (tools/side_kinds.py regenerates it for a census)
    "corridors.bin": ("bake", False),           # check-only (BAKE.20 item 2): shape_checks / word_cliffs / planes read it in the bake's folder; no client or
    "rock.bin": ("bake", False),                # shipped reader. Written by the one flush as before, kept in the bake's folder, not in the store's pack
    "world.json": ("git", True),
    "massifs.json": ("git", True),
    "sites.json": ("git", False),               # the site per space (bake/sites.py, FEAT.224 package 5): hand > reading > rule pass, written at the
                                                # start of the planes stage from the edge table the bake read; the land and side steps will read it
    "people.json": ("git", True),               # which people built each room (O1 place.people, ADR 0231; bake/transform_people.py's export, ADR 0256): by the
                                                # release's people step before any Godot step (--people), held and copied here by the world bake;
                                                # read by bake/folk.py people_of() and the game's PlacePeople
    "play_zones.json": ("git", True),           # the play scale and zone per room (bake/play_zones.py, FEAT.268): read by PlayZone
    "room_floors.json": ("git", True),          # the floor each room's words state, on every terrain (bake/room_floors.py, B9 FIX.444): read by RoomFloors
    "mouth_seats.json": ("git", True),          # the cave mouths' seats on the land the planes stage raised for them (bake/mouth_land.py, FEAT.224):
                                                # its own file, not the edge table's (one writer a file); read by CaveMouth.seat_of()
    "landform_groups.json": ("world", True),    # land_compile's objects (FEAT.226), compiled at the bake's start (world_bake.py land_objects()):
    "room_land.json.gz": ("world", True),       # bake/landform_field.py reads them (the solve's hills, the sides' hill land); in the world pack, read by the room record and card
    "masses.json": ("bake", False),             # the coarse bodies' forest and marsh cells (bake/coarse_bodies.py); P1.6 moves it to the world pack when the client draws it
    "sides.json": ("bake", False),              # the fine pass's plan per edge key (bake/side_compose.py): blockers, courses, enclosures, entrances; P1.5 places the pieces
    "side_land.json": ("bake", False),          # the high banks' flights down to the water (bake/side_land.py, P1.8): their treads' stones go into side_pieces.bin
    "cave_shell.bin": ("world", True),          # the cave shell of the waves' caves (bake/cave_shell/step.py in_bake(), FEAT.212): its tiles, rooms' fields
    "play_zones_cave.json": ("bake", False),    # the cave shell's floors for the play zones (bake/cave_shell/zones.py, FEAT.212): read by bake/play_zones.py
    "side_pieces.bin": ("world", True),         # the pieces of every composed side on the final land (bake/side_pieces.py, P1.5): by tile, 21 bytes a piece; the client's SideDraw reads it (P1.6)
    "side_ways.json.gz": ("world", False),      # the corridors the side stage held (T3), beside side_pieces.bin (bake/side_frames.py ways_doc(), FIX.833): the
                                                # census of the drawn file reads it (bake/tools/place_walls_census.py, tests/test_exit_windows.py); no client reader
    "ground_owners.json.gz": ("world", False),  # who draws the ground at every point (bake/ground_owners.py, fact ground.owner): by frame, storey and cell, rects with one owner a state
    "frame_land.bin": ("world", True),          # each local frame's own land and water (bake/frame_land.py, FEAT.231): heights, faces, bodies; the client draws it (step C)
    "edges.json.gz": ("git", True),             # the edge table with the coarse marks (P1.1 writes it by Godot, the land stage adds `coarse`)
    "steps.json": ("git", True),
    "manifest.json": ("git", False),
}
from bake import godot_variant  # noqa: E402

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


def _kernels(files):
    """The C and C++ kernels bake/native.py compiles (story_sweeps.c, mountain_kernels.cpp), when it is among `files`."""
    return sorted(os.path.join(os.path.dirname(f), k) for f in files if os.path.basename(f) == "native.py"
                  for k in os.listdir(os.path.dirname(f)) if k.endswith(KERNEL_SOURCES))


def code_and_kernels(*entries, root=ROOTS, stop=()):
    """Every file a code key holds of `entries`: the modules of their import graph (code_files()) and the C and C++ kernels native.py
    compiles when it is among them (_kernels()). code_key() and every kept state's key (bake/surface_resume.py) take their code here."""
    files = code_files(*entries, root=root, stop=stop)
    return files + _kernels(files)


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
    from bake import paths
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


def godot_sums(scripts, skip=(), project=PROJECT):
    """{file under the project: _code_sha()} of a Godot step's files (_godot_step()) but `skip`, and the engine (GODOT_ENGINE): what
    every Godot step's key and code sums hold."""
    sums = {rel: _code_sha(os.path.join(project, rel)) for rel in _godot_step(scripts, project) if rel not in skip}
    sums[GODOT_ENGINE] = godot_engine()
    return sums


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


def code_file_sums():
    """{step: {path under the project: sha256 of what its key holds of it}} of every step: bake/needs.py names the code files
    that changed since a bake by these."""
    out = {}
    for step, entries in CODE.items():
        files = code_files(*entries, stop=CODE_STOP.get(step, ()))
        out[step] = {os.path.relpath(f, PROJECT).replace(os.sep, "/"): hashlib.sha256(source_bytes(f)).hexdigest()
                     for f in files + _kernels(files)}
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
    return _file_sha(path)


def gd_code(text):
    """A script's text as its key holds it: without its comments, its lines' trailing blanks and its empty lines, so a comment-only
    edit keeps the key."""
    kept = _GD_TOKENS.sub(lambda found: "" if found.group(0).startswith("#") else found.group(0).replace("\n", "\0"), text)
    return "\n".join(line for line in (line.rstrip() for line in kept.splitlines()) if line)


def _file_sha(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(1 << 20), b""):
            digest.update(chunk)
    return digest.hexdigest()


def _tree(path):
    """{relative name: sha256} of every file under a folder (or the file itself under "")."""
    if os.path.isfile(path):
        return {"": _file_sha(path)}
    out = {}
    for base, dirs, files in os.walk(path):
        dirs[:] = sorted(d for d in dirs if d != "__pycache__")
        for name in sorted(files):
            full = os.path.join(base, name)
            out[os.path.relpath(full, path).replace(os.sep, "/")] = _file_sha(full)
    return out


def _found_sum(path):
    """found.json by what the bake reads of it (bake/spaces.py found_read()): a rewrite that changes only the header's time must leave
    the bake fresh. A file that is no JSON is summed as bytes."""
    from bake.spaces import found_read
    try:
        with open(path) as handle:
            found = json.load(handle)
    except ValueError:
        return _file_sha(path)
    return "read:" + key(found_read(found))


def _waterfall_sum(path):
    """An overlay by the rooms' `waterfall` alone (bake/mouth_water.py waterfalls()): the one part the bake reads of it."""
    from bake.mouth_water import waterfalls
    try:
        with open(path) as handle:
            doc = json.load(handle)
    except ValueError:
        return _file_sha(path)
    return "falls:" + key(waterfalls(doc))


def _water_readings_sum(path):
    """readings_water.json by what its readers read: the planes stage's falls (bake/mouth_water.py waterfalls()) and the rooms step's
    layer (bake/room_facts/overlay.py layer_read())."""
    from bake.mouth_water import waterfalls
    from bake.room_facts.overlay import layer_read
    try:
        with open(path) as handle:
            doc = json.load(handle)
    except ValueError:
        return _file_sha(path)
    return "water:" + key({"falls": waterfalls(doc), "layer": layer_read(doc)})


def _hand_sides_sum(project):
    """The hand sides the planes stage's side kinds read (tools/readings_sides.py build(): every overlay's rooms' `boundaries` but its
    own layer's), as one key: an overlay edit outside its rooms' boundaries is no change of the bake's input."""
    import glob
    from bake.readings_sides import hand_sides
    folder = os.path.join(project, "data", "overlays")
    paths = [p for p in sorted(glob.glob(os.path.join(folder, "*.json")))
             if os.path.relpath(p, project).replace(os.sep, "/") != "data/overlays/readings_sides.json"]
    try:
        return "sides:" + key({k: {side: list(v) for side, v in sorted(sides.items())} for k, sides in hand_sides(paths).items()})
    except ValueError:
        return key(_tree(folder))


# input -> its sum where the bake reads only a part of the file (the default: the file's sha256); a pattern's sum takes the project
PART_SUMS = {"data/overlays/found.json": _found_sum, "data/world_overlay.json": _waterfall_sum,
             "data/overlays/readings_water.json": _water_readings_sum}
PATTERN_SUMS = {"data/overlays/*.json": _hand_sides_sum}
ARGUMENT_PART_SUMS = {"found": _found_sum}


def input_sums(arguments=None, project=PROJECT):
    """{input name: sha256} of INPUTS (a folder by its files' sums; a file PART_SUMS names by the part the bake reads) and of
    ARGUMENT_INPUTS named in `arguments` ({name: path or None}; "arg:<name>" in the result). A missing file is "missing"."""
    sums = {}
    for rel in INPUTS:
        path = os.path.join(project, rel)
        if rel in PATTERN_SUMS:
            sums[rel] = PATTERN_SUMS[rel](project)
        elif not os.path.exists(path):
            sums[rel] = "missing"
        elif rel.endswith("/"):
            sums[rel] = key(_tree(path))
        else:
            sums[rel] = PART_SUMS.get(rel, _file_sha)(path)
    for name, path in sorted((arguments or {}).items()):
        if name not in ARGUMENT_INPUTS or not path:
            continue
        if path == os.devnull or path == "off":
            sums["arg:" + name] = path
        elif not os.path.exists(path):
            sums["arg:" + name] = "missing"
        else:
            sums["arg:" + name] = key(_tree(path)) if os.path.isdir(path) else ARGUMENT_PART_SUMS.get(name, _file_sha)(path)
    return sums



def knobs(environ=None):
    """{name: value} of the KNOBS set in the environment that can change what a bake makes (not RUN_KNOBS)."""
    return {k: v for k, v in common.knobs(KNOBS, environ).items() if k not in RUN_KNOBS}


# =============================================================================================================================
# The record, the freshness, the gate's kind
# =============================================================================================================================
def write(out, arguments, say=None, project=PROJECT):
    """OUT/manifest.json: the inputs' sums, the code's keys, the knobs seen and every output's sha256 and bytes. Files in OUT that
    OUTPUTS does not name are listed under `undeclared` (and said), except in the project's data/world, which holds the hand's
    files, the readings and the play-written exits beside the bake's."""
    outputs, undeclared = {}, []
    beside = os.path.realpath(out) == os.path.realpath(os.path.join(project, "data", "world"))
    for name in sorted(os.listdir(out)):
        path = os.path.join(out, name)
        if not os.path.isfile(path) or name == "manifest.json" or name.endswith((".part", ".tmp")):
            continue
        if name in OUTPUTS:
            outputs[name] = {"sha256": _file_sha(path), "bytes": os.path.getsize(path)}
        elif not beside:
            undeclared.append(name)
    from bake import code_stages        # lazily: it reads this module
    record = {"schema": SCHEMA, "inputs": input_sums(arguments, project), "code": code_keys(), "code_files": code_file_sums(), "knobs": knobs(),
              "code_stages": code_stages.stages(), "outputs": outputs, "missing": sorted(set(n for n, (k, _r) in OUTPUTS.items() if k == "world") - set(outputs)),
              "undeclared": undeclared}
    record["key"] = key({"inputs": record["inputs"], "code": record["code"]})
    if undeclared and say:
        say("  manifest: files the manifest does not name: %s" % ", ".join(undeclared))
    tmp = os.path.join(out, "manifest.json.%d.part" % os.getpid())
    with open(tmp, "w") as handle:
        json.dump(record, handle, indent=1, sort_keys=True)
        handle.write("\n")
    os.replace(tmp, os.path.join(out, "manifest.json"))
    return record



def trigger_paths():
    """Every path under the project whose change can change a bake: INPUTS (folders end in `/`) and the code of every step."""
    paths = set(INPUTS)
    for step, entries in CODE.items():
        files = code_files(*entries, stop=tuple(n for n in CODE_STOP.get(step, ()) if n not in NO_BYTES))
        paths.update(os.path.relpath(f, PROJECT).replace(os.sep, "/") for f in files + _kernels(files))
    return paths


def is_godot(path, reach=None):
    """Whether a change of `path` is in the Godot reach (godot_reach()) and no bake trigger: it can change the Godot steps' outputs; its
    own gate kind, `godot`."""
    return path.replace(os.sep, "/") in (godot_reach() if reach is None else reach)


def kind_of_path(path, triggers=None, reach=None):
    """bake (an input or Python code of the bake), godot (the Godot steps' reach only) or not."""
    if is_bake(path, triggers):
        return "bake"
    return "godot" if is_godot(path, reach) else "not"


def is_bake(path, triggers=None):
    """Whether a change of `path` (under the project) can change a bake: an input or the bake's code, never an output. The Godot reach
    is not here (is_godot)."""
    triggers = trigger_paths() if triggers is None else triggers
    path = path.replace(os.sep, "/")
    if path in NOT_READ:
        return False
    if path in triggers:
        return True
    return any(t.endswith("/") and path.startswith(t) for t in triggers) or any(fnmatch.fnmatch(path, t) for t in triggers if "*" in t)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    sub = parser.add_subparsers(dest="command", required=True)
    kind = sub.add_parser("kind")
    kind.add_argument("paths", nargs="+")
    stamp = sub.add_parser("stamp")
    stamp.add_argument("--map", default=None)
    stamp.add_argument("files", nargs="*", help="more files the stamp holds (by their bytes)")
    sub.add_parser("files")
    sub.add_parser("commits", help="the files a release commits, one line (bake/release.sh)")
    args = parser.parse_args(argv)
    if args.command == "commits":
        print(" ".join(release_commits()))
        return 0
    if args.command == "kind":
        triggers, reach = trigger_paths(), godot_reach()
        for path in args.paths:
            print("%s %s" % (kind_of_path(path, triggers, reach), path))
        return 0
    if args.command == "stamp":
        parts = {"inputs": input_sums({"map": args.map}), "code": stamp_code()}
        parts.update({"file " + p: _file_sha(p) if os.path.exists(p) else "missing" for p in args.files})
        print(key(parts))
        return 0
    for rel in sorted(INPUTS):
        print("input  " + rel)
    for path in sorted(trigger_paths() - set(INPUTS)):
        print("code   " + path)
    for path in sorted(godot_reach() - trigger_paths()):
        print("godot  " + path)
    for name in sorted(OUTPUTS):
        print("output " + name)
    return 0


if __name__ == "__main__":
    sys.exit(main())
