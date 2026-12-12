"""The room tiles step (PERF.36): every drawn room's ground made by the game's own producer (src/shared/rooms: RoomFloor, GroundProducer)
in headless Godot shards over the release's world folder, then packed into `room_tiles.bin` in the folder OUT (rooms.py).

    python3 -m bake.room_tiles.step WORLD --map=MAP --out=DIR [--shards=N]

The game reads a stored room only while the producer's scripts are those the store names (its code stamp) and the room's input stamp
equals the one it gathers now (RoomTiles.sink_of()); every other room is produced as before."""
from __future__ import annotations

import argparse
import os
import subprocess
import sys
import tempfile
import time

from bake.shared import paths
from bake.room_tiles import rooms
from bake.tiles import pack

PROJECT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
HARNESS = "bake/room_tiles/produce.gd"
FILE = "room_tiles.bin"
SHARDS_MOST = 3


def shards_default():
    return max(1, min(SHARDS_MOST, int(paths.machine("GODOT_SLOTS", "1") or 1)))


def produce(world, map_path, shards, scratch, say=print):
    """The dump files of `shards` Godot runs over `world`; raises SystemExit naming the shard that failed."""
    env = dict(os.environ, MUME_WORLD_FINE=os.path.realpath(world))
    runs, outs = [], []
    for shard in range(shards):
        out = os.path.join(scratch, "rooms_%d.jsonl" % shard)
        log = open(os.path.join(scratch, "shard_%d.log" % shard), "w")
        command = ["tools/godot_slot.sh", "./run.sh", "--headless", "--script", "res://" + HARNESS, "--",
                   "--map=%s" % map_path, "--out=%s" % out, "--shard=%d/%d" % (shard, shards)]
        runs.append((shard, subprocess.Popen(command, cwd=PROJECT, env=env, stdout=log, stderr=subprocess.STDOUT), log))
        outs.append(out)
    failed = []
    for shard, run, log in runs:
        code = run.wait()
        log.close()
        with open(log.name, encoding="utf-8", errors="replace") as handle:
            lines = handle.read().splitlines()
        said = [line for line in lines if line.startswith("room_tiles: ")]
        say(said[-1] if said else "room_tiles: shard %d said nothing" % shard)
        if code != 0 or not os.path.exists(outs[shard]):
            failed.append("shard %d exited %d:\n  %s" % (shard, code, "\n  ".join(lines[-25:])))
    if failed:
        raise SystemExit("room_tiles: " + "\n".join(failed))
    return outs


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("world")
    parser.add_argument("--map", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--shards", type=int, default=0)
    args = parser.parse_args(argv)
    began = time.time()
    with tempfile.TemporaryDirectory(dir=paths.scratch()) as scratch:
        outs = produce(args.world, args.map, args.shards or shards_default(), scratch)
        produced = time.time()
        header, blob = rooms.pack_rooms(rooms.read_dumps(*outs))
    os.makedirs(args.out, exist_ok=True)
    target = os.path.join(args.out, FILE)
    pack.write_store(target, header, blob)
    print("room tiles: %d rooms, %d tiles, %d materials, %.1f MB; produced in %.0f s, packed in %.0f s" % (
        len(header["rooms"]), len(blob), len(header["materials"]), os.path.getsize(target) / 1e6, produced - began, time.time() - produced))
    return 0


if __name__ == "__main__":
    sys.exit(main())
