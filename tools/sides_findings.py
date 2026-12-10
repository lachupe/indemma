#!/usr/bin/env python3
"""Do the neighbours back a finding? Step two of the sides reading (reading_targets.py `near_finding`), checked.

  tools/sides_findings.py --step1=RUN1/keys_all.txt [--show=N --seed=S]

A finding (reading_targets.findings()) is what a stored sides reading of a step-one room found that would change the
map. Each is set against the stored sides readings of the rooms round it (its exits' rooms and the cells round it on
its level):
  - a strong side (sheer cliff, chasm, gorge, ledge, scree on side S at the room's edge):
      backed      the room ACROSS S reads a face toward us (a strong or steep side on the opposite side, or stands on
                  a cliff top, cliff foot, ledge, gully or slope), or a room BESIDE us reads a strong or steep side on
                  the same side S (the face runs on along the line);
      against     the room across S reads its side toward us as open, gentle or level ground at its own edge, and
                  nothing round backs it;
      silent      no neighbour read, or none says either;
  - a feature (cleft, ledge, overhang, spire, arch, cave mouth): backed when a neighbour reads the same kind (a cleft
    also by a chasm or gorge side or a gully under its feet; a cave mouth also by a neighbour in a cave), else silent.
Neighbours that are not read (indoors, or left out) are counted apart."""
from __future__ import annotations

import argparse
import collections
import json
import os
import random
import re
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.shared import paths as store_paths  # noqa: E402  (the default map, S1)
from bake.shared import vocab  # noqa: E402

ROOT = store_paths.ROOT
sys.path.insert(0, os.path.join(ROOT, "tools"))

STEP = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0),
        "northeast": (1, 1), "northwest": (-1, 1), "southeast": (1, -1), "southwest": (-1, -1)}
OPP = {"north": "south", "south": "north", "east": "west", "west": "east", "northeast": "southwest",
       "southwest": "northeast", "northwest": "southeast", "southeast": "northwest", "up": "down", "down": "up"}
LETTER = vocab.letters()
FACE = {"sheer_cliff", "steep_slope", "chasm", "gorge", "ledge", "scree"}
FACE_ON = {"cliff_top", "cliff_foot", "ledge", "gully", "slope"}
FLAT = {"open", "gentle_slope"}


def main(argv=None):
    from bake.inputs import pandora_match as pm
    import reading_targets as rt
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--map", default=store_paths.map_path())
    ap.add_argument("--readings", default=os.path.join(ROOT, "data", "world", "readings"))
    ap.add_argument("--step1", required=True, help="the step-one run's keys (the findings come from these rooms)")
    ap.add_argument("--show", type=int, default=0)
    ap.add_argument("--seed", type=int, default=1)
    a = ap.parse_args(argv)
    ctx = rt.context(a.map, a.readings)
    mm, read = ctx["mm"], ctx["sides_read"]
    by_rk = {k: i for i, k in ctx["rkeys"].items()}
    step1 = {by_rk[k.strip()] for k in open(a.step1) if k.strip() in by_rk}
    at = collections.defaultdict(list)
    for i, r in mm.items():
        at[(r["x"], r["y"], r["z"])].append(i)

    def across(i, side):
        """The rooms across a side: the exit that way, else the cell next door on the level (up/down: the exit only)."""
        r = mm[i]
        t = set(r["exs"].get(LETTER.get(side, "?"), []) or [])
        if not t and side in STEP:
            dx, dy = STEP[side]
            t = set(at.get((r["x"] + dx, r["y"] + dy, r["z"]), ()))
        return {j for j in t if j in mm and j != i}

    def ring(i):
        r = mm[i]
        near = {t for ts in r["exs"].values() for t in ts if t in mm}
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                near.update(at.get((r["x"] + dx, r["y"] + dy, r["z"]), ()))
        return near - {i}

    tally = collections.Counter()
    rows = []
    found = rt.findings({"sides_read": {i: read[i] for i in step1 if i in read}, "sides": ctx["sides"]})
    for i, whats in found.items():
        sr = read[i]
        near = ring(i)
        unread = [j for j in near if j not in read]
        tally["neighbours"] += len(near)
        tally["neighbours not read"] += len(unread)
        for r in sr.get("sides") or []:
            if r.get("where") != "here" or r.get("kind") not in rt.STRONG_SIDE:
                continue
            letter = LETTER.get(r["side"])
            baked = ctx["sides"].get(i, "")
            if letter and len(baked) == 4 and letter in "nesw" and baked["nesw".index(letter)] in ("C", "T"):
                continue                                   # the bake draws it already: no finding
            side = r["side"]
            over = across(i, side)
            beside = near - over
            why, verdict = [], "silent"
            for j in over & set(read):
                o = read[j]
                toward = [x for x in o.get("sides") or [] if x["side"] == OPP.get(side) and x.get("where") in ("here", "next")]
                if any(x["kind"] in FACE for x in toward) or (o.get("self") or {}).get("on") in FACE_ON:
                    verdict = "backed"
                    why.append("across %d %s" % (j, ", ".join("%s %s" % (x["kind"], x.get("sense")) for x in toward) or o["self"]["on"]))
                elif any(x["kind"] in FLAT and x.get("where") == "here" for x in toward) and verdict == "silent":
                    verdict = "against"
                    why.append("across %d reads %s toward us" % (j, ", ".join(x["kind"] for x in toward)))
            if verdict != "backed":
                for j in beside & set(read):
                    if any(x["side"] == side and x["kind"] in FACE and x.get("where") in ("here", "next") for x in read[j].get("sides") or []):
                        verdict = "backed"
                        why.append("beside %d also %s" % (j, side))
                        break
            if verdict == "silent" and not (over | beside) & set(read):
                verdict = "silent (no neighbour read)"
            tally["side %s: %s" % (r["kind"], verdict)] += 1
            tally["sides " + verdict.split(" ")[0]] += 1
            rows.append((i, "side %s %s %s" % (side, r["kind"], r.get("sense")), verdict, why, r.get("quote", "")))
        for f in sr.get("features") or []:
            if f.get("kind") not in rt.STRONG_FEATURE or f.get("where") not in ("here", "next"):
                continue
            k = f["kind"]
            why = []
            for j in near & set(read):
                o = read[j]
                same = [x for x in o.get("features") or [] if x["kind"] == k]
                if same or (k == "cleft" and (any(x["kind"] in ("chasm", "gorge") for x in o.get("sides") or []) or o["self"]["on"] == "gully")) \
                        or (k == "ledge" and (o["self"]["on"] == "ledge" or any(x["kind"] == "ledge" for x in o.get("sides") or []))):
                    why.append("%d %s" % (j, k))
            if k == "cave_mouth":
                why += ["%d is a %s room" % (j, mm[j]["terrain"]) for j in near if mm[j]["terrain"] in ("CAVERN", "TUNNEL")]
            verdict = "backed" if why else ("silent" if near & set(read) else "silent (no neighbour read)")
            tally["feature %s: %s" % (k, verdict)] += 1
            tally["features " + verdict.split(" ")[0]] += 1
            rows.append((i, "feature %s %s" % (k, f.get("side") or "here"), verdict, why, f.get("quote", "")))
    print("findings in %d step-one rooms; %d neighbours, %d of them not read" % (len(found), tally["neighbours"], tally["neighbours not read"]))
    for k in sorted(k for k in tally if k.startswith(("sides ", "features "))):
        print("  %-28s %d" % (k, tally[k]))
    for k in sorted(k for k in tally if k.startswith(("side ", "feature "))):
        print("    %-36s %d" % (k, tally[k]))
    for i, what, verdict, why, quote in random.Random(a.seed).sample(rows, min(a.show, len(rows))):
        print("\n%d %s (%s): %s -> %s %s\n  quote: %s\n  desc: %s" % (i, mm[i]["name"], mm[i]["terrain"], what, verdict, why[:3], quote,
                                                                   re.sub(r"\s+", " ", mm[i]["desc"])[:420]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
