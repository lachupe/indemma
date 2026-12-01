#!/usr/bin/env python3
"""Water spikes CLI: python3 tools/water_spikes.py [--folder data/world] [--banks] [--top 20] [--json]

The logic is bake/water_spikes.py (the bake imports that); this file is the command line only."""
import argparse
import collections
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.water_spikes import BED_OVER, OVER_LEAST, spikes  # noqa: E402


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--folder", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "world"))
    ap.add_argument("--top", type=int, default=20)
    ap.add_argument("--json", action="store_true")
    ap.add_argument("--banks", action="store_true", help="also the banks overflowed (reads the fine grid)")
    a = ap.parse_args()
    land = None
    if a.banks:
        from bake import shape_checks
        land = np.asarray(shape_checks.load_fine(a.folder), np.float32)
    found, doc = spikes(a.folder, land=land)
    rooms_of = {r["id"]: r.get("rooms", []) for r in doc["reaches"]}
    places = collections.Counter(s[3] for s in found)
    out = {"spike_points": len(found), "reaches": len(places),
           "top": [{"at": [s[0], s[1]], "rise": round(s[2], 2), "reach": s[3], "rooms": rooms_of.get(s[3], []),
                    "beside": s[4], "beside_rooms": rooms_of.get(s[4], [])} for s in found[:a.top]]}
    if land is not None:
        ov = doc["_overflow"]
        out["overflowed_banks"] = len(ov)
        out["overflowed_reaches"] = len({o[3] for o in ov})
        out["beds_over"] = len(doc["_beds_over"])
        out["beds_over_top"] = [{"at": [o[0], o[1]], "over": round(o[2], 2), "reach": o[3], "rooms": rooms_of.get(o[3], [])} for o in doc["_beds_over"][:a.top]]
        out["overflow_top"] = [{"at": [o[0], o[1]], "over": round(o[2], 2), "reach": o[3], "rooms": rooms_of.get(o[3], [])} for o in ov[:a.top]]
    if a.json:
        print(json.dumps(out, indent=1))
    else:
        print("water spikes: %d points over %d reaches" % (out["spike_points"], out["reaches"]))
        for t in out["top"]:
            print("  %s rise %.2f reach %d %s beside %d %s" % (t["at"], t["rise"], t["reach"], t["rooms"], t["beside"], t["beside_rooms"]))
        if land is not None:
            print("banks overflowed by %.1f or more: %d points beside %d reaches" % (OVER_LEAST, out["overflowed_banks"], out["overflowed_reaches"]))
            for t in out["overflow_top"]:
                print("  %s over %.2f reach %d %s" % (t["at"], t["over"], t["reach"], t["rooms"]))
            print("water points under their bed by %.2f or more: %d" % (BED_OVER, out["beds_over"]))
            for t in out["beds_over_top"]:
                print("  %s bed over %.2f reach %d %s" % (t["at"], t["over"], t["reach"], t["rooms"]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
