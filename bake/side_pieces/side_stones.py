"""FIX.1632: the dry-stone and ruin wall runs, laid as model pieces (FIX.396's code-made stones are gone). A dry-stone wall is modules of the field wall model
(mesh `field_wall`, side_variants.extent() gives the chosen model's width and height), a ruin's standing stretch its people's ruin model or else the
broken field wall; a short run is short pieces of the family `field_wall_short` (a sliver no piece fills reaches into its neighbour at a side's end, else rubble), a stub and a heap are rubble. A module is as long as the model is at the wall's height scale (length and height stretch alike,
never less than SQUASH of each other), the count rounded to fit the stretch, seeded turn. The functions take the `side_pieces` module as `sp`."""
import math

from bake.side_pieces import side_variants

WALL_MESH = "field_wall"
BROKEN_MESH = "wall_broken"
LONG_MODULES = (WALL_MESH, BROKEN_MESH)
SQUASH = 0.5
RISEN = 0.25
STAND_SHARE = 0.4
STAND_ENDS = 1.6
STONE_FALL = (0.25, 0.5)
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


def course_key(g):
    return g.key.split("#")[0]


def rubble_run(sp, g, rng, kind, role, u, end, tall=None):
    """A stretch [u, end] as overlapping heaps of rubble, 1.0 wide at most 0.9 apart, which close it; with `tall` (a short wall run) the heaps are no taller
    than the wall."""
    n = max(1, int(math.ceil((end - u) / 0.9)))
    out = []
    for i in range(n):
        uc = u + (end - u) * (i + 0.5) / n
        heap = sp.rubble_of(g, rng, sp.make(g, rng, kind, role, uc, 1.1, sp.line(g, kind, uc)))
        if tall is not None:
            heap.h = min(heap.h, tall)
        out.append(heap)
    return out


def natural(mesh, kind, key, tall, places, model=None):
    """A model's length at height `tall`, floored at the closing height: the width it has when stretched like its height."""
    models = side_variants.families()[mesh]["models"]
    if model is None:
        _, width, _, height = side_variants.extent(mesh, kind, key, places)
    else:
        row = side_variants.pieces()["pieces"][models[model]]
        width, height = float(row["width"]), float(row["height"])
    return width * tall / height


def short_run(sp, g, rng, kind, role, short, u, end, tall, beside=(False, False)):
    """A stretch [u, end] too short for a module as n pieces of family `short`, n = round(length / their mean length at the height scale), at least 1,
    each squeezed no more than SQUASH of its longest model, neighbours turned the opposite way. Where even one piece would be squeezed under SQUASH: a
    side's end lets one piece of SQUASH of its length reach past the end (into the neighbour or the way's jamb, so no opening narrows), and anywhere
    else it reaches into the wall beside it where `beside` (wall on the left, wall on the right) says there is one, and is rubble only where neither
    neighbour is wall."""
    key = course_key(g)
    high = max(tall, sp.gap_rule.CLOSE_H + RISEN)
    nats = [natural(short, kind, key, high, sp.PLACES, model=side_variants.families()[short]["models"].index(m))
            for m in side_variants.candidates(short, key, sp.PLACES)]
    mean, most = sum(nats) / len(nats), max(nats)
    n = max(1, int(round((end - u) / mean)))
    step = (end - u) / n
    spans = [(u + step * i, u + step * (i + 1)) for i in range(n)]
    if step < SQUASH * most:
        reach = SQUASH * most
        if end >= g.L - 0.05:
            spans = [(u, u + reach)]
        elif u <= 0.05:
            spans = [(end - reach, end)]
        elif beside[1]:
            spans = [(u, u + reach)]
        elif beside[0]:
            spans = [(end - reach, end)]
        else:
            return rubble_run(sp, g, rng, kind, role, u, end, tall)
    blo, bhi = sp.SPEC[kind][3:5]
    flip = rng.random() < 0.5
    out = []
    for a, b in spans:
        uc = (a + b) / 2.0
        yaw = g.dir + (math.pi if flip else 0.0)
        flip = not flip
        out.append(sp.Piece(g, short, role, uc, sp.line(g, kind, uc), (b - a) / 2.0, (b - a) / 2.0, tall, yaw,
                            sp.fr.wall_tint(sp.SPEC[kind][6], rng), blo, bhi, kind, wr=(b - a) / 2.0))
    return out


def model_run(sp, g, rng, kind, role, mesh, u, end, tall, short=False, beside=(False, False)):
    """A stretch [u, end] as modules of family `mesh`'s model: n = round(length / its length at the height scale), each `tall` high. Where one module
    would be squeezed under SQUASH of its length at that scale, the stretch is short pieces (short_run(), the family's `short`, a hand line's pair);
    rubble where the family has none."""
    key = course_key(g)
    module = natural(mesh, kind, key, max(tall, sp.gap_rule.CLOSE_H + RISEN), sp.PLACES)
    n = max(1, int(round((end - u) / module)))
    step = (end - u) / n
    if short or step < SQUASH * module:
        small = side_variants.short_mesh(mesh, key, sp.PLACES)
        if not small:
            return rubble_run(sp, g, rng, kind, role, u, end, tall)
        return short_run(sp, g, rng, kind, role, small, u, end, tall, beside)
    blo, bhi = sp.SPEC[kind][3:5]
    out = []
    for i in range(n):
        uc = u + step * (i + 0.5)
        out.append(sp.Piece(g, mesh, role, uc, sp.line(g, kind, uc), step / 2.0, step / 2.0, tall, g.dir + (math.pi if rng.random() < 0.5 else 0.0),
                            sp.fr.wall_tint(sp.SPEC[kind][6], rng), blo, bhi, kind, wr=step / 2.0))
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


def lay_stone_wall(sp, g, rng, kind, u0, u1, role="core", tall=None, short=False, beside=(False, False)):
    """A dry-stone wall over [u0, u1] as modules of the field wall model (side_rise.wall_tall() high). A ruin wall is the same in stretches (plan_sections,
    FIX.439: one long standing stretch of RUIN_TALL, stubs and heaps as rubble, heaps beside standing stretches), its standing stretches in the ruin
    model of the side's people else the broken field wall, and stones lie fallen beside the run. `tall`: the wall's top where it must meet a wall
    beside it (a cover across a doorway, FIX.1199), held for the whole run; else drawn from the kind's range. `short`: every standing stretch in short pieces
    (model_run()). `beside`: whether wall stands on the left and on the right of the run, for a stretch too short for a piece (short_run())."""
    ruin = kind == "ruined_wall"
    out = []
    lo, hi = sp.RUIN_TALL if ruin else sp.rise.wall_tall(sp, g, kind)
    held = tall is not None
    tall = float(tall) if held else rng.uniform(lo, hi)
    hi = max(hi, tall)
    for mode, u, end in plan_sections(sp, rng, u0, u1, ruin):
        if mode == "wall":
            top = min(hi, tall + (rng.uniform(0.0, 0.1) if ruin else 0.0))
            made = []
            if ruin:
                made = ruin_stretch(sp, g, rng, kind, role, u, end, tall, sp.SPEC[kind][6], role == "enclosure" and u <= u0 + 1e-6 and u0 > 0.5,
                                    role == "enclosure" and end >= u1 - 1e-6 and u1 < g.L - 0.5)
            out.extend(made or model_run(sp, g, rng, kind, role, BROKEN_MESH if ruin else WALL_MESH, u, end, top, short, (beside[0] and u <= u0 + 1e-6, beside[1] and end >= u1 - 1e-6)))
        else:
            out.extend(rubble_run(sp, g, rng, kind, role, u, end))
        if ruin and mode != "heap":
            for _ in range(int((end - u) * (0.5 if mode == "stub" else 0.3) + rng.random())):
                uc, ww = rng.uniform(u, end), rng.uniform(*STONE_FALL)
                v = max(g.lo + 0.3, min(g.hi - 0.3, sp.line(g, kind, uc) + rng.choice((-1.0, 1.0)) * rng.uniform(0.45, 0.95)))
                out.append(sp.Piece(g, "stone", "small", uc, v, ww / 2.0 * sp.FOOT_ROUND, ww / 2.0, rng.uniform(0.14, 0.26), rng.uniform(0.0, 2.0 * math.pi),
                                    sp.tint(sp.SPEC[kind][6], rng), 0.1, 0.3, kind, wr=ww / 2.0))
        if rng.random() < 0.35 and not held:
            tall = max(lo, min(hi, tall + rng.uniform(-0.08, 0.08)))
    return out
