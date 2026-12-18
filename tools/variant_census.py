#!/usr/bin/env python3
"""Which installed models are drawn by nothing, and which kinds of thing have many models but draw one nearly everywhere.

    tools/variant_census.py [--list=FILE] [--world=DIR] [--top=N]

Reads the asset list (tools/asset_list.py build) and, for the sides, the release bake's side_pieces.bin. Report only: exit 0
whatever it finds (ADR 0152); 2 when an input is missing.

dead     a piece nothing draws: status unused or rule-only, or `named` only by the catalogue listings (CATALOGUE_ONLY), which
         place nothing. The asset list counts these as `named`, so its "built, not used" number is the small one.
sides    per side mesh (data/props/side_families.json): the models its family holds and each one's share of the placed pieces,
         counted from the variant the bake wrote in each record (ADR 0331); a mesh of LOPSIDED_MODELS or more models drawing one
         for more than LOPSIDED_SHARE of its pieces is marked, unless its family row names why (`why`); the installed pieces
         whose key names the mesh but which no side can draw.
"""
from __future__ import annotations

import argparse
import collections
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path[:0] = [ROOT, HERE]

from tools import asset_list  # noqa: E402

CATALOGUE_ONLY = frozenset({"model_doors:models", "tree_trial:_comment"})
UNDRAWN = frozenset({"unused", "rule-only"})
LOPSIDED_MODELS = 3
LOPSIDED_SHARE = 0.6


def is_dead(piece):
    if piece["status"] in UNDRAWN:
        return True
    return piece["status"] == "named" and set(piece.get("named_by", [])) <= CATALOGUE_ONLY


def dead_by_kit(pieces):
    by = collections.defaultdict(list)
    for name, piece in pieces.items():
        if is_dead(piece):
            by[piece.get("kit") or "(no kit)"].append(name)
    return {kit: sorted(names) for kit, names in by.items()}


def side_shares(families, placed):
    """{mesh: {pieces, shares {model: share}, lopsided}} from `placed` {(mesh, variant): pieces}."""
    out = {}
    for mesh, row in families.items():
        models = row["models"]
        counts = collections.Counter()
        for (name, variant), n in placed.items():
            if name == mesh and variant < len(models):
                counts[models[variant]] += n
        total = sum(counts.values())
        if total == 0:
            continue
        shares = {m: counts[m] / total for m in counts}
        lopsided = len(set(models)) >= LOPSIDED_MODELS and max(shares.values()) > LOPSIDED_SHARE and not row.get("why")
        out[mesh] = {"pieces": total, "shares": shares, "lopsided": lopsided}
    return out


def unreached(mesh, models_of, pieces):
    drawable = {m for models in models_of.values() for m in models}
    return sorted(n for n in pieces if mesh in n.split("_") and n not in drawable)


def placed_by_mesh(world):
    head, records = asset_list.side_records(os.path.join(world, "side_pieces.bin"))
    names = head["meshes"]
    return collections.Counter((names[m], v) for m, _, v in records if m < len(names))


def report(data, families, placed, top):
    lines = []
    dead = dead_by_kit(data["pieces"])
    total = sum(len(v) for v in dead.values())
    lines.append("drawn by nothing: %d of %d installed pieces" % (total, len(data["pieces"])))
    for kit, names in sorted(dead.items(), key=lambda kv: (-len(kv[1]), kv[0]))[:top]:
        lines.append("  %-34s %3d  %s" % (kit, len(names), ", ".join(names[:3])))
    lines.append("")
    lines.append("sides: models a mesh can draw, share of its placed pieces")
    models_of = {mesh: row["models"] for mesh, row in families.items()}
    for mesh, row in sorted(side_shares(families, placed).items(), key=lambda kv: -kv[1]["pieces"]):
        models = sorted(row["shares"].items(), key=lambda kv: -kv[1])
        cut = ", ".join("%s %.0f%%" % (m, 100 * s) for m, s in models)
        mark = "  LOPSIDED" if row["lopsided"] else ""
        lines.append("  %-12s %7d pieces, %d model(s): %s%s" % (mesh, row["pieces"], len(models), cut, mark))
        if len(models) < 3:
            left = unreached(mesh, models_of, data["pieces"])
            if left:
                lines.append("               installed, drawable by no side: %d (%s)" % (len(left), ", ".join(left[:4])))
    return lines


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--list", default="")
    ap.add_argument("--world", default=os.path.join(ROOT, "data", "world"))
    ap.add_argument("--top", type=int, default=15)
    a = ap.parse_args(argv)
    data = asset_list.read(a.list or os.path.join(asset_list.out_dir(), "latest.json.gz"))
    if data is None or not os.path.exists(os.path.join(a.world, "side_pieces.bin")):
        print("variant_census: need the asset list and a world with side_pieces.bin", file=sys.stderr)
        return 2
    families = asset_list.read(os.path.join(ROOT, asset_list.FAMILIES))["families"]
    print("\n".join(report(data, families, placed_by_mesh(a.world), a.top)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
