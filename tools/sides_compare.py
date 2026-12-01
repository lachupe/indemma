#!/usr/bin/env python3
"""Two sides readings (sd-2) of the same rooms side by side: which reader to use for the bulk run.

  tools/sides_compare.py --map=MAP REF_OUT OTHER_OUT [--show=N --seed=S]

REF_OUT and OTHER_OUT are run folders' `out` directories (the readers' raw JSONL). Each line goes through
tools/room_reading.py's own check (sides_checked), so what is compared is what `store` would keep. Reports, per reader:
lines kept, rows written and dropped (and why), rows and features a room; and between them, per room and side:
  - the same side named by both, and of those the same kind family, the same sense (up/down/level/null), the same where;
  - sides only one of them names (here-sides only: what the catalogue and the bake would take);
  - features: the same kind in the same room, and features only one of them names.
--show prints N rooms where they disagree on a here-side or a feature, with the room's words, to judge by hand."""
from __future__ import annotations

import argparse
import collections
import glob
import json
import os
import random
import re
import sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake import paths as store_paths  # noqa: E402  (the default map, S1)

ROOT = store_paths.ROOT
sys.path.insert(0, os.path.join(ROOT, "tools"))

FAMILY = {"sheer_cliff": "face", "steep_slope": "slope", "slope": "slope", "gentle_slope": "slope", "scree": "scree",
          "ledge": "ledge", "chasm": "cut", "gorge": "cut", "waterfall": "water", "bank": "bank", "water": "water",
          "wooded": "wooded", "open": "open", "built": "built", "other": "other"}
STRONG = {"sheer_cliff", "steep_slope", "chasm", "gorge", "ledge", "scree"}     # what the catalogue/bake would use


def readings(rr, mm, index, out_dir):
    census, problems = collections.Counter(), []
    paths = sorted(glob.glob(os.path.join(out_dir, "*.jsonl")))
    kept = {}
    for f, n, line, r in rr.checked_lines(paths, problems, census):
        if not rr.is_sides(r):
            continue
        census["lines"] += 1
        got, why = rr.sides_checked(mm, index, r, census)
        if got:
            kept[got["key"]] = got
        else:
            census["lines not kept: " + why] += 1
    return kept, census


def main(argv=None):
    from bake import room_reading as rr
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--map", default=store_paths.map_path())
    ap.add_argument("ref")
    ap.add_argument("other")
    ap.add_argument("--show", type=int, default=0)
    ap.add_argument("--seed", type=int, default=1)
    a = ap.parse_args(argv)
    mm = rr.load(a.map)
    keys, index = rr.by_key(mm)
    A, ca = readings(rr, mm, index, a.ref)
    B, cb = readings(rr, mm, index, a.other)
    for name, kept, c in (("ref", A, ca), ("other", B, cb)):
        rows = sum(len(r["sides"]) for r in kept.values())
        feats = sum(len(r.get("features") or []) for r in kept.values())
        drops = {k: v for k, v in c.items() if k.startswith(("dropped", "features dropped", "lines not kept"))}
        print("%-5s lines %d kept %d; side rows written %d kept %d (%.2f a room); features written %d kept %d (%.2f a room); "
              "self basis stated/implied %d" % (name, c["lines"], len(kept), c["rows: written"], rows, rows / max(len(kept), 1),
                                                c["features: written"], feats, feats / max(len(kept), 1),
                                                sum(1 for r in kept.values() if r["self"]["basis"] in ("stated", "implied"))))
        print("      dropped:", dict(sorted(drops.items(), key=lambda kv: -kv[1])))
    both = sorted(set(A) & set(B))
    print("rooms both kept: %d" % len(both))
    t = collections.Counter()
    disagree = []
    for k in both:
        ra = {r["side"]: r for r in A[k]["sides"]}
        rb = {r["side"]: r for r in B[k]["sides"]}
        bad = False
        for side in set(ra) | set(rb):
            x, y = ra.get(side), rb.get(side)
            if x and y:
                t["sides both"] += 1
                t["same family"] += FAMILY[x["kind"]] == FAMILY[y["kind"]]
                t["same kind"] += x["kind"] == y["kind"]
                t["same sense"] += x["sense"] == y["sense"]
                t["same where"] += x["where"] == y["where"]
                if x["where"] == "here" and (x["kind"] in STRONG) != (y["kind"] in STRONG):
                    t["strong here-side in one only"] += 1
                    bad = True
            else:
                r = x or y
                if r["where"] == "here" and r["kind"] in STRONG:
                    t["strong here-side only in " + ("ref" if x else "other")] += 1
                    bad = True
                t["side only in " + ("ref" if x else "other")] += 1
        if A[k]["self"]["on"] == B[k]["self"]["on"]:
            t["same self.on"] += 1
        fa = collections.Counter(f["kind"] for f in A[k].get("features") or [] if f["where"] != "far")
        fb = collections.Counter(f["kind"] for f in B[k].get("features") or [] if f["where"] != "far")
        t["features both (same kind, same room)"] += sum((fa & fb).values())
        t["features only in ref"] += sum((fa - fb).values())
        t["features only in other"] += sum((fb - fa).values())
        if fa != fb:
            bad = True
        if bad:
            disagree.append(k)
    n = t["sides both"]
    print("\nsides named by both: %d; same family %d (%.0f%%), same kind %d (%.0f%%), same sense %d (%.0f%%), same where %d (%.0f%%)"
          % (n, t["same family"], 100.0 * t["same family"] / max(n, 1), t["same kind"], 100.0 * t["same kind"] / max(n, 1),
             t["same sense"], 100.0 * t["same sense"] / max(n, 1), t["same where"], 100.0 * t["same where"] / max(n, 1)))
    for k in ("side only in ref", "side only in other", "strong here-side only in ref", "strong here-side only in other",
              "strong here-side in one only", "same self.on", "features both (same kind, same room)", "features only in ref",
              "features only in other"):
        print("  %-40s %d" % (k, t[k]))
    print("rooms with a disagreement that matters (a strong here-side or a feature): %d of %d" % (len(disagree), len(both)))
    for k in random.Random(a.seed).sample(disagree, min(a.show, len(disagree))):
        i = index[k]
        brief = lambda r: {"sides": ["%s %s %s %s" % (s["side"], s["kind"], s["sense"], s["where"]) for s in r["sides"]],
                           "self": r["self"]["on"],
                           "features": ["%s %s %s" % (f["kind"], f.get("side"), f["where"]) for f in r.get("features") or []]}
        print("\n%s %d %s (%s)\n  ref:   %s\n  other: %s\n  desc: %s" % (k, i, mm[i]["name"], mm[i]["terrain"], json.dumps(brief(A[k])),
                                                                    json.dumps(brief(B[k])), re.sub(r"\s+", " ", mm[i]["desc"])[:650]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
