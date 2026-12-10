"""FIX.396: the stones of dry-stone and ruin wall runs. A run is its base course of stones (lay_stone_wall: they stand, shut the line and go through the
pass as the old wall boxes did), then, once the side is closed and its base stones kept, the courses over them (stack_walls). The functions take the
`side_pieces` module as `sp` (as bake/side_pieces/side_bodies.py does)."""
import math
import random

from bake.side_pieces import side_frame as fr

STONE_BASE_H = (0.54, 0.64)  # FIX.396: a wall's base stones stand this tall (they shut the line: T0), the courses over them are stacked by stack_walls()
STONE_BASE_W = (0.5, 0.85)   # a base stone's length along the line
STONE_UP_W = (0.35, 0.7)     # the length of a stone of the courses above
STONE_DEPTH = 0.8            # the client's stone block is this deep for 1 long (SideDraw.block())
STONE_JOINT = 0.09           # a joint of a course lies at least this far from the joints of the course below (a staggered bond)
STAND_SHARE = 0.4            # FIX.439: a ruin keeps one standing stretch of at least this share of its length ...
STAND_ENDS = 1.6             # ... plus these units, its two ends being where the top courses fall
STONE_FALL = (0.25, 0.5)     # a ruin's fallen stones lie on the ground beside its line: their length
# FEAT.318: a ruin course's standing stretches are its people's ruined wall model (the desolation models: a run with its top broken, a breach with
# standing ends and rubble in the gap), long pieces of RUIN_MODULE units, RUIN_MODEL_TALL times the stretch's height; an elven ruin keeps its stones
# (its ruined pieces are kit walls). The breach stands only beside an exit (the stretch at an entrance's gap): a closed side shows no gap.
RUIN_MESH = {"numenorean": "ruin_run_numenorean", "elven": "", "": "ruin_run"}
RUIN_BREACH = {"": "ruin_breach"}
RUIN_MODULE = 3.2
RUIN_MODEL_TALL = (1.05, 1.3)


def ruin_mesh(sp, g, breach=False):
    """The model mesh of a ruin course's standing stretch on side `g` (side_pieces.RUIN_MAKE by its kit faces), "" for the stones."""
    make = sp.RUIN_MAKE.get(g.key, "")
    return RUIN_BREACH.get(make, "") or RUIN_MESH.get(make, "") if breach else RUIN_MESH.get(make, "")


def ruin_stretch(sp, g, rng, kind, role, u, end, tall, col, gap_lo, gap_hi):
    """A ruin's standing stretch [u, end] as model pieces (ruin_mesh()), each about RUIN_MODULE long; the piece touching an entrance's gap (`gap_lo`:
    the gap is just before u; `gap_hi`: just after end) is the breach. [] where the side's people have no ruin model."""
    if not ruin_mesh(sp, g):
        return []
    n = max(1, int(round((end - u) / RUIN_MODULE)))
    step = (end - u) / n
    blo, bhi = sp.SPEC[kind][3:5]
    out = []
    for i in range(n):
        uc = u + step * (i + 0.5)
        breach = (gap_lo and i == 0) or (gap_hi and i == n - 1)
        mesh = ruin_mesh(sp, g, breach) or ruin_mesh(sp, g)
        h = tall * rng.uniform(*RUIN_MODEL_TALL)
        out.append(sp.Piece(g, mesh, role, uc, sp.line(g, kind, uc), step / 2.0, step / 2.0, h, g.dir + (math.pi if rng.random() < 0.5 else 0.0),
                            col, blo, bhi, kind, wr=step / 2.0))
    return out


def stone_at(sp, g, rng, kind, role, u, ww, v, h, col, yaw_turn=0.08):
    """One stone of a wall: a block `ww` long along the line (the client's block is STONE_DEPTH of that deep), a little turned off the line."""
    yaw = g.dir + rng.uniform(-yaw_turn, yaw_turn)
    dy = yaw - g.dir
    ar = ww / 2.0 * abs(math.cos(dy)) + STONE_DEPTH * ww / 2.0 * abs(math.sin(dy))
    ar = max(ar, ww / 2.0)                                                  # a turned stone never covers less of the line than its length (no hairline gap at a run's end)
    blo, bhi = sp.SPEC[kind][3:5]
    return sp.Piece(g, "block", role, u, v, ww / 2.0, ar, h, yaw, fr.wall_tint(col, rng), blo, bhi, kind, wr=ww / 2.0)


def stone_row(rng, u0, u1, widths, below):
    """The joints of one course over [u0, u1]: stone (u centre, length) pairs, lengths from `widths`, no joint within STONE_JOINT of a joint in `below`."""
    out, u = [], u0 - rng.uniform(0.0, widths[0])                           # the first stone starts off the end by a random share: the bond is staggered
    while u < u1 - 0.05:
        w = rng.uniform(*widths)
        for _ in range(6):
            if any(abs(u + w - b) < STONE_JOINT for b in below):
                w += 2 * STONE_JOINT
        if u1 - (u + w) < 0.3:
            w = u1 + 0.02 - u if u1 + 0.02 - u <= 1.0 else (u1 - u) / 2.0    # a last stone too short to be one is this one (or both halves of what is left)
        a, b = max(u, u0), min(u + w, u1)
        if b - a >= 0.2:
            out.append(((a + b) / 2.0, b - a))
        u += w
    if out and out[0][0] - out[0][1] / 2.0 > u0 + 0.001:                    # a first stone clipped too short to be one: the next one reaches the end (no hairline gap)
        c, w = out[0]
        out[0] = ((u0 + c + w / 2.0) / 2.0, c + w / 2.0 - u0)
    return out


def plan_sections(sp, rng, u0, u1, ruin):
    """FIX.439: a run's stretches as (mode, u, end). A dry-stone wall is one standing stretch. A ruin keeps one standing stretch of at least STAND_SHARE of the
    run (plus the ends its top courses lose), rolls the rest as standing, stubs (at most 2.4) and heaps, and a heap beside anything but a standing
    stretch stands up as wall: a heap only stands flanked by wall."""
    if not ruin:
        return [("wall", u0, u1)]
    span = u1 - u0
    wl = min(span, STAND_SHARE * span + STAND_ENDS)
    a = u0 + rng.uniform(0.0, span - wl)
    a = u0 if a - u0 < 0.9 else a
    b = u1 if u1 - (a + wl) < 0.9 else a + wl
    secs, u = [], u0
    while u < u1 - 0.05:
        if u == a:
            secs.append(("wall", a, b))
            u = b
            continue
        roll = rng.random()
        mode = "wall" if roll < 0.5 else ("stub" if roll < 0.8 else "heap")
        length = rng.uniform(*sp.RUIN_SECTION)
        if mode == "stub":
            length = min(length, 2.4)
        end = u1 if u1 - (u + length) < 0.9 else u + length
        if u < a:
            end = min(end, a)
            end = a if a - end < 0.9 else end
        secs.append((mode, u, end))
        u = end
    for i, (mode, s0, s1) in enumerate(secs):
        if mode == "heap" and any(secs[j][0] != "wall" for j in (i - 1, i + 1) if 0 <= j < len(secs)):
            secs[i] = ("wall", s0, s1)
    return secs


def lay_stone_wall(sp, g, rng, kind, u0, u1, role="core"):
    """A dry-stone wall over [u0, u1] (FIX.396): its base course of stones (WALL_TALL overall with the courses stack_walls() puts over them; the base
    shuts the line alone: T0). A ruin wall is the same in stretches (plan_sections, FIX.439: one long standing stretch of RUIN_TALL, stubs with a rubble
    heap among them, heaps beside standing stretches), the stretches 1.8-5 units; a standing stretch outside the long one may lose a base stone (a gap
    under 0.9), and stones lie fallen on the ground beside the run."""
    ruin = kind == "ruined_wall"
    col = sp.SPEC[kind][6]
    out = []
    lo, hi = sp.RUIN_TALL if ruin else sp.WALL_TALL
    tall = rng.uniform(lo, hi)
    secs = plan_sections(sp, rng, u0, u1, ruin)
    stand = max((s for s in secs if s[0] == "wall"), key=lambda s: s[2] - s[1], default=None)
    for mode, u, end in secs:
        if ruin and mode == "wall":
            modelled = ruin_stretch(sp, g, rng, kind, role, u, end, tall, col, role == "enclosure" and u <= u0 + 1e-6 and u0 > 0.5,
                                    role == "enclosure" and end >= u1 - 1e-6 and u1 < g.L - 0.5)
            if modelled:
                out.extend(modelled)
                continue
        if mode == "heap":
            n = max(1, int(math.ceil((end - u) / 1.2)))
            for i in range(n):
                uc = u + (end - u) * (i + 0.5) / n
                out.append(sp.rubble_of(rng, sp.make(g, rng, kind, role, uc, 1.1, sp.line(g, kind, uc))))
        else:
            top = 0.0 if mode == "stub" else min(hi, tall + (rng.uniform(0.0, 0.1) if ruin else 0.0))
            lost = False
            for uc, ww in stone_row(rng, u, end, STONE_BASE_W, ()):
                if ruin and mode == "wall" and (u, end) != stand[1:] and not lost and ww <= 0.7 and u + 0.8 < uc < end - 0.8 and rng.random() < 0.12:
                    lost = True                                             # a base stone gone: a gap under a hand's breadth beyond a stone, the wall above it with it
                    continue
                lost = False
                h = rng.uniform(*sp.RUIN_STUB) if mode == "stub" else rng.uniform(*STONE_BASE_H)
                p = stone_at(sp, g, rng, kind, role, uc, ww, sp.line(g, kind, uc) + rng.uniform(-0.05, 0.05), h, col)
                p.cap = 0.0 if mode == "stub" else max(0.0, top - h)       # the courses over the base reach `top` (stack_walls)
                out.append(p)
            if mode == "stub":
                out.append(sp.rubble_of(rng, sp.make(g, rng, kind, role, (u + end) / 2.0, 1.0, sp.line(g, kind, (u + end) / 2.0))))
            if ruin:
                for _ in range(int((end - u) * (0.5 if mode == "stub" else 0.3) + rng.random())):    # fallen stones beside the run
                    uc, ww = rng.uniform(u, end), rng.uniform(*STONE_FALL)
                    v = max(g.lo + 0.3, min(g.hi - 0.3, sp.line(g, kind, uc) + rng.choice((-1.0, 1.0)) * rng.uniform(0.45, 0.95)))
                    p = stone_at(sp, g, rng, kind, "small", uc, ww, v, rng.uniform(0.14, 0.26), col, 3.0)
                    out.append(p)
        if rng.random() < 0.35:
            tall = max(lo, min(hi, tall + rng.uniform(-0.08, 0.08)))
    return out


def stack_walls(sp, g, ps):
    """FIX.396: the courses over a side's standing wall stones (the base stones with `cap` > 0, placed and kept by now): two courses (one where the wall is
    low) of irregular stones, the joints staggered, each stone resting on the highest stone it touches below, the top course flatter. A ruin loses a
    seeded share of them, more of the top, in stretches. The upper stones are lifted (they shut nothing: the base does) and rest on the base's z.
    Returns the pieces and the new stones."""
    bases = sorted((p for p in ps if p.cap > 0 and p.lift <= 0 and p.mesh == "block"), key=lambda p: p.u)
    if not bases:
        return ps
    rng = random.Random(sp.seed_of(g.key, "stack"))
    ruin = bases[0].kind == "ruined_wall"
    chunks, last = [], None
    for p in bases:
        if last is not None and p.u - p.ar > last.u + last.ar + 0.25:
            chunks.append([])
        if not chunks:
            chunks.append([])
        chunks[-1].append(p)
        last = p
    phase, out = rng.uniform(0, 6.28), []
    for chunk in chunks:
        below, tops = chunk, None
        u0, u1 = min(p.u - p.ar for p in chunk), max(p.u + p.ar for p in chunk)
        joints = [p.u + p.ar for p in chunk]
        for row in range(3):
            cap = sum(p.cap for p in chunk) / len(chunk)
            rows = 3 if cap >= 1.1 else 2 if cap >= 0.5 else 1             # FIX.439: three courses where the wall is tall (a ruin's 1.8-2.3)
            if row >= rows:
                break
            rh = cap * ((0.58, 0.42) if rows == 2 else (0.4, 0.33, 0.27) if rows == 3 else (1.0,))[row]
            made = []
            cells = stone_row(rng, u0, u1, STONE_UP_W, joints)
            joints = []
            for uc, ww in cells:
                joints.append(uc + ww / 2.0)
                rest = [b for b in below if abs(b.u - uc) < b.ar + ww / 2.0 - 0.05]
                if not rest:
                    continue
                if ruin:
                    damage = 0.5 + 0.5 * math.sin(uc * 0.9 + phase)
                    if row > 0 and min(uc - u0, u1 - uc) < STAND_ENDS / 2.0 and rng.random() < damage * 0.8:
                        continue                                            # fallen off the wall: the upper courses at a stretch's ends (its middle stands: FIX.439)
                near = min(rest, key=lambda b: abs(b.u - uc))
                h = max(0.14, rh * rng.uniform(0.9, 1.1))
                p = stone_at(sp, g, rng, near.kind, near.role, uc, ww, near.v + rng.uniform(-0.05, 0.05), h, sp.SPEC[near.kind][6], 0.1)
                p.z = max(b.z + b.h for b in rest) - 0.02
                if row == rows - 1:                                         # the top course reaches the stretch's height exactly (FIX.439)
                    bn = min(chunk, key=lambda b: abs(b.u - uc))
                    p.h = max(0.14, bn.z + bn.h + bn.cap - p.z)
                p.lift, p.blo, p.bhi = max(0.01, p.z - near.z), 0.0, 0.0
                made.append(p)
            out.extend(made)
            below = made or below
    return ps + out


def unrested(ps):
    """FIX.792: the stacked stones of `ps` (stack_walls()'s upper courses: a block lifted off the ground) that rest on no stone left under them, after
    a pass dropped what held them (clear_ways() keeps a lifted piece and drops the base it stood on; out_of_water() a middle course). A stone
    rests on a kept piece whose footprint overlaps its own and whose top is within support.STACK_GAP of its base (bake/side_pieces/support.py's rule), bottom
    up. Returns (kept, dropped)."""
    from bake.side_pieces import support
    upper = sorted((p for p in ps if p.mesh == "block" and p.lift > 0), key=lambda p: p.z)
    if not upper:
        return ps, 0
    gone, held = set(), [p for p in ps if not (p.mesh == "block" and p.lift > 0)]
    for p in upper:
        if any(math.hypot(b.x - p.x, b.y - p.y) < b.wr + p.wr and b.z + b.h >= p.z - support.STACK_GAP and b.z < p.z - support.SLACK for b in held):
            held.append(p)
        else:
            gone.add(id(p))
    return [p for p in ps if id(p) not in gone], len(gone)

