#!/usr/bin/env python3
"""The rooms' planes for the whole map at once (docs/tasks/archive/height-field/MIGRATION-2026-10-20.md step 1; TERRAIN-METHOD-2026-10-19.md
5.1 step 1): every natural room's (h, gx, gy), from what does not depend on the solved land, before any land is made.

The planes-and-faces stage solved them a 35-cell tile at a time on the land the old solver left, holding the rooms an earlier tile
had solved and the ring round the tile at the bake's floors: so the floors came out different by the bake's mode (17,603 rooms, up
to 9.6, quick against release) and by the tiles' order, and a word fact between two rooms moved only the one that happened to be
free. Here one least squares over every room, the bake's only plane solver (BAKE.11: the tiles hold its planes, bake/planes/planes_region.py
planes_step), with none of that:
  - the prior: h toward the story solve's floor (the specs' f, the same in both modes), the tilt toward the coarse base's slope
    under the room (over about three cells);
  - a walked exit: the two planes meet at their shared side's middle (a CLIMB weakly, a bridge's deck strongly);
  - up/down exits: the upper room over the lower by the step table's step (step_of()), as inequality rounds; two rooms that touch
    with no compass exit across their side by the neighbour table's (a step in the land, cut by tools/massifs.py, FEAT.74), a
    number in the words between them winning over either;
  - the words (read_words()): "rises N feet" and "N feet high" as equalities, "blocks the way" as an order;
  - the side facts (tools/side_facts.py): across a shared side, the order hard to a face's drop, the stated amount soft (the
    user, 2026-10-03); none from a reading's rise alone (a view), none against the story solve's floors by more than a face,
    none where the two rooms' words contradict;
  - held: built rooms, water, bridges' decks and the hand's statements and lakes (HOLD), at their floors;
  - the tilt bounded by class (TILT_BOUND), as rounds.
A sparse conjugate-gradient solve of the normal equations (numpy only), Jacobi preconditioned, warm started each round.

  planes = room_planes.solve(inputs, descs, hold, side_facts, say)    # {id: (h, gx, gy)}, and optional result tables
"""
from __future__ import annotations

import collections
import math
import os
import re
import time

import numpy as np

from bake.shared import exit_rule
from bake.planes import landform_names
from bake.planes import planes_faces as pf
from bake.surface import surface_bake as sb
from bake.surface import constraint_pieces
from bake.land import landform_field as lf
from bake.shared import solver
from bake.planes import word_cliffs
from bake.land.water_course import water_course
from bake.shared.grid import TUNING

FACE_DROP = pf.FACE_DROP
W_STEP_STAY = float(TUNING["step_stay"])   # the lower room of an up/down step between neighbours keeps its floor: the
                                # step goes into the upper room's height ("a bit more extra height"; FEAT.74: dips 58 -> 43 for 3 more steps)
## A walked shore (FIX.294, the user at Mirrormere 16465 and 16466, 2026-10-25: "the river coastlive looks totally unapproachable, but exit
## west is there and works very well in both rooms"): a land room a compass exit walks into a room of water from stands over the water by at
## most SHORE_CAP_SHARE of what the tiles walk as a ramp, not a stair (planes_region.side_kinds_step(): a stair where the drop over the
## two half cells passes 8 x the steeper class's G_WALK), whatever the story solve's floors stepped there. On main's bake of 2026-10-25 the
## walked water sides drawn as a stair stood over the water by 0.87 to 2.5 of it (half of them over 1.67), those drawn as a ramp by up to
## 1.58 (99 in 100 under 1.36): Mirrormere's Rocky Path 16290 at 69.2 and 16291 at 65.7 over the lake at 56.4, 2.3 and 1.7 of it.
SHORE_CAP_SHARE = 1.2
## ... yielding to the walks (weight at most SHORE_WEIGHT_MOST, the walk caps' 1e6): where the cap and a chain of walked steps cannot both
## hold, the shore stands higher, never a road's step over WALK_CAP. The trial of 2026-10-26: 16289 A Rocky Path walks north into The
## Dimrill Stair 16477, let down to its pool (HS.43, MAPEDIT.108); capped over it, the Rocky Path came down 5.4 under its story floor
## and dragged the Redhorn road with it, 15275-15276 5.9 and two more over 4.6 (redhorn_pass_smoke).
SHORE_WEIGHT_MOST = 1e3



WAY_IN_SIDES = {"north": (0.0, 0.5), "east": (0.5, 0.0), "south": (0.0, -0.5), "west": (-0.5, 0.0)}


def way_in_door(rect, direction):
    """The middle of the side of `rect` (west, south, width, height in cells) a compass way leaves by (FIX.798 step 4's way-in meets)."""
    west, south, wide, deep = rect
    fx, fy = WAY_IN_SIDES[direction]
    return west + wide * (0.5 + fx), south + deep * (0.5 + fy)

def shore_cap(land_cls):
    """How far over a room of water a land room of class `land_cls` that walks into it stands at most (units, room middles)."""
    return SHORE_CAP_SHARE * 8.0 * max(sb.G_WALK.get(land_cls, sb.G_WALK["field"]), sb.G_WALK["water"])


## ... and the land beside a room of water never under it (FIX.295, the user at 110836 Curve in the River: "And then there are some squares"):
## 110760 and 110781 at 32.7 and 31.4 beside the Silverlode's 110839-110841 at 33.53 stood the water on a straight wall along the cell's
## line, square pits beside it (their story floors 34.8 and 36.7: the plane solve let them down the slope to 110761 at 28). A free land room
## sharing a side with one stands BANK_OVER over its water, unless the story's floors put it under by more than BANK_RAISE_MOST (a drop
## the water stays off: water_bake.BANK_DROP_MOST's rule).
BANK_OVER = 0.3
BANK_RAISE_MOST = 4.0
## ... a softer rule than a walked shore's cap (1e6): a bank between a high reach and a low one it walks into keeps the walk.
BANK_WEIGHT_MOST = 1e3
## Where the land still stands under a river beside it after the solve, the river steps down to lie between its banks (FIX.295, the user's
## choice at 110836, 2026-10-25: the river steps down its slope rather than the banks being raised): a room of water stands BANK_UNDER under
## the lowest land room sharing a side with it, and no water downstream of it (joined, at its level or lower before) stands over it: the
## reach steps down in cascades between rooms (the tiles' steps), never lying on the cell's line over the land. A room of water held by
## the hand (its fall's top, a lake of the hand) keeps its level.
RIVER_BANK_UNDER = 0.1
## A bank deeper than this under the river is a drop the water stays off (a river along a cliff's top, a gorge's floor under it): no step.
RIVER_STEP_MOST = 6.0


def step_rivers(level, land_beside, joined, keep=(), flows=()):
    """The rooms of water's levels stepped under their banks: `level` {water room: level}, `land_beside` {water room: [floors of the land
    rooms sharing a side with it]}, `joined` [(a, b)] rooms of water side by side; `keep` rooms never moved; `flows` {(from, to)} the FLOW
    exits. Returns {room: new level} for the rooms lowered: each no higher than its lowest bank less RIVER_BANK_UNDER, and every room it
    feeds (joined and lower before, or at its level with a FLOW way to it or no FLOW way either way) no higher than it."""
    new = dict(level)
    for w, floors in land_beside.items():
        if w in keep or w not in new or not floors:
            continue
        low = [f for f in floors if f >= level[w] - RIVER_STEP_MOST]
        if low:
            new[w] = min(new[w], min(low) - RIVER_BANK_UNDER)
    nbrs = collections.defaultdict(set)
    for a, b in joined:
        if a in new and b in new:
            nbrs[a].add(b)
            nbrs[b].add(a)
    todo = sorted((w for w in new if new[w] < level[w] - 1e-6), key=int)
    while todo:
        a = todo.pop()
        for b in sorted(nbrs[a], key=int):
            if b in keep or level[b] > level[a] + 1e-6:
                continue                    # upstream of it: the water falls from there to here
            if abs(level[b] - level[a]) <= 1e-6 and (b, a) in flows and (a, b) not in flows:
                continue                    # at its level, but it flows from there: a cascade down to here
            if new[b] > new[a] + 1e-6:
                new[b] = new[a]
                todo.append(b)
    return {w: float(np.float16(v)) if float(np.float16(v)) <= v else float(np.nextafter(np.float16(v), np.float16(-np.inf)))
            for w, v in new.items() if v < level[w] - 1e-3}


def cut_course(level, land_beside, course, keep=(), floors=None, holds=()):
    """The water let down along its course so that it rises nowhere downstream (ADR 0033): `level` {water room: level}, `land_beside`
    {water room: [floors of the land rooms sharing a side with it]}, `course` {(from, to)}, `keep` rooms never moved, `floors` {room:
    floor} of the rooms that are no water, `holds` [(upper, lower, amount)] the solve's orders, walked steps and guarantees: upper stands at
    least amount over lower. No course step may come to rise, or rise further (a kept room below a lowered one). A course step whose fall a hold asks keeps it. A stretch of rooms to be let down is left whole as it stands where the land climbs with the water (some
    room's water within BANK_STEP of its lowest bank would end further than that under it) or a hold that was met would break. Returns ({room: new level} for the rooms lowered, the stretches left [[room]])."""
    down = collections.defaultdict(set)
    for a, b in course:
        if a in level and b in level:
            down[a].add(b)
    before = dict(floors or {}, **level)
    kept = [(u, l, need) for u, l, need in holds if u in before and l in before and before[u] - before[l] >= need - 0.05]
    kept += [(a, b, 0.0) for a in down for b in sorted(down[a], key=int)]
    falls = {}
    for u, l, need in kept:
        if need > 0 and l in down.get(u, ()):
            falls[(u, l)] = max(need, falls.get((u, l), 0.0))
    new = dict(level)
    todo = sorted(down, key=int)
    while todo:
        a = todo.pop()
        for b in sorted(down[a], key=int):
            most = new[a] - falls.get((a, b), 0.0)
            if b not in keep and new[b] > most + 1e-6:
                new[b] = most
                todo.append(b)
    lowered = {w for w in new if new[w] < level[w] - 1e-3}
    near = {w: set() for w in lowered}
    for a in lowered:
        for b in down.get(a, ()):
            if b in lowered:
                near[a].add(b)
                near[b].add(a)
    seen, stretches = set(), []
    for start in sorted(lowered, key=int):
        if start in seen:
            continue
        stretch, todo = {start}, [start]
        while todo:
            for b in near[todo.pop()] - stretch:
                stretch.add(b)
                todo.append(b)
        seen |= stretch
        stretches.append(stretch)
    left = [s for s in stretches
            if any(land_beside.get(w) and min(land_beside[w]) - level[w] <= BANK_STEP < min(land_beside[w]) - new[w] for w in s)]
    while True:
        out = {w: new[w] for s in stretches if s not in left for w in s}
        after = dict(before, **out)
        moved = {w for u, l, need in kept if after[u] - after[l] < min(before[u] - before[l], need) - 0.01 for w in (u, l) if w in out}
        if not moved:
            break
        left += [s for s in stretches if s not in left and s & moved]
    left = sorted((sorted(s, key=int) for s in left), key=lambda s: int(s[0]))
    return {w: float(np.float16(v)) if float(np.float16(v)) <= v else float(np.nextafter(np.float16(v), np.float16(-np.inf)))
            for w, v in out.items()}, left


LOW_SPOT = 0.3
BANK_STEP = 2.4
BANK_WEIGHT_KEPT = 1e4
KEPT_ORDERS = ("bank kept", "walk kept", "order kept")
WALK_CAP = 4.6                  # a walked step's rise at most (relief_read's rough_step_max, Grid.LEVEL_HEIGHT), unless the story solve's
                                # floors already step more there: the plane solve never makes a walked step steeper than both (redhorn_pass_smoke)
WAY_IN_CAP = "way-in walk cap"  # a compass way into a miniature's land room steps WALK_CAP at most (FIX.798 step 4), an agreed wall's upper
                                # room's too: the agreed wall frees its sides' walk caps (WALL_WALK), not its doorway (105535 into 119914)
SET_IN_LEAST = 0.05             # cells: a set_in orders only the rooms sharing its side over this length (16291 touches 16350's
                                # north side over 0.0005 of a cell, its rect's rounding: a road the walks hold, not the hill)
W_FACT_STAY = 8.0               # the room whose words state the wall (or the drop) keeps its floor: the room across moves (20 of the
                                # 23 new dips were rooms that said "a wall rises" sunk under all their walked neighbours)
# a strong word wall (tools/word_cliffs.py: a cliff or a wall of rock, 6 or more, no walked exit) whose room across agrees, by its own
# words on the shared side or by the two names (HIGH_NAME over LOW_NAME): the order is hard to WALL_SHARE of the stated height, so the
# upper room stands over the wall's top and the word cliffs cut the face between them (8303 Road through the Lower Pass, "a rather
# high cliff towers above you" to the north, under 101449 Trail to the High Pass: 2.5 apart, the order's face drop, before)
WALL_AGREE = TUNING["wall_agree"]     # off | facts (the room across's words on the side) | names | both
WALL_SHARE = float(TUNING["wall_share"])   # word_cliffs.py cuts where the room across stands 0.7 of it over the top
WALL_MOST = float(TUNING["wall_most"])       # units: the most an agreed wall orders the two
W_WALL_STAY = float(TUNING["wall_stay"])  # the lower room of an agreed wall keeps its floor: the upper one rises (8, the
                                # speaker's stay, let the order sink lower rooms under their walks: dips 38 -> 68 in the proxy)
WALL_WALK = float(TUNING["wall_walk"])     # units: the most an agreed wall's upper room stands over a room it walks to
                                # (its neighbours follow it up; 0: off. Without, 27 of 30 new steps of 7 were these walks)
WALL_AGAINST = bool(TUNING["wall_against"])   # also where the story solve put them the other way by more than a face
WALL_LEAST = 6.0                # units: word_cliffs.HEIGHT_LEAST
HIGH_NAME = re.compile(r"\b(high|higher|upper|top|crest|atop|summit|peaks?|" + landform_names.noun("ridge", "ridge") + r"|plateau|heights|above|overlook(?:ing)?|cliff ?tops?|ledges?)\b", re.I)
LOW_NAME = re.compile(r"\b(lower|bottom|valley|vale|ravine|canyon|gorge|depression|hollow|under|below|beneath|foot|floor|pit|dell|"
                      r"gully|gulch|basin|trench|chasm)\b", re.I)


def name_height(name):
    """+1 a name of high ground (Trail to the High Pass, Top of a Down), -1 of low ground (Bottom of a Ravine), 0 both or neither."""
    return int(bool(HIGH_NAME.search(name or ""))) - int(bool(LOW_NAME.search(name or "")))


class Rows:
    """Rows of a weighted least squares: sum w (a . x - b)^2, each row a few (column, value) pairs."""

    def __init__(self):
        self.r, self.c, self.v, self.b, self.w = [], [], [], [], []
        self.n = 0

    def add(self, coef, rhs, w):
        if not coef:
            return
        for k, v in coef.items():
            self.r.append(self.n)
            self.c.append(k)
            self.v.append(v)
        self.b.append(rhs)
        self.w.append(w)
        self.n += 1

    def arrays(self):
        return (np.array(self.r, np.int64), np.array(self.c, np.int64), np.array(self.v, np.float64),
                np.array(self.b, np.float64), np.array(self.w, np.float64))


def _entries(parts):
    """The rows of `parts` (Rows.arrays() tuples) as one list of entries: (row, column, value), the rows ascending, and each row's rhs and weight."""
    R = np.concatenate([p[0] + off for p, off in zip(parts, np.cumsum([0] + [len(p[3]) for p in parts[:-1]]), strict=False)])
    return R, np.concatenate([p[1] for p in parts]), np.concatenate([p[2] for p in parts]), np.concatenate([p[3] for p in parts]), \
        np.concatenate([p[4] for p in parts])


def _cg(R, C, V, b, w, x, tol, most):
    """CG on the normal equations of one part of the rooms, from `x`, its columns' values (in place; with no row they stay): `R`, `C`, `V` the
    entries by the part's own row and column numbers, `b` and `w` of its rows. Stops at a residual under `tol` of the part's own right side (its
    own stop). Every sum runs over the part alone, so its answer hangs on no other part. Returns (iterations, relative residual)."""
    if len(b) == 0:
        return 0, 0.0

    def normal(v):
        return np.bincount(C, V * (w * np.bincount(R, V * v[C], minlength=len(b)))[R], minlength=len(x)) + 1e-9 * v
    rhs = np.bincount(C, V * (w * b)[R], minlength=len(x))
    diag = np.bincount(C, w[R] * V * V, minlength=len(x)) + 1e-9
    r = rhs - normal(x)
    norm = max(np.linalg.norm(rhs), 1e-30)
    if np.linalg.norm(r) <= tol * norm:
        return 0, float(np.linalg.norm(r) / norm)
    z = r / diag
    p = z.copy()
    rz = r @ z
    it = 0
    for it in range(1, most + 1):
        q = normal(p)
        a = rz / (p @ q)
        x += a * p
        r -= a * q
        if np.linalg.norm(r) <= tol * norm:
            break
        z = r / diag
        rz2 = r @ z
        p = z + (rz2 / rz) * p
        rz = rz2
    return it, float(np.linalg.norm(r) / norm)


def _room_edges(R, Cc, n):
    """Pairs of rooms (column // 3) that share a row, and each room with its own three columns."""
    order = np.argsort(R, kind="stable")
    first = np.full(int(R.max()) + 1 if len(R) else 0, -1, np.int64)
    first[R[order][::-1]] = Cc[order][::-1]
    a, c = Cc // 3, first[R] // 3
    keep = a != c
    return a[keep], c[keep], n // 3


def room_parts(a, c, rooms):
    """The connected parts of the rooms through the shared rows: a label per room (min-label spread with pointer jumping)."""
    label = np.arange(rooms)
    while True:
        old = label.copy()
        np.minimum.at(label, a, label[c])
        np.minimum.at(label, c, label[a])
        label = label[label]
        if np.array_equal(label, old):
            return label


def _column_limits(n):
    """The threshold of each column: a plane's h on solver.THRESHOLD, its slopes on 1/SLOPE_GRID (ADR 0260)."""
    limit = np.full(n, 1.0 / solver.SLOPE_GRID)
    limit[0::3] = solver.THRESHOLD
    return limit


def pcg(parts, n, x0, tol=1e-10, most=20000, settled=None, changed=()):
    """Solve the normal equations of the rows in `parts` from x0 (ADR 0260): each connected part of the rooms by itself, with its own
    stop (an edit in one part changes no other). `settled` {part: residual}, the caller's from call to call, holds the parts whose last solve
    took no step, `changed` the rooms with another row since: a settled part with none of them is not solved, for the same rows from the same
    start take no step again. A part that took a step is solved again though its rows stay: its residual, read off its planes instead of
    carried on from step to step, may ask for one more. Returns (x, the most iterations of a part, the worst relative residual)."""
    R, Cc, V, b, w = _entries(parts)
    x = x0.copy()
    if n == 0 or len(b) == 0:
        return x, 0, 0.0
    a, c, rooms = _room_edges(R, Cc, n)
    label = room_parts(a, c, rooms)
    settled = {} if settled is None else settled
    for part in label[list(changed)].tolist():
        settled.pop(part, None)
    part_of = label[Cc // 3]
    place = np.zeros(n, np.int64)
    most_it, worst = 0, 0.0
    for part in np.unique(label).tolist():
        it, res = 0, settled.get(part)
        if res is None:
            mine, at = np.flatnonzero(part_of == part), np.flatnonzero(np.repeat(label == part, 3))
            row = R[mine]
            first = np.diff(row, prepend=-1) > 0
            place[at] = np.arange(len(at))
            own = x[at]
            it, res = _cg(np.cumsum(first) - 1, place[Cc[mine]], V[mine], b[row[first]], w[row[first]], own, tol, most)
            x[at] = own
            if it == 0:
                settled[part] = res
        most_it, worst = max(most_it, it), max(worst, res)
    return x, most_it, worst


def water_over_low_spots(levels, rooms, course):
    near = {i: set() for i in levels}
    for i in levels:
        for _d, ts, _fl in rooms[i]["exits"]:
            for t in map(str, ts):
                if t in near and t != i:
                    near[i].add(t)
                    near[t].add(i)
    seen, over = set(), set()
    for start in levels:
        if start in seen:
            continue
        stretch, todo = {start}, [start]
        while todo:
            a = todo.pop()
            for b in near[a]:
                if b not in stretch and abs(levels[a] - levels[b]) <= LOW_SPOT:
                    stretch.add(b)
                    todo.append(b)
        seen |= stretch
        outside = {b for a in stretch for b in near[a]} - stretch
        if len(outside) >= 2 and min(levels[b] for b in outside) > max(levels[a] for a in stretch) + LOW_SPOT:
            over |= {b for b in outside if not any((b, a) in course for a in stretch)}
    return over


def story_orders(map_path, readings=None):
    """The orders the story solve holds (bake.land.readings.exit_orders(), the one reader load_reading_facts() shares):
    the readings' unheld orders of the exit tier (step 2's `fact` pieces when `readings` is True or "store", or a list in tests)
    and the hand's orders (terrain_facts_hand.json, any tier), less the hand's veto, as (lower, upper, amount) by room id.
    [] without the map or with readings off; a fact naming a room not on the map is skipped."""
    from bake.land.readings import exit_orders
    if not map_path or not os.path.exists(map_path) or readings in (None, False, "off"):
        return []
    if readings in (True, "store"):
        return exit_orders(map_path)
    if isinstance(readings, str):
        raise ValueError("story_orders: readings must be 'store', 'off', or a list of facts, not %r" % (readings,))
    return exit_orders(map_path, readings)


# A free room's plane falls at most this toward a portal's door at the side (units over the half cell): under the cave mouths' LIP (bake/
# mouth_land.py tilted(): a plate more than LIP under the door's floor at the side is E15's `tilted`), with a margin for the plate's middle
DOOR_FALL = 0.8
LEVEL_PIN = 1e4          # weight of the row holding a miniature's on-ground room at its level in the second solve


def wall_freed(ineq, uppers):
    """`ineq` without the walked sides' caps of an agreed wall's upper rooms (`uppers`: they walk to their neighbours by WALL_WALK,
    FEAT.71); a way in's cap (WAY_IN_CAP) stays: the agreed wall frees the sides, not the doorway (105535 stood 5.08 over its way into
    119914 when it went too, test_way_in_walk)."""
    return [q for q in ineq if not (q[3] == "walk cap" and (q[0] in uppers or q[1] in uppers))]


def solve(inputs, descs, hold, side_facts, say=print, water_levels=None, orders=None, hill_faces=(), canyon_walls=(), result=None, bounds=(), level_floor=(), constraints=None):
    """The planes of every room (h, gx, gy) by id, on their grids (ADR 0260). `level_floor`: the rooms the hand holds level (land_hand.json).
    `constraints`: the surface's own (constraint_pieces.taken()); None: built here from `inputs`, the same."""
    t0 = time.time()
    from bake.shared.common import Clock
    clock = Clock()                 # setup and solve as durations (FEAT.223 J0): build_constraints, setup, solve, levels, re-solve, verdicts
    rep = {}
    C = constraints if constraints is not None else constraint_pieces.constraints(inputs, sb.ctx.machine_workers(), lambda m: None, "room_planes")
    clock.lap("build_constraints")
    rooms = dict(C.rooms)
    rooms.update({b: C.bridges[b] for b in C.bridges if b in C.plate_by_id})
    rooms.update({b: r for b, r in getattr(C, "beds", {}).items() if b in C.plate_by_id})     # FEAT.349: an AWAY gem's bed (held flat below)
    plates = C.plate_by_id
    ids = sorted((i for i in rooms if i in plates), key=int)
    # pairs sharing a side
    idx = sb.RectIndex({i: rooms[i] for i in ids})
    pairs = {}
    for i in ids:
        r = rooms[i]
        reach = int(math.ceil(max(r["rect"][2], r["rect"][3]))) + 1
        for k in idx.near(r["cx"], r["cy"], reach):
            if k == i or int(k) < int(i) or k not in plates:
                continue
            ss = pf.shared_side(r["rect"], rooms[k]["rect"])
            if ss is not None:
                pairs[(i, k)] = {"letter": ss[0], "mid": ss[1], "len": ss[2]}
    # A pad at the floor of its main way in (a row's `level: "way"`, socket_bed.lay()) follows the rooms and never shapes them: no meet, cap or face
    # with it, so each room round it solves as with no gem there (the bed at 3373's old floor held its north edge and took its middle down 0.53).
    by_way = {b: r for b, r in getattr(C, "beds", {}).items() if r.get("by_way")}
    pairs = {k: v for k, v in pairs.items() if not by_way.keys() & set(k)}
    nb_names = collections.defaultdict(dict)
    for (a, b), pr in pairs.items():
        nb_names[a][b] = (pr["letter"], descs.get(b, (rooms[b]["name"], ""))[0])
        nb_names[b][a] = (pf.OPP[pr["letter"]], descs.get(a, (rooms[a]["name"], ""))[0])
    klass, words = {}, {}
    for i in ids:
        klass[i] = pf.classify(rooms[i], plates[i], descs)[0]
        name, desc = descs.get(i, (rooms[i]["name"], ""))[:2]
        words[i] = pf.read_words(i, name, desc, nb_names.get(i, {}))
    rep["rooms"] = len(ids)
    rep["pairs"] = len(pairs)
    rep["classes"] = dict(collections.Counter(klass.values()))
    course, refused, _ = water_course([i for i in ids if klass[i] == "water"], rooms)
    rep["course_refused"] = refused
    # the base's slope under each room (about three cells), for the tilt prior
    xs = np.array([rooms[i]["cx"] for i in ids])
    ys = np.array([rooms[i]["cy"] for i in ids])

    def base_many(x, y):
        pi, pj = sb.pt_of(x, y)
        pi = np.clip(np.round(pi).astype(np.int64), 0, C.columns - 1)
        pj = np.clip(np.round(pj).astype(np.int64), 0, C.rows - 1)
        return sb.base_points(C, pj, pi)
    gx_b = (base_many(xs + 1.5, ys) - base_many(xs - 1.5, ys)) / 48.0
    gy_b = (base_many(xs, ys + 1.5) - base_many(xs, ys - 1.5)) / 48.0
    slope = {i: (float(gx_b[k]), float(gy_b[k])) for k, i in enumerate(ids)}
    for i in ids:
        if rooms[i].get("land_room") and rooms[i]["scale"] < 1.0:
            slope[i] = (0.0, 0.0)               # FEAT.118: a miniature's land room is a level of its own, not the base's slope under the footprint
    # held and free
    held = {}
    for i in ids:
        # FEAT.118 P2: a built room (a floor plate) of a miniature's land rooms is a node of its group like the open ones, held flat (no tilt), not held at
        # the group's prior: the prior is a median of the ways in, and the plate would stay where it was laid while its group's land is solved elsewhere
        # FEAT.287: a plate that carries a gem's bed (a socket's own, or an AWAY gem's own bed plate, FEAT.349: the Dunlending camp south of
        # 12998) is held flat at the bed's level: a free plane re-solved there moved the camp's bed 0.51 off it (preview 2026-11-16)
        bed = plates[i].get("socket") is not None
        if (klass[i] in ("built", "water", "bridge") and not (klass[i] == "built" and rooms[i].get("land_room"))) or i in hold or bed:
            p = plates[i]
            flat = klass[i] in ("water", "built") or bed
            f = (water_levels or {}).get(i, rooms[i]["f"]) if klass[i] == "water" else rooms[i]["f"]
            if bed:
                f = p["f"]              # FEAT.287: a socket's bed (bake/sockets/socket_bed.py) pinned flat at its level; an atop room stands over it on the gem
            held[i] = (f, 0.0 if flat else p["tilt"][0], 0.0 if flat else p["tilt"][1])
    free = [i for i in ids if i not in held]
    col = {i: 3 * k for k, i in enumerate(free)}
    n = 3 * len(free)
    # the portals' doors (bake/edges/door_sites.py): the outward normal of each side a free room has a portal's door on
    door_normals = collections.defaultdict(set)
    for (i, letter) in (getattr(C, "portal_sides", None) or {}):
        if i in col:
            door_normals[i].add(sb.SIDE_VEC[letter])
    for bed in by_way.values():         # (its way in keeps the door's rule, though the gem and not a portal draws that door now)
        for direction, targets, _flags in bed["exits"]:
            for t_ in targets:
                if t_ in col:
                    door_normals[t_].add(sb.SIDE_VEC[pf.OPP[direction[0]]])
    rep["free"], rep["held"] = len(free), len(held)

    def plane_row(i, x, y):
        r = rooms[i]
        dx, dy = (x - r["cx"]) * 16.0, (y - r["cy"]) * 16.0
        if i in held:
            f, gx, gy = held[i]
            return {}, f + gx * dx + gy * dy
        c = col[i]
        return {c: 1.0, c + 1: dx, c + 2: dy}, 0.0

    def diff(a, xa, ya, b, xb, yb):
        """coefficients and constant of p_a(xa, ya) - p_b(xb, yb)."""
        ca, ka = plane_row(a, xa, ya)
        cb, kb = plane_row(b, xb, yb)
        coef = dict(ca)
        for k, v in cb.items():
            coef[k] = coef.get(k, 0.0) - v
        return coef, ka - kb

    base = Rows()
    for i in free:
        c = col[i]
        if not rooms[i].get("land_room"):      # a land room's prior waits for its group's ways in (below)
            base.add({c: 1.0}, rooms[i]["f"], pf.W_PRIOR)
        base.add({c + 1: 8.0}, 8.0 * slope[i][0], pf.W_TILT)
        base.add({c + 2: 8.0}, 8.0 * slope[i][1], pf.W_TILT)

    def exits_between(a, b):
        out = []
        for d, ts, fl in rooms[a]["exits"]:
            if b in ts:
                out.append((d, fl))
        for d, ts, fl in rooms[b]["exits"]:
            if a in ts:
                out.append((d, fl))
        return out
    for (a, b), pr in pairs.items():
        ex = exits_between(a, b)
        walked = [e for e in ex if e[0] in ("north", "east", "south", "west") and exit_rule.is_exit(e[1])]
        pr["walked"] = bool(walked)
        pr["climb"] = any("CLIMB" in e[1] for e in ex)
        pr["plain_walk"] = any("CLIMB" not in e[1] for e in walked)   # a walk that is no climb (a set_in's face takes a climbed side)
        if walked and (a in col or b in col):
            coef, k = diff(a, *pr["mid"], b, *pr["mid"])
            wm = pf.W_BRIDGE if (rooms[a].get("kind") == "bridge" or rooms[b].get("kind") == "bridge") else (
                pf.W_MEET_CLIMB if pr["climb"] else pf.W_MEET)
            base.add(coef, -k, wm)
    # FIX.798 step 4: a walked way between a room of the world and a miniature's land room it enters meets as a walked side does, though
    # the two share no side here (the miniature's rooms are drawn small off the front room's edge): without it the land rooms kept the
    # floor they were seated at before the planes (surface_io.land_rooms_of(): their front room's then) while the front room solved
    # elsewhere (space:dense-forest 17534-17538 stood 41.3 over 757's 30.95, its way in east a 10-unit wall). The front room's doorway (the
    # middle of its side the way leaves by) meets the land room's middle.
    rep["way_in_meets"] = 0
    met, way_ins = set(), []
    for a in ids:
        for d, ts, fl in rooms[a]["exits"]:
            if d not in WAY_IN_SIDES or not exit_rule.is_exit(fl):
                continue
            for t_ in ts:
                if (t_ not in plates or t_ == a or (a, t_) in pairs or (t_, a) in pairs or bool(rooms[a].get("land_room")) == bool(rooms[t_].get("land_room"))
                        or (a not in col and t_ not in col) or tuple(sorted((a, t_))) in met):
                    continue
                met.add(tuple(sorted((a, t_))))
                coef, k = diff(a, *way_in_door(rooms[a]["rect"], d), t_, rooms[t_]["cx"], rooms[t_]["cy"])
                base.add(coef, -k, pf.W_MEET_CLIMB if "CLIMB" in fl else pf.W_MEET)
                rep["way_in_meets"] += 1
                if "CLIMB" not in fl:           # a climb is no walk: met, not capped (as a walked side's climb)
                    way_ins.append((a, t_))
    rep["way_ins"] = sorted(way_ins)
    # a land room's prior is its seat (surface_io.land_rooms_of(): its way in's floor THEN, the story's): a group a compass way in ties above
    # stands where that way in solves, and the seat is only the prior of a group no such way places (one up or down, or none). With the seat
    # as a prior too, space:dense-forest hung at the walk cap 4.6 over 757 (pulled to 31.0 by the Nan Duin's shore), 10 below its seat 41.3
    entered = {rooms[r]["space"] for pair in way_ins for r in pair if rooms[r].get("land_room")}
    for i in free:
        if rooms[i].get("land_room") and rooms[i].get("space") not in entered:
            base.add({col[i]: 1.0}, rooms[i]["f"], pf.W_PRIOR)
    ineq = []                                   # (hi, lo, step, why, most weight)
    for a, t_ in way_ins:                       # ... and is walkable: within WALK_CAP each way, as a walked side's cap (its own name: an
        ineq.append((a, t_, -WALK_CAP, WAY_IN_CAP, 1e6))     # agreed wall's upper room loses its sides' walk caps, never its doorway's)
        ineq.append((t_, a, -WALK_CAP, WAY_IN_CAP, 1e6))
    # a walked step no steeper than WALK_CAP, or than the story solve's floors step there where they step more (both ways: a negative
    # step is a cap); not across a bridge's deck (its banks meet it) nor a climb. The plane solve's meets (W_MEET) split the story's
    # 4-4.5 a room of a mountain road between flat road planes and piled them up beside the held rooms: 15263-15264 6.2 (story 4.4)
    caps = shores = 0
    for (a, b), pr in pairs.items():
        if not pr["walked"] or pr["climb"] or (a not in col and b not in col) or "bridge" in (klass[a], klass[b]):
            continue
        most = max(WALK_CAP, abs(rooms[a]["f"] - rooms[b]["f"]))
        wet_dry = [(w_, l_) for w_, l_ in ((a, b), (b, a)) if klass[w_] == "water" and klass[l_] not in ("water", "built") and l_ in col]
        if wet_dry:
            # a walked shore (FIX.294): the land comes down to the water, the story's step there or not
            w_, l_ = wet_dry[0]
            ineq.append((w_, l_, -shore_cap(rooms[l_]["cls"]), "walked shore", SHORE_WEIGHT_MOST))
            ineq.append((l_, w_, -most, "walk cap", 1e6))
            shores += 1
        else:
            ineq.append((a, b, -most, "walk cap", 1e6))
            ineq.append((b, a, -most, "walk cap", 1e6))
        caps += 1
    rep["walk_caps"] = caps
    rep["walked_shores"] = shores
    banks = 0
    sea_banks = 0
    sea_water = {str(k) for k in getattr(C, "sea_water", ())}
    # (a closed side of a room of water gets no inequality here: its bank is water_bake.closed_side_banks()'s, in the water room's cell and the edge of the
    # room across, never that room's whole plate: S6's hard CLOSED_BANK lifted 836 plates into flat tables cut on the cell lines, S7b at 297)
    for (a, b), pr in pairs.items():
        for w_, l_ in ((a, b), (b, a)):
            if klass[w_] != "water" or klass[l_] in ("water", "built", "bridge") or l_ not in col or w_ in col:
                continue
            under = held[w_][0] - rooms[l_]["f"]
            if w_ in sea_water:
                # the sea's level is fixed (S4, the user 2026-10-31: where the sea meets land solved below it, the land rises; only a river
                # steps down, below): the bank stands over it however far the story's floor lay under, hard
                ineq.append((l_, w_, BANK_OVER, "bank over the sea", 1e6))
                sea_banks += 1
            elif under <= BANK_RAISE_MOST and rooms[l_].get("space") not in entered:
                ineq.append((l_, w_, BANK_OVER, "bank over water", BANK_WEIGHT_MOST))
                banks += 1
    banked = []
    for w_, lands in (inputs.get("banks") or {}).items():
        if klass.get(w_) != "water" or w_ in col:
            continue
        level = held[w_][0]
        for l_ in lands:
            if l_ in col and klass[l_] not in ("water", "bridge") and rooms[l_].get("space") not in entered:
                banked.append((l_, w_, min(rooms[l_]["f"], level) - level, "bank kept", BANK_WEIGHT_KEPT))
    rep["banks_uphill"] = []
    rep["banks_over_water"] = banks
    rep["banks_over_the_sea"] = sea_banks
    # the orders the story solve held (story_orders(): the readings' and the hand's, "the road rises from ... to ...", the crest's), where
    # its floors hold them: the plane solve keeps them, to the story's own gap at most (redhorn_pass_smoke: 15248 over 116223, the crest
    # 15266 under 15270 after the meets flattened the road)
    held_orders = 0
    for (lower, upper, amount) in orders or []:
        if lower not in plates or upper not in plates or (lower not in col and upper not in col):
            continue
        gap = rooms[upper]["f"] - rooms[lower]["f"]
        if gap < 0.0:
            continue
        ineq.append((upper, lower, min(max(amount, 0.0), gap), "fact order", 1e6))
        held_orders += 1
    rep["orders_held"] = held_orders
    updown = []
    steps = {}                                  # (hi, lo) of two rooms that touch: the up/down step's record (UPDOWN_PAIRS)
    for i in ids:
        for d, ts, fl in rooms[i]["exits"]:
            if d not in ("up", "down"):
                continue
            for t_ in ts:
                if t_ not in plates or t_ == i:
                    continue
                lo, hi = (i, t_) if d == "up" else (t_, i)
                pr_ = pairs.get((hi, lo)) or pairs.get((lo, hi)) or {}
                # two rooms that touch, the side between them not walked by a compass exit: the neighbour step (a cut face); a
                # side walked as well keeps the old step (a steep walk, no face)
                near = sb.rects_meet(rooms[lo]["rect"], rooms[hi]["rect"]) and not pr_.get("walked")
                # ... and only where the step can be cut: a pair with water, a bridge or built ground keeps the old step (a rocky
                # shore 5 over the sea with no face was a hump: 110593, side_kinds_smoke's sea cliff at 110681)
                cuttable = near and klass[hi] in ("natural", "cultivated") and klass[lo] in ("natural", "cultivated")
                st = pf.step_of(descs.get(lo, ("", ""))[1], descs.get(hi, ("", ""))[1], neighbour=cuttable)
                if rooms[hi].get("land_room") and rooms[lo].get("land_room") and rooms[hi]["space"] == rooms[lo]["space"]:
                    # FEAT.118: a way up between two rooms of one miniature climbs the levels' lift (a storey at its scale), not a whole storey's step
                    st = min(st, max(rooms[hi]["lift"] - rooms[lo]["lift"] - 0.06, 0.0))
                if near and (hi, lo) not in steps and (lo, hi) not in steps:
                    steps[(hi, lo)] = {"hi": hi, "lo": lo, "step": st, "flags": sorted(set(fl))}
                updown.append((hi, lo, st))
                if i not in col and t_ not in col:
                    continue
                ineq.append((hi, lo, st, "updown", 1e6))
                if cuttable and W_STEP_STAY > 0 and lo in col:
                    base.add({col[lo]: 1.0}, rooms[lo]["f"], W_STEP_STAY)
    eqs = []
    relations = collections.Counter()
    for i in ids:
        for rr in words[i][1]:
            if rr["kind"] == "rise":
                for d, ts, fl in rooms[i]["exits"]:
                    if d == "down":
                        eqs.extend((i, t_, rr["value"]) for t_ in ts if t_ in plates)
                        relations["rise"] += 1
            elif rr["kind"] in ("drop_across", "higher_across"):
                for (a, b), pr in pairs.items():
                    if i not in (a, b):
                        continue
                    other = b if a == i else a
                    letter = pr["letter"] if a == i else pf.OPP[pr["letter"]]
                    if letter not in rr["sides"]:
                        continue
                    if rr["kind"] == "drop_across":
                        eqs.append((i, other, rr["value"]))
                    else:
                        ineq.append((other, i, rr["value"], "blocks the way", 1e6))
                    relations[rr["kind"]] += 1
    # a number in the words between the two ("rises ten feet") wins over the step table: the step is at most what they say
    said = {}
    for (top, low, v) in eqs:
        said[(top, low)] = min(said.get((top, low), v), v)
    for n_, (hi, lo, st, why, most) in enumerate(ineq):
        if why == "updown" and (hi, lo) in said:
            ineq[n_] = (hi, lo, min(st, max(said[(hi, lo)], 0.0)), why, most)
            if (hi, lo) in steps:
                steps[(hi, lo)]["step"] = min(steps[(hi, lo)]["step"], max(said[(hi, lo)], 0.0))
                steps[(hi, lo)]["said"] = said[(hi, lo)]
    for (top, low, v) in eqs:
        coef, k = diff(top, rooms[top]["cx"], rooms[top]["cy"], low, rooms[low]["cx"], rooms[low]["cy"])
        base.add(coef, v - k, pf.W_EQ)
    # FEAT.118: the rooms of a miniature whose rooms are land rooms of the bake stand at their levels, each to the lowest one by its lift
    # (the client's: h_i - h_j = lift_i - lift_j, world units): the group is placed by its ways in (up/down, walked) and the land
    land_groups = collections.defaultdict(list)
    for i in ids:
        if rooms[i].get("land_room") and i in col:
            land_groups[rooms[i]["space"]].append(i)
    for members in land_groups.values():
        anchor = min(members, key=lambda m: (rooms[m]["lift"], int(m)))
        for m in members:
            if m != anchor:
                coef, k = diff(m, rooms[m]["cx"], rooms[m]["cy"], anchor, rooms[anchor]["cx"], rooms[anchor]["cy"])
                base.add(coef, rooms[m]["lift"] - rooms[anchor]["lift"] - k, pf.W_EQ)
    rep["land_rooms"] = sum(len(m) for m in land_groups.values())
    # the side facts across shared sides

    def wall_agrees(i, letter, other, f_, hi, lo):
        """Why the room across agrees with i's strong wall on `letter` (None: it does not, or the fact is no strong wall)."""
        if WALL_AGREE == "off" or not (f_.get("kind") in word_cliffs.KINDS and float(f_.get("height", 0)) >= WALL_LEAST
                                       and str(f_.get("source", "")).split("/")[0] in ("hand", "reading")):
            return None
        if exits_between(i, other):
            return None
        o_ = side_facts.get(other, {}).get(pf.OPP[letter])
        if o_ is not None and o_["way"] == f_["way"]:
            return None                         # its words put the wall the other way
        nh = name_height(rooms[hi]["name"]) - name_height(rooms[lo]["name"])
        if nh < 0:
            return None                         # the names put them the other way (Hills along the Greenway over a Valley among the Hills)
        if WALL_AGREE in ("facts", "both") and o_ is not None:
            return "words: " + o_.get("quote", "")[:60]
        if WALL_AGREE in ("names", "both") and nh > 0:
            return "names: %s over %s" % (rooms[hi]["name"], rooms[lo]["name"])
        return None

    def skipped_walk(pr, f_):
        """A side fact on a walked side holds only where it says so (`walked`); a hand set_in also on a climbed side (FIX.618 (a): MAPEDIT.951's
        dale rims climb down into it, and the story orders them, bake/land/story.py set_in_across())."""
        if str(f_.get("basis", "")).startswith("set_in"):
            return pr["plain_walk"]
        return pr["walked"] and not f_.get("walked")
    sf = collections.Counter()
    agreed = []
    for (a, b), pr in pairs.items():
        wants = {}
        for i, other, letter in ((a, b, pr["letter"]), (b, a, pf.OPP[pr["letter"]])):
            f_ = side_facts.get(i, {}).get(letter)
            if f_ and f_["source"] not in ("rises", "terrain") and not skipped_walk(pr, f_):
                wants[i] = (other, i) if f_["way"] == "up" else (i, other)
        if len(set(wants.values())) > 1:
            sf["contradicted"] += 1
            continue
        for i, other, letter in ((a, b, pr["letter"]), (b, a, pf.OPP[pr["letter"]])):
            f_ = side_facts.get(i, {}).get(letter)
            if not f_ or (i not in col and other not in col) or skipped_walk(pr, f_):
                continue
            if f_["source"] in ("rises", "terrain"):
                sf["a rise alone (no order)"] += 1
                continue
            hi, lo = (other, i) if f_["way"] == "up" else (i, other)
            gap0 = rooms[hi]["f"] - rooms[lo]["f"]
            if str(f_.get("basis", "")).startswith("set_in"):
                # the hand's set_in (heights_hand.json, side_facts.set_in_facts()): the room across stands over (under) the set-in room by
                # the whole height, hard, the set-in room held or not (a miniature's room is held at its terrace); only a held room across
                # cannot move
                if float(pr.get("len", 1.0)) < SET_IN_LEAST:
                    sf["set_in: a corner touch, not a side (skipped)"] += 1
                elif other in col:
                    # room to room (their middles), as every order: held at the side instead the room across tilts up to it and keeps
                    # its floor (16351 stayed 5 over the Threshold); the word cliffs then lay the face and the land to its floor
                    ineq.append((hi, lo, float(f_["height"]), "set_in", pf.FACT_INEQ_MOST))
                    sf["set_in orders"] += 1
                else:
                    sf["set_in against a held room across"] += 1
                continue
            if gap0 < -FACE_DROP and not (WALL_AGAINST and wall_agrees(i, letter, other, f_, hi, lo)):
                sf["against the story solve"] += 1
                continue
            if hi not in col or lo not in col:
                # only the room the words speak from could move, under (over) its walks: no order (113116 sank 3.8)
                sf["against a held room"] += 1
                continue
            v = min(f_["height"], pf.FACT_ORDER_MOST)
            why = wall_agrees(i, letter, other, f_, hi, lo)
            if why:
                # a strong wall the room across agrees with: the order hard to WALL_SHARE of the height, the amount soft to all of it
                v = min(f_["height"], WALL_MOST)
                ineq.append((hi, lo, WALL_SHARE * v, "agreed wall", pf.FACT_INEQ_MOST))
                agreed.append({"room": i, "side": letter, "across": other, "hi": hi, "lo": lo, "height": v, "by": why})
                if lo in col and W_WALL_STAY > 0:
                    base.add({col[lo]: 1.0}, rooms[lo]["f"], W_WALL_STAY)
                sf["agreed walls"] += 1
            elif gap0 >= 0.0:
                # the story solve agrees on the way: the order hard to a face's drop; else only the soft amount (14995 sank 4.2)
                ineq.append((hi, lo, min(v, FACE_DROP + 0.1), "side fact", pf.FACT_INEQ_MOST))
            coef, k = diff(hi, rooms[hi]["cx"], rooms[hi]["cy"], lo, rooms[lo]["cx"], rooms[lo]["cy"])
            base.add(coef, v - k, pf.W_FACT_AMOUNT)
            base.add({col[i]: 1.0}, rooms[i]["f"], W_FACT_STAY)
            sf["orders"] += 1
    rep["relations"] = dict(relations)
    rep["updown_neighbours"] = {"pairs": len(steps), "steps": dict(collections.Counter(r["step"] for r in steps.values())),
                                "said": sum(1 for r in steps.values() if "said" in r)}
    # an agreed wall's upper room walks to its neighbours by WALL_WALK, not WALK_CAP (FEAT.71: its neighbours follow it up)
    ineq[:] = wall_freed(ineq, {a_["hi"] for a_ in agreed})
    rep["walk_caps"] = sum(1 for q in ineq if q[3] == "walk cap") // 2
    if WALL_WALK > 0:
        uppers = {a_["hi"] for a_ in agreed}
        for (a, b), pr in pairs.items():
            if pr["walked"] and (a in col or b in col):
                for u, n_ in ((a, b), (b, a)):
                    if u in uppers and n_ not in uppers:
                        ineq.append((n_, u, -WALL_WALK, "agreed wall's walk", pf.FACT_INEQ_MOST))
    rep["side_facts"] = dict(sf)
    rep["agreed_walls"] = agreed
    # FEAT.226: a hill's closed side to different land (bake/land/landform_field.py face_pairs()) is an abrupt face AT THE SIDE: the member's
    # plane stands FACE_LEAST over the plane across where they meet, so no tilt of either softens it into a rise (489 Limestone Hills stood
    # 4 over 488 middle to middle and met it in a slope); never across a walk (an exit is walkable)
    # FEAT.227: a canyon's walled side (landform_field.canyon_pairs(): rim, member, depth) is NOT held at the side: the rim is the land as
    # it stands, the wall is cut down from it (bake/planes/canyon_planes.py); a row at the side tilted the rim's plane toward the slot (120663
    # Secluded Hills fell 2.6 to its south door, its north side lifted over 120407). The wall the solve sank stands middle to middle below.
    side_ineq = []                              # (hi, lo, step, x, y, what): the side's middle
    for hi, lo, st, what in [(hi, lo, lf.FACE_LEAST, "hill face") for hi, lo in hill_faces]:
        pr = pairs.get((hi, lo)) or pairs.get((lo, hi))
        if pr is not None and not pr["walked"] and (hi in col or lo in col):
            side_ineq.append((hi, lo, st, pr["mid"][0], pr["mid"][1], what))
    canyon_sides = [(j, i, d) for j, i, d in canyon_walls if (pairs.get((j, i)) or pairs.get((i, j))) is not None
                    and not (pairs.get((j, i)) or pairs.get((i, j)))["walked"] and (j in col or i in col)]
    # ... and middle to middle: a face standing in the story's floors stays standing (landform_field.face_rows(), canyon_rows(); the planes
    # raised 502 0.9 and left 489 3.6 over it), never against an exit: a walk cap's weight grows to 1e6, this order's to FACT_INEQ_MOST
    floors_now = {i: rooms[i]["f"] for i in rooms if "f" in rooms[i]}
    for hi, lo, st, _w in lf.face_rows([q[:2] for q in side_ineq if q[5] == "hill face"], floors_now):
        ineq.append((hi, lo, st, "hill face middle", pf.FACT_INEQ_MOST))
    for hi, lo, st, _w in lf.canyon_rows(canyon_sides, floors_now):
        ineq.append((hi, lo, st, "canyon wall middle", pf.FACT_INEQ_MOST))
    rep["hill_faces"] = sum(1 for q in side_ineq if q[5] == "hill face")
    rep["canyon_walls"] = len(canyon_sides)
    clock.lap("setup")
    say("room planes: %d rooms (%d free, %d held), %d pairs, %d inequalities, side facts %s (%.0fs to set up)"
        % (len(ids), len(free), len(held), len(pairs), len(ineq), dict(sf), clock.parts["build_constraints"] + clock.parts["setup"]))
    base_parts = base.arrays()
    x = np.zeros(n)
    for i in free:
        x[col[i]] = rooms[i]["f"]
    extra = {}

    def value(sol, i):
        coef, k = plane_row(i, rooms[i]["cx"], rooms[i]["cy"])
        return k + sum(sol[c] * v for c, v in coef.items())

    def extra_parts():
        if not extra:
            return []
        e = Rows()
        for coef, rhs, w in extra.values():
            e.add(coef, rhs, w)
        return [e.arrays()]
    iters = []
    rounds = 0
    settled, last_rows = {}, {}

    def solve_rows(x):
        """The least squares of every row there is now, going on from the last one's answer `x`: pcg() solves the parts that still move or hold a
        row the last one had not."""
        changed = {c // 3 for key, row in extra.items() if last_rows.get(key) != row for c in row[0]}
        last_rows.update(extra)
        x, it, res = pcg([base_parts] + extra_parts(), n, x, settled=settled, changed=changed)
        iters.append((it, res))
        return x

    def tighten(key, coef, rhs, first, most):
        """The row of an order that is not met: its weight `first`, then four times as much in each round that finds it unmet again, `most` at most."""
        old = extra.get(key)
        extra[key] = (coef, rhs, first if old is None else min(old[2] * 4.0, most))

    seat = {i: k for k, i in enumerate([*free, *held])}
    held_at = np.array([held[i][0] for i in held], np.float64)

    def order_arrays():
        over, under = (np.array([seat[q[k]] for q in ineq], np.int64) for k in (0, 1))
        return over, under, np.array([q[2] for q in ineq], np.float64)
    over, under, least = order_arrays()

    def gaps(x):
        """How far the upper room of each order of `ineq` stands over the lower one, middle to middle: value() of the one less the other's."""
        stands = np.concatenate([x[0::3], held_at])
        return stands[over] - stands[under]

    face_rows = [diff(hi, mx, my, lo, mx, my) for (hi, lo, _st, mx, my, _what) in side_ineq]
    face_at = np.array([(list(coef) + [0] * 6)[:6] for coef, _k in face_rows], np.int64).reshape(-1, 6)
    face_by = np.array([(list(coef.values()) + [0.0] * 6)[:6] for coef, _k in face_rows], np.float64).reshape(-1, 6)
    face_k = np.array([k for _coef, k in face_rows], np.float64)
    face_least = np.array([q[2] for q in side_ineq], np.float64)

    def face_gaps(x):
        """The same for each order of `side_ineq`, at the side's middle, its terms added one after another as diff() lists them."""
        return face_k + np.cumsum(x[face_at] * face_by, axis=1)[:, -1]
    doors = [(col[i], i, sorted(normals)) for i, normals in sorted(door_normals.items())]

    def steepest(i):
        """The most a free room's plane tilts: a ledge not at all, a miniature's room at its scale (FEAT.118), its built floor not at all, nor a
        floor the hand holds level."""
        if i in level_floor:
            return 0.0
        most = 0.0 if words[i][2] == "ledge" else (pf.TILT_CULTIVATED if klass[i] == "cultivated" else pf.TILT_BOUND[rooms[i]["cls"]])
        if rooms[i].get("land_room"):
            return 0.0 if klass[i] == "built" else most * rooms[i]["scale"]
        return most
    tilts = [steepest(i) for i in free]
    tilt_near = np.array(tilts, np.float64) + 2e-3 - 1e-9

    def refine(x):
        """The rounds: solve, add the unmet inequalities, door levels and tilt caps as rows, solve again (warm from x). A door level: a plane
        never rises toward the side of a portal's door, whose threshold stands at the room's floor (bake/edges/door_sites.py hold()), and falls
        toward it by DOOR_FALL at most, or the cave mouth's terrace is a fill over the plate's edge (E15's `tilted`)."""
        rounds = 0
        x = solve_rows(x)
        for rounds in range(1, 26):
            added = False
            for q in np.flatnonzero(gaps(x) < least - 1e-3).tolist():
                hi, lo, st, why, most = ineq[q]
                coef, k = diff(hi, rooms[hi]["cx"], rooms[hi]["cy"], lo, rooms[lo]["cx"], rooms[lo]["cy"])
                tighten((why if why in KEPT_ORDERS else "ineq", hi, lo), coef, st + 0.05 - k, 40.0, most)
                added = True
            for q in np.flatnonzero(face_gaps(x) < face_least - 1e-3).tolist():
                hi, lo, st = side_ineq[q][:3]
                coef, k = face_rows[q]
                tighten(("face", hi, lo), coef, st + 0.05 - k, 40.0, pf.FACT_INEQ_MOST)
                added = True
            for c, i, normals in doors:
                for nx, ny in normals:
                    toward = x[c + 1] * nx + x[c + 2] * ny
                    if toward > 2e-3:
                        tighten(("door", i, nx, ny), {c + 1: 8.0 * nx, c + 2: 8.0 * ny}, 0.0, 50.0, 1e6)
                        added = True
                    elif 8.0 * toward < -DOOR_FALL - 2e-3:
                        tighten(("door fall", i, nx, ny), {c + 1: 8.0 * nx, c + 2: 8.0 * ny}, -DOOR_FALL + 0.05, 50.0, 1e6)
                        added = True
            for r in np.flatnonzero(np.hypot(x[1::3], x[2::3]) > tilt_near).tolist():
                gx, gy = 3 * r + 1, 3 * r + 2
                tilt = math.hypot(x[gx], x[gy])
                if tilt > tilts[r] + 2e-3:
                    for c in (gx, gy):
                        tighten(("tilt", c), {c: 8.0}, 8.0 * (x[c] * (tilts[r] / tilt)), 50.0, 1e6)
                    added = True
            if not added:
                break
            x = solve_rows(x)
        return x, rounds
    if n:
        x, rounds = refine(x)
    def finish(x):
        """The planes of the solve, the rivers stepped under the land beside them."""
        planes = {}
        for i in ids:
            planes[i] = held[i] if i in held else (float(x[col[i]]), float(x[col[i] + 1]), float(x[col[i] + 2]))
        # the rivers stepped under the land the solve left beside them (FIX.295, step_rivers())
        water_ids = [i for i in ids if klass[i] == "water"]
        beside = collections.defaultdict(list)
        joined = []
        for (a, b), pr in pairs.items():
            for w_, l_ in ((a, b), (b, a)):
                if klass[w_] == "water" and klass[l_] not in ("water", "bridge", "built"):
                    beside[w_].append(planes[l_][0])
            if klass[a] == "water" and klass[b] == "water":
                joined.append((a, b))
        flows = {(i, str(t)) for i in water_ids for d, ts, fl in rooms[i]["exits"] if "FLOW" in fl for t in ts}
        stepped = step_rivers({i: planes[i][0] for i in water_ids}, beside, joined, keep=set(hold), flows=flows)
        levels = {i: stepped.get(i, planes[i][0]) for i in water_ids}
        holds = [(q[0], q[1], q[2]) for q in ineq if q[3] not in ("walk kept", "order kept")] + [(q[0], q[1], q[2]) for q in side_ineq] + eqs
        holds += [(upper, lower, need) for lower, upper, need in orders or ()]
        now = dict({i: planes[i][0] for i in ids}, **levels)
        holds += [(hi, lo, min(now[hi] - now[lo], st, max(said.get((hi, lo), st), 0.0))) for hi, lo, st in updown if hi in now and lo in now]
        for kind, upper, lower, need in bounds:
            holds += [(upper, lower, -need), (lower, upper, -need)] if kind == "kept_step" else [(upper, lower, need)]
        for (a, b), pr in pairs.items():
            if pr["walked"] and not pr["climb"] and "bridge" not in (klass[a], klass[b]):
                holds += [(a, b, -BANK_STEP), (b, a, -BANK_STEP)]
        cut, climbing = cut_course(levels, beside, course, keep=set(hold), floors={i: planes[i][0] for i in ids}, holds=holds)
        stepped.update(cut)
        rep["course_left"] = climbing
        for i, v in stepped.items():
            planes[i] = (v, 0.0, 0.0)
        return planes, stepped
    if n and banked:
        solved = dict(zip(seat, np.concatenate([x[0::3], held_at]).tolist(), strict=False))
        final = {i: plane[0] for i, plane in finish(x)[0].items()}

        def keep(upper, lower, need, why):
            if upper not in seat or lower not in seat or (upper not in col and lower not in col):
                return
            gap = final[upper] - final[lower]
            if gap >= need - 0.05:
                ineq.append((upper, lower, min(need, gap) + solved[upper] - final[upper] - solved[lower] + final[lower], why, 1e6))
        for (a, b), pr in pairs.items():
            if pr["walked"] and not pr["climb"] and "bridge" not in (klass[a], klass[b]) and abs(final[a] - final[b]) <= BANK_STEP:
                keep(a, b, -BANK_STEP, "walk kept")
                keep(b, a, -BANK_STEP, "walk kept")
        for kind, upper, lower, need in bounds:
            if kind == "kept_step":
                if upper in final and lower in final and abs(final[upper] - final[lower]) <= need + 0.05:
                    keep(upper, lower, -need, "order kept")
                    keep(lower, upper, -need, "order kept")
            else:
                keep(upper, lower, need, "order kept")
        for lower, upper, need in orders or ():
            if upper in final and lower in final:
                keep(upper, lower, need, "order kept")
        uphill = water_over_low_spots({i: v for i, v in final.items() if klass[i] == "water"}, rooms, course)
        rep["banks_uphill"] = sorted((l_, w_) for l_, w_, *_ in banked if w_ in uphill)
        banked = [q for q in banked if q[1] not in uphill]
        ineq.extend(banked)
        over, under, least = order_arrays()
        x, more = refine(x)
        rounds += more
    after = dict(zip(seat, np.concatenate([x[0::3], held_at]).tolist(), strict=False))
    rep["bank_yields"] = sorted((l_, w_, round(after[l_], 2), round(after[w_] + by, 2)) for l_, w_, by, _why, _most in banked
                                if after[l_] < after[w_] + by - 0.05)
    for (hi, lo), rec in steps.items():
        rec.update(letter=(pairs.get((hi, lo)) or pairs.get((lo, hi)) or {}).get("letter"), klass=(klass[hi], klass[lo]),
                   walked=bool((pairs.get((hi, lo)) or pairs.get((lo, hi)) or {}).get("walked")))
        if rec["letter"] is not None and (hi, lo) not in pairs:
            rec["letter"] = pf.OPP[rec["letter"]]           # the letter is the upper room's side toward the lower

    planes, stepped = finish(x)
    rep["rivers_stepped"] = len(stepped)
    rep["rivers_stepped_most"] = round(max((held[i][0] - v for i, v in stepped.items()), default=0.0), 2)
    # FIX.366: every room of a miniature at its space's level, built and held alike (bake/inputs/miniature_levels.py), after the planes of the rooms
    # round it, its front room's first; a land room and a room of water on its ground (fine.water_of_the_land()) keep their own floors
    from bake.inputs import miniature_levels
    clock.lap("solve")
    floors, space_levels, stands = miniature_levels.miniature_levels(inputs.get("levels"), planes,
                                                                     set(inputs.get("land_rooms") or ()) | set(inputs.get("water_of_the_land") or ()),
                                                                     {i: p["step"] for i, p in plates.items() if p.get("step")},     # (ADR 0180: a stepped terrace)
                                                                     rects={i: rooms[i]["rect"] for i in ids})          # (FIX.764: one land under one rectangle)
    clock.lap("miniature_levels")
    # the land outside slopes down to a space levelled away from it like any other join: a second solve, warm from the first, with every free
    # room of a space on its ground held at its level (flat, a heavy row each), so the free rooms beside re-solve around it. Held (built,
    # water) rooms keep the plane the first solve gave; a room lifted off its ground floats and is not pinned (bake/inputs/miniature_levels.py)
    pins = [i for i in floors if i in col and abs(floors[i] - planes[i][0]) > 1e-3]
    rep["level_pins"] = len(pins)
    if pins:
        for i in pins:
            c = col[i]
            for k, v in ((c, floors[i]), (c + 1, 0.0), (c + 2, 0.0)):
                extra[("level", k)] = ({k: 1.0}, v, LEVEL_PIN)
        x, more = refine(x)
        rounds += more
        planes, stepped = finish(x)
    clock.lap("re-solve (level pins)")
    unmet = collections.Counter()
    worst = []
    for q in np.flatnonzero(gaps(x) < least - 0.06).tolist():
        hi, lo, st, why, _most = ineq[q]
        unmet[why] += 1
        worst.append((round(st - (value(x, hi) - value(x, lo)), 2), hi, lo, why))
    for q in np.flatnonzero(face_gaps(x) < face_least - 0.06).tolist():
        hi, lo, st, _mx, _my, what = side_ineq[q]
        coef, k = face_rows[q]
        unmet[what] += 1
        worst.append((round(st - (k + sum(x[c] * v for c, v in coef.items())), 2), hi, lo, what))
    for i, f in floors.items():
        planes[i] = (f, 0.0, 0.0)
    levels = {room: (space_levels[e["space"]], floors.get(room), stands.get(room)) for room, e in ((inputs.get("levels") or {}).get("rooms") or {}).items()
                   if e["space"] in space_levels}
    rep["miniature_levels"] = {"spaces": len(space_levels), "rooms": len(floors)}
    moved = np.array([planes[i][0] - rooms[i]["f"] for i in free]) if free else np.zeros(0)
    rep.update(rounds=rounds, cg=iters[-1] if iters else None, cg_iterations=sum(i for i, _ in iters), unmet=dict(unmet),
               worst_unmet=sorted(worst, reverse=True),
               moved={"p50": round(float(np.percentile(np.abs(moved), 50)), 2) if len(moved) else 0,
                      "p99": round(float(np.percentile(np.abs(moved), 99)), 2) if len(moved) else 0,
                      "max": round(float(np.abs(moved).max()), 2) if len(moved) else 0})
    say("room planes: %d rounds, %d CG iterations (last residual %.1e), unmet %s, moved from the story's floors p50 %.2f p99 %.2f "
        "max %.2f, in %.0fs" % (rounds, rep["cg_iterations"], iters[-1][1] if iters else 0.0, dict(unmet), rep["moved"]["p50"],
                                 rep["moved"]["p99"], rep["moved"]["max"], time.time() - t0))
    clock.lap("verdicts")
    say(clock.line("room_planes.solve (setup = build_constraints + setup)"))
    # the planes leave the solve on their grids (ADR 0260, bake/shared/solver.py on_grid()): h on 1/GRID, the slopes on 1/SLOPE_GRID; a river's
    # stepped floor (float16, step_rivers()) and a miniature's level are already the numbers the game reads and keep their own
    keep_own = set(stepped) | set(floors)
    for i, (h, gx, gy) in list(planes.items()):
        if i not in keep_own:
            planes[i] = (solver.grid_value(h), solver.grid_value(gx, solver.SLOPE_GRID), solver.grid_value(gy, solver.SLOPE_GRID))
    if result is not None:
        result.update(report=rep, rooms=rooms, steps=steps, levels=levels, klass=klass)
    return planes


def space_levels(levels, solved):
    """{space id: level} of the miniatures solve() levelled (FIX.366), read off LEVELS by the answer's `levels` `rooms` (their spaces)."""
    rooms = (levels or {}).get("rooms") or {}
    return {rooms[room]["space"]: level for room, (level, _floor, _stand) in sorted(solved.items()) if room in rooms}


def write_levels(rooms, solved):
    """FIX.366: heights.json's `rooms` (in place): each room of a miniature gets its space's `level` (the client stands the space on it) and,
    but for a land room, its floor there where it is on its ground (the land follows it) and where it stands (`stand`) when that is another
    height: a room lifted off its ground keeps its plane, the land does not rise to it (solve()'s LEVELS). Returns `rooms`."""
    for rid, (level, floor, stand) in solved.items():
        row = rooms.get(str(rid))
        if row is not None and "under_water" not in row:      # a room under the water stands at its water's level (water_verdict.levels())
            row["level"] = level
            if floor is not None:
                row["floor"] = floor
            if stand is not None and abs(stand - float(row.get("floor", stand))) > 0.0005:
                row["stand"] = stand
    return rooms
