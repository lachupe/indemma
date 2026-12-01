"""The land's ground censuses on a world folder (bake/ground_census.py, which says what each counts): sides (a peak on the walk of an
exit), cells, stand, seams, set_in.

    python3 tools/ground_spikes.py WORLD_DIR [--rise=3] [--rooms=ID,...] [--top=20] [--hand=FILE] [--json=F]
"""
from __future__ import annotations

import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.ground_census import (RISE, cell_peaks, floor_seams, read_cuts, read_plates, read_wet, read_world, set_in_unmet, spikes,  # noqa: E402
                                stand_intrusions, summary, walked_sides)


def main(argv):
    import argparse
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("world")
    ap.add_argument("--rise", type=float, default=RISE)
    ap.add_argument("--rooms", default="")
    ap.add_argument("--top", type=int, default=20)
    ap.add_argument("--hand", default="heights", help="the hand's height statements (a file; default: the shipped layer)")
    ap.add_argument("--json", default=None, help="write every row of the four censuses to this file")
    a = ap.parse_args(argv)
    fine, rooms, exits, portals = read_world(a.world)
    from bake import hand_layers
    statements = hand_layers.statements(a.hand) if a.hand else []
    plates, box = read_plates(a.world)
    found = {"sides": spikes(fine, rooms, exits, portals, a.rise), "cells": cell_peaks(fine, rooms, a.rise),
             "stand": stand_intrusions(fine, rooms, a.rise, plates, box),
             "seams": floor_seams(fine, rooms, read_cuts(a.world), plates=plates, box=box, wet=read_wet(a.world, fine)),
             "set_in": set_in_unmet(fine, rooms, statements, walked=walked_sides(exits))}
    print(json.dumps({"sides": summary(found["sides"]), "cells": len(found["cells"]),
                      "cells_in_stand": sum(1 for r in found["cells"] if r["core"]), "stand": len(found["stand"]),
                      "stand_canyon": sum(1 for r in found["stand"] if r["canyon"]),
                      "seams": {"rooms": len(found["seams"]), "cut": sum(1 for r in found["seams"] if r["cut"]),
                                "under": sum(1 for r in found["seams"] if r["under"])}, "set_in": len(found["set_in"])}))
    for name, rows in found.items():
        for r in rows[:a.top]:
            print(name, r)
    for k in [x for x in a.rooms.split(",") if x]:
        print(k, {name: [r for r in rows if k == r.get("room") or k in r.get("toward", ()) or k in r.get("rooms", ())]
                  for name, rows in found.items()})
    if a.json:
        with open(a.json, "w") as handle:
            json.dump(found, handle)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
