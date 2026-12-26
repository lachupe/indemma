"""A town's great hedge (bake/inputs/town_hedge.py) laid as pieces of the town ring: models end to end along its curve, standing on the ground there,
clear of every way that crosses it. Each stretch is a pseudo side of the ring (city_ring.ring_key()) with a line of its own, so that it shows with the street beside it
and turns see-through before the player as the town's walls do."""
from __future__ import annotations

import math
import zlib
from itertools import pairwise

import numpy as np

from bake.coarse_plan import plan_world as pw
from bake.inputs import ring_course, town_hedge
from bake.side_pieces import side_kits as sk

CELL = town_hedge.CELL
OF = "hedge"
GROUP = 4
LAP = 0.125
TALL, WIDE = (0.94, 1.07), (0.96, 1.08)
SINK = 0.06
REACH, EDGE = 2.5, 0.01
WAY_RUN, STEMS = 0.5, 0.22


def hedge_of(world, room):
    """The hedge of the town whose frame room `room` stands in."""
    return (world.get("town_hedges") or {}).get(((world.get("ring") or {}).get("frame") or {}).get(room))


def crossings(world, edges, line):
    """How far along the walk `line`, in metres, each way crosses it: a way runs half a cell, to the middle of its room, out of each side of its opening."""
    from bake.side_pieces import city_ring
    far = np.concatenate([[0.0], np.cumsum(np.hypot(*np.diff(line, axis=0).T))]) * CELL
    out = []
    for e in edges:
        stretch = city_ring.stretch_lattice(world, e) if e.get("kind") in city_ring.WAY_KINDS and e.get("dir_a") in pw.SIDES else None
        if stretch is None:
            continue
        mid = [(a + b) / 2.0 for a, b in zip(*stretch, strict=True)]
        way = pw.SIDES[e["dir_a"]]
        along, across = (line - mid) @ way, (line - mid) @ (-way[1], way[0])
        for i in np.flatnonzero(((across[:-1] < 0.0) != (across[1:] < 0.0)) & (np.abs(along[:-1]) <= WAY_RUN)):
            share = across[i] / (across[i] - across[i + 1])
            out.append(float(far[i] + share * (far[i + 1] - far[i])))
    return sorted(out)


def lots(text):
    return zlib.crc32(text.encode())


def between(pair, share):
    return pair[0] + (pair[1] - pair[0]) * share


def spots(line, gaps, module):
    """The hedge's models along `line`: [(x, y, ahead, length, (turn behind, turn ahead))] in lattice cells, metres and radians, whole ones stretched a
    little to end where a gap begins; each turn the one to its neighbour at that end (0 at a run's end)."""
    from bake.side_pieces import city_ring
    far = np.concatenate([[0.0], np.cumsum(np.hypot(*np.diff(line, axis=0).T))]) * CELL
    at = lambda d: np.array([np.interp(d, far, line[:, 0]), np.interp(d, far, line[:, 1])])
    for start, end in city_ring.free_spans(float(far[-1]), gaps):
        count = max(1, round((end - start) / module))
        ends = [at(d) for d in np.linspace(start, end, count + 1)]
        turns = [math.atan2(b[1] - a[1], b[0] - a[0]) for a, b in pairwise(ends)]
        run = []
        for i, (a, b) in enumerate(pairwise(ends)):
            bends = tuple(abs(math.remainder(turns[i] - turns[k], math.tau)) if 0 <= k < count else 0.0 for k in (i - 1, i + 1))
            run.append(((a + b) / 2.0, turns[i], math.dist(a, b) * CELL, bends))
        yield run


def lay(P, world, edges, ground):
    """{"pieces", "geos"} of the hedges round this storey's towns, {} without one."""
    from bake.side_pieces import city_ring
    hedges, frame = world.get("town_hedges") or {}, (world.get("ring") or {}).get("frame") or {}
    out = {"pieces": {}, "geos": {}}
    every = list({e["key"]: e for e in [*(edges or ()), *(world.get("storey_edges") or ())]}.values())
    for space, hedge in sorted(hedges.items()):
        rooms = sorted(rid for rid in world["rooms"] if frame.get(rid) == space and city_ring.course_storey(world, rid))
        streets = [rid for rid in rooms if not city_ring.room_roofed(world, rid)]
        if not streets:
            continue
        shown = [(rid, *city_ring.rect_middle(P, city_ring.room_rect(world, rid))) for rid in streets]
        for file in hedge["pieces"]:
            sk.PROPS[file] = 0.0
        counted = {}
        for number, line in enumerate(town_hedge.curves(hedge)):
            half = float(hedge["gap"]) / 2.0
            gaps = [(at - half, at + half) for at in crossings(world, every, line)]
            last = None
            for run in spots(line, gaps, module_of(hedge)):
                for first in range(0, len(run), GROUP):
                    part = run[first:first + GROUP]
                    laid = []
                    a, b = P.plan_to_world(tuple(part[0][0])), P.plan_to_world(tuple(part[-1][0]))
                    turn = part[0][1] if len(part) == 1 else math.atan2(b[1] - a[1], b[0] - a[0])
                    ahead = (math.cos(turn), math.sin(turn))
                    p = (a[0] - ahead[0] * part[0][2] / 2.0, a[1] - ahead[1] * part[0][2] / 2.0)
                    q = (b[0] + ahead[0] * part[-1][2] / 2.0, b[1] + ahead[1] * part[-1][2] / 2.0)
                    room = city_ring.nearest_anchor(shown, (a[0] + b[0]) / 2.0, (a[1] + b[1]) / 2.0)
                    key = city_ring.ring_key(room, counted.get(room, 0), OF)
                    counted[room] = counted.get(room, 0) + 1
                    width = float(hedge["width"])
                    g = P.Geo(key, p, q, (ahead[1], -ahead[0]), -width / 2.0, width / 2.0, P.sc.run_course(key, 1, width))
                    for middle, way, long, bends in part:
                        lot = lots("%s/%d/%d/%d" % (space, number, round(middle[0] * CELL), round(middle[1] * CELL)))
                        files = [file for file in hedge["pieces"] if file != last] or hedge["pieces"]
                        last = files[lot % len(files)]
                        tall, wide = between(TALL, (lot >> 8 & 255) / 255.0), between(WIDE, (lot >> 16 & 255) / 255.0)
                        hand = 1.0 if lot >> 24 & 1 else -1.0
                        (dx, dy), length = stretch(way, long, bends, width)
                        X, Y = P.plan_to_world(tuple(middle))
                        X, Y = X + dx, Y + dy
                        out_way = (math.sin(way) * hand, -math.cos(way) * hand)
                        foot = footing(getattr(ground, "land", ground), X, Y, way, long, width)
                        size = (length, float(hedge["height"]) * tall, width * wide)
                        laid.append(city_ring.place(P, g, last, "kit_wall", X, Y, out_way, model_size(last, size), foot - SINK - roots(last, size[1])))
                    out["pieces"][key], out["geos"][key] = laid, g
    return out if out["pieces"] else {}


def module_of(hedge):
    lo, hi = sk.box(hedge["pieces"][0])
    return float(hi[0] - lo[0]) / (1.0 + LAP)


def miter(width, bend):
    """How far a model of `width` reaches past its end to close the outer side of a turn of `bend` there."""
    return width / 2.0 * math.tan(bend / 2.0)


def stretch(way, long, bends, width):
    """((dx, dy) metres from its spot, its length) of one model of spots(): lapped, and reaching past each end only by that end's own miter()."""
    behind, beyond = (miter(width, bend) for bend in bends)
    shift = (beyond - behind) / 2.0
    return (math.cos(way) * shift, math.sin(way) * shift), long * (1.0 + LAP) + behind + beyond


def model_size(file, size):
    """The size to lay the model at for a hedge `size` (long, high, wide): its box also holds the roots under its ground."""
    lo, hi = sk.box(file)
    return size[0], (hi[1] - lo[1]) * size[1] / hi[1], size[2]


def roots(file, high):
    """How far the model's roots reach under the foot of a hedge `high` metres tall."""
    lo, hi = sk.box(file)
    return -float(lo[1]) * high / float(hi[1])


def footing(ground, X, Y, way, long, width):
    """The lowest ground under the trunks of one model: they stand in two rows, STEMS of its width to either side of its middle."""
    along, across = np.meshgrid(np.linspace(-0.5, 0.5, 5) * long, np.array((-1.0, 0.0, 1.0)) * STEMS * width)
    return float(np.min(ground.at(X + along * math.cos(way) - across * math.sin(way), Y + along * math.sin(way) + across * math.cos(way))))


def closes(world, e):
    """Whether the great hedge is what closes side `e`, which has no way: straight out of it, within REACH cells and before any other room, that hedge
    stands. The side then stays open to it."""
    from bake.side_pieces import city_ring
    room, side = e.get("a"), e.get("dir_a")
    hedge = hedge_of(world, room)
    if hedge is None or e.get("b") or (world.get("hand_sides") or {}).get((room, side)):
        return False
    stretch = city_ring.stretch_lattice(world, e)
    if stretch is None:
        return False
    line = town_hedge.curve(hedge["lines"][0])
    mid, way = np.array([(a + b) / 2.0 for a, b in zip(*stretch, strict=True)]), np.array(pw.SIDES[side], float)
    if not ring_course.inside([tuple(p) for p in line], *mid):
        return False
    along, across = (line - mid) @ way, (line - mid) @ np.array((-way[1], way[0]))
    out = [float(along[i]) for i in np.flatnonzero(((across[:-1] < 0.0) != (across[1:] < 0.0)) & (along[:-1] > -EDGE))]
    if not out or min(out) > REACH:
        return False
    beyond = mid + way * EDGE
    ahead = mid + way * max(min(out), EDGE)
    low, high = np.minimum(beyond, ahead), np.maximum(beyond, ahead)
    for other in world["rooms"]:
        x0, y0, x1, y1 = city_ring.room_rect(world, other)
        if other != room and city_ring.course_storey(world, other) and x0 < high[0] + EDGE and x1 > low[0] - EDGE and y0 < high[1] + EDGE and y1 > low[1] - EDGE:
            return False
    return True
