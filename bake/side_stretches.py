"""One course a stretch (FIX.793 S4a, the double walls): who lays each stretch of a side's line.

Two keys on one line each laid their own course: twins (two rooms drawn on one rectangle), back to back (two rooms' lone faces, each closing its
own side of one line), a room drawn inside another's rectangle, a frame's rest beside an edge (side_frames.rests()). Each key's layer laid its
whole stretch, so one stretch of wall carried two courses, four, six (2026-12-02 root cause, walls.md F3: 1,234 positions; the user on 116335:
"Double walls. or actually quadrupple of walls").

The rule, decided here once for a storey of a frame (side_pieces.run(): one call is one storey of one frame) and read by nothing else:
- a key's line is its stretch (coarse_bodies.stretch_of(): the one reader of an edge's line), in lattice units: (axis, the fixed coordinate,
  the room's storey) and [lo, hi] along it;
- the keys whose stretches overlap on one line cut it into pieces at every key's ends; each piece has ONE owner among the keys that laid a
  closing piece there: a kit wall before a course, a room drawn smaller than its cell before a full one (a miniature, a house: the
  building owns the stretch its walls stand on, the room around it the rest, FIX.663's Rushey front), a two-face key (an edge with both rooms:
  its faces are both rooms' walls) before a lone face, then the lower key; every other key's pieces there are taken away (owned()), never laid
  twice;
- a way's own furniture (its frame, lintel, kit doorway, the mouth) stays its key's whatever the line: a way is its door's (FIX.793 S4a, the
  windows of bake/way_records.py), and the other keys' courses already keep out of its corridor (side_pieces.clear_ways()).
A stretch where only one key lays is that key's; a stretch where a key lays nothing is the key's that does (the ticket's "where it lays
nothing the closed room owns its whole stretch"). Ring keys ("ring:<town>", city_ring) are a town's wall, laid after, not keys of a room's side.
"""
from __future__ import annotations

from bake import coarse_bodies as cb

EPS = 1e-6
WAY_ROLES = frozenset(("frame", "lintel", "ford", "mouth", "kit_door", "kit_mouth"))      # a way's own furniture (place_walls_census.OPENING_ROLES)
KIT_ROLES = frozenset(("kit_wall", "kit_seam", "kit_post"))
HELD = "stretch"           # the header's `held` reason of a key whose whole line another key lays (side_pieces.run())
LEAST = 0.25 / cb.CELL     # the shortest stretch (lattice units: a quarter world unit) two keys' courses can double on; shorter is two pieces' ends meeting
SHIFT = cb.CELL / 2.0      # side_pieces.PLAN_SHIFT: lattice t is (world + SHIFT) / CELL


def line_of(rooms, e):
    """((axis, fixed, storey), lo, hi): edge `e`'s stretch on its line in lattice units (axis "x": a west-east line at y = fixed; "y": a
    south-north line at x = fixed); None where it has none or it is not a straight lattice side."""
    pq = cb.stretch_of(rooms, e)
    if pq is None:
        return None
    (x0, y0), (x1, y1) = pq
    room = rooms.get(e.get("a") or "") or rooms.get(e.get("b") or "") or {}
    storey = room.get("z", 0)
    if abs(y1 - y0) <= EPS and abs(x1 - x0) > EPS:
        return ("x", round(y0, 3), storey), min(x0, x1), max(x0, x1)
    if abs(x1 - x0) <= EPS and abs(y1 - y0) > EPS:
        return ("y", round(x0, 3), storey), min(y0, y1), max(y0, y1)
    return None


def along(axis, p):
    """Piece `p`'s place along a line of `axis`, in lattice units."""
    return ((p.x if axis == "x" else p.y) + SHIFT) / cb.CELL


def rank(e, rooms, ps):
    """The owner order of a key (higher first): a kit wall, a room drawn smaller than its cell, a two-face edge, then the lower key."""
    shared = bool(e.get("a")) and bool(e.get("b"))
    kit = any(p.role in KIT_ROLES for p in ps)
    scale = min([(rooms.get(r) or {}).get("scale", 1.0) for r in (e.get("a"), e.get("b")) if r] or [1.0])
    return (kit, -scale, shared, tuple(-ord(c) for c in e["key"]))


def owners(rooms, by_key, pieces):
    """{key: [(lo, hi)]}: the spans of each key's line (lattice units along it) that another key owns, where that key laid closing pieces too.
    `pieces`: {key: [Piece]} as side_pieces.run() laid them; only keys with an edge in `by_key` and a line take part."""
    lines = {}
    for key, ps in pieces.items():
        e = by_key.get(key)
        if e is None or not ps or key.startswith("ring:"):
            continue
        ln = line_of(rooms, e)
        if ln is not None:
            lines.setdefault(ln[0], []).append((key, ln[1], ln[2]))
    ceded = {}
    for line, keys in lines.items():
        if len(keys) < 2:
            continue
        laid = {k: cover(line[0], pieces[k], lo, hi) for k, lo, hi in keys}
        cuts = sorted({t for spans in laid.values() for span in spans for t in span})
        for a, b in zip(cuts, cuts[1:]):
            if b - a <= LEAST:
                continue        # two pieces' ends touching where their keys' stretches meet: no second course
            mid = (a + b) / 2.0
            laying = [k for k in laid if any(lo < mid < hi for lo, hi in laid[k])]
            if len(laying) < 2:
                continue
            best = max(laying, key=lambda k: rank(by_key[k], rooms, pieces[k]))
            for k in laying:
                if k != best:
                    ceded.setdefault(k, []).append((a, b))
    return {k: merged(v) for k, v in ceded.items()}


def cover(axis, ps, lo, hi):
    """The spans [(lo, hi)] of a line (lattice units) that a key's pieces `ps` stand on (each its half length `ar` along it), its way's furniture
    left out, inside the key's own stretch [lo, hi]."""
    return merged([(max(lo, t - r), min(hi, t + r)) for p in ps if p.role not in WAY_ROLES
                   for t, r in ((along(axis, p), getattr(p, "ar", 0.0) / cb.CELL),) if min(hi, t + r) > max(lo, t - r)])


def merged(spans):
    out = []
    for a, b in sorted(spans):
        if out and a <= out[-1][1] + EPS:
            out[-1] = (out[-1][0], max(out[-1][1], b))
        else:
            out.append((a, b))
    return out


def owned(rooms, by_key, pieces):
    """(pieces, ceded): `pieces` with every key's pieces taken off the spans another key owns (owners()), a way's own furniture kept; `ceded`
    {key: [(lo, hi)]} in lattice units along each key's line, the stretches it left to their owner."""
    ceded = owners(rooms, by_key, pieces)
    out = dict(pieces)
    for key, spans in ceded.items():
        axis = line_of(rooms, by_key[key])[0][0]
        out[key] = [p for p in pieces[key] if p.role in WAY_ROLES or not any(a < along(axis, p) < b for a, b in spans)]
    return out, ceded


def on_side(g, rooms, e, spans):
    """`spans` (lattice units along edge `e`'s line) as offsets (u0, u1) along side frame `g` (side_pieces.Geo), sorted, for the gap checks'
    `wall_extra` (the owner closes them)."""
    axis = line_of(rooms, e)[0][0]
    out = []
    for a, b in spans:
        ends = []
        for t in (a, b):
            w = t * cb.CELL - SHIFT
            x, y = (w, g.py) if axis == "x" else (g.px, w)
            ends.append(g.uv(x, y)[0])
        out.append((max(0.0, min(ends)), min(g.L, max(ends))))
    return sorted(out)


def edges_of(by_key, pieces):
    """{key: edge} for every key of `pieces`: its edge record, or for a key the run made itself (a lone face, side_kits.lone_face(): "a:north|")
    the faces its key names."""
    out = {}
    for key in pieces:
        e = by_key.get(key)
        if e is None and not key.startswith(("ring:", "lip:", "rest:")) and ":" in key:
            faces = [f.split(":") for f in key.split("|") if ":" in f]
            e = {"key": key, "a": faces[0][0], "dir_a": faces[0][1]}
            if len(faces) > 1:
                e.update(b=faces[1][0], dir_b=faces[1][1])
        if e is not None:
            out[key] = e
    return out


def held_twins(sides, held, pieces):
    """{key: HELD} of the twins (side_compose's `same_as`: a side that shows its twin's pieces) whose twin laid nothing because its whole line is
    another key's course (held HELD): they show that course too, never "twin" of a twin with no pieces."""
    return {k: HELD for k, rec in sides.items() if rec.get("same_as") and held.get(rec["same_as"]) == HELD and not pieces.get(k) and not pieces.get(rec["same_as"])}
