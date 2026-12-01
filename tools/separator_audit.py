"""How the natural separators the rooms name reach the world (P1.8, the user: "awful many ledges, hills and similar natural separators
mentioned even only in the room names and not being used"): the rooms whose name, or else whose words, carry a natural-separator word
(SEPARATOR), and how their sides are drawn in a baked world's sides.json: land (a cliff, bank, ledge, crevice, gully, slope, ridge or
escarpment body), boulders, built (walls, fences, a building's back), plants, open or nothing.

    python3 tools/separator_audit.py [--world=data/world] [--map=MAP]

tests/test_separator_audit.py holds the shares to tests/separator_ratchet.json, which may only improve (land up, boulders and built down)."""
import argparse
import collections
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake import paths as store_paths  # noqa: E402
ROOT = store_paths.ROOT

from bake import lexicon  # noqa: E402
SEPARATOR = lexicon.separator()
INDOOR = ("INDOORS", "CITY", "TUNNEL", "CAVERN", "UNDERWATER")
LAND = {"cliff_face", "earth_bank", "bank", "ledge", "crevice", "gully", "ditch", "steep_hillside", "scree", "ridge", "rockfall", "stream_bed", "dune", "crag"}
BOULDERS = {"boulder_field"}
BUILT = {"drystone_wall", "ruined_wall", "field_fence", "fence", "building_back"}
PLANTS = {"bramble", "forest_edge", "deadfall", "reed_bed", "hedgerow", "marsh_pool"}
ROUGH = {"boulder_field", "bramble", "deadfall", "hedgerow", "field_fence", "fence"}   # the labyrinth of bushes, rocks and fences in hill country
LAND_BODIES = ("ridge", "escarpment")
BUILT_BODIES = ("town_wall", "ruin")


def category(side):
    """land, boulders, built, plants, open (no closing record) or other, for one sides.json record."""
    body = (side.get("coarse") or "").split(":")[0]
    if body:
        return "land" if body in LAND_BODIES else "built" if body in BUILT_BODIES else "plants"
    kind = side.get("blocker")
    if kind is None:
        return "open"
    return "land" if kind in LAND else "boulders" if kind in BOULDERS else "built" if kind in BUILT else "plants" if kind in PLANTS else "other"


def named_rooms(rooms):
    """(rooms whose name carries a separator word, rooms whose words only), outdoor rooms of level 0; `rooms`: mapxml.read_map()."""
    out = [i for i, r in rooms.items() if r["z"] == 0 and r["terrain"] not in INDOOR]
    by_name = {i for i in out if SEPARATOR.search(rooms[i]["name"] or "")}
    return by_name, {i for i in out if i not in by_name and SEPARATOR.search(rooms[i]["desc"] or "")}


def audit(rooms, sides):
    """{"name": {category: share}, "words": {...}, "counts": {...}}: the sides of each group's rooms (a side counts when either room is)."""
    by_name, by_words = named_rooms(rooms)
    out = {"counts": {}}
    for tag, group in (("name", by_name), ("words", by_words)):
        c = collections.Counter(category(v) for k, v in sides.items() if any(p.split(":")[0] in group for p in k.split("|") if p))
        total = sum(c.values()) or 1
        out[tag] = {k: round(n / total, 4) for k, n in sorted(c.items())}
        out["counts"][tag] = {"rooms": len(group), "sides": sum(c.values())}
    return out


def rough_in(rooms, sides, box):
    """The sides with a room in `box` ([x0, x1, y0, y1], cells) closed by a boulder field, a bush course or a fence (ROUGH): in hill country
    (Greenway, the user: "This labyrinth of bushes and rocks may be to a large extent replaced by coarse land bodies - hills!") they give way
    to hill bodies."""
    x0, x1, y0, y1 = box
    inside = {i for i, r in rooms.items() if x0 <= r["x"] <= x1 and y0 <= r["y"] <= y1}
    return sum(1 for k, v in sides.items() if not v.get("coarse") and v.get("blocker") in ROUGH
               and any(p.split(":")[0] in inside for p in k.split("|") if p))


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--world", default=os.path.join(ROOT, "data", "world"))
    parser.add_argument("--map", default=None)
    args = parser.parse_args()
    from bake import mapxml
    rooms = mapxml.read_map(args.map or mapxml.default_map())
    with open(os.path.join(args.world, "sides.json"), encoding="utf-8") as handle:
        sides = json.load(handle)["sides"]
    print(json.dumps(audit(rooms, sides), indent=1))


if __name__ == "__main__":
    main()
