#!/usr/bin/env python3
"""Writes the game's surface ranks, src/shared/map/height/surface_rank.gd (class SurfaceRank), from bake/shared/surface_rank.py (FIX.796 step 4).

  tools/gen_surface_rank.py            write the file
  tools/gen_surface_rank.py --check    exit 1 where the file differs from what the module makes
"""
import argparse
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, ROOT)
from bake.shared import surface_rank as sr  # noqa: E402

GD_PATH = os.path.join(ROOT, "src", "shared", "map", "height", "surface_rank.gd")


def godot_source():
    names = "".join("\t%s,\n" % name.upper() for name, _ in sr.LAYERS)
    ranks = "".join("\tLayer.%s: %d,\n" % (name.upper(), rank) for name, rank in sr.LAYERS if rank is not None)
    return """class_name SurfaceRank
extends RefCounted

enum Layer {
%(names)s}

const STEP: float = %(step)r
const LAND_UNDER: float = %(land_under)r
const EASE_OVER_LAND: float = %(ease)r
const RANKS: Dictionary = {
%(ranks)s}

static func offset(layer: Layer) -> float:
	if not RANKS.has(layer):
		return -LAND_UNDER
	return float(RANKS[layer]) * STEP
""" % {"names": names, "step": float(sr.STEP), "land_under": float(sr.LAND_UNDER),
       "ease": float(sr.EASE_RANKS * sr.STEP), "ranks": ranks}


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--check", action="store_true", help="compare, write nothing")
    args = parser.parse_args()
    text = godot_source()
    have = open(GD_PATH, encoding="utf-8").read() if os.path.exists(GD_PATH) else None
    if have == text:
        return 0
    if args.check:
        print("differs: %s (tools/gen_surface_rank.py writes it)" % os.path.relpath(GD_PATH, ROOT))
        return 1
    with open(GD_PATH, "w", encoding="utf-8") as handle:
        handle.write(text)
    print("wrote %s" % os.path.relpath(GD_PATH, ROOT))
    return 0


if __name__ == "__main__":
    sys.exit(main())
