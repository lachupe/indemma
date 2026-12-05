#!/usr/bin/env python3
"""The up/down steps' measure (FEAT.74): every up or down exit between two rooms whose rects touch (a side or a corner), on any world.

For each pair: the rise (the upper floor over the lower, heights.json), the step the table asks (planes_faces.step_of(neighbour=True)
on the two rooms' words; a number in the words is not read here), and whether the side between them carries a cut (cuts.bin: the
share of the shared stretch's rows of points, within a few points of the cell line, with a cut edge; a corner pair: the upper room's
two sides toward the lower). Pairs a compass exit also walks are counted apart (no cut is meant there), and so are water rooms and
rooms drawn on a lift (census `lift`: a flet, a realised storey).

  under_step      rise under the table's step (by more than 0.06)
  no_cut          the side (sides) under half covered by a cut
  under_no_cut    both: the pairs that do not read as a step (the count asked, 2026-10-21)
  upside_down     the "upper" room is the lower

  python3 tools/updown_steps.py CENSUS.json --world=WORLD --map=MAP.xml [--list=N] [--json=FILE]
"""
import collections
import json
import math
import os
import re
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
from bake import exit_rule  # noqa: E402
from bake import vocab  # noqa: E402

WATER = vocab.terrain("water_and_under")
COMPASS = ("north", "east", "south", "west")
REACH = 4            # points either side of the cell line looked at for a cut (the line wanders STEP_WOBBLE, 2.5 units)
COVERED = 0.5


def step_words():
    return vocab.planes_faces_steps("neighbour")   # data/vocab/step_words.json, planes_faces.py's neighbour column


def descs_of(path):
    txt = open(path, encoding="utf-8").read()
    out = {}
    for m in re.finditer(r'<room id="(\d+)"[^>]*name="([^"]*)">(.*?)</room>', txt, re.S):
        d = re.search(r"<description>(.*?)</description>", m.group(3), re.S)
        out[m.group(1)] = (d.group(1) if d else "").replace("\n", " ")
    return out


def shared(ra, rb):
    ax0, ay0, aw, ah = ra
    bx0, by0, bw, bh = rb
    ov_x = min(ax0 + aw, bx0 + bw) - max(ax0, bx0)
    ov_y = min(ay0 + ah, by0 + bh) - max(ay0, by0)
    e = 1e-6
    if ov_y > e and abs(ax0 + aw - bx0) < e:
        return "e"
    if ov_y > e and abs(bx0 + bw - ax0) < e:
        return "w"
    if ov_x > e and abs(ay0 + ah - by0) < e:
        return "n"
    if ov_x > e and abs(by0 + bh - ay0) < e:
        return "s"
    return None


def corner(ra, rb):
    ax0, ay0, aw, ah = ra
    bx0, by0, bw, bh = rb
    e = 1e-6
    out = []
    if abs(bx0 - (ax0 + aw)) < e:
        out.append("e")
    elif abs(ax0 - (bx0 + bw)) < e:
        out.append("w")
    if abs(by0 - (ay0 + ah)) < e:
        out.append("n")
    elif abs(ay0 - (by0 + bh)) < e:
        out.append("s")
    return out if len(out) == 2 else []


def coverage(cuts, box, rect, letter, other=None):
    """The share of the side's rows (columns) of points with a cut edge within REACH points of its cell line."""
    x0, y0, w, h = rect
    if letter in "ew":
        a0, a1 = y0, y0 + h
        if other is not None:
            a0, a1 = max(a0, other[1]), min(a1, other[1] + other[3])
        x = x0 + w if letter == "e" else x0
        ic = (x - box["west"] + 0.5) * 8.0 - 0.5
        ja = int(math.ceil((box["north"] + 0.5 - a1) * 8.0 - 0.5))
        jb = int(math.floor((box["north"] + 0.5 - a0) * 8.0 - 0.5))
        i_lo, i_hi = int(math.floor(ic)) - REACH, int(math.ceil(ic)) + REACH
        if jb < ja:
            return 0.0
        sub = cuts[ja:jb + 1, i_lo:i_hi + 1]
        return float(((sub & 3) > 0).any(axis=1).mean())
    a0, a1 = x0, x0 + w
    if other is not None:
        a0, a1 = max(a0, other[0]), min(a1, other[0] + other[2])
    y = y0 + h if letter == "n" else y0
    jc = (box["north"] + 0.5 - y) * 8.0 - 0.5
    ia = int(math.ceil((a0 - box["west"] + 0.5) * 8.0 - 0.5))
    ib = int(math.floor((a1 - box["west"] + 0.5) * 8.0 - 0.5))
    j_lo, j_hi = int(math.floor(jc)) - REACH, int(math.ceil(jc)) + REACH
    if ib < ia:
        return 0.0
    sub = cuts[j_lo:j_hi + 1, ia:ib + 1]
    return float(((sub & 3) > 0).any(axis=0).mean())


def run(census_path, world, map_path, listing=20):
    census = json.load(open(census_path))["rooms"]
    heights = json.load(open(os.path.join(world, "heights.json")))["rooms"]
    meta = json.load(open(os.path.join(world, "world.json")))
    box = meta["box"]
    cs = meta["surface"]["cuts"]
    from bake.world_io import read_raster
    cuts = read_raster(world, cs)
    table, default = step_words()
    descs = descs_of(map_path)

    def step(a, b):
        t = (descs.get(a, "") or "") + " " + (descs.get(b, "") or "")
        for rx, v in table:
            if rx.search(t):
                return v
        return default
    on = {i: r for i, r in census.items() if not r["frame"] and i in heights and "floor" in heights[i]}
    seen = set()
    c = collections.Counter()
    rises, under_rows, rows = [], [], []
    for i, r in on.items():
        for way in r["ways"]:
            if way[0] not in ("up", "down") or way[1] not in on:
                continue
            j = way[1]
            lo, hi = (i, j) if way[0] == "up" else (j, i)
            key = tuple(sorted((lo, hi), key=int))
            if key in seen:
                continue
            ra, rb = on[hi]["rect"], on[lo]["rect"]
            L = shared(ra, rb)
            letters = [L] if L else corner(ra, rb)
            if not letters:
                continue
            seen.add(key)
            kind = "side" if L else "corner"
            c[kind] += 1
            walked = any(w[0] in COMPASS and w[1] == lo and exit_rule.is_exit(w[3]) and "CLIMB" not in w[3] for w in on[hi]["ways"]) or \
                any(w[0] in COMPASS and w[1] == hi and exit_rule.is_exit(w[3]) and "CLIMB" not in w[3] for w in on[lo]["ways"])
            if walked:
                c["walked too (no cut meant)"] += 1
                continue
            if on[hi].get("lift") or on[lo].get("lift"):
                c["lifted (a flet, a tower: drawn on its lift)"] += 1
                continue
            if on[hi]["terrain"] in WATER or on[lo]["terrain"] in WATER:
                c["water"] += 1
                continue
            rise = float(heights[hi]["floor"]) - float(heights[lo]["floor"])
            st = step(lo, hi)
            cov = float(np.mean([coverage(cuts, box, ra, x, rb if L else None) for x in letters]))
            under = rise < st - 0.06
            cut = cov >= COVERED
            c["measured"] += 1
            c["under_step"] += under
            c["no_cut"] += not cut
            c["under_no_cut"] += under and not cut
            c["upside_down"] += rise < 0
            c["cut"] += cut
            rises.append(rise)
            row = [round(rise, 2), st, round(cov, 2), hi, lo, kind, on[hi]["name"][:28], on[lo]["name"][:28]]
            rows.append(row)
            if under and not cut:
                under_rows.append(row)
    r_ = np.array(rises) if rises else np.zeros(1)
    under_rows.sort()
    out = {"counts": dict(c), "rise": {"p10": round(float(np.percentile(r_, 10)), 2), "p50": round(float(np.percentile(r_, 50)), 2),
                                       "p90": round(float(np.percentile(r_, 90)), 2), "min": round(float(r_.min()), 2)},
           "under_no_cut_rows": under_rows[:listing], "pairs": rows}
    return out


def main(argv):
    args = [a for a in argv if not a.startswith("--")]
    opt = {a.split("=", 1)[0][2:]: a.split("=", 1)[1] for a in argv if a.startswith("--") and "=" in a}
    out = run(args[0], opt.get("world", "data/world"), opt["map"], int(opt.get("list", 20)))
    print("updown_steps", json.dumps(out["counts"], sort_keys=True))
    print("updown_rise", json.dumps(out["rise"]))
    for row in out["under_no_cut_rows"]:
        print("   ", row)
    if "json" in opt:
        json.dump(out, open(opt["json"], "w"), indent=1)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
