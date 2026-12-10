"""The faults of a house drawn on the land, map-wide (s1128g's house pads, 2026-11-28): one detector, called by the land stage after the
building fronts are laid (bake/planes/building_fronts.py apply()) and by the release verify (bake/tools/verify.py verify_house_faults()), one rule.

The laptop's verdict on the 12 house pads of package s1128g: 4 passed (every one a front stood BEYOND its room's side line), 6 had the
house reaching into the room the player stands in and 2 drew no house at all (every one a front stood INSIDE its room). The faults:
  (a) `core`: a front's model box (the row's own: `inside` from `back` short of the side line `depth` in, else from `gap` past it `depth`
      out; `width` across at `along`) over its front room's walkable core (heights.json `core`, the stand area the floor is flat over):
      the house stands where the player stands (9944 W: the camera inside a shed wall);
  (b) `no_model`: a front the game draws no model at (its row's `no_ground`: BuildingFront.no_ground()), so the house its way leads into is
      nowhere on the land (7816 E, 5284 N);
  (c) `double`: a second drawer of a house on one place: two fronts drawn into one space, or a drawn front's box over another house's ground
      (another front's box, a house pad laid in place: surface.json `house_pads`, a miniature's built plate under its model:
      edges.json.gz `models`).
Pure but for world_faults(), which reads a baked world folder; from the project, `python3 -m bake.planes.house_faults [WORLD]` prints them."""
from __future__ import annotations

import gzip
import json
import os
import sys

import numpy as np

from bake.planes import mouth_land as ml
from bake.shared.grid import east_cells, north_cells

from bake.shared.grid import CELL_UNITS as CELL  # noqa: E402  (FIX.800: the one home)
TOUCH = 0.5          # units: boxes that overlap by no more than this only touch (a model's edge on another's rim)
KINDS = ("core", "no_model", "double")
# ADR 0216 (the user, 2026-12-02: "We should never drop hand crafted models, unless hand-dropped"): no front is known to stand no
# model. The seat moves a model it finds no place for (building_fronts.lay(), `moved`); only a hand's `drop` stands none. Any other
# front with no model fails the release (data/count_bands.json `house_no_model`).


def box_frame(row):
    """(out0, out1, along0, along1) units of a front row's model box in its side's frame (mouth_land.frame(): out past the side line,
    negative inside the room). Pure."""
    width, depth, at = float(row.get("width", 0.0)), float(row.get("depth", 0.0)), float(row.get("along", 0.0))
    if row.get("inside"):
        back = float(row.get("back", 0.25))
        out0, out1 = -back - depth, -back
    else:
        gap = float(row.get("gap", 0.0))
        out0, out1 = gap, gap + depth
    return out0, out1, at - width / 2.0, at + width / 2.0


def box_cells(row, letter, plate):
    """(west, south, east, north) cells of a front row's model box on the land (the frame of its room's plate: mouth_land.middle(), `part`).
    Pure."""
    out0, out1, a0, a1 = box_frame(row)
    cx, cy = ml.middle(plate)
    pw, ph = (plate.get("part") or [CELL, CELL])[:2]
    if letter == "e":
        return cx + (pw / 2.0 + out0) / CELL, cy + a0 / CELL, cx + (pw / 2.0 + out1) / CELL, cy + a1 / CELL
    if letter == "w":
        return cx - (pw / 2.0 + out1) / CELL, cy + a0 / CELL, cx - (pw / 2.0 + out0) / CELL, cy + a1 / CELL
    if letter == "n":
        return cx + a0 / CELL, cy + (ph / 2.0 + out0) / CELL, cx + a1 / CELL, cy + (ph / 2.0 + out1) / CELL
    return cx + a0 / CELL, cy - (ph / 2.0 + out1) / CELL, cx + a1 / CELL, cy - (ph / 2.0 + out0) / CELL


def core_free(plate, letter, core, box):
    """Units from a room's side line `letter` in to its walkable core (`core` heights.json's (i0, i1, j0, j1) fine points, `box` the world's):
    the deepest an inside front's box could reach, its back on the line (a bake before ADR 0163 stood such fronts). None for an empty core. Pure."""
    i0, i1, j0, j1 = core
    if i1 <= i0 or j1 <= j0:
        return None
    jj, ii = np.mgrid[j0:j1, i0:i1]
    out, _along, _run = ml.frame(plate, letter, east_cells(box, ii), north_cells(box, jj))
    return float(max(-out.max(), 0.0))


def core_reach(row, letter, plate, core, box):
    """How far (units) a front row's model box reaches into its room's core (`core` heights.json's (i0, i1, j0, j1) fine points, `box` the
    world's): 0.0 where it stands clear of every core point. Pure."""
    i0, i1, j0, j1 = core
    if i1 <= i0 or j1 <= j0:
        return 0.0
    jj, ii = np.mgrid[j0:j1, i0:i1]
    out, along, _run = ml.frame(plate, letter, east_cells(box, ii), north_cells(box, jj))
    out0, out1, a0, a1 = box_frame(row)
    under = (out > out0 + 1e-6) & (out < out1 - 1e-6) & (along > a0 + 1e-6) & (along < a1 - 1e-6)
    if not under.any():
        return 0.0
    # inside: from the core's nearest point to the side line to the box's far edge; beyond (a core past the line: a squeezed room) alike
    return float(max(out[under].max() - out0, 0.0) if row.get("inside") else max(out1 - out[under].min(), 0.0))


def overlap(a, b, touch=TOUCH):
    """Whether rectangles a and b (west, south, east, north cells) overlap by more than `touch` units either way. Pure."""
    t = touch / CELL
    return min(a[2], b[2]) - max(a[0], b[0]) > t and min(a[3], b[3]) - max(a[1], b[1]) > t


def house_rects(pads, built):
    """[(owner room or None, what, rect cells)] of the ground other houses stand on: every laid house pad (`pads`, surface.json `house_pads`
    rows; owner None) and every miniature's built plate (`built`, built_houses(); owner its room). Pure."""
    out = []
    for pad in pads:
        if pad.get("laid") and pad.get("centre"):
            (cx, cy), (hx, hy) = pad["centre"], pad["half"]
            out.append((None, "the house pad of %s" % pad["rooms"][0], (cx - hx / CELL, cy - hy / CELL, cx + hx / CELL, cy + hy / CELL)))
    out += [(room, "the miniature house of %s" % room, rect) for room, rect in built]
    return out


def clash(box, room, rects):
    """The `what` of the first of `rects` (house_rects(), or [(None, what, rect)] of other fronts' boxes) a front's box (cells) of room `room`
    lies over (overlap()), a miniature's own room excepted, else None. The one test: faults() `double` and building_fronts' seat search. Pure."""
    for owner, what, rect in rects:
        if (owner is None or owner != room) and overlap(box, rect):
            return what
    return None


def drawn(row):
    """Whether the game stands a model at a front row: a building piece the land carries (no `no_ground`), a city's own gate excepted, and
    not a door of one house whose model stands at another front (`with`, building_fronts.one_house())."""
    return not row.get("no_ground") and not row.get("with") and row.get("piece") not in ("town", "rockdoor")


def faults(buildings, plates, cores, box, spaces=None, pads=(), built=()):
    """{kind: [(name, detail)]} over KINDS. `buildings` the SEATS file's {"room:side name": row} (building_fronts.write()), `plates` the
    surface's, `cores` {room: (i0, i1, j0, j1)}, `box` the world's, `spaces` {"room:side name": space} of each front's way, `pads` the
    surface's `house_pads` rows, `built` [(room, (west, south, east, north))] the miniatures' built plates a house model stands on. Pure."""
    found = {k: [] for k in KINDS}
    boxes = {}
    for name, row in sorted(buildings.items()):
        room, side = name.split(":", 1)
        letter = side[:1]
        if row.get("no_ground") and not row.get("dropped"):      # a hand's `drop` is the user's own (ADR 0216); nothing else goes
            found["no_model"].append((name, str(row["no_ground"])))
            continue
        plate = plates.get(room)
        if not drawn(row) or plate is None or "c" not in plate:
            continue
        boxes[name] = box_cells(row, letter, plate)
        core = cores.get(room)
        reach = core_reach(row, letter, plate, core, box) if core else 0.0
        if reach > 0.0:
            found["core"].append((name, "%s box %.1f x %.1f%s reaches %.1f into the room's core" % (
                row.get("piece"), float(row.get("width", 0)), float(row.get("depth", 0)), " inside" if row.get("inside") else "", reach)))
    by_space = {}
    for name in boxes:
        space = (spaces or {}).get(name)
        if space:
            by_space.setdefault(space, []).append(name)
    for space, names in sorted(by_space.items()):
        for name in names[1:]:
            found["double"].append((name, "%s is drawn by %s too" % (space, names[0])))
    names = sorted(boxes)
    rects = house_rects(pads, built)
    for k, a in enumerate(names):
        for b in names[k + 1:]:
            if clash(boxes[a], None, [(None, b, boxes[b])]):
                found["double"].append((a, "its box over %s's" % b))
        room = a.split(":", 1)[0]
        for rect in rects:
            if clash(boxes[a], room, [rect]):
                found["double"].append((a, "its box over %s" % rect[1]))
    return found


def counts(found):
    """{kind: number}. Pure."""
    return {k: len(found.get(k, ())) for k in KINDS}


def front_spaces(edges):
    """{"room:side name": house} of the portal ways into buildings (edges.json.gz rows): the space, or the space and the way's own model where it
    has one (building_fronts.house_of(): a hand's model is a building of its own, never a second drawer of the place's house; ADR 0216), a
    plain door the house of its space's modelled main front (FIX.870)."""
    from bake.planes import building_fronts
    ways = []
    for e in edges:
        p = e.get("portal") or {}
        face = p.get("face")
        if e.get("way_kind") == "portal" and face in ("a", "b") and p.get("space"):
            ways.append(("%s:%s" % (e.get(face, ""), str(e.get("dir_" + face, "")).lower()),
                         {"space": p["space"], "by": p.get("by"), "model_file": building_fronts.hand_model_of(p)}))
    mains = building_fronts.main_models(m for _name, m in ways)
    out = {}
    for name, m in ways:
        out.setdefault(name, building_fronts.house_of(m["space"], m["model_file"], mains.get(m["space"], "")))
    return out


def built_houses(models, plates):
    """[(room, rect cells)] of the miniatures' built plates a house model stands on (edges.json.gz `models`). Pure."""
    out = []
    for room in sorted(models):
        plate = plates.get(room) or {}
        if plate.get("kind") != "built" or "c" not in plate:
            continue
        cx, cy = ml.middle(plate)
        pw, ph = (plate.get("part") or [CELL, CELL])[:2]
        out.append((room, (cx - pw / 2.0 / CELL, cy - ph / 2.0 / CELL, cx + pw / 2.0 / CELL, cy + ph / 2.0 / CELL)))
    return out


def world_faults(folder):
    """faults() of a baked world folder (mouth_seats.json, surface.json, heights.json, world.json, edges.json.gz), None where one is missing."""
    names = (ml.SEATS, "surface.json", "heights.json", "world.json", "edges.json.gz")
    if not all(os.path.exists(os.path.join(folder, n)) for n in names):
        return None

    def load(n):
        path = os.path.join(folder, n)
        with (gzip.open(path, "rt", encoding="utf-8") if n.endswith(".gz") else open(path, encoding="utf-8")) as handle:
            return json.load(handle)
    seats, surface, heights, world, edges = (load(n) for n in names)
    plates = surface.get("plates") or {}
    cores = {k: tuple(int(v) for v in r["core"]) for k, r in (heights.get("rooms") or {}).items() if len(r.get("core") or ()) == 4}
    return faults(seats.get("buildings") or {}, plates, cores, world["box"], front_spaces(edges.get("edges") or ()),
                  (surface.get("house_pads") or {}).get("list") or (), built_houses(edges.get("models") or {}, plates))


if __name__ == "__main__":
    got = world_faults(sys.argv[1] if len(sys.argv) > 1 else os.path.join("data", "world"))
    if got is None:
        sys.exit("house_faults: a baked world's files are missing")
    print(json.dumps(counts(got)))
    for kind in KINDS:
        for name, detail in got[kind]:
            print("%-9s %-16s %s" % (kind, name, detail))
