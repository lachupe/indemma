#!/usr/bin/env python3
import argparse
import os
import shutil
import sys
import time
from contextlib import closing

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from land_drawn_probe import far_key_near  # noqa: E402

from bake.far import far_levels, land_drawn, land_found, land_place  # noqa: E402
from bake.far import land_place_file as lpf  # noqa: E402
from bake.layout import baked_layout  # noqa: E402
from bake.shared import world_io  # noqa: E402
from bake.shared.store import Store  # noqa: E402


def say(text):
    print(text, flush=True)


def wanted_of(text):
    keys = []
    for part in text.replace(";", " ").split():
        x, s = part.split(",")
        keys.append((int(x), int(s)))
    if not keys:
        raise SystemExit("--tiles names no tile, as 13,4;14,4")
    return keys


def drawn_pieces(args, copy, wanted):
    handed = far_levels.Handed(world_io.WorldFolder(args.input_dir))
    pieces = far_levels.Pieces(args.input_dir, None)
    reads = far_levels.reads_of(handed, pieces, far_levels.picture_sums())
    with closing(Store(copy, create=False)) as source:
        near = far_levels.near_of(handed, reads, source, say)
    missing = [key for key in wanted if key not in near.tiles]
    if missing:
        raise SystemExit("not near tiles of this world: %s" % missing)
    corner, _units = far_levels.tile_place(wanted[0])
    far_key = far_key_near(far_levels.tiles_of(reads.land), corner)
    near.tiles = list(wanted)
    if near.found is not None:
        near.found.tiles = [key for key in near.found.tiles if key in wanted]
    near.minis = [mini for mini in near.minis if any(land_place.meeting(key, mini.corner, mini.size) for key in wanted)]
    folder = os.path.join(args.work, "draw")
    os.makedirs(folder, exist_ok=True)
    held = {}
    plain = far_levels.PlaceTiles.keep

    def keep(self, tile, data):
        held[tile] = data
        plain(self, tile, data)

    far_levels.PlaceTiles.keep = keep
    started = time.monotonic()
    try:
        far_levels.draw_step(reads, [far_key], far_levels.GodotDraw(args.input_dir, pieces.files, say), folder, None, say, near=near)
    finally:
        far_levels.PlaceTiles.keep = plain
    say("land place trial: %d tiles drawn in %.1f s" % (len(held), time.monotonic() - started))
    found = {land_place.key_of(name.removeprefix(land_found.PREFIX)): data for name, data in held.items() if name.startswith(land_found.PREFIX)}
    return {land_place.key_of(name): data for name, data in held.items() if not name.startswith(land_found.PREFIX)}, found


def main():
    parser = argparse.ArgumentParser(description="A partial land_place.0.bin .. land_place.3.bin: the near tiles named are drawn and written by 8n's own writer; the game shows only these and keeps the far levels elsewhere.")
    parser.add_argument("--in", dest="input_dir", required=True)
    parser.add_argument("--store", required=True)
    parser.add_argument("--work", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--tiles", required=True)
    parser.add_argument("--without-secret-pairs", action="store_true")
    args = parser.parse_args()
    wanted = wanted_of(args.tiles)
    os.makedirs(args.work, exist_ok=True)
    copy = os.path.join(args.work, "pieces.sqlite")
    shutil.copyfile(args.store, copy)
    os.environ["MUME_BAKE_STORE"] = copy
    pieces, founds = drawn_pieces(args, copy, wanted)
    if sorted(pieces) != sorted(wanted):
        raise SystemExit("drawn %s, wanted %s" % (sorted(pieces), sorted(wanted)))
    for key in sorted(pieces):
        drawn = land_drawn.unpack(pieces[key])
        sheer = 0.0 if drawn.sheer is None else float((drawn.sheer > 0).mean())
        say("land place trial: tile %s water %.3f any water %.3f snow %.3f bare rock %.3f sheer %.3f" % (
            key, *(float((drawn.facts[..., n] > 127).mean()) for n in range(4)), sheer))
    with closing(Store(copy, create=False)) as store:
        layout = baked_layout.plain(baked_layout.read(store.reader(), fields=("frames", "space_grounds"))["layout"])
        data = land_place.trial_file(store, layout, pieces, say, not args.without_secret_pairs, founds)
    os.makedirs(args.out, exist_ok=True)
    for name, part in zip(lpf.NAMES, data, strict=True):
        with open(os.path.join(args.out, name), "wb") as handle:
            handle.write(part)
    say("land place trial: %d tiles, %.2f MB -> %s" % (len(pieces), sum(len(part) for part in data) / 1e6, args.out))


if __name__ == "__main__":
    main()
