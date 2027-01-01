from __future__ import annotations

import argparse
import glob
import hashlib
import os
import subprocess
import sys
import time
from contextlib import nullcontext, suppress

import numpy as np

from bake.room_tiles import kinds, table_versions
from bake.shared import code_ran, dirty, game_file, keyed_table, manifest, paths, reads, step_record
from bake.shared.store import Store, canon, store_path
from bake.side_pieces import tile_pieces

STEP = "room_tiles"
SHARDS_MOST = 5
POLL_S = 1.0
STOP_S = 60.0
STARTED = "Godot Engine"


FACT = "room_fact"
ROW = "room_encoded"
FLOOR = "room_floor"
FEET = "shard_0.feet"
ORDER = "shard_0.order"
FEET_LIST = "feet"
SIDE_TILE = tile_pieces.KIND
INPUTS = (FACT, ROW, FLOOR, SIDE_TILE, "room", "exit")


def shape(fact):
    return hashlib.sha256(canon({key: value for key, value in fact.items() if key != "look"})).hexdigest()


def world_sums(world):
    files = step_record.input_sums()
    if files is None:
        files = {entry.name: reads.file_sha(entry.path) for entry in os.scandir(world)
                 if entry.name != kinds.OUT and entry.is_file()}
        files["data/world/features.json.gz"] = reads.file_sha(os.path.join(manifest.PROJECT, "data/world/features.json.gz"))
    return files


def proof(files, code, data):
    rooms = files.get("rooms.var", "none")
    files = {name: value for name, value in files.items() if name != "rooms.var"}
    global_key = hashlib.sha256(canon([code, data, files])).hexdigest()
    return global_key + ":" + rooms


def previous_row(tx, room):
    for family in kinds.FAMILIES:
        row = tx.get(kinds.IN, room + "|" + family)
        if row:
            return row
    return None


def select(tx, step, key):
    state = tx.step(step)
    before = state["code"] or ""
    if kinds.forced():
        return None, "explicit recalculation"
    if not before:
        return None, "first run or unfinished global pass"
    changes = tx.changed(INPUTS, state["seen"])
    facts = {name for kind, name in changes if kind == FACT}
    if any(kind == ROW and name not in facts for kind, name in changes):
        return None, "encoded room changed without a matching fact"
    changes = [(kind, name) for kind, name in changes if kind != ROW]
    if before.partition(":")[0] != key.partition(":")[0]:
        return None, "producer, tables or global world input changed"
    if not changes:
        if before != key:
            return None, "rooms file changed outside the room queue"
        return set(), "no input changed"
    rooms, tiles = set(), set()
    for kind, token in changes:
        if kind == SIDE_TILE:
            tiles.add(token)
            continue
        if kind == FLOOR:
            rooms.add(token)
            continue
        if kind != FACT:
            return None, kind + " changed"
        fact = tx.get(FACT, token)
        if fact is None:
            return None, "room removed"
        room = str(fact["id"])
        held = previous_row(tx, room)
        if held is None:
            if tx.changed_fields(FACT, token, state["seen"]) != {"look"}:
                return None, "no previous room tile or look-only history"
        elif held.get("key") != token or held.get("shape") != shape(fact):
            return None, "room membership or non-placement facts changed"
        rooms.add(room)
    readers = tx.readers(kinds.IN, rooms | tiles)
    rooms.update(key.split("|", 1)[0] for key in readers)
    return rooms, "room looks and their readers"


def sources(tx, room):
    key = room.get("key")
    if not key:
        return {}
    fact = tx.get(FACT, key)
    tiles = sorted(room.get("tiles", ()))
    result = {"key": key, "tiles": tiles, "reads": sorted(set(room["reads"]).union(tiles if "props" in room.get("families", ()) else ()))}
    if fact and str(fact["id"]) == room["id"]:
        result["shape"] = shape(fact)
    return result


def finish(tx, step, key, seq, whole):
    if tx.changed(INPUTS, seq):
        raise RuntimeError("room tile inputs changed during production")
    tx.refresh_index(kinds.IN, lambda row: row.get("reads", ()), rebuild=whole)
    tx.set_step(step, key)


def shards_default():
    return max(1, min(SHARDS_MOST, int(paths.machine("GODOT_SLOTS", "1") or 1)))


def family_keys(rooms):
    return [room + "|" + family for room in sorted(rooms) for family in kinds.FAMILIES]


def closing(data):
    head, rec = tile_pieces.decode(data)[:2]
    size = float(head["tile"])
    rows = rec[rec["role"] & tile_pieces.CLOSES_BIT != 0]
    out = {}
    for mesh in np.unique(rows["mesh"]):
        own = rows[rows["mesh"] == mesh]
        circles = np.stack([head["x"] * size + own["x"] / 65535.0 * size, head["y"] * size + own["y"] / 65535.0 * size, own["w"] / 200.0], axis=1)
        out[head["meshes"][int(mesh)]] = circles.astype("<f4").tobytes()
    return size, out


def named_tiles(tx, rooms):
    named = set()
    for room in rooms:
        rows = [tx.get(kinds.IN, key) for key in family_keys([room])]
        own = {tile for row in rows if row for tile in row.get("tiles", ())}
        if not own:
            return None
        named |= own
    return named


def courses(tx, scope=None):
    named = None if scope is None else named_tiles(tx, scope)
    held = {key: tx.get_bytes(SIDE_TILE, key) for key in sorted(named or ())}
    held = {key: data for key, data in held.items() if data is not None} or tx.all_bytes(SIDE_TILE)
    size, tiles = 0.0, {}
    for key, data in sorted(held.items()):
        size, rows = closing(data)
        if rows:
            tiles[key] = rows
    return {"size": size, "tiles": tiles} if held else {}


def kept_stamps(store, code, tokens, rooms=None):
    if kinds.forced():
        return {}
    tx = store.reader()
    if rooms is not None:
        out = {}
        for key in family_keys(rooms):
            value = tx.get(kinds.IN, key)
            if value and value["code"] == code and value["data"] in tokens and tx.get_bytes(*kinds.payload(key)) is not None:
                out[key] = value["stamp"]
        return out
    held = tx.all(kinds.IN)
    payloads = {kind: set(tx.keys(kind)) for kind in kinds.PAYLOADS}
    out = {}
    for key, value in held.items():
        kind, name = kinds.payload(key)
        if value.get("code") == code and value.get("data") in tokens and name in payloads[kind]:
            out[key] = value["stamp"]
    return out


def numbers_row(room, held, code, data):
    def shown(entry):
        return {"digest": str(entry["digest"]), "raw": bytes(entry["raw"]).hex(),
                "asks": [[int(a[0]), bool(a[1]), str(a[2]), str(a[3]), str(a[4])] for a in entry["asks"]]}
    row = shown(held)
    row["others"] = [shown(other) for other in held["others"]]
    row.update({"code": code, "data": data, "frame": room["frame"], "storey": int(room["storey"]), "cell": [int(c) for c in room["cell"]]})
    return row


def read_order(folder):
    with open(os.path.join(folder, ORDER), "rb") as handle:
        raw = handle.read()
    ids = game_file.decode(raw)
    if not isinstance(ids, game_file.Strings) or len(set(ids)) != len(ids):
        raise ValueError("room tiles need the ordered, unique catalogue ids")
    return {"digest": hashlib.sha256(raw).hexdigest(), "ids": list(ids)}


def take_feet(store, folder, code, data, transaction=None):
    path = os.path.join(folder, FEET)
    if not os.path.exists(path):
        raise RuntimeError("room_tiles: the first shard wrote no footprint numbers")
    with open(path, "rb") as handle:
        cells = game_file.decode(handle.read())
    os.remove(path)
    return put_feet(store, cells, code, data, transaction)


def put_feet(store, cells, code, data, transaction=None):
    seen, written = set(), 0
    with (store.tx() if transaction is None else nullcontext(transaction)) as tx:
        for cell in cells:
            row = numbers_row(cell, cell["numbers"], code, data)
            seen.add(cell["id"])
            if tx.get(kinds.NUMBERS, cell["id"]) != row:
                tx.put(kinds.NUMBERS, cell["id"], row, STEP)
                written += 1
        held = list(tx.get(kinds.FILE, FEET_LIST) or [])
        for name in held:
            if name not in seen:
                tx.remove(kinds.NUMBERS, name, STEP)
        if held != sorted(seen):
            tx.put(kinds.FILE, FEET_LIST, sorted(seen), STEP)
    return seen, written


def put_chunk(store, rooms, code, seen, data, transaction=None, numbers_seen=None):
    produced = 0
    with (store.tx() if transaction is None else nullcontext(transaction)) as tx:
        for room in rooms:
            inputs = sources(tx, room)
            if "numbers" in room:
                tx.put(kinds.NUMBERS, room["id"], numbers_row(room, room["numbers"], code, data), STEP)
                if numbers_seen is not None:
                    numbers_seen.add(room["id"])
            for family, made in sorted(room["families"].items()):
                key = "%s|%s" % (room["id"], family)
                seen.add(key)
                tx.put(kinds.IN, key, {**inputs, "stamp": made["stamp"], "code": code, "data": data, "frame": room["frame"], "storey": int(room["storey"]),
                                       "cell": [int(c) for c in room["cell"]], "overlay": bytes(room["overlay"]).hex(),
                                       "asks": [[int(a[0]), bool(a[1]), str(a[2]), str(a[3]), str(a[4])] for a in room["asks"]]}, STEP)
                if "emit" in made:
                    kind, name = kinds.payload(key)
                    tx.put_bytes(kind, name, bytes(made["emit"]), STEP)
                    produced += 1
    return produced


def take_chunks(store, folder, code, seen, data, transaction=None, numbers_seen=None):
    produced = 0
    for path in sorted(glob.glob(os.path.join(folder, "shard_*.emit"))):
        with open(path, "rb") as handle:
            rooms = game_file.decode(handle.read())
        produced += put_chunk(store, rooms, code, seen, data, transaction, numbers_seen)
        os.remove(path)
    return produced


def sweep(store, seen, rooms=None, transaction=None, numbers_seen=None):
    with (store.tx() if transaction is None else nullcontext(transaction)) as tx:
        if numbers_seen is not None:
            for name in tx.keys(kinds.NUMBERS) if rooms is None else sorted(rooms):
                if name not in numbers_seen and tx.get(kinds.NUMBERS, name) is not None:
                    tx.remove(kinds.NUMBERS, name, STEP)
        keys = tx.keys(kinds.IN) if rooms is None else family_keys(rooms)
        gone = [key for key in keys if key not in seen and (rooms is None or tx.get_bytes(kinds.IN, key) is not None)]
        for key in gone:
            tx.remove(kinds.IN, key, STEP)
            kind, name = kinds.payload(key)
            if tx.get_bytes(kind, name) is not None:
                tx.remove(kind, name, STEP)
    return gone


def shard_command(map_path, folder, stamps, shard, shards):
    return ["tools/godot_slot.sh", "./run.sh", "--headless", "--script", "res://" + kinds.HARNESS, "--", "--map=%s" % map_path,
            "--out=%s" % folder, "--stamps=%s" % stamps, "--shard=%d/%d" % (shard, shards)]


def log_text(log):
    with open(log, encoding="utf-8", errors="replace") as handle:
        return handle.read()


def stop_shards(runs, failure):
    active = [(shard, run) for shard, run, _ in runs if run.returncode is None]
    for shard, run in active:
        try:
            run.terminate()
        except ProcessLookupError:
            pass
        except OSError as error:
            failure.add_note("terminating shard %d: %s" % (shard, error))
    for shard, run in active:
        try:
            try:
                run.wait(timeout=STOP_S)
            except subprocess.TimeoutExpired:
                with suppress(ProcessLookupError):
                    run.kill()
                run.wait()
        except OSError as error:
            failure.add_note("reaping shard %d: %s" % (shard, error))


def end_waiting(runs, ended):
    if not any(run.poll() == 0 for _, run, _ in runs):
        return
    for shard, run, log in runs:
        if shard not in ended and run.poll() is None and STARTED not in log_text(log):
            run.terminate()
            ended.add(shard)


def step_data(parts):
    sums = dict(manifest.step_data(STEP))
    sums.update((name, keyed_table.sum_of(keyed_table.path_of(name))) for name in parts)
    return code_ran.data_state(sums)


def whole_parts():
    names = []
    for rel in sorted(keyed_table.RECORDERS):
        names.append(rel + keyed_table.PART + keyed_table.NAMES)
        try:
            names += [rel + keyed_table.PART + keyed_table.escape(section) for section in keyed_table.load(keyed_table.path_of(rel))]
        except (OSError, ValueError):
            continue
    return names


def tables_token():
    return hashlib.sha256(step_data(whole_parts()).encode()).hexdigest()


def row_tokens(held, pending, data, whole):
    def usable(name):
        return all(tables == whole for token, tables in pending if token == name)

    token = held.get("token", "")
    if held.get("state") == data and token and usable(token):
        return token, {token}
    token = hashlib.sha256((whole + token).encode()).hexdigest()
    while not usable(token):
        token = hashlib.sha256((whole + token).encode()).hexdigest()
    return token, {token}


def leave(store, pending, token, whole, begun, scope):
    if scope is None and (tables_token() != whole or table_versions.moved(begun)):
        with store.tx() as tx:
            tx.put(kinds.HELD, "pending", sorted({*map(tuple, pending), (token, whole), (token, "")}), STEP)


def parts_read(read, held, pending, scope, kept):
    if scope is None and not kept:
        return read
    return sorted({*read, *held, *(whole_parts() if pending else ())})


def run(world, map_path, shards, store, say=print):
    began = time.time()
    stamp = kinds.code_stamp()
    code = kinds.code_key(stamp)
    with store.tx() as tx:
        held = tx.get(kinds.HELD, "run") or {}
        pending = tx.get(kinds.HELD, "pending") or []
        held_parts = held.get("parts", [])
        data, whole = step_data(held_parts), tables_token()
        token, tokens = row_tokens(held, pending, data, whole)
        begun = table_versions.versions()
        seq = tx.seq_now()
        files = world_sums(world)
        scope, reason = select(tx, STEP, proof(files, code, data))
        if scope is None:
            tx.forget([STEP])
            floors = tx.all(FLOOR)
            tx.put(kinds.HELD, "pending", sorted({*map(tuple, pending), (token, whole)}), STEP)
        else:
            floors = {room: tx.get(FLOOR, room) for room in scope if tx.get(FLOOR, room) is not None}
        sides = courses(tx, scope) if scope is None or scope else {}
    say("room tiles: %s (%s)" % (reason, "global" if scope is None else "%d rooms" % len(scope)))
    if scope is not None and not scope:
        keyed_table.hand(held_parts)
        return 0
    if scope is not None:
        shards = min(shards, (len(scope) + 255) // 256)
    seen, produced, numbers_seen = set(), 0, set()
    with paths.handover(STEP) as folder:
        stamps = os.path.join(folder, "stamps.var")
        kept = kept_stamps(store, code, tokens, scope)
        with open(stamps, "wb") as handle:
            handle.write(game_file.encode({"stamps": kept, "rooms": sorted(scope) if scope is not None else None, "floors": floors,
                                           "courses": sides}, native=True))
        parts_folder = os.path.join(folder, "parts")
        env = keyed_table.godot_env(parts_folder, dict(os.environ, MUME_WORLD_FINE=os.path.realpath(world)))
        runs, unneeded = [], set()
        try:
            for shard in range(shards):
                log = os.path.join(folder, "shard_%d.log" % shard)
                with open(log, "w") as output:
                    command = shard_command(map_path, folder, stamps, shard, shards)
                    run = subprocess.Popen(command, cwd=manifest.PROJECT, env=env, stdout=output, stderr=subprocess.STDOUT)
                    runs.append((shard, run, log))
            while any(run.poll() is None for _, run, _ in runs):
                if scope is None:
                    produced += take_chunks(store, folder, code, seen, token, None, numbers_seen)
                end_waiting(runs, unneeded)
                time.sleep(POLL_S)
        except BaseException as failure:
            stop_shards(runs, failure)
            raise
        failed, dial = [], set()
        for shard, run, log in runs:
            if shard in unneeded:
                continue
            lines = log_text(log).splitlines()
            said = [line for line in lines if line.startswith("room_tiles: ")]
            if not said:
                say("room_tiles: shard %d said nothing" % shard)
            for line in said[-2:]:
                say(line)
            dial_path = os.path.join(folder, "shard_%d.dial" % shard)
            if run.returncode != 0 or not os.path.exists(dial_path):
                failed.append("shard %d exited %d:\n  %s" % (shard, run.returncode, "\n  ".join(lines[-25:])))
                continue
            with open(dial_path) as handle:
                dial.add(handle.read().strip())
        if failed:
            leave(store, pending, token, whole, begun, scope)
            say("room_tiles: the incomplete run keeps its work queued\n" + "\n".join(failed))
            raise SystemExit(1)
        if len(dial) != 1:
            leave(store, pending, token, whole, begun, scope)
            raise SystemExit("room_tiles: the shards read different distance dials: %s" % sorted(dial))
        try:
            read_parts = keyed_table.godot_parts(parts_folder, shards - len(unneeded))
        except keyed_table.PartsLost as lost:
            leave(store, pending, token, whole, begun, scope)
            say("room_tiles: the incomplete run keeps its work queued\n%s" % lost)
            raise SystemExit(1)
        parts_now = parts_read(read_parts, held_parts, pending, scope, kept)
        state = None if tables_token() != whole or table_versions.moved(begun) else step_data(parts_now)
        table_versions.hand(parts_now, begun)
        with store.tx() as tx:
            produced += take_chunks(store, folder, code, seen, token, tx, numbers_seen)
            feet_seen, feet_written = take_feet(store, folder, code, token, tx)
            numbers_seen.update(feet_seen)
            gone = sweep(store, seen, scope, tx, numbers_seen)
            tx.put(kinds.FILE, "code", stamp, STEP)
            tx.put(kinds.FILE, "order", read_order(folder), STEP)
            tx.put(kinds.FILE, "rooms", files.get("rooms.var", ""), STEP)
            tx.put(kinds.FILE, "dial", dial.pop(), STEP)
            tx.remove(kinds.FILE, "parts", STEP)
            tx.put(kinds.HELD, "run", {"parts": parts_now, "state": state, "token": token}, STEP)
            tx.put(kinds.HELD, "pending", [], STEP)
            finish(tx, STEP, proof(files, code, state), seq, scope is None)
    say("room tiles: %d room families seen, %d produced, %d gone, %d floor numbers kept (%d footprint cells, %d written), in %.0f s (%d shards, %d stamps kept)" % (
        len(seen), produced, len(gone), len(numbers_seen), len(feet_seen), feet_written, time.time() - began, shards - len(unneeded), len(kept)))
    return produced


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.room_tiles.produce",
                                     description="Room ground, trees and static prop poses produced by the game's producer into the piece store (8t).")
    parser.add_argument("world")
    parser.add_argument("--map", required=True)
    parser.add_argument("--shards", type=int, default=0)
    parser.add_argument("--store", default=None)
    args = parser.parse_args(argv)
    dirty.stop_on()
    store = Store(args.store or store_path())
    try:
        run(args.world, args.map, args.shards or shards_default(), store)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
