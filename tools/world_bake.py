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
import dataclasses
import datetime
import json
import math
import os
import shutil
import struct
import sys
import time
from typing import Any, Callable, Optional

# One thread for OpenMP, set before numpy loads it (MAPEDIT.108's planes hang, 2026-10-26): Arch's numpy sorts large arrays with an
# OpenMP team (libgomp). A process that sorted one and then forks hands its children a team whose threads are gone, and a child's own
# large sort (planes_faces.dilate_cells() -> np.isin -> np.unique) waits for them on a futex for ever: the planes stage stuck at
# "10 of 61 tiles", data-dependent. The bake's parallelism is its forked processes, so nothing is lost.
os.environ.setdefault("OMP_NUM_THREADS", "1")

import numpy as np  # noqa: E402
from PIL import Image, ImageDraw, ImageFilter  # noqa: E402

Image.MAX_IMAGE_PIXELS = None
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [p for p in (os.path.dirname(HERE), HERE) if p not in sys.path]  # the project (the package bake), then tools/
from bake import house_solve, paths as store_paths, surface_resume  # noqa: E402
from bake.common import (COMPASS, env, ENCLOSED, ENCLOSED_TERRAIN, OUTDOOR, PROJECT, WATERY, f16_at_least, f16_at_most,  # noqa: E402,F401
                         log, sha1_of, sha256_of, write_deflated)
from bake.fineio import read_fine, write_fine  # noqa: E402,F401
from bake.doors import hold as doors_hold  # noqa: E402
from bake.grid import (BAND_OF_KIND, CLIFF_WORDS, CLIFF_WORDS_FROM, CLIMB_MAX, FINE, FLAT_UNDER, SIDE_DIRS,  # noqa: E402,F401
                       SIDE_LETTERS, STEEP_MIN, STEP_MAX, _axis, cell_texels, cell_texels_of, fine_dims, fine_points,
                       rect_texels, rects_overlap, rects_touch)
from bake.mapxml import default_map, read_map  # noqa: E402,F401
from bake.noise import _lattice, _smoothstep, value_noise  # noqa: E402,F401
from bake.shapefile import layer, read_dbf, read_shp  # noqa: E402,F401
from bake.warp import (Coast, CoastWarp, DEM_EXTENT, DEM_LEFT, DEM_TOP, KERNEL_SCALE, Lines, Points, SEA_STEPS,  # noqa: E402,F401
                       ThinPlate, WarpGrid, crossing, fit_warp, kernel, mume_point, mume_rooms, named_lines, with_stand_cells, with_summit_cells,
                       solve_dense)
from bake.arda import arda_classes, arda_dem, arda_pictures, heights_of, lift_of as lift_of_curve, rasterise, to_mume  # noqa: E402,F401
from bake.land_blend import blend, carve_coast, clear_footprint_classes, wander  # noqa: E402,F401
from bake import arda_cache, arda_rivers, land_codecs, miniature_levels  # noqa: E402
from bake import course_joins, gem_fronts, gem_nodes, land_pieces, manifest, story_cache, tile_keep, valleys, water_falls  # noqa: E402
from bake.rect_points import rect_of  # noqa: E402
from bake.spaces import (FOUND_PATH, land_cells, apply_positions, apply_rects, mmapper_cells, bake_paths, client_spaces, found_bake, placed_cell,  # noqa: E402,F401
                         spaces_of, drawn_floors, off_land, story_rows, vacated_cells, lay_vacated, land_spaces, way_in_of)
from bake.verify import STATEMENT_SHORT, statement_faults, verify_fine  # noqa: E402,F401
from bake import stage_clocks  # noqa: E402
from bake.common import flow_order  # noqa: E402,F401
from bake.ctx import configured_workers  # noqa: E402
from bake.grid import chamfer, gauss_blur, smooth_step, window_extreme  # noqa: E402,F401
from bake.room_heights import (COMPASS_STEP, DIRECTION, DOWN_WORDS, RIVER_TOLERANCE, SEAT_LIMIT,  # noqa: E402,F401
                               SEEN, UP_WORDS, channel_flows, corridor_cells, exit_edges, flat_clusters,
                               main_body, profile, river_fall, river_joins, river_profile, river_spread,
                               river_stretches, room_heights, slope_cues)
from bake.knowledge import (LAYER_DEFAULTS, RANGE_NOT_A_TOP, SOURCE_RANK, area_facts,  # noqa: E402,F401
                            layer_settings, load_layer, load_relief, sign_of)
from bake.relief_land import exit_verdict, raise_summits, relief_land, relief_land_kept  # noqa: E402,F401
from bake.readings import (READINGS_DEFAULTS, READING_MODE_RANK, load_reading_facts, order_states,  # noqa: E402,F401
                           reading_pass, readings_settings)
from bake.area_solve import (area_land, changed_by_area, collar_texels, drop_land, raise_land,  # noqa: E402,F401
                             solve_area, texel_runs, tie_rooms)
from bake.fine import (FineLand, attach_deck_fronts, attach_house_floors, attach_natural, derived_coarse, fine_field,  # noqa: E402,F401
                       land_with_detail, natural_places, realised_over_cellars, side_kinds, stamped_rooms, under_water_of, width_of_b)
from bake import landform_field, paint_stage; import land_compile  # noqa: E401,E402,F401  (paint_after_planes() runs paint_stage; the manifest follows its code)
from bake.surface_io import surface_entrances, surface_inputs, surface_stage, write_paint, write_surface  # noqa: E402,F401
from bake.fine_stage import fine_stage  # noqa: E402,F401
from bake import call_cache, cave_shell, coarse_bodies, hand_layers, hand_receipts, horns, side_hand, side_pieces, snapshots, solver, stale  # noqa: E402
from bake import sea_cliffs, solve_regions  # noqa: E402
from bake.open_sides import hand_open_sides  # noqa: E402
from bake.settle import (AFLOAT_DECK, ARCH_LEAST, BANK_SHARE, BRIDGE_CLEARANCE, BRIDGE_CLEARANCE_MIN, BUILT_OR_DUG,  # noqa: E402,F401
                         DIP_REACH, HORIZONTAL, OFFSETS, RIVER_DIP, Settling, VERTICAL, WATER_TERRAINS, deck_bank,
                         held_bank, land_means, rect_parity, settle_bridges, settle_surface, settling_of)
from bake.hand import (carve_rivers, course_texels,  # noqa: E402,F401
                       flows_let_down, hand_floors, hold_summits, keep_statements, level_hand_rivers,
                       planned_ledges, read_at_statements, read_hand_rivers, read_hand_summits, read_land_extras, read_ledges,
                       relist_rising, rivers_rising, stamp_hand_summits, water_floors)
from bake.story import (DIP_LIMIT, DIP_TARGET, DIP_TERRAIN, DIP_WORDS, READINGS_PATH, SET_IN_SIDES, STEP_DRIFT,  # noqa: E402,F401
                        STEP_ROUNDS, STORY_CAP, STORY_INDOOR, STORY_LEVEL_TOLERANCE,
                        STORY_NEAR, STORY_SLACK, STORY_STEPS, STORY_STEP_DEFAULT, STORY_STOREY, STORY_TOLERANCE,
                        STORY_UPDOWN_GIVE, STORY_UPDOWN_LEAST, STORY_WEIGHT, STORY_WORDS, WALK_FLOOR_RULES,
                        apply_story_storeys, ground_at, overlay_ids, read_elevation_entries,
                        story_begin, story_clues, story_cycles, story_dips, story_document, story_enforce,
                        story_finish, story_floors, story_hand, story_links, story_reaches, story_set_in, story_solve,
                        story_squeeze, story_step, story_step_of, story_storeys, unstacked_pairs)


CHANGED_TEXEL = 1e-6   # a room texel counts as moved by the layer only past this (m): the solve's last bits are float noise, and an exact != made them seeds of the areas' land (BAKE.21 noise chaos)

@dataclasses.dataclass
class BakeContext:
    """What the bake's stages hand each other, in the order main() runs them (STAGES): read, fit, solve, land, fine_field,
    write, planes. Each stage reads the fields the stages before it set and sets its own; a stage returns None to go on,
    or the exit code that stops the bake there (BAKE_STOP_AFTER=story, --story-shifts-only)."""
    args: argparse.Namespace
    story_shifts: Optional[dict] = None           # --story-shifts: the floor shifts of the pass before
    planes_dump: Optional[str] = None             # the surface's inputs the planes stage reads
    started: float = dataclasses.field(default_factory=time.time)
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
    # fit: Arda bent to MUME's cells (arda: bake/arda_cache.py's entry: the warp, the heightmap small, level, ground and masks)
    arda: Any = None
    fit_report: Any = None
    box: Any = None
    grid: Any = None
    # solve: the rooms' heights and the story; laid() and blended() lay the rooms' heights on the land (closures over the solve's
    # prior and its rooms)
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
    laid: Optional[Callable] = None
    blended: Optional[Callable] = None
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


def room_land(surface, box, texels, width):
    """A room's texels in the coarse land `surface` (a list, read as it stands when called) and their mean: texels_of(room),
    land_at(room)."""
    def texels_of(room):
        i0, j0 = (room["x"] - box["west"]) * texels, (box["north"] - room["y"]) * texels
        return [(j0 + dj) * width + i0 + di for dj in range(texels) for di in range(texels)]

    def land_at(room):
        return sum(surface[index] for index in texels_of(room)) / (texels * texels)

    return texels_of, land_at


def pieces_on_support(folder):
    """The pack check of FIX.792 (step 5, release step 10 and the Python gate's tests/test_pieces_on_support.py): nothing in DIR/side_pieces.bin
    hangs, every piece of the world's storey 0 stands on the support surface (bake/support.py: the drawn land) or on a piece of its side that does
    (tools/pieces_hang.py, the one rule read from the files alone). A rule, zero failures, no band: on 2026-12-02 45,000 pieces hung while every
    land.log said "T1 failures: 0". A folder with no side pieces (a lean land stage) is noted, not failed. Returns verify_fine()'s record."""
    if not os.path.exists(os.path.join(folder, "side_pieces.bin")):
        line = "      pieces on support: no side_pieces.bin here (a land stage without the side pass): not checked"
        print(line)
        return {"check": "support", "ok": True, "count": None, "line": line}
    from tools import pieces_hang
    counted, left, c, air = pieces_hang.hanging(folder)
    worst = left[np.argsort(-air[left])][:6] if len(left) else []
    line = "pieces on support: %d of %d side pieces (world, storey 0, no canopy) hang on %d sides%s" % (
        len(left), counted, len(set(c["edge"][left].tolist())),
        (", e.g. " + ", ".join("edge %d at (%.0f, %.0f) %.2f over" % (c["edge"][i], c["x"][i], c["y"][i], air[i]) for i in worst)) if len(left) else "")
    print(("ok:   " if not len(left) else "FAIL: ") + line)
    return {"check": "support", "ok": not len(left), "count": int(len(left)), "line": line}


def main(argv=None):
    """The bake's command line. Its scratch (the story passes' shifts, the planes stage's surface inputs) lives under
    store_paths.scratch() and is removed when the bake ends, finished or not (B7b, 2026-10-21)."""
    made = []
    try:
        return bake(argv, made)
    finally:
        for folder in made:
            shutil.rmtree(folder, ignore_errors=True)


def bake(argv, made):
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
    parser.add_argument("--edges", default=os.path.join(PROJECT, "data", "world", "edges.json.gz"), metavar="FILE", help="what `tools/edges_bake.sh` wrote: the edge table the coarse bodies read (bake/coarse_bodies.py)")
    parser.add_argument("--people", default=os.path.join(PROJECT, "data", "world", "people.json"), metavar="FILE", help="what the release's people step "
                        "(`python3 -m bake.transform_people`, O1, ADR 0256) wrote: who built each room, shipped as OUT/people.json")
    parser.add_argument("--front-stairs", default=None, metavar="FILE", help="what the edge step wrote with no land: the placed ways of every space's "
                        "front room and entrance entered up or down, shipped as OUT/front_stairs.json (default: beside --edges)")
    parser.add_argument("--ledges", default=None, metavar="FILE", help="what `bake/steps/ledge_input.gd` wrote: the ledges' courses, for the notch the "
                        "surface cuts under each lane (surface_bake.notch_ledges())")
    parser.add_argument("--ways", default=None, metavar="FILE", help="what `bake/steps/bake_ways.gd` wrote: the way records (FIX.795), fitted on the "
                        "final plates and seated in the cave shell into OUT/ways.json.gz (bake/way_records.py)")
    parser.add_argument("--lean-land", action="store_true", help="release stage 1 (FEAT.223 J3): leave out paint_after_planes and side_pieces.after_planes, whose files "
                        "and checks nothing reads before stage 2 does them again on its own land (sides.json is still written)")
    parser.add_argument("--desolation-of", default=None, metavar="DIR", help="the folder whose cover.json holds the desolation record the coarse bodies and the side "
                        "plan read (bake/desolation.py load_states(); default: OUT, as the bake before left it). A release's stage 1 names stage 2's folder "
                        "(bake/release.sh): both stages then plan the same ridges, and stage 2 reads stage 1's surface back (--surface-resume)")
    parser.add_argument("--settle", default=None, metavar="FILE", help="what `bake/steps/bake_facts.gd` wrote: the layout's finds that settle_surface()'s rules need (rivers under bridges, decks, vessels, deathtraps, ...). With it the floors the fine grid stamps are settled by those rules (height-field step 2a)")
    parser.add_argument("--verify", default=None, metavar="DIR", help="only check a bake's fine grid in DIR: the file's sha256 and round trip, height.bin derived from it, floors flat to 0, "
                        "the ledges shipped against those planned (with --ledges FILE: against that file too), and no side piece hanging off the support (pieces_on_support())")
    parser.add_argument("--verify-pieces", action="store_true", help="with --verify: each check's verdict a piece of the store (bake/verify.py "
                        "Verdicts), reused where every file the check read has the bytes it had; without it every check runs (the nightly run)")
    parser.add_argument("--areas", default=None, help="the areas of the knowledge layer to apply, by name, with commas (default: every area of pandora_areas.json that is not a draft; 'none' for none). A draft area is applied only when named, and never into data/world")
    parser.add_argument("--pandora-areas", default=os.path.join(PROJECT, "data", "world", "pandora_areas.json"))
    parser.add_argument("--pandora-match", default=os.path.join(PROJECT, "data", "world", "pandora_match.json"))
    parser.add_argument("--facts", default=os.path.join(PROJECT, "data", "world", "terrain_facts.json"))
    parser.add_argument("--facts-hand", default=hand_layers.path_of("facts"))
    parser.add_argument("--relief", default=None, help="the relief reading an area with \"prior\": \"relief\" takes its rooms' heights from (default: the area's relief_file, data/world/relief.json)")
    parser.add_argument("--set", action="append", default=[], metavar="AREA.KEY=VALUE",
                        help="a setting of the knowledge layer for one area, for this run only (as bake.json's facts.areas.<area>.<key>): --set misty-block.prior=relief")
    parser.add_argument("--table", default=None, help="also write every solved room's height here, a line '<room id> <height>' each, by id")
    parser.add_argument("--readings", default=None, metavar="off|FILE",
                        help="the room readings' heights in the first map-wide solve (TODO Y.1 option A): 'off', or the "
                             "facts of tools/transform_facts.py (the bake's reading facts step), which switches them on (mode soft "
                             "where bake.json's heights.readings.mode is off). Left out: bake.json's mode, with "
                             "data/world/reading_facts.json")
    parser.add_argument("--readings-set", action="append", default=[], metavar="KEY=VALUE",
                        help="a setting of heights.readings for this run only: --readings-set cap=4.6 --readings-set mode=stated")
    parser.add_argument("--statements", default=hand_layers.path_of("heights"), help="the hand's height statements (SPEC section 5; default data/overlays/heights_hand.json)")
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
    parser.add_argument("--surface-resume", default=None, metavar="DIR", help="keep the surface's state before the ledges' notch in DIR by its "
                        "inputs' hash, and read it back when the key matches (bake/surface_resume.py): a release's stage 2 (bake/release.sh) "
                        "solves only the notch and what follows it; the same bytes")
    parser.add_argument("--surface-workers", type=int, default=None, metavar="N", help="processes for the surface's tiles (default: BAKE_WORKERS in machine.conf, else all cores)")
    parser.add_argument("--story-passes", type=int, default=1, metavar="N", help="bake N times, each allowing for the floor shifts of the one before (the rivers' carving moves a floor after the solve): N-1 trial passes that write nothing but the shifts, then the bake")
    parser.add_argument("--story-cache", default=None, metavar="DIR|off", help="--story-passes: keep the passes' floor shifts in DIR (default store_paths.cache(\"bake-story\")) by "
                        "what they read and the code they run, and skip the passes when the key matches (bake/story_cache.py); off: run them every time")
    parser.add_argument("--story-check", action="store_true", help="--story-passes: run the passes even when the story cache has their shifts, and fail unless the bytes are the same")
    parser.add_argument("--snapshots", action="store_true",
                        help="keep each stage's snapshot in a run folder <storage>/bake-runs/<when>-<label> (bake/snapshots.py; the last BAKE_SNAPSHOT_KEEP runs kept)")
    parser.add_argument("--snapshot-label", default="bake", metavar="LABEL", help="the run folder's label (default bake)")
    parser.add_argument("--from-stage", default=None, choices=snapshots.ORDER[1:], metavar="NAME",
                        help="run from stage NAME on the snapshot of the stage before it (the newest run that has one, or --snapshot-run); no story passes: the snapshot holds their shifts")
    parser.add_argument("--snapshot-run", default=None, metavar="DIR", help="the run folder --from-stage reads (default: the newest with that snapshot)")
    parser.add_argument("--manifest-only", action="store_true", help="bake nothing: OUT/manifest.json again (release.sh: stage 2 read nothing that changed)")
    parser.add_argument("--force", action="store_true", help="--from-stage: run even when an input the snapshot was made from has changed (bake/manifest.py)")
    parser.add_argument("--status", nargs="?", const=os.path.join(PROJECT, "data", "world"), default=None, metavar="DIR",
                        help="only say whether DIR's bake (default data/world) is fresh (bake/stale.py; --map holds the map too). Exit 0 fresh, 1 stale")
    args = parser.parse_args(argv)
    args.front_stairs = args.front_stairs or os.path.join(os.path.dirname(os.path.abspath(args.edges)), "front_stairs.json")
    if args.status:
        result = stale.status(args.status, {"map": args.map} if "--map" in (sys.argv[1:] if argv is None else argv) else None)
        print("bake %s: %s" % (args.status, result["reason"]))
        return 0 if result["fresh"] else 1
    if args.verify:
        if not args.verify_pieces:
            rows = verify_fine(args.verify, args.ledges) + [pieces_on_support(args.verify)]
            return 0 if all(row["ok"] for row in rows) else 1
        from bake import verify
        pieces = verify.Verdicts()
        rows = verify_fine(args.verify, args.ledges, pieces=pieces)
        pieces.run("support", lambda: rows.append(pieces_on_support(args.verify)), rows, verify.function_code(pieces_on_support, "tools.pieces_hang"))
        pieces.done()
        log("  verify: %d checks' verdicts reused (every file they read unchanged), %d ran: %s" % (len(pieces.reused), len(pieces.ran), pieces.ran))
        return 0 if all(row["ok"] for row in rows) else 1
    if args.manifest_only:
        return log("  manifest: written again, key %s (nothing baked)" % manifest.write(args.out, manifest_arguments(args), say=log)["key"][:12]) or 0
    if not args.story_shifts_only: log("  land objects: %s" % land_compile.compile_into(args.map, args.out, args.settle, args.spaces, args.found, args.allow_stale_bake))   # FEAT.226: for bake/landform_field.py
    if not args.story_shifts_only:
        hold_people(args)
        hold_front_stairs(args)
    if args.from_stage:
        return bake_from(args, argv, made)
    if args.story_passes > 1 and not args.no_story:
        raw, kept, skip = list(sys.argv[1:] if argv is None else argv), [], False
        for token in raw:
            if skip:
                skip = False
            elif token in ("--story-passes", "--story-shifts", "--desolation-of"):
                skip = True                             # (--desolation-of is the real pass's: the trial passes plan as before, on OUT's record, which the story cache's key knows)
            elif token == "--snapshots":
                pass                                    # the trial passes keep no snapshots (they stop after fine_field)
            elif not token.startswith(("--story-passes=", "--story-shifts=", "--desolation-of=")):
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
    run = snapshots.Run.new(sys.argv[1:] if argv is None else argv, args.snapshot_label,
                            inputs=manifest.input_sums(manifest_arguments(args))) if args.snapshots else None
    return run_stages(ctx, STAGES, run)


def hold_people(args):
    """The people of every room (O1, place.people): the release's people step wrote them before any Godot step (bake/folk.py write, from
    stage 0-2 inputs). Held here before any stage runs, a bake from a stage's snapshot too (a missing or stale record stops the bake: no
    stage reads "no people"; whether it is current is bake/stale.py's answer), and shipped as OUT/people.json, which the land's fronts read."""
    from bake import folk
    os.makedirs(args.out, exist_ok=True)
    people = folk.load_record(args.people)
    if os.path.realpath(args.people) != os.path.realpath(os.path.join(args.out, folk.PEOPLE_FILE)):
        shutil.copyfile(args.people, os.path.join(args.out, folk.PEOPLE_FILE))
    log("  people: %d rooms, the people step's (%s)" % (len(people.get("people") or {}), args.people))


def hold_front_stairs(args):
    """The edge step's front stairs (FrontStairs, no land) copied into OUT as they are: every load with land there seats a space entered
    up or down and draws its stair from them. None given: OUT holds none."""
    shipped = os.path.join(args.out, "front_stairs.json")
    if os.path.realpath(args.front_stairs) == os.path.realpath(shipped):
        return
    if os.path.exists(args.front_stairs):
        shutil.copyfile(args.front_stairs, shipped)
        log("  front stairs: %s" % args.front_stairs)
    elif os.path.exists(shipped):
        os.remove(shipped)
        log("  front stairs: none at %s; OUT holds none" % args.front_stairs)


def manifest_arguments(args):
    """The arguments naming an input (manifest.ARGUMENT_INPUTS) as this run resolved them, read_stage's defaults (Arda, the readings' facts) filled."""
    named = {name: getattr(args, name, None) for name in manifest.ARGUMENT_INPUTS}
    return dict(named, arda=named.get("arda") or store_paths.arda(), readings=named.get("readings") or os.path.join(PROJECT, "data", "world", "reading_facts.json"))


def run_stages(ctx, stages, run):
    """The stages in order; with a snapshot run, each stage's snapshot after it (bake/snapshots.py)."""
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
                log("  snapshot %s: %s (%.0fs)" % (name, run.path, summary["snapshot_seconds"]))
    finally:
        snapshots.ACTIVE = None
        if run is not None:
            snapshots.prune(snapshots.keep_count(), say=log)
    if (write_stage in stages or planes_stage in stages) and not ctx.args.story_shifts_only and os.path.isdir(ctx.args.out):
        record = manifest.write(ctx.args.out, manifest_arguments(ctx.args), say=log)
        log("  manifest: %d inputs, %d outputs, key %s (bake/manifest.py)" % (len(record["inputs"]), len(record["outputs"]), record["key"][:12]))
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
    now_inputs = manifest.input_sums(manifest_arguments(args))
    kept_inputs = parent.record.get("inputs")
    if kept_inputs is None:
        log("  warning: the snapshot's run recorded no inputs (made before BAKE.2): they cannot be held")
    else:
        moved = stale.moved_before(args.from_stage, kept_inputs, now_inputs)
        if moved and not args.force:
            sys.exit("--from-stage %s refused: the snapshot was made from other inputs read before it: %s (bake again, or --force)"
                     % (args.from_stage, ", ".join(moved)))
        if moved:
            log("  warning (--force): the snapshot was made from other inputs: %s" % ", ".join(moved))
    ctx = snapshots.load_ctx(BakeContext, args, folder)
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


def read_stage(ctx):
    """The recipe, the map's rooms, the local spaces and where the rooms of the world stand."""
    args, started, mark = ctx.args, ctx.started, ctx.mark
    with open(args.recipe) as handle:
        recipe = json.load(handle)
    root = args.arda or store_paths.arda()
    dem_path = os.path.join(root, recipe["sources"]["dem"]["path"])
    gis_root = os.path.join(root, recipe["sources"]["gis"]["path"])
    for needed in (dem_path, os.path.join(gis_root, "Rivers.shp"), args.map):
        if not os.path.exists(needed):
            sys.exit("missing %s (see the sources in %s)" % (needed, args.recipe))
    log("reading %s" % args.map)
    rooms = read_map(args.map)
    log("  %d rooms (%.0fs)" % (len(rooms), time.time() - started))
    # the client's natural places (PlaceFloor, through bake_facts.gd: the rule's one owner, BAKE.5)
    log("  %d natural places, the client's (--settle)" % attach_natural(rooms, args.settle))
    # the rooms a hand stands a building model over (MapLayout.house_floor(), through bake_facts.gd; FIX.668): a pad in the land's surface
    log("  %d house floors, the client's (--settle)" % attach_house_floors(rooms, args.settle))
    # the rooms drawn as a deck over water (MapPresentation.waterfront_deck(), through bake_facts.gd; FIX.807: room.deck's one owner)
    log("  %d deck rooms, the client's (--settle)" % attach_deck_fronts(rooms, args.settle))
    # The rooms of every local space are drawn inside their own frame, which stands level on the land
    # as a whole: they neither take the land's heights nor give it theirs. The rooms of the world stand
    # where Indemma has them, which is where a hand or the client's rules moved them.
    log("reading the local spaces and where the rooms stand (%s)" % (
        "from %s" % args.spaces if args.spaces else "found.json's bake"))
    spaces_source = {}
    spaces, positions, rects = client_spaces(args.map, args.spaces, rooms, args.found, args.allow_stale_bake, spaces_source)
    paths = bake_paths(args.spaces, args.found)
    log("  %d trodden paths (%d rivers)" % (len(paths), sum(1 for p in paths if p["river"])))
    moved = apply_positions(rooms, positions)
    shaped = apply_rects(rooms, rects)
    log("  %d rooms of the world stand elsewhere than on MMapper's grid, %d over more than their cell (%.0fs)" % (
        moved, shaped, time.time() - started))
    mark("read")
    (ctx.recipe, ctx.dem_path, ctx.gis_root, ctx.rooms, ctx.spaces_source, ctx.spaces, ctx.paths, ctx.moved, ctx.shaped) = (
        recipe, dem_path, gis_root, rooms, spaces_source, spaces, paths, moved, shaped)


def fit_stage(ctx):
    """Arda's heightmap bent to MUME's cells (the warp, its scale and folds)."""
    (args, started, recipe, dem_path, gis_root, rooms, mark) = (
        ctx.args, ctx.started, ctx.recipe, ctx.dem_path, ctx.gis_root, ctx.rooms, ctx.mark)
    log("fitting Arda to MUME's cells")
    # The warp and Arda's pictures bent to the cells, made once per inputs (bake/arda_cache.py: the story passes and later
    # bakes read them back)
    box = recipe["box"]
    cells = mmapper_cells(rooms)
    # the named places on MMapper's cells (FIX.303), a hand summit's on its cell, a place drawn at a space's icon on the icon (FIX.307)
    fitted = with_stand_cells(with_summit_cells(recipe, read_hand_summits(), horns.read_hand_horns()), cells, ctx.spaces)
    arda, arda_source = arda_cache.prepared(cells, fitted, dem_path, gis_root, margin=24)
    log("  Arda prepared (%s, key %s, %.0fs)" % ({"made": "made and kept", "memory": "kept in this process", "disk": "read from the cache"}[arda_source],
                                                 arda["key"][:12], time.time() - started))
    fit_report, grid = arda["fit_report"], arda["grid"]
    fit_report["folds"] = grid.folds()
    scales = []
    for room in rooms.values():
        if room["z"] == 0 and room["terrain"] in OUTDOOR:
            scales.append(grid.scale(room["x"], room["y"]))
    scales.sort()
    fit_report["km_per_room"] = {"median": round(scales[len(scales) // 2], 2), "p10": round(scales[len(scales) // 10], 2),
                                 "p90": round(scales[9 * len(scales) // 10], 2), "min": round(scales[0], 2), "max": round(scales[-1], 2)}
    log("  %d named places, %d river and road points, %d folds, %.2f km of Arda to a room (%.0fs)" % (
        len(fit_report["named"]), fit_report["curve_points"], fit_report["folds"], fit_report["km_per_room"]["median"], time.time() - started))
    if fit_report["folds"]:
        sys.exit("the warp folds in %d places; stiffen it in %s" % (fit_report["folds"], args.recipe))
    mark("fit")
    ctx.arda, ctx.fit_report, ctx.box, ctx.grid = arda, fit_report, box, grid


def solve_stage(ctx, region=None):
    """The rooms' heights: the main body, the knowledge layer, the readings, the story's solve, and laid() and blended(), which
    lay them on the land. Every room of the main body takes its heights from its block's window (bake/solve_regions.py: the same
    solve over the rooms drawn in the window only, in forked workers), so an edit moves no room outside the blocks round it; the
    whole-map solve beside them gives the stage's reports and everything else it hands on. `region` (a block): this call is one
    window's solve, which returns its heights after the story's solve and stops."""
    (args, started, story_shifts, recipe, dem_path, gis_root, rooms, spaces, spaces_source, paths, moved, shaped, arda, box, grid,
     mark) = (
        ctx.args, ctx.started, ctx.story_shifts, ctx.recipe, ctx.dem_path, ctx.gis_root, ctx.rooms, ctx.spaces, ctx.spaces_source,
        ctx.paths, ctx.moved, ctx.shaped, ctx.arda, ctx.box, ctx.grid, ctx.mark)
    clock, story_solves = stage_clocks.Laps(), []
    log("drawing Arda")
    heights = recipe["heights"]
    sea = heights["sea_value"]
    curve = heights["height_curve"]

    def lift_of(steps):
        """World units for ME-DEM steps above the sea, through bake.json's height curve (arda.lift_of())."""
        return lift_of_curve(steps, curve)

    small = arda["small"]
    small_pixels = snapshots.Pixels(small)          # small.load(), kept by a stage snapshot (bake/snapshots.py)
    small_metres = DEM_EXTENT / 2000

    def prior_of(x, y):
        east, north = grid(x, y)
        fx, fy = (east * 1000 - DEM_LEFT) / small_metres, (DEM_TOP - north * 1000) / small_metres
        i, j = min(max(int(fx), 0), 1998), min(max(int(fy), 0), 1998)
        tx, ty = fx - i, fy - j
        value = ((small_pixels[i, j] * (1 - tx) + small_pixels[i + 1, j] * tx) * (1 - ty)
                 + (small_pixels[i, j + 1] * (1 - tx) + small_pixels[i + 1, j + 1] * tx) * ty)
        return lift_of(max(0.0, value - sea))

    body, groups = main_body(rooms, heights["displaced_cut"])
    log("  the map's main body: %d of %d rooms; %d patches drawn away from it" % (len(body), len(rooms), groups - 1))
    regions = None
    if region is not None:
        body = solve_regions.window_body(rooms, body, region)
    elif solve_regions.REGION_CELLS:
        keys = store = None
        if getattr(args, "tile_pieces", None):
            from bake.store import Store, store_path
            files = [args.statements, args.readings or os.path.join(PROJECT, "data", "world", "reading_facts.json"), args.pandora_areas,
                     args.pandora_match, args.facts, args.facts_hand, args.relief, args.settle, args.map,
                     os.path.join(hand_layers.OVERLAYS, "sides_hand.json"), os.path.join(PROJECT, "data", "props", "imported_pieces.json")]
            shared = {"code": manifest.code_key(*manifest.CODE["world"], stop=manifest.CODE_STOP["world"]), "recipe": recipe, "args": {name: getattr(args, name, None) for name in ("areas", "set", "readings_set", "no_story", "solve_states")},
                      "files": {str(f): (manifest._file_sha(f) if f and os.path.isfile(f) else None) for f in files},
                      "spaces": spaces, "spaces_source": spaces_source, "paths": paths, "arda": arda.get("key"),
                      "moved": moved, "shaped": shaped, "story_shifts": story_shifts}
            shared["files"][str(args.map)] = None
            shared["files"] = {os.path.basename(str(f)) + "#%d" % n: v for n, (f, v) in enumerate(shared["files"].items())}
            keys = solve_regions.window_keys(solve_regions.blocks(rooms, body), rooms, body, landform_field.load(args.out), shared)
            store = Store(store_path())
        regions = solve_regions.Regions(solve_stage, ctx, rooms, body, keys=keys, store=store)
    clock.lap("main_body")
    if spaces is None:
        sys.exit("cannot read the spaces of %s (--spaces FILE)" % args.spaces)
    left_out = set()
    for space in spaces.values():
        left_out |= space["rooms"]
    log("  %d spaces stand in the world, holding %d rooms" % (len(spaces), len(left_out)))
    log("solving room heights")
    # The knowledge layer (docs/current/map-knowledge.md, "Terrain facts"): the areas whose facts are applied, and the rooms of its
    # local-space areas, which leave the land whatever the client's rules say of them.
    wanted = None if args.areas is None else [name for name in args.areas.split(",") if name and name != "none"]
    for item in args.set:
        name, _, value = item.partition("=")
        area_name, _, setting = name.partition(".")
        if setting not in LAYER_DEFAULTS:
            sys.exit("--set: the knowledge layer has no setting %r" % setting)
        try:
            value = json.loads(value)
        except ValueError:
            pass
        recipe.setdefault("facts", {}).setdefault("areas", {}).setdefault(area_name, {})[setting] = value
    layer = load_layer(rooms, args.map, wanted, {"areas": args.pandora_areas, "match": args.pandora_match,
                                                 "facts": args.facts, "hand": args.facts_hand, "relief": args.relief}, recipe)
    drafts = [area["name"] for area in layer["areas"] if area["draft"]]
    if drafts and os.path.realpath(args.out) == os.path.realpath(os.path.join(PROJECT, "data", "world")):
        sys.exit("%s is a draft: its land is never written into data/world; name another --out" % ", ".join(drafts))
    in_spaces = set(left_out)
    left_out |= layer["absent"]; house_rooms, solve_spaces, solve_out = house_solve.held(spaces, left_out, layer["absent"], rooms=rooms, ids=(keys_of := overlay_ids(rooms, args.map))); all_spaces, spaces, left_out = spaces, solve_spaces, solve_out     # FEAT.271: a house's rooms are the land's until the join
    way_in = way_in_of(spaces)     # a space's front room stands for it to a room the spaces cut off (bake/spaces.py cut_off_ways())
    story, (bed_nodes, stand_in, solve_body) = None, gem_nodes.enter(rooms, spaces, body, left_out, log)     # the AWAY gems' beds: nodes (bake/gem_nodes.py)
    clock.lap("layer")
    id_of_key = None
    if not args.no_story:
        id_of_key = keys_of
        settle_doc = {}
        if args.settle:
            with open(args.settle) as handle:
                settle_doc = json.load(handle)
        story = story_begin(rooms, solve_body, solve_out, args.statements, os.path.join(PROJECT, "data", "overlays"), id_of_key,
                            heights.get("storey_keep") or [], heights.get("storey_zero") or [], settle_doc.get("fall_cells") or [], [(f["top"], f["foot"], f["drop"], f["basis"]) for f in water_falls.bake_water_falls(rooms, id_of_key)], [t["members"] for t in landform_field.load(args.out).canyons], stand_in=stand_in, way_in=way_in,
                            under_rivers={str(row[0]) for row in settle_doc.get("under") or []})
        if args.settle:
            story["settle_floors"] = set(settle_doc.get("bridges") or []) | set(settle_doc.get("decks") or {})
        log("  the story: %d ways up and down in the world frame (%d stacked), %d rooms off storey 0 for a reason, %d put on storey 0, "
            "%d statements, %d chasm edges, %d waterfall edges, %d elevation steps (%d unpaired); %d rooms squeezed into halves, %d kept for an occupied cell" % (
                len(story["links"]), story["stacked_links"], len(story["storeys"]), len(story["dropped"]), len(story["statements"]),
                story["fall_edges"], len(story["water_fall_edges"]), story["clues"],
                len(story["unpaired"]), len(story["squeezed"]), len(story["occupied"])))
    if story and spaces_source.get("realised"):
        # The rooms of a miniature follow its front Portal's outside room when the story moves that room's storey (round 1, item 7): the bake's input
        # holds the layers' storeys (found bake-input never reads the last bake), so the realised rooms' storeys are changed here.
        moved_by = {d["room"]: -d["was"] for d in story["dropped"]}
        followed = 0
        for space in spaces.values():
            delta = moved_by.get(space["front"], 0)
            if delta:
                for room_id in space["rooms"]:
                    entry = spaces_source["realised"].get(room_id)
                    if entry:
                        spaces_source["realised"][room_id] = tuple(entry[:4]) + (entry[4] + delta,)
                        followed += 1
        if followed:
            log("  %d realised rooms follow their miniature's front room put on storey 0" % followed)
    log("  the knowledge layer: %s%s" % (", ".join("%s (%s%s)" % (area["name"], area["kind"], ", a draft" if area["draft"] else "")
                                                   for area in layer["areas"]) or "no area applied",
                                         "; not applied: " + ", ".join(sorted(layer["report"]["not_applied"])) if layer["report"]["not_applied"] else ""))
    clock.lap("story_begin")
    overrides = {}
    for item in args.readings_set:
        key, _, value = item.partition("=")
        if key not in READINGS_DEFAULTS:
            sys.exit("--readings-set: heights.readings has no setting %r" % key)
        try:
            overrides[key] = json.loads(value)
        except ValueError:
            overrides[key] = value
    reading_options = readings_settings(heights, overrides)
    readings = None
    if args.readings != "off":
        if args.readings is not None and reading_options["mode"] == "off" and "mode" not in overrides:
            reading_options["mode"] = "soft"
        if reading_options["mode"] != "off":
            path = args.readings or os.path.join(PROJECT, "data", "world", "reading_facts.json")
            readings = gem_nodes.rekey_facts(load_reading_facts(rooms, args.map, path, args.facts_hand, reading_options), stand_in)
            log("  the readings' heights in the first solve: %d facts of %s, mode %s, weight %g, anchor %g, cap %g" % (
                len(readings["facts"]), path, reading_options["mode"], reading_options["weight"], reading_options["anchor"],
                reading_options["cap"]))
    # FEAT.517/518: the first solve starts clean (the user: "we always start clean, from clean inputs"); only the trial mode --solve-states
    # (with --tile-pieces, never a release) starts the real pass's first solve from the last such run's (bake/solve_pieces.py) and relaxes
    # only round what changed (solver.local_solve(), ADR 0260)
    clock.lap("readings_load")
    from bake import solve_pieces
    solver.TRIAL = bool(getattr(args, "solve_states", False))     # the bands and the story's fine wake only in the trial mode (ADR 0260)
    pieces_first = bool(getattr(args, "tile_pieces", None)) and getattr(args, "solve_states", False) and not args.story_shifts_only and region is None
    stored_first = solve_pieces.load_first() if pieces_first else None
    rh_clock, story_clock = stage_clocks.Laps(), stage_clocks.Laps()
    if regions is None:
        height, neighbours, height_report, solve = room_heights(rooms, heights, prior_of, solve_body - solve_out, layer["absent"], layer, readings, landform_field.load(args.out), stand_in, way_in,
                                                                stored_first=stored_first, clock=rh_clock)
        rh_height = dict(height) if region is not None else None
        hill_lifted = solve.pop("hill_lifted")
        clock.lap("room_heights")
        log(rh_clock.line("room_heights"))
        if pieces_first:
            solve_pieces.put_first(solve["first_solve"])
        if solve["first_solve_local"] is not None:
            r = solve["first_solve_local"]
            log("  the first solve, incremental: %d rooms changed, a window of %d, %d rounds, %d sweeps (%.1fs)" % (r["seeds"], r["window"], r["rounds"], r["sweeps"], r["seconds"]))
        if "readings" in height_report:
            r = height_report["readings"]
            log("  readings: %d exits rewired, %d orders taken (%d made edges); orders after the solve %s, at the end %s; "
                "%d rooms moved 0.05 or more (p90 %.2f, max %.2f, %d at the cap)" % (
                    r["exits"]["wires_changed"], r["orders"]["taken"], r["orders"]["made_edges"], r["orders"]["after_the_solve"],
                    r["orders"]["at_the_end"], r["moved"]["rooms"], r["moved"]["p90"], r["moved"]["max"], r["moved"]["at_the_cap"]))
        story_clock = stage_clocks.Laps()
        solve["sea_cliffs"] = (side_hand.sea_cliffs(args.map), float(heights["height_curve"][0][1])); story_solved = story_enforce(story, rooms, height, neighbours, solve, solve_spaces, body, solve_out, story_shifts, clock=story_clock, solves=story_solves) if story is not None else None  # noqa: E702
        clock.lap("story_enforce")
        solver.on_grid(height)
        if solve.get("first") is not None:
            solver.on_grid(solve["first"])
        if region is not None:
            return dict(solve_regions.window_payload(height, rh_height, neighbours, height_report, solve, story, story_solved), hill_lifted=hill_lifted)
    else:
        land = landform_field.load(args.out)
        height, rh_height, neighbours, height_report, solve, story_solved = solve_regions.merged(rooms, regions.take(), story, len(land.hills))
        members = solve_body - solve_out
        ids = [i for i, r in rooms.items() if r["z"] == 0 and i in members and i not in layer["absent"]]
        in_areas = set().union(*[area["mask"] for area in layer["surface"]]) if layer and layer.get("surface") else set()
        for area in (layer["surface"] if layer and layer.get("surface") else []):
            if area["settings"]["prior"] == "relief" and area.get("relief"):
                in_areas |= set(area["relief"]["ring"])
        order = ids + [i for i, r in rooms.items() if r["z"] == 0 and i not in members and i not in layer["absent"]]
        height, rh_height = solve_regions.in_key_order(height, order), solve_regions.in_key_order(rh_height, order)
        for name in ("first", "first_solve"):
            solve[name] = solve_regions.in_key_order(solve[name], ids)
        if story is not None:
            for name in ("solved", "held_why"):
                story[name] = solve_regions.in_key_order(story[name], list(story["land"]))
        edges, raised_pair = exit_edges(rooms, ids, set(ids), stand_in, way_in)
        limits_index = {pair: n for n, pair in enumerate(edges)}
        solve["limits"] = solve_regions.in_order(solve["limits"], limits_index)
        for name in ("faces", "canyon_faces", "faces_across", "drops_across"):
            solve[name] = sorted(solve[name])
        solve["sea_cliffs"] = (side_hand.sea_cliffs(args.map), float(heights["height_curve"][0][1]))
        if story is not None:
            base = {i: rh_height[i] for i in story["land"] if i in rh_height and i not in (solve.get("silent") or {})}
            sea_cliffs.story_rows(solve, rooms, base)
            clusters = flat_clusters(rooms, rh_height, body, solve_out)
            story["cluster_of"] = {room: index for index, (group, _) in enumerate(clusters) for room in group}
            story["guarantees"] = solve_regions.order_guarantees(
                story["guarantees"], limits_index, {(x, y): n for n, (x, y, *_) in enumerate(story.get("water_fall_edges") or ())},
                {(u, l): n for n, (u, l, *_) in enumerate(solve["sea_cliff_rows"])})
        solve_regions.recount(height_report, rh_height, solve["limits"], ids, in_areas)
        height_report["detached_rooms"] = sum(1 for i, r in rooms.items() if r["z"] == 0 and i not in layer["absent"]) - len(ids)
        height_report["evidence"] = {"words": sum(1 for e in edges.values() if e["word"]), "climb": sum(1 for e in edges.values() if e["climb"]),
                                     "fall": sum(1 for e in edges.values() if e["fall"]), "flow": sum(1 for e in edges.values() if e["flow"]),
                                     "raised_pairs_left_to_the_client": len(raised_pair),
                                     "by_window": {name: row.get("evidence") for name, row in height_report["by_window"].items()}}
        if layer["absent"]:
            height_report["rooms_of_local_space_areas"] = len(layer["absent"])
        clock.lap("regions")
        log("  the heights by regions (blocks of %d cells, windows %d cells wider each side): %d blocks, %d solved, %d read back" % (
            solve_regions.REGION_CELLS, solve_regions.HALO_CELLS, len(regions.blocks), len(regions.solving), len(regions.reused)))
    height_report["groups"] = groups; height_report["hills"] = solve["hills"]; height_report["canyons"] = solve["canyons"]  # the landform field's census (bake/landform_field.py)
    solve["beds"] = gem_nodes.strip(bed_nodes, rooms, height, neighbours, solve, story); solve["house_rooms"], solve["house_spaces"] = house_rooms, all_spaces     # the nodes out again; the houses' rooms stay
    clock.lap("strip")
    if story is not None:
        log(story_clock.line("story_enforce") + "; story_solve calls (sweeps, rounds): %s" % story_solves)
    log(clock.line("solve stage"))
    if story is not None and "by_window" in story_solved:
        height_report["story"] = story_solved
        log("  the story's solve, by window: %s; %d rooms stopped at the cap (%.1f)" % (", ".join(
            "%s %d moved" % (name, row["moved"]) for name, row in story_solved["by_window"].items()), len(story_solved["capped"]), STORY_CAP))
        if env("BAKE_STOP_AFTER") == "story":
            return 0
    elif story is not None:
        log("  the story's solve: %d inequalities, %d unions, %d rooms moved 0.05 or more (median %.2f, p90 %.2f, max %.2f), %d sweeps in %d rounds; "
            "steps over their limit %s; kernel %s%s" % (story_solved["inequalities"], story_solved["unions"], story_solved["moved"], story_solved["median_move"],
                                           story_solved["p90_move"], story_solved["max_move"], story_solved["sweeps"], story_solved["rounds"],
                                           story_solved["steps_over_their_limit"], story_solved["kernel"],
                                           (" (" + story_solved["kernel_why"] + ")") if story_solved.get("kernel_why") else ""))
        height_report["story"] = story_solved
        if story_solved.get("near_ties"):
            log("  near ties: %d walked steps within %.4f of their limit, kept as on it (solver.STEP_BAND, ADR 0260)" % (
                story_solved["near_ties"]["steps"], story_solved["near_ties"]["band"]))
        log("  the story's cap (%.1f, the automatic rules only; none on the rooms a hand statement names): %d rooms stopped at it%s" % (
            STORY_CAP, len(story_solved["capped"]), (": " + ", ".join("%s wanted %.2f got %.2f" % (c["room"], c["wanted"], c["got"]) for c in story_solved["capped"][:12])) if story_solved["capped"] else ""))
        log("  after the solve %d inequalities are short; the shortest (upper, lower, by): %s" % (story_solved["short_after_the_solve"], story_solved["shortest"]))
        if env("BAKE_STOP_AFTER") == "story":
            return 0
    log("  %d rooms, steps median %.2f p99 %.2f (%.0fs)" % (height_report["rooms"], height_report["steps"]["median"],
                                                          height_report["steps"]["p99"], time.time() - started))
    log("baking the textures")
    cells_x, cells_y = box["east"] - box["west"] + 1, box["north"] - box["south"] + 1
    texels = heights["texels_per_room"]
    width, rows = cells_x * texels, cells_y * texels
    level = arda["level"]
    level_pixels = level.load()
    prior = heights_of(level, recipe).ravel().tolist()      # row by row, as lift_of() of each texel: the same doubles
    # The rooms of the main body that stand on the ground shape it: not its caves and tunnels, not
    # the patches drawn away from it, and not the rooms a hand made a local space of, which the
    # client draws inside their own frames. A town or a building stands flat, at the land of its ways
    # in, as the client lays it.
    shaping = set(heights["shaping_terrain"])
    height_report["left_out_rooms"] = len(left_out)
    height_report["moved_rooms"] = moved
    height_report["spaces"] = len(spaces)
    height_report["sized_rooms"] = shaped

    def texel_index(texel):
        return texel[1] * width + texel[0]

    def name_of_space(space):
        """A space as the report names it: its front Portal's outside room's id and name."""
        front = str(space.get("front", ""))
        return "%s %s" % (front, rooms[front]["name"] if front in rooms else "?")

    def laid(height, height_report):
        """The heights the rooms give the land, by texel index, and the cells of the gaps between water rooms: for
        the rooms' heights as solved, and, where the knowledge layer solved an area again, also for the heights
        before that, which the land outside the area is made of."""
        clusters = flat_clusters(rooms, height, body, solve_out)
        flat = {room_id: level for group, level in clusters for room_id in group}
        height_report["flat_clusters"] = len(clusters)
        # The land under a room is its height over the whole of its rectangle (rect_of(): its cell, or every
        # cell a hand sized it over, TODO 1.12), a texel at a time: the texels whose middles it holds.
        by_texel = collections.defaultdict(list)
        for room_id, value in height.items():
            room = rooms[room_id]
            if room_id not in body or room["terrain"] not in shaping or room_id in solve_out:
                continue
            value = flat.get(room_id, value)
            for texel in rect_texels(rect_of(room), box, texels):
                by_texel[texel].append(value)
        # The ground of a space's footprint stands level where the space stands: at the rooms round it that shape the
        # land, so the footprint meets them, or at its front room's where none does -- unless that level stands more than
        # SEAT_LIMIT off the land the rooms shape there without it (blended() with no footprint laid): then it is seated
        # on that land (the user, FIX.36 option 3, 2026-10-03: "Seat it on the land", one rule for every entrance). A
        # footprint on a mountainside at the pass's height stood a tower over the land (cave:mume:11747211: 117 over 51),
        # one beside a high road a pit (cave:mume:406831: 97 under 129); the footprints the land agrees with stay as they were.
        room_cells, room_ids = collections.defaultdict(list), collections.defaultdict(set)
        for room_id, room in rooms.items():
            if room_id in body and room_id not in solve_out and room["z"] == 0 and room_id in height and room["terrain"] in shaping:
                west, south, wide, deep = rect_of(room)
                for y in range(math.floor(south + 0.5), math.ceil(south + deep + 0.5)):
                    for x in range(math.floor(west + 0.5), math.ceil(west + wide + 0.5)):
                        room_cells[(x, y)].append(flat.get(room_id, height[room_id]))
                        room_ids[(x, y)].add(str(room_id))
        footprints, footprint_offsets = 0, []
        land_without = blended({texel_index(t): sum(v) / len(v) for t, v in by_texel.items()})
        for space_id, space in solve_spaces.items():
            cells = set(space["footprint"])
            if not cells or space_id in land_spaces(spaces_source):
                continue                # (FEAT.118: a miniature whose rooms are land rooms of the bake has no footprint level: its rooms make the land)
            around = [value for (x, y) in cells for dx in (-1, 0, 1) for dy in (-1, 0, 1)
                      if (x + dx, y + dy) not in cells for value in room_cells.get((x + dx, y + dy), [])]
            front = space["front"]
            # A space a hand stood on its front Portal's outside room's floor (the Portal's `stands`: "room", LayoutPlacement's
            # floor_by) lies at that floor, whatever the rooms round it or the land under it say: its way in is level with that room
            # (the East Gate of Moria's miniature on the road's floor, under the rock of 16435; docs/current/map-layout.md, "Named places").
            stands = space["stands_front"] and front in height
            if stands:
                level = flat.get(front, height[front])
            elif around:
                level = sum(around) / len(around)
            elif front in height:
                level = flat.get(front, height[front])
            else:
                level = sum(prior_of(x, y) for x, y in cells) / len(cells)
            under = [land_without[texel_index(t)] for x, y in cells for t in cell_texels(x, y, box, texels)]
            land = sum(under) / len(under) if under else level
            if abs(level - land) > SEAT_LIMIT and not stands:
                footprint_offsets.append([round(level - land, 2), name_of_space(space)])
                level = land
            for x, y, own in [(x, y, room_ids[(x, y)] <= {str(r) for r in space["rooms"]}) for x, y in cells]:
                for texel in cell_texels(x, y, box, texels):    # the footprint wins over the sized rects and mounds round it, or a mound rises through the house;
                    if own or not by_texel[texel] or level > sum(by_texel[texel]) / len(by_texel[texel]):     # a world room of another space or none standing in the cell
                        by_texel[texel] = [level]       # is lifted to it, never dug under it (the road under a cave mouth; the meadow over the Threshold of Moria, HS.56)
            footprints += 1
        height_report["footprints_laid_level"] = footprints
        height_report["footprints_seated_on_the_land"] = {
            "what": "footprints whose level (the rooms round, or the anchor) stood more than SEAT_LIMIT off the land the "
                    "rooms shape without them: seated on that land; the level's offset from it, each",
            "limit": SEAT_LIMIT, "seated": len(footprint_offsets),
            "offsets": sorted(footprint_offsets, key=lambda row: abs(row[0]), reverse=True)[:40]}
        # The gaps MUME draws in its roads and rivers run on at the rooms' heights.
        corridors, corridor_water = stage_clocks.timed(log, "corridor_cells", "corridor_cells", corridor_cells, rooms, height, body - solve_out, flat, solve_out, paths)
        gaps = 0
        for (x, y), values in corridors.items():
            free = [texel for texel in cell_texels(x, y, box, texels) if texel not in by_texel]
            for texel in free:
                by_texel[texel].append(sum(values) / len(values))
            gaps += 1 if free else 0
        height_report["corridor_cells"] = gaps
        height_report["corridor_water_cells"] = len(corridor_water)
        # FIX.442: the cells the rooms of the local spaces left laid as plain land at the level of the land's rooms round them (bake/spaces.py)
        height_report["vacated_cells_laid"] = lay_vacated(by_texel, vacated_cells(rooms, solve_spaces, spaces_source.get("realised", {})), room_cells,
                                                          lambda c: cell_texels(c[0], c[1], box, texels), lambda t: land_without[texel_index(t)], SEAT_LIMIT)
        rooms_height = {}
        for (i, j), values in by_texel.items():
            rooms_height[j * width + i] = sum(values) / len(values)
        return rooms_height, corridor_water

    def blended(rooms_height):
        return blend(prior, rooms_height, width, rows, heights["blend_rooms"] * texels, keep=0.7 ** (1.0 / texels),
                     near=heights.get("follow_rooms", 1) * texels, near_keep=heights.get("follow_share", 0.97) ** (1.0 / texels))

    mark("solve")
    (ctx.heights, ctx.curve, ctx.prior, ctx.shaping, ctx.body, ctx.left_out, ctx.in_spaces, ctx.layer, ctx.story,
     ctx.id_of_key, ctx.height, ctx.neighbours, ctx.height_report, ctx.solve, ctx.texels, ctx.width, ctx.rows, ctx.spaces, ctx.laid,
     ctx.blended) = (
        heights, curve, prior, shaping, body, left_out, in_spaces, layer, story, id_of_key, height, neighbours,
        height_report, solve, texels, width, rows, spaces, laid, blended)


def fall_cells_of(args):
    """The client's fall cells (bake_facts.gd's `fall_cells`, bake/falls.py) from the settle input, empty without one."""
    if not getattr(args, "settle", None):
        return []
    with open(args.settle) as handle:
        return json.load(handle).get("fall_cells") or []


def land_stage(ctx):
    """The coarse land: the areas' land, the ground and the classes, the rivers carved, the hand's summits, the coast, the seats
    and the rivers let down."""
    (started, recipe, gis_root, rooms, spaces, arda, fit_report, box, grid, heights, prior, shaping, body, left_out, layer,
     height, height_report, solve, texels, width, rows, laid, blended, mark) = (
        ctx.started, ctx.recipe, ctx.gis_root, ctx.rooms, ctx.spaces, ctx.arda, ctx.fit_report, ctx.box, ctx.grid, ctx.heights,
        ctx.prior, ctx.shaping, ctx.body, ctx.left_out, ctx.layer, ctx.height, ctx.height_report, ctx.solve, ctx.texels, ctx.width,
        ctx.rows, ctx.laid, ctx.blended, ctx.mark)
    area_reports = dict(solve["areas"])
    if not layer["surface"]:
        rooms_height, corridor_water = laid(height, height_report)
        surface = blended(rooms_height)
    else:
        # The land of the surface areas (area_land()). Everything outside their regions is the land of the rooms'
        # heights before the layer solved the areas again, made by the same steps as ever: the same bytes with
        # the layer and without it.
        before = dict(height)
        before.update(solve["first"])
        old_rooms, _ = laid(before, {})
        surface = blended(old_rooms)
        rooms_height, corridor_water = laid(height, height_report)
        fixed = dict(rooms_height)
        for index, value in collar_texels(rooms_height, blended(rooms_height), width, rows, heights.get("follow_rooms", 1) * texels).items():
            fixed.setdefault(index, value)
        changed = {index for index in set(old_rooms) | set(rooms_height)
                   if index not in old_rooms or index not in rooms_height or abs(old_rooms[index] - rooms_height[index]) > CHANGED_TEXEL}
        # Every changed texel to the area whose rooms moved it (changed_by_area()), not all to the first area.
        owned = {}
        for room_id, name in sorted(solve["owner"].items(), key=lambda kv: int(kv[0])):
            room = rooms[room_id]
            if room_id in height and room_id in body and room_id not in left_out:
                for i, j in rect_texels(rect_of(room), box, texels):
                    owned.setdefault(j * width + i, name)
        changed_of = changed_by_area(changed, owned, [area["name"] for area in layer["surface"]], width, rows)
        pieces = land_pieces.of(ctx.args)
        for number, area in enumerate(layer["surface"]):
            seeds = set(changed_of[area["name"]])
            for room_id in sorted(area["mask"], key=int):
                room = rooms[room_id]
                if room_id in height and room_id in body and room["terrain"] in shaping and room_id not in left_out:
                    seeds.update(j * width + i for i, j in rect_texels(rect_of(room), box, texels))
            summits = None
            relief = area.get("relief") if area["settings"]["prior"] == "relief" else None
            if relief and area["settings"]["relief_land"]:
                # Round 3: the heightmap's shape in the reading's frame, its summits sited where there is room for
                # a mountain and joined into ridges (relief_land()). Only the rooms themselves are fixed.
                frame = [(rooms[i]["x"], rooms[i]["y"], pair[0], pair[1]) for i, pair in sorted(relief["frame"].items(), key=lambda kv: int(kv[0]))
                         if i in height and i in body and i not in left_out]
                water_cells = {(rooms[i]["x"], rooms[i]["y"]) for i in height if rooms[i]["terrain"] in WATERY} | set(corridor_water)
                cue_rows = [{"at": cue["at"], "height": cue["height"], "kind": cue["kind"],
                             "room": (rooms[cue["room_id"]]["x"], rooms[cue["room_id"]]["y"], height[cue["room_id"]])}
                            for cue in relief["cues"] if cue.get("room_id") in height]
                surface, region, change, summits = relief_land_kept(pieces, area["name"], surface, prior, rooms_height, seeds, width, rows, texels, area["settings"],
                                                               frame, cue_rows, box, water_cells)
            else:
                surface, region, change = area_land(surface, prior, fixed, seeds, width, rows, texels, area["settings"])
            if area["settings"].get("drops"):
                surface, dropped = drop_land(surface, area["settings"]["drops"], rooms, height, rooms_height, box, texels, width, rows)
                area_reports.setdefault(area["name"], {})["drops"] = dropped
            if area["settings"].get("raises"):
                surface, lifted = raise_land(surface, area["settings"]["raises"], rooms, height, rooms_height, box, texels, width, rows,
                                             falls=fall_cells_of(ctx.args))
                area_reports.setdefault(area["name"], {})["raises"] = lifted
            if relief and not area["settings"]["relief_land"]:
                # The reading's summits beside rooms, in the heightmap's own shape. A room's texels are never
                # moved; the texels right beside a room take half.
                beside = {}
                for index in rooms_height:
                    i, j = index % width, index // width
                    for ni, nj in ((i - 1, j), (i + 1, j), (i, j - 1), (i, j + 1)):
                        if 0 <= ni < width and 0 <= nj < rows and nj * width + ni not in rooms_height:
                            beside[nj * width + ni] = 0.5
                summits = raise_summits(surface, prior, rooms_height, beside, set(region), area["relief"]["cues"], box, width, rows,
                                        texels, area["settings"])
            # What may differ from the land without the layer: the region, and a cell round it (the rivers'
            # carving reads two texels round each texel).
            cells = set()
            for index in region:
                x, y = box["west"] + (index % width) // texels, box["north"] - (index // width) // texels
                cells.update((x + dx, y + dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1))
            area_reports[area["name"]]["land"] = {
                "texels": len(region), "last_change": round(change, 4), "cells": len(cells),
                "box": [min(c[0] for c in cells), max(c[0] for c in cells), min(c[1] for c in cells), max(c[1] for c in cells)] if cells else [],
                "rows": texel_runs(cells)}
            if summits is not None:
                if "scarps" in summits:
                    # Round 8: the land's scarps, counted beside the land's own numbers.
                    area_reports[area["name"]]["land"]["scarps"] = summits.pop("scarps")
                area_reports[area["name"]]["land"]["summits"] = summits
            log("  the land of %s: %d texels in %d cells (%.0fs)" % (area["name"], len(region), len(cells), time.time() - started))
        if pieces is not None:
            pieces.done(log)
    per_room = box["ground_texels_per_room"]
    # Beyond the ME-DEM grid lies the sea: the deep sea's colour (the DEM's corner, in its blanked frame), no forest, marsh or road, and water (its height is
    # the DEM's 0, the sea's level). (made in fit_stage, bake/arda_cache.py: to_mume() of arda_pictures()'s ground and arda_classes()' masks)
    ground_mume, masks = arda["ground_mume"], arda["masks"]
    ctx.far_blue = arda_rivers.far_blue(masks[2])      # (the far rivers' own blue, before the rooms' water: the planes tiles keep it, FIX.372)
    # A gap between two water rooms is river.
    river = masks[2].load()
    for x, y in corridor_water:
        i, j = (x - box["west"]) * per_room, (box["north"] - y) * per_room
        for dj in range(per_room):
            for di in range(per_room):
                if 0 <= i + di < masks[2].size[0] and 0 <= j + dj < masks[2].size[1]:
                    river[i + di, j + dj] = max(river[i + di, j + dj], land_codecs.WATER_RIVER)
    height_report["footprint_classes_cleared"] = clear_footprint_classes(masks, spaces, rooms, box, per_room)
    hand_courses = read_hand_rivers()       # the hand's courses, water with no room in it: an open end run on into its far river (bake/course_joins.py), painted as river, carved
    height_report["course_joins"] = course_joins.join_ends(hand_courses, ctx.far_blue, horns.rooms_of(rooms), box, per_room)
    river_mask = masks[2].load()
    for i, j in [(i, j) for c in hand_courses for i, j, _ in course_texels(c, box, per_room) if 0 <= i < masks[2].size[0] and 0 <= j < masks[2].size[1]]:
        river_mask[i, j] = max(river_mask[i, j], land_codecs.WATER_RIVER)
    if hand_courses:    # the ground's river colour at the courses' coverage: a smooth edge, not a block per texel
        ground_mume, masks[2] = arda_rivers.paint_hand(ground_mume, masks[2], hand_courses, box, per_room, recipe["palette"]["river"])
    classes = Image.merge("RGBA", masks)
    surface, carved = carve_rivers(surface, width, rows, masks[2], heights.get("river_below", 0.4), heights.get("river_deepest", 6.0))
    height_report["river_texels_carved"], height_report["river_sides_let_down"] = carved, valleys.carve_sides(surface, width, rows, ctx.far_blue, horns.rooms_of(rooms), texels, box)  # (gentle banks: FIX.372)
    if hand_courses:
        height_report["hand_rivers"] = {"courses": [c["id"] for c in hand_courses], "texels_let_down": level_hand_rivers(surface, hand_courses, box, texels, width, rows)}
    # The hand's summits and horns (land_hand.json; bake/horns.py, FEAT.227 Ridges B: the horns stand over their own land): land with no room in it, laid in the coarse land before the rooms and their bands.
    hand_horns, room_cells = horns.read_hand_horns(), horns.rooms_of(rooms, left_out)
    if (hand_summits := read_hand_summits()):
        height_report["hand_summits"] = {"summits": [c["id"] for c in hand_summits], "texels_raised": stamp_hand_summits(surface, hand_summits, box, texels, width, rows, room_cells)}
    height_report["hand_horns"] = horns.lay_flat(surface, rows, width, box, texels, hand_horns, height, room_cells, horns.places_of(rooms, left_out))
    # The coast's hand layer (bake.json `coast.carve`): the sea brought to the rooms of the sea it does not reach.
    coast_spec = recipe.get("coast") or {}
    if coast_spec.get("carve"):
        if per_room != texels:
            sys.exit("the coast's carving needs the ground and the heights at the same texels a cell")
        protected = set()
        for room_id, room in rooms.items():
            if room["z"] == 0 and room_id not in left_out and room["terrain"] not in WATERY:
                protected.update(rect_texels(rect_of(room), box, texels))
        for space in spaces.values():
            for x, y in space["footprint"]:
                protected.update(cell_texels(x, y, box, texels))
        fit_report.setdefault("coast", {})["carved"] = carve_coast(
            coast_spec["carve"], rooms, box, texels, masks, ground_mume, surface, rooms_height, protected, coast_spec.get("carve_outline", {}))
        classes = Image.merge("RGBA", masks)
        log("  the coast carved at %d rooms of the sea (%d texels)" % (
            sum(1 for row in fit_report["coast"]["carved"] if row.get("carved_texels")),
            sum(row.get("carved_texels", 0) for row in fit_report["coast"]["carved"])))
    # The rivers on the land that ships. A room's land is the mean of its cell's texels, as float16, as the client
    # reads it (WorldSurface.height_at()), and that is not always the solve's height: Arda's painted rivers are cut into the texels under
    # MUME's own (carve_rivers(), 0.4 and more, a texel at a time), a river room drawn in its bridge's cell shares the cell with the bridge, a
    # room built or dug stands flat with its group. So the last word is said on the land itself: from the springs down, a cell of the
    # channel that stands over the cell upstream of it is let down to it, all its texels by as much.
    # Hand seats (heights.seats; Above the Clouds 38006 beside the peak of Zirakzigil): a room of the world that the solve leaves out (a patch drawn away from the main body) but the client stands flat with its group at the land of
    # its way in, the room `level_of` names: its cell is laid at that room's cell's land, so that the client finds the
    # land under it where it stands and need not settle it. Listed rooms only, never a rule.
    seated = []
    for entry in heights.get("seats", []):
        room, other = rooms.get(str(entry.get("room"))), rooms.get(str(entry.get("level_of")))
        if room is None or other is None:
            seated.append({"room": str(entry.get("room")), "skipped": "no such room"})
            continue
        source = cell_texels_of(other["x"], other["y"], box, texels, width)
        # As a float16 holds it: the client lays the group at the mean it reads and draws it truncated to the
        # land's float16, so a level between two of them (0.125 apart up here) would be drawn off it.
        level = struct.unpack("<e", struct.pack("<e", sum(surface[index] for index in source) / len(source)))[0]
        for index in cell_texels_of(room["x"], room["y"], box, texels, width):
            surface[index] = level
        seated.append({"room": str(entry["room"]), "level_of": str(entry["level_of"]), "cell": [room["x"], room["y"]], "level": round(level, 3)})
    if seated:
        height_report["seats"] = seated
    as_shipped = struct.Struct("<%de" % len(surface))
    surface = list(as_shipped.unpack(as_shipped.pack(*surface)))
    one = struct.Struct("<e")

    texels_of, land_at = room_land(surface, box, texels, width)

    order, _ = flow_order(solve["flows"])
    upstream = collections.defaultdict(list)
    for up, down in solve["flows"]:
        upstream[down].append(up)
    let_down = {}
    for i in order:
        for up in upstream[i]:
            rise = land_at(rooms[i]) - land_at(rooms[up])
            if rise > 0.0:
                for index in texels_of(rooms[i]):
                    surface[index] = one.unpack(one.pack(surface[index] - rise))[0]
                cell = (rooms[i]["x"], rooms[i]["y"])
                let_down[cell] = let_down.get(cell, 0.0) + rise
    rising = []
    for up, down in solve["flagged"]:
        rise = land_at(rooms[down]) - land_at(rooms[up])
        if rise > RIVER_TOLERANCE:
            rising.append({"from": up, "to": down, "names": [rooms[up]["name"], rooms[down]["name"]], "by": round(rise, 3),
                           "cells": [[rooms[up]["x"], rooms[up]["y"]], [rooms[down]["x"], rooms[down]["y"]]],
                           "solve": [round(height[up], 3), round(height[down], 3)]})
    cuts = sorted(let_down.values())
    height_report["rivers"]["on_the_land"] = {
        "what": "MMapper's FLOW exits read on the land as shipped (the mean of each room's cell, float16), after the "
                "cells of the channel that stood over the cell upstream of them were let down to it: how many exits "
                "still lead to a room standing higher by more than the tolerance, each listed",
        "flow_exits": len(solve["flagged"]), "tolerance": RIVER_TOLERANCE,
        "cells_let_down": {"cells": len(cuts), "over_0.3": sum(1 for v in cuts if v > 0.3), "over_1": sum(1 for v in cuts if v > 1.0),
                           "median": round(cuts[len(cuts) // 2], 3) if cuts else 0, "max": round(cuts[-1], 3) if cuts else 0},
        "rising": sorted(rising, key=lambda row: -row["by"])}
    mark("land")
    (ctx.area_reports, ctx.surface, ctx.rooms_height, ctx.ground_mume, ctx.masks, ctx.classes, ctx.hand_courses, ctx.hand_summits,
     ctx.per_room) = (
        area_reports, surface, rooms_height, ground_mume, masks, classes, hand_courses, hand_summits, per_room)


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
    elif os.path.exists(args.edges):
        coarse_ridges, _ = call_cache.coarse_plan(args.map, args.edges, {str(i): v for i, v in height.items() if isinstance(v, (int, float))}, hand_layers.OVERLAYS, args.out, args.desolation_of)
        land_extras["ridges"] = list(land_extras["ridges"]) + coarse_ridges; log("  coarse bodies: %d land records" % len(coarse_ridges))
    else: log("  warning: no %s (tools/edges_bake.sh): no coarse bodies" % args.edges)  # noqa: E701
    clock.lap("land_extras, coarse_bodies")
    # the open-water sides (bake/open_sides.py hand_open_sides()); the rooms of the sea (FIX.271): their water stands at the sea's level, the
    # height of ME-DEM's sea (lift_of(0), the height curve's first point), with the water joined to it under that level (water_bake.sea_reaches())
    open_sides, sea_rooms = hand_open_sides()
    sea_level = float(heights["height_curve"][0][1])
    solved = {"hand": not args.story_shifts_only, "mode": "off" if args.story_shifts_only else args.surface, "workers": args.surface_workers or configured_workers(), "dump": args.surface_dump, "cache": args.surface_cache, "resume": None if args.story_shifts_only else getattr(args, "surface_resume", None), "floors_only": floors_only, "land_extras": land_extras, "tile_keep": tile_keep.tile_keep_of(args),
              "edges": args.edges, "summits": hand_summits, "rivers": hand_courses, "open_sides": open_sides, "sea_rooms": sea_rooms, "sea_level": sea_level, "sea_cliffs": sorted([r, sd] for r, sd in side_hand.sea_cliffs(args.map)),
              "statements": args.statements, "house_rooms": sorted(solve["house_rooms"]), "bed_floors": {b: row["floor"] for b, row in (solve.get("beds") or {}).items()},
              **landform_field.canyon_inputs(landform_field.load(args.out)), "statement_edges": (story or {}).get("statement_edges") or [], "unions": (story or {}).get("unions") or [],
              "steps": [(u, l, e["need"]) for (u, l), e in ((story or {}).get("needs") or {}).items()],
              "entrances": surface_entrances(spaces), "land_cells": land_cells(spaces),
              "falls": water_falls.bake_water_falls(rooms, id_of_key if id_of_key is not None else overlay_ids(rooms, args.map)),
              "ledges": read_ledges(args.ledges),
              "land_rooms": {i: e for i, e in (spaces_source.get("land_rooms") or {}).items() if int((spaces_source.get("realised") or {}).get(i, (0, 0, 0, 0, 1))[4]) == 0},
              "miniatures": surface_resume.miniatures_of(spaces), "levels": {"rooms": spaces_source.get("levels") or {}, "spaces": spaces_source.get("space_levels") or {}}}  # FIX.330: a miniature is one terrace; FIX.366: the rooms' offsets from their space's ground, how each space stands
    fine, fine_rooms, fine_overlaps, fine_report, fine_extra = fine_stage(rooms, height, rooms_height, surface, water, in_spaces, spaces_source.get("realised", {}), box, texels,
                                                                          width, rows, float(heights.get("detail", 1.0)), args.settle, solve["flows"], solved)
    log("  the fine grid: %d rooms stamped, %d overlaps (%.0fs)" % (fine_report["rooms"], len(fine_overlaps), time.time() - started)); clock.lap("fine_stage (stamp, surface)")  # noqa: E702
    mark("fine_field")
    finished = story_finish(dict(story, storeys={}) if floors_only else story, rooms, fine, fine_rooms, box, fine_extra["fixed"]) if story else None
    if not args.story_shifts_only and os.path.exists(os.path.join(args.out, "edges.json.gz")):     # P1.4, FIX.411: the side plan on heights.json's floors (a story pass reads none; kept by its inputs: bake/call_cache.py)
        log("  side compose: %s" % stage_clocks.timed(log, "fine_field_stage", "side_compose.extras", call_cache.side_plan, args.map, os.path.join(args.out, "edges.json.gz"), drawn_floors(side_rows := house_solve.without(story_rows(fine_rooms, story, finished, miniature_levels.off_storey_rows(spaces_source.get("realised") or {}, spaces_source.get("levels") or {}, lambda east, north: ground_at(fine, box, east, north), fine_rooms, under_water_of(rooms, in_spaces, spaces_source.get("realised") or {}))), solve["house_rooms"]), spaces_source.get("levels"), fine_extra["fixed"]), hand_layers.OVERLAYS, args.out, {k: v["landform"] for k, v in ((solve or {}).get("landform") or {}).items()}, off_land(side_rows), args.desolation_of).splitlines()[2])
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
    # The portals' doors on the land (bake/doors.py): each door's threshold at its room's floor, the last thing done to the grid here (the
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
    # A room of water whose water is a reach (bake/water_bake.py) runs at the reach's level, over its bed: that is what must not rise.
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
        document = {"schema": 1, "made": datetime.date.today().isoformat(), "tool": "tools/world_bake.py",
                   "what": "SPEC docs/tasks/archive/height-field/SPEC.md sections 3 and 4: per stamped room of the world frame on storey 0, "
                           "its floor, its four sides' kinds in the order n, e, s, w (F flat, S slope, T steep, C cliff), the points of "
                           "its flat core [i0, i1, j0, j1] (half open, of height_fine.bin) and the band widths [n, e, s, w]; "
                           "overlaps: [smaller, larger] rects that share points, the smaller wins; fixed: the floors of rooms the grid does not "
                           "hold (a bridge's deck, settle_surface()), {room: {floor, kind, water (a deck that is its river's own cell: "
                           "the water under it)}}; a room of water's floor is its reach's level (water.json), written by water_verdict.levels(); a row with `bed` (a negative id, no room of the map) is an AWAY gem's bed as the solve placed it (bake/gem_nodes.py).",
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
    # the stages' seconds are the run's, not the bake's (BAKE.3 step 3): said in the bake's log, kept out of the committed world.json
    log(stage_clocks.stages_line(stage_marks))
    world = {
        "schema": 1,
        "made": datetime.date.today().isoformat(),
        "tool": "tools/world_bake.py",
        "recipe": "data/world/bake.json",
        # The map by sha256 too (FEAT.47): tools/store.sh pull places the store's map of this sha256, run.sh warns on another.
        "map": {"file": os.path.basename(args.map), "rooms": len(rooms), "sha1": sha1_of(args.map), "sha256": sha256_of(args.map),
                "bytes": os.path.getsize(args.map)},
        # Where the spaces and moves the land was baked under came from: found.json's header (the map's sha256, the
        # rules' hash, the layers' hashes and the bake's stamp) so that a stale land shows; else a file (--spaces).
        "found": spaces_source.get("found"),
        "spaces_from": spaces_source.get("from", ""),
        "sources": {key: {k: v for k, v in value.items() if k != "path"} for key, value in recipe["sources"].items() if isinstance(value, dict)},
        "box": {k: box[k] for k in ("west", "east", "south", "north")},
        "height": {"file": "height.bin", "width": width, "height": rows, "format": "float16 little-endian, deflated",
                   "row_order": "north to south", "texels_per_room": texels, "units": "world units above the sea",
                   "min": round(values[0], 2), "max": round(values[-1], 2), "curve": curve,
                   # derived from the fine grid, which holds the land's own detail and the mountains (bake/mountain.py): the far land
                   # draws it as it is, with no noise of its own (WorldSurface.bind())
                   "detail_baked": True},
        "height_fine": {"file": "height_fine.bin", "width": fine.shape[1], "height": fine.shape[0], "points_per_cell": FINE,
                        "format": "float16 little-endian", "codec": codec, "row_order": "north to south",
                        "units": "world units above the sea", "min": round(fine_values[0], 3), "max": round(fine_values[1], 3),
                        "sha256": fine_sha, "bytes": fine_size},
        "doors": {"what": "the portals' doors (bake/doors.py doors_of()): each threshold lies at its room's floor (doors.hold()), which "
                          "world_bake.py --verify reads back (doors.faults())", "list": door_list, "held": door_report},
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
    # The ledges the notch was cut for, shipped beside the grid (fix10 round 4): the client draws exactly these and plans none
    # (WorldSurface.ledges, GroundWays.between()); a bake without --ledges ships none, and the client then draws a ladder up those faces.
    # `planned` (null without --ledges) and `left_to_ladders` say why `count` may be short of what the planner found: --verify holds
    # count + left_to_ladders == planned and no planned ledges shipping none (bake/verify.py ledge_faults()).
    shipped = read_ledges(args.ledges)
    planned = len(planned_ledges(args.ledges)) if args.ledges else None
    world["ledges"] = {"file": "ledges.json", "count": len(shipped), "planned": planned,
                       "left_to_ladders": (planned - len(shipped)) if planned is not None else 0,
                       "why_left": "a stretch between two lane points steeper than a lane (bake/hand.py read_ledges())",
                       "from": "bake/steps/ledge_input.gd on the land before the notch (two-stage release)" if args.ledges else
                               "no --ledges: none planned, the client draws a ladder up those faces"}
    with open(os.path.join(args.out, "ledges.json"), "w") as handle:
        json.dump({"schema": 1, "tool": "tools/world_bake.py", "what": "the ledges' courses (world units: x east, y up, z south) the bake notched "
                   "under their lanes; the client draws these", "ledges": shipped}, handle, ensure_ascii=False)
        handle.write("\n")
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
    faults, held = statement_faults(args.out)
    log("  the hand's statements in the world written: %d held, %d NOT HELD %s" % (len(held), len(faults), faults) if faults else
        "  the hand's statements in the world written: all %d held" % len(held))


def planes_stage(ctx):
    """The sites (bake/sites.py), the planes-and-faces stage on the world written (--planes-faces), and readings_sides.json again after a release bake."""
    args, planes_dump, rooms, spaces, solve = ctx.args, ctx.planes_dump, ctx.rooms, ctx.spaces, ctx.solve
    from bake import sites as site_step, play_zones, room_floors; site_step.write(args.map, args.edges, args.out, log); play_zones.write(args.out, log); room_floors.write(args.map, args.edges, args.out, log)   # noqa: E702  the site per space (FEAT.224), before the land and sides read it; the play zones (FEAT.268); the floors the rooms' words state (B9, FIX.444)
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
        from bake.planes_guard import failures
        message = failures(report)
        if message:
            log(message)
            sys.exit(message)
        # the stage changed the floors: the FLOW exits that still rise read again on the world as shipped (the retired world_surface_smoke)
        rising = relist_rising(args.out, solve["flagged"], rooms)
        log("  the rivers after the planes and faces: %d of %d FLOW exits rise by more than %.2f (the most %.2f)" % (
            len(rising), len(solve["flagged"]), RIVER_TOLERANCE, max([r["by"] for r in rising] or [0.0])))
    paint = (lambda: paint_after_planes(args, planes_dump)) if planes_dump and os.path.exists(planes_dump) and ctx.fine_extra.get("surface") else None
    cover = lambda: stage_clocks.cover_map(args.out, args.map, log)  # noqa: E731 FEAT.290; FEAT.67 P1.5: T0-T8 stop the bake (not in --lean-land stage 1)
    book = (ctx.finished or {}).get("receipts")      # FIX.832: the story's receipt book; the side stage answers the hand lines' sides in it
    ran = stage_clocks.after_planes(planes_clock, args.lean_land, paint, lambda: (side_pieces.after_planes(args.map, args.out, hand_layers.OVERLAYS, log, book, bool(getattr(args, "tile_pieces", None))), cave_shell.in_bake(args.out, args.map, log)), cover,
                                    lambda: vertical_ways_after_planes(args.out, rooms, args.ways))
    if book is not None and "side_pieces.after_planes" in ran:
        hand_receipts.write(args.out, book)      # the one book again, now with the side lines (written first after the story, write_fine)
    log(planes_clock.line("after the planes stage"))
    if os.path.realpath(args.out) == os.path.realpath(os.path.join(PROJECT, "data", "world")):
        rebuild_readings_sides(args.map)


def vertical_ways_after_planes(out, rooms, given=None):
    """The way records (FIX.795: bake/steps/bake_ways.gd's `--ways FILE`) taken into OUT (bake/way_records.py take_in()); the cave shell then
    cuts and seats its rooms' ways from them. Imported here, so its code is the planes stage's."""
    from bake import way_records
    return way_records.take_in(out, given, log)


def paint_after_planes(args, planes_dump):
    """paint.bin and paint_ways.bin on the final plates and corridors.bin on the final land (bake/paint_stage.py, BAKE.3 step 2b), in a fresh
    process as the planes stage runs: the last thing done to the world folder, after the planes stage (or straight after the write stage with
    --planes-faces off). The write stage wrote paint_classes.bin alone."""
    import subprocess
    sys.stdout.flush()
    sys.stderr.flush()
    store = ["--tiles-store", "paint." + args.tile_pieces] if getattr(args, "tile_pieces", None) else []     # FEAT.517 (bake/paint_tiles.py)
    subprocess.run([sys.executable, os.path.join(PROJECT, "bake", "paint_stage.py"), args.out, "--inputs", planes_dump] + store, check=True)


STAGES = (read_stage, fit_stage, solve_stage, land_stage, fine_field_stage, write_stage, planes_stage)


def rebuild_readings_sides(map_path):
    """The release bake's last step: the generated layer data/overlays/readings_sides.json built again on the land just shipped
    (tools/readings_sides.py build(): its rock and cliff sides follow the baked land's steps), so that no release bake lands with the
    layer of the land before (tests/test_readings_sides.py OnTheShippedLand)."""
    from bake import readings_sides
    rooms_, report_ = readings_sides.build(map_path)
    with open(readings_sides.LAYER, "w", encoding="utf-8") as handle:
        json.dump(readings_sides.layer(rooms_, report_), handle, ensure_ascii=False, indent=1, sort_keys=True)
        handle.write("\n")
    log("  readings_sides.json built again on the shipped land: %d rooms" % len(rooms_))


if __name__ == "__main__":
    # a deterministic bake: string hashing pinned (surface_bake.pin_hash_seed())
    if os.environ.get("PYTHONHASHSEED") != "0":
        os.environ["PYTHONHASHSEED"] = "0"
        os.execv(sys.executable, [sys.executable] + sys.argv)
    sys.exit(main())
