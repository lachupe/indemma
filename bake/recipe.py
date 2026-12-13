#!/usr/bin/env python3
"""The bake's recipes in one place (BAKE.7): the argv of every `world_bake.py` run the release, the baseline and the quick
world make, and the Godot input steps they run before it. bake/release.sh, bake/baseline.sh and
tools/height_quick_world.sh run what this returns (and `release.sh --dry-run` prints it), so a flag added to the shipped
recipe is added here once; docs/current/bake-pipeline.md points at `release.sh --dry-run`.

Tiers of command():
  release-land   the release's stage 1: the land before any notch (--snapshots), into `out`
  release-world  stage 2: the same inputs with the ledges, from stage 1's snapshot in the same release (--from-stage fine_field); its tail
                 (paint, ring gates, cover, side pieces, cave shell) runs as release steps 7p 7v 7c 7s 7k (--tail-steps)
  baseline-fast  bake/baseline.sh fast: --surface quick, one story pass, no planes/faces stage
  baseline-full  baseline.sh full: the release's settings in ONE stage (no --ledges: the baseline's reference was made so;
                 the shipped two-stage recipe is release-land + release-world, which no check runs yet)
  quick          tools/height_quick_world.sh: the release's settings with --surface quick

From a shell, one argument per line (read with `mapfile -t`), and the input steps one shell-quoted command per line:
  python3 -m bake.recipe command TIER --map MAP --out OUT [--arda A] [--settle S] [--census C] [--readings R]
                               [--label NAME] [--snapshot-run RUN] [--from-stage S]
                               [--workers N] [--dump FILE]
  python3 -m bake.recipe stamps --map MAP --work DIR       (TAG<tab>TITLE<tab>COMMAND: steps 1m, 1t, 1r: the area masks, then the knowledge layer's map-bound files)
  python3 -m bake.recipe inputs --map MAP --work DIR       (TAG<tab>TITLE<tab>COMMAND; steps 2, 2p, 3 write DIR/<tag>/out/; the people file is people_file(); all steps on the piece store, ADR 0256)

RELEASE_STEPS is the release's steps by their log tag (step<TAG>.log), in the order release.sh runs them, each with the code its command
runs: Python entry modules (their import graph, bake/shared/manifest.py code_and_kernels()), Godot scripts (their reach, manifest gd_files()),
other files by their bytes, and rows of manifest.STEP_CODE (their Python entries and Godot files); bake/step_folders.py sums them for a step's done.json.
Each step's folder (bake/step_folders.py): `reads` ((TAG, NAME) an earlier step's out/ file, NAME a glob over its writes, linked into in/;
("store", KIND) a piece kind it reads) and `writes` (NAME a file of its out/; ("store", KIND) a piece kind it writes).
"""
import argparse
import os
import shlex
import sys
from typing import NamedTuple

from bake.inputs import hand_receipts
from bake.land import landform_field
from bake.layout import baked_layout
from bake.props import kinds as props_kinds
from bake.room_tiles import kinds as room_tiles_kinds
from bake.shared import code_ran, hand_layer_files
from bake.shared.common import PROJECT
from bake.shared.manifest import WAYS_RECORDS
from bake.side_pieces import side_pieces
from bake.surface import constraint_pieces, paint_files
from bake.ways import gate_pieces, seat_pieces, shell_pieces, wall_pieces, way_pieces

PYTHON = "python3"
WORLD_BAKE = "tools/world_bake.py"
TIERS = ("release-land", "release-world", "baseline-fast", "baseline-full", "quick")
STORY_PASSES = "3"


class Code(NamedTuple):
    python: tuple = ()
    godot: tuple = ()
    files: tuple = ()
    rows: tuple = ()
    entry: str = ""
    always: str = ""
    reads: tuple = ()
    writes: tuple = ()
    sources: bool = False
    data: tuple = ()
    all_code: bool = False


GODOT_RUN = "run.sh"
FOUND = ("tools/found.gd", "bake/steps/found_tool.gd")
WAYS = ("bake/steps/bake_ways.gd", "bake/ways/way_rules.gd", "src/shared/map/way_records.gd")
LAYOUT_KINDS = ("baked_layout", "baked_ground", "baked_room", "baked_space")
TILE_PARTS = ("room", "ctx", "tile_in", "tile", "order", "code")
TAIL_FILES = {
    "7p": ("paint.bin", "paint_ways.bin", "corridors.bin"),
    "7c": ("cover.bin", "cover.json", "ground_field.bin", "world.json", "world.var"),
    "7s": ("side_pieces.bin", "side_ways.json.gz", "frame_land.bin", hand_receipts.FILE),
    "7k": ("cave_shell.bin", "play_zones_cave.json", "play_zones.json", "play_zones.var"),
}
WORLD_OWNER = {name: tag for tag, names in TAIL_FILES.items() for name in names}
BASE_REWRITTEN = ("corridors.bin", "world.json", "world.var")


def world_file(name):
    """(tag, name): the step whose out/ holds the world's final `name`, step 7's tail (TAIL_FILES) or step 7 itself; the one answer every later
    reader of the world's files goes through."""
    return (WORLD_OWNER.get(name, "7"), name)


def world_files(names):
    return tuple(world_file(name) for name in names)


GROUND_READS = world_files(("edges.json.gz", "frame_land.bin", "heights.json", "surface_mask.bin", "world.json"))
FAR_READS = world_files((
    "world.json", "height.bin", "classes.bin", "sea_mask.json", "sea_mask.bin", "faces.bin", "water.bin", "water_sheet.bin", "cover.bin",
    "surface_mask.bin", "height_fine.bin", "world.var", "sea_mask.var", "water.var", "water.json", "land_cells.bin", "side_banks.var",
    "side_banks.json", "cuts.bin", "ledges.json", "ledges.var", "heights.json", "heights.var", "massifs.json", "massifs.var", "surface.json",
    "surface.var"))
FAR_RASTER_KINDS = ("far_rasters.layer", "far_rasters.meta")
FOUND_WRITES = "writes the found layer under data/, which has one writer"
MAP_STAMPS = (("1t", "terrain_facts.json"), ("1r", "relief.json"))
AREA_READS = (("store", "area_mask"),)
BAKE_READS = MAP_STAMPS + AREA_READS + (("2", "reading_facts.json"), ("2p", "people.json"), ("3", "edges.json.gz"), ("3l", "front_stairs.json"), ("4", "settle_input.json"),
              ("4", "census_storyoff.json"))
FACTS_HAND = os.path.relpath(hand_layer_files.path_of("facts"), PROJECT)
LAND_FILES = ("classes.bin", "corridors.bin", "cuts.bin", "edges.json.gz", "edges.var", "faces.bin", "far_rivers.bin", "ground.bin", hand_receipts.FILE,
        "height.bin", "height_fine.bin", "heights.json", "heights.var", "land_cells.bin", "landform_groups.json", "manifest.json", "masses.json",
        "massifs.json", "massifs.var", "mouth_seats.json", "mouth_seats.var", "paint_classes.bin", "planes_faces.json", "play_zones.json",
        "play_zones.var", "rock.bin", "room_floors.json", "room_floors.var", "room_land.json.gz", "sea_mask.bin", "sea_mask.json", "sea_mask.var",
        "side_banks.json", "side_banks.var", "side_kinds.json", "side_land.json", "side_probes.json", "sides.json", "sites.json", "steps.json",
        "surface.json", "surface_mask.bin", "surface.var", "unstacked_ups.json", "water.bin", "water.json", "water_sheet.bin", "water.var",
        "world.json", "world.var")
WAY_LAND_FILES = (
    "classes.bin", "cuts.bin", "faces.bin", "height.bin", "height_fine.bin", "heights.json", "heights.var", "land_cells.bin",
    "massifs.var", "sea_mask.bin", "sea_mask.var", "side_banks.var", "surface.json", "surface.var", "surface_mask.bin",
    "water.bin", "water.json", "water.var", "water_sheet.bin", "world.json", "world.var",
)
WAY_SEAT_FILES = WAY_LAND_FILES + ("cave_shell.bin", "cover.bin", "ledges.json", "ledges.var")
WAY_BASE_KINDS = ("room", "exit", "cell", "entry", "people", "layout_room", "layout_space", "land_answer", "shell_room", "shell_frame", "props_room")
WAY_STAGE_KINDS = (way_pieces.END, way_pieces.SIDE, gate_pieces.KIND, wall_pieces.KIND) + shell_pieces.KINDS
WORLD_FILES = LAND_FILES + ("cave_shell.bin", "cover.bin", "cover.json", "frame_land.bin", "ground_field.bin", "ledges.json", "ledges.var", "paint.bin",
                "paint_ways.bin", "play_zones_cave.json", "side_pieces.bin", "side_ways.json.gz")
STAGE_TWO_FILES = tuple(name for name in WORLD_FILES if name not in WORLD_OWNER or name in BASE_REWRITTEN)
BAKE_KINDS = ("land_block", "land_block_stamp", "mountain.code", "mountain_block",
              "surface.code", "surface_blade_band", "surface_border", "surface_corridor", "surface_crag_band", "surface_drain", "surface_fill_hole",
              "surface_lip_line", "surface_plate", "surface_river", "surface_room_cuts", "surface_tile", "water_lines", "water_reach", "water_sheet",
              "water_window")
PLANES_KINDS = ("code", "ctx", "order", "plane", "room", "room_planes.solve", "room_planes.solve.code", "tile", "tile_in", "join_sheet.code",
                "join_sheet.sheet", "join_window.code", "join_window.window") + tuple(
    "join.%s%s" % (part, end) for part in ("banks", "decks_banks", "mouths", "ways") for end in ("", ".code"))
STORY_PASSES_NAMED = ("trial-a", "trial-b", "real")


def stage_kinds(stage):
    return tuple("%s.%s%s" % (kind, stage, end) for kind in ("land_cells", "side_bank") for end in ("", ".code"))


LAND_KINDS = BAKE_KINDS + stage_kinds("land") + tuple("planes.land." + part for part in PLANES_KINDS) + tuple(
    "%s.land.%s.%s" % (step, story, part) for story in STORY_PASSES_NAMED for step, parts in (("land", ("area", "code")), ("solve_regions", ("code", "window")))
    for part in parts)
SIDE_KINDS = ("frame_land.code", "frame_land:out", "frame_land_view.code", "frame_land_view:common", "frame_land_view:in", "frame_storeys.code",
              "frame_storeys:out", "frame_storeys_view.code", "frame_storeys_view:common", "frame_storeys_view:in", "side_census.code",
              "side_census:out", "side_census_view.code", "side_census_view:common", "side_census_view:in", "side_first.code", "side_first:cand",
              "side_laid.code", "side_laid:cand", "side_models.code", "side_models:size", "side_plan.code", "side_plan:given", "side_view.code",
              "side_view:global", "side_view:key", "side_view:land", "side_view:world")
FIELD_PARTS = ("code", "ctx", "tile", "tile_in")
WORLD_KINDS = stage_kinds("world") + tuple("planes.world." + part for part in PLANES_KINDS) + (
    constraint_pieces.inputs_kind("world"), hand_receipts.book_kind("world"))
CONSTRAINT_KINDS = (constraint_pieces.PLATE, constraint_pieces.CUTS, constraint_pieces.CORRIDOR, constraint_pieces.LIP, constraint_pieces.FILL)
PAINT_KINDS = tuple("paint.world." + part for part in FIELD_PARTS) + (paint_files.ENTRY % "world",)
COVER_KINDS = tuple("cover_field.world." + part for part in FIELD_PARTS)
SIDE_READS = ("world.json", "height_fine.bin", "height.bin", "classes.bin", "cuts.bin", "water_sheet.bin", "heights.json", "edges.json.gz", "sides.json",
              "surface.json", "mouth_seats.json", "planes_faces.json", "side_land.json", "side_kinds.json", "water.json", "sea_mask.bin", landform_field.GROUPS, landform_field.ROOMS)
GODOT_PEOPLE_ROOMS_STAIRS = (("2p", "people.json"), ("2p", "people.var"), ("3r", "rooms.json.gz"), ("3r", "rooms.var"), ("3l", "front_stairs.json"),
                             ("3l", "front_stairs.var"))
RELEASE_FILES = (("1t", "terrain_facts.json"), ("2p", "people.json"), ("2p", "people.var"), ("3r", "rooms.json.gz"), ("3r", "rooms.var"), ("3l", "front_stairs.json"),
                 ("3l", "front_stairs.var")) + world_files(WORLD_FILES) + (("8w", WAYS_RECORDS), ("8w", "ways.var"), ("8", "*"), ("8o", "*"),
                 ("8i", "*"), ("8x", "*"), ("8f", "*"), ("8te", "room_tiles.bin"))
ROOM_TILES_READS = world_files((
    "classes.bin", "cover.bin", "cuts.bin", "edges.var", "faces.bin", "frame_land.bin", "ground_field.bin", "height.bin",
    "height_fine.bin", "heights.var", "land_cells.bin", "ledges.var", "massifs.var", "mouth_seats.var", "play_zones.var", "sea_mask.bin",
    "sea_mask.var", "side_banks.var", "surface_mask.bin", "surface.var", "water.bin", "water_sheet.bin", "water.var", "world.var")) + (
    ("8x", "layout.var"), ("8x", "room_rows.bin"), ("8", "overlay.var"), ("3r", "rooms.var"), ("8w", "ways.var"),
    ("data", "data/world/features.json.gz"), ("store", "props_room"))
RELEASE_STEPS = {
    "1": Code(godot=FOUND, files=("tools/found_refresh.sh", GODOT_RUN), always=FOUND_WRITES),
    "1s": Code(python=("readings_sides",), always=FOUND_WRITES),
    "1m": Code(rows=("area_masks",), entry="bake.inputs.area_masks",
               reads=(("store", "room.pm"),), writes=(("store", "area_mask"),)),
    "1t": Code(python=("bake.facts.terrain_facts",), godot=("tools/terrain_facts.gd",), files=(GODOT_RUN,), entry="bake.facts.terrain_facts",
               sources=True, data=(FACTS_HAND,),
               reads=AREA_READS, writes=("terrain_facts.json",)),
    "1r": Code(python=("relief_read",), entry="relief_read", sources=True,
               reads=AREA_READS, writes=("relief.json",)),
    "2": Code(sources=True, python=("bake.facts.transform_facts",), entry="bake.facts.transform_facts",
              reads=(("store", "room.pm"), ("store", "reading")), writes=("reading_facts.json", ("store", "fact"), ("store", "facts.code"))),
    "2p": Code(sources=True, python=("bake.people.transform_people",), entry="bake.people.transform_people",
               reads=(("store", "room.rr"), ("store", "entry")), writes=("people.json", "people.var", ("store", "people"), ("store", "people.code"))),
    "props": Code(sources=True, rows=("props",), entry="bake.props.transform_props",
                  reads=(("store", "room.rr"), ("store", "reading"), ("store", "entry"), ("store", "people")),
                  writes=tuple(("store", kind) for kind in props_kinds.KINDS + ("props.code",))),
    "3l": Code(sources=True, python=("bake.layout_rooms.transform_layout_rooms",), godot=("bake/steps/layout_rooms.gd",), files=(GODOT_RUN,), entry="bake.layout_rooms.transform_layout_rooms",
               reads=(("2p", "people.json"), ("2p", "people.var"), ("store", "entry"), ("store", "props_room")),
               writes=("front_stairs.json", "front_stairs.var", ("store", "layout_room"), ("store", "layout_space"), ("store", "layout_stair"), ("store", "layout_rooms.code"))),
    "3": Code(sources=True, python=("bake.edges.transform_edges",), entry="bake.edges.transform_edges",
              reads=tuple(("store", kind) for kind in ("room", "exit", "cell", "entry", "people", "layout_room", "layout_space", "props_room")),
              writes=("edges.json.gz", "edges.var") + tuple(("store", kind) for kind in ("edge", "door", "exit_door", "side_row", "frame", "world_moved", "model", "edge_land", "edge_table", "edge_room", "edge_reads", "edge_kept", "edge_fact", "edges.code"))),
    "3r": Code(sources=True, python=("bake.rooms.transform_rooms", "bake.room_rules.room_facts", "bake.room_rules.side_records"), entry="bake.rooms.transform_rooms",
               reads=(("store", "entry"), ("store", "people"), ("store", "layout_room"), ("store", "props_room")),
               writes=("rooms.json.gz", "rooms.var", ("store", "room_fact"), ("store", "room_fact_reads"), ("store", "rooms.code"))),
    "4": Code(sources=True, godot=FOUND + ("bake/steps/bake_facts.gd",), files=(GODOT_RUN,), reads=(("2p", "people.json"), ("2p", "people.var"), ("store", "props_room")),
              writes=("settle_input.json", "census_storyoff.json", "bake_input.json")),
    "5": Code(sources=True, python=("world_bake",), entry="world_bake", reads=BAKE_READS + (("store", "layout_room"),),
              writes=LAND_FILES + ("runs", "keep") + tuple(("store", kind) for kind in LAND_KINDS)),
    "6e": Code(sources=True, python=("bake.edge_land.transform_edge_land",), godot=("bake/steps/edge_land.gd",), files=(GODOT_RUN,), entry="bake.edge_land.transform_edge_land",
               reads=tuple(("5", name) for name in LAND_FILES) + GODOT_PEOPLE_ROOMS_STAIRS + tuple(("store", kind) for kind in ("edge", "door", "exit_door", "side_row", "frame", "world_moved", "model", "edge_land", "edge_table", "land_cells.land", "side_bank.land", "props_room")),
               writes=("edges_land.json.gz",) + tuple(("store", kind) for kind in ("land_answer", "land_asked", "edge_land.code"))),
    "6c": Code(sources=True,
               rows=("cave_shell_members",), entry="bake.cave_shell.shell_members",
               reads=(("6e", "edges_land.json.gz"),),
               writes=(("store", "shell_room"), ("store", "shell_frame"))),
    "6w": Code(sources=True, rows=("way_land",), godot=WAYS, files=(GODOT_RUN,),
               entry="bake.ways.land_ways",
               reads=tuple(("5", name) for name in WAY_LAND_FILES)
               + GODOT_PEOPLE_ROOMS_STAIRS + (("6e", "edges_land.json.gz"),)
               + tuple(("store", kind) for kind in WAY_BASE_KINDS),
               writes=tuple(("store", baked_layout.kind_of(kind, baked_layout.LAND)) for kind in baked_layout.KINDS)
               + tuple(("store", kind) for kind in way_pieces.KINDS + (way_pieces.READS, code_ran.kind_of(way_pieces.BY)))),
    "7": Code(sources=True, python=("world_bake",), entry="world_bake",
              reads=BAKE_READS + (("5", "runs"), ("5", "keep"), ("6e", "edges_land.json.gz"), ("store", "shell_room"), ("store", "shell_frame"),
                                  ("store", way_pieces.LEDGE), ("store", way_pieces.END), ("store", way_pieces.SIDE))
              + tuple(("store", kind) for kind in ("layout_room",) + tuple("planes.land." + part for part in PLANES_KINDS)),
              writes=STAGE_TWO_FILES + tuple(("store", kind) for kind in WORLD_KINDS)),
    "7p": Code(sources=True, rows=("paint",), entry="bake.paint.paint_stage",
               reads=tuple(("7", name) for name in ("world.json", "surface.json", "surface_mask.bin", "heights.json", "height_fine.bin"))
               + tuple(("store", kind) for kind in (constraint_pieces.inputs_kind("world"),) + CONSTRAINT_KINDS + PAINT_KINDS),
               writes=TAIL_FILES["7p"] + tuple(("store", kind) for kind in PAINT_KINDS)),
    "7v": Code(rows=("way_gates",), entry="bake.ways.gate_pieces",
               reads=(("7", "surface.json"), ("store", way_pieces.END), ("store", way_pieces.SIDE)),
               writes=(("store", gate_pieces.KIND),)),
    "7c": Code(sources=True, python=("bake.surface.cover_stage",), rows=("cover_field",), entry="bake.surface.cover_stage",
               reads=tuple(("7", name) for name in ("world.json", "heights.json", "planes_faces.json"))
               + tuple(("store", kind) for kind in (paint_files.ENTRY % "world",) + COVER_KINDS),
               writes=TAIL_FILES["7c"] + tuple(("store", kind) for kind in COVER_KINDS)),
    "7s": Code(sources=True, rows=("side_view",), entry="bake.side_pieces.side_pieces", data=(side_pieces.SEAT_RATCHET,),
               reads=tuple(("7", name) for name in SIDE_READS)
               + tuple(("store", kind) for kind in ("shell_room", "shell_frame", hand_receipts.book_kind("world")) + SIDE_KINDS),
               writes=TAIL_FILES["7s"] + tuple(("store", kind) for kind in SIDE_KINDS + (wall_pieces.KIND,))),
    "7k": Code(sources=True, rows=("cave_shell_ways",), python=("bake.cave_shell.step",), entry="bake.cave_shell.step",
               reads=(("7", "edges.json.gz"),) + tuple(("store", kind) for kind in (way_pieces.END, way_pieces.SIDE, gate_pieces.KIND, wall_pieces.KIND)),
               writes=TAIL_FILES["7k"] + tuple(("store", kind) for kind in shell_pieces.KINDS)),
    "8s": Code(sources=True, rows=("way_seat",), godot=WAYS, files=(GODOT_RUN,), entry="bake.ways.seat_pieces",
               reads=world_files(WAY_SEAT_FILES)
               + GODOT_PEOPLE_ROOMS_STAIRS + (("6e", "edges_land.json.gz"),)
               + tuple(("store", kind) for kind in WAY_BASE_KINDS + WAY_STAGE_KINDS),
               writes=tuple(("store", baked_layout.kind_of(kind, baked_layout.SEAT)) for kind in baked_layout.KINDS)
               + tuple(("store", kind) for kind in seat_pieces.KINDS + (seat_pieces.READS, code_ran.kind_of(seat_pieces.BY)))),
    "8w": Code(rows=("way_export",), entry="bake.ways.way_export",
               reads=tuple(("store", kind) for kind in WAY_STAGE_KINDS + seat_pieces.KINDS),
               writes=(WAYS_RECORDS, "ways.var")),
    "8": Code(sources=True, python=("bake.layout.transform_layout",), godot=FOUND, files=(GODOT_RUN,), entry="bake.layout.transform_layout",
              reads=world_files(WORLD_FILES) + (("8w", WAYS_RECORDS), ("8w", "ways.var")) + GODOT_PEOPLE_ROOMS_STAIRS + (("store", "props_room"),),
              writes=("found_land.json", "overlay.var") + tuple(("store", kind) for kind in LAYOUT_KINDS)),
    "8o": Code(
        python=("bake.ground_owners.ground_owners",),
        entry="bake.ground_owners.ground_owners",
        reads=GROUND_READS + (("store", "baked_layout"), ("store", "baked_ground"), ("store", "baked_room"),
               ("store", "baked_space")),
        writes=("ground_owners.json.gz",),
    ),
    "8i": Code(sources=True, data=("data/vocab/", "data/world/map_lineage.json", FACTS_HAND), rows=("land_inputs",), entry="bake.land_inputs.land_inputs",
               reads=GROUND_READS + tuple(("store", kind) for kind in LAYOUT_KINDS),
               writes=("land_inputs.bin",) + tuple(("store", "land_inputs." + part) for part in TILE_PARTS)),
    "8x": Code(data=("data/vocab/", "data/world/map_lineage.json"), python=("bake.layout.transform_layout",), entry="bake.layout.transform_layout",
               reads=tuple(("store", kind) for kind in LAYOUT_KINDS),
               writes=("layout.var", "room_rows.bin", ("store", "baked_export"))),
    "8g": Code(rows=("far_rasters",), files=(GODOT_RUN,), entry="bake.far.far_rasters",
               reads=FAR_READS + tuple(("store", kind) for kind in LAYOUT_KINDS),
               writes=tuple(("store", kind) for kind in FAR_RASTER_KINDS)),
    "8f": Code(rows=("far_levels", "far_packed"), files=(GODOT_RUN,), entry="bake.far.far_levels",
               reads=GROUND_READS + FAR_READS + tuple(("store", kind) for kind in LAYOUT_KINDS + ("land_inputs.tile",) + FAR_RASTER_KINDS),
               writes=tuple("far_levels.%d.bin" % part for part in range(4)) + tuple(("store", prefix + part) for prefix in ("far_levels.", "far_packed.") for part in TILE_PARTS)
               + (("store", "far_levels." + "drawn_by"),)),
    "8t": Code(rows=("room_tiles",), files=(GODOT_RUN,), entry="bake.room_tiles.produce",
               reads=ROOM_TILES_READS, writes=tuple(("store", kind) for kind in (room_tiles_kinds.IN, room_tiles_kinds.GROUND, room_tiles_kinds.TREES, room_tiles_kinds.FILE))),
    "8tp": Code(rows=("room_tiles_packed",), entry="bake.room_tiles.packed",
                reads=tuple(("store", kind) for kind in (room_tiles_kinds.IN, room_tiles_kinds.GROUND, room_tiles_kinds.TREES)),
                writes=tuple(("store", kind) for kind in (room_tiles_kinds.TILE, room_tiles_kinds.TILE_OF, "room_tiles_packed.code"))),
    "8te": Code(rows=("room_tiles_export",), entry="bake.room_tiles.export",
                reads=tuple(("store", kind) for kind in (room_tiles_kinds.TILE, room_tiles_kinds.TILE_OF, room_tiles_kinds.IN, room_tiles_kinds.FILE)),
                writes=(room_tiles_kinds.OUT, ("store", room_tiles_kinds.EXPORT))),
    "9": Code(python=("bake.bake_inputs",), files=("bake/shared/manifest.py",), entry="bake.bake_inputs", all_code=True,
              reads=RELEASE_FILES, writes=("manifest.json",)),
    "10": Code(data=("data/count_bands.json", "data/world/mouths_hand.json"), python=("bake.tools.verify",), files=("tools/store_check.py", "bake/shared/manifest.py"), entry="bake.tools.verify",
               reads=RELEASE_FILES + (("9", "*"), ("store", way_pieces.LEDGE)) + tuple(("store", kind) for kind in LAYOUT_KINDS + ("baked_export", "far_packed.tile")),
               writes=("verified.json",) + tuple(("store", kind) for kind in ("verify.code", "verify.sheet.code", "verify.sheet.window", "verify_verdict"))),
    "11": Code(python=("bake.place",), always="writes data/world, outside the release", reads=RELEASE_FILES + (("9", "*"), ("10", "verified.json"))),
    "12": Code(files=("tools/store.sh",), always="pushes to the store, outside the release"),
}


def command(tier, map, out, *, arda=None, settle=None, census=None, edges=None, readings=None,
            label=None, snapshot_run=None, workers=None, dump=None, from_stage=None,
            people=None, front_stairs=None, edge_land=None, keep=None, facts=None, relief=None):
    """The argv of one world_bake.py run of `tier` (module doc) into `out`. Paths are written as given; the flags a tier
    does not take are ignored (`workers` and `dump` are the baseline's). `keep`: the release stages' kept states, stage 1's out/ folder it
    writes them into, stage 2's in/ folder it reads them from."""
    if tier not in TIERS:
        raise ValueError("no tier %s: %s" % (tier, ", ".join(TIERS)))
    missing = [name for name, given in (("edges", edges), ("front_stairs", front_stairs), ("people", people), ("readings", readings),
                                        ("facts", facts), ("relief", relief)) if not given]
    if missing:
        raise ValueError("tier %s: no %s (the steps' files the bake reads; no default)" % (tier, ", ".join(missing)))
    release = tier.startswith("release")
    argv = [PYTHON, WORLD_BAKE, "--map", map, "--edges", edges, "--front-stairs", front_stairs, "--people", people,
            "--facts", facts, "--relief", relief]
    if tier.startswith("baseline"):
        argv += ["--arda", arda, "--settle", settle, "--census", census, "--readings", readings, "--surface-workers", str(workers)]
        argv += (["--surface", "quick", "--story-passes", "1", "--planes-faces", "off", "--surface-dump", dump] if tier == "baseline-fast"
                 else ["--surface", "release", "--story-passes", STORY_PASSES, "--planes-faces=all"])
        return argv + ["--out", out]
    argv += ["--settle", settle, "--census", census, "--story-passes", STORY_PASSES]
    if tier == "quick":
        argv += ["--arda", arda, "--surface", "quick", "--planes-faces=all"]
        return argv + ["--readings", readings, "--out", out]
    argv += ["--planes-faces=all", "--arda", arda, "--readings", readings]
    if not keep:
        raise ValueError("tier %s: no keep (stage 1 keeps its states in its out/, stage 2 reads them from its in/)" % tier)
    argv += ["--tile-pieces", "land" if tier == "release-land" else "world"]
    if tier == "release-land":
        return argv + ["--keep", keep, "--lean-land", "--snapshots", "--snapshot-label", label or "release-land", "--out", out]
    argv += ["--kept", keep]
    argv += ["--ledges", "--tail-steps"]
    argv += ["--edge-land", edge_land] if edge_land else []
    if out:
        argv += ["--out", out]
    return argv + ["--from-stage", from_stage or "fine_field", "--snapshot-run", snapshot_run]


def step_file(work, tag, name):
    return os.path.join(work, tag, "out", name)


def people_file(work):
    return step_file(work, "2p", "people.json")


def step_in(work, tag, name):
    return os.path.join(work, tag, "in", name)


def stamps(map, work):
    """The steps that make the knowledge layer's map-bound files from this commit's sources, before every step that reads them:
    [(tag, title, argv)]. Step 1m puts the area masks into the store; 1t and 1r read them there and write their own `work`/<tag>/out/."""
    masks = [PYTHON, "-m", "bake.inputs.area_masks"]
    facts = [PYTHON, "-m", "bake.facts.terrain_facts", "--all", "--map=%s" % map, "--out=%s" % step_file(work, "1t", "terrain_facts.json")]
    relief = [PYTHON, "tools/relief_read.py", "--restamp", "--map=%s" % map, "--out=%s" % step_file(work, "1r", "relief.json")]
    return [("1m", "the area masks on MMapper's graph, as pieces (bake/inputs/area_masks.py)", masks),
            ("1t", "terrain facts of this map and its area masks (bake/facts/terrain_facts.py)", facts),
            ("1r", "the relief reading stamped with this map (tools/relief_read.py --restamp)", relief)]


def inputs(map, work):
    """The steps that make the bake's inputs, in order: [(tag, name, argv)], the tag RELEASE_STEPS's, in the release's work folder `work`. Steps 2, 2p and 3
    write only into their own `work`/<tag>/out/ and steps 3l and 4 read the people from their `work`/<tag>/in/ (the step folder rule). The readings' facts (bake/facts/transform_facts.py on the piece store, ADR 0256), the people of every room
    (bake/people/transform_people.py on the piece store, the rules bake/inputs/folk.py build_people(), O1 place.people: from stage 0-2 inputs only,
    BEFORE any Godot step, so the edge bake reads it and never decides it; Fable's order 2026-12-03), then the story-off Godot pass: `found.gd bake-input` lays the map out once and writes
    the settle input and the rect census (4/out/settle_input.json, 4/out/census_storyoff.json; BakeFacts) beside the bake's own list
    (4/out/bake_input.json, not read: found.json's `bake` is). One Godot start where there were two (bake_facts.gd, arrow_census.gd).
    It is its own start, not part of the found pass 1: that pass runs on the last bake's story, these facts must not (the story off)."""
    facts = [PYTHON, "-m", "bake.facts.transform_facts", "--map=%s" % map, "--out=%s" % step_file(work, "2", "reading_facts.json")]
    godot = [
        "./run.sh", "--headless", "--no-header", "--script", "tools/found.gd", "--", "--map=%s" % map, "bake-input",
        "--out=%s" % step_file(work, "4", "bake_input.json"), "--facts=%s" % step_file(work, "4", "settle_input.json"),
        "--census=%s" % step_file(work, "4", "census_storyoff.json"), "--people=%s" % step_in(work, "4", "people.json")]
    edges = [PYTHON, "-m", "bake.edges.transform_edges", "--map=%s" % map, "--out=%s" % step_file(work, "3", "edges.json.gz")]
    people = [PYTHON, "-m", "bake.people.transform_people", "--map=%s" % map, "--out=%s" % people_file(work)]
    layout_rooms = [PYTHON, "-m", "bake.layout_rooms.transform_layout_rooms", "--map=%s" % map, "--people=%s" % step_in(work, "3l", "people.json"),
                    "--front-stairs=%s" % step_file(work, "3l", "front_stairs.json")]
    rooms = [PYTHON, "-m", "bake.rooms.transform_rooms", "--map=%s" % map, "--out=%s" % step_file(work, "3r", "rooms.json.gz")]
    props = [PYTHON, "-m", "bake.props.transform_props", "--map=%s" % map]
    return [("2", "reading facts", facts), ("2p", "people: who built each room (bake/inputs/folk.py)", people),
            ("props", "props: which props every room gets, decided from the readings and the word rules (bake/props/)", props),
            ("3l", "rooms layout: the layout the room facts read (bake/layout_rooms/transform_layout_rooms.py)", layout_rooms),
            ("3", "edges: every side one edge with its kind", edges),
            ("3r", "rooms: every room's facts (bake/rooms/transform_rooms.py)", rooms),
            ("4", "bake facts: settle input and census (story off)", godot)]


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = parser.add_subparsers(dest="what", required=True)
    one = sub.add_parser("command")
    one.add_argument("tier", choices=TIERS)
    for name in ("map", "out", "arda", "settle", "census", "edges", "readings", "label", "snapshot-run", "workers", "dump",
                 "from-stage", "people", "front-stairs", "edge-land", "keep", "facts", "relief"):
        one.add_argument("--" + name)
    two = sub.add_parser("inputs")
    for name in ("map", "work"):
        two.add_argument("--" + name)
    stamped = sub.add_parser("stamps")
    for name in ("map", "work"):
        stamped.add_argument("--" + name)
    a = parser.parse_args(argv)
    if a.what == "command":
        lines = command(a.tier, a.map, a.out, arda=a.arda, settle=a.settle, census=a.census, edges=a.edges, readings=a.readings,
                        label=a.label, snapshot_run=a.snapshot_run, workers=a.workers, dump=a.dump,
                        from_stage=a.from_stage, front_stairs=a.front_stairs,
                        people=a.people, edge_land=a.edge_land, keep=a.keep,
                        facts=a.facts, relief=a.relief)
        print("\n".join(lines))
    elif a.what in ("inputs", "stamps"):
        for tag, name, line in (inputs if a.what == "inputs" else stamps)(a.map, a.work):
            print("%s\t%s\t%s" % (tag, name, " ".join(shlex.quote(word) for word in line)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
