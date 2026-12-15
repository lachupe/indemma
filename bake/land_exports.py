"""Export changed portal placements and wall finishes from a verified Land or World calculation.

The step runner invokes python3 -m bake.land_exports through the read recorder, with its folder and verified change.
"""
from __future__ import annotations

import contextlib
import gzip
import json
import os
import sys

from bake.inputs import input_view
from bake.inputs.portal_change import PLACEMENT, ROOM_APPEARANCE
from bake.shared import manifest, paths, reads
from bake.ways import way_pieces

HAND = input_view.LAYOUT_ROOM.partition("#")[0]
KEPT = ("land_keep.stamp", "land_keep.surface")
FINISH = {"accent", "openings"}


def plan(tx, held, hand):
    since = held["seq"]
    now = tx.seq_now()
    entries = tx.moved("entry", since, now)
    if len(entries) != 1 or not entries[0].startswith(input_view.LAYOUT_ROOM) or tx.changed_fields("entry", entries[0], since) != {"local"}:
        return None
    current = reads.digest("f", os.path.join(manifest.PROJECT, HAND))
    got = input_view.current(tx, "", None, manifest.PROJECT)
    if current == hand or got.receipt.get("layers", {}).get(HAND) != current:
        return None
    previous = held["kinds"]
    latest = tx.seqs(previous, held.get("single_keys", ()))
    if any(latest[k] < cursor for k, cursor in previous.items()):
        return None
    changed = {k for k in previous if latest[k] != previous[k]}
    world = held["tag"] == "7"
    allowed = {"layout_room", "room_fact", "frame", "edge", "edge_land"}
    if world:
        allowed.update((*KEPT, way_pieces.END))
    if changed - allowed or not {"frame", "layout_room"} <= changed:
        return None
    moved = {k: tx.moved(k, previous[k], latest[k]) for k in changed}
    key = input_view.room_named(entries[0])
    if key not in moved["layout_room"] or len(moved["frame"]) != 1:
        return None
    frame = moved["frame"][0]
    space = tx.get("frame", frame)
    if not space or space.get("kind") != "portal":
        return None
    for name in moved["layout_room"]:
        view = tx.get("layout_room", name)
        fields = tx.changed_fields("layout_room", name, previous["layout_room"])
        if not view or view["frame"] != frame or view["realised"] or view["fronts_from"] or not fields:
            return None
        if fields - (PLACEMENT | {"cell", "centre"} if name == key else PLACEMENT):
            return None
    for name in moved.get("room_fact", ()):
        fields = tx.changed_fields("room_fact", name, previous["room_fact"])
        if name not in moved["layout_room"] or not fields or fields - ROOM_APPEARANCE:
            return None
    for kind in KEPT:
        if kind in moved and (moved[kind] != ["meta"] or tx.changed_fields(kind, "meta", previous[kind]) != {"reads"}):
            return None
    rid = str(tx.get("room_fact", key)["id"])
    members = space["rooms"]
    if rid not in members or any(name not in members for name in moved.get(way_pieces.END, ())):
        return None
    edges = sorted(set(moved.get("edge", ())) | set(moved.get("edge_land", ())))
    if any(not name.startswith(key + ":") for name in edges):
        return None
    return dict(world=world, frame=frame, room=rid, edges=edges, previous=hand, current=current)


def same_shape(old, new, field=None):
    if isinstance(old, dict) and isinstance(new, dict):
        finish = FINISH | {"tint"} if field == "kit_a" else FINISH
        return old.keys() - finish == new.keys() - finish and all(same_shape(old[k], new[k], k) for k in old.keys() - finish)
    if isinstance(old, list) and isinstance(new, list):
        return len(old) == len(new) and all(same_shape(x, y) for x, y in zip(old, new))
    return old == new


def refresh(tx, table, change, indices, updates):
    from bake.edge_land import answered_edges
    frame, rid = change["frame"], change["room"]
    before = table["frames"].get(frame)
    after = tx.get("frame", frame)
    if not before or rid not in before["rooms"] or not after or rid not in after["rooms"]:
        return False
    if before["rooms"][rid][2:] != after["rooms"][rid][2:]:
        return False
    before["rooms"][rid] = after["rooms"][rid]
    if before != after:
        return False
    for name in change["edges"]:
        record = tx.get("edge", name)
        if not record or record["a"] != rid or record.get("b") or record["kind"] != "closed":
            return False
        key = record["key"]
        entry = tx.get("edge_land", name)
        if change["world"]:
            if entry:
                answers = {q: tx.get("land_answer", q) for q in entry["questions"]}
                if None in answers.values():
                    return False
                chosen = answered_edges.pick(entry, answers)
                if chosen:
                    record, row = chosen
                    if (row or None) != (table["sides"]["rows"].get(key) or None):
                        return False
        else:
            alternatives = table.get("land_if", {})
            if not same_shape(alternatives.get(key), entry):
                return False
            if entry:
                alternatives[key] = entry
        index = indices.get("%s:%s" % (rid, record["dir_a"]))
        if index is None or index >= len(table["edges"]) or not same_shape(table["edges"][index], record):
            return False
        table["edges"][index] = updates[index] = record
    return True


def edge_rows(doc, updates):
    from bake.shared import game_file, game_rows, godot_bytes
    table = doc["tables"][game_rows.EDGES]
    starts = table["starts"]
    defaults = doc["defaults"]
    data = table["bytes"]
    for index in sorted(updates, reverse=True):
        row = game_file.json_parsed(updates[index])
        encoded = game_file.encoded_row(row, defaults[table["defaults"]], table["nested"], defaults, table["packed"])
        start, end = starts[index:index + 2]
        data = data[:start] + encoded + data[end:]
        delta = len(encoded) - (end - start)
        if delta:
            for i in range(index + 1, len(starts)):
                starts[i] += delta
    table["bytes"] = data
    return godot_bytes.stored(game_file.encode(doc, native=True))


def advance_reads(store, change):
    from bake.shared import surface_resume
    hand = os.path.join(manifest.PROJECT, HAND)
    with store.tx() as tx:
        for kind in KEPT:
            meta = tx.get(kind, "meta")
            if not meta:
                continue
            for row in meta.get("reads") or ():
                if row[1] == hand and row[0] in ("f", "s"):
                    if row[0] == "f" and row[2] != change["previous"]:
                        raise ValueError("unverified layout read in " + kind)
                    row[2] = reads.digest(row[0], hand)
            tx.put(kind, "meta", meta, surface_resume.STORE_BY, fields=True)


def export(store, base, change):
    from bake import bake_inputs
    from bake.coarse_plan import coarse_bodies
    from bake.shared import game_file, game_rows, world_io
    old = os.path.join(base, "tmp", "previous")
    out = os.path.join(base, "out")
    with gzip.open(os.path.join(old, world_io.EDGES)) as handle:
        table = json.load(handle)
    binary = game_file.read_file(os.path.join(old, "edges.var"))
    updates = {}
    if not refresh(store.reader(), table, change, binary["tables"][game_rows.EDGES]["index"], updates):
        return 76
    with open(os.path.join(old, "manifest.json")) as handle:
        inputs = json.load(handle)["inputs"]
    inputs[HAND] = change["current"]
    for name in os.listdir(old):
        if name not in (world_io.EDGES, "edges.var", "manifest.json"):
            os.rename(os.path.join(old, name), os.path.join(out, name))
    path = os.path.join(out, world_io.EDGES)
    coarse_bodies.write_marked(table, path)
    del table
    game_file.write_file(os.path.join(out, "edges.var"), edge_rows(binary, updates))
    if change["world"]:
        with open(path, "rb") as handle:
            world_io.put_files(store, {world_io.EDGES: handle.read()}, "world")
    else:
        advance_reads(store, change)
    bake_inputs._write(out, inputs, {}, [out], print, manifest.PROJECT)
    print("kept terrain and planes, exported one portal frame and %d edge finishes" % len(change["edges"]))
    return 0


if __name__ == "__main__":
    from bake.shared.store import Store
    with contextlib.closing(Store(paths.bake_store())) as opened:
        sys.exit(export(opened, sys.argv[1], json.loads(sys.argv[2])))
