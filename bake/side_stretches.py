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
  building owns the stretch its walls stand on, the room around it the rest, FIX.663's Rushey front), the course covering more of the
  stretch before a sparser one, a two-face key (an edge with both rooms: its faces are both rooms' walls) before a lone face, then the lower
  key; every other key's pieces there are taken away (owned()), never laid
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
SHARE_SLACK = 0.05         # covered(): the share another key's course may fall short of the ceded key's own (stones laid at other places)
HELD = "stretch"           # the header's `held` reason of a key whose whole line another key lays (side_pieces.run())
LEAST = 1.0 / cb.CELL      # the shortest stretch (lattice units: one world unit) two keys' courses can double on; shorter is two courses' end pieces meeting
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


def heights(ps):
    """(lo, hi): the height range pieces `ps` stand in (their bases to their tops), None for none."""
    zs = [(getattr(p, "z", 0.0), getattr(p, "z", 0.0) + getattr(p, "h", 0.0)) for p in ps]
    return (min(z for z, _ in zs), max(t for _, t in zs)) if zs else None


def meet(r, q):
    """Whether two height ranges meet (two courses a storey apart on one line are two storeys' walls, never one course laid twice: the
    coordinator's rule, 2026-12-03)."""
    return r is None or q is None or (min(r[1], q[1]) - max(r[0], q[0])) > 0.0


def rank(e, rooms, ps, axis=None, a=0.0, b=0.0):
    """The owner order of a key on stretch (a, b) of a line of `axis` (higher first): a kit wall, a room drawn smaller than its cell, the
    course that covers more of the stretch (the denser course stands), a two-face edge, then the lower key."""
    shared = bool(e.get("a")) and bool(e.get("b"))
    kit = any(p.role in KIT_ROLES for p in ps)
    scale = min([(rooms.get(r) or {}).get("scale", 1.0) for r in (e.get("a"), e.get("b")) if r] or [1.0])
    dense = round(sum(y - x for x, y in cover(axis, ps, a, b)) / max(b - a, EPS), 2) if axis else 0.0
    return (kit, -scale, dense, shared, tuple(-ord(c) for c in e["key"]))


def owners(rooms, by_key, pieces, together=lambda a, b: True):
    """{key: [(lo, hi)]}: the spans of each key's line (lattice units along it) that another key owns, where that key laid closing pieces too.
    `pieces`: {key: [Piece]} as side_pieces.run() laid them; only keys with an edge in `by_key` and a line take part. `together(e1, e2)`:
    whether two edges' rooms are drawn together at one floor (drawn_together()); keys apart each keep their own course there (a cellar's wall
    under its house's, a tower's top over its inside: side_small.untwinned()'s rule)."""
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
        laid = {k: reach(line[0], pieces[k], lo, hi) for k, lo, hi in keys}
        cuts = sorted({t for span in laid.values() if span for t in span})
        for a, b in zip(cuts, cuts[1:]):
            if b - a <= LEAST:
                continue        # two courses' end pieces meeting where their keys' stretches meet: no second course
            laying = [k for k, span in laid.items() if span and span[0] <= a + EPS and span[1] >= b - EPS
                      and any(a < along(line[0], p) < b for p in pieces[k] if p.role not in WAY_ROLES)]
            if len(laying) < 2:
                continue
            kept = []       # the owners of this stretch: one for every set of keys drawn together (together()) at one height (heights())
            for k in sorted(laying, key=lambda k: rank(by_key[k], rooms, pieces[k], line[0], a, b), reverse=True):
                if any(together(by_key[k], by_key[o]) and meet(heights(pieces[k]), heights(pieces[o])) for o in kept):
                    ceded.setdefault(k, []).append((a, b))
                else:
                    kept.append(k)
    return {k: merged(v) for k, v in ceded.items()}


def reach(axis, ps, lo, hi):
    """(lo, hi): the stretch of a line (lattice units) a key's pieces `ps` reach from end to end (its outermost pieces' half lengths), its way's
    furniture left out, inside the key's own stretch; None where it laid none. A course's own small gaps between its stones are its course."""
    spans = cover(axis, ps, lo, hi)
    return (spans[0][0], spans[-1][1]) if spans else None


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


def owned(rooms, by_key, pieces, together=lambda a, b: True):
    """(pieces, ceded, shares): `pieces` with every key's pieces taken off the spans another key owns (owners()), a way's own furniture kept,
    again until no stretch is laid twice (a piece taken off can leave another key's end piece over the owner's); `ceded` {key: [(lo, hi)]} in
    lattice units along each key's line, the stretches it left to their owner; `shares` {key: the share of its line its own pieces covered
    before} for the ceded keys (covered(): the proof of a key that laid nothing of its own)."""
    out, ceded = dict(pieces), {}
    shares = {}
    for _ in range(4):
        more = owners(rooms, by_key, out, together)
        if not more:
            break
        for key, spans in more.items():
            ln = line_of(rooms, by_key[key])
            if key not in shares:
                shares[key] = share_of(ln, out[key])
            out[key] = [p for p in out[key] if p.role in WAY_ROLES or not any(a < along(ln[0][0], p) < b for a, b in spans)]
            ceded[key] = merged(ceded.get(key, []) + spans)
    return out, ceded, shares


def drawn_together(world, inside=None):
    """together() of `world` (a storey of a frame or the land): two edges' rooms are drawn together at one floor unless one's stand under the
    other's on one rectangle (side_small.below(), for the same side of stacked rooms; two rooms back to back stand side by side, their courses
    on one ground) or another storey of one miniature holds them (side_small.twin_unseen()), the rule side_small.untwinned()
    lays a twin's own side by, or one is a building's inside not shown to the other's rooms (`inside`: side_pieces.run()'s `inside`, {key: the
    rooms it is shown to})."""
    from bake import side_small as sm
    rooms, storeys, inside = world.get("rooms") or {}, world.get("mini_storeys"), inside or {}

    def shown(a, b):        # b's pieces are shown to every room of a: b is no building's inside, or a's rooms are among those it is shown to
        return b["key"] not in inside or all(r in inside[b["key"]] for r in sm.rooms_of(a))

    def stacked(a, b):      # one room over the other (the same side of rooms on one rectangle), not two rooms side by side on one ground
        return bool({(a.get("dir_a"), a.get("dir_b"))} & {(b.get("dir_a"), b.get("dir_b"))}) or a.get("dir_a") == b.get("dir_a")

    def together(a, b):
        return not (stacked(a, b) and (sm.below(rooms, a, b) or sm.below(rooms, b, a))) \
            and not (sm.twin_unseen(storeys, a, b) or sm.twin_unseen(storeys, b, a)) and shown(a, b) and shown(b, a)
    return together


def share_of(ln, ps):
    """The share of line `ln` (line_of()) pieces `ps` cover."""
    (line, lo, hi) = ln
    return sum(b - a for a, b in cover(line[0], ps, lo, hi)) / max(hi - lo, EPS)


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


def held_twins(sides, held, pieces, ceded=()):
    """{key: HELD} of the twins (side_compose's `same_as`: a side that shows its twin's pieces) whose twin left its line, or part of it, to
    another key's course (held HELD, or in `ceded`), or that left their own line to one (laid as their own, side_small.untwinned(), then
    ceded): they show the courses on their line (proven by covered()), never "twin" of a twin that does not stand there."""
    return {k: HELD for k, rec in sides.items() if rec.get("same_as") and not pieces.get(k)
            and (held.get(rec["same_as"]) == HELD or rec["same_as"] in (ceded or ()) or k in (ceded or ()))}


def covered(rooms, by_key, pieces, key, share):
    """Whether key `key`'s line (its stretch) is closed by the other keys' pieces on it as much as by its own before it ceded (`share`: that
    share, at most side_checks.COVER_MOST, the twin's rule): the proof of a HELD side (side_pieces.unproven_holds(), T4: a hold names its
    taker; a sparse course of a few stones ceded to another sparse course is as closed as it was)."""
    e = by_key.get(key)
    ln = line_of(rooms, e) if e else None
    if ln is None:
        return False
    (line, lo, hi), spans = ln, []
    for k, ps in pieces.items():
        other = by_key.get(k)
        if k == key or not ps or other is None:
            continue
        o = line_of(rooms, other)
        if o is not None and o[0] == line:
            spans += cover(line[0], ps, lo, hi)
    return sum(b - a for a, b in merged(spans)) >= share * (hi - lo) - SHARE_SLACK * (hi - lo)

def closed_lines(rooms, edges):
    """{line: [(lo, hi, edge)]} of the closed sides with no exit (`edges`), by their line (line_of()): wall_over()'s index."""
    out = {}
    for e in edges:
        ln = line_of(rooms, e)
        if ln is not None:
            out.setdefault(ln[0], []).append((ln[1], ln[2], e))
    return out


def wall_over(world, lines, e):
    """The key of another room's closed side with no exit that stands on bent way `e`'s line where it is (FIX.833, Fable's call A: "a bent exit
    opens its side only where no other room's closed face lies on that line; otherwise the wall wins and the exit is the marker"), on its
    storey (side_small.storey_apart()); "" where none does."""
    from bake import side_small as sm
    ln = line_of(world["rooms"], e)
    if ln is None:
        return ""
    mine = sm.rooms_of(e)
    for lo, hi, other in lines.get(ln[0], ()):
        if min(hi, ln[2]) - max(lo, ln[1]) > LEAST and not (sm.rooms_of(other) & mine) and not sm.storey_apart(world, e, other):
            return other["key"]
    return ""
