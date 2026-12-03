#!/usr/bin/env python3
# ticket: FEAT.272
"""S1 of FEAT.272 (ways up and down): a census of every way up or down, one row per pair of ends, from the bake's own records.
Read-only: it writes only OUT. A script, not a reading run (FEAT.272 "S1 Census"); built on tools/vertical_ways_census.py (block B10),
whose footprint classes it joins per end, never measured twice.

Columns (FEAT.272's list), per vertical edge of edges.json.gz:
  key, a, b, dir_a, dir_b       the edge and its two ends (b empty: an exit to a room the map does not hold)
  kind, material                the way the bake decided (edges' `way`: kind, material; ADR 0042: the bake decides kind and look)
  kind_source                   who said the kind: hand, words, climb (MUME's CLIMB flag), terrain, door, otherwise (no `way`):
                                the "otherwise" share is S1's key number
  disagree                      the two ends do not agree: only one end has the exit, or the way is one-way
  door, hidden, one_way         the exit's flags (a door on it; hidden or secret at either end; one-way and its kind)
  stacked, rise                 the two ends on the same map cell (one over the other) or beside; the floor of the upper end over the lower
                                (heights.json's floors on the world grid, a frame's own floors in a space;
                                empty where an end is not laid or the two are in different frames)
  terrain_a, terrain_b          the map's terrain of each end
  in_a, in_b                    land, under (a cave), indoors, city, water, underwater: the class pair the bake read
  place_a, place_b              open (the world grid, heights.json), the kind of the space the end is drawn in (miniature, portal = instance,
                                legendhome ...), or empty: a room not laid
  culture                       the region's people: the prevailing culture of the end's MAP AREA in place_culture.json (ADR 0126:
                                by region, never from one room's words); empty where the area has none
  age_a, age_b                  age words of each end's description (ancient, old, ruined, crumbling, new ...), the first found
  ways_a, ways_b                the vertical ways of each end's room
  drawn                         what stands for the way today, by the bake's records: portal (a space's way in), door (a lid or door
                                kind), land_step (the pair laid as a step in the land, steps.json), arrow (no room at the far end, or
                                the far end not laid beside or under: ADR 0097, an arrow is a defect), else mesh (RoomWaysBuilder's code
                                piece). A model over the way (WayModel.is_way()) is the client's and is not read here (see --today)
  model                         installed model pieces for the kind (data/props/imported_pieces.json, by name), "-" none: S6's input
  bridge                        an end whose room name says bridge (FEAT.272: a way down from a bridge; the user 2026-11-30: a ladder
                                beside the deck at the end nearer the room below)
  footprint                     the B10 classes (tools/vertical_ways_census.py) of either end: opening_off_plate, arrow_buried,
                                piece_into_neighbour; Caves owns their fixes (B10a FIX.606, B10b)

Who reads the ways today (bake/side_facts.py, bake/trail_rooms.py, bake/surface_paint.py) is a code fact; summary.txt lists it by grep.

    python3 tools/ways_census.py [--world=DIR] [--out=DIR] [--no-footprint]

Writes OUT/ways.tsv (one row per pair), OUT/summary.json (the counts and cross tables) and OUT/summary.txt. OUT defaults to
SCRATCH/ways_census (tools/machine.sh). The findings go to indemma-knowledge (FEAT.272), not the rows.
"""
from __future__ import annotations

import argparse
import collections
import gzip
import json
import os
import re
import subprocess
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake
from bake.paths import ROOT  # noqa: E402

SOURCES = {"hand": "hand", "words": "words", "flag": "climb", "terrain": "terrain", "door": "door"}
AGE = re.compile(r"\b(ancient|age-old|very old|old|older|ruin(?:ed|s)?|crumbl\w+|decay\w*|derelict|abandoned|weathered|worn|"
                 r"new|newly|fresh(?:ly)?|recent(?:ly)?)\b", re.I)
from bake.grid import LEVEL_HEIGHT as STOREY  # noqa: E402  (FIX.800: the one home; Grid.LEVEL_HEIGHT: a frame row's storey over its floor)
BRIDGE = re.compile(r"\bbridge\b", re.I)
# the kind's installed pieces, by words in their names (S6 starts from these: reuse first)
MODEL_WORDS = {"ladder": ("ladder",), "rope_ladder": ("ladder",), "trapdoor": ("trapdoor", "hatch"), "rope": ("rope_ladder",),
               "stairs": ("stair",), "winding": ("spiral",), "hole": ("well",), "slope": ("ramp",), "climb": ("climb",), "tree": ("tree_stair",)}
READERS = ("bake/side_facts.py", "bake/trail_rooms.py", "bake/surface_paint.py")
COLUMNS = ("key", "a", "b", "dir_a", "dir_b", "kind", "material", "kind_source", "disagree", "door", "hidden", "one_way", "stacked", "rise",
           "terrain_a", "terrain_b", "in_a", "in_b", "place_a", "place_b", "culture", "age_a", "age_b", "ways_a", "ways_b", "drawn", "model",
           "bridge", "footprint")


def area_cultures(path):
    """{map area: its prevailing culture} from place_culture.json's rooms, through the map's room keys (mume:SERVER)."""
    from bake import mapxml
    with open(path, encoding="utf-8") as handle:
        rooms = json.load(handle).get("rooms", {})
    votes = collections.defaultdict(collections.Counter)
    for k, m in mapxml.read_map(mapxml.default_map()).items():
        row = rooms.get("mume:%s" % m.get("server", ""))
        if row and row.get("culture"):
            votes[m.get("area") or ""][row["culture"]] += 1
    return {a: c.most_common(1)[0][0] for a, c in votes.items() if c}


def model_pieces(path):
    with open(path, encoding="utf-8") as handle:
        doc = json.load(handle)
    return sorted(doc.get("pieces", doc))


def models_for(kind, pieces):
    words = MODEL_WORDS.get(kind, (kind,))
    found = [p for p in pieces if any(w in p.lower() for w in words)]
    return ",".join(found[:4]) + ("+%d" % (len(found) - 4) if len(found) > 4 else "") if found else "-"


def age_of(text):
    m = AGE.search(text or "")
    return m.group(1).lower() if m else ""


def census(world_dir, footprint=True, say=None):
    from bake import mapxml
    with gzip.open(os.path.join(world_dir, "edges.json.gz"), "rt") as handle:
        table = json.load(handle)
    names = mapxml.read_map(mapxml.default_map())
    place = {}          # room -> "open" or its frame's kind; "" a room not laid
    floor = {}          # room -> (frame, its floor): heights.json's drawn floor on the world grid, the frame's own row in a space
    with open(os.path.join(world_dir, "heights.json"), encoding="utf-8") as handle:
        for k, row in json.load(handle).get("rooms", {}).items():
            if "floor" in row:
                place[k], floor[k] = "open", ("", float(row["floor"]))
    for frame, body in table["frames"].items():
        for k, row in body["rooms"].items():
            place[k], floor[k] = body.get("kind") or "space", (frame, float(row[5]) + STOREY * int(row[4]))
    with open(os.path.join(world_dir, "steps.json"), encoding="utf-8") as handle:
        steps = {frozenset((p["hi"], p["lo"])) for p in json.load(handle).get("pairs", [])}
    cultures = area_cultures(os.path.join(ROOT, "data", "overlays", "place_culture.json"))
    pieces = model_pieces(os.path.join(ROOT, "data", "props", "imported_pieces.json"))
    vertical = [e for e in table["edges"] if e.get("passage") == "vertical"]
    ways = collections.Counter(e[s] for e in vertical for s in "ab" if e.get(s))
    marks = collections.defaultdict(set)
    if footprint:
        import vertical_ways_census as V
        for r in V.census(world_dir, say=say)["rows"]:
            marks[r["room"]].add(r["class"])
    rows = []
    for e in vertical:
        a, b = e.get("a") or "", e.get("b") or ""
        way = e.get("way") or {}
        ma, mb = names.get(a, {}), names.get(b, {})
        pair = (e.get("class_pair") or "").split("/")[0].split(">") + ["", ""]
        stacked = bool(ma and mb and (ma.get("x"), ma.get("y")) == (mb.get("x"), mb.get("y")))
        rise = ""
        if a in floor and b in floor and floor[a][0] == floor[b][0]:          # floors of one frame (or both on the world grid) compare
            up = a if e.get("dir_b") == "up" or e.get("dir_a") == "down" else b
            lo = b if up == a else a
            rise = "%.2f" % (floor[up][1] - floor[lo][1])
        disc = e.get("discovery") or {}
        if (e.get("way") or {}).get("kind") == "door" or e.get("way_kind") == "door":
            drawn = "door"
        elif e.get("portal"):
            drawn = "portal"
        elif frozenset((a, b)) in steps:
            drawn = "land_step"
        elif not b or a not in floor or b not in floor or (floor[a][0] != floor[b][0] and not stacked):
            drawn = "arrow"
        else:
            drawn = "mesh"
        kind = way.get("kind") or e.get("way_kind") or ""
        rows.append({
            "key": e["key"], "a": a, "b": b, "dir_a": e.get("dir_a") or "", "dir_b": e.get("dir_b") or "",
            "kind": kind, "material": way.get("material") or "",
            "kind_source": SOURCES.get(way.get("origin"), "otherwise"),
            "disagree": int(bool(e.get("exit_a")) != bool(e.get("exit_b")) or bool(e.get("one_way"))),
            "door": int(bool(e.get("door"))), "hidden": int(bool(disc.get("hidden") or disc.get("secret"))),
            "one_way": e.get("one_way_kind") or ("1" if e.get("one_way") else ""),
            "stacked": int(stacked), "rise": rise,
            "terrain_a": ma.get("terrain", ""), "terrain_b": mb.get("terrain", ""), "in_a": pair[0], "in_b": pair[1],
            "place_a": place.get(a, ""), "place_b": place.get(b, ""),
            "culture": cultures.get(ma.get("area") or "", "") or cultures.get(mb.get("area") or "", ""),
            "age_a": age_of(ma.get("desc")), "age_b": age_of(mb.get("desc")),
            "ways_a": ways.get(a, 0), "ways_b": ways.get(b, 0) if b else "",
            "drawn": drawn, "model": models_for(kind, pieces),
            "bridge": ",".join(k for k, m in ((a, ma), (b, mb)) if BRIDGE.search(m.get("name") or "")),
            "footprint": ",".join(sorted(marks.get(a, set()) | marks.get(b, set()))),
        })
    return rows


def readers():
    """Where the bake reads a way's kind today: a grep of READERS for way_kind / `way` (a code fact, for the summary)."""
    out = {}
    for path in READERS:
        full = os.path.join(ROOT, path)
        if not os.path.exists(full):
            out[path] = "missing"
            continue
        with open(full, encoding="utf-8") as handle:
            hits = [i + 1 for i, line in enumerate(handle) if "way_kind" in line or '"way"' in line or "passage" in line and "vertical" in line]
        out[path] = hits[:12]
    return out


def summarise(rows):
    count = collections.Counter
    out = {"pairs": len(rows),
           "kind_source": dict(count(r["kind_source"] for r in rows).most_common()),
           "kind": dict(count(r["kind"] or "-" for r in rows).most_common()),
           "kind_by_source": {s: dict(count(r["kind"] or "-" for r in rows if r["kind_source"] == s).most_common()) for s in
                              sorted({r["kind_source"] for r in rows})},
           "drawn": dict(count(r["drawn"] for r in rows).most_common()),
           "drawn_by_kind": {k: dict(count(r["drawn"] for r in rows if r["kind"] == k).most_common()) for k in sorted({r["kind"] for r in rows})},
           "disagree": sum(r["disagree"] for r in rows), "door": sum(r["door"] for r in rows), "hidden": sum(r["hidden"] for r in rows),
           "one_way": dict(count(r["one_way"] for r in rows if r["one_way"]).most_common()),
           "stacked": sum(r["stacked"] for r in rows),
           "place_pair": dict(count("%s>%s" % (r["place_a"] or "-", r["place_b"] or "-") for r in rows).most_common(12)),
           "in_pair": dict(count("%s>%s" % (r["in_a"] or "-", r["in_b"] or "-") for r in rows).most_common(12)),
           "culture": dict(count(r["culture"] or "-" for r in rows).most_common()),
           "age": dict(count(r["age_a"] or r["age_b"] or "-" for r in rows).most_common(12)),
           "rooms_with_ways": dict(count(min(int(r["ways_a"]), 4) for r in rows).most_common()),
           "no_model_for_kind": sorted({r["kind"] for r in rows if r["model"] == "-" and r["kind"]}),
           "bridges": [r["key"] for r in rows if r["bridge"]],
           "footprint": dict(count(c for r in rows for c in r["footprint"].split(",") if c).most_common()),
           "readers": readers()}
    rises = sorted(float(r["rise"]) for r in rows if r["rise"])
    if rises:
        out["rise"] = {"pairs": len(rises), "median": rises[len(rises) // 2], "under_1": sum(x < 1.0 for x in rises),
                       "over_8": sum(x > 8.0 for x in rises), "negative": sum(x < 0.0 for x in rises)}
    return out


def scratch():
    try:
        text = subprocess.run([os.path.join(ROOT, "tools", "machine.sh"), "--get", "SCRATCH"], capture_output=True, text=True).stdout.strip()
    except OSError:
        text = ""
    return text or os.path.join(ROOT, "storage", "tmp")


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--world", default=os.path.join(ROOT, "data", "world"))
    ap.add_argument("--out", default="")
    ap.add_argument("--no-footprint", action="store_true", help="leave out the B10 classes (about 60 s)")
    args = ap.parse_args(argv)
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    started = time.time()
    rows = census(args.world, not args.no_footprint)
    out = args.out or os.path.join(scratch(), "ways_census")
    os.makedirs(out, exist_ok=True)
    with open(os.path.join(out, "ways.tsv"), "w", encoding="utf-8") as handle:
        handle.write("\t".join(COLUMNS) + "\n")
        for r in rows:
            handle.write("\t".join(str(r[c]) for c in COLUMNS) + "\n")
    summary = summarise(rows)
    summary["seconds"] = round(time.time() - started, 1)
    with open(os.path.join(out, "summary.json"), "w", encoding="utf-8") as handle:
        json.dump(summary, handle, indent=1)
    lines = ["ways census (FEAT.272 S1): %d pairs, %.1f s" % (summary["pairs"], summary["seconds"])]
    for key in ("kind_source", "kind", "drawn", "one_way", "place_pair", "culture", "footprint"):
        lines.append("%s: %s" % (key, ", ".join("%s %s" % kv for kv in summary[key].items())))
    lines.append("disagree %d, door %d, hidden %d, stacked %d" % (summary["disagree"], summary["door"], summary["hidden"], summary["stacked"]))
    if "rise" in summary:
        lines.append("rise: %s" % summary["rise"])
    lines.append("kinds with no installed model: %s" % " ".join(summary["no_model_for_kind"]))
    lines.append("bridges with a way: %d" % len(summary["bridges"]))
    with open(os.path.join(out, "summary.txt"), "w", encoding="utf-8") as handle:
        handle.write("\n".join(lines) + "\n")
    print("\n".join(lines))
    print("wrote %s" % out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
