"""A cave mouth's opening and the closed sides beside it (FIX.1770). A closed side whose rocks stand in the drawn opening of a mouth, or in the
walk through it, loses only those: a piece reaching past an edge of the opening is moved to stand at that edge, one wholly in it goes, and the
barrier beside and above the opening stays. A secret mouth is left out (ADR 0504: its side looks as it did until the way is found)."""
import json
import os

from bake.coarse_plan import plan_world as pw
from bake.planes import mouth_frames, mouth_land, small_seats
from bake.side_pieces import gap_rule
from bake.side_pieces import side_portals as portals
from bake.side_pieces import side_small as sm

WALK = 2.0
FOOT = 0.05
ON_LINE = 1.0
PARALLEL = 0.9
WORDS = {letter: word for word, letter in mouth_land.SIDES.items() if len(word) > 1}
CLOSED = ("closed", "void")


def footprints_of(folder):
    """The laid cave mouths' footprints (side_small.mouth_laid_of()) less the land cut down before a knob of rock (mouth_seats.json `markers` of
    small_seats.KNOBS, FIX.2331): the rock stands before the side and the side keeps its own wall; the cut is no mouth's footprint."""
    path = os.path.join(folder, mouth_land.SEATS)
    if not os.path.exists(path):
        return sm.mouth_laid_of(folder)
    with open(path, encoding="utf-8") as handle:
        markers = json.load(handle).get("markers") or {}
    knobs = [key.rsplit(":", 1) for key, row in markers.items() if row.get("piece") in small_seats.KNOBS]
    cut = {(room, mouth_land.SIDES.get(word, "")) for room, word in knobs}
    return {place: points for place, points in sm.mouth_laid_of(folder).items() if place not in cut}


def openings_of(folder, heights, laid):
    """{(room, side letter): {"at", "out", "half", "floor", "top"}} of the laid mouths `laid` (side_small.mouth_laid_of()), each from the
    mouth's own record in mouth_seats.json: where its front stands (seats) and the opening of the frame it is drawn with (frames)."""
    path = os.path.join(folder, mouth_land.SEATS)
    if not laid or not os.path.exists(path):
        return {}
    with open(path, encoding="utf-8") as handle:
        doc = json.load(handle)
    models = {row["id"]: row["opening"] for row in mouth_frames.table()}
    out = {}
    for key, seat in (doc.get("seats") or {}).items():
        room, word = key.rsplit(":", 1)
        place = (room, mouth_land.SIDES.get(word, ""))
        floor = (heights["rooms"].get(room) or {}).get("floor")
        if place not in laid or floor is None:
            continue
        seat = seat if isinstance(seat, list) else [seat, 0.0]
        out[place] = dict(size((doc.get("frames") or {}).get(key), models), out=float(seat[0]), at=float(seat[1]), floor=float(floor))
    return out


def size(frame, models):
    """The half width and the height over the floor of the opening of `frame` (a `frames` row of mouth_seats.json, None for the plain pocket)."""
    if frame and frame.get("model") in models:
        opening, (sx, sy) = models[frame["model"]], frame["scale"][:2]
        return {"half": max(abs(x) for x in opening["x"]) * sx, "top": (opening["top"] - opening["sill"]) * sy}
    if frame and "bare" in frame:
        return {"half": frame["bare"][0] / 2.0, "top": float(frame["bare"][1])}
    return {"half": mouth_land.POCKET_HALF, "top": mouth_frames.BARE_HEIGHT[1]}


def boxes(world, edges, openings):
    """The openings of the found mouths as boxes in world units: (centre x, y, along x, y, out x, y, half width, out from, out to, z from, z to)."""
    secret = set()
    for e in edges:
        for room, word, face in ((e.get("a"), e.get("dir_a"), "a"), (e.get("b"), e.get("dir_b"), "b")):
            if ((e.get("door") or {}).get("secret") and portals.covered_on(e, face)) or (e.get("discovery") or {}).get("secret"):
                secret.add((str(room), mouth_land.SIDES.get(word, "")))
    out = []
    for (room, letter), row in sorted(openings.items()):
        word = WORDS.get(letter)
        ends = None if (room, letter) in secret or word not in pw.SIDES else sm.mouth_ends(world, {"a": room, "dir_a": word})
        if ends is None:
            continue
        along = (1.0, 0.0) if letter in "ns" else (0.0, 1.0)
        x, y = ((ends[0][i] + ends[1][i]) / 2.0 + along[i] * row["at"] for i in (0, 1))
        seat = row.get("out", 0.0)
        out.append((x, y) + along + tuple(float(v) for v in pw.SIDES[word]) + (
            row["half"], min(-WALK, seat - WALK), seat + WALK, row["floor"], row["floor"] + row["top"]))
    return out


def near(found, by_key, geos):
    """{key: the boxes of `found` that reach the closed side's line} for the closed sides among `geos`."""
    out = {}
    for key, g in geos.items():
        if (by_key.get(key) or {}).get("kind") not in CLOSED:
            continue
        for box in found:
            u, v = g.uv(box[0], box[1])
            reach = box[6] + max(-box[7], box[8]) + WALK
            if -reach < u < g.L + reach and abs(v) < reach:
                out.setdefault(key, []).append(box)
    return out


def stands_in(g, p, box, passable):
    """Whether piece `p` of side `g` stands in the opening `box`."""
    x, y, tx, ty, nx, ny, half, s0, s1, z0, z1 = box
    if p.lift > 0 or p.role in passable or p.z >= z1 or p.z + p.h <= z0 + FOOT:
        return False
    along, across = (p.x - x) * tx + (p.y - y) * ty, (p.x - x) * nx + (p.y - y) * ny
    wide = p.ar * abs(g.dx * tx + g.dy * ty) + p.wr * abs(g.nx * tx + g.ny * ty)
    deep = p.ar * abs(g.dx * nx + g.dy * ny) + p.wr * abs(g.nx * nx + g.ny * ny)
    return abs(along) < half + wide - 1e-6 and across + deep > s0 and across - deep < s1


def clear(sp, g, pieces, found, ground):
    """`pieces` of side `g` with the openings `found` emptied, and the spans of the side's line those openings take: (pieces, spans)."""
    spans = []
    for box in found:
        cu, cv = g.uv(box[0], box[1])
        parallel = abs(g.dx * box[2] + g.dy * box[3]) > PARALLEL
        lo, hi = cu - box[6], cu + box[6]
        if parallel and abs(cv) < ON_LINE and max(lo, 0.0) < min(hi, g.L):
            spans.append((max(lo, 0.0), min(hi, g.L)))
        kept, gone = [], []
        for p in pieces:
            if not stands_in(g, p, box, sp.NONBLOCK_ROLES):
                kept.append(p)
                continue
            at = lo - p.ar if p.u - p.ar < lo else hi + p.ar if p.u + p.ar > hi else None
            moved = parallel and at is not None and 0.0 <= at <= g.L and shift(sp, g, p, at, ground)
            kept.extend([p] if moved else [])
            gone.extend([] if moved else [p])
        if parallel:
            for edge, way in ((lo, -1), (hi, 1)):
                room = edge if way < 0 else g.L - edge
                reached = any((p.u - edge) * way > 0 and (p.u - edge) * way - p.ar <= gap_rule.GAP_MOST for p in kept)
                if room <= gap_rule.GAP_MOST or reached:
                    continue
                for p in sorted(gone, key=lambda p: abs(p.u - edge)):
                    if 0.0 <= edge + way * p.ar <= g.L and shift(sp, g, p, edge + way * p.ar, ground):
                        gone.remove(p)
                        kept.append(p)
                        break
        pieces = kept
    return pieces, spans


def shift(sp, g, p, u, ground):
    """Moves piece `p` to `u` along side `g` and stands it there again; False, and `p` as it was, where it does not stand."""
    was = p.u, p.x, p.y, p.z, p.r, p.h
    p.x, p.y, p.u = p.x + g.dx * (u - p.u), p.y + g.dy * (u - p.u), u
    if sp.stand(ground, [p], side=g)[0] and sp.sw.out_of_water([p], ground)[0]:
        return True
    p.u, p.x, p.y, p.z, p.r, p.h = was
    return False
