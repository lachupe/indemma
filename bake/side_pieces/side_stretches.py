"""One course a stretch (FIX.793 S4a, the double walls): who lays each stretch of a side's line.

Two keys on one line each laid their own course: twins (two rooms drawn on one rectangle), back to back (two rooms' lone faces, each closing its
own side of one line), a room drawn inside another's rectangle, a frame's rest beside an edge (side_frames.rests()). Each key's layer laid its
whole stretch, so one stretch of wall carried two courses, four, six (2026-12-02 root cause, walls.md F3: 1,234 positions; the user on 116335:
"Double walls. or actually quadrupple of walls").

The rule, decided here once for a storey of a frame (side_pieces.run(): one call is one storey of one frame) and read by nothing else, BEFORE
anything is laid (plan(), FIX.793 S4b; Fable's review 2026-12-03: lay-twice-then-delete brought the double wall back with every new layer):
- a key's line is its stretch (coarse_bodies.stretch_of(): the one reader of an edge's line), in lattice units: (axis, the fixed coordinate,
  the room's storey) and [lo, hi] along it;
- the keys whose stretches overlap on one line cut it into pieces at every key's ends; each piece has ONE owner among the keys whose record
  says they lay there (no plot model's or mouth's span, run()'s `taken`/`trimmed`): a kit wall before a course, a room drawn smaller than its
  cell before a full one (a miniature, a house: the building owns the stretch its walls stand on, the room around it the rest, FIX.663's
  Rushey front), a built line (a wall, a fence) before a heap course, a two-face key (an edge with both rooms: its faces are both rooms'
  walls) before a lone face, then the lower key (plan_rank()); every other key lays round it (side_pieces.owners_before()), never over it;
- a way's own furniture (its frame, lintel, kit doorway, the mouth) stays its key's whatever the line: a way is its door's (FIX.793 S4a, the
  windows of bake/ways/way_records.py), and the other keys' courses already keep out of its corridor (side_pieces.clear_ways()).
Nothing laid is taken away: owners() on the laid pieces is the assert (T10, side_pieces.verify()), and an owner that laid nothing on a stretch
it owns fails T0 (unclosed()), never mended by laying again. Ring keys ("ring:<town>", city_ring) are a town's wall, laid after, not keys of a
room's side.
"""
from __future__ import annotations

from bake.coarse_plan import plan_world as pw
from bake.shared import side_key
from bake.shared.grid import CELL_UNITS as CELL
from bake.side_plan import side_stand as sstand

EPS = 1e-6
WAY_ROLES = frozenset(("frame", "lintel", "ford", "mouth", "kit_door", "kit_mouth"))
KIT_ROLES = frozenset(("kit_wall", "kit_seam", "kit_post", "kit_lining"))
SHARE_SLACK = 0.05
HELD = "stretch"
LEAST = 1.0 / CELL
HOLE = 0.5
LINE_DIGITS = 2
SHIFT = CELL / 2.0


def line_of(rooms, e, joined=None):
    """((axis, fixed, storey), lo, hi): edge `e`'s stretch on its line in lattice units (axis "x": a west-east line at y = fixed; "y": a
    south-north line at x = fixed); None where it has none or it is not a straight lattice side. `joined` {key: line} (one_lines()): a key
    whose course stands on one line with another's reads that one line (FIX.934 slice 1d)."""
    pq = pw.stretch_of(rooms, e)
    if pq is None:
        return None
    (x0, y0), (x1, y1) = pq
    room = rooms.get(e.get("a") or "") or rooms.get(e.get("b") or "") or {}
    storey = room.get("z", 0)
    joined = (joined or {}).get(e.get("key"))
    if abs(y1 - y0) <= EPS and abs(x1 - x0) > EPS:
        return joined or ("x", round(y0, LINE_DIGITS), storey), min(x0, x1), max(x0, x1)
    if abs(x1 - x0) <= EPS and abs(y1 - y0) > EPS:
        return joined or ("y", round(x0, LINE_DIGITS), storey), min(y0, y1), max(y0, y1)
    return None


def across(axis, p):
    """Piece `p`'s place across a line of `axis` (its fixed coordinate's direction), in lattice units."""
    return ((p.y if axis == "x" else p.x) + SHIFT) / CELL


def stands_over(line, ps, toward, gap, lo, hi):
    """Whether the course pieces `ps` (no way's) reaching more than `gap` past the line toward `toward` stand over most of (lo, hi)."""
    spans = []
    for p in ps:
        if p.role not in WAY_ROLES and toward * (across(line[0], p) - line[1]) + getattr(p, "wr", getattr(p, "ar", 0.0)) / CELL > gap:
            at, half = along(line[0], p), getattr(p, "ar", 0.0) / CELL
            if min(hi, at + half) > max(lo, at - half):
                spans.append((max(lo, at - half), min(hi, at + half)))
    return sum(b - a for a, b in merged(spans)) > (hi - lo) / 2.0


def footprint(rooms, e):
    """The cells (x, y) edge `e`'s rooms are drawn on (coarse_bodies.drawn_rect(): a small room's own cell, a frame room's rectangle's)."""
    out = set()
    for r in (e.get("a"), e.get("b")):
        rect = pw.drawn_rect(rooms.get(r or ""))
        if rect is not None:
            x0, y0, x1, y1 = rect
            out.update((x, y) for x in range(int(x0 // 1), max(int(x0 // 1) + 1, -int(-x1 // 1))) for y in range(int(y0 // 1), max(int(y0 // 1) + 1, -int(-y1 // 1))))
    return out


def one_lines(rooms, by_key, pieces):
    """{key: line}: the keys whose courses stand on one line together (FIX.934 slice 1d, the thin rooms): two keys on parallel lines of one
    storey stand on ONE line where they stand on one footprint (their rooms drawn on one cell: two opposite sides of one room, or two rooms'
    parallel sides in one cell), overlap along it by more than LEAST, and one course's stones reach across the other's line along most of the
    shared stretch (stands_over(): a town wall standing outward of a room's east side never joins that side to the west one, one boulder
    standing out never joins two courses). A room drawn thinner than its course (18762 Under the Barn, 0.096 cell; 105510/105511, 0.073 cell wide) laid
    a course on both sides one footprint apart: two courses on one place. The join is the keys', never their whole lines: with each such key
    go the keys of its own line that overlap it along (a twin, a face back to back: they stay on its line), and all of them read the lowest
    line of the set. plan(), owners(), others(), covered(), unclosed() and way_spans() read the lines through it (line_of()'s `joined`): one
    owner, one course. `pieces` {key: [Piece]}: the keys' candidate stones (side_pieces.owners_before())."""
    keyed = {}
    for key, ps in sorted(pieces.items()):
        e = by_key.get(key)
        if e is None or not ps or key.startswith("ring:"):
            continue
        ln = line_of(rooms, e)
        if ln is not None:
            keyed[key] = (ln, ps, footprint(rooms, e))
    cells = {}
    for key, (ln, _, cs) in keyed.items():
        for cell in cs:
            cells.setdefault((ln[0][0], ln[0][2], cell), []).append(key)
    parent, met = {}, set()

    def find(k):
        while parent.get(k, k) != k:
            k = parent[k]
        return k

    def union(a, b):
        a, b = find(a), find(b)
        if a != b:
            parent[max(a, b)] = min(a, b)
    for keys in cells.values():
        for i, k1 in enumerate(keys):
            (l1, lo1, hi1), p1, _ = keyed[k1]
            for k2 in keys[i + 1:]:
                (l2, lo2, hi2), p2, _ = keyed[k2]
                up = 1 if l2[1] > l1[1] else -1
                gap, lo, hi = abs(l1[1] - l2[1]), max(lo1, lo2), min(hi1, hi2)
                if l1 != l2 and hi - lo > LEAST and (stands_over(l1, p1, up, gap, lo, hi) or stands_over(l2, p2, -up, gap, lo, hi)):
                    union(k1, k2)
                    met.update((k1, k2))
    if not met:
        return {}
    lines = {}
    for key, (ln, _, _) in keyed.items():
        lines.setdefault(ln[0], []).append((ln[1], ln[2], key))
    for line in {keyed[k][0][0] for k in met}:
        for lo1, hi1, k1 in lines[line]:
            if k1 in met:
                for lo2, hi2, k2 in lines[line]:
                    if k2 != k1 and min(hi1, hi2) - max(lo1, lo2) > LEAST:
                        union(k1, k2)
    sets = {}
    for key in met | set(parent):
        sets.setdefault(find(key), set()).add(key)
    out = {}
    for keys in sets.values():
        at = {keyed[k][0][0] for k in keys}
        if len(at) > 1:
            out.update({k: min(at) for k in keys})
    return dict(sorted(out.items()))


def along(axis, p):
    """Piece `p`'s place along a line of `axis`, in lattice units."""
    return ((p.x if axis == "x" else p.y) + SHIFT) / CELL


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


def owners(rooms, by_key, pieces, together=lambda a, b: True, joined=None):
    """T10's assert (side_pieces.verify()), on the laid pieces: {key: [(lo, hi)]}: the spans of each key's line (lattice units along it) that another key owns, where that key laid closing pieces too.
    Each key's stretches are its islands() (holes of HOLE or more between its stones are not its course), as plan() reads its candidates.
    `pieces`: {key: [Piece]} as side_pieces.run() laid them; only keys with an edge in `by_key` and a line take part. `together(e1, e2)`:
    whether two edges' rooms are drawn together at one floor (drawn_together()); keys apart each keep their own course there (a cellar's wall
    under its house's, a tower's top over its inside: side_small.untwinned()'s rule). `joined`: plan()'s."""
    lines = {}
    for key, ps in pieces.items():
        e = by_key.get(key)
        if e is None or not ps or key.startswith("ring:"):
            continue
        ln = line_of(rooms, e, joined)
        if ln is not None:
            lines.setdefault(ln[0], []).append((key, ln[1], ln[2]))
    ceded = {}
    for line, keys in lines.items():
        if len(keys) < 2:
            continue
        laid = {k: islands(line[0], pieces[k], lo, hi) for k, lo, hi in keys}
        cuts = sorted({t for spans in laid.values() for span in spans for t in span})
        for a, b in zip(cuts, cuts[1:]):
            if b - a <= LEAST:
                continue
            laying = [k for k, spans in laid.items() if any(s0 <= a + EPS and s1 >= b - EPS for s0, s1 in spans)
                      and any(a < along(line[0], p) < b for p in pieces[k] if p.role not in WAY_ROLES)]
            if len(laying) < 2:
                continue
            kept = []
            for k in sorted(laying, key=lambda k: rank(by_key[k], rooms, pieces[k], line[0], a, b), reverse=True):
                if any(together(by_key[k], by_key[o]) and meet(heights(pieces[k]), heights(pieces[o])) for o in kept):
                    ceded.setdefault(k, []).append((a, b))
                else:
                    kept.append(k)
    return {k: merged(v) for k, v in ceded.items()}


SLOT_ACROSS = 0.5
SLOT_SHARE = 1.0 / 3.0
SLOT_STACK = 0.4
SLOT_PARALLEL = 0.1
SLOT_CELL = 4.0


def slot_doubles(by_key, pieces, together=lambda a, b: True):
    """T10's slot assert (FIX.793 C2: one module a slot, the other face a lining): {key: [(x, y)]}: the places where two structural modules (role
    kit_wall) stand at one slot of a line, of one key or of two keys drawn together (`together`, owners()'s rule; a key with no edge in `by_key`
    pairs with itself only). One slot: parallel, their places within SLOT_ACROSS across the line, their stone (side_kits.stone_of(): a model's
    box reaches past its stone, and the panels stand stone to stone) overlapping along it by more than SLOT_SHARE of the shorter, and their height ranges overlapping by more than SLOT_STACK (a lifted tier sinks into the one below by less)."""
    import math

    from bake.side_pieces import side_kits as sk

    walls = [(key, p) for key in sorted(pieces) for p in pieces[key] or () if p.role == "kit_wall"]
    stones = [sk.stone_of(p) for _, p in walls]
    grid = {}
    for i, (_, p) in enumerate(walls):
        grid.setdefault((math.floor(p.x / SLOT_CELL), math.floor(p.y / SLOT_CELL)), []).append(i)
    out = {}
    for i, (key, p) in enumerate(walls):
        cx, cy = math.floor(p.x / SLOT_CELL), math.floor(p.y / SLOT_CELL)
        ax, ay = math.cos(p.yaw), math.sin(p.yaw)
        for j in sorted(j for dx in (-1, 0, 1) for dy in (-1, 0, 1) for j in grid.get((cx + dx, cy + dy), ()) if j > i):
            other, q = walls[j]
            if other != key and not (key in by_key and other in by_key and together(by_key[key], by_key[other])):
                continue
            if abs(math.sin(q.yaw - p.yaw)) > SLOT_PARALLEL:
                continue
            dx, dy = q.x - p.x, q.y - p.y
            if abs(-dx * ay + dy * ax) > SLOT_ACROSS:
                continue
            (px, py, ph), (qx, qy, qh) = stones[i], stones[j]
            if ph + qh - abs((qx - px) * ax + (qy - py) * ay) <= 2.0 * min(ph, qh) * SLOT_SHARE:
                continue
            if min(p.z + p.h, q.z + q.h) - max(p.z, q.z) <= SLOT_STACK:
                continue
            for k in {key, other}:
                out.setdefault(k, []).append((round(p.x, 2), round(p.y, 2)))
    return out


def islands(axis, ps, lo, hi, furniture=False):
    """The stretches [(lo, hi)] of a line (lattice units) a key's pieces `ps` lay: their cover (cover(), the way's furniture with `furniture`),
    a hole between two stones shorter than HOLE their course's own. A hole of HOLE or more is no stretch of the key's: another key may lay
    there (plan(), bare()) and owners() reads no double there. The one reading of "where a key lays" for the plan and its assert."""
    got = []
    for a, b in cover(axis, ps, lo, hi, furniture):
        if got and a - got[-1][1] < HOLE:
            got[-1] = (got[-1][0], max(got[-1][1], b))
        else:
            got.append((a, b))
    return got


def cover(axis, ps, lo, hi, furniture=False):
    """The spans [(lo, hi)] of a line (lattice units) that a key's pieces `ps` stand on (each its half length `ar` along it), its way's furniture
    left out (kept with `furniture`: bare(), a way's door is its doorway's stretch), inside the key's own stretch [lo, hi]."""
    return merged([(max(lo, t - r), min(hi, t + r)) for p in ps if furniture or p.role not in WAY_ROLES
                   for t, r in ((along(axis, p), getattr(p, "ar", 0.0) / CELL),) if min(hi, t + r) > max(lo, t - r)])


def merged(spans):
    out = []
    for a, b in sorted(spans):
        if out and a <= out[-1][1] + EPS:
            out[-1] = (out[-1][0], max(out[-1][1], b))
        else:
            out.append((a, b))
    return out


def plan(rooms, by_key, recs, built, spared=None, together=lambda a, b: True, first=lambda key, a, b: (), outside=frozenset(), joined=None, own=lambda key, a, b: False,
         over=lambda a, b: False):
    """{key: [(lo, hi, owner)]}: the spans of each key's line (lattice units along it) another key owns, and that owner (the one answer to
    "who owns this stretch": FIX.793 r8b, Fable's review; spans_of(), owner_of() and outside_of() are its views), decided BEFORE anything is laid (FIX.793
    S4b; Fable's review 2026-12-03: owners asked before laying, each layer lays only the stretches it owns, owners() on the laid pieces the
    assert). `recs` {key: the side record the stage will lay}; `built(rec)`: whether the record lays a built line (plan_rank());
    `spared` {key: [(lo, hi)]} the spans of its line a key has no reason to lay (a plot model's or a mouth's: side_pieces.run()'s `taken`,
    `trimmed`, in lattice units): it owns nothing there. Only keys with an edge in `by_key` and a line take part; `together(e1, e2)` as
    owners()'s. `first(key, a, b)`: the precedence on the stretch (a, b) before plan_rank() (side_pieces.owners_before(): a miniature or instance
    behind, ADR 0505; the ring where it is the line's closure; a way with a leaf where it hangs, holds_way()). `own(key, a, b)`: among keys plan_rank() holds equal, how much the
    wall on (a, b) is the key's own (side_pieces.own_rank()); the lower key only after it. `over(e1, e2)` (drawn_above()): among keys of one kind
    of wall (plan_rank()), the one standing over another, before `own()`. side_pieces passes as `spared` the spans its candidate stones stand nothing on (bare()): a key
    owns nothing where it would lay nothing.
    `outside`: the keys whose stretch a drawer outside this pass closes (a way-in or building model, an instance's icon, a gem: held for it
    before the pass, side_pieces.OUTSIDE_HELD; they lay no stone here): each owns its whole stretch before any key of the pass (the user's
    owner rule, 2026-12-03: "the miniatore or instance should always take ownership"), so a key drawn together with it on its line cedes
    that stretch and lays round it (outside_of() names the drawer). Their own entries are left out of the result: they lay nothing.
    `joined` (one_lines()): two lines one course stands on are one line here (a room thinner than its course: one course, not two)."""
    spared = spared or {}
    lines = {}
    for key, rec in recs.items():
        e = by_key.get(key)
        if e is None or key.startswith("ring:"):
            continue
        ln = line_of(rooms, e, joined)
        if ln is not None:
            lines.setdefault(ln[0], []).append((key, ln[1], ln[2]))
    ceded = {}
    for line, keys in lines.items():
        if len(keys) < 2:
            continue
        cuts = sorted({t for _, lo, hi in keys for t in (lo, hi)} | {t for k, lo, hi in keys for s in spared.get(k, ()) for t in s if lo < t < hi})
        for a, b in zip(cuts, cuts[1:]):
            if b - a <= EPS:
                continue
            laying = [k for k, lo, hi in keys if lo <= a + EPS and hi >= b - EPS and not any(s0 <= a + EPS and s1 >= b - EPS for s0, s1 in spared.get(k, ()))]
            if len(laying) < 2:
                continue
            kept = []
            for k in sorted(laying, key=lambda k: (k in outside,) + tuple(first(k, a, b)) + plan_rank(by_key[k], rooms, recs[k], built, own(k, a, b),
                                                                                                any(over(by_key[k], by_key[o]) for o in laying)), reverse=True):
                owner = next((o for o in kept if together(by_key[k], by_key[o])), None)
                if owner is not None:
                    ceded.setdefault(k, []).append((a, b, owner))
                else:
                    kept.append(k)
    return {k: owner_rows(v) for k, v in ceded.items() if k not in outside}


def owner_rows(rows):
    """Rows (lo, hi, owner) sorted, a stretch running on under the same owner merged into one."""
    out = []
    for a, b, o in sorted(rows, key=lambda r: (r[0], r[1], r[2])):
        if out and out[-1][2] == o and a <= out[-1][1] + EPS:
            out[-1] = (out[-1][0], max(out[-1][1], b), o)
        else:
            out.append((a, b, o))
    return out


def spans_of(rows):
    """The merged spans (lo, hi) of plan()'s rows of one key, whoever owns them."""
    return merged([(a, b) for a, b, _ in rows or ()])


def owner_of(rows):
    """The owner of the most of a key's ceded line (plan()'s rows): the wall its face stands in where it lays nothing of its own (side_pieces'
    `ceded_to`, face_walls()). A view of the plan's owners, never a count of the laid pieces; None where it ceded nothing."""
    most = {}
    for a, b, o in rows or ():
        most[o] = most.get(o, 0.0) + (b - a)
    return max(sorted(most), key=lambda o: most[o]) if most else None


def outside_of(rows, outside):
    """(drawer key, share) of a key's ceded rows `rows` (plan()'s) that keys of `outside` own: the outside owner of most of them, and the merged
    spans all outside owners hold; (None, []) where none does. The view side_pieces reads a key's hold from: held for that drawer (its reason),
    never a second owner decided beside the plan."""
    theirs = [r for r in rows or () if r[2] in outside]
    return owner_of(theirs), spans_of(theirs)


def bare(rooms, e, ps):
    """The spans (lattice units) of edge `e`'s line its stones `ps` stand nothing on (cover(), its way's furniture counted: a door owns its
    doorway's stretch, as its frame and lintel): the line less
    their cover, a hole between two stones shorter than HOLE its course's own (islands(): the stretches T10 reads), an end short by no more
    than LEAST its own too (islands(), as T10 reads it). A key's candidate
    stones (side_pieces.candidates()) spared there: it owns nothing where it lays nothing (plan()), so no owner's stretch stays empty."""
    ln = line_of(rooms, e)
    if ln is None:
        return []
    (line, lo, hi) = ln
    got = islands(line[0], ps, lo, hi, True)
    if got and got[0][0] - lo <= LEAST:
        got[0] = (lo, got[0][1])
    if got and hi - got[-1][1] <= LEAST:
        got[-1] = (got[-1][0], hi)
    return minus([(lo, hi)], got)


def plan_rank(e, rooms, rec, built, own=False, above=False):
    """The owner order of a key before laying (higher first), rank()'s with no piece in it: a kit wall (its record), a room drawn smaller than
    its cell, a built line before a heap course (`built(rec)`: a kit or a course kind laid as a line, side_pieces.built()), the one standing over
    another (`above`, plan()), a two-face edge, the wall that is its room's own (`own`), then the lower key."""
    from bake.side_pieces import side_kits as sk
    shared = bool(e.get("a")) and bool(e.get("b"))
    scale = min([(rooms.get(r) or {}).get("scale", 1.0) for r in (e.get("a"), e.get("b")) if r] or [1.0])
    return (rec.get("blocker") == sk.KIT, -scale, bool(built(rec)), bool(above), shared, int(own), tuple(-ord(c) for c in e["key"]))


class Lines:
    """line_of() of each key of one `by_key` over one `rooms` (and plan()'s `joined`, FIX.934), read once, and the keys of each line, sorted: the scans below (others(),
    covered(), way_spans(), unclosed()) read the keys on one line, never every key's line again per call (11 M line_of() calls a bake
    before: 80 s of the side stage's profile). One Lines serves one (rooms, by_key) pair, built after both are final."""

    def __init__(self, rooms, by_key, joined=None):
        self.rooms, self.by_key, self.joined, self._line, self._on = rooms, by_key, joined, {}, None

    def of(self, key):
        """line_of() of key `key`'s edge (None: no edge in by_key, or no straight stretch)."""
        if key not in self._line:
            e = self.by_key.get(key)
            self._line[key] = line_of(self.rooms, e, self.joined) if e is not None else None
        return self._line[key]

    def on(self, line):
        """The keys of by_key whose line is `line` (line_of()'s first part), sorted."""
        if self._on is None:
            self._on = {}
            for k in sorted(self.by_key):
                ln = self.of(k)
                if ln is not None:
                    self._on.setdefault(ln[0], []).append(k)
        return self._on.get(line, ())


def lines_of(rooms, by_key, lines=None, joined=None):
    """`lines` when given (a caller's Lines of the same rooms, by_key and joined), else a fresh Lines."""
    return lines if lines is not None else Lines(rooms, by_key, joined)


def way_place(rooms, e, way, run):
    ln = line_of(rooms, e) if way else None
    if ln is None:
        return None
    t, r = along(ln[0][0], _Pt(way["cx"], way["cy"])), (way["w"] / 2.0 + run) / CELL
    return t - r, t + r


def holds_way(place, a, b):
    return place is not None and min(b, place[1]) - max(a, place[0]) > EPS


def way_spans(rooms, by_key, ways, line, joined=None, lines=None):
    """The spans (lattice units) of `line` (line_of()'s first part) that a real exit's corridor crosses: `ways` {key: corridor} (side_pieces'
    corridor_of(), the corridor every layer clears its pieces from, side_pieces.clear_ways()) of the keys whose edge stands on that line. Open
    floor, never a gap of the line (unclosed(), covered()). `joined`: plan()'s (FIX.934); `lines`: a Lines of `rooms`, `by_key` and `joined` (lines_of())."""
    out = []
    ways = ways or {}
    for k in lines_of(rooms, by_key, lines, joined).on(line):
        w = ways.get(k)
        if w is not None:
            t, r = along(line[0], _Pt(w["cx"], w["cy"])), w["hw"] / CELL
            out.append((t - r, t + r))
    return merged(out)


def minus(spans, cut):
    """`spans` less the spans `cut` (both merged lists)."""
    out = []
    for a, b in spans:
        at = a
        for x, y in cut:
            if y <= at or x >= b:
                continue
            if x > at:
                out.append((at, x))
            at = max(at, y)
        if b > at:
            out.append((at, b))
    return out


def unclosed(rooms, by_key, pieces, ceded, ways=None, joined=None, lines=None):
    """[(key, (lo, hi))]: the spans a key ceded (plan()) on which no other key laid a closing piece (its way's furniture left out), a real
    exit's corridor on the line left out (way_spans()): an owner that laid nothing on a stretch it owns. T0's (side_pieces.run()); nothing is
    laid again for it (the coordinator, 2026-12-03). `joined`: plan()'s."""
    out = []
    lines = lines_of(rooms, by_key, lines, joined)
    for key, spans in sorted(ceded.items()):
        ln = lines.of(key)
        if ln is None:
            continue
        others = []
        for k in lines.on(ln[0]):
            ps = pieces.get(k)
            if k != key and ps:
                others += cover(ln[0][0], ps, ln[1], ln[2])
        got = merged(others)
        for a, b in minus(merged(spans), way_spans(rooms, by_key, ways, ln[0], joined, lines)):
            if b - a > LEAST and not any(min(b, y) - max(a, x) > EPS for x, y in got):
                out.append((key, (round(a, 3), round(b, 3))))
    return out


def to_line(g, rooms, e, spans):
    """`spans` (u0, u1) along side frame `g` as lattice spans (lo, hi) along edge `e`'s line: on_side()'s inverse."""
    ln = line_of(rooms, e)
    if ln is None:
        return []
    axis = ln[0][0]
    out = []
    for u0, u1 in spans:
        ts = [along(axis, _Pt(*g.xy(u, 0.0))) for u in (u0, u1)]
        out.append((min(ts), max(ts)))
    return merged(out)


class _Pt:
    def __init__(self, x, y):
        self.x, self.y = x, y


def drawn_above(world):
    """over() of `world` (plan()'s): edge a's rooms stand higher above edge b's, under the rock, than one stretched course covers (side_kits
    STRETCH_MOST): the wall on their line stands on a's floor, and the lower room's own is laid under it (foot_course), never the other way."""
    from bake.shared import grid
    from bake.side_pieces import foot_course as fc
    from bake.side_pieces import side_kits as sk
    from bake.side_pieces import side_small as sm
    every = dict(world.get("plates") or {}, **(world.get("rooms") or {}))
    under = fc.underground(dict(world, rooms=every))
    reach = (sk.STRETCH_MOST - 1.0) * grid.WALL_HEIGHT

    def over(a, b):
        ours, theirs = sm.rooms_of(a), sm.rooms_of(b)
        if not ours or not theirs or not all(r in under for r in (*ours, *theirs)):
            return False
        top, other = (max(float(every[r].get("floor", 0.0)) for r in rs) for rs in (ours, theirs))
        return top - other > reach
    return over


def drawn_together(world, inside=None):
    """together() of `world` (a storey of a frame or the land): two edges' rooms are drawn together at one floor unless one stands over the
    other (coarse_bodies.drawn_apart(), the one rule, for the same side of two rooms one over the other: two storeys keep their own walls, FIX.793
    S3: 107784 / 107787, two half-cell rooms side by side, laid two thickets on their cell's line; two rooms back to back, or side by side in
    one cell, stand on one ground and their courses are one line's; indoor rooms FACE_STEP or more apart do not, FIX.1908:
    the one wall stood on one floor and left the other room's side the cut of the land; under the rock they still do, the drop there is
    foot_course's; under it, beside a way, rooms whose walls never meet in height, a wall's height or more apart, keep their own too) or another storey of one miniature holds them (side_small.twin_unseen()),
    the rule side_small.untwinned() lays a twin's own side by, or one is a building's inside not shown to the other's rooms (`inside`:
    side_pieces.run()'s `inside`, {key: the rooms it is shown to})."""
    from bake.shared import edge_way, grid
    from bake.side_pieces import foot_course as fc
    from bake.side_pieces import side_small as sm
    rooms, storeys, inside = world.get("rooms") or {}, world.get("mini_storeys"), inside or {}
    every = dict(world.get("plates") or {}, **rooms)
    under = fc.underground(dict(world, rooms=every))
    sunk = under | {r for r, room in every.items() if room.get("sky") == "underground"}

    def no_wall_meets(a, b):
        ours, theirs = sm.rooms_of(a), sm.rooms_of(b)
        if not (edge_way.is_way(a) or edge_way.is_way(b)) or not ours or not theirs or not all(r in sunk for r in (*ours, *theirs)):
            return False
        return all(abs(float(every[r].get("floor", 0.0)) - float(every[q].get("floor", 0.0))) >= grid.WALL_HEIGHT for r in ours for q in theirs)

    def shown(a, b):
        return b["key"] not in inside or all(r in inside[b["key"]] for r in sm.rooms_of(a))

    def stacked(a, b):
        same = bool({(a.get("dir_a"), a.get("dir_b"))} & {(b.get("dir_a"), b.get("dir_b"))}) or a.get("dir_a") == b.get("dir_a")
        return same and any(r != q and pw.drawn_apart(every.get(r), every.get(q)) for r in sm.rooms_of(a) for q in sm.rooms_of(b))

    def a_drop_apart(a, b):
        ours, theirs = ([every.get(r) or {} for r in sm.rooms_of(e)] for e in (a, b))
        if all(r in under for e in (a, b) for r in sm.rooms_of(e)):
            return False
        return bool(ours and theirs) and all(p.get("terrain") == q.get("terrain") == "INDOORS" and abs(p.get("floor", 0.0) - q.get("floor", 0.0)) >= sstand.FACE_STEP
                                             for p in ours for q in theirs)

    def together(a, b):
        return not no_wall_meets(a, b) and not stacked(a, b) and not a_drop_apart(a, b) and not (sm.twin_unseen(storeys, a, b) or sm.twin_unseen(storeys, b, a)) and shown(a, b) and shown(b, a)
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
            w = t * CELL - SHIFT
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
        if e is None:
            faces = faces_of(key)
            if faces:
                e = {"key": key, "a": faces[0][0], "dir_a": faces[0][1]}
                if len(faces) > 1:
                    e.update(b=faces[1][0], dir_b=faces[1][1])
        if e is not None:
            out[key] = e
    return out


def faces_of(key):
    """The faces [(room, side)] a side's key names ("a:north|b:south", a lone face "a:north|"), or None for any other key. One rule instead of
    a list of pseudo-key prefixes: a pseudo side the run lays beside a real one ("dress:<key>:top", "steps:<key>", "ring:...", "lip:..."
    or a rest) names no face of its own, so it is no second key on its side's line (exits3's release bake, 2026-12-03: 90 T10 were sides
    read against their own canyon dress and bank steps)."""
    return None if side_key.is_rest(key) else side_key.sides_of(key) or None


TWIN = "twin"


def twin_holds(world, sides, by_key, city, pieces, lone=None, held=None, ceded=()):
    """{key: reason}: the one rule of a twin's hold (side_compose's `same_as`: a side on a line its twin's key lays), a view of the stretch
    table (FIX.793 S3: the header's `held` written from who lays the line, not decided again by a layer):
    - HELD ("stretch") where it lays nothing and its twin left its line, or part of it, to another key's course (`held` HELD, or in `ceded`),
      or it left its own line to one (laid as its own, side_small.untwinned(), then ceded): it shows the courses on its line (proven by
      covered()), never "twin" of a twin that does not stand there;
    - TWIN where its twin laid (`pieces`) or its twin's faced wall was laid alone (`lone`: {key laid: its edge}, S4 B2), for an edge of
      `by_key` not in `city` and not a tree room's (its own canopy keeps its side: the twin's pieces stand on the ground under it).
    side_pieces.run() and side_frames.lay_storey() call it once each (its two former halves in side_small and here are gone)."""
    held, ceded = held or {}, ceded or ()
    walls = {edge for key, edge in (lone or {}).items() if pieces.get(key)}
    out = {}
    for k, rec in sides.items():
        twin = rec.get("same_as")
        if not twin:
            continue
        if not pieces.get(k) and (held.get(twin) == HELD or twin in ceded or k in ceded):
            out[k] = HELD
        elif k in by_key and k not in city and (pieces.get(twin) or twin in walls):
            from bake.side_pieces import side_small as sm
            if not sm.up_tree(world, by_key[k]):
                out[k] = TWIN
    return out


def others(rooms, by_key, pieces, key, joined=None, lines=None):
    """Rows (lo, hi, owner) of key `key`'s line (lattice units) the other keys' pieces lay (their islands()), each with the key laying it: where
    another key's course stands on it, and whose (plan()'s rows for a key that lays nothing: side_pieces.owners_before()'s quiet keys).
    `joined`: plan()'s (FIX.934); `lines`: a Lines of `rooms`, `by_key` and `joined` (lines_of())."""
    lines = lines_of(rooms, by_key, lines, joined)
    ln = lines.of(key)
    if ln is None:
        return []
    (line, lo, hi), rows = ln, []
    for k in lines.on(line):
        ps = pieces.get(k)
        if k != key and ps:
            rows += [(a, b, k) for a, b in islands(line[0], ps, lo, hi)]
    return owner_rows(rows)


def covered(rooms, by_key, pieces, key, share, ways=None, extra=(), joined=None, lines=None):
    """Whether key `key`'s line (its stretch) is closed by the other keys' pieces on it (their islands(): the stretches plan() gives them and
    T10 reads), a real exit's corridor counted open floor (way_spans()), and `extra` (lattice spans of the line its own record leaves closed by
    no stone: water, a town wall beside it, a mouth's or plot's span: side_pieces' wall_extra, the spans its gap check counts closed), over
    `share` of it (closer_band.COVER_MOST: one bar): the proof of a HELD side (side_pieces.owners_before(), unproven_holds(); side_frames).
    `joined`: plan()'s (FIX.934); `lines`: a Lines of `rooms`, `by_key` and `joined` (lines_of())."""
    lines = lines_of(rooms, by_key, lines, joined)
    ln = lines.of(key)
    if ln is None:
        return False
    (line, lo, hi), spans = ln, spans_of(others(rooms, by_key, pieces, key, joined, lines))
    spans += [(max(lo, a), min(hi, b)) for a, b in list(way_spans(rooms, by_key, ways, line, joined, lines)) + list(extra) if min(hi, b) > max(lo, a)]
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
    """The key of another room's drawn face in `lines` (closed_lines()) that stands on bent way `e`'s line where it is, on its storey
    (side_small.storey_apart()); "" where none does. FIX.833, Fable's call A: "a bent exit opens its side only where no other room's closed face
    lies on that line; otherwise the wall wins and the exit is the marker"; widened by the coordinator (hole 2c): a bent way that lays nothing of
    its own (no frame: open, or held as a miniature's or a twin's) yields to another room's way the pass frames on that line too (its way run,
    the miniature's or the instance's: the owner rule, "the miniature or instance should always take ownership"). side_pieces.prepare() asks it
    with the closed faces for every bent way and with the framed ways for a bent way that frames nothing; the way is drawn as the face's
    marker (`over_wall`)."""
    from bake.side_pieces import side_small as sm
    ln = line_of(world["rooms"], e)
    if ln is None:
        return ""
    mine = sm.rooms_of(e)
    for lo, hi, other in lines.get(ln[0], ()):
        if min(hi, ln[2]) - max(lo, ln[1]) > LEAST and not (sm.rooms_of(other) & mine) and not sm.storey_apart(world, e, other):
            return other["key"]
    return ""


def seat(walls, word=None, owner=None):
    faces = [f for f in ("a", "b") if f in walls]
    if not faces:
        return "a"
    models = [f for f in faces if str(walls[f]).startswith("model:")]
    if owner in faces and owner not in models and (not models or walls[owner] != "none"):
        return owner
    if models:
        return models[0]
    closed = [f for f in faces if walls[f] != "none"]
    if len(closed) == 1:
        return closed[0]
    if word in faces:
        return word
    return faces[0]
