from __future__ import annotations

import random
import re

import numpy as np

from bake.coarse_plan import plan_world as pw
from bake.inputs import sky

BOULDERS = re.compile(r"\bboulders\b", re.I)
SLOPE = re.compile(r"\b(?:hillsides?|mountain ?sides?|incline|flank|(?<!wall )slop(?:e|es|ing))\b", re.I)
FEW = re.compile(r"\b(?:occasional|few|some)\b(?:[\s,-]+[\w-]+){0,3}?[\s,-]+boulders\b", re.I)
SIDE = {s: re.compile(r"(?<!farther )(?<!further )\b%s(?:ern|wards?)?\b" % s, re.I) for s in ("north", "east", "south", "west")}
KIND = "boulder_field"
COUNT, REACH, START = 14, 11.0, 0.8
WIDTHS = (0.8, 2.6)
ROOM_DEPTH = 4.0
RING = np.arange(8) * (np.pi / 4.0)


def names(text, side):
    return any(BOULDERS.search(s) and not FEW.search(s) and SLOPE.search(s) and SIDE[side].search(s) for s in re.split(r"(?<=[.!?;])\s+", text or ""))


def outward(P, world, e):
    for rid, room, side in P.sc.faces_of(world, e):
        if not sky.covered(room.get("sky", sky.OPEN)) and float(room.get("scale") or 1.0) >= pw.FULL and names(room.get("text"), side):
            return 1.0 if rid == e["a"] and side == e["dir_a"] else -1.0
    return None


def in_room(P, rooms, ground, p):
    land = float(ground.at(p.x, p.y))
    for room, (west, south, east, north) in rooms:
        dx = max(west - p.x, 0.0, p.x - east)
        dy = max(south - p.y, 0.0, p.y - north)
        if dx * dx + dy * dy < p.wr * p.wr and (room.get("z") == 0 or abs(float(room.get("floor") or 0.0) - land) <= ROOM_DEPTH):
            return True
    return False


def scatter(P, key, g, sign):
    rng = random.Random(P.seed_of(key, "strewn"))
    start = max(g.hi, 0.0) if sign > 0 else max(-g.lo, 0.0)
    out = []
    for i in range(COUNT):
        u = g.L * (i + rng.random()) / COUNT
        v = sign * (start + START + (REACH - START) * rng.random() ** 1.2)
        w = WIDTHS[0] + (WIDTHS[1] - WIDTHS[0]) * rng.random() ** 2
        out.append(P.make(g, rng, KIND, "small", u, w, v))
    return out


def lay(P, world, edges, ground, ways, pieces, geos, counts):
    if world.get("framed"):
        return
    rooms = []
    for room in world["rooms"].values():
        rect = pw.drawn_rect(room)
        if rect:
            (west, south), (east, north) = P.plan_to_world(rect[:2]), P.plan_to_world(rect[2:])
            rooms.append((room, (west, south, east, north)))
    for e in edges:
        key = e["key"]
        if e.get("kind") not in ("closed", "void") or key not in geos:
            continue
        sign = outward(P, world, e)
        if sign is None:
            continue
        laid = []
        for p in scatter(P, key, geos[key], sign):
            ring_x, ring_y = p.x + p.wr * np.cos(RING), p.y + p.wr * np.sin(RING)
            if P.inside_box(ground, p.x, p.y) and not in_room(P, rooms, ground, p) and not P.sw.in_water(ground, ring_x, ring_y).any():
                laid.append(p)
        laid, _ = P.stand(ground, P.clear_ways(laid, ways, ground)[0])
        for p in laid:
            p.ar = 0.0
        if laid:
            pieces.setdefault(key, []).extend(laid)
            counts["strewn_sides"] += 1
            counts["strewn_boulders"] += len(laid)
