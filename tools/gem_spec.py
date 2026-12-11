#!/usr/bin/env python3
"""A gem model's specification, written from its row, and the check of a made model against it (the sockets design note 3.2, 3.5;
the user, 2026-11-22: "specify a model so that what comes back fits").

    python3 tools/gem_spec.py spec ROW_ID [--gems FILE] [--json]          the spec of the model row ROW_ID needs, and its prompt block
    python3 tools/gem_spec.py check MODEL.glb SPEC.json [--piece NAME]    measure a model and compare it with a spec: a table, exit 1 on a FAIL
    python3 tools/gem_spec.py check-row ROW_ID [--gems FILE]              the row's own piece against the spec its row needs

The spec is the model's own frame (front +Z, the model's -X its left as seen from in front, the bake's `turn: auto` puts the front on the
row's main way): its footprint in metres [x, z], its height class, and per wall (front, back, left, right) its openings, each
{kind: gate | door | gap, shut, width, at}, or none: a solid wall, said strongly in the prompt. `at` is metres along the wall from its
middle in the gem's own frame (east on the front and back walls, north on the left and right ones, at turn 0: GemStand, socket_bed).

The check measures, in the model's file (the installed GLB, in metres; its nodes' transforms applied):
  - the footprint (x, z) and the height;
  - each wall's open gaps at walking height (nothing in the wall's band, 0.2 to 2 metres up): kind gap, width, offset;
  - the shut doors and gates of the piece's gem block (`doors`, measured from the elevations at install; a shut leaf is wall to the mesh);
  - the model's leaf nodes (`leaf_<dir>_<room>`, tools/blender/door_leaves.py, the design note 3.4 (c)): a shut way of the table opens only
    by its own leaf node; a leaf painted into the mesh never swings (the Blackened Outpost's west gate, MAPEDIT.1089, 2026-11-22: "opening
    west gate does not work"), a FAIL whose remedy is the cut (S7).
Each wall's spec openings are matched to the measured ones (nearest offset): count, kind, width (within a quarter), offset (within 0.75 m),
and the footprint (within a tenth). A FAIL names its remedy: an opening the spec does not have is closed by a `plug` (the row's), a wrong
pattern on the walls may be a `turn` (the check tries all four), a missing opening needs a regeneration (or a cut, S7).

A row with a `curtain` (bake/sockets/curtain_walls.py) takes its walls from the wall kit: only its gem block's doors are its openings (curtained()).

A row's `accepted` list records a decision to keep one FAIL: {"check": the table's `what`, "has": its `model` text, "by", "date", "words"}.
It turns exactly that FAIL into the verdict "accepted"; bound to the measured text, so a changed model or scale fails again.
"""
from __future__ import annotations

import argparse
import json
import math
import os
import struct
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, ROOT)

WALLS = ("left", "front", "right", "back")      # by bearing (BEARING): a quarter turn counter clockwise moves each wall to the next
CCW = {"left": 1.0, "front": -1.0, "right": -1.0, "back": 1.0}  # an offset `at` times this runs counter clockwise round the footprint
BEARING = {"front": 90.0, "back": 270.0, "left": 0.0, "right": 180.0}    # the gem's own frame at turn 0 (socket_fit.BEARING: ccw from east)
WORLD = {"N": 90.0, "E": 0.0, "S": 270.0, "W": 180.0}
WIDTH = {"small": 1.0, "large": 2.6, "cart": 3.5, "great": 4.5}            # metres, the design note's size classes
WIDTH_RANGE = {"small": (0.7, 1.4), "large": (1.5, 3.2), "cart": (2.8, 4.2), "great": (4.0, 9.0)}   # metres a measured width may have per class
AT_TOL = 0.75               # metres
SIZE_TOL = 0.10             # a share of the spec's footprint
BAND = (0.2, 2.0)           # metres over the model's bottom: walking height, where a wall's gap is looked for
WALL_DEPTH = 1.2            # metres in from the footprint's edge that a wall stands within
MIN_GAP = 0.6               # metres: a gap narrower than this is a crack between stakes, not an opening
FILL_MIN = 0.85             # the model at its row's scale covers at least this share of its bed on each axis (gem.fornost filled 0.63)
OPENING_MIN = {"door": 1.0, "gap": 1.0, "gate": 2.0}       # metres at the row's scale: a walk-in door, a gap, a gate (Fornost's 0.75 gate)
LEAF_PREFIX = "leaf_"       # a model's movable leaf node (tools/blender/door_leaves.py, FEAT.324)
HEIGHT_MIN = {"building": 3.0, "tower": 8.0, "city": 6.0, "camp": 3.0, "prop": 0.4, "rock": 6.0, "hill": 6.0}     # metres at the row's scale, by the spec's height class


# --------------------------------------------------------------------------------------------------------------------------------
# The spec, from a row
# --------------------------------------------------------------------------------------------------------------------------------
def wall_of(world_side, main_side):
    """The model wall (front, left, back, right) that faces `world_side` (N/E/S/W) when the front faces `main_side`."""
    d = (WORLD[world_side] - WORLD[main_side]) % 360.0
    return {0.0: "front", 90.0: "right", 180.0: "back", 270.0: "left"}[round(d / 90.0) * 90.0 % 360.0]


def map_hidden():
    """[[room, direction]] of the map's HIDDEN ways (mapxml.hidden_ways()), [] without a map."""
    from bake.shared import mapxml
    try:
        return [list(w) for w in mapxml.hidden_ways(mapxml.rooms_of(mapxml.default_map()))]
    except OSError:
        return []


def spec_of(row, piece_entry=None, hidden=()):
    """The spec (see the module) a gems_hand.json row's model must meet: its exit table's ways, each on the wall its side falls on when the
    front faces the `main` way, the rest of the walls solid; the footprint the row's (or its piece's) size; the height class. A way of
    `hidden` (map_hidden(), the fit check's rule socket_fit.stays_wall()) is marked `hidden`: the model may keep plain wall there."""
    from bake.sockets import socket_fit
    from bake.inputs import hand_layers
    exits = [e for e in row.get("exits") or () if e.get("side") in WORLD]
    main = next((e for e in exits if e.get("main")), exits[0] if exits else None)
    walls = {w: [] for w in WALLS}
    for e in exits:
        wall = wall_of(e["side"], main["side"])
        kind = "gate" if e.get("way") == "gate" else "door" if e.get("way") == "door" else "gap"
        at = e.get("at")
        walls[wall].append({"kind": kind, "shut": e.get("leaf", "none") != "none", "size": e.get("size", "large"),
                            "width": WIDTH.get(e.get("size", "large"), 2.6), "at": float(at) if isinstance(at, (int, float)) else None,
                            "exit": e["key"]})
        if socket_fit.stays_wall(hidden, *hand_layers.exit_key(e["key"])):
            walls[wall][-1]["hidden"] = True
    size = (piece_entry or {}).get("gem", {}).get("size") or (row.get("size") if isinstance(row.get("size"), list) else None) \
        or [row.get("told", 12.0)] * 2
    return {"id": row["id"], "size": [round(float(size[0]), 2), round(float(size[1]), 2)], "height_class": row.get("height_class") or ("prop" if row.get("socket") == "floor" else "building"),
            "walls": walls}


def prompt_lines(spec):
    """The prompt's wall-by-wall lines (the design note 3.2: every opening by its wall, width and place, shut; every solid wall said
    strongly) and the footprint."""
    out = ["The place is %g m by %g m (front to back %g m), standing on a flat level base with no ground skirt and no base plate." % (
        spec["size"][0], spec["size"][1], spec["size"][1])]
    for wall in ("front", "back", "left", "right"):
        ops = [o for o in spec["walls"][wall] if not o.get("hidden")]     # a HIDDEN way: nothing of it shows, the wall is plain
        if not ops:
            out.append("The %s wall is one unbroken wall with no gate, door, gap or opening of any kind." % wall)
            continue
        for o in ops:
            where = "in the middle of" if not o.get("at") or abs(o["at"]) < 0.5 else ("%g m from the middle of" % abs(o["at"]))
            what = {"gate": "a large double gate", "door": "a door", "gap": "a plain open gap with no door"}[o["kind"]]
            shut = ", shut" if o["shut"] and o["kind"] != "gap" else ""
            out.append("%s %s the %s wall, %g m wide%s." % (what[0].upper() + what[1:], where, wall, o["width"], shut))
    return out


# --------------------------------------------------------------------------------------------------------------------------------
# Measuring a model
# --------------------------------------------------------------------------------------------------------------------------------
def _matrix(node):
    if "matrix" in node:
        return np.array(node["matrix"], float).reshape(4, 4).T
    t = np.array(node.get("translation", [0, 0, 0]), float)
    x, y, z, w = node.get("rotation", [0, 0, 0, 1])
    r = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                  [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                  [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
    s = np.array(node.get("scale", [1, 1, 1]), float)
    m = np.eye(4)
    m[:3, :3] = r * s
    m[:3, 3] = t
    return m


def _document(raw):
    length = struct.unpack("<I", raw[12:16])[0]
    return json.loads(raw[20:20 + length]), length


def leaf_nodes(path):
    """The names of the model's leaf nodes (`leaf_...`, tools/blender/door_leaves.py): the leaves the game can swing."""
    doc, _length = _document(open(path, "rb").read())
    return sorted(str(n["name"]) for n in doc.get("nodes") or () if str(n.get("name", "")).startswith(LEAF_PREFIX))


def leaf_name(exit_key):
    """The leaf node a table exit `exit_key` ("ROOM DIR") opens: `leaf_<dir>_<room>` (the design note 3.4 (c))."""
    room, _sep, direction = str(exit_key).partition(" ")
    return "%s%s_%s" % (LEAF_PREFIX, direction, room)


def triangles(path):
    """The model's triangles (n, 3, 3) in metres, every mesh node's transform applied (glTF: +Y up)."""
    raw = open(path, "rb").read()
    doc, length = _document(raw)
    off = 20 + length
    blob = raw[off + 8:off + 8 + struct.unpack("<I", raw[off:off + 4])[0]]
    kinds = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "<u1"}
    sizes = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}

    def acc(i):
        a = doc["accessors"][i]
        v = doc["bufferViews"][a["bufferView"]]
        n = sizes[a["type"]]
        arr = np.frombuffer(blob, dtype=kinds[a["componentType"]], count=a["count"] * n, offset=v.get("byteOffset", 0) + a.get("byteOffset", 0))
        return arr.reshape(-1, n) if n > 1 else arr

    out = []

    def walk(i, parent):
        node = doc["nodes"][i]
        m = parent @ _matrix(node)
        if "mesh" in node:
            for prim in doc["meshes"][node["mesh"]]["primitives"]:
                pos = acc(prim["attributes"]["POSITION"]).astype(float)
                pos = pos @ m[:3, :3].T + m[:3, 3]
                idx = acc(prim["indices"]).reshape(-1, 3) if "indices" in prim else np.arange(len(pos)).reshape(-1, 3)
                out.append(pos[idx])
        for c in node.get("children", ()):
            walk(c, m)

    scene = doc["scenes"][doc.get("scene", 0)]
    for i in scene["nodes"]:
        walk(i, np.eye(4))
    return np.concatenate(out)


def wall_gaps(tris, wall):
    """The open gaps (nothing at walking height within the wall's band) of one wall: [{"at", "width"}] in metres, `at` in the gem's own
    frame (east on the front and back walls, north on the left and right ones)."""
    lo, hi = tris.reshape(-1, 3).min(0), tris.reshape(-1, 3).max(0)
    axis, along, edge = {"front": (2, 0, hi[2]), "back": (2, 0, lo[2]), "right": (0, 2, hi[0]), "left": (0, 2, lo[0])}[wall]
    y0, y1 = lo[1] + BAND[0], lo[1] + BAND[1]
    near = np.abs(tris[:, :, axis].mean(1) - edge) <= WALL_DEPTH
    sel = tris[near & (tris[:, :, 1].max(1) >= y0) & (tris[:, :, 1].min(1) <= y1)]
    a0, a1 = lo[along], hi[along]
    n = max(int((a1 - a0) / 0.05), 1)
    bins = np.zeros(n, bool)
    for t in sel:
        k0 = int((t[:, along].min() - a0) / (a1 - a0) * n)
        k1 = int(math.ceil((t[:, along].max() - a0) / (a1 - a0) * n))
        bins[max(k0, 0):min(k1, n)] = True
    gaps, k = [], 0
    while k < n:
        if not bins[k]:
            s = k
            while k < n and not bins[k]:
                k += 1
            g0, g1 = a0 + s / n * (a1 - a0), a0 + k / n * (a1 - a0)
            # (a gap at the wall's very end is past its corner, not an opening)
            if g1 - g0 >= MIN_GAP and s > 0 and k < n and passage(tris, axis, along, edge, g0, g1, y0, y1):
                mid = (g0 + g1) / 2.0
                # the gem's frame: east = -x on the front and back walls; north = +z on the left and right ones
                gaps.append({"at": round(-mid if along == 0 else mid, 2), "width": round(g1 - g0, 2)})
        k += 1
    return gaps


PASSAGE_DEPTH = 2.5         # metres behind a wall's gap that must be open for it to be a way through (not a recess beside a wing)
PASSAGE_SHUT = 0.97         # the share of a gap's width covered there that makes it no way through (a rack inside a camp's gap still leaves a way)


def passage(tris, axis, along, edge, g0, g1, y0, y1):
    """Whether a wall's gap (along g0..g1) leads in: behind it, from WALL_DEPTH to WALL_DEPTH + PASSAGE_DEPTH inward, at walking height,
    less than PASSAGE_SHUT of its width is covered (a building's gap beside a jutting wing stands before the building's own wall)."""
    inward = -1.0 if edge > 0 else 1.0
    d = (tris[:, :, axis].mean(1) - edge) * inward
    sel = tris[(d >= WALL_DEPTH) & (d <= WALL_DEPTH + PASSAGE_DEPTH) & (tris[:, :, 1].max(1) >= y0) & (tris[:, :, 1].min(1) <= y1)
               & (tris[:, :, along].max(1) >= g0) & (tris[:, :, along].min(1) <= g1)]
    n = max(int((g1 - g0) / 0.05), 1)
    bins = np.zeros(n, bool)
    for t in sel:
        k0 = int((max(t[:, along].min(), g0) - g0) / (g1 - g0) * n)
        k1 = int(math.ceil((min(t[:, along].max(), g1) - g0) / (g1 - g0) * n))
        bins[max(k0, 0):min(k1, n)] = True
    return bins.mean() < PASSAGE_SHUT


def measure(path, gem=None):
    """What a model has: {"size" [x, z], "height", "walls" {wall: [{"kind", "shut", "width", "at", "from"}]}}: the mesh's gaps, and the shut
    doors and gates of its gem block (`doors` with `at`; a shut leaf is wall to the mesh). A gem-block door where the mesh has a gap is
    that gap."""
    tris = triangles(path)
    lo, hi = tris.reshape(-1, 3).min(0), tris.reshape(-1, 3).max(0)
    walls = {w: [dict(g, kind="gap", shut=False, **{"from": "mesh"}) for g in wall_gaps(tris, w)] for w in WALLS}
    for d in (gem or {}).get("doors") or ():
        if not isinstance(d, dict) or "at" not in d:
            continue
        wall = min(WALLS, key=lambda w: abs((BEARING[w] - float(d["bearing"]) + 180.0) % 360.0 - 180.0))
        if any(abs(o["at"] - float(d["at"])) <= max(AT_TOL, float(d.get("width", 1.0)) / 2.0) for o in walls[wall]):
            continue
        kind = "gate" if d.get("leaf") == "double" else "door" if d.get("leaf") not in (None, "none") else "gap"
        walls[wall].append({"kind": kind, "shut": d.get("leaf") not in (None, "none"), "width": float(d.get("width", 1.0)),
                            "at": float(d["at"]), "from": "gem block"})
    return {"size": [round(float(hi[0] - lo[0]), 2), round(float(hi[2] - lo[2]), 2)], "height": round(float(hi[1] - lo[1]), 2), "walls": walls,
            "leaves": leaf_nodes(path)}


# --------------------------------------------------------------------------------------------------------------------------------
# The check
# --------------------------------------------------------------------------------------------------------------------------------
def turned(walls, quarters):
    """The measured walls after `quarters` quarter turns counter clockwise (WALLS' order: the front moves to the right), each opening's
    offset carried round (its counter clockwise reading kept, CCW)."""
    out = {}
    for i, w in enumerate(WALLS):
        to = WALLS[(i + quarters) % 4]
        out[to] = [dict(o, at=round(o["at"] * CCW[w] * CCW[to], 2)) for o in walls[w]]
    return out


def compare(spec, got):
    """[(what, spec says, model has, verdict, remedy)] of one turn's comparison, and the number of FAILs."""
    rows, fails = [], 0
    scale = float(spec.get("scale") or 1.0)        # the row's scale (the dry fit's, check-row), the model's size times it is what is drawn
    if spec.get("bed"):
        for k, name in enumerate(("x", "z")):
            fill = float(got["size"][k]) * scale / float(spec["bed"][k])
            ok = fill >= FILL_MIN
            fails += not ok
            rows.append(("fills its bed %s" % name, ">= %.0f%% of %.1f m" % (FILL_MIN * 100, spec["bed"][k]), "%.0f%% (%.2f m at scale %.2f)" % (
                fill * 100, float(got["size"][k]) * scale, scale), "pass" if ok else "FAIL", "" if ok else "a larger scale (within the band) or regenerate"))
    least = HEIGHT_MIN.get(spec.get("height_class", "building"), 3.0)
    ok = float(got.get("height", least)) * scale >= least
    fails += not ok
    rows.append(("height", ">= %.1f m (%s)" % (least, spec.get("height_class", "building")), "%.2f m" % (float(got.get("height", 0.0)) * scale),
                 "pass" if ok else "FAIL", "" if ok else "a larger scale or regenerate"))
    for k, name in enumerate(("x", "z")):
        want, have = float(spec["size"][k]), float(got["size"][k])
        ok = abs(have - want) <= SIZE_TOL * want
        fails += not ok
        rows.append(("footprint %s" % name, "%.2f m" % want, "%.2f m" % have, "pass" if ok else "FAIL", "" if ok else "a scale (within the band) or regenerate"))
    for wall in ("front", "back", "left", "right"):
        want, have = [o for o in spec["walls"][wall] if not o.get("hidden")], list(got["walls"][wall])
        secret = [o for o in spec["walls"][wall] if o.get("hidden")]      # a HIDDEN way: plain wall, or a shut leaf; never an open gap
        used = set()
        for o in want:
            target = o["at"] if o.get("at") is not None else 0.0
            best = min((i for i in range(len(have)) if i not in used), key=lambda i: abs(have[i]["at"] - target), default=None)
            label = "%s wall: %s %s" % (wall, "shut " + o["kind"] if o["shut"] and o["kind"] != "gap" else o["kind"], "for " + o.get("exit", ""))
            lo_w, hi_w = WIDTH_RANGE.get(o.get("size", "large"), (0.0, 99.0))
            spec_text = "%s %.1f-%.1f m%s" % (o.get("size", ""), lo_w, hi_w, "" if o.get("at") is None else " at %+.2f" % o["at"])
            if best is None:
                if o["shut"] and o["kind"] != "gap":
                    # a shut leaf is wall to the mesh: measured from the elevations into the gem block at install, not here
                    rows.append((label, spec_text, "none in the mesh", "measure", "a shut leaf is wall to the mesh: read its place from the "
                                 "elevations into the gem block (`doors`), then check again"))
                    continue
                fails += 1
                rows.append((label, spec_text, "none", "FAIL", "regenerate (or cut it, S7)"))
                continue
            h = have[best]
            used.add(best)
            problems = []
            if bool(h["shut"]) != bool(o["shut"]) and not (o["kind"] == "gap" and h["kind"] == "gap"):
                problems.append("shut" if h["shut"] else "open")
            if not lo_w <= h["width"] <= hi_w:
                problems.append("width")
            if h["width"] * scale < OPENING_MIN.get(o["kind"], 1.0):
                problems.append("too narrow at the row's scale (%.2f m, least %.1f)" % (h["width"] * scale, OPENING_MIN.get(o["kind"], 1.0)))
            if o.get("at") is not None and abs(h["at"] - o["at"]) > AT_TOL:
                problems.append("offset")
            has = "%s %.2f m at %+.2f (%s)" % (h["kind"] + (" shut" if h["shut"] and h["kind"] != "gap" else ""), h["width"], h["at"], h["from"])
            if problems:
                fails += 1
                remedy = "the hand `at` follows the model, or the way ends at its measured door" if problems == ["offset"] else \
                    "the row's size class (the model's opening is %s), or regenerate" % ("small" if h["width"] < 1.5 else "large") \
                    if problems == ["width"] else "regenerate (or accept: %s)" % ", ".join(problems)
                rows.append((label, spec_text, has, "FAIL", remedy))
            else:
                rows.append((label, spec_text, has, "pass", "" if o.get("at") is not None else "the way ends at it (measured_at)"))
        for i, h in enumerate(have):
            if i in used:
                continue
            if secret and h["shut"] and h["kind"] != "gap":
                rows.append(("%s wall: hidden %s" % (wall, secret[0]["exit"]), "plain wall or a shut leaf", "shut %s at %+.2f" % (h["kind"], h["at"]), "pass", ""))
                continue
            fails += 1
            rows.append(("%s wall" % wall, "solid" if not want else "no more openings",
                         "%s %.2f m at %+.2f (%s)" % (h["kind"], h["width"], h["at"], h["from"]), "FAIL",
                         "a plug (the row's `plug`: {\"door\": ...})" if h["kind"] == "gap" or h["shut"] else "a plug"))
    return rows, fails


def leaf_rows(spec, got):
    """[(what, spec says, model has, verdict, remedy)] per shut way of the spec (a door or gate with a leaf): its leaf node in the model
    (`leaf_<dir>_<room>`), or a FAIL: a leaf painted into the mesh never swings. By the exit's name, so the same at every turn."""
    rows = []
    for wall in ("front", "back", "left", "right"):
        for o in spec["walls"][wall]:
            if not o["shut"] or o["kind"] == "gap" or not o.get("exit"):
                continue
            name = leaf_name(o["exit"])
            # (a double leaf is two nodes, `<name>_l` and `<name>_r`: tools/blender/door_leaves.py)
            ok = name in (got.get("leaves") or ()) or {name + "_l", name + "_r"} <= set(got.get("leaves") or ())
            rows.append(("%s wall: %s for %s opens" % (wall, o["kind"], o["exit"]), "leaf node %s" % name,
                         name if ok else "none: the leaf is painted into the mesh", "pass" if ok else "FAIL",
                         "" if ok else "cut its leaf as node %s (S7: tools/blender/door_leaves.py, FEAT.324), no regeneration" % name))
    return rows


def accept(rows, accepted):
    """The rows with each FAIL a complete `accepted` entry names (same check, same measured text) marked "accepted", who and why as its remedy."""
    out = []
    for row in rows:
        entry = next((e for e in accepted or () if row[3] == "FAIL" and e.get("check") == row[0] and e.get("has") == row[2]
                      and all(e.get(k) for k in ("by", "date", "words"))), None)
        out.append(row if entry is None else row[:3] + ("accepted", "%s, %s: %s" % (entry["by"], entry["date"], entry["words"])))
    return out


def check(spec, got):
    """The comparison at the turn with the fewest FAILs (the bake's `turn: auto` picks among the four), then the shut ways' leaves
    (leaf_rows()), a row's `accepted` FAILs not counted: (quarters, rows, fails)."""
    best = None
    leaves = leaf_rows(spec, got)
    for q in range(4):
        rows = accept(compare(spec, dict(got, walls=turned(got["walls"], q)))[0] + leaves, spec.get("accepted"))
        fails = sum(1 for r in rows if r[3] == "FAIL")
        if best is None or fails < best[2]:
            best = (q, rows, fails)
    return best


def curtained(got, row):
    """A row with a `curtain` (bake/sockets/curtain_walls.py) has its walls from the wall kit, laid round the model with a gate at each of its gem
    block's doors: the model's own walls are cut away where the kit stands, so its mesh's gaps are not openings; its gem block's doors stay."""
    if not row.get("curtain"):
        return got
    return dict(got, walls={w: [o for o in got["walls"][w] if o.get("from") != "mesh"] for w in got["walls"]})


def plugged(got, row, gem):
    """`got` (measure()) less the openings the row's `plug` closes (bake/sockets/socket_bed.py plug_openings(): a plug stands a piece in them, so
    they count as closed)."""
    from bake.sockets import socket_bed
    plugs = socket_bed.plug_openings((gem or {}).get("doors"), row.get("plug"))
    if not plugs:
        return got
    walls = {}
    for wall, ops in got["walls"].items():
        walls[wall] = [o for o in ops if not any(abs((BEARING[wall] - pl["bearing"] + 180.0) % 360.0 - 180.0) <= 30.0
                                                 and abs(o["at"] - pl["at"]) <= pl["width"] / 2.0 for pl in plugs)]
    return dict(got, walls=walls)


def fitted(row):
    """{"bed" [x, z] metres the bed's cells allow at its share, "scale"} of a row from the dry fit on the last baked world (tools/gem_fit.py),
    {} where there is none."""
    import gem_fit
    if not gem_fit.world_ready():
        return {}
    rooms, id_of = gem_fit.load_rooms()
    got = next(iter(gem_fit.dry_fit([row], rooms, id_of, map_rooms=gem_fit.map_rooms())), {})
    if not got.get("allows"):
        return {}
    return {"bed": got["allows"], "scale": got.get("scale", 1.0)}


def table(rows):
    widths = [max(len(str(r[i])) for r in rows + [("what", "spec", "model", "verdict", "remedy")]) for i in range(5)]
    line = lambda r: " | ".join(str(v).ljust(widths[i]) for i, v in enumerate(r)).rstrip()
    return "\n".join([line(("what", "spec", "model", "verdict", "remedy")), line(tuple("-" * w for w in widths))] + [line(r) for r in rows])


def gems_rows(path=None):
    from bake.inputs import hand_layers
    return hand_layers.gems(path)


def piece_entry(name):
    with open(os.path.join(ROOT, "data", "props", "imported_pieces.json"), encoding="utf-8") as handle:
        return (json.load(handle).get("pieces") or {}).get(name) or {}


def model_path(entry):
    return os.path.join(ROOT, str(entry.get("path", "")).replace("res://", ""))


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    sub = ap.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("spec")
    s.add_argument("row")
    s.add_argument("--gems")
    s.add_argument("--json", action="store_true")
    s.add_argument("--write", help="append the spec (prompt lines and the machine-readable spec) to this request file (an image batch)")
    c = sub.add_parser("check")
    c.add_argument("model")
    c.add_argument("spec")
    c.add_argument("--piece", help="the installed piece whose gem block gives the shut doors")
    r = sub.add_parser("check-row")
    r.add_argument("row")
    r.add_argument("--gems")
    a = ap.parse_args(argv)
    if a.cmd in ("spec", "check-row"):
        row = next((x for x in gems_rows(a.gems) if x["id"] in (a.row, "gem." + a.row)), None)
        if row is None:
            print("gem_spec: no row %s" % a.row, file=sys.stderr)
            return 2
        entry = piece_entry(row["piece"]) if row.get("piece") else {}
        spec = spec_of(row, entry, map_hidden())
        if a.cmd == "spec":
            text = json.dumps(spec, indent=1) if a.json else "\n".join(prompt_lines(spec)) + "\n\nspec: " + json.dumps(spec)
            if a.write:
                with open(a.write, "a", encoding="utf-8") as handle:
                    handle.write("\n## Spec of %s (tools/gem_spec.py spec; check a made model with `gem_spec.py check MODEL SPEC`)\n\n"
                                 "Prompt lines (the walls, from the row's exit table):\n\n```text\n%s\n```\n\n```json\n%s\n```\n"
                                 % (spec["id"], " ".join(prompt_lines(spec)), json.dumps(spec, indent=1)))
            print(text)
            return 0
        if not row.get("piece"):
            print("%s: a composed gem: its openings are the ring's gates, placed toward each way by the bake (pass by construction)" % row["id"])
            return 0
        spec.update(fitted(row))
        spec["accepted"] = row.get("accepted") or []
        q, rows, fails = check(spec, curtained(plugged(measure(model_path(entry), entry.get("gem")), row, entry.get("gem")), row))
    else:
        spec = json.load(open(a.spec, encoding="utf-8"))
        entry = piece_entry(a.piece) if a.piece else {}
        q, rows, fails = check(spec, measure(a.model, entry.get("gem")))
    print("%s: best at %d quarter turn(s) of the model; %d FAIL(s)" % (spec.get("id", "spec"), q, fails))
    print(table(rows))
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
