#!/usr/bin/env python3
from __future__ import annotations

import argparse
import gzip
import json
import os
import re
from collections import Counter, defaultdict

from bake.shared import side_key
from bake.shared.paths import ROOT
from bake.side_pieces import side_pieces_file, wall_owners

EXEMPT = re.compile(r"kit:props/|earth_walls|balustrade|garden-wall|trellis|fence|rail|battlement|cave|hewn|cut-rock")
ROLES = ("kit_wall", "kit_door")
LEAST = 1.0
STEP = 0.3
OUTSIDE = 8.0


def walls(world, owners):
    head, rec = side_pieces_file.read(os.path.join(world, "side_pieces.bin"))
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


def census(world):
    with gzip.open(os.path.join(world, "edges.json.gz"), "rt", encoding="utf-8") as handle:
        owners = wall_owners.WallOwners(json.load(handle))
    out = {}
    for (rid, side), pieces in walls(world, owners).items():
        spans = [(low, high) for low, high, *_ in pieces]
        if sum(high - low for low, high in wall_owners.merged(spans)) < LEAST:
            continue
        found = owners.judge(rid, side, spans)
        houses = [c for c in found["claims"] if c.owner in wall_owners.HOUSES]
        out["%s %s" % (rid, side)] = dict(found, frame=owners.frame_of[rid], stepped=stepped(pieces, houses))
    return out


def faults(rows):
    out = {verdict: sorted(side for side, row in rows.items() if row["verdict"] == verdict)
           for verdict in (wall_owners.TOO_LONG, wall_owners.TWO_OWNERS, wall_owners.NO_OWNER, wall_owners.MISSING)}
    return dict(out, stepped=sorted(side for side, row in rows.items() if row["stepped"]))


def joined(now, record):
    known = record["sides"]
    return {fault: more for fault, sides in now.items()
            if (more := sorted(set(sides) - set(known.get(fault, ())) - set(record["kept"] if fault == wall_owners.NO_OWNER else ())))}


def lowered(now, record):
    return {fault: sorted(set(sides) & set(now.get(fault, ()))) for fault, sides in record.items()}


def main():
    ap = argparse.ArgumentParser(description="Who owns each house wall on an outdoor side of a baked world, and which walls run past or step along their house.")
    ap.add_argument("--world", default=os.path.join(ROOT, "data", "world"))
    ap.add_argument("--list", choices=("too_long", "two_owners", "no_owner", "missing", "stepped"))
    ap.add_argument("--lower", metavar="RECORD", help="take the mended sides out of this record; none is ever added")
    args = ap.parse_args()
    rows = census(args.world)
    print(len(rows), "sides", dict(Counter(row["verdict"] for row in rows.values())), sum(row["stepped"] for row in rows.values()), "stepped")
    for side in faults(rows)[args.list] if args.list else ():
        print(side, rows[side]["frame"], rows[side]["unowned"], "; ".join("%s %s %.0f-%.0f" % claim for claim in rows[side]["claims"]))
    if args.lower:
        with open(args.lower, encoding="utf-8") as handle:
            record = json.load(handle)
        record["sides"] = lowered(faults(rows), record["sides"])
        with open(args.lower, "w", encoding="utf-8") as handle:
            handle.write(json.dumps(record, indent=1) + "\n")


if __name__ == "__main__":
    main()
