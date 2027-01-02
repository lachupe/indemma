#!/usr/bin/env python3
from __future__ import annotations

import argparse
import gzip
import json
import os
import re
from collections import Counter, defaultdict

from bake.inputs import town_ring
from bake.shared import keys, side_key
from bake.shared.paths import ROOT
from bake.side_pieces import side_pieces_file, street_rows, wall_owners

EXEMPT = re.compile(r"kit:props/|earth_walls|look/earth|balustrade|garden-wall|trellis|fence|rail|battlement|cave|hewn|cut-rock")
NATURAL = frozenset(("thicket", "rock", "tuft", "stone", "tree", "reed", "scree", "crown", "mound", "log", "rubble", "ice", "limb",
                     "lip_crag", "snow", "mouth", "step", "cobble"))
ROLES = ("kit_wall", "kit_door")
LEAST = 1.0
STEP = 0.3
OUTSIDE = 8.0
HALF_TURN = 32768
LEVEL_TURN = 0.05
RING_KEY = "ring:town/"


def read_gz(world, name):
    with gzip.open(os.path.join(world, name), "rt", encoding="utf-8") as handle:
        return json.load(handle)


def planned_lots(resolve):
    with open(os.path.join(ROOT, "data", "house_kit", "street_plots.json"), encoding="utf-8") as handle:
        return {(str(resolve(key)), lot["side"]): lot for key, lot in json.load(handle).items()}


def ring_runs(head, rec, frame_of):
    placed = side_pieces_file.placed(head, rec)
    frames = [frame_of.get(side_key.rooms_of(key)[0]) if key.startswith(RING_KEY) else None for key in head["edges"]]
    out = defaultdict(list)
    for i, edge in enumerate(rec["edge"].tolist()):
        if not frames[edge]:
            continue
        out[frames[edge]] += ()
        turn = (int(rec["yaw"][i]) % HALF_TURN) / HALF_TURN
        lies = 0 if min(turn, 1.0 - turn) < LEVEL_TURN else 1 if abs(turn - 0.5) < LEVEL_TURN else None
        if lies is not None:
            middle, across = ((float(placed["xy"[n]][i]) + OUTSIDE) / wall_owners.grid.CELL_UNITS for n in (lies, 1 - lies))
            half = rec["w"][i] / 200.0 / wall_owners.grid.CELL_UNITS
            out[frames[edge]].append((lies, across, middle - half, middle + half))
    return dict(out)


def owners_of(world, head, rec, rooms):
    table = read_gz(world, "edges.json.gz")
    frame_of = {rid: name for name, frame in table["frames"].items() for rid in frame["rooms"]}
    named = [rid for rid, room in rooms.items() if town_ring.WALL_SAID.search(str(room.get("text") or ""))]
    resolve = keys.map_resolver()
    return wall_owners.WallOwners(table, planned_lots(resolve), ring_runs(head, rec, frame_of), named, street_rows.rows(resolve))


def walls(head, rec, owners):
    placed = side_pieces_file.placed(head, rec)
    lines = [[(rid, side) for rid, side in side_key.sides_of(key) if rid in owners.rows and owners.rows[rid][wall_owners.SKY] == wall_owners.OPEN]
             for key in head["edges"]]
    built = [not EXEMPT.search(mesh) for mesh in head["meshes"]]
    out = defaultdict(list)
    for i, edge in enumerate(rec["edge"].tolist()):
        if not lines[edge] or head["roles"][rec["role"][i] & 127] not in ROLES or not built[rec["mesh"][i]]:
            continue
        for rid, side in lines[edge]:
            along = wall_owners.axis(side)
            start = wall_owners.line(owners.rows[rid], side)[0][along] * wall_owners.grid.CELL_UNITS - OUTSIDE
            middle, half = float(placed["xy"[along]][i]) - start, rec["w"][i] / 200.0
            low, high = max(0.0, middle - half), min(owners.length(rid, side), middle + half)
            if high > low:
                out[(rid, side)].append((low, high, rec["z"][i] / 100.0 + rec["h"][i] / 100.0, head["roles"][rec["role"][i] & 127]))
    return out


def stepped(pieces, claims):
    gates = [(low, high) for low, high, _, role in pieces if role == "kit_door"]
    for claim in claims:
        inside = [(low, high, top) for low, high, top, _ in pieces if min(high, claim.high) - max(low, claim.low) > 0]
        places = [at for at in ((low + high) / 2.0 for low, high, _ in inside) if not any(low <= at <= high for low, high in gates)]
        tops = [max(top for low, high, top in inside if low <= at <= high) for at in places]
        if tops and max(tops) - min(tops) > STEP:
            return True
    return False


def under_the_sky(room):
    return not room["indoor"] and not room["kit_roofed"] and room["look_sky"] == "open"


def outside_places(head, rec, rooms, framed):
    sides = [[(rid, side) for rid, side in side_key.sides_of(key) if rid not in framed and rid in rooms and under_the_sky(rooms[rid])]
             for key in head["edges"]]
    raised = [mesh not in NATURAL for mesh in head["meshes"]]
    built, house = set(), set()
    for edge, mesh, role in set(zip(rec["edge"].tolist(), rec["mesh"].tolist(), (rec["role"] & 127).tolist(), strict=True)):
        if sides[edge] and raised[mesh]:
            built.update(sides[edge])
            if head["roles"][role] in ROLES and not EXEMPT.search(head["meshes"][mesh]):
                house.update(sides[edge])
    return built, house


def world_of(world):
    head, rec = side_pieces_file.read(os.path.join(world, "side_pieces.bin"))
    rooms = read_gz(world, "rooms.json.gz")["rooms"]
    return head, rec, rooms, owners_of(world, head, rec, rooms)


def census(world):
    head, rec, _, owners = world_of(world)
    return judged(head, rec, owners)


def judged(head, rec, owners):
    out = {}
    for (rid, side), pieces in walls(head, rec, owners).items():
        spans = [(low, high) for low, high, *_ in pieces]
        if sum(high - low for low, high in wall_owners.merged(spans)) < LEAST:
            continue
        found = owners.judge(rid, side, spans)
        houses = [c for c in found["claims"] if c.owner in wall_owners.HOUSES]
        out["%s %s" % (rid, side)] = dict(found, frame=owners.frame_of[rid], stepped=stepped(pieces, houses))
    return out


def faults(rows):
    out = {verdict: sorted(side for side, row in rows.items() if row["verdict"] == verdict)
           for verdict in (wall_owners.TOO_LONG, wall_owners.TWO_OWNERS, wall_owners.NO_OWNER, wall_owners.BUILT_OPEN)}
    out[wall_owners.NO_OWNER] = sorted(out[wall_owners.NO_OWNER] + out.pop(wall_owners.BUILT_OPEN))
    return dict(out, stepped=sorted(side for side, row in rows.items() if row["stepped"]))


def listed(rows, name):
    classes = (wall_owners.NO_OWNER, wall_owners.BUILT_OPEN, wall_owners.TOWN_GROUND)
    if name in classes:
        return sorted(side for side, row in rows.items() if row["verdict"] == name)
    if name in (wall_owners.RING, wall_owners.LOT, wall_owners.COVERED, wall_owners.ROW):
        return sorted(side for side, row in rows.items() if any(claim.owner == name for claim in row["claims"]))
    return faults(rows)[name]


def joined(now, record):
    known = record["sides"]
    kept = {wall_owners.NO_OWNER: record["kept"], wall_owners.TOO_LONG: record["kept_past_house"], "stepped": record["kept_stepped"]}
    return {fault: more for fault, sides in now.items() if (more := sorted(set(sides) - set(known.get(fault, ())) - set(kept.get(fault, ()))))}


def lowered(now, record):
    return {fault: sorted(set(sides) & set(now.get(fault, ()))) for fault, sides in record.items()}


def main():
    ap = argparse.ArgumentParser(description="Who owns each house wall on an outdoor side of a baked world, and which walls run past or step along their house.")
    ap.add_argument("--world", default=os.path.join(ROOT, "data", "world"))
    ap.add_argument("--list", choices=("too_long", "two_owners", "no_owner", "stepped", "built_open", "town_ground", "ring", "street_plot", "covered", "street_row"))
    ap.add_argument("--lower", metavar="RECORD", help="take the mended sides out of this record; none is ever added")
    args = ap.parse_args()
    head, rec, rooms, owners = world_of(args.world)
    rows = judged(head, rec, owners)
    print(len(rows), "sides", dict(Counter(row["verdict"] for row in rows.values())), sum(row["stepped"] for row in rows.values()), "stepped")
    print("owned by", dict(Counter(owner for row in rows.values() if row["verdict"] == wall_owners.OWNED for owner in {claim.owner for claim in row["claims"]})))
    built, house = outside_places(head, rec, rooms, owners.rows)
    print("outside every place, reported and not judged:", len(built), "built sides,", len(house), "with a house wall")
    for side in listed(rows, args.list) if args.list else ():
        print(side, rows[side]["frame"], rows[side]["unowned"], "; ".join("%s %s %.0f-%.0f" % claim for claim in rows[side]["claims"]))
    if args.lower:
        with open(args.lower, encoding="utf-8") as handle:
            record = json.load(handle)
        record = dict(record, sides=lowered(faults(rows), record["sides"]))
        with open(args.lower, "w", encoding="utf-8") as handle:
            handle.write(json.dumps(record, indent=1) + "\n")


if __name__ == "__main__":
    main()
