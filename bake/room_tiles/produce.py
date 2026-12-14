from __future__ import annotations

import argparse
import glob
import os
import subprocess
import sys
import time

from bake.room_tiles import kinds
from bake.shared import code_ran, game_file, manifest, paths
from bake.shared.store import Store, store_path

STEP = "room_tiles"
SHARDS_MOST = 3
POLL_S = 1.0


def shards_default():
    return max(1, min(SHARDS_MOST, int(paths.machine("GODOT_SLOTS", "1") or 1)))


def kept_stamps(store, code, data):
    """{room|family: stamp} of the families made by this code (kinds.code_key()) from these tables (code_ran.data_state() of
    manifest.step_data()): the producer redoes a family whose stamp is not among them. A table edit redoes every family."""
    with store.tx() as tx:
        held = tx.all(kinds.IN)
        payloads = {kind: set(tx.keys(kind)) for kind in (kinds.GROUND, kinds.TREES)}
    out = {}
    for key, value in held.items():
        kind, name = kinds.payload(key)
        if value.get("code") == code and value.get("data") == data and name in payloads[kind]:
            out[key] = value["stamp"]
    return out


def put_chunk(store, rooms, code, seen, data):
    produced = 0
    with store.tx() as tx:
        for room in rooms:
            for family, made in sorted(room["families"].items()):
                key = "%s|%s" % (room["id"], family)
                seen.add(key)
                tx.put(kinds.IN, key, {"stamp": made["stamp"], "code": code, "data": data, "frame": room["frame"], "storey": int(room["storey"]),
                                       "cell": [int(c) for c in room["cell"]], "overlay": bytes(room["overlay"]).hex(),
                                       "asks": [[int(a[0]), bool(a[1]), str(a[2]), str(a[3]), str(a[4])] for a in room["asks"]]}, STEP)
                if "emit" in made:
                    kind, name = kinds.payload(key)
                    tx.put_bytes(kind, name, bytes(made["emit"]), STEP)
                    produced += 1
    return produced


def take_chunks(store, folder, code, seen, data):
    produced = 0
    for path in sorted(glob.glob(os.path.join(folder, "shard_*.emit"))):
        with open(path, "rb") as handle:
            rooms = game_file.decode(handle.read())
        produced += put_chunk(store, rooms, code, seen, data)
        os.remove(path)
    return produced


def sweep(store, seen):
    with store.tx() as tx:
        gone = [key for key in tx.keys(kinds.IN) if key not in seen]
        for key in gone:
            tx.remove(kinds.IN, key, STEP)
            kind, name = kinds.payload(key)
            if tx.get_bytes(kind, name) is not None:
                tx.remove(kind, name, STEP)
    return gone


def shard_command(map_path, folder, stamps, shard, shards):
    return ["tools/godot_slot.sh", "./run.sh", "--headless", "--script", "res://" + kinds.HARNESS, "--", "--map=%s" % map_path,
            "--out=%s" % folder, "--stamps=%s" % stamps, "--shard=%d/%d" % (shard, shards)]


def run(world, map_path, shards, store, say=print):
    began = time.time()
    stamp = kinds.code_stamp()
    code = kinds.code_key(stamp)
    data = code_ran.data_state(manifest.step_data(STEP))
    seen, produced = set(), 0
    with paths.handover(STEP) as folder:
        stamps = os.path.join(folder, "stamps.var")
        kept = kept_stamps(store, code, data)
        with open(stamps, "wb") as handle:
            handle.write(game_file.encode(kept, native=True))
        env = dict(os.environ, MUME_WORLD_FINE=os.path.realpath(world))
        runs = []
        for shard in range(shards):
            log = open(os.path.join(folder, "shard_%d.log" % shard), "w")
            runs.append((shard, subprocess.Popen(shard_command(map_path, folder, stamps, shard, shards), cwd=manifest.PROJECT, env=env,
                                                 stdout=log, stderr=subprocess.STDOUT), log))
        while any(run.poll() is None for _, run, _ in runs):
            produced += take_chunks(store, folder, code, seen, data)
            time.sleep(POLL_S)
        produced += take_chunks(store, folder, code, seen, data)
        failed, dial = [], set()
        for shard, run, log in runs:
            log.close()
            with open(log.name, encoding="utf-8", errors="replace") as handle:
                lines = handle.read().splitlines()
            said = [line for line in lines if line.startswith("room_tiles: ")]
            say(said[-1] if said else "room_tiles: shard %d said nothing" % shard)
            dial_path = os.path.join(folder, "shard_%d.dial" % shard)
            if run.returncode != 0 or not os.path.exists(dial_path):
                failed.append("shard %d exited %d:\n  %s" % (shard, run.returncode, "\n  ".join(lines[-25:])))
                continue
            with open(dial_path) as handle:
                dial.add(handle.read().strip())
        if failed:
            say("room_tiles: the produced rooms are kept, a rerun produces the rest\n" + "\n".join(failed))
            raise SystemExit(1)
    if len(dial) != 1:
        raise SystemExit("room_tiles: the shards read different distance dials: %s" % sorted(dial))
    gone = sweep(store, seen)
    with store.tx() as tx:
        tx.put(kinds.FILE, "code", stamp, STEP)
        tx.put(kinds.FILE, "dial", dial.pop(), STEP)
    say("room tiles: %d room families seen, %d produced, %d gone, in %.0f s (%d shards, %d stamps kept)" % (
        len(seen), produced, len(gone), time.time() - began, shards, len(kept)))
    return produced


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.room_tiles.produce",
                                     description="The rooms' ground and trees produced by the game's producer into the piece store (8t).")
    parser.add_argument("world")
    parser.add_argument("--map", required=True)
    parser.add_argument("--shards", type=int, default=0)
    parser.add_argument("--store", default=None)
    args = parser.parse_args(argv)
    store = Store(args.store or store_path())
    try:
        run(args.world, args.map, args.shards or shards_default(), store)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
