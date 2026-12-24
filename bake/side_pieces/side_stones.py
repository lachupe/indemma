"""Dry-stone and ruin wall runs, laid as the installed wall models. The functions take the `side_pieces` module as `sp` (as
bake/side_pieces/side_bodies.py does)."""
import math

from bake.side_pieces import side_frame as fr

STAND_SHARE = 0.4
STAND_ENDS = 1.6
DRY_MESH = "wall_broken"
RUIN_MESH = {"numenorean": "ruin_run_numenorean", "elven": "", "": "ruin_run"}
RUIN_BREACH = {"": "ruin_breach"}
WALL_MODULE = 3.2
RUIN_MODEL_TALL = (1.05, 1.3)


def ruin_mesh(sp, g, breach=False):
    """The model mesh of a ruin course's standing stretch on side `g` (side_pieces.RUIN_MAKE by its kit faces), "" where its people have none."""
    make = sp.RUIN_MAKE.get(g.key, "")
    return RUIN_BREACH.get(make, "") or RUIN_MESH.get(make, "") if breach else RUIN_MESH.get(make, "")


def modules(sp, g, rng, kind, role, u, end, mesh_of, height, col):
    n = max(1, int(round((end - u) / WALL_MODULE)))
    step = (end - u) / n
    blo, bhi = sp.SPEC[kind][3:5]
    out = []
    for i in range(n):
        uc = u + step * (i + 0.5)
        mesh, h = mesh_of(i, n), height()
        out.append(sp.Piece(g, mesh, role, uc, sp.line(g, kind, uc), step / 2.0, step / 2.0, h, g.dir + (math.pi if rng.random() < 0.5 else 0.0),
                            col, blo, bhi, kind, wr=step / 2.0))
    return out


def ruin_stretch(sp, g, rng, kind, role, u, end, tall, col, gap_lo, gap_hi):
    """A ruin's standing stretch [u, end] as model pieces (ruin_mesh()); the piece touching an entrance's gap (`gap_lo`: the gap is just before u;
    `gap_hi`: just after end) is the breach. [] where the side's people have no ruin model."""
    if not ruin_mesh(sp, g):
        return []

    def mesh_of(i, n):
        breach = (gap_lo and i == 0) or (gap_hi and i == n - 1)
        return ruin_mesh(sp, g, breach) or ruin_mesh(sp, g)

    return modules(sp, g, rng, kind, role, u, end, mesh_of, lambda: tall * rng.uniform(*RUIN_MODEL_TALL), col)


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


def lay_stone_wall(sp, g, rng, kind, u0, u1, role="core", tall=None):
    ruin = kind == "ruined_wall"
    out = []
    lo, hi = sp.RUIN_TALL if ruin else sp.rise.wall_tall(sp, g, kind)
    held = tall is not None
    tall = float(tall) if held else rng.uniform(lo, hi)
    hi = max(hi, tall)
    for mode, u, end in plan_sections(sp, rng, u0, u1, ruin):
        col = fr.wall_tint(sp.SPEC[kind][6], rng)
        modelled = ruin_stretch(sp, g, rng, kind, role, u, end, tall, col, role == "enclosure" and u <= u0 + 1e-6 and u0 > 0.5,
                                role == "enclosure" and end >= u1 - 1e-6 and u1 < g.L - 0.5) if ruin and mode == "wall" else []
        if modelled:
            out.extend(modelled)
        elif mode == "heap":
            n = max(1, int(math.ceil((end - u) / 1.2)))
            for i in range(n):
                uc = u + (end - u) * (i + 0.5) / n
                out.append(sp.rubble_of(g, rng, sp.make(g, rng, kind, role, uc, 1.1, sp.line(g, kind, uc))))
        else:
            height = (lambda: rng.uniform(*sp.RUIN_STUB)) if mode == "stub" else (lambda: tall)
            out.extend(modules(sp, g, rng, kind, role, u, end, lambda i, n: DRY_MESH, height, col))
            if mode == "stub":
                out.append(sp.rubble_of(g, rng, sp.make(g, rng, kind, role, (u + end) / 2.0, 1.0, sp.line(g, kind, (u + end) / 2.0))))
        if rng.random() < 0.35 and not held:
            tall = max(lo, min(hi, tall + rng.uniform(-0.08, 0.08)))
    return out
