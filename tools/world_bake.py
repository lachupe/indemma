#!/usr/bin/env python3
"""Bakes the world surface: Arda laid under MUME's rooms, with heights, for the distant terrain.

MUME's map is one flat level, and between its corridors of zones there is nothing. This tool lays
a Middle-earth heightmap and GIS layers under the rooms, bent to fit MMapper's own coordinates,
and bakes what the client needs to draw the land and the sea around and between the rooms:

- data/world/height.bin: heights over the box in data/world/bake.json, two texels a MMapper
  cell, in world units above the sea, float16 little-endian, deflated. Where the main body of the
  map has a room it is the room's own height, worked out from the heightmap under it, the room's
  terrain and name, and what its words and exits say about rising and falling; away from the rooms
  it is the heightmap, through a curve that lets the mountains stand tall, blended into the rooms'
  heights over a few cells so that a pass lies in a notch between the peaks.
- data/world/ground.bin: the ground's colour, two texels per cell, RGB8, deflated: sea, shore,
  lowland, rock and snow from the heightmap, then marsh, forest, lakes, rivers and roads from
  the GIS layers, in the world's muted palette, with a soft hill shade.
- data/world/classes.bin: what the land is, two texels a cell, RGBA8, deflated: forest, marsh,
  water (the sea and lakes 255, rivers 200) and roads, for the terrain's own materials.
- data/world/world.json: what was made, from what, and how well it fits.

MMapper's coordinates are never changed: Arda is bent to MUME, not MUME to Arda. The bend is a
smoothed thin-plate spline through the named places and the river and road rooms in bake.json,
stiff enough that it never folds. Heights are relative to the whole map and chosen for play,
not metres (docs/current/bake-pipeline.md, "The stages").

The Arda data is downloaded separately (it is not in the repository; bake.json says where from):

    python3 tools/world_bake.py                         # default map (map.conf) and data root
    python3 tools/world_bake.py --map ../adra.xml --arda DIR
    python3 tools/world_bake.py --preview /tmp/world.png   # also a picture to look at
    python3 tools/world_bake.py --out DIR               # into another folder (a trial; data/world is not touched)

The local spaces and where the rooms stand come from data/overlays/found.json's `bake` section (made by `found
bake-input`, R.4's landing 7; refused when stale), or `--spaces FILE` with a list of the shape `found bake-input
--out=FILE` writes (the shape `tools/spaces.gd rooms` wrote before R.4's landing 8 removed it).

This file is the command line and the order of the stages (main(), STAGES over a BakeContext: read, fit, solve,
land, fine_field, write, planes); the work itself lives in bake/, whose names it re-exports (world_bake.X).

Needs Pillow; everything else is the standard library.
"""
from __future__ import annotations

import argparse
import collections
import copy
import dataclasses
import datetime
import json
import os
import shutil
import struct
import sys
import time
from typing import Any, Optional

# One thread for OpenMP, set before numpy loads it (MAPEDIT.108's planes hang, 2026-10-26): Arch's numpy sorts large arrays with an
# OpenMP team (libgomp). A process that sorted one and then forks hands its children a team whose threads are gone, and a child's own
# large sort (planes_faces.dilate_cells() -> np.isin -> np.unique) waits for them on a futex for ever: the planes stage stuck at
# "10 of 61 tiles", data-dependent. The bake's parallelism is its forked processes, so nothing is lost.
os.environ.setdefault("OMP_NUM_THREADS", "1")

import numpy as np  # noqa: E402
from PIL import Image, ImageDraw, ImageFilter  # noqa: E402

Image.MAX_IMAGE_PIXELS = None
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [p for p in (os.path.dirname(HERE), HERE) if p not in sys.path]
from bake.shared import reads  # noqa: E402
PROCESS_READS = reads.start_process() if __name__ == "__main__" else None
from bake.land import house_solve
from bake.shared import keys, map_seed, paths as store_paths, surface_resume  # noqa: E402
from bake.shared.common import (COMPASS, env, ENCLOSED, ENCLOSED_TERRAIN, OUTDOOR, PROJECT, WATERY, f16_at_least, f16_at_most,  # noqa: E402,F401
                         log, sha1_of, sha256_of, write_deflated)
from bake.shared.fineio import read_fine, write_fine  # noqa: E402,F401
from bake.edges.door_sites import hold as doors_hold  # noqa: E402
from bake.shared.grid import (BAND_OF_KIND, CLIFF_WORDS, CLIFF_WORDS_FROM, CLIMB_MAX, FINE, FLAT_UNDER, SIDE_DIRS,  # noqa: E402,F401
                       SIDE_LETTERS, STEEP_MIN, STEP_MAX, _axis, cell_texels, cell_texels_of, fine_dims, fine_points,
                       rect_texels, rects_overlap, rects_touch)
from bake.shared.mapxml import default_map, read_map  # noqa: E402,F401
from bake.shared.noise import _lattice, _smoothstep, value_noise  # noqa: E402,F401
from bake.shared.shapefile import layer, read_dbf, read_shp  # noqa: E402,F401
from bake.land.warp import (Coast, CoastWarp, DEM_EXTENT, DEM_LEFT, DEM_TOP, KERNEL_SCALE, Lines, Points, SEA_STEPS,  # noqa: E402,F401
                       ThinPlate, WarpGrid, crossing, fit_warp, kernel, mume_point, mume_rooms, named_lines, with_stand_cells, with_summit_cells,
                       solve_dense)
from bake.land.arda import arda_classes, arda_dem, arda_pictures, heights_of, rasterise, to_mume  # noqa: E402,F401
from bake.land.land_blend import blend, carve_coast, clear_footprint_classes, wander  # noqa: E402,F401
from bake.land import land_lay
from bake.land import arda_rivers
from bake.land import arda_cache
from bake.inputs import miniature_levels
from bake.shared import land_codecs  # noqa: E402
from bake.land import water_falls
from bake.land import valleys
from bake.land import land_pieces
from bake.land import course_joins
from bake.sockets import gem_fronts, gem_nodes
from bake.shared import manifest, story_cache, tile_keep  # noqa: E402
from bake import bake_inputs  # noqa: E402
from bake.inputs.rect_points import rect_of  # noqa: E402
from bake.inputs.spaces import (FOUND_PATH, land_cells, apply_positions, apply_rects, mmapper_cells, bake_paths, client_spaces, found_bake, placed_cell,  # noqa: E402,F401
                         spaces_of, drawn_floors, off_land, story_rows, vacated_cells, lay_vacated, land_spaces, way_in_of)
from bake.shared import game_rows, godot_variant, stage_clocks  # noqa: E402
from bake.shared.common import flow_order  # noqa: E402,F401
from bake.shared.ctx import configured_workers  # noqa: E402
from bake.shared.grid import chamfer, gauss_blur, smooth_step, window_extreme  # noqa: E402,F401
from bake.land.room_heights import (COMPASS_STEP, DIRECTION, DOWN_WORDS, RIVER_TOLERANCE, SEAT_LIMIT,  # noqa: E402,F401
                               SEEN, UP_WORDS, channel_flows, corridor_cells, exit_edges, flat_clusters,
                               main_body, profile, river_fall, river_joins, river_profile, river_spread,
                               river_stretches, room_heights, slope_cues)
from bake.land.knowledge import (LAYER_DEFAULTS, RANGE_NOT_A_TOP, SOURCE_RANK, area_facts,  # noqa: E402,F401
                            layer_settings, load_layer, load_relief, sign_of)
from bake.land.relief_land import exit_verdict, raise_summits, relief_land, relief_land_kept  # noqa: E402,F401
from bake.land.readings import (READINGS_DEFAULTS, READING_MODE_RANK, load_reading_facts, order_states,  # noqa: E402,F401
                           reading_pass, readings_settings)
from bake.land.area_solve import (area_land, changed_by_area, collar_texels, drop_land, raise_land,  # noqa: E402,F401
                             solve_area, texel_runs, tie_rooms)
from bake.land.fine import (FineLand, attach_deck_fronts, attach_house_floors, attach_natural, fine_field,  # noqa: E402,F401
                       land_with_detail, natural_places, realised_over_cellars, side_kinds, stamped_rooms, under_water_of, width_of_b)
from bake.paint import paint_stage
from bake.land import landform_field  # noqa: E402,F401
from bake.surface import land_compile  # noqa: E402,F401
from bake.surface.surface_io import surface_entrances, surface_inputs, surface_stage, write_paint, write_surface  # noqa: E402,F401
from bake.land.fine_stage import fine_stage  # noqa: E402,F401
from bake.land.read_stage import read_stage
from bake.land.fit_stage import fit_stage
from bake.land.solve_stage import solve_stage
from bake.land.land_stage import land_stage
from bake.land.room_land import room_land
from bake.shared.world_io import derived_coarse  # noqa: E402,F401
from bake import cave_shell
from bake.side_pieces import side_compose
from bake.side_pieces import side_pieces
from bake.side_pieces import frame_land
from bake.coarse_plan import coarse_bodies
from bake.land import horns
from bake.side_plan import side_hand
from bake.inputs import hand_layers, hand_receipts
from bake.shared import hand_layer_files
from bake.shared import snapshots, solver  # noqa: E402
from bake.land import solve_regions
from bake.land import sea_cliffs  # noqa: E402
from bake.side_plan.open_sides import hand_open_sides  # noqa: E402
from bake.land.settle import (AFLOAT_DECK, ARCH_LEAST, BANK_SHARE, BRIDGE_CLEARANCE, BRIDGE_CLEARANCE_MIN, BUILT_OR_DUG,  # noqa: E402,F401
                         DIP_REACH, HORIZONTAL, OFFSETS, RIVER_DIP, Settling, VERTICAL, WATER_TERRAINS, deck_bank,
                         held_bank, land_means, rect_parity, settle_bridges, settle_surface, settling_of)
from bake.land.hand import carve_rivers, course_texels, flows_let_down, hand_floors, hold_summits, keep_statements, level_hand_rivers, read_at_statements, relist_rising, rivers_rising, stamp_hand_summits, water_floors
from bake.inputs.hand_readers import read_hand_rivers, read_hand_summits, read_land_extras
from bake.land.story import DIP_LIMIT, DIP_TARGET, DIP_TERRAIN, DIP_WORDS, SET_IN_SIDES, STEP_DRIFT, STEP_ROUNDS, STORY_CAP, STORY_INDOOR, STORY_NEAR, STORY_SLACK, STORY_STEPS, STORY_STOREY, STORY_UPDOWN_GIVE, STORY_UPDOWN_LEAST, STORY_WEIGHT, STORY_WORDS, WALK_FLOOR_RULES, ground_at, overlay_ids, read_elevation_entries, story_begin, story_clues, story_cycles, story_dips, story_document, story_enforce, story_finish, story_floors, story_hand, story_links, story_reaches, story_set_in, story_solve, story_step, story_step_of, unstacked_pairs
from bake.shared.story_levels import STORY_LEVEL_TOLERANCE, STORY_STEP_DEFAULT, STORY_TOLERANCE


@dataclasses.dataclass
class BakeContext:
    """What the bake's stages hand each other, in the order main() runs them (STAGES): read, fit, solve, land, fine_field,
    write, planes. Each stage reads the fields the stages before it set and sets its own; a stage returns None to go on,
    or the exit code that stops the bake there (BAKE_STOP_AFTER=story, --story-shifts-only)."""
    args: argparse.Namespace
    story_shifts: Optional[dict] = None           # --story-shifts: the floor shifts of the pass before
    planes_dump: Optional[str] = None             # the surface's inputs the planes stage reads
    started: float = dataclasses.field(default_factory=time.time)
    reads: Any = None
    stage_marks: list = dataclasses.field(default_factory=lambda: [("start", stage_clocks.note_mark("start") or time.monotonic())])     # (with its CPU, for the cores)
    # read: the recipe and Arda's paths, the map's rooms, the local spaces and where the rooms stand
    recipe: Any = None
    dem_path: Any = None
    gis_root: Any = None
    rooms: Any = None
    spaces: Any = None
    spaces_source: Any = None
    paths: Any = None
    moved: Any = None
    shaped: Any = None
    # fit: Arda bent to MUME's cells (arda: bake/land/arda_cache.py's entry: the warp, the heightmap small, level, ground and masks)
    arda: Any = None
    fit_report: Any = None
    box: Any = None
    grid: Any = None
    heights: Any = None
    curve: Any = None
    prior: Any = None
    shaping: Any = None
    body: Any = None
    left_out: Any = None
    in_spaces: Any = None
    layer: Any = None
    story: Any = None
    id_of_key: Any = None
    height: Any = None
    neighbours: Any = None
    height_report: Any = None
    solve: Any = None
    texels: Any = None
    width: Any = None
    rows: Any = None
    land_inputs: Any = None
    # land: the coarse land (a list, as float16 holds it), the ground and the classes
    area_reports: Any = None
    surface: Any = None
    rooms_height: Any = None
    ground_mume: Any = None
    masks: Any = None
    far_blue: Any = None        # the far rivers' own blue, kept for the planes tiles (arda_rivers.far_blue(), FIX.372)
    classes: Any = None
    per_room: Any = None
    hand_courses: Any = None
    hand_summits: Any = None
    # fine_field: the fine grid and the story checked on it
    fine: Any = None
    fine_rooms: Any = None
    fine_overlaps: Any = None
    fine_report: Any = None
    fine_extra: Any = None
    finished: Any = None

    def mark(self, name):
        """A stage's end, for the clock the write stage logs."""
        self.stage_marks.append((name, time.monotonic())); stage_clocks.note_mark(name)  # noqa: E702


def main(argv=None):
    """The bake's command line. Its scratch (the story passes' shifts, the planes stage's surface inputs) lives under
    store_paths.scratch() and is removed when the bake ends, finished or not (B7b, 2026-10-21)."""
    made = []
    try:
        return bake(argv, made)
    finally:
        for folder in made:
            shutil.rmtree(folder, ignore_errors=True)


def argument_parser():
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--map", default=default_map(), help="the MMapper XML map (default: map.conf's)")
    parser.add_argument("--arda", default=None, help="folder with arda-dem/ and me-gis/ (default: store_paths.arda(), the store checkout's)")
    parser.add_argument("--recipe", default=os.path.join(PROJECT, "data", "world", "bake.json"))
    parser.add_argument("--out", default=os.path.join(PROJECT, "data", "world"))
    parser.add_argument("--preview", default=None, help="also write a PNG of the ground with the rooms on it")
    parser.add_argument("--spaces", default=None, help="the client's spaces as a file of the shape `found bake-input --out=FILE` writes; wins over found.json. Left out: found.json's `bake` section (R.4's landing 7; made by `found bake-input`)")
    parser.add_argument("--found", default=FOUND_PATH, help="the found layer whose `bake` section is read (default: data/overlays/found.json)")
    parser.add_argument("--allow-stale-bake", action="store_true", help="only warn where found.json's `bake` is stamped for other layers than its header's")
    parser.add_argument("--census", default=None, help="a census of tools/arrow_census.gd: the rects the bake stamps are compared with the layout's (heights.json `parity`)")
    parser.add_argument("--edges", default=os.path.join(PROJECT, "data", "world", "edges.json.gz"), metavar="FILE", help="what `tools/edges_bake.sh` wrote: the edge table the coarse bodies read (bake/coarse_plan/coarse_bodies.py)")
    parser.add_argument("--edge-land", default=None, metavar="FILE", help="stage 2: the edge table answered by stage 1's land (bake/edge_land/transform_edge_land.py), read from fine_field on and shipped in place of --edges")
    parser.add_argument("--people", default=os.path.join(PROJECT, "data", "world", "people.json"), metavar="FILE", help="what the release's people step "
                        "(`python3 -m bake.people.transform_people`, O1, ADR 0256) wrote: who built each room, shipped as OUT/people.json")
    parser.add_argument("--front-stairs", default=None, metavar="FILE", help="what the layout step wrote with no land: the placed ways of every space's "
                        "front room and entrance entered up or down, shipped as OUT/front_stairs.json (default: beside --edges)")
    parser.add_argument("--rooms", default=None, metavar="FILE", help="what the rooms step (`python3 -m bake.rooms.transform_rooms`) wrote: every "
                        "room's facts, shipped as OUT/rooms.json.gz with its twin rooms.var")
    parser.add_argument("--ledges", action="store_true", help="stage 2: notch the land under the whole ledge courses of the bake's store (the "
                        "ledge_course pieces release step 6w put, bake/ways/ledge_courses.py) and ship them (surface_bake.notch_ledges())")
    parser.add_argument("--shell-rooms", default=None, metavar="FILE", help="stage 2: the rooms and frames the cave shell bakes (python3 -m bake.cave_shell.shell_members, release step 6c), "
                        "kept in OUT as shell_rooms.json for the frames' land (bake/side_pieces/frame_land.py)")
    parser.add_argument("--lean-land", action="store_true", help="release stage 1 (FEAT.223 J3): leave out paint_after_planes and side_pieces.after_planes, whose files "
                        "and checks nothing reads before stage 2 does them again on its own land (sides.json is still written)")
    parser.add_argument("--settle", default=None, metavar="FILE", help="what `bake/steps/bake_facts.gd` wrote: the layout's finds that settle_surface()'s rules need (rivers under bridges, decks, vessels, deathtraps, ...). With it the floors the fine grid stamps are settled by those rules (height-field step 2a)")
    parser.add_argument("--areas", default=None, help="the areas of the knowledge layer to apply, by name, with commas (default: every area of pandora_areas.json that is not a draft; 'none' for none). A draft area is applied only when named, and never into data/world")
    parser.add_argument("--pandora-areas", default=os.path.join(PROJECT, "data", "world", "pandora_areas.json"))
    parser.add_argument("--pandora-match", default=os.path.join(PROJECT, "data", "world", "pandora_match.json"))
    parser.add_argument("--facts", default=os.path.join(PROJECT, "data", "world", "terrain_facts.json"))
    parser.add_argument("--facts-hand", default=hand_layer_files.path_of("facts"))
    parser.add_argument("--relief", default=None, help="the relief reading an area with \"prior\": \"relief\" takes its rooms' heights from (default: the area's relief_file, data/world/relief.json)")
    parser.add_argument("--set", action="append", default=[], metavar="AREA.KEY=VALUE",
                        help="a setting of the knowledge layer for one area, for this run only (as bake.json's facts.areas.<area>.<key>): --set misty-block.prior=relief")
    parser.add_argument("--table", default=None, help="also write every solved room's height here, a line '<room id> <height>' each, by id")
    parser.add_argument("--readings", default=None, metavar="off|FILE",
                        help="the room readings' heights in the first map-wide solve (TODO Y.1 option A): 'off', or the "
                             "facts of bake/facts/transform_facts.py (the bake's reading facts step), which switches them on (mode soft "
                             "where bake.json's heights.readings.mode is off). Left out: bake.json's mode, with "
                             "data/world/reading_facts.json")
    parser.add_argument("--readings-set", action="append", default=[], metavar="KEY=VALUE",
                        help="a setting of heights.readings for this run only: --readings-set cap=4.6 --readings-set mode=stated")
    parser.add_argument("--statements", default=hand_layer_files.path_of("heights"), help="the hand's height statements (SPEC section 5; default data/overlays/heights_hand.json)")
    parser.add_argument("--no-story", action="store_true", help="do not enforce the ups and downs, the storeys and the statements (heights as the first solve leaves them): a trial to compare with")
    parser.add_argument("--story-shifts", default=None, metavar="FILE", help="what the land did to the rooms' floors in an earlier bake (the file --story-shifts-out writes): the story's inequalities allow for it")
    parser.add_argument("--story-shifts-out", default=None, metavar="FILE", help="write the rooms' floor shifts here (floor minus the solved height)")
    parser.add_argument("--story-shifts-only", action="store_true", help="stop after the story is checked and the shifts are written: nothing else is written")
    parser.add_argument("--surface", choices=("off", "quick", "release"), default="release",
                        help="the land between the rooms (tools/surface_bake.py, docs/current/bake-pipeline.md, 'The surface'): release (default, the shipped data: the spline in tension per tile), quick (the same constraints, stamped and a few membrane sweeps: for editing), or off (the old flat blocks and bands)")
    parser.add_argument("--planes-faces", choices=("off", "misty", "all"), default="off",
                        help="after the world is written, solve the land again with planes and faces (tools/planes_faces_stage.py; "
                             "TERRAIN-METHOD-2026-10-19 M2-M5): 'misty' the Misty block the user looked at, 'all' every room's tile")
    parser.add_argument("--surface-dump", default=None, metavar="FILE", help="also write the surface's inputs here (a pickle) so that `python3 tools/surface_bake.py --inputs FILE` can run again without the bake")
    parser.add_argument("--surface-cache", default=None, metavar="DIR", help="quick surface: a folder of solved tiles; with it only the tiles whose constraints changed are solved again (the rest are read from the last bake)")
    tile_keep.add_arguments(parser)
    parser.add_argument("--surface-workers", type=int, default=None, metavar="N", help="processes for the surface's tiles (default: BAKE_WORKERS in machine.conf, else all cores)")
    parser.add_argument("--story-passes", type=int, default=1, metavar="N", help="bake N times, each allowing for the floor shifts of the one before (the rivers' carving moves a floor after the solve): N-1 trial passes that write nothing but the shifts, then the bake")
    parser.add_argument("--story-cache", default=None, metavar="DIR|off", help="--story-passes: keep the passes' floor shifts in DIR (default store_paths.cache(\"bake-story\")) by "
                        "what they read and the code they run, and skip the passes when the key matches (bake/shared/story_cache.py); off: run them every time")
    parser.add_argument("--story-check", action="store_true", help="--story-passes: run the passes even when the story cache has their shifts, and fail unless the bytes are the same")
    parser.add_argument("--snapshots", action="store_true",
                        help="keep each stage's snapshot in a run folder <storage>/bake-runs/<when>-<label> (bake/shared/snapshots.py; MUME_BAKE_RUNS moves it; nothing prunes it)")
    parser.add_argument("--snapshot-label", default="bake", metavar="LABEL", help="the run folder's label (default bake)")
    parser.add_argument("--from-stage", default=None, choices=snapshots.ORDER[1:], metavar="NAME",
                        help="run from stage NAME on the snapshot of the stage before it (the newest run that has one, or --snapshot-run); no story passes: the snapshot holds their shifts")
    parser.add_argument("--snapshot-run", default=None, metavar="DIR", help="the run folder --from-stage reads (default: the newest with that snapshot)")
    parser.add_argument("--manifest-only", action="store_true", help="bake nothing: OUT/manifest.json again (release.sh: stage 2 read nothing that changed)")
    return parser


def bake(argv, made):
    parser = argument_parser()
    args = parser.parse_args(argv)
    keys.require_map_lineage(args.map)
    args.front_stairs = args.front_stairs or os.path.join(os.path.dirname(os.path.abspath(args.edges)), "front_stairs.json")
    if args.manifest_only:
        write_twins(args.out)
        return log("  manifest: written again, key %s (nothing baked)" % bake_inputs.write(args.out, manifest_arguments(args), say=log)["key"][:12]) or 0
    if not args.story_shifts_only: log("  land objects: %s" % land_compile.compile_into(args.map, args.out, args.settle, args.spaces, args.found, args.allow_stale_bake))   # FEAT.226: for bake/land/landform_field.py
    if not args.story_shifts_only:
        hold_people(args)
        hold_front_stairs(args)
        hold_rooms(args)
    if args.from_stage:
        return bake_from(args, argv, made)
    if args.story_passes > 1 and not args.no_story:
        raw, kept, skip = list(sys.argv[1:] if argv is None else argv), [], False
        for token in raw:
            if skip:
                skip = False
            elif token in ("--story-passes", "--story-shifts"):
                skip = True
            elif token == "--snapshots":
                pass                                    # the trial passes keep no snapshots (they stop after fine_field)
            elif not token.startswith(("--story-passes=", "--story-shifts=")):
                kept.append(token)
        shifts_file, code = story_cache.run_passes(args, kept, made, main, manifest_arguments(args), log)
        if code:
            return code
        args.story_shifts = shifts_file
    story_shifts = None
    if args.story_shifts:
        with open(args.story_shifts) as handle:
            story_shifts = json.load(handle)["shifts"]
    planes_dump = None
    if (args.planes_faces != "off" or args.surface != "off") and not args.story_shifts_only:
        # the planes stage and the paint after it read the surface's inputs as the bake made them (a pickle; one in the temp folder when no --surface-dump is named)
        if not args.surface_dump:
            made.append(store_paths.scratch_dir("planes-faces-"))
            args.surface_dump = os.path.join(made[-1], "surface_inputs.pkl")
        planes_dump = args.surface_dump
    ctx = BakeContext(args, story_shifts, planes_dump)
    ctx.reads = PROCESS_READS
    run = snapshots.Run.new(sys.argv[1:] if argv is None else argv, args.snapshot_label,
                            inputs=bake_inputs.input_sums(manifest_arguments(args))) if args.snapshots else None
    return run_stages(ctx, STAGES, run)


def hold_people(args):
    """The people of every room (O1, place.people): the release's people step wrote them before any Godot step (bake/inputs/folk.py write, from
    stage 0-2 inputs). Held here before any stage runs, a bake from a stage's snapshot too (a missing or stale record stops the bake: no
    stage reads "no people"; whether it is current is bake/needs.py's answer), and shipped as OUT/people.json, which the land's fronts read."""
    from bake.inputs import folk
    os.makedirs(args.out, exist_ok=True)
    people = folk.load_record(args.people)
    if os.path.realpath(args.people) != os.path.realpath(os.path.join(args.out, folk.PEOPLE_FILE)):
        shutil.copyfile(args.people, os.path.join(args.out, folk.PEOPLE_FILE))
    log("  people: %d rooms, the people step's (%s)" % (len(people.get("people") or {}), args.people))


def hold_rooms(args):
    """The rooms step's facts copied into OUT as they are, its twin beside them. None given: OUT keeps what it holds."""
    if not args.rooms:
        return
    shipped = os.path.join(args.out, "rooms.json.gz")
    if os.path.realpath(args.rooms) == os.path.realpath(shipped):
        return
    shutil.copyfile(args.rooms, shipped)
    shutil.copyfile(godot_variant.twin_path(args.rooms), godot_variant.twin_path(shipped))
    log("  rooms: %s" % args.rooms)


def hold_front_stairs(args):
    """The layout step's front stairs (FrontStairs, no land) copied into OUT as they are: every load with land there seats a space entered
    up or down and draws its stair from them. None given: OUT holds none."""
    shipped = os.path.join(args.out, "front_stairs.json")
    if os.path.realpath(args.front_stairs) == os.path.realpath(shipped):
        return
    if os.path.exists(args.front_stairs):
        shutil.copyfile(args.front_stairs, shipped)
        log("  front stairs: %s" % args.front_stairs)
    elif os.path.exists(shipped):
        os.remove(shipped)
        if os.path.exists(godot_variant.twin_path(shipped)):
            os.remove(godot_variant.twin_path(shipped))
        log("  front stairs: none at %s; OUT holds none" % args.front_stairs)


def write_twins(out):
    """The binary twins of OUT's JSON files the game reads (bake/shared/godot_variant.py TWINNED, FEAT.519), written before each manifest so
    that the manifest names them: here every such file is final."""
    written = game_rows.write_all(out)
    log("  twins: %d binary twins of the game's JSON files (bake/shared/godot_variant.py)" % len(written))


def shipped_edges(args):
    return args.edge_land or args.edges


def manifest_arguments(args):
    """The arguments naming an input (bake_inputs.ARGUMENT_INPUTS) as this run resolved them, read_stage's defaults (Arda, the readings' facts) filled."""
    named = {name: getattr(args, name, None) for name in bake_inputs.ARGUMENT_INPUTS}
    return dict(named, arda=named.get("arda") or store_paths.arda(), readings=named.get("readings") or os.path.join(PROJECT, "data", "world", "reading_facts.json"))


def run_stages(ctx, stages, run):
    """The stages in order; with a snapshot run, each stage's snapshot after it (bake/shared/snapshots.py)."""
    if run is not None:
        log(f"  snapshot run: {run.path}")
    snapshots.ACTIVE = run
    try:
        for stage in stages:
            began = time.monotonic()
            code = stage(ctx)
            if code is not None:
                return code
            if run is not None:
                name = snapshots.stage_name(stage)
                summary = run.stage(ctx, name, time.monotonic() - began)
                log("  snapshot %s (%.0fs)" % (name, summary["snapshot_seconds"]))
    finally:
        snapshots.ACTIVE = None
    if (write_stage in stages or planes_stage in stages) and not ctx.args.story_shifts_only and os.path.isdir(ctx.args.out):
        write_twins(ctx.args.out)
        record = bake_inputs.write(ctx.args.out, manifest_arguments(ctx.args), say=log)
        log("  manifest: %d inputs, %d outputs, key %s (bake/shared/manifest.py)" % (len(record["inputs"]), len(record["outputs"]), record["key"][:12]))
    return 0


def bake_from(args, argv, made):
    """--from-stage NAME: the snapshot of the stage before NAME, then NAME and the stages after it."""
    names = [snapshots.stage_name(stage) for stage in STAGES]
    before = names[names.index(args.from_stage) - 1]
    parent = snapshots.find(before, args.snapshot_run)
    if parent is None:
        sys.exit("no snapshot of stage %s%s (bake once with --snapshots)" % (before, " in " + args.snapshot_run if args.snapshot_run else ""))
    folder = parent.folder(before)
    log("from stage %s: the snapshot of %s in %s" % (args.from_stage, before, parent.path))
    said = snapshots.same_flags(parent.record["argv"])
    asked = snapshots.same_flags(sys.argv[1:] if argv is None else argv)
    if said != asked:
        log("  warning: the snapshot was made with %s" % " ".join(said))
    now_inputs = bake_inputs.input_sums(manifest_arguments(args))
    ctx = snapshots.load_ctx(BakeContext, args, folder)
    ctx.reads = PROCESS_READS
    ctx.planes_dump = None
    if args.planes_faces != "off" or args.surface != "off":
        if not args.surface_dump:
            made.append(store_paths.scratch_dir("planes-faces-"))
            args.surface_dump = os.path.join(made[-1], "surface_inputs.pkl")
        ctx.planes_dump = args.surface_dump
        kept = os.path.join(parent.folder("fine_field") or "", "surface_inputs.pkl")
        if names.index(args.from_stage) > names.index("fine_field"):
            if not os.path.exists(kept):
                sys.exit("the run %s kept no surface inputs (bake it with --planes-faces)" % parent.path)
            shutil.copy2(kept, args.surface_dump)
    if args.from_stage == "planes":
        # the planes stage rewrites the written world in place: the world as the write stage left it
        os.makedirs(args.out, exist_ok=True)
        shutil.copytree(os.path.join(folder, "world"), args.out, symlinks=True, dirs_exist_ok=True)
    run = snapshots.Run.new(sys.argv[1:] if argv is None else argv, args.snapshot_label, parent, before, inputs=now_inputs) if args.snapshots else None
    return run_stages(ctx, STAGES[names.index(args.from_stage):], run)


def fine_field_stage(ctx):
    """The fine grid (fine_stage()) and the story checked on it; --story-shifts-only stops here."""
    (args, started, rooms, spaces, spaces_source, box, heights, in_spaces, story, id_of_key, height, height_report, solve, texels,
     width, rows, surface, rooms_height, masks, hand_courses, hand_summits, mark) = (
        ctx.args, ctx.started, ctx.rooms, ctx.spaces, ctx.spaces_source, ctx.box, ctx.heights, ctx.in_spaces - ctx.solve["house_rooms"], ctx.story, ctx.id_of_key,
        ctx.height, ctx.height_report, ctx.solve, ctx.texels, ctx.width, ctx.rows, ctx.surface, ctx.rooms_height, ctx.masks,
        ctx.hand_courses, ctx.hand_summits, ctx.mark)
    # The fine grid (SPEC sections 1 and 3): floors, bands and the land's detail at 8 points to a cell; height.bin is the
    # mean of the points under each of its texels.
    water, clock = np.asarray(masks[2], np.float32).reshape(rows, width) / 255.0, stage_clocks.Laps()     # (the clock: the parts' cores, FEAT.223)
    if not args.settle:
        log("  warning: no --settle FILE (bake/steps/bake_facts.gd): built groups, the rivers under bridges, the banks risen and the decks are not settled; the floors are the land's")
    land_extras = read_land_extras()
    floors_only = bool(args.story_shifts_only and story and not set(story.get("storeys") or ()) & set(story.get("solved") or ()))
    # borders design §3 (FEAT.67 P1.2): the coarse bodies over chains of closed sides, as ridges of the solve; masses.json and the edges' marks; P1.4: side_compose plans sides.json after the fine grid
    if floors_only:
        pass
    elif os.path.exists(shipped_edges(args)):
        coarse_ridges, _ = coarse_bodies.coarse_plan(args.map, shipped_edges(args), {str(i): v for i, v in height.items() if isinstance(v, (int, float))}, hand_layer_files.OVERLAYS, args.out)
        land_extras["ridges"] = list(land_extras["ridges"]) + coarse_ridges; log("  coarse bodies: %d land records" % len(coarse_ridges))
    else: log("  warning: no %s (tools/edges_bake.sh): no coarse bodies" % shipped_edges(args))  # noqa: E701
    clock.lap("land_extras, coarse_bodies")
    # the open-water sides (bake/side_plan/open_sides.py hand_open_sides()); the rooms of the sea (FIX.271): their water stands at the sea's level, the
    # height of ME-DEM's sea (lift_of(0), the height curve's first point), with the water joined to it under that level (water_bake.sea_reaches())
    open_sides, sea_rooms = hand_open_sides()
    sea_level = float(heights["height_curve"][0][1])
    solved = {"hand": not args.story_shifts_only, "mode": "off" if args.story_shifts_only else args.surface, "workers": args.surface_workers or configured_workers(), "dump": args.surface_dump, "cache": args.surface_cache, "resume": tile_keep.resume_of(args), "floors_only": floors_only, "land_extras": land_extras, "tile_keep": tile_keep.tile_keep_of(args),
              "edges": shipped_edges(args), "summits": hand_summits, "rivers": hand_courses, "open_sides": open_sides, "sea_rooms": sea_rooms, "sea_level": sea_level, "sea_cliffs": sorted([r, sd] for r, sd in side_hand.sea_cliffs(args.map)),
              "statements": args.statements, "house_rooms": sorted(solve["house_rooms"]), "bed_floors": {b: row["floor"] for b, row in (solve.get("beds") or {}).items()},
              **landform_field.canyon_inputs(landform_field.load(args.out)), "statement_edges": (story or {}).get("statement_edges") or [], "unions": (story or {}).get("unions") or [],
              "steps": [(u, l, e["need"]) for (u, l), e in ((story or {}).get("needs") or {}).items()],
              "entrances": surface_entrances(spaces), "land_cells": land_cells(spaces), "room_cells": arda_cache.room_cells(rooms),
              "falls": water_falls.bake_water_falls(rooms, id_of_key if id_of_key is not None else overlay_ids(rooms, args.map)),
              "ledges": ledges_of(args)["kept"],
              "land_rooms": {i: e for i, e in (spaces_source.get("land_rooms") or {}).items() if int((spaces_source.get("realised") or {}).get(i, (0, 0, 0, 0, 1))[4]) == 0},
              "miniatures": surface_resume.miniatures_of(spaces), "levels": {"rooms": spaces_source.get("levels") or {}, "spaces": spaces_source.get("space_levels") or {}}}  # FIX.330: a miniature is one terrace; FIX.366: the rooms' offsets from their space's ground, how each space stands
    detail = float(heights.get("detail", 1.0))
    fine, fine_rooms, fine_overlaps, fine_report, fine_extra, for_surface = fine_stage(
        rooms, height, rooms_height, surface, water, in_spaces, spaces_source.get("realised", {}), box, texels, width, rows, detail, args.settle, solve["flows"], solved)
    if for_surface is not None:
        fine_extra["surface"] = surface_stage(solved, rooms, for_surface["specs"], fine_rooms, fine_extra["fixed"], for_surface["deathtraps"], spaces_source.get("realised", {}),
                                              in_spaces, for_surface["coarse"], water, box, texels, fine, detail)
        fine = fine_extra["surface"]["fine"]
    log("  the fine grid: %d rooms stamped, %d overlaps (%.0fs)" % (fine_report["rooms"], len(fine_overlaps), time.time() - started)); clock.lap("fine_stage (stamp, surface)")  # noqa: E702
    mark("fine_field")
    finished = story_finish(dict(story, storeys={}) if floors_only else story, rooms, fine, fine_rooms, box, fine_extra["fixed"]) if story else None
    if not args.story_shifts_only and os.path.exists(os.path.join(args.out, "edges.json.gz")):     # P1.4, FIX.411: the side plan on heights.json's floors (a story pass reads none; kept by its inputs: bake/shared/call_cache.py)
        log("  side compose: %s" % stage_clocks.timed(log, "fine_field_stage", "side_compose.extras", side_compose.side_plan, args.map, os.path.join(args.out, "edges.json.gz"), drawn_floors(side_rows := house_solve.without(story_rows(fine_rooms, story, finished, miniature_levels.off_storey_rows(spaces_source.get("realised") or {}, spaces_source.get("levels") or {}, lambda east, north: ground_at(fine, box, east, north), fine_rooms, under_water_of(rooms, in_spaces, spaces_source.get("realised") or {}))), solve["house_rooms"]), spaces_source.get("levels"), fine_extra["fixed"]), hand_layer_files.OVERLAYS, args.out, {k: v["landform"] for k, v in ((solve or {}).get("landform") or {}).items()}, off_land(side_rows)).splitlines()[2])
    if finished:
        height_report["story"]["checked"] = finished["summary"]
        log("  the story: %s" % json.dumps(finished["summary"]))
    clock.lap("story_finish, side_compose.extras"); log(clock.line("fine_field_stage parts")); mark("story")  # noqa: E702
    if finished and args.story_shifts_out:
        with open(args.story_shifts_out, "w") as handle:
            json.dump({"what": "floor minus the solved height, per room (world_bake.py story_finish())", "shifts": finished["shifts"]}, handle, separators=(",", ":"))
    if args.story_shifts_only:
        log("  the story's shifts: %d rooms; unmet %d" % (len(finished["shifts"]) if finished else 0, finished["summary"]["unmet"] if finished else 0)); log(stage_clocks.stages_line(ctx.stage_marks, "of this story pass's stages"))  # noqa: E702
        return 0
    (ctx.fine, ctx.fine_rooms, ctx.fine_overlaps, ctx.fine_report, ctx.fine_extra, ctx.finished) = (
        fine, fine_rooms, fine_overlaps, fine_report, fine_extra, finished)


def write_stage(ctx):
    """The world's files: height_fine.bin, height.bin, the surface, heights.json, ground.bin, classes.bin, ledges.json and
    world.json (and --preview)."""
    (args, started, stage_marks, recipe, rooms, spaces_source, fit_report, box, curve, body, left_out, in_spaces, layer, story, height,
     neighbours, height_report, solve, texels, width, rows, area_reports, rooms_height, ground_mume, classes, per_room, fine,
     fine_rooms, fine_overlaps, fine_report, fine_extra, finished, mark) = (
        ctx.args, ctx.started, ctx.stage_marks, ctx.recipe, ctx.rooms, ctx.spaces_source, ctx.fit_report, ctx.box, ctx.curve, ctx.body,
        ctx.left_out, ctx.in_spaces, ctx.layer, ctx.story, ctx.height, ctx.neighbours, ctx.height_report, ctx.solve, ctx.texels,
        ctx.width, ctx.rows, ctx.area_reports, ctx.rooms_height, ctx.ground_mume, ctx.classes, ctx.per_room, ctx.fine, ctx.fine_rooms,
        ctx.fine_overlaps, ctx.fine_report, ctx.fine_extra, ctx.finished, ctx.mark)
    os.makedirs(args.out, exist_ok=True)
    # The portals' doors on the land (bake/edges/door_sites.py): each door's threshold at its room's floor, the last thing done to the grid here (the
    # planes stage, which writes the land again, holds them again at its end); no water mask here, so the land is only let down.
    door_list = gem_fronts.marked(fine_extra.get("doors") or [], args.map)     # (a gem's ways in: their thresholds stop at the side line)
    held_tops = hold_summits(fine, box, read_hand_summits(), FINE)
    log("  hand summits: %d points of their tops held at their heights; hand horns laid (the planes' join lays them again and holds them): %s" % (held_tops, horns.lay_flat(fine, *fine.shape, box, FINE, horns.read_hand_horns(), fine_rooms, horns.rooms_of(rooms, left_out), horns.places_of(rooms, left_out))))
    door_report = doors_hold(fine, box, door_list, fine_rooms)     # after the summits: a summit on a door's cell (LH.16) would raise it again
    log("  doors: %d portal doors, %d thresholds let down to their floors (%d points, the most %.2f)" % (
        door_report["doors"], door_report["held"], door_report["points_moved"], door_report["most"]))
    # the planes stage writes height_fine.bin again (its join, zstd's default level): no level 19 for a file it replaces (FEAT.107)
    codec, fine_sha, fine_size = write_fine(os.path.join(args.out, "height_fine.bin"), fine, 3 if args.planes_faces != "off" else 19)
    derived = derived_coarse(fine, texels)
    surface = derived.reshape(-1).astype(np.float32).tolist()
    _, land_at = room_land(surface, box, texels, width)
    # The FLOW exits read once more on the land as shipped, height.bin derived from the grid (what the client reads).
    final_rising = []
    # A room of water whose water is a reach (bake/water/water_bake.py) runs at the reach's level, over its bed: that is what must not rise.
    reach_level = {}
    shipped_water = (fine_extra.get("surface") or {}).get("water")
    if shipped_water:
        levels = {r["id"]: r["level"] for r in shipped_water["document"]["reaches"]}
        reach_level = {i: levels[k] for i, k in shipped_water["document"]["rooms"].items()}

    def running(i):
        return reach_level[i] if i in reach_level else land_at(rooms[i])
    for up, down in solve["flagged"]:
        rise = running(down) - running(up)
        if rise > RIVER_TOLERANCE:
            final_rising.append({"from": up, "to": down, "names": [rooms[up]["name"], rooms[down]["name"]], "by": round(rise, 3),
                                 "cells": [[rooms[up]["x"], rooms[up]["y"]], [rooms[down]["x"], rooms[down]["y"]]]})
    # `rising` stays what the let-down of the land left (the exceptions); the means of the grid, bands included, are listed beside it.
    height_report["rivers"]["on_the_land"]["rising_on_the_derived_land"] = {"count": len(final_rising), "most": max([r["by"] for r in final_rising] or [0.0]),
                                                                             "note": "height.bin is the mean of the points of a cell, bands included; the water runs on the floors (heights.json), which do not rise",
                                                                             "exits": sorted(final_rising, key=lambda row: -row["by"])[:40]}
    log("  the rivers on the derived land: %d of %d FLOW exits rise by more than %.2f (the most %.2f)" % (
        len(final_rising), len(solve["flagged"]), RIVER_TOLERANCE, max([r["by"] for r in final_rising] or [0.0])))
    write_deflated(os.path.join(args.out, "height.bin"), derived.astype("<f2").tobytes())
    surface_entry = write_surface(args.out, fine_extra.get("surface"), box, texels) if fine_extra.get("surface") else None
    parity = rect_parity(rooms, in_spaces, spaces_source.get("realised", {}), args.census,
                         set(story["storeys"]) | {d["room"] for d in story["dropped"]} | {e["room"] for e in story["squeezed"]} if story else set()) if args.census else None
    fine_values = (float(fine.min()), float(fine.max()))
    # FEAT.118: a realised room of a miniature whose rooms are land rooms is marked `land`: the client reads its floor from the bake (GroundHeight.baked_land_room())
    land_of = {i: e for i, e in (spaces_source.get("land_rooms") or {}).items() if int((spaces_source.get("realised") or {}).get(i, (0, 0, 0, 0, 1))[4]) == 0}
    with open(os.path.join(args.out, "heights.json"), "w") as handle:
        document = {"schema": 1, "tool": "tools/world_bake.py",
                   "what": "SPEC docs/tasks/archive/height-field/SPEC.md sections 3 and 4: per stamped room of the world frame on storey 0, "
                           "its floor, its four sides' kinds in the order n, e, s, w (F flat, S slope, T steep, C cliff), the points of "
                           "its flat core [i0, i1, j0, j1] (half open, of height_fine.bin) and the band widths [n, e, s, w]; "
                           "overlaps: [smaller, larger] rects that share points, the smaller wins; fixed: the floors of rooms the grid does not "
                           "hold (a bridge's deck, settle_surface()), {room: {floor, kind, water (a deck that is its river's own cell: "
                           "the water under it)}}; a room of water's floor is its reach's level (water.json), written by water_verdict.levels(); a row with `bed` (a negative id, no room of the map) is an AWAY gem's bed as the solve placed it (bake/sockets/gem_nodes.py).",
                   "fixed": dict(sorted(fine_extra["fixed"].items(), key=lambda kv: int(kv[0]))),
                   "hand_floors": fine_extra.get("hand_floors") or [],
                   "vacated": [list(c) for c in sorted(vacated_cells(rooms, ctx.spaces, spaces_source.get("realised", {})))],    # FIX.442: plain land, [[x, y], ...]
                   **house_solve.record(solve["house_rooms"], rooms, solve["house_spaces"], spaces_source.get("realised", {})), "report": fine_report, "parity": parity, "overlaps": fine_overlaps,
                   "rooms": {**{k: dict({"floor": v["floor"], "sides": v["sides"], "core": v["core"], "inset": v["inset"]}, **({"land": True} if k in land_of else {}), **(solve.get("landform") or {}).get(k, {}))
                                for k, v in sorted(fine_rooms.items(), key=lambda kv: int(kv[0]))}, **(solve.get("beds") or {})}}
        if finished:
            story_document(document, story, finished); document["rooms"].update(miniature_levels.off_storey_rows(spaces_source.get("realised") or {}, spaces_source.get("levels") or {}, lambda east, north: ground_at(fine, box, east, north), fine_rooms, under_water_of(rooms, in_spaces, spaces_source.get("realised") or {})))      # realised rooms on another storey: a floor each (off_storey_rows())
        json.dump(document, handle, separators=(",", ":"))
        handle.write("\n")
    mark("write_fine")
    if finished:
        hand_receipts.write(args.out, finished.get("receipts") or {})      # FIX.832: every elevation line and set_in statement answered
        with open(os.path.join(args.out, "unstacked_ups.json"), "w") as handle:
            json.dump({"schema": 1, "made": datetime.date.today().isoformat(), "tool": "tools/world_bake.py",
                       "what": "SPEC section 4: every way up or down between two rooms of the world frame that is not stacked (the two rects share "
                               "no area), nearest first: the room the exit leaves (a), where it leads (b), the exit, the distance of the rects' "
                               "centres in cells, the bearing from the lower room to the upper (8-way) and whether the rects touch. Input of the "
                               "separate up/down placement task; this work moves no rooms.",
                       "pairs": finished["unstacked"]}, handle, separators=(",", ":"))
            handle.write("\n")
    write_deflated(os.path.join(args.out, "ground.bin"), ground_mume.tobytes())
    write_deflated(os.path.join(args.out, "classes.bin"), classes.tobytes())
    write_deflated(os.path.join(args.out, arda_rivers.FAR_FILE), ctx.far_blue.tobytes())
    # The report: what was made, from what, and how well it fits.
    named_heights = {}
    for name in ["The Crown of Weathertop", "The Foot of Weathertop", "High Pass", "Entrance to the Last Homely Home",
                 "Cerin Amroth", "Inside the Grey Havens", "The Last Bridge", "Brandywine Bridge", "The Redhorn Pass"]:
        values = [height[i] for i in height if rooms[i]["name"] == name]
        if values:
            named_heights[name] = round(sum(values) / len(values), 1)

    def nearest_room(x, y, outdoor=True):
        pool = [i for i in neighbours if not outdoor or rooms[i]["terrain"] in OUTDOOR]
        return min(pool, key=lambda i: (rooms[i]["x"] - x) ** 2 + (rooms[i]["y"] - y) ** 2)

    # The knowledge layer's part of the report: per area what was applied and what came of it, the ways up and
    # down whose word step went into the land (MapElevation skips them), and each solved room's source.
    for area in layer["areas"]:
        if area["kind"] != "local_space":
            continue
        mask = sorted(area["mask"], key=int)
        kinds = collections.Counter(fact["kind"] for fact in area["facts"])
        cells = sorted({(rooms[i]["x"], rooms[i]["y"]) for i in mask if rooms[i]["z"] == 0})
        area_reports[area["name"]] = {
            "kind": "local_space", "draft": area["draft"],
            "rooms": {"mask": len(mask), "left_out_of_the_land": len(mask),
                      "already_in_a_space_of_the_clients": sum(1 for i in mask if i in in_spaces),
                      "of_the_main_body": sum(1 for i in mask if i in body)},
            "facts": {"applied": {}, "not_the_lands": {"storey": kinds.get("storey", 0)},
                      "dropped": {"a room of the space, which has no height on the land": sum(n for kind, n in kinds.items() if kind != "storey")},
                      "vetoed": sorted(area["veto"])},
            "cells_given_back_to_the_land": {
                "cells": len(cells), "box": [min(c[0] for c in cells), max(c[0] for c in cells), min(c[1] for c in cells), max(c[1] for c in cells)] if cells else [],
                "laid_by_a_room_or_a_footprint": sum(1 for x, y in cells if any(((x - box["west"]) * texels + di) + ((box["north"] - y) * texels + dj) * width in rooms_height
                                                                               for di in range(texels) for dj in range(texels)))},
            "sign_conflicts": [], "height_src": {}}
    consumed = [entry for name in sorted(area_reports) for entry in area_reports[name].get("consumed_exits", [])]
    for report in area_reports.values():
        if isinstance(report.get("consumed_exits"), list):
            report["consumed_exits"] = len(report["consumed_exits"])
    height_report["consumed_exits"] = consumed
    height_report["layer"] = dict(layer["report"], what=(
        "The knowledge layer (docs/terrain-facts.md) as this bake applied it, per area of data/world/pandora_areas.json. "
        "height_src: per room of a surface area, by overlay key, [height, the source that weighs most on its exits "
        "(hand, exit_desc, pandora, room_desc, or dem where no fact speaks), that source's residual]."),
        areas={name: area_reports[name] for name in sorted(area_reports)})
    if args.table:
        with open(args.table, "w") as handle:
            for room_id in sorted((i for i in height if rooms[i]["z"] == 0 and i in body and i not in left_out), key=int):
                handle.write("%s %r\n" % (room_id, height[room_id]))
    height_report["named"] = named_heights
    height_report["profiles"] = {
        "Redhorn: Hollin to the Dimrill Stair": profile(rooms, height, neighbours, nearest_room(345, -166), nearest_room(391, -151)),
        "High Pass: the western trail to the eastern": profile(rooms, height, neighbours, nearest_room(427, -55), nearest_room(466, -56)),
        "East Road: Bree to the Ford of Bruinen": profile(rooms, height, neighbours, nearest_room(213, -78), nearest_room(398, -74)),
    }
    values = sorted(surface)
    mark("write")
    log(stage_clocks.stages_line(stage_marks))
    world = {
        "schema": 1,
        "tool": "tools/world_bake.py",
        "recipe": "data/world/bake.json",
        "map": {"file": map_seed.file_name(args.map), "rooms": len(rooms), "sha1": sha1_of(args.map), "sha256": sha256_of(args.map),
                "bytes": map_seed.file_size(args.map)},
        # Where the spaces and moves the land was baked under came from: found.json's header (the map's sha256, the
        # rules' hash, the layers' hashes and the bake's stamp) so that a stale land shows; else a file (--spaces).
        "found": spaces_source.get("found"),
        "spaces_from": spaces_source.get("from", ""),
        "sources": {key: {k: v for k, v in value.items() if k != "path"} for key, value in recipe["sources"].items() if isinstance(value, dict)},
        "box": {k: box[k] for k in ("west", "east", "south", "north")},
        "height": {"file": "height.bin", "width": width, "height": rows, "format": "float16 little-endian, deflated",
                   "row_order": "north to south", "texels_per_room": texels, "units": "world units above the sea",
                   "min": round(values[0], 2), "max": round(values[-1], 2), "curve": curve,
                   # derived from the fine grid, which holds the land's own detail and the mountains (bake/mountain/field.py): the far land
                   # draws it as it is, with no noise of its own (WorldSurface.bind())
                   "detail_baked": True},
        "height_fine": {"file": "height_fine.bin", "width": fine.shape[1], "height": fine.shape[0], "points_per_cell": FINE,
                        "format": "float16 little-endian", "codec": codec, "row_order": "north to south",
                        "units": "world units above the sea", "min": round(fine_values[0], 3), "max": round(fine_values[1], 3),
                        "sha256": fine_sha, "bytes": fine_size},
        "doors": {"what": "the portals' doors (bake/edges/door_sites.py doors_of()): each threshold lies at its room's floor (doors.hold()), which "
                          "bake/tools/verify.py reads back (doors.faults())", "list": door_list, "held": door_report},
        "surface": surface_entry,
        "ground": {"file": "ground.bin", "width": ground_mume.size[0], "height": ground_mume.size[1],
                   "row_order": "north to south", "texels_per_room": per_room, **land_codecs.ground_spec()},
        "classes": {"file": "classes.bin", "width": classes.size[0], "height": classes.size[1],
                    "row_order": "north to south", "texels_per_room": per_room, **land_codecs.classes_spec()},
        "fit": fit_report,
        "heights": height_report,
        # Rooms the bake stood on, one for each named place: the client lays this land under a map
        # only where most of them stand where they stood here (WorldSurface.fits()).
        "anchors": [{"room": ids[0], "name": rooms[ids[0]]["name"], "x": rooms[ids[0]]["x"], "y": rooms[ids[0]]["y"]}
                    for ids in (mume_rooms(rooms, entry["mume"]) for entry in recipe["named"]) if ids],
    }
    ledges_path = os.path.join(args.out, "ledges.json")
    if args.ledges:
        held = ledges_of(args)
        shipped, planned = held["kept"], len(held["planned"])
        world["ledges"] = {"file": "ledges.json", "count": len(shipped), "planned": planned, "left_to_ladders": planned - len(shipped),
                           "why_left": "a stretch between two lane points steeper than a lane (the planner's `whole`, bake/ways/ledge_courses.py)",
                           "from": "the ledge_course pieces of release step 6w, planned on the land before the notch (two-stage release)"}
        with open(ledges_path, "w") as handle:
            json.dump({"schema": 1, "tool": "tools/world_bake.py", "what": "the ledges' courses (world units: x east, y up, z south) the bake notched "
                       "under their lanes; the client draws these", "ledges": shipped}, handle, ensure_ascii=False)
            handle.write("\n")
    else:
        for stale in (ledges_path, godot_variant.twin_path(ledges_path)):
            if os.path.exists(stale):
                os.remove(stale)
    with open(os.path.join(args.out, "world.json"), "w") as handle:
        json.dump(world, handle, indent="\t", ensure_ascii=False)
        handle.write("\n")
    if args.preview:
        preview = ground_mume.copy()
        draw = ImageDraw.Draw(preview)
        for room_id, value in height.items():
            room = rooms[room_id]
            if room["terrain"] in ENCLOSED:
                continue
            px, py = (room["x"] - box["west"]) * per_room, (box["north"] - room["y"]) * per_room
            shade = max(0, min(255, int(90 + value * 2.5)))
            draw.rectangle([px, py, px + per_room - 1, py + per_room - 1], fill=(shade, shade, int(shade * 0.85)))
        preview.save(args.preview)
    log("wrote %s: height %dx%d, ground and classes %dx%d, heights %.1f..%.1f units (%.0fs)" % (
        args.out, width, rows, ground_mume.size[0], ground_mume.size[1], values[0], values[-1], time.time() - started))


def planes_stage(ctx):
    """The sites (bake/planes/sites.py) and the planes-and-faces stage on the world written (--planes-faces)."""
    args, planes_dump, rooms, spaces, solve = ctx.args, ctx.planes_dump, ctx.rooms, ctx.spaces, ctx.solve
    from bake import play_zones
    from bake.planes import sites as site_step
    from bake.cave_shell import rooms as shell_rooms
    from bake.rooms import room_floors
    edges = shipped_edges(args)
    if args.shell_rooms:
        shutil.copyfile(args.shell_rooms, os.path.join(args.out, frame_land.SHELL_ROOMS))
    site_step.write(args.map, edges, args.out, log)
    play_zones.write(args.out, log)
    room_floors.write(args.map, shell_rooms.floor_rooms(edges, args.map) if os.path.exists(edges) else None, args.out, log)
    planes_clock = stage_clocks.Parts()
    if args.planes_faces != "off" and planes_dump:
        # The planes-and-faces stage (tools/planes_faces_stage.py): the land solved again tile by tile from the rooms' planes, the faces and the water, the world's files rewritten in place.
        import planes_faces_stage
        footprints = {(int(c[0]), int(c[1])) for space_id, space in spaces.items() if space_id not in land_spaces(ctx.spaces_source)
                      for c in (space.get("footprint") or [])}
        # the orders of the readings the bake read (--readings FILE), not data/world's whatever the bake was given
        readings_path = args.readings if args.readings not in (None, "off") else None
        with planes_clock.part("planes_faces_stage"):
            if os.environ.get("MUME_PLANES_IN_PROCESS") == "1":
                report = planes_faces_stage.run(args.out, planes_dump, args.map, planes_faces_stage.MISTY_BLOCK if args.planes_faces == "misty" else None,
                                                say=log, readings=readings_path, statements=args.statements, keep=tile_keep.planes_keep_of(args), footprints=footprints)
            else:
                report = planes_faces_stage.in_a_process(args, planes_dump, footprints, readings_path)
        # a tile that failed fails the bake (FIX.291: the 2026-10-25 trial's 13 tiles kept their old land and its verify passed over them)
        from bake.planes.planes_guard import failures
        message = failures(report)
        if message:
            log(message)
            sys.exit(message)
        # the stage changed the floors: the FLOW exits that still rise read again on the world as shipped (the retired world_surface_smoke)
        rising = relist_rising(args.out, solve["flagged"], rooms)
        log("  the rivers after the planes and faces: %d of %d FLOW exits rise by more than %.2f (the most %.2f)" % (
            len(rising), len(solve["flagged"]), RIVER_TOLERANCE, max([r["by"] for r in rising] or [0.0])))
    paint = (lambda: paint_after_planes(args, planes_dump)) if planes_dump and os.path.exists(planes_dump) and ctx.fine_extra.get("surface") else None
    from bake.surface import cover_stage
    cover = lambda: cover_stage.run(args.out, args.map, say=log, field_step="cover_field." + args.tile_pieces if getattr(args, "tile_pieces", None) else None)  # noqa: E731 FEAT.290; FEAT.67 P1.5: T0-T8 stop the bake (not in --lean-land stage 1)
    book = (ctx.finished or {}).get("receipts")      # FIX.832: the story's receipt book; the side stage answers the hand lines' sides in it
    store, scratch = ways_store(args)
    try:
        ran = stage_clocks.after_planes(planes_clock, args.lean_land, paint, lambda: (side_pieces.after_planes(args.map, args.out, hand_layer_files.OVERLAYS, log, book, bool(getattr(args, "tile_pieces", None)), store), cave_shell.in_bake(args.out, args.map, log, store)), cover,
                                        lambda: vertical_ways_after_planes(args.out, store))
        if scratch is not None and not args.lean_land:
            ways_export(args.out, store)
    finally:
        if scratch is not None:
            shutil.rmtree(scratch, ignore_errors=True)
    if book is not None and "side_pieces.after_planes" in ran:
        hand_receipts.write(args.out, book)      # the one book again, now with the side lines (written first after the story, write_fine)
    log(planes_clock.line("after the planes stage"))


def ledges_of(args):
    if not args.ledges:
        return {"planned": [], "kept": []}
    from bake.shared.store import Store
    from bake.ways import ledge_courses, way_pieces
    store = Store(store_paths.bake_store(), create=False)
    try:
        pieces = way_pieces.ledges(store.reader())
    finally:
        store.close()
    return {"planned": ledge_courses.planned(pieces), "kept": ledge_courses.kept(pieces)}


def ways_store(args):
    if getattr(args, "tile_pieces", None):
        return store_paths.bake_store(), None
    scratch = store_paths.scratch_dir("ways-store-")
    return os.path.join(scratch, "pieces.sqlite"), scratch


def vertical_ways_after_planes(out, store_path):
    from bake.shared.store import Store
    from bake.ways import gate_pieces
    store = Store(store_path)
    try:
        return gate_pieces.step(store, out, None, log)
    finally:
        store.close()


def ways_export(out, store_path):
    from bake.shared.store import Store
    from bake.ways import way_export, way_records
    store = Store(store_path)
    try:
        return way_export.export(store, None, way_records.path_in(out), say=log)
    finally:
        store.close()


def paint_after_planes(args, planes_dump):
    """paint.bin and paint_ways.bin on the final plates and corridors.bin on the final land (bake/paint/paint_stage.py, BAKE.3 step 2b), in a fresh
    process as the planes stage runs: the last thing done to the world folder, after the planes stage (or straight after the write stage with
    --planes-faces off). The write stage wrote paint_classes.bin alone."""
    import subprocess
    from bake.shared import step_record
    sys.stdout.flush()
    sys.stderr.flush()
    store = ["--tiles-store", "paint." + args.tile_pieces] if getattr(args, "tile_pieces", None) else []
    subprocess.run(step_record.command("bake.paint.paint_stage", args.out, "--inputs", planes_dump, *store), check=True, cwd=PROJECT)


STAGES = (read_stage, fit_stage, solve_stage, land_stage, fine_field_stage, write_stage, planes_stage)


if __name__ == "__main__":
    # a deterministic bake: string hashing pinned (surface_bake.pin_hash_seed())
    if os.environ.get("PYTHONHASHSEED") != "0":
        os.environ["PYTHONHASHSEED"] = "0"
        os.execv(sys.executable, [sys.executable] + sys.argv)
    sys.exit(main())
