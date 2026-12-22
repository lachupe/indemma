#!/usr/bin/env python3
"""The height field's invariant checks on one bake (docs/tasks/archive/height-field/tests.md), what tests/height_invariants_smoke.gd
holds for each bake mode. They replace the land tests that pinned the retired pieces (band bodies, rock faces, skirts,
plinths, the rooms' floor plates: design/render.md section 1) by what the solved surface promises whatever draws it:

  shape      tools/shape_checks.py's measures (walked cliffs on the grid, over grade, corridor fins, fins, steps, dips,
             line faces, the cell-line affinity, ...), as counts
  contract   the placement contract, what the client places on GroundHeight.at():
               plates      every plate's floor reads exactly (0.05) at its centre (not the overlap losers, bridges, water, docks or vessels)
               floors      every room the client stands on the world's land (census: world frame, not realised) and the
                           bake plated reads its drawn floor (census "at") on the grid under its middle, within FLOOR_TOL: the
                           land as drawn (land_samples.sample_drawn(): the triangles, a cut's own side); a dock's or pier's
                           room on its deck (water.json `decks`, FIX.481), the land under it let down under its water; a room
                           atop a gem on the gem's floor over its bed (surface.json `sockets`, socket_bed.lift_of())
               ring        the stand content's ring (the mobs' ring 1 and the props' slots: STAND_RING on the 8 bearings,
                           or the plate's radius where it is smaller) on the plate's plane, within RING_TOL; the rooms
                           surface.json lists as stand_does_not_fit, docks and vessels are left out; the rooms off are listed
               compare     (--compare=OTHER_WORLD) shape_checks' placement_contract: every plate exact in both bakes,
                           every corridor's centre line within 0.1 between them
  audit      tools/height_audit.py: plain compass ways whose rooms stand more than a storey apart, the Misty block and
             the Redhorn Pass, each pair said (the texts' climb words) or UNSAID

  python3 tools/height_invariants.py CENSUS.json --world=DIR [--compare=OTHER_WORLD] [--map=MAP.xml] [--json=FILE]

CENSUS.json is tools/arrow_census.gd's of the same bake (MUME_WORLD_FINE=DIR for another than data/world). Exit code 0
always (a report); the smoke holds it.
"""
import json
import math
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
from bake import shape_checks  # noqa: E402
from bake.planes.walked_surface import water_surface  # noqa: E402
from bake.shared import land_samples  # noqa: E402
from bake.shared.common import is_deck  # noqa: E402
from bake.sockets import waterway  # noqa: E402
from bake.sockets.socket_bed import lift_of  # noqa: E402

FLOOR_TOL = 0.06
STAND_RING = 3.0
RING_TOL = 0.3
STEP_FLOOR_TOL = 0.001
AUDITS = {"misty": ["--block=430,470,-75,-40"], "redhorn": ["--area=the Redhorn Pass"]}
AUDIT_ROW = re.compile(r"^\s*([\d.]+)\s+(\d+) .{20} +(-?[\d.]+) (\w+)\s+-> +(\d+) .{20} +(-?[\d.]+)\s+(said|UNSAID)\s*$")


def contract(census, world):
    fine = land_samples.load_fine(world)
    cuts = land_samples.load_cuts(world)
    # a room of water stands at its reach's level over its bed (water.json): its floor is read on the water's surface
    walked = water_surface(world, fine)
    box = json.load(open(os.path.join(world, "world.json")))["box"]
    doc = json.load(open(os.path.join(world, "surface.json")))
    heights = json.load(open(os.path.join(world, "heights.json")))
    losers = {pair[1] for pair in heights.get("overlaps", [])}
    squeezed = {str(i) for i in doc.get("stand_does_not_fit", [])}
    # a dock's or pier's planks (water.json `decks`, FIX.481): the game stands the room on them, DECK_OVER_WATER over its water, the land
    # under them let down under the water (water_verdict.dock_decks()): its floor is read on the deck, not on the land
    decks = {str(r): float(v) for r, v in (json.load(open(os.path.join(world, "water.json"))).get("decks") or {}).items()}
    # a room ATOP a special place's model (surface.json `sockets`, FEAT.287): the game stands it on the model's floor, the gem's floor less
    # its sink over the bed (socket_bed.lift_of(), the rule lay() floors it by); the land under it is the bed: read on the land plus that
    lifted = {str(i): lift_of(s, place) for s in (doc.get("sockets") or {}).get("list", ()) if s.get("laid") and s.get("drawn")
              for i, place in s["rooms"].items()}
    rooms = census["rooms"]
    plates_off, floors_off, ring_off = [], [], []
    plates = floors = ring = 0
    for i, p in doc["plates"].items():
        if p.get("kind") == "bridge" or i in losers:
            continue
        water = "water" in p
        if not water and not is_deck(p) and not p.get("afloat") and not waterway.on_slab(p):
            # (a room of water's plate is its water's level, the land under it the bed: not a plate of the land; a dock's is its deck over
            # the water, the land under it the shore: verify.verify_fine() skips both alike)
            plates += 1
            v = land_samples.sample(fine, box, p["c"][0], p["c"][1])
            if abs(v - p["f"]) > 0.05:
                plates_off.append([round(abs(v - p["f"]), 3), i])
        room = rooms.get(i)
        if room is not None and room["frame"] == "" and not room["realised"]:
            floors += 1
            x, y, z = room["at"]
            # (a room of water at its plate's middle: two halves of one cell may be two reaches, met at the cell's middle)
            # (the land as drawn, GroundHeight.at(): the triangles and a cut's side, not the bilinear patch across a cut)
            if waterway.on_slab(p):
                v = p["f"]
            elif i in decks:
                v = decks[i]
            elif water:
                v = land_samples.sample(walked, box, p["c"][0], p["c"][1])
            else:
                v = land_samples.sample_drawn(fine, cuts, box, x / 16.0, -z / 16.0) + lifted.get(i, 0.0)
            if abs(v - y) > FLOOR_TOL:
                floors_off.append([round(abs(v - y), 2), i, room["name"][:24]])
        if i in squeezed or water or is_deck(p) or p.get("afloat") or waterway.on_slab(p):
            continue
        ring += 1
        worst = 0.0
        for k in range(8):
            bearing = k * math.pi / 4.0
            reach = min(STAND_RING, p["rim"][k * len(p["rim"]) // 8])
            east, north = reach * math.cos(bearing), reach * math.sin(bearing)
            want = p["f"] + p["tilt"][0] * east + p["tilt"][1] * north
            v = land_samples.sample(fine, box, p["c"][0] + east / 16.0, p["c"][1] + north / 16.0)
            worst = max(worst, abs(v - want))
        if worst > RING_TOL:
            ring_off.append([round(worst, 1), i, p.get("class", "")])
    steps_off = stepped_floors_off(doc, heights)
    for rows in (plates_off, floors_off, ring_off):
        rows.sort(reverse=True)
    return {"steps": {"checked": steps_off[0], "off": len(steps_off[1]), "rows": steps_off[1]},
            "plates": {"checked": plates, "off": len(plates_off), "rows": plates_off},
            "floors": {"checked": floors, "off": len(floors_off), "rows": floors_off},
            "ring": {"checked": ring, "off": len(ring_off), "squeezed": len(squeezed), "rows": ring_off}}


def stepped_floors_off(surface, heights):
    """(checked, rows): each room of a stepped terrace (surface.json `terraces`, ADR 0180) whose floor in heights.json, where the game stands
    it, is not its plate's floor."""
    rows, checked = [], 0
    for terrace in (surface.get("terraces") or {}).get("list") or ():
        for rid in terrace.get("steps") or {}:
            row, plate = heights["rooms"].get(rid), surface["plates"].get(rid)
            if row is None or plate is None or "floor" not in row:
                continue
            checked += 1
            gap = abs(float(row["floor"]) - float(plate["f"]))
            if gap > STEP_FLOOR_TOL:
                rows.append([round(gap, 3), rid])
    return checked, sorted(rows, reverse=True)


def audit(census_path, map_path):
    out = {}
    for name, selection in AUDITS.items():
        command = [sys.executable, os.path.join(HERE, "height_audit.py"), census_path] + ([map_path] if map_path else []) + selection
        text = subprocess.run(command, capture_output=True, text=True, check=True).stdout
        rows = []
        for line in text.splitlines()[1:]:
            m = AUDIT_ROW.match(line)
            if m:
                rows.append({"gap": float(m.group(1)), "a": m.group(2), "b": m.group(5), "dir": m.group(4), "said": m.group(7) == "said"})
        out[name] = {"over": len(rows), "unsaid": sum(1 for r in rows if not r["said"]), "rows": rows, "head": text.splitlines()[0] if text else ""}
    return out


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    options = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--") and "=" in a)
    if len(args) != 1 or "world" not in options:
        print(__doc__)
        sys.exit(2)
    census_path, world = args[0], options["world"]
    census = json.load(open(census_path))
    if not os.path.exists(os.path.join(world, "corridors.bin")):
        print("WARNING: no corridors.bin in %s (a check-only bake output, not in the store): the corridor checks are skipped" % world, file=sys.stderr)
    with open(os.devnull, "w") as quiet:
        stdout, sys.stdout = sys.stdout, quiet
        try:
            shape = shape_checks.run(census_path, world, 15, options.get("compare"))
        finally:
            sys.stdout = stdout
    mode = json.load(open(os.path.join(world, "world.json"))).get("surface", {}).get("mode", "")
    report = {"world": world, "mode": mode,
              "shape": {k: (v.get("count") if isinstance(v, dict) and "count" in v else v) for k, v in shape.items() if k != "placement_contract"},
              "contract": contract(census, world), "audit": audit(census_path, options.get("map"))}
    if "placement_contract" in shape:
        pc = shape["placement_contract"]
        report["contract"]["compare"] = {k: pc[k] for k in pc if k != "rows"} | {"rows": pc.get("rows", [])[:15]}
    text = json.dumps(report, indent=1)
    if "json" in options:
        with open(options["json"], "w") as handle:
            handle.write(text)
    c = report["contract"]
    print("height invariants (%s, %s): plates off %d of %d; floors off %d of %d; stepped floors off %d of %d; ring off %d of %d; compare %s; audit %s" % (
        world, mode, c["plates"]["off"], c["plates"]["checked"], c["floors"]["off"], c["floors"]["checked"], c["steps"]["off"], c["steps"]["checked"],
        c["ring"]["off"], c["ring"]["checked"],
        c.get("compare", {}).get("count", "-"), {k: "%d (%d unsaid)" % (v["over"], v["unsaid"]) for k, v in report["audit"].items()}))


if __name__ == "__main__":
    main()
