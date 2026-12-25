#!/usr/bin/env python3
import argparse
import dataclasses
import json
import os
import re
import shutil
import sys
import time
from contextlib import closing

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from bake.far import far_geometry as geo  # noqa: E402
from bake.far import far_levels, land_drawn, land_shown  # noqa: E402
from bake.shared import world_io  # noqa: E402
from bake.shared.store import Store  # noqa: E402


def counts_of(near, key):
    corner, units = far_levels.tile_place(key)
    window = near.points.window(*far_levels.near_window(corner, units))
    cuts, levels = window[1], window[3]
    roads = near.reads.grids["fields.roads"].cut(far_levels.cells_round(corner, units, 0.0))
    return {"road": int((roads[..., :3] > 0).any(-1).sum()), "water": int((levels != land_shown.DRY).sum()), "cliff": int((cuts > 0).sum()),
            "rooms": int(near.rooms(corner, units))}


def pick(near, wanted):
    if wanted:
        return tuple(int(part) for part in wanted.split(","))
    best, held = None, -1.0
    for key in near.tiles:
        counts = counts_of(near, key)
        score = min(counts["road"], counts["water"], counts["cliff"]) + 0.5 * counts["rooms"]
        if score > held:
            best, held = key, score
    return best


def far_key_near(keys, corner):
    best = None
    for key in keys:
        if key[0] != 0:
            continue
        level = far_levels.LEVELS[0]
        span = far_levels.span_of(level)
        centre = ((key[1] + 0.5) * span, (key[2] + 0.5) * span)
        away = (centre[0] - corner[0]) ** 2 + (centre[1] - corner[1]) ** 2
        if best is None or away < best[0]:
            best = (away, key)
    return best[1]


def old_far(store_path, name):
    with closing(Store(store_path, create=False)) as store:
        return store.reader().all_bytes("%s.tile" % far_levels.STEP).get(name)


def twin_check(folder, name, units, rooms, raw, say):
    plan = land_drawn.reduces(units, rooms)
    passes = {}
    for draw in land_drawn.draws(rooms):
        path = os.path.join(folder, "raw_%s_%s.bin" % (name, draw["name"]))
        side = int(round(units[0] / draw["texel"]))
        passes[draw["name"]] = np.fromfile(path, np.uint8).reshape(side, side, 4)
    twin = land_drawn.reduce_passes(passes, plan)
    gpu = land_drawn.split(raw, plan)
    worst = {}
    for row in plan:
        diff = np.abs(twin[row["name"]].astype(int) - gpu[row["name"]].astype(int))
        worst[row["name"]] = (int(diff.max()), round(float((diff > 1).mean()), 5))
    say("twin check, name: (max step, share over 1 step): %s" % json.dumps(worst))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--in", dest="input_dir", required=True)
    parser.add_argument("--store", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--work", required=True)
    parser.add_argument("--tile", default="")
    parser.add_argument("--list", action="store_true")
    parser.add_argument("--count", type=int, default=1)
    parser.add_argument("--cheap-from", type=int, default=99)
    args = parser.parse_args()
    def say(text):
        print(text, flush=True)

    os.makedirs(args.work, exist_ok=True)
    copy = os.path.join(args.work, "pieces.sqlite")
    started = time.monotonic()
    shutil.copyfile(args.store, copy)
    os.environ["MUME_BAKE_STORE"] = copy
    say("store copied in %.1f s" % (time.monotonic() - started))
    handed = far_levels.Handed(world_io.WorldFolder(args.input_dir))
    pieces = far_levels.Pieces(args.input_dir, None)
    reads = far_levels.reads_of(handed, pieces, far_levels.picture_sums())
    with closing(Store(copy, create=False)) as source:
        near = far_levels.near_of(handed, reads, source, say)
    if args.list:
        for key in near.tiles:
            say("tile %s %s" % (key, counts_of(near, key)))
        return
    key = pick(near, args.tile)
    corner, units = far_levels.tile_place(key)
    counts = counts_of(near, key)
    say("tile %s corner %s units %s %s" % (key, corner, units, counts))
    far_key = far_key_near(far_levels.tiles_of(reads.land), corner)
    name = far_levels.place_name(key)
    old = old_far(args.store, geo.tile_name(far_key))
    say("far tile %s, old piece %s bytes" % (far_key, "no" if old is None else len(old)))
    ranked = sorted((k for k in near.tiles if k != key), key=lambda k: -sum(min(v, 1) for v in counts_of(near, k).values()))
    near.tiles = [key] + ranked[:args.count - 1]
    cheap = {far_levels.place_name(k) for k in near.tiles[args.cheap_from:]}
    say("tiles drawn: %s; cheaper steps for %s" % (near.tiles, sorted(cheap)))
    near.minis = []
    folder = os.path.join(args.work, "draw")
    os.makedirs(folder, exist_ok=True)
    held = {}
    plain = far_levels.PlaceTiles.keep

    def keep(self, tile, data):
        held[tile] = data
        plain(self, tile, data)

    far_levels.PlaceTiles.keep = keep
    raw_seen = {}
    plain_reduce = land_drawn.reduce
    cheaper = dict(land_drawn.NEAR_PASS_TEXELS, N3=0.125, N4=0.125)
    usual = dict(land_drawn.NEAR_PASS_TEXELS)

    def reduce(raw, units_, rooms_):
        if not raw_seen:
            raw_seen["raw"], raw_seen["rooms"], raw_seen["units"] = bytes(raw), rooms_, units_
        return plain_reduce(raw, units_, rooms_)

    land_drawn.reduce = reduce
    place_row = far_levels.PlaceTiles.row

    def row(self, tile):
        land_drawn.NEAR_PASS_TEXELS = cheaper if tile in cheap else usual
        made = place_row(self, tile)
        made.spec["keep_raw"] = tile == name
        plan = land_drawn.NEAR_PASS_TEXELS
        inner = made.made

        def laid(raw):
            land_drawn.NEAR_PASS_TEXELS = plan
            try:
                return inner(raw)
            finally:
                land_drawn.NEAR_PASS_TEXELS = usual
        made = dataclasses.replace(made, made=laid)
        land_drawn.NEAR_PASS_TEXELS = usual
        return made

    far_levels.PlaceTiles.row = row
    started = time.monotonic()
    drawn = far_levels.draw_step(reads, [far_key], far_levels.GodotDraw(args.input_dir, pieces.files, say), folder, None, say, near=near)
    spent = time.monotonic() - started
    say("draw_step wall time %.1f s" % spent)
    new = drawn.get(far_key)
    say("far tile equal to before: %s (new %s bytes, old %s)" % (None if old is None or new is None else new == old, None if new is None else len(new), None if old is None else len(old)))
    if new is not None:
        os.makedirs(args.out, exist_ok=True)
        with open(os.path.join(args.out, "far_%s.bin" % "_".join(str(part) for part in far_key)), "wb") as handle:
            handle.write(new)
    for tile, data in held.items():
        say("place tile %s: finished file %d bytes" % (tile, len(data)))
        os.makedirs(args.out, exist_ok=True)
        with open(os.path.join(args.out, "land_drawn_%s.bin" % tile), "wb") as handle:
            handle.write(data)
    tiles = os.path.join(folder, "tiles")
    for path in sorted(os.listdir(tiles)):
        say("tiles/%s" % path)
    for root, _, names in os.walk(folder):
        for item in names:
            if item == "godot.log":
                os.makedirs(args.out, exist_ok=True)
                shutil.copyfile(os.path.join(root, item), os.path.join(args.out, "godot.log"))
                with open(os.path.join(root, item), errors="replace") as told:
                    for line in told:
                        if re.search(r"far_tiles:|ERROR|SCRIPT ERROR|shader", line, re.I):
                            say(line.rstrip())

    if raw_seen:
        try:
            twin_check(tiles, "place_" + name, raw_seen["units"], raw_seen["rooms"], raw_seen["raw"], say)
        except Exception as error:
            say("twin check failed: %r" % (error,))


if __name__ == "__main__":
    try:
        main()
    finally:
        for left in sys.argv:
            if left.startswith("--work="):
                shutil.rmtree(left.split("=", 1)[1], ignore_errors=True)
