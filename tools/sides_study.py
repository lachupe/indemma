#!/usr/bin/env python3
"""How the sources of the feature catalogue and the reasons of reading_targets hold up against a sides reading (sd-2).

  tools/sides_study.py --keys=RUN/keys_all.txt --before=RUN/features_before.json.gz --targets=RUN/targets_before.json
                       [--control=RUN/keys_control.txt] [--sample=N --seed=S]

For the rooms of a sides run (stored in data/world/readings/sides), compares
  - each catalogue entry made BEFORE the run (--before: features.json.gz as it was), by source and trust: does the
    sides reader find the same thing (the same kind family, on the same side or `here`)? That is how far each source
    is backed by the careful reader;
  - each unconfirmed description hit (the regex alone): backed or not;
  - each reason of reading_targets (--targets as it was), and the control rooms with no reason: how often the reader
    found something worth drawing or baking there (a sheer, steep, chasm, gorge, ledge or scree side at the room's
    own edge, or a feature here or next), and how often the reason's own claim held (a jump side read steep or
    sheer, a way up or down read as a face, an extreme floor read as a summit, ridge, cliff top or gully...).
--sample prints N random side and feature rows with the room's words, to check the reader by hand."""
from __future__ import annotations

import argparse
import collections
import gzip
import json
import os
import random
import re
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import paths as store_paths  # noqa: E402  (the default map, S1)

ROOT = store_paths.ROOT
sys.path.insert(0, os.path.join(ROOT, "tools"))

# a catalogue kind -> what of a sides reading backs it
def backs(kind, side, sr):
    rows = [r for r in sr.get("sides") or [] if r.get("where") == "here"]
    feats = [f for f in sr.get("features") or [] if f.get("where") in ("here", "next")]
    on = (sr.get("self") or {}).get("on")
    near = lambda s: side == "here" or s is None or s == side or s == "here"
    if kind == "cliff":
        return any((r["kind"] in ("sheer_cliff", "steep_slope", "chasm", "gorge") or (r["kind"] in ("slope", "scree", "ledge") and r.get("way") == "climbs"))
                   and near(r["side"]) for r in rows) or on in ("cliff_foot", "cliff_top", "ledge")
    if kind == "drop":
        return any(r["kind"] in ("sheer_cliff", "steep_slope", "chasm", "gorge") and r.get("sense") != "up" and near(r["side"]) for r in rows) \
            or on in ("cliff_top", "ledge")
    if kind == "cleft":
        return any(r["kind"] in ("chasm", "gorge") and near(r["side"]) for r in rows) or on == "gully" or \
            any(f["kind"] == "cleft" and near(f.get("side")) for f in feats)
    if kind in ("boulder", "boulder_field"):
        return any(f["kind"] in ("boulders", "scree") for f in feats) or any(r["kind"] == "scree" for r in rows)
    if kind == "scree":
        return any(f["kind"] in ("scree", "boulders") for f in feats) or any(r["kind"] == "scree" for r in rows)
    if kind == "ledge":
        return on == "ledge" or any(r["kind"] == "ledge" for r in rows) or any(f["kind"] == "ledge" for f in feats)
    if kind == "thicket":
        return any(f["kind"] == "thicket" for f in feats) or any(r["kind"] == "wooded" and near(r["side"]) for r in rows)
    return any(f["kind"] == kind and near(f.get("side")) for f in feats)


def found(sr):
    rows = [r for r in sr.get("sides") or [] if r.get("where") == "here" and r["kind"] in
            ("sheer_cliff", "steep_slope", "chasm", "gorge", "ledge", "scree", "waterfall")]
    feats = [f for f in sr.get("features") or [] if f.get("where") in ("here", "next")]
    on = (sr.get("self") or {}).get("on")
    return bool(rows or feats or on in ("cliff_top", "cliff_foot", "ledge", "gully", "summit", "ridge"))


def claim_held(reason, detail, sr):
    rows = [r for r in sr.get("sides") or [] if r.get("where") in ("here", "next")]
    on = (sr.get("self") or {}).get("on")
    if reason == "height_jump":
        sides = {"n": "north", "e": "east", "s": "south", "w": "west"}
        want = {sides[d.split()[0]] for d in detail if d.split()[0] in sides}
        for d in detail:
            if d.startswith("bake "):
                want |= {sides[x.split()[0]] for x in re.findall(r"[nesw] \w+", d[5:])}
        return any(r["side"] in want and r["kind"] in ("sheer_cliff", "steep_slope", "chasm", "gorge", "slope", "ledge", "scree")
                   for r in rows) or on in ("cliff_top", "cliff_foot", "ledge", "slope")
    if reason == "updown":
        return any(r["side"] in ("up", "down") for r in rows) or on in ("cliff_top", "cliff_foot", "ledge", "slope", "gully")
    if reason == "height_extreme":
        return on in ("summit", "ridge", "cliff_top", "plateau", "gully", "valley_floor", "cliff_foot", "ledge") or \
            any(r["kind"] in ("sheer_cliff", "steep_slope", "chasm", "gorge") for r in rows)
    return found(sr)


def main(argv=None):
    import feature_catalogue as fc
    from bake.inputs import pandora_survey
    from bake.shared import keys as room_keys
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--map", default=store_paths.map_path())
    ap.add_argument("--keys", required=True)
    ap.add_argument("--control", default=None)
    ap.add_argument("--before", required=True)
    ap.add_argument("--targets", required=True)
    ap.add_argument("--sample", type=int, default=0)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--disagree", type=int, default=0, help="print N catalogue entries the reader does not back")
    a = ap.parse_args(argv)
    mm = pandora_survey.load_mmapper(a.map)
    rk = room_keys.overlay_keys(mm)
    by_rk = {k: i for i, k in rk.items()}
    ck = room_keys.overlay_keys(mm)
    sides = fc.load_sides(mm, os.path.join(ROOT, "data", "world", "readings", "sides"), a.map)
    ids = [by_rk[k.strip()] for k in open(a.keys) if k.strip() in by_rk]
    control = {by_rk[k.strip()] for k in open(a.control) if k.strip() in by_rk} if a.control else set()
    before = json.load(gzip.open(a.before, "rt"))["rooms"]
    targets = json.load(open(a.targets))["rooms"]
    read = [i for i in ids if i in sides]
    print("rooms in the run %d, read and stored %d" % (len(ids), len(read)))

    src = collections.defaultdict(lambda: [0, 0])
    for i in read:
        room = before.get(ck[i]) or {}
        for e in room.get("features") or []:
            if e["kind"] in ("door", "secret_exit", "pass"):
                continue
            label = "%s/%s" % (e["source"], e.get("trust"))
            src[label][1] += 1
            src[label][0] += backs(e["kind"], e["side"], sides[i])
            src["kind " + e["kind"]][1] += 1
            src["kind " + e["kind"]][0] += backs(e["kind"], e["side"], sides[i])
        for h in room.get("unconfirmed") or []:
            src["regex alone (unconfirmed)"][1] += 1
            src["regex alone (unconfirmed)"][0] += backs(h["kind"], h["side"], sides[i])
    print("\nThe catalogue's entries before the run, backed by the sides reader:")
    for label, (ok, n) in sorted(src.items(), key=lambda kv: (not kv[0].startswith("kind"), kv[0])):
        print("  %-34s %4d of %4d  %3.0f%%" % (label, ok, n, 100.0 * ok / max(n, 1)))

    print("\nThe reasons: rooms where the reader found something here, and where the reason's own claim held:")
    by_reason = collections.defaultdict(list)
    for i in read:
        t = targets.get(ck[i])
        if i in control or not t:
            by_reason["control (no reason)"].append((i, None))
            continue
        for reason, detail in t["reasons"].items():
            by_reason[reason].append((i, detail))
    for reason, rows in sorted(by_reason.items()):
        n = len(rows)
        f = sum(found(sides[i]) for i, _ in rows)
        h = sum(claim_held(reason, d or [], sides[i]) for i, d in rows)
        print("  %-22s rooms %3d  found %3d (%3.0f%%)  claim held %3d (%3.0f%%)" % (reason, n, f, 100.0 * f / n, h, 100.0 * h / n))

    census = collections.Counter()
    for i in read:
        sr = sides[i]
        for r in sr.get("sides") or []:
            census["side %s %s" % (r["kind"], r["where"])] += 1
        for f in sr.get("features") or []:
            census["feature %s %s" % (f["kind"], f["where"])] += 1
        census["self " + str((sr.get("self") or {}).get("on"))] += 1
    print("\nWhat the reader wrote (%d rooms):" % len(read))
    for k, v in sorted(census.items(), key=lambda kv: -kv[1])[:45]:
        print("  %-30s %d" % (k, v))

    if a.disagree:
        rnd = random.Random(a.seed)
        rows = [(i, e) for i in read for e in (before.get(ck[i]) or {}).get("features") or []
                if e["kind"] in ("cliff", "drop", "cleft", "thicket", "cave_mouth", "boulder", "standing_stones") and not backs(e["kind"], e["side"], sides[i])]
        for n, (i, e) in enumerate(rnd.sample(rows, min(a.disagree, len(rows))), 1):
            print("\nD%d %d %s (%s) catalogue %s/%s %s side=%s way=%s quote=%r\n  reader: %s\n  desc: %s" % (
                n, i, mm[i]["name"], mm[i]["terrain"], e["source"], e.get("trust"), e["kind"], e["side"], e.get("way"), e["quote"][:80],
                json.dumps({"sides": sides[i].get("sides"), "self": (sides[i].get("self") or {}).get("on")}, ensure_ascii=False)[:600],
                re.sub(r"\s+", " ", mm[i]["desc"])[:600]))
    if a.sample:
        flat = []
        for i in read:
            for r in sides[i].get("sides") or []:
                flat.append((i, "side", r))
            for f in sides[i].get("features") or []:
                flat.append((i, "feature", f))
        for n, (i, what, r) in enumerate(random.Random(a.seed).sample(flat, min(a.sample, len(flat))), 1):
            print("\n#%d %d %s (%s) %s %s\n  desc: %s" % (n, i, mm[i]["name"], mm[i]["terrain"], what,
                                                       json.dumps(r, ensure_ascii=False), re.sub(r"\s+", " ", mm[i]["desc"])[:700]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
