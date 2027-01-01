"""Release step 5h: the heights of the rooms and the coarse land, the first half of the land.

Two trial passes, then the real one, each read, fit, solve and land (heights_pieces.PASSES). A trial pass ends at its rooms' floors, stamped by the function
step 5 stamps with (fine_stage.fine_stage(), the floors alone): what the land did to them (story.floor_shifts()) is what the next pass allows
for. The last trial's shifts are kept (bake/shared/story_cache.py). What step 5 and the later steps ask for goes into the bake store
(bake/land/heights_pieces.py) and the coarse ground into OUT/ground.bin; docs/current/bake-pipeline.md, "The heights and the land"."""
from __future__ import annotations

import argparse
import dataclasses
import os
import shutil
import sys
import time
from typing import Any

os.environ.setdefault("OMP_NUM_THREADS", "1")

import numpy as np  # noqa: E402
from PIL import Image  # noqa: E402

Image.MAX_IMAGE_PIXELS = None
from bake.shared import reads  # noqa: E402

if __name__ == "__main__":
    reads.start_process()
from bake.inputs import spaces as map_spaces  # noqa: E402
from bake.land import heights_pieces, landform_field  # noqa: E402
from bake.land.fine_stage import fine_stage  # noqa: E402
from bake.land.fit_stage import fit_stage  # noqa: E402
from bake.land.heights_report import report_lines  # noqa: E402
from bake.land.land_stage import land_stage  # noqa: E402
from bake.land.read_stage import read_stage, settle_of  # noqa: E402
from bake.land.solve_stage import solve_stage  # noqa: E402
from bake.land.story import floor_shifts, stamped_floors  # noqa: E402
from bake.room_rules import aloft_tree  # noqa: E402
from bake.shared import keys, stage_clocks, story_cache  # noqa: E402
from bake.shared import paths as store_paths
from bake.shared.common import log  # noqa: E402
from bake.surface import land_compile  # noqa: E402

STAGES = (read_stage, fit_stage, solve_stage, land_stage)


@dataclasses.dataclass
class Pass:
    """One pass: what its stages hand each other. `pass_name` names the pieces it keeps (None keeps none), `objects` the folder of the
    compiled landform objects, `story_shifts` what the land did to the floors in the pass before."""
    args: argparse.Namespace
    objects: str
    settle: Any
    pass_name: str | None = None
    story_shifts: dict | None = None
    initials: dict | None = None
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
    prior: Any = None
    shaping: Any = None
    body: Any = None
    left_out: Any = None
    in_spaces: Any = None
    layer: Any = None
    story: Any = None
    height: Any = None
    neighbours: Any = None
    height_report: Any = None
    solve: Any = None
    texels: Any = None
    width: Any = None
    rows: Any = None
    land_inputs: Any = None
    surface: Any = None
    rooms_height: Any = None
    ground_mume: Any = None
    masks: Any = None
    far_blue: Any = None
    classes: Any = None
    per_room: Any = None
    hand_courses: Any = None
    hand_summits: Any = None

    def mark(self, name):
        self.stage_marks.append((name, time.monotonic()))
        stage_clocks.note_mark(name)


def solved(args, objects, settle, pass_name, shifts, initials=None):
    """The Pass after its stages: the heights and the coarse land of `pass_name`, allowing for `shifts`."""
    one = Pass(args, objects, settle, pass_name, shifts, initials)
    for stage in STAGES:
        stage(one)
    return one


def trial(args, objects, settle, pass_name, shifts, initials):
    """A trial pass: {room: its floor minus its solved height}."""
    one = solved(args, objects, settle, pass_name, shifts, initials)
    off = sorted(set(one.story["storeys"]) & set(one.story["solved"]), key=int)
    if off:
        sys.exit("step 5h: rooms off storey 0 that the solve stood on the land, whose floors a trial pass cannot give: %s" % ", ".join(off[:12]))
    house_rooms = one.solve["house_rooms"]
    water = np.asarray(one.masks[2], np.float32).reshape(one.rows, one.width) / 255.0
    _fine, stamped, _overlaps, _report, extra, _surface = fine_stage(
        one.rooms, one.height, one.rooms_height, one.surface, water, one.in_spaces - house_rooms, one.spaces_source.get("realised", {}), one.box,
        one.texels, one.width, one.rows, float(one.heights.get("detail", 1.0)), settle, one.solve["flows"],
        {"hand": False, "floors_only": True, "house_rooms": sorted(house_rooms), "land_rooms": map_spaces.land_kept(one.spaces_source),
         "aloft": sorted(aloft_tree.found_aloft())})
    one.mark("floors")
    made = floor_shifts(one.story["solved"], stamped_floors(stamped, extra["fixed"]))
    log("  the story's shifts: %d rooms" % len(made))
    log(stage_clocks.stages_line(one.stage_marks, "of the pass %s" % pass_name))
    return made


def argument_parser():
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--map", default=store_paths.map_path(), help="the MMapper map (default: map.conf's)")
    parser.add_argument("--arda", default=None, help="folder with arda-dem/ and me-gis/ (default: store_paths.arda(), the store checkout's)")
    parser.add_argument("--out", required=True, help="the folder ground.bin is written into")
    return parser


def bake(args, objects):
    from bake.shared.store import Store
    log(stage_clocks.begun("of step 5h's start"))
    clock = stage_clocks.Laps()
    settle = settle_of(args.map)
    clock.lap("settle_of")
    log("  land objects: %s" % land_compile.compile_into(args.map, objects, settle, map_spaces.FOUND_PATH))
    clock.lap("land objects")
    named = {"map": args.map, "arda": args.arda or store_paths.arda()}
    initials = {}
    shifts = story_cache.kept_shifts(named, settle, landform_field.sums(objects), heights_pieces.TRIALS,
                                     lambda name, before: trial(args, objects, settle, name, before, initials), log)
    clock.lap("trial passes and their keys")
    last = solved(args, objects, settle, heights_pieces.REAL, shifts, initials)
    report_lines(last)
    last.mark("report")
    heights_pieces.write_ground(args.out, last.ground_mume)
    store = Store(store_paths.bake_store())
    try:
        with store.tx() as tx:
            gone = tx.retire(heights_pieces.RETIRED)
        moved = heights_pieces.put(store, heights_pieces.pieces_of(last, objects))
    finally:
        store.close()
    last.mark("handed over")
    log("  handed over: %d pieces changed, %d the same, %d gone; %d pieces of ended kinds removed" % (moved["changed"], moved["same"], moved["removed"], gone))
    log(stage_clocks.stages_line(last.stage_marks, "of the pass %s" % heights_pieces.REAL))
    clock.lap("real pass")
    log(clock.line("of step 5h's parts"))
    return 0


def main(argv=None):
    args = argument_parser().parse_args(argv)
    keys.require_map_lineage(args.map)
    objects = store_paths.scratch_dir("land-objects-")
    try:
        return bake(args, objects)
    finally:
        shutil.rmtree(objects, ignore_errors=True)


if __name__ == "__main__":
    if os.environ.get("PYTHONHASHSEED") != "0":
        os.environ["PYTHONHASHSEED"] = "0"
        os.execv(sys.executable, [sys.executable] + sys.orig_argv[1:])
    sys.exit(main())
