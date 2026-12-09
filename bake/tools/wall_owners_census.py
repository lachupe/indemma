#!/usr/bin/env python3
"""Who draws each wall, over a whole baked world (the user, 2026-12-09: "double walls", "broken walls (mixed type)"). Read-only.

    python3 -m bake.tools.wall_owners_census [--world FOLDER]

doubles   a side's kit wall shown under a building model while another model stands over the same side: counted by the rule
          that takes a model off (`cluster`: the model's own rooms, before FIX.768's second slice; `lists`: its rooms and every
          room its kit walls are shown from, MapRoof.holds() on SidePieces.drawn_with); and pieces laid on a model room's side
          that no list hides, so they stand beside the model from outside
          and the lines whose pieces come from two kits (a two-faced wall, each face its room's kit: one wall white, the next grey)
wear      rooms, buildings (one model's rooms) and frames whose kit faces wear more than one kit or look, or more than one tint
models    the model paths of the baked records with no row in data/render/model_stand_ins.json as written and as their file
          (a path with no row stands in as the unit block while it loads)"""
from __future__ import annotations

import argparse
import gzip
import json
import os
import posixpath
import re
from collections import Counter, defaultdict

from bake import side_pieces_file, side_small
from bake.paths import ROOT

MODEL_PATH = re.compile(rb"res://[A-Za-z0-9_./ -]+?\.(?:glb|tscn|gltf)")


def table_of(world):
    with gzip.open(os.path.join(world, "edges.json.gz"), "rt", encoding="utf-8") as handle:
        return json.load(handle)


def room_of(half):
    return half.split(":")[0] if half else ""


def kit_family(name):
    if not name.startswith("kit:"):
        return ""
    return posixpath.normpath(name[len("kit:"):].split(":")[0]).rsplit("/", 1)[0]


def two_kits(head, rec):
    worn = defaultdict(set)
    meshes = head["meshes"]
    for mesh, edge in zip(rec["mesh"].tolist(), rec["edge"].tolist()):
        family = kit_family(meshes[mesh])
        if family:
            worn[edge].add(family)
    lines = [head["edges"][e] for e, kits in worn.items() if len(kits) > 1]
    return len(worn), len(lines), sum(1 for key in lines if not key.endswith("|"))


def doubles(world, table):
    head, rec = side_pieces_file.read(os.path.join(world, "side_pieces.bin"))
    laid = Counter(rec["edge"].tolist())
    houses = table.get("houses") or []
    house_of = {r: i for i, h in enumerate(houses) for r in h["rooms"]}
    inside = head.get("inside_only") or {}
    drawn_with = defaultdict(set)
    for rooms in inside.values():
        for room in rooms:
            drawn_with[room].update(rooms)
    off = {"cluster": [set(h["rooms"]) for h in houses],
           "lists": [set(h["rooms"]).union(*(drawn_with[r] for r in h["rooms"])) for h in houses]}
    found = Counter()
    shown = []
    for i, key in enumerate(head["edges"]):
        if not laid.get(i):
            continue
        a, _, b = key.partition("|")
        standing = {house_of[r] for r in (room_of(a), room_of(b)) if r in house_of}
        if not standing:
            continue
        if key not in inside:
            found["model and wall from outside"] += 1
            shown.append(key)
            continue
        for rule, rooms_off in off.items():
            if any(x not in rooms_off[h] for x in inside[key] for h in standing):
                found["kit wall beside a standing model, by the %s rule" % rule] += 1
            if any(x not in inside[key] for h in standing for x in rooms_off[h]):
                found["model off and this wall of it not shown, by the %s rule" % rule] += 1
    found["lines laid in kit pieces"], found["lines in two kits"], found["lines in two kits between two rooms"] = two_kits(head, rec)
    return found, shown


def wear(table):
    frames = {r: f for f, row in (table.get("frames") or {}).items() for r in row.get("rooms", ())}
    house_of = {r: i for i, h in enumerate(table.get("houses") or []) for r in h["rooms"]}
    worn = defaultdict(set)
    for e in table["edges"]:
        for face in "ab":
            kit = e.get("kit_" + face)
            if kit:
                worn[e.get(face)].add((str(kit.get("face_kit") or kit.get("kit") or ""), str(kit.get("look", "")), tuple(kit.get("tint", ()))))
    out = {"rooms": (len(worn), sum(1 for s in worn.values() if len({w[:2] for w in s}) > 1), sum(1 for s in worn.values() if len({w[2] for w in s}) > 1))}
    for name, group_of in (("buildings", house_of), ("frames", frames)):
        groups = defaultdict(set)
        for rid, s in worn.items():
            if rid in group_of:
                groups[group_of[rid]] |= s
        out[name] = (len(groups), sum(1 for s in groups.values() if len({w[:2] for w in s}) > 1), sum(1 for s in groups.values() if len({w[2] for w in s}) > 1))
    return out


def models(world, root):
    record = json.load(open(os.path.join(root, "data", "render", "model_stand_ins.json"), encoding="utf-8"))["models"]
    seen = Counter()
    for name in sorted(os.listdir(world)):
        path = os.path.join(world, name)
        if os.path.isdir(path):
            continue
        with open(path, "rb") as handle:
            raw = handle.read()
        if name.endswith(".gz"):
            raw = gzip.decompress(raw)
        elif raw[:1] == b"Z":
            from compression import zstd
            raw = zstd.decompress(raw[1:])
        for found in MODEL_PATH.findall(raw):
            seen[found.decode()] += 1
    as_written = sorted(p for p in seen if p not in record)
    as_file = sorted(p for p in seen if "res://" + posixpath.normpath(p[len("res://"):]) not in record)
    return len(seen), as_written, as_file


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--world", default=os.environ.get("MUME_WORLD_FINE") or os.path.join(ROOT, "data", "world"))
    args = ap.parse_args(argv)
    table = table_of(args.world)
    found, shown = doubles(args.world, table)
    print("doubles:")
    for name, n in sorted(found.items()):
        print("  %6d %s" % (n, name))
    print("  model and wall from outside: %s" % shown[:6])
    print("wear (groups, mixed kit or look, mixed tint):")
    for name, row in wear(table).items():
        print("  %-9s %6d %6d %6d" % (name, *row))
    total, as_written, as_file = models(args.world, ROOT)
    print("models: %d paths, %d with no stand-in row as written, %d as their file" % (total, len(as_written), len(as_file)))
    for path in as_written[:8]:
        print("  " + path)
    print("party walls joined into one building (side_small.table_buildings()): %d buildings of %d models"
          % (len(set(side_small.table_buildings(table).values())), len(table.get("houses") or [])))


if __name__ == "__main__":
    main()
