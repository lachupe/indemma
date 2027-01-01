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
- data/world/classes.bin: what the land is, two texels a cell, RGBA8, deflated: forest, marsh,
  water (the sea and lakes 255, rivers 200) and roads, for the terrain's own materials.
- data/world/world.json: what was made, from what, and how well it fits.

MMapper's coordinates are never changed: Arda is bent to MUME, not MUME to Arda. The bend is a
smoothed thin-plate spline through the named places and the river and road rooms in bake.json,
stiff enough that it never folds. Heights are relative to the whole map and chosen for play,
not metres (docs/current/bake-pipeline.md, "The stages").

The Arda data is downloaded separately (it is not in the repository; bake.json says where from):

    python3 -m bake.world_bake                         # default map (map.conf) and data root
    python3 -m bake.world_bake --map ../adra.xml --arda DIR
    python3 -m bake.world_bake --out DIR               # into another folder (a trial; data/world is not touched)

The heights of the rooms and the coarse land are not solved here: release step 5h (bake/land/heights_step.py) made them, and this run takes
them from the bake store by name (bake/land/heights_pieces.py). The local spaces and where the rooms stand come from
data/overlays/found.json's `bake` section (made by `found bake-input`, R.4's landing 7; refused when stale).

This file is the command line and the order of the stages (main(), STAGES over a BakeContext: read, fit, heights, fine_field, write,
planes); the work itself lives in bake/, whose names it re-exports (world_bake.X).

Needs Pillow; everything else is the standard library.
"""
from __future__ import annotations

import argparse
import contextlib
import dataclasses
import json
import os
import pickle
import shutil
import subprocess
import sys
import time
from typing import Any, Optional

os.environ.setdefault("OMP_NUM_THREADS", "1")

import numpy as np  # noqa: E402
from PIL import Image  # noqa: E402

Image.MAX_IMAGE_PIXELS = None
from bake.shared import beside, dry_ground, reads  # noqa: E402
if __name__ == "__main__":
    reads.start_process()
from bake.land import aloft_deck, house_solve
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
from bake.land import arda_rivers
from bake.land import arda_cache
from bake.inputs import miniature_levels
from bake.room_rules import aloft_tree
from bake.shared import land_codecs  # noqa: E402
from bake.land import water_falls
from bake.sockets import gem_fronts
from bake.shared import manifest, tile_keep  # noqa: E402
from bake import bake_inputs  # noqa: E402
from bake.inputs.rect_points import rect_of  # noqa: E402
from bake.inputs.spaces import (FOUND_PATH, land_cells, apply_positions, apply_rects, mmapper_cells, bake_paths, client_spaces, found_bake, placed_cell,  # noqa: E402,F401
                         spaces_of, drawn_floors, off_land, land_kept, story_rows, vacated_cells, lay_vacated, land_spaces)
from bake.shared import game_rows, godot_variant, stage_clocks, step_pieces  # noqa: E402
from bake.shared.common import flow_order  # noqa: E402,F401
from bake.shared.ctx import configured_workers  # noqa: E402
from bake.shared.grid import chamfer, gauss_blur, smooth_step, window_extreme  # noqa: E402,F401
from bake.land.room_heights import (COMPASS_STEP, DIRECTION, DOWN_WORDS, RIVER_TOLERANCE, SEAT_LIMIT, rising_flows,  # noqa: E402,F401
                               SEEN, UP_WORDS, channel_flows, corridor_cells, exit_edges, flat_clusters,
                               main_body, profile, river_fall, river_joins, river_profile, river_spread,
                               river_stretches, room_heights, slope_cues)
from bake.land.knowledge import (LAYER_DEFAULTS, RANGE_NOT_A_TOP, SOURCE_RANK, area_facts,  # noqa: E402,F401
                            layer_settings, load_layer, load_relief, sign_of)
from bake.land.relief_land import exit_verdict, raise_summits, relief_land, relief_land_kept  # noqa: E402,F401
from bake.land.readings import (READINGS_DEFAULTS, READING_MODE_RANK, load_reading_facts, order_states,  # noqa: E402,F401
                           reading_pass, readings_settings)
from bake.land.area_solve import (area_land, changed_by_area, collar_texels, drop_land, raise_land,  # noqa: E402,F401
                             solve_area, tie_rooms)
from bake.land.fine import (FineLand, attach_deck_fronts, attach_house_floors, attach_natural, fine_field,  # noqa: E402,F401
                       land_with_detail, natural_places, realised_over_cellars, side_kinds, stamped_rooms, under_water_of, width_of_b)
from bake.paint import paint_stage
from bake.land import landform_field  # noqa: E402,F401
from bake.surface.surface_io import surface_entrances, surface_inputs, surface_stage, write_paint, write_surface  # noqa: E402,F401
from bake.land.fine_stage import fine_stage  # noqa: E402,F401
from bake.land.read_stage import read_stage, settle_of
from bake.land.fit_stage import fit_stage
from bake.land import heights_pieces
from bake.land.room_land import room_land
from bake.shared.world_io import as_folder, derived_coarse  # noqa: E402,F401
from bake.planes import mouth_land, mouth_patch
from bake import cave_shell
from bake.side_pieces import side_compose
from bake.side_pieces import side_land
from bake.side_pieces import side_pieces
from bake.coarse_plan import coarse_bodies
from bake.edges import edge_pieces
from bake.land import horns
from bake.land import side_ground
from bake.side_plan import side_hand
from bake.inputs import hand_layers, hand_receipts
from bake.shared import hand_layer_files
from bake.shared import snapshots, solver  # noqa: E402
from bake.side_plan.open_sides import hand_open_sides  # noqa: E402
from bake.land.settle import (AFLOAT_DECK, ARCH_LEAST, BANK_SHARE, BRIDGE_CLEARANCE, BUILT_OR_DUG,  # noqa: E402,F401
                         DIP_REACH, HORIZONTAL, OFFSETS, RIVER_DIP, Settling, VERTICAL, WATER_TERRAINS, deck_bank,
                         held_bank, land_means, rect_agreement, settle_bridges, settle_surface, settling_of)
from bake.land.hand import carve_rivers, course_texels, flows_let_down, hand_floors, hold_summits, keep_statements, level_hand_rivers, read_at_statements, relist_rising, rivers_rising, stamp_hand_summits, water_floors
from bake.inputs.hand_readers import read_hand_rivers, read_hand_summits, read_land_extras
from bake.land.story import DIP_LIMIT, DIP_TARGET, DIP_TERRAIN, DIP_WORDS, SET_IN_SIDES, STEP_DRIFT, STEP_ROUNDS, STORY_CAP, STORY_INDOOR, STORY_NEAR, STORY_SLACK, STORY_STEPS, STORY_STOREY, STORY_UPDOWN_GIVE, STORY_UPDOWN_LEAST, STORY_WEIGHT, STORY_WORDS, WALK_FLOOR_RULES, ground_at, overlay_ids, read_elevation_entries, story_begin, story_clues, story_cycles, story_dips, story_document, story_enforce, story_finish, story_floors, story_hand, story_links, story_reaches, story_set_in, story_solve, story_step, story_step_of, unstacked_pairs
from bake.shared.story_levels import STORY_LEVEL_TOLERANCE, STORY_STEP_DEFAULT, STORY_TOLERANCE


@dataclasses.dataclass
class BakeContext:
    """What the bake's stages hand each other, in the order main() runs them (STAGES): read, fit, heights, fine_field, write, planes. Each
    stage reads the fields the stages before it set and sets its own; a stage returns None to go on, or the exit code that stops the bake there."""
    args: argparse.Namespace
    planes_dump: Optional[str] = None
    started: float = dataclasses.field(default_factory=time.time)
    stage_marks: list = dataclasses.field(default_factory=lambda: [("start", stage_clocks.note_mark("start") or time.monotonic())])
    recipe: Any = None
    dem_path: Any = None
    gis_root: Any = None
    rooms: Any = None
    spaces: Any = None
    spaces_source: Any = None
    paths: Any = None
    moved: Any = None
    shaped: Any = None
    arda: Any = None
    fit_report: Any = None
    box: Any = None
    grid: Any = None
    heights: Any = None
    curve: Any = None
    left_out: Any = None
    in_spaces: Any = None
    all_spaces: Any = None
    story: Any = None
    height: Any = None
    height_report: Any = None
    solve: Any = None
    texels: Any = None
    width: Any = None
    rows: Any = None
    surface: Any = None
    rooms_height: Any = None
    far_rivers: Any = None
    classes: Any = None
    per_room: Any = None
    hand_courses: Any = None
    hand_summits: Any = None
    fine: Any = None
    fine_rooms: Any = None
    fine_overlaps: Any = None
    fine_report: Any = None
    fine_extra: Any = None
    finished: Any = None
    side_ground: Any = None
    coarse_marks: Any = None
    ground_changed: int = 0

    def mark(self, name):
        """A stage's end, for the clock the write stage logs."""
        self.stage_marks.append((name, time.monotonic())); stage_clocks.note_mark(name)  # noqa: E702


def main(argv=None):
    """The bake's command line. Its scratch (the planes stage's surface inputs) lives under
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
    parser.add_argument("--out", default=os.path.join(PROJECT, "data", "world"))
    parser.add_argument("--surface", choices=("off", "quick", "release"), default="release",
                        help="the land between the rooms (tools/surface_bake.py, docs/current/bake-pipeline.md, 'The surface'): release (default, the shipped data: the spline in tension per tile), quick (the same constraints, stamped and a few membrane sweeps: for editing), or off (the old flat blocks and bands)")
    parser.add_argument("--planes-faces", choices=("off", "misty", "all"), default="off",
                        help="after the world is written, solve the land again with planes and faces (tools/planes_faces_stage.py; "
                             "TERRAIN-METHOD-2026-10-19 M2-M5): 'misty' the Misty block the user looked at, 'all' every room's tile")
    parser.add_argument("--surface-dump", default=None, metavar="FILE", help="also write the surface's inputs here (a pickle) so that `python3 tools/surface_bake.py --inputs FILE` can run again without the bake")
    parser.add_argument("--surface-cache", default=None, metavar="DIR", help="quick surface: a folder of solved tiles; with it only the tiles whose constraints changed are solved again (the rest are read from the last bake)")
    tile_keep.add_arguments(parser)
    parser.add_argument("--surface-workers", type=int, default=None, metavar="N", help="processes for the surface's tiles (default: BAKE_WORKERS in machine.conf, else all cores)")
    parser.add_argument("--snapshots", action="store_true",
                        help="dev fix-loop tool (not used by any release tier): keep each stage's snapshot in <storage>/bake-runs/<when>-<label> (bake/shared/snapshots.py; MUME_BAKE_RUNS moves it)")
    parser.add_argument("--snapshot-label", default="bake", metavar="LABEL", help="dev fix-loop tool: the run folder's label (default bake)")
    parser.add_argument("--from-stage", default=None, choices=snapshots.ORDER[1:], metavar="NAME",
                        help="dev fix-loop tool (not used by any release tier): run from stage NAME on the snapshot of the stage before it (--snapshot-run)")
    parser.add_argument("--snapshot-run", default=None, metavar="DIR", help="dev fix-loop tool (not used by any release tier): the run folder --from-stage reads")
    return parser


def bake(argv, made):
    parser = argument_parser()
    args = parser.parse_args(argv)
    keys.require_map_lineage(args.map)
    if args.from_stage:
        return bake_from(args, argv, made)
    log(stage_clocks.begun("of step 5's start"))
    clock = stage_clocks.Laps()
    settle = settle_of(args.map)
    clock.lap("settle_of")
    hold_people(args)
    clock.lap("people")
    log(clock.line("before the stages"))
    planes_dump = None
    if args.planes_faces != "off" or args.surface != "off":
        if not args.surface_dump:
            made.append(store_paths.scratch_dir("planes-faces-"))
            args.surface_dump = os.path.join(made[-1], "surface_inputs.pkl")
        planes_dump = args.surface_dump
    ctx = BakeContext(args, planes_dump)
    ctx.settle = settle
    run = snapshots.Run.new(sys.argv[1:] if argv is None else argv, args.snapshot_label,
                            inputs=bake_inputs.input_sums(manifest_arguments(args))) if args.snapshots else None
    return run_stages(ctx, STAGES, run)


def hold_people(args):
    """The people of every room (O1, place.people): the release's people step put them in the piece store before any Godot step
    (bake/people/transform_people.py, from stage 0-2 inputs). Read here before any stage runs, a bake from a stage's snapshot too: no people
    pieces stop the bake (no stage reads "no people"; whether they are current is bake/needs.py's answer). The land's fronts read the same pieces."""
    from bake.people import people_pieces
    try:
        people = people_pieces.stored_ids(store_paths.bake_store())
    except people_pieces.NoPeople as error:
        sys.exit("world bake: %s" % error)
    log("  people: %d rooms, the people step's pieces" % len(people))


def write_twins(out):
    """The binary twins of OUT's JSON files the game reads (bake/shared/godot_variant.py TWINNED, FEAT.519): here every such file is final."""
    written = game_rows.write_all(out)
    log("  twins: %d binary twins of the game's JSON files (bake/shared/godot_variant.py)" % len(written))


def edges_table_of(ctx):
    if getattr(ctx, "_edges_table", None) is None:
        ctx._edges_table = edge_pieces.load_table()
    return ctx._edges_table


def edges_houses_of(ctx):
    return getattr(ctx, "_edges_table", None) or {"houses": edge_pieces.load_houses()}


def manifest_arguments(args):
    """The arguments naming an input (bake_inputs.ARGUMENT_INPUTS) as this run resolved them, read_stage's default (Arda) filled."""
    named = {name: getattr(args, name, None) for name in bake_inputs.ARGUMENT_INPUTS}
    return dict(named, arda=named.get("arda") or store_paths.arda())


def run_stages(ctx, stages, run):
    """The stages in order; with a snapshot run, each stage's snapshot after it (bake/shared/snapshots.py). Then release step 5 (--tile-pieces)
    hands the later steps their pieces (hand_over()); every other bake writes its twins and its manifest."""
    if run is not None:
        log(f"  snapshot run: {run.path}")
    snapshots.ACTIVE, ctx.beside = run, beside.Beside(log)
    try:
        for stage in stages:
            began = time.monotonic()
            code = stage(ctx)
            if code is not None:
                if code == 0:
                    ctx.beside.settle()
                else:
                    ctx.beside.keep()
                return code
            name = snapshots.stage_name(stage)
            if run is not None:
                ctx.beside.settle()
                summary = run.stage(ctx, name, time.monotonic() - began)
                log("  snapshot %s (%.0fs)" % (name, summary["snapshot_seconds"]))
        ctx.beside.settle()
    except (Exception, SystemExit):
        ctx.beside.keep()
        raise
    finally:
        snapshots.ACTIVE = None
        ctx.beside.stop()
    if (write_stage in stages or planes_stage in stages) and os.path.isdir(ctx.args.out):
        if ctx.args.tile_pieces:
            return hand_over(ctx)
        write_twins(ctx.args.out)
        record = bake_inputs.write(ctx.args.out, manifest_arguments(ctx.args), say=log)
        log("  manifest: %d inputs, %d outputs, key %s (bake/shared/manifest.py)" % (len(record["inputs"]), len(record["outputs"]), record["key"][:12]))
    return 0


def bake_from(args, argv, made):
    """--from-stage NAME: the snapshot of the stage before NAME, then NAME and the stages after it."""
    names = [snapshots.stage_name(stage) for stage in STAGES]
    before = names[names.index(args.from_stage) - 1]
    asked = snapshots.same_flags(sys.argv[1:] if argv is None else argv)
    now_inputs = bake_inputs.input_sums(manifest_arguments(args)) if args.snapshots else None
    parent = snapshots.find(before, args.snapshot_run)
    if parent is None:
        sys.exit("no snapshot of stage %s%s (bake once with --snapshots)" % (before, " in " + args.snapshot_run if args.snapshot_run else ""))
    folder = parent.folder(before)
    log("from stage %s: the snapshot of %s in %s" % (args.from_stage, before, parent.path))
    said = snapshots.same_flags(parent.record["argv"])
    if said != asked:
        log("  warning: the snapshot was made with %s" % " ".join(said))
    ctx = snapshots.load_ctx(BakeContext, args, folder)
    rest_stages = names[names.index(args.from_stage):]
    ctx.settle = settle_of(args.map) if "write" in rest_stages else None
    if "write" in rest_stages and "heights" not in rest_stages:
        with heights_store() as tx:
            heights_pieces.write_objects(tx, args.out)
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
        os.makedirs(args.out, exist_ok=True)
        shutil.copytree(os.path.join(folder, "world"), args.out, symlinks=True, dirs_exist_ok=True)
    run = snapshots.Run.new(sys.argv[1:] if argv is None else argv, args.snapshot_label, parent, before, inputs=now_inputs) if args.snapshots else None
    return run_stages(ctx, STAGES[names.index(args.from_stage):], run)


@contextlib.contextmanager
def heights_store():
    from bake.shared.store import Store
    store = Store(store_paths.bake_store(), create=False)
    try:
        yield store.reader()
    finally:
        store.close()


def heights_stage(ctx):
    """The heights of the rooms and the coarse land as step 5h left them (bake/land/heights_pieces.py), laid on this run's rooms and spaces: the
    rooms a house holds on the land lie where the solve had them (house_solve.laid())."""
    clock, rooms, box, heights = stage_clocks.Laps(), ctx.rooms, ctx.recipe["box"], ctx.recipe["heights"]
    texels = heights["texels_per_room"]
    with heights_store() as tx:
        heights_pieces.write_objects(tx, ctx.args.out)
        held = heights_pieces.take(tx, rooms, box, texels)
    clock.lap("pieces read")
    in_spaces = set().union(*(space["rooms"] for space in ctx.spaces.values()))
    spaces, left_out = house_solve.laid(held.house_rooms, ctx.spaces, in_spaces | held.absent, rooms=rooms, ids=overlay_ids(rooms, ctx.args.map))
    if held.coast_carved is not None:
        ctx.fit_report.setdefault("coast", {})["carved"] = held.coast_carved
    clock.lap("rooms laid")
    log(clock.line("heights of step 5h"))
    (ctx.all_spaces, ctx.spaces, ctx.in_spaces, ctx.left_out, ctx.heights, ctx.curve, ctx.texels, ctx.width, ctx.rows, ctx.per_room, ctx.story,
     ctx.height, ctx.height_report, ctx.solve, ctx.surface, ctx.rooms_height, ctx.classes, ctx.far_rivers, ctx.hand_courses, ctx.hand_summits) = (
        ctx.spaces, spaces, in_spaces, left_out, heights, heights["height_curve"], texels, (box["east"] - box["west"] + 1) * texels,
        (box["north"] - box["south"] + 1) * texels, box["ground_texels_per_room"], held.story, held.height, held.report, held.solve, held.surface,
        held.rooms_height, held.classes, held.far_rivers, held.hand_courses, read_hand_summits())
    ctx.mark("heights")


def coarse_beside(ctx, floors):
    """The coarse bodies' pass, beside the stamp. It reads the map, the edge table, the overlays, `floors` and the land's forms in the world folder; it
    writes masses.json and the marked edge table there. The stamp reads none of these and no ridge (fine_stage.stamp_view())."""
    args = ctx.args
    ctx.beside.begin("coarse_bodies", lambda: coarse_bodies.coarse_plan(args.map, lambda: edges_table_of(ctx), floors, hand_layer_files.OVERLAYS, args.out, step_pieces.kinds_digest(edge_pieces.KINDS)),
                    store=store_paths.bake_store())


def coarse_ridges(ctx, land_extras):
    ridges, _report = ctx.beside.take("coarse_bodies")
    log("  coarse bodies: %d land records" % len(ridges))
    return dict(land_extras, ridges=list(land_extras["ridges"]) + ridges)


def fine_field_stage(ctx):
    """The fine grid (fine_stage()) and the story checked on it."""
    (args, started, rooms, spaces, spaces_source, box, heights, in_spaces, story, height, height_report, solve, texels,
     width, rows, surface, rooms_height, hand_courses, hand_summits, mark, settle, statements) = (
        ctx.args, ctx.started, ctx.rooms, ctx.spaces, ctx.spaces_source, ctx.box, ctx.heights, ctx.in_spaces - ctx.solve["house_rooms"], ctx.story,
        ctx.height, ctx.height_report, ctx.solve, ctx.texels, ctx.width, ctx.rows, ctx.surface, ctx.rooms_height,
        ctx.hand_courses, ctx.hand_summits, ctx.mark, ctx.settle, hand_layer_files.path_of("heights"))
    water, clock = ctx.classes[:, :, 2].astype(np.float32) / 255.0, stage_clocks.Laps()
    land_extras = read_land_extras()
    coarse_beside(ctx, {str(i): v for i, v in height.items() if isinstance(v, (int, float))})
    clock.lap("land_extras, coarse_bodies begun")
    open_sides, sea_rooms = hand_open_sides(args.map)
    sea_level = float(heights["height_curve"][0][1])
    solved = {"hand": True, "mode": args.surface, "workers": args.surface_workers or configured_workers(), "dump": args.surface_dump, "cache": args.surface_cache, "resume": tile_keep.resume_of(args), "floors_only": False, "land_extras": land_extras, "tile_keep": tile_keep.tile_keep_of(args),
              "edges": edges_houses_of(ctx), "summits": hand_summits, "rivers": hand_courses, "open_sides": open_sides, "sea_rooms": sea_rooms, "sea_level": sea_level, "sea_cliffs": sorted([r, sd] for r, sd in side_hand.sea_cliffs(args.map)),
              "statements": statements, "house_rooms": sorted(solve["house_rooms"]), "bed_floors": {b: row["floor"] for b, row in solve["beds"].items()},
              **landform_field.canyon_inputs(landform_field.load(args.out)), "statement_edges": story["statement_edges"], "unions": story["unions"],
              "steps": [(u, l, e["need"]) for (u, l), e in story["needs"].items()], "silent": sorted(solve.get("silent") or ()),
              "entrances": surface_entrances(spaces), "land_cells": land_cells(spaces), "room_cells": arda_cache.room_cells(rooms),
              "falls": water_falls.bake_water_falls(rooms, overlay_ids(rooms, args.map)),
              "land_rooms": land_kept(spaces_source), "aloft": sorted(aloft_tree.found_aloft()),
              "miniatures": surface_resume.miniatures_of(spaces), "levels": {"rooms": spaces_source.get("levels") or {}, "spaces": spaces_source.get("space_levels") or {}}}
    detail = float(heights.get("detail", 1.0))
    fine, fine_rooms, fine_overlaps, fine_report, fine_extra, for_surface = fine_stage(
        rooms, height, rooms_height, surface, water, in_spaces, spaces_source.get("realised", {}), box, texels, width, rows, detail, settle, solve["flows"], solved, beside=ctx.beside)
    clock.lap("fine_stage (stamp)")
    solved["land_extras"] = coarse_ridges(ctx, land_extras)
    clock.lap("coarse_bodies waited for")
    if for_surface is not None:
        fine_extra["surface"] = surface_stage(solved, rooms, for_surface["specs"], fine_rooms, fine_extra["fixed"], for_surface["deathtraps"], spaces_source.get("realised", {}),
                                              in_spaces, for_surface["coarse"], water, box, texels, fine, detail, beside=ctx.beside)
        fine = fine_extra["surface"]["fine"]
    fine_report["aloft_decks_raised"] = aloft_deck.settle(fine_extra["fixed"], rooms, fine_rooms, fine, box)
    log("  the fine grid: %d rooms stamped, %d overlaps (%.0fs)" % (fine_report["rooms"], len(fine_overlaps), time.time() - started)); clock.lap("surface")  # noqa: E702
    mark("fine_field")
    finished = story_finish(story, rooms, fine, fine_rooms, box, fine_extra["fixed"], fine_extra.get("reach_levels"))
    if os.path.exists(os.path.join(args.out, "edges.json.gz")):
        realised, levels = spaces_source.get("realised") or {}, spaces_source.get("levels") or {}
        off_storey = miniature_levels.off_storey_rows(realised, levels, lambda east, north: ground_at(fine, box, east, north), fine_rooms, under_water_of(rooms, in_spaces, realised))
        side_rows = house_solve.without(story_rows(fine_rooms, story, finished, off_storey, land_kept(spaces_source)), solve["house_rooms"])
        hill, dry = landform_field.hill_and_dry(args.out)
        ctx.side_ground = side_ground.ground_of(drawn_floors(side_rows, spaces_source.get("levels"), fine_extra["fixed"]), {k: v["landform"] for k, v in solve["landform"].items()},
                                                hill, off_land(side_rows, spaces_source.get("levels")), dry)
        stage_clocks.timed(log, "fine_field_stage", "side ground put" if args.tile_pieces else "side plan", ask_land_sides if args.tile_pieces else plan_baseline_sides, ctx)
    height_report["story"]["checked"] = finished["summary"]
    log("  the story: %s" % json.dumps(finished["summary"]))
    clock.lap("story_finish, side ground"); log(clock.line("fine_field_stage parts")); mark("story")  # noqa: E702
    (ctx.fine, ctx.fine_rooms, ctx.fine_overlaps, ctx.fine_report, ctx.fine_extra, ctx.finished) = (
        fine, fine_rooms, fine_overlaps, fine_report, fine_extra, finished)


def coarse_extrema(flat):
    low, high = flat.min(), flat.max()
    if not (np.isfinite(low) and np.isfinite(high)):
        raise ValueError("height.bin contains non-finite coarse heights")
    if low == 0:
        low = flat[flat.argmin()]
    if high == 0:
        reverse = flat[::-1]
        high = reverse[reverse.argmax()]
    return float(low), float(high)


def write_stage(ctx):
    """The world's files: height_fine.bin, height.bin, the surface, heights.json, classes.bin and world.json."""
    (args, started, stage_marks, recipe, rooms, spaces_source, fit_report, box, curve, left_out, in_spaces, story,
     height_report, solve, texels, width, rows, classes, per_room, fine,
     fine_rooms, fine_overlaps, fine_report, fine_extra, finished, mark) = (
        ctx.args, ctx.started, ctx.stage_marks, ctx.recipe, ctx.rooms, ctx.spaces_source, ctx.fit_report, ctx.box, ctx.curve,
        ctx.left_out, ctx.in_spaces, ctx.story, ctx.height_report, ctx.solve, ctx.texels,
        ctx.width, ctx.rows, ctx.classes, ctx.per_room, ctx.fine, ctx.fine_rooms,
        ctx.fine_overlaps, ctx.fine_report, ctx.fine_extra, ctx.finished, ctx.mark)
    os.makedirs(args.out, exist_ok=True)
    door_list = gem_fronts.marked(fine_extra.get("doors") or [], args.map)
    held_tops = hold_summits(fine, box, read_hand_summits(), FINE)
    log("  hand summits: %d points of their tops held at their heights; hand horns laid (the planes' join lays them again and holds them): %s" % (held_tops, horns.lay_flat(fine, *fine.shape, box, FINE, horns.read_hand_horns(), fine_rooms, horns.rooms_of(rooms, left_out), horns.places_of(rooms, left_out))))
    edge_file = os.path.join(args.out, "edges.json.gz")
    door_report = doors_hold(fine, box, mouth_land.shown_doors(door_list, as_folder(args.out).parsed("edges.json.gz").get("edges", []))
                             if os.path.exists(edge_file) else door_list, fine_rooms)
    log("  doors: %d portal doors, %d thresholds let down to their floors (%d points, the most %.2f)" % (
        door_report["doors"], door_report["held"], door_report["points_moved"], door_report["most"]))
    codec, fine_sha, fine_size = write_fine(os.path.join(args.out, "height_fine.bin"), fine, 3 if args.planes_faces != "off" else 19)
    derived = derived_coarse(fine, texels)
    coarse = derived.reshape(-1).astype(np.float32)
    low, high = coarse_extrema(coarse)
    surface = coarse.tolist()
    del coarse
    _, land_at = room_land(surface, box, texels, width)
    reach_level = {}
    shipped_water = (fine_extra.get("surface") or {}).get("water")
    if shipped_water:
        levels = {r["id"]: r["level"] for r in shipped_water["document"]["reaches"]}
        reach_level = {i: levels[k] for i, k in shipped_water["document"]["rooms"].items()}

    def running(i):
        return reach_level[i] if i in reach_level else land_at(rooms[i])
    final_rising = rising_flows(solve["flows"], rooms, running)
    height_report["rivers"]["on_the_land"]["rising_on_the_derived_land"] = {"count": len(final_rising), "most": max([r["by"] for r in final_rising] or [0.0]),
                                                                             "note": "height.bin is the mean of the points of a cell, bands included; the water runs on the floors (heights.json), which do not rise",
                                                                             "exits": final_rising[:40]}
    log("  the rivers on the derived land: %d of %d channel pairs rise by more than %.2f (the most %.2f)" % (
        len(final_rising), len(solve["flows"]), RIVER_TOLERANCE, max([r["by"] for r in final_rising] or [0.0])))
    write_deflated(os.path.join(args.out, "height.bin"), derived.astype("<f2").tobytes())
    surface_entry = write_surface(args.out, fine_extra.get("surface"), box, texels) if fine_extra.get("surface") else None
    from bake.room_rules import settle_input
    restoried = set(story["storeys"]) | {d["room"] for d in story["dropped"]} | {e["room"] for e in story["squeezed"]}
    agreed = rect_agreement(rooms, in_spaces, spaces_source.get("realised", {}), settle_input.layout_rects(args.map), restoried)
    log("  the land's rects are 3l's: %d compared, %d laid by 3l and not stamped" % (agreed["compared"], agreed["layout_only"]))
    fine_values = (float(fine.min()), float(fine.max()))
    land_of = land_kept(spaces_source)
    with open(os.path.join(args.out, "heights.json"), "w") as handle:
        document = {"schema": 1, "tool": "tools/world_bake.py",
                   "what": "SPEC docs/tasks/archive/height-field/SPEC.md sections 3 and 4: per stamped room of the world frame on storey 0, "
                           "its floor, its four sides' kinds in the order n, e, s, w (F flat, S slope, T steep, C cliff), the points of "
                           "its flat core [i0, i1, j0, j1] (half open, of height_fine.bin) and the band widths [n, e, s, w]; "
                           "overlaps: [smaller, larger] rects that share points, the smaller wins; fixed: the floors of rooms the grid does not "
                           "hold (a bridge's deck, settle_surface(); a room up a tree's, kind `aloft`), {room: {floor, kind, rect (kind `aloft`: the deck's cells [west, south, width, height]), water (a deck that is its river's own cell: "
                           "the water under it)}}; a room of water's floor is its reach's level (water.json), written by water_verdict.levels(); deck_ends: {pairs: [[deck, bank]] settle.deck_banks()'s, unmet: [{deck, bank, gap, why}] the banks settle.bank_steps() listed, sides: [[bank, other]] settle.moved_bank_sides()'s}; a row with `bed` (a negative id, no room of the map) is an AWAY gem's bed as the solve placed it (bake/sockets/gem_nodes.py).",
                   "fixed": dict(sorted(fine_extra["fixed"].items(), key=lambda kv: int(kv[0]))),
                   "hand_floors": fine_extra.get("hand_floors") or [],
                   "deck_ends": fine_extra.get("deck_ends") or {"pairs": [], "unmet": [], "sides": []},
                   dry_ground.RECORD: dry_ground.record_of(rooms),
                   "vacated": [list(c) for c in sorted(vacated_cells(rooms, ctx.spaces, spaces_source.get("realised", {})))],
                   **house_solve.record(solve["house_rooms"], rooms, ctx.all_spaces, spaces_source.get("realised", {})), "report": fine_report, "overlaps": fine_overlaps,
                   "rooms": {**{k: dict({"floor": v["floor"], "sides": v["sides"], "core": v["core"], "inset": v["inset"]}, **({"land": True} if k in land_of else {}), **solve["landform"].get(k, {}))
                                for k, v in sorted(fine_rooms.items(), key=lambda kv: int(kv[0]))}, **solve["beds"]}}
        story_document(document, story, finished)
        document["rooms"].update(miniature_levels.off_storey_rows(spaces_source.get("realised") or {}, spaces_source.get("levels") or {}, lambda east, north: ground_at(fine, box, east, north), fine_rooms, under_water_of(rooms, in_spaces, spaces_source.get("realised") or {})))
        json.dump(document, handle, separators=(",", ":"))
        handle.write("\n")
    mark("write_fine")
    if not args.tile_pieces:
        hand_receipts.write(args.out, finished["receipts"])
    with open(os.path.join(args.out, "unstacked_ups.json"), "w") as handle:
        json.dump({"schema": 1, "tool": "tools/world_bake.py",
                   "what": "SPEC section 4: every way up or down between two rooms of the world frame that is not stacked (the two rects share "
                           "no area), nearest first: the room the exit leaves (a), where it leads (b), the exit, the distance of the rects' "
                           "centres in cells, the bearing from the lower room to the upper (8-way) and whether the rects touch. Input of the "
                           "separate up/down placement task; this work moves no rooms.",
                   "pairs": finished["unstacked"]}, handle, separators=(",", ":"))
        handle.write("\n")
    write_deflated(os.path.join(args.out, "classes.bin"), classes.tobytes())
    write_deflated(os.path.join(args.out, arda_rivers.FAR_FILE), ctx.far_rivers.tobytes())
    mark("write")
    log(stage_clocks.stages_line(stage_marks))
    world = {
        "schema": 1,
        "tool": "tools/world_bake.py",
        "recipe": "data/world/bake.json",
        "map": {"file": map_seed.file_name(args.map), "rooms": len(rooms), "sha1": sha1_of(args.map), "sha256": sha256_of(args.map),
                "bytes": map_seed.file_size(args.map)},
        "found": spaces_source.get("found"),
        "spaces_from": spaces_source.get("from", ""),
        "sources": {key: {k: v for k, v in value.items() if k != "path"} for key, value in recipe["sources"].items() if isinstance(value, dict)},
        "box": {k: box[k] for k in ("west", "east", "south", "north")},
        "height": {"file": "height.bin", "width": width, "height": rows, "format": "float16 little-endian, deflated",
                   "row_order": "north to south", "texels_per_room": texels, "units": "world units above the sea",
                   "min": round(low, 2), "max": round(high, 2), "curve": curve,
                   "detail_baked": True},
        "height_fine": {"file": "height_fine.bin", "width": fine.shape[1], "height": fine.shape[0], "points_per_cell": FINE,
                        "format": "float16 little-endian", "codec": codec, "row_order": "north to south",
                        "units": "world units above the sea", "min": round(fine_values[0], 3), "max": round(fine_values[1], 3),
                        "sha256": fine_sha, "bytes": fine_size},
        "doors": {"what": "the portals' doors (bake/edges/door_sites.py doors_of()): each threshold lies at its room's floor (doors.hold()), which "
                          "bake/tools/verify.py reads back (doors.faults())", "list": door_list, "held": door_report},
        "surface": surface_entry,
        "ground": {"file": heights_pieces.GROUND_FILE, "width": width, "height": rows,
                   "row_order": "north to south", "texels_per_room": per_room, **land_codecs.ground_spec()},
        "classes": {"file": "classes.bin", "width": classes.shape[1], "height": classes.shape[0],
                    "row_order": "north to south", "texels_per_room": per_room, **land_codecs.classes_spec()},
        "fit": fit_report,
        "heights": height_report,
        "anchors": [{"room": ids[0], "name": rooms[ids[0]]["name"], "x": rooms[ids[0]]["x"], "y": rooms[ids[0]]["y"]}
                    for ids in (mume_rooms(rooms, entry["mume"]) for entry in recipe["named"]) if ids],
    }
    with open(os.path.join(args.out, "world.json"), "w") as handle:
        json.dump(world, handle, indent="\t", ensure_ascii=False)
        handle.write("\n")
    log("wrote %s: height %dx%d, classes %dx%d, heights %.1f..%.1f units (%.0fs)" % (
        args.out, width, rows, classes.shape[1], classes.shape[0], low, high, time.time() - started))


def ask_land_sides(ctx):
    """Release step 5's side plan: the ground and the coarse marks put for it and for step 7's, then the question what the land takes of the plan
    (bake/side_pieces/land_sides.py), whose code is not the land's own (step_record.asked()). No kind it reads is written after it. It reads the store
    and committed files alone and writes only its answer, which the join reads: it runs beside the write stage, the sites and the room floors, and
    planes_stage() waits for it before its process, whose kept passes are keyed by what stands in the folder. The kept surface is written after the put: the store takes one
    writer at a time, and the question waits for the put."""
    from bake.shared import step_record, world_io
    from bake.shared.store import Store
    ctx.coarse_marks = coarse_bodies.marks_of(world_io.edge_table(os.path.join(ctx.args.out, world_io.EDGES))["edges"])
    store = Store(store_paths.bake_store())
    try:
        ctx.ground_changed = side_ground.put(store, ctx.side_ground, ctx.coarse_marks)["changed"]
    finally:
        store.close()
    ctx.beside.let_go("land_keep.surface")
    sys.stdout.flush()
    sys.stderr.flush()
    ctx.beside.start("land_sides", lambda **more: subprocess.Popen(
        step_record.asked("bake.side_pieces.land_sides", os.path.join(ctx.args.out, side_land.TAKEN), ctx.args.map), cwd=PROJECT, **more))


def plan_baseline_sides(ctx):
    """A baseline's side plan: sides.json whole, for its own sides after the planes, and what the land takes of it."""
    args, path = ctx.args, os.path.join(ctx.args.out, "sides.json")
    table = side_compose.pw.read_edges(os.path.join(args.out, "edges.json.gz"))
    log("  side compose: %s" % side_compose.write_plan(args.map, table, ctx.side_ground, hand_layer_files.OVERLAYS, args.out).splitlines()[2])
    with open(path, encoding="utf-8") as handle:
        side_land.write_taken(os.path.join(args.out, side_land.TAKEN), json.load(handle)["sides"])


def planes_stage(ctx):
    """The sites (bake/planes/sites.py) and the planes-and-faces stage on the world written (--planes-faces)."""
    args, planes_dump, rooms, spaces, solve = ctx.args, ctx.planes_dump, ctx.rooms, ctx.spaces, ctx.solve
    from bake import play_zones
    from bake.planes import sites as site_step
    from bake.cave_shell import rooms as shell_rooms
    from bake.rooms import room_floors
    planes_clock = stage_clocks.Parts()
    with planes_clock.part("edge table"):
        edges_data = edges_table_of(ctx)
    with planes_clock.part("sites"):
        site_step.write(args.map, edges_data, args.out, log)
    if not args.tile_pieces:
        play_zones.write(args.out, log, map_path=args.map)
    with planes_clock.part("room floors"):
        room_floors.write(args.map, shell_rooms.floor_rooms(edges_data, args.map), args.out, log)
    with planes_clock.part("waiting for what ran beside"):
        ctx.beside.settle()
    if args.planes_faces != "off" and planes_dump:
        from bake.planes import land_features, planes_faces_stage
        from bake.shared import ctx as surface_context
        from bake.surface import constraint_pieces
        footprints = {(int(c[0]), int(c[1])) for space_id, space in spaces.items() if space_id not in land_spaces(ctx.spaces_source)
                      for c in (space.get("footprint") or [])}
        constraints = surface_context.fork_context()
        paired = land_features.paired_rooms(constraints) if hasattr(constraints, "plate_by_id") else None
        handed = constraint_pieces.handed(constraints)
        with planes_clock.part("planes_faces_stage"):
            if os.environ.get("MUME_PLANES_IN_PROCESS") == "1":
                report = planes_faces_stage.run(args.out, planes_dump, args.map, planes_faces_stage.MISTY_BLOCK if args.planes_faces == "misty" else None,
                                                say=log, readings="store", keep=tile_keep.planes_keep_of(args), footprints=footprints, paired=paired, constraints=handed)
            else:
                report = planes_faces_stage.in_a_process(args, planes_dump, footprints, paired, handed)
        from bake.planes.planes_guard import failures
        message = failures(report)
        if message:
            log(message)
            sys.exit(message)
        with planes_clock.part("rivers listed again"):
            rising = relist_rising(args.out, solve["flows"], rooms)
        log("  the rivers after the planes and faces: %d of %d channel pairs rise by more than %.2f (the most %.2f)" % (
            len(rising), len(solve["flows"]), RIVER_TOLERANCE, max([r["by"] for r in rising] or [0.0])))
    with contextlib.suppress(FileNotFoundError):
        os.remove(os.path.join(args.out, side_land.TAKEN))
    if args.tile_pieces:
        log(planes_clock.line("of the planes stage's parts"))
        return
    paint = (lambda: paint_after_planes(args, planes_dump)) if planes_dump and os.path.exists(planes_dump) and ctx.fine_extra.get("surface") else None
    from bake.surface import cover_stage
    book = (ctx.finished or {}).get("receipts")
    store, scratch = ways_store(ctx)

    def sides():
        side_pieces.after_planes(args.map, args.out, hand_layer_files.OVERLAYS, log, book, store)
        cave_shell.in_bake(args.out, args.map, log)
    try:
        stage_clocks.after_planes(planes_clock, paint, lambda: cover_stage.run(args.out, args.map, say=log), sides)
    finally:
        shutil.rmtree(scratch, ignore_errors=True)
    if book is not None:
        hand_receipts.write(args.out, book)
    log(planes_clock.line("of the planes stage's parts"))


def hand_over(ctx):
    """Release step 5's end (--tile-pieces): the pieces later steps read of the land, each put once under one name (its rasters and tables for the
    ways and the layout, the surface's inputs, world.json and surface.json for the paint, the cover and the sides, the story's receipt book;
    ask_land_sides() put the ground and the coarse marks). The files another step writes leave the folder: the edge table the land was laid by
    (step 7's), the corridors (7p's) and world.json with its twin (7c's)."""
    from bake.rooms import room_floors
    from bake.shared import land_surface_pieces, world_io
    from bake.shared.store import Store
    from bake.surface import constraint_pieces
    out, store_file, stage = ctx.args.out, store_paths.bake_store(), "world"
    if not (ctx.planes_dump and os.path.exists(ctx.planes_dump)):
        sys.exit("--tile-pieces: no surface inputs were pickled (%s); release step 7p reads them" % ctx.planes_dump)
    for name in (world_io.EDGES, "corridors.bin"):
        os.remove(os.path.join(out, name))
    clock = stage_clocks.Laps()
    write_twins(out)
    clock.lap("twins")
    count, changed = land_surface_pieces.put_folder(store_file, "land", out)
    log("  land surface pieces: %d files (%d changed) -> store %s" % (count, changed, land_surface_pieces.kind("land")))
    clock.lap("land surface pieces")
    with open(ctx.planes_dump, "rb") as handle:
        inputs = pickle.load(handle)
    clock.lap("surface inputs read")
    files, book = {}, ctx.finished["receipts"]
    for name in (world_io.META, world_io.SURFACE):
        with open(os.path.join(out, name), "rb") as handle:
            files[name] = handle.read()
    store = Store(store_file)
    try:
        moved = constraint_pieces.put_inputs(store, inputs, stage)
        clock.lap("surface inputs put")
        hand_receipts.put_book(store, book, stage)
        world_io.put_files(store, files, stage)
        seats = {}
        if os.path.exists(os.path.join(out, mouth_land.SEATS)):
            with open(os.path.join(out, mouth_land.SEATS), encoding="utf-8") as handle:
                seats = json.load(handle)
        hidden = mouth_patch.put_pieces(store, seats)
        with open(os.path.join(out, room_floors.FILE), encoding="utf-8") as handle:
            named = room_floors.put(store, json.load(handle))
    finally:
        store.close()
    for name in (world_io.META, godot_variant.twin_name(world_io.META)):
        os.remove(os.path.join(out, name))
    clock.lap("receipts, files, room floors put")
    log(clock.line("of the hand-over"))
    log("  handed over: the surface's inputs (%d MB, %s), the receipt book (%d receipts), the side plan's ground (%d rooms, %d coarse marks; %d pieces changed), the floors the rooms' words name (%d pieces changed), %d hidden mouths' land" % (
        moved["bytes"] >> 20, "changed" if moved["changed"] else "the same", len(book), len(ctx.side_ground), len(ctx.coarse_marks), ctx.ground_changed, named["changed"], hidden))
    return 0


def ways_store(ctx):
    from bake.cave_shell import shell_members
    from bake.shared.store import Store
    scratch = store_paths.scratch_dir("ways-store-")
    path = os.path.join(scratch, "pieces.sqlite")
    store = Store(path)
    try:
        shell_members.put_step(store, edges_table_of(ctx), ctx.args.map)
    finally:
        store.close()
    return path, scratch


def paint_after_planes(args, planes_dump):
    """paint.bin and paint_ways.bin on the final plates and corridors.bin on the final land (bake/paint/paint_stage.py, BAKE.3 step 2b), in a fresh
    process as the planes stage runs: the last thing done to the world folder, after the planes stage (or straight after the write stage with
    --planes-faces off). The write stage wrote paint_classes.bin alone."""
    from bake.shared import step_record
    sys.stdout.flush()
    sys.stderr.flush()
    subprocess.run(step_record.command("bake.paint.paint_stage", args.out, "--inputs", planes_dump), check=True, cwd=PROJECT)


STAGES = (read_stage, fit_stage, heights_stage, fine_field_stage, write_stage, planes_stage)


if __name__ == "__main__":
    if os.environ.get("PYTHONHASHSEED") != "0":
        os.environ["PYTHONHASHSEED"] = "0"
        os.execv(sys.executable, [sys.executable] + sys.orig_argv[1:])
    sys.exit(main())
