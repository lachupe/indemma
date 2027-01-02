#!/usr/bin/env python3
"""The bake's recipes in one place (BAKE.7): the argv of every run of the land's two programs the release and the baseline
make (heights_step.py, then world_bake.py), and the Godot input steps they run before it. bake/release.sh and bake/baseline.sh
run what this returns (and `release.sh --dry-run` prints it), so a flag added to the shipped
recipe is added here once; docs/current/bake-pipeline.md points at `release.sh --dry-run`.

heights_command() is step 5h for every tier: the heights of the rooms and the coarse land, as pieces, with ground.bin. Tiers of command():
  release-land   release step 5: the land, laid once, into `out`, and the pieces later steps read of it (--tile-pieces); the paint, the ring
                 gates, the cover, the side pieces and the cave shell are release steps 7p 7v 7c 7s 7k
  baseline-fast  bake/baseline.sh fast: --surface quick, no planes/faces stage
  baseline-full  baseline.sh full: the release's settings, those later steps in the same run

From a shell, one argument per line (read with `mapfile -t`), and the input steps one shell-quoted command per line:
  python3 -m bake.recipe heights --map MAP --out OUT --arda A
  python3 -m bake.recipe command TIER --map MAP --out OUT [--arda A] [--workers N] [--dump FILE]
  python3 -m bake.recipe stamps --map MAP --work DIR       (TAG<tab>TITLE<tab>COMMAND: steps 1m, 1t, 1r: the area masks, then the knowledge layer's map-bound files)
  python3 -m bake.recipe inputs --map MAP --work DIR       (TAG<tab>TITLE<tab>COMMAND; steps 2, 2p, 3 write DIR/<tag>/out/; all steps on the piece store, ADR 0256)

RELEASE_STEPS is the release's steps by their log tag (step<TAG>.log), in the order release.sh runs them, each with its Python `entry` (the code
it runs is its run's record, ADR 0355) and what no run records: Godot scripts (their reach, manifest gd_files()), other files by their bytes, and
rows of manifest.STEP_CODE (their Godot files and data); bake/step_folders.py sums those for a step's done.json (static_sums()).
Each step's folder (bake/step_folders.py): `reads` ((TAG, NAME) an earlier step's out/ file, NAME a glob over its writes, linked into in/;
("store", KIND) a piece kind it reads; ("done", "*") every earlier step's done.json, the manifest's) and `writes` (NAME a file of its out/; ("store", KIND) a piece kind it writes).
"""
import argparse
import os
import shlex
import sys
from typing import NamedTuple

from bake import play_zones
from bake.edges import edge_pieces, transform_edges
from bake.facts import transform_facts
from bake.far import land_drawn, land_place_file
from bake.inputs import hand_receipts
from bake.land import heights_pieces, landform_field, layer_receipts, side_ground
from bake.layout import baked_layout
from bake.layout_rooms import transform_layout_rooms
from bake.edge_land import answered_sides, transform_edge_land, side_way_pieces
from bake.edges import look_receipts
from bake.paint import secret_walks
from bake.props import prop_receipts
from bake.people import transform_people
from bake.planes import mouth_patch, stage_folder
from bake.props import prop_queue, transform_props
from bake.props import kinds as props_kinds
from bake.room_rules import settle_input
from bake.room_rules.side_records import split_way
from bake.floor_pictures import kinds as floor_pictures_kinds
from bake.room_tiles import kinds as room_tiles_kinds, produce as room_tiles_producer
from bake.side_chunks import kinds as side_chunks_kinds
from bake.side_pieces import tile_pieces
from bake.rooms import map_table, room_floors, transform_rooms
from bake.shared import code_ran, found_layer, hand_layer_files, keyed_table, land_surface_pieces, room_ids, surface_resume, way_shape, world_io
from bake.shared.common import PROJECT
from bake.shared.manifest import WAYS_RECORDS
from bake.shared import outer_crowns
from bake.side_pieces import city_ring, side_pieces
from bake.surface import constraint_pieces, paint_files
from bake.ways import gate_pieces, land_ways, seat_pieces, shell_pieces, wall_pieces, way_pieces, way_receipts
from bake.ways import land_receipts

PYTHON = "python3"
HEIGHTS_BAKE = "bake.land.heights_step"
WORLD_BAKE = "bake.world_bake"
TIERS = ("release-land", "baseline-fast", "baseline-full")


class Code(NamedTuple):
    godot: tuple = ()
    files: tuple = ()
    rows: tuple = ()
    entry: str = ""
    always: str = ""
    reads: tuple = ()
    writes: tuple = ()
    sources: bool | tuple = False
    data: tuple = ()
    single_keys: tuple = ()
    queued: bool = False


GODOT_RUN = "run.sh"
LAYOUT_KINDS = ("baked_layout", "baked_ground", "baked_room", "baked_space")
TILE_PARTS = ("room", "ctx", "tile_in", "tile", "code")
HEIGHTS_STEP = "5h"
LAND_STEP = "5"
TAIL_FILES = {
    "7": (world_io.EDGES, "edges.var", "sides.json"),
    "7p": ("paint.bin", "paint_ways.bin", "corridors.bin"),
    "7c": ("cover.bin", "cover.json", "ground_field.bin", "world.json", "world.var"),
    "7s": ("side_pieces.bin", "side_ways.json.gz", "frame_land.bin"),
    "7k": ("cave_shell.bin", "play_zones_cave.json", "play_zones.json", "play_zones.var"),
}
WORLD_OWNER = {name: tag for tag, names in TAIL_FILES.items() for name in names} | {heights_pieces.GROUND_FILE: HEIGHTS_STEP}
WORLD_META = ("store", world_io.piece_kind(world_io.META, "world"))
WORLD_SURFACE = ("store", world_io.piece_kind(world_io.SURFACE, "world"))
WORLD_EDGES = ("store", world_io.piece_kind(world_io.EDGES, "world"))


def world_file(name):
    """(tag, name): the step whose out/ holds the world's `name`: the land (LAND_STEP), or the step before or after it that writes it (WORLD_OWNER); the one
    answer every later reader of the world's files goes through."""
    return (WORLD_OWNER.get(name, LAND_STEP), name)


def world_files(names):
    return tuple(world_file(name) for name in names)


GROUND_READS = world_files(("frame_land.bin", "heights.json", "surface_mask.bin", "world.json")) + (WORLD_EDGES,)
FAR_READS = world_files((
    "world.json", "height.bin", "classes.bin", "sea_mask.json", "sea_mask.bin", "faces.bin", "water.bin", "water_sheet.bin", "cover.bin",
    "surface_mask.bin", "height_fine.bin", "world.var", "sea_mask.var", "water.var", "water.json", "land_cells.bin", "side_banks.var",
    "side_banks.json", "cuts.bin", "heights.json", "heights.var", "massifs.json", "massifs.var", "surface.json", "surface.var"))
FAR_RASTER_KINDS = ("far_rasters.layer", "far_rasters.meta")
LAND_DRAWN_KINDS = ("%s.tile" % land_drawn.STEP, land_drawn.MINI, land_drawn.MINI_BOX)
LAND_PLACE_KINDS = tuple("land_place." + part for part in TILE_PARTS)
AREA_READS = (("store", "area_mask"),)
KNOWLEDGE_READS = AREA_READS + (("store", "terrain_fact"), ("store", "terrain_fact_area"), ("store", "relief"))
SMALL_READS = (("store", "fact"),) + tuple(("store", kind) for kind in settle_input.KINDS)
EDGE_READS = tuple(("store", kind) for kind in edge_pieces.KINDS)
ROOM_IDS = (("store", room_ids.KIND),)
EDGE_LAND_READS = EDGE_READS + (("store", "land_answer"), ("store", "land_asked"))
ROOM_HAND = tuple(os.path.relpath(os.path.join(hand_layer_files.OVERLAYS, name), PROJECT) for name in hand_receipts.ROOM_FILES)
LAYER_HAND = tuple(os.path.relpath(hand_layer_files.path_of(layer), PROJECT) for layer, _section in layer_receipts.DRAWN)
FACTS_HAND = os.path.relpath(hand_layer_files.path_of("facts"), PROJECT)
LAND_FILES = ("classes.bin", "cuts.bin", "faces.bin", "far_rivers.bin", "height.bin", "height_fine.bin", "heights.json", "heights.var",
        "land_cells.bin", "landform_groups.json", "masses.json", "massifs.json", "massifs.var", "mouth_seats.json", "mouth_seats.var",
        "paint_classes.bin", "planes_faces.json", "rock.bin", "room_floors.json", "room_floors.var", "room_land.json.gz", "sea_mask.bin",
        "sea_mask.json", "sea_mask.var", "side_banks.json", "side_banks.var", "side_kinds.json", "side_land.json", "side_probes.json", "sites.json",
        "steps.json", "surface.json", "surface_mask.bin", "surface.var", "unstacked_ups.json", "water.bin", "water.json", "water_sheet.bin", "water.var")
WORLD_FILES = LAND_FILES + tuple(WORLD_OWNER)
BAKE_KINDS = ("land_block", "land_block_stamp", "mountain.code", "mountain_block",
              "surface.code", "surface_blade_band", "surface_border", "surface_corridor", "surface_crag_band", "surface_drain", "surface_fill_hole",
              "surface_lip_line", "surface_plate", "surface_river", "surface_room_cuts", "surface_tile", "water_lines", "water_reach", "water_sheet",
              "water_window")
PLANES_KINDS = ("block", "code", "ctx", "plane", "room", "room_planes.solve", "room_planes.solve.code", "tile", "tile_in", "join_sheet.code",
                "join_sheet.sheet", "join_window.code", "join_window.window") + tuple(
    "join.%s%s" % (part, end) for part in ("banks", "decks_banks", "mouths") for end in ("", ".code"))
LAND_KINDS = BAKE_KINDS + tuple("%s.land%s" % (kind, end) for kind in ("land_cells", "side_bank") for end in ("", ".code")) + tuple(
    "planes.land." + part for part in PLANES_KINDS)
HEIGHTS_KINDS = heights_pieces.PASS_KINDS + heights_pieces.RETIRED
HANDED_KINDS = (land_surface_pieces.kind("land"), constraint_pieces.inputs_kind("world"), hand_receipts.book_kind("world"), WORLD_META[1],
                WORLD_SURFACE[1], room_floors.KIND) + side_ground.KINDS
SIDE_KINDS = ("side_batches.code", "side_batches:out", "side_batches_view.code", "side_batches_view:common", "side_batches_view:in",
              "side_index.code", "side_index:out", "side_index_view.code", "side_index_view:common", "side_index_view:in",
              "frame_land.code", "frame_land:out", "frame_land_view.code", "frame_land_view:common", "frame_land_view:in", "frame_storeys.code",
              "frame_storeys:out", "frame_storeys_view.code", "frame_storeys_view:common", "frame_storeys_view:in", "side_census.code",
              "side_census:out", "side_census_view.code", "side_census_view:common", "side_census_view:in", "side_first.code", "side_first:cand",
              "side_laid.code", "side_laid:cand", "side_models.code", "side_models:size", "side_plan.code", "side_plan:given", "side_view.code",
              "side_view:global", "side_view:key", "side_view:land", "side_view:world", "side_tile.code", tile_pieces.KIND)
FIELD_PARTS = ("code", "ctx", "room", "tile", "tile_in")
CONSTRAINT_KINDS = (constraint_pieces.PLATE, constraint_pieces.CUTS, constraint_pieces.CORRIDOR, constraint_pieces.LIP, constraint_pieces.FILL, code_ran.kind_of(constraint_pieces.OWNER))
PAINT_KINDS = tuple("paint.world." + part for part in FIELD_PARTS) + (paint_files.ENTRY % "world", secret_walks.KIND)
COVER_KINDS = tuple("cover_field.world." + part for part in FIELD_PARTS)
SIDE_READS = ("height_fine.bin", "height.bin", "classes.bin", "cuts.bin", "water_sheet.bin", "heights.json", "sides.json",
              "mouth_seats.json", "planes_faces.json", "side_land.json", "water.json", "sea_mask.bin", landform_field.GROUPS, landform_field.ROOMS)
RELEASE_FILES = (("2p", "people.json"), ("2p", "people.var"), ("3r", "rooms.json.gz"), ("3r", "rooms.var"), ("3l", "front_stairs.json"),
                 ("3l", "front_stairs.var"), ("8p", "people_floors.json"), ("8p", "people_floors.var")) + world_files(WORLD_FILES) + (("8w", WAYS_RECORDS), ("8w", "ways.var"), ("8w", hand_receipts.FILE), ("8", "*"), ("8o", "*"),
                 ("8i", "*"), ("8x", "*"), ("8f", "*"), *(("8n", name) for name in land_place_file.NAMES), ("8te", "room_tiles.bin"), ("8r", "wall_facts.bin"), ("8ue", floor_pictures_kinds.OUT), ("8ce", side_chunks_kinds.OUT),
                 ("8m", map_table.OUT))
LAND_VERIFY_FILES = ("classes.bin", "cuts.bin", "edges.json.gz", "faces.bin", "height.bin", "height_fine.bin", "heights.json", "landform_groups.json",
                     "mouth_seats.json", "paint.bin", "paint_classes.bin", "paint_ways.bin", "planes_faces.json", "rock.bin",
                     "room_land.json.gz", "sea_mask.bin", "sea_mask.json", "side_probes.json", "sites.json", "surface.json", "surface_mask.bin",
                     "water.bin", "water.json", "water_sheet.bin", "world.json")
SIDES_VERIFY_FILES = ("cuts.bin", "edges.json.gz", "frame_land.bin", "height_fine.bin", "side_pieces.bin", "water_sheet.bin", "world.json")
PIECES_VERIFY_FILES = ("cave_shell.bin", "cuts.bin", "edges.json.gz", "frame_land.bin", "height_fine.bin", "heights.json", "room_floors.json", "surface.json",
                       "water.json", "world.json")
EDGE_PIECES = tuple(("store", kind) for kind in ("door", "edge", "edge_land"))
LAYOUT_PIECES = tuple(("store", kind) for kind in (*LAYOUT_KINDS, "baked_export", *(baked_layout.kind_of(kind, baked_layout.SEAT) for kind in (
    baked_layout.FIELD, baked_layout.ROOM, baked_layout.SPACE))))


def verdicts(stage):
    """The kinds one judging step before step 10 writes (bake/verification/checks.py STAGES): its verdicts and its code's record."""
    return (("store", "verify_%s_verdict" % stage), ("store", "verify.%s.code" % stage))


EARLIER_VERDICTS = tuple(kind for stage in ("rooms", "land", "sides", "caves", "pieces") for kind in verdicts(stage))
VERIFY_DATA = ("data/count_bands.json", "data/verify_bands.json", "data/world/mouths_hand.json")
ROOM_TILE_PIECES = tuple(("store", kind) for kind in (room_tiles_kinds.IN, *room_tiles_kinds.PAYLOADS))
ROOM_TILES_READS = world_files((
    "classes.bin", "cover.bin", "cuts.bin", "edges.var", "faces.bin", "frame_land.bin", "ground_field.bin", "height.bin",
    "height_fine.bin", "heights.var", "land_cells.bin", "massifs.var", "mouth_seats.var", "play_zones.var", "sea_mask.bin",
    "sea_mask.var", "side_banks.var", "surface_mask.bin", "surface.var", "water.bin", "water_sheet.bin", "water.var", "world.var")) + (
    ("8x", "layout.var"), ("8x", "room_rows.bin"), ("8", "overlay.var"), ("3r", "rooms.var"), ("8w", "ways.var"),
    ("data", "data/world/features.json.gz")) + tuple(("store", kind) for kind in room_tiles_producer.INPUTS)

WALL_FACTS_READS = world_files((
    "classes.bin", "cover.bin", "cuts.bin", "edges.var", "faces.bin", "frame_land.bin", "height.bin", "height_fine.bin", "heights.var", "land_cells.bin",
    "massifs.var", "room_floors.var", "sea_mask.bin", "sea_mask.var", "side_banks.var", "side_pieces.bin", "surface_mask.bin", "surface.var", "water.bin",
    "water_sheet.bin", "water.var", "world.var")) + (
    ("8x", "layout.var"), ("8x", "room_rows.bin"), ("8", "overlay.var"), ("3r", "rooms.var"), ("8w", "ways.var"))


def store_reads(transformer):
    """A transformer step's store reads: its module's INPUTS (bake/inputs/transform.py reads every one of them each run)."""
    return tuple(("store", kind) for kind in transformer.INPUTS)


TRANSFORMERS = {
    "bake.people.transform_people": transform_people.STEP,
    "bake.props.transform_props": transform_props.STEP,
    "bake.rooms.transform_rooms": transform_rooms.STEP,
    "bake.facts.transform_facts": transform_facts.STEP,
    "bake.layout_rooms.transform_layout_rooms": transform_layout_rooms.STEP,
    "bake.edges.transform_edges": transform_edges.STEP,
}
MAP = ("map",)
PLACEMENT = MAP + (os.path.relpath(hand_layer_files.path_of("layout"), PROJECT),)
HEIGHTS_SOURCES = PLACEMENT + (found_layer.REL,) + tuple("data/overlays/%s.json" % layer for layer in ("readings", "readings_ceilings", "readings_places", "readings_water"))
MASONRY = MAP + (found_layer.REL,)


RELEASE_STEPS = {
    "1m": Code(rows=("area_masks",), entry="bake.inputs.area_masks",
               reads=(("store", "room.pm"),), writes=(("store", "area_mask"),)),
    "1r": Code(rows=("relief",), entry="bake.land.relief", sources=MAP, data=("data/world/relief.json", "data/world/bake.json"),
               reads=AREA_READS + (("store", "room.pm"),), writes=(("store", "relief"),)),
    "2": Code(sources=True, entry="bake.facts.transform_facts",
              reads=store_reads(transform_facts.STEP), writes=(("store", "fact"), ("store", "facts.code"))),
    "2p": Code(sources=True, entry="bake.people.transform_people",
               reads=store_reads(transform_people.STEP), writes=("people.json", "people.var", ("store", "people"), ("store", "people.code"))),
    "props": Code(sources=True, rows=("props",), entry="bake.props.transform_props",
                  reads=store_reads(transform_props.STEP),
                  writes=tuple(("store", kind) for kind in props_kinds.KINDS + prop_queue.PRIVATE + ("props.code",))),
    "3l": Code(sources=True, data=("data/world/rule_settings.json", way_shape.TABLE, "data/props/ways.json",
                                    "data/vocab/ground_colours.json", "data/vocab/space_kinds.json", "data/house_kit/plot_houses.json",
                                    "data/vocab/room_sizes.json", "data/house_kit/elven_roofs.json", "data/house_kit/mallorn_frames.json", "data/house_kit/beorn_crowns.json",
                                    "data/house_kit/roof_crowns.json", "data/house_kit/bree_crowns.json", "data/house_kit/fornost_crowns.json", "data/house_kit/outer_crowns.json", "data/house_kit/land_plots.json"), entry="bake.layout_rooms.transform_layout_rooms",
               reads=store_reads(transform_layout_rooms.STEP),
               writes=("front_stairs.json", "front_stairs.var", ("store", "layout_room"), ("store", "layout_space"), ("store", "layout_stair"),
                       ("store", transform_layout_rooms.STAIR_FILE), ("store", "layout_storey"), ("store", "layout_land"), ("store", "layout_elevation"), ("store", "layout_rooms.code"))),
    "1t": Code(rows=("terrain_facts",), entry="bake.facts.terrain_facts",
               sources=MAP, data=(FACTS_HAND,), single_keys=(("layout_room", "meta"),),
               reads=AREA_READS + (("store", "layout_room"), ("store", "layout_elevation")),
               writes=(("store", "terrain_fact"), ("store", "terrain_fact_area"))),
    "3": Code(sources=True, entry="bake.edges.transform_edges",
              reads=store_reads(transform_edges.STEP) + tuple(("store", kind) for kind in transform_edges.RETIRED),
              writes=tuple(("store", kind) for kind in ("edge", "door", "exit_door", "side_row", "frame", "world_moved", "model", "edge_land", "edge_table", "edge_room", "edge_reads", "edge_kept", "edge_fact", "edges.code") + transform_edges.RETIRED)),
    "3r": Code(sources=True, entry="bake.rooms.transform_rooms",
               reads=store_reads(transform_rooms.STEP),
               writes=("rooms.json.gz", "rooms.var", ("store", "room_fact"), ("store", "room_fact_reads"), ("store", transform_rooms.ROW), ("store", "rooms.code"))),
    "3y": Code(data=VERIFY_DATA, entry="bake.tools.verify", reads=EDGE_PIECES, writes=verdicts("rooms")),
    "5h": Code(sources=HEIGHTS_SOURCES, entry=HEIGHTS_BAKE, reads=KNOWLEDGE_READS + SMALL_READS + tuple(("store", kind) for kind in HEIGHTS_KINDS),
               writes=(heights_pieces.GROUND_FILE,) + tuple(("store", kind) for kind in heights_pieces.KINDS + HEIGHTS_KINDS)),
    "5": Code(sources=True, entry=WORLD_BAKE, data=(split_way.ROOF_WALKS,),
              reads=SMALL_READS + (("store", transform_people.OUTPUT), ("store", "layout_stair")) + EDGE_READS + ROOM_IDS + tuple(("store", kind) for kind in heights_pieces.KINDS),
              writes=LAND_FILES + tuple(("store", kind) for kind in LAND_KINDS + HANDED_KINDS + surface_resume.STORE_KINDS + stage_folder.KEPT_KINDS + (mouth_patch.PIECES,))),
    "6e": Code(sources=MAP, rows=("edge_land",), entry="bake.edge_land.transform_edge_land",
               reads=tuple(("store", kind) for kind in transform_edge_land.inputs("land")),
               writes=tuple(("store", kind) for kind in ("land_answer", "land_asked", side_way_pieces.KIND, "edge_land.inputs", "edge_land.code"))),
    "6c": Code(sources=MASONRY,
               rows=("cave_shell_members",), entry="bake.cave_shell.shell_members", queued=True,
               reads=EDGE_LAND_READS + ROOM_IDS + (("store", "edge_kept"),),
               writes=(("store", "shell_room"), ("store", "shell_frame"))),
    "6w": Code(sources=MAP, rows=("way_land",), entry="bake.ways.land_ways", queued=True,
               reads=tuple(("store", kind) for kind in land_ways.BASE_INPUTS + (land_surface_pieces.kind("land"),)),
               writes=tuple(("store", baked_layout.kind_of(kind, baked_layout.LAND)) for kind in baked_layout.KINDS)
               + tuple(("store", kind) for kind in way_pieces.KINDS + (way_pieces.READS, code_ran.kind_of(way_pieces.BY)))),
    "7": Code(sources=PLACEMENT + (found_layer.REL,), entry="bake.edge_land.answered_sides", data=(split_way.ROOF_WALKS,),
              reads=EDGE_LAND_READS + ROOM_IDS + tuple(("store", kind) for kind in ("shell_room", "shell_frame", "room_fact") + side_ground.KINDS + answered_sides.RETIRED),
              writes=TAIL_FILES["7"] + (WORLD_EDGES,) + tuple(("store", kind) for kind in answered_sides.RETIRED)),
    "7p": Code(sources=MAP, rows=("paint",), entry="bake.paint.paint_stage",
               reads=world_files(("surface_mask.bin", "heights.json", "height_fine.bin")) + (WORLD_META, WORLD_SURFACE)
               + tuple(("store", kind) for kind in (constraint_pieces.inputs_kind("world"), secret_walks.FACE_KIND, secret_walks.DOOR_KIND) + CONSTRAINT_KINDS + PAINT_KINDS)
               + ROOM_IDS,
               writes=TAIL_FILES["7p"] + tuple(("store", kind) for kind in PAINT_KINDS)),
    "7v": Code(rows=("way_gates",), entry="bake.ways.gate_pieces",
               reads=(WORLD_SURFACE, ("store", side_way_pieces.KIND)),
               writes=(("store", gate_pieces.KIND),)),
    "7c": Code(sources=MASONRY, rows=("cover_field",), data=(os.path.relpath(hand_layer_files.path_of("growth"), PROJECT),),
               entry="bake.surface.cover_stage",
               reads=world_files(("heights.json", "planes_faces.json")) + (WORLD_META,)
               + tuple(("store", kind) for kind in ("props_room", paint_files.ENTRY % "world") + COVER_KINDS),
               writes=TAIL_FILES["7c"] + tuple(("store", kind) for kind in COVER_KINDS)),
    "7y": Code(sources=MASONRY, data=VERIFY_DATA + ("data/house_kit/land_plots.json",), entry="bake.tools.verify", reads=world_files(LAND_VERIFY_FILES),
               writes=verdicts("land") + (("store", "verify.sheet.code"), ("store", "verify.sheet.window"))),
    "7s": Code(sources=PLACEMENT + (found_layer.REL,), rows=("side_view",), entry="bake.side_pieces.side_pieces", data=(side_pieces.SEAT_RATCHET, "data/props/side_families.json", split_way.ROOF_WALKS, outer_crowns.TABLE, "data/house_kit/street_plots.json", city_ring.CAMP_OUTSIDES, "data/model_doors.json", keyed_table.PIECES, "data/overlays/fillers_hand.json"),
               reads=world_files(SIDE_READS) + (WORLD_META, WORLD_SURFACE, WORLD_EDGES, ("store", "people"))
               + tuple(("store", kind) for kind in ("shell_room", "shell_frame", "room_fact", baked_layout.kind_of(baked_layout.GROUND, baked_layout.LAND), hand_receipts.book_kind("world")) + SIDE_KINDS),
               writes=TAIL_FILES["7s"] + tuple(("store", kind) for kind in SIDE_KINDS + (wall_pieces.KIND, hand_receipts.book_kind(hand_receipts.SIDES)))),
    "7sy": Code(sources=MAP, data=VERIFY_DATA, entry="bake.tools.verify", reads=world_files(SIDES_VERIFY_FILES) + (("3r", "rooms.json.gz"),), writes=verdicts("sides")),
    "7k": Code(sources=PLACEMENT + (found_layer.REL,), rows=("cave_shell_ways",), entry="bake.cave_shell.step",
               data=("data/floor_kinds.json", "data/culture_floors.json", "data/render/floor_tiles.json"),
               reads=(WORLD_EDGES,) + tuple(("store", kind) for kind in (way_pieces.END, side_way_pieces.KIND, gate_pieces.KIND, wall_pieces.KIND, shell_pieces.PEOPLE, "room_fact")),
               writes=TAIL_FILES["7k"] + tuple(("store", kind) for kind in (*shell_pieces.KINDS, play_zones.KIND))),
    "7ky": Code(sources=MASONRY, data=VERIFY_DATA, entry="bake.tools.verify", reads=world_files(("cave_shell.bin", "edges.json.gz")), writes=verdicts("caves")),
    "8s": Code(sources=MAP, rows=("way_seat",), entry="bake.ways.seat_pieces", queued=True,
               reads=world_files(land_ways.LAND_FILES) + tuple(("store", kind) for kind in seat_pieces.inputs()),
               writes=tuple(("store", baked_layout.kind_of(kind, baked_layout.SEAT)) for kind in baked_layout.KINDS)
               + tuple(("store", kind) for kind in seat_pieces.KINDS + (seat_pieces.READS, code_ran.kind_of(seat_pieces.BY)))),
    "8w": Code(rows=("way_export",), entry="bake.ways.way_export", data=ROOM_HAND + LAYER_HAND,
               reads=tuple(("store", kind) for kind in (way_pieces.END, side_way_pieces.KIND, gate_pieces.KIND, wall_pieces.KIND) + shell_pieces.KINDS
                           + seat_pieces.KINDS + way_receipts.INPUTS + look_receipts.INPUTS
                           + prop_receipts.INPUTS + land_receipts.INPUTS + layer_receipts.INPUTS)
               + (WORLD_SURFACE,),
               writes=(WAYS_RECORDS, "ways.var", hand_receipts.FILE)),
    "8": Code(sources=PLACEMENT, rows=("layout",), entry="bake.layout.transform_layout",
              reads=world_files(name for name in WORLD_FILES if name not in TAIL_FILES["7k"] + ("ground.bin",))
              + (("8w", WAYS_RECORDS), ("8w", "ways.var")) + ROOM_IDS + (("store", "entry"), ("store", "props_room"), ("store", "people"), ("store", "layout_stair"),
                 ("store", "shell_room"), ("store", "shell_frame"), ("store", "side_row")),
              writes=("overlay.var",) + tuple(("store", kind) for kind in LAYOUT_KINDS)),
    "8p": Code(entry="bake.people_floor", data=tuple(os.path.relpath(hand_layer_files.path_of(layer), PROJECT) for layer in ("layout", "play_zones")),
               reads=tuple(("store", kind) for kind in (land_surface_pieces.kind("land"), "room_fact", "room.pm", "entry",
                                                     play_zones.KIND, *LAYOUT_KINDS)),
               writes=("people_floors.json", "people_floors.var")),
    "8o": Code(
        entry="bake.ground_owners.ground_owners",
        reads=GROUND_READS + (("store", "baked_layout"), ("store", "baked_ground"), ("store", "baked_room"),
               ("store", "baked_space")),
        writes=("ground_owners.json.gz",),
    ),
    "8i": Code(sources=MAP, data=("data/vocab/", "data/world/map_lineage.json", FACTS_HAND), rows=("land_inputs",), entry="bake.land_inputs.land_inputs",
               reads=GROUND_READS + tuple(("store", kind) for kind in LAYOUT_KINDS),
               writes=("land_inputs.bin",) + tuple(("store", "land_inputs." + part) for part in TILE_PARTS)),
    "8x": Code(data=("data/vocab/", "data/world/map_lineage.json"), entry="bake.layout.transform_layout",
               reads=tuple(("store", kind) for kind in LAYOUT_KINDS),
               writes=("layout.var", "room_rows.bin", ("store", "baked_export"))),
    "8y": Code(sources=True, data=VERIFY_DATA, entry="bake.tools.verify",
               reads=world_files(PIECES_VERIFY_FILES) + (("3r", "rooms.json.gz"), ("8w", WAYS_RECORDS), ("8w", hand_receipts.FILE), ("8x", "layout.var"), ("8x", "room_rows.bin"))
               + LAYOUT_PIECES,
               writes=verdicts("pieces")),
    "8g": Code(rows=("far_rasters",), files=(GODOT_RUN,), entry="bake.far.far_rasters",
               reads=FAR_READS + tuple(("store", kind) for kind in LAYOUT_KINDS),
               writes=tuple(("store", kind) for kind in FAR_RASTER_KINDS)),
    "8f": Code(sources=MAP, rows=("far_levels", "far_packed", "land_drawn"), data=("data/overlays/regions.json",), files=(GODOT_RUN,), entry="bake.far.far_levels",
               reads=GROUND_READS + FAR_READS + tuple(("store", kind) for kind in LAYOUT_KINDS + ("land_inputs.tile", "paint.world.tile", mouth_patch.PIECES) + FAR_RASTER_KINDS),
               writes=tuple("far_levels.%d.bin" % part for part in range(4)) + tuple(("store", prefix + part) for prefix in ("far_levels.", "far_packed.") for part in TILE_PARTS)
               + tuple(("store", kind) for kind in land_drawn.KINDS)),
    "8n": Code(rows=("land_place",), entry="bake.far.land_place",
               reads=tuple(("store", kind) for kind in LAND_DRAWN_KINDS + FAR_RASTER_KINDS + LAYOUT_KINDS + ("land_inputs.tile", "paint.world.tile", secret_walks.KIND, mouth_patch.PIECES)),
               writes=tuple(land_place_file.NAMES) + tuple(("store", kind) for kind in LAND_PLACE_KINDS)),
    "8t": Code(rows=("room_tiles",), files=(GODOT_RUN,), entry="bake.room_tiles.produce",
               reads=ROOM_TILES_READS, writes=ROOM_TILE_PIECES + (("store", room_tiles_kinds.NUMBERS), ("store", room_tiles_kinds.FILE), ("store", room_tiles_kinds.HELD))),
    "8tp": Code(rows=("room_tiles_packed",), entry="bake.room_tiles.packed",
                reads=ROOM_TILE_PIECES,
                writes=tuple(("store", kind) for kind in (room_tiles_kinds.TILE, room_tiles_kinds.TILE_OF, "room_tiles_packed.code"))),
    "8te": Code(rows=("room_tiles_export",), entry="bake.room_tiles.export",
                reads=tuple(("store", kind) for kind in (room_tiles_kinds.TILE, room_tiles_kinds.TILE_OF, room_tiles_kinds.FILE)),
                writes=(room_tiles_kinds.OUT, ("store", room_tiles_kinds.EXPORT))),
    "8r": Code(rows=("wall_facts",), files=(GODOT_RUN,), entry="bake.wall_facts.produce", reads=WALL_FACTS_READS, writes=("wall_facts.bin",)),
    "8u": Code(rows=("floor_pictures",), files=floor_pictures_kinds.SHADERS,
               entry="bake.floor_pictures.produce", reads=(("store", floor_pictures_kinds.NUMBERS),),
               writes=(("store", floor_pictures_kinds.PICTURE),)),
    "8ue": Code(rows=("floor_pictures_export",), entry="bake.floor_pictures.export",
                reads=(("store", floor_pictures_kinds.PICTURE),),
                writes=(floor_pictures_kinds.OUT, ("store", floor_pictures_kinds.EXPORT))),
    "8c": Code(rows=("side_chunks",), entry="bake.side_chunks.produce",
               reads=(("store", tile_pieces.KIND),),
               writes=tuple(("store", kind) for kind in (side_chunks_kinds.IN, side_chunks_kinds.ROWS, side_chunks_kinds.CODE))),
    "8ce": Code(rows=("side_chunks_export",), entry="bake.side_chunks.export",
                reads=(("store", side_chunks_kinds.ROWS),),
                writes=(side_chunks_kinds.OUT, ("store", side_chunks_kinds.EXPORT))),
    "8m": Code(sources=MAP, rows=("map_table",), entry="bake.rooms.map_table", writes=(map_table.OUT,)),
    "9": Code(files=("bake/shared/manifest.py",), entry="bake.bake_inputs",
              reads=RELEASE_FILES + (("done", "*"),), writes=("manifest.json",)),
    "10": Code(sources=True, data=VERIFY_DATA, files=("tools/store_check.py", "bake/shared/manifest.py"), entry="bake.tools.verify",
               reads=RELEASE_FILES + (("9", "*"), ("store", "far_packed.tile"), ("store", "land_place.tile"), ("store", LAND_DRAWN_KINDS[0]), ("store", "land_inputs.tile"),
               ("store", secret_walks.KIND)) + tuple(("store", kind) for kind in FAR_RASTER_KINDS) + EDGE_PIECES + LAYOUT_PIECES + EARLIER_VERDICTS,
               writes=("verified.json",) + tuple(("store", kind) for kind in ("verify.code", "verify_verdict"))),
    "11": Code(always="writes data/world, outside the release", reads=RELEASE_FILES + (("9", "*"), ("10", "verified.json"))),
    "12": Code(files=("tools/store.sh",), always="pushes to the store, outside the release"),
}


def heights_command(map, out, arda):
    """The argv of step 5h into `out`, the same for the release and both baselines."""
    return [PYTHON, "-m", HEIGHTS_BAKE, "--map", map, "--arda", arda, "--out", out]


def command(tier, map, out, *, arda=None, workers=None, dump=None):
    """The argv of one world_bake.py run of `tier` (module doc) into `out`. Paths are written as given; the flags a tier
    does not take are ignored (`workers` and `dump` are the baseline's)."""
    if tier not in TIERS:
        raise ValueError("no tier %s: %s" % (tier, ", ".join(TIERS)))
    argv = [PYTHON, "-m", WORLD_BAKE, "--map", map]
    if tier.startswith("baseline"):
        argv += ["--arda", arda, "--surface-workers", str(workers)]
        argv += (["--surface", "quick", "--planes-faces", "off", "--surface-dump", dump] if tier == "baseline-fast"
                 else ["--surface", "release", "--planes-faces=all"])
        return argv + ["--out", out]
    return argv + ["--planes-faces=all", "--arda", arda, "--tile-pieces", "--out", out]


def step_file(work, tag, name):
    return os.path.join(work, tag, "out", name)


def people_file(work):
    return step_file(work, "2p", "people.json")


def step_in(work, tag, name):
    return os.path.join(work, tag, "in", name)


def stamps(map, work):
    masks = [PYTHON, "-m", "bake.inputs.area_masks"]
    relief = [PYTHON, "-m", "bake.land.relief", "--map=%s" % map]
    return [("1m", "the area masks on MMapper's graph, as pieces (bake/inputs/area_masks.py)", masks),
            ("1r", "the relief reading, checked against this map's rooms (bake/land/relief.py)", relief)]


def inputs(map, work):
    facts = [PYTHON, "-m", "bake.facts.transform_facts", "--map=%s" % map]
    terrain_facts = [PYTHON, "-m", "bake.facts.terrain_facts", "--all", "--map=%s" % map]
    edges = [PYTHON, "-m", "bake.edges.transform_edges", "--map=%s" % map]
    people = [PYTHON, "-m", "bake.people.transform_people", "--map=%s" % map, "--out=%s" % people_file(work)]
    layout_rooms = [PYTHON, "-m", "bake.layout_rooms.transform_layout_rooms", "--map=%s" % map,
                    "--front-stairs=%s" % step_file(work, "3l", "front_stairs.json")]
    rooms = [PYTHON, "-m", "bake.rooms.transform_rooms", "--map=%s" % map, "--out=%s" % step_file(work, "3r", "rooms.json.gz")]
    props = [PYTHON, "-m", "bake.props.transform_props", "--map=%s" % map]
    return [("2", "reading facts", facts), ("2p", "people: who built each room (bake/inputs/folk.py)", people),
            ("props", "props: which props every room gets, decided from the readings and the word rules (bake/props/)", props),
            ("3l", "rooms layout: the layout the room facts read (bake/layout_rooms/transform_layout_rooms.py)", layout_rooms),
            ("1t", "terrain facts: of this map and its area masks (bake/facts/terrain_facts.py)", terrain_facts),
            ("3", "edges: every side one edge with its kind", edges),
            ("3r", "rooms: every room's facts (bake/rooms/transform_rooms.py)", rooms)]


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = parser.add_subparsers(dest="what", required=True)
    one = sub.add_parser("command")
    one.add_argument("tier", choices=TIERS)
    for name in ("map", "out", "arda", "workers", "dump"):
        one.add_argument("--" + name)
    before = sub.add_parser("heights")
    for name in ("map", "out", "arda"):
        before.add_argument("--" + name, required=True)
    two = sub.add_parser("inputs")
    for name in ("map", "work"):
        two.add_argument("--" + name)
    stamped = sub.add_parser("stamps")
    for name in ("map", "work"):
        stamped.add_argument("--" + name)
    a = parser.parse_args(argv)
    if a.what == "command":
        lines = command(a.tier, a.map, a.out, arda=a.arda, workers=a.workers, dump=a.dump)
        print("\n".join(lines))
    elif a.what == "heights":
        print("\n".join(heights_command(a.map, a.out, a.arda)))
    elif a.what in ("inputs", "stamps"):
        for tag, name, line in (inputs if a.what == "inputs" else stamps)(a.map, a.work):
            print("%s\t%s\t%s" % (tag, name, " ".join(shlex.quote(word) for word in line)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
