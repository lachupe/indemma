#!/usr/bin/env python3
"""The door shapes check (FIX.448): over a bake's sides.json, every entrance that hangs a leaf has a material and a leaf whose shape
matches its frame's (arched with arched, square with square), and no leaf is generic or grey (no material, or an unknown leaf).

  python3 tools/door_shapes_check.py [--world=DIR] [--list=N]      DIR holds sides.json and edges.json.gz (default data/world)

Exit 0 with zero mismatches, 1 otherwise. Prints the counts by (frame shape, leaf shape) and the first N offenders.
"""
import argparse
import collections
import gzip
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake import paths as store_paths  # noqa: E402
ROOT = store_paths.ROOT
ARCHED_FRAMES = ("arch", "arch_open", "kit_doorway")
SQUARE_FRAMES = ("posts", "posts_lintel", "flush", "recess")
# A leaf's shape: "arched" kit and pair leaves are modelled to a kit's arch; "gate" leaves (bars, timber gate, portcullis) are fitted to whatever
# opening they shut (DoorLeafDispatch.hang_model: the arch's clear, or the posts' gap); "square" ones are boxes (plank, slab, a fence's gates,
# furniture, cloth). A natural leaf (thicket, boulder ...) and none fill any opening.
ARCHED_LEAVES = ("kit", "pair")
GATE_LEAVES = ("timber_gate", "iron_gate", "portcullis")
SQUARE_LEAVES = ("plank", "slab", "field_gate", "palisade_gate", "furniture", "cloth")
FREE_LEAVES = ("none", "thicket", "branches", "log", "boulder", "heap", "plug", "burrow", "inlay", "rockdoor")
GENERIC_MATERIALS = ("", "grey", "gray", "generic", "default")


def frame_shape(frame):
    return "arched" if frame in ARCHED_FRAMES else "square" if frame in SQUARE_FRAMES else "free"


def leaf_shape(leaf):
    return ("arched" if leaf in ARCHED_LEAVES else "square" if leaf in SQUARE_LEAVES else "gate" if leaf in GATE_LEAVES
            else "free" if leaf in FREE_LEAVES else "unknown")


def judge(entrance):
    """The list of faults of one entrance record (frame, leaf, material), [] for none."""
    leaf, frame, material = entrance.get("leaf") or "none", entrance.get("frame") or "none", entrance.get("material") or ""
    faults = []
    shape = leaf_shape(leaf)
    if shape == "unknown":
        faults.append("generic: unknown leaf %s" % leaf)
        return faults
    if leaf == "none" or shape == "free" and leaf != "none":
        return faults if leaf == "none" or material else ["generic: %s with no material" % leaf]
    if material in GENERIC_MATERIALS:
        faults.append("grey: %s with no material" % leaf)
    framed = frame_shape(frame)
    if framed != "free" and shape in ("arched", "square") and framed != shape:
        faults.append("mismatch: %s leaf in a %s frame (%s)" % (shape, framed, frame))
    return faults


def entrances(world):
    path = os.path.join(world, "sides.json")
    with open(path, encoding="utf-8") as handle:
        sides = json.load(handle)
    for key, rec in (sides.get("sides") or sides).items():
        ent = rec.get("entrance") if isinstance(rec, dict) else None
        if ent and ent.get("state") not in (None, "none", "secret") or (ent and ent.get("leaf")):
            yield key, ent


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--world", default=os.path.join(ROOT, "data", "world"))
    ap.add_argument("--list", type=int, default=12)
    args = ap.parse_args()
    table, faults, shown = collections.Counter(), collections.Counter(), []
    total = 0
    for key, ent in entrances(args.world):
        total += 1
        table[(frame_shape(ent.get("frame") or "none"), leaf_shape(ent.get("leaf") or "none"))] += 1
        found = judge(ent)
        for fault in found:
            faults[fault.split(":")[0]] += 1
            if len(shown) < args.list:
                shown.append("%s %s/%s/%s %s" % (key, ent.get("frame"), ent.get("leaf"), ent.get("material"), fault))
    edge_faults = collections.Counter()
    with gzip.open(os.path.join(args.world, "edges.json.gz"), "rt", encoding="utf-8") as handle:
        for edge in json.load(handle).get("edges", []):
            door = edge.get("door")
            if not door:
                continue
            leaf = door.get("leaf") or ""
            if leaf_shape(leaf or "unknown") == "unknown" and leaf not in ("hatch", "trapdoor", "carpet", "growth", "coffin", "altar", "boulder"):
                edge_faults["generic"] += 1
            elif leaf not in ("none", "") and not door.get("material"):
                edge_faults["grey"] += 1
    faults.update(edge_faults)
    print("doors of the edges with no leaf, an unknown one or no material: generic %d, grey %d" % (edge_faults["generic"], edge_faults["grey"]))
    print("entrances %d" % total)
    for (frame, leaf), n in sorted(table.items()):
        print("  frame %-7s leaf %-8s %d" % (frame, leaf, n))
    print("mismatches %d, grey or generic %d" % (faults["mismatch"], faults["grey"] + faults["generic"]))
    for line in shown:
        print("  " + line)
    return 1 if faults else 0


if __name__ == "__main__":
    sys.exit(main())
