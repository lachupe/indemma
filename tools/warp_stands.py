#!/usr/bin/env python3
"""The warp's named places drawn at a space's icon (FIX.307): every named place of data/world/bake.json whose rooms lie in a space
drawn away from their MMapper cells (found.json's `bake` spaces, rule `displaced` or made by a hand), with its rooms' MMapper cell,
the space's icon (stand) cell(s) and the distance between them, and whether the bake fits it at the icon (bake/land/warp.py
with_stand_cells(): all its rooms in one such space, which no other named place shares). Read only.

    python3 tools/warp_stands.py [--map FILE] [--found FILE] [--recipe FILE] [--allow-stale-bake] [--json]"""
import argparse
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
from bake.shared.common import PROJECT  # noqa: E402
from bake.shared.mapxml import default_map, read_map  # noqa: E402
from bake.inputs.spaces import FOUND_PATH, apply_positions, client_spaces, mmapper_cells  # noqa: E402
from bake.land.warp import stand_anchors  # noqa: E402


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--map", default=default_map())
    parser.add_argument("--found", default=FOUND_PATH)
    parser.add_argument("--recipe", default=os.path.join(PROJECT, "data", "world", "bake.json"))
    parser.add_argument("--allow-stale-bake", action="store_true")
    parser.add_argument("--json", action="store_true", help="the rows as JSON")
    args = parser.parse_args()
    with open(args.recipe) as handle:
        recipe = json.load(handle)
    rooms = read_map(args.map)
    spaces, positions, _rects = client_spaces(args.map, None, rooms, args.found, args.allow_stale_bake)
    apply_positions(rooms, positions)
    rows = stand_anchors(recipe, mmapper_cells(rooms), spaces)
    if args.json:
        print(json.dumps(rows, indent=1))
        return
    print("| Anchor | Rooms in space | Space (rule/origin) | MMapper cell | Icon cell(s) | Stand | Distance | Fitted at |")
    print("|---|---|---|---|---|---|---|---|")
    for row in rows:
        icon = " ".join("%d,%d" % tuple(c) for c in row["footprint"]) or "(front model)"
        stand = "%.1f,%.1f" % row["stand"] if row["stand"] else "none"
        distance = "%.1f" % row["distance"] if row["distance"] is not None else "-"
        print("| %s | %d of %d | %s (%s/%s) | %.1f,%.1f | %s | %s | %s | %s |" % (
            row["name"], row["rooms"], row["of"], row["space"], row["rule"] or "-", row["origin"],
            row["mmapper"][0], row["mmapper"][1], icon, stand, distance, "the icon" if row["moves"] else ("its rooms (space shared)" if row["shared"] else "its rooms")))


if __name__ == "__main__":
    main()
