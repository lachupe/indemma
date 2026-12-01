#!/usr/bin/env python3
"""The land's shape checks: python3 tools/shape_checks.py CENSUS.json [--world=data/world] [--list=N] [--json=FILE] [--compare=OTHER_WORLD] | --blades

The logic is bake/shape_checks.py (the bake imports that); this file is the command line only."""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shape_checks import CONE_DROP, census_report, run  # noqa: E402


def main():
    if "--blades" in sys.argv:
        world = next((a[8:] for a in sys.argv if a.startswith("--world=")), "data/world")
        places = [("8698", 439, -50), ("8087", 438, -52), ("8077", 436, -51)]
        print(json.dumps(census_report(world, places)))
        return 0
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    world, listing, json_out, compare = "data/world", 15, None, None
    for a in sys.argv[1:]:
        if a.startswith("--world="):
            world = a[8:]
        elif a.startswith("--list="):
            listing = int(a[7:])
        elif a.startswith("--json="):
            json_out = a[7:]
        elif a.startswith("--compare="):
            compare = a[10:]
    result = run(args[0], world, listing, compare)
    for key, value in result.items():
        head = {k: v for k, v in value.items() if k not in ("rows", "pairs", "facts")}
        print(key, head)
        for row in value.get("rows", [])[:listing]:
            print("   ", row)
    if json_out:
        json.dump(result, open(json_out, "w"), indent=1)
    if result.get("cones", {}).get("count", 0) > 0:
        print("FAIL: %d cells hold a cone (a point more than %.1f over its whole ring)" % (result["cones"]["count"], CONE_DROP))
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
